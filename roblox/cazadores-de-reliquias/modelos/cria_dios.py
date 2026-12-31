"""CRÍA DEL DIOS OLVIDADO — «Diosecito Olvidado» (Tipo `CriaDios`, flota, hechiza).
Un ídolo de piedra gris en chiquito: cabezota con el tocado de oro escalonado (su tablero negro con el rombo), orejeras de oro con su
colgante, ojos celestes encendidos medio dormidos bajo unos párpados pesados, y por cuerpo una túnica-pedestal de dos escalones con su
escalerita de oro. Dos manitas de piedra SUELTAS con el rombo celeste en la palma y dos tablillas que le dan vueltas a la cabeza.
Lo tierno: de tan olvidado, le creció una matita de musgo en una esquina del tocado.
Uso: cria_dios.py   → sal/CriaDios.glb/.json/_color.png"""
from cria import *

# ───────────── materiales: los del Dios (dios.py), con menos ruido ─────────────
material("marmol", Material(["#27232F", "#3E3842", "#575056", "#70686A", "#89807C", "#A0978C", "#B3AB9D", "#C5BEAE", "#D5CFBF"], 4, 0.0, 0.9, 0.3, 1.0))
material("oroSol", Material(["#4A2405", "#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C"], 3, 0.15, 0.6, 0.2, 1.0))
material("obsidiana", Material(["#05050A", "#0B0C16", "#141626", "#1F2238", "#2D3150"], 1, 0.05, 0.6, 0.0, 0.5))
material("crema", Material(["#E9D9A0", "#FFF2B8", "#FFFBE6"], 1, 0, 0.5, 0.0, 0.0))
material("negro", Material(["#05050A", "#0B0C16", "#141626"], 0, 0, 0.9, 0.0, 0.2))
material("brillo", Material(["#E4FBFF", "#FFFFFF"], 1, 0, 0.3, 0.0, 0.0))
material("celeste", Material(luz="#7FE8FF", derrame=1, fuerza=0.2))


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


C = Cria("CriaDios")

# ───────────── EL CUERPO: túnica-pedestal de dos escalones, con su escalerita de oro (y 0 … 11) ─────────────
B = lienzo(-9, 0, -9, 9, 12, 8, 11)
caja(B, -8, 0, -7, 8, 5, 7, "marmol"); caja(B, -6, 5, -5, 6, 10, 5, "marmol", 1)
for (w, d, y) in ((8, 7, 4), (6, 5, 9)): pinta(B, Z(B, -w, y, -d, w, y + 1, d), "oroSol")              # cenefas de oro
pinta(B, Z(B, -8, 0, -7, 8, 1, 7), "marmol", -2)
caja(B, -2, 0, -8, 2, 5, -7, "oroSol"); caja(B, -2, 5, -6, 2, 10, -5, "oroSol")                        # la escalerita
x, y, z = B.xyz
pinta(B, Z(B, -2, 0, -8, 2, 10, -5) & (y % 2 == 0), None, -2)
for sx in (1, -1):                                                                                     # tableros negros con su punto de oro
    for (x0, y0, zz) in ((4, 1, -7), (3, 6, -5)):
        a = x0 if sx > 0 else -x0 - 3
        pinta(B, Z(B, a, y0, zz, a + 3, y0 + 3, zz + 1), "obsidiana"); pinta(B, Z(B, a + 1, y0 + 1, zz, a + 2, y0 + 2, zz + 1), "oroSol", 1)
pinta(B, Z(B, -2, 1, 6, 2, 4, 7), "obsidiana"); pinta(B, Z(B, -1, 2, 6, 1, 3, 7), "oroSol", 1)         # y uno atrás
pinta(B, Z(B, -2, 6, 4, 2, 9, 5), "obsidiana"); pinta(B, Z(B, -1, 7, 4, 1, 8, 5), "oroSol", 1)
caja(B, -7, 10, -6, 7, 11, 6, "oroSol", -1); pinta(B, Z(B, -7, 10, -6, 7, 11, 6) & ((x // 2) % 2 == 0), "obsidiana")   # el collar
C.cuerpo((0, 5, 0), B)

# ───────────── LA CABEZA: cara de piedra, tocado de oro escalonado, orejeras (y 10 … 30) ─────────────
H = lienzo(-12, 9, -10, 12, 31, 9, 21)
caja(H, -8, 10, -7, 8, 22, 6, "marmol", bisel=1)
caja(H, -1, 13, -9, 1, 17, -7, "marmol", 0)                                                            # la nariz
caja(H, -8, 19, -8, 8, 21, -7, "marmol", -1)                                                           # los párpados pesados: un alero de piedra
pon(H, Z(H, -1, 19, -8, 1, 20, -7), None)
caja(H, -9, 21, -8, 9, 24, 7, "oroSol")                                                                # el tocado: la banda…
pinta(H, Z(H, -9, 21, -8, 9, 22, 7), None, -2)
pinta(H, Z(H, -3, 21, -8, 3, 24, -7), "obsidiana"); pinta(H, Z(H, -1, 22, -8, 1, 23, -7), "crema")     # …con su tablero y su rombo
pinta(H, Z(H, -3, 21, 6, 3, 24, 7), "obsidiana"); pinta(H, Z(H, -1, 22, 6, 1, 23, 7), "crema")
caja(H, -7, 24, -6, 7, 26, 6, "oroSol", 1); caja(H, -5, 26, -4, 5, 28, 4, "oroSol"); caja(H, -3, 28, -2, 3, 29, 2, "oroSol", 1); caja(H, -1, 29, -1, 1, 30, 1, "oroSol", 2)
caja(H, 8, 13, -3, 10, 18, 2, "oroSol", par=True); pinta(H, ZZ(H, 9, 14, -2, 10, 17, 1), "obsidiana"); pinta(H, ZZ(H, 9, 15, -1, 10, 16, 0), "crema")   # orejeras
caja(H, 8, 10, -2, 10, 13, 1, "oroSol", -1, par=True)
pon(H, Z(H, 6, 24, -8, 10, 25, -5), "musgo"); pon(H, Z(H, 9, 21, -8, 10, 24, -6) | Z(H, 7, 23, -9, 9, 24, -8) | Z(H, 8, 22, -9, 9, 23, -8), "musgo", 1)   # la matita de musgo
dibujo(H, "frente", """
................
................
.n....n..n....n.
.nnnnnn..nnnnnn.
................
................
................
......3333......
................
""", 8, 19, {"n": ("negro", 0), "3": -3})
dibujo(H, "atras", """
.222222..222222.
.2....2..2....2.
.2.22.2..2.22.2.
.2....2..2....2.
.222222..222222.
................
....22222222....
""", -8, 20, {"2": -2})
C.cabeza((0, 11, 0), H)

O = lienzo(-8, 14, -8, 8, 20, -7, 31)
for s_ in (1, -1):
    x0 = 2 if s_ > 0 else -7
    pon(O, Z(O, x0, 15, -8, x0 + 5, 19, -7), "celeste")
    pon(O, Z(O, x0, 15, -8, x0 + 1, 16, -7) | Z(O, x0 + 4, 15, -8, x0 + 5, 16, -7), None)
    pon(O, Z(O, x0 + 1, 18, -8, x0 + 3, 19, -7) if s_ > 0 else Z(O, x0 + 2, 18, -8, x0 + 4, 19, -7), "negro")   # la pupila, medio tapada por el párpado: mirada dormilona
    pon(O, Z(O, x0 + 3, 16, -8, x0 + 4, 18, -7) if s_ > 0 else Z(O, x0 + 1, 16, -8, x0 + 2, 18, -7), "brillo")
C.ojos((0, 17, -7), O)

# ───────────── MANITAS de piedra sueltas: pulsera de oro, puntas de oro y el rombo celeste en la palma ─────────────
M = lienzo(10, 1, -4, 18, 13, 3, 41)
caja(M, 12, 2, -3, 17, 10, 1, "marmol", bisel=1); caja(M, 11, 6, -3, 12, 9, 0, "marmol", 1)            # la manopla y su pulgar
pinta(M, Z(M, 12, 2, -3, 17, 3, 1) | Z(M, 11, 6, -3, 12, 7, 0), "oroSol")                              # puntas de oro
pinta(M, Z(M, 14, 3, -3, 15, 5, 1), None, -3)                                                          # la rayita entre los dedos
caja(M, 12, 10, -3, 17, 12, 1, "oroSol", -1); pinta(M, Z(M, 12, 10, -3, 17, 11, 1) & ((M.xyz[0] % 2) == 0), "obsidiana")
pon(M, Z(M, 13, 6, -3, 16, 9, -2), None); pon(M, Z(M, 13, 6, -2, 16, 9, -1), "celeste"); pon(M, Z(M, 14, 7, -2, 15, 8, -1), "negro")   # el ojo de la palma: un cuadro celeste
C.brazos((11, 13, 0), M)

# ───────────── dos TABLILLAS que le dan vueltas a la cabeza ─────────────
T = lienzo(12, 17, -1, 17, 24, 1, 51)
caja(T, 12, 17, -1, 17, 24, 1, "oroSol", -1); pinta(T, Z(T, 13, 18, -1, 16, 23, 1), "obsidiana")
pinta(T, Z(T, 13, 19, -1, 16, 22, 1), "crema"); pinta(T, Z(T, 14, 20, -1, 15, 21, 1), "obsidiana")   # un cuadro con su punto
C.extra("TablillaD", "UpperTorso", (0, 20, 0), T, flota=dict(eje=(0, 1, 0), gira=1.1, sube=1.5, fase=0))
C.extra("TablillaI", "UpperTorso", (0, 20, 0), T, espejo=True, flota=dict(eje=(0, 1, 0), gira=1.1, sube=1.5, fase=3.14))

if __name__ == "__main__":
    C.exportar("sal")
