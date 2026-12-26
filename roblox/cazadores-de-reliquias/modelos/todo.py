"""Arma los modelos y las imágenes del juego desde cero y los deja listos para subir.

    python todo.py                      # todo (unos 5 minutos)
    python todo.py nido fenix           # sólo ésos (el nombre de su archivo)

Cada .py de esta carpeta esculpe lo suyo en `sal/`; aquí se corren varios a la vez y su resultado se copia a
`.herramientas/mallas` y `.herramientas/imagenes`, de donde lo toman el simulador y `herramientas/modelos.py`, `imagenes.py` y `texturas.py`.
"""
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import laminas

AQUI = Path(__file__).resolve().parent
HERRAMIENTAS = AQUI.parents[2] / ".herramientas"
CHICOS = ["saqueador", "centinela", "espiritu", "momia", "chacal", "esqueleto", "brujo"]
VECINOS = ["herrera", "mercader", "guardiana", "maestra", "cartografo", "hortelana", "abuelo"]
JEFES = ["guardian", "alba", "faraon", "automata", "guerra", "fenix", "leviatan", "dragon", "dios"]
KITS = ["cofres", "naturaleza", "ruinas", "fundicion", "nido", "abismo", "cima", "atrio", "selva", "hitos", "rio", "aldea", "batalla", "gigantes", "templo_guardian", "tumba", "fortaleza", "suelos", "alborada", "armas"]
PODERES = ["hielo", "golpe", "formas_a", "formas_b", "formas_c", "poder_mar", "poder_jade", "poder_divino", "escombros"]
IMAGENES = ["cielos", "baldosas", "iconos", "efectos", "estampas", "interfaz", "lava", "agua", "mapa"]
SIN_FOTOS = {"formas_a": ["nofotos"]}
AL_FINAL = {"efectos"}  # las caras de las cortinas de los jefes salen de la lámina de iconos


def correr(nombre: str) -> tuple[str, bool, str]:
    r = subprocess.run([sys.executable, f"{nombre}.py", *SIN_FOTOS.get(nombre, [])], cwd=AQUI, capture_output=True, text=True)
    return nombre, r.returncode == 0, (r.stdout + r.stderr)[-600:]


def main() -> None:
    for carpeta in ("sal", "imagenes"):
        (AQUI / carpeta).mkdir(exist_ok=True)
    mal = 0
    pide = sys.argv[1:] or CHICOS + VECINOS + JEFES + KITS + PODERES + IMAGENES
    for tanda in ([n for n in pide if n not in AL_FINAL], [n for n in pide if n in AL_FINAL]):
        with ThreadPoolExecutor(3) as grupo:
            for nombre, bien, texto in grupo.map(correr, tanda):
                mal += not bien
                print(("bien  " if bien else "MAL   ") + nombre + ("" if bien else "\n" + texto), flush=True)
    for carpeta in ("mallas", "imagenes", "baldosas"):
        (HERRAMIENTAS / carpeta).mkdir(parents=True, exist_ok=True)
    for glb in (AQUI / "sal").glob("*.glb"):
        if "_" not in glb.stem and "Losa" not in glb.stem:  # sin respaldos ni muestras de piso
            shutil.copy(glb, HERRAMIENTAS / "mallas")
            shutil.copy(glb.with_suffix(".json"), HERRAMIENTAS / "mallas")
    for imagen in (AQUI / "imagenes").glob("*.png"):
        if imagen.stem != "Iconos" and not re.search("_hoja|_panorama|_vista", imagen.stem):  # ésas son para mirarlas
            shutil.copy(imagen, HERRAMIENTAS / "imagenes")
    if (AQUI / "imagenes/Iconos.png").exists():
        laminas.iconos(AQUI / "imagenes", HERRAMIENTAS / "imagenes")
    if (AQUI / "sal/baldosas").exists():
        shutil.copytree(AQUI / "sal/baldosas", HERRAMIENTAS / "baldosas", dirs_exist_ok=True)
    sys.exit(1 if mal else 0)


if __name__ == "__main__":
    main()
