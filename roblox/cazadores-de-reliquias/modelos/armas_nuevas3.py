"""El tercer par de reliquias: Cadenas del Carcelero y Arenas del Tiempo.
Modelos `Armas4`, `PoderCadenas` y `PoderTiempo`.

Uso: armas_nuevas3.py [armas|cadenas|tiempo|todo] [fotos]

`Armas4`: 16 cubitos = 1 stud (el juego lo reduce a la mitad). Origen = centro de la mano; lo que pega apunta a −Z.
Los demás: 8 cubitos = 1 stud; cada pieza con su origen en su bisagra (ver notas/armas101.md).
"""
from armas import *
import armas_nuevas2 as _B

fina, resumen8, con_silueta = _B.fina, _B.resumen8, _B.con_silueta
caja, pinta, vecino, bloques, grieta, hacer_kit, piso = _B.caja, _B.pinta, _B.vecino, _B.bloques, _B.grieta, _B.hacer_kit, _B.piso
ROJA, OJO, ARENA = "#FF4664", "#FFE2B0", "#FFB08C"
for _n, _m in {
    "hierro": Material(["#120F1A", "#221D30", "#3A3448", "#5C5670", "#8E8AA4", "#CFCEDF"], 2, 0.3, 0.6, 0.3, 0.8),
    "cueroC": Material(["#2A1A1C", "#4A2C2C", "#6A4038"], 1, ruido=0.3),
    "laton": Material(["#4A3218", "#8A6428", "#C89A44", "#F2D07E"], 2, 0.3, 0.5, 0.25, 0.8),
    "oroR": Material(["#5A2C26", "#9A5444", "#D4866A", "#FFB48E", "#FFD9BE", "#FFF1E2"], 3, 0.2, 0.5, 0.2, 0.7),
    "noche": Material(["#15163A", "#262A62", "#3E4694", "#6470CC", "#A2B0FF"], 1, 0, 0.7, 0.25, 0.6),
    "pielT": Material(["#262A62", "#3E4694", "#6470CC", "#A2B0FF", "#D0D8FF"], 2, 0, 0.85, 0.3, 0.5),
    "vidrioT": Material(["#6470CC", "#A2B0FF", "#D0D8FF", "#F4F6FF"], 1, 0, 0.4, 0.15, 0.6),
    "arenaR": Material(["#D4866A", "#FFB48E", "#FFD9BE", "#FFF1E2"], 2, ruido=0.3),
    "macizo": Material(["#5A2C08", "#A85E10", "#E8A226", "#FFC63E", "#FFDC72", "#FFF0B4"], 2, 0.3, 0.45, 0.25, 0.8),
    "macizoC": Material(["#96520E", "#DE9A24", "#FFE58C", "#FFFAD8"], 2, 0.3, 0.4, 0.2, 0.8),
    "luzRoja": Material(luz=ROJA, derrame=0),
    "luzOjo": Material(luz=OJO, derrame=0),
    "luzArena": Material(luz=ARENA, derrame=0),
}.items():
    material(_n, _m)


def cantos(L, mats, mas=1.2, n=2):
    """Aclara los cantos (cubitos con aire por dos lados o más): el desgaste que separa las piezas oscuras."""
    c = sum(vecino(L, *d).astype(int) for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))) >= n
    L.t[c & np.isin(L.m, [NUM[m] for m in mats])] += mas


def ojo_llave(u, v, k=1.0, abre=True):
    """El ojo de la cerradura en un plano (u a los lados, v hacia abajo desde el centro del hoyo): hoyo redondo y ranura que se abre."""
    hoyo = u ** 2 + v ** 2 < (3.9 * k) ** 2
    ranura = (v >= 2 * k) & (v < 11 * k) & (np.abs(u) < np.where((v < 8.5 * k) | (not abre), 1.5 * k, 2.5 * k))
    return hoyo | ranura


# ═════════════════════════ CADENAS DEL CARCELERO (Armas4) ═════════════════════════
ARO_Z = -21.5                     # centro del aro del mango, en cubitos (16 = 1 stud)
PASO = 0.56                       # lo que avanza cada eslabón de la cadena, en studs


def cadenas_mango():
    L = Lz(12, 14, 46, (-6, -7, -29), 81)
    caja(L, -3, 3, -3, 3, -12, 13, "cueroC", 0)                            # el forro de cuero
    x, y, z = fina(L)
    pinta(L, (np.floor((z + y * 0.999 + x * 0.999) / 2) % 3 == 0), mas=-1, sobre=("cueroC",))
    pinta(L, (np.floor((z + y * 0.999 + x * 0.999) / 2) % 3 == 1), mas=1, sobre=("cueroC",))
    caja(L, -4, 4, -4, 4, -15, -12, "hierro", 1)                           # el cuello de hierro
    caja(L, -4, 4, -4, 4, 13, 15, "laton", 0)                              # el remate de latón
    caja(L, -3, 3, -3, 3, 15, 17, "laton", 1.5)
    caja(L, -2, 2, -7, 7, -28, -15, "hierro", 0.5)                         # el aro grueso
    caja(L, -3, 3, -3, 3, -24, -19, None)
    cantos(L, ("hierro", "laton"))
    return L


def eslabon(nx, ny, nz, g, sem=82):
    """Eslabón cuadrado y gordo, acostado en XZ, con su hoyo."""
    L = Lz(nx, ny, nz, (-nx / 2, -ny / 2, -nz / 2), sem)
    caja(L, -nx, nx, -ny, ny, -nz, nz, "hierro", 0.3)
    caja(L, -nx / 2 + g, nx / 2 - g, -ny, ny, -nz / 2 + g, nz / 2 - g, None)
    cantos(L, ("hierro",), 1.5)
    return L


def cadenas_candado(despierta=False):
    """El candado de la punta: cuelga de su arco (origen) y el cuerpo va hacia −Z; sus caras miran a ±Y."""
    L = Lz(28, 46, 44, (-14, -23, -39), 83)
    x, y, z = fina(L)
    if despierta:                                                          # sólo lo que se suma
        for cx in (-9, -3, 3, 9):                                          # la corona de puntas en el lado que pega
            caja(L, cx - 1.5, cx + 1.5, -2, 2, -33, -30, "laton", 0)
            caja(L, cx - 0.5, cx + 0.5, -1, 1, -36, -33, "laton", 1.5)
        for s in (1, -1):                                                  # la llave de luz metida en la cerradura
            a, b = sorted((s * 6, s * 13))
            caja(L, -1, 1, a, b, -18, -16, "rareza")
            a, b = sorted((s * 13, s * 20))
            caja(L, -1, 1, a, b, -21, -13, "rareza")
            a, b = sorted((s * 15, s * 18))
            caja(L, -2, 2, a, b, -19, -15, None)
        return L
    caja(L, -8, 8, -2, 2, -12, 2, "hierro", 1)                             # el arco, cuadrado
    caja(L, -5, 5, -3, 3, -12, -1, None)
    caja(L, -12, 12, -6, 6, -30, -10, "hierro", -1)                        # el cuerpo, casi negro
    borde = (np.abs(x) > 10) | (z < -28) | (z > -12)
    pinta(L, borde & (np.abs(y) > 5), "laton", 0)                          # borde de latón en las dos caras
    pinta(L, (np.abs(x) > 8) & ((z < -26) | (z > -14)) & (np.abs(y) > 5), "laton", 1.5)      # y las esquinas, más claras
    for s in (1, -1):                                                      # el ojo de la cerradura, por las dos caras
        a, b = sorted((s * 5, s * 7))
        cara = np.broadcast_to(ojo_llave(x, -17 - z) & (y > a) & (y < b), L.m.shape)
        L.forma(cara, None)
        a, b = sorted((s * 4, s * 6))
        L.forma(np.broadcast_to(ojo_llave(x, -17 - z) & (y > a) & (y < b), L.m.shape), "familia")
    cantos(L, ("hierro",), 1.5)
    return L


# ═════════════════════════ ARENAS DEL TIEMPO (Armas4) ═════════════════════════
def maciza(hacer):
    """La misma pieza, de oro macizo: como queda la cadena cuando despierta del todo."""
    L = hacer()
    pinta(L, True, "macizo", sobre=("hierro",))
    pinta(L, True, "macizoC", sobre=("laton",))
    return L


def alto_manecilla(z):
    """Media altura de la manecilla a lo largo: cuerpo que se adelgaza y punta ancha de lanza."""
    cuerpo = np.where((z < -13) & (z > -60), 2.5 + 2.0 * (z + 60) / 47, 0)
    punta = np.clip(8 * (1 - np.abs(z + 71) / 17), 0, 8)
    return np.maximum(cuerpo, punta)


def tiempo():
    P = Perfil(-90, 16, -14, 14)
    Z, Y = P.Z, P.Y
    Zq, Yq = P.q(2)
    hh = alto_manecilla(Zq)
    hoja = (np.abs(Yq) < hh) | (P.disco(-36, 0, 7, 2))
    gota = P.disco(-35, 0, 3.2) | ((Z < -35) & (Z > -45) & (np.abs(Y) < (Z + 45) * 0.32))
    hoja &= ~gota
    P.pon(hoja, "oroR", 1, -1.5)
    P.pon(hoja & (Y > 0), mas=-0.5)                                        # el lomo, más hondo
    P.pon(hoja & (Y < 0), mas=0.4)                                         # el filo, más vivo
    P.pon(P.orilla(0, -1, hoja) | P.orilla(-1, 0, hoja), mas=2)
    P.pon(P.orilla(0, 1, hoja), mas=0.3)
    P.pon(hoja & (np.abs(Y) < 1) & (((Z < -46) & (Z > -85)) | ((Z < -14) & (Z > -28))), "familia", 1)     # la raya de arena de luz
    # la guarda: medio engrane
    eng = P.pon((P.disco(-8, 0, 9, 2) & (Z < -7)), "oroR", 2, 1)
    for z0, z1, y0, y1 in ((-12, -7, 8, 12), (-12, -7, -12, -8), (-18, -14, 5, 9), (-18, -14, -9, -5)):
        P.pon(P.caja(z0, z1, y0, y1), "oroR", 2, 2)
    P.pon(P.caja(-12, -9, -1.5, 1.5), "rareza", 2)
    P.pon(P.caja(-7, -5, -6, 6), "oroR", 2, -1)
    m = mango(P, "noche", -5, 10, anillos=None)                            # el mango azul noche
    P.pon(P.caja(10, 12, -3.5, 3.5), "oroR", 3, 0)
    P.pon(P.caja(12, 15, -2, 2), "oroR", 2, 1.5)
    return P.lienzo(84)


def tiempo_d():
    """Despierta: la manecilla corta, abierta en V junto a la guarda, y chispas de arena por el lomo."""
    P = Perfil(-90, 16, -14, 26)
    Z, Y = P.Z, P.Y
    Zq, Yq = P.q(2)
    for k in range(5):                                                     # sube en escalera, a unos 30° de la grande
        P.pon(P.caja(-19 - 5 * k, -13 - 5 * k, 5 + 3 * k, 9 + 3 * k), "oroR", 0, 1)
    P.pon(P.caja(-42, -36, 15, 23), "oroR", 0, 2)                          # su punta ancha
    P.pon(P.caja(-45, -42, 18, 22), "oroR", 0, 2.5)
    P.pon(P.caja(-40, -38, 18, 20), "familia", 0)
    for z in (-52, -63, -74):
        y = float(alto_manecilla(np.array(float(z)))) + 2.5
        P.pon(P.caja(z - 1.5, z + 1.5, y - 1.5, y + 1.5), "rareza", 0)
    return P.lienzo(85)


def piramides(L, pasos, vidrio="noche"):
    """Dos pirámides de vidrio que se tocan por la punta. pasos = [(y0, y1, medio ancho, material o None)] de la de arriba."""
    for y0, y1, r, mat in pasos:
        caja(L, -r, r, y0, y1, -r, r, mat or vidrio, 0 if mat is None else 0)
    return L


def reloj(L, k, luz, postes):
    """Reloj de arena: ancho–angosto–ancho. Dos pirámides de vidrio claro punta con punta; la arena, en bandas de luz. k = tamaño."""
    pasos = ((0.72, 1.0, 1.0), (0.46, 0.72, 0.76), (0.24, 0.46, 0.52), (0.08, 0.24, 0.3))      # de la tapa al cuello: desde, hasta, medio ancho
    for s in (1, -1):
        for n, (a, b, r) in enumerate(pasos):
            y0, y1 = sorted((s * a * k, s * b * k))
            arena = (s > 0 and n >= 2)                                     # arriba, la arena llena la mitad de abajo
            caja(L, -r * k * 0.52, r * k * 0.52, y0, y1, -r * k * 0.52, r * k * 0.52, luz if arena else "vidrioT", 0.3 * n)
        caja(L, -k * 0.52, k * 0.52, -k, -k * 0.84, -k * 0.52, k * 0.52, luz) if s < 0 else None      # abajo, un montoncito
        y0, y1 = sorted((s * k, s * k * 1.2))
        caja(L, -k * 0.7, k * 0.7, y0, y1, -k * 0.7, k * 0.7, "oroR", 0)                    # las tapas
        for sx, sz in postes:
            g = max(1, round(k * 0.07))
            caja(L, sx * k * 0.66 - g, sx * k * 0.66 + g, -k, k, sz * k * 0.66 - g, sz * k * 0.66 + g, "oroR", -0.5)
    caja(L, -k * 0.07, k * 0.07, -k * 0.1, k * 0.1, -k * 0.07, k * 0.07, luz)                  # el hilo de arena en el cuello
    cantos(L, ("vidrioT",), 1.6)
    cantos(L, ("oroR",), 1.2)
    return L


def gema_tiempo():
    """Un relojito de arena: sólo dos postes, a los lados, para que de frente nada tape el vidrio."""
    L, c = cubo(34, 86)
    return reloj(L, 11.2, "familia", ((1, 0), (-1, 0)))


ARMAS4 = dict(CadenasMango=cadenas_mango, CadenasEslabon=lambda: eslabon(9, 3, 13, 3), CadenasCandado=cadenas_candado, CadenasDespierta=lambda: cadenas_candado(True),
              CadenasMangoOro=lambda: maciza(cadenas_mango), CadenasEslabonOro=lambda: maciza(lambda: eslabon(9, 3, 13, 3)), CadenasCandadoOro=lambda: maciza(cadenas_candado),
              Tiempo=tiempo, TiempoDespierta=tiempo_d, GemaTiempo=gema_tiempo)
TOPES4 = dict(CadenasMango=200, CadenasEslabon=60, CadenasCandado=260, CadenasDespierta=200, CadenasMangoOro=200, CadenasEslabonOro=60, CadenasCandadoOro=260, Tiempo=700, TiempoDespierta=260, GemaTiempo=300)


def hacer_armas4(carpeta="sal"):
    M = Modelo("Armas4")
    for n, f in ARMAS4.items():
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    return resumen(luces("Armas4", carpeta), TOPES4.get)


# ═════════════════════════ BAJO LLAVE (PoderCadenas) ═════════════════════════
HOMBRO_K = (58, 46, 0)            # el hombro del Carcelero respecto a su cintura, en cubitos (8 = 1 stud); el otro, en −X
CODO_K = (0, -40, 0)              # el codo respecto al hombro
ARCO_K = (0, 0, 0)                # el arco del candado gigante cerrado: su origen sobre el del cuerpo; abierto, 1.5 studs más arriba


def carcelero_busto():
    """Cabeza y torso del Carcelero, de frente a −Z, desde la cintura. La cabeza es un candado."""
    L = Lz(104, 98, 48, (-52, 0, -24), 91)
    h = "hierro"
    caja(L, -26, 26, 0, 16, -13, 13, h, -0.5)                              # cintura
    caja(L, -34, 34, 14, 28, -15, 15, h, 0)                                # vientre
    caja(L, -44, 44, 26, 50, -16, 17, h, 0.3)                              # pecho
    for s in (-1, 1):
        caja(L, min(s * 30, s * 50), max(s * 30, s * 50), 42, 56, -19, 19, h, 1)         # hombreras de placas
    caja(L, -10, 10, 50, 55, -10, 10, h, -1)                               # cuello
    caja(L, -19, 19, 54, 80, -15, 15, h, -0.5)                             # la cabeza: el cuerpo del candado
    for s in (-1, 1):
        caja(L, min(s * 10, s * 16), max(s * 10, s * 16), 80, 94, -4, 4, h, 1)           # su arco, cuadrado y pegado
    caja(L, -16, 16, 88, 94, -4, 4, h, 1)
    bloques(L, (22, 14, 60), 5, mat=h)
    x, y, z = fina(L)
    frente = z < -10
    cab = (y > 54) & (y < 80) & frente
    pinta(L, cab & ((np.abs(x) > 16) | (y > 77) | (y < 57)), "laton", 0)   # borde de latón de la cabeza
    pinta(L, cab & (np.abs(x) > 14) & ((y > 75) | (y < 59)), "laton", 1.5)
    caja(L, -9, 9, 57, 77, -17, -15, "laton", 0.5)                         # la chapa de la cerradura
    L.forma(np.broadcast_to(ojo_llave(x, 71 - y, 1.3) & (z > -18) & (z < -14), L.m.shape), "luzRoja")       # y su ojo encendido
    for s in (-1, 1):                                                      # remaches en las hombreras
        for cx in (34, 40, 46):
            pinta(L, (np.abs(x - s * cx) < 1) & (np.abs(y - 52) < 1) & frente, "laton", 1.5)
            pinta(L, (np.abs(x - s * cx) < 1) & (y > 55) & (np.abs(z) < 1), "laton", 1.5)
    caja(L, -17, 17, 28, 48, -18, -16, "laton", -0.5)                      # el marco de la rejilla del pecho
    caja(L, -14, 14, 31, 45, -19, -15, None)
    caja(L, -14, 14, 31, 45, -16, -14, "luzRoja")                          # la luz que arde adentro
    for cx in (-9, 0, 9):                                                  # barrotes gruesos, sólo verticales
        caja(L, cx - 2, cx + 2, 30, 46, -19, -16, h, 2)
    caja(L, -27, 27, 12, 17, -16, 14, "cueroC", 0.5)                       # el cinto
    caja(L, 8, 22, 3, 12, -17, -15, "laton", 0)                            # el aro de las llaves
    caja(L, 11, 19, 6, 10, -18, -14, None)
    for cx, largo in ((-4, 9), (2, 11), (-10, 8)):                         # tres llaves grandes
        caja(L, cx - 1, cx + 1, 12 - largo, 12, -17, -15, "laton", 1.5)
        caja(L, cx - 1, cx + 3, 12 - largo, 12 - largo + 3, -17, -15, "laton", 1.5)
        caja(L, cx - 2, cx + 2, 9, 12, -17, -15, "laton", 0.5)
    return L


def carcelero_brazo():
    """Del hombro al codo; cuelga hacia −Y. Con una vuelta de cadena. Parejo por los dos lados."""
    L = Lz(34, 56, 34, (-17, -44, -17), 92)
    h = "hierro"
    caja(L, -9, 9, -40, -6, -9, 9, h, -0.3)
    caja(L, -11, 11, -44, -36, -11, 11, h, 0.5)                            # el codo
    caja(L, -14, 14, -8, 8, -14, 14, h, 0.8)                               # la hombrera
    bloques(L, (30, 12, 30), 7, mat=h)
    caja(L, -11, 11, -27, -22, -11, 11, h, 2)                              # la vuelta de cadena
    caja(L, -11, 11, -20, -15, -11, 11, h, 2)
    x, y, z = fina(L)
    pinta(L, (y > -28) & (y < -14) & (np.floor((x + z + 40) / 4) % 2 == 0) & ((np.abs(x) > 9) | (np.abs(z) > 9)), tono=-0.5, sobre=(h,))
    for s in (-1, 1):
        pinta(L, (np.abs(x - s * 8) < 1) & (np.abs(y) < 1) & (np.abs(z) > 12), "laton", 1.5)
    return L


def carcelero_mano():
    """Del codo a la mano grande a medio cerrar, como quien va a agarrar un barril; cuelga hacia −Y. Pareja por los dos lados."""
    L = Lz(40, 62, 42, (-20, -56, -24), 93)
    h = "hierro"
    caja(L, -10, 10, -26, 4, -10, 10, h, 0)                                # antebrazo de placas
    caja(L, -12, 12, -14, -6, -12, 12, h, 1)
    caja(L, -12, 12, -30, -24, -12, 12, "laton", 0)                        # la muñequera
    caja(L, -17, 17, -44, -29, -7, 11, h, 0.2)                             # la palma, en bloque
    for x0 in (-17, -8, 1, 10):                                            # cuatro dedos gordos y cortos, de dos falanges
        caja(L, x0, x0 + 7, -51, -43, -13, 5, h, 0.6)
        caja(L, x0, x0 + 7, -55, -47, -21, -11, h, 1.0)
    caja(L, -5, 5, -41, -31, -15, -6, h, 0.8)                              # el pulgar, enfrente y al centro
    caja(L, -4, 4, -45, -38, -19, -13, h, 1.2)
    bloques(L, (40, 30, 44), 9, mat=h)
    x, y, z = fina(L)
    pinta(L, (np.floor((x + z + 40) / 3) % 2 == 0) & (y > -29) & (y < -25), tono=1.5, sobre=("laton",))
    pinta(L, (np.abs(y + 47) < 0.6) & (z < -11), tono=-1.5, sobre=(h,))    # el pliegue de los dedos
    return L


def celda():
    """La jaula: postes, barrotes gruesos, aros en las orillas y techo de placas."""
    L = Lz(82, 90, 82, (-41, 0, -41), 94)
    h = "hierro"
    for y0, y1 in ((0, 5), (72, 77)):                                      # aro de abajo y de arriba
        caja(L, -40, 40, y0, y1, -40, 40, h, -0.5)
        caja(L, -35, 35, y0 - 1, y1 + 1, -35, 35, None)
    for sx in (-1, 1):
        for sz in (-1, 1):                                                 # los cuatro postes
            caja(L, min(sx * 34, sx * 40), max(sx * 34, sx * 40), 0, 77, min(sz * 34, sz * 40), max(sz * 34, sz * 40), h, 0)
        for c in (-18, 0, 18):                                             # tres barrotes por cara
            caja(L, c - 2, c + 2, 4, 73, min(sx * 36, sx * 40), max(sx * 36, sx * 40), h, 1.5)
            caja(L, min(sx * 36, sx * 40), max(sx * 36, sx * 40), 4, 73, c - 2, c + 2, h, 1.5)
    caja(L, -40, 40, 77, 80, -40, 40, h, 0.5)                              # el techo, pirámide baja
    caja(L, -30, 30, 80, 84, -30, 30, h, 1)
    caja(L, -18, 18, 84, 88, -18, 18, h, 1.5)
    caja(L, -4, 4, 88, 90, -4, 4, "laton", 1)
    x, y, z = fina(L)
    for s in (-1, 1):
        pinta(L, (np.abs(np.abs(x) - 37) < 1) & (np.abs(np.abs(z) - 37) < 1) & ((np.abs(y - 2.5) < 1) | (np.abs(y - 74.5) < 1)), "laton", 1.5)      # remaches
    return L


def candado_cuerpo():
    """El candado gigante sin su arco, de frente a −Z; origen arriba al centro."""
    L = Lz(42, 38, 18, (-21, -37, -9), 95)
    h = "hierro"
    caja(L, -20, 20, -37, 0, -8, 8, h, -1)
    x, y, z = fina(L)
    cara = np.abs(z) > 7
    pinta(L, cara & ((np.abs(x) > 17) | (y > -3) | (y < -34)), "laton", 0)
    pinta(L, cara & (np.abs(x) > 14) & ((y > -6) | (y < -31)), "laton", 1.5)
    pinta(L, (y > -1) & (np.abs(np.abs(x) - 12.5) < 2.5) & (np.abs(z) < 2.5), tono=-2)          # las bocas donde entra el arco
    for s in (1, -1):
        a, b = sorted((s * 6, s * 9))
        L.forma(np.broadcast_to(ojo_llave(np.floor(x / 2) * 2 + 1, np.floor((-15 - y) / 2) * 2 + 1, 1.6, False) & (z > a) & (z < b), L.m.shape), "luzRoja")
    cantos(L, (h,), 1.5)
    return L


def candado_arco():
    """Su arco suelto; origen abajo al centro."""
    L = Lz(30, 28, 6, (-15, 0, -3), 96)
    caja(L, -15, 15, 0, 27, -2.5, 2.5, "hierro", 0.5)
    caja(L, -10, 10, -1, 22, -3, 3, None)
    caja(L, -16, -13, 25, 28, -3, 3, None)                                 # esquinas matadas
    caja(L, 13, 16, 25, 28, -3, 3, None)
    cantos(L, ("hierro",), 1.5)
    return L


def llave():
    """Llave antigua: dientes a −Z, cabeza redonda con calado. Acostada en XZ."""
    L = Lz(12, 2, 24, (-6, -1, -12), 97)
    caja(L, -1, 1, -1, 1, -12, 5, "laton", 0)                              # la caña
    caja(L, 1, 5, -1, 1, -12, -10, "laton", 1)                             # los dientes
    caja(L, 1, 4, -1, 1, -8, -6, "laton", 1)
    caja(L, -5, 5, -1, 1, 4, 12, "laton", 0.5)                             # la cabeza
    caja(L, -3, 3, -1, 1, 6, 10, None)
    for sx in (-1, 1):
        caja(L, min(sx * 4, sx * 6), max(sx * 4, sx * 6), -2, 2, 11, 12, None)
    return L


CADENAS = dict(CarceleroBusto=(carcelero_busto, 640), CarceleroBrazo=(carcelero_brazo, 170), CarceleroMano=(carcelero_mano, 280), Celda=(celda, 420),
               CandadoCuerpo=(candado_cuerpo, 220), CandadoArco=(candado_arco, 90), EslabonGrande=(lambda: eslabon(10, 4, 16, 3, 98), 44), Llave=(llave, 80))


# ═════════════════════════ HORA DETENIDA (PoderTiempo) ═════════════════════════
EJE_T = (0, 52, -38)              # el eje de las manecillas respecto al origen del cuerpo, en cubitos (8 = 1 stud)
CUELLO_T = (0, 10, -34)           # la base del cuello
HOMBRO_T = (44, 12, -20)          # el hombro de la pata delantera; la otra, en −X
RADIO_T = 30


def tortuga_cuerpo():
    """Caparazón y pecho, de frente a −Z: domo bajo y ancho con el borde volado; su frente alto es la carátula de un reloj de sol."""
    L = Lz(108, 90, 78, (-54, 0, -40), 101)
    caja(L, -38, 38, 0, 14, -30, 32, "pielT", -0.5)                        # el pecho
    caja(L, -52, 52, 12, 18, -38, 38, "noche", 1)                          # el borde volado, como ala de sombrero
    caja(L, -50, 50, 18, 44, -34, 34, "noche", 0)                          # el domo: ancho abajo…
    caja(L, -48, 48, 44, 60, -32, 32, "noche", 0.3)
    caja(L, -38, 38, 60, 74, -28, 28, "noche", 0.6)
    caja(L, -20, 20, 74, 84, -26, 16, "noche", 0.9)                        # …y angosto arriba
    x, y, z = fina(L)
    q = lambda a, p: np.floor(a / p) * p + p / 2
    disco = (q(x, 4) ** 2 + (q(y - 52, 4)) ** 2 <= RADIO_T ** 2 + 20)
    for y0, y1, z0 in ((18, 36, -37), (36, 62, -34), (62, 86, -31)):       # la carátula, en tres escalones: inclinada
        L.forma(np.broadcast_to(disco & (y > y0) & (y <= y1) & (z > z0) & (z < -20), L.m.shape), "oroR", 1.5)
    noche = L.m == NUM["noche"]
    fila = np.floor((y - 18) / 20)
    corr = 14 * (fila % 2)
    raya_y = ((y - 18) % 20) < 1.5
    jz = (vecino(L, 0, 0, -1) | vecino(L, 0, 0, 1)) & np.broadcast_to(raya_y | (((x + corr + 56) % 28) < 1.5), noche.shape)       # placas grandes, trabadas como panal
    jx = (vecino(L, 1, 0, 0) | vecino(L, -1, 0, 0)) & np.broadcast_to(raya_y | (((z + corr + 56) % 28) < 1.5), noche.shape)
    jy = vecino(L, 0, 1, 0) & np.broadcast_to((((x + 14 * (np.floor((z + 56) / 22) % 2) + 56) % 28) < 1.5) | (((z + 56) % 22) < 1.5), noche.shape)
    ala = np.broadcast_to((y > 12) & (y < 18), noche.shape)
    j = (jz | jx | jy) & noche & ~ala
    j |= noche & ala & (vecino(L, 0, 0, -1) | vecino(L, 0, 0, 1) | vecino(L, 1, 0, 0) | vecino(L, -1, 0, 0)) & np.broadcast_to((((x + 56) % 13) < 1.2) | (((z + 56) % 13) < 1.2), noche.shape) & ~vecino(L, 0, 1, 0)
    L.m[j] = NUM["oroR"]                                                   # con filo de oro rosa
    L.t[j] = 0
    cantos(L, ("noche",), 1.5)
    r = np.hypot(x, y - 52)
    car = (z < -30) & (r < RADIO_T + 3)
    pinta(L, (r > RADIO_T - 3.5) & car, tono=0.3, sobre=("oroR",))          # el aro de la carátula
    pinta(L, (r <= RADIO_T - 3.5) & car, tono=1.5, sobre=("oroR",))
    for k in range(12):                                                    # doce marcas parejas en la orilla
        a = np.radians(30 * k)
        cx, cy = (RADIO_T - 5) * np.sin(a), 52 + (RADIO_T - 5) * np.cos(a)
        g = 2.2 if k % 3 == 0 else 1.4
        pinta(L, (np.abs(x - cx) < g) & (np.abs(y - cy) < g) & (z < -30), "noche", 0, sobre=("oroR",))
    caja(L, -3, 3, 49, 55, -37, -33, "noche", 1.5)                         # el botón del centro
    for cx, y0, y1 in ((-39, 26, 44), (41, 30, 50), (-46, 18, 28)):        # la arena que escurre
        caja(L, cx - 2, cx + 2, y0, y1, -36, -33, "arenaR", 1)
    caja(L, -50, -36, 18, 21, -39, -33, "arenaR", 0.5)
    caja(L, 30, 48, 18, 20, -39, -33, "arenaR", 0.5)
    pinta(L, (y > 82) & (np.abs(x) < 10), "arenaR", 1, sobre=("noche", "oroR"))
    return L


def tortuga_cabeza():
    """Cabeza y cuello: origen en la base del cuello, hacia −Z. La cara se dibuja de frente en una cuadrícula de 28 × 20 (x = columna − 14, y = 22 − renglón)."""
    L = Lz(34, 34, 52, (-17, -8, -48), 102)
    p = "pielT"
    caja(L, -8, 8, -6, 8, -14, 3, p, -0.8)                                 # el cuello, en dos tramos que suben
    caja(L, -8, 8, -1, 13, -26, -12, p, -0.5)
    for r, y0, y1, z1 in ((14, 5, 19, -26), (13, 4, 20, -25), (11, 3, 21, -24), (8, 2, 22, -26)):      # la cabeza: contorno redondeado, nuca redonda
        caja(L, -r, r, y0, y1, -40, z1, p, 0)
    caja(L, -9, 9, 2, 3, -40, -26, p, 0)
    caja(L, -7, 7, 2, 12, -45, -40, p, 1)                                  # el hocico, del mismo lavanda, un tono más claro
    for s in (-1, 1):
        a, b = sorted((s * 6, s * 8))
        caja(L, a, b, 11, 13, -46, -39, None)                              # con los cantos de arriba redondeados
    caja(L, -8, 8, 1, 5, -46, -43, None)                                   # la quijada, más atrás…
    x, y, z = fina(L)
    pinta(L, (y < 5) & (z < -40), tono=-0.3, sobre=(p,))                    # …y un tono más oscura
    caja(L, -1, 1, 4, 5, -45, -43, p, 1)                                   # el piquito del labio, que baja al centro
    for s in (-1, 1):                                                      # los ojos, en las esquinas del frente: dan la vuelta al costado
        a, b = sorted((s * 5, s * 14))
        caja(L, a, b, 9, 17, -40, -35, "luzOjo")
        a, b = sorted((s * 7, s * 10))
        caja(L, a, b, 9, 13, -40, -39, "noche", 0)                         # la niña, adentro y abajo
        a, b = sorted((s * 13, s * 14))
        caja(L, a, b, 9, 13, -39, -36, "noche", 0)                         # y otra vez por el lado
        a, b = sorted((s * 4, s * 15))
        caja(L, a, b, 14, 18, -41, -34, p, 1.8)                            # el párpado pesado, que cae un cubito hacia afuera
    ax = np.abs(x)
    fr = z < -44
    boca = ((ax > 5) & (y > 7) & (y < 8)) | ((ax > 3) & (ax <= 5) & (y > 6) & (y < 7)) | ((ax <= 3) & (y > 5) & (y < 6))
    labio = ((ax > 5) & (y > 8) & (y < 9)) | ((ax > 3) & (ax <= 5) & (y > 7) & (y < 8)) | ((ax <= 3) & (y > 6) & (y < 7))
    pinta(L, labio & fr, "oroR", 0, sobre=(p,))                            # el filo del labio de arriba: lo único de oro rosa
    pinta(L, boca & fr, "noche", -1, sobre=(p,))                           # la boca: sube en las orillas, sonríe
    pinta(L, (ax < 1) & (y > 4) & (y < 6) & (z < -42), "noche", -1, sobre=(p,))
    pinta(L, (ax > 6) & (y > 7) & (y < 8) & (z < -40), "noche", -1, sobre=(p,))
    pinta(L, (ax > 1) & (ax < 2) & (y > 10) & (y < 11) & fr, "noche", -1, sobre=(p,))        # las narinas
    for zz in (-5, -12, -19):                                              # arrugas anchas en el cuello
        pinta(L, (np.abs(z - zz) < 1.1) & (z > -24), tono=-2, sobre=(p,))
    cantos(L, (p,), 1.0)
    return L


def tortuga_pata():
    """Pata delantera gorda con tres uñas; origen en el hombro, cuelga hacia −Y. Pareja por los dos lados."""
    L = Lz(28, 56, 32, (-14, -48, -19), 103)
    p = "pielT"
    caja(L, -9, 9, -30, 6, -9, 9, p, -0.3)
    caja(L, -12, 12, -48, -26, -13, 11, p, 0.3)                            # la pata, que ensancha abajo
    for cx in (-8, 0, 8):                                                  # tres uñas
        caja(L, cx - 2.5, cx + 2.5, -48, -41, -18, -13, "oroR", 2)
    x, y, z = fina(L)
    for x0, x1, y0, y1 in ((-6, 1, -12, -4), (1, 8, -22, -14), (-9, -1, -36, -29), (2, 10, -40, -33)):       # unas pocas escamas grandes y claras
        pinta(L, (x > x0) & (x < x1) & (y > y0) & (y < y1) & (np.abs(z) > 8), tono=1.6, sobre=(p,))
    cantos(L, (p,), 1.2)
    # la planta, que se le ve al levantarla: un cojín grande y tres de los dedos
    planta = y < -46
    ancha = (np.abs(x) < 8) & (z > -3) & (z < 8) & ~((np.abs(x) > 6) & ((z < -1) | (z > 6)))
    pinta(L, planta & ancha, "arenaR", 1, sobre=(p,))
    for cx in (-8, 0, 8):
        pinta(L, planta & (np.abs(x - cx) < 3) & (z > -11) & (z < -5), "arenaR", 1.6, sobre=(p,))
    return L


def manecilla(largo, ancho):
    """Manecilla del caparazón: origen en su eje, hacia +Y, plana en Z; oro con filo de luz."""
    L = Lz(2 * ancho + 4, largo + 6, 2, (-ancho - 2, -5, -1), 104 + largo)
    caja(L, -3, 3, -4, 4, -1, 1, "oroR", 0)                                # el eje
    caja(L, -2, 2, 3, largo - 9, -1, 1, "oroR", 1)                         # el cuerpo
    caja(L, -ancho, ancho, largo - 11, largo - 5, -1, 1, "oroR", 1.5)      # la punta de lanza
    caja(L, -ancho + 2, ancho - 2, largo - 5, largo, -1, 1, "oroR", 2)
    caja(L, -1, 1, 6, largo - 12, -2, 2, "luzOjo")                         # el filo de luz
    return L


def reloj_arena():
    """Reloj de arena grande: cuatro postes delgados, tapas gruesas, dos pirámides de vidrio claro y la arena encendida. Origen al centro."""
    L = Lz(42, 70, 42, (-21, -35, -21), 110)
    return reloj(L, 28.4, "luzArena", ((1, 1), (1, -1), (-1, 1), (-1, -1)))


def engrane():
    """Engrane de ocho dientes rectos sobre un cuerpo de octágono, acostado en XZ, con el hoyo redondeado."""
    L = Lz(28, 6, 28, (-14, -3, -14), 111)
    caja(L, -9, 9, -3, 3, -9, 9, "oroR", 0)                                # el cuerpo (las esquinas las matan los dientes)
    caja(L, -2, 2, -3, 3, -14, 14, "oroR", 1.5)                            # cuatro dientes en los lados…
    caja(L, -14, 14, -3, 3, -2, 2, "oroR", 1.5)
    for sx in (-1, 1):
        for sz in (-1, 1):                                                 # …y cuatro en las esquinas
            caja(L, min(sx * 7, sx * 11), max(sx * 7, sx * 11), -3, 3, min(sz * 7, sz * 11), max(sz * 7, sz * 11), "oroR", 1.5)
    caja(L, -3, 3, -4, 4, -5, 5, None)                                     # el hoyo, redondeado
    caja(L, -5, 5, -4, 4, -3, 3, None)
    x, y, z = fina(L)
    pinta(L, np.hypot(x, z) < 7, tono=-1.5)
    return L


def aguja_tiempo():
    """El dardo: una aguja de reloj con su gota calada, punta a −Z."""
    L = Lz(8, 2, 20, (-4, -1, -10), 112)
    caja(L, -1, 1, -1, 1, -3, 10, "oroR", 0)
    caja(L, -3, 3, -1, 1, -7, -1, "oroR", 1)                               # la gota…
    caja(L, -1, 1, -2, 2, -5, -3, None)                                    # …calada
    caja(L, -1, 1, -1, 1, -10, -7, "oroR", 2)
    return L


TIEMPO = dict(TortugaCuerpo=(tortuga_cuerpo, 620), TortugaCabeza=(tortuga_cabeza, 320), TortugaPata=(tortuga_pata, 170), ManecillaLarga=(lambda: manecilla(32, 4), 70),
              ManecillaCorta=(lambda: manecilla(21, 5), 70), RelojArena=(reloj_arena, 420), Engrane=(engrane, 170), AgujaTiempo=(aguja_tiempo, 60))


# ═════════════════════════ FOTOS ═════════════════════════
LC = {FAM: "#FF4E68", RAR: "#FFC828"}          # Cadenas: familia carmesí
LT = {FAM: "#FFB08C", RAR: "#FFC828"}          # Tiempo: familia arena rosada
LK, LO = {ROJA: ROJA}, {OJO: OJO, ARENA: ARENA}


def euler(R):
    """Los tres giros (x, y, z en grados) que dan la matriz R."""
    return (float(np.degrees(np.arcsin(-R[1][2]))), float(np.degrees(np.arctan2(R[0][2], R[2][2]))), float(np.degrees(np.arctan2(R[1][0], R[1][1]))))


def cadena(F, p0, angs, mango=0, cand=None, despierta=False, G=None, giro=0):
    """La cadena armada: mango en p0 (studs) inclinado `mango`, siete eslabones con su inclinación (0 = al frente, −90 = cuelga) y el candado."""
    G = np.eye(3) if G is None else G
    cs = []

    def pon(n, p, rot):
        R = G @ F.matriz(rot)
        cs.append(F.pon("Armas4", n, G @ np.array(p, float), euler(R), 0.5, luces=LC))
    p0 = np.array(p0, float)
    pon("CadenasMango", p0, (mango, giro, 0))
    d0 = F.matriz((mango, giro, 0)) @ np.array([0, 0, -1.0])
    c = p0 + d0 * (-ARO_Z / 16)
    d_ant = d0
    for k, a in enumerate(angs):
        d = F.matriz((a, giro, 0)) @ np.array([0, 0, -1.0])
        c = c + (d_ant * (0.25 if k == 0 else PASO / 2) + d * (PASO / 2 if k else 0.3))
        pon("CadenasEslabon", c, (a, giro, 90 * ((k + 1) % 2)))
        d_ant = d
    a = angs[-1] if cand is None else cand
    d = F.matriz((a, giro, 0)) @ np.array([0, 0, -1.0])
    o = c + d_ant * 0.3 + d * 0.05
    pon("CadenasCandado", o, (a, giro, 0))
    if despierta:
        pon("CadenasDespierta", o, (a, giro, 0))
    return cs


def hoja4(F, n, filas, ancho=2600):
    """Hoja de varias filas (cosas, ancho, alto, centro), vistas de lado desde +X, cada una con su silueta."""
    from PIL import Image
    fotos = []
    for k, (cosas, w, h, mira) in enumerate(filas):
        f = dict(n=f"{n}_{k}", ancho=ancho, alto=int(ancho * h / w), orto=h, camara=[80, mira[1], mira[2]], mira=list(mira), cosas=cosas, fondo=F.FONDO, brillo=.3, brilloU=.9, luz=dict(F.LUZ, radio=16))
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


def fila4(F, grupos, luces, sep=1.0, margen=0.6):
    cosas, w, h = _B.fila(F, "Armas4", grupos, sep, 0.5, luces)
    for c in cosas:
        c["en"][1] -= h / 2
    return cosas, w + 2 * margen, h + 2 * margen, (0, 0, 0)


CURVA = (-4, -10, -16, -20, -16, -8, 4)


def fotos_armas4():
    import fotos_armas as F
    lado, frente, atras = (0, 0, 0), (0, -90, 0), (0, 90, 0)
    arriba = F.matriz((0, 0, 90))                                          # acostada hacia la cámara: como la ve quien la lleva
    juego = F.matriz((0, 0, 55))
    filas = [(cadena(F, [0, 0.6, 3.6], CURVA, -4, cand=-80), 9.6, 4.2, (0, -0.6, 0)),
             (cadena(F, [0, 0, 3.6], CURVA, -4, cand=-12, G=arriba) + cadena(F, [0, -0, 3.6], CURVA, -4, cand=-12, despierta=True, G=F.matriz((0, 0, 90)) @ np.eye(3)), 9.6, 3.0, (0, 0, 0)),
             fila4(F, [(["CadenasMango"], lado), (["CadenasEslabon"], (0, 0, 90)), (["CadenasEslabon"], lado), (["CadenasCandado"], (0, 0, 90)), (["CadenasCandado"], lado),
                       (["CadenasCandado", "CadenasDespierta"], (0, 0, 90)), (["CadenasCandado", "CadenasDespierta"], (0, 0, 55)), (["CadenasCandado", "CadenasDespierta"], (90, 0, 90))], LC, 0.7),
             fila4(F, [(["Tiempo"], F.PARADA), (["Tiempo", "TiempoDespierta"], F.PARADA), (["Tiempo", "TiempoDespierta"], (90, 90, 0)), (["Tiempo", "TiempoDespierta"], (90, 180, 0)),
                       (["GemaTiempo"], (0, -60, 0)), (["GemaTiempo"], (0, 125, 0))], LT)]
    for c in filas[1][0][len(filas[1][0]) // 2:]:                          # la despierta, más abajo en la misma fila
        c["en"][1] -= 0.0
    filas[1] = (filas[1][0][:len(filas[1][0]) // 2], 9.6, 2.6, (0, 0, 0))
    filas.insert(2, (cadena(F, [0, 0, 3.6], CURVA, -4, cand=-12, despierta=True, G=juego), 9.6, 3.4, (0, -0.4, 0)))
    hoja4(F, "Armas4_hoja", filas)


def losas(F):
    return [dict(modelo=("LosaA", "LosaB", "LosaC")[(i + 2 * j) % 3], en=[i * 16 + 8, 0, j * 16 + 8], giro=90 * ((i + 2 * j) % 4)) for i in range(-2, 2) for j in range(-3, 1)]


def fotos_mano4():
    """Con la cámara del juego: atrás y arriba, a 13 studs. Una foto por figura, para que todas se vean como en el juego."""
    import fotos_armas as F
    from PIL import Image
    fotos = []
    cuelga, tendida = (-50, -85, -85, -50, -10, 0, 0), (14, 10, 6, 2, -4, -10, -16)
    que = [("c", cuelga, False), ("c", tendida, False), ("t", 0, False), ("c", cuelga, True), ("c", tendida, True), ("t", 0, True)]
    for k, (tipo, angs, desp) in enumerate(que):
        cosas = losas(F) + [dict(modelo="Jugador", en=[0, 0, 0], sin=["Espada"])]
        mano = [1.72, 2.1, -0.3]
        if tipo == "c":
            cosas += cadena(F, mano, angs, 0 if angs is cuelga else 12, cand=0 if angs is cuelga else -24, despierta=desp, giro=-28 if angs is cuelga else -24)
        else:
            cosas.append(F.pon("Armas4", "Tiempo", mano, (70, 10, 75), 0.5, luces=LT))
            if desp:
                cosas.append(F.pon("Armas4", "TiempoDespierta", mano, (70, 10, 75), 0.5, luces=LT))
        fotos.append(dict(n=f"Armas4_en_mano_{k}", ancho=800, alto=900, fov=40, camara=[0, 9.5, 11], mira=[1.2, 2.4, -3], cosas=cosas, fondo="#2F6FD0", niebla=["#5A8FE0", 60, 200], brillo=.25, brilloU=.88,
                          luz=dict(desde=[-30, 60, 30], radio=40, fuerza=2.8, base=1.0, cielo="#c9d8f5", piso="#59604a")))
    F.plan(fotos)
    H = Image.new("RGB", (2400, 1800))
    for k in range(6):
        H.paste(Image.open(F.SAL / f"Armas4_en_mano_{k}.png").convert("RGB"), ((k % 3) * 800, (k // 3) * 900))
        (F.SAL / f"Armas4_en_mano_{k}.png").unlink()
    H.save(F.SAL / "Armas4_en_mano.png")


def pegar(F, n, k, ancho, alto):
    from PIL import Image
    H = Image.new("RGB", (ancho, alto * k))
    for i in range(k):
        H.paste(Image.open(F.SAL / f"{n}_{i}.png").convert("RGB"), (0, i * alto))
        (F.SAL / f"{n}_{i}.png").unlink()
    H.save(F.SAL / f"{n}.png")


def carcelero(F, o, brazo, mano, abre=0):
    """El Carcelero armado en o (su cintura). brazo/mano = giro en X de cada tramo (0 cuelga; positivo lo lleva al frente); abre = hacia afuera."""
    K = lambda n, p, r=(0, 0, 0): F.pon("PoderCadenas", n, p, r, 1, luces=LK)
    cs = [K("CarceleroBusto", o)]
    for s in (1, -1):
        h = np.array(o, float) + np.array(HOMBRO_K) / 8 * np.array([s, 1, 1])
        r1 = (brazo, 0, s * abre)
        cs.append(K("CarceleroBrazo", h, r1))
        cs.append(K("CarceleroMano", h + F.matriz(r1) @ (np.array(CODO_K) / 8), (mano, 0, s * abre * 0.5)))
    return cs


def fotos_cadenas():
    import fotos_armas as F
    K = lambda n, p, r=(0, 0, 0): F.pon("PoderCadenas", n, p, r, 1, luces=LK)
    luz = dict(F.LUZ, desde=[-20, 40, -40], radio=40, contraDesde=[20, 10, 30])
    gig = carcelero(F, [-10, 0, 0], 25, 70, 30) + carcelero(F, [10, 0, 0], 50, 100, 10)
    cosas = []
    for x, abierto in ((-8, True), (8, False)):
        cosas.append(K("Celda", [x, 0, 0]))
        c = np.array([x + 2.4, 5.4, -5.6])
        cosas.append(K("CandadoCuerpo", c))
        cosas.append(K("CandadoArco", c + ([0, 0.4, 0] if abierto else [0, -1.2, 0]), (0, 55 if abierto else 0, 0)))
        cosas.append(dict(modelo="Jugador", en=[x, 0, 0], giro=180, sin=["Espada"]))
    p = np.array([-3.0, 0.3, -9.0])
    for k in range(6):
        r = (0, 70 + 12 * k, 90 * (k % 2))
        cosas.append(K("EslabonGrande", p, r))
        p = p + F.matriz((0, 70 + 12 * k, 0)) @ np.array([0, 0, -1.45])
    cosas.append(K("Llave", [1.5, 0.2, -10], (0, 40, 0)))
    cosas.append(K("Llave", [3.2, 1.5, -9], (90, 0, 20)))
    base = dict(ancho=2400, alto=1200, extra=piso(F, "#6E6A82"), fondo=F.FONDO, brillo=.3, brilloU=.9, luz=luz)
    F.plan([dict(base, n="PoderCadenas_escena_0", fov=30, camara=[2, 9, -54], mira=[0, 5.2, 0], cosas=gig),
            dict(base, n="PoderCadenas_escena_1", fov=30, camara=[3, 12, -50], mira=[0, 5.0, 0], cosas=cosas)])
    pegar(F, "PoderCadenas_escena", 2, 2400, 1200)


def tortuga(F, o, pata, larga=0, corta=0, giro=0):
    """La Tortuga armada en o, girada `giro` en Y. pata = giro en X de las patas (0 cuelgan, positivo al frente); larga/corta = giro de las manecillas (0 = las doce)."""
    T = lambda n, p, r=(0, 0, 0): F.pon("PoderTiempo", n, p, r, 1, luces=LO)
    o = np.array(o, float)
    G = F.matriz((0, giro, 0))
    en = lambda c, d=(0, 0, 0): o + G @ (np.array(c) / 8 + np.array(d, float))
    cs = [T("TortugaCuerpo", o, (0, giro, 0)), T("TortugaCabeza", en(CUELLO_T), (0, giro, 0))]
    for s in (1, -1):
        cs.append(T("TortugaPata", en(np.array(HOMBRO_T) * np.array([s, 1, 1])), (pata, giro, 0)))
    cs.append(T("ManecillaLarga", en(EJE_T), (0, giro, larga)))
    cs.append(T("ManecillaCorta", en(EJE_T, (0, 0, -0.26)), (0, giro, corta)))
    return cs


def fotos_tiempo():
    import fotos_armas as F
    T = lambda n, p, r=(0, 0, 0): F.pon("PoderTiempo", n, p, r, 1, luces=LO)
    luz = dict(F.LUZ, desde=[-20, 40, -40], radio=40, contraDesde=[20, 10, 30])
    tor = tortuga(F, [-17, 3.2, 0], 115, 0, 0) + tortuga(F, [0, 5.6, 0], 0, 70, -40) + tortuga(F, [17, 5.6, 0], 0, 70, -40, giro=28)
    cosas = [T("RelojArena", [-8, 4.25, 0]), T("RelojArena", [-1.5, 2.6, 0], (0, 30, 90)), dict(modelo="Jugador", en=[-12.5, 0, 0], giro=180, sin=["Espada"])]
    cosas += [T("Engrane", [5, 1.9, -5], (90, 0, 0)), T("Engrane", [8.3, 1.9, -5], (90, 0, 22)), T("Engrane", [12, 0.5, -7], (0, 20, 0))]
    for k in range(3):
        cosas.append(T("AgujaTiempo", [15 + k * 1.2, 2 + k * 0.6, -6], (0, 90, 0)))
    cosas += [T("ManecillaLarga", [18.5, 0.6, -6]), T("ManecillaCorta", [20, 0.6, -6])]
    base = dict(ancho=2400, alto=1100, extra=piso(F, "#B98672"), fondo="#2A2250", brillo=.3, brilloU=.9, luz=luz)
    F.plan([dict(base, n="PoderTiempo_escena_0", fov=30, camara=[2, 10, -78], mira=[0, 5.6, 0], cosas=tor),
            dict(base, n="PoderTiempo_escena_1", fov=30, camara=[5, 9, -44], mira=[4, 3.4, 0], cosas=cosas)])
    pegar(F, "PoderTiempo_escena", 2, 2400, 1100)


def fotos_cabeza():
    """La cabeza sola de frente, de lado y de tres cuartos, con su silueta (y la silueta a 48 pixeles de alto)."""
    import fotos_armas as F
    from PIL import Image
    cosas, w, h = _B.fila(F, "PoderTiempo", [(["TortugaCabeza"], (0, -90, 0)), (["TortugaCabeza"], (0, -55, 0)), (["TortugaCabeza"], (0, 0, 0)), (["TortugaCabeza"], (18, -75, 0))], 1.5, 1, LO)
    for c in cosas:
        c["en"][1] -= h / 2
    f = dict(n="PoderTiempo_cabeza", ancho=2400, alto=int(2400 * (h + 1.6) / (w + 1.6)), orto=h + 1.6, camara=[80, 0, 0], mira=[0, 0, 0], cosas=cosas, fondo=F.FONDO, brillo=.3, brilloU=.9, luz=dict(F.LUZ, radio=16))
    F.plan([f, dict(f, n="PoderTiempo_cabeza_s", fondo="#FF00FF", brillo=0, brilloU=0)])
    con_silueta(F.SAL / "PoderTiempo_cabeza.png", F.SAL / "PoderTiempo_cabeza_s.png")
    im = Image.open(F.SAL / "PoderTiempo_cabeza.png").convert("RGB")
    sil = im.crop((0, im.height // 2, im.width, im.height))
    k = 48 / (sil.height * h / (h + 1.6))
    ch = sil.resize((int(sil.width * k), int(sil.height * k)), Image.BILINEAR)
    H = Image.new("RGB", (im.width, im.height + ch.height + 20), (255, 255, 255))
    H.paste(im, (0, 0))
    H.paste(ch, (0, im.height + 10))
    H.save(F.SAL / "PoderTiempo_cabeza.png")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    fotos = "fotos" in sys.argv
    if que in ("armas", "todo"):
        hacer_armas4()
        if fotos:
            fotos_armas4()
            fotos_mano4()
    if que in ("cadenas", "todo"):
        hacer_kit("PoderCadenas", CADENAS)
        if fotos:
            fotos_cadenas()
    if que in ("tiempo", "todo"):
        hacer_kit("PoderTiempo", TIEMPO)
        if fotos:
            fotos_tiempo()
            fotos_cabeza()
