"""CriaAutomata, «Tuerca»: la cría del Autómata. Juguete de cuerda de cobre con verdín: un ojo de linterna enorme y otro chiquito, antena con foquito, un puño grandote y la llave que gira en la espalda."""
from cria import *

material("cobre", Material(["#351712", "#502612", "#6E3A16", "#8D531F", "#AB6F2B", "#C68C3C", "#DEAD57"], base=3, metal=.3, rugoso=.5, ruido=.3, filo=.9))
material("laton", Material(["#51300D", "#774A12", "#9C671A", "#BE8626", "#D6A136", "#E8BE52"], base=3, metal=.22, rugoso=.6, ruido=.2, filo=.5))
material("verdin", Material(["#0C3431", "#134A45", "#1C6358", "#2A7D6C", "#3F9A82", "#5FB699", "#8CD1B3"], base=3, rugoso=.9, ruido=.3, filo=.6))
material("gris", Material(["#1F2422", "#2D3430", "#3E4741", "#515B52", "#667164", "#7D8878", "#959F8C", "#AEB7A1"], base=4, ruido=.3))
material("negro", Material(["#090B0F", "#12161C", "#1E242C"], base=1, ruido=0, filo=0))
material("verde", Material(["#26400F", "#3A5C15", "#50781B", "#689722", "#86B52F", "#AAD046"], base=3, ruido=.3, filo=.6))
material("brillo", Material(["#FFE9B0", "#FFF3C0", "#FFFBE6"], base=1, ruido=0, filo=0))
material("ambar", Material(luz="#FFB629", derrame=1, fuerza=.3))
material("celeste", Material(luz="#7FE3FF", derrame=1, fuerza=.2))
f, a = "frente", "atras"


def pinta(c, lado, M, mat, tono=0, h=0):
    i, _ = c.donde(lado, M, h); c.L.m[i], c.L.t[i] = NUM[mat], tono


def verdin(L, semilla, lleno=.3, celda=4.5):
    """Manchas grandes de cardenillo sobre el cobre."""
    r = ruido3(L.m.shape, celda, semilla)
    L.m[(L.m == NUM["cobre"]) & (r > np.quantile(r, 1 - lleno))] = NUM["verdin"]


C = Cria("CriaAutomata")

# ───────── cuerpo: barrilito de cobre con aros y el engrane del pecho ─────────
L = Lienzo(22, 16, 20, (-11, 1, -10), semilla=41)
B = (4, 3, 4, 18, 13, 16)                                      # x −7…7, y 4…14, z −6…6
b = L.caja(*B, "cobre"); L.bisel(B, 3, ejes="y")
verdin(L, 3)
for v in (1, 8):                                               # aros
    for lado in (f, a, "der", "izq"): pinta(b, lado, rect(b.hoja(lado), 0, v, 14, 1), "laton", -1, 0)
    aro = (L.m[:, 12 - v, :] == NUM["laton"]); L.m[:, 12 - v, :][(L.m[:, 12 - v, :] > 0) & ~aro] = NUM["laton"]; L.t[:, 12 - v, :] = -1
G = letras("#.##.#\n.####.\n##..##\n##..##\n.####.\n#.##.#")
pinta(b, f, pegar(b.hoja(f), G, 4, 2), "laton", 1, 1); pinta(b, f, rect(b.hoja(f), 6, 4, 2, 2), "ambar", 0, 0); pinta(b, f, rect(b.hoja(f), 4, 2, 6, 6) & ~pegar(b.hoja(f), G, 4, 2) & ~rect(b.hoja(f), 6, 4, 2, 2), "cobre", -2, 0)
L.caja(10, 6, 16, 12, 8, 18, "laton", -1)                      # de aquí sale la llave
C.cuerpo((0, 5, 0), L)

# ───────── cabeza: caja de cobre con tapa de piedra ─────────
H = Lienzo(26, 20, 24, (-13, 11, -12), semilla=42)
HB = (4, 1, 5, 22, 15, 19)                                     # x −9…9, y 12…26, z −7…7
h = H.caja(*HB, "cobre"); H.bisel(HB, 1)
verdin(H, 8, .28)
TB = (3, 14, 4, 23, 16, 20)
t = H.caja(*TB, "gris"); H.bisel(TB, 1, ejes="y")
t.musgo("atras", 11, 19, 0, 6, mat="verde", grueso=1); t.tapete("arriba", 0, 0, 9, 7, lleno=.8, mat="verde", grueso=1)
# el ojo grande (el de su derecha): marco de latón; dentro, el cristal oscuro con el ojo cerrado
EU, EV = 1, 2
W, Hh = h.tam(f); pinta(h, f, rect(h.hoja(f), 1, 1, W - 2, Hh - 2), "cobre", 0, 0)
pinta(h, f, pegar(h.hoja(f), letras("######\n.#####\n...###\n....##\n....##\n.....#"), W - 7, 2), "verdin", 0, 0)
h.alzar(f, marco(h.hoja(f), EU, EV, 8, 8, 1), 1, "laton")
pinta(h, f, rect(h.hoja(f), EU + 1, EV + 1, 6, 6), "negro", 0, 0)
pinta(h, f, pegar(h.hoja(f), letras("......\n......\n.####.\n#....#\n......\n......"), EU + 1, EV + 1), "laton", -1, 0)
# el ojo chiquito: una placa remachada con una lucecita
pinta(h, f, rect(h.hoja(f), 11, 4, 5, 5), "laton", -1, 1); pinta(h, f, rect(h.hoja(f), 12, 5, 3, 3), "negro", 0, 1); pinta(h, f, rect(h.hoja(f), 13, 6, 1, 1), "celeste", 0, 1)
# boca de rejilla
pinta(h, f, rect(h.hoja(f), 6, 11, 7, 2), "negro", 0, 0)
for u in (8, 10): pinta(h, f, rect(h.hoja(f), u, 11, 1, 2), "laton", 0, 0)
# nuca: tapa con rejillas
pinta(h, a, marco(h.hoja(a), 4, 4, 10, 8, 1), "laton", -1, 0)
for v in (6, 8): pinta(h, a, rect(h.hoja(a), 6, v, 6, 1), "negro", 0, 0)
C.cabeza((0, 14, 0), H)

O = Lienzo(26, 20, 4, (-13, 11, -9), semilla=43)
x0, y1 = 22 - (EU + 1) - 6, 15 - (EV + 1)
O.caja(x0, y1 - 6, 1, x0 + 6, y1, 3, "ambar")
O.caja(x0 + 2, y1 - 4, 1, x0 + 4, y1 - 2, 3, "negro")
O.caja(x0 + 3, y1 - 2, 1, x0 + 5, y1 - 1, 3, "brillo")
C.ojos((0, 21, -7), O)

# ───────── antena con foquito ─────────
N = Lienzo(8, 10, 8, (-9, 26, -4), semilla=44)
N.caja(3, 0, 3, 5, 4, 5, "gris", -2); N.caja(2, 0, 2, 6, 1, 6, "laton")
N.caja(2, 4, 2, 6, 7, 6, "ambar"); N.bisel((2, 4, 2, 6, 7, 6), 1, ejes="y"); N.caja(2, 3, 2, 6, 4, 6, "laton", -1)
C.extra("Antena", "Head", (-5, 27, 0), N, cuelga=dict(punta=(0, 7, 0), tope=35, dura=40))

# ───────── brazo derecho: el puño grandote ─────────
A = Lienzo(14, 16, 14, (5, 0, -7), semilla=45)
A.caja(2, 9, 5, 6, 12, 9, "gris", -1)
FB = (4, 2, 2, 13, 10, 12)
p = A.caja(*FB, "cobre"); A.bisel(FB, 1)
verdin(A, 5, .25)
for lado in (f, a, "der", "izq"): pinta(p, lado, rect(p.hoja(lado), 0, 2, 10, 2), "laton", 0, 0)
for u in (3, 6): p.tono(f, rect(p.hoja(f), u, 4, 1, 4), -3)
pinta(p, "der", marco(p.hoja("der"), 3, 4, 4, 3, 1), "laton", 1, 0)
C.brazo("D", (8, 12, 0), A)

# ───────── brazo izquierdo: una manita ─────────
E = Lienzo(8, 14, 8, (-12, 1, -4), semilla=46)
E.caja(3, 4, 3, 5, 12, 5, "gris", -1); E.caja(2, 9, 2, 6, 11, 6, "laton")
E.caja(1, 1, 2, 6, 5, 6, "laton"); E.caja(3, 1, 2, 4, 3, 6, None)
C.brazo("I", (-8, 12, 0), E)

# ───────── la llave de cuerda ─────────
K = Lienzo(16, 10, 10, (-8, 4, 6), semilla=47)
K.caja(7, 4, 0, 9, 6, 7, "gris", -1)
LL = letras("""
.#####..#####.
##...####...##
#.....##.....#
#.....##.....#
##...####...##
.#####..#####.""")
for vv, uu in zip(*np.nonzero(LL)): K.m[1 + uu, 7 - vv, 6:8] = NUM["laton"]
C.extra("Llave", "UpperTorso", (0, 9, 11), K, flota=dict(eje=(0, 0, 1), gira=2.2, sube=0))

# ───────── pies ─────────
P = Lienzo(10, 8, 14, (0, 0, -9), semilla=48)
PP = (1, 0, 2, 8, 5, 12)
q = P.caja(*PP, "gris"); P.bisel(PP, 1, ejes="y")
P.caja(1, 0, 1, 8, 2, 4, "laton"); P.caja(1, 3, 2, 8, 5, 12, "cobre"); P.bisel((1, 3, 2, 8, 5, 12), 1, ejes="y")
C.pies((4.5, 4, 0), P)

if __name__ == "__main__":
    C.exportar("sal")
