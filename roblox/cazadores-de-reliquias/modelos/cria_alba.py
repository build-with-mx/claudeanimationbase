"""CRÍA DEL ALBA — «Albita», la espadita viviente (Tipo `CriaAlba`, flota, ataca de punta).
Una espada ancha y corta como paleta: hoja de marfil con su canal azul noche y una greca rosa encendida. El arriaz es su carita: un
escudo de oro con UN ojo rosa enorme, y a los lados dos alitas de plumas de oro levantadas en V que aletean. Arriba del pomo le
flota y gira su solecito (un rombo de oro con el centro rosa). Lo tierno: un moñito rosa amarrado en el puño, con las puntas sueltas por atrás.
Uso: cria_alba.py   → sal/CriaAlba.glb/.json/_color.png"""
from cria import *

# ───────────── materiales: los del Alba (alba.py), con menos ruido ─────────────
material("marfil", Material(["#463F63", "#685F7C", "#8D8494", "#B0A6A8", "#CEC4B8", "#E2D9C8", "#EFE8D8", "#F9F4E6"], 4, 0.1, 0.6, 0.2, 1.0))
material("oroAlba", Material(["#4A2A0C", "#77490F", "#A67318", "#CC9926", "#E9BA42", "#F7D263", "#FFE588", "#FFF2B6"], 4, 0.2, 0.45, 0.25, 1.0))
material("noche", Material(["#04061A", "#080D2C", "#0F1742", "#18235A", "#243274", "#344690"], 2, 0.0, 0.8, 0.15, 0.6))
material("liston", Material(["#8E2F4E", "#C24468", "#EE6F8C", "#FF8FA3", "#FFB9C6", "#FFDDE3"], 2, 0.0, 0.8, 0.15, 0.8))
material("negro", Material(["#04061A", "#080D2C", "#0F1742"], 0, 0, 0.9, 0.0, 0.2))
material("brillo", Material(["#FFE9EE", "#FFFFFF"], 1, 0, 0.3, 0.0, 0.0))
material("rosa", Material(luz="#FF8FA3", derrame=1, fuerza=0.2))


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


C = Cria("CriaAlba")

# ───────────── LA ESPADA ENTERA: hoja (y 0 … 15), arriaz-carita (14 … 24), puño y pomo (24 … 29) ─────────────
B = lienzo(-10, 0, -6, 10, 30, 7, 11)
caja(B, -5, 4, -2, 5, 16, 2, "marfil")                                        # la hoja: ancha, de paleta
for k, (w, y) in enumerate(((4, 3), (3, 2), (2, 1), (1, 0))): caja(B, -w, y, -2, w, y + 1, 2, "marfil")
x, y, z = B.xyz
pon(B, Z(B, -5, 0, -2, 5, 16, 2) & ((np.minimum(x + 5, 4 - x) + np.minimum(z + 2, 1 - z)) < 1), None)      # el filo: canto matado
pinta(B, ZZ(B, 4, 0, -2, 5, 16, 2) | ZZ(B, 3, 0, -2, 4, 4, 2), None, 1)                                      # filo más claro
for zz in (-2, 1):                                                             # el canal azul noche, por los dos lados, hundido
    pon(B, Z(B, -2, 5, zz, 2, 15, zz + 1), "noche"); pon(B, Z(B, -1, 4, zz, 1, 5, zz + 1), "noche")
GRECA = """
.rr.
....
....
.rr.
r..r
r..r
.rr.
....
....
.rr.
"""
dibujo(B, "frente", GRECA, 2, 15, {"r": ("rosa", 0)}); dibujo(B, "atras", GRECA, -2, 15, {"r": ("rosa", 0)})
ARRIAZ = """
.....GGGGGG.....
...GGGGGGGGGG...
.GGGGGGGGGGGGGG.
GGGGGGGGGGGGGGGG
GGGGGGGGGGGGGGGG
GGGGGGGGGGGGGGGG
GGGGGGGGGGGGGGGG
.GGGGGGGGGGGGGG.
..GGGGGGGGGGGG..
....GGGGGGGG....
......GGGG......
"""
for r, fila in enumerate(ARRIAZ.strip("\n").split("\n")):
    for c, ch in enumerate(fila):
        if ch == "G": pon(B, Z(B, -8 + c, 24 - r, -3, -7 + c, 25 - r, 3), "oroAlba")
dibujo(B, "frente", """
................
................
....nnnnnnnn....
...nnnnnnnnnn...
...nnnnnnnnnn...
...nnrnnnnrnn...
...nnrrnnrrnn...
....nnrrrrnn....
................
1..............1
""", 8, 25, {"n": ("noche", 0), "r": ("liston", 0), "1": -1})
caja(B, -5, 23, -4, 5, 24, -3, "oroAlba", 1); caja(B, -3, 24, -4, 3, 25, -3, "oroAlba", 2)        # la ceja: un alero de oro sobre el ojo
dibujo(B, "atras", """
................
................
................
....22222222....
...2........2...
...2........2...
...2........2...
...2........2...
....22222222....
................
................
""", -8, 25, {"2": -2, "r": ("liston", 1)})
caja(B, -2, 25, -2, 2, 27, 2, "noche", 1)                                     # el puño
caja(B, -3, 27, -2, 3, 29, 2, "oroAlba", bisel=1)
caja(B, 2, 25, -3, 5, 27, -2, "liston", par=True); caja(B, -1, 25, -3, 1, 27, -2, "liston", -1)   # el moñito, al frente
pon(B, ZZ(B, 4, 24, -3, 5, 25, -2) | ZZ(B, 4, 27, -3, 5, 28, -2), "liston", 1)
C.cuerpo((0, 18, 0), B)

# el ojo: uno solo, rosa encendido
O = lienzo(-4, 16, -4, 4, 24, -3, 31)
pon(O, Z(O, -3, 17, -4, 3, 23, -3), "rosa")
pon(O, Z(O, -3, 17, -4, -2, 18, -3) | Z(O, 2, 17, -4, 3, 18, -3) | Z(O, -3, 22, -4, -2, 23, -3) | Z(O, 2, 22, -4, 3, 23, -3), None)
pon(O, Z(O, -1, 18, -4, 1, 21, -3), "negro"); pon(O, Z(O, 0, 20, -4, 2, 22, -3), "brillo")
C.ojos((0, 20, -3), O)

# alitas de plumas de oro, levantadas en V
A = lienzo(6, 14, -2, 22, 36, 2, 41)
def pluma(a, largo, ancho, t):
    x, y, z = A.xyz
    dx, dy = x + .5 - 7.5, y + .5 - 19.5
    ca, sa = np.cos(np.radians(a)), np.sin(np.radians(a))
    u, v = dx * ca + dy * sa, np.abs(-dx * sa + dy * ca)
    pon(A, (u >= 0) & (u <= largo) & (v <= ancho * np.clip((largo - u) / 4 + .3, 0, 1)) & (z >= -1) & (z < 1), "oroAlba", t)
pluma(16, 11, 1.5, -1); pluma(34, 14, 1.5, 0); pluma(52, 15, 1.5, 1); pluma(70, 12, 1.5, 0)
caja(A, 7, 17, -2, 10, 22, 2, "oroAlba", -1, 1, "z")                           # el hombro
C.alas((8, 19, 0), A)

# el solecito: un rombo de oro con el centro rosa, que flota y gira sobre el pomo
S = lienzo(-3, 28, -1, 3, 34, 1, 51)
x, y, z = S.xyz
pon(S, (np.abs(x + .5) + np.abs(y + .5 - 31.5) <= 2.6) & (z >= -1) & (z < 1), "oroAlba", 1)
pon(S, Z(S, -1, 30, -1, 1, 32, 1), "liston", 2)
C.extra("Sol", "UpperTorso", (0, 31, 0), S, flota=dict(eje=(0, 1, 0), gira=1.6, sube=1))

# las puntas del moño, sueltas por atrás
K = lienzo(-3, 16, 2, 3, 27, 4, 61)
pon(K, Z(K, -2, 18, 2, 0, 26, 3) | Z(K, 0, 17, 2, 2, 26, 3), "liston"); pon(K, Z(K, -1, 18, 2, 0, 19, 3) | Z(K, 0, 17, 2, 1, 18, 3), None)
pon(K, Z(K, -2, 24, 2, 2, 26, 4), "liston", -1)
C.extra("Liston", "UpperTorso", (0, 25, 3), K, cuelga=dict(punta=(0, -8, 1), tope=40, dura=40, atras=True))

if __name__ == "__main__":
    C.exportar("sal")
