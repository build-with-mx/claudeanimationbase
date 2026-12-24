"""El Dragón de Jade: la estatua de un templo que despertó. Bloques de jade con vetas, lomo de tejas de pagoda,
cuernos y espinas de hueso, garras de oro, alas de vigas con estandartes rotos y fuego violeta en la garganta y el pecho.
24 studs a la cabeza, unos 46 de largo. Frente hacia −Z.  Uso: dragon.py [carpeta] [prefijos de pieza…]"""
import sys
import numpy as np
from taller import *

E = 8
J, JC, JX, H, O, T, V, VC, CR = "jade", "jadeClaro", "jadeCristal", "hueso", "oro", "tela", "violeta", "violetaClaro", "cristal"
material(J, Material(["#03100C", "#061C15", "#0B2E22", "#114332", "#185B43", "#217556", "#2F9069", "#49AB80", "#6FC49B", "#9ADDB8"], 4, 0.06, 0.5, 0.55, 1.15))
material(JC, Material(["#173F33", "#24594A", "#377461", "#4F8F79", "#6CA790", "#8CBDA6", "#A9D0BB", "#C3E0CE", "#DBEEDF"], 5, 0.06, 0.42, 0.5, 1.1))
material(JX, Material(["#07392B", "#0E5540", "#167A58", "#229E73", "#37BF8E", "#5CD9A8", "#8FECC5", "#C2F8E0", "#EAFFF4"], 4, 0.1, 0.28, 0.35, 1.5))
material("perla", Material(["#33245A", "#55448A", "#8270B2", "#AC9BD4", "#CFC2EC", "#E8E0F8", "#F8F4FF"], 4, 0.1, 0.25, 0.3, 1.2))
material(H, Material(["#2E2118", "#4A3828", "#68533B", "#876F50", "#A48B66", "#BDA57E", "#D1BD97", "#E2D2B0", "#F0E5C9"], 5, 0, 0.8, 0.5, 1.0))
material(T, Material(["#0E0616", "#170A25", "#231037", "#31184A", "#42225E", "#552F74", "#6B418A", "#8457A0"], 3, 0, 0.95, 0.45, 0.6))
material(CR, Material(["#1D0A38", "#34125E", "#501D8C", "#7030B8", "#9148DA", "#B06BF0", "#CB93FA", "#E3BEFF", "#F6E6FF"], 4, 0.1, 0.3, 0.4, 1.5))
material("jadeVivo", Material(["#07040F", "#150A2A", "#2A0F50", "#47188A", "#6E2CC4", "#9A49F0", "#C98BFF"], 2))
material(V, Material(luz="#B45CFF", derrame=2, fuerza=0.42))
material(VC, Material(luz="#F0B8FF", derrame=2, fuerza=0.4))
material("pizarra", Material(["#070B0D", "#0D1417", "#141E21", "#1C292C", "#263538", "#314345", "#3F5354", "#506665"], 3, 0, 0.9, 0.9, 1.0))
DENTRO = NUM["jadeVivo"]
ROCA = (J, JC, H, O, T)
PERLA = (0, 94, -71)     # la perla, dentro del medallón del pecho


# ───────────── utilidades ─────────────
def euler(R):
    """Grados (x, y, z) de una matriz de giro, en el orden de `matriz`."""
    return (float(np.degrees(np.arcsin(np.clip(-R[1][2], -1, 1)))), float(np.degrees(np.arctan2(R[0][2], R[2][2]))), float(np.degrees(np.arctan2(R[1][0], R[1][1]))))


class Parte:
    """Un lienzo que se dibuja con sus propias medidas: (0,0,0) es la articulación (o el piso, si `mundo`)."""
    def __init__(self, lo, hi, semilla=1):
        self.lo = np.array([int(v) for v in lo])
        n = np.array([int(v) for v in hi]) - self.lo
        self.L = Lienzo(int(n[0]), int(n[1]), int(n[2]), tuple(self.lo), semilla)
        self.L.dentro = DENTRO

    def g(self, x0, y0, z0, x1, y1, z1):
        a = self.lo
        return (int(x0 - a[0]), int(y0 - a[1]), int(z0 - a[2]), int(x1 - a[0]), int(y1 - a[1]), int(z1 - a[2]))

    def caja(self, x0, y0, z0, x1, y1, z1, mat=J, tono=0):
        return self.L.caja(*self.g(x0, y0, z0, x1, y1, z1), mat, tono)

    def car(self, x0, y0, z0, x1, y1, z1):
        return Caras(self.L, self.g(x0, y0, z0, x1, y1, z1))

    def todo(self):
        return Caras(self.L, (0, 0, 0) + self.L.m.shape)

    def xyz(self, paso=1):
        x, y, z = self.L.rejilla(paso)
        return x + self.lo[0], y + self.lo[1], z + self.lo[2]

    def forma(self, si, mat=J, tono=0):
        return self.L.forma(si, mat, tono)

    def canto(self, caja, aristas, n=2, paso=4):
        """Mata aristas de una caja en escalones gordos. aristas: "+x+y -x+y …" (entre qué dos caras)."""
        x0, y0, z0, x1, y1, z1 = self.g(*caja)
        X, Y, Z = np.ogrid[x0:x1, y0:y1, z0:z1]
        d = {"+x": x1 - 1 - X, "-x": X - x0, "+y": y1 - 1 - Y, "-y": Y - y0, "+z": z1 - 1 - Z, "-z": Z - z0}
        pa = paso if isinstance(paso, tuple) else (paso, paso)
        q = np.zeros((x1 - x0, y1 - y0, z1 - z0), bool)
        for ar in aristas.split():
            q |= (d[ar[:2]] // pa[0] + d[ar[2:]] // pa[1] < n)
        self.L.m[x0:x1, y0:y1, z0:z1][q] = AIRE

    def tubo(self, puntos, radios, mat=J, paso=4, tono=0, redondo=False):
        """Barra quebrada de sección cuadrada que cambia de grueso (cuernos, garras, vigas)."""
        x, y, z = self.xyz(paso)
        si = np.zeros(self.L.m.shape, bool)
        for (a, b), (ra, rb) in zip(zip(puntos, puntos[1:]), zip(radios, radios[1:])):
            a, b = np.array(a, float), np.array(b, float)
            d = b - a
            t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / max(1e-6, d @ d), 0, 1)
            r = ra + (rb - ra) * t
            dx, dy, dz = x - a[0] - t * d[0], y - a[1] - t * d[1], z - a[2] - t * d[2]
            si |= (np.sqrt(dx * dx + dy * dy + dz * dz) if redondo else np.maximum(np.maximum(abs(dx), abs(dy)), abs(dz))) <= r
        return self.L.forma(si, mat, tono)

    def cristal(self, base, d, largo, g, n=4, mat=JX, punta=1.4, luz=None, tonos=(-1.5, 2.5), luces=1):
        """Cristal en escalones gordos: n cajas derechas que se adelgazan hacia la punta (más claras), siguiendo la dirección d."""
        d = np.array(d, float)
        d /= np.linalg.norm(d)
        base, paso = np.array(base, float), largo / n
        for i in range(n):
            f = i / max(1, n - 1)
            h = g + (punta - g) * f ** 1.2
            c = base + d * paso * (i + 0.5)
            m = np.abs(d) * paso * 0.5 + h
            a, b = np.round(c - m).astype(int), np.round(c + m).astype(int)
            b = np.maximum(b, a + 2)
            self.caja(*a, *b, luz if (luz and i >= n - luces) else mat, tonos[0] + (tonos[1] - tonos[0]) * f)

    def pieza(self, caja, num):
        x0, y0, z0, x1, y1, z1 = self.g(*caja)
        self.L.p[x0:x1, y0:y1, z0:z1] = num


def pinta(C, lado, M, mat=None, mas=None, tono=None, hondo=(6, -16), sobre=None):
    """Cambia material o tono de la piel que se ve desde `lado` bajo la máscara M (no gasta triángulos)."""
    i = C.en(lado, C.piel(lado, M, *hondo))
    if sobre:
        si = np.isin(C.L.m[i], [NUM[s] for s in sobre])
        i = tuple(a[si] for a in i)
    if mat:
        C.L.m[i] = NUM[mat]
        if tono is None:
            C.L.t[i] = 0
    if tono is not None:
        C.L.t[i] = tono
    if mas:
        C.L.t[i] = np.clip(C.L.t[i] + mas, -9, 9)


def escamas(C, lado, u0, v0, u1, v1, w=10, h=8, sem=0, fuerza=1.0, hondo=(6, -16), sobre=(J,)):
    """Escamas pintadas como tejas: filas alternadas, borde de abajo oscuro y canto de arriba claro."""
    W, Hh = C.tam(lado)
    D, Lz, Tn = hoja(W, Hh), hoja(W, Hh), hoja(W, Hh)
    r = np.random.default_rng(sem + 9)
    for k, v in enumerate(range(v0, v1, h)):
        for u in range(u0 - (w // 2 if k % 2 else 0), u1, w):
            a, b = max(u0, u), min(u1, u + w)
            if b - a < 3:
                continue
            rect(D, a, min(v1, v + h) - 1, b - a, 1)
            rect(D, a, v, 1, min(v1, v + h) - v - 1)
            rect(Lz, a + 1, v, b - a - 2, 1)
            if r.random() < 0.3:
                rect(Tn, a + 1, v + 1, b - a - 1, min(v1, v + h) - v - 2)
    D[:v0], D[v1:], Lz[:v0], Lz[v1:] = False, False, False, False
    pinta(C, lado, Tn, mas=-1 * fuerza, hondo=hondo, sobre=sobre)
    pinta(C, lado, Lz, mas=1.2 * fuerza, hondo=hondo, sobre=sobre)
    pinta(C, lado, D, mas=-2.4 * fuerza, hondo=hondo, sobre=sobre)


def vetas(C, lado, cuantas, sem=0, largo=(18, 40), claro=2.2):
    """Vetas claras del jade y alguna grieta oscura."""
    r = np.random.default_rng(sem + 3)
    W, Hh = C.tam(lado)
    for k in range(cuantas):
        u, v = int(r.integers(2, max(3, W - 2))), int(r.integers(2, max(3, Hh - 2)))
        a = r.uniform(0, 2 * np.pi)
        C.grieta(lado, u, v, np.cos(a), np.sin(a), int(r.integers(*largo)), sem * 31 + k, claro if k % 3 else -3, 1)


def rayo2(M, u, v, du, dv, largo, r, g=3, rama=0.45):
    """Grieta de tramos rectos gordos (pocos rectángulos) que a veces suelta una rama: para las que se encienden."""
    W, Hh = M.shape[1], M.shape[0]
    hecho = 0
    while hecho < largo:
        n = int(r.integers(4, 10))
        if rama and hecho > 6 and r.random() < rama:
            rayo2(M, u, v, -du, dv, int(largo * 0.35), r, max(2, g - 1), 0)
        if r.random() < 0.5:
            a = int(np.sign(du) or 1) * n
            rect(M, min(u, u + a), v, abs(a) + g, g)
            u += a
        else:
            a = int(np.sign(dv) or 1) * n
            rect(M, u, min(v, v + a), g, abs(a) + g)
            v += a
        hecho += n
        if not (0 <= u < W and 0 <= v < Hh):
            break
    return M


DIBUJOS = {
    "garra": """
..###....###....###
..###....###....###
.###....###....###.
.###....###....###.
.###....###....###.
###....###....###..
###....###....###..
###....###....###..
.##.....##.....##..
.##.....##.....##..
..#......#......#..
""",
    "llama": """
.........###.........
........#####........
...##...#####...##...
..####..##.##..####..
..####.###.###.####..
.###.####...####.###.
.###.###.....###.###.
.###.###.....###.###.
..####.........####..
...####.......####...
.....###########.....
.......#######.......
""",
    "colmillos": """
###.............###
.###...........###.
..###....#....###..
...###..###..###...
....###.###.###....
.....###.#.###.....
......###.###......
.......#####.......
........###........
.........#.........
""",
}


def dibujo(nombre):
    return letras(DIBUJOS[nombre])


def nube(n=21, g=3, cola=9, espejo=False):
    """Voluta de nube: greca que entra girando, con su cola."""
    M = hoja(n + cola, n)
    espiral(M, 0, 0, n, g)
    rect(M, n - g, n - g, cola + g, g)
    return M[:, ::-1] if espejo else M


def perla_dibujo(r=10, g=3):
    M = hoja(2 * r + 1, 2 * r + 1)
    rombo(M, r, r, r, g)
    rect(M, r - 1, r - 1, 3, 3)
    return M


# ───────────── tejas de pagoda ─────────────
def alero(P, z0, z1, y, medio, num=1, grosor=5, sem=0, cumbrera=True, hueco=None):
    """Teja de pagoda atravesada en el lomo: cumbrera al centro, dos aguas en escalones y puntas de oro que se levantan.
    hueco = (x medio, z hasta): deja libre el centro por delante (para que pase el cuello)."""
    x, yy, z = P.xyz(1)
    ax = np.abs(x)
    alto = np.where(ax < medio * 0.38, y, np.where(ax < medio * 0.66, y - 4, np.where(ax < medio - 9, y - 8, np.where(ax < medio - 4, y - 6, y - 2))))
    enz = (z >= z0) & (z < z1)
    si = (yy < alto) & (yy >= alto - grosor) & enz & (ax < medio)
    if hueco:
        si &= ~((ax < hueco[0]) & (z < hueco[1]))
    P.L.m[np.broadcast_to(si, P.L.m.shape)] = NUM[J]
    P.L.t[np.broadcast_to(si, P.L.m.shape)] = -1.2
    oro = si & (ax >= medio - 9)
    P.L.m[np.broadcast_to(oro, P.L.m.shape)] = NUM[O]
    P.L.t[np.broadcast_to(oro, P.L.m.shape)] = 0
    # remate: cubo de oro en cada punta
    rem = (ax >= medio - 4) & (ax < medio) & (yy >= y - 2) & (yy < y + 3) & (((z >= z0) & (z < z0 + 5)) | ((z >= z1 - 5) & (z < z1)))
    if hueco:
        rem &= ~((ax < hueco[0]) & (z < hueco[1]))
    P.L.m[np.broadcast_to(rem, P.L.m.shape)] = NUM[O]
    todo = si | rem
    if cumbrera:
        cu = (ax < 5) & (yy >= y) & (yy < y + 3) & (z >= z0 - 2) & (z < z1 + 2)
        if hueco:
            cu &= ~(z < hueco[1])
        P.L.m[np.broadcast_to(cu, P.L.m.shape)] = NUM[O]
        P.L.t[np.broadcast_to(cu, P.L.m.shape)] = 0
        todo = todo | cu
    todo = np.broadcast_to(todo, P.L.m.shape)
    if num != 1:
        P.L.p[todo] = num
    # hiladas de teja pintadas: rayas a lo largo de la pendiente y canto claro en el borde
    raya = np.broadcast_to(si & ((z - z0) % 8 == 7) & (ax < medio - 9), P.L.m.shape)
    P.L.t[raya] -= 2.4
    luz = np.broadcast_to(si & ((z - z0) % 8 == 0) & (ax < medio - 9), P.L.m.shape)
    P.L.t[luz] += 1.2
    canto = np.broadcast_to(si & (ax < medio - 9) & ((z < z0 + 2) | (z >= z1 - 2)), P.L.m.shape)
    P.L.m[canto] = NUM[JC]
    P.L.t[canto] = 0
    return todo


def espina(P, z, y, alto=14, largo=12, g=3, mat=H, atras=1):
    """Espina de hueso en escalones, echada hacia atrás."""
    for k, (h, l) in enumerate(((alto * 0.5, largo), (alto * 0.8, largo * 0.62), (alto, largo * 0.3))):
        z0 = z - largo / 2 + (largo - l) * (1 if atras > 0 else 0)
        P.caja(-g, y + (0 if k == 0 else alto * (0.5 if k == 1 else 0.8)), z0, g, y + h, z0 + l, mat)


# ───────────── pecho ─────────────
PEC = (0, 92, 26)       # cintura: donde el pecho gira sobre la cadera
CUE = (0, 98, -54)      # base del cuello
LCUE = 34               # largo de cada tramo del cuello
ALA = (28, 126, 0)      # raíz del ala derecha


def pecho():
    P = Parte((-72, 36, -92), (72, 160, 44), 11)
    L = P.L
    cajas = ((-48, 46, -64, 48, 128, -18), (-46, 54, -18, 46, 124, 6), (-42, 62, 6, 42, 120, 34))
    for b in cajas:
        P.caja(*b)
    for b in cajas:
        P.canto(b, "+x+y -x+y", 2, 6)
        P.canto(b, "+x-y -x-y", 2, 8)
    # ── caja de costillas detrás de las placas: lo que se ve cuando se le cae el peto ──
    C = P.car(-48, 46, -64, 48, 128, -18)
    f = "frente"
    W, Hh = C.tam(f)   # 96 × 82
    hueco = rect(C.hoja(f), 10, 6, W - 20, Hh - 14)
    C.hundir(f, hueco, 3)
    fondo = C.hoja(f)
    for v in range(8, Hh - 10, 10):          # rendijas de fuego entre costillas
        rect(fondo, 12, v, W - 24, 4)
    i, _ = C.donde(f, fondo & hueco, -3)
    L.m[i] = NUM[V]
    cost = hueco & ~fondo
    for k in (2, 1):
        i, _ = C.donde(f, cost, -k)
        L.m[i], L.t[i] = NUM[J], -2
    # nicho de la perla
    nicho = C.hoja(f)
    cu, cv = W // 2, 128 - 94
    vv, uu = np.mgrid[0:Hh, 0:W]
    nicho |= (np.abs(uu - cu + 0.5) + np.abs(vv - cv + 0.5) <= 19) & (np.abs(uu - cu + 0.5) <= 14) & (np.abs(vv - cv + 0.5) <= 14)
    for k in range(-2, 12):
        i, _ = C.donde(f, nicho, -k)
        L.m[i] = AIRE
    i, _ = C.donde(f, nicho, -12)
    L.m[i] = NUM[V]
    # ── peto: placas anchas de jade claro con filo de oro (pieza 2: se cae en la fase 2) ──
    placas = []
    def placa(x0, y0, x1, y1, z0, mat=JC, filo=True):
        b = (x0, y0, z0, x1, y1, -64)
        c = P.caja(*b, mat)
        P.canto(b, "+x+y -x+y +x-y -x-y", 1, 3)
        if filo:
            P.caja(x0 + 3, y0, z0 - 1, x1 - 3, y0 + 3, -64, O)
        P.pieza((x0, y0, z0 - 1, x1, y1, -64), 2)
        placas.append(c)
        return c
    c1 = placa(-36, 110, 36, 126, -71)
    c2 = placa(20, 74, 46, 108, -75)
    c3 = placa(-46, 74, -20, 108, -75)
    c4 = placa(-40, 56, 40, 72, -73)
    c5 = placa(-28, 44, 28, 54, -69)
    for k, c in enumerate(placas):
        w, q = c.tam(f)
        c.junta(f, [(w // 2 + (k * 7) % 9 - 4, 0), (w // 2 + (k * 7) % 9 - 4, q - 4)], -2, 1)
        vetas(c, f, 3, k + 2, (8, 18))
        c.grieta(f, 3 + 5 * k, 0, 0.4, 1, 12, k)
    # medallón: aro de oro en escalones alrededor de la perla
    x, y, z = P.xyz(1)
    a, b = np.abs(x), np.abs(y - 94)
    aro = (a + b <= 30) & (a <= 22) & (b <= 22) & ~((a + b <= 19) & (a <= 14) & (b <= 14)) & (z >= -79) & (z < -64)
    aro = np.broadcast_to(aro, L.m.shape)
    L.m[aro], L.t[aro], L.p[aro] = NUM[O], 0, 2
    aro2 = np.broadcast_to((a + b <= 30) & (a <= 22) & (b <= 22) & ~((a + b <= 25) & (a <= 18) & (b <= 18)) & (z >= -81) & (z < -79), L.m.shape)
    L.m[aro2], L.t[aro2], L.p[aro2] = NUM[O], 1, 2
    for sx in (1, -1):       # remaches del aro
        for sy in (1, -1):
            P.caja(sx * 15 - 2, 94 + sy * 15 - 2, -82, sx * 15 + 2, 94 + sy * 15 + 2, -79, O, 2)
            P.pieza((sx * 15 - 2, 94 + sy * 15 - 2, -82, sx * 15 + 2, 94 + sy * 15 + 2, -79), 2)
    # ── tejas del lomo (piezas 3 y 4: se caen) ──
    alero(P, -44, -10, 137, 66, 3, sem=1, hueco=(26, -22))
    alero(P, 10, 36, 131, 54, 4, sem=2)
    espina(P, 23, 134, 16, 14)
    P.pieza((-4, 131, 12, 4, 156, 36), 4)
    # ── costados, panza y lomo ──
    for lado in ("der", "izq"):
        Cc = P.car(-48, 46, -64, 48, 128, 34)
        w, q = Cc.tam(lado)
        escamas(Cc, lado, 0, 20, w, 62, 12, 9, 3)
        for u in ((54, 76) if lado == "der" else (22, 44)):
            Cc.junta(lado, [(u, 0), (u, q - 1)], -2.2, 1)
        vetas(Cc, lado, 7, 5 if lado == "der" else 8)
        Cc.junta(lado, [(0, 62), (w - 1, 62)], -2.2, 1.2)
    Cb = P.car(-48, 46, -64, 48, 128, 34)
    w, q = Cb.tam("arriba")
    for v in range(8, q, 14):
        Cb.junta("arriba", [(0, v), (w - 1, v)], -2, 1)
    vetas(Cb, "arriba", 8, 4)
    w, q = Cb.tam("abajo")
    for v in range(6, q, 12):       # escudos de la panza
        pinta(Cb, "abajo", rect(Cb.hoja("abajo"), 14, v, w - 28, 9), JC, hondo=(2, -30))
        pinta(Cb, "abajo", rect(Cb.hoja("abajo"), 14, v + 9, w - 28, 1), mas=-2.5, hondo=(2, -30))
    vetas(Cb, "atras", 5, 6)
    # ── grietas que arden en la fase 2 ──
    G = Lienzo(*L.m.shape, L.origen, semilla=3)
    r = np.random.default_rng(7)
    Cg = P.car(-48, 46, -64, 48, 128, 34)
    for lado, n in (("der", 6), ("izq", 6), ("arriba", 5), ("atras", 2)):
        w, q = Cg.tam(lado)
        Tm = Cg.hoja(lado)
        for k in range(n):
            rayo2(Tm, int(r.integers(8, w - 8)), int(r.integers(4, q - 30)), r.choice((-1, 1)), 1, int(r.integers(30, 56)), r)
        Cg.brasa(lado, Tm, G, (V,), 3, sobre=ROCA)
    return P, G


# ───────────── cadera ─────────────
CAD = (0, 90, 62)
COL = (0, 96, 96)


def cadera():
    P = Parte((-60, 44, 4), (60, 152, 120), 12)
    L = P.L
    b = (-38, 60, 30, 38, 122, 104)
    C = P.caja(*b)
    P.canto(b, "+x+y -x+y", 2, 6), P.canto(b, "+x-y -x-y", 2, 8), P.canto(b, "+y+z -y+z", 2, 6)
    P.caja(-34, 66, 10, 34, 116, 30)       # lo que entra en el pecho para que la cintura no se abra
    P.canto((-34, 66, 10, 34, 116, 30), "+x+y -x+y +x-y -x-y", 2, 6)
    alero(P, 38, 66, 129, 50, 2, sem=3)
    alero(P, 72, 98, 126, 42, 2, sem=4)
    P.caja(-3, 118, 45, 3, 132, 59, H), P.caja(-3, 118, 79, 3, 129, 91, H)
    espina(P, 52, 132, 16, 14), espina(P, 85, 129, 14, 12)
    for lado in ("der", "izq"):
        w, q = C.tam(lado)
        escamas(C, lado, 0, 16, w, 50, 12, 9, 5)
        C.junta(lado, [(0, 50), (w - 1, 50)], -2.2, 1.2)
        vetas(C, lado, 5, 9 if lado == "der" else 12)
    w, q = C.tam("abajo")
    for v in range(4, q, 12):
        pinta(C, "abajo", rect(C.hoja("abajo"), 12, v, w - 24, 9), JC, hondo=(2, -20))
        pinta(C, "abajo", rect(C.hoja("abajo"), 12, v + 9, w - 24, 1), mas=-2.5, hondo=(2, -20))
    vetas(C, "arriba", 4, 7), vetas(C, "atras", 4, 8)
    G = Lienzo(*L.m.shape, L.origen, semilla=4)
    r = np.random.default_rng(17)
    for lado, n in (("der", 5), ("izq", 5), ("arriba", 4), ("atras", 2)):
        w, q = C.tam(lado)
        Tm = C.hoja(lado)
        for k in range(n):
            rayo2(Tm, int(r.integers(8, w - 8)), int(r.integers(4, q - 26)), r.choice((-1, 1)), 1, int(r.integers(26, 48)), r)
        C.brasa(lado, Tm, G, (V,), 5, sobre=ROCA)
    return P, G


# ───────────── cuello ─────────────
def cuello(w, l, e, sem, melena=False, alerito=False):
    """Tramo de cuello: tambor de jade que apunta a −Z; el de atrás (más gordo) lo abraza. Por debajo, escudos claros con rendijas de fuego."""
    h = w + 2
    a, b = w // 2, h // 2
    P = Parte((-a - 16, -b - 8, -l - e - 4), (a + 16, b + 28, e + 16), sem)
    L = P.L
    c = (-a, -b, -l - e, a, b, e)
    C = P.caja(*c)
    P.canto(c, "+x+y -x+y +x-y -x-y", 2, 4)
    # aro de la boca del tambor
    z0 = -l - e
    aro = (-a - 1, -b - 1, z0, a + 1, b + 1, z0 + 5)
    P.caja(*aro, O)
    P.canto(aro, "+x+y -x+y +x-y -x-y", 2, 4)
    P.caja(-a + 1, -b + 1, z0 - 1, a - 1, b - 1, z0 + 5, J, -3)    # tapa hundida (queda dentro del siguiente)
    P.canto((-a + 1, -b + 1, z0 - 1, a - 1, b - 1, z0 + 5), "+x+y -x+y +x-y -x-y", 2, 4)
    # escudos de la garganta
    for k, (za, zb) in enumerate(((z0 + 7, z0 + 7 + (l - 6) // 2), (z0 + 9 + (l - 6) // 2, -e + 2))):
        P.caja(-a + 9, -b - 2, za, a - 9, -b, zb, JC)
        P.caja(-a + 12, -b - 3, za + 1, a - 12, -b - 2, zb - 1, JC, 1)
    zm = z0 + 7 + (l - 6) // 2
    P.caja(-a + 9, -b - 1, zm - 1, a - 9, -b, zm + 3, V)             # rendija de fuego
    P.caja(-a + 9, -b, zm - 2, a - 9, -b + 1, zm + 4, V)
    # lomo
    zc = (z0 + 5 - e) / 2
    if alerito:
        x, y, z = P.xyz(1)
        ax = np.abs(x)
        alto = np.where(ax < a - 8, b + 4, np.where(ax < a - 2, b + 1, b + 4))
        si = np.broadcast_to((y < alto) & (y >= b) & (ax < a + 3) & (z >= zc - 9) & (z < zc + 9), L.m.shape)
        L.m[si], L.t[si] = NUM[J], -1.2
        oro = np.broadcast_to((ax >= a - 2) & (ax < a + 3) & (y >= b + 1) & (y < b + 6) & (z >= zc - 9) & (z < zc + 9), L.m.shape)
        L.m[oro], L.t[oro] = NUM[O], 0
    P.caja(-3, b, zc - 7, 3, b + 8, zc + 7, H)
    P.caja(-3, b + 8, zc - 2, 3, b + 14, zc + 7, H)
    P.caja(-3, b + 14, zc + 3, 3, b + 19, zc + 7, H)
    if melena:
        for s in (1, -1):
            P.cristal((s * (a - 5), b - 5, zc - 4), (s * 0.5, 0.55, 0.67), 28, 5, 3)
            P.cristal((s * (a - 2), 0, zc - 2), (s * 0.78, 0.1, 0.62), 24, 4.5, 3)
    for lado in ("der", "izq"):
        wq, q = C.tam(lado)
        escamas(C, lado, 6, 8, wq - 2, q - 8, 10, 8, sem + (lado == "izq"), hondo=(2, -6))
        vetas(C, lado, 2, sem + 4, (10, 20))
    G = Lienzo(*L.m.shape, L.origen, semilla=sem)
    r = np.random.default_rng(sem + 40)
    for lado in ("der", "izq"):
        wq, q = C.tam(lado)
        Tm = C.hoja(lado)
        for k in range(2):
            rayo2(Tm, int(r.integers(e + 6, wq - e - 6)), int(r.integers(6, q - 26)), r.choice((-1, 1)), 1, int(r.integers(18, 30)), r)
        C.brasa(lado, Tm, G, (V,), 5, sobre=ROCA)
    return P, G


# ───────────── cabeza ─────────────
def cabeza():
    """Cabeza de dragón de templo: cráneo ancho, hocico que se adelgaza y nariz que vuelve a abrirse, ceño en escalones,
    ojos en la esquina (se ven de frente y de lado), cuernos de hueso y melena de cristales."""
    P = Parte((-80, -30, -112), (80, 96, 84), 31)
    L = P.L
    A = (-30, -12, -42, 30, 28, 14)
    P.caja(*A)
    P.canto(A, "+x+y -x+y +y+z", 2, 5)
    P.canto(A, "+x-y -x-y", 1, 4)
    B1, B2, B3 = (-19, -10, -66, 19, 19, -42), (-16, -10, -88, 16, 14, -66), (-20, -10, -104, 20, 16, -86)
    for b in (B1, B2, B3):
        P.caja(*b)
        P.canto(b, "+x+y -x+y", 1, 4)
    P.canto(B3, "+y-z", 1, 4)
    # nariz: lomo claro, aletas y ventanas con brasa
    nb = (-13, 15, -102, 13, 19, -88)
    P.caja(*nb, JC)
    P.canto(nb, "+x+y -x+y +y-z", 1, 2)
    for s in (1, -1):
        x0, x1 = sorted((s * 18, s * 24))
        fl = (x0, -4, -102, x1, 9, -90)
        P.caja(*fl)
        P.canto(fl, ("+x" if s > 0 else "-x") + "+y " + ("+x" if s > 0 else "-x") + "-z", 1, 3)
        x0, x1 = sorted((s * 5, s * 13))
        x0, x1 = sorted((s * 6, s * 12))
        P.caja(x0, 5, -105, x1, 9, -101, None)
        P.caja(x0, 5, -101, x1, 9, -100, J, -8)
        P.caja(x0, 5, -101, x1, 6, -100, V)
        x0, x1 = sorted((s * 19, s * 25))
        P.caja(x0, -1, -98, x1, 7, -91, O)                        # raíz del bigote
    for za, zb, y, w in ((-85, -71, 14, 6), (-65, -54, 19, 7)):   # tejas del lomo del hocico
        P.caja(-w, y, za, w, y + 3, zb, JC)
        P.caja(-w + 2, y + 3, za + 3, w - 2, y + 5, zb, JC, 1)
    for s in (1, -1):
        # pómulo con párpado de oro
        x0, x1 = sorted((s * 18, s * 34))
        pm = (x0, -4, -45, x1, 8, -20)
        P.caja(*pm)
        P.canto(pm, "+y-z -y-z -y+z", 1, 3)
        x0, x1 = sorted((s * 19, s * 34))
        P.caja(x0, 7, -45, x1, 9, -24, O)
        # ojo en la esquina del cráneo
        x0, x1 = sorted((s * 19, s * 30))
        P.caja(x0, 9, -42, x1, 20, -40, None)
        xa, xb = sorted((s * 28, s * 30))
        P.caja(xa, 9, -42, xb, 20, -27, None)
        x0, x1 = sorted((s * 19, s * 28))
        P.caja(x0, 9, -40, x1, 20, -39, J, -7)
        xa, xb = sorted((s * 27, s * 28))
        P.caja(xa, 9, -40, xb, 20, -27, J, -7)
        x0, x1 = sorted((s * 20, s * 28))
        P.caja(x0, 10, -40, x1, 18, -39, V)
        P.caja(xa, 10, -40, xb, 18, -29, V)
        x0, x1 = sorted((s * 22, s * 24))
        P.caja(x0, 10, -40, x1, 18, -39, J, -9)                   # pupila rasgada
        # ceño en tres escalones: bajo junto a la nariz, alto afuera
        for (ca, cb, ya, yb, za, zb) in ((3, 14, 18, 25, -53, -38), (12, 24, 20, 29, -50, -34), (22, 36, 23, 34, -47, -24)):
            x0, x1 = sorted((s * ca, s * cb))
            P.caja(x0, ya, za, x1, yb, zb, J, -2)
        x0, x1 = sorted((s * 22, s * 36))
        P.caja(x0, 33, -46, x1, 36, -25, O)
        x0, x1 = sorted((s * 33, s * 37))
        P.caja(x0, 34, -30, x1, 40, -24, O)                       # remate levantado, como alero
        x0, x1 = sorted((s * 3, s * 14))
        P.caja(x0, 25, -52, x1, 27, -40, O)
    # frente: placa de oro con su gema
    P.caja(-10, 28, -45, 10, 31, -18, O)
    P.caja(-7, 26, -47, 7, 31, -45, O)
    c = P.car(-10, 28, -45, 10, 31, -18)
    M = c.hoja("arriba")
    rombo(M, 10, 13, 8, 3)
    c.grabar("arriba", M, V, sobre=(O,))
    P.caja(-3, 21, -48, 3, 29, -47, V)
    # dientes de arriba: colmillos largos adelante y a media boca
    for s in (1, -1):
        for k, z in enumerate(range(-84, -46, 8)):
            xs = 14 if z < -66 else 17
            largo = 10 if k == 2 else (4 if k % 2 else 6)
            x0, x1 = sorted((s * (xs - 4), s * xs))
            P.caja(x0, -10 - largo, z, x1, -10, z + 4, H)
        x0, x1 = sorted((s * 12, s * 18))
        P.caja(x0, -24, -101, x1, -10, -95, H)
        P.caja(x0 + 1, -29, -100, x1 - 1, -24, -96, H)
        x0, x1 = sorted((s * 2, s * 7))
        P.caja(x0, -16, -103, x1, -10, -99, H)
    # paladar y garganta: el fuego que se asoma
    P.caja(-14, -13, -40, 14, -12, -10, V)
    P.caja(-12, -11, -98, 12, -10, -44, J, -4)
    # cuernos de hueso (con su punta de venado) y anillo de oro
    for s in (1, -1):
        P.tubo([(s * 18, 22, 2), (s * 24, 46, 8), (s * 31, 62, 24), (s * 36, 72, 48), (s * 38, 78, 70)], [7.5, 6.5, 5.2, 3.8, 2], H, 3)
        P.tubo([(s * 24, 46, 8), (s * 29, 64, -8)], [4.5, 2], H, 3)
        P.tubo([(s * 31, 62, 24), (s * 44, 74, 30)], [3.6, 1.8], H, 3)
        x0, x1 = sorted((s * 9, s * 28))
        P.caja(x0, 26, -6, x1, 31, 12, O)
        # melena: abanico de cristales de jade detrás de la quijada
        P.cristal((s * 26, 16, 2), (s * 0.55, 0.3, 0.8), 46, 6.5)
        P.cristal((s * 28, 2, 4), (s * 0.72, 0.02, 0.7), 54, 7)
        P.cristal((s * 25, -10, 6), (s * 0.55, -0.4, 0.74), 40, 6)
        P.cristal((s * 11, 26, 6), (s * 0.18, 0.5, 0.85), 34, 5)
    P.cristal((0, 28, -10), (0, 0.8, 0.6), 26, 5)
    P.cristal((0, 28, 4), (0, 0.55, 0.84), 46, 6.5)
    # piel: labio, escamas, vetas, juntas
    for lado in ("der", "izq"):
        c = P.car(-30, -12, -42, 30, 28, 14)
        w, q = c.tam(lado)
        escamas(c, lado, 0, 16, w, q - 4, 9, 7, 4, hondo=(4, -8))
        vetas(c, lado, 3, 5, (8, 18))
        c = P.car(-20, -10, -104, 20, 20, -42)
        w, q = c.tam(lado)
        pinta(c, lado, rect(c.hoja(lado), 0, q - 5, w, 5), JC, hondo=(8, -8), sobre=(J,))
        c.junta(lado, [(0, q - 6), (w - 1, q - 6)], -2.5, 1.2)
        vetas(c, lado, 4, 7, (10, 22))
    c = P.car(-20, -10, -104, 20, 20, -42)
    vetas(c, "arriba", 4, 9, (10, 20))
    # ── fase 2: grietas encendidas, los ojos se vuelven llamas ──
    G = Lienzo(*L.m.shape, L.origen, semilla=7)
    r = np.random.default_rng(71)
    for lado, cj, n in (("der", (-30, -12, -104, 30, 28, 14), 5), ("izq", (-30, -12, -104, 30, 28, 14), 5), ("arriba", (-20, -10, -104, 20, 28, -10), 3)):
        c = P.car(*cj)
        w, q = c.tam(lado)
        Tm = c.hoja(lado)
        for k in range(n):
            rayo2(Tm, int(r.integers(10, w - 10)), int(r.integers(4, q - 14)), r.choice((-1, 1)), 1, int(r.integers(14, 28)), r, 3)
        c.brasa(lado, Tm, G, (V,), 5, sobre=(J,))
    a = P.lo
    def luz(x0, y0, z0, x1, y1, z1, mat):
        x0, x1 = sorted((x0, x1))
        G.m[x0 - a[0]:x1 - a[0], y0 - a[1]:y1 - a[1], z0 - a[2]:z1 - a[2]] = NUM[mat]
        G.cara[x0 - a[0]:x1 - a[0], y0 - a[1]:y1 - a[1], z0 - a[2]:z1 - a[2]] = -1
    for s in (1, -1):
        luz(s * 20, 10, -41, s * 28, 18, -40, VC)                 # el ojo entero arde
        luz(s * 28, 10, -40, s * 29, 18, -29, VC)
        luz(s * 30, 12, -34, s * 33, 20, -20, VC)                 # y suelta una llama hacia atrás
        luz(s * 31, 16, -22, s * 34, 25, -8, V)
        luz(s * 32, 21, -10, s * 34, 29, 4, V)
        luz(s * 32, 26, 2, s * 34, 32, 12, V)
        luz(s * 34, 12, -40, s * 39, 22, -30, VC)                 # y otra por fuera del pómulo, que se ve de frente
        luz(s * 36, 18, -32, s * 41, 30, -20, VC)
        luz(s * 38, 26, -22, s * 43, 37, -8, V)
        luz(s * 40, 33, -10, s * 44, 43, 6, V)
    return P, G


def mandibula():
    P = Parte((-32, -44, -104), (32, 12, 16), 33)
    L = P.L
    b = (-24, -12, -24, 24, 2, 8)
    P.caja(*b)
    P.canto(b, "+x-y -x-y -y+z", 1, 4)
    c = (-14, -14, -90, 14, -4, -12)
    C = P.caja(*c)
    P.canto(c, "+x-y -x-y", 1, 3)
    d = (-13, -16, -99, 13, -4, -86)
    P.caja(*d)
    P.canto(d, "+x-y -x-y -y-z", 1, 3)
    for s in (1, -1):
        for k, z in enumerate(range(-84, -44, 8)):
            x0, x1 = sorted((s * 10, s * 14))
            P.caja(x0, -4, z, x1, -4 + (3 if k % 2 else 5), z + 4, H)
        x0, x1 = sorted((s * 6, s * 11))
        P.caja(x0, -4, -97, x1, 5, -92, H)
        x0, x1 = sorted((s * 22, s * 25))
        P.caja(x0, -9, -12, x1, -1, -2, O)
    P.caja(-7, -5, -84, 7, -4, -16, V)                     # lengua de fuego
    P.tubo([(0, -16, -90), (0, -30, -78), (0, -40, -62)], [6, 4.5, 2], H, 3)      # barba de hueso
    for s in (1, -1):
        P.tubo([(s * 10, -15, -70), (s * 13, -26, -58), (s * 13, -32, -46)], [4, 3, 1.5], H, 3)
    Cb = P.car(-14, -16, -99, 14, -4, -12)
    w, q = Cb.tam("abajo")
    for v in range(4, q - 4, 12):
        pinta(Cb, "abajo", rect(Cb.hoja("abajo"), 5, v, w - 10, 9), JC, hondo=(2, -6))
    for lado in ("der", "izq"):
        w, q = C.tam(lado)
        C.junta(lado, [(0, 3), (w - 1, 3)], -2.5, 1.2)
        vetas(C, lado, 2, 3, (8, 16))
    return P


BIG1 = ((0, 0, 0), (12, 4, -7), (26, 11, -5), (38, 9, 6))                       # bigote, tramo 1: sale de la nariz hacia fuera y arriba
BIG2 = ((0, 0, 0), (9, -9, 14), (15, -24, 30), (9, -32, 48), (14, -28, 66))     # tramo 2: cae y se va hacia atrás en S


def bigote(tramo):
    if tramo == 1:
        P = Parte((-6, -8, -14), (48, 22, 16), 35)
        P.tubo(list(BIG1), [3.8, 3.6, 3.2, 3], O, 2)
        P.caja(-3, -4, -4, 4, 4, 4, O)
    else:
        P = Parte((-6, -42, -6), (28, 8, 80), 36)
        P.tubo(list(BIG2), [3, 2.8, 2.4, 2, 1.5], O, 2)
        P.cristal((14, -28, 64), (0.2, 0.25, 0.94), 12, 3.5, 2)
    return P


# ───────────── cola ─────────────
def cola(w, l, e, sem, maza=False):
    a = w // 2
    P = Parte((-a - 40, -a - 40, -e - 8), (a + 40, a + 44, l + e + (72 if maza else 8)), sem)
    L = P.L
    c = (-a, -a, -e, a, a, l + e)
    C = P.caja(*c)
    P.canto(c, "+x+y -x+y +x-y -x-y", 2, 4)
    z1 = l + e
    aro = (-a - 1, -a - 1, z1 - 5, a + 1, a + 1, z1)
    P.caja(*aro, O)
    P.canto(aro, "+x+y -x+y +x-y -x-y", 2, 4)
    P.caja(-a + 1, -a + 1, z1 - 5, a - 1, a - 1, z1 + 1, J, -3)
    P.canto((-a + 1, -a + 1, z1 - 5, a - 1, a - 1, z1 + 1), "+x+y -x+y +x-y -x-y", 2, 4)
    zc = (e + z1 - 5) / 2
    # alerito y espina
    x, y, z = P.xyz(1)
    ax = np.abs(x)
    alto = np.where(ax < a - 8, a + 4, np.where(ax < a - 1, a + 1, a + 4))
    si = np.broadcast_to((y < alto) & (y >= a) & (ax < a + 4) & (z >= zc - 9) & (z < zc + 9), L.m.shape)
    L.m[si], L.t[si] = NUM[J], -1.2
    oro = np.broadcast_to((ax >= a - 1) & (ax < a + 4) & (y >= a + 1) & (y < a + 6) & (z >= zc - 9) & (z < zc + 9), L.m.shape)
    L.m[oro], L.t[oro] = NUM[O], 0
    P.caja(-3, a, zc - 7, 3, a + 8, zc + 7, H)
    P.caja(-3, a + 8, zc - 7, 3, a + 13, zc + 2, H)
    P.caja(-3, a + 13, zc - 7, 3, a + 17, zc - 3, H)
    P.caja(-a + 8, -a - 2, e + 2, a - 8, -a, z1 - 7, JC)
    for lado in ("der", "izq"):
        wq, q = C.tam(lado)
        escamas(C, lado, 4, 8, wq - 4, q - 6, 10, 8, sem + (lado == "izq"), hondo=(2, -6))
        vetas(C, lado, 2, sem + 4, (10, 20))
    if maza:
        P.caja(-a - 4, -a - 4, z1 - 2, a + 4, a + 4, z1 + 8, O)
        P.canto((-a - 4, -a - 4, z1 - 2, a + 4, a + 4, z1 + 8), "+x+y -x+y +x-y -x-y", 2, 3)
        P.cristal((0, 0, z1 + 4), (0, 0, 1), 58, 11, 5)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            P.cristal((dx * 6, dy * 6, z1 + 8), (dx, dy, 0.85), 40, 7, 4)
        for dx, dy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            P.cristal((dx * 7, dy * 7, z1 + 8), (dx * 0.7, dy * 0.7, 1), 24, 5, 3)
    G = Lienzo(*L.m.shape, L.origen, semilla=sem)
    r = np.random.default_rng(sem + 60)
    for lado in ("der", "izq"):
        wq, q = C.tam(lado)
        Tm = C.hoja(lado)
        for k in range(2):
            rayo2(Tm, int(r.integers(e + 6, wq - e - 6)), int(r.integers(3, max(4, q - 22))), r.choice((-1, 1)), 1, int(r.integers(18, 30)), r)
        C.brasa(lado, Tm, G, (V,), 5, sobre=ROCA)
    return P, G


# ───────────── patas ─────────────
def dedos(P, piso, z0, centros, largo=16, ancho=13, alto=12, abre=4, garra=(18, 5.5)):
    """Dedos gordos con nudillo y garra de oro en gancho."""
    for c in centros:
        dx = np.sign(c) * abre if c else 0
        b = (c - ancho // 2 + dx // 2, piso, z0 - largo, c + ancho - ancho // 2 + dx // 2, piso + alto, z0 + 4)
        P.caja(*b)
        P.canto(b, "+x+y -x+y +y-z", 1, 3)
        P.caja(b[0] + 1, piso + alto, z0 - largo + 5, b[3] - 1, piso + alto + 2, z0 - largo + 12, J, 1)      # nudillo
        cx = (b[0] + b[3]) / 2
        P.tubo([(cx, piso + 7, z0 - largo + 3), (cx + dx * 0.4, piso + 7, z0 - largo - garra[0] * 0.5), (cx + dx * 0.7, piso + 2, z0 - largo - garra[0])], [garra[1], garra[1] * 0.75, 1.5], O, 3)


def hombro():
    P = Parte((-20, -60, -40), (48, 32, 40), 41)
    b = (-8, -54, -23, 28, 14, 25)
    C = P.caja(*b)
    P.canto(b, "+x+y +x-y +x+z +x-z", 2, 4)
    P.canto(b, "+y+z +y-z -y+z -y-z", 2, 4)
    # hombrera de alero: placa con el canto de oro levantado
    P.caja(-4, 9, -28, 33, 14, 30, J, -1.2)
    P.caja(29, 11, -28, 37, 15, 30, J, -1.2)
    P.caja(33, 13, -28, 38, 19, 30, O)
    for z in (-28, 25):
        P.caja(33, 17, z, 38, 23, z + 5, O)
    c = P.car(-4, 9, -28, 38, 19, 30)
    w, q = c.tam("arriba")
    for v in range(7, q, 8):
        c.junta("arriba", [(6, v), (w - 1, v)], -2.4, 1.2)
    pinta(c, "frente", rect(c.hoja("frente"), 0, 4, w - 8, 2), JC, hondo=(2, -4), sobre=(J,))
    pinta(c, "atras", rect(c.hoja("atras"), 8, 4, w - 8, 2), JC, hondo=(2, -4), sobre=(J,))
    # costado: tablero hundido con el rombo
    w, q = C.tam("der")
    C.hundir("der", rect(C.hoja("der"), 10, 20, w - 20, 30), 1)
    M = C.hoja("der")
    rombo(M, w // 2, 35, 11, 3), rect(M, w // 2 - 1, 34, 3, 3)
    C.grabar("der", M, V, sobre=(J,))
    escamas(C, "der", 6, 52, w - 6, q, 9, 7, 2, hondo=(2, -6))
    for lado in ("frente", "atras"):
        w, q = C.tam(lado)
        C.junta(lado, [(0, 30), (w - 1, 30)], -2.4, 1.2), C.junta(lado, [(w // 2, 30), (w // 2, q - 1)], -2.4, 1)
        vetas(C, lado, 3, 3 + (lado == "atras"), (8, 20))
    G = Lienzo(*P.L.m.shape, P.L.origen, semilla=6)
    r = np.random.default_rng(44)
    w, q = C.tam("der")
    Tm = C.hoja("der")
    for u, v, du in ((6, 4, 1), (w - 8, 8, -1), (8, 50, 1), (w - 10, 46, -1)):
        rayo2(Tm, u, v, du, 1, int(r.integers(16, 26)), r)
    Tm &= ~rect(C.hoja("der"), 8, 18, w - 16, 34)             # no tapan el rombo
    C.brasa("der", Tm, G, (V,), 5, sobre=ROCA)
    w, q = C.tam("frente")
    Tm = C.hoja("frente")
    for u, v, du in ((8, 22, 1), (w - 10, 34, -1)):
        rayo2(Tm, u, v, du, 1, int(r.integers(20, 30)), r)
    C.brasa("frente", Tm, G, (V,), 6, sobre=ROCA)
    return P, G


def antebrazo():
    P = Parte((-24, -60, -28), (24, 20, 40), 42)
    b = (-15, -54, -16, 15, 10, 16)
    C = P.caja(*b)
    P.canto(b, "+x+z +x-z -x+z -x-z", 2, 4)
    P.canto(b, "+y+z +y-z +x+y -x+y", 1, 4)
    br = (-16, -50, -17, 16, -37, 17)           # brazal de oro con remaches
    P.caja(*br, O)
    P.canto(br, "+x+z +x-z -x+z -x-z", 2, 4)
    cb = P.car(*br)
    for lado in ("frente", "der", "izq", "atras"):
        w, q = cb.tam(lado)
        cb.tono(lado, rect(cb.hoja(lado), 0, 2, w, 1), -2.5), cb.tono(lado, rect(cb.hoja(lado), 0, q - 3, w, 1), -2.5)
        for u in range(5, w - 3, 7):
            cb.tono(lado, rect(cb.hoja(lado), u, 5, 2, 2), 2)
    P.tubo([(0, 2, 12), (0, 8, 24), (0, 16, 32)], [5.5, 4, 1.5], H, 3)      # espolón del codo
    for lado in ("frente", "der", "izq", "atras"):
        w, q = C.tam(lado)
        escamas(C, lado, 2, 4, w - 2, 24, 9, 7, 3, hondo=(2, -6))
        vetas(C, lado, 2, 6, (8, 16))
    return P


def garra(sem=43):
    """Mano delantera: palma ancha, tres dedos y el espolón."""
    P = Parte((-40, -20, -76), (40, 12, 28), sem)
    b = (-21, -16, -28, 21, 3, 18)
    C = P.caja(*b)
    P.canto(b, "+x+y -x+y +y+z", 2, 4)
    dedos(P, -16, -28, (-15, 0, 15), 16, 13, 12)
    P.tubo([(-19, -9, 6), (-28, -10, 2), (-33, -14, -6)], [5, 4, 1.5], O, 3)
    P.caja(-18, 3, -22, 18, 5, 10, O)
    c = P.car(-18, 3, -22, 18, 5, 10)
    w, q = c.tam("arriba")
    c.tono("arriba", marco(c.hoja("arriba"), 2, 2, w - 4, q - 4, 1), -2.5)
    for lado in ("der", "izq", "atras"):
        vetas(C, lado, 2, 5, (6, 12))
    return P


def muslo():
    P = Parte((-16, -56, -44), (40, 40, 48), 51)
    b = (-6, -44, -30, 28, 26, 34)
    C = P.caja(*b)
    P.canto(b, "+x+y +x-y +x+z +x-z", 2, 4)
    P.canto(b, "+y+z +y-z -y+z -y-z", 3, 5)
    w, q = C.tam("der")     # 64 × 70
    vv, uu = np.mgrid[0:q, 0:w]
    cu, cv = w // 2 - 1, 30
    disco = (np.abs(uu - cu) + np.abs(vv - cv) <= 30) & (np.abs(uu - cu) <= 22) & (np.abs(vv - cv) <= 22)
    aro = disco & ~((np.abs(uu - cu) + np.abs(vv - cv) <= 26) & (np.abs(uu - cu) <= 19) & (np.abs(vv - cv) <= 19))
    C.hundir("der", disco & ~aro, 1)
    i, _ = C.donde("der", aro, 0)
    P.L.m[i], P.L.t[i] = NUM[O], 0
    n = nube(21, 3, 0)
    C.grabar("der", pegar(C.hoja("der"), n, cu - 10, cv - 10), V, sobre=(J,))
    escamas(C, "der", 4, 54, w - 4, q - 2, 10, 8, 6, hondo=(2, -6))
    for lado in ("frente", "atras"):
        wq, qq = C.tam(lado)
        C.junta(lado, [(0, 34), (wq - 1, 34)], -2.4, 1.2)
        vetas(C, lado, 3, 8, (8, 20))
    G = Lienzo(*P.L.m.shape, P.L.origen, semilla=5)
    r = np.random.default_rng(55)
    Tm = C.hoja("der")
    for u, v, du in ((6, 2, 1), (w - 8, 4, -1), (6, 46, 1), (w - 10, 44, -1), (w // 2, 52, 1)):
        rayo2(Tm, u, v, du, 1, int(r.integers(14, 24)), r)
    gordo = (np.abs(uu - cu) + np.abs(vv - cv) <= 33) & (np.abs(uu - cu) <= 25) & (np.abs(vv - cv) <= 25)
    C.brasa("der", Tm & ~gordo, G, (V,), 5, sobre=ROCA)
    return P, G


def pierna():
    P = Parte((-20, -56, -24), (20, 24, 40), 52)
    b = (-12, -46, -12, 12, 4, 12)
    C = P.caja(*b)
    P.canto(b, "+x+z +x-z -x+z -x-z", 2, 3)
    k = (-14, -10, -15, 14, 12, 15)             # rodilla
    P.caja(*k)
    P.canto(k, "+x+z +x-z -x+z -x-z +y+z +y-z -y+z -y-z", 2, 4)
    P.caja(-13, -44, -13, 13, -36, 13, O)
    P.canto((-13, -44, -13, 13, -36, 13), "+x+z +x-z -x+z -x-z", 2, 3)
    P.tubo([(0, -40, 10), (0, -36, 22), (0, -28, 30)], [5, 3.6, 1.5], H, 3)   # espolón del corvejón
    for lado in ("frente", "der", "izq", "atras"):
        w, q = C.tam(lado)
        escamas(C, lado, 2, 16, w - 2, 40, 8, 7, 3, hondo=(2, -6))
    return P


def pata(alto=34):
    """Pie trasero: caña que baja del corvejón y garra en el piso."""
    P = Parte((-40, -alto - 4, -80), (40, 16, 28), 53)
    c = (-10, -alto + 8, -10, 10, 8, 12)
    C = P.caja(*c)
    P.canto(c, "+x+z +x-z -x+z -x-z", 2, 3)
    b = (-20, -alto, -34, 20, -alto + 16, 16)
    P.caja(*b)
    P.canto(b, "+x+y -x+y +y+z", 2, 4)
    dedos(P, -alto, -34, (-14, 0, 14), 16, 12, 11)
    P.tubo([(0, -alto + 8, 14), (0, -alto + 8, 22), (0, -alto + 2, 30)], [5, 4, 1.5], O, 3)
    for lado in ("der", "izq", "atras", "frente"):
        vetas(C, lado, 2, 5, (6, 12))
    return P


# ───────────── alas ─────────────
ARCO = ((0, 0), (16, 66), (54, 124), (116, 150), (164, 134), (190, 94))     # la viga del ala, vista de frente (x hacia afuera, y arriba)
EST = ((20, 50, -10, 0), (58, 86, 4, 1), (90, 114, 32, 2), (120, 146, 54, 3), (152, 178, 76, 4))   # estandartes: x0, x1, hasta dónde cuelga, dibujo
PLUMA = ((8, -46), (54, -34), (116, 4), (164, 40), (200, 66))                # hasta dónde bajan las plumas de energía de la fase 2


def viga(x):
    """Altura del centro de la viga en cada x."""
    xs, ys = [p[0] for p in ARCO], [p[1] for p in ARCO]
    return np.interp(x, xs, ys)


def estandarte(P, o, x0, x1, ybajo, k, sem):
    """Tela vieja que cuelga de la viga: ribete y símbolo de oro, hoyos y el borde de abajo hecho jirones. Es la pieza 2 del lienzo."""
    L = P.L
    r = np.random.default_rng(sem)
    w = x1 - x0
    xs = np.arange(x0, x1)
    arriba = np.floor(viga(xs + 0.5)).astype(int)
    fleco = np.repeat(r.integers(0, 9, w // 3 + 1), 3)[:w] + np.repeat(r.integers(0, 2, w // 6 + 1) * r.integers(4, 14, w // 6 + 1), 6)[:w]
    fleco[:2] = np.minimum(fleco[:2], 3)
    ymin = ybajo
    alto = int(arriba.max() - ymin) + 1
    M = np.zeros((w, alto), bool)                     # [x][y desde ymin]
    for i in range(w):
        M[i, fleco[i]:arriba[i] - ymin + 1] = True
    for _ in range(3):                                # hoyos
        a, b = int(r.integers(3, w - 6)), int(r.integers(8, max(9, alto * 0.5)))
        M[a:a + int(r.integers(2, 5)), b:b + int(r.integers(3, 8))] = False
    mat = np.full((w, alto), NUM[T], np.uint8)
    tono = np.zeros((w, alto), np.float32)
    yy = np.arange(alto)[None, :]
    tono += -1.6 * np.clip(1 - yy / 26, 0, 1)         # mugre abajo
    tono += np.repeat(r.integers(-1, 2, (w // 4 + 1, 1)), 4, 0)[:w] * 0.5     # pliegues
    mat[2:3, :], mat[w - 3:w - 2, :] = NUM[O], NUM[O]         # ribetes
    tope = int(arriba.min() - ymin)
    D = [perla_dibujo(8, 3), espiral(hoja(15, 15), 0, 0, 15, 3), dibujo("garra"), cuadros(hoja(15, 15), 0, 0, 15, 3), dibujo("colmillos")][k]
    if D.shape[1] > w - 6:
        D = D[:, (D.shape[1] - (w - 6)) // 2:][:, :w - 6]
    dh, dw = D.shape
    u0, v0 = (w - dw) // 2, tope - 13 - dh
    if v0 > 6:
        mat[u0:u0 + dw, v0:v0 + dh][D[::-1].T] = NUM[O]
    for v in (tope - 7, v0 - 7):                      # franjas
        if v > 4:
            mat[3:w - 3, v:v + 2] = NUM[O]
    if v0 - 24 > 8:
        m2 = perla_dibujo(5, 2)
        mat[(w - 11) // 2:(w - 11) // 2 + 11, v0 - 23:v0 - 12][m2.T] = NUM[O]
    a = P.lo
    ix, iy = x0 - o[0] - a[0], ymin - o[1] - a[1]
    for z in (-1, 0):
        zz = z - a[2]
        blo_m, blo_t, blo_p = L.m[ix:ix + w, iy:iy + alto, zz], L.t[ix:ix + w, iy:iy + alto, zz], L.p[ix:ix + w, iy:iy + alto, zz]
        libre = M & (blo_m == AIRE)
        blo_m[libre] = mat[libre]
        blo_t[libre] = np.where(mat[libre] == NUM[T], tono[libre], -0.5)
        blo_p[libre] = 2


def plumas(P, G, o, xa, xb, sem):
    """Membrana de la fase 2: plumas de energía que cuelgan de la viga, más largas que los estandartes. Cada pluma lleva el cañón claro,
    barbas con muescas y cuadritos que se le desprenden de la punta. Son dos hojas sin canto (una mira al frente y otra atrás): pocos triángulos."""
    r = np.random.default_rng(sem)
    a = P.lo
    if G.cara is None:
        G.cara = np.full(G.m.shape, -1, np.int8)
    zf, za = int(-1 - a[2]), int(0 - a[2])

    def pon(x, y, mat):
        ix, iy = int(x - o[0] - a[0]), int(y - o[1] - a[1])
        if 0 <= ix < G.m.shape[0] and 0 <= iy < G.m.shape[1]:
            G.m[ix, iy, zf], G.m[ix, iy, za] = NUM[mat], NUM[mat]
            G.cara[ix, iy, zf], G.cara[ix, iy, za] = 5, 4

    W, HUECO = 11, 3
    punta = (0, 2, 5, 9, 14, 20)
    k, x = 0, xa
    while x + W <= xb + 4:
        xc = x + W // 2
        bajo = int(np.interp(xc, [p[0] for p in PLUMA], [p[1] for p in PLUMA])) + (10 if k % 2 else 0) + int(r.integers(-3, 4))
        for i in range(-HUECO, W):
            xi = x + i
            top = int(np.floor(viga(xi + 0.5)))
            if i < 0:                                       # entre pluma y pluma sólo hay membrana pegada a la viga
                for y in range(top - 18, top + 1):
                    pon(xi, y, V)
                continue
            c = abs(i - W // 2)
            b = bajo + punta[c]
            for y in range(b, top + 1):
                if c >= 3 and (top - y) % 13 in (11, 12) and y > b + 3 and y < top - 18:     # muescas de las barbas
                    continue
                pon(xi, y, VC if (c <= 1 and y < top - 10) else V)
        for dx, dy, t, mat in ((-1, -8, 3, VC), (3, -15, 2, V), (-4, -19, 2, VC), (0, -26, 2, V)):      # se deshace en cuadritos
            if r.random() < 0.8:
                for u in range(t):
                    for v in range(t):
                        pon(xc + dx + u, bajo + dy + v, mat)
        x += W + HUECO
        k += 1


def ala(k):
    """Un tramo del ala (1 = del hombro al codo, 2 = antebrazo, 3 = mano). o = su articulación dentro del arco.
    Regresa el lienzo (pieza 1 = viga, pieza 2 = estandartes) y el lienzo de las plumas de energía."""
    o = ARCO[(0, 2, 3)[k - 1]]
    tr = (ARCO[0:3], ARCO[2:4], ARCO[3:6])[k - 1]
    rad = ((9, 9, 8), (8, 7.5), (7.5, 6, 3.5))[k - 1]
    xs = [p[0] - o[0] for p in tr]
    ests = [e for e in EST if (0, 1, 1, 2, 2)[e[3]] == k - 1]
    rango = ((10, 54), (54, 116), (116, 202))[k - 1]
    ylo = min([e[2] for e in ests] + [min(p[1] for p in tr)] + [p[1] for p in PLUMA if rango[0] - 50 <= p[0] <= rango[1]]) - o[1] - 16
    yhi = max(p[1] for p in tr) - o[1] + 30
    P = Parte((min(xs) - 16, ylo, -12), (max(xs) + 22, yhi, 12), 60 + k)
    P.tubo([(p[0] - o[0], p[1] - o[1], 0) for p in tr], list(rad), J, 6)
    if k == 1:
        b = (-12, -9, -10, 12, 13, 10)
        P.caja(*b)
        P.canto(b, "+x+y -x+y +x+z +x-z -x+z -x-z", 1, 3)
        P.caja(-13, 11, -11, 13, 16, 11, O)
    if k == 2:
        P.caja(-10, -10, -10, 10, 10, 10, O)                                  # codo
        P.tubo([(0, 6, 0), (-7, 24, 0), (-5, 36, 0)], [5.5, 4, 1.5], H, 3)
    if k == 3:
        P.caja(-9, -9, -9, 9, 9, 9, O)                                       # muñeca
        P.tubo([(0, 6, 0), (5, 22, 0), (12, 32, 0)], [5.5, 4, 1.5], H, 3)
        P.tubo([(74, -56, 0), (79, -70, 0), (74, -86, 0)], [5.5, 4.5, 1.5], H, 3)   # uña de la punta
        P.caja(40, -22, -8, 56, -8, 8, O)                                     # nudillo de oro
    for x0, x1, yb, kk in ests:
        estandarte(P, o, x0, x1, yb, kk, 70 + kk)
    G = Lienzo(*P.L.m.shape, P.L.origen, semilla=90 + k)
    plumas(P, G, o, rango[0], rango[1], 90 + k)
    return P, G


# ───────────── fase 2: cristales del lomo y la perla ─────────────
def cristales(lo, hi, lista, sem):
    """Racimo de cristales violeta que revienta el lomo. lista: (base, dirección, largo, grueso)."""
    P = Parte(lo, hi, sem)
    for base, d, largo, g in lista:
        n = max(3, int(largo // 9))
        P.cristal(base, d, largo, g, n, CR, luz=VC, tonos=(-1.5, 2.5), luces=2 if n >= 5 else 1)
    return P


def perla():
    """La perla del dragón: bola de nácar con una voluta de luz en cada cara."""
    P = Parte((-18, -18, -18), (18, 18, 18), 95)
    P.L.bola(18, 18, 18, 13.5, mat="perla", paso=3)
    C = P.todo()
    for lado in ("frente", "atras", "der", "izq", "arriba", "abajo"):
        w, q = C.tam(lado)
        M = pegar(C.hoja(lado), espiral(hoja(11, 11), 0, 0, 11, 2), (w - 11) // 2, (q - 11) // 2)
        C.grabar(lado, M, VC, sobre=("perla",))
    return P


def aro_perla():
    """Cuatro escuadras de luz y cuatro cuadritos que giran alrededor de la perla en la fase 2."""
    n, l, g = 72, 18, 4
    G = Lienzo(n, n, 8, (-n // 2, -n // 2, -4), 96)
    for sx in (0, 1):
        for sy in (0, 1):
            x0, y0 = (4 if not sx else n - 4 - l), (4 if not sy else n - 4 - l)
            G.m[x0:x0 + l, (y0 if not sy else y0 + l - g):(y0 + g if not sy else y0 + l), 3:5] = NUM[VC]
            G.m[(x0 if not sx else x0 + l - g):(x0 + g if not sx else x0 + l), y0:y0 + l, 3:5] = NUM[VC]
    for cx, cy in ((n // 2, 3), (n // 2, n - 3), (3, n // 2), (n - 3, n // 2)):
        G.m[cx - 3:cx + 3, cy - 3:cy + 3, 3:5] = NUM[VC]
    y, x = np.mgrid[0:n, 0:n]
    d = np.abs(x - n / 2 + 0.5) + np.abs(y - n / 2 + 0.5)
    G.m[:, :, 3:5][((d >= 21) & (d < 24) & (np.minimum(np.abs(x - n / 2 + 0.5), np.abs(y - n / 2 + 0.5)) > 4)).T] = NUM[VC]      # rombo abierto en las puntas
    return G


CRISTAL_LOMO = (((0, 124, -40), (0, 1, 0.22), 84, 11), ((-17, 124, -30), (-0.3, 1, 0.2), 46, 7), ((17, 124, -32), (0.3, 1, 0.25), 52, 7.5), ((0, 124, -14), (0, 1, 0.3), 50, 8),
                ((0, 120, 14), (0, 1, 0.28), 124, 14), ((-18, 120, 26), (-0.32, 1, 0.3), 56, 8), ((18, 120, 22), (0.32, 1, 0.3), 64, 8.5), ((0, 118, 38), (0, 1, 0.55), 50, 8),
                ((-37, 122, -50), (-0.55, 1, -0.25), 52, 7.5), ((37, 122, -48), (0.55, 1, -0.2), 58, 8), ((-41, 118, -36), (-0.8, 1, 0.1), 32, 5.5), ((42, 118, -34), (0.8, 1, 0.15), 36, 6))
CRISTAL_CADERA = (((0, 118, 42), (0, 1, 0.3), 60, 9), ((-16, 118, 58), (-0.4, 1, 0.3), 42, 7), ((16, 118, 62), (0.4, 1, 0.35), 46, 7.5), ((0, 118, 74), (0, 1, 0.38), 84, 12),
                  ((0, 116, 98), (0, 1, 0.6), 46, 7.5), ((-13, 116, 92), (-0.4, 1, 0.4), 30, 5), ((13, 116, 94), (0.4, 1, 0.4), 32, 5.5))


# ───────────── armado ─────────────
# Postura de reposo: agazapado atrás y alzado adelante, como león guardián que se despereza.
BAJA = -8                                     # la cadera va baja: las patas de atrás quedan dobladas
CADERA_GIRO = 5                               # la cadera cae hacia la cola
INCLINA = 15                                  # el pecho va alzado: hombros más altos que la cadera
CUELLO = ((38, 50), (100, 46), (78, 42), (24, 38))          # (cabeceo, grueso) de cada tramo: sale al frente, se echa atrás y vuelve al frente (S)
CABEZA_GIRO = -20
COLA = ((-16, 22, 50, 34), (-40, 12, 44, 32), (-30, -6, 38, 30), (6, -26, 32, 28), (38, -44, 26, 26))   # (guiñada, cabeceo, grueso, largo): serpentea y levanta la maza
ALA_GIRO = ((-4, -12, 0), (-4, -24, 0), (-4, -38, 0))
HOMBRO = (50, 90, -40)                        # articulación del hombro derecho, en medidas del pecho
HUESO1, HUESO2 = (10, -50, 2), (0, -52, 0)    # del hombro al codo y del codo a la muñeca
MANO = dict(I=-26, D=9)                       # cuánto se adelanta (−) o atrasa cada mano respecto a su hombro
MUSLO = (38, 92, 66)
HUESO3, HUESO4 = (14, -30, -20), (0, -40, 0)  # de la cadera a la rodilla y de la rodilla al corvejón
ANCA = dict(I=4, D=30)                        # cabeceo de cada muslo: la izquierda estirada atrás, la derecha recogida


def dos_huesos(a, v1, v2, meta, codo=1):
    """Cabeceos (grados) de dos huesos encadenados para que a + R1·v1 + R2·v2 caiga en meta = (y, z). codo: +1 el codo sale hacia atrás."""
    mejor = None
    for t1 in np.arange(-75, 75.01, 0.25):
        b = np.array(a, float) + matriz((t1, 0, 0)) @ np.array(v1, float)
        dy, dz = meta[0] - b[1], meta[1] - b[2]
        if codo * (b[2] - (a[2] + (meta[1] - a[2]) * (a[1] - b[1]) / max(1e-6, a[1] - meta[0]))) < 0:
            continue
        err = abs(np.hypot(dy, dz) - abs(v2[1]))
        if mejor is None or err < mejor[0]:
            mejor = (err, float(t1), float(np.degrees(np.arctan2(-dz, -dy))))
    if mejor[0] > 1:
        print("   ¡ojo! la pata no alcanza por", round(mejor[0], 1))
    return mejor[1], mejor[2]


def hacer(carpeta, solo=()):
    M = Modelo("JefeDragon", E)
    v3 = lambda *p: np.array(p, float)

    def pon(nombre, padre, art, P, R=None, espejo=False, num=1, local=True, centro=None, mueve=(0, 0, 0), **extra):
        """local: el lienzo está dibujado alrededor de su articulación. centro: el lienzo está en medidas del modelo y todo él gira R alrededor de `centro` y luego se corre `mueve`."""
        if solo and not any(nombre.startswith(s) for s in solo):
            return
        g = euler(R) if R is not None else (0, 0, 0)
        if espejo:
            g = (g[0], -g[1], -g[2])
        art = np.array([float(v) for v in art])
        en = art if local else (0, 0, 0)
        if centro is not None:
            c = v3(*centro)
            en = art - c + R.T @ (c - art) + R.T @ v3(*mueve)
        M.pieza(nombre, padre, tuple(art), P.L if isinstance(P, Parte) else P, num, espejo, tuple(float(v) for v in en), g, **extra)

    Rc, Rr, Rp = matriz((CADERA_GIRO, 0, 0)), matriz((INCLINA - CADERA_GIRO, 0, 0)), matriz((INCLINA, 0, 0))
    tc = lambda *p: v3(*CAD) + Rc @ (v3(*p) - v3(*CAD)) + v3(0, BAJA, 0)          # dónde queda un punto de la cadera
    tp = lambda *p: tc(*(v3(*PEC) + Rr @ (v3(*p) - v3(*PEC))))                    # dónde queda un punto del pecho, ya alzado
    CA = dict(R=Rc, centro=CAD, mueve=(0, BAJA, 0))
    PE = dict(R=Rp, centro=PEC, mueve=tc(*PEC) - v3(*PEC))
    Pc, Gc = cadera()
    pon("Cadera", "", tc(*CAD), Pc, **CA)
    pon("TejaCadera", "Cadera", tc(0, 124, 68), Pc, num=2, fase=1, **CA)
    pon("GrietaCadera", "Cadera", tc(*CAD), Gc, fase=2, **CA)
    Pp, Gp = pecho()
    pon("Pecho", "Cadera", tc(*PEC), Pp, **PE)
    pon("PlacaPecho", "Pecho", tp(0, 92, -70), Pp, num=2, fase=1, **PE)
    pon("TejaHombros", "Pecho", tp(0, 132, -26), Pp, num=3, fase=1, **PE)
    pon("TejaLomo", "Pecho", tp(0, 128, 22), Pp, num=4, fase=1, **PE)
    pon("GrietaPecho", "Pecho", tc(*PEC), Gp, fase=2, **PE)
    pon("CristalLomo", "Pecho", tp(0, 126, -4), cristales((-80, 108, -76), (80, 252, 80), CRISTAL_LOMO, 97), fase=2, **PE)
    pon("CristalCadera", "Cadera", tc(0, 120, 70), cristales((-44, 104, 28), (44, 212, 140), CRISTAL_CADERA, 98), fase=2, **CA)
    pon("Perla", "Pecho", tp(*PERLA), perla(), Rp)
    pon("AroPerla", "Perla", tp(*PERLA), aro_perla(), Rp, fase=2)
    # cuello y cabeza
    j, padre = tp(*CUE), "Pecho"
    for k, (p, w) in enumerate(CUELLO):
        R = matriz((p, 0, 0))
        Pk, Gk = cuello(w, LCUE, 13, 20 + k, melena=k >= 2, alerito=k < 2)
        pon(f"Cuello{k + 1}", padre, j, Pk, R)
        pon(f"GrietaCuello{k + 1}", f"Cuello{k + 1}", j, Gk, R, fase=2)
        j = j + R @ v3(0, 0, -LCUE)
        padre = f"Cuello{k + 1}"
    Rh = matriz((CABEZA_GIRO, 0, 0))
    Ph, Gh = cabeza()
    pon("Cabeza", padre, j, Ph, Rh)
    pon("GrietaCabeza", "Cabeza", j, Gh, Rh, fase=2)
    pon("Mandibula", "Cabeza", j + Rh @ v3(0, -8, -4), mandibula(), matriz((CABEZA_GIRO - 11, 0, 0)))
    B1, B2 = bigote(1), bigote(2)
    for q, s in (("D", 1), ("I", -1)):
        a = j + Rh @ v3(s * 23, 3, -95)
        pon(f"Bigote{q}1", "Cabeza", a, B1, Rh, espejo=s < 0)
        pon(f"Bigote{q}2", f"Bigote{q}1", a + Rh @ (v3(*BIG1[-1]) * (s, 1, 1)), B2, Rh, espejo=s < 0)
    print("cabeza: articulación en", [round(float(v) / E, 1) for v in j], "studs")
    # cola
    j, padre = tc(*COL), "Cadera"
    for k, (yaw, pit, w, l) in enumerate(COLA):
        R = matriz((pit, yaw, 0))
        Pk, Gk = cola(w, l, 12, 80 + k, maza=k == 4)
        pon(f"Cola{k + 1}", padre, j, Pk, R)
        if k < 2:
            pon(f"GrietaCola{k + 1}", f"Cola{k + 1}", j, Gk, R, fase=2)
        j = j + R @ v3(0, 0, l)
        padre = f"Cola{k + 1}"
    # patas y alas
    (Ho, Gh2), An, Ga, (Mu, Gm), Pi, Pa = hombro(), antebrazo(), garra(), muslo(), pierna(), pata()
    alas = [ala(1), ala(2), ala(3)]
    for q, s in (("D", 1), ("I", -1)):
        e = s < 0
        X = np.array((s, 1, 1.0))
        # mano: el hombro y el antebrazo se acomodan solos para que la garra pise donde se le pide
        a = tp(*HOMBRO)
        t1, t2 = dos_huesos(a, HUESO1, HUESO2, (14, a[2] + MANO[q]), 1)
        R1, R2 = matriz((t1, 0, 0)), matriz((t2, 0, 0))
        pon("Hombro" + q, "Pecho", a * X, Ho, R1, e)
        pon("GrietaHombro" + q, "Hombro" + q, a * X, Gh2, R1, e, fase=2)
        b = a + R1 @ v3(*HUESO1)
        pon("Antebrazo" + q, "Hombro" + q, b * X, An, R2, e)
        c = b + R2 @ v3(*HUESO2)
        pon("Garra" + q, "Antebrazo" + q, (c[0] * s, 16, c[2] - 2), Ga, matriz((0, -7, 0)), e)
        # pata: el muslo se inclina lo que diga ANCA y la pierna baja hasta que el corvejón queda a su altura
        a = tc(*MUSLO)
        R3 = matriz((ANCA[q], 0, 0))
        b = a + R3 @ v3(*HUESO3)
        t4 = -float(np.degrees(np.arccos(np.clip((b[1] - 32) / -HUESO4[1], -1, 1))))
        R4 = matriz((t4, 0, 0))
        pon("Muslo" + q, "Cadera", a * X, Mu, R3, e)
        pon("GrietaMuslo" + q, "Muslo" + q, a * X, Gm, R3, e, fase=2)
        pon("Pierna" + q, "Muslo" + q, b * X, Pi, R4, e)
        c = b + R4 @ v3(*HUESO4)
        pon("Pata" + q, "Pierna" + q, (c[0] * s, 34, c[2]), Pa, matriz((0, -9, 0)), e)
        print(f"   pata {q}: hombro {t1:.0f}°, antebrazo {t2:.0f}°, muslo {ANCA[q]}°, pierna {t4:.0f}°")
        r = tp(*ALA)
        for k, (P, G) in enumerate(alas):
            Ra = matriz(ALA_GIRO[k])
            o = ARCO[(0, 2, 3)[k]]
            pon(f"Ala{q}{k + 1}", "Pecho" if k == 0 else f"Ala{q}{k}", r * X, P, Ra, e)
            pon(f"Estandarte{q}{k + 1}", f"Ala{q}{k + 1}", r * X, P, Ra, e, num=2, fase=1)
            pon(f"AlaLuz{q}{k + 1}", f"Ala{q}{k + 1}", r * X, G, Ra, e, fase=2)
            if k < 2:
                o2 = ARCO[(0, 2, 3)[k + 1]]
                r = r + Ra @ v3(o2[0] - o[0], o2[1] - o[1], 0)
    f = M.exportar(carpeta)
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in f["piezas"]) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in f["piezas"]) for i in range(3)]
    print("mide (studs):", [round(b - a, 1) for a, b in zip(lo, hi)], " de", [round(v, 1) for v in lo], "a", [round(v, 1) for v in hi])
    print("mallas:", len(f["piezas"]), " triángulos:", sum(z["triangulos"] for z in f["piezas"]))
    for z in sorted(f["piezas"], key=lambda z: -z["triangulos"])[:10]:
        print(f"   {z['nombre']:16s} {z['triangulos']}")
    return f


# ───────────── piso del patio (sólo para la foto de ataque) ─────────────
def losa(sem, signo=None):
    """Losa de 16×16 studs del patio del templo: pizarra verdosa en piezas de varios tamaños; algunas llevan una nube de jade incrustada con filete de oro."""
    n, h = 128, 8
    L = Lienzo(n, h + 4, n, (-n / 2, -h, -n / 2), semilla=sem)
    C = L.caja(0, 0, 0, n, h, n, "pizarra")
    r = np.random.default_rng(sem)
    f = "arriba"
    ocupado = np.zeros((4, 4), bool)
    for j in range(4):
        for i in range(4):
            if ocupado[j, i]:
                continue
            w = 2 if i < 3 and not ocupado[j, i + 1] and r.random() < 0.55 else 1
            q = 2 if j < 3 and not ocupado[j + 1, i:i + w].any() and r.random() < 0.5 else 1
            ocupado[j:j + q, i:i + w] = True
            C.tono(f, rect(C.hoja(f), i * 32, j * 32, w * 32, q * 32), r.uniform(-1.2, 0.8))
            C.tono(f, rect(C.hoja(f), i * 32, j * 32, w * 32, 1) | rect(C.hoja(f), i * 32, j * 32, 1, q * 32), 1.3)
            C.tono(f, rect(C.hoja(f), i * 32, (j + q) * 32 - 1, w * 32, 1) | rect(C.hoja(f), (i + w) * 32 - 1, j * 32, 1, q * 32), -4)
    if signo is not None:
        u0, v0 = (n - signo.shape[1]) // 2, (n - signo.shape[0]) // 2
        pinta(C, f, marco(C.hoja(f), u0 - 8, v0 - 8, signo.shape[1] + 16, signo.shape[0] + 16, 2), O, hondo=(1, -3), tono=-3)
        pinta(C, f, pegar(C.hoja(f), signo, u0, v0), J, hondo=(1, -3), tono=1)
    for k in range(3):
        C.grieta(f, int(r.integers(10, 118)), int(r.integers(10, 118)), float(r.uniform(-1, 1)), float(r.uniform(-1, 1)), 30, sem + k)
    return L


def patio(carpeta):
    for nombre, L in (("JefeDragonLosaA", losa(401)), ("JefeDragonLosaB", losa(402)), ("JefeDragonLosaC", losa(403, nube(33, 4, 0)))):
        m = Modelo(nombre, E)
        m.pieza(nombre, "", (0, 0, 0), L)
        m.exportar(carpeta)


if __name__ == "__main__":
    carpeta = sys.argv[1] if len(sys.argv) > 1 else "sal"
    hacer(carpeta, tuple(sys.argv[2:]))
    if len(sys.argv) <= 2:
        patio(carpeta)
