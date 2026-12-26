"""MAESTRA: la maestra de armas. Morena, fuerte y seria pero de buen humor: trenzas recogidas en corona, cicatriz en la ceja, peto de cuero,
una hombrera de bronce vieja con musgo, faja verde con las puntas colgando y la espada de madera de entrenar cruzada a la espalda.
    ../blender/venv/bin/python maestra.py [vistas|fotos]
"""
from vecinos_base import *

PIEL = "pielOscura"
material("cueroP", Material(["#1E110B", "#2F1B11", "#442818", "#5A3520", "#72452A", "#8B5836", "#A56E47", "#BF8A5E"], base=4, ruido=.45, filo=1.0))
material("bronceV", Material(["#2E2410", "#4A3A16", "#6A5420", "#8A702C", "#A88C3C", "#BCA250", "#CDB668", "#D9C79E"], base=3, metal=.25, rugoso=.5, ruido=.45, filo=1.1))
material("verdeF", Material(["#0C2414", "#12361C", "#1A4C26", "#246432", "#327E40", "#469A52", "#62B46A", "#86CC88"], base=4, ruido=.3, filo=.9))
material("lino", Material(["#3E372B", "#554C3C", "#6D624E", "#857962", "#9C9076", "#B0A58A", "#C2B89C", "#D0C7AC"], base=5, ruido=.3, filo=.8))
material("pardo", Material(["#17120F", "#231B16", "#31261E", "#413328", "#534234", "#675342"], base=3, ruido=.4, filo=.8))
material("peloN", Material(["#0A080C", "#120E14", "#1C161E", "#28202A", "#362C38", "#483C4A", "#5C4E5E"], base=2, ruido=.4, filo=.8))
material("maderaE", Material(["#3A2412", "#52351A", "#6C4824", "#875E30", "#A2763E", "#BA9052", "#D0AA6C"], base=4, ruido=.5, filo=.9))

C = Cuerpo("Maestra", **puntos(cadera=17, cuello=32, hombro=(9, 29), brazo=(6.5, 6), rodilla=9.5, pierna=4.5, codo_x=3))
C.alto = 5.9

# ───────────── CABEZA ─────────────
H, y0, top = cabeza(C, PIEL, hw=8, hd=8, alto=16, sem=91)             # y0 = 31, coronilla 47
cara(H, -8, PIEL, 38, sep=2, ojo=(2, 3), ceja="peloN", ceja_dy=0, ceja_tilt=-1, boca="sonrisa", boca_y=33, ancho_boca=3, chapas=True)
pinta(H, -6, 43, -8, 6, 44, -7, PIEL, 1); pinta(H, 3, 34, -8, 7, 36, -7, PIEL, 1); pinta(H, -7, 34, -8, -3, 36, -7, PIEL, 1)   # luz en frente y pómulos
pinta(H, 3, 40, -8, 4, 45, -7, "pielClara", -1)                       # la cicatriz que le cruza la ceja derecha
pinta(H, 2, 44, -8, 3, 46, -7, "pielClara", -1)
# pelo negro: raya en medio, corona de trenzas y un chongo trenzado atrás
caja(H, -8, 44, -9, 8, 48, 9, "peloN"); caja(H, -9, 36, 2, 9, 47, 9, "peloN")
caja(H, -2, 44, -9, 2, 45, -7, PIEL)                                  # la frente asoma por la raya
par(H, 6, 40, -9, 9, 46, -6, "peloN", 1)
dm = caja(H, -7, 47, -7, 7, 49, 7, "peloN"); H.bisel(dm.c, 1)
for x in (-5, -2, 1, 4):
    caja(H, x, 48, -6, x + 1, 50, 6, "peloN", 2)                    # trencitas pegadas, de la frente a la nuca
tr = caja(H, -9, 44, -9, 9, 47, 9, "peloN", 2); H.bisel(tr.c, 1)     # la trenza gruesa que rodea la cabeza
caja(H, -2, 44, -9, 2, 45, -8, None)
for k in range(-8, 8, 2):                                             # el tejido de la trenza
    tono(H, k, 44, -9, k + 1, 47, -8, -3 if k % 4 else 1); tono(H, k, 44, 8, k + 1, 47, 9, -3 if k % 4 else 1)
for k in range(-7, 7, 2):
    tono(H, 8, 44, k, 9, 47, k + 1, -3 if k % 4 else 1); tono(H, -9, 44, k, -8, 47, k + 1, -3 if k % 4 else 1)
ch = caja(H, -4, 38, 9, 4, 46, 13, "peloN", 1); H.bisel(ch.c, 1)
caja(H, -5, 41, 9, 5, 43, 13, "verdeF")                               # listón verde
par(H, 9, 34, -1, 10, 36, 1, "bronceV", 1)                            # aretes de bronce
C.parte("Head", H)

# ───────────── PECHO: camisa de lino, peto de cuero, hombrera de bronce con musgo, espada de madera a la espalda ─────────────
T, B = tronco(C, "lino", PIEL, tw=8, td=5, hombros=9, sem=92, margen=(12, 10, 14))
T.dentro = NUM["pardo"]
pt = caja(T, -8, 18, -7, 8, 30, 6, "cueroP"); T.bisel(pt.c, 1, "y")              # peto
caja(T, -8, 29, -7, 8, 30, 6, "cueroP", 2)
caja(T, -4, 30, -6, 4, 32, 5, "lino")                                # el cuello de la camisa
for y in (20, 24):
    caja(T, -8, y, -8, 8, y + 2, 7, "cueroP", -2)                    # correas del peto
    caja(T, 5, y, -9, 7, y + 2, -8, "bronceV")
pinta(T, -3, 26, -7, 3, 29, -6, "cueroP", 2); pinta(T, -2, 27, -7, 2, 28, -6, "cueroP", -2)   # refuerzo del pecho
caja(T, -6, 25, -8, -3, 28, -7, "bronceV"); caja(T, -5, 26, -9, -4, 27, -8, "turq")           # broche del gremio
hb = caja(T, 8, 28, -6, 15, 35, 6, "bronceV"); T.bisel(hb.c, 2)                 # la hombrera (su hombro derecho)
caja(T, 9, 26, -5, 15, 29, 5, "bronceV", -2)
hb.musgo("frente", 0, 6, 0, 4, semilla=2); hb.musgo("der", 2, 10, 0, 5, semilla=5)
caja(T, 11, 31, -7, 13, 33, -6, "bronceV", 2)
for k in range(13):                                                   # tahalí que cruza el pecho (de su hombro izquierdo a la cadera derecha)
    x = -8 + k
    y = 30 - k
    caja(T, x, y, -8, x + 3, y + 1, -7, "pardo", 1)
# espada de madera de entrenar, cruzada a la espalda con el mango arriba a su izquierda
for k in range(24):
    x = -10 + k * 0.75
    y = 37 - k
    caja(T, x, y, 7, x + 3, y + 1, 9, "maderaE", 1 if k > 6 else -1)
caja(T, -13, 31, 7, -5, 33, 10, "maderaE", -2)                        # la cruz (guarda) de la espada
caja(T, -11, 37, 7, -8, 39, 9, "bronceV")
C.parte("UpperTorso", T)
B.dentro = NUM["pardo"]
caja(B, -8, 13, -5, 8, 22, 5, "pardo")
fj = caja(B, -9, 17, -7, 9, 22, 7, "verdeF"); B.bisel(fj.c, 1, "y")              # faja verde
tono(B, -9, 19, -7, 9, 20, 7, -2)
caja(B, -9, 19, -8, 9, 21, 8, "cueroP", -2); caja(B, -2, 18, -9, 2, 22, -8, "bronceV")       # cinturón y hebilla
for x in (-7, -3, 2, 6):                                              # faldón de tiras de cuero
    caja(B, x, 11, -7, x + 3, 18, -5, "cueroP", (x % 2) * 1 - 1); caja(B, x, 11, 5, x + 3, 18, 7, "cueroP", -1)
    pinta(B, x + 1, 12, -7, x + 2, 13, -6, "bronceV")
C.parte("LowerTorso", B)

# ───────────── BRAZOS: mangas cortas, brazales de cuero, manos vendadas ─────────────
A, G, N = brazo(C, PIEL, PIEL, PIEL, g=3, gm=3, sem=94)
caja(A, 9, 28, -4, 16, 32, 4, "lino", -2); caja(A, 9, 27, -4, 16, 28, 4, "lino", -4)
bz = caja(G, 8, 17, -4, 16, 23, 4, "cueroP"); G.bisel(bz.c, 1, "y")
caja(G, 8, 19, -4, 16, 20, 4, "bronceV", -1)
caja(G, 9, 15, -3, 15, 17, 3, "lino", -1)                             # vendas de la muñeca
pinta(N, 9, 13, -4, 16, 17, 4, "lino", -1)
C.par("UpperArm", A); C.par("LowerArm", G); C.par("Hand", N)

# ───────────── PIERNAS: pantalón pardo, botas altas con rodillera ─────────────
P, Q, F = pierna(C, "pardo", "cueroP", "cueroP", g=4, gz=4, largo_pie=8, sem=97)
caja(Q, 1, 8, -5, 9, 11, 5, "cueroP", 1); caja(Q, 2, 9, -6, 7, 12, -5, "bronceV", -1)         # vuelta de la bota y rodillera
for y in (4, 6):
    caja(Q, 1, y, -5, 9, y + 1, -4, "pardo")
caja(F, 1, 3, -6, 9, 4, 5, "pardo", 1)
C.par("UpperLeg", P); C.par("LowerLeg", Q); C.par("Foot", F)

# ───────────── LAS PUNTAS DE LA FAJA (cuelgan a su izquierda) ─────────────
K = tira((-14, 4, -5), -11, -8, 7, 20, -3, "verdeF", 99, g=3, picos=((-11, 2), (-9, 1)), rayas=(10, 12), mat_raya="bronceV")
C.extra("Faja", "LowerTorso", (-9.5, 20, -1.5), K, cuelga=dict(punta=(0, -12, 0), tope=45, dura=45, atras=False))

if __name__ == "__main__":
    pose = {}
    brazos(pose, hombro=(-35, 0, -35), codo=(-95, 0, 0))
    brazos(pose, hombro=(-35, 0, 35), codo=(-95, 0, 0), lado="Left")
    final(C, "Maestra", pose)
