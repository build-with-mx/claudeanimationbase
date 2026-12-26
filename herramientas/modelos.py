#!/usr/bin/env python3
"""Sube a Roblox los modelos hechos con el taller de pixel art y le dice al juego cómo está armado cada uno.

    python3 herramientas/modelos.py roblox/<juego> <carpeta con los .glb y .json> [JefePiedra …]

Por cada `<Tipo>.glb` + `<Tipo>.json`:
  1. lo sube a la cuenta dueña del juego, sólo si cambió desde la última vez (Roblox no deja corregir un .glb ya subido:
     cada cambio es un modelo nuevo, así que conviene subir cuando ya quedó);
  2. escribe `src/server/Fichas/<Tipo>.luau`: qué pieza cuelga de cuál, dónde gira y en qué fase se ve.

Los números de los modelos se guardan en .herramientas/nube/<juego>.json, que no va a git; `nube.py publicar` se los pone
al archivo que sube. Usa la misma llave que nube.py, con el permiso `assets` (leer y escribir).
"""

import hashlib
import json
import subprocess
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from nube import BASE, PAUSA, Falla, Juego, exigir, pedir  # noqa: E402


TIPOS = {"Model": "model/gltf-binary", "Image": "image/png", "Audio": "audio/ogg"}


def subir(juego: Juego, archivo: Path, nombre: str, clase: str = "Model") -> int:
    """Sube un .glb (`Model`), un .png (`Image`) o un .ogg (`Audio`) y devuelve su número."""
    dueno = exigir("buscar al dueño", pedir("GET", f"/cloud/v2/universes/{juego.d['universo']}")).get("user") or ""
    if not dueno:
        raise Falla("el juego no es de una persona: falta decir a qué grupo suben los modelos")
    pet = {"assetType": clase, "displayName": nombre[:50], "description": "Pieza del juego",
           "creationContext": {"creator": {"userId": dueno.split("/")[-1]}}}
    r = subprocess.run(["curl", "-sS", "-m", "180", "-w", "\n%{http_code}", "-X", "POST", f"{BASE}/assets/v1/assets",
                        "--form-string", "request=" + json.dumps(pet), "-F", f"fileContent=@{archivo};type={TIPOS[clase]}"],
                       capture_output=True, text=True)
    texto, _, codigo = r.stdout.rpartition("\n")
    if codigo != "200":
        raise Falla(f"no se pudo subir {archivo.name}: {codigo} {texto[:300]} {r.stderr[:200]}")
    op = json.loads(texto)["path"].split("/")[-1]
    for _ in range(80):
        time.sleep(PAUSA)
        codigo, d = pedir("GET", f"/assets/v1/operations/{op}")
        if codigo == 200 and d.get("done"):
            p = d.get("response") or {}
            if not p.get("assetId"):
                raise Falla(f"{archivo.name}: Roblox no lo aceptó: {json.dumps(d.get('error') or d)[:300]}")
            estado = (p.get("moderationResult") or {}).get("moderationState")
            print(f"  {nombre}: subido ({estado})")
            return int(p["assetId"])
    raise Falla(f"{archivo.name}: Roblox no terminó de procesarlo")


def num(x: float) -> str:
    return f"{x:.4f}".rstrip("0").rstrip(".") or "0"


def ficha(tipo: str, d: dict, huella: str) -> str:
    """El armado como módulo de Luau. Medidas en studs, desde el piso, con el frente en -Z. La huella dice de cuál .glb es."""
    v = lambda p: f"V({', '.join(num(x) for x in p)})"
    piezas = d["piezas"]
    junta = {p["nombre"] for p in piezas if p["junta"]}
    # De qué tan alto es de pie (sin lo que sólo sale en la segunda fase), para que mida lo que dice Config.
    de_pie = [p for p in piezas if p.get("fase") != 2]
    alto = d.get("alto") or max(p["centro"][1] + p["tam"][1] / 2 for p in de_pie)
    filas = []
    for p in piezas:
        de = p["nombre"] if p["junta"] else p["padre"]
        assert de in junta, f"{tipo}: {p['nombre']} cuelga de {de}, que no existe"
        t = [f'n = "{p["nombre"]}"', f'de = "{de}"', f"centro = {v(p['centro'])}"]
        if p["junta"]:
            assert p["padre"] == "" or p["padre"] in junta, f"{tipo}: {p['nombre']} cuelga de {p['padre']}, que no existe"
            t += [f'junta = "{p["nombre"]}"', f'padre = "{p["padre"]}"', f"pivote = {v(p['articulacion'])}"]
        if p["luz"]:
            t.append(f'luz = C("{p["color"]}")')
        if p.get("fase"):
            t.append(f"fase = {p['fase']}")
        if p["junta"] and p.get("cuelga"):
            c = p["cuelga"]
            t.append(f"cuelga = {{ punta = {v(c['punta'])}, tope = {num(c['tope'])}, dura = {num(c['dura'])}, atras = {'true' if c['atras'] else 'false'} }}")
        elif p["junta"] and p.get("flota"):
            c = p["flota"]
            t.append(f"flota = {{ eje = {v(c['eje'])}, gira = {num(c['gira'])}, sube = {num(c['sube'])}, fase = {num(c['fase'])} }}")
        filas.append("\t\t{ " + ", ".join(t) + " },")
    return (f"-- Armado de {tipo} (lo escribe herramientas/modelos.py: no se edita a mano). Modelo {huella}.\n"
            + ("local V, C = Vector3.new, Color3.fromHex\n" if any(p["luz"] for p in piezas) else "local V = Vector3.new\n") +
            f"return {{\n\talto = {num(alto)},\n\tpiezas = {{\n" + "\n".join(filas) + "\n\t},\n}\n")


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    juego, carpeta, tipos = Juego(sys.argv[1], None), Path(sys.argv[2]), sys.argv[3:]
    destino = juego.carpeta / "src/server/Fichas"
    guardados = juego.d.setdefault("modelos", {})
    for archivo in sorted(carpeta.glob("*.glb")):
        tipo = archivo.stem
        if tipos and tipo not in tipos:
            continue
        d = json.loads(archivo.with_suffix(".json").read_text("utf-8"))
        huella = hashlib.sha256(archivo.read_bytes()).hexdigest()[:16]
        (destino / f"{tipo}.luau").write_text(ficha(tipo, d, huella), "utf-8")
        if guardados.get(tipo, {}).get("huella") == huella:
            print(f"  {tipo}: ya está subido tal cual")
            continue
        guardados[tipo] = {"id": subir(juego, archivo, f"{juego.carpeta.name} · {tipo}"), "huella": huella}
        juego.guardar()


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
