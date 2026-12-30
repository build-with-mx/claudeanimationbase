"""Pasa al juego los bloques que chocan de las piezas del valle nevado: los que miden `glaciar.py` y `nieve.py` al exportar.

    python choques_nieve.py <carpeta con Glaciar_choques.json y Nieve_choques.json> <src/server/ChoquesNieve.luau>

Cada renglón: centro x, y, z, ancho, alto y fondo en studs del juego, y cuánto se gira en x, y, z.
"""
import json
import sys
from pathlib import Path


def num(x):
    return f"{round(x, 2):g}"


def lee(carpeta):
    piezas = {k: [list(b) for b in v] for k, v in json.loads((carpeta / "Glaciar_choques.json").read_text()).items()}
    for k, v in json.loads((carpeta / "Nieve_choques.json").read_text())["piezas"].items():
        piezas[k] = [b["centro"] + b["tam"] + b["giro"] for b in v]
    return piezas


if __name__ == "__main__":
    L = ["--!strict", "-- Lo escribe `modelos/choques_nieve.py` midiendo las piezas esculpidas: no se cambia a mano. Lo lee EscenarioNieve.",
         "-- Por pieza, sus bloques: centro x, y, z, medidas y giro en grados.", "local Choques: { [string]: { { number } } } = {"]
    for k, v in lee(Path(sys.argv[1])).items():
        L.append(f"\t{k} = {{ " + ", ".join("{ " + ", ".join(num(x) for x in b) + " }" for b in v) + " },")
    Path(sys.argv[2]).write_text("\n".join(L + ["}", "return Choques", ""]))
