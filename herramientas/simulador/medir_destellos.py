#!/usr/bin/env python3
"""¿Parpadea demasiado? Filma una pelea con cada jefe, como la ve quien juega, y cuenta los destellos.

    python3 herramientas/simulador/medir_destellos.py roblox/cazadores-de-reliquias                          # los nueve jefes, 7 segundos de cada uno
    python3 herramientas/simulador/medir_destellos.py roblox/cazadores-de-reliquias JefeFenix:Fuego amigos=3  # uno, con ese poder y tres amigos
    …/medir_destellos.py roblox/cazadores-de-reliquias escena=muerte dur=5                                    # cómo caen (o escena=fase: cómo se enfurecen)

Se cuentan como en la televisión: un destello es que la luz suba y baje 10 % o más, al mismo tiempo, en un cuarto de la pantalla. Más de tres
en un segundo le pueden hacer daño a quien es sensible a la luz. Lo que sólo se mueve no cuenta: unas partes se aclaran mientras otras se
oscurecen. Termina con error si alguna pelea se pasa. Tarda como tres minutos por pelea; los cuadros quedan en .herramientas/destellos/.
Con la vista `pruebas/vistas/destellos.luau` del juego. Pide `numpy` y `pillow`.
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parent.parent
VISTA, CUADROS = RAIZ / ".herramientas/vista", RAIZ / ".herramientas/destellos"
CPS, LIMITE, ANCHO, ALTO = 30, 3, 16, 8  # la pantalla se mira en 16×8 zonas: así no cuentan ni el temblor de la cámara ni el dibujo fino
PODER = dict(JefePiedra="Rayo", JefeAlba="Fuego", JefeFaraon="Runas", JefeAutomata="Hielo", JefeGuerra="Sombra", JefeFenix="Maldicion",
             JefeLeviatan="Cosmos", JefeDragon="Rayo", JefeDios="Fuego")


def filma(juego: str, jefe: str, poder: str, datos: dict) -> Path:
    for p in VISTA.glob("destellos-*.png"):
        p.unlink()
    orden = [sys.executable, str(AQUI / "simular.py"), juego, "destellos", "--vista", "--corto"]
    for k, v in (datos | {"tipo": jefe, "familia": poder}).items():
        orden += ["--dato", f"{k}={v}"]
    r = subprocess.run(orden, capture_output=True, text=True)
    fotos = sorted(VISTA.glob("destellos-*.png"))
    if not fotos:
        sys.exit(f"{jefe}: no se pudo filmar\n{r.stdout[-1500:]}{r.stderr[-500:]}")
    carpeta = CUADROS / "-".join([jefe, poder, *(f"{k}{v}" for k, v in datos.items())])
    shutil.rmtree(carpeta, ignore_errors=True)
    carpeta.mkdir(parents=True)
    for p in fotos:
        shutil.move(p, carpeta / (p.stem.rsplit("-", 1)[1] + ".png"))
    return carpeta


def luz(carpeta: Path) -> np.ndarray:
    """La luz de cada zona en cada cuadro, de 0 a 1."""
    lista = []
    for p in sorted(carpeta.glob("*.png")):
        foto = Image.open(p).convert("RGB")
        if lista and (np.asarray(foto).max(2) == 0).mean() > 0.4:  # la escena entera en negro puro es falla de la foto, no del juego
            lista.append(lista[-1])
            continue
        a = np.asarray(foto.resize((ANCHO * 12, ALTO * 11), Image.BOX), np.float32) / 255
        a = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4) @ np.array([0.2126, 0.7152, 0.0722], np.float32)
        lista.append(a.reshape(ALTO, 11, ANCHO, 12).mean((1, 3)))
    return np.stack(lista)


def cambios(x: np.ndarray) -> list:
    """Los cuadros en que una zona ya subió (+1) o bajó (-1) 10 % desde su último extremo."""
    menor = mayor = x[0]
    sentido, salen = 0, []
    for k in range(1, len(x)):
        menor, mayor = min(menor, x[k]), max(mayor, x[k])
        if sentido <= 0 and x[k] - menor >= 0.1 and menor < 0.8:
            salen.append((k, 1))
            sentido, mayor = 1, x[k]
        elif sentido >= 0 and mayor - x[k] >= 0.1 and x[k] < 0.8:
            salen.append((k, -1))
            sentido, menor = -1, x[k]
    return salen


def cuenta(v: np.ndarray) -> tuple:
    """(destellos en el peor segundo, en qué segundo empieza, qué parte de la pantalla cambia de golpe cuando más)."""
    n = len(v)
    sube, baja = np.zeros(n + 2, int), np.zeros(n + 2, int)
    for y in range(ALTO):
        for x in range(ANCHO):
            for k, s in cambios(v[:, y, x]):
                (sube if s > 0 else baja)[k] += 1
    neto = np.array([(sube[max(0, k - 2):k + 1] - baja[max(0, k - 2):k + 1]).sum() for k in range(n)])  # lo que cambia en 0.1 s
    alternos = []
    for k in range(n):
        s = 1 if neto[k] >= ANCHO * ALTO / 4 else -1 if neto[k] <= -ANCHO * ALTO / 4 else 0
        if s and (not alternos or alternos[-1][1] != s):
            alternos.append((k, s))
    por = [sum(1 for k, _ in alternos if j <= k < j + CPS) / 2 for j in range(n)]
    peor = int(np.argmax(por))
    return por[peor], peor / CPS, float(np.abs(neto).max()) / (ANCHO * ALTO)


def main() -> None:
    juego, pide = sys.argv[1], [a for a in sys.argv[2:] if "=" not in a]
    datos = dict(a.split("=", 1) for a in sys.argv[2:] if "=" in a)
    todos = re.findall(r'"(\w+)"', re.search(r"OrdenJefes = \{(.*?)\}", (Path(juego) / "src/shared/Config.luau").read_text("utf-8"), re.S)[1])
    mal = []
    for x in pide or todos:
        jefe, _, poder = x.partition(":")
        poder = poder or PODER.get(jefe, "Rayo")
        veces, cuando, parte = cuenta(luz(filma(juego, jefe, poder, datos)))
        print(f"{jefe:14} con {poder:10} {veces:.1f} destellos en el peor segundo (desde el {cuando:.1f}) · lo que más cambia de golpe: {parte * 100:.0f}% de la pantalla", flush=True)
        if veces > LIMITE:
            mal.append(jefe)
    if mal:
        sys.exit(f"Parpadean demasiado: {', '.join(mal)}")


if __name__ == "__main__":
    main()
