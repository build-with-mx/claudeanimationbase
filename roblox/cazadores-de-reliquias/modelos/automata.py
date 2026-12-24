"""El Autómata en Ruinas: caldera barrigona de bronce con yugo de piedra, cabeza de dintel con un solo ojo ámbar que corre por su visera,
horno con el corazón encendido detrás de rejas, brazo de martillo de pistón y un muñón del que salen vigas.
Fase 2 (piezas con fase=2): ojo rojo, costuras al rojo, llamaradas y un brazo de chatarra que flota unido por rayos ámbar.
Medidas: techo de la cabeza a 181 cubitos (22.6 studs), nido a 186, chimeneas a 178 y la punta de la antena a 197.
Uso: automata.py [carpeta] [-v]   (sin argumentos escribe en sal/)"""
import sys
import numpy as np
from taller import *

E = 8  # cubitos por stud

# ───────────── materiales propios ─────────────
material("bronce", Material(["#1D0C12", "#351712", "#502612", "#6E3A16", "#8D531F", "#AB6F2B", "#C68C3C", "#DEAD57", "#F1CF82"], 4, 0.3, 0.5, 0.55, 1.1))
material("laton", Material(["#2E1A0A", "#51300D", "#774A12", "#9C671A", "#BE8626", "#D6A136", "#E8BE52", "#F4D67C", "#FBEAB0"], 4, 0.22, 0.6, 0.45, 1.1))
material("cardenillo", Material(["#07201F", "#0C3431", "#134A45", "#1C6358", "#2A7D6C", "#3F9A82", "#5FB699", "#8CD1B3", "#BFE9CF"], 4, 0.05, 0.9, 0.9, 0.8))
material("oxido", Material(["#200A09", "#39120B", "#561D0D", "#752C10", "#944014", "#B0571C", "#C9732C"], 3, 0.0, 0.95, 1.0, 0.8))
material("piedraGris", Material(["#131615", "#1F2422", "#2D3430", "#3E4741", "#515B52", "#667164", "#7D8878", "#959F8C", "#AEB7A1", "#C8CEB6"], 5))
material("hierro", Material(["#090B0F", "#12161C", "#1E242C", "#2C343E", "#3E4853", "#535E6A", "#6E7A85", "#8E99A2"], 3, 0.3, 0.5, 0.5, 1.1))
material("madera", Material(["#1B0D07", "#2E170B", "#452411", "#5E3418", "#784722", "#935D30"], 2, ruido=0.7))
material("carbon", Material(["#070506", "#110B0B", "#1D1211", "#2B1A16", "#3C241C"], 2))
material("ambar", Material(luz="#FFB629", derrame=2, fuerza=0.42))
material("ambarClaro", Material(luz="#FFE9A6", derrame=1, fuerza=0.35))
material("celeste", Material(luz="#7FE3FF", derrame=1, fuerza=0.22))
material("rojo", Material(luz="#FF3A1E", derrame=2, fuerza=0.45))
METAL = ("bronce", "laton", "cardenillo", "oxido", "hierro")
PIEDRA = ("piedraGris",)


# ───────────── ayudas de escultor ─────────────
class Piel(Caras):
    """Caras que buscan la piel más hondo (para dibujar sobre panzas curvas) y que entienden las medidas del modelo."""
    hondo = -44

    def __init__(self, L, caja, o=(0, 0, 0)):
        super().__init__(L, caja)
        self.o = np.array(o, int)

    def piel(self, lado, M, desde=6, hasta=None):
        return super().piel(lado, M, desde, self.hondo if hasta is None else hasta)

    def uv(self, lado, a0, b0, a1, b1):
        """(u, v, ancho, alto) en la hoja de `lado` del trozo del modelo [a0, a1)×[b0, b1): a = x (o z en los costados), b = y (o z en tapa y fondo)."""
        x0, y0, z0, x1, y1, z1 = [c + self.o[i % 3] for i, c in enumerate(self.c)]
        u = {"frente": x1 - a1, "atras": a0 - x0, "der": z1 - a1, "izq": a0 - z0, "arriba": x1 - a1, "abajo": a0 - x0}[lado]
        v = (z1 - b1) if lado in ("arriba", "abajo") else (y1 - b1)
        return int(u), int(v), int(a1 - a0), int(b1 - b0)

    def r(self, lado, a0, b0, a1, b1, M=None):
        """Hoja con ese rectángulo (en medidas del modelo) marcado."""
        return rect(self.hoja(lado) if M is None else M, *self.uv(lado, a0, b0, a1, b1))

    def pon(self, lado, P, a0, b1, M=None):
        """Pega el dibujo P con su esquina de arriba a la izquierda (vista de frente a esa cara) en el punto del modelo (a0…, b1)."""
        M = self.hoja(lado) if M is None else M
        h, w = P.shape
        if lado in ("frente", "der", "arriba"):
            u, v, _, _ = self.uv(lado, a0 - w, b1 - h, a0, b1)
        else:
            u, v, _, _ = self.uv(lado, a0, b1 - h, a0 + w, b1)
        u0, v0 = max(0, u), max(0, v)
        Q = P[v0 - v:, u0 - u:]
        Q = Q[:max(0, M.shape[0] - v0), :max(0, M.shape[1] - u0)]
        M[v0:v0 + Q.shape[0], u0:u0 + Q.shape[1]] |= Q
        return M

    def tallar(self, lado, M, prof=1, d=-2.0):
        """Dibujo hundido sin luz: quita la piel y deja el fondo en sombra."""
        for _ in range(prof):
            i = self.en(lado, self.piel(lado, M))
            self.L.m[i] = AIRE
        self.tono(lado, M, d)

    def sube(self, lado, M, alto=1, mat="laton", tono=0):
        """Realce pegado a la piel (aunque sea curva)."""
        a = self.piel(lado, M)
        for k in range(1, alto + 1):
            i = self.en(lado, a, k)
            self.L.m[i], self.L.t[i] = NUM[mat], tono

    def pinta(self, lado, M, mat, tono=None, sobre=None):
        i = self.en(lado, self.piel(lado, M))
        if sobre:
            si = np.isin(self.L.m[i], [NUM[s] for s in sobre])
            i = tuple(a[si] for a in i)
        self.L.m[i] = NUM[mat]
        if tono is not None:
            self.L.t[i] = tono


class Obra:
    """Un lienzo que se esculpe con las medidas del modelo (cubitos; piso en y = 0; el frente mira a −Z)."""
    def __init__(self, x0, y0, z0, x1, y1, z1, sem=1):
        self.o = np.array([x0, y0, z0], int)
        self.L = Lienzo(int(x1 - x0), int(y1 - y0), int(z1 - z0), (x0, y0, z0), sem)

    def g(self, x0, y0, z0, x1, y1, z1):
        o = self.o
        return (int(x0 - o[0]), int(y0 - o[1]), int(z0 - o[2]), int(x1 - o[0]), int(y1 - o[1]), int(z1 - o[2]))

    def caja(self, x0, y0, z0, x1, y1, z1, mat="piedraGris", tono=0, bisel=0, mordidas=0, tam=4, sem=0, ejes="xyz"):
        b = self.g(x0, y0, z0, x1, y1, z1)
        self.L.caja(*b, mat, tono)
        if bisel:
            self.L.bisel(b, bisel, ejes)
        if mordidas:
            self.L.despostillar(b, mordidas, tam, sem)
        return Piel(self.L, b, self.o)

    def ventana(self, x0, y0, z0, x1, y1, z1):
        """Caras de una caja cualquiera (sin llenarla): para dibujar sobre lo que haya dentro."""
        return Piel(self.L, self.g(x0, y0, z0, x1, y1, z1), self.o)

    def xyz(self, paso=1, c=(0, 0, 0)):
        """Coordenadas del modelo de cada cubito medidas desde `c`, en escalones de `paso` (uno o tres números) simétricos respecto a `c`."""
        p = (paso,) * 3 if np.isscalar(paso) else paso
        sale = []
        for e in range(3):
            v = np.arange(self.L.m.shape[e]) + self.o[e] + 0.5 - c[e]
            if p[e] > 1:
                v = (np.floor(v / p[e]) + 0.5) * p[e]
            sale.append(v.reshape([-1 if k == e else 1 for k in range(3)]))
        return sale

    def forma(self, si, mat="piedraGris", tono=0):
        return Piel(self.L, self.L.forma(si, mat, tono).c, self.o)

    def esquinero(self, caja, cual, largo=14, grosor=2, peldano=4, mat="laton", sem=0):
        self.L.esquinero(self.g(*caja), cual, largo, grosor, peldano, mat, sem)

    def engorda(self, si2, y0, y1, mat="laton", tono=0, eje=1):
        """Aro que sobresale un cubito alrededor de una sección (si2 = dibujo de la sección en los otros dos ejes)."""
        g = si2.copy()
        g[1:] |= si2[:-1]
        g[:-1] |= si2[1:]
        g[:, 1:] |= si2[:, :-1]
        g[:, :-1] |= si2[:, 1:]
        j0, j1 = int(y0 - self.o[eje]), int(y1 - self.o[eje])
        z = [slice(None)] * 3
        z[eje] = slice(j0, j1)
        z = tuple(z)
        capa = np.broadcast_to(np.expand_dims(g, eje), self.L.m[z].shape)
        self.L.m[z] = np.where(capa, NUM[mat], self.L.m[z])
        self.L.t[z] = np.where(capa, tono, self.L.t[z])


def lateral(L):
    """Cubitos que dan a un costado (paredes), no sólo techo o panza."""
    s = L.m > 0
    v = np.zeros_like(s)
    for eje in (0, 2):
        for d in (1, -1):
            v |= s & ~correr(s, eje, d)
    return v


def superficie(L):
    s = L.m > 0
    v = np.zeros_like(s)
    for eje in range(3):
        for d in (1, -1):
            v |= s & ~correr(s, eje, d)
    return v


def chorrear(L, largo=12, lleno=0.5, sem=0, de=("bronce",), a="cardenillo", zona=None):
    """Escurridos: el cardenillo nace bajo cada cornisa o canto y baja por la pared en lenguas de 2 cubitos."""
    lat = lateral(L) & np.isin(L.m, [NUM[d] for d in de])
    n = L.m.shape
    dist = np.full(n, 999, np.int16)
    dist[:, -1, :] = np.where(lat[:, -1, :], 0, 999)
    for j in range(n[1] - 2, -1, -1):
        dist[:, j, :] = np.where(lat[:, j, :], np.where(lat[:, j + 1, :], dist[:, j + 1, :] + 1, 0), 999)
    r = np.random.default_rng(sem + 913)
    mancha = ruido3((n[0], 1, n[2]), 8, sem + 5)[:, 0, :]
    hilo = np.kron(r.random((n[0] // 2 + 1, n[2] // 2 + 1)), np.ones((2, 2)))[:n[0], :n[2]]
    cuanto = largo * np.clip((mancha - (1 - lleno)) / max(0.05, lleno) * 2.2, 0, 1) * (0.25 + 0.75 * hilo)
    cuanto = np.where(hilo < 0.28, 0, cuanto)
    si = lat & (dist < cuanto[:, None, :])
    if zona is not None:
        si &= zona
    fin = np.broadcast_to(cuanto[:, None, :], n)
    L.m[si] = NUM[a]
    L.t[si] = np.where(dist[si] < 2, 1, np.where(fin[si] - dist[si] <= 2, -1.5, 0))
    return si


def manchar(L, a="cardenillo", de=("bronce",), celda=6, umbral=0.6, sem=0, zona=None, tono=0):
    """Manchas sueltas (pátina, óxido, hollín) sobre la piel."""
    si = superficie(L) & np.isin(L.m, [NUM[d] for d in de]) & (ruido3(L.m.shape, celda, sem + 77) > umbral)
    if zona is not None:
        si &= zona
    L.m[si] = NUM[a]
    L.t[si] = tono + (ruido3(L.m.shape, 2.5, sem + 78)[si] > 0.6) * 1.0 - (ruido3(L.m.shape, 2.5, sem + 79)[si] > 0.62) * 1.0
    return si


def patina(L, largo=12, lleno=0.5, sem=0, manchas=0.66, oxido=0.0, de=("bronce",)):
    """El paso del tiempo sobre el metal: escurridos, manchas y algo de óxido."""
    chorrear(L, largo, lleno * 0.9, sem, de)
    if manchas:
        manchar(L, "cardenillo", de, 9, manchas + 0.03, sem)
    if oxido:
        manchar(L, "oxido", de, 6, 1 - oxido * 0.8, sem + 31)


def remaches(P, lado, v, u0=0, u1=None, paso=6, d=3.0):
    """Hilera de remaches pintados: punto claro y su sombrita abajo."""
    M = P.hoja(lado)
    if not 0 <= v < M.shape[0]:
        return
    M[v, max(0, u0):u1:paso] = True
    P.tono(lado, M, d)
    S = np.zeros_like(M)
    S[1:] = M[:-1]
    P.tono(lado, S, -2.2)


def remaches_v(P, lado, u, v0=0, v1=None, paso=6, d=3.0):
    M = P.hoja(lado)
    if not 0 <= u < M.shape[1]:
        return
    M[max(0, v0):v1:paso, u] = True
    P.tono(lado, M, d)
    S = np.zeros_like(M)
    S[1:] = M[:-1]
    P.tono(lado, S, -2.2)


def glifo(n=17, g=3, punto=False):
    """Símbolo de los forjadores: cuadro con cuatro dientes (un engrane)."""
    M = hoja(n, n)
    marco(M, g, g, n - 2 * g, n - 2 * g, g)
    c = (n - g) // 2
    rect(M, c, 0, g, g), rect(M, c, n - g, g, g), rect(M, 0, c, g, g), rect(M, n - g, c, g, g)
    if punto:
        rect(M, c, c, g, g)
    return M


def greca(largo, alto=9, g=3, paso=12):
    """Greca de almenas (onda cuadrada) para cenefas."""
    M = hoja(largo, alto)
    u, arriba = 0, True
    pts = [(0, alto - g)]
    while u < largo - g:
        pts.append((u, 0 if arriba else alto - g))
        u = min(largo - g, u + paso // 2)
        pts.append((u, 0 if arriba else alto - g))
        arriba = not arriba
    trazo(M, pts, g)
    return M


def hiladas(P, lado, alto=11, ancho=(18, 30), sem=1, hondo=-2.0):
    """Sillares: líneas de unión en hiladas con cortes alternados."""
    r = np.random.default_rng(sem)
    a, b = P.tam(lado)
    v = 0
    while v < b:
        h = alto + int(r.integers(-2, 3))
        if v:
            P.junta(lado, [(0, v), (a - 1, v)], hondo, 1.0)
        u = int(r.integers(5, ancho[1]))
        while u < a - 4:
            P.junta(lado, [(u, v), (u, min(b - 1, v + h))], hondo, 0.8)
            u += int(r.integers(*ancho))
        v += h


def engrane(R, n, g, diente=5, ancho=None, eje=2, paso=2, sem=1, rayos=4, agujero=0, calado=True, masa=2, fase=0.0, mat="laton", verde=0.72):
    """Rueda dentada centrada en (0, 0, 0). eje: a lo largo de cuál va su flecha. agujero: radio del hueco (corona)."""
    T = int(R + diente + 2)
    T += T % 2
    dims = [2 * T, 2 * T, 2 * T]
    dims[eje] = g + 2 * masa + 2
    medio = [d // 2 for d in dims]
    L = Lienzo(*dims, tuple(-m for m in medio), sem)
    co = []
    for e in range(3):
        v = np.arange(dims[e]) - medio[e] + 0.5
        if e != eje and paso > 1:
            v = (np.floor(v / paso) + 0.5) * paso
        co.append(v.reshape([-1 if k == e else 1 for k in range(3)]))
    a, b = [co[e] for e in range(3) if e != eje]
    c = co[eje]
    r = np.hypot(a, b)
    ancho = ancho or 2 * np.pi * R / n * 0.5
    rueda = r <= R
    dientes = np.zeros_like(rueda)
    for k in range(n):
        th = fase + 2 * np.pi * k / n
        u, v = a * np.cos(th) + b * np.sin(th), -a * np.sin(th) + b * np.cos(th)
        dientes |= (u > R - 2) & (u <= R + diente) & (np.abs(v) <= ancho / 2)
    plano = np.abs(c) < g / 2
    L.forma((rueda | dientes) & (r > agujero) & plano, mat)
    L.t[np.broadcast_to(dientes & ~rueda & plano, L.m.shape)] = 1
    if agujero:
        L.forma((r > agujero) & (r <= agujero + 3) & (np.abs(c) < g / 2 + 1), mat, 1)
        quita = (r > agujero + 3) & (r <= R - 3) & plano & (np.abs(c) >= g / 2 - 1)
        if np.broadcast_to(quita, L.m.shape).any():
            L.forma(quita, None)
    else:
        if calado and R >= 14:
            aro = (r > R * 0.36) & (r <= R * 0.72)
            rayo = np.zeros_like(aro)
            for k in range(rayos):
                th = fase + np.pi * k / rayos
                rayo |= np.abs(-a * np.sin(th) + b * np.cos(th)) <= max(2, R * 0.11)
            L.forma(aro & ~rayo & plano, None)
            L.t[np.broadcast_to(aro & rayo & plano, L.m.shape) & (L.m > 0)] = -1
        else:
            L.forma((r > R * 0.42) & (r <= R * 0.74) & (np.abs(c) >= g / 2 - 1) & plano, None)
        L.forma((r <= max(3, R * 0.3)) & (np.abs(c) < g / 2 + masa - 1), "bronce", -1)
        L.forma((np.maximum(np.abs(a), np.abs(b)) <= max(2, R * 0.13)) & (np.abs(c) < g / 2 + masa), "hierro", 1)
    if verde < 1:
        manchar(L, "cardenillo", (mat, "bronce"), 4, verde, sem)
    return L


# ───────────── medidas generales ─────────────
PX, PZ = 32, -2          # centro de cada pierna
CAD = (40, 55)           # cadera (alto)
CIN = 58                 # centro del engrane de la cintura
ANILLOS = ((60, 68, 40, 36), (68, 80, 52, 46), (80, 110, 64, 54), (110, 122, 56, 48), (122, 127, 48, 44))  # caldera: (y0, y1, medio ancho, medio fondo)
YUGO = (124, 146)
HORNO = (0, 96)          # centro de la puerta del horno
FZ = -62                 # frente del hogar
BX = 94                  # centro del brazo derecho
HOMBRO = (134, 0)        # eje del hombro (y, z)
CODO = 96


def pierna():
    """Columna de templo: basa de dos gradas (el pie), fuste con estrías y capitel."""
    piezas = {}
    o = Obra(PX - 31, 0, PZ - 38, PX + 31, 20, PZ + 30, sem=61)
    A = o.caja(PX - 27, 0, PZ - 32, PX + 27, 9, PZ + 26, bisel=2, mordidas=10, tam=4, sem=1)
    B = o.caja(PX - 22, 9, PZ - 26, PX + 22, 15, PZ + 22, bisel=1, mordidas=6, tam=3, sem=2)
    for lado in ("frente", "der", "izq", "atras"):
        w, h = A.tam(lado)
        A.junta(lado, [(w // 3, 0), (w // 3, h - 1)], -2.2, 1), A.junta(lado, [(w * 3 // 4, 0), (w * 3 // 4, h - 1)], -2.2, 1)
        A.grieta(lado, w // 2 + 3, 0, 0.5, 1, 9, w + 1)
        w, h = B.tam(lado)
        B.junta(lado, [(w // 2 - 3, 0), (w // 2 - 3, h - 1)], -2.2, 1)
    T = o.caja(PX - 19, 0, PZ - 35, PX + 19, 7, PZ - 32, "bronce", bisel=1)  # puntera
    remaches(T, "frente", 1, 2, None, 6), remaches(T, "frente", 5, 5, None, 6)
    patina(o.L, 5, 0.6, 3, 0.6)
    A.tapete("arriba", 30, 0, 54, 30, 0.75, 4, grueso=1), A.tapete("arriba", 0, 36, 20, 58, 0.7, 5, grueso=1)
    A.musgo("der", 6, 26, 0, 6, 0.8, 6, grueso=1), B.musgo("frente", 26, 42, 0, 5, 0.8, 7, grueso=1)
    piezas["Pie"] = (o.L, (PX, 13, PZ))

    o = Obra(PX - 28, 10, PZ - 28, PX + 28, 58, PZ + 28, sem=65)
    S = o.caja(PX - 16, 13, PZ - 16, PX + 16, 33, PZ + 16, bisel=2, ejes="y")
    for lado in ("frente", "der", "izq", "atras"):
        for u in (5, 14, 23):
            S.hundir(lado, rect(S.hoja(lado), u, 3, 4, 11), 1)
        S.grieta(lado, 9 + 4 * len(lado), 0, 0.3, 1, 12, len(lado))
    N = o.caja(PX - 19, 13, PZ - 19, PX + 19, 18, PZ + 19, "bronce", bisel=2, ejes="y")
    for lado in ("frente", "der", "izq", "atras"):
        remaches(N, lado, 2, 3, None, 5)
    o.caja(PX - 20, 31, PZ - 20, PX + 20, 36, PZ + 20, bisel=2, ejes="y")
    K = o.caja(PX - 24, 36, PZ - 24, PX + 24, 41, PZ + 24, bisel=1, mordidas=7, tam=3, sem=3)
    for lado in ("frente", "der", "izq", "atras"):
        M = K.hoja(lado)
        for u in range(4, 44, 8):
            rect(M, u, 1, 4, 3)
        K.tallar(lado, M, 1, -2.5)
    x, y, z = o.xyz((1, 2, 2), (PX, 44, PZ))
    o.forma((y * y + z * z <= 11 * 11) & (np.abs(x) < 18), "bronce", -1)
    patina(o.L, 4, 0.7, 5, 0.6)
    K.musgo("der", 8, 30, 0, 12, 0.75, 11, grueso=1), K.musgo("atras", 4, 22, 0, 8, 0.75, 12, grueso=1)
    piezas["Pierna"] = (o.L, (PX, 44, PZ))
    return piezas


def cadera():
    """Bloque de piedra con tapas de bronce a los lados y un delantal con el símbolo."""
    o = Obra(-54, 14, -42, 54, 58, 36, sem=41)
    C = o.caja(-46, CAD[0], -32, 46, CAD[1], 30, bisel=2, mordidas=14, tam=4, sem=4)
    for k, lado in enumerate(("frente", "der", "izq", "atras")):
        hiladas(C, lado, 8, (16, 28), 20 + k)
        C.grieta(lado, 12 + 9 * k, 0, 0.4, 1, 10, k + 5)
    x, y, z = o.xyz((1, 2, 2), (0, 47, PZ))
    r = np.hypot(y, z)
    o.forma((r <= 10) & (np.abs(x) >= 46) & (np.abs(x) < 49), "bronce")
    o.forma((r <= 4) & (np.abs(x) >= 46) & (np.abs(x) < 51), "laton", 1)
    D = o.caja(-14, 20, -37, 14, 46, -32, "bronce", bisel=1)
    o.caja(-9, 15, -37, 9, 20, -32, "bronce", bisel=1)
    D.sube("frente", marco(D.hoja("frente"), 1, 1, 26, 24, 2), 1, "laton")
    D.grabar("frente", pegar(D.hoja("frente"), glifo(15, 3), 6, 6), "ambar", 1, METAL)
    patina(o.L, 8, 0.6, 7, 0.62)
    C.musgo("frente", 60, 84, 0, 9, 0.8, 3, grueso=1), C.musgo("izq", 6, 34, 0, 8, 0.8, 4, grueso=1), C.musgo("atras", 10, 40, 0, 10, 0.8, 5, grueso=1)
    return o.L


def torso():
    """La caldera (anillos de bronce), el hogar con su boca, el yugo de piedra roto por la izquierda y el colector de las chimeneas.
    Regresa (lienzo, lienzo de las costuras al rojo de la fase 2)."""
    o = Obra(-80, 58, -72, 84, 150, 68, sem=11)
    L = o.L
    x, y, z = o.xyz((4, 1, 4))
    seccion = lambda hx, hz: np.abs(x / hx) ** 3.5 + np.abs(z / hz) ** 3.5 <= 1
    R = []
    for k, (y0, y1, hx, hz) in enumerate(ANILLOS):
        R.append(o.forma(seccion(hx, hz) & (y > y0) & (y < y1), "bronce"))
    # costuras y remaches de las placas
    costuras = []
    for k, P in enumerate(R[:4]):
        for lado in ("frente", "atras", "der", "izq"):
            W, H = P.tam(lado)
            for u in range(W // 2 % 24 + (12 if k % 2 else 0), W, 24):
                P.junta(lado, [(u, 0), (u, H - 1)], -2.4, 1.2)
                remaches_v(P, lado, u - 2, 2, H - 1, 5), remaches_v(P, lado, u + 3, 2, H - 1, 5)
                costuras.append((P, lado, u, H))
            remaches(P, lado, 1, 2, None, 6), remaches(P, lado, H - 2, 5, None, 6)
    # aros de latón de la panza
    y0, y1, hx, hz = ANILLOS[2]
    s2 = np.broadcast_to(seccion(hx, hz), (L.m.shape[0], 1, L.m.shape[2]))[:, 0, :]
    for a in (y0, y1 - 4):
        o.engorda(s2, a, a + 4)
    V = o.ventana(-66, y0, -56, 66, y1, 56)
    for lado in ("frente", "atras", "der", "izq"):
        for v in (1, H := V.tam(lado)[1] - 3):
            M = V.hoja(lado)
            M[v, 2::5] = True
            V.tono(lado, M, -3)

    # ── hogar: caja del horno, ochavada, con marco y boca redonda; adentro, hollín y brasas (el corazón de luz es pieza aparte) ──
    cx, cy = HORNO
    xx, yy, zz = o.xyz(1)
    bc = lambda si: np.broadcast_to(si, L.m.shape)
    qx, qy = (np.floor(np.abs(xx) / 4) + 0.5) * 4, (np.floor(np.abs(yy - cy) / 4) + 0.5) * 4
    hogar = (np.abs(xx) < 34) & (np.abs(yy - cy) < 30) & (zz > FZ) & (zz < -30) & (qx + qy < 54)
    Hg = o.forma(hogar, "hierro", 0)
    borde = hogar & ~((np.abs(xx) < 30) & (np.abs(yy - cy) < 26) & (qx + qy < 47)) & (zz < FZ + 1)
    L.t[bc(borde)] = 2
    rr = np.hypot((np.floor(xx / 2) + 0.5) * 2, (np.floor((yy - cy) / 2) + 0.5) * 2)
    L.m[bc((rr <= 18) & (zz > FZ) & (zz < FZ + 14))] = AIRE                                   # la boca
    hollin = bc((rr <= 22) & (zz > FZ + 1) & (zz < FZ + 16)) & (L.m > 0)
    L.m[hollin], L.t[hollin] = NUM["carbon"], 0
    fondo = bc((rr <= 18) & (zz > FZ + 9) & (zz < FZ + 14))                                    # pared del fondo al rojo vivo
    L.m[fondo] = NUM["brasaRoca"]
    L.t[fondo] = (np.clip(2.5 - rr / 6, -2, 2) + (ruido3(L.m.shape, 3, 5) > 0.6) * 1.0)[fondo]
    brasas = bc((rr <= 18) & (yy < cy - 11) & (zz > FZ + 4) & (zz < FZ + 10))                  # cama de brasas
    L.m[brasas] = NUM["brasaRoca"]
    L.t[brasas] = ((np.floor(xx / 2) + np.floor(zz / 2)) % 2 * 2.0 + 0 * yy)[brasas]
    for sx in (1, -1):                                                                       # pernos del marco
        for sy in (1, -1):
            M = Hg.r("frente", sx * 25 - 2, cy + sy * 21 - 2, sx * 25 + 2, cy + sy * 21 + 2)
            Hg.sube("frente", M, 1, "laton", 1)
    for v in range(8, 56, 6):
        remaches_v(Hg, "frente", 2, v, v + 1, 6), remaches_v(Hg, "frente", 65, v, v + 1, 6)

    # ── placas arrancadas: una en el costado izquierdo (costillas a la vista) y otra al frente, que se escurrió y cuelga de un remache ──
    I = R[2]
    M = desgarron(I, "izq", -26, 85, 12, 105, 4, 5)
    for zc in (-16, -4):
        I.sube("izq", I.r("izq", zc, 84, zc + 3, 108) & M, 2, "hierro", 1)
    o.caja(-69, 74, -22, -64, 86, -10, "bronce", -1)                                         # la placa doblada que cuelga
    o.caja(-71, 72, -22, -67, 78, -10, "bronce", 0)
    M = desgarron(I, "frente", 38, 87, 60, 105, 9, 3)
    for xc in (44, 53):
        I.sube("frente", I.r("frente", xc, 84, xc + 2, 108) & M, 1, "hierro", 1)
    I.pinta("frente", I.r("frente", 46, 92, 53, 94) & M, "brasaRoca", 2)

    # ── colector de las chimeneas y rejilla de escape, en la espalda ──
    Co = o.caja(14, 108, 38, 80, 130, 58, "bronce", -1, bisel=2)
    for lado in ("atras", "der", "izq"):
        w, h = Co.tam(lado)
        remaches(Co, lado, 2, 3, None, 6), remaches(Co, lado, h - 3, 3, None, 6)
        for u in range(21, w - 4, 21):
            Co.junta(lado, [(u, 0), (u, h - 1)], -2.4, 1.2)
    Rj = o.ventana(12, 84, 40, 36, 102, 54)
    Rj.tallar("atras", Rj.r("atras", 13, 85, 35, 101), 2, 0)
    Rj.pinta("atras", Rj.r("atras", 13, 85, 35, 101), "ambar")
    for yb in (86, 90, 94, 98):
        Rj.sube("atras", Rj.r("atras", 13, yb, 35, yb + 2), 2, "hierro", 0)
    Rj.sube("atras", marco(Rj.r("atras", 12, 84, 36, 102) & False, *Rj.uv("atras", 12, 84, 36, 102), 2) & ~Rj.r("atras", 14, 86, 34, 100), 1, "laton")
    Gd = o.caja(-50, 116, 50, -2, 124, 62, "bronce", -1, bisel=1)                            # guardafango del volante
    remaches(Gd, "atras", 2, 2, None, 6)

    patina(L, 16, 0.55, 3, 0.64, 0.12)
    manchar(L, "carbon", ("bronce", "cardenillo"), 5, 0.5, 9, bc((yy > 100) & (zz > 34) & (xx > 8)))
    manchar(L, "oxido", ("hierro",), 6, 0.66, 14, bc(hogar))
    manchar(L, "carbon", ("hierro", "oxido"), 5, 0.45, 12, bc(hogar & (yy > cy + 10) & (zz < -56) & (np.abs(xx) < 26)))   # tizne sobre la boca

    # ── costuras al rojo (fase 2): la caldera se sobrecalienta por las uniones de sus placas ──
    G = Lienzo(*L.m.shape, tuple(o.o), 12)
    r = np.random.default_rng(12)
    for P, lado, u, H in costuras:
        M = P.hoja(lado)
        a, b = sorted(int(v) for v in r.integers(0, H + 1, 2))
        if b - a < H // 2:
            a, b = 0, H
        M[a:b, u:u + 2] = True
        if r.random() < 0.5 and u + 10 < M.shape[1]:
            M[min(H - 2, a + 2):min(H - 2, a + 2) + 2, u:u + int(r.integers(5, 10))] = True
        P.brasa(lado, M, G, ("rojo", "rojo", "ambar"), int(u), METAL + ("carbon",))
    for lado in ("frente", "atras", "der", "izq"):                                           # y por debajo de los aros
        M = V.hoja(lado)
        M[4:6, :] = M[V.tam(lado)[1] - 6:V.tam(lado)[1] - 4, :] = True
        M &= ruido3(M.shape + (1,), 9, 3 + len(lado))[..., 0] > 0.42
        V.brasa(lado, M, G, ("rojo", "ambar", "ambar"), 7, METAL + ("carbon",))

    # ── yugo de piedra ──
    Y = o.caja(-60, YUGO[0], -30, 68, YUGO[1], 30, bisel=2, mordidas=20, tam=5, sem=7)
    ey, ez = escalones(40, 6, 5, 3, 3), escalones(90, 8, 4, 5, 3)
    corte = -52 + ey[np.clip(yy - YUGO[0], 0, 39).astype(int)] + ez[np.clip(zz + 40, 0, 89).astype(int)]
    roto = (xx < corte) & (yy > YUGO[0]) & (yy < YUGO[1]) & (np.abs(zz) < 31)
    L.m[bc(roto) & (L.m == NUM["piedraGris"])] = AIRE
    L.t[bc((xx < corte + 2) & (yy > YUGO[0]) & (yy < YUGO[1]) & (np.abs(zz) < 31)) & (L.m == NUM["piedraGris"])] = -1.5
    for k, lado in enumerate(("frente", "atras", "arriba")):
        hiladas(Y, lado, 12 if lado != "arriba" else 22, (22, 40), 30 + k)
    # tablero con el símbolo, a la derecha de la cabeza
    Y.hundir("frente", Y.r("frente", 44, 126, 66, 145), 1)
    Y.grabar("frente", Y.pon("frente", glifo(15, 3), 63, 143), "ambar", 1, PIEDRA)
    # el de la izquierda quedó apagado y a medias
    Y.hundir("frente", Y.r("frente", -58, 126, -42, 145), 1)
    Y.tallar("frente", Y.pon("frente", glifo(15, 3), -42, 143), 1, -3)
    # cenefa de la espalda
    Y.hundir("atras", Y.r("atras", -38, 128, 46, 143), 1)
    Y.grabar("atras", Y.pon("atras", greca(75, 9, 3, 12), -34, 140), "ambar", 1, PIEDRA)
    for k, (lado, u, v, du, dv, n) in enumerate((("frente", 108, 0, 0.3, 1, 16), ("frente", 6, 21, 0.4, -1, 12), ("atras", 12, 0, 0.5, 1, 18), ("atras", 100, 21, -0.4, -1, 14), ("arriba", 30, 0, 0.3, 1, 30), ("arriba", 100, 59, -0.3, -1, 26))):
        Y.grieta(lado, u, v, du, dv, n, 40 + k)
    for sy in (1, -1):
        for sz in (1, -1):
            o.esquinero((-60, YUGO[0], -30, 68, YUGO[1], 30), (1, sy, sz), 13, 2, 4, "laton", sem=sy + 3 * sz)

    # ── musgo y lianas: el lado izquierdo se lo está comiendo el monte ──
    Y.musgo("frente", 100, 128, 0, 16, 0.8, 3), Y.musgo("frente", 0, 9, 0, 6, 0.75, 4, grueso=1)
    Y.musgo("atras", 0, 30, 0, 14, 0.8, 5, grueso=1), Y.musgo("atras", 96, 120, 0, 8, 0.75, 6, grueso=1)
    Y.tapete("arriba", 90, 0, 128, 60, 0.8, 7), Y.tapete("arriba", 60, 34, 96, 60, 0.7, 8, grueso=1), Y.tapete("arriba", 0, 36, 26, 60, 0.6, 9, grueso=1)
    for k, P in enumerate(R[2:4]):
        W, H = P.tam("frente")
        P.musgo("frente", W - 30, W - 4, 0, 24 - 10 * k, 0.78, 21 + k, grueso=1)
        W, H = P.tam("izq")
        P.musgo("izq", 20, 70, 0, 16 - 6 * k, 0.75, 23 + k, grueso=1)
        P.musgo("atras", 4, 30, 0, 12, 0.7, 25 + k, grueso=1)
    T3 = o.ventana(-66, 104, -56, 66, 111, 56)
    T3.tapete("arriba", 96, 0, 132, 50, 0.75, 31, grueso=1), T3.tapete("arriba", 86, 70, 132, 112, 0.7, 32, grueso=1), T3.tapete("arriba", 0, 20, 12, 60, 0.6, 33, grueso=1)
    lianas(o, -62, -40, -52, -34, 80, 18, 6, 11), lianas(o, -66, -60, -30, 24, 80, 16, 5, 12)     # bajo la panza, por la izquierda
    lianas(o, -66, -56, -32, -28, 124, 20, 3, 13), lianas(o, -64, -52, 28, 32, 124, 16, 3, 14)    # del yugo roto
    lianas(o, 18, 76, 58, 60, 108, 16, 4, 15), lianas(o, -48, -6, 62, 64, 116, 12, 3, 16)         # espalda
    return o.L, G


def cabeza():
    """Cabeza baja y ancha, como dintel de templo: cráneo de bronce, visera oscura por donde corre el ojo, boca con dientes de piedra,
    ceja de piedra con orejeras (la izquierda rota) y clave con rombo, gorro con nido."""
    o = Obra(-52, 130, -74, 52, 190, 10, sem=21)
    L = o.L
    F = o.caja(-38, 137, -58, 38, 170, 2, "bronce", bisel=1)
    o.caja(-33, 137, -59, 33, 146, -48, None)                         # la boca, por dentro
    o.caja(-33, 137, -48, 33, 147, -46, "carbon", -1)
    for c in (-20, -10, 0, 10, 20):                                   # dientes de arriba
        o.caja(c - 3, 142, -60, c + 3, 146, -55, "piedraGris", 3)
    Lb = o.caja(-38, 146, -60, 38, 149, -57, "laton")                 # labio (y riel del ojo)
    remaches(Lb, "frente", 1, 2, None, 4, -3)
    o.caja(-33, 149, -59, 33, 168, -52, None)                         # visera
    Vs = o.caja(-33, 149, -52, 33, 168, -50, "hierro", -2)
    for yb in (152, 164):                                             # rieles del ojo
        Vs.tono("frente", Vs.r("frente", -33, yb, 33, yb + 1), 3)
    for u in range(3, 66, 9):
        Vs.junta("frente", [(u, 5), (u, 14)], -1.5, 0.6)
    for xb in (-31, -27):                                             # dos foquitos que aún parpadean
        o.caja(xb, 156, -53, xb + 2, 158, -52, "celeste")
    # mejillas
    for sx in (1, -1):
        Mj = o.ventana(33 if sx > 0 else -38, 149, -58, 38 if sx > 0 else -33, 168, -50)
        remaches_v(Mj, "frente", 2, 2, None, 4)
    # orejas: tapas de latón donde gira la quijada
    x, y, z = o.xyz((1, 2, 2), (0, 141, -26))
    r = np.hypot(y, z)
    o.forma((r <= 8) & (np.abs(x) >= 38) & (np.abs(x) < 41), "laton")
    o.forma((r <= 3) & (np.abs(x) >= 38) & (np.abs(x) < 42), "hierro", 1)
    for lado in ("der", "izq"):
        remaches(F, lado, 2, 4, None, 5), remaches(F, lado, 30, 4, None, 5)
        F.junta(lado, [(38, 0), (38, 32)], -2.4, 1.2)
        F.tallar(lado, rect(rect(rect(F.hoja(lado), 43, 9, 12, 2), 43, 13, 12, 2), 43, 17, 12, 2), 1, -3)   # rejilla del oído
    for u in (20, 56):
        F.junta("atras", [(u, 0), (u, 32)], -2.4, 1.2)
    remaches(F, "atras", 2, 3, None, 5), remaches(F, "atras", 30, 3, None, 5)
    F.hundir("atras", rect(F.hoja("atras"), 28, 6, 20, 14), 1)                        # escotilla de la nuca
    F.sube("atras", marco(F.hoja("atras"), 26, 4, 24, 18, 2), 1, "laton")
    F.tallar("atras", rect(rect(rect(F.hoja("atras"), 31, 9, 14, 2), 31, 13, 14, 2), 31, 17, 14, 2), 1, -3)
    patina(L, 9, 0.6, 5, 0.6)
    # ceja de piedra, orejeras y clave
    B = o.caja(-44, 170, -66, 44, 177, 4, bisel=2, mordidas=14, tam=4, sem=3)
    for lado in ("frente", "der", "izq", "atras"):
        M = B.hoja(lado)
        for u in range(4, M.shape[1] - 4, 8):
            rect(M, u, 2, 4, 3)
        B.tallar(lado, M, 1, -2.5)
    o.caja(-44, 173, -66, -37, 177, -58, None), o.caja(-44, 170, -66, -40, 173, -61, None), o.caja(-44, 174, -58, -41, 177, -52, None)   # esquina que se cayó
    Od = o.caja(34, 155, -64, 44, 170, -28, bisel=2, mordidas=5, tam=3, sem=8)        # orejera derecha
    Od.grabar("frente", rect(Od.hoja("frente"), 3, 4, 4, 8), "ambar", 1, PIEDRA)
    Od.junta("der", [(18, 0), (18, 14)], -2, 0.8), Od.grieta("der", 26, 0, 0.3, 1, 9, 3)
    Oi = o.caja(-44, 163, -64, -34, 170, -34, bisel=1, mordidas=7, tam=3, sem=9)       # la izquierda se rompió
    o.caja(-44, 163, -64, -40, 166, -52, None)
    K = o.caja(-9, 170, -70, 9, 182, -62, bisel=1, mordidas=3, tam=2, sem=4)           # clave
    K.grabar("frente", rombo(K.hoja("frente"), 9, 6, 4, 2), "ambar", 1, PIEDRA)
    G = o.caja(-28, 177, -56, 28, 181, -4, bisel=2, mordidas=8, tam=3, sem=5)          # gorro
    for k, lado in enumerate(("frente", "der", "izq", "atras")):
        G.junta(lado, [(14 + 5 * k, 0), (14 + 5 * k, 3)], -2, 0.8)
        B.grieta(lado, 12 + 14 * k, 0, 0.4, 1, 7, k + 9)
    B.junta("arriba", [(24, 0), (24, 69)], -2, 0.8), B.junta("arriba", [(62, 0), (62, 69)], -2, 0.8)
    B.grieta("arriba", 70, 0, 0.4, 1, 26, 12)
    # nido con su gema
    o.caja(-24, 181, -46, -4, 185, -26, "madera", 0, bisel=1)
    o.caja(-21, 182, -43, -7, 185, -29, None)
    o.caja(-21, 181, -43, -7, 182, -29, "madera", -2)
    o.caja(-17, 182, -39, -11, 187, -33, "celeste")
    N = o.ventana(-24, 181, -46, -4, 185, -26)
    for lado in ("frente", "der", "izq", "atras"):
        M = N.hoja(lado)
        M[1::2, ::3] = True
        N.tono(lado, M, 2)
    # musgo y lianas: el lado izquierdo se lo come el monte
    B.musgo("frente", 56, 88, 0, 6, 0.85, 3), B.tapete("arriba", 48, 6, 88, 44, 0.8, 4), B.tapete("arriba", 0, 44, 22, 70, 0.6, 5, grueso=1)
    G.tapete("arriba", 30, 22, 56, 52, 0.7, 6, grueso=1), B.musgo("izq", 6, 40, 0, 6, 0.8, 7, grueso=1), B.musgo("atras", 8, 34, 0, 6, 0.7, 8, grueso=1)
    Oi.musgo("frente", 0, 10, 0, 6, 0.85, 9, grueso=1)
    lianas(o, -44, -24, -68, -66, 171, 24, 5, 3), lianas(o, -46, -40, -60, -36, 164, 18, 4, 5)
    lianas(o, 36, 44, 2, 6, 171, 14, 2, 7), lianas(o, -30, -10, 4, 6, 171, 16, 3, 8)
    return o.L


def mandibula():
    """Quijada salida (muerde hacia arriba) con dientes de piedra."""
    o = Obra(-38, 122, -70, 38, 154, -20, sem=23)
    J = o.caja(-34, 129, -62, 34, 137, -24, "bronce", bisel=1)
    o.caja(-24, 127, -61, 24, 129, -32, "bronce", -1, bisel=1)
    for c in (-15, -5, 5, 15):                                        # dientes de abajo
        o.caja(c - 2, 137, -60, c + 2, 140, -55, "piedraGris", 2)
    for sx in (-1, 1):                                                # y dos colmillos que montan sobre el labio
        o.caja(sx * 27 - 4, 137, -66, sx * 27 + 4, 143, -59, "piedraGris", 1, bisel=1)
        o.caja(sx * 27 - 3, 143, -65, sx * 27 + 3, 148, -60, "piedraGris", 2)
        o.caja(sx * 27 - 2, 148, -64, sx * 27 + 2, 151, -61, "piedraGris", 3)
    remaches(J, "frente", 1, 2, None, 5), remaches(J, "frente", 6, 4, None, 5)
    J.sube("frente", J.r("frente", -5, 130, 5, 136), 1, "laton")
    for sx in (-1, 1):
        J.junta("frente", [(34 + sx * 18, 0), (34 + sx * 18, 7)], -2.4, 1.2)
    for lado in ("der", "izq"):
        remaches(J, lado, 1, 2, None, 5), remaches(J, lado, 6, 2, None, 5)
    patina(o.L, 4, 0.5, 8, 0.7)
    return o.L


def ojo():
    """El ojo: carro de bronce que corre por la visera, tubo de latón y lente cuadrado ámbar con pupila."""
    o = Obra(-18, 140, -72, 18, 174, -50, sem=25)
    Pl = o.caja(-14, 144, -63, 14, 170, -52, "bronce", -1, bisel=1)
    T = o.caja(-11, 146, -68, 11, 168, -63, "laton", bisel=1)
    M = rect(T.hoja("frente"), 3, 3, 16, 16)
    T.hundir("frente", M, 1)
    i, _ = T.donde("frente", M, -1)
    o.L.m[i] = NUM["ambar"]
    i, _ = T.donde("frente", rect(T.hoja("frente"), 7, 7, 8, 8), -1)
    o.L.m[i] = NUM["ambarClaro"]
    i, _ = T.donde("frente", rect(T.hoja("frente"), 10, 10, 2, 2), -1)
    o.L.m[i], o.L.t[i] = NUM["carbon"], -2
    for lado in ("der", "izq", "arriba"):
        T.junta(lado, [(2, 0), (2, T.tam(lado)[1] - 1)], -2, 1)
    patina(o.L, 3, 0.4, 2, 0.8, de=("bronce", "laton"))
    for sx in (-14, 12):                                              # pernos del carro
        for sy in (144, 168):
            o.caja(sx, sy, -63, sx + 2, sy + 2, -62, "laton", 2)
    return o.L


def ojo_rojo():
    """El lente al rojo de la fase 2 (tapa al ámbar)."""
    o = Obra(-10, 147, -70, 10, 167, -66, sem=26)
    o.caja(-8, 149, -68, 8, 165, -67, "rojo")
    o.caja(-4, 153, -68, 4, 161, -67, "ambarClaro")
    return o.L


def antenas():
    piezas = {}
    o = Obra(26, 175, -40, 46, 200, -20, sem=28)
    o.caja(31, 177, -33, 37, 180, -27, "laton")
    o.caja(33, 180, -31, 35, 189, -29, "hierro", 1)
    o.caja(35, 187, -31, 39, 189, -29, "hierro", 1)
    o.caja(37, 189, -31, 39, 194, -29, "hierro", 1)
    o.caja(36, 193, -32, 40, 197, -28, "laton", 1)
    piezas["AntenaD"] = (o.L, (34, 178, -30))
    o = Obra(-50, 164, -24, -28, 188, -8, sem=29)
    o.caja(-39, 177, -19, -33, 180, -13, "laton")
    o.caja(-37, 180, -17, -35, 185, -15, "hierro", 1)
    o.caja(-45, 183, -17, -37, 185, -15, "hierro", -1)
    o.caja(-47, 172, -17, -45, 185, -15, "hierro", -1)
    o.caja(-48, 169, -18, -44, 172, -14, "celeste")
    piezas["AntenaI"] = (o.L, (-36, 178, -16))
    return piezas


def brazo():
    piezas = {}
    hy, hz = HOMBRO
    # ── hombro: tambor de bronce bajo un bloque de piedra; y el brazo corto ──
    o = Obra(BX - 34, 92, -34, BX + 34, 170, 34, sem=31)
    L = o.L
    x, y, z = o.xyz((1, 4, 4), (BX, hy, hz))
    r2 = y * y + z * z
    o.forma((r2 <= 22 * 22) & (np.abs(x) < 24), "bronce")
    s2 = np.broadcast_to(r2 <= 22 * 22, (1, L.m.shape[1], L.m.shape[2]))[0]
    o.engorda(s2, BX - 24, BX - 20, eje=0), o.engorda(s2, BX + 20, BX + 24, eje=0)
    U = o.caja(BX - 13, 96, -13, BX + 13, 116, 13, "bronce", -1, bisel=1)
    for lado in ("frente", "der", "izq", "atras"):
        U.hundir(lado, rect(U.hoja(lado), 5, 3, 16, 12), 1)
        remaches(U, lado, 1, 2, None, 4), remaches(U, lado, 17, 2, None, 4)
    patina(L, 10, 0.55, 4, 0.64, 0.1)
    S = o.caja(BX - 28, hy, -27, BX + 28, 158, 27, bisel=2, mordidas=16, tam=5, sem=2)
    Cp = o.caja(BX - 19, 158, -18, BX + 19, 163, 18, bisel=2, mordidas=7, tam=4, sem=6)
    for k, lado in enumerate(("frente", "atras", "izq", "arriba")):
        hiladas(S, lado, 13 if lado != "arriba" else 20, (20, 34), 50 + k)
    S.hundir("frente", S.r("frente", BX - 12, 136, BX + 12, 156), 1)
    S.grabar("frente", S.pon("frente", glifo(17, 3), BX + 8, 155), "ambar", 1, PIEDRA)
    S.hundir("atras", S.r("atras", BX - 12, 136, BX + 12, 156), 1)
    S.tallar("atras", S.pon("atras", glifo(17, 3), BX - 9, 155), 1, -3)
    for k, (lado, u, v, du, dv, n) in enumerate((("frente", 6, 0, 0.4, 1, 14), ("frente", 50, 23, -0.3, -1, 10), ("atras", 40, 0, -0.3, 1, 14), ("izq", 12, 0, 0.3, 1, 16), ("arriba", 10, 0, 0.3, 1, 20))):
        S.grieta(lado, u, v, du, dv, n, 60 + k)
    for sz in (1, -1):
        o.esquinero((BX - 28, hy, -27, BX + 28, 158, 27), (1, 1, sz), 14, 2, 4, "laton", sem=sz + 5)
        o.esquinero((BX - 28, hy, -27, BX + 28, 158, 27), (-1, 1, sz), 12, 2, 3, "laton", sem=sz + 9)
    S.musgo("frente", 24, 44, 0, 9, 0.8, 3, grueso=1), S.tapete("arriba", 14, 30, 44, 54, 0.75, 4), Cp.tapete("arriba", 0, 0, 22, 20, 0.7, 5, grueso=1)
    S.musgo("atras", 8, 30, 0, 12, 0.75, 6, grueso=1)
    lianas(o, BX - 26, BX + 4, -30, -28, hy + 1, 18, 4, 41), lianas(o, BX - 20, BX + 24, 28, 30, hy + 1, 14, 3, 42)
    piezas["Brazo"] = (L, (BX - 26, hy, hz))

    # ── antebrazo: codo de tambor y un cilindro gordo con dos pistones chicos ──
    o = Obra(BX - 30, 46, -32, BX + 30, 114, 32, sem=33)
    L = o.L
    x, y, z = o.xyz((1, 2, 2), (BX, CODO, 0))
    r = np.hypot(y, z)
    o.forma((r <= 15) & (np.abs(x) < 20), "bronce", -1)
    o.forma((r <= 16) & (np.abs(x) >= 18) & (np.abs(x) < 21), "laton")
    x, y, z = o.xyz((4, 1, 4), (BX, 0, 0))
    r2 = x * x + z * z
    A = o.forma((r2 <= 22 * 22) & (y > 51) & (y < 91), "bronce")
    s2 = np.broadcast_to(r2 <= 22 * 22, (L.m.shape[0], 1, L.m.shape[2]))[:, 0, :]
    for a in (51, 69, 87):
        o.engorda(s2, a, a + 4)
    for lado in ("frente", "atras", "der", "izq"):
        W, H = A.tam(lado)
        for u in (W // 2 - 10, W // 2 + 9):
            A.junta(lado, [(u, 4), (u, 17)], -2.4, 1.2), A.junta(lado, [(u - 5, 22), (u - 5, 35)], -2.4, 1.2)
        for v in (5, 16, 23, 34):
            remaches(A, lado, v, 3, None, 5)
        for v in (1, 19, 37):
            M = A.hoja(lado)
            M[v + 1, 1::4] = True
            A.tono(lado, M, -3)
    for sz in (1, -1):                                                # pistones chicos al frente y atrás
        o.caja(BX - 4, 57, sz * 23 - 3, BX + 4, 84, sz * 23 + 3, "hierro", 0, bisel=1, ejes="y")
        o.caja(BX - 2, 84, sz * 23 - 2, BX + 2, 96, sz * 23 + 2, "laton", 1)
        o.caja(BX - 5, 55, sz * 23 - 4, BX + 5, 58, sz * 23 + 4, "laton")
    patina(L, 12, 0.55, 6, 0.64, 0.12)
    o.ventana(BX - 22, 90, -22, BX + 22, 112, 22).tapete("arriba", 4, 4, 30, 24, 0.7, 3, grueso=1)
    piezas["Antebrazo"] = (L, (BX, CODO, 0))

    # ── vástago del pistón ──
    o = Obra(BX - 12, 34, -12, BX + 12, 80, 12, sem=35)
    x, y, z = o.xyz((2, 1, 2), (BX, 0, 0))
    P = o.forma((np.abs(x) + np.abs(z) <= 14) & (np.maximum(np.abs(x), np.abs(z)) <= 10) & (y > 36) & (y < 78), "hierro", 2)
    for lado in ("frente", "atras", "der", "izq"):
        for v in range(3, 42, 6):
            P.junta(lado, [(0, v), (19, v)], -2, 1)
    manchar(o.L, "oxido", ("hierro",), 4, 0.68, 3)
    piezas["Piston"] = (o.L, (BX, 56, 0))

    # ── el martillo: cabeza de piedra con dos caras de bronce ──
    o = Obra(BX - 32, 0, -46, BX + 32, 58, 40, sem=37)
    L = o.L
    Cs = []
    for z0, z1 in ((-40, -28), (22, 34)):
        C = o.caja(BX - 27, 3, z0, BX + 27, 49, z1, "bronce", bisel=2)
        Cs.append(C)
        for lado in ("der", "izq", "arriba"):
            remaches(C, lado, 2, 2, None, 4) if lado != "arriba" else None
            remaches_v(C, lado, 2, 3, None, 5), remaches_v(C, lado, 9, 3, None, 5)
    K = o.caja(BX - 13, 46, -13, BX + 13, 53, 13, "bronce", -1, bisel=1)
    o.caja(BX - 15, 49, -15, BX + 15, 52, 15, "laton", bisel=1)
    for C, lado in ((Cs[0], "frente"), (Cs[1], "atras")):
        C.sube(lado, marco(C.hoja(lado), 2, 2, 50, 42, 3), 1, "bronce", 1)
        for u in range(7, 50, 8):
            remaches(C, lado, 3, u, u + 1, 8, -3), remaches(C, lado, 42, u, u + 1, 8, -3)
        for v in range(8, 40, 8):
            remaches_v(C, lado, 3, v, v + 1, 8, -3), remaches_v(C, lado, 50, v, v + 1, 8, -3)
    patina(L, 12, 0.6, 8, 0.6, 0.1)
    # caras de golpe: piedra hundida con el símbolo grande
    for C, lado in ((Cs[0], "frente"), (Cs[1], "atras")):
        M = rect(C.hoja(lado), 8, 7, 38, 32)
        C.tallar(lado, M, 1, 0)
        C.pinta(lado, M, "piedraGris", 0)
        g = pegar(C.hoja(lado), glifo(23, 3, True), 15, 11)
        if lado == "frente":
            C.grabar(lado, g, "ambar", 1, PIEDRA)
        else:
            C.tallar(lado, g, 1, -3)
    S = o.caja(BX - 24, 6, -28, BX + 24, 46, 22, bisel=2, mordidas=12, tam=5, sem=1)
    for k, lado in enumerate(("der", "izq", "arriba", "abajo")):
        hiladas(S, lado, 14 if lado in ("der", "izq") else 18, (18, 30), 70 + k)
    S.hundir("der", S.r("der", -15, 14, 9, 38), 1)
    S.grabar("der", S.pon("der", glifo(19, 3, True), 6, 36), "ambar", 1, PIEDRA)
    S.hundir("izq", S.r("izq", -15, 14, 9, 38), 1)
    S.tallar("izq", S.pon("izq", glifo(19, 3, True), -13, 36), 1, -3)
    for k, (lado, u, v, du, dv, n) in enumerate((("der", 4, 0, 0.4, 1, 18), ("der", 46, 39, -0.3, -1, 12), ("izq", 30, 0, -0.3, 1, 16), ("arriba", 6, 0, 0.3, 1, 18))):
        S.grieta(lado, u, v, du, dv, n, 80 + k)
    # tierra en la base: se arrastra
    bajo = np.broadcast_to(o.xyz(1)[1] < 9, L.m.shape) & (L.m > 0)
    L.t[bajo] -= 1.5
    S.tapete("arriba", 0, 28, 20, 50, 0.75, 3), S.musgo("der", 30, 48, 0, 8, 0.75, 4, grueso=1), Cs[1].tapete("arriba", 30, 0, 54, 12, 0.7, 5, grueso=1)
    piezas["Puno"] = (L, (BX, 47, 0))
    return piezas


def eslabon():
    """Un eslabón de la cadena del puño (el juego lo repite)."""
    o = Obra(-6, -3, -9, 6, 3, 9, sem=39)
    o.caja(-6, -2, -9, 6, 2, 9, "hierro", 1, bisel=1)
    o.caja(-2, -2, -5, 2, 2, 5, None)
    manchar(o.L, "oxido", ("hierro",), 3, 0.62, 2)
    return o.L


def chimenea(alto, ancho=16, rota=False, sem=1):
    """Tubo con boca ancha; nace en (0, 0, 0)."""
    h = ancho // 2
    o = Obra(-h - 4, 0, -h - 4, h + 4, alto + 2, h + 4, sem=sem)
    L = o.L
    T = o.caja(-h, 0, -h, h, alto - 6, h, "bronce", bisel=4, ejes="y")
    for lado in ("frente", "atras", "der", "izq"):
        for v in range(10, alto - 8, 14):
            remaches(T, lado, v, 1, None, 3), T.junta(lado, [(0, v + 2), (ancho - 1, v + 2)], -2.2, 1)
    if rota:
        xx, yy, zz = o.xyz(1)
        e = escalones(40, 4, 4, sem, 3)
        L.m[np.broadcast_to(yy > alto - 9 + e[np.clip(xx + zz * 0.6 + 20, 0, 39).astype(int)], L.m.shape)] = AIRE
        o.caja(-h + 3, alto - 14, -h + 3, h - 3, alto + 2, h - 3, None)
        o.caja(-h + 3, alto - 15, -h + 3, h - 3, alto - 14, h - 3, "carbon")
    else:
        o.caja(-h - 2, alto - 8, -h - 2, h + 2, alto, h + 2, "laton", bisel=4, ejes="y")
        o.caja(-h + 3, alto - 6, -h + 3, h - 3, alto, h - 3, None)
        o.caja(-h + 3, alto - 7, -h + 3, h - 3, alto - 6, h - 3, "carbon")
    patina(L, 14, 0.6, sem, 0.6, 0.1, de=("bronce", "laton"))
    yy = o.xyz(1)[1]
    manchar(L, "carbon", METAL, 4, 0.45, sem + 3, np.broadcast_to(yy > alto - 12, L.m.shape))
    return L


def arbol():
    """Arbolito que echó raíces en el hombro roto."""
    o = Obra(-84, 138, -34, -22, 182, 30, sem=51)
    L = o.L
    r = np.random.default_rng(51)
    for b in ((-56, 146, 2, -50, 154, 8), (-58, 152, 1, -52, 160, 7), (-60, 158, 2, -55, 166, 7), (-55, 160, 0, -44, 164, 4), (-66, 162, 4, -58, 165, 8)):
        o.caja(*b, "madera")
    # raíces sobre la piedra
    for b in ((-62, 146, 4, -56, 148, 6), (-50, 146, 2, -40, 148, 4), (-54, 146, 8, -52, 148, 18), (-52, 146, -10, -50, 148, 2), (-46, 146, -31, -44, 148, -10),
              (-46, 138, -32, -44, 146, -30), (-40, 146, 3, -38, 148, 12)):
        o.caja(*b, "madera", -1)
    for b, bi in (((-70, 162, -10, -44, 176, 14), 4), ((-78, 158, -2, -64, 168, 12), 3), ((-58, 165, -14, -46, 174, 0), 3), ((-62, 172, -6, -48, 180, 10), 3), ((-58, 160, 10, -44, 170, 22), 3)):
        o.caja(*b, "musgo", 0, bisel=bi)
    hojas = L.m == NUM["musgo"]
    L.t[hojas] = (np.kron(r.integers(-2, 3, (32, 23, 33)), np.ones((2, 2, 2)))[:L.m.shape[0], :L.m.shape[1], :L.m.shape[2]])[hojas]
    for k in range(9):                                                # hilos que cuelgan
        x, z, n = int(r.integers(-76, -40)), int(r.integers(-12, 20)), int(r.integers(4, 10))
        col = L.m[x - o.o[0], :, z - o.o[2]]
        ys = np.nonzero(col == NUM["musgo"])[0]
        if len(ys):
            y0 = ys.min()
            L.m[x - o.o[0], max(0, y0 - n):y0, z - o.o[2]] = NUM["musgo"]
            L.t[x - o.o[0], max(0, y0 - n):y0, z - o.o[2]] = -1
    return L


def munon():
    """Lo que quedó del hombro izquierdo: medio tambor roto, dos vigas, un resorte, cables y lianas."""
    hy = HOMBRO[0]
    o = Obra(-108, 88, -26, -54, 150, 26, sem=45)
    L = o.L
    x, y, z = o.xyz((1, 4, 4), (0, hy, 0))
    r2 = y * y + z * z
    o.forma((r2 <= 20 * 20) & (r2 > 12 * 12) & (x > -74) & (x < -58) & ~((y < 0) & (z < 4)) & ~((x < -68) & (y > 8) & (z > 0)), "bronce", -1)
    o.forma((r2 <= 12 * 12) & (x > -62) & (x < -58), "hierro", -2)
    xx, yy, zz = o.xyz((1, 2, 2), (0, hy, 0))
    o.forma((yy * yy + zz * zz <= 6 * 6) & (xx > -86) & (xx < -58), "hierro", 1)               # el eje pelón
    patina(L, 8, 0.6, 3, 0.6, 0.15)
    for b in ((-104, 140, 8, -58, 146, 14), (-104, 131, 8, -98, 140, 14), (-92, 119, -16, -58, 125, -10)):   # vigas
        V = o.caja(*b, "hierro", 0)
    o.caja(-100, 142, 9, -62, 144, 15, "hierro", -2), o.caja(-88, 121, -17, -62, 123, -9, "hierro", -2)
    for k in range(5):                                                # resorte
        yb = 114 - 4 * k
        o.caja(-93, yb, -18, -85, yb + 2, -10, "hierro", 1 if k % 2 else 0)
        o.caja(-91, yb, -16, -87, yb + 2, -12, None)
        o.caja(-87 if k % 2 else -93, yb + 2, -18 if k % 2 else -12, -85 if k % 2 else -91, yb + 4, -16 if k % 2 else -10, "hierro", -1)
    o.caja(-95, 92, -19, -83, 96, -9, "bronce", 0)                    # el gancho que aún cuelga
    for b in ((-67, 96, 2, -65, 122, 4), (-73, 106, 9, -71, 124, 11), (-82, 106, 9, -73, 108, 11), (-82, 100, 9, -80, 108, 11), (-63, 108, -8, -61, 120, -6)):   # cables
        o.caja(*b, "hierro", -2)
    for b in ((-67, 94, 2, -65, 96, 4), (-82, 98, 9, -80, 100, 11), (-63, 106, -8, -61, 108, -6)):
        o.caja(*b, "celeste")
    manchar(L, "oxido", ("hierro",), 4, 0.55, 5)
    patina(L, 5, 0.5, 9, 0.7)
    Vg = o.ventana(-104, 140, 8, -58, 146, 14)
    Vg.tapete("arriba", 4, 0, 30, 6, 0.8, 3, grueso=1)
    lianas(o, -102, -78, 9, 13, 140, 26, 4, 21), lianas(o, -76, -62, -15, -11, 119, 14, 2, 22)
    return L


def puerta():
    """Media reja redonda del horno (la derecha del jefe; la otra es su espejo): aro de hierro y barrotes; el corazón se ve entre ellos."""
    cx, cy = HORNO
    o = Obra(0, cy - 24, FZ - 8, 26, cy + 24, FZ + 2, sem=27)
    L = o.L
    x, y, z = o.xyz((2, 2, 1), (cx, cy, 0))
    r = np.hypot(x, y)
    xx, yy, zz = o.xyz(1, (cx, cy, 0))
    aro = (r > 16) & (r <= 20) & (x > 0) & (z > FZ - 4) & (z < FZ)
    o.forma(aro, "hierro", 1)
    o.forma(aro & (r > 18) & (z < FZ - 3), "hierro", 3)
    for a, b in ((4, 7), (11, 14)):                                   # barrotes
        o.forma((xx > a) & (xx < b) & (r <= 17) & (zz > FZ - 3) & (zz < FZ - 1), "hierro", 2)
    o.forma((xx > 0) & (xx < 17) & (np.abs(yy) > 10) & (np.abs(yy) < 13) & (r <= 17) & (zz > FZ - 2) & (zz < FZ), "hierro", 0)   # travesaños
    o.caja(0, cy - 1, FZ - 4, 5, cy + 1, FZ - 2, "hierro", 3)          # pasador
    o.caja(17, cy - 4, FZ - 6, 21, cy + 4, FZ - 3, "laton", bisel=1)   # bisagra
    manchar(L, "oxido", ("hierro",), 4, 0.68, 3)
    return L


def fogon():
    """El corazón del horno: núcleo de luz en gradas, blanco al centro y ámbar alrededor."""
    cx, cy = HORNO
    o = Obra(-18, cy - 18, FZ + 2, 18, cy + 18, FZ + 10, sem=6)
    x, y, z = o.xyz((2, 2, 1), (cx, cy, 0))
    d, s = np.maximum(np.abs(x), np.abs(y)), np.abs(x) + np.abs(y)
    o.forma((d <= 14) & (s <= 20) & (z > FZ + 5) & (z < FZ + 9), "ambar")
    o.forma((d <= 6) & (s <= 8) & (z > FZ + 4) & (z < FZ + 9), "ambarClaro")
    return o.L


def _pon(o, x0, y0, z0, x1, y1, z1, mat, tono=0):
    """Caja que sólo llena lo que está vacío y cabe en el lienzo."""
    L = o.L
    a = np.clip(np.array(o.g(x0, y0, z0, x1, y1, z1)).reshape(2, 3), 0, L.m.shape)
    z = np.s_[a[0, 0]:a[1, 0], a[0, 1]:a[1, 1], a[0, 2]:a[1, 2]]
    libre = L.m[z] == AIRE
    L.m[z] = np.where(libre, NUM[mat], L.m[z])
    L.t[z] = np.where(libre, tono, L.t[z])


def lianas(o, x0, x1, z0, z1, y, largo=18, cuantas=5, sem=0, corto=0.4):
    """Lianas que cuelgan al aire desde la altura y, repartidas en x0..x1 × z0..z1: hilos de 2 cubitos con hojitas."""
    r = np.random.default_rng(sem + 400)
    for k in range(cuantas):
        x = int(r.integers(x0, max(x0 + 1, x1 - 1))) // 2 * 2
        z = int(r.integers(z0, max(z0 + 1, z1 - 1))) // 2 * 2
        n = max(4, int(largo * r.uniform(corto, 1.0)) // 2 * 2)
        for j in range(0, n, 2):
            t = 2 if j >= n - 2 else int(r.integers(-1, 2))
            _pon(o, x, y - 2 - j, z, x + 2, y - j, z + 2, "musgo", t)
            if 2 < j < n - 2 and r.random() < 0.38:
                dx, dz = ((2, 0), (-2, 0), (0, 2), (0, -2))[int(r.integers(4))]
                _pon(o, x + dx, y - 2 - j, z + dz, x + dx + 2, y - j, z + dz + 2, "musgo", int(r.integers(0, 3)))


def desgarron(P, lado, a0, b0, a1, b1, sem=4, prof=5, fondo="hierro"):
    """Placa arrancada: hueco de orilla quebrada que deja ver el fondo oscuro. Regresa el dibujo del hueco."""
    M = P.r(lado, a0, b0, a1, b1)
    q = escalones(M.shape[1] + 12, 5, 3, sem, 2)
    for u in range(M.shape[1]):
        col = np.nonzero(M[:, u])[0]
        if len(col):
            M[:max(0, col[0] + q[u] + 3), u] = False
            M[col[-1] - q[u + 9] - 2:, u] = False
    P.tallar(lado, M, prof, 0)
    P.pinta(lado, M, fondo, -2)
    return M


def placa_suelta():
    """La placa de la panza que se escurrió: cuelga chueca de un remache y se cae al empezar la fase 2."""
    o = Obra(34, 74, -58, 66, 106, -46, sem=17)
    P = o.caja(38, 80, -54, 60, 102, -51, "bronce", bisel=1)
    o.caja(54, 80, -54, 60, 85, -51, None)
    remaches(P, "frente", 2, 2, None, 5), remaches(P, "frente", 19, 2, None, 5)
    remaches_v(P, "frente", 2, 6, 18, 5), remaches_v(P, "frente", 19, 6, 18, 5)
    P.junta("frente", [(11, 3), (11, 18)], -2.4, 1.2)
    patina(o.L, 8, 0.6, 4, 0.6, 0.2)
    o.caja(39, 98, -55, 42, 101, -54, "laton", 2)                     # el remache que aguanta
    return o.L


def arco(largo=24, sem=1, mat="ambar"):
    """Un rayo de electricidad en zigzag de cubos de luz: nace en (0, 0, 0) y sube `largo`. Se repite girado entre los trozos de chatarra."""
    o = Obra(-9, 0, -3, 9, largo, 3, sem=sem)
    r = np.random.default_rng(sem)
    x = -1
    for k, y in enumerate(range(0, largo, 3)):
        if k % 2 == 1 and y < largo - 3:
            x2 = int(np.clip(x + int(r.choice((-4, 4))), -8, 5))
            o.caja(min(x, x2), y, -1, max(x, x2) + 3, y + 3, 2, mat)
            x = x2
        else:
            o.caja(x, y, -1, x + 3, y + 3, 2, mat)
    return o.L


def hacia(a, b):
    """Giro (x, y, z) que apunta de `a` a `b` una pieza hecha a lo largo de +Y."""
    d = np.array(b, float) - np.array(a, float)
    d /= np.linalg.norm(d)
    gz = -np.arcsin(np.clip(d[0], -1, 1))
    gx = np.arctan2(d[2], d[1])
    return (float(np.degrees(gx)), 0.0, float(np.degrees(gz)))


AX = -108   # eje del brazo de chatarra (cuelga, ya armado, a la izquierda del muñón)


def chatarra():
    """El brazo que se arma en la fase 2 con chatarra que flota: hombrera de piedra, brazo (un tambor de columna ensartado en una viga),
    antebrazo (tubo de caldera entre dos vigas), palma con boca de cañón y tres dedos de garra; más un cubo y una placa sueltos para repetir alrededor."""
    piezas = {}
    # ── hombrera: un bloque como el del otro hombro, que ya trae encendido su símbolo ──
    o = Obra(AX - 28, 146, -28, AX + 28, 178, 28, sem=81)
    S = o.caja(AX - 22, 152, -22, AX + 22, 170, 22, bisel=2, mordidas=18, tam=5, sem=3)
    for k, lado in enumerate(("frente", "atras", "izq", "der", "arriba")):
        hiladas(S, lado, 10 if lado != "arriba" else 20, (18, 30), 90 + k)
    S.hundir("frente", S.r("frente", AX - 10, 153, AX + 10, 169), 1)
    S.grabar("frente", S.pon("frente", glifo(15, 3), AX + 7, 169), "ambar", 1, PIEDRA)
    S.hundir("izq", S.r("izq", -10, 153, 10, 169), 1)
    S.grabar("izq", S.pon("izq", glifo(15, 3), -8, 169), "ambar", 1, PIEDRA)
    o.caja(AX - 14, 170, -14, AX + 14, 174, 14, bisel=2, mordidas=5, tam=3, sem=5)
    for sz in (1, -1):
        o.esquinero((AX - 22, 152, -22, AX + 22, 170, 22), (-1, 1, sz), 13, 2, 4, "laton", sem=sz + 3)
    S.grieta("frente", 6, 0, 0.4, 1, 14, 3), S.grieta("atras", 20, 0, 0.3, 1, 14, 4)
    S.tapete("arriba", 4, 4, 30, 30, 0.7, 4, grueso=1), S.musgo("atras", 6, 26, 0, 8, 0.75, 6, grueso=1)
    lianas(o, AX + 6, AX + 20, -24, -22, 152, 6, 2, 31)
    piezas["ChatarraHombro"] = (o.L, (AX + 10, 154, 0))

    # ── brazo: un tambor de columna del templo ensartado en una viga, con una placa de caldera amarrada ──
    o = Obra(AX - 22, 100, -22, AX + 22, 152, 22, sem=83)
    L = o.L
    x, y, z = o.xyz((2, 1, 2), (AX, 0, 0))
    r2 = x * x + z * z
    Cl = o.forma((r2 <= 12 * 12) & (y > 108) & (y < 142), "piedraGris")
    L.despostillar(Cl.c, 9, 4, 3)
    for lado in ("frente", "atras", "der", "izq"):
        M = Cl.hoja(lado)
        for u in (3, 10, 17):
            rect(M, u, 8, 3, 20)
        Cl.tallar(lado, M, 1, -2)
        Cl.grieta(lado, 6 + 3 * len(lado), 0, 0.3, 1, 12, len(lado))
    s2 = np.broadcast_to(r2 <= 12 * 12, (L.m.shape[0], 1, L.m.shape[2]))[:, 0, :]
    o.engorda(s2, 108, 113, "bronce"), o.engorda(s2, 137, 142, "bronce")
    Vn = o.ventana(AX - 13, 108, -13, AX + 13, 142, 13)
    for lado in ("frente", "atras", "der", "izq"):
        remaches(Vn, lado, 2, 2, None, 4), remaches(Vn, lado, 31, 2, None, 4)
    Vg = o.caja(AX - 4, 102, -4, AX + 4, 108, 4, "hierro", 0)
    o.caja(AX - 4, 142, -4, AX + 4, 150, 4, "hierro", 0)
    for yb in (102, 147):
        o.caja(AX - 7, yb, -7, AX + 7, yb + 3, 7, "hierro", 1)
    Pa = o.caja(AX - 19, 112, -10, AX - 13, 138, 10, "bronce", bisel=1)               # placa por fuera
    remaches(Pa, "izq", 2, 2, None, 5), remaches(Pa, "izq", 23, 2, None, 5)
    Pa.junta("izq", [(10, 0), (10, 25)], -2.4, 1.2), remaches_v(Pa, "izq", 8, 5, 22, 5), remaches_v(Pa, "izq", 13, 5, 22, 5)
    o.caja(AX + 8, 118, -19, AX + 17, 127, -11, "laton", bisel=1)                     # dado de latón
    o.caja(AX + 8, 127, -16, AX + 10, 144, -14, "hierro", -2), o.caja(AX + 8, 144, -16, AX + 10, 146, -14, "celeste")
    patina(L, 8, 0.6, 4, 0.6, 0.15)
    manchar(L, "oxido", ("hierro",), 4, 0.6, 5)
    Cl.musgo("atras", 4, 18, 5, 10, 0.8, 7, grueso=1)
    piezas["ChatarraBrazo"] = (L, (AX, 148, 0))

    # ── antebrazo: tubo de caldera entre dos vigas, con un sillar por delante ──
    o = Obra(AX - 24, 40, -24, AX + 24, 88, 24, sem=85)
    L = o.L
    x, y, z = o.xyz((4, 1, 4), (AX, 0, 0))
    r2 = x * x + z * z
    Tb = o.forma((r2 <= 14 * 14) & (y > 46) & (y < 76), "bronce")
    s2 = np.broadcast_to(r2 <= 14 * 14, (L.m.shape[0], 1, L.m.shape[2]))[:, 0, :]
    for a in (46, 60, 72):
        o.engorda(s2, a, a + 4)
    for lado in ("frente", "atras", "der", "izq"):
        W, H = Tb.tam(lado)
        Tb.junta(lado, [(W // 2 + 4, 4), (W // 2 + 4, 13)], -2.4, 1.2), Tb.junta(lado, [(W // 2 - 5, 18), (W // 2 - 5, 25)], -2.4, 1.2)
        for v in (5, 12, 19, 24):
            remaches(Tb, lado, v, 2, None, 5)
    o.caja(AX - 21, 44, -4, AX - 16, 84, 4, "hierro", 0), o.caja(AX + 16, 42, -4, AX + 21, 72, 4, "hierro", 1)
    o.caja(AX - 4, 76, -4, AX + 4, 86, 4, "hierro", 2)                                # vástago
    Dr = o.caja(AX - 8, 48, -22, AX + 8, 70, -15, bisel=1, mordidas=6, tam=3, sem=4)  # sillar
    Dr.hundir("frente", Dr.r("frente", AX - 5, 51, AX + 5, 67), 1)
    Dr.grabar("frente", rect(Dr.hoja("frente"), 6, 8, 4, 6), "ambar", 1, PIEDRA)
    patina(L, 8, 0.6, 6, 0.6, 0.15)
    manchar(L, "oxido", ("hierro",), 4, 0.6, 7)
    piezas["ChatarraAntebrazo"] = (L, (AX, 96, 0))

    # ── palma: bloque de bronce con la boca del cañón hacia abajo ──
    o = Obra(AX - 22, 18, -22, AX + 22, 50, 22, sem=87)
    P = o.caja(AX - 15, 28, -15, AX + 15, 40, 15, "bronce", bisel=2)
    o.caja(AX - 16, 32, -16, AX + 16, 36, 16, "laton", bisel=1)
    o.caja(AX - 6, 40, -6, AX + 6, 46, 6, "hierro", 1)
    for lado in ("frente", "atras", "der", "izq"):
        remaches(P, lado, 1, 3, None, 4), remaches(P, lado, 10, 3, None, 4)
    Bq = o.caja(AX - 10, 24, -10, AX + 10, 28, 10, "laton", bisel=1)
    M = rect(Bq.hoja("abajo"), 3, 3, 14, 14)
    Bq.hundir("abajo", M, 1)
    i, _ = Bq.donde("abajo", M, -1)
    o.L.m[i] = NUM["ambar"]
    i, _ = Bq.donde("abajo", rect(Bq.hoja("abajo"), 7, 7, 6, 6), -1)
    o.L.m[i] = NUM["ambarClaro"]
    patina(o.L, 5, 0.6, 8, 0.66, 0.1, de=("bronce", "laton"))
    piezas["GarraPalma"] = (o.L, (AX, 44, 0))

    # ── dedo de garra (nudillo en el origen; sale hacia −Z, baja y remata en una uña hacia adentro) ──
    o = Obra(-8, -32, -26, 8, 10, 6, sem=89)
    o.caja(-3, -2, -12, 3, 5, 0, "hierro", 1)
    o.caja(-5, -4, -5, 5, 6, 3, "laton", bisel=1)
    D = o.caja(-4, -16, -18, 4, 6, -10, "bronce", bisel=1)
    remaches_v(D, "frente", 1, 2, None, 5), remaches_v(D, "frente", 6, 2, None, 5)
    D.junta("frente", [(0, 11), (7, 11)], -2.4, 1.2)
    o.caja(-3, -24, -16, 3, -16, -9, "hierro", 2)
    o.caja(-2, -30, -12, 2, -24, -6, "laton", 1)
    patina(o.L, 5, 0.6, 3, 0.66, 0.1)
    manchar(o.L, "oxido", ("hierro",), 3, 0.62, 2)
    piezas["GarraDedo"] = (o.L, (0, 0, 0))

    # ── sueltos que giran alrededor ──
    o = Obra(-9, -9, -9, 9, 9, 9, sem=91)
    Cb = o.caja(-7, -7, -7, 7, 7, 7, bisel=1, mordidas=5, tam=3, sem=1)
    for lado in ("frente", "der", "arriba", "atras", "izq"):
        Cb.junta(lado, [(6, 0), (6, 13)], -2, 0.8)
    o.caja(-7, 3, -8, 1, 7, -7, "laton"), o.caja(3, -7, 7, 7, 0, 8, "bronce"), o.caja(7, -3, -4, 8, 3, 4, "bronce", 1)
    Cb.tapete("arriba", 0, 0, 8, 8, 0.8, 2, grueso=1)
    piezas["ChatarraCubo"] = (o.L, (0, 0, 0))
    o = Obra(-12, -14, -3, 12, 14, 3, sem=93)
    Pq = o.caja(-10, -12, -1, 10, 12, 2, "bronce", bisel=1)
    o.caja(4, -12, -1, 10, -6, 2, None)
    for lado in ("frente", "atras"):
        remaches(Pq, lado, 2, 2, None, 4), remaches(Pq, lado, 21, 2, None, 4), Pq.junta(lado, [(10, 3), (10, 20)], -2.4, 1.2)
    patina(o.L, 6, 0.6, 9, 0.58, 0.2)
    piezas["ChatarraPlaca"] = (o.L, (0, 0, 0))
    return piezas


def llamas():
    """Fase 2: (a) lenguas de fuego que salen de la boca abierta del horno; (b) las chimeneas echan lumbre en gradas."""
    cx, cy = HORNO
    r = np.random.default_rng(7)
    o = Obra(-22, cy - 4, FZ - 12, 22, cy + 34, FZ - 4, sem=6)
    for x in range(-16, 16, 2):
        h = int((28 - 1.3 * abs(x + 1)) * r.uniform(0.55, 1.0))
        y0 = cy + 2 + int(abs(x + 1) * 0.5) // 2 * 2
        for yb in range(y0, y0 + h, 2):
            f = (yb - y0) / max(6, h)
            o.caja(x, yb, FZ - 9 if f < 0.6 else FZ - 8, x + 2, yb + 2, FZ - 7 if f < 0.6 else FZ - 6, "ambarClaro" if f < 0.3 and abs(x) < 9 else "ambar")
    horno = o.L
    o = Obra(16, 158, 34, 62, 212, 60, sem=8)
    for (ccx, ccz, top, h) in ((48, 46, 178, 5), (28, 47, 168, 4)):
        dx = 0
        for k, w in enumerate((h, h, h + 1, h, h - 1, h - 2, h - 2, h - 3, h - 4, 1)):
            w = max(1, w)
            y0 = top - 6 + 3 * k
            if k > 3:
                dx += int(r.integers(-1, 2))
            o.caja(ccx - w + dx, y0, ccz - w, ccx + w + dx, y0 + 3, ccz + w, "ambar")
            if w > 2 and k < 6:
                o.caja(ccx - w + 2 + dx, y0, ccz - w - 0, ccx + w - 2 + dx, y0 + 3, ccz + w + 0, "ambarClaro")
    return horno, o.L


def hacer(carpeta):
    M = Modelo("JefeAutomata", E)
    M.pieza("Cadera", "", (0, 48, 0), cadera())
    P = pierna()
    for q, s in (("D", 1), ("I", -1)):
        for n, (l, a) in P.items():
            M.pieza(f"{n}{q}", {"Pierna": "Cadera", "Pie": f"Pierna{q}"}[n], (a[0] * s, a[1], a[2]), l, espejo=s < 0)
    M.pieza("EngraneCintura", "Cadera", (0, CIN, 0), engrane(46, 16, 8, 6, 9, eje=1, calado=False, sem=3, paso=2), en=(0, CIN, 0))
    T, costuras = torso()
    M.pieza("Torso", "Cadera", (0, 60, 0), T)
    M.pieza("Sobrecarga", "Torso", (0, 60, 0), costuras, fase=2)
    M.pieza("PlacaSuelta", "Torso", (40, 100, -52), placa_suelta(), giro=(0, -33, -16), fase=1)
    M.pieza("EngranePecho", "Torso", (HORNO[0], HORNO[1], FZ - 2), engrane(25, 12, 4, 5, eje=2, sem=7, agujero=21, masa=1, verde=0.82), en=(HORNO[0], HORNO[1], FZ - 2))
    PU = puerta()
    M.pieza("PuertaD", "Torso", (21, HORNO[1], FZ - 2), PU)
    M.pieza("PuertaI", "Torso", (-21, HORNO[1], FZ - 2), PU, espejo=True)
    M.pieza("Fogon", "Torso", (HORNO[0], HORNO[1], FZ + 7), fogon())
    llama_horno, llama_chimeneas = llamas()
    M.pieza("LlamaradaHorno", "Torso", (HORNO[0], HORNO[1], FZ - 7), llama_horno, fase=2)
    M.pieza("LlamaradaChimeneas", "Torso", (40, 176, 46), llama_chimeneas, fase=2)
    M.pieza("EngraneEspalda", "Torso", (-22, 92, 58), engrane(26, 12, 6, 5, eje=2, sem=8, rayos=3), en=(-22, 92, 58))
    M.pieza("Cabeza", "Torso", (0, 140, -22), cabeza())
    M.pieza("Mandibula", "Cabeza", (0, 141, -26), mandibula())
    M.pieza("Ojo", "Cabeza", (0, 157, -52), ojo())
    M.pieza("OjoRojo", "Ojo", (0, 157, -67), ojo_rojo(), fase=2)
    for n, (l, a) in antenas().items():
        M.pieza(n, "Cabeza", a, l)
    for n, (l, a) in brazo().items():
        M.pieza(f"{n}D", {"Brazo": "Torso", "Antebrazo": "BrazoD", "Piston": "AntebrazoD", "Puno": "PistonD"}[n], a, l)
    M.pieza("Eslabon", "PistonD", (BX, 60, 0), eslabon(), en=(BX, 60, 0), clonar=True)
    G = engrane(20, 10, 6, 5, eje=0, sem=5)
    M.pieza("EngraneHombroD", "BrazoD", (BX + 31, HOMBRO[0], 0), G, en=(BX + 31, HOMBRO[0], 0))
    M.pieza("EngraneMunon", "MunonI", (-80, HOMBRO[0], 0), G, en=(-80, HOMBRO[0], 0), giro=(0, 0, 13))
    GC = engrane(12, 8, 5, 4, eje=0, sem=6, calado=False)
    M.pieza("EngraneCodoD", "AntebrazoD", (BX + 23, CODO, 0), GC, en=(BX + 23, CODO, 0))
    M.pieza("MunonI", "Torso", (-58, HOMBRO[0], 0), munon())
    M.pieza("Arbol", "Torso", (-53, 146, 5), arbol())
    for k, (x, z, alto, ancho, rota) in enumerate(((48, 46, 60, 16, False), (28, 47, 50, 14, False), (68, 45, 40, 14, True))):
        M.pieza(f"Chimenea{'ABC'[k]}", "Torso", (x, 126, z), chimenea(alto, ancho, rota, sem=70 + k), en=(x, 118, z), giro=(6, 0, -9) if rota else (0, 0, 0))

    # ── fase 2: el brazo de chatarra, armado y colgando (el juego lo trae volando desde la arena) ──
    C = chatarra()
    f2 = dict(fase=2)
    M.pieza("ChatarraHombro", "MunonI", C["ChatarraHombro"][1], C["ChatarraHombro"][0], giro=(0, 0, 7), **f2)
    M.pieza("ChatarraBrazo", "MunonI", C["ChatarraBrazo"][1], C["ChatarraBrazo"][0], **f2)
    M.pieza("ChatarraEngrane", "ChatarraBrazo", (AX, 96, 0), GC, en=(AX, 96, 0), giro=(0, 90, 0), **f2)
    M.pieza("ChatarraAntebrazo", "ChatarraBrazo", (AX, 96, 0), C["ChatarraAntebrazo"][0], **f2)
    M.pieza("GarraPalma", "ChatarraAntebrazo", C["GarraPalma"][1], C["GarraPalma"][0], **f2)
    for k in range(3):
        q = np.radians(120 * k)
        a = (AX - 15 * np.sin(q), 33, -15 * np.cos(q))
        M.pieza(f"GarraDedo{k + 1}", "GarraPalma", a, C["GarraDedo"][0], en=a, giro=(0, 120 * k, 0), **f2)
    for k, (padre, en, giro) in enumerate((("ChatarraBrazo", (AX - 40, 122, 10), (20, 30, 10)), ("ChatarraAntebrazo", (AX + 36, 66, 16), (0, 45, 25)),
                                           ("ChatarraAntebrazo", (AX - 38, 40, -14), (30, 10, 0)))):
        M.pieza(f"ChatarraCubo{k + 1}", padre, en, C["ChatarraCubo"][0], en=en, giro=giro, **f2)
    for k, (padre, en, giro) in enumerate((("ChatarraAntebrazo", (AX - 40, 78, -4), (0, 70, 12)), ("ChatarraBrazo", (AX + 6, 122, 30), (10, -30, 20)))):
        M.pieza(f"ChatarraPlaca{k + 1}", padre, en, C["ChatarraPlaca"][0], en=en, giro=giro, **f2)
    A1, A2 = arco(20, 1), arco(30, 2)
    for k, (padre, l, a, b) in enumerate((("MunonI", A2, (-70, 132, -4), (-98, 126, -8)), ("MunonI", A2, (-62, 144, -14), (-88, 160, -16)),
                                          ("ChatarraBrazo", A2, (AX + 3, 110, -10), (AX - 3, 80, -12)), ("GarraPalma", A1, (AX, 26, 0), (AX, 6, 0)),
                                          ("ChatarraBrazo", A2, (AX - 12, 110, 4), (AX - 40, 122, 10)), ("ChatarraAntebrazo", A1, (AX - 20, 62, 0), (AX - 38, 46, -12)))):
        M.pieza(f"Arco{k + 1}", padre, a, l, en=a, giro=hacia(a, b), **f2)
    return M.exportar(carpeta)


if __name__ == "__main__":
    f = hacer(next((a for a in sys.argv[1:] if not a.startswith("-")), "sal"))
    if "-v" in sys.argv:
        for z in f["piezas"]:
            print(f"  {z['nombre']:18s} {z['triangulos']:6d}")
