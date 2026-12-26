"""El Templo hundido del Guardián en pixel art, por dentro (la fachada es de hitos.py). Un modelo: `Templo`.

Uso: templo_guardian.py [carpeta] [Pieza,Pieza…]     (sin argumentos escribe sal/Templo.glb/.json con todo)
Con lista de piezas escribe en sal/Templo_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.

ESCALA: el modelo crece ×2 en el juego; aquí TODO se escribe en studs del juego (lienzos `Zs` de gigantes.py). Frente −Z, y = 0 el suelo.
Con k = 2 cada cuadrito mide medio stud: lo colosal y el piso. Con k = 1, un cuarto: lo que queda cerca del jugador.
Los dibujos son los del cuerpo del jefe: cuadros, espirales cuadradas sueltas, rombos y barritas. Siempre en espejo, nunca girando."""
import functools
import math
import re
import sys
from pathlib import Path

from gigantes import *
import gigantes as GI
from hitos import dilata

AQUI = Path(__file__).resolve().parent
for _n, _m in {
    "lunaP": Material(["#131928", "#1D2636", "#2A3547", "#3A475A", "#4D5B6D", "#637180", "#7C8992", "#98A2A2", "#B5BBB2", "#D1D3C3"], 5, 0, 0.95, 0.6, 0.9),      # la piedra fría del coloso: más oscura y azul que el jefe, para que él se recorte
    "lunaC": Material(["#1D2029", "#2C2F38", "#3F4349", "#56595C", "#6F706E", "#888680", "#A19D92", "#BAB4A4", "#D1CAB5", "#E5DDC7"], 5, 0, 0.95, 0.6, 0.9),      # la misma, donde le pega la luna: nariz, cejas, labios
    "losaP": Material(["#3A2616", "#553A20", "#74522E", "#927040", "#AC8A54", "#C2A067", "#D3B57C", "#E3CB96", "#F1E0B4"], 4, 0, 0.95, 0.55, 0.0),                  # losas doradas del patio
    "losaQ": Material(["#33261C", "#4C3A2A", "#685238", "#83694A", "#9C8160", "#B29876", "#C6AE8C", "#D8C4A4", "#E8D9BE"], 4, 0, 0.95, 0.55, 0.0),                  # las mismas, más gastadas
    "marcoP": Material(["#1C1A22", "#2A2830", "#3B3840", "#4E4A50", "#645E60", "#7C7572", "#968D86", "#B0A69A"], 3, 0, 0.95, 0.55, 0.0),                             # la piedra oscura que enmarca el sello
    "musgoP": Material(["#12240F", "#1C3714", "#2C4E1A", "#406723", "#58822E", "#749C3C", "#93B550", "#B4CC70"], 3, 0, 1.0, 0.5, 0.0),
    "juntaP": Material(["#17120F", "#241C16", "#33281E", "#443628"], 2, 0, 1.0, 0.5, 0.0),
    "turqP": Material(["#0B2C33", "#0F434A", "#165F62", "#1F7F7C", "#33A296", "#5CC4B2"], 3, 0, 0.9, 0.35, 0.3),                                                      # raya turquesa apagada
    "oroP": Material(["#4A2405", "#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C", "#FFF6C2"], 4, 0.22, 0.45, 0.5, 1.1),
    "turqL": Material(luz="#22E6D2", derrame=2, fuerza=0.42),
    "oroL": Material(luz="#FFC64A", derrame=2, fuerza=0.4),
    "oroLC": Material(luz="#FFF0B4", derrame=1, fuerza=0.3),
    "azulL": Material(luz="#2E7CFF", derrame=2, fuerza=0.4),
    "azulLC": Material(luz="#9ADFFF", derrame=2, fuerza=0.4),
}.items():
    material(_n, _m)

FRIA, LOSA = ("lunaP", "lunaC"), ("losaP", "losaQ")
PISO = LOSA + ("marcoP", "juntaP")
_cubre_g = GI.cubrir


def _cubre_sin_encimar(R, O):
    """El de gigantes.py deja que los rectángulos se encimen; en lo irregular eso repite el dibujo muchas veces y llena la textura."""
    e = _cubre_g(R, O)
    if sum(h * w for _, _, h, w in e) > 1.3 * R.sum() + 48:
        return partir_min(R)
    return e


GI.cubrir = _cubre_sin_encimar


# ───────────── ayudas ─────────────
def gorda(D, k):
    return np.kron(np.asarray(D, bool), np.ones((k, k), int)).astype(bool)


def esp(n, g, voltea=False, cabeza=False):
    """Espiral cuadrada suelta; `voltea` la refleja a lo ancho y `cabeza` a lo alto (así las cuatro del sello quedan en espejo)."""
    D = np.asarray(s_espiral(n, g), bool)
    D = D[:, ::-1] if voltea else D
    return D[::-1] if cabeza else D


def cuadro(P, x, z, a, g, b=None):
    """Marco cuadrado: medio ancho `a` (y `b` de fondo) y grueso `g`, en cuadritos."""
    b = a if b is None else b
    return P.rect(x - a, z - b, x + a, z + b) & ~P.rect(x - a + g, z - b + g, x + a - g, z + b - g)


def rombo_p(P, x, z, r_, dentro=None):
    """Rombo escalonado lleno de radio `r_`; con `dentro`, hueco (radio de adentro)."""
    a, b = plano(P, 1)
    d = np.abs(a - x) + np.abs(b - z)
    return (d <= r_) & ((d > dentro) if dentro is not None else True)


def ruidoso(n, celda, sem, paso=2):
    a = ruido3((*n, 1), celda, sem)[..., 0]
    return np.repeat(np.repeat(a[::paso, ::paso], paso, 0), paso, 1)[:n[0], :n[1]]


def limpia(M, n=5):
    q = M.astype(int)
    return M & (sum(np.roll(np.roll(q, x, 0), y, 1) for x in (-1, 0, 1) for y in (-1, 0, 1)) >= n)


# ═════════════ EL PISO ═════════════
# Los rectángulos del patio (x0, x1, z0, z1) son los mismos de la tabla LOSAS de EscenarioTemplo.luau: ahí chocan, aquí se ven.
LADO = ((11, 28, -56, -32), (11, 28, 32, 80), (33, 80, -56, 46), (33, 56, 46, 80), (26, 33, -7, 7))
REGIONES = [(-11, 11, 26, 92), (-11, 11, -78, -26)] + [(min(a * s, b * s), max(a * s, b * s), c, d) for s in (-1, 1) for a, b, c, d in LADO]
PLAT = 26.5


def hiladas(r, x0, x1, z0, z1, altos, anchos, traba=True):
    """Baldosas en hiladas (en cuadritos): regresa rectángulos (x0, z0, x1, z1)."""
    sale, z = [], z0
    while z < z1:
        h = int(r.choice(altos))
        if z1 - (z + h) < min(altos):
            h = z1 - z
        x = x0
        primero = True
        while x < x1:
            w = int(r.choice(anchos))
            if primero and traba:
                w = max(4, w - int(r.integers(0, w // 2 + 1)))
                primero = False
            if x1 - (x + w) < min(anchos) * 0.6:
                w = x1 - x
            sale.append((x, z, x + w, z + h))
            x += w
        z += h
    return sale


def suelo():
    """El patio entero: losas doradas partidas con el agua asomándose, la avenida y, en medio, la cara del Guardián como sello. Cuadritos de 1/4 de stud;
    lo recortado va en pasos de un stud."""
    ZC, f = 7, 4                                                            # el patio va de z = −78 a 92
    L = Zs(164, 0.25, 174, 701, k=1, m=0)
    r = L.r
    ox, oz = L.cx, L.cz - ZC * f                                            # rejilla = studs · 4 + (ox, oz)
    n = (L.m.shape[0], L.m.shape[2])
    ux, uz = np.arange(n[0]) - ox + 0.5, np.arange(n[1]) - oz + 0.5
    X, Z = ux[:, None] / f * np.ones(n), uz[None, :] / f * np.ones(n)
    ax, az = np.abs(ux)[:, None] * np.ones(n), np.abs(uz)[None, :] * np.ones(n)         # distancia al centro, en cuadritos
    hondo = np.maximum(ax, az)
    g1, g2, g3, g4 = ruidoso(n, 18, 31, 4), ruidoso(n, 9, 32, 4), ruidoso(n, 28, 33, 4), ruidoso(n, 7, 34, 2)
    R = np.zeros(n, bool)                                                   # donde hay losa
    quien, tono = np.zeros(n, int), np.zeros(n, np.float32)
    N, fosas = 0, []
    for x0, x1, z0, z1 in REGIONES:
        a0, a1, b0, b1 = [int(round(v * f)) for v in (x0, x1, z0, z1)]
        avenida = x0 == -11
        for u0, v0, u1, v1 in hiladas(r, a0, a1, b0, b1, (16, 16, 20), (16, 20, 24) if not avenida else (20, 24, 28)):
            N += 1
            z = np.s_[u0 + ox:u1 + ox, v0 + oz:v1 + oz]
            R[z], quien[z] = True, N
            tono[z] = float(r.choice((-1.2, -0.7, -0.3, 0, 0, 0.3, 0.6, 0.9)))
            orilla = (u0 == a0) + (u1 == a1) + (v0 == b0) + (v1 == b1)
            if (orilla and r.random() < (0.03 if avenida else 0.13)) or (not orilla and not avenida and r.random() < 0.03):
                fosas.append((u0, v0, u1, v1))
    for u0, v0, u1, v1 in fosas:                                            # baldosas que se cayeron: asoma el agua
        R[u0 + ox:u1 + ox, v0 + oz:v1 + oz] = False
    p = int(PLAT * f)
    plat = hondo < p                                                        # la plataforma del sello, encima de todo lo demás
    R |= plat
    quien[plat] = 100000
    # orillas mordidas: el agua se comió las losas
    fuera = ~R
    muerde = (dilata(fuera, 4) & (g2 > 0.5)) | (dilata(fuera, 8) & (g1 > 0.62))
    muerde = np.repeat(np.repeat(muerde[1::4, 1::4], 4, 0), 4, 1)[:n[0], :n[1]]
    R &= ~(muerde & ~plat)
    R &= ~(plat & (hondo >= p - 2) & (g2 > 0.66))
    q = R[1::4, 1::4].astype(int)                                           # sin motitas sueltas
    v = sum(np.roll(np.roll(q, i, 0), j, 1) for i in (-1, 0, 1) for j in (-1, 0, 1))
    R &= np.repeat(np.repeat(v >= 4, 4, 0), 4, 1)[:n[0], :n[1]] | plat
    L.m[:] = 0
    L.forma(np.broadcast_to(R[:, None, :], L.m.shape), "losaP", 0.0)
    P = L.piel("arriba")
    P.c0 = (ox, oz)                                                         # los dibujos se piden en cuadritos desde el centro de la plataforma
    G = L.gemelo(0.16)                                                      # la luz va 0.04 studs encima: los avisos de ataque pasan más arriba
    patio = R & ~plat
    # ── baldosas
    P.tono(P.ok, tono)
    P.mat(np.isin(quien, [i for i in range(1, N + 1) if r.random() < 0.34]), "losaQ")
    A, B = np.zeros(n, bool), np.zeros(n, bool)
    for e in (0, 1):
        q = np.moveaxis(quien, e, 0)
        d = q[1:] != q[:-1]
        np.moveaxis(A, e, 0)[1:] |= d
        np.moveaxis(B, e, 0)[:-1] |= d
    junta = B & patio
    A2 = np.zeros(n, bool)
    A2[1:, 1:] = A[:-1, :-1]
    P.tono(patio & A & ~junta, 1.1), P.tono(patio & A2 & ~A & ~junta & (g4 > 0.45), 0.5)
    B2 = np.zeros(n, bool)
    B2[:-1, :-1] = B[1:, 1:]
    P.tono(patio & B2 & ~junta, -0.9)
    P.mat(junta, "juntaP", np.where(g4 > 0.5, 0.9, 0.0).astype(np.float32))
    pica = dilata(A & B, 2) & (g4 > 0.55) & patio                            # esquinas despostilladas
    P.tono(pica & ~junta, -1.6)
    for _ in range(90):                                                     # cuarteaduras
        grieta(P, r, int(r.integers(-300, 300)), int(r.integers(-300, 350)), int(r.integers(12, 34)), r.uniform(-0.9, 0.9), r.uniform(-0.9, 0.9), hondo=-2.2, ramas=1)
    P.tono((g3 > 0.64) & patio, 0.5), P.tono((g3 < 0.32) & patio, -0.5)
    fuera = ~R
    P.tono(dilata(fuera, 5) & patio, -0.6), P.tono(dilata(fuera, 2) & patio & (g4 > 0.4), -0.8)        # mojado junto al agua
    # ── musgo: en las orillas y en algunas juntas, nunca encima del sello
    va = (dilata(fuera, 8) & (g1 > 0.66)) | (dilata(fuera, 3) & (g2 > 0.6)) | (dilata(junta, 2) & (g1 > 0.76) & (g4 > 0.4))
    va = limpia(va & patio & ~dilata(plat, 2), 4) | (junta & (g3 > 0.66))
    P.mat(va, "musgoP", tonos_hoja(r, P.n) * 0.8 - 0.3, sobre=PISO)
    S = np.zeros_like(va)
    S[:, 1:] = va[:, :-1]
    P.tono(S & ~va & patio, -1.0)
    # ── la avenida: una raya turquesa a cada lado, a ratos viva, y losas con rombo de luz que llevan hacia el rostro
    for s in (-1, 1):
        for z0, z1 in ((29, 90), (-76, -29)):
            M = P.rect(s * 36 - 1, z0 * f, s * 36 + 1, z1 * f) & R
            viva = (np.floor(Z / 5.5) % 4 == (1 if s > 0 else 3)) & M
            P.tono((dilata(M) & ~M) & R, -1.2)
            P.mat(M, "turqP", np.where(g2 > 0.45, 0.4, -0.8).astype(np.float32), sobre=PISO)
            P.luz(G, viva, "turqL", surco=0)
    for zc in (36, 52, 68, 84, -36, -52, -68):
        c = zc * f
        P.mat(P.rect(-14, c - 14, 14, c + 14) & R, "marcoP", 0.3)
        P.tono(cuadro(P, 0, c, 14, 1), -1.8), P.tono(cuadro(P, 0, c, 13, 1), 0.9)
        P.mat(cuadro(P, 0, c, 11, 2) & R, "oroP", 0.0)
        P.tono(cuadro(P, 0, c, 11, 1) & R, 0.9), P.tono(cuadro(P, 0, c, 9, 1) & R, -1.6)
        P.luz(G, rombo_p(P, 0, c, 7, 4) & R, "turqL", surco=-1.8)
        P.luz(G, rombo_p(P, 0, c, 2) & R, "turqL", surco=0)
    # signos sueltos en algunas baldosas del patio, apagados
    for u, w, t in ((44, 20, 0), (62, -8, 2), (48, -40, 3), (70, 32, 4), (41, 62, 2), (20, 44, 0), (20, -44, 4), (64, -30, 0)):
        for s in (-1, 1):
            D = gorda(SIGNOS[t], 2)
            M = P.pon(D[:, ::-1] if s < 0 else D, (u * s) * f, w * f) & patio & P.mats(*LOSA)
            P.mat(M, "turqP", np.where(g4 > 0.5, 0.2, -0.8).astype(np.float32))
            P.tono(np.roll(M, 1, 1) & ~M & patio, -1.2), P.tono(np.roll(M, -1, 1) & ~M & patio, 0.8)
    # ═══ EL SELLO: la cara del Guardián, tendida en el piso
    q = plat & R
    P.mat(q, "losaP")
    L.t[P.idx(q)] = 0.2
    # placas de piedra (en espejo): cada una de su tono
    pl = np.zeros(n, int)
    for k, (a0, b0, a1, b1) in enumerate(((0, 0, 42, 42), (0, 42, 24, 90), (24, 42, 90, 90), (42, 0, 90, 42))):
        pl[(ax >= a0) & (ax < a1) & (az >= b0) & (az < b1)] = k + 1
    pid = pl * 4 + (X > 0) * 2 * (pl > 2) + (Z > 0) * (pl != 4) + (pl == 4) * (X > 0) * 1
    for v in np.unique(pid[q]):
        P.tono(q & (pid == v), float(r.choice((-0.5, -0.2, 0.1, 0.4))))
    lin = np.zeros(n, bool)
    lin[1:] |= pid[1:] != pid[:-1]
    lin[:, 1:] |= pid[:, 1:] != pid[:, :-1]
    lin &= q & (hondo > 42) & (hondo < 90)
    P.tono(lin, -2.6), P.tono(np.roll(np.roll(lin, 1, 0), 1, 1) & q & ~lin, 0.9)
    marco = q & (hondo >= 90)
    P.mat(marco, "marcoP", 0.2)
    P.tono(marco & (hondo >= p - 1), 1.0), P.tono(marco & (hondo >= 90) & (hondo < 92), -1.7), P.tono(marco & (hondo >= 92) & (hondo < 93), 0.8)
    corre_ = np.where(ax > az, uz[None, :] * np.ones(n), ux[:, None] * np.ones(n))
    j = marco & (hondo >= 93) & (np.floor(corre_) % 26 == 0)
    P.tono(j, -2.2), P.tono(marco & (np.floor(corre_ / 26) % 2 == 0), 0.35)
    for _ in range(12):
        grieta(P, r, int(r.integers(-88, 88)), int(r.integers(-88, 88)), int(r.integers(14, 34)), r.uniform(-0.9, 0.9), r.uniform(-0.9, 0.9), hondo=-2.0, ramas=1)
    # esquinas de oro escalonadas, como las del cuerpo del jefe
    d = np.floor((p - ax) / 6) + np.floor((p - az) / 6)
    oro = q & (d < 6)
    P.tono(dilata(oro, 2) & q & ~oro, -1.8)
    P.mat(oro, "oroP", 0.0)
    P.tono(oro & dilata(q & ~oro, 1), -1.8), P.tono(oro & dilata(q & ~oro, 3) & ~dilata(q & ~oro, 1), 0.8)
    P.tono(oro & (hondo >= p - 2), 1.2), P.tono(oro & (np.abs(ax - az) < 1), -2.2)
    P.tono(oro & (g4 > 0.7), -0.8)
    # raya de luz alrededor, cortada a media cara
    aro = (hondo >= 82) & (hondo < 85) & (d >= 9) & (ax >= 22) & (az >= 22)
    P.luz(G, aro & q, "turqL", surco=-2.6)
    # cuatro espirales en espejo, rombos arriba y abajo, columnas de cuadros a los lados
    for s in (-1, 1):
        for t in (-1, 1):
            P.luz(G, P.pon(esp(29, 3, voltea=s < 0, cabeza=t > 0), s * 58 + 0.5, t * 58 + 0.5) & q, "turqL", surco=-2.6)
            P.mat(rombo_p(P, s * 36, t * 58, 4) & q, "turqP", 0.6)
            P.mat(rombo_p(P, s * 58, t * 34, 4) & q, "turqP", 0.6)
    for t in (-1, 1):
        P.luz(G, rombo_p(P, 0, t * 66, 14, 9) & q, "turqL", surco=-2.6), P.luz(G, rombo_p(P, 0, t * 66, 4) & q, "turqL", surco=-1.6)
        P.luz(G, cuadro(P, 0, t * 48, 3, 6) & q, "turqL", surco=-2.0)
        for e in (-1, 0, 1):
            P.luz(G, cuadro(P, t * 68, e * 17, 7, 3) & q, "turqL", surco=-2.6)
            P.mat(P.rect(t * 68 - 1, e * 17 - 1, t * 68 + 1, e * 17 + 1) & q, "turqP", 1.0)
        P.luz(G, cuadro(P, t * 50, 0, 3, 6) & q, "turqL", surco=-2.0)
    # el núcleo: marco de oro, foso oscuro y la luz de adentro
    P.mat(q & (hondo < 38), "marcoP", 0.8)
    P.tono(q & (hondo >= 37) & (hondo < 38), -2.0), P.tono(q & (hondo >= 35) & (hondo < 36), 0.8)
    P.mat(q & (hondo >= 23) & (hondo < 34), "oroP", 0.3)
    P.tono(q & (hondo >= 32) & (hondo < 34), 1.1), P.tono(q & (hondo >= 23) & (hondo < 25), -1.8), P.tono(q & (hondo >= 28) & (hondo < 29), -1.6)
    P.tono(q & (hondo >= 23) & (hondo < 34) & (np.abs(ax - az) < 1), -2.0)
    P.mat(q & (hondo < 23), "juntaP", 0.4)
    P.luz(G, q & (hondo >= 14) & (hondo < 19), "oroL", surco=0)
    P.luz(G, q & (hondo < 8), "oroLC", surco=0)
    musgo_ = limpia(q & (hondo > 94) & (g1 > 0.68) & ~oro, 5)
    P.mat(musgo_, "musgoP", tonos_hoja(r, P.n) * 0.8 - 0.3)
    L.sin_piso()
    return [P4(L, (0, -0.03, ZC)), P4(G, (0, -0.03, ZC))]


# ═════════════ EL ROSTRO ═════════════
def sillar_f(L, alto=(7, 9), ancho=(12, 22), lados=CUATRO, grietas=3, mug=10, mats=FRIA, tapa=True):
    """Sillares de piedra fría: cada uno de su tono, con mugre al pie y cuarteaduras."""
    r = L.r
    for lado in lados:
        P = L.piel(lado)
        sillares(P, r, alto, ancho, mats, var=(-1.2, -0.7, -0.3, 0, 0.3, 0.7, 1.0))
        T = np.zeros(P.n, np.float32)
        for k in range(mug):
            T[:, min(P.n[1] - 1, P.c0[1] + k)] = -1.6 * (1 - k / mug)
        P.tono(P.mats(*mats), T)
        for _ in range(grietas):
            grieta(P, r, int(r.integers(-P.c0[0] + 4, P.n[0] - P.c0[0] - 4)), int(r.integers(P.n[1] // 4, P.n[1] - P.c0[1] - 2)), int(r.integers(14, 34)), r.uniform(-0.6, 0.6), hondo=-2.6)
    if tapa:
        sillares(L.piel("arriba"), r, 14, (12, 24), mats, fuerza=0.8)


def esquina_oro(P, a, b, sa, sb, n=6, paso=2, mat="oroP", zona=None, sobre=None):
    """Placa de oro escalonada pintada en una esquina: (a, b) = la esquina en cuadritos; crece hacia (sa, sb)."""
    x, y = plano(P, 1)
    u, v = (x - a) * sa, (y - b) * sb
    d = np.floor(u / paso) + np.floor(v / paso)
    M = (u >= 0) & (v >= 0) & (d < n) & P.ok
    if zona is not None:
        M &= zona
    if sobre:
        M &= P.mats(*sobre)
    P.tono((u >= 0) & (v >= 0) & (d == n) & P.ok, -1.8)
    P.mat(M, mat, 0.0)
    P.tono(M & (d == n - 1), -1.2)
    P.tono(M & ((u < 1) | (v < 1)), 1.0)
    P.tono(M & (np.abs(u - v) < 1) & (u > 2), -2.0)
    return M


def rostro():
    """La cabeza colosal de un guardián más viejo que el templo: la boca es la puerta. El frente (−Z) mira al patio."""
    L = Zs(82, 100, 46, 702, k=2)
    r = L.r
    G = L.gemelo(0.2)
    F, K = "lunaP", "lunaC"                                                 # la de facciones va más clara y tibia: así se lee la cara de lejos
    # ── cráneo, quijadas y mejillas
    L.B(-31, 20, 6, 31, 66, 22, F)
    for s in (-1, 1):
        L.B(s * 12, 0, 3.5, s * 34, 28, 21, F)                              # quijada que hace de jamba
        L.B(s * 12, 0, 1.5, s * 36, 5, 21, F, -0.4)                         # zócalo
        L.B(s * 15, 7, 2.5, s * 32, 25, 3.5, K, -0.3)                        # tablero de la espiral
        L.B(s * 15, 28, 2, s * 31, 39.5, 6, K, 0.2)                         # pómulo
        L.B(s * 13, 30, 3, s * 32.5, 36, 6, F, 0.2)
        L.B(s * 31, 26, 7, s * 34, 62, 20, F, -0.2)                         # sien
        # orejera: marco de oro que cuelga
        L.B(s * 33, 27, 4, s * 40, 41, 11, F, 0.2)
        L.B(s * 32.5, 41, 5, s * 38, 50, 12, F, -0.2)
        L.B(s * 34.5, 21, 5, s * 38.5, 27, 9, F, 0.0)
    # ── boca: labio, comisuras y dientes
    L.B(-15.5, 21, 0, 15.5, 27, 8, K, 0.4)
    for s in (-1, 1):
        L.B(s * 11.5, 4, 0.5, s * 15.5, 24, 8, F, 0.4)
        L.B(s * 9.5, 18, 1, s * 12, 21, 8, F, 0.3)
        L.B(s * 0.6, 16, 0.5, s * 4.6, 21, 3, "hueso", 0.0)                 # dientes de arriba
        L.B(s * 5.6, 14.5, 0.5, s * 9.6, 21, 3, "hueso", -0.3)
        L.B(s * 8, 4.4, 2, s * 11.5, 9, 5, "hueso", -0.5)                   # colmillos de abajo
    L.Q(-1, 14, 0, 1.0, 17.5, 3)
    # ── nariz
    L.B(-7.5, 27, -3, 7.5, 34, 6, K, 0.7)
    L.B(-5.5, 34, -2, 5.5, 41, 6, K, 0.7)
    L.B(-4, 41, -0.5, 4, 52, 6, K, 0.5)
    for s in (-1, 1):
        L.Q(s * 2.5, 27, -3, s * 5.5, 29.5, -1.5)                           # fosas
    # ── ojos: cuencas hondas bajo la ceja en «V»
    for s in (-1, 1):
        L.Q(s * 7, 41, 5, s * 28, 52, 8.5)
        L.B(s * 8, 41, 4, s * 27, 42.5, 8, K, 0.2)                          # párpado de abajo
        for k, (a, b, y) in enumerate(((2, 9, 50), (9, 15, 51), (15, 21, 52.5), (21, 28, 54), (28, 35, 55))):
            L.B(s * a, y, -2.5 + (k == 4) * 1.5, s * b, y + 7, 8, K, 0.3)
            L.B(s * a, y, -3.5 + (k == 4) * 1.5, s * b, y + 2, 8, K, 0.7)
    # ── diadema con cubos de oro en las esquinas y corona escalonada
    L.B(-34, 60, 0, 34, 72, 21, F, 0.1)
    L.B(-35, 70, -1, 35, 73, 21, K, 0.4)
    L.B(-35, 60, -1, 35, 62, 21, K, 0.3)
    for s in (-1, 1):
        L.B(s * 27.5, 59, -2.5, s * 37, 74, 8, "oroP", 0.0)
    L.B(-7, 59, -3, 7, 74, 6, "oroP", 0.2)                                  # el marco del núcleo
    L.Q(-5, 61, -3, 5, 72, -2)
    L.B(-8, 73, 2, 8, 97, 16, F, 0.3)
    L.B(-6.5, 75, 1, 6.5, 94, 2, K, 0.2)
    L.B(8, 73, 4, 18, 88, 17, F, 0.0), L.B(-18, 73, 4, -8, 84, 17, F, 0.0)
    L.B(18, 73, 5, 27, 81, 18, F, -0.2), L.B(-25, 73, 6, -18, 77, 17, F, -0.3)
    for a, b, y in ((9.5, 12, 88), (14, 16.5, 88), (19.5, 22, 81), (24, 26.5, 81)):
        L.B(a, y, 5, b, y + 2.5, 15, F, 0.3)
    # lo quebrado (de ese lado salió el árbol)
    for c in ((-20, 81, 3, -7.5, 90, 9), (-8.5, 90, 1, -4, 98, 17), (-6, 94, 0, -1, 98, 8), (-13, 82, 9, -7.9, 86, 18), (24, 79, 4, 28, 84, 12), (5, 95, 0, 9, 98, 7),
              (-31, 66, -1.5, -27.5, 74.5, 1), (-38, 55, -3, -31, 60, 0), (30, 36, 1, 33, 40, 4), (-36.5, 0, 1, -33.5, 3, 5)):
        L.Q(*c)
    # ── escalones de la boca y basas de los braseros
    for i in range(4):
        L.B(-12, 0, -4 + i * 3.2, 12, 1.1 + i * 1.1, 21, F, 0.7)
    for s in (-1, 1):
        L.B(s * 14.8, 0, -6.3, s * 22.2, 5.5, 2, F, 0.4)
        L.B(s * 14, 5.5, -7, s * 23, 7, 2, F, 0.7)
        L.B(s * 14, 0, -7, s * 23, 1.2, 2, F, 0.1)
    L.B(-14, 0, 18, 14, 27, 21, F, -1.6)                                    # el fondo de la garganta
    # ═══ pintura
    sillar_f(L, grietas=5)
    P = L.piel("frente")
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=FRIA + ("hueso", "oroP"))
    a, b = plano(P, 1)
    # garganta oscura y la puerta de luz, en tres escalones
    boca = (np.abs(a) < 24) & (b < 42) & (P.d >= L.cz + 6)
    P.tono(boca & P.mats(*FRIA), -2.6)
    puerta = P.hoja()
    for w, y0, y1 in ((13, 9, 27), (10, 27, 31), (6, 31, 34)):
        puerta |= P.rect(-w, y0, w, y1)
    P.luz(G, puerta & boca, "azulL", surco=-2.0)
    den = P.hoja()
    for w, y0, y1 in ((8, 9, 24), (5, 24, 27)):
        den |= P.rect(-w, y0, w, y1)
    dentro = P.idx(den & boca)
    G.m[dentro] = NUM["azulLC"]
    # ojos
    for s in (-1, 1):
        M = P.hoja()
        for k, (x0, x1, y1) in enumerate(((19, 25, 96), (25, 31, 98), (31, 37, 100), (37, 43, 101), (43, 49, 101))):
            M |= P.rect(min(s * x0, s * x1), 88, max(s * x0, s * x1), y1)
        cu = P.rect(min(s * 14, s * 56), 84, max(s * 14, s * 56), 104) & (P.d >= L.cz + 14)
        P.tono(cu & P.mats(*FRIA), -3.4)
        P.luz(G, M & cu, "oroL", surco=0)
        G.m[P.idx(P.rect(min(s * 28, s * 40), 91, max(s * 28, s * 40), 95) & cu)] = NUM["oroLC"]
    P.tono(P.rect(-11, 54, 11, 59) & (P.d >= L.cz - 4) & P.mats(*FRIA), -3.0)
    # espirales de las quijadas y cuadros de los pómulos (los del cuerpo del jefe)
    for s in (-1, 1):
        marco_p(P, min(s * 30, s * 64), 14, max(s * 30, s * 64), 50, 2, -2.0)
        P.luz(G, P.pon(esp(17, 2, voltea=s < 0), s * 47, 32), "turqL", surco=-2.6)
        P.mat(P.pon(gorda(SIGNOS[4], 1), s * 35, 32) | P.pon(gorda(SIGNOS[4], 1), s * 59, 32), "turqP", 0.0)
        P.luz(G, cuadro(P, s * 46, 67, 6, 2) | P.rect(s * 46 - 1, 66, s * 46 + 1, 68), "turqL", surco=-2.6)
        # orejeras
        P.mat(cuadro(P, s * 73, 68, 7, 3, 13) & P.mats(*FRIA), "oroP", 0.3)
        P.luz(G, P.rect(s * 73 - 2, 60, s * 73 + 2, 76), "turqL", surco=-2.2)
    # diadema: signos entre dos filetes de oro
    for y in (124, 140):
        M = P.rect(-54, y, 54, y + 2) & P.mats(*FRIA)
        P.mat(M, "oroP", 0.2)
        P.tono(M & ((np.floor(a / 2) % 5) == 0), -1.4)
    for i, x in enumerate((21, 32, 43)):
        for s in (-1, 1):
            D = gorda(SIGNOS[(0, 2, 4)[i]], 1)
            M = P.pon(D, s * x, 133)
            if i == 0:
                P.luz(G, M, "turqL", surco=-2.2)
            else:
                P.mat(M & P.mats(*FRIA), "turqP", 0.6)
                P.tono(np.roll(M, -1, 1) & ~M & P.mats(*FRIA), -1.6)
    # núcleo de la frente
    nu = P.rect(-10, 122, 10, 144)
    P.mat(nu & P.mats("oroP") & (P.d > L.cz - 6), "juntaP", 0.0)
    P.luz(G, cuadro(P, 0, 133, 7, 3), "oroL", surco=0), P.luz(G, P.rect(-2, 131, 2, 135), "oroLC", surco=0)
    # cubos de oro: marco hundido y punto
    for s in (-1, 1):
        x = s * 64.5
        P.tono(cuadro(P, x, 133, 7, 1, 11) & P.mats("oroP"), -2.4), P.tono(cuadro(P, x, 133, 3, 1, 4) & P.mats("oroP"), -2.4)
        P.tono(cuadro(P, x, 133, 6, 1, 10) & P.mats("oroP"), 0.9)
        grieta(P, r, int(x), 142, 14, 0.4, -1, -3.0)
    # corona: barras de luz en la torre de en medio y signos apagados a los lados
    for y0, y1 in ((153, 160), (163, 176), (179, 184)):
        P.luz(G, P.rect(-2, y0, 2, y1) & P.mats(*FRIA), "turqL", surco=-2.4)
    for s in (-1, 1):
        P.mat(P.rect(s * 9 - 1, 152, s * 9 + 1, 184) & P.mats(*FRIA), "oroP", -0.2)
        M = P.pon(gorda(SIGNOS[0], 1), s * 26, 158)
        P.mat(M & P.mats(*FRIA), "turqP", 0.4)
    # la mejilla cuarteada por donde se le sale la luz
    M = grieta(P, r, -38, 84, 30, 0.35, -1.0, -3.4, ramas=2)
    P.luz(G, M & P.mats(*FRIA) & (b > 52), "oroL", surco=-1.4)
    # basas de los braseros: placa con signo
    for s in (-1, 1):
        P.mat(P.pon(gorda(SIGNOS[0], 1), s * 37, 6.5) & P.mats(*FRIA), "oroP", 0.4)
    # ── la selva se lo está tragando
    verde(L, r, 1.25, 0.6, CUATRO, (0, 1, 2, 3, 5, 8, 12, 18), 0.42)
    lianas(L, "frente", ((-52, 118, 34), (50, 118, 26), (-28, 140, 14), (60, 78, 24), (-62, 78, 30), (12, 192, 40), (30, 168, 22), (-66, 142, 30)))
    for x, z, y, l in ((-57, -4, 119, 30), (-30, -6, 101, 13), (41, -6, 107, 22), (58, -4, 117, 38), (22, 1, 146, 16), (-70, 6, 118, 26), (72, 8, 82, 34), (-74, 8, 82, 22)):
        tira_h(L, r, x, z, y, l, g=(2, 4))
    L.mata(-54, 146, 6, -36, 150, 30), L.mata(16, 176, 10, 36, 179, 30), L.mata(36, 162, 12, 54, 165, 32), L.mata(-62, 78, 4, -44, 81, 12), L.mata(40, 122, -6, 56, 124, 4)
    sin_caras(L, "atras", "abajo")
    return [P4(L), P4(G)]


# ═════════════ LAS MANOS ═════════════
def carbones_p(L, x0, z0, x1, z1, y, sem=5):
    """Carbones a ras de un cuenco: pintados, con unos cuantos encendidos."""
    L.B(x0, y - 0.5, z0, x1, y, z1, "carbonG", 0.0)
    P = L.piel("arriba")
    g = ruidoso(P.n, 3, sem, 1)
    M = RR(P, x0, z0, x1, z1) & P.mats("carbonG")
    P.tono(M, np.where(g > 0.6, 3.4, np.where(g > 0.42, 1.2, -0.8)).astype(np.float32))


def mano():
    """La mano derecha del coloso (la izquierda es su espejo): sale del estanque y ofrece un cuenco de fuego. El pulgar queda del lado −x."""
    L = Zs(30, 32, 22, 721, k=2)
    r, G = L.r, L.gemelo(0.2)
    F, K = "lunaP", "lunaC"
    L.B(-7, -0.5, -5.5, 7.5, 2, 6.5, F, -0.6), L.B(-9.5, -0.5, -3, -6, 1, 3, F, -0.8), L.B(6, -0.5, -6.5, 10, 1.5, -2, F, -0.7)      # escombro al pie
    L.B(-5, 0, -4, 5, 12, 4.5, F)                                           # antebrazo
    L.B(-6, 6.5, -5, 6, 11, 5.5, "oroP")                                    # pulsera
    L.B(-6.5, 7.5, -5.5, 6.5, 10, 6, "oroP", 0.4)
    L.B(-6.5, 11, -5, 6.5, 13, 5.5, K, -0.2)                                # palma, en dos escalones
    L.B(-8, 12.5, -7, 8, 15.5, 6.5, K, 0.2)
    for i, largo in enumerate((6.4, 8, 8.4, 7)):                            # dedos: suben por atrás y se doblan sobre el fuego
        x = (i - 1.5) * 4
        L.B(x - 1.8, 13, 3.5, x + 1.8, 14 + largo, 7.5, K, (0.1, -0.2, 0.2, 0)[i])
        L.B(x - 1.7, 13 + largo, 2, x + 1.7, 17 + largo, 6, F, 0.4)
        L.B(x - 1.6, 16 + largo, -0.5, x + 1.6, 19 + largo, 4, K, 0.3)
        L.B(x - 1.5, 15 + largo, -2.5, x + 1.5, 18 + largo, 1, F, 0.5)
    for c, m, t in (((-11, 13, -3.5, -7, 17.5, 2), K, 0), ((-12.5, 16, -4.5, -9, 21, 1), F, 0.2), ((-12, 20, -6.5, -8.5, 24, -2.5), K, 0.3)):      # pulgar
        L.B(*c, m, t)
    # cuenco de oro
    L.B(-4.5, 15, -6, 4.5, 16, 3, "marcoP", 0.6)
    L.B(-5.5, 16, -7, 5.5, 18, 4, "oroP")
    for a in (-1, 1):
        L.Q(a * 4.5, 16, -7.5, a * 6, 18, -6), L.Q(a * 4.5, 16, 3, a * 6, 18, 4.5)
    L.Q(-4.5, 17, -6, 4.5, 18.5, 3)
    carbones_p(L, -4.5, -6, 4.5, 3, 17.5)
    sillar_f(L, (6, 8), (7, 12), grietas=2, mug=6, mats=FRIA)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=FRIA + ("oroP",))
    P = L.piel("frente")
    P.luz(G, rombo_p(P, 0, 17, 4, 2) & P.mats("oroP"), "turqL", surco=-2.4), P.luz(G, rombo_p(P, 0, 17, 0.6) & P.mats("oroP"), "turqL", surco=0)
    for s in (-1, 1):
        P.tono(cuadro(P, s * 8, 17, 2, 1) & P.mats("oroP"), -2.6)
    for lado in ("der", "izq"):
        Q_ = L.piel(lado)
        P.L.t  # (la piel se vuelve a pedir en cada lado)
        Q_.mat(Q_.pon(gorda(SIGNOS[0], 1), 0, 17) & Q_.mats("oroP"), "marcoP", 0.0)
        Q_.mat(Q_.pon(gorda(SIGNOS[2], 1), 1, 4) & Q_.mats(*FRIA), "turqP", 0.4)
    verde(L, r, 1.0, 0.45, CUATRO, (0, 1, 2, 3, 5, 8), 0.5)
    for x, z, y, l in ((13, 5, 27, 11), (-19, -7, 34, 9), (-6, -12, 27, 8)):
        tira_h(L, r, x, z, y, l, g=(1, 3), tramo=(2, 5))
    L.sin_piso()
    return [P4(L), P4(G)]


@functools.cache
def _mano():
    return mano()


def mano_b():
    """Su espejo (misma textura)."""
    return [(L, dict(kw, espejo=True)) for L, kw in _mano()]


# ═════════════ LOS LADOS: altar, terrazas y pirámide ═════════════
TIBIA = ("piedra", "piedraOscura")


VERDOSA = TIBIA + ("hoja",)                                                 # los signos se pintan encima del musgo: su luz lo mantiene a raya


def signos_p(P, G, centros, k=1, vivos=(), tipos=(0, 4, 2, 3), sobre=VERDOSA, marco=0):
    """Signos en fila (en studs): apagados de turquesa viejo y unos cuantos encendidos."""
    f = P.L.f
    for i, (a, b) in enumerate(centros):
        D = SIGNOS[tipos[i % len(tipos)]]
        D = gorda(esp(7, 1) if D is None else D, k)
        if marco:
            c = D.shape[0] // 2 + marco
            P.mat(cuadro(P, round(a * f), round(b * f), c, c + 1) & P.mats("hoja"), "piedra", 0.0)
            P.tono(cuadro(P, round(a * f), round(b * f), c, 1) & P.mats(*sobre), -2.2)
            P.tono(cuadro(P, round(a * f), round(b * f), c - 1, 1) & P.mats(*sobre), 0.7)
        M = pon_s(P, D, a * f, b * f) & P.mats(*sobre)
        if i in vivos:
            P.luz(G, M, "turqL", surco=-2.4)
        else:
            P.mat(M, "turqP", 0.2)
            P.tono(np.roll(M, -1, 1) & ~M & P.mats(*sobre), -1.4)


def cenefa_t(P, y, a0, a1, dt=-1.9, mats=TIBIA):
    """Cenefa de cuadritos lisos entre dos rayas (en studs)."""
    f = P.L.f
    return cenefa(P, int(round(y * f)), min(a0, a1) * f, max(a0, a1) * f, dt, mats)


GUARDIAN = GUARDIANCITO.replace("###.##oo##.###\n###.#oooo#.###\n###.##oo##.###", "###.######.###\n###.##oo##.###\n###.##oo##.###")     # con el núcleo cuadrado


def guardian_p(P, G, a, b, vivo=False, k=1):
    """Guardián de cubos en relieve pintado (14 × 20 cuadritos por k), con ojos y núcleo de oro."""
    C, O = gorda(letras(GUARDIAN.replace("o", "#")), k), gorda(letras(GUARDIAN.replace("#", ".").replace("o", "#")), k)
    f = P.L.f
    M, Mo = pon_s(P, C, a * f, b * f), pon_s(P, O, a * f, b * f)
    P.mat(dilata(M) & P.mats("hoja"), "piedra", 0.0)
    P.tono(dilata(M) & ~M & P.mats(*TIBIA), -2.8)
    P.tono(M & P.mats(*TIBIA), 1.1)
    if vivo:
        P.luz(G, Mo, "oroL", surco=0)
    else:
        P.mat(Mo & P.mats(*TIBIA), "oroP", -0.4)


def lado(s):
    """Todo un costado del patio en una pieza. u = hacia la entrada, d = hacia adentro del muro (d = 0 es donde se topa el jugador).
    s = −1, la izquierda: altar entero y pirámide encendida. s = 1, la derecha: el dintel partido y las gradas derrumbadas."""
    m = 1 if s < 0 else -1
    L = Zs(178, 62, 74, 730 + s, k=2)
    r, G = L.r, L.gemelo(0.2)
    f = L.f

    def B(u0, y0, d0, u1, y1, d1, mat="piedra", t=0.0):
        L.B(m * u0, y0, d0, m * u1, y1, d1, mat, t)

    def Q(u0, y0, d0, u1, y1, d1):
        L.Q(m * u0, y0, d0, m * u1, y1, d1)

    # ── altar: escalinata de ocho peldaños entre alfardas, terraza y muro del fondo
    for j in range(8):
        B(-14, 0, -2 + 1.7 * j, 14, 1.6 * (j + 1), 13, "piedra", 0.5 if j % 2 else 0.1)
    for e in (-1, 1):
        for a, b, y in ((-2.5, 3, 4.5), (2.5, 8, 9.5), (7.5, 12, 14.5)):
            B(e * 14, 0, a, e * 18, y, b, "piedra", 0.6)
        B(e * 13.5, 4, -3, e * 18.5, 8.5, 1.5, "oroP", 0.0)                 # dado de oro que remata la alfarda
        B(e * 18, 0, 10, e * 25.5, 12, 27, "piedra", -0.1)
        B(e * 19, 2, 9.5, e * 24.5, 10, 11, "piedra", 0.3)
    B(-26, 0, 11, 26, 12.5, 27), B(-26.5, 12, 10, 26.5, 13.5, 27, "piedra", 0.6)
    B(-26, 0, 25.5, 26, 35, 31.5, "piedra", -0.4), B(-26.5, 33.5, 24.5, 26.5, 36, 31.5, "piedra", 0.4)
    for e in (-1, 1):
        B(e * 11, 14, 24.5, e * 23, 33, 26, "piedra", 0.1)
    # ── dintel
    if s < 0:
        B(-29, 46, -1, 29, 51.5, 9, "piedra", 0.3), B(-30, 50, -1.5, 30, 51.5, 9.5, "piedra", 0.7)
        B(-10, 51.5, 0, 10, 57, 8, "piedra", 0.2), B(-6, 57, 1, 6, 60, 7, "piedra", 0.4), B(-11, 55.5, -0.5, 11, 57, 8.5, "piedra", 0.7)
        Q(24, 50, -2, 31, 52, 4), Q(-11.5, 54, -2, -8, 58, 3), Q(2, 58.5, 0, 7, 61, 8)
    else:
        B(-29, 46, -1, 1, 51.5, 9, "piedra", 0.3), B(-30, 50, -1.5, 0, 51.5, 9.5, "piedra", 0.7), B(1, 47.5, -1, 3, 51, 6, "piedra", 0), B(3, 49, 0, 4.5, 51.5, 5, "piedra", 0)
        Q(-2, 46, -2, 1.5, 47.5, 4), Q(-31, 50.5, -2, -25, 52, 3)
        B(-24, 51.5, 1, -14, 54, 7, "piedra", 0.2)
    # ── ala del fondo: tres terrazas que suben hacia afuera
    B(-57.5, 0, 0.5, -26, 9.5, 15), B(-58, 9, 0, -26, 10.5, 15, "piedra", 0.6), B(-84, 0, 1.5, -57, 6.5, 16, "piedra", -0.2), B(-84.5, 6, 1, -57, 7.5, 16, "piedra", 0.4)
    B(-60, 0, 11.5, -26, 20, 24, "piedra", -0.1), B(-60.5, 19.5, 11, -26, 21, 24, "piedra", 0.5), B(-86, 0, 11, -60, 16, 24, "piedra", -0.3), B(-86, 15.5, 10.5, -60, 17, 24, "piedra", 0.4)
    B(-80, 0, 23, -26, 33, 31, "piedra", -0.5), B(-80.5, 32, 22.5, -26, 34.5, 31, "piedra", 0.2), B(-88, 0, 22, -80, 24, 31, "piedra", -0.5)
    for u in (-28, -37, -46, -55.5):
        B(u - 1.5, 0, 0, u + 1.5, 9.5, 2, "piedra", 0.5)
    for u in (-61, -70, -79):
        B(u - 1.5, 0, 1, u + 1.5, 6.5, 3, "piedra", 0.4)
    Q(-66, 30, 22, -58, 36, 32), Q(-60, 32, 22, -55, 36, 32), Q(-80.5, 27, 22, -74, 36, 32), Q(-49, 9, -0.5, -44, 11, 6), Q(-73, 15, 10, -67, 18, 15)
    B(-65, 7.5, 3, -61.5, 11, 6.5, "piedra", 0.2), B(-80, 7.5, 5, -75, 10, 9, "piedra", 0.0), B(-52, 21, 14, -48, 24, 18, "piedra", 0.1), B(-34, 10.5, 4, -30.5, 14, 8, "piedra", 0.3)
    if s < 0:                                                               # ── pirámide con su templo encendido
        for a, b, d0, y0, y1 in ((26.5, 80, 1, 0, 11), (32, 74.5, 5.5, 12, 21), (37.5, 69, 10, 22, 31), (42.5, 64, 13.5, 32, 40)):
            B(a, y0, d0, b, y1 + 0.5, 31, "piedra", 0.0), B(a - 0.5, y1, d0 - 0.5, b + 0.5, y1 + 1, 31, "piedra", 0.6)
            for e in (-1, 1):                                               # tableros a los lados de la escalera
                L.t  # noqa
        for j in range(20):
            B(46.5, 0, -3 + 0.85 * j, 59.5, 2.05 * (j + 1), 16, "piedra", 0.6 if j % 2 else 0.1)
        for e in (-1, 1):
            for j in range(5):
                B(53 + e * 6.5, 0, -3.5 + 3.4 * j, 53 + e * 8.5, 3 + 8.4 * j, 16, "piedra", 0.5)
        B(46, 41, 16, 60, 50, 24, "piedra", 0.3), B(44.5, 50, 15, 61.5, 52.5, 25, "piedra", 0.7), B(44, 40, 14.5, 62, 41.5, 25, "piedra", 0.6)
        B(47.5, 52.5, 19, 58.5, 58, 22, "piedra", 0.2), B(50, 58, 19, 56, 60.5, 22, "oroP", 0.0)
        for e in (-1, 1):
            B(53 + e * 4.5, 41.5, 15, 53 + e * 6.5, 50, 17, "piedra", 0.8)
        Q(49.7, 41.5, 15.5, 56.3, 49, 18)
        Q(76, 9, 0, 81, 13, 9), Q(26, 10, 0, 29, 13, 5), Q(71, 20, 5, 76, 23, 11), Q(58, 57, 18, 60, 59, 23)
        B(70, 12, 4, 73.5, 15.5, 7.5, "piedra", 0.1), B(33, 12.5, 2, 36, 15, 5, "piedra", 0.0)
    else:                                                                   # ── gradas derrumbadas
        B(28.5, 0, 0.5, 55.5, 8, 15), B(28, 7.5, 0, 56, 9, 15, "piedra", 0.6), B(25, 0, 13, 82, 14, 27, "piedra", -0.2), B(25, 13.5, 12.5, 82.5, 15, 27, "piedra", 0.4)
        B(55, 0, 21, 86, 26, 31, "piedra", -0.4), B(26, 0, 22.5, 50, 20, 31.5, "piedra", -0.4), B(56, 0, 2, 70, 5, 14, "piedra", -0.2)
        for u in (30, 39, 48):
            B(u - 1.5, 0, 0, u + 1.5, 8, 2, "piedra", 0.5)
        for a, b, h in ((32, 36, 6), (45, 49, 3), (60, 64, 8)):             # tocones de una hilera de columnas
            B(a, 15, 16, b, 15 + h, 20, "piedra", 0.4), B(a - 0.5, 15, 15.5, b + 0.5, 16.5, 20.5, "piedra", 0.6)
        Q(50, 7, -0.5, 57, 10, 7), Q(70, 12, 12, 83, 16, 20), Q(74, 21, 20, 87, 27, 32), Q(62, 23, 20, 67, 27, 25), Q(26, 16, 22, 33, 21, 32)
        B(72, 0, 5, 77, 4, 11, "piedra", 0.1), B(66, 5, 6, 69, 8, 9, "piedra", 0.3), B(41, 9, 5, 44.5, 12, 8.5, "piedra", 0.2), B(77, 0, 8, 83, 7, 14, "piedra", -0.1)
    # escombro al pie
    for u in (-82, -66, -50, 21, 24, 31, 44, 68, 74, 81):
        w, h = float(r.choice((1.5, 2, 2.5))), float(r.choice((1.5, 2, 3)))
        B(u - w, 0, float(r.choice((-1.5, -1, -0.5))), u + w, h, 3, "piedra", float(r.uniform(-0.4, 0.4)))
    # lo que crece: matas y lianas de bulto
    for u, d, y, l in ((-27, -1.5, 46, 8), (-12, -1.5, 46, 6), (-4, -1.5, 46, 11), (-41, -0.4, 10, 4), (-55, 10.5, 20, 6), (-31, 22, 33, 8), (-69, 22, 33, 9)):
        tira_h(L, r, int(m * u * f), int(d * f) - 1, int(y * f), int(l * f), g=(1, 3), tramo=(2, 5))
    for u0, d0, u1, d1, y, h in ((-56, 3, -50, 9, 10.5, 1.5), (-83, 4, -76, 12, 7.5, 1.5), (-46, 13, -37, 19, 21, 1.5), (-84, 13, -76, 20, 17, 2), (-72, 24, -66, 30, 34.5, 1.5), (-24, 26, -12, 31, 36, 1.5)):
        x0, x1 = sorted((m * u0, m * u1))
        L.mata(int(x0 * f), int(y * f), int(d0 * f), int(x1 * f), int((y + h) * f), int(d1 * f))
    if s < 0:
        L.mata(int(64 * f), int(12 * f), int(2 * f), int(76 * f), int(13.5 * f), int(5 * f)), L.mata(int(33 * f), int(22 * f), int(6 * f), int(42 * f), int(23 * f), int(9 * f)), L.mata(int(59 * f), int(41 * f), int(15 * f), int(64 * f), int(42.5 * f), int(20 * f))
    else:
        for u0, d0, u1, d1, y, h in ((30, 3, 40, 10, 9, 1.5), (52, 14, 66, 21, 15, 1.5), (70, 22, 78, 29, 21, 2), (36, 24, 46, 30, 20, 1.5)):
            L.mata(int(-u1 * f), int(y * f), int(d0 * f), int(-u0 * f), int((y + h) * f), int(d1 * f))
    # ═══ pintura
    L.t[L.m > 0] += 0.55
    vieja(L, (7, 9), (10, 20), musgo=0, grietas=7, mug=8)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=TIBIA + ("oroP",))
    # la selva
    verde(L, r, 0.62, 0.5, CUATRO, (0, 0, 1, 1, 2, 3, 5, 8), 0.56)
    lianas(L, "frente", [(int(m * u * f), int(y * f), l) for u, y, l in ((-29, 21, 14), (-36, 34, 20), (-52, 34, 24), (-59, 10, 10), (-72, 17, 12), (-24, 36, 26), (24, 36, 22), (-28, 51, 12), (12, 51, 10))])
    P = L.piel("frente")

    def us(lista):
        return [(m * u, y) for u, y in lista]

    signos_p(P, G, us([(-22, 6), (22, 6)]), 1, vivos=(0, 1), tipos=(0,), marco=2)
    for e in (-1, 1):                                                       # dados de oro y las columnas de signos del muro del altar
        x = m * e * 16 * f
        P.tono(cuadro(P, x, 6.25 * f, 4, 1) & P.mats("oroP"), -2.4), P.tono(cuadro(P, x, 6.25 * f, 1, 1) & P.mats("oroP"), -2.4)
    signos_p(P, G, us([(-17, 17.5), (-17, 23.5), (-17, 29.5)]), 1, vivos=(0, 2), tipos=(0, 2, 0), marco=2)
    signos_p(P, G, us([(17, 17.5), (17, 23.5), (17, 29.5)]), 1, vivos=(0, 2), tipos=(0, 2, 0), marco=2)
    # dintel: filetes de oro, signos y el núcleo del jefe en medio
    top = 29 if s < 0 else 0
    for y in (46, 49):
        M = P.rect(min(m * -29 * f, m * top * f), y * f, max(m * -29 * f, m * top * f), y * f + 1) & P.mats(*TIBIA) & (P.d < L.cz + 4)
        P.mat(M, "oroP", -0.2)
    signos_p(P, G, us([(u, 48) for u in ((-24, -16, -8, 8, 16, 24) if s < 0 else (-24, -16, -8))]), 1, vivos=(1, 4), tipos=(4, 0, 2, 2, 0, 4), sobre=VERDOSA)
    if s < 0:
        c = (0, 53.75 * f)
        P.mat(cuadro(P, *c, 5, 1) & P.mats(*TIBIA), "oroP", 0.4), P.mat(cuadro(P, *c, 4, 4) & P.mats(*TIBIA), "juntaP", 0)
        P.luz(G, cuadro(P, *c, 3, 1), "oroL", surco=0), P.luz(G, P.rect(-1, c[1] - 1, 1, c[1] + 1), "oroLC", surco=0)
    # terrazas del ala: tableros con signos abajo, guardianes en el segundo cuerpo y cuadros grandes arriba
    signos_p(P, G, us([(-32.5, 5), (-41.5, 5), (-50.7, 5)]), 1, vivos=(1,), tipos=(2, 0, 4), marco=2)
    signos_p(P, G, us([(-65.5, 3.6), (-74.5, 3.6)]), 1, vivos=(), tipos=(4, 0))
    for i, u in enumerate((-31, -40, -49)):
        guardian_p(P, G, m * u, 15.2, vivo=i == 1, k=1)
    signos_p(P, G, us([(-66, 11.7), (-77, 11.7)]), 1, vivos=(1,), tipos=(0, 0), marco=2)
    for y, a0, a1 in ((21.6, -80, -26), (28.4, -56, -26)):
        cenefa_t(P, y, m * a0, m * a1)
    signos_p(P, G, us([(-33, 25.8), (-43, 25.8), (-53, 25.8), (-70, 26)]), 1, vivos=(), tipos=(4, 2, 0, 2))
    if s < 0:
        for (a, b, y) in ((27, 79, 5.6), (32, 74, 16.8), (38, 69, 26.8), (43, 63.5, 36.4)):       # los tableros de la pirámide
            for u0, u1 in ((a, 44), (62, b)):
                if u1 - u0 < 4:
                    continue
                M = P.rect(min(m * u0, m * u1) * f + 1, (y - 2.6) * f, max(m * u0, m * u1) * f - 1, (y + 2.6) * f) & P.mats(*TIBIA)
                D = M & ~P.rect(min(m * u0, m * u1) * f + 3, (y - 2.6) * f + 2, max(m * u0, m * u1) * f - 3, (y + 2.6) * f - 2)
                P.tono(D, 0.9), P.tono(M & ~D, -1.1)
                n = max(1, int((u1 - u0 - 2) // 5))
                signos_p(P, G, us([(u0 + (u1 - u0) * (i + 0.5) / n, y) for i in range(n)]), 1 if y < 30 else 1, vivos=(n // 2,) if y < 10 else (), tipos=(0, 2, 4) if u0 < 50 else (4, 2, 0))
        M = P.rect(*sorted((m * 49.7 * f, m * 56.3 * f))[:1], 41.5 * f, sorted((m * 49.7 * f, m * 56.3 * f))[1], 49 * f) if False else P.rect(min(m * 49.7, m * 56.3) * f, 41.5 * f, max(m * 49.7, m * 56.3) * f, 49 * f)
        P.tono(M & P.mats(*TIBIA), -3.4)
        P.luz(G, P.rect(min(m * 51, m * 55) * f, 41.5 * f, max(m * 51, m * 55) * f, 47.5 * f) & P.ok, "oroL", surco=0)
        P.luz(G, P.rect(min(m * 52, m * 54) * f, 41.5 * f, max(m * 52, m * 54) * f, 46 * f) & P.ok, "oroLC", surco=0)
        P.mat(P.rect(-400, 51 * f, 400, 52 * f) & P.mats(*TIBIA) & (np.abs(plano(P)[0] - m * 53 * f) < 9 * f), "oroP", 0.2)
        P.luz(G, rombo_p(P, m * 53 * f, 55.2 * f, 3, 1) & P.ok, "turqL", surco=-2.4)
    else:
        signos_p(P, G, us([(34.5, 4.6), (43.5, 4.6)]), 1, vivos=(0,), tipos=(0, 4), marco=2)
        cenefa_t(P, 10.2, m * 27, m * 70)
        signos_p(P, G, us([(58, 20), (38, 17.4)]), 1, vivos=(), tipos=(0, 2))
    sin_caras(L, "atras", "abajo")
    partes = [P4(L), P4(G)]
    if s > 0:                                                               # el pedazo de dintel que se cayó, recargado en las gradas
        D = Zs(24, 6, 9, 741, k=2)
        D.B(-12, 0, -4.5, 12, 5.5, 4.5, "piedra", 0.2), D.B(-12, 4, -5, 12, 5.5, 5, "piedra", 0.6)
        D.Q(-12.5, 0, -5.5, -9, 3, 6), D.Q(9.5, 3.5, -5.5, 12.5, 6, 0)
        GD = D.gemelo(0.2)
        vieja(D, (6, 8), (10, 18), musgo=0, grietas=2, mug=0)
        PD = D.piel("frente")
        PD.mat(PD.rect(-40, 0, 40, 1) & PD.mats(*TIBIA), "oroP", -0.2)
        signos_p(PD, GD, [(-5, 2.2), (4, 2.2)], 1, vivos=(1,), tipos=(2, 0))
        verde(D, D.r, 1.2, 0.6, CUATRO, (0, 1, 2, 3, 5), 0.42)
        partes += [en_(D, (-31, 14.6, 5), (8, 0, 52)), en_(GD, (-31, 14.6, 5), (8, 0, 52))]
    return partes


# ═════════════ PILARES ═════════════
def pilar(roto=False):
    """Pilar de sillares con signos turquesa por las cuatro caras y su antorcha. 46 de alto; el roto, 34."""
    alto = 34 if roto else 46
    L = Zs(12, alto + 1.5, 16, 752 if roto else 751, k=1)
    r, G = L.r, L.gemelo(0.24)
    L.B(-5, 0, -5, 5, 2.5, 5, "piedra", -0.2), L.B(-4.5, 2.5, -4.5, 4.5, 4.5, 4.5, "piedra", 0.3)
    L.B(-4, 4.5, -4, 4, alto, 4, "piedra")
    for y in (6, 38.5):
        if y < alto - 3:
            L.B(-4.25, y, -4.25, 4.25, y + 1.5, 4.25, "oroP")
    if not roto:
        L.B(-4.5, 41, -4.5, 4.5, 42.5, 4.5, "piedra", 0.4), L.B(-5, 42.5, -5, 5, 46, 5, "piedra", 0.2)
        L.Q(3.5, 43.5, -5.5, 5.5, 46.5, -3), L.Q(-5.5, 42.5, 3, -4, 44.5, 5.5)
    else:
        for c in ((-4.5, 30, -4.5, -1, 35, 1), (1.5, 32, -4.5, 4.5, 35, 4.5), (-4.5, 32.5, 1, 0, 35, 4.5), (-1, 33.25, -4.5, 1.5, 35, -1)):
            L.Q(*c)
    for x, y, z in ((-4, 18, -4), (4, 25, -4), (4, 12, 4), (-4, 28, 4), (-4, 10, -4), (4, 35, 4)):       # aristas despostilladas
        if y < alto - 2:
            w, h = float(r.choice((0.5, 0.75, 1))), float(r.choice((1.5, 2, 3)))
            L.Q(x - math.copysign(w, x), y, z - math.copysign(w, z), x + math.copysign(1, x), y + h, z + math.copysign(1, z))
    # antorcha: brazo de bronce y cuenco
    L.B(-0.5, 11.5, -6.5, 0.5, 12.25, -4, "bronceG"), L.B(-0.75, 10.75, -4.5, 0.75, 13, -4, "bronceG", 0.6)
    L.B(-1.5, 12.25, -7.75, 1.5, 13, -4.75, "bronceG", 0.3), L.B(-1.75, 13, -8, 1.75, 14, -4.5, "oroP", 0.2), L.Q(-1.25, 13.5, -7.5, 1.25, 14.5, -5)
    carbones_p(L, -1.25, -7.5, 1.25, -5, 13.75)
    vieja(L, (9, 13), (12, 22), musgo=0, grietas=2, mug=8)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=TIBIA + ("oroP", "bronceG"))
    f = L.f
    for lado in CUATRO:
        P = L.piel(lado)
        fr = lado in ("frente", "atras")
        for a, b, t, k, vivo in ((0, 34, 0, 2, True), (0, 27.5, 4, 2, False), (0, 21, 2, 2, fr), (0, 9.8 if lado != "frente" else 17, 0, 1, False)):
            if b > alto - 6:
                continue
            D = gorda(SIGNOS[t], k)
            M = P.pon(D, a, b * f) & P.mats(*TIBIA)
            if t == 0 and k == 2:
                P.tono(cuadro(P, 0, b * f, 10, 1) & P.mats(*TIBIA), -2.4), P.tono(cuadro(P, 0, b * f, 9, 1) & P.mats(*TIBIA), 0.8)
            if vivo:
                P.luz(G, M, "turqL", surco=-2.6)
            else:
                P.mat(M, "turqP", 0.3)
                P.tono(np.roll(M, -1, 1) & ~M & P.mats(*TIBIA), -1.6)
        for y0, y1, vivo in ((23.4, 25, fr), (30.2, 31.2, fr), (36.8, 38.4, False)):          # el hilo que une los signos
            if y1 < alto - 4:
                M = P.rect(-1, y0 * f, 1, y1 * f) & P.mats(*TIBIA)
                (P.luz(G, M, "turqL", surco=-2.2) if vivo else P.mat(M, "turqP", 0.2))
        P.tono(P.mats("oroP") & (np.floor(plano(P)[0]) % 7 == 0), -1.8)
    verde(L, r, 1.15, 0.8 if roto else 0.4, CUATRO, (0, 1, 2, 4, 7, 11, 16, 22), 0.44)
    lianas(L, "frente", ((-11, (alto - 5) * 4, 44), (12, (alto - 6) * 4, 28))), lianas(L, "der", ((8, (alto - 5) * 4, 36),)), lianas(L, "izq", ((-9, (alto - 6) * 4, 50),))
    for x, z, y, l in (((-15, -19, 170, 34), (17, -19, 172, 52), (19, 10, 170, 40), (-19, 6, 168, 28)) if not roto else ((-3, -18, 128, 30), (17, 6, 126, 36))):
        tira_h(L, r, x, z, y, l, g=(1, 3), tramo=(3, 6))
    if roto:
        L.mata(-8, 130, 2, 6, 136, 14)
    L.sin_piso()
    return [P4(L), P4(G)]


# ═════════════ LA CABEZA QUE VIGILA ═════════════
def idolo():
    """Cabeza de guardián menor: cubo de piedra con esquinas de oro, dos ojos encendidos y el núcleo en la frente. 15 × 21 × 11."""
    L = Zs(17, 23, 14, 761, k=1)
    r, G = L.r, L.gemelo(0.24)
    L.B(-5, 0, -3.5, 5, 2, 4.5, "piedra", -0.4)
    L.B(-6, 1.5, -4, 6, 14, 4.5, "piedra")                                  # cara
    L.B(-6.5, 1.5, -3, 6.5, 6.5, 4.5, "piedra", -0.1)                       # quijada
    L.B(-7.5, 13, -5, 7.5, 19.5, 5, "piedra", 0.2)                          # tocado
    L.B(-6.5, 11, -5, 6.5, 13, 4, "piedra", 0.6)                            # ceja
    L.B(-5, 19.5, -3.5, 5, 21, 4, "piedra", 0.3), L.B(-2.5, 21, -2, 2.5, 22, 3, "piedra", 0.5)
    for s in (-1, 1):
        L.B(s * 5, 14, -5.5, s * 8, 20, -2, "oroP"), L.B(s * 5.5, 14, 2, s * 8, 19.5, 5.5, "oroP", -0.3)       # esquinas de oro
        L.B(s * 6, 5, -2.5, s * 7.75, 11, 1.5, "oroP", 0.0)                 # orejeras
        L.Q(s * 1.25, 8.25, -5, s * 5.25, 11, -3)                           # cuencas
        L.B(s * 1.5, 7.5, -4.5, s * 5.25, 8.25, -3, "piedra", 0.4)
    L.B(-1.25, 6, -5.25, 1.25, 11, -4, "piedra", 0.7), L.B(-2, 6, -5.75, 2, 7.5, -4, "piedra", 0.8)            # nariz
    L.B(-4.25, 2, -4.75, 4.25, 5.5, -4, "piedra", 0.5), L.Q(-3.5, 2.75, -5, 3.5, 4.75, -4)                      # boca
    for x in (-3, -1, 1):
        L.B(x + 0.15, 3.5, -4.5, x + 1.75, 4.75, -4, "hueso", 0.0)
    L.B(-2, 14, -5.75, 2, 18.5, -5, "oroP", 0.3), L.Q(-1.25, 14.75, -6, 1.25, 17.75, -5.25)
    L.Q(-8.5, 18, 2, -6, 22, 6), L.Q(4, 20.25, -4, 5.5, 21.5, 0), L.Q(5.5, 1, -3.5, 7, 2.5, 0)
    vieja(L, (8, 11), (12, 20), musgo=0, grietas=2, mug=6)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=TIBIA + ("oroP", "hueso"))
    P = L.piel("frente")
    a, b = plano(P)
    for s in (-1, 1):
        P.tono(P.rect(min(s * 5, s * 21), 33, max(s * 5, s * 21), 44) & (P.d >= L.cz - 13) & P.mats(*TIBIA), -3.4)
        P.luz(G, P.rect(min(s * 6, s * 19), 35, max(s * 6, s * 19), 39) | P.rect(min(s * 11, s * 19), 39, max(s * 11, s * 19), 41), "oroL", surco=0)
        P.tono(cuadro(P, s * 26, 68, 4, 1, 9) & P.mats("oroP"), -2.4)
        P.luz(G, P.pon(gorda(SIGNOS[0], 1), s * 13, 65) & P.mats(*TIBIA), "turqL", surco=-2.4)
        P.mat(P.pon(gorda(SIGNOS[4], 1), s * 19.5, 16) & P.mats(*TIBIA), "turqP", 0.4)
    P.tono(P.rect(-14, 11, 14, 19) & (P.d >= L.cz - 16) & P.mats(*TIBIA), -3.2)
    P.mat(P.rect(-5, 59, 5, 71) & (P.d > L.cz - 23) & P.ok, "juntaP", 0.0)
    P.luz(G, cuadro(P, 0, 65, 4, 1, 5), "oroL", surco=0), P.luz(G, P.rect(-1, 63, 1, 67), "oroLC", surco=0)
    grieta(P, r, 10, 60, 26, -0.4, -1, -3.0)
    for lado in ("der", "izq"):
        Q_ = L.piel(lado)
        Q_.luz(G, Q_.pon(esp(13, 2, voltea=lado == "izq"), 0, 40) & Q_.mats(*TIBIA), "turqL", surco=-2.4)
    verde(L, r, 1.2, 0.7, CUATRO, (0, 1, 2, 4, 7, 11), 0.44)
    lianas(L, "frente", ((-20, 53, 26), (22, 53, 16)))
    L.mata(-18, 84, -8, 2, 88, 12)
    return [P4(L), P4(G)]


# ═════════════ RAÍCES ═════════════
def camino3(pts, n=16):
    """Curva suave en 3D que pasa por los puntos: largo y f(s) → (centro, tangente)."""
    P = np.array(pts, float)
    Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]])
    X = []
    for i in range(1, len(Q) - 2):
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        p0, p1, p2, p3 = Q[i - 1:i + 3]
        X.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    X = np.concatenate(X + [P[-1:]])
    S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(X, axis=0), axis=1))])

    def f(s):
        s = np.asarray(s, float)
        q, e = np.clip(s, 0, S[-1]), 0.03 * S[-1]
        C = np.stack([np.interp(q, S, X[:, k]) for k in range(3)], -1)
        T = np.stack([np.interp(np.minimum(q + e, S[-1]), S, X[:, k]) - np.interp(np.maximum(q - e, 0), S, X[:, k]) for k in range(3)], -1)
        T /= np.maximum(1e-9, np.linalg.norm(T, axis=-1, keepdims=True))
        return C + T * (s - q)[..., None], T
    return float(S[-1]), f


def raiz(g0, g1, pts, sem, cada=4.0, nudos=True, ref=(0, 0.75, 0.66), musgo=0.5, k=2):
    """Raíz o tronco de `g0` a `g1` de grueso que pasa por esos puntos (los mismos de EscenarioTemplo.luau). La cara «atras» mira siempre hacia arriba y hacia el patio."""
    largo, f = camino3(pts)
    w = g0 * 0.88
    L = Zs(w + 3, largo, w + 3, sem, k=k, m=0)
    r = L.r
    h = w / 2
    L.B(-h, 0, -h, h, largo, h, "tronco")
    c = max(0.5, round(w * 0.22 * 2) / 2)
    for a in (-1, 1):                                                       # sección de ocho lados en escalón: no un tubo cuadrado
        for b in (-1, 1):
            L.Q(a * (h - c), -1, b * (h - c), a * (h + 1), largo + 1, b * (h + 1))
    if nudos:                                                               # costillas: raíces menores que corren pegadas
        y, lado = float(r.uniform(0, 5)), 0
        while y < largo - 6:
            l = float(r.uniform(10, 22))
            a = float(r.choice((-1, 0, 1))) * (h - c) * 0.7
            e = min(largo, y + l)
            x0, x1 = a - w * 0.16, a + w * 0.16
            if lado % 3 == 0:
                L.B(x0, y, h - 0.5, x1, e, h + 1, "tronco", 0.5)
            elif lado % 3 == 1:
                L.B(h - 0.5, y, x0, h + 1, e, x1, "tronco", 0.3)
            else:
                L.B(-h - 1, y, x0, -h + 0.5, e, x1, "tronco", 0.3)
            y += l * 0.55
            lado += 1
    NA.pinta_corteza(L, r, "tronco")
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = plano(P)
        sel = P.mats("tronco")
        P.tono(sel & (np.floor(a / 2) % 3 == 0), -0.9)
        P.tono(sel & ((np.floor(b + ruidoso(P.n, 6, sem + 3) * 9) % 13) == 0), -1.5)
    ND.filos(L, CUATRO, 0.8, 1.0, 0.9, mats=("tronco",))
    for lado, q in (("atras", musgo), ("der", musgo * 0.5), ("izq", musgo * 0.5)):
        tapete(L.piel(lado), r, q, 9, "hoja", ("tronco",))
    ref = np.array(ref, float) / np.linalg.norm(ref)

    def g(x, y, z):
        C, T = f(y)
        N2 = ref - (T @ ref)[..., None] * T
        N2 /= np.maximum(1e-6, np.linalg.norm(N2, axis=-1, keepdims=True))
        N1 = np.cross(T, N2)
        e = np.clip(y / largo, 0, 1)
        t = 1 + (g1 / g0 - 1) * e
        V = C + (x * t)[..., None] * N1 + (z * t)[..., None] * N2
        return V[..., 0], V[..., 1], V[..., 2]
    return P4(dobla(L, g, cada))


RAICES = {                                                                  # (grueso, fin, puntos): la misma tabla del juego
    "coloso": ((15, 11, ((24, 62, -94), (31, 78, -93), (42, 90, -88))), (8, 4, ((30, 78, -92), (20, 92, -86), (16, 100, -78))),
               (8, 3, ((24, 70, -90), (27, 63, -79), (32, 50, -78.6), (30, 36, -78), (33, 20, -80), (30, 7, -82), (34, -1, -77))),
               (6, 2, ((20, 72, -90), (8, 71.4, -83), (-14, 71.8, -83), (-30, 66, -81), (-36.6, 48, -83), (-35, 28, -83), (-39, -1, -78))),
               (6.4, 2.4, ((32, 68, -92), (41, 54, -86), (40, 34, -85), (44, 14, -82), (41, -1, -73))), (3.4, 1.6, ((31.4, 50, -78), (23, 40, -75), (17, 29, -76), (18, 15, -78)))),
    "ceiba": ((12, 8, ((-97, 16, -50), (-99, 38, -50), (-86, 64, -47))), (7.5, 2.4, ((-97, 26, -48), (-84, 11, -42), (-78.6, 3, -34), (-78.4, -1, -22))), (7, 2.4, ((-96, 26, -53), (-83, 13, -60), (-72, 4, -58), (-58, -1, -64)))),
    "portal": ((13, 8, ((-42, 10, 84), (-46, 30, 82), (-40, 46, 76), (-43, 60, 66))), (7, 3, ((-42, 24, 84), (-26, 31, 87), (-5, 33, 87.4), (14, 30.6, 86), (24, 28.6, 85), (30, 16, 80.4), (28, -1, 79.6))),
               (4.4, 2, ((-40, 20, 86), (-24, 27.6, 84.4), (-4, 29.6, 86), (13, 33, 88.6), (26, 22, 91), (30, -1, 91))), (6, 2.4, ((-42, 18, 80), (-47, 6, 79.4), (-57, 1, 78), (-68, -1, 72))), (5, 2, ((-36, 20, 88), (-31, 10, 90.6), (-28, -1, 90.4)))),
    "caido": ((5, 2, ((96, 14, 40), (86, 10, 46), (82, 4, 50), (79, -1, 46))),),
}


def raices(cual, sem):
    def f():
        return [raiz(g0, g1, p, sem + i, cada=5.0 if g0 > 7 else 4.0, nudos=g0 >= 6) for i, (g0, g1, p) in enumerate(RAICES[cual])]
    return f


# ═════════════ ESTANQUES ═════════════
def orilla():
    """Pretil roto del estanque: 35 de largo, hasta 4.5 de alto. El frente (−Z) mira al patio."""
    L = Zs(36, 6, 5, 781, k=1)
    r, G = L.r, L.gemelo(0.24)
    x = -17.5
    for w, h, d, t in ((6, 3, 3.5, 0), (4.5, 4.25, 4, 0.3), (5, 3.5, 3.25, -0.2), (4, 1.75, 3.5, 0.1), (5.5, 3.25, 3.75, 0.2), (4, 4, 4, -0.1), (6, 2.5, 3.5, 0.2)):
        L.B(x, 0, -d / 2, x + w - 0.25, h, d / 2, "piedra", t)
        if h > 3:
            L.B(x - 0.25, h - 0.75, -d / 2 - 0.25, x + w, h, d / 2 + 0.25, "piedra", 0.6)
        x += w
    L.B(-3.5, 0, -2.5, -1, 1.25, -1.5, "piedra", 0), L.B(9, 0, -2.5, 12, 1, -1.5, "piedra", 0.1)
    vieja(L, (7, 10), (12, 22), musgo=0, grietas=2, mug=6)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=TIBIA)
    P = L.piel("frente")
    for x_, t in ((-9, 0), (13, 4)):
        P.mat(P.pon(gorda(SIGNOS[t], 1), x_ * 4, 7) & P.mats(*TIBIA), "turqP", 0.4)
    verde(L, r, 1.3, 0.8, CUATRO, (0, 1, 2, 3, 5, 8), 0.4)
    L.sin_piso()
    return [P4(L)]


def nenufar():
    """Hoja de nenúfar de siete studs con su muesca, y dos chicas pegadas."""
    L = Zs(11, 0.5, 9, 791, k=1, m=0.25)
    x, _, z = L.xyz(0.25)
    x, z = np.broadcast_to(x, L.m.shape), np.broadcast_to(z, L.m.shape)
    y = np.broadcast_to((np.arange(L.m.shape[1]) - L.cy)[None, :, None], L.m.shape)
    capa = (y == 0)

    def hoja_(cx, cz, rad, an, t):
        qx, qz = (np.floor((x - cx) / 0.5) + 0.5) * 0.5, (np.floor((z - cz) / 0.5) + 0.5) * 0.5
        d = np.hypot(qx, qz)
        a = np.degrees(np.arctan2(qz, qx)) - an
        a = (a + 180) % 360 - 180
        M = capa & (d < rad) & ~((np.abs(a) < 16) & (d > rad * 0.18))
        L.m[M], L.t[M] = NUM["hoja"], t
        b = M & (d > rad - 0.62)
        L.t[b] += 1.4
        L.t[M & (np.abs(((np.degrees(np.arctan2(qz, qx)) - an) % 45) - 22.5) > 20) & (d > rad * 0.2) & (d < rad * 0.86)] += 0.9
        L.t[M & (d < rad * 0.2)] += 1.6
    hoja_(-1.6, 0.6, 3.5, 40, -0.4), hoja_(3.2, -2.4, 1.9, 200, 0.4), hoja_(3.6, 2.4, 1.6, -30, -0.8)
    L.sin_piso()
    return [P4(L)]


SUELTAS = {"SueloG": suelo}                                                  # el piso viaja en el modelo «Suelos» (suelos.py): aquí sólo se prueba
PIEZAS = {
    "RostroG": rostro,
    "ManoG": _mano,
    "ManoGB": mano_b,
    "LadoG": lambda: lado(-1),
    "LadoGB": lambda: lado(1),
    "PilarG": pilar,
    "PilarGB": lambda: pilar(True),
    "IdoloG": idolo,
    "RaizColosoG": raices("coloso", 770),
    "RaizCeibaG": raices("ceiba", 780),
    "RaizPortalG": raices("portal", 784),
    "RaizCaidoG": raices("caido", 790),
    "OrillaG": orilla,
    "NenufarG": nenufar,
}


def hacer_t(piezas, carpeta, solo):
    """Como `hacer_g`, y además deja repetir un lienzo volteado en X."""
    M = ModG("Templo")
    for n, f in piezas.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"], espejo=kw.get("espejo", False))
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²; caras escondidas que no se escriben: {sum(M.quitadas.values())}")
    return ficha


def tablas():
    """El juego choca con bloques puestos en estos mismos lugares: si aquí o allá cambió uno, hay que cambiar el otro."""
    t = (AQUI.parent / "src/server/EscenarioTemplo.luau").read_text("utf-8")
    num = lambda x: [float(v) for v in re.findall(r"-?\d+(?:\.\d+)?", x)]
    juego = sorted(num(x) for x in re.findall(r"raiz\((\d[^\n]*\})\)", t))
    aqui = sorted([g0, g1] + [v for q in p for v in q] for r_ in RAICES.values() for g0, g1, p in r_)
    assert juego == [[float(v) for v in q] for q in aqui], "las raíces no son las del juego"
    lados = [num(x) for x in re.findall(r"\{ (-?[\d.]+, -?[\d.]+, -?[\d.]+, -?[\d.]+) \}", t[t.index("local PLATAFORMA"):t.index("local function losa(")])]
    for x0, x1, z0, z1 in lados:
        cabe = [q for q in list(REGIONES) + [(-PLAT, PLAT, -PLAT, PLAT)] if q[0] <= x0 and x1 <= q[1] and q[2] <= z0 and z1 <= q[3]]
        assert cabe, f"la losa {(x0, x1, z0, z1)} del juego no está dibujada"
    print(f"  tablas iguales a las del juego: {len(juego)} raíces y {len(lados)} losas")


def main():
    solo, carpeta = None, "sal"
    for x in sys.argv[1:]:
        if x.split(",")[0] in {**PIEZAS, **SUELTAS}:
            solo = x.split(",")
        else:
            carpeta = x
    if solo:
        carpeta = "sal/Templo_tmp"
    tablas()
    f = hacer_t({**PIEZAS, **(SUELTAS if solo else {})}, carpeta, solo)
    for z in f["piezas"]:
        print(f"  {z['nombre']:16s} {z['tam'][0] * 2:6.1f} × {z['tam'][1] * 2:5.1f} × {z['tam'][2] * 2:5.1f}   {z['triangulos']:5d} tri  {'luz ' + z['color'] if z['luz'] else ''}")


if __name__ == "__main__":
    main()
