"""Salida y revisión comunes de los estampados góticos (dos tintas: vino y contorno casi negro).

Cada pieza se dibuja en su propio Lienzo (mm, origen al centro, y hacia abajo) y se exporta con
`salida()`, con las mismas convenciones que `reliq-chamarra/graficos/cruces/comun_cruces.py`:
  png/NN-nombre.png               vino + contorno oscuro, fondo transparente, 300 dpi
  png/NN-nombre-sin-contorno.png  solo vino (una tinta), fondo transparente, 300 dpi
  svg/NN-nombre.svg               vector a tamaño real con capas «contorno» y «vino»
  svg/NN-nombre.pdf               PDF con tintas directas («Vino», «Contorno») para serigrafía
  vistas/NN-nombre-fondo1/2.png   vista previa sobre gris (#9b9b9b) y sobre negro (#161616)
"""
import math
import os
import shutil
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, '..', '..', '..'))
sys.path.insert(0, os.path.join(RAIZ, 'marca', 'linea', 'herramientas', 'graficos'))

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

import dibujo as D  # noqa: E402

PNG = os.path.join(AQUI, 'png')
SVG = os.path.join(AQUI, 'svg')
VISTAS = os.path.join(AQUI, 'vistas')

VINO = '#6f1523'
CONTORNO = '#140b0d'
FONDOS = ('#9b9b9b', '#161616')

# anillo oscuro por grupo (drawing-rules.md, ley 1): espaldas 0.9 (como las espaldas Reliq, con
# achurado fino), pecho 1.2, detalles 0.9 (el mínimo: en piezas de 3-10 cm más pesa demasiado)
ANILLO = {'a': 0.9, 'b': 1.2, 'c': 0.9}


def salida(L, num, nombre, titulo, anillo, vistas=True, limpio=True):
    base = '%02d-%s' % (num, nombre)
    if limpio:
        limpiar(L, isla_mm2=2.0, agujero_mm2=0.25)
    if L.tinta_px() <= 0:
        raise SystemExit('lienzo vacío: ' + base)
    for d in (PNG, SVG, VISTAS):
        os.makedirs(d, exist_ok=True)
    r1 = D.exportar(L, SVG, base, titulo=titulo, contorno_mm=anillo, color=VINO, color_contorno=CONTORNO)
    r2 = D.exportar(L, SVG, base + '-sin-contorno', titulo=titulo + ' (sin contorno)', contorno_mm=0,
                    color=VINO)
    shutil.move(r1['png'], os.path.join(PNG, base + '.png'))
    shutil.move(r2['png'], os.path.join(PNG, base + '-sin-contorno.png'))
    os.remove(r2['svg'])   # el SVG con capas ya trae la versión sin contorno (ocultar la capa)
    D.pdf_y_vistas([r1['svg']], VISTAS if vistas else None, fondos=FONDOS, ancho_px=1000)
    D.pdf_tintas(r1['svg'], os.path.join(SVG, base + '.pdf'))   # reemplaza el PDF de Chromium
    print('%s: %.0f x %.0f mm, %d curvas, %d contornos' % (base, r1['ancho_mm'], r1['alto_mm'],
                                                           r1['nodos'], r1['contornos']))
    revisar(os.path.join(PNG, base + '.png'), r1['ancho_mm'], r1['alto_mm'])
    return r1


def revisar(ruta, ancho_mm, alto_mm):
    """Comprueba el PNG: RGBA, 300 dpi, alfa solo 0/255, esquinas transparentes, medida exacta,
    solo las dos tintas; imprime la parte oscura de la tinta."""
    im = Image.open(ruta)
    a = np.asarray(im)
    esperado = (round(ancho_mm / 25.4 * 300), round(alto_mm / 25.4 * 300))
    al = a[..., 3]
    tinta = al > 0
    colores = {tuple(v) for v in np.unique(a[tinta][:, :3], axis=0)}
    oscuro = tinta & (a[..., 0] < 60)
    fallas = []
    if im.mode != 'RGBA':
        fallas.append('modo ' + im.mode)
    if tuple(round(v) for v in im.info.get('dpi', (0, 0))) != (300, 300):
        fallas.append('dpi %s' % (im.info.get('dpi'),))
    if set(np.unique(al)) - {0, 255}:
        fallas.append('alfa semitransparente')
    if any(al[y, x] for y in (0, -1) for x in (0, -1)):
        fallas.append('esquina con tinta')
    if im.size != esperado:
        fallas.append('medida %s != %s' % (im.size, esperado))
    if colores - {(0x6f, 0x15, 0x23), (0x14, 0x0b, 0x0d)}:
        fallas.append('colores de más: %s' % sorted(colores)[:4])
    borde = np.concatenate([al[0], al[-1], al[:, 0], al[:, -1]])
    if borde.any():
        fallas.append('tinta tocando el borde del lienzo')
    print('  %s  %d x %d px  oscuro %.0f %%  %s' % (os.path.basename(ruta), im.width, im.height,
                                                   100 * oscuro.sum() / max(1, tinta.sum()),
                                                   'OK' if not fallas else 'FALLAS: ' + '; '.join(fallas)))
    return not fallas


def piezas_pedidas(todas):
    """Números de pieza de la línea de comandos (ninguno = todas)."""
    pedidas = [int(v) for v in sys.argv[1:]] if len(sys.argv) > 1 else sorted(todas)
    for n in pedidas:
        if n not in todas:
            raise SystemExit('no hay pieza %d en este grupo (hay: %s)' % (n, sorted(todas)))
    return pedidas


# ---------------------------------------------------------------- utilidades de máscara

def espejar(L, desde_izq=True):
    """Simetría exacta del lienzo: la mitad derecha es el espejo de la izquierda (quita
    diferencias de medio píxel del rasterizado en piezas simétricas por construcción)."""
    m = np.asarray(L.img).copy()
    h = m.shape[1] // 2
    if desde_izq:
        m[:, m.shape[1] - h:] = m[:, :h][:, ::-1]
    else:
        m[:, :h] = m[:, m.shape[1] - h:][:, ::-1]
    L.img = Image.fromarray(m)
    L.d = ImageDraw.Draw(L.img)


def mascara_de(L, formas):
    """Máscara booleana (a la resolución de dibujo del lienzo) de unas formas."""
    im = Image.new('L', L.img.size, 0)
    d = ImageDraw.Draw(im)
    for p in D._lista(formas):
        if len(p) >= 3:
            d.polygon(L._px(p), fill=255)
    return np.asarray(im) >= 128


def islas(m, minimo_px):
    """Etiqueta componentes 4-conexas de m (bool) y devuelve una máscara sin las menores que
    minimo_px. Sin scipy: unión de rachas por filas."""
    H, W = m.shape
    padre = []

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i
    etiquetas = np.zeros((H, W), np.int32)
    prev = []
    for y in range(H):
        fila = m[y]
        dif = np.diff(np.concatenate([[0], fila.astype(np.int8), [0]]))
        ini, fin = np.nonzero(dif == 1)[0], np.nonzero(dif == -1)[0]
        act = []
        j = 0
        for a, b in zip(ini, fin):
            lab = len(padre)
            padre.append(lab)
            while j < len(prev) and prev[j][1] <= a:
                j += 1
            k = j
            while k < len(prev) and prev[k][0] < b:
                ra, rb = raiz(prev[k][2]), raiz(lab)
                if ra != rb:
                    padre[max(ra, rb)] = min(ra, rb)
                k += 1
            act.append((a, b, lab))
            etiquetas[y, a:b] = lab + 1
        prev = act
    if not padre:
        return m.copy()
    r = np.array([raiz(i) for i in range(len(padre))])
    lab = np.where(etiquetas > 0, r[np.maximum(etiquetas - 1, 0)] + 1, 0)
    cuenta = np.bincount(lab.ravel())
    grande = cuenta >= minimo_px
    grande[0] = False
    return grande[lab]


def limpiar(L, isla_mm2=1.0, agujero_mm2=0.6):
    """Quita islas de tinta menores que isla_mm2 y rellena agujeros menores que agujero_mm2."""
    m = np.asarray(L.img) >= 128
    k2 = L.k * L.k
    m = islas(m, int(isla_mm2 * k2))
    m = ~islas(~m, int(agujero_mm2 * k2))
    L.img = Image.fromarray((m * 255).astype(np.uint8))
    L.d = ImageDraw.Draw(L.img)


def lienzo_cm(ancho_cm, alto_cm, px_mm=10, sobre=3):
    """Lienzo de ancho × alto cm exactos (el PNG mide cm / 2.54 × 300 px)."""
    return D.Lienzo(ancho_cm * 10, alto_cm * 10, px_mm=px_mm, sobre=sobre)
