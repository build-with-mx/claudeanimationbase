"""El Señor de la Guerra: titán encorvado de obsidiana, oro viejo y laca roja. 23 studs al yelmo (184 cubitos), 24 con los cuernos.

Se esculpe derecho («de molde», con los brazos colgando) y un esqueleto pequeño lo acomoda en su postura de descanso:
encorvado, el puño derecho al frente con la espada de pie como estandarte y el izquierdo apoyado en el escudo torre plantado.
Fase 2 (piezas con fase=2): grietas al rojo, fuego de la espada látigo y dos brazos espectrales. Uso: guerra.py [carpeta]"""
import json
import sys
from pathlib import Path
import numpy as np
from taller import *

E = 8
# Los tonos altos van contenidos y el pulido es moderado: con sol fuerte las tapas de obsidiana y oro se quemaban de blanco.
material("obsidiana", Material(["#07060D", "#0F0B1A", "#191329", "#241B3B", "#31264F", "#423468", "#54437E", "#665494", "#7A68AA", "#9482C0"], 4, 0.15, 0.52, 0.55, 1.25))
material("hierro", Material(["#0B0D12", "#14171F", "#1F242F", "#2D3442", "#3F4859", "#566175", "#74819A", "#8F9CB4", "#AAB5C8"], 4, 0.25, 0.5, 0.5, 1.2))
material("oroViejo", Material(["#2B1704", "#4D2C08", "#74490E", "#9A6A17", "#BB8A22", "#D3A534", "#E2BA4C", "#EDCB68", "#F4DA84"], 4, 0.2, 0.5, 0.5, 1.1))
material("laca", Material(["#1F0408", "#3A070C", "#5C0C12", "#821218", "#A51A1C", "#C22A22", "#D94A34", "#EA7352", "#F7A486"], 4, 0.1, 0.4, 0.5, 1.0))
material("tela", Material(["#16040A", "#280711", "#3D0B17", "#56101C", "#701722", "#8B2229", "#A53A36"], 3, 0.0, 0.95, 0.5, 0.6))
material("ceniza", Material(["#2E2A36", "#443E4E", "#5E576A", "#7A7388", "#9892A6", "#B9B4C4"], 3, 0.0, 0.95, 0.8, 0.5))
material("ascua", Material(luz="#FF4A14", derrame=2, fuerza=0.5))
material("espectro", Material(luz="#9A4DFF", derrame=2, fuerza=0.45))
material("espectroClaro", Material(luz="#DDB8FF", derrame=1, fuerza=0.35))
# Gemelos mates: las caras que miran al cielo reflejaban el ambiente de refilón y se veían blancas. Mismo color, sin pulido.
PULIDOS = ("obsidiana", "hierro", "oroViejo", "laca")
for _n in PULIDOS:
    _m = MATERIALES[_n]
    material(_n + "Mate", Material(["#%02X%02X%02X" % tuple(c) for c in _m.tonos], _m.base, 0.0, 0.92, _m.ruido, _m.filo))
DUROS = ("obsidiana", "hierro", "oroViejo", "laca", "tela", "brasaRoca", "ceniza") + tuple(n + "Mate" for n in PULIDOS)


def matar_brillo(L):
    """Cambia por su gemelo mate cada cubito pulido que tiene aire encima."""
    if getattr(L, "mateado", False):
        return L
    arriba = np.zeros_like(L.m)
    arriba[:, :-1] = L.m[:, 1:]
    for n in PULIDOS:
        L.m[(L.m == NUM[n]) & (arriba == AIRE)] = NUM[n + "Mate"]
    L.mateado = True
    return L


# ───────────── utilidades propias (el taller no se toca) ─────────────
class Lz(Lienzo):
    """Lienzo que se esculpe con las medidas del modelo (cubitos, postura de molde) en vez de las de su rejilla."""
    def __init__(self, x0, y0, z0, x1, y1, z1, semilla=1):
        super().__init__(x1 - x0, y1 - y0, z1 - z0, (x0, y0, z0), semilla)
        self.o = (x0, y0, z0)

    def cj(self, x0, y0, z0, x1, y1, z1, mat="obsidiana", tono=0):
        o, n = self.o, self.m.shape
        c = [int(round(v)) - o[i % 3] for i, v in enumerate((x0, y0, z0, x1, y1, z1))]
        assert all(0 <= c[i] < c[i + 3] <= n[i] for i in range(3)), (c, n)
        return self.caja(*c, mat, tono)

    def bl(self, cx, cy, cz, rx, ry=None, rz=None, mat="hierro", tono=0, paso=4):
        o = self.o
        return self.bola(cx - o[0], cy - o[1], cz - o[2], rx, ry, rz, mat, tono, paso)

    def gr(self, paso=1):
        x, y, z = self.rejilla(paso)
        return x + self.o[0], y + self.o[1], z + self.o[2]

    def bis(self, C, n=2, ejes="xyz"):
        self.bisel(C.c, n, ejes)

    def ref(self, x0, y0, z0, x1, y1, z1):
        """Caras de una caja que no se esculpe: sólo sirve de regla para pintar la piel que haya cerca."""
        o = self.o
        return Caras(self, (x0 - o[0], y0 - o[1], z0 - o[2], x1 - o[0], y1 - o[1], z1 - o[2]))


def espejar(L):
    """Copia la mitad +X sobre la mitad −X (el lienzo debe estar centrado en x = 0)."""
    h = L.m.shape[0] // 2
    for a in (L.m, L.t, L.p):
        a[:h] = a[::-1][:h]


def mapa(texto, escala=1, espejo=False):
    """Dibujo con letras → matriz de letras [v][u]. espejo: el texto es la mitad izquierda de quien mira."""
    r = texto.strip("\n").split("\n")
    a = max(len(x) for x in r)
    G = np.array([list(x.ljust(a, ".")) for x in r])
    if espejo:
        G = np.concatenate([G, G[:, ::-1]], 1)
    return G.repeat(escala, 0).repeat(escala, 1)


def pinta(C, lado, M, mat=None, tono=None, mas=0.0, hasta=-16):
    """Cambia material o tono de la piel donde M: incrustaciones, filetes y remaches que no gastan triángulos."""
    i = C.en(lado, C.piel(lado, M, 6, hasta))
    if mat:
        C.L.m[i] = NUM[mat]
    if tono is not None:
        C.L.t[i] = tono
    if mas:
        C.L.t[i] = np.clip(C.L.t[i] + mas, -9, 9)


def corrido(M, dv=0, du=0):
    S = np.zeros_like(M)
    H, W = M.shape
    S[max(0, dv):H + min(0, dv), max(0, du):W + min(0, du)] = M[max(0, -dv):H + min(0, -dv), max(0, -du):W + min(0, -du)]
    return S


def incrusta(C, lado, M, mat="oroViejo", tono=0):
    """Pieza de otro material embutida: canto de arriba claro, el de abajo oscuro y sombra sobre lo que tiene debajo."""
    pinta(C, lado, M, mat, tono)
    pinta(C, lado, M & ~corrido(M, 1), mas=1.6)
    pinta(C, lado, M & ~corrido(M, -1), mas=-1.8)
    pinta(C, lado, corrido(M, 1) & ~M, mas=-1.6)


def remaches(C, lado, puntos, mat="oroViejo", n=2):
    M = C.hoja(lado)
    for u, v in puntos:
        rect(M, u, v, n, n)
    pinta(C, lado, M, mat, 2)
    pinta(C, lado, corrido(M, 1) & ~M, mas=-2.2)


def destello(C, lado, u, v, largo, g=2, mas=1.4):
    """Brillo de vidrio: dos rayas en diagonal, como en la obsidiana pulida."""
    W, H = C.tam(lado)
    M = C.hoja(lado)
    for k in range(largo):
        for d, w in ((0, g), (g + 3, max(1, g - 1))):
            a, b = u + k + d, v + largo - 1 - k
            if 0 <= b < H:
                M[b, max(0, a):max(0, min(W, a + w))] = True
    pinta(C, lado, M, mas=mas)


def manchas(C, lado, u0, v0, u1, v1, mat="ceniza", lleno=0.6, semilla=0, tono=None):
    """Ceniza o tizne posado: manchas de orilla suelta pintadas sobre la piel."""
    W, H = C.tam(lado)
    a = ruido3((H, W, 1), 7, semilla + 3)[..., 0] * 0.65 + ruido3((H, W, 1), 2.6, semilla + 4)[..., 0] * 0.35
    v, u = np.mgrid[0:H, 0:W]
    d = np.hypot((u - (u0 + u1) / 2) / max(1, (u1 - u0) / 2), (v - (v0 + v1) / 2) / max(1, (v1 - v0) / 2))
    M = (a - d * 0.42 > 0.62 - lleno * 0.5) & (d < 1.15)
    n = sum(np.roll(np.roll(M, x, 0), y, 1).astype(int) for x in (-1, 0, 1) for y in (-1, 0, 1))
    M &= n >= 4
    r = np.random.default_rng(semilla + 9)
    T = np.kron(r.integers(-1, 2, (H // 2 + 1, W // 2 + 1)), np.ones((2, 2), int))[:H, :W]
    i = C.en(lado, C.piel(lado, M))
    C.L.m[i] = NUM[mat]
    alto = C.piel(lado, M)
    for h in np.unique(alto[alto > -99]):
        q = alto == h
        j, ok = C.donde(lado, q, int(h))
        C.L.t[j] = (T[q][ok] if tono is None else tono)
    return M


def euler(Rm):
    """Grados (x, y, z) de una matriz Y·X·Z (el orden del taller y de Roblox)."""
    return (float(np.degrees(np.arcsin(np.clip(-Rm[1, 2], -1, 1)))), float(np.degrees(np.arctan2(Rm[0, 2], Rm[2, 2]))), float(np.degrees(np.arctan2(Rm[1, 0], Rm[1, 1]))))


class Esqueleto:
    """Las piezas se esculpen de molde; aquí cada una dice cuánto gira respecto a su padre en la postura de descanso
    (o `absoluto`: su giro en el mundo) y esto calcula dónde queda todo para `Modelo.pieza`.
    ancla: punto del molde del padre del que cuelga (si la pieza se esculpió en otro sitio, p. ej. en el origen)."""
    def __init__(self):
        self.h = {}

    def hueso(self, nombre, padre, art, L, num=1, giro=(0, 0, 0), absoluto=False, espejo=False, ancla=None, corre=(0, 0, 0), **extra):
        matar_brillo(L)
        self.h[nombre] = dict(padre=padre, art=np.array(art, float), L=L, num=num, giro=giro, absoluto=absoluto, espejo=espejo,
                              ancla=np.array(art if ancla is None else ancla, float), corre=np.array(corre, float), extra=extra)

    def resolver(self):
        for n, h in self.h.items():  # los padres siempre se declaran antes
            p = self.h.get(h["padre"])
            if p:
                h["P"] = p["P"] + p["G"] @ (h["ancla"] - p["art"]) + h["corre"]
                h["G"] = matriz(h["giro"]) if h["absoluto"] else p["G"] @ matriz(h["giro"])
            else:
                h["P"], h["G"] = h["ancla"] + h["corre"], matriz(h["giro"])
        return self

    def punto(self, nombre, p):
        """Dónde queda, ya en la postura, un punto del molde de esa pieza."""
        h = self.h[nombre]
        return h["P"] + h["G"] @ (np.array(p, float) - h["art"])

    def volcar(self, M):
        self.resolver()
        for n, h in self.h.items():
            g = euler(h["G"])
            M.pieza(n, h["padre"], tuple(h["P"]), h["L"], h["num"], h["espejo"], en=tuple(h["P"] - h["art"]), giro=tuple(0 if abs(a) < 1e-6 else a for a in g), **h["extra"])


def unit(v):
    v = np.array(v, float)
    return v / np.linalg.norm(v)


def hacia(d, rodar=0):
    """Giro (grados) que lleva el eje +Y de una pieza hacia la dirección d; rodar = vuelta sobre su propio eje."""
    d = unit(d)
    f, p = np.degrees(np.arccos(np.clip(d[1], -1, 1))), np.degrees(np.arctan2(d[0], d[2]))
    return euler(matriz((f, p, 0)) @ matriz((0, rodar, 0)))


def apunta(u, n=(0, 0, 1)):
    """Giro que lleva el eje +Y de una pieza hacia u y deja su plano (su eje Z) mirando lo más posible hacia n."""
    u, n = unit(u), np.array(n, float)
    n = unit(n - u * (n @ u))
    return euler(np.column_stack([np.cross(u, n), u, n]))


def caja_luz(L, x0, y0, z0, x1, y1, z1, a="espectro", b="espectroClaro", g=1):
    """Bloque de pura luz con las aristas más claras: así se le lee el volumen aunque no tenga sombras."""
    L.cj(x0, y0, z0, x1, y1, z1, a)
    o = L.o
    s = np.s_[x0 - o[0]:x1 - o[0], y0 - o[1]:y1 - o[1], z0 - o[2]:z1 - o[2]]
    n = L.m[s].shape
    q = [np.minimum(np.arange(k), k - 1 - np.arange(k)) < g for k in n]
    ex, ey, ez = q[0][:, None, None], q[1][None, :, None], q[2][None, None, :]
    L.m[s][(ex & ey) | (ex & ez) | (ey & ez)] = NUM[b]


def grietas(L, cajas, semilla, mats=("ascua",)):
    """Lienzo gemelo con grietas al rojo sobre la piel de L (se enciende en la fase 2)."""
    G = Lienzo(*L.m.shape, tuple(L.origen), semilla=semilla)
    r = np.random.default_rng(semilla)
    for caja, lados, n in cajas:
        C = L.ref(*caja)
        for lado in lados:
            w, h = C.tam(lado)
            T = C.hoja(lado)
            for _ in range(n):
                T |= C.grieta(lado, int(r.integers(2, w - 2)), int(r.integers(2, h - 2)), r.uniform(-1, 1), r.uniform(-1, 1), int(r.integers(10, 26)), int(r.integers(9999)), 0)
            C.brasa(lado, T, G, mats, semilla, sobre=DUROS)
    return G


# ───────────── piernas ─────────────
PX = 24          # centro de cada pierna
K, H = 52, 96    # altura (de molde) de la rodilla y de la cadera
D = H - 65       # cuánto subió la cadera respecto al primer boceto


def pie():
    L = Lz(-4, -2, -46, 52, 36, 32, semilla=71)
    L.cj(1, 0, -38, 47, 5, 24, "hierro", -2)                       # suela
    T = L.cj(3, 5, 0, 45, 21, 22)                                    # talón y tobillo
    L.bis(T, 2, "y")
    E2 = L.cj(3, 5, -14, 45, 19, 2)                                  # launas del empeine, bajando hacia la punta
    E1 = L.cj(3, 5, -26, 45, 15, -12)
    P = L.cj(2, 4, -38, 46, 12, -24, "oroViejo", -1)                 # puntera de oro
    L.bis(P, 2, "x")
    L.cj(2, 4, 20, 46, 11, 25, "oroViejo", -1)                       # talonera
    L.bl(PX, 20, 4, 15, 12, 15, "hierro", -1)
    for C in (E1, E2):
        w, h = C.tam("arriba")
        pinta(C, "arriba", rect(C.hoja("arriba"), 0, 0, w, h), mas=-1.6)   # las tapas miran al sol: un tono abajo para que no se quemen
        incrusta(C, "arriba", rect(C.hoja("arriba"), 0, h - 3, w, 3), tono=-1)   # filete de oro en el canto de cada launa
        remaches(C, "arriba", [(6, h - 8), (w - 8, h - 8)])
    for lado in ("der", "izq"):
        w, h = T.tam(lado)
        incrusta(T, lado, rect(T.hoja(lado), 0, h - 4, w, 3))
        T.grieta(lado, 6, 0, 0.3, 1, 12, 3)
    C = L.ref(2, 4, -38, 46, 12, -24)
    M = C.hoja("frente")
    rombo(M, 22, 4, 5, 2)
    pinta(C, "frente", M, "obsidiana", -2)
    pinta(C, "arriba", rect(C.hoja("arriba"), 0, 0, 44, 14), mas=-1.2)
    L.despostillar(P.c, 5, 3, 4)
    manchas(L.ref(3, 5, -38, 45, 21, 22), "arriba", 6, 8, 36, 36, "brasaRoca", 0.35, 5, tono=-2)   # tizne, no ceniza clara
    return L, (PX, 16, 3)


def espinilla():
    L = Lz(-2, 6, -38, 50, K + 22, 30, semilla=65)
    G = L.cj(5, 13, -18, 43, K - 2, 18)                              # greba
    L.bis(G, 2, "y")
    L.cj(8, 20, 18, 40, K - 6, 22)                                   # pantorrilla
    L.cj(13, 24, 22, 35, K - 12, 25, "hierro", -1)
    L.cj(9, 10, -14, 39, 16, 14, "hierro", -1)                       # tobillo
    L.bl(PX, K, 0, 15, 13, 15, "hierro", -1)                         # rodilla por dentro
    for k, (a, b) in enumerate(((16, 4), (12, 8), (8, 12))):         # rodillera: rombo escalonado con púa
        L.cj(PX - a, K + 1 - b, -24 - k * 2, PX + a, K + 1 + b, -17, "obsidiana" if k < 2 else "oroViejo")
    L.cj(PX - 4, K - 3, -33, PX + 4, K + 5, -28, "oroViejo", 1)
    L.cj(PX - 2, K - 1, -36, PX + 2, K + 3, -33, "oroViejo", 2)
    f = "frente"
    w, h = G.tam(f)
    M = rect(G.hoja(f), 12, 10, 14, h - 16)
    G.hundir(f, M, 1)
    pinta(G, f, M, "laca")
    incrusta(G, f, marco(G.hoja(f), 10, 8, 18, h - 12, 2))
    C = L.ref(PX - 16, K - 11, -26, PX + 16, K + 13, -17)
    incrusta(C, f, marco(C.hoja(f), 0, 8, 32, 8, 2) & (C.piel(f, np.ones((24, 32), bool)) > -99))
    for lado in ("der", "izq", "atras"):
        w, h = G.tam(lado)
        incrusta(G, lado, rect(G.hoja(lado), 0, 3, w, 3))
        incrusta(G, lado, rect(G.hoja(lado), 0, h - 5, w, 3))
        remaches(G, lado, [(u, 9) for u in range(5, w - 4, 9)])
        G.grieta(lado, w // 3, h - 1, 0.3, -1, 16, w)
    for lado in ("der", "izq"):                                      # galón de guerra en el costado
        w, h = G.tam(lado)
        Q = G.hoja(lado)
        for u in range(8, w - 8):
            a = 13 + abs(u - w // 2) // 2 * 2
            Q[a:a + 3, u] = True
        incrusta(G, lado, Q, "laca", 1)
    destello(G, "der", 6, 16, 10), destello(G, "izq", 20, 16, 10)
    L.despostillar(G.c, 6, 3, 5)
    return L, (PX, K, 0)


def muslo():
    L = Lz(0, K - 16, -26, 48, H + 20, 24, semilla=61)
    C = L.cj(6, K - 3, -17, 42, H + 1, 17, "hierro")
    L.bis(C, 2, "y")
    L.bl(PX, H, 0, 16, 14, 16, "hierro", -1)
    P = L.cj(9, K + 7, -21, 39, H - 10, -17)                         # quijote: placa de obsidiana al frente
    Q = L.cj(36, K + 7, -19, 45, H - 10, 12)                         # y su vuelta por fuera
    for lado in ("frente", "der", "izq", "atras"):
        w, h = C.tam(lado)
        for v in range(6, h - 2, 7):
            C.junta(lado, [(0, v), (w - 1, v)], -3, 1.4)
        remaches(C, lado, [(u, 3) for u in range(4, w - 3, 10)], "hierro")
    f = "frente"
    w, h = P.tam(f)
    incrusta(P, f, rect(P.hoja(f), 0, h - 3, w, 3))
    M = P.hoja(f)
    rombo(M, w // 2, h // 2 - 1, 7, 2)
    incrusta(P, f, M)
    remaches(P, f, [(3, 3), (w - 5, 3)])
    w, h = Q.tam("der")
    incrusta(Q, "der", rect(Q.hoja("der"), 0, h - 3, w, 3))
    pinta(Q, "der", rect(Q.hoja("der"), 6, 5, w - 12, h - 14), "laca")
    return L, (PX, H, 0)


# ───────────── cadera y faldón ─────────────
def cadera():
    L = Lz(-50, 32 + D, -40, 50, 96 + D, 36, semilla=41)
    L.cj(-34, 56 + D, -22, 34, 74 + D, 22, "hierro", -1)
    L.cj(-14, 46 + D, -18, 14, 58 + D, 18, "hierro", -2)
    Ci = L.cj(-40, 67 + D, -28, 40, 81 + D, 28)                      # cinturón
    L.bis(Ci, 2, "y")
    Cu = L.cj(-30, 42 + D, 22, 30, 70 + D, 28)                       # culera
    L.cj(-26, 36 + D, 23, 26, 44 + D, 27)
    for lado in ("frente", "der", "izq", "atras"):
        w, h = Ci.tam(lado)
        incrusta(Ci, lado, rect(Ci.hoja(lado), 0, 1, w, 2)), incrusta(Ci, lado, rect(Ci.hoja(lado), 0, h - 3, w, 2))
        remaches(Ci, lado, [(u, 6) for u in range(5, w - 4, 8)])
    pinta(Ci, "arriba", rect(Ci.hoja("arriba"), 0, 0, 80, 56), mas=-1.5)
    # hebilla: rombo de oro con una brasa
    x, y, z = L.gr()
    d = np.abs(x) + np.abs(y - 74 - D)
    L.forma((d < 14) & (z >= -32) & (z < -28), "oroViejo")
    L.forma((d < 9) & (z >= -34) & (z < -32), "oroViejo", 1)
    L.forma((d < 4) & (z >= -35) & (z < -33), "ascua")
    w, h = Cu.tam("atras")
    incrusta(Cu, "atras", rect(Cu.hoja("atras"), 0, h - 4, w, 3))
    Cu.junta("atras", [(0, 13), (w - 1, 13)], -3, 1.4)
    return L


def falda_frente():
    y0, y1 = K + 8, 76 + D
    L = Lz(-18, y0 - 6, -40, 18, y1 + 4, -26, semilla=43)
    x, y, z = L.gr()
    largo = y0 + np.minimum(12, (np.abs(x) // 3) * 3)                # punta en escalones
    L.forma((np.abs(x) < 13) & (y >= largo) & (y < y1) & (z >= -35) & (z < -30), "laca")
    C = L.ref(-13, y0, -35, 13, y1, -30)
    f = "frente"
    M = C.hoja(f)
    alto = C.piel(f, np.ones_like(M))
    S = alto > -99
    orilla = S & ~(corrido(S, 1) & corrido(S, -1) & corrido(S, 0, 1) & corrido(S, 0, -1) & corrido(S, 2) & corrido(S, -2) & corrido(S, 0, 2) & corrido(S, 0, -2))
    incrusta(C, f, orilla)
    for v in (9, 19, 29):                                            # galones de guerra
        G = C.hoja(f)
        for u in range(26):
            a = v + min(u, 25 - u) // 2 * 2
            G[a:a + 4, u] = True
        incrusta(C, f, G & S & ~orilla)
    return L, (0, 74 + D, -30)


def falda_lado():
    L = Lz(8, 30 + D, -40, 56, 82 + D, 26, semilla=45)
    A = L.cj(14, 55 + D, -34, 46, 76 + D, -27)                       # launa de arriba, por delante
    L.cj(40, 55 + D, -34, 47, 76 + D, 20)                            # y su vuelta por el costado
    B = L.cj(16, 44 + D, -32, 44, 59 + D, -27)
    L.cj(39, 44 + D, -32, 45, 59 + D, 17)
    for C, yb, zb, alto in ((A, 55 + D, -34, 21), (B, 44 + D, -32, 15)):
        R = L.ref(14, yb, zb, 47, yb + alto, 20)
        for lado in ("frente", "der"):
            w, h = R.tam(lado)
            incrusta(R, lado, rect(R.hoja(lado), 0, h - 4, w, 3))
            remaches(R, lado, [(u, h - 9) for u in range(4, w - 3, 9)])
        pinta(R, "arriba", rect(R.hoja("arriba"), 0, 0, 33, 54), mas=-1.5)
    A.grieta("frente", 8, 0, 0.4, 1, 14, 2)
    return L, (30, 74 + D, -24)


# ───────────── tronco: cintura, coraza, puertas del pecho y corazón ─────────────
def tronco():
    L = Lz(-66, 98, -48, 66, 166, 52, semilla=21)
    Vi = L.cj(-22, 103, -20, 22, 120, 22, "hierro", -1)              # cintura angosta: fuelle de hierro
    for y0 in (106, 112):                                            # launas del vientre
        L.cj(-25, y0, -23, 25, y0 + 4, 24)
    for k in range(4):                                               # coraza en V
        a, y0 = 30 + 5 * k, 119 + 6 * k
        L.cj(-a, y0, -28, a, y0 + 6, 30)
    Pa = L.cj(-50, 143, -28, 50, 152, 30)                            # pecho alto
    L.cj(-40, 124, 30, 40, 150, 36)                                  # joroba
    L.cj(-28, 131, 36, 28, 148, 40)
    Pc = L.cj(-44, 143, 36, 44, 150, 43, "oroViejo")                 # portacapa
    L.cj(-62, 137, -16, 62, 152, 18, "brasaRoca")                    # muñones de los hombros (brasa bajo las hombreras)
    for s in (1, -1):                                                # trapecios: tapan la brasa junto al cuello
        L.cj(min(s * 32, s * 58), 152, -18, max(s * 32, s * 58), 156, 20)
        L.cj(min(s * 32, s * 48), 156, -14, max(s * 32, s * 48), 159, 16, "oroViejo", -1)
    L.cj(-22, 152, -24, 22, 155, 16, "oroViejo")                     # gola baja: anillo del cuello
    L.cj(-14, 152, -22, 14, 160, 8, "brasaRoca", -1)                 # cuello de brasa
    L.p[...] = 1
    # pared de brasa detrás de las puertas
    x, y, z = L.gr()
    pared = (L.m > 0) & (z >= -28) & (z < -25) & (y >= 119) & (y < 143)
    L.m[pared] = NUM["brasaRoca"]
    L.t[pared] = -1
    cost = pared & (z < -27) & ((np.floor(y - 119) % 6) >= 4) & (np.abs(x) > 17)      # costillas: rendijas de luz
    L.m[cost] = NUM["ascua"]
    hoyo = (np.abs(x) < 17) & (y >= 122) & (y < 140) & (z >= -28) & (z < -22)
    L.m[hoyo] = AIRE
    borde = (np.abs(x) < 19) & (y >= 120) & (y < 142) & (z >= -28) & (z < -27) & (L.m > 0)
    L.m[borde] = NUM["brasaClara"]
    # puertas del pecho (piezas 2 y 3)
    for k in range(4):
        a, y0 = 30 + 5 * k, 119 + 6 * k
        L.cj(-a, y0, -36, a, y0 + 6, -28)
    L.cj(-10, 114, -36, 10, 119, -28)
    puerta = (z < -28) & (L.m > 0)
    ventana = (np.abs(x) < 16) & (y >= 122) & (y < 140)
    L.m[puerta & ventana & (z >= -33)] = AIRE
    reja = puerta & ventana & (z < -33)
    barras = (np.abs(x) < 1) | ((np.abs(x) >= 8) & (np.abs(x) < 10)) | ((y >= 130) & (y < 132))
    L.m[reja & ~barras] = AIRE
    L.m[reja & barras] = NUM["hierro"]
    L.t[reja & barras] = 1
    L.p[puerta & (x > 0)] = 2
    L.p[puerta & (x < 0)] = 3
    C = L.ref(-48, 114, -36, 48, 143, -28)
    f = "frente"
    S = C.piel(f, np.ones((29, 96), bool)) > -99
    v, u = np.mgrid[0:29, 0:96]
    X, Y = 47.5 - u, 142.5 - v
    # marco de oro de la ventana y filo de oro de la V
    incrusta(C, f, S & (np.abs(X) < 20) & (Y > 118) & ~((np.abs(X) < 16) & (Y > 122) & (Y < 140)))
    orilla = S & ~(corrido(S, 0, 3) & corrido(S, 0, -3) & corrido(S, 3))
    incrusta(C, f, orilla & (np.abs(X) > 20))
    panel = S & ~orilla & (np.abs(X) > 23) & (Y > 126) & (Y < 141) & corrido(S, 0, 6) & corrido(S, 0, -6) & corrido(S, 6)
    C.hundir(f, panel, 1)
    pinta(C, f, panel, "laca")
    # corazón: brasa en rombo (pieza 4)
    d = np.abs(x) + np.abs(y - 131) * 0.9
    cor = (d < 13) & (z >= -33) & (z < -24)
    L.m[cor] = NUM["ascua"]
    L.m[cor & (d < 7)] = NUM["brasaClara"]
    L.p[cor] = 4
    # pecho alto: banda con remaches
    w, h = Pa.tam(f)
    incrusta(Pa, f, rect(Pa.hoja(f), 0, h - 3, w, 2))
    remaches(Pa, f, [(u, 3) for u in range(6, w - 5, 11)])
    pinta(Pa, "arriba", rect(Pa.hoja("arriba"), 0, 0, 100, 58), mas=-1.5)
    # cintura
    for lado in ("frente", "der", "izq", "atras"):
        w, h = Vi.tam(lado)
        for uu in range(5, w - 2, 6):
            Vi.junta(lado, [(uu, 0), (uu, h - 1)], -3, 1.2)
    R = L.ref(-25, 106, -23, 25, 116, 24)
    for lado in ("frente", "der", "izq"):
        w, h = R.tam(lado)
        incrusta(R, lado, rect(R.hoja(lado), 0, 3, w, 1) | rect(R.hoja(lado), 0, 9, w, 1))
    # espalda
    B = L.ref(-50, 114, -28, 50, 152, 40)
    a = "atras"
    for u0 in (16, 58):
        M = rect(B.hoja(a), u0, 12, 26, 14)
        pinta(B, a, M, "laca")
        incrusta(B, a, marco(B.hoja(a), u0 - 2, 10, 30, 18, 2))
    w, h = Pc.tam(a)
    remaches(Pc, a, [(u, 3) for u in range(4, w - 3, 9)], "obsidiana")
    return L


# ───────────── cabeza: cráneo de brasa y yelmo en dos mitades ─────────────
def cabeza():
    L = Lz(-78, 132, -58, 78, 222, 22, semilla=31)
    Dm = L.cj(-28, 160, -42, 28, 184, 12)                            # bóveda alta, en escalones
    L.bis(Dm, 2, "y")
    L.cj(-24, 184, -38, 24, 189, 8)
    L.cj(-15, 189, -32, 15, 192, 4)
    Ca = L.cj(-26, 154, -46, 26, 160, -12)                           # careta: se cierra hacia la barbilla
    L.cj(-22, 148, -46, 22, 154, -30)
    L.cj(-16, 143, -46, 16, 148, -30)
    L.cj(-5, 145, -50, 5, 164, -46), L.cj(-3, 148, -53, 3, 160, -50)  # quilla del hocico
    L.cj(-27, 152, -12, 27, 160, 14)                                 # cubrenuca
    L.cj(-31, 150, -8, 31, 156, 17)
    # cuernos escalonados: salen de las sienes, abren y suben por encima de todo
    CUERNO = ((26, 62, 164, 182, -28, -8, "hierro", -2), (44, 64, 178, 198, -27, -9, "hierro", -1), (48, 66, 196, 211, -26, -10, "hierro", 0), (51, 65, 209, 218, -25, -11, "hierro", 1), (54, 63, 216, 222, -23, -13, "oroViejo", 0))
    for (x0, x1, y0, y1, z0, z1, mat, tn) in CUERNO:
        L.cj(x0, y0, z0, x1, y1, z1, mat, tn)
    L.cj(26, 160, -30, 32, 182, -6, "oroViejo")                      # casquillo del cuerno
    L.cj(43, 192, -28, 65, 196, -8, "oroViejo", -1)                  # anillo de oro a medio cuerno
    L.cj(56, 160, -29, 66, 166, -7, "oroViejo", -1)                  # y remate en el codo
    # cresta
    L.cj(0, 189, -21, 24, 193, -7, "oroViejo")                       # cimera atravesada: abanico de placas de laca
    for x0, h in ((0, 19), (5, 19), (14, 15)):
        L.cj(x0, 190, -18, x0 + (4 if x0 == 0 else 8), 192 + h, -10, "laca")
    L.cj(-4, 174, -46, 4, 198, -40, "oroViejo")                      # frontal
    espejar(L)
    x, y, z = L.gr()
    ax = np.abs(x)
    # cuerno izquierdo roto
    L.m[(x < -40) & (y > 203 - (x + 66) * 0.55) & (z < 99)] = AIRE
    # rendija: una sola, con la ceja bajando al centro (ceño)
    techo = 170 + 2 * np.minimum(3, ax // 6)
    raja = (ax < 23) & (y >= 166) & (y < techo) & (z < -36)
    ceja = (ax < 26) & (y >= techo) & (y < techo + 5) & (z >= -45) & (z < -40)
    L.m[ceja] = NUM["oroViejo"]
    L.t[ceja] = 0
    L.m[raja] = AIRE
    labio = (ax < 25) & (y >= 164) & (y < 166) & (z >= -43) & (z < -40)
    L.m[labio] = NUM["hierro"]
    L.t[labio] = 1
    hueco = (ax < 24) & (y >= 152) & (y < 184) & (z >= -38) & (z < 8)
    L.m[hueco] = AIRE
    # respiraderos al rojo en las mejillas
    resp = ((ax >= 8) & (ax < 10) | (ax >= 13) & (ax < 15) | (ax >= 18) & (ax < 20)) & (y >= 149) & (y < 158)
    L.m[resp & (z >= -46) & (z < -45) & (L.m > 0)] = AIRE
    L.m[resp & (z >= -45) & (z < -44) & (L.m > 0)] = NUM["ascua"]
    L.p[...] = np.where(x > 0, 2, 3)
    # pintura del yelmo
    for lado in ("der", "izq", "atras"):
        w, h = Dm.tam(lado)
        incrusta(Dm, lado, rect(Dm.hoja(lado), 0, h - 4, w, 3))
        remaches(Dm, lado, [(u, h - 8) for u in range(4, w - 3, 8)])
        Dm.grieta(lado, w // 2, 0, 0.4, 1, 12, w)
    w, h = Dm.tam("atras")
    M = rect(Dm.hoja("atras"), 6, 4, 19, 12) | rect(Dm.hoja("atras"), 31, 4, 19, 12)
    pinta(Dm, "atras", M, "laca")
    pinta(L.ref(-28, 160, -42, 28, 192, 12), "arriba", np.ones((54, 56), bool), mas=-1.2)
    f = "frente"
    w, h = Dm.tam(f)
    remaches(Dm, f, [(5, 3), (w - 7, 3), (14, 3), (w - 16, 3)])
    Dm.grieta(f, 42, 0, -0.3, 1, 10, 9)
    w, h = Ca.tam(f)
    Ca.junta(f, [(0, 5), (w - 1, 5)], -3, 1.3)
    for s in (1, -1):                                                # anillos de los cuernos
        for (x0, x1, y0, y1, z0, z1, mat, tn) in CUERNO[:4]:
            R = L.ref(min(s * x0, s * x1), y0, z0, max(s * x0, s * x1), y1, z1)
            for lado in ("frente", "atras", "der", "izq"):
                w, h = R.tam(lado)
                for v in range(4, h - 1, 5):
                    R.junta(lado, [(0, v), (w - 1, v)], -2.5, 1.2)
    L.despostillar(Dm.c, 4, 3, 2)
    # cráneo (pieza 1): carbón al rojo, con las cuencas y los dientes de brasa
    cr = (ax < 20) & (y >= 154) & (y < 182) & (z >= -36) & (z < 6)
    L.m[cr] = NUM["brasaRoca"]
    L.t[cr] = -1.6
    L.t[cr & (y < 162) & (ax < 12)] = -2.2
    cuenca = (ax < 20) & (y >= 164) & (y < 169 + np.maximum(0, ax - 3) * 0.5) & (z >= -38) & (z < -36)
    L.m[cuenca] = NUM["ascua"]
    dientes = (ax < 16) & ((np.floor(ax) % 5) < 3) & (y >= 155) & (y < 161) & (z >= -37) & (z < -36)
    L.m[dientes] = NUM["ascua"]
    L.p[cr | cuenca | dientes] = 1
    junto = cr.copy()
    for e in range(3):
        junto |= correr(cr, e, 1) | correr(cr, e, -1)
    L.nada = hueco & ~junto & ~cuenca & ~dientes
    return L


def mirada():
    L = Lz(-18, 162, -42, 18, 176, -36, semilla=33)
    for s in (1, -1):
        L.cj(min(s * 7, s * 15), 167, -39, max(s * 7, s * 15), 171, -38, "brasaClara")
    return L


# ───────────── hombrera: cabeza de león ─────────────
HX = 78


def hombrera():
    L = Lz(38, 96, -58, 118, 174, 36, semilla=51)
    c = lambda x0, y0, z0, x1, y1, z1, *a: L.cj(x0 + 4, y0 - 8, z0, x1 + 4, y1 - 8, z1, *a)
    M0 = c(46, 116, -22, 102, 146, 28)
    T1 = c(48, 146, -20, 100, 158, 26, "laca")
    T2 = c(54, 158, -14, 94, 166, 20, "laca")
    for x0 in (56, 70, 84):
        c(x0, 166, -8, x0 + 8, 172, 14, "oroViejo", -1)
    c(44, 112, -30, 104, 168, -22)                                   # melena
    c(52, 118, -36, 96, 162, -30, "oroViejo")                        # cara
    Ho = c(62, 122, -48, 86, 144, -36, "oroViejo")                   # hocico
    c(66, 138, -50, 82, 146, -44, "obsidiana", -2)                   # nariz
    c(52, 150, -39, 96, 156, -36, "oroViejo", 1)                     # ceño
    for s in (-1, 1):
        c(74 + s * 14 - 4, 146, -37, 74 + s * 14 + 4, 150, -36, "ascua")
        c(74 + s * 9 - 2, 117, -47, 74 + s * 9 + 2, 122, -44, "ceniza", 2)   # colmillos
    Ho.junta("frente", [(2, 15), (21, 15)], -3, 1.2)                 # boca
    for lado in ("der", "atras", "izq"):                             # filete y remaches en el bloque del hombro
        w, h = M0.tam(lado)
        incrusta(M0, lado, rect(M0.hoja(lado), 0, h - 5, w, 3))
        remaches(M0, lado, [(u, h - 10) for u in range(5, w - 4, 9)])
        M0.grieta(lado, w // 3, 0, 0.3, 1, 14, w)
    w, h = M0.tam("der")
    Q = M0.hoja("der")
    rombo(Q, w // 2, 11, 7, 2)
    incrusta(M0, "der", Q, "laca", 1)
    for T in (T1, T2):
        w, h = T.tam("arriba")
        pinta(T, "arriba", rect(T.hoja("arriba"), 0, 0, w, h), mas=-1.3)
    return L, (HX - 6, 132, 0)


# ───────────── brazos ─────────────
BX = 66
EY = 44   # altura (de molde) del centro del puño: por ahí pasa la empuñadura


def brazo():
    L = Lz(42, 90, -26, 94, 168, 26, semilla=81)
    C = L.cj(50, 104, -16, 82, 148, 16, "hierro")
    L.bis(C, 2, "y")
    L.bl(BX, 146, 0, 16, 12, 16, "brasaRoca", -1)
    L.bl(BX, 106, 0, 15, 13, 15, "hierro", -1)
    P = L.cj(78, 110, -13, 87, 138, 13)                              # guardabrazo por fuera
    for lado in ("frente", "der", "izq", "atras"):
        w, h = C.tam(lado)
        for v in (12, 22, 32):
            C.junta(lado, [(0, v), (w - 1, v)], -3, 1.4)
    w, h = P.tam("der")
    incrusta(P, "der", marco(P.hoja("der"), 0, 0, w, h, 2))
    pinta(P, "der", rect(P.hoja("der"), 5, 5, w - 10, h - 10), "laca")
    return L, (BX - 2, 144, 0)


def antebrazo():
    L = Lz(36, 50, -30, 96, 124, 30, semilla=83)
    A = L.cj(49, 84, -17, 83, 106, 17)
    B = L.cj(45, 60, -21, 87, 88, 21)                                # el guantelete se abre hacia la mano
    L.bis(B, 2, "y")
    L.cj(47, 58, -19, 85, 62, 19, "hierro", -1)
    L.bl(BX, 106, 0, 14, 12, 14, "hierro", -1)
    for k, (a, b) in enumerate(((13, 5), (9, 9), (5, 13))):          # codera
        L.cj(BX - a, 106 - b, 17, BX + a, 106 + b, 22 + k * 2, "obsidiana" if k < 2 else "oroViejo")
    for lado in ("frente", "der", "izq", "atras"):
        w, h = B.tam(lado)
        incrusta(B, lado, rect(B.hoja(lado), 0, 2, w, 3)), incrusta(B, lado, rect(B.hoja(lado), 0, h - 5, w, 3))
        remaches(B, lado, [(u, h - 10) for u in range(5, w - 4, 8)])
        pinta(B, lado, rect(B.hoja(lado), 0, 6, w, 2), mas=-1.0)
    for lado in ("der", "frente"):
        w, h = B.tam(lado)
        M = rect(B.hoja(lado), 10, 8, w - 20, 10)
        B.hundir(lado, M, 1)
        pinta(B, lado, M, "laca")
    w, h = A.tam("der")
    A.junta("der", [(0, 8), (w - 1, 8)], -3, 1.3), A.junta("frente", [(0, 8), (33, 8)], -3, 1.3)
    destello(A, "der", 6, 10, 8)
    return L, (BX, 106, 0)


def mano():
    """Puño cerrado alrededor de una barra que corre de adelante a atrás (la empuñadura o el asa del escudo)."""
    L = Lz(40, 22, -30, 94, 74, 30, semilla=85)
    L.bl(BX, 62, 0, 13, 10, 13, "hierro", -1)                        # muñeca
    L.cj(56, 36, -17, 78, 52, 17, "hierro", -2)                      # hueco de la palma, en sombra
    L.cj(50, 50, -18, 84, 60, 18)                                    # base de la palma
    B = L.cj(74, 30, -20, 88, 58, 20)                                # dorso con su placa
    L.bis(B, 2, "y")
    for i in range(4):                                               # cuatro dedos que abrazan la barra
        z0 = -19 + i * 10
        L.cj(52, 28, z0, 84, 38, z0 + 8)
        L.cj(45, 30, z0, 56, 52 - (i == 3) * 3, z0 + 8)
        L.cj(80, 26, z0, 90, 35, z0 + 8, "oroViejo")                 # nudillo de oro
        L.cj(45, 44 - (i == 3) * 3, z0, 49, 50 - (i == 3) * 3, z0 + 8, "hierro", 1)   # uña
    L.cj(48, 46, -27, 68, 57, -18)                                   # pulgar
    L.cj(46, 40, -27, 55, 50, -19)
    w, h = B.tam("der")
    incrusta(B, "der", marco(B.hoja("der"), 2, 2, w - 4, h - 8, 2))
    M = B.hoja("der")
    rombo(M, w // 2, h // 2 - 2, 6, 2)
    incrusta(B, "der", M, "laca", 1)
    return L, (BX, 62, 0)


# ───────────── espada y escudo ─────────────
B0 = EY + 31     # donde nace la hoja
LARGO = 150      # largo de la hoja (5 tramos de 30)


def perfil(t):
    """Medio ancho de la hoja a la altura t."""
    return 16 - np.maximum(0, t - 112) * 0.42


RUNAS = [
    lambda M: rect(rombo(M, 8, 10, 8, 2), 7, 9, 3, 3),
    lambda M: espiral(M, 1, 3, 15, 3),
    lambda M: pegar(M, letras("#.............#\n##...........##\n###.........###\n.###.......###.\n..###.....###..\n...###...###...\n....###.###....\n.....#####.....\n......###......\n.......#......."), 1, 1) | pegar(M, letras("###.........###\n.###.......###.\n..###.....###..\n...###...###...\n....###.###....\n.....#####.....\n......###......\n.......#......."), 1, 12),
    lambda M: cuadros(M, 1, 3, 15, 3),
    lambda M: rect(rect(rect(M, 4, 2, 9, 4), 5, 8, 7, 4), 7, 14, 3, 3),      # tres tramos que se angostan hacia la punta (sin cruzarse nunca)
]


def espada():
    """De pie, con la hoja hacia arriba y el plano mirando al frente. Se parte en empuñadura + 5 tramos de corte sesgado."""
    L = Lz(BX - 44, EY - 44, -10, BX + 44, EY + 186, 10, semilla=91)
    g0, g1 = EY - 22, EY + 22
    L.cj(BX - 8, g0 - 13, -7, BX + 8, g0, 7, "oroViejo")              # pomo
    L.cj(BX - 5, g0 - 18, -5, BX + 5, g0 - 13, 5, "oroViejo", 1)
    L.cj(BX - 4, g0, -4, BX + 4, g1, 4, "laca", -1)                    # puño de dos manos
    for yb in range(g0 + 3, g1 - 2, 8):
        L.cj(BX - 5, yb, -5, BX + 5, yb + 3, 5, "hierro", -1)
    Gu = L.cj(BX - 34, g1, -6, BX + 34, g1 + 9, 6, "oroViejo")        # guarda
    for s in (1, -1):
        L.cj(BX + min(s * 27, s * 38), g1 - 7, -6, BX + max(s * 27, s * 38), g1 + 13, 6, "oroViejo")
        L.cj(BX + min(s * 31, s * 38), g1 - 12, -5, BX + max(s * 31, s * 38), g1 - 7, 5, "oroViejo", -1)
    L.cj(BX - 11, g1 - 4, -8, BX + 11, g1 + 15, 8, "oroViejo", 1)
    x, y, z = L.gr()
    dx = x - BX
    gema = (np.abs(dx) + np.abs(y - g1 - 5) < 7) & ((z < -7) | (z >= 7))
    L.m[gema] = NUM["ascua"]
    t = y - B0
    medio = perfil(t)
    hoja_ = (t >= 0) & (t < LARGO) & (np.abs(dx) < medio) & (np.abs(z) < 3)
    L.m[hoja_] = NUM["hierro"]
    L.t[hoja_] = 1
    nucleo = hoja_ & (np.abs(dx) < medio - 4)
    L.m[nucleo] = NUM["obsidiana"]
    L.t[nucleo] = 0
    L.t[nucleo & (np.abs(dx) < medio - 5) & (np.abs(dx) >= medio - 6)] = -2      # canal junto al filo
    oro = hoja_ & (t < 9)
    L.m[oro & (np.abs(dx) < medio - 2)] = NUM["oroViejo"]
    # mellas
    for s, t0, hondo, alto in ((1, 22, 5, 5), (-1, 14, 3, 3), (-1, 47, 6, 6), (1, 68, 4, 4), (1, 79, 6, 5), (-1, 101, 5, 5), (1, 124, 4, 4), (-1, 131, 3, 3)):
        q = hoja_ & (np.abs(t - t0) < alto) & (s * dx > medio - hondo * (1 - np.floor(np.abs(t - t0)) / alto))
        L.m[q] = AIRE
        hoja_ = hoja_ & ~q
    # runas de brasa, una por tramo, en las dos caras
    R = np.zeros(L.m.shape[:2], bool)
    for k, f in enumerate(RUNAS):
        M = f(hoja(17, 21))[::-1].T                                   # [x][y], y hacia arriba
        if k == 4:
            M = M[3:14]
        tc = 30 * k + (17 if k < 4 else 6)
        x0, y0 = BX - M.shape[0] // 2 - L.o[0], B0 + tc - 10 - L.o[1]
        R[x0:x0 + M.shape[0], y0:y0 + M.shape[1]] |= M
    runa = R[:, :, None] & hoja_ & ((z < -2) | (z >= 2)) & (L.m == NUM["obsidiana"])
    L.m[runa] = NUM["ascua"]
    L.p[...] = 1
    tramo = np.clip(np.floor((t + dx * 0.3) / 30), 0, 4).astype(int)
    L.p[hoja_] = (2 + tramo + np.zeros(L.m.shape, int))[hoja_]
    w, h = Gu.tam("frente")
    remaches(Gu, "frente", [(4, 3), (w - 6, 3), (14, 3), (w - 16, 3)], "obsidiana"), remaches(Gu, "atras", [(4, 3), (w - 6, 3), (14, 3), (w - 16, 3)], "obsidiana")
    return L, (BX, EY, 0)


def fuego():
    """Fuego de la espada látigo (fase 2): un eslabón de llama bajo cada tramo y lenguas en los filos."""
    L = Lz(BX - 44, EY - 44, -10, BX + 44, EY + 186, 10, semilla=93)
    x, y, z = L.gr()
    dx = x - BX
    t = y - B0
    medio = perfil(t)
    r = np.random.default_rng(12)
    largos = r.integers(0, 5, (2, 40)) * 2
    L.p[...] = 0
    for k in range(5):
        ts = t + dx * 0.3 - 30 * k                                    # altura dentro del tramo, siguiendo el corte sesgado
        esl = (ts >= -15) & (ts < 3)
        q = esl & (np.abs(dx) < 11 - 3 * (np.floor(ts / 5) % 2)) & (np.abs(z) < 3)
        L.m[q] = NUM["ascua"]
        L.m[q & (np.abs(dx) < 5) & (np.abs(z) < 4)] = NUM["brasaClara"]
        L.p[q] = 2 + k
        for i, s in enumerate((1, -1)):
            ln = largos[i][np.clip(np.floor(t / 4).astype(int), 0, 39)]
            q = (ts >= 3) & (ts < 30) & (t < LARGO + 4) & (s * dx >= medio) & (s * dx < medio + ln) & (np.abs(z) < 2)
            L.m[q] = NUM["ascua"]
            L.p[q] = 2 + k
    L.p[L.m == 0] = 1
    return L


def escudo(yg):
    """Escudo torre con la esquina rota. Frente en z = 0; yg = altura del asa (la mano manda)."""
    W2, A = 36, 124
    L = Lz(-W2 - 6, -4, -6, W2 + 6, A + 6, 36, semilla=95)
    C = L.cj(-W2, 0, 0, W2, A, 7)
    f = "frente"
    w, h = C.tam(f)
    pinta(C, f, rect(C.hoja(f), 6, 6, w - 12, h - 12), "laca")
    for v in (40, 64, 88):                                           # galones de guerra
        G = C.hoja(f)
        for u in range(10, w - 10):
            a = v + min(u - 10, w - 11 - u) // 2 * 2 - 14
            G[a:a + 7, u] = True
        incrusta(C, f, G)
    C.alzar(f, marco(C.hoja(f), 0, 0, w, h, 6), 2, "oroViejo")
    M = C.hoja(f)                                                    # umbo: rombo de oro con ojo de obsidiana
    v, u = np.mgrid[0:h, 0:w]
    d = np.abs(u - w / 2 + .5) + np.abs(v - 24)
    C.alzar(f, d < 13, 2, "oroViejo"), C.alzar(f, d < 9, 3, "oroViejo", 1), C.alzar(f, d < 5, 4, "obsidiana", -1)
    R = L.ref(-W2, 0, -2, W2, A, 7)
    remaches(R, f, [(2, vv) for vv in range(10, h - 6, 14)] + [(w - 4, vv) for vv in range(10, h - 6, 14)] + [(uu, 2) for uu in range(12, w - 8, 12)] + [(uu, h - 4) for uu in range(12, w - 8, 12)], "obsidiana")
    C.grieta(f, 50, 30, -0.5, 1, 40, 4), C.grieta(f, 18, 70, 0.6, 1, 34, 7), C.grieta(f, 40, 100, -1, 0.4, 20, 2)
    # espalda: travesaños de hierro y asa
    for x0 in (-24, 18):
        L.cj(x0, 6, 7, x0 + 6, A - 6, 10, "hierro", -1)
    for y0 in (20, A - 30):
        L.cj(-W2 + 3, y0, 7, W2 - 3, y0 + 5, 10, "hierro", -1)
    for x0 in (-19, 15):
        L.cj(x0, yg - 6, 7, x0 + 4, yg + 6, 34, "hierro")
    L.cj(-19, yg - 3, 28, 19, yg + 3, 33, "hierro", 1)
    # esquina rota y mordidas
    x, y, z = L.gr(3)
    L.forma(((W2 - x) + (A - y) * 0.85 < 30) & (z < 12), None)
    L.forma((np.abs(x + 22) + np.abs(y) * 1.2 < 9) & (z < 12), None)
    L.despostillar(C.c, 9, 4, 3)
    return L, (0, yg, 30.5)


# ───────────── capa ─────────────
def tira(n, largo, semilla):
    L = Lz(-10, -largo - 2, -3, 10, 2, 3, semilla=semilla)
    x, y, z = L.gr()
    fin = -largo + escalones(20, 4, 6, semilla, 3)[np.clip((x + 10).astype(int), 0, 19)] + 6
    tela = (np.abs(x) < 8) & (y < 0) & (y >= fin) & (np.abs(z) < 1.5)
    L.forma(tela, "tela")
    r = np.random.default_rng(semilla)
    for _ in range(2):                                               # rasgones
        cx, cy = int(r.integers(-5, 5)), int(r.integers(-largo + 14, -30))
        L.forma(tela & (np.abs(x - cx) < 1.5) & (np.abs(y - cy) < r.integers(3, 7)), None)
    quemado = (L.m > 0) & (y < fin + 10)
    L.t[(L.m > 0) & (y < -largo * 0.55)] = -1
    L.t[quemado] = -2.5
    L.m[(L.m > 0) & (y >= -7) & (y < -3)] = NUM["oroViejo"]            # galón de oro arriba
    L.m[(L.m > 0) & (y < fin + 3) & (r.random(L.m.shape) < 0.5)] = NUM["brasaRoca"]   # orilla que todavía arde
    return L


# ───────────── fase 2: brazos espectrales ─────────────
def fantasma_brazo():
    L = Lz(-16, -14, -16, 16, 80, 16, semilla=101)
    caja_luz(L, -12, -12, -12, 12, 12, 12, g=2)
    caja_luz(L, -8, 17, -8, 8, 42, 8, g=2)
    caja_luz(L, -9, 46, -9, 9, 68, 9, g=2)
    return L, (0, 0, 0)


def fantasma_ante():
    L = Lz(-16, -10, -18, 16, 90, 18, semilla=102)
    caja_luz(L, -7, -7, -7, 7, 7, 7, g=2)
    caja_luz(L, -8, 11, -8, 8, 34, 8, g=2)
    caja_luz(L, -11, 38, -11, 11, 58, 11, g=2)
    caja_luz(L, -9, 62, -13, 9, 82, 13, g=2)
    return L, (0, 0, 0)


def fantasma_espada():
    L = Lz(-28, -26, -6, 28, 176, 6, semilla=103)
    L.cj(-3, -24, -3, 3, 16, 3, "espectroClaro")
    caja_luz(L, -25, 16, -4, 25, 24, 4, g=2)
    x, y, z = L.gr(2)
    t = y - 24
    medio = np.where(t < 100, 15, 15 - np.floor((t - 100) / 8) * 2.5)
    h = (t >= 0) & (t < 146) & (np.abs(x) < medio) & (np.abs(z) < 3)
    L.m[h] = NUM["espectro"]
    L.m[h & (np.abs(x) < medio - 5)] = NUM["espectroClaro"]
    L.m[h & (np.abs(x) < 3) & (t < 84)] = NUM["espectro"]
    return L, (0, 0, 0)


# ───────────── efecto: picos de obsidiana ─────────────
def pico():
    """Astillas de vidrio volcánico: cristales inclinados de punta sesgada, con grietas al rojo que les suben desde el piso. (Escalonadas
    hacia la punta parecían pinitos.)"""
    L = Lz(-32, 0, -32, 32, 90, 32, semilla=97)
    x, y, z = L.gr()
    X, Y, W = np.broadcast_arrays(*(np.floor(v / 3) * 3 + 1 for v in (x, y, z)))     # cubitos de 3 celdas
    vena = np.zeros(L.m.shape, bool)
    # centro, alto, medio ancho, cuánto se inclina y hacia dónde baja el corte de su punta
    for n, (cx, cz, h, r, lx, lz, px, pz) in enumerate(((0, 0, 86, 10, 0.08, -0.06, 1, 0.3), (-14, 7, 56, 8, -0.26, 0.12, -1, 0.3), (14, -7, 46, 7.5, 0.28, -0.16, 0.3, -1),
                                                        (4, 16, 34, 7, 0.08, 0.34, 0.4, 1), (-8, -15, 29, 6.5, -0.16, -0.36, -0.6, -0.8))):
        u, w = X - cx - lx * Y, W - cz - lz * Y
        a = r * (1 - 0.22 * Y / h)
        corte = h - 1.9 * np.maximum(0, u * px + w * pz + r * 0.75)
        T = (np.abs(u) < a) & (np.abs(w) < a) & (np.abs(u) + np.abs(w) < a * 1.6) & (Y < corte)
        L.forma(T, "obsidiana")
        cara = np.where(np.abs(u) > np.abs(w), np.sign(u) * 1.0, np.sign(w) * 1.0)
        L.t[T] = np.where(cara[T] > 0, 0.6, -0.8) + 1.4 * (Y[T] / h) - 0.6
        L.t[T & (corte - Y < 5)] = 2.6                                # el corte pulido y su filo, claros
        L.t[T & (np.abs(u) + np.abs(w) > a * 1.6 - 3.2) & (corte - Y >= 5)] += 1.4      # aristas
        zig = np.round(1.2 * np.sin(Y * 0.17 + n * 1.7))              # una grieta de un cubito, en zigzag, por cada cara
        U, Q = np.round(u / 3), np.round(w / 3)
        sube = Y < h * (0.62 if n == 0 else 0.4)
        vena |= T & sube & (np.where(np.abs(u) > np.abs(w), Q, U) == zig)
        if n == 0:                                                    # la grande se abre en una rama
            vena |= T & (Y > h * 0.2) & (Y < h * 0.36) & (np.where(np.abs(u) > np.abs(w), Q, U) == zig + np.round((Y - h * 0.2) * 0.22))
    s = L.m > 0
    borde = s & ~(correr(s, 0, 1) & correr(s, 0, -1) & correr(s, 2, 1) & correr(s, 2, -1))
    L.m[s & (y < 3) & ~vena] = NUM["brasaRoca"]
    L.m[vena & borde] = NUM["ascua"]
    return L, (0, 0, 0)


def hacer(carpeta):
    M = Modelo("JefeGuerra", E)
    S = Esqueleto()
    S.hueso("Cadera", "", (0, 72 + D, 0), cadera())
    T = tronco()
    S.hueso("Torso", "Cadera", (0, 104, 2), T, 1, giro=(-11, 0, 0), ancla=(0, 104 + H - 90, 2))
    S.hueso("PetoD", "Torso", (48, 131, -30), T, 2)
    S.hueso("PetoI", "Torso", (-48, 131, -30), T, 3)
    S.hueso("Corazon", "Torso", (0, 131, -28), T, 4)
    K_ = cabeza()
    S.hueso("Cabeza", "Torso", (0, 152, -8), K_, 1, giro=(7, 0, 0))
    S.hueso("YelmoD", "Cabeza", (26, 170, -14), K_, 2)
    S.hueso("YelmoI", "Cabeza", (-26, 170, -14), K_, 3)
    S.hueso("Mirada", "Cabeza", (0, 169, -38), mirada())
    Hm, a = hombrera()
    S.hueso("HombreraD", "Torso", a, Hm, giro=(0, -16, -9))
    S.hueso("HombreraI", "Torso", (-a[0], a[1], a[2]), Hm, giro=(0, 16, 9), espejo=True)
    Br, ab = brazo()
    An, aa = antebrazo()
    Ma, am = mano()
    # brazo derecho: el antebrazo sale al frente y el puño sostiene la espada de pie, como estandarte
    S.hueso("BrazoD", "Torso", ab, Br, giro=(18, 0, 38), ancla=(ab[0], ab[1] - 2, ab[2]))
    S.hueso("AntebrazoD", "BrazoD", aa, An, giro=hacia(-unit((0.42, -0.60, -0.68))), absoluto=True)
    u = unit((0.17, 1, -0.05))                                       # hacia dónde apunta la hoja
    n = np.array((0, 0, 1.0))
    n = unit(n - u * (n @ u))                                        # hacia dónde mira su plano (atrás)
    Rs = np.column_stack([np.cross(u, n), u, n])
    S.hueso("ManoD", "AntebrazoD", am, Ma, giro=euler(Rs @ matriz((90, 0, 0))), absoluto=True)
    # brazo izquierdo: apoya el puño en el asa del escudo plantado
    ye = 14                                                          # cuánto se abre el escudo hacia fuera
    S.hueso("BrazoI", "Torso", (-ab[0], ab[1], ab[2]), Br, giro=(30, 0, -14), espejo=True, ancla=(-ab[0], ab[1] - 2, ab[2]))
    S.hueso("AntebrazoI", "BrazoI", (-aa[0], aa[1], aa[2]), An, giro=hacia(-unit((-0.22, -0.60, -0.77))), absoluto=True, espejo=True)
    S.hueso("ManoI", "AntebrazoI", (-am[0], am[1], am[2]), Ma, giro=(0, ye - 90, 0), absoluto=True, espejo=True)
    Es, ae = espada()
    S.hueso("Espada", "ManoD", ae, Es, 1, giro=(-90, 0, 0), ancla=(BX, EY, 0))
    Fu = fuego()
    for k in range(5):
        S.hueso(f"Filo{k + 1}", "Espada" if k == 0 else f"Filo{k}", (BX, B0 + 30 * k, 0), Es, 2 + k)
        S.hueso(f"Fuego{k + 1}", f"Filo{k + 1}", (BX, B0 + 30 * k, 0), Fu, 2 + k, fase=2)
    S.resolver()
    yg = int(round(S.punto("ManoI", (-BX, EY, 0))[1]))
    Ec, ac = escudo(yg)
    S.hueso("Escudo", "ManoI", ac, Ec, giro=(0, ye, 0), absoluto=True, ancla=(-BX, EY, 0), fase=1)
    Mu, amu = muslo()
    Ep, aes = espinilla()
    Pi, api = pie()
    for q, s in (("D", 1), ("I", -1)):
        e = s < 0
        S.hueso(f"Muslo{q}", "Cadera", (s * amu[0], amu[1], amu[2]), Mu, giro=(0, 0, 7 * s), espejo=e)
        S.hueso(f"Espinilla{q}", f"Muslo{q}", (s * aes[0], aes[1], aes[2]), Ep, giro=(0, 0, -7 * s), espejo=e)
        S.hueso(f"Pie{q}", f"Espinilla{q}", (s * api[0], api[1], api[2]), Pi, giro=(0, -10 * s, 0), absoluto=True, espejo=e)
    Ff, af = falda_frente()
    S.hueso("FaldaF", "Cadera", af, Ff)
    Fl, al = falda_lado()
    S.hueso("FaldaD", "Cadera", al, Fl)
    S.hueso("FaldaI", "Cadera", (-al[0], al[1], al[2]), Fl, espejo=True)
    for k in range(5):
        S.hueso(f"Capa{k + 1}", "Torso", (0, 0, 0), tira(k, 104 + 8 * (k % 2), 200 + k), ancla=(-36 + 18 * k, 145, 44), giro=(-9, 0, (k - 2) * 3), absoluto=True)
    # fase 2: grietas al rojo, brazos espectrales
    S.hueso("BrasaTorso", "Torso", (0, 104, 2), grietas(T, [((-50, 114, -28, 50, 152, 40), ("atras", "der", "izq"), 5), ((-50, 143, -28, 50, 152, 30), ("frente", "arriba"), 3)], 7, ("ascua", "ascua", "brasaClara")), 1, fase=2)
    Ga = grietas(An, [((45, 60, -21, 87, 88, 21), ("frente", "der", "atras"), 3), ((49, 84, -17, 83, 106, 17), ("der", "frente"), 2)], 8)
    Ge = grietas(Ep, [((5, 13, -18, 43, K - 2, 18), ("frente", "der", "izq", "atras"), 3)], 9)
    for q, s in (("D", 1), ("I", -1)):
        S.hueso(f"BrasaAnte{q}", f"Antebrazo{q}", (s * aa[0], aa[1], aa[2]), Ga, espejo=s < 0, fase=2)
        S.hueso(f"BrasaEspinilla{q}", f"Espinilla{q}", (s * aes[0], aes[1], aes[2]), Ge, espejo=s < 0, fase=2)
    Fb, Fa, Fe = fantasma_brazo()[0], fantasma_ante()[0], fantasma_espada()[0]
    for q, s in (("D", 1), ("I", -1)):
        e = s < 0
        # salen de la espalda, abren sobre las hombreras y cruzan sus espadas por encima del yelmo
        S.hueso(f"FantasmaBrazo{q}", "Torso", (0, 0, 0), Fb, ancla=(s * 40, 142, 40), giro=hacia((s * 0.82, 0.36, 0.44)), absoluto=True, espejo=e, fase=2)
        S.hueso(f"FantasmaAnte{q}", f"FantasmaBrazo{q}", (0, 0, 0), Fa, ancla=(0, 76, 0), giro=hacia((s * 0.10, 0.50, -0.86)), absoluto=True, espejo=e, fase=2)
        S.hueso(f"FantasmaEspada{q}", f"FantasmaAnte{q}", (0, 0, 0), Fe, ancla=(0, 72, 0), giro=apunta((-s * 0.70, 0.71, 0.03 + 0.05 * s)), absoluto=True, espejo=e, fase=2)
    Pk, ap = pico()
    S.hueso("Pico", "", ap, Pk, efecto=True)
    S.volcar(M)
    ficha = M.exportar(carpeta)
    # datos de la postura para las fotos y para el juego (en studs)
    h = S.h
    datos = dict(filo_eje=[float(v) for v in h["Espada"]["G"] @ (0, 1, 0)], filo_plano=[float(v) for v in h["Espada"]["G"] @ (0, 0, 1)], filo_ancho=[float(v) for v in h["Espada"]["G"] @ (1, 0, 0)],
                 puno=[float(v) / E for v in S.punto("ManoD", (BX, EY, 0))], punta=[float(v) / E for v in S.punto("Espada", (BX, B0 + LARGO, 0))],
                 asa=[float(v) / E for v in S.punto("ManoI", (-BX, EY, 0))], antebrazo=[float(v) for v in h["AntebrazoD"]["G"] @ (0, -1, 0)], tramo=30 / E, altura_asa=yg / E)
    (Path(carpeta) / "JefeGuerra_datos.json").write_text(json.dumps(datos, indent=1))
    return resumen(ficha)


def resumen(ficha):
    por = {z["nombre"]: z["triangulos"] for z in ficha["piezas"]}
    fuera = ("Espada", "Filo", "Fuego", "Fantasma", "Pico")
    alto = max(z["centro"][1] + z["tam"][1] / 2 for z in ficha["piezas"] if not z["nombre"].startswith(fuera))
    yelmo = max(z["centro"][1] + z["tam"][1] / 2 for z in ficha["piezas"] if z["nombre"] == "Cabeza")
    print("mallas", len(ficha["piezas"]), "triángulos", ficha["triangulos"], "alto con cuernos", round(alto, 2), "studs; cráneo", round(yelmo, 2), "; máx por pieza", max(por.values()))
    print("  ".join(f"{n}:{t}" for n, t in sorted(por.items(), key=lambda q: -q[1])[:24]))
    return ficha


if __name__ == "__main__":
    hacer(sys.argv[1] if len(sys.argv) > 1 else "sal")
