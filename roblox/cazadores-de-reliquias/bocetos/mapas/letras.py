"""Nombres y números sobre los dibujos de las opciones:  python3 letras.py  → mapa-opcion-A.png y mapa-opcion-B.png"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, str(Path(__file__).parent))
import geo
S = Path("/tmp/claude-0/s/223692685799/scratchpad"); VI = S/"mapas/.herramientas/vista"
FUENTE = "/home/user/claudeanimationbase/.herramientas/fuente/paquete/package/files/fredoka-one-latin-400-normal.woff2"
E = 2
letra = lambda t: ImageFont.truetype(FUENTE, int(t * E))
CREMA, NUEVO, GRIS = (255, 236, 190), (120, 255, 170), (170, 176, 196)
COL = dict(guardian=(110, 226, 214), gorgona=(140, 236, 120), faraon=(255, 205, 90), tiempo=(90, 236, 220), guerra=(255, 140, 70), fenix=(110, 160, 255), leviatan=(90, 220, 240), viento=(214, 238, 255), cazador=(255, 214, 100))
NOM = dict(guardian=("Guardián de Piedra", 5), gorgona=("Reina Gorgona", 9), faraon=("Faraón Maldito", 12), tiempo=("Guardián del Tiempo", 16), guerra=("Señor de la Guerra", 20), fenix=("Fénix Azul", 24), leviatan=("Leviatán", 28), viento=("Señor de los Vientos", 32), cazador=("El Primer Cazador", 40))
YA = ("guardian", "faraon", "guerra")

class Lienzo:
    def __init__(s, q):
        s.op = getattr(geo, q); im = Image.open(VI/f"opcion{q}-000-plano.png").convert("RGB")
        s.W, s.H = im.size; s.im = im.resize((s.W * E, s.H * E), Image.LANCZOS); s.capa = Image.new("RGBA", s.im.size); s.d = ImageDraw.Draw(s.capa)
    def P(s, x, z):
        x0, x1, z0, z1 = s.op["vista"]; return (x - x0) * geo.ESCALA, (z - z0) * geo.ESCALA
    def panel(s, x, y, lineas, borde, centro=True, w=None, ancla="mt", fondo=226):
        """lineas = [(texto, tamaño, color)…]; x,y en píxeles; ancla: m/l/r + t/m/b"""
        d = s.d; an = max(d.textlength(t, font=letra(tam)) / E for t, tam, _ in lineas); w = w or an + 30; h = sum(tam * 1.2 for _, tam, _ in lineas) + 16
        x = x - (w / 2 if ancla[0] == "m" else w if ancla[0] == "r" else 0); y = y - (h / 2 if ancla[1] == "m" else h if ancla[1] == "b" else 0)
        x = min(max(x, 5), s.W - w - 5); y = min(max(y, 5), s.H - h - 5)
        d.rounded_rectangle([x * E, y * E, (x + w) * E, (y + h) * E], radius=13 * E, fill=(12, 12, 22, fondo), outline=(*borde, 255), width=int(3 * E))
        yy = y + 7
        for t, tam, c in lineas:
            d.text(((x + w / 2) * E if centro else (x + 15) * E, yy * E), t, font=letra(tam), fill=c, anchor="ma" if centro else "la"); yy += tam * 1.2
        return x, y, w, h
    def suelto(s, x, z, t, tam, c, orilla=(16, 18, 26)):
        a, b = s.P(x, z); s.d.text((a * E, b * E), t, font=letra(tam), fill=c, anchor="mm", stroke_width=int(tam * 0.11 * E), stroke_fill=orilla)
    def jefe(s, k, x, z, ancla="mt", tam=30, extra=None):
        a, b = s.P(x, z); n, nv = NOM[k]; seg = round(geo.segundos(s.op, k)) if k in s.op["rutas"] else None
        l = [(n, tam, COL[k])]
        if k not in YA: l.insert(0, ("NUEVO", tam * 0.66, NUEVO))
        l.append((extra or f"nivel {nv} · a {seg} s", tam * 0.78, (240, 240, 248))); s.panel(a, b, l, COL[k], ancla=ancla)
    def puntos(s, x0, x1, z0, z1, lineas, c=GRIS):
        (a, b), (e, f) = s.P(x0, z0), s.P(x1, z1); d = s.d; paso = 26
        for i in range(int((e - a) / paso) + 1):
            for y in (b, f): d.line([(a + i * paso) * E, y * E, min(a + i * paso + 14, e) * E, y * E], fill=(*c, 255), width=4 * E)
        for i in range(int((f - b) / paso) + 1):
            for x in (a, e): d.line([x * E, (b + i * paso) * E, x * E, min(b + i * paso + 14, f) * E], fill=(*c, 255), width=4 * E)
        alto = sum(t * 1.2 for _, t, _ in lineas); y = (b + f) / 2 - alto / 2
        for t, tam, col in lineas: d.text(((a + e) / 2 * E, y * E), t, font=letra(tam), fill=col, anchor="ma"); y += tam * 1.2
    def guarda(s, r):
        im = Image.alpha_composite(s.im.convert("RGBA"), s.capa).convert("RGB").resize((s.W, s.H), Image.LANCZOS); im.save(r); print(r, im.size)

# ===== A =====
a = Lienzo("A")
a.puntos(-800, -430, -500, -230, [("aquí cabe otra", 34, GRIS), ("sección después", 34, GRIS), ("(2 jefes más)", 28, GRIS)])
a.puntos(240, 575, 330, 480, [("…y otra acá,", 34, GRIS), ("sin mover nada", 34, GRIS)])
for x, z, t, c, n in [(-108, -440, "", None, ""), ]: pass
a.suelto(100, -346, "SELVA", 58, (190, 246, 140)); a.suelto(100, -308, "niveles 1 a 11", 30, (255, 255, 255))
a.suelto(-400, 90, "DESIERTO", 58, (255, 214, 110)); a.suelto(-400, 128, "niveles 12 a 19", 30, (255, 255, 255))
a.suelto(405, -90, "VOLCÁN", 58, (255, 150, 90)); a.suelto(405, -52, "niveles 20 a 27", 30, (255, 255, 255))
a.suelto(470, -300, "MAR Y CIELO", 54, (130, 240, 255)); a.suelto(470, -264, "niveles 28 a 35", 30, (255, 255, 255))
a.suelto(0, -40, "REFUGIO", 42, CREMA)
a.suelto(0, 205, "ZONA ROJA", 50, (255, 110, 96)); a.suelto(0, 238, "PvP", 30, (255, 255, 255))
a.jefe("guardian", -84, -742, "rt"); a.jefe("gorgona", -302, -372, "mb"); a.jefe("faraon", -690, -150, "mb"); a.jefe("tiempo", -672, 296, "mt")
a.jefe("guerra", 692, -146, "mb"); a.jefe("fenix", 672, 296, "mt"); a.jefe("leviatan", 520, -690, "lt"); a.jefe("viento", 700, -474, "mb")
a.jefe("cazador", -418, 444, "rm", 32, "jefe final · debajo del refugio")
a.panel(8, 8, [("Opción A: por secciones", 50, CREMA), ("cada sección con su tema, su luz,", 27, (240, 240, 248)), ("su música y sus jefes", 27, (240, 240, 248))], CREMA, centro=False, ancla="lt")
a.panel(8, 162, [("Tu celular carga: unas 1,500 piezas", 30, CREMA), ("(hoy carga 2,400)", 24, (240, 240, 248)), ("Jefes: de 20 a 40 s a pie", 30, CREMA), ("o al instante con las piedras azules", 24, (150, 226, 255))], CREMA, centro=False, ancla="lt")
a.guarda(S/"mapa-opcion-A.png")

# ===== B =====
b = Lienzo("B")
b.suelto(-150, -500, "RUINAS ABIERTAS", 58, (226, 236, 150)); b.suelto(-150, -458, "todos los niveles juntos, sin paredes", 30, (255, 255, 255))
b.suelto(0, -44, "REFUGIO", 42, CREMA); b.suelto(0, 205, "ZONA ROJA", 50, (255, 110, 96)); b.suelto(0, 238, "PvP", 30, (255, 255, 255))
b.jefe("guardian", 0, -764, "mt"); b.jefe("gorgona", -262, -764, "mt"); b.jefe("leviatan", 262, -764, "mt")
b.jefe("faraon", -520, 40, "mt"); b.jefe("tiempo", -296, -236, "mt"); b.jefe("guerra", 520, 40, "mt"); b.jefe("fenix", 308, -236, "mt"); b.jefe("viento", 300, -508, "mt")
b.panel(8, 8, [("Opción B: un solo", 46, CREMA), ("mapa más grande", 46, CREMA)], CREMA, centro=False, ancla="lt")
b.panel(8, b.H - 8, [("Tu celular carga: unas 5,600 piezas", 30, CREMA), ("(hoy carga 2,400)", 24, (240, 240, 248)), ("Jefes: de 22 a 44 s a pie", 30, CREMA)], CREMA, centro=False, ancla="lb")
b.panel(b.W - 8, b.H - 8, [("El Primer Cazador (final)", 28, COL["cazador"]), ("también debajo del refugio", 24, (240, 240, 248))], COL["cazador"], ancla="rb")
b.guarda(S/"mapa-opcion-B.png")
