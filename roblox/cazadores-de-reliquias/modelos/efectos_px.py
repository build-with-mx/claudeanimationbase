# Tanda de pixel gordo: los mismos dibujos de luz, pero dibujados nativos en rejilla gruesa (el pixel mide 0.3 a 0.5 studs, como los cubitos).
# Cada dibujo es un lienzo de TONOS enteros (0 nada, 1 hondo, 2 medio, 3 claro, 4 blanco); se dibuja con el pixel y al final se amplía con vecino
# más cercano y se le pega un halo liso y flojo debajo. Sustituye a los dibujos viejos del mismo nombre (efectos.py importa este archivo al final).
import numpy as np
from efectos_base import fx, acaba, tira, GRANO_DE, difumina

PI = np.pi
GRIS = np.array([0.0, 0.15, 0.30, 0.52, 1.0])
ALFA = np.array([0.0, 0.75, 0.95, 1.0, 1.0])
H, M, C, W = 1, 2, 3, 4


def nativo(*nombres):
    for n in nombres:
        GRANO_DE[n] = 1


# ---------------------------------------------------------------- lienzo
def lienzo(w, h=None):
    return np.zeros((h or w, w), int)


def ejes(w, h=None):
    """Coordenadas desde el centro (rejilla par: el centro cae entre dos pixeles; impar: en un pixel)."""
    h = h or w
    Y, X = np.mgrid[0:h, 0:w].astype(float)
    return X - (w - 1) / 2, Y - (h - 1) / 2


def pon(t, m, tono):
    """Pinta sin bajar lo que ya es más claro."""
    t[m] = np.maximum(t[m], tono)


def dil(m, ocho=False, k=1):
    m = m.copy()
    for _ in range(k):
        p = np.pad(m, 1)
        o = p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        if ocho:
            o = o | p[:-2, :-2] | p[:-2, 2:] | p[2:, :-2] | p[2:, 2:]
        m = o
    return m


def ero(m, ocho=False, k=1):
    return ~dil(~m, ocho, k)


def orilla(m, ocho=False):
    """Contorno de 1 pixel por dentro (con ocho=False queda fino, unido por esquinas)."""
    return m & ~ero(m, ocho)


def borde(t, tono=H, desde=M, ocho=False, env=False):
    """Borde hondo alrededor de todo lo que sea >= desde."""
    m = t >= desde
    if env:
        m3 = np.vstack([m, m, m])
        d = dil(m3, ocho)[m.shape[0]:2 * m.shape[0]]
    else:
        d = dil(m, ocho)
    t[d & (t == 0)] = tono
    return t


def limpia(t, env=False):
    """Quita los pixeles huérfanos (sin vecino de lado ni de esquina)."""
    m = t > 0
    if env:
        m3 = np.vstack([m, m, m])
    else:
        m3 = m
    p = np.pad(m3, 1)
    n = sum(p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dx or dy))
    if env:
        n = n[m.shape[0]:2 * m.shape[0]]
    t[m & (n == 0)] = 0
    return t


def cuanto(h, u=(0.1, 0.3, 0.55, 0.8)):
    t = np.zeros(h.shape, int)
    for i, x in enumerate(u):
        t[h >= x] = i + 1
    return t


def disco(X, Y, cx, cy, r):
    return (X - cx) ** 2 + (Y - cy) ** 2 < r * r


def anillo(X, Y, r0, r1, cx=0.0, cy=0.0):
    d2 = (X - cx) ** 2 + (Y - cy) ** 2
    return (d2 >= r0 * r0) & (d2 < r1 * r1)


def raya(t, x0, y0, x1, y1, tono, w=1, env=False):
    """Línea de pixeles (índices enteros) por pasos parejos; w = grosor."""
    hh, ww = t.shape
    n = int(max(abs(x1 - x0), abs(y1 - y0)))
    for i in range(n + 1):
        f = i / n if n else 0
        x = int(np.floor(x0 + (x1 - x0) * f + 0.5))
        y = int(np.floor(y0 + (y1 - y0) * f + 0.5))
        for a in range(w):
            for b in range(w):
                yy, xx = y + b, x + a
                if env:
                    yy %= hh
                if 0 <= xx < ww and 0 <= yy < hh:
                    t[yy, xx] = max(t[yy, xx], tono)


def poligono(X, Y, pts):
    """Relleno de un polígono (por centros de pixel)."""
    pts = np.asarray(pts, float)
    m = np.zeros(X.shape, bool)
    j = len(pts) - 1
    for i in range(len(pts)):
        xi, yi = pts[i]
        xj, yj = pts[j]
        if yi != yj:
            c = ((yi > Y) != (yj > Y)) & (X < (xj - xi) * (Y - yi) / (yj - yi) + xi)
            m ^= c
        j = i
    return m


def tramo_m(X, Y, x0, y0, x1, y1, w):
    dx, dy = x1 - x0, y1 - y0
    L2 = dx * dx + dy * dy + 1e-9
    s = np.clip(((X - x0) * dx + (Y - y0) * dy) / L2, 0, 1)
    return np.hypot(X - (x0 + s * dx), Y - (y0 + s * dy)) < w / 2


_CH = {".": 0, " ": 0, "1": 1, "2": 2, "3": 3, "4": 4, "h": 1, "m": 2, "c": 3, "w": 4, "#": 4, "o": 3, "+": 2, "-": 1}


def dibujo(txt):
    """Dibujito escrito con letras: . nada, h/1 hondo, m/2 medio, c/3 claro, w/4/# blanco."""
    fs = [f for f in txt.split("\n") if f.strip() != ""]
    w = max(len(f) for f in fs)
    return np.array([[_CH[c] for c in f.ljust(w, ".")] for f in fs], int)


def pega(t, s, x, y, env=False):
    """Pega un dibujito con la esquina de arriba-izquierda en (x, y)."""
    hh, ww = t.shape
    for j in range(s.shape[0]):
        for i in range(s.shape[1]):
            yy, xx = y + j, x + i
            if env:
                yy %= hh
            if s[j, i] and 0 <= xx < ww and 0 <= yy < hh:
                t[yy, xx] = max(t[yy, xx], s[j, i])


def pega_c(t, s, cx, cy):
    """Pega centrado en (cx, cy) dados desde el centro del lienzo."""
    hh, ww = t.shape
    pega(t, s, int(round((ww - 1) / 2 + cx - (s.shape[1] - 1) / 2)), int(round((hh - 1) / 2 + cy - (s.shape[0] - 1) / 2)))


def esp_x(t):
    return np.maximum(t, t[:, ::-1])


def esp_4(t):
    t = np.maximum(t, t[:, ::-1])
    return np.maximum(t, t[::-1, :])


def rot_4(t):
    return np.maximum(np.maximum(t, np.rot90(t, 1)), np.maximum(np.rot90(t, 2), np.rot90(t, 3)))


def esp_8(t):
    return np.maximum(esp_4(t), esp_4(t).T)


def corridas(sem, w, h, lmin=2, lmax=6):
    """Valores al azar parejos en corridas a lo largo (vetas cuadradas de lmin..lmax pixeles); empata de arriba con abajo."""
    rng = np.random.RandomState(sem)
    v = np.zeros((h, w))
    for x in range(w):
        col = []
        while len(col) < h:
            col += [rng.rand()] * rng.randint(lmin, lmax + 1)
        v[:, x] = np.roll(col[:h], rng.randint(0, lmax))
    return v


def escalon(sem, h, lmin, lmax, lo, hi, entero=True):
    """Fila de valores en escalones (corridas de lmin..lmax)."""
    rng = np.random.RandomState(sem)
    o = []
    while len(o) < h:
        v = rng.uniform(lo, hi)
        o += [int(round(v)) if entero else v] * rng.randint(lmin, lmax + 1)
    return np.array(o[:h])


# ---------------------------------------------------------------- acabado
def tonos(t):
    return GRIS[t], ALFA[t]


def cierra(t, k, lado=None, alto=None, halo=(5.0, 0.5), halo2=None, margen=2, fundido=3, **kw):
    """Amplía k veces, pega el halo flojo y centra en el tamaño final (lado × alto)."""
    g, a = tonos(t)
    g, a = acaba(g, a, k, halo=halo, halo2=halo2, margen=margen, fundido=fundido, **kw)
    hh, ww = g.shape
    lado = lado or ww
    alto = alto or lado
    if (hh, ww) != (alto, lado):
        G = np.full((alto, lado), 0.3)
        A = np.zeros((alto, lado))
        y0, x0 = (alto - hh) // 2, (lado - ww) // 2
        G[y0:y0 + hh, x0:x0 + ww] = g
        A[y0:y0 + hh, x0:x0 + ww] = a
        g, a = G, A
    return g, a


def cierra_cinta(t, continua, halo=(5.0, 0.5)):
    g, a = tonos(t)
    return acaba(g, a, 8, halo=halo, margen=2, fundido=4, lados=True, puntas=False, envuelve_y=continua)


def cierra_tira(ts, k=4, halo=(3.0, 0.5)):
    """16 lienzos de 32×32 (k=4) o 24×24 (k=5) -> hoja de 4×4 cuadros de 128."""
    return tira([cierra(t, k, 128, halo=halo, margen=1, fundido=2) for t in ts])


# ================================================================ 1) CINTAS  (16 de ancho × 64 de largo; el filo a la IZQUIERDA)
CW, CH_ = 16, 64


def _cinta():
    Y, X = np.mgrid[0:CH_, 0:CW]
    return X, Y, lienzo(CW, CH_)


def _chispas(t, pts, tono=C, env=False):
    for x, y in pts:
        if t[y % CH_, x] == 0:
            t[y % CH_, x] = tono


def _media_luna(ancho, sem, pico=0.62, vivo=1.0, amp=0.4):
    """Media luna de tajo: cola arriba, punta abajo, filo blanco a la izquierda, borde de adentro roto en vetas."""
    X, Y, t = _cinta()
    yn = (Y + 0.5) / CH_
    lomo = np.clip((yn - 0.03) / (pico - 0.03), 0, 1) ** 0.8 * np.clip((0.985 - yn) / (0.985 - pico), 0, 1) ** 0.6
    w = ancho * lomo
    x = X - 1
    v = corridas(sem, CW, CH_, 2, 6)
    h = (1 - x / np.maximum(w, 0.01)) * vivo + amp * (v - 0.5) * np.clip(x / 3.0, 0, 1)
    h[(x < 0) | (w < 0.6) | (X > 14)] = 0
    t[:] = cuanto(h)
    return X, Y, t, w, x


@fx("FxCintaTajo", "cinta", familia="Espada")
def cinta_tajo():
    X, Y, t, w, x = _media_luna(12.5, 11)
    pon(t, (x >= 0) & (x <= 1) & (w > 3.0), W)          # filo blanco de 2
    pon(t, (x == 0) & (w > 0.6), W)
    limpia(t)
    _chispas(t, [(13, 30), (12, 47), (14, 38), (9, 55), (10, 14)], C)
    return cierra_cinta(t, False)


@fx("FxCintaFilo", "cinta", familia="Espada")
def cinta_filo():
    X, Y, t, w, x = _media_luna(9.0, 16, pico=0.3, vivo=0.85, amp=0.45)
    pon(t, (x == 0) & (w > 0.6), W)
    pon(t, (x == 1) & (w > 4.0), C)
    pon(t, (x <= 1) & (Y >= 56) & (Y <= 61) & (x >= 0), W)          # la punta, gorda y blanca
    pon(t, (x == 2) & (Y >= 57) & (Y <= 60), C)
    limpia(t)
    _chispas(t, [(10, 9), (11, 22), (9, 40), (12, 31)], M)
    return cierra_cinta(t, False)


@fx("FxCintaRoto", "cinta", familia="Espada")
def cinta_roto():
    X, Y, t = _cinta()
    rng = np.random.RandomState(17)
    # astillas a lo largo: (columna, de, largo, tono)
    tr = [(1, 6, 22, W), (2, 20, 30, C), (3, 4, 9, M), (4, 30, 26, W), (5, 10, 14, C), (6, 44, 12, M), (7, 14, 34, W), (8, 3, 8, C),
          (9, 36, 20, C), (10, 8, 18, M), (11, 26, 28, W), (12, 46, 10, M), (13, 12, 16, C), (14, 34, 8, M), (3, 44, 14, C), (5, 34, 6, M)]
    for c, y0, L, tono in tr:
        t[y0:y0 + L, c] = np.maximum(t[y0:y0 + L, c], tono)
        t[y0 + L:y0 + L + 2, c] = np.maximum(t[y0 + L:y0 + L + 2, c], max(1, tono - 2))   # la punta se apaga en dos escalones
        t[y0 - 1:y0, c] = np.maximum(t[y0 - 1:y0, c], max(1, tono - 1))
    t[:2] = 0
    t[62:] = 0
    return cierra_cinta(t, False, halo=(4.0, 0.45))


@fx("FxCintaRayo", "cinta", continua=True, familia="Rayo")
def cinta_rayo():
    X, Y, t = _cinta()
    vs = [(4, 0), (9, 10), (6, 13), (11, 23), (7, 27), (10, 33), (5, 43), (8, 46), (4, 54), (7, 57), (4, 64)]
    ram = lienzo(CW, CH_)
    for (x0, y0, x1, y1) in [(9, 10, 12, 7), (12, 7, 14, 8), (6, 13, 3, 16), (3, 16, 2, 19), (11, 23, 13, 26), (5, 43, 2, 40), (2, 40, 1, 37),
                             (8, 46, 11, 49), (11, 49, 12, 52), (4, 54, 2, 57)]:
        raya(ram, x0, y0, x1, y1, C, 1, env=True)
    pon(t, ram > 0, C)
    cu = lienzo(CW, CH_)
    for a, b in zip(vs[:-1], vs[1:]):
        raya(cu, a[0], a[1], b[0], b[1], W, 2, env=True)
    borde(cu, M, W, env=True)
    t[:] = np.maximum(t, cu)
    borde(t, H, C, env=True)
    return cierra_cinta(t, True)


@fx("FxCintaHaz", "cinta", continua=True, familia="Martillo")
def cinta_haz():
    X, Y, t = _cinta()
    dx = np.abs(X - 7.5)
    v = corridas(51, CW, CH_, 3, 7)
    h = 1.0 - (dx - 1.5) / 6.2 + 0.34 * (v - 0.5) * (dx > 2)
    t[:] = cuanto(h, (0.12, 0.34, 0.6, 0.86))
    t[:, 0] = 0
    t[:, 15] = 0
    limpia(t, env=True)
    _chispas(t, [(1, 9), (14, 20), (1, 41), (14, 52), (14, 33)], M)
    return cierra_cinta(t, True)


@fx("FxCintaHielo", "cinta", continua=True)
def cinta_hielo():
    X, Y, t = _cinta()
    pon(t, (X == 7) | (X == 8), W)
    # púas: (renglón, lado, largo)
    for y0, lado, L in [(4, 1, 6), (10, -1, 4), (17, -1, 6), (22, 1, 3), (29, 1, 5), (35, -1, 5), (42, 1, 6), (47, -1, 3), (53, -1, 6), (59, 1, 4)]:
        for i in range(L):
            x = 9 + i if lado > 0 else 6 - i
            g = 3 if i < L * 0.34 else 2 if i < L * 0.7 else 1
            for j in range(g):
                y = (y0 - (i + 1) // 2 - j + (g - 1)) % CH_
                tono = W if (i < 2 and j == g - 1) else C
                t[y, x] = max(t[y, x], tono)
    borde(t, H, C, env=True)
    pon(t, ((X == 6) | (X == 9)) & (t == H), M)
    _chispas(t, [(2, 26), (13, 14), (13, 36), (2, 45), (12, 55), (3, 2)], C)
    return cierra_cinta(t, True)


@fx("FxCintaOla", "cinta", continua=True, familia="Martillo", nota="el piso es la orilla izquierda")
def cinta_ola():
    X, Y, t = _cinta()
    a1 = np.array([3, 6, 8, 5, 3, 2, 4, 7, 9, 6, 4, 2, 3, 5, 7, 4])          # crestas de adelante, en bandas de 4
    a2 = a1 + np.array([3, 3, 4, 4, 2, 2, 3, 4, 4, 3, 2, 2, 3, 3, 4, 3])     # plano de atrás
    b = Y // 4
    x = X - 1
    pon(t, (x >= 0) & (x < a2[b]) & (X <= 14), M)
    pon(t, (x >= 0) & (x < a1[b]), C)
    pon(t, (x >= 0) & (x <= 1), W)
    pon(t, (x == 2) & (a1[b] >= 5), W)
    borde(t, H, M, env=True)
    t[:, 0] = 0
    t[:, 15] = 0
    _chispas(t, [(13, 10), (12, 30), (14, 34), (11, 45), (13, 58), (10, 20)], C)
    return cierra_cinta(t, True)


@fx("FxCintaViento", "cinta", continua=True)
def cinta_viento():
    X, Y, t = _cinta()
    for c, y0, L, tono in [(2, 4, 26, C), (4, 40, 18, W), (5, 8, 12, M), (7, 20, 34, W), (9, 58, 20, C), (10, 30, 14, M), (12, 6, 30, W),
                           (13, 44, 14, C), (3, 26, 8, M), (11, 50, 6, M)]:
        for i in range(L):
            y = (y0 + i) % CH_
            tt = tono if 2 <= i < L - 3 else max(H, tono - 1) if 1 <= i < L - 1 else max(H, tono - 2)
            t[y, c] = max(t[y, c], tt)
    return cierra_cinta(t, True, halo=(4.0, 0.45))


CINTAS = ["FxCintaTajo", "FxCintaFilo", "FxCintaRoto", "FxCintaRayo", "FxCintaEnergia", "FxCintaHaz", "FxCintaLlama", "FxCintaSombra", "FxCintaHielo",
          "FxCintaOla", "FxCintaMarea", "FxCintaViento", "FxCintaArena", "FxCintaAgua"]
nativo(*CINTAS)


# ================================================================ 2) CHISPAS, AROS Y GOLPES
def abre(q, ocho=False):
    """De un cuarto (el de abajo-derecha: q[j, i] con i hacia la derecha y j hacia abajo desde el centro) saca el dibujo entero, simétrico."""
    if ocho:
        q = np.maximum(q, q.T)
    arr = np.hstack([q[:, ::-1], q])
    return np.vstack([arr[::-1], arr])


def abre_impar(q, ocho=False):
    """Igual, pero el renglón y la columna 0 del cuarto son el eje (rejilla impar)."""
    if ocho:
        q = np.maximum(q, q.T)
    arr = np.hstack([q[:, :0:-1], q])
    return np.vstack([arr[:0:-1], arr])


@fx("FxBrillo", "suelta")
def brillo():
    q = lienzo(9)
    for i, tono in enumerate([W, W, W, W, C, C, M, H]):
        q[0, i] = tono
    for i in range(3):
        for j in range(3 - i):
            q[j, i] = W
    q[1, 2] = q[2, 1] = C
    q[2, 2] = M
    q[3, 3] = H
    return cierra(abre_impar(q[:9, :9], True)[:17, :17], 15, 256, halo=(7.0, 0.55), halo2=(22.0, 0.3))


@fx("FxRaya", "suelta")
def raya_fx():
    t = dibujo("....hmccccmh....\nhmcwwwwwwwwwwcmh\n....hmccccmh....")
    return cierra(t, 14, 256, halo=(5.0, 0.5), margen=1, fundido=2)


@fx("FxAro", "grande")
def aro():
    X, Y = ejes(51)
    r = np.hypot(X, Y)
    ax, ay = np.abs(X), np.abs(Y)
    a = np.arctan2(np.minimum(ax, ay), np.maximum(ax, ay))
    sec = np.minimum((a / (PI / 4) * 6).astype(int), 5)
    hondo = np.array([3, 1, 4, 2, 5, 2])[sec]
    t = lienzo(51)
    pon(t, (r >= 20.5 - hondo - 1) & (r < 20.5) & (hondo >= 4), H)
    pon(t, (r >= 20.5 - hondo) & (r < 20.5), M)
    pon(t, (r >= 19.5) & (r < 20.5), C)
    pon(t, (r >= 20.5) & (r < 22.5), W)
    pon(t, (r >= 22.5) & (r < 23.5), C)
    borde(t, H, M)
    return cierra(t, 10, 512, halo=(6.0, 0.5), halo2=(16.0, 0.25))


@fx("FxOndas", "grande")
def ondas():
    X, Y = ejes(64)
    r = np.hypot(X, Y)
    ax, ay = np.abs(X), np.abs(Y)
    a = np.arctan2(np.minimum(ax, ay), np.maximum(ax, ay))
    t = lienzo(64)
    pon(t, (r >= 27) & (r < 29) & ~((a > 0.28) & (a < 0.42)), W)
    pon(t, (r >= 26) & (r < 27) & (a < 0.2), C)
    pon(t, (r >= 20) & (r < 22) & (a > 0.16), C)
    pon(t, (r >= 20) & (r < 22) & (a > 0.5), W)
    pon(t, (r >= 13) & (r < 14.4) & (a < 0.56), C)
    pon(t, (r >= 6) & (r < 7.3), M)
    borde(t, H, C)
    return cierra(t, 8, 512, halo=(6.0, 0.5), halo2=(16.0, 0.25))


def _dir(q, r0, r1, dx, dy, tono, w=1):
    """Rayo en el cuarto, desde el centro: pasos enteros (dx, dy) = (1,0), (1,1), (2,1)…"""
    L = np.hypot(dx, dy)
    n = q.shape[0]
    i = 0
    while True:
        x, y = (i * dx) // max(dx, dy), (i * dy) // max(dx, dy)
        rr = np.hypot(x + 0.5, y + 0.5) if (dx and dy) else x + 0.5
        if rr > r1 or x >= n or y >= n:
            break
        if rr >= r0:
            for b in range(w):
                if y + b < n:
                    q[y + b, x] = max(q[y + b, x], tono)
        i += 1


def _quebrada(t, pts, tonos_w):
    """Línea quebrada por tramos; tonos_w = [(tono, grosor)] por tramo (el último se repite)."""
    for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        tono, w = tonos_w[min(i, len(tonos_w) - 1)]
        raya(t, a[0], a[1], b[0], b[1], tono, w)


@fx("FxGrietas", "grande", familia="Martillo")
def grietas():
    t = lienzo(51)
    G = [(W, 2), (W, 2), (W, 1), (C, 1), (M, 1)]
    S = [(C, 1), (M, 1)]
    for pts in [[(25, 25), (29, 20), (29, 15), (34, 10), (34, 6), (37, 3)], [(25, 25), (32, 25), (36, 29), (41, 29), (45, 33), (47, 33)],
                [(25, 25), (25, 31), (29, 35), (29, 41), (33, 45), (33, 48)], [(25, 25), (19, 30), (14, 30), (10, 34), (10, 39), (6, 43)],
                [(25, 25), (21, 21), (15, 21), (11, 17), (6, 17), (3, 14)], [(25, 25), (24, 18), (20, 14), (20, 8), (17, 5), (17, 2)]]:
        _quebrada(t, pts, G)
    for pts in [[(29, 15), (26, 12), (26, 9)], [(36, 29), (37, 34), (40, 37)], [(29, 41), (25, 45), (25, 47)], [(14, 30), (14, 26), (11, 23)],
                [(15, 21), (15, 16), (18, 13)], [(34, 10), (39, 10), (42, 7)], [(41, 29), (44, 26), (47, 26)], [(10, 39), (14, 43), (14, 46)],
                [(20, 14), (15, 9), (15, 7)], [(6, 17), (4, 21), (4, 23)]]:
        _quebrada(t, pts, S)
    X, Y = ejes(51)
    pon(t, np.abs(X) + np.abs(Y) <= 3, W)
    borde(t, H, C)
    for x, y in [(40, 4), (47, 37), (36, 47), (3, 46), (2, 11), (13, 3), (45, 21), (22, 44)]:
        t[y, x] = max(t[y, x], M)
    return cierra(t, 10, 512, halo=(6.0, 0.55), halo2=(18.0, 0.25))


@fx("FxMarco", "grande", familia="Martillo", nota="marco de afuera a 0.78 del medio lado")
def marco():
    q = lienzo(26)
    Y, X = np.mgrid[0:26, 0:26]
    D, d = np.maximum(X, Y), np.minimum(X, Y)
    # luz que se escurre hacia adentro, en columnas de 2
    gota = np.array([2, 2, 0, 0, 3, 3, 1, 1, 2, 2, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])[d]
    pon(q, (D < 19) & (D >= 19 - gota) & (d <= 13), M)
    pon(q, D == 20, W)                                   # el marco grande: corazón blanco a 20/25.6 = 0.78
    pon(q, (D == 19) | (D == 21), C)
    pon(q, (D == 14) & (d >= 3), C)                      # segundo marco, cortado en los ejes
    pon(q, ((X <= 1) & (np.abs(Y - 14) <= 1)) | ((Y <= 1) & (np.abs(X - 14) <= 1)), W)       # cuadrito en cada corte (un rombo tan chico sale cruz)
    pon(q, (X // 2 + Y // 2 == 5), C)                     # tercero: un rombo en escalones
    pon(q, (X // 2 + Y // 2 == 4), M)
    pon(q, (np.maximum(np.abs(X - 17), np.abs(Y - 17)) == 1), C)           # greca de la esquina
    pon(q, (X <= 1) & (Y <= 1), W)                       # punto del centro
    q[23, 5] = q[5, 23] = q[24, 13] = q[13, 24] = q[23, 23] = M            # cuadritos sueltos
    t = abre_impar(q)
    borde(t, H, C)
    return cierra(t, 10, 512, halo=(6.0, 0.6), halo2=(18.0, 0.3))


def _corte(k):
    t = lienzo(32)
    Y, X = np.mgrid[0:32, 0:32]
    d = X + Y - 31                    # a lo ancho del tajo
    s = X - Y                         # a lo largo: -23 (abajo-izquierda) .. 23 (arriba-derecha)
    lente = lambda wm: (np.abs(d) <= np.round(wm * (1 - (s / 24.0) ** 2))) & (np.abs(s) <= 23)
    v = corridas(90, 64, 1, 3, 6)[0]
    az = v[(d + 32) % 64]
    al = v[(s + 32) % 64]
    if k <= 2:
        fin = (-12, 2, 23)[k]
        pon(t, (np.abs(d) <= 0) & (s >= -23) & (s <= fin), W)
        pon(t, (np.abs(d) <= 1) & (np.abs(s - fin) <= 1), W)          # la cabeza
        if k == 2:
            pon(t, lente(1.2), W)
        borde(t, H, C)
        return t
    if k == 3:
        pon(t, lente(3), W)
        pon(t, (np.abs(s) <= 0) & (np.abs(d) <= 9), W)                # destello cruzado
        pon(t, (np.abs(s) <= 1) & (np.abs(d) <= 5), W)
    elif k == 4:
        pon(t, lente(5), W)
        pon(t, (np.abs(s) <= 0) & (np.abs(d) <= 8), C)
    elif k <= 7:
        m = lente(6)
        pon(t, m, (C, M, H)[k - 5])
        pon(t, m & (az > (0.7, 0.55, 0.5)[k - 5]) & (np.abs(d) <= 3), (W, C, M)[k - 5])       # vetas a lo largo
        pon(t, orilla(m, True), W)
    elif k <= 11:
        m = orilla(lente(6 + (k - 7) * 0.34), True)
        pon(t, m & (al > (0.0, 0.25, 0.45, 0.6)[k - 8]), (W, C, C, M)[k - 8])
    else:
        m = orilla(lente(7.4 + (k - 12) * 0.3), True)
        pon(t, m & (al > (0.66, 0.74, 0.8, 0.86)[k - 12]), (M, M, H, H)[k - 12])
        return t
    borde(t, H, C)
    return t


@fx("FxCorte", "tira", modo="una", familia="Espada", nota="tajo en diagonal de abajo-izquierda a arriba-derecha")
def corte():
    return cierra_tira([_corte(k) for k in range(16)])


def _estallido(k):
    q = lienzo(16)
    Y, X = np.mgrid[0:16, 0:16]
    r = np.hypot(X + 0.5, Y + 0.5)
    if k <= 3:
        L = (3, 8, 12, 14)[k]
        _dir(q, 0, L, 1, 0, W)
        if k >= 1:
            _dir(q, L - 3, L, 1, 0, C)
            q[0, :L][q[0, :L] == C] = W if k == 0 else C
            for i in range(L - (2, 3, 4, 4)[k], L):
                q[0, i] = C if i < L - 1 else M
        pon(q, X + Y <= (0, 1, 2, 3)[k], W)
        if k >= 2:
            _dir(q, 0, (0, 0, 4, 6)[k], 1, 1, C)
    else:
        a = np.arctan2(np.minimum(X, Y) + 0.5, np.maximum(X, Y) + 0.5)
        pico = np.maximum(np.clip(1 - a / 0.2, 0, 1), 0.55 * np.clip(1 - (PI / 4 - a) / 0.17, 0, 1))
        R, rin = [(6, 0), (8.5, 0), (10, 3.2), (11, 6.2), (11.8, 8.4), (12.4, 9.8), (12.9, 10.8), (13.3, 11.5), (13.6, 12.0), (13.9, 12.4),
                  (14.1, 12.7), (14.3, 12.9)][k - 4]
        fuera = np.minimum(R * (1 + 0.36 * pico), 14.7)
        m = (r >= rin) & (r < fuera)
        sec = np.minimum((a / (PI / 4) * 5).astype(int), 4)
        if k >= 10:
            m &= np.isin(sec, [[0, 2, 4], [0, 2, 4], [0, 2, 4], [0, 4], [0, 4], [0]][k - 10])
        pon(q, m, (W, W, W, W, W, C, C, C, C, C, M, M)[k - 4])
        if k <= 9:
            pon(q, m & (r >= R - 1.2) & (r < fuera), (C, C, C, C, M, M)[k - 4])       # orilla de afuera un tono abajo
            pon(q, m & (r < rin + 1.2) & (rin > 0), W)                                  # el corazón de la onda
    t = abre(q, True)
    if k <= 9:
        borde(t, H, C)
    return t


@fx("FxEstallido", "tira", modo="una", familia="Espada")
def estallido():
    return cierra_tira([_estallido(k) for k in range(16)])


G2 = ["FxBrillo", "FxRaya", "FxAro", "FxOndas", "FxRayos", "FxGrietas", "FxMarco", "FxCorte", "FxEstallido"]
nativo(*G2)


# ================================================================ 3) SELLOS DE PISO  (64×64; aro de afuera a 29/32 del medio lado)
def _s():
    X, Y = ejes(64)
    return X, Y, np.hypot(X, Y), lienzo(64)


def _q():
    """Cuarto de sello: i hacia la derecha, j hacia abajo, desde el centro."""
    J, I = np.mgrid[0:32, 0:32]
    return I, J, np.hypot(I + 0.5, J + 0.5), np.arctan2(J + 0.5, I + 0.5), lienzo(32)


def _gajo(X, Y, n, giro=0.0):
    """Dobla en n gajos con espejo: u a lo largo del eje del gajo, v >= 0 a un lado."""
    r = np.hypot(X, Y)
    s = 2 * PI / n
    a = ((np.arctan2(Y, X) - giro + s / 2) % s) - s / 2
    return r * np.cos(a), np.abs(r * np.sin(a))


def rombo(X, Y, cx, cy, rx, ry=None):
    return np.abs(X - cx) / rx + np.abs(Y - cy) / (ry or rx) <= 1.0


def caja(X, Y, x0, x1, y0, y1):
    return (X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)


def _sello(t, desde=C):
    borde(t, H, desde)
    return cierra(t, 8, 512, halo=(6.0, 0.5), halo2=(18.0, 0.25))


@fx("FxSelloHielo", "grande")
def sello_hielo():
    I, J, r, th, q = _q()
    q[0:22, 0] = W                                   # aguja de arriba/abajo (con el espejo queda de 2)
    q[20, 1] = q[19, 1] = W
    for j0, n in ((8, 5), (14, 3)):
        for b in range(1, n + 1):
            q[j0 + b, b] = W
    for i in range(0, 20):                           # agujas a 30°: pasos de 2:1
        q[i // 2, i] = W
        q[i // 2 + 1, i] = W
    q[9, 20] = q[10, 20] = W
    for i0, n in ((8, 4), (13, 3)):
        for b in range(1, n + 1):
            q[i0 // 2 + 1 + b, i0] = W
            q[i0 // 2 - (b + 1) // 2, i0 + b] = W
    pon(q, I + J <= 3, W)
    pon(q, rombo(I, J, 24, 0, 2.2), C)               # rombitos entre agujas
    pon(q, rombo(I, J, 12, 21, 2.2), C)
    pon(q, (r >= 28) & (r < 30), W)
    pon(q, (r >= 25.2) & (r < 26.2) & (np.cos(12 * th) > 0.25), C)
    return _sello(abre(q))


@fx("FxSelloEspada", "grande", familia="Espada")
def sello_espada():
    X, Y, r, t = _s()
    d, s = X + Y, X - Y
    pon(t, (np.abs(d) <= 1) & (s >= -16) & (s <= 30) & (np.abs(d) <= (32 - s) / 2.0), C)      # hoja
    pon(t, (d == 0) & (s >= -16) & (s <= 30), W)
    pon(t, (np.abs(d) <= 7) & (s >= -19) & (s <= -17), W)                                    # guarda
    pon(t, (np.abs(d) <= 1) & (s >= -26) & (s <= -20), C)                                    # puño
    pon(t, rombo(X, Y, -15, 15, 2.6), W)                                                     # pomo
    t = esp_x(t)
    for cx, cy in ((0, -21.5), (0, 21.5), (-21.5, 0), (21.5, 0)):
        pon(t, rombo(X, Y, cx, cy, 2.6), W)
    ax, ay = np.abs(X), np.abs(Y)
    a8 = np.arctan2(np.minimum(ax, ay), np.maximum(ax, ay))
    pon(t, (r >= 28) & (r < 30), W)
    pon(t, (np.maximum(ax, ay) < 28.5) & (np.maximum(ax, ay) > 24.5) & (np.minimum(ax, ay) < np.maximum(ax, ay) - 24.5), W)    # picos hacia adentro
    pon(t, (r >= 24.6) & (r < 25.6) & (a8 > 0.22) & (a8 < 0.62), C)
    return _sello(t)


@fx("FxSelloLanza", "grande", familia="Lanza")
def sello_lanza():
    X, Y, r, t = _s()
    ax, ay = np.abs(X), np.abs(Y)
    hoja = poligono(X, Y, [(0, -25), (8.2, -7), (4.6, 0.6), (0, 3), (-4.6, 0.6), (-8.2, -7)])       # sin barra atravesada: con ella parece una cruz
    pon(t, hoja, C)
    pon(t, orilla(hoja, True), W)
    pon(t, (ax < 1) & (Y > -21) & (Y < 2), W)                         # nervio
    pon(t, caja(ax, Y, 0, 1, 2, 24), W)                               # asta
    borla = poligono(X, Y, [(0, 3), (2.6, 4.5), (3.4, 8), (7.4, 17), (4.6, 15.6), (3.6, 19), (0, 15), (-3.6, 19), (-4.6, 15.6), (-7.4, 17), (-3.4, 8), (-2.6, 4.5)])
    pon(t, borla, C)                                                  # la borla, con sus hilos
    pon(t, borla & ((np.abs(ax - 2.5 - np.clip(Y - 8, 0, 9) * 0.32) < 0.6) | (Y < 6)), W)
    for cx, cy in ((20, 0), (15, -15), (15, 15), (13, 4)):
        pon(t, rombo(ax, Y, cx, cy, 2.6 if cx > 13 else 1.6), W if cx > 13 else C)
    pon(t, (r >= 28) & (r < 30), W)
    pon(t, (r >= 24.6) & (r < 25.6) & (np.minimum(ax, ay) > 4), C)
    return _sello(t)


@fx("FxSelloMartillo", "grande", familia="Martillo")
def sello_martillo():
    X, Y, r, t = _s()
    ax, ay = np.abs(X), np.abs(Y)
    D, d = np.maximum(ax, ay), np.minimum(ax, ay)
    pon(t, (D > 27) & (D < 29), W)                                    # marco cuadrado
    pon(t, (D > 23) & (D < 24) & (d < 15) & (d > 3), C)
    q = np.maximum(np.abs(ax - 22), np.abs(ay - 22))                  # bloque de cada esquina
    pon(t, (q > 1.6) & (q < 3), C)
    pon(t, q < 1, W)
    cab = caja(ax, Y, 0, 12, -18, -6)                                 # cabeza
    pon(t, cab, C)
    pon(t, orilla(cab, True) | orilla(ero(cab, True), True), W)
    pon(t, caja(ax, Y, 6, 7, -18, -6), W)
    man = caja(ax, Y, 0, 2, -6, 17)                                   # mango
    pon(t, man, M)
    pon(t, (ax > 1) & man, W)
    for y in (2.5, 6.5, 10.5):
        pon(t, man & (Y == y), W)
    pon(t, caja(ax, Y, 0, 4, 17, 20), W)
    pon(t, caja(ax, Y, 8, 10, 2, 4) | caja(ax, Y, 14, 15, 9, 10) | caja(ax, Y, 10, 11, 14, 15) | caja(ax, Y, 16, 18, -2, 0), C)   # cuadritos del golpe
    return _sello(t)


@fx("FxSelloAlba", "grande", familia="Alba")
def sello_alba():
    X, Y, r, t = _s()
    ax = np.abs(X)
    hy = 6.0
    rs = np.hypot(X, Y - hy)
    arriba = Y < hy
    pon(t, arriba & (rs < 6.5), C)                                    # sol
    pon(t, arriba & (rs >= 8.5) & (rs < 10.5), W)
    c = 32
    for dx, dy, r0, r1 in ((0, -1, 13, 23), (1, -1, 10, 17), (-1, -1, 10, 17), (2, -1, 6.5, 11), (-2, -1, 6.5, 11), (1, -2, 6.5, 10), (-1, -2, 6.5, 10)):
        n = np.hypot(dx, dy)
        for w in (0, 1):
            ox, oy = (w, 0) if dx == 0 else (0, w) if abs(dx) >= abs(dy) and abs(dx) != abs(dy) else (w, 0)
            raya(t, int(c + dx * r0 - (dx < 0 or dx == 0)) + ox * (1 if dx >= 0 else -1), int(c + 5 + dy * r0) + oy * 0,
                 int(c + dx * r1 - (dx < 0 or dx == 0)) + ox * (1 if dx >= 0 else -1), int(c + 5 + dy * r1) + oy * 0, W)
    pon(t, caja(ax, Y, 0, 24, hy, hy + 1.6), W)                       # horizonte
    pon(t, caja(ax, Y, 3, 16, 10, 10.6) | caja(ax, Y, 0, 10, 13, 13.6) | caja(ax, Y, 2, 5, 16, 16.6), C)      # reflejo
    pon(t, rombo(X, Y, 0, 20.5, 2.2), W)
    pon(t, rombo(ax, Y, 17.5, -17.5, 1.6), C)
    th = np.arctan2(Y, X)
    pon(t, (r >= 28) & (r < 30), W)
    pon(t, (r >= 25.2) & (r < 26.2) & (np.cos(16 * th) > 0.3), C)
    return _sello(t)


@fx("FxSelloArco", "grande", familia="Arco")
def sello_arco():
    X, Y, r, t = _s()
    ojo = disco(X, Y, 0, 10, 18.6) & disco(X, Y, 0, -13, 17.6)
    pon(t, ojo & ~ero(ojo, True, 2), W)
    iris = disco(X, Y, 0, -2, 4.6)
    pon(t, iris & ~disco(X, Y, 0, -2, 1.6), W)
    for a, b in (((-16, -11), (-10, -14)), ((-10, -14), (8, -14)), ((8, -14), (17, -10)),         # ceja
                 ((13, -2), (21, -4)),                                                            # rabillo
                 ((-5, 5), (-5, 16)),                                                             # lágrima
                 ((3, 5), (12, 14))):                                                             # rizo
        pon(t, tramo_m(X, Y, a[0], a[1], b[0], b[1], 2.0), W)
    pon(t, caja(X, Y, -7, -3, 16, 18), W)
    for a, b in (((12, 14), (17, 14)), ((17, 14), (17, 9)), ((17, 9), (13, 9)), ((13, 9), (13, 11.5))):
        pon(t, tramo_m(X, Y, a[0], a[1], b[0], b[1], 1.1), W)
    u, v = _gajo(X, Y, 16, PI / 16)
    pon(t, (r >= 28) & (r < 30), W)
    pon(t, (u < 28.5) & (u > 24) & (v < (u - 24) * 0.62), W)          # dientes de sol hacia adentro
    return _sello(t)


@fx("FxSelloSombra", "grande", familia="Sombra")
def sello_sombra():
    """La luna negra: su corona son once lenguas derechas y disparejas (brazos torcidos hacia un mismo lado parecerían otra cosa)."""
    X, Y, r, t = _s()
    n = 11
    th = np.arctan2(Y, X) + PI / 2 + PI / n
    k = np.floor(th * n / (2 * PI)).astype(int) % n
    f = np.abs((th * n / (2 * PI)) % 1.0 - 0.5) * (2 * PI * np.minimum(r, 14) / n)
    largo = np.array([25.4, 18.5, 22.5, 17.5, 23.6, 19.5, 21.0, 24.6, 17.0, 22.0, 18.0])[k]
    len_ = (r >= 11.6) & (r < largo) & (f < 3.4 * np.clip(1 - (r - 11.6) / (largo - 11.6), 0, 1) ** 0.8 + 0.25)
    pon(t, len_, C)
    pon(t, len_ & ~ero(len_, True), W)
    pon(t, (r >= 8.6) & (r < 10.8), W)                                               # el aro del eclipse
    pon(t, disco(X, Y, 0, 0, 8.6) & ~disco(X, Y, 2.8, -2.8, 8.8), M)
    pon(t, rombo(X, Y, 0, 0, 1.6, 5.0), W)                                           # la pupila
    corte = np.zeros(X.shape, bool)
    for a in (0.55, 1.75, 2.5, 3.6, 4.35, 5.5, 6.1):                                 # el aro de afuera, roto en siete pedazos disparejos
        d = (np.arctan2(Y, X) - a + PI) % (2 * PI) - PI
        corte |= np.abs(d) < 0.085
    pon(t, (r >= 28) & (r < 30) & ~corte, W)
    return _sello(t)


@fx("FxSelloCosmos", "grande", familia="Cosmos")
def sello_cosmos():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    c, s = np.cos(-0.38), np.sin(-0.38)
    U, V = X * c - Y * s, X * s + Y * c
    e = (U / 18.0) ** 2 + (V / 5.6) ** 2
    an = (e < 1) & (e > 0.6)
    pon(t, an & ~((r < 10.5) & (V < 0)), W)                                          # anillo (por detrás del planeta no se ve)
    pl = r < 8.6
    hueco = pl & ~an
    t[pl & (V < 0)] = 0
    _lleno(t, pl & ((V < 0) | ~an), M, W)
    pon(t, pl & ~an & ((np.abs(V + 4.5) < 1) | (np.abs(V - 5) < 1)) & ero(pl, True, 1), C)      # bandas
    for cx, cy, L in ((-17, -15, 3), (18, 13, 3), (15, -18, 1), (-15, 16, 1), (-21, 3, 1), (21, -4, 1)):
        pon(t, rombo(X, Y, cx, cy, 2.6 if L > 1 else 1.4), W if L > 1 else C)
    u, v = _gajo(X, Y, 12, 0)
    pon(t, (r >= 28) & (r < 30), W)
    pon(t, (u > 25.4) & (u < 28.5) & (v < 1.0), W)                                   # rayitas de reloj
    pon(t, (r >= 23.2) & (r < 24.2) & (np.cos(12 * th) < 0.3), C)
    return _sello(t)


@fx("FxSelloEngrane", "grande", familia="Martillo")
def sello_engrane():
    X, Y, r, t = _s()
    u12, v12 = _gajo(X, Y, 12, 0)
    u8, v8 = _gajo(X, Y, 8, 0)
    ax, ay = np.abs(X), np.abs(Y)
    pon(t, (r >= 23) & (r < 26.2), W)                                                # corona
    pon(t, (u12 >= 25) & (u12 < 30.2) & (v12 < 2.7), W)                              # dientes
    pon(t, (r >= 19.4) & (r < 20.4), C)
    pon(t, (r >= 8.6) & (r < 11.4), W)                                               # engrane de adentro
    pon(t, (u8 >= 10.5) & (u8 < 14.6) & (v8 < 2.2), W)
    pon(t, (r >= 2.6) & (r < 4.8), W)                                                # eje
    u5, v5 = _gajo(X, Y, 5, -PI / 2)
    pon(t, (v5 < 1) & (r >= 4.8) & (r < 9), C)                                       # cinco rayos: cuatro harían una cruz dentro de un aro
    u8b, v8b = _gajo(X, Y, 8, PI / 8)
    pon(t, rombo(u8b, v8b, 17, 0, 1.7), C)                                           # remaches
    return _sello(t)


@fx("FxSelloGuerra", "grande", familia="Guadana")
def sello_guerra():
    """El yelmo del Señor de la Guerra: sus cuernos rompen un aro de trece púas disparejas. Nunca una cruz: dentro de un aro es un símbolo de odio."""
    X, Y, r, t = _s()
    ax = np.abs(X)
    n = 13
    th = np.arctan2(Y, X) + PI / 2 + PI / n
    k = np.floor(th * n / (2 * PI)).astype(int) % n
    v = np.abs((th * n / (2 * PI)) % 1.0 - 0.5) * (2 * PI / n) * r
    largo = np.array([30.0, 28.0, 30.6, 29.0, 31.0, 28.6, 30.2, 29.6, 29.0, 31.0, 28.4, 30.4, 28.4])[k]
    pon(t, (r >= 23.4) & (r < 25.4), W)
    pon(t, (r >= 25) & (r < largo) & (v < (largo - r) * 0.62), W)
    cuerno = poligono(ax, Y, [(8, -0.5), (15, -1), (20.6, -5), (24, -12.5), (23.4, -25), (18.4, -14.5), (14.4, -9.4), (8, -8.4)])
    t[dil(cuerno, True, 2)] = 0
    _lleno(t, cuerno, C, W)
    for a, b in (((12.6, -10), (13.6, 0)), ((17.6, -13), (21.6, -5))):                # sus dos argollas
        pon(t, tramo_m(ax, Y, a[0], a[1], b[0], b[1], 1.8) & cuerno, W)
    for g, l in ((0, 9.6), (24, 9.0), (48, 7.6)):                                     # la cimera, en abanico
        c, s = np.sin(np.radians(g)), -np.cos(np.radians(g))
        pon(t, tramo_m(ax, Y, 5 * c, -11 + 5 * s, l * c, -11 + l * s, 2.3), C)
    casco = poligono(ax, Y, [(-1, -14.6), (4, -13.8), (7.8, -10.6), (9.6, -5), (9.6, 9), (6.6, 17), (-1, 17)])
    t[dil(casco, True)] = 0
    pon(t, casco & (Y < 3), M)
    pon(t, casco & (Y < 1) & ~ero(casco, True), W)
    pon(t, (ax < 1.1) & (Y > -14.6) & (Y < 3), W)                                     # la costilla de en medio
    ceja = poligono(ax, Y, [(-1, 2.2), (4, 0.2), (12.4, -5.4), (12.4, -2.4), (5, 3.6), (-1, 6.0)])       # la ceja, en pico
    t[dil(ceja, True) | (ax > 7) & (ax < 11) & (Y > -1) & (Y < 5)] = 0
    pon(t, ceja, W)
    pon(t, poligono(ax, Y, [(2.4, 6.6), (8.0, 3.0), (8.0, 5.6), (4.4, 8.4)]), W)      # los ojos
    mejilla = poligono(ax, Y, [(10.2, 4.6), (10.2, 9), (7.4, 16.6), (5.4, 19.4), (5.2, 11), (9.0, 7.4)])
    pon(t, mejilla, C)
    pon(t, mejilla & ~ero(mejilla, True) & (ax > 6.4), W)
    pon(t, (Y > 11) & ((ax < 1) & (Y < 18.4) | (np.abs(ax - 3) < 1.1) & (Y < 16.6)), W)       # los colmillos
    pon(t, (ax < 4.4) & (np.abs(Y - 10) < 1), C)
    return _sello(t)


@fx("FxSelloAbismo", "grande", familia="Hielo", nota="el ojo mira hacia arriba de la imagen; las olas del aro giran como las manecillas")
def sello_abismo():
    X, Y, r, t = _s()
    ax = np.abs(X)
    th = np.arctan2(Y, X)
    f = (th * 8 / (2 * PI)) % 1.0
    ola = (r >= 20) & (r < 21.4 + 5.4 * f ** 0.8) & (f < 0.9)                         # olas que giran como las manecillas
    pon(t, ola, C)
    pon(t, ola & ~ero(ola, True), W)
    pon(t, (r >= 19) & (r < 21), W)
    pon(t, (r >= 28) & (r < 30), W)
    ojo = disco(X, Y, 0, 9.5, 16) & disco(X, Y, 0, -9.5, 16)
    pon(t, ojo & ~ero(ojo, True, 2), W)
    pon(t, disco(X, Y, 0, -1.5, 5.0) & ~disco(X, Y, 0, -1.5, 3.5), W)                # el iris, pegado al párpado de arriba
    pon(t, rombo(X, Y, 0, -1.5, 1.2, 3.4), W)
    for a, b in (((0, -9.5), (0, -15)), ((6.5, -8), (9, -13)), ((12, -5), (15, -8.5))):       # pestañas hacia arriba
        pon(t, tramo_m(ax, Y, a[0], a[1], b[0], b[1], 1.7), W)
    pon(t, rombo(X, Y, 0, 11.5, 1.8, 2.6) | rombo(ax, Y, 7, 10, 1.5, 2.0), C)        # gotas
    return _sello(t)


SELLOS = ["FxSello" + n for n in ("Hielo", "Espada", "Lanza", "Martillo", "Alba", "Arco", "Guadana", "Dragon", "Fuego", "Rayo", "Runas", "Maldicion",
                                  "Sombra", "Cosmos", "Engrane", "Guerra", "Fenix", "Abismo")]
nativo(*SELLOS)


def _lleno(t, m, relleno=C, linea=W, k=1):
    """Forma rellena con su contorno más claro."""
    pon(t, m, relleno)
    pon(t, m & ~ero(m, True, k), linea)


@fx("FxSelloGuadana", "grande", familia="Guadana")
def sello_guadana():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    pon(t, tramo_m(X, Y, -15, 19, 13, -15, 2.2), W)                                  # asta
    pon(t, rombo(X, Y, -16, 20, 2.2), W)
    hoja = disco(X, Y, 1, 2, 21) & ~disco(X, Y, 8.7, 13.6, 30)                       # la hoja es una luna
    pon(t, hoja, C)
    pon(t, hoja & ~disco(X, Y, 1, 2, 19.2), W)
    pon(t, orilla(hoja, True), W)
    pon(t, rombo(X, Y, 11, 9, 1.8), W)
    pon(t, rombo(X, Y, 19, 0, 1.6) | rombo(X, Y, 3, 19, 1.6) | rombo(X, Y, 17, 16, 1.2), C)
    pon(t, (r >= 28) & (r < 30) & (np.cos(20 * th) > -0.35), W)                      # aro de cuentas
    pon(t, (r >= 25.3) & (r < 26.3), C)
    return _sello(t)


@fx("FxSelloFuego", "grande", familia="Fuego")
def sello_fuego():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    f = (th * 12 / (2 * PI)) % 1.0
    pon(t, (r >= 23) & (r < 24.2 + 6.4 * (1 - f) ** 1.3) & (f < 0.8), W)                # corona de lenguas, todas dobladas al mismo lado
    pon(t, (r >= 22) & (r < 24), W)
    fl = disco(X, Y, 0, 6, 8.6) | poligono(X, Y, [(2, -17), (8.3, 5), (-8.3, 5), (-3.5, -6)])
    _lleno(t, fl, C, W, 2)
    den = disco(X, Y, 0, 8.5, 4.0) | poligono(X, Y, [(-0.5, -5), (3.8, 8), (-3.8, 8)])
    pon(t, den, W)
    for cx, cy, rr in ((-14, 4, 2.2), (14, -4, 2.2), (-11, -12, 1.6), (12, 13, 1.6)):
        pon(t, rombo(X, Y, cx, cy, rr, rr * 1.5), C)
    return _sello(t)


@fx("FxSelloRayo", "grande", familia="Rayo")
def sello_rayo():
    """Una nube de tormenta con tres rayos disparejos. Nada cruza el aro: un solo rayo que atraviesa un círculo es un símbolo de odio."""
    X, Y, r, t = _s()
    nube = disco(X, Y, -9.5, -8.5, 5.6) | disco(X, Y, -1.5, -12.2, 8.0) | disco(X, Y, 8.2, -9.6, 6.4) | caja(X, Y, -13, 13, -8.5, -4)
    nube &= Y < -3.6
    _lleno(t, nube, M, W, 2)
    pon(t, (disco(X, Y, -1.5, -12.2, 5.2) & ~disco(X, Y, -0.4, -10.6, 5.2) | disco(X, Y, -9.5, -8.5, 2.8) & ~disco(X, Y, -8.7, -7.4, 2.8)) & nube, C)      # la luz de su lomo
    for x, y, a, g in ((-9.5, -1.6, 11.5, 0.82), (0.8, -1.6, 21.5, 1.15), (10.0, -1.6, 14.5, 0.9)):       # x, y, largo y grosor
        P = [(1.8, 0), (-3.4, 0.56), (-0.5, 0.56), (-2.6, 1.0), (3.6, 0.4), (0.9, 0.4), (3.9, 0)]
        ray = poligono(X, Y, [(x + (u - 0.6) * g, y + v * a) for u, v in P])
        t[dil(ray, True) & ~ray] = np.minimum(t[dil(ray, True) & ~ray], H)
        t[ray] = W
    u, v = _gajo(X, Y, 11, -PI / 2)
    pon(t, (r >= 28) & (r < 30), W)
    pon(t, (u < 28.5) & (u > 25.2) & (v < (u - 25.2) * 0.7), W)
    for cx, cy, rr in ((-18, 6, 2.2), (17.5, 12, 2.2), (-12.5, 17, 1.5), (19.5, -1, 1.5)):
        pon(t, rombo(X, Y, cx, cy, rr), C)
    return _sello(t)


@fx("FxSelloRunas", "grande", familia="Runas")
def sello_runas():
    X, Y, r, t = _s()
    ax, ay = np.abs(X), np.abs(Y)
    pts = [(-1, 1), (3, 1), (3, -3), (-5, -3), (-5, 5), (7, 5), (7, -7), (-9, -7), (-9, 9), (11, 9)]      # espiral cuadrada
    for a, b in zip(pts[:-1], pts[1:]):
        pon(t, caja(X, Y, min(a[0], b[0]) - 1, max(a[0], b[0]) + 1, min(a[1], b[1]) - 1, max(a[1], b[1]) + 1), W)
    th = np.arctan2(Y, X)
    pon(t, (r >= 16.4) & (r < 17.4) & (np.cos(8 * th) > -0.1), C)
    for cx, cy in ((24, 0), (21, 12), (12, 21), (0, 24)):                                # marquitos cuadrados alrededor
        q = np.maximum(np.abs(ax - cx), np.abs(ay - cy))
        pon(t, (q < 2) & (q > 1), W)
    pon(t, rombo(ax, ay, 14.5, 14.5, 1.6), C)
    pon(t, (r >= 28) & (r < 30), W)
    return _sello(t)


@fx("FxSelloMaldicion", "grande", familia="Maldicion")
def sello_maldicion():
    X, Y, r, t = _s()
    ax = np.abs(X)
    pon(t, disco(X, Y, 0, -16, 3.8), W)                                               # el sol que carga
    pon(t, caja(ax, Y, 0, 2.6, -10, -6.4), W)                                         # cabeza
    for a, b in (((3, -10), (5, -12)),                                                # tenazas
                 ((6, -4), (11, -8)), ((11, -8), (10, -14)), ((10, -14), (7, -17)),   # patas de adelante: suben a cargar el sol
                 ((8, 4), (13, 4)), ((13, 4), (16, 8)),                               # de en medio
                 ((6, 11), (11, 15)), ((11, 15), (11, 20))):                          # de atrás
        pon(t, tramo_m(ax, Y, a[0], a[1], b[0], b[1], 1.7), W)
    _lleno(t, caja(ax, Y, 0, 6, -6, -1.6), C, W)                                      # tórax
    el = (X / 8.0) ** 2 + ((Y - 7) / 9.5) ** 2 < 1                                    # élitros
    _lleno(t, el, C, W)
    pon(t, (ax < 1) & (Y > -2) & (Y < 16), W)
    pon(t, el & (np.abs(ax - 4) < 0.6) & (Y > 2) & (Y < 12), M)
    for cx, cy in ((19, -11), (19, 13)):
        pon(t, rombo(ax, Y, cx, cy, 1.7), C)
    u, v = _gajo(X, Y, 24, 0)
    pon(t, (r >= 28) & (r < 30), W)
    pon(t, (u < 28.5) & (u > 25.2) & (v < (u - 25.2) * 0.75), W)                      # serrucho hacia adentro
    return _sello(t)


# ================================================================ 4) SUELTAS Y GALAXIA
@fx("FxCopo", "suelta")
def copo():
    q = lienzo(9)
    q[0:8, 0] = W                                   # aguja parada
    q[0, 0:2] = W
    for i in range(1, 8):                           # aguja a 30° (2:1)
        q[(i + 1) // 2, i] = W
    q[5, 1] = C                                     # barbas: una V por aguja
    q[5, 5] = C
    q[2, 6] = C
    q[7, 0] = C
    q[4, 7] = C
    q[1, 0] = q[0, 1] = q[1, 1] = W
    t = abre_impar(q)
    return cierra(t, 15, 256, halo=(6.0, 0.4), halo2=(20.0, 0.2))


@fx("FxViento", "suelta", nota="media luna con la panza hacia la derecha")
def viento():
    X, Y = ejes(24)
    rA = np.hypot(X + 8.25, Y)
    rB = np.hypot(X + 12.4, Y)
    m = (rA < 12.56) & (rB > 12.94)
    e = 12.56 - rA
    t = lienzo(24)
    t[m] = np.select([e[m] < 1.1, e[m] < 2.2, e[m] < 3.4], [W, C, M], H)
    return cierra(t, 10, 256, halo=(5.0, 0.5), halo2=(12.0, 0.2))


@fx("FxPlaneta", "suelta", familia="Cosmos", brillo=1.6)
def planeta():
    X, Y = ejes(24)
    r = np.hypot(X, Y)
    t = lienzo(24)
    c, s = np.cos(-0.4), np.sin(-0.4)
    U, V = X * c - Y * s, X * s + Y * c
    e = (U / 11.0) ** 2 + (V / 3.4) ** 2
    an = (e < 1) & (e > 0.5)
    pl = r < 6.3
    t[pl] = M
    t[pl & (np.hypot(X - 2.2, Y - 2.2) > 6.0)] = H               # sombra abajo a la derecha
    t[pl & (np.hypot(X + 2.0, Y + 2.2) < 3.6)] = C               # luz arriba a la izquierda
    t[pl & (np.hypot(X + 2.6, Y + 2.8) < 1.5)] = W
    t[pl & (np.abs(V - 0.2) < 0.9) & (t == M)] = C               # banda
    t[an & ~(pl & (V < 0))] = W
    t[an & ~(pl & (V < 0)) & (U > 4) & (V < 0)] = C
    return cierra(t, 10, 256, halo=(5.0, 0.45))


@fx("FxEstrellitas", "suelta", familia="Cosmos")
def estrellitas():
    t = lienzo(24)

    def est(cx, cy, L):
        for i in range(-L, L + 1):
            tono = W if abs(i) < max(1, L - 1) else C if abs(i) < L or L == 1 else M
            t[cy, cx + i] = max(t[cy, cx + i], tono)
            t[cy + i, cx] = max(t[cy + i, cx], tono)
        if L >= 3:
            for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
                t[cy + a, cx + b] = C
    est(8, 8, 5)
    est(17, 15, 3)
    est(7, 18, 2)
    est(18, 5, 1)
    for x, y in ((3, 13), (13, 21), (21, 10), (13, 3)):
        t[y, x] = C
    return cierra(t, 10, 256, halo=(5.0, 0.5), halo2=(12.0, 0.2))


def _espiral(X, Y, brazos, paso, giro=0.0, r0=3.0, r1=28.0, w0=3.2, w1=1.0):
    """Brazos de espiral: regresa (distancia al lomo del brazo, ancho ahí, radio)."""
    r = np.hypot(X, Y)
    th = np.arctan2(Y, X)
    f = ((th - giro - paso * np.log(np.maximum(r, 0.5) / r0)) * brazos / (2 * PI)) % 1.0
    dist = np.abs(f - 0.5) * (2 * PI * r / brazos)
    w = w0 + (w1 - w0) * np.clip((r - r0) / (r1 - r0), 0, 1)
    return dist, w, r


nativo("FxCopo", "FxViento", "FxPlaneta", "FxEstrellitas", "FxGalaxia")


# ================================================================ 5) TIRAS DE UN SOLO GOLPE (32×32 por cuadro)
def _flor(k, puntas, quiral, sem, relleno_damero=False):
    """Bocanada en estrella: nace chica y blanca, se abre, se ahueca y se rompe en cuadritos."""
    X, Y = ejes(32)
    r = np.hypot(X, Y)
    th = np.arctan2(Y, X)
    rng = np.random.RandomState(sem)
    amp = rng.uniform(0.6, 1.0, puntas)
    e = k / 15.0
    R = 4.0 + 10.5 * (1 - (1 - min(1.0, e / 0.6)) ** 2.0)
    fa = (th + quiral * 0.05 * r + quiral * 0.6 * e) * puntas / (2 * PI)
    i = np.floor(fa).astype(int) % puntas
    f = fa % 1.0
    perfil = (1 - f) ** 1.4 if quiral else (1 - np.abs(2 * f - 1)) ** 1.2
    fuera = np.minimum(R * (0.5 + 0.55 * perfil * amp[i]), 14.4)
    rin = 0.0 if k < 6 else 8.5 * ((k - 5) / 10.0)
    m = (r < fuera) & (r >= rin * (0.75 + 0.5 * perfil))
    t = lienzo(32)
    a = (W, W, W, W, C, C, C, C, C, C, C, C, C, C, M, M)[k]
    pon(t, m, max(H, a - 1) if k >= 3 else a)
    if relleno_damero:
        t[m & ((np.floor(X) + np.floor(Y)) % 2 == 0) & (r > R * 0.35)] = max(H, a - 2) if k < 12 else 0
    pon(t, m & ~ero(m, True), a)                                     # orilla viva
    pon(t, m & (r < R * (0.42 - 0.03 * k)), W)                       # corazón que se apaga
    if k >= 11:
        t[(amp[i] < 0.6 + 0.035 * (min(k, 13) - 10)) & (r > 4)] = 0            # se va por gajos
    if k >= 15:
        t[(np.floor(X / 2) + np.floor(Y / 2)) % 2 == 0] = 0          # y al final en cuadritos
    if k <= 8:
        borde(t, H, C)
    ch = rng.uniform(0, 2 * PI, 6)
    for j, an in enumerate(ch):                                       # chispas cuadradas que salen
        d = 6 + 9 * e + j % 3
        x, y = int(15.5 + np.cos(an) * d), int(15.5 + np.sin(an) * d)
        if 2 <= k <= 12 and 1 <= x < 31 and 1 <= y < 31 and t[y, x] == 0:
            t[y, x] = C if k < 9 else M
    return t


@fx("FxLlamarada", "tira", modo="una", familia="Fuego")
def llamarada():
    return cierra_tira([_flor(k, 7, 1, 21) for k in range(16)])


@fx("FxArena", "tira", modo="una", familia="Maldicion")
def arena():
    return cierra_tira([_flor(k, 8, 0, 34, True) for k in range(16)])


def _px(t, x, y, tono):
    x, y = int(np.floor(x + 16)), int(np.floor(y + 16))
    if 1 <= x < t.shape[1] - 1 and 1 <= y < t.shape[0] - 1:
        t[y, x] = max(t[y, x], tono)


@fx("FxSalpica", "tira", modo="una", nota="vista de lado; el piso está abajo")
def salpica():
    by = 12.5
    alfa = np.linspace(-1.1, 1.1, 7)
    rng = np.random.RandomState(14)
    Ls = (9 + 13 * np.cos(alfa) ** 1.6) * rng.uniform(0.85, 1.05, 7)
    ts = []
    for k in range(16):
        t = lienzo(32)
        tt = k / 15.0
        e = 1 - (1 - min(tt / 0.5, 1)) ** 2.2
        cae = 10 * max(0.0, tt - 0.4) ** 2 / 0.36
        s0 = min(1.0, max(0.0, (tt - 0.42) / 0.5))
        tono = (W, W, W, W, W, W, W, W, W, C, C, C, M, M, H, H)[k]
        for i in range(7):
            d = Ls[i] * e
            dx, dy = np.sin(alfa[i]), -np.cos(alfa[i])
            p0 = np.array([alfa[i] * 2.5, by])
            p2 = p0 + np.array([dx * d * 1.12, dy * d + cae])
            p1 = p0 + np.array([dx * d * 0.45, dy * d * 0.75])
            for s in np.linspace(s0 * 0.97, 1, 40):
                p = (1 - s) ** 2 * p0 + 2 * s * (1 - s) * p1 + s ** 2 * p2
                if p[1] <= by:
                    _px(t, p[0], p[1], tono if s > 0.35 or k < 8 else max(H, tono - 1))
            if k >= 1 and k <= 13 and p2[1] < by:                    # gota gorda en la punta
                for a in (0, 1):
                    for b in (0, 1):
                        _px(t, p2[0] - 0.5 + a, p2[1] - 0.5 + b, tono)
        e2 = 1 - (1 - tt) ** 2                                         # aro del piso, de canto
        rx = 2.5 + 11 * e2
        X, Y = ejes(32)
        aro_ = (np.abs(Y - by - 0.5) < 0.6) & (np.abs(X) < rx)
        if k >= 6:
            aro_ &= (np.floor((X + 16) / 2) % 2 == 0) | (np.abs(X) > rx - 3)
        if k >= 11:
            aro_ &= np.abs(X) > rx - 4
        pon(t, aro_, (W, W, W, W, C, C, C, C, M, M, M, M, H, H, H, H)[k])
        if k <= 2:
            pon(t, (np.abs(Y - by + 0.5) < 0.6) & (np.abs(X) < rx - 1), W)
        if k <= 9:
            borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


@fx("FxGeiser", "tira", modo="una", familia="Martillo", nota="vista de lado; el piso está abajo, a 0.42 del centro")
def geiser():
    y0 = 13.0
    angs = np.radians([12, -14, 26, -27, 40, -39, 53, -54, 67, -66, 79, -78])
    rng = np.random.RandomState(52)
    Ls = (9 + 17 * np.cos(angs) ** 1.3) * rng.uniform(0.85, 1.1, len(angs))
    X, Y = ejes(32)
    ts = []
    for k in range(16):
        t = lienzo(32)
        tt = k / 15.0
        e = 1 - (1 - min(tt / 0.4, 1)) ** 2
        suelta = max(0.0, (tt - 0.5) / 0.5)
        tono = (W, W, W, W, W, W, W, W, C, C, C, M, M, M, H, H)[k]
        for i, a in enumerate(angs):                                   # rayos en abanico
            L = Ls[i] * min(1.0, e * 1.15 if i > 3 else e)
            for d in np.arange(L * suelta * 0.9, L, 0.5):
                if k >= 9 and int(d / 2.5) % 2 == (i % 2):
                    continue                                           # se parte en trozos
                tn = tono if d < L * 0.7 else max(H, tono - 1)
                _px(t, np.sin(a) * d, y0 - np.cos(a) * d, tn)
                if i < 6 and k < 12:
                    _px(t, np.sin(a) * d + 1, y0 - np.cos(a) * d, tn)
        alto = 27.5 * e                                                # pilar
        pil = (np.abs(X) < (2 if k < 8 else 1)) & (Y <= y0) & (Y > y0 - alto) & (Y > y0 - alto + 27.5 * suelta * 1.1 - 2)
        if k >= 8:
            pil &= np.floor((Y + 16) / 3) % 2 == 0
        pon(t, pil, tono)
        if k < 9:
            pon(t, (np.abs(X) < 3) & (Y <= y0) & (Y > y0 - alto * 0.45), max(H, tono - 1))
            pon(t, (np.abs(X) < 2) & (Y <= y0) & (Y > y0 - alto), W)
        base = ((X / (7.5 * e + 0.1)) ** 2 + ((Y - y0) / 3.2) ** 2 < 1) & (Y <= y0)       # montón de luz en el piso
        if k < 10:
            pon(t, base, tono)
        pon(t, (np.abs(Y - y0 - 0.5) < 0.6) & (np.abs(X) < 4 + 9 * e) & ((k < 8) | (np.floor((X + 16) / 2) % 2 == 0)), max(H, tono - 1) if k < 13 else 0)
        if k <= 8:
            borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


@fx("FxHumo", "tira", modo="una", familia="Sombra")
def humo():
    X, Y = ejes(24)
    ts = []
    dirs = [0.6, 2.2, 3.7, 5.3]
    for k in range(16):
        t = lienzo(24)
        tt = k / 15.0
        e = 1 - (1 - tt) ** 2.4
        for i, a in enumerate(dirs):
            aa = a + 0.5 * e
            d = 5.6 * e
            rho = (2.2 + 3.4 * e) * (1.0 if i % 2 == 0 else 0.82) * (1 - 0.3 * max(0, tt - 0.7) / 0.3)
            cx, cy = np.cos(aa) * d, np.sin(aa) * d - 1.5 * tt
            m = np.hypot(X - cx, Y - cy) < rho
            f = max(0.0, (tt - 0.35 - 0.05 * i) / 0.65)
            if f > 0:                                                   # un mordisco redondo lo vuelve media luna
                off = rho * (1.1 - 0.9 * f)
                ac = aa + PI + 0.6
                m &= np.hypot(X - cx - np.cos(ac) * off, Y - cy - np.sin(ac) * off) > rho * (0.3 + 0.75 * f)
            tono = (W, W, C, C, C, C, C, M, M, M, M, M, H, H, H, H)[k]
            pon(t, m, max(H, tono - 1))
            pon(t, m & (np.hypot(X - cx + 0.8, Y - cy + 0.8) < rho * 0.62), tono)
        if k >= 14:
            t[(np.floor(X) + np.floor(Y)) % 2 == 0] = 0
        if k < 10:
            borde(t, H, M)
        ts.append(t)
    return cierra_tira(ts, 5, halo=(3.0, 0.45))


nativo("FxLlamarada", "FxArena", "FxSalpica", "FxGeiser", "FxHumo")


# ================================================================ 6) TIRAS EN CICLO (32×32 por cuadro)
@fx("FxOrbe", "tira", modo="ciclo", familia="Cosmos")
def orbe():
    X, Y = ejes(32)
    r = np.hypot(X, Y)
    R = 12.6
    ts = []
    for k in range(16):
        t = lienzo(32)
        den = r < R
        pon(t, den, M)
        an = np.sqrt(np.clip(1 - (Y / R) ** 2, 0, 1)) * R
        for n in range(6):                                             # meridianos que giran
            lam = (k / 16.0 + n) * PI / 3
            if np.cos(lam) > -0.15:
                pon(t, den & (np.abs(X - np.sin(lam) * an) < 0.62), C)
        pon(t, den & (np.abs(Y) < 0.6), C)
        pon(t, (r >= R - 1.3) & den, W)
        pon(t, r < 5.2, C)
        pon(t, r < 3.6, W)
        pon(t, np.hypot(X + 5.5, Y + 5.5) < 1.6, W)                    # brillo
        borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


@fx("FxRemolino", "tira", modo="ciclo")
def remolino():
    X, Y = ejes(32)
    ts = []
    for k in range(16):
        dist, w, r = _espiral(X, Y, 7, 1.25, -(2 * PI / 7) * k / 16.0, 2.0, 14.0, 1.5, 0.7)      # siete brazos: con pocos parece otra cosa
        t = lienzo(32)
        den = (r >= 2) & (r < 14.2)
        pon(t, den & (dist < w), C)
        pon(t, den & (dist < w * 0.55) & (r < 10.5), W)
        pon(t, den & (dist < w) & (r > 12), M)
        pon(t, r < 2.6, W)
        borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


@fx("FxAlma", "tira", modo="ciclo", familia="Guadana")
def alma():
    X, Y = ejes(32)
    ts = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        t = lienzo(32)
        sube = np.round(np.sin(ph))
        Yc = Y + sube
        yy = np.clip((Yc + 3) / 16.0, 0, 1)                            # 0 en el cuello .. 1 en la punta de la cola
        cx = np.round(4.2 * yy * np.sin(ph + yy * 4.0))
        cola = (np.abs(X - cx) < 5.6 * (1 - yy) ** 0.8 + 0.5) & (Yc > -4) & (Yc < 13)
        pon(t, cola, M)
        pon(t, cola & (np.abs(X - cx) < 3.4 * (1 - yy) - 0.4), C)
        cab = np.hypot(X, Yc + 6) < 6.4
        pon(t, cab, C)
        pon(t, np.hypot(X + 0.7, Yc + 6.7) < 5.2, W)
        for ex in (-2.5, 2.5):                                         # ojos y boca
            t[(np.abs(X - ex) < 1.1) & (np.abs(Yc + 6.5) < 1.6)] = 0
        t[(np.abs(X) < 1.1) & (np.abs(Yc + 2.5) < (1.1 if k % 8 < 4 else 0.6))] = 0
        borde(t, H, M)
        ts.append(t)
    return cierra_tira(ts)


def _tira3d(pinta, tonos_):
    cs = []
    for k in range(16):
        g, a = pinta(k)
        cs.append(acaba(g, a, 4, halo=(3.0, 0.4), margen=1, fundido=2))
    return tira(cs)


@fx("FxCristal", "tira", modo="ciclo", brillo=1.6)
def cristal():
    from efectos_base import pinta3d, rot_x, rot_y, rot_z
    from efectos_t1 import _astilla
    V0, Cc = _astilla()

    def uno(k):
        V = rot_z(rot_x(rot_y(V0 * 0.5, PI * k / 16.0), 0.32), 0.38)
        g, a = pinta3d(32, V, Cc, luz=(-0.55, -0.6, 0.6), tonos=(0.17, 0.3, 0.52, 1.0), amb=0.12)
        sil = a > 0
        p = np.pad(sil, 1)
        luz = sil & (~p[1:-1, :-2] | ~p[:-2, 1:-1])                   # arista viva del lado de la luz
        return np.where(luz, np.maximum(g, 0.52), g), a
    return _tira3d(uno, None)


@fx("FxRoca", "tira", modo="ciclo", familia="Martillo", brillo=1.3, nota="con volumen propio: luz de arriba a la izquierda")
def roca():
    from efectos_base import pinta3d, rot_x, rot_y, rot_z
    f = (1 + 5 ** 0.5) / 2
    V = np.array([(-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f),
                  (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1)], float)
    Cc = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
          (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    rng = np.random.RandomState(41)
    V = V / np.linalg.norm(V[0])
    V = V * rng.uniform(0.74, 1.12, (12, 1)) * np.array([1.1, 0.86, 0.95]) * 12.2

    def uno(k):
        Wv = rot_z(rot_x(rot_y(V, 2 * PI * k / 16.0), 0.45), 0.2)
        return pinta3d(32, Wv, Cc, luz=(-0.55, -0.62, 0.56), tonos=(0.13, 0.24, 0.4, 0.62, 0.9), amb=0.1)
    cs = [acaba(*uno(k), 4, halo=None, margen=1, fundido=2) for k in range(16)]
    return tira(cs)


@fx("FxPluma", "tira", modo="ciclo", familia="Alba")
def pluma():
    X, Y = ejes(32)
    ts = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        t = lienzo(32)
        cae = 0.32 * np.cos(ph)                                         # se mece
        Xs = X - np.round(Y * cae)
        an = 0.6 + 4.4 * np.abs(np.cos(ph / 2 + 0.4))                    # gira sobre su caña: se ve ancha o de canto
        v = np.clip((Y + 12.5) / 20.0, 0, 1)
        hw = an * np.sin(PI * v ** 0.8) ** 0.7
        vano = (np.abs(Xs) < hw) & (Y > -12.5) & (Y < 7.5)
        vano &= ~((np.floor(Y + 16 - np.abs(Xs)) % 5 == 0) & ~ero(vano, False) & (np.abs(Xs) > 1.5))      # muescas entre barbas
        pon(t, vano, C)
        pon(t, vano & (np.abs(Xs) > hw - 1.2) & (hw > 2.4), M)
        pon(t, (np.abs(Xs) < 0.6) & (Y > -12.5) & (Y < 13.5), W)        # caña
        borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


@fx("FxPetalo", "tira", modo="ciclo", familia="Alba")
def petalo():
    X, Y = ejes(32)
    ts = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        c, s = np.cos(ph), np.sin(ph)
        U, V = X * c + Y * s, -X * s + Y * c
        b = 0.3 + 0.7 * np.abs(np.cos(ph * 1.0 + 0.5))                   # se voltea mientras gira
        u = np.clip(U / 11.0, -1, 1)
        hw = b * 6.4 * np.sqrt(1 - u * u) * (0.55 + 0.45 * (u + 1) / 2)
        m = (np.abs(V) < hw) & (np.abs(U) < 11)
        t = lienzo(32)
        pon(t, m, C)
        pon(t, m & ~ero(m, True), W)
        pon(t, m & (U < -7), M)
        t[m & (np.abs(V) < 0.6) & (U > -8) & (U < 7) & ero(m, True)] = M   # nervio
        borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


@fx("FxEscarabajo", "tira", modo="ciclo", familia="Maldicion")
def escarabajo():
    X, Y = ejes(32)
    ax = np.abs(X)
    ts = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        ab = 0.5 + 0.5 * np.sin(ph)                                      # 0 alas cerradas .. 1 abiertas
        t = lienzo(32)
        ang = 0.35 + 1.0 * ab                                            # ala: hoja larga que sale del hombro
        c, s = np.cos(ang), np.sin(ang)
        U, V = (ax - 2) * s + (Y + 2) * c, (ax - 2) * c - (Y + 2) * s
        ala = ((U - 6.5) / 7.0) ** 2 + (V / 2.6) ** 2 < 1
        pon(t, ala, M)
        pon(t, ala & ~ero(ala, True), C)
        for a, b in (((3, -6), (6, -9)), ((6, -9), (6, -12)), ((4, 0), (8, -1)), ((8, -1), (10, 2)), ((3, 5), (6, 8)), ((6, 8), (6, 11))):   # patas
            pon(t, tramo_m(ax, Y, a[0], a[1], b[0], b[1], 1.3), W)
        pon(t, caja(ax, Y, 0, 1.6, -9.6, -7), W)                         # cabeza
        pon(t, caja(ax, Y, 0, 3.6, -7, -3.4), W)                         # tórax
        el = (X / 4.6) ** 2 + ((Y - 2.5) / 6.4) ** 2 < 1                 # élitros
        pon(t, el, C)
        pon(t, el & ~ero(el, True), W)
        pon(t, el & (ax < 1) & (Y > -2), W)
        pon(t, disco(X, Y, 0, -12.5, 1.6), W)                            # su solecito
        borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


_CRANEO = dibujo("""
......wwwwwwww......
....wwwwwwwwwwww....
...wwwwwwwwwwwwwc...
..wwwwwwwwwwwwwwcc..
.wwwwwwwwwwwwwwwwcc.
.wwwwwwwwwwwwwwwwcc.
.wwwwwwwwwwwwwwwwcc.
.ww....wwww....wwcc.
.w......ww......wcc.
.w......ww......wcc.
.w......ww......wcc.
.ww....wwww....wwcc.
.wwwwwww..wwwwwwwcc.
..wwwwww..wwwwwwcc..
...wwwwwwwwwwwwcc...
....wwwwwwwwwwcc....
""")
_QUIJADA = dibujo("""
....w.ww.ww.ww.c....
....w.ww.ww.ww.c....
....wwwwwwwwwwcc....
.....wwwwwwwwcc.....
""")
_CRANEO_MEDIO = dibujo("""
....wwwwww....
..wwwwwwwwwc..
.wwwwwwwwwwcc.
.wwwwwwwwwwcc.
.ww...ww...cc.
.w....ww....c.
.ww...ww...cc.
.wwwww..wwwcc.
..wwww..wwcc..
...wwwwwwcc...
...w.ww.wc....
...wwwwwcc....
""")
_CRANEO_CHICO = dibujo("""
..wwww..
.wwwwwc.
w.ww.wc.
w.ww.wc.
wwwwwwc.
.w.w.c..
.wwwc...
""")


@fx("FxCalavera", "tira", modo="una", familia="Guadana")
def calavera():
    ts = []
    rng = np.random.RandomState(32)
    cae = rng.uniform(0.3, 1.0, 20)
    for k in range(16):
        t = lienzo(32)
        if k == 0:                                                       # nace chica
            pega(t, _CRANEO_CHICO, 12, 12)
        elif k == 1:
            pega(t, _CRANEO_MEDIO, 9, 9)
        else:
            baja = (0, 0, 0, 1, 2, 3, 3, 2, 3, 3, 3, 3, 3, 3)[k - 2]     # la quijada baja
            x0, y0 = 6, 4
            pega(t, _CRANEO, x0, y0)
            pega(t, _QUIJADA, x0, y0 + 16 + baja)
            if k >= 10:                                                  # se escurre por columnas
                d = (k - 9) / 6.0
                for c in range(20):
                    n = int(round(cae[c] * d * 9))
                    col = t[:, x0 + c].copy()
                    nuevo = np.zeros_like(col)
                    nuevo[n:] = col[:32 - n]
                    nuevo[:y0 + n + int(d * 15 * cae[(c + 5) % 20])] = 0
                    t[:, x0 + c] = nuevo
                t[t > 0] = np.maximum(H, t[t > 0] - (k - 9) // 2)
                t[30:] = 0
        if k < 12:
            borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


def _glifo_px(trazos, esc=0.62):
    from efectos_t2 import GLIFOS  # noqa: F401
    X, Y = ejes(32)
    t = lienzo(32)
    R_ = lambda v: float(np.round(v * esc))
    for tz in trazos:
        if tz[0] == "l":
            pon(t, tramo_m(X, Y, R_(tz[1]), R_(tz[2]), R_(tz[3]), R_(tz[4]), 2.0), W)
        elif tz[0] == "c":
            cx, cy, R, a0, a1 = R_(tz[1]), R_(tz[2]), max(2.0, R_(tz[3])), tz[4], tz[5]
            rr = np.hypot(X - cx, Y - cy)
            a = np.degrees(np.arctan2(Y - cy, X - cx)) % 360
            span = (a1 - a0) if (a1 - a0) < 360 else 360
            pon(t, (np.abs(rr - R) < 1.0) & (((a - a0) % 360) <= span), W)
        else:
            pon(t, np.hypot(X - R_(tz[1]), Y - R_(tz[2])) < max(1.2, tz[3] * esc), W)
    borde(t, H, C)
    return t


@fx("FxGlifos", "tira", modo="fija", familia="Runas", nota="16 símbolos distintos, uno por cuadro")
def glifos():
    from efectos_t2 import GLIFOS
    return cierra_tira([_glifo_px(g) for g in GLIFOS], halo=(3.5, 0.55))


nativo("FxArcos", "FxOrbe", "FxRemolino", "FxAlma", "FxCristal", "FxRoca", "FxPluma", "FxPetalo", "FxEscarabajo", "FxCalavera", "FxGlifos")


# ================================================================ 7) VUELTA 2: los que se redibujaron a mano
def _tabla(cor):
    """[(valor, corrida)…] -> lista de 64 valores (uno por renglón de cinta)."""
    o = []
    for v, n in cor:
        o += [v] * n
    assert len(o) == CH_, len(o)
    return np.array(o)


# Lenguas que se enroscan: base maciza a la izquierda, cuerpo en S y la punta doblada hacia arriba de la cinta. Tres largos.
_LENGUA_A = """
.www.........cm.
.wwc..........cm
.wwc..........cm
.wwcc........ccm
.wwwc.......ccm.
.wwwc......cccm.
.wwwcc....cccm..
.wwwwc..ccccm...
.wwwwccccccm....
.wwwwwccccm.....
.wwwwwwwcm......
.wwwwwwcm.......
.wwwwwcm........
.wwwwcc.........
.wwwcc..........
.wwwc...........
"""
_LENGUA_B = """
.www......cm....
.wwc.......cm...
.wwcc......cm...
.wwwc.....ccm...
.wwwc....ccm....
.wwwcc.cccm.....
.wwwwccccm......
.wwwwwwcm.......
.wwwwwcm........
.wwwwcm.........
.wwwcc..........
.wwwc...........
"""
_LENGUA_C = """
.www...cm.......
.wwc....m.......
.wwcc..cm.......
.wwwcccm........
.wwwwcm.........
.wwwwc..........
.wwwc...........
.wwwc...........
"""


@fx("FxCintaLlama", "cinta", continua=True, familia="Fuego")
def cinta_llama():
    t = np.vstack([dibujo(x) for x in (_LENGUA_A, _LENGUA_C, _LENGUA_B, _LENGUA_A, _LENGUA_B)])
    t = np.pad(t, ((0, 0), (0, CW - t.shape[1])))
    assert t.shape == (CH_, CW), t.shape
    borde(t, H, M, env=True)
    t[:, 0] = 0
    t[:, 15] = 0
    _chispas(t, [(12, 62), (10, 14), (13, 21), (9, 27), (12, 35), (14, 49), (11, 60), (7, 18)], C)    # brasas junto a las puntas
    _chispas(t, [(14, 12), (11, 23), (13, 33), (12, 47)], M)
    return cierra_cinta(t, True)


@fx("FxCintaSombra", "cinta", continua=True, familia="Sombra")
def cinta_sombra():
    X, Y, t = _cinta()
    izq = _tabla([(4, 3), (3, 4), (4, 1), (5, 3), (4, 3), (3, 3), (2, 3), (3, 3), (4, 2), (5, 4), (4, 3), (3, 4), (4, 4), (5, 3), (4, 2), (3, 3),
                  (2, 3), (3, 3), (4, 2), (5, 4), (4, 4)])
    der = _tabla([(11, 3), (12, 3), (11, 2), (10, 3), (11, 3), (12, 3), (13, 3), (12, 2), (11, 3), (10, 3), (11, 3), (12, 4), (11, 2), (10, 4),
                  (11, 3), (12, 3), (13, 3), (12, 2), (11, 2), (10, 3), (11, 3), (12, 4)])
    vena = _tabla([(7, 3), (8, 4), (7, 4), (6, 3), (7, 3), (8, 3), (9, 3), (8, 3), (7, 4), (6, 3), (7, 3), (8, 4), (7, 3), (6, 4), (7, 3), (8, 3),
                   (9, 3), (8, 3), (7, 5)])
    viva = _tabla([(W, 5), (C, 2), (W, 4), (M, 1), (C, 3), (W, 6), (C, 2), (M, 1), (W, 3), (C, 4), (W, 5), (M, 2), (W, 4), (C, 3), (W, 6), (M, 1),
                   (C, 3), (W, 5), (C, 4)])
    L, Rr, Vn = izq[:, None], der[:, None], vena[:, None]
    pon(t, (X >= L) & (X <= Rr), H)                                   # el jirón: cuerpo hondo
    pon(t, (np.abs(X - Vn) <= 1) & (X > L) & (X < Rr), M)
    pon(t, (np.abs(X - Vn) <= 2) & (X > L + 1) & (X < Rr - 1) & ((Y // 5) % 2 == 0), M)
    for y in range(CH_):                                              # la vena viva, quebrada
        a, b = sorted((vena[y], vena[(y + 1) % CH_]))
        for x in range(a, b + 1):
            t[y, x] = max(t[y, x], viva[y])
        if viva[y] == W and (y // 6) % 2 == 0:
            t[y, vena[y] + 1] = max(t[y, vena[y] + 1], C)
    # hilos que se separan y vuelven: (renglón donde sale, lado, cuánto se aleja en cada renglón)
    for y0, lado, sep in ((5, 1, [1, 2, 2, 3, 3, 3, 3, 2, 2, 1]), (24, -1, [1, 2, 2, 3, 3, 2, 2, 1]), (41, 1, [1, 2, 3, 3, 3, 3, 2, 2, 1]),
                          (52, -1, [1, 2, 2, 2, 3, 3, 2, 1])):
        for i, dd in enumerate(sep):
            y = (y0 + i) % CH_
            x = int(np.clip((der[y] if lado > 0 else izq[y]) + lado * (dd + 1), 1, 14))
            t[y, x] = max(t[y, x], M if 0 < i < len(sep) - 1 else H)
    for x, y in ((3, 9), (12, 16), (2, 30), (13, 34), (12, 58), (3, 47)):       # mordidas en la orilla
        t[y, x] = 0
    for x, y in ((1, 12), (14, 20), (1, 38), (14, 50), (13, 62)):                # jirones sueltos
        t[y, x] = H
    t[:, 0] = 0
    t[:, 15] = 0
    return cierra_cinta(t, True, halo=(5.0, 0.45))


@fx("FxCintaArena", "cinta", continua=True, familia="Maldicion")
def cinta_arena():
    X, Y, t = _cinta()
    # vetas de granos: (columna, renglón donde empieza, largo, tono, grosor)
    for c, y0, L, tono, w in ((2, 46, 15, M, 1), (4, 4, 24, C, 1), (5, 34, 26, W, 2), (8, 10, 32, W, 2), (11, 44, 30, C, 2), (13, 16, 20, M, 1),
                              (10, 58, 12, M, 1), (7, 50, 9, C, 1), (3, 26, 14, C, 1), (12, 22, 16, C, 1), (6, 62, 12, M, 1)):
        for i in range(L):
            y = (y0 + i) % CH_
            cola = min(i, L - 1 - i)
            if cola < 6 and cola % 2 == 1:
                continue                                              # colas punteadas
            tt = max(H, tono - 2) if cola < 2 else max(H, tono - 1) if cola < 6 else tono
            for a in range(w):
                if a == 1 and cola < 8:
                    continue                                          # la veta adelgaza hacia las colas
                t[y, c + a] = max(t[y, c + a], tt)
    for x, y, tono in ((3, 0, C), (1, 8, M), (6, 2, M), (10, 5, C), (12, 9, M), (14, 12, M), (6, 20, C), (3, 31, M), (10, 26, M), (14, 40, C),
                       (1, 36, M), (9, 46, M), (13, 52, C), (3, 62, M), (12, 0, M), (7, 6, H), (2, 20, H), (9, 54, H), (14, 28, H),
                       (4, 54, C), (1, 55, H), (11, 38, H), (7, 30, M)):
        if t[y, x] == 0:
            t[y, x] = tono                                            # granos sueltos
    return cierra_cinta(t, True, halo=(4.0, 0.45))


_CRESTA = dibujo("""
ww..
www.
cwww
.cww
..c.
""")
_RIZO = dibujo("""
.cww.
cw..w
w.cw.
w.ww.
cw...
.c...
""")


def _agua(izq, der, linea_x, tono_cuerpo=M):
    X, Y, t = _cinta()
    L, Rr = izq[:, None], der[:, None]
    pon(t, (X >= L) & (X <= Rr), tono_cuerpo)
    for dx, fase, hueco in ((0, 0, 14), (3, 8, 6), (6, 20, 10)):       # líneas onduladas claras por dentro
        for y in range(CH_):
            x = linea_x[(y + fase) % CH_] + dx
            if (y % 16) in (hueco, hueco + 1) or x >= der[y] - 1 or x <= izq[y]:
                continue
            t[y, x] = C
    return X, Y, t


_ONDA = [(4, 4), (5, 4), (6, 4), (5, 4), (4, 4), (5, 4), (6, 4), (5, 4), (4, 4), (5, 4), (6, 4), (5, 4), (4, 4), (5, 4), (6, 4), (5, 4)]


@fx("FxCintaAgua", "cinta", continua=True, familia="Dragon")
def cinta_agua():
    izq = _tabla([(2, 5), (1, 4), (2, 4), (3, 5), (2, 4), (1, 5), (2, 4), (3, 4), (2, 5), (1, 4), (2, 5), (3, 4), (2, 4), (1, 3), (2, 4)])
    der = _tabla([(9, 4), (10, 5), (9, 3), (8, 5), (9, 4), (10, 4), (9, 5), (8, 4), (9, 4), (10, 5), (9, 4), (8, 5), (9, 4), (10, 4), (9, 4)])
    X, Y, t = _agua(izq, der, _tabla(_ONDA))
    pon(t, X == izq[:, None], C)                                       # orilla izquierda
    pon(t, (X == izq[:, None]) & (izq[:, None] == 1), W)
    pon(t, X == der[:, None], C)
    for y0 in (4, 21, 38, 56):                                         # crestas blancas en la orilla derecha
        pega(t, _CRESTA, 10, y0, env=True)
    borde(t, H, M, env=True)
    t[:, 0] = 0
    t[:, 15] = 0
    _chispas(t, [(14, 3), (13, 11), (14, 20), (14, 30), (13, 45), (14, 37), (14, 55), (13, 63)], C)     # gotas
    _chispas(t, [(12, 15), (13, 33), (12, 50)], W)
    return cierra_cinta(t, True)


@fx("FxCintaMarea", "cinta", continua=True, familia="Hielo", nota="la orilla izquierda es la de afuera (la espuma); empata a lo largo")
def cinta_marea():
    izq = _tabla([(1, 64)])
    der = _tabla([(8, 4), (9, 5), (8, 3), (7, 5), (8, 4), (9, 4), (8, 5), (7, 4), (8, 4), (9, 5), (8, 4), (7, 5), (8, 4), (9, 4), (8, 4)])
    X, Y, t = _agua(izq, der, _tabla(_ONDA) + 1)
    v = corridas(61, CW, CH_, 2, 5)
    pon(t, X == 1, W)                                                  # espuma de afuera, rota
    pon(t, (X == 2) & (v > 0.3), W)
    pon(t, X == 2, C)
    pon(t, (X == 3) & (v > 0.62), W)
    pon(t, (X == 4) & (v > 0.88), C)
    pon(t, X == der[:, None], C)
    for y0 in (3, 19, 35, 51):                                         # rizos que se enroscan hacia la derecha
        pega(t, _RIZO, 9, y0, env=True)
    borde(t, H, M, env=True)
    t[:, 0] = 0
    t[:, 15] = 0
    _chispas(t, [(14, 1), (13, 12), (14, 15), (14, 28), (13, 31), (14, 44), (13, 47), (14, 60), (12, 63)], C)
    return cierra_cinta(t, True)


@fx("FxCintaEnergia", "cinta", continua=True, familia="Cosmos")
def cinta_energia():
    X, Y, t = _cinta()
    v = corridas(26, CW, CH_, 3, 7)
    pon(t, (X >= 4) & (X <= 11) & (v > 0.4), M)
    pon(t, (X >= 5) & (X <= 10), C)
    pon(t, (X >= 6) & (X <= 9), W)
    ida = [1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 14]         # medio paso del hilo, pixel por pixel
    for espejo in (False, True):
        for y in range(CH_):
            f = y % 32
            x = ida[f] if f < 16 else ida[31 - f]
            delante = (f < 16) != espejo                                # un hilo pasa por delante de ida y el otro de vuelta
            if espejo:
                x = 15 - x
            for dy in (0, 1):
                yy = (y + dy) % CH_
                if 4 <= x <= 11:
                    if not delante:
                        continue                                        # por detrás: se corta en el corazón
                    for d2 in (-1, 2):                                  # por delante: se recorta sobre el corazón
                        t[(y + d2) % CH_, x] = M if t[(y + d2) % CH_, x] in (W, C) and not (dy and d2 == -1) else t[(y + d2) % CH_, x]
                    t[yy, x] = W
                else:
                    t[yy, x] = max(t[yy, x], W if dy == 0 else C)
    borde(t, H, C, env=True)
    return cierra_cinta(t, True)


@fx("FxGalaxia", "grande", familia="Cosmos")
def galaxia():
    X, Y = ejes(64)
    r = np.hypot(X, Y)
    th = np.arctan2(Y, X)
    t = lienzo(64)

    def brazos(giro, rs, ws, tonos_):
        f = ((th - giro - 1.45 * np.log(np.maximum(r, 0.5) / 3.0)) * 2 / (2 * PI)) % 1.0
        s = (f - 0.5) * (PI * r)                                        # a lo ancho del brazo; negativo = el filo
        w = np.interp(r, rs, ws)
        den = (r >= rs[0]) & (r <= rs[-1]) & (np.abs(s) < w / 2)
        u = (s + w / 2) / np.maximum(w, 1e-6)
        cortes = np.linspace(0, 1, len(tonos_) + 1)
        for i, tono in enumerate(tonos_):
            pon(t, den & (u >= cortes[i]) & (u < cortes[i + 1]), tono)
    brazos(0.4 + PI / 2, [9, 13, 18, 22], [1.5, 3.6, 3.0, 1.0], (C, M, H))             # dos brazos cortos
    brazos(0.4, [4, 10, 17, 24, 29], [3.0, 6.0, 7.6, 5.0, 1.6], (W, C, M, H))          # dos brazos principales, gordos a la mitad
    pon(t, r < 6.6, C)
    pon(t, r < 5.0, W)
    for cx, cy, L in ((9, 13, 2), (54, 50, 2), (52, 9, 1), (11, 54, 1), (25, 5, 1), (38, 58, 1), (5, 34, 1), (58, 29, 1), (44, 22, 0), (19, 41, 0),
                      (30, 49, 0), (33, 14, 0), (57, 41, 0), (6, 22, 0)):
        if t[cy, cx] == 0:                                               # estrellitas en los huecos
            for i in range(-L, L + 1):
                tono = W if (i == 0 and L > 0) else C if L > 0 else M
                t[cy, cx + i] = max(t[cy, cx + i], tono if abs(i) < 2 else M)
                t[cy + i, cx] = max(t[cy + i, cx], tono if abs(i) < 2 else M)
    return cierra(t, 8, 512, halo=(6.0, 0.5), halo2=(18.0, 0.3))


@fx("FxRayos", "grande")
def rayos():
    X, Y = ejes(51)
    r = np.hypot(X, Y)
    t = lienzo(51)

    def rayo(grados, L, b):
        a = np.radians(grados)
        dx, dy = np.cos(a), np.sin(a)
        nx, ny = -dy, dx
        m = poligono(X, Y, [(dx * 2 + nx * b, dy * 2 + ny * b), (dx * L, dy * L), (dx * 2 - nx * b, dy * 2 - ny * b)])
        m |= tramo_m(X, Y, 0, 0, dx * (L - 0.5), dy * (L - 0.5), 1.0)
        pon(t, m, M)
        pon(t, m & (r < L * 0.82), C)
        pon(t, m & (r < L * 0.58), W)
    for g, L in ((22.5, 12), (67.5, 10), (112.5, 13), (157.5, 11), (202.5, 12.5), (247.5, 10), (292.5, 13.5), (337.5, 9.5)):    # ocho cortos
        rayo(g, L, 1.25)
    for g, L in ((0, 24), (45, 17.5), (90, 22), (135, 20), (180, 23.5), (225, 16.5), (270, 21), (315, 19)):                     # ocho largos, de 3 pixeles en la base
        rayo(g, L, 1.9)
    pon(t, r < 6.4, W)
    pon(t, (r >= 6.4) & (r < 7.4) & (t > 0), W)
    borde(t, H, C)
    for x, y in ((48, 20), (4, 31), (30, 3), (20, 47), (41, 42), (9, 10)):
        if t[y, x] == 0:
            t[y, x] = C
    return cierra(t, 10, 512, halo=(6.0, 0.55), halo2=(18.0, 0.3))


@fx("FxArcos", "tira", modo="ciclo", familia="Rayo")
def arcos():
    ts = []
    for k in range(16):
        rng = np.random.RandomState(500 + k * 11)
        t = lienzo(32)

        def zig(a, w, tono, rama):
            d = rng.uniform(-0.35, 0.35)
            p0 = np.array([15.0 + 12.5 * np.cos(a), 15.0 + 12.5 * np.sin(a)])
            p1 = np.array([15.0 - 12.5 * np.cos(a + d), 15.0 - 12.5 * np.sin(a + d)])
            v = p1 - p0
            n = np.array([-v[1], v[0]]) / np.hypot(*v)
            sg = rng.choice([-1, 1])
            pts = [p0]
            for i, f in enumerate((0.2, 0.42, 0.62, 0.82)):               # quiebres largos, alternados
                pts.append(p0 + v * f + n * sg * (1 if i % 2 == 0 else -1) * rng.uniform(2.5, 5.0))
            pts.append(p1)
            pts = [np.clip(np.round(q), 2, 28).astype(int) for q in pts]
            for u, q in zip(pts[:-1], pts[1:]):
                raya(t, u[0], u[1], q[0], q[1], tono, w)
            if rama:                                                      # una rama corta
                m = pts[2]
                e = np.clip(np.round(m + n * sg * rng.uniform(4, 6) + v / np.hypot(*v) * rng.uniform(2, 4)), 2, 29).astype(int)
                raya(t, m[0], m[1], e[0], e[1], C, 1)
        a0 = rng.uniform(0, PI) + k * 0.7
        zig(a0, 2, W, True)
        if k % 2 == 1:                                                    # a veces, una chispa suelta en una esquina (nunca cruza a la otra)
            cx, cy = ((4, 4), (24, 5), (5, 24), (24, 24))[(k // 2) % 4]
            raya(t, cx, cy, cx + 3, cy + 2, C, 1)
            raya(t, cx + 3, cy + 2, cx + 1, cy + 4, C, 1)
        borde(t, H, C)
        ts.append(t)
    return cierra_tira(ts)


_CABEZA_DRAGON = dibujo("""
.....ww....ww.........
....ww....ww..........
...ww....ww...........
....ww..ww.......w....
w....wwwww........w...
ww..wwwwwwww......w...
.wwwww..wwwwww...w....
wwwwww..wwwwwwwww.....
.wwwwwwwwwwwwwwwwww...
wwwwwwwwww...w..w.....
.wwwwwwww.............
wwwwwwwwww...w........
.wwwwwwwwwwwwww.......
...ww..wwwww..........
....w....ww...........
""")


@fx("FxSelloDragon", "grande", familia="Dragon")
def sello_dragon():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    RC = 18.0
    th0 = np.arctan2(-14.6, -10.5)                       # el cuello sale de la nuca…
    tot = (th0 - np.radians(-58)) % (2 * PI)             # …da la vuelta y la cola llega a la boca
    s = ((th0 - th) % (2 * PI)) / tot
    hw = 3.3 - 2.3 * np.clip(s, 0, 1)
    cu = (np.abs(r - RC) < hw) & (s <= 1)
    pon(t, cu, M)
    pon(t, cu & ((np.floor(s * 44) + np.floor(r)) % 2 == 0) & ero(cu, True), C)                 # escamas
    pon(t, cu & ~ero(cu, True), W)
    fr = (s * 15) % 1.0
    pon(t, (r >= RC + hw - 0.3) & (r < RC + hw + 2.6 * (1 - fr)) & (s > 0.12) & (s < 0.86), W)    # cresta del lomo
    cab = np.zeros((64, 64), bool)
    cab[6:6 + _CABEZA_DRAGON.shape[0], 20:20 + _CABEZA_DRAGON.shape[1]] = _CABEZA_DRAGON > 0
    t[dil(cab, True, 2) & ((Y < -12) | ((X > -8) & (Y < -9)))] = 0                                                         # aire alrededor de la cabeza
    pega(t, _CABEZA_DRAGON, 20, 6)
    t[16, 31:40] = W                                                                             # la punta de la cola, entre los dientes
    t[15:17, 40:44] = W
    pon(t, r < 4.2, W)                                   # la perla
    pon(t, (r >= 6.6) & (r < 7.6), C)
    for a in (-90, -18, 54, 126, 198):                                 # cinco: con cuatro parece una mira
        pon(t, rombo(X, Y, 10.8 * np.cos(np.radians(a)), 10.8 * np.sin(np.radians(a)), 1.7), C)
    pon(t, (r >= 28) & (r < 30), W)
    return _sello(t)


_CABEZA_FENIX = dibujo("""
.w..w..w...
.w..w.w....
..w.w.w....
..wwwww....
.wwwwwww...
.www.wwwwww
.wwwwwwww..
..wwwww....
..wwwww....
""")


@fx("FxSelloFenix", "grande", familia="Fuego")
def sello_fenix():
    X, Y, r, t = _s()
    ax = np.abs(X)
    u, v = _gajo(X, Y, 20, 0)
    pon(t, (r >= 24.6) & (r < 26.4), W)                                              # corona de plumas redondas
    pon(t, (u >= 26) & (u < 30.4) & (v < 2.7 * np.sqrt(np.clip(1 - ((u - 26) / 4.4) ** 2, 0, 1))), W)
    for (bx, by), wd in (((5.5, -21.5), 2.6), ((11, -20), 2.8), ((16, -16.5), 2.8), ((19.5, -11.5), 2.6), ((21, -5.5), 2.4)):    # cinco plumas por ala
        pon(t, tramo_m(ax, Y, 4, -3.5, bx, by, wd), C)
        pon(t, tramo_m(ax, Y, 4 + (bx - 4) * 0.45, -3.5 + (by + 3.5) * 0.45, bx, by, wd), W)
        pon(t, tramo_m(ax, Y, 4, -3.5, bx, by, 1.0), W)
    pon(t, tramo_m(ax, Y, 2, -4, 9, -2, 3.0), W)                                     # hombro
    for a, b in (((1.5, 5), (3, 11)), ((3, 11), (7, 16)), ((7, 16), (11.5, 18)), ((11.5, 18), (15, 16)), ((15, 16), (15.5, 12.5)),
                 ((15.5, 12.5), (13, 11)), ((13, 11), (11.5, 13))):                  # cola larga en dos rizos
        pon(t, tramo_m(ax, Y, a[0], a[1], b[0], b[1], 2.0), W)
    pon(t, tramo_m(X, Y, 0, 5, 0, 15, 2.2), C)
    pon(t, rombo(X, Y, 0, 16.5, 2.4, 3.2), W)
    cu = poligono(X, Y, [(0, -9), (4.2, -4), (3.4, 4), (0, 8), (-3.4, 4), (-4.2, -4)])
    t[dil(cu, True) & ~cu] = 0
    _lleno(t, cu, C, W)
    cab = np.zeros((64, 64), bool)
    cab[13:13 + _CABEZA_FENIX.shape[0], 27:27 + _CABEZA_FENIX.shape[1]] = _CABEZA_FENIX > 0
    t[dil(cab, True) & (Y < -9.5)] = 0
    pega(t, _CABEZA_FENIX, 27, 13)
    return _sello(t)


@fx("FxSelloSol", "grande", familia="Alba", nota="el sello de la cortina del Dios: sol de once rayos escalonados y disparejos, máscara serena de ojos cerrados")
def sello_sol():
    X, Y, r, t = _s()
    th = np.arctan2(Y, X)
    n = 11
    largos = (14.5, 9, 12.5, 8, 15, 10.5, 8.5, 13.5, 9.5, 12, 10)           # disparejos: ninguno igual a su vecino
    for k in range(n):
        a = -PI / 2 + k * 2 * PI / n                                         # uno apunta arriba
        u = X * np.cos(a) + Y * np.sin(a)
        v = np.abs(-X * np.sin(a) + Y * np.cos(a))
        L = largos[k]
        f = (u - 12.5) / L
        ancho = np.where(f < 0.4, 3.0, np.where(f < 0.75, 2.0, 1.0))         # tres escalones
        rayo = (u >= 12.5) & (f < 1) & (v < ancho)
        _lleno(t, rayo, C, W)
    pon(t, (r >= 28) & (r < 30), W)
    cara = r < 11.6
    t[dil(cara, True) & ~cara] = 0
    _lleno(t, cara, M, W)
    pon(t, (r >= 8.6) & (r < 9.4) & (Y < -4.5), C)                           # diadema
    pon(t, rombo(X, Y, 0, -7, 1.6, 2.0), W)
    for s in (-1, 1):                                                        # ojos cerrados: una raya que baja en las puntas
        pon(t, caja(X, Y, s * 4.5 - 2.5, s * 4.5 + 2.5, -1.6, -0.6), W)
        pon(t, caja(X, Y, s * 4.5 + s * 2.4 - 0.6, s * 4.5 + s * 2.4 + 0.6, -0.6, 0.6), W)
    pon(t, caja(X, Y, -0.6, 0.6, -1.5, 3.4), C)                              # nariz
    pon(t, caja(X, Y, -1.6, 1.6, 2.4, 3.4), C)
    pon(t, caja(X, Y, -2.6, 2.6, 5.6, 6.6), W)                               # boca quieta
    return _sello(t)


nativo("FxCintaLlama", "FxCintaSombra", "FxCintaArena", "FxCintaAgua", "FxCintaMarea", "FxCintaEnergia", "FxGalaxia", "FxRayos", "FxArcos",
       "FxSelloDragon", "FxSelloFenix", "FxSelloSol")
