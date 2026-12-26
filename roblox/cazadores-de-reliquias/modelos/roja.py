"""El terreno de la zona roja: ceniza en escalones de 2 studs, el río de lava que baja del acantilado, los fortines, los caminos y dónde quedó
clavada cada flecha.

    python roja.py <src/shared/RojaDatos.luau> [plano.png]

Hermano de `relieve.py` (la selva): misma cuadrícula de 4 studs y mismas herramientas (`terreno.py`). La lava se pide en RIO y POZAS, las lomas en
LOMAS, los caminos en VEREDAS y lo gigante en GIGANTES; lo demás sale solo. Necesita numpy (y Pillow para el plano).
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import terreno as T  # noqa: E402

X0, Z0, C, NX, NZ = -200, 140, 4, 100, 80
G = T.Cuadricula(X0, Z0, C, NX, NZ)
X, Z, ruido, lejos, en, abrir, curva = G.X, G.Z, G.ruido, G.lejos, G.en, T.abrir, T.curva


def a_la_linea(p, x=X, z=Z):
    return T.a_la_linea(p, x, z)


# ===== Lo que ya está en el mapa (Config.Campamentos, Mapa) =====
CAMPOS = [("Saqueador", 82, 192), ("Centinela", -84, 192), ("Esqueleto", -116, 384), ("Brujo", 116, 386)]
COLISEO = (0, 300, 90)  # hasta donde acaban sus gradas
CRIPTA = (-200, -158, 284, 316)
COFRES = [(-160, 200), (160, 200)]
ENCAPUCHADOS = [(-34, 386), (34, 386)]
# ===== Lo que dejaron los gigantes =====: qué, x, z, giro (grados; con 0 miran al norte) y qué tanto se deja parejo alrededor
GIGANTES = [
    ("PuertaRoja", 0, 148, 0, 20), ("EspadaGigante", 40, 170, 40, 9), ("LanzaGigante", -42, 168, -35, 6), ("YelmoGigante", 128, 300, 90, 19),
    ("EscudoGigante", -160, 250, -125, 14), ("HachaGigante", 62, 430, 50, 13), ("ManoGigante", -62, 430, -50, 11), ("TronoGigante", 0, 448, 0, 30),
    ("CaraVolcan", 199, 262, 90, 0),
]
# Las gradas del trono, para que golpes y enemigos las suban: medio ancho, desde qué z y su letra (uno a cuatro escalones)
GRADAS = [(24, 436, "T"), (20, 440, "U"), (16, 444, "W"), (16, 448, "Y")]
# ===== Los fortines =====: el centro de cada patio y su muralla al norte y hacia el centro del mapa (los otros dos lados son acantilado)
FORTINES = [(-170, 432), (170, 432)]
MUROS = []
for lado in (-1, 1):
    MUROS += [("FuerteTorre", 146 * lado, 410, 0)]
    MUROS += [(que, x * lado, 410, 0) for que, x in (("FuerteMuro", 159.5), ("FuertePuerta", 176.5), ("FuerteRoto", 193.5))]
    MUROS += [(que, 146 * lado, z, 90 * lado) for que, z in (("FuerteRoto", 423.5), ("FuertePuerta", 440.5), ("FuerteMuro", 457.5))]
VEREDAS = [  # por dónde se camina
    [(4, 150), (34, 160), (58, 178), (82, 192)], [(-4, 150), (-34, 158), (-58, 178), (-84, 192)],
    [(82, 192), (112, 184), (138, 190), (160, 200)], [(112, 184), (122, 206), (124, 228)],
    [(-84, 192), (-116, 186), (-140, 192), (-160, 200)], [(-160, 200), (-172, 226), (-176, 256), (-168, 284), (-164, 300)],
    [(-162, 300), (-86, 300)], [(86, 300), (186, 300)], [(105, 273), (113, 285), (114, 300)],
    [(118, 384), (146, 380), (170, 391), (176.5, 406)], [(-118, 384), (-146, 380), (-168, 393), (-176.5, 406)],
    [(0, 402), (-30, 408), (-62, 402), (-90, 390), (-116, 384)], [(0, 402), (30, 408), (62, 404), (90, 392), (116, 386)],
    [(-116, 384), (-120, 406), (-134, 432), (-146, 440)], [(116, 386), (120, 406), (134, 432), (146, 440)],
    [(116, 386), (134, 366), (150, 340), (152, 316), (146, 300)], [(-116, 384), (-122, 366), (-127, 354)], [(-145, 334), (-152, 318), (-164, 302)],
]

# ===== La lava =====: sale de la boca del acantilado del este y rodea el coliseo hasta el lago del oeste
RIO = [(206, 262), (184, 262), (160, 262), (136, 256), (114, 250), (96, 238), (76, 222), (50, 208), (24, 202), (0, 202), (-24, 202), (-50, 208), (-76, 222), (-98, 242),
       (-112, 264), (-118, 286), (-118, 312), (-122, 330), (-136, 344), (-152, 356), (-172, 364), (-186, 368)]
CAUCE = curva(RIO)
PUENTES = [(0, 202, 0, 3, 10, 22, 8), (-118, 300, 90, 3, 10, 22, 8), (114, 250, -25, 1.7, 23, 23.1, 4)]  # x, z, giro, alto, hasta dónde es plano, largo y ancho (del centro)
lava = a_la_linea(CAUCE) < 7.6 + 3 * (ruido(34, 5) - .5) * 2
lava |= np.hypot((X + 180) / 25, (Z - 368) / 19) + (ruido(22, 9) - .5) * .4 < 1
lava |= np.hypot((X - 176) / 15, (Z - 262) / 13) + (ruido(18, 3) - .5) * .35 < 1
lava |= np.hypot((X - 180) / 17, (Z - 356) / 12) + (ruido(16, 8) - .5) * .4 < 1  # la poza del sureste
lava |= np.hypot(X + 136, Z - 344) < 14.5 + 2 * (ruido(14, 6) - .5)  # donde se cruza brincando
for _, x, z in CAMPOS:  # ni una gota donde acampan
    lava &= np.hypot(X - x, Z - z) > 23
lava = abrir(lava, 3, 3)
PASOS = [(-129.9, 351, 32), (-136, 344, 225), (-142.1, 337, 48)]  # para cruzar brincando: x, z y giro
camino = (np.abs(X) < 10) & (Z < 214)

# ===== Lo que se queda parejo =====
llano = lejos(lava) - 3
en_fortin = np.minimum.reduce([np.maximum(np.abs(X - x) - 26, np.abs(Z - z) - 24) for x, z in FORTINES])
for d in ([np.where(Z < 216, np.abs(X) - 13, 1e9), np.hypot(X - COLISEO[0], Z - COLISEO[1]) - COLISEO[2], Z - 150,
           np.maximum(X - CRIPTA[1], np.abs(Z - 300) - 17)]
          + [np.hypot(X - x, Z - z) - 21 for _, x, z in CAMPOS] + [np.hypot(X - x, Z - z) - 9 for x, z in COFRES]
          + [np.hypot(X - x, Z - z) - 13 for x, z in ENCAPUCHADOS] + [np.hypot(X - x, Z - z) - r for _, x, z, _, r in GIGANTES]
          + [a_la_linea(v) - 6 for v in VEREDAS]):
    llano = np.minimum(llano, d)

# ===== Lomas =====: centro x, z, radios, escalones
LOMAS = [
    (118, 160, 22, 9, 3), (-118, 160, 22, 9, 3), (182, 172, 20, 22, 5), (-184, 168, 18, 20, 5), (184, 224, 18, 18, 5), (-130, 226, 18, 14, 3), (150, 228, 14, 12, 3),
    (-92, 216, 10, 10, 2), (56, 196, 9, 7, 2), (-54, 192, 9, 7, 2), (-150, 272, 12, 16, 3), (-190, 262, 14, 14, 4), (176, 324, 22, 13, 4), (120, 336, 14, 16, 3),
    (110, 276, 9, 7, 2), (190, 390, 14, 16, 5), (-160, 392, 16, 9, 3), (-190, 334, 14, 14, 4), (-150, 330, 13, 9, 3), (-92, 350, 10, 12, 2), (92, 356, 9, 12, 2),
    (-90, 428, 14, 18, 4), (94, 428, 14, 18, 4), (32, 446, 10, 12, 3), (-32, 446, 10, 12, 3), (154, 388, 14, 10, 3), (-30, 160, 12, 7, 2), (66, 160, 12, 7, 2), (-68, 160, 10, 6, 2),
]
n1, n2 = ruido(22, 11), ruido(11, 12)
alt = np.zeros(X.shape)
for x, z, rx, rz, n in LOMAS:
    d = np.hypot((X - x) / rx, (Z - z) / rz) + (n1 - .5) * .7 + (n2 - .5) * .4
    alt = np.maximum(alt, np.clip(np.ceil((1.2 - d) * n * 1.1), 0, n))
for borde in (200 - np.abs(X), 460 - Z):  # sube hacia los acantilados
    b = borde + (ruido(30, 21) - .5) * 26 + (ruido(12, 22) - .5) * 10
    alt = np.maximum(alt, np.clip(np.ceil((26 - b) / 5), 0, 6))
alt = np.where(lava, 0, np.minimum(alt, np.where(llano <= 0, 0, np.floor(llano / 3.4) + 1))).astype(int)
patio = en_fortin < 0
alt[patio] = 2
libre = T.en_bloques((llano > 0).astype(int), 4)
bloques = T.escalones(alt, libre)
alt = np.kron(bloques, np.ones((2, 2), int)) * np.kron(libre, np.ones((2, 2), int))
alt[patio] = 2
alt[(en_fortin >= 0) & (en_fortin < 4) & ~lava] = np.clip(alt[(en_fortin >= 0) & (en_fortin < 4) & ~lava], 1, 3)
alt = T.suaviza(alt)
alt[patio] = 2

# ===== Suelos =====: qué hay donde no es ceniza. Centro, radio y letra: Hueso molido, tierra Roja, Veneno, Losas viejas
SUELOS = [(-116, 384, 25, "h"), (-62, 430, 17, "h"), (82, 192, 21, "r"), (116, 386, 24, "v"), (-84, 192, 23, "l"), (0, 432, 22, "l"), (-164, 300, 15, "l"), (128, 300, 17, "h")]
letra = np.where(lava, "~", alt.astype(str)).astype("<U1")
for x, z, r, c in SUELOS:
    d = np.hypot(X - x, Z - z) / r + (ruido(13, 31) - .5) * .5 + (ruido(7, 32) - .5) * .25
    letra[(letra == "0") & (d < 1)] = c
costra = (lejos(lava) < 5 + 5 * (ruido(20, 41) - .4)) & (letra == "0")  # la orilla caliente
letra[abrir(costra, 1, 2) | abrir(costra, 2, 1)] = "k"
letra[(np.abs(X) < 8) & (Z > 387) & (Z < 436) & (letra == "0")] = "l"  # la avenida del trono
letra[camino & (letra != "~")] = "c"
letra[(np.hypot(X, Z - 300) < 84) & (letra != "~")] = "0"  # el coliseo trae su propio piso
letra[patio] = "F"
trono = np.zeros(X.shape, bool)
for ancho, z, c in GRADAS:
    m = (np.abs(X) < ancho) & (Z > z)
    letra[m], trono = c, trono | m
for c in "hrvlk":  # sin cuadros sueltos
    m = letra == c
    v = np.pad(m, 1).astype(int)
    letra[m & (v[:-2, 1:-1] + v[2:, 1:-1] + v[1:-1, :-2] + v[1:-1, 2:] < 2)] = "0"
nivel = np.where(lava, -1, np.where(trono, 0, alt))


# ===== Lo que hay regado =====
def fuera(x, z, campo, vereda=6, fijo=0):  # lejos de donde se pelea con enemigos, se camina o hay algo construido
    return z > 148 + fijo and (abs(x) > 13 or z > 216) and np.hypot(x, z - 300) > COLISEO[2] + fijo \
        and all((x - a) ** 2 + (z - b) ** 2 > campo ** 2 for _, a, b in CAMPOS) \
        and all((x - a) ** 2 + (z - b) ** 2 > (8 + fijo) ** 2 for a, b in COFRES) \
        and all((x - a) ** 2 + (z - b) ** 2 > (11 + fijo) ** 2 for a, b in ENCAPUCHADOS) \
        and all((x - a) ** 2 + (z - b) ** 2 > (r + fijo) ** 2 for _, a, b, _, r in GIGANTES) \
        and all(max(abs(x - a) - 27, abs(z - b) - 25) > fijo for a, b in FORTINES) \
        and not (x < CRIPTA[1] + 2 and abs(z - 300) < 18 + fijo) \
        and all(np.hypot(x - p[0], z - p[1]) > p[5] + 4 for p in PUENTES) and all(np.hypot(x - p[0], z - p[1]) > 9 for p in PASOS) \
        and all(a_la_linea(v, x, z) > vereda for v in VEREDAS)


manchon, seco, d_lava = ruido(44, 51), ruido(30, 61), lejos(lava)
es = lambda x, z, cs: en(letra, x, z) in cs
v = T.Vivero(G, nivel, (-194, 194, 150, 454), 9)
flechas = v.sembrar("alta", 34, {"FlechaA": 5, "FlechaB": 3}, 11, 1.8, lambda x, z: es(x, z, "0123456h") and fuera(x, z, 23, 6, 2) and en(manchon, x, z) > .5, 20000)
arboles = v.sembrar("alta", 16, {"ArbolBrasa": 1}, 17, 1.6, lambda x, z: es(x, z, "0123456kr") and fuera(x, z, 24, 7, 3) and en(manchon, x, z) < .56, 20000)
rocas = v.sembrar("mata", 26, {"BasaltoA": 3, "BasaltoB": 4, "BasaltoC": 1}, 13, 3.6, lambda x, z: es(x, z, "0123456k") and fuera(x, z, 27, 7, 3), 20000)
humos = v.sembrar("mata", 12, {"Fumarola": 1}, 26, 2.4, lambda x, z: es(x, z, "k012") and fuera(x, z, 23, 6, 2) and en(d_lava, x, z) < 24, 20000)
matas = v.sembrar("mata", 26, {"Restos": 3, "Estacas": 2}, 11, 3, lambda x, z: es(x, z, "0123hrk") and fuera(x, z, 21, 6, 2), 20000)
matas += v.sembrar("mata", 90, {"MataCeniza": 5, "FlorBrasa": 3, "Huesitos": 2}, 6.5, 1.4, lambda x, z: es(x, z, "0123456hrv") and fuera(x, z, 19, 5.5, 1), 30000)
islas = v.sembrar("lava", 22, {"CostraA": 3, "CostraB": 2}, 11, 4.6, lambda x, z: es(x, z, "~") and all(np.hypot(x - p[0], z - p[1]) > 24 for p in PUENTES)
                  and all(np.hypot(x - p[0], z - p[1]) > 13 for p in PASOS) and x < 178, 20000)
huellas = T.huellas(VEREDAS, lambda x, z: en(letra, x, z) not in "~cF" and all((x - a) ** 2 + (z - b) ** 2 > (17 if q == "Centinela" else 11) ** 2 for q, a, b in CAMPOS))


# ===== Escribir =====
def piezas():  # la ceniza de abajo (todo menos la lava), cada escalón de las lomas y, encima, los otros suelos
    return [(c, *G.caja(*q))
            for c, m in [("0", ~lava)] + [(str(n), nivel >= n) for n in range(1, nivel.max() + 1)] + [(c, letra == c) for c in "khrvlcF"] for q in T.cajas(m)]


def escribe(camino_datos):
    tabla = T.tabla
    L = ["--!strict", "-- Lo escribe `modelos/roja.py`: no se cambia a mano. Lo lee `Relieve`.", "return {",
         f"\tX0 = {X0}, Z0 = {Z0}, Lado = {C},",
         "\t-- Un renglón por cada 4 studs de norte a sur. 0 a 7: ceniza y cuántos escalones sube; ~ lava; k costra caliente, h hueso molido, r tierra roja, v veneno,",
         "\t-- l losas viejas, c la calzada. F: el patio de un fortín, dos escalones arriba; T, U, W, Y: las gradas del trono.",
         "\tAlturas = { F = 2, T = 1, U = 2, W = 3, Y = 4 } :: { [string]: number },",
         "\tFilas = {"] + [f'\t\t"{"".join(f)}",' for f in letra] + ["\t},"]
    L += ["\t-- Las cajas del piso: letra (o escalón), centro x, z y medidas."] + tabla("Cajas", piezas(), 10)
    L += ["\t-- Qué, x, z, talla y giro."] + tabla("Arboles", flechas + arboles) + tabla("Rocas", rocas + humos) + tabla("Matas", matas)
    L += ["\t-- Lo que dejaron los gigantes: qué, x, z y giro."] + tabla("Gigantes", [q[:4] for q in GIGANTES])
    L += ["\t-- La muralla de los fortines: qué, x, z y giro."] + tabla("Muros", MUROS)
    L += ["\t-- Dónde se cruza la lava: x, z, giro, alto, hasta dónde es plano, largo y ancho (del centro). Y las costras que flotan, que también se pisan: qué, x, z, talla y giro."] + tabla("Puentes", PUENTES)
    L += tabla("Costras", [("CostraB", x, z, 1, g) for x, z, g in PASOS] + islas)
    L += ["\t-- Por dónde corre la lava."] + tabla("Cauce", [(round(a, 1), round(b, 1)) for a, b in CAUCE[::12]], 12)
    L += ["\t-- Los senderos: x, z y hacia dónde van."] + tabla("Huellas", huellas, 12)
    open(camino_datos, "w").write("\n".join(L + ["}", ""]))


def cuenta():
    from collections import Counter
    p = piezas()
    print("cajas", len(p), dict(Counter(q[0] for q in p)), "| lava", int(lava.sum()), "cuadros", int(lava.sum()) * 16, "studs²")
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
                        tot[int(f[k])] += w // 2 + w % 2
                    k += w
    print(f"  orillas: {tot[1]} de un escalón, {tot[2]} de dos, {tot[3]} de tres")
    print("  regado:", dict(Counter(q[0] for q in flechas + arboles + rocas + humos + matas + islas)), "| huellas", len(huellas))


def dibuja(salida, E=16):
    from PIL import Image, ImageDraw
    pal = {"~": (255, 122, 30), "0": (104, 94, 108), "1": (116, 106, 118), "2": (128, 118, 128), "3": (140, 130, 138), "4": (152, 142, 148), "5": (164, 154, 158), "6": (176, 166, 168), "7": (188, 178, 178),
           "k": (86, 48, 44), "h": (178, 164, 146), "r": (132, 74, 62), "v": (86, 78, 92), "l": (126, 118, 122), "c": (74, 64, 76), "F": (112, 92, 92)}
    im = np.zeros((NZ, NX, 3), np.uint8)
    for k, c in pal.items():
        im[letra == k] = c
    im = np.kron(im, np.ones((E, E, 1), np.uint8)).astype(float)
    s = np.kron(nivel, np.ones((E, E), int))
    for k in range(1, 7):
        dif = np.zeros_like(s)
        dif[k:, k:] = np.clip(s[:-k, :-k] - s[k:, k:], 0, 3)
        im[dif * 2 >= k] *= .86
    im = Image.fromarray(im.astype(np.uint8)).convert("RGBA")
    capa = Image.new("RGBA", im.size)
    d, e = ImageDraw.Draw(capa), E / C
    q = lambda x, z: ((x - X0) * e, (z - Z0) * e)

    def bola(x, z, r, **k):
        a = q(x, z)
        d.ellipse([a[0] - r * e, a[1] - r * e, a[0] + r * e, a[1] + r * e], **k)

    def caja(x, z, ancho, fondo, giro, **k):  # en Roblox un giro positivo lleva el frente (-z) hacia -x
        a = np.radians(giro)
        p = [(x + u * np.cos(a) + w * np.sin(a), z - u * np.sin(a) + w * np.cos(a)) for u, w in ((-ancho / 2, -fondo / 2), (ancho / 2, -fondo / 2), (ancho / 2, fondo / 2), (-ancho / 2, fondo / 2))]
        d.polygon([q(*t) for t in p], **k)
    for r, c in ((85, (94, 78, 84, 255)), (62, (120, 100, 98, 255)), (28, (86, 66, 70, 255))):
        bola(0, 300, r, fill=c)
    for k in (-1, 1):
        d.rectangle([*q(-14 * abs(k), 300 + k * 74 - 12), *q(14, 300 + k * 74 + 12)], fill=(120, 100, 98, 255))
        d.rectangle([*q(k * 74 - 12, 286), *q(k * 74 + 12, 314)], fill=(120, 100, 98, 255))
    bola(0, 300, 4, fill=(255, 60, 40, 255))
    for x, z, giro in huellas:
        caja(x, z, 10, 6, giro, fill=(66, 58, 70, 235))
    for x, z, giro in PASOS:
        bola(x, z, 2.8, fill=(92, 60, 62, 255), outline=(30, 16, 20, 255))
    for x, z, giro, alto, medio, largo, ancho in PUENTES:
        caja(x, z, ancho * 2, largo * 2, giro, fill=(206, 190, 176, 255), outline=(40, 30, 34, 255))
    copa = {"FlechaA": (2, (250, 236, 210, 255)), "FlechaB": (1.6, (200, 180, 160, 255)), "ArbolBrasa": (5, (220, 80, 30, 200)), "BasaltoA": (5, (52, 46, 58, 255)), "BasaltoB": (3.6, (52, 46, 58, 255)),
            "BasaltoC": (7, (52, 46, 58, 255)), "Fumarola": (2.6, (255, 190, 90, 255)), "Restos": (2.6, (120, 80, 50, 255)), "Estacas": (2.6, (150, 100, 60, 255)), "MataCeniza": (1.4, (196, 190, 204, 255)),
            "FlorBrasa": (1.2, (255, 90, 60, 255)), "Huesitos": (1.4, (236, 226, 200, 255)), "CostraA": (3, (70, 34, 34, 255)), "CostraB": (4.4, (70, 34, 34, 255))}
    for que, x, z, talla, _ in matas + islas + rocas + humos + arboles + flechas:
        r, col = copa[que]
        bola(x, z, r * talla, fill=col)
    for n, x, z in CAMPOS:
        bola(x, z, 19, outline=(255, 210, 90, 255), width=3)
        d.text((q(x, z)[0] - 26, q(x, z)[1] - 5), n, fill=(255, 255, 255, 255))
    for x, z in COFRES + [(-170, 432), (170, 432)]:
        bola(x, z, 3, fill=(255, 220, 0, 255), outline=(0, 0, 0, 255))
    for x, z in ENCAPUCHADOS:
        bola(x, z, 9, fill=(150, 120, 116, 255), outline=(40, 30, 40, 255))
    d.rectangle([*q(-199, 288), *q(-174, 312)], fill=(60, 46, 70, 255), outline=(190, 90, 255, 255), width=3)
    muro = {"FuerteTorre": (13, 13), "FuerteMuro": (14, 4), "FuerteRoto": (14, 4), "FuertePuerta": (20, 6)}
    for n, x, z, giro in MUROS:
        caja(x, z, *muro[n], giro, fill=(214, 150, 110, 255) if n == "FuertePuerta" else (150, 118, 116, 255), outline=(30, 24, 34, 255))
    tam = {"EspadaGigante": (14, 6), "LanzaGigante": (7, 6), "YelmoGigante": (26, 30), "EscudoGigante": (30, 14), "HachaGigante": (26, 8), "ManoGigante": (18, 12), "TronoGigante": (44, 24),
           "PuertaRoja": (40, 8), "CaraVolcan": (26, 10)}
    for n, x, z, giro, _ in GIGANTES:
        caja(x, z, *tam[n], giro, fill=(196, 200, 216, 255), outline=(30, 24, 34, 255))
        a = np.radians(giro)  # hacia dónde mira
        d.line([q(x, z), q(x - np.sin(a) * 14, z - np.cos(a) * 14)], fill=(255, 255, 0, 255), width=4)
        d.text((q(x, z)[0] - 24, q(x, z)[1] - 5), n.replace("Gigante", ""), fill=(20, 10, 20, 255))
    Image.alpha_composite(im, capa).convert("RGB").save(salida)


if __name__ == "__main__":
    escribe(sys.argv[1])
    cuenta()
    if len(sys.argv) > 2:
        dibuja(sys.argv[2])
