"""La aldea del refugio para «Cazadores de Reliquias»: UN modelo, `Aldea` (casas, mercado, avenida, jardín y patio de práctica).

Uso: aldea.py [carpeta] [Pieza,Pieza…]
Mismas reglas que selva.py y ruinas.py (de ahí salen el lienzo `Z`, las láminas, los sillares y el musgo): bloques gordos, el relieve se PINTA,
varias partes hacen UNA pieza. Medidas en cubitos: 8 = 1 stud. Frente −Z, piso y = 0, origen al centro de la base.
"""
from selva import *

for _n, _m in {
    "palma": Material(["#4A2E0C", "#6E4712", "#946419", "#B98423", "#D6A436", "#E9C257", "#F6DC84", "#FFF0B4"], 4, ruido=0.5),
    "tejaR": Material(["#3A0E0C", "#5A1710", "#7E2415", "#A2361C", "#C04E28", "#D66D3C", "#E68F58", "#F4B584"], 3, ruido=0.5),
    "tejaA": Material(["#0C2E33", "#12474A", "#1B6464", "#288480", "#3FA39A", "#66C0B2", "#98DCCB", "#C8F0E2"], 3, ruido=0.5),
    "crema": Material(["#7A6440", "#A08A5E", "#C4B080", "#E0D0A2", "#F2E6C2", "#FFF8E2"], 3, ruido=0.4),
    "verdeT": Material(["#0E3A1E", "#16582A", "#207A36", "#2E9C44", "#4CBC5A", "#7CD880", "#B0EEA8"], 3, ruido=0.4),
    "naranjaT": Material(["#6E2A06", "#9C420A", "#CC5F10", "#F07E1C", "#FF9E3C", "#FFC06E", "#FFE0A8"], 3, ruido=0.4),
    "turqT": Material(["#063A40", "#0A5A60", "#108088", "#1AA8AC", "#44CCC8", "#8CE8E0", "#C8FAF2"], 3, ruido=0.4),
    "agua": Material(["#104E62", "#1A6C82", "#268A9E", "#33A0B0", "#48B8C2", "#5FD0D6", "#DDFBF4"], 2, ruido=0.0, filo=0.0),
    "papel": Material(["#A88C58", "#C8AE78", "#E2CC98", "#F2E2B8", "#FBF0D2"], 3, ruido=0.25),
    "pelo": Material(["#3A2010", "#583218", "#784822", "#98602E", "#B67C40", "#D09A5A", "#E4BA80"], 3, ruido=0.15, filo=0.0),
    "rojoG": Material(["#5E0A10", "#8E1014", "#C01C1A", "#E63A24", "#F86A44", "#FF9E78"], 2, ruido=0.4),
    "pergamino": Material(["#D9C08C", "#F0DDB0", "#FBEFCB"], 1, ruido=0.0, filo=0.0),
    "caldoSopa": Material(["#6A2A0C", "#9A4A14", "#C87420", "#E69C3A", "#F6C468"], 2, ruido=0.5),
    "ambar": Material(luz="#FFC45A", derrame=3, fuerza=0.45),
    "luzRoja": Material(luz="#FF4A3A", derrame=2, fuerza=0.4),
    "luzAzul": Material(luz="#4AA8FF", derrame=2, fuerza=0.4),
    "luzMorada": Material(luz="#B66BFF", derrame=2, fuerza=0.4),
}.items():
    material(_n, _m)


# ═════════════ ayudas ═════════════
def piedra_vieja(L, r, lados=CUATRO, musgo=1.0, tapa=0.3, alto=10):
    """La arenisca de las ruinas: sillares pintados, mugre abajo y musgo que escurre."""
    R.acabar(L, r, alto, (14, 26), lados=lados, tapa=bool(tapa))
    if musgo:
        R.verde(L, r, musgo, tapa=tapa, lados=lados)


def techo_dos(L, x0, x1, y0, medio, capas, h, paso, mat, zc_=0):
    """Techo de dos aguas en escalones, cumbrera a lo largo de X."""
    for k in range(capas):
        a = medio - k * paso
        L.cj(x0 + (k > 0) * 0, y0 + k * h, zc_ - a, x1, y0 + (k + 1) * h, zc_ + a, mat)


def techo_cuatro(L, y0, medio, capas, h, paso, mat):
    for k in range(capas):
        a = medio - k * paso
        L.cj(-a, y0 + k * h, -a, a, y0 + (k + 1) * h, a, mat)


def pinta_teja(L, mat, y0, h, r, paso=8):
    """Tejas: hiladas con junta alternada, sombra bajo cada escalón y canto claro."""
    X, Y, Zz = L.xyz()
    s = sel(L, mat)
    k = (Y - y0) // h
    for C in (X, Zz):
        u = (C + (paso // 2) * (k % 2)) % paso
        t = np.where(u == 0, -1.7, np.where(u == 1, 0.8, 0.0)) * 0.6
        L.t[s] += np.broadcast_to(t + 0 * X + 0 * Zz, L.m.shape)[s]
    t = np.where((Y - y0) % h == 0, -1.4, 0) + np.where((Y - y0) % h == h - 1, 0.8, 0)
    L.t[s] += np.broadcast_to(t + 0 * X + 0 * Zz, L.m.shape)[s]
    moteado(L, r, (mat,), 2, 0.5)


def pinta_palma(L, mat, y0, h, r):
    """Palma: hebras a lo largo de la caída, capas con sombra."""
    X, Y, Zz = L.xyz()
    s = sel(L, mat)
    n = L.m.shape
    cx = np.repeat(r.choice([-1.5, -0.8, 0, 0, 0.6, 1.3], n[0] // 2 + 1), 2)[:n[0]][:, None, None]
    cz = np.repeat(r.choice([-1.0, -0.5, 0, 0, 0.4, 0.9], n[2] // 2 + 1), 2)[:n[2]][None, None, :]
    t = cx + cz * 0.5 + np.where((Y - y0) % h == 0, -2.0, 0) + np.where((Y - y0) % h == h - 1, 0.9, 0)
    L.t[s] += np.broadcast_to(t, n)[s]


def flecos(L, eje, k, a0, a1, y, r, mat="palma", largo=(2, 7), ancho=(2, 4)):
    """Flecos disparejos que cuelgan de un alero (lámina)."""
    rs, a = [], a0
    while a < a1:
        w = int(r.integers(ancho[0], ancho[1] + 1))
        l = int(r.integers(largo[0], largo[1] + 1))
        rs.append((a, y - l, min(a + w, a1), y, float(r.choice([-1.2, -0.4, 0.5, 1.2]))))
        a += w + int(r.integers(0, 3))
    L.lam(eje, k, rs, mat)


def ventana(L, G, lado, a, b, w=12, h=14, hojas=2, marco="miel"):
    """Ventana encendida (ámbar) partida en dos o tres, con marco de madera pintado."""
    P = L.piel(lado)
    P.mat(P.rect(a - 2, b - 2, a + w + 2, b + h + 2), marco, 1.0)
    P.tono(P.rect(a - 2, b - 2, a + w + 2, b - 1), -2.0)
    M = P.rect(a, b, a + w, b + h)
    paso = w // hojas
    for i in range(1, hojas):
        M[int(a + P.c0[0] + i * paso - 1):int(a + P.c0[0] + i * paso + 1), :] = False
    P.luz(G, M, "ambar", surco=0)
    return M


def rayas(P, M, mats, paso=4, vertical=True, tonos=(0.4, -0.2)):
    """Tela de rayas pintada sobre la máscara M."""
    a, b = np.indices(P.n)
    q = ((a - P.c0[0]) if vertical else (b - P.c0[1])) // paso
    for i, m in enumerate(mats):
        P.mat(M & (q % len(mats) == i), m, tonos[i % len(tonos)])


def maceta(L, x, y, z, w=8, h=7, flor="petaloC", planta=6):
    """Maceta de barro con mata y flores."""
    L.cj(x, y, z, x + w, y + h, z + w, "barro")
    L.cj(x - 1, y + h - 2, z - 1, x + w + 1, y + h, z + w + 1, "barro", 1.2)
    b = L.cj(x, y + h, z, x + w, y + h + planta, z + w, "hoja")
    zz = np.s_[b[0]:b[3], b[1]:b[4], b[2]:b[5]]
    g = gordo(L.r, L.m[zz].shape, 2)
    L.t[zz] = np.where(g > 0.75, 2, np.where(g < 0.25, -1.5, 0))
    f = g > 0.62
    L.m[zz] = np.where(f, NUM[flor], L.m[zz])
    L.t[zz] = np.where(f, 1.0, L.t[zz])


def lena(L, x0, y0, z0, x1, y1, z1, lado):
    """Leña apilada: cabezas redondas pintadas en la cara `lado`."""
    L.cj(x0, y0, z0, x1, y1, z1, "tronco", -0.5)
    X, Y, Zz = L.xyz()
    caja = L.b(x0, y0, z0, x1, y1, z1)
    P = L.piel(lado, caja)
    a, b = np.indices(P.n)
    u, v = (a - P.c0[0]) % 6, (b - P.c0[1] + 3 * (((a - P.c0[0]) // 6) % 2)) % 6
    T = np.where((u == 0) | (v == 0), -2.2, np.where((u >= 2) & (u <= 4) & (v >= 2) & (v <= 4), 2.2, 0.8)).astype(np.float32)
    P.mat(P.ok, "miel", T)


def cuelga(L, eje, k, lista):
    """Ristras colgando (chiles, mazorcas): (a, y_arriba, largo, material)."""
    for a, y, l, mat in lista:
        L.lam(eje, k, [(a, y - l, a + 2, y, 0.5), (a + 1, y - l - 2, a + 2, y - l, -1.0)], mat)


def troncos_pared(L, r, mat="tronco", lados=CUATRO, paso=8):
    for lado in lados:
        P = L.piel(lado)
        tablas(P, r, paso, mats=(mat,), horizontal=True)
        a, b = np.indices(P.n)
        P.tono(P.mats(mat), 1.1)
        P.tono(P.mats(mat) & ((b - P.c0[1]) % paso == paso - 1), 1.0)


# ═════════════ 1. LAS CASAS ═════════════
def casa_a():
    L = Z(-66, 74, 0, 80, -66, 58, 801)
    G = L.gemelo()
    r = L.r
    L.cj(-60, 0, -52, 60, 44, 52, "piedra")                      # el muro viejo
    L.cj(-64, 0, -56, -42, 54, -40, "piedra", 0.3), L.cj(-64, 54, -56, -52, 60, -46, "piedra", 0.5)   # esquina de ruina más alta
    L.cj(40, 0, 40, 64, 62, 56, "piedra", 0.3), L.cj(60, 0, -20, 66, 26, 8, "piedra", -0.3)
    L.cj(-58, 44, -50, 58, 76, 50, "tronco")                     # el cuarto de troncos
    L.quita(-13, 0, -52, 13, 50, -50)                            # puerta hundida
    piedra_vieja(L, r)
    troncos_pared(L, r)
    P = L.piel("frente")
    grieta(P, r, 34, 40, 26, 0.3)
    grieta(L.piel("der"), r, -30, 44, 22, -0.2)
    M = P.rect(-13, 0, 13, 50)                                   # cortina de rayas
    rayas(P, M & P.rect(-11, 0, 11, 46), ("lona", "crema", "turqT", "crema"), 4)
    P.mat(M & ~P.rect(-11, 0, 11, 46), "miel", 1.2)
    P.tono(P.rect(-11, 0, 11, 2), -2.0), P.tono(P.rect(-11, 44, 11, 46), -1.6)
    ventana(L, G, "frente", -44, 54, 14, 14), ventana(L, G, "frente", 30, 54, 14, 14)
    ventana(L, G, "der", -8, 54, 14, 14), ventana(L, G, "izq", -8, 54, 14, 14, 3)
    ventana(L, G, "atras", -36, 54, 14, 14, 3), ventana(L, G, "atras", 14, 54, 14, 14)
    Pa = L.piel("atras")                                         # puerta de atrás tapiada con tablas
    Mp = Pa.rect(-10, 0, 10, 34) & Pa.mats("piedra")
    aa, bb = np.indices(Pa.n)
    Pa.mat(Mp, "miel", np.where((aa - Pa.c0[0]) % 5 == 0, -2.0, np.where((bb - Pa.c0[1]) % 12 == 6, -1.2, 0.2)).astype(np.float32))
    R.verde(L, r, 1.8, 0, ("atras", "izq"))
    cuelga(L, 2, -53, [(-26, 74, 12, "lona"), (-22, 74, 9, "petalo"), (-18, 74, 14, "lona"), (18, 74, 10, "petalo"), (22, 74, 13, "lona"), (50, 74, 11, "petalo")])
    maceta(L, -30, 0, -62, 8, 7, "petaloC"), maceta(L, 18, 0, -62, 9, 8, "petalo", 7), maceta(L, 46, 0, -62, 7, 6, "petaloB", 5)
    lena(L, 60, 0, 12, 72, 20, 40, "frente"), lena(L, 60, 20, 16, 72, 30, 40, "frente")
    L.esconder("arriba", (L.m > 0) & (L.xyz()[1] == 75))
    Q = techo_q(802, 72, 64, 7, 8, 9, "palma", pinta_palma, alero=13, fleco=True)
    return [P_(L.sin_piso()), P_(G)] + pon_techo(Q, -72, 72, 76, 72)


def casa_b():
    L = Z(-66, 66, 0, 150, -66, 60, 811)
    G = L.gemelo()
    r = L.r
    L.cj(-44, 0, -44, 44, 92, 44, "piedra")                      # el pedazo de torre
    L.cj(-48, 0, -48, 48, 10, 48, "piedra", -0.4)                # zócalo
    L.quita(-10, 0, -48, 10, 40, -46)                            # puerta tapiada con tablas
    for x in (-52, 48):                                          # vigas del piso de arriba
        L.cj(x, 92, -60, x + 4, 96, 56, "miel", 0.4)
    L.cj(-58, 96, -62, 58, 99, 58, "miel")                       # piso que sobresale (balcón al frente)
    L.cj(-54, 99, -40, 54, 148, 56, "tronco")                    # el cuarto de madera
    L.quita(-10, 99, -40, 10, 136, -38)                          # puerta al balcón
    piedra_vieja(L, r)
    troncos_pared(L, r)
    for lado in CUATRO:
        tablas(L.piel(lado), r, 6, mats=("miel",), horizontal=True)
    tablas(L.piel("arriba"), r, 6, mats=("miel",))
    P = L.piel("frente")
    grieta(P, r, -30, 86, 34, 0.25), grieta(P, r, 26, 60, 20, -0.3)
    M = P.rect(-10, 0, 10, 40)
    P.mat(M, "miel", 0.0)
    a, b = np.indices(P.n)
    P.tono(M & ((a - P.c0[0]) % 5 == 0), -2.2), P.tono(M & (((b - P.c0[1]) == 12) | ((b - P.c0[1]) == 28)), -2.0)
    M = P.rect(-10, 99, 10, 136)                                 # cortina de la puerta de arriba
    rayas(P, M & P.rect(-8, 99, 8, 133), ("turqT", "crema"), 4)
    P.mat(M & ~P.rect(-8, 99, 8, 133), "miel", 1.2)
    ventana(L, G, "frente", -40, 112, 16, 16), ventana(L, G, "frente", 24, 112, 16, 16)
    ventana(L, G, "der", 0, 112, 16, 16, 3), ventana(L, G, "izq", 0, 112, 16, 16, 3), ventana(L, G, "atras", -8, 112, 16, 16)
    ventana(L, G, "frente", -6, 60, 12, 16, 2, "piedra")
    # barandal del balcón, cobija colgada y macetas
    for eje, k, a0, a1 in ((2, -62, -58, 58), (0, -58, -62, -40), (0, 57, -62, -40)):
        rs = [(a0, 110, a1, 113, 0.8)] + [(a, 99, a + 2, 110, -0.4) for a in range(int(a0), int(a1) - 1, 11)]
        L.lam(eje, k, rs, "miel")
    L.lam(2, -63, [(-34, 88, -12, 112, 0)], "lona", lados=("frente",))
    Pc = L.piel("frente")
    M = Pc.rect(-34, 88, -12, 112) & Pc.mats("lona")
    rayas(Pc, M, ("lona", "petalo", "turqT", "crema", "morado"), 4, vertical=False)
    maceta(L, 30, 99, -58, 8, 6, "petaloC"), maceta(L, 44, 99, -58, 8, 6, "petalo", 5), maceta(L, -54, 99, -58, 7, 6, "petaloB", 5)
    L.esconder("arriba", (L.m > 0) & (L.xyz()[1] == 147))
    X, Y, Zz = L.xyz()
    L.esconder("abajo", (L.m > 0) & (Y == 96) & (np.abs(X + 0.5) < 44) & (np.abs(Zz + 0.5) < 44))
    # escalera de mano por el lado +X
    E = Z(-6, 6, 0, 100, 0, 1, 812)
    E.lam(2, 0, [(-6, y, 6, y + 2, 0.5 if (y // 9) % 2 else -0.3) for y in range(6, 96, 9)], "miel")
    lar = poste(813, 100, 2, "miel", -0.6).sin_piso()
    A = np.array((62.0, 0, -8))
    esc = [P_(E, tuple(A), (0, 90, 3), tuple(A)), P_(lar, tuple(A + (0, 0, -7)), (0, 0, 3), tuple(A + (0, 0, -7))), P_(lar, tuple(A + (0, 0, 7)), (0, 0, 3), tuple(A + (0, 0, 7)))]
    Q = techo_c(814, 64, 6, 8, 10, "tejaR", pinta_teja, alero=9)
    return [P_(L.sin_piso()), P_(G)] + esc + pon_cuatro(Q, 148)


def casa_c():
    L = Z(-102, 102, 0, 102, -62, 62, 821)
    G = L.gemelo()
    r = L.r
    L.cj(-100, 0, 30, 100, 70, 60, "piedra")                     # muro de ruina atrás
    L.cj(-100, 70, 36, -40, 84, 60, "piedra", 0.3), L.cj(52, 70, 36, 100, 92, 60, "piedra", 0.3), L.cj(76, 92, 40, 100, 100, 60, "piedra", 0.5)
    L.cj(-96, 0, -16, 96, 72, 30, "tronco")                      # el taller de madera
    L.cj(-100, 0, -20, -88, 30, 30, "piedra", -0.3), L.cj(88, 0, -20, 100, 22, 30, "piedra", -0.3)
    L.quita(-12, 0, -16, 12, 50, -14)
    piedra_vieja(L, r)
    troncos_pared(L, r)
    P = L.piel("frente")
    M = P.rect(-12, 0, 12, 50)
    P.mat(M, "miel", 0.2)
    a, b = np.indices(P.n)
    P.tono(M & ((a - P.c0[0]) % 6 == 0), -2.2), P.tono(M & (((b - P.c0[1]) == 10) | ((b - P.c0[1]) == 38)), -2.0)
    herraje(P, P.rect(-12, 22, 12, 25) & M)
    P.mat(P.rect(-14, 0, -12, 52) | P.rect(12, 0, 14, 52) | P.rect(-14, 50, 14, 53), "miel", 1.4)
    ventana(L, G, "frente", -70, 34, 18, 16, 3), ventana(L, G, "frente", 48, 34, 18, 16, 3)
    grieta(L.piel("atras"), r, 20, 66, 30, 0.2)
    ventana(L, G, "der", 0, 34, 16, 16, 2), ventana(L, G, "izq", -14, 34, 16, 16, 2)
    lena(L, -70, 0, 60, -30, 20, 62, "atras"), lena(L, -62, 20, 60, -38, 30, 62, "atras")     # leña apilada contra el muro de atrás
    Pa = L.piel("atras")                                         # ventanuco tapiado y enredadera en el muro viejo
    Mp = Pa.rect(-34, 36, -14, 58) & Pa.mats("piedra")
    aa, bb = np.indices(Pa.n)
    Pa.mat(Mp, "miel", np.where((bb - Pa.c0[1]) % 6 == 0, -2.0, 0.3).astype(np.float32))
    R.verde(L, r, 2.0, 0, ("atras", "der", "izq"))
    maceta(L, -74, 0, -30, 9, 8, "petalo", 7), maceta(L, 66, 0, -30, 9, 8, "petaloC", 7)
    L.esconder("arriba", (L.m > 0) & (L.xyz()[1] == 71))
    # los cuatro postes del portal: el mismo lienzo cuatro veces
    Po = Z(-5, 5, 0, 72, -5, 5, 824)
    Po.cj(-3, 0, -3, 3, 72, 3, "miel", -0.3), Po.cj(-5, 0, -5, 5, 6, 5, "piedra", 0.2), Po.cj(-4, 64, -4, 4, 68, 4, "miel", 0.8)
    veta(Po, Po.r, "miel", 1, 0.7)
    X, Y, Zz = Po.xyz()
    Po.t[sel(Po, "miel") & (Y >= 20) & (Y < 52) & ((Y % 8) == 0)] -= 1.8     # labrado
    postes = [P_(Po.sin_piso().sin("arriba"), (x, 0, -56)) for x in (-90, -30, 30, 90)]
    # hamaca entre los postes 1 y 2
    H = Z(-30, 30, 16, 40, -7, 8, 822)
    for x0 in range(-28, 28, 4):
        y = int(round(19 + 12 * ((x0 + 2) / 28.0) ** 2))
        H.cj(x0, y, -6, x0 + 4, y + 2, 7, "lona")
        H.cj(x0, y + 2, -6, x0 + 4, y + 3, -5, "lona"), H.cj(x0, y + 2, 6, x0 + 4, y + 3, 7, "lona")
    X, Y, Zz = H.xyz()
    s = sel(H, "lona")
    q = np.broadcast_to((Zz + 6) // 2 % 4, H.m.shape)
    for i, mm in enumerate(("lona", "crema", "turqT", "crema")):
        H.m[s & (q == i)] = NUM[mm]
    H.lam(2, 0, [(-30, 33, -28, 40, 0), (28, 33, 30, 40, 0)], "parche")
    # mesa de trabajo entre los postes 3 y 4
    T = Z(-22, 22, 0, 36, -10, 10, 823)
    T.cj(-20, 20, -8, 20, 23, 8, "miel")
    for sx in (-19, 16):
        for sz in (-7, 4):
            T.cj(sx, 0, sz, sx + 3, 20, sz + 3, "tronco")
    T.cj(-14, 23, -4, -4, 27, 4, "hierro", 0.5), T.cj(-12, 27, -2, -6, 30, 2, "hierro", 1.5)   # yunque chico
    T.cj(4, 23, -5, 16, 25, 1, "papel", 0.5), T.cj(8, 23, 3, 14, 29, 6, "barro")
    tablas(T.piel("arriba"), T.r, 5, mats=("miel",))
    Q = techo_q(825, 104, 64, 7, 8, 9, "tejaA", pinta_teja, alero=44, cumbre=0)
    return [P_(L.sin_piso()), P_(G), P_(H, (-60, 0, -52)), P_(T.sin_piso(), (58, 0, -40))] + postes + pon_techo(Q, -104, 104, 72, 104)


def techo_q(sem, largo, medio, capas, h, paso, mat, pinta, alero=0, fleco=False, cumbre=4):
    """Un CUARTO de techo de dos aguas (una caída, media casa de largo): se pone cuatro veces (dos corridas y dos giradas 180°)
    para que la textura se guarde una sola vez. Ocupa x 0…largo, z −medio…0, y desde 0."""
    Q = Z(0, largo, -8, capas * h + cumbre, -medio - 1, 0, sem)
    for k in range(capas):
        Q.cj(0, k * h, -(medio - k * paso), largo, (k + 1) * h, 0, mat)
    if cumbre:
        Q.cj(0, capas * h, -5, largo, capas * h + cumbre, 0, mat, 1.0)
    pinta(Q, mat, 0, h, Q.r)
    X, Y, Zz = Q.xyz()
    Q.esconder("abajo", np.broadcast_to(Zz >= -medio + alero, Q.m.shape) & (Q.m > 0))
    if fleco:
        flecos(Q, 2, -medio, 0, largo, 0, Q.r)
    return Q.sin("atras")


def pon_techo(Q, x0, x1, y, largo, zc_=0):
    """Las cuatro copias del cuarto de techo entre x0 y x1 (x1 − x0 = 2·largo)."""
    return [P_(Q, (x0, y, zc_)), P_(Q, (x0 + largo, y, zc_)), P_(Q, (x1, y, zc_), (0, 180, 0), (x1, y, zc_)), P_(Q, (x1 - largo, y, zc_), (0, 180, 0), (x1 - largo, y, zc_))]


def techo_c(sem, medio, capas, h, paso, mat, pinta, alero=0, remate=4):
    """Un CUADRANTE de techo de cuatro aguas (x 0…medio, z −medio…0): se pone cuatro veces girado 90°."""
    Q = Z(0, medio, 0, capas * h + remate, -medio, 0, sem)
    for k in range(capas):
        a = medio - k * paso
        Q.cj(0, k * h, -a, a, (k + 1) * h, 0, mat)
    if remate:
        Q.cj(0, capas * h, -6, 6, capas * h + remate, 0, mat, 1.2)
    pinta(Q, mat, 0, h, Q.r)
    X, Y, Zz = Q.xyz()
    Q.esconder("abajo", np.broadcast_to((Zz >= -medio + alero) & (X < medio - alero), Q.m.shape) & (Q.m > 0))
    return Q.sin("atras", "izq")


def pon_cuatro(Q, y, x=0, z=0):
    return [P_(Q, (x, y, z), (0, g, 0), (x, y, z)) for g in (0, 90, 180, 270)]


def cajitas(L, lista):
    """Cajas sueltas: (x, y, z, ancho, alto, fondo, material[, tono])."""
    for q in lista:
        x, y, z, w, h, d, mat = q[:7]
        L.cj(x, y, z, x + w, y + h, z + d, mat, q[7] if len(q) > 7 else 0.0)


def bandas(L, mat, eje=1, paso=4, dt=-1.6, desfase=0):
    """Rayas pintadas cada `paso` a lo largo de un eje sobre un material."""
    C = L.xyz()[eje]
    s = sel(L, mat)
    L.t[s] += np.broadcast_to(np.where((C + desfase) % paso == 0, dt, 0) + 0 * L.xyz()[0] + 0 * L.xyz()[1] + 0 * L.xyz()[2], L.m.shape)[s]


def huacal(sem, frutos, w=24, d=16, h=6):
    """Huacal de tablitas con fruta encima: frutos = (x, z, lado, alto, material, tono, corona)."""
    C = Z(-w // 2 - 1, w // 2 + 1, 0, h + 14, -d // 2 - 1, d // 2 + 1, sem)
    C.cj(-w // 2, 0, -d // 2, w // 2, h, d // 2, "miel")
    for lado in CUATRO:
        P = C.piel(lado)
        a, b = np.indices(P.n)
        P.tono(P.ok & ((a % 5 == 0) | (b == 3)), -2.2)
    P = C.piel("arriba")
    P.tono(P.ok, -2.5)
    for x, z, s, a, mat, t, cor in frutos:
        C.cj(x, h, z, x + s, h + a, z + s, mat, t)
        if cor:
            C.cj(x + s // 2 - 1, h + a, z + s // 2 - 1, x + s // 2 + 1, h + a + 3, z + s // 2 + 1, cor, 1.0)
    return C.sin("abajo")


def toldo_medio(sem, c1, c2, ancho=84, fondo=36, y0=64, bandas_=7):
    """Media agua de toldo de rayas con orilla de picos (x ±ancho/2, z −fondo…0): se pone dos veces, la segunda girada 180°."""
    h = ancho // 2
    T = Z(-h, h, y0 - 8, y0 + 10, -fondo - 1, 0, sem)
    paso = fondo // 3
    for k in range(3):
        T.cj(-h, y0 + 3 * k, -fondo + paso * k, h, y0 + 3 * k + 3, -fondo + paso * (k + 1), c1)
    w = ancho // bandas_
    rs = []
    for i in range(bandas_):
        x = -h + i * w
        rs += [(x, y0 - 3, x + w, y0, 0), (x + 2, y0 - 5, x + w - 2, y0 - 3, 0), (x + 4, y0 - 7, x + w - 4, y0 - 5, 0)]
    T.lam(2, -fondo, rs, c1)
    X, Y, Zz = T.xyz()
    s = sel(T, c1)
    raya = np.broadcast_to(((X + h) // w) % 2 == 1, T.m.shape)
    T.m[s & raya] = NUM[c2]
    s = sel(T, c1, c2)
    T.t[s & np.broadcast_to((X + h) % w == 0, T.m.shape)] -= 1.5
    T.t[s & np.broadcast_to((Zz + fondo) % paso == paso - 1, T.m.shape) & (Y >= y0)] -= 1.0
    moteado(T, T.r, (c1, c2), 2, 0.4)
    T.t[s & (Y < y0 - 4)] += 1.2
    return T.sin("atras")


def puesto(sem, c1, c2, alto=88, repisas=1):
    """El armazón de un puesto: cuatro postes, toldo de dos aguas, mostrador al frente (3.25 de alto) y repisa atrás.
    Los postes y el mueble de madera se pintan SIEMPRE igual (misma semilla) para que los cuatro puestos compartan su textura."""
    Po = poste(8301, 64, 4, "miel", -0.2).sin_piso().sin("arriba")
    X, Y, Zz = Po.xyz()
    Po.t[sel(Po, "miel") & (Y % 16 == 0)] -= 1.6
    partes = [P_(Po, (sx * 38, 0, sz * 30)) for sx in (-1, 1) for sz in (-1, 1)]
    T = toldo_medio(sem + 2, c1, c2)
    partes += [P_(T), P_(T, (0, 0, 0), (0, 180, 0), (0, 0, 0))]
    M = Z(-44, 44, 0, 77, -36, 36, 8303)
    M.cj(-40, 0, -32, 40, 23, -18, "miel", -0.3), M.cj(-42, 23, -34, 42, 26, -16, "miel", 0.8)       # mostrador
    M.cj(-40, 0, 22, 40, 40, 32, "miel", -0.4), M.cj(-40, 40, 28, 40, 58, 32, "miel", -0.8), M.cj(-40, 56, 22, 40, 58, 32, "miel", 0.4)
    r = M.r
    for lado in CUATRO:
        tablas(M.piel(lado), r, 6, mats=("miel",))
    tablas(M.piel("arriba"), r, 6, mats=("miel",), horizontal=True)
    partes.append(P_(M.sin_piso()))
    if repisas > 1:                                                                                  # segunda repisa (pociones)
        M2 = Z(-40, 40, 58, 77, 22, 32, 8304)
        M2.cj(-40, 58, 28, 40, 76, 32, "miel", -0.8), M2.cj(-40, 74, 22, 40, 76, 32, "miel", 0.4)
        for lado in CUATRO:
            tablas(M2.piel(lado), M2.r, 6, mats=("miel",))
        partes.append(P_(M2.sin("abajo")))
    F = Z(-36, 36, 4, alto + 1, -35, 2, sem + 3)                                                     # faldón de tela con grecas escalonadas, asta y banderín
    F.lam(2, -33, [(-36, 4, 36, 20, 0)], c1, lados=("frente",))
    P = F.piel("frente")
    a, b = np.indices(P.n)
    u, v = (a + 400) % 12, b
    esc = P.ok & (((v >= 4) & (v < 8) & (u < 6)) | ((v >= 8) & (v < 12) & (u >= 3) & (u < 9)) | ((v >= 12) & (u >= 6)))
    P.mat(esc, c2, 0.5)
    P.tono(P.ok & ((v == 0) | (v == 15)), -1.8)
    F.cj(-1, 73, -1, 1, alto, 1, "miel", 0.5)
    F.lam(2, 0, [(1, alto - 9, 12, alto - 2, 0.5), (12, alto - 7, 16, alto - 4, 0.5)], c1)
    partes.append(P_(F))
    return partes


def fig_jaguar(L, x, y, z):
    L.cj(x, y, z, x + 6, y + 5, z + 9, "petalo", -0.5), L.cj(x + 1, y + 4, z - 2, x + 5, y + 8, z + 3, "petalo", 0.5)
    L.cj(x + 1, y + 8, z, x + 2, y + 9, z + 2, "petalo", -1.5), L.cj(x + 4, y + 8, z, x + 5, y + 9, z + 2, "petalo", -1.5)
    X, Y, Zz = L.xyz()
    s = sel(L, "petalo") & (X >= x) & (X < x + 6) & (Zz >= z + 3) & (Zz < z + 9) & ((X + 2 * Y + Zz) % 4 == 0)
    L.m[s] = NUM["coco"]


def fig_tucan(L, x, y, z):
    L.cj(x, y, z + 2, x + 4, y + 7, z + 6, "lapis", -1.5), L.cj(x, y + 5, z + 1, x + 4, y + 9, z + 5, "lapis", -0.5)
    L.cj(x + 1, y + 6, z - 4, x + 3, y + 8, z + 1, "naranjaT", 1.0), L.cj(x, y + 2, z + 2, x + 4, y + 5, z + 3, "tallo", 0.5)


def puesto_fruta():
    partes = puesto(830, "verdeT", "crema")
    H1 = huacal(834, [(-11, -7, 6, 6, "petalo", -0.5, "hoja"), (-3, -7, 6, 6, "petalo", -0.5, "hoja"), (5, -7, 6, 6, "petalo", -0.5, "hoja"), (-10, 1, 5, 4, "naranjaT", 0.5, None), (-3, 1, 5, 4, "naranjaT", 0, None), (4, 1, 5, 4, "naranjaT", 0.8, None)])
    bandas(H1, "petalo", 0, 2, -1.2), bandas(H1, "petalo", 1, 2, -0.8)
    H2 = huacal(835, [(-11, -6, 10, 3, "platano", 1.0, None), (1, -6, 10, 3, "platano", 0.5, None), (-9, 2, 8, 3, "platano", 1.5, None), (2, 2, 8, 4, "naranjaT", 0.5, None)])
    bandas(H2, "platano", 0, 3, -1.8)
    H3 = huacal(836, [(-11, -7, 10, 7, "verdeT", -0.5, None), (1, -5, 10, 4, "verdeT", -0.5, None), (-8, 4, 4, 4, "rojoG", 0, None), (-2, 4, 4, 4, "florR", 0.5, None), (5, 5, 4, 3, "rojoG", 1, None)])
    bandas(H3, "verdeT", 0, 3, -1.6)
    P = H3.piel("arriba")
    Mm = P.rect(2, -4, 10, 4) & P.mats("verdeT")                 # sandía partida: pulpa roja con semillas
    a, b = np.indices(P.n)
    P.mat(Mm, "rojoG", np.where((a + 2 * b) % 5 == 0, -3.0, 1.0).astype(np.float32))
    Mm2 = P.rect(1, -5, 11, 5) & P.mats("verdeT")
    P.mat(Mm2, "crema", 1.0)
    partes += [P_(H1, (-26, 27, -25), (-16, 0, 0), (-26, 27, -25)), P_(H2, (0, 27, -25), (-16, 0, 0), (0, 27, -25)), P_(H3, (26, 27, -25), (-16, 0, 0), (26, 27, -25))]
    O = Z(-40, 40, 40, 58, 22, 30, 837)                           # la repisa: piñas y sandías enteras
    cajitas(O, [(-36, 40, 23, 7, 9, 6, "petalo", -0.5), (-34, 49, 25, 3, 4, 2, "hoja", 1), (-24, 40, 23, 10, 8, 6, "verdeT", -0.5), (-10, 40, 23, 7, 9, 6, "petalo", -0.5), (-8, 49, 25, 3, 4, 2, "hoja", 1),
                (2, 40, 23, 6, 5, 6, "naranjaT", 0.5), (10, 40, 23, 6, 5, 6, "naranjaT", 0), (20, 40, 23, 10, 8, 6, "verdeT", 0), (32, 40, 23, 6, 6, 6, "rojoG", 0.5)])
    bandas(O, "verdeT", 0, 3, -1.6), bandas(O, "petalo", 0, 2, -1.2), bandas(O, "petalo", 1, 2, -0.8)
    return partes + [P_(O.sin("abajo", "atras"))]


def puesto_tela():
    partes = puesto(840, "morado", "oro")
    O = Z(-42, 42, 26, 60, -34, 33, 844)
    rollos = [(-36, 26, -32, "lona"), (-28, 26, -32, "turqT"), (-20, 26, -32, "petalo"), (-32, 32, -32, "verdeT"), (-24, 32, -32, "morado"), (10, 26, -32, "crema"), (18, 26, -32, "lapis"), (26, 26, -32, "naranjaT"), (14, 32, -32, "petaloC"), (22, 32, -32, "turqT")]
    for x, y, z, mat in rollos:
        O.cj(x, y, z, x + 7, y + 6, z + 14, mat)
    cajitas(O, [(-8, 26, -32, 14, 3, 13, "crema", 0.5), (-7, 29, -31, 12, 2, 11, "lona", 0), (-6, 31, -30, 10, 2, 9, "turqT", 0.5)])            # telas dobladas
    cajitas(O, [(-36, 40, 23, 6, 14, 6, "morado", 0), (-28, 40, 23, 6, 12, 6, "petalo", 0), (-20, 40, 23, 6, 15, 6, "turqT", 0), (24, 40, 23, 6, 13, 6, "lona", 0), (32, 40, 23, 6, 15, 6, "verdeT", 0)])   # rollos parados
    P = O.piel("frente")
    a, b = np.indices(P.n)
    P.tono(P.ok & ((a + b) % 4 == 0) & (b < 20), -1.2)
    for mat in ("lona", "turqT", "petalo", "verdeT", "morado", "crema", "lapis", "naranjaT", "petaloC"):
        bandas(O, mat, 2, 3, -1.0)
    Tp = Z(-10, 10, 0, 28, 0, 1, 845)                              # tapete colgado con grecas escalonadas
    Tp.lam(2, 0, [(-9, 0, 9, 26, 0)], "lona")
    for lado in ("frente", "atras"):
        P = Tp.piel(lado)
        a, b = np.indices(P.n)
        u, v = np.abs(a - 9.5).astype(int), b
        P.mat(P.ok & ((u // 3 + v // 3) % 3 == 0), "petalo", 0.5), P.mat(P.ok & ((u // 3 + v // 3) % 3 == 1) & (u < 7), "crema", 0.5)
        P.mat(P.ok & ((v < 2) | (v > 23) | (u > 7)), "lapis", 0.0)
        P.tono(P.ok & (v == 0), 2.0)
    Tp2 = Z(-10, 10, 0, 28, 0, 1, 846)
    Tp2.lam(2, 0, [(-9, 0, 9, 26, 0)], "turqT")
    for lado in ("frente", "atras"):
        P = Tp2.piel(lado)
        a, b = np.indices(P.n)
        u, v = np.abs(a - 9.5).astype(int), b
        P.mat(P.ok & ((u // 2 - v // 4) % 3 == 0), "crema", 0.5), P.mat(P.ok & ((v < 2) | (v > 23) | (u > 7)), "morado", 0.0)
    partes += [P_(Tp, (-12, 30, 33)), P_(Tp2, (10, 30, 33)), P_(Tp2, (-41, 34, 4), (0, 90, 0), (-41, 34, 4)), P_(Tp, (41, 34, 4), (0, 90, 0), (41, 34, 4))]
    return partes + [P_(O.sin("abajo"))]


def puesto_pocion():
    partes = puesto(850, "turqT", "crema", alto=96, repisas=2)
    O = Z(-42, 42, 26, 92, -34, 33, 854)
    k = 0
    luces = ("luzRoja", "luzAzul", "caldo", "luzMorada")
    for y, xs in ((40, (-34, -15, 4, 23)), (58, (-30, -11, 8, 27))):
        for x in xs:
            a = (7, 9, 8, 10)[k % 4]
            frasco(O, x, y, 24, a, luces[(k + (y > 40)) % 4])
            k += 1
    frasco(O, -34, 26, -30, 9, "luzRoja"), frasco(O, 26, 26, -30, 10, "luzAzul")                   # frascos en el mostrador
    cajitas(O, [(-8, 26, -31, 14, 10, 12, "hierro", -0.5), (-9, 36, -32, 16, 2, 14, "hierro", 1.0), (-6, 37, -29, 10, 1, 8, "caldo")])   # caldero chico
    cajitas(O, [(12, 26, -30, 8, 2, 10, "papel", 0.5)])
    O.esconder("atras", np.broadcast_to(O.xyz()[2] >= 20, O.m.shape))      # los frascos de la repisa van pegados a la tabla
    return partes + [P_(O.sin("abajo"))]


def puesto_barro():
    partes = puesto(860, "naranjaT", "crema")
    O = Z(-42, 42, 26, 62, -34, 33, 864)
    def vasija(x, y, z, w, h, mat="barro", t=0.0, cuello=True):
        O.cj(x, y, z, x + w, y + h, z + w, mat, t)
        if cuello:
            O.cj(x + 1, y + h, z + 1, x + w - 1, y + h + 3, z + w - 1, mat, t + 1.0)
    for x, y, z, w, h, mat, t, c in ((-37, 26, -31, 10, 10, "barro", 0, 1), (-24, 26, -30, 7, 6, "barro", 0.8, 0), (-14, 26, -31, 8, 12, "naranjaT", -0.5, 1), (24, 26, -31, 11, 8, "barro", 0.4, 1),
                                     (-36, 40, 23, 7, 9, "barro", 0.5, 1), (-24, 40, 23, 6, 6, "crema", 0, 0), (12, 40, 23, 7, 11, "barro", -0.3, 0), (24, 40, 23, 6, 5, "turqT", 0, 0), (32, 40, 23, 6, 8, "barro", 0.6, 0)):
        vasija(x, y, z, w, h, mat, t, c)
    fig_jaguar(O, 0, 26, -30), fig_tucan(O, 12, 26, -29), fig_jaguar(O, -12, 40, 23)
    X, Y, Zz = O.xyz()
    s = sel(O, "barro")
    O.t[s & np.broadcast_to(((Y - 26) % 14 == 4) | ((Y - 26) % 14 == 6), O.m.shape)] += 2.2      # franjas claras pintadas
    O.t[s & np.broadcast_to(((Y - 26) % 14 == 5), O.m.shape) & np.broadcast_to((X + Zz) % 2 == 0, O.m.shape)] -= 2.5
    V = Z(-8, 8, 0, 22, -8, 8, 865)                               # jarrón grande en el piso
    V.cj(-5, 0, -5, 5, 4, 5, "barro", -0.5), V.cj(-7, 4, -7, 7, 14, 7, "barro"), V.cj(-4, 14, -4, 4, 18, 4, "barro", -0.5), V.cj(-6, 18, -6, 6, 20, 6, "barro", 1)
    X, Y, Zz = V.xyz()
    s = sel(V, "barro")
    V.t[s & np.broadcast_to((Y == 7) | (Y == 11), V.m.shape)] += 2.2
    V.t[s & np.broadcast_to((Y > 7) & (Y < 11), V.m.shape) & np.broadcast_to(((X + Zz) // 2 + Y) % 2 == 0, V.m.shape)] -= 2.0
    partes += [P_(V.sin_piso(), (-30, 0, 4))]
    return partes + [P_(O.sin("abajo"))]


def costales():
    L = zc(64, 44, 48, 870)
    r = L.r
    for x, z, w, d, h, t in ((-30, -8, 18, 16, 20, 0), (-10, -2, 18, 16, 24, 0.5), (-22, 6, 16, 14, 34, -0.3)):
        L.cj(x, 0, z, x + w, h - 3, z + d, "parche", t), L.cj(x + 2, h - 3, z + 2, x + w - 2, h, z + d - 2, "parche", t + 0.8), L.cj(x + w // 2 - 2, h, z + d // 2 - 2, x + w // 2 + 2, h + 3, z + d // 2 + 2, "parche", t - 1)
    L.cj(-28, 0, -24, -12, 10, -10, "palma", -0.5), L.cj(-27, 10, -23, -13, 12, -11, "naranjaT", 0.5)       # canasta de naranjas
    L.cj(-6, 0, -22, 8, 8, -8, "palma", 0), L.cj(-5, 8, -21, 7, 10, -9, "rojoG", 0.5)
    moteado(L, r, ("parche",), 2, 0.6)
    X, Y, Zz = L.xyz()
    s = sel(L, "palma")
    L.t[s] += np.broadcast_to(np.where((X + Y + Zz) % 3 == 0, -1.8, 0.5), L.m.shape)[s]
    s = sel(L, "naranjaT", "rojoG")
    L.t[s] += np.broadcast_to(np.where((X // 3 + Zz // 3) % 2 == 0, -1.2, 0.6) + 0 * Y, L.m.shape)[s]
    P = L.piel("frente")
    a, b = np.indices(P.n)
    P.tono(P.mats("parche") & ((b - P.c0[1]) % 9 == 5), -1.6)
    H = huacal(871, [(-10, -6, 6, 5, "verdeT", 0, None), (-3, -6, 6, 5, "verdeT", 0.6, None), (4, -6, 6, 5, "petalo", 0, None), (-9, 1, 5, 4, "rojoG", 0, None), (4, 1, 6, 4, "rojoG", 0.6, None)], 24, 16, 12)
    return [P_(L.sin_piso()), P_(H, (20, 0, -14), (0, 14, 0), (20, 0, -14))]


def farolito(L, x, y, z, w=6, h=8, tapa="lona"):
    """Farol de papel encendido (cálido) con tapas."""
    L.cj(x, y, z, x + w, y + h, z + w, "ambar")
    L.cj(x + 1, y + h, z + 1, x + w - 1, y + h + 2, z + w - 1, tapa, 0.5), L.cj(x + 1, y - 2, z + 1, x + w - 1, y, z + w - 1, tapa, -0.5)


def poste_farol():
    L = Z(-9, 10, 0, 112, -9, 10, 880)
    r = L.r
    L.cj(-7, 0, -7, 7, 8, 7, "piedra"), L.cj(-5, 8, -5, 5, 13, 5, "piedra", 0.4)
    L.cj(-2, 13, -2, 2, 106, 2, "miel"), L.cj(-3, 106, -3, 3, 112, 3, "miel", 1.0)
    L.cj(2, 90, -1, 9, 92, 1, "miel", 0.5)                        # brazo
    veta(L, r, "miel", 1, 0.7)
    X, Y, Zz = L.xyz()
    s = sel(L, "miel") & (Y > 20) & (Y < 88)
    L.t[s & np.broadcast_to((Y % 12 == 0), L.m.shape)] -= 2.0     # labrado: anillos y rombos
    L.t[s & np.broadcast_to((Y % 12 == 1), L.m.shape)] += 1.2
    L.t[s & np.broadcast_to((Y % 12 == 6), L.m.shape) & np.broadcast_to((X + Zz) % 2 == 0, L.m.shape)] -= 1.6
    L.m[sel(L, "miel") & np.broadcast_to((Y >= 97) & (Y < 101), L.m.shape) & (np.abs(X + 0.5) < 3) & (np.abs(Zz + 0.5) < 3)] = NUM["oro"]   # el aro del gancho (y = 12.4)
    piedra_vieja(L, r, musgo=0.6, tapa=0, alto=5)
    L.lam(2, 0, [(6, 86, 7, 90, -1)], "parche")
    farolito(L, 3, 76, -3, 6, 8)
    return [P_(L.sin_piso())]


def guirnalda():
    L = Z(-104, 104, 72, 101, -3, 3, 885)
    cols = ("lona", "petalo", "turqT", "verdeT", "morado")
    L.lam(2, 0, [(-104, 98, -103, 99, 0)], "parche")
    k = 0
    for i in range(13):
        x0 = -104 + 16 * i
        xe = max(abs(x0), abs(x0 + 16))
        y = int(round(83 + 16 * (xe / 104) ** 2))
        L.lam(2, 0, [(x0, y, x0 + 16, y + 1, -0.5 if i % 2 else 0.5)], "parche")
        xm = x0 + 8
        if i in (1, 4, 8, 11):
            L.cj(xm - 2, y - 7, -2, xm + 3, y - 1, 3, "ambar"), L.cj(xm - 1, y - 9, -1, xm + 2, y - 7, 2, "lona", -0.5)
        else:
            L.lam(2, 0, [(xm - 5, y - 3, xm + 5, y, 0.4), (xm - 3, y - 6, xm + 3, y - 3, 0), (xm - 1, y - 9, xm + 1, y - 6, -0.6)], cols[k % 5])
            k += 1
    return [P_(L)]


def tablero():
    L = Z(-44, 44, 0, 116, -12, 12, 890)
    r = L.r
    for sx in (-1, 1):
        L.cj(min(sx * 38, sx * 33), 0, -3, max(sx * 38, sx * 33), 100, 3, "miel", -0.4)
        L.cj(min(sx * 39, sx * 32), 0, -10, max(sx * 39, sx * 32), 4, 10, "piedra", 0)
    L.cj(-36, 14, -2, 36, 100, 2, "miel")                         # el tablero
    L.cj(-30, 20, -3, 29, 97, -2, "pergamino")                    # el pergamino liso: 7.4 × 9.6, centro a y = 7.3
    for k, (a, y) in enumerate(((44, 100), (38, 104), (32, 108))):  # techito de tejas
        L.cj(-a, y, -12 + 3 * k, a, y + 4, 12 - 3 * k, "tejaR")
    L.cj(-28, 112, -2, 28, 115, 2, "tejaR", 1.0)
    pinta_teja(L, "tejaR", 100, 4, r, 6)
    for lado in ("frente", "atras"):
        tablas(L.piel(lado), r, 8, mats=("miel",))
    veta(L, r, "miel", 1, 0.5)
    piedra_vieja(L, r, musgo=0.5, tapa=0, alto=4)
    P = L.piel("frente")
    P.tono((P.rect(-32, 18, 31, 99) & ~P.rect(-30, 20, 29, 97)) & P.mats("miel"), -2.0)   # sombra alrededor del pergamino
    # notitas clavadas (sin letras), listones y farol
    for a, b, w, h, t in ((-36, 78, 5, 7, 0.5), (-36, 52, 5, 6, -0.3), (30, 60, 5, 7, 0.3), (30, 30, 5, 6, 0.6), (-20, 15, 7, 4, 0.4), (8, 15, 6, 4, -0.2)):
        Mn = P.rect(a, b, a + w, b + h) & P.mats("miel")
        P.mat(Mn, "papel", t)
        P.mat(P.rect(a + w // 2, b + h - 2, a + w // 2 + 1, b + h - 1) & P.mats("papel"), "lona", 1.0)
    L.lam(2, -3, [(-35, 84, -32, 98, 0.5), (-35, 80, -34, 84, -0.5)], "lona", lados=("frente",))
    L.lam(2, -3, [(31, 80, 34, 98, 0.5), (33, 76, 34, 80, -0.5)], "turqT", lados=("frente",))
    L.lam(2, -3, [(31, 40, 34, 52, 0.5)], "petalo", lados=("frente",))
    L.lam(2, -8, [(-41, 92, -40, 100, -1)], "parche")
    farolito(L, -44, 82, -11, 6, 8)
    return [P_(L.sin_piso())]


def senal():
    L = Z(-28, 28, 0, 96, -10, 10, 895)
    r = L.r
    L.cj(-6, 0, -6, 6, 5, 6, "piedra"), L.cj(-3, 5, -3, 3, 90, 3, "miel"), L.cj(-4, 90, -4, 4, 93, 4, "miel", 1), L.cj(-2, 93, -2, 2, 96, 2, "miel", 1.5)
    veta(L, r, "miel", 1, 0.7)
    piedra_vieja(L, r, musgo=0.5, tapa=0, alto=5)
    tab = ((70, -4, 22, 1), (54, -22, 4, -1), (38, -4, 20, 1))
    for y, x0, x1, s in tab:                                      # tres tablas en flecha
        L.cj(x0, y, -5, x1, y + 10, -3, "miel", 0.6)
        e = x1 if s > 0 else x0
        L.cj(min(e, e + 2 * s), y + 2, -5, max(e, e + 2 * s), y + 8, -3, "miel", 0.6), L.cj(min(e + 2 * s, e + 4 * s), y + 4, -5, max(e + 2 * s, e + 4 * s), y + 6, -3, "miel", 0.6)
    P = L.piel("frente")
    for y, x0, x1, s in tab:
        Mt = P.rect(x0 - 4, y, x1 + 4, y + 10) & P.mats("miel")
        a, b = np.indices(P.n)
        P.tono(Mt & (((b - P.c0[1]) == y) | ((b - P.c0[1]) == y + 9)), -1.8)
        P.tono(Mt & ((b - P.c0[1]) == y + 5), -0.8)
    cx = 9                                                        # un templo (escalones), una llama y una hoja: dibujitos en lugar de letras
    for a0, b0, a1, b1 in ((cx - 5, 72, cx + 5, 74), (cx - 3, 74, cx + 3, 76), (cx - 1, 76, cx + 1, 78)):
        P.mat(P.rect(a0, b0, a1, b1), "crema", 1.5)
    cx = -10
    for a0, b0, a1, b1, m, t in ((cx - 2, 56, cx + 2, 58, "florR", 0), (cx - 3, 58, cx + 3, 60, "florR", 1), (cx - 2, 60, cx + 1, 62, "petalo", 1), (cx - 1, 62, cx, 63, "petalo", 2), (cx - 1, 57, cx + 1, 59, "petalo", 2)):
        P.mat(P.rect(a0, b0, a1, b1), m, t)
    cx = 8
    for a0, b0, a1, b1, t in ((cx - 4, 42, cx - 2, 44, 0), (cx - 3, 41, cx + 1, 45, 0.5), (cx, 40, cx + 3, 46, 1), (cx + 3, 42, cx + 5, 44, 1.5)):
        P.mat(P.rect(a0, b0, a1, b1), "verdeT", t)
    P.tono(P.rect(cx - 4, 43, cx + 5, 44), 1.8)
    return [P_(L.sin_piso())]


def mosaico():
    """Un cuarto del mosaico (x 0…144, z −144…0); se pone cuatro veces girado 90°."""
    Q = Z(-2, 144, 0, 2, -144, 2, 900)
    r = Q.r
    X, Y, Zz = Q.xyz()
    for i in range(18):
        for j in range(18):
            cx, cz = 8 * i + 4, -(8 * j + 4)
            d = np.hypot(cx, cz)
            if d > 142 or (d > 124 and r.random() < 0.22):
                continue
            k = int(d // 8)
            # anillos: gema · oro · crema · cenefa escalonada turquesa/crema · crema · turquesa · oro · piedra gastada
            mat = "oro" if k < 5 else "crema" if k < 7 else "cenefa" if k < 10 else "crema" if k < 11 else "turqT" if k < 13 else "oro" if k < 15 else "piedra"
            t = float(r.choice([-0.5, -0.2, 0, 0.2, 0.5]))
            if mat == "cenefa":
                diente = int(np.degrees(np.arctan2(-cz, cx)) // 11.25) % 2      # almenas rectas: ni diagonales ni brazos
                mat = "turqT" if k == 7 or (k == 8 and diente == 0) else "crema"
            if mat == "crema":
                t -= 1.2                                        # crema apagada: contraste moderado
            if mat == "oro":
                t -= 0.6
            Q.cj(8 * i, 0, -8 * j - 8, 8 * i + 8, 2, -8 * j, mat, t)
    s = Q.m > 0
    junta = np.broadcast_to((X % 8 == 0) | ((-Zz - 1) % 8 == 7), Q.m.shape)
    Q.t[s & junta] -= 1.3
    Q.t[s & np.broadcast_to((X % 8 == 1) & ((-Zz - 1) % 8 < 7), Q.m.shape)] += 0.4
    u, v = X + 0.5, -Zz - 0.5                                    # la gema facetada del centro (rombo)
    g = np.broadcast_to((u + v) < 28, Q.m.shape) & s
    Q.m[g] = NUM["joyaB"]
    Q.t[g] = np.broadcast_to(np.where((u + v) < 10, 2.2, np.where(u > v, 0.6, -0.6)) + np.where(np.abs((u + v) - 10) < 1, -1.5, 0) + np.where((u + v) > 25, -1.8, 0) + np.where(np.abs(u - v) < 1, 1.2, 0), Q.m.shape)[g]
    aro = np.broadcast_to(((u + v) >= 28) & ((u + v) < 33), Q.m.shape) & s
    Q.m[aro] = NUM["piedra"]
    Q.t[aro] = -1.0
    tapete(Q.piel("arriba"), r, 0.12, sobre=("piedra", "crema"))
    forro(Q)
    return [P_(Q.sin("abajo"), (0, 0, 0), (0, g_, 0), (0, 0, 0)) for g_ in (0, 90, 180, 270)]


def orilla_losa():
    L = Z(-32, 32, 0, 5, -16, 16, 905)
    r = L.r
    L.cj(-32, 0, -4, 32, 3, 16, "piedra")
    L.cj(-32, 0, -10, -14, 3, -4, "piedra", 0.3), L.cj(-8, 0, -14, 9, 2, -4, "piedra", -0.3), L.cj(15, 0, -10, 32, 3, -4, "piedra", 0.3), L.cj(-26, 3, 2, -8, 4, 16, "piedra", 0.5), L.cj(6, 3, 6, 24, 4, 16, "piedra", 0.5)
    sillares(L.piel("arriba"), r, 10, (10, 18), ("piedra",))
    for lado in CUATRO:
        P = L.piel(lado)
        P.tono(P.ok, -1.0)
    tapete(L.piel("arriba"), r, 0.25, orilla=1.0)
    L.lam(1, 0, [(-14, -12, -8, -4, 0.5), (9, -13, 15, -4, 1.0), (-4, -16, 3, -14, 0), (-30, -13, -22, -10, 1), (20, -14, 28, -10, 0.3)], "hoja", lados=("arriba",))
    return [P_(L.sin("abajo", "atras"))]


def banca():
    L = Z(-32, 32, 0, 29, -12, 12, 910)
    r = L.r
    L.cj(-30, 0, -8, -18, 13, 9, "piedra"), L.cj(18, 0, -8, 30, 13, 9, "piedra")
    L.cj(-32, 13, -11, 32, 16, 9, "miel", 0.3)
    L.cj(-28, 16, 7, -24, 29, 10, "miel", -0.4), L.cj(24, 16, 7, 28, 29, 10, "miel", -0.4), L.cj(-32, 21, 9, 32, 28, 11, "miel", 0.5)
    piedra_vieja(L, r, musgo=0.8, tapa=0, alto=7)
    tablas(L.piel("arriba"), r, 7, mats=("miel",), horizontal=True)
    for lado in ("frente", "atras"):
        tablas(L.piel(lado), r, 100, mats=("miel",), horizontal=True)
    veta(L, r, "miel", 0, 0.6)
    return [P_(L.sin_piso())]


def jardinera():
    L = Z(-36, 36, 0, 38, -14, 14, 915)
    r = L.r
    L.cj(-36, 0, -13, 36, 14, 14, "piedra"), L.cj(-36, 14, -13, 36, 16, 14, "piedra", 0.6), L.cj(-33, 14, -10, 33, 17, 11, "tierraS", -1)
    piedra_vieja(L, r, musgo=0.8, tapa=0, alto=7)
    for x, z, w, h, flor in ((-31, -9, 12, 9, "petaloC"), (-17, -6, 10, 13, "petalo"), (-6, -9, 12, 8, "petaloB"), (7, -7, 11, 15, "petaloC"), (19, -9, 12, 10, "petalo"), (-26, 1, 10, 12, "petaloB"), (-2, 2, 12, 20, "petaloC"), (14, 1, 12, 11, "petaloB")):
        b = L.cj(x, 17, z, x + w, 17 + h, z + 8, "hoja")
        zz = np.s_[b[0]:b[3], b[1]:b[4], b[2]:b[5]]
        g = gordo(r, L.m[zz].shape, 2)
        L.t[zz] = np.where(g > 0.75, 2, np.where(g < 0.25, -1.5, 0))
        yy = np.arange(b[4] - b[1])[None, :, None]
        f = (g > 0.5) & (yy >= (b[4] - b[1]) * 0.45)
        L.m[zz] = np.where(f, NUM[flor], L.m[zz])
        L.t[zz] = np.where(f, np.where(g > 0.8, 1.5, 0.3), L.t[zz])
    return [P_(L.sin_piso())]


def cuadritos(L, mat="agua", paso=4, f=1.0, sem=7, eje=0):
    """Agua tranquila: rayitas de 3 a 8 de largo por 1 de alto (a lo largo de `eje`: 0 = X, 2 = Z), brillos casi blancos en ~2 % y
    más oscura junto a la piedra. (`paso` ya no se usa; se queda por las llamadas viejas.)"""
    s = sel(L, mat)
    n = L.m.shape
    na, nb = (n[0], n[2]) if eje == 0 else (n[2], n[0])
    r = np.random.default_rng(sem)
    T = np.zeros((na, nb), np.float32)
    for b in range(nb):
        a = int(r.integers(0, 6))
        while a < na:
            largo = int(r.integers(3, 9))
            q = r.random()
            t = 1.0 if q < 0.30 else -1.0 if q < 0.55 else 0.0
            T[a:a + largo, b] = t
            if q > 0.975:                                         # brillo: 2 o 3 pixeles casi blancos
                T[a:a + int(r.integers(2, 4)), b] = 3.0
            a += largo + int(r.integers(1, 5))
    T = T if eje == 0 else T.T
    L.t[s] += np.broadcast_to(T[:, None, :] * f, n)[s]
    otro = (L.m > 0) & ~s                                         # orilla: dos cubitos más oscuros donde pega la piedra
    cerca1 = np.zeros(n, bool)
    cerca2 = np.zeros(n, bool)
    pad = np.pad(otro, ((2, 2), (0, 0), (2, 2)))                  # con margen, para que `correr` no dé la vuelta
    for e in (0, 2):
        for d in (1, -1):
            cerca1 |= correr(pad, e, d)[2:-2, :, 2:-2]
            cerca2 |= correr(pad, e, 2 * d)[2:-2, :, 2:-2]
    L.t[s & cerca1] = np.minimum(L.t[s & cerca1], 0) - 1.2
    L.t[s & cerca2 & ~cerca1] = np.minimum(L.t[s & cerca2 & ~cerca1], 1.0) - 0.6


def estanque():
    """Medio estanque (x ≥ 0); la otra mitad es la misma girada 180°."""
    c = 8
    H = Z(-2, 120, 0, 14, -88, 88, 920)
    r = H.r
    def f(x, z):
        th = np.arctan2(z / 88.0, x / 132.0)
        return (x / 132.0) ** 2 + (z / 88.0) ** 2 + 0.08 * np.sin(2 * th + 0.6) + 0.05 * np.sin(4 * th + 1.9)
    for i in range(0, 120, c):
        for j in range(-88, 88, c):
            v = f(i + c / 2, j + c / 2)
            if v < 0.62:
                H.cj(i, 0, j, i + c, 7, j + c, "agua")
            elif v < 0.96:
                H.cj(i, 0, j, i + c, 10, j + c, "piedra", float(r.choice([-0.4, 0, 0.4])))
    for x, z, w, d, h in ((40, -80, 16, 8, 13), (104, 24, 8, 16, 13)):   # piedras más altas en la orilla
        if H.m[H.b(x, 0, z, x + 1, 1, z + 1)[0], 0, H.b(x, 0, z, x + 1, 1, z + 1)[2]] == NUM["piedra"]:
            H.cj(x, 10, z, x + w, h, z + d, "piedra", 0.5)
    sillares(H.piel("arriba"), r, 9, (8, 14), ("piedra",))
    for lado in CUATRO:
        sillares(H.piel(lado), r, 6, (8, 14), ("piedra",))
        escurre(H.piel(lado), r, (0, 1, 2, 3))
    tapete(H.piel("arriba"), r, 0.3, orilla=1.0)
    H.t[sel(H, "agua")] = 0                                      # (el escurrido de los lados manchaba la columna de la costura)
    cuadritos(H, "agua", 4, 1.0)
    i0, k0 = H.b(0, 0, 0, 1, 1, 1)[0], H.b(0, 0, 0, 1, 1, 1)[2]      # junto a la costura (x < 10) el agua es espejo en z: así las rayitas siguen de largo en la otra mitad
    H.t[i0:i0 + 10, :8, :k0] = H.t[i0:i0 + 10, :8, :k0 - 1 + (H.m.shape[2] - k0 - k0 + 1):][:, :, ::-1][:, :, :k0] if False else H.t[i0:i0 + 10, :8, k0:][:, :, ::-1][:, :, -k0:]
    X, Y, Zz = H.xyz()
    s = sel(H, "agua")
    sol = H.m > 0
    # nenúfares y una flor de loto (por mitad: dos en el estanque entero)
    H.lam(1, 7, [(30, -40, 42, -28, 0.5), (60, 10, 74, 22, 0), (18, 30, 28, 40, 1), (70, -24, 80, -14, 0.6)], "hoja", lados=("arriba",))
    P = H.piel("arriba")
    a, b = np.indices(P.n)
    Mh = P.mats("hoja") & ~P.mats("piedra")
    P.tono(Mh & ((a + b) % 5 == 0), 1.6)
    H.cj(63, 8, 12, 71, 10, 20, "petaloC", -1), H.cj(65, 10, 14, 69, 12, 18, "petaloC", 1), H.cj(66, 12, 15, 68, 13, 17, "petalo", 1)
    forro(H, z=False)
    H.sin("abajo")
    return [P_(H), P_(H, (0, 0, 0), (0, 180, 0), (0, 0, 0))]


def cabeza_jaguar(sem=931, mat="piedra"):
    """Cabeza de jaguar de piedra mirando a −Z, origen atrás al centro."""
    J = Z(-10, 10, -8, 12, -16, 0, sem)
    J.cj(-8, -6, -10, 8, 8, 0, mat), J.cj(-5, -6, -15, 5, 2, -10, mat, 0.4)             # cráneo y hocico
    J.cj(-8, 8, -4, -4, 11, -1, mat, 0.6), J.cj(4, 8, -4, 8, 11, -1, mat, 0.6)          # orejas
    J.quita(-3, -6, -15, 3, -3, -10)                                                   # boca abierta
    r = J.r
    moteado(J, r, (mat,), 2, 0.6)
    P = J.piel("frente")
    P.tono(P.rect(-7, 2, -3, 5) | P.rect(3, 2, 7, 5), -3.2)                             # ojos hundidos
    P.mat(P.rect(-6, 3, -4, 4) | P.rect(4, 3, 6, 4), "oro", 2)
    P.tono(P.rect(-2, -1, 2, 2), -2.0)                                                 # nariz
    P.mat(P.rect(-5, -5, -3, -3) | P.rect(3, -5, 5, -3), "tallo", 1)                    # colmillos
    for lado in ("der", "izq", "arriba"):
        Pq = J.piel(lado)
        a, b = np.indices(Pq.n)
        Pq.tono(Pq.ok & ((a * 3 + b * 5) % 7 == 0), -1.8)                               # manchas talladas
    return J.sin("atras")


def tucan(sem=932):
    T = Z(-4, 4, 0, 16, -12, 8, sem)
    T.cj(-3, 2, -3, 3, 10, 4, "lapis", -2.0), T.cj(-3, 8, -5, 3, 14, 1, "lapis", -1.5)           # cuerpo y cabeza
    T.cj(-3, 5, -4, 3, 10, -3, "tallo", 1), T.cj(-2, 9, -11, 2, 13, -5, "naranjaT", 1.0), T.cj(-2, 9, -12, 2, 11, -11, "rojoG", 0)   # pechera y pico
    T.cj(-1, 0, 3, 1, 4, 8, "lapis", -2.5), T.cj(-2, 0, -1, -1, 2, 1, "naranjaT", -1), T.cj(1, 0, -1, 2, 2, 1, "naranjaT", -1)
    X, Y, Zz = T.xyz()
    T.t[sel(T, "naranjaT") & np.broadcast_to((Y == 11), T.m.shape) & (Zz < -5)] += 1.5
    for lado in ("der", "izq"):
        P = T.piel(lado)
        P.mat(P.rect(-3, 11, -2, 12), "tallo", 2)                                        # ojo
    return T


def fuente():
    """Tres platos de ocho lados (dos cuadrantes distintos, cada uno dos veces), cabeza de jaguar que echa agua hacia −Z y tucán arriba."""
    partes = []
    for eje, giros in ((0, (0, 180)), (2, (90, 270))):
        Q, C = cuarto_fuente(eje)
        for g in giros:
            partes += [P_(Q, (0, 0, 0), (0, g, 0), (0, 0, 0)), P_(C, (0, 0, 0), (0, g, 0), (0, 0, 0))]
    J = cabeza_jaguar()
    A = Z(-3, 3, 9, 30, -30, -14, 933)                            # chorro de la boca
    A.cj(-2, 24, -22, 2, 26, -14, "agua", 1.0), A.cj(-2, 18, -26, 2, 26, -22, "agua", 1.0), A.cj(-2, 9, -29, 2, 20, -26, "agua", 1.0)
    X, Y, Zz = A.xyz()
    A.t[sel(A, "agua") & np.broadcast_to((X == -1) | (X == 0), A.m.shape)] = 2.0
    A.t[sel(A, "agua") & np.broadcast_to(Y < 12, A.m.shape)] = 3.0
    T = tucan()
    return partes + [P_(J, (0, 30, -9)), P_(A.sin("abajo")), P_(T, (0, 80, 1))]


def capibara():
    L = Z(-16, 16, 0, 26, -20, 28, 940)
    L.cj(-12, 0, -2, 12, 19, 26, "pelo")                                                          # ancas
    bisel(L, -12, 0, -2, 12, 19, 26, 3)
    L.cj(-9, 17, 0, 9, 21, 22, "pelo")                                                            # lomo redondo
    L.cj(-10, 0, -12, 10, 22, 2, "pelo")                                                          # pecho alzado
    bisel(L, -10, 0, -12, 10, 22, 2, 2)
    L.cj(-7, 20, -9, 7, 24, 0, "pelo")
    L.cj(-9, 0, -17, -4, 6, -11, "pelo"), L.cj(4, 0, -17, 9, 6, -11, "pelo")                        # manos
    L.cj(-15, 0, 4, -11, 7, 18, "pelo"), L.cj(11, 0, 4, 15, 7, 18, "pelo")                          # patas dobladas
    pelaje(L)
    P = L.piel("frente")
    P.tono(P.rect(-9, 0, -4, 2) | P.rect(4, 0, 9, 2), -2.2)                                        # deditos
    P.tono(P.rect(-6, 5, 6, 17) & P.mats("pelo"), 0.9)                                             # pecho claro
    return [P_(L.sin_piso())]


def capibara_cabeza():
    """La cabeza, con su origen donde gira el cuello; va en (0, 2.6, −1.25) studs del cuerpo."""
    L = Z(-10, 10, -4, 17, -22, 3, 941)
    L.cj(-9, -3, -12, 9, 10, 2, "pelo")                                                           # cabezota
    L.quita(-9, 8, -12, -7, 10, 2), L.quita(7, 8, -12, 9, 10, 2), L.quita(-9, -3, 0, -7, 10, 2), L.quita(7, -3, 0, 9, 10, 2)
    L.cj(-6, -3, -21, 6, 6, -12, "pelo")                                                          # hocico cuadrado, más angosto
    L.quita(-6, 4, -21, -4, 6, -19), L.quita(4, 4, -21, 6, 6, -19)
    L.cj(-9, 8, -3, -6, 12, 0, "pelo"), L.cj(6, 8, -3, 9, 12, 0, "pelo")                           # orejitas
    pelaje(L, 0.0, 1.2)
    L.cj(-3, 10, -10, 4, 15, -3, "naranjaT", 0.6), L.cj(0, 15, -7, 2, 17, -5, "hoja", 1.5), L.cj(2, 15, -7, 4, 16, -5, "hoja", 0.5)     # la naranja con su hojita
    cara_capi(L, 9, 6, -3, 6, 10, -21, -12)
    X, Y, Zz = L.xyz()
    s = sel(L, "naranjaT")
    L.t[s & np.broadcast_to(((X + Zz) % 3 == 0) & (Y % 2 == 0), L.m.shape)] -= 0.8
    L.t[s & np.broadcast_to(Y >= 14, L.m.shape)] += 0.8
    for lado in ("der", "izq"):
        P = L.piel(lado)
        P.tono(P.rect(-3, 9, 0, 11), -2.2)                                                        # hueco de la oreja
    return [P_(L)]


def capibara_bebe():
    L = Z(-9, 9, 0, 20, -15, 14, 945)
    L.cj(-7, 0, -3, 7, 11, 13, "pelo")                                                            # cuerpito echado
    bisel(L, -7, 0, -3, 7, 11, 13, 2)
    L.cj(-7, 3, -9, 7, 15, -1, "pelo")                                                            # cabeza
    L.quita(-7, 13, -9, -6, 15, -1), L.quita(6, 13, -9, 7, 15, -1)
    L.cj(-4, 3, -14, 4, 10, -9, "pelo")                                                           # hocico
    L.cj(-7, 14, -4, -5, 17, -2, "pelo"), L.cj(5, 14, -4, 7, 17, -2, "pelo")
    L.cj(-5, 0, -8, -2, 3, -4, "pelo"), L.cj(2, 0, -8, 5, 3, -4, "pelo")
    pelaje(L, 0.2, 1.4)
    cara_capi(L, 7, 4, 3, 7, 12, -14, -9)
    return [P_(L.sin_piso())]


def guacamaya():
    L = Z(-8, 8, 0, 28, -12, 23, 950)
    L.cj(-8, 6, -2, 8, 8, 1, "tronco", 0)                         # la percha
    L.cj(-4, 8, -4, 4, 20, 4, "rojoG"), L.cj(-4, 17, -8, 4, 26, 1, "rojoG", 0.5)                    # cuerpo y cabeza
    L.cj(-2, 16, -11, 2, 22, -8, "tallo", 0.5), L.cj(-2, 16, -11, 2, 18, -9, "coco", -1)            # pico
    L.cj(-6, 9, -2, -4, 19, 7, "petalo", 0), L.cj(4, 9, -2, 6, 19, 7, "petalo", 0)                  # alas
    L.cj(-2, 2, 4, 2, 10, 12, "rojoG", -0.5), L.cj(-2, 0, 10, 2, 5, 22, "lapis", 0)                 # cola larga
    L.cj(-2, 26, -6, 2, 27, -1, "rojoG", 1.2)
    X, Y, Zz = L.xyz()
    s = sel(L, "petalo")
    L.m[s & np.broadcast_to(Y < 13, L.m.shape)] = NUM["lapis"]
    L.t[sel(L, "petalo", "lapis") & np.broadcast_to((Zz % 3 == 0), L.m.shape)] -= 1.3
    for lado in ("der", "izq"):
        P = L.piel(lado)
        P.mat(P.rect(-7, 20, -3, 24), "tallo", 1.5), P.mat(P.rect(-6, 21, -5, 22), "coco", -2)       # cara blanca y ojo
    moteado(L, L.r, ("rojoG",), 2, 0.5)
    return [P_(L)]


def llama():
    L = Z(-18, 18, 0, 54, -18, 32, 955)
    r = L.r
    L.cj(-10, 26, -16, 10, 50, 28, "tallo", -0.5)
    for sx in (-9, 4):
        for z in (-14, 21):
            L.cj(sx, 0, z, sx + 5, 26, z + 6, "tallo", -1.0)
            L.cj(sx, 0, z - 1, sx + 5, 3, z + 6, "coco", 0)
    L.cj(-3, 40, 28, 3, 48, 31, "tallo", 0)
    L.cj(-11, 42, -8, 11, 51, 20, "lona")                                    # manta
    L.cj(-17, 29, -2, -11, 42, 12, "palma", -0.3), L.cj(11, 29, -2, 17, 42, 12, "palma", -0.3)     # canastos
    L.cj(-16, 42, -1, -12, 44, 11, "naranjaT", 0.5), L.cj(12, 42, -1, 16, 44, 11, "verdeT", 0.5)
    X, Y, Zz = L.xyz()
    s = sel(L, "tallo")
    L.t[s] += np.broadcast_to(np.where(((X // 2 + Y // 2 + Zz // 2) % 3 == 0), -1.5, 0.3), L.m.shape)[s]      # lana en rizos
    s = sel(L, "palma")
    L.t[s] += np.broadcast_to(np.where((X + Y + Zz) % 3 == 0, -1.8, 0.5), L.m.shape)[s]
    for lado in ("der", "izq", "arriba", "frente", "atras"):                 # grecas escalonadas en la manta
        P = L.piel(lado)
        Mm = P.mats("lona")
        a, b = np.indices(P.n)
        u, v = (a + 400) % 8, (b + 400) % 8
        P.mat(Mm & (((v < 2) & (u < 4)) | ((v >= 2) & (v < 4) & (u >= 2) & (u < 6)) | ((v >= 4) & (v < 6) & (u >= 4))), "petalo", 0.5)
        P.mat(Mm & (v >= 6), "turqT", 0)
    return [P_(L.sin_piso())]


def llama_cabeza():
    """Cuello y cabeza, con el origen en la base del cuello; va en (0, 6, −1.75) studs del cuerpo."""
    L = Z(-6, 6, -3, 32, -20, 2, 956)
    L.cj(-5, -2, -7, 5, 20, 1, "tallo", -0.5), L.cj(-5, 18, -14, 5, 27, 1, "tallo", 0), L.cj(-4, 18, -19, 4, 23, -14, "crema", 1.0)
    L.cj(-5, 27, -2, -3, 31, 0, "tallo", -1), L.cj(3, 27, -2, 5, 31, 0, "tallo", -1)
    L.cj(-2, 27, -9, 2, 29, -4, "lona", 0.5)                                  # borla de colores
    X, Y, Zz = L.xyz()
    s = sel(L, "tallo")
    L.t[s] += np.broadcast_to(np.where(((X // 2 + Y // 2 + Zz // 2) % 3 == 0), -1.5, 0.3), L.m.shape)[s]
    P = L.piel("frente")
    P.tono(P.rect(-2, 20, 2, 22), -3.0)
    for lado in ("der", "izq"):
        P = L.piel(lado)
        P.tono(P.rect(-12, 23, -10, 25), -4.0), P.tono(P.rect(-19, 19, -15, 20), -2.5)
    Pq = L.piel("frente")
    Pq.mat(Pq.rect(-5, 6, 5, 9), "turqT", 0), Pq.mat(Pq.rect(-5, 9, 5, 10), "petalo", 1)          # collar
    return [P_(L)]


def pozo():
    L = Z(-30, 30, 0, 88, -30, 30, 960)
    r = L.r
    L.cj(-22, 0, -22, 22, 22, 22, "piedra")
    for sx in (-1, 1):
        for sz in (-1, 1):
            L.quita(min(sx * 22, sx * 17), 0, min(sz * 22, sz * 17), max(sx * 22, sx * 17), 22, max(sz * 22, sz * 17))
    L.cj(-15, 8, -15, 15, 22, 15, "agua"), L.quita(-15, 15, -15, 15, 22, 15)
    L.cj(-25, 0, -3, -20, 64, 3, "miel", -0.3), L.cj(20, 0, -3, 25, 64, 3, "miel", -0.3), L.cj(-28, 60, -2, 28, 64, 2, "miel", 0.4)
    for k, a in enumerate((30, 23, 16, 9)):
        L.cj(-30, 64 + 6 * k, -a, 30, 70 + 6 * k, a, "palma")
    L.cj(-3, 51, -3, 3, 57, 3, "hierro", 0.5)                                 # polea
    L.cj(-5, 26, -5, 5, 36, 5, "miel", 0.5), L.cj(-6, 34, -6, 6, 36, 6, "hierro", 0)              # cubeta
    piedra_vieja(L, r, musgo=1.0, tapa=0.3, alto=7)
    pinta_palma(L, "palma", 64, 6, r)
    veta(L, r, "miel", 1, 0.6)
    cuadritos(L, "agua", 3, 0.8)
    L.t[sel(L, "agua")] -= 1.5
    L.lam(2, 0, [(-1, 36, 0, 51, 0), (-1, 57, 0, 60, 0)], "parche")
    flecos(L, 2, -30, -30, 30, 64, r, largo=(2, 5)), flecos(L, 2, 29, -30, 30, 64, r, largo=(2, 5))
    return [P_(L.sin_piso())]


def huerto():
    L = Z(-64, 64, 0, 38, -44, 44, 965)
    r = L.r
    L.cj(-60, 0, -40, 60, 2, 40, "tierraS", -1.0)
    for z0 in (-36, -20, -4, 12, 28):
        L.cj(-58, 2, z0, 58, 4, z0 + 8, "tierraS", 0.3)
    moteado(L, r, ("tierraS",), 2, 0.7)
    for x in range(-52, 40, 20):                                             # coles
        L.cj(x, 4, -35, x + 7, 9, -29, "verdeT", 0)
    for x in (-50, -26, 0):                                                  # calabazas
        L.cj(x, 4, -19, x + 9, 10, -11, "naranjaT", 0)
    for x in range(-52, 0, 18):
        L.cj(x, 4, 13, x + 7, 9, 19, "verdeT", 0.5)
    bandas(L, "naranjaT", 0, 3, -1.4)
    for z, xs in ((-2, (-48, -16, 16, 48)), (32, (-48, -16, 50))):   # maíz
        for x in xs:
            L.lam(2, z + 2, [(x - 1, 4, x + 3, 30, 0)], "junco")
    # cerquita baja
    for eje, k, a0, a1 in ((2, -43, -62, 62), (2, 42, -62, 62), (0, -63, -43, 43), (0, 62, -43, 43)):
        rs = [(a0, 6, a1, 8, 0.5), (a0, 12, a1, 14, 0.5)] + [(a0, 0, a0 + 3, 16, -0.4), (a1 - 3, 0, a1, 16, -0.4)]
        L.lam(eje, k, rs, "miel")
    # espantapájaros chiquito y simpático, con los brazos caídos
    x, z = 30, 14
    L.cj(x - 1, 0, z - 1, x + 1, 14, z + 1, "miel", -0.5)
    L.cj(x - 5, 12, z - 3, x + 5, 24, z + 3, "lona", 0), L.cj(x - 4, 24, z - 3, x + 4, 31, z + 3, "parche", 0.8)
    L.cj(x - 8, 11, z - 2, x - 5, 23, z + 2, "lona", -0.6), L.cj(x + 5, 11, z - 2, x + 8, 23, z + 2, "lona", -0.6)      # brazos caídos
    L.cj(x - 7, 31, z - 6, x + 7, 33, z + 6, "palma", 0), L.cj(x - 4, 33, z - 3, x + 4, 37, z + 3, "palma", 0.6)       # sombrero
    P = L.piel("frente", L.b(x - 8, 11, z - 6, x + 8, 37, z + 6))
    P.tono(P.rect(x - 3, 27, x - 1, 29) | P.rect(x + 1, 27, x + 3, 29), -4.0), P.tono(P.rect(x - 2, 25, x + 2, 26), -3.0)
    P.mat(P.rect(x - 2, 16, x + 1, 19), "petalo", 1), P.mat(P.rect(x + 2, 20, x + 4, 22), "turqT", 0)                   # parches
    return [P_(L.sin_piso())]


def tendedero():
    L = Z(-52, 52, 0, 68, -6, 7, 970)
    for sx in (-50, 46):
        L.cj(sx, 0, -2, sx + 4, 66, 2, "miel", -0.3), L.cj(sx - 1, 0, -6, sx + 5, 3, 6, "piedra", 0), L.cj(sx - 2, 60, -1, sx + 6, 62, 1, "miel", 0.5)
    veta(L, L.r, "miel", 1, 0.6)
    L.lam(2, 0, [(-46, 60, -30, 61, 0), (-30, 59, -10, 60, 0), (-10, 58, 10, 59, 0), (10, 59, 30, 60, 0), (30, 60, 46, 61, 0)], "parche")
    ropa = [("lona", [(-42, 42, -30, 59, 0), (-45, 52, -42, 58, -0.5), (-30, 52, -27, 58, -0.5)]),              # camisa
            ("lapis", [(-22, 36, -12, 59, 1.5), (-22, 30, -18, 36, 1.0), (-16, 30, -12, 36, 1.0)]),            # pantalón
            ("crema", [(-6, 34, 12, 58, 0.5)]),                                                                # sábana
            ("turqT", [(17, 44, 27, 59, 0), (14, 53, 17, 58, -0.5), (27, 53, 30, 58, -0.5)]),
            ("petalo", [(34, 48, 38, 60, 0), (34, 46, 40, 48, 0), (41, 49, 45, 60, 0.5)])]
    for mat, rs in ropa:
        L.lam(2, 0, rs, mat)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = np.indices(P.n)
        P.mat(P.mats("crema") & ((b - P.c0[1]) % 8 < 2) & P.rect(-6, 34, 12, 58), "morado", 0.5)
        P.tono(P.mats("lona", "lapis", "turqT", "petalo", "crema", "morado") & ((a - P.c0[0]) % 5 == 0), -0.9)
    return [P_(L.sin_piso())]


def fogon():
    C = Z(-18, 18, 0, 12, -18, 18, 975)
    r = C.r
    for x, z, w, d, h in ((-16, -8, 7, 12, 8), (-12, -16, 12, 7, 9), (2, -17, 12, 7, 7), (10, -10, 7, 12, 9), (9, 4, 8, 11, 8), (-4, 10, 12, 7, 9), (-16, 5, 8, 10, 7)):
        C.cj(x, 0, z, x + w, h, z + d, "roca", float(r.choice([-0.3, 0.3, 0.8])))
    C.cj(-9, 0, -9, 9, 2, 9, "tierraS", -2.0)                                # ceniza
    C.cj(-7, 2, -2, 7, 5, 2, "tronco", -1), C.cj(-2, 2, -7, 2, 6, 7, "tronco", 0)                   # leños apagados
    moteado(C, r, ("roca",), 2, 0.7)
    musgo_top(C, r, ("roca",), 0.7)
    C.t[sel(C, "roca")] += 1.0
    pal = poste(976, 50, 2, "tronco", 0.5).sin_piso()
    ap = np.array((0.0, 47, 0))
    tri = [viga(pal, tuple(p), tuple(ap + (np.array(p) - ap) * -0.06)) for p in ((-20.0, 1, -12), (20.0, 1, -12), (0.0, 1, 23))]
    O = Z(-7, 7, 14, 46, -7, 7, 977)                                         # la olla colgando
    O.cj(-6, 14, -6, 6, 23, 6, "hierro", -0.5), O.cj(-7, 23, -7, 7, 25, 7, "hierro", 1.0), O.cj(-5, 24, -5, 5, 25, 5, "caldoSopa", 0)
    O.lam(2, 0, [(-1, 25, 0, 45, 0)], "hierro")
    S = Z(-12, 12, 0, 16, -7, 7, 978)                                        # tronco para sentarse (asiento a y = 1.9)
    S.cj(-12, 0, -7, 12, 15, 7, "tronco"), S.quita(-12, 13, -7, 12, 15, -5), S.quita(-12, 13, 5, 12, 15, 7), S.quita(-12, 0, -7, 12, 2, -5), S.quita(-12, 0, 5, 12, 2, 7)
    veta(S, S.r, "tronco", 0, 1.0)
    for lado in ("der", "izq"):
        P = S.piel(lado)
        a, b = np.indices(P.n)
        d = np.maximum(np.abs(a - P.n[0] / 2 + 0.5), np.abs(b - 7.5)).astype(int)
        P.mat(P.ok, "miel", np.where(d % 3 == 0, -1.2, 1.4).astype(np.float32))
    sillas = [P_(S.sin_piso(), (x, 0, z), (0, g, 0), (x, 0, z)) for x, z, g in ((-34, -20, 60), (34, -20, -60), (0, 40, 0))]
    return [P_(C.sin_piso())] + tri + [P_(O)] + sillas


def muneco_pie():
    L = Z(-16, 16, 0, 13, -16, 16, 980)
    r = L.r
    L.cj(-14, 0, -14, 14, 6, 14, "piedra"), L.cj(-10, 6, -10, 10, 9, 10, "piedra", 0.5), L.cj(-5, 9, -5, 5, 11, 5, "miel", -0.5)
    for sx in (-1, 1):
        for sz in (-1, 1):
            L.quita(min(sx * 14, sx * 10), 0, min(sz * 14, sz * 10), max(sx * 14, sx * 10), 6, max(sz * 14, sz * 10))
    piedra_vieja(L, r, musgo=0.8, tapa=0.3, alto=6)
    return [P_(L.sin_piso())]


def muneco_cuerpo():
    """El muñeco: su origen es el pie del poste (va a y = 1.4 sobre MunecoPie)."""
    L = Z(-12, 12, 0, 64, -9, 9, 982)
    r = L.r
    L.cj(-2, 0, -2, 2, 18, 2, "miel", -0.3)
    L.cj(-10, 16, -6, 10, 40, 6, "parche"), L.cj(-8, 14, -5, 8, 16, 5, "palma", 0), L.cj(-6, 40, -4, 6, 43, 4, "palma", 0.5)      # costal, paja abajo y en el cuello
    L.cj(-8, 43, -6, 8, 56, 6, "parche", 0.6)                                # cabeza
    L.cj(-9, 54, -7, 9, 62, 7, "hierro", 0.3), L.cj(-10, 53, -8, 10, 55, 8, "hierro", 1.0), L.quita(5, 59, -7, 9, 62, -3)        # cubeta abollada de casco
    L.cj(-1, 62, -1, 1, 64, 1, "hierro", 1.5)
    moteado(L, r, ("parche",), 2, 0.6)
    P = L.piel("frente")
    a, b = np.indices(P.n)
    M = P.mats("parche")
    P.tono(M & ((a + b) % 4 == 0), -0.7)                                      # tejido de costal
    P.mat(P.rect(-5, 47, -1, 51), "coco", -1.0), P.mat(P.rect(-4, 48, -2, 50), "tallo", 1)             # ojo de botón grande
    P.mat(P.rect(3, 48, 6, 51), "lapis", 0), P.mat(P.rect(4, 49, 5, 50), "tallo", 1)                    # ojo de botón chico
    for k, (x, y) in enumerate(((-4, 45), (-2, 44), (0, 44), (2, 45), (4, 46))):                       # sonrisa cosida chueca
        P.tono(P.rect(x, y, x + 2, y + 1), -4.0)
    P.mat(P.rect(-6, 22, -1, 28), "lona", 0), P.tono(P.rect(-6, 22, -1, 23) | P.rect(-6, 27, -1, 28), -2)   # parche cosido
    P.mat(P.rect(2, 30, 7, 35), "turqT", 0)
    P.tono(P.rect(-10, 28, 10, 29), -2.0)                                     # cuerda de la cintura
    L.t[sel(L, "palma")] += np.where(gordo(r, L.m.shape, 1) > 0.5, 1.0, -1.2)[sel(L, "palma")]
    # brazos de palo con guantes viejos: uno arriba y otro abajo (no en cruz)
    B = Z(-2, 3, 0, 22, -2, 3, 983)
    B.cj(-1, 0, -1, 1, 16, 1, "tronco", 0.5), B.cj(-2, 15, -2, 3, 21, 3, "lona", -0.5), B.cj(-2, 15, -2, 3, 17, 3, "parche", 0.5)
    moteado(B, B.r, ("lona",), 2, 0.6)
    return [P_(L.sin("abajo")), P_(B, (9, 33, 0), (0, 0, -62), (9, 33, 0)), P_(B, (-9, 33, 0), (0, 0, 118), (-9, 33, 0))]


def diana():
    L = Z(-24, 24, 22, 72, -8, 4, 985)
    r = L.r
    for a, b in ((22, 12), (18, 18), (12, 22)):
        L.cj(-a, 46 - b, -5, a, 46 + b, 3, "palma")
    X, Y, Zz = L.xyz()
    d = np.hypot(X + 0.5, Y - 45.5) + 0 * Zz
    s = sel(L, "palma")
    L.t[s] += np.broadcast_to(np.where(d.astype(int) % 3 == 0, -1.5, 0.4), L.m.shape)[s]            # paja enrollada
    P = L.piel("frente")
    a, b = np.indices(P.n)
    dd = np.hypot(a - P.c0[0] + 0.5, b - P.c0[1] - 45.5)
    P.mat(P.ok & (dd < 17), "lona", 0.5), P.mat(P.ok & (dd < 12), "crema", 0.8), P.mat(P.ok & (dd < 6.5), "lona", 1.0)
    P.tono(P.ok & (np.abs(dd - 17) < 0.6), -1.5)
    pal = poste(986, 66, 3, "miel", -0.3).sin_piso()
    patas = [viga(pal, (-22.0, 1, -12), (-8, 64, 4)), viga(pal, (22.0, 1, -12), (8, 64, 4)), viga(pal, (0.0, 1, 15), (0, 60, 5))]
    F = Z(-1, 1, 0, 16, -1, 1, 987)                                          # flecha clavada
    F.cj(-1, 0, -1, 1, 13, 1, "tallo", -1), F.lam(2, 0, [(-3, 11, 3, 16, 0)], "lona"), F.lam(0, 0, [(-3, 11, 3, 16, 0.5)], "lona")
    return [P_(L)] + patas + [P_(F, (6, 52, -4), (-100, 0, 8), (6, 52, -4)), P_(F, (-9, 40, -4), (-80, 10, 0), (-9, 40, -4))]


def armero():
    L = Z(-40, 40, 0, 68, -12, 12, 990)
    r = L.r
    for sx in (-38, 34):
        L.cj(sx, 0, 4, sx + 4, 62, 8, "miel", -0.4), L.cj(sx - 1, 0, -10, sx + 5, 4, 10, "miel", 0)
    L.cj(-38, 14, 3, 38, 18, 9, "miel", 0.3), L.cj(-38, 50, 3, 38, 54, 9, "miel", 0.3), L.cj(-36, 4, -8, 36, 7, 4, "miel", -0.2)
    L.cj(-40, 62, 2, 40, 65, 10, "tejaR", 0)                                  # tejadito
    veta(L, r, "miel", 0, 0.6)
    pinta_teja(L, "tejaR", 62, 3, r, 6)
    # espadas de madera (sin gavilán ancho), lanza y martillo: láminas gruesas recargadas
    def espada(x, alto, t=0.0):
        L.cj(x - 2, 7, 0, x + 2, 7 + alto, 2, "miel", 1.0 + t), L.cj(x - 3, 7 + alto, 0, x + 3, 9 + alto, 2, "tronco", 0.5), L.cj(x - 1, 9 + alto, 0, x + 1, 18 + alto, 2, "lona", -0.5 + t)
    espada(-26, 30), espada(-14, 34, 0.5)
    L.cj(1, 7, 0, 3, 60, 2, "tronco", 0.8), L.cj(0, 58, 0, 4, 64, 2, "hierro", 1.0), L.cj(1, 64, 0, 3, 68, 2, "hierro", 2.0)           # lanza
    L.cj(11, 7, 0, 13, 44, 2, "tronco", 0.3), L.cj(7, 44, -1, 17, 52, 3, "piedra", 0.5)                                            # martillo
    for a, b in ((11, 5), (8, 8), (5, 11)):                                   # escudo redondo
        L.cj(27 - a, 30 - b, -2, 27 + a, 30 + b, 1, "miel", 0.4)
    P = L.piel("frente")
    a, b = np.indices(P.n)
    dd = np.hypot(a - P.c0[0] - 26.5, b - P.c0[1] - 29.5)
    Me = P.rect(16, 19, 38, 41) & P.mats("miel") & (dd < 12)
    P.mat(Me & (dd > 8.5), "hierro", 0.5), P.mat(Me & (dd < 8.5) & (dd > 4), "turqT", 0), P.mat(Me & (dd < 2.5), "oro", 1)
    return [P_(L.sin_piso())]


def valla():
    L = Z(-32, 32, 0, 34, -4, 4, 995)
    r = L.r
    L.cj(-32, 0, -3, -26, 32, 3, "tronco", 0), L.cj(-31, 32, -2, -27, 34, 2, "tronco", 1), L.cj(-3, 0, -2, 2, 28, 3, "tronco", 0.3)
    L.cj(-32, 9, -2, 32, 14, 2, "miel", 0), L.cj(-32, 20, -2, 32, 25, 2, "miel", 0.4)
    veta(L, r, "miel", 0, 0.8), veta(L, r, "tronco", 1, 0.8)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        for x in (-30, -2):
            for y in (9, 20):
                Mc = P.rect(x - 1, y, x + 5, y + 5)
                a, b = np.indices(P.n)
                P.mat(Mc, "parche", np.where((a + b) % 3 == 0, -1.5, 0.8).astype(np.float32))
    return [P_(L.sin_piso())]


def ochavo(Q, a, y0, y1, mat, tono=0.0, c=24, s=8):
    """Un cuadrante (x 0…a, z −a…0) de un plato de ocho lados: la esquina se come en escalera."""
    Q.cj(0, y0, -a, a, y1, 0, mat, tono)
    for k in range(c // s):
        Q.quita(a - c + s * k, y0, -a, a, y1, -a + s * (k + 1))


def cara_capi(L, hx, sx, y0, ys, yh, z0, zh):
    """Cara de paz: hx = medio ancho de la cabeza, sx = medio ancho del hocico; y0 = abajo, ys = alto del hocico, yh = alto de la cabeza;
    z0 = punta del hocico, zh = donde empieza la cabeza. Ojos entrecerrados en las esquinas (se ven de frente y de lado)."""
    P = L.piel("frente")
    P.tono(P.rect(-3, ys - 4, 3, ys - 1), -2.4)                                                    # nariz: manchita oscura arriba del hocico
    P.tono(P.rect(-2, ys - 3, -1, ys - 2) | P.rect(1, ys - 3, 2, ys - 2), -5.0)                    # dos hoyitos
    P.tono(P.rect(-2, y0 + 2, 2, y0 + 3), -0.9)                                                    # boca apenas insinuada
    P.tono(P.rect(-sx, y0, sx, y0 + 2) & ~P.rect(-2, y0, 2, y0 + 3), 0.5)                           # barbilla clara
    e = yh - 5
    for s in (1, -1):                                                                              # ojos, parte de frente
        a0, a1 = sorted((s * (hx - 2), s * hx))
        P.tono(P.rect(a0, e, a1, e + 2), -5.0), P.tono(P.rect(a0, e + 2, a1, e + 3), -2.2)         # ojo y párpado a la mitad
    for lado, s in (("der", 1), ("izq", -1)):
        P = L.piel(lado)
        a0, a1 = sorted((s * zh, s * (zh + 3)))
        P.tono(P.rect(a0, e, a1, e + 2), -5.0), P.tono(P.rect(a0, e + 2, a1, e + 3), -2.2)
        b0, b1 = sorted((s * (zh + 3), s * (zh + 4)))
        P.tono(P.rect(b0, e, b1, e + 1), -5.0)


def forro(L, x=True, z=True):
    """Para piezas hechas de cuartos o mitades repetidas: rellena dos cubitos escondidos más allá de la costura (x < 0, z ≥ 0)
    para que el pintor no ponga filo de luz ni cara en la unión (si no, las costuras dibujan una raya o una cruz clara)."""
    X, Y, Zz = L.xyz()
    M = np.zeros(L.m.shape, bool)
    if x:
        i0 = L.b(0, 0, 0, 1, 1, 1)[0]
        for d in (1, 2):
            L.m[i0 - d], L.t[i0 - d] = L.m[i0 + d - 1], L.t[i0 + d - 1]
        M |= np.broadcast_to(X < 0, L.m.shape)
    if z:
        k1 = L.b(0, 0, 0, 1, 1, 1)[2]
        for d in (0, 1):
            L.m[:, :, k1 + d], L.t[:, :, k1 + d] = L.m[:, :, k1 - 1 - d], L.t[:, :, k1 - 1 - d]
        M |= np.broadcast_to(Zz >= 0, L.m.shape)
    for lado in ("frente", "atras", "der", "izq", "arriba", "abajo"):
        L.esconder(lado, M)
    return L


def cuarto_fuente(eje):
    """Un cuadrante de la fuente con las rayitas del agua a lo largo de `eje` (para que giradas queden todas horizontales)."""
    Q = Z(-2, 56, 0, 84, -56, 2, 930)
    r = Q.r
    def plato(y0, a, pared, c, s, hondo, alto):
        ochavo(Q, a, y0, y0 + alto, "piedra", 0, c, s)
        Q.quita(0, y0 + alto - hondo, -a + pared, a - pared, y0 + alto, 0)
        for k in range(c // s):                                   # la pared sigue la escalera
            Q.cj(a - c + s * k - pared, y0 + alto - hondo, -a, a, y0 + alto, -a + s * (k + 1) + pared, "piedra")
        for k in range(c // s):
            Q.quita(a - c + s * k, y0, -a, a, y0 + alto, -a + s * (k + 1))
        X, Y, Zz = Q.xyz()
        w = (Q.m == 0) & np.broadcast_to((Y >= y0 + alto - hondo) & (Y < y0 + alto - 1), Q.m.shape) & np.broadcast_to((X < a - pared) & (Zz >= -a + pared), Q.m.shape)
        dentro = w.copy()
        for k in range(c // s):
            dentro &= ~np.broadcast_to((X >= a - c + s * k - pared) & (Zz < -a + s * (k + 1) + pared), Q.m.shape)
        Q.m[dentro] = NUM["agua"]
        Q.t[dentro] = 0
    plato(0, 56, 5, 24, 8, 5, 11)
    Q.cj(0, 0, -9, 9, 42, 0, "piedra", 0.3)
    plato(42, 32, 4, 12, 6, 4, 8)
    Q.cj(0, 50, -6, 6, 68, 0, "piedra", 0.3)
    plato(68, 17, 3, 6, 6, 3, 6)
    Q.cj(0, 74, -4, 4, 80, 0, "piedra", 0.5)
    for lado in ("frente", "der"):
        sillares(Q.piel(lado), r, 6, (9, 16), ("piedra",))
        escurre(Q.piel(lado), r, (0, 1, 2, 3, 4))
    sillares(Q.piel("arriba"), r, 8, (8, 14), ("piedra",))
    cuadritos(Q, "agua", eje=eje)
    # un chorro por cuadrante: sale de un pico del tazón de en medio y cae al de abajo, con su mancha clara
    Q.cj(32, 47, -12, 34, 49, -7, "piedra", 0.6)                 # el pico
    X, Y, Zz = Q.xyz()
    mancha = sel(Q, "agua") & np.broadcast_to((Y < 11) & (X >= 30) & (X < 39) & (Zz >= -14) & (Zz < -5), Q.m.shape)
    Q.t[mancha] = 1.0
    Q.t[mancha & np.broadcast_to((X >= 32) & (X < 37) & (Zz >= -12) & (Zz < -7), Q.m.shape)] = 2.0
    C = Z(34, 35, 10, 48, -11, -8, 934)                           # la caída: 3 de ancho por 1 de grueso
    C.cj(34, 10, -11, 35, 48, -8, "agua", 1.0)
    X, Y, Zz = C.xyz()
    C.t[sel(C, "agua") & np.broadcast_to(Zz == -10, C.m.shape)] = 2.0
    C.t[sel(C, "agua") & np.broadcast_to((Y % 7 == 3) & (Zz != -10), C.m.shape)] = 0.0
    C.t[sel(C, "agua") & np.broadcast_to(Y < 13, C.m.shape)] = 3.0
    forro(Q)
    return Q.sin("abajo"), C.sin("abajo", "arriba")


def frasco(O, x, y, z, a, luz, w=6):
    """Frasco de vidrio con cuello, corcho y brillo; sólo el líquido de adentro es luz (una franja más baja que el frasco)."""
    O.cj(x, y, z, x + w, y + a, z + w, "vidrio", 0.5)
    O.cj(x, y + 1, z, x + w, y + a - 2, z + w, luz)
    O.cj(x + 2, y + a, z + 2, x + 4, y + a + 1, z + 4, "vidrio", 1.5), O.cj(x + 2, y + a + 1, z + 2, x + 4, y + a + 3, z + 4, "coco", 1.5)
    X, Y, Zz = O.xyz()
    v = sel(O, "vidrio") & np.broadcast_to((X >= x) & (X < x + w) & (Zz >= z) & (Zz < z + w), O.m.shape)
    O.t[v & np.broadcast_to(Y == y + a - 1, O.m.shape) & np.broadcast_to((X == x + 1) | (Zz == z + 1), O.m.shape)] = 3.0     # brillo
    O.t[v & np.broadcast_to(Y == y, O.m.shape)] = -1.5


def pelaje(L, lomo=-0.1, panza=1.3):
    """Pelo de capibara: rayitas cortas en diagonal, lomo más oscuro y panza más clara."""
    X, Y, Zz = L.xyz()
    s = sel(L, "pelo")
    ys = np.nonzero(s.any((0, 2)))[0]
    f = np.clip((np.arange(L.m.shape[1]) - ys[0]) / max(1, ys[-1] - ys[0]), 0, 1)[None, :, None]
    L.t[s] += np.broadcast_to(panza + (lomo - panza) * f ** 1.5, L.m.shape)[s]
    for lado in ("frente", "atras", "der", "izq", "arriba"):
        P = L.piel(lado)
        a, b = np.indices(P.n)
        d = a + b
        raya = P.mats("pelo") & (d % 5 == 0) & (((a // 3) * 7 + (d // 5) * 3) % 4 < 2)
        P.tono(raya, -0.9)
        P.tono(P.mats("pelo") & (d % 5 == 2) & (((a // 4) * 5 + (d // 5)) % 5 == 0), 0.6)


def bisel(L, x0, y0, z0, x1, y1, z1, c=2, arriba=True):
    """Recorta las cuatro esquinas verticales (y las orillas de arriba) de una caja ya puesta."""
    for xa, xb in ((x0, x0 + c), (x1 - c, x1)):
        for za, zb in ((z0, z0 + c), (z1 - c, z1)):
            L.quita(xa, y0, za, xb, y1, zb)
    if arriba:
        L.quita(x0, y1 - c, z0, x0 + c, y1, z1), L.quita(x1 - c, y1 - c, z0, x1, y1, z1)


TOPES = dict(CasaA=1300, CasaB=1500, CasaC=1400, PuestoFruta=700, PuestoTela=650, PuestoPocion=700, PuestoBarro=650, Costales=300,
             Poste=170, Guirnalda=320, Tablero=420, Senal=240, MosaicoPlaza=700, OrillaLosa=110, Banca=150, Jardinera=300,
             Estanque=500, Fuente=850, Capibara=420, CapibaraCabeza=420, CapibaraBebe=200, Guacamaya=220, Llama=650, LlamaCabeza=650, Pozo=420, Huerto=600, Tendedero=260, Fogon=520,
             MunecoPie=90, MunecoCuerpo=360, Diana=260, Armero=380, Valla=130)
PIEZAS = {"CasaA": casa_a, "CasaB": casa_b, "CasaC": casa_c, "PuestoFruta": puesto_fruta, "PuestoTela": puesto_tela, "PuestoPocion": puesto_pocion, "PuestoBarro": puesto_barro, "Costales": costales,
          "Poste": poste_farol, "Guirnalda": guirnalda, "Tablero": tablero, "Senal": senal, "MosaicoPlaza": mosaico, "OrillaLosa": orilla_losa, "Banca": banca, "Jardinera": jardinera,
          "Estanque": estanque, "Fuente": fuente, "Capibara": capibara, "CapibaraCabeza": capibara_cabeza, "CapibaraBebe": capibara_bebe, "Guacamaya": guacamaya, "Llama": llama, "LlamaCabeza": llama_cabeza,
          "Pozo": pozo, "Huerto": huerto, "Tendedero": tendedero, "Fogon": fogon,
          "MunecoPie": muneco_pie, "MunecoCuerpo": muneco_cuerpo, "Diana": diana, "Armero": armero, "Valla": valla}


def hacer(carpeta="sal", solo=None):
    M = Mod("Aldea")
    for n, f in PIEZAS.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"])
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²  " + " ".join(f"{n}:{a / 1024 ** 2:.1%}" for n, a in sorted(M.areas.items(), key=lambda q: -q[1])))
    resumen(ficha, TOPES)
    return ficha


if __name__ == "__main__":
    carpeta = sys.argv[1] if len(sys.argv) > 1 else "sal"
    solo = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    hacer(carpeta, solo)
