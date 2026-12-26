# Estampas del rayo: centellas de corazón blanco, oro por dentro y violeta por fuera; nubes de tormenta y el león del trueno.
import numpy as np
from estampas_base import *

E, O = "Rayo", "Trueno"


def chispazo(L, puntos, w, claro=False, base=1.0, punta=0.0):
    """Un rayo entero, de esquinas filosas: orilla violeta, oro y corazón blanco. `w`: medio ancho en lo más grueso."""
    n = len(puntos)
    f = [base + (punta - base) * (k / (n - 1)) ** 1.25 for k in range(n)]
    f = [q * (1.0 if k % 2 == 0 else 0.84) for k, q in enumerate(f)]
    orilla = min(2.4, 0.9 + w * 0.22)
    tira(L, puntos, [w * q + orilla * min(1, q * 3 + 0.25) for q in f], 3, E)
    tira(L, puntos, [w * q for q in f], 1 if claro else 3, O)
    if not claro:
        tira(L, puntos, [w * q * 0.76 for q in f], 2, O)
    tira(L, puntos, [w * q * (0.72 if claro else 0.28) for q in f], 0, O)


def rama(L, a, ang, largo, w, sem, hijos=0, claro=False, base=1.0, quiebres=2, lado=1):
    """Un rayo desde `a` hacia `ang` que termina en punta; `hijos` = ramas que le salen; `lado` (1 o -1) = hacia dónde se dobla primero."""
    r = np.random.RandomState(sem)
    a = np.asarray(a, float)
    b = a + largo * np.array([np.cos(ang), np.sin(ang)])
    p = quebrado(a, b, quiebres, largo * 0.13 * lado, sem + 1)
    for h in range(hijos):
        q = p[1 + h % quiebres]
        s = ang + (1 if (h + sem) % 2 else -1) * r.uniform(0.5, 0.8)
        c = q + largo * r.uniform(0.32, 0.45) * np.array([np.cos(s), np.sin(s)])
        chispazo(L, quebrado(q, c, 1, largo * 0.06, sem + 5 + h), w * 0.42, claro)
    chispazo(L, p, w, claro, base)


@estampa("EstRayoEstalla", amplia=2, nota="descarga: once brazos quebrados de largos distintos, doblados unos a un lado y otros al otro (nunca todos igual), con ramas; cambia de camino y se rompe en rayitos")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, O, puntas=11)
    v = (i - 2) // 2  # cada dos cuadros los brazos cambian de camino
    muere = suave(0.42, 1.0, t)
    for b in bocanadas(3, 13, 15, 7.0):  # nube de tormenta detrás: sin ella el rayo no contrasta
        k = np.clip((t - b["nace"]) / 0.95, 0, 1)
        if 0 < k < 1:
            bola(L, x0 + b["x"] * (0.5 + 0.9 * k), y0 + b["y"] * (0.5 + 0.9 * k), b["r"] * (0.6 + 0.6 * suave(0, 0.3, k)) * (1 - 0.55 * suave(0.55, 1, k)), 3.3 + 1.8 * k, E, hueco=suave(0.4, 1, k))
    r = np.random.RandomState(40 + v)
    n, largos = 11, (31, 17, 25, 30, 15, 27, 20, 31, 16, 29, 22)
    lados = (1, -1, -1, 1, 1, -1, 1, -1, -1, 1, -1)
    for j in range(n):
        chico = largos[j] < 21
        if chico and r.uniform() < muere * 1.3:
            continue
        a = j / n * 2 * np.pi + 0.35 + r.uniform(-0.12, 0.12)
        l = largos[(j + v * 4) % n] * r.uniform(0.9, 1.03)
        chico = l < 21
        de = 17 * muere
        w = (3.6 if chico else 4.9) * (1 - 0.7 * muere)
        rama(L, (x0 + np.cos(a) * de, y0 + np.sin(a) * de), a, max(6, (l - de) * (1 - 0.25 * muere)), w, 100 + v * 20 + j, 0 if chico or muere > 0.5 else 1, claro=i <= 2,
             quiebres=2 if chico else 3, lado=lados[(j + v) % n])
    c = 1 - t / 0.55
    if c > 0:
        for g, tono, e in ((1.0, 2, O), (0.74, 0, O)):
            disco(L, x0, y0, (5 + 8 * c) * g, tono, e)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 5, 26, 32, O, x0, y0, cae=8)


@estampa("EstRayoCae", n=128, amplia=1, nota="el rayo entero que cae del cielo: baja, truena, repite por otro camino y se parte; abajo del cuadro es el piso")
def _(L, i, t):
    alto = L.n
    if i == 0:  # la guía: un hilo que va bajando
        return chispazo(L, quebrado((10, alto + 2), (0, 30), 6, 11, 3), 1.8, True, 1.0, 0.2)
    v = 0 if i <= 2 else 1 if i <= 4 else 2 if i <= 6 else 3
    w = {1: 9.0, 2: 7.0, 3: 4.2, 4: 6.4, 5: 5.0, 6: 4.0}.get(i, 3.4)
    r = np.random.RandomState(60 + v)
    p = quebrado((r.uniform(-14, 14), alto + 4), (0, 2), 7, 14, 11 + v * 7)
    if i <= 6:
        for h in range(5):  # ramas
            q = p[1 + h]
            baja = np.arctan2(*(np.array(p[2 + h]) - q)[::-1])
            fuera = 1 if q[0] > 0 else -1
            rama(L, q, baja + fuera * r.uniform(0.55, 0.85), r.uniform(24, 40), w * 0.42, 200 + v * 10 + h, 1, claro=i == 1)
        chispazo(L, p, w, i == 1, 1.0, 0.75)
    else:  # se parte en trozos que se apagan
        f = suave(0.40, 1.0, t)
        for j in range(len(p) - 1):
            a, b = np.array(p[j]), np.array(p[j + 1])
            m, d = (a + b) / 2, (b - a) / 2 * (1 - f) * 0.86
            m = m + (r.uniform(-9, 9) * f, -7 * f)
            if f < 0.94:
                tira(L, [m - d, m, m + d], [0.6, 3.4 * (1 - f) + 1.4, 0], 3 if f < 0.55 else 4, E)
                tira(L, [m - d, m, m + d], [0, 2.4 * (1 - f) + 0.3, 0], 1 if f < 0.4 else 2, O)
    # donde pega
    k = np.clip((t - 0.04) / 0.8, 0, 1)
    for b in bocanadas(8, 11, 26, 7.5):
        q = np.clip((t - 0.05 - b["nace"] * 0.5) / 0.85, 0, 1)
        if 0 < q < 1:
            bola(L, b["x"] * (0.6 + 0.9 * q), 4 + abs(b["y"]) * 0.22 + 5 * q, b["r"] * (0.6 + 0.6 * suave(0, 0.3, q)) * (1 - 0.6 * suave(0.5, 1, q)), 3.6 + 1.6 * q, E, hueco=suave(0.4, 1, q))
    if k < 0.7:
        g = np.random.RandomState(300 + i // 2)
        for j in range(7):
            a = np.radians(12 + 156 * j / 6 + g.uniform(-6, 6))
            l = (36 if j % 2 == 0 else 26) * g.uniform(0.85, 1.05) * (1 - k * 0.5)
            rama(L, (6 * np.cos(a), 1), a, l, 5.6 * (1 - k * 0.9), 400 + (i // 2) * 12 + j, 0, claro=i <= 2)
    c = 1 - k * 1.5
    if c > 0:
        for g_, tono, e in ((1.0, 3, E), (0.84, 2, O), (0.62, 0, O)):
            L.pon((L.X / 1.35) ** 2 + L.Y ** 2 < (15 * c * g_) ** 2, tono, e)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 5, 22, 44, O, 0, 8, cae=20, desde=0.05)


@estampa("EstRayoBrota", amplia=2, nota="corona de rayos que salta del piso; abajo del cuadro es el piso")
def _(L, i, t):
    v = i // 2
    r = np.random.RandomState(20 + v)
    crece = 1 - (1 - np.clip((t + 0.07) / 0.18, 0, 1)) ** 3
    muere = suave(0.55, 1.0, t)
    for b in bocanadas(6, 9, 18, 6.0):
        k = np.clip((t - b["nace"] * 0.5) / 0.9, 0, 1)
        if 0 < k < 1:
            bola(L, b["x"] * (0.7 + 0.5 * k), 3.5 + abs(b["y"]) * 0.25 + 7 * k, b["r"] * (0.6 + 0.5 * suave(0, 0.3, k)) * (1 - 0.6 * suave(0.5, 1, k)), 3.8 + 1.4 * k, E, hueco=suave(0.4, 1, k))
    for j, (a, l) in enumerate(((157, 21), (23, 21), (136, 33), (46, 34), (112, 47), (70, 49), (91, 61))):
        if j < 5 and r.uniform() < muere * 1.3:
            continue
        q = np.radians(a + r.uniform(-5, 5))
        de = 30 * muere
        x = (90 - a) * 0.12
        rama(L, (x + np.cos(q) * de, 1 + np.sin(q) * de), q, max(7, (l * crece - de) * r.uniform(0.88, 1.0)), (4.6 if j < 4 else 5.8) * (1 - 0.7 * muere), 500 + v * 14 + j, 0, claro=i <= 1, quiebres=2 if j < 4 else 3)
    c = 1 - t / 0.6
    if c > 0:
        for g, tono, e in ((1.0, 2, O), (0.7, 0, O)):
            L.pon((L.X / 1.6) ** 2 + (L.Y * 1.05) ** 2 < ((4 + 7 * c) * g) ** 2, tono, e)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 9, 12, 28, O, 0, 10, cae=14, desde=0.02)


@estampa("EstRayoAura", modo="ciclo", n=48, amplia=2, nota="lumbre violeta de púas con rayos que le trepan: lo que envuelve a quien junta el trueno")
def _(L, i, t):
    fase = 2 * np.pi * t
    s = np.random.RandomState(70 + i // 2)
    x0, y0 = 0.0, 17.0
    for tono, k, m in ((5, 1.0, 0), (4, 0.80, 1), (3, 0.58, 0)):  # púas que se inclinan hacia arriba
        for j in range(15):
            a = -0.5 + (j + 0.5 * m) / 14 * (np.pi + 1.0)
            l = (17 + 11 * max(0, np.sin(a)) ** 1.5 + (4 if (j + i // 2) % 2 else -2) + 1.5 * np.sin(fase + j)) * k
            pico(L, x0, y0, a, 0, l, 7.0 * k + 1, tono, E)
    disco(L, x0, y0 - 1, 11.5, 5, E)
    for lado in (-1, 1):  # rayos que le trepan a los lados
        x = lado * s.uniform(11, 14)
        chispazo(L, quebrado((x * 0.9, 1), (x * 0.75, 27 + s.uniform(0, 14)), 4, 4.5, 800 + (i // 2) * 2 + (lado > 0)), 1.7, base=1.0, punta=0.1)
    if i % 4 < 2:
        a = s.uniform(0.4, 2.7)
        rama(L, (np.cos(a) * 13, y0 + np.sin(a) * 15), a, 13, 1.8, 860 + i, 0)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)


@estampa("EstRayoQueda", modo="ciclo", n=24, amplia=4, nota="chispa que se queda brincando en el piso")
def _(L, i, t):
    v = i // 2
    s = np.random.RandomState(80 + v)
    disco(L, 0, 0.6, 7.5, 4, E, aplasta=0.24)  # el piso cargado
    for j, (x0, x1, alto) in enumerate(((-2.5, -6.5, 12), (2.5, 6.5, 15), (0, 0.5, 21))):  # tres rayitos que cambian de forma
        if j == v % 3 and v % 2:
            continue
        p = quebrado((x0, 0.5), (x1 + s.uniform(-1.5, 1.5), alto * s.uniform(0.75, 1.05)), 3, 5.0, 700 + v * 3 + j)
        f = np.linspace(1.0, 0.25, len(p))
        tira(L, p, [0.7 * q + 0.95 for q in f], 3, E)
        tira(L, p, [0.7 * q + 0.1 for q in f], 1 if j < 2 else 0, O)
    disco(L, 0, 0.8, 4.2, 1, O, aplasta=0.3)
    L.quita(L.Y < 1)
    L.contorno(E)
    for j in range(2):
        cuadro(L, s.uniform(-9, 9), s.uniform(8, 20), 1.6, 0, O)


@estampa("EstRayoBola", modo="ciclo", n=48, amplia=2, nota="bola de plasma con cola de rayos: la bola va abajo (la punta) y la cola arriba")
def _(L, i, t):
    y0, v = 14.0, i // 2
    s = np.random.RandomState(90 + v)
    for j, (dx, l, w) in enumerate(((-9, 24, 3.4), (9, 25, 3.4), (0, 33, 5.0))):  # la cola
        chispazo(L, quebrado((dx * 0.55, y0 + 2), (dx * 0.9 + s.uniform(-2, 2), y0 + l), 3, 4.6, 900 + v * 3 + j), w)
    for j in range(6):  # púas alrededor
        a = np.pi + 0.35 + j / 5 * (np.pi - 0.7) + s.uniform(-0.15, 0.15)
        rama(L, (0, y0), a, s.uniform(15, 18), 2.4, 1000 + v * 8 + j, 0, quiebres=1)
    r = 11.5 + 0.8 * np.sin(2 * np.pi * t * 2)
    disco(L, 0, y0, r, 4, E)
    disco(L, -0.8, y0 + 0.8, r * 0.84, 3, E)
    disco(L, 0, y0, r * 0.62, 2, O)
    disco(L, -0.6, y0 + 0.6, r * 0.42, 0, O)
    for j in range(2):  # arcos que le corren por encima
        a = s.uniform(0, 2 * np.pi)
        chispazo(L, [(np.cos(a + k * 0.5) * d, y0 + np.sin(a + k * 0.5) * d) for k, d in enumerate((8, 11.5, 8.5, 11))], 0.9, punta=0.6)
    L.quita(L.Y < 0.5)
    L.limpia()
    L.contorno(E)


@estampa("EstRayoOnda", n=128, amplia=1, nota="aro de rayos que corre por el piso, visto desde arriba")
def _(L, i, t):
    r, a, k, R, W = aro_que_corre(L, i, 17.0)
    muere = suave(0.5, 1.0, t)
    for capa, (n, amp, w) in enumerate(((30, 0.50, 0.62), (22, 0.62, 1.0))):  # dos aros en zigzag que se cruzan
        s = np.random.RandomState(1000 + (i // 2) * 2 + capa)
        d = s.uniform(0.45, 1, n) * np.where(np.arange(n) % 2, -1, 1)
        d = np.append(d, d[0])
        vivo = s.uniform(0, 1, n) > muere * 1.05
        u = (a / (2 * np.pi) * n + s.uniform(0, 1)) % n
        j = np.floor(u).astype(int) % n
        f = u % 1
        g = np.abs(r - (R - (1 - capa) * W * 0.5 + W * amp * (d[j] * (1 - f) + d[j + 1] * f)))
        ancho = (W * 0.20 + 1.0) * w
        for q, tono, e in ((1.0, None, None), (0.0, 3, O), (-0.22, 2, O), (-0.68, 0, O)):
            if tono is None:
                L.pon((g < ancho * 1.25 + 1.8) & vivo[j], 3 if capa else 4, E)
            else:
                L.pon((g < ancho * (1 + q) * 1.15) & vivo[j], tono, e)
    s = np.random.RandomState(1200 + i // 2)
    if muere < 0.6:
        for j in range(11):  # púas hacia afuera
            q = (j + s.uniform(-0.3, 0.3)) / 11 * 2 * np.pi
            l = min(W * s.uniform(0.9, 1.5), 62 - R)
            if l > 5:
                rama(L, (np.cos(q) * R, L.n / 2 + np.sin(q) * R), q, l, max(1.0, W * 0.16), 1300 + (i // 2) * 20 + j, 0, quiebres=1)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 4, 24, 60, O, 0, L.n / 2, cae=0)


@estampa("EstRayoSello", modo="fija", n=128, amplia=4, nota="el sello del trueno: una nube con tres rayos entre dos aros con símbolos de las ruinas, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono, e=E):
        L.pon((r >= r0) & (r <= r1), tono, e)
    for j in range(16):  # dientes de rayo por fuera
        q = j / 16 * 2 * np.pi
        c, s = np.cos(q), np.sin(q)
        p = [(c * d - s * z, L.n / 2 + s * d + c * z) for d, z in ((56, -2.5), (59.8, 1.6), (59.2, -1.6), (63.2, 2))]
        tira(L, p, [1.9, 1.7, 1.7, 0.3], 4, E)
        tira(L, p, [0.9, 0.8, 0.8, 0], 2, O)
    aro(55, 57, 4); aro(53.4, 55, 2, O); aro(52, 53.4, 5)
    aro(37.6, 38.8, 5); aro(36.0, 37.6, 2, O); aro(34.2, 36.0, 4)
    for j in range(7):  # siete rayas entre los aros: con cuatro u ocho se arma una cruz
        q = np.pi / 2 + (j + 0.5) / 7 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 45.4, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.35 + 3.5).astype(int), np.floor(u / 1.35 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(1, 4, 7, 2, 0, 3, 6)[j]][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 3, E)
        c = np.pi / 2 + j / 7 * 2 * np.pi
        for w, tono, e in ((1.4, 4, E), (0.6, 3, O)):
            linea(L, (np.cos(c) * 38, L.n / 2 + np.sin(c) * 38), (np.cos(c) * 53, L.n / 2 + np.sin(c) * 53), w, w, tono, e)
    for j in range(9):  # rayitos del aro hacia el centro
        q = (j + 0.5) / 9 * 2 * np.pi - np.pi / 2
        c = np.array((np.cos(q), np.sin(q)))
        chispazo(L, quebrado((0, L.n / 2) + c * 34, (0, L.n / 2) + c * 26, 2, 2.2, 40 + j), 0.7)

    def gorda(m, k):
        s = np.zeros_like(m)
        for dy in range(-k, k + 1):
            for dx in range(-k, k + 1):
                if dx * dx + dy * dy <= k * k + 1:
                    s |= np.roll(np.roll(m, dy, 0), dx, 1)
        return s
    # la nube de tormenta y sus tres rayos (uno solo dentro de un aro es un símbolo de odio)
    nube = np.zeros_like(r, bool)
    for cx, cy, q in ((-8.5, 8.6, 6.2), (0.5, 12, 8.6), (9.5, 8.4, 5.8)):
        nube |= np.hypot(x - cx, y - cy) < q
    nube = (nube | ((np.abs(x) < 13) & (y < 8))) & (y > 3.6)
    L.pon(gorda(nube, 2), 5, E)
    L.pon(nube, 4, E)
    L.pon(nube & (np.roll(np.roll(nube, 3, 0), -3, 1)), 3, E)
    for cx, cy, q in ((-9, 9.4, 4.6), (-0.5, 13.2, 6.4), (8.8, 9.4, 4.0)):
        L.pon(nube & (np.hypot(x - cx, y - cy) < q), 2, E)
        L.pon(nube & (np.hypot(x - cx + 1.2, y - cy - 1.2) < q * 0.52), 1, E)
    for cx, largo, g in ((-9.0, 13, 0.9), (0.8, 22, 1.25), (10.0, 16, 1.0)):
        zig = [(cx + a * g, 2.6 - b * largo) for a, b in ((1.4, 0), (-3.4, 0.54), (-0.6, 0.54), (-2.4, 1), (3.4, 0.4), (0.8, 0.4), (3.6, 0))]
        dentro = np.zeros_like(r, bool)
        for k in range(len(zig)):
            (xa, ya), (xb, yb) = zig[k], zig[(k + 1) % len(zig)]
            dentro ^= ((ya > y) != (yb > y)) & (x < (xb - xa) * (y - ya) / (yb - ya + 1e-9) + xa)
        L.pon(gorda(dentro, 1), 4, E)
        L.pon(dentro, 1, O)
        L.pon(dentro & ~np.roll(dentro, -1, 1), 2, O)
    L.contorno(E, 6)


@estampa("EstRayoHuella", modo="fija", n=96, amplia=5, nota="la marca que deja un rayo: un árbol de quemadura encendida, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    m = ruido(x * 0.16 + 9, y * 0.16, 5)
    orilla = 20 + 13 * ruido(np.cos(a) * 2.6 + 5, np.sin(a) * 2.6 + 5, 1)
    trama = (np.floor(L.X) + np.floor(L.Y)) % 2 == 0
    L.pon((r < orilla + 5) & trama, 5, E)
    L.pon(r < orilla, 5, E)
    L.pon((r < orilla * 0.75) & (m > 0.5), 4, E)
    g = np.random.RandomState(16)
    pend = []

    def crece(p, ang, largo, w, prof):
        q = np.array(p, float)
        pasos = max(2, int(largo / 6))
        for k in range(pasos):
            sig = q + (largo / pasos) * np.array((np.cos(ang), np.sin(ang)))
            f = 1 - 0.55 * k / pasos
            pend.append((q.copy(), sig.copy(), w * f))
            if prof and k > 0 and g.uniform() < 0.62:
                crece(sig, ang + g.choice((-1, 1)) * g.uniform(0.6, 1.0), largo * g.uniform(0.35, 0.55), w * 0.6, prof - 1)
            q, ang = sig, ang + g.uniform(-0.5, 0.5)
    for j in range(7):
        crece((0, L.n / 2), j / 7 * 2 * np.pi + g.uniform(-0.2, 0.2), g.uniform(30, 40), 2.1, 2)
    for p, q, w in pend:
        linea(L, p, q, w + 1.1, w + 0.9, 3, E)
    for p, q, w in pend:
        linea(L, p, q, w * 0.8, w * 0.7, 2, O)
    for p, q, w in pend:
        if w > 1.5:
            linea(L, p, q, w * 0.40, w * 0.34, 0, O)
    disco(L, 0, L.n / 2, 6.5, 2, O)
    disco(L, 0, L.n / 2, 4, 0, O)
    L.contorno(E, 5)


@estampa("EstRayoBocanada", n=32, amplia=4, nota="una bocanada de nube cargada, con chispas")
def _(L, i, t):
    y0 = L.n * 0.5
    humo(L, t, 17, y0, [(1, E, 2.2, 5.0)], n=6, radio=5.2, abre=7.6, sube=3.0)
    if t < 0.55:
        s = np.random.RandomState(1500 + i // 2)
        for j in range(3):
            a = j / 3 * 2 * np.pi + s.uniform(-0.6, 0.6)
            rama(L, (0, y0), a, s.uniform(13, 15.5), 2.0 * (1 - t), 1600 + (i // 2) * 3 + j, 0, claro=t < 0.2, quiebres=2)
    if t < 0.25:
        disco(L, 0, y0, 6 * (1 - t * 2.4), 0, O)
    L.limpia()
    L.contorno(E)


@estampa("EstRayoEstela", n=32, amplia=4, nota="un rayito suelto que se achica: la cola de lo que vuela")
def _(L, i, t):
    y0, q = L.n / 2, (1 - t) ** 0.7
    v = i // 2
    s = np.random.RandomState(1700 + v)
    a = s.uniform(-0.5, 0.5) + (0.8 if v % 2 else -0.8)
    d = np.array((np.cos(a), np.sin(a))) * 14 * q
    c = np.array((0, y0))
    p = quebrado(c - d, c + d, 2, 7 * q, 1800 + v)
    f = [0.0, 1.0, 1.0, 0.0]
    w = 2.7 * q + 0.3
    tira(L, p, [w * k + 1.5 for k in f], 3, E)
    tira(L, p, [w * k + 0.3 for k in f], 2, O)
    tira(L, p, [w * k * 0.5 for k in f], 0, O)
    L.contorno(E, 5 if t < 0.8 else 6)


@estampa("EstRayoNube", modo="ciclo", n=96, amplia=1, nota="nube de tormenta que se ilumina por dentro; el centro del cuadro es su panza")
def _(L, i, t):
    fase = 2 * np.pi * t
    luz = {2: 2, 3: 1, 9: 1, 10: 2, 11: 1}.get(i, 0)  # relampaguea dos veces por vuelta
    foco = -16 if i < 6 else 14  # de qué lado se enciende
    bultos = [(-30, 46, 11), (30, 47, 11), (-18, 52, 14), (18, 53, 14), (0, 57, 16), (-38, 41, 7), (38, 42, 7), (-9, 47, 13), (10, 46, 13), (-24, 43, 9), (25, 43, 9),
              (-14, 40, 8), (4, 38, 9), (20, 40, 7), (-28, 40, 6)]
    for n, (x, y, g) in enumerate(bultos):
        cerca = max(0.0, 1 - abs(x - foco) / 26) * luz
        hondo = 5.1 if n >= 11 else 4.3
        bola(L, x + 1.2 * np.sin(fase + x), y + 0.8 * np.cos(fase + y), g, hondo - cerca * 1.6, E, volumen=1.5)
    if luz:
        for dx, dy, g in ((0, 47, 7), (9, 43, 5), (-8, 42, 4)):
            bola(L, foco + dx, dy, g * (0.7 + 0.25 * luz), 2.2 - 0.6 * luz, O, volumen=1.4)
    s = np.random.RandomState(1900 + i // 2)
    for j in range(3):  # rayos que le cuelgan
        x = (j - 1) * 20 + s.uniform(-7, 7)
        rama(L, (x, 38), np.radians(-90 + s.uniform(-25, 25)), s.uniform(16, 32), 2.6, 2000 + (i // 2) * 5 + j, 0, quiebres=3)
    L.limpia()
    L.contorno(E)


def leon(L, x0, y0, k, boca, i):
    """El león de frente. k: tamaño; boca 0..1: qué tan abierta."""
    X0, Y0 = L.X, L.Y
    L.X, L.Y = (X0 - x0) / k, (Y0 - y0) / k  # se pinta en sus medidas: el centro de la cara es (0, 0)
    izq = L.X < 0
    X = np.abs(L.X)
    s = np.random.RandomState(2100 + i // 2)
    for capa, (n, r0, r1, w) in enumerate(((17, 12, 47, 6.4), (17, 12, 40, 5.4), (15, 11, 31, 4.2))):  # la melena: tres coronas de rayos
        for j in range(n):
            a = np.pi / 2 + (j + 0.5 * (capa % 2)) / n * 2 * np.pi
            l = r1 * s.uniform(0.88, 1.04) * (0.86 + 0.14 * boca) * (1 - 0.10 * (np.sin(a) < -0.5))
            u = np.array((np.cos(a), np.sin(a)))
            p = quebrado(u * r0, u * l, 2, 3.6, 2200 + capa * 300 + (i // 2) * 40 + j)
            if capa == 0:
                tira(L, p, [w, w * 0.9, w * 0.62, 0], 5, E)
                tira(L, p, [w * 0.6, w * 0.5, w * 0.34, 0], 4, E)
            elif capa == 1:
                tira(L, p, [w, w * 0.9, w * 0.6, 0], 4, E)
                tira(L, p, [w * 0.66, w * 0.56, w * 0.36, 0], 3, E)
                tira(L, p, [w * 0.26, w * 0.24, w * 0.16, 0], 1, E)
            else:
                chispazo(L, p, w * 0.7)
    baja = -9 * boca
    for lado in (-1, 1):  # orejas
        disco(L, lado * 15.5, 17.5, 6.0, 4, O)
        disco(L, lado * 15.3, 17.0, 3.6, 5, O)
    # la quijada
    w = np.interp(L.Y, [baja - 26, baja - 23, baja - 17, baja - 10], [3, 7.5, 10, 11.5])
    L.pon((L.Y > baja - 26) & (L.Y < -6) & (X < w), np.where(izq, 3, 4), O)
    for lado, q in ((0, -np.pi / 2), (-4, -np.pi / 2 - 0.25), (4, -np.pi / 2 + 0.25)):  # barba
        pico(L, lado, baja - 22, q, 0, 11, 3.0, 3 if lado <= 0 else 4, O)
        pico(L, lado, baja - 21, q, 0, 7, 1.6, 1 if lado <= 0 else 2, O)
    # la cara
    w = np.interp(L.Y, [-14, -9, -3, 3, 9, 15, 20, 22], [9.5, 12.5, 14.5, 16.5, 17, 14, 8, 4])
    cara = (L.Y > -14) & (L.Y < 22) & (X < w)
    L.pon((L.Y > -15) & (L.Y < 23) & (X < w + 1.3), 5, O)
    L.pon(cara, np.where(izq, 2, 3) + 1.0 * (X > w - 2.6), O)
    L.pon(cara & (L.Y > 11) & (np.abs(X - 3.2 - (L.Y - 11) * 0.35) < 1.3), 4, O)  # rayas de la frente
    # la boca
    if boca > 0.05:
        cav = ((X / 8.8) ** 2 + ((L.Y - (-12.5 + baja * 0.5)) / (3.0 - baja * 0.72)) ** 2) < 1
        L.pon(cav, 6, O)
        L.pon(cav & (L.Y < baja - 9.5), 5, E)
        L.pon(cav & ((X / 5.4) ** 2 + ((L.Y - (baja - 14.5)) / 5.0) ** 2 < 1), 4, O)  # lengua
        for lado in (-1, 1):
            pico(L, lado * 5.6, -9.5, -np.pi / 2, 0, 3 + 7.5 * boca, 2.0, 0, O)
            pico(L, lado * 4.6, baja - 17.5, np.pi / 2, 0, 2 + 4.5 * boca, 1.5, 1, O)
    else:
        L.pon((np.abs(L.Y + 13 - 0.10 * X * X * 0.5) < 0.8) & (X < 8), 6, O)
    for lado in (-1, 1):  # los cachetes del hocico
        bola(L, lado * 5.4, -7.6, 6.4, 1.8 if lado < 0 else 2.4, O, volumen=1.2)
        for q in ((8.0, -7), (5.6, -9.4), (9.6, -9.2)):
            L.pon((np.abs(L.X - lado * q[0]) < 0.6) & (np.abs(L.Y - q[1]) < 0.6), 5, O)
    lomo = np.interp(L.Y, [-4, 2, 9, 16], [4.6, 3.4, 3.6, 5.4])
    L.pon((L.Y > -4) & (L.Y < 17) & (X < lomo), np.where(L.X < 1.0, 0.7, 2.0), O)
    L.pon((L.Y > -6.8) & (L.Y < -1.2) & (X < 5.6 + (L.Y + 1.2) * 0.8), 5, O)  # nariz
    L.pon((L.Y > -3.2) & (L.Y < -1.8) & (X < 3.6) & izq, 4, O)
    # ojos bajo el ceño
    ojo = (L.Y - 6.0) - (X - 9.0) * 0.5
    L.pon((X > 4.0) & (X < 14.6) & (ojo < 3.4) & (ojo > -2.8), 6, O)
    L.pon((X > 5.4) & (X < 13.4) & (ojo < 1.2) & (ojo > -1.6), 2, E)
    L.pon((X > 6.4) & (X < 12.0) & (ojo < 0.8) & (ojo > -1.1), 0, E)
    L.pon((X > 3.6) & (X < 15.6) & (ojo >= 1.4) & (ojo < 4.2), 4, O)
    L.pon((X > 3.6) & (X < 15.6) & (ojo >= 2.8) & (ojo < 4.2), 1, O)
    L.X, L.Y = X0, Y0


@estampa("EstRayoLeon", n=96, amplia=1, nota="el león del trueno: sale del fogonazo, ruge con la melena de rayos y se parte en chispas; abajo del cuadro es el piso")
def _(L, i, t):
    x0, y0 = 0.0, 50.0
    if i == 0:
        for g, tono, e in ((1.0, 3, E), (0.86, 1, O), (0.72, 0, O)):
            estrella(L, x0, y0, 46 * g, 10 * g, 12, 0.13, tono, e, 0.4)
            disco(L, x0, y0, 24 * g, tono, e)
        return L.contorno(E)
    sale = 1 - (1 - np.clip((t + 0.02) / 0.2, 0, 1)) ** 2
    boca = suave(0.20, 0.34, t) * (1 - 0.25 * suave(0.62, 0.74, t))
    rompe = suave(0.74, 1.0, t)
    tiembla = (1.0 if i % 2 else -1.0) if 0.3 < t < 0.7 else 0.0
    leon(L, x0 + tiembla, y0 + 1.5 * boca, 0.62 + 0.40 * sale, boca, i)
    if i == 1:
        L.tono[L.tono >= 0] = np.maximum(0, L.tono[L.tono >= 0] - 3)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, x0, y0, 5, 70, 28, 12)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 14, 26, 50, O, x0, y0, cae=8, desde=0.06)


@estampa("EstRayoTajo", amplia=2, nota="el tajo del trueno: media luna de oro con filo blanco y orilla violeta de la que saltan rayos; visto por la espalda")
def _(L, i, t):
    def orilla(atras, t):
        a = (np.abs(((atras * 8 + t * 1.6) % 1) - 0.5) * 2) ** 2.6
        b = (np.abs(((atras * 3.1 - t * 0.7) % 1) - 0.5) * 2) ** 2
        return np.clip(0.75 * a + 0.5 * b, 0, 1)

    M = medialuna(L, t, orilla, 0.52)
    si, d, s = M["si"], M["d"], M["s"]
    g = np.random.RandomState(17 + i // 2)
    if 0.04 < t < 0.75:  # rayos que le saltan hacia afuera
        for j in range(5):
            q = g.uniform(max(0.05, M["cabeza"] - 0.7), max(0.1, M["cabeza"] - 0.05))
            x, y = M["punta"](q, 1.08)
            rama(L, (x, y), np.arctan2(y - 24, x) + g.uniform(-0.5, 0.5), g.uniform(11, 18) * (1 - 0.5 * t), 1.5, 40 + j + i, hijos=1, claro=True)
    L.pon(si, 3, E)
    L.pon(si & (d < 0.72), 3, O)
    L.pon(si & (d < 0.5), 2, O)
    L.pon(si & (d < 0.3), 1, O)
    L.pon(si & (d < 0.13) & (s > 0.25), 0, O)
    if 1 <= i <= 4:
        x, y = M["punta"](M["cabeza"], 0.93)
        estrella(L, x, y, (9, 12, 10, 6)[i - 1], 2.4, 4, 0.0, 0, O)
