"""El segundo par de reliquias: Puños del Coloso y Selva (por dentro, Jungla), y el escondite de los puños.
Modelos `Armas3`, `PoderPunos`, `PoderJungla` y `ManosColoso`.

Uso: armas_nuevas2.py [armas|punos|jungla|manos|todo] [fotos]

`Armas3`: 16 cubitos = 1 stud (el juego lo reduce a la mitad). Origen = centro de la mano; lo que pega apunta a −Z.
Los demás: 8 cubitos = 1 stud; cada pieza con su origen en su bisagra (ver notas/armas100.md).
"""
from armas import *
import armas_nuevas as _A

fina, gruesa, resumen8, con_silueta = _A.fina, _A.gruesa, _A.resumen8, _A.con_silueta
AMBAR, POLEN = "#FFC24A", "#FFE066"
for _n, _m in {
    "granito": Material(["#0E1526", "#18233F", "#243660", "#34508A", "#4C72B4", "#7FA4DC"], 2, 0, 0.9, 0.3, 0.6),
    "escarcha": Material(["#C4DCF6", "#EAF6FF", "#FFFFFF"], 1, ruido=0.2),
    "bronceV": Material(["#3A2A22", "#6A4A2C", "#A2743A", "#D8A654"], 2, 0.2, 0.55, 0.3, 0.8),
    "ambarS": Material(["#C8641A", "#FF9A2A", "#FFC24A", "#FFE79A"], 1, 0.05, 0.35, 0.15, 0.8),
    "hieloC": Material(["#6AB4DC", "#8FD0E8", "#B4E6F4", "#DDF6FF"], 1, 0, 0.4, 0.15, 0.6),
    "selva": Material(["#0B2A1A", "#12472A", "#1E6E38", "#35A148", "#6BD455", "#C2F58A"], 2, 0, 0.8, 0.25, 0.5),
    "fucsia": Material(["#5E0E3E", "#A01C62", "#E03A8C", "#FF78B4", "#FFC4DC"], 2, 0, 0.7, 0.2, 0.5),
    "marfil": Material(["#B8AC88", "#DCD2B0", "#F6EED2", "#FFFFFF"], 2, ruido=0.15),
    "lianaM": Material(["#1C2410", "#33401A", "#506024", "#788A36", "#A2B450"], 2, ruido=0.35),
    "raiz": Material(["#1E140C", "#38281A", "#56402A", "#7A5E3C", "#A08256"], 2, ruido=0.45),
    "polen": Material(["#B8860E", "#E8B820", "#FFE066", "#FFF6B0"], 2, ruido=0.2),
    "luzAmbar": Material(luz=AMBAR, derrame=0),
    "luzPolen": Material(luz=POLEN, derrame=0),
}.items():
    material(_n, _m)


# ═════════════════════════ AYUDAS ═════════════════════════
def caja(L, x0, x1, y0, y1, z0, z1, mat, tono=0.0):
    """Caja en coordenadas del modelo (mat=None la quita). Regresa su máscara."""
    x, y, z = fina(L)
    m = np.broadcast_to((x > x0) & (x < x1) & (y > y0) & (y < y1) & (z > z0) & (z < z1), L.m.shape)
    if m.any():
        L.forma(m, mat, tono)
    return m


def pinta(L, si, mat=None, tono=None, mas=None, sobre=None):
    """Pinta lo que ya existe (no agrega cubitos)."""
    si = np.broadcast_to(si, L.m.shape) & (L.m > 0)
    if sobre:
        si = si & np.isin(L.m, [NUM[s] for s in sobre])
    if mat:
        L.m[si] = NUM[mat]
    if tono is not None:
        L.t[si] = tono
    if mas is not None:
        L.t[si] += mas
    return si


def vecino(L, dx=0, dy=0, dz=0):
    """Cubitos que tienen aire en esa dirección."""
    hay = L.m > 0
    v = np.zeros_like(hay)
    a, b = [slice(None)] * 3, [slice(None)] * 3
    for e, d in enumerate((dx, dy, dz)):
        if d > 0:
            a[e], b[e] = slice(0, -d), slice(d, None)
        elif d < 0:
            a[e], b[e] = slice(-d, None), slice(0, d)
    v[tuple(a)] = hay[tuple(b)]
    return hay & ~v


def azar3(x, y, z, sem=0):
    """Número fijo entre 0 y 1 para cada celda."""
    v = np.sin(x * 12.9898 + y * 78.233 + z * 37.719 + sem * 4.1) * 43758.5453
    return v - np.floor(v)


def bloques(L, cel=(12, 10, 12), sem=0, mat="granito", junta=-1.4, fuerza=0.9):
    """Piedra en bloques: cada bloque con su tono, juntas hondas y cantos gastados (más claros)."""
    x, y, z = fina(L)
    g = L.m == NUM[mat]
    bx, by, bz = np.floor(x / cel[0]), np.floor(y / cel[1]), np.floor((z + bx_(x, cel)) / cel[2])
    L.t[g] += (np.round((azar3(bx, by, bz, sem) - 0.5) * 2 * fuerza * 2) / 2)[g]
    j = ((x % cel[0]) < 1) | ((y % cel[1]) < 1) | (((z + bx_(x, cel)) % cel[2]) < 1)
    L.t[g & np.broadcast_to(j, g.shape)] += junta
    canto = sum(vecino(L, *d).astype(int) for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))) >= 2
    L.t[g & canto] += 1.2


def bx_(x, cel):
    return 0 * x


def nevar(L, mat="escarcha", sobre=("granito",), celda=5, lleno=0.55, sem=0, alto=0, zona=None):
    """Escarcha o nieve sobre lo que mira hacia arriba, en manchones; `alto` agrega montones de ese grosor."""
    x, y, z = fina(L)
    arriba = vecino(L, 0, 1, 0) & np.isin(L.m, [NUM[s] for s in sobre])
    si = arriba & np.broadcast_to(azar3(np.floor(x / celda), 0 * y, np.floor(z / celda), sem) < lleno, arriba.shape)
    if zona is not None:
        si = si & np.broadcast_to(zona, si.shape)
    L.m[si] = NUM[mat]
    L.t[si] = 0
    for k in range(alto):
        s2 = np.zeros_like(si)
        s2[:, 1:, :] = si[:, :-1, :]
        s2 &= (L.m == 0)
        L.m[s2] = NUM[mat]
        L.t[s2] = 0.5
        si = s2 & np.broadcast_to(azar3(np.floor(x / celda), 0 * y, np.floor(z / celda), sem + 9 + k) < 0.6, si.shape)
    return si


def grieta(L, pts, y0, y1, mat="familia", eje="y", g=0.5):
    """Grieta de luz en zigzag recto: tramos entre puntos (a, b) sobre la capa y0…y1 del eje dado (sólo donde hay piedra)."""
    x, y, z = fina(L)
    A, B, C = {"y": (x, z, y), "z": (x, y, z), "x": (z, y, x)}[eje]
    si = np.zeros(L.m.shape, bool)
    for (a0, b0), (a1, b1) in zip(pts[:-1], pts[1:]):
        si |= np.broadcast_to((A >= min(a0, a1) - g) & (A <= max(a0, a1) + g) & (B >= min(b0, b1) - g) & (B <= max(b0, b1) + g) & (C > y0) & (C < y1), si.shape)
    si &= L.m > 0
    if eje == "y":
        si &= vecino(L, 0, 1, 0)
    if eje == "z":
        si &= vecino(L, 0, 0, -1)
    L.m[si] = NUM[mat]
    L.t[si] = 0
    return si


# ═════════════════════════ PUÑOS DEL COLOSO ═════════════════════════
def puno(L, pulgar=True, corazon="rareza", raja="familia", sem=1, nudillos=(19, 20, 19, 17)):
    """Un puño cerrado de granito con su muñequera, en medidas de 38 × 37 × 48: nudillos a −Z, dorso a +Y, pulgar a −X.
    El origen queda en el centro de la mano."""
    g = "granito"
    caja(L, -14, 14, -13, 15, -19, 6, g, 0)                                # el dorso y la palma
    caja(L, -16, 16, 13, 16, -3, 7, None)                                  # el dorso baja hacia la muñeca
    caja(L, -13, 13, -11, 13, 4, 9, g, -0.5)                               # se angosta hacia la muñeca
    for k, ((x0, x1), hk) in enumerate(zip(((-17, -9), (-8, -1), (1, 8), (9, 17)), nudillos)):
        f = -28 if k < 3 else -26                                          # el meñique, más corto
        caja(L, x0, x1, -11, hk - 2, f, -18, g, 0.3)                       # falange de enfrente
        caja(L, x0, x1, hk - 7, hk, f + 1, -17, g, 0.6)                    # el nudillo, que sobresale
        caja(L, x0, x1, 10, hk - 2, -18, -14, g, 0.3)
        caja(L, x0, x1, -17, -9, f + 2, -7, g, -0.5)                       # los dedos doblados por abajo
        caja(L, x0, x1, -12, 2, f - 1, f + 1, None)                        # el pliegue: la falange de abajo va un paso atrás
        caja(L, x0, x1, 2, 4, f - 1, f + 2, None)
    if pulgar:
        caja(L, -20, -15, -12, 4, -21, 2, g, 0.2)                          # el pulgar: sube por el lado y cruza por delante
        caja(L, -20, -2, -16, -7, -31, -27, g, 0.5)
        caja(L, -20, -16, -16, -7, -27, -20, g, 0.5)
    caja(L, -10, 10, -9, 10, 8, 11, g, -1)                                 # la muñeca
    x, y, z = fina(L)
    L.forma(np.broadcast_to((np.abs(x) > 12) & ((y > 13) | (y < -11)) & (z > -17) & (np.abs(x) < 15), L.m.shape), None)        # cantos gastados del dorso
    L.forma(np.broadcast_to((np.abs(x) > 15) & (np.abs(x) < 18) & ((y > 15) | (y < -15)) & (z < -8), L.m.shape), None)       # y de los nudillos de afuera
    bloques(L, (11, 12, 14), sem)
    caja(L, -6, 6, 14, 17, -15, -4, g, 1.5)                                # el marco del corazón
    caja(L, -4, 4, 14, 18, -13, -6, corazon)                               # el corazón: cristal cuadrado
    grieta(L, [(5, -8), (10, -8), (10, 0), (12, 0), (12, 5)], 11, 15, raja)
    grieta(L, [(-5, -6), (-10, -6), (-10, 2), (-7, 2), (-7, 5)], 11, 15, raja)
    grieta(L, [(-9, -11), (-12, -11), (-12, -17)], 11, 15, raja)
    nevar(L, sem=sem, lleno=0.25, zona=fina(L)[2] > -14)
    nevar(L, sem=sem + 3, lleno=1.0, zona=(fina(L)[2] < -16) & (fina(L)[1] > 14))        # escarcha sobre los nudillos
    x, y, z = fina(L)
    pinta(L, (x > 15) & (((np.abs(y - 2) < 0.6) & (z < -10)) | ((np.abs(z + 10) < 0.6) & (y < 2) & (y > -9)) | ((np.abs(y + 9) < 0.6) & (z < -10))), tono=-1.5, sobre=("granito",))      # el meñique enroscado, de lado
    pinta(L, ((np.abs(x + 8.5) < 0.6) | (np.abs(x) < 1) | (np.abs(x - 8.5) < 0.6)) & (z < -8) & (y > 13), tono=-1.5, sobre=("granito", "escarcha"))     # los tendones: la raya entre dedo y dedo sigue por el dorso
    # la muñequera de bronce viejo, con su orilla y remaches; abierta atrás para el brazo
    caja(L, -12, 12, -11, 12, 10, 17, "bronceV", -0.5)
    caja(L, -13, 13, -12, 13, 14, 17, "bronceV", 0.5)
    caja(L, -13, 13, -12, 13, 10, 11, "bronceV", 0.5)
    caja(L, -8, 8, -7, 8, 13, 17, None)
    pinta(L, (np.abs(x) < 9) & (y > -8) & (y < 9) & (z > 12), tono=-2, sobre=("bronceV",))
    pinta(L, (z > 14) & (z < 16) & ((np.floor((x + y) / 2) % 3) == 0) & ((np.abs(x) > 12) | (y > 12) | (y < -11)), tono=1.5, sobre=("bronceV",))
    return L


def punos(lado=1):
    L = Lz(42, 40, 52, (-21, -19, -33), 31)
    puno(L)
    if lado < 0:                                                           # el izquierdo: el mismo, en espejo
        L.m, L.t = L.m[::-1].copy(), L.t[::-1].copy()
    return L


def punos_d():
    """Despierta: cristales de ámbar en los nudillos y junto al corazón, y la grieta de la muñequera. Parejo: sirve para los dos."""
    L = Lz(42, 46, 52, (-21, -19, -33), 32)
    for x0, x1, hk in ((-15, -10, 18), (-7, -2, 20), (2, 7, 20), (10, 15, 18)):
        caja(L, x0, x1, hk, hk + 4, -27, -22, "ambarS", 0)
        caja(L, x0 + 1, x1 - 1, hk + 4, hk + 7, -26, -23, "rareza")
    for s in (-1, 1):
        caja(L, min(s * 8, s * 13), max(s * 8, s * 13), 14, 19, -12, -7, "ambarS", -0.5)
        caja(L, min(s * 9, s * 12), max(s * 9, s * 12), 19, 24, -11, -8, "ambarS", 1)
        caja(L, min(s * 10, s * 11), max(s * 10, s * 11), 24, 26, -10, -9, "rareza")
    caja(L, -1, 1, 13, 14, 10, 17, "familia")                               # la grieta que abre la muñequera
    caja(L, -3, -1, 13, 14, 11, 13, "familia")
    caja(L, 1, 3, 13, 14, 14, 16, "familia")
    return L


# ═════════════════════════ SELVA (JUNGLA) ═════════════════════════
def hoja_platano(z):
    """Lomo, filo y nervio de la hoja a la altura z: larga, ancha en medio, con la punta caída hacia el filo."""
    s = np.clip((-20 - z) / 62, 0, 1)
    env = np.sin(np.pi * np.clip(s * 0.93 + 0.05, 0, 1)) ** 0.55
    cy = -5 * s ** 2.5
    return cy + 1 + 8.5 * env, cy - 1 - 11.5 * env, cy


def jungla():
    P = Perfil(-88, 20, -24, 24)
    Z, Y = P.Z, P.Y
    Zq, Yq = P.q(2)
    arriba, abajo, cy = hoja_platano(Zq)
    hoja = (Yq < arriba) & (Yq > abajo) & (Z < -20) & (Z > -82)
    for z0, lado, largo in ((-38, -1, 7), (-58, -1, 8), (-48, 1, 6)):      # las rasgaduras: siguen las venas
        a, b, c = hoja_platano(z0)
        e = (b if lado < 0 else a) + lado * 2
        hoja &= ~P.barra((z0 - 3, e), (z0 + largo * 0.5 - 3, e - lado * largo), 1.6)
    P.pon(hoja, "selva", 1, 0)
    f = np.where(Y > cy, (Y - cy) / np.maximum(arriba - cy, 1), -(cy - Y) / np.maximum(cy - abajo, 1))      # +1 en el lomo, −1 en el filo
    P.pon(hoja & (f > 0), tono=-1)
    P.pon(hoja & (f > 0.6), tono=-2)
    P.pon(hoja & (f <= 0), tono=0.5)
    P.pon(hoja & (f < -0.45), tono=1.5)
    P.pon(hoja & (f < -0.85), tono=2.5)
    P.pon(hoja & ((np.floor(Z + np.abs(Y - cy) * 0.5) % 7) == 0), mas=0.8)        # venas, de una en una
    P.pon(hoja & (np.abs(Yq - cy) < 1.2) & (Z < -24) & (Z > -78), "familia", 2)   # el nervio de luz
    P.pon(P.caja(-24, -18, -1.5, 1.5), "selva", 2, -1.5)                           # el tallo
    # la guarda: una flor fucsia vista de lado, abierta hacia la hoja
    for s in (-1, 1):
        P.pon(P.disco(-15, s * 9, 5.5, 2) & (Z < -9), "fucsia", 1, -1.5)              # los dos pétalos de atrás
    for s in (-1, 1):
        lado = P.pon(P.disco(-12, s * 4, 3.5, 2) | P.disco(-16, s * 8, 5, 2) | P.disco(-21, s * 12, 5.5, 2), "fucsia", 2, 0)
        P.pon(lado & (np.hypot(Z + 21, Y - s * 12) > 3.6) & (np.abs(Y) > 9), mas=1.5)
    cen = P.pon(P.disco(-13, 0, 4.5, 2) | P.disco(-18, 0, 6, 2) | P.disco(-23, 0, 4.5, 2), "fucsia", 3, 0.5)
    P.pon(cen & (Z < -23.5), mas=1.5)
    P.pon(cen & (np.abs(Y) > 4.6), mas=1)
    P.pon(P.caja(-10, -7, -5, 5), "selva", 3, -1)                                  # el cáliz
    P.pon(P.caja(-8, -7, -6, 6), "selva", 3, 0.5)
    P.pon(P.caja(-19, -14, -2.5, 2.5), "rareza", 4)                                # el centro
    # mango de dos lianas trenzadas
    m = mango(P, "lianaM", -7, 10, anillos=None)
    P.pon(m & (((Z - Y * 0.999) // 3) % 2 == 0), mas=1.2)
    P.pon(P.caja(10, 12, -3.5, 3.5), "selva", 3, -1)
    P.pon(P.disco(14, 0, 3.2) & (Z > 11.5), "selva", 2, 0.5)
    P.pon(P.caja(14, 16, -1, 1), "fucsia", 3, 1)
    return P.lienzo(41)


def jungla_d():
    """Despierta: florecitas rosas por el lomo y dos zarcillos enroscados junto a la guarda."""
    P = Perfil(-88, 20, -30, 30)
    Z, Y = P.Z, P.Y
    for z, r in ((-33, 3.2), (-48, 2.6), (-62, 3.0)):
        y = hoja_platano(z)[0] + 1.5
        fl = P.pon(P.caja(z - r, z + r, y - r * 0.6, y + r * 0.6) | P.caja(z - r * 0.6, z + r * 0.6, y - r, y + r), "fucsia", 1, 2)
        P.pon(fl & (np.hypot(Z - z, Y - y) > r - 0.9), mas=1)
        P.pon(P.caja(z - 1, z + 1, y - 1, y + 1), "marfil", 1, 0)
    Zq, Yq = P.q(2)
    for s in (-1, 1):
        c = (0, s * 14)
        d = np.hypot(Zq - c[0], Yq - c[1])
        P.pon((np.maximum(np.abs(Zq - c[0]), np.abs(Yq - c[1])) < 6) & (d > 3) & (d < 7) & ~((Zq < c[0]) & (Yq * s < c[1] * s)), "selva", 0, 1)      # el rizo
        P.pon(P.caja(-1, 1, c[1] - 1, c[1] + 1), "familia", 0)
        P.pon(P.caja(-8, -2, s * 17.9 if s > 0 else -20.1, s * 20.1 if s > 0 else -17.9) | P.caja(-10, -7, min(s * 9, s * 20), max(s * 9, s * 20)), "selva", 0, 0)       # y su tallo, que sale de la flor
    return P.lienzo(42)


def gema_jungla():
    """Una semilla de madera tallada, partida, de la que asoma un brote verde con una flor fucsia."""
    L, c = cubo(34, 43)
    x, y, z = [q - c for q in L.rejilla(3)]
    L.forma((x / 8.5) ** 2 + ((y + 4.5) / 8.5) ** 2 + (z / 8.5) ** 2 <= 1, "madera", 0)
    X, Y, Z = fina(L)
    caja(L, -1, 1, -4, 6, -10, 10, None)                                   # la partidura
    caja(L, -2, 2, 0, 6, -10, 10, None)
    pinta(L, (np.floor(Y + np.abs(X) * 0.6) % 4 == 0), mas=-1.5, sobre=("madera",))       # el tallado: surcos que suben
    pinta(L, (Y > -2) & (np.abs(X) < 3.5), mas=1.5, sobre=("madera",))
    caja(L, -1, 1, -6, -1, -5, 5, "familia")                               # la luz de adentro
    caja(L, -1, 1, -1, 9, -1, 1, "selva", 1)                               # el brote
    caja(L, 1, 5, 4, 6, -1, 1, "selva", 2)
    caja(L, -6, -1, 6, 8, -1, 1, "selva", 0)
    caja(L, -2, 2, 8, 10, -2, 2, "fucsia", -1)                             # la flor: cuatro pétalos en copa, dos altos y dos bajos
    for d in (1, -1):
        caja(L, -2, 2, 9, 16, min(d * 2, d * 5), max(d * 2, d * 5), "fucsia", 0.5)
        caja(L, min(d * 2, d * 5), max(d * 2, d * 5), 9, 12, -2, 2, "fucsia", 0)
    pinta(L, (Y > 14) | ((Y > 11) & (np.abs(X) > 2)), tono=2, sobre=("fucsia",))
    caja(L, -1, 1, 11, 13, -1, 1, "rareza")
    return L


ARMAS3 = dict(Punos=lambda: punos(1), PunosIzq=lambda: punos(-1), PunosDespierta=punos_d, Jungla=jungla, JunglaDespierta=jungla_d, GemaJungla=gema_jungla)
TOPES3 = dict(Punos=640, PunosIzq=640, PunosDespierta=260, Jungla=800, JunglaDespierta=340, GemaJungla=320)


def hacer_armas3(carpeta="sal"):
    M = Modelo("Armas3")
    for n, f in ARMAS3.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen(luces("Armas3", carpeta), TOPES3.get)


# ═════════════════════════ EL COLOSO DESPIERTA (PoderPunos) ═════════════════════════
HOMBRO_C = (60, 48, 0)            # el hombro del coloso respecto a su cintura, en cubitos (8 = 1 stud); el otro, en −X
CODO_C = (0, -40, 0)              # el codo respecto al hombro


def coloso_busto():
    """Cabeza y torso del Coloso, de frente a −Z, desde la cintura: la cara del valle, ya despierto."""
    L = Lz(104, 98, 52, (-52, 0, -26), 51)
    g = "granito"
    caja(L, -28, 28, 0, 16, -15, 15, g, -0.5)                              # cintura
    caja(L, -38, 38, 14, 30, -17, 17, g, 0)                                # vientre
    caja(L, -48, 48, 28, 54, -18, 19, g, 0.2)                              # pecho y hombros
    for s in (-1, 1):
        caja(L, min(s * 11, s * 44), max(s * 11, s * 44), 32, 50, -21, -17, g, 0.6)      # pectorales
    caja(L, -12, 12, 52, 58, -11, 11, g, -1)                               # cuello
    caja(L, -18, 18, 56, 80, -16, 17, g, 0)                                # cara
    caja(L, -17, 17, 56, 64, -18, 14, g, 0.3)                              # quijada
    for s in (-1, 1):
        caja(L, min(s * 13, s * 20), max(s * 13, s * 20), 63, 70, -17, 9, g, 0.4)        # pómulos
    caja(L, -22, 22, 78, 90, -20, 17, g, 0.7)                              # el casco: frente ancha que sobresale
    caja(L, 14, 24, 85, 92, -22, -14, None)                                # la muesca rota de la ceja
    caja(L, 18, 24, 81, 85, -22, -17, None)
    bloques(L, (16, 13, 60), 5)
    x, y, z = fina(L)
    pinta(L, (y > 74) & (y < 78) & (z < -14), tono=-1.5, sobre=(g,))        # la sombra bajo el casco
    for s in (-1, 1):                                                      # los ojos, abiertos
        caja(L, min(s * 3, s * 13), max(s * 3, s * 13), 68, 74, -17, -15, "luzAmbar")
    caja(L, -9, 9, 33, 51, -22, -17, g, 1.5)                               # el corazón: marco cuadrado…
    caja(L, -6, 6, 36, 48, -23, -19, "luzAmbar")                           # …y su luz
    grieta(L, [(0, 33), (0, 28), (-5, 28), (-5, 20), (3, 20), (3, 9), (-2, 9), (-2, 1)], -19, -13, "luzAmbar", "z", 1.0)      # la grieta que le baja del corazón
    nevar(L, lleno=0.8, celda=12, sem=2, alto=2, zona=(y > 50) & (y < 58) & (np.abs(x) > 16))       # nieve en los hombros
    nevar(L, lleno=0.6, celda=11, sem=4, alto=1, zona=y > 86)
    return L


def coloso_brazo():
    """Del hombro al codo; cuelga hacia −Y. Parejo por los dos lados."""
    L = Lz(34, 56, 34, (-17, -44, -17), 52)
    g = "granito"
    caja(L, -10, 10, -40, -6, -10, 10, g, -0.3)
    caja(L, -12, 12, -44, -36, -12, 12, g, 0.3)                            # el codo
    caja(L, -15, 15, -9, 8, -15, 15, g, 0.5)                               # la hombrera
    bloques(L, (15, 12, 15), 7)
    nevar(L, lleno=0.75, celda=10, sem=1, alto=1, zona=fina(L)[1] > 0)
    return L


def coloso_mano():
    """Del codo al puño cerrado; cuelga hacia −Y. Pareja por los dos lados."""
    L = Lz(40, 60, 40, (-20, -54, -20), 53)
    g = "granito"
    caja(L, -11, 11, -30, 4, -11, 11, g, 0)                                # antebrazo
    caja(L, -18, 18, -52, -27, -17, 17, g, 0.3)                            # el puño, bien gordo
    caja(L, -16, 16, -54, -50, -15, 15, g, 0.5)
    caja(L, -18, 18, -50, -40, -20, -17, g, 0.6)                           # los nudillos, que sobresalen
    caja(L, -18, 18, -40, -30, -19, -17, g, 0.3)
    for x0 in (-10, -1, 8):                                                # los cuatro dedos
        caja(L, x0, x0 + 2, -56, -46, -21, 21, None)
        caja(L, x0, x0 + 2, -56, -30, -21, -15, None)
    bloques(L, (40, 13, 40), 9)
    x, y, z = fina(L)
    pinta(L, (y > -41) & (y < -39) & (z < 0), tono=-1.5, sobre=(g,))        # el pliegue de los dedos
    caja(L, -13, 13, -24, -17, -13, 13, "bronceV", 0)                      # la banda de bronce
    pinta(L, (y > -22) & (y < -19) & ((np.floor((x + z) / 3) % 2) == 0), tono=1.5, sobre=("bronceV",))
    nevar(L, lleno=0.5, celda=5, sem=3, zona=y > -30)
    return L


def puno_gigante():
    """Un puño suelto con su muñeca, nudillos a −Z; parejo a izquierda y derecha (sin pulgar)."""
    L = Lz(42, 42, 52, (-21, -20, -33), 54)
    g = "granito"
    caja(L, -16, 16, -14, 15, -20, 8, g, 0)
    caja(L, -18, 18, -12, 19, -29, -18, g, 0.3)                            # los nudillos
    caja(L, -18, 18, -18, -9, -27, -7, g, -0.5)                            # los dedos doblados
    for x0 in (-10, -1, 8):
        caja(L, x0, x0 + 2, 13, 20, -30, -15, None)
        caja(L, x0, x0 + 2, -19, 20, -30, -27, None)
    caja(L, -11, 11, -10, 11, 7, 11, g, -1)
    bloques(L, (42, 15, 14), 3)
    x, y, z = fina(L)
    pinta(L, (y > 1) & (y < 3) & (z < -27), tono=-1.5, sobre=(g,))
    caja(L, -6, 6, 14, 17, -14, -4, g, 1.5)
    caja(L, -4, 4, 14, 18, -12, -6, "luzAmbar")
    grieta(L, [(4, -9), (10, -9), (10, 2), (13, 2)], 11, 15, "luzAmbar")
    grieta(L, [(-4, -9), (-10, -9), (-10, 2), (-13, 2)], 11, 15, "luzAmbar")
    nevar(L, lleno=1.0, sem=3, zona=(z < -17) & (y > 14))
    # por detrás, que es como lo ve quien lo lanza: la muñeca de granito, un brazalete angosto de bronce y la luz adentro
    caja(L, -9, 9, -9, 9, 8, 15, g, -0.5)
    caja(L, -11, 11, -11, 11, 11, 15, "bronceV", -1)
    pinta(L, (np.floor((x + y) / 3) % 2 == 0) & (z > 11) & (z < 14), tono=1.5, sobre=("bronceV",))
    caja(L, -6, 6, -6, 6, 12, 16, None)
    caja(L, -6, 6, -6, 6, 11, 13, "luzAmbar")
    return L


PUNOS = dict(ColosoBusto=(coloso_busto, 640), ColosoBrazo=(coloso_brazo, 160), ColosoMano=(coloso_mano, 260), PunoGigante=(puno_gigante, 240))


def hacer_kit(nombre, piezas, carpeta="sal"):
    M = Modelo(nombre)
    for n, (f, _) in piezas.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen8(carpeta, nombre, {n: t for n, (_, t) in piezas.items()})


# ═════════════════════════ LA FLOR DEVORADORA (PoderJungla) ═════════════════════════
BISAGRA = (0, 20, 13)             # la bisagra de cada pétalo respecto al pie del cáliz, en cubitos, antes de girar 36° + 72°·k en Y


def flor_caliz():
    """La copa verde con sus cinco sépalos y la garganta amarilla con luz. Origen abajo, al centro."""
    L = Lz(48, 30, 48, (-24, 0, -24), 61)
    x, y, z = gruesa(L, 4, 1, 4)
    r = np.hypot(x, z)
    L.forma((np.maximum(np.abs(x), np.abs(z)) <= 7) & (y < 10), "selva", -1.5)       # el pie
    L.forma((r <= 16.5) & (y > 9) & (y < 23), "selva", 0)                  # la copa
    x6, _, z6 = gruesa(L, 6, 1, 6)
    lob = np.cos(2.5 * np.arctan2(x6, z6)) ** 2
    L.forma((np.hypot(x6, z6) <= 12 + 10 * lob ** 0.6) & (np.hypot(x6, z6) > 12) & (y > 15) & (y < 19) & (lob > 0.3), "selva", 1.5)       # los sépalos
    L.forma((r <= 11) & (y > 17), None)                                    # el hueco de la garganta
    X, Y, Z = fina(L)
    rr = np.hypot(X, Z)
    pinta(L, (rr < 12.5) & (Y > 12) & vecino(L, 0, 1, 0), "polen", 0)
    pinta(L, (np.abs(X) < 5) & (np.abs(Z) < 5) & (Y > 12) & vecino(L, 0, 1, 0), "luzPolen")
    pinta(L, (rr > 19) & (Y > 15), tono=2.5, sobre=("selva",))
    pinta(L, (np.floor(np.degrees(np.arctan2(X, Z)) / 12) % 3 == 0) & (Y < 15), mas=-1, sobre=("selva",))      # costillas
    return L


def ancho_petalo(v):
    return np.floor((7 + 17 * np.sin(np.pi * np.clip(v * 1.1, 0, 1) ** 0.85) ** 0.8) / 2) * 2


def curva_petalo(v):
    return np.round(9 * np.sin(np.pi * v) - 12 * v ** 2)


def flor_petalo():
    """Un pétalo en ocho escalones gordos: bisagra abajo (origen), sube a +Y y se curva a −Z (hacia adentro). Espinas de marfil en el borde, como dientes."""
    L = Lz(52, 70, 40, (-26, -2, -24), 62)
    x, y, z = fina(L)
    v = (np.floor(np.clip(y, 0, 63.9) / 8) * 8 + 4) / 64                  # el centro de cada escalón
    w, zc = ancho_petalo(v), curva_petalo(v)
    L.forma((np.abs(x) < w) & (z > zc - 2) & (z < zc + 3) & (y > 0) & (y < 64), "fucsia", 0)
    pinta(L, vecino(L, 0, 0, 1), tono=-1)                                  # por fuera, más oscuro
    pinta(L, y < 8, mas=-1)
    pinta(L, (np.abs(x) > w - 3) | (y > 58), tono=2)                       # la orilla clara
    dentro = vecino(L, 0, 0, -1) | vecino(L, 0, 1, 0)
    pinta(L, dentro & (np.abs(x) < 2) & (y > 6) & (y < 52), tono=1.5)       # la vena del centro
    pinta(L, dentro & (np.floor((y + np.abs(x) * 1.2) / 3) % 4 == 0) & (np.abs(x) < w - 4) & (y < 48), mas=1)
    pinta(L, dentro & (azar3(np.floor(x / 2), np.floor(y / 2), 0 * z, 3) < 0.3) & (y < 16) & (np.abs(x) < 8), "marfil", 0)      # motas en la garganta
    for yy in (24, 40, 56):                                                # las espinas
        vv = (yy + 4) / 64
        ww, zz = float(ancho_petalo(vv)), float(curva_petalo(vv))
        for s in (-1, 1):
            caja(L, min(s * (ww - 5), s * ww), max(s * (ww - 5), s * ww), yy + 1, yy + 7, zz - 7, zz - 2, "marfil", 0.5)
            caja(L, min(s * (ww - 4), s * (ww - 1)), max(s * (ww - 4), s * (ww - 1)), yy + 2, yy + 5, zz - 11, zz - 7, "marfil", 1.5)      # la punta, para que de lejos se lea colmillo
    return L


def raiz_garfio():
    """Raíz gruesa que brota del piso y se dobla como garra, la punta hacia −Z."""
    L = Lz(16, 52, 42, (-8, 0, -32), 63)
    x, y, z = gruesa(L, 3, 3, 3)
    pts = [(4, -2, 6.5), (6, 14, 6), (4, 28, 5.5), (-4, 39, 5), (-14, 44, 4), (-22, 40, 3), (-27, 32, 1.6)]
    si = np.zeros(L.m.shape, bool)
    punta = np.zeros(L.m.shape, bool)
    for k, ((z0, y0, r0), (z1, y1, r1)) in enumerate(zip(pts[:-1], pts[1:])):
        d = np.array([z1 - z0, y1 - y0], float)
        t = np.clip(((z - z0) * d[0] + (y - y0) * d[1]) / (d @ d), 0, 1)
        r = r0 + (r1 - r0) * t
        m = np.broadcast_to((np.hypot(z - z0 - t * d[0], y - y0 - t * d[1]) <= r) & (np.abs(x) <= r) & (y > 0), si.shape)
        si |= m
        if k == len(pts) - 2:
            punta |= m
    L.forma(si, "raiz", 0)
    L.forma(punta, "marfil", -0.5)
    X, Y, Z = fina(L)
    pinta(L, np.floor((Y + Z * 0.5) / 2) % 4 == 0, mas=-1.2, sobre=("raiz",))          # corteza
    pinta(L, vecino(L, 0, 1, 0) & (azar3(np.floor(X / 3), 0 * Y, np.floor(Z / 3), 2) < 0.5), "selva", 1, sobre=("raiz",))     # musgo arriba
    return L


def liana_tramo():
    """Tramo de liana con hojitas: origen en su punta de adelante, cuerpo a +Z."""
    L = Lz(16, 10, 28, (-8, -5, -2), 64)
    caja(L, -2, 2, -2, 2, -2, 9, "lianaM", 0)
    caja(L, -2, 2, -1, 3, 7, 17, "lianaM", 0.5)
    caja(L, -2, 2, -2, 2, 15, 26, "lianaM", -0.5)
    X, Y, Z = fina(L)
    pinta(L, np.floor((Z + X) / 2) % 3 == 0, mas=-1.2)
    caja(L, 2, 7, 0, 1, 3, 8, "selva", 1.5)
    caja(L, -7, -2, 1, 2, 11, 16, "selva", 0.5)
    caja(L, 2, 6, 0, 1, 19, 23, "selva", 1.5)
    return L


def liana_punta():
    """La punta: un gancho abierto de zarcillo que se va adelgazando. Origen atrás, hacia −Z."""
    L = Lz(8, 18, 22, (-4, -4, -19), 65)
    caja(L, -2, 2, -2, 2, -12, 2, "lianaM", 0)                             # el tallo
    caja(L, -2, 2, -2, 6, -16, -12, "lianaM", 0.5)                         # sube
    caja(L, -1, 1, 6, 9, -16, -8, "lianaM", 1.2)                           # se echa para atrás, más delgado
    caja(L, -1, 1, 4, 6, -9, -8, "selva", 2)                               # y la puntita tierna, colgando
    return L


def hoja_selva():
    """Hoja grande y sencilla, de una pieza, con su nervio: origen en el tallo, se extiende a −Z."""
    L = Lz(22, 4, 36, (-11, -1, -33), 66)
    x, y, z = gruesa(L, 2, 1, 4)
    u = np.clip(-z / 32, 0, 1)
    L.forma((np.abs(x) < 1 + 8 * np.sin(np.pi * u ** 0.75) ** 0.7) & (y > 0) & (y < 1) & (z < -1) & (z > -32), "selva", 0)
    X, Y, Z = fina(L)
    pinta(L, X > 0, mas=1)
    pinta(L, np.floor((-Z + np.abs(X) * 1.3) / 1) % 6 == 0, mas=1)
    pinta(L, np.abs(X) < 1, tono=2.5)
    caja(L, -1, 1, 0, 2, -3, 1, "lianaM", 0)
    return L


def espina_selva():
    """Dardo de espina, punta a −Z, con dos hojitas atrás."""
    L = Lz(14, 6, 22, (-7, -3, -20), 67)
    caja(L, -6, 6, 0, 1, -3, 1, "selva", 1.5)
    caja(L, -2, 2, -2, 2, -8, 0, "raiz", 0)
    caja(L, -1, 1, -1, 1, -19, -8, "marfil", -0.5)
    pinta(L, fina(L)[2] < -15, tono=1.5, sobre=("marfil",))
    return L


def flor_chica():
    """Florecita de cinco pétalos anchos que se enciman, vista desde arriba. Origen abajo."""
    L = Lz(16, 5, 16, (-8, 0, -8), 68)
    x, y, z = gruesa(L, 2, 1, 2)
    si = np.zeros(L.m.shape, bool)
    for k in range(5):
        a = np.radians(90 + 72 * k)
        si |= np.broadcast_to((np.hypot(x - 3.3 * np.cos(a), z - 3.3 * np.sin(a)) < 3.4) & (y > 0) & (y < 2), si.shape)
    L.forma(si, "fucsia", 1.5)
    X, Y, Z = fina(L)
    pinta(L, np.hypot(X, Z) > 5, tono=2.5)
    caja(L, -2, 2, 1, 3, -2, 2, "polen", 0)
    return L


JUNGLA = dict(FlorCaliz=(flor_caliz, 260), FlorPetalo=(flor_petalo, 200), RaizGarfio=(raiz_garfio, 150), LianaTramo=(liana_tramo, 90), LianaPunta=(liana_punta, 80),
              HojaSelva=(hoja_selva, 70), EspinaSelva=(espina_selva, 60), FlorChica=(flor_chica, 70))


# ═════════════════════════ EL ESCONDITE (ManosColoso) ═════════════════════════
DEDOS = ((25, 38, 43, 2), (4, 17, 50, 0), (-17, -4, 44, 0), (-38, -26, 34, -2))      # índice, medio, anular y meñique: x0, x1, largo y cuánto se abre
MANO_EN, MANO_GIRO = (8.5, 0, -3), 135      # dónde va la derecha respecto a la roca (el jugador llega por +Z); la izquierda, en −X y con giro −135


def mano_coloso():
    """Mano de piedra que brota de la nieve: muñeca abajo, dedos arriba a medio doblar hacia la palma (−Z), pulgar a +X."""
    L = Lz(112, 108, 56, (-42, 0, -32), 71)
    g = "granito"
    caja(L, -20, 20, 0, 12, -8, 9, g, -0.5)                                # la muñeca
    caja(L, -34, 34, 10, 54, -10, 11, g, 0)                                # la palma
    caja(L, -35, -26, 9, 20, -11, 12, None)                                # con las esquinas de abajo comidas
    caja(L, -35, -30, 9, 30, -11, 12, None)
    caja(L, 26, 35, 9, 16, -11, 12, None)
    caja(L, 12, 34, 16, 36, -13, -10, g, 0.5)                              # la almohadilla del pulgar
    hielo = []
    for x0, x1, largo, abre in DEDOS:
        h1 = round(largo * 0.5)
        caja(L, x0, x1, 53, 54 + h1, -7, 8, g, 0.2)                        # primera falange, derecha
        caja(L, x0, x1, 51, 59, 8, 11, g, 0.6)                             # el nudillo, por el dorso
        s = round(largo * 0.5 * 0.8 / 3)
        for k in range(3):                                                 # la segunda, doblada hacia la palma
            y0 = 54 + h1 + k * s
            caja(L, x0 + abre, x1 + abre, y0 - 1, y0 + s, -12 - 5 * k, 3 - 5 * k, g, 0.4)
        hielo.append(((x0 + x1) / 2 + abre, 54 + h1 + 2 * s - 1))
    caja(L, 33, 47, 16, 34, -6, 8, g, 0.2)                                 # el pulgar: sale del costado, en escalera
    caja(L, 43, 57, 26, 46, -6, 8, g, 0.2)
    caja(L, 52, 66, 40, 58, -12, 2, g, 0.4)                                # y su segunda falange, hacia la palma
    bloques(L, (33, 26, 40), 4)
    x, y, z = fina(L)
    for x0, x1, largo, abre in DEDOS:                                      # el pliegue de cada dedo
        pinta(L, (np.abs(y - 54 - round(largo * 0.5)) < 1) & (x > x0 - 3) & (x < x1 + 3), tono=-1.5, sobre=(g,))
    pinta(L, (np.abs(y - 53) < 1) & (z < 0), tono=-1.5, sobre=(g,))        # y la raya donde nacen
    pinta(L, (np.abs(x) < 22) & (y > 22) & (y < 48) & (z < -9), mas=-0.8, sobre=(g,))      # el hueco de la palma, más oscuro
    grieta(L, [(-22, 16), (-22, 26), (-8, 26), (-8, 36), (8, 36), (8, 46), (24, 46), (24, 53)], -14, -4, "luzAmbar", "z", 1.5)      # la grieta que cruza la palma
    for (cx, y1), largo in zip(hielo[1:3], (11, 8)):                       # carámbanos bajo las yemas
        caja(L, cx - 2, cx + 1, y1 - largo, y1, -21, -18, "hieloC", 0)
        caja(L, cx - 1, cx, y1 - largo - 4, y1 - largo, -20, -19, "hieloC", 1.5)
    caja(L, 20, 22, 42, 54, -12, -10, "hieloC", 1)                     # y uno chico entre dos dedos
    arriba = vecino(L, 0, 1, 0) & (L.m == NUM[g])
    pinta(L, arriba & np.broadcast_to((y > 50) | (x > 34), arriba.shape), "escarcha", 0)   # escarcha en yemas, nudillos y pulgar
    caja(L, -30, 30, 0, 4, -20, 20, "escarcha", -0.5)                      # el montón de nieve de la muñeca
    caja(L, -24, 22, 4, 7, -13, 15, "escarcha", 0.5)
    return L


def piedra_punos():
    """Donde descansan los puños: dos gradas de granito con nieve y una roca partida, cruzadas por la misma grieta ámbar de las manos."""
    L = Lz(96, 40, 96, (-48, 0, -48), 83)
    g = "granito"
    caja(L, -44, 44, 0, 7, -44, 44, g, -0.6)                               # la grada de abajo
    caja(L, -33, 33, 7, 12, -33, 33, g, 0)                                 # la de arriba
    for sx in (-1, 1):                                                     # con las esquinas comidas
        for sz in (-1, 1):
            q = 10 if sx == sz else 6
            caja(L, min(sx * 45, sx * (44 - q)), max(sx * 45, sx * (44 - q)), -1, 8, min(sz * 45, sz * (44 - q)), max(sz * 45, sz * (44 - q)), None)
            caja(L, min(sx * 34, sx * 28), max(sx * 34, sx * 28), 7, 13, min(sz * 34, sz * 28), max(sz * 34, sz * 28), None)
    caja(L, -19, 19, 12, 23, -18, 18, g, 0.2)                              # la roca: ancha abajo y escalonada
    caja(L, -17, 16, 23, 29, -15, 14, g, 0.4)
    caja(L, -14, 13, 29, 32, -12, 11, g, 0.6)
    caja(L, 11, 20, 17, 24, -19, -9, None)                                 # le faltan dos pedazos
    caja(L, -20, -12, 19, 24, 9, 19, None)
    caja(L, 24, 33, 12, 17, 14, 24, g, 0.3)                                # y ahí quedaron, tirados en la grada
    caja(L, -34, -26, 12, 16, -22, -13, g, 0.2)
    bloques(L, (22, 9, 22), 6)
    x, y, z = fina(L)

    def suave(c, sem):                                                     # manchas grandes y parejas, entre 0 y 1
        a, b = np.floor(x / c), np.floor(z / c)
        u, v = x / c - a, z / c - b
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        h = lambda da, db: azar3(a + da, 0 * y, b + db, sem)  # noqa: E731
        return (h(0, 0) * (1 - u) + h(1, 0) * u) * (1 - v) + (h(0, 1) * (1 - u) + h(1, 1) * u) * v
    lejos = np.maximum(np.abs(x), np.abs(z))
    arriba = vecino(L, 0, 1, 0) & (L.m == NUM[g])
    manto = ((y < 8) & (lejos > 34 + 7 * suave(13, 3))) | ((y > 8) & (y < 18) & (lejos > 20 + 11 * suave(11, 5))) | ((y > 18) & (lejos > 8 + 7 * suave(9, 8)))      # un manto por las orillas de cada grada
    pinta(L, arriba & np.broadcast_to(manto, arriba.shape), "escarcha", 0)
    pinta(L, arriba & np.broadcast_to(manto & (suave(9, 21) > .62), arriba.shape), "escarcha", -1)
    luz = "luzAmbar"
    grieta(L, [(-2, 11), (-2, 21), (7, 21), (7, 34), (-4, 34), (-4, 44)], 2, 33, luz, "y", 1)      # baja de la roca hacia quien llega…
    grieta(L, [(13, -5), (22, -5), (22, -16), (31, -16), (31, -27), (44, -27)], 2, 33, luz, "y", 1)  # …y hacia cada mano
    grieta(L, [(-14, -4), (-23, -4), (-23, -18), (-34, -18), (-34, -30)], 2, 33, luz, "y", 1)
    x, y, z = fina(L)
    frente = (z > 0) & np.broadcast_to((np.abs(x + 2) < 1.5) & (y > 12) & (y < 32), L.m.shape) & vecino(L, 0, 0, 1)      # y se ve bajar por la cara de la roca
    L.m[frente] = NUM[luz]
    L.t[frente] = 0
    return L


MANOS = dict(ManoColoso=760, ManoColosoIzq=760, PiedraPunos=560)


def hacer_manos(carpeta="sal"):
    M = Modelo("ManosColoso")
    L = mano_coloso()
    M.pieza("ManoColoso", "", (0, 0, 0), L)
    M.pieza("ManoColosoIzq", "", (0, 0, 0), L, espejo=True)
    M.pieza("PiedraPunos", "", (0, 0, 0), piedra_punos())
    M.exportar(carpeta)
    return resumen8(carpeta, "ManosColoso", MANOS)


# ═════════════════════════ FOTOS ═════════════════════════
FAMP, FAMJ = "#80B0FF", "#60D654"


def colores(F):
    F.COLOR.update(Punos=FAMP, PunosIzq=FAMP, Jungla=FAMJ)
    F.COLOR2.update(Punos=AMBAR, PunosIzq=AMBAR, Jungla="#FF5CAA")


def fila(F, modelo, grupos, sep=1.0, escala=0.5, luces=None):
    """Acomoda grupos de piezas (nombres, giro) en una fila, de izquierda a derecha, parados sobre la misma línea. Regresa (cosas, ancho, alto)."""
    cosas, z, alto = [], 0.0, 0.0
    for grupo, rot in grupos:
        lo, hi = F.limites(modelo, grupo)
        R = F.matriz(rot)
        k = escala / 0.5
        esq = np.array([R @ np.array([x, yy, zz]) for x in (lo[0], hi[0]) for yy in (lo[1], hi[1]) for zz in (lo[2], hi[2])]) * k
        a, b = esq.min(0), esq.max(0)
        for q in grupo:
            cosas.append(F.pon(modelo, q, [0, -a[1], -z - b[2]], rot, escala, rareza=4, luces=luces))
        z += (b[2] - a[2]) + sep
        alto = max(alto, b[1] - a[1])
    for c in cosas:
        c["en"][2] += (z - sep) / 2
    return cosas, z - sep, alto


def hoja_fotos(F, n, modelo, filas, ancho=2600, sep=1.0, escala=0.5, luces=None, margen=0.6):
    """Hoja de varias filas, cada una con su silueta debajo."""
    from PIL import Image
    fotos, tam = [], []
    for k, grupos in enumerate(filas):
        cosas, w, h = fila(F, modelo, grupos, sep, escala, luces)
        alto = h + 2 * margen
        for c in cosas:
            c["en"][1] -= h / 2
        f = dict(n=f"{n}_{k}", ancho=ancho, alto=int(ancho * alto / (w + 2 * margen)), orto=alto, camara=[80, 0, 0], mira=[0, 0, 0], cosas=cosas, fondo=F.FONDO, brillo=.3, brilloU=.9, luz=dict(F.LUZ, radio=16))
        fotos += [f, dict(f, n=f"{n}_{k}s", fondo="#FF00FF", brillo=0, brilloU=0)]
    F.plan(fotos)
    partes = []
    for k in range(len(filas)):
        con_silueta(F.SAL / f"{n}_{k}.png", F.SAL / f"{n}_{k}s.png", 0.5)
        partes.append(Image.open(F.SAL / f"{n}_{k}.png").convert("RGB"))
        (F.SAL / f"{n}_{k}.png").unlink()
    H = Image.new("RGB", (ancho, sum(p.height for p in partes)), (255, 255, 255))
    y = 0
    for p in partes:
        H.paste(p, (0, y))
        y += p.height
    H.save(F.SAL / f"{n}.png")


def fotos_armas3():
    import fotos_armas as F
    colores(F)
    lado, frente, atras, juego = (0, 0, 0), (0, -90, 0), (0, 90, 0), (35, 125, 0)
    hoja_fotos(F, "Armas3_hoja", "Armas3", [
        [(["Punos"], lado), (["Punos"], frente), (["Punos"], atras), (["Punos"], juego), (["Punos"], (90, 0, 0))],
        [(["PunosIzq"], frente), (["PunosIzq"], juego), (["Punos", "PunosDespierta"], lado), (["Punos", "PunosDespierta"], juego), (["PunosIzq", "PunosDespierta"], frente)],
        [(["Jungla"], F.PARADA), (["Jungla", "JunglaDespierta"], F.PARADA), (["Jungla", "JunglaDespierta"], (90, 90, 0)), (["GemaJungla"], (0, -60, 0)), (["GemaJungla"], (0, 125, 0))]])


def piso(F, c="#7F96C0", y=0.0, lado=120):
    return [F.caja([lado, 0.4, lado], [0, y - 0.2, 0], c)]


def coloso(F, o, brazo, mano, abre=0):
    """El coloso armado en o (su cintura). brazo/mano = giro en X de cada tramo (0 cuelga; positivo lo lleva al frente)."""
    lz = {AMBAR: AMBAR}
    cs = [F.pon("PoderPunos", "ColosoBusto", o, (0, 0, 0), 1, luces=lz)]
    for s in (1, -1):
        h = np.array(o, float) + np.array(HOMBRO_C) / 8 * np.array([s, 1, 1])
        r1 = (brazo, 0, s * abre)
        cs.append(F.pon("PoderPunos", "ColosoBrazo", h, r1, 1, luces=lz))
        codo = h + F.matriz(r1) @ (np.array(CODO_C) / 8)
        cs.append(F.pon("PoderPunos", "ColosoMano", codo, (mano, 0, s * abre), 1, luces=lz))
    return cs


def fotos_punos():
    import fotos_armas as F
    cosas = coloso(F, [10, 0, 0], 105, 150, 6) + coloso(F, [-10, 0, 0], 48, 78, 4)
    cosas.append(F.pon("PoderPunos", "PunoGigante", [0, 2.4, -14], (0, 35, 0), 1, luces={AMBAR: AMBAR}))
    F.plan([dict(n="PoderPunos_escena", ancho=2400, alto=1300, fov=30, camara=[4, 9, -52], mira=[0, 5.5, 0], cosas=cosas, extra=piso(F), fondo=F.FONDO, brillo=.3, brilloU=.9,
                 luz=dict(F.LUZ, desde=[-20, 40, -40], radio=40, contraDesde=[20, 10, 30]))])


def flor(F, o, abre, giro=0):
    """La flor armada en o (el pie del cáliz). abre = grados que cada pétalo se acuesta hacia afuera (0 = cerrada)."""
    lz = {POLEN: POLEN}
    cs = [F.pon("PoderJungla", "FlorCaliz", o, (0, giro, 0), 1, luces=lz)]
    for k in range(5):
        a = giro + 36 + 72 * k
        b = np.array(o, float) + F.matriz((0, a, 0)) @ (np.array(BISAGRA) / 8)
        cs.append(F.pon("PoderJungla", "FlorPetalo", b, (abre, a, 0), 1, luces=lz))
    return cs


def fotos_jungla():
    import fotos_armas as F
    J = lambda n, p, r=(0, 0, 0): F.pon("PoderJungla", n, p, r, 1, luces={})
    cosas = flor(F, [-14, 0, 0], 0) + flor(F, [0, 0, 0], 42) + flor(F, [15, 0, 2], 96)
    for k, (x, z, g) in enumerate(((-18, -5, 200), (-8, -6, 150), (-13, 6, 20), (7, -7, 170), (23, -6, 200))):
        cosas.append(J("RaizGarfio", [x, 0, z], (0, g, 0)))
    p = np.array([2.0, 0.6, -11.0])                                       # una liana: tres tramos que doblan 30° y su punta
    for k in range(3):
        r = (0, 90 + 30 * k, 0)
        cosas.append(J("LianaTramo", p, r))
        p = p + F.matriz(r) @ np.array([0, 0, 3.0])
    cosas.append(J("LianaPunta", [2.0, 0.6, -11.0], (0, 90, 0)))
    for k, (x, z, g) in enumerate(((-6, -10, 30), (-4.5, -11.5, 100), (20, -10, -40))):
        cosas.append(J("HojaSelva", [x, 0.3, z], (-15, g, 0)))
    for k in range(3):
        cosas.append(J("EspinaSelva", [-12 + k * 1.6, 3 + k * 0.5, -10], (10, 60, 0)))
        cosas.append(J("FlorChica", [10 + k * 2.2, 0.2, -11 - (k % 2) * 1.5], (0, 30 * k, 0)))
    F.plan([dict(n="PoderJungla_escena", ancho=2400, alto=1300, fov=36, camara=[0, 18, -46], mira=[0.5, 3.0, 0], cosas=cosas, extra=piso(F, "#3A4A34"), fondo=F.FONDO, brillo=.3, brilloU=.9,
                 luz=dict(F.LUZ, desde=[-20, 40, -40], radio=40, contraDesde=[20, 10, 30]))])


def muneco(F, o, guardia):
    """Muñeco de cajas visto de espaldas (mira a −Z). Regresa (cajas, [(mano, giro del puño) derecha e izquierda])."""
    P, R, PA = "#E0B088", "#3A5C9C", "#33384A"
    o = np.array(o, float)
    ex = [F.caja([2, 2, 1], list(o + [0, 3, 0]), R), F.caja([1.2, 1.2, 1.2], list(o + [0, 4.6, 0]), P),
          F.caja([0.95, 2, 1], list(o + [0.5, 1, 0]), PA), F.caja([0.95, 2, 1], list(o + [-0.5, 1, 0]), PA)]
    manos = []
    for s in (1, -1):
        if guardia:                                                        # guardia de boxeo: codos abajo, puños arriba y al frente
            q = 45 if s > 0 else 30
            d = np.array([0, np.sin(np.radians(q)), -np.cos(np.radians(q))])
            codo = o + [s * 1.5, 2.75, 0.1]
            ex.append(F.caja([1, 1.3, 1], list(o + [s * 1.5, 3.35, 0.05]), R))
            ex.append(F.caja([0.95, 1.7, 0.95], list(codo + d * 0.75), P, rot=[q - 90, 0, 0]))
            manos.append((codo + d * 1.6, (q, 0, 0)))
        else:
            ex.append(F.caja([1, 2, 1], list(o + [s * 1.5, 3, 0]), P))
            manos.append((o + [s * 1.5, 2.2, 0], (-90, -90 * s, 0)))
    return ex, manos


def fotos_mano3():
    """Con la cámara del juego: atrás y arriba, a 13 studs."""
    import fotos_armas as F
    from PIL import Image
    colores(F)
    fotos = []
    for fila_, que in enumerate(((("p", False, False), ("p", False, True), ("p", True, False)), (("p", True, True), ("j", 0, False), ("j", 0, True)))):
        cosas, extra = [], []
        for k, (tipo, guardia, desp) in enumerate(que):
            x = (k - 1) * 5.4
            if tipo == "p":
                ex, manos = muneco(F, [x, 0, 0], guardia)
                extra += ex
                for n, (m, rot) in zip(("Punos", "PunosIzq"), manos):
                    cosas += F.arma(n, m, rot, False, 4, "Armas3")
                    if desp:
                        cosas.append(F.pon("Armas3", "PunosDespierta", m, rot, rareza=4, luces=F.tinte("Punos", 4)))
            else:
                cosas.append(dict(modelo="Jugador", en=[x, 0, 0], sin=["Espada"]))
                cosas += F.arma("Jungla", [x + 1.72, 2.1, -0.3], (70, 10, 75), desp, 4, "Armas3")
        for i in range(-2, 2):
            for j in range(-3, 1):
                cosas.append(dict(modelo=("LosaA", "LosaB", "LosaC")[(i + 2 * j) % 3], en=[i * 16 + 8, 0, j * 16 + 8], giro=90 * ((i + 2 * j) % 4)))
        fotos.append(dict(n=f"Armas3_en_mano_{fila_}", ancho=2000, alto=950, fov=48, camara=[0, 9.5, 11], mira=[0, 3.0, -1], cosas=cosas, extra=extra, fondo="#2F6FD0", niebla=["#5A8FE0", 60, 200], brillo=.25, brilloU=.88,
                          luz=dict(desde=[-30, 60, 30], radio=40, fuerza=2.8, base=1.0, cielo="#c9d8f5", piso="#59604a")))
    F.plan(fotos)
    H = Image.new("RGB", (2000, 1900))
    for k in range(2):
        H.paste(Image.open(F.SAL / f"Armas3_en_mano_{k}.png").convert("RGB"), (0, k * 950))
        (F.SAL / f"Armas3_en_mano_{k}.png").unlink()
    H.save(F.SAL / "Armas3_en_mano.png")


def fotos_manos():
    """La roca en el origen, el jugador llega por +Z; las manos a los lados y un poco atrás, de tres cuartos."""
    import fotos_armas as F
    from PIL import Image
    colores(F)
    lz = {AMBAR: AMBAR}
    x, _, z = MANO_EN
    cosas = [F.pon("ManosColoso", "ManoColoso", [x, 0, z], (0, MANO_GIRO, 0), 1, luces=lz), F.pon("ManosColoso", "ManoColosoIzq", [-x, 0, z], (0, -MANO_GIRO, 0), 1, luces=lz)]
    roca = [F.caja([3.6, 1.6, 3.2], [0, 0.8, 0], "#34508A"), F.caja([2.6, 1.0, 2.4], [0.2, 2.0, 0], "#243660"), F.caja([3.2, 0.3, 2.8], [0, 1.75, 0], "#EAF6FF")]
    cosas.append(F.pon("ManosColoso", "PiedraPunos", [0, 0, 0], (0, 0, 0), 1, luces=lz))
    roca = []
    cosas += F.arma("Punos", [1.2, 5.2, 0], (90, 0, 0), False, 4, "Armas3") + F.arma("PunosIzq", [-1.2, 5.2, 0], (90, 0, 0), False, 4, "Armas3")
    cosas.append(dict(modelo="Jugador", en=[0, 0, 9], sin=["Espada"]))
    vista = dict(ancho=1500, alto=1000, cosas=cosas, extra=piso(F, "#8FA6CC") + roca, fondo="#27406E", brillo=.3, brilloU=.9, luz=dict(F.LUZ, desde=[20, 40, 30], radio=40, contraDesde=[-20, 10, -30]))
    juego = dict(vista, n="ManosColoso_escena_0", fov=58, camara=[0, 9.5, 22], mira=[0, 2.6, 0])      # 13 atrás del jugador, 8 arriba de su pecho, 20° hacia abajo
    F.plan([juego, dict(juego, n="ManosColoso_escena_0s", extra=roca, fondo="#FF00FF", brillo=0, brilloU=0),
            dict(vista, n="ManosColoso_escena_1", fov=42, camara=[4, 5, 24], mira=[0, 6, -2]), dict(vista, n="ManosColoso_escena_2", fov=42, camara=[-26, 7, -14], mira=[0, 6, -2])])
    con_silueta(F.SAL / "ManosColoso_escena_0.png", F.SAL / "ManosColoso_escena_0s.png")
    H = Image.new("RGB", (3000, 2000), (255, 255, 255))
    for k, en in enumerate(((0, 0), (1500, 0), (1500, 1000))):
        H.paste(Image.open(F.SAL / f"ManosColoso_escena_{k}.png").convert("RGB"), en)
        (F.SAL / f"ManosColoso_escena_{k}.png").unlink()
    H.save(F.SAL / "ManosColoso_escena.png")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    fotos = "fotos" in sys.argv
    if que in ("armas", "todo"):
        hacer_armas3()
        if fotos:
            fotos_armas3()
            fotos_mano3()
    if que in ("punos", "todo"):
        hacer_kit("PoderPunos", PUNOS)
        if fotos:
            fotos_punos()
    if que in ("jungla", "todo"):
        hacer_kit("PoderJungla", JUNGLA)
        if fotos:
            fotos_jungla()
    if que in ("manos", "todo"):
        hacer_manos()
        if fotos:
            fotos_manos()
