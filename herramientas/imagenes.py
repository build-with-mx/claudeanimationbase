#!/usr/bin/env python3
"""Sube a Roblox imágenes sueltas (cielos, fuego, humo, iconos…) para que el juego las use por su nombre.

    python3 herramientas/imagenes.py roblox/<juego> <carpeta con los .png> Llama Humo CieloRuinas_Ft …

Hay que decir cuáles: en esas carpetas suele haber también fotos de prueba. Con `CieloRuinas` a secas suben sus seis caras
(_Ft _Bk _Lf _Rt _Up _Dn). Sólo sube lo que cambió: Roblox no deja corregir una imagen ya subida, cada cambio es una nueva.

Los números se guardan en .herramientas/nube/<juego>.json, que no va a git; `nube.py publicar` se los pone al archivo que sube
y el juego las pide con Compartido/Imagenes. Para dejar de usar una: `--quitar Llama …`.
"""

import hashlib
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from modelos import subir  # noqa: E402
from nube import Falla, Juego  # noqa: E402

CARAS = ("Ft", "Bk", "Lf", "Rt", "Up", "Dn")
A_LA_VEZ = 3
INTENTOS = 4


def main() -> None:
    args = sys.argv[1:]
    if len(args) < 3:
        sys.exit(__doc__)
    juego, pide = Juego(args[0], None), args[2:]
    guardadas = juego.d.setdefault("imagenes", {})
    if args[1] == "--quitar":
        for nombre in pide:
            print(f"  {nombre}: {'ya no se usa' if guardadas.pop(nombre, None) else 'no estaba'}")
        juego.guardar()
        return
    carpeta = Path(args[1])
    nombres = []
    for n in pide:
        nombres += [n] if (carpeta / f"{n}.png").exists() else [f"{n}_{c}" for c in CARAS]
    faltan = [n for n in nombres if not (carpeta / f"{n}.png").exists()]
    if faltan:
        raise Falla(f"no están en {carpeta}: {', '.join(faltan)}")
    candado, mal = threading.Lock(), []

    def una(n: str) -> None:
        archivo = carpeta / f"{n}.png"
        huella = hashlib.sha256(archivo.read_bytes()).hexdigest()[:16]
        if guardadas.get(n, {}).get("huella") == huella:
            print(f"  {n}: ya está subida tal cual")
            return
        for intento in range(1, INTENTOS + 1):
            try:
                numero = subir(juego, archivo, f"{juego.carpeta.name} · {n}", "Image")
                break
            except Falla as e:
                if intento == INTENTOS or " 429 " not in f"{e} ":
                    mal.append(f"{n}: {e}")
                    return
                time.sleep(15 * intento)  # Roblox pide ir más despacio
        with candado:
            guardadas[n] = {"id": numero, "huella": huella}
            juego.guardar()

    with ThreadPoolExecutor(A_LA_VEZ) as grupo:
        list(grupo.map(una, nombres))
    if mal:
        raise Falla("no subieron:\n  " + "\n  ".join(mal))


if __name__ == "__main__":
    try:
        main()
    except Falla as e:
        sys.exit(f"MAL  {e}")
