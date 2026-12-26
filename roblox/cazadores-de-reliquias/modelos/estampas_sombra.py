# Estampas de la sombra (el Eclipse): un vacío negro con orilla violeta que se traga la luz y revienta en espinas de obsidiana,
# llamas negras, garras, el sol negro con su corona de lumbre, el ojo que se le abre y las manos de sombra que salen del piso.
import numpy as np
from estampas_base import *

# humo negro alumbrado de violeta por arriba, y el ojo: de blanco a magenta
ESCALAS["Tiniebla"] = [C(x) for x in "B98CFF 8246E6 5320B4 331078 1E0A4E 120530 08021A".split()]
ESCALAS["Ojo"] = [C(x) for x in "FFFFFF FFD2F2 FF86DC F532B4 B4148C 5E0C5C 1E0628".split()]
S = "Sombra"


def dil(m):
    v = m.copy()
    v[1:] |= m[:-1]; v[:-1] |= m[1:]; v[:, 1:] |= m[:, :-1]; v[:, :-1] |= m[:, 1:]
    return v


def filo(L, m, claro=2, fuera=4):
    """La orilla de lo negro: un pixel de lumbre violeta y otro hondo por fuera. Es lo que lo deja ver de noche."""
    r1 = dil(m) & ~m
    L.pon(r1, claro, S)
    L.pon(dil(m | r1) & ~(m | r1) & (L.tono < 0), fuera, S)


def tinta(L, m, claro=2, fuera=4):
    """Pinta de negro esa mancha, con un brillo apenas por donde le da la luz, y su orilla."""
    L.pon(m, 6, S)
    arriba = np.zeros_like(m)
    arriba[1:, 1:] = m[:-1, :-1]
    L.pon(m & ~arriba, 5, S)
    filo(L, m, claro, fuera)


def espina(L, x, y, a, largo, ancho, curva=0.0, desde=-1.0):
    """Dónde hay una espina que sale de (x, y) hacia `a`: ancha en la base, punta fina, un poco curva. Devuelve (dónde, u)."""
    dx, dy = L.X - x, L.Y - y
    u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
    q = np.clip(u / max(largo, 1e-3), 0, 1)
    return (u >= desde) & (u <= largo) & (np.abs(v - curva * largo * q * q) <= ancho * (1 - q) ** 0.85 + 0.2), u


def lajas(L, q):
    """Se quiebra en lajas: grietas en dos sentidos que se abren con q (0..1)."""
    return (((L.X * 0.55 + L.Y + 40) % 11) > 11 * q * 0.8) & (((-L.X * 0.8 + L.Y * 0.45 + 60) % 13) > 13 * q * 0.7)


def almendra(L, x, y, w, h):
    """El hueco de un ojo: 0 en la orilla, 1 en el centro (menos de 0 = fuera)."""
    dx = np.clip(np.abs(L.X - x) / max(w, 1e-3), 0, 1)
    return 1 - np.abs(L.Y - y) / np.maximum(h * np.cos(dx * np.pi / 2) ** 0.8, 1e-3) + np.where(np.abs(L.X - x) > w, -9, 0)


def ojo(L, x, y, w, h, mira=(0.0, 0.0), iris=None):
    """Un ojo abierto: párpado de lumbre, fondo hondo, iris magenta y la pupila rasgada."""
    e = almendra(L, x, y, w, h)
    if h < 0.9:
        L.pon((np.abs(L.Y - y) < 0.8) & (np.abs(L.X - x) < w), 0, S)
        return
    ri = iris or min(w * 0.46, h * 1.25)
    d = np.hypot(L.X - x - mira[0], L.Y - y - mira[1])
    L.pon(e > -0.02, 5, "Ojo")
    L.pon((e > 0) & (d < ri), 4, "Ojo")
    L.pon((e > 0) & (d < ri * 0.84), 3, "Ojo")
    L.pon((e > 0) & (d < ri * 0.6), 2, "Ojo")
    L.pon((e > 0) & (d < ri * 0.36), 1, "Ojo")
    py = (L.Y - y - mira[1]) / (ri * 0.95)
    L.pon((e > 0) & (np.abs(py) < 1) & (np.abs(L.X - x - mira[0]) < max(0.8, ri * 0.24) * (1 - py * py) ** 0.7), 6, S)
    if ri > 3:
        cuadro(L, x + mira[0] - ri * 0.42, y + mira[1] + ri * 0.42, max(1.2, ri * 0.28), 0, "Ojo")
    orilla = (e > -0.02) & (e < 0.2 + 1.2 / max(h, 1))
    L.pon(orilla & (L.Y >= y), 1, S)
    L.pon(orilla & (L.Y < y), 2, S)


@estampa("EstSombraEstalla", amplia=2, nota="el vacío se traga la luz y revienta el eclipse: disco negro con su anillo, corona de lenguas violetas y el destello en una orilla; centrado")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    r = np.hypot(L.X - x0, L.Y - y0)
    g = np.random.RandomState(7)
    if i == 0:  # todo se va hacia dentro
        for j in range(11):
            a = (j + g.uniform(-0.42, 0.42)) / 11 * 2 * np.pi
            de = g.uniform(8, 20)
            e, u = espina(L, x0 + np.cos(a) * 30, y0 + np.sin(a) * 30, a + np.pi, 30 - de, g.uniform(2.2, 3.4), 0.0)
            L.pon(e, 3, S)
            e, u = espina(L, x0 + np.cos(a) * 27, y0 + np.sin(a) * 27, a + np.pi, 26 - de, 1.2, 0.0)
            L.pon(e, 1, S)
        L.contorno(S, 5)
        disco(L, x0, y0, 11, 3, S)
        tinta(L, r < 8, 0)
        return
    if i == 1:  # el golpe: estrella de luz con el hueco negro en medio
        estrella(L, x0, y0, 31, 8, 8, 0.2, 3, S, 0.35)
        disco(L, x0, y0, 15, 2, S)
        estrella(L, x0, y0, 27, 5, 8, 0.2, 0, S, 0.35)
        disco(L, x0, y0, 12.5, 0, S)
        L.contorno(S, 4)
        tinta(L, r < 7.5, 0)
        return
    k = (i - 2) / 13
    sale = 1 - (1 - np.clip((k + 0.09) / 0.2, 0, 1)) ** 2.6
    q = suave(0.5, 1.0, k)  # se quiebra
    a = np.arctan2(L.Y - y0, L.X - x0)
    for j in range(17):  # la corona: lenguas de luz violeta de largos muy distintos, que se mecen y se van
        b = (j + g.uniform(-0.3, 0.3)) / 17 * 2 * np.pi
        largo, ancho = g.uniform(17, 31) if j % 3 else g.uniform(26, 31.5), g.uniform(4.6, 7.2)
        for gr, tono in ((1.0, 4), (0.74, 3), (0.48, 2), (0.24, 1)):
            pico(L, x0, y0 + 3 * q * q, b + 0.1 * np.sin(k * 9 + j), 5 + (largo - 6) * q ** 0.9, max(6.0, largo * sale * (1 + 0.1 * q)), ancho * gr * (1 - 0.5 * q), min(5, tono + int(q * 1.5)), S, 1.5, j + k * 5)
    L.contorno(S, 5)
    R = 14.5 * min(1.0, sale + 0.25) * (1 - suave(0.42, 0.86, k)) ** 0.8  # el disco negro que tapa la luz: al final se cierra sobre sí mismo
    if R > 1.2:
        L.pon(r < R + 2.6, 2, S)
        L.pon(r < R + 1.5, 0, S)  # el anillo de luz
        tinta(L, r < R)
    brilla = np.hypot(L.X - x0 - R * 0.66, L.Y - y0 - R * 0.72)  # el diamante: por ahí se asoma el sol
    if k < 0.6:
        c = 1 - k / 0.6
        estrella(L, x0 + R * 0.66, y0 + R * 0.72, 5 + 8 * c, 1.6 + 1.2 * c, 6, 0.3, 1, S, 0.4)
        L.pon(brilla < 1.6 + 3 * c, 0, S)
    for j in range(24):  # chispas violetas que salen de la corona
        b, nace, lejos = g.uniform(0, 2 * np.pi), g.uniform(0.02, 0.3), g.uniform(18, 31)
        c = (k - nace) / 0.6
        if 0 <= c < 1:
            d = 13 + (lejos - 13) * (1 - (1 - c) ** 2.2)
            cuadro(L, x0 + d * np.cos(b), y0 + d * np.sin(b) - 7 * c * c, 2.8 if c < 0.4 else 1.8 if c < 0.75 else 1.1, 0 if c < 0.25 else 1 if c < 0.55 else 2, S)


@estampa("EstSombraBrota", amplia=2, nota="espinas de obsidiana que salen del piso; abajo del cuadro es el piso")
def _(L, i, t):
    sube = (1 - (1 - np.clip((t + 0.05) / 0.2, 0, 1)) ** 2.4) * (1 + 0.1 * np.sin(np.pi * np.clip(t / 0.3, 0, 1)))
    q = suave(0.58, 1.0, t)
    T = Lienzo(L.n)
    lista = ((-25, 50, 17, 3.3, 0.10), (26, -47, 19, 3.3, 0.08), (-17, 31, 31, 4.4, 0.05), (18, -27, 34, 4.4, 0.06), (-5, 9, 27, 3.6, 0.1),
             (-9, 14, 45, 5.4, 0.02), (10, -12, 48, 5.4, 0.03), (0, -3, 58, 6.6, 0.0))
    for x, ang, largo, ancho, tarda in lista:
        s = np.clip(sube - tarda * 2.2, 0, 1.1)
        if s > 0.03:
            cristal(T, x, -1.5 - 9 * q, np.radians(90 + ang), largo * s * (1 - 0.3 * q), ancho, S, (2, 5, 6, 6), hombro=0.16)
    m = (T.tono >= 0) & (L.Y >= 0.5)
    if q > 0:
        m &= lajas(L, q)
    L.tono[m], L.cual[m] = T.tono[m], L._id(S)
    filo(L, m)
    pie = 29 * min(sube, 1) * (1 - q)  # el charco de sombra del que salen
    if pie > 2:
        o = (4.2 + 1.5 * np.sin(L.X * 0.6 + t * 17)) * np.sqrt(np.clip(1 - (L.X / pie) ** 2, 0, 1))
        tinta(L, (L.Y < o) & (L.Y >= 0.5) & (np.abs(L.X) < pie))
    if i in (1, 2):
        estrella(L, 0, 7, (30, 25)[i - 1], (7, 4)[i - 1], 6, 0.0, 0, S, 0.3)
        L.quita(L.Y < 1)
    g = np.random.RandomState(8)
    for j in range(8):  # humo negro cuando se deshace
        k = (t - 0.5 - j * 0.03) / 0.5
        x, y, w = g.uniform(-15, 15), g.uniform(10, 40), g.uniform(3.6, 6.5)
        if 0 < k < 1:
            bola(L, x * (1 + 0.3 * k), y + 8 * k, w * (0.5 + 0.7 * suave(0, 0.4, k)), 3.6 + 2 * k, "Tiniebla", hueco=suave(0.4, 1, k))
    brasas(L, t, 9, 16, 25, S, 0, 12, cae=-22, desde=0.04)


@estampa("EstSombraTajo", amplia=2, nota="el zarpazo: tres garras negras que barren por enfrente, vistas por la espalda")
def _(L, i, t):
    def orilla(atras, t):
        return (np.abs(((atras * 7.5 + t * 1.1) % 1) - 0.5) * 2) ** 2.4

    M = medialuna(L, t, orilla, 0.56)
    si, d, s = M["si"], M["d"], M["s"]
    tinta(L, si, 2, 4)
    L.pon(si & (d < 0.2), 1, S)  # el filo
    L.pon(si & (d < 0.1) & (s > 0.4), 0, S)
    for c in (0.42, 0.66):  # los surcos de las otras uñas
        L.pon(si & (np.abs(d - c) < 0.045) & (s > 0.25) & (s < 0.97), 3, S)
    if 1 <= i <= 4:
        x, y = M["punta"](M["cabeza"], 0.93)
        estrella(L, x, y, (9, 11, 9, 6)[i - 1], 2.6, 4, 0.3, 0, S, 0.4)
    g = np.random.RandomState(21)
    for j in range(14):
        nace = g.uniform(0.05, 0.5)
        k = (t - nace) / 0.45
        if 0 <= k < 1:
            x, y = M["punta"](g.uniform(0.1, 0.95), 1 + 0.3 * k + 0.1 * g.uniform())
            cuadro(L, x, y + 4 * k, 2.2 if k < 0.5 else 1.2, 1 + int(k * 3), S)


@estampa("EstSombraAura", modo="ciclo", n=48, amplia=2, nota="llamas negras que envuelven al cuerpo: van detrás de él")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((-12, 27, 6.5, 0.0), (12, 29, 6.5, 2.2), (-5, 37, 7, 4.4), (6, 35, 7, 1.1), (0, 44, 8, 3.3), (-17, 17, 4.6, 5.0), (17, 16, 4.6, 0.7)):
        h = np.maximum(h, lengua(L, t, x, 1.0 + 4.5 * (1 - (x / 20) ** 2), a - 3, w, s))
    m = h > 0.05
    lleno = m.astype(int)
    v = sum(np.roll(np.roll(lleno, dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1))
    m &= v >= 3
    tinta(L, m, 2, 4)
    L.pon(m & (h > 0.7), 4, S)  # el corazón violeta de cada llama
    L.pon(m & (h > 0.86), 3, S)
    g = np.random.RandomState(4)
    for j in range(9):
        k = (t + g.uniform()) % 1
        cuadro(L, g.uniform(-19, 19) + 2 * np.sin(k * 9 + j), 10 + 36 * k, 1.8, 1 + int(k * 3), S)


@estampa("EstSombraBola", modo="ciclo", n=48, amplia=2, nota="el orbe del vacío: bola negra con aro de luz y jirones que le dan vueltas")
def _(L, i, t):
    y0 = L.n / 2
    r, a = np.hypot(L.X, L.Y - y0), np.arctan2(L.Y - y0, L.X)
    m = r < 10.8
    for j in range(11):  # lenguas de sombra hacia afuera, derechas: se estiran y se encogen cada una por su lado
        a0 = j / 11 * 2 * np.pi + 0.25 * np.sin(2 * np.pi * t + j * 2.4)
        largo = 6.6 + 4.4 * np.sin(2 * np.pi * (t * (1 + j % 2) + j * 0.37))
        b = (a - a0 + np.pi) % (2 * np.pi) - np.pi
        m |= (r >= 9.5) & (r < 10.5 + largo) & (np.abs(b) * r < 3.6 * np.clip(1 - (r - 10.5) / largo, 0, 1) ** 0.9)
    tinta(L, m, 2, 4)
    L.pon((r < 10.8) & (r > 8.8) & (np.cos(a - 2.2) > 0.25), 2, S)  # la media luna de luz
    L.pon((r < 10.8) & (r > 9.6) & (np.cos(a - 2.2) > 0.65), 0, S)
    abre = (1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.5, 0.12, 0.5, 1)[i]  # el ojo, que parpadea
    e = almendra(L, 0, y0 - 0.5, 7.4, 4.3 * abre)
    L.pon(e > 0, 3, "Ojo")
    L.pon(e > 0.22, 1, "Ojo")
    L.pon(e > 0.55, 0, "Ojo")
    L.pon((e > 0) & (np.abs(L.X - 1.6 * np.sin(2 * np.pi * t)) < 1.3), 6, S)
    for j in range(4):
        q = -2 * np.pi * (t + j / 4)
        cuadro(L, 19 * np.cos(q), y0 + 19 * np.sin(q), 2.0 if j % 2 else 1.3, 1, S)


@estampa("EstSombraOnda", n=128, amplia=1, nota="el aro de espinas que corre por el piso, visto desde arriba")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 18.0)
    pica = 7.5 * np.abs(np.sin(a * 8 + 0.7)) ** 3 + 4.2 * np.abs(np.sin(a * 13 + 2)) ** 3 + 2.2 * np.abs(np.sin(a * 27)) ** 2
    o = fuera - 7 + pica
    d = (o - r) / ancho
    roto = 0.5 + 0.5 * np.sin(a * 13 + 3 * np.sin(a * 3)) * np.sin(a * 7 + 1.3)
    raya = ruido(np.cos(a) * 12 + 20, np.sin(a) * 12 + 20 - r * 0.05, 4)
    si = (d > 0) & (d < 0.6 + 0.5 * raya) & (roto > suave(0.55, 1.08, t))
    tinta(L, si, 2, 4)
    L.pon(si & (d > 0.42) & (d < 0.62), 3, S)
    L.pon(si & (d > 0.62), 4, S)
    if i <= 1:
        disco(L, 0, L.n / 2, (12, 9)[i], 0, S)


@estampa("EstSombraSello", modo="fija", n=128, amplia=4, nota="el círculo del eclipse en el piso: las lunas alrededor, la corona y el ojo")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, S)
    L.pon(r <= 58, 6, S)
    L.pon((r <= 58) & (ruido(x * 0.13, y * 0.13, 3) > 0.62), 5, S)
    aro(56, 58.5, 3); aro(53.5, 56, 1); aro(52, 53.5, 3)
    aro(36.5, 38, 3); aro(35, 36.5, 1)
    for j in range(8):  # las lunas: de llena a nueva y de vuelta
        q = j / 8 * 2 * np.pi + np.pi / 2
        cx, cy = 45 * np.cos(q), 45 * np.sin(q)
        d = np.hypot(x - cx, y - cy)
        fase = (0, 0.5, 1.0, 1.5, 2.0, 1.5, 1.0, 0.5)[j]
        lado = 1 if j < 4 else -1
        tx, ty = -np.sin(q) * lado, np.cos(q) * lado
        L.pon(d < 5.6, 3, S)
        L.pon(d < 4.6, 6 if fase == 2.0 else 1, S)
        if 0 < fase < 2:
            L.pon((d < 4.6) & (np.hypot(x - cx - tx * 4.6 * fase, y - cy - ty * 4.6 * fase) < 4.9), 6, S)
        if fase == 0:
            L.pon(d < 2.4, 0, S)
    for j in range(16):  # la corona
        q = j / 16 * 2 * np.pi
        largo = 13.5 if j % 2 == 0 else 8
        b = (a - q + np.pi) % (2 * np.pi) - np.pi
        u = (r - 20) / largo
        L.pon((u > 0) & (u < 1) & (np.abs(b) * r < 3.4 * (1 - u)), 2, S)
        L.pon((u > 0) & (u < 0.7) & (np.abs(b) * r < 1.5 * (1 - u / 0.7)), 0, S)
    aro(18.5, 20.5, 1)
    aro(17.3, 18.5, 3)
    ojo(L, 0, L.n / 2, 13.5, 7.5)
    L.contorno(S, 5)


@estampa("EstSombraHuella", modo="fija", n=96, amplia=5, nota="el charco de sombra con venas violetas, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    orilla = 31 + 7 * ruido(np.cos(a) * 3 + 5, np.sin(a) * 3 + 5, 1) + 9 * np.abs(np.sin(a * 5.5 + 1)) ** 5 + 4 * np.abs(np.sin(a * 9.5 + 2)) ** 4
    trama = (np.floor(L.X) + np.floor(L.Y)) % 2 == 0
    L.pon((r < orilla) & trama, 6, S)
    L.pon(r < orilla - 3, 6, S)
    L.pon((r < orilla - 3) & (r > orilla - 4.6), 4, S)
    L.pon((r < orilla - 8) & (ruido(x * 0.2, y * 0.2, 2) > 0.6), 5, S)
    g = np.random.RandomState(6)

    def vena(q, ang, largo, w0, d0):
        d = d0
        while d < largo:
            paso = g.uniform(3.5, 6)
            sig = q + paso * np.array([np.cos(ang), np.sin(ang)])
            w = w0 * (1 - d / largo) + 0.4
            u = np.clip(((x - q[0]) * (sig - q)[0] + (y - q[1]) * (sig - q)[1]) / (paso * paso), 0, 1)
            dist = np.hypot(x - q[0] - u * (sig - q)[0], y - q[1] - u * (sig - q)[1])
            L.pon(dist < w, 4 if d > largo * 0.65 else 3 if d > largo * 0.35 else 2, S)
            if d < largo * 0.35:
                L.pon(dist < w * 0.45, 1, S)
            if d > 8 and w0 > 1.2 and g.uniform() < 0.4:
                vena(sig, ang + g.choice((-1, 1)) * g.uniform(0.6, 1.1), d + g.uniform(7, 13), 0.9, d)
            q, d = sig, d + paso
            ang += g.uniform(-0.5, 0.5)
    for j in range(7):
        vena(np.zeros(2), (j + g.uniform(-0.3, 0.3)) / 7 * 2 * np.pi, g.uniform(20, 30), 1.6, 0.0)
    L.pon(r < 4.2, 1, S)
    L.pon(r < 2.6, 0, S)


@estampa("EstSombraQueda", modo="ciclo", n=24, amplia=4, nota="un jirón de sombra de pie que abre un ojo")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((0, 21, 6.6, 0.3), (-5, 12, 4, 2.4), (5.5, 11, 4, 4.1)):
        h = np.maximum(h, lengua(L, t, x, 1.0, a, w, s))
    m = h > 0.02
    tinta(L, m, 2, 4)
    abre = (1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.6, 0.15, 0.15, 0.6, 1)[i]
    e = almendra(L, 0, 7.5, 4.6, 2.6 * abre)
    L.pon(e > 0, 2, "Ojo")
    L.pon((e > 0.3), 0, "Ojo")
    L.pon((e > 0) & (np.abs(L.X - (0.5 if i < 6 else -0.5)) < 0.9), 6, S)


@estampa("EstSombraBocanada", n=32, amplia=4, nota="bocanada de humo negro con luz violeta")
def _(L, i, t):
    y0 = L.n * 0.46
    humo(L, t, 12, y0, [(1, "Tiniebla", 1.4, 5.0)])
    if t < 0.2:
        disco(L, 0, y0, 6.5 * (1 - t * 2.6), 0, S)
    L.limpia()
    L.contorno(S, 6)


@estampa("EstSombraEstela", n=32, amplia=4, nota="gota de sombra que se achica: la cola de lo que vuela")
def _(L, i, t):
    g = np.random.RandomState(33)
    y0 = L.n / 2
    m = np.zeros((L.n, L.n), bool)
    for j in range(6):
        a, l, w = j / 6 * 2 * np.pi + g.uniform(-0.3, 0.3), g.uniform(3, 6.5), g.uniform(4.4, 6.4)
        k = np.clip(t * g.uniform(0.95, 1.2), 0, 1)
        m |= np.hypot(L.X - np.cos(a) * l * (0.5 + 0.8 * k), L.Y - y0 - np.sin(a) * l * (0.5 + 0.8 * k)) < w * (1 - k) ** 0.7
    tinta(L, m, 2 if t < 0.5 else 3, 4)
    if t < 0.4:
        disco(L, 0, y0, 4.5 * (1 - t / 0.4), 3, S)


def sol(L, x0, y0, R, fase, fuerza=1.0):
    """El sol negro: la corona de lumbre violeta que se retuerce y el disco con su aro de luz."""
    dx, dy = L.X - x0, L.Y - y0
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx)
    a = a + 0.016 * (r - R)  # las lenguas se tuercen: parece que gira
    largo = R * fuerza * (0.34 + 0.5 * np.abs(np.sin(a * 3.5 + fase)) ** 1.6 + 0.26 * np.abs(np.sin(a * 5.5 - 2 * fase + 1)) ** 2 + 0.1 * np.sin(a * 13 + 3 * fase))
    h = np.where(r >= R - 1, 1 - (r - R) / np.maximum(largo, 0.5), -1)
    for c, tono in ((0.0, 4), (0.2, 3), (0.42, 2), (0.66, 1), (0.84, 0)):
        L.pon(h > c, tono, S)
    L.limpia()
    L.contorno(S)
    L.pon(r < R + 1.2, 0, S)
    L.pon(r < R - 0.4, 6, S)
    L.pon((r < R - 0.4) & (np.hypot(dx - R * 0.16, dy + R * 0.16) > R * 0.86), 5, S)
    return r, a


@estampa("EstSombraSol", modo="ciclo", n=96, amplia=1, nota="el sol negro con su corona de lumbre: el centro del cuadro es su centro")
def _(L, i, t):
    R = 19 + 0.6 * np.sin(2 * np.pi * t)
    sol(L, 0, 48, R, 2 * np.pi * t)
    c = np.clip(np.abs(L.X) / 13, 0, 1)
    L.pon((np.abs(L.Y - 48 + 2.5 * np.cos(c * np.pi / 2) - 1) < 0.7) & (np.abs(L.X) < 12), 4, S)  # el párpado cerrado
    g = np.random.RandomState(14)
    for j in range(14):
        k = (t + g.uniform()) % 1
        q = g.uniform(0, 2 * np.pi)
        cuadro(L, (26 + 20 * k) * np.cos(q + k), 48 + (26 + 20 * k) * np.sin(q + k), 2.1 if k < 0.5 else 1.1, 1 + int(k * 3), S)


@estampa("EstSombraOjo", n=96, amplia=1, nota="al sol negro se le abre el ojo, mira y se cierra; mismo centro y tamaño que EstSombraSol")
def _(L, i, t):
    abre = (0.06, 0.6, 1.2, 1.05, 1, 1, 1, 1, 1, 1, 1, 1.05, 0.7, 0.2, 0, 0)[i]
    mira = ((0, 0), (0, 0), (0, 0), (0, 0), (-3.4, 0.4), (-3.4, 0.4), (-1, 0), (3.4, -0.6), (3.4, -0.6), (3.4, -0.6), (0, -1.4), (0, -1.4), (0, -1), (0, 0), (0, 0), (0, 0))[i]
    fuerza = (1.2, 1.35, 1.3, 1.2, 1.12, 1.18, 1.12, 1.18, 1.12, 1.18, 1.12, 1.18, 1.05, 0.9, 0.6, 0.25)[i]
    R = (19, 20.5, 20.5, 20, 19.5, 19.5, 19.5, 19.5, 19.5, 19.5, 19.5, 19.5, 19, 16, 11, 5)[i]
    r, a = sol(L, 0, 48, R, 2 * np.pi * i / 8, fuerza)
    if i <= 2:  # rayos del destello al abrirse
        estrella(L, 0, 48, (44, 40, 34)[i], (3.2, 2.4, 1.4)[i], 4, 0.0, 0, S)
        L.pon(r < R - 0.4, 6, S)
    if abre > 0:
        ojo(L, 0, 48, R * 0.86, R * 0.5 * abre, mira, iris=R * 0.37)
    if i >= 13:  # se apaga: chispas que se quedan
        g = np.random.RandomState(3)
        for j in range(16):
            q, d = g.uniform(0, 2 * np.pi), g.uniform(14, 30) + (i - 13) * 5
            cuadro(L, d * np.cos(q), 48 + d * np.sin(q), 2.2 - (i - 13) * 0.4, 1 + (i - 13), S)


def mano(T, L, lado, sube, cierra, mece):
    """Una mano de sombra que sale del piso (lado -1 izquierda, 1 derecha): brazo, palma y cinco dedos en garra. Devuelve el centro de la palma."""
    P = lambda x, y: np.array([lado * x, y], float)
    base, codo = P(32 - 3 * cierra, -4), P(36 - 2 * cierra + mece, -24 + 46 * sube)
    palma = P(25 - 18.2 * cierra + mece * 0.5, -34 + 72 * sube + 5 * cierra)
    pts = [base * (1 - s) ** 2 + 2 * codo * s * (1 - s) + palma * s * s for s in np.linspace(0, 1, 7)]
    for j in range(6):
        linea(T, pts[j], pts[j + 1], 6.2 - 0.45 * j, 6.2 - 0.45 * (j + 1), 6, S)
    disco(T, palma[0], palma[1] + 2, 7.2, 6, S)
    hacia = lambda grados: np.array([-lado * np.sin(np.radians(grados)), np.cos(np.radians(grados))])
    for j, (g0, l1, l2) in enumerate(((-34, 8.5, 8), (-10, 10, 9.5), (12, 10.5, 10), (34, 9, 8.5))):
        g1 = g0 * (1 - 0.72 * cierra) - 5 * cierra + 5 * np.sin(mece * 0.9 + j)
        nudo = palma + np.array([0, 2.0]) + hacia(g0 * 1.15) * 6.2
        medio = nudo + hacia(g1) * l1
        punta = medio + hacia(g1 + 26 - 14 * cierra) * l2
        linea(T, nudo, medio, 2.9, 2.4, 6, S)
        linea(T, medio, punta, 2.4, 0.3, 6, S)
    nudo = palma + np.array([-lado * 5.5, -1.5])  # el pulgar, del lado de adentro
    medio = nudo + hacia(78 - 60 * cierra) * 7
    linea(T, nudo, medio, 3.0, 2.3, 6, S)
    linea(T, medio, medio + hacia(40 - 30 * cierra) * 7, 2.3, 0.3, 6, S)
    return palma


@estampa("EstSombraManos", n=96, amplia=1, nota="dos manos de sombra salen del piso, se abren y se cierran sobre lo que hay en medio")
def _(L, i, t):
    sube = (1 - (1 - np.clip((t + 0.04) / 0.24, 0, 1)) ** 2.2) * (1 + 0.07 * np.sin(np.pi * np.clip(t / 0.34, 0, 1)))
    cierra = suave(0.42, 0.56, t)
    q = suave(0.78, 1.0, t)
    mece = 2.2 * np.sin(t * 16) * (1 - cierra)
    palmas, manos = [], []
    for lado in (-1, 1):
        T = Lienzo(L.n)
        palmas.append(mano(T, L, lado, sube * (1 - 0.35 * q), cierra, mece * lado))
        manos.append((T.tono >= 0) & (L.Y >= 0.5) & (lajas(L, q) if q > 0 else True))
    if 0.5 < t < 0.78:  # el apretón
        c = (t - 0.5) / 0.28
        estrella(L, 0, 40, 30 * (1 - 0.5 * c), 5 * (1 - c), 8, 0.3, 3, S, 0.4)
        estrella(L, 0, 40, 22 * (1 - 0.5 * c), 3 * (1 - c), 8, 0.3, 0, S, 0.4)
        L.contorno(S, 5)
    for m in manos:
        tinta(L, m)
    if cierra < 0.5 and sube > 0.6:
        for p in palmas:  # un ojo en cada palma
            e = almendra(L, p[0], p[1] + 2, 4.6, 2.8 * (1 - cierra * 0.5))
            L.pon(e > -0.1, 2, "Ojo")
            L.pon(e > 0.35, 0, "Ojo")
            L.pon((e > 0) & (np.abs(L.X - p[0]) < 0.8), 6, S)
    pie = 40 * min(sube * 1.3, 1) * (1 - q)
    if pie > 2:
        o = (4.5 + 1.6 * np.sin(L.X * 0.5 + t * 15)) * np.sqrt(np.clip(1 - (L.X / pie) ** 2, 0, 1))
        tinta(L, (L.Y < o) & (L.Y >= 0.5) & (np.abs(L.X) < pie))
    g = np.random.RandomState(8)
    for j in range(10):
        k = (t - 0.62 - j * 0.025) / 0.38
        x, y, w = g.uniform(-26, 26), g.uniform(8, 52), g.uniform(4, 7)
        if 0 < k < 1:
            bola(L, x, y + 8 * k, w * (0.5 + 0.7 * suave(0, 0.4, k)), 3.6 + 2 * k, "Tiniebla", hueco=suave(0.4, 1, k))
    brasas(L, t, 12, 20, 30, S, 0, 20, cae=-24, desde=0.03)
