# Tanda 2: comunes y los otros poderes.
import numpy as np
from efectos_base import (fx, malla, polar, pliega, gira, ruido, fbm, azar_px, sal,
                          dist_tramo, tramo, linea, contorno, erosiona, difumina,
                          pinta3d, rot_x, rot_y, rot_z, escalona, acaba, calor,
                          calor_tira, tira, RAMPA, RAMPA_HUMO, RAMPA_SELLO)
from efectos_t1 import malla_cinta, acaba_cinta, fin_puntas

PI = np.pi
mx = np.maximum

_B4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32.0


def bayer(n, m=None):
    """Trama ordenada 4x4 (0..1) para granear con intención."""
    m = m or n
    return np.tile(_B4, (m // 4 + 1, n // 4 + 1))[:m, :n]


def poli(X, Y, pts, w0, w1, c0=1.0, c1=None, dur=0.35):
    """Línea quebrada que adelgaza de w0 a w1 a lo largo de todo su largo."""
    c1 = c0 if c1 is None else c1
    pts = np.asarray(pts, float)
    ls = np.hypot(*(pts[1:] - pts[:-1]).T)
    ac = np.concatenate([[0], np.cumsum(ls)]) / max(ls.sum(), 1e-6)
    h = np.zeros(X.shape)
    for i in range(len(pts) - 1):
        a, b = ac[i], ac[i + 1]
        h = mx(h, tramo(X, Y, pts[i, 0], pts[i, 1], pts[i + 1, 0], pts[i + 1, 1],
                        w0 + (w1 - w0) * a, w0 + (w1 - w0) * b,
                        c0 + (c1 - c0) * a, c0 + (c1 - c0) * b, dur))
    return h


def arco_m(X, Y, cx, cy, R, a0, a1, w):
    """Máscara de un arco (ángulos en grados, y hacia abajo)."""
    d = np.abs(np.hypot(X - cx, Y - cy) - R)
    a = np.degrees(np.arctan2(Y - cy, X - cx)) % 360
    a0 %= 360
    span = (a1 - a0) % 360 if (a1 - a0) % 360 != 0 else 360
    return (d < w / 2) & (((a - a0) % 360) <= span)


def lobulos(X, Y, t, sem, N, cal, lej=(15, 21), rad=(7, 12), sube=2.5):
    """Bocanada de bolas que se abren y se muerden en jirones enroscados."""
    rng = np.random.RandomState(sem)
    dirs = 2 * PI * (np.arange(N) + rng.uniform(-0.25, 0.25, N)) / N
    gr = (np.arange(N) % 2 == 0)
    ra = np.where(gr, rng.uniform(rad[1] - 1.5, rad[1], N), rng.uniform(rad[0], rad[0] + 2, N))
    le = np.where(gr, rng.uniform(lej[0], lej[0] + 2, N), rng.uniform(lej[1] - 2.5, lej[1], N))
    sg = rng.choice([-1, 1], N)
    ret = rng.uniform(0.0, 0.18, N)
    e = 1 - (1 - t) ** 2.6
    h = np.zeros(X.shape)
    for i in range(N):
        a = dirs[i] + sg[i] * 0.55 * e
        d = le[i] * e
        cx, cy = np.cos(a) * d, np.sin(a) * d - sube * t
        rho = ra[i] * (0.55 + 0.5 * e) * (1 - 0.25 * sal(t, 0.7, 1.0))
        rl = np.hypot(X - cx, Y - cy) / rho
        hi = np.clip((1 - rl) * 1.5 + 0.2, 0, 1) * (rl < 1) * cal
        f = sal(t, 0.33 + ret[i], 1.12 + ret[i])
        if f > 0.01:
            ac = a + PI + sg[i] * (0.4 + 3.3 * f)
            off = rho * (1.0 - 0.72 * f)
            rc = np.hypot(X - cx - np.cos(ac) * off, Y - cy - np.sin(ac) * off) / (rho * (0.25 + 0.82 * f))
            hi = hi * np.clip((rc - 1) * 2.5 + 0.2, 0, 1)
        h = mx(h, hi)
    return h


# ------------------------------------------------------------ 20 FxLlamarada
@fx("FxLlamarada", "tira", modo="una", familia="Fuego")
def llamarada():
    n = 64
    X, Y = malla(n)
    r, th = polar(X, Y)
    rng = np.random.RandomState(21)
    N = 10
    angs = 2 * PI * (np.arange(N) + rng.uniform(-0.35, 0.35, N)) / N
    amp = rng.uniform(0.5, 1.0, N)
    amp[::3] = 1.0
    anc = rng.uniform(0.3, 0.46, N)
    sg = rng.choice([-1, 1], N)
    hs = []
    for k in range(16):
        t = k / 15.0
        h = np.zeros((n, n))
        # humo que queda: bolas tenues que suben
        if t > 0.2:
            h = mx(h, lobulos(X, Y + 2, (t - 0.2) / 0.8 * 0.9 + 0.1, 33, 8,
                              0.4 - 0.16 * t, lej=(14, 20), rad=(7, 11), sube=4.0))
        # lenguas de fuego: lóbulos curvados que se estiran y se despegan
        f = min(t / 0.8, 1.0)
        Rm = 11 + 19.5 * (1 - (1 - f) ** 3.0)
        S = np.zeros((n, n))
        for i in range(N):
            tb = th - sg[i] * 0.02 * r * (0.5 + 1.6 * f)      # se enroscan
            da = np.abs(((tb - angs[i] + PI) % (2 * PI)) - PI)
            S = mx(S, amp[i] * np.clip(1 - da / (anc[i] * (1 - 0.45 * f)), 0, 1) ** 0.75)
        Rout = Rm * (0.4 + 0.6 * S)
        rin = Rm * 1.0 * sal(f, 0.42, 1.0) * (0.62 + 0.38 * (1 - S))
        cal = 1.3 - 0.7 * f
        fl = np.minimum((Rout - r) / np.maximum(Rout * 0.5, 2.0), (r - rin) / 3.0)
        fl = np.clip(fl, 0, 1) ** 0.8 * cal
        fl = fl * (t < 0.9)
        h = mx(h, fl)
        # bola del principio
        h = mx(h, np.clip(1.8 - r / (3.5 + 12 * f), 0, 1) * np.clip(1 - t / 0.3, 0, 1) * 1.2)
        # pavesas
        for i in range(7):
            a = angs[i] + 0.3
            d = 10 + (16 + 5 * (i % 3)) * (1 - (1 - t) ** 2)
            px, py = np.cos(a) * d, np.sin(a) * d - 5 * t
            if np.hypot(px, py) < 28:
                h = mx(h, (np.hypot(X - px, Y - py) < 1.3) * (1.0 - 0.7 * t) * (t > 0.15))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.9))


# ------------------------------------------------------------ 21 FxArcos
def _quiebra(p, q, rng, prof=4, des=0.3):
    pts = [np.array(p, float), np.array(q, float)]
    for _ in range(prof):
        nu = [pts[0]]
        for a, b in zip(pts[:-1], pts[1:]):
            d = b - a
            L = np.hypot(*d)
            nrm = np.array([-d[1], d[0]]) / max(L, 1e-6)
            nu.append((a + b) / 2 + nrm * rng.uniform(-1, 1) * L * des)
            nu.append(b)
        pts = nu
        des *= 0.85
    return np.array(pts)


@fx("FxArcos", "tira", modo="ciclo", familia="Rayo")
def arcos():
    n = 64
    X, Y = malla(n)
    hs = []
    for k in range(16):
        rng = np.random.RandomState(300 + k * 7)
        h = np.zeros((n, n))
        base = rng.uniform(0, 2 * PI)
        for j in range(5):
            a = base + j * 2 * PI / 5 + rng.uniform(-0.4, 0.4)
            b = a + rng.uniform(1.6, 3.4)
            ra, rb = rng.uniform(18, 26), rng.uniform(18, 26)
            p = (np.cos(a) * ra, np.sin(a) * ra)
            q = (np.cos(b) * rb, np.sin(b) * rb)
            pts = _quiebra(p, q, rng, 4, 0.34)
            pts = pts * np.minimum(1.0, 27.0 / np.maximum(np.hypot(pts[:, 0], pts[:, 1]), 1e-6))[:, None]
            fuerte = j < 2
            h = mx(h, poli(X, Y, pts, 1.5 if fuerte else 0.95, 1.3 if fuerte else 0.8,
                           1.0 if fuerte else 0.7, dur=0.45))
            # ramita
            if rng.rand() < 0.8:
                i0 = rng.randint(3, len(pts) - 3)
                d = pts[i0] / max(np.hypot(*pts[i0]), 1e-6)
                fin = pts[i0] + d * rng.uniform(5, 10) + rng.uniform(-4, 4, 2)
                fin = fin * min(1.0, 28.0 / max(np.hypot(*fin), 1e-6))
                h = mx(h, poli(X, Y, _quiebra(pts[i0], fin, rng, 2, 0.3), 0.85, 0.55, 0.65, 0.4, dur=0.4))
            # nudos que queman en los extremos
            h = mx(h, 1.0 * (np.hypot(X - p[0], Y - p[1]) < 1.7))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 1.0))


# ------------------------------------------------------------ 22 FxOrbe
@fx("FxOrbe", "tira", modo="ciclo", familia="Cosmos")
def orbe():
    n = 64
    X, Y = malla(n)
    r = np.hypot(X, Y)
    R = 25.5
    z = np.sqrt(np.clip(R * R - r * r, 0, None))
    lat = np.arcsin(np.clip(Y / R, -1, 1))
    lon = np.arctan2(X, z + 1e-6)
    hs = []
    for k in range(16):
        ph = k / 16.0
        h = np.zeros((n, n))
        den = r < R
        # corrientes: dos capas que giran a distinta velocidad
        u1 = (lon / (2 * PI) + ph) * 6
        b1 = fbm(u1, (lat + 0.6 * lon) * 2.4, 2, 3, pu=6)
        u2 = (lon / (2 * PI) - 2 * ph) * 4
        b2 = fbm(u2, (lat - 0.5 * lon) * 3.0 + 5, 2, 9, pu=4)
        c1 = np.clip(1 - np.abs(b1 - 0.5) * 7.0, 0, 1)
        c2 = np.clip(1 - np.abs(b2 - 0.5) * 9.0, 0, 1)
        h = mx(h, den * (0.24 + 0.5 * c1 ** 1.5 + 0.28 * c2 ** 2))
        # orilla viva
        h = mx(h, den * 0.9 * (r > R - 1.7))
        h = mx(h, den * 0.5 * (r > R - 4.0) * (c1 > 0.2))
        # núcleo que quema y late
        lat_ = 1.2 * np.sin(2 * PI * ph * 2)
        h = mx(h, 1.0 * (r < 6.3 + lat_))
        h = mx(h, 0.72 * (r < 9.5 + lat_))
        # brillo fijo arriba a la izquierda
        h = mx(h, 0.95 * (np.hypot(X + 11, Y + 12) < 2.4))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(4.0, 0.9))


# ------------------------------------------------------------ 23 FxRemolino
@fx("FxRemolino", "tira", modo="ciclo")
def remolino():
    n = 64
    X0, Y0 = malla(n)
    hs = []
    for k in range(16):
        X, Y = gira(X0, Y0, -(2 * PI / 3) * k / 16.0)
        r, th = polar(X, Y)
        R = 28.5
        fi = 3 * th - 6.2 * np.log(r / 3.0 + 1.0)
        c = np.cos(fi)
        thr = 0.05 + 0.9 * np.clip(r / R, 0, 1) ** 1.3
        h = np.clip((c - thr) / np.maximum(1 - thr, 1e-3), 0, 1) ** 0.5 * (1.1 - 0.62 * r / R)
        h = h * (c > thr) * (r < R)
        # filo de adelante de cada brazo
        c2 = np.cos(fi + 0.55)
        h = mx(h, 1.0 * (c > thr) * (c2 < thr + 0.05) * (r < R * 0.8) * (r > 4))
        # hilos finos entre brazos
        h = mx(h, 0.42 * (np.cos(fi + PI) > 0.9) * (r > 9) * (r < 23))
        # ojo: hueco con aro que quema
        h = np.where(r < 2.6, 0.0, h)
        h = mx(h, 1.0 * (r >= 2.6) * (r < 4.6))
        # chispas que arrastran las puntas
        for i in range(3):
            for d, a, s in ((26.5, 0.55, 1.2), (24.0, 0.25, 0.9), (28.0, 0.95, 0.8)):
                a2 = a + i * 2 * PI / 3 + 6.2 * np.log(d / 3.0 + 1.0) / 3.0
                h = mx(h, 0.8 * (np.hypot(X - np.cos(a2) * d, Y - np.sin(a2) * d) < s))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.9))


# ------------------------------------------------------------ 24 FxSalpica
@fx("FxSalpica", "tira", modo="una", nota="vista de lado; el piso está abajo")
def salpica():
    n = 64
    X, Y = malla(n)
    rng = np.random.RandomState(14)
    N = 9
    alfa = np.linspace(-1.1, 1.1, N) + rng.uniform(-0.08, 0.08, N)
    Ls = (20 + 27 * np.cos(alfa) ** 1.6) * rng.uniform(0.82, 1.08, N)
    by = 25.0
    hs = []
    for k in range(16):
        t = k / 15.0
        h = np.zeros((n, n))
        e = 1 - (1 - min(t / 0.5, 1)) ** 2.2
        cae = 22 * max(0.0, t - 0.4) ** 2 / 0.36
        s0 = sal(t, 0.42, 0.95)                      # el chorro se despega del piso
        for i in range(N):
            d = Ls[i] * e
            dx, dy = np.sin(alfa[i]), -np.cos(alfa[i])
            p0 = np.array([alfa[i] * 5, by])
            p2 = p0 + np.array([dx * d * 1.12, dy * d + cae])
            p1 = p0 + np.array([dx * d * 0.45, dy * d * 0.75])
            ss = np.linspace(s0 * 0.97, 1, 8)[:, None]
            pts = (1 - ss) ** 2 * p0 + 2 * ss * (1 - ss) * p1 + ss ** 2 * p2
            w = 2.7 * (1 - 0.7 * t) * (1 - s0 * 0.5)
            h = mx(h, poli(X, Y, pts, w, 0.7, 1.0 - 0.3 * t, 0.9 - 0.3 * t, dur=0.5))
            # gota en la punta
            h = mx(h, (np.hypot(X - p2[0], Y - p2[1]) < 2.1 - 0.9 * t) * (1.0 - 0.35 * t))
        # gotas sueltas
        for i in range(10):
            a = rng.uniform(-1.2, 1.2)
            v = rng.uniform(26, 44)
            px = a * 4 + np.sin(a) * v * t * 1.1
            py = by - np.cos(a) * v * (t * 1.6 - t * t * 1.25)
            if abs(px) < 29 and py > -29 and py < by and t > 0.12:
                h = mx(h, (np.hypot(X - px, Y - py) < (1.3 if i % 3 else 0.8)) * (0.9 - 0.4 * t))
        # aro del piso, visto de lado
        e2 = 1 - (1 - t) ** 2
        rx, ry = 5 + 23 * e2, 1.4 + 2.6 * e2
        q = np.hypot(X / rx, (Y - by - 0.5) / ry)
        h = mx(h, (np.abs(q - 1) < 0.9 / rx * 1.6) * (1.0 - 0.72 * t))
        h = mx(h, (q < 1) * 0.42 * np.clip(1 - t / 0.5, 0, 1))
        if k == 15:
            h = h * 0.6
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.9))


# ------------------------------------------------------------ cintas (útiles)
def tramo_env(X, Y, m, x0, y0, x1, y1, *a, **kw):
    """Tramo que empata de arriba con abajo."""
    h = tramo(X, Y, x0, y0, x1, y1, *a, **kw)
    h = mx(h, tramo(X, Y, x0, y0 - m, x1, y1 - m, *a, **kw))
    return mx(h, tramo(X, Y, x0, y0 + m, x1, y1 + m, *a, **kw))


def dy_env(Y, y0, m):
    return ((Y - y0 + m / 2) % m) - m / 2


# ------------------------------------------------------------ 25 FxCintaRayo
@fx("FxCintaRayo", "cinta", continua=True, familia="Rayo")
def cinta_rayo():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    rng = np.random.RandomState(40)
    h = np.zeros((m, n))
    ys = np.sort(np.concatenate([[0], np.cumsum(rng.uniform(9, 20, 30))]))
    ys = ys[ys < m - 8]
    xs = 31.5 + np.where(np.arange(len(ys)) % 2 == 0, 1, -1) * rng.uniform(2, 11, len(ys))
    K = len(ys)
    for i in range(K):
        j = (i + 1) % K
        y1 = ys[j] if j else ys[0] + m
        h = mx(h, tramo_env(X, Y, m, xs[i], ys[i], xs[j], y1, 2.0, 2.0, 1.0, 1.0, dur=0.5))
        # ramita hacia la orilla, cada tantos quiebres
        if i % 3 == 0:
            lado = 1 if xs[i] > 31.5 else -1
            x, y, w, c = xs[i], ys[i], 1.1, 0.75
            for s in range(rng.randint(2, 5)):
                x2 = x + lado * rng.uniform(3, 8)
                y2 = y + rng.uniform(4, 12) * (1 if s % 2 == 0 else -0.4)
                if x2 < 5 or x2 > 58:
                    break
                h = mx(h, tramo_env(X, Y, m, x, y, x2, y2, w, w * 0.75, c, c * 0.8, dur=0.45))
                x, y, w, c = x2, y2, w * 0.75, c * 0.8
    # segundo relámpago más fino, cruzado
    ys2 = np.arange(6, m, 16.0)
    xs2 = 31.5 + np.where(np.arange(len(ys2)) % 2 == 0, -1, 1) * rng.uniform(1, 14, len(ys2))
    for i in range(len(ys2)):
        j = (i + 1) % len(ys2)
        y1 = ys2[j] if j else ys2[0] + m
        h = mx(h, tramo_env(X, Y, m, xs2[i], ys2[i], xs2[j], y1, 0.8, 0.8, 0.55, 0.55, dur=0.4))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.0, 1.0), halo2=(9.0, 0.35))


# ------------------------------------------------------------ 26 FxCintaEnergia
@fx("FxCintaEnergia", "cinta", continua=True, familia="Cosmos")
def cinta_energia():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    dx = X - 31.5
    w = 2 * PI * Y / m
    h = np.zeros((m, n))
    # núcleo que quema, de orilla ondulada
    nuc = 5.0 + 1.6 * np.sin(3 * w) + 1.0 * np.sin(7 * w + 1)
    h = mx(h, 1.0 * (np.abs(dx) < nuc))
    h = mx(h, 0.74 * (np.abs(dx) < nuc + 2.5))
    # cuerpo con vetas largas
    ve = fbm(X * 0.35, Y / m * 6, 2, 4, pv=6)
    cu = 14.0 + 2.5 * np.sin(2 * w + 2)
    h = mx(h, (np.abs(dx) < cu) * (0.3 + 0.4 * ve) * (1.15 - np.abs(dx) / cu * 0.6))
    # corrientes que se trenzan a los lados
    for A, f, fa, c in ((19, 2, 0.0, 0.85), (19, 2, PI, 0.85), (24, 3, 1.0, 0.55), (24, 3, 1.0 + PI, 0.55)):
        xc = A * np.sin(f * w + fa)
        gro = 0.9 + 0.7 * (np.cos(f * w + fa) > 0)        # más gruesa cuando pasa por delante
        h = mx(h, c * (np.abs(dx - xc) < gro) * (0.7 + 0.3 * np.cos(f * w + fa)))
    # chispas que acompañan
    rng = np.random.RandomState(3)
    for i in range(14):
        x, y, L = rng.uniform(5, 59), rng.uniform(0, m), rng.uniform(6, 16)
        d = dy_env(Y, y, m)
        h = mx(h, 0.6 * (np.abs(X - x) < 0.6) * (np.abs(d) < L / 2) * (np.abs(x - 31.5) > 17))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.5, 0.9), halo2=(9.0, 0.35))


# ------------------------------------------------------------ 27 FxCintaLlama
@fx("FxCintaLlama", "cinta", continua=True, familia="Fuego")
def cinta_llama():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    rng = np.random.RandomState(27)
    h = np.zeros((m, n))
    w = 2 * PI * Y / m
    # brasa pegada a la orilla izquierda
    br = 5.5 + 2.0 * np.sin(5 * w) + 1.5 * np.sin(11 * w + 2)
    h = mx(h, 1.0 * (X >= 3) * (X < br))
    h = mx(h, 0.7 * (X >= 3) * (X < br + 3))
    # lenguas: salen a la derecha y se doblan hacia arriba (hacia la cola)
    N = 13
    for i in range(N):
        y0 = (i + rng.uniform(-0.3, 0.3)) * m / N
        grande = i % 3 == 0
        L = rng.uniform(40, 54) if grande else rng.uniform(18, 34)
        b = rng.uniform(9, 12) if grande else rng.uniform(5, 8)
        dob = rng.uniform(26, 44) if grande else rng.uniform(10, 24)
        al = (X - 3.0) / L
        d = dy_env(Y, y0, m) + dob * np.clip(al, 0, 1) ** 1.7
        med = b * np.clip(1 - al, 0, 1) ** 0.85 * (0.55 + 0.45 * np.clip(al * 6, 0, 1))
        # panza hacia abajo, lomo recto: la lengua es una gota torcida
        den = (al >= 0) & (al < 1) & (d > -med * 0.55) & (d < med)
        dn = np.where(d > 0, d / np.maximum(med, 1e-3), -d / np.maximum(med * 0.55, 1e-3))
        cal = (1.12 - 0.85 * al) * np.clip(1.25 - 0.8 * dn, 0, 1)
        h = np.where(den, mx(h, cal), h)
    # chispas que se sueltan
    for i in range(16):
        x, y = rng.uniform(22, 58), rng.uniform(0, m)
        d = dy_env(Y, y, m)
        h = mx(h, (0.5 + 0.4 * rng.rand()) * (np.abs(X - x) < 0.9) * (np.abs(d) < rng.uniform(1, 3.5)))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.5, 0.9), halo2=(10.0, 0.35))


# ------------------------------------------------------------ 28 FxCintaSombra
@fx("FxCintaSombra", "cinta", continua=True, familia="Sombra")
def cinta_sombra():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    rng = np.random.RandomState(28)
    h = np.zeros((m, n))

    def eje(y):
        w = 2 * PI * y / m
        return 31.5 + 8.5 * np.sin(2 * w) + 3.5 * np.sin(5 * w + 1.0)
    # cuerpo: bolas de humo encadenadas sobre un eje que serpentea
    K = 26
    for i in range(K):
        y0 = (i + rng.uniform(-0.25, 0.25)) * m / K
        x0 = eje(y0) + rng.uniform(-2.5, 2.5)
        R = rng.uniform(7.5, 12.5)
        d = np.hypot(X - x0, dy_env(Y, y0, m)) / R
        h = mx(h, np.clip((1 - d) * 1.3 + 0.16, 0, 0.74) * (d < 1))
    # vena viva al centro, rota a trechos
    xe = eje(Y)
    vn = ruido(0 * X + 4, Y / m * 14, 3, pv=14)
    h = mx(h, 1.0 * (np.abs(X - xe) < 1.1) * (vn > 0.36))
    h = mx(h, 0.86 * (np.abs(X - xe) < 2.4) * (vn > 0.5))
    # jirones enroscados que se desprenden
    for i in range(9):
        y0 = (i + rng.uniform(-0.3, 0.3)) * m / 9
        lado = 1 if i % 2 == 0 else -1
        cx = eje(y0) + lado * rng.uniform(13, 17)
        cx = min(max(cx, 10), 53)
        R = rng.uniform(4.5, 7)
        dxx, dyy = X - cx, dy_env(Y, y0, m)
        rr = np.hypot(dxx, dyy)
        an = np.arctan2(dyy, dxx * lado)
        gan = (np.abs(rr - R) < 1.3) & (an > -2.6) & (an < 1.6)
        h = mx(h, 0.5 * gan)
        h = mx(h, 0.6 * (np.hypot(dxx - lado * R * 0.2, dyy - R * 0.2) < 1.6))
    return acaba_cinta(np.clip(h, 0, 1), RAMPA_HUMO, continua=True, halo=(3.5, 0.8))


# ------------------------------------------------------------ 29 FxCintaArena
@fx("FxCintaArena", "cinta", continua=True, familia="Maldicion")
def cinta_arena():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    B = bayer(n, m)
    dx = np.abs(X - 31.5) / 28.0
    # densidad: chorro con vetas largas que serpentean
    w = 2 * PI * Y / m
    ve = fbm(X * 0.22 + 1.5 * np.sin(2 * w), Y / m * 5, 2, 6, pv=5)
    ve2 = ruido(X * 0.5 + 3, Y / m * 16, 9, pv=16)
    D = np.clip(1.0 - dx ** 1.4 * 1.1, 0, 1) * (0.05 + 1.15 * ve ** 1.5) * (0.6 + 0.6 * ve2)
    D = D * (dx < 1)
    # macizo al centro, graneado en trama hacia las orillas
    h = np.where(D * 1.35 > B * 0.92 + 0.06, D * 0.75 + 0.12, 0.0)
    # vetas claras
    h = mx(h, 0.95 * (ve > 0.68) * (ve2 > 0.55) * (dx < 0.5) * (B > 0.3))
    # granos gordos que saltan (de 2 pixeles)
    rng = np.random.RandomState(29)
    for i in range(34):
        x, y = int(rng.uniform(4, 59)), rng.uniform(0, m)
        d = dy_env(Y, y, m)
        alto = 1.0 if i % 3 else 2.0
        h = mx(h, (0.45 + 0.5 * rng.rand()) * (X >= x) * (X < x + 2) * (np.abs(d) < alto))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.0, 0.7))


# ------------------------------------------------------------ 30 FxCintaAgua
@fx("FxCintaAgua", "cinta", continua=True, familia="Dragon")
def cinta_agua():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    rng = np.random.RandomState(30)
    w = 2 * PI * Y / m
    izq = 12 + 3.5 * np.sin(3 * w) + 2.0 * np.sin(7 * w + 2)
    der = 52 + 3.5 * np.sin(3 * w + 2.2) + 2.0 * np.sin(8 * w + 1)
    den = (X > izq) & (X < der)
    # cuerpo: más claro en las orillas (lámina de agua) y hueco al centro
    borde = np.minimum(X - izq, der - X)
    h = den * (0.3 + 0.3 * np.clip(1 - borde / 6.0, 0, 1))
    # corrientes: líneas largas en S
    for i in range(7):
        x0 = 17 + i * 5
        xc = x0 + 3.0 * np.sin(2 * w + i * 0.9)
        tr = ruido(0 * X + i * 3.1, Y / m * 9 + i, 5, pv=9)
        h = mx(h, den * (0.62 + 0.2 * (i % 2)) * (np.abs(X - xc) < 0.9) * (tr > 0.45))
    # espuma: bolitas blancas amontonadas en las dos orillas
    for lado in (0, 1):
        K = 44
        for i in range(K):
            y0 = (i + rng.uniform(-0.4, 0.4)) * m / K
            wy = 2 * PI * y0 / m
            xb = (12 + 3.5 * np.sin(3 * wy) + 2.0 * np.sin(7 * wy + 2)) if lado == 0 else \
                 (52 + 3.5 * np.sin(3 * wy + 2.2) + 2.0 * np.sin(8 * wy + 1))
            R = rng.uniform(1.6, 4.2)
            x0 = xb + rng.uniform(-2.5, 2.5)
            d = np.hypot(X - x0, dy_env(Y, y0, m))
            h = mx(h, 1.0 * (d < R))
            h = mx(h, 0.62 * (d < R + 1.3))
    # burbujas sueltas por fuera y gotas por dentro
    for i in range(22):
        x, y = rng.uniform(5, 59), rng.uniform(0, m)
        d = np.hypot(X - x, dy_env(Y, y, m))
        afuera = (x < 12) or (x > 52)
        h = mx(h, (0.8 if afuera else 0.95) * (d < (1.2 if afuera else 1.6)))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.0, 0.8))


# ------------------------------------------------------------ 31 FxGlifos
def _z(y):
    return [("l", -16, y + 4, -8, y - 4), ("l", -8, y - 4, 0, y + 4), ("l", 0, y + 4, 8, y - 4), ("l", 8, y - 4, 16, y + 4)]


GLIFOS = [
    [("c", 0, -9, 7, 0, 360), ("p", 0, -9, 2.2), ("l", 0, -2, 0, 11), ("l", 0, 11, -8, 19), ("l", 0, 11, 8, 19)],
    [("l", -16, 14, 0, -16), ("l", 0, -16, 16, 14), ("l", -16, 14, 16, 14), ("l", -6, 5, 6, 5), ("p", 0, -4, 2.4)],
    [("l", -14, -14, 14, -14), ("l", 14, -14, 14, 14), ("l", 14, 14, -14, 14), ("l", -14, 14, -14, -5),
     ("l", -14, -5, 5, -5), ("l", 5, -5, 5, 5), ("l", 5, 5, -5, 5)],
    _z(-2) + _z(10) + [("p", 0, -15, 3.0), ("p", -11, -15, 1.6), ("p", 11, -15, 1.6)],
    [("c", 0, -2, 15, 15, 165), ("l", 0, -17, 6, -9), ("l", 6, -9, 0, -1), ("l", 0, -1, -6, -9), ("l", -6, -9, 0, -17),
     ("l", 0, 13, 0, 19), ("l", -7, 19, 7, 19)],
    [("l", 0, -18, 0, 18), ("l", -9, -8, 0, -18), ("l", 9, -8, 0, -18), ("l", -10, 4, 10, 4), ("l", -8, 18, 8, 18)],
    [("c", 0, 13, 22, 222, 318), ("c", 0, -13, 22, 42, 138), ("p", 0, 0, 3.6), ("l", 0, 11, 0, 19), ("l", 0, 19, 7, 19),
     ("l", -11, -11, -14, -17), ("l", 11, -11, 14, -17), ("l", 0, -10, 0, -18)],
    [("l", -12, -16, 12, -16), ("l", 12, -16, -12, 16), ("l", -12, 16, 12, 16), ("l", 12, 16, -12, -16),
     ("p", -15, 0, 2.2), ("p", 15, 0, 2.2)],
    [("c", 0, 4, 16, 180, 360), ("c", 0, 4, 8.5, 180, 360), ("l", -16, 4, -16, 18), ("l", 16, 4, 16, 18), ("p", 0, 12, 2.6)],
    [("c", 0, -10, 10, 0, 180), ("l", -10, -10, -10, -19), ("l", 10, -10, 10, -19), ("l", 0, -19, 0, 8), ("c", 0, 13.5, 5, 0, 360)],
    [("l", -8, -15, 8, -8), ("l", 8, -8, -8, -1), ("l", -8, -1, 8, 6), ("l", 8, 6, -8, 13), ("l", -8, 13, 3, 19),
     ("p", -11, -18, 3.0), ("l", 13, -1, 18, -1), ("l", -18, 6, -13, 6)],
    [("l", -15, -2, 15, -2), ("l", -15, -2, -15, 15), ("l", -5, -2, -5, 11), ("l", 5, -2, 5, 11), ("l", 15, -2, 15, 15),
     ("c", 0, -12, 5, 0, 360)],
    [("l", 0, -18, 16, 0), ("l", 16, 0, 0, 18), ("l", 0, 18, -16, 0), ("l", -16, 0, 0, -18), ("l", -6, 0, 6, 0), ("l", 0, -6, 0, 6),
     ("p", -15, -15, 1.8), ("p", 15, -15, 1.8), ("p", -15, 15, 1.8), ("p", 15, 15, 1.8)],
    [("c", 0, 10, 9, 180, 360), ("l", -19, 11, 19, 11), ("l", -12, 3, -17, -3), ("l", -7, -3, -10, -11), ("l", 0, -5, 0, -14),
     ("l", 7, -3, 10, -11), ("l", 12, 3, 17, -3), ("l", -8, 17, 8, 17)],
    [("l", -18, 16, 18, 16), ("l", -18, 16, -18, 8), ("l", -18, 8, -11, 8), ("l", -11, 8, -11, 0), ("l", -11, 0, -4, 0),
     ("l", -4, 0, -4, -8), ("l", -4, -8, 4, -8), ("l", 4, -8, 4, 0), ("l", 4, 0, 11, 0), ("l", 11, 0, 11, 8), ("l", 11, 8, 18, 8),
     ("l", 18, 8, 18, 16), ("p", 0, -16, 2.8)],
    [("c", 0, 0, 9, 0, 360), ("l", -18, -18, -8, -8), ("l", 18, -18, 8, -8), ("l", -18, 18, -8, 8), ("l", 18, 18, 8, 8),
     ("p", 0, 0, 2.6), ("l", -5, -19, 5, -19), ("l", -5, 19, 5, 19)],
]


def glifo(X, Y, trazos, w=2.6, esc=1.0):
    """Símbolo tallado: trazo vivo con bisel más frío y mellas de piedra vieja."""
    d = np.full(X.shape, 1e9)
    for tz in trazos:
        if tz[0] == "l":
            dd, _ = dist_tramo(X, Y, tz[1] * esc, tz[2] * esc, tz[3] * esc, tz[4] * esc)
        elif tz[0] == "c":
            cx, cy, R, a0, a1 = [v for v in tz[1:]]
            cx, cy, R = cx * esc, cy * esc, R * esc
            rr = np.hypot(X - cx, Y - cy)
            a = np.degrees(np.arctan2(Y - cy, X - cx)) % 360
            span = (a1 - a0) if (a1 - a0) < 360 else 360
            den = ((a - a0) % 360) <= span
            dd = np.where(den, np.abs(rr - R), 1e9)
            for ae in (a0, a1):
                ex, ey = cx + R * np.cos(np.radians(ae)), cy + R * np.sin(np.radians(ae))
                dd = np.minimum(dd, np.hypot(X - ex, Y - ey))
        else:
            dd = np.hypot(X - tz[1] * esc, Y - tz[2] * esc) - tz[3] * esc + w / 2
        d = np.minimum(d, dd)
    h = np.zeros(X.shape)
    h = mx(h, 0.45 * (d < w / 2 + 1.3))
    h = mx(h, 1.0 * (d < w / 2))
    return h


@fx("FxGlifos", "tira", modo="fija", familia="Runas", nota="16 símbolos distintos, uno por cuadro")
def glifos():
    X, Y = malla(64)
    hs = []
    for i, g in enumerate(GLIFOS):
        h = glifo(X, Y, g, 2.7, 1.25)
        # mellas: la piedra vieja se comió pedacitos del trazo
        me = ruido(X * 0.45 + i * 5, Y * 0.45, 3 + i)
        h = np.where((me > 0.83) & (h > 0.9), 0.45, h)
        hs.append(h)
    return calor_tira(hs, halo=(3.5, 1.0))


# ------------------------------------------------------------ 32 FxCalavera
def _calavera(X, Y, abre, ojo=1.9):
    den = np.zeros(X.shape, bool)
    cra = (X / 17.0) ** 2 + ((Y + 7) / 16.0) ** 2 < 1
    cara = (np.abs(X) < 12.5 - 0.3 * (Y - 5)) & (Y >= 4) & (Y < 15)
    den |= cra | cara
    ax = np.abs(X)
    # cuencas inclinadas (ceño), nariz
    cu = ((ax - 7.6) / 5.4) ** 2 + ((Y + 1.5 - 0.28 * (ax - 7.6)) / 4.8) ** 2 < 1
    nar = (Y > 5) & (Y < 11) & (ax < (Y - 5) * 0.5 + 0.7)
    den &= ~cu & ~nar
    # dientes de arriba
    di = (Y >= 15) & (Y < 19) & (ax < 10.5) & (((X + 10.5) % 4.2) > 1.2)
    den |= di
    # quijada que baja
    Yj = Y - abre
    qui = (Yj > 20.5) & (Yj < 28) & (ax < 11.5 - (Yj - 20.5) * 0.5)
    hueco = (Yj < 24.5) & (ax < 8.0)
    dj = (Yj >= 20.5) & (Yj < 24.5) & (ax < 8.0) & (((X + 8.0) % 4.0) > 1.2)
    rama = (ax > 9.0) & (ax < 12.5) & (Y > 13) & (Yj <= 22)
    den |= (qui & ~hueco) | dj | rama
    h = 0.56 * den
    h = mx(h, 0.8 * (den & cra & ((X + 0.7 * Y) < -9)))       # luz arriba a la izquierda
    h = mx(h, 1.0 * contorno(den, 1))
    # brasas en las cuencas
    h = mx(h, 1.0 * (np.hypot(ax - 7.6, Y + 0.8) < ojo))
    return h


@fx("FxCalavera", "tira", modo="una", familia="Guadana")
def calavera():
    n = 64
    X, Y = malla(n)
    hs = []
    for k in range(16):
        t = k / 15.0
        esc = 0.84 * (0.55 + 0.45 * sal(t, 0.0, 0.14))
        abre = 9.5 * sal(t, 0.16, 0.42)
        sube = 2.0 - 3.0 * t
        h = _calavera(X / esc, (Y + 4.5 + sube * 0) / esc, abre, 1.9 + 1.3 * sal(t, 0.16, 0.4))
        h = h * (0.6 + 0.4 * sal(t, 0.0, 0.14))
        # se deshace de abajo hacia arriba en jirones que suben
        f = sal(t, 0.48, 1.0)
        if f > 0:
            jir = ruido(X * 0.42 + 2, (Y + 30 * f) * 0.09, 5)
            lim = (Y + 26) / 56.0                       # 0 arriba .. 1 abajo
            come = f * 1.5 * (0.35 + 0.65 * lim) + (jir - 0.5) * 0.9 * (f > 0)
            h = np.where(come > 0.62, 0.0, h * (1 - 0.45 * f))
            # volutas que se escapan hacia arriba
            vol = ruido(X * 0.3 + 7, (Y + 46 * f) * 0.07, 8)
            arriba = (Y < -8 + 6 * f) & (Y > -30) & (np.abs(X) < 17 - (-(Y + 8)) * 0.35)
            h = mx(h, 0.5 * (1 - 0.5 * f) * arriba * (vol > 0.72) * (f > 0.15))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.9))


# ------------------------------------------------------------ 33 FxEscarabajo
@fx("FxEscarabajo", "tira", modo="ciclo", familia="Maldicion")
def escarabajo():
    n = 64
    X, Y = malla(n, impar=True)
    ax = np.abs(X)
    hs = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        h = np.zeros((n, n))
        # alas de membrana: baten adelante y atrás
        beta = -0.25 + 0.6 * np.sin(ph)
        Lw = 23.0 - 2.5 * np.cos(ph)
        U, V = gira(ax - 4.0, Y + 7.0, beta)
        s = np.clip(U / Lw, 0, 1)
        hw = 6.0 * np.sin(PI * s ** 0.8) ** 0.8
        ala = (U > 0) & (U < Lw) & (V > -hw * 0.45) & (V < hw)
        h = mx(h, 0.3 * ala)
        h = mx(h, 0.62 * contorno(ala, 1))
        h = mx(h, 0.5 * ala * (np.abs(V - hw * 0.3) < 0.7))
        h = mx(h, 0.5 * ala * (np.abs(V - 0.35 * U + 2) < 0.6) * (U > 6))
        # élitros abiertos
        U2, V2 = gira(ax - 3.0, Y + 6.0, -0.5 + 0.05 * np.sin(ph))
        eli = ((U2 - 1.5) / 6.6) ** 2 + ((V2 - 12.0) / 12.5) ** 2 < 1
        eli &= V2 > 0
        # patas
        pat = np.zeros((n, n), bool)
        for seg in (((8, -11), (14, -15)), ((14, -15), (15, -21)), ((8, 2), (15, 4)), ((15, 4), (18, 9)),
                    ((6, 9), (10, 16)), ((10, 16), (10, 22))):
            pat |= linea(ax, Y, seg[0][0], seg[0][1], seg[1][0], seg[1][1], 2.2)
        h = mx(h, 0.62 * pat)
        # cuerpo
        cab = (X / 5.6) ** 2 + ((Y + 16) / 3.6) ** 2 < 1
        cuer = ((X / 10.0) ** 2 + ((Y + 9.5) / 5.8) ** 2 < 1)
        abd = ((X / 6.5) ** 2 + ((Y - 5) / 11.5) ** 2 < 1)
        cuernos = linea(ax, Y, 2, -18, 4.5, -23, 1.6)
        solido = cab | cuer | abd | eli | cuernos
        h = np.where(solido, 0.5, h)
        h = mx(h, 0.36 * (abd & ~eli & ~cuer))
        h = np.where(abd & ~eli & ~cuer & ~cab, 0.36, h)
        h = np.where(abd & ~eli & ~cuer & (((Y - 5) % 4) < 1), 0.6, h)       # anillos del abdomen
        h = np.where(eli, 0.62, h)
        h = np.where(contorno(eli, 1) | contorno(cuer | cab, 1) | cuernos, 1.0, h)
        h = np.where(eli & (np.abs(U2 - 0.5) < 0.6) & (V2 > 3) & (V2 < 21), 0.36, h)   # canal del élitro
        # disco que carga entre los cuernos
        h = mx(h, 1.0 * (np.hypot(X, Y + 26) < 2.3 + 0.5 * np.sin(ph)))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.8))


# ------------------------------------------------------------ 34 FxArena
@fx("FxArena", "tira", modo="una", familia="Maldicion")
def arena():
    n = 64
    X, Y = malla(n)
    r, th = polar(X, Y)
    B = bayer(n)
    rng = np.random.RandomState(34)
    N = 11
    angs = 2 * PI * (np.arange(N) + rng.uniform(-0.35, 0.35, N)) / N
    amp = rng.uniform(0.45, 1.0, N)
    amp[::3] = 1.0
    anc = rng.uniform(0.16, 0.32, N)
    S = np.zeros((n, n))
    for i in range(N):
        da = np.abs(((th - angs[i] + PI) % (2 * PI)) - PI)
        S = mx(S, amp[i] * np.clip(1 - da / anc[i], 0, 1))
    gr = rng.uniform(0, 1, (16, 3))
    hs = []
    for k in range(16):
        t = k / 15.0
        e = 1 - (1 - t) ** 2.3
        Rf = 9 + 21 * e
        Ro = Rf * (0.55 + 0.45 * S)
        # frente denso y cola rala hacia el centro
        D = np.clip((Ro - r) / 2.5, 0, 1) * np.clip(1 - (Ro - r) / (7 + 12 * e), 0.18, 1)
        D = D * (1.35 - 0.95 * t)
        # polvo del centro
        D = mx(D, np.clip(1.3 - r / (4 + 15 * e), 0, 1) * (0.9 - 1.0 * t))
        h = np.where(D > 0.72, D, np.where(D * 1.45 > B * 0.9 + 0.08, D * 0.85 + 0.1, 0.0))
        h = mx(h, np.clip(1.6 - r / (3 + 8 * e), 0, 1) * np.clip(1 - t / 0.25, 0, 1))
        # piedritas de 2 pixeles que salen volando
        for i in range(16):
            a = 2 * PI * (i + gr[i, 0]) / 16
            d = (9 + 21 * gr[i, 1]) * e
            px, py = np.floor(np.cos(a) * d), np.floor(np.sin(a) * d + 6 * t * t)
            if max(abs(px), abs(py)) < 28 and t > 0.1:
                h = mx(h, (X >= px) * (X < px + 2) * (Y >= py) * (Y < py + (2 if i % 2 else 1)) * (1.0 - 0.6 * t))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.7))


# ------------------------------------------------------------ 35 FxGalaxia
@fx("FxGalaxia", "grande", familia="Cosmos")
def galaxia():
    n = 128
    X, Y = malla(n)
    r, th = polar(X, Y)
    B = bayer(n)
    lr = 4.6 * np.log(r / 4.0 + 1.0)
    A = (0.5 + 0.5 * np.cos(2 * th - lr)) ** 3
    A2 = (0.5 + 0.5 * np.cos(2 * th - lr + PI)) ** 7
    env = np.exp(-r / 27.0) * sal(57 - r, 0, 12)
    nb = fbm(X * 0.12, Y * 0.12, 2, 4)
    D = env * (0.12 + 1.5 * A + 0.55 * A2) * (0.6 + 0.8 * nb)
    D = mx(D, 1.6 * np.exp(-(r / 7.5) ** 2))
    D = mx(D, 0.75 * np.exp(-(r / 13.0) ** 2))
    h = np.where(D > 0.5, D, np.where(D * 2.0 > B * 0.9 + 0.1, D * 0.8 + 0.12, 0.0))
    # carriles oscuros de polvo en el lado interno de los brazos
    carril = (np.cos(2 * th - lr - 1.15) > 0.88) & (r > 9) & (r < 40)
    h = np.where(carril, h * 0.35, h)
    # estrellas: pixeles vivos sobre los brazos y cruces chicas
    rng = np.random.RandomState(35)
    c = 0
    for i in range(400):
        x, y = rng.randint(6, n - 6, 2)
        if D[y, x] > 0.07 + 0.25 * rng.rand() and r[y, x] > 9:
            h[y, x] = max(h[y, x], 0.75 + 0.25 * rng.rand())
            if c % 9 == 0:
                for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    h[y + ddy, x + ddx] = max(h[y + ddy, x + ddx], 0.6)
            c += 1
    Xf, Yf = malla(512)
    extra = 0.3 * np.exp(-(np.hypot(Xf, Yf) / 110.0) ** 2) + 0.4 * np.exp(-(np.hypot(Xf, Yf) / 40.0) ** 2)
    return calor(np.clip(h, 0, 1), 4, halo=(4.0, 0.7), extra=extra)


# ------------------------------------------------------------ 36 FxPlaneta
@fx("FxPlaneta", "suelta", familia="Cosmos", brillo=1.6)
def planeta():
    n = 64
    X, Y = malla(n)
    R = 14.5
    r = np.hypot(X, Y)
    g = np.zeros((n, n))
    a = np.zeros((n, n))
    Xr, Yr = gira(X, Y, -0.38)
    den = r < R
    z = np.sqrt(np.clip(R * R - r * r, 0, None))
    lam = (-0.52 * X - 0.6 * Y + 0.6 * z) / R
    v = Yr / R
    banda = np.sin(v * 7.5 + 0.5 * np.sin(Xr / R * 2.5 + 1))
    tono = (0.62 + 0.2 * (banda > 0.3) - 0.16 * (banda < -0.55)) * np.clip(0.2 + 1.0 * lam, 0.1, 1.15)
    niv = np.array([0.13, 0.24, 0.4, 0.62, 1.0])
    idx = np.clip((tono * 5).astype(int), 0, 4)
    g[den] = niv[idx][den]
    a[den] = 1
    # mancha de tormenta
    tor = ((Xr - 4) / 3.4) ** 2 + ((Yr - 4.2) / 1.7) ** 2 < 1
    g[den & tor] = np.minimum(1.0, g[den & tor] * 1.5 + 0.05)
    # anillo: dos bandas con hueco; por detrás arriba, por delante abajo
    e = np.hypot(Xr, Yr / 0.3)
    an1 = (e > 19.5) & (e < 23.2)
    an2 = (e > 24.4) & (e < 28.2)
    frente = Yr > 0
    for an, tn in ((an1, 0.62), (an2, 1.0)):
        m = an & (frente | ~den)
        # sombra del planeta sobre el anillo, del lado contrario a la luz
        somb = (~frente) & (Xr > 2) & (np.abs(Xr) < R + 2)
        g[m] = np.where(somb[m], tn * 0.4, tn)
        a[m] = 1
    return acaba(g, a, 4, halo=(4.0, 0.6))


# ------------------------------------------------------------ 37 FxEstrellitas
@fx("FxEstrellitas", "suelta", familia="Cosmos")
def estrellitas():
    n = 64
    X, Y = malla(n, impar=True)
    h = np.zeros((n, n))

    def est(cx, cy, L, w, c):
        ax, ay = np.abs(X - cx), np.abs(Y - cy)

        def pun(p, q):
            t = np.clip(1 - p / L, 0, 1)
            return (q < w * t ** 2.6 + 0.55) * (p < L) * c * (0.3 + 0.7 * t)
        return mx(mx(pun(ax, ay), pun(ay, ax)), c * (np.hypot(ax, ay) < w * 0.6))
    h = mx(h, est(-8, -7, 13.5, 2.6, 1.0))
    h = mx(h, est(13, 6, 9.5, 2.0, 0.95))
    h = mx(h, est(-13, 14, 6.5, 1.5, 0.85))
    h = mx(h, est(9, -17, 5.5, 1.3, 0.8))
    h = mx(h, est(1, 19, 4.5, 1.2, 0.75))
    # crucecitas y polvo en un arco suelto
    for cx, cy, c in ((20, -8, 0.8), (-21, -3, 0.7), (3, 6, 0.75), (-2, -22, 0.65), (22, 18, 0.6), (-22, 23, 0.55)):
        h = mx(h, c * ((np.abs(X - cx) + np.abs(Y - cy)) < 1.6))
    rng = np.random.RandomState(37)
    for i in range(26):
        a = rng.uniform(0, 2 * PI)
        d = rng.uniform(5, 27)
        x, y = int(np.cos(a) * d), int(np.sin(a) * d)
        h[y + 32, x + 32] = max(h[y + 32, x + 32], rng.choice([0.3, 0.45, 0.62]))
    return calor(h, 4, halo=(3.0, 0.8), halo2=(9.0, 0.3))


# ------------------------------------------------------------ 38 FxAlma
@fx("FxAlma", "tira", modo="ciclo", familia="Guadana")
def alma():
    n = 64
    X, Y = malla(n)
    hs = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        bob = 1.5 * np.sin(ph)
        cy = -9 + bob
        h = np.zeros((n, n))
        # cabeza redonda
        rc = np.hypot(X, (Y - cy) * 1.05)
        cab = rc < 12.5
        # cola que ondea y adelgaza
        s = np.clip((Y - cy) / (34.0 - bob), 0, 1)
        xc = (2.0 + 7.5 * s) * np.sin(ph - s * 5.2) * s ** 0.6
        hwc = 12.3 * (1 - s) ** 1.15 + 0.4
        cola = (Y > cy) & (s < 1) & (np.abs(X - xc) < hwc) & (Y < 29)
        den = cab | cola
        d_in = np.where(cab, 12.5 - rc, hwc - np.abs(X - xc))
        h = np.where(den, 0.5 + 0.22 * np.clip(d_in / 6.0, 0, 1) - 0.25 * s * cola, 0)
        h = mx(h, 1.0 * contorno(den, 1) * (s < 0.75))
        h = mx(h, 0.8 * (den & (np.hypot(X + 4.5, Y - cy + 5.5) < 3.0)))       # luz en la frente
        # carita: ojos huecos caídos y boca chica
        ojo = ((np.abs(X) - 4.6) / 2.3) ** 2 + ((Y - cy + 0.5 - 0.25 * (np.abs(X) - 4.6)) / 3.2) ** 2 < 1
        boca = (X / 1.9) ** 2 + ((Y - cy - 6.2) / (2.2 + 0.5 * np.sin(ph))) ** 2 < 1
        h = np.where(ojo | boca, 0.0, h)
        # gotitas que se le sueltan a la cola
        for j, (ox, oy) in enumerate(((-9, 20), (8, 25), (-3, 28))):
            f = ((k + j * 5) % 16) / 16.0
            h = mx(h, (0.75 - 0.5 * f) * (np.hypot(X - ox - 3 * np.sin(ph + j), Y - (oy - 12 * f)) < 1.5 - 0.7 * f))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.5, 0.9))


# ------------------------------------------------------------ 39 FxPluma
@fx("FxPluma", "tira", modo="ciclo", familia="Alba")
def pluma():
    n = 64
    X, Y = malla(n)
    hs = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        ang = PI / 2 + 0.55 * np.sin(ph)                 # se mece
        U, V = gira(X - 4.0 * np.sin(ph), Y, ang)        # U a lo largo del cañón (punta arriba)
        U = -U
        c = np.cos(ph + 0.5)                             # gira sobre su cañón
        ca = max(abs(c), 0.1)
        Vp = V / ca
        s = np.clip((U + 15) / 41.0, 0, 1)
        hw = 9.0 * np.sin(PI * s ** 0.85) ** 0.7
        vena = (U > -15) & (U < 26) & (np.abs(Vp) < hw)
        # cortes entre barbas
        vena &= ~((np.abs(U - 6 + 0.6 * Vp) < 0.8) & (Vp > 2.5))
        vena &= ~((np.abs(U + 3 - 0.6 * Vp) < 0.8) & (Vp < -3.0))
        vena &= ~((np.abs(U - 15 + 0.6 * Vp) < 0.7) & (Vp < -2.0))
        cara = c > 0
        barb = ((U + np.abs(Vp) * 0.9) % 4.0) < 1.0
        lado = Vp > 0
        if cara:
            h = vena * np.where(barb, 0.45, np.where(lado, 0.78, 0.62))
        else:
            h = vena * np.where(barb, 0.3, np.where(lado, 0.5, 0.4))
        h = mx(h, 0.9 * contorno(vena, 1) * cara)
        # cañón
        h = mx(h, 1.0 * (np.abs(V) < 0.85) * (U > -26) * (U < 22))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.8))


# ------------------------------------------------------------ 40 FxPetalo
@fx("FxPetalo", "tira", modo="ciclo", familia="Alba")
def petalo():
    n = 64
    X, Y = malla(n)
    hs = []
    for k in range(16):
        ph = 2 * PI * k / 16.0
        U, V = gira(X, Y, ph)                    # da una vuelta completa
        c = np.cos(ph + 0.9)                     # y se voltea
        ca = max(abs(c), 0.12)
        Vp = V / ca
        s = np.clip((U + 22) / 45.0, 0, 1)
        hw = 15.5 * np.sin(PI * s ** 0.62) ** 0.75
        pet = (U > -22) & (U < 23) & (np.abs(Vp) < hw)
        pet &= ~((U > 17.5) & (np.abs(Vp) < (U - 17.5) * 0.9))      # muesca de la punta
        if c > 0:
            h = pet * (0.95 - 0.5 * s)
            h = np.where(pet & (np.abs(Vp) < 0.9 / ca * 0.8) & (U < 12), 0.4, h)       # pliegue
            h = mx(h, 1.0 * contorno(pet, 1))
        else:
            h = pet * (0.55 - 0.25 * s)
            h = mx(h, 0.7 * contorno(pet, 1))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.8))


# ------------------------------------------------------------ 41 FxRoca
@fx("FxRoca", "tira", modo="ciclo", familia="Martillo", brillo=1.3,
    nota="con volumen propio: luz de arriba a la izquierda")
def roca():
    f = (1 + 5 ** 0.5) / 2
    V = []
    for a, b in ((-1, f), (1, f), (-1, -f), (1, -f)):
        V += [(a, b, 0), (0, a, b), (b, 0, a)]
    V = np.array([(-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f),
                  (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1)], float)
    C = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
         (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    rng = np.random.RandomState(41)
    V = V / np.linalg.norm(V[0])
    V = V * rng.uniform(0.74, 1.12, (12, 1)) * np.array([1.1, 0.86, 0.95]) * 24.5
    cs = []
    for k in range(16):
        W = rot_y(V, 2 * PI * k / 16.0)
        W = rot_x(W, 0.45)
        W = rot_z(W, 0.2)
        g, a = pinta3d(64, W, C, luz=(-0.55, -0.62, 0.56),
                       tonos=(0.12, 0.2, 0.32, 0.5, 0.74, 1.0), amb=0.1)
        cs.append(acaba(g, a, 2, halo=None, margen=3, fundido=3))
    return tira(cs)
