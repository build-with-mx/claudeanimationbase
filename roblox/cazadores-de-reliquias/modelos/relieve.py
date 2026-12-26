"""El terreno de la selva: lomas en escalones de 2 studs, el río con su laguna, los suelos de cada campamento y dónde crece cada árbol.

    python relieve.py <src/shared/RelieveDatos.luau> [plano.png]

Trabaja sobre una cuadrícula de 4 studs. Las lomas se piden en LOMAS (centro, radios y cuántos escalones), el río en RIO, los senderos en
VEREDAS y los suelos en SUELOS; lo demás sale solo: caminos, campamentos, cofres y puertas quedan parejos, y nada crece donde estorbe.
Necesita numpy (y Pillow para el plano).
"""
import sys
import numpy as np

X0, Z0, C, NX, NZ = -200, -660, 4, 100, 145
X, Z = np.meshgrid(X0 + C * (np.arange(NX) + .5), Z0 + C * (np.arange(NZ) + .5))  # [renglón z, columna x]
NORTE = -484  # de aquí al norte, a los lados del templo, casi nadie pasa: las lomas van en bloques grandes


# ===== Herramientas =====
def ruido(escala, semilla, x=X, z=Z):
    r = np.random.default_rng(semilla)
    g = r.random((int(NZ * C / escala) + 3, int(NX * C / escala) + 3))
    a, b = (np.asarray(x) - X0) / escala, (np.asarray(z) - Z0) / escala
    i, j = a.astype(int), b.astype(int)
    u, v = a - i, b - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[j, i] * (1 - u) + g[j, i + 1] * u) * (1 - v) + (g[j + 1, i] * (1 - u) + g[j + 1, i + 1] * u) * v


def al_tramo(ax, az, bx, bz, x=X, z=Z):
    dx, dz = bx - ax, bz - az
    t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.hypot(x - ax - t * dx, z - az - t * dz)


def a_la_linea(p, x=X, z=Z):
    return np.minimum.reduce([al_tramo(*a, *b, x, z) for a, b in zip(p[:-1], p[1:])])


def curva(p, pasos=10):
    out = [p[0]]
    for i in range(len(p) - 1):
        a, b, c, d = p[max(0, i - 1)], p[i], p[i + 1], p[min(len(p) - 1, i + 2)]
        for k in range(1, pasos + 1):
            t = k / pasos
            out.append(tuple(.5 * (2 * b[e] + (c[e] - a[e]) * t + (2 * a[e] - 5 * b[e] + 4 * c[e] - d[e]) * t * t
                                   + (3 * b[e] - a[e] - 3 * c[e] + d[e]) * t ** 3) for e in range(2)))
    return out


def lejos(M):  # de cada cuadro al más cercano de M, en studs
    f, c = np.nonzero(M)
    J, I = np.meshgrid(np.arange(NX), np.arange(NZ))
    out = np.full(M.shape, 1e9)
    for k in range(0, len(f), 64):
        out = np.minimum(out, np.sqrt((I[..., None] - f[k:k + 64]) ** 2 + (J[..., None] - c[k:k + 64]) ** 2).min(-1))
    return out * C


def corre(M, di, dj):
    o = np.zeros_like(M)
    a, b = M.shape
    o[max(0, di):a + min(0, di), max(0, dj):b + min(0, dj)] = M[max(0, -di):a + min(0, -di), max(0, -dj):b + min(0, -dj)]
    return o


def abrir(M, ki, kj):  # quita lo que mida menos de ki×kj
    P = np.pad(M, 3, mode="edge")
    e, r = np.ones_like(P), np.zeros_like(P)
    for i in range(ki):
        for j in range(kj):
            e &= corre(P, -i, -j)
    for i in range(ki):
        for j in range(kj):
            r |= corre(e, i, j)
    return r[3:-3, 3:-3]


def mayor(M):  # el rectángulo más grande que cabe en M: (renglón, columna, alto, ancho)
    alto, mejor = np.zeros(M.shape[1], int), (0, None)
    for i in range(M.shape[0]):
        alto = np.where(M[i], alto + 1, 0)
        pila = []
        for j in range(M.shape[1] + 1):
            h, k = alto[j] if j < M.shape[1] else 0, j
            while pila and pila[-1][1] >= h:
                k, a = pila.pop()
                if a * (j - k) > mejor[0]:
                    mejor = (a * (j - k), (i - a + 1, k, a, j - k))
            pila.append((k, h))
    return mejor[1]


def cajas(M):
    M, out = M.copy(), []
    while M.any():
        i, j, h, w = mayor(M)
        M[i:i + h, j:j + w] = False
        out.append((i, j, h, w))
    return out


# ===== Lo que ya está en el mapa (Campamentos.Lista, Mapa) =====
CAMPOS = [("Saqueador", -50, -174), ("Saqueador", 48, -146), ("Centinela", 56, -219), ("Centinela", -114, -160), ("Centinela", 127, -196),
          ("Espiritu", -52, -324), ("Espiritu", 50, -406), ("Centinela", -48, -412), ("Momia", -126, -306), ("Chacal", -154, -416),
          ("Esqueleto", 118, -314), ("Brujo", 148, -376)]
PUERTAS = [(122, -116, 22), (142, -86, 20), (158, -310, 17), (-146, -102, 24), (-126, -350, 22), (-200, -260, 34), (200, -260, 34), (0, -480, 40), (-186, -505, 24)]
COFRES = [(85, -165), (-144, -194), (130, -250), (-45, -275), (60, -345), (-150, -360), (150, -420), (-174, -130), (175, -330)]
COLOSOS = [(38, -298, 13), (-62, -372, 11), (-122, -226, 12), (112, -356, 12), (-24, -334, 9), (24, -334, 9)]  # restos de estatuas y arcos sueltos
ESTELAS = [(-17, -148), (17, -236), (-17, -376), (17, -424), (-150, -243), (66, -243), (168, -277), (-40, -243)]  # a la orilla de los caminos
PUERTA_VERDE = (0, -204)
CEIBA, ZIGURAT, ACUEDUCTO = (-86, -118), (-104, -454), (112, 200, -447)
VEREDAS = [
    [(9, -134), (30, -140), (48, -146), (70, -158), (85, -162), (104, -180), (127, -196), (131, -222), (130, -250)],
    [(48, -146), (74, -134), (100, -122), (122, -116), (140, -102), (142, -90)],
    [(-9, -164), (-30, -170), (-50, -174), (-80, -168), (-114, -160), (-128, -180), (-138, -200)],
    [(-9, -112), (-36, -114), (-64, -118)], [(-106, -112), (-128, -106)],
    [(9, -226), (30, -222), (56, -219), (92, -210), (127, -196)],
    [(108, -270), (114, -290), (118, -314), (138, -312), (156, -312), (168, -324), (175, -330)],
    [(118, -314), (128, -338), (140, -356), (148, -376), (151, -400), (150, -416)],
    [(-9, -336), (-30, -330), (-52, -324), (-88, -318), (-126, -306), (-130, -328), (-128, -346), (-146, -362), (-152, -390), (-154, -416), (-136, -436), (-126, -450)],
    [(-9, -404), (-28, -408), (-48, -412), (-62, -430), (-76, -450)],
    [(9, -396), (30, -400), (50, -406), (74, -420), (90, -436)], [(9, -342), (34, -346), (58, -346)],
]

# ===== El agua =====: del estanque del acueducto a la laguna del barco, por debajo de los dos puentes
RIO = [(112, -447), (107, -426), (100, -400), (94, -370), (80, -344), (54, -325), (26, -308), (0, -300), (-26, -293), (-54, -289), (-76, -281), (-88, -262),
       (-96, -240), (-116, -222), (-143, -212), (-164, -194), (-176, -170), (-176, -146)]
CAUCE = curva(RIO)
PUENTES = [(0, -300, "z"), (-88, -260, "x")]
camino = (np.abs(X) < 10) & (Z < -80) & (Z > -480) | (np.abs(Z + 260) < 10)
agua = a_la_linea(CAUCE) < 9.5 + 3.5 * (ruido(38, 5) - .5) * 2
agua |= np.hypot((X + 162) / 37, (Z + 114) / 35) + (ruido(26, 9) - .5) * .4 < 1
agua |= np.hypot((X - 110) / 20, (Z + 447) / 14) + (ruido(18, 3) - .5) * .35 < 1
g = .17  # el barco encallado, su paso y la punta de tierra del cofre
barco = (np.abs((X + 146) * np.cos(g) + (Z + 102) * np.sin(g)) < 22) & (np.abs(-(X + 146) * np.sin(g) + (Z + 102) * np.cos(g)) < 11)
agua &= ~(barco | (X > -140) & (np.abs(Z + 104) < 12) | (np.abs(X + 174) < 6) & (Z > -136) & (Z < -112)) & (Z < -92)
cruce = agua & camino
agua = abrir(agua, 3, 3) & ~camino

# ===== Lo que se queda parejo =====: qué tan lejos está cada cuadro de lo que no debe subir
llano = lejos(agua) - 3
for d in ([np.where(Z > NORTE, np.abs(X) - 13, 1e9), np.abs(Z + 260) - 13, np.maximum(np.abs(X) - 104, Z + 470), -(Z + 93)]
          + [np.hypot(X - x, Z - z) - 21 for _, x, z in CAMPOS] + [np.hypot(X - x, Z - z) - r for x, z, r in PUERTAS]
          + [np.hypot(X - x, Z - z) - 9 for x, z in COFRES] + [np.hypot(X - x, Z - z) - r for x, z, r in COLOSOS] + [np.hypot(X - x, Z - z) - 5 for x, z in ESTELAS]
          + [np.maximum(np.abs(X) - 22, np.abs(Z - PUERTA_VERDE[1]) - 7)]
          + [np.hypot(X - CEIBA[0], Z - CEIBA[1]) - 22, np.maximum(np.abs(X - ZIGURAT[0] - 3) - 28, np.abs(Z - ZIGURAT[1]) - 25)]
          + [a_la_linea(v) - 5 for v in VEREDAS]):
    llano = np.minimum(llano, d)

# ===== Lomas =====: centro x, z, radios, escalones
LOMAS = [
    (30, -108, 11, 14, 2), (88, -108, 20, 16, 3), (178, -128, 24, 34, 5), (72, -184, 16, 14, 4), (170, -224, 26, 18, 4), (24, -186, 8, 18, 2), (92, -240, 18, 11, 3),
    (-22, -138, 8, 18, 2), (-84, -146, 9, 7, 2), (-22, -214, 8, 24, 2), (-62, -222, 26, 18, 4), (-185, -232, 16, 14, 3), (-140, -246, 14, 6, 2), (-90, -190, 18, 9, 3),
    (26, -372, 11, 16, 3), (64, -286, 22, 10, 3), (92, -286, 12, 9, 2), (190, -350, 16, 28, 5), (182, -420, 26, 24, 4), (72, -456, 18, 18, 4), (24, -442, 9, 22, 2), (122, -404, 9, 16, 2),
    (-24, -368, 10, 20, 3), (-92, -340, 14, 12, 3), (-100, -392, 17, 16, 4), (-184, -352, 18, 36, 5), (-186, -458, 18, 24, 3), (-44, -458, 16, 16, 3), (-172, -285, 20, 14, 3),
    (-136, -575, 30, 36, 5), (-176, -600, 26, 60, 7), (132, -566, 28, 44, 5), (176, -600, 26, 70, 7), (140, -500, 24, 18, 3), (-124, -522, 20, 20, 3),
]
n1, n2 = ruido(22, 11), ruido(11, 12)
alt = np.zeros(X.shape)
for x, z, rx, rz, n in LOMAS:
    d = np.hypot((X - x) / rx, (Z - z) / rz) + (n1 - .5) * .7 + (n2 - .5) * .4
    alt = np.maximum(alt, np.clip(np.ceil((1.2 - d) * n * 1.1), 0, n))
borde = 200 - np.abs(X) + (ruido(30, 21) - .5) * 26 + (ruido(12, 22) - .5) * 10  # sube hacia los acantilados
alt = np.maximum(alt, np.clip(np.ceil((26 - borde) / 5), 0, 6))
fondo = Z + 660 + (ruido(30, 23) - .5) * 26
alt = np.maximum(alt, np.where(np.abs(X) > 100, np.clip(np.ceil((30 - fondo) / 5), 0, 6), 0))
alt = np.where(agua, 0, np.minimum(alt, np.where(llano <= 0, 0, np.floor(llano / 3.4) + 1))).astype(int)


# Las lomas van en bloques de 8 studs (2×2 cuadros): se ven macizas, como de cubos, y gastan la mitad de piezas.
def en_bloques(M, cuantos):  # un bloque se llena si le tocan al menos `cuantos` de sus cuatro cuadros
    return M[:NZ // 2 * 2].reshape(NZ // 2, 2, NX // 2, 2).sum((1, 3)) >= cuantos


libre = en_bloques((llano > 0).astype(int), 4)  # bloques que no pisan nada parejo
bloques, abajo = np.zeros(libre.shape, int), np.ones(libre.shape, bool)
for n in range(1, 8):
    m = en_bloques((alt >= n).astype(int), 3) & libre & abajo
    m = abrir(m, 2, 2) if n == 1 else abrir(m, 1, 2) | abrir(m, 2, 1)
    v = np.pad(m, 1, mode="edge").astype(int)  # un diente suelto se quita y un hueco de un bloque se llena
    vecinos = v[:-2, 1:-1] + v[2:, 1:-1] + v[1:-1, :-2] + v[1:-1, 2:]
    abajo = (m & (vecinos >= 2) | (vecinos >= 3)) & libre & abajo
    bloques[abajo] = n
alt = np.zeros(X.shape, int)
alt[:NZ // 2 * 2] = np.kron(bloques, np.ones((2, 2), int))
nn = (NORTE - Z0) // C
g4 = alt[:nn].reshape(nn // 4, 4, NX // 4, 4).transpose(0, 2, 1, 3).reshape(nn // 4, NX // 4, 16)
alt[:nn] = np.kron(np.minimum(np.sort(g4, -1)[..., 5], 6), np.ones((4, 4), int))
alt[:NZ // 2 * 2] *= np.kron(libre, np.ones((2, 2), int))
for _ in range(8):  # nunca más de dos escalones de golpe
    v = np.pad(alt, 1, mode="edge")
    alt = np.minimum(alt, np.minimum.reduce([v[:-2, 1:-1], v[2:, 1:-1], v[1:-1, :-2], v[1:-1, 2:]]) + 2)

# ===== Suelos =====: qué hay donde no es pasto. Centro, radio y letra: Arena, Tierra pisada, Quemado, Lodo, pasto Frío, Piedra
SUELOS = [
    (-126, -306, 25, "a"), (-154, -416, 25, "a"), (-50, -174, 18, "t"), (48, -146, 18, "t"), (118, -314, 25, "q"), (148, -376, 23, "l"), (-52, -324, 23, "f"), (50, -406, 23, "f"),
    (-86, -118, 22, "t"), (-100, -454, 31, "p"), (150, -447, 9, "p"), (-126, -350, 14, "p"), (158, -310, 10, "q"),
]
letra = np.where(agua, "~", alt.astype(str)).astype("<U1")
for x, z, r, c in SUELOS:
    d = np.hypot(X - x, Z - z) / r + (ruido(13, 31) - .5) * .5 + (ruido(7, 32) - .5) * .25
    letra[(letra == "0") & (d < 1)] = c
playa = (lejos(agua) < 4.5 + 5 * (ruido(20, 41) - .35)) & (letra == "0") & (ruido(26, 42) > .36)  # orillas de arena, a ratos
letra[abrir(playa, 1, 2) | abrir(playa, 2, 1)] = "a"
letra[camino & (letra != "~")] = "0"
for c in "atqlfp":  # sin cuadros sueltos
    m = letra == c
    v = np.pad(m, 1).astype(int)
    letra[m & (v[:-2, 1:-1] + v[2:, 1:-1] + v[1:-1, :-2] + v[1:-1, 2:] < 2)] = "0"
nivel = np.where(agua, -1, alt)


# ===== Lo que crece =====
class Vivero:
    """Va sembrando sin encimar: entre las de su capa respeta `radio`; a las de otras capas nada más no les pisa el pie."""

    def __init__(self, semilla):
        self.r, self.puestas = np.random.default_rng(semilla), []

    def cabe(self, x, z, capa, radio, pie):
        return all((x - a) ** 2 + (z - b) ** 2 >= (max(radio, r) if c == capa else pie + p + .8) ** 2 for a, b, c, r, p in self.puestas)

    def parejo(self, x, z, r):  # el pie no queda a medio escalón
        return len({en(nivel, x + a * r, z + b * r) for a in (-1, 0, 1) for b in (-1, 0, 1)}) == 1

    def sembrar(self, capa, cuantos, tipos, radio, pie, vale, intentos=9000):
        out, nombres, pesos = [], list(tipos), np.array(list(tipos.values()), float)
        for _ in range(intentos):
            if len(out) >= cuantos:
                break
            x, z = self.r.uniform(-194, 194), self.r.uniform(-640, -94)
            if vale(x, z) and self.parejo(x, z, pie) and self.cabe(x, z, capa, radio, pie):
                que = str(self.r.choice(nombres, p=pesos / pesos.sum()))
                self.puestas.append((x, z, capa, radio, pie))
                out.append((que, round(x, 1), round(z, 1), round(self.r.uniform(.86, 1.16), 2), int(self.r.integers(0, 360))))
        return out


def en(M, x, z):
    return M[int(np.clip((z - Z0) // C, 0, NZ - 1)), int(np.clip((x - X0) // C, 0, NX - 1))].item()


def fuera(x, z, campo, vereda=6, via=13, fijo=0):  # lejos de donde se pelea, se camina o hay algo construido
    return (abs(x) > via or z < -480) and abs(z + 260) > via and not (abs(x) < 106 and z < -466) \
        and all((x - a) ** 2 + (z - b) ** 2 > campo ** 2 for _, a, b in CAMPOS) \
        and all((x - a) ** 2 + (z - b) ** 2 > (r - 4 + fijo) ** 2 for a, b, r in PUERTAS) \
        and all((x - a) ** 2 + (z - b) ** 2 > (8 + fijo) ** 2 for a, b in COFRES) \
        and all((x - a) ** 2 + (z - b) ** 2 > (r + fijo) ** 2 for a, b, r in COLOSOS) \
        and all((x - a) ** 2 + (z - b) ** 2 > (4 + fijo) ** 2 for a, b in ESTELAS) \
        and not (abs(x) < 20 + fijo and abs(z - PUERTA_VERDE[1]) < 6 + fijo) \
        and (x - CEIBA[0]) ** 2 + (z - CEIBA[1]) ** 2 > (19 + fijo) ** 2 \
        and not (abs(x - ZIGURAT[0] - 3) < 27 + fijo and abs(z - ZIGURAT[1]) < 24 + fijo) \
        and not (x > ACUEDUCTO[0] - 14 and abs(z - ACUEDUCTO[2]) < 7 + fijo) \
        and all(a_la_linea(v, x, z) > vereda for v in VEREDAS)


espesura, humedo, seco, junco, d_agua, tierra = ruido(46, 51), ruido(60, 62), ruido(60, 61), ruido(24, 71), lejos(agua), lejos(~agua)
es = lambda x, z, cs: en(letra, x, z) in cs
v = Vivero(7)
arboles = v.sembrar("copa", 9, {"Palmera": 1}, 13, 1.5, lambda x, z: z > NORTE and es(x, z, "a") and fuera(x, z, 19, 5, 15, 2))
arboles += v.sembrar("copa", 28, {"ArbolA": 5, "ArbolB": 4}, 18, 2, lambda x, z: z > NORTE and es(x, z, "0123456") and fuera(x, z, 25, 7, 15, 6) and (abs(x) < 30 or abs(z + 260) < 30))
arboles += v.sembrar("copa", 46, {"ArbolA": 3, "ArbolB": 4, "ArbolC": 5}, 16, 2, lambda x, z: z > NORTE and es(x, z, "0123456t") and fuera(x, z, 25, 7, 15, 6) and en(espesura, x, z) > .4 and en(d_agua, x, z) > 7)
arboles += v.sembrar("copa", 16, {"ArbolA": 1, "ArbolB": 2, "ArbolC": 3}, 26, 3, lambda x, z: z < NORTE and fuera(x, z, 25, 7, 15, 6))
arboles += v.sembrar("copa", 5, {"ArbolSeco": 1}, 12, 1.5, lambda x, z: 80 < x < 170 and -345 < z < -285 and es(x, z, "q0") and fuera(x, z, 21, 5, 15, 2))
rocas = v.sembrar("mata", 26, {"PenascoA": 2, "PenascoB": 3}, 11, 3.5, lambda x, z: es(x, z, "0123456a") and fuera(x, z, 23, 7, 17, 3))
selva = lambda x, z, cs="0123456", campo=20: z > NORTE and es(x, z, cs) and fuera(x, z, campo, 5, 12.5, 1)
matas = v.sembrar("mata", 7, {"TroncoCaido": 1}, 11, 5, lambda x, z: selva(x, z, "0123", 25) and fuera(x, z, 25, 9, 22, 4))
matas += v.sembrar("mata", 18, {"Bambu": 1}, 8, 2.5, lambda x, z: selva(x, z, "01234", 22) and fuera(x, z, 22, 7, 16, 2) and en(seco, x, z) > .5)
matas += v.sembrar("mata", 26, {"Platanera": 1}, 8.5, 2, lambda x, z: selva(x, z, "0123", 22) and fuera(x, z, 22, 7, 16, 2) and en(humedo, x, z) > .45)
al_pie = [(x, z) for q, x, z, *_ in arboles if z > NORTE and q != "Palmera"] + [(x, z) for _, x, z, *_ in rocas if z > NORTE]
junto = lambda x, z: any((x - a) ** 2 + (z - b) ** 2 < 72 for a, b in al_pie)
matas += v.sembrar("mata", 130, {"Helecho": 4, "MataA": 4, "HojaGigante": 4, "MataB": 2, "MataFlor": 1}, 5, 1.6, lambda x, z: selva(x, z, "0123456tf") and junto(x, z), 60000)
matas += v.sembrar("mata", 110, {"Helecho": 3, "MataA": 4, "HojaGigante": 3, "MataB": 2, "MataFlor": 3}, 7.5, 1.6, lambda x, z: selva(x, z), 30000)
orilla = lambda x, z: es(x, z, "~") and abs(x) > 14 and abs(z + 260) > 14
agua_viva = v.sembrar("agua", 46, {"Junco": 1}, 4.5, .4, lambda x, z: orilla(x, z) and 1 < en(tierra, x, z) < 5 and en(junco, x, z) > .4, 30000)
agua_viva += v.sembrar("agua", 16, {"Nenufar": 1}, 6, 1, lambda x, z: orilla(x, z) and (x < -130 or x > 94 and z < -430) and en(tierra, x, z) > 5, 30000)
agua_viva += v.sembrar("agua", 12, {"PiedraRio": 1}, 9, 1.5, lambda x, z: orilla(x, z) and -160 < x < 100 and en(tierra, x, z) > 5, 30000)
rocas = [r for r in rocas if all(np.hypot(r[1] - a, r[2] - b) > 28 for _, a, b in CAMPOS)]  # la entrada de los campamentos, libre


# ===== Escribir =====
def huellas():
    out = []
    for p in VEREDAS:
        c = curva(p, 24)
        falta = 5.0
        for (ax, az), (bx, bz) in zip(c[:-1], c[1:]):
            largo = float(np.hypot(bx - ax, bz - az))
            while largo and falta <= largo:
                x, z = ax + (bx - ax) * falta / largo, az + (bz - az) * falta / largo
                if not es(x, z, "p~") and all((x - a) ** 2 + (z - b) ** 2 > (17 if q == "Centinela" else 11) ** 2 for q, a, b in CAMPOS):
                    out.append((round(x, 1), round(z, 1), int(round(np.degrees(np.arctan2(-(bz - az), bx - ax))))))
                falta += 8.6
            falta -= largo
    return out


def piezas():  # el pasto de abajo (todo menos el agua), cada escalón de las lomas y, encima del pasto, los otros suelos
    return [(c, X0 + (j + w / 2) * C, Z0 + (i + h / 2) * C, w * C, h * C)
            for c, m in [("0", ~agua)] + [(str(n), nivel >= n) for n in range(1, nivel.max() + 1)] + [(c, letra == c) for c in "atqlfp"] for i, j, h, w in cajas(m)]


def lua(v):
    return f'"{v}"' if isinstance(v, str) else f"{v:g}"


def escribe(camino_datos):
    def tabla(nombre, lista, por=8):
        r = ["{ " + ", ".join(lua(x) for x in q) + " }" for q in lista]
        return [f"\t{nombre} = {{"] + ["\t\t" + ", ".join(r[k:k + por]) + "," for k in range(0, len(r), por)] + ["\t} :: { { any } },"]

    L = ["--!strict", "-- Lo escribe `modelos/relieve.py`: no se cambia a mano. Lo lee `Relieve`.", "return {",
         f"\tX0 = {X0}, Z0 = {Z0}, Lado = {C},",
         "\t-- Un renglón por cada 4 studs de norte a sur. 0 a 7: pasto y cuántos escalones sube; ~ agua; a arena, t tierra pisada, q quemado, l lodo, f pasto frío, p piedra.",
         "\tFilas = {"] + [f'\t\t"{"".join(f)}",' for f in letra] + ["\t},"]
    L += ["\t-- Las cajas del piso: letra (o escalón), centro x, z y medidas."] + tabla("Cajas", piezas(), 10)
    L += ["\t-- Qué, x, z, talla y giro."] + tabla("Arboles", arboles) + tabla("Rocas", rocas) + tabla("Matas", matas + agua_viva)
    L += ["\t-- Los senderos: x, z y hacia dónde van."] + tabla("Huellas", huellas(), 12)
    L += ["\t-- Por dónde corre el río y dónde lo cruzan los caminos."] + tabla("Cauce", [(round(a, 1), round(b, 1)) for a, b in CAUCE[::3]], 12) + tabla("Puentes", PUENTES)
    open(camino_datos, "w").write("\n".join(L + ["}", ""]))


def cuenta():
    p = piezas()
    print("cajas", len(p), {c: sum(1 for q in p if q[0] == c) for c in sorted({q[0] for q in p})}, "| agua", int(agua.sum()), "cuadros")
    for zona, corte in (("selva", slice(nn, NZ)), ("norte", slice(0, nn))):
        tot = {1: 0, 2: 0, 3: 0}
        for eje in (0, 1):
            for s in (1, -1):
                a = nivel[corte] if s == 1 else np.flip(nivel[corte], eje)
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
        print(f"  orillas {zona}: {tot[1]} de un escalón, {tot[2]} de dos, {tot[3]} de tres")
    from collections import Counter
    print("  árboles", len(arboles), dict(Counter(q[0] for q in arboles)), "| rocas", len(rocas), "| matas", dict(Counter(q[0] for q in matas + agua_viva)), "| huellas", len(huellas()))


def dibuja(salida, E=12):
    from PIL import Image, ImageDraw
    pal = {"~": (52, 140, 170), "0": (126, 142, 48), "1": (138, 160, 58), "2": (150, 176, 68), "3": (164, 192, 80), "4": (178, 206, 94), "5": (192, 218, 110), "6": (206, 230, 128), "7": (220, 240, 146),
           "a": (222, 196, 128), "t": (150, 116, 74), "q": (104, 78, 70), "l": (92, 100, 58), "f": (112, 146, 128), "p": (168, 160, 138)}
    im = np.zeros((NZ, NX, 3), np.uint8)
    for k, c in pal.items():
        im[letra == k] = c
    im[camino] = (190, 160, 110)
    im[cruce] = (226, 204, 156)
    im = np.kron(im, np.ones((E, E, 1), np.uint8)).astype(float)
    s = np.kron(nivel, np.ones((E, E), int))
    for k in range(1, 7):  # sombra de cada escalón hacia el sureste
        dif = np.zeros_like(s)
        dif[k:, k:] = np.clip(s[:-k, :-k] - s[k:, k:], 0, 3)
        im[dif * 2 >= k] *= .87
    im = Image.fromarray(im.astype(np.uint8)).convert("RGBA")
    capa = Image.new("RGBA", im.size)
    d, e = ImageDraw.Draw(capa), E / C
    q = lambda x, z: ((x - X0) * e, (z - Z0) * e)

    def bola(x, z, r, **k):
        a = q(x, z)
        d.ellipse([a[0] - r * e, a[1] - r * e, a[0] + r * e, a[1] + r * e], **k)
    for x, z, giro in huellas():
        bola(x, z, 2.4, fill=(196, 160, 104, 200))
    copa = {"ArbolA": (11, (30, 96, 34, 150)), "ArbolB": (8, (44, 116, 30, 150)), "ArbolC": (6.5, (70, 136, 40, 170)), "Palmera": (7, (120, 170, 40, 180)), "ArbolSeco": (6, (120, 60, 40, 170)),
            "PenascoA": (5, (128, 122, 116, 255)), "PenascoB": (3.5, (128, 122, 116, 255)), "Bambu": (3.6, (160, 200, 60, 230)), "Platanera": (5.5, (90, 180, 50, 220)), "TroncoCaido": (4, (110, 74, 44, 255)),
            "HojaGigante": (3, (60, 160, 90, 230)), "MataFlor": (2.6, (230, 90, 50, 230)), "MataA": (2, (40, 120, 50, 230)), "MataB": (3, (30, 100, 50, 230)), "Helecho": (2, (90, 170, 60, 230)),
            "Junco": (1.6, (180, 200, 90, 255)), "Nenufar": (2, (240, 150, 190, 255)), "PiedraRio": (2.2, (150, 150, 150, 255))}
    for lista in (matas, agua_viva, rocas, arboles):
        for que, x, z, talla, _ in lista:
            r, col = copa[que]
            bola(x, z, r * talla, fill=col)
    for n, x, z in CAMPOS:
        bola(x, z, 13, outline=(255, 60, 60, 255), width=2)
        d.text((q(x, z)[0] - 26, q(x, z)[1] - 5), n, fill=(200, 20, 20, 255))
    for x, z in COFRES:
        bola(x, z, 2.4, fill=(255, 220, 0, 255), outline=(0, 0, 0, 255))
    for x, z, r in PUERTAS:
        bola(x, z, 3, outline=(255, 0, 255, 255), width=3)
    for x, z, r in COLOSOS:
        bola(x, z, 6, fill=(214, 188, 140, 255), outline=(90, 70, 40, 255))
    for x, z in ESTELAS:
        bola(x, z, 3, fill=(120, 230, 214, 255), outline=(40, 90, 90, 255))
    d.rectangle([*q(-20, PUERTA_VERDE[1] - 5), *q(20, PUERTA_VERDE[1] + 5)], outline=(30, 90, 30, 255), width=4)
    bola(*CEIBA, 33, outline=(20, 90, 20, 255), width=4)
    bola(*CEIBA, 9, fill=(120, 96, 70, 255))
    x, z = ZIGURAT
    for r in (22, 17, 12, 7):
        d.rectangle([*q(x - r, z - r), *q(x + r, z + r)], fill=(206 - r, 180 - r, 130 - r, 255), outline=(90, 66, 34, 255))
    d.rectangle([*q(x + 7, z - 5), *q(x + 27, z + 5)], fill=(226, 204, 156, 255))
    d.rectangle([*q(ACUEDUCTO[0], ACUEDUCTO[2] - 4), *q(ACUEDUCTO[1], ACUEDUCTO[2] + 4)], fill=(206, 186, 140, 255), outline=(90, 60, 30, 255), width=3)
    d.rectangle([*q(-100, -660), *q(100, -480)], fill=(150, 130, 96, 255), outline=(120, 80, 40, 255), width=4)
    Image.alpha_composite(im, capa).convert("RGB").save(salida)


if __name__ == "__main__":
    escribe(sys.argv[1])
    cuenta()
    if len(sys.argv) > 2:
        dibuja(sys.argv[2])
