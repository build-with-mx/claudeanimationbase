# Estampas del Dragón de Jade (el jefe): su aliento de llamas con puntas, el dragón de luz que nada por el piso, garras, losas rotas,
# ráfagas, plumas, la perla y el tañido de las campanas. Cada dibujo se guarda dos veces: en jade (en calma) y en violeta (enfurecido).
import numpy as np
from estampas_base import *

ESCALAS["JadeV"] = [C(x) for x in "F8EAFF D8A2FF B264FF 8C38EE 5C20BE 34127E 120830".split()]
ESCALAS["JadeM"] = [C(x) for x in "FFF0FA FFB0E6 FF62CC E02AA4 9A1478 5A0C4C 2A0424".split()]
ESCALAS["JadeOro"] = [C(x) for x in "FFFBE0 FFE88A FFC846 F09A22 B8641A 6E3A16 2A160C".split()]
ESCALAS["JadeLosa"] = [C(x) for x in "CFE2D6 A9C4B6 7D9A8C 5A7466 3E5248 28362F 121A16".split()]
PARES = (("", "Dragon", "JadeOro"), ("V", "JadeV", "JadeM"))  # sufijo, su escala y la de los toques
LOSA = "JadeLosa"


def dos(nombre, **kw):
    """Registra el dibujo en sus dos escalas. La función recibe (L, i, t, e, o): e = su escala, o = la de los toques (oro o magenta)."""
    def deco(fn):
        for suf, e, o in PARES:
            estampa(f"EstJade{suf}{nombre}", **kw)(lambda L, i, t, e=e, o=o: fn(L, i, t, e, o))
        return fn
    return deco


def rombo(L, x, y, r, tono, e, alto=1.5):
    if r >= 0.5:
        L.pon(np.abs(L.X - x) / r + np.abs(L.Y - y) / (r * alto) <= 1, tono, e)


def llama(L, x, y, ang, largo, ancho, e, k=1.0, tonos=(4, 3, 2, 1, 0), mece=0.0):
    """Una llama con punta: gorda abajo, se afila y se ladea. `k` de 0 a 1 la apaga (se queda sin corazón claro)."""
    if largo < 2 or ancho < 0.6:
        return
    for j, (corta, flaca) in enumerate(((1, 1), (0.86, 0.74), (0.7, 0.5), (0.52, 0.3), (0.34, 0.14))):
        if j > 4 * k + 0.5:
            break
        pico(L, x, y, ang, -ancho * 0.3 * flaca, largo * corta, ancho * flaca, tonos[j], e, mece, largo + j)


def escama(L, x, y, r, tono, e):
    """Una escama de luz: media luna abierta hacia arriba."""
    d = np.hypot(L.X - x, (L.Y - y) * 1.2)
    L.pon((np.abs(d - r) < 0.75) & (L.Y < y + r * 0.2), tono, e)


# ---------------------------------------------------------------- el dragón de luz
def _camino(t, n=170, largo=62.0, y0=27.0, abre=15.0, vueltas=1.2):
    w = 2 * np.pi * t
    u = np.linspace(0, 1, n)
    ax = (3 + abre * u ** 0.75) * np.sin(2 * np.pi * vueltas * u - w + 0.5) - 3 * np.sin(0.5 - w)
    hx = 2.0 * np.sin(-w - 0.5)
    return u, ax + hx * (1 - u), y0 + largo * u, hx


def _cuerpo(L, u, ax, ay, grueso, e, o, luz=True):
    """Pinta el cuerpo a lo largo del camino: lomo claro con cresta de llamas, costados de escamas y orilla honda."""
    arco = np.concatenate(([0], np.cumsum(np.hypot(np.diff(ax), np.diff(ay)))))
    d = np.hypot(L.X[..., None] - ax, L.Y[..., None] - ay)
    j = np.argmin(d - grueso, axis=-1)
    dist = np.take_along_axis(d, j[..., None], -1)[..., 0]
    tx, ty = np.gradient(ax), np.gradient(ay)
    lar = np.hypot(tx, ty)
    nx, ny = ty / lar, -tx / lar
    v = ((L.X - ax[j]) * nx[j] + (L.Y - ay[j]) * ny[j]) / np.maximum(grueso[j], 0.4)
    s = arco[j]
    cuerpo = dist < grueso[j]
    L.pon(cuerpo, 2, e)
    L.pon(cuerpo & (v < -0.35), 1, e)
    L.pon(cuerpo & (v > 0.4), 3, e)
    fila = np.floor(s / 5.2)
    q = np.mod(v * 10 + 3.3 * (fila % 2), 6.6) - 3.3
    L.pon(cuerpo & (np.abs(np.hypot(q, (np.mod(s, 5.2) - 0.4) * 0.95) - 3.7) < 0.62) & (np.abs(v) < 0.9), 3, e)
    L.pon(cuerpo & (np.abs(v) > 0.84), 4, e)
    alto = 1 - np.mod(s, 7.5) / 7.5
    L.pon(cuerpo & (np.abs(v) * grueso[j] < 3.0 * alto + 0.5) & (s > 3), 1 if luz else 2, o)
    L.pon(cuerpo & (np.abs(v) * grueso[j] < 1.3 * alto) & (s > 3), 0, e)
    return tx, ty, nx, ny


@dos("Espiritu", modo="ciclo", n=96, amplia=2, nota="el dragón de luz visto por el lomo, nadando: cabeza con cuernos y melena de llamas, cuerpo que ondula y cola de fuego; la cabeza va ABAJO (hacia donde nada)")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    u, ax, ay, hx = _camino(t)
    grueso = np.interp(u, (0, 0.18, 0.45, 0.75, 0.93, 1), (8.0, 9.4, 8.0, 5.0, 2.2, 0.5))
    # llamas que le salen del lomo hacia atrás, a los lados
    for k, q in enumerate((0.2, 0.34, 0.48, 0.62, 0.76)):
        m = int(q * 169)
        for lado in (-1, 1):
            llama(L, ax[m] + lado * grueso[m] * 0.6, ay[m], np.radians(90 - lado * (48 + 8 * np.sin(w + k))), 11 - 4 * q + 1.5 * np.sin(w * 2 + k + lado), 4.4 - 2 * q, e, 0.5, mece=0.8)
    tx, ty, nx, ny = _cuerpo(L, u, ax, ay, grueso, e, o)
    # la cola: abanico de llamas
    for k in (-0.7, -0.25, 0.25, 0.7):
        llama(L, ax[-10], ay[-10], np.arctan2(ty[-8], tx[-8]) + k, 13 - 5 * abs(k) + np.sin(w + k * 3), 3.4, e, 0.75, mece=1.0)

    def pata(donde, lado, abre):
        q = int(donde * 169)
        bx, by = ax[q] + nx[q] * lado * grueso[q] * 0.7, ay[q] + ny[q] * lado * grueso[q] * 0.7
        ang = np.arctan2(ny[q] * lado, nx[q] * lado)
        codo = (bx + np.cos(ang) * 6.5, by + np.sin(ang) * 6.5 + 3)
        mano = (codo[0] + np.cos(ang) * 5, codo[1] - 6 + abre)
        linea(L, (bx, by), codo, 3.2, 2.6, 3, e)
        linea(L, codo, mano, 2.6, 2.2, 2, e)
        for k in (-0.75, 0, 0.75):
            pico(L, mano[0], mano[1], -np.pi / 2 + k + lado * 0.25, 0, 7, 1.5, 1, o)
    mece = 1.6 * np.sin(w + 1)
    pata(0.24, 1, mece); pata(0.24, -1, -mece); pata(0.6, 1, -mece); pata(0.6, -1, mece)
    # la melena: llamas hacia atrás y a los lados
    for lado in (-1, 1):
        for k, (ang, l, a) in enumerate(((80, 20, 5.0), (56, 25, 6.0), (32, 25, 6.2), (8, 21, 5.6), (-14, 15, 4.6))):
            r = np.radians(ang if lado > 0 else 180 - ang) + 0.08 * np.sin(w + k * 1.2)
            llama(L, hx + lado * 4, 25, r, l + 1.8 * np.sin(w + k * 1.7 + lado), a, e, 0.8, mece=1.1)
    X, Y = L.X - hx, L.Y
    craneo = np.hypot(X / 11.5, (Y - 23) / 9.5) < 1
    hocico = (np.abs(X) < 6.6 + 0.12 * (Y - 5) + 1.2 * (Y < 9)) & (Y > 3.5 + 0.06 * X ** 2) & (Y < 23)
    cab = craneo | hocico
    L.pon(cab, 2, e)
    L.pon(cab & (X < -3.5), 1, e)
    L.pon(cab & (X > 5), 3, e)
    L.pon((np.abs(X) < 2.6) & (Y > 9) & (Y < 30), 1, e)
    L.pon((np.abs(X) < 1.0) & (Y > 11) & (Y < 29), 0, e)
    for lado in (-1, 1):
        L.pon((np.abs(X - lado * 3.7) < 1.3) & (np.abs(Y - 6.8) < 1.2), 6, e)
        ex = X * lado
        L.pon((ex > 4.2) & (ex < 11.8) & (np.abs(Y - (20.5 - 0.45 * (ex - 4))) < 2.4), 6, e)
        L.pon((ex > 5.4) & (ex < 11) & (np.abs(Y - (20.3 - 0.45 * (ex - 4))) < 1.3), 0, o)
        tira(L, [(hx + lado * 6, 27), (hx + lado * 12.5, 37), (hx + lado * 13.5, 50)], [3.0, 2.3, 0], 2, o)
        tira(L, [(hx + lado * 12, 36), (hx + lado * 21, 42)], [2.0, 0], 2, o)
        tira(L, [(hx + lado * 6.4, 28), (hx + lado * 12, 37), (hx + lado * 13, 47)], [1.0, 0.8, 0], 0, o)
        b = 2.5 * np.sin(w + lado)
        tira(L, [(hx + lado * 6, 8), (hx + lado * 17, 5 + b), (hx + lado * 26, 14 - b), (hx + lado * 32, 27 + b)], [1.5, 1.4, 1.0, 0], 0, e)
    L.limpia()
    L.contorno(e, 6)
    for k in range(6):  # chispas que deja atrás
        f = (t + k / 6) % 1
        rombo(L, (-30, 26, -16, 34, -38, 12)[k], 40 + 54 * f, 2.2 * np.sin(np.pi * f), (0, 1)[k % 2], e if k % 3 else o)


@dos("EspirituF", modo="ciclo", n=96, amplia=2, nota="el dragón de luz que viene de frente: cabeza grande abajo, fauces abiertas con la garganta encendida, cuernos y melena de llamas; el cuerpo serpea hacia arriba (atrás)")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    u = np.linspace(0, 1, 150)
    ax = (5 + 20 * u ** 0.8) * np.sin(2 * np.pi * 1.15 * u - w + 0.4) - 5 * np.sin(0.4 - w)
    ay = 34 + 56 * u ** 0.92
    grueso = np.interp(u, (0, 0.25, 0.6, 0.9, 1), (10.5, 8.6, 5.6, 2.6, 0.6))  # se achica: se va al fondo
    for k, q in enumerate((0.22, 0.4, 0.58, 0.76)):
        m = int(q * 149)
        for lado in (-1, 1):
            llama(L, ax[m] + lado * grueso[m] * 0.6, ay[m], np.radians(90 - lado * 50), 10 - 5 * q + 1.4 * np.sin(w * 2 + k + lado), 4.2 - 2.4 * q, e, 0.5, mece=0.8)
    tx, ty, nx, ny = _cuerpo(L, u, ax, ay, grueso, e, o)
    for k in (-0.6, 0, 0.6):
        llama(L, ax[-8], ay[-8], np.arctan2(ty[-8], tx[-8]) + k, 9 - 3 * abs(k), 2.6, e, 0.7, mece=1.0)
    hx = 1.6 * np.sin(-w)
    hy = 1.2 * np.sin(-w * 2)
    # la melena, en abanico detrás de la cabeza
    for lado in (-1, 1):
        for k, (ang, l, a) in enumerate(((84, 24, 5.6), (62, 30, 6.6), (40, 29, 6.6), (18, 25, 6.0), (-4, 20, 5.2), (-26, 14, 4.4))):
            r = np.radians(ang if lado > 0 else 180 - ang) + 0.07 * np.sin(w + k * 1.3)
            llama(L, hx + lado * 5, 30 + hy, r, l + 2 * np.sin(w + k * 1.7 + lado), a, e, 0.8, mece=1.1)
    X, Y = L.X - hx, L.Y - hy
    abre = 4.5 + 1.5 * np.sin(w)  # las fauces
    for lado in (-1, 1):  # cuernos
        tira(L, [(hx + lado * 8, 40 + hy), (hx + lado * 15, 51 + hy), (hx + lado * 14, 64 + hy)], [3.6, 2.6, 0], 2, o)
        tira(L, [(hx + lado * 14, 50 + hy), (hx + lado * 23, 55 + hy)], [2.2, 0], 2, o)
        tira(L, [(hx + lado * 8.6, 41 + hy), (hx + lado * 14.4, 51 + hy), (hx + lado * 13.6, 61 + hy)], [1.2, 0.9, 0], 0, o)
    frente = np.hypot(X / 15.5, (Y - 33) / 11.5) < 1
    hocico = (np.abs(X) < 9.5 + 0.2 * (Y - 14)) & (Y > 15 + abre * 0.4) & (Y < 34)
    quijada = (np.abs(X) < 8.2 - 0.25 * (12 - Y)) & (Y > 3) & (Y < 13 - abre * 0.2)
    cab = frente | hocico
    L.pon(quijada, 3, e)
    L.pon(quijada & (Y < 5.5), 4, e)
    garganta = (np.abs(X) < 7.6) & (Y >= 9 - abre * 0.2) & (Y <= 17 + abre * 0.4)
    L.pon(garganta, 5, e)
    L.pon(garganta & (np.hypot(X / 5.5, (Y - 13) / 3.4) < 1), 1, o)
    L.pon(garganta & (np.hypot(X / 3.2, (Y - 13) / 2.0) < 1), 0, e)
    L.pon(cab, 2, e)
    L.pon(cab & (X < -5), 1, e)
    L.pon(cab & (X > 7), 3, e)
    L.pon(cab & (np.abs(X) < 3) & (Y > 22), 1, e)  # la frente
    L.pon(cab & (np.abs(X) < 1.2) & (Y > 24), 0, e)
    for lado in (-1, 1):
        ex = X * lado
        L.pon((ex > 3.6) & (ex < 13) & (np.abs(Y - (30.5 + 0.35 * (ex - 4))) < 2.8), 6, e)  # la cuenca
        L.pon((ex > 4.8) & (ex < 12) & (np.abs(Y - (30.4 + 0.35 * (ex - 4))) < 1.5), 0, o)  # el ojo
        L.pon((ex > 2.8) & (ex < 14) & (np.abs(Y - (35 + 0.5 * (ex - 4))) < 1.5), 1, e)  # la ceja
        L.pon((np.abs(ex - 4.6) < 1.5) & (np.abs(Y - 19.5 - abre * 0.4) < 1.3), 6, e)  # la nariz
        for k, x in enumerate((2.2, 5.2, 7.8)):  # colmillos
            pico(L, hx + lado * x, 16 + abre * 0.4 + hy, -np.pi / 2, 0, 4.6 - k * 0.9, 1.3, 0, e)
            pico(L, hx + lado * (x * 0.9 - 0.4), 12.6 - abre * 0.2 + hy, np.pi / 2, 0, 3.6 - k * 0.8, 1.1, 0, e)
        b = 3 * np.sin(w + lado)  # bigotes
        tira(L, [(hx + lado * 9, 20 + hy), (hx + lado * 22, 15 + b), (hx + lado * 34, 22 - b), (hx + lado * 42, 34 + b)], [1.8, 1.6, 1.1, 0], 0, e)
    L.limpia()
    L.contorno(e, 6)
    for k in range(6):
        f = (t + k / 6) % 1
        rombo(L, (-36, 30, -22, 40, -42, 16)[k], 46 + 46 * f, 2.2 * np.sin(np.pi * f), (0, 1)[k % 2], e if k % 3 else o)


# ---------------------------------------------------------------- el aliento
@dos("Llama", modo="ciclo", n=48, amplia=2, nota="una llamarada del aliento que vuela: bola de fuego con la punta hacia ABAJO (hacia donde vuela) y las lenguas echadas hacia atrás; van varias encimadas, una tras otra, y entre todas hacen el chorro")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    for j, (dx, largo, an, fase) in enumerate(((-8, 30, 7, 0.0), (8, 28, 7, 2.1), (-3.5, 37, 8, 4.0), (4, 34, 8, 1.1), (0, 40, 9, 3.0))):  # las lenguas, hacia atrás
        llama(L, dx, 12, np.radians(90 - dx * 1.6 + 5 * np.sin(w + fase)), largo * (0.86 + 0.14 * np.sin(w + fase * 2)), an, e, 0.8, mece=1.2)
    for tono, r in ((3, 12.0), (2, 10.0), (1, 7.6), (0, 4.8)):  # la cabeza: redonda arriba, en punta por delante
        pico(L, 0, 15 + r * 0.2, np.radians(-90), -r * 0.9, r * 1.15, r * 1.75, tono, e)
        disco(L, 0, 15 + r * 0.1, r * 0.8, tono, e)
    L.limpia()
    L.contorno(e, 6)
    for k in range(3):
        f = (t + k / 3) % 1
        cuadro(L, (-13, 12, -5)[k], 26 + 16 * f, 2.4 * (1 - f) + 0.6, 1, o)


@dos("Arde", modo="ciclo", n=48, amplia=2, nota="cortina de fuego: llamas con puntas que suben del piso, altas y bajas, con escamas de luz; abajo del cuadro es el piso")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    for k, (x, l, a) in enumerate(((-17, 22, 6.4), (15, 26, 7.0), (-6, 36, 8.4), (7, 30, 7.6), (-12, 16, 5.4), (19, 15, 5.0), (0, 20, 6.4))):
        mece = np.radians(90 + 9 * np.sin(w + k * 1.9) + (x * 0.5))
        llama(L, x, 1, mece, l * (0.82 + 0.18 * np.sin(w * 2 + k * 2.3)), a, e, 1.0, mece=1.6)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(e, 6)
    for k in range(5):
        f = (t + k / 5) % 1
        rombo(L, (-14, 9, -3, 17, -19)[k] + 2 * np.sin(w + k), 14 + 30 * f, 2.0 * np.sin(np.pi * f), 0 if f < 0.5 else 1, e if k % 2 else o)


@dos("Charco", modo="ciclo", n=64, amplia=2, nota="charco de lumbre que hierve, visto desde arriba: mancha honda de orilla en picos, venas encendidas que laten y burbujas de luz")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    u = (a / (2 * np.pi) * 11) % 11
    g = np.random.RandomState(5)
    alto = g.uniform(0.1, 1, 12)
    alto[-1] = alto[0]
    j = np.floor(u).astype(int)
    f = np.abs((u % 1) * 2 - 1)
    orilla = 20 + 9.5 * alto[j] * (1 - f) ** 1.3 + 0.8 * np.sin(w + j)
    si = r < orilla
    m = ruido(x * 0.16 + 2 * np.cos(w), y * 0.16 + 2 * np.sin(w), 3)
    L.pon(si, np.where(m > 0.66, 3, np.where(m > 0.42, 4, 5)), e)
    L.pon(si & (r > orilla - 2.2), 3, e)
    vena = np.abs(ruido(x * 0.13 + 7, y * 0.13 + 3, 8) - 0.5) < 0.035 + 0.02 * np.sin(w)
    L.pon(si & vena & (r < orilla - 3), 1, e)
    L.pon(si & (np.abs(ruido(x * 0.13 + 7, y * 0.13 + 3, 8) - 0.5) < 0.012) & (r < orilla - 3), 0, e)
    L.contorno(e, 6)
    for k in range(6):  # burbujas
        f2 = (t + k / 6) % 1
        bx, by = g.uniform(-15, 15), g.uniform(-15, 15) + L.n / 2
        rr = 1 + 3.2 * f2
        d = np.hypot(L.X - bx, L.Y - by)
        if f2 < 0.8:
            L.pon(np.abs(d - rr) < 0.8, 1 if k % 2 else 2, e if k % 3 else o)
        else:
            rombo(L, bx, by, 2.4, 0, e, 1.0)


# ---------------------------------------------------------------- lo demás del jefe
@dos("Carga", modo="ciclo", n=48, amplia=2, nota="la luz que se junta en su garganta: bola blanca con corona de llamas cortas, e hilos de luz que caen hacia el centro; centrada")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    c = L.n / 2
    for k in range(8):
        a = k / 8 * 2 * np.pi + 0.3 * np.sin(w + k)
        llama(L, np.cos(a) * 5, c + np.sin(a) * 5, a + 0.5, 9 + 3 * np.sin(w * 2 + k * 1.7), 4.2, e, 0.8, mece=1.0)
    disco(L, 0, c, 8.5, 2, e)
    disco(L, 0, c, 6.5, 1, e)
    disco(L, 0, c, 4.2 + 0.8 * np.sin(w * 2), 0, e)
    L.limpia()
    L.contorno(e, 6)
    for k in range(9):  # hilos que caen al centro
        f = (t * 2 + k / 9) % 1
        a = k * 2.4
        r0, r1 = 23 - 15 * f, 23 - 15 * min(1, f + 0.28)
        linea(L, (np.cos(a) * r0, c + np.sin(a) * r0), (np.cos(a) * r1, c + np.sin(a) * r1), 0.5, 1.0, 0 if k % 3 else 1, o if k % 3 == 0 else e)


@dos("Astillas", amplia=2, nota="un cristal que truena: fogonazo, astillas largas que salen disparadas girando y polvo de luz; centrado")
def _(L, i, t, e, o):
    c = L.n / 2
    if i == 0:
        return fogonazo(L, i, 0, c, e, puntas=8)
    g = np.random.RandomState(12)
    va = 1 - (1 - t) ** 2.2
    for k in range(11):
        a = k / 11 * 2 * np.pi + g.uniform(-0.25, 0.25)
        lejos, largo, giro = g.uniform(15, 29) * va, g.uniform(7, 13) * (1 - 0.6 * t), g.uniform(-2, 2) * t
        if t < 0.9:
            cristal(L, np.cos(a) * lejos, c + np.sin(a) * lejos + 4 * va - 9 * t * t, a + giro, largo, largo * 0.34, e, tonos=(0, 1, 2, 4) if k % 3 else (0, 1, 3, 5))
    if t < 0.35:
        k = 1 - t / 0.35
        estrella(L, 0, c, 15 * k + 5, 4 * k + 1, 9, 0.4, 1, e, 0.7)
        rombo(L, 0, c, 6 * k + 2, 0, e, 1.2)
    L.limpia()
    L.contorno(e, 6)
    for k in range(9):
        a, v = g.uniform(0, 2 * np.pi), g.uniform(10, 30)
        f = np.clip((t - 0.05 - 0.03 * k) / 0.8, 0, 1)
        if 0 < f < 1:
            rombo(L, np.cos(a) * v * f, c + np.sin(a) * v * f - 8 * f * f, 2.2 * (1 - f) + 0.5, 0 if f < 0.4 else 2, e if k % 3 else o)


def _garras(a, t):
    u = a * 6
    return np.clip(1 - np.abs((u % 1) * 2 - 1) * 1.6, 0, 1) * 0.5


@dos("Zarpa", amplia=2, nota="el zarpazo del jefe: tres garras enormes, paralelas, que barren por enfrente con el filo blanco y la cola deshecha en llamas; vistas por la espalda")
def _(L, i, t, e, o):
    m = medialuna(L, t, _garras, grueso=0.62)
    si, d, s = m["si"], m["d"], m["s"]
    banda = np.floor(d * 3).clip(0, 2)
    q = d * 3 - banda  # dentro de cada garra, de su filo (0) a su lomo (1)
    garra = si & (q < 0.36 + 0.05 * banda) & (s > 0.12 * banda)  # delgadas y separadas: entre una y otra se ve quién está detrás
    L.pon(garra, np.where(q < 0.1, 0, np.where(q < 0.2, 1, np.where(q < 0.3, 2, 3))) + 2.4 * (1 - s) ** 1.5 * (q > 0.1), e)
    L.pon(garra & (q < 0.1) & (s > 0.8), 1, o)  # la punta, de oro
    L.limpia()
    L.contorno(e, 6)
    g = np.random.RandomState(4)
    for j in range(8):
        qq = g.uniform(0.05, 0.85)
        k = (m["cabeza"] - qq) * 2.2
        if 0 < k < 1 and t > 0.06:
            x, y = m["punta"](qq, 1.1 + 0.2 * k)
            rombo(L, x, y + 3 * k, 3.0 * (1 - k) + 0.6, 0 if k < 0.4 else (1, 3)[j % 2], e if j % 3 else o)


@dos("Garra", modo="ciclo", amplia=2, nota="el filo que sale volando: tres garras de luz de pie, curvas, con el filo blanco por delante y lumbre al pie; abajo del cuadro es el piso")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    X, Y = L.X, L.Y
    for k, (cx, alto) in enumerate(((-19, 50), (1, 60), (20, 50))):
        h = alto * (1 + 0.04 * np.sin(w * 2 + k * 2))
        v = np.clip((Y - 1) / h, 0, 1)
        eje = cx - 7 + 15 * v ** 1.8  # se curva hacia un lado, como uña
        medio = 5.2 * (1 - v) ** 0.75 + 0.4
        hoja = (np.abs(X - eje) < medio) & (Y > 1) & (Y < 1 + h)
        q = (X - eje) / np.maximum(medio, 0.1)  # de -1 (el filo) a 1 (el lomo)
        L.pon(hoja, np.where(q < -0.55, 0, np.where(q < -0.1, 1, np.where(q < 0.45, 2, 3))), e)
        L.pon(hoja & (q > -0.1) & (((Y + t * 64) % 16) < 2.2), 1, o)  # escamas de luz que suben
        llama(L, cx - 9, 1, np.radians(115), 9 + 2 * np.sin(w * 2 + k), 3.4, e, 0.8, mece=1.2)
        llama(L, cx + 1, 1, np.radians(60), 7 + 2 * np.sin(w * 2 + k + 2), 3.0, e, 0.8, mece=1.2)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(e, 6)


@dos("Losas", modo="fija", n=96, amplia=5, nota="el piso reventado por su pata: losas rotas de todos tamaños con la lumbre asomando por las juntas y grietas que se escapan; visto desde arriba")
def _(L, i, t, e, o):
    x, y = L.X, L.Y - L.n / 2
    r = np.hypot(x, y)
    g = np.random.RandomState(31)
    for q, l in enumerate((46, 38, 45, 40, 47, 36, 44)):
        ang = q / 7 * 2 * np.pi + g.uniform(-0.3, 0.3)
        pts = quebrado((np.cos(ang) * 20, L.n / 2 + np.sin(ang) * 20), (np.cos(ang) * l, L.n / 2 + np.sin(ang) * l), 5, 2.4, 30 + q)
        for w, tono, esc in ((3.4, 6, LOSA), (1.9, 3, e), (0.8, 1, e)):
            for b in range(len(pts) - 1):
                f = b / (len(pts) - 1)
                linea(L, pts[b], pts[b + 1], w * (1 - 0.75 * f), w * (0.85 - 0.75 * f), tono, esc)
    semillas = []
    for vuelta, (cuantas, lejos) in enumerate(((5, 10.5), (9, 19.5), (13, 28.5), (17, 38.5))):
        for q in range(cuantas):
            ang = (q + 0.5 * vuelta + g.uniform(-0.26, 0.26)) / cuantas * 2 * np.pi
            d = lejos + g.uniform(-2.6, 2.6)
            semillas.append((np.cos(ang) * d, np.sin(ang) * d))
    lejos = np.stack([np.hypot(x - a, y - b) for a, b in semillas])
    orden = np.argsort(lejos, axis=0)
    cual = orden[0]
    d1, d2 = np.take_along_axis(lejos, orden[:1], 0)[0], np.take_along_axis(lejos, orden[1:2], 0)[0]
    junta = d2 - d1
    dentro = cual < 27  # las de hasta afuera sólo cortan derecho a las otras
    tonos = g.randint(1, 4, len(semillas))
    sx, sy = np.array(semillas)[cual, 0], np.array(semillas)[cual, 1]
    canto = ((x - sx) * 0.5 - (y - sy)) > 2.2  # el canto levantado de cada losa, en sombra
    L.pon(dentro, 5, e)
    L.pon(dentro & (junta < 2.6), 3, e)
    L.pon(dentro & (junta < 1.3), 1, e)
    L.pon(dentro & (junta < 0.55) & (r < 16), 0, e)
    L.pon(dentro & (junta >= 2.6), tonos[cual] + canto * 2, LOSA)
    L.pon(dentro & (junta >= 2.6) & (((x - sx) * 0.5 - (y - sy)) < -3), 0, LOSA)
    L.contorno(LOSA, 6)


def bloque(L, x, y, ancho, alto, ang, tonos=(0, 2, 3)):
    """Una losa de piedra vista de canto, ladeada `ang` grados: cara de arriba plana y clara, canto medio, y el lado de sombra."""
    a = np.radians(ang)
    dx, dy = L.X - x, L.Y - y
    u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
    si = (np.abs(u) <= ancho / 2) & (np.abs(v) <= alto / 2)
    L.pon(si, tonos[1], LOSA)
    L.pon(si & (u * (1 if ang < 0 else -1) > ancho * 0.22), tonos[2], LOSA)
    L.pon(si & (v > alto / 2 - max(1.6, alto * 0.28)), tonos[0], LOSA)


@dos("Pisa", amplia=2, nota="la pata que cae: losas de piedra que brincan (bloques de canto cuadrado, la cara de arriba plana, ladeados hacia afuera), luz que sale por las juntas y cascajo cuadrado; abajo del cuadro es el piso")
def _(L, i, t, e, o):
    g = np.random.RandomState(9)
    sube = 1 - (1 - np.clip(t / 0.25, 0, 1)) ** 2
    cae = suave(0.5, 1, t)
    luz = (1 - suave(0.25, 0.8, t))
    for x, h, an in ((-17, 30, 4), (-6, 40, 5), (5, 34, 4), (16, 26, 4), (-25, 16, 3), (25, 18, 3)):  # la luz de las juntas: barras rectas
        alto = h * sube * luz
        for tono, k in ((3, 1.0), (2, 0.75), (1, 0.5), (0, 0.25)):
            L.pon((np.abs(L.X - x) <= an * k) & (L.Y >= 0) & (L.Y <= alto * (0.55 + 0.45 * k)), tono, e)
    for x, ancho, alto, ang, salto in ((-22, 13, 8, 24, 9), (-11, 11, 10, 11, 20), (1, 14, 9, -5, 13), (13, 11, 8, -15, 22), (24, 12, 7, -27, 8), (-4, 8, 6, 8, 30), (8, 7, 5, -10, 28)):
        y = 3 + salto * (sube - 1.15 * cae) + alto / 2
        if y > -alto:
            bloque(L, x * (1 + 0.12 * sube), y, ancho, alto, ang * (0.4 + 0.6 * sube))
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(LOSA, 6)
    for k in range(10):  # cascajo
        a, v = np.radians(g.uniform(15, 165)), g.uniform(16, 32)
        f = np.clip((t - 0.03 * k) / 0.85, 0, 1)
        if 0 < f < 1:
            x, y = np.cos(a) * v * f, 2 + np.sin(a) * v * (f - f * f) * 2.6
            cuadro(L, x, y, 3.4 * (1 - 0.6 * f), (1, 2, 3)[k % 3], LOSA if k % 3 else e)


@dos("Rafaga", amplia=2, nota="una ráfaga de sus alas: media luna de aire en rayas sueltas, con hojas de jade y polvo que arrastra")
def _(L, i, t, e, o):
    m = medialuna(L, t, lambda a, t: 0.25 + 0.25 * np.sin(a * 9), grueso=0.5)
    si, d, s, u = m["si"], m["d"], m["s"], m["u"]
    raya = (np.sin(d * 16 + u * 3) > 0.15) | (d < 0.12)
    L.pon(si & raya, np.where(d < 0.12, 0, np.where(d < 0.4, 1, 2)) + 2.6 * (1 - s) ** 1.3, e)
    L.limpia()
    L.contorno(e, 5)
    g = np.random.RandomState(6)
    for j in range(9):
        q = g.uniform(0.05, 0.9)
        k = (m["cabeza"] - q) * 2.2
        if 0 < k < 1 and t > 0.05:
            x, y = m["punta"](q, 0.75 + 0.5 * g.uniform())
            pico(L, x, y + 3 * k, g.uniform(0, 6) + k * 5, -3.4, 3.4, 1.7, (1, 2, 3)[j % 3], o if j % 3 == 0 else e)


@dos("Pluma", modo="ciclo", n=32, amplia=4, nota="una pluma de luz que vuela de punta: cañón delgado y apenas curvo (lo único blanco), una barba ancha y otra angosta con muescas, punta afilada; la punta va ABAJO")
def _(L, i, t, e, o):
    X, Y = L.X, L.Y
    v = np.clip((Y - 2) / 28, 0, 1)
    eje = 1.6 * np.sin(v * np.pi) - 0.8  # el cañón, apenas curvo
    x = X - eje
    perfil = np.where(v < 0.62, (v / 0.62) ** 0.7, np.clip((0.9 - v) / 0.28, 0, 1) ** 0.6)
    muesca = np.zeros_like(v)
    for c in (0.3, 0.46, 0.6, 0.74):  # cortes en diagonal hacia la punta
        muesca = np.maximum(muesca, np.clip(1 - np.abs(v - c - np.abs(x) * 0.022) / 0.022, 0, 1))
    ancha = (x < 0) & (-x < 6.4 * perfil * (1 - 0.7 * muesca))
    angosta = (x >= 0) & (x < 3.0 * perfil * (1 - 0.7 * np.roll(muesca, 2, axis=0)))
    dentro = (Y > 2) & (Y < 30)
    L.pon(ancha & dentro, np.where(-x < 2.2, 1, np.where(-x < 4.4, 2, 3)), e)
    L.pon(angosta & dentro, np.where(x < 1.4, 2, 3), e)
    L.pon(ancha & dentro & (-x > 3) & (((v * 28) % 4) < 1), 1, o)  # un reflejo de oro en la barba ancha
    L.pon((np.abs(x) < 0.7) & (Y > 1) & (Y < 31), 0, e)
    L.contorno(e, 6)
    for k in range(2):
        f = (t + k / 2) % 1
        rombo(L, (-9, 7)[k], 22 + 8 * f, 1.4 * np.sin(np.pi * f), 1, e, 1.6)


@dos("Perla", modo="ciclo", amplia=2, nota="el aura de la perla: anillo de llamas que gira alrededor del hueco donde va la perla, con chispas; centrado")
def _(L, i, t, e, o):
    w = 2 * np.pi * t
    c = L.n / 2
    for k in range(8):
        a = k / 8 * 2 * np.pi + w / 8 * 1  # un octavo de vuelta por ciclo: el dibujo se repite solo
        llama(L, np.cos(a) * 15, c + np.sin(a) * 15, a + 1.1, 15 + 2.5 * np.sin(w * 2 + k * 2.3), 6.2, e, 0.9, mece=1.3)
    r = np.hypot(L.X, L.Y - c)
    L.pon((r < 17) & (r > 13.4), 2, e)
    L.pon((r < 15.6) & (r > 14.2), 0, e)
    L.quita(r < 12.6)
    L.limpia()
    L.contorno(e, 6)
    for k in range(6):
        f = (t + k / 6) % 1
        a = k * 1.9 + f * 2
        rombo(L, np.cos(a) * (18 + 10 * f), c + np.sin(a) * (18 + 10 * f), 2.2 * np.sin(np.pi * f), 0 if k % 2 else 1, o if k % 2 else e)


@dos("Columna", n=96, amplia=1, nota="la descarga de la perla: columna de luz de orillas rectas que cae del cielo, con el corazón claro y angosto y lenguas de lumbre que le suben por los lados; golpea con un aro de choque; abajo del cuadro es el piso")
def _(L, i, t, e, o):
    X, Y = L.X, L.Y
    cae = (1 - np.clip(t / 0.14, 0, 1)) * 96
    k = 1 - suave(0.4, 1.0, t)
    ancho = 13 * k + 1.2
    g = np.random.RandomState(5)
    if k > 0.03:
        for j in range(12):  # lenguas disparejas que suben pegadas a las orillas
            lado = (-1, 1)[j % 2]
            y = (g.uniform(0, 96) + t * g.uniform(90, 150)) % 110 - 10
            if y > cae:
                llama(L, lado * (ancho - 1.5), y, np.radians(90 - lado * g.uniform(8, 20)), g.uniform(12, 24) * (0.5 + 0.5 * k), g.uniform(4, 6.5), e, 0.75, mece=0.8)
        col = (np.abs(X) < ancho) & (Y > cae)
        q = np.abs(X) / ancho
        L.pon(col, np.where(q < 0.3, 0, np.where(q < 0.55, 1, np.where(q < 0.8, 2, 3))), e)
    if t > 0.12:
        f = np.clip((t - 0.12) / 0.6, 0, 1)
        for j, (a, l, an) in enumerate(((14, 36, 8), (166, 36, 8), (38, 28, 7), (142, 28, 7), (62, 20, 6), (118, 20, 6))):
            llama(L, (-1, 1)[a > 90] * -10, 1, np.radians(a), l * (0.5 + 0.7 * f) * (1 - 0.5 * suave(0.6, 1, t)), an, e, 1 - suave(0.5, 1, t), mece=1.2)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(e, 6)
    if 0.12 < t < 0.6:
        f = (t - 0.12) / 0.48
        rr = 14 + 32 * f
        d = np.hypot(X / rr, (Y - 3) / (rr * 0.24))
        L.pon(np.abs(d - 1) < 0.1 * (1 - f) + 0.03, 0 if f < 0.5 else 2, e)


@dos("Ruge", amplia=2, nota="su rugido: tres aros de sonido con picos hacia afuera que se abren uno tras otro y se rompen; centrado")
def _(L, i, t, e, o):
    c = L.n / 2
    r, a = np.hypot(L.X, L.Y - c), np.arctan2(L.Y - c, L.X)
    for k in range(3):
        f = np.clip((t - 0.14 * k) / 0.62, 0, 1)
        if 0 < f < 1:
            R = 5 + 25 * (1 - (1 - f) ** 1.8)
            n = 10 + 4 * k
            diente = np.clip(1 - np.abs(((a / (2 * np.pi) * n + 0.3 * k) % 1) * 2 - 1) * 2.2, 0, 1)
            fuera, dentro = R + 5.5 * diente * (1 - 0.5 * f), R - 2.0 * (1 - f) - 0.6
            si = (r < fuera) & (r > dentro)
            if f > 0.55:
                si &= ruido(L.X * 0.2, L.Y * 0.2, 4 + k) > (f - 0.55) * 2.2
            L.pon(si, np.where(r < R - 0.6, 0, np.where(r < R + 1.6, 1, 2)) + 3 * f ** 2, e if k != 1 else o)
    L.limpia()
    L.contorno(e, 6)


def _tane(L, i, t, e, o):
    r, a, k, R, W = aro_que_corre(L, i, 22.0)
    n = 20
    u = (a / (2 * np.pi) * n) % n
    f = np.abs((u % 1) * 2 - 1)
    punta = np.clip(1 - f * 2.6, 0, 1) * np.where(np.floor(u) % 2 == 0, 1.0, 0.55)
    fuera, dentro = R + W * (0.1 + 0.8 * punta), R - W * 0.42
    si = (r < fuera) & (r > dentro)
    if t > 0.5:
        si &= ruido(L.X * 0.12, L.Y * 0.12, 5) > suave(0.5, 1.05, t) * 0.9
    esc = np.abs(np.hypot((u % 1) - 0.5, (r - (R - W * 0.2)) / W) - 0.3) < 0.07  # escamas en el cinturón
    L.pon(si, np.where(r < R - W * 0.3, 3, np.where(r < R - W * 0.05, 1, np.where(r < R + W * 0.12, 0, 2))) + 2 * suave(0.45, 1, t), e)
    L.pon(si & esc & (r < R), 0, o)
    L.contorno(e, 6)


for _nombre, _e, _o in (("EstJadeTane", "JadeOro", "Dragon"), ("EstJadeVTane", "JadeV", "JadeM")):
    estampa(_nombre, n=128, amplia=1, nota="el tañido de la campana: aro picudo con cinturón de escamas que corre por el piso (de oro la buena, violeta la maldita); visto desde arriba")(lambda L, i, t, e=_e, o=_o: _tane(L, i, t, e, o))


def dentro(L, puntos):
    """Los pixeles que caen dentro de un polígono."""
    r = np.zeros(L.X.shape, bool)
    for (x0, y0), (x1, y1) in zip(puntos, puntos[1:] + puntos[:1]):
        if y0 != y1:
            r ^= ((L.Y >= min(y0, y1)) & (L.Y < max(y0, y1))) & (L.X < x0 + (L.Y - y0) * (x1 - x0) / (y1 - y0))
    return r


@estampa("EstJadeSombra", modo="fija", n=96, amplia=5, nota="la sombra del dragón que vuela, con su filo de luz: cuernos, cuello, alas de tres dedos y cola con maza; vista desde arriba, la cabeza hacia ABAJO del cuadro")
def _(L, i, t):
    S_ = "Humo"
    u = np.linspace(0, 1, 140)
    ax, ay = 5.5 * np.sin(u * 2 * np.pi * 1.35 + 0.2) * np.interp(u, (0, 0.12, 1), (0.2, 1, 1)), 15 + 70 * u
    grueso = np.interp(u, (0, 0.1, 0.28, 0.4, 0.6, 0.72, 0.85, 1), (3, 2.8, 3.8, 8, 7.5, 3.4, 2.6, 1.6))
    L.pon((np.hypot(L.X[..., None] - ax, L.Y[..., None] - ay) < grueso).any(-1), 6, S_)
    hx = ax[0]
    L.pon(dentro(L, [(hx - 2.5, 1), (hx + 2.5, 1), (hx + 4, 6), (hx + 4, 9), (hx + 7.5, 13), (hx + 6, 19), (hx - 6, 19), (hx - 7.5, 13), (hx - 4, 9), (hx - 4, 6)]), 6, S_)  # hocico y quijada
    for q in (-1, 1):
        tira(L, [(hx + q * 4.5, 17), (hx + q * 10, 21), (hx + q * 12, 27), (hx + q * 17, 31)], [2.2, 1.8, 1.4, 0.2], 6, S_)  # cuernos con su rama
        tira(L, [(hx + q * 11, 23), (hx + q * 18, 23)], [1.4, 0.2], 6, S_)
        tira(L, [(hx + q * 3, 6), (hx + q * 10, 9), (hx + q * 19, 6)], [0.9, 0.8, 0.3], 6, S_)  # bigotes
        ala = [(3, 43), (13, 36), (27, 34), (46, 42), (36, 46), (39, 57), (29, 52), (27, 66), (18, 55), (11, 62), (3, 53)]
        L.pon(dentro(L, [(q * x, y) for x, y in ala]), 6, S_)
        pico(L, q * 4, 58, np.radians(48 if q > 0 else 132), 0, 13, 2.4, 6, S_)  # patas de atrás
    L.pon(np.abs(L.X - ax[-1]) / 5 + np.abs(L.Y - 88) / 7 < 1, 6, S_)  # la maza de la cola
    for q in (-1, 1):
        pico(L, ax[-1], 87, np.radians(90 - q * 62), 0, 9, 2, 6, S_)
    L.contorno("JadeV", 2)
    L.contorno("JadeV", 4)
