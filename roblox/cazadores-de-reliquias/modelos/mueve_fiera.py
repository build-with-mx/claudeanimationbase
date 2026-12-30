"""Una fiera movida con las animaciones de verdad del juego → sal/<Tipo>_mueve.jpg (de lado) y sal/<Tipo>_mueve3.jpg (de tres cuartos).
    python mueve_fiera.py LoboCristal [lado|tresq|frente]"""
import sys
from mueve import *
from PIL import Image, ImageDraw, ImageFont
VELOCIDAD = {"LoboCristal": 19, "Alfa": 17, "LoboPrueba": 19}
def hojas(n, vistas=("lado", "tresq"), tam=(300, 230), zoom=.62):
    v = VELOCIDAD[n]; filas, m, guion, t = [], [], [], 0.
    def fila(que, pasos, momentos, dura):
        nonlocal t
        filas.append(que); guion.extend(pasos); m.extend([t + x for x in momentos]); t += dura
    fila("REPOSO", [("espera", 4.4)], [.1, .75, 1.3, 1.6, 2.5, 3.0, 3.5, 4.2], 4.4)
    fila("TROTE", [("anda", 1.6, v / 2)], [1.0 + .065 * i for i in range(8)], 1.6)
    fila("GALOPE", [("anda", 1.6, v)], [1.0 + .055 * i for i in range(8)], 1.6)
    guion.append(("espera", .8)); t += .8
    for k, que in enumerate(("MORDIDA CON SALTO", "DENTELLADA", "ZARPAZO")):
        r = .55; fila(que, [("turno", 0, "golpe", k), ("hace", "golpe", r, r + 1.0)], [.14, .3, .42, .5, r, r + .1, r + .26, r + .5], r + 1.0)
    fila("ALERTA", [("hace", "alerta", .5, 1.4)], [.12, .3, .42, .5, .58, .68, .85, 1.1], 1.4)
    fila("AULLIDO", [("hace", "aullido", 1.0, 2.2)], [.2, .45, .7, .9, 1.0, 1.2, 1.45, 1.9], 2.2)
    fila("PREPARA EMBESTIDA", [("hace", "carga", .9, 1.3)], [.15, .3, .45, .6, .75, .85, .92, 1.1], 1.3)
    guion.append(("espera", .4)); t += .4
    fila("POR LOS AIRES Y CAE", [("vuela", 1.5)], [.08, .2, .35, .5, .64, .74, .85, 1.1], 1.5)
    E = escena([(n, 0, 0, guion)])
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15); salen = []
    for vista in vistas:
        s = f"{SAL}/{n}_mueve{'' if vista == 'lado' else '_' + vista}.jpg"
        hoja(E, s, momentos=m, columnas=8, tam=tam, vista=vista, zoom=zoom, partes=2); im = Image.open(s); d = ImageDraw.Draw(im)
        for i, q in enumerate(filas): d.text((8, (i + 1) * tam[1] - 24), q, fill="#ffe27a", font=f, stroke_width=3, stroke_fill="#000")
        im.save(s, quality=88); salen.append(s)
    return salen
if __name__ == "__main__":
    print(hojas(sys.argv[1], tuple(sys.argv[2:]) or ("lado", "tresq")))
