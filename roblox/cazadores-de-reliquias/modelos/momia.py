"""MOMIA GUARDIANA (Tipo `Momia`, 6.6 studs): bruto encorvado de vendas amarillentas con media máscara funeraria de oro y lapislázuli,
collar ancho, escarabajo en el pecho, brazaletes y manos enormes de garras negras. Por los huecos se ve carne seca y luz verde maldita.
    python momia.py        → sal/Momia.glb, .json, _color.png
"""
from chico import *

# ── materiales: los mismos del Faraón, más vendas de tres tonos y carne seca ──
material("lapis", Material(["#060B2C", "#0A1548", "#0F2268", "#153188", "#1B3FA0", "#2853BE", "#3F6FD8", "#6C97EC", "#A6C4F8"], 4, 0.12, 0.5, 0.7, 1.0))
material("garra", Material(["#05060A", "#0B0D14", "#141722", "#1F2431", "#2D3342", "#404858", "#5A6375", "#7C8698"], 2, 0.0, 0.6, 0.5, 1.5))
material("venda", Material(["#2A2219", "#473C2D", "#675A45", "#877A60", "#A6997D", "#C2B79B", "#D9D0B8", "#ECE6D2"], 4, 0.0, 0.95, 0.3, 0.9))
material("vendaVieja", Material(["#2C2313", "#4A3C21", "#6B5932", "#8B7645", "#A8925B", "#C0AB74", "#D5C391", "#E6D8AE"], 4, 0.0, 0.95, 0.3, 0.9))
material("vendaSucia", Material(["#1C1711", "#31291D", "#493E2D", "#62553F", "#7C6E53", "#958768", "#AD9F80", "#C3B698"], 3, 0.0, 0.95, 0.3, 0.8))
material("seco", Material(["#050505", "#0A0908", "#12100D", "#1B1813", "#26211A", "#332C22", "#42392C"], 2, 0.0, 0.9, 0.7, 1.1))
material("diente", Material(["#3A3320", "#5C5235", "#857A52", "#ADA273", "#CFC596", "#E8E0B8", "#F6F1D6"], 4, 0.0, 0.7, 0.5, 1.0))
material("turquesaOpaca", Material(["#0B3334", "#124E50", "#1B6C6C", "#288A86", "#3FA79E", "#66C2B6", "#98DACD"], 3, 0.05, 0.6, 0.6, 1.0))
material("cornalina", Material(["#360A07", "#5E120B", "#8A1D10", "#B32C15", "#D2441F", "#E96A35", "#F7975C"], 3, 0.05, 0.55, 0.6, 1.0))
material("verde", Material(luz="#4DFF5A", derrame=3, fuerza=0.4))
material("lima", Material(luz="#B6FF3C", derrame=1, fuerza=0.35))
VENDAS = ("venda", "vendaVieja", "vendaSucia")


# ── ayudas (todo en coordenadas del modelo, en cubitos) ──
def lienzo(x0, y0, z0, x1, y1, z1, semilla, dentro="seco"):
    L = Lienzo(x1 - x0, y1 - y0, z1 - z0, (x0, y0, z0), semilla)
    L.dentro = NUM[dentro]
    return L


def B(L, x0, y0, z0, x1, y1, z1, mat="venda", tono=0):
    o = L.origen.astype(int)
    return L.caja(x0 - o[0], y0 - o[1], z0 - o[2], x1 - o[0], y1 - o[1], z1 - o[2], mat, tono)


def XYZ(L):
    i = np.indices(L.m.shape)
    return i[0] + int(L.origen[0]), i[1] + int(L.origen[1]), i[2] + int(L.origen[2])


def es(L, *mats):
    return np.isin(L.m, [NUM[m] for m in mats])


def vendar(L, sx=0.0, sz=0.0, semilla=0, zona=None, mats=VENDAS, pesos=(6, 3, 1), anchos=(3, 5)):
    """Convierte lo que sea venda en franjas de tonos distintos; la orilla de abajo de cada una queda en sombra (una encima de otra)."""
    X, Y, Z = XYZ(L)
    si = es(L, *VENDAS)
    if zona is not None:
        si &= zona
    r = np.random.default_rng(semilla + 900)
    w = r.integers(anchos[0], anchos[1] + 1, 400)
    banda = np.repeat(np.arange(400), w)
    inicio = np.concatenate([[0], np.cumsum(w)])[:-1]
    f = np.floor(Y + sx * X + sz * Z + 300).astype(int)
    b = banda[f]
    q = f - inicio[b]
    tm = np.array([NUM[m] for m in mats])[r.choice(len(mats), 400, p=np.array(pesos) / sum(pesos))]
    tt = r.choice([0, 0, 0, 1, -1], 400)
    L.m[si] = tm[b][si]
    L.t[si] = (tt[b] + np.where(q == 0, -2, 0))[si]


def faja(C, lado, f, mat="vendaVieja", tono=1, alto=1):
    """Una venda ancha encima de las demás: f(u, v) dice por dónde pasa."""
    w, h = C.tam(lado)
    v, u = np.mgrid[0:h, 0:w]
    pon(C, lado, f(u, v), mat, tono, alto)


def rayas(L, zona, eje, ancho=2, mats=("oro", "lapis"), fase=0):
    """Franjas parejas de dos materiales (el nemes, el delantal)."""
    c = XYZ(L)[eje]
    for k, m in enumerate(mats):
        L.m[zona & (L.m > 0) & (((c + fase) // ancho) % len(mats) == k)] = NUM[m]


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


def tira(L, x0, x1, z0, z1, y1, largo, semilla, mats=VENDAS, pesos=(6, 3, 1)):
    """Venda suelta que cuelga desde y1: franjas, orilla comida y punta deshilachada."""
    r = np.random.default_rng(semilla)
    B(L, x0, y1 - largo, z0, x1, y1, z1, "venda")
    X, Y, Z = XYZ(L)
    c, a, b = (X, x0, x1) if (x1 - x0) >= (z1 - z0) else (Z, z0, z1)
    for k in range(a, b):                                        # la punta en picos
        L.m[(c == k) & (Y < y1 - largo + int(r.integers(0, 5)))] = AIRE
    for _ in range(2):                                           # mordidas en la orilla
        y = int(r.integers(y1 - largo + 4, y1 - 3))
        L.m[(c == (a if r.random() < .5 else b - 1)) & (Y >= y) & (Y < y + 2)] = AIRE
    vendar(L, semilla=semilla, mats=mats, pesos=pesos, anchos=(2, 4))


C = Cuerpo("Momia", raiz=(0, 18, 0), cintura=(0, 21, 0), cuello=(0, 37, -2), hombro=(12, 33, 0), codo=(15.5, 25, 0), muneca=(15.5, 17.5, 0),
           cadera=(5.5, 18, 0), rodilla=(5.5, 10, 0), tobillo=(5.5, 3.5, 0))
HUECO = {"K": ("seco", -1, -1), "k": ("seco", -2, -2), "H": ("diente", -2, 0), "h": ("diente", -2, -1), "E": ("verde", 0, -1), "e": ("verde", 0, -2), "C": ("seco", 0, 0)}

# ═════════════ CABEZA: media máscara de oro rota en diagonal; por lo roto, ojo verde y dientes ═════════════
H = lienzo(-14, 32, -15, 13, 58, 10, 11)
B(H, -5, 33, -6, 5, 37, 3, "vendaSucia", -1)                               # cuello: entra al pecho
cr = B(H, -8, 36, -9, 8, 52, 5, "venda")
H.bisel(cr.c, 2, "z"); H.bisel(cr.c, 1, "xy")
vendar(H, sx=.3, sz=-.15, semilla=3, pesos=(5, 4, 2))
CARA = """
GGGGGGGGGGGGGvvv
LLLLLLLLLLLLvvvv
GGGGGGGGGGGGvvCv
LLLLLLLGNNGvCCCC
LKKKKKLGNNGCKKKK
LKKEKKLGNNvCKEeK
GLLLLLGGNNvCKEEK
GGLGGGGNNNCCKKKK
GGLGgGGNNvCCCCCC
GGGGGGGGGvvvCCCv
GGGGGGGGCMMMMMMM
GGDDDDGTMTMTMTMT
GGGGGGGMMMMMMMMM
GGGLLGjtjtjtjtjj
GGGLLjjjjjjjjjjj
GGGGjjjjjjjjjjjj
"""
dibuja(cr, "frente", CARA, {
    "G": ("oro", 0, 2), "g": ("oro", -2, 2), "D": ("oro", -3, 2), "L": ("lapis", 0, 2), "N": ("oro", 1, 3),
    "K": ("seco", -2, -1), "M": ("seco", -3, -1), "C": ("seco", 0, 0), "E": ("verde", 0, -1), "e": ("lima", 0, -1),
    "T": ("diente", 1, 0), "t": ("diente", 1, 1), "j": ("vendaSucia", 0, 1),
})
# el ojo de la máscara: hueco negro con una rendija verde al fondo
for ch, m in (("K", "seco"), ("E", "verde")):
    M = cr.hoja("frente")
    for j, r in enumerate(CARA.strip().split("\n")):
        for i, c in enumerate(r):
            M[j, i] = c == ch and i < 7
    for k in (2, 1):
        i, _ = cr.donde("frente", M, k); H.m[i] = AIRE
    i, _ = cr.donde("frente", M, 0); H.m[i], H.t[i] = NUM[m], -2
# la máscara le queda grande: sobresale por SU derecha y baja de la barbilla
X, Y, Z = XYZ(H)
B(H, 8, 37, -11, 9, 50, -8, "oro"); B(H, 3, 34, -11, 8, 36, -9, "oro"); B(H, 4, 33, -11, 7, 34, -9, "lapis")
# nemes: toca de franjas sobre la mitad de la máscara, con el ala abierta y la caída sobre el hombro
n0 = H.m.copy()
B(H, -1, 50, -11, 10, 54, 6, "oro")                              # copa
B(H, 1, 54, -9, 8, 55, 4, "oro")
B(H, 8, 44, -9, 11, 52, 6, "oro")                                # costado
B(H, 10, 38, -8, 13, 49, 4, "oro"); B(H, 12, 40, -7, 14, 46, 3, "oro")   # ala que se abre
B(H, 8, 33, -12, 12, 42, -6, "oro")                              # caída sobre el hombro
H.m[n0 > 0] = n0[n0 > 0]                                         # sin tapar lo ya esculpido
X, Y, Z = XYZ(H)
nem = (H.m == NUM["oro"]) & (n0 == 0)
H.m[nem & (Y >= 53) & (X >= 9)] = AIRE; H.m[nem & (Y >= 53) & (Z >= 5)] = AIRE; H.m[nem & (X >= 12) & ((Y >= 48) | (Y < 39))] = AIRE   # cantos matados
nem &= H.m > 0
rayas(H, nem & (Y >= 50) & (Z > -10), 0, 2)                      # arriba: franjas a lo ancho
rayas(H, nem & (Y < 50), 1, 2)                                   # costado y caída: franjas horizontales
H.m[nem & (Y >= 50) & (Y < 52) & (Z <= -10)] = NUM["oro"]        # diadema
H.m[nem & (Y >= 52) & (Z <= -10)] = NUM["lapis"]
r = np.random.default_rng(5)
for z in range(-11, 6):                                          # orilla rota de la copa
    H.m[(X < -1 + int(r.integers(0, 4))) & (Z == z) & (Y >= 52) & nem] = AIRE
H.m[(Y < 35 + ((X + Z) % 3)) & nem] = AIRE                       # la caída termina en picos
# cobra de la frente, rota
B(H, 3, 52, -13, 6, 56, -10, "oro"); B(H, 4, 53, -14, 5, 55, -13, "lapis"); B(H, 3, 56, -12, 4, 58, -10, "oro")
# mechón de vendas sueltas en la mitad rota, venda que cae por la sien y nudo en la nuca
B(H, -7, 52, -3, -3, 54, 2, "vendaVieja", 1); B(H, -6, 54, -2, -4, 56, 0, "venda", 1)
B(H, -10, 41, -8, -8, 50, -4, "vendaVieja"); B(H, -10, 43, -4, -8, 47, -3, "vendaVieja"); B(H, -11, 36, -7, -9, 42, -5, "venda")
B(H, -4, 42, 5, 3, 47, 7, "vendaVieja", 1); B(H, -2, 43, 7, 1, 46, 8, "venda")
dibuja(cr, "izq", """
..CCC.
.CKKKC
.CKKC.
..CC..
""", HUECO, 5, 4)
C.parte("Head", H)

# ═════════════ PECHO: bruto en V con joroba; collar ancho, escarabajo y un boquete con costillas ═════════════
T = lienzo(-17, 16, -12, 17, 44, 15, 21)
B(T, -7, 19, -4, 7, 27, 4, "vendaSucia")                         # barriga (entra a la cadera)
pe = B(T, -13, 25, -7, 13, 37, 7, "venda")
X, Y, Z = XYZ(T)
T.m[(np.abs(X + .5) > 10.5) & (Y < 29)] = AIRE; T.m[(np.abs(X + .5) > 8.5) & (Y < 27)] = AIRE   # talle en V
B(T, -10, 37, -5, 10, 39, 7, "venda")                            # trapecios
B(T, -10, 29, 7, 10, 40, 10, "venda")                            # joroba
jo = B(T, -7, 32, 10, 7, 41, 12, "venda")
vendar(T, sx=.2, sz=.1, semilla=7)
faja(pe, "frente", lambda u, v: np.abs((v - 6) + .5 * (u - 13)) < 2)
faja(pe, "atras", lambda u, v: np.abs((v - 7) - .45 * (u - 13)) < 2, "venda", 1)
# collar: aros de oro, lapislázuli y cuentas; del lado izquierdo le faltan placas
w, h = pe.tam("frente")
v, u = np.mgrid[0:h, 0:w]
rr = np.hypot((u - 12.5) / 1.3, v + 1.2)
ang = np.floor((np.arctan2(u - 12.5, v + 1.2) + 4) * 3.2).astype(int)
roto = (u > 18 + (v // 2) % 2 * 2 - v * .3)
for a, b, m, k in ((0, 3.2, "oro", 1), (3.2, 5.2, "lapis", 1), (5.2, 6.2, "oro", 2), (6.2, 8.2, "turquesaOpaca", 1), (8.2, 9.2, "oro", 2)):
    pon(pe, "frente", (rr >= a) & (rr < b) & ~roto, m, 0, k)
pon(pe, "frente", (rr >= 6.2) & (rr < 8.2) & (ang % 2 == 0) & ~roto, "cornalina", 0, 1)
pon(pe, "frente", (rr >= 9.2) & (rr < 10.6) & (ang % 2 == 0) & ~roto, "lapis", 0, 1)   # gotas
X, Y, Z = XYZ(T)
top = (Y >= 37) & (Y < 39) & (T.m > 0)                           # el collar por arriba de los hombros
T.m[top & (X > 3)] = NUM["oro"]; T.m[top & (X > 5) & (X <= 8)] = NUM["lapis"]
T.m[(Y == 36) & (X >= 10) & (Z >= -7) & (Z < 7) & (T.m > 0)] = NUM["oro"]
# escarabajo: cuerpo de oro, alas de lapislázuli y el corazón verde
dibuja(pe, "frente", """
LL.L.GGGG.L.LL
LLLLLGOOGLLLLL
.LLLLOEEOLLLL.
..LLLGOOGLLL..
....G.GG.G....
""", {"L": ("lapis", 0, 2), "G": ("oro", 0, 2), "O": ("oro", 1, 3), "E": ("verde", 0, 2)}, 6, 7)
# boquete en las costillas de SU izquierda
dibuja(pe, "frente", """
..kkkkk.
.kkekkkk
hhhhhhhk
keekkekk
khhhhhhh
kkeekkk.
.kkkkk..
""", HUECO, 17, 4)
# espalda: contrapeso del collar y la joroba rajada con el espinazo a la vista
dibuja(jo, "atras", """
......GLLG....
......GLLG....
......GGGG.kk.
......GLLGkhhk
.......GG.keek
...........hhk
..........keek
..........khhk
...........kk.
""", {**HUECO, "G": ("oro", 0, 1), "L": ("lapis", 0, 1)}, 0, 0)
B(T, 4, 26, 7, 9, 29, 8, "venda", 1); B(T, -13, 30, -8, -11, 33, -7, "venda", 1); B(T, 9, 26, -8, 12, 28, -7, "vendaVieja", 1)   # vendas que se despegan
C.parte("UpperTorso", T)

# ═════════════ CADERA: cinturón de oro, delantal real hecho jirones ═════════════
P = lienzo(-14, 6, -12, 14, 30, 10, 31)
B(P, -6, 22, -3, 6, 29, 4, "vendaSucia")                         # lomo: se asoma por la espalda al encorvarse
B(P, -9, 15, -5, 9, 23, 5, "venda")
vendar(P, sx=-.2, sz=.1, semilla=12, pesos=(3, 3, 4))
B(P, -10, 20, -6, 10, 23, 6, "oro")
X, Y, Z = XYZ(P)
P.m[(P.m == NUM["oro"]) & (Y == 21) & ((X + Z) % 4 < 2)] = NUM["lapis"]
B(P, -3, 19, -8, 3, 24, -6, "oro"); B(P, -2, 20, -9, 2, 23, -8, "turquesaOpaca"); B(P, -1, 21, -10, 1, 22, -9, "oro")   # hebilla
B(P, -4, 8, -7, 4, 20, -6, "lapis")                              # delantal
X, Y, Z = XYZ(P)
zona = (Z == -7) & (Y < 20) & (Y >= 8) & (np.abs(X + .5) < 4.5)
rayas(P, zona, 1, 2, ("lapis", "oro"))
P.m[zona & (np.abs(X + .5) > 3)] = NUM["oro"]
P.m[zona & (Y < 8 + np.abs(X + .5))] = AIRE                      # termina en punta
P.m[zona & (X < -1) & (Y < 13)] = AIRE                           # y le falta un pedazo
B(P, 3, 11, 5, 8, 16, 6, "vendaSucia"); B(P, 4, 9, 5, 6, 11, 6, "vendaSucia")      # jirón atrás
C.parte("LowerTorso", P)


# ═════════════ BRAZOS: hombro de bola, brazo flaco, antebrazo gordo con brazalete ═════════════
def hombro(der):
    A = lienzo(8, 19, -8, 24, 42, 9, 41 + der)
    ho = B(A, 11, 28, -5, 21, 38, 6, "venda"); A.bisel(ho.c, 2)
    B(A, 13, 21, -3, 18, 30, 3, "vendaSucia")
    vendar(A, sx=-.25, sz=.15, semilla=14, pesos=(2, 4, 4))
    B(A, 18, 22, 1, 19, 28, 3, "venda", 1); B(A, 18, 21, 2, 19, 22, 3, "venda")   # cabo suelto tras el codo
    X, Y, Z = XYZ(A)
    if der:  # sobre el hombro derecho le queda un pedazo del collar
        B(A, 11, 36, -4, 20, 39, 5, "oro"); B(A, 19, 33, -4, 22, 37, 5, "oro")
        X, Y, Z = XYZ(A)
        pl = es(A, "oro")
        A.m[pl & (X >= 14) & (X < 17)] = NUM["lapis"]
        A.m[pl & (X >= 14) & (X < 17) & (Y >= 38) & ((Z + 20) % 4 == 0)] = NUM["oro"]
        A.m[pl & (X >= 19) & (Y < 35) & ((Z + 20) % 3 == 1)] = AIRE   # gotas
        A.m[pl & (Y >= 38) & (X >= 19)] = AIRE
    else:  # el izquierdo está rajado
        dibuja(ho, "der", """
.kk.......
.kekk.....
..kkekk...
...kkekk..
.....kkek.
......kkk.
""", HUECO, 0, 1)
    return A


C.parte("RightUpperArm", hombro(1)); C.parte("LeftUpperArm", hombro(0), espejo=True)


def antebrazo(roto):
    R = lienzo(8, 12, -9, 24, 30, 9, 51 + roto)
    B(R, 12, 16, -4, 19, 27, 4, "venda")
    B(R, 11, 22, -5, 20, 25, 5, "vendaVieja")                    # bulto de vendas bajo el codo
    B(R, 12, 25, -5, 20, 27, 4, "venda", 1)
    vendar(R, sx=.2, sz=-.15, semilla=16 + roto, pesos=(4, 5, 1))
    B(R, 11, 16, -5, 20, 21, 5, "oro")                           # brazalete
    X, Y, Z = XYZ(R)
    R.m[es(R, "oro") & (Y >= 17) & (Y < 20)] = NUM["lapis"]
    R.m[es(R, "lapis") & (Y == 18) & ((X + Z) % 3 == 0)] = NUM["oro"]
    B(R, 10, 17, -2, 11, 20, 2, "oro"); B(R, 20, 17, -2, 21, 20, 2, "oro")
    if roto:  # el izquierdo perdió medio brazalete
        R.m[es(R, "oro", "lapis") & (Z < 1) & (Y > 16 + ((X + Z) % 3))] = AIRE
        B(R, 12, 16, -4, 19, 22, 1, "vendaSucia")
    return R


C.parte("RightLowerArm", antebrazo(0)); C.parte("LeftLowerArm", antebrazo(1), espejo=True)

# manos enormes: palma y dedos vendados, garras negras largas que se curvan al frente
Hn = lienzo(6, 0, -14, 25, 22, 8, 61)
B(Hn, 13, 15, -3, 18, 19, 3, "vendaSucia", -1)                   # muñeca: entra al brazalete
pa = B(Hn, 10, 10, -4, 21, 16, 4, "venda"); Hn.bisel(pa.c, 1, "z")
for fx in (10, 14, 18):
    B(Hn, fx, 7, -4, fx + 3, 11, 2, "vendaVieja")
vendar(Hn, sx=.2, sz=.2, semilla=18, anchos=(2, 3), pesos=(5, 4, 1))
X, Y, Z = XYZ(Hn)
Hn.m[(Hn.m > 0) & (Y == 10) & (Z < 3)] = NUM["seco"]              # nudillos pelados
for fx in (10, 14, 18):
    B(Hn, fx, 5, -5, fx + 3, 7, -1, "garra")                      # garra: raíz gorda…
    B(Hn, fx + 1, 3, -6, fx + 3, 5, -3, "garra", 1)               # …que se afila…
    B(Hn, fx + 1, 0, -7, fx + 2, 3, -5, "garra", 2)               # …y se curva al frente
B(Hn, 10, 10, -8, 13, 14, -4, "vendaVieja", -1)                  # pulgar
B(Hn, 10, 9, -11, 13, 12, -8, "garra"); B(Hn, 11, 8, -13, 12, 10, -10, "garra", 2)
dibuja(pa, "frente", """
...........
..CCC......
.CCkCC.....
..CCC......
""", HUECO, 0, 0)
C.par("Hand", Hn)

# ═════════════ PIERNAS: muslo corto, espinilla gorda y pie ancho de tres uñas ═════════════
U = lienzo(-1, 5, -7, 12, 23, 8, 71)
B(U, 2, 8, -3, 8, 20, 3, "vendaSucia")
vendar(U, sx=.2, sz=.1, semilla=20, pesos=(1, 3, 6))
B(U, 8, 11, -2, 9, 17, 1, "venda", 1); B(U, 8, 10, -1, 9, 11, 0, "venda")   # cabo suelto en el muslo
C.par("UpperLeg", U)


def espinilla(rota):
    K = lienzo(-1, 0, -9, 13, 16, 9, 81 + rota)
    B(K, 2, 1, -3, 9, 5, 4, "vendaSucia", -1)                              # tobillo: entra al pie
    es_ = B(K, 1, 5, -4, 10, 12, 5, "venda")
    B(K, 2, 8, -5, 9, 13, -4, "vendaVieja")                      # rodilla
    B(K, 0, 5, -5, 11, 7, 6, "venda", 1)                         # vuelta gorda en el tobillo
    vendar(K, sx=-.2, sz=.15, semilla=22 + rota)
    if rota:  # la izquierda está rajada: se ve la tibia y la luz
        dibuja(es_, "frente", """
.kk...
khhk..
khek..
kehk..
khhk..
.kk...
""", HUECO, 2, 1)
    return K


C.parte("RightLowerLeg", espinilla(0)); C.parte("LeftLowerLeg", espinilla(1), espejo=True)

F = lienzo(-1, 0, -13, 13, 8, 8, 91)
B(F, 1, 0, -8, 10, 4, 5, "venda")
B(F, 2, 0, -10, 9, 3, -8, "vendaVieja")
vendar(F, sz=.4, semilla=24)
for fx in (1, 4, 7):
    B(F, fx, 0, -12, fx + 3, 2, -9, "garra"); B(F, fx + 1, 0, -13, fx + 2, 1, -12, "garra", 2)
C.par("Foot", F)

# ═════════════ LO QUE CUELGA ═════════════
V1 = lienzo(-9, 14, 11, 1, 42, 15, 101)                          # de la nuca, por encima de la joroba
tira(V1, -7, -2, 12, 14, 41, 24, 1)
C.extra("VendaNuca", "UpperTorso", (-4.5, 41, 12), V1, cuelga=dict(punta=(0, -24, 1), tope=70, dura=45, atras=True))
V2 = lienzo(12, 2, 4, 20, 26, 8, 102)                            # antebrazo derecho
tira(V2, 13, 18, 5, 7, 24, 14, 2)
C.extra("VendaBrazoD", "RightLowerArm", (15.5, 24, 5), V2, cuelga=dict(punta=(0, -14, 1), tope=75, dura=40, atras=False))
V3 = lienzo(-22, 2, 4, -10, 26, 8, 103)                          # antebrazo izquierdo: más larga
tira(V3, -18, -14, 5, 7, 23, 18, 3, pesos=(3, 6, 1))
C.extra("VendaBrazoI", "LeftLowerArm", (-15.5, 23, 5), V3, cuelga=dict(punta=(0, -18, 1), tope=75, dura=35, atras=False))
V4 = lienzo(-16, 2, -6, -8, 26, 6, 104)                          # cadera izquierda
tira(V4, -12, -10, -3, 2, 22, 15, 4)
C.extra("VendaCadera", "LowerTorso", (-10, 22, 0), V4, cuelga=dict(punta=(-1, -15, 0), tope=65, dura=45, atras=False))

if __name__ == "__main__":
    C.exportar("sal")
