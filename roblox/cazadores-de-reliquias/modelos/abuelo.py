"""ABUELO: el viejito cuentacuentos, sentado en su tronco junto a la fogata. Barba blanca hasta la panza (cuelga), gorro tejido granate con borlas,
poncho de grecas escalonadas, taza de chocolate en la mano derecha y huaraches. El poncho es corto (hasta la cintura) para que al sentarse
las piernas no lo atraviesen.
    ../blender/venv/bin/python abuelo.py [vistas|fotos]
"""
from vecinos_base import *

PIEL = "pielMorena"
material("granate", Material(["#2A060E", "#400A14", "#5A101C", "#761826", "#932434", "#AE3646", "#C6525E", "#D97680"], base=4, ruido=.35, filo=.9))
material("crudo", Material(["#4A4234", "#655B48", "#80755E", "#9B8F74", "#B3A78A", "#C4B99C", "#D0C6AA"], base=5, ruido=.35, filo=.8))
material("barba", Material(["#7A7E8C", "#989CA8", "#B4B8C2", "#CACDD4", "#D8DADF", "#E0E2E6"], base=4, ruido=.3, filo=.8))
material("manta", Material(["#2A2418", "#3E3624", "#544A32", "#6C6042", "#857854", "#9E9068"], base=3, ruido=.45, filo=.8))
material("mostaza", Material(["#5A3E08", "#80600E", "#A68416", "#C8A420", "#D8B630"], base=3, ruido=.3, filo=.8))
material("barro", Material(["#3A1A0E", "#562814", "#74381C", "#924A26", "#AE6034", "#C67A48"], base=3, ruido=.4, filo=1.0))
material("choco", Material(["#241008", "#3A1A0C", "#522612"], base=1, ruido=.2, filo=.3))
material("cueroA", Material(["#1C100A", "#2C1A10", "#402618", "#563422", "#6E452E", "#87583C"], base=3, ruido=.45, filo=1.0))

C = Cuerpo("Abuelo", **puntos(cadera=14, cuello=28, hombro=(8, 25), brazo=(6, 5.5), rodilla=8, pierna=4, codo_x=3))
C.alto = 5.4

# ───────────── CABEZA: gorro con orejeras y borlas, cejotas blancas, ojos risueños ─────────────
H, y0, top = cabeza(C, PIEL, hw=8, hd=8, alto=16, sem=151)            # y0 = 27, coronilla 43
cara(H, -8, PIEL, 35, sep=2, ojo=(2, 2), ceja=None, boca=None, cerrados=True, chapas=True)
par(H, 1, 38, -9, 7, 40, -7, "barba")                                 # cejas pobladas, en relieve
par(H, 6, 37, -9, 8, 39, -7, "barba", -1)
pinta(H, 6, 34, -8, 7, 35, -7, PIEL, -2); pinta(H, -7, 34, -8, -6, 35, -7, PIEL, -2)
nz = caja(H, -2, 32, -10, 2, 35, -8, PIEL, 1); H.bisel(nz.c, 1, "z")  # narizota
bg = caja(H, -6, 30, -10, 6, 32, -8, "barba", 1); caja(H, -1, 30, -10, 1, 31, -8, None)   # bigote
par(H, 6, 29, -10, 8, 32, -8, "barba")
caja(H, -8, 27, -9, 8, 30, -6, "barba", -1); par(H, 7, 28, -8, 9, 36, -2, "barba", -1)    # arranque de la barba y patillas
caja(H, -2, 29, -9, 2, 30, -8, "bocaV", 1)                            # la sonrisa bajo el bigote
gr = caja(H, -9, 40, -9, 9, 47, 9, "granate"); H.bisel(gr.c, 2)       # gorro tejido
caja(H, -9, 40, -9, 9, 42, 9, "crudo", -1)
for x in range(-8, 8, 4):                                             # greca escalonada en la orilla
    pinta(H, x, 42, -9, x + 2, 43, -8, "mostaza"); pinta(H, x + 1, 43, -9, x + 3, 44, -8, "mostaza")
    pinta(H, x, 42, 8, x + 2, 43, 9, "mostaza"); pinta(H, x + 1, 43, 8, x + 3, 44, 9, "mostaza")
for z in range(-7, 7, 4):
    pinta(H, 8, 42, z, 9, 43, z + 2, "mostaza"); pinta(H, -9, 42, z, -8, 43, z + 2, "mostaza")
for x in range(-8, 9, 3):                                             # el tejido: canalones en relieve
    caja(H, x, 44, -8, x + 1, 47, 8, "granate", 2)
caja(H, -2, 47, -2, 2, 49, 2, "granate", 1); caja(H, -2, 49, -2, 2, 52, 2, "mostaza")     # borla de arriba
for s in (1, -1):                                                     # orejeras con cordón y borla
    a, b = sorted((s * 9, s * 10))
    caja(H, a, 33, -3, b, 41, 3, "granate", -1)
    caja(H, a, 29, -1, b, 33, 1, "crudo", -1)
    a, b = sorted((s * 8, s * 11))
    caja(H, a, 26, -2, b, 29, 2, "mostaza")
C.parte("Head", H)

# ───────────── PECHO: poncho corto de grecas ─────────────
T, B = tronco(C, "granate", PIEL, tw=8, td=6, hombros=8, sem=152)
T.dentro = NUM["granate"]
po = caja(T, -12, 19, -8, 12, 29, 8, "granate"); T.bisel(po.c, 2, "y"); T.bisel(po.c, 1, "x")
caja(T, -10, 28, -6, 10, 30, 6, "granate", 1)
caja(T, -4, 28, -5, 4, 31, 5, "crudo", -1)                            # el cuello
for z in (-8, 7):                                                     # franjas y grecas escalonadas (frente y espalda)
    caja(T, -12, 21, z, 12, 22, z + 1, "mostaza"); caja(T, -12, 26, z, 12, 27, z + 1, "crudo")
    for x in range(-10, 10, 4):
        pinta(T, x, 23, z, x + 2, 24, z + 1, "crudo"); pinta(T, x + 1, 24, z, x + 3, 25, z + 1, "crudo"); pinta(T, x + 2, 23, z, x + 3, 24, z + 1, "mostaza")
for x in range(-11, 12, 2):                                           # flecos
    caja(T, x, 18, -8, x + 1, 19, 8, "crudo", -1)
caja(T, -11, 18, -7, 11, 19, 7, None)
for x in range(-10, 10, 4):                                           # la greca del frente, en relieve
    caja(T, x, 23, -9, x + 2, 24, -8, "crudo"); caja(T, x + 1, 24, -9, x + 3, 25, -8, "crudo")
    caja(T, x, 23, 8, x + 2, 24, 9, "crudo"); caja(T, x + 1, 24, 8, x + 3, 25, 9, "crudo")
caja(T, 4, 26, -9, 7, 29, -8, "mostaza"); caja(T, 5, 27, -10, 6, 28, -9, "turq")          # broche del gremio
C.parte("UpperTorso", T)
B.dentro = NUM["manta"]
caja(B, -8, 10, -6, 8, 19, 6, "manta")
caja(B, -8, 15, -7, 8, 17, 7, "granate", -2); caja(B, 2, 12, -7, 5, 16, -6, "granate", -1)   # faja
C.parte("LowerTorso", B)

# ───────────── BRAZOS: manga de manta, manos chicas ─────────────
A, G, N = brazo(C, "granate", "crudo", PIEL, g=3, gm=3, sem=154)
caja(A, 8, 19, -5, 15, 24, 5, "granate", -1); caja(A, 8, 19, -5, 15, 20, 5, "mostaza")    # el poncho cae sobre el brazo
caja(G, 8, 13, -4, 14, 15, 4, "crudo", -2)
C.par("UpperArm", A); C.par("LowerArm", G)
C.parte("LeftHand", N, espejo=True)
# mano derecha con la taza de chocolate (barro, humeante… sin humo: sólo la espumita)
N2 = Lienzo(22, 20, 22, (2, 2, -16), semilla=157)
N2.dentro = NUM[PIEL]
mano(N2, PIEL, 8, 14, 6, 14, z0=-3, z1=3)
tz = caja(N2, 9, 8, -9, 14, 13, -4, "barro"); N2.bisel(tz.c, 1, "y")
caja(N2, 10, 12, -8, 13, 13, -5, "choco"); caja(N2, 11, 12, -7, 12, 13, -6, "crudo", 1)
caja(N2, 9, 10, -9, 14, 11, -4, "mostaza", -1)
caja(N2, 14, 9, -8, 16, 12, -5, "barro", -1); caja(N2, 14, 10, -7, 15, 11, -6, None)
C.parte("RightHand", N2)

# ───────────── PIERNAS: calzón de manta, huaraches ─────────────
P, Q, F = pierna(C, "manta", "manta", PIEL, g=4, gz=4, largo_pie=8, sem=158, suela="cueroA")
caja(Q, 1, 4, -5, 9, 6, 5, "manta", -2)                               # el dobladillo
caja(Q, 1, 2, -4, 8, 4, 4, PIEL)                                      # tobillo
caja(F, 0, 0, -9, 10, 1, 6, "cueroA", -1)
for z in (-6, -3):                                                    # correas del huarache
    caja(F, 0, 1, z, 10, 6, z + 1, "cueroA", 1)
caja(F, 0, 3, 3, 10, 5, 6, "cueroA")
C.par("UpperLeg", P); C.par("LowerLeg", Q); C.par("Foot", F)

# ───────────── LA BARBA (cuelga de la barbilla hasta la panza) ─────────────
K = Lienzo(16, 20, 10, (-8, 12, -14), semilla=159)
K.dentro = NUM["barba"]
b1 = caja(K, -6, 22, -10, 6, 29, -7, "barba"); b2 = caja(K, -5, 18, -10, 5, 22, -7, "barba", -1); b3 = caja(K, -3, 15, -10, 3, 18, -8, "barba", 1)
for x in (-4, -1, 2):
    tono(K, x, 15, -10, x + 1, 28, -9, -2)
caja(K, -1, 14, -10, 1, 15, -8, "barba")
C.extra("Barba", "Head", (0, 28, -8), K, cuelga=dict(punta=(0, -14, 0), tope=30, dura=60, atras=False))

if __name__ == "__main__":
    pose = dict(SENTADO)
    brazos(pose, hombro=(-30, 0, 5), codo=(-75, 0, 0))
    final(C, "Abuelo", pose, camara=(-6, 4.2, -12.5), mira=(0, 2.6, -1))
