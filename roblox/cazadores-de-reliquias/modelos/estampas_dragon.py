# Estampas del dragón: jade y azul. Tres garras paralelas, el remolino de jade, colmillos que brotan, nubes y aliento,
# y la cabeza del dragón de frente que ruge.
import numpy as np
from estampas_base import *

D, ORO = "Dragon", "Trueno"


def garra(L, m, q):
    """Pinta una uña gorda de jade: q = 0 en su centro, 1 en su orilla. Azul afuera, jade adentro y un hilo blanco al centro."""
    L.pon(m & (q < 1.45), 6, D)
    for corte, tono in zip((1.0, 0.76, 0.5, 0.24), (4, 3, 2, 1)):
        L.pon(m & (q < corte), tono, D)


def rombo(L, x, y, r, tono):
    L.pon(np.abs(L.X - x) + np.abs(L.Y - y) <= r, tono, D)


def escamas(L, t, sem, n, abre, x0, y0, sube=6.0):
    """Escamas de jade (rombos) que salen volando y se apagan."""
    g = np.random.RandomState(sem)
    for _ in range(n):
        a, v, nace, vive = g.uniform(0, 2 * np.pi), abre * g.uniform(0.6, 1.15), g.uniform(0, 0.2), g.uniform(0.5, 0.8)
        k = (t - 0.08 - nace) / vive
        if 0 <= k < 1:
            s = 1 - (1 - k) ** 2.2
            x, y = x0 + np.cos(a) * v * s, y0 + np.sin(a) * v * s + sube * k
            rombo(L, x, y, 2.6 if k < 0.4 else 1.8 if k < 0.75 else 1.0, 4)
            rombo(L, x, y, 1.6 if k < 0.4 else 0.9 if k < 0.75 else 0.4, 1 if k < 0.5 else 2)


def rizo(L, x, y, k, w, giro, tono=1, cola=1.0):
    """Una nube de las de los templos: un rizo en espiral con su cola. k = tamaño, w = grueso."""
    dx, dy = L.X - x, L.Y - y
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx * giro)
    m = np.zeros_like(r, bool)
    for n in (0, 1):
        th = np.mod(a - 0.6, 2 * np.pi) + 2 * np.pi * n
        m |= (np.abs(r - k * th / (2 * np.pi) * 0.5) < w) & (th < 3.4 * np.pi)
    if cola > 0:
        u = dx * giro
        m |= (u > 0) & (u < k * 1.9 * cola) & (np.abs(dy + k * 0.86 - 0.12 * k * np.sin(u / k * 2.4)) < w * (1 - u / (k * 1.9 * cola)) ** 0.6 + 0.2)
    L.pon(m, tono + 1, D)
    arriba = np.zeros_like(m)
    arriba[1:] = m[:-1]
    L.pon(m & ~arriba, tono, D)
    abajo = np.zeros_like(m)
    abajo[:-1] = m[1:]
    L.pon(m & ~abajo & arriba, tono + 2, D)
    return m


# ---------------------------------------------------------------- los tajos
@estampa("EstDragonTajo", amplia=2, nota="el zarpazo: tres garras gordas de jade, de largos distintos, que barren por enfrente; vistas por la espalda")
def _(L, i, t):
    M = medialuna(L, t, lambda atras, t: 0.9 + 0 * atras, 0.95, 0)
    si, d, s = M["si"], M["d"], M["s"]
    se_va = ruido(L.X * 0.17, L.Y * 0.17 - t * 5, 5) > suave(0.5, 0.95, t) * 1.2 - 0.02
    for j, c in enumerate((0.17, 0.5, 0.83)):
        corta = (0.0, 0.16, 0.3)[2 - j]  # la de afuera, la más larga
        ss = np.clip((s - corta) / (1 - corta), 0, 1)
        fino = np.sin(np.pi * ss) ** 0.5 * np.clip(ss * 6, 0, 1)
        ancho = np.maximum(0.125 * fino, 1e-3)
        q = np.abs(d - c) / ancho
        m = si & (ss > 0.02) & se_va & (fino > 0.12)
        garra(L, m, q)
        L.pon(m & (np.abs(d - c) < 0.016) & (ss > 0.25) & (t < 0.6), 0, D)
    if 1 <= i <= 3:
        x, y = M["punta"](M["cabeza"], 1.0)
        estrella(L, x, y, (8, 10, 7)[i - 1], 2.2, 4, 0.3, 0, D, 0.4)
    g = np.random.RandomState(21)
    for j in range(10):
        nace = g.uniform(0.05, 0.4)
        k = (t - nace) / 0.4
        if 0 <= k < 1:
            x, y = M["punta"](g.uniform(0.1, 0.95), 1.08 + 0.35 * k + 0.1 * g.uniform())
            rombo(L, x, y + 4 * k, 2.2 if k < 0.5 else 1.2, 4)
            rombo(L, x, y + 4 * k, 1.2 if k < 0.5 else 0.5, 2)
    L.limpia(4)
    L.contorno(D, 6)
    if t > 0.9:
        L.tono[:] = -1


@estampa("EstDragonTajo2", amplia=2, nota="el rasguño de arriba abajo: tres uñas gordas de jade que bajan y dejan su marca; centrado, de pie")
def _(L, i, t):
    se_va = ruido(L.X * 0.2, L.Y * 0.14 + t * 6, 3) > suave(0.5, 0.95, t) * 1.2
    abre = np.sin(np.pi * np.clip(t * 1.1, 0, 1)) ** 0.5
    for j, x0 in enumerate((-14, 0, 14)):
        baja = suave(-0.02 + j * 0.03, 0.2 + j * 0.03, t)
        alto = (46, 56, 38)[j]
        q = np.clip((L.Y - 4 - (56 - alto) * 0.6) / alto, 0, 1)
        eje = x0 + 6 * (q - 0.5) + 2.5 * np.sin(q * 3)
        ancho = (1.2 + 5.2 * abre) * np.sin(np.pi * q) ** 0.7
        m = (q > 1 - baja * 1.02) & (q > 0) & (q < 1) & se_va & (ancho > 0.9)
        v = np.abs(L.X - eje)
        garra(L, m & (v < ancho * 1.45), v / np.maximum(ancho, 1e-3))
        L.pon(m & (v < 0.6) & (q > 0.15) & (q < 0.85) & (t < 0.6), 0, D)
        if baja < 0.98 and t < 0.3:
            estrella(L, x0 + 6 * (0.5 - baja), 4 + (56 - alto) * 0.6 + alto * (1 - baja), 8, 2.2, 4, 0.0, 0, D, 0.3)
    escamas(L, t, 5, 9, 24, 0, 30, -8)
    L.limpia(4)
    L.contorno(D, 6)
    if t > 0.9:
        L.tono[:] = -1


# ---------------------------------------------------------------- el reventón
@estampa("EstDragonEstalla", amplia=2, nota="el zarpazo que revienta: nube de jade con volumen, tres cortes de garra que la cruzan y escamas grandes que saltan girando; centrado")
def _(L, i, t):
    x0, cy = 0.0, L.n / 2
    if i < 2:
        fogonazo(L, i, 0, cy, D, 1.0, 7)
        return
    crece = 1 - (1 - np.clip((t - 0.04) / 0.4, 0, 1)) ** 2.8
    for b in sorted(bocanadas(8, 26, 16.5, 8.2), key=lambda b: b["z"]):  # la nube: clara al nacer, azul honda al apagarse
        k = np.clip((t - 0.05 - b["nace"]) / b["vive"], 0, 1)
        if k >= 1:
            continue
        frio = k * 0.9 + np.hypot(b["x"], b["y"]) / 19 * 0.22
        g = b["r"] * (0.62 + 0.55 * suave(0, 0.3, k)) * (1 - 0.5 * suave(0.55, 1, k))
        bola(L, x0 + b["x"] * crece, cy + b["y"] * crece + b["sube"] * 0.6 * k * k, g, 1.7 + frio * 3.6, D, hueco=suave(0.5, 1.0, k) * 0.98)
    r = np.random.RandomState(31)
    for j in range(11):  # escamas de verdad: escudos con punta, filo claro y raya al centro
        a, lejos, vive = (j + r.uniform(-0.3, 0.3)) / 11 * 2 * np.pi, r.uniform(23, 31), r.uniform(0.7, 0.95)
        k = np.clip((t - 0.06) / vive, 0, 1)
        if k >= 1:
            continue
        s = 1 - (1 - k) ** 2.2
        x, y, e = x0 + np.cos(a) * lejos * s, cy + np.sin(a) * lejos * s + 3 * k - 7 * k * k, a + r.uniform(-2.2, 2.2) * k
        m = r.uniform(4.6, 6.6) * (1 - 0.62 * suave(0.45, 1, k))
        dx, dy = L.X - x, L.Y - y
        u, w = (dx * np.cos(e) + dy * np.sin(e)) / m, np.abs(-dx * np.sin(e) + dy * np.cos(e)) / m
        borde = np.where(u < 0.1, np.sqrt(np.clip(1 - ((u - 0.1) / 0.95) ** 2, 0, 1)) * 0.82, np.clip(1 - (u - 0.1) / 1.15, 0, 1) * 0.82)
        si = (u > -0.85) & (u < 1.25) & (w < borde)
        L.pon((u > -0.85 - 1.3 / m) & (u < 1.25 + 1.3 / m) & (w < borde + 1.2 / m), 6, D)
        L.pon(si, 3, D)
        L.pon(si & (w < borde * 0.62), 2, D)
        L.pon(si & (u < -0.25), 4, D)
        L.pon(si & (w < 0.16) & (u > -0.3), 1, D)
    abre, quiebra = suave(0.02, 0.24, t), suave(0.46, 0.92, t)
    if quiebra < 1:  # los tres cortes de la garra, en diagonal y algo curvos
        q = 0.92  # hacia dónde van
        u, w = (L.X - x0) * np.cos(q) + (L.Y - cy) * np.sin(q), -(L.X - x0) * np.sin(q) + (L.Y - cy) * np.cos(q)
        for j, (sep, largo, gordo) in enumerate(((-11.5, 31, 3.9), (0.0, 38, 5.4), (11.5, 33, 4.1))):
            largo = largo * (0.35 + 0.65 * abre)
            z = np.clip(np.abs(u) / largo, 0, 1)
            ancho = gordo * (1 - z ** 1.35) * (1 - 0.55 * quiebra)
            fuera = np.abs(w - sep - 5.5 * (1 - z ** 2) + 3.4)
            vive = ruido(L.X * 0.24, L.Y * 0.24 + j * 5, 6) > quiebra * 1.08 - 0.05
            m = (np.abs(u) < largo) & vive & (ancho > 0.5)
            L.pon(m & (fuera < ancho + 1.5), 6, D)
            L.pon(m & (fuera < ancho), 2, D)
            L.pon(m & (fuera < ancho * 0.74), 1, D)
            L.pon(m & (fuera < ancho * 0.46), 0, D)
    L.limpia()
    L.contorno(D, 6)
    brasas(L, t, 14, 16, 31, ORO, x0, cy, cae=5)


@estampa("EstDragonMuerde", amplia=2, nota="la mordida: fauces de luz de jade (fila de colmillos arriba y abajo, encías azules con escamas) que se abren, se cierran de golpe y se quiebran; centrada")
def _(L, i, t):
    cy = L.n / 2
    hueco = (4, 8, 11, 12, 0)[i] if i < 5 else 0
    sale = min(1.0, (i + 1) / 2.5)
    X = L.X / sale

    def fila(signo, corre):
        y = (L.Y - cy) * signo / sale  # hacia afuera de la boca
        base = hueco + 9 + 5 * (1 - (X / 27) ** 2) - (11 if hueco == 0 else 0) * 0 
        base = (hueco if hueco else 1.5) + 5.5 * np.clip(1 - (X / 27) ** 2, 0, 1) + 7
        encia = (np.abs(X) < 27) & (y > base) & (y < base + 7.5 - 2.5 * (np.abs(X) / 27) ** 2)
        L.pon(encia, 5, D)
        L.pon(encia & (y < base + 2), 4, D)
        u = np.mod(X + 3 + (np.floor((y - base) / 3) % 2) * 3, 6) - 3
        L.pon(encia & (y > base + 2) & (np.abs(np.hypot(u, np.mod(y - base, 3) - 3) - 2.6) < 0.55), 3, D)
        for n in range(-3, 4):
            x0 = n * 7.6 + corre
            if abs(x0) > 25:
                continue
            largo = 15 if abs(n) == 2 else 10 if abs(n) < 2 else 7
            if hueco == 0:
                largo = min(largo, 12)
            w = 3.2 * np.clip(1 - (base - y) / largo, 0, 1)
            d = (np.abs(X - x0) < w) & (y <= base) & (y > base - largo)
            L.pon(d, 1, D)
            L.pon(d & (X - x0 < -w * 0.2), 0, D)
            L.pon(d & (X - x0 > w * 0.45), 2, D)
    fila(1, 0.0)
    fila(-1, 3.8)
    if i in (4, 5):  # el destello de la mordida
        estrella(L, 0, cy, (30, 22)[i - 4], (5, 3)[i - 4], 4, 0.0, 1, D, 0.55)
        estrella(L, 0, cy, (24, 16)[i - 4], (3, 1.8)[i - 4], 4, 0.0, 0, D, 0.55)
    if t > 0.62:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, float(suave(0.62, 1.0, t)), 0, cy, 4, n=30, lejos=20, cae=10)
    if i >= 4:
        escamas(L, t - 0.2, 11, 10, 28, 0, cy, 2)
    L.limpia(2)
    L.contorno(D, 6)


@estampa("EstDragonMelena", modo="ciclo", amplia=2, nota="la cabeza del dragón vista por la nuca: cuernos de oro arriba y melena de jade ondeando a los lados; hueca en medio, ahí va el jugador")
def _(L, i, t):
    cy = L.n / 2
    w = 2 * np.pi * t
    for lado in (-1, 1):
        for j, (ang, largo, ancho) in enumerate(((62, 15, 5), (36, 20, 6), (10, 22, 6.5), (-16, 22, 6.5), (-42, 20, 6), (-66, 16, 5))):
            q = np.radians(ang if lado > 0 else 180 - ang)
            mece = 2.4 * np.sin(w + j * 1.1 + lado)
            bx, by = lado * 7, cy + 2
            q2 = q + 0.07 * np.sin(w + j * 1.3)
            pico(L, bx, by, q2, 3, largo + mece, ancho, 5, D, 1.4, j + w)
            pico(L, bx, by, q2, 3, (largo + mece) * 0.82, ancho * 0.62, 4, D, 1.4, j + w)
            pico(L, bx, by, q2, largo * 0.25, (largo + mece) * 0.68, ancho * 0.3, 3, D, 1.4, j + w)
    # la nuca: un arco de escamas sobre el hueco
    nuca = (np.hypot(L.X / 15, (L.Y - cy - 4) / 17) < 1) & (L.Y > cy + 6)
    L.pon(nuca, 3, D)
    L.pon(nuca & (L.Y > cy + 16), 2, D)
    u = np.mod(L.X + 3 * (np.floor((L.Y - cy) / 4.5) % 2), 6) - 3
    L.pon(nuca & (np.abs(np.hypot(u, np.mod(L.Y - cy, 4.5) - 4.5) - 3.4) < 0.6), 4, D)
    for lado in (-1, 1):  # cuernos
        tira(L, [(lado * 7, cy + 16), (lado * 15, cy + 24), (lado * 16.5, cy + 31)], [3.2, 2.4, 0], 2, ORO)
        tira(L, [(lado * 14, cy + 23), (lado * 23, cy + 27)], [2.0, 0], 2, ORO)
        tira(L, [(lado * 7.6, cy + 17), (lado * 14.4, cy + 24), (lado * 16, cy + 29)], [1.1, 0.8, 0], 1, ORO)
    L.quita(np.hypot(L.X / 9.5, (L.Y - cy + 3) / 14) < 1)  # el hueco: aquí va quien embiste
    L.limpia()
    L.contorno(D, 6)


# ---------------------------------------------------------------- lo que brota
@estampa("EstDragonBrota", amplia=2, nota="un colmillo de jade sale del piso, curvo y afilado, brilla y se quiebra; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.03) / 0.2, 0, 1)) ** 2.4
    y0 = -56 * (1 - sube)
    Y = L.Y - y0
    q = np.clip(Y / 54, 0, 1)
    eje = -5 + 13 * q ** 1.8
    ancho = 10.5 * (1 - q) ** 0.75 + 0.2
    v = (L.X - eje) / np.maximum(ancho, 1e-3)
    m = (Y > -4) & (Y < 54) & (np.abs(v) < 1) & (L.Y > 0.5)
    L.pon(m, 3, D)
    L.pon(m & (v < 0.15), 2, D)
    L.pon(m & (v < -0.35), 1, D)
    L.pon(m & (v > 0.55), 4, D)
    L.pon(m & (np.abs(v + 0.15) < 0.09) & (q > 0.08), 0, D)  # la arista
    L.pon(m & (np.mod(Y + v * 3, 11) < 1.1) & (v > -0.1) & (q < 0.8), 4, D)  # vetas
    if 3 <= i <= 6:
        estrella(L, 8, 54 + y0, (7, 10, 8, 5)[i - 3], 2.2, 4, 0.0, 0, D, 0.3)
    if t > 0.68:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, float(suave(0.68, 1.0, t)), 0, 26, 7, n=22, lejos=16, cae=18)
    f = np.sin(np.pi * np.clip(t * 1.3, 0, 1)) ** 0.5
    for x, k, g in ((-17, 6.5, 1), (15, 5.5, -1)):  # nubes al pie
        if f > 0.15:
            rizo(L, x, 6.5 * f, k * f, 1.5, g, 1, 0.8)
    escamas(L, t, 3, 6, 20, 0, 30, 4)
    L.limpia(2)
    L.contorno(D, 6)


# ---------------------------------------------------------------- lo que envuelve y se queda
@estampa("EstDragonAura", modo="ciclo", n=48, amplia=2, nota="llamas de jade con orilla azul que envuelven al cuerpo: van detrás de él")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((-12, 27, 6.5, 0.0), (12, 29, 6.5, 2.2), (-5, 37, 7, 4.4), (6, 35, 7, 1.1), (0, 44, 8, 3.3), (-17, 17, 4.6, 5.0), (17, 16, 4.6, 0.7)):
        h = np.maximum(h, lengua(L, t, x, 1.0 + 4.5 * (1 - (x / 20) ** 2), a - 3, w, s))
    L.pon(h > 0.02, 5, D)
    L.pon(h > 0.16, 4, D)
    L.pon(h > 0.36, 3, D)
    L.pon(h > 0.58, 2, D)
    L.pon(h > 0.8, 1, D)
    g = np.random.RandomState(4)
    for j in range(7):
        k = (t + g.uniform()) % 1
        rombo(L, g.uniform(-19, 19) + 2 * np.sin(k * 9 + j), 10 + 36 * k, 1.6, 1)
    L.limpia()
    L.contorno(D, 6)


@estampa("EstDragonQueda", modo="ciclo", n=24, amplia=4, nota="una llama de jade que se queda ardiendo")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((0, 21, 6.2, 0.3), (-5, 12, 3.8, 2.4), (5.5, 11, 3.8, 4.1)):
        h = np.maximum(h, lengua(L, t, x, 1.0, a, w, s))
    L.pon(h > 0.02, 4, D)
    L.pon(h > 0.22, 3, D)
    L.pon(h > 0.45, 2, D)
    L.pon(h > 0.66, 1, D)
    L.pon(h > 0.84, 0, D)
    L.contorno(D, 6)


@estampa("EstDragonBocanada", n=32, amplia=4, nota="bocanada de aliento de jade: gajos que se hinchan y se abren, con escamas que salen volando")
def _(L, i, t):
    y0 = L.n * 0.46
    humo(L, t, 47, y0, [(1, D, 1.2, 4.6)])
    if t < 0.2:
        disco(L, 0, y0, 6 * (1 - t * 2.6), 0, D)
    for j, q in enumerate((0.5, 2.4, 4.3)):
        k = t * 1.1 + j * 0.05
        if 0.12 < k < 0.9:
            lejos = 5 + 11 * k
            rombo(L, np.cos(q) * lejos, y0 + np.sin(q) * lejos + 3 * k, 3.0 * (1 - 0.4 * k), 5)
            rombo(L, np.cos(q) * lejos, y0 + np.sin(q) * lejos + 3 * k, 2.0 * (1 - 0.4 * k), 2 if j else 1)
    L.limpia()
    L.contorno(D, 6)


# ---------------------------------------------------------------- el piso
@estampa("EstDragonOnda", n=128, amplia=1, nota="el aro de olas de jade que corre por el piso, visto desde arriba; hueco desde el principio")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 22.0)
    ancho = min(ancho, fuera * 0.4)
    ola = 5 * np.abs(np.sin(a * 9 + 0.4)) ** 0.7 + 2 * np.abs(np.sin(a * 23))
    o = fuera - 4 + ola
    d = (o - r) / ancho
    roto = 0.5 + 0.5 * np.sin(a * 11 + 3 * np.sin(a * 3)) * np.sin(a * 5 + 1.3)
    si = (d > 0) & (d < 0.85) & (roto > suave(0.5, 1.08, t))
    L.pon(si, 5, D)
    L.pon(si & (d < 0.7), 4, D)
    L.pon(si & (d < 0.5), 3, D)
    L.pon(si & (d < 0.3), 2, D)
    L.pon(si & (d < 0.13), 1, D)
    L.limpia()
    L.contorno(D, 6)


@estampa("EstDragonSello", modo="fija", n=128, amplia=4, nota="el círculo del dragón en el piso: un cinturón de escamas, nubes en rizo y la perla al centro")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    cy = L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, D)
    L.pon(r <= 58, 6, D)
    L.pon((r <= 58) & (ruido(x * 0.13, y * 0.13, 3) > 0.6), 5, D)
    aro(56, 58.5, 4); aro(53.8, 56, 2); aro(52.6, 53.8, 4)
    # cinturón de escamas: tres hileras encontradas
    for fila in range(3):
        r0 = 49 - fila * 5.2
        n = 26
        u = np.mod(a / (2 * np.pi) * n + 0.5 * fila, 1) - 0.5
        dd = np.hypot(u * 2 * np.pi * r0 / n, r - (r0 - 2.6))
        L.pon((np.abs(dd - 4.6) < 0.8) & (r > r0 - 2.6) & (r < r0 + 2.8), 3 if fila != 1 else 2, D)
    aro(34.6, 36, 4); aro(33.2, 34.6, 1)
    for j in range(3):
        q = j / 3 * 2 * np.pi + 0.5
        rizo(L, 21 * np.cos(q), cy + 21 * np.sin(q), 7.5, 1.5, 1, 1, 0.0)
    d0 = np.hypot(x + 1.5, y - 1.5)
    L.pon(r < 9.5, 4, D)
    L.pon(r < 8.2, 3, D)
    L.pon((r < 8.2) & (d0 < 7), 2, D)
    L.pon((r < 8.2) & (d0 < 4.6), 1, D)
    L.pon(d0 < 2, 0, D)


@estampa("EstDragonHuella", modo="fija", n=96, amplia=5, nota="el zarpazo en el piso: mancha honda con tres surcos de jade encendido, vista desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    borde = 27 + 14 * ruido(np.cos(a) * 1.7 + 5, np.sin(a) * 1.7 + 5, 6) + 3 * np.sin(a * 7 + 1) * np.sin(a * 2)
    m = r < borde
    L.pon(m, 6, D)
    L.pon(m & (ruido(x * 0.16, y * 0.16, 7) > 0.6), 5, D)
    L.pon(m & (r > borde - 2.2), 5, D)
    for j in (-1, 0, 1):
        arco = np.hypot(x - 6, y + 70 - j * 11)
        largo = 30 - 4 * abs(j)
        ancho = 3.6 * np.clip(1 - (np.abs(x - j * 2) / largo) ** 2, 0, 1) ** 0.7
        c = np.abs(arco - 70)
        dentro = np.abs(x - j * 2) < largo
        L.pon((c < ancho + 1.3) & dentro, 5, D)
        L.pon((c < ancho) & dentro, 4, D)
        L.pon((c < ancho * 0.6) & dentro, 2, D)
        L.pon((c < ancho * 0.25) & dentro, 0, D)


# ---------------------------------------------------------------- la figura
def _cabeza(L, y0, abre, ojos, t, tiembla=0.0):
    """La cabeza del dragón de frente: cuernos, melena, ceño, bigotes y la quijada que se abre (abre 0..1)."""
    X, Y = L.X - tiembla, L.Y - y0
    ox = tiembla
    # melena: picos hacia afuera, detrás de la cara
    for lado in (-1, 1):
        for j, (ang, largo, ancho) in enumerate(((62, 30, 6), (36, 35, 6.5), (10, 35, 6.5), (-16, 31, 6), (-42, 25, 5.5))):
            q = np.radians(ang if lado > 0 else 180 - ang)
            bx, by = ox + lado * 10, 56 + y0
            pico(L, bx, by, q, 4, largo, ancho, 5, D, 1.2, j + t * 6)
            pico(L, bx, by, q, 4, largo * 0.82, ancho * 0.62, 4, D, 1.2, j + t * 6)
            pico(L, bx, by, q, largo * 0.3, largo * 0.7, ancho * 0.3, 3, D, 1.2, j + t * 6)
    # cuernos
    for lado in (-1, 1):
        tira(L, [(ox + lado * 8, 70 + y0), (ox + lado * 17, 81 + y0), (ox + lado * 18.5, 93.5 + y0)], [3.4, 2.5, 0], 2, ORO)
        tira(L, [(ox + lado * 16, 80 + y0), (ox + lado * 27, 87 + y0)], [2.2, 0], 2, ORO)
        tira(L, [(ox + lado * 8.6, 71 + y0), (ox + lado * 16.4, 81 + y0), (ox + lado * 18, 91 + y0)], [1.2, 0.9, 0], 1, ORO)
    # la quijada de abajo y el fondo de la boca
    jy = 37 - 21 * abre
    if abre > 0.05:
        boca = (np.abs(X) < 13 - (38 - Y) * 0.06) & (Y > jy - 2) & (Y < 40)
        L.pon(boca, 6, D)
        L.pon(boca & (np.abs(X) > 10.5), 5, D)
        ry = (38 + jy) / 2
        luz = np.hypot(X, (Y - ry) * 1.1)
        k = 7.5 * abre
        L.pon(boca & (luz < k), 3, D)
        L.pon(boca & (luz < k * 0.72), 2, D)
        L.pon(boca & (luz < k * 0.46), 1, D)
        L.pon(boca & (luz < k * 0.22), 0, D)
    for lado in (-1, 1):  # las comisuras
        linea(L, (ox + lado * 16, 45 + y0), (ox + lado * 13, jy - 1 + y0), 2.6, 2.2, 4, D)
    quij = (np.abs(X) < 14.5 - 0.5 * (jy - Y)) & (Y < jy) & (Y > jy - 8.5)
    L.pon(quij, 3, D)
    L.pon(quij & (Y < jy - 5), 4, D)
    L.pon(quij & (Y > jy - 1.6), 2, D)
    pico(L, ox, jy - 7 + y0, -np.pi / 2, 0, 11, 3.6, 5, D)  # la barba
    pico(L, ox, jy - 7 + y0, -np.pi / 2, 0, 8, 2.0, 4, D)
    for lado in (-1, 1):  # colmillos de abajo
        tri = (np.abs(X - lado * 8.5) < 2.2 * (1 - (Y - jy) / 6.5)) & (Y >= jy) & (Y < jy + 6.5)
        L.pon(tri, 0, D)
        L.pon(tri & ((X - lado * 8.5) * lado > 0.6), 1, D)
    # la cara
    frente = np.hypot(X / 19.5, (Y - 63) / 13.5) < 1
    mejillas = np.hypot(X / 23.5, (Y - 52) / 11) < 1
    cara = (frente | mejillas) & (Y > 40)
    L.pon(cara, 3, D)
    L.pon(cara & (Y < 47), 4, D)
    L.pon(cara & (Y > 66) & (np.abs(X) < 13), 2, D)
    esc = cara & (Y > 63) & (np.abs(X) < 16)
    u = np.mod(X + 3 * (np.floor((Y - 63) / 4.5) % 2), 6) - 3
    L.pon(esc & (np.abs(np.hypot(u, np.mod(Y - 63, 4.5) - 4.5) - 3.4) < 0.6), 4, D)
    hocico = (np.hypot(X / 15, (Y - 46.5) / 10.5) < 1) & (Y > 37.5)
    L.pon(hocico, 2, D)
    L.pon(hocico & (Y < 42.5), 3, D)
    L.pon(hocico & (Y > 50) & (np.abs(X) < 5.5), 1, D)
    L.pon((np.abs(X) < 6.5) & (Y > 42.5) & (Y < 48.5), 3, D)  # la nariz
    L.pon((np.abs(X) < 5.5) & (Y > 46.5) & (Y < 48.5), 1, D)
    for lado in (-1, 1):
        L.pon((np.abs(X - lado * 3.6) < 1.5) & (np.abs(Y - 44.4) < 1.2), 6, D)
    L.pon((np.abs(X) < 14) & (Y > 37) & (Y < 38.8), 5, D)  # el labio
    for lado in (-1, 1):
        ex = X * lado
        ceja = (np.abs(Y - (59.5 + 0.5 * ex)) < 2.6) & (ex > 1.5) & (ex < 20)
        hueco = (ex > 4) & (ex < 16.5) & (Y < 59.5 + 0.5 * ex - 2.2) & (Y > 54 + 0.2 * ex) & (Y > 60.5 - 0.9 * (ex - 3.5) - 3)
        L.pon(hueco, 6, D)
        ojo = hueco & (Y > 55.2 + 0.2 * ex)
        L.pon(ojo, 3 - 2 * ojos, ORO)
        L.pon(ojo & (np.abs(ex - 9.5) < 3), 2 - 2 * ojos, ORO)
        L.pon(ojo & (np.abs(ex - 9.5) < 0.9), 6, D)
        L.pon(ceja, 5, D)
        L.pon(ceja & (Y - (59.5 + 0.5 * ex) > 1.2), 1, D)
    for lado in (-1, 1):  # colmillos de arriba y dientes
        tri = (np.abs(X - lado * 9.5) < 2.7 * (1 - (38 - Y) / 9)) & (Y <= 38) & (Y > 29)
        L.pon(tri, 0, D)
        L.pon(tri & ((X - lado * 9.5) * lado > 0.7), 1, D)
    if abre > 0.3:
        L.pon((np.abs(X) < 6.5) & (Y <= 37.2) & (Y > 34.5) & (np.mod(X + 0.5, 3.2) < 2.2), 0, D)
    # bigotes
    for lado in (-1, 1):
        w = np.sin(t * 12 + lado)
        pts = [(ox + lado * 12, 44 + y0), (ox + lado * 24, 39 + 2 * w + y0), (ox + lado * 35, 46 - 3 * w + y0), (ox + lado * 43, 60 + 3 * w + y0)]
        tira(L, pts, [1.9, 1.7, 1.2, 0], 4, D)
        tira(L, pts, [1.0, 0.9, 0.6, 0], 1, D)


@estampa("EstDragonCabeza", n=96, amplia=1, nota="la cabeza del dragón de frente: sale entre nubes, abre la quijada y ruge (le brillan los ojos y la garganta) y se deshace; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.02) / 0.17, 0, 1)) ** 2.2
    abre = float(suave(0.24, 0.42, t) * (1 - 0.25 * suave(0.7, 0.85, t)))
    ojos = float(suave(0.18, 0.3, t))
    ruge = 6 <= i <= 11
    y0 = -84 * (1 - sube) + 3 + (1.2 if ruge and i % 2 else 0)
    _cabeza(L, y0, abre, ojos, t, (1.0 if i % 2 else -1.0) if ruge else 0.0)
    L.quita(L.Y < 1)
    if ruge:  # el rugido: aros que salen de la garganta
        cy = 27 + y0
        r, a = np.hypot(L.X, (L.Y - cy) * 1.25), np.arctan2(L.Y - cy, L.X)
        for n in range(2):
            rr = 17 + 9 * ((i - 6 + n * 3) % 6)
            m = (np.abs(r - rr) < 1.3) & (np.sin(a) < 0.15) & (np.sin(a * 7 + n) > -0.5) & (L.tono < 0) & (L.Y > 1)
            L.pon(m, 1 if rr < 40 else 2, D)
    if t > 0.82:
        L.quita(ruido(L.X * 0.2, L.Y * 0.15 - t * 6, 9) < suave(0.82, 1.0, t) * 1.05)
    fu = np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** 0.4
    if fu > 0.2:  # nubes al pie
        for x, k, g in ((-34, 8, 1), (-14, 6.5, -1), (10, 7, 1), (32, 8, -1)):
            rizo(L, x, 8.5 * fu, k * fu, 1.7, g, 1, 0.8)
    L.limpia()
    L.contorno(D, 6)


# ---------------------------------------------------------------- el que vuela
@estampa("EstDragonBola", modo="ciclo", n=96, amplia=2, nota="el dragón entero visto desde arriba, volando: cabeza con cuernos de oro y melena, cuerpo que ondula, garras abiertas y cola; la cabeza va ABAJO (hacia donde vuela)")
def _(L, i, t):
    w = 2 * np.pi * t
    # el camino del cuerpo: u = 0 en la nuca, 1 en la punta de la cola
    u = np.linspace(0, 1, 170)
    ax = (3.5 + 17 * u ** 0.75) * np.sin(2 * np.pi * 1.18 * u - w + 0.5) - 3.5 * np.sin(0.5 - w)
    hx = 2.2 * np.sin(-w - 0.5)
    ax = ax + hx * (1 - u)
    ay = 30 + 55 * u
    arco = np.concatenate(([0], np.cumsum(np.hypot(np.diff(ax), np.diff(ay)))))
    grueso = np.interp(u, (0, 0.18, 0.45, 0.75, 0.93, 1), (8.2, 9.6, 8.2, 5.0, 2.0, 0.4))
    d = np.hypot(L.X[..., None] - ax, L.Y[..., None] - ay)
    j = np.argmin(d - grueso, axis=-1)
    dist = np.take_along_axis(d, j[..., None], -1)[..., 0]
    tx, ty = np.gradient(ax), np.gradient(ay)
    largo = np.hypot(tx, ty)
    nx, ny = ty / largo, -tx / largo  # hacia su derecha
    v = ((L.X - ax[j]) * nx[j] + (L.Y - ay[j]) * ny[j]) / np.maximum(grueso[j], 0.4)
    s = arco[j]
    cuerpo = dist < grueso[j]

    def pata(donde, lado, abre):
        q = int(donde * 169)
        bx, by = ax[q] + nx[q] * lado * grueso[q] * 0.7, ay[q] + ny[q] * lado * grueso[q] * 0.7
        ang = np.arctan2(ny[q] * lado, nx[q] * lado)
        codo = (bx + np.cos(ang) * 7, by + np.sin(ang) * 7 + 3.5)
        mano = (codo[0] + np.cos(ang) * 5.5, codo[1] - 6 + abre)
        linea(L, (bx, by), codo, 3.4, 2.8, 4, D)
        linea(L, codo, mano, 2.8, 2.4, 3, D)
        for k in (-0.75, 0, 0.75):
            a = -np.pi / 2 + k + lado * 0.25
            pico(L, mano[0], mano[1], a, 0, 7.5, 1.5, 1, ORO)
    mece = 1.6 * np.sin(w * 1 + 1)
    pata(0.24, 1, mece)
    pata(0.24, -1, -mece)
    pata(0.6, 1, -mece)
    pata(0.6, -1, mece)
    # el abanico de la cola
    for k in (-0.6, -0.2, 0.2, 0.6):
        a = np.arctan2(ty[-8], tx[-8]) + k
        pico(L, ax[-10], ay[-10], a, 0, 12 - 5 * abs(k), 2.6, 4 if abs(k) > 0.4 else 3, D)
    L.pon(cuerpo, 3, D)
    L.pon(cuerpo & (v < -0.3), 2, D)
    L.pon(cuerpo & (v > 0.4), 4, D)
    fila = np.floor(s / 5.2)
    q = np.mod(v * 10 + 3.3 * (fila % 2), 6.6) - 3.3
    L.pon(cuerpo & (np.abs(np.hypot(q, (np.mod(s, 5.2) - 0.4) * 0.95) - 3.7) < 0.62) & (np.abs(v) < 0.9), 4, D)  # escamas
    L.pon(cuerpo & (np.abs(v) > 0.86), 5, D)
    # la cresta: picos claros que apuntan a la cola
    alto = 1 - np.mod(s, 7.5) / 7.5
    L.pon(cuerpo & (np.abs(v) * grueso[j] < 3.0 * alto + 0.5) & (s > 3), 1, D)
    L.pon(cuerpo & (np.abs(v) * grueso[j] < 1.3 * alto) & (s > 3), 0, D)
    # melena: picos hacia atrás y a los lados
    for lado in (-1, 1):
        for k, (ang, l, a) in enumerate(((78, 19, 4.6), (55, 24, 5.6), (32, 25, 6), (8, 22, 5.6), (-14, 16, 4.6))):
            r = np.radians(ang if lado > 0 else 180 - ang) + 0.08 * np.sin(w + k * 1.2)
            l2 = l + 1.8 * np.sin(w + k * 1.7 + lado)
            for corta, tono, flaca in ((1, 5, 1), (0.82, 4, 0.62), (0.62, 3, 0.3)):
                pico(L, hx + lado * 4, 26, r, 2, l2 * corta, a * flaca, tono, D, 1.1, k + w)
    # la cabeza por arriba, con el hocico hacia abajo
    X, Y = L.X - hx, L.Y
    craneo = np.hypot(X / 11.5, (Y - 24) / 9.5) < 1
    hocico = (np.abs(X) < 6.6 + 0.12 * (Y - 5) + 1.2 * (Y < 9)) & (Y > 3.5 + 0.12 * X ** 2 * 0.5) & (Y < 24)
    L.pon(craneo | hocico, 3, D)
    L.pon((craneo | hocico) & (X < -3.5), 2, D)
    L.pon((craneo | hocico) & (X > 5), 4, D)
    L.pon((np.abs(X) < 2.6) & (Y > 9) & (Y < 31), 1, D)  # la frente
    L.pon((np.abs(X) < 1.0) & (Y > 11) & (Y < 30), 0, D)
    for lado in (-1, 1):
        L.pon((np.abs(X - lado * 3.7) < 1.3) & (np.abs(Y - 6.8) < 1.2), 6, D)  # la nariz
        ex = X * lado
        L.pon((ex > 4.2) & (ex < 11.8) & (np.abs(Y - (21.5 - 0.45 * (ex - 4))) < 2.4), 6, D)
        L.pon((ex > 5.4) & (ex < 11) & (np.abs(Y - (21.3 - 0.45 * (ex - 4))) < 1.3), 0, ORO)  # los ojos
        L.pon((ex > 3.4) & (ex < 11.5) & (np.abs(Y - (25.2 - 0.3 * (ex - 4))) < 1.4), 1, D)  # la ceja
        # cuernos hacia atrás
        tira(L, [(hx + lado * 6, 28), (hx + lado * 12.5, 38), (hx + lado * 13.5, 51)], [3.0, 2.3, 0], 2, ORO)
        tira(L, [(hx + lado * 12, 37), (hx + lado * 21, 43)], [2.0, 0], 2, ORO)
        tira(L, [(hx + lado * 6.4, 29), (hx + lado * 12, 38), (hx + lado * 13, 48)], [1.0, 0.8, 0], 1, ORO)
        # bigotes que se van hacia atrás
        o = 2.5 * np.sin(w + lado)
        tira(L, [(hx + lado * 6, 8), (hx + lado * 17, 5 + o), (hx + lado * 26, 14 - o), (hx + lado * 32, 27 + o)], [1.5, 1.4, 1.0, 0], 1, D)
    L.limpia()
    L.contorno(D, 6)
