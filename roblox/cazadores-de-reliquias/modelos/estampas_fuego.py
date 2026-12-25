# Estampas del fuego: el reventón, la columna que brota del piso, las llamas que envuelven, la bocanada suelta y el piso quemado.
import numpy as np
from estampas_base import *


@estampa("EstFuegoEstalla", amplia=2, nota="el reventón de una bola de fuego, centrado")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, "Fuego")
    crece = 1 - (1 - np.clip((t - 0.04) / 0.42, 0, 1)) ** 2.8
    r = np.random.RandomState(12)
    for j in range(13):  # lenguas que salen disparadas por detrás de las bocanadas
        a, lejos, w = (j + r.uniform(-0.3, 0.3)) / 13 * 2 * np.pi, r.uniform(24, 31), r.uniform(4.2, 6.4)
        k = np.clip((t - 0.1 - r.uniform(0, 0.06)) / 0.55, 0, 1)
        if k < 1:
            for g, tono in ((1.0, 4), (0.72, 3), (0.42, 2)):
                pico(L, x0, y0 + 5 * k * k, a, lejos * (0.15 + 0.85 * k ** 1.5), lejos * crece, w * (1 - 0.5 * k) * g, min(5, tono + int(k * 1.8)), "Fuego", 1.6, j)
    for b in sorted(bocanadas(3, 30, 20, 9.0), key=lambda b: b["z"]):
        k = np.clip((t - 0.06 - b["nace"]) / b["vive"], 0, 1)
        if k >= 1:
            continue
        calor = k * 0.95 + np.hypot(b["x"], b["y"]) / 20 * 0.16  # las de afuera se enfrían primero
        g = b["r"] * (0.6 + 0.55 * suave(0, 0.3, k)) * (1 - 0.45 * suave(0.55, 1, k))
        x, y = x0 + b["x"] * crece, y0 + b["y"] * crece + b["sube"] * k * k
        hueco = suave(0.5, 1.0, k) * 0.98
        if calor < 0.76:
            bola(L, x, y, g, 0.9 + calor * 4.4, "Fuego", hueco=hueco)
        else:
            bola(L, x, y, g, 2.4 + (calor - 0.76) * 7, "Humo", hueco=hueco)
    if t < 0.5:  # el corazón todavía arde
        c = 1 - (t - 0.1) / 0.4
        disco(L, x0, y0, 13 * c, 1, "Fuego")
        disco(L, x0, y0, 9 * c, 0, "Fuego")
    L.limpia()
    L.contorno("Fuego")
    brasas(L, t, 5, 30, 30, "Fuego", x0, y0)


@estampa("EstFuegoBrota", amplia=2, nota="columna de fuego que sale del piso; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.03) / 0.24, 0, 1)) ** 2.2
    baja = suave(0.55, 1.0, t)
    alto, ancho = 61 * sube * (1 - 0.45 * baja), 17 * (0.55 + 0.55 * sube) * (1 - 0.8 * baja)
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((0, 1.0, 1.0, 0.4), (-9, 0.76, 0.66, 2.1), (10, 0.7, 0.64, 4.0), (-18, 0.5, 0.5, 5.2), (19, 0.46, 0.48, 1.3), (-3, 0.88, 0.58, 3.0)):
        h = np.maximum(h, lengua(L, t * 1.6, x * (0.6 + 0.5 * sube), 1.0 + 3 * (1 - (x / 20) ** 2) * (x != 0), max(alto * a, 1), max(ancho * w, 0.6), s) - (0 if a == 1 else 0.05) - 0.22 * baja)
    tono_llama(L, h, "Fuego", (0.0, 0.17, 0.36, 0.58, 0.84))
    pie = 28 * sube * (1 - 0.7 * baja)  # la lumbre se derrama a los lados
    if pie > 2 and t < 0.9:
        curva = np.sqrt(np.clip(1 - (L.X / pie) ** 2, 0, 1))
        o = (6.5 * (1 - 0.6 * t) + 1.7 * np.sin(L.X * 0.55 + t * 21)) * curva
        L.pon((L.Y - 1 < o) & (L.Y >= 1) & (L.tono < 0), 3, "Fuego")
        L.pon((L.Y - 1 < o * 0.55) & (L.Y >= 1) & (np.abs(L.X) < pie * 0.8), 1, "Fuego")
    if i in (1, 2):
        estrella(L, 0, 7, (30, 26)[i - 1], (7, 4)[i - 1], 6, 0.0, 0, "Fuego", 0.3)
        L.quita(L.Y < 1)
    r = np.random.RandomState(8)
    for j in range(9):  # humo arriba cuando se apaga
        k = (t - 0.4 - j * 0.03) / 0.5
        x, y, g = r.uniform(-13, 13), r.uniform(24, 46), r.uniform(4, 7.5)
        if 0 < k < 1:
            bola(L, x * (1 + 0.4 * k), y + 9 * k, g * (0.5 + 0.7 * suave(0, 0.4, k)), 2.2 + 3 * k, "Humo", hueco=suave(0.45, 1, k))
    L.limpia()
    L.contorno("Fuego")
    brasas(L, t, 9, 18, 26, "Fuego", 0, 14, cae=-22, desde=0.04)


@estampa("EstFuegoAura", modo="ciclo", n=48, amplia=2, nota="llamas que envuelven al cuerpo: van detrás de él")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((-12, 27, 6.5, 0.0), (12, 29, 6.5, 2.2), (-5, 37, 7, 4.4), (6, 35, 7, 1.1), (0, 44, 8, 3.3), (-17, 17, 4.6, 5.0), (17, 16, 4.6, 0.7)):
        h = np.maximum(h, lengua(L, t, x, 1.0 + 4.5 * (1 - (x / 20) ** 2), a - 3, w, s))  # rodean los pies: las de en medio nacen más atrás
    tono_llama(L, h, "Fuego", (0.0, 0.18, 0.38, 0.60, 0.88))
    L.limpia(2)
    L.contorno("Fuego")
    r = np.random.RandomState(4)
    for j in range(9):  # chispas que suben
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-19, 19) + 2 * np.sin(k * 9 + j), 10 + 36 * k, 1.8, 1 + int(k * 3), "Fuego")


@estampa("EstFuegoBola", modo="ciclo", n=48, amplia=2, nota="bola encendida que vuela: el centro del cuadro es su centro")
def _(L, i, t):
    y0 = L.n / 2
    r, a = np.hypot(L.X, L.Y - y0), np.arctan2(L.Y - y0, L.X)
    h = np.full((L.n, L.n), -1.0)
    for k, (veces, lados, alto) in enumerate(((1, 7, 6.5), (-1, 5, 5.0), (2, 9, 3.0))):  # lenguas que corren por la orilla
        o = np.abs(np.sin(a * lados / 2 + (t * veces + k * 0.31) * np.pi)) ** 1.6
        borde = 12.5 + alto * o * (0.75 + 0.35 * np.sin(a * 2 + 2 * np.pi * t + k))
        h = np.maximum(h, 1 - r / borde)
    tono_llama(L, h, "Fuego", (0.0, 0.10, 0.24, 0.40, 0.56))
    for j in range(5):  # manchas más calientes que se revuelven
        q = 2 * np.pi * (t + j / 5)
        bola(L, 5.6 * np.cos(q), y0 + 5.6 * np.sin(q * 2) * 0.7, 3.4, 1.2, "Fuego", volumen=1.0)
    disco(L, -1.5, y0 + 1.5, 4.6 + 0.7 * np.sin(2 * np.pi * t), 0, "Fuego")
    L.limpia()
    L.contorno("Fuego")


@estampa("EstFuegoCometa", modo="ciclo", amplia=2, nota="el meteoro: la roca al rojo abajo y su cola hacia arriba; el ataque lo gira hacia donde cae")
def _(L, i, t):
    y0 = 15.0
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((0, 60, 13, 0.4), (-8, 45, 9, 2.1), (8.5, 47, 9, 4.0), (-12.5, 30, 6, 5.2), (13, 32, 6, 1.3), (-3, 54, 9, 3.0)):
        h = np.maximum(h, lengua(L, t, x, 2.0, a, w, s, 2))
    h[(L.Y < y0) & (np.hypot(L.X, L.Y - y0) > 14.5 + 0.8 * np.sin(L.X * 0.8 + 4 * np.pi * t))] = -1  # por delante, redonda
    tono_llama(L, h, "Fuego", (0.0, 0.14, 0.3, 0.46, 0.66))
    disco(L, 0, y0, 14.2, 2, "Fuego")
    disco(L, 0, y0, 13.0, 1, "Fuego")
    r = np.hypot(L.X, L.Y - y0)
    giro = 2 * np.pi * t
    m = ruido(L.X * 0.24 + 1.6 * np.cos(giro), (L.Y - y0) * 0.24 + 1.6 * np.sin(giro), 5)
    L.pon(r < 11.5, 4.2 - (L.X * -0.45 + (L.Y - y0) * -0.6) / 11.5 * 1.3, "Humo")  # la roca: alumbrada por abajo, por donde se quema
    L.pon((r < 11.5) & (np.abs(m - 0.5) < 0.055), 2, "Fuego")
    L.pon((r < 11.5) & (np.abs(m - 0.5) < 0.022), 1, "Fuego")
    L.pon((r < 11.5) & (L.Y - y0 < -6.5 - 1.2 * np.sin(L.X * 0.9 + giro)), 1, "Fuego")
    L.pon((r < 12.6) & (L.Y - y0 < -9 - 1.2 * np.sin(L.X * 0.9 + giro)), 0, "Fuego")
    L.limpia()
    L.contorno("Fuego")


@estampa("EstFuegoOnda", n=128, amplia=1, nota="el aro de fuego que corre por el piso, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    k = 1 - (1 - min(1, (i + 1) / 15)) ** 2.3
    fuera = 10 + 47 * k
    ancho = 20 * (1 - 0.88 * t) + 1.5
    pica = 5.0 * np.abs(np.sin(a * 9 + 0.7)) ** 1.5 + 3.4 * np.abs(np.sin(a * 16 + 2)) ** 2 + 2.0 * np.abs(np.sin(a * 29)) ** 2  # lengüitas hacia afuera
    o = fuera - 6 + pica
    d = (o - r) / ancho  # 0 en la orilla de afuera, 1 en la de adentro
    roto = 0.5 + 0.5 * np.sin(a * 13 + 3 * np.sin(a * 3)) * np.sin(a * 7 + 1.3)  # se corta parejo por toda la vuelta
    raya = ruido(np.cos(a) * 12 + 20, np.sin(a) * 12 + 20 - r * 0.05, 4)  # la lumbre se estira hacia adentro
    si = (d > 0) & (d < 0.62 + 0.55 * raya) & (roto > suave(0.55, 1.08, t))
    tono = np.select([d < 0.10, d < 0.26, d < 0.46, d < 0.68, d < 0.9], [2, 0, 1, 2, 3], 4) + t * 2.0
    L.pon(si, np.clip(tono, 0, 5), "Fuego")
    L.limpia()
    L.contorno("Fuego")
    if i <= 1:
        disco(L, 0, L.n / 2, (12, 9)[i], 0, "Fuego")


@estampa("EstFuegoTajo", amplia=2, nota="el tajo de lumbre: barre de izquierda a derecha por enfrente, visto por la espalda; el cuerpo va en el centro del cuadro")
def _(L, i, t):
    ex, ey = L.X / 22.5, (L.Y - 24) / 17.5
    rho, ang = np.hypot(ex, ey), np.degrees(np.arctan2(ey, ex))
    ang = np.where(ang < -90, ang + 360, ang)
    u = (204 - ang) / 228  # 0 donde empieza, 1 donde acaba
    cabeza, cola = -0.05 + 1.1 * suave(-0.02, 0.24, t), -0.1 + 1.0 * suave(0.14, 1.12, t) ** 1.15
    s = np.clip((u - cola) / max(cabeza - cola, 1e-3), 0, 1)
    gordo = 0.50 * np.sin(np.pi * np.clip(s, 0, 1)) ** 0.62 * np.clip((1 - s) * 9, 0, 1) ** 0.5 * (1 - 0.45 * suave(0.45, 1, t))
    atras = u + 0.16 * np.clip(rho - 1, 0, 1)  # las puntas de la lumbre se quedan atrás
    pica = np.abs(((atras * 9.5 + t * 1.2) % 1) - 0.5) * 2
    lengueta = (0.10 + 0.36 * pica ** 1.6 * (0.55 + 0.75 * ruido(atras * 9.5 + t * 1.2, t * 3, 3))) * np.sin(np.pi * np.clip(s, 0, 1)) ** 0.55
    dentro, fuera = 1 - gordo * 0.80, 1 + gordo * 0.12 + lengueta
    d = (rho - dentro) / np.maximum(fuera - dentro, 1e-3)
    si = (u > cola) & (u < cabeza) & (d > 0) & (d < 1) & (gordo > 0.02)
    come = ruido(L.X * 0.17, L.Y * 0.17 - t * 5, 7)
    si &= come > suave(0.5, 1.05, t) * 0.95 - 0.02
    tono = np.select([d < 0.08, d < 0.26, d < 0.42, d < 0.60, d < 0.80], [1, 0, 1, 2, 3], 4) + 2.2 * suave(0.35, 1, t)
    L.pon(si, np.clip(tono, 0, 5), "Fuego")
    if 1 <= i <= 4:  # el filo por delante
        q = np.radians(204 - 228 * min(cabeza, 1.0))
        estrella(L, 22.5 * np.cos(q) * 0.93, 24 + 17.5 * np.sin(q) * 0.93, (9, 11, 9, 6)[i - 1], 2.6, 4, 0.3, 0, "Fuego", 0.4)
    L.limpia()
    L.contorno("Fuego")
    r = np.random.RandomState(21)
    for j in range(16):  # chispas que se desprenden hacia afuera
        nace = r.uniform(0.05, 0.5)
        k = (t - nace) / 0.45
        if 0 <= k < 1:
            q, f = np.radians(204 - 228 * r.uniform(0.1, 0.95)), 1 + 0.32 * k + 0.1 * r.uniform()
            cuadro(L, 22.5 * np.cos(q) * f, 24 + 17.5 * np.sin(q) * f + 5 * k, 2.2 if k < 0.5 else 1.2, 1 + int(k * 3), "Fuego")


@estampa("EstFuegoSello", modo="fija", n=128, amplia=4, nota="el círculo de fuego del piso, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, "Fuego")
    aro(56, 58.5, 3); aro(53, 56, 1); aro(51.5, 53, 3)
    aro(37.5, 39, 3); aro(35.5, 37.5, 1); aro(34, 35.5, 3)
    for j in range(12):  # llamas de afuera, todas inclinadas hacia el mismo lado
        q = j / 12 * 2 * np.pi
        for g, tono in ((1.0, 3), (0.62, 2), (0.3, 0)):
            b = (a - q - 0.018 * (r - 58) + np.pi) % (2 * np.pi) - np.pi
            L.pon((r > 57) & (r < 58 + 5.5 * g ** 0.5) & (np.abs(b) * r < 5.2 * g * (1 - (r - 57) / (6.2 * g ** 0.5)).clip(0)), tono, "Fuego")
    for j in range(8):  # signos entre los dos aros: una llama y un cuadro con punto, como los de las ruinas
        q = (j + 0.5) / 8 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 45.3, -x * np.sin(q) + y * np.cos(q)
        if j % 2:
            L.pon((np.maximum(np.abs(u), np.abs(v)) < 5.2) & (np.maximum(np.abs(u), np.abs(v)) > 3.2), 2, "Fuego")
            L.pon(np.maximum(np.abs(u), np.abs(v)) < 1.6, 0, "Fuego")
        else:
            w = 4.4 * np.sqrt(np.clip((u + 5.6) / 5, 0, 1)) * np.clip((6 - u) / 9, 0, 1) ** 0.8
            L.pon(np.abs(v + 0.9 * np.sin(u * 0.7)) < w, 2, "Fuego")
            L.pon(np.abs(v + 0.9 * np.sin(u * 0.7)) < w - 2.4, 0, "Fuego")
    # adentro, un rombo escalonado como los de las ruinas, con una lumbre en cada esquina
    rombo = 3 * np.floor((np.abs(x) + 1.5) / 3) + 3 * np.floor((np.abs(y) + 1.5) / 3)
    L.pon((rombo >= 24) & (rombo <= 30) & (r < 34), 3, "Fuego")
    L.pon((rombo == 27) & (r < 34), 1, "Fuego")
    for j in range(4):
        q = j * np.pi / 2 + np.pi / 4
        u, v = x * np.cos(q) + y * np.sin(q) - 27.5, -x * np.sin(q) + y * np.cos(q)
        w = 4.6 * np.sqrt(np.clip((u + 5) / 4, 0, 1)) * np.clip((6 - u) / 9, 0, 1) ** 0.8
        L.pon((np.abs(v) < w) & (r < 34), 2, "Fuego")
        L.pon((np.abs(v) < w - 2.2) & (r < 34), 0, "Fuego")
    L.pon(r < 13.5, -1, "Fuego"); L.quita(r < 13.5)
    aro(11.5, 13.5, 1); aro(10.3, 11.5, 3)
    w = 6.4 * np.sqrt(np.clip((y + 8.5) / 6, 0, 1)) * np.clip((9.5 - y) / 14, 0, 1) ** 0.8  # la llama de en medio
    ola = x + 1.3 * np.sin(y * 0.5)
    L.pon((np.abs(ola) < w) & (r < 10), 3, "Fuego")
    L.pon((np.abs(ola) < w - 1.6) & (r < 10), 1, "Fuego")
    L.pon((np.abs(ola) < w - 3.4) & (r < 10), 0, "Fuego")
    L.contorno("Fuego", 5)


@estampa("EstFuegoEstela", n=32, amplia=4, nota="copo de lumbre que se achica sin echar humo: la cola de lo que vuela")
def _(L, i, t):
    r = np.random.RandomState(33)
    y0, q = L.n / 2, 1 - t
    for j in range(6):
        a, l, g = j / 6 * 2 * np.pi + r.uniform(-0.3, 0.3), r.uniform(3, 6.5), r.uniform(4.6, 6.8)
        k = np.clip(t * r.uniform(0.95, 1.2), 0, 1)
        bola(L, np.cos(a) * l * (0.5 + 0.8 * k), y0 + np.sin(a) * l * (0.5 + 0.8 * k), g * (1 - k) ** 0.7, 0.6 + 4.0 * t, "Fuego", volumen=1.3)
    if q > 0.45:
        disco(L, 0, y0, 6.5 * q, 1, "Fuego")
        disco(L, 0, y0, 4.6 * q, 0, "Fuego")
    L.limpia()
    L.contorno("Fuego", 5 if t < 0.8 else 6)


@estampa("EstFuegoQueda", modo="ciclo", n=24, amplia=4, nota="llamita suelta que se queda ardiendo en el piso")
def _(L, i, t):
    h = np.full((L.n, L.n), -1.0)
    for x, a, w, s in ((0, 21, 6.5, 0.3), (-5, 13, 4, 2.4), (5.5, 12, 4, 4.1)):
        h = np.maximum(h, lengua(L, t, x, 1.0, a, w, s))
    tono_llama(L, h, "Fuego", (0.0, 0.2, 0.4, 0.6, 0.85))
    L.limpia()
    L.contorno("Fuego")


@estampa("EstFuegoBocanada", n=32, amplia=4, nota="una bocanada de lumbre que se vuelve humo: colas, golpes chicos, orillas de una explosión")
def _(L, i, t):
    y0 = L.n * 0.46
    humo(L, t, 21, y0, [(0.52, "Fuego", 0.2, 3.3), (1, "Humo", 2.0, 4.8)])
    if t < 0.2:
        disco(L, 0, y0, 7 * (1 - t * 2.6), 0, "Fuego")
    L.limpia()
    L.contorno("Fuego")


@estampa("EstFuegoHuella", modo="fija", n=96, amplia=5, nota="el piso quemado con las grietas al rojo, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    orilla = 38 + 9 * ruido(np.cos(a) * 3 + 5, np.sin(a) * 3 + 5, 1) - 4 * np.abs(np.sin(a * 7 + 1)) ** 3
    m, trama = ruido(x * 0.22, y * 0.22, 2), (np.floor(L.X) + np.floor(L.Y)) % 2 == 0
    L.pon((r < orilla) & trama, 5, "Humo")  # la orilla se deshace en tablero
    L.pon(r < orilla - 5 - 4 * m, 5, "Humo")
    L.pon((r < orilla - 8 - 4 * m) & (m > 0.5), 4, "Humo")
    g = np.random.RandomState(6)

    def grieta(q, ang, largo, w0, d0):
        d = d0
        while d < largo:
            paso = g.uniform(3.5, 6)
            sig = q + paso * np.array([np.cos(ang), np.sin(ang)])
            w = w0 * (1 - d / largo) + 0.45
            u = np.clip(((x - q[0]) * (sig - q)[0] + (y - q[1]) * (sig - q)[1]) / (paso * paso), 0, 1)
            dist = np.hypot(x - q[0] - u * (sig - q)[0], y - q[1] - u * (sig - q)[1])
            L.pon((dist < w + 1.0) & (L.cual == L._id("Humo")), 5, "Fuego")
            L.pon(dist < w, 4 if d > largo * 0.7 else 3 if d > largo * 0.4 else 2, "Fuego")
            if d < largo * 0.4:
                L.pon(dist < w * 0.45, 1, "Fuego")
            if d > 8 and w0 > 1.2 and g.uniform() < 0.45:
                grieta(sig, ang + g.choice((-1, 1)) * g.uniform(0.6, 1.1), d + g.uniform(8, 15), 0.9, d)
            q, d = sig, d + paso
            ang += g.uniform(-0.5, 0.5)
    for j in range(8):
        grieta(np.zeros(2), (j + g.uniform(-0.3, 0.3)) / 8 * 2 * np.pi, g.uniform(26, 39), 1.7, 0.0)
    L.pon(r < 4.5, 1, "Fuego")
    L.pon(r < 2.8, 0, "Fuego")


@estampa("EstFuegoFenix", modo="ciclo", n=96, amplia=1, nota="el fénix de frente, aleteando, con la cabeza de lado: el centro del cuadro es su pecho")
def _(L, i, t):
    fase = 2 * np.pi * t
    aleteo, dobla = np.sin(fase), np.cos(fase)  # 1 = alas arriba
    x0, y0 = 0.0, 48.0 - 2.6 * np.sin(fase - 0.9)  # el cuerpo se hunde cuando suben las alas

    def pluma(abre, largo, onda, g, tono):  # una pluma larga de la cola: delgada, con una gota de lumbre en la punta
        s = np.clip((y0 - 4 - L.Y) / largo, -0.05, 1.05)
        cx = x0 + abre * np.clip(s, 0, 1) ** 1.5 + 2.6 * np.sin(s * 5 - fase + onda) * np.clip(s, 0, 1)
        w = (1.5 + 1.1 * (1 - s) + 3.6 * np.exp(-((s - 0.84) / 0.10) ** 2)) * g
        L.pon((s > 0) & (s < 0.72 + 0.28 * g ** 0.5) & (np.abs(L.X - cx) < w), tono, "Fuego")
    for abre, largo, onda in ((-19, 32, 0.7), (19, 32, 2.4), (-10, 38, 1.5), (10, 38, 3.2), (0, 43, 0.0)):
        for g, tono in ((1.0, 4), (0.68, 3), (0.40, 1)):
            pluma(abre, largo, onda, g, tono)
        s = 0.84
        cuadro(L, x0 + abre * s ** 1.5 + 2.6 * np.sin(s * 5 - fase + onda) * s, y0 - 4 - largo * s, 2.6, 0, "Fuego")  # el ojo de la pluma
    for lado in (-1, 1):
        hombro = np.array([x0 + lado * 3.4, y0 + 5.0])
        sube = np.radians(24 + 40 * aleteo)
        codo = hombro + 11.5 * np.array([lado * np.cos(sube), np.sin(sube)])
        baja = sube - np.radians(26 + 24 * dobla)  # la punta va atrasada: así se siente el aire
        punta = codo + 11.5 * np.array([lado * np.cos(baja), np.sin(baja)])
        plumas = []
        for k in range(13):  # de adentro hacia la punta, cada vez más largas y más abiertas
            f = k / 12
            de = hombro + (codo - hombro) * f * 2 if f < 0.5 else codo + (punta - codo) * (f * 2 - 1)
            hueso = sube if f < 0.5 else baja
            ang = hueso - np.radians(98 - 82 * f ** 1.3)
            plumas.append((de, np.arctan2(np.sin(ang), lado * np.cos(ang)), 11.5 + 9.5 * f + (2.0 if k % 2 else 0), f))
        for g, tono in ((1.0, 4), (0.74, 3), (0.46, 2), (0.24, 1)):
            for de, ang, largo, f in plumas:
                pico(L, *de, ang, -2.5, largo * (0.68 + 0.32 * g), 3.0 * g + 0.35, tono, "Fuego", 0.8, fase * 2 + f * 4)
        for de, ang, largo, f in plumas[::2]:  # plumas cortas de encima
            pico(L, *de, ang, -1.0, largo * 0.45, 1.5, 1, "Fuego")
        for a, b in ((hombro, codo), (codo, punta)):  # el hueso del ala, al rojo blanco
            v = b - a
            u = np.clip(((L.X - a[0]) * v[0] + (L.Y - a[1]) * v[1]) / (v @ v), 0, 1)
            d = np.hypot(L.X - a[0] - u * v[0], L.Y - a[1] - u * v[1])
            L.pon(d < 2.6, 1, "Fuego")
            L.pon(d < 1.4, 0, "Fuego")
    v = (L.Y - (y0 - 9)) / 19  # el pecho: ancho arriba, en punta abajo
    for g, tono in ((1.0, 3), (0.74, 2), (0.46, 1), (0.2, 0)):
        w = 7.4 * np.sin(np.pi * np.clip(v, 0, 1) ** 1.35) ** 0.8 * g
        L.pon((v > 0.42 - 0.42 * g) & (v < 0.62 + 0.38 * g) & (np.abs(L.X - x0) < w), tono, "Fuego")
    yc = y0 + 14.5
    u = np.clip((L.Y - (y0 + 5)) / 9, 0, 1)  # el cuello, en curva
    cuello = x0 + 1.6 * np.sin(u * np.pi)
    for g, tono in ((1.0, 3), (0.62, 1)):
        L.pon((L.Y > y0 + 4) & (L.Y < yc) & (np.abs(L.X - cuello) < 3.5 * g * (1.15 - 0.35 * u)), tono, "Fuego")
    for q, largo in ((2.65, 9), (2.2, 10.5), (1.75, 9)):  # la cresta, echada hacia atrás
        for g, tono in ((1.0, 4), (0.66, 3), (0.34, 1)):
            pico(L, x0, yc + 0.5, q, 0, largo * (0.7 + 0.3 * g), 2.0 * g, tono, "Fuego", 0.7, fase * 2)
    disco(L, x0 + 0.4, yc, 4.0, 3, "Fuego")
    disco(L, x0 + 0.6, yc + 0.3, 3.0, 1, "Fuego")
    b = L.X - x0 - 3.4  # el pico curvo
    L.pon((b > 0) & (b < 5.4) & (L.Y < yc + 1.7 - 0.12 * b * b) & (L.Y > yc - 1.5 - 0.10 * b * b + 0.42 * b), 2, "Fuego")
    L.pon((b > 0) & (b < 4.4) & (L.Y < yc + 1.7 - 0.12 * b * b) & (L.Y > yc + 0.6 - 0.12 * b * b), 0, "Fuego")
    L.limpia()
    L.contorno("Fuego")
    L.pon((np.abs(L.X - x0 - 1.7) < 1.1) & (np.abs(L.Y - yc - 0.9) < 1.1), 6, "Fuego")  # el ojo
    L.pon((np.abs(L.X - x0 - 2.2) < 0.6) & (np.abs(L.Y - yc - 1.4) < 0.6), 0, "Fuego")
    r = np.random.RandomState(14)
    for j in range(18):  # chispas que se le caen de las alas
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-34, 34) + 1.5 * np.sin(k * 8 + j), 50 - 34 * k, 2.2 if k < 0.6 else 1.1, 1 + int(k * 3), "Fuego")
