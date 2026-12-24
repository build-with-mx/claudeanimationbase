"""SAQUEADOR: ladrón de tumbas, el primer enemigo del juego (nivel 1, 6 studs = 48 cubitos).
Capucha honda de punta caída, bufanda roja que le tapa la cara (sólo dos ojos amarillos en la sombra), chaleco de cuero con correas
cruzadas y hebilla de oro, guantes enormes, una hombrera de piedra robada a una estatua (todavía le brilla el símbolo), costal de botín
a reventar (monedas, copa e idolillo de oro), babuchas de punta enroscada y una cimitarra mellada demasiado grande.
    python saqueador.py            → sal/Saqueador.glb/.json/_color.png
    python saqueador.py fotos      → además sal/Saqueador_vistas.png, _frente.png y _mueve.jpg
"""
import sys
from chico import *

material("rojo", Material(["#240808", "#3A0D0C", "#551410", "#701C14", "#8A2A1A", "#A33D24", "#BC5632", "#D27246"], base=3, ruido=.4, filo=.9))         # capucha: rojo quemado
material("bufanda", Material(["#4A0A0E", "#6E1010", "#961812", "#BC2414", "#DB3A1C", "#EE5A2C", "#F9824A", "#FFAE78"], base=3, ruido=.35, filo=.9))    # bufanda y faja: rojo vivo
material("arena", Material(["#4E3B28", "#6B5338", "#886C49", "#A5875D", "#BFA273", "#D6BB8B", "#E8D2A6", "#F6E6C4"], base=4, ruido=.4, filo=.8))        # tela color arena
material("costal", Material(["#2B2519", "#413824", "#584D31", "#716440", "#8A7C52", "#A29466", "#B8AB7E"], base=3, ruido=.7, filo=.7))                 # arpillera
material("cuero", Material(["#1E110B", "#2F1B11", "#442818", "#5A3520", "#72452A", "#8B5836", "#A56E47", "#BF8A5E"], base=4, ruido=.45, filo=1.0))
material("guante", Material(["#140D0A", "#20150F", "#2F2017", "#412D20", "#553C2B", "#6B4E39", "#84644A", "#9E7D60"], base=3, ruido=.4, filo=1.3))
material("acero", Material(["#232A35", "#38424F", "#505C6B", "#6C7A89", "#8B99A6", "#ABB8C2", "#CCD6DC", "#EAF0F2", "#FFFFFF"], base=4, metal=.3, rugoso=.4, ruido=.35, filo=1.2))
material("oxido", Material(["#3A1D10", "#562A14", "#733A19", "#8F4D21", "#A9632C"], base=2, ruido=.8))
material("sombra", Material(["#050308", "#09060D", "#0E0913", "#150D1B"], base=1, ruido=.2, filo=.2))
material("ojo", Material(luz="#FFD23A", derrame=2, fuerza=.5))
material("glifo", Material(luz="#17F2D4", derrame=1, fuerza=.3))


def _i(L, a):
    o = L.origen
    return [int(round(v - o[k % 3])) for k, v in enumerate(a)]


def caja(L, x0, y0, z0, x1, y1, z1, mat, tono=0):
    """Caja en medidas del modelo (no de la rejilla)."""
    return L.caja(*_i(L, (x0, y0, z0, x1, y1, z1)), mat, tono)


def tono(L, x0, y0, z0, x1, y1, z1, d):
    a = _i(L, (x0, y0, z0, x1, y1, z1))
    L.t[a[0]:a[3], a[1]:a[4], a[2]:a[5]] += d


def piel(C, lado, M, mat=None, d=0):
    """Pinta (material o tono) sobre la piel de una forma curva."""
    i = C.en(lado, C.piel(lado, M))
    if mat:
        C.L.m[i] = NUM[mat]
        C.L.t[i] = d
    else:
        C.L.t[i] += d


def esquina_oro(L, x, y, z, sz, n=5):
    """Esquinero chico en escalera sobre la esquina (x afuera a −X, y arriba, z con signo sz). El del taller sólo sirve para piezas grandes."""
    for k in range(n):
        w = n - (k // 2) * 2
        a, b = sorted((z, z + sz * w))
        c, d = sorted((z - sz, z))
        caja(L, x - 1, y - 1 - k, a, x, y - k, b, "oro")          # cara de afuera
        caja(L, x, y - 1 - k, c, x + w, y - k, d, "oro")          # cara de frente o de atrás
        caja(L, x + k, y, a, x + k + 1, y + 1, b, "oro")          # tapa
    tono(L, x - 1, y - 1, min(z, z - sz), x + 1, y + 1, max(z, z - sz) + 1, 2)


C = Cuerpo("Saqueador", raiz=(0, 17, 0), cintura=(0, 20, 0), cuello=(0, 33, 0), hombro=(9, 30, 0), codo=(13, 23.5, 0), muneca=(13, 17, 0),
           cadera=(4.5, 17, 0), rodilla=(4.5, 9.5, 0), tobillo=(4.5, 3, 0))

# ───────────── CABEZA: capucha honda, cara en sombra, bufanda ─────────────
H = Lienzo(26, 30, 30, (-13, 29, -12), semilla=11)
H.dentro = NUM["sombra"]
cap = caja(H, -8, 35, -7, 8, 48, 8, "rojo")
H.bisel(cap.c, 2)
caja(H, -7, 36, -6, 7, 46, 6, "sombra")                       # por dentro todo es sombra
caja(H, -6, 38, -7, 6, 45, -3, None)                          # el hueco de la cara
caja(H, -8, 45, -9, 8, 47, -7, "rojo")                        # visera de la capucha
caja(H, -7, 44, -9, 7, 45, -8, "rojo", -2)
caja(H, -6, 47, -8, 6, 48, -7, "rojo")
for s in (1, -1):
    x0, x1 = sorted((s * 6, s * 8))
    caja(H, x0, 37, -8, x1, 45, -7, "rojo")                   # pliegues de los lados, que encierran la cara
    x0, x1 = sorted((s * 7, s * 9))
    caja(H, x0, 38, -6, x1, 46, 5, "rojo", -1)                # la capucha se abomba a los lados
# ojos: el derecho abierto y de malo; el izquierdo entrecerrado, de tramposo
caja(H, 2, 41, -4, 5, 43, -3, "ojo"); caja(H, 2, 42, -4, 3, 43, -3, "sombra")
caja(H, -5, 41, -4, -2, 42, -3, "ojo"); caja(H, -5, 42, -4, -4, 43, -3, "ojo")
# punta de la capucha: sube en escalones, se dobla hacia atrás y cuelga con una moneda robada
p = caja(H, -6, 46, -5, 6, 50, 8, "rojo"); H.bisel(p.c, 2)
p = caja(H, -4, 49, -2, 4, 53, 9, "rojo"); H.bisel(p.c, 1)
caja(H, -2, 52, 2, 2, 56, 11, "rojo", 1)
caja(H, -2, 50, 10, 2, 55, 14, "rojo")
caja(H, -1, 45, 12, 1, 51, 15, "rojo", -1)
caja(H, -1, 43, 12, 1, 45, 15, "oro")
tono(H, -8, 46, -9, 8, 47, 9, 1)
caja(H, 3, 47, -2, 7, 48, 3, "arena", -1)                     # remiendos
caja(H, -9, 39, 1, -8, 43, 5, "arena", -1)
tono(H, -1, 48, -5, 0, 56, 11, -2)                            # costura de la capucha
# bufanda: rollo gordo alrededor del cuello que sube hasta la nariz
r = caja(H, -9, 31, -9, 9, 37, 9, "bufanda"); H.bisel(r.c, 2, "y")
f = caja(H, -7, 33, -10, 7, 40, -6, "bufanda"); H.bisel(f.c, 1, "z")
caja(H, -5, 39, -9, 5, 41, -7, "bufanda", 1)
for y, d in ((38, -2), (35, -2), (33, -1)):                   # dobleces
    tono(H, -7, y, -10, 7, y + 1, -9, d)
tono(H, -9, 34, -9, 9, 35, 9, -2)
tono(H, -9, 36, -9, 9, 37, 9, 1)
caja(H, -1, 31, -11, 1, 33, -10, "oro"); caja(H, -2, 29, -11, 2, 31, -10, "oro", 1)   # amuleto robado
caja(H, -1, 30, -11, 0, 31, -10, "sombra")
caja(H, -12, 32, 4, -6, 38, 10, "bufanda", 1)                 # nudo, atrás a su izquierda
tono(H, -12, 34, 4, -6, 35, 10, -3)
C.parte("Head", H)

# ───────────── PECHO: chaleco, correas, manto, hombrera de estatua y costal ─────────────
T = Lienzo(42, 34, 36, (-21, 16, -13), semilla=12)
T.dentro = NUM["guante"]
caja(T, -7, 18, -5, 7, 33, 5, "arena")                        # camisa
for s in (1, -1):                                              # chaleco de cuero abierto al frente
    x0, x1 = sorted((s * 3, s * 8))
    caja(T, x0, 18, -6, x1, 33, -5, "cuero")
    x0, x1 = sorted((s * 7, s * 8))
    caja(T, x0, 18, -6, x1, 33, 6, "cuero")
    x0, x1 = sorted((s * 3, s * 4))
    tono(T, x0, 18, -6, x1, 33, -5, 2)                        # ribete del chaleco
caja(T, -8, 18, 5, 8, 33, 6, "cuero")
tono(T, -2, 18, -5, 2, 33, -4, -1)
for y in (22, 25, 28):                                         # cordón de la camisa
    caja(T, -1, y, -6, 1, y + 1, -5, "guante")
# correas cruzadas: la del costal baja de su hombro derecho; la de la hombrera, del izquierdo
for k in range(11):
    y = 30 - k
    x = 8 - int(k * 1.5)
    caja(T, x - 3, y, -7, x, y + 1, -5, "guante", 1)
    caja(T, -x, y, -7, -x + 3, y + 1, -5, "guante", 1)
b = caja(T, -3, 22, -8, 3, 28, -6, "oro")                      # hebilla grande donde se cruzan
T.bisel(b.c, 1, "z")
caja(T, -1, 24, -8, 1, 26, -7, "guante")
caja(T, 5, 27, -8, 8, 29, -7, "oro"); caja(T, -8, 27, -8, -5, 29, -7, "oro")      # hebillas chicas
# manto de la capucha sobre los hombros, con la orilla en picos
m = caja(T, -10, 30, -8, 10, 34, 8, "rojo"); T.bisel(m.c, 1, "xz")
caja(T, 9, 30, -6, 14, 33, 6, "rojo", -1)                     # cae sobre su hombro derecho
caja(T, 13, 28, -5, 15, 32, 5, "rojo", -1)
caja(T, 13, 27, -3, 15, 28, -1, "rojo", -2); caja(T, 13, 27, 2, 15, 28, 4, "rojo", -2)
for x, largo in ((-10, 2), (-6, 4), (-2, 2), (2, 3), (6, 2)):
    caja(T, x, 30 - largo, -8, x + 4, 30, -7, "rojo", -1)
    caja(T, x + 1, 29 - largo, -8, x + 3, 30 - largo, -7, "rojo", -2)
for x, largo in ((-10, 3), (-6, 2), (-2, 4), (2, 2), (6, 3)):
    caja(T, x, 30 - largo, 7, x + 4, 30, 8, "rojo", -1)
tono(T, -10, 30, -8, 14, 31, 8, -1)
# hombrera robada: un trozo de estatua, con su esquinero de oro, musgo y el símbolo que aún brilla
hb = caja(T, -19, 28, -6, -9, 38, 6, "piedra")
T.bisel(hb.c, 1)
T.despostillar(hb.c, 4, 3, semilla=4)
M = hb.hoja("izq"); marco(M, 3, 2, 6, 6, 1); rect(M, 5, 4, 2, 2)
hb.grabar("izq", M, "glifo")
M = hb.hoja("frente"); trazo(M, [(7, 4), (3, 4), (3, 7), (6, 7)], 1)
hb.grabar("frente", M, "glifo")
hb.junta("atras", [(0, 4), (9, 4)])
hb.grieta("arriba", 2, 2, 1, 1, 8, semilla=3)
hb.grieta("frente", 1, 9, 1, -1, 5, semilla=5)
esquina_oro(T, -19, 38, -6, 1)
hb.musgo("atras", 1, 8, 0, 5, semilla=2)
hb.tapete("arriba", 2, 6, 9, 12, semilla=6)
caja(T, -11, 27, -7, -8, 30, 7, "guante", 1)                  # la correa que la amarra, por debajo
# costal de botín: gordo, redondo y colgado a su derecha
sk = T.bola(*_i(T, (5, 25, 11.5)), 9.5, 9, 7, "costal", paso=2)
caja(T, 1, 16, 6, 9, 18, 16, "costal", -1)
caja(T, 2, 32, 7, 12, 36, 15, "costal")                       # cuello del costal y su mecate
caja(T, 1, 33, 6, 13, 35, 16, "cuero", 2)
caja(T, 1, 36, 6, 13, 38, 16, "costal", 1)                    # boca abierta
caja(T, 2, 37, 7, 12, 38, 15, "oro", -1)                      # monedas
for x, z, h in ((3, 8, 1), (5, 13, 2), (8, 9, 1), (6, 10, 1), (3, 12, 1), (10, 13, 2), (7, 14, 1)):
    caja(T, x, 38, z, x + 2, 38 + h, z + 2, "oro", h - 1)
caja(T, 4, 38, 14, 7, 42, 15, "oro", 1)                       # monedota de canto
tono(T, 5, 39, 14, 6, 41, 15, -3)
caja(T, 3, 38, 9, 5, 41, 11, "oro")                           # la copa
cp = caja(T, 1, 41, 7, 7, 46, 13, "oro")
T.bisel(cp.c, 1, "y")
caja(T, 2, 44, 8, 6, 46, 12, None)
caja(T, 2, 43, 8, 6, 44, 12, "guante")
tono(T, 1, 45, 7, 7, 46, 13, 2)
caja(T, 3, 43, 12, 5, 44, 13, "bufanda", 2)                   # rubí
caja(T, 3, 43, 7, 5, 44, 8, "bufanda", 2)
idl = caja(T, 9, 36, 6, 15, 44, 12, "oro")                     # el idolillo: cabeza de oro que asoma junto a la capucha
T.bisel(idl.c, 1, "y")
caja(T, 8, 43, 5, 16, 45, 13, "oro", 1)                       # tocado
caja(T, 10, 45, 7, 14, 47, 11, "oro", 1)
caja(T, 11, 47, 8, 13, 48, 10, "glifo")                       # su joya
for lado in ("frente", "der", "atras"):
    w = idl.tam(lado)[0]
    M = idl.hoja(lado); rect(M, 1, 3, 1, 2); rect(M, w - 2, 3, 1, 2); rect(M, 2, 6, w - 4, 1)
    idl.tono(lado, M, -5)
    M = idl.hoja(lado); rect(M, 0, 1, w, 1)
    idl.tono(lado, M, -2)
# remiendos, costuras y el agujero por donde se sale una moneda
M = sk.hoja("atras"); rect(M, 3, 9, 6, 5)
piel(sk, "atras", M, "cuero", -1)
M = sk.hoja("atras"); marco(M, 3, 9, 6, 5, 1)
piel(sk, "atras", M, None, -2)
M = sk.hoja("atras"); rect(M, 12, 3, 1, 14)
piel(sk, "atras", M, None, -2)
M = sk.hoja("atras"); rect(M, 13, 11, 3, 2)
piel(sk, "atras", M, "oro", 1)
M = sk.hoja("der"); rect(M, 4, 5, 4, 4)
piel(sk, "der", M, "arena", -1)
M = sk.hoja("izq"); rect(M, 5, 9, 5, 4)
piel(sk, "izq", M, "rojo", 1)
for v in (6, 12):
    M = sk.hoja("atras"); rect(M, 0, v, 20, 1)
    piel(sk, "atras", M, None, -1)

# ───────────── CADERA: faja roja, cinturón y bolsa ─────────────
B = Lienzo(26, 16, 22, (-13, 9, -11), semilla=13)
B.dentro = NUM["guante"]
caja(B, -8, 13, -5, 8, 18, 5, "arena")
fj = caja(B, -9, 16, -7, 9, 22, 7, "bufanda"); B.bisel(fj.c, 1, "y")
caja(B, -9, 21, -6, 9, 22, 6, "guante")
caja(B, -8, 22, -5, 8, 23, 5, "guante")
tono(B, -9, 17, -7, 9, 18, 7, -2)
caja(B, -9, 18, -8, 9, 20, 8, "cuero", -1)                    # cinturón
caja(B, -2, 17, -9, 2, 21, -8, "oro")
caja(B, -1, 18, -9, 1, 20, -8, "guante")
caja(B, 3, 12, -9, 8, 17, -6, "cuero", 1)                     # bolsa de monedas a su derecha
caja(B, 3, 16, -10, 8, 18, -6, "cuero", -1)
caja(B, 5, 15, -10, 6, 16, -9, "oro")
caja(B, -11, 11, -4, -8, 19, 1, "bufanda", -1)                # la punta de la faja cuelga a su izquierda
caja(B, -11, 10, -3, -9, 11, 0, "bufanda", -2)
caja(B, -11, 12, -4, -8, 13, 1, "arena")
caja(B, -5, 12, 6, 3, 17, 9, "cuero", -1)                     # daga a la espalda
caja(B, 3, 13, 7, 7, 16, 8, "acero")
caja(B, -7, 13, 6, -5, 16, 9, "oro")
C.parte("UpperTorso", T)
C.parte("LowerTorso", B)

# ───────────── BRAZOS: manga de camisa, guantes enormes ─────────────
A = Lienzo(14, 18, 14, (6, 18, -7), semilla=14)
A.dentro = NUM["guante"]
a = caja(A, 10, 21, -3, 16, 32, 3, "arena", -1); A.bisel(a.c, 1)
h = caja(A, 9, 27, -4, 17, 33, 4, "arena"); A.bisel(h.c, 2)
tono(A, 9, 29, -4, 17, 30, 4, -2)
C.par("UpperArm", A)

G = Lienzo(14, 16, 14, (6, 12, -7), semilla=15)
G.dentro = NUM["guante"]
g = caja(G, 9, 15, -4, 17, 25, 4, "guante"); G.bisel(g.c, 1)
c = caja(G, 8, 21, -5, 18, 27, 5, "guante", 1); G.bisel(c.c, 1, "y")   # puño acampanado del guante
caja(G, 8, 25, -5, 18, 27, 5, "guante", -3)                    # orilla (oscura: si no, el filo de luz la vuelve un marco claro)
caja(G, 10, 24, -3, 16, 27, 3, None)                            # hueco: por aquí entra la manga, y al doblar el codo no se ve una tapa
caja(G, 10, 23, -3, 16, 24, 3, "sombra")
caja(G, 7, 23, -2, 8, 26, 2, "cuero", 1); caja(G, 18, 21, -2, 19, 22, 2, "cuero", 1)
caja(G, 12, 21, -6, 14, 25, -5, "cuero", 1)                    # remiendo del guante
caja(G, 12, 22, 5, 14, 25, 6, "cuero", 1)
tono(G, 8, 21, -5, 18, 22, 5, -2)
for z in (-4, -1, 2):
    caja(G, 18, 22, z, 19, 24, z + 2, "oro", -1)
caja(G, 8, 17, -5, 18, 19, 5, "cuero", -2)                     # correa de la muñeca
caja(G, 18, 17, -1, 19, 19, 1, "oro")
C.par("LowerArm", G)

N = Lienzo(16, 14, 16, (5, 7, -8), semilla=16)
N.dentro = NUM["guante"]
n = caja(N, 8, 9, -5, 18, 19, 5, "guante", 1); N.bisel(n.c, 1)
caja(N, 9, 14, -7, 15, 18, -5, "guante", 2)                    # pulgar
caja(N, 10, 15, -8, 14, 17, -7, "guante", 3)
caja(N, 16, 13, -5, 19, 19, 5, "cuero", 1)                     # refuerzo de los nudillos
for z in (-2, 1):                                              # tres dedos gordos, de caricatura
    caja(N, 15, 9, z, 19, 15, z + 1, None)
    caja(N, 8, 9, z, 19, 10, z + 1, None)
    caja(N, 8, 9, z, 9, 14, z + 1, None)
    caja(N, 18, 15, z, 19, 19, z + 1, None)
for z in (-4, -1, 3):
    caja(N, 19, 15, z, 20, 17, z + 2 if z != -1 else z + 2, "oro", -1)
tono(N, 8, 9, -5, 18, 11, 5, 1)
C.par("Hand", N)

# ───────────── PIERNAS: bombachos color arena, botas vendadas y babuchas rojas ─────────────
P = Lienzo(14, 18, 16, (-2.5, 4, -8), semilla=17)
P.dentro = NUM["guante"]
caja(P, .5, 10, -5, 8.5, 20, 5, "arena", -1)
q = caja(P, -.5, 6, -6, 10.5, 15, 6, "arena"); P.bisel(q.c, 2)    # el bombacho se infla abajo
caja(P, 1.5, 6, -4, 7.5, 8, 4, "arena", -2)
for z in (-3, 1, 4):                                           # pliegues
    tono(P, -.5, 8, z, 10.5, 16, z + 1, -2)
caja(P, 9.5, 9, -3, 11.5, 13, 1, "bufanda", -1)                # remiendo rojo
tono(P, -.5, 14, -6, 10.5, 15, 6, 2)
C.par("UpperLeg", P)

Q = Lienzo(12, 14, 14, (-1.5, 0, -7), semilla=18)
Q.dentro = NUM["guante"]
caja(Q, 1.5, 2, -4, 7.5, 12, 4, "cuero", -1)
for y in (4, 8):                                               # vendas
    caja(Q, .5, y, -5, 8.5, y + 2, 5, "arena", -1)
    tono(Q, .5, y, -5, 8.5, y + 1, 5, -2)
caja(Q, 8.5, 8, -1, 9.5, 10, 1, "oro")
C.par("LowerLeg", Q)

F = Lienzo(12, 12, 24, (-1.5, 0, -16), semilla=19)
F.dentro = NUM["guante"]
z = caja(F, .5, 0, -8, 8.5, 5, 5, "rojo", 1); F.bisel(z.c, 1, "xz")
caja(F, 1.5, 0, -11, 7.5, 4, -7, "rojo", 1)
caja(F, 2.5, 1, -13, 6.5, 5, -10, "rojo", 2)                   # la punta sube y se enrosca
caja(F, 3.5, 4, -14, 5.5, 8, -12, "rojo", 2)
caja(F, 3.5, 7, -13, 5.5, 9, -10, "oro")
caja(F, .5, 0, -13, 8.5, 1, 5, "guante", -1)                   # suela
caja(F, .5, 4, -8, 8.5, 5, 5, "oro", -1)                       # ribete
caja(F, 1.5, 4, -7, 7.5, 5, 4, "guante", -2)
C.par("Foot", F)

# ───────────── CIMITARRA: ancha, mellada y demasiado grande ─────────────
W = Lienzo(6, 28, 52, (10, 2, -40), semilla=20)
W.dentro = NUM["acero"]
caja(W, 12, 13, -5, 14, 16, 8, "cuero", -2)
for z in (-3, 0, 3, 6):
    tono(W, 12, 13, z, 14, 16, z + 1, 3)
pm = caja(W, 11, 12, 7, 15, 17, 10, "oro"); W.bisel(pm.c, 1)
caja(W, 12, 9, 8, 14, 13, 11, "oro", -1)                       # pomo en gancho
gd = caja(W, 10, 9, -7, 16, 20, -5, "oro")
W.bisel(gd.c, 1, "z")
caja(W, 11, 18, -9, 15, 21, -6, "oro", -1); caja(W, 11, 8, -9, 15, 10, -6, "oro", -1)
caja(W, 10, 14, -8, 16, 16, -7, "bufanda", 2)                  # rubí en la guarda
HOJA = """
####............................
#####...........................
#######.........................
.#oo#####.......................
.#oo########....................
..##############................
..##################............
...#######################......
...#############################
....############################
.....###########################
......##########################
.......#####..##########.#######
.........###..#########..####...
...........#...#######..........
................####............
"""
dib = letras(HOJA.replace("o", "h").replace("#", "#"))            # sólo para medir
filas = HOJA.strip("\n").split("\n")
for v, fila in enumerate(filas):
    y = 24 - v
    for u, ch in enumerate(fila):
        if ch == "#":
            caja(W, 12, y, -39 + u, 14, y + 1, -38 + u, "acero")
for u in range(32):                                            # filo claro abajo, canal oscuro arriba
    col = [24 - v for v, fila in enumerate(filas) if fila[u] == "#"]
    if col:
        lo, hi = min(col), max(col)
        tono(W, 12, lo, -39 + u, 14, lo + 1, -38 + u, 3)
        tono(W, 12, lo + 1, -39 + u, 14, lo + 2, -38 + u, 1.5)
        if hi - lo > 5 and 4 < u < 27:
            tono(W, 12, hi - 2, -39 + u, 14, hi - 1, -38 + u, -2.5)
        tono(W, 12, hi, -39 + u, 14, hi + 1, -38 + u, 1)
for z0, y0 in ((-17, 15), (-27, 17)):                          # óxido
    caja(W, 12, y0, z0, 14, y0 + 2, z0 + 3, "oxido")
caja(W, 12, 11, -9, 14, 18, -7, "oro", -2)                     # casquillo
C.arma(W)

# ───────────── LAS PUNTAS DE LA BUFANDA ─────────────
def tira(origen, x0, x1, y0, y1, z, semilla, picos, rayas):
    L = Lienzo(x1 - x0 + 4, y1 - y0 + 4, 6, origen, semilla)
    L.dentro = NUM["bufanda"]
    caja(L, x0, y0, z, x1, y1, z + 2, "bufanda")
    for y in rayas:
        caja(L, x0, y, z, x1, y + 1, z + 2, "arena")
    for x, h in picos:
        caja(L, x, y0, z, x + 1, y0 + h, z + 2, None)
    tono(L, x0, y0, z, x0 + 1, y1, z + 2, -2)
    tono(L, x0, y1 - 2, z, x1, y1, z + 2, -2)
    return L


K1 = tira((-17, 20, 5), -15, -8, 22, 35, 7, 21, [], [])
K2 = tira((-17, 4, 5), -15, -8, 8, 24, 7, 22, [(-14, 2), (-12, 5), (-11, 3), (-9, 1)], [12, 14])
K3 = tira((-10, 14, 7), -8, -3, 18, 35, 9, 23, [(-7, 3), (-5, 1), (-4, 4)], [22, 24])
C.extra("BufandaA", "Head", (-11, 35, 8), K1, cuelga=dict(punta=(0, -13, .5), tope=60, dura=45, atras=True))
C.extra("BufandaA2", "BufandaA", (-11.5, 23, 8), K2, cuelga=dict(punta=(0, -13, .5), tope=55, dura=35, atras=False))
C.extra("BufandaB", "Head", (-6, 35, 10), K3, cuelga=dict(punta=(0, -17, 1), tope=65, dura=38, atras=True))


def fotos(todas=True):
    import subprocess
    from fotos import vistas
    from mueve import escena, hoja
    vistas("Saqueador")
    if todas:
        subprocess.run([sys.executable, "mueve.py", "Saqueador"], check=True)
        E = escena([("Saqueador", 0, 0, [("espera", 1.2), ("hace", "golpe", .6)])])
        hoja(E, "sal/Saqueador_frente.png", momentos=[.3], columnas=1, tam=(1000, 1000), vista=(24, 7), zoom=1.0)


def zoom():
    """Hoja de trabajo: la guardia y un tajo, de cerca y por cuatro lados."""
    from mueve import escena, hoja
    from PIL import Image
    E = escena([("Saqueador", 0, 0, [("espera", 1.0), ("hace", "golpe", .6)])])
    fs = []
    for i, (v, t) in enumerate(((("frente"), .8), ((-35, 8), .8), ("lado", .8), ("atras", .8), ((-35, 8), 1.3), ((-35, 8), 1.62))):
        fs.append(Image.open(hoja(E, f"sal/Saqueador_z{i}.jpg", momentos=[t], columnas=1, tam=(560, 600), vista=v, zoom=1.0)))
    Hh = Image.new("RGB", (560 * 3, 600 * 2))
    for i, f in enumerate(fs):
        Hh.paste(f, (i % 3 * 560, i // 3 * 600))
    Hh.save("sal/Saqueador_zoom.jpg", quality=90)
    import os
    for i in range(6):
        os.remove(f"sal/Saqueador_z{i}.jpg")


if __name__ == "__main__":
    C.exportar("sal")
    if "fotos" in sys.argv:
        fotos()
    if "zoom" in sys.argv:
        zoom()
