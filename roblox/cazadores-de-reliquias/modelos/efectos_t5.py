# Tanda 5: los golpes de los jefes (marcos cuadrados, surtidores de luz, olas, haces) y sus sellos.
import numpy as np
from efectos_base import (fx, malla, polar, pliega, ruido, fbm, sal, tramo, contorno, calor, calor_tira)
from efectos_t1 import malla_cinta, acaba_cinta, aro_m, acaba_sello, rombo_m
from efectos_t2 import dy_env
from efectos_t3 import base, loc, poli_m, A, M, F

PI = np.pi
mx = np.maximum


# ------------------------------------------------------------ FxMarco
# Marcos cuadrados uno dentro de otro, con esquinas de greca y luz que se escurre hacia adentro. El marco grande queda a 50/64 del centro.
@fx("FxMarco", "grande", familia="Martillo", nota="marco de afuera a 0.78 del medio lado")
def marco():
    n = 128
    X, Y = malla(n)
    ax, ay = np.abs(X), np.abs(Y)
    D = mx(ax, ay)
    lado = np.where(ax > ay, np.where(X > 0, 0, 1), np.where(Y > 0, 2, 3))
    s = np.where(ax > ay, Y, X) + 64 + lado * 128            # a lo largo del marco
    h = np.zeros((n, n))
    # luz que se escurre hacia adentro, en columnas de 2 pixeles
    col = np.floor(s / 2.0)
    fleco = 2.5 + 15.0 * ruido(col * 0.83 + 3, 0 * s, 5) ** 2.2
    hondo = 50.0 - D
    m = (hondo > 0) & (hondo < fleco) & (np.minimum(ax, ay) < 50 - hondo)
    h = mx(h, m * (0.62 - 0.45 * hondo / np.maximum(fleco, 1)))
    # marco vivo con su orilla
    h = mx(h, 0.66 * (np.abs(D - 50) < 3.1))
    h = mx(h, 1.0 * (np.abs(D - 50) < 1.6))
    # segundo marco, cortado en los ejes
    corte = np.minimum(ax, ay) > 5
    h = mx(h, 0.9 * (np.abs(D - 35) < 1.1) * corte)
    h = mx(h, 0.4 * (np.abs(D - 35) < 2.2) * corte)
    # tercero, delgado y sólo en las esquinas
    h = mx(h, 0.7 * (np.abs(D - 21) < 0.9) * (np.minimum(ax, ay) > 9))
    # greca en cada esquina del grande y rombo en cada corte del segundo
    cx, cy = np.abs(ax - 43), np.abs(ay - 43)
    q = mx(cx, cy)
    h = mx(h, 0.85 * (np.abs(q - 4.5) < 0.7))
    h = mx(h, 1.0 * (q < 1.6))
    e = np.minimum(np.abs(ax - 35) + ay, np.abs(ay - 35) + ax)
    h = mx(h, 1.0 * (e < 2.2))
    h = mx(h, 0.55 * (np.abs(e - 4.5) < 0.8))
    # cuadritos sueltos
    rng = np.random.RandomState(51)
    for i in range(34):
        d, a, t = rng.uniform(37, 57), rng.uniform(-50, 50), rng.randint(1, 3)
        x, y = (d, a) if i % 4 == 0 else (-d, a) if i % 4 == 1 else (a, d) if i % 4 == 2 else (a, -d)
        if abs(d - 50) > 4:
            h = mx(h, (0.45 + 0.5 * rng.rand()) * (np.abs(X - round(x)) < t * 0.75) * (np.abs(Y - round(y)) < t * 0.75))
    return calor(np.clip(h, 0, 1), 4, halo=(5.0, 1.0), halo2=(15.0, 0.45))


# ------------------------------------------------------------ FxGeiser
# Surtidor de luz visto de lado: un pilar y rayos que salen del piso en abanico y se parten en cuadritos. El piso está abajo.
@fx("FxGeiser", "tira", modo="una", familia="Martillo", nota="vista de lado; el piso está abajo, a 0.42 del centro")
def geiser():
    n = 64
    X, Y = malla(n)
    y0 = 27.0
    rng = np.random.RandomState(52)
    N = 19
    an = np.radians(np.linspace(-80, 80, N) + rng.uniform(-3, 3, N))
    lar = rng.uniform(27, 42, N) * (0.62 + 0.38 * np.cos(an))
    lar[::3] *= 1.2
    gro = rng.uniform(1.0, 2.1, N)
    sal0 = rng.uniform(0, 0.05, N)
    hs = []
    for k in range(16):
        t = k / 15.0
        h = np.zeros((n, n))
        # tres haces delgados: uno derecho y dos apenas abiertos
        p = np.clip(1 - t * 1.35, 0, 1)
        if p > 0:
            for ang, alto, w in ((0, 55, 2.6), (-0.2, 44, 1.5), (0.23, 40, 1.4)):
                c, s = np.sin(ang), -np.cos(ang)
                h = mx(h, tramo(X, Y, 0, y0, c * alto, y0 + s * alto, w * p * 1.5 + 0.3, w * p * 0.7 + 0.2, 1.25, 1.0, dur=0.25))
        # base al rojo blanco, tendida sobre el piso
        ab = 8 + 26 * (1 - (1 - t) ** 3)
        r = np.hypot(X / ab, (Y - y0) / 4.2)
        h = mx(h, np.clip(1.35 - r, 0, 1) * np.clip(1.25 - t * 1.6, 0, 1))
        for i in range(N):
            f = np.clip((t + 0.07 - sal0[i]) / (1.07 - sal0[i]), 0, 1)
            punta = lar[i] * (1 - (1 - f) ** 3.4)
            cola = lar[i] * np.clip((f - 0.2) / 0.8, 0, 1) ** 1.1
            c, s = np.sin(an[i]), -np.cos(an[i])
            if punta - cola > 1:
                h = mx(h, tramo(X, Y, c * cola, y0 + s * cola, c * punta, y0 + s * punta, gro[i] * 0.9 * (1.2 - 0.6 * f), gro[i] * 1.5 * (1.15 - 0.7 * f), 1.05 - 0.3 * f, 1.15 - 0.45 * f, dur=0.3))
            # la punta se vuelve cuadrito
            if f > 0.35:
                q = punta + 3.0 * (f - 0.35)
                qx, qy = np.round(c * q), np.round(y0 + s * q + 9 * max(0, f - 0.5) ** 2)
                t2 = (1.0 if i % 2 else 1.9) * (1.15 - 0.5 * f)
                h = mx(h, (np.abs(X - qx) < t2 + 0.5) * (np.abs(Y - qy) < t2 + 0.5) * (1.15 - 0.75 * f ** 2))
        h = h * (Y < y0 + 1.5) * np.clip(1.25 - 0.95 * t ** 3, 0, 1)
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(3.2, 1.0))


# ------------------------------------------------------------ FxCuadritos
@fx("FxCuadritos", "tira", modo="fija", familia="Martillo", nota="16 cuadritos distintos, uno por cuadro")
def cuadritos():
    n = 64
    X, Y = malla(n)
    rng = np.random.RandomState(53)
    hs = []
    for k in range(16):
        h = np.zeros((n, n))

        def cua(cx, cy, r, c=1.0):
            q = mx(np.abs(X - cx), np.abs(Y - cy))
            v = np.where(q < r * 0.55, 1.0, np.where(q < r * 0.82, 0.78, 0.5)) * c
            return np.where(q < r, v, 0)
        R = [15, 13, 17, 12][k % 4]
        if k < 6:
            h = mx(h, cua(0, 0, R))
        elif k < 10:                                   # mordido en una esquina
            h = mx(h, cua(0, 0, R + 1))
            h = np.where((X > R * 0.25) & (Y < -R * 0.25), 0, h)
            h = mx(h, cua(R * 0.85, -R * 0.85, 3.5, 0.9))
        elif k < 13:                                   # hueco
            q = mx(np.abs(X), np.abs(Y))
            h = mx(h, 1.0 * (np.abs(q - R * 0.86) < 2.3) + 0.0)
            h = mx(h, 0.3 * (q < R * 0.7))
        else:                                          # tres juntos
            for _ in range(3):
                h = mx(h, cua(rng.uniform(-11, 11), rng.uniform(-11, 11), rng.uniform(5, 8)))
        hs.append(np.clip(h, 0, 1))
    return calor_tira(hs, halo=(6.0, 1.1), halo2=(13.0, 0.5))


# ------------------------------------------------------------ FxCintaOla
# Frente de una ola de luz: filo blanco pegado al piso (orilla izquierda) y crestas de bloques que suben y se deshacen.
@fx("FxCintaOla", "cinta", continua=True, familia="Martillo", nota="el piso es la orilla izquierda")
def cinta_ola():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    x = X - 3.0
    h = np.zeros((m, n))
    # columnas de 4 pixeles de ancho con altura por ruido, en dos planos
    def crestas(paso, sem, lo, hi, cal):
        c = np.floor(Y / paso)
        nc = int(m / paso)
        a = ruido(c * 0.9 + 0.35, 0 * c, sem, pu=max(1, round(nc * 0.9)))
        b = ruido(c * 0.23, 0 * c, sem + 5, pu=max(1, round(nc * 0.23)))
        alto = np.floor((lo + (hi - lo) * a ** 1.5 * (0.5 + 0.9 * b)) / 2) * 2
        f = np.clip(x / np.maximum(alto, 1), 0, 2)
        return np.where((x >= 0) & (x < alto), cal * (1.0 - 0.72 * f), 0)
    h = mx(h, crestas(8, 2, 12, 60, 0.62))
    h = mx(h, crestas(4, 9, 7, 46, 0.98))
    h = mx(h, 1.0 * (x >= 0) * (x < 5 + 2 * (ruido(np.floor(Y / 4) * 0.7, 0 * Y, 3, pu=45) > 0.5)))
    h = mx(h, 0.74 * (x >= 0) * (x < 9))
    # bloques que se sueltan de la cresta
    rng = np.random.RandomState(54)
    for i in range(30):
        px, py, t = rng.uniform(20, 54), rng.uniform(0, m), rng.uniform(0.9, 2.4)
        h = mx(h, (0.45 + 0.5 * rng.rand()) * (np.abs(x - px) < t) * (np.abs(dy_env(Y, py, m)) < t))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.5, 1.0), halo2=(10.0, 0.4))


# ------------------------------------------------------------ FxCintaHaz
# Haz grueso hecho de bloques: corazón blanco, cuerpo por capas y orilla escalonada con cuadritos que se sueltan.
@fx("FxCintaHaz", "cinta", continua=True, familia="Martillo")
def cinta_haz():
    n, m = 64, 256
    X, Y = malla_cinta(n, m)
    dx = np.abs(X - 31.5)
    lado = np.sign(X - 31.5)
    h = np.zeros((m, n))

    def bloques(largo, ancho, sem):
        nl = int(m / largo)
        return ruido(np.floor(X / ancho) * 1.31, np.floor(Y / largo) * 1.0, sem, pv=nl)
    for w, amp, largo, sem, cal in ((27.0, 5.0, 8, 1, 0.24), (20.5, 4.0, 8, 4, 0.44), (14.0, 3.2, 16, 7, 0.68), (7.5, 2.2, 8, 11, 1.0)):
        orilla = w + np.round(amp * (ruido(np.floor(Y / largo) * 1.0 + 0.5, lado * 7 + 20, sem, pu=int(m / largo)) - 0.6))
        v = cal * (0.86 + 0.34 * bloques(16, 4, sem + 2))
        h = mx(h, np.where(dx < orilla, v, 0))
    rng = np.random.RandomState(55)
    for i in range(18):
        t, py = rng.uniform(1.0, 2.2), rng.uniform(0, m)
        px = 31.5 + rng.choice([-1, 1]) * rng.uniform(22, 28.5)
        h = mx(h, (0.55 + 0.45 * rng.rand()) * (np.abs(X - px) < t) * (np.abs(dy_env(Y, py, m)) < t))
    # vetas largas dentro del corazón
    for i in range(10):
        px, py, L = 31.5 + rng.uniform(-13, 13), rng.uniform(0, m), rng.uniform(14, 40)
        h = mx(h, 0.92 * (np.abs(X - px) < 0.9) * (np.abs(dy_env(Y, py, m)) < L / 2))
    return acaba_cinta(np.clip(h, 0, 1), continua=True, halo=(3.5, 0.9), halo2=(10.0, 0.4))


# ------------------------------------------------------------ FxSelloEngrane
def _engrane(r, th, R, dientes, hondo, w, giro=0.0):
    on = np.cos(dientes * (th - giro))
    bor = np.where(on > 0.05, R, R - hondo)
    m = r < bor
    return contorno(m, w)


@fx("FxSelloEngrane", "grande", familia="Martillo")
def sello_engrane():
    X, Y, r, th, h = base()
    h = mx(h, A * _engrane(r, th, 118, 18, 11, 3))
    h = mx(h, F * ((r < 104) & (r > 88)))
    h = mx(h, A * aro_m(r, 88, 2.2))
    for i in range(12):                                # remaches
        a = i * PI / 6
        d = np.hypot(X - 96.5 * np.cos(a), Y - 96.5 * np.sin(a))
        h = mx(h, A * (d < 2.6))
        h = mx(h, M * (np.abs(d - 5) < 0.8))
    # tres engranes chicos que muerden al del centro
    for i in range(3):
        a = -PI / 2 + i * 2 * PI / 3
        cx, cy = 60 * np.cos(a), 60 * np.sin(a)
        r2, t2 = np.hypot(X - cx, Y - cy), np.arctan2(Y - cy, X - cx)
        h = np.where(r2 < 28, h * 0, h)
        h = mx(h, A * _engrane(r2, t2, 27, 9, 5, 2, giro=a + PI / 9))
        h = mx(h, M * aro_m(r2, 13, 1.8))
        h = mx(h, A * (r2 < 4))
        for k in range(3):
            u, v = loc(X, Y, cx, cy, a + k * 2 * PI / 3)
            h = mx(h, M * ((np.abs(v) < 1.2) & (u > 4) & (u < 13)))
    # rayos de vapor entre los chicos
    for i in range(3):
        a = PI / 2 + i * 2 * PI / 3
        u, v = loc(X, Y, 0, 0, a)
        h = mx(h, A * contorno(rombo_m(u, np.abs(v), 42, 60, 84, 9), 2))
        h = mx(h, F * rombo_m(u, np.abs(v), 42, 60, 84, 9))
    # centro: engrane con ojo
    h = mx(h, A * _engrane(r, th, 33, 10, 6, 2))
    h = mx(h, M * aro_m(r, 20, 1.8))
    ojo = (np.abs(Y) < 9 * np.clip(1 - (X / 18.0) ** 2, 0, 1))
    h = mx(h, A * contorno(ojo, 2))
    h = mx(h, A * (np.hypot(X, Y) < 4.2))
    return acaba_sello(h)


# ------------------------------------------------------------ FxSelloGuerra
@fx("FxSelloGuerra", "grande", familia="Guadana")
def sello_guerra():
    X, Y, r, th, h = base()
    u16, v16 = pliega(X, Y, 16, giro=0)
    u4, v4 = pliega(X, Y, 4, giro=PI / 4)
    u, v = pliega(X, Y, 4, giro=0)
    # escudo redondo con picos hacia afuera
    pico = (u16 > 98) & (u16 < 119) & (v16 < 9.5 * (1 - (u16 - 98) / 21.0))
    h = mx(h, F * pico)
    h = mx(h, A * contorno(pico, 2))
    h = mx(h, A * aro_m(r, 98, 3))
    h = mx(h, M * aro_m(r, 88, 1.4))
    h = mx(h, F * ((r < 98) & (r > 88)))
    # lanzas cruzadas
    hoja = rombo_m(u4, v4, 46, 62, 86, 8.5)
    h = mx(h, F * hoja)
    h = mx(h, A * contorno(hoja, 2))
    h = mx(h, A * ((v4 < 1.6) & (u4 > 22) & (u4 < 47)))
    h = mx(h, M * ((np.abs(u4 - 44) < 1.4) & (v4 < 7)))
    # grecas de filo en los ejes
    for q in (58, 68, 78):
        h = mx(h, (A if q == 68 else M) * ((np.abs(u - q + v * 0.55) < 1.4) & (v < 15)))
    # yelmo al centro: rombo con dos ojos rasgados
    d = np.abs(X) + np.abs(Y) * 0.8
    h = np.where(d < 30, 0, h)
    h = mx(h, F * (d < 28))
    h = mx(h, A * (np.abs(d - 28) < 1.6))
    h = mx(h, M * (np.abs(d - 21) < 0.9))
    ox = np.abs(X)
    h = mx(h, A * ((ox > 3) & (ox < 13) & (np.abs(Y + 3 + (ox - 3) * 0.42) < 2.0)))
    h = mx(h, A * ((ox < 1.3) & (Y > 2) & (Y < 16)))
    return acaba_sello(h)


# ------------------------------------------------------------ FxSelloFenix
# El ave con las alas abiertas dentro de una corona de plumas que apuntan hacia afuera y se doblan todas al mismo lado.
@fx("FxSelloFenix", "grande", familia="Fuego")
def sello_fenix():
    X, Y, r, th, h = base()
    ax = np.abs(X)
    # corona de plumas
    for i in range(20):
        a = i * 2 * PI / 20
        larga = i % 2 == 0
        L = 32 if larga else 22
        U, V = loc(X, Y, 88 * np.cos(a), 88 * np.sin(a), a)
        s = np.clip(U / L, 0, 1)
        Vc = V - 7.0 * s ** 2
        pl = (U > 0) & (U < L) & (np.abs(Vc) < (7.6 if larga else 6.0) * np.sin(PI * np.clip(s * 0.8 + 0.2, 0, 1)) ** 0.7)
        h = np.where(pl, F, h)
        h = mx(h, (A if larga else M) * contorno(pl, 2 if larga else 1))
        h = mx(h, A * (pl & (np.abs(Vc) < 0.9) & larga))
    h = mx(h, A * aro_m(r, 87, 3.0))
    h = mx(h, M * aro_m(r, 79, 1.6))
    # alas: cinco plumas largas por lado y, encima, cuatro cortas
    for j, (a0, L, hw) in enumerate(((1.18, 62, 6.5), (0.93, 68, 7.0), (0.68, 70, 7.0), (0.43, 66, 6.8), (0.18, 58, 6.2))):
        U, V = loc(ax, Y, 7, 8, -a0)
        s = np.clip(U / L, 0, 1)
        Vc = V + 9.0 * s ** 2.2
        pl = (U > 6) & (U < L) & (np.abs(Vc) < hw * np.sin(PI * np.clip(s * 0.86 + 0.12, 0, 1)) ** 0.75) & (r < 76)
        h = np.where(pl, F, h)
        h = mx(h, A * contorno(pl, 2))
        h = mx(h, M * (pl & (np.abs(Vc) < 0.8)))
    for a0, L in ((1.0, 30), (0.72, 34), (0.44, 32), (0.16, 27)):
        U, V = loc(ax, Y, 5, 10, -a0)
        s = np.clip(U / L, 0, 1)
        pl = (U > 4) & (U < L) & (np.abs(V + 3 * s ** 2) < 5.0 * np.sin(PI * np.clip(s * 0.8 + 0.18, 0, 1)) ** 0.75)
        h = np.where(pl, F, h)
        h = mx(h, M * contorno(pl, 2))
    # cola: tres cintas con su ojo
    for cx, L, w in ((0, 66, 4.2), (17, 56, 3.6)):
        s = np.clip((Y - 14) / L, 0, 1)
        x0 = cx * s ** 0.8 + 3.0 * np.sin(s * 5.0) * (cx > 0)
        ci = (Y > 14) & (Y < 14 + L) & (np.abs(ax - x0) < w * (0.35 + 0.65 * s)) & (r < 78)
        h = np.where(ci, F, h)
        h = mx(h, A * contorno(ci, 2))
        ojo = np.hypot(ax - cx, Y - 14 - L + 7)
        h = np.where((ojo < 8) & (r < 78), 0, h)
        h = mx(h, A * ((np.abs(ojo - 6.6) < 1.4) & (r < 78)))
        h = mx(h, A * ((ojo < 2.8) & (r < 78)))
    # cuerpo, cuello y cabeza con su cresta
    cuerpo = ((X / 9.5) ** 2 + ((Y - 6) / 19.0) ** 2 < 1) | ((ax < 5.0 - 0.05 * (Y + 34)) & (Y > -36) & (Y < 0))
    cabeza = np.hypot(X, (Y + 38) * 0.9) < 8.4
    pico = (Y < -38) & (Y > -53) & (ax < (Y + 53) * 0.3)
    ave = cuerpo | cabeza
    h = np.where(ave | pico, F, h)
    h = mx(h, A * contorno(ave, 2))
    h = mx(h, A * pico)
    h = mx(h, A * (np.hypot(ax - 3.8, Y + 39) < 1.7))
    for a0, L in ((1.15, 25), (0.72, 20)):
        U, V = loc(ax, Y, 5, -42, -a0)
        h = mx(h, A * ((U > 1) & (U < L) & (np.abs(V + 5 * np.clip(U / L, 0, 1) ** 2) < 2.4 * (1 - U / L) + 0.7)))
    # el corazón encendido
    h = mx(h, A * ((ax + np.abs(Y - 4) * 0.7) < 5.5))
    h = np.where((np.abs((ax + np.abs(Y - 4) * 0.7) - 8.0) < 1.2), 0, h)
    return acaba_sello(h)
