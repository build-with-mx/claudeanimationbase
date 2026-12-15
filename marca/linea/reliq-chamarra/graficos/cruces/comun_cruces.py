"""Salida común de las cruces góticas sueltas de la chamarra Reliq.

Cada cruz se dibuja en su propio Lienzo (mm, origen al centro, y hacia abajo) y se exporta con
`salida_cruz()`:
  png/cruz-NN-nombre.png               vino + contorno oscuro, fondo transparente, 300 dpi
  png/cruz-NN-nombre-sin-contorno.png  solo vino (1 tinta), fondo transparente, 300 dpi
  svg/cruz-NN-nombre.svg (+ .pdf)       vector con capas «contorno» y «vino»
  vistas/cruz-NN-nombre-fondo1/2.png   vista previa sobre gris y sobre negro
"""
import os
import shutil
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..', '..', '..'))
sys.path.insert(0, os.path.join(RAIZ, 'marca', 'linea', 'herramientas', 'graficos'))

import numpy as np  # noqa: E402,F401
import dibujo as D  # noqa: E402

PNG = os.path.join(AQUI, 'png')
SVG = os.path.join(AQUI, 'svg')
VISTAS = os.path.join(AQUI, 'vistas')

VINO = '#6f1523'
CONTORNO = '#140b0d'
CONTORNO_MM = 1.4          # para cruces de ~200 mm de alto
FONDOS = ('#9b9b9b', '#161616')
ALTO_CRUZ = 200.0          # alto de cada cruz (sin contorno), mm


def salida_cruz(lienzo, num, nombre, titulo, vistas=True):
    base = 'cruz-%02d-%s' % (num, nombre)
    if lienzo.tinta_px() <= 0:
        raise SystemExit('lienzo vacío: ' + base)
    for d in (PNG, SVG, VISTAS):
        os.makedirs(d, exist_ok=True)
    r1 = D.exportar(lienzo, SVG, base, titulo=titulo, contorno_mm=CONTORNO_MM, color=VINO,
                    color_contorno=CONTORNO)
    r2 = D.exportar(lienzo, SVG, base + '-sin-contorno', titulo=titulo + ' (sin contorno)',
                    contorno_mm=0, color=VINO)
    shutil.move(r1['png'], os.path.join(PNG, base + '.png'))
    shutil.move(r2['png'], os.path.join(PNG, base + '-sin-contorno.png'))
    os.remove(r2['svg'])   # el SVG con capas ya trae la versión sin contorno (ocultar la capa)
    D.pdf_y_vistas([r1['svg']], VISTAS if vistas else None, fondos=FONDOS, ancho_px=900)
    print('%s: %.0f x %.0f mm, %d curvas, %d contornos' % (base, r1['ancho_mm'], r1['alto_mm'],
                                                           r1['nodos'], r1['contornos']))
    return r1
