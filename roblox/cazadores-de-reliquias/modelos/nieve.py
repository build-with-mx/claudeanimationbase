"""El valle nevado («El Valle del Coloso Dormido») en pixel art para «Cazadores de Reliquias»: UN modelo, `Nieve`
(orillas de nieve, bosque de pinos, guarida de lobos, campamentos de los guerreros helados y los huesos de la bestia del lago).

Uso: nieve.py [carpeta] [Pieza,Pieza…]      nieve.py choques   (sólo escribe sal/Nieve_choques.json)
Hermano de roja.py y selva.py (de ahí salen el lienzo `Z`, las láminas y el exportador `Mod`): bloques gordos, el relieve se PINTA,
varias partes hacen UNA pieza. Frente −Z, piso y = 0. 8 cubitos = 1 stud; lo grande va con cubitos de 2 (`k=2`: 4 por stud).
"""
import sys
import json
from pathlib import Path
from selva import *

for _n, _m in {
    # nieve: el índice 5 es el piso del juego (#C6D8F0); sombra #8FA9D6, lomos #D9E8FA. Nunca blanco.
    "nieve": Material(["#6F8AC2", "#7F99CC", "#8FA9D6", "#A2B9E0", "#B5C9E9", "#C6D8F0", "#D0E0F5", "#D9E8FA", "#E2EEFC"], 5, ruido=0.2, filo=0.5),
    "rocaN": Material(["#1C2242", "#2A3358", "#353F68", "#424D7A", "#525E8E", "#6A7AA8", "#8292BC", "#9CAACC"], 3, ruido=0.6, filo=0.8),
    "tierraH": Material(["#1A1A3A", "#24244A", "#302E5C", "#3E3B70", "#4E4A84", "#605E98", "#7878AE"], 3, ruido=0.6, filo=0.3),
    "pino": Material(["#0A1E2C", "#12343F", "#173F48", "#1D4C52", "#245A5B", "#2F6E6A", "#3E8378", "#55998A"], 3, ruido=0.5, filo=0.7),
    "madera": Material(["#221A28", "#3A2E3C", "#483A48", "#584654", "#685462", "#7A6270", "#8E7684", "#A48C98"], 3, ruido=0.6, filo=0.8),
    "huesoN": Material(["#4A5878", "#5E6C8E", "#74829E", "#8C9CB8", "#A2B0C8", "#B8C4D6", "#CAD2E0", "#D6DCE6", "#E2E8EE"], 4, ruido=0.5, filo=0.9),
    "hielo": Material(["#1F5FA8", "#2E78BC", "#4A94CC", "#6CB0DA", "#8FD0E8", "#B4E4F2", "#CFF4FA"], 3, ruido=0.4, filo=0.9),
    "sillarA": Material(["#121830", "#1A2240", "#242D52", "#2F3962", "#3C4874", "#4C5A88", "#60709C", "#7A8AB2"], 3, ruido=0.6, filo=0.8),
    "piel": Material(["#2A2436", "#3E3448", "#544658", "#6A5A68", "#82707A", "#9A888E", "#B2A2A4", "#C8BCBC"], 3, ruido=0.5, filo=0.6),
    "telaM": Material(["#0A1230", "#101C44", "#182858", "#22366E", "#2E4686", "#3E5A9E", "#5674B4"], 3, ruido=0.4, filo=0.6),
    "negroA": Material(["#0A1024", "#0E1630", "#141E3E", "#1A264C", "#22305C"], 1, ruido=0.3, filo=0.0),
    "pastoH": Material(["#56749A", "#6E90B0", "#88AAC4", "#A4C4D8", "#C0DCEA", "#DAEEF6"], 2, ruido=0.3, filo=0.0),
    "brasaAz": Material(["#10244C", "#1A3C78", "#2A5CA8", "#4288D6", "#6FC4FF", "#A4DCFF", "#D4F0FF"], 3, ruido=0.4, filo=0.0),
    "hierroN": Material(["#10162A", "#1C2438", "#2C364C", "#404C64", "#58667E", "#74849C", "#98A8BC"], 3, 0.2, 0.6, 0.5, 1.1),
    "aurora": Material(luz="#57E8D8", derrame=2, fuerza=0.4),
    "brasaL": Material(luz="#6FC4FF", derrame=3, fuerza=0.45),
}.items():
    material(_n, _m)


# ═════════════ ayudas ═════════════
def cambia(L, **pares):
    """Cambia materiales de un lienzo ya pintado: viejo="nuevo" o viejo=("nuevo", +tono)."""
    m0 = L.m.copy()
    for a, b in pares.items():
        nuevo, dt = (b, 0.0) if isinstance(b, str) else b
        s = m0 == NUM[a]
        L.m[s] = NUM[nuevo]
        L.t[s] += dt
    return L


def crece(M):
    D = M.copy()
    D[1:] |= M[:-1]
    D[:-1] |= M[1:]
    D[:, 1:] |= M[:, :-1]
    D[:, :-1] |= M[:, 1:]
    return D


def texto(dibujo, signo="#"):
    """Dibujo de texto → máscara [v][u] (v hacia abajo), como las del taller."""
    return np.array([[c in signo for c in fila_] for fila_ in dibujo])


def cjs(L, cajas, mat, tono=0.0):
    """Varias cajas (x0, y0, z0, x1, y1, z1[, tono]) del mismo material."""
    for b in cajas:
        L.cj(*b[:6], mat, b[6] if len(b) > 6 else tono)


def G3(L):
    return [np.broadcast_to(q, L.m.shape) for q in L.xyz()]


def nevar(L, r, sobre, umbral=0.35, celda=6):
    """Nieve PINTADA en lo que mira al cielo (no gasta triángulos): el cubito de arriba cambia de material."""
    sol = L.m > 0
    top = sel(L, *sobre) & ~correr(sol, 1, 1)
    a = ruido3(L.m.shape, (celda, 300, celda), int(r.integers(1 << 30)))
    v = top & (a > umbral)
    L.m[v] = NUM["nieve"]
    return v


def nieve_tonos(L, r, k=2, piso=-0.4, f=1.0):
    """Tonos de TODA la nieve del lienzo: lo que mira al cielo, del tono del piso (con manchas); debajo, sombra azul que baja."""
    s = sel(L, "nieve")
    if not s.any():
        return
    sol = L.m > 0
    arr, aba = ~correr(sol, 1, 1), ~correr(sol, 1, -1)
    g = gordo(r, L.m.shape, k)
    mot = np.where(g > 0.82, 0.6, np.where(g < 0.2, -0.8, 0.0)) * f
    bajo1 = correr(arr & s, 1, 1)          # el cubito de arriba es la capa de encima
    bajo2 = correr(bajo1 & s, 1, 1)
    t = np.where(arr, piso + mot, np.where(bajo1, -1.3 + mot * 0.6, np.where(bajo2, -2.0 + mot * 0.5, -2.6)))
    t = np.where(aba & ~arr, t - 0.8, t)
    L.t[s] = t[s]


def pinta_pena(L, r, mat="rocaN", abajo=-1.3, arriba=0.6, k=2, fracturas=True):
    """Roca azul violeta: manchas gordas, más clara arriba, cantos de arriba claros y dos o tres fracturas a lo ancho."""
    s = sel(L, mat)
    if not s.any():
        return
    moteado(L, r, (mat,), k, 0.6)
    degrade(L, (mat,), 1, abajo, arriba)
    sol = L.m > 0
    L.t[s & ~correr(sol, 1, 1)] += 0.9
    L.t[s & ~correr(sol, 1, -1)] -= 1.0
    if fracturas:
        X, Y, Zz = G3(L)
        n = L.m.shape
        o = (ruido3(n, (9, 300, 9), int(r.integers(1 << 30))) * 5).astype(int)
        y = int(r.integers(4, 9))
        while y < n[1] - L.cy - 3:
            q = s & (Y + o == y)
            L.t[q] -= 1.7
            L.t[s & (Y + o == y - 1)] += 0.7
            y += int(r.integers(9, 15))


def veta_hielo(P, a, b, largo, da=1, r=None, mat="hielo", g=1):
    """Veta de hielo PINTADA que baja en diagonal desde (a, b) centradas: tramos derechos con quiebres, filo claro arriba."""
    a, b = int(a + P.c0[0]), int(b + P.c0[1])
    M = P.hoja()
    k = 0
    while k < largo and b - k >= 0:
        n = int(r.integers(2, 5)) if r is not None else 3
        b0, b1 = max(0, b - k - n), max(0, b - k)
        if 0 <= a < P.n[0] - g:
            M[a:a + g, b0:b1] = True
        k += n
        a += da
    M &= P.ok
    T = (np.indices(P.n)[1] % 4 == 0) * 1.5 + 0.5
    P.tono(crece(M) & ~M, -0.8)
    P.mat(M, mat, T.astype(np.float32))
    return M


def carambanos(L, eje, k, lista, mat="hielo"):
    """Carámbanos de lámina en el plano `eje` = k: (a, y_de_arriba, ancho, largo). Punta más angosta y más clara."""
    rs = []
    for a, y, w, l in lista:
        rs.append((a, y - l, a + w, y, 0.5))
        if l >= 6:
            rs.append((a + (w > 1), y - l - max(1, l // 3), a + max(1, w - 1) + (w > 1) * 0, y - l, 2.0))
    L.lam(eje, k, rs, mat)


def garras(P, a, b, largo=10, sep=3, n=3, dt=-2.4, sesgo=1):
    """Tres raspones paralelos PINTADOS (marcas de garras), que bajan en diagonal desde (a, b) centradas."""
    a, b = int(a + P.c0[0]), int(b + P.c0[1])
    M = P.hoja()
    for i in range(n):
        for k in range(largo - abs(i - n // 2) * 2):
            x, y = a + i * sep + (k // 2) * sesgo, b - k - abs(i - n // 2)
            if 0 <= x < P.n[0] and 0 <= y < P.n[1]:
                M[x, y] = True
    M &= P.ok
    S = np.zeros_like(M)
    S[1:] = M[:-1]
    P.tono(S & ~M, 1.2)
    P.tono(M, dt)
    return M


# ═════════════ 1. LAS ORILLAS DEL TERRENO ═════════════
BANDA = 6   # grueso del labio (cubitos)


def tramado(L):
    """Medio tono de ajedrez: sumado a un degradado, lo deja TRAMADO como en la postal (pixel art de verdad, sin gastar nada)."""
    X, Y, Zz = L.xyz()
    return np.broadcast_to(((X + Y + Zz) % 2) * 0.5 - 0.25, L.m.shape)


def labio_nieve(W, y, lobulos, bultos, sem, punta=4):
    """El labio gordo de nieve. y = altura (cubitos) de la orilla; su cara de arriba queda en y + 0.75 (2.09 studs).
    lobulos: (x0, ancho, largo) lenguas anchas y redondeadas que cuelgan bajo la banda, un cubito metidas (láminas: 2 triángulos cada tramo);
    bultos: (x0, x1, sale, baja) lomos de bulto que salen más. En los dos extremos, medio lóbulo igual y el labio sale 5 cubitos."""
    L = Z(-W // 2, W // 2, y - 18, y + 1, -9, 0, sem, dy=0.75)
    r = L.r
    h = W // 2
    L.cj(-h, y - BANDA, -5, h, y, 0, "nieve")
    yb = y - BANDA
    for sg in (-1, 1):       # los extremos: medio lóbulo de 3 de ancho que con el del vecino hace uno de 6
        a0, a1 = (-h, -h + 3) if sg < 0 else (h - 3, h)
        L.cj(a0, yb - punta + 1, -4, a1, yb, -3, "nieve")
        L.cj(a0 if sg < 0 else a0 + 1, yb - punta, -4, a1 - 1 if sg < 0 else a1, yb - punta + 1, -3, "nieve")
    for x0, w, l in lobulos:
        n = 1 if (w < 5 or l < 3) else 2 if (w < 8 or l < 4) else 3
        L.cj(x0, yb - l + n - 1, -4, x0 + w, yb, -3, "nieve")
        for k in range(1, n):
            L.cj(x0 + k + (k > 1), yb - l + n - 1 - k, -4, x0 + w - k - (k > 1), yb - l + n - k, -3, "nieve")
    for x0, x1, sale, baja in bultos:
        L.cj(x0, yb - baja, -sale, x1, y, 0, "nieve")
        L.cj(x0 + 1, yb - baja - 1, -sale + 1, x1 - 1, yb - baja, -3, "nieve")
    X, Y, Zz = G3(L)
    s = sel(L, "nieve")
    sol = L.m > 0
    frente = ~correr(sol, 2, -1)
    d = (y - 1 - Y)   # 0 = la fila de arriba
    g = gordo(r, L.m.shape, 4)
    t = np.where(d == 0, 3.0, np.where(d == 1, 2.2, 1.5 - d * 0.42)) + tramado(L) + np.where(g > 0.85, 0.35, np.where(g < 0.15, -0.35, 0.0))
    aba = ~correr(sol, 1, -1)
    t = np.where(aba & (d >= BANDA), t - 0.9, t)                         # el filo de abajo de cada lengua
    t = np.where((d == BANDA - 1) & aba, t - 0.5, t)                      # y el de la banda
    t = np.where((d == 0) & ~frente, -0.4 + tramado(L) * 0.6, t)          # por arriba, el tono del piso: sólo el canto es claro
    L.t[s] = t[s]
    hoja_ = (Zz == -4) & (Y < yb) & sol                                   # los cantos de las lenguas no se dibujan
    L.esconder("der", hoja_ & (X > -h) & (X < h - 1)), L.esconder("izq", hoja_ & (X > -h) & (X < h - 1)), L.esconder("abajo", hoja_)
    return L.sin("atras", "abajo")


def cara_helada(W, H, sem, tapan=(), piedras=4, hielos=3, sombra=None, monton=()):
    """La pared de tierra helada: un solo rectángulo al frente y todo PINTADO: capas azul violeta, piedras, carámbanos cortos,
    la sombra del labio y nieve arrimada al pie. monton: (x0, x1, alto) nieve que se juntó abajo."""
    sombra = H - 2 if sombra is None else sombra
    E = Z(-W // 2, W // 2, 0, H, -3, 0, sem)
    r = E.r
    E.cj(-W // 2, 0, -3, W // 2, H, 0, "tierraH")
    P = E.piel("frente")
    T = np.zeros(P.n, np.float32)
    y = np.arange(H)[None, :]
    x = np.arange(W)[:, None]
    fin = np.minimum(x, W - 1 - x)
    o1 = np.where(fin[:, 0] < 5, 0, escalones(W, 9, 1, sem + 1, 1))[:, None]
    o2 = np.where(fin[:, 0] < 5, 0, escalones(W, 7, 1, sem + 2, 1))[:, None]
    T += np.where(y < 3 + o1, -0.7, np.where(y < 7 + o2, 0.0, 0.5))
    T += np.where(y == 3 + o1, -0.8, 0) + np.where(y == 2 + o1, 0.5, 0)
    g = gordo(r, P.n, 2)
    T += np.where(g > 0.88, 0.7, np.where(g < 0.1, -0.7, 0))
    T += np.where(y >= sombra, -2.4, np.where(y == sombra - 1, -1.5, np.where(y == sombra - 2, -0.7, 0)))
    for x0, w, l in tapan:
        a0, a1, b = x0 + W // 2, x0 + w + W // 2, sombra - l
        T[max(0, a0):a1 + 1, max(0, b - 2):max(0, b)] -= 1.0
        T[a1:a1 + 1, max(0, b):sombra] -= 0.9
    P.tono(P.ok, T)
    for _ in range(piedras):   # piedras pintadas, con su canto claro y su sombra
        w, hh = [(3, 2), (4, 3), (5, 3), (3, 3), (6, 4)][int(r.integers(5))]
        a, b = int(r.integers(5, W - 5 - w)), int(r.integers(1, max(2, sombra - 2 - hh)))
        M = P.hoja()
        M[a:a + w, b:b + hh] = True
        if w > 3:
            M[a, b] = M[a + w - 1, b] = M[a, b + hh - 1] = M[a + w - 1, b + hh - 1] = False
        Tp = np.zeros(P.n, np.float32)
        Tp[a:a + w, b + hh - 1] = 2.0
        Tp[a:a + w, b] = -1.8
        Tp[a + w - 1, b:b + hh] -= 0.8
        P.mat(M, "rocaN", Tp + float(r.choice([1.0, 1.6, 2.2])))
        S = P.hoja()
        S[a:a + w + 1, max(0, b - 1)] = True
        P.tono(S & ~M, -1.4)
    for _ in range(hielos):    # carámbanos cortos PINTADOS que cuelgan de la sombra
        a = int(r.integers(6, W - 7))
        l = int(r.integers(2, 6))
        M = P.hoja()
        M[a, sombra - l:sombra + 1] = True
        if l > 3:
            M[a + 1, sombra - l + 2:sombra + 1] = True
        Tq = np.zeros(P.n, np.float32)
        Tq[:, :] = 1.0
        Tq[a, sombra - l] = 3.0
        P.mat(M, "hielo", Tq)
    Mn, Tn = P.hoja(), np.zeros(P.n, np.float32)
    for x0, x1, alto in monton:     # nieve arrimada al pie, en escalón
        a0, a1 = x0 + W // 2, x1 + W // 2
        Mn[a0:a1, 0:alto] = True
        Mn[a0 + 2:a1 - 2, alto:alto + 1] = True
    for a in range(3, W - 3):      # y un ribete disparejo a todo lo largo
        if r.random() < 0.55:
            Mn[a, 0] = True
    Tn += np.where(y == 0, -2.0, -1.2) + np.where(g > 0.7, 0.5, 0)
    arr = Mn & ~np.roll(Mn, -1, 1)
    Tn = np.where(arr, Tn + 1.2, Tn)
    P.mat(Mn, "nieve", Tn.astype(np.float32))
    return E.sin("atras", "abajo", "arriba")


def piedras_nieve(W, lista, sem, H=12):
    """Piedras de bulto que salen de la tierra: (x0, x1, alto, sale); gorro de nieve pintado."""
    S = Z(-W // 2, W // 2, 0, H + 1, -9, 0, sem)
    r = S.r
    for x0, x1, a, sale in lista:
        S.cj(x0, 0, -sale, x1, a, 0, "rocaN", float(r.choice([0.6, 1.2])))
        if x1 - x0 >= 8:
            S.cj(x0 + 2, a, -sale + 1, x1 - 1 - (x1 - x0) // 4, a + 2, 0, "rocaN", 1.2)
    moteado(S, r, ("rocaN",), 2, 0.6)
    P = S.piel("frente")
    T = np.zeros(P.n, np.float32)
    T[:, :2] = -1.4
    T[:, 2:4] = -0.6
    P.tono(P.ok, T)
    nevar(S, r, ("rocaN",), 0.2)
    nieve_tonos(S, r, 2, piso=0.4)
    return S.sin("atras", "abajo")


def orilla_nieve(tipo):
    """Escalón sencillo (2 studs): tierra helada pintada, piedras con gorro, labio gordo de nieve con lenguas y un par de carámbanos."""
    W = 32 if tipo == "D" else 64
    if tipo == "A":
        lg = [(-25, 8, 4), (-13, 5, 2), (-5, 10, 6), (18, 9, 5)]
        sem, bu, piedras, mon, car = 1211, [(8, 15, 7, 3)], [(-21, -12, 5, 8)], [(-6, 6, 2), (22, 30, 1)], [(-14, 10, 1, 4)]
    elif tipo == "B":
        lg = [(-26, 6, 3), (-4, 7, 2), (6, 10, 6), (19, 7, 4)]
        sem, bu, piedras, mon, car = 1221, [(-17, -9, 7, 4)], [(13, 21, 4, 8)], [(-30, -20, 2), (0, 9, 1)], [(-20, 10, 1, 3), (4, 10, 1, 4)]
    elif tipo == "C":
        lg = [(-27, 10, 7), (-14, 6, 4), (-5, 8, 8), (6, 5, 3), (22, 6, 6)]
        sem, bu, piedras, mon, car = 1231, [(13, 20, 7, 5)], [(-25, -19, 3, 7)], [(-12, -2, 2), (14, 24, 2)], [(-16, 8, 1, 2), (4, 6, 1, 2)]
    else:
        lg = [(-11, 7, 4), (-1, 9, 6)]
        sem, bu, piedras, mon, car = 1241, [], [(-7, 0, 3, 7)], [(6, 13, 1)], [(10, 10, 1, 3)]
    E = cara_helada(W, 11, sem, lg, piedras=4 if W > 32 else 2, hielos=3 if W > 32 else 1, sombra=10, monton=mon)
    Lb = labio_nieve(W, 16, lg, bu, sem + 1)
    S = piedras_nieve(W, piedras, sem + 2)
    C = Z(-W // 2, W // 2, 0, 12, -6, -3, sem + 3)
    carambanos(C, 2, -4, car)
    return [P_(p) for p in (E, Lb, S, C)]


def orilla_pena_n(tipo):
    """Escalón doble (4 studs): bloques de roca azul violeta, unos más salidos que otros, con repisas nevadas, una veta de hielo,
    carámbanos y el mismo labio de nieve arriba (y = 4)."""
    W = 32 if tipo == "C" else 64
    h = W // 2
    sem = {"A": 1251, "B": 1261, "C": 1271}[tipo]
    K = Z(-h, h, 0, 30, -12, 0, sem)
    r = K.r
    # (x0, x1, y0, y1, sale): en los extremos siempre de piso a techo y sale 5
    if tipo == "A":
        bl = [(-32, -25, 0, 30, 5), (-25, -9, 0, 13, 11), (-25, -13, 13, 30, 7), (-13, -2, 13, 30, 8), (-9, 6, 0, 9, 8), (-2, 9, 9, 30, 6),
              (6, 25, 0, 16, 12), (12, 25, 16, 30, 8), (25, 32, 0, 30, 5)]
        veta, lg, bu, car = (-12, 28, 26, 1), [(-26, 8, 5), (-12, 6, 3), (17, 10, 6)], [(5, 12, 7, 3)], [(14, 16, 1, 3)]
    elif tipo == "B":
        bl = [(-32, -25, 0, 30, 5), (-25, -12, 0, 19, 9), (-25, -16, 19, 30, 6), (-12, 3, 0, 11, 12), (-16, -4, 11, 30, 8), (-4, 11, 11, 22, 10),
              (3, 16, 0, 11, 7), (11, 25, 0, 30, 9), (25, 32, 0, 30, 5)]
        veta, lg, bu, car = (8, 29, 24, -1), [(-10, 9, 6), (2, 5, 2), (11, 7, 4), (21, 6, 3)], [(-24, -15, 7, 4)], [(-2, 11, 1, 3), (6, 11, 1, 4)]
    else:
        bl = [(-16, -10, 0, 30, 5), (-10, 2, 0, 14, 11), (-10, -2, 14, 30, 7), (-2, 10, 14, 30, 9), (2, 10, 0, 14, 7), (10, 16, 0, 30, 5)]
        veta, lg, bu, car = (-4, 27, 20, 1), [(-11, 6, 3), (-2, 9, 6)], [], [(4, 14, 1, 4)]
    bl = [(x0, x1, y0, y1, min(sale, 3) if y1 >= 30 and y0 > 0 else sale) for x0, x1, y0, y1, sale in bl]      # arriba, la roca se mete: el labio vuela
    bl = [(x0, x1, y0, y1, 3 if (y1 >= 30 and abs(x0 + x1) > W - 16) else sale) for x0, x1, y0, y1, sale in bl]
    K.cj(-h, 0, -3, h, 30, 0, "tierraH", -2.2)
    for x0, x1, y0, y1, sale in bl:
        K.cj(x0, y0, -sale, x1, y1, 0, "rocaN", float(r.choice([-0.5, 0, 0.5])))
    X, Y, Zz = G3(K)
    s = sel(K, "rocaN")
    moteado(K, r, ("rocaN",), 2, 0.5)
    sol = K.m > 0
    P = K.piel("frente")
    T = np.zeros(P.n, np.float32)
    for x0, x1, y0, y1, sale in bl:      # cada bloque: canto de arriba y de la izquierda claros, junta oscura abajo y a la derecha
        a0, a1 = x0 + h, x1 + h
        T[a0:a1, y0:y1] += (y0 + y1) / 2 / 30.0 * 1.6 - 0.9
        T[a0:a1, y1 - 1] += 1.4
        T[a0, y0:y1] += 0.7
        T[a1 - 1, y0:y1] -= 1.3
        T[a0:a1, y0] -= 1.6
    T[:, :3] -= 0.8
    T[:, 25:] -= 1.2    # sombra del labio
    P.tono(P.mats("rocaN"), T)
    veta_hielo(P, veta[0], veta[1], veta[2], veta[3], r, g=2)
    for _ in range(3 if W > 32 else 1):
        a, b = int(r.integers(-h + 8, h - 8)), int(r.integers(8, 24))
        grieta(P, r, a, b, 8, 0.4)
    nevar(K, r, ("rocaN",), 0.15)       # las repisas, nevadas
    nieve_tonos(K, r, 2, piso=0.3)
    K.sin("atras", "abajo")
    Mn = P.hoja()                        # nieve arrimada al pie
    for a in range(3, W - 3):
        if r.random() < 0.5:
            Mn[a, 0] = True
    P = K.piel("frente")
    P.mat(Mn, "nieve", -1.8)
    Lb = labio_nieve(W, 32, lg, bu, sem + 1)
    C = Z(-h, h, 0, 28, -13, 0, sem + 3)
    for a, y, w, l in car:      # cuelgan del filo del bloque de arriba, un cubito adelante de la piedra de abajo
        zz = -int(P.d[a + h, min(y + 1, 29)] - K.cz) if False else None
    Pf = K.piel("frente")
    for a, y, w, l in car:
        k = int(Pf.d[a + h, min(y + 1, 29)]) - K.cz     # la cara del bloque que queda encima
        carambanos(C, 2, k, [(a, y, w, l)])
    return [P_(K), P_(Lb), P_(C)]


def huella_nieve():
    """Tramo de vereda: nieve pisada, más oscura y azulada, con piedras planas asomando. Lámina de un cubito, de contorno quebrado
    (más angosta en las puntas: varias seguidas, traslapadas 1 stud, hacen un camino aunque se giren un poco)."""
    L = Z(-40, 40, 0, 3, -24, 24, 1281)
    r = L.r
    L.veo = np.full(L.m.shape, 63, np.uint8)
    for x0, z0, x1, z1 in ((-40, -12, 40, 13), (-36, -17, 34, 18), (-28, -21, 30, 21), (-14, -24, 18, 24)):
        b_ = L.b(x0, 0, z0, x1, 1, z1)
        L.m[b_[0]:b_[3], 0, b_[2]:b_[5]] = NUM["nieve"]
        L.veo[b_[0]:b_[3], 0, b_[2]:b_[5]] = N.bits("arriba")
    P = L.piel("arriba")
    a, b = np.indices(P.n)
    g, g2 = gordo(r, P.n, 2), gordo(r, P.n, 2)
    g, g2 = gordo(r, P.n, 4), gordo(r, P.n, 2)
    T = -2.3 + np.abs(b - 24) / 16.0 + np.where(g > 0.85, 0.5, 0) - np.where(g < 0.12, 0.5, 0) + ((a + b) % 2) * 0.5 - 0.25
    orilla = P.ok & ~(np.roll(P.ok, 2, 0) & np.roll(P.ok, -2, 0) & np.roll(P.ok, 2, 1) & np.roll(P.ok, -2, 1))
    T = np.where(orilla, np.where(g2 > 0.45, -1.1, -1.9), T)      # la orilla, mordida y casi del tono del piso: la vereda se pierde en él
    L.t[P.idx(P.ok)] = T[P.ok]
    for x, z in ((-30, -6), (-24, 5), (-15, -9), (-9, 3), (-1, -5), (6, 7), (13, -8), (20, 2), (28, -4)):   # pisadas pintadas
        Mq = P.hoja()
        Mq[x + 40:x + 43, z + 24:z + 28] = True
        P.tono(Mq, -1.4)
        Mq2 = P.hoja()
        Mq2[x + 40:x + 43, z + 23] = True
        P.tono(Mq2, 1.4)
    for x, z, w, d in ((-27, -15, 9, 7), (15, 8, 10, 8)):  # piedras planas de bulto
        b_ = L.b(x, 0, z, x + w, 2, z + d)
        L.cj(x, 0, z, x + w, 2, z + d, "rocaN", 1.6)
        L.veo[b_[0]:b_[3], 0:2, b_[2]:b_[5]] = 63
    moteado(L, r, ("rocaN",), 2, 0.5)
    for x, z, w, d in ((2, -14, 6, 5), (-34, 2, 5, 4), (30, -8, 5, 5), (-8, 9, 7, 6), (14, -17, 6, 5)):      # y otras pintadas
        Mq = P.rect(x, z, x + w, z + d)
        P.tono(np.roll(Mq, -1, 1) & ~Mq, -1.2)
        P.mat(Mq, "rocaN", 1.2)
    return [P_(L.sin_piso())]


def fleco_nieve(largo, sem):
    """La orilla de la nieve donde empieza otra cosa (la tierra de los lobos, el hielo del lago): un labio bajito y mordido, con su raya de sombra
    y copos sueltos enfrente. Hacia −Z queda lo otro; la raya entre los dos suelos va en z = 0. Las puntas acaban igual, para que se sigan."""
    w = largo * 4
    L = Z(-w, w, 0, 2, -14, 5, sem)
    r = L.r
    n = largo * 2                                       # de medio stud en medio stud
    h, d = 6, []
    for i in range(n):
        h = 6 if i in (0, n - 1) else int(np.clip(h + r.choice([-4, -2, 0, 2, 4]), 2, 10))
        d.append(h)
    d[-2] = int(np.clip(d[-2], 4, 8))
    for i, h in enumerate(d):
        x = -w + i * 4
        L.cj(x, 0, -h, x + 4, 1, -h + 1, "nieve", -2.3)             # la sombra de su canto
        L.cj(x, 0, -h + 1, x + 4, 2, 0, "nieve", -0.2)
    L.cj(-w, 0, 0, w, 1, 4, "nieve", -0.4)                # y por atrás se pierde en la nieve
    for i in range(1, n - 1, 5):                          # copos que se le soltaron
        a, x = int(r.integers(1, 3)) + 1, -w + i * 4 + int(r.integers(0, 6))
        z = -max(d[i], d[min(i + 1, n - 1)]) - a - int(r.integers(1, 3))
        if z >= -14:
            L.cj(x, 0, z, x + a + 1, 1, z + a, "nieve", -0.8)
    g = gordo(r, L.m.shape, 2)
    s = sel(L, "nieve") & (L.t > -1)
    L.t[s & (g > 0.82)] += 0.6
    L.t[s & (g < 0.2)] -= 0.7
    return [P_(L.sin_piso())]


# ═════════════ 2. EL BOSQUE ═════════════
def pinta_pino(L, r):
    s = sel(L, "pino")
    sol = L.m > 0
    X, Y, Zz = G3(L)
    g = gordo(r, L.m.shape, 2)
    t = np.where(g > 0.8, 1.0, np.where(g < 0.25, -1.0, 0.0)) + np.where((X + Zz) % 3 == 0, -0.7, 0.0)
    t = t - (~correr(sol, 1, -1)) * 1.3 - (~correr(sol, 1, -1) & (g > 0.5)) * 0.8
    L.t[s] += t[s]
    degrade(L, ("pino",), 1, -0.9, 1.1)


def pino(sem, H, pisos, g, punta=10, lomos=(), umbral=0.22):
    """Pino de pisos anchos y disparejos. Medidas en cubitos gordos (4 = 1 stud). Cada piso es un lienzo aparte, girado a su modo
    (uno derecho, el siguiente de punta), así la planta sale de estrella sin gastar triángulos.
    pisos: (y, radio, alto, giro, dx, dz[, escalones]); g: grueso del tronco; lomos: (piso, lado 0..3, grueso) nieve de bulto en el vuelo."""
    partes = []
    r0 = np.random.default_rng(sem)
    T = Z(-6, 7, 0, H + 1, -6, 7, sem, k=2)                       # el tronco y la punta
    y_top = pisos[-1][0] + pisos[-1][2]
    tx, tz = pisos[0][4], pisos[0][5]
    ux, uz = pisos[-1][4], pisos[-1][5]
    T.cj(tx - g // 2, 0, tz - g // 2, tx + g - g // 2, pisos[0][0] + 2, tz + g - g // 2, "madera")
    veta(T, T.r, "madera", 1, 0.8)
    X, Y, Zz = G3(T)
    T.t[sel(T, "madera") & (Y >= pisos[0][0] - 3)] -= 1.6
    T.cj(ux - 2, y_top - 1, uz - 2, ux + 2, y_top + punta - 5, uz + 2, "pino", 0.6)
    T.cj(ux - 1, y_top + punta - 5, uz - 1, ux + 1, y_top + punta, uz + 1, "pino", 1.0)
    pinta_pino(T, T.r)
    nevar(T, T.r, ("pino",), 0.0, 5)
    nieve_tonos(T, T.r, 2, piso=0.2)
    partes.append(P_(T.sin_piso()))
    for i, piso in enumerate(pisos):
        y, R, a, giro, dx, dz = piso[:6]
        esc = piso[6] if len(piso) > 6 else 3
        L = Z(-R - 2, R + 2, y, y + a + 3, -R - 2, R + 2, sem + 1 + i, k=2)
        r = L.r
        b = [R + int(v) for v in r.integers(-2, 1, 4)]           # brazos disparejos: x−, x+, z−, z+
        a1 = 6 if R >= 16 else 5 if R >= 12 else 4
        cortes = [(0.0, y, y + a1)] + ([(0.26, y + a1, y + a1 + max(3, (a - a1) // 2)), (0.5, y + a1 + max(3, (a - a1) // 2), y + a)] if esc == 3 else [(0.38, y + a1, y + a)])
        for f, y0, y1 in cortes:
            q = int(round(R * f))
            L.cj(-b[0] + q, y0, -b[2] + q, b[1] - q, y1, b[3] - q, "pino", 0.5 * f)
        pinta_pino(L, r)
        for (j, lado, grueso) in lomos:
            if j != i:
                continue
            q = max(3, int(round(R * 0.3)))
            caja_ = [(-b[0] + 1, y + a1, -b[2] + 2, -b[0] + q, y + a1 + grueso, b[3] - 2), (b[1] - q, y + a1, -b[2] + 2, b[1] - 1, y + a1 + grueso, b[3] - 2),
                     (-b[0] + 2, y + a1, -b[2] + 1, b[1] - 2, y + a1 + grueso, -b[2] + q), (-b[0] + 2, y + a1, b[3] - q, b[1] - 2, y + a1 + grueso, b[3] - 1)][lado]
            L.cj(*caja_, "nieve")
        nevar(L, r, ("pino",), umbral, 5)
        nieve_tonos(L, r, 2, piso=0.0)
        c = (dx * 2, 0, dz * 2)
        partes.append(P_(L, c, (0, giro, 0), c))
    return partes


def pino_seco():
    """Pino muerto, quebrado arriba: tronco torcido, cuatro ramas pelonas, carámbanos y un nido vacío en la horqueta."""
    L = Z(-21, 21, 0, 85, -17, 17, 1341, k=2)
    r = L.r
    for x, z, g, y0, y1 in ((0, 0, 7, 0, 20), (1, 0, 6, 20, 44), (-1, 1, 5, 44, 64), (0, 0, 4, 64, 76)):
        L.cj(x - g // 2, y0, z - g // 2, x + g - g // 2, y1, z + g - g // 2, "madera", 0.5)
    cjs(L, [(-2, 76, -2, -1, 83, 0), (0, 76, 0, 2, 80, 2)], "madera", 1.5)      # astillas de la quebrada
    cjs(L, [(3, 0, -2, 8, 4, 3)], "madera", 0.0)                                                          # raíz
    ramas = [((4, 30, -1), (16, 33, 2)), ((14, 33, -1), (17, 42, 2)),            # derecha, con codo hacia arriba
             ((-18, 46, 0), (-3, 49, 3)), ((-20, 40, 0), (-17, 49, 3)),          # izquierda, con la punta caída
             ((-1, 56, -14), (2, 59, -2)),                                        # al frente
             ((-1, 38, 3), (2, 41, 13))]                                          # y una atrás
    for a, b in ramas:
        L.cj(*a, *b, "madera", 0.2)
    veta(L, r, "madera", 1, 0.9)
    degrade(L, ("madera",), 1, -1.0, 0.8)
    # el nido: ruedo de varas sobre la rama de la derecha, hueco y oscuro por dentro
    cjs(L, [(5, 33, -4, 13, 36, 5)], "piel", -1.0)
    X, Y, Zz = G3(L)
    q = sel(L, "piel")
    L.t[q] += np.where((X + Y + Zz) % 2 == 0, 1.2, -0.6)[q]
    L.t[q & (Y == 35) & (X >= 7) & (X < 11) & (Zz >= -2) & (Zz < 3)] = -3.0
    nevar(L, r, ("madera",), 0.25, 5)
    nieve_tonos(L, r, 2, piso=0.2)
    C = Z(-21, 21, 0, 85, -17, 17, 1342, k=2)
    carambanos(C, 2, 1, [(9, 30, 1, 4), (-13, 46, 1, 4), (-8, 46, 1, 3)])
    carambanos(C, 0, 0, [(-10, 56, 1, 4)])
    return [P_(L.sin_piso()), P_(C)]


def tronco_nieve():
    """Tronco caído a lo largo de X: hueco de un lado, raíces al aire del otro, una rama rota y nieve gorda encima."""
    L = Z(-53, 53, 0, 28, -16, 16, 1351)
    r = L.r
    for z, y0, y1 in ((11, 3, 17), (8, 0, 20)):
        L.cj(-50, y0, -z, 34, y1, z, "madera")
    L.cj(6, 20, -3, 12, 27, 2, "madera", 0.5)             # rama rota
    cjs(L, [(34, 0, -3, 40, 24, 3), (36, 7, -13, 43, 18, -5), (40, 3, 4, 51, 12, 12)], "madera", -0.4)   # raíces
    veta(L, r, "madera", 0, 0.9)
    X, Y, Zz = G3(L)
    P = L.piel("izq")
    zz, yy = np.indices(P.n)
    d = np.maximum(np.abs(zz - L.cz + 0.5), np.abs(yy - 10 + 0.5)).astype(int)
    P.tono(P.ok, np.where(d % 3 == 0, -1.2, 1.4).astype(np.float32))      # los anillos
    L.t[sel(L, "madera") & (X < -29) & (np.abs(Zz + 0.5) <= 7) & (Y >= 4) & (Y <= 16)] -= 3.2
    cjs(L, [(-44, 20, -6, -18, 24, 6), (14, 20, -5, 30, 23, 6)], "nieve")
    nevar(L, r, ("madera",), 0.3, 6)
    nieve_tonos(L, r, 2, piso=0.0)
    C = Z(-53, 53, 0, 28, -16, 16, 1352)
    carambanos(C, 2, -12, [(-18, 3, 1, 3)])
    return [P_(L.sin_piso()), P_(C)]


def roca_nieve(tipo):
    """Peña azul violeta de bloques montados, con gorro gordo de nieve. Maciza. Cubitos de 2."""
    if tipo == "A":      # 9 × 7 × 8 studs → 36 × 28 × 32
        W, H, D, sem = 36, 28, 32, 1361
        bl = [(-8, 0, -10, 10, 26, 8, 0.3), (-18, 0, -6, -4, 17, 12, -0.2), (6, 0, -2, 18, 12, 14, 0.0), (-12, 0, -16, 6, 9, -6, 0.2), (-6, 0, 8, 8, 20, 16, -0.3), (-10, 17, -3, -4, 21, 6, 0.4)]
        gorro = [(-5, 26, -8, 7, 28, 4)]
        quita = [(6, 22, -10, 10, 26, -6)]
    elif tipo == "B":    # 6 × 4.5 × 5 → 24 × 18 × 20
        W, H, D, sem = 24, 18, 20, 1371
        bl = [(-5, 0, -7, 8, 16, 5, 0.3), (-12, 0, -3, -1, 10, 10, -0.2), (3, 0, -10, 12, 7, 0, 0.1), (-9, 0, -9, -2, 5, -3, 0.0)]
        gorro = [(-3, 16, -5, 5, 18, 3)]
        quita = []
    else:                # 14 × 10.5 × 10 → 56 × 42 × 40
        W, H, D, sem = 56, 42, 40, 1381
        bl = [(-10, 0, -12, 16, 38, 12, 0.3), (-28, 0, -8, -6, 24, 16, -0.2), (12, 0, -4, 28, 18, 18, 0.0), (-18, 0, -20, 8, 13, -8, 0.2), (10, 0, -17, 22, 8, -6, -0.1),
              (-8, 0, 10, 14, 30, 20, -0.3), (-20, 24, -4, -8, 31, 10, 0.4)]
        gorro = [(-7, 38, -9, 11, 41, 7), (-26, 24, 2, -14, 26, 13)]
        quita = [(11, 32, -12, 16, 38, -7)]
    L = Z(-W // 2 - 1, W // 2 + 1, 0, H + 1, -D // 2 - 1, D // 2 + 1, sem, k=2)
    r = L.r
    cjs(L, bl, "rocaN")
    for q in quita:
        L.quita(*q)
    pinta_pena(L, r)
    for lado in CUATRO[:2]:
        P = L.piel(lado)
        grieta(P, r, int(r.integers(-6, 6)), H - 6, H // 2, 0.3)
    P = L.piel("frente")
    veta_hielo(P, -W // 4, H * 2 // 3, H // 2, 1, r)
    cjs(L, gorro, "nieve")
    nevar(L, r, ("rocaN",), 0.22, 5)
    nieve_tonos(L, r, 2, piso=0.0)
    return [P_(L.sin_piso())]


def mata_nieve(tipo):
    """A: arbusto pelón con escarcha (dos láminas cruzadas de varas). B: mata de pasto helado. Baratas."""
    if tipo == "A":
        L = Z(-13, 13, 0, 20, -12, 12, 1391)
        abanico = lambda s_: [(-1, 0, 1, 12, 0.0), (-5, 3, -2, 9, 0.2), (-8, 8, -5, 16 + s_, 0.5), (2, 5, 5, 11, 0.2), (5, 10, 8, 18 - s_, 0.5)]
        L.lam(2, 0, abanico(0), "madera"), L.lam(0, 0, abanico(2), "madera")      # dos abanicos de varas, cruzados
        X, Y, Zz = G3(L)
        q = sel(L, "madera") & ~correr(L.m > 0, 1, 1)         # la escarcha: lo de arriba de cada vara
        L.m[q] = NUM["pastoH"]
        L.t[q] = 2.5
        q = sel(L, "madera") & (Y > 12) & (gordo(L.r, L.m.shape, 2) > 0.5)
        L.m[q] = NUM["pastoH"]
        L.t[q] = 1.0
        L.t[sel(L, "madera") & (Y < 2)] = 4.0                  # el pie, tapado de nieve
        return [P_(L)]
    L = Z(-11, 11, 0, 15, -10, 10, 1392)
    hojas = [(-9, 0, -7, 7, -0.6), (-5, 0, -3, 11, 0.4), (-1, 0, 1, 14, 1.2), (3, 0, 5, 9, 0.8), (7, 0, 9, 6, -0.4)]
    L.lam(2, 0, hojas, "pastoH")
    hojas2 = [(-8, 0, -6, 9, 0.2), (-4, 0, -2, 12, 1.0), (2, 0, 4, 10, 0.6), (6, 0, 8, 7, 0.0)]
    L.lam(0, 0, hojas2, "pastoH")
    X, Y, Zz = G3(L)
    s = sel(L, "pastoH")
    L.t[s] += (Y / 5.0 - 1.0)[s]
    return [P_(L)]


def monticulo(tipo):
    """Montón de nieve suave: placas de medio stud (2 cubitos gordos) que se van cerrando; por arriba, el tono del piso."""
    if tipo == "A":      # 14 × 2.6 × 9 → 56 × 10 × 36
        W, D, sem = 56, 36, 1401
        pl = [(-28, -16, 26, 18), (-18, -12, 24, 14), (-8, -8, 22, 10), (4, -5, 19, 6)]
        ys = [(0, 2), (2, 4), (4, 7), (7, 10)]
    else:                # 8 × 1.8 × 6 → 32 × 7 × 24
        W, D, sem = 32, 24, 1402
        pl = [(-16, -12, 14, 12), (-8, -8, 14, 8), (1, -4, 12, 5)]
        ys = [(0, 2), (2, 4), (4, 7)]
    L = Z(-W // 2, W // 2, 0, 11, -D // 2, D // 2, sem, k=2)
    for i, ((x0, z0, x1, z1), (y0, y1)) in enumerate(zip(pl, ys)):       # las esquinas mordidas, cada una distinto: que no parezca pirámide
        a, b = max(2, (x1 - x0) // 6), max(2, (z1 - z0) // 5)
        L.cj(x0, y0, z0 + b, x1, y1, z1 - b - 2 * (i % 2), "nieve")
        L.cj(x0 + a, y0, z0, x1 - a - 2 * (i % 2), y1, z1, "nieve")
    nieve_tonos(L, L.r, 2, piso=-0.4)
    X, Y, Zz = G3(L)
    s = sel(L, "nieve")
    sol = L.m > 0
    arr = ~correr(sol, 1, 1)
    L.t[s & ~arr] = -0.7
    L.t[s] += tramado(L)[s] * 0.6
    return [P_(L.sin_piso())]


# ═════════════ 3. LA GUARIDA DE LOS LOBOS ═════════════
def oscurece_cueva(L, x0, x1, y1, z0, z1, r):
    """Lo que rodea el hueco (paredes, techo y fondo) se pinta de negro azulado, más oscuro hacia adentro."""
    X, Y, Zz = G3(L)
    q = (L.m > 0) & (X >= x0 - 2) & (X < x1 + 2) & (Y < y1 + 2) & (Zz >= z0) & (Zz < z1 + 2)
    L.m[q] = NUM["negroA"]
    L.t[q] = (1.6 - (Zz - z0) / 5.0 + np.where(gordo(r, L.m.shape, 2) > 0.7, 0.6, 0))[q]


def cristales(L, lista, mat="aurora"):
    """Cristales chicos encendidos: (x, z, grueso, alto) parados en y0."""
    for x, y0, z, g, alto in lista:
        L.cj(x, y0, z, x + g, y0 + alto, z + g, mat)


def guarida():
    """Montón de peñas que hace techo: boca oscura hacia −Z (9 × 7 studs, 5 de fondo), nieve encima, huesos roídos,
    cristales verde agua a los lados de la boca y marcas de garras."""
    L = Z(-61, 61, 0, 65, -39, 39, 1411, k=2)
    r = L.r
    bl = [(-58, 0, -30, -18, 40, 34, -0.3), (-50, 0, -38, -24, 22, -30, 0.2), (-54, 40, -22, -22, 50, 28, 0.3), (-60, 0, -8, -50, 18, 20, 0.0),
          (18, 0, -34, 56, 46, 30, 0.0), (26, 0, -38, 48, 18, -34, 0.3), (22, 46, -24, 50, 56, 22, 0.4), (52, 0, -20, 60, 26, 12, -0.2),
          (-26, 28, -36, 26, 44, 30, 0.1), (-20, 44, -28, 24, 58, 24, 0.4), (-10, 58, -16, 14, 61, 14, 0.6),
          (-40, 0, 28, 40, 34, 38, -0.4), (-18, 0, -16, 18, 28, 30, 0.0), (-34, 28, -30, -22, 36, -14, 0.3), (30, 56, -10, 44, 62, 10, 0.5), (-46, 50, -6, -34, 55, 14, 0.4)]
    cjs(L, bl, "rocaN")
    pinta_pena(L, r)
    for lado, lista in (("frente", [(-40, 34, 20), (38, 40, 22), (4, 54, 14)]), ("der", [(0, 36, 18)]), ("izq", [(4, 40, 20)]), ("atras", [(-10, 30, 16)])):
        for a, b, n in lista:
            grieta(L.piel(lado), r, a, b, n, 0.3)
    P = L.piel("frente")
    veta_hielo(P, 44, 44, 26, -1, r)
    garras(P, 26, 40, 12, 3, 3), garras(P, -46, 20, 9, 3, 3, sesgo=-1)
    oscurece_cueva(L, -18, 18, 28, -30, -16, r)
    cjs(L, [(-52, 50, -20, -26, 53, 24), (24, 56, -22, 48, 59, 18), (-24, 44, -35, 0, 47, -29), (8, 44, -35, 24, 46, -30), (-8, 61, -14, 12, 64, 12)], "nieve")
    nevar(L, r, ("rocaN",), 0.05, 6)
    # huesos roídos a la entrada
    cjs(L, [(-11, 0, -35, 1, 2, -33, 0.5), (-12, 0, -36, -10, 3, -32, 1.0), (5, 0, -31, 7, 2, -21, 0.0), (8, 0, -37, 14, 3, -35, 0.6), (10, 3, -37, 12, 7, -35, 0.8)], "huesoN")
    cristales(L, [(-23, 0, -36, 2, 9), (-21, 0, -38, 2, 5), (-24, 0, -39, 1, 3), (19, 0, -38, 2, 7), (21, 0, -37, 3, 12), (24, 0, -39, 1, 4)])
    nieve_tonos(L, r, 2, piso=0.0)
    C = Z(-61, 61, 0, 65, -39, 39, 1412, k=2)
    carambanos(C, 2, -37, [(-14, 28, 1, 5), (-7, 28, 1, 3), (3, 28, 1, 6), (12, 28, 1, 4), (16, 28, 1, 2)])
    return [P_(L.sin_piso()), P_(C)]


def huesos_nieve():
    """El costillar de una presa: el espinazo medio enterrado y cinco costillas gruesas, desparejas, que se doblan hacia −Z (dos, quebradas)."""
    L = Z(-16, 16, 0, 14, -11, 11, 1421)
    H = "huesoN"
    L.cj(-15, 0, 4, 14, 3, 8, H, -0.4)                                        # espinazo
    for x in range(-14, 12, 6):
        L.cj(x + 3, 3, 5, x + 5, 4, 8, H, 0.6)                                # sus nudos
    for x, h, entera in ((-13, 7, False), (-7, 10, True), (-1, 12, True), (5, 10, True), (11, 6, False)):
        L.cj(x, 2, 3, x + 3, h - 2, 6, H, 0.2)                                # sube…
        L.cj(x, h - 3, 0, x + 3, h, 5, H, 0.9)
        if entera:                                                            # …se dobla…
            L.cj(x, h - 3, -5, x + 3, h - 1, 1, H, 1.2)
            L.cj(x, h - 7, -8, x + 3, h - 2, -5, H, 0.5)                      # …y cae
    pinta_hueso(L, L.r)
    return [P_(L.sin_piso())]


def piedra_alfa():
    """Peñón plano del lobo jefe: por −Z se sube con dos escalones de 2 studs; por los otros lados hay una repisa a 4.
    Cara de arriba plana a y = 6 (24 cubitos gordos); atrás, dos picos."""
    L = Z(-45, 45, 0, 33, -31, 31, 1431, k=2)
    r = L.r
    bl = [(-22, 0, -30, 20, 8, -22, 0.2), (-44, 0, -22, 44, 16, 30, -0.2), (-36, 16, -14, 36, 24, 24, 0.3),
          (-32, 24, 18, -14, 32, 24, 0.5), (12, 24, 19, 30, 29, 24, 0.4), (-40, 0, -26, -26, 9, -22, 0.0), (28, 0, -27, 40, 6, -22, 0.1)]
    cjs(L, bl, "rocaN")
    L.quita(34, 10, -22, 44, 16, -12), L.quita(-44, 12, 22, -36, 16, 30), L.quita(30, 20, -14, 36, 24, -6)
    pinta_pena(L, r)
    for lado, lista in (("frente", [(-30, 14, 10), (24, 22, 12)]), ("der", [(0, 20, 12)]), ("izq", [(6, 22, 12)])):
        for a, b, n in lista:
            grieta(L.piel(lado), r, a, b, n, 0.3)
    P = L.piel("arriba")
    garras(P, -10, 8, 10, 3, 3), garras(P, 14, -4, 8, 3, 3, sesgo=-1)
    P = L.piel("frente")
    garras(P, -12, 22, 9, 3, 3), veta_hielo(P, 30, 15, 12, -1, r)
    # nieve sólo en las orillas: el centro de arriba queda limpio (ahí se echa el lobo)
    X, Y, Zz = G3(L)
    sol = L.m > 0
    top = sel(L, "rocaN") & ~correr(sol, 1, 1)
    a = ruido3(L.m.shape, (7, 300, 7), 5)
    centro = (Y >= 23) & (np.abs(X) < 28) & (Zz > -8) & (Zz < 17)
    v = top & ~centro & (a > 0.3)
    L.m[v] = NUM["nieve"]
    cjs(L, [(-43, 16, -6, -37, 18, 18), (37, 16, 0, 43, 18, 26), (-30, 32, 19, -18, 32, 23)], "nieve")
    nieve_tonos(L, r, 2, piso=0.0)
    return [P_(L.sin_piso())]


# ═════════════ 4. LOS CAMPAMENTOS DE LOS GUERREROS HELADOS ═════════════
def pinta_sillar(L, r, lados=CUATRO, alto=5, ancho=(7, 12), mat="sillarA", hielo=1.0):
    for lado in lados:
        P = L.piel(lado)
        sillares(P, r, alto, ancho, (mat,))
        if hielo:
            escurre(P, r, (0, 0, 1, 2, 3, 5, 7), hielo, celda=9, corte=0.45, mat="hielo", sobre=(mat,))
    degrade(L, (mat,), 1, -1.0, 0.6)


def atalaya():
    """Torre de vigía maciza: zócalo, fuste de sillares azul negro, escalera rota por fuera, vigas, piso de arriba reventado
    de una esquina, hielo que escurre y, arriba, el cuenco de brasas azules."""
    L = Z(-37, 37, 0, 149, -37, 37, 1441, k=2)
    r = L.r
    S = "sillarA"
    cjs(L, [(-30, 0, -30, 30, 10, 30, -0.4), (-25, 10, -25, 25, 90, 25, 0.0), (-30, 94, -30, 30, 116, 30, 0.2)], S)
    for i in range(4):          # escalera por el frente: cuatro peldaños macizos y se acaba
        L.cj(-30 + i * 9, 10, -33, -21 + i * 9, 16 + i * 7, -25, S, 0.3)
    cjs(L, [(14, 0, -36, 22, 5, -31, 0.5), (24, 0, -35, 29, 3, -31, 0.2)], S)       # peldaños caídos
    for sx in (-1, 1):
        for sz in (-1, 1):       # almenas de esquina
            L.cj(min(sx * 33, sx * 21), 120, min(sz * 33, sz * 21), max(sx * 33, sx * 21), 128, max(sz * 33, sz * 21), S, 0.3)
    L.cj(-33, 116, -33, 33, 120, 33, "madera", 0.0)       # el piso de tablas de arriba
    L.cj(-28, 90, -28, 28, 94, 28, "madera", -0.5)        # el anillo de vigas
    for a in (-16, 12):          # cabezas de viga que asoman
        cjs(L, [(a, 90, -32, a + 4, 94, 32), (-32, 90, a, 32, 94, a + 4)], "madera", 0.5)
    # la esquina reventada (frente derecha): se llevó almena, piso y un pedazo del muro; quedan tablas rotas
    L.quita(12, 106, -34, 34, 130, -10), L.quita(18, 98, -34, 34, 106, -18), L.quita(24, 94, -31, 31, 98, -24)
    cjs(L, [(12, 116, -30, 20, 118, -24, -0.6), (26, 116, -10, 33, 118, -6, -0.6)], "madera")
    pinta_sillar(L, r)
    for lado in CUATRO:
        P = L.piel(lado)
        tablas(P, r, 4, ("madera",), horizontal=True)
        for x, y in ((-3, 40), (8, 66), (-10, 102), (6, 102)):      # ventanas angostas, oscuras
            M = P.rect(x, y, x + 3, y + 9)
            P.tono(crece(M) & ~M, 0.8)
            P.mat(M, "negroA", -0.5, sobre=(S,))
        grieta(P, r, int(r.integers(-14, 14)), 80, 26, 0.3)
    # el cuenco de brasas
    cjs(L, [(-4, 120, -4, 4, 128, 4, -0.5), (-9, 128, -9, 9, 134, 9, 0.3)], "hierroN")
    L.cj(-11, 132, -11, 11, 134, 11, "hierroN", 1.0)
    L.cj(-8, 134, -8, 8, 136, 8, "brasaL")
    cjs(L, [(-5, 136, -4, 0, 142, 1), (1, 136, 0, 6, 140, 5), (-3, 142, -2, 0, 147, 1), (-6, 136, 3, -2, 139, 7)], "brasaL")
    nevar(L, r, (S, "madera"), 0.3, 6)
    nieve_tonos(L, r, 2, piso=0.0)
    C = Z(-37, 37, 0, 149, -37, 37, 1442, k=2)
    carambanos(C, 2, -31, [(-24, 94, 1, 6), (-10, 94, 1, 4), (-4, 94, 1, 8), (4, 94, 1, 3)])
    carambanos(C, 2, 30, [(-20, 94, 1, 5), (-8, 94, 1, 8), (10, 94, 1, 4), (22, 94, 1, 6)])
    carambanos(C, 0, -31, [(-18, 94, 1, 7), (-2, 94, 1, 4), (14, 94, 1, 6)])
    carambanos(C, 0, 30, [(-22, 94, 1, 4), (-6, 94, 1, 6), (18, 94, 1, 5)])
    return [P_(L.sin_piso()), P_(C)]


def muro_helado(roto=False):
    """Tramo de muro de sillares con almenas gastadas y lenguas de hielo; el roto, derrumbado en medio (1.8 studs) con su escombro."""
    L = Z(-28, 28, 0, 37, -8, 8, 1452 if roto else 1451, k=2)
    r = L.r
    S = "sillarA"
    if not roto:
        cjs(L, [(-28, 0, -6, 28, 4, 6, -0.4), (-28, 4, -5, 28, 26, 5, 0.0), (-28, 26, -6, 28, 29, 6, 0.3)], S)
        for x0, x1, y1 in ((-28, -23, 36), (-14, -5, 36), (5, 14, 34), (23, 28, 36)):
            L.cj(x0, 29, -6, x1, y1, 6, S, 0.2)
        L.quita(-8, 33, -6, -5, 36, 0), L.quita(5, 31, 2, 8, 34, 6)
        car = [(-20, 26, 1, 5), (-9, 26, 1, 3), (0, 26, 1, 7), (9, 26, 1, 4), (18, 26, 1, 6)]
    else:
        cjs(L, [(-28, 0, -6, 28, 4, 6, -0.4)], S)
        for x0, x1, y1 in ((-28, -21, 24), (-21, -15, 18), (-15, -9, 11), (-9, 10, 7), (10, 15, 13), (15, 22, 19), (22, 28, 24)):
            L.cj(x0, 4, -5, x1, y1, 5, S, float(r.choice([-0.3, 0, 0.3])))
        cjs(L, [(-13, 0, -7, -5, 5, -5, 0.4), (2, 0, -7, 9, 3, -5, 0.2), (-6, 0, 5, 4, 4, 7, 0.3), (9, 0, 5, 14, 6, 7, 0.0), (-4, 7, -4, 3, 9, 3, 0.5)], S)   # escombro
        car = [(-25, 24, 1, 4), (24, 24, 1, 5)]
    pinta_sillar(L, r, ("frente", "atras", "der", "izq"))
    for lado in ("frente", "atras"):
        grieta(L.piel(lado), r, int(r.integers(-18, 18)), 20, 12, 0.3)
    nevar(L, r, (S,), 0.25, 5)
    nieve_tonos(L, r, 2, piso=0.0)
    C = Z(-28, 28, 0, 37, -9, 9, 1453, k=2)
    if not roto:
        carambanos(C, 2, -7, car), carambanos(C, 2, 6, [(a + 3, y, w, max(2, l - 1)) for a, y, w, l in car])
    return [P_(L.sin_piso()), P_(C)]


def parches(P, r, mats=("piel",), alto=(9, 12), ancho=(11, 18), fuerza=1.0):
    """Pieles cosidas PINTADAS: parches grandes de distinto tono y, entre ellos, la costura a puntadas (un cubito sí y uno no)."""
    na, nb = P.n
    T = np.zeros(P.n, np.float32)
    b = P.c0[1]
    while b < nb:
        b1 = min(nb, b + int(r.integers(alto[0], alto[1] + 1)))
        a = -int(r.integers(0, ancho[1]))
        while a < na:
            w = int(r.integers(ancho[0], ancho[1] + 1))
            a0, a1 = max(a, 0), min(a + w, na)
            if a1 > a0:
                T[a0:a1, b:b1] += r.choice([-1.4, -0.7, 0, 0, 0.6, 1.2])
                T[a0:a1, b1 - 1] += 0.5
                T[a1 - 1, b:b1:2] -= 2.2
                T[a0:a1:2, b] -= 2.2
            a += w
        b = b1
    P.tono(P.mats(*mats), T * fuerza)


def tienda_nieve():
    """Tienda de pieles cosidas sobre palos y colmillos, vencida por la nieve; la entrada (−Z), medio abierta y oscura.
    Las capas de arriba van en otro lienzo, giradas y corridas: se ve vencida, no pirámide."""
    L = Z(-27, 27, 0, 39, -29, 29, 1461, k=2)
    r = L.r
    cjs(L, [(-24, 0, -22, 24, 9, 26, 0.0), (-22, 9, -20, 21, 17, 24, 0.2)], "piel")
    L.quita(-7, 0, -22, 7, 15, -12)                                       # la entrada
    L.cj(-7, 0, -12, 7, 15, -11, "negroA", -0.5)
    X, Y, Zz = G3(L)
    q = sel(L, "piel") & (Zz < -11) & (Zz >= -22) & (Y < 17) & (np.abs(X + 0.5) < 9)
    L.m[q] = NUM["negroA"]
    L.t[q] = 0.5
    L.cj(-7, 4, -23, -1, 15, -22, "piel", 1.2)                            # la cortina, a medio caer
    L.cj(-7, 0, -23, -4, 4, -22, "piel", 0.6)
    L.cj(-9, 15, -24, 9, 18, -20, "piel", 0.9)                            # el alero de la entrada
    for lado in CUATRO + ("arriba",):
        parches(L.piel(lado), r)
    moteado(L, r, ("piel",), 2, 0.4)
    # colmillos a los lados de la entrada: el derecho, quebrado
    cjs(L, [(-12, 0, -26, -9, 13, -23, -0.5), (-11, 13, -26, -8, 21, -23, 0.3), (-9, 21, -26, -7, 26, -24, 1.0)], "huesoN")
    cjs(L, [(9, 0, -26, 12, 11, -23, -0.5), (8, 11, -26, 11, 15, -23, 0.4)], "huesoN")
    cjs(L, [(-25, 0, -25, -23, 12, -23, 0.0)], "madera")       # estaca
    cjs(L, [(14, 17, -16, 21, 19, 4)], "nieve")
    nevar(L, r, ("piel",), 0.35, 6)
    nieve_tonos(L, r, 2, piso=0.0)
    U = Z(-21, 21, 17, 39, -21, 21, 1462, k=2)
    cjs(U, [(-18, 17, -16, 15, 24, 18, 0.0), (-14, 24, -10, 9, 29, 13, 0.3), (-9, 29, -5, 3, 32, 7, 0.5)], "piel")
    U.quita(9, 20, 8, 15, 24, 18)                                         # el lado que se venció
    for lado in CUATRO + ("arriba",):
        parches(U.piel(lado), U.r)
    moteado(U, U.r, ("piel",), 2, 0.4)
    cjs(U, [(-7, 32, -1, -5, 38, 1, 0.3), (-1, 32, 4, 1, 36, 6, 0.0), (1, 29, -4, 3, 34, -2, 0.5)], "madera")       # puntas de los palos, cada una por su lado
    cjs(U, [(-17, 24, -6, -14, 26, 12), (-3, 32, -3, 2, 34, 6)], "nieve")
    nevar(U, U.r, ("piel",), 0.25, 6)
    nieve_tonos(U, U.r, 2, piso=0.0)
    c = (-2, 0, 2)
    return [P_(L.sin_piso()), P_(U, c, (0, 11, 0), c)]


def fogata_azul():
    """Ruedo de piedras con leños escarchados (ninguno se cruza con otro) y brasas azules. La llama la pone el juego."""
    L = Z(-24, 24, 0, 18, -24, 24, 1471)
    r = L.r
    for k, (x, z, w, d, hh) in enumerate(((-23, -9, 9, 14, 7), (-16, -23, 14, 9, 5), (2, -22, 13, 8, 8), (14, -12, 9, 15, 6), (10, 7, 12, 12, 8), (-12, 13, 16, 10, 6))):
        L.cj(x, 0, z, x + w, hh, z + d, "rocaN", float(r.choice([0, 0.6, 1.2])))
    pinta_pena(L, r, fracturas=False)
    L.cj(-13, 0, -13, 13, 2, 13, "brasaAz", -2.0)                                  # la cama de brasas
    cjs(L, [(-13, 2, -9, 10, 6, -4, 0.0), (-9, 2, 2, 12, 6, 7, 0.3)], "madera")    # dos leños echados, parejos
    veta(L, r, "madera", 0, 0.8)
    X, Y, Zz = G3(L)
    q = sel(L, "madera") & (gordo(r, L.m.shape, 2) > 0.62) & (Y < 5)
    L.m[q] = NUM["brasaAz"]
    L.t[q] = r.choice([-1.0, 0.0, 1.0, 2.0], L.m.shape)[q]
    q = sel(L, "brasaAz") & (Y < 2)
    L.t[q] = (r.choice([-2.5, -1.5, -1.5, 0.0, 1.5], L.m.shape) + 1.5 - np.maximum(np.abs(X), np.abs(Zz)) / 6.0)[q]
    G = L.gemelo(0.3)
    P = L.piel("arriba")
    for x, z, w, d in ((1, -3, 5, 4), (-11, -2, 4, 3), (-1, 8, 6, 3), (-8, -12, 5, 2), (4, -12, 5, 2)):
        P.luz(G, P.rect(x, z, x + w, z + d) & P.mats("brasaAz"), "brasaL", surco=0)
    nevar(L, r, ("rocaN",), 0.3, 5)
    q = sel(L, "madera") & ~correr(L.m > 0, 1, 1) & (ruido3(L.m.shape, (5, 300, 5), 3) > 0.5)
    L.m[q] = NUM["nieve"]
    nieve_tonos(L, r, 2, piso=0.0)
    return [P_(L.sin_piso()), P_(G)]


def trineo():
    """Trineo grande cargado con bultos y pieles amarradas; el patín derecho, roto."""
    L = Z(-13, 13, 0, 23, -25, 25, 1481, k=2)
    r = L.r
    Mad = "madera"
    cjs(L, [(-11, 0, -20, -9, 2, 22, -0.4), (-11, 2, -23, -9, 5, -19, 0.0), (-11, 5, -24, -9, 9, -21, 0.4),      # patín izquierdo, con su punta levantada
            (9, 0, -20, 11, 2, 2, -0.4), (9, 2, -23, 11, 5, -19, 0.0), (9, 5, -24, 11, 9, -21, 0.4),              # patín derecho: se quebró a la mitad
            (8, 0, 7, 12, 2, 20, -0.6)], Mad)
    for z in (-14, 12):       # postes
        cjs(L, [(-11, 2, z, -9, 6, z + 2), (9, 2, z, 11, 6, z + 2)], Mad, 0.2)
    L.cj(-11, 6, -19, 11, 8, 21, Mad, 0.3)           # la cama
    L.quita(9, 0, 2, 11, 4, 7)
    veta(L, r, Mad, 2, 0.8)
    cjs(L, [(-10, 8, -16, 10, 15, 2, 0.0), (-9, 8, 3, 9, 13, 19, -0.5), (-7, 15, -13, 6, 20, -2, 0.4), (-10, 13, 6, 10, 17, 12, 0.8)], "piel")
    for lado in CUATRO + ("arriba",):
        P = L.piel(lado)
        sillares(P, r, (5, 7), (6, 10), ("piel",), fuerza=0.7)
    X, Y, Zz = G3(L)
    q = sel(L, "piel") & (((Zz + 30) % 11 == 0) | ((Y == 11) & (Zz < 3)))      # las cuerdas, pintadas
    L.m[q] = NUM["madera"]
    L.t[q] = 2.5
    cjs(L, [(-6, 20, -11, 4, 22, -4)], "nieve")
    nevar(L, r, ("piel", Mad), 0.35, 5)
    nieve_tonos(L, r, 2, piso=0.0)
    return [P_(L.sin_piso())]


LOBO = ["#...........#",
        "##.........##",
        "###.......###",
        "####.....####",
        "#############",
        "##..#####..##",
        "###..###..###",
        "#############",
        ".###########.",
        "..#########..",
        "...###.###...",
        "....##.##....",
        ".....###....."]


def pendon_hielo():
    """Asta ladeada que remata en punta de lanza; el palo de arriba sale sólo hacia +X y de él cuelga una tela azul marino rasgada,
    tiesa de hielo, con una cabeza de lobo color hueso."""
    L = Z(-8, 38, 0, 121, -3, 3, 1491)
    r = L.r
    L.cj(-2, 0, -2, 2, 108, 2, "madera")
    L.cj(-2, 96, -1, 35, 99, 2, "madera", 0.4)                  # el palo de arriba: sólo hacia un lado
    L.lam(2, 0, [(-3, 108, 3, 112, 0.0), (-2, 112, 2, 116, 1.0), (-1, 116, 1, 120, 2.0)], "hierroN")
    veta(L, r, "madera", 1, 0.8)
    L.lam(2, 0, [(3, 52, 33, 96, 0.0), (3, 44, 10, 52, -0.5), (14, 48, 21, 52, -0.6), (25, 40, 33, 52, -0.4)], "telaM")
    X, Y, Zz = G3(L)
    s = sel(L, "telaM")
    g = gordo(r, L.m.shape, 3)
    t = np.where(g > 0.8, 0.7, np.where(g < 0.2, -0.7, 0)) + np.where((X + 40) % 8 == 0, -1.0, 0) + (Y - 70) / 30.0
    L.t[s] += t[s]
    L.t[s & ((X < 5) | (X >= 31) | (Y >= 93))] -= 1.5                          # cenefa
    P = L.piel("frente", L.b(3, 40, 0, 33, 96, 1))
    P.tono(P.rect(29, 55, 31, 60), -4.0), P.tono(P.rect(5, 54, 7, 58), -4.0)    # rasgaduras
    D = np.kron(texto(LOBO), np.ones((2, 2), bool))
    for lado in ("frente", "atras"):
        P = L.piel(lado, L.b(3, 40, 0, 33, 96, 1))
        P.mat(P.pon(D, 18, 76), "huesoN", 2.5, sobre=("telaM",))
        E = P.hoja()                                                              # escarcha en la orilla de abajo
        a, b = np.indices(P.n)
        E = P.mats("telaM") & ~np.roll(P.mats("telaM"), 1, 1) & (gordo(r, P.n, 2) > 0.3)
        P.mat(E, "pastoH", 2.0)
    carambanos(L, 2, 0, [(6, 44, 1, 4), (17, 48, 1, 5), (28, 40, 1, 4)])
    B = Z(-9, 9, 0, 6, -8, 8, 1492)
    cjs(B, [(-8, 0, -6, 7, 3, 7)], "nieve")
    cjs(B, [(-9, 0, -8, -3, 5, -2, 0.5)], "rocaN")
    nieve_tonos(B, B.r, 2, piso=-0.2)
    return inclina_([P_(L.sin_piso())], (0, 0, 5)) + [P_(B.sin_piso(), (-3, 0, 0))]


def euler(Rm):
    x = -np.arcsin(np.clip(Rm[1, 2], -1, 1))
    return tuple(float(np.degrees(v)) for v in (x, np.arctan2(Rm[0, 2], Rm[2, 2]), np.arctan2(Rm[1, 0], Rm[1, 1])))


def inclina_(partes, giro, centro=(0, 0, 0)):
    """Gira un grupo de partes alrededor de `centro`."""
    Gm, c, sale = matriz(giro), np.array(centro, float), []
    for L, kw in partes:
        art, en = np.array(kw["articulacion"], float), np.array(kw["en"], float)
        Rm = matriz(kw["giro"]) if any(kw["giro"]) else np.eye(3)
        art2 = Gm @ (art - c) + c
        sale.append((L, dict(en=tuple(en - art + art2), giro=euler(Gm @ Rm), articulacion=tuple(art2))))
    return sale


# ═════════════ 5. LA BESTIA DEL LAGO ═════════════
def pinta_hueso(L, r, k=2):
    s = sel(L, "huesoN")
    moteado(L, r, ("huesoN",), k, 0.6)
    degrade(L, ("huesoN",), 1, -2.2, 0.4)
    sol = L.m > 0
    L.t[s & ~correr(sol, 1, -1)] -= 1.0
    L.t[s & np.broadcast_to(ruido3(L.m.shape, (3, 12, 3), int(r.integers(1 << 30))) > 0.72, L.m.shape)] -= 1.3     # estrías


def costilla_bestia():
    """Un par de costillas colosales que salen del hielo y se curvan hasta casi tocarse: paso libre de 17 × 14 studs."""
    L = Z(-60, 60, 0, 85, -10, 10, 1501, k=2)
    r = L.r
    der = [(40, 0, -5, 51, 18, 5, -0.3), (47, 14, -4, 57, 48, 4, 0.1), (42, 44, -4, 53, 62, 4, 0.2), (30, 58, -4, 46, 70, 4, 0.3),
           (14, 67, -3, 33, 77, 3, 0.5), (4, 74, -2, 16, 82, 2, 0.8)]
    izq = [(-52, 0, -5, -41, 20, 5, -0.3), (-58, 16, -4, -48, 50, 4, 0.1), (-54, 46, -4, -43, 64, 4, 0.2), (-47, 60, -4, -31, 72, 4, 0.3),
           (-34, 69, -3, -15, 79, 3, 0.5), (-18, 76, -2, -6, 84, 2, 0.8)]
    cjs(L, der + izq, "huesoN")
    pinta_hueso(L, r)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        grieta(P, r, 52, 40, 16, 0.2), grieta(P, r, -53, 34, 14, -0.2)
    cjs(L, [(34, 0, -9, 58, 3, 9, 0.5), (-59, 0, -9, -35, 4, 9, 0.5)], "hielo")      # el hielo del lago, roto alrededor de cada pie
    nevar(L, r, ("huesoN", "hielo"), 0.3, 6)
    nieve_tonos(L, r, 2, piso=0.2)
    C = Z(-60, 60, 0, 85, -10, 10, 1502, k=2)
    carambanos(C, 2, 0, [])
    return [P_(L.sin_piso()), P_(C)]


def craneo_bestia_n():
    """El cráneo de la bestia, medio hundido en el hielo y mirando a −Z: hocico largo en cuña, dos colmillos enormes que van al frente
    y suben (de mamut), dos cuernos que se abren hacia atrás (uno quebrado), cresta y dientes; en una cuenca, un cristal verde agua."""
    L = Z(-41, 41, 0, 65, -51, 51, 1511, k=2)
    r = L.r
    H = "huesoN"
    cjs(L, [(-7, 4, -48, 7, 15, -38, 0.3), (-10, 3, -38, 10, 20, -22, 0.1), (-13, 2, -22, 13, 25, -6, 0.0),        # hocico en cuña
            (-18, 0, -6, 18, 32, 8, 0.2), (-20, 0, 8, 20, 38, 34, 0.0),                                             # cara y bóveda
            (-5, 20, -30, 5, 23, -8, 0.5), (-6, 38, 4, 6, 43, 36, 0.6), (-16, 18, 34, 16, 44, 40, 0.3)], H)         # lomo del hocico, cresta y nuca
    for s in (-1, 1):
        f = (lambda a, b: (min(s * a, s * b), max(s * a, s * b)))
        L.quita(f(10, 19)[0], 17, -7, f(10, 19)[1], 27, 2)                            # cuencas: chicas, a los lados
        # colmillos: nacen en la quijada, van al frente y suben
        for (xa, xb, y0, z0, y1, z1, t) in ((13, 19, 2, -24, 10, -10, 0.2), (15, 21, 4, -41, 12, -24, 0.5), (16, 21, 10, -49, 26, -41, 0.8), (17, 20, 26, -50, 36 if s > 0 else 30, -46, 1.2)):
            L.cj(f(xa, xb)[0], y0, z0, f(xa, xb)[1], y1, z1, H, t)
    cjs(L, [(20, 24, 14, 30, 34, 26, 0.3), (28, 30, 20, 36, 43, 32, 0.5), (32, 41, 28, 38, 54, 38, 0.7), (34, 52, 36, 38, 62, 43, 1.0)], H)     # cuerno entero
    cjs(L, [(-30, 24, 14, -20, 34, 26, 0.3), (-36, 30, 20, -28, 42, 32, 0.5), (-36, 42, 23, -32, 46, 29, 0.9)], H)                              # cuerno quebrado
    pinta_hueso(L, r)
    X, Y, Zz = G3(L)
    hoyo = sel(L, H) & (Zz < 4) & (Zz >= -8) & (Y >= 16) & (Y < 28) & (np.abs(X + 0.5) > 8) & (np.abs(X + 0.5) < 20)
    L.m[hoyo] = NUM["negroA"]
    L.t[hoyo] = -0.5
    nar = sel(L, H) & (Zz < -40) & (Zz >= -46) & (Y >= 13) & (np.abs(X + 0.5) < 5) & (np.abs(X + 0.5) > 1)       # los hoyos de la nariz, arriba
    L.m[nar] = NUM["negroA"]
    L.t[nar] = 0.0
    die = sel(L, H) & (Zz < -8) & (Zz >= -46) & (Y < 7) & (np.abs(X + 0.5) < 14)                                   # dientes pintados a lo largo de la quijada
    L.t[die] = np.where((Zz // 2) % 2 == 0, 3.0, -3.0)[die]
    L.t[sel(L, H) & (Zz < -8) & (Y == 7) & (np.abs(X + 0.5) < 14)] -= 2.0
    cu = sel(L, H) & (np.abs(X + 0.5) > 21) & (Y > 26)
    L.t[cu] += np.where(Y % 5 == 0, -1.8, 0.3)[cu]                                  # anillos de los cuernos
    col = sel(L, H) & (np.abs(X + 0.5) > 14) & (Zz < -24)
    L.t[col] += 1.0                                                                 # los colmillos, más claros (marfil)
    for lado, lista in (("arriba", [(4, 20, 26), (-8, -10, 16)]), ("der", [(20, 28, 20)]), ("izq", [(-10, 30, 20)])):
        for a, b, n in lista:
            grieta(L.piel(lado), r, a, b, n, 0.3)
    cristales(L, [(-16, 17, -3, 3, 7), (-13, 17, -1, 2, 4)])
    cjs(L, [(-34, 0, -20, 32, 3, 46, 0.5), (-26, 0, -42, 28, 2, -20, 0.2)], "hielo")   # el hielo del lago
    cjs(L, [(-5, 43, 8, 5, 45, 30), (-12, 25, -20, 4, 27, -8)], "nieve")
    nevar(L, r, (H, "hielo"), 0.3, 6)
    nieve_tonos(L, r, 2, piso=0.2)
    return [P_(L.sin_piso())]


# ═════════════ el modelo ═════════════
TOPES = dict(OrillaNieveA=100, OrillaNieveB=100, OrillaNieveC=100, OrillaNieveD=60, PenaNieveA=150, PenaNieveB=150, PenaNieveC=90, HuellaNieve=60, FlecoNieveA=190, FlecoNieveB=190, FlecoNieveC=110,
             PinoNieveA=420, PinoNieveB=300, PinoNieveC=150, PinoSeco=200, TroncoNieve=120, RocaNieveA=120, RocaNieveB=80, RocaNieveC=170,
             MataNieveA=44, MataNieveB=36, MonticuloA=170, MonticuloB=112, GuaridaLobos=560, HuesosNieve=230, PiedraAlfa=220,
             TorreHelada=780, MuroHelado=200, MuroHeladoRoto=220, TiendaNieve=330, FogataAzul=130, Trineo=260, PendonHielo=130,
             CostillaBestia=260, CraneoNieve=620)
PIEZAS = {"OrillaNieveA": lambda: orilla_nieve("A"), "OrillaNieveB": lambda: orilla_nieve("B"), "OrillaNieveC": lambda: orilla_nieve("C"), "OrillaNieveD": lambda: orilla_nieve("D"),
          "PenaNieveA": lambda: orilla_pena_n("A"), "PenaNieveB": lambda: orilla_pena_n("B"), "PenaNieveC": lambda: orilla_pena_n("C"), "HuellaNieve": huella_nieve,
          "FlecoNieveA": lambda: fleco_nieve(8, 1287), "FlecoNieveB": lambda: fleco_nieve(8, 1291), "FlecoNieveC": lambda: fleco_nieve(4, 1289),
          "PinoNieveA": lambda: pino(1311, 120, [(13, 26, 16, 4, -2, 0), (27, 18, 15, 49, -1, 1), (41, 20, 15, -7, -3, 0), (55, 14, 14, 41, 0, -1), (68, 14, 13, 9, 1, 0),
                                                 (80, 9, 12, 50, 2, 1), (91, 8, 12, -4, 2, 0, 2)], 7, 16, lomos=[(0, 2, 2), (0, 1, 2), (2, 0, 2), (3, 3, 2)]),
          "PinoNieveB": lambda: pino(1321, 84, [(10, 20, 14, -6, 0, 0), (23, 14, 13, 40, 0, 1), (35, 14, 13, 6, 1, 0), (47, 9, 12, 52, 0, 0), (58, 8, 12, -8, 0, 0, 2)], 5, 14,
                                     lomos=[(0, 2, 2), (0, 0, 2), (2, 1, 2)]),
          "PinoNieveC": lambda: pino(1331, 43, [(6, 12, 11, 5, 0, 0, 2), (16, 8, 10, 45, 0, 0, 2), (25, 7, 9, -8, 0, 0, 2)], 4, 9, lomos=[(0, 2, 2)]),
          "PinoSeco": pino_seco, "TroncoNieve": tronco_nieve,
          "RocaNieveA": lambda: roca_nieve("A"), "RocaNieveB": lambda: roca_nieve("B"), "RocaNieveC": lambda: roca_nieve("C"),
          "MataNieveA": lambda: mata_nieve("A"), "MataNieveB": lambda: mata_nieve("B"), "MonticuloA": lambda: monticulo("A"), "MonticuloB": lambda: monticulo("B"),
          "GuaridaLobos": guarida, "HuesosNieve": huesos_nieve, "PiedraAlfa": piedra_alfa,
          "TorreHelada": atalaya, "MuroHelado": lambda: muro_helado(False), "MuroHeladoRoto": lambda: muro_helado(True), "TiendaNieve": tienda_nieve, "FogataAzul": fogata_azul,
          "Trineo": trineo, "PendonHielo": pendon_hielo, "CostillaBestia": costilla_bestia, "CraneoNieve": craneo_bestia_n}


# ═════════════ bloques de choque ═════════════
# pieza: [(x, y, z, ancho, alto, fondo, giroX, giroY, giroZ), …]  centro y medida en studs, en el sentido del juego (frente −Z, +Y arriba),
# respecto al origen de la pieza (centro de la base); giros en grados. Las menos cajas posibles.
CHOQUES = {
    "PinoNieveA": [(-0.38, 7, 0.13, 1.75, 14, 1.75, 0, 0, 0)],
    "PinoNieveB": [(0.13, 7, 0.13, 1.25, 14, 1.25, 0, 0, 0)],
    "PinoNieveC": [(0, 5.25, 0, 1, 10.5, 1, 0, 0, 0)],
    "PinoSeco": [(0.13, 7, 0.13, 1.75, 14, 1.75, 0, 0, 0)],
    "TroncoNieve": [(-1, 1.5, 0, 10.5, 3, 2.75, 0, 0, 0)],
    "RocaNieveA": [(0, 2.6, 0, 9, 5.25, 8, 0, 0, 0), (0.75, 5.75, -0.1, 4.5, 2.5, 4.25, 0, 0, 0)],
    "RocaNieveB": [(0, 1.6, 0, 6, 3.25, 5, 0, 0, 0), (0.5, 3.6, -0.1, 3, 1.75, 2.75, 0, 0, 0)],
    "RocaNieveC": [(0, 3.5, 0, 14, 7, 10, 0, 0, 0), (1.25, 8.25, 0, 6.5, 4.5, 6, 0, 0, 0)],
    # la guarida: dos costados, el techo y el fondo; la boca (x ±4.5, y 0..7, z −9.5..−4) queda libre
    "GuaridaLobos": [(-9.75, 6, 0, 10.5, 12, 19, 0, 0, 0), (9.75, 6.5, 0, 10.5, 13, 19, 0, 0, 0), (0, 11.5, 0, 9, 9, 17, 0, 0, 0), (0, 3.5, 2.75, 9, 7, 13.5, 0, 0, 0)],
    # el peñón: escalón de 2 al frente, repisa de 4 alrededor y la mesa de arriba a 6
    "PiedraAlfa": [(-0.25, 1, -6.5, 10.5, 2, 2, 0, 0, 0), (0, 2, 1, 22, 4, 13, 0, 0, 0), (0, 5, 1.25, 18, 2, 9.5, 0, 0, 0)],
    "TorreHelada": [(0, 1.25, 0, 15, 2.5, 15, 0, 0, 0), (0, 16, 0, 12.5, 32, 12.5, 0, 0, 0), (0, 26.75, 0, 16.5, 6.5, 16.5, 0, 0, 0)],
    "MuroHelado": [(0, 4.5, 0, 14, 9, 3, 0, 0, 0)],
    # el roto: dos cabos altos y el hueco de en medio, que mide 1.75 y se brinca
    "MuroHeladoRoto": [(-5.4, 3, 0, 3.25, 6, 3, 0, 0, 0), (5.25, 3, 0, 3.5, 6, 3, 0, 0, 0), (0, 0.9, 0, 14, 1.75, 3, 0, 0, 0)],
    "TiendaNieve": [(0, 2.25, 0.5, 12, 4.5, 12, 0, 0, 0), (-0.5, 6, 0.5, 8.5, 3.5, 9, 0, 0, 0)],
    "Trineo": [(0, 2.5, 0, 5.5, 5, 11, 0, 0, 0)],
    "PendonHielo": [(-0.6, 7, 0, 0.6, 14, 0.6, 0, 0, 5)],
    # cada costilla: el pie, la panza y el arco de arriba; el paso (x ±8.5, y 0..14) queda libre
    "CostillaBestia": [(12.1, 7.75, 0, 4.25, 15.5, 2.5, 0, 0, 0), (6.25, 17.5, 0, 10.5, 6, 2, 0, 0, 0), (-12.4, 8, 0, 4.25, 16, 2.5, 0, 0, 0), (-6.6, 18, 0, 10.25, 6, 2, 0, 0, 0)],
    "CraneoNieve": [(0, 5, 4.5, 10, 10, 12, 0, 0, 0), (0, 3, -7, 10.5, 6, 11, 0, 0, 0), (7.25, 10.5, 7, 4.5, 9.5, 7, 0, 0, 0), (-7, 8.75, 5.75, 4, 5.5, 4.5, 0, 0, 0)],
}


def escribe_choques(carpeta="sal"):
    d = {n: [dict(centro=list(c[:3]), tam=list(c[3:6]), giro=list(c[6:9])) for c in cs] for n, cs in CHOQUES.items()}
    (Path(carpeta) / "Nieve_choques.json").write_text(json.dumps(dict(ejes="juego: frente −Z, +Y arriba; studs desde el origen de la pieza; giro en grados (X, Y, Z)", piezas=d), ensure_ascii=False, indent=1))
    return d


def revisa_choques(carpeta="sal"):
    """Cada caja de choque tiene que caber (con medio stud de holgura) en la caja de su pieza según la ficha .json."""
    f = json.loads((Path(carpeta) / "Nieve.json").read_text())
    cajas = {}
    for z in f["piezas"]:
        n = z["nombre"].split("_luz")[0]
        lo = [c - t / 2 for c, t in zip(z["centro"], z["tam"])]
        hi = [c + t / 2 for c, t in zip(z["centro"], z["tam"])]
        a = cajas.setdefault(n, [lo, hi])
        a[0], a[1] = [min(p, q) for p, q in zip(a[0], lo)], [max(p, q) for p, q in zip(a[1], hi)]
    mal = []
    for n, cs in CHOQUES.items():
        if n not in cajas:
            mal.append(f"{n}: no está en la ficha")
            continue
        lo, hi = cajas[n]
        for c in cs:
            for e in range(3):
                if c[e] - c[3 + e] / 2 < lo[e] - 0.5 or c[e] + c[3 + e] / 2 > hi[e] + 0.5:
                    mal.append(f"{n}: la caja {c[:6]} se sale en {'xyz'[e]} de [{lo[e]:.2f}, {hi[e]:.2f}]")
    print("choques:", "todas caben" if not mal else "\n  ".join(mal))
    return mal


def hacer(carpeta="sal", solo=None):
    M = Mod("Nieve")
    for n, f in PIEZAS.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"])
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²")
    resumen(ficha, TOPES)
    if not solo:
        escribe_choques(carpeta)
        revisa_choques(carpeta)
    return ficha


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "choques":
        escribe_choques("sal"), revisa_choques("sal")
        sys.exit()
    carpeta = sys.argv[1] if len(sys.argv) > 1 else "sal"
    solo = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    hacer(carpeta, solo)
