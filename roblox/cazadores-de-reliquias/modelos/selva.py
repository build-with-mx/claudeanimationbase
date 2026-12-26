"""La selva en pixel art para «Cazadores de Reliquias»: UN modelo, `Selva` (orillas del terreno, agua, bosque, campamentos y piso).

Uso: selva.py [carpeta] [Pieza,Pieza…]
Mismas reglas que naturaleza.py y ruinas.py: bloques gordos, el relieve se PINTA, y varias partes (giradas o repetidas) hacen UNA pieza
(exportador `Mod` de ruinas.py). Medidas en cubitos: 8 = 1 stud. Frente −Z, piso y = 0; las piezas de pared tienen la espalda en z = 0.
"""
import sys
import numpy as np
from taller import *
import naturaleza as N
import ruinas as R
from ruinas import Mod, P_, sillares, grieta, mugre, escurre, tapete, tablas, herraje, gordo, tonos_hoja, CUATRO, resumen

for _n, _m in {
    # tierra café cálida con sombras vino
    "tierraS": Material(["#2A1220", "#43192A", "#5C2828", "#783C25", "#93552C", "#AD7039", "#C68D4F", "#DCAC6C"], 4, ruido=0.6),
    "junco": Material(["#1C3014", "#2B4719", "#40611F", "#587C27", "#749932", "#95B746", "#B8D166", "#D9E890"], 3, ruido=0.4, filo=0.7),
    "bambu": Material(["#2A3A12", "#41541A", "#5C7322", "#7C932C", "#9DB23C", "#BECD58", "#DCE384", "#F2F3B4"], 4, ruido=0.4, filo=0.9),
    "morado": Material(["#1E0C33", "#34144F", "#4E2070", "#6C2F92", "#8C45B2", "#AC68CE", "#CC96E4", "#E8C8F6"], 3, ruido=0.5),
    "florR": Material(["#5E0E0A", "#931A0C", "#C82F10", "#EE5418", "#FF7E2A", "#FFAA50", "#FFD68C"], 3, ruido=0.4),
    "huesoA": Material(["#343A55", "#4B5472", "#667290", "#8591AB", "#A5B1C4", "#C4CFD9", "#DFE7EA", "#F5F9F6"], 4, ruido=0.6),
    "musgoG": Material(["#2F3F44", "#465A5C", "#607875", "#7E968E", "#9DB3A6", "#BDCEBE", "#DAE5D4"], 3, ruido=0.5, filo=0.6),
    "miel": Material(["#34180E", "#532813", "#753E1A", "#995722", "#BB7530", "#D69546", "#EBB768", "#F9D892"], 4, ruido=0.6),
    "oxido": Material(["#22100E", "#3E1D14", "#5E2D18", "#80421E", "#A05C2A", "#BC7C40", "#D39E60"], 3, 0.15, 0.7, 0.7),
    "arena": Material(["#5E4420", "#7F6130", "#A18044", "#BE9E5C", "#D6BA7A", "#E9D39C", "#F6E8C2", "#FFF8E2"], 4, ruido=0.6),
    "platano": Material(["#3A4A10", "#56681A", "#788826", "#9CA832", "#BEC646", "#DADF68", "#F0F094"], 3, ruido=0.4),
    "vidrio": Material(["#1E3A4A", "#2E5668", "#447888", "#629CA8", "#8AC0C6", "#B8E0E0", "#E4F8F4"], 3, 0.1, 0.4, 0.3, 1.2),
    "cobre": Material(["#3A1408", "#5E240C", "#863A12", "#AE561C", "#CE762E", "#E69A4C", "#F8C47C"], 3, 0.25, 0.5, 0.5, 1.1),
    "azulVela": Material(luz="#7FD0FF", derrame=3, fuerza=0.45),
    "brasaOjo": Material(luz="#FF8A1E", derrame=3, fuerza=0.5),
    "caldoN": Material(luz="#FF9A1C", derrame=2, fuerza=0.4),
}.items():
    material(_n, _m)

IDX = {l: i for i, l in enumerate(LADOS)}
TODOS = tuple(LADOS)


class Z(R.Lz):
    """Lienzo por rangos: ocupa [x0, x1) × [y0, y1) × [z0, z1) en cubitos ya centrados (x, z desde el centro; y desde el piso).
    dy: lo sube una fracción de cubito. veo: máscara de bits de las caras que sí se dibujan (láminas)."""
    def __init__(self, x0, x1, y0, y1, z0, z1, sem=1, k=1.0, dy=0.0):
        Lienzo.__init__(self, int(x1 - x0), int(y1 - y0), int(z1 - z0), (x0, y0 + dy, z0), sem)
        self.cx, self.cy, self.cz = -int(x0), -int(y0), -int(z0)
        self.oculto, self.k = {}, k
        self.prot = np.zeros(self.m.shape, bool)
        self.r = np.random.default_rng(sem)
        self.veo = None

    def hornear(self):
        c = super().hornear()
        if self.veo is not None:
            for lado, i in IDX.items():
                vis, j, col, me, ru = c[lado]
                c[lado] = (vis & (((self.veo >> i) & 1) > 0), j, col, me, ru)
        return c

    def sin(self, *lados):
        for l in lados:
            self.esconder(l, np.ones(self.m.shape, bool))
        return self

    def sin_piso(self):
        M = np.zeros(self.m.shape, bool)
        M[:, :self.cy + 1, :] = True
        self.esconder("abajo", M)
        return self

    def xyz(self):
        """Coordenadas centradas de cada cubito (rejillas abiertas)."""
        n = self.m.shape
        return np.ogrid[-self.cx:n[0] - self.cx, -self.cy:n[1] - self.cy, -self.cz:n[2] - self.cz]

    def lam(self, eje, k, rects, mat="hoja", lados=None):
        """Lámina de un cubito de grueso en el plano `eje` = k (centrado) que sólo enseña sus dos caras grandes.
        rects: (a0, b0, a1, b1, tono) centrados; eje 2 → (x, y); eje 0 → (z, y); eje 1 → (x, z)."""
        if self.veo is None:
            self.veo = np.full(self.m.shape, 63, np.uint8)
        b = N.bits(*(lados or {2: ("frente", "atras"), 0: ("der", "izq"), 1: ("arriba", "abajo")}[eje]))
        for a0, b0, a1, b1, t in rects:
            q = {2: (a0, b0, k, a1, b1, k + 1), 0: (k, b0, a0, k + 1, b1, a1), 1: (a0, k, b0, a1, k + 1, b1)}[eje]
            g = self.b(*q)
            z = np.s_[max(0, g[0]):g[3], max(0, g[1]):g[4], max(0, g[2]):g[5]]
            nuevo = self.m[z] == 0
            self.m[z] = np.where(nuevo, NUM[mat], self.m[z])
            self.t[z] = np.where(nuevo, t, self.t[z])
            self.veo[z] = np.where(nuevo, b, self.veo[z])


def zc(w, h, d, sem, m=1, k=1.0, bajo=0):
    """Lienzo centrado en la base, con margen m."""
    return Z(-(w // 2) - m, (w + 1) // 2 + m, -bajo, h + m, -(d // 2) - m, (d + 1) // 2 + m, sem, k)


def sel(L, *mats):
    return np.isin(L.m, [NUM[x] for x in mats])


def moteado(L, r, mats, k=2, f=1.0):
    """Pixel gordo: manchas de k×k en tres tonos."""
    s = sel(L, *mats)
    g = gordo(r, L.m.shape, k)
    L.t[s] += (np.where(g > 0.8, 1.6, np.where(g > 0.55, 0.7, np.where(g < 0.2, -1.4, 0.0))) * f)[s]


def veta(L, r, mat, eje=1, f=1.0, nudos=0.2):
    """Veta de madera a lo largo de `eje`."""
    s = sel(L, mat)
    n = L.m.shape
    q = [np.arange(v) // 2 for v in n]
    q[eje] = np.zeros(n[eje], int)
    tab = r.choice([-1.3, -0.6, 0, 0, 0.5, 1.0], [v // 2 + 1 for v in n])
    v = tab[np.ix_(*q)]
    celda = [5, 5, 5]
    celda[eje] = 18
    v = v * (ruido3(n, tuple(celda), int(r.integers(1 << 30))) > 0.3) - (ruido3(n, (6, 6, 6), int(r.integers(1 << 30))) < nudos) * 1.5
    L.t[s] += (v * f)[s]


def degrade(L, mats, eje, t0, t1):
    """Tono que cambia de t0 a t1 a lo largo de un eje (sobre esos materiales)."""
    s = sel(L, *mats)
    i = np.nonzero(s.any(tuple(e for e in range(3) if e != eje)))[0]
    if not len(i):
        return
    f = np.clip((np.arange(L.m.shape[eje]) - i[0]) / max(1, i[-1] - i[0]), 0, 1)
    f = f.reshape([-1 if e == eje else 1 for e in range(3)])
    L.t[s] += np.broadcast_to(t0 + (t1 - t0) * f, L.m.shape)[s]


def musgo_top(L, r, sobre, umbral=0.5, mat="hoja", celda=7):
    """Musgo PINTADO en lo que mira al cielo."""
    sol = L.m > 0
    top = sel(L, *sobre) & ~correr(sol, 1, 1)
    a = ruido3(L.m.shape, (celda, 300, celda), int(r.integers(1 << 30)))
    g = gordo(r, L.m.shape, 2)
    v = top & (a > umbral)
    L.m[v] = NUM[mat]
    L.t[v] = np.where(g > 0.75, 2, np.where(g < 0.25, -1, 0.5))[v]
    return v


# ═════════════ 1. LAS ORILLAS DEL TERRENO ═════════════
def labio(W, y, lenguas, bultos=(), hebras=(), sem=1, flores=0, puntas=4):
    """El labio de pasto que cuelga. y = altura (cubitos) de la orilla; su cara de arriba queda en y + 0.75 (2.09 studs).
    lenguas: (x0, ancho, largo) colgando bajo la banda, un cubito metidas (así la banda es un canto claro continuo);
    bultos: (x0, x1, sale, baja) mechones que salen más; hebras: (x, alto) hojas paradas. En los dos extremos, media lengua igual."""
    L = Z(-W // 2, W // 2, y - 17, y + 5, -9, 0, sem, dy=0.75)
    r = L.r
    h = W // 2
    L.cj(-h, y - 5, -5, h, y, 0, "hoja")
    for x0, x1 in ((-h, -h + 3), (h - 3, h)):
        L.cj(x0, y - 5 - puntas, -4, x1, y - 5, -3, "hoja")
    for x0, w, l in lenguas:
        L.cj(x0, y - 5 - l, -4, x0 + w, y - 5, -3, "hoja")
    for x0, x1, sale, baja in bultos:
        L.cj(x0, y - 5 - baja, -sale, x1, y, 0, "hoja")
    X, Y, Zz = L.xyz()
    s = sel(L, "hoja")
    g = gordo(r, L.m.shape, 2)
    t = np.where(g > 0.8, 1.3, np.where(g > 0.5, 0.5, np.where(g < 0.18, -1.2, 0.0)))
    fila_ = np.array([1.6, 0.9, 0.3, -0.2, -0.9])  # la banda: canto claro arriba, sombra abajo
    t = t + np.where(Y >= y - 5, fila_[np.clip(y - 1 - Y, 0, 4)], -0.5)
    sol = L.m > 0
    punta = s & (Y < y - 5) & ~correr(sol, 1, -1)   # la punta de cada lengua, oscura
    t = t - punta * 1.3 - (s & (Y < y - 5) & ~correr(sol, 1, -2) & ~punta) * 0.6
    L.t[s] = np.broadcast_to(t, L.m.shape)[s]
    # los cantos de las lenguas (un cubito de fondo) no se dibujan: nadie los ve y son la mitad de los triángulos
    lat = (Zz == -4) & (Y < y - 5) & (X > -h) & (X < h - 1) & (L.m > 0)
    L.esconder("der", lat), L.esconder("izq", lat)
    A = L.piel("arriba")  # por arriba, casi del color del pasto que sigue: si no, cada loma se ve subrayada con plumón
    A.tono(A.ok, -1.7)
    Hb = Z(-W // 2, W // 2, y, y + 4, -3, -1, sem + 50, dy=0.75)
    for x, a in hebras:
        a = min(a, 3)
        Hb.lam(2, -2, [(x, y, x + 1, y + a, 1.8)], "hoja")
    if flores:
        P = L.piel("frente")
        for _ in range(flores):
            a, b = int(r.integers(4, W - 6)), int(r.integers(L.cy + y - 9, L.cy + y - 1))
            M = P.hoja()
            M[a:a + 2, b:b + 2] = True
            if (M & P.ok).sum() == 4 and len(set(P.d[M])) == 1:
                P.mat(M, "tallo", 2.5)
                C = P.hoja()
                C[a, b] = True
                P.mat(C, "petalo", 1)
        P = L.piel("arriba")
        for _ in range(flores // 2):
            a, b = int(r.integers(4, W - 6)), int(r.integers(1, 7))
            M = P.hoja()
            M[a:a + 2, b:b + 2] = True
            P.mat(M & P.mats("hoja"), "tallo", 2.5)
    return [L.sin("atras", "abajo"), Hb]


def cara_tierra(W, H, sem, tapan=(), piedras=6, raices=2, sombra=11):
    """La pared de tierra: un solo rectángulo al frente y todo lo demás PINTADO (capas, piedras redondas, raíces, sombra del labio)."""
    E = Z(-W // 2, W // 2, 0, H, -3, 0, sem)
    r = E.r
    E.cj(-W // 2, 0, -3, W // 2, H, 0, "tierraS")
    P = E.piel("frente")
    T = np.zeros(P.n, np.float32)
    y = np.arange(H)[None, :]
    x = np.arange(W)[:, None]
    fin = np.minimum(x, W - 1 - x)  # los extremos salen iguales: ahí no hay ondas
    # capas: tres fajas con la raya de arriba ondulada
    o1 = np.where(fin[:, 0] < 5, 0, escalones(W, 9, 1, sem + 1, 1))[:, None]
    o2 = np.where(fin[:, 0] < 5, 0, escalones(W, 7, 1, sem + 2, 1))[:, None]
    T += np.where(y < 3 + o1, -1.5, np.where(y < 7 + o2, -0.2, 1.0))
    T += np.where(y == 3 + o1, -1.2, 0) + np.where(y == 2 + o1, 0.7, 0) + np.where(y == 7 + o2, -1.0, 0) + np.where(y == 6 + o2, 0.6, 0)
    g = gordo(r, P.n, 2)
    T += np.where(g > 0.86, 0.9, np.where(g < 0.12, -0.9, 0))
    # sombra bajo el labio
    T += np.where(y >= sombra, -2.6, np.where(y == sombra - 1, -1.7, np.where(y == sombra - 2, -0.8, 0)))
    for x0, w, l in tapan:  # sombra que tiran las lenguas
        a0, a1, b = x0 + W // 2, x0 + w + W // 2, sombra - l
        T[max(0, a0):a1 + 1, max(0, b - 2):b] -= 1.2
        T[a1:a1 + 1, max(0, b):sombra] -= 1.0
    T[:, 0] -= 1.2
    P.tono(P.ok, T)
    # piedras redondas de selva, pintadas
    for _ in range(piedras):
        w, hh = [(3, 2), (4, 3), (5, 3), (3, 3), (6, 4)][int(r.integers(5))]
        a, b = int(r.integers(5, W - 5 - w)), int(r.integers(1, max(2, sombra - 2 - hh)))
        M = P.hoja()
        M[a:a + w, b:b + hh] = True
        if w > 3:
            M[a, b] = M[a + w - 1, b] = M[a, b + hh - 1] = M[a + w - 1, b + hh - 1] = False
        Tp = np.zeros(P.n, np.float32)
        Tp[a:a + w, b + hh - 1] = 2.0
        Tp[a:a + w, b] = -2.2
        Tp[a + w - 1, b:b + hh] -= 0.8
        P.mat(M, "roca", Tp + float(r.choice([1.5, 2.2, 2.8])))
        S = P.hoja()
        S[a:a + w + 1, max(0, b - 1)] = True
        P.tono(S & ~M, -1.6)
    # raíces delgadas que bajan
    for _ in range(raices):
        a, b = int(r.integers(6, W - 6)), min(sombra + 1, H - 1)
        n = int(r.integers(6, 11))
        for k in range(n):
            if b - k < 0:
                break
            M = P.hoja()
            M[a, b - k] = True
            P.mat(M, "tronco", 2.2 - 0.25 * k)
            S = P.hoja()
            S[a + 1, b - k] = True
            P.tono(S & P.mats("tierraS"), -1.5)
            if r.random() < 0.35:
                a += int(r.choice([-1, 1]))
    # pastito al pie
    for _ in range(W // 9):
        a = int(r.integers(1, W - 3))
        if min(a, W - 1 - a) < 3:
            continue
        for j, l in enumerate(r.integers(1, 4, 3)):
            M = P.hoja()
            M[a + j, 0:int(l)] = True
            P.mat(M, "hoja", float(r.choice([0, 1, 2])))
    return E.sin("atras", "abajo", "arriba")


def piedras_talud(W, lista, sem, H=12):
    """Piedras de bulto que salen de la tierra: (x0, x1, alto, sale); cada una con un escalón arriba para redondearla."""
    S = Z(-W // 2, W // 2, 0, H + 1, -9, 0, sem)
    r = S.r
    for x0, x1, a, sale in lista:
        S.cj(x0, 0, -sale, x1, a, 0, "roca", float(r.choice([0, 0.6])))
        if x1 - x0 >= 8:
            S.cj(x0 + 2, a, -sale + 1, x1 - 1 - (x1 - x0) // 4, a + 2, 0, "roca", 0.6)
    moteado(S, r, ("roca",), 2, 0.6)
    P = S.piel("frente")
    T = np.zeros(P.n, np.float32)
    T[:, :2] = -1.6
    T[:, 2:4] = -0.7
    P.tono(P.ok, T)
    musgo_top(S, r, ("roca",), 0.42)
    R.escurre(P, r, (0, 1, 1, 2, 3), sobre=("roca",))
    return S.sin("atras", "abajo")


def raices_talud(W, lista, sem):
    """Raíces de bulto: cada una una lista de tramos (x0, y0, x1, y1) de 2 de fondo, pegados a la tierra."""
    S = Z(-W // 2, W // 2, 0, 13, -9, 0, sem)
    for tramos in lista:
        for k, (x0, y0, x1, y1) in enumerate(tramos):
            S.cj(x0, y0, -5, x1, y1, -3, "tronco", 0.8 - 0.3 * k)
    veta(S, S.r, "tronco", 1, 0.6)
    return S.sin("atras", "abajo", "arriba", "izq")


def talud(tipo):
    W = 32 if tipo == "D" else 64
    if tipo == "A":   # con piedras
        lg = [(-25, 4, 3), (-23, 2, 6), (-14, 3, 2), (-6, 5, 4), (-3, 2, 7), (7, 3, 3), (20, 4, 5), (22, 2, 8)]
        partes = [cara_tierra(W, 12, 311, lg, piedras=5, raices=1), *labio(W, 16, lg, [(10, 17, 7, 2)], [(-18, 3), (13, 3), (26, 2)], 312),
                  piedras_talud(W, [(-20, -9, 6, 7), (2, 8, 4, 6)], 313)]
    elif tipo == "B":  # con raíces
        lg = [(-26, 3, 5), (-17, 4, 2), (-10, 2, 5), (0, 5, 3), (2, 2, 6), (12, 3, 2), (21, 4, 4)]
        partes = [cara_tierra(W, 12, 321, lg, piedras=4, raices=3), *labio(W, 16, lg, [(-9, -3, 7, 1)], [(-22, 3), (6, 3), (17, 2)], 322),
                  raices_talud(W, [[(-15, 5, -13, 12), (-17, 0, -15, 7)], [(8, 6, 10, 12), (10, 2, 12, 8), (12, 0, 14, 4)], [(24, 7, 26, 12)]], 323),
                  piedras_talud(W, [(16, 21, 3, 6)], 324)]
    elif tipo == "C":  # más pasto colgando y florecitas blancas
        lg = [(-27, 4, 6), (-22, 3, 3), (-16, 4, 8), (-14, 2, 10), (-8, 3, 4), (-1, 4, 7), (5, 3, 3), (10, 5, 6), (12, 2, 9), (18, 3, 4), (23, 4, 7)]
        partes = [cara_tierra(W, 12, 331, lg, piedras=3, raices=1), *labio(W, 16, lg, [(-9, -1, 7, 3), (15, 22, 6, 2)], [(-25, 3), (-4, 3), (9, 2), (27, 2)], 332, flores=16)]
    else:
        lg = [(-11, 4, 4), (-9, 2, 7), (-2, 3, 2), (5, 4, 5)]
        partes = [cara_tierra(W, 12, 341, lg, piedras=3, raices=1), *labio(W, 16, lg, [], [(-6, 3), (9, 2)], 342), piedras_talud(W, [(-4, 3, 4, 6)], 343)]
    return [P_(p) for p in partes]


def helechito(L, x, y, z, s=1):
    """Helecho chico de lámina (plano z): tres hojas en arco."""
    L.lam(2, z, [(x, y, x + 2, y + 6, 1.0), (x - 2 * s, y + 4, x, y + 8, 2.0), (x - 4 * s, y + 3, x - 2 * s, y + 6, 0.5),
                 (x + 2, y + 2, x + 4, y + 5, 1.5), (x + 4, y, x + 6, y + 3, 0)], "hoja", lados=("frente",))


def talud_roca(tipo):
    W = 32 if tipo == "C" else 64
    h = W // 2
    sem = {"A": 351, "B": 361, "C": 371}[tipo]
    K = Z(-h, h, 0, 28, -12, 0, sem)
    r = K.r
    # columnas: (x0, x1, [(y0, y1, sale, material)]); en los extremos siempre sale 5
    if tipo == "A":
        cols = [(-32, -25, [(0, 28, 5, "roca")]), (-25, -8, [(0, 11, 11, "roca"), (11, 28, 8, "roca")]), (-8, 6, [(0, 17, 9, "piedra"), (17, 28, 6, "piedra")]),
                (9, 25, [(0, 8, 12, "roca"), (8, 21, 9, "roca"), (21, 28, 6, "roca")]), (25, 32, [(0, 28, 5, "roca")])]
        grieta_x, lg, bu, he = (6, 9), [(-27, 4, 7), (-18, 3, 4), (-16, 2, 9), (-6, 4, 3), (0, 3, 6), (12, 5, 5), (14, 2, 10), (22, 3, 4)], [], [(-22, 3), (-11, 2), (3, 3), (19, 3)]
    elif tipo == "B":
        cols = [(-32, -26, [(0, 28, 5, "roca")]), (-26, -12, [(0, 14, 9, "piedra"), (14, 28, 7, "roca")]), (-9, 10, [(0, 9, 12, "roca"), (9, 20, 10, "roca"), (20, 28, 7, "roca")]),
                (10, 26, [(0, 13, 8, "roca"), (13, 26, 10, "piedra"), (26, 28, 6, "roca")]), (26, 32, [(0, 28, 5, "roca")])]
        grieta_x, lg, bu, he = (-12, -9), [(-24, 3, 5), (-20, 2, 8), (-10, 4, 4), (-3, 3, 7), (5, 4, 3), (12, 3, 9), (15, 3, 5), (24, 3, 3)], [], [(-27, 3), (-5, 3), (8, 2), (21, 3)]
    else:
        cols = [(-16, -10, [(0, 28, 5, "roca")]), (-10, 1, [(0, 12, 10, "roca"), (12, 28, 8, "piedra")]), (4, 16, [(0, 28, 5, "roca")])]
        grieta_x, lg, bu, he = (1, 4), [(-11, 3, 6), (-4, 3, 8), (6, 3, 4)], [], [(-7, 3), (8, 3)]
    K.cj(-h, 0, -3, h, 28, 0, "tierraS", -2.0)  # el fondo de la grieta
    for x0, x1, filas in cols:
        for y0, y1, sale, mat in filas:
            K.cj(x0, y0, -sale, x1, y1, 0, mat, float(r.choice([-0.5, 0, 0.5])))
    V = N.Vista(K, "frente")
    N.pinta_roca(V, r, 28, 0.8)
    P = K.piel("frente")
    sillares(P, r, (7, 10), (9, 16), ("piedra",))
    musgo_top(K, r, ("roca", "piedra"), 0.3)
    R.escurre(K.piel("frente"), r, (0, 1, 2, 3, 4, 6), sobre=("roca", "piedra"))
    R.tapete(K.piel("frente"), r, 0.22, sobre=("roca", "piedra"))
    T = np.zeros(P.n, np.float32)
    T[:, :3] = -1.2
    T[:, 25:] = -1.6
    K.piel("frente").tono(P.ok, T)
    K.sin("atras", "abajo")
    Lb = labio(W, 32, lg, bu, he, sem + 1, puntas=4)
    F = Z(-h, h, 0, 28, -13, 0, sem + 2)
    gx = (grieta_x[0] + grieta_x[1]) // 2
    helechito(F, gx - 1, 5, -7)
    if tipo != "C":
        helechito(F, gx, 15, -6, -1)
    return [P_(K), *[P_(q) for q in Lb], P_(F)]


# ═════════════ 2. EL AGUA ═════════════
def junco():
    L = zc(32, 56, 24, 401)
    r = L.r
    for x, z, a, esp in ((-2, 0, 54, 1), (-9, 4, 45, 1), (5, -5, 49, 1), (10, 5, 40, 1), (-6, -8, 34, 0)):
        L.cj(x, 0, z, x + 2, a - (8 if esp else 0), z + 2, "junco")
        if esp:
            L.cj(x - 1, a - 9, z - 1, x + 3, a, z + 3, "coco", 0.5)
    L.cj(-14, 32, -8, -6, 34, -6, "junco"), L.cj(-14, 26, -8, -12, 32, -6, "junco")  # uno doblado
    degrade(L, ("junco",), 1, -1.8, 1.6)
    X, Y, Zz = L.xyz()
    s = sel(L, "coco")
    L.t[s] += np.broadcast_to(np.where(Y % 3 == 0, -1.2, 0.6), L.m.shape)[s]
    L.lam(2, 2, [(12, 0, 14, 16, -0.5), (14, 12, 16, 24, 1.0), (-13, 0, -11, 12, -0.5), (-15, 9, -13, 20, 1.2)], "junco")
    L.lam(0, 0, [(9, 0, 11, 14, -0.5), (11, 10, 13, 20, 1.0), (-11, 0, -9, 18, 0.0)], "junco")
    L.esconder("abajo", sel(L, "coco"))
    return [P_(L.sin_piso())]


def nenufar():
    L = zc(40, 2, 40, 411)
    L.veo = np.full(L.m.shape, N.bits("arriba"), np.uint8)
    X, Y, Zz = L.xyz()
    for cx, cz, rr, (dx, dz) in ((-8, 6, 11, (1, 0)), (9, -8, 9, (0, 1)), (10, 11, 7, (-1, 0))):
        for a, b in ((rr, rr - 4), (rr - 4, rr)):
            L.cj(cx - a, 0, cz - b, cx + a, 1, cz + b, "hoja")
        L.cj(cx - rr + 2, 0, cz - rr + 2, cx + rr - 2, 1, cz + rr - 2, "hoja")
        L.quita(min(cx, cx + dx * rr) - (dx == 0), 0, min(cz, cz + dz * rr) - (dz == 0), max(cx, cx + dx * rr) + (dx == 0), 1, max(cz, cz + dz * rr) + (dz == 0))
        d = np.maximum(np.abs(X - cx + 0.5), np.abs(Zz - cz + 0.5)) + 0 * Y
        q = sel(L, "hoja") & (d < rr + 1)
        vena = (np.abs(X - cx) == np.abs(Zz - cz)) | (X == cx) | (Zz == cz)
        L.t[q] = np.broadcast_to(np.where(d > rr - 2, 1.4, np.where(vena, 0.8, -1.0 + (d < 3) * 0.6)), L.m.shape)[q]
    F = Z(-6, 6, 1, 6, -6, 6, 412)  # flor de loto rosa claro
    F.cj(-5, 1, -5, 5, 2, 5, "petaloC", -1.5), F.cj(-3, 2, -3, 3, 4, 3, "petaloC", 0.8), F.cj(-1, 4, -1, 1, 5, 1, "petalo", 1)
    X, Y, Zz = F.xyz()
    pc = sel(F, "petaloC")
    F.t[pc & (((np.abs(X + 0.5) > 4) & (np.abs(Zz + 0.5) > 4)) | ((np.abs(X + 0.5) < 1) | (np.abs(Zz + 0.5) < 1)) & (Y == 1))] += 2.2  # puntas de pétalo claras
    F.sin("abajo")
    Bt = Z(-2, 2, 1, 4, -2, 2, 413)
    Bt.cj(-1, 1, -1, 1, 3, 1, "petaloC", -0.5)
    return [P_(L), P_(F, (-8, 0, 6)), P_(Bt.sin("abajo"), (9, 0, -8))]


def piedra_rio():
    L = zc(48, 16, 40, 421)
    r = L.r
    for x0, z0, x1, z1, a in ((-23, -8, 2, 19, 13), (4, -19, 23, 0, 11)):
        L.cj(x0, 0, z0, x1, a - 2, z1, "roca")
        L.cj(x0 + 3, a - 2, z0 + 2, x1 - 3, a, z1 - 3, "roca", 0.5)
    L.cj(9, 0, 6, 21, 9, 17, "roca", 0.3)
    moteado(L, r, ("roca",), 2, 0.6)
    musgo_top(L, r, ("roca",), 0.52)
    X, Y, Zz = L.xyz()
    s = sel(L, "roca")
    L.t[s & (Y < 7)] -= 2.4   # mojado bajo el agua
    L.t[s & (Y >= 8) & (Y < 10)] -= 1.0
    L.t[s & (Y >= 10)] += 0.6
    for lado in CUATRO:  # línea de espuma a ras del agua (y = 0.9)
        P = L.piel(lado)
        M = P.rect(-40, 7, 40, 8) & (gordo(r, P.n, 2) > 0.22)
        P.mat(M, "tallo", 2)
        P.mat(P.rect(-40, 8, 40, 9) & (gordo(r, P.n, 2) > 0.8), "tallo", 0)
    return [P_(L.sin_piso())]


# ═════════════ 3. EL BOSQUE ═════════════
def hoja_arco(sem, tramos, mat="hoja", rasga=()):
    """Una hoja enorme en arco hacia +x, hecha de tramos (x0, x1, y0, y1, medio ancho); nervio claro y costillas pintadas."""
    x1 = max(t[1] for t in tramos)
    y0, y1 = min(t[2] for t in tramos), max(t[3] for t in tramos)
    w = max(t[4] for t in tramos)
    L = Z(-1, x1 + 1, y0 - 1, y1 + 1, -w - 1, w + 1, sem)
    for a, b, c, d, m in tramos:
        L.cj(a, c, -m, b, d, m, mat)
    for a, b, lado in rasga:  # rasgaduras: muescas en la orilla
        L.quita(a, y0, (2 if lado > 0 else -w), b, y1, (w if lado > 0 else -2))
    X, Y, Zz = L.xyz()
    s = sel(L, mat)
    t = (X // 2 % 2) * 1.3 - 0.6 + ((Zz == 0) | (Zz == -1)) * 2.2 - (np.abs(Zz + 0.5) > w - 1.5) * 0.8 + 0 * Y
    sol = L.m > 0
    L.t[s] = np.broadcast_to(t, L.m.shape)[s]
    L.t[s & correr(sol, 1, 1)] -= 1.2
    L.t[s & ~correr(sol, 1, 1)] += 0.6
    return L


def platanera():
    T = Z(-7, 7, 0, 74, -7, 7, 501)
    T.cj(-6, 0, -6, 6, 8, 6, "junco", -1), T.cj(-5, 8, -5, 5, 40, 5, "junco"), T.cj(-4, 40, -4, 4, 72, 4, "junco", 0.5)
    X, Y, Zz = T.xyz()
    s = sel(T, "junco")
    T.t[s] += np.broadcast_to(np.where(Y % 13 == 0, -2.0, np.where(Y % 13 == 1, 1.0, 0)) + ((X + Zz) % 5 == 0) * 0.6, T.m.shape)[s]
    cafe = s & (ruido3(T.m.shape, (5, 9, 5), 3) > 0.6) & (Y < 46)
    T.m[cafe] = NUM["tronco"]
    T.t[cafe] = 1.5
    # racimo de plátanos verdes y su flor morada (lienzo aparte: cuelga a un lado)
    B = Z(-6, 6, 14, 60, -6, 6, 505)
    for k, (a, y0, y1) in enumerate(((5, 42, 52), (4, 30, 42))):
        B.cj(-a, y0, -a, a, y1, a, "platano", 0.5 - 0.5 * k)
    B.cj(-1, 52, -1, 1, 60, 1, "junco", -1), B.cj(-1, 24, -1, 1, 30, 1, "junco", -1), B.cj(-3, 16, -3, 3, 24, 3, "morado")
    X, Y, Zz = B.xyz()
    s = sel(B, "platano")
    B.t[s] += np.broadcast_to(np.where((X + Zz) % 3 == 0, -1.6, 0.4) + np.where((Y - 4) % 6 == 0, -1.8, 0) + np.where((Y - 4) % 6 >= 4, 1.0, 0), B.m.shape)[s]
    B.sin("abajo")
    H1 = hoja_pala(502, 20, 14)
    H2 = hoja_pala(503, 24, 22)
    H3 = hoja_pala(504, 12, 20, 6)
    partes = [P_(T.sin_piso()), P_(B, (10, 2, 9), (8, 0, -8), (10, 62, 9)), P_(poste(506, 12, 2, "junco", -1), (4, 58, 4), (25, 0, -25), (4, 58, 4))]
    C = np.array((0, 68, 0), float)
    for yaw, a1, a2, a3 in ((15, 52, 4, -48), (88, 60, 16, -36), (160, 46, -4, -56), (232, 58, 10, -42), (305, 50, 0, -52)):
        partes.append(P_(H1, tuple(C), (0, yaw, a1), tuple(C)))
        p = girado(C + (19, 0, 0), C, (0, yaw, a1))
        partes.append(P_(H2, p, (0, yaw, a2), p))
        p2 = girado(np.array(p) + (23, 0, 0), np.array(p), (0, yaw, a2))
        partes.append(P_(H3, p2, (0, yaw, a3), p2))
    U = hoja_pala(507, 32, 12, 4)   # la hoja nueva, parada
    partes.append(P_(U, tuple(C), (0, 50, 82), tuple(C)))
    return partes


def hoja_oreja(sem, largo=30):
    """Hoja de oreja de elefante: lámina con forma de corazón que apunta a +x."""
    f = largo / 30
    L = Z(-1, int(31 * f) + 1, 0, 2, int(-13 * f) - 1, int(13 * f) + 2, sem)
    q = lambda v: int(round(v * f))
    L.lam(1, 0, [(q(1), q(-9), q(6), -1, 0), (q(1), 1, q(6), q(9), 0), (q(6), q(-12), q(16), q(12), 0), (q(16), q(-8), q(23), q(8), 0), (q(23), q(-4), q(29), q(4), 0)], "hoja")
    X, Y, Zz = L.xyz()
    s = sel(L, "hoja")
    az = np.abs(Zz)
    orilla = ~correr(s, 0, 1) | ~correr(s, 0, -1) | ~correr(s, 2, 1) | ~correr(s, 2, -1)
    t = np.where(Zz == 0, 3.2, np.where(((az - (X - q(4)) // 2) % 9 == 0) & (az > 1), 1.8, -1.0 - (az > q(8)) * 0.5)) + 0 * Y + orilla * 1.2
    L.t[s] = np.broadcast_to(t, L.m.shape)[s]
    return L


def hoja_gigante():
    partes = []
    G1, G2 = hoja_oreja(511, 33), hoja_oreja(512, 26)
    T = poste(514, 44, 2, "junco", 0.5).sin_piso()
    T2 = poste(515, 28, 2, "junco", 0.5).sin_piso()
    for hoja_, tallo, alto, yaw, cae, tumba in ((G1, T, 44, 20, 9, -30), (G1, T, 44, 140, 12, -44), (G1, T, 44, 255, 6, -24), (G2, T2, 28, 80, 22, -40), (G2, T2, 28, 205, 26, -34)):
        partes.append(P_(tallo, (0, 0, 0), (0, yaw, -cae), (0, 0, 0)))
        p = girado((0, alto - 1, 0), np.zeros(3), (0, yaw, -cae))
        partes.append(P_(hoja_, p, (0, yaw, tumba), p))
    return al_piso(partes)


def cana(sem, alto, g):
    L = Z(-g // 2, g - g // 2, 0, alto, -g // 2, g - g // 2, sem)
    L.cj(-g // 2, 0, -g // 2, g - g // 2, alto, g - g // 2, "bambu")
    X, Y, Zz = L.xyz()
    s = sel(L, "bambu")
    paso = 15
    L.t[s] += np.broadcast_to(np.where(Y % paso == paso - 1, -2.6, np.where(Y % paso == 0, 1.6, np.where(Y % paso == paso - 2, 0.8, 0))) + (X == -g // 2) * 0.7 - 1.2 + 2.2 * Y / alto, L.m.shape)[s]
    return L.sin_piso()


def bambu():
    r = np.random.default_rng(521)
    C = [cana(522, 186, 4), cana(523, 150, 4), cana(524, 112, 3), cana(525, 74, 3)]
    H = Z(-11, 11, -6, 6, 0, 1, 526)
    H.lam(2, 0, [(1, 0, 7, 3, 1.5), (7, -3, 11, 1, 0.0), (-8, -1, -1, 3, 2.2)], "hoja")
    H2 = Z(-9, 9, -8, 3, 0, 1, 527)
    H2.lam(2, 0, [(0, -1, 5, 2, 1.8), (-7, -4, -1, 1, 0.6)], "hoja")
    partes = []
    lugares = ((0, -2, 0), (-9, 4, 1), (8, 5, 0), (5, -9, 1), (-6, -9, 2), (12, -3, 2), (-13, -4, 1), (-2, 10, 2), (10, 12, 3), (-12, 9, 3))
    for k, (x, z, tipo) in enumerate(lugares):
        alto = (186, 150, 112, 74)[tipo]
        d = np.hypot(x, z) + 1e-6
        inc = 1.2 + d * 0.22 + (3 - tipo) * 0.3
        giro = (inc * z / d, 0, -inc * x / d)
        partes.append(P_(C[tipo], (x, 0, z), giro, (x, 0, z)))
        for j, f in enumerate((1.0, 0.86, 0.72)[:3 if tipo < 2 else 2 if tipo < 3 else 1]):
            p = girado((x, alto * f - 2, z), np.array((x, 0, z), float), giro)
            partes.append(P_(H if (k + j) % 2 == 0 else H2, p, (0, float(r.integers(0, 180)), 0), p))
    return al_piso(partes)


def mata_flor():
    L = zc(56, 36, 56, 531)
    r = L.r
    L.cj(-22, 0, -20, 22, 8, 20, "hoja"), L.cj(-27, 8, -25, 27, 22, 25, "hoja"), L.cj(-20, 22, -21, 21, 30, 18, "hoja"), L.cj(-9, 30, -12, 12, 35, 6, "hoja")
    for sx, sz in ((-1, -1), (1, 1)):
        L.quita(min(sx * 27, sx * 21), 8, min(sz * 25, sz * 19), max(sx * 27, sx * 21), 22, max(sz * 25, sz * 19))
    N.pinta_hojas(L, r)
    L.t[sel(L, "hoja")] -= 1.5  # hoja oscura
    # flores grandes: (x0, y0, z0, eje hacia donde miran)
    flores = [(-28, 12, -6, 0), (26, 11, -12, 0), (26, 13, 8, 0), (-10, 10, -26, 2), (8, 13, -26, 2), (-6, 12, 24, 2),
              (-16, 29, -14, 1), (2, 34, -8, 1), (10, 29, 6, 1)]
    for x, y, z, eje in flores:
        t = [6, 6, 6]
        t[eje] = 2
        b = L.cj(x, y, z, x + t[0], y + t[1], z + t[2], "florR")
        zz = np.s_[b[0]:b[3], b[1]:b[4], b[2]:b[5]]
        i = np.indices(L.m[zz].shape)
        u, v = [i[e] for e in range(3) if e != eje]
        tt = np.where(((u == 0) | (u == 5)) & ((v == 0) | (v == 5)), 2.5, np.where((u == v) | (u == 5 - v), -1.2, 0.3))
        cen = (u >= 2) & (u <= 3) & (v >= 2) & (v <= 3)
        L.m[zz] = np.where(cen, NUM["petalo"], L.m[zz])
        L.t[zz] = np.where(cen, 2.0, tt)
    # flores chicas pintadas
    for lado in CUATRO + ("arriba",):
        P = L.piel(lado)
        M = P.mats("hoja") & (gordo(r, P.n, 2) > 0.955)
        P.mat(M, "florR", 1.5)
    return [P_(L.sin("abajo"))]


def tronco_caido():
    L = zc(160, 40, 48, 541)
    r = L.r
    for z, y0, y1 in ((13, 4, 22), (9, 0, 26)):
        L.cj(-76, y0, -z, 42, y1, z, "tronco")
    L.cj(42, 2, -6, 64, 18, 10, "tronco", 0.4)  # el pedazo que se quebró
    L.quita(-76, 6, -8, -46, 20, 8)  # hueco
    L.quita(-76, 14, -13, -70, 26, 0)  # boca rota
    L.cj(8, 26, -4, 15, 36, 3, "tronco", 0.5)  # rama rota
    for x0, y0, z0, x1, y1, z1 in ((64, 0, -3, 70, 24, 3), (68, 4, 6, 74, 30, 11), (66, 8, -12, 73, 20, -5), (70, 0, 10, 77, 9, 18)):
        L.cj(x0, y0, z0, x1, y1, z1, "tronco", -0.4)  # raíces al aire
    veta(L, r, "tronco", 0, 0.9)
    X, Y, Zz = L.xyz()
    P = L.piel("izq")
    zz, yy = np.indices(P.n)
    d = np.maximum(np.abs(zz - L.cz + 0.5), np.abs(yy - 13 + 0.5)).astype(int)
    P.tono(P.ok, np.where(d % 3 == 0, -1.2, 1.6).astype(np.float32))
    L.t[sel(L, "tronco") & (X < -44) & (np.abs(Zz + 0.5) <= 9) & (Y >= 5) & (Y <= 20)] -= 3.2
    musgo_top(L, r, ("tronco",), 0.46)
    L.mata(-44, 26, -7, -24, 29, 5), L.mata(20, 26, -5, 34, 28, 6)
    for lado in ("frente", "atras"):
        escurre(L.piel(lado), r, (0, 1, 2, 3, 5, 7), sobre=("tronco",))
    for x, y, w in ((-16, 12, 9), (-10, 17, 7), (24, 10, 8)):  # hongos de repisa
        L.cj(x, y, -17, x + w, y + 2, -13, "petalo", -1.2)
    L.cj(0, 14, 13, 8, 16, 17, "petalo", -1.2)
    s = sel(L, "petalo") & ~correr(L.m > 0, 1, 1)
    L.m[s & ((Zz < -15) | (Zz > 15))] = NUM["tallo"]
    F = Z(-14, 14, 0, 12, -14, 14, 542)  # helecho de láminas cruzadas
    fr = [(-1, 0, 1, 8, 0.5), (1, 5, 6, 9, 1.5), (6, 2, 11, 7, 0.3), (-6, 6, -1, 10, 1.8), (-11, 3, -6, 8, 0.3)]
    F.lam(2, 0, fr, "hoja"), F.lam(0, 0, fr, "hoja")
    return [P_(L.sin_piso()), P_(F, (-12, 29, 2), (0, 30, 0), (-12, 29, 2))]


def arbol_muerto():
    L = zc(150, 186, 132, 551)
    r = L.r
    Mt = "huesoA"
    # tronco torcido (x, z, grueso, y0, y1)
    for x, z, g, y0, y1 in ((0, 0, 20, 0, 28), (3, -1, 16, 28, 64), (-2, 2, 13, 64, 100), (-7, 1, 10, 100, 132), (-4, -2, 7, 132, 158), (1, -3, 5, 158, 178)):
        L.cj(x - g // 2, y0, z - g // 2, x + g - g // 2, y1, z + g - g // 2, Mt)
    for b in ((10, 0, -4, 24, 9, 4), (-22, 0, -3, -10, 12, 5)):  # raíces
        L.cj(*b, Mt, -0.4)

    def rama_(x, y, z, dx, dz, tramos):
        """Escalera torcida: cada tramo (corre, sube, grueso) se monta en el anterior."""
        for corre, sube, g in tramos:
            x1, z1 = x + dx * corre, z + dz * corre
            L.cj(min(x, x1) - g // 2, y, min(z, z1) - g // 2, max(x, x1) + g - g // 2, y + g + sube, max(z, z1) + g - g // 2, Mt, -0.2)
            if sube > g:  # deja sólo el codo: quita lo de abajo del final y lo de arriba del principio
                pass
            x, z, y = x1, z1, y + sube
        return x, y, z
    rama_(4, 74, 0, 1, 0, [(22, 0, 9), (6, 16, 8), (26, 3, 7), (5, 18, 6)])
    rama_(-4, 94, 2, -1, 0, [(20, 2, 8), (5, 14, 7), (30, 4, 6), (4, 18, 5)])
    rama_(0, 66, -4, 0, -1, [(26, 2, 8), (5, 13, 7), (26, 3, 6), (4, 15, 5)])
    rama_(-7, 110, 4, 0, 1, [(24, 3, 7), (5, 12, 6), (26, 2, 5), (4, 14, 4)])
    rama_(-4, 134, -2, 1, 0, [(14, 0, 5)])
    L.quita(-4, 36, -11, 4, 50, -6)  # hueco oscuro
    N.pinta_corteza(L, r, Mt)
    sol = L.m > 0
    L.t[sol & ~correr(sol, 1, 1)] += 1.5
    X, Y, Zz = L.xyz()
    L.t[sel(L, Mt) & (X >= -5) & (X < 5) & (Y >= 35) & (Y < 51) & (Zz >= -9) & (Zz < -3)] -= 4.5
    degrade(L, (Mt,), 1, -1.2, 0.8)
    # jirones de musgo gris colgando de las ramas
    for x, y, z, eje in ((18, 74, 0, 2), (-18, 96, 2, 2), (0, 68, -20, 0), (-7, 113, 20, 0)):
        a = x if eje == 2 else z
        k = z if eje == 2 else x
        L.lam(eje, k, [(a - 3, y - 13, a, y, 0.5), (a, y - 24, a + 3, y, -0.5)], "musgoG")
    return [P_(L.sin_piso())]


def seta(L, G, x, z, alto, rr, pisos, tallo=4, lunares=()):
    """Un hongo: tallo claro y sombrero morado de pisos (radio, alto); lunares de luz arriba."""
    t = tallo // 2
    L.cj(x - t, 0, z - t, x + tallo - t, alto, z + tallo - t, "tallo")
    y = alto
    cajas = []
    for k, (ra, h) in enumerate(pisos):
        b = L.cj(x - ra, y, z - ra, x + ra, y + h, z + ra, "morado", 0.6 * k)
        if ra >= 12:
            e = max(2, ra // 4)
            for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
                L.quita(min(x + sx * ra, x + sx * (ra - e)), y, min(z + sz * ra, z + sz * (ra - e)), max(x + sx * ra, x + sx * (ra - e)), y + h, max(z + sz * ra, z + sz * (ra - e)))
        cajas.append(b)
        y += h
    return cajas


def pinta_setas(L, G, r, lunares):
    X, Y, Zz = L.xyz()
    s = sel(L, "morado")
    sol = L.m > 0
    abajo = s & ~correr(sol, 1, -1)
    L.m[abajo] = NUM["tallo"]  # laminillas: rayas claras bajo el sombrero
    L.t[abajo] = np.broadcast_to(np.where((X + Zz) % 2 == 0, -2.5, 0.5), L.m.shape)[abajo]
    moteado(L, r, ("morado",), 2, 0.5)
    s = sel(L, "tallo") & ~abajo
    L.t[s] += np.broadcast_to(np.where(X % 3 == 0, -0.8, 0.2), L.m.shape)[s]
    P = L.piel("arriba")
    M = P.hoja()
    for a, b, w in lunares:
        P.rect(a, b, a + w, b + w, M)
    P.luz(G, M & P.mats("morado"), "turquesa", surco=1.6)
    for lado, lista in (("frente", [(-30, 82, 4), (10, 84, 3), (28, 92, 3)]), ("der", [(-20, 83, 3), (14, 84, 4)]), ("izq", [(-12, 84, 4), (22, 83, 3)]), ("atras", [(-22, 84, 4), (16, 83, 3)])):
        Pq = L.piel(lado)
        M = Pq.hoja()
        for a, b, w in lista:
            Pq.rect(a, b, a + w, b + w, M)
        Pq.luz(G, M & Pq.mats("morado"), "turquesa", surco=1.6)


def hongo_gigante():
    L = zc(96, 112, 96, 561)
    G = L.gemelo()
    r = L.r
    L.cj(-10, 0, -10, 10, 14, 10, "tallo", -0.5)
    seta(L, G, 0, 0, 78, 48, [(40, 3), (48, 9), (38, 9), (26, 8), (12, 5)], 14)
    seta(L, G, 34, -30, 16, 0, [(9, 4), (6, 3)], 4)
    seta(L, G, -32, 26, 24, 0, [(11, 5), (7, 4)], 5)
    L.esconder("abajo", sel(L, "morado") & (L.xyz()[1] < 40))
    pinta_setas(L, G, r, [(-40, -18, 6), (-26, 14, 5), (30, -24, 6), (26, 16, 5), (-8, -42, 5), (8, 34, 6), (36, -2, 4), (-20, -30, 4), (-6, -8, 6), (-18, 4, 5), (16, -12, 4),
                          (32, -32, 3), (-34, 24, 4)])
    return [P_(L.sin_piso()), P_(G)]


def hongo_medio():
    L = zc(48, 48, 48, 571)
    G = L.gemelo()
    r = L.r
    seta(L, G, -7, -5, 32, 0, [(15, 5), (11, 5), (6, 4)], 5)
    seta(L, G, 11, 8, 23, 0, [(11, 4), (7, 4)], 4)
    seta(L, G, -13, 14, 13, 0, [(8, 4), (5, 3)], 3)
    seta(L, G, 13, -13, 9, 0, [(6, 4)], 3)
    L.esconder("abajo", sel(L, "morado") & (L.xyz()[1] < 20))
    pinta_setas(L, G, r, [(-18, -14, 4), (-4, 2, 4), (-2, -14, 3), (6, 2, 3), (14, 10, 4), (-17, 10, 3), (10, -17, 3), (-8, -9, 4), (9, 6, 3)])
    return [P_(L.sin_piso()), P_(G)]


# ═════════════ 4. LO DE CADA CAMPAMENTO ═════════════
def viga(L, A, B):
    """Pone un lienzo-poste (que sube por +y desde su origen) de A hacia B (cubitos)."""
    d = np.array(B, float) - np.array(A, float)
    d /= np.linalg.norm(d)
    rz = -np.degrees(np.arcsin(np.clip(d[0], -1, 1)))
    rx = np.degrees(np.arctan2(d[2], d[1]))
    return P_(L, tuple(A), (rx, 0, rz), tuple(A))


def poste(sem, largo, g=4, mat="tronco", tono=0.0, punta=0):
    L = Z(-g // 2, g - g // 2, 0, largo + punta, -g // 2, g - g // 2, sem)
    L.cj(-g // 2, 0, -g // 2, g - g // 2, largo, g - g // 2, mat, tono)
    if punta:
        L.cj(-g // 2 + 1, largo, -g // 2 + 1, g - g // 2 - 1, largo + punta, g - g // 2 - 1, mat, tono + 1.5)
        M = np.zeros(L.m.shape, bool)
        M[:, largo - 1, :] = True
        L.esconder("arriba", M)   # el hombro de la punta no se dibuja
    veta(L, L.r, mat, 1, 0.8)
    return L


def mueve(partes, d):
    """Corre todas las partes d cubitos (para centrar la pieza en su origen)."""
    d = np.array(d, float)
    for L, kw in partes:
        kw["en"] = tuple(np.array(kw["en"], float) + d)
        kw["articulacion"] = tuple(np.array(kw["articulacion"], float) + d)
    return partes


def al_piso(partes, y=0.0):
    """Sube o baja todo para que lo más bajo quede en y (cubitos)."""
    lo = 1e9
    for L, kw in partes:
        i = np.argwhere(L.m > 0)
        if not len(i):
            continue
        a, b = i.min(0), i.max(0) + 1
        esq = np.array([[x, yy, z] for x in (a[0], b[0]) for yy in (a[1], b[1]) for z in (a[2], b[2])], float)
        V = (esq + L.origen) * L.k + kw["en"]
        if any(kw["giro"]):
            V = (V - kw["articulacion"]) @ matriz(kw["giro"]).T + kw["articulacion"]
        lo = min(lo, V[:, 1].min())
    d = y - lo
    return [(L, dict(en=(kw["en"][0], kw["en"][1] + d, kw["en"][2]), giro=kw["giro"], articulacion=(kw["articulacion"][0], kw["articulacion"][1] + d, kw["articulacion"][2]))) for L, kw in partes]


def cuerdas(L, ys, lados=("frente", "atras"), mat="parche"):
    for lado in lados:
        P = L.piel(lado)
        for y in ys:
            M = P.rect(-200, y, 200, y + 3)
            a, b = np.indices(P.n)
            P.mat(M, mat, np.where((a + b) % 3 == 0, -1.5, 0.8).astype(np.float32))
            P.tono(P.rect(-200, y - 1, 200, y), -1.5)


def empalizada():
    L = zc(64, 72, 16, 601)
    r = L.r
    xs = [-32, -21, -11, 0, 10, 21, 32]
    for k, (h, zo) in enumerate(((62, 0), (70, 1), (58, -1), (40, 1), (71, 0), (64, -1))):
        x0, x1 = xs[k], xs[k + 1]
        t = float(r.choice([-0.5, 0, 0.5]))
        if h == 40:  # el roto
            L.cj(x0, 0, -5 + zo, x1, h, 5 + zo, "tronco", t), L.cj(x0 + 1, h, -4 + zo, x0 + 4, h + 9, 1 + zo, "miel", 0)
            continue
        L.cj(x0, 0, -5 + zo, x1, h - 9, 5 + zo, "tronco", t), L.cj(x0 + 2, h - 9, -3 + zo, x1 - 2, h - 4, 3 + zo, "miel", 0)
        L.cj(x0 + 4, h - 4, -1 + zo, x1 - 4, h, 1 + zo, "miel", 1)
    veta(L, r, "tronco", 1, 1.0), veta(L, r, "miel", 1, 0.6)
    X, Y, Zz = L.xyz()
    for k in range(7):  # la raya entre tronco y tronco
        L.t[sel(L, "tronco") & (X == xs[k] if k < 6 else X == 31)] -= 1.4
    degrade(L, ("tronco",), 1, -1.6, 0.6)
    cuerdas(L, (16, 44))
    sol = L.m > 0
    hombro = sel(L, "miel") & correr(sel(L, "miel"), 1, 1) & False
    M = np.zeros(L.m.shape, bool)
    M[sel(L, "miel") & ~correr(sol, 1, 1) & (Y < 66) & correr(sol, 1, -1)] = False
    return [P_(L.sin_piso())]


def atalaya():
    partes = []
    pie, arriba, H = 42, 30, 112
    pata = poste(611, 116, 8, "tronco")
    pata.sin_piso()
    P = lambda sx, sz, y: (sx * (pie - (pie - arriba) * y / H), y, sz * (pie - (pie - arriba) * y / H))
    for sx in (-1, 1):
        for sz in (-1, 1):
            partes.append(viga(pata, P(sx, sz, 0), P(sx, sz, H)))
    largos = {}

    def tirante(A, B, g=4):
        n = int(np.ceil(np.linalg.norm(np.array(B) - np.array(A)))) + 2
        n += n % 2
        if (n, g) not in largos:
            largos[(n, g)] = poste(612 + len(largos), n, g, "miel", -0.5)
        partes.append(viga(largos[(n, g)], A, B))
    for (s1, z1), (s2, z2) in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
        tirante(P(s1, z1, 8), P(s2, z2, 54)), tirante(P(s2, z2, 54), P(s1, z1, 102))  # zigzag
        tirante(P(s1, z1, 56), P(s2, z2, 56), 5)
    # plataforma, barandal, postes del techo
    D = Z(-44, 44, 108, 210, -44, 44, 620)
    r = D.r
    D.cj(-36, 110, -36, 36, 114, 36, "miel")
    for a in (-34, 30):
        D.cj(-38, 106 + 2, a, 38, 110, a + 4, "tronco", -0.5)
    tablas(D.piel("arriba"), r, 6), tablas(D.piel("abajo"), r, 6)
    for lado in CUATRO:
        tablas(D.piel(lado), r, 100, horizontal=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            D.cj(min(sx * 34, sx * 30), 114, min(sz * 34, sz * 30), max(sx * 34, sx * 30), 156, max(sz * 34, sz * 30), "tronco")
    veta(D, r, "tronco", 1, 0.8)
    post = lambda a: [(a, 114, a + 3, 126, -0.5)]
    for eje, k in ((2, -36), (2, 35), (0, -36), (0, 35)):
        rs = [(-36, 126, 36, 129, 0.5), (-36, 119, 36, 121, -0.3)] if not (eje == 2 and k < 0) else [(-36, 126, -9, 129, 0.5), (9, 126, 36, 129, 0.5), (-36, 119, -9, 121, -0.3), (9, 119, 36, 121, -0.3)]
        for a in (-20, -9 if (eje == 2 and k < 0) else -2, 6 if (eje == 2 and k < 0) else 100, 17):
            if a < 100:
                rs += post(a)
        D.lam(eje, k, rs, "miel")
    # techo de lona roja rasgada
    for ra, y0, y1 in ((42, 154, 158), (31, 158, 163), (19, 163, 168), (8, 168, 172)):
        D.cj(-ra, y0, -ra, ra, y1, ra, "lona")
    D.quita(22, 154, -42, 42, 158, -34), D.quita(-42, 154, 20, -36, 158, 34), D.quita(-10, 154, 36, 2, 158, 42)
    moteado(D, r, ("lona",), 2, 0.7)
    X, Y, Zz = D.xyz()
    s = sel(D, "lona")
    D.t[s] += np.broadcast_to(np.where((np.maximum(np.abs(X + 0.5), np.abs(Zz + 0.5)).astype(int)) % 6 == 0, -1.6, 0), D.m.shape)[s]
    par = s & (ruido3(D.m.shape, (9, 9, 9), 5) > 0.72)
    D.m[par] = NUM["parche"]
    D.lam(2, -42, [(-40, 145, -32, 154, -1), (-32, 149, -24, 154, 0), (-6, 147, 2, 154, -0.5), (2, 151, 8, 154, 0.3)], "lona")
    D.lam(0, 41, [(-30, 146, -22, 154, -1), (-22, 150, -16, 154, 0), (10, 148, 18, 154, -0.5)], "lona")
    D.lam(0, -42, [(4, 147, 12, 154, -1), (12, 151, 18, 154, 0)], "lona")
    # farol encendido colgando y banderín
    D.cj(27, 143, -40, 28, 154, -39, "hierro"), D.cj(24, 141, -43, 31, 143, -36, "hierro"), D.cj(24, 132, -43, 31, 134, -36, "hierro"), D.cj(25, 134, -42, 30, 141, -37, "caldoN")
    D.cj(-1, 172, -1, 1, 204, 1, "tronco", 1)
    D.lam(2, 0, [(1, 190, 9, 201, 0.5), (9, 192, 15, 199, 0), (15, 194, 20, 197, 1)], "lona")
    D.lam(2, 0, [(1, 194, 9, 196, 2)], "petalo")
    partes.append(P_(D))
    # escalera de mano: dos largueros y los peldaños de lámina
    E = Z(-6, 6, 0, 120, 0, 1, 630)
    E.lam(2, 0, [(-6, y, 6, y + 2, 0.5 if (y // 10) % 2 else -0.3) for y in range(8, 116, 10)], "miel")
    lar = poste(631, 120, 2, "miel", -0.6).sin_piso()
    A, B = np.array((0, 0, -47.0)), np.array((0, 117, -37.0))
    partes += [viga(E, A, B), viga(lar, A + (-7, 0, 0), B + (-7, 0, 0)), viga(lar, A + (7, 0, 0), B + (7, 0, 0))]
    return mueve(partes, (0, -2, 0))  # la plataforma queda justo a 14 studs; las patas se entierran un poco


def rueda(sem, rota=False):
    """Rueda maciza de tablones (sin rayos), en el plano x-y, centro en el origen."""
    L = Z(-15, 15, -15, 15, -2, 2, sem)
    for a, b in ((14, 6), (10, 10), (6, 14)):
        L.cj(-a, -b, -2, a, b, 2, "miel")
    if rota:
        L.quita(2, 2, -2, 15, 15, 2), L.quita(-4, 8, -2, 2, 15, 2)
    r = L.r
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = np.indices(P.n)
        d = np.maximum(np.abs(a - 14.5), np.abs(b - 14.5))
        T = np.where((a % 5 == 0), -1.8, 0.0) + np.where(d < 3, 0, 0)
        P.tono(P.ok, T.astype(np.float32))
        P.mat(P.rect(-3, -3, 3, 3), "hierro", 1), P.mat(P.rect(-1, -1, 1, 1), "hierro", -2)
        for y in (-9, 7):
            P.mat(P.rect(-11, y, 11, y + 2) & P.mats("miel"), "tronco", 0.5)
    for lado in ("der", "izq", "arriba", "abajo"):
        P = L.piel(lado)
        P.mat(P.ok & P.mats("miel"), "hierro", 0)
    return L


def carreta():
    C = Z(-30, 56, -6, 24, -26, 26, 641)
    r = C.r
    C.cj(-28, 0, -17, 28, 3, 17, "miel")
    C.cj(-28, 3, -17, 28, 16, -15, "miel"), C.cj(-28, 3, 15, 28, 16, 17, "miel"), C.cj(-28, 3, -15, -26, 16, 15, "miel"), C.cj(26, 3, -15, 28, 9, 15, "miel")
    C.cj(-28, 16, -17, -22, 18, -15, "tronco"), C.cj(8, 16, 15, 20, 20, 17, "miel", -1)
    C.cj(-12, -4, -22, -7, 0, 22, "tronco", -0.5)  # eje
    C.cj(28, 0, -2, 46, 3, 2, "tronco")  # lanza
    for lado in ("frente", "atras", "arriba", "abajo"):
        tablas(C.piel(lado), r, 6, mats=("miel",), horizontal=lado in ("frente", "atras"))
    for lado in ("der", "izq"):
        tablas(C.piel(lado), r, 6, mats=("miel",), horizontal=True)
    herraje(C.piel("frente"), C.piel("frente").rect(-28, 3, -24, 16) | C.piel("frente").rect(24, 3, 28, 16))
    herraje(C.piel("atras"), C.piel("atras").rect(-28, 3, -24, 16) | C.piel("atras").rect(24, 3, 28, 16))
    W = rueda(642)
    art = (0, 0, 0)
    g = (-104, 0, 0)
    cuerpo = [P_(C, (0, 0, 0), g, art), P_(W, (-9.5, -2, 24), g, art)]
    cuerpo = al_piso(cuerpo)
    W2 = rueda(643, True)
    suelta = al_piso([P_(W2, (-30, 0, -26), (78, 25, 0), (-30, 0, -26))], 0)
    # botín regado
    B = Z(-44, 44, 0, 12, -28, 28, 644)
    for x, z, w, d, a, mat, t in ((-10, -26, 16, 10, 3, "oro", 0), (-6, -24, 9, 6, 5, "oro", 1), (8, -22, 8, 6, 2, "oro", 0.5), (18, -26, 5, 5, 2, "oro", 1), (-22, -20, 4, 4, 2, "oro", 1),
                                 (0, -16, 3, 3, 3, "joya", 1), (-14, -17, 3, 3, 2, "joyaB", 1), (14, -17, 2, 2, 2, "joyaB", 1),
                                 (24, -14, 10, 9, 8, "parche", 0), (26, -12, 6, 5, 10, "parche", 1), (-34, -10, 9, 7, 7, "barro", 0), (-32, -9, 5, 5, 9, "barro", 1)):
        B.cj(x, 0, z, x + w, a, z + d, mat, t)
    moteado(B, B.r, ("oro",), 2, 1.2), moteado(B, B.r, ("parche", "barro"), 2, 0.6)
    X, Y, Zz = B.xyz()
    B.t[sel(B, "parche") & (Y == 8)] -= 2
    return mueve(cuerpo + suelta + [P_(B.sin_piso())], (-3, 0, 15))


def barricada():
    V = Z(-36, 36, -3, 3, -3, 3, 651)
    V.cj(-36, -3, -3, 36, 3, 3, "tronco")
    veta(V, V.r, "tronco", 0, 1.0)
    for lado in ("der", "izq"):
        Pq = V.piel(lado)
        Pq.tono(Pq.ok, 2.0), Pq.tono(Pq.rect(-1, -1, 1, 1), -2.5)
    cuerdas(V, (-1,), mat="parche")
    S = poste(652, 40, 4, "miel", -0.3, punta=5)
    S2 = poste(653, 36, 4, "miel", 0.2, punta=5)
    partes = [P_(V, (0, 18, 0))]
    for k, x in enumerate((-29, -3, 26)):
        a, b = (S, S2) if k % 2 == 0 else (S2, S)
        partes.append(P_(a.sin_piso(), (x, -1, 16), (-40, 0, 0), (x, -1, 16)))
        partes.append(P_(b.sin_piso(), (x + 5, -1, -14), (40, 0, 0), (x + 5, -1, -14)))
    E = Z(-10, 10, -10, 10, -1, 2, 654)  # escudo clavado
    for a, b in ((9, 5), (5, 9)):
        E.cj(-a, -b, 0, a, b, 2, "tronco")
    E.cj(-7, -7, 0, 7, 7, 2, "tronco")
    E.cj(-2, -2, -1, 2, 2, 0, "hierro", 1)
    Pq = E.piel("frente")
    a, b = np.indices(Pq.n)
    d = np.maximum(np.abs(a - 9.5), np.abs(b - 9.5)) + 0.6 * np.minimum(np.abs(a - 9.5), np.abs(b - 9.5))
    Pq.mat((d < 9) & Pq.mats("tronco"), "lona", 0)
    Pq.mat((d >= 4.6) & (d < 6.6) & Pq.mats("lona"), "oro", 0)
    Pq.mat((d >= 9) & Pq.mats("tronco"), "hierro", 0)
    grieta(Pq, E.r, 4, 8, 12, -0.4, -1)
    E.sin("atras")
    partes.append(P_(E, (-14, 21, -13), (-28, 0, 9), (-14, 21, -13)))
    return al_piso(partes)


def reja():
    L = zc(64, 48, 12, 661)
    r = L.r
    for s in (-1, 1):
        a, b = (-32, -27) if s < 0 else (27, 32)
        L.cj(a, 0, -5, b, 38, 5, "roca"), L.cj(min(s * 32, s * 26), 38, -6, max(s * 32, s * 26), 42, 6, "roca", 0.6), L.cj(min(s * 32, s * 28), 42, -4, max(s * 32, s * 28), 45, 4, "roca", 0.3)
    for lado in ("frente", "atras", "der", "izq"):
        sillares(L.piel(lado), r, 9, (8, 12), ("roca",))
    for lado in ("frente", "atras"):
        escurre(L.piel(lado), r, (0, 2, 3, 5, 8), sobre=("roca",))
    musgo_top(L, r, ("roca",), 0.4)
    L.mata(-32, 40, -6, -26, 47, 2)
    Bq = Z(-27, 27, 0, 48, -1, 2, 662)   # barrotes con punta de lanza (plano z = 0) y travesaños detrás (z = 1)
    rs = []
    for k, x in enumerate((-22, -14, -6, 2, 10, 18)):
        h = 45 if k % 2 == 0 else 42
        rs += [(x, 2, x + 2, h - 3, 0), (x, h - 3, x + 2, h, 2.0)]
    Bq.lam(2, 0, rs, "hierro")
    Bq.lam(2, 1, [(-27, 8, 27, 10, -0.8), (-27, 32, 27, 34, -0.8)], "hierro")
    s = sel(Bq, "hierro")
    ox = s & (gordo(Bq.r, Bq.m.shape, 2) > 0.5)
    Bq.m[ox] = NUM["oxido"]
    Bq.t[ox] = Bq.r.choice([-1, 0, 1], int(ox.sum()))
    Bq.lam(2, -1, [(-25, 24, -21, 34, 1), (-21, 18, -16, 28, 0), (-16, 22, -11, 27, 1.5), (19, 3, 27, 9, 0), (13, 2, 19, 6, 1)], "hoja")  # hiedra
    return [P_(L.sin_piso()), P_(Bq)]


def urna():
    L = zc(28, 48, 28, 671)
    r = L.r
    L.cj(-14, 0, -14, 14, 5, 14, "roca"), L.cj(-10, 5, -10, 10, 20, 10, "roca"), L.cj(-13, 20, -13, 13, 24, 13, "roca", 0.5)
    for lado in CUATRO:
        sillares(L.piel(lado), r, 100, (40, 50), ("roca",), fuerza=0.6)
        R.marco_p(L.piel(lado), -7, 8, 7, 18, 1)
        escurre(L.piel(lado), r, (0, 1, 2, 3), sobre=("roca",))
    musgo_top(L, r, ("roca",), 0.5)
    U = Z(-12, 14, 24, 48, -12, 12, 672)
    U.cj(-8, 24, -8, 8, 37, 8, "huesoA"), U.cj(-5, 37, -5, 5, 41, 5, "huesoA", -0.5), U.cj(-7, 41, -7, 7, 43, 7, "huesoA", 0.8), U.cj(-2, 43, -2, 2, 46, 2, "huesoA", 0.5)
    U.cj(-6, 31, -10, 6, 43, -7, "huesoA", 1.2)  # paño tallado que cae al frente
    X, Y, Zz = U.xyz()
    s = sel(U, "huesoA")
    pano = s & (((Zz < -7) & (Y >= 31)) | (Y >= 41))
    U.t[pano] += np.broadcast_to(np.where((X + Zz) % 3 == 0, -1.8, 0.6), U.m.shape)[pano]
    U.t[pano & (Y == 31)] -= 1.5
    U.t[s & ~pano & (Y % 5 == 0)] -= 1.0
    U.cj(9, 24, -11, 12, 29, -8, "tallo", -0.5), U.cj(10, 29, -10, 11, 32, -9, "azulVela")  # velita azul
    U.esconder("abajo", (U.m > 0) & (Y == 24))
    return [P_(L.sin_piso()), P_(U)]


def toldo():
    partes = []
    Po = Z(-4, 4, 0, 82, -4, 4, 681)   # un poste dorado, cuatro veces
    Po.cj(-2, 0, -2, 2, 73, 2, "oro"), Po.cj(-3, 73, -3, 3, 77, 3, "oro", 1.5)
    X, Y, Zz = Po.xyz()
    Po.t[sel(Po, "oro") & (Y % 12 == 6)] -= 2
    Po.t[sel(Po, "oro") & (Y % 12 == 7)] += 1
    Po.sin_piso()
    for sx in (-1, 1):
        for sz in (-1, 1):
            partes.append(P_(Po, (sx * 54, 0, sz * 42)))
    T = Z(-60, 60, 58, 74, -48, 48, 682)   # la tela de rayas, colgada (más baja al centro) y sus cenefas
    for z0, z1, y in ((-48, -32, 70), (-32, -14, 68), (-14, 14, 66), (14, 32, 68), (32, 48, 70)):
        T.cj(-60, y, z0, 60, y + 3, z1, "lapis")
    rs = []
    for k in range(12):
        x = -60 + 10 * k
        rs.append((x, 65 if k % 2 else 61, x + 10, 70, 0))
    T.lam(2, -48, rs, "lapis"), T.lam(2, 47, rs, "lapis")
    X, Y, Zz = T.xyz()
    tela = sel(T, "lapis")
    raya = np.broadcast_to((X + 60) // 10 % 2 == 1, T.m.shape)
    T.m[tela & raya] = NUM["arena"]
    tela = sel(T, "lapis", "arena")
    moteado(T, T.r, ("lapis", "arena"), 2, 0.5)
    T.t[tela & np.broadcast_to((X + 60) % 10 == 0, T.m.shape)] -= 1.6   # costura
    T.t[tela & (Y < 70) & ((Zz == -48) | (Zz == 47)) & ~correr(T.m > 0, 1, -1)] = 3.0  # fleco claro
    partes.append(P_(T))
    A = Z(-46, 46, 0, 2, -32, 32, 683)   # alfombra
    A.lam(1, 0, [(-44, -30, 44, 30, 0)], "lona", lados=("arriba",))
    X, Y, Zz = A.xyz()
    al = sel(A, "lona")
    d = np.broadcast_to(np.minimum(44 - np.abs(X + 0.5), 30 - np.abs(Zz + 0.5)), A.m.shape)
    A.m[al & (d >= 3) & (d < 6)] = NUM["arena"]
    A.m[al & (d >= 9)] = NUM["lapis"]
    romb = np.broadcast_to((np.abs((X + 400) % 16 - 8) + np.abs((Zz + 400) % 16 - 8)) < 4, A.m.shape)
    A.m[al & (d >= 11) & romb] = NUM["arena"]
    A.t[al & (d < 1)] = 2
    A.t[al & np.broadcast_to((X + Zz) % 2 == 0, A.m.shape)] -= 0.6
    partes.append(P_(A))
    C = Z(-40, 50, 1, 28, -20, 26, 684)   # cojines y ánforas
    for x, z, w, dd, mat in ((-30, -8, 16, 14, "lona"), (-8, 6, 14, 14, "morado"), (10, -14, 15, 13, "arena")):
        C.cj(x, 1, z, x + w, 5, z + dd, mat), C.cj(x + 2, 5, z + 2, x + w - 2, 7, z + dd - 2, mat, 1)
    X, Y, Zz = C.xyz()
    for mat in ("lona", "morado", "arena"):
        q = sel(C, mat)
        C.t[q & (Y == 4)] += 1.5
        C.t[q & (Y == 1)] -= 1.5
    for x, z, f in ((34, 12, 1.0), (41, -4, 0.8)):
        for a, y0, y1 in ((3, 1, 3), (6, 3, 12), (7, 12, 19), (3, 19, 25)):
            C.cj(x - int(a * f), max(1, int(y0 * f)), z - int(a * f), x + int(a * f), int(y1 * f), z + int(a * f), "barro")
    q = sel(C, "barro")
    C.m[q & (Y >= 13) & (Y < 16)] = NUM["lapis"]
    C.t[q & ((Y == 12) | (Y == 16))] = 2.5
    moteado(C, C.r, ("lona", "morado", "arena", "barro"), 2, 0.5)
    partes.append(P_(C.sin("abajo")))
    return partes


def esfinge():
    S = Z(-24, 24, -8, 62, -58, 50, 691)
    r = S.r
    S.cj(-16, -8, -20, 16, 26, 22, "arena"), S.cj(-16, -8, 22, 16, 21, 46, "arena"), S.cj(-20, -8, 22, 20, 17, 44, "arena")  # lomo y ancas
    S.cj(-14, -8, -30, 14, 34, -18, "arena")  # pecho
    S.cj(-19, -8, -56, -8, 9, -22, "arena"), S.cj(8, -8, -56, 19, 9, -22, "arena")  # patas
    S.cj(-10, 34, -32, 10, 54, -14, "arena", 0.5)  # cabeza
    S.cj(-12, 50, -32, 12, 58, -12, "lapis"), S.cj(-18, 28, -29, -10, 54, -15, "lapis"), S.cj(10, 28, -29, 18, 54, -15, "lapis")  # tocado
    S.cj(-16, 20, -32, -10, 34, -27, "lapis"), S.cj(10, 20, -32, 16, 34, -27, "lapis"), S.cj(-12, 30, -15, 12, 54, -8, "lapis")
    S.cj(-2, 40, -34, 2, 44, -32, "arena", 0.5), S.cj(-3, 30, -34, 3, 34, -31, "arena", -0.5)  # nariz rota y barba
    S.cj(-2, 54, -34, 2, 60, -31, "oro")
    X, Y, Zz = S.xyz()
    s = sel(S, "lapis")
    oro = s & (Y // 3 % 2 == 0)
    S.m[oro] = NUM["oro"]
    gast = (s | oro) & (ruido3(S.m.shape, (7, 7, 7), 9) > 0.6)  # despintado
    S.m[gast] = NUM["arena"]
    S.t[gast] = -0.5
    for lado in CUATRO:
        P = S.piel(lado)
        sillares(P, r, 12, (16, 26), ("arena",), fuerza=0.8)
    P = S.piel("frente")
    P.tono(P.rect(-7, 44, -3, 47) | P.rect(3, 44, 7, 47), -3.5), P.tono(P.rect(-7, 47, -3, 48) | P.rect(3, 47, 7, 48), -2), P.tono(P.rect(-4, 37, 4, 38), -3)
    P.tono(P.rect(-18, 0, -16, 6) | P.rect(-13, 0, -11, 6) | P.rect(11, 0, 13, 6) | P.rect(16, 0, 18, 6), -2.5)  # dedos
    grieta(P, r, 6, 30, 22, 0.3), grieta(S.piel("der"), r, 4, 24, 20, -0.4), grieta(S.piel("izq"), r, -10, 20, 16, 0.4)
    mugre(P, 10)
    A = zc(72, 14, 112, 692)  # arena que la tapa
    for b in ((-34, 0, 14, 34, 7, 54), (-28, 7, 26, 30, 12, 52), (-36, 0, -16, -16, 5, 20), (18, 0, -30, 36, 4, 10), (-30, 0, -44, -18, 3, -20), (-10, 0, -54, 12, 3, -40)):
        A.cj(*b, "arena", 1.0)
    moteado(A, A.r, ("arena",), 2, 0.8)
    X, Y, Zz = A.xyz()
    A.t[sel(A, "arena")] += np.broadcast_to(np.where((Zz + X // 3) % 5 == 0, -1.0, 0), A.m.shape)[sel(A, "arena")]
    return al_piso([P_(S.sin("abajo"), (0, 3, 2), (-5, 0, 6), (0, 0, 0))], -6) + [P_(A.sin_piso())]


def costilla(sem, tramos):
    L = Z(0, 84, 0, 116, -4, 4, sem)
    r = L.r
    for k, (x0, x1, y0, y1) in enumerate(tramos):
        L.cj(x0, y0, -4 + (k > 2), x1, y1, 4 - (k > 2), "hueso")
    moteado(L, r, ("hueso",), 2, 0.6)
    degrade(L, ("hueso",), 1, -2.2, 0.6)
    P = L.piel("frente")
    for _ in range(3):
        grieta(P, r, int(r.integers(10, 80)) - 0, int(r.integers(30, 100)), 14, -0.5)
    X, Y, Zz = L.xyz()
    s = sel(L, "hueso") & (Y < 10) & (gordo(r, L.m.shape, 2) > 0.45 + 0.05 * Y)
    L.m[s] = NUM["tierraS"]
    v = musgo_top(L, r, ("hueso",), 0.66)
    return L.sin_piso()


def costillar():
    S1, S2, S3 = hueso_palo(701, 50, 10, -3.0, -1.6, True).sin_piso(), hueso_palo(702, 46, 9, -1.8, -1.2), hueso_palo(703, 46, 8, -1.4, -0.6)
    S3r = hueso_palo(704, 20, 8, -1.4, -0.4)
    P0, P1, P2, P3 = (75, -2, 0), (69, 46, 0), (48, 86, 0), (6, 107, 0)
    partes = []

    def rib(z, lado, rota=False, f=1.0):
        pts = [np.array(p, float) * (f, f, 1) for p in (P0, P1, P2, P3)]
        ps = []
        for L, A, B in ((S1, pts[0], pts[1]), (S2, pts[1] - (0, 2, 0), pts[2]), (S3r if rota else S3, pts[2] - (-1, 2, 0), pts[3])):
            Lq, kw = viga(L, tuple(A + (0, 0, z)), tuple(B + (0, 0, z)))
            if lado < 0:   # el otro lado: media vuelta alrededor del eje del costillar
                R_ = matriz((0, 180, 0)) @ matriz(kw["giro"])
                A2 = np.array((-A[0], A[1], z))
                d = np.array((-(B - A)[0], (B - A)[1], 0.0))
                Lq, kw = viga(L, tuple(A2), tuple(A2 + d))
            ps.append((Lq, kw))
        return ps
    for z, f, rd, ri in ((-48, 0.9, False, False), (-24, 1.0, False, False), (0, 1.0, False, False), (24, 1.0, False, True), (48, 0.92, True, False)):
        partes += rib(z, 1, rd, f) + rib(z, -1, ri, f)
    Sp = Z(-12, 12, 92, 124, -58, 40, 705)   # el espinazo
    r = Sp.r
    Sp.cj(-6, 100, -54, 6, 109, 34, "hueso", -1.5)
    for z in (-48, -24, 0, 24):
        y = 97 if z == -48 else 102
        Sp.cj(-9, y, z - 7, 9, y + 12, z + 7, "hueso", -1.0)
        Sp.cj(-3, y + 12, z - 4, 3, y + 15, z + 3, "hueso", -0.4)
    moteado(Sp, r, ("hueso",), 2, 0.7)
    musgo_top(Sp, r, ("hueso",), 0.62)
    for lado in ("der", "izq"):
        escurre(Sp.piel(lado), r, (0, 1, 2, 4, 6), sobre=("hueso",))
        grieta(Sp.piel(lado), r, -20, 106, 10, 0.3)
    partes.append(P_(Sp))
    return al_piso(partes)


def craneo_bestia():
    L = Z(-60, 60, -8, 92, -64, 62, 711)
    G = L.gemelo()
    r = L.r
    H = "hueso"
    L.cj(-28, -8, 6, 28, 46, 58, H), L.cj(-22, 46, 14, 22, 54, 54, H, 0.4), L.cj(-14, 54, 22, 14, 58, 48, H, 0.6)  # bóveda
    L.cj(-31, 30, 0, 31, 44, 12, H, 0.5)  # cejas
    L.cj(-18, -8, -50, 18, 30, 8, H), L.cj(-10, 30, -40, 10, 35, 4, H, 0.4), L.cj(-15, -8, -60, 15, 24, -50, H, 0.3)  # hocico
    L.cj(-32, 4, 8, -28, 26, 40, H, -0.4), L.cj(28, 4, 8, 32, 26, 40, H, -0.4)  # pómulos
    L.quita(-6, 14, -61, -1, 21, -54), L.quita(1, 14, -61, 6, 21, -54)  # nariz
    for s in (-1, 1):  # cuencas con brasa
        a, b = (min(s * 12, s * 26), max(s * 12, s * 26))
        L.quita(a, 20, -1, b, 34, 9)
        L.cj(a + 4, 24, 8, b - 4, 30, 9, "brasaOjo")
        for k, z in enumerate((-46, -36, -26, -14)):  # dientes
            L.cj(min(s * 18, s * 14), -8, z, max(s * 18, s * 14), -1, z + 5, "tallo", 0)
    # cuernos: uno entero, uno roto
    for (x0, y0, z0, x1, y1, z1) in ((28, 34, 30, 42, 46, 44), (38, 42, 31, 50, 60, 43), (46, 56, 32, 55, 68, 42), (50, 64, 33, 56, 73, 40)):
        L.cj(x0, y0, z0, x1, y1, z1, H, 0.8)
    for (x0, y0, z0, x1, y1, z1) in ((-42, 34, 30, -28, 46, 44), (-50, 42, 31, -38, 58, 43), (-54, 56, 32, -48, 62, 38)):
        L.cj(x0, y0, z0, x1, y1, z1, H, 0.8)
    moteado(L, r, (H,), 2, 0.7)
    degrade(L, (H,), 1, -3.0, -0.6)
    X, Y, Zz = L.xyz()
    cu = sel(L, H) & (np.abs(X + 0.5) > 28) & (Y > 33)
    L.t[cu] += np.broadcast_to(np.where(Y % 6 == 0, -2.0, 0.3), L.m.shape)[cu]
    hoyo = sel(L, H) & (Zz < 12) & (Zz > -2) & (Y >= 19) & (Y < 35) & (np.abs(X + 0.5) > 11) & (np.abs(X + 0.5) < 27)
    L.t[hoyo] -= 3.5
    L.t[sel(L, H) & (Zz < -52) & (Y >= 13) & (Y < 22) & (np.abs(X + 0.5) < 7)] -= 3.5
    for lado, lista in (("frente", [(0, 44, 26)]), ("arriba", [(4, 30, 40), (-12, -20, 30)]), ("der", [(20, 30, 30)]), ("izq", [(-10, 34, 26)])):
        for a, b, n in lista:
            grieta(L.piel(lado), r, a, b, n, 0.3)
    P = L.piel("arriba")
    P.tono(P.rect(-1, -44, 1, 54), -2.2)  # sutura
    musgo_top(L, r, (H,), 0.7)
    for lado in ("der", "izq", "atras"):
        escurre(L.piel(lado), r, (0, 1, 2, 4), sobre=(H,))
    g, art = (-8, 0, 8), (0, 0, 0)
    return mueve(al_piso([P_(L.sin("abajo"), (0, 6, 0), g, art), P_(G, (0, 6, 0), g, art)], -10), (0, 0, 3))


def alambique():
    L = zc(48, 56, 40, 721)   # el mueble
    r = L.r
    L.cj(-24, 22, -15, 24, 25, 15, "miel")
    for sx in (-1, 1):
        for sz in (-1, 1):
            L.cj(min(sx * 23, sx * 20), 0, min(sz * 14, sz * 11), max(sx * 23, sx * 20), 22, max(sz * 14, sz * 11), "tronco")
    L.cj(-24, 25, 12, -21, 54, 15, "tronco"), L.cj(21, 25, 12, 24, 54, 15, "tronco"), L.cj(-21, 42, 9, 21, 44, 15, "miel")  # repisa
    tablas(L.piel("arriba"), r, 6, mats=("miel",)), tablas(L.piel("frente"), r, 100, mats=("miel",), horizontal=True)
    veta(L, r, "tronco", 1, 0.8)
    L.esconder("abajo", sel(L, "miel"))
    O = Z(-24, 24, 25, 56, -15, 15, 722)   # lo de encima
    # matraces: verde y naranja encendidos
    O.cj(-19, 25, -10, -11, 32, -2, "caldo"), O.cj(-16, 32, -7, -14, 39, -5, "vidrio", 1), O.cj(-17, 39, -8, -13, 40, -4, "vidrio", 2)
    O.cj(11, 25, -1, 19, 32, 7, "caldoN"), O.cj(14, 32, 2, 16, 41, 4, "vidrio", 1), O.cj(13, 41, 1, 17, 42, 5, "vidrio", 2)
    O.cj(1, 25, 5, 7, 30, 11, "vidrio"), O.cj(3, 30, 7, 5, 35, 9, "vidrio", 1.5)
    # alambique de cobre con su tubo
    O.cj(-6, 25, -12, 4, 34, -2, "cobre"), O.cj(-4, 34, -10, 2, 38, -4, "cobre", 1), O.cj(-2, 38, -8, 12, 40, -6, "cobre", 1.2), O.cj(10, 33, -8, 12, 38, -6, "cobre", 0)
    # libro abierto y vela
    O.cj(-11, 25, 3, 0, 26, 12, "lona", -1), O.cj(-10, 26, 4, -1, 27, 11, "tallo", 0)
    P = O.piel("arriba")
    M = P.hoja()
    for b in (5, 7, 9):
        P.rect(-9, b, -7, b + 1, M), P.rect(-4, b, -2, b + 1, M)
    P.mat(M & P.mats("tallo"), "tronco", -1)
    P.tono(P.rect(-6, 4, -5, 11) & P.mats("tallo"), -2.5)
    O.cj(19, 25, -13, 22, 31, -10, "tallo", -0.5), O.cj(20, 31, -12, 21, 34, -11, "caldoN")
    O.esconder("abajo", (O.m > 0) & (O.xyz()[1] == 25))
    Fr = Z(-22, 22, 44, 56, 8, 16, 723)   # los frascos de la repisa
    Fr.cj(-18, 44, 10, -13, 50, 14, "morado"), Fr.cj(-17, 50, 11, -14, 52, 13, "coco"), Fr.cj(-6, 44, 10, -2, 49, 14, "vidrio", 1), Fr.cj(4, 44, 10, 10, 48, 14, "barro"), Fr.cj(14, 44, 10, 17, 51, 13, "vidrio", -1)
    Fr.esconder("abajo", (Fr.m > 0) & (Fr.xyz()[1] == 44))
    moteado(O, r, ("cobre", "lona"), 2, 0.6), moteado(Fr, r, ("barro", "morado"), 2, 0.6)
    return [P_(L.sin_piso()), P_(O), P_(Fr)]


# ═════════════ 5. EL PISO ═════════════
GLIFOS = [R.s_cuadros(13, 2), R.s_espiral(13, 2), R.s_rombo(6, 2), R.s_cuadros(11, 2), R.s_espiral(13, 2, 2), R.s_marco(13, 9, 2), R.s_rombo(7, 3), R.s_espiral(11, 2, 1)]


def plaza_runas():
    n = 136
    L = Z(-n, n, 0, 2, -n, n, 801)
    G = L.gemelo(0.12)
    r = L.r
    # disco de bloques de 8 con la orilla comida
    k = 8
    c = (np.arange(2 * n // k) + 0.5) * k - n
    d = np.hypot(c[:, None], c[None, :])
    ang = np.arctan2(c[None, :], c[:, None])
    borde = 126 + 7 * np.sin(ang * 5 + 1) + 5 * np.sin(ang * 9 + 2) + r.uniform(-5, 5, d.shape)
    M = np.kron(d < borde, np.ones((k, k), bool))
    for yy in range(2):
        L.m[:, yy, :][M] = NUM["arena"]
    P = L.piel("arriba")
    sillares(P, r, (18, 26), (18, 34), ("arena",), fuerza=0.9)
    a, b = np.indices(P.n)
    rr = np.hypot(a - n + 0.5, b - n + 0.5)
    for r0 in (62, 108):  # dos anillos de junta
        P.tono((rr >= r0) & (rr < r0 + 1.5), -2.4), P.tono((rr >= r0 + 1.5) & (rr < r0 + 2.5), 0.8)
    P.tono((rr >= 64) & (rr < 108), -0.5)
    # losas faltantes: asoma la tierra con pasto
    falta = (ruido3((*P.n, 1), 26, 11)[..., 0] > 0.7) & ((rr > 112) | (rr < 56) & (rr > 16))
    falta = np.kron(falta[::4, ::4], np.ones((4, 4), bool))
    P.mat(falta, "tierraS", -0.5 + gordo(r, P.n, 2) * 1.5)
    orilla = falta & ~(np.roll(falta, 1, 0) & np.roll(falta, -1, 0) & np.roll(falta, 1, 1) & np.roll(falta, -1, 1))
    P.tono(orilla, -1.6)
    P.mat(falta & (gordo(r, P.n, 2) > 0.62), "hoja", tonos_hoja(r, P.n))
    tapete(P, r, 0.2, celda=7, sobre=("arena",))
    # anillo de glifos turquesa muy gastados
    Mg = P.hoja()
    for i, D in enumerate(GLIFOS):
        q = i * 2 * np.pi / len(GLIFOS) + 0.2
        P.pon(D, 86 * np.cos(q), 86 * np.sin(q), Mg)
    Mg &= P.mats("arena")
    vivo = np.kron(r.random((2 * n // 4, 2 * n // 4)) > 0.55, np.ones((4, 4), bool))
    P.luz(G, Mg & vivo, "turquesa")
    P.mat(Mg & ~vivo, "pluma", -1.5)
    C = P.pon(R.s_cuadros(25, 3), 0, 0)
    P.tono(C & P.mats("arena"), -1.8)
    return [P_(L.sin_piso(), (-4, 0, -4)), P_(G, (-4, 0, -4))]


def huella():
    L = Z(-40, 40, 0, 3, -24, 24, 811)
    r = L.r
    k = 2
    cx, cz = (np.arange(80 // k) + 0.5) * k - 40, (np.arange(48 // k) + 0.5) * k - 24
    o1, o2 = escalones(40, 4, 2, 5, 1) * 2, escalones(40, 5, 2, 6, 1) * 2
    M = (cz[None, :] < 20 + o1[:, None]) & (cz[None, :] > -20 + o2[:, None]) & (np.abs(cx[:, None]) < 40 - np.abs(cz[None, :]) * 0.45 + r.integers(-1, 2, (1, 24)) * 2)
    M = np.kron(M, np.ones((k, k), bool))
    L.veo = np.full(L.m.shape, 63, np.uint8)
    L.m[:, 0, :][M] = NUM["tierraS"]
    L.veo[:, 0, :][M] = N.bits("arriba")
    P = L.piel("arriba")
    a, b = np.indices(P.n)
    T = -np.abs(b - 24) / 14.0 + 1.0 + np.where(gordo(r, P.n, 2) > 0.8, 0.8, 0) - np.where(gordo(r, P.n, 2) < 0.15, 0.9, 0)
    P.tono(P.ok, T.astype(np.float32))
    orilla = P.ok & ~(np.roll(P.ok, 2, 0) & np.roll(P.ok, -2, 0) & np.roll(P.ok, 2, 1) & np.roll(P.ok, -2, 1))
    P.tono(orilla, -1.2)
    P.mat(orilla & (gordo(r, P.n, 2) > 0.6), "hoja", tonos_hoja(r, P.n))
    for _ in range(9):  # piedritas pintadas
        a0, b0 = int(r.integers(6, 72)), int(r.integers(10, 38))
        Mq = P.hoja()
        Mq[a0:a0 + int(r.integers(2, 5)), b0:b0 + int(r.integers(2, 4))] = True
        P.mat(Mq, "roca", 1.5)
        S = np.roll(Mq, 1, 1) & ~Mq
        P.tono(S, -1.5)
    for x, z, w, d in ((-26, -8, 9, 7), (-4, 3, 10, 8), (16, -9, 8, 8), (24, 4, 7, 6)):  # piedras planas de bulto
        L.cj(x, 0, z, x + w, 2, z + d, "roca", 0.8)
        L.veo[L.b(x, 0, z, x + w, 2, z + d)[0]:L.b(x, 0, z, x + w, 2, z + d)[3], 0:2, L.b(x, 0, z, x + w, 2, z + d)[2]:L.b(x, 0, z, x + w, 2, z + d)[5]] = 63
    moteado(L, r, ("roca",), 2, 0.5)
    return [P_(L.sin_piso())]


def hoja_pala(sem, largo, ancho, punta=0, rasga=(), mat="hoja"):
    """Media hoja de plátano: tabla de 2 de grueso hacia +x; nervio claro y costillas pintadas."""
    w = ancho // 2
    L = Z(0, largo + punta, 0, 2, -w, w, sem)
    L.cj(0, 0, -w, largo, 2, w, mat)
    if punta:
        L.cj(largo, 0, -w + 3, largo + punta, 2, w - 3, mat)
    for a, b, lado in rasga:
        L.quita(a, 0, (w - 4 if lado > 0 else -w), b, 2, (w if lado > 0 else -w + 4))
    X, Y, Zz = L.xyz()
    s = sel(L, mat)
    az = np.abs(Zz + 0.5)
    t = np.where(az < 1, 2.4, np.where(((X + az.astype(int)) % 4 == 0), -1.5, 0.3)) - (az > w - 1.5) * 0.7 + (X // 9 % 2) * 0.4 + 0 * Y
    L.t[s] = np.broadcast_to(t, L.m.shape)[s]
    L.t[s & (Y == 0)] -= 1.0
    return L


def hueso_palo(sem, largo, g, t0=-2.5, t1=-0.8, tierra=False):
    """Tramo de costilla: poste de hueso viejo con grietas pintadas."""
    L = Z(-g // 2, g - g // 2, 0, largo, -4, 4, sem)
    r = L.r
    L.cj(-g // 2, 0, -4, g - g // 2, largo, 4, "hueso")
    moteado(L, r, ("hueso",), 2, 0.7)
    degrade(L, ("hueso",), 1, t0, t1)
    X, Y, Zz = L.xyz()
    s = sel(L, "hueso")
    L.t[s & np.broadcast_to((ruido3(L.m.shape, (3, 14, 3), sem) > 0.7), L.m.shape)] -= 1.6   # estrías a lo largo
    if tierra:
        q = s & (Y < 9) & (gordo(r, L.m.shape, 2) > 0.4 + 0.06 * Y)
        L.m[q] = NUM["tierraS"]
    else:
        v = musgo_top(L, r, ("hueso",), 0.75)
    return L


# ═════════════ el modelo ═════════════
TOPES = dict(TaludA=110, TaludB=110, TaludC=110, TaludD=70, TaludRocaA=150, TaludRocaB=150, TaludRocaC=90, Junco=130, Nenufar=100, PiedraRio=90,
             Platanera=420, HojaGigante=260, Bambu=420, MataFlor=220, TroncoCaido=380, ArbolMuerto=520, HongoGigante=400, HongoMedio=200,
             Empalizada=260, Atalaya=850, Carreta=480, Barricada=200, Reja=230, Urna=160, Toldo=460, EsfingeChica=700, Costillar=520, CraneoBestia=850, Alambique=380,
             PlazaRunas=620, Huella=160)
PIEZAS = {"TaludA": lambda: talud("A"), "TaludB": lambda: talud("B"), "TaludC": lambda: talud("C"), "TaludD": lambda: talud("D"),
          "TaludRocaA": lambda: talud_roca("A"), "TaludRocaB": lambda: talud_roca("B"), "TaludRocaC": lambda: talud_roca("C"),
          "Junco": junco, "Nenufar": nenufar, "PiedraRio": piedra_rio,
          "Platanera": platanera, "HojaGigante": hoja_gigante, "Bambu": bambu, "MataFlor": mata_flor, "TroncoCaido": tronco_caido, "ArbolMuerto": arbol_muerto,
          "HongoGigante": hongo_gigante, "HongoMedio": hongo_medio,
          "Empalizada": empalizada, "Atalaya": atalaya, "Carreta": carreta, "Barricada": barricada, "Reja": reja, "Urna": urna, "Toldo": toldo, "EsfingeChica": esfinge,
          "Costillar": costillar, "CraneoBestia": craneo_bestia, "Alambique": alambique, "PlazaRunas": plaza_runas, "Huella": huella}


def hacer(carpeta="sal", solo=None):
    M = Mod("Selva")
    for n, f in PIEZAS.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"])
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²")
    resumen(ficha, TOPES)
    return ficha


if __name__ == "__main__":
    carpeta = sys.argv[1] if len(sys.argv) > 1 else "sal"
    solo = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    hacer(carpeta, solo)
