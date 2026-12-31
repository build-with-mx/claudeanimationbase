"""El terreno del Valle del Coloso Dormido: nieve en escalones de 2 studs, el lago helado con los huesos de la bestia, la terraza del coloso, los
campamentos y dónde va cada pieza grande.

    python valle.py <src/shared/NieveDatos.luau> [plano.png]

Hermano de `relieve.py` (la selva) y `roja.py` (la zona roja): misma cuadrícula de 4 studs y mismas herramientas (`terreno.py`). Aquí todo va en
medidas del propio valle (x −120…120, z −130…130; se llega por +z y se camina hacia −z); al escribir se le suma su lugar en el mundo (EN).
Necesita numpy (y Pillow para el plano).
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import terreno as T  # noqa: E402

EN = (2000, 1630)  # el centro del valle en el mundo (Config.Nieve)
X0, Z0, C, NX, NZ = -120, -130, 4, 60, 65
G = T.Cuadricula(X0, Z0, C, NX, NZ)
X, Z, ruido, lejos, en, abrir, curva = G.X, G.Z, G.ruido, G.lejos, G.en, T.abrir, T.curva


def a_la_linea(p, x=X, z=Z):
    return T.a_la_linea(p, x, z)


# ===== Quién vive y qué se busca (igual que Config.Campamentos y Mapa) =====
CAMPOS = [("LoboCristal", -58, 66, 23), ("LoboCristal", -58, -30, 22), ("Escarchado", 62, 60, 24), ("Escarchado", 60, -30, 23), ("Alfa", 0, -76, 24)]
COFRES = [(-97, -22), (100, 3), (44, -80)]  # en la cueva, detrás de la cascada y en la terraza, a la vista del Alfa
LLEGADA = (0, 98)
LAGO = (-34, 16, 34, 25)  # centro y medidas
ARROYO = [(94, 4), (72, 10), (50, 8), (32, 14), (14, 22), (-4, 22), (-14, 20)]  # el hilo de la cascada, también helado
TERRAZA, SUBE = -56, 3  # desde qué z hacia el norte, y cuántos escalones sube
ESCALERA = 22  # medio ancho de la escalinata
VEREDAS = [  # por dónde se camina
    [(0, 104), (6, 84), (16, 60), (20, 34), (18, 10), (8, -14), (2, -36), (0, -60)],
    [(10, 78), (-14, 74), (-36, 68)], [(18, 58), (34, 60), (46, 60)], [(12, -8), (-14, -20), (-38, -28)], [(12, -8), (28, -20), (42, -28)],
    [(-74, -28), (-86, -23)], [(76, 48), (88, 38), (97, 28)],
]
# ===== Lo grande ===== : qué, x, z, giro (con 0 mira a −z; con 180, a quien llega) y qué tanto se deja parejo alrededor.
COLOSO = (0, -125)
OBRAS = [
    ("ColosoHielo", *COLOSO, 180, 0),
    ("LosaHieloA", -60, -111, 186, 9), ("LosaHieloB", -47, -96, 166, 8), ("LosaHieloC", -78, -100, 200, 7), ("LosaHieloC", 46, -93, 196, 7),
    ("LosaHieloB", 61, -113, 180, 10), ("LosaHieloA", 80, -112, 176, 9),
    ("CuevaHielo", -94, -22, -90, 17), ("CascadaHelada", 105, 6, 90, 16),
    ("GrietaHelada", 0, 116, 0, 14), ("GuaridaLobos", -87, 66, -90, 16),
    ("EstatuaHieloA", -29, -42, 168, 6), ("EstatuaHieloB", 29, -42, 192, 6), ("EstatuaHieloB", -25, 88, 150, 6), ("EstatuaHieloA", 33, 86, 205, 6),
    ("CraneoNieve", -7, 5, -69, 12),
] + [("CostillaBestia", *q, -69, 0) for q in ((-66, 27.6), (-55.4, 23.5), (-44.8, 19.5), (-34.2, 15.4), (-23.6, 11.4))]
TALLAS = {-66: .6, -55.4: .75, -44.8: .9, -34.2: 1, -23.6: .94}  # las costillas, de la cola al pecho
RISCOS = [(x, -130, 180) for x in (-108, -64, 64, 108)] + [(x, 130, 0) for x in (-110, -66, -22, 22, 66, 110)]
RISCOS += [(lado * 120, z, -90 * -lado) for lado in (-1, 1) for z in (-108, -64, -20, 24, 68, 112)]
CRISTALES = [("CristalA", -72, -48, 30), ("CristalA", 26, 100, 200), ("CristalB", -22, 104, 80), ("CristalA", 84, -48, 140), ("CristalB", -92, -46, 300), ("CristalB", -84, 2, 20),
             ("CristalC", -76, -38, 0), ("CristalB", 34, -62, 210), ("CristalB", -36, -62, 100), ("CristalC", 14, 112, 60), ("CristalC", 92, 26, 250), ("CristalB", 84, 30, 330)]

lago = np.hypot((X - LAGO[0]) / LAGO[2], (Z - LAGO[1]) / LAGO[3]) + (ruido(26, 5) - .5) * .34 < 1
hielo = lago | (a_la_linea(ARROYO) < 4.6 + 2.2 * (ruido(16, 7) - .5))
hielo = abrir(hielo, 2, 2)

# ===== Lo que se queda parejo =====
llano = lejos(hielo) - 2
for d in ([np.maximum(np.abs(X - LLEGADA[0]) - 21, np.abs(Z - LLEGADA[1]) - 15)] + [np.hypot(X - x, Z - z) - r for _, x, z, r in CAMPOS]
          + [np.hypot(X - x, Z - z) - 9 for x, z in COFRES] + [np.hypot(X - x, Z - z) - r for _, x, z, _, r in OBRAS if r]
          + [np.hypot(X - 98, Z - 28) - 9] + [np.hypot(X - x, Z - z) - 3 for _, x, z, _ in CRISTALES] + [a_la_linea(v) - 6 for v in VEREDAS]):
    llano = np.minimum(llano, d)

# ===== Lomas =====: centro x, z, radios, escalones
LOMAS = [
    (-98, 104, 24, 20, 5), (-66, 104, 16, 14, 4), (-34, 96, 13, 12, 3), (-26, 52, 12, 8, 2), (-96, 34, 16, 14, 5), (-74, 24, 9, 9, 2), (-92, -2, 14, 9, 3),
    (-34, -46, 12, 7, 2), (-94, -46, 14, 9, 4), (100, 98, 22, 22, 5), (62, 100, 18, 12, 4), (38, 92, 10, 9, 2), (100, 56, 12, 14, 4), (38, 34, 10, 9, 2),
    (36, -8, 8, 7, 2), (92, -24, 14, 12, 4), (36, -48, 10, 7, 2), (-14, -44, 6, 6, 1), (88, -46, 14, 8, 3), (-8, 58, 9, 8, 2),
]
n1, n2 = ruido(22, 11), ruido(11, 12)
alt = np.zeros(X.shape)
for x, z, rx, rz, n in LOMAS:
    d = np.hypot((X - x) / rx, (Z - z) / rz) + (n1 - .5) * .7 + (n2 - .5) * .4
    alt = np.maximum(alt, np.clip(np.ceil((1.2 - d) * n * 1.1), 0, n))
for borde in (118 - np.abs(X), 128 - np.abs(Z)):  # sube hacia los riscos
    b = borde + (ruido(30, 21) - .5) * 20 + (ruido(12, 22) - .5) * 9
    alt = np.maximum(alt, np.clip(np.ceil((26 - b) / 5), 0, 5))
arriba = Z < TERRAZA
alt = np.where(arriba, 0, alt)  # en la terraza las lomas se cuentan desde su piso
libre = T.en_bloques((llano > 0).astype(int), 4)


def dos(m):  # de bloques de 8 a cuadros de 4; el valle tiene un número impar de renglones
    m = np.kron(m, np.ones((2, 2), int))
    return np.vstack([m, np.repeat(m[-1:], NZ - m.shape[0], 0)])


alt = np.minimum(alt, np.where(llano <= 0, 0, np.floor(llano / 3.4) + 1)).astype(int)
bloques = T.escalones(alt, libre)
alt = dos(bloques) * dos(libre)
# la terraza del coloso: entra a la nieve en una orilla dispareja y, por en medio, en escalinata
orilla = TERRAZA + 4 * np.round((ruido(24, 41) - .5) * 3)
sube = np.where(Z < orilla, SUBE, 0)
for k in range(SUBE):
    sube = np.where((np.abs(X) < ESCALERA) & (Z >= TERRAZA + 4 * k - 2) & (Z < TERRAZA + 4 * (k + 1) - 2), SUBE - k, sube)
sube = np.where((np.abs(X) < ESCALERA) & (Z >= TERRAZA + 4 * SUBE - 2), 0, sube)
borde_t = np.where(arriba & (np.abs(X) > 74), np.clip(np.ceil((np.abs(X) - 78 + (ruido(14, 43) - .5) * 14) / 8), 0, 3), 0)
borde_t = np.where(llano <= 2, 0, borde_t).astype(int)
alt = np.where(sube > 0, sube + borde_t, alt)
alt = T.suaviza(alt.astype(int))

# ===== Suelos =====: qué hay donde no es nieve. Hielo del lago, Glaciar azul al pie del coloso, nieve Pisada de los campamentos, Tierra helada
SUELOS = [(0, -100, 40, "g"), (-58, 66, 20, "t"), (-58, -30, 19, "t"), (62, 60, 21, "p"), (60, -30, 20, "p"), (0, -76, 19, "g"), (-96, -22, 12, "g"), (0, 100, 13, "p")]
base = alt.astype(str)
letra = base.astype("<U1")
for x, z, r, c in SUELOS:
    d = np.hypot(X - x, Z - z) / r + (ruido(13, 31) - .5) * .5 + (ruido(7, 32) - .5) * .25
    piso_ahi = alt[int((z - Z0) // C), int((x - X0) // C)]
    letra[(alt == piso_ahi) & (d < 1)] = c
letra[hielo & (alt == 0)] = "h"
for c in "gpth":  # sin cuadros sueltos
    m = letra == c
    v = np.pad(m, 1).astype(int)
    q = m & (v[:-2, 1:-1] + v[2:, 1:-1] + v[1:-1, :-2] + v[1:-1, 2:] < 2)
    letra[q] = base[q]
nivel = alt


# ===== Lo que hay regado =====
def fuera(x, z, campo=0, vereda=6, fijo=0):  # lejos de donde se pelea, se camina o hay algo construido
    return not (abs(x) < 22 + fijo and z > 82 - fijo) and abs(x) < 106 and z < 112 and z > -112 \
        and not (abs(x) < 46 + fijo and z < -92 + fijo) and not (abs(x) < ESCALERA + fijo and TERRAZA - 6 < z < TERRAZA + 16) \
        and all((x - a) ** 2 + (z - b) ** 2 > (r + campo) ** 2 for _, a, b, r in CAMPOS) \
        and all((x - a) ** 2 + (z - b) ** 2 > (8 + fijo) ** 2 for a, b in COFRES) \
        and all((x - a) ** 2 + (z - b) ** 2 > (r + 2 + fijo) ** 2 for _, a, b, _, r in OBRAS if r) \
        and all((x - a) ** 2 + (z - b) ** 2 > (4 + fijo) ** 2 for _, a, b, _ in CRISTALES) \
        and all(a_la_linea(v, x, z) > vereda for v in VEREDAS)


NIEVE = "0123456789"
monte = ruido(40, 51)
es = lambda x, z, cs: en(letra, x, z) in cs  # noqa: E731
bosque = lambda x, z: en(monte, x, z) + (.16 if x < -20 else 0) - (.12 if z < TERRAZA else 0)  # noqa: E731
tapa = lambda x, z, k=1: abs(x) < k * (5 + 42 * (111 - z) / 208)  # noqa: E731  entre quien llega y el coloso: nada alto
v = T.Vivero(G, nivel, (-104, 104, -112, 110), 5)
pinos = v.sembrar("alta", 38, {"PinoNieveA": 5, "PinoNieveB": 4}, 12.5, 2.2, lambda x, z: es(x, z, NIEVE) and fuera(x, z, 1, 9, 4) and not tapa(x, z) and bosque(x, z) > .5, 30000)
pinos += v.sembrar("alta", 34, {"PinoNieveB": 4, "PinoNieveC": 5}, 8, 1.6, lambda x, z: es(x, z, NIEVE) and fuera(x, z, 0, 7.5, 2) and not tapa(x, z, .8) and bosque(x, z) > .42, 30000)
pinos += v.sembrar("alta", 9, {"PinoSeco": 1}, 20, 1.8, lambda x, z: es(x, z, NIEVE + "t") and fuera(x, z, 0, 8, 3) and not tapa(x, z) and bosque(x, z) < .62, 20000)
rocas = v.sembrar("mata", 22, {"RocaNieveA": 3, "RocaNieveB": 4, "RocaNieveC": 1}, 15, 3.6, lambda x, z: es(x, z, NIEVE) and fuera(x, z, 2, 8, 4), 30000)
troncos = v.sembrar("mata", 7, {"TroncoNieve": 1}, 34, 5, lambda x, z: es(x, z, NIEVE) and fuera(x, z, 1, 10, 4) and bosque(x, z) > .46, 30000)
montones = v.sembrar("mata", 14, {"MonticuloA": 2, "MonticuloB": 3}, 17, 4.6, lambda x, z: es(x, z, "01235") and fuera(x, z, 0, 8, 4), 30000)
matas = v.sembrar("mata", 84, {"MataNieveA": 4, "MataNieveB": 5}, 7, 1.2, lambda x, z: es(x, z, NIEVE + "tp") and fuera(x, z, -3, 5.5, 1), 30000)
matas += v.sembrar("mata", 12, {"HuesosNieve": 1}, 13, 2, lambda x, z: es(x, z, "t0h") and min(np.hypot(x - a, z - b) for q, a, b, _ in CAMPOS if q == "LoboCristal") < 30
                   and np.hypot(x - LAGO[0], z - LAGO[1]) > 30 and all(np.hypot(x - a, z - b) > 8 for _, a, b, _ in CAMPOS) and fuera(x, z, -14, 6, 1), 20000)
# ===== El escondite de los Puños del Coloso =====: el rincón que tapan las losas amontonadas. Se abrió cuando el valle ya estaba sembrado: aquí se
# empareja, se corre la losa que cerraba el paso y se quita lo que estorba, sin volver a sembrar lo demás.
SECRETO = (-93, -103, 45)  # la roca: x, z y hacia dónde da la cara (45: al sureste, por donde se llega)


def del_secreto(x, z, giro=0):  # de sus medidas a las del valle
    a = np.radians(SECRETO[2])
    return (round(SECRETO[0] + x * np.cos(a) + z * np.sin(a), 1), round(SECRETO[1] - x * np.sin(a) + z * np.cos(a), 1), (giro + SECRETO[2]) % 360)


MANOS = [("ManoColoso", *del_secreto(8.5, -3, 135), 0), ("ManoColosoIzq", *del_secreto(-8.5, -3, -135), 0)]
LOSA = OBRAS.index(("LosaHieloC", -78, -100, 200, 7))
OBRAS[LOSA] = ("LosaHieloC", -69, -92, 200, 7)
OBRAS += MANOS
PASO = [SECRETO[:2], (-85, -92), (-84, -78)]  # por dónde se entra
rincon = np.minimum(np.hypot(X - SECRETO[0], Z - SECRETO[1]) - 15, a_la_linea(PASO) - 6)
nivel = T.suaviza(np.where((rincon < 0) & (nivel > SUBE), SUBE, nivel))
azul = np.hypot(X - SECRETO[0], Z - SECRETO[1]) / 11 + (ruido(9, 61) - .5) * .5 < 1  # hielo viejo alrededor de la roca
otro = nivel != alt
letra[otro] = nivel.astype(str).astype("<U1")[otro]
letra[azul & (nivel == SUBE)] = "g"


def estorba(x, z, r=0):
    return np.hypot(x - SECRETO[0], z - SECRETO[1]) < 14 + r or a_la_linea(PASO, x, z) < 4.5 + r or np.hypot(x + 69, z + 92) < 9 + r


pinos = [q for q in pinos if not estorba(q[1], q[2], 1.5)]
rocas = [q for q in rocas if not estorba(q[1], q[2], 2)]
matas = [q for q in matas if not estorba(q[1], q[2])]
montones = [q for q in montones if not estorba(q[1], q[2], 2)]
huellas = T.huellas(VEREDAS, lambda x, z: en(letra, x, z) not in "h" and all((x - a) ** 2 + (z - b) ** 2 > 12 ** 2 for _, a, b, _ in CAMPOS)
                    and not (abs(x) < ESCALERA and TERRAZA - 4 < z < TERRAZA + 14))


# ===== Escribir =====
def piezas():  # la nieve de abajo, cada escalón de las lomas y, encima, los otros suelos
    return [(c, *G.caja(*q)) for c, m in [("0", nivel >= 0)] + [(str(n), nivel >= n) for n in range(1, nivel.max() + 1)] + [(c, letra == c) for c in "hgpt"] for q in T.cajas(m)]


def al_mundo(lista, x=1):  # la x y la z van en ese lugar de cada renglón
    return [(*q[:x], round(q[x] + EN[0], 1), round(q[x + 1] + EN[1], 1), *q[x + 2:]) for q in lista]


def escribe(camino):
    tabla = T.tabla
    # dónde hay suelo especial encima de un escalón, la letra no dice la altura: va aparte, en Niveles
    L = ["--!strict", "-- Lo escribe `modelos/valle.py`: no se cambia a mano. Lo lee `Relieve`.", "return {",
         f"\tX0 = {X0 + EN[0]}, Z0 = {Z0 + EN[1]}, Lado = {C},",
         "\t-- Un renglón por cada 4 studs de norte a sur. 0 a 8: nieve y cuántos escalones sube; h hielo del lago, g glaciar, p nieve pisada, t tierra helada.",
         "\tFilas = {"] + [f'\t\t"{"".join(f)}",' for f in letra] + ["\t},",
         "\t-- Lo mismo, pero sólo cuántos escalones sube: el glaciar y la nieve pisada también van sobre la terraza.",
         "\tNiveles = {"] + [f'\t\t"{"".join(str(n) for n in f)}",' for f in nivel] + ["\t},"]
    L += ["\t-- Las cajas del piso: letra (o escalón), centro x, z y medidas."] + tabla("Cajas", al_mundo(piezas()), 10)
    L += ["\t-- Qué, x, z, talla y giro."] + tabla("Arboles", al_mundo(pinos)) + tabla("Rocas", al_mundo(rocas + troncos)) + tabla("Matas", al_mundo(matas + montones))
    L += ["\t-- Lo grande: qué, x, z, giro y talla."] + tabla("Obras", al_mundo([(q, x, z, g, TALLAS.get(x, 1) if q == "CostillaBestia" else 1) for q, x, z, g, _ in OBRAS]))
    L += ["\t-- Los riscos de alrededor: x, z y giro."] + tabla("Riscos", al_mundo(RISCOS, 0), 10)
    L += ["\t-- Los cristales encendidos: qué, x, z y giro."] + tabla("Cristales", al_mundo(CRISTALES))
    L += ["\t-- La roca de los Puños del Coloso: x, z y hacia dónde da la cara.", f"\tSecreto = {{ {SECRETO[0] + EN[0]}, {SECRETO[1] + EN[1]}, {SECRETO[2]} }},"]
    L += ["\tPuentes = {}, Cauce = {},"]
    L += ["\t-- Los senderos: x, z y hacia dónde van."] + tabla("Huellas", al_mundo(huellas, 0), 12)
    open(camino, "w").write("\n".join(L + ["}", ""]))


def cuenta():
    from collections import Counter
    p = piezas()
    print("cajas", len(p), dict(Counter(q[0] for q in p)), "| hielo", int((letra == "h").sum()) * 16, "studs²")
    tot = {1: 0, 2: 0, 3: 0}
    for eje in (0, 1):
        for s in (1, -1):
            a = nivel if s == 1 else np.flip(nivel, eje)
            d = np.take(a, range(1, a.shape[eje]), eje) - np.take(a, range(a.shape[eje] - 1), eje)
            for f in (d if eje == 0 else d.T):
                k = 0
                while k < len(f):
                    w = 1
                    while k + w < len(f) and f[k + w] == f[k]:
                        w += 1
                    if f[k] > 0:
                        tot[min(3, int(f[k]))] += w // 2 + w % 2
                    k += w
    print(f"  orillas: {tot[1]} de un escalón, {tot[2]} de dos, {tot[3]} de tres")
    print("  regado:", dict(Counter(q[0] for q in pinos + rocas + troncos + montones + matas)), "| huellas", len(huellas), "| obras", len(OBRAS) + len(RISCOS) + len(CRISTALES))
    for q, x, z, r in CAMPOS:
        print("  ", q, (x, z), "nivel", en(nivel, x, z))


def dibuja(salida, E=16):
    from PIL import Image, ImageDraw
    pal = {"h": (96, 176, 226), "g": (150, 196, 236), "p": (172, 186, 214), "t": (128, 132, 168)}
    im = np.zeros((NZ, NX, 3), np.uint8)
    for k in range(10):
        im[letra == str(k)] = [min(255, 186 + 9 * k), min(255, 204 + 7 * k), min(255, 232 + 4 * k)]
    for k, c in pal.items():
        im[letra == k] = c
    im = np.kron(im, np.ones((E, E, 1), np.uint8)).astype(float)
    s = np.kron(nivel, np.ones((E, E), int))
    for k in range(1, 7):
        dif = np.zeros_like(s)
        dif[k:, k:] = np.clip(s[:-k, :-k] - s[k:, k:], 0, 3)
        im[dif * 2 >= k] *= .84
    im = Image.fromarray(im.astype(np.uint8)).convert("RGBA")
    capa = Image.new("RGBA", im.size)
    d, e = ImageDraw.Draw(capa), E / C
    q = lambda x, z: ((x - X0) * e, (z - Z0) * e)  # noqa: E731

    def bola(x, z, r, **k):
        a = q(x, z)
        d.ellipse([a[0] - r * e, a[1] - r * e, a[0] + r * e, a[1] + r * e], **k)

    def caja(x, z, ancho, fondo, giro, dz=0, **k):  # `dz`: su centro, visto desde su origen
        a = np.radians(giro)
        p = [(x + u * np.cos(a) + (w + dz) * np.sin(a), z - u * np.sin(a) + (w + dz) * np.cos(a)) for u, w in ((-ancho / 2, -fondo / 2), (ancho / 2, -fondo / 2), (ancho / 2, fondo / 2), (-ancho / 2, fondo / 2))]
        d.polygon([q(*t) for t in p], **k)
    for x, z, giro in huellas:
        caja(x, z, 10, 6, giro, fill=(120, 140, 190, 210))
    for x, z, giro in RISCOS:
        caja(x, z, 44, 16, giro, -8, fill=(60, 70, 112, 235), outline=(24, 28, 50, 255))
    copa = {"PinoNieveA": (6.4, (24, 84, 84, 215)), "PinoNieveB": (5.2, (34, 104, 98, 215)), "PinoNieveC": (2.9, (60, 130, 118, 235)), "PinoSeco": (2.2, (110, 84, 92, 255)), "RocaNieveA": (4.2, (84, 94, 140, 255)),
            "RocaNieveB": (2.8, (84, 94, 140, 255)), "RocaNieveC": (6, (84, 94, 140, 255)), "TroncoNieve": (3, (120, 92, 96, 255)), "MonticuloA": (5.5, (226, 238, 252, 255)), "MonticuloB": (3.4, (226, 238, 252, 255)),
            "MataNieveA": (1, (140, 110, 110, 255)), "MataNieveB": (1, (130, 160, 180, 255)), "HuesosNieve": (1.6, (240, 236, 220, 255))}
    for que, x, z, talla, _ in matas + montones + rocas + troncos + pinos:
        r, col = copa[que]
        bola(x, z, r * talla, fill=col)
    tam = {"ColosoHielo": (84, 28, -14), "LosaHieloA": (26, 13, 0), "LosaHieloB": (18, 11, 0), "LosaHieloC": (17, 11, 0), "CuevaHielo": (34, 26, 0), "CascadaHelada": (28, 14, -7), "GrietaHelada": (26, 13, 0),
           "EstatuaHieloA": (9, 8, 0), "EstatuaHieloB": (9, 8, 0), "ManoColoso": (13, 5, 0), "ManoColosoIzq": (13, 5, 0), "GuaridaLobos": (30, 19, 0), "CraneoNieve": (18, 24, 0), "CostillaBestia": (29, 4.5, 0)}
    for n, x, z, giro, _ in OBRAS:
        k = TALLAS.get(x, 1) if n == "CostillaBestia" else 1
        caja(x, z, tam[n][0] * k, tam[n][1] * k, giro, tam[n][2], fill=(70, 150, 220, 235) if "Hiel" in n or "Hela" in n else (226, 224, 214, 255), outline=(20, 30, 60, 255))
        a = np.radians(giro)
        d.line([q(x, z), q(x - np.sin(a) * 14, z - np.cos(a) * 14)], fill=(255, 220, 0, 255), width=3)
        d.text((q(x, z)[0] - 24, q(x, z)[1] - 5), n, fill=(10, 10, 30, 255))
    for n, x, z, _ in CRISTALES:
        bola(x, z, 3 if n == "CristalA" else 2, fill=(60, 240, 220, 255), outline=(0, 60, 60, 255))
    for n, x, z, r in CAMPOS:
        bola(x, z, 19, outline=(255, 90, 60, 255), width=3)
        d.text((q(x, z)[0] - 26, q(x, z)[1] - 5), n, fill=(160, 20, 10, 255))
    bola(*SECRETO[:2], 3.4, fill=(255, 170, 40, 255), outline=(0, 0, 0, 255))
    for x, z in COFRES:
        bola(x, z, 3, fill=(255, 220, 0, 255), outline=(0, 0, 0, 255))
    bola(*LLEGADA, 2, fill=(255, 255, 255, 255), outline=(0, 0, 0, 255))
    Image.alpha_composite(im, capa).convert("RGB").save(salida)


if __name__ == "__main__":
    escribe(sys.argv[1])
    cuenta()
    if len(sys.argv) > 2:
        dibuja(sys.argv[2])
