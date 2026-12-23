#!/usr/bin/env python3
"""Sube a Roblox las texturas del mapa (una por material) para que todo el mundo cambie de estilo sin sumar piezas.

    python3 herramientas/texturas.py roblox/<juego> <carpeta con baldosas.json y los .png> [Slate …]

`baldosas.json` dice cuántos studs mide cada una y si trae `<Material>_brilla.png` (lo que alumbra solo). Los nombres son los de
Enum.Material. Sólo sube lo que cambió: Roblox no deja corregir una imagen ya subida, cada cambio es una nueva.

Los números se guardan en .herramientas/nube/<juego>.json, que no va a git; `nube.py publicar` arma con ellos los materiales
(MaterialVariant) del archivo que sube y los pone en lugar de los de fábrica. Para quitar una: `--quitar Slate …`.
"""

import hashlib
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from modelos import subir  # noqa: E402
from nube import MATERIALES, Falla, Juego  # noqa: E402


def main() -> None:
    args = sys.argv[1:]
    if len(args) < 2:
        sys.exit(__doc__)
    juego = Juego(args[0], None)
    guardadas = juego.d.setdefault("texturas", {})
    if args[1] == "--quitar":
        for material in args[2:]:
            print(f"  {material}: {'vuelve al de fábrica' if guardadas.pop(material, None) else 'no estaba'}")
        juego.guardar()
        return
    carpeta, pide = Path(args[1]), args[2:]
    for material, d in json.loads((carpeta / "baldosas.json").read_text("utf-8")).items():
        if pide and material not in pide:
            continue
        if material not in MATERIALES:
            raise Falla(f"«{material}» no es un material de Roblox que se pueda cambiar")
        nueva = {"studs": d["studs"]}
        for campo, archivo in (("color", f"{material}.png"), ("brilla", f"{material}_brilla.png")):
            if campo == "brilla" and not d.get("brilla"):
                continue
            huella = hashlib.sha256((carpeta / archivo).read_bytes()).hexdigest()[:16]
            vieja = guardadas.get(material, {}).get(campo) or {}
            if vieja.get("huella") == huella:
                print(f"  {archivo}: ya está subida tal cual")
                nueva[campo] = vieja
            else:
                nueva[campo] = {"id": subir(juego, carpeta / archivo, f"{juego.carpeta.name} · {Path(archivo).stem}", "Image"), "huella": huella}
        guardadas[material] = nueva
        juego.guardar()


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
