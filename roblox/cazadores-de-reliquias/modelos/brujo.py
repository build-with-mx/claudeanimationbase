"""BRUJO DE BRASAS (Tipo `Brujo`, 7 studs): hechicero del Señor de la Guerra. Capucha enorme y picuda con corona de hierro; adentro, negrura
con dos ojos de brasa y una boca que arde. Túnica morado casi negro con las orillas al rojo vivo, collar de calaveras, grimorio encadenado
a la espalda, manos de hueso negro con garras incandescentes y tres carbones encendidos que giran a su alrededor.
    python brujo.py        → sal/Brujo.glb, .json, _color.png
"""
from chico import *

# ── materiales: los del Señor de la Guerra (hierro, laca, oro viejo) con tela quemada y la luz de sus brasas ──
material("tunica", Material(["#06050B", "#0D0A17", "#161126", "#201936", "#2C2349", "#3A2F5E", "#4B3E74", "#5E5089"], 3, 0.0, 0.95, 0.35, 1.0))
material("negro", Material(["#010102", "#030305", "#05050A", "#08070F", "#0C0A15"], 1, 0.0, 1.0, 0.2, 0.3))
material("carbon", Material(["#050404", "#0B0909", "#141010", "#1E1818", "#2B2222", "#3B3030", "#4F4242", "#685858"], 2, 0.0, 0.8, 0.4, 1.6))
material("hierro", Material(["#0B0D12", "#14171F", "#1F242F", "#2D3442", "#3F4859", "#566175", "#74819A", "#8F9CB4", "#AAB5C8"], 3, 0.25, 0.5, 0.5, 1.2))
material("oroViejo", Material(["#2B1704", "#4D2C08", "#74490E", "#9A6A17", "#BB8A22", "#D3A534", "#E2BA4C", "#EDCB68", "#F4DA84"], 4, 0.2, 0.5, 0.5, 1.1))
material("laca", Material(["#1F0408", "#3A070C", "#5C0C12", "#821218", "#A51A1C", "#C22A22", "#D94A34", "#EA7352", "#F7A486"], 3, 0.1, 0.4, 0.5, 1.0))
material("hueso", Material(["#3A3326", "#5C533E", "#857B5E", "#ADA385", "#CFC7AA", "#E8E2CB", "#F6F2E2"], 4, 0.0, 0.8, 0.4, 1.0))
material("quemado", Material(["#120806", "#2A0C06", "#4E1207", "#841A08", "#C02A0A", "#EC4A0E", "#FF7F1A", "#FFC03A"], 3, 0.0, 0.9, 0.3, 0.4))
material("ascua", Material(luz="#FF6A12", derrame=2, fuerza=0.5))
material("llama", Material(luz="#FFB02E", derrame=1, fuerza=0.4))


# ── ayudas (todo en coordenadas del modelo, en cubitos) ──
def lienzo(x0, y0, z0, x1, y1, z1, semilla, dentro="negro"):
    L = Lienzo(x1 - x0, y1 - y0, z1 - z0, (x0, y0, z0), semilla)
    L.dentro = NUM[dentro]
    return L


def B(L, x0, y0, z0, x1, y1, z1, mat="tunica", tono=0):
    o = L.origen.astype(int)
    return L.caja(x0 - o[0], y0 - o[1], z0 - o[2], x1 - o[0], y1 - o[1], z1 - o[2], mat, tono)


def XYZ(L):
    i = np.indices(L.m.shape)
    return i[0] + int(L.origen[0]), i[1] + int(L.origen[1]), i[2] + int(L.origen[2])


def es(L, *mats):
    return np.isin(L.m, [NUM[m] for m in mats])


def pon(C, lado, M, mat, tono=0, alto=0):
    """Pinta M sobre una cara: alto 0 = en la piel, +n = levantado n cubitos, −n = hundido n (quita lo de encima)."""
    L = C.L
    if alto > 0:
        for k in range(1, alto + 1):
            i, _ = C.donde(lado, M, k)
            L.m[i], L.t[i] = NUM[mat], tono
        return
    for k in range(0, alto, -1):
        i, _ = C.donde(lado, M, k)
        L.m[i] = AIRE
    i, _ = C.donde(lado, M, alto)
    L.m[i], L.t[i] = (NUM[mat] if mat else AIRE), tono


def dibuja(C, lado, filas, clave, u0=0, v0=0):
    """Dibujo con letras sobre una cara. clave: letra → (material, tono, alto)."""
    P = filas.strip("\n").split("\n")
    w, h = C.tam(lado)
    for ch, (mat, tono, alto) in clave.items():
        M = hoja(w, h)
        for j, r in enumerate(P):
            for i, c in enumerate(r):
                if c == ch and 0 <= v0 + j < h and 0 <= u0 + i < w:
                    M[v0 + j, u0 + i] = True
        if M.any():
            pon(C, lado, M, mat, tono, alto)


def sello(L, filas, x0, y1, z0, z1, clave):
    """Estampa un dibujo de frente (x hacia SU izquierda al leer, y hacia abajo) como relieve entre z0 y z1."""
    for j, r in enumerate(filas.strip("\n").split("\n")):
        for i, c in enumerate(r):
            if c in clave:
                m, t = clave[c]
                B(L, x0 - i - 1, y1 - j - 1, z0, x0 - i, y1 - j, z1, m, t)


def pliegues(L, eje=0, semilla=0, zona=None):
    """Dobleces de la tela: columnas un tono más oscuras o más claras."""
    r = np.random.default_rng(semilla + 40)
    t = np.repeat(r.choice([-1, 0, 0, 0, 1], 80), r.integers(1, 4, 80))[:200]
    si = es(L, "tunica") if zona is None else es(L, "tunica") & zona
    c = XYZ(L)[eje] + 60
    L.t[si] += t[c][si]


def quemar(L, zona, luz="ascua", semilla=0, pico=3, ancho=2, vivo=.55):
    """La orilla de abajo de la tela, comida por el fuego: picos; el filo es brasa viva a trechos y arriba queda carbón."""
    X, Y, Z = XYZ(L)
    r = np.random.default_rng(semilla + 70)
    h = r.integers(0, pico + 1, (80, 80))
    arde = r.random((80, 80)) < vivo
    zona = zona & (L.m > 0)
    y0 = int(Y[zona].min())
    col = ((X + 40) // ancho % 80, (Z + 40) // ancho % 80)
    L.m[zona & (Y < y0 + h[col])] = AIRE
    s = zona & (L.m > 0)
    d = Y - np.where(s, Y, 9999).min(axis=1, keepdims=True)
    q = s & (d == 0)
    L.m[q], L.t[q] = NUM["quemado"], 0
    L.m[q & arde[col]] = NUM[luz or "quemado"]; L.t[q & arde[col]] = 0 if luz else 3
    for k, t in ((1, -1), (2, -3)):
        q = s & (d == k)
        L.m[q], L.t[q] = NUM["quemado"], t
    q = s & (d == 3) & es(L, "tunica")
    L.t[q] -= 2


C = Cuerpo("Brujo", raiz=(0, 20, 0), cintura=(0, 23, 0), cuello=(0, 39, -1), hombro=(10.5, 36, 0), codo=(14.5, 28, 0), muneca=(14.5, 20.5, 0),
           cadera=(5, 20, 0), rodilla=(5, 11.5, 0), tobillo=(5, 3.5, 0))

# ═════════════ CABEZA: capucha picuda con diadema de hierro y dos cuernos; adentro sólo negrura, dos brasas y una boca que arde ═════════════
H = lienzo(-16, 33, -15, 16, 72, 19, 11)
B(H, -4, 35, -4, 4, 39, 4, "tunica", -2)                         # cuello
for y0, y1, a, z0, z1, t in ((36, 40, 10, -8, 8, -1), (40, 49, 10, -10, 8, 0), (49, 52, 9, -10, 8, 0), (52, 55, 8, -9, 8, 0), (55, 58, 6, -7, 9, 0),
                             (58, 61, 4, -4, 10, 0), (61, 64, 3, 0, 12, 1), (64, 66, 2, 5, 14, 1), (62, 65, 1, 13, 16, 1), (59, 62, 1, 15, 17, 2)):
    B(H, -a, y0, z0, a, y1, z1, "tunica", t)                     # la capucha: arco de frente, pico que se dobla hacia atrás
pliegues(H, 0, 1)
X, Y, Z = XYZ(H)
H.t[es(H, "tunica") & (np.abs(X + .5) < 1) & (Z > 0) & (Y < 58)] = -2   # costura de la espalda
B(H, -8, 39, -7, 8, 52, 6, "negro")                              # el hueco
B(H, -7, 40, -11, 7, 49, -6, None); B(H, -5, 49, -11, 5, 51, -6, None)
fondo = B(H, -7, 40, -6, 7, 51, 6, "negro")
dibuja(fondo, "frente", """
..............
..............
.AA........AA.
.AAAA....AAAA.
...AA....AA...
..............
.B..........B.
.BB.B.BB.B.BB.
..BBBBBBBBBB..
....B.BB.B....
..............
""", {"A": ("llama", 0, 0), "B": ("ascua", 0, 0)})
# orilla de la capucha: un doblez que sobresale, más claro, con la visera encima
B(H, -9, 38, -11, -7, 50, -10, "tunica", 2); B(H, 7, 38, -11, 9, 50, -10, "tunica", 2)
B(H, -9, 38, -11, 9, 40, -10, "tunica", 2)
B(H, -9, 49, -11, -5, 52, -10, "tunica", 2); B(H, 5, 49, -11, 9, 52, -10, "tunica", 2)
B(H, -8, 51, -12, 8, 54, -10, "tunica", 1); B(H, -6, 54, -10, 6, 56, -9, "tunica", 1)
X, Y, Z = XYZ(H)
H.m[(Z == -11) & (Y < 40) & ((X + 20) % 4 < 2) & (Y == 38) & (H.m > 0)] = AIRE      # el babero termina en picos
# diadema de hierro con púa al centro y dos cuernos cortos (el izquierdo roto)
B(H, -9, 52, -13, 9, 54, -12, "hierro"); B(H, -10, 51, -12, -8, 54, -3, "hierro"); B(H, 8, 51, -12, 10, 54, -3, "hierro")
B(H, -1, 54, -13, 1, 58, -12, "hierro", 1); B(H, -1, 52, -14, 1, 54, -13, "quemado", 3)
B(H, -5, 54, -13, -4, 56, -12, "hierro", 1); B(H, 4, 54, -13, 5, 56, -12, "hierro", 1)
B(H, 10, 48, -10, 15, 53, -4, "hierro", -1); B(H, 12, 53, -9, 16, 57, -5, "hierro"); B(H, 13, 57, -8, 16, 60, -5, "hierro", 1); B(H, 14, 60, -7, 16, 62, -5, "hierro", 2)   # cuerno derecho
B(H, -15, 48, -10, -10, 53, -4, "hierro", -1); B(H, -16, 53, -9, -12, 56, -5, "hierro"); B(H, -16, 56, -8, -14, 57, -6, "hierro", 2)   # cuerno izquierdo, roto
X, Y, Z = XYZ(H)
H.m[es(H, "hierro") & (Y == 52) & (Z > -12) & ((Z + 20) % 3 == 0)] = NUM["oroViejo"]
# roturas quemadas de la capucha
ca = Caras(H, tuple(int(a - b) for a, b in zip((-10, 40, -10, 10, 49, 8), tuple(H.origen) * 2)))
dibuja(ca, "izq", """
.qq...
qQQq..
.qQQq.
..qq..
""", {"q": ("quemado", -1, 0), "Q": ("negro", 0, -1)}, 9, 2)
dibuja(ca, "atras", """
..q.....
.qQq....
.qQQq...
..qQq...
...q....
""", {"q": ("quemado", -1, 0), "Q": ("negro", 0, -1)}, 11, 2)
esp = Caras(H, tuple(int(a - b) for a, b in zip((-10, 40, -10, 10, 49, 8), tuple(H.origen) * 2)))
dibuja(esp, "atras", """
O......O
OO....OO
.OO..OO.
..OOOO..
O..OO..O
OO....OO
.OO..OO.
..OOOO..
...OO...
""", {"O": ("oroViejo", -1, 0)}, 2, 0)
B(H, 3, 52, 8, 8, 56, 9, "tunica", 2); B(H, 2, 55, 8, 4, 56, 9, "hueso", -2); B(H, 7, 52, 8, 9, 53, 9, "hueso", -2)   # remiendo cosido
C.parte("Head", H)

# ═════════════ PECHO: flaco y encorvado; esclavina de orilla encendida, collar de calaveras y el grimorio encadenado a la espalda ═════════════
T = lienzo(-16, 17, -13, 16, 46, 15, 21)
B(T, -6, 21, -3, 6, 27, 3, "tunica", -1)                         # talle (entra a la cadera)
pe = B(T, -8, 26, -5, 8, 37, 5, "tunica")
pliegues(T, 0, 2)
B(T, -11, 32, -7, 11, 40, 7, "tunica", 1)                        # esclavina
X, Y, Z = XYZ(T)
T.m[(Y >= 32) & (Y < 39) & (np.abs(X + .5) < 8) & (np.abs(Z) < 5) & (T.m > 0) & (Y < 26)] = AIRE
quemar(T, (Y >= 32) & (Y < 37) & ((np.abs(X + .5) > 8) | (Z < -5) | (Z >= 5)), None, 3, 3, vivo=.25)
B(T, -8, 26, -5, 8, 36, 5, "tunica")                             # el pecho bajo la esclavina
pliegues(T, 0, 2, zona=(Y < 36))
CAL = {"H": ("hueso", -1), "h": ("hueso", -3), "K": ("negro", 0), "E": ("quemado", 4)}
sello(T, """
.HHHH.
HHHHHH
HEHHEH
HHHHHH
.hKKh.
.h..h.
""", 3, 33, -7, -5, CAL)
for x0 in (10, -5):
    sello(T, """
.HHH.
HKHKH
HHHHH
.h.h.
""", x0, 34, -7, -5, CAL)
for x in (3, -4):                                                # cuentas del collar
    B(T, x, 31, -6, x + 1, 32, -5, "hueso", -1)
for y in (27, 29):                                               # cadenas del grimorio
    B(T, -9, y, -6, 9, y + 1, 6, "hierro", -1 if y == 27 else 0)
# grimorio: tapas de laca, hojas viejas, cantoneras de hierro y una runa que arde
B(T, -5, 23, 5, 5, 36, 10, "hueso", -1)
X, Y, Z = XYZ(T)
lib = (X >= -5) & (X < 5) & (Y >= 23) & (Y < 36) & (Z >= 5) & (Z < 10)
T.t[lib & (Z % 2 == 0)] = -3
B(T, -5, 23, 9, 5, 36, 10, "laca"); B(T, -6, 23, 5, -5, 36, 10, "laca", -1)
li = Caras(T, tuple(int(a - b) for a, b in zip((-5, 23, 9, 5, 36, 10), tuple(T.origen) * 2)))
dibuja(li, "atras", """
II......II
I........I
....OO....
...OEEO...
..OE..EO..
..OE..EO..
...OEEO...
....OO....
..........
.OOOOOOOO.
..........
I........I
II......II
""", {"I": ("hierro", 0, 1), "O": ("oroViejo", 0, 0), "E": ("quemado", 4, 0)})
for y in (26, 32):
    B(T, -7, y, 5, 6, y + 1, 11, "hierro")
B(T, -3, 35, -8, 3, 39, -7, "oroViejo"); B(T, -2, 34, -8, 2, 35, -7, "oroViejo", -1); B(T, -1, 36, -9, 1, 38, -8, "quemado", 4)   # broche de la esclavina
C.parte("UpperTorso", T)

# ═════════════ CADERA: cinturón de hierro con hebilla de brasa y faldilla quemada ═════════════
P = lienzo(-14, 6, -10, 14, 32, 10, 31)
B(P, -5, 24, -2, 5, 29, 2, "tunica", -2)                         # lomo: se asoma al encorvarse
B(P, -7, 17, -4, 7, 25, 4, "tunica")
B(P, -8, 13, -5, 8, 21, 5, "tunica", -1)                         # faldilla
X, Y, Z = XYZ(P)
quemar(P, (Y < 18) & ((np.abs(X + .5) > 7) | (np.abs(Z + .5) > 4)), None, 5, 4, vivo=.3)
P.m[(Y < 17) & (np.abs(X + .5) < 7) & (np.abs(Z + .5) < 4)] = AIRE
pliegues(P, 0, 3)
B(P, -9, 21, -6, 9, 24, 6, "hierro")
X, Y, Z = XYZ(P)
P.t[es(P, "hierro") & (Y == 22)] = -2
P.m[es(P, "hierro") & (Y == 22) & ((X + Z) % 4 == 0)] = NUM["oroViejo"]
B(P, -3, 20, -8, 3, 25, -6, "hierro", 1); B(P, -2, 21, -9, 2, 24, -8, "oroViejo"); B(P, -1, 22, -10, 1, 23, -9, "quemado", 3)
B(P, 5, 14, -7, 9, 21, -6, "laca", -1); B(P, 6, 12, -7, 8, 14, -6, "laca", -2)   # jirón rojo que cuelga del cinto
C.parte("LowerTorso", P)

# ═════════════ BRAZOS: manga de campana con la boca encendida; de adentro sale una mano de hueso negro ═════════════
A = lienzo(6, 22, -8, 22, 42, 8, 41)
ho = B(A, 10, 31, -4, 18, 39, 4, "tunica", 1); A.bisel(ho.c, 1)
B(A, 12, 25, -3, 17, 33, 3, "tunica")
pliegues(A, 0, 4)
X, Y, Z = XYZ(A)
A.m[es(A, "tunica") & (Y == 32) & (A.m > 0)] = NUM["oroViejo"]; A.t[es(A, "oroViejo")] = -1
C.par("UpperArm", A)

def manga(semilla, pico):
    R = lienzo(4, 12, -11, 26, 34, 11, 51 + semilla)
    B(R, 11, 26, -4, 18, 31, 4, "tunica")
    B(R, 10, 22, -5, 19, 26, 5, "tunica")
    B(R, 9, 18, -6, 20, 22, 6, "tunica", 1)
    B(R, 8, 14, -7, 21, 18, 7, "tunica", 1)
    pliegues(R, 2, 5 + semilla)
    X, Y, Z = XYZ(R)
    quemar(R, Y < 18, None, 6 + semilla, pico, 2, vivo=.4)
    B(R, 10, 14, -5, 19, 21, 5, None)                            # la boca de la manga es hueca…
    B(R, 10, 21, -5, 19, 22, 5, "negro")                         # …y negra por dentro
    X, Y, Z = XYZ(R)
    R.m[es(R, "tunica") & (Y == 24)] = NUM["oroViejo"]; R.t[es(R, "oroViejo")] = -1   # galón
    return R


C.parte("RightLowerArm", manga(0, 2)); C.parte("LeftLowerArm", manga(1, 4), espejo=True)

Hn = lienzo(4, 0, -9, 25, 26, 8, 61)
B(Hn, 13, 18, -2, 16, 25, 1, "carbon")                           # hueso del antebrazo: sube por la manga
B(Hn, 9, 13, -2, 20, 18, 1, "carbon")                            # palma ancha y plana
B(Hn, 10, 14, -3, 19, 17, -2, "carbon", 2)                       # huesos del dorso
X, Y, Z = XYZ(Hn)
Hn.m[(Z == -3) & (X % 3 == 0) & (Hn.m > 0)] = AIRE
for (x, largo, abre) in ((9, 7, -1), (12, 9, 0), (15, 10, 0), (18, 7, 1)):
    medio = 13 - largo // 2
    B(Hn, x, medio, -2, x + 2, 13, 0, "carbon")                  # falange
    B(Hn, x, medio - 1, -2, x + 2, medio, 0, "carbon", 3)        # nudillo
    B(Hn, x + abre, 13 - largo + 3, -3, x + abre + 2, medio - 1, -1, "carbon")
    B(Hn, x + abre, 13 - largo, -4, x + abre + 2, 13 - largo + 3, -2, "ascua")       # garra incandescente
    B(Hn, x + abre + (abre > 0), 11 - largo, -5, x + abre + 1 + (abre > 0), 13 - largo, -3, "ascua")
B(Hn, 7, 13, -5, 9, 17, -2, "carbon"); B(Hn, 7, 12, -6, 9, 13, -3, "carbon", 3)      # pulgar
B(Hn, 7, 9, -7, 9, 12, -5, "ascua"); B(Hn, 7, 7, -8, 8, 9, -6, "ascua")
C.par("Hand", Hn)

# ═════════════ PIERNAS: flacas y oscuras, con grebas de hierro y bota de punta ═════════════
U = lienzo(0, 6, -6, 10, 26, 6, 71)
B(U, 3, 10, -2, 7, 22, 2, "carbon")
B(U, 2, 15, -3, 8, 23, 3, "tunica", -2)
C.par("UpperLeg", U)

K = lienzo(0, 0, -7, 10, 18, 6, 81)
B(K, 3, 2, -2, 7, 13, 2, "carbon")
gr = B(K, 2, 6, -3, 8, 10, 3, "hierro")
B(K, 2, 10, -3, 8, 15, 3, "hierro", 1)                           # rodillera: el muslo entra aquí
B(K, 3, 13, -5, 7, 16, -3, "hierro", 2); B(K, 4, 16, -5, 6, 18, -4, "hierro", 2)   # púa de la rodilla
X, Y, Z = XYZ(K)
K.m[es(K, "hierro") & (Y == 10)] = NUM["oroViejo"]
K.m[es(K, "hierro") & (Y == 7) & (Z == -3) & (X > 3) & (X < 6)] = NUM["quemado"]; K.t[es(K, "quemado")] = 3
C.par("LowerLeg", K)

F = lienzo(0, 0, -15, 10, 8, 6, 91)
B(F, 2, 0, -6, 8, 3, 4, "hierro", -2)
B(F, 2, 2, -3, 8, 5, 3, "hierro", -2)                            # caña: la espinilla entra aquí
B(F, 3, 0, -10, 7, 2, -6, "hierro", -2); B(F, 4, 0, -12, 6, 2, -10, "hierro", -1)
B(F, 4, 2, -13, 6, 4, -11, "hierro", 0)                          # la punta se enrosca
X, Y, Z = XYZ(F)
F.m[es(F, "hierro") & (Y == 0) & (F.m > 0)] = NUM["carbon"]
F.m[es(F, "hierro") & (Y == 4) & (Z >= -3)] = NUM["oroViejo"]
C.par("Foot", F)

# ═════════════ FALDÓN: dos paños al frente (uno por pierna: se abren al andar) y uno atrás ═════════════
PD = lienzo(-1, 0, -10, 13, 24, -3, 101)
B(PD, 0, 3, -7, 9, 21, -5, "tunica")
B(PD, 0, 3, -7, 10, 10, -5, "tunica")
pliegues(PD, 0, 6)
B(PD, 0, 3, -7, 2, 21, -5, "laca", -1)                           # entre los dos paños: estola roja con galón
X, Y, Z = XYZ(PD)
PD.m[(X == 2) & (PD.m > 0)] = NUM["oroViejo"]
PD.m[es(PD, "laca") & ((Y + X) % 5 == 0) & (Z == -7)] = NUM["oroViejo"]
quemar(PD, Y < 9, None, 7, 3, vivo=.7)
dibuja(Caras(PD, (1, 3, 3, 11, 21, 5)), "frente", """
.q...
qQq..
qQQq.
.qq..
""", {"q": ("quemado", 0, 0), "Q": (None, 0, -1)}, 1, 6)
C.extra("PanoD", "RightUpperLeg", (5, 21, -6), PD, cuelga=dict(punta=(0, -18, 0), tope=50, dura=55, atras=False))
C.extra("PanoI", "LeftUpperLeg", (-5, 21, -6), PD, espejo=True, cuelga=dict(punta=(0, -18, 0), tope=50, dura=55, atras=False))

PA = lienzo(-12, 0, 3, 12, 24, 10, 103)
pa = B(PA, -9, 2, 5, 9, 21, 7, "tunica")
B(PA, -10, 2, 5, 10, 11, 7, "tunica")
pliegues(PA, 0, 8)
M = pa.hoja("atras"); rombo(M, 9, 7, 5, 2); rombo(M, 9, 7, 1, 2)
pon(pa, "atras", M, "oroViejo", -1, 0)
X, Y, Z = XYZ(PA)
quemar(PA, Y < 8, None, 9, 4, vivo=.7)
C.extra("PanoAtras", "LowerTorso", (0, 21, 6), PA, cuelga=dict(punta=(0, -19, 1), tope=60, dura=50, atras=True))


# ═════════════ CARBONES que giran a su alrededor: piedra negra reventada, al rojo por dentro ═════════════
def carbon(cx, cy, semilla, mat, cola=1):
    L = lienzo(cx - 4, cy - 4, -9, cx + 4, cy + 4, 9, semilla)
    r = np.random.default_rng(semilla)
    for i in range(3):
        for j in range(3):
            for k in range(3):
                if (i != 1) + (j != 1) + (k != 1) == 3 and r.random() < .6:
                    continue                                     # sin algunas esquinas: queda un pedrusco
                vivo = (i == 1) + (j == 1) + (k == 1) >= 2 or r.random() < .1
                B(L, cx - 3 + 2 * i, cy - 3 + 2 * j, -3 + 2 * k, cx - 1 + 2 * i, cy - 1 + 2 * j, -1 + 2 * k, mat if vivo else "carbon", int(r.integers(-1, 2)))
    z = 4 if cola > 0 else -6
    B(L, cx - 1, cy, z, cx + 1, cy + 2, z + 2, mat)              # chispas que deja atrás
    B(L, cx, cy + 2, z + 3 * cola + (cola < 0), cx + 1, cy + 3, z + 3 * cola + 1 + (cola < 0), mat)
    return L


C.extra("Brasa1", "LowerTorso", (0, 31, 0), carbon(21, 31, 111, "ascua"), flota=dict(eje=(0, 1, 0), gira=1.9, sube=1.5, fase=0))
C.extra("Brasa2", "LowerTorso", (0, 17, 0), carbon(23, 17, 112, "llama"), flota=dict(eje=(0, 1, 0), gira=1.4, sube=2, fase=2.2))
C.extra("Brasa3", "Head", (0, 58, 2), carbon(17, 58, 113, "ascua", -1), flota=dict(eje=(0, 1, 0), gira=-2.3, sube=1, fase=4.1))

if __name__ == "__main__":
    C.exportar("sal")
