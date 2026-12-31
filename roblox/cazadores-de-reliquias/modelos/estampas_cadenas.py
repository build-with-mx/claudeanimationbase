# Estampas de las Cadenas del Carcelero: hierro azul y acero claro, eslabón por eslabón; el carmesí es sólo la brasa del ojo de la llave y la
# chispa del golpe. Lo que va tendido en el piso no lleva rojo.
import numpy as np
from estampas_base import *

K, C, O = "Cadenas", "Carmin", "Oro"


def _loc(L, x, y, a):
    dx, dy = L.X - x, L.Y - y
    return dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)


def eslabon(L, x, y, a, largo, ancho, canto=False, luz=0.0):
    """Un eslabón centrado en (x, y) y tendido hacia `a`: de frente es un marco de esquinas matadas; de canto, una barra. luz: +1 = un tono más hondo."""
    if largo < 2.2:
        if largo > 1:
            cuadro(L, x, y, 1.4, 2 + luz, K)
        return
    u, v = _loc(L, x, y, a)
    arriba = v if np.cos(a) >= 0 else -v
    g = max(1.0, min(ancho, largo) * 0.27)
    if canto:
        m = (np.abs(u) < largo / 2) & (np.abs(v) < max(0.8, g * 0.8))
        L.pon(m, 3 + luz, K)
        L.pon(m & (arriba > 0), 1 + luz, K)
        L.pon(m & (np.abs(u) > largo / 2 - 1.2), 4 + luz, K)
        return
    fuera = (np.abs(u) < largo / 2) & (np.abs(v) < ancho / 2) & (np.abs(u) + np.abs(v) < largo / 2 + ancho / 2 - g * 0.8)
    m = fuera & ~((np.abs(u) < largo / 2 - g) & (np.abs(v) < ancho / 2 - g))
    L.pon(m, 2 + luz, K)
    L.pon(m & (np.abs(u) > largo / 2 - g), 3 + luz, K)
    L.pon(m & (arriba > ancho / 2 - g), 1 + luz, K)
    L.pon(m & (arriba > ancho / 2 - g * 0.5) & (u < 0), 0 + luz, K)
    L.pon(m & (arriba < -ancho / 2 + g), 4 + luz, K)


def cadena(L, puntos, paso, ancho, luz=0.0, fase=0):
    """Eslabones a lo largo de una línea quebrada, uno de frente y uno de canto."""
    p = [np.asarray(q, float) for q in puntos]
    hasta = [0.0]
    for j in range(1, len(p)):
        hasta.append(hasta[-1] + np.hypot(*(p[j] - p[j - 1])))
    n = max(1, int(hasta[-1] / (paso * 0.74)))
    sitios = []
    for j in range(n):
        s = (j + 0.5) / n * hasta[-1]
        q = min(max(np.searchsorted(hasta, s), 1), len(p) - 1)
        v = p[q] - p[q - 1]
        sitios.append((p[q - 1] + v * (s - hasta[q - 1]) / max(hasta[q] - hasta[q - 1], 1e-6), np.arctan2(v[1], v[0]), (j + fase) % 2 == 1))
    for c, a, canto in sitios:
        if canto:
            eslabon(L, c[0], c[1], a, paso * 0.9, ancho, True, luz)
    for c, a, canto in sitios:
        if not canto:
            eslabon(L, c[0], c[1], a, paso, ancho, False, luz)


def candado(L, x, y, k, abre=0.0, brasa=0.5, a=0.0):
    """El candado de frente, centrado en su cuerpo: arco de acero arriba (abre 1 = levantado y suelto de un lado) y el ojo de la llave encendido."""
    dx, dy = L.X - x, L.Y - y
    u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
    w, h = 10 * k, 8 * k  # medio ancho y medio alto del cuerpo
    sube = 4.6 * k * abre
    cy = h - 1.5 * k + sube  # de donde arranca la curva del arco
    r1, r0 = 7.4 * k, 4.6 * k
    rho = np.hypot(u, v - cy)
    arco = (rho < r1) & (rho > r0) & (v >= cy)
    patas = (np.abs(u) < r1) & (np.abs(u) > r0) & (v < cy) & (v > h - 4 * k)
    if abre > 0.05:
        patas &= ~((u > 0) & (v < h + sube * 0.9))  # la pata derecha, fuera
    m = arco | patas
    L.pon(m, 2, K)
    L.pon(m & (rho > r1 - 1.1 * k) & (v >= cy) & (u < 3 * k), 0, K)
    L.pon(m & (rho < r0 + 1.0 * k) & (v >= cy), 4, K)
    L.pon(patas & (np.abs(u) < r0 + 1.0 * k), 4, K)
    cuerpo = (np.abs(u) < w) & (np.abs(v) < h) & (np.abs(u) + np.abs(v) < w + h - 1.6 * k)
    L.pon(cuerpo, 4, K)
    L.pon(cuerpo & (v > h - 1.6 * k), 2, K)
    L.pon(cuerpo & (u < -w + 1.4 * k), 3, K)
    L.pon(cuerpo & (v < -h + 1.6 * k), 5, K)
    L.pon(cuerpo & (u > w - 1.4 * k), 5, K)
    L.pon(cuerpo & (np.abs(v - h + 3.4 * k) < 0.5 * k) & (np.abs(u) < w - 1.4 * k), 3, O)  # la cinta de latón
    for sx in (-1, 1):  # remaches
        for sy in (-1, 1):
            L.pon((np.abs(u - sx * (w - 3 * k)) < 0.8 * k) & (np.abs(v - sy * (h - 3.2 * k) + (1.2 * k if sy > 0 else 0)) < 0.8 * k), 1, K)
    oy = -0.6 * k
    placa = np.hypot(u, v - oy) < 4.4 * k
    L.pon(placa & cuerpo, 5, K)
    L.pon(placa & cuerpo & (np.hypot(u, v - oy) > 3.5 * k), 3, O)
    ojo = (np.hypot(u, v - oy - 1.0 * k) < 1.7 * k) | ((v < oy + 1.0 * k) & (v > oy - 2.6 * k) & (np.abs(u) < 0.7 * k + (oy + 1.0 * k - v) * 0.22))
    L.pon(ojo, 4 - 3 * brasa, C)
    L.pon(ojo & (np.hypot(u, v - oy - 1.0 * k) < 0.9 * k), max(0, 2.6 - 3 * brasa), C)


def chispas(L, t, sem, n, lejos, x0, y0, cae=10, desde=0.0, roja=3):
    """Chispas de fragua: rayitas blancas que salen disparadas y se enfrían; una de cada `roja`, carmesí."""
    r = np.random.RandomState(sem)
    for j in range(n):
        a, v, nace, vive = r.uniform(0, 2 * np.pi), lejos * r.uniform(0.55, 1.15), r.uniform(0, 0.12), r.uniform(0.45, 0.8)
        k = (t - desde - nace) / vive
        if not 0 <= k < 1:
            continue
        s = 1 - (1 - k) ** 2.2
        x, y = x0 + np.cos(a) * v * s, y0 + np.sin(a) * v * s - cae * k * k
        cola = 5.5 * (1 - k) ** 2
        esc = C if roja and j % roja == 0 else K
        if cola > 1.2:
            linea(L, (x - np.cos(a) * cola, y - np.sin(a) * cola), (x, y), 0.6, 1.0, 1 if k < 0.5 else 2, esc)
        cuadro(L, x, y, 2.4 if k < 0.4 else 1.5, 0 if k < 0.45 else 1 if k < 0.75 else 2, esc)


def vuelan(L, t, sem, n, lejos, x0, y0, cae=16, desde=0.04, tam=8.0):
    """Eslabones sueltos que salen volando, giran y caen."""
    r = np.random.RandomState(sem)
    for j in range(n):
        a, v, nace, vive = r.uniform(0, 2 * np.pi), lejos * r.uniform(0.6, 1.15), r.uniform(0, 0.1), r.uniform(0.6, 0.9)
        g, giro = tam * r.uniform(0.7, 1.1), r.uniform(-5, 5)
        k = (t - desde - nace) / vive
        if not 0 <= k < 1:
            continue
        s = 1 - (1 - k) ** 2
        q = g * (1 - 0.45 * k)
        eslabon(L, x0 + np.cos(a) * v * s, y0 + np.sin(a) * v * s - cae * k * k, giro * k + j, q, q * 0.62, abs(np.sin(giro * k * 1.7 + j)) > 0.8, 0)


def esquirlas(L, t, sem, n, lejos, x0, y0, cae=14, desde=0.02):
    """Astillas de hierro: triángulos hondos con su canto claro, que salen y caen."""
    r = np.random.RandomState(sem)
    for j in range(n):
        a, v, vive = r.uniform(0, 2 * np.pi), lejos * r.uniform(0.6, 1.1), r.uniform(0.55, 0.85)
        k = (t - desde) / vive
        if not 0 <= k < 1:
            continue
        s = 1 - (1 - k) ** 2
        x, y = x0 + np.cos(a) * v * s, y0 + np.sin(a) * v * s - cae * k * k
        l = r.uniform(4.5, 7.5) * (1 - 0.5 * k)
        pico(L, x, y, a + k * 2, -l / 2, l / 2, l * 0.28, 4, K)
        pico(L, x, y + 0.6, a + k * 2, -l / 2, l / 4, l * 0.12, 1, K)


# ---------------------------------------------------------------- el golpe
@estampa("EstCadenasEstalla", amplia=2, nota="el chispazo de fragua: un manojo de rayos de acero de largos muy distintos con el centro carmesí, chispas que saltan lejos, astillas de hierro y eslabones que salen volando; centrado")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(7)
    abre = 1 - (1 - np.clip(t / 0.3, 0, 1)) ** 2.4
    if t < 0.46:  # los rayos: once, cada uno de su largo y su grueso
        k = 1 - t / 0.46
        for j in range(11):
            a = j / 11 * 2 * np.pi + g.uniform(-0.2, 0.2)
            l = (9 + 20 * abre) * g.uniform(0.6, 1.1)
            w = (1.2 + 2.6 * g.uniform()) * k + 0.6
            pico(L, 0, y0, a, 1.5, l, w, 2, K)
            pico(L, 0, y0, a, 1.5, l * 0.8, w * 0.55, 0, K)
    esquirlas(L, t, 5, 9, 27, 0, y0)
    vuelan(L, t, 11, 5, 26, 0, y0, tam=10)
    L.limpia()
    L.contorno(K)
    if t < 0.36:  # la brasa
        k = 1 - t / 0.36
        cuadro(L, 0, y0, 3 + 5.5 * k, 3, C)
        cuadro(L, 0, y0, 2 + 3.6 * k, 2, C)
        cuadro(L, 0, y0, 1 + 2 * k, 0, C)
    chispas(L, t, 21, 18, 30, 0, y0)
    L.contorno(K)


@estampa("EstCadenasTajo", amplia=2, nota="el latigazo: una media luna limpia de acero, de puntas afiladas, con el filo claro y grueso por dentro, el cuerpo de un solo azul y unas muescas de eslabón en la orilla de afuera; barre de izquierda a derecha, visto por la espalda")
def _(L, i, t):
    L.X, L.Y = L.X / 0.72, 24 + (L.Y - 24) / 0.72  # más chico dentro de su cuadro: el eco de los golpes lo dibuja enorme
    r = medialuna(L, t, lambda atras, t: 0.25, grueso=0.6, come=0)
    si, d, s, u = r["si"], r["d"], r["s"], r["u"]
    muesca = (np.mod(u * 3.7 + 0.35, 1) < 0.22) & (d > 0.7) & (s > 0.12) & (s < 0.9)
    si = si & ~muesca
    L.pon(si, 3, K)
    L.pon(si & (d > 0.84), 4, K)
    L.pon(si & (d < 0.42), 1, K)  # el filo, grueso y claro
    L.pon(si & (d < 0.2), 0, K)
    L.pon(si & (s > 0.94) & (d < 0.42), 1, C)  # la cabeza, encendida
    L.limpia()
    L.contorno(K)


PICOS = [(-19, 24, 5.0, 0.30), (17, 28, 5.5, -0.24), (-9, 40, 6.5, 0.12), (9, 34, 6.0, -0.10), (0, 54, 7.5, 0.0)]


@estampa("EstCadenasBrota", amplia=2, nota="picos de hierro que salen de golpe del piso, con eslabones y chispas que saltan; se quedan y se hunden; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip(t / 0.16, 0, 1)) ** 2.2
    hunde = suave(0.68, 1.0, t)
    for j, (x, alto, ancho, ladeo) in enumerate(PICOS):
        tarda = np.clip((t - 0.02 * (4 - j)) / 0.16, 0, 1)
        l = alto * (1 - (1 - tarda) ** 2.2) * (1 - 0.8 * hunde)
        if l > 3:
            cristal(L, x, -2, np.pi / 2 + ladeo, l + 2, ancho * (1 - 0.4 * hunde), K, tonos=(0, 2, 3, 5), hombro=0.35)
    for x in range(-24, 25, 6):  # el piso roto al pie
        cuadro(L, x + 2 * np.sin(x), 1.5, 4.2 * sube * (1 - hunde) + 1, 4 + (x // 6) % 2, K)
    vuelan(L, t, 8, 5, 30, 0, 14, cae=30, desde=0.03, tam=9)
    L.quita(L.Y < 0.5)
    L.limpia()
    L.contorno(K)
    chispas(L, t, 31, 9, 24, 0, 10, cae=4, desde=0.02, roja=4)
    L.quita(L.Y < 0.5)
    L.contorno(K)


@estampa("EstCadenasAura", modo="ciclo", n=48, amplia=2, nota="eslabones sueltos que suben girando a los lados del cuerpo y chispas de acero; el piso rayado; hueco en medio; abajo es el piso")
def _(L, i, t):
    g = np.random.RandomState(8)
    L.pon((L.Y < 2.4) & (np.abs(L.X) < 22) & (np.abs(L.X) > 4) & (np.mod(L.X + 40, 6) > 1.4), 4, K)
    L.pon((L.Y < 1.3) & (np.abs(L.X) < 22) & (np.abs(L.X) > 3), 5, K)
    for j in range(8):
        k = (t + j / 8 + g.uniform(-0.04, 0.04)) % 1
        lado = 1 if j % 2 else -1
        x = lado * g.uniform(10, 19)
        tam = g.uniform(8, 11) * (1 - 0.5 * k) * min(1, k * 6)
        gira = 2 * np.pi * (t + j * 0.3)
        eslabon(L, x + lado * 2 * k, 5 + 37 * k ** 0.85, 0.5 * lado + np.sin(gira) * 0.5, tam, tam * 0.62, j % 3 == 0, 0)
    L.contorno(K)
    for j in range(9):
        k = (t * 2 + g.uniform()) % 1
        cuadro(L, g.uniform(-21, 21), 2 + 42 * k, 1.6 * (1 - k) + 0.6, 0 if k < 0.6 else 1, C if j % 4 == 0 else K)


@estampa("EstCadenasOnda", n=128, amplia=1, nota="el aro de eslabones que corre por el piso: catorce, uno de frente y uno de canto, con chispas de acero por fuera; visto desde arriba")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 17.0)
    g = np.random.RandomState(4)
    apaga = suave(0.55, 1.0, t)
    n = 14
    y0 = L.n / 2
    paso = 2 * np.pi * fuera / n
    for canto in (True, False):
        for j in range(n):
            q = j / n * 2 * np.pi
            if (j % 2 == 1) != canto or g.uniform() < apaga * 0.8:
                continue
            eslabon(L, np.cos(q) * fuera, y0 + np.sin(q) * fuera, q + np.pi / 2, paso * (1.3 if not canto else 1.0), max(4.5, min(paso * 0.62, 11) * (1 - 0.4 * apaga)), canto, 0)
    for j in range(26):  # chispas, por fuera
        q = g.uniform(0, 2 * np.pi)
        d = fuera + ancho * g.uniform(0.5, 1.1)
        if g.uniform() > apaga:
            cuadro(L, np.cos(q) * d, y0 + np.sin(q) * d, g.choice((1.6, 2.4, 3.2)) * (1 - 0.6 * apaga), g.choice((0, 1, 1)), K)
    L.limpia(2)
    L.contorno(K)


@estampa("EstCadenasQueda", modo="ciclo", n=24, amplia=4, nota="un eslabón parado en el piso que gira sobre su punta; abajo es el piso")
def _(L, i, t):
    c = np.cos(2 * np.pi * t)
    y = 10.6 + 0.8 * abs(np.sin(2 * np.pi * t))
    eslabon(L, 3.4, y, np.pi / 2 - 0.5, 18, max(4.2, 11.5 * abs(c)), abs(c) < 0.3, 0)  # recostado: derechito parecía un número
    L.contorno(K)
    L.pon((L.Y < 2.0) & (np.abs(L.X + 0.6) < 4 + 2.5 * abs(c)), 5, K)


@estampa("EstCadenasSello", modo="fija", n=128, amplia=4, nota="el sello del carcelero: una rueda de catorce eslabones, otra de nueve por dentro y, en medio, la placa con el ojo de la llave; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    x, y = L.X, L.Y - y0
    r, a = np.hypot(x, y), np.arctan2(y, x)
    for radio, n, ancho, giro in ((51, 14, 12, 0.0), (32.5, 9, 10.5, 0.2)):
        paso = 2 * np.pi * radio / n
        for canto in (True, False):
            for j in range(n):
                if (j % 2 == 1) != canto:
                    continue
                q = j / n * 2 * np.pi + giro
                eslabon(L, np.cos(q) * radio, y0 + np.sin(q) * radio, q + np.pi / 2, paso * (1.32 if not canto else 1.05), ancho, canto, 0)
    for j in range(18):  # remaches entre las dos ruedas
        q = (j + 0.5) / 18 * 2 * np.pi
        cuadro(L, np.cos(q) * 42, y0 + np.sin(q) * 42, 2.4, 2 if j % 2 else 3, K)
    L.pon(r < 19, 4, K)  # la placa
    L.pon((r < 19) & (r > 16.2), 2, K)
    L.pon((r < 16.2) & (r > 14.6), 5, K)
    for j in range(9):
        q = j / 9 * 2 * np.pi + 0.1
        cuadro(L, np.cos(q) * 12, y0 + np.sin(q) * 12, 1.6, 2, K)
    ojo = (np.hypot(x, y - 3.2) < 4.6) | ((y < 3.2) & (y > -8.2) & (np.abs(x) < 1.8 + (3.2 - y) * 0.2))
    L.pon(ojo, 6, K)
    dentro = (np.hypot(x, y - 3.2) < 3.4) | ((y < 3.2) & (y > -7.2) & (np.abs(x) < 0.8 + (3.2 - y) * 0.2))
    L.pon(dentro, 2, C)
    L.pon(dentro & (np.hypot(x, y - 3.2) < 1.8), 0, C)
    L.contorno(K)


def losa(L, x, y, w, h, a, sem=0):
    u, v = _loc(L, x, y, a)
    m = (np.abs(u) < w / 2) & (np.abs(v) < h / 2)
    arriba = v if np.cos(a) >= 0 else -v
    L.pon(m, 4, K)
    L.pon(m & (arriba > h / 2 - 1.2), 2, K)
    L.pon(m & (arriba < -h / 2 + 1.2), 5, K)
    L.pon(m & (ruido(u * 0.5 + sem, v * 0.5, 3) > 0.8) & (np.abs(u) < w / 2 - 1.2) & (np.abs(v) < h / 2 - 1.2), 5, K)


@estampa("EstCadenasHuella", modo="fija", n=96, amplia=5, nota="el piso azotado: losas rotas, grietas hondas con su canto de acero y las marcas que dejaron dos cadenas; sin rojo; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(17)
    for j in range(22):
        q, d = j / 22 * 2 * np.pi + g.uniform(-0.2, 0.2), g.uniform(9, 36)
        tam = g.uniform(10, 16) * (1 - d / 80)
        losa(L, np.cos(q) * d, y0 + np.sin(q) * d, tam, tam * g.uniform(0.6, 0.95), g.uniform(-0.6, 0.6), j)
    L.contorno(K, 5)
    ramas = ((0.25, 40), (1.05, 27), (1.9, 36), (2.6, 22), (3.5, 41), (4.3, 29), (5.0, 37), (5.75, 24))
    for j, (q, l) in enumerate(ramas):
        p = quebrado((np.cos(q) * 3, y0 + np.sin(q) * 3), (np.cos(q) * l, y0 + np.sin(q) * l), 4, l * 0.13, 40 + j)
        w = [2.2 * (1 - 0.8 * m / (len(p) - 1)) for m in range(len(p))]
        tira(L, [(a + 1.2, b + 1.2) for a, b in p], w, 1, K)
        tira(L, p, w, 6, K)
    for q0, radio, cx, cy in ((0.5, 30, -12, 6), (3.5, 34, 14, -8)):  # las marcas de las cadenas: dos arcos que no se cruzan
        pts = [(cx + np.cos(q0 + s) * radio, y0 + cy + np.sin(q0 + s) * radio) for s in np.linspace(0, 1.6, 9)]
        cadena(L, pts, 9, 6, luz=1)
    L.pon(np.maximum(np.abs(L.X), np.abs(L.Y - y0)) < 4.2, 6, K)
    L.pon(np.maximum(np.abs(L.X), np.abs(L.Y - y0)) < 2.6, 1, K)
    for j in range(14):
        q, d = g.uniform(0, 2 * np.pi), g.uniform(28, 44)
        cuadro(L, np.cos(q) * d, y0 + np.sin(q) * d, g.choice((1.6, 2.6, 3.2)), g.choice((1, 2, 3)), K)
    L.limpia(2)


@estampa("EstCadenasBocanada", n=32, amplia=4, nota="una chispa de fragua que revienta en rayitas de acero y dos carmesí; suelta, centrada")
def _(L, i, t):
    y0 = L.n / 2
    if i <= 1:
        for j, largo in enumerate((1, 0.62, 0.9, 0.7, 1.05, 0.58, 0.84)):  # siete picos disparejos
            q = j / 7 * 2 * np.pi + 0.5 + 0.22 * (j % 2)
            estrella(L, 0, y0, (8, 13)[i] * largo, (3, 3.6)[i], 1, q, 1, K)
        cuadro(L, 0, y0, (6, 7)[i], 0, K)
        cuadro(L, 0, y0, 3, 1, C)
        L.contorno(K, 4)
        return
    chispas(L, t, 14, 9, 13, 0, y0, cae=5, desde=-0.05, roja=4)
    L.contorno(K, 4)


@estampa("EstCadenasEstela", n=32, amplia=4, nota="un eslabón que se queda atrás girando, con dos chispas; suelta, centrada")
def _(L, i, t):
    y0 = L.n / 2
    q = 12 * (1 - 0.6 * t)
    if t < 0.85:
        eslabon(L, 3 * t, y0 - 7 * t * t, 0.5 + t * 4, q, q * 0.66, False, 0)
    if t > 0.3:
        chispas(L, t, 24, 3, 11, 0, y0, cae=6, desde=0.14, roja=2)
    L.contorno(K, 4)


# ---------------------------------------------------------------- el candado que se cierra
@estampa("EstCadenasClac", n=96, amplia=1, nota="el candado visto de frente: llega abierto, se cierra de golpe (¡clac!) con su estrella de acero y el ojo de la llave se enciende; centrado")
def _(L, i, t):
    y0 = L.n / 2 - 4
    llega = 1 - (1 - np.clip(t / 0.18, 0, 1)) ** 2
    cierra = np.clip((t - 0.3) / 0.07, 0, 1)
    golpe = np.clip((t - 0.37) / 0.3, 0, 1) if t >= 0.37 else -1
    k = 2.3 * (0.6 + 0.4 * llega)
    if 0 <= golpe < 1:  # la estrella del clac, por detrás
        q = 1 - golpe
        estrella(L, 0, y0 + 4, 30 + 16 * (1 - q * q), 9 * q + 1.5, 8, 0.39, 2, K, desigual=0.3)
        estrella(L, 0, y0 + 4, 26 + 13 * (1 - q * q), 6 * q + 1, 8, 0.39, 0, K, desigual=0.3)
    bota = 2.5 * np.sin(np.pi * np.clip((t - 0.37) / 0.12, 0, 1)) if t > 0.37 else 0
    mece = 0.1 * np.sin(t * 40) * (1 - cierra) * llega
    candado(L, 0, y0 - bota, k * (1 + 0.06 * (bota > 0.5)), abre=1 - cierra, brasa=0.25 + 0.75 * np.clip((t - 0.34) / 0.1, 0, 1), a=mece)
    L.limpia()
    L.contorno(K)
    if t >= 0.37:
        chispas(L, t, 9, 16, 44, 0, y0 + 14, cae=10, desde=0.37)
        if t < 0.7:  # la luz del ojo se desborda
            q = 1 - (t - 0.37) / 0.33
            cuadro(L, 0, y0 - 0.6 * k, 3 + 5 * q, 1, C)
            cuadro(L, 0, y0 - 0.6 * k, 1.5 + 3 * q, 0, C)
        L.contorno(K)


@estampa("EstCadenasTira", amplia=2, nota="el anillo de tirón: doce rayas de acero que se cierran hacia el centro, con un aro roto; centrado")
def _(L, i, t):
    y0 = L.n / 2
    g = np.random.RandomState(6)
    R = 29 * (1 - 0.5 * t)
    r, a = np.hypot(L.X, L.Y - y0), np.arctan2(L.Y - y0, L.X)
    L.pon((np.abs(r - R) < 2.2 * (1 - t) + 0.8) & (np.mod(a * 12 / (2 * np.pi) + 0.15, 1) < 0.6), 1, K)
    for j in range(12):
        q = (j + 0.5) / 12 * 2 * np.pi
        largo = (7 + 5 * g.uniform()) * (1 - t) + 2
        r1 = R - 2
        if g.uniform() < t * 0.7:
            continue
        linea(L, (np.cos(q) * r1, y0 + np.sin(q) * r1), (np.cos(q) * (r1 - largo), y0 + np.sin(q) * (r1 - largo)), 2.6, 0.7, 2, K)
        linea(L, (np.cos(q) * (r1 - 1), y0 + np.sin(q) * (r1 - 1)), (np.cos(q) * (r1 - largo), y0 + np.sin(q) * (r1 - largo)), 1.3, 0.4, 0, K)
    L.limpia(2)
    L.contorno(K)
