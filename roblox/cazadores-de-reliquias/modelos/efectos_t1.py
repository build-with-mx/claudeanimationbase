# Tanda 1: comunes de luz, hielo y espada.
import numpy as np
from efectos_base import (fx, malla, polar, pliega, gira, ruido, fbm, azar_px, sal,
                          dist_tramo, tramo, linea, contorno, erosiona, difumina,
                          pinta3d, rot_x, rot_y, rot_z, escalona, acaba, calor,
                          calor_tira, tira, RAMPA, RAMPA_HUMO, RAMPA_SELLO)

PI = np.pi
mx = np.maximum


# ------------------------------------------------------------ 1 FxBrillo
@fx("FxBrillo", "suelta")
def brillo():
    X, Y = malla(64, impar=True)
    ax, ay = np.abs(X), np.abs(Y)

    def punta(a, b, L, w, c):
        t = np.clip(1 - a / L, 0, 1)
        med = w * t ** 3.2 + 0.55          # medio ancho: cóncavo, acaba en 1 pixel
        return (b < med) * (a < L) * (c * (0.22 + 0.78 * t ** 1.5)) * \
            np.clip(1.15 - 0.5 * b / med, 0, 1)
    h = mx(punta(ax, ay, 28.5, 4.2, 1.0), punta(ay, ax, 28.5, 4.2, 1.0))
    # puntas cortas en diagonal
    U, V = gira(X, Y, PI / 4)
    au, av = np.abs(U), np.abs(V)
    h = mx(h, mx(punta(au, av, 9.5, 2.2, 0.7), punta(av, au, 9.5, 2.2, 0.7)))
    r = np.hypot(X, Y)
    h = mx(h, 1.0 * (r < 2.3))
    # resplandor redondo y cruz tenue a tamaño final
    Xf, Yf = malla(256)
    Xf -= 2
    Yf -= 2
    rf = np.hypot(Xf, Yf)
    extra = 0.55 * np.exp(-(rf / 30.0) ** 2) + 0.2 * np.exp(-(rf / 70.0) ** 2)
    return calor(h, 4, halo=(3.0, 0.8), extra=extra, gris_halo=0.32)


# ------------------------------------------------------------ 2 FxHalo
@fx("FxHalo", "suelta")
def halo():
    X, Y = malla(256)
    r = np.hypot(X, Y) / 118.0
    a = np.clip(1 - r, 0, 1) ** 2.2
    a = a * (0.75 + 0.25 * np.clip(1 - r, 0, 1))
    g = 0.2 + 0.8 * np.clip(1 - r * 2.2, 0, 1) ** 1.5
    g = np.maximum(g, 0.2 + 0.25 * np.clip(1 - r, 0, 1))
    return g, a


# ------------------------------------------------------------ 3 FxAro
@fx("FxAro", "grande")
def aro():
    n = 128
    X, Y = malla(n)
    r, th = polar(X, Y)
    u = (th + PI) / (2 * PI)
    R = 55.0 + 0.8 * np.sin(3 * th + 1.0) + 0.5 * np.sin(7 * th + 4.0)
    ng = ruido(u * 14, 0 * u, 3, pu=14)
    nf = ruido(u * 40, 0 * u, 5, pu=40)
    gro = 0.55 + 2.6 * ng ** 2 + 0.6 * nf          # medio grosor desigual
    viva = (ng + 0.5 * nf) > 0.42                   # roturas
    d = np.abs(r - R)
    h = np.where(viva, np.clip(1.25 - 0.55 * d / gro, 0, 1) * (d < gro), 0.0)
    # donde se rompe queda un hilo tenue
    h = mx(h, 0.42 * (d < 0.6) * ~viva * (nf > 0.35))
    # velo de adentro: lenguas que apuntan al centro
    ve = fbm(u * 26, r * 0.045, 3, 11, pu=26)
    largo = 9 + 30 * ve ** 1.6                      # cuánto entra cada lengua
    prof = np.clip((R - r) / largo, 0, 1)
    velo = 0.62 * (1 - prof) ** 1.3 * (0.55 + 0.6 * ve) * (r < R) * (prof < 1)
    h = mx(h, velo)
    # segundo hilo interior, roto
    R2 = R * 0.82
    n2 = ruido(u * 9 + 3, 0 * u, 8, pu=9)
    h = mx(h, 0.5 * (np.abs(r - R2) < 0.7) * (n2 > 0.55))
    # chispas pegadas por fuera
    az = azar_px(n, n, 4)
    h = mx(h, 0.75 * (az > 0.985) * (r > R + 1.5) * (r < R + 5.5))
    return calor(h, 4, halo=(5.0, 0.9), halo2=(14.0, 0.5))


# ------------------------------------------------------------ 4 FxOndas
@fx("FxOndas", "grande")
def ondas():
    n = 128
    X, Y = malla(n)
    r, th = polar(X, Y)
    u = (th + PI) / (2 * PI)
    h = np.zeros((n, n))
    radios = [11, 21, 32, 43.5, 54]
    for i, R0 in enumerate(radios):
        lob = 3 + i
        amp = 0.085 - 0.012 * i
        R = R0 * (1 + amp * np.sin(lob * th + 1.7 * i) + 0.03 * np.sin((2 * lob + 1) * th + 0.6 * i * i))
        ng = ruido(u * (5 + 2 * i) + 2.3 * i, 0 * u, 20 + i, pu=5 + 2 * i)
        gro = np.clip(3.4 * ng - 0.75, 0, None) * (0.8 + 0.12 * i)   # se corta en arcos
        d = np.abs(r - R)
        c = (0.6 + 0.1 * i)
        hi = np.clip(1.2 - 0.6 * d / np.maximum(gro, 1e-3), 0, 1) * (d < gro) * c
        # filo vivo por el lado de afuera de cada arco
        hi = mx(hi, 1.0 * (np.abs(r - R - gro * 0.55) < 0.55) * (gro > 1.5))
        h = mx(h, hi)
    return calor(h, 4, halo=(5.0, 0.9), halo2=(14.0, 0.4))


# ------------------------------------------------------------ 5 FxGrietas
def _grieta(h, X, Y, rng, x, y, ang, w, c, largo, prof=0):
    rec = 0.0
    lado = 1 if rng.rand() < 0.5 else -1
    while rec < largo:
        paso = rng.uniform(4.0, 9.0) * (0.75 if prof else 1.0)
        a2 = ang + lado * rng.uniform(0.25, 0.75)
        lado = -lado
        x2, y2 = x + np.cos(a2) * paso, y + np.sin(a2) * paso
        if np.hypot(x2, y2) > 57:
            break
        w2 = max(w - 2.6 * paso / 70.0, 0.3)
        c2 = max(0.5, c - 0.045)
        np.maximum(h, tramo(X, Y, x, y, x2, y2, w, w2, c, c2, dur=0.3), out=h)
        if prof < 2 and rng.rand() < (0.5 if prof == 0 else 0.3) and rec > 4:
            _grieta(h, X, Y, rng, x2, y2, a2 + rng.choice([-1, 1]) * rng.uniform(0.6, 1.1),
                    w2 * 0.7, c2 * 0.92, (largo - rec) * rng.uniform(0.35, 0.7), prof + 1)
        x, y, w, c = x2, y2, w2, c2
        rec += paso


@fx("FxGrietas", "grande", familia="Martillo")
def grietas():
    n = 128
    X, Y = malla(n)
    rng = np.random.RandomState(31)
    h = np.zeros((n, n))
    N = 7
    for i in range(N):
        ang = 2 * PI * (i + rng.uniform(-0.3, 0.3)) / N + 0.4
        largo = rng.uniform(56, 70) if i % 2 == 0 else rng.uniform(38, 52)
        _grieta(h, X, Y, rng, np.cos(ang) * 2, np.sin(ang) * 2, ang,
                rng.uniform(2.0, 2.9), 1.0, largo)
    # pedazo roto al centro, en pico
    r, th = polar(X, Y)
    u = (th + PI) / (2 * PI)
    h = mx(h, 1.0 * (r < 3.0 + 3.5 * ruido(u * 7, 0 * u, 2, pu=7)))
    return calor(h, 4, halo=(4.0, 1.0), halo2=(16.0, 0.45))


# ------------------------------------------------------------ 6 FxRayos
@fx("FxRayos", "grande")
def rayos():
    n = 128
    X, Y = malla(n)
    rng = np.random.RandomState(12)
    h = np.zeros((n, n))
    N = 34
    for i in range(N):
        ang = 2 * PI * (i + rng.uniform(-0.45, 0.45)) / N
        cls = rng.rand()
        if cls < 0.22:
            L, w = rng.uniform(46, 58), rng.uniform(1.6, 2.6)
        elif cls < 0.6:
            L, w = rng.uniform(28, 44), rng.uniform(0.9, 1.6)
        else:
            L, w = rng.uniform(14, 30), rng.uniform(0.55, 0.9)
        r0 = rng.uniform(2, 8)
        U, V = gira(X, Y, ang)
        t = (U - r0) / (L - r0)
        den = (t >= 0) & (t <= 1)
        tt = np.clip(t, 0, 1)
        med = w * np.minimum(tt / 0.18 + 0.25, 1) * (1 - tt) ** 0.85 + 0.42 * (1 - tt ** 6)
        c = 1.0 - 0.55 * tt ** 1.3
        hi = den * (np.abs(V) < med) * c * np.clip(1.2 - 0.6 * np.abs(V) / np.maximum(med, 1e-3), 0, 1)
        # algunos se cortan: queda un trazo suelto en la punta
        if rng.rand() < 0.3:
            a0 = rng.uniform(0.45, 0.6)
            hi = hi * ~((tt > a0) & (tt < a0 + 0.12))
        h = mx(h, hi)
    r = np.hypot(X, Y)
    h = mx(h, np.clip(1.5 - r / 6.0, 0, 1))
    Xf, Yf = malla(512)
    extra = 0.5 * np.exp(-(np.hypot(Xf, Yf) / 60.0) ** 2)
    return calor(h, 4, halo=(4.0, 0.9), halo2=(14.0, 0.4), extra=extra)


# ------------------------------------------------------------ 7 FxHumo
@fx("FxHumo", "tira", modo="una", familia="Sombra")
def humo():
    n = 64
    X, Y = malla(n)
    rng = np.random.RandomState(5)
    N = 9
    dirs = 2 * PI * (np.arange(N) + rng.uniform(-0.25, 0.25, N)) / N
    gr = np.array([1, 0, 1, 0, 0, 1, 0, 1, 0])          # bolas grandes y chicas
    rad = np.where(gr, rng.uniform(11.0, 12.8, N), rng.uniform(6.5, 8.5, N))
    lej = np.where(gr, rng.uniform(15, 17, N), rng.uniform(19, 21.5, N))
    sg = rng.choice([-1, 1], N)
    ret = rng.uniform(0.0, 0.18, N)                     # unas se deshacen antes
    r = np.hypot(X, Y)
    hs = []
    for k in range(16):
        t = k / 15.0
        e = 1 - (1 - t) ** 2.6                 # se abre rápido y frena
        h = np.zeros((n, n))
        cal = 0.98 - 0.42 * t
        for i in range(N):
            a = dirs[i] + sg[i] * 0.55 * e
            d = lej[i] * e
            cx, cy = np.cos(a) * d, np.sin(a) * d - 2.5 * t
            rho = rad[i] * (0.55 + 0.5 * e) * (1 - 0.25 * sal(t, 0.7, 1.0))
            rl = np.hypot(X - cx, Y - cy) / rho
            hi = np.clip((1 - rl) * 1.5 + 0.2, 0, 1) * (rl < 1) * cal
            # mordida redonda que crece y da la vuelta: queda un jirón enroscado
            f = sal(t, 0.33 + ret[i], 1.12 + ret[i])
            ac = a + PI + sg[i] * (0.4 + 3.3 * f)       # la mordida empieza del lado del centro
            off = rho * (1.0 - 0.72 * f)
            rc = np.hypot(X - cx - np.cos(ac) * off, Y - cy - np.sin(ac) * off) / (rho * (0.25 + 0.82 * f))
            hi = hi * np.clip((rc - 1) * 2.5 + 0.2, 0, 1) * (f > 0.01) + hi * (f <= 0.01)
            # bolita suelta que se le escapa
            if gr[i]:
                bx = cx + np.cos(a + sg[i] * 1.2) * rho * (1.0 + 0.5 * t)
                by = cy + np.sin(a + sg[i] * 1.2) * rho * (1.0 + 0.5 * t)
                hi = mx(hi, (np.hypot(X - bx, Y - by) < 2.6 * (1 - 0.6 * t)) * cal * 0.7 * (t > 0.3))
            h = mx(h, hi)
        # masa del centro: llena al principio, luego se vacía
        cen = np.clip((1 - r / (5 + 15 * e)) * 2.0, 0, 1) * cal * (1 - sal(t, 0.25, 0.5))
        h = mx(h, cen)
        # núcleo que quema
        h = mx(h, np.clip(1.7 - r / (3.5 + 12 * e), 0, 1) * np.clip(1 - t / 0.36, 0, 1) * 1.2)
        h = h * (1 - 0.3 * sal(t, 0.85, 1.0))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, RAMPA_HUMO, halo=(3.0, 0.7))


# ------------------------------------------------------------ 8 FxEstallido
@fx("FxEstallido", "tira", modo="una", familia="Espada")
def estallido():
    n = 64
    X, Y = malla(n)
    r, th = polar(X, Y)
    u = (th + PI) / (2 * PI)
    rng = np.random.RandomState(9)
    N = 15
    angs = 2 * PI * (np.arange(N) + rng.uniform(-0.38, 0.38, N)) / N
    amp = rng.uniform(0.35, 1.0, N)
    amp[::4] = 1.0
    anc = rng.uniform(0.09, 0.2, N)
    S = np.zeros((n, n))
    for i in range(N):
        da = np.abs(((th - angs[i] + PI) % (2 * PI)) - PI)
        S = mx(S, amp[i] * np.clip(1 - da / anc[i], 0, 1) ** 0.8)
    rasga = ruido(u * 48, 0 * u, 3, pu=48)
    ax, ay = np.abs(X), np.abs(Y)
    hs = []
    for k in range(16):
        t = k / 15.0
        h = np.zeros((n, n))
        # fogonazo en estrella
        if t < 0.3:
            f = t / 0.3
            L = 12 + 17 * np.sin(f * PI) ** 0.6 * (1 if f < 0.5 else 1 - (f - 0.5) * 1.2) + 4 * f
            w = 5.5 * (1 - f) + 1.0

            def pun(a, b):
                tt = np.clip(1 - a / L, 0, 1)
                return (b < w * tt ** 2.2 + 0.5) * (a < L) * (0.45 + 0.6 * tt)
            h = mx(h, mx(pun(ax, ay), pun(ay, ax)) * (1.1 - 0.5 * f))
            h = mx(h, np.clip(1.7 - r / (3 + 9 * f), 0, 1) * (1.15 - f * 0.7))
        # corona de púas
        if t > 0.1:
            f = (t - 0.1) / 0.9
            Rm = 11 + 22.0 * (1 - (1 - f) ** 2.4)
            Rout = Rm * (0.42 + 0.58 * S) - 2.2 * rasga * (1 - S)
            rin = Rm * (1.0 * sal(f, 0.15, 1.0)) * (0.72 + 0.28 * (1 - S))
            cal = 1.15 - 0.55 * f
            hi = np.minimum((Rout - r) / 3.2, (r - rin) / 2.2)
            # los pedazos finales se rompen y se apagan
            come = sal(f, 0.62, 1.0) * (0.15 + 0.8 * ruido(X * 0.35 + 9, Y * 0.35, 6))
            hi = np.clip(hi, 0, 1) ** 0.7 * cal - come
            h = mx(h, hi)
        if k == 15:
            h = h - 0.12
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.9))


# ------------------------------------------------------------ 9 FxCorte
@fx("FxCorte", "tira", modo="una", familia="Espada",
    nota="tajo en diagonal de abajo-izquierda a arriba-derecha")
def corte():
    n = 64
    X, Y = malla(n, impar=True)
    U, V = gira(X, Y, -PI / 4)        # U corre de abajo-izquierda a arriba-derecha
    # astillas largas en el sentido del tajo (para romperlo con intención)
    ast = ruido(U * 0.11 + 3, V * 0.8, 3)
    ast2 = ruido(U * 0.3 + 1, V * 1.3 + 5, 7)
    hs = []
    #        avance, medio ancho, hueco, calor, rotura
    guion = [(0.35, 0.55, 0, 1.0, 0), (0.75, 0.6, 0, 1.0, 0), (1.0, 0.8, 0, 1.0, 0),
             (1.0, 3.4, 0, 1.0, 0), (1.0, 6.8, 0, 1.0, 0), (1.0, 8.6, 1.5, 1.0, 0),
             (1.0, 9.4, 4.5, 1.0, 0.0), (1.0, 10.0, 6.6, 0.95, 0.1), (1.0, 10.5, 8.0, 0.9, 0.22),
             (1.0, 10.9, 8.9, 0.85, 0.34), (1.0, 11.3, 9.6, 0.8, 0.46), (1.0, 11.6, 10.1, 0.74, 0.57),
             (1.0, 11.9, 10.6, 0.68, 0.67), (1.0, 12.2, 11.0, 0.6, 0.76), (1.0, 12.5, 11.4, 0.52, 0.84),
             (1.0, 12.8, 11.8, 0.42, 0.91)]
    L = 40.0
    for k, (av, w, hue, c, rot) in enumerate(guion):
        u1 = -L + 2 * L * av
        tt = np.clip(1 - (U / L) ** 2, 0, 1)
        va = np.abs(V)
        med = w * tt ** 1.5 + 0.5
        h = (va < med) * (U < u1) * (np.abs(U) < L) * np.clip(1.3 - 0.8 * va / med, 0, 1) * c
        if hue > 0:
            # se vacía por dentro: quedan dos labios finos que se abren
            mh = hue * tt ** 1.5
            labio = (va < med) * (va >= mh) * (np.abs(U) < L)
            h = labio * c * np.clip(0.55 + 0.6 * (va - mh) / np.maximum(med - mh, 0.5), 0, 1)
            # brasa tenue que queda adentro
            h = mx(h, (va < mh) * 0.3 * (1 - k / 15.0) * (ast > 0.35 + 0.5 * rot) * (rot < 0.5))
        if av < 1:
            h = mx(h, 1.0 * (np.hypot(U - u1, V) < 1.6))
        # chispa cruzada en el reventón
        if 3 <= k <= 7:
            f = (k - 3) / 4.0
            Lc = 22 - 8 * f
            tc = np.clip(1 - np.abs(V) / Lc, 0, 1)
            h = mx(h, (np.abs(U) < 1.9 * tc ** 2 * (1 - 0.6 * f) + 0.5) * (np.abs(V) < Lc) * (0.5 + 0.5 * tc) * (1 - 0.4 * f))
        # los labios se rompen en astillas largas
        if rot > 0:
            h = h * (ast > rot * 0.82) * (ast2 > rot * 0.45)
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.0, 0.9))


# ------------------------------------------------------------ 10 FxCopo
def _copo(n=64, esc=1.0):
    X, Y = malla(n, impar=True)
    u, v = pliega(X, Y, 6, giro=PI / 2)
    h = np.zeros((n, n))
    c60, s60 = np.cos(PI / 3), np.sin(PI / 3)
    R = 27.5 * esc
    # tallo: más grueso cerca del centro
    h = mx(h, (v < 0.6 + 0.9 * (u < 9 * esc)) * (u < R) * (1.0 - 0.3 * u / R))
    # barbas en pares
    for u0, l, c in ((8.5, 5.5, 0.8), (14.5, 8.5, 0.72), (20.5, 5.0, 0.62)):
        u0 *= esc
        l *= esc
        h = mx(h, c * linea(u, v, u0, 0, u0 + l * c60, l * s60, 1.25))
    # punta en rombo
    h = mx(h, 0.85 * ((np.abs(u - 25.5 * esc) + v * 1.6) < 2.4))
    # hexágono del centro (borde) y núcleo
    hexd = u * np.cos(PI / 6) + v * np.sin(PI / 6)
    h = mx(h, 0.9 * (np.abs(hexd - 5.2 * esc) < 0.62))
    h = mx(h, 0.4 * (hexd < 5.2 * esc))
    h = mx(h, 1.0 * (np.hypot(X, Y) < 1.6))
    return h


@fx("FxCopo", "suelta")
def copo():
    Xf, Yf = malla(256)
    extra = 0.3 * np.exp(-(np.hypot(Xf - 2, Yf - 2) / 46.0) ** 2)
    return calor(_copo(), 4, halo=(3.5, 0.8), extra=extra)


# ------------------------------------------------------------ 11 FxCristal
def _astilla():
    a, b = 14.0, 9.0
    V = [(0, -27, 0),
         (a, -5, 0), (0, -5, b), (-a, -5, 0), (0, -5, -b),
         (a * 0.62, 11, 0), (0, 11, b * 0.62), (-a * 0.62, 11, 0), (0, 11, -b * 0.62),
         (0, 25, 0)]
    C = []
    for i in range(4):
        j = (i + 1) % 4
        C.append((0, 1 + i, 1 + j))
        C.append((1 + i, 1 + j, 5 + j, 5 + i))
        C.append((9, 5 + i, 5 + j))
    return np.array(V, float), C


@fx("FxCristal", "tira", modo="ciclo", brillo=1.6)
def cristal():
    V0, C = _astilla()
    cs = []
    for k in range(16):
        V = rot_y(V0, PI * k / 16.0)
        V = rot_x(V, 0.32)
        V = rot_z(V, 0.38)
        g, a = pinta3d(64, V, C, luz=(-0.55, -0.6, 0.6),
                       tonos=(0.16, 0.27, 0.42, 0.65, 1.0), amb=0.12)
        # arista viva: borde de la silueta del lado de la luz
        sil = a > 0
        p = np.pad(sil, 1)
        borde_luz = sil & (~p[1:-1, :-2] | ~p[:-2, 1:-1])
        g = np.where(borde_luz, np.maximum(g, 0.65), g)
        cs.append(acaba(g, a, 2, halo=(3.0, 0.7), margen=3, fundido=5))
    return tira(cs)


# ------------------------------------------------------------ 12 FxViento
@fx("FxViento", "suelta", nota="media luna con la panza hacia la derecha")
def viento():
    n = 64
    X, Y = malla(n)
    rA = np.hypot(X + 22, Y)
    rB = np.hypot(X + 33, Y)
    RA, RB = 33.5, 34.5
    thA = np.arctan2(Y, X + 22)
    den = (rA < RA) & (rB > RB)
    puntas = np.clip(1 - (np.abs(thA) / 1.0) ** 2.2, 0, 1)
    # vetas a lo largo del arco: el lado de adentro se deshilacha
    ve = ruido(thA * 3.0 + 5, rA * 0.55, 4)
    fuera = np.clip(1 - (RA - rA) / 4.5, 0, 1)
    h = den * (0.38 + 0.72 * fuera ** 1.2) * (0.45 + 0.55 * puntas)
    h = h - den * (1 - fuera) * (ve > 0.56) * 0.5
    # filo de afuera, vivo
    h = mx(h, den * (RA - rA < 1.3) * (0.55 + 0.45 * puntas))
    # líneas finas que acompañan
    for R, a0, a1, c in ((36.8, -0.52, 0.2, 0.7), (26.5, 0.1, 0.62, 0.62), (23.0, -0.5, -0.12, 0.5)):
        t = (thA - a0) / (a1 - a0)
        d = np.abs(rA - R)
        h = mx(h, (d < 0.6) * (t > 0) * (t < 1) * c * np.sin(np.clip(t, 0, 1) * PI) ** 0.6)
    return calor(h, 4, halo=(4.0, 0.9), halo2=(10, 0.3))


# ------------------------------------------------------------ 13 FxRaya
@fx("FxRaya", "suelta")
def raya():
    n = 64
    X, Y = malla(n, impar=True)
    L = 28.5
    t = np.clip(1 - (X / L) ** 2, 0, 1)
    med = 2.6 * t ** 2.0 + 0.55
    ay = np.abs(Y)
    h = (ay < med) * (np.abs(X) < L) * (0.3 + 0.7 * t ** 1.2) * np.clip(1.3 - 0.7 * ay / med, 0, 1)
    Xf, Yf = malla(256)
    extra = 0.45 * np.exp(-((Xf - 2) / 60.0) ** 2 - ((Yf - 2) / 9.0) ** 2)
    return calor(h, 4, halo=(3.0, 0.8), extra=extra)


# ------------------------------------------------------------ sellos (útiles)
def aro_m(r, R, w):
    return np.abs(r - R) < w / 2


def banda_glifos(r, th, R0, R1, celdas, sem, giro=0.0):
    """Marcas inventadas entre dos radios: barras, puntos, cuñas y ganchos."""
    rng = np.random.RandomState(sem)
    s = 2 * PI / celdas
    a = (th - giro) % (2 * PI)
    i = np.floor(a / s).astype(int) % celdas
    da = (a - (i + 0.5) * s) * (R0 + R1) / 2      # pixeles a lo ancho de la celda
    dr = r - (R0 + R1) / 2                        # pixeles a lo alto
    alto = (R1 - R0) / 2 - 1.5
    tipo = rng.randint(0, 6, celdas)[i]
    m = np.zeros(r.shape, bool)
    ad, adr = np.abs(da), np.abs(dr)
    m |= (tipo == 0) & (ad < 0.9) & (adr < alto)                              # barra
    m |= (tipo == 1) & (np.abs(ad - 2.2) < 0.9) & (adr < alto)                # dos barras
    m |= (tipo == 2) & (np.hypot(da, adr - alto * 0.55) < 1.5)                # dos puntos
    m |= (tipo == 3) & (np.abs(ad - (alto - dr) * 0.5) < 0.9) & (adr < alto)  # cuña
    m |= (tipo == 4) & (((ad < 0.9) & (adr < alto)) | ((np.abs(dr - alto + 0.8) < 0.9) & (da > 0) & (da < 3.5)))  # gancho
    m |= (tipo == 5) & (np.abs(np.maximum(ad, adr) - min(alto, 2.6)) < 0.8)   # cuadro
    return m


def acaba_sello(h):
    return calor(h, 2, RAMPA_SELLO, halo=(3.5, 1.0), halo2=(12.0, 0.4), gris_halo=0.3)


def hoja_m(u, v, u0, u1, u2, hw):
    """Hoja (de espada o aguja) en el eje del gajo: ancho hw de u0 a u1 y
    punta en u2."""
    anc = np.where(u < u1, hw, hw * np.clip((u2 - u) / (u2 - u1), 0, 1))
    return (u > u0) & (u < u2) & (v < anc)


def rombo_m(u, v, u0, um, u1, hw):
    anc = np.where(u < um, hw * (u - u0) / (um - u0), hw * (u1 - u) / (u1 - um))
    return (u > u0) & (u < u1) & (v < anc)


# ------------------------------------------------------------ 14 FxSelloHielo
@fx("FxSelloHielo", "grande")
def sello_hielo():
    n = 256
    X, Y = malla(n)
    r, th = polar(X, Y)
    h = np.zeros((n, n))
    u, v = pliega(X, Y, 6, giro=PI / 2)            # agujas largas
    u2, v2 = pliega(X, Y, 6, giro=PI / 2 + PI / 6)  # agujas cortas
    u12, v12 = pliega(X, Y, 12, giro=PI / 2)
    c60, s60 = np.cos(PI / 3), np.sin(PI / 3)
    # aros de afuera con banda de marcas
    h = mx(h, 1.0 * aro_m(r, 117, 2.6))
    h = mx(h, 0.62 * aro_m(r, 104, 1.6))
    h = mx(h, 0.62 * (banda_glifos(r, th, 104, 117, 36, 11) & (v12 > 5.5)))
    # rombitos sobre la banda en los 12 ejes
    h = mx(h, 1.0 * ((np.abs(u12 - 110.5) + v12 * 1.25) < 5.0))
    # agujas largas: rombo fino con nervio
    ag = rombo_m(u, v, 16, 44, 101, 6.5)
    h = mx(h, 0.3 * ag)
    h = mx(h, 1.0 * contorno(ag, 2))
    h = mx(h, 0.62 * ((v < 0.9) & (u > 26) & (u < 92)))
    # barbas de copo en las agujas largas
    for u0, l in ((58, 17), (72, 13), (85, 8)):
        h = mx(h, 1.0 * linea(u, v, u0, 0, u0 + l * c60, l * s60, 2.0))
    # agujas cortas entre medio
    ag2 = rombo_m(u2, v2, 22, 40, 76, 4.2)
    h = mx(h, 0.62 * contorno(ag2, 2))
    h = mx(h, 1.0 * ((np.abs(u2 - 84) + v2 * 1.3) < 3.6))
    # hexágono y aro de adentro
    hexd = u2 * np.cos(PI / 6) + v2 * np.sin(PI / 6)
    h = mx(h, 0.62 * ((np.abs(hexd - 50) < 0.9) & ~ag))
    # arcos entre agujas (festón que mira hacia adentro)
    rc = np.hypot(u2 - 101, v2)
    h = mx(h, 0.62 * ((np.abs(rc - 22) < 0.9) & (u2 < 101) & (r < 103) & ~ag))
    h = mx(h, 1.0 * aro_m(r, 21, 2.0))
    # estrella de seis al centro
    est = rombo_m(u, v, -1, 5, 17, 3.6) | (r < 4)
    h = mx(h, 1.0 * est)
    return acaba_sello(h)


# ------------------------------------------------------------ 15 FxSelloEspada
@fx("FxSelloEspada", "grande", familia="Espada")
def sello_espada():
    n = 256
    X, Y = malla(n)
    r, th = polar(X, Y)
    h = np.zeros((n, n))
    u, v = pliega(X, Y, 4, giro=PI / 2)            # espadas largas
    u2, v2 = pliega(X, Y, 4, giro=PI / 4)          # espadas cortas
    u8, v8 = pliega(X, Y, 8, giro=PI / 8)
    u16, v16 = pliega(X, Y, 16, giro=0)
    # aros y banda de marcas
    h = mx(h, 1.0 * aro_m(r, 117, 2.6))
    h = mx(h, 0.62 * aro_m(r, 105, 1.6))
    h = mx(h, 0.62 * (banda_glifos(r, th, 105, 117, 32, 23) & (v16 > 4.5)))
    h = mx(h, 1.0 * ((np.abs(u16 - 111) < 2.2) & (v16 < 2.2)))
    # espadas largas: hoja con canal, guarda, puño
    hj = hoja_m(u, v, 34, 86, 103, 7.5)
    h = mx(h, 0.3 * hj)
    h = mx(h, 1.0 * contorno(hj, 2))
    h = mx(h, 0.62 * ((v < 0.9) & (u > 40) & (u < 84)))
    h = mx(h, 1.0 * ((u > 30) & (u < 34) & (v < 12)))                 # guarda
    h = mx(h, 1.0 * ((np.abs(u - 32) + np.abs(v - 13)) < 4.2))        # remate de la guarda
    h = mx(h, 0.62 * ((u > 16) & (u < 30) & (v < 2.0)))               # puño
    h = mx(h, 1.0 * (np.hypot(u - 15, v) < 3.6))                      # pomo
    # espadas cortas en diagonal
    hj2 = hoja_m(u2, v2, 40, 68, 80, 4.6)
    h = mx(h, 0.62 * contorno(hj2, 2))
    h = mx(h, 0.62 * ((u2 > 36) & (u2 < 40) & (v2 < 9)))
    h = mx(h, 0.62 * ((v2 < 0.9) & (u2 > 20) & (u2 < 36)))
    # aro medio (pasa por detrás de las hojas) con muescas
    h = mx(h, 0.62 * (aro_m(r, 58, 1.8) & ~hj & ~hj2))
    h = mx(h, 1.0 * ((np.abs(u8 - 58) + v8 * 1.2) < 4.2))
    # triángulos que apuntan adentro entre espadas
    tri = (u8 > 88) & (u8 < 102) & (v8 < (u8 - 88) * 0.42)
    h = mx(h, 0.62 * contorno(tri, 2))
    # centro: aro y rombo
    h = mx(h, 0.62 * aro_m(r, 24, 1.6) * (v > 5) * (v2 > 3))
    h = mx(h, 1.0 * ((np.abs(X) + np.abs(Y)) < 6.5))
    h = mx(h, 0.0 * (r < 0))
    return acaba_sello(h)


# ------------------------------------------------------------ cintas
def malla_cinta(n=64, m=256):
    Y, X = np.mgrid[0:m, 0:n].astype(float)
    return X, Y


def acaba_cinta(h, rampa=RAMPA, continua=False, halo=(3.0, 0.8), halo2=None, **kw):
    g, a = escalona(h, rampa)
    return acaba(g, a, 2, halo=halo, halo2=halo2, margen=3, fundido=4,
                 lados=True, puntas=False, envuelve_y=continua, **kw)


def fin_puntas(g, a, arriba=10, abajo=6):
    """En las cintas que no empatan, apaga los dos extremos."""
    m, n = a.shape
    y = np.arange(m)[:, None] + 0.5
    v = sal(y, 2, 2 + arriba) * sal(m - y, 2, 2 + abajo)
    return g, a * v


# ------------------------------------------------------------ 16 FxCintaFilo
@fx("FxCintaFilo", "cinta", familia="Espada")
def cinta_filo():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    yn = Y / (m - 1)                    # 0 cola (arriba) .. 1 punta (abajo)
    x0 = 4.0                            # filo de afuera
    # ancho del cuerpo: cero en la punta, lleno hacia la cola
    anc = 54 * np.clip((1 - yn) / 0.6, 0, 1) ** 0.62
    xn = (X - x0) / np.maximum(anc, 1e-3)
    den = (X >= x0) & (xn < 1)
    veta = ruido(X * 0.42, Y * 0.022, 3)
    veta2 = ruido(X * 0.9 + 7, Y * 0.05, 9)
    h = den * 0.82 * np.clip(1 - xn, 0, 1) ** 1.25 * (0.5 + 0.75 * veta) * (0.8 + 0.4 * veta2)
    # la cola se deshace en jirones largos
    cola = np.clip((0.5 - yn) / 0.5, 0, 1)
    come = cola ** 1.1 * (0.25 + 1.3 * ruido(X * 0.5 + 3, Y * 0.035, 14)) + cola ** 3 * 0.5
    h = h - come * 0.95
    # filo blanco y nítido; hacia la cola se corta en trazos
    gf = 1.6 + 1.6 * np.clip((1 - yn) / 0.25, 0, 1) - 1.2 * cola
    tr = ruido(0 * X + 1, Y * 0.06, 21)
    filo = (X >= x0) & (X < x0 + gf) & den & ((cola < 0.45) | (tr > 0.25 + 0.5 * cola))
    h = mx(h, filo * (1.0 - 0.55 * cola ** 1.5))
    # la punta quema entera
    h = mx(h, den * np.clip((yn - 0.86) / 0.08, 0, 1))
    # pixeles sueltos en la cola
    az = azar_px(n, m, 6)
    suel = (az > 0.994) & (yn < 0.5) & (X > x0) & (X < 50)
    h = mx(h, suel * (0.35 + 0.5 * azar_px(n, m, 7)) * (0.5 + 0.5 * yn / 0.5))
    g, a = acaba_cinta(np.clip(h, 0, 1), halo=(3.0, 0.9), halo2=(9.0, 0.3))
    return fin_puntas(g, a, arriba=24, abajo=4)


# ------------------------------------------------------------ 17 FxCintaRoto
@fx("FxCintaRoto", "cinta", familia="Espada")
def cinta_roto():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    rng = np.random.RandomState(17)
    h = np.zeros((m, n))
    for i in range(46):
        x = int(4 + 54 * rng.rand() ** 1.7)
        L = rng.uniform(8, 70) * (1.3 if x < 20 else 0.8)
        y1 = rng.uniform(20, 250)
        c = rng.uniform(0.3, 0.75) * (1.25 if x < 14 else 1.0)
        w = 2 if (rng.rand() < 0.18 and x < 24) else 1
        t = (y1 - Y) / L                 # 0 abajo (vivo) .. 1 arriba (apagado)
        mk = (X >= x) & (X < x + w) & (t >= 0) & (t <= 1)
        h = mx(h, mk * c * (1 - 0.75 * t) * (t > 0.0))
    az = azar_px(n, m, 9)
    h = mx(h, (az > 0.988) * (X > 3) * (X < 60) * (0.3 + 0.6 * azar_px(n, m, 10)) * (1 - 0.6 * X / 64))
    yn = Y / (m - 1)
    h = h * (0.35 + 0.65 * sal(yn, 0.0, 0.5))
    g, a = acaba_cinta(np.clip(h, 0, 1), halo=(3.0, 0.7))
    return fin_puntas(g, a, arriba=30, abajo=14)


# ------------------------------------------------------------ 18 FxCintaViento
@fx("FxCintaViento", "cinta", continua=True)
def cinta_viento():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    rng = np.random.RandomState(4)
    h = np.zeros((m, n))
    xs = [8, 13, 17, 22, 26, 29, 32, 35, 38, 42, 47, 51, 55, 20, 44, 31, 11, 53]
    for i, x in enumerate(xs):
        cen = 1 - abs(x - 31.5) / 31.5
        L = rng.uniform(40, 150) * (0.6 + 0.6 * cen)
        y0 = rng.uniform(0, m)
        c = rng.uniform(0.4, 0.7) + 0.3 * cen
        w = 2 if (cen > 0.7 and rng.rand() < 0.5) else 1
        d = ((Y - y0 + m / 2) % m) - m / 2      # distancia al centro, empatando
        t = np.abs(d) / (L / 2)
        mk = (X >= x) & (X < x + w) & (t < 1)
        # línea afilada en las dos puntas; la doble se vuelve sencilla al final
        if w == 2:
            mk = mk & ((X == x) | (t < 0.6))
        h = mx(h, mk * c * np.clip(1 - t ** 2, 0, 1) ** 0.8)
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.0, 0.7), halo2=(8.0, 0.25))


# ------------------------------------------------------------ 19 FxCintaHielo
@fx("FxCintaHielo", "cinta", continua=True)
def cinta_hielo():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    rng = np.random.RandomState(8)
    cx = 31.5
    dx = X - cx
    h = np.zeros((m, n))
    # centro vivo, de grosor desigual
    nc = ruido(0 * X + 2, Y / m * 12, 5, pv=12)
    h = mx(h, (np.abs(dx) < 1.2 + 2.2 * nc) * 1.0)
    h = mx(h, (np.abs(dx) < 3.0 + 3.5 * nc) * 0.62)
    # púas de cristal a los dos lados, facetadas en dos tonos
    N = 24
    for i in range(N):
        lado = 1 if i % 2 == 0 else -1
        y0 = (i + rng.uniform(-0.4, 0.4)) * m / N
        grande = rng.rand() < 0.4
        L = rng.uniform(19, 26) if grande else rng.uniform(8, 15)
        b = rng.uniform(6.0, 9.0) if grande else rng.uniform(3.0, 5.0)
        s = rng.uniform(-12, 12)
        al = (dx * lado - 1.0) / L                 # 0 base .. 1 punta
        d = ((Y - y0 + m / 2) % m) - m / 2 - s * al
        den = (al >= 0) & (al < 1) & (np.abs(d) < b * (1 - al))
        cal = np.where(d < 0, 0.95 - 0.35 * al, 0.6 - 0.3 * al)
        h = np.where(den, mx(h, cal), h)
    az = azar_px(n, m, 12)
    h = mx(h, (az > 0.995) * 0.6 * (np.abs(dx) < 27))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.0, 0.8), halo2=(9.0, 0.3))
