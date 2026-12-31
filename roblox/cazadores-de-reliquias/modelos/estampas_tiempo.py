# Estampas del Tiempo: bronce viejo, arena de durazno y luz violeta. Relojes, agujas, engranes y granos que se quedan colgados y caen de golpe.
# Un reloj es un círculo con doce marcas y dos manecillas que nunca hacen cruz; los engranes van huecos, sin rayos.
import numpy as np
from estampas_base import *

E, H, O = "Tiempo", "Hora", "Oro"


def _seg(X, Y, ax, ay, bx, by):
    """Distancia de cada pixel al segmento a-b."""
    dx, dy = bx - ax, by - ay
    u = np.clip((X * dx + Y * dy - (ax * dx + ay * dy)) / max(dx * dx + dy * dy, 1e-6), 0, 1)
    return np.hypot(X - ax - u * dx, Y - ay - u * dy)


def cara(L, x0, y0, r, larga, corta, cuna=None, claro=0.0, marcas=True):
    """Una carátula de frente: aro de bronce, cara de arena, doce marcas y dos manecillas (ángulos en horas, 0 = las doce).
    `cuna` = (a0, a1) en radianes: sólo ese gajo (para romperla en pedazos)."""
    if r < 2:
        return
    X, Y = L.X - x0, L.Y - y0
    d, a = np.hypot(X, Y), np.arctan2(X, Y) % (2 * np.pi)  # a: como el reloj, desde las doce
    solo = np.ones_like(d, bool) if cuna is None else ((a - cuna[0]) % (2 * np.pi) < (cuna[1] - cuna[0]))
    L.pon(solo & (d <= r + 1), 6, E)
    L.pon(solo & (d <= r), np.where(X - Y > 0, 3, 2) + claro, O)  # el aro de bronce
    L.pon(solo & (d <= r * 0.84), 5, E)
    L.pon(solo & (d <= r * 0.84 - 1), np.where(np.hypot(X + r * 0.2, Y - r * 0.2) < r * 0.62, 0.6, 1.6) + claro, E)  # la cara, con su luz
    if marcas and r >= 7:
        hora = (a / (2 * np.pi) * 12 + 0.5) % 1 - 0.5
        ancho = 0.9 / max(r * 0.7 * 2 * np.pi / 12, 1)
        L.pon(solo & (np.abs(hora) < ancho) & (d > r * 0.62) & (d < r * 0.78), 4.6, E)
    g = max(0.7, r * 0.07)
    for hasta, hrs, grueso in ((0.44, corta, g * 1.3), (0.68, larga, g)):
        q = hrs / 12 * 2 * np.pi
        L.pon(solo & (_seg(X, Y, 0, 0, np.sin(q) * r * hasta, np.cos(q) * r * hasta) <= grueso), 5, H)
    L.pon(solo & (d <= g * 1.9), 3, O)


def engrane(L, x0, y0, r, giro=0.0, dientes=8, claro=0.0, escala=O):
    """Un engrane hueco (sin rayos), con sus dientes cuadrados."""
    if r < 2:
        return
    X, Y = L.X - x0, L.Y - y0
    d, a = np.hypot(X, Y), np.arctan2(Y, X) - giro
    diente = np.cos(a * dientes) > 0.15
    fuera = np.where(diente, r, r * 0.76)
    si = (d <= fuera) & (d >= r * 0.4)
    L.pon((d <= fuera + 1) & (d >= r * 0.4 - 1), 6, E)
    L.pon(si, np.where(X - Y > 0, 3.4, 2) + claro, escala)
    L.pon(si & (d < r * 0.52), 4 + claro, escala)
    L.pon(si & (d > r * 0.58) & (d < r * 0.68) & (Y > X), 0.6 + claro, escala)


def granos(L, t, sem, n, x0, y0, ancho, alto, cuelga=(0.25, 0.7), cae=30.0, tam=1.6):
    """Granos de arena que suben, se quedan colgados casi quietos y caen todos de golpe."""
    g = np.random.RandomState(sem)
    a, b = cuelga
    for j in range(n):
        x, y, s, f = g.uniform(-1, 1) * ancho, g.uniform(0.15, 1) * alto, g.uniform(0.6, 1.3), g.uniform(0, 6)
        sube = min(1.0, (t / a)) ** 0.5 if a > 0 else 1.0
        baja = max(0.0, (t - b) / max(1 - b, 1e-3))
        yy = y0 + y * sube + 0.8 * np.sin(f + t * 5) * (t < b) - cae * baja * baja * (0.7 + 0.5 * s)
        lado = tam * s * (1 - 0.6 * baja)
        if yy < 0.5 or lado < 0.6:
            continue
        cuadro(L, x0 + x * (0.6 + 0.4 * sube), yy, lado + 1.6, 6, E)
        cuadro(L, x0 + x * (0.6 + 0.4 * sube), yy, lado, (1, 2, 0, 2)[j % 4], H if j % 4 == 3 else E)


@estampa("EstTiempoTajo", amplia=2, nota="el tajo es una manecilla que barre: delgado y afilado en las dos puntas, filo crema por fuera, durazno y violeta por dentro, y las marcas de los minutos como rayitas finas hacia afuera")
def _(L, i, t):
    m = medialuna(L, t, lambda atras, t: 0.0, grueso=0.27, come=4)
    d, u, s = m["d"], m["u"], m["s"]
    apaga = 1.2 * suave(0.62, 1, t)
    tono = np.select([d > 0.72, d > 0.38], [0.0, 2.0], 3.0)
    L.pon(m["si"], np.clip(tono + apaga, 0, 5), E)
    L.pon(m["si"] & (d <= 0.22), np.clip(2.5 + apaga, 0, 5), H)  # por dentro pasa a violeta
    L.limpia()
    L.contorno(E)
    if t < 0.8:  # las marcas de los minutos: rayitas finas, sueltas, por fuera del filo
        for j in range(15):
            q = (j + 0.5) / 15
            if q < m["cabeza"] - 0.04 and q > -0.1 + 1.0 * suave(0.14, 1.12, t) ** 1.15 + 0.05:
                larga = j % 5 == 2
                a, b = m["punta"](q, 1.2), m["punta"](q, 1.38 if larga else 1.29)
                linea(L, a, b, 0.75, 0.75, 4 if larga else 3, E)


@estampa("EstTiempoEstalla", amplia=2, nota="una carátula que aparece, se raja y se quiebra en siete pedazos de vidrio que vuelan, con arena")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:  # el destello: siete picos disparejos
        th = np.arctan2(L.Y - y0, L.X - x0)
        rr = np.hypot(L.X - x0, L.Y - y0)
        largo = np.zeros_like(rr)
        for a, g, w in [(0.2, 1.0, 0.16), (1.25, 0.62, 0.2), (2.0, 0.9, 0.15), (2.95, 0.55, 0.22), (3.75, 0.82, 0.16), (4.6, 0.6, 0.2), (5.5, 0.74, 0.18)]:
            dif = np.abs((th - a + np.pi) % (2 * np.pi) - np.pi)
            largo = np.maximum(largo, g * np.clip(1 - dif / w, 0, 1) ** 0.8)
        R = (13 + 13 * i) * (0.36 + 0.64 * largo)
        L.pon(rr <= R, 2, H)
        L.pon(rr <= R * 0.78 - 1, 0, H)
        L.contorno(H)
        return
    sale = suave(0.3, 0.95, t)
    cortes = [0.3, 1.5, 2.3, 3.9, 4.6, 5.9, 2 * np.pi + 0.3]
    r = 21 * (1 - (1 - min(1, t / 0.2)) ** 3) * (1 - 0.45 * sale)
    if t <= 0.3:  # entera, con dos rajaduras que no pasan por el centro
        cara(L, x0, y0, r, 0, 1.9)
        if t > 0.16:
            tira(L, [(-14, y0 + 9), (-6, y0 + 4), (-8, y0 - 3), (2, y0 - 12)], [0.9, 0.9, 0.9, 0.5], 6, E)
            tira(L, [(15, y0 + 6), (8, y0 + 9), (6, y0 + 15)], [0.9, 0.9, 0.5], 6, E)
    for j in range(6 if t > 0.3 else 0):
        a0, a1 = cortes[j], cortes[j + 1]
        am = (a0 + a1) / 2
        lejos = 2.5 + 22 * sale * (0.8 + 0.3 * (j % 3))
        cara(L, x0 + np.sin(am) * lejos, y0 + np.cos(am) * lejos - 10 * sale * sale, r, 0, 1.9, cuna=(a0, a1), claro=1.2 * suave(0.6, 1, t))
    L.limpia()
    if t > 0.2:
        granos(L, (t - 0.2) / 0.8, 3, 22, x0, y0 - 14, 26, 30, cuelga=(0.3, 0.62), cae=26)


@estampa("EstTiempoBrota", amplia=2, nota="un salpicón de arena detenido en el aire: base ancha y despareja, cresta que se ladea con el labio roto, sombra violeta abajo y luz crema arriba, granos cuadrados colgando; cae de golpe. Abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - min(1, t / 0.22)) ** 3
    cae = suave(0.7, 0.92, t)
    k = sube * (1 - cae) ** 2
    alto = 31 * k + 1.5 * (1 - cae)
    if alto > 3:
        v = np.clip(L.Y / alto, 0, 1)
        cx = -9 + 17 * v ** 1.7                                   # la cresta se ladea
        ancho = (5.5 + 9 * (1 - v) ** 1.5) * (0.55 + 0.45 * sube)
        cresta = (np.abs(L.X - cx) <= ancho + 1.1 * np.sin(v * 11 + 1)) & (L.Y <= alto)
        cresta &= L.Y <= alto - 0.8 * np.abs(L.X - 9.5)            # la punta, afilada y ladeada
        for px, py, lado in [(13.5, alto - 1.5, 4.2), (18.5, alto - 5.5, 3.4), (22, alto - 11, 2.6)]:  # el labio roto: tres pedazos que ya se soltaron
            cresta |= (np.abs(L.X - px) <= lado / 2) & (np.abs(L.Y - py) <= lado / 2)
        base = L.Y <= (7.5 * np.sqrt(np.clip(1 - (L.X / 27.0) ** 2, 0, 1)) + 2.2 * np.sin(L.X * 0.45 + 1) + 1.6 * np.sin(L.X * 0.9)) * min(1, k * 1.6 + 0.2)
        si = (cresta | base) & (L.Y >= 0)
        u = (L.X - cx) / np.maximum(ancho, 1e-3)
        nivel = v * 1.15 - 0.22 * u + 0.05 * np.sin(L.X * 0.5)   # franjas que siguen la curva: luz arriba y del lado que mira al cielo
        L.pon(si, np.select([nivel > 0.8, nivel > 0.52, nivel > 0.27], [0.0, 1.0, 2.0], 3.0), E)
        L.pon(si & (nivel <= 0.12), 4, E)                         # la sombra de abajo, que tira a violeta
        L.pon(si & (nivel <= 0.12) & ((L.X + L.Y * 2) % 7 < 1.5), 2.6, H)
        L.pon(si & (nivel > 0.3) & (nivel < 0.8) & (ruido(L.X * 0.5, L.Y * 0.5, 5) > 0.82), 0.3, E)
        L.limpia()
        L.contorno(E)
    granos(L, t, 11, 22, 2, 34, 26, 26, cuelga=(0.22, 0.7), cae=60, tam=2.3)
    L.quita(L.Y < 0.5)


@estampa("EstTiempoAura", modo="ciclo", n=48, amplia=2, nota="granos de arena y dos engranes chicos que flotan despacio alrededor del cuerpo")
def _(L, i, t):
    fase = 2 * np.pi * t
    g = np.random.RandomState(5)
    for j in range(16):
        x, y0, s, f = g.uniform(-19, 19), g.uniform(0, 1), g.uniform(0.7, 1.3), g.uniform(0, 6)
        k = (y0 + t) % 1
        lado = 2.3 * s * np.sin(np.pi * k) ** 0.6
        if lado < 0.7:
            continue
        xx, yy = x + 1.5 * np.sin(fase + f), 3 + 40 * k
        cuadro(L, xx, yy, lado + 1.6, 6, E)
        cuadro(L, xx, yy, lado, (1, 2, 0, 2)[j % 4], H if j % 4 == 3 else E)
    for lado_, alto, r in ((-14, 30, 5.5), (15, 14, 4.5)):
        engrane(L, lado_, alto + 1.6 * np.sin(fase), r, lado_ * 0.1 + np.floor(t * 8) / 8 * 2 * np.pi / 2)  # avanza a saltitos
    L.quita(L.Y < 1)


@estampa("EstTiempoQueda", modo="ciclo", n=24, amplia=4, nota="un engrane de bronce que gira a saltos, como segundero")
def _(L, i, t):
    paso = np.floor(t * 8) / 8
    brinco = max(0.0, 1 - ((t * 8) % 1) * 3)
    engrane(L, 0, 11.5 + brinco * 0.8, 9.5, paso * 2 * np.pi / 2, 8)
    cuadro(L, 0, 11.5 + brinco * 0.8, 2.4, 1, H)


@estampa("EstTiempoBola", modo="ciclo", n=48, amplia=2, nota="la aguja que vuela: manecilla de bronce con punta por delante (abajo del cuadro), filo de luz violeta y arena atrás")
def _(L, i, t):
    fase = 2 * np.pi * t
    y0 = 5.0
    for j in range(6):  # la arena que deja
        k = (t * 2 + j / 6) % 1
        lado = 2.6 * (1 - k) ** 0.6
        x, y = (-5, 4, -2, 6, 0, -6)[j] * (0.5 + 0.7 * k), y0 + 26 + 17 * k
        cuadro(L, x, y, lado + 1.6, 6, E)
        cuadro(L, x, y, lado, 1 if j % 2 else 2, E if j % 3 else H)
    v = np.clip((L.Y - y0) / 34, 0, 1)
    ancho = np.select([v < 0.3, v < 0.8], [0.6 + 5.4 * v / 0.3, 2.6 - 0.8 * (v - 0.3)], 2.2 + 3.4 * np.sin(np.pi * (v - 0.8) / 0.2))  # punta de flecha, asta y contrapeso redondo
    si = (L.Y > y0) & (L.Y < y0 + 34) & (np.abs(L.X) <= ancho)
    L.pon((L.Y > y0 - 1) & (L.Y < y0 + 35) & (np.abs(L.X) <= ancho + 1), 6, E)
    L.pon(si, np.where(L.X < 0, 2, 3.4), O)
    L.pon(si & (np.abs(L.X) < 0.7) & (v < 0.8), 1 + 0.5 * np.sin(fase * 2), H)  # el filo de luz
    L.pon(si & (v < 0.1), 0, E)
    hueco = np.hypot(L.X, L.Y - y0 - 34 * 0.9) < 1.6
    L.quita(hueco)


@estampa("EstTiempoOnda", n=128, amplia=1, nota="aro de arena que corre por el piso con las marcas de los minutos en la orilla y un hilo violeta por dentro; visto desde arriba")
def _(L, i, t):
    r, a, k, R, W = aro_que_corre(L, i, 18.0)
    fuera, dentro = R + W * 0.5, R - W * 0.5
    si = (r < fuera) & (r > dentro)
    q = (r - dentro) / np.maximum(W, 1e-3)
    if t > 0.5:
        si &= ruido(L.X * 0.14, L.Y * 0.14, 5) > suave(0.5, 1.05, t) * 0.9
    tono = np.select([q < 0.14, q < 0.3, q < 0.82], [5.0, 2.0, 1.4], 3.0)
    u = (a / (2 * np.pi) * 60) % 1
    marca = (np.abs(u - 0.5) < 0.22) & (q > 0.5) & (q < 0.82)
    cinco = (np.abs((a / (2 * np.pi) * 12) % 1 - 0.5) < 0.06) & (q > 0.3) & (q < 0.82)
    tono = np.where(marca | cinco, 4.6, tono) + 1.4 * suave(0.6, 1, t)
    L.pon(si, np.clip(tono, 0, 5), E)
    L.pon(si & (q >= 0.14) & (q < 0.3), np.clip(2 + 1.4 * suave(0.6, 1, t), 0, 5), H)
    L.limpia()
    L.contorno(E)


@estampa("EstTiempoSello", modo="fija", n=128, amplia=4, nota="la carátula: aro de bronce con dieciséis dientes, doce marcas y dos manecillas (las doce y las cuatro); vista desde arriba")
def _(L, i, t):
    cy = L.n / 2
    X, Y = L.X, L.Y - cy
    d, a = np.hypot(X, Y), np.arctan2(Y, X)
    diente = np.cos(a * 16) > 0.2
    fuera = np.where(diente, 60, 54)
    L.pon(d <= fuera + 1, 6, E)
    L.pon(d <= fuera, np.where(X - Y > 0, 3.4, 2.2), O)
    L.pon((d <= 51) & (d >= 47), 4.4, O)
    cara(L, 0, cy, 47, 0, 4)
    L.pon((d > 30) & (d < 31.2), 3, H)  # un hilo violeta entre las marcas y el centro
    cara_ = np.hypot(X, Y) < 4
    L.pon(cara_, 2, O)
    L.contorno(E)


@estampa("EstTiempoHuella", modo="fija", n=96, amplia=5, nota="arena rosada con surcos en rueda y unas marcas de minutos; vista desde arriba")
def _(L, i, t):
    cy = L.n / 2
    X, Y = L.X, L.Y - cy
    d, a = np.hypot(X, Y), np.arctan2(Y, X)
    orilla = 38 + 2.5 * np.sin(a * 3 + 1) + 2 * np.sin(a * 7 + 2) + 1.5 * np.sin(a * 13)
    L.pon(d < orilla, 3, E)
    L.pon(d < orilla - 2.5, 2, E)
    surco = np.sin(d * 0.62 + 1.2 * np.sin(a * 3)) > 0.55
    L.pon((d < orilla - 3) & surco, 3.4, E)
    L.pon((d < orilla - 3) & (np.sin(d * 0.62 + 1.2 * np.sin(a * 3) - 0.9) > 0.86), 0.8, E)
    marca = (np.abs((a / (2 * np.pi) * 12) % 1 - 0.5) < 0.045) & (d > 24) & (d < 31)
    L.pon(marca, 4.6, E)
    L.contorno(E, 6)


@estampa("EstTiempoBocanada", n=32, amplia=4, nota="un puñado de arena que se abre, se queda colgado un momento y cae")
def _(L, i, t):
    y0 = L.n * 0.5
    abre = 1 - (1 - min(1, t / 0.3)) ** 2.5
    cae = max(0.0, (t - 0.62) / 0.38)
    g = np.random.RandomState(3)
    for j in range(11):
        a, d, s = g.uniform(0, 2 * np.pi), g.uniform(4, 13), g.uniform(0.7, 1.3)
        lado = 3.2 * s * (1 - cae ** 2 * 0.8)
        x, y = np.cos(a) * d * abre, y0 + np.sin(a) * d * abre - 15 * cae * cae
        cuadro(L, x, y, lado + 1.6, 6, E)
        cuadro(L, x, y, lado, (1, 2, 0, 2)[j % 4], H if j % 4 == 3 else E)


@estampa("EstTiempoEstela", n=32, amplia=4, nota="un grano de arena cuadrado que se achica, con su destello violeta")
def _(L, i, t):
    y0, q = L.n / 2, (1 - t) ** 0.8
    cuadro(L, 0, y0, 11 * q + 1.6, 6, E)
    cuadro(L, 0, y0, 11 * q, 1 if t < 0.5 else 2, E)
    cuadro(L, -1.5 * q, y0 + 1.5 * q, 4 * q, 0, E)
    if t < 0.6:
        cuadro(L, 8 * (0.4 + t), y0 - 7 * (0.4 + t), 3 * q, 2, H)


@estampa("EstTiempoTic", n=96, amplia=1, nota="una carátula de frente: aparece, su aguja da un salto de las once a las doce (tic), tiembla y se deshace en arena")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    nace = 1 - (1 - min(1, t / 0.14)) ** 3
    tic = 1.0 if t >= 0.36 else 0.0
    golpe = max(0.0, 1 - abs(t - 0.38) / 0.08)
    r = 30 * nace * (1 + 0.07 * golpe)
    cara(L, x0, y0, r, 11 + tic, 2.2, claro=-0.6 * golpe)
    if 0.36 <= t < 0.62:  # el aro del tic
        k = (t - 0.36) / 0.26
        d = np.hypot(L.X - x0, L.Y - y0)
        L.pon(np.abs(d - (32 + 11 * k)) < 1.6 * (1 - k) + 0.5, 1 + 2 * k, H)
    if t > 0.64:
        k = (t - 0.64) / 0.36
        L.quita(ruido(L.X * 0.22, L.Y * 0.22, 4) < k * 1.25)
        L.quita((L.Y - y0) > r * (1 - 2 * k))  # se va de arriba abajo, como arena que cae
        granos(L, k, 6, 14, x0, y0 - 26, 26, 40, cuelga=(0.0, 0.25), cae=30)
    L.limpia()
