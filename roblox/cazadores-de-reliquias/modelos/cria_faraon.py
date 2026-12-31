"""CRÍA DEL FARAÓN MALDITO — «Faraoncito» (Tipo `CriaFaraon`, flota, hechiza).
Cabezota con el tocado de rayas de oro y lapislázuli (más ancho que el cuerpo, con sus dos caídas y la trenza por atrás), carita de oro
con dos ojos verdes encendidos delineados de azul, una cobrita en la frente y la barbita postiza a rayas, que le cuelga y se le mueve.
Cuerpecito de vendas que se afila como fantasma, con una venda suelta colgando y la maldición verde asomando en el pecho. Dos manitas
vendadas sueltas con su pulsera de oro; en la derecha, el cayado a rayas. Mandón y chistoso: sonríe de lado.
Uso: cria_faraon.py   → sal/CriaFaraon.glb/.json/_color.png"""
from cria import *

# ───────────── materiales: los del Faraón (faraon.py), con menos ruido ─────────────
material("oroF", Material(["#4A2405", "#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C"], 4, 0.2, 0.5, 0.2, 1.0))
material("lapis", Material(["#060B2C", "#0A1548", "#0F2268", "#153188", "#1B3FA0", "#2853BE", "#3F6FD8", "#6C97EC"], 4, 0.05, 0.6, 0.2, 0.9))
material("venda", Material(["#4A3B27", "#6B5839", "#8C7650", "#A89268", "#C2AE85", "#D8C8A2", "#EADFC0", "#F6EFD8"], 5, 0.0, 0.95, 0.2, 0.8))
material("cornalina", Material(["#5E120B", "#8A1D10", "#B32C15", "#D2441F", "#E96A35"], 3, 0.05, 0.55, 0.0, 0.6))
material("negro", Material(["#04070A", "#0B1A10", "#102B16"], 0, 0, 0.9, 0.0, 0.2))
material("brillo", Material(["#E4FFE6", "#FFFFFF"], 1, 0, 0.3, 0.0, 0.0))
material("verde", Material(luz="#4DFF5A", derrame=1, fuerza=0.2))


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


def rayas(L, si, paso=2, a="oroF", b="lapis", y0=0, tb=0):
    """Rayas horizontales: `paso` renglones de oro y `paso` de azul."""
    x, y, z = L.xyz
    pinta(L, si & (((y - y0) // paso) % 2 == 0), a, 0); pinta(L, si & (((y - y0) // paso) % 2 == 1), b, tb)


C = Cria("CriaFaraon")

# ───────────── EL CUERPO: vendas que se afilan como fantasma (y 0 … 13) ─────────────
B = lienzo(-8, 0, -7, 8, 15, 7, 11)
for (w, d, y0, y1) in ((6, 5, 9, 14), (5, 4, 6, 9), (4, 3, 4, 6), (3, 2, 2, 4)): caja(B, -w, y0, -d, w, y1, d, "venda")
caja(B, -4, 0, -1, -1, 2, 2, "venda"); caja(B, -5, 0, 0, -3, 1, 2, "venda", 1)                                                           # la puntita, chueca
B.bisel((2, 9, 2, 14, 14, 12), 1, "y")
x, y, z = B.xyz
pinta(B, Z(B, -8, 0, -7, 8, 15, 7) & ((y + (x + 20) // 4) % 3 == 0), None, -1)                     # las vueltas de la venda
pinta(B, Z(B, -6, 9, -5, 6, 10, 5), "oroF", -1); pinta(B, Z(B, -1, 9, -5, 1, 10, -4), "lapis")     # un cinto de oro
pon(B, Z(B, -1, 11, -5, 1, 13, -4), None); pon(B, Z(B, -1, 11, -4, 1, 13, -3), "verde")            # la maldición asoma entre las vendas
C.cuerpo((0, 7, 0), B)

# ───────────── LA CABEZA: cara de oro y el tocado, que se abre hacia abajo (y 11 … 28; con la cobra, 31) ─────────────
H = lienzo(-13, 7, -12, 13, 32, 10, 21)
for (y0, y1, hw, zf, zb) in ((27, 28, 6, -6, 5), (25, 27, 8, -8, 6), (21, 25, 9, -8, 7), (17, 21, 10, -8, 7), (13, 17, 11, -8, 7)):
    pon(H, Z(H, -hw, y0, zf, hw, y1, zb), "oroF")                                                   # el paño, renglón por renglón
pon(H, ZZ(H, 6, 9, -8, 10, 13, -4), "oroF")                                                         # las dos caídas
pon(H, Z(H, -2, 8, 5, 2, 13, 9), "oroF")                                                            # la trenza
rayas(H, H.m > 0, 2, y0=26); pinta(H, Z(H, -9, 25, -9, 9, 29, 8), None, -1); pinta(H, Z(H, -6, 27, -6, 6, 28, 5), "lapis")   # la coronilla, azul
pinta(H, Z(H, -2, 8, 5, 2, 9, 9), "oroF", 1)
pon(H, Z(H, -7, 11, -8, 7, 21, -7), None); caja(H, -7, 11, -7, 7, 21, 5, "oroF", 1)                 # la cara
pinta(H, Z(H, -9, 21, -8, 9, 23, -7), "oroF", 1); pinta(H, ZZ(H, 4, 21, -8, 6, 23, -7), "cornalina")   # la diadema con sus dos piedras
caja(H, -1, 21, -10, 1, 27, -8, "oroF", 1); caja(H, -2, 26, -10, 2, 29, -9, "oroF", 1); caja(H, -1, 28, -11, 1, 31, -9, "oroF", 2)   # la cobrita
pinta(H, Z(H, -2, 27, -10, -1, 28, -9) | Z(H, 1, 27, -10, 2, 28, -9) | Z(H, -1, 22, -10, 1, 23, -9) | Z(H, -1, 24, -10, 1, 25, -9), "lapis")
pinta(H, Z(H, -1, 29, -11, 1, 30, -10), "cornalina")
dibujo(H, "frente", """
bbbbbbb..bbbbbbb
b..............b
................
.b...b....b...b.
.bbbbb....bbbbb.
................
.......22.......
................
.....33333......
...........3....
""", 8, 21, {"b": ("lapis", 0), "2": -2, "3": -3})
C.cabeza((0, 12, 0), H)

O = lienzo(-8, 14, -8, 8, 21, -7, 31)
for s_ in (1, -1):
    x0 = 2 if s_ > 0 else -7
    pon(O, Z(O, x0, 15, -8, x0 + 5, 20, -7), "verde")
    pon(O, Z(O, x0 + 1, 15, -8, x0 + 3, 18, -7) if s_ > 0 else Z(O, x0 + 2, 15, -8, x0 + 4, 18, -7), "negro")
    pon(O, Z(O, x0 + 2, 17, -8, x0 + 4, 19, -7) if s_ > 0 else Z(O, x0 + 1, 17, -8, x0 + 3, 19, -7), "brillo")
C.ojos((0, 17, -7), O)

# la barbita postiza: cuelga de la barbilla
K = lienzo(-2, 5, -9, 2, 13, -6, 41)
caja(K, -1, 7, -8, 1, 12, -6, "oroF"); caja(K, -2, 6, -8, 2, 8, -6, "oroF")
rayas(K, Z(K, -2, 5, -9, 2, 12, -6), 1, y0=6)
C.extra("Barba", "Head", (0, 12, -7), K, cuelga=dict(punta=(0, -6, 0), tope=40, dura=45))

# ───────────── MANITAS sueltas, vendadas, con pulsera; la derecha lleva el cayado ─────────────
def mano(L, x0):
    caja(L, x0, 4, -3, x0 + 5, 9, 2, "venda", bisel=1); pinta(L, Z(L, x0, 6, -3, x0 + 5, 7, 2), None, -2)
    caja(L, x0, 9, -3, x0 + 5, 11, 2, "oroF", -1); pinta(L, Z(L, x0 + 2, 9, -3, x0 + 3, 11, -2), "lapis")
MD = lienzo(10, 0, -9, 19, 27, 4, 51)
mano(MD, 12)
caja(MD, 14, 1, -5, 16, 24, -3, "oroF"); caja(MD, 11, 24, -5, 16, 26, -3, "oroF"); caja(MD, 11, 21, -5, 13, 24, -3, "oroF")     # el cayado y su gancho
rayas(MD, Z(MD, 10, 0, -6, 19, 27, -3), 2, y0=1)
pon(MD, Z(MD, 13, 5, -5, 17, 8, -3), "venda", 1)                                                       # los deditos que lo agarran
C.brazo("D", (11, 12, 0), MD)
MI = lienzo(-19, 0, -5, -10, 13, 4, 52)
mano(MI, -17)
C.brazo("I", (-11, 12, 0), MI)

# la venda suelta, que cuelga por atrás
V = lienzo(1, -1, 4, 6, 9, 7, 61)
pon(V, Z(V, 2, 2, 5, 5, 8, 6) | Z(V, 3, 0, 5, 5, 2, 6), "venda", -1); pinta(V, Z(V, 2, 4, 5, 5, 5, 6), None, -2)
C.extra("Venda", "UpperTorso", (3, 8, 5), V, cuelga=dict(punta=(1, -7, 1), tope=50, dura=35, atras=True))

if __name__ == "__main__":
    C.exportar("sal")
