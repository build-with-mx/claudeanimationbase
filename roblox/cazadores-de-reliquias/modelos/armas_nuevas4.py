"""El Tridente del Abismo: el arma, la Estampida del mar y su gruta.
Modelos `Armas5`, `PoderTridente` y `Gruta`.

Uso: armas_nuevas4.py [armas|poder|gruta|todo] [fotos]

`Armas5`: 16 cubitos = 1 stud. Origen = centro de la mano; las puntas a −Z, el ancho en Y.
`PoderTridente` y `Gruta`: 8 cubitos = 1 stud; cada pieza con su origen en su bisagra o en su apoyo (ver notas/armas102.md).
"""
from armas import *
import armas_nuevas2 as _B
import armas_nuevas3 as _C

fina, caja, pinta, vecino, bloques, hacer_kit, piso, con_silueta, azar3 = _B.fina, _B.caja, _B.pinta, _B.vecino, _B.bloques, _B.hacer_kit, _B.piso, _B.con_silueta, _B.azar3
cantos, hoja4, pegar, losas = _C.cantos, _C.hoja4, _C.pegar, _C.losas
CAB, PERLA = "#B8F0FF", "#D8F4FF"
for _n, _m in {
    "nacar": Material(["#343A60", "#66749E", "#A4B6DA", "#D6E4F8", "#F2F8FF", "#FFFFFF"], 3, 0.1, 0.35, 0.15, 0.6),
    "nacarR": Material(["#C89AB4", "#F4D4E2", "#FFEAF2"], 1, 0.1, 0.35, 0.15, 0.5),
    "espuma": Material(["#66749E", "#8EA2CC", "#B4C8E8", "#D6E4F8", "#F2F8FF", "#FFFFFF"], 4, 0, 0.8, 0.15, 0.5),
    "coral": Material(["#5A1830", "#A03048", "#E0605C", "#FF9484", "#FFC8B8"], 2, 0, 0.8, 0.25, 0.5),
    "hondo": Material(["#0C2844", "#164C78", "#2A86B8"], 1, 0, 0.6, 0.2, 0.5),
    "rocaAzul": Material(["#0C1424", "#18263E", "#283C5A", "#3C5678", "#587698"], 2, 0, 0.9, 0.7, 0.5),
    "mar": Material(["#0C2844", "#164C78", "#2A86B8", "#8ED8F0", "#F2F8FF"], 2, 0, 0.7, 0.2, 0.5),
    "luzCab": Material(luz=CAB, derrame=0),
    "luzPerla": Material(luz=PERLA, derrame=0),
}.items():
    material(_n, _m)


def par(a, b):
    return (a, b) if a < b else (b, a)


def piel(L):
    """Los cubitos que dan al aire por algún lado."""
    return sum(vecino(L, *d).astype(int) for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))) > 0


# ═════════════════════════ EL TRIDENTE (Armas5) ═════════════════════════
PUNTAS = ((-14, -77), (0, -83), (14, -77))        # centro en Y y hasta dónde llega cada punta


def abanico(y, z):
    """La concha de abanico de lado: angosta junto al asta y ancha donde nacen las puntas."""
    ancho = np.where(z > -38, 7, np.where(z > -42, 13, np.where(z > -47, 17, 20)))
    costilla = np.abs((y + 20) % 8 - 4) < 2                                # la orilla, en ondas: cada costilla llega más lejos
    return (z < -34) & (z > np.where(costilla, -56, -53)) & (np.abs(y) < ancho)


def tridente():
    L = Lz(16, 46, 134, (-8, -23, -86), 121)
    n = "nacar"
    caja(L, -2, 2, -2, 2, -36, 38, n, -0.5)                                # el asta
    caja(L, -3, 3, -3, 3, -10, 10, n, -2)                                  # la empuñadura…
    x, y, z = fina(L)
    fuera = np.maximum(np.abs(x), np.abs(y)) > 2
    for k, cara in enumerate(((y > 2) & (np.abs(x) < 2), (x > 2), (y < -2) & (np.abs(x) < 2), (x < -2))):      # …con su cinta en espiral: un tramo por cara, cada uno más adelante
        pinta(L, cara & ((z + 10 - 2 * k) % 8 < 2) & (np.abs(z) < 10), "familia", 0)
    caja(L, -4, 4, -4, 4, 35, 41, n, 0.5)                                  # el remate de caracola
    caja(L, -3, 3, -3, 3, 41, 44, n, 0)
    caja(L, -2, 2, -2, 2, 44, 46, n, 1)
    pinta(L, (np.floor((z * 2 + y * 0.999 + x * 0.999) / 3) % 3 == 0) & (z > 35), "nacarR", 0)
    caja(L, -3, 3, -5, 5, -36, -31, n, -1.5)                               # el cuello de la concha
    fan = np.broadcast_to(abanico(y, z), L.m.shape)
    L.forma(fan & (np.abs(x) < 4), n, 0)                                   # la concha, gorda
    for cy in (-16, -8, 0, 8, 16):                                         # sus costillas en relieve
        L.forma(fan & (np.abs(x) < 5) & (np.abs(y - cy) < 2), n, 1.2)
    pinta(L, fan & (np.abs(x) < 4), "nacarR", 1)                           # los surcos, con su brillo rosa
    pinta(L, fan & (z > -38), "nacarR", 0)                                 # la pizca rosa junto al asta
    for cy, zt in PUNTAS:                                                  # tres hojas anchas y paralelas
        caja(L, -2, 2, cy - 4, cy + 4, zt + 9, -52, n, 0.5)
        caja(L, -2, 2, cy - 3, cy + 3, zt + 4, zt + 9, n, 1)
        caja(L, -1, 1, cy - 2, cy + 2, zt, zt + 4, n, 1.5)
        pinta(L, (np.abs(y - cy) > 3) & (np.abs(y - cy) < 4) & (z < -55) & (z > zt + 9), "familia")      # el filo, con su rayita de luz
        pinta(L, (np.abs(y - cy) < 1) & (z < -55) & (z > zt + 6), tono=-0.8, sobre=(n,))      # el nervio
    caja(L, -6, 6, -3, 3, -48, -42, "rareza")                              # la perla encendida
    cantos(L, (n,), 0.8)
    return L


def tridente_d():
    """Despierto: el arrecife que le creció. Ramas de coral rosado (con su propio color) y tres perlas."""
    L = Lz(20, 56, 134, (-10, -28, -86), 122)
    c = "coral"
    puntas = []

    def rama(x0, x1, y0, y1, z0, z1, punta=True):
        caja(L, x0, x1, y0, y1, z0, z1, c, 1)
        if punta:
            puntas.append((x0, x1, y0, y1, z0))
    # por fuera de la hoja de +Y: tronco de 3 × 3 que se abre en Y; siempre con 2 cubitos de aire hasta la hoja
    rama(-2, 1, 20, 23, -60, -46, False)
    rama(-1, 1, 20, 22, -70, -60)
    rama(-1, 1, 23, 25, -58, -55, False)
    rama(-1, 1, 24, 26, -66, -57)
    # sobre la cara +X, encima de esa hoja
    rama(4, 7, 11, 14, -62, -49, False)
    rama(5, 7, 12, 14, -69, -62)
    rama(5, 7, 15, 17, -65, -58)
    # por fuera de la hoja de −Y: más baja y con la horquilla a otra altura
    rama(-1, 2, -23, -20, -56, -44, False)
    rama(0, 2, -22, -20, -64, -56)
    rama(0, 2, -26, -23, -54, -51, False)
    rama(0, 2, -27, -25, -61, -52)
    # sobre la cara −X, la más larga
    rama(-7, -4, -14, -11, -66, -50, False)
    rama(-7, -5, -14, -12, -72, -66)
    rama(-7, -5, -17, -15, -62, -55)
    for x0, x1, y0, y1, z0, z1 in ((5, 7, -6, -4, -47, -43), (5, 7, 3, 5, -41, -38), (5, 7, -17, -15, -52, -48),       # ramitas cortas sobre la concha
                                   (-7, -5, 4, 6, -48, -44), (-7, -5, -4, -2, -42, -39), (-7, -5, 14, 16, -53, -49)):
        rama(x0, x1, y0, y1, z0, z1)
    x, y, z = fina(L)
    for x0, x1, y0, y1, z0 in puntas:                                      # las puntas, claras
        en = (x > x0) & (x < x1) & (y > y0) & (y < y1)
        pinta(L, en & (z < z0 + 2), tono=2.2)
        pinta(L, en & (z >= z0 + 2) & (z < z0 + 4), tono=1.6)
    pinta(L, z > -50, mas=-0.6, sobre=(c,))                                # y el pie, más hondo
    caja(L, 5, 8, -13, -10, -47, -44, "rareza")                            # tres perlas
    caja(L, -8, -5, 10, 13, -47, -44, "rareza")
    caja(L, 5, 8, 8, 11, -42, -39, "rareza")
    return L


ARMAS5 = dict(Tridente=tridente, TridenteDespierta=tridente_d)
TOPES5 = dict(Tridente=720, TridenteDespierta=460)


def hacer_armas5(carpeta="sal"):
    M = Modelo("Armas5")
    for n, f in ARMAS5.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen(luces("Armas5", carpeta), TOPES5.get)


# ═════════════════════════ ESTAMPIDA DEL MAR (PoderTridente) ═════════════════════════
HOMBRO_C = (12, 8, -6)            # el hombro del caballo respecto a su origen, en cubitos (8 = 1 stud); el otro, en −X
RODILLA_C = (0, -24, 0)           # la rodilla respecto al hombro


def caballo():
    """Cabeza, cuello y pecho de un caballo de espuma, de frente a −Z; de la cruz para atrás, la ola que lo trae."""
    L = Lz(64, 94, 110, (-32, -2, -54), 131)
    e, m = "espuma", "mar"
    caja(L, -15, 15, 0, 12, -12, 12, e, -0.5)                              # la panza
    caja(L, -18, 18, 10, 34, -14, 12, e, 0)                                # los hombros, más anchos que el cuello
    for s in (-1, 1):                                                      # el pecho: dos masas de músculo con su canal
        a, b = par(s * 1, s * 14)
        caja(L, a, b, 12, 31, -21, -13, e, 0.6)
    caja(L, -9, 9, 28, 54, -18, 4, e, 0)                                   # el cuello, en arco
    caja(L, -7, 7, 46, 70, -24, -6, e, 0.3)
    caja(L, -7, 7, 58, 80, -34, -14, e, 0.5)                               # la frente, ancha
    caja(L, -4, 4, 42, 66, -43, -29, e, 0.8)                               # el puente de la nariz, angosto
    caja(L, -6, 6, 29, 44, -50, -36, e, 1)                                 # el hocico, otra vez ancho
    for s in (-1, 1):
        for (x0, x1, y0, y1) in ((3, 7, 80, 84), (4, 8, 84, 87), (6, 8, 87, 89)):                # las orejas: hojas cortas, abiertas hacia afuera
            a, b = par(s * x0, s * x1)
            caja(L, a, b, y0, y1, -22, -17, e, 1.5)
        a, b = par(s * 5, s * 8)
        caja(L, a, b, 62, 69, -36, -29, "luzCab")                          # los ojos, en las esquinas
        a, b = par(s * 4, s * 9)
        caja(L, a, b, 69, 71, -37, -29, m, -2)                             # y su ceja oscura
    mechones = []
    for x0, x1, y0, y1, z0, z1 in ((-3, 3, 78, 84, -31, -18), (-3, 3, 72, 81, -37, -33), (-2, 2, 66, 73, -38, -35),          # el fleco: baja por la frente en tres escalones
                                   (4, 12, 66, 83, -17, -4), (7, 13, 52, 74, -29, -16), (6, 14, 50, 72, -9, 4),               # la crin: cae hacia un lado, de las orejas al pecho
                                   (8, 16, 36, 58, -3, 10), (10, 22, 30, 44, -16, -6)):
        mechones.append((caja(L, x0, x1, y0, y1, z0, z1, m, 0), y0, y1, x1))
    ola = caja(L, -18, 18, 6, 36, 10, 28, m, 0)                            # la ola: el lomo azul, que crece hacia atrás…
    ola = ola | caja(L, -22, 22, 10, 46, 24, 42, m, 0)
    ola = ola | caja(L, -18, 18, 18, 40, 38, 52, m, 0)
    cresta = caja(L, -20, 20, 46, 52, 26, 44, e, 1)                        # …y la cresta blanca, que se enrosca hacia adelante
    cresta = cresta | caja(L, -18, 18, 49, 57, 18, 30, e, 1.5)
    cresta = cresta | caja(L, -16, 16, 44, 51, 13, 20, e, 1.5)
    caja(L, -7, -2, 50, 58, 12, 46, None)                                  # rota
    for cx, largo in ((-13, 9), (3, 12), (12, 6), (-21, 7), (21, 5)):                   # goterones de distinto largo
        if abs(cx) < 18:
            caja(L, cx - 2, cx + 1, 44 - largo, 45, 13, 16, e, 1.5)
        else:
            a, b = par(cx, cx + (3 if cx > 0 else -3))
            caja(L, a, b, 46 - largo, 47, 30, 33, e, 1.5)
    x, y, z = fina(L)
    for msk, y0, y1, x1 in mechones:                                       # cada mechón: hondo abajo, claro arriba y la orilla de espuma
        pinta(L, msk & (y > y1 - 4), tono=1)
        pinta(L, msk & (y < y0 + 6), tono=-1)
        pinta(L, msk & (y < y0 + 2), e, 1)
    v = y + (z - 26) * 0.35                                                # bandas que siguen la curva de la cresta, en tres tonos
    pinta(L, ola & (v > 36), tono=1, sobre=(m,))
    pinta(L, ola & (v <= 26), tono=-1, sobre=(m,))
    pinta(L, ola & (v <= 15), tono=-2, sobre=(m,))
    pinta(L, vecino(L, 0, -1, 0), tono=-3, sobre=(e,))                     # sombras azul claro por debajo
    pinta(L, (vecino(L, 1, 0, 0) | vecino(L, -1, 0, 0)) & ~cresta, mas=-0.7, sobre=(e,))
    pinta(L, (y < 10) & (z < 12), mas=-1, sobre=(e,))
    pinta(L, (np.abs(x) < 1) & (y > 8) & (y < 31) & (z < -12), tono=-2.5, sobre=(e,))            # el canal del pecho
    belfo = (z < -36) & (y < 44) & (y > 28)                                # la punta del hocico, gris azulada: así no parece una carita
    pinta(L, belfo & (y < 37 + (np.abs(x) > 3) * 2), tono=-2.4, sobre=(e,))
    pinta(L, belfo & (np.abs(np.abs(x) - 5) < 1) & (y > 33) & (y < 38) & (z < -48), tono=-4, sobre=(e,))       # los ollares, abajo y a las orillas
    pinta(L, belfo & (np.abs(x) > 5) & (y > 32) & (y < 34) & (z > -48) & (z < -40), tono=-4, sobre=(e,))       # la boca sólo se ve de lado
    pinta(L, (np.abs(x) < 2) & (y > 46) & (y < 64) & (z < -42), mas=1, sobre=(e,))               # la lista de la cara
    cantos(L, (e,), 1.0)
    return L


def caballo_pata():
    """Del hombro a la rodilla; cuelga hacia −Y."""
    L = Lz(14, 32, 16, (-7, -28, -8), 132)
    e = "espuma"
    caja(L, -5, 5, -12, 3, -6, 6, e, 0)
    caja(L, -4, 4, -24, -10, -4, 5, e, -0.5)
    caja(L, -5, 5, -27, -21, -5, 6, e, 0.6)                                # la rodilla
    pinta(L, vecino(L, 0, 0, 1), mas=-1)
    return L


def caballo_casco():
    """De la rodilla al casco; cuelga hacia −Y. Con flecos de espuma."""
    L = Lz(14, 32, 18, (-7, -28, -9), 133)
    e = "espuma"
    caja(L, -3, 3, -19, 2, -3, 3, e, -0.5)                                 # la caña
    caja(L, -5, 5, -19, -14, -4, 6, e, 1.5)                                # los flecos
    caja(L, -5, 5, -22, -18, 2, 8, e, 2)
    caja(L, -4, 4, -26, -19, -7, 4, "nacar", -2.5)                         # el casco
    return L


def tridente_grande():
    """El tridente que cae del cielo: origen en las puntas, el asta hacia +Z, el ancho en Y."""
    L = Lz(16, 46, 132, (-8, -23, -2), 134)
    n = "nacar"
    for cy, z0 in ((-15, 4), (0, 0), (15, 4)):
        caja(L, -3, 3, cy - 5, cy + 5, z0 + 11, 44, n, 0.5)
        caja(L, -3, 3, cy - 3, cy + 3, z0 + 5, z0 + 11, n, 1)
        caja(L, -2, 2, cy - 2, cy + 2, z0, z0 + 5, n, 1.5)
    for cy in (-16, -8, 0, 8, 16):                                         # la concha, con la orilla en ondas
        caja(L, -5, 5, cy - 2, cy + 2, 37, 41, n, 0)
    caja(L, -5, 5, -20, 20, 40, 52, n, 0)
    caja(L, -5, 5, -15, 15, 52, 60, n, 0)
    caja(L, -5, 5, -9, 9, 60, 66, n, 0)
    caja(L, -3, 3, -3, 3, 66, 120, n, -0.5)                                # el asta
    caja(L, -5, 5, -5, 5, 116, 123, n, 0.5)                                # la caracola
    caja(L, -3, 3, -3, 3, 123, 128, n, 0)
    x, y, z = fina(L)
    concha = (z > 40) & (z < 66)
    pinta(L, concha & (np.floor((y + 20) / 4) % 2 == 1), "nacarR", 1, sobre=(n,))    # costillas pintadas, con su surco rosa
    pinta(L, concha & (z > 58), "nacarR", 0)
    pinta(L, (np.floor((z + y * 0.999 + x * 0.999) / 3) % 3 == 0) & (z > 84) & (z < 104), "nacarR", 0)
    pinta(L, (np.floor((z * 2 + y * 0.999) / 3) % 3 == 0) & (z > 116), "nacarR", 0)
    for cy, z0 in ((-15, 4), (0, 0), (15, 4)):                             # el nervio de luz de cada hoja
        pinta(L, (np.abs(y - cy) < 1) & (np.abs(x) > 2) & (z > z0 + 6) & (z < 40), "luzCab")
    cantos(L, (n,), 0.8)
    caja(L, -6, 6, -4, 4, 44, 52, "luzCab")                                # la perla
    return L


def coral_alto():
    L = Lz(30, 42, 22, (-15, 0, -11), 135)
    c = "coral"
    caja(L, -4, 4, 0, 14, -4, 4, c, -1)                                    # el tronco
    caja(L, -9, -2, 10, 24, -3, 4, c, -0.5)                                # a la izquierda, la más alta
    caja(L, -13, -7, 20, 40, -5, 1, c, 0)
    caja(L, 1, 8, 8, 20, -5, 2, c, -0.5)                                   # a la derecha, chaparra
    caja(L, 6, 13, 16, 27, -2, 5, c, 0)
    caja(L, -3, 3, 22, 32, 1, 7, c, 0)                                     # y una de en medio, atrás
    x, y, z = fina(L)
    for x0, x1, yt in ((-13, -7, 40), (6, 13, 27), (-3, 3, 32)):           # las puntas claras
        pinta(L, (x > x0) & (x < x1) & (y > yt - 4), tono=2)
        pinta(L, (x > x0) & (x < x1) & (y > yt - 7) & (y < yt - 4), tono=1)
    pinta(L, y < 4, mas=-1)
    L.t[L.m > 0] += 0.8
    return L


def coral_bajo():
    """Coral de cojín, con sus surcos."""
    L = Lz(34, 20, 30, (-17, 0, -15), 136)
    c = "coral"
    caja(L, -16, 16, 0, 9, -12, 12, c, -0.5)
    caja(L, -12, 13, 9, 15, -9, 10, c, 0)
    caja(L, -7, 9, 15, 19, -5, 6, c, 0.5)
    caja(L, -17, -9, 0, 6, -15, -7, c, 0)                                  # dos bultos que lo desparejan
    caja(L, 8, 17, 0, 12, 5, 14, c, 0.5)
    x, y, z = fina(L)
    surco = np.floor((x + 3 * np.sin(z * 0.9) + 40) / 3) % 3 == 0
    pinta(L, surco, mas=-1.5)
    pinta(L, ~surco & vecino(L, 0, 1, 0), mas=1.5)
    L.t[L.m > 0] += 1.0
    return L


def perla():
    L = Lz(10, 10, 10, (-5, -5, -5), 137)
    caja(L, -5, 5, -5, 5, -3, 3, "nacar", 0.5)
    caja(L, -3, 3, -5, 5, -5, 5, "nacar", 0.5)
    x, y, z = fina(L)
    pinta(L, (y < -2) | ((y < 0) & (x > 2)), "nacarR", 0)                  # la sombra rosada
    pinta(L, y < -4, "nacarR", -1)
    pinta(L, (y > 1) & (y < 4) & (x < -1) & (x > -4) & (z < 0), "nacar", 2)                      # el brillo
    pinta(L, (y > 4) & (x < 1), "nacar", 1.5)
    return L


PODER = dict(CaballoMar=(caballo, 780), CaballoPata=(caballo_pata, 60), CaballoCasco=(caballo_casco, 80), TridenteGrande=(tridente_grande, 420),
             CoralAlto=(coral_alto, 130), CoralBajo=(coral_bajo, 110), Perla=(perla, 44))


# ═════════════════════════ LA GRUTA (Gruta) ═════════════════════════
ALTO_PIEDRA = 15.6                # 1.95 studs: donde se clava el arma


ROCAS = ((-50, 50, 0, 58, -34, 42), (-36, 36, 56, 76, -33, 35),            # la masa
         (-56, -34, 0, 46, -40, 10), (-59, -40, 0, 27, -47, -30), (-55, -30, 0, 66, 0, 42), (-60, -50, 0, 13, -52, -42),      # a la izquierda de la boca
         (30, 56, 0, 38, -38, 6), (36, 59, 0, 19, -45, -28), (28, 53, 0, 54, 2, 42), (46, 60, 0, 9, -50, -40),              # a la derecha
         (-34, 30, 40, 66, -38, 20),                                       # sobre la boca
         (-46, 24, 58, 78, -28, 42), (-38, -6, 78, 100, -18, 36), (-10, 18, 78, 90, -8, 42), (26, 46, 58, 68, -16, 42), (-53, -40, 58, 73, 10, 42),
         (-30, -12, 66, 72, -34, -24), (4, 22, 66, 70, -36, -26), (-44, -30, 46, 58, -37, -20), (-26, -14, 100, 104, -6, 20))
MORDIDAS = ((44, 60, 28, 39, -40, -18), (-58, -48, 34, 47, -42, -22), (10, 26, 72, 79, -30, -14), (-48, -36, 66, 79, -30, -8), (40, 55, 44, 55, 2, 20))


def pena_gruta():
    """La peña con su cueva, de frente a −Z; origen en el piso, al centro del cuarto."""
    L = Lz(124, 106, 104, (-62, 0, -56), 140)
    p = "piedra"
    for k, (x0, x1, y0, y1, z0, z1) in enumerate(ROCAS):
        caja(L, x0, x1, y0, y1, z0, z1, p, ((k * 7) % 5 - 2) * 0.3)
    for x0, x1, y0, y1, z0, z1 in MORDIDAS:
        caja(L, x0, x1, y0, y1, z0, z1, None)
    caja(L, -26, 26, 40, 52, -48, -37, p, 1)                               # el labio de donde cae el agua
    caja(L, -10, 10, 49, 53, -49, -30, None)                               # su canal
    for r, y0, y1 in ((26, -1, 56), (21, 55, 63), (17, 62, 69)):          # el cuarto, que se cierra hacia arriba en escalones…
        caja(L, -r, r, y0, y1, -r, r, None)
    caja(L, -20, 20, -1, 40, -57, -25, None)                               # la boca
    caja(L, -14, 12, 68, 86, -13, 13, None)                                # …hasta su tragaluz, encima del tridente
    caja(L, -12, 14, 85, 107, -13, 12, None)
    bloques(L, (18, 13, 20), 3, mat=p)
    x, y, z = fina(L)
    lejos = np.maximum(np.abs(x), np.abs(z))
    dentro = ((lejos < 29) & (y < 58)) | ((lejos < 24) & (y < 65)) | ((lejos < 20) & (y < 71)) | ((lejos < 17) & (y < 88)) | ((np.abs(x) < 22) & (y < 42) & (z > -37) & (z <= -26))
    dentro = np.broadcast_to(dentro, L.m.shape)
    t = L.t.copy()
    pinta(L, dentro, "rocaAzul", sobre=(p,))                               # adentro, más oscura y azul
    L.t[dentro] = np.clip(t[dentro], -1.2, 1.2) + 0.6
    az = ("rocaAzul",)
    veta = x * 0.6 + y + 6 * np.floor(z / 6) * 0.5
    pinta(L, dentro & (np.abs(veta % 34 - 6) < 1.1), "nacar", -1.6, sobre=az)                    # vetas de nácar, apagadas: lo que brilla es la almeja
    pinta(L, dentro & (np.abs(veta % 34 - 7.6) < 0.6), "nacarR", -1, sobre=az)
    for cx, cy, cz in ((-27, 30, -8), (-27, 14, 12), (27, 22, -14), (27, 34, 10), (-10, 26, 27), (14, 12, 27), (-4, 38, 27), (-27, 36, 16), (27, 10, 4), (27, 48, -4), (-27, 50, 6), (12, 49, 27), (-16, 52, 27)):      # conchas pegadas
        pinta(L, (np.abs(x - cx) < 2.2) & (np.abs(y - cy) < 2.2) & (np.abs(z - cz) < 2.2) & (np.abs(x - cx) + np.abs(y - cy) + np.abs(z - cz) < 5), "nacarR", 0, sobre=az + ("nacar",))
    pinta(L, (np.abs(x) < 10) & (y > 44) & (y < 53) & (z < -29) & (z > -38), "rocaAzul", 1.5, sobre=(p,))            # el canal, mojado
    pinta(L, (np.abs(x) < 10) & (y > 40) & (y < 53) & (z < -47), "rocaAzul", 2, sobre=(p,))
    pinta(L, (np.abs(x) < 10) & (np.floor((x + 10) / 2) % 3 == 0) & (y > 40) & (y < 53) & (z < -29), "hondo", 2, sobre=("rocaAzul",))
    arriba = vecino(L, 0, 1, 0) & ~dentro
    mancha = azar3(np.floor(x / 5), 0 * y, np.floor(z / 5), 7) > 0.3
    pinta(L, arriba & mancha, "musgo", 0, sobre=(p,))                      # musgo en lo que mira arriba
    pinta(L, arriba & (azar3(np.floor(x / 2), 0 * y, np.floor(z / 2), 3) > 0.8), mas=1.5, sobre=("musgo",))
    cuelga = vecino(L, 0, 0, -1) | vecino(L, 1, 0, 0) | vecino(L, -1, 0, 0)
    for k in (1, 2, 3, 4):                                                 # y lo que escurre de las orillas
        bajo = np.zeros_like(arriba)
        bajo[:, :-k, :] = (arriba & mancha & (L.m == NUM["musgo"]))[:, k:, :]
        pinta(L, bajo & cuelga & (azar3(np.floor(x / 3), 0 * y, np.floor(z / 3), 9) > 0.2 * k), "musgo", -k * 0.5, sobre=(p,))
    for x0, largo, t0, g in ((-33, 15, 0, 2), (-30, 8, 1, 2), (-37, 22, -0.5, 2), (27, 19, 0.5, 2), (31, 10, -0.5, 2), (35, 5, 1, 2), (-45, 7, 1, 3), (40, 12, 0, 2)):      # lianas cortas a los lados del labio
        caja(L, x0, x0 + g, 52 - largo, 54, -41, -38, "musgo", t0)
    for x0, x1, y0 in ((-41, -29, 50), (25, 37, 51)):                      # y sus matas de helecho
        caja(L, x0, x1, y0, y0 + 5, -44, -38, "musgo", 1)
        caja(L, x0 + 3, x1 - 3, y0 + 5, y0 + 8, -42, -38, "musgo", 2)
    return L


def piedra_tridente():
    """La almeja gigante abierta, con la roca en medio; el centro, plano, a 1.95 studs exactos."""
    L = Lz(46, 44, 46, (-23, -0.4, -23), 141)
    A = ALTO_PIEDRA
    po = "piedraOscura"
    caja(L, -17, 17, -1, A - 11, -19, 16, po, 0)                           # la valva de abajo: un plato
    caja(L, -21, 21, -1, A - 11, -13, 16, po, 0)
    for s in (-1, 1):                                                      # que sube a los lados
        a, b = par(s * 17, s * 21)
        caja(L, a, b, -1, A - 7, -11, 16, po, 0.5)
        a, b = par(s * 19, s * 22)
        caja(L, a, b, A - 9, A - 2, -4, 16, po, 0.5)
    for cx in (-12, -4, 4, 12):                                            # y su orilla ondulada al frente
        caja(L, cx - 3, cx + 3, -1, A - 11, -22, -18, po, 0.5)
    for y0, y1, r in ((-1, A - 6, 12), (A - 6, A + 3, 17), (A + 3, A + 12, 21)):                 # la valva de arriba, parada atrás como abanico
        caja(L, -r, r, y0, y1, 16, 21, po, 0)
    for cx in (-16, -8, 0, 8, 16):
        caja(L, cx - 3, cx + 3, A + 11, A + 15 - abs(cx) // 8, 16, 21, po, 0.5)
    for cx in (-16, -8, 0, 8, 16):                                         # con sus costillas
        caja(L, cx - 2, cx + 2, A - 6, A + 13 - abs(cx) // 8, 15, 17, po, 0.5)
    caja(L, -9, 9, -1, A - 6, -9, 9, "piedra", -1)                         # la roca de en medio
    caja(L, -7, 7, -1, A - 3, -7, 6, "piedra", 0)
    caja(L, -5, 5, -1, A, -5, 5, "piedra", 1)                              # y su centro plano
    x, y, z = fina(L)
    es = L.m == NUM[po]
    dentro = es & ((vecino(L, 0, 1, 0) & (z < 16)) | (vecino(L, 0, 0, -1) & (z > 13) & (y > A - 11)) | (vecino(L, -1, 0, 0) & (x > 10) & (z < 16)) | (vecino(L, 1, 0, 0) & (x < -10) & (z < 16)))
    pinta(L, dentro, "nacar", -0.3)                                        # nácar por dentro
    pinta(L, dentro & (np.abs((x + 20) % 8 - 4) >= 2), "nacar", -1.2)      # los surcos entre costillas
    pinta(L, dentro & (((z > 13) & (y < A - 2)) | ((z <= 13) & (np.hypot(x, z) < 14))), "nacarR", 0)       # y rosa hacia la bisagra
    fuera = es & ~dentro & (vecino(L, 1, 0, 0) | vecino(L, -1, 0, 0) | vecino(L, 0, 0, 1) | vecino(L, 0, 0, -1))
    pinta(L, fuera & (azar3(np.floor(x / 4), np.floor(y / 4), np.floor(z / 4), 5) > 0.78) & (z > -17), "coral", 0.5)      # coral por fuera
    bloques(L, (9, 6, 9), 4, mat="piedra")
    for cx, cz in ((-13, -11), (12, -13), (-14, 6), (14, 3), (-3, -15), (6, 12)):                # las perlas encendidas
        caja(L, cx - 1.5, cx + 1.5, A - 11, A - 8, cz - 1.5, cz + 1.5, "luzPerla")
    for cx, cz, h in ((19, -17, 9), (-20, -16, 6), (20, 19, 12), (-19, 19, 15)):                 # corales al pie
        caja(L, cx - 2, cx + 2, -1, h, cz - 2, cz + 2, "coral", 0.5)
        caja(L, cx - 2, cx + 2, h - 2, h, cz - 2, cz + 2, "coral", 2)
    return L


def concha_luz():
    """Concha chica encendida: la espalda en la pared (z = 0), la luz hacia −Z."""
    L = Lz(8, 8, 4, (-4, -4, -4), 142)
    caja(L, -3, 3, -3, 1, -2, 0, "nacar", 0)
    caja(L, -2, 2, 1, 3, -2, 0, "nacar", 1)
    caja(L, -1, 1, -4, -3, -2, 0, "nacarR", 0)
    caja(L, -2, 2, -2, 1, -3, -2, "luzPerla")
    return L


GRUTA = dict(PenaGruta=(pena_gruta, 1700), PiedraTridente=(piedra_tridente, 620), ConchaLuz=(concha_luz, 50))


# ═════════════════════════ FOTOS ═════════════════════════
L5 = {FAM: "#DEEEFF", RAR: "#FFC828"}          # normal: familia perla
L5D = {FAM: "#FF8470", RAR: "#78F0FF"}         # despierto: familia coral, perlas aguamarina
LP, LG = {CAB: CAB}, {PERLA: PERLA}


def fotos_armas5():
    import fotos_armas as F
    filas = []
    for piezas, lz in ((["Tridente"], L5), (["Tridente", "TridenteDespierta"], L5D)):
        cosas, w, h = _B.fila(F, "Armas5", [(piezas, F.PARADA), (piezas, (90, 90, 0)), (piezas, (90, 180, 0)), (piezas, (-90, 0, 0)), (piezas, (90, 40, 0))], 1.2, 0.5, lz)
        for c in cosas:
            c["en"][1] -= h / 2
        filas.append((cosas, w + 1.2, h + 1.2, (0, 0, 0)))
    hoja4(F, "Armas5_hoja", filas)


def fotos_mano5():
    """Con la cámara del juego: atrás y arriba, a 13 studs. En guardia, picando y levantado para lanzarlo; normal y despierto."""
    import fotos_armas as F
    from PIL import Image
    poses = [([2.3, 2.3, -0.5], (48, -22, 35)), ([2.4, 3.0, -1.6], (8, -14, 90)), ([2.9, 5.6, 0.6], (-6, -12, 90))]
    fotos = []
    for k in range(6):
        mano, rot = poses[k % 3]
        cosas = losas(F) + [dict(modelo="Jugador", en=[0, 0, 0], sin=["Espada"])]
        cosas.append(F.pon("Armas5", "Tridente", mano, rot, 0.5, luces=L5D if k >= 3 else L5))
        if k >= 3:
            cosas.append(F.pon("Armas5", "TridenteDespierta", mano, rot, 0.5, luces=L5D))
        fotos.append(dict(n=f"Armas5_en_mano_{k}", ancho=800, alto=900, fov=40, camara=[2.5, 9.5, 11.5], mira=[1.8, 3.2, -3], cosas=cosas, fondo="#2F6FD0", niebla=["#5A8FE0", 60, 200], brillo=.25, brilloU=.88,
                          luz=dict(desde=[-30, 60, 30], radio=40, fuerza=2.8, base=1.0, cielo="#c9d8f5", piso="#59604a")))
    F.plan(fotos)
    H = Image.new("RGB", (2400, 1800))
    for k in range(6):
        H.paste(Image.open(F.SAL / f"Armas5_en_mano_{k}.png").convert("RGB"), ((k % 3) * 800, (k // 3) * 900))
        (F.SAL / f"Armas5_en_mano_{k}.png").unlink()
    H.save(F.SAL / "Armas5_en_mano.png")


def caballo_armado(F, o, patas, giro=0, esc=1.6):
    """Un caballo en o (studs), girado en Y. patas = ((hombro, rodilla), (hombro, rodilla)): giro en X de cada tramo (positivo, al frente)."""
    P = lambda n, p, r=(0, 0, 0): F.pon("PoderTridente", n, p, r, esc, luces=LP)
    o = np.array(o, float)
    G = F.matriz((0, giro, 0))
    cs = [P("CaballoMar", o, (0, giro, 0))]
    for s, (a, b) in zip((1, -1), patas):
        h = o + G @ (np.array(HOMBRO_C) * np.array([s, 1, 1]) / 8 * esc)
        cs.append(P("CaballoPata", h, (a, giro, 0)))
        r = h + G @ F.matriz((a, 0, 0)) @ (np.array(RODILLA_C) / 8 * esc)
        cs.append(P("CaballoCasco", r, (b, giro, 0)))
    return cs


GALOPE = (((55, -40), (-30, -75)), ((-25, -80), (60, -30)), ((70, 10), (40, -60)))


def fotos_poder():
    import fotos_armas as F
    P = lambda n, p, r=(0, 0, 0), e=1.6: F.pon("PoderTridente", n, p, r, e, luces=LP)
    luz = dict(F.LUZ, desde=[-20, 40, -40], radio=40, contraDesde=[20, 10, 30])
    cab = caballo_armado(F, [-15, 8.6, 0], GALOPE[0]) + caballo_armado(F, [0, 9.4, 4], GALOPE[1]) + caballo_armado(F, [15, 8.6, 0], GALOPE[2], giro=-32)
    cab.append(dict(modelo="Jugador", en=[7.5, 0, -6], giro=180, sin=["Espada"]))
    cosas = [P("TridenteGrande", [0, 1.2, 0], (-78, 0, 90)), dict(modelo="Jugador", en=[-9, 0, -2], giro=180, sin=["Espada"])]
    for n, x, z, g in (("CoralAlto", -5, -3, 20), ("CoralBajo", 5.5, -4, 0), ("CoralAlto", 8, 3, 200), ("CoralBajo", -4, 5, 90), ("CoralAlto", 2, -7, 110), ("CoralBajo", -10.5, 4, 40)):
        cosas.append(P(n, [x, 0, z], (0, g, 0)))
    for k in range(8):
        a = k * 0.9
        cosas.append(P("Perla", [np.cos(a) * (9 + k % 3), 1.2 + (k * 1.7) % 5, np.sin(a) * 5 - 2], (0, k * 40, 0)))
    for k, n in enumerate(("CaballoMar", "CaballoPata", "CaballoCasco", "Perla")):
        cosas.append(P(n, [16 + k * 3.2 + (3 if k else 0), 4 if k else 0.4, -2], (0, 35, 0), 1))
    base = dict(ancho=2400, alto=1200, extra=piso(F, "#4E7C8E"), fondo="#16243C", brillo=.3, brilloU=.9, luz=luz)
    F.plan([dict(base, n="PoderTridente_escena_0", fov=30, camara=[2, 10, -78], mira=[0, 10.5, 0], cosas=cab),
            dict(base, n="PoderTridente_escena_1", fov=30, camara=[6, 14, -62], mira=[5, 10, 0], cosas=cosas)])
    pegar(F, "PoderTridente_escena", 2, 2400, 1200)


def fotos_caballo():
    """El caballo armado, de frente y de tres cuartos, con su silueta (y la silueta a 32 pixeles de alto)."""
    import fotos_armas as F
    from PIL import Image
    cosas = []
    for k, (g, pat) in enumerate(((0, GALOPE[0]), (-35, GALOPE[1]), (-65, GALOPE[2]), (-90, GALOPE[0]))):
        cosas += caballo_armado(F, [0, 6.4, 0], pat, giro=0, esc=1)
        for c in cosas[-5:]:                                               # cada uno girado sobre su eje y puesto en fila
            G = F.matriz((0, -90 + g, 0))
            c["en"] = [float(v) for v in (G @ np.array(c["en"]) + np.array([0, 0, 21 - k * 14]))]
            c["rot"] = list(_C.euler(G @ F.matriz(c["rot"])))
    alto, ancho = 20.0, 60.0
    f = dict(n="PoderTridente_caballo", ancho=2400, alto=int(2400 * alto / ancho), orto=alto, camara=[80, 9, 0], mira=[0, 9, 0], cosas=cosas, fondo=F.FONDO, brillo=.3, brilloU=.9, luz=dict(F.LUZ, radio=30))
    F.plan([f, dict(f, n="PoderTridente_caballo_s", fondo="#FF00FF", brillo=0, brilloU=0)])
    con_silueta(F.SAL / "PoderTridente_caballo.png", F.SAL / "PoderTridente_caballo_s.png")
    im = Image.open(F.SAL / "PoderTridente_caballo.png").convert("RGB")
    sil = im.crop((0, im.height // 2, im.width, im.height))
    k = 32 / (sil.height * 17.5 / alto)
    ch = sil.resize((int(sil.width * k), int(sil.height * k)), Image.BILINEAR).point(lambda v: 0 if v < 128 else 255)
    ch = ch.resize((ch.width * 6, ch.height * 6), Image.NEAREST)           # a 32 cuadritos de alto, agrandada para verla
    H = Image.new("RGB", (im.width, im.height + ch.height + 20), (255, 255, 255))
    H.paste(im, (0, 0))
    H.paste(ch, (0, im.height + 10))
    H.save(F.SAL / "PoderTridente_caballo.png")


def fotos_gruta():
    """La gruta como queda en el juego (al doble), con el tridente clavado en la almeja."""
    import fotos_armas as F
    G = lambda n, p, r=(0, 0, 0): F.pon("Gruta", n, p, r, 2, luces=LG)
    cosas = [G("PenaGruta", [0, 0, 0]), G("PiedraTridente", [0, 0, 0])]
    cosas.append(F.pon("Armas5", "Tridente", [0, ALTO_PIEDRA / 4 + 4.6, 0], (-90, 0, 0), 0.5, luces=L5))
    for p, r in (([-6.5, 6, -2], (0, -90, 0)), ([6.5, 7, 2], (0, 90, 0)), ([-2, 7.5, 6.5], (0, 0, 0)), ([3, 5, 6.5], (0, 0, 0))):
        cosas.append(G("ConchaLuz", p, r))
    cosas.append(dict(modelo="Jugador", en=[7, 0, -15], giro=160, sin=["Espada"]))
    luz = dict(F.LUZ, desde=[-25, 45, -40], radio=50, contraDesde=[20, 10, 30])
    base = dict(ancho=1600, alto=1100, extra=piso(F, "#3E6A52"), fondo="#7FA8D8", brillo=.3, brilloU=.9, luz=luz, cosas=cosas)
    F.plan([dict(base, n="Gruta_escena_0", fov=50, camara=[6, 4.5, -46], mira=[0, 10, 0]),
            dict(base, n="Gruta_escena_1", fov=70, camara=[0, 4.6, -15], mira=[0, 4.4, 2]),
            dict(base, n="Gruta_escena_2", fov=40, camara=[26, 60, -44], mira=[0, 6, 0]),
            dict(base, n="Gruta_escena_3", fov=75, camara=[-3, 3, -10], mira=[0, 11, 1])])
    from PIL import Image
    H = Image.new("RGB", (3200, 2200), (255, 255, 255))
    for i in range(4):
        H.paste(Image.open(F.SAL / f"Gruta_escena_{i}.png").convert("RGB"), ((i % 2) * 1600, (i // 2) * 1100))
        (F.SAL / f"Gruta_escena_{i}.png").unlink()
    H.save(F.SAL / "Gruta_escena.png")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    fotos = "fotos" in sys.argv
    if que in ("armas", "todo"):
        hacer_armas5()
        if fotos:
            fotos_armas5()
            fotos_mano5()
    if que in ("poder", "todo"):
        hacer_kit("PoderTridente", PODER)
        if fotos:
            fotos_poder()
            fotos_caballo()
    if que in ("gruta", "todo"):
        hacer_kit("Gruta", GRUTA)
        if fotos:
            fotos_gruta()
