"""El Atrio del Cielo Olvidado: la arena del Dios Olvidado (plaza que flota en el cielo, mármol, obsidiana y oro)
y su entrada en el refugio (la Puerta de los Ocho Sellos). Un modelo: `Atrio`.

Uso: atrio.py [carpeta] [Pieza,Pieza…]      (sin argumentos escribe sal/Atrio.glb/.json con todo)
Con lista de piezas escribe en sal/Atrio_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.
Aquí las medidas de cada pieza se escriben en studs (`B`, `E`, `AB`, `R`); cada lienzo trae su tamaño de cubito (`k`: 2 = 1/4 de stud).
El relieve se pinta; sólo se esculpe lo que cambia la silueta. Herramientas de ruinas.py, fundicion.py y nido.py."""
import sys
import math
from fundicion import *
import nido as ND

# ───────────── materiales: mármol claro y cálido, obsidiana azul, oro viejo; luz sólo de sol y celeste ─────────────
material("marmolA", Material(["#3B3640", "#575056", "#70686A", "#89807C", "#A0978C", "#B3AB9D", "#C5BEAE", "#D5CFBF", "#E4DFD1", "#EFEBDF"], 6, 0.0, 0.9, 0.6, 1.0))
material("obsA", Material(["#0B0C16", "#141626", "#1F2238", "#2D3150", "#3C4268", "#4F5682", "#69709C", "#8A92BC", "#B4BCDE"], 3, 0.06, 0.55, 0.5, 1.2))
material("oroA", Material(["#4A2405", "#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C", "#FFF6C2"], 4, 0.16, 0.55, 0.5, 1.1))
material("nocheA", Material(["#141B2C", "#1E2840", "#2A3654", "#384668", "#48587C", "#5B6C90", "#7182A4", "#8B9BB8", "#A9B6CC"], 4, 0.03, 0.8, 0.7, 1.0))
material("rocaC", Material(["#1E2538", "#2B354C", "#3B4762", "#4E5C79", "#647390", "#7E8DA8", "#9CA9C0", "#BCC6D8", "#DCE2EC"], 4, 0, 0.95, 0.7, 0.9))
material("nubeO", Material(["#8E6A52", "#AC8662", "#C8A276", "#DDBB8C", "#ECD2A6", "#F6E4C2", "#FCF2DE", "#FFFAF0"], 4, 0, 1.0, 0.4, 0.5))
material("solA", Material(luz="#FFF2B8", derrame=2, fuerza=0.38))
material("celA", Material(luz="#7FE8FF", derrame=2, fuerza=0.42))
MAR, OBS, ORO, NOC = "marmolA", "obsA", "oroA", "nocheA"
TODO5 = CUATRO + ("arriba",)
MIOS = (MAR, OBS, ORO, NOC, "rocaC", "nubeO", "piedra", "piedraOscura", "hoja")
LUCES = ("solA", "celA")


# ───────────── ayudas (en studs) ─────────────
def Lzs(w, h, d, k, sem, m=1):
    return Lz(int(round(w * 8 / k)), int(round(h * 8 / k)), int(round(d * 8 / k)), sem, mx=m, my=m, k=k)


def c(L, v):
    return int(round(v * 8 / L.k))


def B(L, x0, y0, z0, x1, y1, z1, mat=MAR, t=0.0):
    x0, x1 = sorted((x0, x1))
    z0, z1 = sorted((z0, z1))
    n = L.m.shape
    v = [c(L, x0), c(L, y0), c(L, z0), c(L, x1), c(L, y1), c(L, z1)]
    lo, hi = (-L.cx, -L.cy, -L.cz), (n[0] - L.cx, n[1] - L.cy, n[2] - L.cz)
    v = [min(max(q, lo[i % 3]), hi[i % 3]) for i, q in enumerate(v)]          # nunca fuera del lienzo
    return L.cj(*v, mat, t)


def Q(L, x0, y0, z0, x1, y1, z1):
    return B(L, x0, y0, z0, x1, y1, z1, None)


def E(L, paso=None, cen=(0, 0, 0)):
    """Coordenadas (x, y, z) en studs de cada cubito, respecto a `cen`; con `paso` van en escalones gordos."""
    s = []
    for v, o in zip(ejes(L), cen):
        v = v * L.k / 8 - o
        if paso:
            v = (np.floor(v / paso) + 0.5) * paso
        s.append(v)
    return s


def pone(L, M, mat, t=0.0):
    M = np.broadcast_to(M, L.m.shape)
    L.m[M] = NUM[mat] if mat else AIRE
    L.t[M] = t


def AB(P, paso=None, cen=(0, 0)):
    s = []
    for v, o in zip(plano(P), cen):
        v = v * P.L.k / 8 - o
        if paso:
            v = (np.floor(v / paso) + 0.5) * paso
        s.append(v)
    return s


def R(P, a0, b0, a1, b1):
    L = P.L
    return P.rect(c(L, a0), c(L, b0), c(L, a1), c(L, b1))


def crece(M, n=1):
    for _ in range(n):
        D = M.copy()
        D[1:] |= M[:-1]
        D[:-1] |= M[1:]
        D[:, 1:] |= M[:, :-1]
        D[:, :-1] |= M[:, 1:]
        M = D
    return M


def resplandor(L, G=None, pasos=((1.6, 1), (0.9, 2), (0.4, 3))):
    """La luz se pega a lo que tiene junto: aclara la piel vecina."""
    luz = np.isin(L.m, [NUM[n] for n in LUCES])
    if G is not None:
        luz |= G.m > 0
    if not luz.any():
        return
    sup = ND.superficie(L) & np.isin(L.m, [NUM[n] for n in MIOS])
    d, dist = luz.copy(), np.full(L.m.shape, 99, np.int8)
    for i in range(1, pasos[-1][1] + 1):
        e = d.copy()
        e[1:] |= d[:-1]
        e[:-1] |= d[1:]
        e[:, 1:] |= d[:, :-1]
        e[:, :-1] |= d[:, 1:]
        e[:, :, 1:] |= d[:, :, :-1]
        e[:, :, :-1] |= d[:, :, 1:]
        dist[e & ~d] = i
        d = e
    for t, i in pasos:
        M = sup & (dist == i)
        L.t[M] = np.clip(L.t[M] + t, -9, 9)


def acabado(L, G=None, lados=TODO5, f=1.0):
    ND.filos(L, lados, 1.0 * f, 1.1 * f, 1.2 * f, mats=MIOS)
    if "arriba" in lados:                                    # lo que mira al cielo, más oscuro: que el sol no lo queme
        P = L.piel("arriba")
        P.tono(P.mats(ORO), -2.2), P.tono(P.mats(MAR), -0.3)
    resplandor(L, G)


def marmolear(L, lados=CUATRO, alto=2.0, ancho=(3, 6), mats=(MAR,), f=0.6, tapa=True, vetas=2):
    """Sillares de mármol pintados (suaves), vetas y tapas un poco más oscuras para que el sol no las queme."""
    for i, lado in enumerate(lados):
        P = L.piel(lado)
        sillares(P, L.r, c(L, alto), (c(L, ancho[0]), c(L, ancho[1])), mats, fuerza=f)
        n = ruido3((*P.n, 1), max(4, c(L, 3)), L.semilla * 7 + i)[..., 0]
        P.tono(P.mats(*mats) & (n > 0.66), -0.4), P.tono(P.mats(*mats) & (n < 0.3), 0.3)
        for _ in range(vetas):
            a = int(L.r.integers(-P.n[0] // 3, P.n[0] // 3))
            M = grieta(P, L.r, a, int(L.r.integers(P.n[1] // 3, P.n[1])), int(L.r.integers(P.n[1] // 4, P.n[1] // 2 + 2)), L.r.uniform(-0.5, 0.5), -1.0, -1.3, 1)
    if tapa:
        P = L.piel("arriba")
        sillares(P, L.r, c(L, 3), (c(L, 3), c(L, 6)), mats, fuerza=f * 0.8)
        P.tono(P.mats(*mats), -0.5)


def banda(L, y0, y1, mat=ORO, t=0.3, lados=CUATRO, sobre=None, a0=-999, a1=999):
    for lado in lados:
        P = L.piel(lado)
        P.mat(R(P, a0, y0, a1, y1), mat, t, sobre)


GANCHO = letras("#####.\n#.....\n#.###.\n#...#.\n#####.")
ZIG = letras("#...#...\n.#.#.#.#\n..#...#.")
OJO = letras("..###..\n.#...#.\n#..#..#\n.#...#.\n..###..")


def cenefa(P, b, a0, a1, mat=ORO, t=0.4, D=GANCHO, sobre=None, sep=0):
    """Cenefa pintada a la altura b (studs, por abajo) de a0 a a1."""
    L = P.L
    M, a = P.hoja(), c(L, a0)
    while a + D.shape[1] <= c(L, a1):
        P.pon(D, a + D.shape[1] / 2, c(L, b) + D.shape[0] / 2, M)
        a += D.shape[1] + sep
    P.mat(M, mat, t, sobre)
    return M


def sol_p(P, cx, cy, r0, largos=(2.2, 1.3), n=8, g=0.5, mat=ORO, t=0.6, sobre=None, ojo=OBS):
    """Sol pintado: disco y rayos desiguales (largos y cortos alternados)."""
    a, b = AB(P, cen=(cx, cy))
    rr, q = np.hypot(a, b), np.arctan2(b, a)
    M = rr < r0
    for i in range(n):
        d = np.abs((q - i * 2 * math.pi / n + math.pi) % (2 * math.pi) - math.pi)
        lg = r0 + largos[i % len(largos)]
        M |= (rr >= r0) & (rr < lg) & (d * rr < g * (1 - (rr - r0) / (lg - r0)) + 0.13)
    P.mat(M, mat, t, sobre)
    if ojo:
        P.mat(rr < r0 * 0.45, ojo, -0.5, sobre)
    return M


def anillo(L, cy, r0, r1, y0, y1, mat, t=0.0, paso=1.0, eje="xz", cz=0.0, z0=None, z1=None):
    """Anillo de escalones gordos: horizontal (eje xz, a la altura y0–y1) o vertical (eje xy, centrado en (0, cy), de z0 a z1)."""
    if eje == "xz":
        x, y, z = E(L, paso)
        _, yy, _ = E(L)
        rr = np.hypot(x, z)
        M = (rr >= r0) & (rr < r1) & (yy >= y0) & (yy < y1)
    else:
        x, y, z = E(L, paso, (0, cy, 0))
        _, _, zz = E(L)
        rr = np.hypot(x, y)
        M = (rr >= r0) & (rr < r1) & (zz >= z0) & (zz < z1)
    pone(L, M, mat, t)
    return M


def rombo_m(P, cx, cy, r):
    a, b = AB(P, cen=(cx, cy))
    return np.abs(a) + np.abs(b) < r


def panel(P, x0, y0, x1, y1, G=None, luz="celA", sobre=None, punto=True):
    """Panel pintado como los del dios: marco de oro, campo de obsidiana y rombo de oro con su punto (de luz si se da G)."""
    cx, cy, r = (x0 + x1) / 2, (y0 + y1) / 2, min(x1 - x0, y1 - y0) / 2 - 0.5
    P.mat(R(P, x0, y0, x1, y1), ORO, 0.2, sobre)
    P.mat(R(P, x0 + 0.25, y0 + 0.25, x1 - 0.25, y1 - 0.25), OBS, -0.4, (ORO,))
    Mr = rombo_m(P, cx, cy, r) & ~rombo_m(P, cx, cy, r - 0.5) & R(P, x0 + 0.25, y0 + 0.25, x1 - 0.25, y1 - 0.25)
    P.mat(Mr, ORO, 0.6, (OBS,))
    if punto:
        Mp = R(P, cx - 0.25, cy - 0.25, cx + 0.25, cy + 0.25)
        if G is not None:
            P.luz(G, Mp, luz, surco=0, sobre=(OBS,))
        else:
            P.mat(Mp, ORO, 1.2, (OBS,))


def friso(P, b0, a0, a1, mat=ORO, t=0.3, alto=0.75, w=1.5, sobre=None):
    """Friso pintado de triángulos (como el del pecho del dios)."""
    a, b = AB(P)
    M = (a >= a0) & (a < a1) & (b >= b0) & ((b - b0) < alto * (1 - np.abs(((a - a0) % w) / w - 0.5) * 2) + 0.01)
    P.mat(M, mat, t, sobre)
    return M


# ═══════════════ LA PLAZA ═══════════════
def losa(tipo="noche"):
    """Losa de 16 × 0.5 × 16 studs, cara de arriba plana a 0.25: cuatro losas de piedra de noche con juntas de mármol.
    estrella: con una estrella de oro de ocho rayos desiguales y un punto de luz. rota: rajada, esquina hundida y polvo de oro en las grietas."""
    L = Lzs(16, 0.5, 16, 2.0, 1101 + ("noche", "estrella", "rota").index(tipo))
    r = L.r
    G = L.gemelo(0.1)
    B(L, -8, 0, -8, 8, 0.5, 8, NOC)
    if tipo == "rota":
        x, y, z = E(L, 1.0)
        pone(L, (x + z * 0.6 > 7.2) & (y > 0.25), None)
    P = L.piel("arriba")
    a, b = AB(P)
    for sx in (-1, 1):
        for sz in (-1, 1):
            Mq = (a * sx > 0) & (b * sz > 0)
            P.tono(Mq, float(r.choice([-0.5, -0.2, 0.1, 0.4])))
            P.tono(Mq & ((np.abs(a) < 0.75) | (np.abs(b) < 0.75) | (np.abs(a) > 7.25) | (np.abs(b) > 7.25)), -1.2)       # sombra junto a la junta
            P.tono(Mq & (((a * sx > 0.5) & (a * sx < 0.75)) | ((b * sz > 0.5) & (b * sz < 0.75))), 2.0 if sx * sz > 0 else 1.4)
    n = ruido3((*P.n, 1), 9, 3 + L.semilla)[..., 0]
    P.tono(n > 0.66, -0.5), P.tono(n < 0.28, 0.4)
    J = (np.abs(a) < 0.25) | (np.abs(b) < 0.25) | (np.abs(a) > 7.75) | (np.abs(b) > 7.75)
    P.mat(J, MAR, -0.6)
    P.mat((np.abs(a) < 0.5) & (np.abs(b) < 0.5), ORO, 0.2)
    if tipo == "estrella":
        S = sol_p(P, 0, 0, 1.25, (4.6, 2.2, 3.4, 2.2), 8, 0.62, ORO, 0.7, ojo=None)
        P.tono(crece(S, 1) & ~S, -1.6)
        rr = np.hypot(a, b)
        P.mat((rr < 1.25) & (rr > 0.8), OBS, -0.5)
        P.luz(G, rr < 0.55, "solA", surco=0)
        for x0, z0 in ((-5.5, -5), (5, -5.5), (-5, 5.5), (5.5, 4.5), (-2.5, 6), (3, -3)):        # estrellitas
            P.mat(R(P, x0, z0, x0 + 0.5, z0 + 0.5), ORO, 1.5)
    if tipo == "rota":
        H = P.d < P.d.max()
        P.tono(H & P.ok, -1.4)
        for a0, b0, lg, da, db in ((-7, 3, 46, 1.0, -0.4), (-2, -7.5, 30, 0.35, 1.0), (2, 1, 20, 0.9, 0.5)):
            M = grieta(P, r, c(L, a0), c(L, b0), lg, da, db, -3.4, 2)
            P.mat(M & (ruido3((*P.n, 1), 3, 9)[..., 0] > 0.55), ORO, 0.2)
    P = L.piel("arriba")
    P.tono(P.mats(ORO), -1.3), P.tono(P.mats(MAR), -1.1)             # el piso, en valores medios: que el sol de mediodía no lo queme
    for lado in CUATRO:
        Q_ = L.piel(lado)
        Q_.tono(Q_.ok, -1.2)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)), P_(G, (0, -2.0, 0)))


def junta():
    """Franja de 4 × 0.5 × 16 studs: mármol con greca de oro; se repite en fila (a lo largo de Z)."""
    L = Lzs(4, 0.5, 16, 2.0, 1111)
    B(L, -2, 0, -8, 2, 0.5, 8, MAR, -0.2)
    P = L.piel("arriba")
    a, b = AB(P)
    for z0 in (-8, -4, 0, 4):
        P.tono(R(P, -2, z0, 2, z0 + 0.25), -2.0), P.tono(R(P, -2, z0 + 0.25, 2, z0 + 0.5), 0.8)
        P.tono(R(P, -2, z0, 2, z0 + 4), float(L.r.choice([-0.3, 0, 0.3])))
    P.mat((np.abs(a) > 1.5), NOC, -0.8)
    P.mat((np.abs(a) > 1.25) & (np.abs(a) <= 1.5), ORO, 0.2)
    # greca: cuadros de oro con punto, y rombos entre ellos
    for z0 in np.arange(-8, 8, 2.0):
        P.mat(R(P, -0.75, z0 + 0.25, 0.75, z0 + 1.75) & ~R(P, -0.5, z0 + 0.5, 0.5, z0 + 1.5), ORO, 0.5)
        P.mat(R(P, -0.25, z0 + 0.75, 0.25, z0 + 1.25), ORO, 1.2)
    P = L.piel("arriba")
    P.tono(P.mats(ORO), -1.3), P.tono(P.mats(MAR), -1.1)             # el piso, en valores medios: que el sol de mediodía no lo queme
    for lado in CUATRO:
        Q_ = L.piel(lado)
        Q_.tono(Q_.ok, -1.2)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)))


# ── los ocho emblemas (dibujos de 14 × 14; ' ' = fondo, '#' línea oscura, 'o' sombra, '.' medio, '+' claro) ──
DIBUJOS = dict(
    Piedra=("  ############", " #++++++++++#o", "############oo", "#..........#oo", "#...####...#oo", "#..#++++#..#oo", "#.#++##++#.#oo",
            "#.#++##++#.#oo", "#..#++++#..#oo", "#...####...#oo", "#..........#oo", "#..........#o ", "############  ", "              "),
    Alba=("      ##      ", "      ++      ", "##    ++    ##", "+#    ++    #+", "++##  ++  ##++", "+++#  ++  #+++", ".++## ++ ##++.",
          "..++######++..", "  ..#o++o#..  ", "    ##++##    ", "      ++      ", "      ++      ", "     #oo#     ", "     ####     "),
    Faraon=("   ########   ", "  #++++++++#  ", " #+########+# ", " #+#......#+# ", "#++#.##.##.++#", "#+##.o#.#o.#+#", "#+#o......o#+#",
            "#+#o..##..o#+#", "#+#o......o#+#", "#+#o.####.o#+#", "###oo....oo###", "    oo..oo    ", "     #++#     ", "     ####     "),
    Automata=("     ####     ", " ##  #++#  ## ", " #+###++###+# ", "  ##++++++##  ", "  #++####++#  ", "###+##oo##+###", "#+++#o  o#+++#",
              "#+++#o  o#+++#", "###+##oo##+###", "  #++####++#  ", "  ##++++++##  ", " #+###++###+# ", " ##  #++#  ## ", "     ####     "),
    Guerra=("##          ##", "+#          #+", "+##  ####  ##+", "++###++++###++", ".+++++++++++++", " .#++++++++#. ", "  #+##++##+#  ",
            "  #+#o++o#+#  ", "  #++++++++#  ", "  ##++##++##  ", "   #++##++#   ", "   #+#++#+#   ", "   #.#..#.#   ", "   ########   "),
    Fenix=("      ####    ", "     #+++#    ", "     #++o#    ", "    #++o+#    ", "    #+o++#    ", "    #+o++#    ", "    #+o+#     ",
           "  # #+o+# ##  ", " ## #+o+# #+# ", " #+##.o.###+# ", " #++#.o.#+++# ", " #+++.o.+++#  ", "  #+++o+++#   ", "   #######    "),
    Leviatan=("  #####       ", "  #+++##      ", "  #++++#      ", "   #+++##     ", "   #++++#     ", "    #+++#     ", "    #++.#     ",
              "     #+.#     ", "     #+.#     ", "##    ##    ##", "+## ##++## ##+", "++###++++###++", ".++++....+++++", "##############"),
    Dragon=("        ## ## ", "        #+ #+ ", "   #####+###+ ", "  #++++++++## ", " #++#o++++++# ", "#+++#o++++++# ", "#++++++++++++#",
            "#++++####++++#", "####.   #++++#", "  #+#+# #++++#", "  #######+++# ", "      #++++#  ", "      #+++#   ", "      ####    "),
)
TONOS_D = {"#": -4.2, "o": -2.4, ".": -0.6, "+": 1.2}


def emblema(cual, grueso=1):
    """Emblema de 4 × 4 × 0.75 studs (cubitos de 1/8): placa de mármol con la figura en relieve, todo en grises claros
    (el juego lo tiñe). Origen en el centro de la espalda; mira a −Z."""
    L = Lz(32, 32, 6, 1200 + list(DIBUJOS).index(cual), mx=1, my=1, k=1.0)
    L.cj(-16, 0, 1, 16, 32, 3, MAR, -2.6)
    D = DIBUJOS[cual]
    A = np.array([[ch != " " for ch in fila.ljust(14)[:14]] for fila in D])
    if grueso > 1:                                                     # silueta en bloques gordos: menos triángulos
        S = np.zeros_like(A)
        for i in range(0, 14, grueso):
            for j in range(0, 14, grueso):
                S[i:i + grueso, j:j + grueso] = A[i:i + grueso, j:j + grueso].sum() * 2 >= A[i:i + grueso, j:j + grueso].size
    else:
        S = A
    for i in range(14):
        for j in range(14):
            if S[i, j]:
                ch = D[i].ljust(14)[j]
                x1, y1 = 14 - 2 * j, 30 - 2 * i
                L.cj(x1 - 2, y1 - 2, -3, x1, y1, 1, MAR, TONOS_D.get(ch, -1.3) + 1.0)
    P = L.piel("frente")
    a, b = plano(P)
    fondo = P.d >= 4 + 0                                                # la placa
    P.tono(P.rect(-16, 0, 16, 32) & ~P.rect(-15, 1, 15, 31) & (P.d > P.d.min()), 2.2)
    ND.filos(L, ("frente",), 0.5, 1.4, 0.6, mats=MIOS)
    for lado in ("der", "izq", "arriba"):
        Q_ = L.piel(lado)
        Q_.tono(Q_.ok, -0.6)
    todo = np.ones(L.m.shape, bool)
    L.esconder("atras", todo)
    return pieza(P_(L, (0, -16, -3)))


def mini(P, cual, cx, cy, mat=MAR, t0=1.0, sobre=None):
    """El dibujo de un emblema pintado chiquito (14 cubitos) en una piel, centrado en (cx, cy) studs."""
    L = P.L
    D = DIBUJOS[cual]
    for ch, dt in (("#", -1.5), ("o", -0.6), (".", 0.2), ("+", 1.2)):
        A = np.array([[q == ch for q in fila.ljust(14)[:14]] for fila in D])
        if P.lado == "arriba":
            A = A[::-1]
        M = P.pon(A[:, ::-1], c(L, cx), c(L, cy))
        P.mat(M, mat, t0 + dt, sobre)


ORDEN = ("Piedra", "Alba", "Faraon", "Automata", "Guerra", "Fenix", "Leviatan", "Dragon")


def sello_sol():
    """Medallón central de 48 × 0.5 × 48 studs, plano a 0.25: sol de oro y mármol, anillo de obsidiana, los ocho emblemas
    alrededor y una grieta que lo parte. Luz sólo en el ojo del sol."""
    L = Lzs(48, 0.5, 48, 2.0, 1121)
    r = L.r
    G = L.gemelo(0.1)
    B(L, -24, 0, -24, 24, 0.5, 24, NOC)
    P = L.piel("arriba")
    a, b = AB(P)
    rr, q = np.hypot(a, b), np.arctan2(b, a)
    # fondo: piedra de noche en ocho gajos con juntas de mármol
    gajo = np.floor((q + math.pi / 8) / (math.pi / 4)).astype(int) % 8
    P.tono(P.ok, (gajo % 2) * 0.5 - 0.3)
    dq = np.abs((q + math.pi / 8) % (math.pi / 4) - math.pi / 8)       # 0 en el centro del gajo… junta en el borde
    jq = np.abs((q % (math.pi / 4)) - math.pi / 8)
    P.mat((jq * rr < 0.25) & (rr > 17), MAR, -0.6)
    borde = (np.abs(a) > 23) | (np.abs(b) > 23)
    P.mat(borde, MAR, -0.4)
    P.mat(((np.abs(a) > 22.5) | (np.abs(b) > 22.5)) & ~borde, ORO, 0.2)
    # campo de mármol y anillos
    P.mat(rr < 17, ORO, -0.2)
    P.mat(rr < 16.5, OBS, 0.2)
    P.mat(rr < 14, ORO, 0.0)
    P.mat(rr < 13.5, MAR, 0.0)
    P.tono((rr < 13.5) & (np.floor(rr / 1.5) % 2 == 0), -0.5)
    seg = np.floor((q + math.pi) / (math.pi / 12)).astype(int)
    P.tono((rr < 16.5) & (rr >= 14) & (seg % 2 == 0), 0.9)
    P.mat((rr < 15.5) & (rr >= 15) & (seg % 2 == 1), ORO, 0.3)
    # el sol
    S = sol_p(P, 0, 0, 5.0, (7.5, 3.0, 5.0, 3.0), 16, 1.15, ORO, 0.5, ojo=None)
    P.tono(crece(S, 1) & ~S, -1.5)
    P.tono((rr < 5) & (rr > 4.25), -1.4), P.tono((rr < 4.25) & (rr > 3.75), 1.2)
    P.mat((rr < 3.0), MAR, 0.6), P.mat(rr < 2.25, OBS, 0.0), P.mat((rr < 1.5), ORO, 1.0)
    P.luz(G, rr < 1.0, "solA", surco=0)
    # los ocho emblemas
    for i, n in enumerate(ORDEN):
        an = math.radians(90 - 45 * i)
        ex, ez = 20 * math.cos(an), 20 * math.sin(an)
        d = np.hypot(a - ex, b - ez)
        P.mat(d < 3.6, ORO, 0.1), P.mat(d < 3.2, OBS, -0.3)
        mini(P, n, ex, ez, MAR, 0.6)
    # la grieta
    M = grieta(P, r, c(L, -24), c(L, -7), 230, 1.0, 0.2, -3.6, 2)
    P.tono(crece(M, 1) & ~M, -1.6)
    M2 = grieta(P, r, c(L, 5), c(L, 3), 60, 0.3, 1.0, -3.2, 1)
    P.mat((M | M2) & (ruido3((*P.n, 1), 3, 5)[..., 0] > 0.6), ORO, 0.0)
    n = ruido3((*P.n, 1), 10, 8)[..., 0]
    P.tono(n > 0.68, -0.4), P.tono(n < 0.28, 0.3)
    P = L.piel("arriba")
    P.tono(P.mats(ORO), -1.3), P.tono(P.mats(MAR), -1.1)             # el piso, en valores medios: que el sol de mediodía no lo queme
    for lado in CUATRO:
        Q_ = L.piel(lado)
        Q_.tono(Q_.ok, -1.2)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)), P_(G, (0, -2.0, 0)))


def barandal(roto=False):
    """Barandal de 32 × 7 × 4 studs: zócalo de obsidiana, postes de mármol con remate de oro, paños de obsidiana calados y pasamanos.
    El roto (32 × 7 × 6) perdió un tramo, que cuelga hacia afuera (+Z)."""
    L = Lz(128, 28, 32, 1131 + roto, mx=1, my=1, k=2.0)
    B(L, -16, 0, -2, 16, 1, 2, OBS, -0.2)
    postes = (-15, 0, 15)
    for i, x in enumerate(postes):
        alto = 4.0 if (roto and i == 2) else 6
        B(L, x - 1, 1, -1.5, x + 1, alto, 1.5, MAR)
        if alto == 6:
            B(L, x - 1, 6, -1.75, x + 1, 6.5, 1.75, ORO, 0.2), B(L, x - 0.5, 6.5, -0.5, x + 0.5, 7, 0.5, ORO, 0.8)
    for i, (x0, x1) in enumerate(((-14, -1), (1, 14))):
        if roto and i == 1:
            B(L, 1, 1, -0.75, 4, 3.5, 0.75, OBS), B(L, 4, 1, -0.75, 6.5, 2.25, 0.75, OBS), B(L, 11.5, 1, -0.75, 14, 2.5, 0.75, OBS)
            B(L, 1, 4.5, -1.25, 3, 5.25, 1.25, MAR)
            # el tramo caído: cuelga hacia afuera
            B(L, 4, 3, 1.5, 9.5, 3.75, 3.0, MAR, -0.3), B(L, 5, 1.25, 2.0, 9, 3, 2.75, OBS)
            B(L, 9, 1.5, 2.5, 13, 2.25, 4.0, MAR, -0.5), B(L, 10.5, 0.25, 3.0, 12.5, 1.5, 3.75, OBS)
            continue
        B(L, x0, 1, -0.75, x1, 4.5, 0.75, OBS)
        for xv in (x0 + 1.5, x0 + 5.25, x0 + 9):
            Q(L, xv, 2, -1, xv + 2.5, 3.75, 1)
        B(L, x0, 4.5, -1.25, x1, 5.25, 1.25, MAR, 0.2)
    marmolear(L, CUATRO, 1.5, (2, 4), vetas=0)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        cenefa(P, 0.2, -16, 16, ORO, 0.2, ZIG, sobre=(OBS,))
        P.mat(R(P, -16, 4.75, 16, 5.0), ORO, 0.3, sobre=(MAR,))
        for x in postes:
            P.mat(R(P, x - 0.5, 2.5, x + 0.5, 4.5) & ~R(P, x - 0.25, 2.75, x + 0.25, 4.25), ORO, 0.4, sobre=(MAR,))
    acabado(L)
    return pieza(P_(L.sin_piso()))


def esquina():
    """Torre de esquina de 20 × 34 × 20 studs (cubitos de 5/16): pilón escalonado de mármol con marcos de obsidiana,
    cuenco de oro encendido y un anillo roto que flota encima."""
    L = Lzs(20, 34, 20, 2.5, 1141)
    r = L.r
    G = L.gemelo()
    B(L, -10, 0, -10, 10, 2.5, 10, OBS, -0.3)
    B(L, -8.75, 2.5, -8.75, 8.75, 10, 8.75, MAR)
    B(L, -9.4, 10, -9.4, 9.4, 11.25, 9.4, OBS)
    B(L, -7.5, 11.25, -7.5, 7.5, 17.5, 7.5, MAR, 0.2)
    B(L, -8.1, 17.5, -8.1, 8.1, 18.75, 8.1, OBS)
    B(L, -6.25, 18.75, -6.25, 6.25, 22.5, 6.25, MAR, 0.4)
    B(L, -4.4, 22.5, -4.4, 4.4, 23.75, 4.4, ORO, -0.8), B(L, -6.25, 23.75, -6.25, 6.25, 25, 6.25, ORO, 0.0), B(L, -7.5, 25, -7.5, 7.5, 26.25, 7.5, ORO, 0.6)
    B(L, -6.25, 25.6, -6.25, 6.25, 26.25, 6.25, "solA")
    B(L, -5, 26.25, -5, 3.75, 27.5, 5, "solA"), B(L, -2.5, 27.5, -3.75, 2.5, 28.75, 1.25, "solA"), B(L, -1.25, 28.75, -2.5, 1.25, 29.7, 0, "solA")
    for sx in (-1, 1):                                          # remates en las esquinas de cada cuerpo
        for sz in (-1, 1):
            B(L, sx * 8.75, 10, sz * 8.75, sx * 6.9, 12.5, sz * 6.9, OBS, 0.3), B(L, sx * 8.4, 12.5, sz * 8.4, sx * 7.2, 13.75, sz * 7.2, ORO, 0.4)
            B(L, sx * 7.5, 17.5, sz * 7.5, sx * 5.9, 20, sz * 5.9, OBS, 0.3), B(L, sx * 7.2, 20, sz * 7.2, sx * 6.25, 21.25, sz * 6.25, ORO, 0.4)
    # anillo roto que flota
    x, y, z = E(L, 1.25)
    _, yy, _ = E(L)
    rr, q = np.hypot(x, z), np.degrees(np.arctan2(z, x))
    M = (rr >= 6.8) & (rr < 9.6) & (yy >= 30.3) & (yy < 31.9) & ~((q > 20) & (q < 95)) & ~((q > -150) & (q < -128))
    pone(L, M, MAR, 0.5)
    pone(L, M & (yy >= 31.25), ORO, 0.4)
    B(L, 3.75, 32.5, 5, 6.25, 33.75, 7.5, MAR, 0.4), B(L, 6.25, 28.75, 3.75, 8.1, 29.7, 6.25, MAR, -0.2)      # pedazos sueltos
    B(L, -1.25, 31.25, -1.25, 1.25, 34, 1.25, OBS, 0.6), B(L, -0.6, 30, -0.6, 0.6, 31.25, 0.6, ORO, 0.6)
    marmolear(L, CUATRO, 2.5, (3.75, 7.5))
    for lado in CUATRO:
        P = L.piel(lado)
        for y0, y1, hw in ((3.75, 8.75, 6.25), (12.5, 16.25, 5)):
            P.mat(R(P, -hw, y0, hw, y1) & ~R(P, -hw + 0.6, y0 + 0.6, hw - 0.6, y1 - 0.6), OBS, 0.0, sobre=(MAR,))
            P.tono(R(P, -hw + 0.6, y0 + 0.6, hw - 0.6, y1 - 0.6), -0.7)
        sol_p(P, 0, 6.25, 1.25, (1.25, 0.6), 8, 0.4, ORO, 0.5, sobre=(MAR,))
        P.luz(G, R(P, -0.95, 13.4, 0.95, 15.3) & ~R(P, -0.3, 14.05, 0.3, 14.65), "celA", surco=-1.5, sobre=(MAR,))
        cenefa(P, 0.6, -10, 10, ORO, 0.2, GANCHO, sobre=(OBS,), sep=2)
        P.mat(R(P, -9, 19.4, 9, 20) | R(P, -9, 21.25, 9, 21.9), ORO, 0.2, sobre=(MAR,))
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


# ═══════════════ BULTOS ═══════════════
def columna(rota=False):
    """Columna de 10 × 26 × 10 studs: ancho parejo (9 de fuste, 10 de basa y capitel), rica entre 2 y 12 de alto
    (paneles hundidos de obsidiana con rombo de oro y punto de luz). La rota (10 × 12 × 10) va quebrada en diagonal."""
    H = 12 if rota else 26
    L = Lzs(10, H, 10, 2.0, 1151 + rota)
    G = L.gemelo()
    B(L, -5, 0, -5, 5, 1, 5, OBS, -0.2), B(L, -4.75, 1, -4.75, 4.75, 1.75, 4.75, MAR, -0.2), B(L, -5, 1.75, -5, 5, 2.25, 5, ORO, 0.0)
    B(L, -4.5, 2.25, -4.5, 4.5, min(H, 22.5), 4.5, MAR)
    for sx in (-1, 1):
        for sz in (-1, 1):
            Q(L, sx * 4.5, 2.25, sz * 4.5, sx * 3.75, 22.5, sz * 3.75)                     # esquinas remetidas
    for sg in (-1, 1):                                                                      # paneles hundidos
        Q(L, -3, 3, sg * 4.5, 3, 11.5, sg * 4.25), Q(L, sg * 4.5, 3, -3, sg * 4.25, 11.5, 3)
    if not rota:
        B(L, -4.75, 12, -4.75, 4.75, 12.75, 4.75, ORO, 0.0)
        for sg in (-1, 1):                                                                  # estrías
            for xa in (-2, 0, 2):
                Q(L, xa - 0.25, 13.75, sg * 4.5, xa + 0.25, 21.5, sg * 4.25), Q(L, sg * 4.5, 13.75, xa - 0.25, sg * 4.25, 21.5, xa + 0.25)
        B(L, -4.75, 22.5, -4.75, 4.75, 23.25, 4.75, OBS, 0.2), B(L, -5, 23.25, -5, 5, 24.25, 5, OBS), B(L, -5, 24.25, -5, 5, 24.75, 5, ORO, 0.3)
        B(L, -4.5, 24.75, -4.5, 4.5, 25.5, 4.5, MAR, 0.4), B(L, -3.5, 25.5, -3.5, 3.5, 26, 3.5, MAR, 0.6)
    else:
        x, y, z = E(L, 1.5)
        pone(L, (y > 9.0 + 0.36 * (x - z)), None)
        B(L, 2.5, 0, -5, 5, 2.5, -2.5, MAR, 0.3)                                            # un pedazo al pie
    marmolear(L, CUATRO, 2.5, (3, 6), tapa=True)
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        panel(P, -3, 3, 3, 11.5, G, "celA", sobre=(MAR,))
        P.mat(rombo_m(P, 0, 7.25, 1.25) & ~R(P, -0.25, 7, 0.25, 7.5), ORO, 0.9, sobre=(OBS,))
        friso(P, 3.5, -2.75, 2.75, ORO, 0.2, 0.75, 1.375, sobre=(OBS,))
        if not rota:
            friso(P, 23.4, -5, 5, ORO, 0.2, 0.75, 1.25, sobre=(OBS,))
        cenefa(P, 0.1, -5, 5, ORO, 0.1, ZIG, sobre=(OBS,))
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def pedestal():
    """Pedestal de 8 × 9 × 8 studs: base escalonada, bandeja de oro arriba; al frente, marco cuadrado vacío de 4 × 4 a 4.5 de alto
    (ahí va el emblema: su espalda en z = −2.75)."""
    L = Lzs(8, 9, 8, 2.0, 1161)
    B(L, -4, 0, -4, 4, 1, 4, OBS, -0.2)
    B(L, -3.5, 1, -3.5, 3.5, 2, 3.5, MAR, -0.2)
    B(L, -3, 2, -3, 3, 7.5, 3, MAR)
    B(L, -3.5, 7.5, -3.5, 3.5, 8.25, 3.5, ORO, -0.2)
    B(L, -4, 8.25, -4, 4, 9, 4, ORO, 0.5)
    Q(L, -3.25, 8.5, -3.25, 3.25, 9.1, 3.25)
    Q(L, -2, 2.5, -3.1, 2, 6.5, -2.75)
    marmolear(L, CUATRO, 2.0, (2, 4), vetas=1)
    P = L.piel("frente")
    P.mat(R(P, -2.5, 2, 2.5, 7) & ~R(P, -2, 2.5, 2, 6.5), ORO, 0.3, sobre=(MAR,))
    P.mat(R(P, -2, 2.5, 2, 6.5), OBS, -0.6)
    for lado in ("der", "atras", "izq"):
        P = L.piel(lado)
        P.mat(R(P, -2.25, 2.75, 2.25, 6.75) & ~R(P, -1.75, 3.25, 1.75, 6.25), OBS, 0.0, sobre=(MAR,))
        P.tono(R(P, -1.75, 3.25, 1.75, 6.25), -0.7)
        sol_p(P, 0, 4.75, 0.6, (0.75, 0.4), 8, 0.3, ORO, 0.5, sobre=(MAR,))
    for lado in CUATRO:
        cenefa(L.piel(lado), 0.2, -4, 4, ORO, 0.1, ZIG, sobre=(OBS,))
    acabado(L)
    return pieza(P_(L.sin_piso()))


def trono():
    """Trono vacío de 54 × 44 × 16 studs: gradas de mármol entre dos alfardas que suben a un respaldo con un hueco redondo de verdad
    (26 de diámetro, empieza a 8 del piso), dos alas escalonadas de obsidiana con cuadros de luz celeste y remates de oro.
    Claro y parejo de valor al centro; el detalle fuerte va a los lados."""
    L = Lzs(54, 44, 16, 2.0, 1171)
    G = L.gemelo()
    B(L, -15, 0, -8, 15, 2, 8), B(L, -15, 2, -5.5, 15, 4, 8), B(L, -15, 4, -3, 15, 6, 8), B(L, -15, 6, -0.5, 15, 8, 8)
    B(L, -15, 0, 2, 15, 36, 8), B(L, -11, 36, 2, 11, 40, 8), B(L, -7, 40, 2, 7, 43, 8)
    B(L, -3, 43, 3, 3, 44, 7, ORO, 0.5)
    for s in (-1, 1):
        B(L, s * 13, 8, 1.5, s * 15, 36, 2, MAR, 0.2)                                         # pilastras
        B(L, s * 13, 36, 3, s * 15, 37.5, 7, ORO, 0.3), B(L, s * 9, 40, 3, s * 11, 41.5, 7, ORO, 0.3), B(L, s * 5, 43, 3, s * 7, 44, 7, ORO, 0.3)
        # alfardas
        B(L, s * 15, 0, -8, s * 21, 3.5, 8, MAR, -0.2), B(L, s * 15, 3.5, -4.5, s * 20, 6.5, 8, MAR, 0.0), B(L, s * 15, 6.5, -1.5, s * 19, 9, 8, MAR, 0.2)
        B(L, s * 16.5, 3.5, -7.25, s * 19.5, 4.5, -5.25, OBS, 0.3), B(L, s * 17.25, 4.5, -6.75, s * 18.75, 5.5, -5.75, ORO, 0.5)
        # alas
        B(L, s * 21, 0, 1, s * 27, 3, 8, OBS, -0.3)
        for x0, x1, h, z0 in ((15, 19, 30, 3), (19, 23, 22, 3.5), (23, 27, 14, 4)):
            B(L, s * x0, 0, z0, s * x1, h, 8, OBS)
            B(L, s * x0, h, z0 - 0.25, s * x1, h + 0.75, 8, MAR, 0.3)
            xc = (x0 + x1) / 2
            B(L, s * (xc - 1), h + 0.75, 5, s * (xc + 1), h + 1.5, 7, ORO, 0.2), B(L, s * (xc - 0.5), h + 1.5, 5.5, s * (xc + 0.5), h + 2.25, 6.5, ORO, 0.8)
    x, y, z = E(L, 1.0, (0, 21, 0))
    _, yy, zz = E(L)
    rr = np.hypot(x, y)
    pone(L, (rr >= 13) & (rr < 15) & (zz >= 1.5) & (zz < 2) & (yy >= 8), MAR, 0.3)            # aro en relieve
    pone(L, (rr < 13) & (zz > 1.4), None)                                                     # el hueco
    marmolear(L, CUATRO, 2.0, (4, 8), f=0.35, vetas=3)
    P = L.piel("frente")
    a, b = AB(P, cen=(0, 21))
    rr = np.hypot(a, b)
    P.mat((rr >= 13.5) & (rr < 14.5) & (b > -12.9), ORO, 0.2, sobre=(MAR,))
    P.mat(R(P, -2.5, 0, 2.5, 8), ORO, 0.0, sobre=(MAR,))                                       # el camino de oro de las gradas
    P.mat(R(P, -3, 0, 3, 8) & ~R(P, -2.5, 0, 2.5, 8), OBS, 0.2, sobre=(MAR,))
    for y0 in (0, 2, 4, 6):
        P.tono(R(P, -2.5, y0, 2.5, y0 + 0.5), -1.4)
    Pa = L.piel("arriba")
    a2, b2 = AB(Pa)
    Pa.mat((np.abs(a2) < 2.5) & (b2 < 1.5), ORO, -0.2, sobre=(MAR,))
    Pa.mat((np.abs(a2) >= 2.5) & (np.abs(a2) < 3) & (b2 < 1.5), OBS, 0.2, sobre=(MAR,))
    for s in (-1, 1):
        panel(P, s * 18 - 1.75, 0.5, s * 18 + 1.75, 3.0, sobre=(MAR,))
        for y0 in (11, 19.5, 28):
            panel(P, s * 14 - 0.875, y0, s * 14 + 0.875, y0 + 4, sobre=(MAR,), punto=False)
        for x0, x1, h in ((15, 19, 30), (19, 23, 22), (23, 27, 14)):
            xc = s * (x0 + x1) / 2
            M = P.hoja()
            for yq in np.arange(h - 9.5, h - 3, 3.0):                                           # cuadros con punto, uno sobre otro
                M |= (R(P, xc - 1.25, yq, xc + 1.25, yq + 2.5) & ~R(P, xc - 0.75, yq + 0.5, xc + 0.75, yq + 2.0)) | R(P, xc - 0.25, yq + 1.0, xc + 0.25, yq + 1.5)
            P.luz(G, M, "celA", surco=-1.2, sobre=(OBS,))
            friso(P, h - 1.5, min(s * x0, s * x1), max(s * x0, s * x1), ORO, 0.1, 1.0, 1.0, sobre=(OBS,))
        cenefa(P, 1.0, min(s * 21, s * 27), max(s * 21, s * 27), ORO, 0.1, GANCHO, sobre=(OBS,), sep=2)
    P.mat(R(P, -11, 37, 11, 39), OBS, 0.0, sobre=(MAR,))
    friso(P, 37.25, -11, 11, ORO, 0.2, 1.25, 2.0, sobre=(OBS,))
    P.mat(R(P, -7, 40.75, 7, 42.25), OBS, 0.0, sobre=(MAR,))
    acabado(L, G, f=0.8)
    return pieza(P_(L.sin_piso()), P_(G))


def cara_caida():
    """Cara gigante de mármol de 26 × 18 × 20 studs, tirada de lado (la corona hacia −X, mira a −Z), partida en dos (la quijada se separó),
    con una lágrima de luz celeste que escurre del ojo de arriba hasta un charco en el piso."""
    L = Lzs(26, 18, 20, 2.0, 1181)
    G = L.gemelo()

    def FB(u0, v0, w0, u1, v1, w1, mat=MAR, t=0.0, dw=0.0):  # u = de lado a lado de la cara, v = del mentón a la corona, w = hacia afuera
        if v0 >= 8.5:                                        # de la nariz para arriba va corrido 1: ahí está la raja
            v0, v1 = v0 + 1, v1 + 1
        else:
            w0, w1 = max(0, w0 - 1.5), w1 - 1.5              # la quijada quedó más hundida
        return B(L, 13 - v1, u0, 10 - w1, 13 - v0, u1, 10 - w0, mat, t)
    FB(0, 8.5, 0, 18, 21, 14)                                # cabeza
    FB(0, 3, 0, 18, 8.5, 14), FB(1, 3, 0, 17, 7, 14), FB(3, 0, 0, 15, 3, 12.5, MAR, -0.2), FB(1.5, 1.5, 0, 16.5, 3, 13.5)      # quijada y mentón
    FB(6.5, 0.5, 12, 11.5, 3.5, 15)                           # barbilla
    FB(0, 21, 0, 18, 23, 15, ORO, 0.0)                       # banda de la corona
    FB(2, 23, 1, 16, 24, 14, MAR, 0.2), FB(5, 24, 2, 13, 25, 13, ORO, 0.4)
    FB(0.5, 16.5, 14, 17.5, 19, 16.5), FB(6.5, 15.5, 14, 11.5, 17, 16.5)    # ceja
    FB(7.5, 9.5, 14, 10.5, 16.5, 17.5), FB(6.5, 8.75, 14, 11.5, 11.5, 18.5)          # nariz
    FB(1.5, 12, 12, 7.25, 16.5, 14.2, None), FB(10.75, 12, 12, 16.5, 16.5, 14.2, None)     # cuencas
    FB(1.5, 12, 12, 7.25, 14, 13.25), FB(10.75, 12, 12, 16.5, 14, 13.25)                 # párpados cerrados
    FB(0.5, 9, 14, 3.5, 12.25, 15), FB(14.5, 9, 14, 17.5, 12.25, 15)         # pómulos
    FB(4.5, 7, 14, 13.5, 8.25, 15.5), FB(5.5, 4.75, 14, 12.5, 6.25, 15.5)    # labios
    # dientes de la raja y escombro
    B(L, 3.9, 0, -4, 4.6, 5, 2, MAR, -0.4), B(L, 3.9, 11, -2, 4.6, 15, 4, MAR, -0.4)
    B(L, 6, 0, -10, 10, 1.5, -8, MAR, -0.5), B(L, -12, 0, -8, -8, 1.25, -5, MAR, -0.6), B(L, 1, 0, -9.5, 3.5, 1, -7.5, MAR, -0.6)
    B(L, -4.5, 0, -10, -0.5, 0.25, -8, "celA")               # charco de luz
    marmolear(L, CUATRO, 3.0, (4, 8), f=0.35, vetas=3)
    P = L.piel("frente")
    panel(P, -9.75, 7.5, -6.75, 10.5, sobre=(MAR,))          # la joya de la frente
    for y0 in (1.5, 4.5, 12, 15):
        P.mat(R(P, -10.75, y0, -9.25, y0 + 1.5) & ~R(P, -10.25, y0 + 0.5, -9.75, y0 + 1.0), OBS, 0.0, sobre=(ORO,))
    for u0, u1 in ((1.5, 7.25), (10.75, 16.5)):
        P.mat(R(P, -4.5, u0, -2.0, u1), OBS, -0.6, sobre=(MAR,))                                # el fondo de la cuenca
        P.tono(R(P, -2.0, u0, 0, u1), -1.0)                                                     # el párpado, en sombra
    P.tono(R(P, -4.5, 0, 4.5, 18) & (P.d >= P.d[P.ok].min() + c(L, 4.4)), -0.5)                # el plano de la cara, más oscuro que lo que sale
    P.tono(R(P, 5.75, 5, 6.75, 13), -2.8)                      # la boca
    P.luz(G, R(P, -3.5, 11.25, -2.75, 16), "celA", surco=0)                                  # el ojo de arriba, entreabierto
    P.luz(G, R(P, -3.25, 0.25, -3.0, 11.25) | R(P, -3.5, 1.5, -2.75, 2.5), "celA", surco=-1.0)                               # la lágrima
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def mano_caida():
    """Mano gigante de mármol de 14 × 20 × 12 studs, parada sobre la muñeca rota con los dedos hacia arriba (nada vuela fuera de su base):
    pulsera y yemas de oro como las del dios, el ojo-rombo en la palma y un dedo roto al pie."""
    L = Lzs(14, 20, 12, 2.0, 1191)
    G = L.gemelo()
    B(L, -7, 0, -6, 7, 1.25, 6, MAR, -0.6), B(L, -6, 1.25, -5, 5.5, 2.25, 4.5, MAR, -0.3)        # escombro de la base
    B(L, -4.5, 1, -2.5, 4.5, 4.5, 2.5)                        # muñeca
    B(L, -5, 2.75, -3, 5, 4.25, 3, ORO, 0.2), B(L, -5.25, 3.25, -3.25, 5.25, 3.75, 3.25, OBS, 0.2)   # pulsera
    B(L, -5.5, 4.5, -3, 5.5, 11.5, 3)                         # palma
    for x0, h, dz, roto in ((-5.375, 15.5, 0.5, False), (-2.625, 19, 0, False), (0.125, 20, 0, False), (2.875, 14, 0, True)):
        B(L, x0, 11.5, -2.5, x0 + 2.5, h if roto else h - 3, 2.5)
        if roto:
            Q(L, x0, h - 1, -2.5, x0 + 1.25, h + 0.1, 2.5), Q(L, x0 + 1.25, h - 0.5, -2.5, x0 + 2.5, h + 0.1, 0)
        else:
            B(L, x0, h - 3.5, -3.5 + dz, x0 + 2.5, h, 1.5 + dz)                                  # la punta se dobla al frente
            B(L, x0, h - 1, -3.5 + dz, x0 + 2.5, h, 1.5 + dz, ORO, 0.3)
    B(L, 5.5, 5, -3.5, 7, 10.5, 0.5), B(L, 5, 9.5, -4.5, 7, 12.5, -1.5), B(L, 5, 11.5, -4.5, 7, 12.5, -1.5, ORO, 0.3)     # pulgar
    B(L, 1.5, 1.25, -6, 6.5, 3.25, -4, MAR, 0.1), B(L, 1.5, 1.25, -6, 2.5, 3.25, -4, ORO, 0.3)   # el dedo roto, al pie
    Q(L, -3.5, 5.5, -3.1, 3.5, 10.5, -2.75)                    # la palma hundida
    marmolear(L, CUATRO, 3.0, (3, 6), f=0.4, vetas=2)
    P = L.piel("frente")
    P.mat(R(P, -3.5, 5.5, 3.5, 10.5), OBS, -0.4, sobre=(MAR,))
    P.mat(rombo_m(P, 0, 8, 2.75) & ~rombo_m(P, 0, 8, 2.25) & R(P, -3.5, 5.5, 3.5, 10.5), ORO, 0.5)
    P.luz(G, rombo_m(P, 0, 8, 1.25) & ~R(P, -0.25, 7.75, 0.25, 8.25), "celA", surco=0)
    for x0, h in ((-5.375, 15.5), (-2.625, 19), (0.125, 20)):
        P.tono(R(P, x0, h - 3.75, x0 + 2.5, h - 3.5) | R(P, x0, 13.5, x0 + 2.5, 13.75), -1.4)
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def brasero():
    """Brasero de 6 × 8 × 6 studs (cubitos de 3/16): pie de obsidiana, fuste de mármol, cuenco de oro y fuego de sol."""
    L = Lzs(6, 8, 6, 1.5, 1201)
    B(L, -2.25, 0, -2.25, 2.25, 0.75, 2.25, OBS, -0.2), B(L, -1.5, 0.75, -1.5, 1.5, 1.5, 1.5, OBS, 0.3)
    B(L, -0.95, 1.5, -0.95, 0.95, 4.1, 0.95, MAR), B(L, -1.3, 2.6, -1.3, 1.3, 3.0, 1.3, ORO, 0.2)
    B(L, -1.7, 4.1, -1.7, 1.7, 4.7, 1.7, ORO, -0.8), B(L, -2.45, 4.7, -2.45, 2.45, 5.25, 2.45, ORO, 0.0), B(L, -3, 5.25, -3, 3, 6, 3, ORO, 0.6)
    B(L, -2.45, 5.8, -2.45, 2.45, 6.2, 2.45, "solA")
    for x0, z0, x1, z1, h in ((-1.9, -1.9, 0.2, 0, 7.1), (0, -0.4, 1.9, 1.7, 6.9), (-1.1, 0.4, 0.6, 1.9, 6.7), (-0.75, -0.95, 0.95, 0.75, 8.0)):
        B(L, x0, 6.2, z0, x1, h, z1, "solA")
    for lado in CUATRO:
        P = L.piel(lado)
        cenefa(P, 5.3, -3, 3, MAR, 1.5, ZIG, sobre=(ORO,))
    acabado(L)
    return pieza(P_(L.sin_piso()))


# ═══════════════ AFUERA ═══════════════
def pinta_lejos(L, mats, lados=TODO5, sem=5, f=0.9, paso=3):
    for lado in lados:
        P = L.piel(lado)
        a, b = plano(P, 1)
        M = P.mats(*mats)
        if lado == "arriba":
            P.tono(M, 0.6)
        else:
            P.tono(M & (np.floor(b / paso) % 2 == 0), -0.5 * f)
            n = ruido3((*P.n, 1), 6, sem)[..., 0]
            P.tono(M & (n > 0.62), -0.6 * f), P.tono(M & (n < 0.3), 0.5 * f)


def isla():
    """Isla flotante de 60 × 50 × 50 studs (cubitos de 1 stud): roca que se afila hacia abajo, losa de noche arriba y ruinas de mármol."""
    L = Lzs(60, 50, 50, 8.0, 1211)
    x, y, z = E(L, 4.0)
    _, yy, _ = E(L, 4.0)
    for i, (y0, y1, s) in enumerate(((0, 6, 0.14), (6, 12, 0.3), (12, 18, 0.48), (18, 24, 0.66), (24, 30, 0.84), (30, 34, 1.0))):
        _, ye, _ = E(L)
        M = ((x / 29) ** 2 + (z / 24.9) ** 2 < s * s * 1.02) & (ye >= y0) & (ye < y1)
        pone(L, M, "rocaC", -0.8 + 0.3 * i)
    B(L, -6, 0, -3, -2, 8, 1, "rocaC", -1.0), B(L, 8, 10, 4, 14, 20, 10, "rocaC", -0.4)
    _, ye, _ = E(L)
    pone(L, ((x / 29) ** 2 + (z / 24.9) ** 2 < 1.02) & (ye >= 34) & (ye < 36), NOC, 0.4)
    for bx in ((-30, 30, -5, -28, 36, 5), (28, 31, -3, 30, 36, 7), (-7, 31, 24, 5, 36, 25), (-3, 30, -25, 7, 36, -24)):       # salientes de la orilla
        B(L, *bx, "rocaC", 0.2)
        B(L, bx[0], 34, bx[2], bx[3], 36, bx[5], NOC, 0.4)
    # ruinas
    B(L, -18, 36, -8, 2, 38, 12, MAR, -0.2), B(L, -15, 38, -5, -1, 40, 9, MAR, 0.1)
    for cx, cz, h in ((-16, -6, 50), (-16, 8, 46), (0, 8, 50), (0, -6, 42)):
        B(L, cx - 1.5, 38, cz - 1.5, cx + 1.5, h, cz + 1.5, MAR, 0.4)
    B(L, -18, 48, -8, -14, 50, 10, MAR, 0.2), B(L, -18, 48, 6, 2, 50, 10, OBS, 0.4)
    B(L, 10, 36, -12, 22, 40, -4, MAR, -0.1), B(L, 13, 40, -10, 19, 44, -6, OBS, 0.2), B(L, 15, 44, -9, 17, 46, -7, ORO, 0.5)
    B(L, 12, 36, 8, 14, 43, 10, MAR, 0.3), B(L, -26, 36, 0, -23, 39, 3, MAR, -0.2)
    B(L, -8, 40, 1, -6, 41, 3, "solA")
    pinta_lejos(L, ("rocaC",), sem=11)
    pinta_lejos(L, (MAR, NOC), sem=12, f=0.5)
    ND.filos(L, TODO5, 0.9, 0.9, 1.3, mats=MIOS)
    return pieza(P_(L))


def templo():
    """Templo flotante de 40 × 60 × 40 studs (cubitos de 5/8): pirámide escalonada sobre roca, santuario de obsidiana y oro,
    y una cascada de luz celeste que baja por el frente y cae al vacío."""
    L = Lzs(40, 60, 40, 5.0, 1221)
    for i in range(5):
        hw = 4 + i * 3.75
        B(L, -hw, i * 4.4, -hw, hw, i * 4.4 + 4.4, hw, "rocaC", -0.8 + 0.25 * i)
    B(L, -20, 22, -20, 20, 24, 20, MAR, -0.2)
    for i, hw in enumerate((16.9, 13.75, 10.6, 7.5)):
        B(L, -hw, 24 + 6 * i, -hw, hw, 30 + 6 * i, hw, MAR, 0.1 * i)
    B(L, -5, 48, -5, 5, 54, 5, OBS, 0.3)
    B(L, -6.25, 54, -6.25, 6.25, 55.25, 6.25, ORO, 0.0), B(L, -3.75, 55.25, -3.75, 3.75, 57.5, 3.75, ORO, 0.4), B(L, -1.25, 57.5, -1.25, 1.25, 60, 1.25, ORO, 0.9)
    B(L, -1.9, 48, -5.1, 1.9, 52.5, -4.4, "celA")
    for i, hw in enumerate((16.9, 13.75, 10.6, 7.5)):
        B(L, -1.9, 24 + 6 * i, -hw - 0.625, 1.9, 30 + 6 * i, -hw, "celA")
        B(L, -1.9, 30 + 6 * i - 0.001, -hw, 1.9, 30 + 6 * i + 0.625, -hw + 3.1 + 0.625, "celA")
    B(L, -1.9, 24, -20, 1.9, 24.625, -16.9, "celA")
    B(L, -1.9, 9, -20.625, 1.9, 24, -20, "celA"), B(L, -1.25, 2, -20.625, 1.25, 9, -20, "celA")
    pinta_lejos(L, ("rocaC",), sem=21)
    pinta_lejos(L, (MAR,), sem=22, f=0.5, paso=2)
    for lado in CUATRO:
        P = L.piel(lado)
        for i, hw in enumerate((16.9, 13.75, 10.6, 7.5)):
            P.mat(R(P, -hw, 29.2 + 6 * i, hw, 30 + 6 * i), ORO, 0.0, sobre=(MAR,))
    ND.filos(L, TODO5, 0.9, 0.9, 1.3, mats=MIOS)
    return pieza(P_(L))


def escalera():
    """Escalera rota de 16 × 30 × 60 studs (cubitos de 1/2) que sube hacia +Z y no llega a ningún lado: peldaños sueltos de mármol entre zancas de obsidiana."""
    L = Lzs(16, 30, 60, 4.0, 1231)
    for i in range(12):
        if i in (4, 8):
            continue
        z0, y1 = -30 + 5 * i, 2.5 * (i + 1)
        g = 3.5 if i in (3, 7, 11) else 2.5
        dx = (0.5 if i == 5 else -0.5 if i == 9 else 0)
        B(L, -7 + dx, max(0, y1 - g), z0, 7 + dx, y1, z0 + 5, MAR, 0.1 * (i % 3))
        if i not in (5, 9):
            for s in (-1, 1):
                B(L, s * 7, max(0, y1 - g - 0.5), z0, s * 8, min(30, y1 + 1), z0 + 5, OBS, 0.2)
    B(L, -4, 6, -9, -1, 8, -6.5, MAR, -0.3), B(L, 2, 13, 11, 5, 15, 13.5, MAR, -0.3), B(L, -6, 0, 6, -3, 2, 9, MAR, -0.5)       # pedazos que flotan
    B(L, -5, 0, -30, 5, 1.5, -22, "rocaC", -0.6)
    for lado in ("arriba", "frente"):
        P = L.piel(lado)
        a, b = AB(P)
        if lado == "arriba":
            P.mat((np.abs(a) < 6.5) & ((b + 30) % 5 < 0.5), ORO, 0.2, sobre=(MAR,))
    pinta_lejos(L, (MAR,), sem=31, f=0.5, paso=2)
    ND.filos(L, TODO5, 0.9, 0.9, 1.3, mats=MIOS)
    return pieza(P_(L))


def nube():
    """Banco de nubes doradas de 72 × 12 × 40 studs (cubitos de 1/2): bloques planos y escalonados, crema con crestas casi blancas. Sin luz."""
    L = Lz(144, 24, 80, 1241, mx=1, my=1, k=4.0)
    for x0, z0, x1, z1, y0, y1, t in ((-72, -30, 50, 34, 0, 8, -0.8), (-40, -40, 72, 20, 0, 6, -1.2), (-60, 20, 20, 40, 0, 5, -1.4), (-52, -18, 20, 26, 8, 14, 0.2), (0, -30, 56, 10, 6, 12, -0.1),
                                      (-36, -8, 0, 16, 14, 20, 1.0), (16, -22, 40, 2, 12, 18, 0.9), (-24, -2, -8, 10, 20, 24, 1.8), (-66, -6, -52, 14, 8, 11, 0.3), (40, 10, 62, 28, 6, 10, 0.1)):
        L.cj(x0, y0, z0, x1, y1, z1, "nubeO", t)
    for lado in TODO5:
        P = L.piel(lado)
        M = P.mats("nubeO")
        if lado == "arriba":
            P.tono(M, 0.9)
            P.tono(M & (ruido3((*P.n, 1), 8, 4)[..., 0] > 0.6), 0.6)
        else:
            a, b = plano(P, 1)
            P.tono(M & (np.floor(b / 2) % 3 == 0), -0.5)
    ND.filos(L, TODO5, 0.8, 0.8, 1.2, mats=("nubeO",))
    L.esconder("abajo", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso()))


def arco_regreso():
    """Portal de regreso de 24 × 26 × 8 studs: marco redondo de mármol y oro, hueco de 14 × 18 a ras de piso.
    La cara de adentro (−Z, en z = −4) es plana: todo su adorno va pintado. Los contrafuertes salen por detrás (+Z)."""
    L = Lzs(24, 26, 8, 2.0, 1251)
    G = L.gemelo()
    x, y, z = E(L, 1.0, (0, 14, 0))
    xx, yy, zz = E(L)
    cuerpo = ((np.hypot(x, y) < 12) | ((yy < 14) & (np.abs(xx) < 12))) & (yy >= 0)
    pone(L, cuerpo & (zz >= -4) & (zz < 1), MAR)
    for s in (-1, 1):
        B(L, s * 7, 0, 1, s * 12, 6, 4, MAR, -0.2), B(L, s * 7.5, 6, 1, s * 11.5, 12, 2.5, MAR, 0.0), B(L, s * 7, 0, 1, s * 12, 1.5, 4, OBS, -0.2)
    B(L, -3, 19, 1, 3, 24, 2.5, MAR, 0.1), B(L, -1.5, 20, 2.5, 1.5, 23, 3.5, ORO, 0.2)
    Q(L, -7, 0, -5, 7, 18, 5)
    marmolear(L, CUATRO, 2.0, (2.5, 5), f=0.5, vetas=2)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = AB(P, cen=(0, 14))
        rr = np.hypot(a, b)
        fr = lado == "frente"
        if fr:
            P.mat(R(P, -12, 0, 12, 1.5), OBS, -0.2, sobre=(MAR,))
            cenefa(P, 0.15, -12, 12, ORO, 0.1, GANCHO, sobre=(OBS,), sep=2)
        arcoM = ((rr >= 10.75) & (rr < 11.5) & (b >= 0)) | ((np.abs(a) >= 10.75) & (np.abs(a) < 11.5) & (b < 0) & (b > -12.5))
        P.mat(arcoM, ORO, 0.2, sobre=(MAR,))
        P.mat(R(P, -8, 0, 8, 19) & ~R(P, -7.5, 0, 7.5, 18.5), ORO, 0.3, sobre=(MAR,))
        P.mat(R(P, -8.75, 1.5, 8.75, 19.75) & ~R(P, -8, 0, 8, 19), OBS, 0.0, sobre=(MAR,))
        if fr:
            sol_p(P, 0, 22.25, 1.25, (1.5, 0.75), 8, 0.4, ORO, 0.6, sobre=(MAR,))
            for s in (-1, 1):
                Mg = P.hoja()
                for y0 in (6.5, 9, 11.5):
                    Mg |= R(P, s * 9.9 - 0.5, y0, s * 9.9 + 0.5, y0 + 1.5) & ~R(P, s * 9.9 - 0.25, y0 + 0.5, s * 9.9 + 0.25, y0 + 1.0)
                P.luz(G, Mg, "celA", surco=-1.2, sobre=(MAR,))
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


# ═══════════════ LA ENTRADA (refugio) ═══════════════
def puerta_sellos():
    """Puerta de los Ocho Sellos de 40 × 38 × 12 studs: muro escalonado de arenisca y obsidiana comido por enredaderas, con un hueco
    redondo de verdad (radio 13, centro a 14 de alto, piso del paso a 2). El disco (28 de diámetro, 3 de grueso) va en el canal de z = −4.5 a −1,
    apoyado en el piso, y rueda de lado: la cara del muro (z = −1) es lisa de 0 a 28.5 de alto. Dos braseros de oro sobre los pilones."""
    L = Lzs(40, 38, 12, 2.0, 1261)
    r = L.r
    G = L.gemelo()
    PD = "piedra"
    B(L, -20, 0, -1, 20, 29, 3, PD)                              # muro
    B(L, -20, 0, -6, 20, 2, -4.5, PD, -0.3)                      # bordillo del canal
    B(L, -20, 0, 3, 20, 2, 6, PD, -0.3)                          # umbral por detrás
    B(L, -14.5, 28.5, -2, 14.5, 30, 3.5, OBS, 0.0)               # dintel de obsidiana (arriba de la franja lisa)
    B(L, -10, 30, -1.5, 10, 32.5, 3, PD, 0.2), B(L, -10.5, 32.5, -2, 10.5, 33.25, 3.5, OBS, 0.2)
    B(L, -6, 33.25, -1.5, 6, 36, 3, PD, 0.4), B(L, -6.5, 36, -2, 6.5, 36.75, 3.5, ORO, 0.0), B(L, -3, 36.75, -1.5, 3, 38, 3, ORO, 0.5)
    for s in (-1, 1):
        B(L, s * 14, 0, 3, s * 20, 22, 6, PD, -0.2), B(L, s * 15, 22, 3, s * 19, 27, 4.5, PD, 0.0)        # contrafuertes
        B(L, s * 14, 28.5, -2, s * 20, 29.5, 4, OBS, 0.0)        # pilones
        B(L, s * 14.5, 29.5, -1.5, s * 19.5, 32, 3.5, PD, 0.3), B(L, s * 14, 32, -2, s * 20, 32.75, 4, OBS, 0.2)
        B(L, s * 15.5, 32.75, -0.5, s * 18.5, 33.5, 2.5, ORO, -0.6), B(L, s * 14.75, 33.5, -1.25, s * 19.25, 34.5, 3.25, ORO, 0.3)     # brasero de oro
        B(L, s * 15.25, 34.25, -0.75, s * 18.75, 35, 2.75, "solA"), B(L, s * 15.75, 35, -0.5, s * 17.75, 36.5, 2, "solA"), B(L, s * 16.5, 36.5, 0.25, s * 17.5, 38, 1.25, "solA")
    x, y, z = E(L, 1.0, (0, 14, 0))
    xx, yy, zz = E(L)
    pone(L, (np.hypot(x, y) < 13) & (yy >= 2) & (zz > -1.1), None)        # el hueco: de verdad abierto
    for bx in ((-13.5, 30, -10, 31.75), (10, 30, 12.5, 32), (6, 33.25, 9, 34.75), (-20, 26, -17.5, 28.5)):       # matas arriba (fuera de la franja)
        z0 = 3 if bx[3] < 29 else -2.25
        L.mata(c(L, bx[0]), c(L, bx[1]), c(L, z0), c(L, bx[2]), c(L, bx[3]), c(L, z0 + 2), "hoja")
    # pintura
    for lado in CUATRO:
        P = L.piel(lado)
        sillares(P, r, c(L, 2.5), (c(L, 3.5), c(L, 7)), ("piedra",))
        mugre(P, c(L, 3))
    sillares(L.piel("arriba"), r, c(L, 3), (c(L, 3), c(L, 6)), ("piedra",), fuerza=0.8)
    P = L.piel("frente")
    a, b = AB(P, cen=(0, 14))
    rr = np.hypot(a, b)
    P.mat((rr >= 13) & (rr < 15.25) & (b > -12.2), OBS, 0.0, sobre=("piedra",))
    P.mat((rr >= 15.25) & (rr < 15.75) & (b > -12.2), ORO, -0.2, sobre=("piedra",))
    seg = np.floor((np.arctan2(b, a) + math.pi) / (math.pi / 12)).astype(int)
    P.tono((rr >= 13) & (rr < 15.25) & (seg % 2 == 0), 0.9)
    friso(P, 28.7, -14.5, 14.5, ORO, 0.0, 1.0, 1.5, sobre=(OBS,))
    for s in (-1, 1):
        # esquinas de arriba: escalera de obsidiana pintada que acompaña al aro
        for k in range(4):
            P.mat(R(P, min(s * (13 + k * 1.75), s * 20), 27 - k * 2.5, max(s * (13 + k * 1.75), s * 20), 28.5 - k * 2.5 + 1.0) & (rr > 16.5), "piedraOscura", -0.3, sobre=("piedra",))
        panel(P, s * 17.25 - 1.5, 8, s * 17.25 + 1.5, 13, sobre=("piedra", "piedraOscura"))
        panel(P, s * 17 - 1.75, 29.75, s * 17 + 1.75, 31.75, sobre=("piedra",), punto=False)
    sol_p(P, 0, 34.6, 0.75, (1.1, 0.5), 8, 0.3, ORO, 0.4, sobre=("piedra",))
    P.mat(R(P, -10, 30.5, 10, 32) & ~R(P, -9.5, 30.9, 9.5, 31.6), "piedraOscura", 0.0, sobre=("piedra",))
    cenefa(P, 0.4, -20, 20, "piedraOscura", -0.6, GANCHO, sobre=("piedra",), sep=2)
    # enredaderas (pintadas: la franja queda lisa)
    for lado in ("frente", "atras", "der", "izq"):
        P = L.piel(lado)
        escurre(P, r, (0, 0, 2, 4, 6, 9, 14, 22, 30), 1.0, celda=c(L, 3), corte=0.5, sobre=("piedra", "piedraOscura"))
    tapete(L.piel("arriba"), r, 0.5, sobre=("piedra",), orilla=1.0)
    acabado(L, G)
    return pieza(P_(L.sin_piso()), P_(G))


def disco_sellos():
    """Disco de los sellos de 28 × 28 × 3 studs, origen en su centro: rueda de piedra con ocho marcos vacíos de 4 × 4 en círculo
    (radio 9.5, hundidos 0.5: el fondo queda en z = −1) y un sol apagado al centro."""
    L = Lzs(28, 28, 3, 2.0, 1271)
    r = L.r
    x, y, z = E(L, 1.0, (0, 14, 0))
    xx, yy, zz = E(L, None, (0, 14, 0))
    pone(L, (np.hypot(x, y) < 14) & (np.abs(zz) < 1.5), MAR, -0.6)
    cen = []
    for i in range(8):
        an = math.radians(90 - 45 * i)
        ex, ey = 9.5 * math.cos(an), 9.5 * math.sin(an)
        ex, ey = round(ex * 4) / 4, round(ey * 4) / 4
        cen.append((ex, ey))
        Q(L, ex - 2, 14 + ey - 2, -1.6, ex + 2, 14 + ey + 2, -1.0)
    P = L.piel("frente")
    a, b = AB(P, cen=(0, 14))
    rr, q = np.hypot(a, b), np.arctan2(b, a)
    sillares(P, r, c(L, 3.5), (c(L, 4), c(L, 8)), (MAR,), fuerza=0.6)
    P.mat((rr >= 12.5) & (rr < 13.5), OBS, 0.0, sobre=(MAR,))
    seg = np.floor((q + math.pi) / (math.pi / 16)).astype(int)
    P.mat((rr >= 12.75) & (rr < 13.25) & (seg % 2 == 0), ORO, 0.0, sobre=(OBS,))
    for ex, ey in cen:
        M = R(P, ex - 2.5, 14 + ey - 2.5, ex + 2.5, 14 + ey + 2.5) & ~R(P, ex - 2, 14 + ey - 2, ex + 2, 14 + ey + 2)
        P.mat(M, ORO, 0.2)
        P.mat(R(P, ex - 2, 14 + ey - 2, ex + 2, 14 + ey + 2), OBS, -0.8)
    # sol apagado
    S = sol_p(P, 0, 14, 2.25, (2.8, 1.3), 8, 0.6, OBS, 0.6, ojo=None)
    P.tono(crece(S, 1) & ~S, -1.2)
    P.mat((rr < 2.0), MAR, -0.8), P.mat(rr < 1.25, OBS, -0.6)
    P.mat((rr >= 5.25) & (rr < 5.75), ORO, -0.4, sobre=(MAR,))
    grieta(P, r, c(L, -6), c(L, 3), 40, 0.5, 1.0, -2.6, 1), grieta(P, r, c(L, 7), c(L, 24), 30, -0.2, -1.0, -2.6, 1)
    Pa = L.piel("atras")
    sillares(Pa, r, c(L, 3.5), (c(L, 4), c(L, 8)), (MAR,), fuerza=0.6)
    a2, b2 = AB(Pa, cen=(0, 14))
    Pa.mat((np.hypot(a2, b2) >= 12.5) & (np.hypot(a2, b2) < 13.5), OBS, 0.0, sobre=(MAR,))
    for lado in ("der", "izq", "arriba", "abajo"):
        Q_ = L.piel(lado)
        Q_.mat(Q_.ok, OBS, -0.2)
    acabado(L, None, CUATRO + ("arriba",), 0.8)
    return pieza(P_(L, (0, -112, 0)))


def escalon_sellos():
    """Escalón de 30 × 1 × 10 studs: laja de arenisca gastada, con junta y un poco de verde."""
    L = Lzs(30, 1, 10, 2.0, 1281)
    r = L.r
    B(L, -15, 0, -5, 15, 1, 5, "piedra")
    Q(L, -15, 0.5, -5, -12, 1.1, -4.25), Q(L, 9, 0.5, -5, 15, 1.1, -4.5)
    P = L.piel("arriba")
    sillares(P, r, c(L, 5), (c(L, 5), c(L, 9)), ("piedra",), fuerza=0.8)
    tapete(P, r, 0.3, sobre=("piedra",), orilla=1.0)
    for lado in CUATRO:
        P = L.piel(lado)
        sillares(P, r, c(L, 1), (c(L, 5), c(L, 9)), ("piedra",), fuerza=0.7)
        P.tono(P.ok, -0.6)
    acabado(L)
    return pieza(P_(L.sin_piso()))


TOPES = dict(LosaNoche=220, LosaEstrella=260, LosaNocheRota=260, Junta=160, SelloSol=1200, BarandalCielo=700, BarandalRoto=700, EsquinaCielo=2000,
             ColumnaCielo=1300, ColumnaCieloRota=800, Pedestal=700, EmblemaPiedra=180, EmblemaAlba=180, EmblemaFaraon=180, EmblemaAutomata=180, EmblemaGuerra=180,
             EmblemaFenix=180, EmblemaLeviatan=180, EmblemaDragon=180, Trono=2800, CaraCaida=1500, ManoCaida=900, BraseroCielo=450, IslaCielo=900, TemploCielo=1000,
             EscaleraCielo=700, NubeOro=420, ArcoRegreso=1200, PuertaSellos=3000, DiscoSellos=1800, EscalonSellos=200)
MEDIDAS = dict(LosaNoche=(16, 0.5, 16), LosaEstrella=(16, 0.5, 16), LosaNocheRota=(16, 0.5, 16), Junta=(4, 0.5, 16), SelloSol=(48, 0.5, 48), BarandalCielo=(32, 7, 4), BarandalRoto=(32, 7, 6),
               EsquinaCielo=(20, 34, 20), ColumnaCielo=(10, 26, 10), ColumnaCieloRota=(10, 12, 10), Pedestal=(8, 9, 8), Trono=(54, 44, 16), CaraCaida=(26, 18, 20), ManoCaida=(14, 20, 12),
               BraseroCielo=(6, 8, 6), IslaCielo=(60, 50, 50), TemploCielo=(40, 60, 40), EscaleraCielo=(16, 30, 60), NubeOro=(72, 12, 40), ArcoRegreso=(24, 26, 8), PuertaSellos=(40, 38, 12),
               DiscoSellos=(28, 28, 3), EscalonSellos=(30, 1, 10), **{"Emblema" + n: (4, 4, 0.8) for n in ORDEN})
GRUESO = dict()          # emblemas que necesitan silueta en bloques gordos para caber en su tope
PIEZAS = {
    "LosaNoche": lambda: losa("noche"), "LosaEstrella": lambda: losa("estrella"), "LosaNocheRota": lambda: losa("rota"), "Junta": junta, "SelloSol": sello_sol,
    "BarandalCielo": barandal, "BarandalRoto": lambda: barandal(True), "EsquinaCielo": esquina, "ColumnaCielo": columna, "ColumnaCieloRota": lambda: columna(True), "Pedestal": pedestal,
    **{"Emblema" + n: (lambda n=n: emblema(n, GRUESO.get(n, 1))) for n in ORDEN},
    "Trono": trono, "CaraCaida": cara_caida, "ManoCaida": mano_caida, "BraseroCielo": brasero, "IslaCielo": isla, "TemploCielo": templo, "EscaleraCielo": escalera, "NubeOro": nube,
    "ArcoRegreso": arco_regreso, "PuertaSellos": puerta_sellos, "DiscoSellos": disco_sellos, "EscalonSellos": escalon_sellos,
}


def revisar(ficha):
    t = resumen(ficha, TOPES)
    mal = []
    for n, a in t.items():
        tam = [h - l for l, h in zip(a["lo"], a["hi"])]
        for e, (v, q) in enumerate(zip(tam, MEDIDAS[n])):
            if abs(v - q) > max(q * 0.06, 0.06):
                mal.append(f"{n}: {'xyz'[e]} mide {v:.2f}, se pidió {q}")
        if a["tri"] > TOPES[n]:
            mal.append(f"{n}: {a['tri']} triángulos, tope {TOPES[n]}")
    print("\n".join(["REVISAR:"] + mal) if mal else "medidas y triángulos: bien")


if __name__ == "__main__":
    import time
    t0 = time.time()
    args = [a for a in sys.argv[1:]]
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Atrio_tmp"
    revisar(hacer("Atrio", PIEZAS, TOPES, carpeta, solo))
    print(f"{time.time() - t0:.0f} s")
