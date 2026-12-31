"""Pasa al juego los bloques que chocan de las piezas del valle nevado: los que miden `glaciar.py` y `nieve.py` al exportar.

    python choques_nieve.py <carpeta con Glaciar_choques.json y Nieve_choques.json> <src/server/ChoquesNieve.luau>

Cada renglón: centro x, y, z, ancho, alto y fondo en studs del juego, y cuánto se gira en x, y, z.
"""
import json
import sys
from pathlib import Path


def num(x):
    return f"{round(x, 2):g}"


# Las dos manos que cuidan los Puños (su roca, PiedraPunos, la levanta Mapa con las demás) (`armas_nuevas2.py`): muñeca con su nieve, palma y pulgar. Los dedos quedan arriba de la cabeza: no chocan.
MANOS = {q: [[0, .75, 0, 7.5, 1.5, 5, 0, 0, 0], [0, 4, 0, 8.5, 5.5, 2.75, 0, 0, 0], [k * 6.2, 4.6, -.3, 4, 5.5, 2.5, 0, 0, 0]] for q, k in (("ManoColoso", 1), ("ManoColosoIzq", -1))}


def lee(carpeta):
    piezas = {k: [list(b) for b in v] for k, v in json.loads((carpeta / "Glaciar_choques.json").read_text()).items()}
    for k, v in json.loads((carpeta / "Nieve_choques.json").read_text())["piezas"].items():
        piezas[k] = [b["centro"] + b["tam"] + b["giro"] for b in v]
    piezas.update(MANOS)
    return piezas


if __name__ == "__main__":
    L = ["--!strict", "-- Lo escribe `modelos/choques_nieve.py` midiendo las piezas esculpidas: no se cambia a mano. Lo lee EscenarioNieve.",
         "-- Por pieza, sus bloques: centro x, y, z, medidas y giro en grados.", "local Choques: { [string]: { { number } } } = {"]
    for k, v in lee(Path(sys.argv[1])).items():
        L.append(f"\t{k} = {{ " + ", ".join("{ " + ", ".join(num(x) for x in b) + " }" for b in v) + " },")
    Path(sys.argv[2]).write_text("\n".join(L + ["}", "return Choques", ""]))
