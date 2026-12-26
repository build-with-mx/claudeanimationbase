"""GUARDIANA: la anciana serena que cuida el altar de los poderes. Túnica morada y oro con capucha, trenza blanca larga que cuelga al frente,
tres cristalitos de luz violeta que giran a su alrededor y un báculo con gema. Su broche turquesa del gremio cierra la capa.
    ../blender/venv/bin/python guardiana.py [vistas|fotos]
"""
from vecinos_base import *

PIEL = "pielTrigo"
material("morado", Material(["#160A26", "#22103A", "#311852", "#42226C", "#553088", "#6B42A4", "#8660BE", "#A684D6"], base=4, ruido=.3, filo=.9))
material("moradoO", Material(["#0E0618", "#170A28", "#21103A", "#2D184E", "#3A2262", "#4A3078"], base=3, ruido=.3, filo=.8))
material("oroG", Material(["#4A2C06", "#70470C", "#986614", "#BD871E", "#DBA72E", "#EEC450", "#FADF84"], base=4, metal=.25, rugoso=.5, ruido=.35, filo=1.1))
material("cana", Material(["#5E6278", "#787C92", "#9296AA", "#A9ADBE", "#BCC0CE", "#CBCED8", "#D6D8DF"], base=3, ruido=.3, filo=.8))
material("palo", Material(["#241710", "#38241A", "#4E3424", "#664630", "#7F5A3E", "#98704E"], base=3, ruido=.5, filo=.9))
material("lila", Material(["#3E2A5E", "#57407E", "#735A9E", "#9278BC", "#B29AD6", "#D0BEEA"], base=3, ruido=.3, filo=.8))
material("violeta", Material(luz="#B46CFF", derrame=2, fuerza=.45))

C = Cuerpo("Guardiana", **puntos(cadera=15, cuello=29, hombro=(8, 27), brazo=(6, 5.5), rodilla=8.5, pierna=4, codo_x=3))
C.alto = 5.5

# ───────────── CABEZA: sin capucha; pelo blanco plateado partido en medio, diadema de oro con gema, chongo atrás ─────────────
H, y0, top = cabeza(C, PIEL, hw=8, hd=8, alto=16, sem=71)             # y0 = 28, coronilla 44
cara(H, -8, PIEL, 35, sep=2, ojo=(2, 3), iris="lila", ceja="cana", ceja_dy=0, ceja_tilt=1, boca="sonrisa", boca_y=30, ancho_boca=3)
pinta(H, 7, 35, -8, 8, 36, -7, PIEL, -2); pinta(H, -8, 35, -8, -7, 36, -7, PIEL, -2)        # patas de gallo
pinta(H, 4, 31, -8, 5, 33, -7, PIEL, -2); pinta(H, -5, 31, -8, -4, 33, -7, PIEL, -2)        # surcos de la sonrisa
cp = caja(H, -9, 41, -9, 9, 47, 9, "cana"); H.bisel(cp.c, 2)          # el pelo: casquete con volumen
caja(H, -9, 31, 1, 9, 45, 9, "cana", -1)                              # nuca
par(H, 8, 30, -5, 10, 44, 5, "cana")                                  # volumen a los lados, tapa las orejas
par(H, 9, 33, -3, 11, 41, 4, "cana", 1)
caja(H, -1, 41, -9, 1, 46, 2, "cana", -3)                             # la raya en medio
for (x0, x1, yb) in ((-8, -6, 39), (-6, -4, 40), (-4, -1, 41), (1, 3, 41), (3, 6, 40), (6, 8, 38)):     # mechones desiguales en la frente
    caja(H, x0, yb, -9, x1, 42, -7, "cana", 1 if (x0 + 8) % 4 else 0)
for x in (-6, -3, 3, 6):
    tono(H, x, 42, -9, x + 1, 46, 9, -2)
for x in (-6, -2, 2, 5):
    tono(H, x, 31, 8, x + 1, 44, 9, -2)
caja(H, -9, 42, -10, 9, 43, 9, "oroG"); caja(H, -10, 42, -5, 10, 43, 5, "oroG")           # diadema delgada de oro
caja(H, -1, 41, -10, 1, 44, -9, "oroG", 1); pinta(H, -1, 42, -10, 1, 43, -9, "lila", 2)   # con su gema violeta (pintada)
ch = caja(H, -4, 40, 9, 4, 48, 14, "cana", 1); H.bisel(ch.c, 2)       # chongo alto atrás
caja(H, -5, 43, 9, 5, 45, 14, "morado")                               # listón morado
caja(H, 4, 46, 10, 6, 50, 12, "oroG"); caja(H, -6, 45, 11, -4, 48, 13, "oroG", -1)        # dos pasadores de oro cruzados
caja(H, -10, 31, -9, -7, 35, -6, "cana", 1)                           # de aquí arranca la trenza (su lado izquierdo)
C.parte("Head", H)

# ───────────── PECHO: túnica, capita con ribete y el broche ─────────────
T, B = tronco(C, "morado", PIEL, tw=7, td=5, hombros=8, sem=72)
T.dentro = NUM["moradoO"]
cpa = caja(T, -10, 23, -7, 10, 30, 7, "morado", 1); T.bisel(cpa.c, 2, "y")      # capita sobre los hombros
caja(T, -10, 23, -7, 10, 24, 7, "oroG")
caja(T, -10, 22, -7, 10, 23, 7, "morado", -2)
for x in range(-9, 10, 4):                                            # ondas de la orilla de la capita
    caja(T, x, 21, -7, x + 2, 22, 7, "oroG", -1)
par(T, 6, 29, -5, 11, 31, 5, "morado", 2)                             # hombreras suaves de la capa
caja(T, -2, 25, -9, 2, 29, -7, "oroG"); caja(T, -1, 26, -10, 1, 28, -9, "turq")           # broche del gremio
caja(T, -2, 16, -6, 2, 24, -5, "oroG", -1)                            # franja central de la túnica
for y in (17, 20):
    pinta(T, -1, y, -6, 1, y + 2, -5, "lila", 1)
for k in range(4):                                                    # un rombo de oro bordado en la espalda de la capita
    pinta(T, -1 - k, 26 - k, 6, 1 + k, 27 - k, 7, "oroG") if k < 3 else None
    pinta(T, -3 + k, 23 + k, 6, 3 - k, 24 + k, 7, "oroG") if k < 3 else None
pinta(T, -1, 25, 6, 1, 26, 7, "lila", 1)
par(T, 4, 14, -6, 5, 23, -5, "moradoO")                              # pliegues de la túnica
par(T, 4, 14, 5, 5, 23, 6, "moradoO")
cu = caja(T, -9, 28, -6, 9, 32, 8, "morado", 1); T.bisel(cu.c, 1)      # la capucha caída: rollo ancho alrededor del cuello
caja(T, -5, 29, -5, 5, 33, 5, None); caja(T, -4, 27, -4, 4, 31, 4, PIEL, -1)
caja(T, -9, 31, -7, 9, 32, 8, "oroG"); caja(T, -5, 31, -5, 5, 32, 5, None)
bo = caja(T, -7, 21, 6, 7, 31, 11, "morado", -1); T.bisel(bo.c, 2)    # y la bolsa de la capucha colgando en la espalda
caja(T, -6, 22, 10, 6, 23, 12, "oroG", -1); caja(T, -1, 19, 9, 1, 22, 11, "oroG")
for x in (-4, 3):
    tono(T, x, 22, 10, x + 1, 30, 11, -2)
C.parte("UpperTorso", T)
B.dentro = NUM["moradoO"]
fj = caja(B, -8, 15, -6, 8, 20, 6, "oroG", -1); B.bisel(fj.c, 1, "y")           # ceñidor
caja(B, -8, 17, -6, 8, 18, 6, "lila")
caja(B, -3, 11, -7, 3, 16, -6, "oroG", -1); caja(B, -2, 9, -7, 2, 11, -6, "oroG", -2)     # la caída del ceñidor
pinta(B, -1, 12, -7, 1, 14, -6, "lila", 1)
C.parte("LowerTorso", B)

# ───────────── BRAZOS: mangas anchas de campana, manos chicas ─────────────
A, G, N = brazo(C, "morado", "morado", PIEL, g=3, gm=3, sem=74)
mg = caja(G, 7, 15, -5, 15, 21, 5, "morado", -1); G.bisel(mg.c, 1, "y")         # la campana de la manga
caja(G, 7, 15, -5, 15, 16, 5, "oroG")
caja(G, 9, 14, -3, 13, 16, 3, "moradoO")
C.par("UpperArm", A); C.par("LowerArm", G)
C.parte("LeftHand", N, espejo=True)
# mano derecha con el BÁCULO de pie: palo a lo largo de Y, por fuera del brazo; punta a un cubito del piso y la gema arriba de la cabeza
N2 = Lienzo(20, 58, 16, (4, 0, -8), semilla=79)
N2.dentro = NUM[PIEL]
mano(N2, PIEL, 8, 14, 8, 16, z0=-3, z1=3)
caja(N2, 15, 1, -2, 17, 46, 0, "palo")
caja(N2, 13, 10, -3, 18, 14, 1, PIEL, -1)                             # los dedos que lo abrazan
for y in (5, 20, 30, 40):
    caja(N2, 14, y, -3, 18, y + 2, 1, "oroG", -1)
caja(N2, 15, 0, -2, 17, 2, 0, "oroG", -2)                             # regatón
caja(N2, 14, 45, -3, 18, 48, 1, "oroG"); caja(N2, 13, 47, -2, 15, 53, 0, "oroG", 1); caja(N2, 17, 47, -2, 19, 53, 0, "oroG", 1)   # la horquilla
caja(N2, 15, 48, -3, 17, 53, 1, "violeta"); caja(N2, 15, 49, -4, 17, 52, 2, "violeta")
C.parte("RightHand", N2)

# ───────────── PIERNAS: la falda de la túnica, partida en dos para que camine ─────────────
P, Q, F = pierna(C, "morado", "morado", "moradoO", g=4, gz=5, largo_pie=8, sem=77, hueco=0)
caja(P, 0, 6, -6, 9, 12, 6, "morado")
caja(Q, 0, 2, -6, 9, 11, 6, "morado", -1)
caja(Q, 0, 2, -6, 9, 4, 6, "oroG")                                    # ribete del ruedo
for x in (1, 5):                                                      # greca escalonada bordada en relieve
    caja(Q, x, 5, -7, x + 2, 6, -6, "oroG", 1); caja(Q, x + 1, 6, -7, x + 3, 7, -6, "oroG", 1); caja(Q, x, 5, 6, x + 2, 6, 7, "oroG", 1); caja(Q, x + 1, 6, 6, x + 3, 7, 7, "oroG", 1)
for z in (-4, 0, 3):
    caja(Q, 9, 5, z, 10, 7, z + 2, "oroG", 1)
for z in (-4, 0, 3):
    pinta(Q, 0, 5, z, 9, 6, z + 1, "lila")
tono(P, 0, 6, -6, 1, 17, 6, -3); tono(Q, 0, 2, -6, 1, 11, 6, -3)
for x in (3, 6):
    caja(P, x, 6, -7, x + 1, 13, -6, "morado", 1); caja(Q, x, 4, -7, x + 1, 11, -6, "morado", 1); caja(Q, x, 4, 6, x + 1, 11, 7, "morado", 1)      # el pliegue del centro
C.par("UpperLeg", P); C.par("LowerLeg", Q); C.par("Foot", F)

# ───────────── TRENZA blanca (cuelga al frente, sobre su hombro izquierdo) ─────────────
K = Lienzo(10, 26, 8, (-14, 10, -13), semilla=81)
K.dentro = NUM["cana"]
for k, y in enumerate(range(31, 16, -3)):
    caja(K, -11 - (k % 2), y - 3, -11, -8 - (k % 2), y, -9, "cana", -(k % 2))
caja(K, -11, 18, -11, -8, 19, -9, "oroG"); caja(K, -10, 15, -11, -9, 18, -10, "cana", 1)
C.extra("Trenza", "Head", (-9.5, 31, -9), K, cuelga=dict(punta=(0, -15, -1), tope=35, dura=55, atras=False))

# ───────────── TRES CRISTALITOS que giran a su alrededor ─────────────
X = Lienzo(44, 14, 44, (-22, 50, -22), semilla=82)
for (x, z, y) in ((0, -15, 53), (13, 8, 56), (-13, 8, 54)):
    caja(X, x - 1, y, z - 1, x + 1, y + 4, z + 1, "violeta")
    caja(X, x - 2, y + 1, z - 1, x + 2, y + 3, z + 1, "violeta"); caja(X, x - 1, y + 1, z - 2, x + 1, y + 3, z + 2, "violeta")
C.extra("Cristales", "UpperTorso", (0, 56, 0), X, flota=dict(eje=(0, 1, 0), gira=1.1, sube=1.0, fase=0))

if __name__ == "__main__":
    pose = {}
    brazos(pose, hombro=(-50, 0, 15), codo=(-60, 0, 0))
    brazos(pose, hombro=(-40, 0, -25), codo=(-70, 0, 0), lado="Left")
    final(C, "Guardiana", pose)
