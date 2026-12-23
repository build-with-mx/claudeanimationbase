"""Le pone nombres, zonas y cofres a la vista aérea del mapa.
Primero se dibuja el mapa:  python3 herramientas/simulador/simular.py roblox/cazadores-de-reliquias plano --vista
y luego los nombres:        python3 roblox/cazadores-de-reliquias/pruebas/plano.py salida.png"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
RAIZ = str(Path(__file__).resolve().parents[3] / ".herramientas") + "/"
FUENTE = RAIZ + "fuente/paquete/package/files/fredoka-one-latin-400-normal.woff2"
E = 2  # se dibuja al doble y se reduce: bordes suaves
im = Image.open(RAIZ + "vista/plano-000-plano.png").convert("RGB")
W, H = im.size
im = im.resize((W * E, H * E), Image.LANCZOS)
capa = Image.new("RGBA", im.size)
d = ImageDraw.Draw(capa)
letra = lambda t: ImageFont.truetype(FUENTE, int(t * E))
P = lambda x, z: ((600 + x * 1.4277) * E, (850 + (z + 101) * 1.4277) * E)

def zona(x0, x1, z0, z1, color, relleno=26):
    a, b = P(x0, z0), P(x1, z1)
    d.rounded_rectangle([*a, *b], radius=10 * E, outline=(*color, 255), width=4 * E, fill=(*color, relleno))

def panel(x, y, w, titulo, lineas, color, t=30, s=20, centro=False):
    alto = 12 + t * 1.12 + len(lineas) * s * 1.28 + 10
    d.rounded_rectangle([x * E, y * E, (x + w) * E, (y + alto) * E], radius=12 * E, fill=(12, 12, 22, 218), outline=(*color, 255), width=int(2.5 * E))
    def pon(texto, yy, tam, c):
        f = letra(tam)
        while d.textlength(texto, font=f) > (w - 20) * E:
            tam -= 0.5
            f = letra(tam)
        d.text(((x + w / 2) * E if centro else (x + 11) * E, yy * E), texto, font=f, fill=c, anchor="ma" if centro else "la")
    pon(titulo, y + 8, t, color)
    for i, l in enumerate(lineas):
        pon(l, y + 12 + t * 1.12 + i * s * 1.28, s, (240, 240, 248))
    return y + alto

VERDE, AGUA, ORO, FUEGO, ROJO, CREMA = (150, 222, 110), (110, 226, 214), (255, 205, 90), (255, 140, 70), (255, 92, 80), (255, 236, 190)
zona(-200, 200, -480, -80, VERDE, 0)
zona(-90, 90, -80, 80, CREMA, 0)
zona(-200, 200, 140, 460, ROJO, 0)
zona(-80, 80, -640, -480, AGUA, 0)
zona(-386, -226, -340, -180, ORO, 0)
zona(226, 386, -340, -180, FUEGO, 0)

COMUN, RARO, INFERNAL = (176, 108, 54), (70, 140, 255), (255, 40, 50)
def cofre(x, z, c):
    a, b = P(x, z)
    r = 10 * E
    d.rounded_rectangle([a - r, b - r * 0.8, a + r, b + r * 0.8], radius=3 * E, fill=(*c, 255), outline=(255, 255, 255, 255), width=int(2.4 * E))
for x, z in [(-60, -130), (85, -165), (-140, -205), (130, -250), (-45, -275), (60, -345), (-150, -360), (150, -420)]: cofre(x, z, COMUN)
for x, z in [(-170, -130), (175, -330), (-100, -450), (-160, 200), (160, 200)]: cofre(x, z, RARO)
for x, z in [(0, 300), (-165, 430), (165, 430)]: cofre(x, z, INFERNAL)

a, b = P(0, 40)
d.ellipse([a - 11 * E, b - 11 * E, a + 11 * E, b + 11 * E], fill=(70, 210, 90, 255), outline=(255, 255, 255, 255), width=3 * E)
d.text((a + 18 * E, b), "apareces aquí", font=letra(19), fill=(255, 255, 255), stroke_width=3 * E, stroke_fill=(20, 24, 30), anchor="lm")
for x, z, t, y in [(-28, 0, "altar", 28), (0, 0, "cofre inicial", -24), (46, 0, "forja", 32)]:
    q, r = P(x, z)
    d.text((q, r + y * E), t, font=letra(18), fill=(255, 255, 255), stroke_width=3 * E, stroke_fill=(20, 24, 30), anchor="mm")

panel(300, 6, 600, "Templo hundido", ["Jefe: Guardián de Piedra · nivel 5"], AGUA, 32, 23, True)
panel(6, 338, 252, "Tumba del Faraón", ["Jefe: Faraón Maldito", "nivel 12"], ORO, 30, 22)
panel(942, 338, 252, "Fortaleza en llamas", ["Jefe: Señor de la Guerra", "nivel 20"], FUEGO, 30, 22)
panel(621, 772, 259, "Ruinas olvidadas", ["centinelas, espíritus", "y cofres"], VERDE, 28, 20)
panel(318, 1112, 262, "Refugio", ["zona segura"], CREMA, 30, 22)
panel(392, 1204, 416, "Zona roja", ["PvP: otros jugadores te pueden atacar"], ROJO, 32, 21, True)
panel(463, 1552, 274, "Coliseo", ["cofre infernal en el altar"], ROJO, 26, 20, True)

y = panel(6, 20, 252, "Cazadores", ["de Reliquias", "mapa del mundo"], CREMA, 34, 24)
# leyenda de cofres
x0, y0 = 6, 830
d.rounded_rectangle([x0 * E, y0 * E, (x0 + 252) * E, (y0 + 164) * E], radius=12 * E, fill=(12, 12, 22, 235), outline=(*CREMA, 255), width=int(2.5 * E))
d.text(((x0 + 12) * E, (y0 + 10) * E), "Cofres", font=letra(28), fill=CREMA)
for i, (c, t) in enumerate([(COMUN, "comunes: 8"), (RARO, "raros: 5"), (INFERNAL, "infernales: 3")]):
    yy = (y0 + 66 + i * 34) * E
    d.rounded_rectangle([(x0 + 16) * E, yy - 9 * E, (x0 + 40) * E, yy + 9 * E], radius=3 * E, fill=(*c, 255), outline=(255, 255, 255, 255), width=int(2.4 * E))
    d.text(((x0 + 52) * E, yy), t, font=letra(22), fill=(240, 240, 248), anchor="lm")
panel(942, 830, 252, "A pie", ["zona roja: 5 segundos", "cada jefe: 26 segundos"], CREMA, 28, 21)
# norte
cx, cy = 1068, 110
d.polygon([(cx * E, (cy - 62) * E), ((cx - 26) * E, (cy + 20) * E), (cx * E, (cy + 2) * E), ((cx + 26) * E, (cy + 20) * E)], fill=(255, 236, 190, 255))
d.text((cx * E, (cy + 50) * E), "norte", font=letra(24), fill=CREMA, anchor="mm")

im.paste(capa, (0, 0), capa)
im.resize((W, H), Image.LANCZOS).save(sys.argv[1], optimize=True)
