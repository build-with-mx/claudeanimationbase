# Estampas de la guadaña: violeta, magenta y negro. La media luna que siega, las almas que se escapan, la hoz que brota,
# la segadora encapuchada que abre los brazos y la luna negra.
import numpy as np
from estampas_base import *

G = "Guadana"


def _dil(m):
    v = m.copy()
    v[1:] |= m[:-1]; v[:-1] |= m[1:]; v[:, 1:] |= m[:, :-1]; v[:, :-1] |= m[:, 1:]
    return v


def negro(L, m, claro=2, fuera=4):
    """Pinta de negro esa mancha, con un brillo apenas arriba a la izquierda y su orilla de lumbre: es lo que la deja ver de noche."""
    L.pon(m, 6, G)
    arriba = np.zeros_like(m)
    arriba[1:, 1:] = m[:-1, :-1]
    L.pon(m & ~arriba, 5, G)
    r1 = _dil(m) & ~m
    L.pon(r1, claro, G)
    L.pon(_dil(m | r1) & ~(m | r1) & (L.tono < 0), fuera, G)


def alma(L, x, y, r, a=-np.pi / 2, tono=1, mece=0.0):
    """Un alma: cabeza redonda con ojos y boca, y la cola que se afila hacia `a`."""
    if r < 1.2:
        cuadro(L, x, y, 1.6, tono + 1, G)
        return
    dx, dy = L.X - x, L.Y - y
    u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
    largo = 2.7 * r
    q = np.clip(u / largo, 0, 1)
    cola = (u > 0) & (u < largo) & (np.abs(v - 0.45 * r * np.sin(q * 5.5 + mece)) < r * (1 - q) ** 0.75)
    cabeza = np.hypot(dx, dy) < r
    L.pon(cola, tono + 1, G)
    L.pon(cola & (q > 0.55), tono + 2, G)
    L.pon(cabeza, tono, G)
    L.pon(np.hypot(dx + r * 0.3, dy - r * 0.3) < r * 0.5, tono - 1, G)
    if r >= 2.4:
        e = max(0.8, r * 0.22)
        for lado in (-1, 1):
            L.pon((np.abs(dx - lado * r * 0.42) < e) & (np.abs(dy - r * 0.08) < e * 1.25), 6, G)
        L.pon((np.abs(dx) < e * 0.9) & (np.abs(dy + r * 0.52) < e * 1.1), 6, G)


def creciente(L, x, y, r, a, come=0.55, corre=0.5):
    """Dónde hay una media luna de radio r con la panza hacia `a`; d = 0 en el filo de afuera, 1 en el de adentro."""
    dx, dy = L.X - x, L.Y - y
    fuera = np.hypot(dx, dy)
    dentro = np.hypot(dx + np.cos(a) * r * corre, dy + np.sin(a) * r * corre)
    si = (fuera < r) & (dentro > r * (1 - come * 0.25))
    d = np.clip((r - fuera) / np.maximum((r - fuera) + (dentro - r * (1 - come * 0.25)), 1e-3), 0, 1)
    return si, d


# ---------------------------------------------------------------- el tajo
@estampa("EstGuadanaTajo", amplia=2, nota="la siega: media luna anchísima, filo blanco, lomo negro y almas que se le escapan; vista por la espalda")
def _(L, i, t):
    def orilla(atras, t):
        return 0.25 + 0.75 * ruido(atras * 9, t * 2.2, 5) ** 1.3

    M = medialuna(L, t, orilla, 0.66)
    si, d, s = M["si"], M["d"], M["s"]
    L.pon(si, 6, G)
    L.pon(si & (d < 0.80), 5, G)
    L.pon(si & (d < 0.66), 4, G)
    L.pon(si & (d < 0.52), 3, G)
    L.pon(si & (d < 0.36), 2, G)
    L.pon(si & (d < 0.22), 1, G)
    L.pon(si & (d < 0.11) & (s > 0.2), 0, G)
    L.pon(si & (d > 0.56) & (ruido(L.X * 0.3, L.Y * 0.3 + t * 3, 2) > 0.58), 6, G)  # jirones negros en el lomo
    if 1 <= i <= 4:
        x, y = M["punta"](M["cabeza"], 0.92)
        estrella(L, x, y, (10, 12, 10, 6)[i - 1], 2.6, 4, 0.3, 0, G, 0.4)
    g = np.random.RandomState(8)
    for j in range(4):  # las almas se escapan hacia afuera
        nace, donde = 0.12 + j * 0.1, 0.14 + j * 0.23 + g.uniform(-0.03, 0.03)
        k = (t - nace) / 0.62
        if 0 <= k < 1:
            f = 1.08 + 0.34 * k
            x, y = M["punta"](donde, f)
            x0, y0 = M["punta"](donde, 0.6)
            alma(L, x, y + 3 * k, 3.3 * (1 - 0.55 * suave(0.6, 1, k)), np.arctan2(y0 - y, x0 - x), 1, k * 6 + j)
    L.limpia()
    L.contorno(G, 6)


@estampa("EstGuadanaTajo2", amplia=2, nota="el corte de arriba abajo: un filo largo y fino que parte y deja su sombra; centrado, de pie")
def _(L, i, t):
    cy = L.n / 2
    baja = suave(-0.02, 0.2, t)  # hasta dónde ha bajado
    abre = np.sin(np.pi * np.clip(t * 1.15, 0, 1)) ** 0.6
    q = np.clip((L.Y - 3) / 58, 0, 1)
    perfil = np.sin(np.pi * q) ** 0.8
    eje = 5 * np.sin((q - 0.5) * 2.2)  # apenas curvo
    v = L.X - eje
    visto = (q > 1 - baja * 1.02) & (q > 0.0) & (q < 1)
    se_va = ruido(L.X * 0.2, L.Y * 0.14 + t * 6, 3) > suave(0.55, 1.05, t)
    ancho = (1.2 + 8.5 * abre) * perfil
    lomo = visto & (v > -ancho * 0.35) & (v < ancho * 1.6) & se_va
    L.pon(lomo, 6, G)
    cuerpo = visto & (np.abs(v) < ancho) & se_va
    L.pon(cuerpo, 4, G)
    L.pon(cuerpo & (np.abs(v) < ancho * 0.72), 3, G)
    L.pon(cuerpo & (np.abs(v) < ancho * 0.46), 2, G)
    L.pon(visto & (np.abs(v) < np.maximum(ancho * 0.24, 1.1 * perfil ** 0.3) * (1 - 0.6 * suave(0.5, 0.9, t))) & (t < 0.85), 1, G)
    L.pon(visto & (np.abs(v) < np.maximum(ancho * 0.1, 0.6) * (1 - suave(0.4, 0.8, t))) & (t < 0.7), 0, G)
    if i <= 3:
        y = 3 + 58 * (1 - baja)
        estrella(L, eje.mean() * 0 + 5 * np.sin((1 - baja - 0.5) * 2.2), y, (9, 12, 10, 6)[i], 2.6, 4, 0.0, 0, G, 0.3)
    g = np.random.RandomState(5)
    for j in range(4):
        nace = 0.15 + j * 0.1
        k = (t - nace) / 0.6
        if 0 <= k < 1:
            lado = 1 if j % 2 else -1
            y = 14 + j * 11
            alma(L, lado * (7 + 14 * k), y + 5 * k, 3.0 * (1 - 0.5 * suave(0.6, 1, k)), np.pi if lado > 0 else 0, 1, k * 6)
    L.limpia()
    L.contorno(G, 6)


# ---------------------------------------------------------------- el reventón
@estampa("EstGuadanaEstalla", amplia=2, nota="la luna negra partida: un corte blanco la rebasa por los dos lados y sus dos mitades se separan, con almas que salen; centrado")
def _(L, i, t):
    cy = L.n / 2
    if i < 2:
        fogonazo(L, i, 0, cy, G, 1.0, 4)
        return
    R = 17 * (0.6 + 0.4 * suave(0.05, 0.3, t)) * (1 - 0.3 * suave(0.6, 1, t))
    vive = ruido(L.X * 0.16, L.Y * 0.16 - t * 5, 4) > suave(0.55, 1.02, t) * 1.05 - 0.03
    q = np.radians(30)  # el corte va en diagonal
    nx, ny = -np.sin(q), np.cos(q)
    lado = L.X * nx + (L.Y - cy) * ny  # de qué lado del corte cae cada punto
    abre = 3.2 + 8 * suave(0.1, 0.5, t)
    for s in (-1, 1):  # las dos mitades, cada una se va por su lado y resbala a lo largo del corte
        ox, oy = s * nx * abre + s * np.cos(q) * abre * 0.35, s * ny * abre + s * np.sin(q) * abre * 0.35
        r = np.hypot(L.X - ox, L.Y - cy - oy)
        a = np.arctan2(L.Y - cy - oy, L.X - ox)
        mitad = (lado * s > abre * 0.55) & vive
        velo = R + (2 + 7 * ruido(a * 2.6 + 7 + s, t * 3.0, 2)) * (1 - 0.4 * suave(0.5, 1, t))
        L.pon((r < velo) & mitad, 4, G)
        L.pon((r < R + (velo - R) * 0.5) & mitad, 3, G)
        negro(L, (r < R) & mitad, 2, 4)
        borde = (r < R) & mitad & (lado * s < abre * 0.55 + 2.2)  # la cara recién cortada, encendida
        L.pon(borde, 1, G)
        L.pon(borde & (lado * s < abre * 0.55 + 1.1), 0, G)
    if i <= 5:  # el corte: mucho más largo que la luna
        f = (1, 1, 1, 0.7, 0.4, 0.2)[i]
        c, s_ = np.cos(q), np.sin(q)
        for k, w, tono in ((31, 2.8, 2), (29, 1.4, 0)):
            linea(L, (0, cy), (c * k, cy + s_ * k), w * f, 0.2, tono, G)
            linea(L, (0, cy), (-c * k, cy - s_ * k), w * f, 0.2, tono, G)
    g = np.random.RandomState(12)
    for j in range(6):
        qa = np.radians((70, 110, 150, -30, -70, -110)[j]) + g.uniform(-0.1, 0.1)
        nace = 0.22 + g.uniform(0, 0.12)
        k = (t - nace) / 0.72
        if 0 <= k < 1:
            lejos = 20 + 9 * (1 - (1 - k) ** 1.8)
            x, y = np.cos(qa) * lejos, cy + np.sin(qa) * lejos + 5 * k * k
            alma(L, x, y, 3.6 * (1 - 0.5 * suave(0.65, 1, k)), qa + np.pi - 0.25, 1, k * 7 + j)
    brasas(L, t, 4, 10, 27, G, 0, cy, cae=-10, desde=0.1)
    L.limpia()
    L.contorno(G, 6)


# ---------------------------------------------------------------- lo que brota
@estampa("EstGuadanaBrota", amplia=2, nota="una hoz negra de filo blanco sale del piso como garra, brilla y se deshace en almas; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.03) / 0.2, 0, 1)) ** 2.4
    y0 = -46 * (1 - sube)
    X, Y = L.X, L.Y - y0
    # la hoja: una media luna de pie, panza a la izquierda, puntas a la derecha; el filo es el de adentro
    hoja, d = creciente(L, 3, 28 + y0, 28, np.radians(168), 0.6, 0.5)
    d = 1 - d
    vive = ruido(L.X * 0.2, L.Y * 0.15 - t * 5, 6) > suave(0.6, 1.02, t) * 1.05 - 0.03
    hoja &= vive & (L.Y > 0.5)
    negro(L, hoja, 3, 5)
    L.pon(hoja & (d < 0.5), 4, G)
    L.pon(hoja & (d < 0.36), 2, G)
    L.pon(hoja & (d < 0.22), 1, G)
    L.pon(hoja & (d < 0.1), 0, G)
    if 3 <= i <= 6:
        estrella(L, 14, 52 + y0, (7, 10, 8, 5)[i - 3], 2.2, 4, 0.0, 0, G, 0.3)
    # la lumbre del piso
    h = np.full((L.n, L.n), -1.0)
    f = np.sin(np.pi * np.clip(t * 1.25, 0, 1)) ** 0.5
    for x, a, w, s in ((-26, 13, 5, 0.3), (-17, 9, 4.4, 2.2), (-34, 8, 4, 4.0), (-8, 7, 4, 1.2)):
        h = np.maximum(h, lengua(L, t * 2, x, 0.5, a * f, w, s))
    if f > 0.1:
        L.pon(h > 0.02, 4, G)
        L.pon(h > 0.3, 3, G)
        L.pon(h > 0.6, 2, G)
    for j in range(3):
        k = (t - 0.5 - j * 0.08) / 0.5
        if 0 <= k < 1:
            alma(L, (-22, -4, 8)[j] + 3 * np.sin(k * 5 + j), (22, 38, 50)[j] + 12 * k, 3.2 * (1 - 0.5 * suave(0.6, 1, k)), -np.pi / 2, 1, k * 6)
    L.limpia()
    L.contorno(G, 6)


# ---------------------------------------------------------------- lo que envuelve, vuela y se queda
@estampa("EstGuadanaAura", modo="ciclo", n=48, amplia=2, nota="llamas negras de corazón violeta con almas que suben: van detrás del cuerpo")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((-12, 27, 6.5, 0.0), (12, 29, 6.5, 2.2), (-5, 37, 7, 4.4), (6, 35, 7, 1.1), (0, 44, 8, 3.3), (-17, 17, 4.6, 5.0), (17, 16, 4.6, 0.7)):
        h = np.maximum(h, lengua(L, t, x, 1.0 + 4.5 * (1 - (x / 20) ** 2), a - 3, w, s))
    m = h > 0.05
    v = sum(np.roll(np.roll(m.astype(int), dy, 0), dx, 1) for dy in (-1, 0, 1) for dx in (-1, 0, 1))
    m &= v >= 3
    negro(L, m, 2, 4)
    L.pon(m & (h > 0.78), 4, G)
    L.pon(m & (h > 0.9), 2, G)
    for j in range(3):
        k = (t + j / 3) % 1
        alma(L, (-15, 14, -2)[j] + 2 * np.sin(k * 6.28 + j), 8 + 34 * k, 2.6 * (1 - 0.4 * k), -np.pi / 2, 1, k * 6.28)
    L.contorno(G, 6)


@estampa("EstGuadanaBola", modo="ciclo", n=48, amplia=2, nota="la media luna errante: una hoja curva que gira entera (una vuelta por ciclo) y deja su arco de sombra")
def _(L, i, t):
    cy = L.n / 2
    a = -2 * np.pi * t
    r, ang = np.hypot(L.X, L.Y - cy), np.arctan2(L.Y - cy, L.X)
    # el arco de sombra que deja detrás
    atras = np.mod(ang - a - np.pi * 0.5, 2 * np.pi) / (2 * np.pi)
    rastro = (r > 16 + 6 * atras) & (r < 20.5 - 4 * atras) & (atras < 0.3)
    L.pon(rastro, 6, G)
    L.pon(rastro & (atras < 0.4) & (r > 17) & (r < 19.5), 4, G)
    si, d = creciente(L, 0, cy, 20.5, a, 0.62, 0.5)
    L.pon(si, 6, G)
    L.pon(si & (d < 0.82), 4, G)
    L.pon(si & (d < 0.64), 3, G)
    L.pon(si & (d < 0.46), 2, G)
    L.pon(si & (d < 0.28), 1, G)
    L.pon(si & (d < 0.12), 0, G)
    for j in range(3):
        q = a + np.pi + (j - 1) * 0.5
        cuadro(L, 9 * np.cos(q), cy + 9 * np.sin(q), 2.0 if j == 1 else 1.3, 1, G)
    L.contorno(G, 6)


@estampa("EstGuadanaQueda", modo="ciclo", n=24, amplia=4, nota="un alma que flota en su sitio")
def _(L, i, t):
    y = 14.5 + 1.2 * np.sin(t * 2 * np.pi)
    alma(L, 0.5 * np.sin(t * 2 * np.pi + 1), y, 5.2, -np.pi / 2, 1, t * 2 * np.pi)
    L.contorno(G, 6)


@estampa("EstGuadanaBocanada", n=32, amplia=4, nota="un alma que sale, sube y se deshace")
def _(L, i, t):
    k = suave(0, 0.3, t)
    r = 5.6 * (0.6 + 0.4 * k) * (1 - 0.55 * suave(0.6, 1, t))
    alma(L, 1.5 * np.sin(t * 7), 13 + 7 * t, r, -np.pi / 2, 1 if t < 0.7 else 2, t * 8)
    if t > 0.7:
        L.quita(ruido(L.X * 0.4, L.Y * 0.4, 3) < suave(0.7, 1.05, t) * 0.8)
    L.limpia(2)
    L.contorno(G, 6 if t < 0.8 else 5)


# ---------------------------------------------------------------- el piso
@estampa("EstGuadanaOnda", n=128, amplia=1, nota="el aro de jirones violetas que corre por el piso, visto desde arriba; hueco desde el principio")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 24.0)
    ancho = min(ancho, fuera * 0.42)  # hueco desde el primer cuadro
    lame = 6 * ruido(a * 3.2 + 9, t * 3 + 3, 3) + 3 * np.abs(np.sin(a * 9 + t * 4)) ** 2
    o = fuera - 5 + lame
    d = (o - r) / ancho
    roto = 0.5 + 0.5 * np.sin(a * 11 + 3 * np.sin(a * 3)) * np.sin(a * 5 + 1.3)
    si = (d > 0) & (d < 0.75 + 0.3 * ruido(a * 4, r * 0.08, 5)) & (roto > suave(0.5, 1.08, t))
    L.pon(si, 6, G)
    L.pon(si & (d < 0.66), 4, G)
    L.pon(si & (d < 0.46), 3, G)
    L.pon(si & (d < 0.28), 2 if t > 0.3 else 3, G)
    L.pon(si & (d < 0.13), 1 if t > 0.3 else 2, G)
    L.limpia()
    L.contorno(G, 6)


@estampa("EstGuadanaSello", modo="fija", n=128, amplia=4, nota="el círculo de la siega, hueco: dos aros finos, las fases de la luna alrededor y ocho hojas de guadaña hacia el centro; lo demás se ve el piso")
def _(L, i, t):
    cy = L.n / 2
    x, y = L.X, L.Y - cy
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, G)
    aro(55.5, 59, 5); aro(56.5, 58, 2)
    aro(40, 42.6, 5); aro(40.8, 41.8, 3)
    for j in range(8):  # las fases de la luna, entre los dos aros
        q = j / 8 * 2 * np.pi + np.pi / 8
        px, py = 49 * np.cos(q), cy + 49 * np.sin(q)
        d = np.hypot(L.X - px, L.Y - py)
        L.pon(d < 5.4, 5, G)
        fase = (j - 4) / 4.0  # de nueva a llena y de vuelta
        come = np.hypot(L.X - px - 7.2 * fase, L.Y - py)
        L.pon((d < 4.2) & (come > 4.2 if j != 4 else d < 4.2), 1 if j % 2 else 2, G)
    for j in range(8):  # ocho hojas de guadaña, con la punta hacia el centro
        q = j / 8 * 2 * np.pi
        si, d = creciente(L, 26 * np.cos(q) - 9 * np.sin(q), cy + 26 * np.sin(q) + 9 * np.cos(q), 15, q + np.pi * 0.55, 0.75, 0.5)
        si &= (r < 39.5) & (r > 8)
        L.pon(si, 5, G)
        L.pon(si & (d < 0.75), 3, G)
        L.pon(si & (d < 0.45), 2, G)
        L.pon(si & (d < 0.2), 0, G)
    aro(6.5, 9, 5); aro(7.2, 8.2, 2)


@estampa("EstGuadanaHuella", modo="fija", n=96, amplia=5, nota="el tajo quemado en el piso: una media luna delgada y larga con grietas violeta y dos más chicas paralelas; visto desde arriba")
def _(L, i, t):
    cy = L.n / 2
    x, y = L.X, L.Y - cy
    g = np.random.RandomState(3)
    for (dy, medio, grueso) in ((0, 42, 3.6), (-13, 27, 2.2), (12, 22, 1.9)):
        arco = np.hypot(x - 4, y - dy + 70)
        ancho = grueso * np.clip(1 - (np.abs(x) / medio) ** 2, 0, 1) ** 0.6
        c = np.abs(arco - 70)
        si = (np.abs(x) < medio)
        L.pon(si & (c < ancho + 2.2) & (ancho > 0.3), 6, G)
        L.pon(si & (c < ancho + 1.0) & (ancho > 0.3), 5, G)
        L.pon(si & (c < ancho), 4, G)
        L.pon(si & (c < ancho * 0.6), 3 if grueso < 3 else 2, G)
        if grueso > 3:
            L.pon(si & (c < ancho * 0.25) & (np.abs(x) < medio - 8), 0, G)
            for j in range(9):  # grietas que le salen a los lados
                x0 = g.uniform(-34, 34)
                y0 = cy + dy - 70 + np.sqrt(70 ** 2 - (x0 - 4) ** 2)
                s = 1 if j % 2 else -1
                largo = g.uniform(5, 11)
                p1 = (x0 + g.uniform(-4, 4), y0 + s * largo)
                linea(L, (x0, y0), p1, 1.6, 0.3, 5, G)
                linea(L, (x0, y0), ((x0 + p1[0]) / 2, (y0 + p1[1]) / 2), 0.9, 0.2, 3, G)


# ---------------------------------------------------------------- las figuras
def _segadora(L, y0, brazos, ojos, mece):
    """De frente: capucha en punta, manto negro en jirones, brazos que se abren y la guadaña en su mano (a la derecha de quien mira)."""
    X, Y = L.X, L.Y - y0
    m = np.zeros((L.n, L.n), bool)
    # manto
    q = np.clip((64 - Y) / 60, 0, 1)
    medio = 2.5 * np.sin(q * 3 + mece) * q
    ancho = 10 + 13 * q ** 0.8
    jiron = 5 * np.abs(np.sin(X * 0.42 + mece * 0.7)) + 3 * np.abs(np.sin(X * 0.9 + 1))
    m |= (np.abs(X - medio) < ancho) & (Y < 64) & (Y > 3 + jiron)
    # capucha: redonda con su punta caída
    m |= np.hypot(X, (Y - 72) * 0.9) < 12.5
    m |= (Y > 78) & (Y < 91) & (np.abs(X - 2.5 - (Y - 78) * 0.35) < 9 * (1 - (Y - 78) / 13) ** 0.8)
    m |= (np.abs(X) < 15 - (Y - 56) * 0.5) & (Y > 56) & (Y < 68)  # hombros
    # mangas
    manos = []
    for lado in (-1, 1):
        ang = np.radians(-68 + 88 * brazos)
        hx, hy = lado * (12 + 21 * np.cos(ang)), 60 + 21 * np.sin(ang) + (2 if lado > 0 else 0)
        sx, sy = lado * 11, 61
        vx, vy = hx - sx, hy - sy
        u = np.clip(((X - sx) * vx + (Y - sy) * vy) / (vx * vx + vy * vy), 0, 1)
        dist = np.hypot(X - sx - u * vx, Y - sy - u * vy)
        m |= dist < 4.2 + 3.2 * u
        cuelga = (u > 0.25) & (np.abs((X - sx) - u * vx) < 5) & (Y < sy + u * vy) & (Y > sy + u * vy - 13 * u - 3 * np.abs(np.sin(X * 0.8)))
        m |= cuelga
        manos.append((hx, hy))
    negro(L, m, 2, 3)
    # pliegues
    L.pon(m & (Y < 56) & (Y > 8) & (np.abs(np.sin((X - medio) * 0.33 + Y * 0.02)) > 0.985), 5, G)
    L.pon(m & (Y < 50) & (np.abs(X - medio) < 1.0), 4, G)
    L.pon(m & (Y < 58) & (Y > 6) & (np.abs(np.abs(X - medio) - ancho + 2.5) < 1.1), 5, G)
    # el hueco de la cara y los ojos
    cara = np.hypot(X * 1.05, (Y - 70.5) * 0.92) < 7.6
    L.pon(cara, 6, G)
    L.pon(cara & ~(np.hypot(X * 1.05, (Y - 70.5) * 0.92) < 6.5), 5, G)
    for lado in (-1, 1):
        e = (np.abs(X - lado * 3.1) < 1.7) & (np.abs(Y - 71 - 0.5 * lado * (X - lado * 3.1) * -1) < 1.2)
        L.pon(e, 4 - 4 * ojos, G)
        if ojos > 0.6:
            L.pon(_dil(e) & ~e & cara, 4, G)
    # manos de hueso
    for hx, hy in manos:
        cuadro(L, hx, hy + y0, 3.4, 1, G)
    # la guadaña: asta derecha y la hoja curva sobre la cabeza
    hx, hy = manos[1]
    incl = 0.12 - 0.1 * brazos
    a0, a1 = (hx - 36 * incl, hy + y0 - 36), (hx + 21 * incl, hy + y0 + 21)
    linea(L, a0, a1, 1.5, 1.5, 6, G)
    linea(L, a0, a1, 0.7, 0.7, 3, G)
    tx, ty = a1
    fuera = np.hypot(L.X - (tx - 10), L.Y - (ty - 40))
    dentro = np.hypot(L.X - (tx - 6), L.Y - (ty - 49))
    hoja = (fuera < 43) & (dentro > 46) & (L.X < tx + 1) & (L.X > tx - 36)
    d = np.clip((dentro - 46) / np.maximum((dentro - 46) + (43 - fuera), 1e-3), 0, 1)
    L.pon(_dil(hoja), 6, G)
    L.pon(hoja, 3, G)
    L.pon(hoja & (d < 0.6), 2, G)
    L.pon(hoja & (d < 0.36), 1, G)
    L.pon(hoja & (d < 0.16), 0, G)
    cuadro(L, hx, hy + y0, 3.4, 1, G)
    return m


@estampa("EstGuadanaSegadora", n=96, amplia=1, nota="la segadora encapuchada: sale de la bruma, abre los brazos, se le encienden los ojos y se deshace en almas; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.02) / 0.18, 0, 1)) ** 2.2
    brazos = float(suave(0.2, 0.46, t))
    ojos = float(suave(0.3, 0.45, t))
    flota = 2.0 * np.sin(t * 9) * (t > 0.2)
    y0 = -86 * (1 - sube) + 2 + flota
    _segadora(L, y0, brazos, ojos, t * 10)
    L.quita(L.Y < 1)
    if t > 0.8:
        f = suave(0.8, 1.0, t)
        L.quita(ruido(L.X * 0.22, L.Y * 0.16 - t * 6, 9) < f * 1.05)
    # la bruma del piso
    h = np.full((L.n, L.n), -1.0)
    fu = np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** 0.4
    for x, a, w, s in ((-30, 14, 6, 0.3), (-18, 10, 5.4, 2.2), (-6, 12, 5, 4.0), (8, 9, 5, 1.2), (20, 13, 5.6, 3.1), (32, 10, 5, 5.2), (-40, 8, 4.4, 0.9), (41, 7, 4.4, 2.9)):
        h = np.maximum(h, lengua(L, t * 3, x, 0.5, a * fu, w, s))
    if fu > 0.1:
        L.pon(h > 0.02, 5, G)
        L.pon(h > 0.25, 4, G)
        L.pon(h > 0.5, 3, G)
        L.pon(h > 0.75, 2, G)
    for j in range(6):  # almas a su alrededor
        k = (t - 0.3 - j * 0.07) / 0.6
        if j >= 3:
            k = (t - 0.74 - (j - 3) * 0.04) / 0.26
        if 0 <= k < 1:
            lado = 1 if j % 2 else -1
            x = lado * ((34, 40, 30, 12, 20, 4)[j] + 4 * np.sin(k * 6 + j))
            alma(L, x, (16, 30, 44, 40, 56, 70)[j] + 22 * k, 3.6 * (1 - 0.5 * suave(0.6, 1, k)), -np.pi / 2, 1, k * 7)
    L.limpia()
    L.contorno(G, 6)


@estampa("EstGuadanaLuna", modo="ciclo", n=96, amplia=1, nota="la luna encendida: disco lila y magenta con cráteres, su menguante negra a un lado y una corona que late; centrada; la segadora se recorta contra ella")
def _(L, i, t):
    cy = L.n / 2
    r, a = np.hypot(L.X, L.Y - cy), np.arctan2(L.Y - cy, L.X)
    R = 36
    w = 2 * np.pi * t
    velo = R + 3 + 4 * (0.5 + 0.5 * np.sin(a * 5 + w)) * (0.5 + 0.5 * np.sin(a * 3 - w + 1)) + 2 * (0.5 + 0.5 * np.sin(a * 9 - w * 2))
    L.pon(r < velo, 4, G)
    L.pon(r < R + (velo - R) * 0.5, 3, G)
    L.pon(r < R, 2, G)
    L.pon((r < R) & (np.hypot(L.X + 7, L.Y - cy - 8) < R * 0.78), 1, G)
    L.pon((r < R - 2) & (r > R - 5) & (np.cos(a - 2.3) > 0.55), 0, G)
    L.pon((r < R) & (r > R - 1.6), 3, G)
    for px, py, pr in ((-12, 14, 6), (-18, -10, 4.5), (2, -20, 4), (-2, 2, 3), (6, 20, 2.6), (-22, 3, 2.4)):
        d = np.hypot(L.X - px, L.Y - cy - py)
        L.pon((d < pr) & (r < R - 2), 2, G)
        L.pon((d < pr) & (np.hypot(L.X - px - 1, L.Y - cy - py + 1) > pr) & (r < R - 2), 3, G)
    sombra = (r < R) & (np.hypot(L.X + 13, L.Y - cy - 5) > R * 0.98)  # la menguante negra
    L.pon(sombra, 6, G)
    L.pon(sombra & (np.hypot(L.X + 13, L.Y - cy - 5) < R * 0.98 + 1.6), 4, G)
    for j in range(5):
        q = w + j / 5 * 2 * np.pi
        cuadro(L, 44.5 * np.cos(q), cy + 44.5 * np.sin(q), 2.4 if j % 2 else 1.6, 1, G)
    L.contorno(G, 6)
