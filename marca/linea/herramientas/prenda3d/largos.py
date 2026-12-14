"""Sobre una foto de cuerpo entero (estudio.py --tomas cuerpo-frente), marca hasta dónde llegaría la prenda
con otros largos, para decidir el largo sin volver a simular.

Uso:  python3 largos.py <carpeta_sim> <foto_cuerpo.png> <salida.jpg> [largos_en_cm ...]
Ej.:  python3 largos.py SIM SIM/estudio/cuerpo-frente.png largos.jpg 76 84

La línea llena es el largo simulado (el de la foto); las punteadas, los otros largos que se pidan.
La altura del bajo se lee de la simulación (orilla del frente, al centro) y los otros largos se marcan a la
distancia que les toca, suponiendo que la prenda cuelga igual. Es una guía para decidir, no una simulación.
La foto debe ser la toma "cuerpo-frente" de estudio.py tal cual (cuadrada); aquí se recorta a lo alto. Qué
abarca la foto se lee del .json que estudio.py guarda junto a ella (<foto>.json); si falta, se supone el
encuadre actual de esas tomas (1920 mm centrados a 860 mm del piso).
"""
import sys, os, json
import numpy as np
from PIL import Image, ImageDraw, ImageFont

SIM, FOTO, SAL = sys.argv[1:4]
otros = [float(x) for x in sys.argv[4:]]
ALTO_MM, CENTRO_MM = 1920.0, 860.0                  # lo que abarca la toma de cuerpo entero (EXTRA en estudio.py)
if os.path.exists(os.path.splitext(FOTO)[0] + '.json'):
    enc = json.load(open(os.path.splitext(FOTO)[0] + '.json')); ALTO_MM, CENTRO_MM = float(enc['alto_mm']), float(enc['centro_mm'])

# altura del bajo en la simulación: orilla de abajo del frente, en su franja central
V = []; UV = []; g = {}; act = None
for ln in open(os.path.join(SIM, 'prenda.obj')):
    p = ln.split()
    if not p: continue
    if p[0] == 'v': V.append([float(x) for x in p[1:4]])
    elif p[0] == 'vt': UV.append([float(x) for x in p[1:3]])
    elif p[0] == 'o': act = p[1]; g[act] = {}
    elif p[0] == 'f':
        for q in p[1:4]:
            a = q.split('/'); g[act][int(a[0]) - 1] = int(a[1]) - 1
V = np.array(V); UV = np.array(UV)
isla = [i for i in json.load(open(os.path.join(SIM, 'uv.json')))['islands'] if i['name'] == 'Frente'][0]
iv = np.array(list(g['Frente'].keys())); it = np.array([g['Frente'][k] for k in iv])
loc = (UV[it] - np.array(isla['offset'])) / isla['scale']; w = isla['size_mm'][0]
orilla = (loc[:, 1] < loc[:, 1].min() + 2) & (np.abs(loc[:, 0] - w / 2) < 120)
y_bajo = float(V[iv[orilla], 1].mean())
largo = (json.load(open(os.path.join(SIM, 'pattern.json')))['medidas']['L'] - 6) / 10     # cm de la prenda real (la del simulador lleva 6 mm más)

im = Image.open(FOTO).convert('RGB'); lado = im.size[0]; k = lado / ALTO_MM
fila = lambda y_mm: lado / 2 - (y_mm - CENTRO_MM) * k
x0, x1 = int(lado / 2 - 560 * k), int(lado / 2 + 560 * k)                                  # recorte a lo alto
d = ImageDraw.Draw(im, 'RGBA')
def letra(tam, negra=False):
    for ruta in ('/usr/share/fonts/opentype/inter/Inter-%s.otf' % ('SemiBold' if negra else 'Regular'),
                 '/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf' % ('-Bold' if negra else '')):
        if os.path.exists(ruta): return ImageFont.truetype(ruta, tam)
    return ImageFont.load_default()
T = int(lado * 0.0150); medio = HC_MM = json.load(open(os.path.join(SIM, 'pattern.json')))['medidas']['HC']
xi, xd = lado / 2 - (medio - 5) * k, lado / 2 + (medio - 5) * k          # la raya cruza el cuerpo de la prenda, de costado a costado
xr = x1 - int(lado * 0.088)                                                # a la derecha, fuera de las manos, va la regla con los rótulos
OSC, CLARO = (30, 30, 32, 255), (255, 255, 255, 255)

def raya(x_ini, x_fin, y, punteada, grueso):
    tramos = [(x_ini, x_fin)]
    if punteada:
        paso = lado * 0.0085; tramos = []; x = x_ini
        while x < x_fin: tramos.append((x, min(x + paso * 0.58, x_fin))); x += paso
    for a_, b_ in tramos:                                                  # borde oscuro y centro claro: se ve sobre la tela negra y sobre el maniquí
        d.line([a_ - 1, y, b_ + 1, y], fill=(20, 20, 22, 170), width=grueso + 2); d.line([a_, y, b_, y], fill=CLARO, width=grueso)

def marca(y_mm, texto, actual):
    y = fila(y_mm); g_ = max(2, lado // 640) if actual else max(2, lado // 800)
    raya(xi, xd, y, not actual, g_)
    d.line([xr, y, xr + lado * 0.012, y], fill=OSC, width=g_)              # marca en la regla
    f = letra(T, actual); d.text((xr + lado * 0.018, y), texto, font=f, fill=OSC, anchor='lm')

otros = [c for c in sorted(otros) if abs(c - largo) >= 0.5]
for c in otros: marca(y_bajo - (c - largo) * 10, '%g cm' % c, False)
marca(y_bajo, '%g cm' % largo, True)

# leyenda arriba a la izquierda (ahí la toma está vacía): qué es cada raya
lx, ly, salto, tramo = x0 + lado * 0.024, lado * 0.034, T * 1.6, lado * 0.036
d.text((lx, ly), 'Largo de la prenda', font=letra(T, True), fill=OSC, anchor='lm')
for i, (punteada, texto) in enumerate([(False, '%g cm · el de esta foto' % largo)] + ([(True, 'otros largos · solo de guía')] if otros else [])):
    y = round(ly + salto * (i + 1))
    raya(lx, lx + tramo, y, punteada, max(2, lado // 800)); d.text((lx + tramo + lado * 0.010, y), texto, font=letra(T), fill=OSC, anchor='lm')
im = im.crop((x0, 0, x1, lado))
im.save(SAL, quality=92)
print('bajo de la simulación a %.0f mm del piso; largo de la prenda %g cm; guardado %s (%d × %d)' % (y_bajo, largo, SAL, im.size[0], im.size[1]))
