"""HERRERA: la herrera del refugio. Grandota y sonriente, brazos fuertes arremangados, mandil de cuero con quemones, goggles en la frente,
paliacate naranja con las puntas colgando, tiznada; guantes de fragua y un martillo con la cara todavía al rojo. Su broche turquesa del gremio va en el tirante.
    ../blender/venv/bin/python herrera.py           → sal/Herrera.glb/.json/_color.png
    ../blender/venv/bin/python herrera.py fotos     → además sal/Herrera_vistas.png, _frente.png y _mueve.jpg
"""
from vecinos_base import *

PIEL = "pielMorena"
material("camisa", Material(["#4E4032", "#6A5946", "#86735A", "#A28D70", "#BBA685", "#CFBC99", "#DCCBA8", "#E2D3B0"], base=5, ruido=.3, filo=.8))
material("mandil", Material(["#24120A", "#38200F", "#4F2F16", "#68401F", "#82552B", "#9C6C3A", "#B5864E", "#CCA168"], base=4, ruido=.5, filo=1.0))
material("guanteH", Material(["#0E0A0C", "#171114", "#221A1D", "#2F2528", "#3E3235", "#504245", "#655558"], base=2, ruido=.4, filo=.9))
material("pana", Material(["#15151C", "#20212B", "#2D303C", "#3C4150", "#4D5364", "#60677A", "#757D90"], base=3, ruido=.45, filo=.8))
material("paliacate", Material(["#6A2206", "#8F3208", "#B6460C", "#D95F12", "#F07C1E", "#FA9A3A", "#FFB95E", "#FFD68C"], base=4, ruido=.3, filo=.9))
material("pelo", Material(["#0C0A10", "#15111A", "#201A26", "#2E2634", "#3E3545"], base=2, ruido=.4, filo=.8))
material("bronce", Material(["#3A2208", "#5A3810", "#7E521A", "#A06E26", "#BE8C36", "#D6A94E", "#E8C672", "#F6E2A0"], base=4, metal=.25, rugoso=.5, ruido=.4, filo=1.1))
material("acero", Material(["#1E242E", "#313A47", "#485361", "#63707F", "#828F9C", "#A3AFB9", "#C6CFD6", "#E6ECEF", "#FFFFFF"], base=4, metal=.3, rugoso=.4, ruido=.35, filo=1.2))
material("vidrio", Material(["#16323C", "#215060", "#2E7386", "#4A9BAA", "#7CC4CC", "#B8E6E8"], base=2, metal=.2, rugoso=.25, ruido=.1, filo=.4))
material("madera", Material(["#2A190E", "#402716", "#583720", "#724A2C", "#8C5F3A", "#A6774C"], base=3, ruido=.5, filo=.9))
material("tizne", Material(["#17110F", "#241A16", "#33261F"], base=1, ruido=.4, filo=.2))
material("rojoVivo", Material(luz="#FF7A1E", derrame=2, fuerza=.45))

C = Cuerpo("Herrera", raiz=(0, 16, 0), cintura=(0, 19, 0), cuello=(0, 31, 0), hombro=(10, 28, 0), codo=(13.5, 21.5, 0), muneca=(13.5, 15.5, 0),
           cadera=(5, 16, 0), rodilla=(5, 9, 0), tobillo=(5, 3, 0))
C.alto = 6.1

# ───────────── CABEZA ─────────────
H = Lienzo(34, 32, 36, (-17, 26, -18), semilla=31)
H.dentro = NUM[PIEL]
caja(H, -3, 28, -3, 3, 32, 3, PIEL, -2)                         # cuello
hd = caja(H, -9, 30, -8, 9, 47, 8, PIEL)
H.bisel(hd.c, 1)
H.bisel(hd.c, 2, "y")
par(H, 9, 35, -2, 10, 39, 1, PIEL, -1)                          # orejas
# pelo negro: nuca, patillas y un chongo despeinado que asoma por arriba del paliacate
caja(H, -9, 32, 3, 9, 47, 9, "pelo")
for x in (-6, -2, 3, 6):
    tono(H, x, 32, 8, x + 1, 43, 9, 2 if x % 2 else -1)
par(H, 8, 34, -3, 10, 45, 4, "pelo")
par(H, 7, 37, -9, 9, 43, -7, "pelo", 1)                         # mechones junto a la cara
caja(H, 6, 35, -9, 8, 37, -7, "pelo", 1)
ch = caja(H, -5, 48, 0, 5, 54, 9, "pelo"); H.bisel(ch.c, 2)
caja(H, 3, 52, 2, 6, 55, 5, "pelo", 1); caja(H, -6, 51, 5, -3, 54, 8, "pelo", 1); caja(H, -1, 53, 6, 2, 56, 9, "pelo", 1)
# paliacate naranja: banda ancha y casquete, con lunares crema y el nudo atrás a su derecha
pb = caja(H, -10, 43, -9, 10, 48, 9, "paliacate"); H.bisel(pb.c, 1, "y")
pc = caja(H, -9, 47, -8, 9, 50, 6, "paliacate", 1); H.bisel(pc.c, 1)
tono(H, -10, 43, -9, 10, 44, 9, -2)
for z, y in ((-5, 45), (0, 46), (5, 45)):
    pinta(H, 9, y, z, 10, y + 1, z + 1, "camisa", 1), pinta(H, -10, y, z + 1, -9, y + 1, z + 2, "camisa", 1)
for x, z in ((-5, -3), (2, 1), (6, -4), (-2, 3)):
    pinta(H, x, 49, z, x + 1, 50, z + 1, "camisa", 1)
kn = caja(H, 3, 42, 9, 9, 47, 12, "paliacate", -1); H.bisel(kn.c, 1)
tono(H, 5, 42, 9, 7, 47, 12, -2)
# goggles subidos sobre el paliacate: correa oscura y dos aros de bronce con vidrio
caja(H, -10, 45, -9, 10, 47, 9, "guanteH", -1)
for s in (1, -1):
    x0, x1 = sorted((s * 1, s * 8))
    g = caja(H, x0, 43, -11, x1, 49, -8, "bronce"); H.bisel(g.c, 1, "z")
    caja(H, x0 + 1, 44, -11, x1 - 1, 48, -10, "vidrio")
    caja(H, x0 + 1, 44, -12, x1 - 1, 48, -11, None)
    pinta(H, x1 - 3, 46, -11, x1 - 1, 47, -10, "vidrio", 3)       # reflejo
    pinta(H, x1 - 2, 45, -11, x1 - 1, 46, -10, "vidrio", 3)
caja(H, -1, 45, -10, 1, 47, -9, "bronce", -1)
par(H, 8, 45, -10, 10, 47, -8, "bronce", -1)
# la cara: ojos grandes, cejas gruesas alegres, sonrisota con dientes, chapas y tizne
cara(H, -8, PIEL, 36, sep=2, ojo=(2, 3), ceja="pelo", ceja_dy=0, ceja_tilt=1, boca="grande", boca_y=31, ancho_boca=3)
pinta(H, -8, 33, -8, -6, 35, -7, "tizne"); pinta(H, -7, 32, -8, -5, 33, -7, "tizne", 1)          # tizne en el cachete
pinta(H, 6, 41, -8, 8, 42, -7, "tizne", 1)
C.parte("Head", H)

# ───────────── PECHO ─────────────
T = Lienzo(40, 24, 30, (-20, 13, -15), semilla=32)
T.dentro = NUM["mandil"]
pe = caja(T, -9, 17, -6, 9, 31, 6, "camisa"); T.bisel(pe.c, 1, "y")
ho = caja(T, -11, 27, -5, 11, 32, 5, "camisa"); T.bisel(ho.c, 1)                # hombros anchos
caja(T, -4, 30, -5, 4, 33, 4, PIEL, -1)                          # escote redondo de la camisa: sólo el cuello
caja(T, -5, 31, -6, 5, 32, 5, "camisa", -2)
tono(T, -9, 17, -6, 9, 18, 6, -2)
# mandil: peto grueso, tirantes cruzados en la espalda, bolsa con herramienta y el broche del gremio
bib = caja(T, -7, 17, -8, 7, 28, -6, "mandil"); T.bisel(bib.c, 1, "z")
tono(T, -7, 27, -8, 7, 28, -6, 2)
for s in (1, -1):
    x0, x1 = sorted((s * 4, s * 7))
    caja(T, x0, 27, -7, x1, 33, 6, "mandil", -1)                # tirante por encima del hombro
    caja(T, x0, 32, -5, x1, 33, 5, "mandil", 1)
for k in range(9):                                               # los tirantes se cruzan atrás
    y = 30 - k
    x = 6 - k
    caja(T, x - 2, y, 6, x + 1, y + 1, 7, "mandil", -1)
    caja(T, -x - 1, y, 6, -x + 2, y + 1, 7, "mandil", -1)
caja(T, -2, 23, 6, 2, 27, 8, "bronce")                           # argolla donde se cruzan
caja(T, -1, 24, 7, 1, 26, 8, "guanteH")
caja(T, -4, 19, -9, 4, 24, -8, "mandil", 1)                      # bolsa del peto
tono(T, -4, 23, -9, 4, 24, -8, -3)
caja(T, -3, 24, -9, -2, 27, -8, "acero", 1); caja(T, -1, 24, -9, 0, 26, -8, "acero", -1); caja(T, 1, 24, -9, 3, 25, -8, "madera", 1)   # pinzas y lápiz
caja(T, -7, 25, -9, -4, 28, -8, "bronce")                        # broche del gremio en su tirante izquierdo
caja(T, -6, 26, -10, -5, 27, -9, "turq")
for x, y in ((3, 26), (5, 20), (-6, 21)):                        # quemones
    pinta(T, x, y, -8, x + 2, y + 2, -7, "mandil", -3)
    pinta(T, x, y, -8, x + 1, y + 1, -7, "tizne", 1)
pinta(T, 5, 22, -8, 6, 23, -7, "paliacate", 1)
for x in (-6, 6):                                                # remaches
    pinta(T, x, 18, -8, x + (1 if x < 0 else -1) * 0 + 1, 19, -7, "bronce", 1)
C.parte("UpperTorso", T)

# ───────────── CADERA: cinturón y la falda del mandil ─────────────
B = Lienzo(30, 20, 28, (-15, 5, -14), semilla=33)
B.dentro = NUM["pana"]
caja(B, -8, 12, -6, 8, 20, 6, "pana")
cn = caja(B, -9, 16, -7, 9, 20, 7, "guanteH", 1); B.bisel(cn.c, 1, "y")        # cinturón
tono(B, -9, 16, -7, 9, 17, 7, -2)
fa = caja(B, -7, 12, -9, 7, 19, -6, "mandil")                     # falda del mandil hasta la rodilla
B.bisel(fa.c, 1, "z")
caja(B, -7, 12, -9, -5, 13, -6, None); caja(B, 5, 12, -9, 7, 13, -6, None)
tono(B, -7, 12, -9, 7, 13, -8, 2)                                  # orilla gastada
tono(B, -1, 13, -9, 0, 19, -8, -2)                                # costura
caja(B, 1, 13, -10, 6, 16, -9, "mandil", 1); tono(B, 1, 13, -10, 6, 14, -9, -3)   # remiendo
for x, y in ((-6, 14), (3, 17)):
    pinta(B, x, y, -9, x + 2, y + 2, -8, "mandil", -3)
    pinta(B, x + 1, y, -9, x + 2, y + 1, -8, "tizne", 1)
pinta(B, -5, 15, -9, -4, 16, -8, "paliacate", 1)
caja(B, -3, 17, -10, 3, 20, -8, "mandil", -2)                    # nudo del mandil al frente
caja(B, -1, 17, -11, 1, 20, -10, "bronce")
# en la cadera: pinzas colgando a su derecha, trapo a su izquierda
caja(B, 9, 11, -2, 11, 18, 0, "acero", -1); caja(B, 9, 11, 1, 11, 18, 3, "acero", -1); caja(B, 9, 15, -2, 11, 17, 3, "bronce")
caja(B, -11, 12, -3, -9, 18, 2, "camisa", -2); caja(B, -11, 11, -1, -9, 12, 2, "camisa", -3); pinta(B, -11, 13, -3, -10, 16, 0, "tizne", 1)
caja(B, -6, 12, 6, 6, 19, 7, "mandil", -1)                       # las cintas del mandil atrás
C.parte("LowerTorso", B)

# ───────────── BRAZOS fuertes, arremangados ─────────────
A = Lienzo(18, 20, 16, (5, 16, -8), semilla=34)
A.dentro = NUM[PIEL]
a = caja(A, 10, 19, -4, 18, 30, 4, PIEL); A.bisel(a.c, 1)
m = caja(A, 9, 27, -5, 19, 33, 5, "camisa"); A.bisel(m.c, 2)     # manga enrollada, gorda
caja(A, 9, 26, -5, 19, 28, 5, "camisa", -2)
pinta(A, 17, 21, -2, 18, 24, 1, "tizne", 1)                      # tizne en el brazo
C.par("UpperArm", A)

G = Lienzo(18, 16, 16, (5, 11, -8), semilla=35)
G.dentro = NUM[PIEL]
g = caja(G, 11, 13, -3, 17, 24, 3, PIEL, -1); G.bisel(g.c, 1, "y")
mq = caja(G, 10, 13, -4, 18, 18, 4, "guanteH", 1); G.bisel(mq.c, 1, "y")        # el puño del guante de fragua
caja(G, 10, 17, -4, 18, 18, 4, "mandil", 1)
caja(G, 10, 15, -4, 18, 16, 4, "mandil", -1)                     # correa
caja(G, 17, 14, -1, 19, 17, 1, "bronce")
C.par("LowerArm", G)

N = Lienzo(18, 14, 18, (5, 5, -10), semilla=36)
N.dentro = NUM["guanteH"]
mano(N, "guanteH", 10, 17, 8, 16, z0=-4, z1=4, d=1)
caja(N, 16, 11, -4, 18, 15, 4, "mandil", 1)                      # refuerzo de nudillos
C.par("Hand", N)

# ───────────── PIERNAS: pantalón de pana y botas de punta de acero ─────────────
P = Lienzo(14, 16, 16, (-2, 5, -8), semilla=37)
P.dentro = NUM["pana"]
p = caja(P, 1, 7, -5, 10, 18, 5, "pana"); P.bisel(p.c, 1, "y")
caja(P, 2, 8, -6, 9, 12, -5, "mandil", -1); tono(P, 2, 11, -6, 9, 12, -5, 2)    # rodillera
tono(P, 1, 7, -5, 10, 8, 5, -2)
C.par("UpperLeg", P)

Q = Lienzo(14, 14, 16, (-2, 0, -8), semilla=38)
Q.dentro = NUM["guanteH"]
caja(Q, 1, 2, -5, 10, 11, 5, "pana", -1)
bt = caja(Q, 0, 1, -6, 11, 6, 6, "guanteH"); Q.bisel(bt.c, 1, "y")
caja(Q, 0, 5, -6, 11, 6, 6, "mandil", 1)                         # vuelta de la bota
caja(Q, 4, 2, -7, 7, 5, -6, "mandil", -1); caja(Q, 5, 3, -8, 6, 4, -7, "bronce")   # lengüeta y hebilla
C.par("LowerLeg", Q)

F = Lienzo(14, 10, 24, (-2, 0, -15), semilla=39)
F.dentro = NUM["guanteH"]
f = caja(F, 0, 0, -9, 11, 5, 6, "guanteH"); F.bisel(f.c, 1, "xz")
pt = caja(F, 1, 0, -11, 10, 4, -8, "acero", -2); F.bisel(pt.c, 1)    # casquillo de acero
caja(F, 0, 0, -11, 11, 1, 6, "tizne", -1)                        # suela
pinta(F, 2, 3, -10, 4, 4, -9, "acero", 1)
C.par("Foot", F)

# ───────────── MARTILLO DE FRAGUA: cabeza al frente, la cara que pega (abajo) al rojo ─────────────
W = Lienzo(12, 24, 44, (8, 1, -32), semilla=40)
W.dentro = NUM["acero"]
caja(W, 12, 12, -20, 15, 15, 9, "madera")                        # mango (pasa por el puño en y ≈ 13)
for z in (-2, 1, 4):
    tono(W, 12, 12, z, 15, 15, z + 1, -2)
caja(W, 11, 11, 8, 16, 16, 11, "bronce")                         # pomo
caja(W, 11, 11, -18, 16, 16, -17, "bronce", -1)                  # casquillo
cb = caja(W, 11, 8, -26, 16, 18, -19, "acero"); W.bisel(cb.c, 1, "x")
caja(W, 10, 10, -27, 17, 11, -18, "bronce"); caja(W, 10, 15, -27, 17, 16, -18, "bronce")       # zunchos
caja(W, 12, 18, -25, 15, 20, -20, "acero", 1)                    # la cola del martillo, más angosta
caja(W, 11, 7, -26, 16, 8, -19, "acero", 2)
caja(W, 11, 6, -26, 16, 7, -19, "rojoVivo")                      # la cara que pega, todavía al rojo
pinta(W, 11, 12, -25, 12, 14, -20, "tizne"); pinta(W, 15, 12, -25, 16, 14, -20, "tizne")
C.arma(W)

# ───────────── LAS PUNTAS DEL PALIACATE (cuelgan) ─────────────
K = Lienzo(12, 18, 8, (0, 29, 9), semilla=41)
K.dentro = NUM["paliacate"]
caja(K, 3, 33, 11, 6, 44, 13, "paliacate")
caja(K, 6, 36, 12, 9, 44, 14, "paliacate", -1)
caja(K, 3, 33, 11, 4, 35, 13, None); caja(K, 8, 36, 12, 9, 38, 14, None)
pinta(K, 4, 37, 12, 5, 38, 13, "camisa", 1); pinta(K, 7, 40, 13, 8, 41, 14, "camisa", 1)
C.extra("Paliacate", "Head", (6, 44, 11), K, cuelga=dict(punta=(0, -10, 1), tope=55, dura=45, atras=True))


def fotos():
    vistas("Herrera")
    pose = {}
    brazos(pose, hombro=(-55, 0, 8), codo=(-70, 0, 0))
    brazos(pose, hombro=(10, 0, -12), codo=(-25, 0, 0), lado="Left")
    pose["Head"] = dict(rot=[0, -12, 4])
    retrato("Herrera", pose)
    mueve("Herrera", C.alto)


if __name__ == "__main__":
    C.exportar("sal")
    if "vistas" in sys.argv:
        vistas("Herrera")
    if "fotos" in sys.argv:
        fotos()
