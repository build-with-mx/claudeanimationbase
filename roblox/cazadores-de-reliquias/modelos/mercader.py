"""MERCADER: el mercader viajero del refugio. Gordito, bigote enorme, sombrero azul rey, chaleco bordado, y a la espalda una mochila gigantesca
con tapetes enrollados, un sartén y un farol que cuelgan y se mecen. Platica moviendo las manos (chicas, para no taparse la cara).
    ../blender/venv/bin/python mercader.py [vistas|fotos]
"""
from vecinos_base import *

PIEL = "pielClara"
material("camisaM", Material(["#4E4032", "#6A5946", "#86735A", "#A28D70", "#BBA685", "#CFBC99", "#DCCBA8", "#E2D3B0"], base=5, ruido=.3, filo=.8))
material("azulRey", Material(["#0A1238", "#101C56", "#172A78", "#1F3A9C", "#2A4FBE", "#3E69D8", "#5F8AEA", "#8CB0F6"], base=4, ruido=.3, filo=.9))
material("ocre", Material(["#33200C", "#4C3012", "#67421A", "#835624", "#9F6C30", "#B98440", "#CF9E58", "#E2B878"], base=4, ruido=.4, filo=.9))
material("lona", Material(["#2E2A1C", "#454028", "#5E5736", "#786F46", "#928858", "#AAA06C", "#C0B684", "#D4CC9E"], base=4, ruido=.55, filo=.8))
material("cueroM", Material(["#1C100A", "#2C1A10", "#402618", "#563422", "#6E452E", "#87583C", "#A06F4E"], base=3, ruido=.45, filo=1.0))
material("bigote", Material(["#1E0E08", "#30180C", "#472512", "#60341A", "#7A4624", "#955C32"], base=3, ruido=.3, filo=.9))
material("rojoT", Material(["#4A0C10", "#6C1214", "#901B18", "#B32A1E", "#D0432C", "#E46444"], base=3, ruido=.3, filo=.8))
material("oroM", Material(["#4A2C06", "#70470C", "#986614", "#BD871E", "#DBA72E", "#EEC450", "#FADF84"], base=4, metal=.25, rugoso=.5, ruido=.35, filo=1.1))
material("fierro", Material(["#14161C", "#20242C", "#2F353F", "#414955", "#56606D", "#6E7986", "#8A95A1"], base=3, metal=.3, rugoso=.45, ruido=.35, filo=1.1))
material("farolL", Material(luz="#FFD35A", derrame=2, fuerza=.45))

C = Cuerpo("Mercader", **puntos(cadera=14, cuello=29, hombro=(10, 26), brazo=(6, 5.5), rodilla=8, pierna=5))
C.alto = 5.6

# ───────────── CABEZA: cachetón, bigotazo, sombrero azul ─────────────
H, y0, top = cabeza(C, PIEL, hw=9, hd=8, alto=16, sem=51)          # y0 = 28, coronilla 44
caja(H, -8, y0 - 1, -7, 8, y0 + 2, 6, PIEL, -1)                     # papada
cara(H, -8, PIEL, 36, sep=2, ojo=(2, 3), ceja="bigote", ceja_dy=0, ceja_tilt=1, boca=None, nariz=False, chapas=True)
nz = caja(H, -2, 33, -10, 2, 36, -8, PIEL, 1); H.bisel(nz.c, 1, "z")          # narizota
pinta(H, -2, 33, -10, 2, 34, -9, "chapa", 1)
bg = caja(H, -7, 30, -10, 7, 33, -8, "bigote"); H.bisel(bg.c, 1, "z")         # el bigote: dos alas gordas con las puntas hacia arriba
caja(H, -1, 30, -10, 1, 31, -8, None)
par(H, 7, 31, -10, 9, 35, -8, "bigote", 1)
par(H, 8, 34, -10, 10, 36, -8, "bigote", 2)
tono(H, -7, 32, -10, 7, 33, -9, 2)
caja(H, -2, 29, -8, 2, 30, -7, "bocaV", 1)                          # el labio que asoma, sonriente
par(H, 8, 31, -4, 10, 38, 3, "bigote", -1)                          # patillas
caja(H, -9, 31, 4, 9, 42, 9, "bigote", -1)                          # pelo en la nuca
# sombrero de fieltro azul rey con cinta dorada y el broche turquesa del gremio
al = caja(H, -12, 41, -11, 12, 43, 11, "azulRey", -1); H.bisel(al.c, 2, "y")
co = caja(H, -9, 43, -8, 9, 49, 8, "azulRey"); H.bisel(co.c, 2)
caja(H, -9, 43, -8, 9, 45, 8, "oroM")
caja(H, -6, 48, -5, 6, 49, 5, "azulRey", -2)
caja(H, 3, 43, -10, 7, 47, -8, "oroM", 1); caja(H, 4, 44, -11, 6, 46, -10, "turq")
caja(H, -8, 45, 6, -5, 53, 8, "rojoT", 1); caja(H, -7, 52, 5, -5, 56, 7, "rojoT", 2)      # una pluma roja atrás
C.parte("Head", H)

# ───────────── PECHO: panza, chaleco bordado y la mochila gigantesca ─────────────
T, B = tronco(C, "camisaM", PIEL, tw=9, td=6, hombros=10, sem=52, margen=(14, 22, 18))
T.dentro = NUM["cueroM"]
pz = caja(T, -9, 14, -11, 9, 25, -5, "camisaM"); T.bisel(pz.c, 2, "z"); T.bisel(pz.c, 2, "y")      # la panza
pz2 = caja(T, -6, 15, -12, 6, 23, -10, "camisaM", 1); T.bisel(pz2.c, 1, "z")
for y in (17, 20, 23):
    caja(T, -1, y, -13, 1, y + 1, -12, "oroM")                      # botones
for s in (1, -1):                                                    # chaleco abierto, azul rey con bordado dorado
    x0, x1 = sorted((s * 4, s * 10))
    caja(T, x0, 15, -9, x1, 30, 7, "azulRey")
    a, b = sorted((s * 4, s * 5))
    caja(T, a, 15, -10, b, 30, -9, "oroM", -1)                      # ribete
    for k, y in enumerate((17, 20, 23, 26)):                         # grecas rectas: escalón que sube y baja
        a = s * (6 + k % 2 * 2)
        pinta(T, min(a, a + s), y, -9, max(a, a + s), y + 2, -8, "oroM", 1)
        a2 = s * (7 + (1 - k % 2) * 1)
        pinta(T, min(a2, a2 + s), y + 1, -9, max(a2, a2 + s), y + 2, -8, "rojoT", 1)
caja(T, -10, 15, 6, 10, 30, 7, "azulRey", -1)
for s in (1, -1):                                                    # correas de la mochila
    a, b = sorted((s * 6, s * 8))
    caja(T, a, 20, -10, b, 31, 7, "cueroM", 1)
    pinta(T, a, 24, -10, b, 26, -9, "oroM")
# la mochila: costal de lona enorme, tapa, bolsas, dos tapetes enrollados arriba
mo = caja(T, -11, 14, 7, 11, 38, 19, "lona"); T.bisel(mo.c, 2)
tp = caja(T, -11, 33, 6, 11, 39, 20, "cueroM", 1); T.bisel(tp.c, 1)
caja(T, -2, 30, 19, 2, 35, 21, "oroM"); caja(T, -1, 31, 20, 1, 33, 21, "cueroM")          # hebilla de la tapa
caja(T, -8, 16, 19, 8, 26, 22, "lona", 1); tono(T, -8, 25, 19, 8, 26, 22, -3); caja(T, -1, 23, 21, 1, 25, 23, "oroM")     # bolsa de atrás
par(T, 11, 16, 9, 14, 25, 17, "lona", -1)                           # bolsas de los lados
for x in (-6, 0, 5):
    tono(T, x, 14, 18, x + 1, 33, 19, -2)
r1 = caja(T, -14, 39, 7, 14, 45, 13, "rojoT"); T.bisel(r1.c, 1, "x")             # tapete rojo
for x in (-12, -7, 6, 11):
    pinta(T, x, 39, 6, x + 1, 45, 14, "oroM")
par(T, 14, 40, 8, 15, 44, 12, "camisaM", -2)
r2 = caja(T, -12, 39, 13, 12, 44, 19, "azulRey", 1); T.bisel(r2.c, 1, "x")       # tapete azul
for x in (-10, -4, 3, 9):
    pinta(T, x, 39, 12, x + 1, 44, 20, "camisaM")
r3 = caja(T, -10, 44, 10, 10, 49, 16, "ocre", 1); T.bisel(r3.c, 1, "x")          # y uno ocre encima
for x in (-8, -1, 7):
    pinta(T, x, 44, 9, x + 1, 49, 17, "rojoT")
caja(T, -3, 39, 6, -1, 49, 20, "cueroM", -1); caja(T, 2, 39, 6, 4, 49, 20, "cueroM", -1)   # las correas que los amarran
C.parte("UpperTorso", T)

B.dentro = NUM["ocre"]
caja(B, -9, 10, -6, 9, 19, 6, "ocre")
fj = caja(B, -10, 14, -8, 10, 19, 7, "rojoT", -1); B.bisel(fj.c, 1, "y")         # faja
caja(B, -10, 16, -8, 10, 17, 7, "oroM", -1)
caja(B, 4, 10, -9, 9, 15, -6, "cueroM", 1); caja(B, 4, 14, -10, 9, 16, -6, "cueroM", -1); caja(B, 6, 13, -10, 7, 14, -9, "oroM")   # bolsa de monedas
C.parte("LowerTorso", B)

# ───────────── BRAZOS: mangas anchas con puño azul, manos chicas ─────────────
A, G, N = brazo(C, "camisaM", "camisaM", PIEL, g=3, gm=3, sem=54)
caja(A, 9, 24, -4, 18, 29, 4, "camisaM", 1)
caja(G, 9, 15, -4, 18, 20, 4, "camisaM", -1)                        # la manga se abomba
caja(G, 10, 13, -4, 17, 15, 4, "azulRey"); caja(G, 10, 14, -4, 17, 15, 4, "oroM")
C.par("UpperArm", A); C.par("LowerArm", G); C.par("Hand", N)

# ───────────── PIERNAS: bombachos ocre y botas de viaje ─────────────
P, Q, F = pierna(C, "ocre", "ocre", "cueroM", g=4, gz=5, largo_pie=9, sem=57)
b = caja(P, 1, 6, -6, 10, 11, 6, "ocre", 1); P.bisel(b.c, 1)        # el bombacho se infla
tono(P, 1, 6, -6, 10, 7, 6, -3)
caja(Q, 1, 2, -5, 10, 6, 5, "cueroM"); caja(Q, 1, 5, -5, 10, 6, 5, "cueroM", 2)
caja(F, 3, 3, -9, 8, 5, -6, "cueroM", 2)
C.par("UpperLeg", P); C.par("LowerLeg", Q); C.par("Foot", F)

# ───────────── LO QUE CUELGA DE LA MOCHILA ─────────────
S = Lienzo(8, 22, 16, (10, 12, 5), semilla=60)                      # sartén, a su derecha
S.dentro = NUM["fierro"]
caja(S, 14, 26, 11, 16, 33, 13, "cueroM")                           # mango
sp = caja(S, 14, 15, 7, 17, 26, 17, "fierro"); S.bisel(sp.c, 2, "x")
caja(S, 17, 17, 9, 18, 24, 15, "fierro", -2)
C.extra("Sarten", "UpperTorso", (15, 33, 12), S, cuelga=dict(punta=(0, -17, 0), tope=40, dura=50, atras=False))
Fa = Lienzo(12, 20, 12, (-20, 14, 6), semilla=61)                   # farol, a su izquierda
Fa.dentro = NUM["oroM"]
caja(Fa, -15, 27, 11, -14, 32, 12, "fierro")                        # cadenita
caja(Fa, -18, 25, 8, -11, 27, 15, "oroM", -1)
caja(Fa, -17, 18, 9, -12, 25, 14, "farolL")
for x, z in ((-18, 8), (-12, 8), (-18, 14), (-12, 14)):
    caja(Fa, x, 18, z, x + 1, 25, z + 1, "oroM")
caja(Fa, -18, 16, 8, -11, 18, 15, "oroM", -1); caja(Fa, -16, 27, 10, -13, 28, 13, "oroM", 1)
C.extra("Farol", "UpperTorso", (-14.5, 32, 11.5), Fa, cuelga=dict(punta=(0, -15, 0), tope=45, dura=40, atras=False))

if __name__ == "__main__":
    pose = {}
    brazos(pose, hombro=(-40, 0, 25), codo=(-80, 0, 0))
    brazos(pose, hombro=(-25, 0, -30), codo=(-60, 0, 0), lado="Left")
    final(C, "Mercader", pose)
