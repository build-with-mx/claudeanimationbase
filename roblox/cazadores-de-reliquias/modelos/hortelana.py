"""HORTELANA: la muchacha de la huerta. Pecosa, sombrero de paja ancho con una flor, dos trenzas pelirrojas, overol verde sobre camisa amarilla,
botas de lodo y su regadera (el pico hacia el frente). Riega inclinada.
    ../blender/venv/bin/python hortelana.py [vistas|fotos]
"""
from vecinos_base import *

PIEL = "pielClara"
material("overol", Material(["#0E2412", "#16361A", "#204C24", "#2C6430", "#3C7E3E", "#52984E", "#6EB064", "#90C884"], base=4, ruido=.35, filo=.9))
material("amarillo_", Material(["#5A3E08", "#80600E", "#A68416", "#C8A420", "#D8B630", "#E2C44A", "#E8CE66"], base=3, ruido=.3, filo=.8))
material("paja", Material(["#5E4A1E", "#7E662A", "#9E8238", "#BA9C4A", "#CBAF5E", "#D6BC70"], base=3, ruido=.5, filo=.9))
material("lodo", Material(["#1A120C", "#281C12", "#3A2A1A", "#4E3A24", "#644C30", "#7A6040"], base=3, ruido=.5, filo=.9))
material("zanahoria", Material(["#5A1E08", "#7E2E0C", "#A44412", "#C65E1C", "#E07A2C", "#F09A4C"], base=3, ruido=.4, filo=.9))
material("lata", Material(["#2A3A40", "#3C5058", "#506870", "#68828A", "#7C959B", "#90A8AC", "#A2B6B8"], base=3, metal=.3, rugoso=.45, ruido=.4, filo=1.1))
material("petalo", Material(["#8A1838", "#B02A4E", "#D04468", "#E86C8A", "#F49CB0"], base=3, ruido=.2, filo=.6))
material("agua", Material(["#1E5E8A", "#2E80B0", "#4AA2D0"], base=1, ruido=.2, filo=.4))

C = Cuerpo("Hortelana", **puntos(cadera=16, cuello=30, hombro=(8, 27), brazo=(6, 5.5), rodilla=9, pierna=4, codo_x=3))
C.alto = 5.6

# ───────────── CABEZA: pecas, trenzas y el sombrerote ─────────────
H, y0, top = cabeza(C, PIEL, hw=8, hd=8, alto=16, sem=131, margen=(12, 16, 12))           # y0 = 29, coronilla 45
cara(H, -8, PIEL, 36, sep=2, ojo=(2, 3), iris="overol", ceja="zanahoria", ceja_dy=0, ceja_tilt=1, boca="grande", boca_y=31, ancho_boca=2, pecas=True)
caja(H, -8, 41, -9, 8, 46, 9, "zanahoria"); caja(H, -9, 33, 2, 9, 45, 9, "zanahoria", -1)        # pelo pelirrojo
caja(H, -8, 40, -9, -4, 42, -7, "zanahoria", 1); caja(H, 3, 40, -9, 8, 42, -7, "zanahoria", 1)  # fleco
for s in (1, -1):                                                     # dos trenzas gorditas con listón
    a, b = sorted((s * 8, s * 11))
    for k, y in enumerate((36, 33, 30, 27, 24)):
        caja(H, a - (k % 2), y, -9, b - (k % 2), y + 3, -6, "zanahoria", k % 2 * 2 - 1)
    caja(H, a - 1, 25, -10, b, 27, -5, "amarillo_")
    caja(H, a, 39, -8, b - 1, 42, 3, "zanahoria", -1)
ala = caja(H, -15, 43, -15, 15, 45, 15, "paja"); H.bisel(ala.c, 4, "y")                   # ala ancha
caja(H, -16, 44, -6, -15, 45, 6, "paja", -1); caja(H, 15, 44, -6, 16, 45, 6, "paja", -1)
co = caja(H, -8, 45, -8, 8, 51, 8, "paja", 1); H.bisel(co.c, 2)
caja(H, -8, 45, -8, 8, 47, 8, "overol")                               # listón verde
for k in range(-14, 15, 3):                                           # el tejido de la paja
    tono(H, k, 44, -15, k + 1, 45, 15, -2)
for r in (11, 14):
    caja(H, -r, 45, -r, r, 46, r, "paja", -1); caja(H, -r + 1, 45, -r + 1, r - 1, 46, r - 1, None)
co = caja(H, -8, 45, -8, 8, 51, 8, "paja", 1); H.bisel(co.c, 2)
for x, z in ((-15, -4), (13, 7), (-6, 14), (4, -15), (15, -9), (-12, 12)):                # la orilla deshilachada
    caja(H, x, 43, z, x + 2, 46, z + 2, None)
for k in (-12, -6, 5, 11):                                            # costuras de la paja en relieve
    caja(H, k, 45, 9, k + 1, 46, 14, "paja", -2); caja(H, 9, 45, k, 14, 46, k + 1, "paja", -2); caja(H, -14, 45, k, -9, 46, k + 1, "paja", -2)
caja(H, -8, 45, -13, -7, 46, -9, "paja", -2)
caja(H, 4, 45, -11, 9, 50, -8, "petalo"); caja(H, 5, 46, -12, 8, 49, -11, "petalo", 1); caja(H, 6, 47, -13, 7, 48, -12, "amarillo_", 1)   # la flor
caja(H, 9, 45, -10, 11, 47, -8, "overol", 2)                          # hojita
C.parte("Head", H)

# ───────────── PECHO: camisa amarilla, peto y tirantes del overol ─────────────
T, B = tronco(C, "amarillo_", PIEL, tw=7, td=5, hombros=8, sem=132)
T.dentro = NUM["overol"]
pt = caja(T, -6, 17, -7, 6, 27, -5, "overol"); caja(T, -7, 17, -6, 7, 22, 6, "overol")           # peto
caja(T, -6, 26, -7, 6, 27, -5, "overol", 2)
par(T, 3, 26, -7, 6, 31, 6, "overol", -1)                             # tirantes
par(T, 4, 25, -8, 5, 27, -7, "amarillo_", 1)                          # botones
caja(T, -3, 20, -8, 3, 24, -7, "overol", -1); caja(T, -3, 23, -8, 3, 24, -7, "overol", 2)         # bolsa del peto
caja(T, -2, 23, -9, -1, 27, -8, "overol", 3); caja(T, -3, 26, -9, 0, 28, -8, "overol", 2)         # un brote que asoma
caja(T, 1, 24, -9, 3, 26, -8, "lata"); caja(T, 1, 22, -9, 2, 24, -8, "lodo", 2)                   # palita
caja(T, -6, 28, -6, -3, 31, -5, "paja"); caja(T, -5, 29, -7, -4, 30, -6, "turq")                  # broche del gremio en el tirante
caja(T, -5, 22, 5, 5, 28, 6, "overol", -1)                            # espalda del overol
for k in range(6):
    pinta(T, -5 + k, 28 + k // 2, 5, -3 + k, 29 + k // 2, 6, "overol", -1); pinta(T, 3 - k, 28 + k // 2, 5, 5 - k, 29 + k // 2, 6, "overol", -1)
C.parte("UpperTorso", T)
B.dentro = NUM["overol"]
caja(B, -8, 12, -6, 8, 21, 6, "overol")
caja(B, -8, 19, -6, 8, 20, 6, "overol", -2)
par(B, 3, 14, -7, 7, 18, -6, "overol", -1)                            # bolsas
par(B, 3, 17, -8, 7, 18, -6, "overol", 2)
for x in (-6, -2, 2, 5):
    caja(B, x, 20, -7, x + 1, 22, -6, "amarillo_", -1)                # trabillas
pinta(B, -7, 12, -6, -4, 15, -5, "amarillo_", -1)                     # parche
caja(B, 8, 13, -2, 11, 19, 3, "lodo", 1); caja(B, 8, 18, -2, 11, 19, 3, "paja")
for z in (-1, 1):                                                     # zanahorias que asoman del morral
    caja(B, 9, 19, z, 10, 21, z + 1, "zanahoria"); caja(B, 9, 21, z, 10, 23, z + 1, "overol", 2)
caja(B, -8, 17, 6, 8, 19, 7, "lodo", 1)                               # cinturón de herramientas atrás
caja(B, -6, 13, 6, -3, 18, 8, "lodo", 2); caja(B, 2, 14, 6, 6, 18, 8, "paja", -1); caja(B, 3, 18, 6, 4, 22, 7, "lata")                   # morralito de semillas
C.parte("LowerTorso", B)

# ───────────── BRAZOS: manga corta amarilla, guantes de jardín ─────────────
A, G, N = brazo(C, PIEL, PIEL, PIEL, g=3, gm=3, sem=134, mano_mat="lodo")
caja(A, 8, 25, -4, 15, 30, 4, "amarillo_", -1); caja(A, 8, 24, -4, 15, 25, 4, "amarillo_", -3)
caja(G, 8, 14, -4, 14, 17, 4, "lodo", 1); caja(G, 8, 16, -4, 14, 17, 4, "paja")                   # puño del guante
C.par("UpperArm", A); C.par("LowerArm", G); C.par("Hand", N)

# ───────────── PIERNAS: overol arremangado y botas de lodo grandotas ─────────────
P, Q, F = pierna(C, "overol", "overol", "lodo", g=4, gz=5, largo_pie=9, sem=137)
caja(Q, 1, 8, -5, 9, 10, 5, "overol", 1)                              # la valenciana
bt = caja(Q, 1, 2, -5, 9, 8, 5, "lodo", 1)
caja(Q, 1, 7, -5, 9, 8, 5, "amarillo_", -2)
pinta(P, 5, 9, -5, 8, 12, -4, "amarillo_", -1)                        # parche en la rodilla
tono(F, -1, 0, -9, 10, 2, 6, -2)                                      # lodo pegado
caja(P, 4, 8, -6, 9, 12, -5, "amarillo_", -2); caja(P, 2, 10, 5, 7, 14, 6, "overol", 2)      # parches cosidos
for z in (-3, 1):
    caja(Q, 9, 3, z, 10, 6, z + 2, "lodo", 3)                         # salpicones de lodo
caja(F, 2, 4, -8, 8, 6, -5, "lodo", 2)
C.par("UpperLeg", P); C.par("LowerLeg", Q); C.par("Foot", F)

# ───────────── REGADERA (pico hacia −Z, delgada en X, el mango donde agarra) ─────────────
W = Lienzo(12, 24, 44, (6, 0, -30), semilla=140)
W.dentro = NUM["lata"]
tq = caja(W, 9, 5, -10, 15, 13, 0, "lata"); W.bisel(tq.c, 1, "x")     # el tanque, debajo de la mano
caja(W, 9, 5, -10, 15, 6, 0, "lata", -2); caja(W, 9, 12, -10, 15, 13, 0, "lata", 2)
caja(W, 11, 13, -8, 13, 15, 6, "lata", -1); caja(W, 11, 8, 4, 13, 15, 6, "lata", -1); caja(W, 11, 8, 0, 13, 10, 5, "lata", -1)   # asa de arriba (la que agarra) y de atrás
for k in range(8):                                                    # el pico, casi derecho hacia el frente
    caja(W, 11, 7 + k * 0.25, -11 - k, 13, 9 + k * 0.25, -10 - k, "lata", 1)
caja(W, 10, 7, -21, 14, 12, -18, "lata", 2); caja(W, 10, 7, -22, 14, 12, -21, "agua")           # la roseta
pinta(W, 9, 8, -8, 10, 11, -4, "amarillo_"); pinta(W, 14, 8, -8, 15, 11, -4, "amarillo_")        # un sol pintado: cuadro amarillo
C.arma(W)

if __name__ == "__main__":
    pose = {"UpperTorso": dict(rot=[18, 0, 0])}
    brazos(pose, hombro=(-45, 0, 0), codo=(-30, 0, 0))
    final(C, "Hortelana", pose)
