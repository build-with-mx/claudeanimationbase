"""Sacerdote chacal (Tipo `Chacal`, nivel 10, 7 studs): sacerdote del Faraón con cabeza de chacal de obsidiana.
Orejas altísimas, hocico largo con colmillos, ojos verdes, tocado corto de oro y lapislázuli, collar ancho, pectoral con luz,
faldellín de lino partido en dos (se abre al caminar) con un panel de oro que cuelga, patas de chacal y cola en dos tramos.
Báculo a dos manos con un disco solar de oro partido por el que sale luz verde. Mismos materiales y luz que el Faraón."""
from chico import *

TIPO = "Chacal"

# ───────────── materiales: obsidiana, oro, lapislázuli y lino; luz verde maldita (#4DFF5A) ─────────────
material("obsidiana", Material(["#05060B", "#0A0C15", "#11141F", "#191D2B", "#222739", "#2D3349", "#3A415C", "#4D5676", "#6B769A"], 2, 0.0, 0.62, 0.45, 1.15))
material("lapis", Material(["#060B2C", "#0A1548", "#0F2268", "#153188", "#1B3FA0", "#2853BE", "#3F6FD8", "#6C97EC", "#A6C4F8"], 4, 0.12, 0.5, 0.7, 1.0))
material("lino", Material(["#3F3526", "#62553E", "#877759", "#A99A79", "#C6B998", "#DDD3B6", "#EEE8D2", "#FBF8EA"], 4, 0.0, 0.95, 0.5, 0.8))
material("turquesaOpaca", Material(["#0B3334", "#124E50", "#1B6C6C", "#288A86", "#3FA79E", "#66C2B6", "#98DACD"], 3, 0.05, 0.6, 0.6, 1.0))
material("cornalina", Material(["#360A07", "#5E120B", "#8A1D10", "#B32C15", "#D2441F", "#E96A35", "#F7975C"], 3, 0.05, 0.55, 0.6, 1.0))
material("maldita", Material(["#04070A", "#070F0C", "#0B1A10", "#102B16", "#17441D", "#236B29", "#38A83C", "#4DFF5A"], 2))
material("verde", Material(luz="#4DFF5A", derrame=3, fuerza=0.4))
OBS, ORO, LAP, LINO = "obsidiana", "oro", "lapis", "lino"


# ───────────── ayudas propias: todo en coordenadas del modelo (cubitos) ─────────────
def lienzo(x0, y0, z0, x1, y1, z1, semilla, dentro=OBS):
    L = Lienzo(int(x1 - x0), int(y1 - y0), int(z1 - z0), (x0, y0, z0), semilla)
    L.xyz = np.ogrid[x0:x1, y0:y1, z0:z1]
    L.dentro = NUM[dentro]
    return L


def Z(L, x0, y0, z0, x1, y1, z1):
    x, y, z = L.xyz
    return (x >= x0) & (x < x1) & (y >= y0) & (y < y1) & (z >= z0) & (z < z1)


def ZZ(L, x0, y0, z0, x1, y1, z1):
    """La misma caja a los dos lados (x0 < x1 del lado derecho)."""
    return Z(L, x0, y0, z0, x1, y1, z1) | Z(L, -x1, y0, z0, -x0, y1, z1)


def pon(L, si, mat, tono=0):
    si = np.broadcast_to(si, L.m.shape)
    L.m[si] = NUM[mat] if mat else AIRE
    L.t[si] = tono


def pinta(L, si, mat, tono=0, solo=None):
    """Cambia el material de lo que ya es sólido (no agrega cubitos). solo: nada más sobre ese material."""
    si = np.broadcast_to(si, L.m.shape) & (L.m > 0)
    if solo:
        si = si & np.isin(L.m, [NUM[s] for s in ([solo] if isinstance(solo, str) else solo)])
    L.m[si], L.t[si] = NUM[mat], tono


def tono(L, si, d):
    si = np.broadcast_to(si, L.m.shape)
    L.t[si] = np.clip(L.t[si] + d, -9, 9)


def franjas(L, si, a, b, eje=1, ancho=2, fase=0, solo=None, ta=0, tb=0):
    q = np.floor((L.xyz[eje] - fase) / ancho) % 2
    pinta(L, si & (q == 0), a, ta, solo)
    pinta(L, si & (q == 1), b, tb, solo)


def piel(L, s=None):
    """Cubitos sólidos que tocan el aire."""
    s = (L.m > 0) if s is None else s
    d = np.zeros_like(s)
    for eje in range(3):
        d |= ~correr(s, eje, 1) | ~correr(s, eje, -1)
    return s & d


C = Cuerpo(TIPO, raiz=(0, 22, 0), cintura=(0, 25, 0), cuello=(0, 40, 0), hombro=(10, 37, 0), codo=(13.5, 29.5, 0), muneca=(13.5, 22, 0),
           cadera=(4.5, 22, 0), rodilla=(4.5, 13, 0), tobillo=(4.5, 5, 0))


# ───────────── cabeza: chacal de obsidiana ─────────────
def cabeza():
    H = lienzo(-11, 38, -20, 11, 70, 12, 11)
    x, y, z = H.xyz
    pon(H, Z(H, -3, 40, -3, 3, 44, 4), OBS, -1)                # cuello (entra en el aro del collar)
    pon(H, Z(H, -7, 43, -6, 7, 56, 8), OBS)                    # cráneo
    pon(H, ZZ(H, 6, 55, -6, 7, 56, 8), None)                   # cantos de arriba
    pon(H, Z(H, -7, 55, 7, 7, 56, 8), None)
    pon(H, Z(H, -7, 43, -6, 7, 45, -4), None)                  # mandíbula metida bajo la mejilla
    pon(H, ZZ(H, 6, 43, -6, 7, 47, 8), None)
    pon(H, ZZ(H, 5, 43, -6, 6, 45, 8), None)
    pon(H, Z(H, -5, 42, -4, 5, 44, 5), OBS, -1)
    # hocico largo en dos tramos + puente de la nariz
    pon(H, Z(H, -4, 45, -12, 4, 50, -6), OBS)
    pon(H, Z(H, -3, 45, -18, 3, 49, -12), OBS)
    pon(H, Z(H, -2, 50, -10, 2, 51, -6), OBS)
    pon(H, Z(H, -2, 49, -15, 2, 50, -12), OBS)
    pon(H, Z(H, -2, 47, -19, 2, 50, -18), OBS, 2)              # trufa
    pon(H, Z(H, -1, 47, -19, 1, 48, -18), None)
    tono(H, ZZ(H, 3, 47, -12, 4, 48, -7), -1)                  # bigotera
    # boca: quijada, fuego verde al fondo y dientes
    pon(H, Z(H, -3, 42, -16, 3, 44, -4), OBS, -1)
    pon(H, Z(H, -2, 44, -16, 2, 45, -5), "maldita", 3)
    pon(H, Z(H, -1, 44, -15, 1, 45, -6), "verde")
    for zz in range(-16, -6, 2):
        pon(H, ZZ(H, 2, 44, zz, 3, 45, zz + 1), LINO, 3)
    pon(H, ZZ(H, 3, 44, -11, 4, 45, -10), LINO, 3)
    pon(H, ZZ(H, 3, 44, -8, 4, 45, -7), LINO, 3)
    pon(H, ZZ(H, 2, 43, -18, 3, 45, -17), LINO, 3)             # colmillos de arriba
    pon(H, ZZ(H, 1, 44, -17, 2, 46, -16), LINO, 2)             # colmillos de abajo (suben)
    pon(H, Z(H, -1, 44, -17, 1, 45, -16), "maldita", 1)
    # ceño inclinado y ojos verdes rasgados
    pon(H, Z(H, -7, 53, -7, 7, 54, -6), OBS, 1)
    pon(H, Z(H, -3, 52, -7, 3, 53, -6), OBS, 1)
    tono(H, Z(H, -7, 50, -6, 7, 53, -5), -2)
    pon(H, ZZ(H, 2, 51, -6, 5, 52, -5), "verde")
    pon(H, ZZ(H, 3, 52, -6, 7, 53, -5), "verde")
    # raya de oro del ojo por el costado (hecha aquí, no copiada de ningún símbolo)
    pinta(H, ZZ(H, 6, 51, -6, 7, 52, 0), ORO, 1)
    pinta(H, ZZ(H, 6, 47, -3, 7, 51, -2), ORO)
    pinta(H, ZZ(H, 6, 47, -5, 7, 48, -3), ORO)
    pinta(H, ZZ(H, 5, 50, -6, 7, 51, -5), ORO, 1)
    # orejas altísimas, abiertas hacia afuera, con el hueco forrado de oro
    for y0, y1, a, b in ((53, 56, 2, 8), (56, 59, 2, 9), (59, 62, 3, 9), (62, 64, 4, 10), (64, 66, 6, 10), (66, 68, 8, 10)):
        pon(H, ZZ(H, a, y0, 0 if y0 < 64 else 1, b, y1, 4), OBS, 0)
        if b - a >= 4 and y0 >= 56:
            pon(H, ZZ(H, a + 1, y0, 0, b - 1, y1, 2), None)
            pinta(H, ZZ(H, a + 1, y0, 2, b - 1, y1, 3), ORO, 0)
    pon(H, ZZ(H, 7, 64, 1, 9, 66, 2), None)
    pinta(H, ZZ(H, 7, 64, 2, 9, 66, 3), ORO, 0)
    pon(H, Z(H, -10, 60, 0, -8, 63, 4), None)                  # oreja izquierda mordida
    pon(H, Z(H, -8, 61, 0, -7, 62, 4), None)
    pon(H, Z(H, 9, 57, 2, 10, 59, 3), ORO, 1)                  # arete en la derecha
    pon(H, Z(H, 9, 55, 1, 11, 57, 3), ORO, 1)
    pon(H, Z(H, 10, 54, 1, 11, 55, 3), ORO, 1)
    # tocado corto: sólo por detrás de las orejas, con caída a los hombros; diadema con gema
    toc = Z(H, -8, 41, 8, 8, 55, 10) | ZZ(H, 7, 41, 4, 8, 55, 10) | ZZ(H, 8, 41, 5, 9, 47, 10) | Z(H, -9, 41, 10, 9, 46, 11) | ZZ(H, 6, 41, 4, 7, 47, 8)
    toc = np.broadcast_to(toc, H.m.shape) & (H.m == 0)
    pon(H, toc, ORO)
    franjas(H, toc, ORO, LAP, 1, 2, 1)
    pinta(H, toc & (y < 42), ORO, 1)
    pinta(H, toc & (y >= 53), ORO, 1)
    pon(H, Z(H, -7, 54, -7, 7, 56, -6), ORO, 1)
    pon(H, ZZ(H, 7, 54, -7, 8, 56, 1), ORO, 1)
    pinta(H, Z(H, -8, 54, -7, 8, 55, 1), LAP, 0, ORO)
    pon(H, Z(H, -2, 54, -8, 2, 57, -7), ORO, 2)
    pon(H, Z(H, -1, 55, -9, 1, 56, -8), "cornalina", 2)
    pon(H, Z(H, -1, 57, -8, 1, 58, -7), ORO, 2)
    pon(H, ZZ(H, 7, 41, 8, 9, 43, 11), None)                   # caída redondeada por atrás, con medallón
    pon(H, Z(H, -3, 47, 10, 3, 52, 11), ORO, 1)
    pon(H, Z(H, -2, 46, 10, 2, 53, 11), ORO, 1)
    pon(H, Z(H, -1, 48, 10, 1, 51, 12), "turquesaOpaca", 1)
    return H


# ───────────── tronco: negro, en V ─────────────
def pecho():
    T = lienzo(-14, 22, -10, 14, 44, 10, 21)
    x, y, z = T.xyz
    pon(T, Z(T, -5, 23, -3, 5, 29, 3), OBS)
    pon(T, Z(T, -7, 29, -4, 7, 33, 4), OBS)
    pon(T, Z(T, -9, 33, -5, 9, 39, 5), OBS)
    pon(T, ZZ(T, 1, 33, -6, 8, 37, -5), OBS, 1)                # pectorales
    pon(T, ZZ(T, 2, 32, 5, 8, 37, 6), OBS)                     # omóplatos
    pon(T, ZZ(T, 1, 23, -4, 4, 29, -3), OBS)                   # abdomen en cuadros
    tono(T, Z(T, -4, 25, -4, 4, 26, -3), -2)
    tono(T, Z(T, -4, 27, -4, 4, 28, -3), -2)
    tono(T, ZZ(T, 5, 29, -4, 7, 30, 4), -1.5)                  # costillas
    tono(T, ZZ(T, 5, 31, -4, 7, 32, 4), -1.5)
    tono(T, Z(T, -1, 23, 2, 1, 38, 6), -2)                     # espinazo
    # collar ancho de placas: aro del cuello, grada y caída redonda sobre el pecho y la espalda
    pon(T, Z(T, -4, 39, -4, 4, 42, 4), ORO)
    pon(T, Z(T, -9, 38, -6, 9, 40, 6), ORO)
    pinta(T, Z(T, -9, 38, -6, 9, 39, 6), LAP)
    pinta(T, Z(T, -7, 39, -5, 7, 40, 5), LAP)
    pinta(T, Z(T, -5, 39, -4, 5, 40, 4), ORO, 1)
    caida = (np.abs(z + .5) >= 5) & (np.abs(z + .5) < 7) & (((y >= 36) & (y < 38) & (np.abs(x + .5) < 8)) | ((y >= 34) & (y < 36) & (np.abs(x + .5) < 6)) | ((y >= 33) & (y < 34) & (np.abs(x + .5) < 4)))
    caida = np.broadcast_to(caida, T.m.shape).copy()
    pon(T, caida, ORO)
    pinta(T, caida & (y == 37), LAP)
    pinta(T, caida & (y == 35), "turquesaOpaca")
    pinta(T, caida & (y == 36) & (x % 2 == 0), ORO, 2)
    pinta(T, caida & ~correr(caida, 1, -1) & (x % 2 == 0), "cornalina")
    # pectoral: placa de oro con lapis y un ojo de luz
    pon(T, Z(T, -3, 28, -6, 3, 33, -4), ORO)
    pon(T, Z(T, -2, 27, -6, 2, 28, -4), ORO, -1)
    pinta(T, Z(T, -2, 29, -6, 2, 32, -5), LAP, -1)
    pon(T, Z(T, -1, 30, -6, 1, 31, -5), "verde")
    # la maldición le rajó el costado izquierdo: la luz baja del pectoral a la cadera
    for xx, yy in ((-4, 30), (-5, 29), (-5, 28), (-4, 27), (-4, 26), (-5, 25), (-3, 26), (-6, 31), (-7, 32), (-8, 33)):
        zz = int(np.argmax(T.m[xx + 14, yy - 22] > 0))
        T.m[xx + 14, yy - 22, zz] = NUM["verde"]
    # contrapeso del collar en la espalda
    pon(T, Z(T, -2, 28, 4, 2, 34, 7), ORO)
    franjas(T, Z(T, -2, 29, 4, 2, 33, 7), LAP, ORO, 1, 1, 0, ORO)
    return T


def cadera():
    K = lienzo(-12, 16, -10, 12, 29, 10, 31, LINO)
    x, y, z = K.xyz
    pon(K, Z(K, -5, 19, -3, 5, 26, 3), OBS)
    pon(K, Z(K, -8, 18, -5, 8, 22, 5), LINO)                   # arranque del faldellín
    tono(K, (x % 3 == 0) & (y < 22), -1.5)
    pon(K, Z(K, -9, 22, -6, 9, 25, 6), ORO)                    # cinturón
    pinta(K, Z(K, -9, 23, -6, 9, 24, 6), LAP)
    pinta(K, (x % 4 == 0) & (y == 23), ORO, 2, LAP)
    pon(K, Z(K, -3, 21, -7, 3, 26, -6), ORO, 1)                # hebilla
    pon(K, Z(K, -1, 23, -8, 1, 25, -7), "cornalina", 1)
    pon(K, Z(K, -2, 20, 5, 2, 24, 7), ORO)                     # argolla de la cola
    return K


# ───────────── brazos ─────────────
def brazo_alto(hombrera):
    A = lienzo(6, 24, -6, 19, 45, 6, 41 + hombrera)
    x, y, z = A.xyz
    pon(A, Z(A, 8, 34, -3, 15, 39, 3), OBS)                    # hombro
    pon(A, Z(A, 9, 33, -4, 15, 38, 4), OBS)
    pon(A, Z(A, 11, 27, -3, 16, 35, 3), OBS)
    pinta(A, Z(A, 15, 31, -1, 16, 34, 1), ORO)                 # incrustación de oro
    pinta(A, Z(A, 15, 32, -2, 16, 33, 2), ORO)
    if hombrera:  # derecha: hombrera de oro escalonada
        pon(A, Z(A, 10, 38, -5, 17, 41, 5), ORO)
        pon(A, Z(A, 14, 35, -5, 18, 39, 5), ORO)
        pinta(A, Z(A, 10, 39, -5, 18, 40, 5), LAP)
        pinta(A, Z(A, 14, 36, -5, 18, 37, 5), LAP)
        pon(A, Z(A, 18, 36, -2, 19, 38, 2), "cornalina")
        pon(A, Z(A, 12, 41, -3, 16, 42, 3), ORO, 1)
    else:  # izquierda: hombro desnudo, aro de oro y vendas de lino con una punta suelta
        pon(A, Z(A, 10, 31, -4, 17, 34, 4), LINO)
        tono(A, Z(A, 10, 32, -4, 17, 33, 4), -2)
        pon(A, Z(A, 16, 27, 2, 17, 31, 4), LINO, -1)
    pon(A, Z(A, 10, 29, -4, 17, 30, 4), ORO)                   # aro del bíceps
    return A


def brazo_bajo():
    B = lienzo(8.5, 19, -6, 19.5, 33, 6, 43)
    x, y, z = B.xyz
    pon(B, Z(B, 11.5, 22, -2, 15.5, 32, 2), OBS)               # entra en el brazo de arriba
    pon(B, Z(B, 10.5, 22, -3, 16.5, 27, 3), ORO)               # brazalete
    pon(B, Z(B, 9.5, 26, -4, 17.5, 27, 4), ORO, 1)             # boca ancha
    pinta(B, Z(B, 9.5, 23, -4, 17.5, 25, 4), LAP)
    pinta(B, Z(B, 9.5, 23, -1, 17.5, 25, 1), ORO, 1)
    pon(B, Z(B, 16.5, 22, -2, 17.5, 25, 2), ORO, 1)            # placa de fuera
    pon(B, Z(B, 17.5, 25, -1, 18.5, 27, 1), "turquesaOpaca", 1)
    return B


def mano():
    M = lienzo(8.5, 12, -6, 18.5, 24, 6, 45)
    pon(M, Z(M, 11.5, 20, -2, 15.5, 23, 2), OBS)
    pon(M, Z(M, 10.5, 15, -3, 16.5, 21, 3), OBS, 0)            # puño grande
    pon(M, Z(M, 10.5, 14, -3, 16.5, 15, 0), OBS, 0)
    tono(M, Z(M, 10.5, 15, -3, 16.5, 18, -2), -1)
    for xx in (10.5, 12.5, 14.5):                              # garras
        pon(M, Z(M, xx, 12, -4, xx + 1, 15, -3), LINO, 2)
        pon(M, Z(M, xx, 13, -3, xx + 1, 14, -2), LINO, 1)
        tono(M, Z(M, xx + 1, 15, -3, xx + 2, 21, 3), -1)
    pon(M, Z(M, 9.5, 17, -2, 10.5, 20, 1), OBS, 0)             # pulgar
    pon(M, Z(M, 9.5, 15, -3, 10.5, 17, -2), LINO, 2)
    return M


# ───────────── piernas: medio faldellín en cada muslo, canilla de chacal, garra larga ─────────────
def muslo():
    P = lienzo(-1, 9, -8, 11, 26, 8, 51, LINO)
    x, y, z = P.xyz
    pon(P, Z(P, 2, 15, -3, 7, 24, 3), OBS)
    pon(P, Z(P, 1, 11, -3, 8, 15, 4), OBS)                     # rodilla
    pon(P, Z(P, 0, 18, -4, 7, 24, 4), LINO)
    pon(P, Z(P, 0, 15, -5, 8, 18, 5), LINO)
    lino = np.broadcast_to(Z(P, 0, 15, -6, 9, 24, 6), P.m.shape) & (P.m == NUM[LINO])
    tono(P, lino & ((x % 3 == 1) | (z % 3 == 1)), -1.5)        # pliegues
    pinta(P, lino & (y < 16), ORO)
    return P


def canilla():
    Q = lienzo(0, 2, -6, 10, 17, 8, 53)
    pon(Q, Z(Q, 2, 5, -2, 7, 16, 3), OBS)
    pon(Q, Z(Q, 3, 8, 3, 6, 13, 5), OBS, -1)                   # corvejón
    pon(Q, Z(Q, 3, 9, 5, 6, 11, 6), OBS, -1)
    pon(Q, Z(Q, 1, 5, -3, 8, 8, 4), ORO)                       # tobillera
    pinta(Q, Z(Q, 1, 6, -3, 8, 7, 4), LAP)
    pon(Q, Z(Q, 3, 8, -3, 6, 10, -2), ORO, 1)
    pinta(Q, Z(Q, 4, 10, -2, 5, 15, -1), ORO)                  # filete de oro en la espinilla
    return Q


def pata():
    F = lienzo(0, 0, -14, 10, 8, 6, 55)
    pon(F, Z(F, 2, 3, -2, 7, 7, 3), OBS)
    pon(F, Z(F, 1, 0, -8, 8, 3, 4), OBS)
    pon(F, Z(F, 2, 3, -6, 7, 4, 0), OBS, 0)
    pon(F, Z(F, 1, 0, -10, 3, 2, -8), OBS, 0)                  # tres dedos con garra
    pon(F, Z(F, 3, 0, -11, 6, 3, -8), OBS, 0)
    pon(F, Z(F, 6, 0, -10, 8, 2, -8), OBS, 0)
    pon(F, Z(F, 2, 4, -3, 7, 5, 2), ORO)                       # aro del empeine
    pon(F, Z(F, 1, 0, -11, 2, 1, -10), LINO, 2)
    pon(F, Z(F, 4, 0, -13, 5, 1, -11), LINO, 2)
    pon(F, Z(F, 4, 1, -12, 5, 2, -11), LINO, 1)
    pon(F, Z(F, 7, 0, -11, 8, 1, -10), LINO, 2)
    pon(F, Z(F, 3, 0, 4, 6, 3, 5), OBS, -1)                    # espolón
    return F


# ───────────── cola en dos tramos y panel del faldellín ─────────────
def cola():
    L = lienzo(-4, 0, 3, 4, 25, 20, 61)
    pon(L, Z(L, -2, 18, 5, 2, 23, 9), OBS)
    pon(L, Z(L, -2, 16, 8, 2, 21, 12), OBS)
    pon(L, Z(L, -2, 14, 11, 2, 19, 14), OBS)
    D = lienzo(-4, 0, 3, 4, 25, 20, 62)
    pon(D, Z(D, -2, 12, 12, 2, 17, 15), OBS)
    pon(D, Z(D, -3, 6, 12, 3, 13, 17), OBS)                    # mechón
    pon(D, Z(D, -3, 8, 17, 3, 11, 18), OBS, 1)
    pon(D, Z(D, -2, 3, 13, 2, 7, 17), OBS, 1)
    pon(D, Z(D, -1, 1, 14, 1, 4, 16), LINO, 1)                 # punta clara
    pon(D, Z(D, -3, 13, 11, 3, 15, 16), ORO)                   # aro
    pinta(D, Z(D, -3, 13, 13, 3, 15, 14), LAP)
    tono(D, Z(D, -3, 7, 12, -2, 12, 17), 1)
    return L, D


def panel():
    N = lienzo(-6, 4, -11, 6, 24, -5, 63, ORO)
    x, y, z = N.xyz
    pon(N, Z(N, -3, 11, -8, 3, 22, -6), ORO)
    pon(N, Z(N, -2, 9, -8, 2, 11, -6), ORO)
    pon(N, Z(N, -1, 7, -8, 1, 9, -6), "cornalina")
    dentro = Z(N, -2, 10, -8, 2, 21, -7)
    franjas(N, dentro, LAP, ORO, 1, 2, 0)
    pinta(N, Z(N, -1, 14, -8, 1, 16, -7), "turquesaOpaca", 1)
    return N


# ───────────── báculo del disco solar partido ─────────────
def baculo():
    ax, ay = 13.5, 22 - .15 * 22          # eje del mango: pasa por el puño
    W = lienzo(ax - 3, ay - 11, -43, ax + 3, ay + 11, 25, 71, ORO)
    x, y, z = W.xyz
    dx, dy = x + .5 - ax, y + .5 - ay
    pon(W, (np.abs(dx) < 1) & (np.abs(dy) < 1) & (z >= -25) & (z < 22), ORO)                    # mango
    franjas(W, (z >= -25) & (z < 22), ORO, LAP, 2, 4, 2)
    pinta(W, (z >= -4) & (z < 4), LINO, -1)                                                    # empuñaduras de lino
    pinta(W, (z >= 8) & (z < 13), LINO, -1)
    for z0 in (-8, 4, 14):                                                                     # anillos
        pon(W, (np.abs(dx) < 2) & (np.abs(dy) < 2) & (z >= z0) & (z < z0 + 2), ORO, 1)
    pon(W, (np.abs(dx) < 2) & (np.abs(dy) < 2) & (z >= 18) & (z < 22), LAP)                    # contera con horquilla
    pon(W, (np.abs(dx) < 1) & (np.abs(dy) >= 1) & (np.abs(dy) < 3) & (z >= 20) & (z < 25), ORO, 1)
    # disco: la mitad de arriba se corrió un cubito; por la rajadura sale la luz
    cz = -32
    dz = z + .5 - cz
    zig = np.where(dz < -3, 1.5, np.where(dz < 1, -.5, np.where(dz < 4, 1.5, -.5)))
    arriba = dy > zig
    dzs = dz + np.where(arriba, 1, 0)
    r = np.sqrt(dy ** 2 + dzs ** 2)
    raja = (np.abs(dy - zig) < 1) | ((np.abs(dy - zig) < 2) & (np.abs(dz - 1) < 1) | (np.abs(dy - zig) < 2) & (np.abs(dz + 3) < 1) | (np.abs(dy - zig) < 2) & (np.abs(dz - 4) < 1))
    pon(W, (r < 7.6) & (r >= 5) & (np.abs(dx) < 2) & ~raja, ORO)
    pon(W, (r < 5) & (np.abs(dx) < 1) & ~raja, ORO, 1)
    pon(W, (r < 2.2) & (np.abs(dx) < 2) & ~raja, ORO, 2)
    pon(W, (r < 6.2) & (np.abs(dx) < 1) & raja, "verde")
    pinta(W, (r >= 5) & (r < 6) & (np.abs(dx) >= 1), LAP, 0, ORO)
    # cuernos que abrazan el disco
    a = np.abs(dy)
    cu = ((a >= 1) & (a < 6) & (z >= -26) & (z < -23)) | ((a >= 5) & (a < 8) & (z >= -28) & (z < -24)) | ((a >= 8) & (a < 10) & (z >= -37) & (z < -26)) | ((a >= 7) & (a < 9) & (z >= -40) & (z < -36)) | ((a >= 6) & (a < 8) & (z >= -42) & (z < -39))
    pon(W, cu & (np.abs(dx) < 1) & (W.m == 0), ORO, 1)
    pon(W, (np.abs(dx) < 2) & (np.abs(dy) < 3) & (z >= -27) & (z < -24), ORO)
    pinta(W, (np.abs(dy) < 2) & (z >= -26) & (z < -25), "cornalina")
    return W


def esquirlas():
    """Pedazos del disco que giran despacio frente a sus dos caras."""
    ax, ay, cz = 13.5, 22 - .15 * 22, -32
    S = lienzo(ax - 5, ay - 6, cz - 6, ax + 5, ay + 6, cz + 6, 73, ORO)
    x, y, z = S.xyz
    dx, dy, dz = x + .5 - ax, y + .5 - ay, z + .5 - cz
    for lado, (a, b), (c, d) in ((1, (3, 2), (-3, -1)), (-1, (-2, 3), (2, -3))):
        cara = (dx * lado >= 3) & (dx * lado < 5)
        pon(S, cara & (np.abs(dy - a) < 1) & (np.abs(dz - b) < 1), ORO, 1)
        pon(S, (dx * lado >= 3) & (dx * lado < 4) & (np.abs(dy - c) < 1) & (np.abs(dz - d) < 1), "verde")
    return S, (ax, ay, cz)


def armar():
    C.partes.clear()
    C.parte("Head", cabeza())
    C.parte("UpperTorso", pecho())
    C.parte("LowerTorso", cadera())
    C.parte("RightUpperArm", brazo_alto(True))
    C.parte("LeftUpperArm", brazo_alto(False), espejo=True)
    C.par("LowerArm", brazo_bajo())
    C.par("Hand", mano())
    C.par("UpperLeg", muslo())
    C.par("LowerLeg", canilla())
    C.par("Foot", pata())
    C.arma(baculo())
    es, centro = esquirlas()
    C.extra("Esquirla", "Arma", centro, es, flota=dict(eje=(1, 0, 0), gira=1.6, sube=0.6, fase=0))
    c1, c2 = cola()
    C.extra("Cola", "LowerTorso", (0, 21, 6), c1, cuelga=dict(punta=(0, -5, 8), tope=45, dura=75, atras=True))
    C.extra("ColaPunta", "Cola", (0, 16, 13), c2, cuelga=dict(punta=(0, -13, 2), tope=55, dura=45, atras=True))
    C.extra("Panel", "LowerTorso", (0, 22, -7), panel(), cuelga=dict(punta=(0, -15, 0), tope=40, dura=70))
    return C




def fotos():
    """Las tres fotos de entrega, de la versión que se acaba de exportar."""
    import mueve
    from fotos import vistas
    vistas(TIPO)
    mueve.uno(TIPO)
    E = mueve.escena([(TIPO, 0, 0, [("espera", 2.4)], 0)])
    mueve.hoja(E, f"sal/{TIPO}_frente.png", momentos=[2.0], columnas=1, tam=(1000, 1000), vista=(28, 8))


if __name__ == "__main__":
    import sys
    f = armar().exportar("sal")
    print(TIPO, f["triangulos"], "triángulos,", len(f["piezas"]), "mallas, textura", C.W, "×", C.H)
    if "fotos" in sys.argv:
        fotos()
