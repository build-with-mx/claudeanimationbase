# Estampas del Dios Olvidado (el jefe final). Dos idiomas: la LUZ (crema → oro → ámbar → café quemado de orilla) se levanta en columnas
# cuadradas, soles de rayos escalonados y láminas de oro; la SOMBRA (orilla lila → violeta → índigo → casi negra por dentro) va a ras del
# piso, en tinta con filo y picos bajos. Lo que pide su cuerpo con el color de otro jefe va en gris, para teñirlo.
import numpy as np
from estampas_base import *

ESCALAS["Dios"] = [C(x) for x in "FFFBEA FFE9A0 FFCB4E F09C22 B8661A 6E3814 2A140A".split()]
ESCALAS["DiosS"] = [C(x) for x in "F4ECFF CFA2FF 9A52FF 5A22C8 2C1078 140838 05030E".split()]
ESCALAS["DiosG"] = [C(x) for x in "FFFFFF E2E2E2 BCBCBC 909090 646464 3C3C3C 1A1A1A".split()]
ESCALAS["DiosLapis"] = [C(x) for x in "DCE8FF 9CB8FF 5C82F0 3050C8 1C3090 101C58 080C26".split()]
LUZ, SOMBRA, GRIS, LAPIS, JADE = "Dios", "DiosS", "DiosG", "DiosLapis", "Dragon"
TRES = (("", LUZ), ("S", SOMBRA), ("G", GRIS))


def varias(nombre, cuales=TRES, **kw):
    """Registra el mismo dibujo en varias escalas. La función recibe (L, i, t, e): e = su escala."""
    def deco(fn):
        for suf, e in cuales:
            estampa(f"EstDios{suf}{nombre}", **kw)(lambda L, i, t, e=e: fn(L, i, t, e))
        return fn
    return deco


def azar(sem, n):
    return np.random.RandomState(sem).rand(n)


def gordo(L, q):
    """Las coordenadas en cuadros de q pixeles: lo que se pinte con ellas sale en escalones."""
    return (np.floor(L.X / q) + 0.5) * q, (np.floor(L.Y / q) + 0.5) * q


def sol(L, x, y, r, largos, ancho, tono, e, q=2, giro=0.0, hueco=0.0):
    """Rayos escalonados y disparejos alrededor de (x, y): uno por cada largo de la lista (cuenta impar). Nacen en `hueco` y se adelgazan en escalones."""
    X, Y = gordo(L, q)
    dx, dy = X - x, Y - y
    R, a = np.hypot(dx, dy), np.arctan2(dy, dx) - giro
    n = len(largos)
    s = 2 * np.pi / n
    k = np.mod(np.floor(a / s + 0.5), n).astype(int)
    b = a - np.floor(a / s + 0.5) * s
    l = np.asarray(largos, float)[k]
    u, v = R * np.cos(b), np.abs(R * np.sin(b))
    paso = np.ceil(np.clip(1 - (u - r) / np.maximum(l - r, 1e-3), 0, 1) * 3) / 3
    L.pon((u >= max(hueco, 0)) & (u <= l) & (v <= ancho * paso + 0.01) & (R >= hueco), tono, e)


def lamina(L, x, y, lado, giro, tono, e, canto=None):
    """Una lámina cuadrada de oro que vuela: se ve de canto según `giro` (0 = de frente, 1 = pura raya)."""
    w, h = lado / 2, max(0.6, lado / 2 * (1 - giro))
    si = (np.abs(L.X - x) <= w) & (np.abs(L.Y - y) <= h)
    L.pon(si, tono, e)
    if canto is not None and h > 1.2:
        L.pon(si & (L.Y - y > h - 1.2), canto, e)


def laminas(L, t, sem, n, abre, e, x0=0.0, y0=0.0, cae=14.0, lado=(2.5, 5.0), tonos=(1, 2, 3)):
    """Láminas que salen volando desde (x0, y0), giran y caen."""
    r = np.random.RandomState(sem)
    for _ in range(n):
        a, v, g, f, l = r.uniform(0.15, np.pi - 0.15), r.uniform(0.5, 1.0), r.uniform(0, 1), r.uniform(0.6, 1.4), r.uniform(*lado)
        d = abre * v * (1 - (1 - t) ** 2)
        x, y = x0 + np.cos(a) * d, y0 + np.sin(a) * d - cae * t * t * f
        k = l * (1 - 0.6 * t)
        if k > 1.0:
            lamina(L, x, y, k, abs(np.sin(g * 6 + t * 9 * f)), tonos[int(g * 2.99)], e, canto=0)


def greca(u, v, paso=8, alto=6):
    """Greca recta (onda cuadrada de trazo de 2): u a lo largo, v de 0 a `alto`."""
    k = np.mod(u, paso)
    arriba, abajo = (v >= alto - 2) & (v < alto), (v >= 0) & (v < 2)
    return ((k < paso / 2 + 2) & arriba) | ((k >= paso / 2) & abajo & (k < paso + 2)) | ((v >= 0) & (v < alto) & ((k < 2) | ((k >= paso / 2) & (k < paso / 2 + 2))))


def picos_bajos(L, t, e, base=0.0, n=9, alto=28.0, ancho=128.0, sem=3, ola=True):
    """Un campo de picos bajos como oleaje de tinta: casi negros por dentro, con la orilla que quema. `t` 0..1: brotan en ola, aguantan y se hunden."""
    g = azar(sem, n * 3)
    for k in range(n):
        x = (k + 0.5 + (g[k] - 0.5) * 0.6) / n * ancho - ancho / 2
        cuando = (k / n * 0.22 if ola else 0) + g[n + k] * 0.06
        sube = np.clip((t - cuando) / 0.16, 0, 1)
        baja = np.clip((t - 0.52 - g[2 * n + k] * 0.2) / 0.3, 0, 1)
        h = alto * (0.45 + 0.55 * g[2 * n + k]) * (1 - (1 - sube) ** 2) * (1 - baja ** 2)
        if h < 2:
            continue
        w = ancho / n * (0.62 + 0.3 * g[k])
        lean = (g[n + k] - 0.5) * 0.5
        yy = np.clip((L.Y - base) / h, 0, 1)
        dx = np.abs(L.X - x - lean * (L.Y - base))
        cuerpo = (L.Y >= base) & (L.Y <= base + h) & (dx <= w / 2 * (1 - np.floor(yy * 5) / 5))
        dentro = (L.Y >= base) & (L.Y <= base + h - 3) & (dx <= w / 2 * (1 - np.floor(yy * 5) / 5) - 2.2)
        L.pon(cuerpo, 2, e)
        L.pon(cuerpo & (yy > 0.72), 1, e)
        L.pon(cuerpo & (yy > 0.9), 0, e)
        L.pon(dentro, 5, e)
        L.pon(dentro & (dx < w * 0.12) & (yy < 0.5), 6, e)


# ---------------------------------------------------------------- lo que va tendido en el piso (dibujos fijos)
@estampa("EstDiosLosa", modo="fija", n=64, amplia=4, nota="una losa de la plaza encendida: marco, greca recta en banda y un sol de once rayos escalonados; vista desde arriba")
def _(L, i, t):
    X, Y = L.X, L.Y - 32
    m = np.maximum(np.abs(X), np.abs(Y))
    L.pon((m < 31) & ((np.floor((X + 32) / 2) + np.floor((Y + 32) / 2)) % 2 == 0) & (m > 9), 4, LUZ)      # brasa rala: deja ver el piso
    L.pon((m >= 28) & (m < 31), 2, LUZ)
    L.pon((m >= 29) & (m < 30), 0, LUZ)
    for (u, v, lado) in ((X, Y, 1), (Y, X, 1)):
        for s in (-1, 1):
            w = s * v - 19
            L.pon(greca(u + 32, w, 8, 6) & (np.abs(u) < 25), 1, LUZ)
    sol(L, 0, 32, 5, [15, 10, 13, 9, 16, 11, 8, 14, 10, 12, 9], 3.2, 1, LUZ, q=2, giro=np.pi / 2)
    disco(L, 0, 32, 6.5, 2, LUZ)
    disco(L, 0, 32, 4.5, 0, LUZ)


@estampa("EstDiosSLosa", modo="fija", n=64, amplia=4, nota="la misma losa tomada por la sombra: negra, orilla violeta y tres picos chicos que apuntan arriba (se salta); vista desde arriba")
def _(L, i, t):
    X, Y = L.X, L.Y - 32
    m = np.maximum(np.abs(X), np.abs(Y))
    L.pon(m < 31, 6, SOMBRA)
    L.pon((m < 27) & ((np.floor((X + 32) / 3) + np.floor((Y + 32) / 3)) % 5 == 0), 5, SOMBRA)
    L.pon((m >= 27) & (m < 31), 3, SOMBRA)
    L.pon((m >= 28.5) & (m < 30), 1, SOMBRA)
    for k, (x, h) in enumerate(((-14, 14), (0, 22), (14, 16))):
        yy = np.clip((Y + 12) / h, 0, 1)
        dx = np.abs(X - x)
        c = (Y >= -12) & (Y <= -12 + h) & (dx <= 5 * (1 - np.floor(yy * 4) / 4))
        L.pon(c, 2, SOMBRA)
        L.pon(c & (yy > 0.6), 1, SOMBRA)
        L.pon(c & (yy > 0.85), 0, SOMBRA)
    L.pon((np.abs(Y + 15) < 1.5) & (np.abs(X) < 22), 2, SOMBRA)


def _banda(L, e, sombra):
    X, Y = L.X + 32, L.Y
    if not sombra:
        L.pon((Y >= 2) & (Y < 54), 3, e)
        L.pon((Y >= 2) & (Y < 5), 5, e)
        L.pon((Y >= 8) & (Y < 50), 2, e)
        L.pon((Y >= 20) & (Y < 40), 1, e)
        L.pon((Y >= 25) & (Y < 35), 0, e)
        L.pon(greca(X, Y - 10, 16, 8), 4, e)
        L.pon(greca(X + 8, Y - 42, 16, 8), 4, e)
        diente = (np.mod(X, 16) < 8)
        L.pon(diente & (Y >= 54) & (Y < 63), 1, e)                    # dientes de engrane arriba
        L.pon(diente & (Y >= 60) & (Y < 63), 0, e)
        L.pon((Y >= 52) & (Y < 54), 5, e)
    else:
        L.pon((Y >= 2) & (Y < 40), 6, e)
        L.pon((Y >= 2) & (Y < 40) & (np.mod(X + np.floor(Y / 6) * 5, 13) < 2) & (np.mod(Y, 6) < 3), 5, e)
        L.pon((Y >= 36) & (Y < 42), 3, e)
        for k in range(8):                                             # picos chicos y disparejos en el lomo
            h = (10, 18, 8, 22, 12, 16, 7, 20)[k]
            x = k * 8 + 4
            yy = np.clip((Y - 40) / h, 0, 1)
            c = (Y >= 40) & (Y < 40 + h) & (np.abs(X - x) <= 4 * (1 - np.floor(yy * 4) / 4))
            L.pon(c, 2, e)
            L.pon(c & (yy > 0.5), 1, e)
            L.pon(c & (yy > 0.8), 0, e)
        L.pon((Y >= 2) & (Y < 4), 3, e)


@varias("Banda", cuales=(("", LUZ), ("G", GRIS)), modo="fija", n=64, amplia=4, nota="tramo de muro de luz que se repite a lo largo: corazón blanco, grecas hundidas y dientes de engrane en el lomo")
def _(L, i, t, e):
    _banda(L, e, False)


@estampa("EstDiosSBanda", modo="fija", n=64, amplia=4, nota="tramo de sombra que se arrastra: tinta casi negra con el lomo violeta en picos chicos")
def _(L, i, t):
    _banda(L, SOMBRA, True)


@estampa("EstDiosSolPiso", modo="fija", n=96, amplia=5, nota="el sol del piso: disco blanco, aro y once rayos escalonados de largos disparejos; visto desde arriba")
def _(L, i, t):
    sol(L, 0, 48, 14, [44, 30, 38, 27, 46, 33, 25, 41, 29, 36, 26], 7.5, 4, LUZ, q=3, giro=np.pi / 2)
    sol(L, 0, 48, 14, [41, 27, 35, 24, 43, 30, 22, 38, 26, 33, 23], 5.0, 2, LUZ, q=3, giro=np.pi / 2)
    sol(L, 0, 48, 14, [34, 22, 29, 19, 36, 24, 17, 31, 20, 27, 18], 2.4, 1, LUZ, q=3, giro=np.pi / 2)
    X, Y = gordo(L, 3)
    r = np.hypot(X, Y - 48)
    L.pon(r < 17, 4, LUZ)
    L.pon(r < 15, 2, LUZ)
    L.pon(r < 11.5, 1, LUZ)
    L.pon(r < 8, 0, LUZ)


@estampa("EstDiosSSolPiso", modo="fija", n=96, amplia=5, nota="el eclipse en el piso: disco negro de orilla lila con trece lenguas cortas y disparejas; visto desde arriba")
def _(L, i, t):
    sol(L, 0, 48, 20, [40, 31, 36, 28, 43, 30, 34, 27, 38, 32, 29, 41, 30], 5.5, 3, SOMBRA, q=3, giro=np.pi / 2)
    sol(L, 0, 48, 20, [35, 27, 31, 25, 37, 27, 30, 24, 33, 28, 26, 36, 27], 3.0, 1, SOMBRA, q=3, giro=np.pi / 2)
    X, Y = gordo(L, 3)
    r = np.hypot(X, Y - 48)
    L.pon(r < 24, 2, SOMBRA)
    L.pon(r < 22.5, 0, SOMBRA)
    L.pon(r < 20, 6, SOMBRA)


# ---------------------------------------------------------------- el juicio
@estampa("EstDiosColumna", modo="una", n=64, amplia=4, nota="columna cuadrada de luz que se levanta del piso: corazón blanco, cantos de oro, remate en escalones y láminas que se desprenden; luego se parte en barras y se apaga")
def _(L, i, t):
    e = LUZ
    sube = 1 - (1 - min(1, t / 0.2)) ** 2
    va = np.clip((t - 0.45) / 0.55, 0, 1)                 # cuánto se ha deshecho
    alto = 58 * sube
    w = 11 * (1 - 0.35 * va)
    X, Y = L.X, L.Y
    Xg = (np.floor(X / 2) + 0.5) * 2
    hueco = (np.mod(np.floor((X + 32) / 4) * 7 + np.floor(Y / 5 - t * 14) * 3, 11) < 11 * va * 1.15) if va > 0 else np.zeros_like(X, bool)
    # baja del cielo: no tiene tapa, se sale por arriba deshilachada en escalones filosos
    tope = 63 - 5 * np.mod(np.floor((X + 32) / 4) * 3, 4) - 9 * (np.abs(Xg) > w * 0.62)
    cuerpo = (np.abs(Xg) <= w) & (Y >= max(1, 64 * (1 - sube))) & (Y <= tope) & ~hueco
    remate = np.zeros_like(cuerpo)
    L.pon(cuerpo | remate, 3, e)
    L.pon((cuerpo | remate) & (np.abs(Xg) <= w - 2), 2, e)
    L.pon(cuerpo & (np.abs(Xg) <= w * 0.62), 1, e)
    if va < 0.75:
        L.pon(cuerpo & (np.abs(Xg) <= w * 0.3), 0, e)
    L.pon(cuerpo & (np.mod(Y - t * 60, 12) < 2) & (np.abs(Xg) > w * 0.3), 2 if va < 0.5 else 3, e)                # juntas que corren hacia arriba
    L.pon(cuerpo & (np.abs(np.abs(Xg) - w) < 1.1), 5, e)
    # el pie: sol escalonado que salpica
    if t < 0.7:
        k = 1 - (1 - min(1, t / 0.3)) ** 2
        pie = (Y >= 0) & (Y < 3 + 2 * (np.abs(Xg) < w + 6 * k)) & (np.abs(Xg) < w + 16 * k * (1 - t))
        L.pon(pie, 3, e)
        L.pon(pie & (Y < 3) & (np.abs(Xg) < w + 10 * k * (1 - t)), 1, e)
    laminas(L, t, 5, 9, 30, e, 0, 32, cae=10, lado=(3, 5.5))
    L.limpia(2)
    L.contorno(e, 6)


@estampa("EstDiosSPicos", modo="una", n=128, amplia=2, nota="oleaje de sombra: una fila de picos bajos y disparejos, casi negros con la orilla violeta, que brota en ola y se hunde; no pasa de un cuarto del cuadro de alto")
def _(L, i, t):
    e = SOMBRA
    charco = (L.Y >= 0) & (L.Y < 5) & (np.abs(L.X) < 60 * min(1, t / 0.12) * (1 - max(0, t - 0.75) / 0.25 * 0.7))
    L.pon(charco, 6, e)
    L.pon(charco & (L.Y >= 3), 3, e)
    picos_bajos(L, t, e, base=2, n=9, alto=28, ancho=124, sem=3)
    picos_bajos(L, max(0, t - 0.08), e, base=0, n=6, alto=17, ancho=110, sem=8)
    r = np.random.RandomState(4)
    for _ in range(12):                                               # gotas de tinta que saltan
        x, v, f = r.uniform(-56, 56), r.uniform(14, 34), r.uniform(0.1, 0.4)
        tt = (t - f) / 0.5
        if 0 < tt < 1:
            y = 4 + v * 4 * tt * (1 - tt)
            cuadro(L, x, y, 3 if tt < 0.6 else 2, 1 if tt < 0.5 else 2, e)
    L.limpia(2)
    L.contorno(e, 6)


# ---------------------------------------------------------------- avisos de carril (dibujos fijos que se repiten a lo largo)
@varias("Aviso", cuales=(("", LUZ), ("G", GRIS)), modo="fija", n=64, amplia=4, nota="tramo de aviso de luz: orillas encendidas y puntas de flecha escalonadas que señalan hacia donde va; se repite a lo largo")
def _(L, i, t, LUZ):
    X, Y = L.X, L.Y
    L.pon((np.abs(X) < 31) & ((np.floor((X + 32) / 2) + np.floor(Y / 2)) % 2 == 0), 4, LUZ)
    L.pon(np.abs(X) >= 26, 2, LUZ)
    L.pon((np.abs(X) >= 28) & (np.abs(X) < 30), 0, LUZ)
    for y0, tono in ((6, 2), (38, 1)):
        d = (Y - y0) - (20 - np.floor(np.abs(X) / 4) * 4)
        L.pon((np.abs(X) < 22) & (d >= 0) & (d < 7), tono, LUZ)


@estampa("EstDiosSAviso", modo="fija", n=64, amplia=4, nota="tramo de aviso de sombra: tinta negra de orillas violetas con picos chicos que apuntan hacia donde va; se repite a lo largo")
def _(L, i, t):
    X, Y = L.X, L.Y
    L.pon(np.abs(X) < 31, 6, SOMBRA)
    L.pon(np.abs(X) >= 26, 3, SOMBRA)
    L.pon((np.abs(X) >= 28) & (np.abs(X) < 30), 1, SOMBRA)
    for x, y0, h in ((-14, 4, 20), (2, 30, 26), (15, 10, 16), (-6, 44, 14)):
        yy = np.clip((Y - y0) / h, 0, 1)
        c = (Y >= y0) & (Y <= y0 + h) & (np.abs(X - x) <= 5 * (1 - np.floor(yy * 4) / 4))
        L.pon(c, 2, SOMBRA)
        L.pon(c & (yy > 0.6), 1, SOMBRA)
        L.pon(c & (yy > 0.85), 0, SOMBRA)


@varias("Herida", cuales=(("", LUZ), ("S", SOMBRA)), modo="fija", n=64, amplia=4, nota="la herida que deja un filo en las losas: grieta encendida de bordes quebrados; se repite a lo largo")
def _(L, i, t, e):
    X, Y = L.X, L.Y
    g = (np.floor(Y / 4) * 37 % 11) / 11.0
    c = (np.floor(Y / 4) * 53 % 7 - 3) * 0.9
    w = 4 + 5 * g
    L.pon(np.abs(X - c) < w + 3, 5 if e == LUZ else 6, e)
    L.pon(np.abs(X - c) < w, 3 if e == LUZ else 3, e)
    L.pon(np.abs(X - c) < w * 0.6, 1 if e == LUZ else 6, e)
    L.pon(np.abs(X - c) < w * 0.25, 0 if e == LUZ else 1, e)
    L.pon((np.abs(np.abs(X - c) - 16 - 6 * g) < 1.5) & (np.mod(Y, 12) < 5), 2, e)


# ---------------------------------------------------------------- golpes
def _sol_que_abre(L, i, t, e, sombra=False):
    k = 1 - (1 - min(1, t / 0.35)) ** 2.2
    va = np.clip((t - 0.5) / 0.5, 0, 1)
    cx, cy = 0, 48
    largos = np.array([44, 30, 39, 26, 46, 33, 24, 41, 28, 36, 31]) * (0.25 + 0.75 * k)
    if not sombra:
        if va < 0.9:
            sol(L, cx, cy, 6, largos, 7.0 * (1 - va), 3, e, q=3, giro=0.3, hueco=30 * va)
            sol(L, cx, cy, 6, largos * 0.9, 4.6 * (1 - va), 2, e, q=3, giro=0.3, hueco=30 * va)
            sol(L, cx, cy, 6, largos * 0.74, 2.4 * (1 - va), 1, e, q=3, giro=0.3, hueco=30 * va)
        X, Y = gordo(L, 3)
        r = np.hypot(X, Y - cy)
        R = 14 * (0.4 + 0.6 * k) * (1 - va)
        if R > 2:
            L.pon(r < R + 3, 3, e); L.pon(r < R, 1, e); L.pon(r < R * 0.66, 0, e)
        laminas(L, t, 21, 12, 44, e, cx, cy, cae=8, lado=(3, 6))
    else:
        X, Y = gordo(L, 3)
        r = np.hypot(X, Y - cy)
        R = 26 * k * (1 - 0.5 * va)
        largos = np.array([40, 31, 36, 28, 43, 30, 34, 27, 38, 32, 29, 41, 30]) * (0.3 + 0.7 * k) * (1 - 0.6 * va)
        sol(L, cx, cy, R, largos + 4, 5.0, 3, e, q=3, giro=0.2)
        sol(L, cx, cy, R, largos, 3.0, 1, e, q=3, giro=0.2)
        L.pon(r < R + 4, 2, e); L.pon(r < R + 2, 0, e); L.pon(r < R, 6, e)
        laminas(L, t, 22, 10, 42, e, cx, cy, cae=10, lado=(3, 5), tonos=(5, 6, 3))
    if i < 2 and not sombra:
        estrella(L, cx, cy, 30 + 12 * i, 5, 7, 0.4, 0, e, 0.4)
    L.limpia(2)
    L.contorno(e, 6)


@varias("Sol", cuales=(("", LUZ), ("G", GRIS)), modo="una", n=96, amplia=2, nota="el sol escalonado que estalla: once rayos disparejos, aro cuadrado que se abre y láminas de oro; se vacía por el centro")
def _(L, i, t, e):
    _sol_que_abre(L, i, t, e)


@estampa("EstDiosSSol", modo="una", n=96, amplia=2, nota="el estallido de sombra: disco negro de orilla lila que se hincha, trece lenguas cortas y pedazos de tinta")
def _(L, i, t):
    _sol_que_abre(L, i, t, SOMBRA, True)


@varias("Laminas", modo="una", n=96, amplia=2, nota="golpe seco: láminas cuadradas de oro que saltan girando, polvo en escalones y un destello corto")
def _(L, i, t, e):
    sombra = e == SOMBRA
    if i < 3:
        estrella(L, 0, 40, 24 + 9 * i, 4.5, 7, 0.5, 5 if sombra else 0, e, 0.45)
        estrella(L, 0, 40, 14 + 6 * i, 3, 7, 0.5, 1 if sombra else 1, e, 0.45)
    X, Y = gordo(L, 3)
    k = 1 - (1 - t) ** 2
    for j, g in enumerate(azar(31, 7)):                                # polvo: cuadros que se abren a ras
        x = (j - 3) * 11 * k * 1.2
        lado = (9 - abs(j - 3) * 1.5) * (1 - t)
        if lado > 2:
            c = (np.abs(X - x) <= lado / 2 + 1) & (np.abs(Y - 30 - 8 * k * g) <= lado / 2 + 1)
            L.pon(c, 6 if sombra else 4, e)
    laminas(L, t, 33, 16, 46, e, 0, 40, cae=22, lado=(3.5, 7), tonos=(5, 6, 3) if sombra else (1, 2, 3))
    L.limpia(2)
    L.contorno(e, 2 if sombra else 6)


@varias("Carga", modo="ciclo", n=64, amplia=4, nota="luz que se junta: cuadros que vienen de todos lados hacia un sol chico de siete rayos escalonados que late")
def _(L, i, t, e):
    sombra = e == SOMBRA
    w = 2 * np.pi * t
    r = np.random.RandomState(9)
    for j in range(22):
        a, f, l = r.uniform(0, 2 * np.pi), r.uniform(0, 1), r.uniform(2, 4.5)
        q = (t + f) % 1
        d = 30 * (1 - q) ** 1.3 + 7
        cuadro(L, np.cos(a) * d, 32 + np.sin(a) * d, l * (0.5 + 0.5 * q) + 1, 3 if q < 0.4 else 2 if q < 0.75 else 1, e)
    lat = 1 + 0.18 * np.sin(w * 2)
    sol(L, 0, 32, 5, np.array([17, 12, 15, 11, 18, 13, 14]) * lat, 3.4, 3, e, q=2, giro=w / 7)
    sol(L, 0, 32, 5, np.array([14, 10, 12, 9, 15, 10, 11]) * lat, 2.0, 1, e, q=2, giro=w / 7)
    X, Y = gordo(L, 2)
    d = np.hypot(X, Y - 32)
    L.pon(d < 8 * lat, 2, e); L.pon(d < 6.5 * lat, 6 if sombra else 1, e); L.pon(d < 4 * lat, 6 if sombra else 0, e)
    if sombra:
        L.pon(np.abs(d - 7 * lat) < 1.2, 0, e)
    L.contorno(e, 6)


@varias("Voz", modo="una", n=96, amplia=2, nota="su canto: tres aros escalonados que salen hacia ARRIBA del cuadro y se abren, con notas cuadradas entre ellos")
def _(L, i, t, e):
    X, Y = gordo(L, 3)
    for j in range(3):
        q = t * 1.25 - j * 0.2
        if not 0 < q < 1:
            continue
        r = 10 + 78 * q
        d = np.hypot(X * 1.15, Y + 6)
        a = np.abs(np.arctan2(X, Y + 6))
        g = 2.4 * (1 - q) + 1.2
        arco = (np.abs(d - r) < g) & (a < 0.62 - 0.1 * j) & (np.mod(np.arctan2(X, Y + 6) * 6.5 + j * 0.37, 1.0) < 0.72)   # delgados y a tramos
        L.pon(arco, 3, e)
        L.pon(arco & (np.abs(d - r) < g * 0.6), 1 if e != SOMBRA else 6, e)
        L.pon(arco & (d - r > g * 0.45), 0 if q < 0.6 else 1, e)
    r = np.random.RandomState(12)
    for _ in range(9):
        x, f = r.uniform(-22, 22), r.uniform(0, 0.6)
        q = (t - f) / 0.4
        if 0 < q < 1:
            cuadro(L, x * (0.4 + q), 12 + 70 * (f + 0.4 * q), 4 - 2 * q, 1, e)
    L.limpia(2)
    L.contorno(e, 6)


@varias("Lagrima", modo="ciclo", n=32, amplia=4, nota="lágrima de luz que cae, punta ABAJO: gota en escalones con su brillo y una colita de cuadros")
def _(L, i, t, e):
    X, Y = L.X, L.Y
    yy = Y - 6
    w = np.where(yy < 8, 1.5 + np.floor(yy / 2) * 1.5, 7.5 - np.floor((yy - 8) / 3) * 2.5)
    gota = (yy >= 0) & (yy < 17) & (np.abs(X) <= w)
    L.pon(gota, 2, e)
    L.pon(gota & (np.abs(X) <= w - 2), 6 if e == SOMBRA else 1, e)
    L.pon(gota & (np.abs(X + 2) < 1.5) & (np.abs(yy - 8) < 2.5), 0, e)
    for j in range(3):
        y = 24 + ((t * 16 + j * 5.3) % 8)
        cuadro(L, (-2, 2, 0)[j], y, 2, 3, e)
    L.contorno(e, 6)


# ---------------------------------------------------------------- la máscara que abre los ojos
def _cara(L, e, lap, negativa, abre=0.0):
    """La máscara completa: tocado en escalones con su sol, paños listados a los lados, cara lisa y serena. abre 0..1: los ojos."""
    X, Y = L.X, L.Y
    Xg, Yg = gordo(L, 2)
    A = np.abs(Xg)
    piel, sombra_, claro, filo = (6, 5, 2, 1) if negativa else (2, 3, 1, 5)
    # paños a los lados (oro y lapislázuli en listas)
    pano = (Yg > 10) & (Yg < 70) & (A < 40 - np.floor((70 - Yg) / 12) * 2) & (A >= 20)
    L.pon(pano, 2 if not negativa else 5, e)
    L.pon(pano & (np.mod(Yg, 8) < 4), 3 if not negativa else 6, lap if not negativa else e)
    L.pon(pano & (A >= 38 - np.floor((70 - Yg) / 12) * 2), filo, e)
    # tocado: tres escalones y la placa del sol
    for (y0, y1, w, tono) in ((66, 74, 38, 2), (74, 81, 30, 3), (81, 87, 21, 2)):
        c = (Yg >= y0) & (Yg < y1) & (A < w)
        L.pon(c, tono if not negativa else 6, e)
        L.pon(c & (Yg >= y1 - 2), claro if not negativa else 2, e)
        L.pon(c & (np.mod(Xg + 40, 10) < 2) & (Yg < y1 - 2), 3 if not negativa else 5, lap if not negativa else e)
    sol(L, 0, 80, 4, [13, 9, 11, 8, 12, 9, 10], 2.6, 1 if not negativa else 2, e, q=2, giro=np.pi / 2)
    disco(L, 0, 80, 5.5, 3 if not negativa else 2, e)
    disco(L, 0, 80, 3.5, 0, e)
    # la cara: ancha arriba, barbilla en escalones
    w = np.where(Yg > 34, 22, 22 - np.floor((34 - Yg) / 5) * 4)
    cara = (Yg >= 10) & (Yg < 68) & (A < w)
    L.pon(cara, piel, e)
    L.pon(cara & (Xg < -12), claro if not negativa else 5, e)
    L.pon(cara & (Xg > 13), sombra_, e)
    L.pon(cara & (A >= w - 2), filo if not negativa else 2, e)
    L.pon(cara & (Yg >= 62), sombra_ if not negativa else 2, e)                      # la sombra del tocado en la frente
    # cejas, nariz, boca
    L.pon((np.abs(Yg - 53 - (A < 8) * 0) < 1.5) & (A > 4) & (A < 18), 5 if not negativa else 2, lap if not negativa else e)
    L.pon((A < 2) & (Yg > 32) & (Yg < 50), sombra_ if not negativa else 5, e)
    L.pon((A < 4) & (Yg > 30) & (Yg < 34), sombra_ if not negativa else 5, e)
    L.pon((A < 7) & (np.abs(Yg - 23) < 1.5), 5 if not negativa else 2, e)
    # ojos: cerrados son un arco hacia abajo; abiertos, pura luz
    for s in (-1, 1):
        ox = s * 11
        dx = np.abs(Xg - ox)
        if abre <= 0.02:
            L.pon((dx < 7) & (np.abs(Yg - 45 + (dx > 4) * 2) < 1.2), 6 if not negativa else 2, e)
        else:
            h = 1 + 4.5 * abre
            ojo = (dx < 7) & (np.abs(Yg - 45) < h * (1 - np.floor(dx / 3) / 3.2))
            L.pon((dx < 9) & (np.abs(Yg - 45) < h + 2), 5 if not negativa else 2, lap if not negativa else e)
            L.pon(ojo, 0, e)


def _bloques(L, t, sem, cae=0.0):
    """Qué cuadros de 6 ya llegaron (o ya se fueron) y cuáles acaban de llegar."""
    bx, by = np.floor((L.X + 48) / 6), np.floor(L.Y / 6)
    h = np.mod(np.sin(bx * 12.9898 + by * 78.233 + sem) * 43758.5453, 1.0)
    orden = 0.55 * (by / 16.0) + 0.45 * h                              # se arma de abajo hacia arriba, con desorden
    return orden, bx, by


for _suf, _e, _neg in (("", LUZ, False), ("S", SOMBRA, True)):
    def _arma(L, i, t, e=_e, neg=_neg):
        _cara(L, e, LAPIS, neg)
        orden, bx, by = _bloques(L, t, 3)
        llega = t * 1.5
        lleno = L.tono >= 0
        L.quita(orden > llega)
        nuevo = lleno & (orden <= llega) & (orden > llega - 0.12)
        L.pon(nuevo, 0 if not neg else 1, e)
        r = np.random.RandomState(40)
        for _ in range(14):                                            # cubitos que vienen volando a su lugar
            x, y, f = r.uniform(-40, 40), r.uniform(8, 88), r.uniform(0, 0.6)
            q = (t - f) / 0.14
            if 0 < q < 1:
                cuadro(L, x * (1.6 - 0.6 * q), y - 16 * (1 - q), 5, 1 if not neg else 2, e)
        L.contorno(e, 6 if not neg else 2)
    estampa(f"EstDios{_suf}Mascara", modo="una", n=96, amplia=2, nota="la máscara gigante se arma de cubitos de abajo hacia arriba, con los ojos cerrados" + (" (su negativo: negra, orilla violeta)" if _neg else " (oro y lapislázuli)"))(_arma)

    def _abre(L, i, t, e=_e, neg=_neg):
        ab = min(1, t / 0.18)
        va = np.clip((t - 0.55) / 0.45, 0, 1)
        _cara(L, e, LAPIS, neg, ab)
        if va > 0:
            orden, bx, by = _bloques(L, t, 9)
            L.quita(orden < va * 1.15)
        if 0.1 < t < 0.8:                                              # los dos haces: bajan y se abren
            k = min(1, (t - 0.1) / 0.2)
            for s in (-1, 1):
                ox = s * 11
                yy = 45 - L.Y
                w = 2 + yy * 0.22
                haz = (yy > 0) & (yy < 46 * k) & (np.abs(L.X - ox - s * yy * 0.25) < np.floor(w / 2) * 2 + 1)
                L.pon(haz, 2 if not neg else 2, e)
                L.pon(haz & (np.abs(L.X - ox - s * yy * 0.25) < w * 0.5), 0, e)
        if t < 0.3:
            for s in (-1, 1):
                estrella(L, s * 11, 45, 16 + 30 * t, 3, 4, np.pi / 4, 0, e, 0.5)
        L.limpia(2)
        L.contorno(e, 6 if not neg else 2)
    estampa(f"EstDios{_suf}MascaraAbre", modo="una", n=96, amplia=2, nota="la máscara abre los ojos: dos haces que bajan y se abren, destello, y se deshace en cubitos")(_abre)


# ---------------------------------------------------------------- lo que cae y lo que cruza
@varias("Estrella", cuales=(("", LUZ), ("S", SOMBRA)), modo="ciclo", n=64, amplia=4, nota="estrella que cae, cabeza ABAJO: siete puntas escalonadas disparejas y cola de cuadritos que se queda atrás")
def _(L, i, t, e):
    sombra = e == SOMBRA
    w = 2 * np.pi * t
    for j in range(9):
        q = ((t * 2 + j / 9.0) % 1)
        y = 24 + 38 * q
        x = (3.5 * np.sin(j * 2.4) * (0.4 + q))
        cuadro(L, x, y, 6 * (1 - q) + 1.5, 2 if q < 0.4 else 3 if q < 0.75 else 4, e)
    lat = 1 + 0.1 * np.sin(w * 2)
    sol(L, 0, 16, 4, np.array([15, 9, 12, 8, 14, 10, 11]) * lat, 3.6, 3, e, q=2, giro=-np.pi / 2)
    sol(L, 0, 16, 4, np.array([12, 7, 10, 6, 11, 8, 9]) * lat, 2.0, 1, e, q=2, giro=-np.pi / 2)
    X, Y = gordo(L, 2)
    d = np.hypot(X, Y - 16)
    L.pon(d < 7.5, 2, e); L.pon(d < 6, 6 if sombra else 1, e); L.pon(d < 3.5, 6 if sombra else 0, e)
    L.contorno(e, 6 if not sombra else 1)


@estampa("EstDiosRaices", modo="una", n=96, amplia=2, nota="raíces de jade que rompen el piso: cinco brazos quebrados que brotan y se abren, con losas que brincan")
def _(L, i, t):
    e = JADE
    k = 1 - (1 - min(1, t / 0.4)) ** 2
    va = np.clip((t - 0.7) / 0.3, 0, 1)
    for j, (a, largo, g) in enumerate(((90, 62, 6), (58, 46, 5), (124, 50, 5), (30, 34, 4), (152, 36, 4))):
        l = largo * k * (1 - 0.5 * va)
        ps, ws = [(0.0, 2.0)], [g]
        x, y, ang = 0.0, 2.0, np.radians(a)
        for n in range(4):
            ang += (0.5, -0.6, 0.45, -0.3)[n] * (1 if j % 2 else -1) * 0.6
            x, y = x + np.cos(ang) * l / 4, y + np.sin(ang) * l / 4
            ps.append((x, y)); ws.append(g * (1 - (n + 1) / 4.2))
        tira(L, ps, [w + 1.4 for w in ws], 5, e)
        tira(L, ps, ws, 3, e)
        tira(L, ps, [w * 0.55 for w in ws], 1, e)
        if j < 3:
            cuadro(L, ps[2][0], ps[2][1], 4, 0, e)
    r = np.random.RandomState(6)
    for _ in range(9):                                                 # losas que brincan
        x, v, l = r.uniform(-40, 40), r.uniform(18, 44), r.uniform(5, 10)
        y = v * 4 * t * (1 - t)
        if y > 0.5:
            c = (np.abs(L.X - x * (0.5 + t)) <= l / 2) & (np.abs(L.Y - y - 3) <= l * 0.3)
            L.pon(c, 4, "Piedra"); L.pon(c & (L.Y - y - 3 > l * 0.3 - 1.5), 2, "Piedra")
    L.limpia(2)
    L.contorno(e, 6)


def orilla(L, c, e, tono=6):
    """Un pixel de orilla sólo alrededor de `c`, encima de lo que ya estaba pintado."""
    v = np.zeros_like(c)
    v[1:] |= c[:-1]
    v[:-1] |= c[1:]
    v[:, 1:] |= c[:, :-1]
    v[:, :-1] |= c[:, 1:]
    L.pon(v & ~c, tono, e)


def hoja_de_luz(L, x, ladeo, alto, W, e, brilla=-1.0, parte=0.0, sem=0):
    """Una hoja de espada que sale del piso en (x, 0), ladeada `ladeo` radianes: cantos rectos, punta larga, un lado claro, el otro en oro y la
    acanaladura oscura en medio. `brilla` 0..1: por dónde va el destello. `parte` 0..1: se abre en rebanadas que siguen subiendo y se apagan."""
    s, c_ = np.sin(ladeo), np.cos(ladeo)
    Y = L.Y
    u = np.floor(((L.X - x) * c_ - Y * s) / 1.5 + 0.5) * 1.5             # a lo ancho
    y = (L.X - x) * s + Y * c_                                         # a lo largo
    if parte > 0:
        g = azar(40 + sem, 16)
        kk = np.clip(np.floor(y / 9.0), 0, 15).astype(int)
        u = u - np.floor((g[kk] - 0.5) * 18 * parte ** 1.4)
        y = y - 14 * parte
    v = np.clip(y / alto, 0, 1)
    ancho = W * np.where(v < 0.6, 1 - 0.12 * v / 0.6, 0.88 * (1 - v) / 0.4)
    c = (Y >= 0) & (y >= 0) & (y < alto) & (np.abs(u) <= ancho)
    if parte > 0:                                                      # cada rebanada se adelgaza hasta ser una raya
        c &= np.mod(y, 9.0) < 9.0 * (1 - parte) + 0.4
    izq = u < 0
    L.pon(c & izq, 1, e)
    L.pon(c & ~izq, 2, e)
    L.pon(c & izq & (u <= -ancho + 2.2), 0, e)                         # el filo que da a la luz
    L.pon(c & ~izq & (u >= ancho - 2.2), 3, e)
    L.pon(c & (np.abs(u) <= max(1.0, W * 0.14)) & (v < 0.66), 4, e)    # la acanaladura
    if brilla >= 0:
        L.pon(c & (np.abs(y + u * 0.8 - brilla * alto) < 3.5), 0, e)
    orilla(L, c, e)


@varias("Filo", cuales=(("", LUZ), ("S", SOMBRA)), modo="una", n=96, amplia=2, nota="la hoja que corta: cuatro espadas de luz que brotan del piso inclinadas hacia el mismo lado, como sierra que avanza; un destello recorre la grande y se deshacen en rebanadas (la de sombra, acostada y baja)")
def _(L, i, t, e):
    sombra = e == SOMBRA
    if not sombra:
        parte = float(np.clip((t - 0.46) / 0.5, 0, 1))
        for k, (x, ladeo, alto, w, tarda) in enumerate(((-31, 0.30, 52, 6.5, 0.0), (22, 0.20, 62, 7.0, 0.13), (-15, 0.25, 82, 8.5, 0.04), (2, 0.22, 95, 9.5, 0.08))):
            sube = 1 - (1 - np.clip((t - tarda + 0.02) / 0.12, 0, 1)) ** 2
            if sube > 0.08 and parte < 0.97:
                hoja_de_luz(L, x, ladeo, alto * (0.3 + 0.7 * sube), w, e, (t - 0.2) / 0.24 if k == 3 and 0.2 < t < 0.45 else -1.0, parte, k)
        antes = L.tono.copy()
        if t < 0.5:                                                    # lo que revienta en el piso al salir
            f = 1 - (1 - min(1, t / 0.3)) ** 2
            X, Y = gordo(L, 2)
            for a, l in ((0.1, 46), (np.pi - 0.13, 44), (0.34, 36), (np.pi - 0.4, 33)):
                u, v = X * np.cos(a) + Y * np.sin(a), np.abs(-X * np.sin(a) + Y * np.cos(a))
                largo = l * (0.45 + 0.55 * f)
                c = (Y >= 0) & (u > 24 * f * t * 2) & (u < largo) & (v < 3.4 * (1 - (u / largo)) + 0.8)
                L.pon(c, 2 if t < 0.3 else 3, e)
                L.pon(c & (v < 1.2), 0 if t < 0.2 else 1, e)
        laminas(L, t, 8, 10, 46, e, 0, 30, cae=8, lado=(3, 6))
        orilla(L, L.tono != antes, e)
        L.limpia(2)
        return
    else:
        va = np.clip((t - 0.3) / 0.7, 0, 1)
        X, Y = gordo(L, 2)
        ancho = 46 * min(1, t / 0.1 + 0.3)
        h = (9 - 7 * va) * np.where(np.abs(X) > ancho - 14, np.floor((ancho - np.abs(X)) / 3.5) / 4, 1)
        c = (np.abs(X) < ancho) & (Y >= 1) & (Y < 1 + h)
        L.pon(c, 2, e); L.pon(c & (Y < h - 1), 6, e); L.pon(c & (Y >= h), 0, e)
        picos_bajos(L, 0.2 + 0.6 * t, e, base=2, n=7, alto=18, ancho=88, sem=5, ola=False)
    L.limpia(2)
    L.contorno(e, 6)


@varias("Saeta", modo="ciclo", n=64, amplia=4, nota="flecha de luz que vuela, punta ABAJO: punta en escalones, asta de corazón blanco y plumas de cuadros que se quedan atrás")
def _(L, i, t, e):
    sombra = e == SOMBRA
    X, Y = gordo(L, 2)
    A = np.abs(X)
    punta = (Y >= 2) & (Y < 22) & (A <= np.floor((Y - 2) / 4) * 2.4 + 1)
    asta = (Y >= 18) & (Y < 52) & (A <= 3)
    L.pon(punta, 2, e); L.pon(punta & (A <= np.floor((Y - 2) / 4) * 2.4 - 1.5), 6 if sombra else 0, e)
    L.pon(asta, 2, e); L.pon(asta & (A <= 1), 6 if sombra else 0, e)
    for j in range(3):                                                 # plumas: escalones que corren hacia atrás
        y0 = 40 + j * 6 + (t * 16) % 6
        c = (Y >= y0) & (Y < y0 + 4) & (A > 3) & (A <= 9 - j * 1.5) & (Y < 62)
        L.pon(c, 3 if j else 1, e)
    for j in range(6):
        q = (t * 2 + j / 6.0) % 1
        cuadro(L, (-7, 6, -4, 8, -8, 4)[j] * (0.6 + q), 22 + 40 * q, 3.5 * (1 - q) + 1, 3, e)
    L.contorno(e, 6 if not sombra else 1)
