"""CRÍA DEL DRAGÓN DE JADE — «Dragoncito de Jade» (Tipo `CriaDragon`, vuela, sopla).
Cabezota de jade con hociquito claro, ojos violeta enormes, cuernitos de hueso con su aro de oro, melena menta en picos (flequillo, cresta y
abanicos en los cachetes), bigotes de oro que cuelgan, pancita lila, alitas de tela violeta con huesos verdes y puntitas de oro, patitas que
cuelgan y cola que sube, con su penacho de cristal de jade. Lo gracioso: un solo colmillito de leche que le asoma de lado.
Uso: cria_dragon.py   → sal/CriaDragon.glb/.json/_color.png"""
from cria import *

# ───────────── materiales: los del papá (dragon.py), con menos ruido porque aquí cada cubito se ve ─────────────
material("jade", Material(["#03100C", "#061C15", "#0B2E22", "#114332", "#185B43", "#217556", "#2F9069", "#49AB80", "#6FC49B", "#9ADDB8"], 4, 0.0, 0.85, 0.3, 1.0))
material("menta", Material(["#0A4030", "#0E5540", "#167A58", "#229E73", "#37BF8E", "#5CD9A8", "#8FECC5", "#C2F8E0"], 2, 0.0, 0.8, 0.25, 1.2))
material("lila", Material(["#33245A", "#55448A", "#8270B2", "#AC9BD4", "#CFC2EC", "#E8E0F8", "#F8F4FF"], 3, 0.05, 0.4, 0.2, 0.9))
material("hueso", Material(["#4A3828", "#68533B", "#876F50", "#A48B66", "#BDA57E", "#D1BD97", "#E2D2B0", "#F0E5C9", "#FBF4E0"], 6, 0, 0.8, 0.25, 0.9))
material("tela", Material(["#231037", "#31184A", "#42225E", "#552F74", "#6B418A", "#8457A0", "#A070BC", "#BC8FD6"], 4, 0, 0.9, 0.25, 0.7))
material("oroC", Material(["#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C", "#FFF6C2"], 4, 0.2, 0.45, 0.2, 1.0))
material("boca", Material(["#2A0F50", "#47188A", "#6E2CC4", "#9A49F0", "#C98BFF"], 3, 0, 0.6, 0.0, 0.3))
material("negro", Material(["#06030C", "#0B0616", "#150A2A", "#22123E"], 1, 0, 0.9, 0.0, 0.2))
material("brillo", Material(["#E9DCFF", "#FFFFFF"], 1, 0, 0.3, 0.0, 0.0))
material("ojoV", Material(luz="#B45CFF", derrame=1, fuerza=0.18))


# ───────────── ayudas: todo en coordenadas del modelo (cubitos; frente = −Z, +X su derecha) ─────────────
def lienzo(x0, y0, z0, x1, y1, z1, semilla, corre=(0, 0, 0)):
    L = Lienzo(x1 - x0, y1 - y0, z1 - z0, (x0 + corre[0], y0 + corre[1], z0 + corre[2]), semilla)
    L.o, L.xyz = (x0, y0, z0), np.ogrid[x0:x1, y0:y1, z0:z1]
    return L


def Z(L, x0, y0, z0, x1, y1, z1):
    x, y, z = L.xyz
    return (x >= x0) & (x < x1) & (y >= y0) & (y < y1) & (z >= z0) & (z < z1)


def ZZ(L, x0, y0, z0, x1, y1, z1): return Z(L, x0, y0, z0, x1, y1, z1) | Z(L, -x1, y0, z0, -x0, y1, z1)


def pon(L, si, mat, tono=0):
    si = np.broadcast_to(si, L.m.shape)
    L.m[si] = NUM[mat] if mat else AIRE
    L.t[si] = tono


def caja(L, x0, y0, z0, x1, y1, z1, mat, tono=0, bisel=0, ejes="xyz", par=False):
    for s in ((1, -1) if par else (1,)):
        a, b = (x0, x1) if s > 0 else (-x1, -x0)
        pon(L, Z(L, a, y0, z0, b, y1, z1), mat, tono)
        if bisel:
            o = L.o
            L.bisel((a - o[0], y0 - o[1], z0 - o[2], b - o[0], y1 - o[1], z1 - o[2]), bisel, ejes)


def pinta(L, si, mat=None, tono=0, solo=None):
    si = np.broadcast_to(si, L.m.shape) & (L.m > 0)
    if solo: si = si & np.isin(L.m, [NUM[s] for s in ([solo] if isinstance(solo, str) else solo)])
    if mat: L.m[si] = NUM[mat]; L.t[si] = tono
    else: L.t[si] = np.clip(L.t[si] + tono, -9, 9)


def dibujo(L, lado, texto, a, y1, clave):
    """Pinta un dibujo de letras sobre la piel, visto desde `lado` (renglones de arriba abajo; columnas de izquierda a derecha de quien mira).
    a: la orilla izquierda de quien mira (frente: la x mayor; atras: la x menor; der: la z mayor; izq: la z menor). y1: el renglón de arriba.
    clave: letra → (material, tono), un número (sólo cambia el tono) o None (quita el cubito)."""
    o, n = L.o, L.m.shape
    for r, fila in enumerate(texto.strip("\n").split("\n")):
        for c, ch in enumerate(fila):
            if ch not in clave: continue
            j = y1 - 1 - r - o[1]
            if lado in ("frente", "atras"):
                i = (a - 1 - c if lado == "frente" else a + c) - o[0]
                if not (0 <= i < n[0] and 0 <= j < n[1]): continue
                col = L.m[i, j, :]; ks = np.nonzero(col)[0]
                if not len(ks): continue
                p = (i, j, ks[0] if lado == "frente" else ks[-1])
            else:
                k = (a - 1 - c if lado == "der" else a + c) - o[2]
                if not (0 <= k < n[2] and 0 <= j < n[1]): continue
                col = L.m[:, j, k]; ks = np.nonzero(col)[0]
                if not len(ks): continue
                p = (ks[-1] if lado == "der" else ks[0], j, k)
            q = clave[ch]
            if q is None: L.m[p] = AIRE
            elif isinstance(q, tuple): L.m[p], L.t[p] = NUM[q[0]], q[1]
            else: L.t[p] = np.clip(L.t[p] + q, -9, 9)


def redondea(L, x0, y0, z0, x1, y1, z1, arriba=3, abajo=2, frente=2, atras=2, canto=1, cantoAtras=2):
    """Mata las aristas de una caja con escalones distintos según dónde: la coronilla más redonda que la cara."""
    x, y, z = L.xyz
    d = Z(L, x0, y0, z0, x1, y1, z1)
    a, t, b, f, k = np.minimum(x - x0, x1 - 1 - x), y1 - 1 - y, y - y0, z - z0, z1 - 1 - z
    q = (t + a < arriba) | (t + k < arriba) | (t + f < frente) | (b + a < abajo) | (b + k < abajo) | (b + f < abajo) | (a + f < canto) | (a + k < cantoAtras)
    L.m[np.broadcast_to(d & q, L.m.shape)] = AIRE


C = Cria("CriaDragon")

# ───────────── EL CUERPO: un frijolito de jade con la panza lila (y 3 … 14) ─────────────
B = lienzo(-8, 2, -8, 8, 15, 11, 11)
caja(B, -6, 3, -5, 6, 14, 9, "jade", bisel=2)
pon(B, Z(B, -4, 4, -6, 4, 12, -5), "lila")                                    # la panza: una placa que sobresale 1, a rayas
pon(B, Z(B, -4, 4, -6, -3, 5, -5) | Z(B, 3, 4, -6, 4, 5, -5), None)
for y in (6, 9): pinta(B, Z(B, -4, y, -6, 4, y + 1, -5), "lila", -2)
pinta(B, Z(B, -4, 3, -5, 4, 4, 4), "lila", -1, solo="jade")                    # y sigue por debajo
dibujo(B, "atras", """
..1111..
.111111.
........
..1111..
.111111.
""", -4, 12, {"1": 1})                                                         # dos hileras de tejas en el lomo
C.cuerpo((0, 4, 0), B)

# ───────────── LA CABEZA (y 12 … 28; con cuernos, 34) ─────────────
H = lienzo(-15, 11, -17, 15, 35, 12, 21)
pon(H, Z(H, -10, 12, -11, 10, 28, 7), "jade"); redondea(H, -10, 12, -11, 10, 28, 7)
caja(H, -4, 15, -15, 4, 18, -10, "jade", 2)                                   # el hocico (lo de arriba): más claro
pon(H, Z(H, -3, 18, -14, 3, 19, -10), "jade", 2)
pinta(H, Z(H, -4, 15, -15, 4, 16, -10), "boca", 0)                            # el paladar: se ve cuando abre
pinta(H, Z(H, -4, 12, -11, 4, 15, -10), "boca", -1)                           # la garganta, detrás de la quijada
pon(H, ZZ(H, 1, 17, -15, 2, 18, -14), "negro")                                # narices
# cuernitos de hueso con su aro de oro
caja(H, 4, 26, 0, 8, 28, 4, "oroC", -1, par=True)
caja(H, 5, 28, 1, 8, 31, 4, "hueso", par=True)
caja(H, 6, 31, 2, 8, 33, 5, "hueso", 1, par=True)
caja(H, 7, 33, 3, 8, 34, 5, "hueso", 2, par=True)
# melena menta: flequillo, cresta, tres mechones por la nuca y abanicos en los cachetes
for (z0, z1, y1) in ((-9, -6, 29), (-6, -2, 30), (-2, 2, 31), (2, 6, 30)):
    caja(H, -1, 25, z0, 1, y1, z1, "menta")
pon(H, Z(H, -1, 26, -12, 1, 28, -9), "menta", 1); pon(H, Z(H, -1, 24, -12, 1, 26, -11), "menta", 1)   # el flequillo le cae en la frente
caja(H, -2, 17, 6, 2, 29, 9, "menta"); caja(H, -1, 20, 9, 1, 27, 10, "menta", 1); pon(H, Z(H, -2, 17, 6, -1, 19, 9) | Z(H, 1, 17, 6, 2, 19, 9), None)
caja(H, 3, 22, 6, 5, 27, 8, "menta", -1, par=True); pon(H, ZZ(H, 4, 22, 6, 5, 23, 8), None)
for (y0, y1, x1, z0, z1) in ((19, 23, 12, 0, 5), (20, 22, 14, 2, 7), (14, 18, 12, 0, 5), (15, 17, 13, 2, 7)):
    caja(H, 9, y0, z0, x1, y1, z1, "menta", par=True)
# la cara, cuadrito por cuadrito: párpados cerrados (se ven cuando la placa de los ojos se mete), cejitas y cachetes
dibujo(H, "frente", """
..................
..22..........22..
.2..............2.
..................
.ooooooo..ooooooo.
.ooooooo..ooooooo.
.onooono..onooono.
.onnonno..onnonno.
.oonnnoo..oonnnoo.
..................
""", 9, 27, {"2": 2, "o": -1, "n": ("negro", 0)})
dibujo(H, "atras", """
.111..........111.
11111........11111
..................
.111..........111.
11111........11111
..................
..111........111..
.11111......11111.
""", -9, 26, {"1": 1})                                                         # tejas de pagoda en la nuca, a los lados de la melena
C.cabeza((0, 13, -1), H)

# los ojos: violeta encendido, pupila de dragón y un brillo arriba
O = lienzo(-10, 16, -12, 10, 24, -11, 31)
for s_ in (1, -1):
    x0 = 3 if s_ > 0 else -8
    pon(O, Z(O, x0, 17, -12, x0 + 5, 23, -11), "ojoV")
    pon(O, Z(O, x0 + 1, 18, -12, x0 + 3, 21, -11) if s_ > 0 else Z(O, x0 + 2, 18, -12, x0 + 4, 21, -11), "negro", 1)       # la pupila, hacia adentro y abajo
    pon(O, Z(O, x0 + 2, 20, -12, x0 + 4, 22, -11) if s_ > 0 else Z(O, x0 + 1, 20, -12, x0 + 3, 22, -11), "brillo")        # el brillo, arriba y afuera
C.ojos((0, 20, -11), O)

# la quijada: lila, con su colmillito de leche
Q = lienzo(-5, 11, -17, 5, 18, -8, 41, corre=(0, 0.02, 0))
caja(Q, -4, 12, -14, 4, 15, -9, "lila", 0, 1, "y")
pinta(Q, Z(Q, -4, 14, -13, 4, 15, -9), "boca", 1)
pon(Q, Z(Q, -4, 14, -16, -2, 17, -14), "hueso", 2); pon(Q, Z(Q, -4, 16, -16, -3, 17, -14), None)
C.quijada((0, 15, -9), Q)

# bigotes de oro: salen del hocico, se abren y cuelgan con un rizo
G = lienzo(3, 6, -15, 15, 18, -11, 51)
pon(G, Z(G, 3, 15, -13, 7, 17, -12) | Z(G, 6, 13, -13, 9, 15, -12) | Z(G, 8, 11, -13, 10, 13, -12) | Z(G, 9, 9, -13, 11, 11, -12) | Z(G, 11, 9, -13, 12, 11, -12) | Z(G, 12, 10, -13, 13, 12, -12), "oroC", -1)
pinta(G, Z(G, 3, 16, -13, 7, 17, -12) | Z(G, 6, 14, -13, 9, 15, -12) | Z(G, 8, 12, -13, 10, 13, -12), None, 1)
C.extra("BigoteD", "Head", (4, 15, -12), G, cuelga=dict(punta=(7, -6, 0), tope=35, dura=45))
C.extra("BigoteI", "Head", (-4, 15, -12), G, espejo=True, cuelga=dict(punta=(-7, -6, 0), tope=35, dura=45))

# ───────────── LAS ALAS: como las del papá: una viga de jade con su casquillo de oro y sus garras, y tres estandartes violeta ─────────────
A = lienzo(5, 9, 8, 29, 32, 13, 61)
def ala():
    def viga(c): return 27 - int(round(5 * ((c - 8) / 13) ** 2)) if c >= 4 else 14 + 3 * c       # el lomo de la viga: sube del hombro, hace arco y baja hacia la punta
    for c in range(0, 20):
        x, y = 6 + c, viga(c)
        caja(A, x, y - (3 if c < 4 else 2), 9, x + 1, y, 12, "jade", -1)
    caja(A, 12, 25, 9, 16, 28, 12, "oroC", -1)                                                       # casquillo de oro en lo alto del arco
    caja(A, 25, 18, 9, 27, 22, 12, "hueso", 1); caja(A, 26, 16, 9, 27, 18, 12, "hueso", 2); caja(A, 24, 21, 9, 27, 23, 12, "oroC", -1)   # la garra de la punta
    for (c0, w, fondo) in ((5, 4, 12), (10, 4, 14), (15, 4, 16)):                                    # los tres estandartes, cada uno más corto
        for c in range(c0, c0 + w):
            x, y1 = 6 + c, min(viga(k) for k in range(c0, c0 + w)) - 2
            y0 = fondo + (2 if c0 < c < c0 + w - 1 else 0)                                             # cola de golondrina
            caja(A, x, y0, 10, x + 1, y1, 11, "tela")
        caja(A, 6 + c0 + 1, y1 - 5, 10, 6 + c0 + 3, y1 - 3, 11, "oroC")                               # su cuadrito de oro
        pinta(A, Z(A, 6 + c0, fondo, 10, 6 + c0 + w, fondo + 1, 11), "oroC", -1)                       # y las puntitas doradas
ala()
C.alas((6, 14, 10), A)

# ───────────── PATITAS que cuelgan, con sus uñas de oro ─────────────
P = lienzo(0, 0, -8, 9, 7, 4, 71)
caja(P, 2, 2, -2, 6, 6, 2, "jade")
caja(P, 1, 0, -6, 7, 3, 2, "jade", 1, 1, "y")
pon(P, Z(P, 1, 0, -7, 3, 2, -5) | Z(P, 5, 0, -7, 7, 2, -5), "oroC", -1)
C.pies((4, 5, 0), P)

# ───────────── LA COLA: tres tramos que suben, y la gema de jade ─────────────
T1 = lienzo(-4, 3, 6, 4, 13, 16, 81)
caja(T1, -3, 4, 7, 3, 10, 15, "jade", bisel=1)
caja(T1, -1, 10, 10, 1, 12, 13, "menta")
C.cola(1, (0, 7, 9), T1)
T2 = lienzo(-4, 4, 12, 4, 14, 22, 82, corre=(0, 0.02, 0))
caja(T2, -3, 6, 13, 3, 11, 21, "jade", bisel=1)
caja(T2, -1, 11, 16, 1, 13, 19, "menta")
C.cola(2, (0, 8, 14), T2)
T3 = lienzo(-6, 5, 18, 6, 20, 30, 83, corre=(0, 0.04, 0))
caja(T3, -3, 7, 19, 3, 13, 22, "oroC", -1, bisel=1)
# una gema redonda (con picos sueltos, vista de espaldas parecía una cruz)
caja(T3, -4, 8, 23, 4, 15, 27, "menta", 1, bisel=2)
caja(T3, -3, 7, 24, 3, 16, 26, "menta", 1, bisel=1)
caja(T3, -3, 9, 27, 3, 14, 28, "menta", 2, bisel=1)
caja(T3, -2, 10, 28, 2, 13, 29, "menta", 2, bisel=1)
C.cola(3, (0, 10, 20), T3)

if __name__ == "__main__":
    C.exportar("sal")
