"""CriaPiedra, «Guardiancito»: la cría del Guardián de cubos. Un cubo de piedra clara con un solo ojo dorado, esquinas de oro, fleco de musgo y un brote."""
from cria import *

PIEDRA = ["#2B1A0C", "#452D17", "#634727", "#82633B", "#9C7C4F", "#B3925F", "#C4A46E", "#D3B680", "#E4CC9A", "#F7E8BF"]
material("roca", Material(PIEDRA, base=5, ruido=.3))
material("hueco", Material(["#1E120A", "#2B1A0C", "#3A2412", "#4B2F18"], base=1, ruido=0))
material("dorado", Material(["#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C"], base=3, metal=.2, rugoso=.5, ruido=.2, filo=.7))
material("verde", Material(["#26400F", "#3A5C15", "#50781B", "#689722", "#86B52F", "#AAD046", "#CDE872"], base=3, ruido=.3, filo=.6))
material("turq", Material(luz="#17F2D4", derrame=1, fuerza=.32))
material("ambar", Material(luz="#FFB52E", derrame=1, fuerza=.3))
material("pupila", Material(["#2A1304", "#3D1D06", "#55290A"], base=1, ruido=0, filo=0))
material("brillo", Material(["#FFF3C0", "#FFFBE6", "#FFFFFF"], base=1, ruido=0, filo=0))
ROCA = ("roca",)
r0 = np.random.default_rng(7)

C = Cria("CriaPiedra")
AN, AL, FO = 24, 24, 20          # el cubo: ancho, alto, fondo
Y0 = 4                           # donde empieza el cubo (encima de los pies)
MG = 4


def fleco(b, lado, largos, u0=0):
    """Musgo que cuelga: `largos` = cuántos cubitos baja en cada columna."""
    M = b.hoja(lado)
    for i, l in enumerate(largos):
        if l: M[0:l, u0 + i] = True
    b.mata(lado, M, r0, "verde", 1)
    S = np.zeros_like(M); S[1:] = M[:-1]; b.tono(lado, S & ~M, -1.5)


def esquinas(L, B, n=6, paso=2, mat="dorado"):
    """Cantoneras de oro macizas y escalonadas en las ocho esquinas de la caja: una capa por fuera y la piel de abajo."""
    X, Y, Z = np.ogrid[0:L.m.shape[0], 0:L.m.shape[1], 0:L.m.shape[2]]
    for sx in (0, 1):
        for sy in (0, 1):
            for sz in (0, 1):
                d = np.stack(np.broadcast_arrays(*[(B[e + 3] - 1 - q) if s else (q - B[e]) for e, (q, s) in enumerate(zip((X, Y, Z), (sx, sy, sz)))]))
                o = np.sort(d, 0); esc = lambda v: np.maximum(v, 0) // paso * paso
                si = (o[0] >= -1) & (o[0] <= 0) & (esc(o[1] + 1) + esc(o[2] + 1) < n) & (o.sum(0) > -2)
                L.m[si] = NUM[mat]; L.t[si] = np.where(o[0] < 0, 0, -1)[si]


# ───────── el cubo: cuerpo y cabeza son lo mismo ─────────
L = Lienzo(AN + 2 * MG, AL + 2 * MG, FO + 2 * MG, (-AN / 2 - MG, Y0 - MG, -FO / 2 - MG), semilla=11)
B = (MG, MG, MG, MG + AN, MG + AL, MG + FO)
b = L.caja(*B, "roca"); L.bisel(B, 1)
esquinas(L, B, 6)

f = "frente"
# el ojo: marco de oro alzado; dentro, el ojo cerrado (lo tapa la placa de C.ojos cuando está abierto)
EU, EV, EN = 7, 9, 10                                           # esquina y lado del marco
b.tono(f, marco(b.hoja(f), EU - 1, EV - 1, EN + 2, EN + 2, 1), -2)
b.alzar(f, marco(b.hoja(f), EU, EV, EN, EN, 1), 1, "dorado")
dentro = rect(b.hoja(f), EU + 1, EV + 1, EN - 2, EN - 2)
b.tono(f, dentro, 2)
cerrado = letras("""
........
........
........
..####..
.##..##.
##....##
........
........""")
i, _ = b.donde(f, pegar(b.hoja(f), cerrado, EU + 1, EV + 1), 0); L.m[i], L.t[i] = NUM["hueco"], 0
# mejillas: dos grecas turquesa en espejo
M = b.hoja(f); rect(M, 1, 16, 4, 2); rect(M, AN - 5, 16, 4, 2)
b.grabar(f, M, "turq", 1, sobre=ROCA)
# boquita
b.tono(f, rect(b.hoja(f), 11, 21, 2, 1), -5)
fleco(b, f, [0] * 4 + [2, 3, 3, 5, 6, 4, 4, 2, 3, 3, 5, 6, 4, 2, 3, 2] + [0] * 4)

# espalda: la greca grande del jefe y musgo
a = "atras"
b.hundir(a, rect(b.hoja(a), 5, 6, 14, 14), 1)
M = b.hoja(a); pegar(M, espiral(hoja(10, 10), 0, 0, 10, 2), 7, 8)
b.grabar(a, M, "turq", 1, sobre=ROCA)
fleco(b, a, [0] * 4 + [2, 3, 5, 6, 4, 4, 2, 0, 0, 0, 0, 0, 2, 3, 3, 2] + [0] * 4)
# costados: cuadros
for lado in ("der", "izq"):
    M = b.hoja(lado); marco(M, 6, 9, 8, 8, 2); rect(M, 9, 12, 2, 2)
    b.grabar(lado, M, "turq", 1, sobre=ROCA)
# la tapa: musgo alrededor del brote
M = rect(b.hoja("arriba"), 8, 6, 8, 8); M[6, 8] = M[13, 15] = False
b.mata("arriba", M & (r0.random(M.shape) < .85), r0, "verde", 1)
fleco(b, "der", [0] * 6 + [2, 3, 4, 2, 2] + [0] * 9)
C.cuerpo((0, Y0, 0), L)

# ───────── el ojo abierto ─────────
O = Lienzo(AN + 2 * MG, AL + 2 * MG, 4, (-AN / 2 - MG, Y0 - MG, -FO / 2 - 2), semilla=3)
x0, y1 = MG + AN - (EU + 1) - 8, MG + AL - (EV + 1)             # esquina del hueco en la rejilla
O.caja(x0, y1 - 8, 1, x0 + 8, y1, 3, "ambar")
O.caja(x0 + 2, y1 - 6, 1, x0 + 6, y1 - 2, 3, "pupila")
O.caja(x0 + 5, y1 - 3, 1, x0 + 7, y1 - 1, 3, "brillo")
C.ojos((0, Y0 + AL - EV - EN / 2, -FO / 2), O)

# ───────── puñitos ─────────
A = Lienzo(12, 14, 14, (9, 1, -7), semilla=4)
PB = (2, 2, 2, 10, 12, 12)
p = A.caja(*PB, "roca"); A.bisel(PB, 1)
A.caja(2, 8, 2, 10, 10, 12, "dorado"); A.bisel(PB, 1)
p.grabar("der", marco(p.hoja("der"), 3, 5, 4, 4, 1), "turq", 1, sobre=ROCA)
for u in (2, 5): p.tono("frente", rect(p.hoja("frente"), u, 5, 1, 4), -3)   # deditos
C.brazos((12, 12, 0), A)

# ───────── pies ─────────
P = Lienzo(13, 8, 18, (0, 0, -14), semilla=5)
PP = (2, 0, 2, 11, 5, 16)
q = P.caja(*PP, "roca"); P.bisel(PP, 1, ejes="y")
P.caja(2, 0, 1, 11, 2, 4, "dorado"); P.caja(1, 0, 2, 12, 2, 4, "dorado")
C.pies((6.5, 4, 0), P)

# ───────── el brote ─────────
R = Lienzo(16, 10, 8, (-8, Y0 + AL - 1, -4), semilla=6)
R.caja(7, 0, 3, 9, 4, 5, "verde", -1)
R.caja(8, 3, 3, 12, 5, 5, "verde", 0); R.caja(10, 4, 2, 14, 6, 6, "verde", 1); R.caja(12, 6, 3, 15, 7, 5, "verde", 2)
R.caja(4, 3, 3, 8, 5, 5, "verde", 0); R.caja(2, 4, 2, 6, 6, 6, "verde", 1)
C.extra("Brote", "UpperTorso", (0, Y0 + AL, 0), R, cuelga=dict(punta=(0, 7, 0), tope=40, dura=45))

if __name__ == "__main__":
    C.exportar("sal")
