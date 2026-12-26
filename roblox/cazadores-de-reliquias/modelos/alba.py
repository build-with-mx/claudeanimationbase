"""Alba, la Espada Viviente: espada legendaria que flota con la punta hacia abajo. Hoja de acero marfil, guarda de alas de oro
con un ojo vivo, puño de cuero azul noche, pomo con un sol. 25 studs de alto (200 cubitos). Tipo: JefeAlba."""
import math
import sys
import numpy as np
from taller import *

E = 8
# ── alturas (cubitos, piso = 0) ──
Y_PUNTA, Y_AFILA = 8, 50           # punta de la hoja y donde acaba de afilarse
G0, G1 = 118, 162                  # guarda (el escudo del ojo)
OJO = (0, 140)                     # centro del ojo
SOL = (0, 193)                     # centro del sol del pomo
HOMBRO = (34, 150, 0)              # donde giran las alas

# ── materiales ──
material("marfil", Material(["#2B2646", "#463F63", "#685F7C", "#8D8494", "#B0A6A8", "#CEC4B8", "#E2D9C8", "#EFE8D8", "#F9F4E6", "#FFFDF5"], 6, 0.3, 0.42, 0.3, 1.15))
material("oroAlba", Material(["#4A2A0C", "#77490F", "#A67318", "#CC9926", "#E9BA42", "#F7D263", "#FFE588", "#FFF2B6", "#FFFBE0"], 4, 0.25, 0.45, 0.5, 1.1))
material("cuero", Material(["#04061A", "#080D2C", "#0F1742", "#18235A", "#243274", "#344690", "#4C60AE", "#6C80C8"], 2, 0.0, 0.8, 0.5, 0.9))
material("roca", Material(["#131217", "#201F26", "#302F37", "#44434B", "#5A5960", "#737177", "#8D8B8E", "#A8A5A6", "#C3BFBC", "#DAD5CE"], 4))
material("aceroViejo", Material(["#131419", "#22242A", "#35383F", "#4B4F57", "#646970", "#80858A", "#9EA2A4", "#BDC0BE"], 3, 0.25, 0.55, 0.7, 1.1))
material("oxido", Material(["#21110A", "#3B1D0F", "#5A2E17", "#7E4320", "#A25B2A", "#BF793C", "#D49A5A"], 3, 0.0, 0.95, 1.0, 0.8))
material("rocaViva", Material(["#17161C", "#25232B", "#38343E", "#54424E", "#825466", "#C0708A", "#FF9FB4"], 2))
material("cueroViejo", Material(["#120C0A", "#22160F", "#352217", "#4A3020", "#60402B", "#775238", "#8E6648"], 3, 0.0, 0.9, 0.6, 0.9))
material("espectro", Material(["#23224A", "#3A3B6E", "#585B94", "#7B7FB6", "#9DA2D2", "#BCC1E6", "#D9DDF4", "#F2F4FD"], 4, 0.3, 0.4, 0.35, 1.1))
material("rosa", Material(luz="#FF8FA3", derrame=2, fuerza=0.42))
material("alba", Material(luz="#FFC27A", derrame=3, fuerza=0.4))


# ── ayudas: todo en coordenadas del modelo ──
def ejes(L):
    """Centros de los cubitos (x, y, z) en coordenadas del modelo."""
    return np.meshgrid(*[np.arange(n) + 0.5 + o for n, o in zip(L.m.shape, L.origen)], indexing="ij", sparse=True)


def pon(L, si, mat, tono=0.0):
    si = np.array(np.broadcast_to(si, L.m.shape))
    if mat is None:
        L.m[si] = AIRE
    else:
        L.m[si], L.t[si] = NUM[mat], tono
    return si


def matiz(L, si, d):
    si = np.broadcast_to(si, L.m.shape)
    L.t[si] = np.clip(L.t[si] + d, -9, 9)


def caras(L, x0, y0, z0, x1, y1, z1):
    o = L.origen
    return Caras(L, tuple(int(round(v)) for v in (x0 - o[0], y0 - o[1], z0 - o[2], x1 - o[0], y1 - o[1], z1 - o[2])))


def caja(L, x0, y0, z0, x1, y1, z1, mat, tono=0.0, bisel=0, mordidas=0, sem=0, tam=4):
    o = L.origen
    b = tuple(int(round(v)) for v in (x0 - o[0], y0 - o[1], z0 - o[2], x1 - o[0], y1 - o[1], z1 - o[2]))
    C = L.caja(*b, mat, tono)
    if bisel:
        L.bisel(b, bisel)
    if mordidas:
        L.despostillar(b, mordidas, tam, sem)
    return C


def vecinos(si, n=1, ejes_=(0, 1, 2)):
    """Engorda una máscara n cubitos."""
    for _ in range(n):
        q = si.copy()
        for e in ejes_:
            q |= correr(si, e, 1) | correr(si, e, -1)
        si = q
    return si


def borde_v(ax):
    """Orilla de arriba del ojo: una V (ceño)."""
    return np.select([ax < 4.5, ax < 10.5, ax < 16.5, ax < 22.5], [148, 150, 152, 154], 156)


def borde_u(ax):
    """Orilla de abajo del ojo: otra V, más abierta."""
    return np.select([ax < 6.5, ax < 12.5, ax < 17.5, ax < 22.5], [129, 131, 134, 138], 142)


def ancho_hoja(Y):
    hw = 0.5 + 3 * np.ceil((Y - 10 + 1e-6) / 5.0)
    return np.minimum(np.where(Y < 10, 1.5, hw), 24.5)


# ───────────── la espada (hoja, guarda, puño y pomo: una sola pieza rígida) ─────────────
def espada():
    L = Lienzo(89, 208, 46, (-44.5, 4, -25), semilla=21)
    X, Y, Z = ejes(L)
    ax, az = np.abs(X), np.abs(Z)
    # ── hoja: lomo plano, bisel y filo ──
    hw = ancho_hoja(Y)
    d = hw - ax
    ht = np.where(d < 2, 2, np.where(d < 7, 5, 7))
    hoja_ = (d > 0) & (az < ht) & (Y >= Y_PUNTA) & (Y < 142)
    pon(L, hoja_, "marfil")
    matiz(L, hoja_ & (d >= 7), -1.4)                # lomo: más gris, para que el bisel y el filo resalten
    matiz(L, hoja_ & (d >= 7) & (d < 8), -1.8)      # arista entre lomo y bisel
    matiz(L, hoja_ & (d < 7), 0.3)
    matiz(L, hoja_ & (d < 2), 2.2)                  # el filo, casi blanco
    dg = (X + Y) % 47
    matiz(L, hoja_ & (d >= 2) & ((dg < 4) | ((dg >= 7) & (dg < 9))), 1.4)   # destellos en diagonal
    # mordidas del filo
    for y0, y1, s, hondo in ((74, 82, 1, 3), (76, 80, 1, 6), (58, 63, -1, 3), (59, 62, -1, 6), (92, 95, -1, 2), (99, 102, 1, 2), (66, 68, -1, 2), (87, 89, 1, 2), (108, 111, -1, 3)):
        pon(L, hoja_ & (X * s > 0) & (d < hondo) & (Y >= y0) & (Y < y1), None)
    # ── lo que se enciende en la fase 2 (otro lienzo igual): los filos, lenguas de luz y las grietas ──
    G = Lienzo(*L.m.shape, L.origen, semilla=22)
    G.cara, G.alza = np.full(G.m.shape, -1, np.int8), 0.16
    acero = L.m > 0
    orilla_ = ~acero & (correr(acero, 0, 1) | correr(acero, 0, -1) | correr(acero, 1, 1)) & (az < 2) & (Y < 117)
    pon(G, orilla_, "alba")
    for i, y in enumerate(range(12, 108, 8)):               # lenguas de luz que suben pegadas al filo, un lado y luego el otro
        s = 1 if i % 2 else -1
        for j, w in enumerate((4, 4, 3, 3, 2, 2, 1)):
            pon(G, (X * s > hw) & (X * s < hw + 1 + w) & (Y >= y + j) & (Y < y + j + 1) & (az < 1) & ~acero, "rosa")
        if i % 3 == 0:
            pon(G, (X * s > hw + 6) & (X * s < hw + 9) & (Y >= y + 9) & (Y < y + 11) & (az < 1), "rosa")
    # canal central de esmalte azul con su orilla de oro
    cw = np.select([(Y >= 56) & (Y < 112), (Y >= 52) & (Y < 56), (Y >= 48) & (Y < 52)], [7.5, 4.5, 1.5], 0)
    canal = np.array(np.broadcast_to(ax < cw, L.m.shape))
    orilla = (vecinos(canal, 2, (0, 1)) & ~canal) & (az > 5) & (L.m > 0)
    pon(L, orilla, "oroAlba", -0.5)
    pon(L, canal & (az > 5), None)
    pon(L, canal & (az > 4) & (az < 5), "cuero", 0.5)
    C = caras(L, -27.5, Y_PUNTA, -7, 27.5, G0, 7)
    for lado in ("frente", "atras"):
        M, T = C.hoja(lado), C.hoja(lado)
        w, h = C.tam(lado)
        cu, v = w // 2, lambda y: h - 1 - (y - Y_PUNTA)
        if lado == "frente":
            # runas del amanecer, de la guarda a la punta: arco sobre el horizonte, rombo, flechas
            pegar(M, letras("""
..#########..
.###########.
.###.....###.
.###.....###.
.###.....###.
.............
#############
#############
#############"""), cu - 6, v(99))
            rect(M, cu - 1, v(86), 3, 3)
            rombo(M, cu, v(75), 6, 2), rect(M, cu - 1, v(76), 3, 3)
        else:
            cuadros(M, cu - 6, v(99), 13, 3)
            for k in range(3):
                rect(M, cu - 6 + 5 * k, v(82), 3, 6 if k != 1 else 13)
        rect(M, cu - 1, v(65), 3, 3)
        pegar(M, letras("""
###.......###
.###.....###.
..###...###..
...###.###...
....#####....
.....###....."""), cu - 6, v(61))
        for y in (44, 37, 30, 23):  # línea de luz hasta la punta (sólo se ve cuando ya no hay roca)
            rect(T, cu - 1, v(y), 3, 4)
        C.grabar(lado, M, "rosa", 1, ("cuero",))
        C.grabar(lado, T, "rosa", 1, ("marfil",))
    # grietas
    for k, (lado, u, v, du, dv, n) in enumerate((("frente", 6, 36, 1, .5, 20), ("frente", 49, 52, -1, .3, 15), ("frente", 47, 22, -1, .8, 12), ("frente", 6, 62, 1, -.2, 9),
                                                 ("atras", 48, 36, -1, .6, 18), ("atras", 6, 54, 1, .2, 16), ("atras", 8, 20, 1, .9, 12))):
        C.brasa(lado, C.grieta(lado, u, v, du, dv, n, 40 + k, -4), G, ("rosa", "rosa", "alba"), k, sobre=("marfil",))

    # ── guarda: escudo de oro que abraza la hoja, con el ojo ──
    bw = np.select([Y < G0, Y < 122, Y < 126, Y < 130, Y < 134, Y < 138, Y < 144, Y < 156, Y < G1], [0, 12.5, 16.5, 20.5, 24.5, 27.5, 30.5, 32.5, 29.5], 0)
    zf, zb = np.where(ax < 24.5, -18, -15), np.where(ax < 24.5, 12, 10)
    pon(L, (ax < bw) & (Z > zf) & (Z < zb), "oroAlba")
    lw = np.select([(Y >= 112) & (Y < G0), (Y >= 107) & (Y < 112), (Y >= 103) & (Y < 107)], [8.5, 5.5, 2.5], 0)   # lengüeta que baja sobre la hoja
    pon(L, (ax < lw) & (az >= 7) & (az < 10), "oroAlba", 0.5)
    V, U = borde_v(ax), borde_u(ax)
    pon(L, (ax < 22.5) & (Y >= U) & (Y < V) & (Z > -18) & (Z < -16), None)            # la abertura
    pon(L, (ax < 22.5) & (Y >= U - 1) & (Y < U) & (Z > -18) & (Z < -17), None)        # repisa en declive
    camara = pon(L, (ax < 23.5) & (Y >= U - 6) & (Y < np.minimum(V + 6, 160)) & (Z > -16) & (Z < -11), None)
    pon(L, vecinos(camara) & (L.m == NUM["oroAlba"]), "cuero", -1)
    # ceño: barra en V que sobresale, con las puntas levantadas como cuernos
    Vb = np.select([ax < 4.5, ax < 10.5, ax < 16.5, ax < 22.5, ax < 29.5], [149, 151, 153, 155, 157], 999)
    pon(L, (Y >= Vb) & (Y < Vb + 5) & (Z > -21) & (Z < np.where(ax < 22.5, -18, -13)), "oroAlba", 1)
    pon(L, (ax > 26.5) & (ax < 31.5) & (Y >= 160) & (Y < 166) & (Z > -21) & (Z < -13), "oroAlba", 1)
    pon(L, (ax > 28.5) & (ax < 32.5) & (Y >= 164) & (Y < 169) & (Z > -20) & (Z < -14), "oroAlba", 1.5)
    # espalda: tablero de esmalte azul con el sol naciente
    panel = (ax < 19.5) & (Y >= 132) & (Y < 156)
    pon(L, panel & (Z > 11) & (Z < 12), None)
    fondo = pon(L, panel & (Z > 10) & (Z < 11), "cuero")
    y0 = 140                                                    # el horizonte
    L.t = np.where(fondo, np.clip((146 - Y) / 5, -0.6, 2.2), L.t).astype(L.t.dtype)      # el cielo clarea hacia el horizonte
    dx, dy = X, Y - y0
    r, a = np.hypot(dx, dy), np.degrees(np.arctan2(dx, np.maximum(dy, 0.01)))
    k = np.round(a / 18)                                        # nueve rayos delgados, uno largo y uno corto
    lejos = np.where(k % 2 == 0, 16, 12.5)
    rayo = (np.abs(np.sin(np.radians(a - 18 * k)) * r) < 0.62) & (r > 8.6) & (r < lejos) & (np.abs(k) <= 4) & (dy > 0) & (ax < 16.5) & (Y < 153)
    pon(L, fondo & rayo, "oroAlba", 0.6)
    for y, tramos in ((137.5, ((-15, -4), (-1, 7), (10, 14))), (135.5, ((-11, -7), (-4, 3), (6, 12)))):      # el reflejo, en rayas rotas
        for x0, x1 in tramos:
            pon(L, fondo & (Y == y) & (X >= x0) & (X <= x1), "oroAlba", -0.8)
    marco_ = panel & ((ax > 17.5) & (ax < 18.5) | (Y == 133.5) | (Y == 154.5)) & (ax < 18.5) & (Y > 133) & (Y < 155)
    pon(L, marco_ & (Z > 10) & (Z < 11), "oroAlba", -1.2)
    pon(L, panel & (Z > 10) & (Z < 12) & (dy > 0) & (r > 5.4) & (r <= 7.6), "oroAlba", 1.2)                   # el sol, realzado: aro de oro y centro encendido
    pon(L, panel & (Z > 10) & (Z < 12) & (Y == y0 - 0.5) & (ax < 16.5), "oroAlba", 1.0)
    pon(L, fondo & (dy > 0) & (r <= 5.4), "alba")
    # hombros: discos donde giran las alas
    for s in (1, -1):
        r2 = (X - s * HOMBRO[0]) ** 2 + (Y - HOMBRO[1]) ** 2
        pon(L, (r2 <= 8.5 ** 2) & (az < 7), "oroAlba", 0.5)

    # ── puño y pomo ──
    pon(L, (ax < 14.5) & (Z > -10) & (Z < 8) & (Y >= G1) & (Y < 166), "oroAlba")
    pon(L, (ax < 10.5) & (az < 8) & (Y >= 166) & (Y < 168), "oroAlba", 1)
    pu = pon(L, (ax < 7.5) & (az < 6) & (Y >= 168) & (Y < 180), "cuero")
    banda = np.floor((2 * Y + X + Z) / 6) % 2
    matiz(L, pu & (banda > 0), 1.2)
    pon(L, pu & (np.floor(2 * Y + X + Z) % 12 == 0) & ((ax > 6.5) | (az > 5)), "oroAlba", -1)
    pon(L, (ax < 10.5) & (az < 8) & (Y >= 180) & (Y < 182), "oroAlba", 1)
    pon(L, (ax < 5.5) & (az < 4) & (Y >= 182) & (Y < 185), "oroAlba", -0.5)
    dy = np.abs(Y - SOL[1])
    sol = (ax < 8.5) & (dy < 9) & ~((ax > 5.5) & (dy > 6)) & (az < 5)
    pon(L, sol, "oroAlba", 0.5)
    matiz(L, sol & (np.maximum(ax, dy + 0.5) == 6) & (az > 4), -2.5)
    gema = (ax + dy <= 3.5)
    pon(L, gema & (az > 4) & (az < 5), None)
    pon(L, gema & (az > 3) & (az < 4), "alba")
    return L, G


def ojo():
    """El ojo: iris (rosa por fuera, naranja por dentro) y pupila rasgada con el centro al blanco. Y los párpados de metal."""
    sale = []
    L = Lienzo(23, 23, 1, (-11.5, OJO[1] - 11.5, -12), semilla=32)
    X, Y, Z = ejes(L)
    r = np.hypot(X, Y - OJO[1])
    pon(L, r <= 10.4, "rosa")
    pon(L, r <= 6.4, "alba")
    sale.append(("Iris", "Espada", L, (0, OJO[1], -11.5)))
    L = Lienzo(15, 21, 1, (-7.5, OJO[1] - 10.5, -13), semilla=33)
    X, Y, Z = ejes(L)
    ax, ay = np.abs(X), np.abs(Y - OJO[1])
    pon(L, np.hypot(X, Y - OJO[1]) <= 3.4, "blanco")
    pon(L, ((ax <= 2) & (ay <= 3)) | ((ax <= 1) & (ay <= 6)) | ((ax == 0) & (ay <= 9)), "cuero", -2)
    pon(L, (X >= 4) & (X <= 6) & (Y >= OJO[1] + 4) & (Y <= OJO[1] + 6), "blanco")
    pon(L, (X >= -6) & (X <= -5) & (Y >= OJO[1] - 6) & (Y <= OJO[1] - 5), "blanco")
    sale.append(("Pupila", "Iris", L, (0, OJO[1], -12.5)))
    # párpados: tres láminas en V que bajan una tras otra, y una que sube
    for k in range(3):
        L = Lienzo(47, 16, 1, (-23.5, 146, -16 + k), semilla=34 + k)
        X, Y, Z = ejes(L)
        ax = np.abs(X)
        V = borde_v(ax) - (1 if k == 0 else 0)
        si = (ax < 22.9) & (Y >= V) & (Y < V + 6)
        pon(L, si, "oroAlba", (0.6, 0, -0.6)[k])
        pon(L, si & (Y < V + 1), "cuero", -1)
        matiz(L, si & (Y >= V + 3) & (Y < V + 4), -2)
        sale.append((f"Parpado{k + 1}", "Espada", L, (0, 154, -15.5 + k)))
    L = Lienzo(47, 22, 1, (-23.5, 122, -15), semilla=38)
    X, Y, Z = ejes(L)
    ax = np.abs(X)
    U = borde_u(ax)
    si = (ax < 22.9) & (Y >= U - 5) & (Y < U)
    pon(L, si, "oroAlba")
    pon(L, si & (Y >= U - 1), "cuero", -1)
    sale.append(("ParpadoBajo", "Espada", L, (0, 128, -14.5)))
    return sale


def rayos():
    """Los rayos del sol del pomo: giran despacio."""
    L = Lienzo(37, 37, 4, (-18.5, SOL[1] - 18.5, -2), semilla=39)
    X, Y, Z = ejes(L)
    ax, ay = np.abs(X), np.abs(Y - SOL[1])
    for a, b in ((ax, ay), (ay, ax)):
        pon(L, (a <= 2) & (b >= 11) & (b <= 15), "oroAlba", 0.5)
        pon(L, (a <= 1) & (b >= 16) & (b <= 17), "oroAlba", 1)
    pon(L, (np.abs(ax - 10) <= 1.5) & (np.abs(ay - 10) <= 1.5), "oroAlba")
    pon(L, (np.abs(ax - 12.5) <= 1) & (np.abs(ay - 12.5) <= 1), "oroAlba", 1)
    return L


def pluma(largo, ancho=11, sem=0):
    """Pluma de oro: nace en (0, 0, 0) y apunta hacia +Y. Punta en escalones, cañón levantado y barbas en V."""
    L = Lienzo(ancho + 2, largo + 6, 4, (-(ancho + 2) / 2, -5, -2), semilla=sem)
    X, Y, Z = ejes(L)
    ax, hw, q = np.abs(X), (ancho - 1) / 2, largo - Y
    w = np.select([Y < 0, q < 2, q < 5, q < 9, q < 13], [2, 0, 1, hw - 2, hw - 1], hw)
    si = pon(L, (ax <= w) & (Y < largo) & (Z > -1) & (Z < 1), "oroAlba", -0.4)
    matiz(L, si & (((Y - ax) % 8) < 2) & (ax > 1), -1.3)
    matiz(L, si & (Y < 8), -1)
    pon(L, si & (ax == w) & (((Y - ax) % 8) < 1) & (Y > 6) & (q > 13), None)
    pon(L, (ax <= 1) & (Y >= -2) & (q > 6) & (Z > -2) & (Z < -1), "oroAlba", 1)
    matiz(L, si & (ax == 0) & (Z > 0), -2.5)
    return L


# de dónde nace cada pluma (x, y), cuánto se abre desde la vertical y qué tan larga es
PLUMAS = [(40, 151, 4, 36), (47, 154, 16, 46), (54, 156, 30, 52), (61, 156, 46, 52), (66, 153, 64, 44), (66, 147, 84, 34), (58, 143, 108, 28), (48, 141, 130, 22)]


def ala():
    """Ala derecha (la izquierda es la misma, volteada): hombro de oro y ocho plumas en abanico."""
    sale = []
    L = Lienzo(52, 30, 14, (25.5, 135, -7), semilla=41)
    X, Y, Z = ejes(L)
    dx, dy = np.abs(X - 51), np.abs(Y - 149.5)
    si = (dx < 21.5) & (dy < 10.5) & ~((dx > 17.5) & (dy > 6.5)) & ~((dx > 19.5) & (dy > 3.5)) & (Z > -6) & (Z < 4)
    pon(L, si, "oroAlba")
    sale.append(("Ala", "Espada", L, HOMBRO, (0, 0, 0), (0, 0, 0)))
    for k, (x, y, a, n) in enumerate(PLUMAS):
        z = (2, 4, 6, 8, 10, 7, 5, 3)[k]
        sale.append((f"Pluma{k + 1}", "Ala", pluma(n, 11, 50 + k), (x, y, z), (x, y, z), (0, 0, -a)))
    return sale


# ───────────── cadenas rotas ─────────────
def eslabon_frente(L, X, Y, Z, x, y, z, tono=0.0):
    """Eslabón visto de frente (9 × 13, 3 de grueso). (x, z) = su centro; y = su orilla de arriba."""
    dx, dy, dz = np.abs(X - x), y - Y, np.abs(Z - z)
    si = (dx < 4.6) & (dy > 0) & (dy < 13) & (dz < 1.6) & ~((dx < 1.6) & (dy > 3) & (dy < 10)) & ~((dx > 3.4) & ((dy < 1) | (dy > 12)))
    return pon(L, si, "aceroViejo", tono)


def eslabon_canto(L, X, Y, Z, x, y, z, tono=0.0, roto=False):
    """Eslabón visto de canto (3 × 14, 9 de fondo). Roto: sólo queda medio gancho."""
    dx, dy, dz = np.abs(X - x), y - Y, np.abs(Z - z)
    si = (dx < 1.6) & (dy > 0) & (dy < 14) & (dz < 4.6) & ~((dz < 1.6) & (dy > 3) & (dy < 11)) & ~((dz > 3.4) & ((dy < 1) | (dy > 13)))
    if roto:
        si = si & ((dy < 7) | ((Z - z > 0) & (dy < 10)))
    return pon(L, si, "aceroViejo", tono)


def oxidar(L, cuanto=0.58, sem=0, sobre=("aceroViejo",), celda=7):
    """Manchas grandes de óxido sobre el acero viejo (pocas y oscuras: que no hagan ruido)."""
    r = ruido3(L.m.shape, celda, L.semilla + 9 + sem) * 0.75 + ruido3(L.m.shape, 3, L.semilla + 10 + sem) * 0.25
    si = np.isin(L.m, [NUM[n] for n in sobre]) & (r > cuanto)
    L.m[si] = NUM["oxido"]
    L.t[si] = np.where(r[si] > cuanto + 0.07, -0.4, -1.2)


def eslabones(roto=False, sem=0):
    """Tramo de cadena que cuelga de (0, 0, 0): un eslabón de frente y otro de canto. El siguiente tramo se cuelga 14 más abajo."""
    L = Lienzo(9, 21, 9, (-4.5, -21, -4.5), semilla=70 + sem)
    X, Y, Z = ejes(L)
    eslabon_frente(L, X, Y, Z, 0, 0, 0)
    eslabon_canto(L, X, Y, Z, 0, -6, 0, -0.5, roto)
    oxidar(L, 0.6, celda=5)
    return L


# ───────────── la roca del pedestal, con su grillete ─────────────
def roca():
    """El pedazo de pedestal que se trajo clavado en la punta: bloques rotos, una greca muerta, grietas que brillan donde entra la hoja
    y la cadena que la tenía presa."""
    L = Lienzo(84, 46, 64, (-44, 0, -35), semilla=61)
    X, Y, Z = ejes(L)
    Cs = []
    for k, b in enumerate(((-33, 28, -25, 33, 38, 23), (-28, 16, -21, 24, 29, 19), (6, 19, -14, 31, 31, 21), (-20, 8, -14, 14, 17, 13), (-9, 3, -8, 8, 9, 7), (-37, 21, -7, -16, 33, 18))):
        Cs.append(caja(L, *b, "roca", (0, -0.6, 0.4, -1, -1.4, 0.2)[k], 2, 12, k, 5))
    A, B = Cs[0], Cs[1]
    # greca muerta en el canto de la losa (cuadritos hundidos) y junta de la losa
    for lado in ("frente", "atras", "der", "izq"):
        w, h = A.tam(lado)
        M = A.hoja(lado)
        for u in range(5, w - 7, 8):
            rect(M, u, 3, 4, 4)
        A.hundir(lado, M, 1)
        A.tono(lado, M, -2.5, -1)
    for k, (C, lado, u, v, du, dv, n) in enumerate(((A, "frente", 14, 1, .6, 1, 9), (A, "frente", 50, 0, -.4, 1, 8), (B, "frente", 12, 2, .8, 1, 11), (B, "frente", 40, 0, -.3, 1, 10), (A, "atras", 20, 0, .5, 1, 9),
                                                    (B, "atras", 30, 1, -.6, 1, 11), (A, "der", 20, 0, .4, 1, 9), (B, "der", 14, 1, .5, 1, 10), (A, "izq", 26, 0, -.4, 1, 9), (Cs[3], "frente", 14, 0, .6, 1, 8))):
        C.grieta(lado, u, v, du, dv, n, 90 + k, -3)
    # grietas con luz: salen de la herida y bajan por el frente y la espalda
    M = A.hoja("arriba")
    trazo(M, [(53, 23), (58, 23), (58, 18), (62, 18), (62, 13), (65, 13)], 2)
    trazo(M, [(11, 23), (7, 23), (7, 29), (3, 29), (3, 34), (0, 34)], 2)
    trazo(M, [(36, 33), (36, 38), (41, 38), (41, 43), (45, 43), (45, 47)], 2)
    trazo(M, [(28, 14), (28, 9), (23, 9), (23, 4), (19, 4), (19, 0)], 2)
    A.grabar("arriba", M, "rosa", 1, ("roca",))
    M = A.hoja("frente")
    trazo(M, [(45, 0), (45, 3), (48, 3), (48, 8)], 2)
    A.grabar("frente", M, "rosa", 1, ("roca",))
    M = A.hoja("atras")
    trazo(M, [(19, 0), (19, 4), (16, 4), (16, 8)], 2)
    A.grabar("atras", M, "rosa", 1, ("roca",))
    # el grillete: argolla clavada en la losa, y la cadena rota que cuelga por el frente
    arg = pon(L, (np.abs(X + 19.5) < 2) & (Y >= 37) & (Y < 42) & (Z > -31) & (Z < -21) & ~((Y < 40) & (Z > -29) & (Z < -23)), "aceroViejo", -0.5)
    eslabon_frente(L, X, Y, Z, -19.5, 40, -28.5)
    eslabon_canto(L, X, Y, Z, -19.5, 34, -28.5, -0.5)
    eslabon_frente(L, X, Y, Z, -19.5, 26, -28.5)
    eslabon_canto(L, X, Y, Z, -19.5, 20, -28.5, -0.5, True)
    # otra argolla atrás, con un solo eslabón
    pon(L, (np.abs(X - 20.5) < 2) & (Y >= 37) & (Y < 42) & (Z > 19) & (Z < 29) & ~((Y < 40) & (Z > 21) & (Z < 27)), "aceroViejo", -0.5)
    eslabon_frente(L, X, Y, Z, 20.5, 40, 26.5)
    eslabon_canto(L, X, Y, Z, 20.5, 34, 26.5, -0.5, True)
    oxidar(L, 0.6, celda=5)
    return L


# ───────────── las seis espadas vencidas ─────────────
VENCIDAS = ("Mandoble", "Cimitarra", "Estoque", "Flamigera", "Hoz", "Rota")


def vencida(k):
    """Espada oxidada de alguien que quiso dominar a Alba (unos 12 studs). Guarda en (0, 0, 0), hoja hacia −Y (punta abajo, como ella).
    Se dibuja en una rejilla 1.25 veces más gruesa que el cubito. Regresa (espada, brillo): el brillo es la luz que se le enciende en la fase 2."""
    S = 1.25
    L = Lienzo(41, 106, 5, (-20.5, -76, -2.5), semilla=100 + k)
    X, Y, Z = [np.broadcast_to(v, L.m.shape) for v in ejes(L)]
    X, Y = X / S, Y / S
    t, ax, az = -Y, np.abs(X), np.abs(Z)
    trozo = np.zeros(L.m.shape, bool)
    if k == 0:    # mandoble: recto y ancho, gavilanes caídos
        hw = np.select([t > 52, t > 50, t > 47, t > 44], [-1, 1, 2.4, 3.7], 5)
        hoja_ = (ax <= hw) & (t > 0) & ~((X >= 2.6) & (t > 17) & (t < 21)) & ~((X <= -3.5) & (t > 31) & (t < 34)) & ~((X >= 3.9) & (t > 21) & (t < 23))
        guarda = ((ax <= 12) & (Y > 0) & (Y < 4)) | ((ax >= 9.5) & (ax <= 12) & (Y > -4) & (Y < 1)) | ((ax <= 3) & (Y > -3) & (Y < 1))
        puno, pomo = (ax <= 1.4) & (Y > 4) & (Y < 16), (ax + np.abs(Y - 19) <= 3.6)
        luz, mg = (ax < 0.8) & (t > 5) & (t < 38), ("oroAlba", -2.0)
    elif k == 1:  # cimitarra: curva, se ensancha hacia la punta
        cx = 0.0042 * t ** 2
        xl, xr = cx - 2.4 + np.clip(t - 40, 0, 99) * 1.3, cx + 2.4 + (t > 16) + (t > 26) * 2 + (t > 34)
        hoja_ = (X >= xl) & (X <= xr) & (t > 0) & (t < 48)
        guarda = ((ax <= 6) & (Y > 0) & (Y < 3)) | ((X >= 5) & (X <= 7) & (Y > 0) & (Y < 13)) | ((X >= 1) & (X <= 7) & (Y > 12) & (Y < 15))
        puno, pomo = (ax <= 1.4) & (Y > 3) & (Y < 13), (X >= -4.4) & (X <= 1.4) & (Y > 12) & (Y < 16.5)
        luz, mg = (np.abs(X - cx - 0.4) < 0.8) & (t > 6) & (t < 39), ("oxido", -0.5)
    elif k == 2:  # estoque: aguja con cazoleta
        hoja_ = (ax <= np.select([t > 50, t > 46], [0.3, 0.8], 1.4)) & (t > 0) & (t < 53)
        guarda = ((X / 7.8) ** 2 + ((Y - 2.5) / 3.8) ** 2 <= 1) | ((ax <= 11.5) & (Y > 2) & (Y < 4)) | ((ax >= 10) & (ax <= 11.5) & (Y > 0) & (Y < 6))
        puno, pomo = (ax <= 1.4) & (Y > 6) & (Y < 15), (ax <= 2.7) & (Y > 15) & (Y < 20) & ~((ax > 1.5) & ((Y < 16) | (Y > 19)))
        luz, mg = (ax < 0.5) & (t > 2) & (t < 46), ("oroAlba", -2.5)
    elif k == 3:  # flamígera: hoja de llama, con ganchos
        zig = np.array([0, 1, 2, 2, 1, 0, -1, -2, -2, -1])[(np.floor(t / 2) % 10).astype(int)]
        hoja_ = ((np.abs(X - zig) <= np.select([t > 51, t > 48, t > 45], [0.4, 1.2, 2.2], 3.2)) & (t > 0) & (t < 54)) | ((ax <= 7) & (t > 6) & (t < 9)) | ((ax >= 5.6) & (ax <= 8) & (t > 8) & (t < 11))
        guarda = (ax <= 9.6) & (Y > np.floor(ax * 0.62)) & (Y < np.floor(ax * 0.62) + 3.2)      # en V, como cuernos
        puno, pomo = ((ax <= 1.4) & (Y > 3) & (Y < 19)) | ((ax <= 2.6) & (Y > 10) & (Y < 12)), (ax <= 2.7) & (Y > 19) & (Y < 23)
        luz, mg = (np.abs(X - zig) < 0.8) & (t > 12) & (t < 44), ("aceroViejo", -1.0)
    elif k == 4:  # hoz de guerra: astil recto y media luna
        r = np.hypot(X + 1, t - 33)
        hoja_ = ((X >= -3.4) & (X <= 1.4) & (t > 0) & (t < 21)) | ((r >= 9.5) & (r < 15.6) & (X >= -2) & (t > 15) & (t < 50)) | ((r >= 9.5) & (r < 15.6) & (X < -2) & (X >= -9) & (t > 40))
        guarda = (X >= -6.4) & (X <= 4.4) & (Y > 0) & (Y < 3)
        puno, pomo = (X >= -2.4) & (X <= 0.4) & (Y > 3) & (Y < 15), ((X >= -4.4) & (X <= 2.4) & (Y > 15) & (Y < 17.4)) | ((X >= -5.4) & (X <= 3.4) & (Y > 17) & (Y < 19.4))
        luz, mg = (r >= 12) & (r < 13.4) & (X >= -1) & (t > 18) & (t < 47), ("oroAlba", -2.0)
    else:         # la rota: hoja ancha partida; su punta flota aparte
        hw = np.select([t < 5, t < 15, t < 24], [6.4, 5.4, 6.4], 6.4)
        corte = 27 + np.floor((X + 6) * 0.7) + np.array([0, 2, 0, 1, 3, 0, 2, 0, 1, 3, 1, 0, 2])[np.clip(X + 6, 0, 12).astype(int)]
        hoja_ = (ax <= hw) & (t > 0) & (t < corte)
        trozo = (ax <= np.clip((53 - t) / 2.4, 0, 6.4)) & (t > corte + 5) & (t < 53)
        guarda = ((ax <= 8.4) & (Y > 0) & (Y < 5)) & ~((ax >= 7) & (Y > 3.4))
        puno, pomo = (ax <= 2) & (Y > 5) & (Y < 13), ((X / 4.8) ** 2 + ((Y - 16.5) / 3.8) ** 2 <= 1)
        luz, mg = (ax < 0.8) & (((t > 3) & (t < 22)) | ((t > corte + 9) & (t < 47))), ("aceroViejo", 0.0)
    hoja_ = hoja_ | trozo
    pon(L, hoja_ & (az <= 1), "aceroViejo", 0.8)
    canto = hoja_ & ~(correr(hoja_, 0, 1) & correr(hoja_, 0, -1))
    pon(L, canto & (az >= 1), None)                       # el filo es más delgado
    oxidar(L, 0.57, celda=9)
    matiz(L, canto & (L.m == NUM["aceroViejo"]), 2.6)
    matiz(L, luz & hoja_ & ~canto, -2.2)                  # la canal, apagada
    pon(L, guarda, mg[0], mg[1])
    pon(L, pomo, mg[0], mg[1] + 0.5)
    pu = pon(L, puno & (az <= 1), "cueroViejo")
    matiz(L, pu & (np.floor(Y * S) % 4 == 0), -1.6)
    if mg[0] == "aceroViejo":
        oxidar(L, 0.62, 3, celda=6)
    # el brillo de la fase 2: sólo la cara de adelante y la de atrás
    G = Lienzo(*L.m.shape, L.origen, semilla=120 + k)
    G.cara, G.alza = np.full(G.m.shape, -1, np.int8), 0.16
    dentro = hoja_ & correr(hoja_, 0, 1) & correr(hoja_, 0, -1) & correr(hoja_, 0, 2) & correr(hoja_, 0, -2) & (t > 3)     # toda la hoja menos la orilla
    if dentro.sum() < 150:
        dentro = luz & hoja_ & ~canto
    for z, lado in ((-1, "frente"), (1, "atras")):
        si = dentro & (Z == z)
        G.m[si] = NUM["alba"]
        G.cara[si] = list(LADOS).index(lado)
    return L, G


RADIO, ALTO = 96, 92          # la órbita: a 11 studs del eje, con la guarda a 12 del piso
ANGULO = (30, 298, 135, 200, 85, 222)     # dónde está cada una en reposo (un instante de la órbita; 0 = al frente)
CARA = (-20, 45, -35, 15, -50, 35)        # hacia dónde da la cara plana


def orbita(k):
    """Dónde va la espada k (0–5) en reposo: (x, y, z) de su guarda y su giro."""
    th = math.radians(ANGULO[k])
    return (round(RADIO * math.sin(th)), ALTO + (6, -5, 3, -6, 5, -2)[k], round(-RADIO * math.cos(th))), (0, CARA[k], (5, -6, 4, -5, 6, -4)[k])


# ───────────── fase 2: el caballero fantasma (armadura hueca que flota) ─────────────
def barra(ax, Y, x0, y0, ang, largo, ancho, punta=9):
    """Pluma recta que nace en (x0, y0) y se abre `ang` grados desde la vertical."""
    a = math.radians(ang)
    t = (ax - x0) * math.sin(a) + (Y - y0) * math.cos(a)
    p = np.abs((ax - x0) * math.cos(a) - (Y - y0) * math.sin(a))
    return (t >= 0) & (t <= largo) & (p <= np.where(t > largo - punta, ancho / 2 * (largo - t) / punta + 0.4, ancho / 2)), t, p


def yelmo():
    """Yelmo alado: cubo de marfil con visera en T (ojos rasgados de luz), ceja y cresta de oro, alitas en las sienes. Hueco por abajo."""
    L = Lienzo(96, 78, 48, (-48, 208, -24), semilla=81)
    X, Y, Z = ejes(L)
    ax, az = np.abs(X), np.abs(Z)
    casco = (((ax < 19) & (az < 15)) | ((ax < 15) & (az < 19))) & (Y >= 218) & (Y < 252)
    casco = casco | ((ax < 15) & (az < 15) & (Y >= 252) & (Y < 257)) | ((ax < 10) & (az < 11) & (Y >= 257) & (Y < 261))
    casco = pon(L, casco, "espectro", -0.6)
    matiz(L, casco & (Y >= 252), 0.5)
    pon(L, casco & (Y < 222), "oroAlba", -0.3)                                             # aro de abajo
    C = caras(L, -19, 218, -19, 19, 252, 19)
    C.grieta("frente", 7, 2, .5, 1, 11, 3, -3), C.grieta("atras", 26, 3, -.4, 1, 14, 4, -3), C.grieta("der", 9, 4, .5, 1, 12, 5, -3), C.grieta("izq", 27, 2, -.5, 1, 10, 6, -3)
    for lado in ("der", "izq", "atras"):
        M = C.hoja(lado)
        w, h = C.tam(lado)
        if lado == "atras":
            rombo(M, w // 2, 16, 7, 2), rect(M, w // 2 - 1, 15, 3, 3)
        else:
            cuadros(M, w // 2 - 5, 9, 11, 2)
        C.grabar(lado, M, "rosa", 1, ("espectro",))
    # la cara: ojos rasgados (bajos al centro, altos afuera: enojado) y rendija de la nariz
    e0 = np.select([ax < 7, ax < 11], [233, 235], 238)
    ojos = (ax >= 3) & (ax < 15) & (Y >= e0) & (Y < e0 + 5)
    pon(L, ojos & (Z < -15), None)
    pon(L, ojos & (Z > -15) & (Z < -14), "rosa")
    nariz = (ax < 1) & (Y >= 216) & (Y < 233)
    pon(L, nariz & (Z < -16), None)
    pon(L, nariz & (Z > -16) & (Z < -15), "cuero", -2)
    for a in (5.5, 9.5, 13.5):                                                             # respiraderos
        pon(L, (ax == a) & (Y >= 223) & (Y < 230) & (Z < -18), None)
        pon(L, (ax == a) & (Y >= 223) & (Y < 230) & (Z > -18) & (Z < -17), "cuero", -2)
    b0 = e0 + 6
    pon(L, (Y >= b0) & (Y < b0 + 4) & (((ax < 15) & (Z > -21) & (Z < -18)) | ((ax >= 14) & (ax < 20) & (Z > -21) & (Z < -12))), "oroAlba", 0.6)     # ceja en V
    pon(L, (ax < 12) & (Y >= 214) & (Y < 226) & (Z > -22) & (Z < -18) & ~nariz, "espectro", -0.5)                                                 # babera
    pon(L, (ax < 12) & (Y >= 224) & (Y < 226) & (Z > -23) & (Z < -18) & ~nariz, "oroAlba", 0.5)
    pon(L, (ax < 8) & (Y >= 211) & (Y < 214) & (Z > -22) & (Z < -18) & ~nariz, "espectro", -0.8)
    pon(L, (ax < 2) & (Y >= 245) & (Y < 257) & (Z > -21) & (Z < -18), "oroAlba", 1)                                                             # nasal
    alto = 268 - np.floor(np.clip(Z + 11, 0, 99) / 4) * 2
    pon(L, (ax < 2) & (Y >= 252) & (Y < alto) & (Z > -20) & (Z < 20), "oroAlba", 0.5)                                                           # cresta
    pon(L, (ax < 2) & (Y >= 226) & (Y < 257) & (Z > 18) & (Z < 21), "oroAlba", 0)
    # hueco por abajo, con una brasa de luz dentro
    pon(L, (ax < 14) & (az < 14) & (Y < 224), None)
    pon(L, (ax < 14) & (az < 14) & (Y >= 224) & (Y < 225), "cuero", -2)
    pon(L, (ax < 6) & (az < 6) & (Y >= 224) & (Y < 225), "rosa")
    # alitas de oro en las sienes: tres plumas escalonadas (a la izquierda, la de afuera está rota)
    pon(L, (ax >= 18) & (ax < 23) & (np.abs(Y - 243) < 6) & (az < 6), "oroAlba", 0.6)
    for k, (ang, largo) in enumerate(((14, 40), (38, 34), (62, 27))):
        si, t, p = barra(ax, Y, 19.5, 241, ang, largo, 8)
        si = si & (Z > -2) & (Z < 2) & ~((X < 0) & (k == 2) & (t > 12 + (p > 1.5) * 3))
        pon(L, si, "oroAlba", (0.5, 0, -0.5)[k])
        matiz(L, si & (p < 1), 1.3)
        matiz(L, si & ((np.floor(t) % 7) == 0) & (p >= 1), -1.5)
    L.despostillar((29, 10, 5, 67, 44, 43), 6, 3, 4)
    return L


def hombrera():
    """Hombrera derecha: tres láminas de marfil encimadas con orilla de oro, aleta que cuida el cuello, medallón y púa. Hueca, con luz dentro."""
    L = Lienzo(64, 52, 40, (28, 172, -20), semilla=83)
    X, Y, Z = ejes(L)
    az = np.abs(Z)
    lam = ((50, 82, 178, 190, 13), (42, 72, 187, 199, 14), (34, 62, 196, 210, 15))
    for k, (x0, x1, y0, y1, hz) in enumerate(lam):
        si = (X > x0) & (X < x1) & (Y >= y0) & (Y < y1) & (az < hz) & ~((X > x1 - 3) & (Y >= y1 - 3)) & ~((az > hz - 3) & (Y >= y1 - 2))
        pon(L, si, "espectro", (-1.0, -0.6, -0.2)[k])
        pon(L, (X > x0 - 1) & (X < x1 + 1) & (Y >= y0) & (Y < y0 + 3) & (az < hz + 1) & ~((X < x0 + 3) & (k < 2)), "oroAlba", 0.3)          # orilla de oro
        pon(L, (X > x0 + 4) & (X < x1 - 4) & (np.floor(X) % 6 == 2) & (Y >= y0 + 1) & (Y < y0 + 2) & (az >= hz) & (az < hz + 1), "oroAlba", -2.5)   # remaches
    pon(L, (X > 38) & (X < 58) & (Y >= 210) & (Y < 213) & (az < 11), "espectro", -0.4)
    # aleta del cuello
    alto = 222 - np.floor(az / 3) * 2
    pon(L, (X > 31) & (X < 37) & (Y >= 198) & (Y < alto) & (az < 12), "espectro", -0.8)
    pon(L, (X > 31) & (X < 37) & (Y >= alto - 2) & (Y < alto) & (az < 12), "oroAlba", 0.6)
    # púa de afuera
    pon(L, (X >= 82) & (X < 86) & (Y >= 180) & (Y < 188) & (az < 8), "oroAlba", 0)
    pon(L, (X >= 86) & (X < 90) & (Y >= 182) & (Y < 186) & (az < 4), "oroAlba", 0.8)
    # medallón al frente y atrás: rombo de oro con el centro de luz
    dm = np.abs(X - 48) + np.abs(Y - 204)
    for s in (-1, 1):
        pon(L, (dm <= 5) & (Z * s > 14) & (Z * s < 17), "oroAlba", 0.8)
        pon(L, (dm <= 2) & (Z * s > 16) & (Z * s < 17), "rosa")
    C = caras(L, 42, 187, -14, 72, 199, 14)
    for lado in ("frente", "atras"):
        M = C.hoja(lado)
        for u in (8, 14, 20):
            rect(M, u, 3, 3, 3)
        C.grabar(lado, M, "rosa", 1, ("espectro",))
    caras(L, 34, 196, -15, 62, 210, 15).grieta("frente", 20, 4, -.7, 1, 9, 7, -3)
    caras(L, 50, 178, -13, 82, 190, 13).grieta("frente", 9, 5, .8, .6, 10, 8, -3)
    # hueca por abajo
    pon(L, (X > 53) & (X < 79) & (az < 10) & (Y >= 178) & (Y < 181), None)
    pon(L, (X > 53) & (X < 79) & (az < 10) & (Y >= 181) & (Y < 182), "cuero", -2)
    pon(L, (X > 58) & (X < 74) & (az < 3) & (Y >= 181) & (Y < 182), "alba")
    pon(L, (X > 44) & (X < 52) & (az < 10) & (Y >= 187) & (Y < 189), None)
    L.despostillar((22, 6, 7, 54, 18, 33), 5, 3, 2)
    return L


def guante():
    """Guantelete derecho (el de abajo; el izquierdo es su espejo y va 12 más arriba): puño cerrado alrededor del mango, cuatro dedos en bandas,
    nudillos de oro, pulgar encima y manga corta que se abre. Hueco: por la boca de la manga se ve la luz."""
    L = Lienzo(46, 30, 32, (-12, 156, -18), semilla=85)
    X, Y, Z = ejes(L)
    mano = pon(L, (X > -9) & (X < 13) & (Y >= 163) & (Y < 175) & (Z > -13) & (Z < 9), "espectro", -0.8)
    for i in range(4):
        y0 = 163 + 3 * i
        pon(L, (X > -10 + (i % 2)) & (X < 11) & (Y >= y0) & (Y < y0 + 3) & (Z > -16) & (Z < -12), "espectro", 0.2)     # dedos
        pon(L, (X > 9) & (X < 15) & (Y >= y0) & (Y < y0 + 2) & (Z > -15) & (Z < -8), "oroAlba", 0.3)                  # nudillos
    matiz(L, (L.m == NUM["espectro"]) & (Z < -12) & ((np.floor(Y) - 163) % 3 == 0) & (X < 10), -2)
    pon(L, (X > -7) & (X < 5) & (Y >= 175) & (Y < 177) & (Z > -15) & (Z < -8), "espectro", 0.5)               # pulgar
    pon(L, (X >= 13) & (X < 18) & (Y >= 164) & (Y < 174) & (Z > -9) & (Z < 6), "cuero", 0.5)                  # muñeca
    pon(L, (X >= 18) & (X < 24) & (Y >= 161) & (Y < 177) & (Z > -12) & (Z < 9), "espectro", -0.8)             # manga
    pon(L, (X >= 24) & (X < 30) & (Y >= 159) & (Y < 179) & (Z > -14) & (Z < 11), "espectro", -0.4)
    pon(L, (X >= 17) & (X < 19) & (Y >= 160) & (Y < 178) & (Z > -13) & (Z < 10), "oroAlba", 0.3)
    pon(L, (X >= 28) & (X < 31) & (Y >= 158) & (Y < 180) & (Z > -15) & (Z < 12), "oroAlba", 0.5)
    pon(L, (X >= 27) & (X < 31) & (Y >= 162) & (Y < 176) & (Z > -11) & (Z < 8), None)                         # la boca de la manga: vacía
    pon(L, (X >= 26) & (X < 27) & (Y >= 162) & (Y < 176) & (Z > -11) & (Z < 8), "cuero", -2)
    pon(L, (X >= 26) & (X < 27) & (Y >= 166) & (Y < 172) & (Z > -5) & (Z < 2), "rosa")
    C = caras(L, 19, 161, -12, 27, 177, 9)
    for lado in ("frente", "atras"):
        M = C.hoja(lado)
        w, h = C.tam(lado)
        rect(M, w // 2 - 1, 6, 3, 3)
        C.grabar(lado, M, "rosa", 1, ("espectro",))
    return L


CQ = 10          # lado de cada cuadro de la capa


def capa(r0, r1):
    """Renglones r0…r1−1 de la capa de luz: tablero de cuadros de luz y azul noche. Abajo se deshace en cuadros sueltos."""
    y1, y0 = 204 - CQ * r0, 204 - CQ * r1
    L = Lienzo(180, y1 - y0, 2, (-90, y0, 16), semilla=87 + r0)
    X, Y, Z = ejes(L)
    X, Y = np.broadcast_to(X, L.m.shape), np.broadcast_to(Y, L.m.shape)
    i, r = np.floor(X / CQ), np.floor((204 - Y) / CQ)
    n = np.floor(3 + r * 0.33)                                   # medio ancho, en cuadros
    dentro = (i >= -n) & (i < n) & ~((r >= 14) & (i >= -1) & (i < 1)) & ~((r >= 16) & (i >= -2) & (i < 2))
    u, v = X - i * CQ - CQ / 2, (204 - Y) - r * CQ - CQ / 2      # lugar dentro del cuadro
    d = np.maximum(np.abs(u), np.abs(v))
    claro = ((i + r) % 2 == 0)
    orla = (i == -n) | (i == n - 1) | (r == 0)
    azar = (np.sin(i * 12.9898 + r * 78.233) * 43758.5453) % 1
    tela = dentro & (r < 12) & ~((r >= 10) & (azar < 0.25) & ~claro)
    pon(L, tela, "cuero", -0.6)
    matiz(L, tela & (d > 4), -1.2)
    luz = dentro & claro & (r >= 3) & (d < np.where(r < 12, 4, np.where(r < 15, 3, 2))) & ~((r >= 12) & (azar < 0.2 + (r - 12) * 0.08))
    sello = np.abs(i + 0.5) + np.abs(r - 5) <= 2.5               # rombo de luz naranja en la espalda
    pon(L, luz & ~orla & ~sello, "rosa")
    pon(L, luz & (orla | sello), "alba")
    pon(L, dentro & ~claro & orla & (d < 1) & (r < 12), "alba")
    return L


def hacer(carpeta):
    M = Modelo("JefeAlba", E)
    L, G = espada()
    M.pieza("Espada", "", (0, 100, 0), L)
    M.pieza("Filo", "Espada", (0, 100, 0), G, fase=2)
    for n, padre, L, a in ojo():
        M.pieza(n, padre, a, L)
    M.pieza("Rayos", "Espada", (0, SOL[1], 0), rayos())
    for n, padre, L, a, en, giro in ala():
        pd = padre + ("D" if padre != "Espada" else "")
        pi = padre + ("I" if padre != "Espada" else "")
        M.pieza(n + "D", pd, a, L, en=en, giro=giro)
        M.pieza(n + "I", pi, (-a[0], a[1], a[2]), L, espejo=True, en=(-en[0], en[1], en[2]), giro=(giro[0], -giro[1], -giro[2]))
    # cadenas rotas: cuelgan de las alas, junto al hombro (tres tramos a la derecha, dos a la izquierda)
    tramo, roto = eslabones(False), eslabones(True, 1)
    for q, s, n in (("D", 1, 3), ("I", -1, 2)):
        padre = "Ala" + q
        for i in range(n):
            a = (36 * s, 141 - 14 * i, -1)
            M.pieza(f"Cadena{i + 1}{q}", padre, a, roto if i == n - 1 else tramo, en=a, fase=1)
            padre = f"Cadena{i + 1}{q}"
    M.pieza("Roca", "Espada", (0, 24, 0), roca(), fase=1)
    # las seis espadas vencidas: sueltas, en órbita
    for k in range(6):
        L, G = vencida(k)
        a, giro = orbita(k)
        M.pieza(f"Vencida{k + 1}", "", a, L, en=a, giro=giro, espada=VENCIDAS[k])
        M.pieza(f"Brillo{k + 1}", f"Vencida{k + 1}", a, G, en=a, giro=giro, fase=2)
    # fase 2: el caballero
    M.pieza("Yelmo", "Espada", (0, 216, 0), yelmo(), fase=2)
    H, Gu = hombrera(), guante()
    for q, s in (("D", 1), ("I", -1)):
        M.pieza("Hombrera" + q, "Espada", (52 * s, 206, 0), H, espejo=s < 0, en=(12 * s, 8, 0), fase=2)
        M.pieza("Guante" + q, "Espada", (2 * s, 169 + (0 if s > 0 else 12), 0), Gu, espejo=s < 0, en=(0, 0 if s > 0 else 12, 0), fase=2)
    M.pieza("Capa1", "Espada", (0, 204, 17), capa(0, 6), fase=2)
    M.pieza("Capa2", "Capa1", (0, 144, 17), capa(6, 12), fase=2)
    M.pieza("Capa3", "Capa2", (0, 84, 17), capa(12, 18), fase=2)
    return M.exportar(carpeta)


if __name__ == "__main__":
    hacer(sys.argv[1] if len(sys.argv) > 1 else "sal")
