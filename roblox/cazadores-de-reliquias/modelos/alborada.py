"""La cima de Alba, la Espada Viviente, en pixel art: un reloj de sol roto por encima de las nubes, donde la espada era la aguja. Un modelo: `Alborada`.

Uso: alborada.py [carpeta] [Pieza,Pieza…]     (sin argumentos escribe sal/Alborada.glb/.json con todo)
Con lista de piezas escribe en sal/Alborada_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.

ESCALA: el modelo crece ×2 en el juego; aquí TODO se escribe en studs del juego (lienzos `Zs` de gigantes.py). Frente −Z, y = 0 el suelo.
Mármol tibio con sombras moradas, oro, azul de noche y la luz rosa de su ojo: los mismos colores de su cuerpo (alba.py).
Las espadas clavadas NUNCA van derechas ni con guarda recta: así un campo de espadas no parece un campo de cruces."""
import math
import sys
from pathlib import Path

from gigantes import *
import gigantes as GI
from hitos import dilata
from templo_guardian import cuadro, gorda, hiladas, limpia, rombo_p, ruidoso

AQUI = Path(__file__).resolve().parent
for _n, _m in {
    "marmolA": Material(["#3B2B4A", "#5A4263", "#7C5E78", "#9F7F8B", "#BF9F9C", "#D8BDAE", "#EAD6C2", "#F6E9D6", "#FFF8EA"], 5, 0, 0.9, 0.3, 0.9),        # mármol a la luz del alba
    "marmolB": Material(["#2A2140", "#40325A", "#5A4873", "#77638B", "#95819F", "#B29FB2", "#CDBDC4", "#E4D8D6"], 4, 0, 0.92, 0.35, 0.9),                    # el mismo, del lado de la noche
    "nocheA": Material(["#080D2C", "#0F1742", "#18235A", "#243274", "#344690", "#4C60AE", "#6C80C8"], 3, 0, 0.8, 0.45, 0.8),                                # incrustación azul: el cuero de su puño
    "oroA": Material(["#4A2A0C", "#77490F", "#A67318", "#CC9926", "#E9BA42", "#F7D263", "#FFE588", "#FFF2B6", "#FFFBE0"], 4, 0.22, 0.45, 0.5, 1.1),
    "aceroA": Material(["#171926", "#272B3E", "#3B4259", "#545D78", "#717C98", "#929DB6", "#B7C0D2", "#DDE2EB"], 4, 0.25, 0.5, 0.6, 1.1),
    "oxidoA": Material(["#21110A", "#3B1D0F", "#5A2E17", "#7E4320", "#A25B2A", "#BF793C", "#D49A5A"], 3, 0, 0.95, 0.9, 0.8),
    "cueroA": Material(["#120C0A", "#22160F", "#352217", "#4A3020", "#60402B", "#775238", "#8E6648"], 3, 0, 0.9, 0.6, 0.9),
    "telaA": Material(["#4A1232", "#741B42", "#A12D50", "#CB4A5C", "#EA7068", "#F89A7C", "#FFC39C"], 3, 0, 0.95, 0.45, 0.8),                                # tela del color de la aurora
    "pastoA": Material(["#6B4763", "#96696C", "#C09076", "#DFB882", "#F3D899", "#FFEDC0"], 3, 0, 1.0, 0.15, 0.2),                                            # pasto dorado de la cima
    "florA": Material(["#8E2A5C", "#C24A76", "#EE7492", "#FFA3B2", "#FFD6D6"], 2, 0, 1.0, 0.5, 0.2),
    "nubeA": Material(["#7C66A8", "#9A82BE", "#BB9CC9", "#D8B4CF", "#EDCBD3", "#FADFD9", "#FFF0E4", "#FFFAF2"], 4, 0, 1.0, 0.0, 0.0),
    "rocaA": Material(["#17142A", "#251F40", "#372E58", "#4C4070", "#645687", "#80719E", "#9F91B5"], 3, 0, 1.0, 0.7, 0.8),
    "tierraA": Material(["#170F20", "#26192F", "#382640", "#4E3650", "#664A60"], 2, 0, 1.0, 0.6, 0.0),
    "rosaL": Material(luz="#FF8FA3", derrame=2, fuerza=0.42),
    "solL": Material(luz="#FFC27A", derrame=2, fuerza=0.4),
}.items():
    material(_n, _m)

MAR = ("marmolA", "marmolB")
GI.SIN_SUELO = set(GI.SIN_SUELO) | {"TorreAlba", "TrozoAlbaA", "TrozoAlbaB", "NubeAlbaA", "NubeAlbaB", "NubeAlbaC"}          # lo que se ve por debajo del suelo
VAR_M = (-1.3, -0.8, -0.4, 0.0, 0.0, 0.4, 0.7, 1.0)


# ───────────── ayudas ─────────────
def ab(P):
    """Coordenadas en studs de cada cuadrito de la piel (hojas completas)."""
    return np.broadcast_arrays(*AB(P))


def marmol(L, alto=(8, 12), ancho=(14, 26), grietas=2, mug=5, lados=CUATRO, tapa=True):
    """Sillares de mármol pintados, con vetas."""
    negra(L, alto, ancho, lados, grietas, mug, tapa, mats=MAR, var=VAR_M)
    for i, lado in enumerate(lados):
        P = L.piel(lado)
        v = np.abs(ruido3((*P.n, 1), 13, int(L.r.integers(1 << 30)))[..., 0] - 0.5)
        P.tono((v < 0.018) & P.mats(*MAR), -0.9)


def rayo_(X, Z, an, r0, r1, w0, w1=0.0):
    """Rayo recto que sale del centro con ángulo `an` (0 = hacia +Z): medio ancho de w0 (en r0) a w1 (en r1)."""
    s, c = math.sin(an), math.cos(an)
    u, v = X * s + Z * c, X * c - Z * s
    return (u >= r0) & (u < r1) & (np.abs(v) < w0 + (w1 - w0) * (u - r0) / (r1 - r0))


def orillas(quien):
    """Orillas entre regiones: (la de −x/−z, a la que le pega la luz; la de +x/+z, la junta)."""
    A, B = np.zeros(quien.shape, bool), np.zeros(quien.shape, bool)
    for e in (0, 1):
        q = np.moveaxis(quien, e, 0)
        d = q[1:] != q[:-1]
        np.moveaxis(A, e, 0)[1:] |= d
        np.moveaxis(B, e, 0)[:-1] |= d
    return A, B


ROMANO = {"I": None,
          "V": ["##...##", ".#...#.", ".#...#.", ".#...#.", "..#.#..", "..#.#..", "..#.#..", "...#...", "...#..."],
          "X": ["##...##", ".#...#.", "..#.#..", "..#.#..", "...#...", "..#.#..", "..#.#..", ".#...#.", "##...##"]}


def numero(s):
    """Número romano como matriz [v][u], nueve de alto. Las I juntas comparten su remate."""
    partes, i = [], 0
    while i < len(s):
        if s[i] == "I":
            k = len(s[i:]) - len(s[i:].lstrip("I"))
            D = np.zeros((9, 2 * k + 1), bool)
            D[0], D[-1] = True, True
            D[:, 1::2] = True
            i += k
        else:
            D = np.array([[c == "#" for c in q] for q in ROMANO[s[i]]])
            i += 1
        partes += [D, np.zeros((9, 1), bool)]
    return np.concatenate(partes[:-1], 1)


# ═════════════ EL PISO: UN RELOJ DE SOL ═════════════
HOYO, SOL0, SOL1, ARO0, ARO1 = 6.5, 12.5, 21, 42, 52
HORAS = ("XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI")        # las XII, junto a la puerta; las VI (cuando amanece), del lado del sol
ESPADAS = ((-36, 30), (38, 24), (-42, -20), (34, -34), (-14, -46), (12, 44))                  # las mismas de EscenarioAlba.luau: ahí se cuartea la piedra


def suelo():
    """Toda la cima en un solo dibujo: losas de mármol, el sol de oro en su cielo azul, las horas en su aro y, en las esquinas, pasto dorado. Cuadritos de 1/4 de stud."""
    f = 4
    L = Zs(148, 0.25, 148, 901, k=1, m=0)
    r = L.r
    ox, oz = L.cx, L.cz
    n = (L.m.shape[0], L.m.shape[2])
    X, Z = ((np.arange(n[0]) - ox + 0.5) / f)[:, None] * np.ones(n), ((np.arange(n[1]) - oz + 0.5) / f)[None, :] * np.ones(n)
    Xg, Zg = np.floor(X * 2) / 2 + 0.25, np.floor(Z * 2) / 2 + 0.25                       # en cuadros de medio stud: los dibujos grandes van más gordos
    D, Dg = np.hypot(X, Z), np.hypot(Xg, Zg)
    lejos = np.maximum(np.abs(X), np.abs(Z))
    g1, g2, g3, g4 = ruidoso(n, 18, 31, 4), ruidoso(n, 9, 32, 4), ruidoso(n, 30, 33, 4), ruidoso(n, 7, 34, 2)
    # ── losas, y la orilla que se fue cayendo
    R = lejos < 66
    quien, tono = np.zeros(n, int), np.zeros(n, np.float32)
    N = 0
    for u0, v0, u1, v1 in hiladas(r, -72 * f, 72 * f, -72 * f, 72 * f, (20, 24, 28), (20, 24, 28, 32)):
        N += 1
        z = np.s_[u0 + ox:u1 + ox, v0 + oz:v1 + oz]
        quien[z] = N
        tono[z] = float(r.choice((-1.1, -0.7, -0.3, 0, 0, 0.3, 0.6, 0.8)))
        afuera = max(abs(u0), abs(u1), abs(v0), abs(v1)) / f
        if afuera > 66 and min(max(abs(u0), abs(v0)), max(abs(u1), abs(v1))) / f < 70 and r.random() < 0.62:
            R[z] = True
    muerde = np.repeat(np.repeat((dilata(~R, 6) & (g2 > 0.56))[1::4, 1::4], 4, 0), 4, 1)[:n[0], :n[1]]
    R &= ~(muerde & (lejos > 65.8))
    L.m[:] = 0
    L.forma(np.broadcast_to(R[:, None, :], L.m.shape), "marmolA", 0.0)
    P = L.piel("arriba")
    P.c0 = (ox, oz)
    G = L.gemelo(0.16)
    P.tono(P.ok, tono)
    P.mat(np.isin(quien, [i for i in range(1, N + 1) if r.random() < 0.2]), "marmolB", None)
    A, B = orillas(quien)
    B &= R
    P.tono(A & ~B, 0.9)
    A2 = np.zeros(n, bool)
    A2[1:, 1:] = A[:-1, :-1]
    P.tono(A2 & ~A & ~B & (g4 > 0.45), 0.4)
    P.mat(B, "marmolB", np.where(g4 > 0.5, -2.2, -3.2).astype(np.float32))
    P.tono(dilata(A & B, 2) & (g4 > 0.55) & ~B, -1.5)
    v = np.abs(ruido3((*n, 1), 16, 77)[..., 0] - 0.5)
    P.tono((v < 0.014) & (g3 > 0.45), -0.8)                                                 # vetas
    P.tono(g3 > 0.66, 0.4), P.tono(g3 < 0.32, -0.6)
    # ── las rayas de las horas, gastadas
    ang = [i * math.pi / 6 for i in range(12)]
    for i in range(24):
        an, entera = i * math.pi / 12, i % 2 == 0
        M = rayo_(X, Z, -an, SOL1 + 1.75 if entera else 33, ARO0 - 1, 0.42 if entera else 0.3, 0.42 if entera else 0.3) & (g2 > (0.3 if entera else 0.42))
        P.tono(dilata(M) & ~M, -0.9)
        P.mat(M, "oroA", np.where(g4 > 0.5, 0.0, -1.0).astype(np.float32))
        if entera:                                                                       # la punta: un rombo
            a, b = -math.sin(an) * 36, math.cos(an) * 36
            Q = (np.abs(Xg - a) + np.abs(Zg - b)) < 1.9
            P.tono(dilata(Q, 2) & ~Q, -1.2), P.mat(Q, "oroA", 0.6)
            P.mat((np.abs(Xg - a) + np.abs(Zg - b)) < 0.9, "nocheA", 0.0)
    # ── el aro de las horas
    aro = (Dg >= ARO0) & (Dg < ARO1)
    q = np.floor((np.arctan2(Z, X) / (2 * math.pi) + 0.5) * 72).astype(int)                 # dovelas del aro
    P.mat(aro, "marmolB", np.where((q * 7) % 5 < 2, -0.7, np.where((q * 7) % 5 == 2, 0.0, -0.35)).astype(np.float32))
    A, B = orillas(np.where(aro, q, -1))
    P.tono(B & aro, -1.5), P.tono(A & aro & ~B, 0.6)
    P.tono((v < 0.02) & aro, -0.8)
    for a, b in ((ARO0 - 0.5, ARO0 + 0.5), (ARO1 - 0.5, ARO1 + 0.5)):
        M = (Dg >= a) & (Dg < b)
        P.tono(dilata(M, 2) & ~M, -1.6)
        P.mat(M & (g2 > 0.2), "oroA", np.where(Dg < (a + b) / 2, 0.8, -0.8).astype(np.float32))
    for i in range(60):                                                                    # minutos
        if i % 5:
            a = i * math.pi / 30
            M = (np.abs(Xg + math.sin(a) * 47) < 0.7) & (np.abs(Zg - math.cos(a) * 47) < 0.7)          # cuadritos: un rombo tan chico parecería una cruz
            P.tono(dilata(M) & ~M, -1.0), P.mat(M & (g1 > 0.3), "oroA", -0.2)
    for i, s in enumerate(HORAS):
        a, b = -math.sin(ang[i]) * 47, math.cos(ang[i]) * 47
        a, b = round(a * 2) / 2, round(b * 2) / 2
        DD = gorda(numero(s), 3)
        lado = 0 if abs(b) >= abs(a) and b > 0 else 2 if abs(b) >= abs(a) else 1 if a < 0 else 3   # se lee derecho parado afuera, viendo hacia la espada
        DD = np.rot90(DD, {0: 0, 1: -1, 2: 2, 3: 1}[lado])
        w, h = (6.25, 4.5) if lado in (0, 2) else (4.5, 6.25)
        M = P.rect((a - w) * f, (b - h) * f, (a + w) * f, (b + h) * f)
        P.tono(dilata(M, 2) & ~M, -2.0)
        P.mat(M, "nocheA", np.where(g4 > 0.62, 0.7, np.where(g4 < 0.35, -0.7, 0.0)).astype(np.float32))
        for k, (mt, t) in enumerate((("oroA", -0.8), ("oroA", 0.9), ("oroA", -1.4))):
            P.mat(cuadro(P, a * f, b * f, w * f - k, 1, h * f - k), mt, t)
        T = P.pon(DD, a * f, b * f)
        S = np.zeros_like(T)
        S[1:, 1:] = T[:-1, :-1]
        P.tono(S & ~T & M, -1.8)
        if s == "VI":
            P.luz(G, T, "solL", surco=-1.8)
        else:
            P.mat(T, "oroA", 0.6)
            U = np.zeros_like(T)
            U[:, 1:] = T[:, :-1]
            P.tono(T & ~U, 1.2)
    # ── la primera luz: la raya del amanecer entra por las VI y llega a la espada
    for z0, z1 in ((-66, -52), (-42, -21.5)):
        # de oro y no de luz: una franja encendida parecería el aviso de un ataque. Sólo brilla un cuadrito por losa.
        P.mat(P.rect(-6, z0 * f, 6, z1 * f), "marmolB", -1.6)
        P.mat(P.rect(-4, z0 * f, 4, z1 * f), "oroA", np.where(X < 0, 0.6, -0.4).astype(np.float32))
        P.tono(P.rect(-4, z0 * f, 4, z1 * f) & (np.floor((Z - z0) * 4).astype(int) % 24 == 0), -2.2)
        P.luz(G, P.rect(-2, z0 * f, 2, z1 * f) & (np.floor((Z - z0) * 4).astype(int) % 24 >= 10) & (np.floor((Z - z0) * 4).astype(int) % 24 < 14), "solL", surco=-1.8)
    # ── el sol: rayos de oro en su cielo azul
    cielo = (Dg >= SOL0) & (Dg < SOL1)
    P.mat(cielo, "nocheA", np.where(g4 > 0.62, 0.6, np.where(g4 < 0.35, -0.8, 0.0)).astype(np.float32))
    for i in range(24):
        an = i * math.pi / 12
        M = rayo_(Xg, Zg, an, SOL0 - 0.2, SOL1 - (0.9 if i % 2 == 0 else 4.2), 1.45 if i % 2 == 0 else 0.85) & cielo
        C_ = rayo_(Xg, Zg, an, SOL0 - 0.2, SOL1 - (2.6 if i % 2 == 0 else 5.4), 0.6 if i % 2 == 0 else 0.3) & cielo
        P.tono(dilata(M) & ~M & cielo, -1.6)
        P.mat(M, "oroA", -0.6), P.tono(C_ & M, 1.5)
    for a, b in ((SOL0 - 1.25, SOL0 + 0.1), (SOL1 - 0.1, SOL1 + 1.25)):
        M = (Dg >= a) & (Dg < b)
        P.tono(dilata(M, 2) & ~M, -1.8)
        P.mat(M, "oroA", np.where(Dg < (a + b) / 2, 0.9, -0.7).astype(np.float32))
        P.tono(M & (np.floor((np.arctan2(Z, X) / (2 * math.pi) + 0.5) * 48) % 4 == 0) & (np.abs(Dg - (a + b) / 2) < 0.3), -1.9)
    # ── el hoyo de donde se arrancó, y la piedra que reventó
    dentro = D < SOL0 - 1.4
    P.tono(dentro, -0.7)
    hoyo = (np.maximum(np.abs(Xg), np.abs(Zg)) < HOYO - 1 + 2.2 * (g2 - 0.5)) & dentro
    P.tono(dilata(hoyo, 6) & ~hoyo, -1.2), P.tono(dilata(hoyo, 2) & ~hoyo, -1.6)
    P.mat(hoyo, "tierraA", np.where(g4 > 0.6, 1.0, np.where(g4 < 0.36, -0.8, 0.0)).astype(np.float32))

    def cuartea(a, b, an, largo, ancho, luz=None, hondo=-2.6, tuerce=0.5):
        """Grieta que camina quebrándose y se adelgaza; con `luz`, encendida por dentro."""
        M = np.zeros(n, bool)
        paso, t = 0.25, 0.0
        while t < largo:
            tramo = float(r.uniform(1.4, 3.2))
            q = an + float(r.uniform(-tuerce, tuerce))
            fin = min(largo, t + tramo)
            while t < fin:
                w = max(1, int(round(ancho * f * (1 - t / largo))))
                i, j = int(a * f) + ox, int(b * f) + oz
                M[i - w // 2:i - w // 2 + w, j - w // 2:j - w // 2 + w] = True
                a, b, t = a + math.sin(q) * paso, b + math.cos(q) * paso, t + paso
        M &= R
        P.tono(dilata(M) & ~M, -1.3)
        if luz:
            P.luz(G, M, luz, surco=-1.2)
        else:
            P.tono(M, hondo)
        S = np.zeros_like(M)
        S[1:, 1:] = M[:-1, :-1]
        P.tono(S & ~M, 0.7)
        return M
    for i in range(9):                                                                     # las encendidas, disparejas: salen del hoyo
        an = 2 * math.pi * i / 9 + r.uniform(-0.16, 0.16)
        cuartea(math.sin(an) * 5.6, math.cos(an) * 5.6, an, r.uniform(7, 10) if i % 2 else r.uniform(13, 19), 0.8, "rosaL")
    for x, z in ESPADAS:                                                                   # donde se clavó cada espada grande
        T = np.hypot(Xg - x, Zg - z) < 2.1 + 2.0 * (g2 - 0.5)
        P.tono(dilata(T, 5) & ~T, -1.0)
        P.mat(T, "tierraA", 0.4)
        for i in range(5):
            an = 2 * math.pi * (i + r.uniform(-0.3, 0.3)) / 5
            cuartea(x + math.sin(an) * 1.6, z + math.cos(an) * 1.6, an, r.uniform(3, 7), 0.5)
    for _ in range(46):
        a, b = r.uniform(-64, 64, 2)
        if math.hypot(a, b) > 24:
            cuartea(a, b, r.uniform(0, 6.28), r.uniform(3, 9), 0.4, hondo=-1.9, tuerce=0.7)
    for cx, cz, an, lg in ((-27, -12, 34, 13), (29, 6, -28, 12), (8, -31, 80, 12), (-6, 33, -70, 11), (25, -25, 12, 10)):            # tajos de otras peleas
        c, s = math.cos(math.radians(an)), math.sin(math.radians(an))
        u, w = (X - cx) * c + (Z - cz) * s, -(X - cx) * s + (Z - cz) * c
        k = 0.5 * np.sqrt(np.clip(1 - (u / lg) ** 2, 0, 1))
        P.tono(np.abs(w) < k, -2.4), P.tono((w > k) & (w < k + 0.4) & (np.abs(u) < lg * 0.9), 0.9)
    # ── las esquinas: el pasto dorado levantó las losas
    dist = D + 9 * (g1 - 0.5) + 5 * (g2 - 0.5)
    libre = (np.abs(X) > 15) | (np.abs(Z) < 30)                                            # ni frente a la puerta ni donde entra la luz
    pasto = (dist > 57.5) & (np.minimum(np.abs(X), np.abs(Z)) > 21 + 10 * (g3 - 0.5)) & libre & R
    pasto = limpia(pasto, 5)
    isla = np.isin(quien, [i for i in range(1, N + 1) if r.random() < 0.3]) & (g4 > 0.2)     # losas que todavía asoman
    pasto &= ~isla | (dist > 78)
    P.tono(dilata(pasto, 4) & ~pasto, -0.8), P.tono(dilata(pasto, 1) & ~pasto, -1.2)
    T = np.round((ruidoso(n, 14, 51, 2) - 0.5) * 5) * 0.55
    for largo, cuantos, t in ((3, 2600, -1.3), (4, 3400, 1.2)):                              # briznas: rayitas de dos de ancho, parejas y separadas
        i, j = r.integers(0, n[0] - 3, cuantos), r.integers(0, n[1] - 6, cuantos)
        for k in range(largo):
            T[i, j + k] = T[i + 1, j + k] = t if k else t * 1.5
    P.mat(pasto, "pastoA", T.astype(np.float32))
    P.mat(pasto & (g3 < 0.4) & (g2 < 0.42), "tierraA", 1.4)
    for i, j in zip(r.integers(4, n[0] - 6, 420), r.integers(4, n[1] - 6, 420)):             # flores de cuatro pétalos cortos, en manchones
        if g1[i, j] > 0.5 and pasto[i - 2:i + 4, j - 2:j + 4].all():
            F = np.zeros(n, bool)
            F[i:i + 3, j:j + 3] = True
            P.mat(F, "florA", float(r.choice((0.0, 0.6, 1.2))))
            F[:] = False
            F[i + 1, j + 1] = True
            P.mat(F, "oroA", 1.0)
    B = orillas(quien)[1]
    P.mat(dilata(B) & (dist > 52) & (g1 > 0.58) & ~aro & libre & R & ~pasto, "pastoA", np.where(g4 > 0.5, 0.4, -0.8).astype(np.float32), sobre=MAR)          # y se asoma entre las juntas
    P.tono(dilata(~R, 2) & R, -0.6), P.tono(dilata(~R, 1) & R & (g4 > 0.4), 1.6)
    L.sin_piso()
    return [P4(L), P4(G)]


# ═════════════ LA ORILLA ═════════════
def renglones_(t):
    """Dibujo a mano con varias letras: lista de renglones parejos."""
    r = t.strip("\n").split("\n")
    a = max(len(x) for x in r)
    return [x.ljust(a, ".") for x in r]


def lente(P, a0, b0, w, h, borde=0.0):
    """Forma de ojo (lente) de medio ancho w y medio alto h, en studs, centrada en (a0, b0)."""
    a, b = ab(P)
    a, b = np.floor((a - a0) * 2) / 2 + 0.25, np.floor((b - b0) * 2) / 2 + 0.25
    return np.abs(b) < (h - borde) * (1 - (np.abs(a) / (w - borde)) ** 2).clip(0) + 1e-6


def ojo_alba(P, G, a0, b0, w, h, abierto=1.0):
    """El ojo de Alba como relieve: párpados de oro, fondo azul e iris rosa con su pupila."""
    M = lente(P, a0, b0, w, h)
    I = lente(P, a0, b0, w, h, 0.75)
    P.tono(dilata(M, 2) & ~M, -1.8)
    a, b = ab(P)
    P.mat(M, "oroA", np.where(b > b0, 0.8, -0.8).astype(np.float32))
    P.mat(I, "nocheA", -1.2)
    a, b = np.floor((a - a0) * 4) / 4 + 0.125, np.floor((b - b0) * 4) / 4 + 0.125
    r_ = h * 0.72
    iris = (np.hypot(a, b) < r_) & I & (b < h * abierto)
    pupila = (np.abs(a) < 0.3) & (np.abs(b) < r_ * 0.75)
    P.luz(G, iris & ~pupila & (np.hypot(a, b) > r_ * 0.45), "rosaL", surco=0)
    P.luz(G, iris & ~pupila & (np.hypot(a, b) <= r_ * 0.45), "solL", surco=0)
    P.mat(pupila & I, "nocheA", -2.0)


SOL_M = renglones_("""
..........r..........
..........r..........
...r......r......r...
....r.....r.....r....
....rr...rrr...rr....
.....r...rrr...r.....
......r.......r......
.r......ooooo......r.
..rr..oooooooooo..rr.
....r.ooosssssooo.r..
.....ooosssssssooo...
rrr..oosssssssssoo.rr
.....oosssssssssoo...
nn...oosssssssssoo.nn
NNnn.oosssssssssoonNN
WWNNnnoosssssssoonNWW
wwWWNNnnnooooonnNNWww
wwwwWWNNNnnnnnNNWWwww
wwwwwwWWWNNNNNWWwwwww
""")
ESPADA_M = renglones_("""
.................hh..
................hHHh.
...............hHHHh.
..............hHHHh..
.............hHHHh...
............hHHHh....
...........hHHHh.....
..........hHHHh......
.........hHHHh.......
........hHHHh........
.g.....hHHHh.........
.gg...hHHHh..........
..gg.hHHHh...........
..ggghHHh............
...gGgHh.............
...cgGGg.............
..ccc.gGgg...........
.ccc...ggggg.........
gcc......gg..........
gg...................
""")


def mosaico(P, G, D, a0, b0, en=("nocheA",)):
    """Dibujo de letras puesto en la piel (cada letra, un cuadrito de 1/4): centro de abajo en (a0, b0) studs."""
    n = {".": None, "r": ("oroA", -0.4), "o": ("oroA", 1.0), "s": "solL", "n": ("nubeA", 1.6), "N": ("nubeA", 0.0), "W": ("nubeA", -1.6), "w": ("nubeA", -3.0),
         "h": ("marmolA", 2.0), "H": ("marmolA", 0.2), "g": ("oroA", 0.8), "G": ("oroA", -0.8), "c": ("telaA", 0.4)}
    ok = P.mats(*en)
    f = len(D)
    if P.lado in ("frente", "der"):                                                          # en esas caras se ve al revés
        D = [q[::-1] for q in D]
    for ch in sorted(set(ch for q in D for ch in q) - {"."}):
        M = P.pon(np.array([[c == ch for c in q] for q in D]), a0 * 4, b0 * 4 + f / 2) & ok
        if isinstance(n[ch], str):
            P.luz(G, M, n[ch], surco=-1.0)
        else:
            P.mat(M, *n[ch])


def tufos(L, r, x0, x1, z, n=6, alto=(1.0, 2.25)):
    """Matitas de pasto dorado: las briznas nacen juntas y se abren hacia arriba, con aire entre una y otra."""
    for _ in range(n):
        x = round(float(r.uniform(x0, x1)) * 4) / 4
        k = int(r.integers(3, 6))
        for i in range(k):
            s = i - (k - 1) / 2                                                             # −: se va a la izquierda; +: a la derecha
            h = max(0.75, round(float(r.uniform(*alto)) * (1 - 0.18 * abs(s)) * 4) / 4)
            zz = z - 0.25 * (i % 2)
            a = x + 0.25 * round(s)
            for y0, y1, da, t in ((0, h * 0.4, 0, -1.4), (h * 0.4, h * 0.75, 0.6, 0.2), (h * 0.75, h, 1.1, 1.6)):
                c = a + 0.25 * round(s * da)
                L.B(c, y0, zz - 0.25, c + 0.25, y1, zz, "pastoA", t)
        if r.random() < 0.5:
            y = round(float(r.uniform(0.9, 1.7)) * 4) / 4
            L.B(x, y, z - 0.5, x + 0.5, y + 0.5, z - 0.25, "florA", float(r.choice((0.4, 1.0, 1.6))))


def muro_a():
    """Tramo alto de la columnata: dos nichos con mosaico (el sol que nace y la espada que baja) y el remate a medio caer. 18 × 13.5 × 5."""
    L = Zs(19, 14, 7, 911, k=1)
    r, G = L.r, L.gemelo(0.24)
    L.B(-9, 0, -2.5, 9, 1.5, 2.25, "marmolB", -0.3), L.B(-9, 1.5, -2.25, 9, 2, 2.25, "oroA", -0.6)
    L.B(-9, 2, -0.5, 9, 11, 2, "marmolA")
    for x in (-7.75, 0, 7.75):
        L.B(x - 1.25, 2, -2, x + 1.25, 3, 0, "marmolA", 0.5), L.B(x - 1, 3, -1.75, x + 1, 10, 0, "marmolA", 0.3)
        L.B(x - 1.25, 9.25, -2, x + 1.25, 9.75, 0, "oroA"), L.B(x - 1.5, 10, -2.25, x + 1.5, 11, 0, "marmolA", 0.8)
    for x in (-3.875, 3.875):                                                               # nichos con arco
        L.B(x - 2.5, 2.5, -0.5, x + 2.5, 7.25, 0.25, None), L.B(x - 2, 7.25, -0.5, x + 2, 8.25, 0.25, None), L.B(x - 1.25, 8.25, -0.5, x + 1.25, 9, 0.25, None)
        L.B(x - 2.75, 2, -1, x + 2.75, 2.5, 0.25, "marmolA", 1.0)
    L.B(-9, 11, -2.25, 9, 12, 2.25, "marmolA", 0.2), L.B(-9.25, 12, -2.75, 9.25, 13, 2.5, "marmolA", 0.7), L.B(-8.5, 13, -1.5, 3, 14, 1.75, "marmolA", 0.1)
    for c in ((4.5, 11.75, -4, 10, 15, 4), (3, 12.75, -4, 5, 15, 4), (6.5, 10.75, -4, 10, 12, 4), (8, 8.75, -4, 10, 11, 4), (-1.5, 13.25, -4, 0.75, 15, 4), (-10, 13, -4, -7.25, 15, 4)):
        L.Q(*c)
    L.B(4, 0, -3.25, 6.75, 1.5, -2.25, "marmolA", 0.4), L.B(5.25, 0, -3.5, 8, 0.75, -2.5, "marmolB", 0.2)       # lo que se cayó, al pie
    tufos(L, r, -9, 3, -2.75, 7)
    marmol(L, (8, 12), (14, 24), grietas=3, mug=4)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=MAR + ("oroA",))
    P = L.piel("frente")
    a, b = ab(P)
    fondo = (P.d >= L.cz + 1) & (np.abs(np.abs(a) - 3.875) < 2.5) & (b > 2.5) & (b < 9)
    P.mat(fondo, "nocheA", np.where(ruidoso(P.n, 7, 5) > 0.6, 0.6, -0.3).astype(np.float32))
    mosaico(P, G, SOL_M, 3.875, 2.75), mosaico(P, G, ESPADA_M, -3.875, 3)
    P.tono(fondo & P.mats("nocheA") & dilata(~fondo), -1.4)
    M = P.rect(-36, 44, 36, 48) & P.mats("marmolA")                                           # dentellones de oro
    P.tono(M, -1.0), P.mat(M & (np.floor(plano(P)[0] / 3) % 2 == 0), "oroA", 0.2)
    for x in (-7.75, 0, 7.75):
        P.tono((np.abs(np.abs(a - x) - 0.45) < 0.14) & (b > 3) & (b < 9.25) & P.mats("marmolA"), -1.5)
    P.mat((np.floor(b * 4) % 24 == 7) & (P.d < L.cz - 5) & P.mats("marmolA") & (b < 9), "oroA", -0.4)
    L.sin_piso()
    return [P4(L), P4(G)]


def muro_b():
    """Balaustrada baja, con dos balaustres que ya no están y un jirón de estandarte. 18 × 8 × 4."""
    L = Zs(19, 9, 6, 912, k=1)
    r = L.r
    L.B(-9, 0, -2, 9, 1.25, 2, "marmolB", -0.2), L.B(-9, 1.25, -1.75, 9, 1.75, 1.75, "marmolA", 0.6)
    for s in (-1, 1):
        h = 7.5 if s < 0 else 5.5
        L.B(s * 6.75, 0, -2.25, s * 9.25, h, 2.25, "marmolA", 0.1), L.B(s * 6.5, h - 1.25, -2.5, s * 9.5, h - 0.75, 2.5, "oroA"), L.B(s * 6.5, h - 0.75, -2.5, s * 9.5, h, 2.5, "marmolA", 0.8)
    L.B(-8.75, 7.5, -1.5, -7.25, 8.25, 1.5, "marmolA", 0.4)
    for i, x in enumerate((-5.25, -3, -0.75, 1.5, 3.75, 6)):
        if i in (3, 4):
            L.B(x - 0.75, 1.75, -0.75, x + 0.75, 2.5 if i == 3 else 3.25, 0.75, "marmolA", 0.1)
            continue
        L.B(x - 0.75, 1.75, -0.75, x + 0.75, 2.25, 0.75, "marmolA", 0.4), L.B(x - 0.5, 2.25, -0.5, x + 0.5, 4.5, 0.5, "marmolA")
        L.B(x - 0.75, 2.75, -0.75, x + 0.75, 3.75, 0.75, "marmolA", 0.3), L.B(x - 0.75, 4.5, -0.75, x + 0.75, 5, 0.75, "marmolA", 0.4)
    L.B(-6.75, 5, -1.5, 0.5, 6.25, 1.5, "marmolA", 0.5), L.B(0.5, 5.25, -1.5, 1.25, 6.25, 1, "marmolA", 0.5), L.B(5.25, 5, -1.25, 6.75, 5.75, 1.25, "marmolA", 0.4)
    L.B(1, 0, -3, 4.75, 1, -2, "marmolA", 0.5), L.B(2.5, 1, -2.75, 4.75, 1.75, -2, "marmolA", 0.8)                  # el pasamanos roto, caído
    L.B(-5.5, 1.5, -1.75, -2.25, 5.5, -1.5, "telaA", 0), L.B(-5.5, 5.5, -1.75, -2.25, 6.5, -1.5, "telaA", 0.8), L.B(-5.5, 6.25, -1.75, -2.25, 6.5, 1.75, "telaA", 1)
    for x, y in ((-5.5, 2.25), (-4.75, 1.75), (-3.5, 3), (-2.75, 2.25)):
        L.Q(x, 1, -2, x + 0.75, y, -1.25)
    tufos(L, r, -9, 0, -2.25, 5), tufos(L, r, 5, 9, -2.5, 3)
    marmol(L, (6, 9), (12, 20), grietas=2, mug=3)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=MAR + ("oroA", "telaA"))
    P = L.piel("frente")
    a, b = ab(P)
    T = P.mats("telaA")
    P.tono(T & (np.floor(a * 2) % 3 == 0), -1.2)
    P.mat(T & (np.abs(a + 3.875) < 1.3) & (np.abs(np.abs(a + 3.875) - 1.1) < 0.14), "oroA", 0.3)
    P.mat(rombo_p(P, -15.5, 17, 4, 2) & T, "oroA", 0.6)
    for s in (-1, 1):
        P.mat(cuadro(P, s * 32, 11, 3, 1, 4) & P.mats("marmolA"), "oroA", 0.0)
    L.sin_piso()
    return [P4(L)]


def fuste(L, y0, y1, w=3.25, mat="marmolA"):
    """Fuste de ocho lados en escalones."""
    c = 0.75
    L.B(-w, y0, -w + c, w, y1, w - c, mat), L.B(-w + c, y0, -w, w - c, y1, w, mat)
    L.B(-w + c / 3, y0, -w + c / 3, w - c / 3, y1, w - c / 3, mat)


def columna(rota=False):
    """Columna de las esquinas: estrías, una cinta de oro que sube y la argolla de donde cuelga la cadena. 27 de alto (rota, 14)."""
    alto = 13 if rota else 26
    L = Zs(13, 29 if not rota else 15, 13, 921 + rota, k=1)
    r, G = L.r, L.gemelo(0.24)
    L.B(-4.5, 0, -4.5, 4.5, 1.75, 4.5, "marmolB", -0.2), L.B(-4.25, 1.75, -4.25, 4.25, 2.25, 4.25, "oroA", -0.4), L.B(-4, 2.25, -4, 4, 3, 4, "marmolA", 0.6)
    tope = 21.5 if not rota else 13.5
    fuste(L, 3, tope)
    for y in ((8, 14.5) if not rota else (8,)):
        fuste(L, y, y + 1.25, 3.5, "nocheA"), fuste(L, y - 0.25, y, 3.75, "oroA"), fuste(L, y + 1.25, y + 1.5, 3.75, "oroA")
    ya = alto * 0.7                                                                          # la argolla, mirando al centro
    L.B(-1, ya - 1, -4.25, 1, ya + 1, -3, "aceroA", -0.6), L.B(-1.5, ya - 1.75, -5.25, 1.5, ya - 0.75, -4.25, "oxidoA"), L.B(-1.5, ya + 0.25, -5.25, 1.5, ya + 1, -4.25, "aceroA", -0.4)
    L.B(-1.5, ya - 1, -5.25, -0.75, ya + 0.5, -4.25, "aceroA", -0.6), L.B(0.75, ya - 1, -5.25, 1.5, ya + 0.5, -4.25, "aceroA", -0.6)
    if not rota:
        fuste(L, 21.5, 22.25, 3.75, "oroA")
        for i, (y, w) in enumerate(((22.25, 3.5), (23.25, 4.25), (24.25, 5))):                # capitel: alas que se abren en cuatro esquinas
            L.B(-w + 0.75, y, -w + 0.75, w - 0.75, y + 1, w - 0.75, "marmolA", 0.2 + i * 0.2)
            for a in (-1, 1):
                for b in (-1, 1):
                    L.B(a * (w - 1.5), y, b * (w - 1.5), a * (w + 0.5), y + 1.25, b * (w + 0.5), "oroA", 0.2 * i)
        L.B(-5.25, 25.5, -5.25, 5.25, 27, 5.25, "marmolA", 0.6), L.B(-4.25, 27, -4.25, 2.5, 28, 4.25, "marmolA", 0.2)
        L.Q(2.5, 26.25, -6, 6, 28, 1), L.Q(-6, 26, 2.5, -3, 28, 6)
    else:
        for x0, z0, x1, z1, y in ((-4, -4, -2, -1, 11.5), (-2, -4, 0.5, -1.5, 11), (0.5, -4, 2, -1.5, 10.5), (2, -4, 4, 0, 10), (2, 0, 4, 2, 11), (0.5, 2, 4, 4, 12.25), (-1.5, 2, 0.5, 4, 13), (-4, 1, -1.5, 4, 12.5), (-1.5, -1.5, 2, 2, 11.75)):
            L.Q(x0, y, z0, x1, 15, z1)
    tufos(L, r, -4.5, 4, -4.75, 6)
    marmol(L, (10, 14), (30, 40), grietas=2, mug=6)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=MAR + ("oroA", "nocheA"))
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        a, b = ab(P)
        F = P.mats(*MAR) & (b > 3) & (b < tope)
        P.tono(F & (np.floor((a + 8) * 4).astype(int) % 6 == 0), -1.4), P.tono(F & (np.floor((a + 8) * 4).astype(int) % 6 == 1), 0.7)
        s = {"frente": -1, "der": 0, "atras": 1, "izq": 2}[lado]                               # la cinta sigue de una cara a la otra
        q = b - 3.2 - (a * (-1 if lado in ("frente", "der") else 1) + 3.25) * 0.55 - (s + 1) * 6.5 * 0.55
        C_ = F & (np.mod(np.floor(q * 4) / 4, 14.3) < 1.0)
        P.tono(dilata(C_) & ~C_ & F, -1.4), P.mat(C_, "oroA", np.where(np.mod(q, 14.3) > 0.5, 0.7, -0.6).astype(np.float32))
        for y in ((8.5, 15) if not rota else (8.5,)):
            for k in (-1, 0, 1):
                P.mat(P.rect(k * 7 - 1, y * 4 - 1, k * 7 + 1, y * 4 + 1) & P.mats("nocheA"), "oroA", 0.6)
        P.mat(cuadro(P, 0, 3.6, 12, 1, 2) & P.mats("marmolB"), "oroA", -0.6)
    L.sin_piso()
    return [P4(L), P4(G)] + cadena(ya - 1.2, 3.5 if not rota else 2.0, 925 + rota)


def cadena(y0, cuelga, sem):
    """La cadena que la sujetaba: baja de la argolla hacia el centro (−Z), se arrastra y ahí se rompió."""
    E = []
    for q in (0, 1):                                                                        # dos eslabones: de frente y de canto
        L = Zs(2.5, 3.5, 2.5, sem + 10 * q, k=1, bajo=1.75, m=0.5)
        if q == 0:
            L.B(-0.85, -1.4, -0.3, 0.85, 1.4, 0.3, "aceroA", 0.2), L.Q(-0.35, -0.75, -1, 0.35, 0.75, 1)
        else:
            L.B(-0.3, -1.4, -0.85, 0.3, 1.4, 0.85, "aceroA", -0.5), L.Q(-1, -0.75, -0.35, 1, 0.75, 0.35)
        manchas(L, "oxidoA", ("aceroA",), 0.4, 4, lados=TODO5)
        ND.filos(L, CUATRO, 1.0, 1.1, 1.1, mats=("aceroA", "oxidoA"))
        E.append(L)
    P, n = [], 200
    for i in range(n + 1):
        t = i / n
        P.append((0.0, y0 + (0.45 - y0) * t - cuelga * 4 * t * (1 - t) * (1 - t * 0.5), -5.0 - 25.5 * t))
    P = [(x, max(0.45, y), z) for x, y, z in P] + [(0.9 * math.sin(i / 9), 0.45, -30.5 - i * 0.12) for i in range(1, 42)]
    sale, falta, i = [], 0.0, 0
    for k in range(1, len(P)):
        a, b = np.array(P[k - 1]), np.array(P[k])
        falta -= float(np.linalg.norm(b - a))
        if falta <= 0:
            d = b - a
            if b[1] <= 0.46:                                                                # tirada en el piso, cada eslabón se acuesta para un lado
                sale.append(en_(E[i % 2], (float(b[0]), 0.45 if i % 2 else 0.35, float(b[2])), (-90.0, 0.0, 0.0) if i % 2 == 0 else (-90.0, 0.0, 14.0 * (1 if i % 4 == 1 else -1))))
            else:
                sale.append(en_(E[i % 2], tuple(float(v) for v in b), (math.degrees(math.atan2(d[2], d[1])) + 180.0, 0.0, 0.0)))
            i, falta = i + 1, 2.05
    return sale


def pluma_oro(sem, largo, en, giro, w=1.5, d=0.75, k=1):
    """Una pluma-hoja de sus alas: oro, con el nervio claro y la punta en escalones."""
    L = Zs(w, largo, d, sem, k=k, m=0.5)
    L.B(-w / 2, 0, -d / 2, w / 2, largo - 2, d / 2, "oroA")
    L.B(-w / 2 + 0.25, largo - 2, -d / 2, w / 2 - 0.25, largo - 1, d / 2, "oroA", 0.4), L.B(-0.25, largo - 1, -d / 2, 0.25, largo, d / 2, "oroA", 1.0)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = ab(P)
        P.tono(np.abs(a) < 0.25, 1.6), P.tono((np.abs(a) > w / 2 - 0.25) & (np.floor(b * 4) % 5 < 2), -1.8), P.tono((np.abs(a) < 0.5) & (np.abs(a) > 0.25), -0.8)
    return en_(L, en, giro)


def puerta():
    """La puerta de regreso: dos pilares con una espada en relieve, arco de medio punto y, en la clave, el ojo de Alba entre dos alas. 32 × 33 × 10. Hueco libre: 16.6 × 21."""
    L = Zs(33, 34, 11, 931, k=1)
    r, G = L.r, L.gemelo(0.24)
    for s in (-1, 1):
        L.B(s * 8.25, 0, -4, s * 15, 2, 4, "marmolB", -0.2), L.B(s * 8.25, 2, -3.75, s * 14.75, 2.5, 3.75, "oroA", -0.3)
        L.B(s * 8.5, 2.5, -3.25, s * 14.25, 21.5, 3.25, "marmolA")
        L.B(s * 9, 2.5, -3.75, s * 9.75, 21.5, 0, "marmolA", 0.5), L.B(s * 13, 2.5, -3.75, s * 13.75, 21.5, 0, "marmolA", 0.5)          # molduras
        L.B(s * 8.25, 20.5, -4, s * 15, 21.25, 4, "oroA"), L.B(s * 8.25, 21.25, -4.25, s * 15.25, 22.25, 4.25, "marmolA", 0.8)
        x = 11.375 * s                                                                      # la espada del relieve: punta abajo, alas hacia arriba
        for i, w in enumerate((0.25, 0.5, 0.75)):
            L.B(x - w, 4 + i * 0.5, -4, x + w, 4.5 + i * 0.5, -3.25, "marmolA", 1.2)
        L.B(x - 1, 5.5, -4, x + 1, 13, -3.25, "marmolA", 1.2)
        for i in range(5):
            L.B(x - 1 - i * 0.375, 13 + i * 0.5, -4.25, x + 1 + i * 0.375, 13.75 + i * 0.5, -3.25, "oroA", 0.3)
        L.B(x - 0.75, 14.25, -4.5, x + 0.75, 15.25, -3.25, "nocheA"), L.Q(x - 1.5, 15.25, -5, x - 0.5, 16.5, -4), L.Q(x + 0.5, 15.25, -5, x + 1.5, 16.5, -4)
        L.B(x - 0.5, 15.25, -4, x + 0.5, 17.75, -3.25, "nocheA", 0.4), L.B(x - 0.75, 17.75, -4.25, x + 0.75, 19, -3.25, "oroA", 0.6)
    # el arco
    L.B(-9, 12.5, -2.75, 9, 22, 2.75, "marmolA", 0.1)
    y = 12.5
    while y < 21:
        w = round(math.sqrt(max(0, 8.4 ** 2 - (y + 0.25 - 12.5) ** 2)) * 4) / 4
        L.Q(-w, y, -5, w, y + 0.5, 5)
        y += 0.5
    L.B(-8.4, 0, -5, 8.4, 12.5, 5, None)
    # el dintel, con el ojo entre alas
    L.B(-15, 22.25, -3.5, 15, 27, 3.5, "marmolA"), L.B(-15.75, 27, -4.25, 15.75, 28, 4.25, "marmolA", 0.8), L.B(-15.5, 26.5, -4, 15.5, 27, 4, "oroA", -0.2)
    L.B(-4.5, 20.75, -4.75, 4.5, 28.5, -3, "marmolA", 0.6), L.B(-3, 28.5, -4.25, 3, 29.5, 0, "marmolA", 0.7)
    for x0, x1, h in ((-15, -12.5, 1.5), (-11.5, -9.5, 0.75), (9.5, 11, 1)):                  # la crestería, a pedazos
        L.B(x0, 28, -2.5, x1, 28 + h, 2.5, "marmolA", 0.4)
    for c in ((11, 26.25, -6, 17, 34, 6), (13.25, 24.75, -6, 17, 27, 6), (-17, 27.25, -6, -15, 29, 6), (12.75, 21.5, 1, 17, 25, 6), (-15.5, 0, 2.5, -13.75, 6, 6)):
        L.Q(*c)
    for s in (-1, 1):                                                                       # estandartes largos, rasgados
        x0, x1 = (-16, -14.25) if s < 0 else (14.25, 16)
        L.B(x0, 6 if s < 0 else 9, -2, x1, 20.5, 2, None), L.B(x0 if s < 0 else x0, 6 if s < 0 else 9, -1.75, (x0 + 0.5) if s < 0 else x0 + 0.5, 20.5, 1.75, None)
    tufos(L, r, -15, -8.5, -4.25, 6), tufos(L, r, 8.5, 15, -4.25, 5)
    marmol(L, (9, 13), (16, 28), grietas=4, mug=6)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=MAR + ("oroA", "nocheA"))
    P = L.piel("frente")
    a, b = ab(P)
    ojo_alba(P, G, 0, 24.75, 4.25, 2.75)
    d = np.hypot(a, b - 12.5)                                                                # dovelas del arco
    D_ = (b > 12.5) & (d > 8.4) & (d < 10.4) & (P.d >= L.cz - 11) & P.mats(*MAR) & (np.abs(a) < 9)
    q = np.floor(np.arctan2(b - 12.5, a) / math.pi * 15)
    P.tono(D_, 0.6), P.tono(D_ & orillas(q)[1], -2.2), P.mat((np.abs(d - 10.2) < 0.2) & (b > 12.5) & P.mats(*MAR) & (np.abs(a) < 9), "oroA", 0.2)
    for s in (-1, 1):
        x = 11.375 * s
        P.tono((np.abs(a - x) < 0.14) & (b > 5.5) & (b < 13) & P.mats("marmolA"), -1.6)
        P.luz(G, P.rect(round(x * 4) - 1, 57, round(x * 4) + 1, 60) & P.mats("nocheA"), "rosaL", surco=0)
        P.mat((np.abs(np.abs(a - x) - 2.05) < 0.14) & (b > 3.25) & (b < 19.5) & P.mats(*MAR), "oroA", -0.2)
        P.tono((np.floor(b * 4) % 6 == 0) & (np.abs(a - x) < 0.5) & (b > 15.25) & (b < 17.75) & P.mats("nocheA"), -1.4)
    P.mat((np.abs(b - 22.9) < 0.14) & (np.abs(a) > 4.5) & P.mats("marmolA"), "oroA", 0.0)
    L.sin_piso()
    sale = [P4(L), P4(G)]
    for s in (-1, 1):
        for i, (g, l) in enumerate(((4, 11.5), (17, 12.5), (31, 12), (46, 10.5), (62, 8.5))):
            sale.append(pluma_oro(935 + i, l, (s * 3.4, 24.6 + i * 0.25, -4.25 - 0.12 * (i % 2)), (0, 0, s * (g - 90))))
    return sale


# ═════════════ LOS QUE LO INTENTARON ═════════════
def caballero(rota=False):
    """Caballero de piedra arrodillado ante la espada, con la suya clavada enfrente. La luz del alba lo volvió mármol: le quedan grietas rosas. 7.5 × 11.5 × 7.
    `rota`: ya sin yelmo (rodó a sus pies) y con la capa hecha jirones."""
    L = Zs(9, 13, 9, 941 + rota, k=1)
    r, G = L.r, L.gemelo(0.24)
    M = "marmolA"
    L.B(-3.75, 0, -3.75, 3.75, 1, 3.5, "marmolB", -0.2), L.B(-3.5, 1, -3.5, 3.5, 1.5, 3.25, M, 0.6)
    # la rodilla en tierra (lado −x) y la otra pierna al frente
    L.B(-2.5, 1.5, -0.5, -0.75, 3, 3, M, -0.3), L.B(-2.75, 1.5, -1.25, -0.5, 3.25, 0, M, 0.4), L.B(-2.5, 3, -0.75, -0.75, 4.5, 1.25, M)
    L.B(0.75, 1.5, -2.75, 2.5, 2.25, -0.25, M, 0.2), L.B(0.9, 2.25, -2, 2.4, 4.25, -0.5, M, 0.1), L.B(0.6, 4, -2.5, 2.65, 5.25, -1, M, 0.7), L.B(0.75, 4, -1.5, 2.5, 5.25, 1.25, M)
    # faldar, talle, peto
    L.B(-2.75, 4, -1, 2.75, 5.25, 1.75, M, -0.2), L.B(-2.9, 4.75, -1.15, 2.9, 5.25, 1.9, "oroA", -0.2)
    L.B(-2, 5.25, -1, 2, 6.5, 1.25, M, -0.2), L.B(-2.5, 6.25, -1.5, 2.5, 8.75, 1.25, M, 0.3), L.B(-1, 6.75, -1.9, 1, 8.25, -1.5, M, 0.8)
    for s in (-1, 1):                                                                       # hombreras, brazos
        if rota and s > 0:
            L.B(s * 2.25, 7.5, -1, s * 3, 8.75, 0.75, M, -0.6)
            continue
        L.B(s * 2.25, 7.75, -1.75, s * 4.25, 9.25, 1.25, M, 0.7), L.B(s * 2.5, 7.25, -1.5, s * 4.4, 7.75, 1, "oroA", 0.1), L.B(s * 2.75, 9.25, -1, s * 3.75, 9.75, 0.5, M, 1.0)
        L.B(s * 2.6, 5.75, -1.75, s * 3.85, 7.25, 0.25, M, 0), L.B(s * 2.25, 5.5, -2.5, s * 3.5, 6.75, -1.25, M, 0.4), L.B(s * 1.25, 5.75, -3.25, s * 2.5, 6.9, -2, M, 0.2), L.B(s * 0.5, 6, -3.6, s * 1.5, 7, -2.6, M, 0.5)
    L.B(-1, 6, -3.75, 1, 7.1, -2.75, M, 0.6)                                                # las manos sobre el pomo
    # su espada: guarda de alas caídas
    L.B(-0.6, 1.5, -3.5, 0.6, 5.25, -3, "aceroA", 0.4), L.B(-0.35, 5.25, -3.6, 0.35, 6, -2.9, "cueroA"), L.B(-0.6, 7.1, -3.6, 0.6, 7.75, -2.85, "oroA", 0.5)
    for i in range(5):                                                                      # guarda de alas: delgada y hacia arriba
        for s in (-1, 1):
            L.B(s * (i * 0.5), 4.75 + i * 0.25, -3.65, s * (0.5 + i * 0.5), 5.25 + i * 0.3, -2.9, "oroA", 0.2 + 0.3 * (i % 2))
    if rota:
        L.Q(-1, 1, -4, 1, 2.75, -2.6), L.B(-1.75, 1.5, -3.4, -0.5, 1.9, -2.9, "aceroA", 0)     # la hoja se partió
        L.B(-1, 8.75, -0.9, 1, 9.25, 0.9, M, -1.2)
        L.B(1.5, 0.75, -4.25, 3.75, 2.75, -2.25, M, 0.4), L.Q(2, 1.25, -4.5, 3.25, 1.75, -4), L.B(2.4, 2.75, -4, 2.9, 3.25, -2.25, "oroA", 0.4)       # el yelmo
    else:                                                                                   # yelmo inclinado: visera en V y dos alitas
        L.B(-1.1, 8.75, -1.1, 1.1, 9.25, 1, M, -0.8), L.B(-1.6, 9.25, -2.1, 1.6, 11.5, 1.1, M, 0.4), L.B(-1.1, 11.5, -1.6, 1.1, 12, 0.6, M, 0.8)
        L.B(-1.1, 9.0, -2.4, 1.1, 10, -1.6, M, 0.2), L.B(-0.4, 8.75, -2.6, 0.4, 9.75, -2, M, 0.7)
        L.B(-0.35, 11, -2.3, 0.35, 12.5, 1.5, "oroA", 0.4)
        for s in (-1, 1):
            for i, (y0, y1, z) in enumerate(((10, 12.75, 0.1), (10.25, 12, 0.75), (10.5, 11.25, 1.4))):
                L.B(s * 1.6, y0, z - 0.4, s * 2, y1, z + 0.25, "oroA", 0.3 - 0.3 * i)
    # la capa
    pasos = ((8.75, 2.5, 1.25), (7, 2.9, 1.6), (5, 3.2, 1.9), (3, 3.4, 2.3), (1.5, 3.6, 2.8))
    for (y1, w, z), (y0, _, _) in zip(pasos, pasos[1:]):
        L.B(-w, y0, z, w, y1, z + 0.75, "telaA" if rota else M, -0.2 if rota else -0.4)
    if rota:
        for x, y in ((-3.5, 3), (-2, 2.25), (0, 3.5), (1.5, 2.5), (2.75, 4)):
            L.Q(x, 1.5, 1, x + 0.75, y, 4)
    L.Q(2.75, 0, 2.5, 4, 1.5, 4), L.Q(-4, 1, -4, -3.25, 2, -3)
    tufos(L, r, -3.75, 1, -4, 4), tufos(L, r, 2, 3.5, -4.25, 2)
    marmol(L, (30, 40), (40, 60), grietas=2, mug=0, tapa=False)
    manchas(L, "marmolB", ("marmolA",), 0.16, 9, lados=CUATRO)
    ND.filos(L, CUATRO, 0.9, 1.1, 1.0, mats=MAR + ("oroA", "aceroA", "telaA"))
    P = L.piel("frente")
    a, b = ab(P)
    if not rota:                                                                            # visera en V, con un hilo de luz
        v = (np.abs(b - 10.55 - np.abs(a) * 0.3) < 0.26) & (np.abs(a) < 1.35) & (np.abs(a) > 0.12) & P.mats(M) & (P.d > 0)
        P.tono(dilata(v) & ~v & P.mats(M), -2.0), P.mat(v, "nocheA", -2.0)
        P.luz(G, v & (np.abs(a) > 0.4) & (np.abs(a) < 1.1), "rosaL", surco=0)
    pecho = (P.d == L.cz - 6) & (b > 6.25) & (b < 8.75) & P.mats(M)
    for pts in (((-2.4, 8.4), (-1.9, 7.9), (-2.1, 7.3), (-1.4, 6.8)), ((2.4, 8.0), (1.8, 7.7), (1.9, 7.1), (1.3, 6.6))):          # una grieta encendida de cada lado del pecho
        Q = np.zeros(P.n, bool)
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for t in np.linspace(0, 1, 12):
                Q |= (np.abs(a - (x0 + (x1 - x0) * t)) < 0.13) & (np.abs(b - (y0 + (y1 - y0) * t)) < 0.13)
        P.tono(dilata(Q) & ~Q & pecho, -1.2), P.luz(G, Q & pecho, "rosaL", surco=0)
    P.mat(cuadro(P, 0, 2.5, 12, 1, 2) & P.mats("marmolB"), "oroA", -0.2)
    P.tono((np.abs(a) < 0.14) & P.mats("aceroA"), -1.6)
    Q = L.piel("atras")
    a, b = ab(Q)
    Q.tono((np.floor(a * 1.6) % 2 == 0) & (Q.d > L.cz + 5) & (b > 1.5), -0.9)
    L.sin_piso()
    return [P4(L), P4(G)]


# ═════════════ LAS ESPADAS ═════════════
def desgaste(L, r, mats=("aceroA",), lleno=0.34):
    manchas(L, "oxidoA", mats, lleno, 7, lados=TODO5)
    ND.filos(L, CUATRO, 1.0, 1.1, 1.1, mats=mats + ("oxidoA", "oroA", "cueroA"))


def monton(sem, rad=3.0, n=7, h=1.25):
    """Losas levantadas alrededor de donde entró la hoja. Va aparte: la espada se ladea y él no."""
    L = Zs(9, h + 0.5, 9, sem, k=1, bajo=1)
    r = L.r
    for i in range(n):
        a = 2 * math.pi * (i + r.uniform(-0.3, 0.3)) / n
        d = rad * r.uniform(0.45, 0.85)
        w, q, y = r.uniform(0.6, 1.3), r.uniform(0.6, 1.2), max(0.5, h * r.uniform(0.5, 1.1))
        x, z = math.cos(a) * d, math.sin(a) * d
        L.B(x - w, -1, z - q, x + w, round(y * 4) / 4, z + q, "marmolA" if r.random() < 0.7 else "marmolB", float(r.uniform(-0.5, 0.7)))
    negra(L, (20, 30), (20, 30), grietas=0, mug=0, tapa=False, mats=MAR, var=VAR_M)
    ND.filos(L, TODO5, 0.9, 1.0, 1.0, mats=MAR)
    L.sin_piso()
    return P4(L)


LADEO = {"A": 12.0, "B": 6.0, "D": -14.0, "E": 10.0}                                            # grados; los mismos de EscenarioAlba.luau (la C ya es curva)


def cinta(L, x, y, z, l, s=1, mat="telaA"):
    """Listón amarrado que cuelga y se va de lado."""
    for i in range(l):
        L.B(x + s * i * 0.25, y - (i + 1) * 0.75, z, x + s * i * 0.25 + (1.0 if i % 3 else 1.25), y - i * 0.75, z + 0.25, mat, 0.8 - 0.5 * (i % 3))


def espadon_a():
    """Mandoble con guarda de alas: las alas van hacia arriba, como las de ella."""
    L = Zs(12, 22, 8, 951, k=1, bajo=1)
    r, G = L.r, L.gemelo(0.24)
    L.B(-1.75, -1, -0.5, 1.75, 13, 0.5, "aceroA"), L.B(-1.25, -1, -0.65, 1.25, 12.5, 0.65, "aceroA", 0.5)
    for i in range(6):
        for s in (-1, 1):
            L.B(s * (0.5 + i * 0.75), 12.75 + i * 0.6, -0.9, s * (1.5 + i * 0.75), 14.25 + i * 0.9, 0.9, "oroA", 0.2 + 0.3 * (i % 2))
    L.B(-1.25, 12.25, -1.1, 1.25, 14.25, 1.1, "oroA", 0.5)
    L.B(-0.6, 14.25, -0.6, 0.6, 18.5, 0.6, "cueroA"), L.B(-0.9, 18.5, -0.9, 0.9, 20, 0.9, "oroA"), L.B(-0.5, 20, -0.5, 0.5, 20.75, 0.5, "oroA", 0.8)
    for y, x, w in ((9.5, -2, 0.5), (4.5, 1.25, 0.75), (6.75, -2, 0.75), (2, 1.5, 0.5)):
        L.Q(x, y, -1, x + w, y + 0.75, 1)
    L.B(-1, 15.5, -0.9, 1, 16.75, 0.9, "telaA", 0.4), cinta(L, 0.5, 16.5, -1, 9)
    desgaste(L, r)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = ab(P)
        P.mat((np.abs(a) < 0.5) & (b < 12) & (b > 1) & P.mats("aceroA", "oxidoA"), "nocheA", -0.8)
        for y, t in ((10, 2), (7.5, 0), (5, 4)):
            D = P.pon(SIGNOS[t], 0, y * 4) & P.mats("nocheA")
            if y == 10:
                P.luz(G, D, "rosaL", surco=0)
            else:
                P.mat(D, "marmolB", -1.0)
        P.tono((np.floor(b * 4) % 4 == 0) & P.mats("cueroA"), -1.5)
    L.sin_piso()
    return [en_(L, (0, 0, 0), (0, 0, LADEO["A"])), en_(G, (0, 0, 0), (0, 0, LADEO["A"])), monton(1051)]


def espadon_b():
    """El mandoble que se partió: queda un colmillo de hoja y, tirada al lado, la otra mitad."""
    L = Zs(20, 12, 13, 952, k=1, bajo=1)
    r = L.r
    L.B(-2.5, -1, -0.5, 2.5, 7.5, 0.5, "aceroA"), L.B(-1.75, -1, -0.7, 1.75, 7, 0.7, "aceroA", 0.5)
    for x0, x1, y in ((-2.5, -1.5, 10.75), (-1.5, -0.5, 9.5), (-0.5, 0.75, 9), (0.75, 1.75, 8)):
        L.B(x0, 7, -0.5, x1, y, 0.5, "aceroA", 0.2)
    desgaste(L, r, lleno=0.44)
    T = Zs(10, 1.5, 7, 959, k=1)                                                            # la otra mitad, acostada hacia −x
    T.B(-4.5, 0, -1.5, 2, 1, 1.5, "aceroA", 0.2), T.B(2, 0, -1, 2.75, 1, 0.5, "aceroA", 0.2), T.B(-4.5, 0, -0.75, 1.5, 1.15, 0.75, "aceroA", 0.7)
    desgaste(T, r, lleno=0.44)
    T.sin_piso()
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = ab(P)
        P.tono((np.abs(np.abs(a) - 0.75) < 0.13) & (b > 1) & (b < 8) & P.mats("aceroA", "oxidoA"), -1.6)
    L.sin_piso()
    E = Zs(10, 1.5, 9, 953, k=1)                                                            # su empuñadura, un poco girada
    E.B(-1, 0, -3.5, 1, 1.25, 3.5, "oroA"), E.B(-1.5, 0, -4.25, -0.25, 1, -3, "oroA", 0.4), E.B(-1.5, 0, 3, -0.25, 1, 4.25, "oroA", 0.4)
    E.B(-4.5, 0.25, -0.5, -1, 1.25, 0.5, "cueroA"), E.B(-5, 0, -0.75, -4, 1.5, 0.75, "oroA", 0.6), E.B(1, 0.25, -1.5, 1.5, 1, 1.5, "aceroA")
    E.B(-3, 0.25, -0.6, -2, 1.4, 0.6, "telaA", 0.4), E.B(-2.75, 0, -3, -2.25, 0.25, -0.5, "telaA", 0)
    desgaste(E, r)
    E.sin_piso()
    return [en_(L, (0, 0, 0), (0, 0, LADEO["B"])), en_(T, (-5, 0, 4.4)), en_(E, (-11, 0, 4.4), (0, 9, 0)), monton(1052, 3.4, 8, 1.5)]


def espadon_c():
    """Alfanje: la hoja curva, ancha hacia la punta, con guarda de disco y borla."""
    largo, f = curva([(0, -1.5), (0.4, 3), (1.9, 8), (4.6, 12.5), (6.4, 14.4)])
    L = Zs(6, largo, 2, 954, k=1, m=0.5)
    r, G = L.r, L.gemelo(0.24)
    n = int(largo * 2)
    for i in range(n):
        t = i / n
        w = 1.9 - 0.75 * t
        L.B(-w - 0.2, i * 0.5, -0.4, w * 0.75, i * 0.5 + 0.5, 0.4, "aceroA", 0.1), L.B(w * 0.75, i * 0.5, -0.25, w * 0.75 + 0.5, i * 0.5 + 0.5, 0.25, "aceroA", 1.4)
    for y, x in ((4, -2.5), (9.5, 1), (12, -1.75)):
        L.Q(x, y, -1, x + 0.6, y + 0.75, 1)
    desgaste(L, r, lleno=0.3)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = ab(P)
        P.mat((np.abs(a + 0.7) < 0.2) & (b > 3) & (b < largo - 2) & P.mats("aceroA", "oxidoA"), "nocheA", -0.6)
    luces = luces_de(por_curva(L, f, 1.25))
    H = Zs(6, 9, 6, 956, k=1, m=0.5)                                                        # guarda de disco, puño y argolla
    H.B(-1.5, 0, -1.5, 1.5, 0.75, 1.5, "oroA"), H.B(-2, 0, -1, 2, 0.75, 1, "oroA", 0.3), H.B(-1, 0, -2, 1, 0.75, 2, "oroA", 0.3)
    H.B(-0.6, 0.75, -0.6, 0.6, 5, 0.6, "cueroA"), H.B(-0.9, 5, -0.6, 0.9, 5.5, 0.6, "oroA", 0.4)
    H.B(-0.9, 5.5, -0.4, -0.4, 7, 0.4, "oroA"), H.B(0.4, 5.5, -0.4, 0.9, 7, 0.4, "oroA"), H.B(-0.9, 6.75, -0.4, 0.9, 7.25, 0.4, "oroA", 0.6)
    H.B(-0.35, 5, -1.1, 0.35, 5.75, -0.6, "telaA", 0.6), H.B(-0.5, 1.5, -1.35, 0.5, 5.25, -0.85, "telaA", 0), H.B(-0.75, 1, -1.5, 0.75, 2, -0.75, "telaA", -0.6)
    ND.filos(H, CUATRO, 1.0, 1.1, 1.1, mats=("oroA", "cueroA", "telaA"))
    P = H.piel("atras")
    P.tono((np.floor(ab(P)[1] * 4) % 4 == 0) & P.mats("cueroA"), -1.5)
    return [P4(L), P4(luces), monton(1053, 2.8, 7, 1.0), en_(H, (6.4, 14.2, 0), (0, 0, -46))]


def espadon_d():
    """Flamígera: hoja en ondas, casi toda óxido, con gavilanes que suben como cuernos."""
    L = Zs(9, 21, 8, 957, k=1, bajo=1)
    r = L.r
    y = -1.0
    while y < 13:
        dx = round(math.sin(y * 1.7) * 0.42 * 4) / 4
        w = 1.75 - max(0.0, y) * 0.03
        L.B(dx - w, y, -0.4, dx + w, y + 0.5, 0.4, "aceroA", 0.1), L.B(-0.5, y, -0.55, 0.5, y + 0.5, 0.55, "aceroA", 0.7)
        y += 0.5
    for i, (x, h) in enumerate(((0.75, 0), (1.75, 0.25), (2.5, 1), (3, 2.25))):
        for s in (-1, 1):
            if s > 0 and i == 3:
                continue                                                                    # a uno se le cayó la punta
            L.B(s * (x - 0.75), 13 + h, -0.7, s * (x + 0.25), 14.25 + h * 1.1, 0.7, "oxidoA", 0.4)
    L.B(-0.9, 12.75, -0.9, 0.9, 14.25, 0.9, "aceroA", 0.4), L.B(-0.5, 14.25, -0.5, 0.5, 17.75, 0.5, "cueroA"), L.B(-0.9, 17.75, -0.9, 0.9, 19.25, 0.9, "aceroA", 0.2)
    desgaste(L, r, lleno=0.62)
    for lado in CUATRO:
        P = L.piel(lado)
        P.tono((np.floor(ab(P)[1] * 4) % 4 == 0) & P.mats("cueroA"), -1.5)
    L.sin_piso()
    return [en_(L, (0, 0, 0), (0, 0, LADEO["D"])), monton(1054, 2.8, 6, 1.0)]


def espadon_e():
    """Cuchilla de verdugo, sin punta: hoja ancha con tres agujeros y una cadena enredada."""
    L = Zs(11, 20, 8, 958, k=1, bajo=1)
    r = L.r
    L.B(-2.5, -1, -0.5, 2.5, 12.5, 0.5, "aceroA"), L.B(2.5, 0, -0.25, 3, 11.75, 0.25, "aceroA", 1.4), L.B(-2.5, 11.5, -0.75, 1.5, 12.75, 0.75, "aceroA", -0.4)
    for y in (4, 6.75, 9.5):
        L.Q(-1.75, y, -1, -0.5, y + 1.25, 1)
    for y in (2.5, 5.75, 8.5):
        L.Q(2.5, y, -1, 3, y + 0.75, 1)
    L.B(-2, 12.75, -0.6, -0.75, 17, 0.6, "cueroA"), L.B(-2.4, 17, -0.6, -0.35, 17.5, 0.6, "aceroA")
    L.B(-2.4, 17.5, -0.4, -1.9, 19, 0.4, "aceroA"), L.B(-0.85, 17.5, -0.4, -0.35, 19, 0.4, "aceroA"), L.B(-2.4, 18.75, -0.4, -0.35, 19.25, 0.4, "aceroA", 0.5)
    for i in range(8):                                                                      # la cadena cruza la hoja en diagonal
        x, y = -2.6 + i * 0.75, 9.25 - i * 0.7
        for z in (-0.95, 0.5):
            L.B(x, y, z, x + 0.9, y + (0.9 if i % 2 else 0.5), z + 0.45, "oxidoA", 0.6 if i % 2 else -0.4)
    desgaste(L, r, lleno=0.36)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        P.tono((np.floor(ab(P)[1] * 4) % 4 == 0) & P.mats("cueroA"), -1.5)
    L.sin_piso()
    return [en_(L, (0, 0, 0), (0, 0, LADEO["E"])), monton(1055, 3.4, 8, 1.25)]


def ofrenda(cual):
    """Lo que dejaron al pie: armas chicas, un yelmo, un escudo, veladoras y flores."""
    L = Zs(9, 9, 9, 961 + cual, k=1)
    r, G = L.r, L.gemelo(0.24)
    if cual == 0:                                                                           # escudo con sol recargado en una losa, y un yelmo
        L.B(-2.75, 0, 0, 1.5, 1.25, 2.5, "marmolB"), L.B(-2, 1.25, 0.5, 1, 4.5, 1.75, "marmolA", 0.2), L.B(-1.5, 4.5, 0.75, 0.25, 5.25, 1.5, "marmolA", 0.5)
        x, y, _ = L.xyz(0.25)
        d = np.hypot(x + 0.5, y - 2.5)
        z = np.broadcast_to((np.arange(L.m.shape[2]) - L.cz)[None, None, :], L.m.shape)
        L.forma(np.broadcast_to(d < 2.4, L.m.shape) & (z >= -2) & (z < 1), "nocheA", 0), L.forma(np.broadcast_to((d < 2.4) & (d > 1.9), L.m.shape) & (z >= -3) & (z < 1), "oroA", 0.2)
        L.B(-1.25, 2.0, -0.9, 0.25, 3.0, -0.5, "oroA", 0.6)
        L.B(1.75, 0, -2.25, 3.75, 2, -0.25, "aceroA", 0.2), L.B(2.25, 2, -1.75, 3.25, 2.5, -0.5, "aceroA", 0.6), L.Q(2, 0.5, -2.5, 3.5, 1, -2), L.B(2.5, 2, -2, 3, 3, 0.25, "telaA", 0.4)
    elif cual == 1:                                                                         # dos sables cruzados en equis y veladoras
        L.B(-2, 0, 0.5, 2, 1, 2.5, "marmolB")
    else:                                                                                   # pica con banderín y hacha tirada
        L.B(-1.25, 0, 0, 1.25, 1, 2, "marmolB"), L.B(-0.75, 0.75, 0.25, 0.75, 2, 1.5, "marmolA", 0.4)
    marmol(L, (20, 30), (20, 30), grietas=1, mug=0, tapa=False)
    sale = []
    if cual == 0:
        P = L.piel("frente")
        a, b = ab(P)
        d = np.hypot(a + 0.5, b - 2.5)
        for k, t in ((0.0, 0.6), (0.75, -0.6)):
            P.mat((np.abs(b - 2.3 + k - np.abs(a + 0.5) * 0.62) < 0.26) & (np.abs(a + 0.5) > 0.5) & (d < 1.85) & P.mats("nocheA"), "oroA", t)
        P.luz(G, (np.abs(a + 0.5) < 0.4) & (np.abs(b - 2.5) < 0.4), "rosaL", surco=-1.4)
    elif cual == 1:
        for s in (-1, 1):
            E = Zs(3.5, 9, 1.5, 964 + s, k=1, m=0.5)
            E.B(-0.5, 0, -0.25, 0.5, 5.5, 0.25, "aceroA", 0.2), E.B(-1.25, 5.5, -0.5, 0.9, 6, 0.5, "oroA"), E.B(-1.5, 5.75, -0.4, -0.9, 7, 0.4, "oroA", 0.4)
            E.B(-0.35, 6, -0.35, 0.35, 8, 0.35, "cueroA"), E.B(-0.6, 8, -0.5, 0.6, 8.75, 0.5, "oroA", 0.5)
            desgaste(E, r, lleno=0.4)
            sale.append(en_(E, (s * 1.9, -0.25, 0.4 * s + 0.2), (0, 0, s * 27)))
    else:
        E = Zs(6, 12, 1.5, 966, k=1, m=0.5)
        E.B(-0.3, 0, -0.3, 0.3, 9, 0.3, "cueroA"), E.B(-0.6, 9, -0.35, 0.6, 9.5, 0.35, "oroA"), E.B(-0.6, 9.5, -0.25, 0.6, 10.5, 0.25, "aceroA", 0.6), E.B(-0.25, 10.5, -0.25, 0.25, 11.5, 0.25, "aceroA", 1)
        for i in range(5):
            E.B(0.3 + i * 0.75, 6 + i * 0.35, -0.12, 1.05 + i * 0.75, 8.75 - i * 0.3, 0.13, "telaA", 0.6 - 0.5 * (i % 2))
        ND.filos(E, CUATRO, 1.0, 1.1, 1.1, mats=("oroA", "cueroA", "telaA", "aceroA"))
        sale.append(en_(E, (0.4, 0, 0.6), (0, 0, -11)))
        H = Zs(8, 1.5, 5, 967, k=1, m=0.5)
        H.B(-3.5, 0, -0.35, 3, 0.75, 0.35, "cueroA"), H.B(1.25, 0, -2, 2.75, 0.75, 1, "aceroA"), H.B(0.75, 0, -2.25, 3.25, 0.5, -1.5, "aceroA", 1.0), H.B(-3.75, 0, -0.5, -3.25, 1, 0.5, "oroA")
        desgaste(H, r, lleno=0.5)
        H.sin_piso()
        sale.append(en_(H, (0.6, 0, -2.2), (0, 24, 0)))
    V = Zs(9, 3, 9, 969 + cual, k=1)
    for x, z, h in {0: ((-3.2, -1.2, 1.25), (-2.6, -2.2, 0.75)), 1: ((-3.2, -1, 1.75), (-2.4, -1.9, 1), (-3.4, -2.2, 0.75), (2.9, -1.4, 1.25)), 2: ((-2.4, -0.6, 1.25), (-3.1, -1.4, 0.75))}[cual]:
        L.B(x - 0.25, 0, z - 0.25, x + 0.5, h, z + 0.5, "marmolA", 1.2)                        # veladoras
        V.B(x, h, z, x + 0.25, h + 0.5, z + 0.25, "solL")
    tufos(L, r, -3.5, 3.5, -2.75, 4), tufos(L, r, -3, 3, 3, 4)
    ND.filos(L, CUATRO, 0.9, 1.0, 1.0, mats=MAR + ("oroA", "aceroA"))
    L.sin_piso()
    return [P4(L), P4(G), P4(V)] + sale


# ═════════════ LO QUE HAY EN EL CENTRO ═════════════
def zocalo():
    """El pedestal del que se arrancó: la piedra reventada, con el tajo donde estuvo la hoja y un aro de oro partido. Bajito (1.1): encima de él se pelea."""
    L = Zs(8, 2, 8, 971, k=1)
    r, G = L.r, L.gemelo(0.16)
    L.B(-2.5, 0, -2.5, 2.5, 0.75, 2.5, "marmolB", 0.2), L.B(-2.25, 0.75, -2.25, 2.25, 1, 2.25, "marmolA", 0.5)
    for a, b in ((-1, -1), (1, 1)):
        L.Q(a * 2, 0.25, b * 1.5, a * 3, 2, b * 3)
    L.Q(-0.5, 0.25, -1.5, 0.5, 2, 1.5)                                                        # el tajo de la hoja
    L.Q(-1.75, 0.5, 0.5, -0.5, 2, 1), L.Q(0.5, 0.5, -1, 1.5, 2, -0.5)
    for i in range(9):                                                                      # cascajo pegado
        an = 2 * math.pi * (i + r.uniform(-0.3, 0.3)) / 9
        d, w = r.uniform(2.6, 3.3), r.uniform(0.25, 0.6)
        x, z = math.sin(an) * d, math.cos(an) * d
        L.B(x - w, 0, z - w, x + w, 0.25 if i % 3 else 0.5, z + w, "marmolA" if i % 2 else "marmolB", float(r.uniform(-0.5, 0.6)))
    marmol(L, (12, 18), (12, 18), grietas=0, mug=0)
    ND.filos(L, TODO5, 0.9, 1.0, 1.0, mats=MAR)
    P = L.piel("arriba")
    a, b = ab(P)
    d = np.maximum(np.abs(a), np.abs(b))
    M = (d > 1.6) & (d < 2.0) & P.mats("marmolA") & (P.d < 8 * 4)
    P.mat(M & (ruidoso(P.n, 5, 9) > 0.35), "oroA", 0.6)
    H = (np.abs(a) < 0.5) & (np.abs(b) < 1.5)
    P.tono(dilata(H, 1) & ~H, -1.6)
    P.luz(G, H, "rosaL", surco=0)
    L.sin_piso()
    return [P4(L), P4(G)]


def cascote(cual):
    """Pedazo del reloj que saltó cuando ella se soltó: una esquina de losa con su oro, encajada de canto."""
    L = Zs(6, 4.5, 6, 973 + cual, k=1, bajo=1)
    r = L.r
    if cual == 0:
        L.B(-2, -1, -0.75, 1.75, 2.5, 0.25, "marmolA"), L.Q(0.75, 1.5, -2, 3, 5, 2), L.Q(-3, 2, -2, -1.25, 5, 2), L.B(-1.25, 2.5, -0.75, 0.25, 3, 0.25, "marmolA", 0.4)
        L.B(-2.25, -1, 0.5, 0.25, 0.75, 2, "marmolB"), L.B(1, -1, -2, 2.25, 0.5, -0.75, "marmolB", 0.4)
    else:
        L.B(-1.75, -1, -1.25, 1.75, 1.25, 1.25, "marmolB"), L.B(-1.25, 1.25, -1, 1.25, 1.75, 0.75, "marmolA", 0.5), L.Q(0.75, 0.75, 0.25, 3, 3, 3)
        L.B(-2.5, -1, 0.5, -1, 0.5, 2, "marmolA", 0.3), L.B(1.5, -1, -2, 2.5, 0.25, -0.5, "marmolA")
    marmol(L, (12, 18), (12, 18), grietas=1, mug=0)
    ND.filos(L, TODO5, 0.9, 1.0, 1.0, mats=MAR)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = ab(P)
        if cual == 0:
            q = b - a * 0.5
            P.mat((q > 0.6) & (q < 1.1) & P.mats("marmolA"), "oroA", 0.4), P.mat((q > 1.1) & P.mats("marmolA"), "nocheA", 0.0)
    L.sin_piso()
    return [en_(L, (0, 0, 0), (0, 0, 9 if cual == 0 else -6))]


# ═════════════ LO DE AFUERA ═════════════
def pluma_piedra(sem, largo, w=3.0, rota=0.0):
    """Pluma de las alas gigantes: una hoja de mármol con el filo de oro. `rota` = cuánto le falta (studs)."""
    L = Zs(w, largo, 1.5, sem, k=2, m=0.5)
    L.B(-w / 2, 0, -0.5, w / 2, largo - 3, 0.5, "marmolA")
    L.B(-w / 2 + 0.5, largo - 3, -0.5, w / 2, largo - 1.5, 0.5, "marmolA", 0.3), L.B(-w / 2 + 1, largo - 1.5, -0.5, w / 2 - 0.5, largo, 0.5, "marmolA", 0.6)
    if rota:
        L.Q(-w, largo - rota, -2, 0.5, largo + 1, 2), L.Q(0.5, largo - rota + 1.5, -2, w, largo + 1, 2)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = ab(P)
        P.tono(np.abs(a) < 0.3, 1.4), P.tono((np.floor(b * 2 + np.abs(a) * 2) % 5 == 0) & (np.abs(a) > 0.3), -1.3)
        P.mat((np.abs(a) > w / 2 - 0.5) & P.mats("marmolA") & (ruidoso(P.n, 7, sem) > 0.3), "oroA", 0.2)
    ND.filos(L, CUATRO, 0.8, 1.0, 1.0, mats=("marmolA", "oroA"))
    return L


def ala_gigante(espejo=False):
    """Ala colosal de mármol y oro, plantada en la orilla: entre las dos sale el sol. Se abre hacia +X. 30 × 35 × 6."""
    pts = [(-1.0, 0.0), (-1.0, 8.0), (0.5, 15.0), (4.0, 20.5), (9.0, 24.0)]
    largo, f = curva(pts)
    B = Zs(6, largo, 5, 981, k=2, m=0.5)                                                      # el brazo del ala
    n = int(largo)
    for i in range(n):
        w = 2.75 - 1.5 * i / n
        B.B(-w, i, -w * 0.7, w, i + 1, w * 0.7, "marmolA", 0.2 if i % 4 else 0.7)
        if i % 7 == 3:
            B.B(-w - 0.5, i, -w * 0.7 - 0.5, w + 0.5, i + 1, w * 0.7 + 0.5, "oroA", 0.2)
    marmol(B, (8, 12), (40, 60), grietas=2, mug=0, tapa=False)
    ND.filos(B, CUATRO, 0.8, 1.0, 1.0, mats=MAR + ("oroA",))
    partes = [P4(por_curva(B, f, 1.5))]
    acc = [0.0]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        acc.append(acc[-1] + math.hypot(x1 - x0, y1 - y0))

    def en(t):
        d = t * acc[-1]
        for i in range(len(pts) - 1):
            if d <= acc[i + 1] or i == len(pts) - 2:
                q = (d - acc[i]) / (acc[i + 1] - acc[i])
                return pts[i][0] + (pts[i + 1][0] - pts[i][0]) * q, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * q
    A = [pluma_piedra(983, 16, 4.0), pluma_piedra(984, 14, 4.0, rota=6), pluma_piedra(985, 9.5, 3.5)]
    for i in range(12):                                                                     # remeras: de casi derechas en la punta a colgadas junto al cuerpo
        t = 0.4 + 0.6 * i / 11
        x, y = en(t)
        partes.append(en_(A[1 if i in (3, 7) else 0], (x, y, 1.0 - 0.2 * (i % 3)), (0, 0, -158 + 142 * (i / 11) ** 0.95)))
    for i in range(10):                                                                     # cobijas: la fila corta de enfrente
        t = 0.38 + 0.6 * i / 9
        x, y = en(t)
        partes.append(en_(A[2], (x, y, -0.9 - 0.22 * (i % 2)), (0, 0, -152 + 134 * (i / 9) ** 0.95)))
    P_ie = Zs(11, 5, 9, 986, k=2, m=0.5)                                                      # el pie
    P_ie.B(-5, 0, -4, 4.5, 2, 4, "marmolB"), P_ie.B(-4.5, 2, -3.5, 3.5, 3.5, 3.5, "marmolA", 0.4), P_ie.B(-4.5, 3.5, -3.5, 3.5, 4, 3.5, "oroA", -0.2)
    marmol(P_ie, (6, 8), (10, 16), grietas=1, mug=3)
    ND.filos(P_ie, CUATRO, 0.8, 1.0, 1.0, mats=MAR + ("oroA",))
    partes.append(P4(P_ie))
    return [(L, dict(kw, espejo=espejo)) for L, kw in partes]                                  # la otra es la misma, volteada


def trozo(cual):
    """Un pedazo de la torre que sigue flotando: roca colgante abajo y, arriba, media torre (0) o un arco con su escalera a ninguna parte (1). Cubos de 1 stud: se ven de lejos."""
    L = Zs(46, 30, 46, 987 + cual, k=4, bajo=28, m=1)
    r = L.r
    n = (L.m.shape[0], L.m.shape[2])
    X, Z = (np.arange(n[0]) - L.cx + 0.5)[:, None] * np.ones(n), (np.arange(n[1]) - L.cz + 0.5)[None, :] * np.ones(n)
    X2, Z2 = np.floor(X / 2) * 2 + 1, np.floor(Z / 2) * 2 + 1
    q = np.repeat(np.repeat(ruidoso((n[0] // 2 + 1, n[1] // 2 + 1), 4, 991 + cual), 2, 0), 2, 1)[:n[0], :n[1]]
    R = 19 + 7 * (q - 0.5)
    d = np.hypot(X2, Z2) / R
    q2 = np.repeat(np.repeat(ruidoso((n[0] // 2 + 1, n[1] // 2 + 1), 3, 993 + cual), 2, 0), 2, 1)[:n[0], :n[1]]
    hondo = np.floor(np.clip((1 - d) * 23 + 14 * (q2 - 0.45) + 3, 1, 27) / 2) * 2
    y = (np.arange(L.m.shape[1]) - L.cy + 0.5)[None, :, None]
    cuerpo = (d < 1)[:, None, :] & (y < 0) & (y > -hondo[:, None, :])
    L.forma(cuerpo, "rocaA", 0.0), L.forma(cuerpo & (y > -3), "marmolB", 0.0), L.forma(cuerpo & (y > -1), "pastoA", 0.0)
    if cual == 0:                                                                           # media torre redonda con ventanas
        an, dd = np.arctan2(Z2, X2), np.hypot(X2, Z2)
        alto = np.floor((17 - 13 * np.clip((X2 + 9) / 20, 0, 1) + 4 * (q - 0.5)) / 2) * 2
        muro = ((dd > 8) & (dd < 12))[:, None, :] & (y > 0) & (y < alto[:, None, :])
        L.forma(muro, "marmolA", 0.0), L.forma(((dd > 7) & (dd < 13))[:, None, :] & (y > 9) & (y < 11) & (y < alto[:, None, :]), "oroA", 0.0)
        for a in (-150, -95, 150, 95):
            c, w = math.cos(math.radians(a)), math.sin(math.radians(a))
            hueco = (np.abs(X * -w + Z * c) < 1.5) & (X * c + Z * w > 5)
            L.m[np.broadcast_to(hueco[:, None, :] & (y > 2) & (y < 7), L.m.shape)] = 0
        L.B(9, 0, -12, 15, 3, -7, "marmolA", 0.4), L.B(12, 0, 5, 16, 2, 10, "marmolB", 0.3)
    else:                                                                                   # arco y escalera
        for x in (-11, 5):
            L.B(x - 3, 0, -3, x + 3, 13, 3, "marmolA"), L.B(x - 4, 0, -4, x + 4, 2, 4, "marmolB", 0.2), L.B(x - 4, 11, -4, x + 4, 13, 4, "oroA", 0.0)
        L.B(-14, 13, -3, 3, 18, 3, "marmolA", 0.2), L.B(-15, 18, -4, 0, 20, 4, "marmolA", 0.7), L.Q(-8, 11, -5, 2, 15, 5), L.Q(-6, 14, -5, 0, 16, 5), L.B(2, 13, -3, 6, 15, 3, "marmolA", 0.1)
        for i in range(7):
            L.B(7 + i, 0, 6 - i * 2, 13, 2 + i * 2, 8 - i * 2, "marmolA", 0.4 * (i % 2))
    P = L.piel("arriba")
    P.mat(P.mats("pastoA"), "pastoA", tonos_hoja(r, P.n) * 0.6)
    for lado in CUATRO:
        Q = L.piel(lado)
        a, b = np.broadcast_arrays(*plano(Q))
        g = ruidoso(Q.n, 6, 995 + cual)
        Q.tono(Q.mats("rocaA"), (-1.8 * np.clip(-b / 26, 0, 1) + 2.2 * (g - 0.5)).astype(np.float32))
        Q.mat(Q.mats("marmolB") & (b < 0) & (b > -3) & (g > 0.56), "pastoA", -0.4)
        Q.tono(Q.mats("marmolA") & ((np.floor(b) % 4 == 0) | ((np.floor(a) + 3 * (np.floor(b / 4) % 2)) % 6 == 0)), -1.2)
    ND.filos(L, TODO5, 0.8, 0.9, 0.9, mats=MAR + ("oroA", "rocaA"))
    return [P4(L)]


def nube(cual):
    """Nube de cubos: panza morada, lomo blanco. Cubos de 1 stud agrupados de 2 en 2 (así pesa poco)."""
    bolas = (((-13, 0, 0, 9, 5), (-2, 0, -2, 12, 8), (11, 0, 1, 10, 6), (19, 0, 2, 6, 3), (-21, 0, 2, 6, 3), (3, 0, 7, 9, 4)),
             ((-9, 0, 0, 8, 5), (3, 0, 1, 10, 9), (12, 0, -1, 7, 4), (-16, 0, 1, 5, 2.5)),
             ((-18, 0, 0, 7, 4), (-6, 0, 2, 10, 7), (6, 0, -2, 9, 5), (16, 0, 1, 10, 9), (26, 0, 0, 6, 3), (-26, 0, 1, 5, 2)))[cual]
    ancho = 2 * max(abs(b[0]) + b[3] for b in bolas) + 2
    L = Zs(ancho, 11, 30, 1001 + cual, k=4, bajo=4, m=1)
    n = L.m.shape
    x, y, z = (np.floor((np.arange(n[e]) - c) / 2) * 2 + 1 for e, c in zip(range(3), (L.cx, L.cy, L.cz)))
    x, y, z = x[:, None, None], y[None, :, None], z[None, None, :]
    M = np.zeros(n, bool)
    for bx, by, bz, rr, h in bolas:
        yy = np.where(y > 0, y / h, y / 3.2)
        M |= ((x - bx) / rr) ** 2 + ((z - bz) / (rr * 0.78)) ** 2 + yy ** 2 < 1
    L.forma(M, "nubeA", 0.0)
    for lado in ("frente", "atras", "izq", "der"):
        P = L.piel(lado)
        a, b = np.broadcast_arrays(*plano(P))
        q = np.floor(b / 2)
        P.tono(P.ok, np.select([q < -1, q < 0, q < 1, q < 2, q < 3], [-3.4, -2.2, -1.0, 0.0, 0.8], 1.6).astype(np.float32))
        P.tono(P.ok & (np.floor(a / 2) % 2 == 0) & (np.floor(b) % 2 == 1) & (q < 2), 0.5)
    for lado, t in (("arriba", 2.0), ("abajo", -3.6)):
        P = L.piel(lado)
        P.tono(P.ok, t)
        if lado == "arriba":
            P.tono(P.ok & (P.d > n[1] - L.cy - 1), -1.0)
    return [P4(L)]


def mata(cual):
    """Mata de pasto dorado con flores, para las esquinas. Las briznas nacen juntas y se doblan hacia afuera, escalón por escalón."""
    L = Zs(7, 5, 7, 1011 + cual, k=1)
    r = L.r
    for i in range(7 if cual == 0 else 5):
        an = 2 * math.pi * (i + r.uniform(-0.3, 0.3)) / (7 if cual == 0 else 5)
        h = round(float(r.uniform(1.75, 3.75 if cual == 0 else 2.75)) * 4) / 4
        x, z = round(math.cos(an) * 0.6 * 4) / 4, round(math.sin(an) * 0.6 * 4) / 4
        ex, ez = (0.25 * np.sign(math.cos(an)), 0.0) if abs(math.cos(an)) > abs(math.sin(an)) else (0.0, 0.25 * np.sign(math.sin(an)))
        cortes = [0, 0.42, 0.75, 1.0]
        for k in range(3):
            y0, y1 = round(h * cortes[k] * 4) / 4, round(h * cortes[k + 1] * 4) / 4
            L.B(x - 0.25, y0, z - 0.25, x + 0.25, y1, z + 0.25, "pastoA", (-1.4, 0.2, 1.7)[k])
            x, z = x + ex, z + ez
        if i % 3 == 0:
            L.B(x - ex - 0.25, h - 0.25, z - ez - 0.25, x - ex + 0.5, h + 0.5, z - ez + 0.5, "florA", float(r.choice((0.4, 1.0, 1.6))))
    L.sin_piso()
    return [P4(L)]


def torre():
    """El cuerpo de la torre, bajo la orilla: nichos ciegos, cornisa de oro y, hacia abajo, cada vez más noche. Un lado de la cima son cuatro."""
    L = Zs(34, 0.5, 5, 1021, k=2, bajo=30)
    r = L.r
    L.B(-16.5, -30, -0.5, 16.5, 0, 1.5, "marmolB", -0.2), L.B(-16.5, -2.5, -1.75, 16.5, -0.5, 1.5, "marmolA", 0.3), L.B(-16.5, -3, -1.5, 16.5, -2.5, 1.5, "oroA", -0.2)
    for x in (-16.5, -5.5, 5.5, 16.5):
        L.B(max(-16.5, x - 1), -30, -1.25, min(16.5, x + 1), -3, 1.5, "marmolB", 0.3)
    for x in (-11, 0, 11):
        for w, y0, y1 in ((2.5, -19, -9), (2, -9, -8), (1, -8, -7)):
            L.B(x - w, y0, -0.5, x + w, y1, 0.5, None)
        L.B(x - 3, -20, -1, x + 3, -19, 0.5, "marmolA", 0.2)
    for x, y, w, h in ((-15, -6, 3, 2), (3, -14, 2, 3), (8, -24, 4, 2), (-8, -26, 3, 3)):
        L.Q(x, y, -2, x + w, y + h, 0)
    marmol(L, (4, 6), (7, 12), grietas=3, mug=4)
    ND.filos(L, CUATRO, 0.8, 1.0, 1.0, mats=MAR + ("oroA",))
    P = L.piel("frente")
    a, b = ab(P)
    P.mat((P.d >= L.cz + 1) & (b > -19) & (b < -7), "nocheA", np.where(ruidoso(P.n, 5, 7) > 0.6, 0.2, -1.0).astype(np.float32))
    P.tono(P.ok, (-3.2 * np.clip((-b - 8) / 22, 0, 1)).astype(np.float32))
    sin_caras(L, "atras", "abajo")
    return [P4(L)]


PIEZAS = {
    "SueloAlba": suelo,
    "ZocaloAlba": zocalo,
    "CascoteAlbaA": lambda: cascote(0),
    "CascoteAlbaB": lambda: cascote(1),
    "MuroAlbaA": muro_a,
    "MuroAlbaB": muro_b,
    "ColumnaAlba": columna,
    "ColumnaRotaAlba": lambda: columna(True),
    "PuertaAlba": puerta,
    "CaballeroAlbaA": caballero,
    "CaballeroAlbaB": lambda: caballero(True),
    "EspadonAlbaA": espadon_a,
    "EspadonAlbaB": espadon_b,
    "EspadonAlbaC": espadon_c,
    "EspadonAlbaD": espadon_d,
    "EspadonAlbaE": espadon_e,
    "OfrendaAlbaA": lambda: ofrenda(0),
    "OfrendaAlbaB": lambda: ofrenda(1),
    "OfrendaAlbaC": lambda: ofrenda(2),
    "MataAlbaA": lambda: mata(0),
    "MataAlbaB": lambda: mata(1),
    "TorreAlba": torre,
    "AlaAlbaA": ala_gigante,
    "AlaAlbaB": lambda: ala_gigante(True),
    "TrozoAlbaA": lambda: trozo(0),
    "TrozoAlbaB": lambda: trozo(1),
    "NubeAlbaA": lambda: nube(0),
    "NubeAlbaB": lambda: nube(1),
    "NubeAlbaC": lambda: nube(2),
}


def hacer_a(piezas, carpeta, solo):
    """Como `hacer_g`, y además deja repetir un lienzo volteado en X."""
    M = ModG("Alborada")
    for n, f in piezas.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"], espejo=kw.get("espejo", False))
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²; caras escondidas que no se escriben: {sum(M.quitadas.values())}")
    return ficha


def main():
    solo, carpeta = None, "sal"
    for x in sys.argv[1:]:
        if x.split(",")[0] in PIEZAS:
            solo = x.split(",")
        else:
            carpeta = x
    if solo:
        carpeta = "sal/Alborada_tmp"
    f = hacer_a(PIEZAS, carpeta, solo)
    for z in f["piezas"]:
        print(f"  {z['nombre']:18s} {z['tam'][0] * 2:6.1f} × {z['tam'][1] * 2:5.1f} × {z['tam'][2] * 2:5.1f}   {z['triangulos']:5d} tri  {'luz ' + z['color'] if z['luz'] else ''}")


if __name__ == "__main__":
    main()
