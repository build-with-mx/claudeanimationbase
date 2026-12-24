"""La Fundición Hundida: la arena del Autómata en Ruinas y su entrada (el brazo caído y el elevador). Un modelo: `Fundicion`.

Uso: fundicion.py [carpeta] [Pieza,Pieza…]      (sin argumentos escribe sal/Fundicion.glb/.json con todo)
Con lista de piezas escribe en sal/Fundicion_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.
Cada pieza trae su tamaño de cubito (`k`): 2 = cubitos de 1/4 de stud (muros y cosas enormes), 1.5 y 1 para lo que se ve de cerca.
El relieve se pinta; sólo se esculpe lo que cambia la silueta. Herramientas de ruinas.py; bronce, engranes y símbolo de automata.py."""
import sys
from ruinas import *
import automata as A
from automata import glifo, manchar, chorrear

material("cobre", Material(["#230B0B", "#3F130E", "#5E2110", "#823515", "#A64E1E", "#C66C2E", "#E08E48", "#F2B673", "#FBDDA6"], 4, 0.3, 0.45, 0.5, 1.1))
material("bronceNegro", Material(["#080506", "#120C0B", "#1F1511", "#30211A", "#443023", "#5B422D", "#75583A", "#93734B", "#B4925F"], 3, 0.3, 0.5, 0.55, 1.1))
material("tierra", Material(["#1C120C", "#2C1D12", "#402B19", "#553A22", "#6B4B2C", "#826039", "#9A7748"], 3, ruido=0.9))
GRIS = ("piedraGris",)
METALES = ("bronce", "laton", "cobre", "bronceNegro", "hierro")
G23, G17, G13 = glifo(23, 3, True), glifo(17, 3), glifo(13, 2)


# ───────────── ayudas ─────────────
def ejes(L, paso=1, c=(0, 0, 0)):
    """Coordenadas centradas de cada cubito (x, y, z), en escalones de `paso` simétricos respecto a `c`."""
    p = (paso,) * 3 if np.isscalar(paso) else paso
    s = []
    for e, (n, o) in enumerate(zip(L.m.shape, (L.cx, L.cy, L.cz))):
        v = np.arange(n) - o + 0.5 - c[e]
        if p[e] > 1:
            v = (np.floor(v / p[e]) + 0.5) * p[e]
        s.append(v.reshape([-1 if k == e else 1 for k in range(3)]))
    return s


def plano(P, paso=1, c=(0, 0)):
    """Coordenadas centradas (a, b) de la hoja de una Piel."""
    s = []
    for e in range(2):
        v = np.arange(P.n[e]) - P.c0[e] + 0.5 - c[e]
        if paso > 1:
            v = (np.floor(v / paso) + 0.5) * paso
        s.append(v.reshape((-1, 1) if e == 0 else (1, -1)))
    return s


def rem(P, a0, a1, b, paso=4, d=3.0):
    """Hilera de remaches pintados."""
    M, S = P.hoja(), P.hoja()
    A0, A1, B = int(a0 + P.c0[0]), int(a1 + P.c0[0]), int(b + P.c0[1])
    if not (0 < B < P.n[1]):
        return
    M[max(0, A0):max(0, A1):paso, B] = True
    S[max(0, A0):max(0, A1):paso, B - 1] = True
    P.tono(M, d), P.tono(S, -2.2)


def rem_v(P, a, b0, b1, paso=4, d=3.0):
    M, S = P.hoja(), P.hoja()
    A0, B0, B1 = int(a + P.c0[0]), int(b0 + P.c0[1]), int(b1 + P.c0[1])
    if not (0 <= A0 < P.n[0]):
        return
    M[A0, max(1, B0):max(1, B1):paso] = True
    S[A0, max(1, B0) - 1:max(1, B1) - 1:paso] = True
    P.tono(M, d), P.tono(S, -2.2)


def placa(P, a0, b0, a1, b1, mat="bronce", tono=0.0, paso=4, sobre=None, filo=True):
    """Placa de metal PINTADA sobre la piel: canto claro arriba, sombra abajo y remaches."""
    M = P.rect(a0, b0, a1, b1)
    if mat:
        P.mat(M, mat, tono, sobre=sobre)
    if filo:
        P.tono(P.rect(a0, b0, a1, b0 + 1), -2.0), P.tono(P.rect(a0, b1 - 1, a1, b1), 1.3), P.tono(P.rect(a1 - 1, b0, a1, b1), -1.0), P.tono(P.rect(a0, b0, a0 + 1, b1), 0.6)
    if paso and b1 - b0 >= 6:
        rem(P, a0 + 2, a1 - 1, b1 - 3, paso), rem(P, a0 + 2, a1 - 1, b0 + 2, paso)
    elif paso:
        rem(P, a0 + 2, a1 - 1, (b0 + b1) // 2, paso)
    return M


def tubo(L, eje, p, q, d0, d1, r, mat="cobre", bridas=(), mb="laton", tono=0.0, gb=2, sb=1):
    """Tubo de sección cuadrada con su banda de luz pintada (metal que parece metal) y bridas.
    eje 0/1/2; (p, q) = centro en los otros dos ejes, en orden; r = medio ancho."""
    o = [e for e in range(3) if e != eje]

    def caja(a, b, rr, m, t):
        lo, hi = [0] * 3, [0] * 3
        lo[eje], hi[eje] = a, b
        lo[o[0]], hi[o[0]], lo[o[1]], hi[o[1]] = p - rr, p + rr, q - rr, q + rr
        return L.cj(*lo, *hi, m, t)
    b = caja(d0, d1, r, mat, tono)
    x0, y0, z0, x1, y1, z1 = b
    c = max(1, r // 2)
    if eje == 1:
        L.t[x0 + c, y0:y1, z0:z1] += 2.4
        L.t[x1 - 1, y0:y1, z0:z1] -= 1.6
        L.t[x0:x1, y0:y1, z0 + c] += 2.0
        L.t[x0:x1, y0:y1, z1 - 1] -= 1.4
    else:
        L.t[x0:x1, y1 - 1 - c, z0:z1] += 2.4
        L.t[x0:x1, y0, z0:z1] -= 1.8
        if r >= 3:
            L.t[x0:x1, y0 + 1, z0:z1] -= 0.8
    for d in bridas:
        bb = caja(d, d + gb, r + sb, mb, 1.0)
        L.t[bb[0]:bb[3], bb[1], bb[2]:bb[5]] -= 1.5
    return b


def rueda(L, c, R, g, eje=2, n=8, diente=3, ancho=None, paso=2, mat="laton", rayos=4, hueco="carbon", cubo="bronce", masa=1):
    """Engrane barato: disco escalonado con dientes cuadrados; el calado va PINTADO de negro. c = centro (centrado)."""
    x = ejes(L, 1, c)
    o = [e for e in range(3) if e != eje]
    q = ejes(L, paso, c)
    a, b, h = q[o[0]], q[o[1]], x[eje]
    r = np.hypot(a, b)
    ancho = ancho or max(2, int(R * 0.42))
    dientes = np.zeros(np.broadcast_shapes(a.shape, b.shape), bool)
    for k in range(n):
        th = 2 * np.pi * k / n
        u, v = a * np.cos(th) + b * np.sin(th), -a * np.sin(th) + b * np.cos(th)
        dientes |= (u > R - 2) & (u <= R + diente) & (np.abs(v) <= ancho / 2)
    losa = np.abs(h) < g / 2
    L.forma(((r <= R) | dientes) & losa, mat)
    L.t[np.broadcast_to(dientes & (r > R) & losa, L.m.shape)] = 1
    if hueco:
        aro = (r > R * 0.38) & (r <= R * 0.76)
        rayo = np.zeros_like(aro)
        for k in range(rayos):
            th = np.pi * k / rayos + 0.4
            rayo |= np.abs(-a * np.sin(th) + b * np.cos(th)) <= max(1.5, R * 0.13)
        cara = np.broadcast_to(aro & ~rayo & (np.abs(h) >= g / 2 - 1) & losa, L.m.shape)
        L.m[cara] = NUM[hueco]
        L.t[cara] = -1
        borde = np.broadcast_to((r > R * 0.76) & (r <= R * 0.76 + paso) & losa, L.m.shape) & (L.m == NUM[mat])
        L.t[borde] += 1.0
    if cubo:
        L.forma((np.maximum(np.abs(a), np.abs(b)) <= max(2, R * 0.26)) & (np.abs(h) < g / 2 + masa), cubo, -1)
        L.forma((np.maximum(np.abs(a), np.abs(b)) <= max(1, R * 0.11)) & (np.abs(h) < g / 2 + masa + 1), "hierro", 1)


def viejo(L, sem=1, largo=8, lleno=0.5, manchas=0.68, oxido=0.0, de=("bronce",), hierro=0.0):
    """El tiempo sobre el metal: cardenillo que escurre y mancha en el bronce, óxido en el hierro."""
    chorrear(L, largo, lleno * 0.9, sem, de)
    if manchas:
        manchar(L, "cardenillo", de, 7, manchas, sem)
    if oxido:
        manchar(L, "oxido", de, 5, 1 - oxido * 0.8, sem + 31)
    if hierro:
        manchar(L, "oxido", ("hierro",), 4, 1 - hierro * 0.8, sem + 47)


def piedra(L, alto=14, ancho=(18, 34), lados=CUATRO, tapa=True, filas=None, mug=6, fuerza=1.0):
    for lado in lados:
        P = L.piel(lado)
        sillares(P, L.r, alto, ancho, GRIS, filas, fuerza)
        if mug:
            T = np.zeros(P.n, np.float32)
            for k in range(mug):
                T[:, P.c0[1] + k] = -1.3 * (1 - k / mug)
            P.tono(P.mats(*GRIS), T)
    if tapa:
        sillares(L.piel("arriba"), L.r, 16, (14, 28), GRIS, fuerza=0.8)


def musgo(L, fuerza=1.0, tapa=0.3, lados=CUATRO, sobre=GRIS, largo=(0, 0, 1, 2, 3, 4, 6, 9), corte=0.45, zona_y=None):
    """Musgo pintado sólo donde cae agua: manchas arriba y tiras que escurren."""
    if tapa:
        tapete(L.piel("arriba"), L.r, tapa, sobre=sobre, orilla=1.0)
    for lado in lados:
        P = L.piel(lado)
        Z = None
        if zona_y is not None:
            Z = P.rect(-999, zona_y, 999, 9999)
        escurre(P, L.r, largo, fuerza, corte=corte, sobre=sobre, zona=Z)


def signo(L, G, lado, a, b, D=G17, mat="ambar", caja=None, marco_=0, fondo=None):
    """Símbolo de luz pegado a la piel, centrado en (a, b)."""
    P = L.piel(lado, caja)
    if fondo is not None:
        h, w = D.shape
        P.tono(P.rect(a - w / 2 - marco_, b - h / 2 - marco_, a + w / 2 + marco_, b + h / 2 + marco_), fondo)
    return P.luz(G, P.pon(D, a, b), mat)


def cadena(L, x, z, y0, y1, r=2, mat="hierro", paso=5):
    """Cadena gorda barata: eslabones alternos (uno ancho en X, otro en Z), macizos, con el hueco pintado."""
    y, k = y0, 0
    while y < y1:
        h = min(paso, y1 - y)
        if k % 2 == 0:
            b = L.cj(x - r, y, z - 1, x + r, y + h, z + 1, mat, 0.5)
            if r >= 2 and h >= 4:
                L.t[b[0] + 1:b[3] - 1, b[1] + 1:b[4] - 1, b[2]:b[5]] = -3
        else:
            L.cj(x - 1, y, z - r, x + 1, y + h, z + r, mat, -0.5)
        y += h - 1 if h == paso else h
        k += 1


def chaflan(L, r, c, y0, y1, pasos=1, ancho=2):
    """Corta las cuatro esquinas verticales de un cuadro de medio lado r: c cubitos en `pasos` escalones."""
    for i in range(pasos):
        d = c - i * ancho
        e = (i + 1) * ancho if pasos > 1 else c
        for sx in (-1, 1):
            for sz in (-1, 1):
                x0, x1 = sorted((sx * r, sx * (r - (e if pasos > 1 else c))))
                z0, z1 = sorted((sz * r, sz * (r - d)))
                L.quita(x0, y0, z0, x1, y1, z1)


# ═════════════════════════ LA SALA ═════════════════════════
PERFIL = [(-72, -60, 176), (-60, -44, 168), (-44, -20, 182), (-20, -8, 172), (-8, 14, 160), (14, 30, 166), (30, 46, 184), (46, 60, 174), (60, 72, 176)]


def pared(tipo="A"):
    """Panel de muro de 36 × 46 × 7 studs (cubitos de 1/4). Frente en z = −14…−8; espalda en z = +14."""
    L = Lz(144, 184, 28, 41 if tipo == "A" else 42, mx=4, my=4, k=2.0)
    r = L.r
    G = L.gemelo()
    L.cj(-72, 0, -8, 72, 184, 14, "piedraGris")
    zo = L.cj(-72, 0, -11, 72, 14, 14, "piedraGris", -0.5)
    quiebra(L, PERFIL if tipo == "A" else [(-a1, -a0, h) for a0, a1, h in PERFIL], -16, 16, 184)
    for s in (-1, 1):  # pilastras de bronce en los extremos: tapan la junta con el panel vecino
        x0, x1 = sorted((s * 72, s * 61))
        L.cj(x0, 0, -14, x1, 14, -8, "piedraGris", -0.5)
        L.cj(x0, 14, -13, x1, 164, -8, "bronce")
        L.cj(x0, 86, -14, x1, 98, -8, "laton", 0.5)
        L.cj(x0, 158, -14, x1, 170, -8, "piedraGris", 0.5)
    pintas = []
    if tipo == "A":
        L.cj(-61, 86, -10, 61, 98, -8, "bronce")                    # banda remachada
        # boca de horno alargada
        L.cj(-52, 28, -11, 0, 56, -8, "bronce", -0.5)
        L.quita(-48, 32, -11, -4, 52, -3)
        L.cj(-48, 32, -3, -4, 52, -1, "ambar")
        L.cj(-40, 34, -3, -12, 42, -1, "ambarClaro")
        for x in (-41, -33, -25, -17, -9):
            L.cj(x - 1, 32, -10, x + 1, 52, -9, "hierro", 0.5)
        L.cj(-54, 56, -12, 2, 60, -8, "laton", 0.5)                  # cejilla del horno
        # dos tubos de cobre que suben y se doblan
        tubo(L, 1, 38, -11, 0, 126, 3, bridas=(14, 60, 110))
        tubo(L, 0, 126, -11, -30, 41, 3, bridas=(-6, 18))
        tubo(L, 1, -30, -11, 123, 150, 3, bridas=(146,))
        L.cj(-35, 150, -13, -25, 154, -8, "laton", 0.5)
        tubo(L, 1, 50, -10, 0, 142, 2, bridas=(14, 86))
        tubo(L, 0, 142, -10, 48, 61, 2)
        # válvula de rueda
        rueda(L, (50, 44, -13), 6, 2, 2, n=4, diente=1, ancho=4, paso=2, mat="oxido", rayos=2, masa=0, cubo="laton")
        # panel del símbolo
        L.quita(-56, 108, -8, -22, 148, -7)
    else:
        # nicho redondo de 28 studs para el engrane gigante
        x, y, z = ejes(L, 8, (0, 92, 0))
        x1, y1, z1 = ejes(L, 1)
        rr = np.hypot(x, y)
        L.forma((rr <= 64) & (rr > 56) & (z1 >= -10) & (z1 < -8), "bronce")           # marco
        L.forma((rr <= 56) & (z1 >= -10) & (z1 < 4), None)
        L.cj(-6, 86, 0, 6, 98, 4, "hierro", 0.5)                      # eje (queda dentro del cubo del engrane)
        L.cj(-61, 14, -11, 61, 22, -8, "bronce", -0.5)               # cenefa baja
        tubo(L, 0, 172 - 142, -10.5, -61, 61, 2, bridas=(-40, 38))
    piedra(L, 18, (22, 40), filas=[0, 14, 32, 50, 68, 86, 100, 120, 140, 158, 176, 190], mug=10)
    # ── pintura ──
    F = L.piel("frente")
    for s in (-1, 1):
        x0, x1 = sorted((s * 72, s * 61))
        for b in range(18, 160, 4):
            pass
        rem_v(F, x0 + 2, 18, 84, 5), rem_v(F, x1 - 3, 18, 84, 5), rem_v(F, x0 + 2, 100, 156, 5), rem_v(F, x1 - 3, 100, 156, 5)
        F.tono(F.rect(x0 + 4, 20, x1 - 4, 82), -1.2), F.tono(F.rect(x0 + 4, 102, x1 - 4, 154), -1.2)
        rem(F, x0 + 2, x1 - 1, 92, 3)
    if tipo == "A":
        rem(F, -58, 60, 95, 5), rem(F, -58, 60, 88, 5)
        F.tono(F.rect(-61, 91, 61, 93), -1.5)
        rem(F, -50, -1, 54, 4), rem(F, -50, -1, 30, 4)
        signo(L, G, "frente", -39, 128, G23)
        F.tono(F.rect(-56, 108, -22, 148), -1.0)
        marco_p(F, -56, 108, -22, 148, 1, -2.0)
        placa(F, 4, 22, 28, 44, "bronce", -0.5, 4, sobre=GRIS)
        F.tono(F.rect(8, 26, 24, 40), -1.4)
        placa(F, 2, 112, 26, 118, "hierro", 0, 4, sobre=GRIS)
        for _ in range(3):
            grieta(F, r, int(r.integers(-20, 30)), int(r.integers(120, 170)), int(r.integers(14, 30)), r.uniform(-0.5, 0.5))
        grieta(F, r, 10, 80, 26, 0.3)
    else:
        x, y = plano(F, 8, (0, 92))
        rr = np.hypot(x, y)
        x1, y1 = plano(F, 1, (0, 92))
        r1 = np.hypot(x1, y1)
        ang = np.arctan2(y1, x1)
        aro = (rr <= 64) & (rr > 56)
        F.tono(aro & (np.floor(ang / (np.pi / 12)) % 2 == 0), 0.0)
        M = aro & (np.abs(((ang / (np.pi / 10)) % 1) - 0.5) < 0.09) & (np.abs(r1 - 60) < 6)
        F.tono(M, 2.5)
        fondo = (rr <= 56)
        F.tono(fondo, -1.6)
        F.tono(fondo & (r1 > 30) & (r1 < 33), -1.5)
        F.tono(fondo & (r1 < 16), -1.0)
        rem(F, -58, 60, 18, 4)
        signo(L, G, "frente", 0, 166 - 2, G13 if False else G17)
        for a in (-52, 52):
            signo(L, G, "frente", a, 30 + 6, G13)
        grieta(F, r, -40, 176, 22, 0.4), grieta(F, r, 48, 150, 18, -0.3)
    viejo(L, 3, 10, 0.5, 0.7, 0.08, de=("bronce", "laton"))
    viejo(L, 5, 6, 0.3, 0.8, 0, de=("cobre",))
    musgo(L, 1.2, 0.5, lados=("frente",), largo=(0, 1, 2, 3, 5, 7, 10, 14), corte=0.42, zona_y=120)
    return pieza(P_(L.sin_piso()), P_(G))


def engrane_mayor():
    L = A.engrane(44, 16, 9, 8, eje=2, paso=4, sem=11, rayos=3, masa=2, verde=0.74)
    L.k = 2.0
    return pieza(P_(L))


def engrane_medio():
    L = A.engrane(20, 10, 6, 4, eje=2, paso=2, sem=12, rayos=2, masa=1, verde=0.76)
    L.k = 2.0
    return pieza(P_(L))


def columna(rota=False):
    """Columna de 12 × 44 × 12 studs (cubitos de 3/16): alma de piedra de esquinas cortadas, tres anillos de bronce, tubos y paneles."""
    H = 235
    L = Lz(64, 92 if rota else H, 64, 51 + rota, mx=4, my=4, k=1.5)
    r = L.r
    G = L.gemelo()

    def tramo(y0, y1, R, c, mat="piedraGris", tono=0.0):
        L.cj(-R, y0, -(R - c), R, y1, R - c, mat, tono)
        return L.cj(-(R - c), y0, -R, R - c, y1, R, mat, tono)
    tope = 92 if rota else H
    tramo(0, 14, 32, 5, tono=-0.5)
    tramo(14, min(tope, 210), 26, 6)
    tramo(14, 24, 30, 6, "bronce")
    tramo(84, 98, 29, 6, "bronce")
    if not rota:
        tramo(160, 174, 29, 6, "bronce")
        tramo(210, 222, 29, 5, tono=0.3)
        tramo(222, H, 32, 5, tono=0.5)
    # paneles hundidos al frente y atrás, a la altura de la vista (6 a 14 studs)
    for s in (-1, 1):
        z0, z1 = sorted((s * 26, s * 25))
        L.quita(-17, 32, z0, 17, 78, z1)
    # tubos por dos lados
    for z, rr in ((-11, 3), (9, 2)):
        tubo(L, 1, 28 + (3 - rr), z, 14, min(tope - (10 if rota else 0), 210), rr, bridas=[b for b in (120,) if b < tope - 12])
    tubo(L, 1, -29, 0, 14, min(tope - (22 if rota else 0), 210), 3, bridas=[b for b in (28, 72, 130, 196) if b < tope - 24], mat="bronce", mb="laton")
    L.cj(-33, 40, -9, -25, 64, 9, "bronce", -0.5)               # caja de empalme
    if rota:
        # quebrada entre 13 y 17 studs (70–92), con varillas dobladas
        for (x0, z0, x1, z1, h) in ((-34, -34, -6, 6, 80), (-6, -34, 34, -8, 72), (-34, 6, 2, 34, 74), (2, -8, 34, 34, 84), (10, 4, 34, 34, 70)):
            L.quita(x0, h, z0, x1, 99, z1)
        L.cj(-12, 78, 8, 0, 92, 20, "piedraGris", 0.5)
        for x, z, h, dx in ((-16, -14, 91, 6), (12, -18, 86, -7), (18, 16, 88, 5)):
            L.cj(x, 70, z, x + 2, h, z + 2, "hierro", 0.5)
            x0, x1 = sorted((x, x + dx))
            L.cj(x0, h - 2, z, x1 + 2, h, z + 2, "hierro", 1.0)
    piedra(L, 16, (16, 30), filas=[0, 14, 24, 44, 64, 84, 98, 118, 139, 160, 174, 192, 210, 222, 240], mug=8)
    for lado in CUATRO:
        P = L.piel(lado)
        for y0, y1 in ((14, 24), (84, 98), (160, 174)):
            if y1 > tope:
                continue
            rem(P, -30, 31, y1 - 3, 4), rem(P, -30, 31, y0 + 2, 4)
            P.tono(P.rect(-32, (y0 + y1) // 2 - 1, 32, (y0 + y1) // 2 + 1) & P.mats("bronce"), -1.4)
        if not rota:
            P.mat(P.rect(-32, 222, 32, 226), "bronce", 0, sobre=GRIS)
            rem(P, -30, 31, 224, 4)
            P.pon(A.greca(52, 7, 2, 10), 0, 230, M := P.hoja())
            P.tono(M & P.mats(*GRIS), -2.0)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        Z = P.rect(-17, 32, 17, 78)
        P.tono(Z, -1.0)
        placa(P, -17, 32, 17, 78, None, 0, 0)
        P.mat((P.rect(-20, 29, 20, 81) & ~P.rect(-17, 32, 17, 78)), "bronce", 0.0)
        rem(P, -19, 20, 79, 5), rem(P, -19, 20, 30, 5), rem_v(P, -19, 32, 78, 5), rem_v(P, 18, 32, 78, 5)
        signo(L, G, lado, 0, 59, G23)
        signo(L, G, lado, 0, 39, letras("###.###.###"))
        if not rota:
            signo(L, G, lado, 0, 139, G13)
    for lado in ("der", "izq"):
        P = L.piel(lado)
        if lado == "izq":
            placa(P, -9, 40, 9, 64, None, 0, 4)
            signo(L, G, lado, 0, 52, G13, caja=None)
        if not rota:
            signo(L, G, lado, -14 if lado == "der" else 14, 139, G13)
        for _ in range(2):
            grieta(P, r, int(r.integers(-14, 14)), int(r.integers(100, 150)) if not rota else 60, int(r.integers(12, 24)), r.uniform(-0.4, 0.4))
    viejo(L, 7, 9, 0.5, 0.7, 0.08, de=("bronce", "laton"))
    viejo(L, 8, 6, 0.3, 0.82, 0, de=("cobre",))
    if rota:
        musgo(L, 1.0, 0.5, largo=(0, 1, 2, 3, 4, 6), zona_y=60)
        manchar(L, "oxido", ("hierro",), 3, 0.6, 3)
    else:
        musgo(L, 0.9, 0.4, largo=(0, 1, 2, 3, 5, 8), zona_y=200)
    return pieza(P_(L.sin_piso()), P_(G))


def viga():
    """Viga de hierro en doble T, 44 × 5 × 5 studs; origen en el centro de su punta sana, corre a +X; la otra punta, doblada y rota."""
    L = Lz(176, 12, 20, 61, mx=2, my=2, mz=2, bajo=10, k=2.0)
    partes = []

    def tramo(x0, x1, sem, rota=False):
        T = Lz(x1 - x0, 12, 20, sem, mx=2, my=2, mz=2, bajo=8, k=2.0)
        w = (x1 - x0) // 2
        T.cj(-w, 4, -10, w, 6, 10, "hierro"), T.cj(-w, -6, -10, w, -4, 10, "hierro"), T.cj(-w, -4, -2, w, 4, 2, "hierro", -0.8)
        if rota:
            T.quita(w - 10, 2, -11, w, 7, 11), T.quita(w - 18, 4, -11, w - 10, 7, 2), T.quita(w - 5, -6, -11, w, 0, 0)
        for lado in ("frente", "atras"):
            P = T.piel(lado)
            rem(P, -w + 2, w - 1, 4.5, 4, 2.5), rem(P, -w + 2, w - 1, -5.5, 4, 2.5)
            P.tono(P.rect(-w, -4, w, 4), -0.6)
            for xx in range(-w + 10, w - 4, 22):
                P.tono(P.rect(xx, -4, xx + 2, 4), 2.0), P.tono(P.rect(xx + 2, -4, xx + 3, 4), -2.0)
        P = T.piel("arriba")
        rem(P, -w + 2, w - 1, -8, 4, 2.5), rem(P, -w + 2, w - 1, 7, 4, 2.5)
        manchar(T, "oxido", ("hierro",), 6, 0.66, sem)
        manchar(T, "oxido", ("hierro",), 2.5, 0.8, sem + 3)
        return T
    T1, T2, T3 = tramo(0, 120, 61), tramo(0, 34, 62), tramo(0, 26, 63, True)
    partes.append(P_(T1, (120, 0, 0)))
    partes.append(P_(T2, (240 + 32, -3, 0), (0, 0, -7), (240 + 32, -3, 0)))
    partes.append(P_(T3, (240 + 64 + 24, -10, 0), (0, 0, -16), (240 + 64 + 24, -10, 0)))
    return partes


def gancho():
    """Cadena gruesa con gancho, 3 × 18 × 3 studs; cuelga: origen arriba."""
    L = Lz(24, 0, 24, 65, mx=2, my=2, bajo=146, k=1.0)
    L.cj(-12, -5, -12, 12, 0, 12, "bronce")
    y, k = -6, 0
    while y > -92:
        if k % 2 == 0:
            b = L.cj(-9, y - 22, -3, 9, y, 3, "hierro", 0.5)
            L.t[b[0] + 5:b[3] - 5, b[1] + 5:b[4] - 5, :] = -3
        else:
            b = L.cj(-3, y - 22, -9, 3, y, 9, "hierro", -0.3)
            L.t[:, b[1] + 5:b[4] - 5, b[2] + 5:b[5] - 5] = -3
        y -= 17
        k += 1
    L.cj(-7, -108, -7, 7, -96, 7, "bronce")
    L.cj(-4, -124, -4, 4, -108, 4, "hierro", 0.5)            # vástago
    L.cj(-12, -144, -4, 10, -137, 4, "hierro", 0.5)          # fondo del gancho
    L.cj(-12, -137, -4, -5, -120, 4, "hierro")               # lomo
    L.cj(5, -137, -4, 12, -126, 4, "hierro", 1.0)            # punta
    manchar(L, "oxido", ("hierro",), 4, 0.6, 2)
    viejo(L, 3, 5, 0.5, 0.7)
    return pieza(P_(L))


# ═════════════════════════ EL PISO ═════════════════════════
def rejilla():
    """Rejilla de 14 × 0.6 × 14 studs: la cara de arriba queda a 0.3 (se camina encima); abajo, metal fundido."""
    L = Lz(112, 5, 112, 71, mx=1, my=1, k=1.0)
    L.cj(-56, 0, -56, 56, 5, 56, "bronce")
    L.cj(-48, 0, -48, 48, 5, 48, "hierro")
    for i in range(7):
        x0 = -45 + i * 13
        for z0, z1 in ((-45, -3), (3, 45)):
            L.quita(x0, 1, z0, x0 + 12 - 4, 6, z1)
            L.cj(x0, 0, z0, x0 + 8, 3, z1, "ambar")
            if i % 2 == 0:
                L.cj(x0 + 2, 0, z0 + 6 + 5 * (i % 3), x0 + 6, 3, z0 + 22 + 5 * (i % 3), "ambarClaro")
            else:
                L.cj(x0 + 2, 0, z1 - 20 - 3 * i, x0 + 6, 3, z1 - 8 - 3 * i, "ambarClaro")
    P = L.piel("arriba")
    rem(P, -54, 55, -52, 6), rem(P, -54, 55, 51, 6)
    for a in (-52, 51):
        M = P.hoja()
        M[int(a + P.c0[0]), 4::6] = True
        P.tono(M, 3)
    P.tono(P.rect(-49, -49, 49, 49) & ~P.rect(-48, -48, 48, 48), -2.5)
    P.tono(P.rect(-48, -1, 48, 1), -1.5)
    for sx in (-1, 1):
        for sz in (-1, 1):
            P.pon(letras("###\n#..\n#.."), sx * 51, sz * 51, M := P.hoja())
    manchar(L, "oxido", ("hierro",), 6, 0.72, 1)
    manchar(L, "cardenillo", ("bronce",), 6, 0.62, 2)
    return pieza(P_(L.sin_piso(), (0, -2.6, 0)))


def canal():
    """Tramo de canal de 14 × 0.6 × 5 studs con metal fundido corriendo; empalma por sus puntas en X."""
    L = Lz(112, 5, 40, 73, mx=1, my=1, k=1.0)
    L.cj(-56, 0, -20, 56, 5, 20, "piedraGris")
    L.quita(-56, 2, -11, 56, 6, 11)
    L.cj(-56, 0, -11, 56, 3, 11, "ambar")
    for x0, x1, z0, z1 in ((-56, -30, -5, 1), (-30, -2, -2, 5), (-2, 22, -6, -1), (22, 56, -1, 4), (-44, -20, 5, 8), (4, 40, -9, -7)):
        L.cj(x0, 2, z0, x1, 3, z1, "ambarClaro")
    for z0, z1 in ((-20, -11), (11, 20)):
        P = L.piel("arriba", L.b(-56, 3, z0, 56, 5, z1))
        sillares(P, L.r, 100, (22, 34), GRIS)
        P.mat(P.rect(-56, z0 + (0 if z0 > 0 else 7), 56, z0 + (2 if z0 > 0 else 9)), "bronce", 0)
        rem(P, -54, 56, z0 + (1 if z0 > 0 else 8), 6, 2.5)
    for lado in ("frente", "atras"):
        sillares(L.piel(lado), L.r, 100, (22, 34), GRIS)
    manchar(L, "cardenillo", ("bronce",), 5, 0.62, 2)
    L.esconder("der", np.ones(L.m.shape, bool)), L.esconder("izq", np.ones(L.m.shape, bool))
    return pieza(P_(L.sin_piso(), (0, -2.6, 0)))


def losa():
    """Losa de 14 × 0.5 × 14 studs con placa de bronce remachada; cara de arriba a 0.25."""
    L = Lz(112, 4, 112, 75, mx=1, my=1, k=1.0)
    c = L.cj(-56, 0, -56, 56, 4, 56, "piedraGris")
    L.quita(-56, 2, -56, -48, 5, -50), L.quita(44, 2, 50, 56, 5, 56), L.quita(50, 1, -56, 56, 5, -52)
    P = L.piel("arriba")
    sillares(P, L.r, 38, (30, 46), GRIS, fuerza=1.1)
    placa(P, -22, -22, 22, 22, "bronce", 0, 5)
    P.tono(P.rect(-17, -17, 17, 17) & ~P.rect(-16, -16, 16, 16), -2.0)
    D = np.kron(glifo(9, 1, True), np.ones((3, 3), bool)).astype(bool)
    P.tono(P.pon(G23, 0, 0), -2.6)
    rem_v(P, -20, -19, 20, 5), rem_v(P, 19, -19, 20, 5)
    grieta(P, L.r, -40, 50, 40, 0.5, -1.0), grieta(P, L.r, 36, -20, 30, -0.3, -1.0)
    P.tono(P.rect(-56, -56, 56, -55) | P.rect(-56, -56, -55, 56), 1.0), P.tono(P.rect(-56, 55, 56, 56) | P.rect(55, -56, 56, 56), -2.0)
    manchar(L, "cardenillo", ("bronce",), 6, 0.6, 4)
    a, b = plano(P)
    P.tono(P.mats(*GRIS) & (ruido3((*P.n, 1), 14, 5)[..., 0] > 0.62), -1.0)       # hollín y desgaste
    for lado in CUATRO:
        sillares(L.piel(lado), L.r, 100, (30, 46), GRIS)
    return pieza(P_(L.sin_piso(), (0, -2.0, 0)))


# ═════════════════════════ LOS BULTOS ═════════════════════════
def calavera(sem=5, s=1):
    """Cabeza de un autómata chico: caja de bronce con visera oscura y un ojo apagado."""
    L = Lz(18, 16, 16, sem, mx=2, my=2, k=1.0)
    L.cj(-9, 0, -8, 9, 14, 8, "bronce"), L.cj(-10, 9, -9, 10, 12, 9, "piedraGris", 0.5), L.cj(-7, 14, -6, 7, 16, 6, "laton")
    L.cj(-7, 0, -9, 7, 3, -8, "laton", 0.5)
    P = L.piel("frente")
    P.mat(P.rect(-7, 4, 7, 8), "carbon", -1)
    P.mat(P.rect(-5, 5, -2, 8), "hierro", 2), P.mat(P.rect(2, 5, 5, 8), "carbon", -2)
    for a in (-4, 0, 4):
        P.tono(P.rect(a, 0, a + 1, 3), -3)
    viejo(L, sem, 5, 0.6, 0.6)
    return L


def monton(tipo="A"):
    """Montón de chatarra con silueta de montaña: base de escombro y encima cosas que se reconocen."""
    partes = []
    if tipo == "A":
        W, H, D, sem = 144, 72, 104, 81
        capas = ((-72, -46, 72, 46, 0, 12), (-62, -40, 58, 44, 12, 22), (-50, -30, 40, 38, 22, 34), (-36, -22, 26, 30, 34, 46), (-22, -12, 14, 20, 46, 56))
    else:
        W, H, D, sem = 88, 48, 72, 83
        capas = ((-44, -32, 44, 32, 0, 9), (-36, -26, 32, 28, 9, 18), (-24, -16, 20, 20, 18, 28), (-12, -8, 10, 12, 28, 36))
    L = Lz(W, H, D, sem, mx=2, my=2, k=1.0)
    r = L.r
    for k, (x0, z0, x1, z1, y0, y1) in enumerate(capas):
        L.cj(x0, y0, z0, x1, y1, z1, ("oxido", "bronce", "hierro", "bronceNegro", "bronce")[k % 5], -0.5)
    # pintar la base como un revoltijo de placas: cuadros de distinto metal
    for lado in CUATRO + ("arriba",):
        P = L.piel(lado)
        na, nb = P.n
        for _ in range(60 if tipo == "A" else 34):
            w, h = int(r.integers(8, 22)), int(r.integers(5, 14))
            a, b = int(r.integers(0, na - 4)), int(r.integers(0, nb - 2))
            M = np.zeros(P.n, bool)
            M[a:a + w, b:b + h] = True
            mat = r.choice(["bronce", "hierro", "oxido", "bronceNegro", "laton", "piedraGris", "cobre"], p=[0.24, 0.2, 0.16, 0.16, 0.06, 0.12, 0.06])
            P.mat(M, mat, float(r.choice([-1, -0.5, 0, 0.5])))
            E = np.zeros(P.n, bool)
            E[a:a + w, b:b + 1] = True
            E[a + w - 1:a + w, b:b + h] = True
            P.tono(E, -2.2)
            T = np.zeros(P.n, bool)
            T[a:a + w, b + h - 1:b + h] = True
            P.tono(T, 1.2)
            if w > 12 and mat in ("bronce", "hierro", "bronceNegro"):
                R_ = np.zeros(P.n, bool)
                R_[a + 2:a + w - 1:4, min(nb - 1, b + h - 3)] = True
                P.tono(R_, 2.5)
    viejo(L, sem, 6, 0.5, 0.66, 0.2, de=("bronce", "laton", "cobre"), hierro=0.35)
    partes.append(P_(L.sin_piso()))
    # ── cosas reconocibles ──
    if tipo == "A":
        # engrane grande medio enterrado, recargado
        E = Lz(60, 60, 8, 21, mx=4, my=4, k=1.0)
        rueda(E, (0, 30, 0), 24, 6, 2, n=8, diente=5, paso=2, mat="laton", rayos=3)
        viejo(E, 3, 6, 0.6, 0.6, de=("laton", "bronce"))
        partes.append(P_(E, (-34, 2, -28), (-20, 18, 12), (-34, 30, -28)))
        E2 = Lz(40, 8, 40, 22, mx=6, my=4, k=1.0)
        rueda(E2, (0, 3, 0), 14, 5, 1, n=8, diente=3, paso=2, mat="laton")
        viejo(E2, 4, 4, 0.5, 0.62, de=("laton", "bronce"))
        partes.append(P_(E2, (30, 26, 16), (14, 30, -18), (30, 26, 16)))
        # cubo de piedra con símbolo, arriba
        C = Lz(26, 24, 26, 23, mx=2, my=2, k=1.0)
        G = C.gemelo()
        cc = C.cj(-13, 0, -13, 13, 24, 13, "piedraGris")
        C.muerde(cc, 3, (3, 6), 2)
        piedra(C, 12, (12, 20), mug=0)
        for lado in ("frente", "der"):
            signo(C, G, lado, 0, 12, G13)
        P = C.piel("arriba")
        P.mat(P.rect(-13, -13, 13, 13) & ~P.rect(-10, -10, 10, 10), "bronce", 0)
        musgo(C, 0.8, 0.3)
        en, giro = (-4, 44, 4), (12, 24, -14)
        partes += [P_(C, en, giro, en), P_(G, en, giro, en)]
        # tubos que salen
        T = Lz(60, 10, 10, 24, mx=2, my=2, k=1.0)
        tubo(T, 0, 5, 0, -30, 30, 4, bridas=(-30, 6), sb=1)
        T.quita(26, 3, -3, 31, 7, 3)
        viejo(T, 5, 4, 0.4, 0.75, de=("cobre",))
        partes.append(P_(T, (38, 34, -14), (0, -24, 28), (38, 34, -14)))
        partes.append(P_(T, (-40, 16, 30), (0, 60, -14), (-40, 16, 30)))
        # placa grande recargada
        Pl = Lz(40, 30, 4, 25, mx=2, my=2, k=1.0)
        Pl.cj(-20, 0, -2, 20, 30, 2, "bronce")
        Pl.quita(12, 22, -3, 21, 31, 3), Pl.quita(-21, 26, -3, -14, 31, 3)
        for lado in ("frente", "atras"):
            P = Pl.piel(lado)
            placa(P, -18, 2, 18, 28, None, 0, 4)
            P.tono(P.rect(-14, 6, 10, 20), -1.2)
            P.tono(P.pon(G13, -2, 13), 2.0)
        viejo(Pl, 6, 8, 0.6, 0.6, 0.15)
        partes.append(P_(Pl, (30, 6, -34), (-24, -12, 8), (30, 6, -34)))
        # resorte (cilindro pintado a rayas)
        R_ = Lz(12, 30, 12, 26, mx=2, my=2, k=1.0)
        R_.cj(-6, 0, -6, 6, 30, 6, "hierro")
        R_.quita(-6, 0, -6, -4, 30, -4), R_.quita(4, 0, -6, 6, 30, -4), R_.quita(-6, 0, 4, -4, 30, 6), R_.quita(4, 0, 4, 6, 30, 6)
        for y in range(0, 30, 4):
            R_.t[:, y + 2:y + 4, :] = -3
            R_.t[:, y + 1, :] = 2
        partes.append(P_(R_, (-56, 6, -26), (0, 20, 38), (-56, 6, -26)))
        K = calavera(27)
        partes.append(P_(K, (10, 20, -32), (-16, -22, 8), (10, 20, -32)))
        # viga que asoma
        V = Lz(70, 8, 8, 28, mx=2, my=2, k=1.0)
        V.cj(-35, 0, -4, 35, 2, 4, "hierro"), V.cj(-35, 6, -4, 35, 8, 4, "hierro"), V.cj(-35, 2, -1, 35, 6, 1, "hierro", -1)
        manchar(V, "oxido", ("hierro",), 4, 0.5, 2)
        partes.append(P_(V, (16, 40, 14), (0, 38, 30), (16, 40, 14)))
    else:
        E2 = Lz(40, 8, 40, 32, mx=6, my=4, k=1.0)
        rueda(E2, (0, 3, 0), 15, 5, 1, n=8, diente=3, paso=2, mat="laton")
        viejo(E2, 4, 4, 0.5, 0.62, de=("laton", "bronce"))
        partes.append(P_(E2, (-18, 20, -14), (-50, 20, 10), (-18, 20, -14)))
        C = Lz(20, 18, 20, 33, mx=2, my=2, k=1.0)
        G = C.gemelo()
        cc = C.cj(-10, 0, -10, 10, 18, 10, "piedraGris")
        C.muerde(cc, 2, (3, 5), 2)
        piedra(C, 9, (10, 18), mug=0)
        signo(C, G, "frente", 0, 9, G13)
        en, giro = (8, 26, 4), (-14, -20, 10)
        partes += [P_(C, en, giro, en), P_(G, en, giro, en)]
        T = Lz(44, 8, 8, 34, mx=2, my=2, k=1.0)
        tubo(T, 0, 4, 0, -22, 22, 3, bridas=(-22, 4), sb=1)
        viejo(T, 5, 4, 0.4, 0.75, de=("cobre",))
        partes.append(P_(T, (22, 18, -16), (0, 30, 30), (22, 18, -16)))
        K = calavera(35)
        partes.append(P_(K, (-22, 6, -24), (-10, 26, -12), (-22, 6, -24)))
    return partes


POT = 25  # inclinación del crisol (grados hacia −Z)


def crisol():
    """Olla colosal de bronce negro, inclinada hacia −Z, con horquilla y dos cadenas. Cuelga: el origen es el centro del borde."""
    L = Lz(64, 0, 64, 91, mx=6, my=6, bajo=44, k=2.0)
    x, y, z = ejes(L, (4, 1, 4))
    rr = np.hypot(x, z)
    for y0, y1, R, mat, t in ((-40, -34, 16, "bronceNegro", -1), (-34, -26, 22, "bronceNegro", -0.5), (-26, -5, 27, "bronceNegro", 0), (-5, 0, 30, "bronce", 0.5)):
        L.forma((rr <= R) & (y > y0) & (y < y1), mat, t)
    L.forma((rr <= 24) & (y > -2), None)
    L.forma((rr <= 24) & (y > -4) & (y < -2), "ambar")
    x1, y1, z1 = ejes(L, 2)
    L.forma((np.abs(np.hypot(x1 + 3, z1 - 2) - 10) < 3) & (y > -4) & (y < -2) & (rr <= 24), "ambarClaro")
    L.forma((np.hypot(x1 - 6, z1 + 10) < 5) & (y > -4) & (y < -2), "ambarClaro")
    # pico por donde rebosa
    L.cj(-8, -5, -36, 8, 0, -28, "bronce", 0.5)
    L.cj(-5, -4, -36, 5, 0, -22, "ambar")
    L.cj(-2, -4, -36, 2, 0, -24, "ambarClaro")
    L.cj(-5, -14, -37, 5, -4, -36, "ambar"), L.cj(-3, -22, -37, 1, -14, -36, "ambar"), L.cj(-2, -10, -37, 2, -4, -36, "ambarClaro")
    # muñones
    for s in (-1, 1):
        x0, x1_ = sorted((s * 26, s * 33))
        L.cj(x0, -18, -5, x1_, -8, 5, "hierro", 0.5)
    for lado in CUATRO:
        P = L.piel(lado)
        rem(P, -30, 31, -2, 4)
        P.mat(P.rect(-30, -23, 30, -17) & P.mats("bronceNegro"), "bronce", 0), rem(P, -29, 30, -20, 4), P.tono(P.rect(-30, -24, 30, -23), -2)
        for a in (-18, -6, 6, 18):
            rem_v(P, a, -34, -6, 6, 2.0)
    P = L.piel("frente")
    P.tono(P.pon(G17, 0, -14) & P.mats("bronceNegro", "bronce"), 3.0)
    manchar(L, "carbon", ("bronceNegro",), 7, 0.6, 3, tono=0)
    viejo(L, 9, 8, 0.5, 0.72, 0.1, de=("bronce",))
    a = np.array((0, -13 * 2.0, 0))
    R = matriz((-POT, 0, 0))
    p = R @ (np.zeros(3) - a) + a          # a dónde va a dar el centro del borde
    en, art = tuple(-p), tuple(a - p)
    partes = [P_(L, en, (-POT, 0, 0), art)]
    # horquilla (no se inclina) y cadenas
    Hq = Lz(72, 26, 12, 92, mx=2, my=2, mz=4, bajo=20, k=2.0)
    for s in (-1, 1):
        x0, x1_ = sorted((s * 32, s * 36))
        Hq.cj(x0, -18, -3, x1_, 12, 3, "hierro")
        x0, x1_ = sorted((s * 31, s * 36))
        Hq.cj(x0, -19, -5, x1_, -7, 5, "bronce")
        cadena(Hq, s * 16, 0, 12, 26, 2)
    Hq.cj(-36, 8, -3, 36, 13, 3, "hierro")
    Hq.cj(-10, 6, -4, 10, 15, 4, "bronce")
    for lado in ("frente", "atras"):
        P = Hq.piel(lado)
        rem(P, -34, 35, 11, 4, 2.5)
        P.tono(P.pon(G13 if False else glifo(7, 1, True), 0, 10.5), -3)
        for s in (-1, 1):
            rem_v(P, s * 34 - (1 if s > 0 else 0), -16, 8, 4, 2.5)
    manchar(Hq, "oxido", ("hierro",), 5, 0.6, 2)
    viejo(Hq, 4, 5, 0.5, 0.7)
    partes.append(P_(Hq, (0, float(a[1] - p[1]) + 26.0, float(-p[2] + a[2]))))
    return partes


def chorro():
    """El metal que cae: bloques escalonados, todo luz en dos tonos. Cuelga: origen arriba. 3.4 × 20 × 3.4 studs."""
    L = Lz(14, 0, 14, 95, mx=1, my=1, bajo=80, k=2.0)
    for y0, y1, x0, x1, mat in ((-20, 0, -7, 7, "ambar"), (-36, -20, -5, 4, "ambarClaro"), (-56, -36, -6, 6, "ambar"), (-70, -56, -3, 5, "ambarClaro"), (-80, -70, -5, 5, "ambar")):
        L.cj(x0, y0, x0 if mat == "ambar" else -x1, x1, y1, x1 if mat == "ambar" else -x0, mat)
    return pieza(P_(L))


def tubo_f():
    """Tubo vertical de 4 × 26 × 4 studs con bridas y válvula, para pegar a los muros."""
    L = Lz(16, 104, 16, 97, mx=2, my=2, k=2.0)
    L.cj(-5, 0, -3, 5, 104, 3, "cobre"), L.cj(-3, 0, -5, 3, 104, 5, "cobre")
    L.t[-3 + L.cx, :, :] += 2.4
    L.t[-2 + L.cx, :, :] += 1.2
    L.t[3 + L.cx:5 + L.cx, :, :] -= 1.5
    L.t[:, :, -1 + L.cz] += 1.0
    for y in (0, 34, 100):
        L.cj(-8, y, -8, 8, y + 4, 8, "laton", 0.5)
    L.cj(-6, 44, -6, 6, 58, 6, "bronce")
    L.cj(-5, 46, -8, 5, 56, -6, "oxido"), L.cj(-2, 43, -8, 2, 59, -6, "oxido"), L.cj(-8, 49, -8, 8, 53, -6, "oxido")
    P = L.piel("frente")
    P.mat(P.rect(-4, 47, 4, 55) & ~P.rect(-1, 43, 1, 59) & ~P.rect(-8, 50, 8, 52), "carbon", -1), P.mat(P.rect(-1, 50, 1, 52), "laton", 2)
    for lado in CUATRO:
        P = L.piel(lado)
        rem(P, -7, 8, 2, 3), rem(P, -7, 8, 102, 3), rem(P, -7, 8, 36, 3), rem(P, -5, 6, 56, 3), rem(P, -5, 6, 46, 3)
        P.mat(P.rect(-5, 76, 5, 80), "laton", 1), P.tono(P.rect(-5, 75, 5, 76), -2)
    viejo(L, 3, 8, 0.5, 0.74, de=("cobre", "bronce", "laton"))
    return pieza(P_(L.sin_piso()))


# ═════════════════════════ LA ENTRADA ═════════════════════════
def brazo_caido():
    """El brazo izquierdo del Autómata, tirado de lado y medio hundido (cubitos de 3/16; 30 × 15 × 15 studs).
    Corre en X: hombro roto en −X, puño-martillo en +X (parado: su eje largo va hacia arriba). El lado del torso mira a −Z."""
    L = Lz(160, 40, 72, 101, mx=4, my=4, mz=6, bajo=40, k=1.5)
    r = L.r
    G = L.gemelo()
    # hombro: bloque de piedra y tambor de bronce
    S = L.cj(-74, -26, -26, -50, 26, 26, "piedraGris")
    L.muerde(S, 5, (3, 6), 1)
    L.cj(-79, -17, -17, -74, 17, 17, "piedraGris", 0.5)
    x, y, z = ejes(L, (4, 4, 1), (-50, 0, 0))
    rr = np.hypot(x, y)
    L.forma((rr <= 21) & (np.abs(z) < 21), "bronce")
    L.forma((rr <= 23) & (np.abs(z) >= 18) & (np.abs(z) < 22), "bronce", -1.0)
    # el muñón arrancado (lado del torso, −Z): aro de hierro roto y cables vivos
    L.forma((rr <= 14) & (z < -21) & (z > -29), "hierro")
    L.forma((rr <= 9) & (z < -24) & (z > -30), None)
    L.quita(-64, 4, -30, -50, 16, -25)
    L.cj(-56, -7, -27, -53, -4, -25, "celeste"), L.cj(-49, 1, -27, -46, 4, -25, "celeste"), L.cj(-53, -3, -32, -51, -1, -25, "celeste"), L.cj(-46, -8, -30, -44, -6, -25, "celeste")
    L.cj(-53, -3, -34, -47, -1, -32, "hierro", 1)
    # brazo corto y codo
    L.cj(-30, -12, -12, -12, 12, 12, "bronce", -1)
    x, y, z = ejes(L, (2, 2, 1), (-10, 0, 0))
    rr = np.hypot(x, y)
    L.forma((rr <= 14) & (np.abs(z) < 18), "bronce", -1)
    L.forma((rr <= 15) & (np.abs(z) >= 16) & (np.abs(z) < 19), "laton")
    # antebrazo de caldera
    x, y, z = ejes(L, (1, 4, 4))
    rr = np.hypot(y, z)
    L.forma((rr <= 20) & (x > -2) & (x < 36), "bronce")
    for a in (-2, 15, 32):
        L.forma((rr <= 22) & (x > a) & (x < a + 4), "laton", 0.5)
    L.cj(4, 20, -3, 28, 25, 3, "hierro"), L.cj(1, 20, -4, 4, 26, 4, "laton"), L.cj(28, 21, -2, 36, 24, 2, "laton", 1)
    # vástago y collar
    L.cj(36, -8, -8, 50, 8, 8, "hierro", 1)
    L.cj(46, -14, -14, 49, 14, 14, "laton")
    # martillo: piedra entre dos caras de bronce (arriba y abajo)
    M_ = L.cj(51, -22, -22, 76, 24, 22, "piedraGris")
    L.muerde(M_, 4, (3, 5), 3)
    L.cj(48, 24, -25, 79, 35, 25, "bronce"), L.cj(48, -34, -25, 79, -22, 25, "bronce")
    L.cj(52, 35, -21, 75, 36, 21, "piedraGris")
    # ── pintura ──
    piedra(L, 13, (18, 30), mug=0)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        for a in (0, 6, 20, 26):
            pass
        rem(P, 48, 79, 33, 4), rem(P, 48, 79, 26, 4), rem(P, 0, 34, 12, 5), rem(P, 0, 34, -12, 5)
        P.tono(P.rect(2, -1, 32, 1) & P.mats("bronce"), -1.6)
        P.tono(P.rect(-26, -8, -15, 8), -1.2)
    for lado in ("arriba",):
        P = L.piel(lado)
        rem(P, 50, 78, -22, 4), rem(P, 50, 78, 21, 4)
        P.tono(P.rect(52, -21, 75, 21), -0.5)
        signo(L, G, "arriba", 63.5, 0, G23, mat="ambar")
    P = L.piel("frente")
    P.tono(P.rect(54, -14, 73, 14), -1.0)
    P.tono(P.pon(G17, 63.5, 1), -3.0)
    xa, ya = plano(P, 1, (-50, 0))
    ra = np.hypot(xa, ya)
    P.tono((ra > 16) & (ra < 18) & P.mats("bronce"), -2.0)
    P.tono((ra > 19) & (ra < 21) & P.mats("bronce") & (np.floor(np.arctan2(ya, xa) / (np.pi / 8)) % 2 == 0), 2.5)
    viejo(L, 11, 10, 0.5, 0.68, 0.12, de=("bronce", "laton"), hierro=0.3)
    # musgo y hiedra: mucho, lleva siglos al sol y a la lluvia
    for lado in ("arriba",):
        tapete(L.piel(lado), r, 0.3, sobre=GRIS + ("bronce", "cardenillo"), orilla=1.0)
    for lado in ("frente", "atras", "der", "izq"):
        escurre(L.piel(lado), r, (0, 0, 1, 2, 3, 5, 8, 12), 0.9, corte=0.5, sobre=GRIS + ("bronce", "cardenillo"))
    L.mata(-76, 24, -24, -60, 29, -10), L.mata(56, 34, 6, 72, 38, 22), L.mata(-28, 10, 0, -16, 14, 12)
    for a, b, l in ((-70, 22, 30), (-60, 22, 22), (60, 32, 30), (70, 30, 18), (12, 16, 20)):
        liana_p(P, r, a, b, l)
    en, giro = (0, 27, -3), (0, 0, -8)
    partes = [P_(L, en, giro, en), P_(G, en, giro, en)]
    # tierra y pasto que lo abrazan
    T = Lz(150, 10, 80, 103, mx=2, my=4, k=1.5)
    for x0, z0, x1, z1, h in ((-70, -36, -30, -20, 5), (-80, 18, -36, 40, 6), (30, -40, 80, -22, 8), (40, 20, 80, 38, 6), (-20, -30, 30, -14, 4), (-10, 12, 36, 30, 5), (60, -24, 80, 22, 7), (-80, -22, -70, 20, 4)):
        T.cj(x0, 0, z0, x1, h, z1, "tierra")
    for lado in CUATRO:
        escurre(T.piel(lado), T.r, (1, 2, 3, 4), 1.5, corte=0.3, sobre=("tierra",))
    tapete(T.piel("arriba"), T.r, 0.75, sobre=("tierra",), orilla=1.0)
    T.mata(34, 8, -38, 52, 12, -28), T.mata(-60, 6, 22, -44, 10, 36), T.mata(-66, 5, -34, -52, 8, -24)
    partes.append(P_(T.sin_piso()))
    return partes


def elevador():
    """Plataforma de 20 × 20 studs de esquinas cortadas; cara de arriba a 0.6; topes de hierro hasta 2.5."""
    L = Lz(160, 30, 160, 111, mx=1, my=1, k=1.0)
    G = L.gemelo()
    L.cj(-80, 0, -80, 80, 10, 80, "bronce")
    L.cj(-72, 0, -72, 72, 10, 72, "piedraGris")
    for i in range(6):                                              # esquinas cortadas en escalones de 1 stud
        for sx in (-1, 1):
            for sz in (-1, 1):
                x0, x1 = sorted((sx * 80, sx * (80 - 8 * (6 - i))))
                z0, z1 = sorted((sz * (80 - 8 * i), sz * (80 - 8 * (i + 1))))
                L.quita(x0, 0, z0, x1, 31, z1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 44, sx * 56))
            z0, z1 = sorted((sz * 44, sz * 56))
            L.cj(x0, 10, z0, x1, 23, z1, "hierro")
            L.cj(x0 - 1, 10, z0 - 1, x1 + 1, 13, z1 + 1, "bronce")
            L.cj(x0 + 2, 23, z0 + 2, x1 - 2, 25, z1 - 2, "laton", 0.5)
    P = L.piel("arriba", L.b(-80, 0, -80, 80, 10, 80))
    a, b = plano(P)
    d = np.abs(a) + np.abs(b)
    borde = (np.maximum(np.abs(a), np.abs(b)) > 72) | (d > 104)
    P.mat(borde, "bronce", 0)
    P.tono((np.maximum(np.abs(a), np.abs(b)) > 71) & (np.maximum(np.abs(a), np.abs(b)) <= 72), -2.5)
    sillares(P, L.r, 24, (24, 40), GRIS)
    rr = np.hypot(a, b)
    a2, b2 = plano(P, 2)
    r2 = np.hypot(a2, b2)
    ang = np.arctan2(b2, a2)
    dientes = (r2 > 40) & (r2 <= 47) & (((ang / (2 * np.pi / 12)) % 1) < 0.5)
    disco = (r2 <= 41)
    P.mat((disco | dientes), "laton", 0)
    P.tono(dientes, 0.6)
    hueco = (r2 > 17) & (r2 <= 33)
    rayo = np.zeros_like(hueco)
    for k in range(3):
        th = np.pi * k / 3
        rayo |= np.abs(-a2 * np.sin(th) + b2 * np.cos(th)) <= 4
    P.mat(hueco & ~rayo, "piedraGris", -2.5)
    P.mat(r2 <= 12, "bronce", -0.5)
    P.tono((r2 > 33) & (r2 <= 35), 1.5), P.tono((r2 > 39) & (r2 <= 41), -1.5)
    P.luz(G, (r2 > 50) & (r2 <= 54) & (((ang / (2 * np.pi / 8) + 0.06) % 1) > 0.12), "ambar")
    P.luz(G, P.pon(glifo(13, 2, True), 0, 0), "ambar")
    for lado in CUATRO:
        Q = L.piel(lado)
        rem(Q, -78, 79, 7, 5), rem(Q, -78, 79, 2, 5)
    viejo(L, 13, 6, 0.5, 0.68, 0.1, de=("bronce", "laton"), hierro=0.4)
    tapete(L.piel("arriba"), L.r, 0.22, sobre=GRIS + ("bronce",), orilla=1.0)
    return pieza(P_(L.sin_piso(), (0, -5.2, 0)), P_(G, (0, -5.2, 0)))


def jaula():
    """Armazón del elevador, 18 × 22 × 18 studs: abierto por los cuatro lados hasta 14 de alto."""
    L = Lz(72, 88, 72, 121, mx=2, my=2, k=2.0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = sorted((sx * 29, sx * 36))
            z0, z1 = sorted((sz * 29, sz * 36))
            L.cj(x0, 0, z0, x1, 66, z1, "hierro")
            L.cj(x0, 0, z0, x1, 5, z1, "bronce"), L.cj(x0, 24, z0, x1, 28, z1, "bronce"), L.cj(x0, 56, z0, x1, 66, z1, "bronce")
    for s in (-1, 1):
        z0, z1 = sorted((s * 30, s * 35))
        L.cj(-29, 58, z0, 29, 64, z1, "hierro")
        L.cj(z0, 58, -29, z1, 64, 29, "hierro")
    # caballete de arriba con su eje, dos engranes y poleas
    for s in (-1, 1):
        x0, x1 = sorted((s * 26, s * 30))
        L.cj(x0, 64, -4, x1, 82, 4, "hierro")
        L.cj(x0, 64, -29, x1, 68, 29, "hierro", -0.5)
        L.cj(x0, 68, -14, x1, 72, 14, "hierro", -0.5)
    L.cj(-30, 75, -2, 30, 79, 2, "hierro", 1)                       # eje
    rueda(L, (-17, 77, 0), 9, 3, 0, n=8, diente=2, paso=2, mat="laton")
    rueda(L, (19, 77, 0), 6, 3, 0, n=6, diente=2, paso=2, mat="laton")
    L.cj(-6, 72, -5, 6, 82, 5, "bronce")                             # polea
    L.cj(-4, 71, -6, 4, 83, 6, "bronce", -1)
    cadena(L, -5, -7, 56, 77, 2), cadena(L, 5, 7, 56, 77, 2)
    # farol ámbar al frente
    L.cj(-4, 64, -36, 4, 66, -29, "bronce"), L.cj(-3, 66, -35, 3, 73, -30, "ambar"), L.cj(-4, 73, -36, 4, 75, -29, "bronce"), L.cj(-2, 75, -34, 2, 77, -31, "laton")
    L.cj(-1, 67, -36, 1, 72, -29, "ambarClaro")
    for lado in CUATRO:
        P = L.piel(lado)
        rem(P, -28, 29, 62, 4, 2.5), rem(P, -28, 29, 59, 4, 2.5)
        for s in (-1, 1):
            rem_v(P, s * 33 - (1 if s > 0 else 0), 6, 56, 5, 2.5)
            rem(P, min(s * 29, s * 36) + 1, max(s * 29, s * 36), 60, 3)
    manchar(L, "oxido", ("hierro",), 6, 0.72, 2)
    viejo(L, 15, 8, 0.6, 0.66, 0.1, de=("bronce", "laton"))
    return pieza(P_(L.sin_piso()))


TOPES = dict(ParedA=1300, ParedB=1300, EngraneMayor=900, EngraneMedio=450, ColumnaF=1100, ColumnaRota=750, Viga=260, Gancho=320, RejillaF=360, CanalF=160, LosaF=120,
             MontonA=1100, MontonB=650, Crisol=950, Chorro=90, TuboF=320, BrazoCaido=2300, Elevador=700, JaulaF=1000)
MEDIDAS = dict(ParedA=(36, 46, 7), ParedB=(36, 46, 7), EngraneMayor=(26, 26, 3.2), EngraneMedio=(12, 12, 2), ColumnaF=(12, 44, 12), ColumnaRota=(12, 17, 12), Viga=(44, 5, 5), Gancho=(3, 18, 3),
               RejillaF=(14, 0.6, 14), CanalF=(14, 0.6, 5), LosaF=(14, 0.5, 14), MontonA=(18, 9, 13), MontonB=(11, 6, 9), Crisol=(18, 17, 18), Chorro=(3.4, 20, 3.4), TuboF=(4, 26, 4),
               BrazoCaido=(30, 15, 15), Elevador=(20, 1.2, 20), JaulaF=(18, 22, 18))
PIEZAS = {
    "ParedA": lambda: pared("A"), "ParedB": lambda: pared("B"), "EngraneMayor": engrane_mayor, "EngraneMedio": engrane_medio, "ColumnaF": columna, "ColumnaRota": lambda: columna(True),
    "Viga": viga, "Gancho": gancho, "RejillaF": rejilla, "CanalF": canal, "LosaF": losa, "MontonA": lambda: monton("A"), "MontonB": lambda: monton("B"), "Crisol": crisol, "Chorro": chorro,
    "TuboF": tubo_f, "BrazoCaido": brazo_caido, "Elevador": elevador, "JaulaF": jaula,
}


def revisar(ficha):
    t = resumen(ficha, TOPES)
    mal = []
    for n, a in t.items():
        tam = [h - l for l, h in zip(a["lo"], a["hi"])]
        for e, (v, q) in enumerate(zip(tam, MEDIDAS[n])):
            if abs(v - q) > q * 0.06:
                mal.append(f"{n}: {'xyz'[e]} mide {v:.2f}, se pidió {q}")
        if a["tri"] > TOPES[n]:
            mal.append(f"{n}: {a['tri']} triángulos, tope {TOPES[n]}")
    print("\n".join(["REVISAR:"] + mal) if mal else "medidas y triángulos: bien")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:]]
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Fundicion_tmp"
    revisar(hacer("Fundicion", PIEZAS, TOPES, carpeta, solo))
