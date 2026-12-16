"""Hoja de contacto de la familia NEO-TRIBAL: todas las piezas a la MISMA escala (su tamaño real
relativo), en tinta hueso sobre tela casi negra, con una regla de 10 cm y el nombre de cada pieza.

    python3 hoja_neotribal.py        → vistas/hoja-neotribal.png

Lee los PNG ya exportados (png/NN-nombre-hueso.png, 300 dpi), así que primero hay que correr
neotribal.py.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
PIEZAS = [('01-espalda', 'espalda'), ('04-hombro', 'hombro'), ('05-sigilo', 'sigilo de pecho'),
          ('03-manga', 'manga'), ('02-pierna-derecha', 'pierna derecha'),
          ('02-pierna-izquierda', 'pierna izquierda')]
PX_CM = 13.0                      # escala de la hoja (px por cm)
TELA = (0x15, 0x15, 0x15)
HUESO = (0xe8, 0xdf, 0xcc)
GRIS = (0x8a, 0x84, 0x78)
FUENTE = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'


def cargar(nombre):
    im = Image.open(os.path.join(AQUI, 'png', nombre + '-hueso.png'))
    dpi = im.info.get('dpi', (300, 300))[0]
    a = im.getchannel('A')
    w_cm, h_cm = a.size[0] / dpi * 2.54, a.size[1] / dpi * 2.54
    a = a.resize((max(1, round(w_cm * PX_CM)), max(1, round(h_cm * PX_CM))), Image.LANCZOS)
    return a, w_cm, h_cm


def main():
    f_nom = ImageFont.truetype(FUENTE, 17)
    f_med = ImageFont.truetype(FUENTE, 13)
    f_tit = ImageFont.truetype(FUENTE, 22)
    piezas = [(n, t) + cargar(n) for n, t in PIEZAS]
    sep, margen, pie = 55, 60, 70

    def rotulo(titulo, w_cm, h_cm):
        return '%s · %.1f × %.1f cm' % (titulo, w_cm, h_cm)

    # cada pieza ocupa lo que mida ella o su rótulo (lo que sea más ancho)
    lugar = [max(a.size[0], f_nom.getlength(n), f_med.getlength(rotulo(t, w, h)))
             for n, t, a, w, h in piezas]
    ancho = round(margen * 2 + sum(lugar) + sep * (len(piezas) - 1))
    alto_max = max(p[2].size[1] for p in piezas)
    alto = margen + 50 + alto_max + pie + 60
    hoja = Image.new('RGB', (ancho, alto), TELA)
    # textura leve de tela para que se lea como playera y no como pantalla
    rng = np.random.default_rng(1)
    ruido = (rng.normal(0, 2.2, (alto, ancho))).clip(-6, 6)
    base = np.asarray(hoja, np.float32) + ruido[..., None]
    hoja = Image.fromarray(base.clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(hoja)
    d.text((margen, margen - 20), 'NEO-TRIBAL  ·  todas las piezas a la misma escala (tamaño real '
           'relativo)', font=f_tit, fill=HUESO)
    x = margen
    y_base = margen + 50 + alto_max          # las piezas se alinean abajo
    color = Image.new('RGB', (1, 1), HUESO)
    for (nombre, titulo, a, w_cm, h_cm), w_lugar in zip(piezas, lugar):
        y = y_base - a.size[1]
        hoja.paste(color.resize(a.size), (round(x + (w_lugar - a.size[0]) / 2), y), a)
        d.text((x, y_base + 14), nombre, font=f_nom, fill=HUESO)
        d.text((x, y_base + 38), rotulo(titulo, w_cm, h_cm), font=f_med, fill=GRIS)
        x += w_lugar + sep
    # regla de 10 cm con marcas por centímetro
    rx, ry = margen, alto - 40
    L = round(10 * PX_CM)
    d.line([(rx, ry), (rx + L, ry)], fill=HUESO, width=2)
    for k in range(11):
        h = 10 if k in (0, 5, 10) else 5
        xx = rx + round(k * PX_CM)
        d.line([(xx, ry - h), (xx, ry)], fill=HUESO, width=2 if h == 10 else 1)
    d.text((rx + L + 12, ry - 14), '10 cm', font=f_med, fill=HUESO)
    ruta = os.path.join(AQUI, 'vistas', 'hoja-neotribal.png')
    hoja.save(ruta, optimize=True)
    print(ruta, hoja.size)


if __name__ == '__main__':
    main()
