# Estampas de las runas: todo cuadrado. Bloques de piedra encendidos, marcos de luz dorada, monolitos con símbolos, el haz y el coloso.
import numpy as np
from estampas_base import *

P, R, T = "Piedra", "Runas", "Turquesa"


def bloque(L, x0, x1, y0, y1, tono=3.0, d=0.0, esc=P):
    """Un bloque de frente: orilla clara arriba y a la izquierda, honda abajo y a la derecha; con d, se le ven el techo y el costado."""
    X, Y = L.X, L.Y
    if d > 0:
        L.pon((Y > y1) & (Y <= y1 + d) & (X - (Y - y1) >= x0) & (X - (Y - y1) <= x1), tono - 1.8, esc)
        L.pon((X > x1) & (X <= x1 + d) & (Y - (X - x1) >= y0) & (Y - (X - x1) <= y1), tono + 1.8, esc)
    m = (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)
    L.pon(m, tono, esc)
    g = 1.2 if x1 - x0 > 6 else 0.9
    L.pon(m & ((X > x1 - g) | (Y < y0 + g)), tono + 1, esc)
    L.pon(m & ((X < x0 + g) | (Y > y1 - g)) & ~((X > x1 - g) & (Y < y1 - g)) & ~((Y < y0 + g) & (X > x0 + g)), tono - 1, esc)
    return m


def cubo(L, x, y, lado, calor=0.0, runa=-1, tono=3.0):
    """Cubo de piedra de 3/4: (x, y) = centro de su cara de enfrente. calor 0..1 = grietas encendidas; runa = qué signo lleva."""
    h = lado / 2
    if h < 0.8:
        return
    m = bloque(L, x - h, x + h, y - h, y + h, tono, lado * 0.26)
    if lado >= 10 and runa >= 0:
        k = 7 if lado < 15 else 10.5
        signo(L, x, y, runa, k, 2 if calor < 0.5 else 0, T)
    elif calor > 0.05 and lado >= 5:
        tn = 3.2 - 2.6 * calor
        zig = np.abs((L.X - x) + 0.6 * np.sin((L.Y - y) * 1.3 + x) * lado * 0.2) < max(0.6, lado * 0.07)
        L.pon(m & zig, tn, R)
        L.pon(m & (np.abs((L.Y - y) - (L.X - x) * 0.4 - lado * 0.1) < max(0.6, lado * 0.06)) & (L.X > x), tn, R)


def marco(L, x, y, r, w, tono, esc=R, rombo=False, aplasta=1.0):
    """Marco cuadrado de luz (o en rombo), de radio r y grueso w."""
    dx, dy = np.abs(L.X - x), np.abs(L.Y - y) / aplasta
    c = dx + dy if rombo else np.maximum(dx, dy)
    L.pon((c <= r) & (c > r - w), tono, esc)


def fogon(L, i, x0, y0, k=1.0):
    """Los dos primeros cuadros de los golpes de runas: un cuadro blanco con cuatro puntas."""
    g = (11, 18)[i] * k
    estrella(L, x0, y0, g + 13 * k, g * 0.42, 4, 0.0, 3, R)
    cuadro(L, x0, y0, g * 1.7, 2, R)
    estrella(L, x0, y0, g + 8 * k, g * 0.26, 4, 0.0, 0, R)
    cuadro(L, x0, y0, g * 1.3, 0, R)
    L.contorno(R, 4)


# ---------------------------------------------------------------- la figura
def _coloso(L, y0, nucleo, ojos):
    X, Y = L.X, L.Y
    for lado in (-1, 1):  # hombros: dos cubos enormes con su signo
        x0, x1 = (-46, -25) if lado < 0 else (25, 41)
        bloque(L, x0, x1, y0 + 28, y0 + 53, 3, 5)
        signo(L, (x0 + x1) / 2, y0 + 41, 2 if lado < 0 else 7, 14, 3 - 2 * ojos, T)
        bloque(L, x0 + 2, x1 - 2, y0 + 4, y0 + 27, 3.6, 4)  # brazo
    bloque(L, -23, 23, y0 - 12, y0 + 50, 3, 5)  # pecho
    for yy, corr in ((y0 + 12, 0), (y0 + 42, 9)):  # juntas de la piedra
        L.pon((np.abs(Y - yy) < 0.7) & (np.abs(X) < 22), 5, P)
        for xx in (-12 + corr, 6 + corr):
            L.pon((np.abs(X - xx) < 0.7) & (Y > yy) & (Y < yy + 9) & (np.abs(X) < 22), 5, P)
    bloque(L, -13, 13, y0 + 50, y0 + 55, 4.2)  # cuello
    bloque(L, -19, 19, y0 + 55, y0 + 67, 3.2, 5)  # quijada ancha
    bloque(L, -15.5, 15.5, y0 + 67, y0 + 84, 2.7, 5)  # cara
    bloque(L, -10, 10, y0 + 84, y0 + 89, 3, 3)  # su remate en escalones
    bloque(L, -4.5, 4.5, y0 + 90, y0 + 93, 3, 2)
    L.pon((np.abs(X) < 14) & (Y > y0 + 67.5) & (Y < y0 + 79), 6, R)  # las cuencas, hondas
    bloque(L, -2.6, 2.6, y0 + 65, y0 + 73, 2.6)  # nariz
    for lado in (-1, 1):
        ex, ey = X * lado - 7.6, Y - (y0 + 72.0)
        ojo = (ex > -4.8) & (ex < 5.2) & (ey > -2.8) & (ey < 1.6 + 0.5 * ex)  # la mirada, cortada por el ceño
        L.pon(ojo, 4.6 - 2.8 * ojos, T)
        L.pon(ojo & (np.abs(ex - 0.6) < 2.4) & (ey > -1.8) & (ey < 0.4 + 0.4 * ex), 4 - 4 * ojos, T)
        ceja = (ex > -7.6) & (ex < 8.8) & (ey > 1.6 + 0.5 * ex) & (ey < 7.4 + 0.5 * ex)
        L.pon(ceja, 2.6, P)
        L.pon(ceja & (ey < 3.0 + 0.5 * ex), 4.6, P)
        L.pon(ceja & (ey > 6.0 + 0.5 * ex), 1.2, P)
    zig = y0 + 60.5 + 1.3 * np.sign(np.sin(X * 0.62 + 0.9))  # la boca: una grieta con lumbre
    L.pon((np.abs(X) < 15) & (np.abs(Y - zig) < 1.9), 6, R)
    L.pon((np.abs(X) < 14) & (np.abs(Y - zig) < 1.0), 4 - 3.4 * nucleo, R)
    for lado in (-1, 1):  # dos colmillos de piedra
        v = (Y - (y0 + 57)) / 9.5
        L.pon((v > 0) & (v < 1) & (np.abs(X * lado - 9.5) < 2.7 * (1 - v)), 1.6 + 1.6 * (X * lado > 9.5), P)
    # el núcleo: marcos hondos con un cuadro al blanco en el corazón
    cy = y0 + 27
    c = np.maximum(np.abs(X), np.abs(Y - cy))
    seg = [((-13, 13), (-20, 22)), ((-20, 22), (-23, 34)), ((13, 13), (19, 20)), ((19, 20), (21, 36)), ((-13, -12), (-21, -18)), ((12, -13), (22, -22)), ((0, 13), (2, 22)), ((2, 22), (-3, 30))]
    for a, b in seg:  # grietas al rojo que salen de él
        linea(L, (a[0], cy + a[1]), (b[0], cy + b[1]), 1.5, 0.9, 5, R)
        linea(L, (a[0], cy + a[1]), (b[0], cy + b[1]), 0.8, 0.5, 4 - 2.6 * nucleo, R)
    L.pon(c < 14.5, 6, R)
    L.pon((c < 13.5) & (c > 11.6), 4 - 2.4 * nucleo, R)
    L.pon(c < 11.6, 5, R)
    L.pon((c < 9.4) & (c > 7.6), 4 - 2.6 * nucleo, R)
    L.pon(c < 5.6, 4 - 2.8 * nucleo, R)
    L.pon(c < 4.0, 3.6 - 3.6 * nucleo, R)
    if nucleo > 0.75:  # ya desborda: marcos de luz alrededor
        marco(L, 0, cy, 18, 1.4, 1, R)
        marco(L, 0, cy, 22.5, 1.2, 2, R)
        L.pon(c < 4, 0, R)


@estampa("EstRunasColoso", n=96, amplia=1, nota="el coloso de piedra: revienta el piso, se le encienden los ojos y el núcleo, y se desmorona en bloques; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.02) / 0.2, 0, 1)) ** 2.2
    rompe = suave(0.82, 1.0, t)
    nucleo = float(np.clip(0.15 + 0.85 * suave(0.28, 0.6, t) + 0.12 * np.sin(i * 2.4) * (t > 0.6), 0, 1))
    ojos = float(suave(0.2, 0.32, t))
    y0 = -84 * (1 - sube) + (1.5 if i in (4, 5) else 0)
    _coloso(L, y0, nucleo, ojos)
    L.quita(L.Y < 1)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 34, 5, 60, 24, 38)
    r = np.random.RandomState(3)
    for j in range(16):  # los bloques del piso que levanta al salir
        a, v, g = r.uniform(0.35, 2.8), r.uniform(26, 52), r.uniform(5, 10)
        k = (t - r.uniform(0, 0.06)) / 0.5
        if 0 < k < 1:
            cubo(L, np.cos(a) * v * k * 1.25, 2 + np.sin(a) * v * k * 1.5 - 60 * k * k, g * (1 - 0.4 * k), calor=1 - k)
    pie = 44 * sube * (1 - 0.5 * rompe)  # escombro al pie
    for j in range(11):
        x = (j - 5) * 8.6 + r.uniform(-2, 2)
        if abs(x) < pie:
            cubo(L, x, 2.5 + r.uniform(0, 2), r.uniform(5, 8.5), tono=3.4)
    L.quita(L.Y < 1)
    L.limpia(2)
    L.contorno(R)
    if i in (1, 2):
        estrella(L, 0, 6, (40, 34)[i - 1], (8, 5)[i - 1], 4, 0.0, 0, R, 0)
        L.quita(L.Y < 1)
    brasas(L, t, 9, 22, 40, R, 0, 20, cae=-18, desde=0.03)


@estampa("EstRunasPuno", modo="ciclo", n=48, amplia=2, nota="el puño del coloso, con los nudillos hacia ABAJO del cuadro (por donde pega) y su estela de luz hacia arriba")
def _(L, i, t):
    fase = 2 * np.pi * t
    late = 0.5 + 0.5 * np.sin(fase * 2)
    for j, x in enumerate((-13, -6, 1, 8, 14)):  # estela: tiras de luz que se quedan atrás
        alto = 12 + 7 * np.abs(np.sin(fase + j * 1.9))
        L.pon((np.abs(L.X - x) < 2.6) & (L.Y > 34) & (L.Y < 34 + alto), 3, R)
        L.pon((np.abs(L.X - x) < 1.4) & (L.Y > 34) & (L.Y < 30 + alto), 1, R)
    bloque(L, -11, 9, 32, 39, 3.6, 3)  # muñeca
    L.pon((np.abs(L.Y - 34.5) < 1.6) & (L.X >= -11) & (L.X <= 9), 2, R)  # su aro de oro
    L.pon((np.abs(L.Y - 34.5) < 0.6) & (L.X >= -11) & (L.X <= 9), 0.4 + late, R)
    bloque(L, -17, 16, 20, 32, 2.8, 4)  # el dorso
    signo(L, -6.5, 26, 3, 9, 2.4 - 2 * late, T)
    for j, x in enumerate((-18.0, -9.2, -0.4, 8.4)):  # cuatro dedos doblados: el nudillo sobresale y abajo se mete la punta
        baja = (1.2, 0, 0, 1.2)[j]
        bloque(L, x, x + 7.6, 11.5 + baja, 21.5, 2.5, 0)
        bloque(L, x + 0.4, x + 7.2, 3.5 + baja, 11.0 + baja, 3.4, 0)
        L.pon((np.abs(L.X - x + 0.5) < 0.6) & (L.Y > 4) & (L.Y < 21), 3.4 - 2 * late, R)  # entre los dedos, la lumbre
    L.pon((np.abs(L.Y - 21.8) < 0.7) & (L.X > -18) & (L.X < 16), 5, P)
    bloque(L, 3, 20, 13.5, 20.5, 2.0, 3)  # el pulgar, cruzado
    L.pon((np.abs(L.X - 11.5) < 0.6) & (L.Y > 14) & (L.Y < 20.5), 4.6, P)
    L.pon((L.Y < 3.2) & (L.Y > 1.6 - 1.0 * late) & (L.X > -17) & (L.X < 15), 1, R)  # la punta al blanco
    L.limpia(2)
    L.contorno(R)
    r = np.random.RandomState(5)
    for j in range(8):
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-20, 20), 18 + 28 * k, 2.2 if k < 0.6 else 1.2, 1 + int(k * 3), R)


# ---------------------------------------------------------------- los golpes
@estampa("EstRunasEstalla", amplia=2, nota="el bloque que revienta: un marco de luz dorada se abre y los cubos de piedra encendidos salen volando")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogon(L, i, x0, y0)
    crece = 1 - (1 - np.clip((t - 0.04) / 0.4, 0, 1)) ** 2.6
    apaga = suave(0.55, 1.0, t)
    perim = np.arctan2(L.Y - y0, L.X - x0)
    roto = np.mod(perim * 7 / np.pi + 0.3, 1.0) > apaga * 1.1 - 0.05  # el marco se corta en rayitas al apagarse
    if t < 0.5:  # cuatro haces rectos
        g = 30 * crece
        for ang in (0, np.pi / 2, np.pi, -np.pi / 2):
            pico(L, x0, y0, ang, 4, g + 4, 4.5 * (1 - t * 2), 3, R)
            pico(L, x0, y0, ang, 4, g, 2.4 * (1 - t * 2), 0, R)
    for r0, w, rombo, tonos in ((8 + 22 * crece, 5.5 * (1 - 0.8 * t) + 1, False, (3, 1, 0)), (4 + 21 * crece * crece, 4 * (1 - 0.8 * t) + 0.8, True, (4, 2, 1))):
        dx, dy = np.abs(L.X - x0), np.abs(L.Y - y0)
        c = (dx + dy) * 0.74 if rombo else np.maximum(dx, dy)
        for g, tono in zip((1.0, 0.68, 0.34), tonos):
            L.pon((c <= r0 - w * (1 - g) * 0.5) & (c > r0 - w + w * (1 - g) * 0.5) & roto, min(5, tono + 2.2 * apaga), R)
    r = np.random.RandomState(17)
    piezas = []
    for j in range(11):
        a = (j + r.uniform(-0.3, 0.3)) / 11 * 2 * np.pi
        piezas.append((r.uniform(), a, r.uniform(15, 27), r.uniform(8.5, 14.5), r.randint(0, 8) if j % 3 == 0 else -1))
    for z, a, lejos, lado, runa in sorted(piezas):  # los cubos
        k = np.clip((t - 0.05) / 0.95, 0, 1)
        s = 1 - (1 - k) ** 2.4
        x, y = x0 + np.cos(a) * lejos * s * 1.05, y0 + np.sin(a) * lejos * s + 5 * s - 13 * k * k
        cubo(L, x, y, lado * (0.55 + 0.45 * min(1, k * 5)) * (1 - 0.75 * suave(0.6, 1, t)), calor=1 - k * 1.3, runa=runa)
    if t < 0.42:
        q = 1 - t / 0.42
        cuadro(L, x0, y0, 18 * q + 3, 1, R)
        cuadro(L, x0, y0, 12 * q + 1, 0, R)
    L.limpia(2)
    L.contorno(R)
    brasas(L, t, 5, 24, 31, R, x0, y0)


@estampa("EstRunasBrota", amplia=2, nota="el monolito que sale del piso: sus signos se prenden de abajo hacia arriba y se desmorona; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.03) / 0.2, 0, 1)) ** 2.4
    rompe = suave(0.7, 1.0, t)
    y0 = -60 * (1 - sube)
    bloque(L, -10, 9, y0 - 4, y0 + 52, 3, 5)
    bloque(L, -12.5, 11.5, y0 + 52, y0 + 58, 2.6, 5)  # su remate
    L.pon((np.abs(L.Y - (y0 + 49.5)) < 1.2) & (L.X >= -10) & (L.X <= 9), 2, R)
    for yy in (y0 + 17.5, y0 + 34.5):
        L.pon((np.abs(L.Y - yy) < 0.6) & (L.X >= -10) & (L.X <= 9), 5, P)
    for j, yy in enumerate((y0 + 9, y0 + 26, y0 + 42)):  # los tres signos
        luz = suave(0.16 + j * 0.09, 0.24 + j * 0.09, t)
        c = np.maximum(np.abs(L.X + 0.5), np.abs(L.Y - yy))
        L.pon(c < 6.6, 5, P)
        signo(L, -0.5, yy, (1, 6, 3)[j], 10.5, 3.4 - 3.4 * luz, T)
        if luz > 0.9 and t < 0.75:
            L.pon((c < 6.6) & (L.tono == 5) & (L.cual == L._id(P)), 5, T)
    if t > 0.5:  # grietas al rojo antes de romperse
        for a, b in (((-9, 6), (-3, 17)), ((-3, 17), (4, 20)), ((4, 20), (8, 33)), ((-9, 44), (-2, 36)), ((-2, 36), (2, 27))):
            linea(L, (a[0], y0 + a[1]), (b[0], y0 + b[1]), 0.9, 0.7, 2, R)
    L.quita(L.Y < 1)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 20, 4, 30, 15, 36)
    if t < 0.6:  # el marco de luz en el piso, visto de lado
        q = suave(0, 0.3, t)
        marco(L, 0, 3.5, 12 + 16 * q, 2.4 * (1 - t / 0.6) + 0.8, 1, R, True, 0.22)
    r = np.random.RandomState(6)
    for j in range(9):  # los bloques que avienta al salir
        a, v, g = r.uniform(0.5, 2.64), r.uniform(18, 30), r.uniform(4, 7.5)
        k = (t - r.uniform(0, 0.05)) / 0.5
        if 0 < k < 1:
            cubo(L, np.cos(a) * v * k * 1.3, 2 + np.sin(a) * v * k * 1.5 - 42 * k * k, g * (1 - 0.4 * k), calor=1 - k)
    for x, g in ((-17, 6), (-12, 4.5), (15, 6.5), (21, 4.5)):
        if sube > 0.6 and rompe < 0.7:
            cubo(L, x, 1 + g / 2, g, tono=3.4)
    L.quita(L.Y < 1)
    if i in (1, 2):
        estrella(L, 0, 6, (30, 25)[i - 1], (7, 4)[i - 1], 4, 0.0, 0, R, 0)
        L.quita(L.Y < 1)
    L.limpia(2)
    L.contorno(R)
    brasas(L, t, 9, 14, 24, R, 0, 14, cae=-22, desde=0.04)


class _Gordo:
    """El mismo lienzo visto en cuadros de `g` pixeles: lo que se pinte con él sale hecho de bloques."""
    def __init__(self, L, g):
        self.n = L.n
        self.X, self.Y = (np.floor(L.X / g) + 0.5) * g, (np.floor(L.Y / g) + 0.5) * g


@estampa("EstRunasTajo", amplia=2, nota="el tajo de bloques: filo de luz dorada por dentro y piedras cuadradas por fuera")
def _(L, i, t):
    G = _Gordo(L, 4)

    def orilla(atras, t):
        return np.floor(ruido(atras * 6 + t * 0.8, 3, 5) * 3.99) / 3
    m = medialuna(G, t, orilla, grueso=0.52, come=0)
    fino = medialuna(L, t, lambda a, t: 0 * a, grueso=0.4, come=0)
    d, si = m["d"], m["si"]
    come = ruido(G.X * 0.11, G.Y * 0.11 - t * 4, 7) > suave(0.5, 1.05, t) * 0.95 - 0.02  # se desmorona por bloques
    si = si & come
    bx, by = np.floor(L.X / 4), np.floor(L.Y / 4)
    cada = ruido(bx * 0.9 + 3, by * 0.9 + 7, 2)  # cada bloque, su tono
    L.pon(si, 2.4 + 1.8 * cada + 1.2 * suave(0.5, 1, t), P)
    junta = (np.mod(L.X, 4) < 1) | (np.mod(L.Y, 4) < 1)
    L.pon(si & junta, 5, P)
    L.pon(si & ~junta & (np.mod(L.X, 4) < 2) & (np.mod(L.Y, 4) >= 3), 1.6 + 1.8 * cada, P)
    calor = si & (cada > 0.62) & (d < 0.7)  # algunos van encendidos
    L.pon(calor & ~junta, 2.4 + 2.2 * suave(0.4, 1, t), R)
    df = fino["d"]
    luz = fino["si"] & come
    tono = np.select([df < 0.12, df < 0.42, df < 0.7], [1, 0, 1], 2) + 2.4 * suave(0.4, 1, t)
    L.pon(luz, np.clip(tono, 0, 5), R)
    if 1 <= i <= 4:
        x, y = m["punta"](m["cabeza"], 0.93)
        estrella(L, x, y, (9, 11, 9, 6)[i - 1], 2.6, 4, 0.0, 0, R, 0)
    L.limpia(2)
    L.contorno(R)
    r = np.random.RandomState(21)
    for j in range(12):  # bloques sueltos
        nace = r.uniform(0.05, 0.5)
        k = (t - nace) / 0.5
        if 0 <= k < 1:
            x, y = m["punta"](r.uniform(0.1, 0.95), 1.05 + 0.3 * k + 0.1 * r.uniform())
            if j % 2:
                cubo(L, x, y - 8 * k * k, 5.5 * (1 - 0.5 * k), calor=1 - k)
            else:
                cuadro(L, x, y - 8 * k * k, 2.2 if k < 0.5 else 1.2, 1 + int(k * 3), R)


@estampa("EstRunasAura", modo="ciclo", n=48, amplia=2, nota="marcos de luz dorada que suben alrededor del cuerpo, con bloques que flotan: va detrás de él")
def _(L, i, t):
    fase = 2 * np.pi * t
    alto = 15 + 6 * np.sin(L.X * 0.9 + fase) * np.sin(L.X * 0.37 - fase) + 9 * (1 - (L.X / 17) ** 2)  # la cortina de luz
    cort = (np.abs(L.X) < 17) & (L.Y >= 1) & (L.Y < alto)
    trama = (np.floor(L.X) + np.floor(L.Y)) % 2 == 0
    L.pon(cort & (L.Y < alto * 0.55), 3, R)
    L.pon(cort & (L.Y < alto * 0.3), 2, R)
    L.pon(cort & (L.Y >= alto * 0.55) & trama, 3, R)
    L.pon(cort & (np.mod(L.X + 1.5, 5.0) < 1.2) & (L.Y < alto * 0.8), 1, R)
    for j in range(3):  # los marcos que suben, vistos de lado
        k = (t + j / 3) % 1
        y, w = 3 + 33 * k, 21 * (1 - 0.45 * k)
        marco(L, 0, y, w, 3.2 * (1 - k) + 1, 1 + 2 * k, R, True, 0.26)
        if k < 0.6:
            marco(L, 0, y, w - 1, 1.2, 0, R, True, 0.26)
    r = np.random.RandomState(8)
    for j in range(6):  # bloques que flotan hacia arriba
        k = (t + r.uniform()) % 1
        g = r.uniform(4.5, 7)
        cubo(L, r.uniform(-18, 16) + 1.5 * np.sin(fase + j), 6 + 36 * k, g * min(1, k * 5, (1 - k) * 4), calor=1 - k)
    L.limpia(2)
    L.contorno(R)
    for j in range(8):
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-20, 20), 8 + 38 * k, 1.8, 1 + int(k * 3), R)


@estampa("EstRunasQueda", modo="ciclo", n=24, amplia=4, nota="un cubo de piedra con su signo encendido que flota sobre un marco de luz")
def _(L, i, t):
    sube = 1.2 * np.sin(2 * np.pi * t)
    late = 0.5 + 0.5 * np.sin(4 * np.pi * t)
    marco(L, 0, 2.5, 9.5, 2.2, 2, R, True, 0.24)
    marco(L, 0, 2.5, 8.5, 0.9, 0 if late > 0.5 else 1, R, True, 0.24)
    bloque(L, -6.5, 3.5, 6.5 + sube, 16.5 + sube, 3, 3)
    signo(L, -1.5, 11.5 + sube, 5, 7, 2 - 2 * late, T)
    L.limpia(2)
    L.contorno(R)


@estampa("EstRunasBola", modo="ciclo", n=48, amplia=2, nota="la piedra tallada que vuela: un cubo con su signo encendido entre dos marcos de luz que giran; el centro del cuadro es su centro")
def _(L, i, t):
    y0 = L.n / 2
    late = 0.5 + 0.5 * np.sin(4 * np.pi * t)
    q = 0.5 + 0.5 * np.sin(2 * np.pi * t)
    for r0, rombo, tono in ((19.5 + 2.5 * q, False, 2), (20.5 - 2.5 * q, True, 3)):
        dx, dy = np.abs(L.X), np.abs(L.Y - y0)
        c = (dx + dy) * 0.72 if rombo else np.maximum(dx, dy)
        L.pon((c <= r0) & (c > r0 - 3.4), tono + 1, R)
        L.pon((c <= r0 - 0.9) & (c > r0 - 2.5), tono - 1, R)
    for j in range(4):  # chispas cuadradas en las esquinas
        a = np.pi / 4 + j * np.pi / 2 + 2 * np.pi * t / 4
        cuadro(L, 21 * np.cos(a), y0 + 21 * np.sin(a), 3.4, 0, R)
    bloque(L, -10, 6, y0 - 9, y0 + 7, 2.8, 5)
    L.pon((np.abs(L.Y - (y0 - 1)) < 0.6) & (L.X > -10) & (L.X < 6) & (np.abs(L.X + 2) > 7), 5, P)
    c = np.maximum(np.abs(L.X + 2), np.abs(L.Y - (y0 - 1)))
    L.pon(c < 6.2, 5, P)
    signo(L, -2, y0 - 1, 0, 10.5, 1.6 - 1.6 * late, T)
    L.limpia(2)
    L.contorno(R)


@estampa("EstRunasOnda", n=128, amplia=1, nota="el marco cuadrado de luz que corre por el piso, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    _, _, k, fuera, ancho = aro_que_corre(L, i, 15.0)
    c = np.maximum(np.abs(x), np.abs(y))
    per = np.where(np.abs(x) > np.abs(y), y, x)  # por dónde va cada punto de su lado
    roto = np.mod(per + 200, 13.0) > 13 * suave(0.5, 1.05, t) - 0.5
    d = (fuera - c) / ancho
    tono = np.select([d < 0.16, d < 0.3, d < 0.4, d < 0.56], [3, 2, 0, 2], 3) + 2.4 * suave(0.35, 1, t)
    L.pon((d > 0) & (d < 0.78) & (c > fuera * 0.5) & roto, np.clip(tono, 0, 5), R)
    L.pon((c > fuera + 2.5) & (c < fuera + 2.5 + 2.6 * (1 - t) + 0.8) & roto, np.clip(2 + 3 * t, 0, 5), R)  # un marco delgado por delante
    dentro = fuera - ancho - 4
    if dentro > 8:  # y otro por detrás, que se queda
        L.pon((c < dentro) & (c > dentro - 1.6) & (np.mod(per + 200, 8.0) > 3 + 4 * t), 3 + 2 * t, R)
    for sx in (-1, 1):  # un bloque encendido en cada esquina
        for sy in (-1, 1):
            g = 9 * (1 - 0.7 * t)
            cx, cy = sx * (fuera - 1), sy * (fuera - 1)
            m = np.maximum(np.abs(x - cx), np.abs(y - cy))
            L.pon(m < g * 0.5 + 1, 3, R)
            L.pon(m < g * 0.5, np.clip(0.4 + 4 * suave(0.3, 1, t), 0, 5), R)
    L.limpia()
    L.contorno(R)


@estampa("EstRunasSello", modo="fija", n=128, amplia=4, nota="el sello de las runas: marcos cuadrados, un rombo, signos turquesa y la espiral cuadrada, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    c, rb = np.maximum(np.abs(x), np.abs(y)), np.abs(x) + np.abs(y)

    def cuad(r0, r1, tono, que=c, esc=R):
        L.pon((que >= r0) & (que <= r1), tono, esc)
    cuad(55.5, 58.5, 3); cuad(52.5, 55.5, 2); cuad(51, 52.5, 3)
    cuad(72.5, 75, 3, rb); cuad(70, 72.5, 2, rb); cuad(68.6, 70, 3, rb)  # el rombo, que asoma en los lados
    L.quita((c > 58.5))
    for sx in (-1, 1):  # esquinas: un bloque con su signo
        for sy in (-1, 1):
            m = np.maximum(np.abs(x - sx * 43.5), np.abs(y - sy * 43.5))
            L.quita(m < 10.5)
            L.pon((m < 9.5) & (m > 7.6), 3, R)
            signo(L, sx * 43.5, L.n / 2 + sy * 43.5, (1, 3, 5, 6)[(sx > 0) * 2 + (sy > 0)], 10.5, 2, T)
    cuad(30.5, 33, 3); cuad(28.6, 30.5, 2)
    for j, (dx, dy) in enumerate(((0, 1), (1, 0), (0, -1), (-1, 0))):  # un signo en cada lado, entre el rombo y el marco de adentro
        signo(L, dx * 41.5, L.n / 2 + dy * 41.5, (2, 4, 7, 2)[j], 10.5, 1, T)
        for q in (-1, 1):
            cuadro(L, dx * 41.5 + dy * q * 12.5, L.n / 2 + dy * 41.5 + dx * q * 12.5, 3.2, 2, R)
    L.quita(c < 28.6)
    for r0 in (25.5, 21.5):
        L.pon((rb <= r0 * 1.4) & (rb > r0 * 1.4 - 2.2) & (c < 28.6), 3, R)
    L.quita(c < 19.5)
    cuad(17.5, 19.5, 3); cuad(16, 17.5, 2)
    signo(L, 0, L.n / 2, 2, 28, 3, R)  # la espiral cuadrada del centro
    signo(L, 0, L.n / 2, 2, 28, 2, R)
    k = 4.0
    ii, jj = np.floor(x / k + 3.5), np.floor(y / k + 3.5)
    borde = (np.mod(x / k + 3.5, 1) < 0.2) | (np.mod(y / k + 3.5, 1) < 0.2)
    L.pon((c < 14) & (L.tono == 2) & borde, 4, R)
    L.contorno(R, 5)


@estampa("EstRunasHuella", modo="fija", n=96, amplia=5, nota="el piso roto en losas cuadradas con la luz dorada por las juntas, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    g = 11.0
    bx, by = np.floor(x / g + 0.5), np.floor(y / g + 0.5)
    r = np.hypot(bx, by) * g
    azar = ruido(bx * 1.7 + 11, by * 1.7 + 5, 3)
    hay = r < 30 + 14 * azar
    # cada losa, movida de su sitio
    ox, oy = (ruido(bx * 2.3, by * 1.9, 5) - 0.5) * 3.2, (ruido(bx * 1.3 + 9, by * 2.7, 6) - 0.5) * 3.2
    u, v = x - bx * g - ox * (r > 6), y - by * g - oy * (r > 6)
    m = np.maximum(np.abs(u), np.abs(v))
    lado = g * 0.5 - 0.8 - 1.4 * (r > 30)
    luz = hay & (r < 27)
    L.pon(luz & (np.maximum(np.abs(x - bx * g), np.abs(y - by * g)) <= g * 0.5), np.clip(1 + r / 9, 1, 4.4), R)  # la luz de las juntas
    L.pon(luz & (r < 9) & (np.maximum(np.abs(x - bx * g), np.abs(y - by * g)) <= g * 0.5), 0, R)
    losa = hay & (m < lado)
    L.pon(losa, 2.8 + 1.6 * azar, P)
    L.pon(losa & ((u < -lado + 1.3) | (v > lado - 1.3)), 1.6 + 1.4 * azar, P)
    L.pon(losa & ((u > lado - 1.3) | (v < -lado + 1.3)), 5, P)
    L.pon(losa & (azar > 0.62) & (m < lado - 2.6) & (m > lado - 3.9), 3, R)  # algunas llevan su marco encendido
    L.pon(hay & (r < 9) & (m < lado - 1), 1, R)
    L.pon(hay & (r < 9) & (m < lado - 2.5), 0, R)
    L.contorno(R, 6)


@estampa("EstRunasBocanada", n=32, amplia=4, nota="bloques de piedra y polvo cuadrado que saltan y se achican")
def _(L, i, t):
    r = np.random.RandomState(12)
    y0 = L.n * 0.46
    for j in sorted(range(7), key=lambda j: r.uniform()):
        a, l, g = j / 7 * 2 * np.pi + r.uniform(-0.3, 0.3), r.uniform(3, 9), r.uniform(6, 10)
        k = np.clip(t * 1.1 - r.uniform(0, 0.1), 0, 1)
        if k >= 1:
            continue
        s = 1 - (1 - k) ** 2
        cubo(L, np.cos(a) * l * (0.3 + s), y0 + np.sin(a) * l * (0.3 + s) + 3 * s - 6 * k * k, g * (0.6 + 0.4 * min(1, k * 4)) * (1 - 0.8 * suave(0.5, 1, k)), calor=1 - k * 1.6, tono=3 + k)
    if t < 0.25:
        cuadro(L, 0, y0, 12 * (1 - t * 2.6), 0, R)
    L.limpia(2)
    L.contorno(R)


@estampa("EstRunasEstela", n=32, amplia=4, nota="marco de luz dorada que se achica y suelta cuadritos: la cola de lo que vuela")
def _(L, i, t):
    r = np.random.RandomState(33)
    y0, q = L.n / 2, 1 - t
    marco(L, 0, y0, 11 * q + 1.5, 3.2 * q + 0.8, 2 + 3 * t, R, i % 2 == 1)
    if q > 0.35:
        marco(L, 0, y0, 9.6 * q + 1, 1.6 * q, 1 if t > 0.3 else 0, R, i % 2 == 1)
    for j in range(6):
        a, l = j / 6 * 2 * np.pi + r.uniform(-0.3, 0.3), r.uniform(6, 12)
        cuadro(L, np.cos(a) * l * (0.4 + 0.7 * t), y0 + np.sin(a) * l * (0.4 + 0.7 * t), 3.4 * q + 0.6, 1 + 3 * t, R)
    L.limpia(2)
    L.contorno(R, 5 if t < 0.8 else 6)


@estampa("EstRunasHaz", amplia=2, nota="el haz dorado, grueso y con el corazón blanco, de arriba a abajo del cuadro; lo recorren marcos cuadrados y revienta abajo")
def _(L, i, t):
    abre = (0.2, 0.6, 1.0, 1.0, 1.0, 0.95, 0.9, 0.82, 0.72, 0.62, 0.5, 0.4, 0.3, 0.2, 0.12, 0.05)[i]
    w = 10.5 * abre
    d = np.abs(L.X)
    paso = np.floor((L.Y + i * 3) / 4)  # orilla escalonada que corre
    esc = 1.6 * (np.mod(paso, 2) == 0)
    roto = (np.mod(L.Y + i * 5, 14.0) > 14 * suave(0.6, 1.0, t)) | (i < 9)
    largo = (L.Y >= 5) & (L.Y <= 63)
    L.pon(largo & roto & (d < w + esc), 4, R)
    L.pon(largo & roto & (d < w * 0.86 + esc * 0.5), 3, R)
    L.pon(largo & roto & (d < w * 0.68), 2, R)
    L.pon(largo & roto & (d < w * 0.5), 1, R)
    L.pon(largo & roto & (d < w * 0.3), 0 if i < 11 else 1, R)
    if 2 <= i <= 11:  # los marcos que corren por el haz, vistos de canto
        for j in range(4):
            y = 61 - ((i * 8.0 + j * 14.5) % 56)
            g = w + 5.5
            L.pon((np.abs(L.Y - y) < 1.9) & (d < g + 1), 4, R)
            L.pon((np.abs(L.Y - y) < 1.0) & (d < g), 1, R)
            for s in (-1, 1):
                cuadro(L, s * g, y, 4.2, 0, R)
        for j in range(7):  # cuadritos que se le desprenden
            y = 60 - ((i * 6.0 + j * 9.0) % 54)
            cuadro(L, (w + 5 + (j * 37 % 7)) * (1 if j % 2 else -1), y, 2.6, 2, R)
    if 1 <= i <= 10:  # el reventón abajo: cuadrado
        g = (9, 14, 16, 16, 15, 14, 12, 10, 8, 6)[i - 1]
        estrella(L, 0, 8, g + 8, g * 0.3, 4, 0.0, 3, R, 0)
        cuadro(L, 0, 8, g * 1.5, 3, R)
        cuadro(L, 0, 8, g * 1.15, 1, R)
        cuadro(L, 0, 8, g * 0.8, 0, R)
        L.quita(L.Y < 1)
    L.limpia(2)
    L.contorno(R)
