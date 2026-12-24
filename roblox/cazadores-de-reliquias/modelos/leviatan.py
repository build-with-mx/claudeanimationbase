"""El Leviatán del Abismo: serpiente marina colosal que sale de un pozo. La cabeza se alza a unos 26 studs.
Cabeza acorazada como proa de barco, con seis ojos, gola de placas, cuernos de coral y dos aletas como velas rotas; quijada en
dos mitades y hocico en otras dos (en la fase 2 se abren las cuatro); cuello en S de cinco tramos, dos arcos del cuerpo a los
lados (con un ancla y un mástil encajados) y cola con aleta. Las placas de bronce (máscara, peto, collar, silla) se caen en la
fase 2, cuando se encienden las espinas violetas del lomo, el ojo sellado de la frente y salen cuatro tentáculos de coral.
Uso: leviatan.py [carpeta]"""
import sys
import numpy as np
from taller import *

E = 8  # cubitos por stud

# ───────────── materiales: escama azul petróleo, panza hueso‑verdosa, bronce antiguo, coral rojo; luz celeste y violeta ─────────────
material("escama", Material(["#040A10", "#07141D", "#0B212E", "#103041", "#164256", "#1D566C", "#286D83", "#3A889B", "#58A6B4", "#86C6CE", "#BFE6E6"], 4, 0.0, 0.7, 0.6, 1.0))
material("panza", Material(["#2F3322", "#4C5236", "#6C7350", "#8D946C", "#ABB189", "#C5CAA3", "#DADDBB", "#EAECD2", "#F7F8E8"], 5, 0.0, 0.85, 0.5, 1.0))
material("hueso", Material(["#3D3524", "#5E5338", "#857852", "#AA9D70", "#CABE90", "#E2D8B0", "#F2EBCD", "#FCF9EA"], 5, 0.0, 0.7, 0.4, 1.1))
material("bronce", Material(["#1B1006", "#33200B", "#523412", "#734B19", "#946522", "#B3822E", "#CFA040", "#E6BE5E", "#F6DA8A", "#FFF1BE"], 4, 0.25, 0.5, 0.5, 1.1))
material("coral", Material(["#2A080C", "#4E0E15", "#771720", "#A1232A", "#C63A38", "#E25E4E", "#F38C72", "#FDBFA2", "#FFE6D2"], 3, 0.0, 0.8, 0.7, 1.0))
material("vela", Material(["#06202B", "#0B3340", "#114A59", "#1A6475", "#278092", "#3D9DAC", "#63B9C2", "#96D4D6"], 3, 0.0, 0.8, 0.4, 0.8))
material("fauces", Material(["#0A0610", "#150B20", "#231333", "#341D49", "#482A60", "#603B7A", "#7D5396"], 2, 0.0, 0.8, 0.5, 0.9))
material("alga", Material(["#12160A", "#1E2610", "#2E3A17", "#42511F", "#5A6B29", "#768737", "#97A54C"], 3, 0.0, 0.9, 0.5, 0.6))
material("madera", Material(["#150D07", "#24160B", "#372312", "#4C321A", "#634424", "#7C5830", "#977040"], 3, 0.0, 0.9, 0.7, 0.9))
material("lona", Material(["#2A2B1E", "#45462F", "#636444", "#84845C", "#A3A277", "#BDBB91", "#D3D0AB", "#E6E3C6"], 4, 0.0, 0.9, 0.5, 0.8))
material("pizarra", Material(["#0A1015", "#111A22", "#1A2731", "#253541", "#324655", "#425968", "#577080", "#728B98"], 3, 0.0, 0.75, 1.0, 1.0))
material("espuma", Material(["#6FA9BF", "#9CCBDA", "#C2E3EC", "#E1F3F7", "#F6FCFD"], 2, 0.0, 0.8, 0.5, 0.8))
material("celeste", Material(luz="#2BD9FF", derrame=2, fuerza=0.42))
material("claro", Material(luz="#D6F8FF", derrame=1, fuerza=0.3))
material("violeta", Material(luz="#9A5CFF", derrame=2, fuerza=0.45))
material("lila", Material(luz="#E4D2FF", derrame=1, fuerza=0.3))
PIEL = ("escama", "panza", "hueso", "bronce", "coral", "vela", "fauces", "madera", "lona", "alga")


# ───────────── ayudas ─────────────
def angulos(R):
    """Grados (x, y, z) tales que matriz((x, y, z)) = R."""
    if abs(R[1, 2]) > 0.99999:      # el lomo mira justo al cielo o al piso: sólo quedan dos giros
        g = (-90.0 * np.sign(R[1, 2]), float(np.degrees(np.arctan2(-R[2, 0], R[0, 0]))), 0.0)
    else:
        g = (float(np.degrees(np.arcsin(np.clip(-R[1, 2], -1, 1)))), float(np.degrees(np.arctan2(R[0, 2], R[2, 2]))), float(np.degrees(np.arctan2(R[1, 0], R[1, 1]))))
    assert np.allclose(matriz(g), R, atol=1e-5), "giro mal calculado"
    return g


def infla(s, n):
    """Engorda una máscara n cubitos hacia los lados (x y z), no a lo largo del cuerpo."""
    for _ in range(n):
        s = s | correr(s, 0, 1) | correr(s, 0, -1) | correr(s, 2, 1) | correr(s, 2, -1)
    return s


class Marco:
    """Un grupo rígido ya colocado: lo esculpido alrededor de `o` queda girado `giro` y con ese punto en `t`."""
    def __init__(self, o=(0, 0, 0), t=(0, 0, 0), giro=(0, 0, 0), R=None):
        self.o, self.t = np.array(o, float), np.array(t, float)
        self.R = matriz(giro) if R is None else R
        self.giro = tuple(giro) if R is None else angulos(R)

    def a(self, p):
        return self.R @ (np.array(p, float) - self.o) + self.t

    def hijo(self, o, giro=(0, 0, 0)):
        """Otro marco pegado a éste en el punto `o` (de mis medidas), girado además `giro` respecto a mí."""
        return Marco(o, self.a(o), R=self.R @ matriz(giro))

    def pieza(self, M, nombre, padre, j, L, num=1, espejo=False, **extra):
        j = np.array(j, float)
        art = self.a(j)
        M.pieza(nombre, padre, tuple(art), L, num, espejo, en=tuple(art - j), giro=self.giro, **extra)
        return art


class Zona:
    """Lienzo que se esculpe con las medidas del modelo (cubitos) en vez de índices."""
    def __init__(self, lo, hi, semilla=1):
        self.lo = np.array(lo, int)
        n = np.array(hi, int) - self.lo
        self.L = Lienzo(int(n[0]), int(n[1]), int(n[2]), tuple(float(v) for v in self.lo), semilla)

    def i(self, x0, y0, z0, x1, y1, z1):
        a, n = self.lo, self.L.m.shape
        q = [int(round(v)) - int(a[k % 3]) for k, v in enumerate((x0, y0, z0, x1, y1, z1))]
        return tuple(int(np.clip(v, 0, n[k % 3])) for k, v in enumerate(q))

    def caja(self, x0, y0, z0, x1, y1, z1, mat="escama", tono=0):
        return self.L.caja(*self.i(x0, y0, z0, x1, y1, z1), mat, tono)

    def par(self, x0, y0, z0, x1, y1, z1, mat="escama", tono=0):
        """La misma caja a los dos lados (x0 < x1, positivos)."""
        self.caja(-x1, y0, z0, -x0, y1, z1, mat, tono)
        return self.caja(x0, y0, z0, x1, y1, z1, mat, tono)

    def caras(self, x0, y0, z0, x1, y1, z1):
        return Caras(self.L, self.i(x0, y0, z0, x1, y1, z1))

    def xyz(self, paso=1):
        x, y, z = self.L.rejilla(paso)
        return x + self.lo[0], y + self.lo[1], z + self.lo[2]

    def forma(self, si, mat="escama", tono=0):
        return self.L.forma(si, mat, tono)

    def donde(self, mat):
        return self.L.m == NUM[mat]


def _piel(C, lado, M, solo=None, hasta=-90):
    """Altura de la piel bajo cada punto de M; con `solo`, nada más donde la piel es de esos materiales."""
    alto = C.piel(lado, M, 8, hasta)
    if solo:
        nums = [NUM[s] for s in solo]
        for h in np.unique(alto[alto > -99]):
            q = alto == h
            i, ok = C.donde(lado, q, int(h))
            vv, uu = np.nonzero(q)
            vv, uu = vv[ok], uu[ok]
            no = ~np.isin(C.L.m[i], nums)
            alto[vv[no], uu[no]] = -99
    return alto


def tono(C, lado, M, d, solo=None, hasta=-90):
    """Aclara u oscurece la piel bajo M aunque esté honda. solo = materiales a los que sí."""
    i = C.en(lado, _piel(C, lado, M, solo, hasta))
    C.L.t[i] = np.clip(C.L.t[i] + d, -9, 9)


def pinta(C, lado, M, mat, t=0, solo=None, hasta=-90, hondo=1):
    """Cambia de material la piel bajo M (y `hondo` cubitos hacia adentro)."""
    alto = _piel(C, lado, M, solo, hasta)
    for k in range(hondo):
        i = C.en(lado, alto, -k)
        ok = C.L.m[i] > 0
        i = tuple(a[ok] for a in i)
        C.L.m[i], C.L.t[i] = NUM[mat], t


def graba(C, lado, M, mat="celeste", prof=1, sobre=PIEL, hasta=-90):
    """Símbolo hundido con luz al fondo, siguiendo la piel."""
    alto = _piel(C, lado, M, sobre, hasta)
    for k in range(prof):
        C.L.m[C.en(lado, alto, -k)] = AIRE
    i = C.en(lado, alto, -prof)
    C.L.m[i], C.L.t[i] = NUM[mat], 0


def alza(C, lado, M, alto_=1, mat="escama", t=0, solo=None, hasta=-90):
    alto = _piel(C, lado, M, solo, hasta)
    for k in range(1, alto_ + 1):
        i = C.en(lado, alto, k)
        C.L.m[i], C.L.t[i] = NUM[mat], t


def hunde(C, lado, M, prof=1, solo=None, hasta=-90):
    alto = _piel(C, lado, M, solo, hasta)
    for k in range(prof):
        C.L.m[C.en(lado, alto, -k)] = AIRE


def escamas(C, lado, M=None, an=8, al=6, solo=("escama",), f=1.0, corre=0):
    """Escamas en teja pintadas con tono (no gastan triángulos): canto de arriba claro, panza de la U oscura."""
    W, H = C.tam(lado)
    v, u = np.mgrid[0:H, 0:W]
    fila = (v + corre) // al
    uu, vv = (u + (fila % 2) * (an // 2)) % an, (v + corre) % al
    osc = ((vv == al - 1) & (uu > 0) & (uu < an - 1)) | ((uu == 0) | (uu == an - 1)) & (vv >= al // 2 - 1) & (vv < al - 1)
    cla = (vv == 0) & (uu > 1) & (uu < an - 2)
    if M is None:
        M = np.ones((H, W), bool)
    tono(C, lado, osc & M, -1.7 * f, solo)
    tono(C, lado, cla & M, 1.0 * f, solo)


def percebes(C, lado, u, v, n, sem, radio=9):
    """Racimo de percebes: conos de hueso con el hoyo oscuro."""
    r = np.random.default_rng(sem)
    W, H = C.tam(lado)
    for k in range(n):
        a, d = r.uniform(0, 6.28), r.uniform(0, radio) * (k > 0)
        cu, cv, g = int(u + d * np.cos(a)), int(v + d * np.sin(a) * 0.8), int(r.integers(3, 6))
        if not (0 <= cu < W - g and 0 <= cv < H - g):
            continue
        B = rect(hoja(W, H), cu, cv, g, g)
        alza(C, lado, B, 2 if g > 3 else 1, "hueso", -1.5 + r.uniform(-1, 1))
        if g > 3:
            Q = rect(hoja(W, H), cu + 1, cv + 1, g - 2, g - 2)
            alza(C, lado, Q, 1, "hueso", 0.5, hasta=-90)
            tono(C, lado, rect(hoja(W, H), cu + g // 2 - 1, cv + g // 2 - 1, 2, 2), -6)
        else:
            tono(C, lado, rect(hoja(W, H), cu + 1, cv + 1, 1, 1), -5)


def algas(C, lado, u0, u1, v0, largo, sem, grueso=1):
    """Tiras de alga que cuelgan (v hacia abajo) desde la fila v0."""
    r = np.random.default_rng(sem)
    W, H = C.tam(lado)
    u = u0
    while u < u1:
        w = int(r.integers(2, 4))
        s = np.sin(np.pi * (u - u0 + 1) / max(2, u1 - u0 + 1)) ** 0.5
        l = max(3, int(largo * s * r.uniform(0.45, 1.0)))
        B = rect(hoja(W, H), u, v0, w, l)
        alza(C, lado, B, grueso, "alga", r.uniform(-1.5, 1.5))
        tono(C, lado, rect(hoja(W, H), u, v0 + l - 2, w, 2), 1.2, ("alga",))
        u += w + int(r.integers(1, 4))


# ───────────── el cuerpo: aros acorazados con fuelle ─────────────
def seccion(HW, HD):
    """Corte del cuerpo en gradas: (z0, z1, medio ancho). Panza en −z, lomo en +z."""
    zs = [-1.0, -0.84, -0.63, -0.32, 0.37, 0.63, 0.84, 1.0]
    ws = [0.52, 0.76, 0.95, 1.0, 0.90, 0.67, 0.33]
    z = [int(round(q * HD)) for q in zs]
    return [(z[k], z[k + 1], int(round(ws[k] * HW))) for k in range(7)]


ANILLOS = dict(A=dict(HW=42, HD=38, Lr=40, s=48, vela=24, sem=31), B=dict(HW=36, HD=32, Lr=38, s=45, vela=26, sem=41), C=dict(HW=26, HD=23, Lr=34, s=40, vela=18, sem=51))


def cheb(T, x, z, ex, ez):
    """El corte del cuerpo engordado en cajas: ex cubitos a lo ancho y ez de panza a lomo."""
    m = False
    for z0, z1, w in T:
        m = m | ((np.abs(x) < w + ex) & (z > z0 - ez) & (z < z1 + ez))
    return m


def caja_anillo(tipo):
    q = ANILLOS[tipo]
    return (-q["HW"] - 14, -18, -q["HD"] - 14), (q["HW"] + 14, q["Lr"] + 34, q["HD"] + q["vela"] + 16)


def membrana(Z, m, r, borde, rayas=13):
    """Pinta una vela ya llena (máscara m): oscura en la raíz, franjas como de pez león y orilla clara de lona."""
    f = np.broadcast_to(r / np.maximum(borde, 1), m.shape)
    t = np.broadcast_to(-0.6 + 3.4 * np.clip(f, 0, 1) - 1.4 * ((r // rayas) % 2), m.shape)
    Z.L.m[m] = NUM["vela"]
    Z.L.t[m] = t[m]
    orilla = m & (f > 0.8)
    Z.L.m[orilla] = NUM["lona"]
    Z.L.t[orilla] = np.broadcast_to(np.where((r // 5) % 2 == 0, 0.9, -0.7), m.shape)[orilla]


def anillo(tipo):
    """Un tramo: aro de escamas en hileras (panza de placas al frente, lomo con vela) y arriba el fuelle que entra en el siguiente.
    Va parado: de y=0 (su articulación) a y=s (la del que sigue)."""
    q = ANILLOS[tipo]
    HW, HD, Lr, s, vela = q["HW"], q["HD"], q["Lr"], q["s"], q["vela"]
    Z = Zona(*caja_anillo(tipo), q["sem"])
    L, T = Z.L, seccion(HW, HD)
    # fuelle: discos cada vez más chicos alrededor de la articulación de arriba
    for y0, y1, f in ((Lr, s - 2, 0.93), (s - 2, s + 7, 0.84), (s + 7, s + 17, 0.6)):
        e = [int(round(T[0][0] * f))] + [int(round(t[1] * f)) for t in T]
        for k, (z0, z1, w) in enumerate(T):
            Z.caja(-round(w * f), y0, e[k], round(w * f), y1, e[k + 1], "panza" if k == 0 else "escama", -2.2 if k == 0 else (-1.2 if k < 5 else -2.5))
    # aro
    for k, (z0, z1, w) in enumerate(T):
        Z.caja(-w, 0, z0, w, Lr, z1, "panza" if k == 0 else "escama", (0, 0.2, -0.2, -0.6, -1.0, -1.8, -2.4)[k])
    # ceja de abajo (hacia la cola) y teja del lomo que tapa el fuelle del tramo anterior
    for k, (z0, z1, w) in enumerate(T):
        a, b = z0 - (3 if k == 0 else 0), z1 + (3 if k == 6 else 0)
        Z.caja(-w - 3, -4, a, w + 3, 5, b, "panza" if k == 0 else "escama", (-1, 0.5, 0, -0.4, -1, -2, -2.4)[k])
        if k >= 4:
            Z.caja(-w - 3, -14, a, w + 3, -4, b, "escama", (-1.4, -2, -2.4)[k - 4])
    for k, (z0, z1, w) in enumerate(T):
        if k >= 4:
            Z.caja(-w + 2, -14, z0, w - 2, -4, z1 - (2 if k == 6 else 0), None)
    # ── hileras de escamas en relieve: dos tejas por tramo con la orilla de abajo dentada ──
    x, y, z = Z.xyz(1)
    capa = cheb(T[1:], x, z, 2, 2) & (L.m == AIRE)
    delado = capa & ~cheb(T[1:], x, z, 0, 2)
    arriba = capa & ~delado & (z > HD)
    h = (Lr - 6) // 2
    for k in range(2):
        a = 9 + k * h
        fila = capa & (y > a) & (y < a + h - 4)
        diente = (delado & (z > T[2][0]) & (z < T[4][1]) & ((z - T[3][0] + 5 * k) % 13 < 3)) | (arriba & ((np.abs(x) + 3 * k) % 12 > 8))
        fila = fila & ~(diente & (y < a + 4))
        L.m[fila], L.t[fila] = NUM["escama"], 0.5 - 0.4 * k
        L.t[fila & (np.broadcast_to(y, fila.shape) < a + 2)] = -0.8
    C = Z.caras(-HW, 0, -HD, HW, Lr, HD)
    # ── panza: placas anchas con ranura ──
    f = "frente"
    w0 = T[0][2]
    n = 3
    alto = Lr / n
    for k in range(1, n):
        v = int(round(k * alto))
        hunde(C, f, rect(C.hoja(f), HW - w0, v - 1, 2 * w0, 2), 1, ("panza",))
        tono(C, f, rect(C.hoja(f), HW - w0, v - 1, 2 * w0, 2), -2.5, ("panza",))
    for k in range(n):
        v = int(round(k * alto))
        tono(C, f, rect(C.hoja(f), HW - w0, v + 1, 2 * w0, 1), 1.2, ("panza",))
        tono(C, f, rect(C.hoja(f), HW - w0, int(v + alto) - 3, 2 * w0, 2), -1.2, ("panza",))
        tono(C, f, rect(C.hoja(f), HW - w0 + 3 + 5 * k, v + 3, 2 * w0 - 12, int(alto) - 7), 0.5 * (k % 2) - 0.2, ("panza",))
    # ── escamas pintadas ──
    for lado in ("der", "izq", "atras"):
        escamas(C, lado, None, 10, 7, ("escama",), 1.3)
    escamas(C, f, None, 10, 7, ("escama",), 1.0)
    # ── costillas de luz: la línea del costado y dos costillas por tramo que bajan hasta el hombro de la panza ──
    w1 = T[1][2]
    M = C.hoja(f)
    cx = (w0 + w1) // 2
    for k in range(n):
        v = int(round((k + 0.5) * alto)) - 3
        rect(M, HW - cx - 2, v, 3, 6), rect(M, HW + cx - 1, v, 3, 6)
    pinta(C, f, M, "celeste", 0, ("escama",))
    zl, zr = 3, int(-0.6 * HD)
    for lado in ("der", "izq"):
        M = C.hoja(lado)
        u = (lambda zz: HD - 1 - zz) if lado == "der" else (lambda zz: zz + HD)
        ul = min(u(zl), u(zl + 2))
        rect(M, ul, 0, 3, Lr)
        ur = min(u(zr), u(zl))
        for v in (int(Lr * 0.24), int(Lr * 0.66)):
            rect(M, ur, v, abs(zl - zr) + 1, 3)
        pinta(C, lado, M, "celeste", 0, ("escama",))
    # ── vela del lomo: dos varillas de hueso y membrana rota ──
    hv = vela
    for k, y0 in enumerate((6, Lr - 14)):
        hh = hv - 4 * k
        for d in range(0, hh, 4):
            yy = y0 + int(d * 0.4) // 2 * 2
            g = 2 if d < hh - 8 else 1
            Z.caja(-g, yy, HD + d, g, yy + (5 if d < hh - 4 else 3), HD + d + 4, "hueso", -1 + d / hh * 2)
    x, y, z = Z.xyz(2)
    m = (np.abs(x) < 1.1) & (z > HD) & (y > 9 + (z - HD) * 0.4) & (y < Lr - 14 + (z - HD) * 0.4)
    m &= z < HD + hv * 0.72 - 5 * np.abs(np.sin((y - 6) * np.pi / 13))
    m2 = (np.abs(x) < 1.1) & (z > HD) & (y >= Lr - 9 + (z - HD) * 0.4) & (y < Lr + 4 - (z - HD) * 0.5) & (z < HD + hv * 0.5)
    m = np.broadcast_to(m | m2, L.m.shape).copy()
    membrana(Z, m, z - HD, hv * 0.72, 6)
    # ── muñones de coral a los lados de la vela (de ahí salen las espinas de luz en la fase 2) ──
    for xx, yy, zz in puas(tipo):
        Z.caja(xx - 3, yy - 3, zz - 2, xx + 3, yy + 3, zz + 5, "escama", -2.6)
    # ── percebes ──
    if tipo == "A":
        percebes(C, "der", 22, 12, 4, 7, 7)
    elif tipo == "B":
        percebes(C, "izq", 20, 14, 4, 11, 7)
    else:
        percebes(C, "der", 28, 20, 3, 13, 6)
    return Z


def puas(tipo):
    """Dónde nacen las espinas del lomo: (x, y, z) de la base."""
    q = ANILLOS[tipo]
    HW, HD, Lr = q["HW"], q["HD"], q["Lr"]
    xx, zz = int(HW * 0.5), int(round(0.84 * HD))
    return [(s * xx, yy, zz) for yy in (11, Lr - 9) for s in (1, -1)]


def espinas(tipo):
    """Fase 2: espinas de luz violeta que crecen de los muñones del lomo y dos que salen de los costados (pura luz)."""
    q = ANILLOS[tipo]
    HW, HD, Lr = q["HW"], q["HD"], q["Lr"]
    Z = Zona((-HW - 44, -18, -HD - 14), (HW + 44, Lr + 34, HD + 74), q["sem"] + 5)
    for k, (xx, yy, zz) in enumerate(puas(tipo)):
        alto = (30, 18, 22, 32)[k] * HW // 42 + 8
        sx = 1 if xx > 0 else -1
        Z.caja(xx - 4, yy - 4, zz + 5, xx + 4, yy + 4, zz + 5 + alto * 0.45, "violeta")
        Z.caja(xx - 2 + sx, yy - 3, zz + 5 + alto * 0.45, xx + 2 + sx, yy + 1, zz + 5 + alto, "violeta")
    for sx in (1, -1):          # costados
        yy, zz, largo = Lr // 2 + 2 * sx, int(HD * 0.5), 22 * HW // 42 + 8
        for g, a, b in ((4, 0, largo * 0.45), (2, largo * 0.45, largo)):
            x0, x1 = HW + 2 + a, HW + 2 + b
            Z.caja(*((x0, yy - g, zz - g, x1, yy + g, zz + g) if sx > 0 else (-x1, yy - g, zz - g, -x0, yy + g, zz + g)), "violeta")
    return Z


def coraza(tipo, sem, a=3, g=3, k0=0):
    """Lienzo igual al de un tramo y la cáscara de `g` cubitos que lo envuelve a `a` de la piel (para colgarle bronce)."""
    q = ANILLOS[tipo]
    Z = Zona(*caja_anillo(tipo), sem)
    x, y, z = Z.xyz(1)
    T = seccion(q["HW"], q["HD"])[k0:]
    return Z, cheb(T, x, z, a + g, a + g) & ~cheb(T, x, z, a, a), (x, y, z)


def remaches(C, lado, puntos, mat="bronce"):
    W, H = C.tam(lado)
    for u, v in puntos:
        alza(C, lado, rect(hoja(W, H), u, v, 2, 2), 1, mat, 2.5, (mat,))


def peto(tipo="A"):
    """Fase 1: peto de bronce sobre la panza, con la greca que brilla y dos correas que abrazan el cuerpo."""
    q = ANILLOS[tipo]
    HW, HD, Lr = q["HW"], q["HD"], q["Lr"]
    T = seccion(HW, HD)
    w0, w1 = T[0][2], T[1][2]
    Z, cas, (x, y, z) = coraza(tipo, 141, 3, 3)
    m = cas & (z < -HD * 0.28) & (y > 3) & (y < Lr - 1)
    m &= ~((np.abs(x) > w0 + 3) & ((y < 8) | (y > Lr - 6)))
    m &= ~((np.abs(x) > w1 + 2) & ((y < 13) | (y > Lr - 11)))
    Z.L.m[m], Z.L.t[m] = NUM["bronce"], 0
    orilla = m & ~(correr(m, 1, 1) & correr(m, 1, -1))
    Z.L.t[orilla] = 1.6
    c2 = coraza(tipo, 141, 3, 2, 1)[1] & (z >= -HD * 0.28) & (z < HD * 0.6) & (np.abs(y - Lr / 2) < 4)
    Z.L.m[c2], Z.L.t[c2] = NUM["bronce"], -1.5
    C = Z.caras(-w0 - 2, 3, -HD - 7, w0 + 2, Lr - 1, -HD)
    W, H = C.tam("frente")
    M = espiral(hoja(W, H), (W - 21) // 2, (H - 21) // 2, 21, 3)
    graba(C, "frente", M, "celeste", 1, ("bronce",))
    remaches(C, "frente", [(2, 2), (W - 4, 2), (2, H - 4), (W - 4, H - 4)])
    return Z


def collar(tipo="B"):
    """Fase 1: collar de bronce bajo la cabeza, abierto por el lomo, con medallón y una cadena rota."""
    q = ANILLOS[tipo]
    HW, HD, Lr = q["HW"], q["HD"], q["Lr"]
    Z, cas, (x, y, z) = coraza(tipo, 143, 3, 3, 1)
    m = cas & (y > 9) & (y < 27) & ~((np.abs(x) < 9) & (z > HD - 6))
    Z.L.m[m], Z.L.t[m] = NUM["bronce"], -0.5
    canto = m & ((y < 12) | (y > 24))
    Z.L.t[canto] = 1.4
    Z.caja(-13, 5, -HD - 7, 13, 31, -HD - 3, "bronce", 0.5)                 # medallón
    Z.caja(-8, 10, -HD - 9, 8, 26, -HD - 7, "bronce", 2)
    Z.caja(-4, 14, -HD - 9, 4, 22, -HD - 7, None)
    Z.caja(-4, 14, -HD - 7, 4, 22, -HD - 6, "bronce", -3)
    for k, (yy, an) in enumerate(((2, 3), (-6, 4), (-14, 3))):               # cadena rota que cuelga del costado
        Z.caja(HW + 3, yy, 4 - an, HW + 7, yy + 9, 4 + an, "bronce", -1 + k)
        Z.caja(HW + 3, yy + 2, 4 - an + 2, HW + 7, yy + 7, 4 + an - 2, None)
    return Z


def silla(tipo="B"):
    """Fase 1: placa de bronce como silla de montar sobre un arco, con el sello de cuadros hacia el frente."""
    q = ANILLOS[tipo]
    HW, HD, Lr = q["HW"], q["HD"], q["Lr"]
    Z, cas, (x, y, z) = coraza(tipo, 145, 3, 3, 1)
    m = cas & (z > -HD * 0.4) & (y > 3) & (y < Lr - 2) & (np.abs(x) > 6)
    m &= ~((z < 0) & ((y < 8) | (y > Lr - 7)))
    Z.L.m[m], Z.L.t[m] = NUM["bronce"], 0
    orilla = m & ~(correr(m, 1, 1) & correr(m, 1, -1))
    Z.L.t[orilla] = 1.6
    C = Z.caras(-HW - 7, 3, int(-HD * 0.4), -HW, Lr - 2, int(HD * 0.37))
    W, H = C.tam("izq")
    n = min(W, H) - 6
    n -= (n % 2 == 0)
    M = cuadros(hoja(W, H), (W - n) // 2, (H - n) // 2, n, 3)
    graba(C, "izq", M, "celeste", 1, ("bronce",))
    remaches(C, "izq", [(1, 1), (W - 3, 1), (1, H - 3), (W - 3, H - 3)])
    return Z


def ancla(tipo="B"):
    """Ancla de bronce viejo colgada del costado de enfrente de un arco (−x del tramo): caña, brazos con uñas hacia arriba,
    cepo, argolla y la cadena que pasa por encima del lomo y se enreda en la vela."""
    q = ANILLOS[tipo]
    HW, HD, Lr = q["HW"], q["HD"], q["Lr"]
    Z = Zona((-HW - 16, -22, -HD - 12), (8, Lr + 22, HD + 34), 147)
    a, b, ym = -HW - 10, -HW - 3, Lr // 2
    Z.caja(a, ym - 4, -HD + 2, b, ym + 4, HD + 12, "bronce", -1.5)                      # caña
    Z.caja(a, ym - 22, -HD - 4, b, ym + 22, -HD + 6, "bronce", -1.5)                    # brazos
    Z.caja(a - 1, ym - 6, -HD - 6, b + 1, ym + 6, -HD + 8, "bronce", -0.5)              # cruz
    for s in (1, -1):
        y0, y1 = sorted((ym + s * 20, ym + s * 28))
        Z.caja(a, y0, -HD, b, y1, -HD + 16, "bronce", -1.5)
        y0, y1 = sorted((ym + s * 18, ym + s * 34))
        Z.caja(a, y0, -HD + 14, b, y1, -HD + 22, "bronce", -0.5)                        # uña
        y0, y1 = sorted((ym + s * 22, ym + s * 30))
        Z.caja(a, y0, -HD + 22, b, y1, -HD + 28, "bronce", 0.5)
    Z.caja(a, ym - 14, HD - 6, b, ym + 14, HD, "bronce", -1)                            # cepo
    Z.caja(a + 1, ym - 8, HD + 10, b - 1, ym + 8, HD + 26, "bronce", -0.5)              # argolla
    Z.caja(a + 1, ym - 4, HD + 14, b - 1, ym + 4, HD + 22, None)
    T = seccion(HW, HD)
    for k, (x0, zc) in enumerate(((-HW + 2, T[4][1]), (-HW + 14, T[5][1]), (-HW + 24, T[6][1]))):   # cadena sobre el lomo
        Z.caja(x0 - 8, ym - (2 if k % 2 else 4), zc + 3, x0 + 6, ym + (2 if k % 2 else 4), zc + (9 if k % 2 else 7), "bronce", -1.5 + k * 0.5)
    C = Z.caras(a, ym - 22, -HD - 4, b, ym + 22, HD + 12)
    percebes(C, "izq", 44, 24, 3, 21, 3)
    percebes(C, "izq", 8, 56, 3, 22, 3)
    return Z


def mastil():
    """Mástil roto clavado en un arco: palo con cinchos de bronce, cofa, verga y un jirón de vela con el rombo rojo ya deslavado.
    Va parado en su lienzo (de y=0, donde entra en el lomo, hacia arriba)."""
    Z = Zona((-46, -28, -14), (46, 142, 14), 149)
    Z.caja(-4, -26, -4, 4, 118, 4, "madera", 0)
    Z.caja(-4, 118, -4, 0, 128, 0, "madera", 1)
    Z.caja(0, 118, 0, 4, 124, 4, "madera", 0.5)
    Z.caja(-2, 128, -4, 0, 134, -2, "madera", 1.5)
    for yy in (10, 56):
        Z.caja(-5, yy, -5, 5, yy + 5, 5, "bronce", 0)
    Z.caja(-10, 94, -10, 10, 98, 10, "madera", -1)                                       # cofa
    Z.caja(-12, 98, -12, 12, 106, 12, "madera", 0.5)
    Z.caja(-10, 98, -10, 10, 106, 10, None)
    Z.caja(-4, 94, -4, 4, 106, 4, "madera", 0)
    Z.caja(-40, 76, -7, 38, 81, -2, "madera", -0.5)                                      # verga
    Z.caja(-43, 75, -8, -38, 82, -1, "bronce", 0)
    x, y, _ = Z.xyz(2)
    z = Z.xyz(1)[2]
    largo = 46 - 12 * np.abs(np.sin((x + 38) * np.pi / 28)) - 16 * (x > 12) - 10 * (x < -28)
    m = (x > -37) & (x < 35) & (y < 76) & (y > 76 - largo) & ~((np.abs(x - 16) < 5) & (y < 66) & (y > 54))
    m = np.broadcast_to(m & (z > -7) & (z < -5), Z.L.m.shape).copy()
    Z.L.m[m], Z.L.t[m] = NUM["lona"], 0.5
    raya = np.broadcast_to((x // 10) % 2 == 0, m.shape)
    Z.L.t[m & raya] = -0.8
    C = Z.caras(-37, 30, -7, 35, 76, -5)
    for lado in ("frente", "atras"):
        W, H = C.tam(lado)
        pinta(C, lado, rombo(hoja(W, H), W // 2 + (4 if lado == "frente" else -4), 18, 12, 3), "coral", -1, ("lona",))
    algas(Z.caras(-40, 76, -7, 38, 81, -2), "frente", 56, 76, 4, 18, 9)
    return Z


def colaaleta():
    """Punta de la cola: el cuerpo se adelgaza y abre una aleta de vela rota. Parada: de y=0 hacia arriba."""
    Z = Zona((-30, -8, -72), (30, 126, 76), 131)
    T = seccion(26, 23)
    for y0, y1, f in ((-6, 10, 0.92), (10, 22, 0.74), (22, 34, 0.54), (34, 46, 0.34)):
        e = [int(round(T[0][0] * f))] + [int(round(t[1] * f)) for t in T]
        for k, (z0, z1, w) in enumerate(T):
            Z.caja(-round(w * f), y0, e[k], round(w * f), y1, e[k + 1], "panza" if k == 0 else "escama", -1)
    x, y, z = Z.xyz(3)
    xx = Z.xyz(1)[0]
    a, r = np.degrees(np.arctan2(z, y - 30)), np.hypot(z, y - 30)
    ang, lar = [-62, -32, 0, 30, 58], [62, 80, 90, 84, 66]
    borde = np.interp(a, ang, lar)
    t = np.zeros_like(a)
    for k in range(4):
        t = np.where((a >= ang[k]) & (a < ang[k + 1]), (a - ang[k]) / (ang[k + 1] - ang[k]), t)
    m = (a > ang[0]) & (a < ang[-1]) & (r > 10) & (r < borde * (0.92 - 0.22 * np.sin(np.pi * t)))
    m &= ~((a > 2) & (a < 20) & (r > 50))
    m = np.broadcast_to(m & (np.abs(xx) < 1.1), Z.L.m.shape).copy()
    membrana(Z, m, r, borde * 0.9, 12)
    for q, l in zip(ang, lar):
        c, s = np.cos(np.radians(q)), np.sin(np.radians(q))
        d, n = (y - 30) * c + z * s, np.abs(-(y - 30) * s + z * c)
        Z.forma((d > 0) & (d < l) & (n < 3.2 - 1.8 * d / l) & (np.abs(xx) < 2.1), "hueso", -1)
    return Z


# ───────────── fase 2: tentáculos de coral (tres trozos que se repiten en los cuatro) ─────────────
TENT = dict(A=dict(w0=19, w1=15, largo=60, sem=151), B=dict(w0=15, w1=11, largo=54, sem=152), C=dict(w0=11, w1=5, largo=48, sem=153))


def tentaculo(tipo):
    """Trozo de tentáculo parado (de y=0 a y=largo): coral en aros, panza clara con ventosas de luz violeta hacia −z."""
    q = TENT[tipo]
    w0, w1, largo = q["w0"], q["w1"], q["largo"]
    Z = Zona((-w0 - 24, -14, -w0 - 24), (w0 + 24, largo + 46, w0 + 24), q["sem"])
    paso = 12
    for k, y0 in enumerate(range(-12, largo + 12, paso)):
        f = float(np.clip(y0 / largo, 0, 1))
        w = int(round(w0 + (w1 - w0) * f))
        if y0 >= largo:
            w = max(3, int(w1 * 0.75))
        ch = max(2, w // 3)
        t = (-0.6 if k % 2 else 0.4) + {"A": -1.6, "B": -0.8, "C": 0.2}[tipo] + f
        Z.caja(-w + ch, y0, -w, w - ch, y0 + paso, w, "coral", t)
        Z.caja(-w, y0, -w + ch, w, y0 + paso, w - ch, "coral", t - 0.4)
        if 0 <= y0 < largo and w > 6:                                        # púa de hueso en el lomo
            Z.caja(-2, y0 + 3, w, 2, y0 + 9, w + 3, "hueso", -1)
            Z.caja(-1, y0 + 5, w + 3, 1, y0 + 9, w + 6, "hueso", 1)
        if 0 <= y0 < largo:
            b = max(3, w - ch - 2)
            Z.caja(-b, y0, -w, b, y0 + paso, -w + 1, "panza", -1 if k % 2 else 0)
            v = min(b - 1, 4)
            Z.caja(-v, y0 + 3, -w, v, y0 + 9, -w + 1, None)
            Z.caja(-v, y0 + 3, -w + 1, v, y0 + 9, -w + 2, "violeta")
    C = Z.caras(-w0, 0, -w0, w0, largo, w0)
    r = np.random.default_rng(q["sem"])
    for lado in ("der", "izq", "atras"):
        W, H = C.tam(lado)
        for v in range(4, H, 12):
            tono(C, lado, rect(hoja(W, H), 0, v, W, 2), 1.8, ("coral",))
            tono(C, lado, rect(hoja(W, H), 0, v + 2, W, 1), -1.5, ("coral",))
        for _ in range(7):                                                   # manchas claras, como de pulpo
            g = int(r.integers(2, 5))
            tono(C, lado, rect(hoja(W, H), int(r.integers(1, W - 5)), int(r.integers(1, H - 5)), g, g), 2.6, ("coral",))
    if tipo == "A":
        for dx, dz, g in ((-w0 - 6, -6, 9), (w0 - 1, 2, 8), (-6, w0, 9), (2, -w0 - 8, 8)):
            Z.caja(dx, -5, dz, dx + g, 4, dz + g, "espuma", 0)
        percebes(C, "atras", 10, 30, 3, 71, 5)
    elif tipo == "C":
        rama(Z, [(-2, largo, 0), (-10, largo + 14, -6), (-14, largo + 30, -18)], 8, 4, paso=6, t1=3)
        rama(Z, [(2, largo, 0), (12, largo + 14, -4), (14, largo + 28, -16)], 8, 4, paso=6, t1=3)
        rama(Z, [(0, largo, 4), (0, largo + 16, 10), (2, largo + 34, 2)], 8, 4, paso=6, t1=3)
        Z.caja(-3, largo + 8, -8, 3, largo + 16, -2, "violeta")
    return Z


# ───────────── la cabeza (medidas desde la articulación con el cuello; el hocico apunta a −Z) ─────────────
def rama(Z, pts, g0, g1, mat="coral", paso=4, t0=0.0, t1=2.0):
    """Rama gruesa por los puntos, hecha de cubos acomodados a una rejilla (escalones gordos, nunca diagonales finas)."""
    pts = [np.array(p, float) for p in pts]
    largo = [float(np.linalg.norm(b - a)) for a, b in zip(pts, pts[1:])]
    total, hecho = sum(largo), 0.0
    for (a, b), l in zip(zip(pts, pts[1:]), largo):
        n = max(1, int(np.ceil(l / (paso * 0.5))))
        for k in range(n + 1):
            f = (hecho + l * k / n) / total
            g = max(2, int(round((g0 + (g1 - g0) * f) / 2)) * 2)
            c = np.round((a + (b - a) * k / n) / paso) * paso
            Z.caja(c[0] - g // 2, c[1] - g // 2, c[2] - g // 2, c[0] + g // 2, c[1] + g // 2, c[2] + g // 2, mat, t0 + (t1 - t0) * f)
        hecho += l


def ojo(Z, s, x0, x1, y0, y1, zf, largo, hondo=3, rendija=True):
    """Ojo que da vuelta a la esquina: delineado negro, cuenca hundida, luz al fondo y pupila. s = lado (+1 der, −1 izq)."""
    def c(a, ya, za, b, yb, zb, mat, t=0):
        Z.caja(*((a, ya, za, b, yb, zb) if s > 0 else (-b, ya, za, -a, yb, zb)), mat, t)
    c(x0 - 1, y0 - 1, zf, x1, y1 + 1, zf + largo + 1, "fauces", -2)
    c(x0, y0, zf, x1, y1, zf + hondo, None)                       # cuenca de frente
    c(x1 - hondo, y0, zf, x1, y1, zf + largo, None)               # y por el costado
    c(x0, y0, zf + hondo, x1 - hondo, y1, zf + hondo + 1, "celeste")
    c(x1 - hondo - 1, y0, zf + hondo, x1 - hondo, y1, zf + largo, "celeste")
    c(x0, y1 - 2, zf + hondo, x1 - hondo, y1, zf + hondo + 1, "claro")          # brillo bajo la ceja
    c(x1 - hondo - 1, y1 - 2, zf + hondo, x1 - hondo, y1, zf + largo, "claro")
    if rendija:                                                    # pupila de rendija, negra
        m = x0 + (x1 - hondo - x0) // 2
        c(m - 1, y0 + 1, zf + hondo, m + 1, y1 - 1, zf + hondo + 1, "fauces", -2)


OJOS = ((29, 44, 17, 34, -62, 18), (45, 54, 29, 40, -42, 15), (55, 62, 36, 46, -22, 14))   # x0, x1, y0, y1, cara de enfrente, largo por el costado


def craneo():
    Z = Zona((-88, -30, -78), (88, 138, 100), 61)
    # falda del casco sobre el cuello y bolsa de la garganta (clara por fuera)
    Z.caja(-46, -6, -28, 46, 2, 30, "escama", -1.5)
    Z.caja(-26, -24, -62, 26, 2, -26, "panza", -0.5)
    # el cráneo se ensancha hacia atrás en tres escalones: una punta de flecha, cada uno más alto
    Z.caja(-44, 2, -62, 44, 46, -40)
    Z.caja(-54, 2, -44, 54, 50, -20)
    Z.caja(-62, 2, -24, 62, 54, 14)
    Z.caja(-52, 4, 14, 52, 52, 26, "escama", -0.5)
    Z.caja(-40, 8, 26, 40, 44, 34, "escama", -1)
    # regala: el labio de arriba sobresale como la borda de un barco
    Z.par(28, 2, -64, 46, 8, -40, "escama", 1.2)
    Z.par(46, 2, -44, 56, 8, -20, "escama", 1.0)
    Z.par(56, 2, -24, 64, 8, 14, "escama", 0.8)
    # ── techo: tres placas en capas, cada una más alta y más ancha, con ceja al frente ──
    Z.caja(-28, 46, -62, 28, 56, -34, "escama", -1)
    Z.caja(-40, 50, -38, 40, 60, -10, "escama", -1.2)
    Z.caja(-40, 60, -38, 40, 62, -33, "escama", 0.4)
    Z.caja(-50, 54, -14, 50, 64, 22, "escama", -1.5)
    Z.caja(-50, 64, -14, 50, 66, -9, "escama", 0.2)
    P = []
    for a, b, y1, z0, z1 in ((7, 25, 56, -55, -41), (8, 36, 60, -30, -14), (8, 46, 64, -6, 18)):   # paneles hundidos en cada placa
        for s in (1, -1):
            Z.caja(*((a, y1 - 1, z0, b, y1, z1) if s > 0 else (-b, y1 - 1, z0, -a, y1, z1)), None)
            Z.caja(*((a, y1 - 2, z0, b, y1 - 1, z1) if s > 0 else (-b, y1 - 2, z0, -a, y1 - 1, z1)), "escama", -2.4)
    # quilla de púas de hueso por el centro, cada una más alta
    for k, (zc, h) in enumerate(((-30, 5), (-18, 7), (-4, 8), (10, 11))):
        y0 = 62 if zc < -12 else 64
        Z.caja(-3, y0 - 2, zc, 3, y0 + h - 2, zc + 8, "hueso", -1)
        Z.caja(-2, y0 + h - 2, zc + 2, 2, y0 + h + 2, zc + 8, "hueso", 0.5)
    # ── gola: abanico de placas rotas detrás del cráneo ──
    Z.caja(-22, 30, 22, 22, 78, 32, "escama", -1.2)
    Z.caja(-12, 78, 22, 12, 86, 32, "escama", -1.2)
    Z.par(22, 36, 18, 38, 74, 28, "escama", -1.4)
    Z.par(38, 36, 18, 52, 64, 28, "escama", -1.6)
    Z.par(52, 12, 10, 60, 58, 20, "escama", -1.8)
    Z.par(60, 12, 10, 70, 46, 20, "escama", -2)
    for xc, yy, h in ((-30, 74, 8), (30, 74, 7), (-45, 64, 6), (45, 64, 7), (-17, 78, 6), (17, 78, 6)):
        Z.caja(xc - 2, yy, 21, xc + 2, yy + h, 27, "hueso", -0.5)
        Z.caja(xc - 1, yy + h, 22, xc + 1, yy + h + 3, 26, "hueso", 1)
    Z.L.despostillar(Z.i(-22, 60, 22, 22, 86, 32), 5, 4, 1)
    Z.L.despostillar(Z.i(22, 50, 18, 52, 74, 28), 4, 4, 2)
    Z.L.despostillar(Z.i(-52, 50, 18, -22, 74, 28), 5, 4, 3)
    Z.L.despostillar(Z.i(52, 30, 10, 70, 58, 20), 3, 4, 4)
    Z.L.despostillar(Z.i(-70, 30, 10, -52, 58, 20), 4, 4, 5)
    # ── cejas en escalera sobre cada ojo y ceño ──
    Z.par(26, 35, -67, 46, 41, -44, "escama", -1.8)
    Z.par(24, 29, -67, 31, 35, -60, "escama", -2.2)       # ceño
    Z.par(43, 41, -47, 56, 47, -26, "escama", -1.8)
    Z.par(53, 47, -27, 65, 53, -7, "escama", -1.8)
    for s in (1, -1):
        for k, (x0, x1, y0, y1, zf, largo) in enumerate(OJOS):
            ojo(Z, s, x0, x1, y0, y1, zf, largo, 3, k == 0)
    # ── branquias con luz: tres rendijas a cada lado detrás del último ojo, con su tapa ──
    for k, zc in enumerate((-8, -1, 6)):
        Z.par(59, 10, zc, 62, 32 - 3 * k, zc + 3, None)
        Z.par(58, 10, zc, 59, 32 - 3 * k, zc + 3, "celeste")
        Z.par(62, 8, zc + 3, 64, 34 - 3 * k, zc + 6, "escama", 0.8)
    for k, xc in enumerate((43, 48)):                     # y dos por detrás, bajo la gola
        Z.par(xc, 8, 23, xc + 3, 32 - 5 * k, 26, None)
        Z.par(xc, 8, 22, xc + 3, 32 - 5 * k, 23, "celeste")
    # ── la garganta: pozo de gradas en la cara de enfrente (la tapan el hocico y la quijada) ──
    Z.caja(-26, -24, -62, 26, 38, -60, "fauces", 0)
    Z.caja(-20, -16, -62, 20, 32, -59, None)
    Z.caja(-20, -16, -59, 20, 32, -57, "fauces", -1)
    Z.caja(-16, -10, -59, 16, 28, -58, "celeste")
    Z.caja(-13, -7, -59, 13, 25, -58, "fauces", -1)
    Z.caja(-10, 0, -59, 10, 20, -54, None)
    Z.caja(-10, 0, -54, 10, 20, -52, "fauces", -2)
    # ── la cuenca del ojo sellado, en la frente (la tapa la máscara; en la fase 2 se enciende) ──
    Z.caja(-12, 40, -62, 12, 56, -56, "fauces", -2)
    Z.caja(-10, 42, -62, 10, 54, -58, None)
    # ── cuernos de coral: el derecho entero, el izquierdo roto ──
    rama(Z, [(34, 60, 0), (44, 84, 14), (50, 104, 34), (48, 120, 56)], 14, 6)
    rama(Z, [(44, 84, 14), (58, 98, 8), (64, 114, 10)], 8, 4, t0=0.5, t1=3)
    rama(Z, [(48, 96, 26), (54, 98, 50), (56, 108, 64)], 8, 4, t0=0.5, t1=3)
    rama(Z, [(50, 106, 36), (40, 118, 34), (38, 128, 38)], 6, 4, t0=1, t1=3)
    rama(Z, [(-34, 60, 0), (-44, 84, 14), (-50, 100, 30)], 14, 10)
    rama(Z, [(-44, 84, 14), (-58, 98, 8), (-64, 110, 10)], 8, 4, t0=0.5, t1=3)
    # ── detalle pintado y desgaste ──
    for a, b, c, d, e, g in ((-44, 2, -62, 44, 46, -40), (-54, 2, -44, 54, 50, -20), (-62, 2, -24, 62, 54, 14)):
        C = Z.caras(a, b, c, d, e, g)
        for lado in ("der", "izq"):
            escamas(C, lado, None, 10, 7, ("escama",), 1.2)
    T = Z.caras(-50, 46, -62, 50, 64, 22)
    W, H = T.tam("arriba")
    for u0, v0, u1, v1, sem in ((8, 4, 40, 30, 1), (58, 34, 90, 50, 2), (16, 54, 44, 80, 3)):
        T.tapete("arriba", u0, v0, u1, v1, 0.5, sem, "alga", 1)
    percebes(T, "arriba", 68, 62, 6, 31, 8)
    percebes(T, "arriba", 26, 40, 4, 32, 6)
    G = Z.caras(-52, 24, 18, 52, 78, 32)                   # la gola por detrás
    W, H = G.tam("atras")
    for u0, u1 in ((3, 14), (17, 29), (33, 71), (75, 87), (90, 101)):
        M = rect(hoja(W, H), u0, 6 + abs((u0 + u1) // 2 - W // 2) // 3, u1 - u0, 34)
        tono(G, "atras", marco(hoja(W, H), u0 - 1, 5 + abs((u0 + u1) // 2 - W // 2) // 3, u1 - u0 + 2, 36, 1), 1.6, ("escama",))
        hunde(G, "atras", M, 1, ("escama",))
        tono(G, "atras", M, -1.2, ("escama",))
    algas(G, "atras", 34, 70, 4, 26, 41, 1)
    algas(G, "atras", 4, 28, 10, 16, 42, 1)
    percebes(G, "atras", 84, 30, 6, 33, 7)
    percebes(G, "atras", 52, 40, 4, 34, 6)
    N = Z.caras(-40, 8, 26, 40, 44, 34)                    # nuca: bandas como de armadillo
    for v in (12, 24):
        N.junta("atras", [(0, v), (79, v)])
    algas(N, "atras", 6, 30, 25, 14, 43, 1)
    for s, sem in ((1, 51), (-1, 52)):                     # cachetes: unión de placas, percebes y algas bajo la ceja del fondo
        K = Z.caras(-62, 2, -24, 62, 54, 14)
        lado = "der" if s > 0 else "izq"
        algas(K, lado, 6, 22, 2, 10, sem, 1) if s > 0 else algas(K, lado, 16, 32, 2, 10, sem, 1)
    percebes(Z.caras(-54, 2, -44, 54, 50, -20), "izq", 8, 34, 5, 35, 5)
    percebes(Z.caras(-44, 2, -62, 44, 46, -40), "der", 6, 36, 4, 36, 4)
    return Z


def hocico():
    """Mitad derecha del hocico (la izquierda es la misma, volteada). Dientes de bloque colgando por fuera y una hilera chica por dentro."""
    Z = Zona((-2, -2, -152), (36, 48, -58), 71)
    for x1, y1, z0, z1 in ((28, 40, -88, -62), (25, 36, -114, -88), (21, 33, -132, -114), (15, 31, -138, -132)):
        Z.caja(0, 16, z0, x1, y1, z1)
        Z.caja(0, 16, z0, x1, 18, z1, "fauces", -1)
        Z.caja(0, 16, z0, 2, y1 - 3, z1, "fauces", 0)
        Z.caja(x1 - 2, 18, z0, x1, 21, z1, "escama", 1.4)          # labio
    for x0, x1, z0, z1, y0 in ((23, 28, -74, -65, 4), (20, 25, -100, -91, 6), (16, 21, -126, -117, 3)):
        Z.caja(x0, y0 + 3, z0, x1, 17, z1, "hueso")
        Z.caja(x0, y0, z0 + 2, x1, y0 + 3, z1 - 2, "hueso", 1)
    Z.caja(7, 5, -140, 13, 17, -134, "hueso")
    Z.caja(8, 2, -140, 12, 5, -135, "hueso", 1)
    for zc in range(-128, -66, 12):                                  # dientes de adentro (se ven cuando se parte en cuatro)
        Z.caja(2, 11, zc, 6, 16, zc + 5, "hueso", -1)
    for k, zc in enumerate(range(-126, -64, 10)):                    # paladar en costillas
        Z.caja(0, 16, zc, 2, 30, zc + 3, "fauces", 2)
    C = Z.caras(0, 16, -138, 28, 40, -62)
    escamas(C, "der", None, 10, 7, ("escama",), 1.2)
    return Z


def quijada():
    """Mitad derecha de la quijada: rama que sube a la bisagra, piso de la boca y barbilla de proa."""
    Z = Zona((-2, -40, -152), (52, 28, -26), 81)
    Z.caja(28, -22, -62, 40, 4, -44)
    Z.caja(28, -24, -46, 46, 4, -30)
    for x1, y0, z0, z1 in ((28, -20, -88, -62), (25, -17, -114, -88), (21, -14, -134, -114), (17, -11, -144, -134)):
        Z.caja(0, y0, z0, x1, 4, z1)
        Z.caja(0, y0, z0, x1, y0 + 3, z1, "panza", -0.5)
        Z.caja(0, 2, z0, x1 - 5, 4, z1, "fauces", -1)
        Z.caja(0, y0 + 3, z0, 2, 2, z1, "fauces", 0)
        Z.caja(x1 - 2, -3, z0, x1, 0, z1, "escama", 1.4)           # labio
    Z.caja(0, -8, -148, 11, 8, -144)
    Z.caja(0, -11, -148, 11, -8, -144, "panza", -0.5)
    for x0, x1, z0, z1, y1 in ((23, 28, -87, -78, 15), (20, 25, -113, -104, 13)):
        Z.caja(x0, 3, z0, x1, y1 - 3, z1, "hueso")
        Z.caja(x0, y1 - 3, z0 + 2, x1, y1, z1 - 2, "hueso", 1)
    Z.caja(15, 3, -138, 21, 19, -133, "hueso")
    Z.caja(16, 19, -137, 20, 23, -134, "hueso", 1)
    for zc in range(-124, -66, 12):
        Z.caja(2, 4, zc, 6, 8, zc + 5, "hueso", -1)
    C = Z.caras(0, -24, -148, 46, 4, -30)
    escamas(C, "der", None, 10, 7, ("escama",), 1.2)
    algas(C, "der", 6, 30, 24, 12, 61, 1)                          # barbas de alga bajo la barbilla
    algas(C, "der", 70, 100, 22, 14, 62, 1)
    return Z


def nucleo():
    """El corazón de la garganta: cubo de luz con el centro claro. Punto débil."""
    Z = Zona((-12, -4, -72), (12, 24, -54), 91)
    Z.caja(-9, 1, -68, 9, 19, -58, "celeste")
    Z.caja(-6, 4, -70, 6, 16, -68, "celeste")
    Z.caja(-3, 7, -71, 3, 13, -69, "claro")
    return Z


def furia():
    """Fase 2 (pura luz): el ojo sellado de la frente y el marco violeta de la garganta."""
    Z = Zona((-24, -20, -64), (24, 58, -54), 93)
    Z.caja(-10, 42, -59, 10, 54, -58, "violeta")
    Z.caja(-8, 44, -60, 8, 52, -59, "violeta")
    Z.caja(-2, 43, -61, 2, 53, -59, "lila")
    for a, b, c, d in ((-19, -15, 19, -13), (-19, 29, 19, 31), (-19, -15, -17, 31), (17, -15, 19, 31)):
        Z.caja(a, b, -60, c, d, -59, "violeta")
    return Z


def mascara():
    """El sello de bronce: escudo en la frente con el rombo que brilla, tira sobre el hocico y espolón en la punta."""
    Z = Zona((-26, 16, -154), (26, 76, -54), 95)
    Z.caja(-22, 40, -68, 22, 62, -58, "bronce")
    Z.caja(-16, 62, -68, 16, 66, -58, "bronce")
    Z.caja(-10, 66, -68, 10, 70, -58, "bronce")
    Z.caja(-18, 40, -88, 18, 43, -68, "bronce")
    Z.caja(-16, 36, -114, 16, 39, -88, "bronce")
    Z.caja(-16, 36, -90, 16, 43, -88, "bronce")
    Z.caja(-13, 33, -132, 13, 36, -114, "bronce")
    Z.caja(-13, 33, -116, 13, 39, -114, "bronce")
    Z.caja(-10, 31, -138, 10, 34, -132, "bronce")
    Z.caja(-8, 20, -142, 8, 38, -138, "bronce")
    Z.caja(-6, 30, -146, 6, 46, -140, "bronce")
    Z.caja(-4, 40, -150, 4, 54, -144, "bronce")
    C = Z.caras(-22, 40, -68, 22, 70, -58)
    W, H = C.tam("frente")
    M = rombo(hoja(W, H), W // 2, 17, 9, 2)
    rect(M, W // 2 - 1, 16, 3, 3)
    graba(C, "frente", M, "celeste", 1, ("bronce",))
    remaches(C, "frente", [(2, H - 4), (W - 4, H - 4), (2, 10), (W - 4, 10)])
    for k, (z0, z1, w, yy) in enumerate(((-86, -70, 18, 43), (-112, -92, 16, 39), (-130, -118, 13, 36))):   # cuadros hundidos en la tira
        T = Z.caras(-w, yy - 3, z0, w, yy, z1)
        Wt, Ht = T.tam("arriba")
        hunde(T, "arriba", marco(hoja(Wt, Ht), 4, 3, Wt - 8, Ht - 6, 2), 1, ("bronce",))
        tono(T, "arriba", marco(hoja(Wt, Ht), 4, 3, Wt - 8, Ht - 6, 2), -2, ("bronce",))
    return Z


def aleta():
    """Aleta de la cabeza: vela rota con seis varillas. Abanico en el plano XY, la bisagra en (0,0,0)."""
    Z = Zona((-12, -100, -4), (164, 164, 6), 99)
    x, y, _ = Z.xyz(4)
    z = Z.xyz(1)[2]
    a, r = np.degrees(np.arctan2(y, x)), np.hypot(x, y)
    ang, lar = [82, 60, 38, 16, -6, -30], [96, 130, 152, 144, 120, 84]
    borde = np.interp(a, ang[::-1], lar[::-1])
    t = np.zeros_like(a)
    for k in range(5):
        t = np.where((a <= ang[k]) & (a > ang[k + 1]), (ang[k] - a) / (ang[k] - ang[k + 1]), t)
    m = (a < ang[0]) & (a > ang[-1]) & (r > 8) & (r < borde * (0.95 - 0.13 * np.sin(np.pi * t)))
    m &= ~((a < 57) & (a > 43) & (r > 84))          # un gajo arrancado
    m &= ~((a < 10) & (a > -3) & (r > 104))
    m &= ~(np.hypot(x - 84, y - 20) < 9)            # hoyos
    m &= ~(np.hypot(x - 40, y - 80) < 7)
    m &= ~(np.hypot(x - 70, y + 22) < 6)
    m = np.broadcast_to(m & (z >= 1) & (z < 3), Z.L.m.shape).copy()
    membrana(Z, m, r, borde * 0.95, 17)
    for k, (q, l) in enumerate(zip(ang, lar)):
        c, s = np.cos(np.radians(q)), np.sin(np.radians(q))
        d, n = x * c + y * s, np.abs(-x * s + y * c)
        Z.forma((d > 0) & (d < l) & (n < 4.2 - 2.4 * d / l) & (z >= 0) & (z < 4), "hueso", -1)
    Z.caja(-10, -10, -3, 10, 10, 5, "escama", -1)
    Z.caja(-6, -6, -4, 6, 6, 6, "escama", 0.5)
    return Z


# ───────────── armado ─────────────
# cuello: (lienzo, giro absoluto). x>0 = se echa hacia atrás, z>0 = se ladea hacia −X
NUCA = (0, 178, 10)                    # dónde queda la articulación de la cabeza (cubitos): los ojos a 26 studs
CUELLO = (("A", (-30, 6, 20)), ("A", (-12, -4, -6)), ("A", (16, -8, -24)), ("B", (30, 2, -8)), ("B", (6, 6, 16)))
CABEZA = (-18, 8, -5)
TENTACULOS = ((230, -150), (-236, -138), (296, 96), (-300, 120))       # dónde salen (x, z)


def arco(M, nombre, tipo, centro, rumbo, angs, lienzo):
    """Tramos en arco dentro del plano vertical que apunta a `rumbo` (grados). angs = pendiente de cada tramo.
    `centro` = (x, altura del eje en lo más alto, z) del medio del arco. Regresa los marcos."""
    s = ANILLOS[tipo]["s"]
    d, Y = np.array([np.cos(np.radians(rumbo)), 0, np.sin(np.radians(rumbo))]), np.array([0, 1.0, 0])
    ejes, pts = [], [np.zeros(3)]
    for a in angs:
        c, sn = np.cos(np.radians(a)), np.sin(np.radians(a))
        ey, ez = c * d + sn * Y, -sn * d + c * Y
        ejes.append(np.stack([np.cross(ey, ez), ey, ez], 1))
        pts.append(pts[-1] + s * ey)
    pts = np.array(pts)
    medio = (pts[0] + pts[-1]) / 2
    corre = np.array(centro, float) - np.array([medio[0], pts[:, 1].max(), medio[2]])
    padre, marcos = "", []
    for k, R in enumerate(ejes):
        F = Marco((0, 0, 0), pts[k] + corre, R=R)
        F.pieza(M, f"{nombre}{k + 1}", padre, (0, 0, 0), lienzo)
        padre = f"{nombre}{k + 1}"
        marcos.append(F)
    return marcos


def hacer(carpeta):
    M = Modelo("JefeLeviatan", E)
    AN = {t: anillo(t) for t in "ABC"}
    ES = {t: espinas(t) for t in "ABC"}
    # ── cuello ──
    t = np.zeros(3)
    for tipo, giro in CUELLO:                     # de la nuca hacia abajo: dónde empieza el cuello
        t = t - matriz(giro) @ np.array((0, ANILLOS[tipo]["s"], 0), float)
    t, padre, cuello = np.round(t + np.array(NUCA, float)), "", []
    for k, (tipo, giro) in enumerate(CUELLO):
        F = Marco((0, 0, 0), t, giro)
        F.pieza(M, f"Cuello{k + 1}", padre, (0, 0, 0), AN[tipo].L)
        F.pieza(M, f"EspinaCuello{k + 1}", f"Cuello{k + 1}", (0, 0, 0), ES[tipo].L, fase=2)
        cuello.append(F)
        padre, t = f"Cuello{k + 1}", F.a((0, ANILLOS[tipo]["s"], 0))
    cuello[2].pieza(M, "Peto", "Cuello3", (0, 0, 0), peto("A").L, fase=1)
    cuello[4].pieza(M, "Collar", "Cuello5", (0, 0, 0), collar("B").L, fase=1)
    # ── cabeza ──
    H = Marco((0, 0, 0), t, CABEZA)
    H.pieza(M, "Craneo", padre, (0, 0, 0), craneo().L)
    hz, qz = hocico().L, quijada().L
    for s, q in ((1, "D"), (-1, "I")):
        H.pieza(M, "Hocico" + q, "Craneo", (28 * s, 36, -62), hz, espejo=s < 0)
        H.pieza(M, "Quijada" + q, "Craneo", (40 * s, 2, -32), qz, espejo=s < 0)
    H.pieza(M, "Nucleo", "Craneo", (0, 10, -60), nucleo().L)
    H.pieza(M, "Furia", "Craneo", (0, 48, -58), furia().L, fase=2)
    H.pieza(M, "Mascara", "Craneo", (0, 44, -62), mascara().L, fase=1)
    az = aleta().L
    for s, q in ((1, "D"), (-1, "I")):
        H.hijo((64 * s, 30, 16), (0, -26 * s, -5 * s)).pieza(M, "Aleta" + q, "Craneo", (0, 0, 0), az, espejo=s < 0)
    # ── arcos ──
    AD = arco(M, "ArcoD", "B", (198, 40, 64), 12, (54, 18, -18, -54), AN["B"].L)
    AI = arco(M, "ArcoI", "C", (-184, 22, -84), -16, (36, 0, -36), AN["C"].L)
    for k, F in enumerate(AD):
        F.pieza(M, f"EspinaArcoD{k + 1}", f"ArcoD{k + 1}", (0, 0, 0), ES["B"].L, fase=2)
    for k, F in enumerate(AI):
        F.pieza(M, f"EspinaArcoI{k + 1}", f"ArcoI{k + 1}", (0, 0, 0), ES["C"].L, fase=2)
    AD[2].pieza(M, "Silla", "ArcoD3", (0, 0, 0), silla("B").L, fase=1)
    AD[1].pieza(M, "Ancla", "ArcoD2", (0, 0, 0), ancla("B").L)
    q = ANILLOS["C"]
    o = AI[1].a((-10, 20, q["HD"] - 8))
    Marco((0, 0, 0), o, R=AI[1].R @ matriz((76, 0, -10)) @ matriz((0, 68, 0))).pieza(M, "Mastil", "ArcoI2", (0, 0, 0), mastil().L)
    # ── cola ──
    t, padre = np.array((-120, -30, 150), float), ""
    for k, giro in enumerate(((16, 30, -14), (-6, 30, -24))):
        F = Marco((0, 0, 0), t, giro)
        F.pieza(M, f"Cola{k + 1}", padre, (0, 0, 0), AN["C"].L)
        F.pieza(M, f"EspinaCola{k + 1}", f"Cola{k + 1}", (0, 0, 0), ES["C"].L, fase=2)
        padre, t = f"Cola{k + 1}", F.a((0, ANILLOS["C"]["s"], 0))
    Marco((0, 0, 0), t, (-22, 30, -30)).pieza(M, "ColaAleta", padre, (0, 0, 0), colaaleta().L)
    # ── tentáculos (fase 2) ──
    TL = {t: tentaculo(t).L for t in "ABC"}
    for k, (px, pz) in enumerate(TENTACULOS):
        rumbo = float(np.degrees(np.arctan2(px, pz)))
        t, padre = np.array((px, -6, pz), float), ""
        for tipo, cae in zip("ABC", ((-8, 6), (-30, -8), (-58, 10))):
            F = Marco((0, 0, 0), t, (cae[0], rumbo, cae[1] * (1 if k % 2 else -1)))
            F.pieza(M, f"Tentaculo{k + 1}{tipo}", padre, (0, 0, 0), TL[tipo], fase=2)
            padre, t = f"Tentaculo{k + 1}{tipo}", F.a((0, TENT[tipo]["largo"], 0))
    return M.exportar(carpeta)


OLA = letras("""
..........#####......
........###...###....
.......##.......##...
......##...###...##..
......##..##.##..##..
......##..##..#..##..
......##...##....##..
.......##...######...
#.......###..........
##........#####......
.##...........###....
..###...........##...
....#####.......##...
........###....##....
..........######.....
""", 3)


def losa(sem, signo=None):
    """Piso de la arena para la foto de ataque (16×16 studs): pizarra mojada en losas de varios tamaños, con verdín, charcos y, en algunas, la ola labrada."""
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
            C.tono(f, rect(C.hoja(f), i * 32, j * 32, w * 32, q * 32), r.uniform(-1.2, 0.5))
            C.tono(f, rect(C.hoja(f), i * 32, j * 32, w * 32, 1) | rect(C.hoja(f), i * 32, j * 32, 1, q * 32), 1.4)
            C.tono(f, rect(C.hoja(f), i * 32, (j + q) * 32 - 1, w * 32, 1) | rect(C.hoja(f), (i + w) * 32 - 1, j * 32, 1, q * 32), -3)
    if signo is not None:
        M = pegar(C.hoja(f), signo, (n - signo.shape[1]) // 2, (n - signo.shape[0]) // 2)
        C.hundir(f, M, 1), C.tono(f, M, -2.5, -1)
    for k in range(2):
        C.grieta(f, int(r.integers(10, 118)), int(r.integers(10, 118)), float(r.uniform(-1, 1)), float(r.uniform(-1, 1)), 30, sem + k)
    for k in range(3):                                   # charcos: manchas más oscuras y lisas
        u, v, w, q = int(r.integers(4, 90)), int(r.integers(4, 90)), int(r.integers(12, 30)), int(r.integers(8, 20))
        M = rect(C.hoja(f), u + 3, v, w - 6, q) | rect(C.hoja(f), u, v + 3, w, q - 6)
        C.tono(f, M, -2.2)
        C.tono(f, rect(C.hoja(f), u + 5, v + 2, w // 3, 1), 3.5)
    for k in range(3):
        u, v = int(r.integers(0, 96)), int(r.integers(0, 96))
        C.tapete(f, u, v, u + int(r.integers(16, 30)), v + int(r.integers(12, 26)), 0.45, sem + 3 * k, "alga", 1)
    return L


def piso_arena(carpeta):
    for nombre, L in (("JefeLeviatanLosaA", losa(301)), ("JefeLeviatanLosaB", losa(302)), ("JefeLeviatanLosaC", losa(303, OLA))):
        M = Modelo(nombre, E)
        M.pieza(nombre, "", (0, 0, 0), L)
        M.exportar(carpeta)


def medir():
    """Cuánta textura y cuántos triángulos gasta cada lienzo (para repartir el presupuesto)."""
    import tempfile
    AN = {t: anillo(t) for t in "ABC"}
    cosas = dict(anilloA=AN["A"], anilloB=AN["B"], anilloC=AN["C"], craneo=craneo(), hocico=hocico(), quijada=quijada(), mascara=mascara(), aleta=aleta(), colaaleta=colaaleta(),
                 peto=peto(), collar=collar(), silla=silla(), ancla=ancla(), mastil=mastil(), tentA=tentaculo("A"), tentB=tentaculo("B"), tentC=tentaculo("C"), espinasA=espinas("A"))
    with tempfile.TemporaryDirectory() as d:
        for n, Z in cosas.items():
            m = Modelo("_" + n, E)
            m.pieza(n, "", (0, 0, 0), Z.L)
            f = m.exportar(d)
            print(f"   {n}: {m.area} px de textura")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "medir":
        medir()
    else:
        carpeta = sys.argv[1] if len(sys.argv) > 1 else "sal"
        piso_arena(carpeta)
        hacer(carpeta)
