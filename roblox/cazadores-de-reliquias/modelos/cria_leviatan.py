"""CRÍA DEL LEVIATÁN DEL ABISMO — «Leviatancito» (Tipo `CriaLeviatan`, nada en el aire, sopla).
Cabezota azul petróleo, ancha y chata, con hociquito, quijada de hueso salida (dos colmillitos de abajo), ojos celestes enormes de pillo,
orejas-aleta en abanico (son sus «alas»: las mueve al nadar), dos cuernitos de coral rojo, el escudito de bronce del papá en la frente
y panza color hueso. El cuerpo se afila en cuatro tramos con su línea de luz al costado, crestita de espinas y aleta de luna.
Lo gracioso: trae un alga enredada en un cuerno, que le cuelga y se mece.
Uso: cria_leviatan.py   → sal/CriaLeviatan.glb/.json/_color.png"""
from cria import *

# ───────────── materiales: los del papá (leviatan.py), más claros y con menos ruido ─────────────
material("escama", Material(["#07141D", "#0B212E", "#103041", "#164256", "#1D566C", "#286D83", "#3A889B", "#58A6B4", "#86C6CE", "#BFE6E6"], 3, 0.0, 0.8, 0.3, 1.0))
material("panza", Material(["#4C5236", "#6C7350", "#8D946C", "#ABB189", "#C5CAA3", "#DADDBB", "#EAECD2", "#F7F8E8"], 4, 0.0, 0.85, 0.2, 0.9))
material("hueso", Material(["#5E5338", "#857852", "#AA9D70", "#CABE90", "#E2D8B0", "#F2EBCD", "#FCF9EA"], 4, 0.0, 0.8, 0.15, 0.9))
material("bronce", Material(["#33200B", "#523412", "#734B19", "#946522", "#B3822E", "#CFA040", "#E6BE5E", "#F6DA8A"], 4, 0.2, 0.5, 0.25, 1.0))
material("coral", Material(["#4E0E15", "#771720", "#A1232A", "#C63A38", "#E25E4E", "#F38C72", "#FDBFA2"], 2, 0.0, 0.8, 0.3, 1.0))
material("vela", Material(["#0B3340", "#114A59", "#1A6475", "#278092", "#3D9DAC", "#63B9C2", "#96D4D6"], 2, 0.0, 0.85, 0.25, 0.8))
material("alga", Material(["#1E2610", "#2E3A17", "#42511F", "#5A6B29", "#768737", "#97A54C", "#B9C56A"], 3, 0.0, 0.9, 0.3, 0.7))
material("fauces", Material(["#231333", "#341D49", "#482A60", "#603B7A", "#7D5396"], 2, 0.0, 0.8, 0.0, 0.4))
material("raya", Material(["#1FB7DA", "#2BD9FF", "#8FEFFF"], 1, 0.0, 0.5, 0.0, 0.0))        # la línea de luz del costado: pintada, no gasta malla
material("negro", Material(["#03080C", "#06121A", "#0B212E"], 1, 0, 0.9, 0.0, 0.2))
material("brillo", Material(["#DFFBFF", "#FFFFFF"], 1, 0, 0.3, 0.0, 0.0))
material("ojoC", Material(luz="#2BD9FF", derrame=1, fuerza=0.18))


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


def abanico(L, o, z0, z1, costillas, largo, tela, mat="vela", hueso="hueso"):
    """Aleta en abanico en el plano XY: costillas (grados) que salen de `o` y tela entre ellas, con la orilla en ondas."""
    x, y, z = L.xyz
    dx, dy = x - o[0] + .5 - .5, y - o[1]
    r, q = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx))
    dentro = (q >= costillas[0]) & (q <= costillas[-1]) & (dx >= 0) & (z >= z0) & (z < z1)
    onda = np.ones_like(q)
    for a, b in zip(costillas, costillas[1:]):
        f = (q - a) / (b - a); onda = np.where((f >= 0) & (f <= 1), 1 - .22 * np.sin(np.pi * np.clip(f, 0, 1)), onda)
    pon(L, dentro & (r <= tela * onda) & (z >= z0) & (z < z1), mat)
    for k, a in enumerate(costillas):
        d = np.abs(dx * np.sin(np.radians(a)) - dy * np.cos(np.radians(a))); t = dx * np.cos(np.radians(a)) + dy * np.sin(np.radians(a))
        pon(L, (d <= .5) & (t >= 0) & (t <= largo[k] - 1.5) & (z >= z0) & (z < z1), mat, 1)
        pon(L, (d <= .5) & (t > largo[k] - 1.5) & (t <= largo[k]) & (z >= z0) & (z < z1), hueso, -1)


C = Cria("CriaLeviatan")

# ───────────── EL CUERPO: el primer tramo, con la panza de hueso, dos aletitas y la cresta ─────────────
B = lienzo(-12, 3, -2, 12, 20, 11, 11)
caja(B, -7, 4, 0, 7, 15, 9, "escama", bisel=2)
pinta(B, Z(B, -4, 4, 0, 4, 6, 9), "panza"); pinta(B, Z(B, -4, 4, 4, 4, 6, 5), "panza", -2)
caja(B, 6, 5, 1, 10, 7, 6, "vela", par=True); caja(B, 9, 5, 3, 12, 7, 8, "vela", 1, par=True); pinta(B, ZZ(B, 6, 6, 1, 12, 7, 2) | ZZ(B, 9, 6, 2, 12, 7, 3), "hueso")
caja(B, -1, 15, 2, 1, 17, 8, "vela", 1); caja(B, -1, 17, 6, 1, 18, 8, "hueso", -2)
pinta(B, ZZ(B, 6, 10, 2, 7, 11, 5) | ZZ(B, 6, 10, 6, 7, 11, 8), "raya")
C.cuerpo((0, 4, 4), B)

# ───────────── LA CABEZA: ancha y chata (y 3 … 17; con cuernos, 24) ─────────────
H = lienzo(-13, 2, -18, 13, 25, 4, 21)
pon(H, Z(H, -11, 3, -14, 11, 17, 2), "escama"); redondea(H, -11, 3, -14, 11, 17, 2, arriba=3, abajo=2, frente=2, atras=2, canto=2, cantoAtras=3)
caja(H, -4, 6, -17, 4, 11, -14, "escama", 1, 1, "y")                          # el hociquito
pon(H, ZZ(H, 1, 9, -18, 2, 10, -17), None); pinta(H, ZZ(H, 1, 9, -17, 2, 10, -16), "negro")
pinta(H, Z(H, -4, 6, -17, 4, 7, -14), "fauces", 1)                            # el paladar
pinta(H, Z(H, -11, 3, -14, 11, 6, 2), "panza")                                # la papada de hueso
pinta(H, Z(H, -4, 3, -14, 4, 6, -13), "fauces", 0)                            # la garganta, detrás de la quijada
caja(H, -3, 12, -15, 3, 16, -13, "bronce", -1)   # el escudito del papá
pon(H, Z(H, -3, 12, -15, -2, 13, -13) | Z(H, 2, 12, -15, 3, 13, -13), None)
pinta(H, Z(H, -1, 13, -15, 1, 15, -14), "raya")
for sx in (1, -1):                                                             # cuernitos de coral, con su ramita
    def K(x0, y0, z0, x1, y1, z1, t=0): pon(H, Z(H, *(sorted((sx * x0, sx * x1)) [0:1]), y0, z0, sorted((sx * x0, sx * x1))[1], y1, z1), "coral", t)
    K(5, 16, -5, 8, 19, -2); K(6, 19, -4, 8, 22, -2, 1); K(7, 22, -4, 8, 24, -3, 2); K(8, 19, -4, 10, 20, -3, 1); K(9, 20, -4, 10, 22, -3, 2)
dibujo(H, "frente", """
....................
.2222..........2222.
.ooooooo....ooooooo.
.ooooooo....ooooooo.
.onooono....onooono.
.onnonno....onnonno.
.oonnnoo....oonnnoo.
....................
""", 10, 15, {"2": -2, "o": -1, "n": ("negro", 0)})
dibujo(H, "atras", """
.......11.......
..111......111..
.11111....11111.
................
...111....111...
..11111..11111..
""", -8, 14, {"1": 1})
C.cabeza((0, 9, 1), H)

O = lienzo(-11, 7, -15, 11, 15, -14, 31)
for s_ in (1, -1):
    x0 = 4 if s_ > 0 else -9
    pon(O, Z(O, x0, 8, -15, x0 + 5, 13, -14), "ojoC")
    xi = x0 if s_ > 0 else x0 + 4                                             # la esquina de adentro y arriba, cortada: mirada de pillo
    pon(O, Z(O, xi, 12, -15, xi + 1, 13, -14), None)
    pon(O, Z(O, x0 + 1, 8, -15, x0 + 3, 11, -14) if s_ > 0 else Z(O, x0 + 2, 8, -15, x0 + 4, 11, -14), "negro")           # la pupila, hacia adentro y abajo
    pon(O, Z(O, x0 + 2, 10, -15, x0 + 4, 12, -14) if s_ > 0 else Z(O, x0 + 1, 10, -15, x0 + 3, 12, -14), "brillo")        # el brillo, arriba y afuera
C.ojos((0, 10, -14), O)

Q = lienzo(-5, 2, -19, 5, 9, -7, 41, corre=(0, 0.02, 0))
caja(Q, -4, 3, -18, 4, 6, -8, "panza", 0, 1, "y")
pinta(Q, Z(Q, -3, 5, -17, 3, 6, -8), "fauces", 1)
pon(Q, ZZ(Q, 2, 6, -19, 4, 8, -18) | ZZ(Q, 2, 5, -19, 4, 6, -18), "hueso", 1); pon(Q, ZZ(Q, 2, 7, -19, 3, 8, -18), None)
C.quijada((0, 6, -8), Q)

# orejas-aleta en abanico: son sus alas (se abren y aletean cuando nada)
A = lienzo(9, -1, -3, 23, 23, 1, 51)
abanico(A, (10, 10), -2, 0, (-60, -20, 20, 60), (9.5, 10.5, 11.5, 10.5), 10)
C.alas((10, 10, -1), A, de="Head")

# el alga enredada en el cuerno derecho
G = lienzo(4, 8, -8, 11, 24, -3, 61)
pon(G, Z(G, 4, 21, -6, 9, 22, -5) | Z(G, 8, 17, -6, 9, 22, -5) | Z(G, 9, 12, -6, 10, 18, -5) | Z(G, 8, 9, -6, 9, 13, -5), "alga")
pon(G, Z(G, 9, 15, -7, 10, 16, -5) | Z(G, 8, 10, -7, 9, 11, -5), "alga", 2)
C.extra("Alga", "Head", (8, 21, -5), G, cuelga=dict(punta=(1, -11, 0), tope=35, dura=40))

# ───────────── LA COLA: cuatro tramos que se afilan y la aleta de luna ─────────────
def tramo(n, x, y0, y1, z0, z1, cresta=True):
    T = lienzo(-x - 1, y0 - 1, z0 - 1, x + 1, y1 + 5, z1 + 1, 80 + n, corre=(0, 0.02 * n, 0))
    caja(T, -x, y0, z0, x, y1, z1, "escama", bisel=1)
    pinta(T, Z(T, -x + 2, y0, z0, x - 2, y0 + 1, z1), "panza")
    m = (y0 + y1) // 2
    pinta(T, ZZ(T, x - 1, m, z0 + 2, x, m + 1, z1 - 2), "raya")
    if cresta: caja(T, -1, y1, z0 + 2, 1, y1 + 2, z1 - 2, "vela", 1); caja(T, -1, y1 + 2, z1 - 4, 1, y1 + 3, z1 - 2, "hueso", -2)
    return T
C.cola(1, (0, 9, 9), tramo(1, 6, 5, 14, 8, 15))
C.cola(2, (0, 9, 15), tramo(2, 5, 6, 13, 14, 21))
C.cola(3, (0, 9, 21), tramo(3, 4, 7, 12, 20, 26))
T4 = lienzo(-2, 0, 24, 2, 20, 37, 84, corre=(0, 0.08, 0))
caja(T4, -2, 8, 25, 2, 11, 30, "escama", bisel=1)
LUNA = """
.........hh.
.......hhvv.
.....hhvvv..
....hvvvv...
...hvvv.....
.eehvv......
.eehvv......
...hvvv.....
....hvvvv...
.....hhvvv..
.......hhvv.
.........hh.
"""
for r, fila in enumerate(LUNA.strip("\n").split("\n")):
    for c, ch in enumerate(fila):
        if ch != ".": pon(T4, Z(T4, -1, 15 - r, 25 + c, 1, 16 - r, 26 + c), {"h": "hueso", "v": "vela", "e": "escama"}[ch], 1 if ch == "v" else 0)
C.cola(4, (0, 9, 26), T4)

if __name__ == "__main__":
    C.exportar("sal")
