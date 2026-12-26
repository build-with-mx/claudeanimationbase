# Estampas del hielo: cristales tallados que brotan, revientan y se quiebran, escarcha, copos, la ventisca y el ciervo de escarcha.
import numpy as np
from estampas_base import *

E = "Hielo"
_cristal = cristal


def cristal(L, x, y, ang, largo, ancho, escala, tonos=(0, 2, 3, 4), hombro=0.7):  # de azul vivo: con mucho blanco se lava
    _cristal(L, x, y, ang, largo, ancho, escala, tonos, hombro)


def racimo(L, x, y, lista, k=1.0, abre=0.10):
    """Varios cristales desde el mismo pie: (ángulo en grados, largo, ancho); los primeros quedan atrás."""
    for a, l, w in lista:
        cristal(L, x + (90 - a) * abre, y, np.radians(a), l * k, w * min(1, 0.4 + k * 0.6), E)


def copo(L, x, y, g, giro, tono):
    """Un copo de seis brazos con ramas."""
    for j in range(6):
        q = giro + j * np.pi / 3
        dx, dy = np.cos(q), np.sin(q)
        linea(L, (x, y), (x + dx * g, y + dy * g), max(0.6, g * 0.09), 0.5, tono, E)
        for s in (-1, 1):
            b = (x + dx * g * 0.55, y + dy * g * 0.55)
            linea(L, b, (b[0] + np.cos(q + s * 1.0) * g * 0.34, b[1] + np.sin(q + s * 1.0) * g * 0.34), 0.6, 0.5, tono, E)


@estampa("EstHieloEstalla", amplia=2, nota="reventón de cristales: salen de golpe hacia todos lados, brillan un instante y se quiebran")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, E, puntas=8)
    r = np.random.RandomState(5)
    crece = 1 - (1 - np.clip((t - 0.02) / 0.2, 0, 1)) ** 3
    rompe = suave(0.46, 1.0, t)
    chicos = [(j * 45 + 22 + r.uniform(-9, 9), r.uniform(13, 20), r.uniform(3.4, 4.6)) for j in range(8)]
    grandes = [(j * 45 + r.uniform(-8, 8), (30, 24)[j % 2] + r.uniform(-2, 1.5), r.uniform(4.6, 5.8)) for j in range(8)]
    for a, l, w in chicos + grandes:
        q = np.radians(a)
        cristal(L, x0 + 2.5 * np.cos(q), y0 + 2.5 * np.sin(q), q, (l - 2.5) * crece, w, E)
    if t < 0.42:
        c = 1 - t / 0.42
        disco(L, x0, y0, 5 + 9 * c, 1, E)
        disco(L, x0, y0, 3 + 7.5 * c, 0, E)
    else:
        disco(L, x0, y0, 4.5, 1, E)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        for b in bocanadas(9, 11, 21, 5.5):  # la escarcha que queda flotando
            k = np.clip((t - 0.46 - b["nace"] * 0.5) / 0.52, 0, 1)
            if 0 < k < 1:
                bola(L, x0 + b["x"] * (0.7 + 0.6 * k), y0 + b["y"] * (0.7 + 0.6 * k) - 5 * k, b["r"] * (0.5 + 0.6 * suave(0, 0.3, k)) * (1 - 0.7 * suave(0.5, 1, k)), 1.2 + 3.0 * k, E, hueco=suave(0.35, 1, k))
        en_pedazos(L, antes, rompe, x0, y0, 7, 40, 20, 20)
    L.limpia()
    L.contorno(E)
    if 0.12 < t < 0.6:  # destellos en las puntas
        for j, (a, l, w) in enumerate(grandes[1::3]):
            q, k = np.radians(a), (t * 4 + j * 0.4) % 1
            if k < 0.45:
                estrella(L, x0 + np.cos(q) * l * 0.86, y0 + np.sin(q) * l * 0.86, 1 + 6 * np.sin(k / 0.45 * np.pi), 1.2, 4, 0, 0, E)
    brasas(L, t, 5, 20, 32, E, x0, y0, cae=9)


BROTA = [(136, 30, 5.0), (44, 31, 5.0), (112, 44, 6.6), (66, 46, 6.6), (155, 20, 4.4), (25, 21, 4.4), (90, 61, 8.6), (123, 25, 5.0), (58, 24, 5.0), (100, 20, 4.4), (78, 17, 4.0)]


@estampa("EstHieloBrota", amplia=2, nota="racimo de cristales gigantes que sale del piso y se quiebra; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.05) / 0.2, 0, 1)) ** 3
    rompe = suave(0.66, 1.0, t)
    for j, (a, l, w) in enumerate(BROTA):
        f = np.clip(sube * 1.25 - 0.03 * j, 0, 1)
        if f > 0.02:
            cristal(L, (90 - a) * 0.12, 0.5, np.radians(a), l * f, w * (0.5 + 0.5 * f), E, tonos=(0, 0, 0, 1) if i == 0 else (0, 1, 2, 3) if i == 1 else (0, 2, 3, 4))
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 14, 3, 40, 18, 34)
    for b in bocanadas(4, 9, 21, 5.4):  # la escarcha del pie
        k = np.clip((t - b["nace"] * 0.6) / 0.9, 0, 1)
        if 0 < k < 1:
            bola(L, b["x"] * (0.7 + 0.6 * k), 3 + abs(b["y"]) * 0.14 + 3 * k, b["r"] * (0.45 + 0.7 * suave(0, 0.3, k)) * (1 - 0.6 * suave(0.55, 1, k)), 0.9 + 2.8 * k, E, hueco=suave(0.5, 1, k))
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    if 0.2 < t < 0.68:
        for j, (x, y) in enumerate(((0.5, 57), (-15, 38), (18, 40))):
            k = (t * 4 + j * 0.37) % 1
            if k < 0.45:
                estrella(L, x, y, 1 + 6 * np.sin(k / 0.45 * np.pi), 1.3, 4, 0, 0, E)
    brasas(L, t, 9, 12, 24, E, 0, 16, cae=6, desde=0.02)


@estampa("EstHieloAura", modo="ciclo", n=48, amplia=2, nota="corona de cristales que respira detrás del cuerpo, con frío que sube")
def _(L, i, t):
    fase = 2 * np.pi * t
    x0, y0 = 0.0, 17.0
    for j in range(9):  # vaho frío por fuera
        k = (t + j * 0.37) % 1
        q = j / 9 * 2 * np.pi + 0.4
        bola(L, x0 + np.cos(q) * (13 + 4 * k), y0 + np.sin(q) * 9 + 15 * k, 4.6 * np.sin(np.pi * k) ** 0.6, 2.2 + 2.2 * k, E, hueco=suave(0.45, 1, k))
    for capa, n, l0, w, giro in ((0, 9, 26, 3.4, 0.0), (1, 8, 17, 3.0, 0.5)):
        for j in range(n):
            a = np.radians(-22 + 224 * (j + giro) / (n - 1 + giro * 2))
            alto = 1.0 + 0.10 * np.sin(fase + j * 2.1)
            largo = l0 * alto * (0.72 + 0.28 * np.sin(np.clip(a, 0, np.pi)))
            cristal(L, x0 + 6 * np.cos(a), y0 + 6 * np.sin(a), a, largo - 4, w, E, tonos=(0, 2, 3, 4) if capa else (1, 3, 4, 5))
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    for j in range(4):
        k = (t * 2 + j * 0.25) % 1
        a = np.radians(20 + 47 * j)
        if k < 0.5:
            estrella(L, x0 + 26 * np.cos(a), y0 + 24 * np.sin(a), 1 + 4.5 * np.sin(k * 2 * np.pi), 1.1, 4, 0, 0, E)


@estampa("EstHieloQueda", modo="ciclo", n=24, amplia=4, nota="racimito de cristal que se queda en el piso, con su destello")
def _(L, i, t):
    disco(L, 0, 0.6, 9.5, 2, E, aplasta=0.24)  # la escarcha del piso
    disco(L, -1, 0.9, 6.0, 0, E, aplasta=0.24)
    racimo(L, 1, 0.5, [(143, 9.5, 2.0), (28, 10.5, 2.2), (104, 21, 3.5), (62, 15, 2.8)], abre=0.04)
    L.quita(L.Y < 1)
    L.contorno(E)
    for d, x, y in ((0.0, -3, 19), (0.5, 7, 12)):
        k = (t + d) % 1
        if k < 0.3:
            estrella(L, x, y, 1 + 4 * np.sin(k / 0.3 * np.pi), 1.0, 4, np.pi / 4, 0, E)


@estampa("EstHieloBola", modo="ciclo", n=48, amplia=2, nota="cometa de hielo: el cristal grande apunta hacia abajo y arrastra cintas de escarcha")
def _(L, i, t):
    fase = 2 * np.pi * t
    x0, y0 = 0.0, 5.0
    for j, (abre, largo, w) in enumerate(((-9, 25, 3.0), (9, 26, 3.0), (0, 33, 4.2))):  # las cintas de atrás
        for g, tono in ((1.0, 3), (0.62, 2), (0.3, 0)):
            s = np.clip((L.Y - y0 - 13) / largo, 0, 1)
            cx = abre * s ** 0.8 + 2.4 * np.sin(s * 5.5 - fase * 2 + j * 2.1) * s
            L.pon((L.Y > y0 + 13) & (s < 0.55 + 0.45 * g) & (np.abs(L.X - cx) < w * g * (1 - s) ** 0.7 + 0.3), tono, E)
    for j in range(3):  # astillas que giran a su alrededor
        q = fase + j * 2 * np.pi / 3
        if np.sin(q) < 0:
            cristal(L, 11.5 * np.cos(q), y0 + 24 + 3 * np.sin(q), -np.pi / 2, 12, 2.4, E, tonos=(2, 3, 4, 5))
    cristal(L, x0, y0 + 13, np.pi / 2, 18, 7.6, E, hombro=0.05)
    cristal(L, x0, y0 + 14, -np.pi / 2, 18, 7.6, E, hombro=0.05)
    for j in range(3):
        q = fase + j * 2 * np.pi / 3
        if np.sin(q) >= 0:
            cristal(L, 11.5 * np.cos(q), y0 + 22 - 3 * np.sin(q), -np.pi / 2, 14, 2.8, E)
    L.limpia()
    L.contorno(E)
    k = (t * 2) % 1
    if k < 0.5:
        estrella(L, -3, y0 + 15, 2 + 8 * np.sin(k * 2 * np.pi), 1.5, 4, 0, 0, E)


@estampa("EstHieloOnda", n=128, amplia=1, nota="aro de cristales que corre por el piso, visto desde arriba")
def _(L, i, t):
    r, a, k, R, W = aro_que_corre(L, i, 24.0)
    n = 30
    g = np.random.RandomState(8)
    alto = g.uniform(0.45, 1.15, n)
    u = (a / (2 * np.pi) * n) % n
    j = np.floor(u).astype(int) % n
    f = (u % 1) * 2 - 1
    diente = np.clip(1 - np.abs(f), 0, 1)
    fuera = R + W * (0.08 + 0.72 * alto[j] * diente)
    dentro = R - W * (0.34 + 0.16 * diente)
    si = (r < fuera) & (r > dentro)
    q = (r - dentro) / np.maximum(fuera - dentro, 1e-3)
    if t > 0.5:
        si &= ruido(L.X * 0.12, L.Y * 0.12, 3) > suave(0.5, 1.05, t) * 0.9
    L.pon(si, np.where(q < 0.16, 1, np.where(q < 0.34, 0, np.where(f < 0, 1.6, 3.2) + 1.2 * (q > 0.75))) + 1.6 * suave(0.5, 1, t), E)
    L.contorno(E)
    brasas(L, t, 4, 26, 60, E, 0, L.n / 2, cae=0)


@estampa("EstHieloSello", modo="fija", n=128, amplia=4, nota="el sello del hielo: un gran copo entre dos aros con símbolos de las ruinas, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, E)
    for j in range(24):  # carámbanos por fuera
        q = j / 24 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q), -x * np.sin(q) + y * np.cos(q)
        l = 63.5 if j % 2 == 0 else 60.5
        w = 4.0 * np.clip((l - u) / (l - 55), 0, 1)
        L.pon((u > 55) & (np.abs(v) < w), 3, E)
        L.pon((u > 55) & (np.abs(v) < w) & (v > 0), 1, E)
    aro(55, 57.5, 3); aro(52.5, 55, 0); aro(51, 52.5, 3)
    aro(37.5, 39, 3); aro(35.8, 37.5, 1); aro(34.5, 35.8, 4)
    for j in range(12):  # los símbolos, derechos hacia el centro
        q = (j + 0.5) / 12 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 45, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.15 + 3.5).astype(int), np.floor(u / 1.15 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(j * 3) % 8][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 1, E)
    for j in range(6):  # el copo: brazos con ramas y cristales
        q = j / 6 * 2 * np.pi + np.pi / 2
        p = lambda d, s=0.0: (np.cos(q) * d - np.sin(q) * s, L.n / 2 + np.sin(q) * d + np.cos(q) * s)
        for w, tono in ((2.4, 3), (1.1, 0)):
            linea(L, p(5), p(33), w, w * 0.7, tono, E)
            for d, l in ((13, 8.5), (21, 7.5), (28, 4.5)):
                for s in (-1, 1):
                    linea(L, p(d), p(d + l * 0.72, s * l), w * 0.85, w * 0.5, tono, E)
        cristal(L, *p(26), q, 9, 2.6, E, hombro=0.35)
    aro(9.5, 11.5, 1); aro(8.2, 9.5, 3)
    L.pon(r < 4.6, 0, E)
    L.contorno(E, 5)


@estampa("EstHieloHuella", modo="fija", n=96, amplia=5, nota="el piso congelado, con grietas blancas, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    lado = 17
    u = (a / (2 * np.pi) * lado) % lado
    j = np.floor(u).astype(int)
    g = np.random.RandomState(12)
    esq = g.uniform(33, 46, lado + 1)
    esq[-1] = esq[0]
    orilla = esq[j] + (esq[j + 1] - esq[j]) * (u % 1)  # orilla en picos rectos, como hielo partido
    m = ruido(x * 0.10 + 3, y * 0.10, 4)
    L.pon(r < orilla, np.where(m > 0.62, 2, np.where(m > 0.36, 3, 4)), E)
    L.pon((r < orilla) & (r > orilla - 3.2), 1, E)
    L.pon((r < orilla) & (r > orilla - 1.4), 0, E)
    brillo = ((x + y * 0.9) % 23 < 3.2) & (ruido(x * 0.13, y * 0.13, 9) > 0.52) & (r < orilla - 6)
    L.pon(brillo, 1, E)
    for q in range(7):
        ang = q / 7 * 2 * np.pi + g.uniform(-0.25, 0.25)
        l = g.uniform(27, 39)
        pts = quebrado((0, L.n / 2), (np.cos(ang) * l, L.n / 2 + np.sin(ang) * l), 4, 3.4, 20 + q)
        for w, tono in ((1.9, 5), (1.0, 0)):
            for b in range(len(pts) - 1):
                linea(L, pts[b], pts[b + 1], w, w * 0.8, tono, E)
        c = pts[2]
        fin = (c[0] + np.cos(ang + 0.9) * 11, c[1] + np.sin(ang + 0.9) * 11)
        for w, tono in ((1.6, 5), (0.75, 0)):
            linea(L, c, fin, w, 0.5, tono, E)
    L.contorno(E, 5)


@estampa("EstHieloBocanada", n=32, amplia=4, nota="una bocanada de escarcha con astillas: colas, golpes chicos, orillas del reventón")
def _(L, i, t):
    y0 = L.n * 0.48
    humo(L, t, 8, y0, [(1, E, 0.4, 4.2)], n=5, radio=5.4, abre=7.4, sube=2.0)
    if t < 0.2:
        disco(L, 0, y0, 7 * (1 - t * 2.6), 0, E)
    r = np.random.RandomState(4)
    for j in range(6):  # las astillas que suelta
        a, k = j / 6 * 2 * np.pi + r.uniform(-0.3, 0.3), np.clip(t * 1.15, 0, 1)
        d = 4 + 10 * (1 - (1 - k) ** 2)
        if k < 1:
            cristal(L, np.cos(a) * d, y0 + np.sin(a) * d - 5 * k * k, a + 3 * k, 6.5 * (1 - k) ** 0.7, 1.7 * (1 - 0.5 * k), E)
    L.limpia()
    L.contorno(E)


@estampa("EstHieloEstela", n=32, amplia=4, nota="copo de seis brazos que gira y se achica: la cola de lo que vuela")
def _(L, i, t):
    y0, q = L.n / 2, (1 - t) ** 0.75
    disco(L, 0, y0, 7.0 * q * (1 - 0.6 * t), 3 if t < 0.6 else 4, E)
    copo(L, 0, y0, 13.5 * q, 0.5 + t * 2.2, 1 if t < 0.55 else 2)
    if t < 0.5:
        disco(L, 0, y0, 3.4 * q, 0, E)
    L.contorno(E, 5 if t < 0.8 else 6)


@estampa("EstHieloVentisca", modo="ciclo", n=96, amplia=1, nota="el remolino de nieve y viento: abajo del cuadro es el piso; al centro queda libre")
def _(L, i, t):
    fase = 2 * np.pi * t
    g = np.random.RandomState(17)
    aros = [(6, 24, 4.2), (15, 31, 5.0), (26, 37, 5.6), (39, 42, 6.0), (53, 45, 6.0), (67, 44, 5.2), (79, 38, 4.0)]
    rachas = [(g.uniform(0, 2 * np.pi), g.uniform(1.5, 2.3)) for _ in range(len(aros) * 3)]
    for atras in (True, False):  # primero lo que pasa por detrás, más hondo
        for j, (yc, R, w) in enumerate(aros):
            cx = 2.5 * np.sin(fase + j * 0.8)
            s = np.clip((L.X - cx) / R, -1, 1)
            alto = 0.24 * R * np.sqrt(1 - s * s)
            y = yc + (alto if atras else -alto) + 1.2 * np.sin(fase * 2 + j)
            q = np.arctan2(np.sqrt(1 - s * s) * (1 if atras else -1), s)  # por dónde de la vuelta va cada columna
            for m in range(3):
                a0, largo = rachas[j * 3 + m]
                f = ((q - a0 - m * 2.1 - fase * (1 if j % 2 else 2)) % (2 * np.pi)) / largo  # 0 = la cabeza de la racha, 1 = su cola
                g_ = np.where(f < 1, np.sin(np.pi * np.clip(f, 0, 1) ** 0.6) ** 0.8, 0) * w * (0.75 if atras else 1)
                d = np.abs(L.Y - y)
                si = (np.abs(L.X - cx) < R) & (f < 1)
                for k, tono in ((1.0, 4 if atras else 3), (0.66, 3 if atras else 2), (0.34, 2 if atras else 0)):
                    L.pon(si & (d < g_ * k), tono, E)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    for j in range(26):  # la nieve que arrastra
        a0, R, y, v = g.uniform(0, 2 * np.pi), g.uniform(20, 46), g.uniform(4, 88), g.choice((1, 2))
        q = a0 + fase * v
        x, y = R * np.cos(q), y - 0.22 * R * np.sin(q)
        if y > 1 and np.sin(q) > -0.6:
            cuadro(L, x, y, 1.6 if np.sin(q) > 0 else 1.0, 0 if np.sin(q) > 0 else 2, E)


CUERNO = [  # el cuerno derecho: (de, a, grueso al empezar, grueso al acabar, cuándo sale)
    ((4.5, 64), (13, 70), 3.4, 3.0, 0.0), ((13, 70), (24, 73), 3.0, 2.6, 0.18), ((24, 73), (33, 80), 2.6, 2.1, 0.36), ((33, 80), (37, 92), 2.1, 0.6, 0.54),
    ((8, 67), (6.5, 79), 2.2, 0.5, 0.2), ((15, 70.5), (13, 87), 2.5, 0.5, 0.34), ((24, 73), (22.5, 92), 2.5, 0.5, 0.5), ((30.5, 78), (29, 94), 1.9, 0.5, 0.62), ((34, 83), (45, 88), 2.0, 0.5, 0.66), ((27, 75), (40, 75.5), 2.0, 0.5, 0.55),
]


@estampa("EstHieloCiervo", n=96, amplia=1, nota="el ciervo de escarcha: sale del hielo, le crecen los cuernos de cristal, sopla y se hace pedazos; abajo del cuadro es el piso")
def _(L, i, t):
    sale = 1 - (1 - np.clip((t + 0.06) / 0.2, 0, 1)) ** 2.4
    y0 = -34 * (1 - sale)
    cuerno = np.clip((t - 0.06) / 0.24, 0, 1)
    rompe = suave(0.72, 1.0, t)
    X = np.abs(L.X)
    izq = L.X < 0  # la luz le da por la izquierda
    Y = L.Y - y0
    # los cuernos: por detrás de la cabeza
    for (ax, ay), (bx, by), w0, w1, nace in CUERNO:
        k = np.clip((cuerno - nace) / 0.34, 0, 1)
        if k <= 0:
            continue
        for lado in (-1, 1):
            a, b = np.array([lado * ax, ay + y0]), np.array([lado * bx, by + y0])
            f = a + (b - a) * k
            for g, tono in ((1.0, 3), (0.62, 1)):
                linea(L, a, f, w0 * g, max(0.5, w1 * g), tono + (0 if lado < 0 else 0.6), E)
            linea(L, a + (-0.8, 0.4), f + (-0.5, 0.3), w0 * 0.28, 0.4, 0, E)
    # el pecho: melena de escarcha en mechones que cuelgan
    ancho = 9 + 17 * np.clip((46 - Y) / 40, 0, 1) ** 0.85
    L.pon((Y < 50) & (X < ancho), 4, E)
    r = np.random.RandomState(9)
    for fila in range(7):
        yy = 6 + fila * 6.2
        an = 9 + 17 * np.clip((46 - yy) / 40, 0, 1) ** 0.85
        n = 9 - fila // 2
        for j in range(n):
            f = (j + 0.5 * (fila % 2)) / (n - 1) * 2 - 1
            if abs(f) > 1.05:
                continue
            x = f * an * 0.92
            q = -np.pi / 2 + f * 0.55
            tono = 1.2 + 1.7 * (f > 0.25) + 0.9 * (abs(f) > 0.7) - 0.7 * (abs(f + 0.15) < 0.3)
            for g, mas in ((1.0, 1.0), (0.6, 0.0)):
                pico(L, x, yy + y0 + 3, q, -3.5, 10.5 * (0.7 + 0.3 * g), 3.6 * g, tono + mas, E, 0.3, r.uniform(0, 6))
    # orejas
    for lado in (-1, 1):
        for g, tono in ((1.0, 2 + (lado > 0)), (0.55, 4)):
            pico(L, lado * 6.5, 60 + y0, np.pi / 2 - lado * 1.12, 0, 15.5 * (0.75 + 0.25 * g), 3.7 * g, tono, E)
    # la cabeza
    v = np.clip((Y - 35) / 33, 0, 1)
    w = np.interp(v, [0, 0.07, 0.2, 0.42, 0.56, 0.76, 0.92, 1.0], [2.4, 4.0, 4.6, 5.2, 8.8, 9.2, 7.4, 4.2])
    cara = (Y >= 35) & (Y <= 68) & (X < w)
    L.pon((Y >= 34) & (Y <= 69) & (X < w + 1.2), 5, E)  # su sombra la despega de la melena
    L.pon(cara, np.where(izq, 2.0, 3.1) + 0.9 * (X > w - 2.0) - 0.8 * ((Y > 59) & izq), E)
    L.pon(cara & (X < np.interp(Y, [40, 46, 56, 64], [2.8, 2.2, 2.6, 4.2])) & (Y > 41), np.where(L.X < 0.8, 0.6, 1.6), E)  # el lomo de la nariz
    L.pon((Y > 36) & (Y < 41.2) & (X < 3.7 - 0.5 * np.abs(Y - 39.6)), 5, E)  # la nariz
    L.pon((Y > 39.4) & (Y < 41.0) & (X < 2.2) & izq, 3, E)
    ojo = (Y - 54.4) - (X - 5.6) * 0.45  # rasgados: la punta de adentro queda más abajo
    L.pon((np.abs(X - 5.7) < 3.6) & (ojo < 2.4) & (ojo > -2.2), 5, E)
    L.pon((np.abs(X - 5.9) < 2.6) & (ojo < 1.3) & (ojo > -1.3), 1, E)
    L.pon((np.abs(X - 5.7) < 1.4) & (ojo < 1.3) & (ojo > -1.3), 0, E)  # los ojos encendidos
    pico(L, 0, 57.0 + y0, np.pi / 2, 0, 14.5, 4.6, 5, E)
    cristal(L, 0, 58.0 + y0, np.pi / 2, 12.5, 3.2, E, tonos=(0, 0, 2, 3), hombro=0.42)  # la piedra de la frente
    # de dónde sale
    racimo(L, 0, 0.5, [(152, 24, 5), (28, 24, 5), (128, 25, 5.4), (52, 25, 5.4), (108, 17, 5), (73, 18, 5), (166, 17, 4), (14, 17, 4), (92, 13, 4.6)], abre=0.24, k=min(1, sale * 1.1))
    if i <= 1:  # nace blanco de frío
        L.tono[L.tono >= 0] = np.maximum(0, L.tono[L.tono >= 0] - (4, 2)[i])
    L.quita(L.Y < 1)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 40, 5, 70, 26, 30)
    elif t > 0.34:  # resopla: dos chorros de vaho que bajan y se abren
        for lado in (-1, 1):
            for j in range(5):
                k = (t - 0.34 - j * 0.03) / 0.34
                if 0 < k < 1:
                    s = 1 - (1 - k) ** 1.8
                    bola(L, lado * (3 + 27 * s), 35 - 21 * s + 7 * k * k, (1.6 + 5.2 * s) * (1 - 0.6 * suave(0.6, 1, k)), 0.5 + 2.8 * k, E, hueco=suave(0.4, 1, k))
    L.limpia()
    L.contorno(E)
    if 0.24 < t < 0.72:
        for j, (x, y) in enumerate(((-37, 92), (22.5, 92), (45, 88), (-13, 87), (0, 66), (-45, 88), (13, 87))):
            k = (t * 3.4 + j * 0.29) % 1
            if k < 0.42:
                estrella(L, x, y, 1.5 + 5 * np.sin(k / 0.42 * np.pi), 1.9, 4, 0, 0, E)
    if t > 0.1:
        brasas(L, t, 14, 26, 46, E, 0, 46, cae=14, desde=0.12)


@estampa("EstHieloTajo", amplia=2, nota="el tajo de escarcha: media luna de cristales tallados, filo blanco por dentro y picos de hielo por fuera; visto por la espalda")
def _(L, i, t):
    def diente(atras, t):
        return ((atras * 6 + t * 0.9) % 1)

    def orilla(atras, t):
        return (1 - np.abs(diente(atras, t) - 0.5) * 2) ** 1.5

    M = medialuna(L, t, orilla, 0.56)
    si, d, s = M["si"], M["d"], M["s"]
    cara = diente(M["u"] + 0.16 * np.clip(np.hypot(L.X / 22.5, (L.Y - 24) / 17.5) - 1, 0, 1), t) < 0.5  # cada pico, con su cara clara y su cara honda
    L.pon(si, 4, E)
    L.pon(si & cara, 3, E)
    L.pon(si & (d < 0.55), 3, E)
    L.pon(si & (d < 0.55) & cara, 2, E)
    L.pon(si & (d < 0.3), 2, E)
    L.pon(si & (d < 0.2), 1, E)
    L.pon(si & (d < 0.1) & (s > 0.3), 0, E)
    if 1 <= i <= 4:
        x, y = M["punta"](M["cabeza"], 0.93)
        estrella(L, x, y, (9, 12, 10, 6)[i - 1], 2.4, 4, 0.0, 0, E)
    L.limpia()
    L.contorno(E)
    g = np.random.RandomState(31)
    for j in range(10):  # copos que se le desprenden
        nace = g.uniform(0.05, 0.5)
        k = (t - nace) / 0.45
        if 0 <= k < 1:
            x, y = M["punta"](g.uniform(0.1, 0.95), 1.02 + 0.3 * k + 0.1 * g.uniform())
            copo(L, x, y + 3 * k, 3.4 * (1 - 0.5 * k), j + k * 2, 1)
