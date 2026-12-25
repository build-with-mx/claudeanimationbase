#!/usr/bin/env python3
"""Sube a Roblox las canciones propias y apunta en el código en qué segundos se repite cada una.

    python3 herramientas/canciones.py roblox/<juego> <carpeta con los .ogg y sus .json> Refugio JefePiedra …

El .json trae `dura`, `bucle` [desde, hasta] y, en las de jefe, `furia` {entra, bucle}; se escriben en src/shared/Partituras.luau junto con
la huella de la grabación. Los números de Roblox se guardan en .herramientas/nube/<juego>.json, que no va a git; `nube.py publicar` se los
pone al archivo que sube. Sólo sube lo que cambió.

OJO: Roblox deja subir 100 audios cada 30 días (2,000 con la cuenta verificada), y cada corrección cuenta como uno más: escúchalas antes.
Para dejar de usar una: `--quitar Refugio …`.
"""

import hashlib
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from modelos import num, subir  # noqa: E402
from nube import Falla, Juego  # noqa: E402

ENCABEZADO = """--!strict
-- Lo escribe herramientas/canciones.py; no se edita a mano. En qué segundos se repite cada canción propia (ver Canciones).
return {
"""


def renglon(n: str, d: dict, huella: str) -> str:
    par = lambda x: f"{{ {num(x[0])}, {num(x[1])} }}"  # noqa: E731
    partes = [f"dura = {num(d['dura'])}"]
    if d.get("bucle"):
        partes.append(f"bucle = {par(d['bucle'])}")
    if d.get("furia"):
        partes.append(f"furia = {{ entra = {num(d['furia']['entra'])}, bucle = {par(d['furia']['bucle'])} }}")
    return f"\t{n} = {{ {', '.join(partes)} }}, -- {huella}\n"


def revisar(n: str, d: dict) -> None:
    dura, b, f = d["dura"], d.get("bucle"), d.get("furia")
    if b and not 0 <= b[0] < b[1] <= dura:
        raise Falla(f"{n}: su vuelta {b} no cabe en {dura} s")
    if f and not (b and b[1] <= f["entra"] < f["bucle"][0] < f["bucle"][1] <= dura):
        raise Falla(f"{n}: los tiempos de su furia no van en orden")
    if dura > 7 * 60:
        raise Falla(f"{n}: Roblox no acepta más de 7 minutos")


def main() -> None:
    args = sys.argv[1:]
    if len(args) < 3:
        sys.exit(__doc__)
    juego, pide = Juego(args[0], None), args[2:]
    guardadas = juego.d.setdefault("canciones", {})
    if args[1] == "--quitar":
        for n in pide:
            print(f"  {n}: {'ya no se usa' if guardadas.pop(n, None) else 'no estaba'}")
        juego.guardar()
    else:
        carpeta = Path(args[1])
        faltan = [n for n in pide if not (carpeta / f"{n}.ogg").exists() or not (carpeta / f"{n}.json").exists()]
        if faltan:
            raise Falla(f"no están en {carpeta}: {', '.join(faltan)}")
        tiempos = {n: json.loads((carpeta / f"{n}.json").read_text("utf-8")) for n in pide}
        for n, d in tiempos.items():
            revisar(n, d)
        for n, d in tiempos.items():
            archivo = carpeta / f"{n}.ogg"
            if archivo.stat().st_size > 20 * 1024 * 1024:
                raise Falla(f"{n}: pesa más de 20 MB")
            huella = hashlib.sha256(archivo.read_bytes()).hexdigest()[:16]
            if guardadas.get(n, {}).get("huella") == huella:
                print(f"  {n}: ya está subida tal cual")
            else:
                guardadas[n] = {"id": subir(juego, archivo, f"{juego.carpeta.name} · {n}", "Audio"), "huella": huella}
            guardadas[n]["tiempos"] = {k: d[k] for k in ("dura", "bucle", "furia") if d.get(k)}
            juego.guardar()
    (juego.carpeta / "src/shared/Partituras.luau").write_text(
        ENCABEZADO + "".join(renglon(n, x["tiempos"], x["huella"]) for n, x in sorted(guardadas.items())) + "} :: { [string]: any }\n", "utf-8")


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
