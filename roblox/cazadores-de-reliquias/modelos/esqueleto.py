"""ESQUELETO DE GUERRA: soldado muerto del Señor de la Guerra (nivel 15, 7 studs = 56 cubitos).
Huesos gordos de bloques: calavera grande con mandíbula de dientes cuadrados y brasas en las cuencas, costillar abierto con un corazón de
brasa, columna y pelvis a la vista. Casco oxidado y partido con cresta rojo sangre (la cola ondea), una hombrera de hierro negro con filo
de oro viejo, faldón rojo roto adelante y atrás, grebas de hierro y un hacha doble gigantesca con grietas de brasa y mango de hueso.
    python esqueleto.py            → sal/Esqueleto.glb/.json/_color.png
    python esqueleto.py fotos      → además sal/Esqueleto_vistas.png, _frente.png y _mueve.jpg
"""
import sys
from chico import *

material("hueso", Material(["#261C15", "#3F3024", "#5C4A36", "#7C674B", "#9B8563", "#B7A27D", "#CDBB98", "#DFD1B2", "#EEE4CB"], base=4, ruido=.5, filo=.9))
material("hierro", Material(["#0B0D12", "#14171F", "#1F242F", "#2D3442", "#3F4859", "#566175", "#74819A", "#8F9CB4", "#AAB5C8"], base=3, metal=.25, rugoso=.5, ruido=.45, filo=1.3))   # el del jefe
material("obsidiana", Material(["#07060D", "#0F0B1A", "#191329", "#241B3B", "#31264F", "#423468", "#54437E", "#665494"], base=3, metal=.15, rugoso=.52, ruido=.5, filo=1.2))
material("oroViejo", Material(["#2B1704", "#4D2C08", "#74490E", "#9A6A17", "#BB8A22", "#D3A534", "#E2BA4C", "#EDCB68", "#F4DA84"], base=4, metal=.2, rugoso=.5, ruido=.45, filo=1.1))
material("tela", Material(["#16040A", "#2A0710", "#450B16", "#63101B", "#831820", "#A32426", "#BE3A30", "#D45A42"], base=4, ruido=.4, filo=.7))                 # rojo sangre
material("oxido", Material(["#2A160D", "#40200F", "#5A2D12", "#763C17", "#8F4E1E", "#A6632A"], base=3, ruido=.8, filo=.8))
material("negro", Material(["#040306", "#08060A", "#0E0A0E", "#171012"], base=1, ruido=.2, filo=.2))
material("madera", Material(["#22150C", "#372212", "#4D311A", "#654324", "#7E5830"], base=3, ruido=.4))
material("brasa", Material(luz="#FF6A1E", derrame=2, fuerza=.5))
material("brasaClara", Material(luz="#FFB02E", derrame=1, fuerza=.4))


def _i(L, a):
    o = L.origen
    return [int(round(v - o[k % 3])) for k, v in enumerate(a)]


def caja(L, x0, y0, z0, x1, y1, z1, mat, tono=0):
    """Caja en medidas del modelo (no de la rejilla)."""
    return L.caja(*_i(L, (x0, y0, z0, x1, y1, z1)), mat, tono)


def par(L, x0, y0, z0, x1, y1, z1, mat, tono=0):
    """La caja y su espejo en X."""
    caja(L, -x1, y0, z0, -x0, y1, z1, mat, tono)
    return caja(L, x0, y0, z0, x1, y1, z1, mat, tono)


def tono(L, x0, y0, z0, x1, y1, z1, d):
    a = _i(L, (x0, y0, z0, x1, y1, z1))
    L.t[a[0]:a[3], a[1]:a[4], a[2]:a[5]] += d


def oxidar(L, cuanto=.62, semilla=3, de="hierro"):
    """Manchas de óxido sobre el hierro."""
    r = ruido3(L.m.shape, 5, semilla) * .7 + ruido3(L.m.shape, 2.2, semilla + 1) * .3
    L.m[(L.m == NUM[de]) & (r > cuanto)] = NUM["oxido"]


C = Cuerpo("Esqueleto", raiz=(0, 22, 0), cintura=(0, 25, 0), cuello=(0, 41, 0), hombro=(10, 38, 0), codo=(12, 30, 0), muneca=(12, 22, 0),
           cadera=(4, 22, 0), rodilla=(4, 12, 0), tobillo=(4, 3, 0))

# ───────────── CALAVERA con casco partido y cresta ─────────────
H = Lienzo(26, 34, 28, (-13, 36, -13), semilla=31)
H.dentro = NUM["negro"]
cr = caja(H, -8, 48, -8, 8, 59, 8, "hueso"); H.bisel(cr.c, 2)
caja(H, -7, 49, -7, 7, 57, 6, "negro")                         # hueca por dentro
par(H, 2, 50, -8, 6, 54, -5, None)                             # cuencas
par(H, 2, 53, -8, 3, 54, -7, "hueso", -1)                      # ceño: la cuenca se inclina hacia la nariz
par(H, 5, 50, -8, 6, 51, -7, "hueso", -1)
par(H, 3, 51, -6, 5, 53, -5, "brasa")                          # brasas al fondo
par(H, 3, 51, -6, 4, 52, -5, "brasaClara")
par(H, 3, 50, -6, 4, 51, -5, "brasa")
caja(H, -1, 48, -8, 1, 50, -6, None); caja(H, -2, 47, -8, 2, 49, -6, None)      # nariz
caja(H, -8, 54, -9, 8, 56, -8, "hueso", 1)                     # arco de las cejas
caja(H, -1, 54, -9, 1, 55, -8, None)
par(H, 5, 46, -9, 9, 49, -5, "hueso", 1)                       # pómulos
par(H, 7, 44, -6, 9, 50, 1, "hueso", -1)                       # la quijada sube a la sien
mx = caja(H, -7, 46, -8, 7, 48, 1, "hueso")                    # maxilar
caja(H, -6, 43, -7, 6, 46, -1, "negro")                        # boca
for x in (-7, -4, -1, 2, 5):                                   # dientes cuadrados, arriba y abajo
    caja(H, x, 44, -9, x + 2, 46, -7, "hueso", 2)
for x in (-6, -3, 0, 3):
    caja(H, x, 41, -9, x + 2, 43, -7, "hueso", 2)
caja(H, 3, 41, -9, 5, 43, -7, None)                            # le falta uno
caja(H, 2, 44, -9, 4, 46, -7, "oroViejo", 1)                   # y tiene uno de oro
md = caja(H, -7, 38, -9, 7, 41, -3, "hueso", -1); H.bisel(md.c, 1, "z")      # mandíbula
caja(H, -3, 37, -9, 3, 38, -5, "hueso", -2)
par(H, 5, 38, -5, 8, 45, 0, "hueso", -1)
tono(H, -7, 40, -9, 7, 41, -8, 1)
cr.grieta("frente", 4, 2, 1, 1, 6, semilla=4)
# casco: cúpula de hierro oxidado con ribete de oro viejo, partido del lado izquierdo
dm = caja(H, -9, 56, -9, 9, 63, 9, "hierro"); H.bisel(dm.c, 3)
caja(H, -8, 56, -8, 8, 59, 8, "hueso")
caja(H, -9, 56, -9, 9, 58, 9, "oroViejo", -1); caja(H, -8, 56, -8, 8, 58, 8, "hueso")     # ribete
caja(H, -9, 57, -9, 9, 58, 9, "hierro", 2); caja(H, -8, 57, -8, 8, 58, 8, "hueso")
caja(H, -4, 56, -10, 4, 59, -8, "hierro", 1)                   # frontal en punta
caja(H, -2, 55, -10, 2, 56, -8, "hierro", 1); caja(H, -4, 58, -10, 4, 59, -9, "oroViejo")
caja(H, -1, 59, -10, 1, 61, -9, "oroViejo", 1)
for z in (-6, 0, 5):                                           # remaches
    caja(H, 9, 59, z, 10, 60, z + 1, "oroViejo", 2)
caja(H, 8, 45, -5, 10, 57, 3, "hierro")                        # carrillera: sólo le queda la derecha
caja(H, 8, 44, -3, 10, 45, 1, "hierro")
caja(H, 10, 53, -2, 11, 55, 0, "oroViejo")
caja(H, 8, 45, -5, 10, 46, 3, "oroViejo", -1); caja(H, 8, 44, -3, 10, 45, 1, "oroViejo", -1)
# el tajo que lo partió: le falta todo el cuarto de adelante a su izquierda y se le ve el cráneo rajado
for a in ((-10, 56, -10, -3, 64, 0), (-3, 59, -10, -1, 64, -6), (-10, 56, 0, -6, 64, 3), (-6, 60, 0, -4, 64, 2), (-10, 60, 3, -7, 64, 6), (-3, 61, -6, -2, 64, -3)):
    caja(H, *a, None)
cz = caja(H, -8, 56, -8, -1, 61, 4, "hueso"); H.bisel(cz.c, 2, "xz")
caja(H, -8, 60, -8, -6, 61, 4, None); caja(H, -8, 60, -8, -1, 61, -6, None)
caja(H, -1, 56, -8, 0, 59, 0, "hueso", -2)
for a in ((-5, 60, -7, -4, 61, 2), (-4, 60, -4, -2, 61, -3), (-7, 59, -1, -5, 60, 0), (-4, 57, -9, -3, 60, -8)):     # rajadas del cráneo
    tono(H, *a, -5)
caja(H, -3, 56, -9, -1, 59, -8, "hierro", 2); caja(H, -1, 59, -9, 0, 63, -5, "hierro", 3)      # canto roto del casco, levantado
oxidar(H, .63, 7)
# cresta: riel de hierro y penacho rojo sangre
caja(H, -1, 62, -10, 1, 63, 11, "hierro", 1)
for z0, z1, y1 in ((-10, -7, 67), (-7, -2, 68), (-2, 4, 68), (4, 8, 67), (8, 12, 65)):
    caja(H, -3, 63, z0, 3, y1 - 1, z1, "tela", -1)
    caja(H, -2, 62, z0, 2, y1, z1, "tela")
for z in range(-9, 12, 3):
    tono(H, -2, 62, z, 2, 68, z + 1, -2)
caja(H, -2, 60, 9, 2, 63, 12, "tela", -1)
tono(H, -2, 65, -10, 2, 68, 12, 1)
C.parte("Head", H)

# ───────────── COSTILLAR abierto, corazón de brasa, clavículas y hombrera ─────────────
T = Lienzo(44, 30, 30, (-22, 22, -14), semilla=32)
T.dentro = NUM["negro"]
caja(T, -6, 26, -4, 6, 39, 4, "negro")                         # sombra de adentro
for y in range(25, 41, 3):                                     # columna
    caja(T, -2, y, 3, 2, y + 2, 7, "hueso", -1)
    caja(T, -1, y, 7, 1, y + 2, 9, "hueso", 1)
caja(T, -1, 25, 4, 1, 41, 6, "hueso", -3)
for y, w, d, ancho in ((35, 9, 6, 2), (31, 9, 6, 4), (27, 8, 5, 5)):          # costillas: tres aros gordos con hueco entre uno y otro
    par(T, w - 2, y, -d + 1, w, y + 2, 5, "hueso")
    par(T, 2, y, 4, w, y + 2, 6, "hueso", -1)
    par(T, ancho, y, -d, w - 1, y + 2, -d + 2, "hueso", 1)
    par(T, ancho, y, -d, ancho + 1, y + 1, -d + 2, None)        # punta de la costilla
caja(T, -2, 33, -6, 2, 41, -4, "hueso", 1)                     # esternón
caja(T, -1, 32, -6, 1, 33, -4, "hueso")
for y in (34, 37):
    tono(T, -2, y, -6, 2, y + 1, -5, -3)
caja(T, -9, 31, -5, -6, 33, 2, None)                           # una costilla rota a su izquierda
caja(T, -8, 31, -1, -6, 33, 2, "hueso", -2)
caja(T, -4, 26, -4, 4, 33, 0, None)                            # hueco del corazón
caja(T, -2, 27, -3, 2, 32, 0, "brasa")
caja(T, -3, 28, -3, 3, 31, 0, "brasa")
caja(T, -1, 28, -4, 1, 31, -3, "brasaClara")
caja(T, -2, 29, -4, 2, 30, -3, "brasaClara")
cl = caja(T, -11, 38, -4, 11, 41, 4, "hueso"); T.bisel(cl.c, 1)   # clavículas
caja(T, -2, 40, -2, 2, 44, 3, "hueso", -2)                     # cuello
tono(T, -1, 38, -4, 1, 41, -3, -3)
# hombrera de hierro negro, de tres launas, con filo de oro viejo y un pico
for k, (x0, x1, y0, y1, zz) in enumerate(((8, 21, 36, 41, 7), (9, 19, 41, 45, 6), (10, 17, 45, 48, 5))):
    b = caja(T, x0, y0, -zz, x1, y1, zz, "hierro" if k != 1 else "obsidiana", k)
    T.bisel(b.c, 1, "y")
    caja(T, x0, y0, -zz, x1, y0 + 1, zz, "oroViejo")
    caja(T, x0 + 1, y0, -zz + 1, x1 - 1, y0 + 1, zz - 1, "hierro", -2)
caja(T, 12, 48, -2, 16, 50, 2, "hierro", 1); caja(T, 13, 50, -1, 15, 54, 1, "oroViejo")     # pico
for z in (-5, 0, 4):
    caja(T, 21, 38, z, 22, 40, z + 1, "oroViejo", 2)           # remaches
caja(T, 14, 42, -7, 16, 44, -6, "brasa"); caja(T, 15, 39, -8, 16, 42, -7, "brasa"); caja(T, 16, 37, -8, 17, 39, -7, "brasa")    # grieta de brasa
caja(T, -13, 39, 2, -3, 42, 6, "oroViejo", -1)                 # broche de la media capa, hombro izquierdo
caja(T, -12, 40, -5, -9, 42, 2, "tela", -1)
# dos flechas viejas clavadas en la espalda, a su derecha
for x, y, dx in ((6, 35, 1), (4, 29, 1)):
    for k in range(7):
        caja(T, x + dx * (k // 3), y + k // 2, 6 + k, x + dx * (k // 3) + 1, y + k // 2 + 1, 7 + k, "madera", 1)
    caja(T, x + dx * 2 - 1, y + 2, 11, x + dx * 2 + 2, y + 5, 13, "tela", 2)
C.parte("UpperTorso", T)

# ───────────── PELVIS y columna lumbar ─────────────
B = Lienzo(24, 20, 22, (-12, 12, -11), semilla=33)
B.dentro = NUM["negro"]
for y in (22, 25):
    caja(B, -2, y, 1, 2, y + 2, 6, "hueso", -1)
    caja(B, -3, y, 2, 3, y + 2, 5, "hueso")
caja(B, -1, 21, 2, 1, 29, 5, "hueso", -3)
pv = caja(B, -8, 17, -4, 8, 23, 5, "hueso"); B.bisel(pv.c, 2)
par(B, 5, 21, -4, 9, 26, 5, "hueso", 1)                        # alas de la pelvis
par(B, 6, 25, -3, 9, 27, 4, "hueso", 1)
caja(B, -3, 17, -5, 3, 20, 6, None)                            # arco entre las piernas
caja(B, -5, 23, -4, 5, 27, 1, None)
par(B, 4, 18, -5, 6, 20, -3, "negro")                          # agujeros
caja(B, -2, 20, -5, 2, 23, -3, "hueso", -1)
caja(B, -9, 21, -5, 9, 23, 6, "hierro")                        # cinturón de hierro
caja(B, -9, 22, -5, 9, 23, 6, "oroViejo", -1)
hb = caja(B, -3, 20, -7, 3, 25, -5, "oroViejo")                # hebilla: rombo del jefe
caja(B, -3, 20, -7, -2, 21, -5, None); caja(B, 2, 20, -7, 3, 21, -5, None); caja(B, -3, 24, -7, -2, 25, -5, None); caja(B, 2, 24, -7, 3, 25, -5, None)
caja(B, -1, 21, -7, 1, 24, -6, "tela", 2)
oxidar(B, .66, 5)
C.parte("LowerTorso", B)

# ───────────── BRAZOS de hueso: húmero gordo, cúbito y radio, mano de garra ─────────────
A = Lienzo(12, 17, 10, (6, 27, -5), semilla=34)
A.dentro = NUM["negro"]
k = caja(A, 8, 35, -4, 16, 42, 4, "hueso", 1); A.bisel(k.c, 2)     # cabeza del húmero
caja(A, 9, 28, -3, 15, 37, 3, "hueso")
tono(A, 9, 32, -3, 15, 33, 3, -2)
caja(A, 10, 30, -4, 14, 34, -3, "hueso", -2); caja(A, 10, 30, 3, 14, 34, 4, "hueso", -2)
C.par("UpperArm", A)

G = Lienzo(14, 16, 12, (5, 18, -6), semilla=35)
G.dentro = NUM["negro"]
k = caja(G, 9, 27, -3, 15, 33, 3, "hueso", 1); G.bisel(k.c, 1)     # codo
caja(G, 8, 21, -2, 11, 29, 2, "hueso")                         # cúbito y radio, con luz entre los dos
caja(G, 13, 21, -2, 16, 29, 2, "hueso", -1)
br = caja(G, 7, 20, -3, 17, 26, 3, "hierro"); G.bisel(br.c, 1, "y")   # brazal
caja(G, 7, 25, -3, 17, 26, 3, "oroViejo"); caja(G, 8, 25, -2, 16, 26, 2, "negro")
caja(G, 7, 20, -3, 17, 21, 3, "oroViejo", -1)
caja(G, 17, 22, -1, 18, 24, 1, "oroViejo", 1)
oxidar(G, .64, 9)
C.par("LowerArm", G)

N = Lienzo(14, 14, 15, (5, 11, -7.5), semilla=36)
N.dentro = NUM["negro"]
caja(N, 9, 20, -3.5, 15, 24, 3.5, "hueso", -2)                 # carpo
caja(N, 8, 15, -5.5, 14, 22, 5.5, "hueso", -1)                 # palma
for z in (-5.5, -2.5, .5, 3.5):                                # cuatro dedos largos de falanges, con garra oscura
    caja(N, 12, 13, z, 17, 21, z + 2, "hueso", 1)
    caja(N, 9, 12, z, 14, 14, z + 2, "hueso")
    caja(N, 8, 13, z, 10, 17, z + 2, "hueso", 1)
    caja(N, 8, 16, z, 9, 18, z + 2, "hueso", -4)
    tono(N, 12, 17, z, 17, 18, z + 2, -3)
    tono(N, 16, 13, z, 17, 21, z + 2, 1)
caja(N, 9, 18, -7.5, 14, 21, -5.5, "hueso", 1)                 # pulgar
caja(N, 9, 16, -7.5, 11, 18, -5.5, "hueso", 2)
caja(N, 9, 15, -7.5, 10, 16, -5.5, "hueso", -4)
C.par("Hand", N)

# ───────────── PIERNAS: fémur, greba de hierro con rodillera y pie de hueso ─────────────
P = Lienzo(10, 18, 10, (-1, 9, -5), semilla=37)
P.dentro = NUM["negro"]
k = caja(P, 0, 19, -4, 8, 26, 4, "hueso", 1); P.bisel(k.c, 2)      # cabeza del fémur
caja(P, 1, 10, -3, 7, 21, 3, "hueso")
tono(P, 1, 17, -3, 7, 18, 3, -2)
caja(P, 2, 14, -4, 6, 19, -3, "hueso", 1)
C.par("UpperLeg", P)

Q = Lienzo(12, 18, 14, (-2, 1, -8), semilla=38)
Q.dentro = NUM["negro"]
g = caja(Q, 0, 3, -4, 8, 15, 4, "hierro"); Q.bisel(g.c, 1, "y")
caja(Q, 1, 11, -3, 7, 15, 3, None)                             # por aquí entra el fémur
caja(Q, 1, 10, -3, 7, 11, 3, "negro")
caja(Q, 0, 14, -4, 8, 15, 4, "oroViejo"); caja(Q, 1, 14, -3, 7, 15, 3, None)
rd = caja(Q, 1, 10, -6, 7, 17, -4, "hierro", 1)                 # rodillera en punta
caja(Q, 1, 16, -6, 2, 17, -4, None); caja(Q, 6, 16, -6, 7, 17, -4, None)
caja(Q, 2, 11, -7, 6, 16, -6, "obsidiana", 1)
caja(Q, 3, 12, -7, 5, 15, -6, "oroViejo")
caja(Q, 3, 3, -5, 5, 11, -4, "hierro", 2)                      # arista de la espinilla
caja(Q, 0, 3, -4, 8, 4, 4, "oroViejo", -1)
caja(Q, 0, 7, -5, 8, 8, 4, "hierro", -3)                       # correa
caja(Q, 8, 6, -1, 9, 9, 1, "oroViejo", 1)
oxidar(Q, .62, 4)
C.par("LowerLeg", Q)

F = Lienzo(12, 8, 22, (-2, 0, -13), semilla=39)
F.dentro = NUM["negro"]
caja(F, 1, 0, -1, 7, 4, 5, "hueso", -1)                        # talón
caja(F, 0, 0, -6, 8, 3, 1, "hueso")                            # empeine
for x, z in ((0, -10), (3, -11), (6, -10)):                     # tres dedos con garra
    caja(F, x, 0, z, x + 2, 2, -5, "hueso", 1)
    caja(F, x, 0, z - 1, x + 2, 1, z, "hueso", 3)
    tono(F, x, 0, -8, x + 2, 2, -7, -3)
caja(F, 1, 3, -5, 7, 5, 3, "hierro")                           # placa del empeine
caja(F, 1, 4, -5, 7, 5, -4, "oroViejo")
caja(F, 2, 5, -2, 6, 6, 2, "hierro", 1)
oxidar(F, .62, 6)
C.par("Foot", F)

# ───────────── HACHA DOBLE: hierro negro con grietas de brasa y mango de hueso ─────────────
W = Lienzo(7, 38, 74, (8.5, 0, -54), semilla=40)
W.dentro = NUM["hierro"]
caja(W, 10.5, 17, -38, 13.5, 20, 15, "hueso", -1)              # mango: un hueso largo
for z in (-20, -14, 6):
    tono(W, 10.5, 17, z, 13.5, 20, z + 1, -3)
k = caja(W, 9.5, 16, 13, 14.5, 21, 18, "hueso", 1); W.bisel(k.c, 1)   # cóndilo de remate
caja(W, 9.5, 18, 15, 14.5, 19, 18, "hueso", -3)
for z0, z1 in ((-4, 4), (8, 11)):                              # vendas rojas donde agarra
    caja(W, 10.5, 17, z0, 13.5, 20, z1, "tela", -1)
    for z in range(z0, z1, 2):
        tono(W, 10.5, 17, z, 13.5, 20, z + 1, 2)
caja(W, 9.5, 16, -24, 14.5, 21, -22, "oroViejo")               # casquillo
caja(W, 9.5, 14, -38, 14.5, 23, -24, "obsidiana", 1)           # ojo del hacha
caja(W, 9.5, 14, -38, 14.5, 23, -37, "oroViejo"); caja(W, 9.5, 14, -25, 14.5, 23, -24, "oroViejo")
caja(W, 10.5, 17, -44, 13.5, 20, -38, "hierro", 2); caja(W, 11.5, 18, -49, 12.5, 19, -44, "oroViejo", 1)     # pico
for x in (9.5, 13.5):                                          # rombo de brasa en el ojo, por los dos lados
    caja(W, x, 17, -33, x + 1, 20, -29, "brasa"); caja(W, x, 16, -32, x + 1, 21, -30, "brasa"); caja(W, x, 18, -32, x + 1, 19, -30, "brasaClara")
HOJA = """
...........########...........
..........##########..........
.........############.........
.......################.......
.....####################.....
...########################...
.############################.
##############################
##############################
.############################.
...########################...
......##################......
...........########...........
"""
GRIETA = """
..............................
..............b...............
.............b.b..............
............b...b.............
...........b.....b....b.......
.........bb......b...b........
........b.........b.b.........
.......b..........bb..........
......b............b..........
.....b..............b.........
..............................
..............................
..............................
"""
filas, grietas = HOJA.strip("\n").split("\n"), GRIETA.strip("\n").split("\n")
for arriba in (False, True):
    for v, fila in enumerate(filas):
        y = (23 + v) if arriba else (13 - v)
        for u, ch in enumerate(fila):
            if ch != "#":
                continue
            z = -46 + u
            if arriba and (u > 23 and v > 4):
                continue                                        # a la hoja de arriba le falta un cuerno: se lo volaron
            borde = v >= len(filas) - 1 or filas[v + 1][u] != "#" or (v + 2 < len(filas) and filas[v + 2][u] != "#" and v > 5)
            if borde:
                caja(W, 11.5, y, z, 12.5, y + 1, z + 1, "hierro", 4)           # filo: delgado y claro
            else:
                caja(W, 10.5, y, z, 13.5, y + 1, z + 1, "hierro", 0 if v > 2 else -1)
                if grietas[v][u] == "b" and not (arriba and u > 17):
                    caja(W, 10.5, y, z, 11.5, y + 1, z + 1, "brasa"); caja(W, 12.5, y, z, 13.5, y + 1, z + 1, "brasa")
for z0, y0, w, h in ((-40, 2, 2, 2), (-31, 1, 3, 1), (-24, 3, 2, 2), (-42, 33, 2, 2), (-34, 35, 2, 1)):     # mellas
    caja(W, 9.5, y0, z0, 14.5, y0 + h, z0 + w, None)
oxidar(W, .68, 8)
C.arma(W)

# ───────────── LO QUE CUELGA: cola del penacho y faldón roto ─────────────
def tira(origen, x0, x1, y0, y1, z, g, semilla, picos, oro=()):
    L = Lienzo(int(x1 - x0 + 4), int(y1 - y0 + 4), g + 4, origen, semilla)
    L.dentro = NUM["tela"]
    caja(L, x0, y0, z, x1, y1, z + g, "tela")
    for x, h in picos:
        caja(L, x, y0, z, x + 1, y0 + h, z + g, None)
    for a in oro:
        caja(L, *a, "oroViejo")
    tono(L, x0, y0, z, x0 + 1, y1, z + g, -2); tono(L, x1 - 1, y0, z, x1, y1, z + g, -2)
    return L


K1 = tira((-4, 48, 7), -2, 2, 50, 63, 9, 3, 41, [])
K2 = tira((-4, 36, 7), -2, 2, 38, 52, 9, 2, 42, [(-2, 3), (0, 5), (1, 2)])
for z in range(0, 1):
    for x in (-1, 1):
        tono(K1, x, 50, 9, x + 1, 63, 12, -2); tono(K2, x, 38, 9, x + 1, 52, 11, -2)
C.extra("Penacho", "Head", (0, 62, 10.5), K1, cuelga=dict(punta=(0, -12, 2), tope=60, dura=40, atras=True))
C.extra("Penacho2", "Penacho", (0, 51, 10.5), K2, cuelga=dict(punta=(0, -13, 1), tope=55, dura=32, atras=False))

FF = tira((-7, 4, -9), -5, 5, 7, 22, -7, 2, 43, [(-5, 4), (-4, 2), (-1, 3), (0, 6), (1, 5), (4, 3)])
# galón del jefe: flechas de oro viejo
for y0 in (12, 16):
    for d in range(4):
        caja(FF, -d - 1, y0 + d, -8, -d, y0 + d + 2, -7, "oroViejo"); caja(FF, d, y0 + d, -8, d + 1, y0 + d + 2, -7, "oroViejo")
caja(FF, -5, 20, -8, 5, 22, -7, "oroViejo", -1)
FA = tira((-8, 2, 4), -6, 6, 5, 22, 6, 2, 44, [(-6, 5), (-5, 3), (-2, 2), (-1, 4), (2, 7), (3, 6), (5, 2)])
caja(FA, -6, 20, 8, 6, 22, 9, "oroViejo", -1)
caja(FA, -3, 9, 6, -1, 13, 9, None)                            # agujero
CP = tira((-15, 18, 4), -13, -3, 21, 41, 6, 2, 45, [(-13, 6), (-12, 3), (-10, 2), (-9, 5), (-8, 8), (-6, 3), (-5, 1), (-4, 4)])
caja(CP, -10, 30, 6, -8, 34, 8, None)                          # agujeros de la media capa
caja(CP, -6, 25, 6, -5, 28, 8, None)
for y in (37, 38):
    tono(CP, -13, y, 6, -3, y + 1, 8, -2)
C.extra("Capa", "UpperTorso", (-8, 40, 6), CP, cuelga=dict(punta=(0, -18, 1), tope=60, dura=38, atras=True))
C.extra("FaldonF", "LowerTorso", (0, 22, -6), FF, cuelga=dict(punta=(0, -15, -.5), tope=40, dura=60, atras=False))
C.extra("FaldonA", "LowerTorso", (0, 22, 7), FA, cuelga=dict(punta=(0, -17, .5), tope=55, dura=45, atras=True))


def fotos(todas=True):
    import subprocess
    from fotos import vistas
    from mueve import escena, hoja
    vistas("Esqueleto")
    if todas:
        subprocess.run([sys.executable, "mueve.py", "Esqueleto"], check=True)
        E = escena([("Esqueleto", 0, 0, [("espera", 1.2), ("hace", "golpe", .7)])])
        hoja(E, "sal/Esqueleto_frente.png", momentos=[.3], columnas=1, tam=(1000, 1000), vista=(-24, 7), zoom=.9)


def zoom():
    """Hoja de trabajo: la guardia y un hachazo, de cerca y por varios lados."""
    import os
    from mueve import escena, hoja
    from PIL import Image
    E = escena([("Esqueleto", 0, 0, [("espera", 1.0), ("hace", "golpe", .7)])])
    fs = []
    for i, (v, t) in enumerate(((("frente"), .8), ((-35, 8), .8), ("lado", .8), ("atras", .8), ((-35, 8), 1.35), ((30, 8), 1.72))):
        fs.append(Image.open(hoja(E, f"sal/Esqueleto_z{i}.jpg", momentos=[t], columnas=1, tam=(560, 600), vista=v, zoom=1.0)))
    Hh = Image.new("RGB", (560 * 3, 600 * 2))
    for i, f in enumerate(fs):
        Hh.paste(f, (i % 3 * 560, i // 3 * 600))
    Hh.save("sal/Esqueleto_zoom.jpg", quality=90)
    for i in range(6):
        os.remove(f"sal/Esqueleto_z{i}.jpg")


if __name__ == "__main__":
    C.exportar("sal")
    if "fotos" in sys.argv:
        fotos()
    if "zoom" in sys.argv:
        zoom()
