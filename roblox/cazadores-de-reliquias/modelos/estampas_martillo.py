# Estampas del martillo: roca partida con la brasa por dentro. Lajas que revientan el piso, piedras que vuelan con su cola
# de lumbre, grietas al rojo, el mazazo que baja y el martillo del titán, al rojo vivo, que cae del cielo.
import numpy as np
from estampas_base import *

# la roca: basalto tibio, más oscuro que la piedra de las ruinas para que la brasa resalte
ESCALAS["Roca"] = [C(x) for x in "E4D2B4 BCA284 947A68 6C5650 4A3A3C 30252A 181014".split()]
E, R = "Martillo", "Roca"


def poli(L, pts, tono, escala):
    """Relleno de una figura de lados rectos sin entrantes."""
    p = np.asarray(pts, float)
    area = sum(p[j][0] * p[(j + 1) % len(p)][1] - p[(j + 1) % len(p)][0] * p[j][1] for j in range(len(p)))
    sg = 1 if area >= 0 else -1
    si = np.ones(L.X.shape, bool)
    for j in range(len(p)):
        a, b = p[j], p[(j + 1) % len(p)]
        si &= ((b[0] - a[0]) * (L.Y - a[1]) - (b[1] - a[1]) * (L.X - a[0])) * sg >= -0.3
    L.pon(si, tono, escala)


def roca(L, x, y, r, sem, giro=0.0, calor=0.0, aplasta=1.0):
    """Una piedra tallada en caras: clara de donde le da la luz, honda por debajo. calor 0..1: qué tan al rojo va."""
    if r < 1.2:
        if r > 0.5:
            cuadro(L, x, y, 2, 2 if calor > 0.5 else 3, E if calor > 0.5 else R)
        return
    g = np.random.RandomState(sem)
    n = 6
    ang = giro + (np.arange(n) + g.uniform(-0.28, 0.28, n)) / n * 2 * np.pi
    rad = r * g.uniform(0.74, 1.08, n)
    v = [(x + np.cos(a) * d, y + np.sin(a) * d * aplasta) for a, d in zip(ang, rad)]
    c = (x - r * 0.16, y + r * 0.2 * aplasta)
    for j in range(n):
        a, b = v[j], v[(j + 1) % n]
        m = np.arctan2((a[1] + b[1]) / 2 - y, (a[0] + b[0]) / 2 - x)
        luz = np.cos(m - 2.15)
        if calor > 0.75:
            poli(L, (c, a, b), 0 if luz > 0.4 else 1 if luz > -0.3 else 2, E)
        elif luz < -0.45 and calor > 0.3:
            poli(L, (c, a, b), 3, E)  # la cara de abajo todavía arde
        else:
            poli(L, (c, a, b), 1 if luz > 0.55 else 2 if luz > 0.0 else 3 if luz > -0.5 else 4, R)
    if 0.3 < calor <= 0.75 and r > 3.5:
        linea(L, c, v[g.randint(n)], 0.9, 0.5, 1, E)  # la grieta encendida


def laja(L, x, y, ang, largo, ancho, sem=0, calor=0.0, vena=True):
    """Un pico de roca que sale de (x, y) hacia `ang`: cara clara, cara media y cara honda; por dentro, la veta de lava."""
    if largo < 2:
        return
    ca, sa = np.cos(ang), np.sin(ang)
    dx, dy = L.X - x, L.Y - y
    u, v = dx * ca + dy * sa, -dx * sa + dy * ca
    q = np.clip(u / largo, 0, 1)
    g = np.random.RandomState(sem + 31)
    h = g.uniform(0.42, 0.62)  # dónde tiene el hombro
    perfil = np.where(q < h, 1 - 0.18 * q / h, 0.82 * (1 - (q - h) / (1 - h)))
    izq, der = ancho * perfil, ancho * perfil * g.uniform(0.7, 0.95)
    lomo = ancho * 0.12 * (1 - q)
    si = (u >= 0) & (u <= largo) & (v < izq) & (v > -der)
    if calor > 0.75:
        L.pon(si, np.where(v > lomo, 0, 1), E)
        return
    tono = np.where(v > lomo + (izq - lomo) * 0.5, 1, np.where(v > lomo, 2, np.where(q < 0.32, 5, 4)))
    tono = np.where((v <= lomo) & (v > lomo - 1.1) & (q > 0.3), 3, tono)  # el lomo, un punto más claro
    L.pon(si, tono, R)
    L.pon(si & (u < largo * (0.10 + 0.16 * calor) + 1.2 * np.sin(v * 1.3 + sem)), 3, E)  # el pie sale ardiendo
    L.pon(si & (u < largo * (0.04 + 0.1 * calor) + 1.0 * np.sin(v * 1.7 + sem)), 1, E)
    if vena and ancho >= 3.4:
        p = lambda uu, vv: (x + uu * ca - vv * sa, y + uu * sa + vv * ca)
        pts = quebrado(p(0, -ancho * 0.2), p(largo * g.uniform(0.6, 0.78), ancho * 0.1), 3, ancho * 0.42, sem + 5)
        for w, t_ in ((1.5, 3), (0.75, 1)):
            for b in range(len(pts) - 1):
                f = b / (len(pts) - 1)
                linea(L, pts[b], pts[b + 1], w * (1 - 0.3 * f), w * (0.85 - 0.3 * f), t_, E)


def sube(L, cuanto):
    """Mueve todo lo pintado hacia arriba esos pixeles (lo que sale del cuadro se pierde)."""
    k = int(round(cuanto))
    if k <= 0:
        return
    for m, vacio in ((L.tono, -1), (L.cual, 0)):
        v = np.full_like(m, vacio)
        v[:L.n - k] = m[k:]
        m[:] = v


def llamarada(L, x, y, a, largo, ancho, k=1.0):
    """Un pico de lumbre en tres tonos: la lava que salpica."""
    pico(L, x, y, a, 0, largo * k, ancho * k, 3, E)
    pico(L, x, y, a, 0, largo * k * 0.74, ancho * k * 0.62, 2, E)
    pico(L, x, y, a, 0, largo * k * 0.46, ancho * k * 0.34, 0, E)


@estampa("EstMartilloEstalla", amplia=2, nota="el golpe: fogonazo, lumbre en picos y pedazos de roca al rojo que salen con su cola de brasa y caen")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, E, puntas=8)
    g = np.random.RandomState(4)
    abre = 1 - (1 - np.clip((t - 0.05) / 0.5, 0, 1)) ** 2.6
    piedras = [(j / 9 * 2 * np.pi + g.uniform(-0.2, 0.2), g.uniform(17, 27), g.uniform(4.6, 8.4), g.uniform(0, 6), g.uniform(-3, 3)) for j in range(9)]
    if t < 0.62:  # la lumbre del centro, en picos
        c = 1 - t / 0.62
        for j in range(10):
            llamarada(L, x0, y0, j / 10 * 2 * np.pi + 0.3 + 0.2 * np.sin(j * 5.0), (15, 22)[j % 2] * (0.55 + 0.6 * abre), 5.2, c ** 0.45)
        disco(L, x0, y0, 3 + 8 * c, 1, E)
        disco(L, x0, y0, 1.5 + 6.5 * c, 0, E)
    for a, lejos, r, giro, vuelta in piedras:
        d = 5 + lejos * abre
        x, y = x0 + np.cos(a) * d, y0 + np.sin(a) * d - 11 * t * t
        if t < 0.55:  # la cola de brasa
            f = 1 - t / 0.55
            linea(L, (x0 + np.cos(a) * d * 0.45, y0 + np.sin(a) * d * 0.45 - 7 * t * t), (x, y), 0.6, r * 0.55 * f, 3, E)
            linea(L, (x0 + np.cos(a) * d * 0.7, y0 + np.sin(a) * d * 0.7 - 9 * t * t), (x, y), 0.5, r * 0.3 * f, 1, E)
        roca(L, x, y, r * (1 - suave(0.62, 1.02, t)), int(lejos * 9), giro + vuelta * t, calor=1 - suave(0.26, 0.8, t))
    L.limpia()
    L.contorno(E)
    brasas(L, t, 5, 22, 33, E, x0, y0, cae=13)


BROTA = [(138, 26, 5.4), (40, 28, 5.6), (116, 41, 7.0), (63, 44, 7.2), (158, 17, 4.6), (22, 18, 4.6), (91, 59, 9.4), (124, 22, 5.2), (56, 21, 5.2), (101, 17, 4.4), (79, 15, 4.2)]


@estampa("EstMartilloBrota", amplia=2, nota="picos de roca que revientan el piso con la lava por dentro, y se desmoronan; abajo del cuadro es el piso")
def _(L, i, t):
    crece = 1 - (1 - np.clip((t + 0.05) / 0.2, 0, 1)) ** 3
    rompe = suave(0.66, 1.0, t)
    for j, (a, l, w) in enumerate(BROTA):
        f = np.clip(crece * 1.25 - 0.03 * j, 0, 1)
        if f > 0.02:
            laja(L, (90 - a) * 0.13, 0.5, np.radians(a), l * f, w * (0.5 + 0.5 * f), j, calor=1 if i == 0 else 0.7 * (1 - suave(0.1, 0.6, t)))
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 14, 3, 36, 15, 36)
    if t < 0.5:  # la lava que salpica al pie
        c = 1 - t / 0.5
        for j, (a, l) in enumerate(((168, 15), (12, 16), (148, 11), (30, 12))):
            llamarada(L, (-1, 1)[j % 2] * 7, 1, np.radians(a), l * (0.5 + 0.7 * crece), 3.6, c ** 0.6)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 9, 14, 26, E, 0, 12, cae=10, desde=0.02)


BROTA2 = [(160, 22, 5.6), (20, 23, 5.8), (140, 30, 7.4), (42, 31, 7.6), (118, 36, 8.6), (66, 38, 8.8), (92, 30, 7.0)]


@estampa("EstMartilloBrota2", amplia=2, nota="racimo de roca más bajo y ancho: losas que se abren hacia los lados con la lava en medio, y se desmoronan; abajo del cuadro es el piso")
def _(L, i, t):
    crece = 1 - (1 - np.clip((t + 0.05) / 0.2, 0, 1)) ** 3
    rompe = suave(0.66, 1.0, t)
    for j, (a, l, w) in enumerate(BROTA2):
        f = np.clip(crece * 1.25 - 0.035 * j, 0, 1)
        if f > 0.02:
            laja(L, (90 - a) * 0.2, 0.5, np.radians(a), l * f, w * (0.5 + 0.5 * f), j + 20, calor=1 if i == 0 else 0.8 * (1 - suave(0.1, 0.6, t)))
    for j, (x, r) in enumerate(((-22, 5.4), (23, 5.0), (-9, 4.2), (11, 4.6))):  # piedras sueltas al pie
        roca(L, x, 3 + 2 * crece, r * crece, j + 60, j, calor=0.6 * (1 - suave(0.1, 0.5, t)), aplasta=0.8)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 10, 4, 36, 16, 26)
    if t < 0.55:  # la lava que escupe por en medio
        c = 1 - t / 0.55
        for j, (a, l) in enumerate(((90, 24), (76, 17), (104, 17), (10, 14), (170, 14))):
            llamarada(L, 0 if j < 3 else (-1, 1)[j % 2] * 9, 1, np.radians(a), l * (0.5 + 0.7 * crece), 4.2, c ** 0.6)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 11, 14, 28, E, 0, 10, cae=12, desde=0.02)


def dientes(a, t):
    """La orilla del tajo, en picos de piedra desiguales."""
    u = a * 13
    alto = 0.45 + 0.55 * ruido(np.floor(u) * 0.71, 0.3, 6)
    return (1 - np.abs((u % 1) * 2 - 1)) * alto


def losas(a, t):
    """La orilla del tajo: losas gruesas de basalto, de canto recto y alto desigual."""
    u = a * 8
    alto = 0.5 + 0.5 * ruido(np.floor(u) * 0.83, 0.3, 9)
    return np.clip((1 - np.abs((u % 1) * 2 - 1)) * 2.6, 0, 1) * alto


@estampa("EstMartilloTajo", amplia=2, nota="el martillazo de lado: media luna de losas de basalto rotas con la brasa por dentro; filo blanco finísimo y la cola que se deshace en piedras")
def _(L, i, t):
    m = medialuna(L, t, losas, grueso=0.6)
    si, d, s = m["si"], m["d"], m["s"]
    u8 = (m["u"] + 0.16 * np.clip(d - 0.5, 0, 1)) * 8
    cual, f = np.floor(u8), np.abs((u8 % 1) * 2 - 1)
    cara = np.where(cual % 3 == 0, 2, np.where(cual % 3 == 1, 3, 4)) + (d > 0.8) * -1 + (f > 0.55) * 1  # cada losa con su tono y su canto
    L.pon(si, np.clip(cara + 1.2 * (1 - s) ** 1.5, 1, 5), R)
    L.pon(si & (f > 0.84) & (d > 0.3), 3, E)  # entre losa y losa, la brasa
    L.pon(si & (f > 0.93) & (d > 0.3) & (d < 0.75), 1, E)
    brasa = si & (d < 0.36 + 0.06 * np.sin(u8 * 5))
    L.pon(brasa, np.where(d < 0.09, 0, np.where(d < 0.19, 1, np.where(d < 0.28, 2, 3))) + 1.6 * (1 - s) ** 1.6 * (d > 0.09), E)
    g = np.random.RandomState(7)
    for j in range(7):  # las piedras que suelta por fuera
        q = g.uniform(0.08, 0.9)
        k = (m["cabeza"] - q) * 2.2 + 0.0
        if 0 < k < 1 and t > 0.08:
            x, y = m["punta"](q, 1.18 + 0.34 * k)
            roca(L, x, y - 9 * k * k, g.uniform(2.4, 4.2) * (1 - 0.6 * k), j, k * 3, calor=1 - k * 1.3)
    L.limpia()
    L.contorno(E)
    if 0.04 < t < 0.5:  # el destello de la cabeza
        x, y = m["punta"](m["cabeza"] - 0.03, 0.97)
        estrella(L, x, y, 7 * (1 - t), 1.3, 4, 0.4, 0, E)


@estampa("EstMartilloTajo2", amplia=2, nota="el mazazo de arriba abajo: baja por enfrente hasta el piso; abajo del cuadro es el piso")
def _(L, i, t):
    cx, cy, rx, ry = -13.0, 3.0, 25.0, 52.0
    ex, ey = (L.X - cx) / rx, (L.Y - cy) / ry
    rho, ang = np.hypot(ex, ey), np.degrees(np.arctan2(ey, ex))
    u = (100 - ang) / 100  # 0 arriba, 1 en el piso
    cabeza, cola = -0.05 + 1.1 * suave(-0.02, 0.2, t), -0.1 + 1.1 * suave(0.12, 0.95, t) ** 1.15
    s = np.clip((u - cola) / max(cabeza - cola, 1e-3), 0, 1)
    gordo = 0.36 * np.sin(np.pi * s) ** 0.6 * np.clip((1 - s) * 9, 0, 1) ** 0.5 * (1 - 0.4 * suave(0.45, 1, t))
    atras = u + 0.16 * np.clip(rho - 1, 0, 1)
    dentro, fuera = 1 - gordo * 0.5, 1 + gordo * 0.3 + (0.08 + 0.3 * dientes(atras * 0.8, t)) * np.sin(np.pi * s) ** 0.55
    d = (rho - dentro) / np.maximum(fuera - dentro, 1e-3)
    si = (u > cola) & (u < cabeza) & (d > 0) & (d < 1) & (gordo > 0.02) & (ang > -5) & (ang < 115)
    si &= ruido(L.X * 0.17, L.Y * 0.17 - t * 5, 5) > suave(0.5, 1.05, t) * 0.95 - 0.02
    tono = np.where(d < 0.1, 0, np.where(d < 0.22, 1, np.where(d < 0.48, 2, np.where(d < 0.76, 3, 4))))
    L.pon(si, tono + 1.7 * (1 - s) ** 1.6 * (d > 0.1), E)
    L.pon(si & (d > 0.32) & (ruido(L.X * 0.3, L.Y * 0.3, 3) > 0.7) & (s < 0.7), 5, R)
    punta = lambda q, f=1.0: (cx + rx * f * np.cos(np.radians(100 - 100 * q)), cy + ry * f * np.sin(np.radians(100 - 100 * q)))
    g = np.random.RandomState(9)
    for j in range(5):
        q = g.uniform(0.1, 0.8)
        k = (min(cabeza, 1) - q) * 2.0
        if 0 < k < 1 and t > 0.08:
            x, y = punta(q, 1.2 + 0.3 * k)
            roca(L, x, y - 8 * k * k, g.uniform(2.4, 4.0) * (1 - 0.6 * k), j + 3, k * 3, calor=1 - k * 1.3)
    if 0.16 < t < 0.6:  # donde pega: lumbre a ras de piso
        c = 1 - (t - 0.16) / 0.44
        x, y = punta(1.0)
        for j, a in enumerate((8, 172, 36, 144, 90)):
            llamarada(L, x, 1, np.radians(a), (17, 17, 13, 13, 9)[j] * (1.2 - 0.5 * c), 4.2, c ** 0.6)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    if 0.04 < t < 0.4:
        x, y = punta(min(cabeza, 1) - 0.03, 0.98)
        estrella(L, x, y, 8 * (1 - t), 1.4, 4, 0.4, 0, E)


@estampa("EstMartilloAura", modo="ciclo", n=48, amplia=2, nota="el piso se abre detrás del cuerpo: lumbre en picos y piedras que suben flotando")
def _(L, i, t):
    fase = 2 * np.pi * t
    for j, (x, alto, w) in enumerate(((-19, 13, 3.6), (18, 15, 3.8), (-12, 24, 4.6), (12, 22, 4.4), (-4, 31, 5.4), (5, 27, 5.0))):
        k = 1 + 0.10 * np.sin(fase + j * 1.9)
        laja(L, x, 0.5, np.radians(90 - x * 1.5), alto * k, w, j + 2, calor=0.35 + 0.3 * np.sin(fase + j), vena=j >= 2)
    for j, x in enumerate((-15, -7, 1, 9, 16)):  # la lumbre que asoma entre las lajas
        llamarada(L, x, 0, np.radians(90 + 6 * np.sin(fase + j * 2)), 9 + 3 * np.sin(fase * 2 + j * 1.3), 2.6)
    g = np.random.RandomState(3)
    for j in range(8):
        k = (t + j / 8 + g.uniform(-0.04, 0.04)) % 1
        x = (-20, 19, -13, 13, -6, 7, -17, 21)[j] + 1.5 * np.sin(fase + j)
        roca(L, x, 3 + 40 * k, g.uniform(2.6, 4.2) * np.sin(np.pi * k) ** 0.5, j + 11, j + k * 2.5, calor=0.6 if k < 0.4 else 0)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    for j in range(5):
        k = (t * 2 + j * 0.2) % 1
        cuadro(L, (-12, 6, 15, -4, 20)[j], 6 + 36 * k, 2 if k < 0.6 else 1, 0 if k < 0.4 else 2, E)


@estampa("EstMartilloQueda", modo="ciclo", n=24, amplia=4, nota="piedra rajada que se queda en el piso con la brasa latiendo por dentro")
def _(L, i, t):
    late = 0.5 + 0.5 * np.sin(2 * np.pi * t)
    laja(L, 4.5, 0.5, np.radians(64), 12, 3.2, 2, vena=False)
    laja(L, -1, 0.5, np.radians(100), 17, 4.4, 5, calor=0.3 * late, vena=False)
    roca(L, -5, 4, 4.6, 8, 0.4, aplasta=0.85)
    for a, b in (((-1.5, 2), (-0.5, 7)), ((-0.5, 7), (-2.2, 11)), ((-5, 3), (-6.5, 6))):
        linea(L, a, b, 1.0, 0.7, 1 if late > 0.5 else 2, E)
    L.quita(L.Y < 1)
    L.contorno(E)
    for d0, x in ((0.0, 2), (0.5, -4)):
        k = (t + d0) % 1
        cuadro(L, x + 2 * np.sin(k * 6), 8 + 13 * k, 2 if k < 0.6 else 1, 0 if k < 0.35 else 2 if k < 0.7 else 3, E)


@estampa("EstMartilloOnda", n=128, amplia=1, nota="el piso que se levanta en aro: losas de roca con la orilla de adentro al rojo, visto desde arriba")
def _(L, i, t):
    r, a, k, Rr, W = aro_que_corre(L, i, 24.0)
    n = 22
    g = np.random.RandomState(6)
    alto = g.uniform(0.5, 1.15, n)
    u = (a / (2 * np.pi) * n) % n
    j = np.floor(u).astype(int) % n
    f = (u % 1) * 2 - 1
    losa = np.clip((1 - np.abs(f)) * 3.2, 0, 1) * (1 - 0.25 * np.abs(f))  # losas de cabeza chata, con su hueco entre una y otra
    fuera = Rr + W * (0.04 + 0.7 * alto[j] * losa)
    dentro = Rr - W * (0.34 + 0.1 * losa)
    si = (r < fuera) & (r > dentro)
    q = (r - dentro) / np.maximum(fuera - dentro, 1e-3)
    if t > 0.5:
        si &= ruido(L.X * 0.12, L.Y * 0.12, 3) > suave(0.5, 1.05, t) * 0.9
    frio = suave(0.3, 1, t)
    L.pon(si, np.where(f < -0.1, 2, 4) + (q > 0.8) * -1 + frio, R)
    L.pon(si & (q < 0.42), np.where(q < 0.13, 1, np.where(q < 0.27, 0, 2 + (q > 0.35))) + 2 * frio, E)
    L.pon(si & (np.abs(f) > 0.86) & (q < 0.7), 3 + 2 * frio, E)  # entre losa y losa se ve la brasa
    L.contorno(E)
    brasas(L, t, 4, 24, 58, E, 0, L.n / 2, cae=0)


@estampa("EstMartilloSello", modo="fija", n=128, amplia=4, nota="el sello del martillo: rueda de piedra dentada, símbolos de las ruinas, un cuadro y su rombo, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, E)
    for j in range(16):  # los dientes de la rueda
        q = j / 16 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q), -x * np.sin(q) + y * np.cos(q)
        w = 5.4 - 1.6 * np.clip((u - 56) / 7, 0, 1)
        L.pon((u > 55) & (u < 63.2) & (np.abs(v) < w), 3, E)
        L.pon((u > 56) & (u < 61.8) & (np.abs(v) < w - 1.4), 1, E)
    aro(54.5, 57, 3); aro(52, 54.5, 0); aro(50.5, 52, 3)
    aro(37.5, 39, 3); aro(35.8, 37.5, 1); aro(34.5, 35.8, 4)
    for j in range(12):
        q = (j + 0.5) / 12 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 44.5, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.15 + 3.5).astype(int), np.floor(u / 1.15 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(j * 5 + 1) % 8][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 1, E)
    m = np.maximum(np.abs(x), np.abs(y))  # un cuadro, y adentro un rombo que toca sus lados
    L.pon((m < 25.6) & (m > 22.4), 3, E)
    L.pon((m < 24.6) & (m > 23.4), 0, E)
    m = np.abs(x) + np.abs(y)
    L.pon((m < 23.4) & (m > 19.6) & (np.maximum(np.abs(x), np.abs(y)) < 22.4), 3, E)
    L.pon((m < 22.1) & (m > 20.9) & (np.maximum(np.abs(x), np.abs(y)) < 22.4), 1, E)
    for j in range(8):  # cuñas hacia el centro
        q = j / 8 * 2 * np.pi + np.pi / 8
        u, v = x * np.cos(q) + y * np.sin(q), -x * np.sin(q) + y * np.cos(q)
        L.pon((u > 7.5) & (u < 12.5) & (np.abs(v) < (12.5 - u) * 0.4), 1, E)
    L.pon(r < 5, 0, E)
    aro(5, 6.4, 3)
    L.contorno(E, 5)


@estampa("EstMartilloHuella", modo="fija", n=96, amplia=5, nota="el piso reventado: losas rotas de todos tamaños, levantadas de un canto, con la lumbre asomando por las juntas, y grietas que siguen por el pasto; visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r = np.hypot(x, y)
    g = np.random.RandomState(29)
    for q, l in enumerate((47, 37, 45, 40, 47, 35, 44)):  # las grietas que se escapan por el pasto, y sus ramas
        ang = q / 7 * 2 * np.pi + g.uniform(-0.3, 0.3)
        pts = quebrado((np.cos(ang) * 20, L.n / 2 + np.sin(ang) * 20), (np.cos(ang) * l, L.n / 2 + np.sin(ang) * l), 5, 2.4, 30 + q)
        rama = ang + (0.75 if q % 2 else -0.75)
        c = pts[3]
        for w, tono, esc in ((3.6, 6, R), (2.0, 4, E), (0.9, 2, E)):
            for b in range(len(pts) - 1):
                f = b / (len(pts) - 1)
                linea(L, pts[b], pts[b + 1], w * (1 - 0.75 * f), w * (0.85 - 0.75 * f), tono, esc)
            linea(L, c, (c[0] + np.cos(rama) * 8, c[1] + np.sin(rama) * 8), w * 0.45, w * 0.15, tono, esc)
    # las losas: cada punto pertenece a la semilla que le queda más cerca; chicas en medio, grandes afuera
    semillas = []
    for vuelta, (cuantas, lejos) in enumerate(((5, 10.5), (9, 19.5), (13, 28.5), (17, 38.5))):  # las de hasta afuera no se dibujan: sólo cortan derecho a las otras
        for q in range(cuantas):
            ang = (q + 0.5 * vuelta + g.uniform(-0.26, 0.26)) / cuantas * 2 * np.pi
            d = lejos + g.uniform(-2.6, 2.6)
            semillas.append((np.cos(ang) * d, np.sin(ang) * d))
    lejos = np.stack([np.hypot(x - a, y - b) for a, b in semillas])
    orden = np.argsort(lejos, axis=0)
    cual = orden[0]
    d1, d2 = np.take_along_axis(lejos, orden[:1], 0)[0], np.take_along_axis(lejos, orden[1:2], 0)[0]
    junta = d2 - d1
    falta = np.array([q >= 27 or (q >= 14 and g.uniform() < 0.24) for q in range(len(semillas))])  # ahí ya no se rompió
    L.pon(~falta[cual] & (junta < 3.4), np.where(r < 12, 1, np.where(r < 19, 2, np.where(r < 26, 3, 4))), E)
    for q, (a, b) in enumerate(semillas):
        lejania = np.hypot(a, b)
        if falta[q]:
            continue
        ancho = 2.6 if lejania < 14 else 1.9 if lejania < 25 else 1.2
        losa = (cual == q) & (junta > ancho)
        tono = int(g.choice((4, 4, 5)))
        L.pon(losa, tono, R)
        L.pon(losa & (ruido(x * 0.32, y * 0.32, 7 + q) > 0.7), tono + 1, R)
        # el canto que se levantó mira al centro y recibe la lumbre; el otro se hunde
        al = ((x - a) * -a + (y - b) * -b) / max(lejania, 1)
        L.pon(losa & (junta < ancho + 2.4) & (al > 1.2), 2 if lejania < 28 else 3, R)
        L.pon(losa & (junta < ancho + 1.9) & (al < -1.2), 6, R)
    hoyo = r < 6.2 + 2.4 * ruido(x * 0.4 + 2, y * 0.4, 2)
    L.pon(hoyo, np.where(r < 3.4, 0, 1), E)
    L.contorno(R, 6)


@estampa("EstMartilloBocanada", n=32, amplia=4, nota="polvo de piedra con cascajo: colas, golpes chicos, orillas del reventón")
def _(L, i, t):
    g = np.random.RandomState(23)
    y0 = L.n * 0.5
    for j in range(5):
        a, l, w = j / 5 * 2 * np.pi + g.uniform(-0.3, 0.3), g.uniform(3, 6.5), g.uniform(3.6, 5.2)
        k = np.clip(t * 1.1 - g.uniform(0, 0.12), 0, 1)
        if k >= 1:
            continue
        s = 1 - (1 - k) ** 2
        bola(L, np.cos(a) * l * (0.35 + s), y0 + np.sin(a) * l * (0.35 + s) + 2 * k, w * (0.75 + 0.45 * suave(0, 0.3, k)) * (1 - 0.5 * suave(0.55, 1, k)), 1.6 + 2.6 * k, R, hueco=suave(0.4, 1, k))
    if t < 0.25:
        disco(L, 0, y0, 6.5 * (1 - t * 2.4), 1, E)
        disco(L, 0, y0, 4.5 * (1 - t * 2.4), 0, E)
    for j in range(5):
        a, k = j / 5 * 2 * np.pi + 0.6, np.clip(t * 1.15, 0, 1)
        d = 3 + 11 * (1 - (1 - k) ** 2)
        if k < 1:
            roca(L, np.cos(a) * d, y0 + np.sin(a) * d - 6 * k * k, 3.3 * (1 - k) ** 0.6, j + 40, k * 4, calor=0.9 - k * 1.6)
    L.limpia()
    L.contorno(E if t < 0.3 else R)


def martillo(L, calor):
    """El martillo del titán de pie sobre su cabeza: mango arriba. calor 0..1: de piedra con vetas a todo al rojo."""
    X, Y = L.X, L.Y
    T, A, B = 41.0, 31.0, 41.5  # hasta dónde sube la cabeza, su medio ancho y el de las caras de golpe
    # el mango, con sus amarres y el pomo
    mango = (np.abs(X) < 5.6) & (Y >= T) & (Y < 87)
    L.pon(mango, np.where(X < -1.8, 2, np.where(X < 2.0, 3, 4)), R)
    L.pon(mango & ((Y - T) % 9 < 2.4) & (Y > T + 7), 5, R)
    L.pon(mango & ((Y - T) % 9 >= 2.4) & ((Y - T) % 9 < 3.4) & (Y > T + 7) & (X < 2.0), 1, R)
    L.pon((np.abs(X) < 9) & (Y >= T) & (Y < T + 6), np.where(X < -3, 1, np.where(X < 4, 2, 4)), R)
    roca(L, 0, 89, 6.8, 3, 0.5)
    L.pon(mango & (np.abs(X + 0.2) < 0.9) & (Y > T + 7) & ((Y * 0.5 + 1) % 9 > 2.6), 2 if calor < 0.5 else 1, E)  # la veta del mango
    # la cabeza: un bloque con dos caras de golpe más anchas
    cab = (np.abs(X) < A + 1.5) & (Y >= 3) & (Y < T)
    ardor = np.clip((T - 8 - Y) / (T - 8), 0, 1) * 0.75 + 0.5 * calor + 0.22 * (ruido(X * 0.13, Y * 0.13, 2) - 0.5)
    L.pon(cab, np.where(ardor > 0.95, 0, np.where(ardor > 0.74, 1, np.where(ardor > 0.52, 2, np.where(ardor > 0.32, 3, 4)))), E)
    costra = cab & (ruido(X * 0.11 + 5, Y * 0.11, 8) > 0.56 + 0.34 * calor) & (ardor < 0.9)
    L.pon(costra, np.where(ruido(X * 0.11 + 5.5, Y * 0.11 + 0.5, 8) > 0.6 + 0.34 * calor, 4, 5), R)  # la costra que se enfría
    L.pon(cab & (Y >= T - 4.5), 2 if calor > 0.6 else 3, E if calor > 0.6 else R)  # el canto de arriba
    L.pon(cab & (Y >= T - 2.2), 1, E if calor > 0.6 else R)
    for lado in (-1, 1):
        cara = (X * lado > A - 1) & (X * lado < B) & (Y >= 0) & (Y < T + 4.5)
        a2 = np.clip((T - 14 - Y) / (T - 14), 0, 1) * 0.6 + 0.55 * calor
        if lado < 0:
            L.pon(cara, np.where(Y > T + 1, 1, np.where(X * lado > B - 3.5, 2, 3)), R)
        else:
            L.pon(cara, np.where(Y > T + 1, 2, np.where(X * lado > B - 3.5, 5, 4)), R)
        L.pon(cara & (a2 > 0.5) & (Y < T + 1), np.where(a2 > 0.92, 0, np.where(a2 > 0.72, 1, np.where(a2 > 0.6, 2, 3))), E)
        L.pon(cara & (np.abs(X * lado - A) < 1.0) & (Y > 2), 6, R)  # la junta
        L.pon(cara & (np.abs(X * lado - A - 5.4) < 0.8) & (Y > 3) & (Y < T + 1), 5, R)  # el cincho de la cara
    m = np.maximum(np.abs(X), np.abs(Y - 20.5))  # la greca tallada en la cara
    L.pon((m < 13.6) & (m > 4.4), 6, R)
    L.pon(((m < 12.2) & (m > 9.2)) | (m < 3.2), 0 if calor > 0.3 else 1, E)
    L.pon((m < 7.4) & (m > 6.0) & ~((np.abs(X) < 1.6) & (Y < 20.5)), 2, E)
    marco = cab & ((np.abs(X) > A - 3) | (Y < 5.5) | (Y > T - 7)) & (Y < T - 4.5)
    L.pon(marco & (L.cual == L._id(R)), 5, R)


@estampa("EstMartilloTitan", n=96, amplia=1, nota="el martillo del titán: cae al rojo vivo, revienta el piso, se queda clavado enfriándose y se desmorona; abajo del cuadro es el piso")
def _(L, i, t):
    cae = (1 - np.clip(t / 0.2, 0, 1)) ** 1.4 * 84
    llega = np.clip((t - 0.2) / 0.8, 0, 1)
    calor = 1 if t <= 0.2 else 1 - suave(0.0, 0.55, llega)
    rompe = suave(0.74, 1.0, t)
    martillo(L, calor)
    if cae > 0.5:
        sube(L, cae)
        lleno = L.tono >= 0
        if lleno.any():  # las rayas de la caída, por encima de él
            tope = L.Y[lleno].max()
            for x, largo, w in ((-34, 34, 3.4), (-17, 26, 2.4), (18, 30, 2.6), (35, 38, 3.4)):
                y1 = min(tope, 44 + cae) + (4 if abs(x) < 28 else -2)
                L.pon((np.abs(L.X - x) < w) & (L.Y > y1) & (L.Y < y1 + largo) & ~lleno, 3, E)
                L.pon((np.abs(L.X - x) < w * 0.5) & (L.Y > y1) & (L.Y < y1 + largo * 0.7) & ~lleno, 1, E)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 34, 5, 54, 18, 44)
    if 0.18 <= t < 0.62:  # el golpe: lava a los lados y piedras que brincan
        c = 1 - (t - 0.18) / 0.44
        for j, (a, l) in enumerate(((5, 20), (175, 20), (24, 22), (156, 22), (46, 18), (134, 18))):
            llamarada(L, (1, -1)[j % 2] * 30, 1, np.radians(a), l * (1.25 - 0.5 * c), 6.2, c ** 0.6)
        g = np.random.RandomState(12)
        for j in range(8):
            a, v = np.radians((20, 160, 42, 138, 62, 118, 8, 172)[j]), g.uniform(22, 40)
            k = 1 - c
            roca(L, (1, -1)[j % 2] * 36 + np.cos(a) * v * 0.5 * k, 3 + np.sin(a) * v * k * 1.6 - 34 * k * k, g.uniform(3, 5.4) * (1 - 0.5 * k), j + 20, k * 4, calor=1 - 1.6 * k)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    if 0.16 < t < 0.3:
        estrella(L, 0, 4, 30 * (1 - (t - 0.16) / 0.14) + 8, 3.4, 8, 0.0, 0, E, 0.4)
    brasas(L, t, 15, 18, 40, E, 0, 6, cae=-10, desde=0.2)
