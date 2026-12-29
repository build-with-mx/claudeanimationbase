#!/usr/bin/env python3
"""Busca textos que se quedarían en español para quien juega en inglés.

    herramientas/textos.py roblox/<juego>          # lo llama revisar.sh si el juego tiene src/client/Ingles.luau
    herramientas/textos.py roblox/<juego> --todos  # enseña cada texto con el inglés que le toca

Saca del código cada texto que parece una frase, le pone un número o una palabra en cada hueco, y lo pasa por el `Idioma` de verdad (con el
intérprete `luau` que baja revisar.sh). Lo que es sólo para el registro o nunca se pinta va en `<juego>/textos-sin-ingles.txt`, un texto por
renglón (con sus huecos {1}, {2}… y sus saltos como \\n).
"""
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
LETRA = "A-Za-zÁÉÍÓÚÑÜáéíóúñü"


def cadenas(t):
    """Cada texto entre comillas o acentos graves de un programa: (renglón, texto con huecos {1} {2}…)."""
    salen, i, n = [], 0, len(t)

    def simple(i, q):
        j, s = i + 1, ""
        while t[j] != q:
            if t[j] == "\\":
                c = t[j + 1]
                m = re.match(r"\d{1,3}", t[j + 1 :])
                if m:
                    s += "\\" + m[0]
                    j += 1 + len(m[0])
                    continue
                s += {"n": "\n", "t": "\t"}.get(c, c)
                j += 2
                continue
            s += t[j]
            j += 1
        return s, j + 1

    def grave(i, renglon):
        j, s, huecos = i + 1, "", 0
        while t[j] != "`":
            if t[j] == "\\":
                c = t[j + 1]
                s += {"n": "\n"}.get(c, c)
                j += 2
                continue
            if t[j] == "{":
                hondo, k = 1, j + 1
                while hondo:
                    c = t[k]
                    if c == '"':
                        _, k = simple(k, '"')
                        continue
                    if c == "`":
                        _, k = grave(k, renglon)
                        continue
                    hondo += {"{": 1, "}": -1}.get(c, 0)
                    k += 1
                huecos += 1
                s += "{%d}" % huecos
                salen.extend((renglon + x[0] - 1, x[1]) for x in cadenas(t[j + 1 : k - 1]))
                j = k
                continue
            s += t[j]
            j += 1
        return s, j + 1

    while i < n:
        c = t[i]
        if t.startswith("--[[", i):
            i = t.index("]]", i) + 2
        elif t.startswith("--", i):
            i = t.find("\n", i)
            if i < 0:
                break
        elif c in "\"'":
            renglon = t.count("\n", 0, i) + 1
            s, i = simple(i, c)
            salen.append((renglon, s))
        elif c == "`":
            renglon = t.count("\n", 0, i) + 1
            s, i = grave(i, renglon)
            salen.append((renglon, s))
        else:
            i += 1
    return salen


def es_frase(s, rotulos=False):
    """¿Se lee como algo para una persona? (dos palabras seguidas, letras y signos del español, o un rótulo EN MAYÚSCULAS)"""
    if re.match(r"\s*\[\w+\] ?\{?", s) and not re.match(r"\s*\[(poder|golpe|menu)\]", s):  # va al registro
        return False
    if re.search(r"rbxasset|%\w*[sd]|(\w)\1{3}", s) or len(re.findall(r"[%s ]" % LETRA, s)) < 0.6 * len(s):  # una ruta, un formato, un plano
        return False
    sin = re.sub(r"\{\d+\}", "{", s)
    return bool(re.search(r"[a-záéíóúñü]{2,}[ ,.:!?…»]+[«(]?[%s¡¿{]" % LETRA, sin) or re.search(r"[áéíóúñÁÉÍÓÚÑ¡¿]|\b[A-ZÑ]{2,}:? [A-ZÑ]{2,}\b", s)
                or (rotulos and re.fullmatch(r"[A-ZÑ]{3,}", s)))


def lua(t):
    return '"' + t.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


PROGRAMA = """
local function senal() return {{ Connect = function() end }} end
local yo = {{ LocaleId = "en-us", GetAttribute = function() return nil end, GetAttributeChangedSignal = senal, GetPropertyChangedSignal = senal }}
local game = {{ GetService = function(_, n)
	if n == "Players" then return {{ LocalPlayer = yo }} end
	return {{ RobloxLocaleId = "en-us", SystemLocaleId = "en-us", WaitForChild = function(_, x) return x end }}
end }}
local workspace, task = {{}}, {{ spawn = function(f) f() end }}
local MODULOS = {{}}
local function require(x) return MODULOS[x]() end
local script = {{ Parent = {{ WaitForChild = function(_, x) return x end }} }}
MODULOS.Ingles = function()
{ingles}
end
MODULOS.Lengua = function()
{lengua}
end
MODULOS.Idioma = function()
{idioma}
end
local Idioma = require("Idioma")
for _, t in {{
{textos}
}} do
	local bien, en = Idioma.completo(t)
	local otra, igual = Idioma.completo(en)
	print((if bien then "si" else "no") .. "\\t" .. string.gsub(en, "\\n", "\\\\n") .. "\\t" .. (if igual == en then "" else string.gsub(igual, "\\n", "\\\\n")))
end
"""


def traducir(juego, textos):
    """Lo que da `Idioma` para cada texto: (completo, inglés, lo que saldría de traducirlo otra vez si cambia)."""
    fuente = {n: (juego / r).read_text("utf-8").replace("--!strict", "") for n, r in
              {"ingles": "src/client/Ingles.luau", "lengua": "src/primero/Lengua.luau", "idioma": "src/client/Idioma.luau"}.items()}
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "textos.luau"
        f.write_text(PROGRAMA.format(textos="\n".join(lua(t) + "," for t in textos), **fuente), "utf-8")
        r = subprocess.run([RAIZ / ".herramientas/bin/luau", f], capture_output=True, text=True, timeout=60)
    if r.returncode:
        sys.exit(f"   textos.py: {r.stdout[-300:]}{r.stderr[:800]}")
    return [tuple([x.split("\t")[0] == "si", *x.split("\t")[1:]]) for x in r.stdout.splitlines()]


def main():
    juego = Path(sys.argv[1]).resolve()
    aparte = juego / "textos-sin-ingles.txt"
    no = {x.replace("\\n", "\n") for x in aparte.read_text("utf-8").splitlines() if x and not x.startswith("# ")} if aparte.exists() else set()
    vistos, usados = {}, set()
    portada = {s for _, s in cadenas((juego / "src/primero/Lengua.luau").read_text("utf-8"))}
    for f in sorted((juego / "src").rglob("*.luau")):
        corto = str(f.relative_to(juego))
        if "/Fichas/" in corto or f.name in ("Ingles.luau", "Lengua.luau", "Idioma.luau"):
            continue
        for renglon, s in cadenas(f.read_text("utf-8")):
            if "/primero/" in corto and s in portada:
                continue
            s = s.strip(" ·")
            if es_frase(s, "/Menu/" in corto):  # (una palabra suelta EN MAYÚSCULAS sólo es un rótulo en el menú)
                if s in no:
                    usados.add(s)
                else:
                    vistos.setdefault(s, f"{corto}:{renglon}")
    # Un hueco casi siempre es un número o el nombre de algo: basta con que quede bien de una de las dos formas.
    formas = [(s, re.sub(r"\{\d+\}|\[(poder|golpe|menu)\]", x, s)) for s in vistos for x in ("7", "Espada")]
    dan = {}
    for (s, forma), r in zip(formas, traducir(juego, [q for _, q in formas])):
        if s not in dan or (r[0] and not dan[s][1][0]):
            dan[s] = (forma, r)
    faltan = 0
    for s, (forma, (bien, en, otra)) in dan.items():
        if "--todos" in sys.argv:
            print(f"{s!r} => {en}")
        if not bien:
            faltan += 1
            print(f"   {vistos[s]}: sin inglés: {s!r}  →  {en}")
        elif otra:
            faltan += 1
            print(f"   {vistos[s]}: al traducirlo dos veces cambia: {en!r}  →  {otra}")
    for s in sorted(no - usados):
        print(f"   textos-sin-ingles.txt: ya no está en el código: {s!r}")
    if faltan:
        print(f"   {faltan} textos sin inglés: van en src/client/Ingles.luau (o en textos-sin-ingles.txt si nadie los ve)")
    sys.exit(faltan > 0)


if __name__ == "__main__":
    main()
