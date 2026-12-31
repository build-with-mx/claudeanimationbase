"""CriaFenix, «Polluelo de Ceniza»: la cría del Fénix. Un pollito redondo de fuego: rojo vino abajo, naranja en las puntas, pico de oro y una llamita en el copete."""
from cria import *

material("pluma", Material(["#2C0710", "#4A0B16", "#6E101B", "#93161D", "#B8211F", "#D63A1F", "#EC5A1E", "#F98322", "#FFAA2C", "#FFC83E", "#FFE27A"], base=4, rugoso=.8, ruido=.25, filo=.5))
material("ceniza", Material(["#1B1619", "#292226", "#393034", "#4B4043", "#5F5354", "#756866", "#8C7F7A"], base=3, ruido=.3, filo=.6))
material("dorado", Material(["#663B0C", "#8A5613", "#AC721C", "#C98F2A", "#DFAC41", "#EEC966", "#F9E29A"], base=3, metal=.2, rugoso=.5, ruido=.15, filo=.4))
material("pupila", Material(["#12040A", "#1E0710", "#2C0A16"], base=1, ruido=0, filo=0))
material("brillo", Material(["#FFE9B0", "#FFF3C0", "#FFFBE6", "#FFFFFF"], base=2, ruido=0, filo=0))
material("fuego", Material(luz="#FF7A14", derrame=1, fuerza=.35))
P = NUM["pluma"]


def zonas(L, cortes):
    """Las plumas cambian de tono por franjas anchas: cortes = [(desde qué fila y, tono), …]."""
    y = np.arange(L.m.shape[1])[None, :, None]
    t = np.zeros_like(y, float)
    for y0, d in cortes: t = np.where(y >= y0, d, t)
    L.t[...] = np.where(L.m == P, L.t + t, L.t)


def dibujo(L, texto, x0, y1, z0, grueso, mats):
    """Dibujo visto de frente (renglones de letras) hecho losa. x0 = columna de la IZQUIERDA de quien mira; y1 = fila de arriba; z0 = número o función de la fila."""
    r = texto.strip("\n").split("\n")
    for v, fila in enumerate(r):
        z = int(z0(len(r) - 1 - v)) if callable(z0) else z0
        for u, c in enumerate(fila):
            if c in mats:
                m, t = mats[c]; x = x0 - u
                L.m[x, y1 - v, z:z + grueso] = NUM[m]; L.t[x, y1 - v, z:z + grueso] = t


PL = {"v": ("pluma", -1), "r": ("pluma", 0), "o": ("pluma", 2), "n": ("pluma", 3), "a": ("pluma", 5), "F": ("fuego", 0)}


def bolita(L, c, r, p=2.5, corte=None, mat="pluma", tono=0):
    """Bola achatada de esquinas redondas (ni esfera ni caja). c y r en cubitos de la rejilla; corte = z desde donde existe (cara plana al frente)."""
    x, y, z = L.rejilla(1)
    si = (np.abs(x - c[0]) / r[0]) ** p + (np.abs(y - c[1]) / r[1]) ** p + (np.abs(z - c[2]) / r[2]) ** p <= 1
    si = si & (np.abs(x - c[0]) < r[0] - 1.5) & (np.abs(z - c[2]) < r[2] - 1.5) & (y - c[1] < r[1] - 1)   # sin puntitas: caras planas
    if corte is not None: si = si & (z >= corte)
    return L.forma(si, mat, tono)


C = Cria("CriaFenix")
f, a = "frente", "atras"

# ───────── cuerpo: bolita con el rombo de oro del jefe ─────────
L = Lienzo(22, 17, 22, (-11, -1, -11), semilla=21)             # centro del lienzo: x 11, z 11
b = bolita(L, (11, 8.5, 11), (8.5, 7, 8.5), corte=5, mat="ceniza")             # y 1.5…13.5; cara plana en z −6
zonas(L, [(0, -1)])
W, Hh = b.tam(f)
v, u = np.mgrid[0:Hh, 0:W]; du, dv = np.abs(u - (W - 1) / 2), np.abs(v - (Hh - 1) / 2)
dv = np.abs(v - Hh // 2); d = du + dv                         # rombo de una sola fila ancha: no se confunde con otra cosa
i, _ = b.donde(f, d <= 3.5, 0); L.m[i], L.t[i] = NUM["dorado"], 1
b.tono(f, (d <= 4.5) & (d > 3.5), -2)
C.cuerpo((0, 3, 0), L)

# ───────── cabezota ─────────
H = Lienzo(30, 24, 30, (-15, 8, -15), semilla=22)
h = bolita(H, (15, 10.5, 16), (11.5, 8.5, 11.5), corte=7)         # x −10.5…10.5, y 11…27, cara plana en z −8
zonas(H, [(0, -1), (7, 0), (16, 1)])
W, Hh = h.tam(f)
cara = letras("""
......................
......................
......................
......................
......................
....#####....#####....
...#######..#######...
...################...
...################...
...################...
...################...
...################...
....##############....
......##########......
......................""")
h.tono(f, cara[:Hh, :W], 3)
EV = 7
for u in (5, 13):                                              # debajo de la placa, el ojo cerrado
    h.tono(f, pegar(h.hoja(f), letras("""
....
....
#..#
.##.
...."""), u, EV), -7)
    pass   # chapitas
# el pico de arriba
H.caja(13, 6, 3, 17, 9, 8, "dorado", 1); H.caja(14, 6, 1, 16, 8, 3, "dorado", 0)
C.cabeza((0, 12, 0), H)

O = Lienzo(30, 24, 4, (-15, 8, -10), semilla=23)
for u in (5, 13):
    x0, y1 = h.c[3] - u - 4, h.c[4] - EV
    O.caja(x0, y1 - 5, 1, x0 + 4, y1, 3, "pupila")
    O.caja(x0 + 2, y1 - 3, 1, x0 + 4, y1 - 1, 3, "brillo")
    O.caja(x0, y1 - 5, 1, x0 + 1, y1 - 4, 3, "brillo", -2)
C.ojos((0, 16.5, -8), O)

Q = Lienzo(8, 5, 8, (-4, 12, -13), semilla=24)                 # el pico de abajo
Q.caja(2, 1, 3, 6, 3, 7, "dorado", -2); Q.caja(3, 1, 2, 5, 2, 3, "dorado", -2)
C.quijada((0, 14.5, -8), Q)

# ───────── copete: un mechón de llama ─────────
K = Lienzo(14, 12, 12, (-7, 23, -4), semilla=25)
dibujo(K, """
......F.....
.....FF.....
....FFa.....
....aaan....
...naann....
...nnnoo.n..
..nnooooon..
..ooorrroo..
...orrrro...
....rrrr....""", 12, 10, lambda k: 3 + k * .45, 3, PL)
dibujo(K, """
...n....
..nno...
..ooo.o.
.oorroo.
..orrr..
...rr...""", 11, 6, lambda k: 6 + k * .5, 2, PL)
C.extra("Copete", "Head", (0, 25, 1), K, cuelga=dict(punta=(0, 8, 3), tope=30, dura=55))

# ───────── alitas ─────────
A = Lienzo(14, 12, 8, (4, 3, -3), semilla=26)
A.caja(1, 7, 2, 10, 10, 5, "pluma", -1); A.caja(1, 5, 2, 9, 7, 5, "pluma", 0); A.caja(1, 3, 2, 7, 5, 5, "pluma", 1)
A.caja(8, 7, 2, 11, 9, 5, "pluma", 3); A.caja(7, 5, 2, 10, 7, 5, "pluma", 3); A.caja(5, 3, 2, 8, 5, 5, "pluma", 3)
A.caja(10, 7, 2, 12, 8, 5, "pluma", 5); A.caja(9, 5, 2, 11, 6, 5, "pluma", 5); A.caja(7, 3, 2, 9, 4, 5, "pluma", 5)
C.alas((6, 12, 1), A)

# ───────── colita: abanico de tres plumas con el ojo ardiendo, como las del jefe ─────────
T = Lienzo(20, 20, 16, (-10, 4, 3), semilla=27)
dibujo(T, """
........aa........
.......aFFa.......
aa.....aFFa.....aa
FFa....naan....aFF
FFa.....nn.....aFF
aan.....nn.....naa
.nn.....nn.....nn.
..nn....oo....nn..
...oo...oo...oo...
....oo..oo..oo....
.....oo.rr.oo.....
......rrrrrr......
.......vvvv.......""", 18, 14, lambda k: 1 + k * .75, 3, PL)
C.cola(1, (0, 7, 5), T)

# ───────── patitas de oro ─────────
F = Lienzo(9, 6, 12, (0, 0, -7), semilla=28)
F.caja(3, 0, 5, 6, 4, 8, "dorado", -2)
F.caja(2, 0, 2, 7, 2, 8, "dorado", -1)
for x in (1, 6): F.caja(x, 0, 1, x + 2, 1, 3, "dorado", 0)
F.caja(3, 0, 0, 6, 2, 3, "dorado", 0)
C.pies((4, 3, 0), F)

if __name__ == "__main__":
    C.exportar("sal")
