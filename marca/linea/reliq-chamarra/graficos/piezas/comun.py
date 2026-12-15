"""Rutas, tintas y salida comunes de los gráficos de la chamarra Reliq.

Cada pieza es un script `piezas/<nombre>.py` que dibuja en un Lienzo y llama a `salida()`.
Se corre desde cualquier carpeta: python3 marca/linea/reliq-chamarra/graficos/piezas/<nombre>.py
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
GRAFICOS = os.path.dirname(AQUI)
RAIZ = os.path.abspath(os.path.join(GRAFICOS, '..', '..', '..', '..'))
sys.path.insert(0, os.path.join(RAIZ, 'marca', 'linea', 'herramientas', 'graficos'))

import numpy as np  # noqa: E402
import dibujo as D  # noqa: E402

ARCHIVOS = os.path.join(GRAFICOS, 'archivos')   # SVG, PDF y PNG 300 dpi (lo que se entrega)
VISTAS = os.path.join(GRAFICOS, 'vistas')       # vistas previas sobre gris y sobre negro

VINO = '#6f1523'       # tinta principal: rojo vino
CONTORNO = '#140b0d'   # contorno casi negro, como el borde de las letras RELIQ
CONTORNO_MM = 0.9      # grosor del contorno
FONDOS = ('#9b9b9b', '#161616')  # gris como la chamarra de la maqueta, y negro lavado


def salida(lienzo, nombre, titulo, contorno_mm=CONTORNO_MM, vistas=True, ancho_px=1000):
    """Exporta la pieza: archivos/<nombre>.svg/.pdf/-300dpi.png y vistas/<nombre>-fondo1/2.png."""
    if lienzo.tinta_px() <= 0:
        raise SystemExit('lienzo vacío: ' + nombre)
    r = D.exportar(lienzo, ARCHIVOS, nombre, titulo=titulo, contorno_mm=contorno_mm,
                   color=VINO, color_contorno=CONTORNO)
    D.pdf_y_vistas([r['svg']], VISTAS if vistas else None, fondos=FONDOS, ancho_px=ancho_px)
    print('%s: %.0f x %.0f mm, %d curvas, %d contornos' % (nombre, r['ancho_mm'], r['alto_mm'],
                                                           r['nodos'], r['contornos']))
    return r
