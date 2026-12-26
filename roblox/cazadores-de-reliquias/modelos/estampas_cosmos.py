# Estampas del cosmos: la supernova (destello de siete puntas y nubes de nebulosa), el géiser de nebulosa, el tajo de noche estrellada, los anillos,
# la ventana al espacio, y sus figuras: la galaxia en espiral, el agujero negro con su disco y el planeta de los anillos.
import numpy as np
from estampas_base import *

# la noche del espacio: de la estrella al azul hondo
ESCALAS["Noche"] = [C(x) for x in "FFFFFF A9D4FF 5674E8 3B34B0 2A1C82 1A1058 0C0630".split()]
K, N = "Cosmos", "Noche"


def lucero(L, x, y, g, tono=0, escala=K):
    """Una estrellita de cuatro puntas (g = lo que mide su brazo); con menos de 1, un punto."""
    if g < 1:
        cuadro(L, x, y, 1.1, tono, escala)
        return
    L.pon(((np.abs(L.X - x) <= g + 0.5) & (np.abs(L.Y - y) < 0.6)) | ((np.abs(L.Y - y) <= g + 0.5) & (np.abs(L.X - x) < 0.6)), tono, escala)
    if g >= 2.5:
        L.pon((np.abs(L.X - x) < 1.6) & (np.abs(L.Y - y) < 1.6), tono, escala)


def titilan(L, t, sem, n, donde, grande=2.6, tono=0):
    """Estrellas que titilan en lugares fijos: donde(r) regresa (x, y). Con t de 0 a 1 dan la vuelta."""
    g = np.random.RandomState(sem)
    for j in range(n):
        x, y = donde(g)
        k = (t * (1 + j % 2) + g.uniform()) % 1
        b = np.sin(k * np.pi) ** 2 * grande * g.uniform(0.5, 1)
        if b > 0.35:
            lucero(L, x, y, b, tono if b > 1 else 1)


def cielo(L, donde, sem=0, hondo=5, nubes=0.68, cada=34):
    """Rellena con noche estrellada: azul hondo, manchas de nebulosa y estrellas fijas."""
    m = ruido(L.X * 0.13, L.Y * 0.13, sem)
    L.pon(donde, hondo, N)
    L.pon(donde & (m > 0.52), hondo - 1, N)
    L.pon(donde & (m > nubes), 5, K)
    L.pon(donde & (m > nubes + 0.12), 4, K)
    g = np.random.RandomState(40 + sem)
    for j in range(int(donde.sum() / cada)):
        ys, xs = np.nonzero(donde)
        q = g.randint(len(xs))
        x, y = L.X[ys[q], xs[q]], L.Y[ys[q], xs[q]]
        if j % 5 == 0:
            T = Lienzo(L.n)
            lucero(T, x, y, 1.6)
            L.pon((T.tono >= 0) & donde, 0, K)
        else:
            L.pon(donde & (np.abs(L.X - x) < 0.6) & (np.abs(L.Y - y) < 0.6), 0 if j % 2 else 1, N)


def nebulosa(L, h, tonos=(5, 4, 3, 2, 1, 0), cortes=(0.0, 0.16, 0.34, 0.52, 0.7, 0.86)):
    for c, tono in zip(cortes, tonos):
        L.pon(h > c, tono, K)


@estampa("EstCosmosEstalla", amplia=2, nota="la supernova: destello de siete puntas disparejas y nubes de nebulosa, sin aro; centrada")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        g = (15, 23)[i]
        estrella(L, x0, y0, g + 9, g * 0.26, 7, 0.3, 3, K, 0.38)
        estrella(L, x0, y0, g * 0.8, g * 0.26, 7, 0.3 + np.pi / 7, 4, K, 0.3)
        disco(L, x0, y0, g * 0.6, 2, K)
        estrella(L, x0, y0, g + 5, g * 0.17, 7, 0.3, 0, K, 0.38)
        disco(L, x0, y0, g * 0.44, 0, K)
        L.contorno(K, 5)
        return
    k = (i - 2) / 13
    sale = 1 - (1 - np.clip((k + 0.1) / 0.3, 0, 1)) ** 2.4
    # el anillo, visto de lado: la mitad de atrás pasa detrás de las nubes y la de adelante, enfrente
    c, s = np.cos(-0.36), np.sin(-0.36)
    u, v = (L.X - x0) * c + (L.Y - y0) * s, -(L.X - x0) * s + (L.Y - y0) * c
    d, a = np.hypot(u, v / 0.33), np.arctan2(v / 0.33, u)
    aro = 11 + 21 * (1 - (1 - np.clip(k / 0.6, 0, 1)) ** 2)
    ancho = 4.6 * (1 - k) ** 1.1 + 0.6
    roto = ruido(np.cos(a) * 5 + 9, np.sin(a) * 5 + 9, 2) > suave(0.5, 1.0, k) * 0.95 - 0.05

    def anillo(donde):
        for e, tono in ((ancho + 1.6, 4), (ancho, 2), (ancho * 0.62, 1), (ancho * 0.26, 0)):
            L.pon((np.abs(d - aro) < e) & roto & donde, tono, K)
    for b in sorted(bocanadas(3, 24, 21, 7.8), key=lambda b: b["z"]):  # nubes de nebulosa: azul adentro, magenta afuera
        q = np.clip((k - b["nace"] * 0.5) / b["vive"], 0, 1)
        if q >= 1:
            continue
        lejos = np.hypot(b["x"], b["y"]) / 21
        w = b["r"] * (0.55 + 0.6 * suave(0, 0.3, q)) * (1 - 0.5 * suave(0.5, 1, q))
        bola(L, x0 + b["x"] * sale * (0.92 + 0.3 * q), y0 + b["y"] * sale * (0.92 + 0.3 * q), w, 2.0 + lejos * 2.3 + q * 1.4, K, volumen=1.25, hueco=suave(0.5, 1, q) * 0.98)
    if k < 0.66:  # el destello
        q = (1 - k / 0.66) ** 0.8
        estrella(L, x0, y0, 32 * min(1, sale + 0.2), 4.6 * q, 7, 0.3, 2, K, 0.38)
        estrella(L, x0, y0, 17 * sale, 4.0 * q, 7, 0.3 + np.pi / 7, 2, K, 0.3)
        estrella(L, x0, y0, 30 * min(1, sale + 0.2), 2.8 * q, 7, 0.3, 0, K, 0.38)
        disco(L, x0, y0, 9.5 * q, 1, K)
        disco(L, x0, y0, 6.5 * q, 0, K)
    L.limpia()
    L.contorno(K)
    g = np.random.RandomState(5)
    for j in range(20):  # polvo de estrellas que sale volando
        q, lejos, nace = g.uniform(0, 2 * np.pi), g.uniform(16, 31), g.uniform(0.0, 0.5)
        f = (k - nace) / 0.5
        if 0 < f < 1:
            l = lejos * (0.45 + 0.55 * f ** 0.5)
            lucero(L, x0 + l * np.cos(q), y0 + l * np.sin(q), np.sin(f * np.pi) * g.uniform(1.4, 3.4), 0 if j % 3 else 1)


@estampa("EstCosmosBrota", amplia=2, nota="aurora que se levanta del piso: velos de luz picudos, blancos abajo y magenta arriba, con estrellas; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.05) / 0.26, 0, 1)) ** 2.3
    q = suave(0.52, 1.0, t)
    fase = 2 * np.pi * t
    # (x, alto, medio ancho): los de atrás primero
    velos = [(-17, 34, 6), (17, 37, 6), (-9.5, 48, 6.5), (10.5, 45, 6.5), (0, 61, 7.5), (-23, 20, 4.5), (23.5, 22, 4.5), (5, 30, 5), (-5.5, 33, 5)]
    m = ruido(L.X * 0.3, L.Y * 0.22 - t * 7, 6)
    for j, (x, alto, w) in enumerate(velos):
        h = alto * sube * (0.93 + 0.07 * np.sin(fase * 2 + j * 1.9))
        if h < 3:
            continue
        f = np.clip(L.Y / h, 0, 1.01)
        eje = x * (1 + 0.10 * f) + 1.7 * np.sin(L.Y * 0.16 - fase * 2 + j)  # ondea
        ancho = w * (1 - f ** 2.2) * (1 - 0.35 * f) * (1 - 0.6 * q)
        e = np.abs(L.X - eje) / np.maximum(ancho, 0.05)
        si = (L.Y >= 0.5) & (f < 1) & (e < 1) & (m > q * 1.15 - 0.12 - 0.18 * f)
        raya = 0.55 * (np.floor((L.X - eje) / 2.0) % 2)  # pliegues del velo
        # de la luz al magenta según la altura
        tono = np.interp(f, [0, 0.10, 0.26, 0.48, 0.72, 0.92], [0, 0.6, 1.6, 2.8, 3.8, 4.8]) + raya + 1.2 * (e > 0.72) + (0.5 if j < 4 else 0)
        L.pon(si, np.minimum(tono + 0.5, 5), K)
        L.contorno(K, 6 if j in (3, 4, 8) else 5) if j in (3, 4) else None
    pie = 26 * sube * (1 - q)
    if pie > 2:
        o = (4.4 + 1.2 * np.sin(L.X * 0.7 + t * 19)) * np.sqrt(np.clip(1 - (L.X / pie) ** 2, 0, 1))
        L.pon((L.Y < o) & (L.Y >= 0.5), 1, K)
        L.pon((L.Y < o * 0.5) & (L.Y >= 0.5) & (np.abs(L.X) < pie * 0.8), 0, K)
    if i in (1, 2):
        estrella(L, 0, 7, (30, 25)[i - 1], (6, 3.6)[i - 1], 4, 0.0, 0, K)
    L.quita(L.Y < 0.5)
    L.limpia()
    L.contorno(K)
    titilan(L, t * 2, 23, 14, lambda g: (g.uniform(-26, 26), g.uniform(8, 58)), 3.0 * min(1, sube * 1.2) * (1 - 0.5 * q) + 2.4 * q)


@estampa("EstCosmosTajo", amplia=2, nota="el tajo: un pedazo de noche estrellada con filo de luz; barre por enfrente, visto por la espalda")
def _(L, i, t):
    def orilla(atras, t):
        return 0.25 + 0.75 * (np.abs(((atras * 5 + t * 0.8) % 1) - 0.5) * 2) ** 3

    M = medialuna(L, t, orilla, 0.55)
    si, d, s = M["si"], M["d"], M["s"]
    cielo(L, si, 1)
    L.pon(si & (d > 0.8), 4, K)
    L.pon(si & (d > 0.9), 5, K)
    L.pon(si & (d < 0.34), 3, K)
    L.pon(si & (d < 0.24), 2, K)
    L.pon(si & (d < 0.15), 1, K)
    L.pon(si & (d < 0.08) & (s > 0.3), 0, K)
    if 1 <= i <= 4:
        x, y = M["punta"](M["cabeza"], 0.93)
        estrella(L, x, y, (9, 12, 10, 6)[i - 1], 2.4, 4, 0.0, 0, K)
    L.limpia()
    L.contorno(K)
    g = np.random.RandomState(21)
    for j in range(12):  # estrellas que se le desprenden
        nace = g.uniform(0.05, 0.5)
        k = (t - nace) / 0.45
        if 0 <= k < 1:
            x, y = M["punta"](g.uniform(0.1, 0.95), 1.08 + 0.3 * k + 0.1 * g.uniform())
            lucero(L, x, y + 3 * k, np.sin(k * np.pi) * 2.8, 0 if j % 2 else 1)


@estampa("EstCosmosAura", modo="ciclo", n=48, amplia=2, nota="nebulosa que envuelve al cuerpo, con dos estrellas que le dan vueltas y otras que titilan: va detrás de él")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((-12, 26, 7, 0.0), (12, 28, 7, 2.2), (-5, 36, 7.5, 4.4), (6, 34, 7.5, 1.1), (0, 43, 8.5, 3.3), (-17, 16, 5, 5.0), (17, 15, 5, 0.7)):
        h = np.maximum(h, lengua(L, t, x, 1.0 + 4.5 * (1 - (x / 20) ** 2), a - 3, w, s))
    nebulosa(L, h, (5, 4, 3, 2, 1), (0.0, 0.2, 0.42, 0.64, 0.86))
    L.limpia(2)
    L.contorno(K)
    for j, (cy, w) in enumerate(((12, 19), (24, 15))):
        q = 2 * np.pi * (t + j * 0.5) * (1 if j else -1)
        if np.sin(q) < 0.3:
            lucero(L, w * np.cos(q), cy + w * 0.26 * np.sin(q) + w * np.cos(q) * (0.16 if j else -0.16), 3.2, 0)
    titilan(L, t, 4, 8, lambda g: (g.uniform(-19, 19), g.uniform(8, 44)), 2.4)


@estampa("EstCosmosBola", modo="ciclo", n=48, amplia=2, nota="la estrella que vuela: siete puntas disparejas que laten, con su órbita rota y ladeada")
def _(L, i, t):
    y0 = L.n / 2
    late = 1 + 0.12 * np.sin(4 * np.pi * t)
    mece = 0.5 + 0.1 * np.sin(2 * np.pi * t)

    def orbita(delante):  # pedazos de un aro ladeado: los de atrás se pintan antes que la estrella
        for k in range(72):
            q = 2 * np.pi * k / 72
            if ((k / 24 + t) % 1) > 0.56 or (np.sin(q) < 0) != delante:
                continue
            x, y = 19 * np.cos(q), 5.2 * np.sin(q)
            cuadro(L, x * 0.9 - y * 0.42, y0 + y * 0.9 + x * 0.42, 1.7 if delante else 1.2, 1 if delante else 3, K)

    orbita(False)
    estrella(L, 0, y0, 21 * late, 5.0, 7, mece, 4, K, 0.42)
    estrella(L, 0, y0, 12.5, 4.4, 5, 0.3 + 2 * np.pi / 5 * t, 4, K)
    disco(L, 0, y0, 8.6, 3, K)
    estrella(L, 0, y0, 18 * late, 3.3, 7, mece, 2, K, 0.42)
    estrella(L, 0, y0, 10, 2.8, 5, 0.3 + 2 * np.pi / 5 * t, 2, K)
    disco(L, 0, y0, 6.6, 1, K)
    estrella(L, 0, y0, 14 * late, 1.7, 7, mece, 0, K, 0.42)
    disco(L, -0.6, y0 + 0.6, 4.6, 0, K)
    L.limpia()
    L.contorno(K)
    orbita(True)


@estampa("EstCosmosQueda", modo="ciclo", n=24, amplia=4, nota="una estrella que se queda flotando y titila")
def _(L, i, t):
    late = 0.5 + 0.5 * np.sin(2 * np.pi * t)
    y0 = 11.5 + 1.0 * np.sin(2 * np.pi * t + 1)
    for x, y, r in ((-5, 3.2, 3.6), (5, 3.0, 3.8), (0, 4.2, 4.4)):  # la nubecita de la que sale
        bola(L, x + 0.5 * np.sin(2 * np.pi * t + x), y, r, 3.4, K, volumen=1.2)
    estrella(L, 0, y0, 9.5 + 2 * late, 3.4, 8, np.pi / 8, 4, K, 0.45)
    estrella(L, 0, y0, 8 + 2 * late, 2.2, 8, np.pi / 8, 2, K, 0.45)
    disco(L, 0, y0, 3.4, 1, K)
    disco(L, 0, y0, 2.0, 0, K)
    L.quita(L.Y < 1)
    L.contorno(K)
    q = 2 * np.pi * t
    cuadro(L, 9 * np.cos(q), y0 + 3 * np.sin(q), 1.6, 5 if np.sin(q) > 0 else 1, K)


@estampa("EstCosmosOnda", n=128, amplia=1, nota="los anillos que se abren por el piso, vistos desde arriba: bandas de colores con sus huecos")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 24.0)
    d = (fuera - r) / ancho
    roto = 0.5 + 0.5 * np.sin(a * 13 + 3 * np.sin(a * 3)) * np.sin(a * 7 + 1.3)
    si = (d > 0) & (d < 1) & (roto > suave(0.6, 1.1, t))
    for c, tono in ((0.0, 5), (0.1, 4), (0.2, 2), (0.34, -1), (0.4, 1), (0.5, 0), (0.58, 1), (0.66, -1), (0.72, 3), (0.86, 4)):
        if tono < 0:
            L.quita(si & (d >= c))
        else:
            L.pon(si & (d >= c), tono, K)
    L.contorno(K)
    titilan(L, t, 31, 18, lambda g: ((lambda q, p: (p * np.cos(q), L.n / 2 + p * np.sin(q)))(g.uniform(0, 2 * np.pi), fuera - ancho * g.uniform(0, 1))), 3.2)
    if i <= 1:
        estrella(L, 0, L.n / 2, (16, 12)[i], 4, 4, 0, 0, K)


@estampa("EstCosmosSello", modo="fija", n=128, amplia=4, nota="el círculo del piso: un mapa del cielo con órbitas, planetas y la espiral en medio")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono, e=K):
        L.pon((r >= r0) & (r <= r1), tono, e)
    cielo(L, r <= 58, 3, 6, 0.86, 90)
    aro(56, 58.5, 3); aro(53.5, 56, 1); aro(52, 53.5, 4)
    aro(44.6, 45.6, 3)
    for j in range(8):  # signos de las ruinas alrededor
        q = j / 8 * 2 * np.pi + np.pi / 8
        signo(L, 49 * np.cos(q), L.n / 2 + 49 * np.sin(q), j, 7, 2 if j % 2 else 1, K)
    for rr, tono in ((37, 3), (28, 4), (19.5, 3)):  # órbitas de rayitas
        L.pon((np.abs(r - rr) < 0.7) & (np.sin(a * rr * 0.5) > -0.3), tono, K)
    for rr, q, g, tono in ((37, 0.6, 3.6, 2), (37, 3.9, 2.6, 5), (28, 2.2, 3.0, 1), (28, 5.3, 2.2, 2), (19.5, 4.4, 2.4, 5), (19.5, 1.1, 1.8, 1)):
        cx, cy = rr * np.cos(q), rr * np.sin(q)
        dd = np.hypot(x - cx, y - cy)
        L.pon(dd < g + 1.2, 6, K)
        L.pon(dd < g, tono, K)
        L.pon((dd < g) & (x - cx - (y - cy) > g * 0.5), min(tono + 2, 5), K)
        if g > 3.2:
            L.pon((np.abs(np.hypot((x - cx) / 6.4, (y - cy - (x - cx) * 0.3) / 1.7) - 1) < 0.2) & ((dd > g) | (y - cy < (x - cx) * 0.3)), 0, K)
    for j in range(10):
        q = j / 10 * 2 * np.pi + 0.3
        rr = (41, 32.5, 23.5)[j % 3]
        T = Lienzo(L.n)
        lucero(T, rr * np.cos(q), L.n / 2 + rr * np.sin(q), 2.2)
        L.pon(T.tono >= 0, 0, K)
    e = 0.5 + 0.5 * np.cos(2 * (a - 0.38 * r))  # la espiral de en medio
    h = (1 - r / 15) * (0.35 + 0.65 * e)
    L.pon(r < 15, 6, N)
    for c, tono in ((0.08, 4), (0.2, 3), (0.34, 2), (0.5, 1), (0.66, 0)):
        L.pon((r < 15) & (h > c), tono, K)
    L.contorno(K)


@estampa("EstCosmosHuella", modo="fija", n=96, amplia=5, nota="una ventana al espacio abierta en el piso, vista desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    orilla = 33 + 8 * ruido(np.cos(a) * 3 + 5, np.sin(a) * 3 + 5, 1) + 5 * np.abs(np.sin(a * 4 + 1)) ** 4
    trama = (np.floor(L.X) + np.floor(L.Y)) % 2 == 0
    cielo(L, r < orilla - 2.5, 5, 6)
    L.pon((r < orilla) & (r >= orilla - 2.5) & trama, 4, K)
    L.pon((r < orilla - 2.5) & (r > orilla - 4.2), 2, K)
    L.pon((r < orilla - 4.2) & (r > orilla - 5.6), 3, K)
    L.pon((r < orilla - 5.6) & (r > orilla - 7), 4, K)
    e = 0.5 + 0.5 * np.cos(2 * (a - 0.3 * r) + 1)
    h = (1 - r / 13) * (0.3 + 0.7 * e)
    for c, tono in ((0.1, 4), (0.24, 3), (0.4, 2), (0.56, 1), (0.7, 0)):
        L.pon((r < 13) & (h > c), tono, K)


@estampa("EstCosmosBocanada", n=32, amplia=4, nota="bocanada de nebulosa: azul que se vuelve magenta, con un lucero")
def _(L, i, t):
    y0 = L.n * 0.46
    humo(L, t, 33, y0, [(1, K, 1.0, 5.0)])
    L.limpia()
    L.contorno(K)
    if t < 0.6:
        lucero(L, -2, y0 + 2, 4.5 * np.sin(np.pi * t / 0.6))


@estampa("EstCosmosEstela", n=32, amplia=4, nota="estrellita que se apaga: la cola de lo que vuela")
def _(L, i, t):
    y0, q, g = L.n / 2, 1 - t, 0.4 + 1.6 * t
    estrella(L, 0, y0, 14 * q, 4.4 * q, 8, g, 4 if t > 0.5 else 3, K, 0.45)
    estrella(L, 0, y0, 11 * q, 2.8 * q, 8, g, 2 if t > 0.4 else 1, K, 0.45)
    if q > 0.5:
        disco(L, 0, y0, 4.0 * q, 0, K)
    L.contorno(K, 5 if t > 0.5 else 6)


@estampa("EstCosmosGalaxia", modo="ciclo", n=96, amplia=1, nota="la galaxia en espiral, girando: el centro del cuadro es su centro")
def _(L, i, t):
    dx, dy = L.X, (L.Y - 48) / 0.66  # un poco echada hacia atrás
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx)
    giro = np.pi * t
    e = 0.5 + 0.5 * np.cos(2 * (a - 2.6 * np.log(r / 4 + 1) - giro))
    nudos = 0.82 + 0.18 * np.cos(6 * (a - giro) + r * 0.5)
    h = np.where(r < 45, (1 - r / 45) ** 0.8 * (0.16 + 0.84 * e ** 1.5) * nudos, -1)
    h = np.maximum(h, 1.15 - r / 9)
    nebulosa(L, h, (5, 4, 3, 2, 1, 0), (0.07, 0.16, 0.27, 0.4, 0.56, 0.8))
    L.limpia()
    L.contorno(K)
    g = np.random.RandomState(9)
    for j in range(26):  # sus estrellas giran con ella
        rr, q, fase = g.uniform(10, 44), g.uniform(0, 2 * np.pi), g.uniform()
        q2 = q + giro * 2 if j % 2 else q
        b = np.sin(((t * 2 + fase) % 1) * np.pi) ** 2
        rr = rr if j % 2 else g.uniform(38, 47)
        if b > 0.2:
            lucero(L, rr * np.cos(q2), 48 + rr * np.sin(q2) * 0.66, b * 3.0, 0 if j % 3 else 1)


@estampa("EstCosmosAgujero", modo="ciclo", n=96, amplia=1, nota="el agujero negro: el disco de luz de lado, el arco por arriba y la sombra en medio")
def _(L, i, t):
    dx, dy = L.X, L.Y - 48
    r, a = np.hypot(dx, dy), np.arctan2(dy, dx)
    R = 12.5
    rd, ad = np.hypot(dx, dy / 0.2), np.arctan2(dy / 0.2, dx)  # el disco, casi de canto

    def disco_de_luz(donde):
        f = (rd - R * 1.35) / (45 - R * 1.35)
        raya = 0.5 * np.sin(ad * 3 + rd * 0.35 - 2 * np.pi * t * 3) + 0.4 * np.sin(ad * 5 - rd * 0.2 - 2 * np.pi * t * 2)
        tono = np.clip(f * 5.0 + 0.7 + raya * 0.9 - 0.7 * (dx < 0), 0, 5)  # el lado que se acerca brilla más
        afila = np.abs(dy) < 9 * (1 - f) ** 0.5 + 0.8
        L.pon(donde & (f > 0) & (f < 1) & afila, tono, K)
    arco = np.where(dy > -1, R + 7.5, R + 3.6) + 0.8 * np.sin(a * 6 - 2 * np.pi * t * 2)  # la luz de atrás, doblada por encima
    f = (r - R) / (arco - R)
    L.pon((f > 0) & (f < 1), np.clip(f * 4.6 + 0.8 + 0.4 * np.sin(a * 9 + 2 * np.pi * t * 4), 0, 5), K)
    disco_de_luz(dy >= 0)
    L.pon(r < R, 6, N)
    L.pon((r >= R - 0.2) & (r < R + 1.2), 0, K)
    disco_de_luz(dy < 0)
    L.limpia()
    L.contorno(K)
    L.pon((r < R - 0.2) & ~((dy < 0) & (rd > R * 1.35) & (rd < 45)), 6, N)
    g = np.random.RandomState(3)
    for j in range(16):  # lo que cae hacia dentro, en espiral
        k = (t + g.uniform()) % 1
        q = g.uniform(0, 2 * np.pi) + k * 3
        d = 46 - 26 * k
        x, y = d * np.cos(q), 48 + d * np.sin(q) * 0.55
        if np.hypot(x, y - 48) > R + 9:
            lucero(L, x, y, 2.6 * (1 - k) + 0.4, 0 if j % 2 else 1)


@estampa("EstCosmosPlaneta", modo="ciclo", n=64, amplia=2, nota="el planeta de los anillos, con sus bandas y un destello que corre por el anillo")
def _(L, i, t):
    y0, R, ladeo = 33.0, 13.0, -0.32
    dx, dy = L.X, L.Y - y0
    u, v = dx * np.cos(ladeo) + dy * np.sin(ladeo), -dx * np.sin(ladeo) + dy * np.cos(ladeo)
    r = np.hypot(dx, dy)
    e = np.hypot(u / 29.5, v / 8.5)  # 1 = la orilla de afuera del anillo

    def anillo(donde):
        for c, tono in ((0.56, 4), (0.63, 2), (0.71, 1), (0.77, -1), (0.8, 0), (0.86, 3), (0.93, 5)):
            m = donde & (e >= c) & (e < 1)
            L.quita(m) if tono < 0 else L.pon(m, tono, K)
    anillo(v > 0)
    banda = np.sin(v * 0.62 + 0.9 * np.sin(u * 0.22 + 2 * np.pi * t)) + 0.35 * np.sin(v * 1.7 + 1)
    sombra = (dx * 0.5 - dy * 0.62) / R + (1 - np.sqrt(np.clip(1 - (r / R) ** 2, 0, 1))) * 0.9
    tono = 2.2 + banda * 0.9 + sombra * 1.9
    L.pon(r < R, np.clip(tono, 1, 5), K)
    L.pon((r < R) & (r > R - 5) & (dx * -0.6 + dy * 0.7 > R * 0.62), 0, K)
    anillo(v <= 0)
    L.pon((v <= 0) & (e > 0.56) & (e < 1) & (np.abs(u - 4) < 7) & (r < R + 3) & (v > -5), 5, N)  # la sombra del planeta sobre el anillo... por delante no cae
    anillo((v <= 0) & ~((np.abs(u - 4) < 0) & (r < R + 3)))
    L.limpia()
    L.contorno(K)
    q = 2 * np.pi * t  # el destello que da la vuelta
    x, y = 25 * np.cos(q), 7.2 * np.sin(q)
    if not (np.sin(q) > 0 and abs(x) < R):
        lucero(L, x * np.cos(ladeo) - y * np.sin(ladeo), y0 + x * np.sin(ladeo) + y * np.cos(ladeo), 3.4, 0)
    titilan(L, t, 6, 10, lambda g: ((lambda q, p: (p * np.cos(q), y0 + p * np.sin(q)))(g.uniform(0, 2 * np.pi), g.uniform(20, 30))), 2.4)
