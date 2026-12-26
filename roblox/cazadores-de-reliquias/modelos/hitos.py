"""Los hitos de la selva: acueducto roto, puentes, ceiba gigante, zigurat, estela y la puerta verde. Un modelo: `Hitos`.

Uso: hitos.py [carpeta] [Pieza,Pieza…]     (sin argumentos escribe sal/Hitos.glb/.json con todo)
Con lista de piezas escribe en sal/Hitos_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.

ESCALA: el modelo crece ×2 en el juego. Con k = 1 un cubito mide 1/4 de stud DEL JUEGO (4 cubitos = 1 stud del juego);
la copa de la ceiba va con k = 2 (cubos de medio stud). Todas las medidas de los comentarios son del juego.
El relieve se pinta; sólo se esculpe lo que cambia la silueta. Herramientas de ruinas.py (bloques, greca, musgo) y naturaleza.py (hojas, corteza)."""
import sys
import math
from fundicion import *          # trae ruinas.py entero (Lz, Piel, sillares, escurre, tapete, liana_p, greca, Mod…) y ejes/plano
import nido as ND                # filos
import naturaleza as NA          # pinta_hojas, pinta_corteza

material("ceiba", Material(["#211F33", "#2E3642", "#43564C", "#5E7559", "#7D926A", "#9CAD80", "#B9C598", "#D4DBB3", "#ECEFD0"], 4, 0, 0.95, 0.7, 0.9))
material("boca", Material(["#081A1F", "#0C2628", "#123532", "#1A463D", "#24594A"], 1, 0, 1.0, 0.4, 0.3))
material("hongo", Material(["#6E2F14", "#A2521A", "#CF7F2A", "#EBAA4C", "#F8D182", "#FFF0C0"], 3, 0, 0.9, 0.4, 0.8))
material("oroViejoH", Material(["#3E2608", "#62400E", "#8A5E16", "#AE7D20", "#C99A30", "#DDB54A", "#EBCF72", "#F6E6A6"], 3, 0.18, 0.55, 0.6, 1.0))
material("fuegoH", Material(luz="#FF9A2A", derrame=3, fuerza=0.45))
material("fuegoHC", Material(luz="#FFE08A", derrame=1, fuerza=0.3))
ORO = "oroViejoH"
PIEDRA = ("piedra", "piedraOscura")
TODO5 = CUATRO + ("arriba",)


# ───────────── ayudas ─────────────
def dilata(M, n=1):
    for _ in range(n):
        D = M.copy()
        D[1:] |= M[:-1]
        D[:-1] |= M[1:]
        D[:, 1:] |= M[:, :-1]
        D[:, :-1] |= M[:, 1:]
        M = D
    return M


def vieja(L, alto=(6, 9), ancho=(12, 24), lados=CUATRO, filas=None, tapa=True, mug=8, musgo=1.2, tapa_m=0.5, largo=(0, 1, 2, 3, 5, 7, 10, 14), corte=0.42, grietas=3):
    """Arenisca vieja: sillares pintados, mugre al pie, grietas, musgo que escurre."""
    r = L.r
    acabar(L, r, alto, ancho, lados, filas, tapa, mug)
    for lado in lados:
        P = L.piel(lado)
        a0, b0 = P.c0
        for _ in range(grietas):
            grieta(P, r, int(r.integers(-a0 + 4, P.n[0] - a0 - 4)), int(r.integers(P.n[1] // 3, P.n[1] - b0 - 2)), int(r.integers(12, 30)), r.uniform(-0.5, 0.5))
    if musgo:
        verde(L, r, musgo, tapa_m, lados, largo, corte)


def lianas(L, lado, lista):
    P = L.piel(lado)
    for a, b, l in lista:
        liana_p(P, L.r, a, b, l)


def _g(t):
    return letras(t)


GLIFOS7 = [_g("#######\n#.....#\n#.###.#\n#.###.#\n#.###.#\n#.....#\n#######"), None, _g("...#...\n..#.#..\n.#...#.\n#..#..#\n.#...#.\n..#.#..\n...#..."),
           _g("#######\n.......\n.#####.\n.......\n..###..\n.......\n...#...")]
GLIFOS5 = [_g("#####\n#...#\n#.#.#\n#...#\n#####"), None, _g("..#..\n.#.#.\n#...#\n.#.#.\n..#.."), _g("#####\n.....\n.###.\n.....\n..#..")]


def glifos(P, G, b, xs, tam=7, vivos=None, tipos=None, zona=None):
    """Fila de glifos chicos a la altura b: unos encendidos (luz) y otros apagados (sólo el surco pintado). tam 5 o 7 (o 10/14: al doble)."""
    k = 2 if tam >= 10 else 1
    base = GLIFOS7 if tam // k >= 7 else GLIFOS5
    n = 7 if tam // k >= 7 else 5
    for i, a in enumerate(xs):
        t = (tipos[i % len(tipos)] if tipos else i) % 4
        D = s_espiral(n, 1, i % 4) if t == 1 else base[t]
        D = np.kron(D, np.ones((k, k), bool)).astype(bool)
        M = P.pon(D, a, b + D.shape[0] / 2)
        if zona is not None:
            M &= zona
        if vivos is None or i in vivos:
            P.luz(G, M, surco=-2.2, sobre=PIEDRA)
        else:
            P.tono(M & P.mats(*PIEDRA), -3.0)
            S = np.zeros_like(M)
            S[:, :-1] = M[:, 1:]
            P.tono(S & ~M & P.mats(*PIEDRA), 0.9)


def pon_s(P, D, ac, bc):
    """Como Piel.pon pero recorta lo que se sale de la hoja (para dibujos a caballo en la orilla)."""
    M = P.hoja()
    Q = D[::-1].T if P.eje != 1 else D.T
    a0, b0 = int(round(ac + P.c0[0] - Q.shape[0] / 2)), int(round(bc + P.c0[1] - Q.shape[1] / 2))
    a1, b1 = min(P.n[0], a0 + Q.shape[0]), min(P.n[1], b0 + Q.shape[1])
    c0, d0 = max(0, a0), max(0, b0)
    if a1 > c0 and b1 > d0:
        M[c0:a1, d0:b1] |= Q[c0 - a0:a1 - a0, d0 - b0:b1 - b0]
    return M


def cara_p(P, G, a, b, w=10, ojos=True, mat=PIEDRA):
    """Cara de coloso pintada (ceño, nariz, boca) con ojos de luz. (a, b) = centro; w = ancho."""
    D = letras("""
##########
#........#
.###..###.
.#oo..oo#.
....##....
....##....
...####...
..........
..######..
..#....#..
""".replace("o", "."))
    O = letras("""
..........
..........
..........
..##..##..
""")
    k = max(1, w // 10)
    D, O = np.kron(D, np.ones((k, k), bool)).astype(bool), np.kron(O, np.ones((k, k), bool)).astype(bool)
    M = pon_s(P, D, a, b)
    P.tono(M & P.mats(*mat), -2.8)
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]
    P.tono(S & ~M & P.mats(*mat), 0.9)
    if ojos:
        Mo = pon_s(P, O, a, b + (D.shape[0] - O.shape[0]) / 2)
        P.luz(G, Mo, surco=0, sobre=mat)


def hueco_arco(L, cx, y0, w, yk, z0, z1, paso=4, mat=None, tono=0.0):
    """Hueco con arco de medio punto en escalones: ancho 2·w centrado en cx, de y0 hasta la clave yk. Regresa las cajas (centradas)."""
    cajas = []
    ya = yk - w                       # arranque del arco
    if ya > y0:
        cajas.append((cx - w, y0, z0, cx + w, ya, z1))
    y = max(ya, y0)
    while y < yk:
        h = min(paso, yk - y)
        yc = y + h / 2 - ya
        ww = int(round(math.sqrt(max(0, w * w - yc * yc)) / 2)) * 2
        if ww > 0:
            cajas.append((cx - ww, y, z0, cx + ww, y + h, z1))
        y += h
    for c in cajas:
        L.cj(max(c[0], -L.cx), c[1], c[2], min(c[3], L.m.shape[0] - L.cx), c[4], c[5], mat, tono)
    return cajas


def dovelas(L, lado, cx, ya, w, g=6, n=13):
    """Pinta las dovelas alrededor de un arco (centro cx, arranque ya, medio ancho w): banda clara con juntas radiales."""
    P = L.piel(lado)
    a, b = plano(P, 1)
    s = 1 if lado == "frente" else -1
    d = np.hypot(a - cx * 1, b - ya)
    arriba = (b >= ya) & (d >= w - 1) & (d < w + g + 2)
    jamba = (b < ya) & (np.abs(a - cx) >= w - 1) & (np.abs(a - cx) < w + g)
    M = (arriba | jamba) & P.mats("piedra")
    P.tono(M, 0.9)
    ang = np.arctan2(b - ya, a - cx)
    q = np.floor(ang / (math.pi / n))
    J = np.zeros(P.n, bool)
    J[1:] |= q[1:] != q[:-1]
    J[:, 1:] |= (q[:, 1:] != q[:, :-1])
    P.tono(M & arriba & J, -2.6)
    P.tono(arriba & P.mats("piedra") & (d >= w + g) & (d < w + g + 2), -2.0)
    P.tono(jamba & P.mats("piedra") & ((np.floor(b) % 8) == 0), -2.4)


def mata_cuelga(L, x, y, z, w, l, d=3):
    """Copete que cuelga: bloque ancho arriba y tira más angosta abajo."""
    L.mata(x, y - 3, z, x + w, y, z + d)
    if l > 3:
        L.mata(x + 1, y - l, z, x + max(2, w // 2), y - 3, z + max(2, d - 1))


# ═════════════ EL ACUEDUCTO ═════════════
# Un tramo mide 24 studs (96 cubitos). Medio pilar a cada lado (3.5 studs), hueco libre 17 × 22, segundo piso de arquitos ciegos y arriba el canal
# (hueco para el agua de 3.5 de ancho, fondo a y = 31.5). Fondo del cuerpo ±3.25; zócalo, impostas y cornisas a ±4 (8 studs en total).
CAN_Y, CAN_W = 126, 7          # fondo del canal (31.5 studs) y medio ancho del hueco (1.75 studs)


def _cuerpo_acueducto(L, x0, x1):
    """El alzado completo de x0 a x1 (sin huecos): cuerpo, cornisas y canal."""
    L.cj(x0, 0, -13, x1, 120, 13)
    L.cj(x0, 96, -15, x1, 100, 15, "piedra", 0.4)          # cornisa del primer piso
    L.cj(x0, 118, -16, x1, 122, 16, "piedra", 0.5)         # cornisa bajo el canal
    L.cj(x0, 122, -15, x1, CAN_Y, 15)                      # fondo del canal
    L.cj(x0, CAN_Y, -15, x1, 136, -CAN_W)                  # bordes
    L.cj(x0, CAN_Y, CAN_W, x1, 136, 15)
    L.cj(x0, 133, -16, x1, 136, -CAN_W, "piedra", 0.4)
    L.cj(x0, 133, CAN_W, x1, 136, 16, "piedra", 0.4)


def _pilar_acueducto(L, x0, x1):
    L.cj(x0, -10, -16, x1, 10, 16, "piedra", -0.3)         # zócalo (baja 2.5 studs: el fondo del estanque queda más abajo que el suelo)
    L.cj(x0, 10, -15, x1, 14, 15, "piedra", 0.2)
    L.cj(x0, 50, -16, x1, 56, 16, "piedra", 0.5)           # imposta


def _pie_mojado(L):
    """El pedazo de pilar bajo el suelo (y < 0): piedra mojada y musgo."""
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        Z = (b < 0) & P.mats(*PIEDRA)
        P.tono(Z, -1.4)
        g = gordo(L.r, P.n, 2)
        P.mat(Z & ((g > 0.5) | ((b >= -2) & (g > 0.25))), "hoja", np.where(g > 0.75, -0.6, -1.8).astype(np.float32))


def _arquitos(L, G, xs, x0, x1):
    """Segundo piso: arquitos ciegos hundidos (en las dos caras) y, entre ellos, glifos."""
    for cx in xs:
        for z0, z1 in ((-13, -11), (11, 13)):
            if cx - 9 >= x0 and cx + 9 <= x1:
                hueco_arco(L, cx, 102, 8, 116, z0, z1, paso=3)

    def pinta():
        for lado in ("frente", "atras"):
            P = L.piel(lado)
            s = 1 if lado == "frente" else -1
            for cx in xs:
                if cx - 9 >= x0 and cx + 9 <= x1:
                    Z = P.rect(s * cx - 8, 102, s * cx + 8, 116) & (np.abs(P.d - (L.cz + (-11 if lado == "frente" else 10))) <= 1)
                    P.tono(Z, -1.3)
                    P.mat(Z & P.rect(s * cx - 8, 102, s * cx + 8, 103), "hoja", 1.0)
    return pinta


def _pinta_canal(L):
    """El fondo del canal: piedra mojada, verdín."""
    P = L.piel("arriba")
    a, b = plano(P, 1)
    Z = (np.abs(b) < CAN_W) & P.mats("piedra")
    P.tono(Z, -1.6)
    g = gordo(L.r, P.n, 2)
    P.mat(Z & (g > 0.45), "hoja", np.where(g > 0.75, -1.0, -2.0).astype(np.float32))


def acueducto_arco():
    L = Lz(96, 136, 32, 201, mx=2, my=4, mz=2, bajo=10)
    r = L.r
    G = L.gemelo(0.2)
    _cuerpo_acueducto(L, -48, 48)
    _pilar_acueducto(L, -48, -34), _pilar_acueducto(L, 34, 48)
    hueco_arco(L, 0, 0, 34, 88, -18, 18)
    L.cj(-4, 86, -15, 4, 96, 15, ORO, -0.6)                # la clave, de oro viejo gastado
    pinta = _arquitos(L, G, (-32, 0, 32), -48, 48)
    # desgaste: mordidas en cornisas y bordes del canal
    L.quita(-30, 131, -18, -18, 138, -12), L.quita(8, 133, 12, 22, 138, 18), L.quita(-10, 96, -16, -2, 100, -13), L.quita(22, 118, 13, 34, 122, 17), L.quita(-48, 0, -17, -40, 6, -14)
    vieja(L, (6, 8), (12, 22), filas=[-10, 0, 10, 14] + list(range(22, 50, 7)) + [50, 56] + list(range(64, 96, 8)) + [96, 100, 109, 118, 122, 129, 133, 136], musgo=0, grietas=4)
    for lado in ("frente", "atras"):
        dovelas(L, lado, 0, 54, 34)
        P = L.piel(lado)
        for a in (-48, 48):
            cara_p(P, G, a, 34, 20, ojos=False)
        Pk = L.piel(lado, L.b(-4, 86, -16, 4, 96, 16))
        Pk.tono(Pk.rect(-4, 86, 4, 96) & ~Pk.rect(-3, 87, 3, 95), -1.6)
        glifos(P, G, 105, (-16, 16), 7, vivos=(0,) if lado == "frente" else (1,), tipos=(0, 1) if lado == "frente" else (3, 2))
        greca(P, 89, -44, 44, 8, 5, -1.8)
    pinta()
    _pinta_canal(L)
    _pie_mojado(L)
    verde(L, r, 1.5, 0.6, CUATRO, (0, 1, 2, 3, 5, 8, 12, 18, 26), 0.4)
    lianas(L, "frente", ((-44, 118, 40), (-37, 96, 30), (40, 118, 52), (12, 96, 9), (-20, 96, 11), (30, 133, 12)))
    lianas(L, "atras", ((-42, 118, 46), (38, 96, 34), (44, 118, 30), (-8, 96, 10), (20, 133, 10)))
    # verde en bloque: copetes en el canal y cortinas que cuelgan dentro del arco y por las caras
    L.mata(-48, 136, -16, -34, 139, -11), L.mata(14, 136, 10, 30, 139, 16), L.mata(-26, 100, 13, -12, 103, 16)
    mata_cuelga(L, -24, 84, -8, 5, 20, 4), mata_cuelga(L, 15, 80, 3, 4, 13, 4), mata_cuelga(L, 26, 70, -12, 4, 15, 3)
    mata_cuelga(L, 36, 120, -16, 6, 16, 3), mata_cuelga(L, -40, 98, 13, 6, 12, 3)
    return pieza(P_(L.sin_piso()), P_(G))


def acueducto_fin():
    """El tramo roto: medio pilar en +X (x = 4.5…8 studs) y el canal volando hacia −X hasta x ≈ −8."""
    L = Lz(64, 136, 32, 203, mx=2, my=4, mz=2, bajo=10)
    r = L.r
    G = L.gemelo(0.2)
    _cuerpo_acueducto(L, -32, 32)
    _pilar_acueducto(L, 18, 32)
    hueco_arco(L, -16, 0, 34, 88, -18, 18)                  # el arco que seguía (su centro quedaría en x = −16)
    # la rotura: escalera invertida; de cada piso queda menos hacia abajo
    for y0, y1, x in ((54, 76, 8), (76, 88, 2), (88, 96, -4), (96, 106, -10), (106, 118, -6), (118, 122, -14)):
        L.quita(-34, y0, -18, x, y1, 18)
    L.quita(4, 62, -18, 12, 70, 0), L.quita(-10, 100, 0, -4, 110, 18), L.quita(-14, 110, -18, -8, 118, -4)
    # el canal a mordidas: el fondo llega más lejos que los bordes; bloques a punto de caer
    L.quita(-34, 122, -18, -26, 140, -2), L.quita(-34, 122, 9, -30, 140, 18), L.quita(-34, CAN_Y + 4, -18, -22, 140, -6), L.quita(-34, 131, 6, -18, 140, 18)
    L.quita(-34, CAN_Y, 6, -27, 140, 18), L.quita(-22, 133, -18, -12, 140, -12), L.quita(-34, 122, -3, -31, CAN_Y, 2)
    L.cj(-30, 114, -11, -22, 122, -3, "piedra", -0.4)        # bloque colgando bajo la punta
    L.cj(-24, 110, 4, -17, 118, 12, "piedra", 0.3)
    L.quita(18, 0, -17, 26, 5, -14), L.quita(26, 50, 14, 32, 56, 17), L.quita(6, 133, 12, 16, 138, 18)
    pinta = _arquitos(L, G, (16,), -4, 32)
    vieja(L, (6, 8), (12, 22), filas=[-10, 0, 10, 14] + list(range(22, 50, 7)) + [50, 56] + list(range(64, 96, 8)) + [96, 100, 109, 118, 122, 129, 133, 136], musgo=0, grietas=4)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        cara_p(P, G, 32 if lado == "frente" else -32, 34, 20, ojos=False)
        glifos(P, G, 105, (0,) if lado == "frente" else (0,), 7, vivos=(0,), tipos=(1,) if lado == "frente" else (0,))
    pinta()
    _pinta_canal(L)
    _pie_mojado(L)
    # las caras rotas: piedra viva más oscura
    P = L.piel("izq")
    P.tono(P.mats("piedra"), -0.8)
    verde(L, r, 1.5, 0.6, CUATRO, (0, 1, 2, 3, 5, 8, 12, 18, 26), 0.4)
    lianas(L, "frente", ((24, 118, 44), (10, 96, 16), (28, 96, 30), (-12, 118, 8)))
    lianas(L, "atras", ((-26, 118, 40), (-12, 96, 18), (4, 118, 10)))
    L.mata(14, 136, -16, 30, 139, -11), L.mata(-8, 136, 9, 4, 138, 16), L.mata(-22, 122, 12, -12, 125, 16)
    mata_cuelga(L, -18, 118, -16, 6, 18, 3), mata_cuelga(L, 20, 52, -16, 8, 12, 2), mata_cuelga(L, -2, 96, 13, 6, 14, 3), mata_cuelga(L, 8, 76, -6, 4, 12, 4)
    mata_cuelga(L, -29, 114, -8, 4, 10, 3)
    return pieza(P_(L.sin_piso()), P_(G))


def _suelta(w, h, d, sem, en, giro, canal=False, mata=(), alto=(6, 8), musgo=1.3):
    L = Lz(w, h, d, sem, mx=3, my=4)
    L.cj(-w // 2, 0, -d // 2, w - w // 2, h, d - d // 2)
    if canal:
        L.quita(-w // 2 - 2, h - 10, -CAN_W, w, h + 2, CAN_W)
        L.cj(-w // 2, h - 3, -d // 2 - 1, w - w // 2, h, -CAN_W, "piedra", 0.4), L.cj(-w // 2, h - 3, CAN_W, w - w // 2, h, d - d // 2 + 1, "piedra", 0.4)
    L.muerde(L.b(-w // 2, 0, -d // 2, w - w // 2, h, d - d // 2), 3, (3, 6), sem, 0.5)
    vieja(L, alto, (10, 20), musgo=0, grietas=1, mug=0)
    for lado in CUATRO + ("abajo",):
        pass
    if canal:
        _pinta_canal(L)
    verde(L, L.r, musgo, 0.4, CUATRO, (0, 1, 2, 3, 4, 6, 9), 0.4)
    for m in mata:
        L.mata(*m)
    return P_(L, en=en, giro=giro)


def acueducto_caido():
    """Los bloques caídos en el estanque (18 × 7 × 12): un pedazo de canal reconocible, ladeado, y sillares grandes medio hundidos."""
    partes = [
        _suelta(30, 20, 30, 211, (-3, 4, 2), (0, 18, 5), canal=True, mata=((-15, 20, -17, -6, 23, -11), (4, 12, 13, 14, 15, 17))),
        _suelta(20, 13, 18, 213, (20, 10, -9), (9, -24, -7), mata=((-10, 13, -3, 0, 16, 5),)),
        _suelta(18, 12, 16, 215, (-20, 10, -10), (-12, 40, 5)),
        _suelta(15, 14, 14, 217, (19, 9, 11), (12, 62, -8), mata=((-7, 15, -7, 2, 18, 0),)),
        _suelta(12, 9, 10, 219, (-22, 8, 12), (4, -15, 20)),
        _suelta(10, 8, 12, 221, (3, 7, -16), (-8, 75, 0)),
    ]
    return pieza(*partes)


# ═════════════ EL PUENTE ═════════════
def _tope_puente(ax):
    """Altura del pretil (en cubitos) a la distancia ax del centro: plano hasta 48 y baja en escalones de 2 hasta las puntas."""
    if ax <= 48:
        return 25
    return 11 + 2 * int(round(7 * (100 - ax) / 52 - 0.01))


def puente_lado():
    """Costado de puente (50 × 12 × 3.6). La pieza va corrida −0.05 en y y +0.05 en z (con `en`) para que el pretil quede a 6.2 y la espalda en z = +1.8."""
    L = Lz(200, 48, 14, 231, mx=2, my=4, mz=2, bajo=8)
    r = L.r
    G = L.gemelo(0.2)
    # muro: frente en z = −5 (los pilares salen a −7); espalda en z = +7
    x = -100
    while x < 100:
        x1 = x + 1
        while x1 < 100 and _tope_puente(abs(x1 + 0.5)) == _tope_puente(abs(x + 0.5)):
            x1 += 1
        L.cj(x, -8, -5, x1, _tope_puente(abs(x + 0.5)), 7)
        x = x1
    # almenas romas: dientes de 8 con huecos de 4, dos cubitos más bajos (y un tramo mordido)
    for a in range(-96, 100, 12):
        t = _tope_puente(abs(a + 2))
        L.quita(a, t - 2, -8, a + 4, 30, 9)
    L.quita(-34, 19, -8, -14, 30, 9), L.quita(-30, 16, -8, -20, 30, 9), L.quita(-26, 14, -8, -22, 30, 2), L.quita(10, 21, -8, 20, 30, 0)
    L.cj(-100, -8, -6, 100, -5, 7, "piedra", -0.5)                   # zócalo bajo el agua
    # bocas de arco hundidas 1.5 studs, pintadas casi negras de verde
    bocas = hueco_arco(L, 0, -8, 22, 10, -8, 1) + hueco_arco(L, -42, -8, 12, 4, -8, 1) + hueco_arco(L, 42, -8, 12, 4, -8, 1)
    # pilares con pebetero: ménsula sobre la boca chica, fuste, capitel, cuenco y fuego
    for s in (-1, 1):
        a, b = (42, 54) if s > 0 else (-54, -42)
        L.cj(a + 2, 5, -6, b - 2, 8, 7), L.cj(a, 8, -7, b, 34, 7), L.cj(a - 1, 30, -7, b + 1, 34, 7, "piedra", 0.5)
        L.cj(a + 1, 34, -6, b - 1, 37, 6, ORO, 0), L.quita(a + 3, 36, -4, b - 3, 38, 4)
        L.cj(a + 3, 35, -4, b - 3, 38, 4, "fuegoH"), L.cj(a + 5, 38, -2, b - 5, 40, 2, "fuegoHC")
    vieja(L, (5, 7), (10, 20), filas=[-8, -5, 0, 6, 11, 16, 21, 25, 30, 34], musgo=0, grietas=3, mug=0)
    P = L.piel("frente")
    a, b = plano(P, 1)
    fondo = P.ok & (P.d >= L.cz + 1) & P.mats("piedra")              # el fondo de las bocas
    g = gordo(r, P.n, 2)
    P.mat(fondo, "boca", np.where(g > 0.8, 1.0, np.where(g < 0.3, -1.0, 0.0)).astype(np.float32))
    P.tono(fondo & (b < -3.6), 1.0), P.tono(fondo & (b < -3.6) & (g > 0.6), 1.0)     # el agua dentro
    dovelas(L, "frente", 0, -12, 22, 4, 11), dovelas(L, "frente", -42, -8, 12, 3, 7), dovelas(L, "frente", 42, -8, 12, 3, 7)
    # línea de humedad y verdín a ras del agua (y = −0.9 studs)
    M = P.mats("piedra") & (b < -1) & (P.d < L.cz + 1)
    P.tono(M, -1.5)
    onda = (ruido3((P.n[0], 1, 1), 6, 5)[:, 0, 0] * 5).astype(int)[:, None]
    P.mat(P.mats("piedra") & (b < -1 + onda - 2) & (b > -6) & (P.d < L.cz + 1), "hoja", tonos_hoja(r, P.n) - 1)
    for s in (-1, 1):
        cara_p(P, G, s * 48, 21, 10)
        Q = P.rect(s * 48 - 6, 9, s * 48 + 6, 12)
        P.tono(Q & P.mats("piedra"), -1.2)
    greca(P, 12, -38, 38, 8, 5, -1.8)
    Pb = L.piel("atras")
    greca(Pb, 16, -40, 40, 8, 5, -1.6)
    for s in (-1, 1):
        cara_p(Pb, G, s * 48, 26, 10)
    verde(L, r, 1.0, 0.4, CUATRO, (0, 0, 1, 2, 3, 4, 6), 0.46)
    lianas(L, "frente", ((-70, 14, 14), (30, 22, 12), (62, 16, 16), (-10, 22, 9)))
    L.mata(-90, 11, -7, -76, 14, -4), L.mata(60, 19, -7, 74, 22, -4), L.mata(-32, 15, 0, -20, 18, 7), L.mata(22, -4, -7, 34, 0, -5), L.mata(-64, -3, -7, -54, 1, -5)
    mata_cuelga(L, 8, 21, -7, 8, 8, 2)
    L.sin_piso()
    return pieza(P_(L, en=(0, -0.2, 0.2)), P_(G, en=(0, -0.2, 0.2)))


# ═════════════ LA CEIBA ═════════════
def pinta_ceiba(L, r, mat="ceiba", puas=True, musgo=0.55, pie=30, desde=-999):
    """Corteza gris verdosa: vetas a lo alto, púas chatas pintadas (punto claro con sombra abajo), verdín hacia el pie y musgo arriba de lo plano (desde cierta altura)."""
    NA.pinta_corteza(L, r, mat)
    sel = L.m == NUM[mat]
    nx, ny, nz = L.m.shape
    if puas:
        g = r.random((nx // 3 + 1, ny // 5 + 1, nz // 3 + 1))
        g = np.repeat(np.repeat(np.repeat(g, 3, 0), 5, 1), 3, 2)[:nx, :ny, :nz]
        yy = (np.arange(ny) % 5)[None, :, None]
        xx, zz = (np.arange(nx) % 3)[:, None, None], (np.arange(nz) % 3)[None, None, :]
        pua = (g > 0.84) & (yy >= 2) & (yy <= 3) & (xx < 2) & (zz < 2)
        L.t[sel & pua] += 2.4
        L.t[sel & (g > 0.84) & (yy == 1) & (xx < 2) & (zz < 2)] -= 2.2
    y = np.broadcast_to(np.arange(ny)[None, :, None] - L.cy, L.m.shape)
    bajo = sel & (y < pie)
    L.t[bajo] -= 1.1 * (1 - y[bajo] / pie)
    sol = L.m > 0
    top = sel & ~correr(sol, 1, 1) & (y >= desde)
    a = ruido3(L.m.shape, (7, 300, 7), int(r.integers(1 << 30)))
    v = top & (a > musgo)
    L.m[v] = NUM["hoja"]
    L.t[v] = r.choice([-1, 0, 1, 2], int(v.sum()))


def manchas(L, r, lados=CUATRO, lleno=0.3, sobre=("ceiba",), celda=11):
    """Manchones de musgo pintados sobre la corteza (no siguen las repisas)."""
    for lado in lados:
        tapete(L.piel(lado), r, lleno, celda, "hoja", sobre)


def _contrafuerte(sem, R, H0, g=8, p=1.12, r0=12, paso=6):
    """Un contrafuerte como muralla: del tronco (r0) hasta R cubitos del centro, alto H0 junto al tronco, bajando en curva. Local: corre hacia +X."""
    n = R - r0
    L = Lz(n, H0 + 8, g + 4, sem, mx=2, my=2, mz=2)
    r = L.r
    x0 = -(n // 2)
    for i in range(0, n, paso):
        f = (i + paso / 2) / n
        h = int(round((H0 * max(0.0, 1 - f) ** p + 6 + 4 * math.sin(i * 0.7 + sem)) / 2)) * 2
        L.cj(x0 + i, 0, -g // 2, x0 + min(n, i + paso), max(6, h), g // 2, "ceiba", 0)
    L.cj(x0 + n - 16, 0, -g // 2 - 2, x0 + n - 4, 4, g // 2 + 2, "ceiba", -0.4)          # pie ensanchado en la punta
    pinta_ceiba(L, r, musgo=0.4)
    manchas(L, r, ("frente", "atras"), 0.34)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        escurre(P, r, (0, 1, 2, 3, 5, 8, 12), 1.0, corte=0.45, sobre=("ceiba",))
        a, b = plano(P, 1)
        # costillas: la corteza corre siguiendo la muralla
        P.tono(P.mats("ceiba") & ((np.floor(a + b * 0.5) % 9) == 0), -1.5)
        P.tono(P.mats("ceiba") & ((np.floor(a + b * 0.5) % 9) == 1), 0.8)
    ND.filos(L, CUATRO, 0.9, 1.0, 1.0, mats=("ceiba",))
    M = np.zeros(L.m.shape, bool)
    M[:L.cx + x0 + 8] = True
    L.esconder("izq", M)
    L.sin_piso()
    return L, r0 + n / 2


def _rama_ceiba(sem, largo, sube, g0=20, g1=10, n=5, k=1.0, mat="ceiba", hojas=0.45):
    """Rama gruesa en escalera (local: sale hacia +X y sube): n tramos acostados unidos por codos."""
    L = Lz(largo, sube + g0 + 4, g0, sem, mx=2, my=2, mz=2, k=k)
    r = L.r
    x0 = -(largo // 2)
    xs = [int(round(largo * (i / n) ** 0.9 / 2)) * 2 for i in range(n + 1)]
    ys = [int(round(sube * (1 - (1 - i / (n - 1)) ** 1.7) / 2)) * 2 for i in range(n)]
    for i in range(n):
        g = int(round((g0 + (g1 - g0) * i / (n - 1)) / 2)) * 2
        L.cj(x0 + xs[i], ys[i], -g // 2, x0 + xs[i + 1], ys[i] + g, g // 2, mat, -0.3 + 0.2 * i)
        if i < n - 1:
            g2 = int(round((g0 + (g1 - g0) * (i + 1) / (n - 1)) / 2)) * 2
            L.cj(x0 + xs[i + 1] - g2, ys[i], -g2 // 2, x0 + xs[i + 1], ys[i + 1] + g2, g2 // 2, mat, -0.2 + 0.2 * i)
    pinta_ceiba(L, r, mat, musgo=hojas, pie=0)
    for lado in ("frente", "atras"):
        escurre(L.piel(lado), r, (0, 1, 2, 3, 5, 8), 1.0, corte=0.45, sobre=(mat,))
    ND.filos(L, CUATRO, 0.9, 1.0, 1.0, mats=(mat,))
    return L


FRENTES = (38, 84, 130, 180, 230, 276, 322)        # grados de cada contrafuerte, medidos desde el frente (−Z) hacia +X
ALCANCE = (68, 60, 66, 68, 62, 66, 68)             # hasta dónde llega cada uno (cubitos = studs × 4)
ALTOS = (130, 104, 118, 134, 108, 118, 130)         # su altura junto al tronco
RAMAS = (0, 75, 150, 215, 285)                     # grados de las cinco ramas
TRONCO = ((0, 44, 27, 17, 23), (44, 148, 23, 15, 20), (148, 168, 27, 17, 23))     # y0, y1 y la cruz gorda (a, b, c)


def ceiba_tronco():
    L = Lz(152, 200, 152, 241, mx=2, my=2)
    r = L.r
    for y0, y1, a, b, c in TRONCO:
        L.cj(-a, y0, -b, a, y1, b, "ceiba"), L.cj(-b, y0, -a, b, y1, a, "ceiba"), L.cj(-c, y0, -c, c, y1, c, "ceiba")
    L.cj(-20, 0, -34, 20, 44, -20, "ceiba"), L.cj(-16, 44, -32, 16, 50, -20, "ceiba")          # el portal de la cueva: un labio grueso
    L.cj(-12, 168, -12, 12, 182, 12, "ceiba", -0.5), L.cj(-6, 182, -6, 6, 196, 6, "ceiba", 0)    # el muñón del centro
    # la cueva: 7 de ancho × 9 de alto × 6 de hondo, mirando a −Z
    hueco_arco(L, 0, 0, 14, 36, -36, -10, paso=4)
    L.quita(-10, 0, -10, 10, 24, -6)                       # nicho del fondo
    # hongos de repisa
    for x, y, z, w, d in ((20, 30, -39, 10, 5), (22, 40, -38, 8, 4), (-33, 58, 6, 5, 10), (-30, 70, 2, 4, 8), (12, 86, 24, 10, 5), (18, 96, 23, 8, 4), (24, 120, -4, 5, 9), (-24, 22, -38, 8, 4)):
        L.cj(x, y, z, x + w, y + 2, z + d, "hongo", 0.5)
    pinta_ceiba(L, r, musgo=0.45, desde=150)
    manchas(L, r, CUATRO, 0.22)
    x, y, z = ejes(L)
    dentro = (np.abs(x) < 15) & (y < 38) & (z > -34) & (z < -4) & (L.m == NUM["ceiba"])
    L.t[dentro] -= 1.8
    for (a, b) in ((-6, 6), (-3, 12), (3, 5), (5, 14), (-8, 16), (0, 18), (7, 9), (-1, 9)):          # el brillo del fondo: honguitos de luz
        L.cj(a, b, -6, a + 2, b + (3 if (a + b) % 2 else 2), -5, "turquesa")
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        cz = P.mats("ceiba")
        P.tono(cz & ((np.floor(a) % 8) == 0) & (b > 38), -1.6)                 # estrías a lo alto
        P.tono(cz & ((np.floor(a) % 8) == 1) & (b > 38), 0.7)
        escurre(P, r, (0, 1, 2, 3, 5, 8), 0.8, corte=0.5, sobre=("ceiba",))
        liana_p(P, r, int(r.integers(-12, 12)), 148, 60), liana_p(P, r, int(r.integers(-14, 14)), 168, 40)
    ND.filos(L, CUATRO, 0.8, 0.9, 0.9, mats=("ceiba",))
    for xx, zz, y0, l in ((27, -12, 148, 44), (-25, 14, 148, 60), (-14, -27, 148, 36)):               # lianas en bloque que cuelgan de la corona
        L.mata(xx, y0 - l, zz, xx + 3, y0, zz + 3)
        L.mata(xx - 1, y0 - l // 2, zz - 1, xx + 4, y0 - l // 2 + 4, zz + 4)
    partes = [P_(L.sin_piso())]
    hechos = {}
    for q, R, H in zip(FRENTES, ALCANCE, ALTOS):
        if (R, H) not in hechos:
            hechos[(R, H)] = _contrafuerte(250 + len(hechos), R, H)
        C, cx = hechos[(R, H)]
        partes.append(P_(C, en=(cx, 0, 0), giro=(0, 90 - q, 0)))
    ra, rb = _rama_ceiba(245, 70, 40), _rama_ceiba(246, 66, 40, 18, 10)
    for k, q in enumerate(RAMAS):
        R = (ra, rb)[k % 2]
        largo = (70, 66)[k % 2]
        partes.append(P_(R, en=(6 + largo / 2, 148, 0), giro=(0, 90 - q, 0)))
    return pieza(*partes)


def nube_hojas(L, r, cx, cy, cz, rx, ry, rz, come=0.6, panza=True, copete=True):
    """Nube de hojas plana (en cubos del lienzo): losa ancha con las esquinas comidas, copete arriba y panza abajo."""
    q = lambda v: int(round(v / 2)) * 2
    cx, cy, cz, rx, ry, rz = q(cx), q(cy), q(cz), q(rx), max(4, q(ry)), q(rz)
    h = max(2, q(ry * 0.5))
    L.cj(cx - rx, cy - h, cz - rz, cx + rx, cy + h, cz + rz, "hoja")
    ex, ez = max(2, q(rx * 0.4)), max(2, q(rz * 0.4))
    for sx in (-1, 1):
        for sz in (-1, 1):
            if r.random() < come:
                a, b = max(2, q(ex * r.uniform(0.6, 1.2))), max(2, q(ez * r.uniform(0.6, 1.2)))
                x0, x1 = (cx + rx - a, cx + rx) if sx > 0 else (cx - rx, cx - rx + a)
                z0, z1 = (cz + rz - b, cz + rz) if sz > 0 else (cz - rz, cz - rz + b)
                L.quita(x0, cy - h, z0, x1, cy + h, z1)
    dx, dz = q(r.uniform(-0.25, 0.25) * rx), q(r.uniform(-0.25, 0.25) * rz)
    if copete:
        L.cj(cx + dx - q(0.62 * rx), cy + h, cz + dz - q(0.62 * rz), cx + dx + q(0.62 * rx), cy + ry, cz + dz + q(0.62 * rz), "hoja")
    if panza:
        L.cj(cx - dx - q(0.6 * rx), cy - ry, cz - dz - q(0.6 * rz), cx - dx + q(0.6 * rx), cy - h, cz - dz + q(0.6 * rz), "hoja")


def tira_h(L, r, x, z, y, largo, g=(2, 3), tramo=(6, 10)):
    """Liana en bloque que cuelga desde y: tramos gordos y delgados alternados."""
    yy, k = y, int(r.integers(2))
    while yy > y - largo:
        n = min(int(r.integers(*tramo)), yy - (y - largo))
        if yy - n - (y - largo) < 3:
            n = yy - (y - largo)
        w = g[1] if k % 2 == 0 else g[0]
        x += int(r.integers(-1, 2)) if k else 0
        b = L.cj(x - w // 2, yy - n, z - w // 2, x - w // 2 + w, yy, z - w // 2 + w, "hoja")
        s = np.s_[b[0]:b[3], b[1]:b[4], b[2]:b[5]]
        L.t[s] = np.linspace(-2.0, 1.2, b[4] - b[1])[None, :, None] - (0 if k % 2 == 0 else 0.6)
        yy -= n
        k += 1


# la copa, en cubos de medio stud: (ángulo en grados desde el frente, distancia, y del centro, rx, ry, rz)
COPA_BAJA = ((12, 47, 25, 19, 8, 19), (62, 46, 23, 20, 7, 17), (114, 45, 26, 18, 8, 20), (166, 47, 24, 20, 7, 19), (218, 45, 26, 18, 8, 18), (268, 47, 23, 19, 7, 18), (318, 45, 25, 18, 8, 20))
COPA_ALTA = ((40, 21, 37, 20, 7, 19), (112, 22, 39, 19, 6, 20), (184, 20, 36, 21, 7, 18), (256, 22, 39, 19, 6, 20), (328, 20, 37, 20, 7, 19))


def ceiba_copa():
    """Copa de 66 × 26 × 66 studs en cubos de medio stud (k = 2). Sale ya a su altura: de y = 42 a y = 68. Dos pisos de nubes con claros; lianas en la orilla."""
    L = Lz(132, 52, 132, 261, mx=2, my=2, k=2.0)
    r = L.r
    for q, d, cy, rx, ry, rz in COPA_BAJA:
        a = math.radians(q)
        nube_hojas(L, r, d * math.sin(a), cy, -d * math.cos(a), rx, ry, rz)
    for q, d, cy, rx, ry, rz in COPA_ALTA:
        a = math.radians(q)
        nube_hojas(L, r, d * math.sin(a), cy, -d * math.cos(a), rx, ry, rz, panza=False)
    nube_hojas(L, r, 2, 46, -2, 18, 6, 16, panza=False)
    L.quita(-68, 52, -68, 68, 54, 68)
    L.quita(-68, 0, -68, -66, 54, 68), L.quita(66, 0, -68, 68, 54, 68), L.quita(-68, 0, -68, 68, 54, -66), L.quita(-68, 0, 66, 68, 54, 68)     # nada sale de 66 × 66
    # lianas largas en la orilla (hasta 12 studs = 24 cubos)
    for k, (q, d, l) in enumerate(((20, 60, 24), (70, 52, 14), (105, 62, 20), (160, 50, 12), (200, 60, 22), (250, 56, 16), (290, 62, 24), (335, 50, 13))):
        a = math.radians(q)
        x, z = int(d * math.sin(a)), int(-d * math.cos(a))
        ys = np.nonzero(L.m[x + L.cx, :, z + L.cz] == NUM["hoja"])[0]
        if len(ys):
            y = int(ys.min())
            tira_h(L, r, x, z, y, min(y, l))
    NA.pinta_hojas(L, r, "hoja", 1.0, 1)
    # por debajo (ahí va a estar el jugador): orillas translúcidas de sol, manchones de hoja grande y motas de luz
    P = L.piel("abajo")
    H = P.mats("hoja")
    lejos, q = np.zeros(P.n, np.float32), P.ok.copy()
    for _ in range(5):
        q2 = q.copy()
        q2[1:] &= q[:-1]
        q2[:-1] &= q[1:]
        q2[:, 1:] &= q[:, :-1]
        q2[:, :-1] &= q[:, 1:]
        # un escalón de altura también cuenta como orilla
        d = P.d.astype(np.int32)
        igual = np.ones(P.n, bool)
        igual[1:] &= np.abs(d[1:] - d[:-1]) < 3
        igual[:-1] &= np.abs(d[1:] - d[:-1]) < 3
        igual[:, 1:] &= np.abs(d[:, 1:] - d[:, :-1]) < 3
        igual[:, :-1] &= np.abs(d[:, 1:] - d[:, :-1]) < 3
        q2 &= igual | (lejos > 0)
        lejos += q2
        q = q2
    g3, g1 = gordo(r, P.n, 3), r.random(P.n)
    T = 1.6 + np.where(lejos < 1, 2.6, np.where(lejos < 2, 1.8, np.where(lejos < 4, 0.8, 0.0))) + np.where(g3 > 0.7, 1.0, np.where(g3 < 0.3, -1.0, 0.0)) + np.where(g1 > 0.94, 2.2, 0.0)
    P.tono(H, T.astype(np.float32))
    partes = [P_(L, en=(0, 168, 0))]
    # las ramas vistas desde abajo: siguen a las cinco del tronco hasta la orilla (lienzo girado, en cubos de medio stud)
    va = _rama_ceiba(263, 24, 4, 5, 3, 3, k=2.0, hojas=2)
    for k, q in enumerate(RAMAS):
        partes.append(P_(va, en=((33 + 12) * 2, 168 + 24, 0), giro=(0, 90 - q, 0)))
    return pieza(*partes)


# ═════════════ EL ZIGURAT ═════════════
CUERPOS = (88, 68, 48, 28)       # medio lado de cada cuerpo en cubitos (44, 34, 24 y 14 studs de lado); cada uno mide 16 (4 studs) de alto
CARA7 = letras(".#####.\n#######\n#.###.#\n#######\n##.#.##\n#.....#\n.#####.")
OJOS7 = letras(".......\n.......\n.#...#.")


def _cabeza_serpiente(L, x0):
    """Cabeza de serpiente emplumada inventada al pie de una alfarda (x0…x0+18 cubitos: 4.5 studs), mirando a −Z; ocupa z = −27 … −19."""
    z = -108
    L.cj(x0 + 3, 0, z, x0 + 15, 5, z + 22, "piedra", -0.2)                 # quijada
    L.cj(x0 + 1, 0, z + 14, x0 + 17, 9, z + 26, "piedra", 0)               # garganta
    L.cj(x0 + 4, 5, z + 6, x0 + 14, 9, z + 14, "boca", 0)                  # el fondo de la boca
    L.cj(x0, 9, z + 5, x0 + 18, 23, z + 26, "piedra", 0.3)                 # cráneo
    L.cj(x0 + 3, 9, z, x0 + 15, 17, z + 5, "piedra", 0.6)                  # hocico
    for a in (3, 7, 10, 13):                                               # colmillos
        L.cj(x0 + a, 6, z, x0 + a + 2, 9, z + 1, "hueso", 1)
    L.cj(x0 - 1, 19, z + 6, x0 + 19, 24, z + 13, "piedra", 0.9)            # ceja
    # penacho de plumas: tres placas que suben en escalera hacia atrás (oro viejo, piedra, oro viejo)
    for j, (dz, h, a, b, m) in enumerate(((20, 34, -3, 21, ORO), (24, 42, 1, 17, "piedra"), (28, 48, 5, 13, ORO))):
        L.cj(x0 + a, 10, z + dz, x0 + b, h, z + dz + 4, m, 0.4 - j * 0.2)
    for lx in (x0 - 1, x0 + 18):                                           # ojos de luz a los lados y al frente
        L.cj(lx, 14, z + 8, lx + 1, 18, z + 12, "turquesa")
    L.cj(x0 + 2, 18, z + 4, x0 + 6, 21, z + 5, "turquesa"), L.cj(x0 + 12, 18, z + 4, x0 + 16, 21, z + 5, "turquesa")
    x, y, zz = ejes(L)
    L.prot |= (x > x0 - 4) & (x < x0 + 22) & (zz < z + 34) & (y < 50) & (L.r.random(L.m.shape) > 0.12)


def _pinta_cabezas(L):
    """Plumas rayadas en el oro, narices y escamas pintadas."""
    for lado in ("frente", "der", "izq", "arriba"):
        P = L.piel(lado)
        a, b = plano(P, 1)
        O = P.mats(ORO)
        P.tono(O & ((np.floor(a) % 4) == 0), -1.8)
        P.tono(O & ((np.floor(a) % 4) == 2), 0.9)
    P = L.piel("frente")
    for x0 in (20, -38):
        P.tono(P.rect(x0 + 5, 13, x0 + 7, 15) | P.rect(x0 + 11, 13, x0 + 13, 15), -3.0)        # narices
    for lado in ("der", "izq"):
        P = L.piel(lado)
        a, b = plano(P, 1)
        Z = P.rect(-108, 0, -82, 23) & P.mats("piedra")
        P.tono(Z & (((np.floor(a) + 2 * (np.floor(b / 3) % 2)) % 4) == 0) & ((np.floor(b) % 3) != 0), -1.3)


def zigurat():
    """Pirámide de cuatro cuerpos (44, 34, 24, 14 studs; 4 de alto cada uno), escalera de 10 de ancho al frente (z = −27 … −7), plataforma a y = 16."""
    L = Lz(176, 80, 216, 271, mx=2, my=2, mz=2)
    r = L.r
    G = L.gemelo(0.2)
    for i, h in enumerate(CUERPOS):
        y = 16 * i
        L.cj(-h, y, -h, h, y + 16, h, "piedra", 0)
        for z0, z1 in ((-h, -h + 1), (h - 1, h)):                          # tablero hundido entre el zócalo y la cornisa
            L.quita(-h + 5, y + 3, z0, h - 5, y + 11, z1)
        L.quita(-h, y + 3, -h + 5, -h + 1, y + 11, h - 5), L.quita(h - 1, y + 3, -h + 5, h, y + 11, h - 5)
    # escalera: 16 escalones de 1 stud de alto por 1.25 de fondo
    for i in range(16):
        L.cj(-20, 0, -108 + 5 * i, 20, 4 * (i + 1), -28, "piedra", 0.3 if i % 2 else -0.1)
    # alfardas (2 studs de ancho) en cuatro tramos, un poco más altas que los escalones
    for s in (-1, 1):
        a, b = (20, 28) if s > 0 else (-28, -20)
        for j in range(4):
            if j:
                L.cj(a, 0, -108 + 20 * j, b, 16 * (j + 1) + 4, -28, "piedra", 0.3)
                L.cj(a - (s < 0), 16 * (j + 1) + 2, -108 + 20 * j, b + (s > 0), 16 * (j + 1) + 4, -108 + 20 * (j + 1) + 2, "piedra", 0.8)       # remate
        L.cj(a, 0, -84, b, 20, -28, "piedra", 0.3)
        _cabeza_serpiente(L, 20 if s > 0 else -38)
    # plataforma de arriba (14 × 14 a y = 16) con cuatro pilarcitos rotos; centro libre 10 × 10
    for sx, sz, h in ((-1, -1, 80), (1, -1, 74), (-1, 1, 78), (1, 1, 70)):
        x0, z0 = (20 if sx > 0 else -28), (20 if sz > 0 else -28)
        L.cj(x0, 64, z0, x0 + 8, h, z0 + 8, "piedra", 0.2)
        if h == 80:
            L.cj(x0 - 1, 76, z0 - 1, x0 + 9, 80, z0 + 9, "piedra", 0.6)
            L.quita(-30, 64, -30, -28, 82, 30), L.quita(-30, 64, -30, 30, 82, -28)
        else:
            L.quita(x0 + (4 if sx > 0 else 0), h - 3, z0, x0 + (8 if sx > 0 else 4), h + 1, z0 + 8)
    # la esquina rota (atrás a la derecha: +X, +Z)
    for i, (c, d) in enumerate(((34, 30), (24, 22), (12, 14))):
        h = CUERPOS[i]
        L.quita(h - c, 16 * i + 6, h - d, h + 2, 16 * (i + 1) + 1, h + 2)
        L.quita(h - c + 10, 16 * i, h - d + 8, h + 2, 16 * i + 6, h + 2)
        L.quita(h - c - 8, 16 * i + 11, h - 6, h - c, 16 * (i + 1) + 1, h + 2)
    L.cj(62, 0, 70, 78, 5, 84, "piedra", -0.5), L.cj(72, 0, 56, 86, 7, 66, "piedra", 0.2), L.cj(52, 0, 80, 62, 4, 88, "piedra", 0)       # escombro al pie
    # otras mordidas
    L.quita(-90, 10, -90, -78, 18, -80), L.quita(-70, 26, -70, -62, 34, -64), L.quita(60, 28, -70, 70, 34, -62), L.quita(-90, 12, 30, -84, 18, 44), L.quita(-50, 42, 40, -40, 50, 50)
    L.quita(-90, 11, -20, -86, 18, -8), L.quita(30, 44, -50, 40, 50, -46)
    # ── pintura ──
    vieja(L, (5, 7), (12, 24), filas=[0, 3, 11, 16, 19, 27, 32, 35, 43, 48, 51, 59, 64, 72, 80], musgo=0, grietas=5, mug=6)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        for i, h in enumerate(CUERPOS):
            y = 16 * i
            Z = P.rect(-h + 5, y + 3, h - 5, y + 11) & P.mats("piedra")
            if lado == "frente":
                Z &= (np.abs(a) > 36)
            P.tono(Z, -1.3)
            P.tono(Z & (np.floor(b) == y + 10), -1.2)
            if lado == "frente":
                greca(P, y + 11, -h + 3, -30, 8, 5, -1.9), greca(P, y + 11, 30, h - 3, 8, 5, -1.9)
                xs = [-(h + 36) / 2, (h + 36) / 2] if h > 50 else []
            else:
                greca(P, y + 11, -h + 3, h - 3, 8, 5, -1.9)
                n = (5, 3, 3, 1)[i]
                xs = [(-h + 5) + (2 * h - 10) * (j + 0.5) / n for j in range(n)]
            for j, xa in enumerate(xs):
                M = P.pon(CARA7, round(xa) + 0.5, y + 6.5) & Z
                P.tono(M, 2.6)
                S = np.zeros_like(M)
                S[:, 1:] = M[:, :-1]
                P.tono(S & ~M & Z, -1.4)
                if (i + j + CUATRO.index(lado)) % 3 == 0:
                    P.luz(G, P.pon(OJOS7, round(xa) + 0.5, y + 8.5) & Z, surco=0)
                # entre cara y cara, barras
                if j + 1 < len(xs):
                    xm = (xa + xs[j + 1]) / 2
                    Mb = (P.rect(xm - 1, y + 4, xm + 1, y + 10) | P.rect(xm - 5, y + 5, xm - 3, y + 9) | P.rect(xm + 3, y + 5, xm + 5, y + 9)) & Z
                    P.tono(Mb, 1.8)
    _pinta_cabezas(L)
    P = L.piel("arriba")
    a, b = plano(P, 1)
    plat = (np.abs(a) < 20) & (np.abs(b) < 20) & P.mats("piedra") & (P.d >= L.cy + 63)
    P.tono(plat, 0.5)
    marco_p(P, -20, -20, 20, 20, 1, -2.0, 0)
    P.tono(plat & (((np.floor(a) % 10) == 0) | ((np.floor(b) % 10) == 0)), -1.6)
    # la escalera y la plataforma casi limpias: ahí el musgo sólo en manchas
    x, y, z = ejes(L)
    g = gordo(r, L.m.shape, 3)
    L.prot |= (np.abs(x) < 20) & (z < -28) & (g > 0.22)
    L.prot |= (np.abs(x) < 20) & (np.abs(z) < 20) & (y > 62)
    verde(L, r, 1.1, 0.42, CUATRO, (0, 0, 1, 2, 3, 4, 6, 9), 0.44)
    # el árbol chico de la esquina rota, con sus raíces bajando por los cuerpos
    for (x0, y0, z0, x1, y1, z1, t) in ((56, 10, 54, 64, 40, 62, 0), (58, 40, 56, 64, 58, 62, 0.3), (52, 52, 58, 58, 64, 62, 0.2), (64, 46, 50, 68, 60, 56, 0.2),
                                        (64, 4, 56, 72, 12, 60, -0.3), (72, 0, 58, 76, 6, 62, -0.5), (58, 4, 62, 62, 12, 72, -0.3), (58, 0, 72, 62, 6, 78, -0.5), (50, 16, 52, 56, 22, 58, -0.2),
                                        (44, 16, 54, 50, 19, 58, -0.4), (56, 16, 44, 60, 20, 54, -0.3)):
        L.cj(x0, y0, z0, x1, y1, z1, "tronco", t)
    for cx, cy, cz, rx, ry, rz in ((60, 68, 58, 18, 8, 16), (44, 62, 66, 10, 6, 10), (74, 60, 46, 10, 6, 10)):
        nube_hojas(L, r, cx, cy, cz, rx, ry, rz, come=0.5)
    L.quita(88, 40, 30, 96, 84, 90), L.quita(30, 40, 88, 96, 84, 96), L.quita(30, 80, 30, 96, 84, 96)
    # copetes de selva en las repisas y cortinas en las orillas (nada sale de la planta de 44 × 49)
    for (x0, y0, z0, x1, y1, z1) in ((-88, 16, -88, -66, 20, -82), (40, 32, -68, 60, 35, -62), (-68, 32, 20, -62, 37, 44), (-48, 48, -48, -30, 51, -42),
                                     (-28, 64, 22, -12, 67, 28), (-88, 16, 50, -82, 20, 80), (-20, 32, 62, 10, 36, 68), (82, 16, -40, 88, 19, -10), (-66, 16, 84, -40, 19, 88)):
        L.mata(x0, y0, z0, x1, y1, z1)
    mata_cuelga(L, 44, 32, -71, 6, 9, 3), mata_cuelga(L, -71, 32, 26, 3, 10, 8), mata_cuelga(L, -40, 48, -51, 6, 8, 3), mata_cuelga(L, 0, 32, 68, 6, 9, 3), mata_cuelga(L, -24, 64, 28, 6, 8, 3)
    lianas(L, "frente", ((-60, 16, 12), (70, 16, 10), (-40, 32, 9), (50, 32, 12), (36, 48, 10)))
    lianas(L, "der", ((-40, 16, 12), (20, 32, 10), (0, 48, 9))), lianas(L, "izq", ((30, 16, 12), (-20, 32, 10), (10, 48, 9))), lianas(L, "atras", ((-50, 16, 12), (10, 32, 10)))
    NA.pinta_corteza(L, r, "tronco")
    t0 = L.t.copy()
    NA.pinta_hojas(L, r, "hoja", 1.0, 2)
    x, y, z = ejes(L)
    fuera = ~((x > 30) & (y > 50) & (z > 30)) & np.ones(L.m.shape, bool)
    L.t[fuera] = t0[fuera]
    return pieza(P_(L.sin_piso()), P_(G))


GUERRERO = letras("""
....#..#..#....
...##.###.##...
..###.###.###..
..###########..
...#########...
....#######....
...##.....##...
...#.......#...
...#.......#...
...##.###.##...
....#######....
.......#.......
.#############.
##.#########.##
##.#########.##
##.###.#.###.##
##.#########.##
.#.####.####.#.
...#########...
...###.#.###...
...###...###...
...###...###...
...###...###...
..####...####..
""")
GUERRERO_OJOS = letras("""
...............
...............
...............
...............
...............
...............
...............
....##...##....
""")


def estela():
    """Losa parada tallada (7 × 16 × 4), inclinada: guerrero con tocado, grecas y glifos turquesa."""
    L = Lz(26, 62, 12, 281, mx=3, my=3, mz=3)
    r = L.r
    G = L.gemelo(0.2)
    L.cj(-13, 0, -6, 13, 8, 6, "piedra", -0.3)
    L.cj(-10, 8, -4, 10, 56, 4), L.cj(-8, 56, -4, 8, 59, 4), L.cj(-5, 59, -4, 5, 62, 4)
    L.quita(-8, 12, -4, 8, 54, -3), L.quita(-8, 12, 3, 8, 54, 4)
    L.quita(6, 54, -5, 11, 60, 5), L.quita(-11, 40, 0, -8, 47, 5)
    vieja(L, (7, 9), (10, 18), musgo=0, grietas=2, mug=5, filas=[0, 8, 62])
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        Z = P.rect(-8, 12, 8, 54) & P.mats("piedra")
        P.tono(Z, -1.6)
        if lado == "frente":
            M = P.pon(GUERRERO, 0, 37) & Z
            P.tono(M, 3.0)
            S = np.zeros_like(M)
            S[:, 1:] = M[:, :-1]
            S[1:] |= M[:-1]
            P.tono(S & ~M & Z, -1.4)
            P.luz(G, P.pon(GUERRERO_OJOS, 0, 37 + 8) & Z, surco=0)
            glifos(P, G, 16, (-5, 0, 5), 5, vivos=(1,), tipos=(0, 2, 3), zona=Z)
            P.tono(Z & P.rect(-8, 22, 8, 23), 2.0)
        else:
            glifos(P, G, 40, (0,), 10, tipos=(1,), zona=Z)
            glifos(P, G, 28, (-4, 4), 5, vivos=(), tipos=(2, 0), zona=Z)
            glifos(P, G, 17, (0,), 7, vivos=(), tipos=(3,), zona=Z)
        greca(P, 2, -12, 12, 5, 3, -1.8)
    verde(L, r, 1.2, 0.5, CUATRO, (0, 1, 2, 3, 5, 8), 0.45)
    L.mata(-14, 0, -8, -7, 4, -5), L.mata(3, 59, -5, 9, 62, 0), L.mata(6, 0, 4, 14, 3, 8)
    g = (3, 0, -5)
    return pieza(P_(L.sin_piso(), en=(1, -1, 0), giro=g), P_(G, en=(1, -1, 0), giro=g))


# ═════════════ LA PUERTA VERDE ═════════════
def puerta_verde():
    """Arco natural de dos árboles viejos abrazados sobre un portal de piedra roto (40 × 30 × 10). Hueco libre: 20 de ancho × 17 de alto."""
    L = Lz(160, 120, 40, 291, mx=2, my=2, mz=2)
    r = L.r
    G = L.gemelo(0.2)
    # portal de piedra: jambas (cara interior en x = ±10 studs), una entera con su arranque de dintel y otra rota
    for s, h in ((-1, 64), (1, 46)):
        a, b = (40, 54) if s > 0 else (-54, -40)
        L.cj(a, 0, -12, b + 2 * (s > 0) - 2 * (s < 0), 8, 12, "piedra", -0.3)
        L.cj(a, 8, -10, b, h, 10)
    L.cj(-56, 64, -12, -40, 68, 12, "piedra", 0.4), L.cj(-56, 68, -11, -26, 78, 11), L.quita(-34, 68, -12, -24, 72, 12)       # dintel roto en voladizo
    L.quita(46, 40, -12, 56, 48, 2), L.quita(40, 36, 4, 46, 48, 12)
    L.cj(20, 0, 10, 32, 5, 19, "piedra", 0.2), L.cj(-34, 0, -19, -24, 4, -11, "piedra", -0.2)        # dovelas caídas (bajas: se pasan caminando)
    # dos árboles viejos: troncos por tramos que se inclinan hacia adentro y brazos que se cruzan arriba
    T = "tronco"
    for s, dy in ((1, 0), (-1, 4)):
        def cj(x0, y0, z0, x1, y1, z1, t=0.0):
            a, b = sorted((s * x0, s * x1))
            L.cj(a, y0, z0, b, y1, z1, T, t)
        cj(54, 0, -13, 80, 22 + dy, 13, -0.4)
        cj(56, 22 + dy, -11 + s, 78, 48 + dy, 9 + s, -0.1)
        cj(52, 48 + dy, -8 - s, 74, 70 + dy, 12 - s, 0.1)
        cj(46, 70 + dy, -10 + s, 70, 90 + dy, 8 + s, 0.2)
        cj(34, 80 + dy, -9, 60, 100 + dy, 9, 0.2)
        cj(8, 86 + dy, -7 + 3 * s, 40, 100 + dy, 7 + 3 * s, 0.3)
        cj(-18, 90 + dy, -6 + 5 * s, 12, 102 + dy, 6 + 5 * s, 0.4)
        cj(-34, 86 + dy, -4 + 6 * s, -14, 96 + dy, 4 + 6 * s, 0.4)
        # raíces: dos al frente, una atrás; y las que abrazan la jamba
        cj(58, 0, -19, 68, 10 + dy, -13, -0.3), cj(60, 0, -20, 66, 4, -19, -0.5)
        cj(64, 0, 13, 74, 8 + dy, 19, -0.3), cj(66, 0, 19, 72, 3, 20, -0.5)
        cj(44, 26 + dy, -12, 56, 32 + dy, -10, 0.2), cj(42, 0, -12, 46, 30 + dy, -10, 0.0), cj(48, 36 + dy, 10, 56, 40 + dy, 12, 0.2), cj(50, 0, 10, 54, 38 + dy, 12, 0)
    L.quita(-40, 0, -22, 40, 68, 22)                                    # el paso, libre: 20 × 17
    L.cj(20, 0, 10, 32, 5, 19, "piedra", 0.2), L.cj(-34, 0, -19, -24, 4, -11, "piedra", -0.2)
    # follaje arriba (nada baja de y = 17 studs dentro del paso)
    for cx, cy, cz, rx, ry, rz in ((-48, 108, -2, 26, 10, 18), (44, 110, 2, 28, 10, 18), (0, 112, 0, 24, 8, 16), (-68, 94, 2, 12, 10, 18), (68, 96, -2, 12, 10, 18)):
        nube_hojas(L, r, cx, cy, cz, rx, ry, rz, come=0.5)
    L.quita(-82, 120, -22, 82, 122, 22), L.quita(-82, 0, -22, -80, 122, 22), L.quita(80, 0, -22, 82, 122, 22), L.quita(-82, 0, -22, 82, 122, -20), L.quita(-82, 0, 20, 82, 122, 22)
    for x, z, y, l in ((-76, -10, 84, 30), (76, 12, 86, 34), (-22, 14, 100, 26), (24, -13, 98, 24), (4, 13, 104, 18)):
        tira_h(L, r, x, z, y, l)
    L.quita(-40, 0, -22, 40, 68, 22)
    L.cj(20, 0, 10, 32, 5, 19, "piedra", 0.2), L.cj(-34, 0, -19, -24, 4, -11, "piedra", -0.2)
    vieja(L, (6, 8), (10, 18), musgo=0, grietas=2, mug=6)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        s = 1 if lado == "frente" else -1
        glifos(P, G, 44, (-47 * s,), 7, tipos=(1,))
        glifos(P, G, 54, (-47 * s,), 5, vivos=(), tipos=(0,))
        glifos(P, G, 36, (-47 * s,), 5, vivos=(), tipos=(2,))
        glifos(P, G, 22, (49 * s,), 7, vivos=(), tipos=(3,))
        greca(P, 70, *((-54, -28) if s > 0 else (28, 54)), 5, 3, -1.8)
    NA.pinta_corteza(L, r, T)
    NA.pinta_hojas(L, r, "hoja", 1.0, 2)
    sol = L.m > 0
    top = (L.m == NUM[T]) & ~correr(sol, 1, 1)
    v = top & (ruido3(L.m.shape, (7, 300, 7), 5) > 0.42)
    L.m[v] = NUM["hoja"]
    L.t[v] = r.choice([-1, 0, 1, 2], int(v.sum()))
    verde(L, r, 1.5, 0.6, CUATRO, (0, 1, 2, 3, 5, 8, 12), 0.4)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P, 1)
        P.tono(P.mats(T) & ((np.floor(a + np.floor(b / 24) * 3) % 7) == 0), -1.5)
        P.tono(P.mats(T) & ((np.floor(a + np.floor(b / 24) * 3) % 7) == 1), 0.8)
        tapete(P, r, 0.3, 11, "hoja", (T,))
        escurre(P, r, (0, 1, 2, 3, 5, 8), 1.0, corte=0.5, sobre=(T,))
    ND.filos(L, CUATRO, 0.9, 1.0, 1.0, mats=(T,))
    return pieza(P_(L.sin_piso()), P_(G))


# ═════════════ LA FACHADA DEL TEMPLO DEL GUARDIÁN ═════════════
# Cinco piezas (y el espejo de la jamba). Las orillas en X de todas son piedra lisa: en el juego se enciman 2 studs.
material("oroLuzH", Material(luz="#FFC64A", derrame=2, fuerza=0.4))
OROL = "oroLuzH"
GUARDIANCITO = """
....######....
...########...
...#oo##oo#...
...########...
....######....
.############.
##############
###.######.###
###.##oo##.###
###.#oooo#.###
###.##oo##.###
###.######.###
###.######.###
.##.######.##.
....######....
....###.###...
....##...##...
....##...##...
...###...###..
...###...###..
"""


def _sombra(M):
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]
    return S & ~M


def _guardiancito(P, G, a, b, vivo=False):
    """Guardián chico de cubos (14 × 20 cubitos: 5 studs de alto), relieve PINTADO: cuerpo claro, contorno hundido, ojos y núcleo de oro."""
    C = letras(GUARDIANCITO.replace("o", "#"))
    O = letras(GUARDIANCITO.replace("#", ".").replace("o", "#"))
    M, Mo = pon_s(P, C, a, b), pon_s(P, O, a, b)
    orilla = dilata(M) & ~M
    P.tono(orilla & P.mats(*PIEDRA), -2.6)
    P.tono(M & P.mats(*PIEDRA), 0.9)
    P.tono(_sombra(dilata(M)) & P.mats(*PIEDRA), 0.7)
    if vivo:
        P.luz(G, Mo, mat=OROL, surco=0)
    else:
        P.mat(Mo & P.mats(*PIEDRA), ORO, 0.6)


def _surco(P, M, dt=-2.8, mat=PIEDRA):
    """Dibujo hundido pintado: raya oscura con su canto claro."""
    P.tono(M & P.mats(*mat), dt)
    P.tono(_sombra(M) & P.mats(*mat), 0.9)


def _trasera(L, G, y, a0, a1):
    """La cara de la plaza: greca y un filete de oro viejo."""
    P = L.piel("atras")
    greca(P, y, a0, a1, 8, 5, -1.9)
    P.mat(P.rect(a0, y - 6, a1, y - 5) & P.mats(*PIEDRA), ORO, -0.4)


def templo_torre():
    """Torre de la esquina (18 × 44 × 12). Zócalo liso de 8 studs, cara colosal del Guardián de y = 18 a 34, cornisa a 36, corona rota hasta 44."""
    L = Lz(72, 176, 48, 301, mx=1, my=1, mz=1)
    r = L.r
    G = L.gemelo(0.2)
    L.cj(-36, 0, -24, 36, 32, 24, "piedra", -0.3)                   # zócalo (lo que se hunde en la torre izquierda)
    L.cj(-34, 32, -20, 34, 144, 21)                                 # fuste
    L.cj(-36, 144, -24, 36, 152, 24, "piedra", 0.5)                 # cornisa (y = 36 … 38)
    L.cj(-34, 138, -21, 34, 144, 22, ORO, -0.5)                     # filete de oro viejo bajo la cornisa
    L.cj(-34, 32, -22, -29, 138, -20, "piedra", 0.3), L.cj(29, 32, -22, 34, 138, -20, "piedra", 0.3)      # pilastras de las esquinas
    L.cj(-32, 152, -20, 32, 164, 20)                                # corona
    for a, b in ((-32, -20), (-12, 0), (8, 20)):                    # almenas disparejas
        L.cj(a, 164, -20, b, 176 - (4 if a == -12 else 0), 20)
    L.quita(-12, 164, -8, 0, 177, 8), L.quita(-28, 170, -21, -20, 177, 6)
    L.quita(14, 158, -21, 33, 177, 21), L.quita(22, 152, -21, 33, 158, 4), L.quita(8, 168, -21, 14, 177, 0)       # la quebradura
    # la cara colosal (sale 2–4 cubitos del fuste, nunca más que el zócalo)
    L.cj(-26, 74, -22, 26, 120, -20, "piedra", 0.2)                 # rostro
    L.cj(-31, 116, -24, 31, 136, -20, "piedra", 0.5)                # frente ancha
    L.cj(-31, 126, -25 + 1, 31, 130, -23, ORO, 0.2)                 # diadema de oro viejo
    L.cj(-5, 88, -24, 5, 116, -22, "piedra", 0.6)                   # nariz
    L.cj(-26, 88, -23, -20, 104, -22, "piedra", 0.4), L.cj(20, 88, -23, 26, 104, -22, "piedra", 0.4)     # pómulos
    L.cj(-24, 70, -24, 24, 88, -20, "piedra", -0.1)                 # quijada cuadrada
    L.quita(-20, 103, -22, -8, 113, -21), L.quita(8, 103, -22, 20, 113, -21)      # cuencas de los ojos
    L.quita(-17, 76, -24, 17, 83, -22)                              # la boca…
    for x in (-15, -7, 1, 9):                                       # …con sus dientes de piedra
        L.cj(x, 76, -23, x + 5, 82, -22, "piedra", 1.0)
    L.quita(19, 126, -25, 32, 137, -20), L.quita(25, 110, -25, 32, 126, -20), L.quita(-25, 70, -25, -15, 77, -20), L.quita(-32, 130, -25, -26, 137, -20)   # lo quebrado
    L.cj(-9, 34, -22, 9, 68, -20, "piedra", 0.3)                    # la columna de glifos
    L.cj(-22, 82, 21, 22, 130, 22, "piedra", 0.3)                   # tablero de atrás
    # el arbolito que sale de la quebradura
    for c in ((20, 152, 6, 26, 164, 12, 0), (22, 164, 8, 27, 170, 13, 0.3), (24, 140, 21, 28, 152, 23, -0.3), (26, 124, 21, 29, 140, 22, -0.5)):
        L.cj(*c[:6], "tronco", c[6])
    nube_hojas(L, r, 22, 171, 8, 12, 5, 12, come=0.4)
    L.quita(35, 150, -25, 37, 177, 25), L.quita(-37, 150, 23, 37, 177, 25)
    vieja(L, (7, 9), (14, 24), filas=[0, 8, 16, 24, 32] + list(range(40, 138, 8)) + [138, 144, 152, 164, 176], musgo=0, grietas=4)
    NA.pinta_corteza(L, r, "tronco")
    P = L.piel("frente")
    a, b = plano(P, 1)
    # ojos de oro encendidos con su marco, dientes, sienes
    for s in (-1, 1):
        x0, x1 = (8, 20) if s > 0 else (-20, -8)
        P.luz(G, P.rect(x0 + 1, 105, x1 - 1, 111), mat=OROL, surco=0)
        P.tono(P.rect(x0, 103, x1, 113) & ~P.rect(x0 + 1, 105, x1 - 1, 111) & P.mats(*PIEDRA), -3.0)
    P.tono(P.rect(-17, 76, 17, 83) & (P.d == L.cz - 22) & P.mats(*PIEDRA), -3.2)
    _surco(P, P.rect(-24, 114, -6, 115) | P.rect(6, 114, 24, 115) | P.rect(-20, 86, 20, 87))
    P.luz(G, pon_s(P, s_rombo(4, 2), 0, 128) & P.mats(ORO), mat=OROL, surco=-2.0)
    Do = P.mats(ORO)
    P.tono(Do & ((np.floor(a) % 6) == 0), -1.6)
    grieta(P, r, 18, 118, 46, 0.35, -1, -3.2), grieta(P, r, -20, 74, 26, -0.2, -1)
    marco_p(P, -9, 34, 9, 68, 1, -2.0)
    glifos(P, G, 36, (0,), 10, vivos=(), tipos=(3,)), glifos(P, G, 46, (0,), 10, vivos=(0,), tipos=(0,)), glifos(P, G, 56, (0,), 10, vivos=(), tipos=(2,))
    greca(P, 26, -30, 30, 8, 5, -1.6)
    # atrás: un glifo grande en lugar de la cara
    P = L.piel("atras")
    marco_p(P, -22, 82, 22, 130, 2, -2.2)
    R = pon_s(P, s_rombo(16, 4), 0, 106)
    _surco(P, R | P.rect(-18, 86, 18, 88) | P.rect(-18, 124, 18, 126))
    P.luz(G, P.rect(-3, 103, 3, 109), surco=-2.2)
    P.mat(P.rect(-22, 82, 22, 130) & ~P.rect(-20, 84, 20, 128) & P.mats(*PIEDRA), ORO, -0.6)
    greca(P, 26, -30, 30, 8, 5, -1.6), greca(P, 60, -30, 30, 8, 5, -1.8)
    for lado in ("der", "izq"):
        P = L.piel(lado)
        greca(P, 26, -18, 18, 8, 5, -1.6)
    verde(L, r, 1.3, 0.6, CUATRO, (0, 1, 2, 3, 5, 8, 12, 18), 0.42)
    lianas(L, "frente", ((-30, 144, 22), (30, 144, 40), (-14, 152, 10))), lianas(L, "atras", ((-28, 144, 34), (20, 144, 18)))
    L.mata(-32, 164, -20, -20, 167, -4), L.mata(0, 164, 8, 8, 167, 20)
    mata_cuelga(L, -36, 152, -24, 8, 14, 3), mata_cuelga(L, 6, 144, 21, 8, 12, 3)
    return pieza(P_(L.sin_piso()), P_(G))


def templo_muro():
    """Lienzo de muro (25 × 23 × 10): tablero hundido entre dos pilastras, tres medallones y la procesión de guardianes; pasto grueso arriba."""
    L = Lz(100, 92, 40, 303, mx=1, my=1, mz=1)
    r = L.r
    G = L.gemelo(0.2)
    L.cj(-50, 0, -20, 50, 10, 20, "piedra", -0.3)                   # zócalo
    L.cj(-50, 10, -16, 50, 80, 16)                                  # paño
    L.cj(-50, 10, -19, -38, 80, 19), L.cj(38, 10, -19, 50, 80, 19)  # pilastras
    L.cj(-50, 78, -20, 50, 86, 20, "piedra", 0.5)                   # cornisa
    L.quita(-36, 14, -17, 36, 42, -15)                              # friso de la procesión, un cubito más hondo
    for cx in (-24, 0, 24):                                         # medallones
        L.cj(cx - 9, 50, -18, cx + 9, 68, -16, "piedra", 0.4)
    for cx in (-28, -14, 0, 14, 28):                                # la procesión: guardianes de 5 studs en relieve bajo
        L.cj(cx - 5, 22, -16, cx + 5, 31, -15, "piedra", 0.7), L.cj(cx - 3, 31, -16, cx + 3, 35, -15, "piedra", 0.9)
        L.cj(cx - 4, 15, -16, cx - 1, 22, -15, "piedra", 0.4), L.cj(cx + 1, 15, -16, cx + 4, 22, -15, "piedra", 0.4)
    L.quita(40, 80, -21, 51, 87, -12), L.quita(-22, 82, 14, -10, 87, 21)
    vieja(L, (7, 9), (14, 24), filas=[0, 10, 18, 26, 34, 42, 50, 59, 68, 78, 86], musgo=0, grietas=3)
    P = L.piel("frente")
    a, b = plano(P, 1)
    for i, cx in enumerate((-24, 0, 24)):
        P.mat(P.rect(cx - 9, 50, cx + 9, 68) & ~P.rect(cx - 7, 52, cx + 7, 66) & P.mats(*PIEDRA), ORO, -0.3 if i != 1 else 0.3)
    glifos(P, G, 54, (-24, 0, 24), 10, vivos=(1,), tipos=(0, 1, 3))
    P.tono(P.rect(-36, 14, 36, 42) & (P.d == L.cz - 15) & P.mats(*PIEDRA), -1.1)
    for i, cx in enumerate((-28, -14, 0, 14, 28)):
        ojos = P.rect(cx - 2, 32, cx - 1, 34) | P.rect(cx + 1, 32, cx + 2, 34)
        nucleo = P.rect(cx - 1, 25, cx + 1, 29) | P.rect(cx - 2, 26, cx + 2, 28)
        if i == 2:
            P.luz(G, ojos | nucleo, mat=OROL, surco=0)
        else:
            P.mat((ojos | nucleo) & P.mats(*PIEDRA), ORO, 0.8)
        P.tono((P.rect(cx - 4, 22, cx - 3, 30) | P.rect(cx + 3, 22, cx + 4, 30) | P.rect(cx - 5, 30, cx + 5, 31)) & P.mats(*PIEDRA), -1.8)
    P.mat(P.rect(-36, 44, 36, 45) & P.mats(*PIEDRA), ORO, -0.2)
    _surco(P, P.rect(-36, 15, 36, 16))
    for s in (-44, 44):
        marco_p(P, s - 4, 16, s + 4, 74, 1, -1.8)
        _surco(P, pon_s(P, GLIFOS5[2], s, 60) | pon_s(P, GLIFOS5[3], s, 30))
    _trasera(L, G, 64, -36, 36)
    P = L.piel("atras")
    marco_p(P, -36, 14, 36, 56, 1, -1.8)
    _surco(P, pon_s(P, np.kron(GLIFOS7[0], np.ones((2, 2), bool)).astype(bool), 0, 34))
    verde(L, r, 1.4, 0.9, CUATRO, (0, 1, 2, 3, 5, 8, 12, 18), 0.4)
    lianas(L, "frente", ((-32, 78, 26), (20, 78, 14), (34, 78, 30))), lianas(L, "atras", ((-20, 78, 20), (30, 78, 28)))
    # pasto grueso arriba, colgando por las dos caras
    L.mata(-50, 86, -20, -18, 90, 20), L.mata(-18, 86, -20, 16, 92, 20), L.mata(16, 86, -18, 40, 89, 20), L.mata(-40, 90, -6, -26, 92, 10)
    mata_cuelga(L, -46, 86, -20, 10, 16, 2), mata_cuelga(L, -10, 86, -20, 8, 10, 2), mata_cuelga(L, 22, 86, -20, 10, 20, 2)
    mata_cuelga(L, -34, 86, 18, 10, 14, 2), mata_cuelga(L, 6, 86, 18, 8, 22, 2), mata_cuelga(L, 32, 86, 18, 8, 9, 2)
    return pieza(P_(L.sin_piso()), P_(G))


def templo_muro_bajo():
    """La parte más vieja (25 × 17 × 11): orilla de arriba quebrada en escalones (14 … 17), hueco tapado con escombro y una raíz, glifo grande medio borrado."""
    L = Lz(100, 68, 44, 305, mx=1, my=1, mz=1)
    r = L.r
    G = L.gemelo(0.2)
    L.cj(-50, 0, -22, 50, 8, 22, "piedra", -0.3)
    L.cj(-50, 8, -18, 50, 56, 18)
    for x0, x1, h, z0, z1 in ((-50, -28, 68, -18, 18), (-28, -8, 60, -18, 18), (12, 34, 64, -18, 6), (12, 34, 60, 6, 18), (34, 50, 58, -18, 18), (-28, -18, 64, 2, 18)):
        L.cj(x0, 56, z0, x1, h, z1)
    # el hueco con su escombro y la raíz
    hueco_arco(L, 22, 8, 14, 42, -19, -8)
    for c in ((9, 8, -17, 22, 20, -8, -0.5), (20, 8, -16, 35, 28, -8, 0.2), (11, 20, -15, 24, 32, -8, -0.2), (24, 28, -14, 33, 37, -8, 0.4), (15, 8, -22, 31, 14, -18, -0.4), (3, 8, -21, 13, 11, -18, 0.1)):
        L.cj(*c[:6], "piedra", c[6])
    for c in ((25, 34, -13, 30, 42, -8, 0), (21, 31, -17, 29, 35, -13, 0.3), (18, 18, -19, 22, 33, -16, 0), (15, 11, -21, 19, 20, -18, -0.3), (9, 8, -22, 16, 11, -20, -0.5)):
        L.cj(*c[:6], "tronco", c[6])
    vieja(L, (7, 9), (14, 26), filas=[0, 8, 16, 24, 32, 40, 48, 56, 64], musgo=0, grietas=5)
    NA.pinta_corteza(L, r, "tronco")
    P = L.piel("frente")
    a, b = plano(P, 1)
    Dg = np.kron(s_espiral(7, 1, 0), np.ones((4, 4), bool)).astype(bool)
    M = pon_s(P, Dg, -28, 32)
    g = gordo(r, P.n, 3)
    _surco(P, M & (g > 0.32), -2.4)
    P.tono(M & (g <= 0.32) & P.mats(*PIEDRA), -0.7)
    E = M & ~dilata(~M)
    P.luz(G, E & P.rect(-42, 18, -24, 34) & (g > 0.32), surco=0)
    marco_p(P, -46, 14, -10, 50, 1, -1.6)
    dovelas(L, "frente", 22, 28, 14, g=5, n=9)
    _trasera(L, G, 46, -44, 44)
    verde(L, r, 1.7, 1.0, CUATRO, (0, 1, 2, 3, 5, 8, 12, 18, 24), 0.38)
    lianas(L, "frente", ((-46, 56, 20), (40, 56, 16), (-4, 56, 12))), lianas(L, "atras", ((-30, 56, 24), (24, 56, 14)))
    L.mata(-8, 56, -18, 12, 59, 4), L.mata(34, 58, -6, 50, 61, 18), L.mata(-28, 60, -18, -14, 63, -4)
    mata_cuelga(L, -4, 56, -20, 8, 12, 2), mata_cuelga(L, 38, 58, -20, 8, 10, 2), mata_cuelga(L, -42, 56, 18, 10, 12, 2)
    return pieza(P_(L.sin_piso()), P_(G))


_JAMBA = []


def templo_jamba():
    """El pilón junto a la puerta (17 × 32 × 12); el lado de la puerta es −X. Repisa libre a y = 14 de x = −8 a −1 (ahí va el pebetero del juego);
    de 14 a 31 sigue sólo x = −1 … +8, roto en diagonal. `TemploJambaB` es esta misma, espejeada en X al escribir (misma textura)."""
    if _JAMBA:
        return _JAMBA[0]
    L = Lz(68, 128, 48, 307, mx=1, my=1, mz=1)
    r = L.r
    G = L.gemelo(0.2)
    L.cj(-34, 0, -24, 34, 8, 24, "piedra", -0.3)                    # zócalo
    L.cj(-32, 8, -22, 32, 56, 22)                                   # cuerpo bajo, todo el ancho
    L.cj(-33, 49, -23, 33, 56, 23, "piedra", 0.5)                   # moldura: la repisa queda a y = 56 (14 studs)
    L.cj(-4, 56, -20, 32, 124, 20)                                  # la parte alta
    L.cj(-4, 82, -22, 33, 88, 22, "piedra", 0.5)
    for x0, x1, h in ((-4, 5, 92), (5, 14, 104), (14, 23, 114)):    # rota en diagonal: baja hacia la puerta
        L.quita(x0 - 1, h, -23, x1, 129, 23)
    L.quita(23, 118, -23, 34, 129, -2), L.quita(-5, 86, -23, 5, 93, -8), L.quita(5, 98, 6, 14, 105, 23)
    L.cj(-30, 14, -23, -6, 46, -22, ORO, 0.2)                       # la placa de oro viejo, bajo la repisa
    L.cj(8, 14, -23, 24, 46, -22, "piedra", 0.3)                    # tablero de glifos a su lado
    L.cj(2, 70, -22, 28, 78, -20, "piedra", 0.5), L.cj(12, 60, -22, 18, 70, -20, "piedra", 0.6), L.cj(4, 57, -21, 26, 60, -20, "piedra", -0.2)   # carita de guardián: ceja, nariz, quijada
    vieja(L, (7, 9), (14, 24), filas=[0, 8, 16, 24, 32, 40, 49, 56, 64, 73, 82, 88, 97, 106, 115, 124], musgo=0, grietas=4)
    P = L.piel("frente")
    a, b = plano(P, 1)
    Po = P.rect(-30, 14, -6, 46)
    P.tono(Po & ~P.rect(-28, 16, -8, 44) & P.mats(ORO), -1.8)
    Rb = pon_s(P, s_rombo(9, 3), -18, 30) | P.rect(-19, 29, -16, 32)
    P.luz(G, Rb & P.mats(ORO), mat=OROL, surco=-2.2)
    marco_p(P, 8, 14, 24, 46, 1, -2.0)
    glifos(P, G, 18, (16,), 10, vivos=(), tipos=(3,)), glifos(P, G, 32, (16,), 10, vivos=(0,), tipos=(1,))
    P.luz(G, P.rect(5, 64, 10, 68) | P.rect(20, 64, 25, 68), mat=OROL, surco=-2.6)
    greca(P, 52, -30, 30, 8, 5, -1.6)
    P.mat(P.rect(-4, 84, 33, 86) & P.mats(*PIEDRA), ORO, -0.4)
    _trasera(L, G, 44, -28, 28)
    P = L.piel("atras")
    marco_p(P, -24, 12, 24, 36, 1, -1.8)
    _surco(P, pon_s(P, np.kron(GLIFOS7[3], np.ones((2, 2), bool)).astype(bool), 0, 24))
    P = L.piel("arriba")
    a, b = plano(P, 1)
    verde(L, r, 1.3, 0.5, CUATRO, (0, 1, 2, 3, 5, 8, 12, 18), 0.42)
    lianas(L, "frente", ((26, 82, 20), (6, 82, 10))), lianas(L, "atras", ((-20, 82, 22), (-28, 49, 12)))
    L.mata(23, 124, -2, 32, 127, 20), L.mata(14, 114, -20, 23, 117, -4), L.mata(-4, 92, 0, 5, 95, 20)
    mata_cuelga(L, 24, 82, -22, 8, 12, 2), mata_cuelga(L, 10, 82, 20, 8, 14, 2)
    _JAMBA.append(pieza(P_(L.sin_piso()), P_(G)))
    return _JAMBA[0]


def templo_caido():
    """Pedazo de torre caído de punta y encajado, chueco (12 × 18 × 9): se le ve media cara con un ojo apagado."""
    L = Lz(28, 64, 24, 309, mx=3, my=3)
    r = L.r
    L.cj(-14, 0, -9, 14, 64, 11)
    L.cj(-14, 30, -11, 14, 44, -9, "piedra", 0.5)                   # la frente de la cara
    L.cj(-14, 36, -11, 14, 39, -10, ORO, -0.4)
    L.cj(-14, 6, -10, 8, 30, -9, "piedra", 0.2)                     # medio rostro
    L.quita(-10, 20, -10, 2, 28, -9)                                # la cuenca
    L.cj(-14, 54, -11, 14, 60, 12, "piedra", 0.4)                   # un pedazo de cornisa
    L.quita(6, 0, -12, 15, 12, 12), L.quita(-15, 0, -12, -8, 5, 12), L.quita(8, 12, -12, 15, 22, 0), L.quita(-15, 60, -12, 0, 65, 12), L.quita(4, 44, 4, 15, 54, 12)
    vieja(L, (7, 9), (12, 20), musgo=0, grietas=2, mug=0)
    P = L.piel("frente")
    P.mat(P.rect(-9, 21, 1, 27), ORO, -2.4)                         # el ojo apagado
    P.tono(P.rect(-10, 20, 2, 28) & ~P.rect(-9, 21, 1, 27), -2.6)
    grieta(P, r, -4, 44, 30, 0.3, -1, -3.2)
    verde(L, r, 1.6, 0.8, CUATRO, (0, 1, 2, 3, 4, 6, 9), 0.4)
    L.mata(-14, 60, -4, 0, 63, 12), L.mata(-17, 30, -4, -14, 44, 8)
    partes = [P_(L, en=(4, 62, 0), giro=(9, 20, 166), art=(4, 62, 0))]
    S = Lz(16, 10, 12, 311, mx=2, my=3)
    S.cj(-8, 0, -6, 8, 10, 6)
    S.quita(2, 6, -7, 9, 11, 0)
    vieja(S, (5, 6), (8, 14), musgo=0, grietas=1, mug=0)
    verde(S, S.r, 1.5, 0.8, CUATRO, (0, 1, 2, 3, 4), 0.4)
    S.mata(-8, 10, -2, 0, 12, 6)
    partes.append(P_(S, en=(-12, 0, -11), giro=(0, 25, 9), art=(-12, 0, -11)))
    return pieza(*partes)


def espejar(carpeta, nombre):
    """Voltea en X las mallas de `nombre` dentro del glb y de la ficha ya escritos (la textura es la misma que la de su gemela)."""
    import json, struct
    from pathlib import Path
    ruta = Path(carpeta) / "Hitos.glb"
    d = ruta.read_bytes()
    nj = struct.unpack("<I", d[12:16])[0]
    g = json.loads(d[20:20 + nj])
    b = bytearray(d[20 + nj + 8:])
    hechos = 0
    for nodo in g["nodes"]:
        if not nodo["name"].startswith(nombre):
            continue
        nodo["translation"][0] = -nodo["translation"][0]
        prim = g["meshes"][nodo["mesh"]]["primitives"][0]
        for k in ("POSITION", "NORMAL"):
            ac = g["accessors"][prim["attributes"][k]]
            v = g["bufferViews"][ac["bufferView"]]
            A = np.frombuffer(b, np.float32, ac["count"] * 3, v["byteOffset"]).reshape(-1, 3).copy()
            A[:, 0] = -A[:, 0]
            b[v["byteOffset"]:v["byteOffset"] + A.nbytes] = A.tobytes()
            if "min" in ac:
                ac["min"], ac["max"] = [float(x) for x in A.min(0)], [float(x) for x in A.max(0)]
        ac = g["accessors"][prim["indices"]]
        v = g["bufferViews"][ac["bufferView"]]
        I = np.frombuffer(b, np.uint32, ac["count"], v["byteOffset"]).reshape(-1, 3)[:, ::-1].copy()
        b[v["byteOffset"]:v["byteOffset"] + I.nbytes] = I.tobytes()
        hechos += 1
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    ruta.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(b)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(b), 0x004E4942) + bytes(b))
    rf = Path(carpeta) / "Hitos.json"
    f = json.loads(rf.read_text())
    for z in f["piezas"]:
        if z["nombre"].startswith(nombre):
            z["centro"][0] = -z["centro"][0]
    rf.write_text(json.dumps(f, ensure_ascii=False, indent=1))
    return f, hechos


TOPES = dict(AcueductoArco=900, AcueductoFin=800, AcueductoCaido=420, PuenteLado=850, CeibaTronco=1900, CeibaCopa=1500, Zigurat=2400, Estela=420, PuertaVerde=1300,
             TemploTorre=1000, TemploMuro=700, TemploMuroBajo=600, TemploJamba=700, TemploJambaB=700, TemploCaido=350)
MEDIDAS = dict(AcueductoArco=(24, 37.25, 8), AcueductoFin=(16, 37.25, 8), AcueductoCaido=(18, 7, 12), PuenteLado=(50, 12, 3.6), CeibaTronco=(38, 50, 38), CeibaCopa=(66, 26, 66),
               Zigurat=(44, 20, 49), Estela=(7, 16, 4), PuertaVerde=(40, 30, 10),
               TemploTorre=(18, 44, 12), TemploMuro=(25, 23, 10), TemploMuroBajo=(25, 17, 11), TemploJamba=(17, 32, 12), TemploJambaB=(17, 32, 12), TemploCaido=(12, 18, 9))       # en studs DEL JUEGO
PIEZAS = {"AcueductoArco": acueducto_arco, "AcueductoFin": acueducto_fin, "AcueductoCaido": acueducto_caido, "PuenteLado": puente_lado, "CeibaTronco": ceiba_tronco,
          "CeibaCopa": ceiba_copa, "Zigurat": zigurat, "Estela": estela, "PuertaVerde": puerta_verde,
          "TemploTorre": templo_torre, "TemploMuro": templo_muro, "TemploMuroBajo": templo_muro_bajo, "TemploJamba": templo_jamba, "TemploJambaB": templo_jamba, "TemploCaido": templo_caido}


def revisar(ficha):
    """Medidas en studs del juego (el modelo crece ×2) y triángulos contra el tope."""
    t = {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3))
        a["tri"] += z["triangulos"]
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], 2 * (z["centro"][i] - z["tam"][i] / 2))
            a["hi"][i] = max(a["hi"][i], 2 * (z["centro"][i] + z["tam"][i] / 2))
    mal = []
    for n, a in t.items():
        tam = [h - l for l, h in zip(a["lo"], a["hi"])]
        print(f"  {n:14s} {a['tri']:5d}/{TOPES[n]:5d} {'  ' if a['tri'] <= TOPES[n] else '¡¡'} " + " × ".join(f"{v:5.2f}" for v in tam)
              + "   x[%.2f,%.2f] y[%.2f,%.2f] z[%.2f,%.2f]" % (a["lo"][0], a["hi"][0], a["lo"][1], a["hi"][1], a["lo"][2], a["hi"][2]))
        for e, (v, q) in enumerate(zip(tam, MEDIDAS[n])):
            if abs(v - q) > q * 0.05:
                mal.append(f"{n}: {'xyz'[e]} mide {v:.2f}, se pidió {q}")
        if a["tri"] > TOPES[n]:
            mal.append(f"{n}: {a['tri']} triángulos, tope {TOPES[n]}")
    print("\n".join(["REVISAR:"] + mal) if mal else "medidas y triángulos: bien")
    print(f"  mallas: {len(ficha['piezas'])}, triángulos: {ficha['triangulos']}")


if __name__ == "__main__":
    import time
    t0 = time.time()
    args = [a for a in sys.argv[1:]]
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Hitos_tmp"
    ficha = hacer("Hitos", PIEZAS, TOPES, carpeta, solo)
    if not solo or "TemploJambaB" in solo:
        ficha, n = espejar(carpeta, "TemploJambaB")
        print(f"  TemploJambaB espejeada ({n} mallas)")
    revisar(ficha)
    print(f"{time.time() - t0:.0f} s")
