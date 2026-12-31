# Estampas de los puños del coloso: granito azul en bloques, nieve que salta y una chispa de ámbar en el centro del golpe.
# Todo es peso: el choque seco, el barrido grueso de piedra, los picos que suben, el aro de nieve y el piso que se parte.
import numpy as np
from estampas_base import *

K, O = "Punos", "Oro"


def _loc(L, x, y, a):
    dx, dy = L.X - x, L.Y - y
    return dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)


def bloque(L, x, y, ancho, alto, a=0.0, nieve=1.0, sem=0, hondo=0.0):
    """Un bloque de granito tallado: centro (x, y), girado `a`. nieve 0..1: cuánta lleva encima. hondo: más oscuro (los de atrás)."""
    if min(ancho, alto) < 1.6:
        if max(ancho, alto) > 0.7:
            cuadro(L, x, y, max(1.2, min(ancho, alto)), 3 + hondo, K)
        return
    u, v = _loc(L, x, y, a)
    m = (np.abs(u) < ancho / 2) & (np.abs(v) < alto / 2)
    arriba = v if np.cos(a) > 0 else -v  # la cara que mira al cielo
    lado = u if np.cos(a) > 0 else -u
    g = max(1.0, min(ancho, alto) * 0.16)
    L.pon(m, 3 + hondo, K)
    L.pon(m & (lado < -ancho / 2 + g), 2 + hondo, K)  # canto claro, de donde viene la luz
    L.pon(m & (lado > ancho / 2 - g), 4 + hondo, K)
    L.pon(m & (arriba < -alto / 2 + g), 4 + hondo, K)
    L.pon(m & (ruido(u * 0.45 + sem, v * 0.45 + 3 * sem, 5) > 0.78) & (np.abs(u) < ancho / 2 - g) & (np.abs(v) < alto / 2 - g), 4 + hondo, K)  # el grano
    if min(ancho, alto) > 7:  # la junta: son dos piedras
        L.pon(m & (np.abs(arriba + alto * 0.08) < 0.55), 5, K)
    if nieve > 0:
        n = g * (0.8 + 0.9 * nieve)
        L.pon(m & (arriba > alto / 2 - n - 0.8 * (np.sin(u * 1.3 + sem) > 0.2)), 0, K)
        L.pon(m & (arriba > alto / 2 - n - 1.6) & (arriba <= alto / 2 - n - 0.8 * (np.sin(u * 1.3 + sem) > 0.2)) & (np.mod(u + sem, 4) < 1.5), 1, K)


def copo(L, x, y, r, tono=0.0):
    """Una bocanada de nieve, cuadrada de orillas."""
    if r < 1.0:
        cuadro(L, x, y, 1.3, tono + 1, K)
        return
    bola(L, x, y, r, tono + 0.6, K, volumen=1.5)


def grieta(L, a, b, ancho, sem, n=3, tono=1):
    """Una grieta encendida de ámbar: quebrada, con su orilla honda."""
    p = quebrado(a, b, n, np.hypot(b[0] - a[0], b[1] - a[1]) * 0.13, sem)
    w = [ancho * (1 - 0.8 * j / (len(p) - 1)) for j in range(len(p))]
    tira(L, p, [q + 1.0 for q in w], 5, K)
    tira(L, p, w, tono + 1, O)
    tira(L, p, [q * 0.45 for q in w], tono, O)


def cascajo(L, t, sem, n, lejos, x0, y0, cae=18, desde=0.06, tam=4.6, arco=(0, 2 * np.pi)):
    """Pedazos de granito que salen volando, giran y caen."""
    r = np.random.RandomState(sem)
    for j in range(n):
        a, v, nace, vive = r.uniform(*arco), lejos * r.uniform(0.55, 1.15), r.uniform(0, 0.1), r.uniform(0.55, 0.85)
        g, giro = tam * r.uniform(0.55, 1.1), r.uniform(-3, 3)
        k = (t - desde - nace) / vive
        if not 0 <= k < 1:
            continue
        s = 1 - (1 - k) ** 2
        q = g * (1 - 0.55 * k)
        bloque(L, x0 + np.cos(a) * v * s, y0 + np.sin(a) * v * s - cae * k * k, q, q * r.uniform(0.7, 1), giro * k + j, nieve=0.6 if j % 2 else 0, sem=j)


# ---------------------------------------------------------------- el golpe
@estampa("EstPunosEstalla", amplia=2, nota="el choque: chispa de ámbar en el centro, un aro de nieve que revienta y pedazos de granito que salen y caen; centrado")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(3)
    abre = 1 - (1 - np.clip(t / 0.3, 0, 1)) ** 2.4
    if 0.03 < t < 0.8:  # la nieve: un aro de bocanadas que se abre y se deshace
        f = suave(0.03, 0.8, t)
        for j in range(11):
            a = j / 11 * 2 * np.pi + g.uniform(-0.2, 0.2)
            d = (9 + 17 * abre) * g.uniform(0.85, 1.12)
            r = g.uniform(5.0, 7.6) * (1 - f ** 1.6) * (0.5 + 0.5 * abre)
            copo(L, np.cos(a) * d, y0 + np.sin(a) * d * 0.92 - 5 * f * f, r, 0.3 + 1.6 * f)
    if t < 0.4:  # el golpe seco: picos cortos y desiguales
        k = 1 - t / 0.4
        estrella(L, 0, y0, 8 + 15 * abre, 7.5 * k + 1.5, 8, 0.3, 1, K, desigual=0.45)
        estrella(L, 0, y0, 5 + 10 * abre, 5.5 * k + 1, 8, 0.3, 0, K, desigual=0.45)
    L.limpia()
    L.contorno(K)
    if t < 0.34:  # la chispa de ámbar
        k = 1 - t / 0.34
        cuadro(L, 0, y0, 4 + 9 * k, 2, O)
        cuadro(L, 0, y0, 2 + 6.5 * k, 1, O)
        cuadro(L, 0, y0, 1 + 3.6 * k, 0, O)
    cascajo(L, t, 12, 13, 30, 0, y0, cae=16, desde=0.0, tam=8.5)
    L.contorno(K)


@estampa("EstPunosTajo", amplia=2, nota="el gancho: un barrido grueso de bloques de granito con nieve por fuera y el filo de escarcha por dentro; barre de izquierda a derecha, visto por la espalda")
def _(L, i, t):
    def dientes(atras, t):
        return 0.35 + 0.65 * (np.mod(atras * 9.0, 1) < 0.62)
    L.X, L.Y = L.X / 0.72, 24 + (L.Y - 24) / 0.72  # más chico dentro de su cuadro: el eco de los golpes lo dibuja enorme y no debe tapar a quien pega
    r = medialuna(L, t, dientes, grueso=0.56, come=5)
    si, d, s, u = r["si"], r["d"], r["s"], r["u"]
    junta = (np.mod(u * 9.0, 1) > 0.62) & (d > 0.3)
    L.pon(si, 3, K)
    L.pon(si & (d > 0.42) & (d < 0.6), 2, K)
    L.pon(si & (d > 0.82), 0, K)  # la nieve, por fuera
    L.pon(si & (d > 0.72) & (d <= 0.82) & (np.mod(u * 40, 1) < 0.5), 1, K)
    L.pon(si & (d < 0.3), 4, K)
    L.pon(si & (d < 0.12), 1, K)  # el filo de escarcha
    L.pon(si & (d < 0.06), 0, K)
    L.pon(si & junta & (d < 0.82), 5, K)
    L.pon(si & (ruido(u * 30, d * 6, 2) > 0.8) & (d > 0.3) & (d < 0.72), 4, K)
    L.pon(si & (s > 0.9) & (d > 0.25) & (d < 0.6), 1, O)  # la cabeza, encendida
    L.limpia()
    L.contorno(K)
    x, y = r["punta"](min(1, t * 2.2), 1.2)
    cascajo(L, t, 5, 7, 22, x * 0.5, y, cae=14, desde=0.12, tam=4.6, arco=(0.2, 2.9))
    L.contorno(K)


BROTA = [(-17, 22, 9, -0.20), (16, 25, 10, 0.17), (-8, 35, 11, -0.08), (8, 40, 12, 0.07), (0, 50, 13, 0.0)]


@estampa("EstPunosBrota", amplia=2, nota="columnas de granito con su gorro de nieve que suben de golpe, se quedan y se desmoronan; abajo del cuadro es el piso")
def _(L, i, t):
    crece = 1 - (1 - np.clip((t + 0.05) / 0.18, 0, 1)) ** 3
    rompe = suave(0.62, 1.0, t)
    for j, (x, alto, ancho, a) in enumerate(BROTA):
        f = np.clip(crece * 1.3 - 0.06 * (4 - j), 0, 1)
        h = alto * f
        if h < 3:
            continue
        hondo = 1 if j < 2 else 0
        n = max(1, int(round(h / 12)))
        for q in range(n):  # cada columna, de bloques apilados que se angostan
            hh = h / n
            w = ancho * (1 - 0.16 * q)
            cy = hh * (q + 0.5)
            bloque(L, x + np.sin(a) * cy + (0.9 if q % 2 else -0.9), cy, w, hh + 0.6, a, nieve=1.0 if q == n - 1 else 0.0, sem=j * 5 + q, hondo=hondo)
    if t < 0.45:  # la nieve que salta al pie
        k = t / 0.45
        for j in range(7):
            x = -24 + 8 * j
            copo(L, x * (1 + 0.25 * k), 3 + 9 * np.sin(np.pi * k) * (1 if j % 2 else 0.6), 5.5 * (1 - k) + 1, 0.4 + 1.6 * k)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 16, 4, 30, 13, 34)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(K)
    cascajo(L, t, 21, 6, 26, 0, 10, cae=20, desde=0.02, tam=4.4, arco=(0.4, 2.7))
    L.quita(L.Y < 1)
    L.contorno(K)


@estampa("EstPunosAura", modo="ciclo", n=48, amplia=2, nota="el piso se raja y las piedras se levantan flotando alrededor del cuerpo; hueco en medio; abajo es el piso")
def _(L, i, t):
    g = np.random.RandomState(8)
    for lado in (-1, 1):  # el piso rajado, con el ámbar asomando
        grieta(L, (lado * 3, 1.5), (lado * 22, 3.5), 1.3, 3 + lado, n=3)
    L.pon((L.Y < 2.6) & (np.abs(L.X) < 22) & (np.mod(L.X + 40, 7) > 1.2), 4, K)
    L.pon((L.Y < 1.4) & (np.abs(L.X) < 22), 5, K)
    for j in range(9):  # piedras que suben, grandes abajo y chicas arriba
        k = (t + j / 9 + g.uniform(-0.04, 0.04)) % 1
        lado = 1 if j % 2 else -1
        x = lado * g.uniform(9, 19)
        tam = g.uniform(6.5, 10) * (1 - 0.55 * k) * min(1, k * 6)
        bloque(L, x + lado * 2 * k, 4 + 38 * k ** 0.85, tam, tam * g.uniform(0.8, 1), 0.12 * lado, nieve=0.8 if j % 3 else 0, sem=j)
    L.contorno(K)
    for j in range(8):  # nieve fina
        k = (t * 2 + g.uniform()) % 1
        cuadro(L, g.uniform(-21, 21), 2 + 42 * k, 1.6 * (1 - k) + 0.6, 0 if k < 0.6 else 1, K)


@estampa("EstPunosOnda", n=128, amplia=1, nota="el aro de nieve y piedra que corre por el piso: bocanadas por fuera, bloques por dentro; visto desde arriba")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 17.0)
    g = np.random.RandomState(4)
    apaga = suave(0.5, 1.0, t)
    n = 22
    for j in range(n):  # los bloques que levanta, por dentro
        q = j / n * 2 * np.pi + g.uniform(-0.08, 0.08)
        d = fuera - ancho * 0.7
        tam = ancho * g.uniform(0.42, 0.62) * (1 - apaga)
        if tam > 1.2 and d > 4:
            bloque(L, np.cos(q) * d, L.n / 2 + np.sin(q) * d, tam, tam * 0.8, q + np.pi / 2, nieve=0, sem=j, hondo=j % 2)
    for j in range(n + 6):  # la nieve, por fuera
        q = (j + 0.5) / (n + 6) * 2 * np.pi + g.uniform(-0.06, 0.06)
        rr = ancho * g.uniform(0.3, 0.42) * (1 - apaga ** 1.5) + 0.6
        if g.uniform() > apaga * 0.9:
            copo(L, np.cos(q) * fuera, L.n / 2 + np.sin(q) * fuera, rr, 0.2 + 2.2 * apaga)
    L.limpia()
    L.contorno(K)


@estampa("EstPunosQueda", modo="ciclo", n=24, amplia=4, nota="un bloque de granito que flota y late con el corazón de ámbar; abajo es el piso")
def _(L, i, t):
    y = 12.5 + 1.4 * np.sin(2 * np.pi * t)
    late = 0.5 + 0.5 * np.sin(4 * np.pi * t)
    bloque(L, 0, y, 13, 12, 0.08 * np.sin(2 * np.pi * t), nieve=1, sem=2)
    cuadro(L, 0, y - 0.5, 5.4, 5, K)
    cuadro(L, 0, y - 0.5, 3.6, 2 - late, O)
    cuadro(L, 0, y - 0.5, 1.4, 0, O)
    L.contorno(K)
    L.pon((L.Y < 2.2) & (np.abs(L.X) < 5 - 1.2 * np.sin(2 * np.pi * t)), 4, K)
    for j, x in enumerate((-8.5, 8.5, -5)):
        cuadro(L, x, 4 + ((t * 2 + j * 0.37) % 1) * 9, 1.6, 2, K)


@estampa("EstPunosSello", modo="fija", n=128, amplia=4, nota="el sello del coloso: el corazón cuadrado en su marco, un aro de signos y dos anillos de bloques; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    x, y = L.X, L.Y - y0
    r, a = np.hypot(x, y), np.arctan2(y, x)
    for r0, r1, n, giro in ((45, 53.5, 18, 0.0), (30, 37, 11, 0.2)):  # anillos de bloques con su junta
        m = (r >= r0) & (r <= r1)
        f = np.mod((a + giro) / (2 * np.pi) * n, 1)
        L.pon(m, 3, K)
        L.pon(m & (r > r1 - 1.6), 2, K)
        L.pon(m & (r < r0 + 1.6), 4, K)
        L.pon(m & ((f < 0.09) | (f > 0.91)), 6, K)
        L.pon(m & (np.floor(np.mod((a + giro) / (2 * np.pi) * n, n)) % 3 == 0) & (f > 0.09) & (f < 0.91) & (r > r0 + 1.6) & (r < r1 - 1.6), 4, K)
        L.pon(m & (ruido(x * 0.3, y * 0.3, 6) > 0.8) & (f > 0.12) & (f < 0.88), 4, K)
    for j in range(18):  # nieve en el canto de afuera, un bloque sí y dos no
        if j % 3 == 0:
            q = (j + 0.5) / 18 * 2 * np.pi
            copo(L, np.cos(q) * 55, y0 + np.sin(q) * 55, 3.4, 0)
    for j in range(7):  # los signos, entre los dos anillos
        q = (j + 0.5) / 7 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 41, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.0 + 3.5).astype(int), np.floor(u / 1.0 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(j * 3 + 2) % 8][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 2, O)
    for j in range(7):  # grietas de ámbar, desiguales, del corazón al anillo
        q = j / 7 * 2 * np.pi + (0.3, -0.2, 0.15, 0.4, -0.3, 0.1, -0.15)[j]
        l = (28, 20, 26, 17, 29, 22, 25)[j]
        grieta(L, (np.cos(q) * 13, y0 + np.sin(q) * 13), (np.cos(q) * l, y0 + np.sin(q) * l), 1.3, 30 + j, n=2, tono=1)
    m = (np.abs(x) < 12.5) & (np.abs(y) < 12.5)  # el marco y el corazón: cuadrados, de canto recto
    L.pon(m, 4, K)
    L.pon(m & (np.maximum(np.abs(x), np.abs(y)) > 10), 2, K)
    L.pon(m & (np.maximum(np.abs(x), np.abs(y)) < 7.4), 3, O)
    L.pon(m & (np.maximum(np.abs(x), np.abs(y)) < 5.6), 2, O)
    L.pon(m & (np.maximum(np.abs(x), np.abs(y)) < 3.4), 1, O)
    L.pon(m & (np.maximum(np.abs(x), np.abs(y)) < 5.6) & (x - y < -4), 1, O)
    L.pon(m & (np.maximum(np.abs(x), np.abs(y)) < 1.6), 0, O)
    L.contorno(K)


@estampa("EstPunosHuella", modo="fija", n=96, amplia=5, nota="el piso hundido: losas de granito rotas y grietas de ámbar que salen desiguales del centro, con nieve en las orillas; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(17)
    for j in range(20):  # las losas levantadas
        q, d = g.uniform(0, 2 * np.pi), g.uniform(9, 36)
        tam = g.uniform(6, 11) * (1 - d / 70)
        bloque(L, np.cos(q) * d, y0 + np.sin(q) * d, tam, tam * g.uniform(0.6, 0.95), g.uniform(-0.6, 0.6), nieve=0.5 if j % 3 == 0 else 0, sem=j, hondo=1)
    L.contorno(K, 5)
    ramas = ((0.25, 40), (1.05, 27), (1.9, 36), (2.6, 22), (3.5, 41), (4.3, 29), (5.0, 37), (5.75, 24))
    for j, (q, l) in enumerate(ramas):  # ocho ramas desiguales
        grieta(L, (np.cos(q) * 3, y0 + np.sin(q) * 3), (np.cos(q) * l, y0 + np.sin(q) * l), 1.1, 40 + j, n=4, tono=1)
        if j % 2 == 0:  # y su rama chica
            qq, p = q + 0.5, l * 0.55
            grieta(L, (np.cos(q) * p, y0 + np.sin(q) * p), (np.cos(q) * p + np.cos(qq) * l * 0.3, y0 + np.sin(q) * p + np.sin(qq) * l * 0.3), 0.7, 60 + j, n=2, tono=2)
    L.pon(np.maximum(np.abs(L.X), np.abs(L.Y - y0)) < 4.2, 5, K)
    L.pon(np.maximum(np.abs(L.X), np.abs(L.Y - y0)) < 3.0, 1, O)
    for j in range(16):
        q, d = g.uniform(0, 2 * np.pi), g.uniform(30, 44)
        cuadro(L, np.cos(q) * d, y0 + np.sin(q) * d, g.choice((1.6, 2.6, 3.4)), g.choice((0, 0, 1)), K)
    L.limpia(2)


@estampa("EstPunosBocanada", n=32, amplia=4, nota="una bola de nieve que revienta y se deshace en copos; suelta, centrada")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(14)
    if i <= 1:
        copo(L, 0, y0, (6.5, 9)[i], 0)
        L.contorno(K, 4)
        return
    for j in range(7):
        a = j / 7 * 2 * np.pi + g.uniform(-0.3, 0.3)
        d = g.uniform(5, 11.5) * (1 - (1 - t) ** 2)
        r = g.uniform(3.2, 5.2) * (1 - suave(0.3, 1.0, t)) + 0.5 * (t < 0.95)
        copo(L, np.cos(a) * d, y0 + np.sin(a) * d - 3 * t * t, r, 0.2 + 2.4 * t)
    L.contorno(K, 4)


@estampa("EstPunosEstela", n=32, amplia=4, nota="polvo de nieve y un pedazo de piedra que se queda atrás; suelta, centrada")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(24)
    for j in range(4):
        a = g.uniform(0, 2 * np.pi)
        d = g.uniform(2, 8) * t
        copo(L, np.cos(a) * d, y0 + np.sin(a) * d, g.uniform(3.6, 6) * (1 - t) ** 0.8, 0.4 + 2.4 * t)
    if t < 0.7:
        q = 5.5 * (1 - t / 0.7)
        bloque(L, 4 * t, y0 - 9 * t * t, q, q * 0.8, t * 4, nieve=0, sem=1)
    L.contorno(K, 4)


# Los borbotones del alud, por filas de atrás hacia adelante: x, y, radio. Cada uno gira en su lugar: la nieve hierve.
ALUD = (
    ((-24, 12, 6.5), (-16, 21, 9), (-6, 29, 11.5), (5, 25, 10.5), (14.5, 17, 9), (22, 9.5, 7)),
    ((-19.5, 10, 8.5), (-9, 16.5, 10), (3, 14.5, 10.5), (13, 9, 8.5)),
    ((-27, 3.6, 4.2), (-15, 4.4, 7), (-4, 5.6, 8), (7.5, 4.6, 7.5), (18, 3.8, 6), (26.5, 2.8, 4)),
)


@estampa("EstPunosOla", amplia=2, nota="el alud visto de lado, yendo a la derecha: una nube de nieve que hierve, de base ancha, con cada borbotón claro arriba y azul abajo, y cubitos de hielo que le saltan por encima; al final se tiende y se deshace en polvo; abajo del cuadro es el piso")
def _(L, i, t):
    g = np.random.RandomState(41)
    crece = 1 - (1 - np.clip((t + 0.06) / 0.22, 0, 1)) ** 2
    rompe = suave(0.72, 1.0, t)
    k = crece * (1 - 0.72 * rompe)  # qué tan alto va
    w = 0.8 + 0.2 * crece + 0.04 * rompe  # al romper se tiende
    n = 0
    for fila, borbotones in enumerate(ALUD):
        va = []
        for x, y, r in borbotones:
            n += 1
            q = t * 11 + n * 2.1
            va.append(((x + 1.7 * np.cos(q)) * w, max(0.5, (y + 1.5 * np.sin(q)) * k), r * (0.5 + 0.5 * k)))
        for x, y, r in va:  # lo que queda debajo de cada fila, en sombra: que no se vean huecos
            L.pon((np.abs(L.X - x) < r * 0.96) & (L.Y >= 0) & (L.Y < y), 3, K)
        for x, y, r in sorted(va, key=lambda b: -b[1]):
            bola(L, x, y, r, (1.35, 1.55, 1.3)[fila], K, luz=(-0.4, 0.82), volumen=(2.2, 2.5, 2.4)[fila])
    L.quita(L.Y < 0.5)
    L.limpia()
    for j in range(5):  # los cubitos de hielo que lleva por delante, saltando
        f = (t * 1.25 + j * 0.37) % 1
        if k > 0.35 and f < 0.9:
            x, y = (-15 + 6.6 * j + 10 * f) * w, ((30, 37, 33, 27, 18)[j] + 42 * f - 48 * f * f) * k + 1
            lado = (6, 4.6, 6.4, 5, 5.6)[j] * (1 - 0.5 * rompe)
            u, v = _loc(L, x, y, j + t * 6)
            L.pon(np.maximum(np.abs(u), np.abs(v)) < lado / 2 + 0.6, 6, K)
            bloque(L, x, y, lado, lado, j + t * 6, nieve=0.4, sem=j, hondo=-0.5)
    for j in range(10):  # y el polvo
        q = (t * 1.6 + g.uniform()) % 1
        if q < 0.35 + 0.65 * rompe and k > 0.2:
            cuadro(L, (16 + 12 * q + 4 * g.uniform()) * w, max(1.5, (5 + 20 * g.uniform()) * k * (1 - 0.6 * q)), 2.2 if q < 0.4 else 1.4, 0 if q < 0.5 else 1, K)
    L.contorno(K)


# ---------------------------------------------------------------- el golpe de frente
def puno(L, x, y, k, luz=0.0):
    """El puño de piedra visto de frente, viniendo hacia ti: cuatro dedos, el pulgar cruzado y el corazón de ámbar. k = su medio ancho."""
    dx, dy = (L.X - x) / k, (L.Y - y) / k
    m = (np.abs(dx) < 1) & (dy > -0.95) & (dy < 0.9)
    L.pon(m, 3, K)
    L.pon(m & (dy > 0.05), 2, K)  # los nudillos, a la luz
    L.pon(m & (dy > 0.62), 1, K)
    L.pon(m & (dy > 0.78) & (np.mod(dx * 2 + 2, 1) > 0.2), 0, K)  # nieve
    L.pon(m & (dy < -0.5), 4, K)
    for q in (-0.5, 0, 0.5):  # entre los dedos
        L.pon(m & (np.abs(dx - q) < 0.045 + 0.3 / k) & (dy > -0.35), 5, K)
    L.pon(m & (np.abs(dy + 0.38) < 0.04 + 0.3 / k), 5, K)
    pul = (dx > -1.02) & (dx < 0.35) & (dy > -0.95) & (dy < -0.42)  # el pulgar, cruzado abajo
    L.pon(pul, 3, K)
    L.pon(pul & (dy > -0.58), 2, K)
    L.pon(pul & (dx > 0.2), 4, K)
    c = np.maximum(np.abs(dx), np.abs(dy - 0.3))
    if luz > 0:
        L.pon(m & (c < 0.3), 5, K)
        L.pon(m & (c < 0.22), 2 - luz, O)
        L.pon(m & (c < 0.1), 0, O)


@estampa("EstPunosChoque", n=96, amplia=1, nota="el golpe de frente: el puño de piedra llega creciendo, pega con su aro de nieve y su chispa, y se parte en bloques; centrado")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(31)
    llega = 1 - (1 - np.clip(t / 0.2, 0, 1)) ** 2
    if 0.14 < t < 0.85:  # el aro de nieve del choque
        f = suave(0.14, 0.85, t)
        for j in range(14):
            a = j / 14 * 2 * np.pi + g.uniform(-0.15, 0.15)
            d = 24 + 19 * (1 - (1 - f) ** 2)
            copo(L, np.cos(a) * d, y0 + np.sin(a) * d * 0.94, g.uniform(5, 8) * (1 - f ** 1.5), 0.3 + 1.8 * f)
    if 0.12 < t < 0.42:
        k = 1 - (t - 0.12) / 0.3
        estrella(L, 0, y0, 30 + 14 * (1 - k), 5 * k + 1, 9, 0.2, 1, K, desigual=0.35)
    k = 6 + 20 * llega
    puno(L, 0, y0 - 1, k, luz=1 - suave(0.3, 0.6, t))
    rompe = suave(0.56, 1.0, t)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, y0, 6, 44, 20, 22)
    L.limpia()
    L.contorno(K)
