"""Hojas de contacto: todas las piezas de un grupo a la misma escala, sobre gris y sobre negro.

Uso:  python3 marca/linea/estampados-goticos/hoja.py

Sale vistas/hoja-grandes.png, vistas/hoja-medianos.png y vistas/hoja-detalles.png. En cada hoja
la fila de arriba es sobre prenda gris (#9b9b9b) y la de abajo sobre prenda negra (#161616); los
tamaños se ven en proporción real entre sí (la regla de abajo mide 10 cm).
"""
import glob
import os
import re

from PIL import Image, ImageDraw

from comun import PNG, VISTAS, FONDOS

GRUPOS = {
    'grandes': (range(1, 5), 2.2),     # (números de pieza, px por mm en la hoja)
    'medianos': (range(5, 10), 2.6),
    'detalles': (range(10, 19), 3.2),
}
SEP = 40


def piezas(nums):
    out = []
    for ruta in sorted(glob.glob(os.path.join(PNG, '[0-9][0-9]-*.png'))):
        nombre = os.path.basename(ruta)
        if nombre.endswith('-sin-contorno.png'):
            continue
        if int(re.match(r'(\d+)', nombre).group(1)) in nums:
            out.append(ruta)
    return out


def hoja(nombre, nums, px_mm):
    imgs = []
    for ruta in piezas(nums):
        im = Image.open(ruta)
        k = px_mm * 25.4 / 300
        imgs.append(im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS))
    if not imgs:
        return None
    ancho = sum(i.width for i in imgs) + SEP * (len(imgs) + 1)
    alto_fila = max(i.height for i in imgs) + 2 * SEP
    regla = 40
    H = 2 * alto_fila + regla
    out = Image.new('RGB', (ancho, H), FONDOS[0])
    d = ImageDraw.Draw(out)
    d.rectangle((0, alto_fila, ancho, 2 * alto_fila + regla), fill=FONDOS[1])
    for fila in range(2):
        x = SEP
        y0 = fila * alto_fila
        for im in imgs:
            out.paste(im, (x, y0 + (alto_fila - im.height) // 2), im)
            x += im.width + SEP
    # regla de 10 cm
    y = 2 * alto_fila + regla // 2
    x0, x1 = SEP, SEP + round(100 * px_mm)
    d.line((x0, y, x1, y), fill='#9b9b9b', width=3)
    for i in range(11):
        xi = x0 + round(i * 10 * px_mm)
        d.line((xi, y - (8 if i % 5 == 0 else 4), xi, y + (8 if i % 5 == 0 else 4)), fill='#9b9b9b', width=2)
    ruta = os.path.join(VISTAS, 'hoja-%s.png' % nombre)
    out.save(ruta)
    print(ruta, out.size, len(imgs), 'piezas')
    return ruta


if __name__ == '__main__':
    for n, (nums, px) in GRUPOS.items():
        hoja(n, nums, px)
