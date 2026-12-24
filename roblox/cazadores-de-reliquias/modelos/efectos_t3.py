# Tanda 3: sellos de piso (vistos de arriba, línea fina con resplandor pegado).
import numpy as np
from efectos_base import (fx, malla, polar, pliega, gira, ruido, sal, dist_tramo,
                          linea, contorno, erosiona)
from efectos_t1 import aro_m, banda_glifos, acaba_sello, hoja_m, rombo_m
from efectos_t2 import glifo, GLIFOS, arco_m

PI = np.pi
mx = np.maximum
A, M, F = 1.0, 0.62, 0.3        # línea viva, línea media, relleno


def base(n=256):
    X, Y = malla(n)
    r, th = polar(X, Y)
    return X, Y, r, th, np.zeros((n, n))


def loc(X, Y, cx, cy, ang):
    """Coordenadas locales: U a lo largo de 'ang', V a su derecha."""
    return gira(X - cx, Y - cy, ang)


def poli_m(X, Y, pts, w):
    m = np.zeros(X.shape, bool)
    for a, b in zip(pts[:-1], pts[1:]):
        m |= linea(X, Y, a[0], a[1], b[0], b[1], w)
    return m


# ------------------------------------------------------------ Lanza
@fx("FxSelloLanza", "grande", familia="Lanza")
def sello_lanza():
    X, Y, r, th, h = base()
    u, v = pliega(X, Y, 4, giro=PI / 2)
    u2, v2 = pliega(X, Y, 4, giro=PI / 4)
    u24, v24 = pliega(X, Y, 24, giro=0)
    u8, v8 = pliega(X, Y, 8, giro=0)
    # aro de afuera con marcas de medir: largas cada 45°, cortas cada 15°
    h = mx(h, A * aro_m(r, 117, 2.6))
    h = mx(h, M * ((v24 < 0.9) & (u24 > 108) & (u24 < 116)))
    h = mx(h, A * ((v8 < 1.3) & (u8 > 101) & (u8 < 116)))
    # puntas de lanza grandes en los ejes, mirando al centro
    pu = rombo_m(u, v, 50, 82, 96, 11)
    h = mx(h, F * pu)
    h = mx(h, A * contorno(pu, 2))
    h = mx(h, M * ((v < 0.9) & (u > 58) & (u < 94)))
    h = mx(h, A * ((v < 1.6) & (u > 96) & (u < 116)))
    h = mx(h, A * ((u > 96) & (u < 100) & (v < 6)))                  # virola
    # puntas chicas en diagonal
    pu2 = rombo_m(u2, v2, 66, 86, 96, 6.5)
    h = mx(h, M * contorno(pu2, 2))
    h = mx(h, M * ((v2 < 0.9) & (u2 > 96) & (u2 < 104)))
    # mira: aro partido en cuatro y cruz con muescas
    h = mx(h, A * (aro_m(r, 44, 2.4) & (v > 9)))
    h = mx(h, M * (aro_m(r, 62, 1.6) & (v2 < 16)))
    h = mx(h, A * ((v < 1.2) & (u > 14) & (u < 40)))
    for uu in (22, 30):
        h = mx(h, M * ((np.abs(u - uu) < 0.9) & (v < 4.5)))
    # triangulitos entre el aro de la mira
    tri = (u2 > 30) & (u2 < 40) & (v2 < (40 - u2) * 0.6)
    h = mx(h, M * tri)
    # centro
    h = mx(h, A * aro_m(r, 9, 2.2))
    h = mx(h, A * (r < 3.2))
    return acaba_sello(h)


# ------------------------------------------------------------ Martillo
def _martillo(X, Y):
    r = np.hypot(X, Y)
    h = np.zeros(X.shape)
    ax, ay = np.abs(X), np.abs(Y)
    cu = np.maximum(ax, ay)
    u, v = pliega(X, Y, 4, giro=0)
    # marco cuadrado pesado, doble
    h = mx(h, A * (np.abs(cu - 80) < 3.4))
    h = mx(h, M * (np.abs(cu - 68) < 1.0))
    # esquinas: bloques macizos
    h = mx(h, A * ((np.abs(ax - 80) < 8) & (np.abs(ay - 80) < 8)))
    h = np.where((np.abs(ax - 80) < 3.5) & (np.abs(ay - 80) < 3.5), 0, h)
    # aro de afuera fino con muescas
    h = mx(h, M * aro_m(r, 117, 1.8))
    h = mx(h, M * (aro_m(r, 111, 1.6) & (cu < 84)))
    # runa: cuatro mazos en cruz (mango + cabeza) y greca cuadrada al centro
    h = mx(h, A * ((u > 22) & (u < 42) & (v < 4.0)))
    cab = (u > 42) & (u < 60) & (v < 19)
    h = mx(h, F * cab)
    h = mx(h, A * contorno(cab, 3))
    h = mx(h, M * ((np.abs(u - 51) < 1.0) & (v < 12)))
    # greca en las diagonales
    u2, v2 = pliega(X, Y, 4, giro=PI / 4)
    gre = ((np.abs(u2 - 46) < 1.3) & (v2 < 14)) | ((np.abs(v2 - 14) < 1.3) & (u2 > 46) & (u2 < 62)) | \
          ((np.abs(u2 - 62) < 1.3) & (v2 < 14) & (v2 > 5))
    h = mx(h, M * gre)
    # centro: cuadro macizo con hueco
    h = mx(h, A * ((cu < 16) & (cu > 10.5)))
    h = mx(h, A * (cu < 4.5))
    return h


@fx("FxSelloMartillo", "grande", familia="Martillo")
def sello_martillo():
    X, Y, r, th, h = base()
    # partido: una grieta en zigzag lo corta y las dos mitades quedan corridas
    zig = 0.55 * X + 16 * (np.abs(((X + 300) / 34.0) % 2 - 1) - 0.5) * 2 - 6
    lado = Y > zig
    h = np.where(lado, _martillo(X + 3, Y - 4), _martillo(X - 3, Y + 4))
    d = np.abs(Y - zig) / np.sqrt(1 + 0.55 ** 2)
    h = np.where(d < 4.2, 0, h)
    # esquirlas en la grieta
    # la grieta misma arde por dentro, fina
    h = mx(h, M * ((d < 0.9) & (r < 112)))
    return acaba_sello(h)


# ------------------------------------------------------------ Alba
@fx("FxSelloAlba", "grande", familia="Alba")
def sello_alba():
    X, Y, r, th, h = base()
    ax = np.abs(X)
    hy = 16.0                                    # horizonte
    rs = np.hypot(X, Y - hy)
    arriba = Y < hy
    # aros
    h = mx(h, A * aro_m(r, 117, 2.6))
    h = mx(h, M * aro_m(r, 108, 1.6))
    u36, v36 = pliega(X, Y, 36, giro=0)
    h = mx(h, M * ((u36 > 109) & (u36 < 115) & (v36 < (115 - u36) * 0.55)))
    # sol naciente: medio disco doble
    h = mx(h, A * (aro_m(rs, 30, 2.8) & arriba))
    h = mx(h, M * (aro_m(rs, 21, 1.6) & arriba))
    h = mx(h, A * ((rs < 8) & arriba))
    # rayos: triángulos largos y cortos en abanico
    ang = np.arctan2(-(Y - hy), X)               # 0..pi por arriba
    for i in range(9):
        a0 = PI * (i + 0.5) / 9
        largo = 62 if i % 2 == 0 else 46
        U, V = loc(X, Y, 0, hy, -a0)
        ray = (U > 35) & (U < largo) & (np.abs(V) < (largo - U) * (0.16 if i % 2 == 0 else 0.2))
        if i % 2 == 0:
            h = mx(h, A * contorno(ray, 2))
        else:
            h = mx(h, A * ray)
    # alas: plumas en capas que salen de los lados del sol
    for j, (a0, L, hw) in enumerate(((0.10, 84, 7.5), (0.34, 80, 7.5), (0.58, 70, 7.0), (0.82, 58, 6.5), (1.04, 44, 5.5))):
        U, V = loc(ax, Y, 30, hy - 4, -a0)
        s = np.clip(U / L, 0, 1)
        pl = (U > 4) & (U < L) & (np.abs(V) < hw * np.sin(PI * s ** 0.7) ** 0.8) & (r < 105)
        h = np.where(pl, F, h)
        h = mx(h, (A if j % 2 == 0 else M) * contorno(pl, 2))
        h = mx(h, M * (pl & (np.abs(V) < 0.8) & (U > 10)))
    # horizonte doble y reflejo en escalones
    h = mx(h, A * ((np.abs(Y - hy - 3) < 1.4) & (r < 107)))
    for i, (yy, an) in enumerate(((12, 64), (21, 46), (30, 30), (39, 16))):
        h = mx(h, M * ((np.abs(Y - hy - yy) < 1.1) & (ax < an) & (ax > (5 if i % 2 else 0))))
    # rombo bajo el horizonte
    h = mx(h, A * ((ax + np.abs(Y - hy - 62) * 0.8) < 9))
    h = np.where((ax + np.abs(Y - hy - 62) * 0.8) < 4, 0, h)
    # tres luceros sobre el sol
    for cx, cy, t in ((0, -84, 7.5), (-34, -72, 5.0), (34, -72, 5.0)):
        dx, dy = np.abs(X - cx), np.abs(Y - cy)
        h = mx(h, A * ((np.minimum(dx, dy) < 2.0 * np.clip(1 - np.maximum(dx, dy) / t, 0, 1) ** 2 + 0.7) & (np.maximum(dx, dy) < t)))
    h = mx(h, M * (arco_m(X, Y, 0, hy, 78, 205, 335, 1.4) & (((th * 40) % 2) < 1.2)))
    for sx in (-1, 1):
        h = mx(h, M * (np.hypot(X - sx * 40, Y - hy - 52) < 3.2))
        h = mx(h, M * (np.hypot(X - sx * 66, Y - hy - 34) < 2.4))
    return acaba_sello(h)


# ------------------------------------------------------------ Arco
@fx("FxSelloArco", "grande", familia="Arco")
def sello_arco():
    X, Y, r, th, h = base()
    ax, ay = np.abs(X), np.abs(Y)
    u2, v2 = pliega(X, Y, 4, giro=PI / 4)
    u16, v16 = pliega(X, Y, 16, giro=PI / 16)
    # aro con dientes de sol hacia adentro
    h = mx(h, A * aro_m(r, 117, 2.6))
    h = mx(h, M * aro_m(r, 109, 1.6))
    di = (u16 > 96) & (u16 < 109) & (v16 < (u16 - 96) * 0.5)
    h = mx(h, M * contorno(di, 2))
    # ojo: dos párpados en arco
    Rl = 74.0
    d1 = np.hypot(X, Y - 50)
    d2 = np.hypot(X, Y + 50)
    ojo = (d1 < Rl) & (d2 < Rl)
    h = mx(h, A * contorno(ojo, 3))
    ojo2 = (np.hypot(X, Y - 58) < Rl) & (np.hypot(X, Y + 58) < Rl)
    h = mx(h, M * contorno(ojo2, 1) * (ax < 40))
    # iris de sol
    h = mx(h, A * aro_m(r, 19, 2.6))
    u12, v12 = pliega(X, Y, 12, giro=0)
    h = mx(h, M * ((u12 > 9.5) & (u12 < 16) & (v12 < 1.0)))
    h = mx(h, A * (r < 7))
    # lagrimales
    h = mx(h, A * ((ay < 1.3) & (ax > 56) & (ax < 70)))
    # flechas en diagonal que salen por detrás del ojo
    fle = (v2 < 1.4) & (u2 > 34) & (u2 < 92) & ~ojo
    h = mx(h, A * fle)
    pun = (u2 > 84) & (u2 < 102) & (v2 < (102 - u2) * 0.55)
    h = mx(h, A * pun)
    for uu in (44, 50, 56):
        plu = (np.abs((u2 - uu) + v2 * 0.9) < 1.0) & (v2 < 7) & ~ojo
        h = mx(h, M * plu)
    # flecha de arriba y de abajo: más corta, sólo punta
    u4, v4 = pliega(X, Y, 2, giro=PI / 2)
    h = mx(h, M * ((v4 < 1.0) & (u4 > 32) & (u4 < 80)))
    p4 = (u4 > 74) & (u4 < 90) & (v4 < (90 - u4) * 0.5)
    h = mx(h, M * contorno(p4, 2))
    # puntos entre flechas
    u8, v8 = pliega(X, Y, 8, giro=PI / 8)
    h = mx(h, M * (np.hypot(u8 - 84, v8) < 3.0))
    return acaba_sello(h)


# ------------------------------------------------------------ Guadaña
@fx("FxSelloGuadana", "grande", familia="Guadana")
def sello_guadana():
    X, Y, r, th, h = base()
    # aro de afuera hecho de rayitas (como cuentas) y aro fino
    u40, v40 = pliega(X, Y, 40, giro=0)
    h = mx(h, A * (aro_m(r, 116, 3.0) & (v40 > 2.2)))
    h = mx(h, M * aro_m(r, 108, 1.4))
    # luna menguante grande
    luna = (r < 60) & (np.hypot(X - 24, Y + 8) > 54)
    h = mx(h, F * luna)
    h = mx(h, A * contorno(luna, 3))
    luna2 = (r < 52) & (np.hypot(X - 20, Y + 7) > 55)
    h = mx(h, M * contorno(luna2, 1))
    # ojo-rombo en el hueco de la luna
    rb = (np.abs(X - 22) * 1.0 + np.abs(Y + 6) * 0.62) < 15
    h = mx(h, A * contorno(rb, 2))
    h = mx(h, A * (np.hypot(X - 22, Y + 6) < 4.2))
    h = mx(h, M * ((np.abs(X - 22) < 0.9) & (np.abs(Y + 6) > 28) & (np.abs(Y + 6) < 40)))
    # almas que dan vueltas: cabeza con ojitos y cola en arco
    N = 5
    for i in range(N):
        a = 2 * PI * i / N - PI / 2 + 0.3
        cx, cy = np.cos(a) * 85, np.sin(a) * 85
        d = np.hypot(X - cx, Y - cy)
        da = ((th - a + PI) % (2 * PI)) - PI          # ángulo desde la cabeza
        cola = (da < 0) & (da > -0.85)
        s = np.clip(-da / 0.85, 0, 1)
        anc = 9.0 * (1 - s) ** 1.1
        rr = 85 + 5.0 * np.sin(s * 5.5) * s
        alma = (d < 9.5) | (cola & (np.abs(r - rr) < anc))
        h = np.where(alma, F, h)
        h = mx(h, A * contorno(alma, 2))
        U, V = loc(X, Y, cx, cy, a + PI / 2)
        ojos = (np.hypot(U - 2.5, np.abs(V) - 3.2) < 1.9)
        h = np.where(ojos, 0, h)
        # estrellita entre alma y alma
        a2 = a + PI / N + 0.1
        sx, sy = np.cos(a2) * 96, np.sin(a2) * 96
        h = mx(h, M * ((np.abs(X - sx) + np.abs(Y - sy)) < 3.6))
    h = mx(h, M * (aro_m(r, 69, 1.4) & (v40 < 3.2)))
    return acaba_sello(h)


# ------------------------------------------------------------ Dragón
@fx("FxSelloDragon", "grande", familia="Dragon")
def sello_dragon():
    X, Y, r, th, h = base()
    h = mx(h, M * aro_m(r, 117, 1.8))
    # cuerpo enroscado: empieza fino en la cola y engorda hasta el cuello
    a0 = -PI / 2 + 0.42                           # donde está la boca
    s = ((th - a0) % (2 * PI)) / (2 * PI)         # 0 cola (en la boca) .. 1 cuello
    Rc = 84.0
    gro = 1.2 + 10.5 * np.clip(s / 0.9, 0, 1) ** 0.75
    cuerpo = (np.abs(r - Rc) < gro) & (s < 0.93)
    h = mx(h, F * cuerpo)
    h = mx(h, A * contorno(cuerpo, 2))
    # escamas: arcos cortos sobre el lomo, y vientre con rayas
    k = 46
    cel = (s * k) % 1.0
    esc = cuerpo & (np.abs((r - Rc) - gro * (0.9 - 1.5 * cel)) < 0.9) & (r > Rc - gro * 0.2) & (s > 0.12)
    h = mx(h, M * esc)
    vie = cuerpo & (np.abs(r - (Rc - gro * 0.45)) < 0.8) & (s > 0.1)
    h = mx(h, M * vie)
    # púas del lomo por fuera
    pc = ((s * 30) % 1.0)
    alto = (3 + 9 * np.clip(s, 0, 1)) * (s > 0.08) * (s < 0.9)
    pua = (r > Rc + gro - 1) & (r < Rc + gro + alto * (1 - np.abs(pc - 0.5) * 2))
    h = mx(h, A * pua)
    # cabeza: muerde la punta de la cola
    ah = a0 - 0.26
    hx, hy = np.cos(ah) * Rc, np.sin(ah) * Rc
    U, V = loc(X, Y, hx, hy, ah + PI / 2)          # U hacia adelante (sentido del cuerpo), V hacia afuera
    V = -V
    cab = ((U / 21.0) ** 2 + (V / 12.5) ** 2 < 1) & (U > -21)
    hoc = (U > 6) & (U < 27) & (np.abs(V) < 11.5 - (U - 6) * 0.3)
    boca = (U > 9) & (np.abs(V + 1.0) < (U - 9) * 0.3)
    cabeza = (cab | hoc) & ~boca
    h = np.where(cabeza, F, h)
    h = mx(h, A * contorno(cabeza, 2))
    h = mx(h, A * (np.hypot(U - 4, V - 5.5) < 2.8))                       # ojo
    h = mx(h, A * (linea(U, V, -12, 9, -27, 20, 2.6) | linea(U, V, -6, 10.5, -17, 24, 2.2)))   # cuernos
    h = mx(h, M * linea(U, V, -14, -9, -25, -15, 2.0))                    # barba
    h = mx(h, A * ((U > 14) & (U < 25) & (((U - 14) % 4) < 1.6) & (np.abs(np.abs(V + 1.0) - (U - 9) * 0.3 - 1.2) < 1.3)))  # dientes
    # centro: tres garras en remolino y aro
    h = mx(h, M * aro_m(r, 58, 1.6))
    u3, v3 = pliega(X, Y, 3, giro=0.3)
    for i in range(3):
        a = 2 * PI * i / 3 + 0.3
        cx, cy = np.cos(a) * 20, np.sin(a) * 20
        d1 = np.hypot(X - cx, Y - cy)
        d2 = np.hypot(X - np.cos(a + 0.5) * 30, Y - np.sin(a + 0.5) * 30)
        gar = (d1 < 26) & (d2 > 25) & (r < 50)
        h = mx(h, A * contorno(gar, 2))
        h = mx(h, F * gar)
    h = mx(h, A * (r < 5))
    u12, v12 = pliega(X, Y, 12, giro=0)
    h = mx(h, M * (np.hypot(u12 - 104, v12) < 2.6))
    return acaba_sello(h)


# ------------------------------------------------------------ Fuego
@fx("FxSelloFuego", "grande", familia="Fuego")
def sello_fuego():
    X, Y, r, th, h = base()
    # corona de llamas: lenguas inclinadas que hacen la orilla (sin aro de afuera)
    N = 12
    for i in range(N):
        a = 2 * PI * i / N
        grande = i % 2 == 0
        L = 34 if grande else 24
        U, V = loc(X, Y, np.cos(a) * 82, np.sin(a) * 82, a)
        s = np.clip(U / L, 0, 1)
        Vc = V - 15.0 * s ** 1.8 + 5.0 * np.sin(s * PI)                     # se doblan todas al mismo lado
        hw = (13.0 if grande else 9.5) * (1 - s) ** 0.85 * np.clip(0.55 + s * 3.0, 0, 1)
        ll = (U > -2) & (U < L) & (np.abs(Vc) < hw)
        h = np.where(ll, F, h)
        h = mx(h, A * contorno(ll, 2))
        if grande:
            l2 = (U > 2) & (U < L * 0.6) & (np.abs(Vc + 1) < hw * 0.42)
            h = mx(h, M * contorno(l2, 1))
    h = mx(h, A * aro_m(r, 80, 3.0))
    h = mx(h, M * aro_m(r, 72, 1.6))
    # triángulo grande hacia arriba y otro fino invertido
    def tri(R, giro):
        u, v = pliega(X, Y, 3, giro=giro)
        return u < R * 0.5
    t1 = tri(70, -PI / 2 + PI / 3 * 0 + PI) & (r < 72)
    h = mx(h, A * contorno(tri(69, PI / 2 + PI / 3), 3))
    h = mx(h, M * contorno(tri(69, -PI / 2 + PI / 3) , 1))
    # triangulitos macizos en las puntas del invertido
    u3, v3 = pliega(X, Y, 3, giro=PI / 2)
    h = mx(h, A * ((u3 > 44) & (u3 < 58) & (v3 < (58 - u3) * 0.6)))
    # centro: gota de fuego con corazón
    U, V = X, -(Y - 12)
    s = np.clip(U * 0 + V / 34.0, 0, 1)
    gota = (V > -9) & (V < 34) & (np.abs(X - 3.0 * np.sin(s * 3.0)) < 12.5 * np.sin(PI * (0.3 + 0.7 * s)) ** 1.1 * (1 - s) ** 0.3)
    gota |= np.hypot(X, Y - 12) < 12.2
    h = np.where(gota, F, h)
    h = mx(h, A * contorno(gota, 2))
    h = mx(h, A * (np.hypot(X, Y - 13) < 4.5))
    return acaba_sello(h)


# ------------------------------------------------------------ Rayo
@fx("FxSelloRayo", "grande", familia="Rayo")
def sello_rayo():
    X, Y, r, th, h = base()
    # relámpago mayor: baja en diagonal de arriba-derecha a abajo-izquierda
    pts = [(62, -112), (18, -52), (44, -44), (-6, 6), (22, 14), (-58, 112)]
    d = np.full(X.shape, 1e9)
    t_all = np.zeros(X.shape)
    for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        dd, tt = dist_tramo(X, Y, a[0], a[1], b[0], b[1])
        t_all = np.where(dd < d, (i + tt) / 5.0, t_all)
        d = np.minimum(d, dd)
    gro = 7.5 * np.sin(PI * np.clip(t_all, 0.02, 0.98)) ** 0.5 + 1.5
    rayo = (d < gro) & (r < 119)
    cerca = d < gro + 6.5
    # aros partidos: cada mitad queda corrida
    lado = (X * 0.86 + Y * 0.5) > 0
    for sx, sy, m in ((4, 2, lado), (-4, -2, ~lado)):
        r2 = np.hypot(X - sx, Y - sy)
        u12, v12 = pliega(X - sx, Y - sy, 12, giro=0.2)
        u6, v6 = pliega(X - sx, Y - sy, 24, giro=0.2)
        p = np.zeros(X.shape)
        p = mx(p, A * aro_m(r2, 112, 3.0))
        p = mx(p, M * (aro_m(r2, 101, 1.6) & (v6 > 3.5)))
        p = mx(p, A * aro_m(r2, 64, 2.4))
        # galones (puntas de flecha) entre aros
        gal = (np.abs((u12 - 76) + v12 * 0.9) < 1.3) & (v12 < 9)
        p = mx(p, M * gal)
        gal2 = (np.abs((u12 - 86) + v12 * 0.9) < 1.3) & (v12 < 9)
        p = mx(p, M * gal2)
        p = mx(p, M * aro_m(r2, 34, 1.6))
        u4, v4 = pliega(X - sx, Y - sy, 8, giro=0.2)
        p = mx(p, A * ((u4 > 40) & (u4 < 58) & (v4 < (58 - u4) * 0.3)))
        h = np.where(m & ~cerca, p, h)
    h = mx(h, A * rayo)
    # ramas del relámpago
    for a, b, c in (((18, -52), (-22, -70), (-34, -96)), ((-6, 6), (-44, -4), (-70, 12)), ((22, 14), (56, 40), (60, 70)),
                    ((44, -44), (78, -30), (96, -44))):
        for p0, p1, w in ((a, b, 3.4), (b, c, 2.0)):
            dd, tt = dist_tramo(X, Y, p0[0], p0[1], p1[0], p1[1])
            h = np.where(dd < w + 3.5, np.where(dd < w * (1 - 0.4 * tt), A, 0), h)
    return acaba_sello(h)


# ------------------------------------------------------------ Runas
@fx("FxSelloRunas", "grande", familia="Runas")
def sello_runas():
    X, Y, r, th, h = base()
    h = mx(h, A * aro_m(r, 117, 2.8))
    h = mx(h, A * aro_m(r, 90, 2.2))
    h = mx(h, M * aro_m(r, 60, 1.6))
    h = mx(h, A * aro_m(r, 34, 2.2))
    # rueda de afuera: 12 losas con su símbolo, separadas por rayos
    u12, v12 = pliega(X, Y, 12, giro=PI / 12)
    h = mx(h, M * ((v12 < 0.9) & (u12 > 91) & (u12 < 116)))
    for i in range(12):
        a = 2 * PI * i / 12
        U, V = loc(X, Y, np.cos(a) * 103.5, np.sin(a) * 103.5, a + PI / 2)
        h = mx(h, glifo(U, V, GLIFOS[(i * 5 + 1) % 16], 1.7, 0.46) * ((np.abs(U) < 14) & (np.abs(V) < 12)))
    # rueda de adentro: 6 losas más grandes, giradas media losa
    u6, v6 = pliega(X, Y, 6, giro=0)
    h = mx(h, M * ((v6 < 0.9) & (u6 > 61) & (u6 < 89)))
    for i in range(6):
        a = 2 * PI * (i + 0.5) / 6
        U, V = loc(X, Y, np.cos(a) * 75, np.sin(a) * 75, a + PI / 2)
        h = mx(h, glifo(U, V, GLIFOS[(i * 3 + 2) % 16], 2.0, 0.56) * ((np.abs(U) < 16) & (np.abs(V) < 13)))
    # puntos de remache entre ruedas y picos hacia adentro
    h = mx(h, A * (np.hypot(u12 - 90, v12) < 3.4))
    u6b, v6b = pliega(X, Y, 6, giro=PI / 6)
    h = mx(h, A * ((u6b > 38) & (u6b < 54) & (v6b < (54 - u6b) * 0.42)))
    # centro: greca cuadrada
    h = mx(h, glifo(X, Y, GLIFOS[2], 2.6, 1.25))
    return acaba_sello(h)


# ------------------------------------------------------------ Maldición
def _escarabajo_m(U, V):
    """Escarabajo chico de sello: U hacia la cabeza, V de lado."""
    av = np.abs(V)
    cu = ((U + 3) / 11.0) ** 2 + (V / 8.5) ** 2 < 1
    to = ((U - 9) / 4.5) ** 2 + (V / 7.0) ** 2 < 1
    ca = ((U - 14.5) / 3.0) ** 2 + (V / 3.6) ** 2 < 1
    pat = linea(U, av, 9, 6, 14, 12, 1.8) | linea(U, av, 14, 12, 19, 12, 1.8) | \
        linea(U, av, 2, 8, 2, 14, 1.8) | linea(U, av, 2, 14, -3, 16, 1.8) | \
        linea(U, av, -6, 7, -11, 12, 1.8) | linea(U, av, -11, 12, -16, 12, 1.8)
    return cu, to, ca, pat


@fx("FxSelloMaldicion", "grande", familia="Maldicion")
def sello_maldicion():
    X, Y, r, th, h = base()
    ax = np.abs(X)
    h = mx(h, A * aro_m(r, 117, 2.6))
    h = mx(h, M * aro_m(r, 109, 1.4))
    # serrucho hacia adentro
    u30, v30 = pliega(X, Y, 30, giro=0)
    h = mx(h, M * ((u30 > 101) & (u30 < 109) & (v30 < (u30 - 101) * 0.75)))
    # ojo: párpado grueso arriba, fino abajo, ceja aparte
    oy = -4.0
    arr = np.hypot(X, Y - oy - 34) < 60
    aba = np.hypot(X, Y - oy + 44) < 66
    ojo = arr & aba
    h = mx(h, A * (contorno(ojo, 4) & (Y < oy + 2)))
    h = mx(h, A * (contorno(ojo, 2) & (Y >= oy + 2)))
    h = mx(h, A * (aro_m(np.hypot(X, Y - oy - 40), 78, 3.4) & (Y < oy - 22) & (ax < 54)))     # ceja
    # pupila: rombo vertical con brasa
    pu = (ax * 1.0 + np.abs(Y - oy - 1) * 0.5) < 9.5
    h = mx(h, A * aro_m(np.hypot(X, Y - oy - 1), 15.5, 2.4) * ojo)
    h = mx(h, A * pu)
    h = np.where((ax + np.abs(Y - oy - 1) * 0.5) < 3.2, 0, h)
    # lo que cuelga del ojo: tres lágrimas rectas de distinto largo con remate
    for xx, y1, rem in ((0, 62, 4.0), (-22, 48, 3.0), (22, 48, 3.0)):
        y0 = oy + 24 - abs(xx) * 0.22
        h = mx(h, A * ((np.abs(X - xx) < 1.4) & (Y > y0) & (Y < y1)))
        h = mx(h, A * ((np.abs(X - xx) + np.abs(Y - y1 - rem)) < rem + 0.5))
    # colas del ojo hacia los lados, en gancho
    for sx in (-1, 1):
        h = mx(h, A * ((np.abs(Y - oy - 1) < 1.4) & (X * sx > 50) & (X * sx < 70)))
        h = mx(h, A * arco_m(X * sx, Y, 70, oy + 9, 8, 270, 90 + 360, 2.6))
    # tres escarabajos alrededor, mirando hacia afuera
    for a in (-PI / 2, PI / 2 + 0.95, PI / 2 - 0.95):
        cx, cy = np.cos(a) * 84, np.sin(a) * 84
        U, V = loc(X, Y, cx, cy, a)
        cu, to, ca, pat = _escarabajo_m(U, V)
        borra = ((U + 2) / 16.0) ** 2 + (V / 13.0) ** 2 < 1
        h = np.where(borra, 0, h)
        h = mx(h, M * pat)
        h = np.where(cu | to | ca, F, h)
        h = mx(h, A * (contorno(cu, 2) | contorno(to, 2) | ca))
        h = mx(h, M * (cu & (np.abs(V) < 0.9) & (U < 4)))
    # puntos entre escarabajos
    for a in (PI / 2, -PI / 2 + 1.05, -PI / 2 - 1.05):
        for da in (-0.14, 0, 0.14):
            h = mx(h, M * (np.hypot(X - np.cos(a + da) * 92, Y - np.sin(a + da) * 92) < (3.4 if da == 0 else 2.2)))
    return acaba_sello(h)


# ------------------------------------------------------------ Sombra
@fx("FxSelloSombra", "grande", familia="Sombra")
def sello_sombra():
    X, Y, r, th, h = base()
    # tentáculos que salen del eclipse y se enroscan; largos y cortos
    N = 10
    for i in range(N):
        a = 2 * PI * i / N + 0.2
        largo = 70 if i % 2 == 0 else 46
        s = np.clip((r - 42) / largo, 0, 1)
        curva = (0.42 if i % 2 == 0 else 0.3) * np.sin(s * PI * 1.35) + 0.25 * s * s
        da = ((th - a - curva + PI) % (2 * PI)) - PI
        anc = (8.5 if i % 2 == 0 else 6.5) * (1 - s) ** 0.8 + 1.0
        ten = (r > 40) & (s < 1) & (np.abs(da) * r < anc)
        h = np.where(ten, F, h)
        h = mx(h, A * contorno(ten, 2))
        # ventosas: puntitos por un lado
        if i % 2 == 0:
            for q in (0.2, 0.38, 0.56):
                rq = 42 + largo * q
                cq = 0.42 * np.sin(q * PI * 1.35) + 0.25 * q * q
                h = mx(h, M * (np.hypot(X - np.cos(a + cq) * rq, Y - np.sin(a + cq) * rq) < 2.0))
    # eclipse: disco vacío con corona fina y media luna de luz corrida
    h = np.where(r < 41, 0, h)
    h = mx(h, A * aro_m(r, 40, 3.0))
    creciente = (r < 37) & (np.hypot(X - 7, Y + 5) > 33)
    h = mx(h, M * contorno(creciente, 1))
    h = mx(h, F * creciente)
    h = mx(h, M * aro_m(r, 30, 1.2) * ~creciente * (X > -10))
    # ojo rasgado en lo oscuro
    oj = (np.hypot(X - 3, Y - 15) < 25) & (np.hypot(X - 3, Y + 19) < 25)
    h = mx(h, A * contorno(oj, 1))
    h = mx(h, A * ((np.abs(X - 3) < 1.3) & (np.abs(Y + 2) < 5)))
    # aro de afuera roto, en rayas, con colmillos hacia adentro
    u20, v20 = pliega(X, Y, 20, giro=0.2 + PI / 20)
    h = mx(h, M * (aro_m(r, 116, 2.2) & (v20 < 11)))
    h = mx(h, A * ((u20 > 104) & (u20 < 115) & (v20 < (u20 - 104) * 0.32)))
    return acaba_sello(h)


# ------------------------------------------------------------ Cosmos
@fx("FxSelloCosmos", "grande", familia="Cosmos")
def sello_cosmos():
    X, Y, r, th, h = base()
    h = mx(h, A * aro_m(r, 117, 2.4))
    u60, v60 = pliega(X, Y, 60, giro=0)
    u12, v12 = pliega(X, Y, 12, giro=0)
    h = mx(h, M * ((v60 < 0.8) & (u60 > 110) & (u60 < 116)))
    h = mx(h, A * ((v12 < 1.2) & (u12 > 105) & (u12 < 116)))
    # órbitas: una rayada, una entera, una de puntos
    u36, v36 = pliega(X, Y, 36, giro=0.1)
    h = mx(h, M * (aro_m(r, 96, 1.6) & (v36 < 5.5)))
    h = mx(h, A * aro_m(r, 70, 1.8))
    u48, v48 = pliega(X, Y, 24, giro=0)
    h = mx(h, M * (np.hypot(u48 - 44, v48) < 1.6))
    # órbita inclinada (elipse) que cruza todo
    Xe, Ye = gira(X, Y, -0.5)
    el = np.hypot(Xe / 100.0, Ye / 36.0)
    h = mx(h, M * (np.abs(el - 1) < 0.022 + 0.02 * np.abs(Ye) / 36.0))
    # sol del centro: estrella de ocho puntas
    u8, v8 = pliega(X, Y, 4, giro=0)
    u8b, v8b = pliega(X, Y, 4, giro=PI / 4)
    est = (v8 < 6.5 * np.clip(1 - u8 / 30.0, 0, 1) ** 1.5 + 0.0) & (u8 < 30)
    est2 = (v8b < 5.0 * np.clip(1 - u8b / 19.0, 0, 1) ** 1.3) & (u8b < 19)
    h = mx(h, A * (est | est2 | (r < 7)))
    h = mx(h, M * aro_m(r, 24, 1.4) * ~est)
    # planetas sobre las órbitas
    def planeta(a, R, tam, anillo=False, luna=False):
        cx, cy = np.cos(a) * R, np.sin(a) * R
        d = np.hypot(X - cx, Y - cy)
        hh = np.where(d < tam + 3.5, 0, h)
        hh = mx(hh, A * (d < tam))
        if tam > 6:
            hh = np.where((d < tam - 2.4) & (np.hypot(X - cx - 2, Y - cy - 2) < tam - 2.2), F, hh)
        if anillo:
            U, V = gira(X - cx, Y - cy, 0.5)
            e = np.hypot(U / (tam + 8.0), V / 3.6)
            hh = mx(hh, A * ((np.abs(e - 1) < 0.16) & ~((d < tam) & (V < 0))))
        if luna:
            hh = mx(hh, M * (np.hypot(X - cx - tam - 6, Y - cy + tam) < 2.6))
        return hh
    h = planeta(-0.9, 70, 9.5, anillo=True)
    h = planeta(2.5, 70, 6.0, luna=True)
    h = planeta(0.9, 96, 7.5)
    h = planeta(-2.4, 96, 4.5)
    h = planeta(4.4, 44, 4.0)
    # constelaciones: estrellas unidas por hilos
    for pts in (((-48, -76), (-30, -84), (-14, -78), (-20, -62), (-38, -58), (-48, -76)),
                ((34, 62), (52, 50), (60, 30), (78, 34)), ((-84, 22), (-74, 40), (-56, 46), (-52, 64))):
        for a, b in zip(pts[:-1], pts[1:]):
            h = mx(h, M * linea(X, Y, a[0], a[1], b[0], b[1], 1.3))
        for j, p in enumerate(pts):
            d1 = np.abs(X - p[0]) + np.abs(Y - p[1])
            h = np.where(d1 < 5.5, 0, h)
            h = mx(h, A * (d1 < (4.2 if j % 2 == 0 else 3.0)))
    # destellos de cuatro puntas
    for cx, cy, L in ((58, -66, 10), (-70, -32, 7), (8, 86, 8)):
        dx, dy = np.abs(X - cx), np.abs(Y - cy)
        h = mx(h, A * ((np.minimum(dx, dy) < 2.2 * np.clip(1 - np.maximum(dx, dy) / L, 0, 1) ** 2 + 0.7) & (np.maximum(dx, dy) < L)))
    return acaba_sello(h)
