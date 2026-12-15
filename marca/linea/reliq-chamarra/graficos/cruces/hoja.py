"""Hoja de muestra con todas las cruces (para elegir): vistas/hoja-cruces-gris.png y -negro.png.

python3 marca/linea/reliq-chamarra/graficos/cruces/hoja.py
"""
import glob
import os
import re

from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
PNG = os.path.join(AQUI, 'png')
VISTAS = os.path.join(AQUI, 'vistas')
FUENTE = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'


def hoja(fondo, nombre, columnas=4, celda=(420, 560), alto_cruz=470):
    rutas = sorted(p for p in glob.glob(os.path.join(PNG, 'cruz-*.png')) if 'sin-contorno' not in p)
    if not rutas:
        raise SystemExit('no hay cruces en ' + PNG)
    filas = (len(rutas) + columnas - 1) // columnas
    W, H = columnas * celda[0], filas * celda[1]
    im = Image.new('RGB', (W, H), fondo)
    d = ImageDraw.Draw(im)
    try:
        f = ImageFont.truetype(FUENTE, 22)
    except OSError:
        f = ImageFont.load_default(size=22)
    claro = sum(int(fondo[i:i + 2], 16) for i in (1, 3, 5)) > 300
    texto = '#2a2a2a' if claro else '#bdbdbd'
    for i, r in enumerate(rutas):
        c = Image.open(r).convert('RGBA')
        k = alto_cruz / c.height
        if c.width * k > celda[0] - 30:
            k = (celda[0] - 30) / c.width
        c = c.resize((max(1, round(c.width * k)), max(1, round(c.height * k))), Image.LANCZOS)
        x0 = (i % columnas) * celda[0]
        y0 = (i // columnas) * celda[1]
        im.paste(c, (x0 + (celda[0] - c.width) // 2, y0 + 15 + (alto_cruz - c.height) // 2), c)
        m = re.match(r'cruz-(\d+)-(.+)\.png', os.path.basename(r))
        etiqueta = '%s  %s' % (m.group(1), m.group(2)) if m else os.path.basename(r)
        tw = d.textlength(etiqueta, font=f)
        d.text((x0 + (celda[0] - tw) / 2, y0 + celda[1] - 52), etiqueta, fill=texto, font=f)
    os.makedirs(VISTAS, exist_ok=True)
    salida = os.path.join(VISTAS, nombre)
    im.save(salida, optimize=True)
    print(salida, im.size)
    return salida


if __name__ == '__main__':
    hoja('#9b9b9b', 'hoja-cruces-gris.png')
    hoja('#161616', 'hoja-cruces-negro.png')
