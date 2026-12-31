"""CriaGuerra, «Guerrerito»: la cría del Señor de la Guerra. Casi todo él es un casco violeta que le queda enorme; debajo asoman las botas, un escudito y una espadita."""
from cria import *

material("obsidiana", Material(["#0F0B1A", "#191329", "#241B3B", "#31264F", "#423468", "#54437E", "#665494", "#7A68AA", "#9482C0"], base=4, metal=.15, rugoso=.52, ruido=.3, filo=1.0))
material("dorado", Material(["#4D2C08", "#74490E", "#9A6A17", "#BB8A22", "#D3A534", "#E2BA4C", "#EDCB68", "#F4DA84"], base=4, metal=.2, rugoso=.5, ruido=.2, filo=.7))
material("laca", Material(["#3A070C", "#5C0C12", "#821218", "#A51A1C", "#C22A22", "#D63A26"], base=3, metal=.1, rugoso=.5, ruido=.25, filo=.7))
material("hierro", Material(["#1F242F", "#2D3442", "#3F4859", "#566175", "#74819A", "#8F9CB4", "#AAB5C8"], base=4, metal=.25, rugoso=.5, ruido=.2, filo=1.0))
material("sombra", Material(["#07060D", "#0C0915", "#120E1F"], base=1, ruido=0, filo=0))
material("chispa", Material(luz="#FFE08A", derrame=0, fuerza=.2))
material("parpado", Material(["#B23A0C", "#E0601E", "#F08A3A"], base=1, ruido=0, filo=0))
material("ascua", Material(luz="#FF6A14", derrame=1, fuerza=.35))
f, a = "frente", "atras"


def pinta(c, lado, M, mat, tono=0, h=0):
    i, _ = c.donde(lado, M, h); c.L.m[i], c.L.t[i] = NUM[mat], tono


C = Cria("CriaGuerra")

# ───────── cuerpecito (casi no se ve) ─────────
L = Lienzo(18, 12, 16, (-9, 1, -8), semilla=31)
B = (3, 3, 3, 15, 10, 13)                                      # x −6…6, y 4…11, z −5…5
b = L.caja(*B, "obsidiana"); L.bisel(B, 1)
L.caja(2, 3, 2, 16, 5, 14, "dorado")                           # cinturón
b.alzar(f, rect(b.hoja(f), 4, 0, 4, 7), 1, "laca")             # el faldón rojo
C.cuerpo((0, 5, 0), L)

# ───────── el casco ─────────
H = Lienzo(30, 27, 28, (-15, 4, -14), semilla=32)
HB = (4, 3, 4, 26, 22, 24)                                     # x −11…11, y 7…26, z −10…10
h = H.caja(*HB, "obsidiana"); H.bisel(HB, 2, ejes="y")
X, Y, Z = np.ogrid[0:30, 0:27, 0:28]                           # la copa redonda
dx, dz, dy = np.minimum(X - 4, 25 - X), np.minimum(Z - 4, 23 - Z), 21 - Y
e2 = lambda q: q // 2 * 2
H.m[(Y >= 3) & (Y < 22) & ((e2(dx) + e2(dy) < 4) | (e2(dz) + e2(dy) < 4) | (e2(dx) + e2(dz) + e2(dy) < 6))] = AIRE
# el ala de oro, abajo, un cubito salida
H.caja(3, 3, 3, 27, 5, 25, "dorado"); H.bisel((3, 3, 3, 27, 5, 25), 2, ejes="y")
# la rendija: marco de oro, fondo oscuro, y el ojo cerrado pintado
VU, VV = 3, 7
ab = pegar(h.hoja(f), letras("""
####........####
######....######
################
################
################
################
.##############."""), VU, VV)
caja_v = rect(h.hoja(f), VU, VV, 16, 7); caja_v[VV + 6, VU] = caja_v[VV + 6, VU + 15] = False
mar = (np.roll(caja_v, 1, 0) | np.roll(caja_v, -1, 0) | np.roll(caja_v, 1, 1) | np.roll(caja_v, -1, 1)) & ~caja_v
h.alzar(f, mar, 1, "dorado"); h.alzar(f, caja_v & ~ab, 1, "obsidiana", 1)      # marco por fuera; el ceño, del mismo casco
h.hundir(f, ab, 2); pinta(h, f, ab, "sombra", 0, -2)
OJ = letras(".###.\n#####\n#####\n#####\n.###.")
EU, EV = (4, 13), VV + 1
for u in EU: pinta(h, f, pegar(h.hoja(f), letras(".....\n.....\n#...#\n.###.\n....."), u, EV) & ab, "parpado", 0, -2)
# costados: botón de oro
for lado in ("der", "izq"):
    M = rect(h.hoja(lado), 8, 9, 4, 4); h.alzar(lado, M, 1, "dorado"); pinta(h, lado, rect(h.hoja(lado), 9, 10, 2, 2), "laca", 0, 1)
# nuca: el rombo del escudo del jefe
Wa, Ha = h.tam(a); v, u = np.mgrid[0:Ha, 0:Wa]; d = np.abs(u - (Wa - 1) / 2) + np.abs(v - 10)
pinta(h, a, (d <= 4.5), "dorado", 0); pinta(h, a, (d <= 3.5), "laca", 0)
# cresta de oro en la copa, donde nace el penacho
H.caja(13, 21, 7, 17, 23, 22, "dorado")
C.cabeza((0, 8, 0), H)

O = Lienzo(30, 27, 4, (-15, 4, -10), semilla=33)
for u in EU:
    for vv, uu in zip(*np.nonzero(OJ)):
        if not ab[EV + vv, u + uu]: continue                   # el ceño le tapa la esquina de adentro: mirada de bravucón
        x, y = 26 - 1 - (u + uu), 22 - 1 - (EV + vv); O.caja(x, y, 1, x + 1, y + 1, 3, "chispa" if (vv in (1, 2) and uu in (1, 2)) else "ascua")
C.ojos((0, 15.5, -8), O)

# ───────── penacho rojo ─────────
K = Lienzo(8, 14, 22, (-4, 21, -8), semilla=34)
y, z = np.ogrid[0:14, 0:22]
perfil = (y >= 2) & (z >= 2) & (z < 20) & (y < 5 + 6 * np.sin(np.clip((z - 1) / 17, 0, 1) * np.pi) ** .6) | (z >= 16) & (z < 20) & (y >= 0) & (y < 6)
K.m[2:6, :, :] = np.where(perfil, NUM["laca"], 0)[None]
K.t[2:6] = np.where(y > 7, 2, np.where(y > 4, 1, -1))[None]
K.m[1, :, :] = np.where(perfil & (y >= 5) & (y < 5 + 6 * np.sin(np.clip((z - 1) / 17, 0, 1) * np.pi) ** .6 - 2) & (z < 16), NUM["laca"], 0); K.m[6, :, :] = K.m[1, :, :]; K.t[1] = K.t[6] = 1
C.extra("Penacho", "Head", (0, 26, 1), K, cuelga=dict(punta=(0, 7, 5), tope=22, dura=70))

# ───────── brazo derecho: puño y espadita ─────────
A = Lienzo(14, 26, 10, (8, 0, -5), semilla=35)
A.caja(1, 6, 3, 6, 10, 7, "obsidiana")                         # bracito
A.caja(4, 3, 2, 9, 8, 8, "dorado", -1)                         # puño
A.caja(5, 1, 4, 8, 3, 6, "dorado", 1)                          # pomo
A.caja(3, 8, 3, 10, 10, 7, "dorado", 1)                        # guarda
e = A.caja(4, 10, 4, 9, 22, 6, "hierro", 1); A.caja(5, 10, 4, 8, 21, 6, "obsidiana", -2)
A.caja(5, 22, 4, 8, 23, 6, "hierro", 1); A.caja(6, 23, 4, 7, 24, 6, "hierro", 2)
for y0 in (12, 15, 18): A.caja(6, y0, 3, 7, y0 + 2, 7, "ascua")
C.brazo("D", (10, 9, 0), A)

# ───────── brazo izquierdo: puño y escudo ─────────
E = Lienzo(16, 18, 12, (-20, 0, -9), semilla=36)
E.caja(8, 6, 6, 13, 10, 10, "obsidiana")                       # bracito
E.caja(5, 3, 5, 10, 8, 11, "dorado", -1)                       # puño
SB = (1, 1, 2, 11, 14, 5)
s = E.caja(*SB, "laca"); E.bisel(SB, 1, ejes="z")
for lado in (f, a): pinta(s, lado, marco(s.hoja(lado), 0, 0, 10, 13, 1), "dorado", 0)
G = letras("""
........
#......#
##....##
.##..##.
..####..
#..##..#
##....##
.##..##.
..####..
...##...
........""")
pinta(s, f, pegar(s.hoja(f), G, 1, 1), "dorado", 1)
C.brazo("I", (-10, 9, 0), E)

# ───────── botas ─────────
P = Lienzo(11, 9, 15, (1, 0, -9), semilla=37)
PP = (1, 0, 2, 9, 6, 13)
q = P.caja(*PP, "obsidiana"); P.bisel(PP, 1, ejes="y")
P.caja(1, 0, 1, 9, 3, 4, "dorado"); P.caja(0, 0, 2, 10, 3, 4, "dorado")
C.pies((5, 5, 0), P)

if __name__ == "__main__":
    C.exportar("sal")
