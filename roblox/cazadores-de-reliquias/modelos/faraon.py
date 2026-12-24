"""El Faraón Maldito: máscara funeraria colosal de oro y lapislázuli que flota sobre un sarcófago roto de piedra negra,
con el corazón verde a la vista. 22 studs de alto. Fase 2: la cabeza se parte por la mitad y se abre como puerta;
adentro hay un cráneo de piedra negra con fuego verde, la cobra despierta y cuatro vasos canopos giran alrededor."""
import sys
import numpy as np
from taller import *

E = 8
TIPO = "JefeFaraon"

# ───────────── materiales: oro, lapislázuli, piedra negra y vendas; luz verde maldita ─────────────
material("lapis", Material(["#060B2C", "#0A1548", "#0F2268", "#153188", "#1B3FA0", "#2853BE", "#3F6FD8", "#6C97EC", "#A6C4F8"], 4, 0.12, 0.5, 0.7, 1.0))
material("basalto", Material(["#090A10", "#10121A", "#191C26", "#242833", "#303542", "#3F4553", "#525968", "#6A7283", "#8891A2"], 3, 0.0, 0.8, 0.9, 1.25))
material("venda", Material(["#2A2015", "#4A3B27", "#6B5839", "#8C7650", "#A89268", "#C2AE85", "#D8C8A2", "#EADFC0"], 3, 0.0, 0.95, 0.6, 0.9))
material("arena", Material(["#6A4A22", "#8E6A33", "#B08A49", "#CBA763", "#E0C080", "#F0D8A0"], 3, 0.0, 0.95, 0.8, 0.7))
material("turquesaOpaca", Material(["#0B3334", "#124E50", "#1B6C6C", "#288A86", "#3FA79E", "#66C2B6", "#98DACD"], 3, 0.05, 0.6, 0.6, 1.0))
material("cornalina", Material(["#360A07", "#5E120B", "#8A1D10", "#B32C15", "#D2441F", "#E96A35", "#F7975C"], 3, 0.05, 0.55, 0.6, 1.0))
material("hueso", Material(["#0B0C12", "#15171F", "#21242E", "#2F3440", "#404653", "#545B6A", "#6C7485", "#8891A2", "#A9B1C0"], 4, 0.0, 0.8, 0.8, 1.3))
material("maldita", Material(["#04070A", "#070F0C", "#0B1A10", "#102B16", "#17441D", "#236B29", "#38A83C", "#4DFF5A"], 2))
material("verde", Material(luz="#4DFF5A", derrame=3, fuerza=0.4))
material("lima", Material(luz="#B6FF3C", derrame=1, fuerza=0.35))
SOLIDOS = ("oro", "lapis", "basalto", "hueso", "venda", "arena", "turquesaOpaca", "cornalina", "piedra", "piedraOscura")


# ───────────── ayudas propias (el taller no se toca) ─────────────
class Piel(Caras):
    """Caras que siguen relieves hondos y trabajan sobre cualquier material."""
    def __init__(self, L, caja, rango=(6, -16)):
        Caras.__init__(self, L, caja)
        self.rango = rango

    def piel(self, lado, M, desde=None, hasta=None):
        return Caras.piel(self, lado, M, self.rango[0] if desde is None else desde, self.rango[1] if hasta is None else hasta)

    def grabado(self, lado, M, mat="verde", prof=1):
        Caras.grabar(self, lado, M, mat, prof, SOLIDOS)

    def pintar(self, lado, M, mat, tono=0, hondo=1):
        a = self.piel(lado, M)
        for k in range(hondo):
            i = self.en(lado, a, -k)
            s = self.L.m[i] > 0
            i = tuple(q[s] for q in i)
            self.L.m[i], self.L.t[i] = NUM[mat], tono

    def subir(self, lado, M, alto=1, mat="oro", tono=0):
        a = self.piel(lado, M)
        for k in range(1, alto + 1):
            i = self.en(lado, a, k)
            self.L.m[i], self.L.t[i] = NUM[mat], tono

    def bajar(self, lado, M, prof=1):
        a = self.piel(lado, M)
        for k in range(prof):
            self.L.m[self.en(lado, a, -k)] = AIRE

    def raya(self, lado, M, hondo=-2.5, claro=1.0):
        """Raya oscura con el canto de abajo iluminado, para cualquier dibujo (las juntas del taller sólo van derechas)."""
        self.tono(lado, M, hondo)
        B = np.zeros_like(M)
        B[1:] = M[:-1]
        self.tono(lado, B & ~M, claro)


def lienzo(x0, y0, z0, x1, y1, z1, semilla):
    """Lienzo que recuerda las coordenadas del modelo de cada cubito (su esquina)."""
    L = Lienzo(x1 - x0, y1 - y0, z1 - z0, (x0, y0, z0), semilla)
    L.xyz = np.ogrid[x0:x1, y0:y1, z0:z1]
    L.dentro = NUM["maldita"]
    return L


def pon(L, si, mat, tono=0):
    si = np.broadcast_to(si, L.m.shape)
    L.m[si] = NUM[mat] if mat else AIRE
    L.t[si] = tono


def en(L, x0, y0, z0, x1, y1, z1):
    x, y, z = L.xyz
    return (x >= x0) & (x < x1) & (y >= y0) & (y < y1) & (z >= z0) & (z < z1)


def par(L, x0, y0, z0, x1, y1, z1):
    """La misma caja a los dos lados (x0 < x1, del lado derecho)."""
    return en(L, x0, y0, z0, x1, y1, z1) | en(L, -x1, y0, z0, -x0, y1, z1)


def caja(L, x0, y0, z0, x1, y1, z1, rango=(6, -16)):
    """Caras de una caja dada en coordenadas del modelo (no la llena)."""
    o = L.origen.astype(int)
    return Piel(L, (x0 - o[0], y0 - o[1], z0 - o[2], x1 - o[0], y1 - o[1], z1 - o[2]), rango)


def tambor(L, y0, y1, mat, hw, zf, zb, ch=6, paso=3, tono=0):
    """Losa de esquinas en escalera (vista desde arriba), centrada en x."""
    x, y, z = L.xyz
    dx = hw - np.abs(x + 0.5)
    dz = np.minimum(z - zf + 0.5, zb - 0.5 - z)
    si = (y >= y0) & (y < y1) & (dx > 0) & (dz > 0) & ((np.floor(dx / paso) + np.floor(dz / paso)) * paso >= ch)
    pon(L, si, mat, tono)
    return si


def borde(L):
    """Cubitos sólidos que tocan el aire."""
    s = L.m > 0
    d = np.zeros_like(s)
    for eje in range(3):
        d |= ~correr(s, eje, 1) | ~correr(s, eje, -1)
    return s & d


def escalera(M, u0, v0, u1, v1, g=2):
    """Línea inclinada hecha de escalones gordos."""
    n = max(abs(u1 - u0), abs(v1 - v0)) // g + 1
    for k in range(n + 1):
        f = k / max(1, n)
        rect(M, round((u0 + (u1 - u0) * f) / g) * g, round((v0 + (v1 - v0) * f) / g) * g, g, g)
    return M


def arenar(L, zona, semilla, umbral=0.6, celda=7):
    """Arena posada encima de las repisas (sólo donde `zona`), en manchas."""
    s = L.m > 0
    n = ruido3(L.m.shape, celda, semilla)
    techo = s & ~correr(s, 1, 1) & np.broadcast_to(zona, s.shape) & (n > umbral)
    encima = correr(techo, 1, -1) & ~s
    L.m[encima], L.t[encima] = NUM["arena"], 0


def frente_de(L, x, y):
    """Índice del primer cubito sólido viendo desde el frente, en la columna (x, y) del modelo; None si no hay."""
    o = L.origen.astype(int)
    col = L.m[x - o[0], y - o[1], :] > 0
    return (x - o[0], y - o[1], int(np.argmax(col))) if col.any() else None


def vena(L, puntos, mat="verde"):
    """Grieta de luz a ras de la piel del frente: lista de (x, y0, y1)."""
    for x, y0, y1 in puntos:
        for y in range(y0, y1):
            i = frente_de(L, x, y)
            if i:
                L.m[i], L.t[i] = NUM[mat], 0


OJO = letras("""
.#########.
...........
..######...
.#......#..
#...##...##
.#......#..
..######...
...#..##...
...#....##.
""", 3)
ESCARABAJO = letras("""
.........###.........
.........#.#.........
.........###.........
..........#..........
#######.#####.#######
......#.#.#.#.#......
.######.#.#.#.######.
......#.#.#.#.#......
..#####.#.#.#.#####..
........#.#.#........
........#####........
.......#.....#.......
......#.......#......
""", 3)
ANKH = letras("""
..###..
.#...#.
.#...#.
..###..
#######
...#...
...#...
...#...
""", 3)


# ───────────── la cabeza: nemes en bloques escalonados y la cara ─────────────
ALAS = [  # y0, y1, material, medio ancho, frente
    (96, 104, "oro", 70, -37), (104, 110, "lapis", 64, -36), (110, 118, "oro", 59, -35), (118, 124, "lapis", 54, -34),
    (124, 132, "oro", 50, -33), (132, 138, "lapis", 46, -32), (138, 146, "oro", 43, -31), (146, 152, "lapis", 40, -30)]
DOMO = [(152, 160, "oro", 38, -48, 45), (160, 164, "lapis", 35, -43, 43), (164, 170, "oro", 32, -38, 39), (170, 174, "lapis", 27, -31, 33), (174, 178, "oro", 21, -23, 25)]
CARA_Z = -46          # plano de la cara
BISAGRA = (0, 124, 46)


def rostro():
    """Media cara como relieve: alto hacia el frente, material y tono. a = cubitos desde el centro, v = hacia abajo desde la banda."""
    nv, na = 60, 32
    a, v = np.meshgrid(np.arange(na), np.arange(nv))
    R = lambda a0, a1, v0, v1: (a >= a0) & (a < a1) & (v >= v0) & (v < v1)
    base = np.where(a < 18, 0, np.where(a < 26, -2, -5))
    H, MT, T = base.copy(), np.full((nv, na), NUM["oro"], np.uint8), np.zeros((nv, na), np.float32)

    def f(si, alto=None, mat=None, tono=None):
        nonlocal H
        if alto is not None:
            H = np.where(si, base + alto, H)
        if mat:
            MT[si] = NUM[mat]
        if tono is not None:
            T[si] = tono
    # ceño y cejas de lapislázuli que bajan hacia la nariz: mirada dura
    f(R(0, 3, 7, 13), 2)
    f(R(3, 11, 8, 12) | R(11, 21, 6, 10) | R(21, 29, 5, 9) | R(29, 32, 6, 11), 3, "lapis")
    # cuenca, párpados y raya de kohl
    f(R(4, 30, 12, 25), -1, None, -1)
    f(R(5, 12, 14, 17) | R(12, 29, 13, 16), 1, "lapis")
    f(R(7, 22, 22, 24) | R(22, 27, 21, 23) | R(4, 7, 17, 23) | R(26, 29, 16, 22), 0, "lapis")
    f(R(28, 32, 17, 20), 0, "lapis")
    f(R(7, 12, 17, 22) | R(12, 22, 16, 22) | R(22, 26, 16, 21), -2, "basalto", -2)
    # nariz en escalones, con su sombra al lado y debajo
    f(R(0, 4, 13, 19), 3, None, 1), f(R(0, 4, 19, 25), 4, None, 1), f(R(0, 5, 25, 31), 6, None, 1), f(R(0, 6, 31, 37), 8, None, 0.5), f(R(6, 9, 32, 38), 4, None, -1), f(R(0, 5, 37, 39), 5)
    f(R(2, 5, 37, 39), None, None, -4)
    f(R(4, 8, 19, 32), None, None, -1.5), f(R(0, 10, 39, 41), None, None, -2)
    # pómulo con su filo de luz y el hueco de la mejilla
    f(R(10, 28, 26, 31) | R(13, 26, 31, 35), 1)
    f(R(10, 28, 26, 28), None, None, 1.2), f(R(13, 25, 36, 47), None, None, -1)
    # boca seria: labio de arriba, raya, labio de abajo, comisuras hacia abajo
    f(R(0, 11, 42, 44), 1, None, 0.5), f(R(0, 1, 42, 43), 0)
    f(R(0, 12, 44, 45), -1, None, -5), f(R(11, 14, 45, 47), -1, None, -4)
    f(R(0, 9, 45, 48), 2, None, 1), f(R(0, 8, 48, 50), 0, None, -2.5)
    # barbilla
    f(R(0, 9, 52, 60), 1), f(R(0, 6, 53, 59), 2, None, 1)
    # quijada en escalones
    H[R(30, 32, 36, 60) | R(27, 32, 44, 60) | R(23, 32, 50, 60) | R(18, 32, 55, 60) | R(13, 32, 58, 60)] = -99
    # cinta de la barba: raya de lapislázuli que sigue la quijada
    lleno = H > -90
    cerca = np.ones_like(lleno)
    cerca[:, :-2] = ~lleno[:, 2:]
    MT[lleno & cerca & (v >= 33)] = NUM["lapis"]
    return [np.concatenate([q[:, ::-1], q], 1) for q in (H, MT, T)]


def cabeza():
    X0, Y0, Z0, X1, Y1, Z1 = -84, 86, -68, 84, 186, 56
    L = lienzo(X0, Y0, Z0, X1, Y1, Z1, 7)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    # alas del nemes: cada franja es un escalón que se abre
    for y0, y1, mat, hw, zf in ALAS:
        e = (y >= y0) & (y < y1)
        zb = 34 if y0 < 104 else 40 if y0 < 118 else 44
        pon(L, e & (ax < 28) & (z >= zf) & (z < zb), mat)
        pon(L, e & (ax >= 28) & (ax < 36) & (z >= zf) & (z < zb - 6), mat)
        if hw - 14 > 36:
            pon(L, e & (ax >= 36) & (ax < hw - 14) & (z >= zf) & (z < 18), mat)
        pon(L, e & (ax >= max(36, hw - 14)) & (ax < hw - 6) & (z >= zf + 1) & (z < 13), mat)
        pon(L, e & (ax >= max(36, hw - 6)) & (ax < hw) & (z >= zf + 4) & (z < 6), mat)
    # arranque de las caídas
    pon(L, par(L, 33, 96, -41, 55, 104, -36), "oro"), pon(L, par(L, 34, 104, -39, 54, 110, -35), "lapis")
    for y0, y1, mat, hw, zf, zb in DOMO:
        tambor(L, y0, y1, mat, hw, zf, zb, 6)
    tambor(L, 177, 178, "lapis", 16, -18, 20, 6)          # coronilla: tapa de lapislázuli con su aro de oro
    tambor(L, 177, 179, "oro", 8, -10, 12, 3)
    # diadema: cuentas de lapislázuli y cornalina en la banda de la frente
    cuenta = (y >= 154) & (y < 158) & (((ax + 2) % 8) < 4) & (ax >= 14) & (L.m == NUM["oro"]) & borde(L) & (z < 0)
    pon(L, cuenta & ((np.floor((ax + 2) / 8) % 2) == 0), "lapis"), pon(L, cuenta & ((np.floor((ax + 2) / 8) % 2) == 1), "cornalina")
    # la cara
    H, MT, T = rostro()
    aH, aM, aT = [q[::-1, ::-1].T for q in (H, MT, T)]
    fx, fy = slice(-32 - X0, 32 - X0), slice(92 - Y0, 152 - Y0)
    zz = np.arange(Z0, Z1)[None, None, :]
    frente = (CARA_Z - aH)[:, :, None]
    hay = (aH > -90)[:, :, None]
    solido = hay & (zz >= frente) & (zz < -30)
    capa = hay & (zz >= frente) & (zz < frente + 2)
    L.m[fx, fy][solido], L.t[fx, fy][solido] = NUM["oro"], 0
    L.m[fx, fy][capa] = np.broadcast_to(aM[:, :, None], capa.shape)[capa]
    L.t[fx, fy][capa] = np.broadcast_to(aT[:, :, None], capa.shape)[capa]
    # orejas
    pon(L, par(L, 32, 124, -40, 37, 144, -30), "oro")
    pon(L, par(L, 36, 128, -39, 37, 141, -33), None), pon(L, par(L, 34, 125, -41, 36, 128, -39), "lapis")
    # buitre en la frente (el lado derecho del faraón); la cobra va aparte porque despierta
    pon(L, en(L, 3, 154, -52, 10, 164, -48), "oro"), pon(L, en(L, 2, 161, -58, 11, 169, -49), "oro")
    pon(L, en(L, 4, 159, -62, 9, 165, -57), "lapis"), pon(L, en(L, 5, 156, -62, 8, 160, -60), "basalto")
    pon(L, en(L, 2, 165, -56, 3, 167, -54) | en(L, 10, 165, -56, 11, 167, -54), "basalto", -2)
    # el tiempo: grietas, mordidas y arena posada en las repisas
    C = caja(L, -70, 96, -50, 70, 178, 46, (4, -30))
    C.grieta("frente", 22, 46, 0.5, 1, 26, 3), C.grieta("frente", 118, 30, -0.4, 1, 22, 5), C.grieta("frente", 96, 4, 0.3, 1, 16, 8)
    C.grieta("atras", 40, 6, 0.3, 1, 44, 11), C.grieta("atras", 104, 30, -0.3, 1, 36, 12)
    C.grieta("der", 30, 10, 0.3, 1, 40, 13), C.grieta("izq", 50, 8, -0.3, 1, 40, 14)
    for bx, by, bz, t in ((62, 96, -34, 5), (40, 146, 38, 4), (-36, 158, 40, 5), (52, 118, 8, 4), (-30, 170, -36, 4)):
        pon(L, en(L, bx, by, bz, bx + t + 3, by + t, bz + t + 2), None), pon(L, en(L, bx + 2, by + t, bz + 1, bx + t + 1, by + t + 2, bz + t), None)
    arenar(L, (ax >= 30) & (y >= 96) & (y < 160) & (z > -24), 17, 0.62, 8)
    arenar(L, (y >= 160) & (z > 6), 18, 0.66, 8)
    # la maldición se le escurre por la mejilla izquierda: una grieta que alumbra
    vena(L, [(-17, 121, 129), (-18, 121, 126), (-16, 117, 122), (-15, 112, 118), (-16, 108, 113), (-19, 116, 119), (-20, 113, 117)])
    # hueco donde vive el cráneo, ranura de la cobra y paso de la barba
    hueco = ((ax < 31) & (y >= 94) & (y < 150) & (z >= -36) & (z < 30)) | ((ax < 31) & (y >= 150) & (y < 153) & (z >= -34) & (z < 26)) | ((ax < 26) & (y >= 153) & (y < 166) & (z >= -34) & (z < 26))
    L.m[np.broadcast_to(hueco, L.m.shape)] = AIRE
    L.nada = np.broadcast_to(hueco, L.m.shape).copy()
    pon(L, en(L, -13, 151, -48, 0, 159, -34), None)
    pon(L, en(L, -6, 92, -38, 6, 98, -30), None)
    # las dos mitades: el corte tiembla en la cara y en la coronilla
    rs, rt = escalones(200, 7, 3, 21, 2), escalones(200, 7, 3, 22, 2)
    corte = np.where((z < -30) & (y < 148), rs[np.clip(y - Y0, 0, 199)], np.where((y >= 160) & (z > -30) & (z < 36), rt[np.clip(z - Z0, 0, 199)], 0))
    et = np.where(x >= corte, 1, 2)
    # esquirla: la punta del ala izquierda se desprendió y flota
    ej = escalones(200, 5, 2, 23, 2)
    et = np.where((x < -57 + ej[np.clip(y - Y0, 0, 199)]) & (y < 111 + ej[np.clip(z - Z0, 0, 199)]), 3, et)
    L.cortar(et.astype(np.uint8))
    cambia = (correr(L.p, 0, 1, 0) != L.p) | (correr(L.p, 1, 1, 0) != L.p)
    L.t[cambia & borde(L) & (L.p < 3) & (L.m != NUM["verde"])] -= 3
    return L


def pupila():
    """El iris verde con pupila de serpiente; va suelto para que siga al jugador con la mirada."""
    L = lienzo(11, 129, -46, 19, 137, -43, 5)
    pon(L, en(L, 12, 130, -45, 18, 136, -44), "verde")
    pon(L, en(L, 14, 131, -45, 16, 135, -44), None)
    return L


def caida():
    """Caída del nemes sobre el pecho (la derecha; la izquierda es su espejo)."""
    L = lienzo(30, 60, -47, 58, 102, -31, 31)
    x, y, z = L.xyz
    raya = ((98 - y) % 10) < 4
    cuerpo = (y >= 72) & (y < 99)
    pon(L, cuerpo & ~raya & (x >= 33) & (x < 55) & (z >= -43) & (z < -34), "oro")
    pon(L, cuerpo & raya & (x >= 34) & (x < 54) & (z >= -42) & (z < -34), "lapis")
    pon(L, en(L, 35, 68, -43, 53, 72, -34), "oro"), pon(L, en(L, 38, 65, -42, 50, 68, -35), "oro")
    pon(L, en(L, 41, 66, -43, 47, 70, -42), "turquesaOpaca")
    return L


def cobra():
    A = lienzo(-13, 150, -53, -3, 160, -4, 41)      # cuello: sale del cráneo, pasa por la frente
    x, y, z = A.xyz
    pon(A, en(A, -11, 152, -51, -5, 158, -6), "oro")
    pon(A, en(A, -11, 152, -51, -5, 158, -6) & (((z + 60) % 8) < 3), "lapis")
    B = lienzo(-22, 144, -60, 6, 184, -44, 42)     # capucha abierta
    x, y, z = B.xyz
    d = np.abs(x + 8.5)
    for y0, y1, hw in ((148, 152, 4), (152, 157, 7), (157, 170, 10), (170, 175, 8), (175, 180, 5)):
        pon(B, (y >= y0) & (y < y1) & (d < hw) & (z >= -55) & (z < -49), "oro")
    pon(B, (y >= 150) & (y < 178) & (d < 3) & (z >= -57) & (z < -55), "oro")                       # vientre en escalera
    pon(B, (y >= 150) & (y < 178) & (d < 3) & (z >= -57) & (z < -55) & ((y % 6) < 2), "lapis")
    pon(B, (y >= 158) & (y < 169) & (d >= 4) & (d < 9) & (z >= -55) & (z < -54), "lapis")          # alas de la capucha
    pon(B, (y >= 161) & (y < 166) & (d >= 5) & (d < 8) & (z >= -56) & (z < -54), "cornalina")
    pon(B, (y >= 170) & (y < 174) & (d >= 4) & (d < 7) & (z >= -55) & (z < -54), "turquesaOpaca")
    Cb = lienzo(-20, 170, -74, 4, 192, -44, 43)    # cabeza
    x, y, z = Cb.xyz
    pon(Cb, en(Cb, -13, 176, -64, -4, 184, -50), "oro"), pon(Cb, en(Cb, -12, 176, -69, -5, 181, -64), "oro")
    pon(Cb, en(Cb, -14, 180, -62, -13, 182, -59) | en(Cb, -4, 180, -62, -3, 182, -59), "verde")     # ojos
    pon(Cb, en(Cb, -12, 175, -70, -5, 176, -64), "basalto", -2)                                      # boca
    pon(Cb, en(Cb, -11, 173, -68, -10, 176, -67) | en(Cb, -7, 173, -68, -6, 176, -67), "venda", 2)  # colmillos
    pon(Cb, en(Cb, -11, 184, -62, -6, 185, -50), "lapis"), pon(Cb, en(Cb, -12, 181, -69, -5, 182, -64) & ((x % 2) == 0), "lapis")
    return A, B, Cb


# ───────────── el cráneo que vive adentro (fase 2) ─────────────
def craneo():
    """Cráneo de piedra negra: cuencas grandes y huecas, ceño que baja al centro, nariz en hueco y dientes de oro; fuego verde en la boca."""
    L = lienzo(-34, 94, -40, 34, 170, 28, 51)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    B = "hueso"
    pon(L, (ax < 30) & (y >= 124) & (y < 165) & (z >= -32) & (z < 24), B)          # bóveda
    for quita in ((y >= 161) & (ax >= 18), (y >= 157) & (ax >= 23), (y >= 151) & (ax >= 27), (y >= 161) & ((z < -24) | (z >= 16)), (y >= 157) & ((z < -28) | (z >= 20)),
                  (ax >= 24) & (z >= 18), (ax >= 27) & (z >= 13), (y < 131) & (z >= 14)):
        pon(L, quita, None)
    pon(L, (ax < 28) & (y >= 113) & (y < 124) & (z >= -32) & (z < 6), B)          # pómulos
    pon(L, (ax < 20) & (y >= 106) & (y < 113) & (z >= -34) & (z < -4), B)         # maxilar
    pon(L, (ax < 30) & (y >= 139) & (y < 144) & (z >= -36) & (z < -32), B, 1.5)   # ceño: baja hacia el centro
    pon(L, (ax < 12) & (y >= 134) & (y < 140) & (z >= -36) & (z < -32), B, 1.5)
    pon(L, (ax < 5) & (y >= 129) & (y < 135) & (z >= -35) & (z < -32), B, 1)
    pon(L, (ax >= 25) & (ax < 30) & (y >= 113) & (y < 139) & (z >= -35) & (z < -32), B, 1)
    pon(L, (ax >= 18) & (ax < 29) & (y >= 113) & (y < 119) & (z >= -36) & (z < -32), B, 1.5)   # pómulo
    cuenca = (ax >= 5) & (ax < 25) & (y >= 119) & (y < 139) & (z >= -35) & (z < -19) & ~((ax < 12) & (y >= 134)) & ~((ax >= 21) & (y < 123)) & ~((ax < 8) & (y < 123))
    pon(L, cuenca, None)
    fondo = correr(np.broadcast_to(cuenca, L.m.shape).copy(), 2, -1) & (L.m > 0)
    for eje in (0, 1):
        fondo |= (correr(np.broadcast_to(cuenca, L.m.shape).copy(), eje, 1) | correr(np.broadcast_to(cuenca, L.m.shape).copy(), eje, -1)) & (L.m > 0)
    L.m[fondo], L.t[fondo] = NUM["maldita"], np.clip(4.5 - np.broadcast_to(np.sqrt((ax - 15) ** 2 + (y - 127) ** 2), L.m.shape)[fondo] / 2.6, 0, 4)
    nariz = (ax < 6) & (y >= 108) & (y < 121) & (z >= -35) & (z < -27) & ~((ax >= 4) & (y >= 117)) & ~((ax >= 2) & (y >= 119)) & ~((ax < 1) & (y < 113))
    pon(L, nariz, None), pon(L, (ax < 6) & (y >= 108) & (y < 121) & (z >= -27) & (z < -26), "maldita", 0)
    dientes = (((ax - 0.5) % 5) < 4) & (ax >= 0.5) & (ax < 19.5)
    pon(L, dientes & (y >= 100) & (y < 106) & (z >= -35) & (z < -32), "oro")
    pon(L, (ax < 14) & (y >= 93) & (y < 106) & (z >= -31) & (z < -22), "verde"), pon(L, (ax < 9) & (y >= 94) & (y < 105) & (z >= -32) & (z < -30), "lima")
    # grietas con luz en la frente; vértebras que cuelgan
    for x0, y0, y1 in ((8, 153, 163), (9, 150, 155), (10, 147, 152), (12, 144, 148), (-17, 154, 160), (-18, 149, 155)):
        pon(L, en(L, x0, y0, -32, x0 + 2, y1, -31) & (L.m > 0), "verde")
    for k, (y0, w) in enumerate(((114, 7), (105, 6), (96, 5))):
        pon(L, (ax < w) & (y >= y0) & (y < y0 + 7) & (z >= 1) & (z < 13 - k), B, 1)
    C = caja(L, -30, 113, -32, 30, 165, 24, (2, -8))
    C.grieta("der", 10, 4, 0.4, 1, 30, 4), C.grieta("izq", 30, 2, -0.3, 1, 34, 6), C.grieta("atras", 20, 3, 0.4, 1, 30, 7), C.grieta("arriba", 30, 6, 0.2, 1, 40, 8)
    C.grieta("frente", 44, 2, 0.3, 1, 18, 9)
    return L


def mandibula():
    L = lienzo(-26, 84, -38, 26, 124, 0, 52)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    pon(L, (ax < 20) & (y >= 89) & (y < 97) & (z >= -34) & (z < -6), "hueso")              # herradura
    pon(L, (ax < 15) & (y >= 91) & (z >= -31) & (z < -6), None)
    pon(L, (ax >= 17) & (ax < 23) & (y >= 89) & (y < 120) & (z >= -15) & (z < -5), "hueso")   # ramas
    pon(L, (((ax + 2) % 5) < 4) & (ax >= 3) & (ax < 19.5) & (y >= 97) & (y < 100) & (z >= -34) & (z < -32), "oro")
    pon(L, (ax < 10) & (y >= 86) & (y < 91) & (z >= -36) & (z < -33), "hueso", 1.5)           # mentón
    return L


def barba():
    """Barba postiza trenzada: asoma bajo la barbilla de la máscara. Se cae cuando la máscara se parte."""
    L = lienzo(-10, 60, -58, 10, 104, -28, 53)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    pon(L, (ax < 5) & (y >= 90) & (y < 102) & (z >= -37) & (z < -31), "oro")                # tallo escondido
    for y0, y1, hw, zf in ((84, 92, 7, -48), (76, 84, 7, -49), (70, 76, 6, -50), (66, 70, 6, -53), (63, 66, 5, -55)):
        pon(L, (ax < hw) & (y >= y0) & (y < y1) & (z >= zf) & (z < zf + 11), "oro")
    C = caja(L, -8, 62, -56, 8, 92, -30, (2, -14))
    for lado in ("frente", "der", "izq"):
        w, h = C.tam(lado)
        M = C.hoja(lado)
        for v in range(2, h, 6):       # trenza: picos de lapislázuli
            for u in range(w):
                d = abs(u - (w - 1) / 2)
                rect(M, u, v + int(d // 2), 1, 3)
        C.pintar(lado, M, "lapis")
    pon(L, (ax < 6) & (y >= 62) & (y < 65) & (z >= -57) & (z < -44), "oro", 1)
    return L


# ───────────── collar ancho de placas ─────────────
GRADAS = [(86, 92, 34, -20, 30, ("oro",)), (80, 87, 45, -25, 33, ("turquesaOpaca",)), (74, 82, 56, -29, 36, ("cornalina", "lapis")), (68, 77, 66, -33, 39, ("lapis",))]


def collar():
    L = lienzo(-74, 54, -40, 74, 102, 48, 33)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    tambor(L, 65, 69, "oro", 68, -34, 40, 9)
    for y0, y1, hw, zf, zb, mats in reversed(GRADAS):
        si = tambor(L, y0, y1, "oro", hw, zf, zb, 9)
        celda = (np.floor(ax / 8) + np.floor((z + 80) / 8)).astype(int)
        placa = si & ((ax % 8) >= 1.5) & ((ax % 8) < 6.5) & (((z + 80) % 8) >= 2) & (((z + 80) % 8) < 7)
        if len(mats) > 1 or mats[0] != "oro":
            for k, m in enumerate(mats):
                pon(L, placa & (celda % len(mats) == k), m)
    # las placas quedan hundidas en su marco de oro
    piel = borde(L)
    L.m[piel & (L.m != NUM["oro"])] = AIRE
    # gotas que cuelgan de la orilla
    gota = (y >= 59) & (y < 65) & ((ax % 8) >= 2) & ((ax % 8) < 6) & (z >= -34) & (z < -31) & (ax < 60)
    gota |= (y >= 59) & (y < 65) & (((z + 80) % 8) >= 2) & (((z + 80) % 8) < 6) & (ax >= 65) & (ax < 68) & (z > -26) & (z < 30)
    pon(L, gota, "turquesaOpaca"), pon(L, gota & (y >= 63), "oro")
    # cuello: vértebra de piedra negra
    pon(L, (ax < 7) & (y >= 92) & (y < 96) & (z >= -6) & (z < 10), "basalto")
    return L


def coleta():
    """La cola del nemes: cuelga por detrás, anillada."""
    L = lienzo(-12, 62, 34, 12, 112, 58, 35)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    for y0, y1, hw, z0, z1 in ((98, 108, 9, 38, 52), (78, 98, 8, 42, 54), (70, 78, 6, 43, 53), (66, 70, 4, 44, 52)):
        pon(L, (ax < hw) & (y >= y0) & (y < y1) & (z >= z0) & (z < z1), "lapis")
        pon(L, (ax < hw + 1) & (y >= y0) & (y < y1) & (z >= z0) & (z < z1 + 1) & ((y % 8) < 3), "oro")
    return L


# ───────────── sarcófago de piedra negra, abierto y roto ─────────────
NIVELES = [(62, 72, 46, -29, 28), (52, 62, 44, -30, 27), (42, 52, 40, -30, 25), (32, 42, 35, -28, 22), (24, 32, 29, -25, 18), (18, 24, 22, -21, 14)]


def pecho():
    L = lienzo(-54, 6, -42, 54, 78, 38, 61)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    for y0, y1, hw, zf, zb in NIVELES:
        si = tambor(L, y0, y1, "basalto", hw, zf, zb, 6)
        dx, dz = hw - ax, np.minimum(z - zf + 0.5, zb - 0.5 - z)
        pon(L, si & (dx + dz < 13) & (dx < 9) & (dz < 9), "oro")          # postes de oro en las esquinas
        pon(L, si & (y >= y1 - 2) & ((dx < 1) | (dz < 1)), "oro")         # filete arriba de cada nivel
    # orilla de abajo: rota
    ea, eb = escalones(120, 6, 4, 9, 3), escalones(120, 5, 3, 10, 3)
    o = L.origen.astype(int)
    pon(L, y < 18 + np.abs(ea[np.clip(x - o[0], 0, 119)]) + np.abs(eb[np.clip(z - o[2], 0, 119)]) // 2, None)
    # boquete del frente, de orilla quebrada, y el hueco de adentro
    r = np.random.default_rng(5)
    for y0 in range(24, 68, 3):
        b = 11 if y0 < 28 else 18 if y0 < 34 else 24 if y0 < 42 else 29 if y0 < 55 else 27 if y0 < 61 else 21
        for s in (1, -1):
            w = b + int(r.integers(-2, 3))
            pon(L, (y >= y0) & (y < y0 + 3) & (x * s >= 0) & (x * s < w) & (z < -16), None)
    hueco = np.zeros(L.m.shape, bool)
    for y0, y1, hw, zf, zb in NIVELES:
        hueco |= np.broadcast_to((y >= max(24, y0)) & (y < min(68, y1)) & (ax < hw - 8) & (z >= -24) & (z < zb - 9), L.m.shape)
    L.m[hueco] = AIRE
    # el corazón alumbra las paredes de adentro
    cerca = np.zeros_like(hueco)
    for eje in range(3):
        cerca |= correr(hueco, eje, 1) | correr(hueco, eje, -1)
    pared = cerca & (L.m == NUM["basalto"])
    d = np.broadcast_to(np.sqrt((x + 0.5) ** 2 + (y - 47) ** 2 + (z + 8) ** 2), L.m.shape)
    L.m[pared] = NUM["maldita"]
    L.t[pared] = np.clip(5.5 - d[pared] / 6.5, 0, 5)
    # columna al fondo
    for y0 in range(26, 66, 8):
        pon(L, (ax < 5) & (y >= y0) & (y < y0 + 6) & (z >= 6) & (z < 18), "basalto", 2)
        pon(L, (ax >= 5) & (ax < 9) & (y >= y0 + 2) & (y < y0 + 5) & (z >= 9) & (z < 16), "basalto", 1)
    # arena en el fondo, que se escurre por lo roto
    pon(L, (ax < 20) & (y >= 24) & (y < 28) & (z >= -24) & (z < 8), "arena"), pon(L, (ax < 13) & (y >= 28) & (y < 30) & (z >= -22) & (z < 2), "arena")
    pon(L, (x >= -10) & (x < 8) & (y >= 22) & (y < 25) & (z >= -28) & (z < -23), "arena", -1)
    for x0, y0, y1 in ((-5, 14, 22), (-5, 9, 12), (3, 18, 22)):          # hilos de arena que caen
        pon(L, (x >= x0) & (x < x0 + 2) & (y >= y0) & (y < y1) & (z >= -27) & (z < -25), "arena", -1)
    # símbolos que alumbran: ojos a los lados y el escarabajo alado en la espalda
    C = caja(L, -46, 14, -30, 46, 72, 28, (1, -26))
    C.grabado("der", pegar(C.hoja("der"), OJO[:, ::-1], 12, 8)), C.grabado("izq", pegar(C.hoja("izq"), OJO, 13, 8))
    C.grabado("atras", pegar(C.hoja("atras"), ESCARABAJO, 14, 5))
    for k, lado in enumerate(("der", "izq", "atras")):
        w, h = C.tam(lado)
        C.grieta(lado, 6 + 9 * k, 0, 0.3, 1, 34, k + 3), C.grieta(lado, w - 8 - 5 * k, h - 1, -0.3, -1, 28, k + 13)
    return L


def costillas():
    """Las costillas de un lado: barras de piedra negra que cierran sobre el corazón (se abren como reja)."""
    L = lienzo(0, 22, -38, 42, 68, -4, 63)
    x, y, z = L.xyz
    antes = None
    for y0, xo, lx in ((57, 37, 8), (47, 35, 7), (37, 31, 8), (28, 25, 10)):
        e = (y >= y0) & (y < y0 + 5)
        pon(L, e & (x >= xo - 6) & (x < xo) & (z >= -24) & (z < -8), "hueso", 1)
        pon(L, e & (x >= xo - 13) & (x < xo - 4) & (z >= -31) & (z < -22), "hueso", 1)
        pon(L, e & (x >= lx) & (x < xo - 11) & (z >= -35) & (z < -29), "hueso", 1)
        pon(L, e & (x >= lx) & (x < lx + 3) & (z >= -36) & (z < -28), "oro")
        if antes:
            pon(L, (y >= y0 + 5) & (y < antes) & (x >= xo - 5) & (x < xo - 1) & (z >= -18) & (z < -12), "hueso")
        antes = y0
    return L


def corazon():
    """Corazón maldito: verde venenoso con el centro lima, costras de piedra negra y un cincho de oro."""
    L = lienzo(-18, 28, -24, 18, 70, 8, 9)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    cuerpo = ((ax >= 1) & (ax < 13) & (y >= 56) & (y < 62)) | ((ax < 14) & (y >= 46) & (y < 58)) | ((ax < 12) & (y >= 42) & (y < 46)) | ((ax < 9) & (y >= 38) & (y < 42)) | ((ax < 6) & (y >= 35) & (y < 38)) | ((ax < 3) & (y >= 32) & (y < 35))
    pon(L, cuerpo & (z >= -17) & (z < 1), "verde")
    pon(L, cuerpo & (ax < 11) & (y >= 40) & (y < 59) & (z >= -19) & (z < 3), "verde")
    pon(L, (ax < 6) & (y >= 44) & (y < 56) & (z >= -20) & (z < 4), "lima")
    pon(L, cuerpo & (y < 37) & (z >= -17) & (z < 1), "basalto")                                # punta de costra
    pon(L, en(L, 4, 60, -13, 11, 67, -5), "basalto"), pon(L, en(L, 3, 63, -14, 12, 65, -4), "oro")   # venas de arriba
    pon(L, en(L, -11, 61, -12, -5, 65, -6), "basalto")
    pon(L, en(L, -15, 49, -20, 15, 51, 4) & ((ax >= 8) | (z >= 0)), "oro")                   # cincho
    pon(L, en(L, -14, 54, -18, -9, 58, -8) | en(L, 9, 42, -18, 13, 46, -10), "basalto")      # costras
    return L


def puntas():
    """La punta del sarcófago (los pies), desprendida: flota debajo con un montón de arena encima."""
    A = lienzo(-26, 0, -26, 26, 20, 22, 71)
    tambor(A, 6, 13, "basalto", 19, -19, 13, 6), tambor(A, 0, 6, "basalto", 12, -12, 6, 3)
    pon(A, en(A, -19, 9, -19, 19, 12, 13) & (A.m == NUM["basalto"]) & borde(A), "oro")
    pon(A, en(A, -12, 0, -12, 12, 2, 6) & (A.m > 0), "oro")
    r = np.random.default_rng(2)
    for k in range(8):          # orilla rota
        px, pz, w = int(r.integers(-17, 11)), int(r.integers(-17, 6)), int(r.integers(3, 7))
        pon(A, en(A, px, 13, pz, px + w, 13 + int(r.integers(1, 4)), pz + w), "basalto", 1)
    pon(A, en(A, -9, 13, -13, 7, 15, 1), "arena"), pon(A, en(A, -5, 15, -10, 4, 17, -3), "arena"), pon(A, en(A, -2, 17, -8, 2, 18, -5), "arena")
    C = caja(A, -19, 6, -19, 19, 13, 13, (1, -8))
    C.grieta("frente", 9, 0, 0.4, 1, 8, 2), C.grieta("der", 20, 0, -0.3, 1, 8, 3)
    return A


# ───────────── manos vendadas con cayado y mayal ─────────────
MX, MY, MZ = 96, 50, -12        # centro del puño derecho


def mano():
    cx, cy, cz = MX, MY, MZ
    P = lienzo(cx - 28, cy - 40, cz - 14, cx + 28, cy + 28, cz + 46, 81)      # palma, muñeca y brazalete
    pon(P, en(P, cx - 20, cy - 20, cz + 4, cx + 20, cy + 20, cz + 24), "venda"), pon(P, en(P, cx + 8, cy - 20, cz - 12, cx + 20, cy + 20, cz + 4), "venda")
    C = caja(P, cx - 20, cy - 20, cz - 12, cx + 20, cy + 20, cz + 24, (1, -18))
    for lado in ("arriba", "abajo", "izq"):          # vueltas de venda, en diagonal
        w, h = C.tam(lado)
        M = C.hoja(lado)
        for k in range(-h, w, 11):
            escalera(M, k, 0, k + h, h, 2)
        C.raya(lado, M, -2.6, 1.2)
    w, h = C.tam("der")                              # dorso: tablero hundido con el ankh que alumbra
    C.raya("der", marco(C.hoja("der"), 3, 3, w - 6, h - 6, 2), -2.4, 1.2)
    C.grabado("der", pegar(C.hoja("der"), ANKH, (w - 21) // 2, (h - 24) // 2))
    pon(P, en(P, cx - 13, cy - 13, cz + 24, cx + 13, cy + 13, cz + 40), "venda", -1)          # muñeca
    pon(P, en(P, cx - 17, cy - 17, cz + 25, cx + 17, cy + 17, cz + 35), "oro"), pon(P, en(P, cx - 18, cy - 18, cz + 28, cx + 18, cy + 18, cz + 32), "lapis")
    pon(P, en(P, cx - 18, cy - 18, cz + 28, cx + 18, cy + 18, cz + 32) & (((P.xyz[0] + P.xyz[1]) % 12) < 4), "oro", 1)
    pon(P, en(P, cx - 9, cy - 9, cz + 38, cx + 9, cy + 9, cz + 40), None), pon(P, en(P, cx - 9, cy - 9, cz + 37, cx + 9, cy + 9, cz + 38), "basalto")
    pon(P, en(P, cx - 6, cy - 6, cz + 37, cx + 6, cy + 6, cz + 38) & ~en(P, cx - 3, cy - 3, cz + 37, cx + 3, cy + 3, cz + 38), "verde")     # sello del muñón
    for x0, y0, z0 in ((cx - 9, cy - 37, cz + 36), (cx + 3, cy - 30, cz + 37)):                # vendas sueltas
        pon(P, en(P, x0, y0 + 5, z0, x0 + 4, cy - 13, z0 + 2), "venda", -1), pon(P, en(P, x0, y0, z0, x0 + 2, y0 + 5, z0 + 2), "venda", -2)
    D = lienzo(cx - 26, cy - 24, cz - 26, cx + 26, cy + 24, cz + 6, 82)       # los cuatro dedos, cerrados sobre el mango
    x, y, z = D.xyz
    for k in range(4):
        e = (y >= cy + 12 - 10 * k) & (y < cy + 20 - 10 * k)
        pon(D, e & (x >= cx - 20) & (x < cx + 20) & (z >= cz - 20) & (z < cz - 12), "venda")
        pon(D, e & (x >= cx - 20) & (x < cx - 10) & (z >= cz - 12) & (z < cz + 2), "venda")
        pon(D, e & (x >= cx + 11) & (x < cx + 20) & (z >= cz - 22) & (z < cz - 20), "venda", 1)        # nudillo
        pon(D, e & ((x == cx - 3 + 2 * (k % 2)) | (x == cx + 9)) & (z >= cz - 21) & (z < cz - 12), "venda", -3)   # coyunturas
        pon(D, e & (x >= cx - 21) & (x < cx - 15) & (z >= cz - 21) & (z < cz + 2), "oro")          # dedal de oro
    pon(D, (y >= cy + 1) & (y < cy + 11) & (x >= cx - 9) & (x < cx - 5) & (z >= cz - 21) & (z < cz - 11), "oro")   # anillos
    pon(D, (y >= cy + 3) & (y < cy + 9) & (x >= cx - 10) & (x < cx - 4) & (z >= cz - 22) & (z < cz - 21), "turquesaOpaca")
    pon(D, (y >= cy - 19) & (y < cy - 9) & (x >= cx + 2) & (x < cx + 6) & (z >= cz - 21) & (z < cz - 11), "oro")
    pon(D, (y >= cy - 17) & (y < cy - 11) & (x >= cx + 1) & (x < cx + 7) & (z >= cz - 22) & (z < cz - 21), "cornalina")
    G = lienzo(cx - 24, cy - 2, cz - 30, cx + 20, cy + 26, cz + 8, 83)        # pulgar cruzado por delante
    pon(G, en(G, cx - 14, cy + 10, cz - 26, cx + 14, cy + 20, cz - 20), "venda"), pon(G, en(G, cx + 8, cy + 10, cz - 26, cx + 17, cy + 20, cz - 8), "venda")
    pon(G, en(G, cx - 2, cy + 10, cz - 26, cx - 1, cy + 20, cz - 20), "venda", -3)
    pon(G, en(G, cx - 17, cy + 9, cz - 27, cx - 10, cy + 21, cz - 19), "oro")
    return P, D, G


def franjas_mango(L, x0, z0, y0, y1):
    x, y, z = L.xyz
    m = (x >= x0) & (x < x0 + 8) & (z >= z0) & (z < z0 + 8) & (y >= y0) & (y < y1)
    pon(L, m, "oro")
    pon(L, m & (((y - y0) % 16) >= 10) & (x >= x0) & (x < x0 + 8), "lapis")


def cayado():
    sx, sz = MX - 5, MZ - 7
    L = lienzo(sx - 4, 2, sz - 4, sx + 40, 166, sz + 12, 85)
    franjas_mango(L, sx, sz, 8, 152)
    x, y, z = L.xyz
    zs = (z >= sz) & (z < sz + 8)
    for x0, x1, y0, y1 in ((sx, sx + 32, 150, 158), (sx + 24, sx + 32, 130, 150), (sx + 12, sx + 24, 130, 138)):
        m = (x >= x0) & (x < x1) & (y >= y0) & (y < y1) & zs
        pon(L, m, "oro"), pon(L, m & (((x + y) % 14) < 5), "lapis")
    pon(L, en(L, sx - 2, 4, sz - 2, sx + 10, 10, sz + 10), "oro"), pon(L, en(L, sx + 10, 128, sz - 1, sx + 15, 140, sz + 9), "oro")
    pon(L, en(L, sx, 150, sz, sx + 2, 158, sz + 8) & (y >= 156), None), pon(L, en(L, sx + 30, 156, sz, sx + 32, 158, sz + 8), None)
    return L


def mayal():
    sx, sz = -MX - 3, MZ - 7
    L = lienzo(sx - 36, 8, sz - 4, sx + 12, 140, sz + 12, 86)
    franjas_mango(L, sx, sz, 14, 126)
    pon(L, en(L, sx - 2, 10, sz - 2, sx + 10, 16, sz + 10), "oro"), pon(L, en(L, sx - 2, 122, sz - 2, sx + 10, 134, sz + 10), "oro")
    pon(L, en(L, sx - 32, 127, sz + 1, sx, 133, sz + 7), "oro"), pon(L, en(L, sx - 1, 125, sz - 3, sx + 9, 127, sz + 11), "lapis")
    T = lienzo(sx - 14, 76, sz - 1, sx - 4, 132, sz + 9, 87)          # una tira de cuentas (se repite tres veces)
    x, y, z = T.xyz
    c = (x >= sx - 12) & (x < sx - 6) & (z >= sz + 1) & (z < sz + 7)
    pon(T, c & (y >= 90) & (y < 129), "oro")
    for k, mat in enumerate(("lapis", "cornalina", "lapis", "turquesaOpaca", "lapis")):
        pon(T, c & (y >= 120 - 7 * k) & (y < 124 - 7 * k), mat)
    pon(T, (x >= sx - 13) & (x < sx - 5) & (z >= sz) & (z < sz + 8) & (y >= 80) & (y < 90), "oro"), pon(T, c & (y >= 78) & (y < 80), "lapis")
    return L, T, (sx, sz)


def escombro():
    """Pedazo de sarcófago que flota (un solo lienzo, repetido y girado)."""
    L = lienzo(-7, -7, -7, 7, 7, 7, 73)
    pon(L, en(L, -5, -4, -5, 5, 4, 4), "basalto"), pon(L, en(L, -3, 4, -3, 4, 6, 2), "basalto", 1)
    pon(L, en(L, 2, -4, -5, 5, -1, -2) | en(L, -5, 2, 1, -2, 4, 4), None)
    pon(L, en(L, -5, -4, -5, -2, 0, -3) | en(L, -5, -4, -5, -3, 4, -4), "oro")
    return L


def tira_venda():
    """Venda que cuelga (un solo lienzo, repetido): cinta ancha y delgada, rasgada abajo; su punta de arriba queda en (0, 0, 0)."""
    L = lienzo(-5, -34, -1, 6, 1, 2, 75)
    x, y, z = L.xyz
    for y0, y1, x0 in ((-10, 0, -3), (-20, -10, -2), (-27, -20, -3)):
        pon(L, en(L, x0, y0, 0, x0 + 6, y1, 1), "venda")
    pon(L, en(L, -3, -32, 0, -1, -27, 1), "venda", -1), pon(L, en(L, 1, -30, 0, 3, -27, 1), "venda", -1)
    L.t[np.broadcast_to(((y % 5) == 0), L.m.shape) & (L.m > 0)] -= 2.5
    return L


def llama():
    """Fuego verde de la cuenca derecha del cráneo (la otra es su espejo): arde al fondo del hueco y una lengua se escapa hacia arriba. Pura luz."""
    L = lienzo(4, 116, -42, 34, 160, -22, 55)
    x, y, z = L.xyz
    for y0, y1, x0, x1 in ((121, 126, 9, 20), (126, 130, 11, 19), (130, 134, 13, 18)):         # adentro de la cuenca
        pon(L, (y >= y0) & (y < y1) & (x >= x0) & (x < x1) & (z >= -28) & (z < -24), "verde")
    pon(L, (y >= 122) & (y < 126) & (x >= 12) & (x < 17) & (z >= -30) & (z < -24), "lima"), pon(L, (y >= 126) & (y < 129) & (x >= 13) & (x < 16) & (z >= -29) & (z < -24), "lima")
    for y0, y1, x0, x1 in ((135, 140, 16, 22), (140, 144, 19, 24), (144, 148, 22, 25)):          # la lengua que sube por fuera
        pon(L, (y >= y0) & (y < y1) & (x >= x0) & (x < x1) & (z >= -39) & (z < -36), "verde")
    pon(L, (y >= 136) & (y < 140) & (x >= 17) & (x < 20) & (z >= -40) & (z < -36), "lima")
    return L


def canopo(k):
    """Vaso canopo (fase 2): cuerpo de piedra clara con banda de lapislázuli y un signo que alumbra; la tapa es una cabeza distinta en cada uno."""
    L = lienzo(-18, 0, -22, 18, 78, 18, 90 + k)
    x, y, z = L.xyz
    ax = np.abs(x + 0.5)
    tambor(L, 0, 4, "oro", 10, -10, 10, 3)
    for y0, y1, hw in ((4, 12, 11), (12, 24, 14), (24, 39, 15), (39, 44, 13), (44, 47, 11)):
        tambor(L, y0, y1, "venda", hw, -hw, hw, 3)
    tambor(L, 34, 38, "lapis", 15, -15, 15, 3), tambor(L, 38, 39, "oro", 15, -15, 15, 3), tambor(L, 33, 34, "oro", 15, -15, 15, 3)
    tambor(L, 47, 50, "oro", 12, -12, 12, 3)
    C = caja(L, -15, 4, -15, 15, 47, 15, (1, -8))
    C.grabado("frente", pegar(C.hoja("frente"), letras(("..##..\n.#..#.\n..##..\n######\n..##..\n..##..\n..##..", "######\n#....#\n#.##.#\n#....#\n######\n..##..\n..##..", ".####.\n#....#\n#.##.#\n.####.\n..##..\n.####.\n..##..", "#....#\n.#..#.\n######\n#.##.#\n######\n..##..\n.#..#.")[k], 3), 6, 15))
    C.grieta("der", 5 + 3 * k, 2, 0.3, 1, 30, k), C.grieta("atras", 18 - 2 * k, 40, -0.2, -1, 26, k + 5)
    ojos = lambda y0, zf, d=3: pon(L, (ax >= d) & (ax < d + 2) & (y >= y0) & (y < y0 + 2) & (z >= zf) & (z < zf + 1), "verde")
    if k == 0:      # cabeza humana con su nemes chiquito
        pon(L, (ax < 12) & (y >= 50) & (y < 67) & (z >= -3) & (z < 11), "oro"), pon(L, (ax < 12) & (y >= 50) & (y < 67) & (z >= -3) & (z < 11) & ((y % 4) < 2), "lapis")
        pon(L, (ax < 8) & (y >= 50) & (y < 64) & (z >= -8) & (z < 8), "oro"), pon(L, (ax < 9) & (y >= 64) & (y < 68) & (z >= -9) & (z < 9), "oro")
        pon(L, (ax < 2) & (y >= 53) & (y < 59) & (z >= -10) & (z < -8), "oro", -1), pon(L, (ax < 4) & (y >= 52) & (y < 53) & (z >= -9) & (z < -8), "basalto", -2)
        pon(L, (ax >= 2) & (ax < 7) & (y >= 61) & (y < 62) & (z >= -9) & (z < -8), "lapis"), ojos(59, -9, 3)
    elif k == 1:    # babuino: melena y hocico ancho
        pon(L, (ax < 11) & (y >= 50) & (y < 66) & (z >= -5) & (z < 11), "lapis"), pon(L, (ax < 8) & (y >= 50) & (y < 63) & (z >= -9) & (z < 5), "oro")
        pon(L, (ax < 5) & (y >= 50) & (y < 57) & (z >= -14) & (z < -8), "oro"), pon(L, (ax < 5) & (y >= 53) & (y < 54) & (z >= -15) & (z < -13), "basalto", -2)
        pon(L, (ax >= 1) & (ax < 3) & (y >= 55) & (y < 57) & (z >= -15) & (z < -14), "basalto", -2), pon(L, (ax < 8) & (y >= 61) & (y < 63) & (z >= -11) & (z < -9), "oro", 1), ojos(58, -10, 3)
    elif k == 2:    # chacal: orejas altas y hocico largo
        pon(L, (ax < 8) & (y >= 50) & (y < 63) & (z >= -7) & (z < 9), "hueso"), pon(L, (ax < 4) & (y >= 52) & (y < 58) & (z >= -18) & (z < -7), "hueso")
        pon(L, (ax < 3) & (y >= 55) & (y < 58) & (z >= -20) & (z < -18), "oro"), pon(L, (ax >= 3) & (ax < 8) & (y >= 63) & (y < 74) & (z >= 1) & (z < 6), "hueso")
        pon(L, (ax >= 4) & (ax < 7) & (y >= 64) & (y < 72) & (z >= 0) & (z < 1), "oro"), pon(L, (ax < 9) & (y >= 50) & (y < 53) & (z >= -8) & (z < 10), "oro"), ojos(59, -8, 4)
    else:           # halcón: pico de gancho y antifaz de lapislázuli
        pon(L, (ax < 10) & (y >= 50) & (y < 66) & (z >= -1) & (z < 11), "lapis"), pon(L, (ax < 8) & (y >= 50) & (y < 64) & (z >= -8) & (z < 9), "oro")
        pon(L, (ax < 3) & (y >= 55) & (y < 60) & (z >= -13) & (z < -8), "hueso", 1), pon(L, (ax < 2) & (y >= 51) & (y < 56) & (z >= -14) & (z < -11), "hueso", 1)
        pon(L, (ax >= 3) & (ax < 8) & (y >= 56) & (y < 59) & (z >= -9) & (z < -8), "lapis"), pon(L, (ax >= 6) & (ax < 8) & (y >= 52) & (y < 56) & (z >= -9) & (z < -8), "lapis"), ojos(59, -9, 4)
    return L


CANOPOS = [(84, -84), (84, 84), (-84, 84), (-84, -84)]      # donde flotan los vasos en reposo (giran alrededor del pecho)


def losa(sem, signo=None):
    """Piso de la tumba para las fotos (16×16 studs): losas de arenisca de varios tamaños, arena en las juntas y, en algunas, un signo labrado."""
    n, h = 128, 8
    L = Lienzo(n, h + 4, n, (-n / 2, -h, -n / 2), semilla=sem)
    C = L.caja(0, 0, 0, n, h, n)
    r = np.random.default_rng(sem)
    f = "arriba"
    ocupado = np.zeros((4, 4), bool)
    for j in range(4):
        for i in range(4):
            if ocupado[j, i]:
                continue
            w = 2 if i < 3 and not ocupado[j, i + 1] and r.random() < 0.55 else 1
            q = 2 if j < 3 and not ocupado[j + 1, i:i + w].any() and r.random() < 0.5 else 1
            ocupado[j:j + q, i:i + w] = True
            C.tono(f, rect(C.hoja(f), i * 32, j * 32, w * 32, q * 32), r.uniform(-1.3, 0.3))
            C.tono(f, rect(C.hoja(f), i * 32, j * 32, w * 32, 1) | rect(C.hoja(f), i * 32, j * 32, 1, q * 32), 1.2)
            C.tono(f, rect(C.hoja(f), i * 32, (j + q) * 32 - 1, w * 32, 1) | rect(C.hoja(f), (i + w) * 32 - 1, j * 32, 1, q * 32), -4)
    if signo is not None:
        M = pegar(C.hoja(f), signo, (n - signo.shape[1]) // 2, (n - signo.shape[0]) // 2)
        C.hundir(f, M, 1), C.tono(f, M, -2.5, -1)
    for k in range(3):
        C.grieta(f, int(r.integers(10, 118)), int(r.integers(10, 118)), float(r.uniform(-1, 1)), float(r.uniform(-1, 1)), 30, sem + k)
    for k in range(4):
        u, v = int(r.integers(0, 96)), int(r.integers(0, 96))
        C.tapete(f, u, v, u + int(r.integers(18, 34)), v + int(r.integers(14, 30)), 0.5, sem + 3 * k, "arena", 1)
    return L


def piso_tumba(carpeta):
    for nombre, L in (("JefeFaraonLosaA", losa(301)), ("JefeFaraonLosaB", losa(302)), ("JefeFaraonLosaC", losa(303, ESCARABAJO))):
        M = Modelo(nombre, E)
        M.pieza(nombre, "", (0, 0, 0), L)
        M.exportar(carpeta)


def hacer(carpeta):
    M = Modelo(TIPO, E)
    M.pieza("Pecho", "", (0, 48, 0), pecho())
    M.pieza("Corazon", "Pecho", (0, 47, -8), corazon())
    cs = costillas()
    for q, s in (("D", 1), ("I", -1)):
        M.pieza("Costilla" + q, "Pecho", (34 * s, 46, -14), cs, espejo=s < 0)
    M.pieza("Punta", "Pecho", (0, 10, -3), puntas(), en=(2, 3, 0), giro=(3, 0, -6))
    eb = escombro()
    for k, (p, g) in enumerate((((31, 14, -8), (20, 30, 15)), ((-30, 10, 6), (-30, 70, 10)), ((-38, 24, -12), (50, 10, -25)), ((24, 9, 14), (15, -40, 35)))):
        M.pieza(f"Escombro{k + 1}", "Pecho", p, eb, en=p, giro=g)
    tv = tira_venda()
    for k, (p, g) in enumerate((((40, 59, -32), (0, 0, 3)), ((-37, 59, -32), (0, 0, -5)), ((48, 59, 4), (0, 90, 4)), ((-48, 59, -4), (0, -90, -3)))):
        M.pieza(f"Venda{k + 1}", "Pecho", p, tv, en=p, giro=g)
    M.pieza("Collar", "Pecho", (0, 72, 2), collar())
    M.pieza("Coleta", "Collar", (0, 104, 44), coleta())
    M.pieza("Craneo", "Collar", (0, 112, 4), craneo(), fase=2)
    M.pieza("Mandibula", "Craneo", (0, 114, -8), mandibula(), fase=2)
    ll = llama()
    for q, s in (("D", 1), ("I", -1)):
        M.pieza("Llama" + q, "Craneo", (15 * s, 128, -28), ll, espejo=s < 0, fase=2)
    M.pieza("Barba", "Collar", (0, 94, -40), barba(), fase=1)
    ca, cb, cc = cobra()
    M.pieza("CobraA", "Craneo", (-8, 155, -8), ca), M.pieza("CobraB", "CobraA", (-8, 150, -52), cb), M.pieza("CobraCabeza", "CobraB", (-8, 177, -52), cc)
    C = cabeza()
    M.pieza("MitadD", "Collar", BISAGRA, C, 1), M.pieza("MitadI", "Collar", BISAGRA, C, 2)
    M.pieza("Esquirla", "MitadI", (-64, 104, -14), C, 3, en=(-7, -6, -3), giro=(0, 0, 9))
    pu, cd = pupila(), caida()
    for q, s in (("D", 1), ("I", -1)):
        M.pieza("Pupila" + q, "Mitad" + q, (15 * s, 133, -44), pu, espejo=s < 0)
        M.pieza("Caida" + q, "Mitad" + q, (44 * s, 98, -38), cd, espejo=s < 0)
    P, D, G = mano()
    for q, s in (("D", 1), ("I", -1)):
        M.pieza("Palma" + q, "", (MX * s, MY, MZ + 20), P, espejo=s < 0)
        M.pieza("Dedos" + q, "Palma" + q, ((MX + 18) * s, MY, MZ - 12), D, espejo=s < 0)
        M.pieza("Pulgar" + q, "Palma" + q, ((MX + 12) * s, MY + 14, MZ - 10), G, espejo=s < 0)
    M.pieza("Cayado", "PalmaD", (MX - 1, MY, MZ - 3), cayado())
    my, tira, (sx, sz) = mayal()
    M.pieza("Mayal", "PalmaI", (-MX + 1, MY, MZ - 3), my)
    for k in range(3):
        M.pieza(f"Tira{k + 1}", "Mayal", (sx - 9 - 10 * k, 128, sz + 4), tira, en=(-10 * k, -3 * k, 0))
    for k, (px, pz) in enumerate(CANOPOS):
        M.pieza(f"Canopo{k + 1}", "", (px, 50, pz), canopo(k), en=(px, 14, pz), giro=(0, float(np.degrees(np.arctan2(-px, -pz))), 0), fase=2)
    return M.exportar(carpeta)


if __name__ == "__main__":
    carpeta = sys.argv[1] if len(sys.argv) > 1 else "sal"
    hacer(carpeta)
    piso_tumba(carpeta)
