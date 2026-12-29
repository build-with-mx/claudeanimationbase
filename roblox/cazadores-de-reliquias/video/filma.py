#!/usr/bin/env python3
"""Filma con el simulador las tomas del guion (QUE_FILMA, en guion.py): 30 cuadros por segundo, 540×960.

    python3 roblox/cazadores-de-reliquias/video/filma.py              # todas (≈12 minutos)
    python3 roblox/cazadores-de-reliquias/video/filma.py C_gua D_hie  # sólo ésas
    …/filma.py C_gua cps=3                                            # muestra rápida: tres cuadros por segundo

Los cuadros quedan en .herramientas/video/tomas/<toma>/000.png, 001.png…
"""
import shutil
import subprocess
import sys
import time

from guion import JUEGO, QUE_FILMA, RAIZ, TOMAS

VISTA = RAIZ / ".herramientas" / "vista"


def filma(toma, extra):
    vista, datos = QUE_FILMA[toma]
    datos = dict(x.split("=", 1) for x in datos.split()) | extra
    for p in VISTA.glob(f"{vista}-*.png"):
        p.unlink()
    orden = [sys.executable, "herramientas/simulador/simular.py", str(JUEGO.relative_to(RAIZ)), vista, "--vista", "--corto"]
    for k, v in datos.items():
        orden += ["--dato", f"{k}={v}"]
    r = subprocess.run(orden, cwd=RAIZ, capture_output=True, text=True)
    fotos = sorted(VISTA.glob(f"{vista}-*.png"))
    if not fotos:
        print(r.stdout[-1500:], r.stderr[-500:])
        return 0
    shutil.rmtree(TOMAS / toma, ignore_errors=True)
    (TOMAS / toma).mkdir(parents=True)
    for p in fotos:
        shutil.move(p, TOMAS / toma / (p.stem.rsplit("-", 1)[1] + ".png"))
    return len(fotos)


def main():
    extra = dict(x.split("=", 1) for x in sys.argv[1:] if "=" in x)
    tomas = [x for x in sys.argv[1:] if "=" not in x] or list(QUE_FILMA)
    mal = 0
    for t in tomas:
        antes = time.time()
        n = filma(t, extra)
        mal += n == 0
        print(f"{t}: {n} cuadros en {time.time() - antes:.0f} s", flush=True)
    sys.exit(1 if mal else 0)


main()
