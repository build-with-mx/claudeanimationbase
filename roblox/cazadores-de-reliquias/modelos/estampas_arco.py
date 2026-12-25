# Estampas del Arco de Ra: marfil, oro, ámbar y turquesa. Flechas de luz con plumas, el aro del arco, alas de oro,
# el disco solar con su ojo de halcón y el halcón de oro que abre las alas.
import numpy as np
from estampas_base import *

A = "Arco"


def pluma(L, x, y, ang, largo, ancho, base=4, medio=3, punta=2):
    """Una pluma picuda que sale de (x, y) hacia `ang`: franjas (base, medio, punta), cañón claro, muescas en una orilla y filo hondo."""
    if largo < 2:
        return
    c, s = np.cos(ang), np.sin(ang)
    u, v = ((L.X - x) * c + (L.Y - y) * s) / largo, -(L.X - x) * s + (L.Y - y) * c
    if c < 0:
        v = -v
    w = ancho * np.clip(u / 0.26, 0.2, 1) ** 0.7 * np.clip(1 - (np.clip(u - 0.26, 0, None) / 0.74) ** 1.9, 0, 1) ** 0.85
    if largo > 9:  # las muescas
        for q in (0.44, 0.66):
            w = np.where(v < 0, np.minimum(w, ancho * (0.42 + 5.0 * np.abs(u - q))), w)
    m = (u >= 0) & (u <= 1) & (np.abs(v) < w)
    L.pon(m, punta, A)
    L.pon(m & (u < 0.7), medio, A)
    L.pon(m & (u < 0.38), base, A)
    L.pon(m & (v < -0.3 * ancho) & (u >= 0.38), min(medio + 1, 3) if medio < 4 else 5, A)
    L.pon(m & (v < -0.3 * ancho) & (u < 0.38), 5 if base >= 4 else 3, A)
    L.pon(m & (np.abs(v) < 0.55) & (u > 0.05) & (u < 0.85), 1, A)


def hojas(L, x, y, r, n, giro, largo, sem=3, tonos=(3, 2, 1), solo_arriba=False):
    """Rayos de hoja desiguales alrededor de (x, y): anchos en medio y de punta fina."""
    g = np.random.RandomState(sem)
    for j in range(n):
        a = giro + (j / n * (np.pi if solo_arriba else 2 * np.pi)) + (np.pi / n * 0.5 if solo_arriba else 0)
        l = largo * (g.uniform(0.62, 0.8) if j % 2 else g.uniform(0.92, 1.08))
        ancho = max(1.2, 0.2 * l + r * 0.1)
        pico(L, x, y, a, r * 0.7, r + l, ancho, tonos[0], A)
        pico(L, x, y, a, r * 0.7, r + l * 0.82, ancho * 0.6, tonos[1], A)
        pico(L, x, y, a, r * 0.7, r + l * 0.6, ancho * 0.22, tonos[2], A)


def sol(L, x, y, r, giro, rayos=12, largo=0.55):
    """El disco del sol: rayos largos y cortos alternados, aro de ámbar y cara de oro."""
    estrella(L, x, y, r * (1 + largo), r * 0.3, rayos, giro, 3, A, 0.38)
    estrella(L, x, y, r * (1 + largo * 0.8), r * 0.17, rayos, giro, 1, A, 0.38)
    disco(L, x, y, r, 3, A)
    disco(L, x, y, r * 0.86, 2, A)
    disco(L, x - r * 0.12, y + r * 0.12, r * 0.6, 1, A)


def flecha(L, x0, y0, k=1.0, luz=0.0):
    """Una flecha gorda con la punta hacia abajo: punta en (x0, y0)."""
    X, Y = (L.X - x0) / k, (L.Y - y0) / k
    punta = (Y > 0) & (Y < 15) & (np.abs(X) < 7.5 * (Y / 15) ** 0.8)
    L.pon(punta, 2, A)
    L.pon(punta & (X < -0.5), 1, A)
    L.pon(punta & (np.abs(X) < 1.0), 0, A)
    L.pon(punta & (np.abs(X) > 7.5 * (Y / 15) ** 0.8 - 1.2 / k) & (Y > 3), 4, A)
    asta = (Y >= 15) & (Y < 50) & (np.abs(X) < 2.6)
    L.pon(asta, 3, A)
    L.pon(asta & (np.abs(X) < 1.7), 2, A)
    L.pon(asta & (np.abs(X) < 0.7), 0, A)
    for lado in (-1, 1):
        for j in range(3):
            pluma(L, x0 + lado * 1.5 * k, y0 + (36 + j * 5.5) * k, np.radians(90 - lado * (46 - j * 6)), (13 - j) * k, 3.4 * k, 4, 4, 1)
    if luz > 0:  # hilos de luz que se le quedan atrás
        for j in range(4):
            xx = x0 + (-9, -5, 5, 9)[j] * k
            y1 = y0 + (20 + ((luz * 16 + j * 7) % 16)) * k
            L.pon((np.abs(L.X - xx) < 0.6) & (L.Y > y1) & (L.Y < y1 + 7 * k) & (L.tono < 0), 1 if j % 2 else 4, A)


# ---------------------------------------------------------------- lo que vuela
@estampa("EstArcoFlecha", modo="ciclo", amplia=2, nota="la flecha de luz, punta hacia ABAJO del cuadro (el juego la gira hacia donde vuela): oro, plumas turquesa e hilos de luz")
def _(L, i, t):
    flecha(L, 0, 3, 1.0, t + 0.01)
    L.contorno(A, 6)


@estampa("EstArcoHalcon", modo="ciclo", amplia=2, nota="el halcón de oro en picada visto desde atrás, cabeza hacia ABAJO del cuadro: flecha viva, alas medio cerradas con su codo, cola angosta")
def _(L, i, t):
    w = np.sin(2 * np.pi * t)
    for lado in (-1, 1):
        hx, hy = lado * 4.5, 20  # hombro
        mx, my = lado * (17.5 + 0.8 * w), 30  # muñeca
        # las plumas largas de la mano: casi rectas hacia atrás, acaban en punta
        for j, (px, py, an) in enumerate(((13.5, 60, 2.6), (10.5, 55, 2.6), (8, 50, 2.4), (6, 45, 2.2))):
            tira(L, [(mx - lado * j * 2.6, my - 1), (lado * (px + 0.6 * w), py)], [an + 0.9, 0], 6, A)
            tira(L, [(mx - lado * j * 2.6, my - 1), (lado * (px + 0.6 * w), py - 1.5)], [an, 0], 4 if j % 2 == 0 else 5, A)
        # el brazo: del hombro hacia atrás y afuera
        tira(L, [(hx, hy), (mx, my), (mx - lado * 1, my + 7)], [5.6, 4.6, 0], 6, A)
        tira(L, [(hx, hy), (mx, my), (mx - lado * 1, my + 5)], [4.6, 3.6, 0], 3, A)
        tira(L, [(hx, hy - 1), (mx - lado * 1, my - 1.5)], [2.4, 1.6], 2, A)
        tira(L, [(hx + lado * 2, hy - 2), (mx - lado * 3, my - 3)], [0.9, 0.7], 1, A)
    # la cola, corta y angosta
    for j in (-1, 0, 1):
        tira(L, [(j * 1.6, 36), (j * 3.4, 53 - abs(j) * 3)], [2.6, 0.6], 6, A)
        tira(L, [(j * 1.6, 36), (j * 3.4, 52 - abs(j) * 3)], [1.7, 0.3], 4 if j else 3, A)
    # cuerpo: tres veces más largo que ancho
    cuerpo = np.hypot(L.X / 6.2, (L.Y - 24) / 17) < 1
    L.pon(np.hypot(L.X / 7.2, (L.Y - 24) / 18) < 1, 6, A)
    L.pon(cuerpo, 3, A)
    L.pon(cuerpo & (L.X < 1.5), 2, A)
    L.pon(cuerpo & (L.X < -2.5) & (L.Y < 30), 1, A)
    L.pon(cuerpo & (np.mod(L.Y, 5) < 1.1) & (L.Y > 25), 4, A)
    cab = np.hypot(L.X / 5.2, (L.Y - 10) / 6) < 1
    L.pon(cab, 2, A)
    L.pon(cab & (L.X < 0) & (L.Y > 9), 1, A)
    pico_ = (L.Y > 1) & (L.Y < 6.5) & (np.abs(L.X) < 2.6 * (L.Y - 1) / 5.5)
    L.pon(pico_, 3, A)
    L.pon(pico_ & (L.Y < 3.2), 6, A)
    for lado in (-1, 1):
        L.pon((np.abs(L.X - lado * 2.9) < 1.1) & (np.abs(L.Y - 8.6) < 1.1), 6, A)
        L.pon((np.abs(L.X - lado * 3.1) < 0.9) & (L.Y > 10) & (L.Y < 13.4), 5, A)
    L.contorno(A, 6)


@estampa("EstArcoTaladro", modo="ciclo", amplia=2, nota="la flecha perforante, punta hacia ABAJO: una punta enorme de luz con espiras turquesa que corren")
def _(L, i, t):
    Y = L.Y - 2
    q = np.clip(Y / 58, 0, 1)
    ancho = 13 * q ** 0.7 * (1 - 0.55 * suave(0.45, 1, q))
    m = (Y > 0) & (Y < 58) & (np.abs(L.X) < ancho)
    v = L.X / np.maximum(ancho, 1e-3)
    L.pon(m, 3, A)
    L.pon(m & (np.abs(v) < 0.6), 2, A)
    L.pon(m & (np.abs(v) < 0.2), 1, A)
    L.pon(m & (np.abs(v) < 0.07), 0, A)
    espira = np.mod(Y * 0.11 + v * 0.5 - t * 2, 1) < 0.42
    L.pon(m & espira & (np.abs(v) > 0.12), 4, A)
    L.pon(m & espira & (np.abs(v) > 0.75), 5, A)
    for lado in (-1, 1):
        for j in range(3):
            y = 40 + ((t * 32 + j * 11) % 20)
            L.pon((np.abs(L.X - lado * (15 + j * 2.5)) < 0.7) & (L.Y > y) & (L.Y < y + 8), 1 if j % 2 else 4, A)
    L.contorno(A, 6)


# ---------------------------------------------------------------- el aro del arco y el reventón
@estampa("EstArcoAro", amplia=2, nota="el aro de luz al soltar la cuerda: anillo de oro con orilla turquesa y rayitas, se abre y se adelgaza; centrado")
def _(L, i, t):
    cy = L.n / 2
    r, a = np.hypot(L.X, L.Y - cy), np.arctan2(L.Y - cy, L.X)
    R = 8 + 20 * (1 - (1 - t) ** 2.2)
    w = 5.5 * (1 - t) ** 0.8 + 0.6
    roto = (np.sin(a * 9 + 1) * np.sin(a * 4) + 1) / 2 > suave(0.6, 1.05, t)
    m = (np.abs(r - R) < w) & roto
    L.pon(m, 4, A)
    L.pon(m & (np.abs(r - R) < w * 0.62), 3, A)
    L.pon(m & (np.abs(r - R) < w * 0.4), 2, A)
    L.pon(m & (np.abs(r - R) < w * 0.14), 1 if t > 0.2 else 0, A)
    if t < 0.6:
        rayas = (np.mod(a / (2 * np.pi) * 16 + 0.5, 1) < 0.22) & (r > R + w + 1.5) & (r < R + w + 5 * (1 - t))
        L.pon(rayas, 1, A)
    if i == 0:
        estrella(L, 0, cy, 12, 2.4, 8, 0.2, 0, A, 0.4)
    L.limpia()
    L.contorno(A, 6)


@estampa("EstArcoEstalla", amplia=2, nota="el sol tallado que revienta: 13 rayos de hoja desiguales que crecen y plumas picudas que salen; centrado")
def _(L, i, t):
    cy = L.n / 2
    if i < 2:
        fogonazo(L, i, 0, cy, A, 1.0, 13)
        return
    vive = ruido(L.X * 0.16, L.Y * 0.16 - t * 5, 4) > suave(0.5, 1.02, t) * 1.05 - 0.03
    k = 10.5 * (0.7 + 0.3 * suave(0.05, 0.3, t)) * (1 - 0.45 * suave(0.5, 1, t))
    hojas(L, 0, cy, k, 13, 0.26 + t * 0.5, (9 + 10 * suave(0.05, 0.4, t)) * (1 - 0.3 * suave(0.6, 1, t)), 5)
    disco(L, 0, cy, k + 1.2, 6, A)
    disco(L, 0, cy, k, 3, A)
    disco(L, 0, cy, k * 0.84, 2, A)
    disco(L, -k * 0.14, cy + k * 0.14, k * 0.56, 1, A)
    disco(L, -k * 0.2, cy + k * 0.2, k * 0.26 * (1 - t), 0, A)
    r = np.hypot(L.X, L.Y - cy)
    L.pon((np.abs(r - k * 0.7) < 0.6) & (L.X > -k * 0.2), 3, A)  # la talla
    L.tono[~vive] = -1
    g = np.random.RandomState(6)
    for j in range(6):
        q = j / 6 * 2 * np.pi + 0.5 + g.uniform(-0.2, 0.2)
        kk = (t - 0.12 - g.uniform(0, 0.1)) / 0.75
        if 0 <= kk < 1:
            lejos = 14 + 13 * (1 - (1 - kk) ** 2)
            pluma(L, np.cos(q) * lejos, cy + np.sin(q) * lejos - 4 * kk * kk, q + 0.5 * kk, 11 * (1 - 0.4 * suave(0.6, 1, kk)), 2.6, 4, 3, 2)
    brasas(L, t, 4, 10, 28, A, 0, cy, cae=6, desde=0.1)
    L.limpia()
    L.contorno(A, 6)


# ---------------------------------------------------------------- lo que brota, envuelve y se queda
@estampa("EstArcoBrota", amplia=2, nota="una flecha de luz clavada en el piso, ladeada, con su destello y plumas; se apaga y se quiebra; abajo del cuadro es el piso")
def _(L, i, t):
    baja = np.clip((t + 0.02) / 0.1, 0, 1)
    X2 = L.X * np.cos(0.22) - (L.Y - 2) * np.sin(0.22)
    Y2 = L.X * np.sin(0.22) + (L.Y - 2) * np.cos(0.22)
    Lr = Lienzo(L.n)
    Lr.X, Lr.Y = X2, Y2 + 0.0
    flecha(Lr, 0, -5 + 30 * (1 - baja), 1.0, 0)
    si = Lr.tono >= 0
    for e in Lr.nombres:
        L._id(e)
    L.tono[si] = Lr.tono[si]
    L.cual[si] = np.array([L._id(n) for n in Lr.nombres])[Lr.cual[si]]
    L.quita(L.Y < 1)
    if 1 <= i <= 5:
        estrella(L, 0, 3, (14, 18, 14, 10, 6)[i - 1], 3, 8, 0.2, 1, A, 0.5)
        estrella(L, 0, 3, (10, 13, 10, 6, 3)[i - 1], 1.8, 8, 0.2, 0, A, 0.5)
        L.quita(L.Y < 1)
    if t > 0.62:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, float(suave(0.62, 1.0, t)), 0, 26, 7, n=22, lejos=14, cae=16)
    brasas(L, t, 3, 7, 18, A, 0, 6, cae=8, desde=0.08)
    L.limpia(2)
    L.contorno(A, 6)


@estampa("EstArcoAura", modo="ciclo", n=48, amplia=2, nota="plumas de oro y turquesa que suben en abanico detrás del cuerpo")
def _(L, i, t):
    w = np.sin(2 * np.pi * t)
    for j, (x, ang, largo) in enumerate(((-15, 122, 22), (15, 58, 22), (-9, 108, 31), (9, 72, 31), (0, 90, 38), (-19, 140, 15), (19, 40, 15))):
        pluma(L, x * 0.5, 3, np.radians(ang + 3 * w * (1 if j % 2 else -1)), largo + 2 * np.sin(2 * np.pi * t + j), 4.6, 4, 3, 2)
    g = np.random.RandomState(4)
    for j in range(7):
        k = (t + g.uniform()) % 1
        cuadro(L, g.uniform(-19, 19) + 2 * np.sin(k * 9 + j), 10 + 36 * k, 1.8, 1 if j % 2 else 4, A)
    L.contorno(A, 6)


@estampa("EstArcoAlas", modo="ciclo", amplia=2, nota="alas de oro abiertas vistas por la espalda, plumas en franjas oro y turquesa; huecas en medio: ahí va el jugador")
def _(L, i, t):
    cy = L.n / 2
    w = np.sin(2 * np.pi * t)
    for lado in (-1, 1):
        for j in range(7):
            ang = np.radians(58 - j * 15 + 6 * w * (1 - j / 8))
            if lado < 0:
                ang = np.pi - ang
            pluma(L, lado * 6.5, cy + 5 - j * 1.2, ang, (26, 27, 25, 21, 17, 13, 10)[j], 4.4, 4 if j % 2 else 5, 3, 2)
        hombro = np.hypot((L.X - lado * 8.5) / 4.5, (L.Y - cy - 3) / 7) < 1
        L.pon(hombro, 2, A)
        L.pon(hombro & (L.Y > cy + 4), 1, A)
    L.quita(np.hypot(L.X / 5.2, (L.Y - cy + 3) / 13) < 1)  # el hueco: aquí va quien vuela
    L.limpia()
    L.contorno(A, 6)


@estampa("EstArcoQueda", modo="ciclo", n=24, amplia=4, nota="una llama turquesa de corazón de oro que se queda ardiendo")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((0, 21, 6.2, 0.3), (-5, 12, 3.8, 2.4), (5.5, 11, 3.8, 4.1)):
        h = np.maximum(h, lengua(L, t, x, 1.0, a, w, s))
    L.pon(h > 0.02, 5, A)
    L.pon(h > 0.2, 4, A)
    L.pon(h > 0.5, 2, A)
    L.pon(h > 0.7, 1, A)
    L.pon(h > 0.86, 0, A)
    L.contorno(A, 6)


@estampa("EstArcoBocanada", n=32, amplia=4, nota="una pluma picuda de oro con base turquesa que sale girando y se apaga")
def _(L, i, t):
    k = 1 - 0.5 * suave(0.6, 1, t)
    ang = 0.6 + t * 3.2
    cx, cy = -np.cos(ang) * 12 * k, 16 - np.sin(ang) * 12 * k
    pluma(L, cx, cy, ang, 25 * k * (0.6 + 0.4 * suave(0, 0.25, t)), 4.6 * k, 4, 3, 2)
    if t > 0.75:
        L.quita(ruido(L.X * 0.5, L.Y * 0.5, 3) < suave(0.75, 1.05, t) * 0.8)
    L.limpia(2)
    L.contorno(A, 6)


@estampa("EstArcoEstela", n=32, amplia=4, nota="una plumita de oro que da vueltas y se achica")
def _(L, i, t):
    cy = L.n / 2
    k = 1 - t
    ang = 1.2 + t * 5
    pluma(L, -np.cos(ang) * 8 * k, cy - np.sin(ang) * 8 * k, ang, 17 * k + 2, 3.4 * k + 0.6, 4, 2, 1)
    L.contorno(A, 6)


# ---------------------------------------------------------------- el piso
@estampa("EstArcoOnda", n=128, amplia=1, nota="el aro de rayos de sol que corre por el piso, visto desde arriba; hueco desde el principio")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 20.0)
    ancho = min(ancho, fuera * 0.4)
    rayo_ = 6 * (np.abs(np.mod(a / (2 * np.pi) * 24, 1) - 0.5) * 2) ** 1.6
    o = fuera - 5 + rayo_
    d = (o - r) / ancho
    roto = 0.5 + 0.5 * np.sin(a * 11 + 3 * np.sin(a * 3)) * np.sin(a * 5 + 1.3)
    si = (d > 0) & (d < 0.85) & (roto > suave(0.5, 1.08, t))
    L.pon(si, 5, A)
    L.pon(si & (d < 0.72), 4, A)
    L.pon(si & (d < 0.5), 3, A)
    L.pon(si & (d < 0.32), 2, A)
    L.pon(si & (d < 0.14), 1, A)
    L.limpia()
    L.contorno(A, 6)


@estampa("EstArcoSello", modo="fija", n=128, amplia=4, nota="el círculo del sol en el piso: aro de plumas en franjas, rayos y el disco de oro al centro")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    cy = L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, A)
    L.pon(r <= 58, 6, A)
    L.pon((r <= 58) & (ruido(x * 0.13, y * 0.13, 3) > 0.6), 5, A)
    aro(56, 58.5, 3); aro(53.8, 56, 1); aro(52.6, 53.8, 4)
    for j in range(16):  # el aro de plumas
        q = j / 16 * 2 * np.pi
        pluma(L, 33 * np.cos(q), cy + 33 * np.sin(q), q, 18, 4.6, 4 if j % 2 else 5, 3, 2)
    aro(30.5, 32.5, 4); aro(29, 30.5, 1)
    sol(L, 0, cy, 13, 0.0, 16, 0.9)
    L.pon(r < 4.5, 3, A)
    L.pon(r < 3, 0, A)


@estampa("EstArcoHuella", modo="fija", n=96, amplia=5, nota="el piso quemado por el sol: mancha honda con rayos de brasa y un hoyo encendido al centro, vista desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    borde = 27 + 14 * ruido(np.cos(a) * 1.7 + 5, np.sin(a) * 1.7 + 5, 8) + 3 * np.sin(a * 7 + 1) * np.sin(a * 2)
    m = r < borde
    L.pon(m, 6, A)
    L.pon(m & (ruido(x * 0.16, y * 0.16, 7) > 0.6), 5, A)
    L.pon(m & (r > borde - 2.2), 5, A)
    g = np.random.RandomState(4)
    for j in range(9):
        q = j / 9 * 2 * np.pi + g.uniform(-0.2, 0.2)
        largo = g.uniform(14, 26)
        p0, p1 = (np.cos(q) * 5, L.n / 2 + np.sin(q) * 5), (np.cos(q) * largo, L.n / 2 + np.sin(q) * largo)
        linea(L, p0, p1, 2.2, 0.4, 3, A)
        linea(L, p0, (np.cos(q) * largo * 0.7, L.n / 2 + np.sin(q) * largo * 0.7), 1.1, 0.2, 1, A)
    L.pon(r < 6.5, 3, A)
    L.pon(r < 5, 2, A)
    L.pon(r < 3.2, 0, A)


# ---------------------------------------------------------------- las figuras
def _halcon(L, y0, abre, t, grita):
    """El halcón de oro de frente: alas en abanico (abre 0..1), pecho en franjas, cabeza con ceño y pico ganchudo."""
    for lado in (-1, 1):
        for j in range(8):
            cerrado = -78 + j * 3
            abierto = 40 - j * 11
            ang = np.radians(cerrado + (abierto - cerrado) * abre + 3 * np.sin(t * 20 + j) * abre)
            if lado < 0:
                ang = np.pi - ang
            largo = (40, 41, 40, 37, 33, 28, 23, 18)[j] * (0.55 + 0.45 * abre)
            pluma(L, lado * 7, 47 + y0 - j * 0.8, ang, largo, 5.4, 4 if j % 2 else 5, 3, 2)
        hombro = np.hypot((L.X - lado * 10) / 6, (L.Y - y0 - 47) / 8) < 1
        L.pon(hombro, 3, A)
        L.pon(hombro & (L.Y - y0 > 49), 2, A)
    for j in (-1, 0, 1):  # la cola
        pluma(L, j * 3, 27 + y0, np.radians(-90 + j * 16), 19, 4.2, 4, 3, 2)
    Y = L.Y - y0
    cuerpo = np.hypot(L.X / 9.5, (Y - 40) / 16) < 1
    L.pon(cuerpo, 3, A)
    L.pon(cuerpo & (L.X < -2), 2, A)
    L.pon(cuerpo & (np.mod(Y, 5) < 1.4) & (Y < 50), 1, A)
    L.pon(cuerpo & (np.mod(Y, 10) < 1.4) & (Y < 50), 4, A)
    for lado in (-1, 1):  # garras
        L.pon((np.abs(L.X - lado * 4.5) < 2.2) & (Y > 20) & (Y < 26), 3, A)
        L.pon((np.abs(L.X - lado * 4.5) < 2.8) & (Y > 18) & (Y < 20.5) & (np.mod(L.X, 2) < 1.2), 6, A)
    cab = np.hypot(L.X / 8.5, (Y - 61) / 8) < 1
    L.pon(cab, 2, A)
    L.pon(cab & (Y < 60) & (np.abs(L.X) < 6), 1, A)
    L.pon(cab & (Y > 65), 1, A)
    pico_ = (Y > 50.5 - 2 * grita) & (Y < 59) & (np.abs(L.X) < 3.2 * (Y - 50.5 + 2 * grita) / 8.5)
    L.pon(pico_, 3, A)
    L.pon(pico_ & (Y < 53.5), 6, A)
    if grita > 0.3:
        L.pon((np.abs(L.X) < 1.6) & (Y > 47 - 3 * grita) & (Y < 50), 6, A)
    for lado in (-1, 1):
        ex = L.X * lado
        L.pon((np.abs(ex - 4.2) < 1.8) & (np.abs(Y - 61) < 1.6), 6, A)
        L.pon((np.abs(ex - 4.6) < 0.7) & (np.abs(Y - 61.4) < 0.7), 4, A)
        L.pon((np.abs(Y - (63.2 + 0.35 * ex)) < 1.0) & (ex > 0.8) & (ex < 8), 5, A)
        L.pon((np.abs(ex - 5) < 1.2) & (Y > 54) & (Y < 59.4), 4, A)  # la marca de la mejilla


@estampa("EstArcoAve", n=96, amplia=1, nota="el halcón de oro de frente: baja con las alas recogidas, las abre de golpe, chilla y se deshace en plumas; abajo del cuadro es el piso")
def _(L, i, t):
    baja = 1 - (1 - np.clip((t + 0.02) / 0.16, 0, 1)) ** 2.2
    abre = float(suave(0.14, 0.3, t))
    grita = float(suave(0.3, 0.4, t) * (1 - suave(0.6, 0.72, t)))
    y0 = 50 * (1 - baja) + 4 + 1.5 * np.sin(t * 14) * (t > 0.2)
    _halcon(L, y0, abre, t, grita)
    if t > 0.8:
        L.quita(ruido(L.X * 0.2, L.Y * 0.15 - t * 6, 9) < suave(0.8, 1.0, t) * 1.05)
    for j in range(6):
        k = (t - 0.3 - j * 0.09) / 0.5
        if 0 <= k < 1:
            lado = 1 if j % 2 else -1
            pluma(L, lado * (16 + j * 4.5 + 3 * np.sin(k * 5)), 30 - 24 * k + j * 2, np.radians(-90 + 40 * np.sin(k * 6 + j)), 8, 2.6, 4, 3, 2)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(A, 6)


# ---------------------------------------------------------------- el arco de luz y lo que cae del ojo
@estampa("EstArcoLuz", amplia=2, nota="el arco de luz tendido, visto desde atrás y arriba: panza lejos (arriba), palas recurvas con puntas turquesa, cuerda abajo; tensado con su flecha, suelta, brilla y se deshoja. La flecha apunta hacia ARRIBA del cuadro")
def _(L, i, t):
    ax = np.abs(L.X)
    q = np.clip(ax / 29.5, 0, 1)
    tenso = i <= 2
    cierra = 2.5 if tenso else 0.0  # tensado, las palas se cierran un poco
    yb = 41 - (15 + cierra) * q ** 2.1 + 9.5 * suave(0.72, 1.0, q) ** 1.4  # la curva del arco; al final, el recurvo
    grueso = 2.5 * (1 - 0.72 * q ** 1.3) + 0.35
    se_va = np.ones_like(L.X, bool)
    if i >= 10:
        se_va = ruido(L.X * 0.14 + 3, L.Y * 0.2, 5) > suave(0.6, 1.0, t) * 1.1
    m = (ax < 29.5) & (np.abs(L.Y - yb) < grueso) & se_va
    L.pon((ax < 30.3) & (np.abs(L.Y - yb) < grueso + 1.0) & se_va, 6, A)
    brilla = 4 <= i <= 9
    L.pon(m, 3, A)
    L.pon(m & (L.Y > yb - grueso * 0.25), 2, A)
    L.pon(m & (L.Y > yb + grueso * 0.4), 1 if not brilla else 0, A)
    if brilla:
        L.pon(m & (L.Y > yb - grueso * 0.25) & (np.mod(L.X + i * 5, 17) < 4), 1, A)
    L.pon(m & (q > 0.8), 4, A)  # puntas de turquesa
    L.pon(m & (q > 0.8) & (L.Y > yb + grueso * 0.2), 1, A)
    L.pon(m & (np.abs(q - 0.78) < 0.02), 5, A)
    L.pon(m & (ax < 4.5), 4, A)  # la empuñadura
    L.pon(m & (ax < 4.5) & (np.mod(L.X + 0.5, 3) < 1), 5, A)
    L.pon(m & (np.abs(ax - 5.2) < 0.8), 1, A)
    # la cuerda: de punta a punta; tensada hace V hacia quien dispara
    ytip = 41 - (15 + cierra) + 9.5 - 1.5
    if i < 10:
        jala = (-15, -16, -17, 4, -2.5, 1.5, -0.8, 0.4, 0, 0)[i]
        yc = ytip + jala * (1 - ax / 29.5)
        cuerda = (ax < 29) & (np.abs(L.Y - yc) < 0.75)
        L.pon(cuerda, 1 if i != 3 else 0, A)
        L.pon((ax < 29) & (np.abs(L.Y - yc) < 1.6) & ~cuerda & (L.tono < 0), 4 if i > 2 else 6, A)
    if tenso:  # la flecha puesta: del nudo de la cuerda hasta pasar la panza
        nudo = ytip + (-15, -16, -17)[i]
        asta = (np.abs(L.X) < 1.5) & (L.Y > nudo) & (L.Y < 47)
        L.pon((np.abs(L.X) < 2.4) & (L.Y > nudo - 1) & (L.Y < 47), 6, A)
        L.pon(asta, 2, A)
        L.pon(asta & (np.abs(L.X) < 0.6), 0, A)
        punta = (L.Y >= 45) & (L.Y < 56) & (np.abs(L.X) < 5.5 * (56 - L.Y) / 11)
        L.pon(punta, 2, A)
        L.pon(punta & (L.X < 0), 1, A)
        for lado in (-1, 1):
            pluma(L, lado * 1.2, nudo + 6, np.radians(-90 + lado * 38), 7, 2.2, 4, 4, 1)
    if i == 3:
        estrella(L, 0, 41, 22, 3.6, 8, 0.4, 1, A, 0.5)
        estrella(L, 0, 41, 15, 2.2, 8, 0.4, 0, A, 0.5)
    if i == 4:
        estrella(L, 0, 41, 13, 2.2, 8, 0.4, 0, A, 0.5)
    if i >= 9:  # se deshoja: plumas picudas que suben
        g = np.random.RandomState(8)
        for j in range(8):
            k = np.clip((t - 0.55 - g.uniform(0, 0.08)) / 0.45, 0, 1)
            x0 = -26 + j * 7.4
            y0 = 41 - 15 * (abs(x0) / 29.5) ** 2.1
            if 0 < k < 1:
                pluma(L, x0 + (4 if x0 > 0 else -4) * k, y0 + 7 * k, np.radians(90 + (x0 * 1.2)) + 0.5 * k, 10 * (1 - 0.5 * k), 2.6, 4, 3, 2)
    L.limpia(2)
    L.contorno(A, 6)


@estampa("EstArcoCae", amplia=2, nota="la flecha que cae del ojo, de ARRIBA (de donde sale) a abajo (pega a 0.16 del alto): baja dejando su raya de luz, se clava y revienta en un sol chico")
def _(L, i, t):
    yp = 0.16 * L.n  # aquí pega
    baja = min(1.0, (i + 1) / 4.0)
    y = yp + (L.n - 26 - yp) * (1 - baja) ** 1.3
    if i < 12:
        apaga = 1 - suave(0.3, 0.7, t)
        if apaga > 0.05:  # la raya de luz que deja, hasta arriba
            ancho = 3.4 * apaga
            arriba = L.n if i >= 2 else y + 30 + 14 * i
            raya = (L.Y > y + 12) & (L.Y < arriba) & (np.abs(L.X) < ancho * (0.4 + 0.6 * np.clip((arriba - L.Y) / 40, 0, 1) ** 0.5))
            L.pon(raya, 3, A)
            L.pon(raya & (np.abs(L.X) < ancho * 0.6), 2, A)
            L.pon(raya & (np.abs(L.X) < ancho * 0.25), 0, A)
            L.pon(raya & (np.mod(L.Y + i * 9, 13) < 2.5) & (np.abs(L.X) > ancho * 0.4), 4, A)
        flecha(L, 0, y - 3 if baja >= 1 else y, 0.6, 0)
    if 3 <= i <= 8:  # el sol chico donde se clava
        k = (7, 10, 9, 7.5, 6, 4)[i - 3]
        hojas(L, 0, yp, k * 0.55, 13, 0.3 + i * 0.1, k * 1.25, 5)
        disco(L, 0, yp, k * 0.62, 2, A)
        disco(L, -0.5, yp + 0.5, k * 0.4, 1 if i > 3 else 0, A)
    if i >= 12:
        Lr = Lienzo(L.n)
        flecha(Lr, 0, yp - 3, 0.6, 0)
        en_pedazos(L, (Lr.tono, Lr.cual), (i - 11) / 5.0, 0, yp + 14, 9, n=18, lejos=12, cae=12)
    L.quita(L.Y < 1.5)
    L.limpia(2)
    L.contorno(A, 6)


@estampa("EstArcoOjo", n=96, amplia=1, nota="el Ojo de Ra, ancho y no alto, de oro tallado: ceja gruesa, almendra de orilla honda, iris de oro con pupila turquesa que mira, la gota y la cola curva del halcón, y atrás medio sol de 13 rayos de hoja. Se abre de golpe, late y se quiebra; centrado")
def _(L, i, t):
    cy = 45.0
    abre = (0.07, 0.12, 0.2, 0.75, 1.08, 1, 1, 1, 1, 1, 1, 1, 1, 0.8, 0.5, 0.3)[i]
    late = 1 + 0.03 * np.sin(i * 1.6)
    mira = (0, 0, 0, 0, 0, -3, -4.5, -2, 2, 4.5, 3, 0, 0, 0, 0, 0)[i]
    W = 40.0
    h = 13.5 * abre
    ax = np.clip(np.abs(L.X) / W, 0, 1)
    arriba = cy + h * (1 - ax ** 2.0) ** 0.8
    abajo = cy - h * 0.8 * (1 - ax ** 2.2) ** 0.9
    if abre > 0.5:  # medio sol atrás
        k = (abre - 0.5) / 0.5
        hojas(L, 0, cy + 2, 28 * late, 13, 0.0, 15 * k * late, 7, solo_arriba=True)
        medio = (np.hypot(L.X, L.Y - cy - 2) < 31 * late) & (L.Y > cy)
        L.pon(medio, 3, A)
        L.pon(medio & (np.hypot(L.X, L.Y - cy - 2) < 29 * late), 2, A)
        L.pon(medio & (np.abs(np.hypot(L.X, L.Y - cy - 2) - 25 * late) < 0.8), 3, A)
    ojo = (np.abs(L.X) < W) & (L.Y < arriba) & (L.Y > abajo)
    orilla = (np.abs(L.X) < W + 3) & (L.Y < arriba + 3.2) & (L.Y > abajo - 3.2) & ~ojo
    # la cola del ojo: se alarga hacia un lado
    cola = (L.X > W - 6) & (L.X < W + 6) & (np.abs(L.Y - cy + 0.25 * (L.X - W)) < 2.2 * np.clip(1 - (L.X - W + 6) / 12, 0, 1) + 0.8)
    L.pon(orilla | cola, 6, A)
    L.pon(orilla & (L.Y > arriba + 1.6), 5, A)
    L.pon(ojo, 1, A)
    L.pon(ojo & (L.Y > arriba - 3), 2, A)
    L.pon(ojo & (L.Y < abajo + 1.6), 0, A)
    if abre > 0.4:
        d = np.hypot(L.X - mira, L.Y - cy)
        R = min(11.5, h * 0.98)
        L.pon(ojo & (d < R + 1.4), 6, A)
        L.pon(ojo & (d < R), 3, A)
        L.pon(ojo & (d < R) & (L.Y - cy > -0.3 * (L.X - mira)), 2, A)
        L.pon(ojo & (np.abs(d - R * 0.72) < 0.7), 1, A)
        L.pon(ojo & (d < R * 0.5), 5, A)
        L.pon(ojo & (d < R * 0.36), 4, A)
        L.pon(ojo & (np.hypot(L.X - mira + R * 0.3, L.Y - cy - R * 0.3) < 1.9), 0, A)
    if abre > 0.5:
        # la ceja: gruesa, sigue la almendra
        cj = arriba + 7.5
        ceja = (np.abs(L.X + 2) < W + 2) & (np.abs(L.Y - cj) < 2.7 * (1 - 0.45 * ax ** 2))
        L.pon((np.abs(L.X + 2) < W + 3) & (np.abs(L.Y - cj) < 3.9 * (1 - 0.4 * ax ** 2)), 6, A)
        L.pon(ceja, 3, A)
        L.pon(ceja & (L.Y > cj - 0.4), 2, A)
        L.pon(ceja & (L.Y > cj + 1.2), 1, A)
        # la gota del halcón: baja recta del ojo
        y0 = cy - h * 0.8 - 2
        gota = (L.Y < y0) & (L.Y > y0 - 15) & (np.abs(L.X - 3) < 2.2 + 2.2 * np.clip((y0 - L.Y) / 15, 0, 1))
        L.pon((L.Y < y0 + 1) & (L.Y > y0 - 16.2) & (np.abs(L.X - 3) < 3.4 + 2.2 * np.clip((y0 - L.Y) / 15, 0, 1)), 6, A)
        L.pon(gota, 3, A)
        L.pon(gota & (L.X < 3.4), 2, A)
        L.pon(gota & (L.X < 2), 1, A)
        # la cola curva: sale hacia el lado y se enrosca
        px, py = [], []
        for s_ in np.linspace(0, 1, 26):
            a = -0.5 - s_ * 4.6
            rr = 11 * (1 - s_) ** 0.75 + 1.2
            px.append(-23 + 0 + np.cos(a) * rr + 20 * (1 - s_) * 0 + (15 * (1 - s_)))
            py.append(y0 - 9 + np.sin(a) * rr * 0.72)
        pts = list(zip(px, py))
        anchos = [2.6 * (1 - 0.6 * j / 25) for j in range(26)]
        tira(L, pts, [w_ + 1.1 for w_ in anchos], 6, A)
        tira(L, pts, anchos, 3, A)
        tira(L, pts, [w_ * 0.45 for w_ in anchos], 1, A)
    if i >= 13:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, (i - 12) / 4.0, 0, cy, 14, n=40, lejos=14, cae=10)
    L.limpia(2)
    L.contorno(A, 6)
