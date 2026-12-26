"""CARTÓGRAFO: el muchacho que dibuja los mapas del gremio. Flaco, despeinado, lentes redondos enormes, saco largo crema con bolsas y parches rojos,
bufanda roja que cuelga, tres tubos de mapas cruzados a la espalda y un mapa abierto en la mano izquierda. Platica y señala.
    ../blender/venv/bin/python cartografo.py [vistas|fotos]
"""
from vecinos_base import *

PIEL = "pielTrigo"
material("saco", Material(["#40382A", "#584E3A", "#72664C", "#8C7F60", "#A59876", "#BBAF8C", "#C6BB98", "#CEC4A4"], base=4, ruido=.3, filo=.9))
material("rojoC", Material(["#4A0C10", "#6C1214", "#901B18", "#B32A1E", "#D0432C", "#E46444"], base=3, ruido=.3, filo=.8))
material("cafe", Material(["#1C120C", "#2C1C12", "#40291A", "#563824", "#6E4A30", "#87603F", "#A07852"], base=3, ruido=.45, filo=1.0))
material("gris", Material(["#1A1E26", "#262C36", "#343C48", "#444E5C", "#566272", "#6A788A"], base=3, ruido=.35, filo=.8))
material("peloC", Material(["#2A1408", "#401F0C", "#5A2E12", "#763F1A", "#935426", "#AE6C36", "#C68850"], base=3, ruido=.4, filo=.9))
material("laton", Material(["#4A2C06", "#70470C", "#986614", "#BD871E", "#DBA72E", "#EEC450", "#FADF84"], base=4, metal=.25, rugoso=.5, ruido=.35, filo=1.1))
material("papel", Material(["#6A5A3C", "#8A7850", "#A89666", "#C2B07E", "#D6C696", "#E2D5AC"], base=4, ruido=.3, filo=.6))
material("tinta", Material(["#1E2A44", "#2C3E64", "#3C5486"], base=1, ruido=.1, filo=.2))
material("lente", Material(["#9CC4D8", "#B8D8E6", "#D2E8F0"], base=1, metal=.3, rugoso=.2, ruido=.1, filo=.3))

C = Cuerpo("Cartografo", **puntos(cadera=19, cuello=34, hombro=(7, 31), brazo=(7, 6.5), rodilla=10.5, pierna=3.5, codo_x=3))
C.alto = 6.2

# ───────────── CABEZA: lentes enormes, pelo revuelto ─────────────
H, y0, top = cabeza(C, PIEL, hw=8, hd=7, alto=15, sem=111)            # y0 = 33, coronilla 48
cara(H, -7, PIEL, 40, sep=2, ojo=(2, 3), ceja="peloC", ceja_dy=2, ceja_tilt=1, boca="grande", boca_y=35, ancho_boca=2, chapas=True, pecas=False, pestana=False)
for s in (1, -1):                                                     # los lentes: dos aros redondos de latón con brillo
    a, b = sorted((s * 1, s * 8))
    ar = caja(H, a, 38, -9, b, 45, -7, "laton"); H.bisel(ar.c, 1, "z")
    caja(H, a + 1, 39, -9, b - 1, 44, -7, None)                       # el aro queda hueco: se ve el ojo pintado detrás
caja(H, -1, 41, -9, 1, 42, -8, "laton", -1)
par(H, 8, 41, -8, 9, 42, 0, "laton", -1)                              # patitas
# pelo castaño revuelto: mechones parados para todos lados
caja(H, -8, 45, -8, 8, 49, 8, "peloC"); caja(H, -9, 38, 1, 9, 48, 8, "peloC", -1)
for (x, z, h, d) in ((-7, -7, 3, 1), (-3, -8, 4, 2), (2, -7, 2, 1), (6, -6, 4, 0), (-5, -2, 5, 2), (1, -1, 6, 1), (5, 2, 4, 2), (-2, 4, 5, 0), (-7, 3, 3, 1), (3, 6, 3, -1)):
    caja(H, x, 49, z, x + 3, 49 + h, z + 3, "peloC", d)
for (x, y, z) in ((-9, 40, 4), (8, 42, 5), (-4, 37, 8), (2, 39, 8), (-9, 45, -2), (8, 46, -3)):      # mechones rebeldes a los lados y atrás
    caja(H, x, y, z, x + 2, y + 3, z + 2, "peloC", 1)
caja(H, -9, 44, -9, -4, 47, -7, "peloC", 1); caja(H, 3, 45, -9, 9, 47, -7, "peloC", 1); caja(H, -3, 46, -9, 3, 48, -7, "peloC", 2)   # fleco
caja(H, 9, 45, -6, 10, 46, 2, "rojoC", 1); caja(H, 9, 45, -7, 10, 46, -6, "gris")         # un lápiz detrás de la oreja
C.parte("Head", H)

# ───────────── PECHO: saco largo, camisa, bufanda y los tubos de mapas ─────────────
T, B = tronco(C, "saco", PIEL, tw=6, td=4, hombros=7, sem=112, margen=(14, 14, 14))
T.dentro = NUM["gris"]
caja(T, -2, 20, -5, 2, 33, -4, "gris", 1)                             # camisa
for s in (1, -1):                                                     # solapas
    a, b = sorted((s * 2, s * 5))
    caja(T, a, 26, -6, b, 33, -4, "saco", 1)
    a, b = sorted((s * 3, s * 7))
    caja(T, a, 20, -6, b, 26, -4, "saco")
caja(T, 3, 22, -7, 6, 25, -6, "saco", -2); caja(T, 4, 24, -8, 5, 28, -7, "laton")        # bolsa del pecho con un lápiz
caja(T, -6, 27, -7, -3, 30, -6, "laton"); caja(T, -5, 28, -8, -4, 29, -7, "turq")        # broche del gremio
caja(T, 4, 28, -7, 7, 31, -6, "rojoC")
for y in (21, 24):
    caja(T, -6, y, -7, -5, y + 1, -6, "laton")                        # botones del saco
par(T, 6, 30, -4, 8, 33, 4, "saco", 2)                                # charreteras                               # parche
bf = caja(T, -6, 32, -6, 6, 36, 6, "rojoC"); T.bisel(bf.c, 1, "y")    # bufanda enredada al cuello
tono(T, -6, 33, -6, 6, 34, 6, -2)
for i, (x0, c, lar) in enumerate(((-9, "cafe", 24), (-4, "papel", 20), (1, "gris", 22))):   # tres tubos un poco inclinados (arriba a su derecha)
    z0 = 6 + i % 2 * 3
    for k in range(lar):
        x = x0 + k * 0.3
        y = 18 + k
        caja(T, x, y, z0, x + 5, y + 1, z0 + 5, c, 1 if k % 7 else -2)
    xt = x0 + lar * 0.3
    caja(T, xt - 1, 18 + lar, z0 - 1, xt + 6, 20 + lar, z0 + 6, "laton" if i != 1 else "rojoC", -1)
caja(T, -10, 23, 4, 9, 26, 15, "cafe", -1); caja(T, -1, 23, 14, 1, 26, 16, "laton")       # la faja que los amarra
C.parte("UpperTorso", T)
B.dentro = NUM["gris"]
caja(B, -6, 15, -4, 6, 24, 4, "gris")
fa = caja(B, -7, 12, -6, 7, 24, 5, "saco"); B.bisel(fa.c, 1, "y")     # el faldón del saco
caja(B, -1, 12, -7, 1, 22, -5, None); caja(B, -1, 12, -5, 1, 22, -4, "gris", -1)         # abierto al frente
caja(B, -7, 22, -6, 7, 24, 5, "cafe"); caja(B, -1, 22, -7, 2, 24, -6, "laton")           # cinturón
for s in (1, -1):                                                     # bolsas grandes con tapa
    a, b = sorted((s * 2, s * 7))
    caja(B, a, 14, -7, b, 19, -6, "saco", -1); caja(B, a, 18, -8, b, 20, -6, "saco", 1)
caja(B, 3, 16, -8, 5, 22, -7, "papel"); caja(B, 5, 17, -8, 6, 23, -7, "rojoC")           # papeles que asoman
pinta(B, -6, 13, -6, -4, 15, -5, "rojoC")                             # parche
caja(B, 3, 13, 5, 6, 16, 6, "rojoC")
caja(B, -7, 15, -2, -8, 21, 3, "cafe", 1) if 0 else caja(B, -9, 15, -2, -7, 21, 3, "cafe", 1)   # estuche de plumas a su izquierda
caja(B, -9, 20, -2, -7, 21, 3, "laton"); caja(B, -9, 21, -1, -8, 24, 0, "papel"); caja(B, -9, 21, 1, -8, 23, 2, "rojoC")
caja(B, 7, 14, -1, 9, 19, 3, "laton", -1); caja(B, 8, 15, 0, 10, 18, 2, "lente")              # brújula colgada a su derecha
C.parte("LowerTorso", B)

# ───────────── BRAZOS flacos: manga con coderas rojas, manos chicas ─────────────
A, G, N = brazo(C, "saco", "saco", PIEL, g=3, gm=3, sem=114, margen=8)
caja(G, 7, 22, 2, 13, 26, 4, "rojoC")                                 # codera
caja(G, 7, 17, -3, 13, 19, 3, "saco", -2)                             # puño doblado
C.par("UpperArm", A); C.par("LowerArm", G)
C.parte("RightHand", N)
# mano izquierda: sostiene el mapa abierto (ríos azules, una ruta punteada roja y una marca)
N2 = Lienzo(22, 22, 22, (-21, 6, -16), semilla=117)
N2.dentro = NUM[PIEL]
mano(N2, PIEL, -13, -7, 11, 19, z0=-3, z1=3)
mp = caja(N2, -11, 10, -14, -9, 24, -2, "papel")
caja(N2, -11, 10, -15, -9, 24, -14, "papel", -2); caja(N2, -11, 10, -2, -9, 24, -1, "papel", -2)       # los rollos de las orillas
for (z, y0_, y1_) in ((-12, 12, 16), (-11, 15, 19), (-10, 18, 22)):                                     # río
    pinta(N2, -11, y0_, z, -8, y1_, z + 1, "tinta", 1)
for (z, y) in ((-8, 13), (-7, 15), (-6, 17), (-5, 19)):                                                 # ruta
    pinta(N2, -11, y, z, -8, y + 1, z + 1, "rojoC", 1)
pinta(N2, -11, 20, -5, -8, 22, -3, "rojoC")
pinta(N2, -11, 11, -6, -8, 12, -3, "tinta")
C.parte("LeftHand", N2)

# ───────────── PIERNAS largas y flacas, botines ─────────────
P, Q, F = pierna(C, "gris", "gris", "cafe", g=3, gz=3, largo_pie=7, sem=118)
caja(Q, 1, 2, -4, 7, 7, 4, "cafe"); caja(Q, 1, 6, -4, 7, 7, 4, "cafe", 2)
for y in (3, 5):
    caja(Q, 3, y, -5, 5, y + 1, -4, "papel", -1)                      # agujetas
caja(Q, 7, 3, -1, 8, 6, 1, "laton", -1)                               # hebilla del botín
caja(P, 1, 11, -4, 5, 14, -3, "rojoC")                               # parche en la rodilla
C.par("UpperLeg", P); C.par("LowerLeg", Q); C.par("Foot", F)

# ───────────── LA BUFANDA (cuelga atrás, a su izquierda) ─────────────
K = tira((-9, 16, 4), -6, -2, 19, 34, 6, "rojoC", 119, g=2, picos=((-6, 2), (-4, 1), (-3, 2)), rayas=(22, 24), mat_raya="papel")
C.extra("Bufanda", "UpperTorso", (-4, 34, 7), K, cuelga=dict(punta=(0, -15, 1), tope=50, dura=45, atras=True))

if __name__ == "__main__":
    pose = {}
    brazos(pose, hombro=(-70, 0, 10), codo=(-25, 0, 0))
    brazos(pose, hombro=(-30, 0, -10), codo=(-80, 0, 0), lado="Left")
    final(C, "Cartografo", pose)
