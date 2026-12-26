"""Ruinas y campamentos en pixel art para «Cazadores de Reliquias»: dos modelos, `Ruinas` y `Campamento`.

Uso: ruinas.py [ruinas|campamento|todo] [carpeta] [Pieza,Pieza…]
El relieve se PINTA (tonos sobre la piel: no cuesta triángulos) y sólo se esculpe lo que cambia la silueta.
Primera parte: herramientas (lienzo centrado, pintura sobre la piel, luces pegadas y un exportador que junta varios
lienzos, girados o no, en UNA pieza), todo por fuera de taller.py. Segunda parte: las piezas."""
import sys
import io
import json
import struct
from pathlib import Path

from taller import *

for _n, _m in {
    # los mismos verdes, madera y carbón de naturaleza.py, para que combine
    "hoja": Material(["#0B2824", "#0E3A2A", "#14522C", "#206E2B", "#38902F", "#5DAE33", "#8ACA3D", "#B9E257", "#E2F588"], 4, ruido=0.55, filo=0.75),
    "tronco": Material(["#1B1120", "#2D1C28", "#43282B", "#5B392D", "#754F34", "#906841", "#AC8454", "#C6A06C"], 3, ruido=0.7),
    "carbon": Material(["#07060A", "#100D13", "#1B161C", "#292027", "#392C30", "#4C3B3A", "#625048"], 2, ruido=0.7),
    "hierro": Material(["#0E1118", "#1A1F2B", "#2A3140", "#3E4859", "#566378", "#74839A", "#9AA8BC", "#C4CFDD"], 3, 0.3, 0.5, 0.5, 1.2),
    "lona": Material(["#2A0A12", "#47101A", "#6B1620", "#8F2024", "#B3302A", "#CF4A34", "#E26D47", "#F09662"], 4, ruido=0.6, filo=0.8),
    "parche": Material(["#3B2A1C", "#5A4329", "#7C6038", "#9E7F4C", "#BE9F66", "#D9BF86", "#EDDBAA"], 3, ruido=0.6, filo=0.8),
    "barro": Material(["#2E120A", "#4D1F0F", "#702F15", "#93421C", "#B25A28", "#CB7738", "#DE9650", "#EDB672"], 4, ruido=0.6),
    "hueso": Material(["#3A3026", "#5E5140", "#84755C", "#A8997A", "#C8BB9B", "#E2D8BA", "#F4EED8", "#FFFDF0"], 5, ruido=0.6),
    "lapis": Material(["#070C2A", "#0C1646", "#122468", "#1A368E", "#2650B4", "#3A72D2", "#5E9AE6", "#93C2F5"], 3, 0.1, 0.55, 0.5, 1.1),
    "negro": Material(["#020203", "#050508", "#09090E", "#101018"], 1, ruido=0.3, filo=0.2),
    "venda": Material(["#3D3524", "#5C5238", "#7D7150", "#9E926B", "#BDB28A", "#D8CFAA", "#EDE7CB"], 4, ruido=0.6),
    "joya": Material(["#3A0612", "#6B0B1E", "#A0142C", "#D2263E", "#F0506A", "#FF94A6"], 3, 0.2, 0.4, 0.4, 1.2),
    "joyaB": Material(["#06302E", "#0A5550", "#108078", "#1CAEA0", "#4FD8C4", "#A6F5E6"], 3, 0.2, 0.4, 0.4, 1.2),
    "pluma": Material(["#0A2A3A", "#0E4A5C", "#147080", "#1E9AA0", "#44C4BC", "#8CE6D6"], 3, ruido=0.5),
    "fuegoBajo": Material(luz="#FF8A1E", derrame=2, fuerza=0.4),
    "caldo": Material(luz="#52F06A", derrame=2, fuerza=0.4),
}.items():
    material(_n, _m)

IDX = {l: i for i, l in enumerate(LADOS)}
PIEDRAS = ("piedra", "piedraOscura")


def gordo(r, forma, k):
    n = [s // k + 1 for s in forma]
    a = r.random(n)
    for e in range(len(forma)):
        a = np.repeat(a, k, e)
    return a[tuple(slice(0, s) for s in forma)]


class Lz(Lienzo):
    """Lienzo con coordenadas centradas: x y z medidos desde el centro de la base (x, z) y el piso (y). El frente es z negativo.
    Puede esconder caras que nadie ve (la base contra el piso)."""
    def __init__(self, w, h, d, sem=1, mx=6, my=6, mz=None, bajo=0, k=1.0):
        mz = mx if mz is None else mz
        super().__init__(w + 2 * mx, h + my + bajo, d + 2 * mz, (-(w // 2 + mx), -bajo, -(d // 2 + mz)), sem)
        self.cx, self.cy, self.cz = w // 2 + mx, bajo, d // 2 + mz
        self.oculto, self.k = {}, k
        self.prot = np.zeros(self.m.shape, bool)  # donde hay símbolos: ahí no se pinta musgo
        self.r = np.random.default_rng(sem)

    def b(self, x0, y0, z0, x1, y1, z1):
        return (int(x0 + self.cx), int(y0 + self.cy), int(z0 + self.cz), int(x1 + self.cx), int(y1 + self.cy), int(z1 + self.cz))

    def cj(self, x0, y0, z0, x1, y1, z1, mat="piedra", tono=0.0):
        b = self.b(x0, y0, z0, x1, y1, z1)
        z = np.s_[b[0]:b[3], b[1]:b[4], b[2]:b[5]]
        self.m[z] = NUM[mat] if mat else AIRE
        self.t[z] = tono
        return b

    def quita(self, x0, y0, z0, x1, y1, z1):
        return self.cj(x0, y0, z0, x1, y1, z1, None)

    def esconder(self, lado, M):
        self.oculto[lado] = self.oculto.get(lado, False) | M

    def sin_piso(self):
        M = np.zeros(self.m.shape, bool)
        M[:, 0, :] = True
        if self.cy == 0:
            self.esconder("abajo", M)
        else:
            M[:, :self.cy + 1, :] = True
            self.esconder("abajo", M)
        return self

    def gemelo(self, alza=0.3):
        """Lienzo de luces pegadas a la piel de éste (sale como `<pieza>_luz`)."""
        G = Lz.__new__(Lz)
        Lienzo.__init__(G, *self.m.shape, tuple(self.origen), self.semilla)
        G.cx, G.cy, G.cz, G.oculto, G.k, G.r = self.cx, self.cy, self.cz, {}, self.k, self.r
        G.cara, G.alza = np.full(G.m.shape, -1, np.int8), alza
        G.prot = self.prot
        return G

    def hornear(self):
        c = super().hornear()
        for lado in LADOS:
            if lado in self.oculto:
                vis, j, col, me, ru = c[lado]
                c[lado] = (vis & ~self.oculto[lado], j, col, me, ru)
        return c

    def piel(self, lado, caja=None):
        return Piel(self, lado, caja)

    def muerde(self, caja, cuantos=5, tam=(3, 7), sem=0, arriba=0.6):
        """Mordidas gordas en esquinas y aristas de una caja (en rejilla): pedazos que se cayeron. Pocas y grandes: cuestan triángulos."""
        r = np.random.default_rng(self.semilla * 31 + sem)
        x0, y0, z0, x1, y1, z1 = caja
        lo, hi = (x0, y0, z0), (x1, y1, z1)
        for _ in range(cuantos):
            s = [int(r.integers(tam[0], tam[1] + 1)) for _ in range(3)]
            lado = [int(r.integers(2)) for _ in range(3)]
            if r.random() < arriba:
                lado[1] = 1
            libre = int(r.integers(4))  # 3 = esquina
            z = []
            for e in range(3):
                if e == libre:
                    largo = int(r.integers(tam[0] + 2, tam[1] * 2 + 2))
                    a = int(r.integers(lo[e], max(lo[e] + 1, hi[e] - largo)))
                    z.append(slice(a, a + largo))
                else:
                    z.append(slice(hi[e] - s[e], hi[e]) if lado[e] else slice(lo[e], lo[e] + s[e]))
            self.m[tuple(z)] = AIRE

    def mata(self, x0, y0, z0, x1, y1, z1, mat="hoja"):
        """Copete de hojas en bloque (cuesta ~12 triángulos): sólo donde cambia la silueta."""
        b = self.cj(x0, y0, z0, x1, y1, z1, mat)
        z = np.s_[b[0]:b[3], b[1]:b[4], b[2]:b[5]]
        g = gordo(self.r, self.m[z].shape, 2)
        self.t[z] = np.where(g > 0.8, 2, np.where(g > 0.5, 1, np.where(g < 0.2, -1.5, 0)))
        return b


class Piel:
    """La piel de un lienzo vista desde un lado. Matrices [a, b]: frente/atrás [x, y]; der/izq [z, y]; arriba/abajo [x, z]. (rejilla)
    caja: sólo mira dentro de esa caja de rejilla."""
    def __init__(self, L, lado, caja=None):
        self.L, self.lado = L, lado
        self.eje, self.sg = LADOS[lado]
        sol = L.m > 0
        if caja is not None:
            s2 = np.zeros_like(sol)
            z = np.s_[caja[0]:caja[3], caja[1]:caja[4], caja[2]:caja[5]]
            s2[z] = sol[z]
            sol = s2
        n = sol.shape[self.eje]
        d = sol.argmax(self.eje) if self.sg < 0 else n - 1 - np.flip(sol, self.eje).argmax(self.eje)
        ok = sol.any(self.eje)
        self.d, self.ok = (d.T, ok.T) if self.eje == 0 else (d, ok)
        self.n = self.d.shape
        self.c0 = {0: (L.cz, L.cy), 1: (L.cx, L.cz), 2: (L.cx, L.cy)}[self.eje]  # dónde cae el (0, 0) centrado

    def tres(self, a, b, k):
        return (k, b, a) if self.eje == 0 else (a, k, b) if self.eje == 1 else (a, b, k)

    def idx(self, M):
        M = M & self.ok
        a, b = np.nonzero(M)
        return self.tres(a, b, self.d[M])

    def hoja(self):
        return np.zeros(self.n, bool)

    def rect(self, a0, b0, a1, b1, M=None):
        """Rectángulo en coordenadas centradas (a = x o z; b = y o z)."""
        M = self.hoja() if M is None else M
        M[max(0, int(a0 + self.c0[0])):max(0, int(a1 + self.c0[0])), max(0, int(b0 + self.c0[1])):max(0, int(b1 + self.c0[1]))] = True
        return M

    def pon(self, D, ac, bc, M=None):
        """Pega un dibujo del taller ([v][u], v hacia abajo) centrado en (ac, bc) centradas."""
        M = self.hoja() if M is None else M
        P = D[::-1].T if self.eje != 1 else D.T
        a0, b0 = int(round(ac + self.c0[0] - P.shape[0] / 2)), int(round(bc + self.c0[1] - P.shape[1] / 2))
        M[a0:a0 + P.shape[0], b0:b0 + P.shape[1]] |= P
        return M

    def mats(self, *nombres):
        M = np.zeros(self.n, bool)
        M[self.ok] = np.isin(self.L.m[self.idx(self.ok)], [NUM[n] for n in nombres])
        return M

    def tono(self, M, dt):
        M = M & self.ok
        i = self.idx(M)
        self.L.t[i] = np.clip(self.L.t[i] + (dt[M] if not np.isscalar(dt) else dt), -9, 9)

    def mat(self, M, mat, tono=None, sobre=None):
        M = M & self.ok
        if sobre:
            M &= self.mats(*sobre)
        if mat == "hoja":
            Q = np.zeros(self.n, bool)
            Q[self.ok] = self.L.prot[self.idx(self.ok)]
            M &= ~Q
        i = self.idx(M)
        self.L.m[i] = NUM[mat]
        if tono is not None:
            self.L.t[i] = tono if np.isscalar(tono) else tono[M]
        return M

    def luz(self, G, M, mat="turquesa", surco=-2.6, sobre=None):
        """Símbolo de luz pegado encima de la piel (malla aparte): no parte la cara. Alrededor, surco oscuro pintado."""
        M = M & self.ok
        if sobre:
            M &= self.mats(*sobre)
        if surco:
            D = M.copy()
            D[1:] |= M[:-1]
            D[:-1] |= M[1:]
            D[:, 1:] |= M[:, :-1]
            D[:, :-1] |= M[:, 1:]
            self.tono(D & ~M, surco)
            self.tono(M, -3)
            D2 = D.copy()
            D2[1:] |= D[:-1]
            D2[:-1] |= D[1:]
            D2[:, 1:] |= D[:, :-1]
            D2[:, :-1] |= D[:, 1:]
            self.L.prot[self.idx(D2)] = True
        i = self.idx(M)
        G.m[i] = NUM[mat]
        G.cara[i] = IDX[self.lado]
        return M

    def labios(self):
        """Cubitos de la piel con aire encima (orillas de repisa). Sólo vistas de lado."""
        a, b = np.nonzero(self.ok)
        k = self.d[self.ok]
        arr = self.L.m[self.tres(a, np.minimum(b + 1, self.n[1] - 1), k)] == 0
        M = np.zeros(self.n, bool)
        M[a, b] = arr | (b == self.n[1] - 1)
        return M


# ───────────── pintura ─────────────
def sillares(P, r, alto=10, ancho=(14, 26), mats=("piedra",), filas=None, fuerza=1.0, zona=None, b0=0, var=(-0.9, -0.5, 0, 0, 0.4, 0.8)):
    """Bloques de piedra PINTADOS: cada uno con su tono, canto de arriba claro, junta oscura abajo y a la derecha."""
    na, nb = P.n
    T = np.zeros(P.n, np.float32)
    if filas is None:
        filas, b = [], b0 + P.c0[1]
        while b < nb:
            filas.append(b)
            b += alto if np.isscalar(alto) else int(r.integers(alto[0], alto[1] + 1))
        filas.append(nb)
    else:
        filas = [f + P.c0[1] for f in filas]
    for b, b1 in zip(filas[:-1], filas[1:]):
        b, b1 = max(0, int(b)), min(nb, int(b1))
        if b1 - b < 2:
            continue
        a = -int(r.integers(0, ancho[1]))
        while a < na:
            w = int(r.integers(ancho[0], ancho[1] + 1))
            a0, a1 = max(a, 0), min(a + w, na)
            if a1 > a0:
                T[a0:a1, b:b1] += r.choice(var)
                T[a0:a1, b1 - 1] += 1.0
                T[a0, b + 1:b1 - 1] += 0.5
                T[a1 - 1, b:b1] -= 1.6
                T[a0:a1, b] -= 2.4
            a += w
    M = P.mats(*mats)
    if zona is not None:
        M &= zona
    P.tono(M, T * fuerza)


def grieta(P, r, a, b, largo, da=0.0, db=-1.0, hondo=-3.0, ramas=1):
    """Grieta pintada que camina temblando desde (a, b) centradas."""
    M = P.hoja()
    a, b = a + P.c0[0], b + P.c0[1]

    def anda(a, b, da, db, n, k):
        for _ in range(n):
            if not (0 <= int(a) < P.n[0] and 0 <= int(b) < P.n[1]):
                return
            M[int(a), int(b)] = True
            a += da + r.integers(-1, 2) * 0.7
            b += db + r.integers(-1, 2) * 0.3
            if k and r.random() < 0.07:
                anda(a, b, db * (1 if r.random() < 0.5 else -1), da - 0.5, n // 3, k - 1)
    anda(a, b, da, db, largo, ramas)
    P.tono(M, hondo)
    B = np.zeros_like(M)
    B[1:, :-1] = M[:-1, 1:]
    P.tono(B & ~M, 0.9)
    return M


def mugre(P, alto=10, fuerza=1.3):
    """La piedra se oscurece hacia el suelo."""
    T = np.zeros(P.n, np.float32)
    for k in range(alto):
        T[:, P.c0[1] + k] = -fuerza * (1 - k / alto)
    P.tono(P.mats(*PIEDRAS), T)


def tonos_hoja(r, n):
    g = gordo(r, n, 2)
    return np.where(g > 0.8, 2, np.where(g > 0.5, 1, np.where(g < 0.22, -2, 0))).astype(np.float32)


def escurre(P, r, largo=(0, 0, 1, 2, 3, 4, 6, 9), fuerza=1.0, celda=12, corte=0.42, mat="hoja", sobre=("piedra", "piedraOscura", "oro"), zona=None):
    """Musgo PINTADO que cuelga de las orillas de arriba: tiras de 2 de ancho y largo distinto, en manchones."""
    na, nb = P.n
    lab = P.labios() & P.mats(*sobre, mat)
    if zona is not None:
        lab &= zona
    onda = ruido3((na, 1, 1), celda, int(r.integers(1 << 30)))[:, 0, 0]
    hilo = np.repeat(r.integers(0, len(largo), na // 2 + 1), 2)[:na]
    M = np.zeros(P.n, bool)
    verde = P.mats(mat)
    for a, b in zip(*np.nonzero(lab)):
        l = int(largo[hilo[a]] * float(np.clip((onda[a] - corte) * 5 + 0.8 * verde[a, b], 0, 1.7)) * fuerza + 0.5)
        if l > 0:
            M[a, b] = True
        for k in range(1, l + 1):
            if b - k < 0 or not P.ok[a, b - k] or abs(int(P.d[a, b - k]) - int(P.d[a, b])) > 2:
                break
            M[a, b - k] = True
    T = tonos_hoja(r, P.n)
    Pt = np.zeros_like(M)
    Pt[:, 1:] = M[:, 1:] & ~M[:, :-1]
    T[Pt] -= 1
    M = P.mat(M, mat, T, sobre=sobre + (mat,))
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]
    P.tono(S & ~M, -1.3)
    return M


def tapete(P, r, lleno=0.35, celda=9, mat="hoja", sobre=("piedra", "piedraOscura"), orilla=0.0, zona=None):
    """Manchas de musgo PINTADAS (para tapas y caras): ruido en manchones, más en la orilla si se pide."""
    a = ruido3((*P.n, 1), celda, int(r.integers(1 << 30)))[..., 0] * 0.7 + ruido3((*P.n, 1), 3, int(r.integers(1 << 30)))[..., 0] * 0.3
    if orilla:
        ok = P.ok
        lejos = np.zeros(P.n, np.float32)
        q = ok.copy()
        for k in range(6):
            q2 = q.copy()
            q2[1:] &= q[:-1]
            q2[:-1] &= q[1:]
            q2[:, 1:] &= q[:, :-1]
            q2[:, :-1] &= q[:, 1:]
            lejos += q2
            q = q2
        a = a + orilla * (1 - lejos / 6) * 0.25
    a = a[::2, ::2]
    a = np.repeat(np.repeat(a, 2, 0), 2, 1)[:P.n[0], :P.n[1]]  # pixel gordo: manchas limpias
    M = a > 1 - lleno * 0.75 - 0.1
    M2 = M.astype(int)
    n = sum(np.roll(np.roll(M2, x, 0), y, 1) for x in (-1, 0, 1) for y in (-1, 0, 1))
    M &= n >= 5
    if zona is not None:
        M &= zona
    return P.mat(M, mat, tonos_hoja(r, P.n), sobre=sobre)


def liana_p(P, r, a, b, largo, mat="hoja"):
    """Liana delgada pintada que cuelga desde (a, b) centradas, con hojitas a los lados."""
    a, b = int(a + P.c0[0]), int(b + P.c0[1])
    for k in range(largo):
        bb = b - k
        if bb < 0 or not (2 <= a < P.n[0] - 3) or not P.ok[a, bb]:
            break
        M = P.hoja()
        M[a, bb] = True
        P.mat(M, mat, -2)
        if k % 4 == 1:
            s = 1 if (k // 4) % 2 else -1
            M = P.hoja()
            M[min(a, a + 2 * s):max(a, a + 2 * s) + 1, max(0, bb - 2):bb + 1] = True
            M[a, :] = False
            P.mat(M, mat, float(r.integers(0, 3)))
        if r.random() < 0.1:
            a += int(r.integers(-1, 2))


def greca(P, b, a0, a1, paso=8, alto=5, dt=-2.2, mats=PIEDRAS):
    """Cenefa PINTADA de ganchos cuadrados a la altura b (centrada), de a0 a a1."""
    D = letras("#####.\n#.....\n#.###.\n#...#.\n#####.") if alto >= 5 else letras("###.\n#...\n###.")
    M = P.hoja()
    a = a0
    while a + D.shape[1] <= a1:
        P.pon(D, a + D.shape[1] / 2, b + D.shape[0] / 2, M)
        a += paso if alto >= 5 else 5
    P.tono(M & P.mats(*mats), dt)
    return M


def marco_p(P, a0, b0, a1, b1, g=1, dt=-2.2, luz=0.9):
    """Marco hundido PINTADO: raya oscura con su canto claro."""
    M = P.rect(a0, b0, a1, b1) & ~P.rect(a0 + g, b0 + g, a1 - g, b1 - g)
    P.tono(M, dt)
    if luz:  # canto claro por dentro, abajo
        P.tono(P.rect(a0 + g, b0 - g, a1 - g, b0), luz)
    return M


# símbolos (dibujos [v][u])
def s_cuadros(n, g=3):
    return cuadros(hoja(n, n), 0, 0, n, g)


def s_espiral(n, g=3, giro=0):
    return espiral(hoja(n, n), 0, 0, n, g, giro)


def s_marco(w, h, g=2):
    return marco(hoja(w, h), 0, 0, w, h, g)


def s_rombo(r, g=3):
    return rombo(hoja(2 * r + 1, 2 * r + 1), r, r, r, g)


def s_barras(g=3, largos=(3, 6, 3), sep=2):
    """Punto-raya-punto en vertical."""
    h = sum(largos) + sep * (len(largos) - 1)
    M, v = hoja(g, h), 0
    for l in largos:
        rect(M, 0, v, g, l)
        v += l + sep
    return M


# ───────────── exportador: varias partes (giradas) = una pieza ─────────────
class Mod(Modelo):
    """Como Modelo, pero las partes con el mismo nombre se funden en una sola malla (y una `_luz` por color).
    Cada lienzo puede traer `k` (agranda) y la parte `en`/`giro` alrededor de `articulacion`."""
    def _atlas(self, mallas):
        self.areas = {}
        for m in mallas:
            self.areas[m["nombre"]] = self.areas.get(m["nombre"], 0) + sum((c[3][2] + 2) * (c[3][3] + 2) for c in m["caras"] if c[4] is not None)
        try:
            super()._atlas(mallas)
        except AssertionError:
            tot = sum(self.areas.values())
            print(f"NO CABE. área por pieza, total {tot / 1024 ** 2:.0%} de 1024²:")
            for n, a in sorted(self.areas.items(), key=lambda q: -q[1]):
                print(f"   {n:14s} {a / 1024 ** 2:6.1%}")
            raise

    def _escribir(self, mallas, carpeta):
        nodos, accesos, vistas, datos, materiales, geom = [], [], [], bytearray(), [], []
        ficha = dict(ejes="Roblox: +X derecha, +Y arriba, frente −Z", escala=self.escala, piezas=[])

        def guarda(b, destino=None):
            while len(datos) % 4:
                datos.append(0)
            vistas.append(dict(buffer=0, byteOffset=len(datos), byteLength=len(b), **({"target": destino} if destino else {})))
            datos.extend(b)
            return len(vistas) - 1

        def acceso(a, tipo, comp, destino):
            v = guarda(a.tobytes(), destino)
            d = dict(bufferView=v, componentType=comp, count=len(a), type=tipo)
            if tipo == "VEC3":
                d["min"], d["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
            accesos.append(d)
            return len(accesos) - 1

        def png(a):
            b = io.BytesIO()
            Image.fromarray(a).save(b, "PNG", optimize=True)
            return b.getvalue()

        imagenes = [dict(bufferView=guarda(png(self.A)), mimeType="image/png"), dict(bufferView=guarda(png(self.B)), mimeType="image/png")]
        materiales.append(dict(name="pixel", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicRoughnessTexture=dict(index=1), metallicFactor=1, roughnessFactor=1)))
        luces, total, cuenta = {}, 0, {}
        grupos = {}
        for m in mallas:
            grupos.setdefault((m["nombre"], m["luz"]), []).append(m)
        conpiel = {n for (n, luz) in grupos if not luz}
        EPS = 0.012
        for (nombre0, luz), ms in grupos.items():
            Vt, Nt, Ut, It = [], [], [], []
            for m in ms:
                L, V, N, U, I = m["L"], [], [], [], []
                for (eje, s, i, (v, u, h, w), q), d in zip(m["caras"], m["donde"]):
                    plano = i + (1 if s > 0 else 0) + s * L.alza
                    e1, e2 = [e for e in range(3) if e != eje]
                    esq = []
                    for fv, fu in ((0, 0), (0, 1), (1, 1), (1, 0)):
                        p = [0.0] * 3
                        p[eje] = plano
                        p[e1] = v + h * fv + (EPS if fv else -EPS)
                        p[e2] = u + w * fu + (EPS if fu else -EPS)
                        esq.append(p)
                    n = [0.0] * 3
                    n[eje] = float(s)
                    k = len(V)
                    V += esq
                    N += [n] * 4
                    if d:
                        x, y = d["x"], d["y"]
                        U += [((x + w * fu) / self.W, (y + h * fv) / self.H) for fv, fu in ((0, 0), (0, 1), (1, 1), (1, 0))]
                    else:
                        U += [(0, 0)] * 4
                    a, b, c = np.array(esq[0]), np.array(esq[1]), np.array(esq[2])
                    bien = np.dot(np.cross(b - a, c - a), n) > 0
                    I += [k, k + 1, k + 2, k, k + 2, k + 3] if bien else [k, k + 2, k + 1, k, k + 3, k + 2]
                if not V:
                    continue
                V = (np.array(V) + L.origen) * getattr(L, "k", 1.0)
                N = np.array(N)
                V = V + m["en"]
                if any(m["giro"]):
                    R = matriz(m["giro"])
                    V = (V - m["art"]) @ R.T + m["art"]
                    N = N @ R.T
                It += [x + sum(len(q) for q in Vt) for x in I]
                Vt.append(V), Nt.append(N), Ut.append(np.array(U))
            if not Vt:
                continue
            V, N, U, I = np.concatenate(Vt) / self.escala, np.concatenate(Nt), np.concatenate(Ut), It
            lo, hi = V.min(0), V.max(0)
            centro = (lo + hi) / 2
            V = V - centro
            giro = np.array([-1, 1, -1])
            V, N = (V * giro).astype(np.float32), (N * giro).astype(np.float32)
            nombre, duena = nombre0, not luz
            if luz:
                if nombre not in conpiel:
                    conpiel.add(nombre)
                    duena = True
                else:
                    cuenta[nombre] = cuenta.get(nombre, 0) + 1
                    nombre += "_luz" + (str(cuenta[nombre]) if cuenta[nombre] > 1 else "")
                if luz not in luces:
                    c = [((x / 255) ** 2.2) for x in rgb(luz)]
                    materiales.append(dict(name="luz" + luz[1:], pbrMetallicRoughness=dict(baseColorFactor=c + [1], metallicFactor=0, roughnessFactor=1), emissiveFactor=c))
                    luces[luz] = len(materiales) - 1
            tri = len(I) // 3
            total += tri
            prim = dict(attributes=dict(POSITION=acceso(V, "VEC3", 5126, 34962), NORMAL=acceso(N, "VEC3", 5126, 34962)),
                        indices=acceso(np.array(I, np.uint32), "SCALAR", 5125, 34963), material=luces[luz] if luz else 0)
            if not luz:
                prim["attributes"]["TEXCOORD_0"] = acceso(U.astype(np.float32), "VEC2", 5126, 34962)
            geom.append(dict(name=nombre, primitives=[prim]))
            nodos.append(dict(name=nombre, mesh=len(geom) - 1, translation=[float(x) for x in centro * giro]))
            ficha["piezas"].append(dict(nombre=nombre, padre=("" if duena else nombre0), articulacion=[0, 0, 0],
                                        centro=[round(float(x), 4) for x in centro], tam=[round(float(x), 4) for x in hi - lo], triangulos=tri,
                                        luz=bool(luz), junta=duena, color=luz, atlas=self.W))
        ficha["triangulos"] = total
        g = dict(asset=dict(version="2.0", generator="taller"), scene=0, scenes=[dict(nodes=list(range(len(nodos))))], nodes=nodos, meshes=geom, materials=materiales,
                 textures=[dict(sampler=0, source=0), dict(sampler=0, source=1)], images=imagenes, samplers=[dict(magFilter=9728, minFilter=9728, wrapS=33071, wrapT=33071)],
                 accessors=accesos, bufferViews=vistas, buffers=[dict(byteLength=len(datos))])
        while len(datos) % 4:
            datos.append(0)
        j = json.dumps(g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        glb = struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(datos)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(datos), 0x004E4942) + bytes(datos)
        (carpeta / f"{self.nombre}.glb").write_bytes(glb)
        (carpeta / f"{self.nombre}.json").write_text(json.dumps(ficha, ensure_ascii=False, indent=1))
        Image.fromarray(self.A).save(carpeta / f"{self.nombre}_color.png")
        print(f"{self.nombre}: {len(nodos)} mallas, {total} triángulos, textura {self.W}×{self.H} (usada {self.usado:.0%}), {len(glb) // 1024} KB")
        return ficha


def resumen(ficha, topes):
    t = {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3))
        a["tri"] += z["triangulos"]
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], z["centro"][i] - z["tam"][i] / 2)
            a["hi"][i] = max(a["hi"][i], z["centro"][i] + z["tam"][i] / 2)
    for n, a in t.items():
        tope = topes.get(n, 0)
        print(f"  {n:14s} {a['tri']:5d}/{tope:5d} {'  ' if a['tri'] <= tope else '¡¡'} " + " × ".join(f"{h - l:5.2f}" for l, h in zip(a["lo"], a["hi"]))
              + "   x[%.2f,%.2f] y[%.2f,%.2f] z[%.2f,%.2f]" % (a["lo"][0], a["hi"][0], a["lo"][1], a["hi"][1], a["lo"][2], a["hi"][2]))
    return t


# ════════════════════════════ PIEZAS ════════════════════════════
CUATRO = ("frente", "der", "atras", "izq")


def acabar(L, r, alto=10, ancho=(14, 26), lados=CUATRO, filas=None, tapa=True, mug=8, mats=("piedra",)):
    """Pinta los bloques en los lados y la tapa."""
    for lado in lados:
        P = L.piel(lado)
        sillares(P, r, alto, ancho, mats, filas)
        if mug:
            mugre(P, mug)
    if tapa:
        sillares(L.piel("arriba"), r, 16, (14, 28), mats, fuerza=0.8)


def verde(L, r, fuerza=1.0, tapa=0.35, lados=CUATRO, largo=(0, 0, 1, 2, 3, 4, 6, 9), corte=0.42):
    """Musgo pintado: manchas arriba y tiras que escurren por los lados."""
    if tapa:
        tapete(L.piel("arriba"), r, tapa, orilla=1.0)
    for lado in lados:
        escurre(L.piel(lado), r, largo, fuerza, corte=corte)


def pieza(*partes):
    return list(partes)


def P_(L, en=(0, 0, 0), giro=(0, 0, 0), art=(0, 0, 0)):
    return (L, dict(en=en, giro=giro, articulacion=art))


def signo_fuste(L, G, caja, lado, tam=18, barras=True):
    """El signo de las columnas: cuadros con punto y, arriba y abajo, raya y punto."""
    P = L.piel(lado, caja)
    a, b = (caja[2 if P.eje == 0 else 0] + caja[5 if P.eje == 0 else 3]) / 2 - P.c0[0], (caja[1] + caja[4]) / 2 - P.c0[1]
    M = P.pon(s_cuadros(tam, 3), a, b)
    if barras:
        P.pon(s_barras(3, (5, 3)), a, b + tam / 2 + 7, M)
        P.pon(s_barras(3, (3, 5)), a, b - tam / 2 - 7, M)
    P.luz(G, M)


# ───────────── columna por partes ─────────────
def basa():
    L = Lz(72, 32, 72, 3)
    r = L.r
    c = [L.cj(-36, 0, -36, 36, 12, 36), L.cj(-32, 12, -32, 32, 22, 32), L.cj(-28, 22, -28, 28, 32, 28)]
    L.muerde(c[0], 4, (3, 6), 1), L.muerde(c[1], 2, (3, 5), 2), L.muerde(c[2], 2, (2, 4), 3)
    acabar(L, r, filas=[0, 12, 22, 32], ancho=(16, 28))
    for lado in CUATRO:
        P = L.piel(lado, c[1])
        greca(P, 14, -28, 28, 8, 5, -1.8)
    verde(L, r, 1.0, 0.45)
    L.mata(-36, 10, -38, -24, 14, -32), L.mata(20, 20, 30, 34, 24, 34)
    return pieza(P_(L.sin_piso()))


def fuste(tipo="signo"):
    H = 64 if tipo == "roto" else 80
    L = Lz(52, H, 52, {"signo": 4, "liso": 5, "roto": 6}[tipo])
    r = L.r
    G = L.gemelo()
    cu = L.cj(-24, 0, -24, 24, H, 24)
    c0 = L.cj(-26, 0, -26, 26, 8, 26)
    if tipo != "roto":
        c1 = L.cj(-26, H - 8, -26, 26, H, 26)
        L.muerde(c1, 3, (2, 5), 4)
    L.muerde(c0, 2, (2, 5), 5, 1.0)
    L.muerde(L.b(-24, 8, -24, 24, H - 8, 24), 3, (2, 5), 6, 0.3)
    if tipo == "signo":
        L.quita(-13, 16, -24, 13, 64, -22), L.quita(-13, 16, 22, 13, 64, 24), L.quita(-24, 16, -13, -22, 64, 13), L.quita(22, 16, -13, 24, 64, 13)
    if tipo == "roto":  # quebrado en escalera, con una esquina que aguanta
        L.quita(-26, 52, -26, 2, 64, 26), L.quita(2, 58, -26, 26, 64, 4), L.quita(-26, 42, -26, -10, 52, 2), L.quita(-26, 46, 2, -16, 52, 26)
        L.quita(14, 60, 4, 26, 64, 14)
    acabar(L, r, filas=[0, 8, 20, 32, 44, 56, 68, 72, 80][:8 if tipo == "roto" else 9] if tipo != "roto" else [0, 8, 20, 32, 44, 56, 64], ancho=(15, 30))
    if tipo == "signo":
        for lado in CUATRO:
            P = L.piel(lado)
            P.tono(P.rect(-13, 16, 13, 64), -0.8)
            P.tono(P.rect(-13, 62, 13, 64), -1.6), P.tono(P.rect(-13, 16, 13, 17), 1.2)
            signo_fuste(L, G, L.b(-13, 16, -24, 13, 64, 24) if lado in ("frente", "atras") else L.b(-24, 16, -13, 24, 64, 13), lado)
    else:
        for lado in CUATRO:  # marco tallado, pintado
            P = L.piel(lado)
            hh = 60 if tipo == "liso" else 40
            M = P.rect(-12, 18, 12, hh) & ~P.rect(-10, 20, 10, hh - 2)
            P.tono(M, -2.0)
            P.tono(P.rect(-10, 18 + 2, 10, 21), 0.8)
            P.tono(P.pon(s_marco(8, 8, 2), 0, 39 if tipo == "liso" else 30), -2.2)
    for lado in CUATRO:
        P = L.piel(lado)
        grieta(P, r, r.integers(-18, 18), H - 1 - r.integers(0, 20), int(r.integers(14, 30)), r.uniform(-0.4, 0.4))
    if tipo == "roto":
        P = L.piel("arriba")
        P.tono(P.ok, -0.8)
    k = {"signo": 0.8, "liso": 1.7, "roto": 1.2}[tipo]
    verde(L, r, k, 0.3 if tipo != "liso" else 0.5, largo=(0, 0, 2, 3, 4, 6, 9, 14) if tipo == "liso" else (0, 0, 1, 2, 3, 4, 6, 9), corte=0.36 if tipo == "liso" else 0.42)
    if tipo == "liso":
        L.mata(-28, 70, -28, -12, 76, -24), L.mata(-28, 58, -28, -22, 70, -24), L.mata(8, 72, 24, 22, 78, 28), L.mata(24, 30, -8, 28, 36, 6), L.mata(-28, 6, 6, -26, 12, 20)
        P = L.piel("frente")
        liana_p(P, r, -18, 58, 30), liana_p(P, r, 12, 71, 26)
    elif tipo == "signo":
        L.mata(10, 74, -28, 22, 78, -24), L.mata(-28, 4, -20, -26, 10, -8)
    else:
        L.mata(2, 59, -6, 14, 64, 6), L.mata(-28, 38, -26, -22, 44, -14)
    return pieza(P_(L.sin_piso()), P_(G))


def capitel():
    L = Lz(80, 40, 80, 7)
    r = L.r
    G = L.gemelo()
    c = [L.cj(-27, 0, -27, 27, 5, 27, "oro"), L.cj(-32, 5, -32, 32, 14, 32), L.cj(-40, 14, -40, 40, 34, 40), L.cj(-36, 34, -36, 36, 40, 36)]
    L.muerde(c[2], 3, (3, 7), 1), L.muerde(c[3], 2, (3, 5), 2), L.muerde(c[1], 1, (2, 4), 3, 0)
    acabar(L, r, filas=[5, 14, 34, 40], ancho=(18, 30), mug=0)
    for lado in CUATRO:
        P = L.piel(lado, c[2])
        M = P.hoja()
        for a in (-26, -9, 9, 26):
            P.pon(s_marco(10, 10, 2), a, 24, M)
            P.pon(hoja(2, 2) | True, a, 24, M)
        P.luz(G, M)
        P.tono(P.rect(-40, 14, 40, 16), -1.4), P.tono(P.rect(-40, 32, 40, 34), 0.8)
        Po = L.piel(lado, c[0])
        Po.tono(Po.rect(-27, 2, 27, 3), -2)
    verde(L, r, 1.4, 0.55, largo=(0, 1, 2, 3, 5, 7, 10, 14), corte=0.38)
    L.mata(-42, 30, -42, -28, 42, -36), L.mata(-42, 22, -42, -36, 30, -38), L.mata(18, 38, 30, 34, 43, 40), L.mata(38, 26, 6, 42, 36, 22)
    return pieza(P_(L.sin_piso()), P_(G))


def caida():
    """Pedazo de columna acostado: un tambor largo con su collar y su signo, otro rodado y roto, y cascajo."""
    partes = []
    A = Lz(62, 52, 52, 11, mx=2, my=2)
    r = A.r
    G = A.gemelo()
    A.cj(-31, 2, -24, 31, 50, 24)
    A.cj(-31, 0, -26, -22, 52, 26)  # collar
    A.quita(-12, 48, -14, 20, 50, 14), A.quita(-12, 10, -24, 20, 42, -22)  # paneles (arriba y al frente)
    A.quita(22, 38, -26, 32, 52, 2), A.quita(26, 26, -26, 32, 38, -12), A.quita(27, 0, 8, 32, 20, 26)  # la punta rota
    for lado in ("frente", "atras", "arriba"):
        sillares(A.piel(lado), r, 100, (11, 13), filas=[0, 52])
    for lado in ("der", "izq"):  # las caras del corte: piedra viva
        P = A.piel(lado)
        P.tono(P.ok, -0.7)
        P.tono(P.rect(-16, 10, 16, 42) & ~P.rect(-14, 12, 14, 40), -1.6), P.tono(P.rect(-6, 20, 6, 32), -1.2)
    P = A.piel("arriba")
    Z = P.rect(-12, -14, 20, 14)
    P.tono(Z, -0.9)
    P.luz(G, P.pon(s_cuadros(18, 3), 4, 0) & Z)
    P = A.piel("frente")
    Z = P.rect(-12, 10, 20, 42)
    P.tono(Z, -0.9), P.tono(P.rect(-12, 40, 20, 42), -1.5)
    P.luz(G, (P.pon(s_cuadros(18, 3).T, 4, 26) | P.pon(s_barras(3, (5, 3)).T, -8, 26)) & Z)
    grieta(P, r, 14, 50, 30, 0.3)
    verde(A, r, 1.0, 0.4, lados=("frente", "atras"))
    A.mata(-10, 48, 16, 8, 54, 28), A.mata(-33, 50, -20, -22, 55, -8)
    en, giro = (-20, -7, 3), (0, 8, 4)
    partes += [P_(A.sin_piso(), en, giro, en), P_(G, en, giro, en)]
    B = Lz(26, 48, 48, 12, mx=2, my=2)
    B.cj(-13, 0, -24, 13, 48, 24)
    B.quita(-14, 34, 6, -4, 50, 26), B.quita(5, 38, -26, 14, 50, -8), B.quita(-14, 40, -26, -8, 50, -14)
    for lado in ("frente", "atras", "arriba"):
        sillares(B.piel(lado), B.r, 100, (11, 13), filas=[0, 48])
    for lado in ("der", "izq"):
        P = B.piel(lado)
        P.tono(P.ok, -0.7), P.tono(P.rect(-14, 10, 14, 38) & ~P.rect(-12, 12, 12, 36), -1.6)
    verde(B, B.r, 1.1, 0.45)
    en, giro = (31, -12, -5), (16, -24, -8)
    partes.append(P_(B.sin_piso(), en, giro, (en[0], en[1] + 24, en[2])))
    for k, (w, h, d, en, giro) in enumerate(((14, 10, 12, (12, -2, -24), (8, 30, 0)), (10, 8, 10, (44, -2, 22), (0, 50, 12)), (8, 7, 8, (-44, -1, -28), (0, 20, 0)))):
        L = Lz(w, h, d, 20 + k, mx=2, my=2)
        L.cj(-w // 2, 0, -d // 2, w // 2, h, d // 2)
        acabar(L, L.r, 100, (20, 30), mug=0)
        verde(L, L.r, 1, 0.4)
        partes.append(P_(L.sin_piso(), en, giro, en))
    return partes


# ───────────── muros ─────────────
def quiebra(L, perfil, z0, z1, tope):
    """Orilla de arriba rota: perfil = [(x0, x1, alto)…] centrado; quita lo que sobra hasta `tope`."""
    for x0, x1, h in perfil:
        L.quita(x0, h, z0, x1, tope + 4, z1)


def panel(L, G, x0, y0, x1, y1, signo, zf=-14, za=14, hondo=2, lados=("frente", "atras")):
    """Panel hundido con su signo, en una o las dos caras del muro."""
    for lado in lados:
        if lado == "frente":
            L.quita(x0, y0, zf, x1, y1, zf + hondo)
        else:
            L.quita(x0, y0, za - hondo, x1, y1, za)
    def pinta():
        for lado in lados:
            P = L.piel(lado)
            Z = P.rect(x0, y0, x1, y1)
            P.tono(Z, -0.9)
            P.tono(P.rect(x0, y1 - 2, x1, y1), -1.5), P.tono(P.rect(x0, y0, x1, y0 + 1), 1.0)
            if signo is not None:
                P.luz(G, P.pon(signo, (x0 + x1) / 2, (y0 + y1) / 2) & Z)
    return pinta


def muro(tipo="A"):
    W, H = (144, 104) if tipo == "A" else (144, 72) if tipo == "B" else (48, 44)
    L = Lz(W, H, 32, {"A": 31, "B": 32, "C": 33}[tipo])
    r = L.r
    G = L.gemelo()
    w = W // 2
    cu = L.cj(-w, 0, -14, w, H, 14)
    zo = L.cj(-w, 0, -16, w, 10, 16)
    pintas = []
    if tipo == "A":
        quiebra(L, [(-72, -52, 96), (-30, -6, 100), (-6, 8, 90), (32, 50, 98), (50, 72, 88)], -16, 16, H)
        L.quita(8, 96, -16, 20, 110, 0), L.quita(-72, 90, -16, -64, 96, 16), L.quita(62, 80, -16, 72, 88, -2)
        pintas.append(panel(L, G, -56, 36, -18, 74, s_espiral(24, 3)))
        pintas.append(panel(L, G, 18, 36, 56, 74, s_cuadros(24, 3)))
        L.muerde(L.b(-w, 10, -14, w, 80, 14), 4, (3, 6), 3, 0)
    elif tipo == "B":
        L.quita(-24, 52, -16, 24, 80, 16), L.quita(24, 32, -16, 72, 80, 16)
        L.quita(-30, 64, -16, -24, 72, 16), L.quita(-24, 46, -16, -16, 52, -2), L.quita(18, 44, -16, 24, 52, 16), L.quita(24, 26, -2, 34, 32, 16), L.quita(64, 24, -16, 72, 32, 16)
        pintas.append(panel(L, G, -66, 24, -32, 58, s_cuadros(22, 3)))
        pintas.append(panel(L, G, -14, 22, 16, 52, s_espiral(22, 3)))
        L.muerde(L.b(-w, 10, -14, w, 30, 14), 2, (3, 6), 3, 0)
    else:
        L.quita(-4, 36, -16, 24, 50, 16), L.quita(8, 26, -16, 24, 36, 16), L.quita(-24, 40, -16, -18, 44, 0), L.quita(16, 18, -16, 24, 26, 4)
    L.muerde(zo, 3 if tipo != "C" else 1, (2, 5), 9, 1.0)
    acabar(L, r, filas=[0, 10] + list(range(22, H, 12)) + [H], ancho=(18, 34))
    for p in pintas:
        p()
    if tipo == "A":
        for lado in ("frente", "atras"):
            P = L.piel(lado)
            M = P.pon(s_barras(3, (3, 8, 3)), 0, 55)
            P.luz(G, M)
            greca(P, 80, -60, 60, 8, 5, -2.0)
            for _ in range(3):
                grieta(P, r, r.integers(-60, 60), r.integers(50, 96), int(r.integers(20, 40)), r.uniform(-0.5, 0.5))
    elif tipo == "B":
        for lado in ("frente", "atras"):
            P = L.piel(lado)
            grieta(P, r, -40, 70, 30, 0.4), grieta(P, r, 40, 30, 16, -0.3)
    for lado in ("frente", "atras"):  # las caras rotas de arriba, piedra viva
        pass
    verde(L, r, 1.3, 0.55, largo=(0, 1, 2, 3, 5, 7, 10, 14), corte=0.4)
    P = L.piel("frente")
    if tipo == "A":
        liana_p(P, r, -64, 88, 46), liana_p(P, r, 40, 96, 30), liana_p(L.piel("atras"), r, 60, 86, 40)
        L.mata(-72, 92, -18, -56, 98, -14), L.mata(-66, 82, -18, -60, 92, -16), L.mata(34, 96, -18, 48, 101, -12), L.mata(-28, 98, 10, -10, 103, 18), L.mata(52, 86, 12, 70, 91, 18)
        L.mata(-18, 8, -19, -2, 13, -16)
    elif tipo == "B":
        L.mata(-70, 66, -18, -52, 72, -12), L.mata(-64, 56, -18, -58, 66, -16), L.mata(-8, 47, 8, 12, 52, 18), L.mata(40, 27, -18, 58, 32, -12), L.mata(30, 8, -19, 44, 13, -16)
    else:
        L.mata(-24, 38, -18, -8, 44, -12), L.mata(-20, 30, -18, -14, 38, -16), L.mata(6, 21, 8, 20, 26, 18)
    return pieza(P_(L.sin_piso()), P_(G))


# ───────────── arco ─────────────
# Los arcos se esculpen a la mitad (1 cubito = 1/4 de stud, k=2): son enormes y no cabrían en la textura.
def arco():
    L = Lz(136, 136, 36, 41, mx=4, my=4, k=2.0)
    r = L.r
    G = L.gemelo(0.2)
    for s in (-1, 1):
        a, b = (44, 68) if s > 0 else (-68, -44)
        L.cj(a, 0, -14, b, 96, 14)
        L.cj(a, 0, -18, b, 11, 18)  # zócalo
        L.cj(a, 84, -17, b, 96, 17)  # imposta
    L.cj(-68, 96, -16, 68, 120, 16)  # dintel
    L.cj(-68, 116, -18, 68, 120, 18)  # cornisa
    L.cj(-50, 120, -14, 50, 129, 14)
    L.cj(-28, 129, -12, 28, 136, 12)
    L.cj(-11, 96, -18, 11, 126, 18, "oro")  # piedra angular
    L.cj(-8, 126, -18, 8, 131, 18, "oro")
    for s in (-1, 1):
        a, b = (48, 64) if s > 0 else (-64, -48)
        L.quita(a, 35, -14, b, 75, -13), L.quita(a, 35, 13, b, 75, 14)
    # hombro quebrado (+X)
    L.quita(50, 107, -20, 70, 122, 20), L.quita(39, 120, -20, 52, 131, 20), L.quita(58, 102, -20, 70, 107, 5), L.quita(63, 90, -20, 70, 102, -3), L.quita(32, 125, -20, 40, 131, 0)
    # del otro lado, mordidas
    L.quita(-70, 113, -20, -62, 122, -5), L.quita(-52, 125, 2, -44, 131, 20), L.quita(-30, 133, -15, -22, 138, 15)
    L.muerde(L.b(-68, 0, -18, -44, 11, 18), 3, (2, 4), 1), L.muerde(L.b(44, 0, -18, 68, 11, 18), 3, (2, 4), 2)
    L.muerde(L.b(-68, 11, -14, -44, 84, 14), 3, (2, 4), 3, 0), L.muerde(L.b(44, 11, -14, 68, 84, 14), 3, (2, 4), 4, 0)
    acabar(L, r, filas=[0, 11] + list(range(18, 84, 7)) + [84, 90, 96, 104, 110, 116, 120, 129, 136], ancho=(10, 20), mug=5)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        for s in (-1, 1):
            a = 56 * s
            Z = P.rect(a - 8, 35, a + 8, 75)
            P.tono(Z, -0.9), P.tono(P.rect(a - 8, 74, a + 8, 75), -1.5), P.tono(P.rect(a - 8, 35, a + 8, 36), 1.0)
            M = P.pon(s_cuadros(12, 2), a, 59)
            P.pon(s_barras(2, (2, 4, 2), 1), a, 45, M)
            P.pon(s_barras(2, (3, 2), 1), a, 70, M)
            P.luz(G, M & Z)
            M = P.hoja()
            for q in (20, 29, 38, 47, 56):
                P.pon(s_marco(6, 6, 1) | rect(hoja(6, 6), 2, 2, 2, 2), q * s, 108, M)
            P.luz(G, M, surco=-2)
            greca(P, 98, 13 if s > 0 else -67, 67 if s > 0 else -13, 5, 3, -2.0)
        Po = L.piel(lado, L.b(-11, 96, -18, 11, 126, 18))
        Po.luz(G, Po.pon(s_espiral(16, 2), 0, 111))
        Po.tono(Po.rect(-11, 96, 11, 126) & ~Po.rect(-10, 97, 10, 125), -1.6)
        for _ in range(5):
            grieta(P, r, r.integers(-65, 65), r.integers(60, 125), int(r.integers(12, 25)), r.uniform(-0.5, 0.5))
    verde(L, r, 1.3, 0.6, largo=(0, 1, 1, 2, 3, 5, 7, 9), corte=0.4)
    # lianas en bloque que cuelgan en el hueco y por el frente
    for x, z, l, g in ((-39, -5, 22, 3), (-32, 3, 13, 2), (-20, -10, 17, 2), (26, 6, 15, 3), (35, -8, 26, 2), (17, -2, 9, 2)):
        L.mata(x, 96 - l, z, x + g, 96, z + g)
        L.mata(x - 1, 96 - int(l * 0.55), z, x + g + 1, 96 - int(l * 0.55) + 3, z + g)
    for x, y, w_, h_, z in ((-68, 118, 15, 4, -20), (-65, 108, 4, 10, -19), (-58, 111, 3, 7, -19), (11, 128, 13, 3, -17), (-45, 129, 12, 3, 12), (-68, 93, 6, 4, -19)):
        L.mata(x, y, z, x + w_, y + h_, z + (3 if z < 0 else 4))
    P = L.piel("frente")
    for a, b, l in ((-62, 116, 30), (-49, 116, 20), (30, 116, 17), (-54, 84, 25), (50, 84, 35), (62, 84, 20)):
        liana_p(P, r, a, b, l)
    P = L.piel("atras")
    for a, b, l in ((-55, 116, 25), (15, 116, 15), (-60, 84, 30), (56, 84, 22)):
        liana_p(P, r, a, b, l)
    return pieza(P_(L.sin_piso()), P_(G))


# ───────────── obelisco, pebetero, antorcha, farol ─────────────
def obelisco():
    L = Lz(48, 208, 48, 51)
    r = L.r
    G = L.gemelo()
    c = [L.cj(-24, 0, -24, 24, 10, 24), L.cj(-22, 10, -22, 22, 24, 22), L.cj(-20, 24, -20, 20, 94, 20), L.cj(-18, 94, -18, 18, 148, 18), L.cj(-16, 148, -16, 16, 186, 16)]
    L.cj(-17, 184, -17, 17, 190, 17, "oro"), L.cj(-13, 190, -13, 13, 198, 13, "oro"), L.cj(-9, 198, -9, 9, 204, 9, "oro"), L.cj(-5, 204, -5, 5, 208, 5, "oro")
    L.muerde(c[0], 3, (3, 6), 1), L.muerde(c[2], 3, (3, 6), 2, 0.2), L.muerde(c[3], 2, (3, 5), 3, 0.2), L.muerde(c[4], 1, (3, 5), 4, 0.2)
    acabar(L, r, filas=[0, 10, 24, 42, 60, 78, 94, 112, 130, 148, 167, 186], ancho=(22, 40), tapa=False)
    signos = [s_cuadros(14, 2), s_barras(3, (3, 7)), s_marco(12, 10, 2), s_barras(3, (6, 3, 3)), s_espiral(14, 2), s_barras(3, (3, 3)), s_cuadros(12, 2), s_barras(2, (5, 3))]
    for q, lado in enumerate(CUATRO):
        P = L.piel(lado)
        M = P.hoja()
        y = 172
        for k in range(8):
            D = signos[(k + q * 3) % len(signos)]
            y -= D.shape[0] / 2
            P.pon(D, 0, y, M)
            y -= D.shape[0] / 2 + 5
        P.luz(G, M)
        grieta(P, r, r.integers(-12, 12), r.integers(60, 180), 30, r.uniform(-0.3, 0.3))
    verde(L, r, 0.9, 0.3)
    L.mata(-26, 6, -26, -14, 12, -20), L.mata(12, 20, 20, 24, 26, 26), L.mata(-22, 88, -22, -12, 96, -18)
    liana_p(L.piel("frente"), r, -14, 94, 40), liana_p(L.piel("der"), r, 8, 148, 50)
    return pieza(P_(L.sin_piso()), P_(G))


def pebetero():
    L = Lz(40, 48, 40, 53, mx=4, my=4)
    r = L.r
    G, G2 = L.gemelo(), L.gemelo()
    c = [L.cj(-18, 0, -18, 18, 6, 18), L.cj(-14, 6, -14, 14, 10, 14), L.cj(-10, 10, -10, 10, 30, 10), L.cj(-14, 30, -14, 14, 34, 14)]
    L.cj(-16, 34, -16, 16, 38, 16, "oro"), L.cj(-20, 38, -20, 20, 48, 20, "oro")
    L.cj(-16, 44, -16, 16, 48, 16, None), L.cj(-16, 42, -16, 16, 45, 16, "carbon")
    L.muerde(c[0], 2, (2, 4), 1), L.muerde(c[3], 1, (2, 4), 2)
    acabar(L, r, filas=[0, 6, 10, 20, 30, 34], ancho=(12, 20), tapa=False, mug=5)
    for lado in CUATRO:
        P = L.piel(lado, c[2])
        P.luz(G, P.pon(s_marco(10, 12, 2), 0, 20) | P.pon(hoja(2, 4) | True, 0, 20))
        Po = L.piel(lado)
        Po.tono(Po.rect(-20, 38, 20, 40), -2), Po.tono(Po.rect(-20, 45, 20, 46), -1.5)
        M = Po.hoja()
        for a in range(-17, 18, 6):
            Po.rect(a, 41, a + 3, 44, M)
        Po.tono(M & Po.mats("oro"), -2.2)
    P = L.piel("arriba")
    M = P.hoja()
    for a, b, w in ((-12, -10, 5), (2, -13, 4), (-4, -2, 7), (8, 4, 5), (-13, 6, 4), (-2, 10, 5)):
        P.rect(a, b, a + w, b + w - 1, M)
    P.luz(G2, M & P.mats("carbon"), "fuegoBajo", surco=0)
    verde(L, r, 0.8, 0)
    L.mata(-20, 4, -20, -10, 9, -16)
    return pieza(P_(L.sin_piso()), P_(G), P_(G2))


def antorcha():
    L = Lz(20, 64, 20, 55, mx=4, my=4)
    r = L.r
    G = L.gemelo()
    c = [L.cj(-8, 0, -8, 8, 5, 8), L.cj(-6, 5, -6, 6, 10, 6)]
    L.cj(-3, 10, -3, 3, 44, 3, "tronco")
    L.cj(-5, 42, -5, 5, 46, 5, "hierro"), L.cj(-8, 46, -8, 8, 58, 8, "hierro"), L.cj(-10, 56, -10, 10, 60, 10, "hierro")
    L.quita(-7, 52, -7, 7, 60, 7), L.cj(-7, 50, -7, 7, 54, 7, "carbon")
    for sx in (-1, 1):
        for sz in (-1, 1):
            L.cj(min(sx * 10, sx * 7), 60, min(sz * 10, sz * 7), max(sx * 10, sx * 7), 64, max(sz * 10, sz * 7), "hierro")
    acabar(L, r, filas=[0, 5, 10], ancho=(8, 14), tapa=False, mug=0)
    for lado in CUATRO:
        P = L.piel(lado)
        P.tono(P.rect(-3, 16, 3, 18) | P.rect(-3, 34, 3, 36), -2.5)  # amarres
        M = P.hoja()
        for a in (-6, -1, 4):
            P.rect(a, 48, a + 2, 55, M)
        P.luz(G, M & P.mats("hierro"), "fuegoBajo", surco=-1.5)
        P.tono(P.rect(-10, 56, 10, 57), -2)
    P = L.piel("arriba")
    M = P.rect(-5, -5, -1, -1) | P.rect(1, 0, 5, 4) | P.rect(-4, 2, -1, 5) | P.rect(2, -5, 4, -3)
    P.luz(G, M & P.mats("carbon"), "fuegoBajo", surco=0)
    escurre(L.piel("frente"), r, fuerza=0.6, sobre=("piedra",))
    return pieza(P_(L.sin_piso()), P_(G))


def farol():
    L = Lz(16, 24, 16, 57, mx=2, my=2)
    r = L.r
    G = L.gemelo()
    L.cj(-8, 0, -8, 8, 4, 8), L.cj(-5, 4, -5, 5, 9, 5), L.cj(-7, 9, -7, 7, 19, 7), L.cj(-8, 19, -8, 8, 22, 8), L.cj(-4, 22, -4, 4, 24, 4)
    acabar(L, r, filas=[0, 4, 9, 19, 22, 24], ancho=(8, 14), tapa=False, mug=0)
    for lado in CUATRO:
        P = L.piel(lado)
        P.luz(G, P.rect(-4, 11, 4, 17) & ~P.rect(-1, 11, 1, 17), surco=-3)
    tapete(L.piel("arriba"), r, 0.5)
    return pieza(P_(L.sin_piso()), P_(G))


def arco_roto():
    """Medio arco: un pilar entero con el arranque del dintel en voladizo, el otro pilar hecho muñón y un bloque caído."""
    L = Lz(80, 96, 36, 43, mx=4, my=4, k=2.0)
    r = L.r
    G = L.gemelo(0.2)
    L.cj(-40, 0, -14, -16, 96, 14), L.cj(-40, 0, -18, -16, 11, 18), L.cj(-40, 75, -17, -16, 84, 17)
    L.cj(-40, 84, -16, -3, 96, 16), L.cj(-16, 78, -15, -9, 84, 15)  # arranque del dintel, en ménsula
    L.quita(-7, 84, -20, 0, 90, 20), L.quita(-11, 92, -20, 0, 98, 0), L.quita(-42, 90, -20, -33, 98, -4)
    L.cj(16, 0, -14, 40, 29, 14), L.cj(16, 0, -18, 40, 11, 18)  # muñón
    L.quita(14, 20, -20, 26, 30, 20), L.quita(26, 25, -20, 33, 30, 2), L.quita(35, 15, -20, 42, 30, -4)
    L.quita(-36, 35, -14, -20, 70, -13), L.quita(-36, 35, 13, -20, 70, 14)
    L.muerde(L.b(-40, 0, -18, -16, 11, 18), 3, (2, 4), 1), L.muerde(L.b(-40, 11, -14, -16, 75, 14), 3, (2, 4), 3, 0), L.muerde(L.b(16, 0, -18, 40, 11, 18), 2, (2, 4), 2)
    acabar(L, r, filas=[0, 11] + list(range(18, 75, 7)) + [75, 84, 90, 96], ancho=(10, 20), mug=5)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        Z = P.rect(-36, 35, -20, 70)
        P.tono(Z, -0.9), P.tono(P.rect(-36, 69, -20, 70), -1.5), P.tono(P.rect(-36, 35, -20, 36), 1.0)
        M = P.pon(s_cuadros(12, 2), -28, 56)
        P.pon(s_barras(2, (2, 4, 2), 1), -28, 42, M)
        P.luz(G, M & Z)
        M = P.hoja()
        for q in (-35, -26, -17):
            P.pon(s_marco(6, 6, 1) | rect(hoja(6, 6), 2, 2, 2, 2), q, 90, M)
        P.luz(G, M, surco=-2)
        for _ in range(3):
            grieta(P, r, r.integers(-38, -18), r.integers(30, 90), int(r.integers(12, 25)), r.uniform(-0.5, 0.5))
    verde(L, r, 1.3, 0.6, largo=(0, 1, 1, 2, 3, 5, 7, 9), corte=0.4)
    L.mata(-14, 66, -4, -11, 84, -1), L.mata(-15, 74, -4, -10, 77, -1), L.mata(-42, 93, -18, -31, 97, -14), L.mata(-40, 84, -18, -37, 93, -16), L.mata(18, 27, 3, 27, 30, 15), L.mata(14, 8, -20, 22, 12, -17)
    P = L.piel("frente")
    liana_p(P, r, -35, 84, 30), liana_p(P, r, -20, 75, 20)
    B = Lz(22, 12, 15, 44, mx=2, my=2, k=2.0)  # bloque del dintel, caído
    B.cz += 0
    Gb = B.gemelo(0.2)
    B.cj(-11, 0, -7, 11, 12, 8)
    B.quita(5, 7, -8, 11, 12, 8), B.quita(-11, 9, -8, -7, 12, 0)
    acabar(B, B.r, 6, (8, 13), mug=0)
    Pb = B.piel("arriba")
    Pb.luz(Gb, Pb.pon(s_marco(6, 6, 1), -2, 0))
    verde(B, B.r, 1.2, 0.5)
    en, giro = (4, -12, -28), (-10, 24, 14)
    return pieza(P_(L.sin_piso()), P_(G), P_(B.sin_piso(), en, giro, en), P_(Gb, en, giro, en))


# ───────────── colosos ─────────────
def cabeza():
    """Cabeza colosal con casco, hundida e inclinada. Se esculpe derecha y se gira al exportar."""
    L = Lz(148, 156, 128, 61, mx=8, my=8)
    r = L.r
    G = L.gemelo()
    L.cj(-52, 0, -48, 52, 112, 56)  # cráneo
    L.cj(-48, 6, -56, 48, 98, -48)  # cara
    L.cj(-40, 0, -58, 40, 22, -48), L.cj(-22, 0, -62, 22, 16, -56)  # mandíbula y mentón
    L.cj(-50, 84, -64, 50, 100, -48)  # ceño
    L.cj(-50, 80, -60, -34, 86, -52), L.cj(34, 80, -60, 50, 86, -52)  # el ceño baja hacia afuera
    for s in (-1, 1):  # cuencas
        a, b = (12, 40) if s > 0 else (-40, -12)
        L.quita(a, 66, -56, b, 84, -51)
        L.cj(a, 66, -51, b, 84, -50, "piedraOscura", -1)
        L.cj(min(s * 44, s * 30), 46, -60, max(s * 44, s * 30), 62, -56)  # pómulos
    L.cj(-9, 50, -72, 9, 92, -56), L.cj(-14, 42, -70, 14, 56, -56), L.cj(-6, 84, -66, 6, 100, -60)  # nariz
    L.cj(-28, 32, -61, 28, 40, -56), L.cj(-24, 20, -60, 24, 27, -56)  # labios
    L.quita(-30, 27, -57, 30, 32, -54)
    L.cj(-30, 27, -54, 30, 32, -53, "piedraOscura", -2)
    # casco
    L.cj(-58, 98, -64, 58, 122, 60), L.cj(-60, 98, -66, 60, 104, 62)
    L.cj(-48, 122, -52, 48, 136, 50), L.cj(-32, 136, -38, 32, 146, 38)
    L.cj(-18, 96, -70, 18, 132, -64, "oro"), L.cj(-12, 132, -68, 12, 140, -62, "oro")  # placa
    L.cj(-6, 122, -60, 6, 148, 46, "piedra", 0.8), L.quita(-6, 142, -60, 6, 160, -44), L.quita(-6, 138, 26, 6, 160, 50), L.quita(-6, 144, 4, 6, 160, 26)  # cresta
    for s in (-1, 1):  # orejeras del tocado
        a, b = (52, 66) if s > 0 else (-66, -52)
        L.cj(a, 24, -34, b, 100, 34)
        L.cj(a, 10, -24, b, 24, 24)
        a2, b2 = (66, 70) if s > 0 else (-70, -66)
        L.cj(a2, 50, -14, b2, 78, 14, "oro")
    # roturas
    L.quita(40, 112, -70, 64, 126, -44), L.quita(48, 104, -70, 64, 112, -56), L.quita(-70, 84, 16, -50, 104, 40), L.quita(52, 10, -40, 70, 40, -10), L.quita(24, 136, 20, 40, 150, 44)
    L.quita(-52, 10, -60, -42, 30, -48)
    acabar(L, r, 16, (22, 44), filas=None, mug=0)
    P = L.piel("frente")
    # ojos: uno encendido (−X de la rejilla = derecha de quien mira) y otro apagado, con grieta
    P.luz(G, (P.rect(-36, 70, -16, 80) & ~P.rect(-33, 72, -19, 78)) | P.rect(-29, 73, -23, 77), surco=0)
    grieta(P, r, 30, 96, 60, -0.25, -1, -3.5)
    grieta(P, r, -44, 60, 40, 0.3, -1)
    Po = L.piel("frente", L.b(-18, 96, -70, 18, 132, -64))
    Po.luz(G, Po.pon(s_rombo(11, 3), 0, 114) | Po.pon(hoja(3, 3) | True, 0, 114))
    Po.tono(Po.rect(-18, 96, 18, 132) & ~Po.rect(-15, 99, 15, 129), -1.6)
    for lado, s in (("der", 1), ("izq", -1)):
        Pq = L.piel(lado)
        Pq.tono(Pq.rect(-14, 50, 14, 78) & ~Pq.rect(-11, 53, 11, 75), -1.8)
        Pq.luz(G, Pq.pon(s_cuadros(14, 2), 0, 64), sobre=("oro",)) if s < 0 else Pq.tono(Pq.pon(s_cuadros(14, 2), 0, 64), -2.2)
        greca(Pq, 108, -56, 52, 8, 5, -1.8)
    greca(P, 106, -56, -20, 8, 5, -1.8), greca(P, 106, 22, 40, 8, 5, -1.8)
    P.tono(P.rect(-26, 34, 26, 35), -1.2)
    P.tono(P.rect(-14, 42, 14, 44) | P.rect(-12, 44, -9, 48) | P.rect(9, 44, 12, 48), -3.0)  # fosas y sombra de la nariz
    P.tono(P.rect(-9, 56, 9, 92), 0.8)
    P.tono(P.rect(-48, 22, 48, 84) & ~P.rect(-44, 26, 44, 84), -0.6)
    verde(L, r, 0.75, 0.42, largo=(0, 0, 1, 2, 4, 6, 9, 13), corte=0.46)
    for x0, y0, z0, x1, y1, z1 in ((38, 120, -68, 62, 128, -58), (52, 100, -70, 60, 120, -64), (56, 84, -68, 60, 100, -64), (30, 134, -20, 50, 140, 10), (-34, 144, 10, -14, 150, 40),
                                   (-72, 96, -20, -60, 104, 0), (-70, 76, -30, -66, 96, -24)):
        L.mata(x0, y0, z0, x1, y1, z1)
    liana_p(P, r, 44, 98, 50), liana_p(P, r, 38, 98, 30)
    en, giro = (0, -24, 6), (9, 0, 10)
    art = (0, 0, 0)
    return pieza(P_(L, en, giro, art), P_(G, en, giro, art))


def mano():
    L = Lz(100, 124, 56, 63, mx=6, my=6, bajo=6)
    r = L.r
    G = L.gemelo()
    L.cj(-24, -6, -13, 24, 34, 13)  # muñeca
    L.cj(-28, 10, -17, 28, 24, 17, "oro")  # brazalete
    L.cj(-36, 30, -12, 32, 64, 12)  # palma
    L.cj(-36, 30, -16, -12, 48, -12), L.cj(8, 32, -16, 32, 46, -12)  # montes de la palma
    dedos = ((-36, -21, 104, 0), (-19, -4, 118, -2), (-2, 13, 112, -3), (15, 30, 92, 0))
    for k, (a, b, h, dz) in enumerate(dedos):
        m = int(64 + (h - 64) * 0.5)
        L.cj(a, 62, -10, b, m, 10)
        L.cj(a + 1, m - 2, -16 + dz, b - 1, h, 4 + dz)
        if k == 2:  # dedo roto
            L.quita(a, h - 14, -22, b, h + 2, 12), L.quita(a, h - 22, -22, a + 7, h - 12, 12)
    L.cj(32, 34, -14, 46, 58, 6), L.cj(37, 54, -22, 50, 84, -6)  # pulgar
    L.muerde(L.b(-36, 30, -12, 32, 64, 12), 3, (3, 6), 1, 0)
    acabar(L, r, 12, (14, 30), mug=10, mats=("piedra",))
    P = L.piel("frente")
    P.luz(G, P.pon(s_cuadros(20, 3), -3, 48))
    Pa = L.piel("atras")
    for k, (a, b, h, dz) in enumerate(dedos):
        m = int(64 + (h - 64) * 0.5)
        for Q in (P, Pa):
            Q.tono(Q.rect(a, 74, b, 75) | Q.rect(a, m + 8, b, m + 9), -2.4)
    Pa.luz(G, Pa.pon(s_espiral(18, 3), -2, 46))
    for lado in CUATRO:
        Po = L.piel(lado)
        Po.tono(Po.rect(-30, 12, 30, 13) | Po.rect(-30, 21, 30, 22), -2)
        M = Po.hoja()
        for a in range(-26, 26, 8):
            Po.rect(a, 15, a + 4, 19, M)
        Po.tono(M & Po.mats("oro"), -2)
        grieta(Po, r, r.integers(-20, 20), r.integers(40, 100), 24, r.uniform(-0.4, 0.4))
    verde(L, r, 0.8, 0.4, corte=0.45)
    L.mata(-38, 58, -16, -26, 66, -10), L.mata(15, 90, -4, 30, 95, 10), L.mata(-30, 22, -20, -14, 28, -16)
    liana_p(P, r, -30, 60, 30), liana_p(P, r, 26, 90, 40)
    en, giro = (-7, 0, 0), (5, 0, -5)
    return pieza(P_(L.sin_piso(), en, giro), P_(G, en, giro))


def guardian():
    """Estatua de guerrero antiguo, de pie sobre su pedestal, las manos sobre el pomo de la espada."""
    L = Lz(96, 240, 88, 65, mx=6, my=6)
    r = L.r
    G = L.gemelo()
    ped = [L.cj(-48, 0, -44, 48, 10, 44), L.cj(-44, 10, -40, 44, 32, 40), L.cj(-48, 32, -44, 48, 40, 44)]
    for s in (-1, 1):
        a, b = (8, 26) if s > 0 else (-26, -8)
        L.cj(a, 40, -12, b, 100, 12)  # pierna
        L.cj(a - 2, 40, -22, b + 2, 50, 14)  # pie
        L.cj(a - 2, 66, -15, b + 2, 80, -8)  # rodillera
    L.cj(-28, 94, -17, 28, 124, 17)  # faldón
    L.cj(-28, 94, -17, -24, 100, 17, None), L.cj(24, 94, -17, 28, 100, 17, None)
    L.cj(-9, 78, -20, 9, 124, -17)  # peto colgante (tabardo)
    L.cj(-30, 120, -19, 30, 128, 19, "oro")  # cinturón
    L.cj(-24, 128, -14, 24, 146, 14), L.cj(-28, 144, -15, 28, 170, 15)  # torso
    L.cj(-22, 140, -19, 22, 168, -15)  # peto
    L.cj(-24, 56, 15, 24, 172, 21)  # capa
    L.cj(-28, 150, 15, 28, 172, 22)
    for s in (-1, 1):
        a, b = (26, 46) if s > 0 else (-46, -26)
        L.cj(a, 156, -17, b, 178, 17)  # hombrera
        L.cj(min(s * 28, s * 42), 178, -13, max(s * 28, s * 42), 183, 13)
        L.cj(min(s * 44, s * 48), 160, -11, max(s * 44, s * 48), 172, 11, "oro")
        a, b = (30, 42) if s > 0 else (-42, -30)
        L.cj(a, 126, -12, b, 156, 10)  # brazo
        a, b = (22, 40) if s > 0 else (-40, -22)
        L.cj(a, 114, -26, b, 128, -8)  # antebrazo
        a, b = (8, 26) if s > 0 else (-26, -8)
        L.cj(a, 112, -35, b, 126, -22)
    L.cj(-12, 110, -37, 12, 126, -24)  # manos juntas
    L.cj(-4, 126, -34, 4, 134, -26, "oro")  # pomo
    L.cj(-18, 102, -35, 18, 108, -25, "oro"), L.cj(-22, 100, -34, -18, 110, -26, "oro"), L.cj(18, 100, -34, 22, 110, -26, "oro")  # guarda
    L.cj(-5, 40, -32, 5, 102, -28, "piedra", 2.0)  # hoja
    L.cj(-2, 40, -34, 2, 102, -26, "piedra", 2.0)
    L.cj(-10, 170, -10, 10, 176, 10)  # cuello
    L.cj(-16, 176, -16, 16, 206, 16)  # cabeza
    L.cj(-20, 196, -19, 20, 212, 19), L.cj(-16, 212, -15, 16, 218, 16)  # casco
    L.cj(-20, 178, -10, -16, 196, 18), L.cj(16, 178, -10, 20, 196, 18)  # carrilleras
    L.cj(-3, 180, -20, 3, 200, -16)  # nasal
    L.quita(-13, 186, -16, -3, 192, -14), L.quita(3, 186, -16, 13, 192, -14)
    L.cj(-13, 186, -14, -3, 192, -13, "piedraOscura", -2), L.cj(3, 186, -14, 13, 192, -13, "piedraOscura", -2)
    L.cj(-4, 208, -22, 4, 232, 22, "oro"), L.cj(-4, 232, -14, 4, 240, 18, "oro"), L.quita(-4, 224, -22, 4, 232, -18), L.quita(-4, 208, 18, 4, 216, 22)  # cresta
    L.muerde(ped[0], 4, (3, 7), 1), L.muerde(ped[2], 3, (3, 6), 2), L.quita(30, 150, 15, 44, 172, 24), L.quita(26, 172, -17, 48, 186, -6)
    L.quita(-24, 56, 15, -10, 74, 22), L.quita(-24, 74, 15, -18, 84, 22)
    acabar(L, r, 14, (16, 34), mug=0)
    for lado in CUATRO:
        P = L.piel(lado, ped[1])
        greca(P, 24, -40, 40, 8, 5, -2.0)
    P = L.piel("frente")
    P.luz(G, P.rect(-12, 187, -4, 191) | P.rect(4, 187, 12, 191), surco=0)
    Pp = L.piel("frente", L.b(-22, 140, -19, 22, 168, -15))
    Pp.luz(G, Pp.pon(s_cuadros(18, 3), 0, 154))
    Pd = L.piel("frente", ped[1])
    Pd.luz(G, Pd.pon(s_espiral(16, 3), 0, 16) | Pd.pon(s_barras(3, (3, 8, 3)).T, -22, 16) | Pd.pon(s_barras(3, (3, 8, 3)).T, 22, 16))
    Ph = L.piel("frente", L.b(-6, 40, -34, 6, 102, -26))
    Ph.luz(G, Ph.pon(s_barras(2, (8, 3, 14, 3, 8), 3), 0, 72))
    for lado in CUATRO:
        Po = L.piel(lado)
        Po.tono(Po.rect(-30, 123, 30, 124), -2)
        M = Po.hoja()
        for a in range(-28, 28, 8):
            Po.rect(a, 122, a + 4, 126, M)
        Po.tono(M & Po.mats("oro"), -1.8)
    Pa = L.piel("atras")
    for a in (-12, 0, 12):
        Pa.tono(Pa.rect(a, 58, a + 1, 150), -1.5)
    for q in range(4):
        grieta(P, r, r.integers(-30, 30), r.integers(60, 200), 26, r.uniform(-0.4, 0.4))
    for lado in CUATRO:  # faldón de tiras y armadura más clara
        Po = L.piel(lado, L.b(-30, 94, -19, 30, 120, 19))
        M = Po.hoja()
        M[::7, :] = True
        Po.tono(M, -2.2)
        Po.tono(Po.rect(-40, 94, 40, 96), -1.5)
    for cj_ in ((-46, 156, -17, 46, 183, 17), (-22, 140, -19, 22, 168, -15), (-20, 196, -19, 20, 218, 19)):
        for lado in CUATRO:
            Po = L.piel(lado, L.b(*cj_))
            Po.tono(Po.mats("piedra"), 0.7)
    verde(L, r, 0.6, 0.3, largo=(0, 0, 1, 2, 3, 5, 7, 10), corte=0.47)
    for b in ((-48, 176, -18, -30, 184, -8), (-50, 164, -20, -44, 178, -14), (-50, 36, -46, -30, 43, -40), (20, 38, 36, 46, 44, 46)):
        L.mata(*b)
    liana_p(P, r, -38, 156, 40), liana_p(P, r, 20, 124, 30), liana_p(Pa, r, 10, 172, 60)
    return pieza(P_(L.sin_piso()), P_(G))


# ───────────── piso y escalones ─────────────
def suelta(w, h, d, sem, en, giro, mata=None, tapa=0.4, musgo=1.0, alto=100, ancho=(20, 30), quita=()):
    """Un bloque suelto girado (para losas y escombro)."""
    L = Lz(w, h, d, sem, mx=2, my=3)
    L.cj(-w // 2, 0, -d // 2, w // 2, h, d // 2)
    for q in quita:
        L.quita(*q)
    acabar(L, L.r, alto, ancho, mug=0)
    return L, en, giro


def losas():
    partes = []
    for k, (w, d, h, x, z, gy, gx, gz, y) in enumerate(((34, 30, 6, -20, -18, 4, 3, -2, -1), (26, 30, 5, 14, -20, -6, -4, 3, -1.5), (16, 14, 5, 32, 2, 20, 2, 5, -1), (30, 24, 6, -22, 16, -10, -3, -3, -1.5),
                                                        (30, 30, 5, 10, 14, 8, 4, 2, -2), (12, 12, 4, 33, 26, -30, 0, 0, -1))):
        L, en, giro = suelta(w, h, d, 70 + k, (x, y, z), (gx, gy, gz), ancho=(30, 40), quita=[(w // 2 - 8, 0, d // 2 - 7, w // 2, h, d // 2)] if k in (0, 4) else ())
        P = L.piel("arriba")
        P.tono(P.rect(-w // 2 + 1, -d // 2 + 1, w // 2 - 1, d // 2 - 1) & ~P.rect(-w // 2 + 2, -d // 2 + 2, w // 2 - 2, d // 2 - 2), 0.8)
        if k in (0, 3):
            grieta(P, L.r, -4, d // 2 - 1, d - 4, 0.3)
        tapete(P, L.r, 0.28, orilla=1.0)
        partes.append(P_(L.sin_piso(), en, giro, en))
    return partes


def escombro():
    partes = []
    G0 = None
    datos = ((26, 16, 22, -16, -1, -10, (5, 14, -8)), (22, 14, 20, 14, -2, -14, (-9, -22, 6)), (24, 14, 18, 16, -1, 14, (4, 34, -5)), (18, 12, 16, -18, -2, 16, (0, -40, 9)),
             (20, 13, 16, -4, 10, -4, (14, 18, 20)), (14, 10, 12, 12, 9, 2, (-20, -30, -12)), (10, 8, 10, -26, -1, -24, (0, 28, 0)), (9, 7, 8, 28, -1, 0, (10, 60, 0)))
    for k, (w, h, d, x, y, z, giro) in enumerate(datos):
        L, en, giro = suelta(w, h, d, 80 + k, (x, y, z), giro, alto=100 if h < 14 else 8, ancho=(12, 22))
        L.muerde(L.b(-w // 2, 0, -d // 2, w // 2, h, d // 2), 1, (2, 5), k)
        if k == 4:  # el de arriba trae un signo
            G = L.gemelo()
            P = L.piel("arriba")
            P.luz(G, P.pon(s_marco(10, 10, 2), 0, 0) | P.pon(hoja(2, 2) | True, 0, 0))
            partes.append(P_(G, en, giro, en))
        if k == 1:
            for lado in CUATRO:
                P = L.piel(lado)
                P.mat(P.rect(-w // 2, h - 5, w // 2, h), "oro", 0)
                P.tono(P.rect(-w // 2, h - 5, w // 2, h - 4), -2)
        verde(L, L.r, 0.8, 0.28)
        if k in (0, 2):
            L.mata(-w // 2 - 1, h - 3, -d // 2 - 2, -w // 2 + 9, h + 2, -d // 2 + 4)
        partes.append(P_(L.sin_piso(), en, giro, (en[0], en[1] + h / 2, en[2])))
    return partes


def grada():
    L = Lz(128, 20, 40, 91, mx=4, my=4)
    r = L.r
    c = [L.cj(-62, 0, -18, 62, 14, 18), L.cj(-64, 13, -20, 64, 20, 20)]
    L.muerde(c[1], 5, (2, 5), 1), L.muerde(c[0], 2, (3, 5), 2, 0)
    L.quita(40, 13, -22, 54, 22, -14), L.quita(-66, 10, 6, -56, 22, 22)
    acabar(L, r, filas=[0, 13, 20], ancho=(18, 34), mug=5)
    P = L.piel("frente")
    grieta(P, r, -20, 19, 16, 0.4), grieta(P, r, 30, 12, 12, -0.3)
    verde(L, r, 1.2, 0.45)
    L.mata(-64, 15, -23, -44, 20, -18), L.mata(10, 16, -22, 26, 20, -18), L.mata(44, 10, -20, 54, 13, -14)
    return pieza(P_(L.sin_piso()))


def altar():
    L = Lz(144, 20, 144, 93, mx=4, my=4)
    r = L.r
    G = L.gemelo()
    c = [L.cj(-72, 0, -72, 72, 9, 72), L.cj(-66, 9, -66, 66, 20, 66)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            L.cj(min(sx * 72, sx * 56), 0, min(sz * 72, sz * 56), max(sx * 72, sx * 56), 14, max(sz * 72, sz * 56))
    L.muerde(c[0], 4, (3, 7), 1), L.muerde(c[1], 4, (3, 6), 2)
    acabar(L, r, filas=[0, 9, 20], ancho=(18, 34), mug=4)
    for lado in CUATRO:
        P = L.piel(lado, c[1])
        greca(P, 12, -52, 52, 8, 5, -1.8)
    P = L.piel("arriba", c[1])
    M = P.pon(s_marco(108, 108, 4), 0, 0) | P.pon(s_marco(80, 80, 3), 0, 0) | P.pon(s_espiral(48, 5), 0, 0)
    for s in (-1, 1):
        P.pon(hoja(3, 10) | True, 0, s * 47, M), P.pon(hoja(10, 3) | True, s * 47, 0, M)
    P.luz(G, M)
    verde(L, r, 1.1, 0.3)
    L.mata(-74, 10, -74, -58, 16, -68), L.mata(56, 12, 60, 74, 17, 74), L.mata(-70, 18, 40, -60, 22, 60)
    return pieza(P_(L.sin_piso()), P_(G))


def piedra_espada():
    partes = []
    A = Lz(88, 7, 88, 95, mx=2, my=2)
    A.muerde(A.cj(-44, 0, -44, 44, 7, 44), 4, (3, 7), 1)
    acabar(A, A.r, 100, (20, 34), mug=0)
    sillares(A.piel("arriba"), A.r, 22, (18, 30), fuerza=0.6)
    verde(A, A.r, 0.7, 0.22)
    partes.append(P_(A.sin_piso()))
    B = Lz(62, 14, 62, 96, mx=2, my=2)
    GB = B.gemelo()
    B.muerde(B.cj(-31, 0, -31, 31, 14, 31), 4, (3, 6), 2)
    acabar(B, B.r, 100, (18, 30), mug=0)
    P = B.piel("arriba")
    P.luz(GB, (P.pon(s_marco(54, 54, 3), 0, 0)) & ~P.rect(-22, -22, 22, 22))
    verde(B, B.r, 0.6, 0.15)
    partes += [P_(B.sin_piso(), (0, 0, 0), (0, 45, 0)), P_(GB, (0, 0, 0), (0, 45, 0))]
    R = Lz(36, 31, 36, 97, mx=2, my=3)
    GR = R.gemelo()
    R.cj(-18, 0, -18, 18, 20, 18), R.cj(-16, 20, -16, 16, 27, 14), R.cj(-12, 27, -12, 12, 31, 10)
    R.quita(10, 12, -18, 18, 20, -8), R.quita(-18, 14, 6, -10, 22, 18), R.quita(6, 24, 4, 16, 28, 14), R.quita(-18, 0, -18, -12, 8, -12)
    acabar(R, R.r, (7, 11), (10, 20), mug=0)
    P = R.piel("arriba")
    P.luz(GR, P.rect(-1, -8, 1, 6) | P.rect(-5, -2, 5, 0), surco=-3)
    verde(R, R.r, 0.6, 0.2)
    R.mata(-20, 16, -20, -8, 22, -14)
    partes += [P_(R.sin_piso(), (0, 0.2, 0)), P_(GR, (0, 0.2, 0))]
    return partes


def cristal():
    L = Lz(10, 24, 10, 99, mx=2, my=2, k=1.12)
    L.cj(-3, 0, -3, 3, 5, 3, "turquesa"), L.cj(-5, 5, -5, 5, 18, 5, "turquesa"), L.cj(-3, 18, -3, 3, 24, 3, "turquesa")
    return pieza(P_(L.sin_piso()))


TOPES_R = dict(Basa=420, Fuste=420, FusteLiso=420, FusteRoto=420, Capitel=420, Caida=500, MuroA=700, MuroB=700, MuroC=260, Arco=1500, ArcoRoto=900, Obelisco=600, Pebetero=380,
               Antorcha=260, Farol=160, Cabeza=2200, Mano=1300, Guardian=2600, Losas=160, Escombro=420, Grada=220, Altar=300, PiedraEspada=500, Cristal=60)
PIEZAS_R = {
    "Basa": basa, "Fuste": lambda: fuste("signo"), "FusteLiso": lambda: fuste("liso"), "FusteRoto": lambda: fuste("roto"), "Capitel": capitel, "Caida": caida,
    "MuroA": lambda: muro("A"), "MuroB": lambda: muro("B"), "MuroC": lambda: muro("C"), "Arco": arco, "ArcoRoto": arco_roto,
    "Obelisco": obelisco, "Pebetero": pebetero, "Antorcha": antorcha, "Farol": farol, "Cabeza": cabeza, "Mano": mano, "Guardian": guardian,
    "Losas": losas, "Escombro": escombro, "Grada": grada, "Altar": altar, "PiedraEspada": piedra_espada, "Cristal": cristal,
}


# ════════════════════════════ CAMPAMENTO ════════════════════════════
def tablas(P, r, paso=6, mats=("tronco",), dt=-2.2, horizontal=False, veta=0.7):
    """Tablas PINTADAS: rayas oscuras cada `paso` y veta a lo largo."""
    M = P.hoja()
    T = np.zeros(P.n, np.float32)
    n = P.n[1] if horizontal else P.n[0]
    c = P.c0[1] if horizontal else P.c0[0]
    v = np.repeat(r.choice([-veta, 0, 0, veta], n // 2 + 1), 2)[:n]
    for k in range(n):
        if (k - c) % paso == 0:
            if horizontal:
                M[:, k] = True
            else:
                M[k, :] = True
    T += (v[None, :] if horizontal else v[:, None])
    Z = P.mats(*mats)
    P.tono(Z, T)
    P.tono(M & Z, dt)


def herraje(P, M, mat="hierro", tono=0.0, remaches=True):
    """Banda de metal PINTADA con remaches claros."""
    P.mat(M, mat, tono)
    if remaches:
        a, b = np.nonzero(M & P.ok)
        R = np.zeros(P.n, bool)
        q = ((a + b) % 5 == 0) & ((a - b) % 3 == 0)
        R[a[q], b[q]] = True
        P.tono(R, 2.5)


def tienda():
    L = Lz(72, 58, 80, 201, mx=4, my=6)
    r = L.r
    NP = 9
    alt = [round(k * 52 / NP) for k in range(NP + 1)]
    for k in range(NP):  # dos aguas en escalera, cascarón de 2
        x0, x1 = 36 - 4 * k, 32 - 4 * k
        for s in (-1, 1):
            a, b = (x1 - 2, x0) if s > 0 else (-x0, -x1 + 2)
            L.cj(a, alt[k], -36, b, alt[k + 1], 40, "lona")
    L.cj(-4, 50, -36, 4, 52, 40, "lona")
    # fondo cerrado con lona oscura
    for k in range(NP):
        x0 = 36 - 4 * k
        L.cj(-x0 + 2, alt[k], 37, x0 - 2, alt[k + 1], 39, "lona", -2.5)
    L.cj(-33, 0, -34, 33, 1, 37, "parche", -1.5)  # petate
    L.cj(-26, 1, 4, -8, 6, 34, "venda", -0.5), L.cj(-26, 6, 26, -8, 9, 34, "venda", 0.8)  # camastro
    L.cj(10, 1, 18, 24, 11, 32, "tronco")  # cajita adentro
    # solapas a medio abrir
    for s in (-1, 1):
        for k in range(6):
            x0 = 36 - 4 * k
            a, b = (max(6, x0 - 14 + k), x0 - 2) if s > 0 else (-x0 + 2, -max(6, x0 - 14 + k))
            L.cj(a, alt[k], -36, b, alt[k + 1], -34, "lona", -1)
    # palos
    L.cj(-2, 0, -40, 2, 58, -37, "tronco"), L.cj(-2, 0, 40, 2, 56, 43, "tronco")
    L.cj(-2, 52, -40, 2, 55, 43, "tronco")
    for s in (-1, 1):  # estacas
        for z in (-34, 36):
            L.cj(min(s * 36, s * 39), 0, z, max(s * 36, s * 39), 6, z + 3, "tronco")
    for lado in ("der", "izq", "arriba"):
        P = L.piel(lado)
        Z = P.mats("lona")
        T = np.zeros(P.n, np.float32)
        g = gordo(r, P.n, 3)
        T += np.where(g > 0.85, 0.8, np.where(g < 0.15, -0.8, 0))
        P.tono(Z, T)
        if lado != "arriba":
            P.mat(P.rect(-36, 0, 40, 3) & Z, "oro", -1)  # cenefa
            P.tono(P.rect(-36, 3, 40, 4) & Z, -2)
            M = P.hoja()
            for a in range(-34, 40, 12):
                P.rect(a, 5, a + 6, 7, M)
            P.mat(M & Z, "oro", -1)
            for a, b, w, h in ((-20, 12, 12, 10), (14, 30, 10, 9), (-4, 22, 8, 7)) if lado == "der" else ((-10, 18, 14, 12), (20, 9, 9, 9), (-30, 30, 9, 8)):
                Q = P.rect(a, b, a + w, b + h) & Z
                P.mat(Q, "parche", gordo(r, P.n, 2) * 2 - 1)
                P.tono((P.rect(a - 1, b - 1, a + w + 1, b + h + 1) & ~P.rect(a, b, a + w, b + h)) & Z, -2.5)
        else:
            P.tono(P.rect(-6, -36, 6, 40) & Z, 1.0)
            for a, b, w, h in ((-24, -20, 10, 14), (12, 10, 12, 12), (-30, 16, 8, 10)):
                Q = P.rect(a, b, a + w, b + h) & Z
                P.mat(Q, "parche", gordo(r, P.n, 2) * 2 - 1)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        tablas(P, r, 100, veta=0.8)
        Z = P.mats("lona")
        P.tono(Z & (gordo(r, P.n, 3) > 0.8), 0.8)
    return pieza(P_(L.sin_piso()))


def fogata():
    L = Lz(40, 12, 40, 203, mx=2, my=2)
    r = L.r
    G = L.gemelo()
    piedras = ((-20, -8, 9, 7, 8), (-18, -19, 8, 6, 9), (-8, -20, 10, 8, 7), (4, -20, 9, 5, 8), (12, -16, 8, 7, 9), (12, -6, 8, 6, 10), (11, 6, 9, 8, 9), (2, 12, 9, 6, 8), (-9, 12, 9, 7, 8), (-19, 4, 8, 6, 10))
    for x, z, w, h, d in piedras:
        L.cj(x, 0, z, x + w, h, z + d, "piedraOscura", float(r.choice([0, 1, 2])))
    L.cj(-12, 0, -12, 12, 3, 12, "carbon")
    for lado in CUATRO:
        sillares(L.piel(lado), r, 100, (30, 40), fuerza=0.5, mats=("piedraOscura",))
    P = L.piel("arriba")
    P.tono(P.mats("piedraOscura") & (gordo(r, P.n, 2) > 0.7), 1.0)
    M = P.hoja()
    for a, b, w in ((-10, -9, 4), (-3, -4, 5), (5, -10, 4), (-8, 4, 5), (4, 5, 4), (0, -11, 3), (-11, -2, 3), (8, -2, 3)):
        P.rect(a, b, a + w, b + w - 1, M)
    P.luz(G, M & P.mats("carbon"), "fuegoBajo", surco=0)
    partes = [P_(L.sin_piso()), P_(G)]
    for k, (largo, en, giro) in enumerate(((30, (0, 3, 0), (0, 20, 14)), (28, (2, 4, -2), (0, 140, 16)), (26, (-2, 5, 2), (0, 260, 18)))):
        T = Lz(largo, 5, 5, 204 + k, mx=2, my=2)
        T.cj(-largo // 2, 0, -3, largo // 2, 5, 2, "tronco")
        T.cj(-largo // 2, 0, -3, -largo // 2 + 9, 5, 2, "carbon", 1)
        tablas(T.piel("arriba"), T.r, 100, veta=1), tablas(T.piel("frente"), T.r, 100, horizontal=True, veta=1), tablas(T.piel("atras"), T.r, 100, horizontal=True, veta=1)
        for lado in ("der", "izq"):
            Pq = T.piel(lado)
            Pq.tono(Pq.ok, 1.5), Pq.tono(Pq.rect(-2, 1, 1, 4), -2)
        en2 = (en[0] + np.cos(np.radians(giro[1])) * largo * 0.36, en[1] + 3, en[2] - np.sin(np.radians(giro[1])) * largo * 0.36)
        partes.append(P_(T, en2, giro, en2))
    return partes


def caja_():
    L = Lz(24, 21, 24, 207, mx=2, my=2)
    r = L.r
    L.cj(-11, 0, -11, 11, 20, 11, "tronco")
    for sx in (-1, 1):
        for sz in (-1, 1):
            L.cj(min(sx * 12, sx * 8), 0, min(sz * 12, sz * 8), max(sx * 12, sx * 8), 21, max(sz * 12, sz * 8), "tronco", -1)
    L.cj(-12, 18, -12, 12, 21, 12, "tronco", 0.5)
    for lado in CUATRO:
        P = L.piel(lado)
        tablas(P, r, 5, horizontal=True)
        Z = P.rect(-8, 0, 8, 18)
        D = P.hoja()
        for k in range(-8, 8):
            P.rect(k, 8 - k - 1 + 1, k + 2, 8 - k + 2, D)
        P.tono(D & Z, -2.0)
        herraje(P, (P.rect(-12, 0, -8, 4) | P.rect(8, 0, 12, 4) | P.rect(-12, 17, -8, 21) | P.rect(8, 17, 12, 21)))
    P = L.piel("arriba")
    tablas(P, r, 6)
    herraje(P, P.rect(-12, -12, -8, -8) | P.rect(8, -12, 12, -8) | P.rect(-12, 8, -8, 12) | P.rect(8, 8, 12, 12))
    return pieza(P_(L.sin_piso()))


def barril():
    L = Lz(20, 27, 20, 209, mx=2, my=2)
    r = L.r
    for y0, y1, q in ((0, 27, 0),):
        L.cj(-10 + q, y0, -6 + q, 10 - q, y1, 6 - q, "tronco"), L.cj(-6 + q, y0, -10 + q, 6 - q, y1, 10 - q, "tronco"), L.cj(-8 + q, y0, -8 + q, 8 - q, y1, 8 - q, "tronco")
    L.quita(-5, 26, -5, 5, 27, 5)
    for lado in CUATRO:
        P = L.piel(lado)
        tablas(P, r, 4)
        herraje(P, P.rect(-10, 4, 10, 7) | P.rect(-10, 20, 10, 23))
    P = L.piel("arriba")
    tablas(P, r, 4)
    P.tono(P.rect(-6, -6, 6, 6), -1)
    return pieza(P_(L.sin_piso()))


def vasija():
    L = Lz(16, 26, 16, 211, mx=2, my=2)
    r = L.r
    for a, y0, y1 in ((4, 0, 2), (6, 2, 6), (8, 6, 16), (6, 16, 20), (4, 20, 23), (5, 23, 26)):
        L.cj(-a, y0, -a, a, y1, a, "barro")
    L.quita(-3, 24, -3, 3, 26, 3)
    L.cj(-3, 23, -3, 3, 24, 3, "negro")
    for lado in CUATRO:
        P = L.piel(lado)
        Z = P.mats("barro")
        P.mat(P.rect(-8, 9, 8, 14) & Z, "hueso", -1)
        M = P.hoja()
        for a in range(-8, 8, 4):
            P.rect(a, 10, a + 2, 13, M), P.rect(a + 2, 10, a + 4, 11, M)
        P.mat(M & P.mats("hueso"), "barro", -3)
        P.tono(P.rect(-8, 8, 8, 9) | P.rect(-8, 14, 8, 15), -2.5)
        P.tono(P.rect(-6, 17, 6, 18), -2), P.mat(P.rect(-5, 24, 5, 25) & Z, "hueso", -1)
    grieta(L.piel("frente"), r, 3, 8, 8, 0.3)
    return pieza(P_(L.sin_piso()))


SOL = letras("""
....#....#....
.#..#....#..#.
..#........#..
....######....
...#......#...
##.#.####.#.##
...#.#..#.#...
...#.#..#.#...
##.#.####.#.##
...#......#...
....######....
..#........#..
.#..#....#..#.
....#....#....
""")


def estandarte():
    L = Lz(40, 112, 12, 213, mx=2, my=2)
    r = L.r
    G = L.gemelo()
    L.cj(-9, 0, -6, 9, 4, 6), L.cj(-6, 4, -5, 6, 8, 5)  # piedras del pie
    L.cj(-2, 0, -1, 2, 101, 3, "tronco")
    for y, w in ((99, 3), (101, 2), (102, 4), (104, 5), (106, 4), (108, 2), (110, 1)):  # punta de lanza: con un tope y una perilla parecía cruz
        L.cj(-w, y, -1, w, min(y + 2, 112), 3, "oro")
    L.cj(-19, 94, -1, 19, 97, 2, "tronco")  # travesaño
    L.cj(-20, 93, -1, -18, 98, 2, "oro"), L.cj(18, 93, -1, 20, 98, 2, "oro")
    L.cj(-16, 40, -1, 16, 94, 1, "lona")  # tela
    for x0, x1, y in ((-16, -10, 52), (-10, -4, 44), (-4, 3, 58), (3, 9, 46), (9, 16, 54)):  # rasgada
        L.quita(x0, 36, -2, x1, y, 3)
    L.quita(-16, 52, -2, -13, 64, 3), L.quita(12, 70, -2, 17, 76, 3)
    L.cj(-2, 30, 1, 2, 60, 3, "tronco")
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        Z = P.mats("lona")
        P.tono(Z & (gordo(r, P.n, 3) > 0.8), 0.8)
        P.mat((P.rect(-16, 90, 16, 94) | P.rect(-16, 40, -14, 94) | P.rect(14, 40, 16, 94)) & Z, "oro", -1)
        P.tono(P.rect(-14, 89, 14, 90) & Z, -2)
        P.luz(G, P.pon(SOL, 0, 76) & Z, "turquesa", surco=-2)
        Q = P.rect(4, 60, 11, 66) & Z
        P.mat(Q, "parche", 0)
        tablas(P, r, 100, veta=0.8)
        sillares(P, r, 100, (8, 12), fuerza=0.6)
    for lado in ("der", "izq"):
        tablas(L.piel(lado), r, 100, veta=0.8)
    return pieza(P_(L.sin_piso()), P_(G))


def botin():
    L = Lz(40, 20, 32, 215, mx=2, my=2)
    r = L.r
    L.cj(-20, 0, -14, 18, 6, 16, "oro"), L.cj(-15, 6, -10, 13, 12, 12, "oro"), L.cj(-9, 12, -6, 7, 17, 8, "oro"), L.cj(-16, 0, -16, -4, 3, -12, "oro"), L.cj(8, 0, 10, 20, 4, 16, "oro")
    L.cj(-4, 17, -2, 3, 20, 4, "oro")
    # copa
    L.cj(10, 6, -8, 16, 8, -2, "oro", 1), L.cj(12, 8, -6, 14, 12, -4, "oro", 1), L.cj(9, 12, -9, 17, 17, -1, "oro", 1), L.quita(11, 15, -7, 15, 17, -3)
    # corona
    L.cj(-15, 12, 1, -5, 16, 11, "oro", 1.5), L.cj(-15, 16, 1, -12, 19, 4, "oro", 1.5), L.cj(-8, 16, 8, -5, 19, 11, "oro", 1.5), L.cj(-15, 16, 8, -12, 19, 11, "oro", 1.5), L.cj(-8, 16, 1, -5, 19, 4, "oro", 1.5)
    # joyas
    for x, y, z, w, m in ((-19, 6, -9, 5, "joya"), (1, 12, -9, 4, "joyaB"), (-2, 6, 12, 4, "lapis"), (14, 6, 3, 4, "joya"), (3, 17, 4, 3, "joya"), (-8, 3, -17, 4, "lapis"), (-12, 13, -1, 3, "joya")):
        L.cj(x, y, z, x + w, y + w - 1, z + w, m, 1)
    for lado in CUATRO + ("arriba",):
        P = L.piel(lado)
        Z = P.mats("oro")
        g = gordo(r, P.n, 3)
        P.tono(Z, np.where(g > 0.75, 1.5, np.where(g < 0.3, -1.5, 0)).astype(np.float32))
        g2 = gordo(r, P.n, 1)
        P.tono(Z & (g2 > 0.93), 3)
        M = P.hoja()
        for _ in range(26 if lado == "arriba" else 12):
            a, b = int(r.integers(2, P.n[0] - 5)), int(r.integers(2, P.n[1] - 4))
            M[a:a + 3, b] = True
        P.tono(M & Z, -2.6)
    return pieza(P_(L.sin_piso()))


def jaula():
    L = Lz(32, 48, 32, 217, mx=2, my=2)
    r = L.r
    L.cj(-16, 0, -16, 16, 5, 16, "tronco"), L.cj(-16, 40, -16, 16, 44, 16, "hierro"), L.cj(-12, 44, -12, 12, 46, 12, "hierro")
    L.cj(-3, 46, -1, 3, 48, 1, "hierro")
    L.cj(-14, 5, -14, 14, 6, 14, "negro")
    for s in (-1, 1):
        for q in (-16, -1, 14):
            L.cj(q, 5, min(s * 16, s * 14), q + 2, 40, max(s * 16, s * 14), "hierro")
            L.cj(min(s * 16, s * 14), 5, q, max(s * 16, s * 14), 40, q + 2, "hierro")
    # huesos dentro
    L.cj(-8, 6, -4, 0, 12, 4, "hueso"), L.cj(2, 6, 2, 12, 8, 4, "hueso")
    P = L.piel("frente", L.b(-8, 6, -6, 0, 12, 4))
    for lado in CUATRO:
        Pq = L.piel(lado)
        tablas(Pq, r, 6, horizontal=False)
        herraje(Pq, Pq.rect(-16, 2, 16, 4))
        Pq.tono(Pq.rect(-16, 40, 16, 41), -2)
        g = gordo(r, Pq.n, 2)
        Pq.mat(Pq.mats("hierro") & (g > 0.86), "brasaRoca", 1)  # óxido
    Ps = L.piel("arriba")
    Z = Ps.rect(-8, -4, 0, 4)
    Ps.tono(Ps.rect(-7, -3, -5, -1) | Ps.rect(-3, -3, -1, -1), -6)
    return pieza(P_(L.sin_piso()))


def craneo(L, x, y, z, s=1, mat="hueso"):
    """Cráneo de 8×7×8 mirando a −Z (s = −1: mirando a +Z)."""
    L.cj(x - 4, y + 2, z - 4, x + 4, y + 8, z + 4, mat), L.cj(x - 3, y, z - 4 if s > 0 else z, x + 3, y + 2, z if s > 0 else z + 4, mat, -1)
    P = L.piel("frente" if s > 0 else "atras", L.b(x - 4, y, z - 4, x + 4, y + 8, z + 4))
    P.tono(P.rect(x - 3, y + 4, x - 1, y + 6) | P.rect(x + 1, y + 4, x + 3, y + 6), -7)
    P.tono(P.rect(x - 1, y + 2, x + 1, y + 3), -5)
    P.tono(P.rect(x - 2, y, x - 1, y + 2) | P.rect(x + 1, y, x + 2, y + 2), -3)


def huesos():
    L = Lz(32, 20, 32, 219, mx=2, my=2)
    r = L.r
    L.cj(-13, 0, -6, 11, 3, 10, "hueso", -1.5), L.cj(-8, 3, -2, 6, 5, 8, "hueso", -1)
    craneo(L, -6, 5, -2), craneo(L, 8, 0, -10), craneo(L, -10, 0, 9, -1)
    # costillar
    for k, x in enumerate((1, 7)):
        L.cj(x, 3, 2, x + 2, 12 - k, 4, "hueso"), L.cj(x, 10 - k, 2, x + 2, 12 - k, 10, "hueso"), L.cj(x, 3, 8, x + 2, 12 - k, 10, "hueso")
    L.cj(-1, 3, 5, 12, 5, 7, "hueso", -1)
    partes = [P_(L.sin_piso())]
    for k, (largo, en, giro) in enumerate(((22, (-4, 2, -13), (0, 25, 6)), (16, (-13, 6, 2), (0, 80, 30)))):
        T = Lz(largo, 3, 3, 220 + k, mx=2, my=2)
        T.cj(-largo // 2, 0, -1, largo // 2, 3, 2, "hueso")
        T.cj(-largo // 2 - 1, -1 + 1, -2, -largo // 2 + 3, 4, 3, "hueso", 1), T.cj(largo // 2 - 3, 0, -2, largo // 2 + 1, 4, 3, "hueso", 1)
        partes.append(P_(T, en, giro, en))
    return partes


def totem():
    L = Lz(28, 72, 16, 223, mx=2, my=2)
    r = L.r
    G = L.gemelo()
    L.cj(-6, 0, -5, 6, 4, 5), L.cj(-4, 4, -4, 5, 7, 4)
    L.cj(-2, 0, -1, 2, 52, 3, "tronco")
    L.cj(-9, 40, -1, 9, 42, 2, "tronco")  # travesaño de plumas
    for x, l, m in ((-9, 14, "pluma"), (-6, 10, "lona"), (5, 12, "pluma"), (8, 16, "lona")):
        L.cj(x - 1, 40 - l, 0, x + 2, 40, 1, m, 0.5)
        L.cj(x, 40 - l - 3, 0, x + 1, 40 - l, 1, m, 2)
    # cráneo de bestia: hocico largo, cuernos
    L.cj(-7, 54, -5, 7, 66, 5, "hueso"), L.cj(-5, 48, -8, 5, 58, -1, "hueso"), L.cj(-3, 44, -8, 3, 50, -3, "hueso", -1)
    L.cj(-10, 60, -2, -7, 66, 3, "hueso", -1), L.cj(7, 60, -2, 10, 66, 3, "hueso", -1)
    L.cj(-13, 62, -1, -10, 70, 2, "hueso", 1), L.cj(10, 62, -1, 13, 70, 2, "hueso", 1), L.cj(-14, 68, -1, -12, 72, 2, "hueso", 1.5), L.cj(12, 68, -1, 14, 72, 2, "hueso", 1.5)
    L.cj(-2, 50, 3, 2, 56, 5, "tronco")
    P = L.piel("frente")
    P.luz(G, P.rect(-5, 59, -2, 62) | P.rect(2, 59, 5, 62), surco=-6)
    P.tono(P.rect(-2, 46, -1, 48) | P.rect(1, 46, 2, 48), -6)
    P.tono(P.rect(-1, 50, 1, 58), -1.5)
    for a in (-4, -2, 0, 2):
        P.tono(P.rect(a, 44, a + 1, 45), -4)
    grieta(P, r, 3, 65, 8, 0.4)
    for lado in CUATRO:
        Pq = L.piel(lado)
        tablas(Pq, r, 100, veta=0.8)
        Pq.mat(Pq.rect(-2, 20, 3, 23) & Pq.mats("tronco"), "lona", 0), Pq.mat(Pq.rect(-2, 30, 3, 32) & Pq.mats("tronco"), "oro", 0)
        sillares(Pq, r, 100, (6, 9), fuerza=0.6)
    return pieza(P_(L.sin_piso()), P_(G))


def sarcofago():
    L = Lz(40, 26, 80, 225, mx=2, my=2)
    r = L.r
    L.cj(-20, 0, -40, 20, 4, 40, "oro"), L.cj(-18, 4, -38, 18, 22, 38, "lapis"), L.cj(-20, 22, -40, 20, 26, 40, "oro")
    L.quita(-15, 8, -35, 15, 27, 35)
    L.cj(-15, 6, -35, 15, 8, 35, "negro")
    # la momia apenas se adivina: vendas en el fondo y una tira que se sale
    L.cj(-7, 8, -30, 7, 11, 24, "venda", -2), L.cj(-5, 8, -32, 5, 13, -22, "venda", -1), L.cj(-9, 11, -6, 9, 12, 2, "venda", -1)
    L.cj(9, 10, 8, 20, 12, 13, "venda"), L.cj(18, 12, 8, 21, 27, 13, "venda", 1), L.cj(20, 14, 8, 22, 26, 13, "venda", 1)
    L.cj(-21, 24, -20, -14, 27, -14, "venda", 1), L.cj(-22, 12, -20, -20, 26, -14, "venda", 0.5)
    for lado in CUATRO:
        P = L.piel(lado)
        Z = P.mats("lapis")
        M = P.hoja()
        w = P.n[0]
        for a in range(0, w, 8):
            M[a:a + 2, :] = True
        P.mat(M & Z & P.rect(-40, 6, 40, 20), "oro", -1)
        P.tono(P.rect(-40, 4, 40, 5) | P.rect(-40, 21, 40, 22), -2.5)
        P.tono(P.rect(-40, 12, 40, 14) & P.mats("lapis"), 1.5)
        P.tono(P.rect(-40, 1, 40, 2) | P.rect(-40, 24, 40, 25), -1.8)
    P = L.piel("arriba")
    Z = P.mats("oro")
    M = P.hoja()
    for a in range(-40, 40, 6):
        M[:, int(a + P.c0[1]):int(a + P.c0[1]) + 1] = True
    P.tono(M & Z, -2)
    Pv = P.mats("venda")
    M = P.hoja()
    M[:, ::3] = True
    P.tono(M & Pv, -1.5)
    return pieza(P_(L.sin_piso()))


FIGURA = letras("""
....########....
...##########...
..############..
..###.####.###..
..############..
..####....####..
...##########...
.##############.
################
################
####..####..####
###.##.##.##.###
################
.##############.
..############..
..############..
..############..
...##########...
...##########...
...##########...
....########....
....########....
....########....
....########....
.....######.....
.....######.....
....########....
....########....
""")


def tapa_sarcofago():
    L = Lz(40, 11, 78, 227, mx=2, my=2)
    r = L.r
    L.cj(-20, 0, -38, 20, 4, 38, "oro"), L.cj(-18, 4, -36, 18, 7, 36, "lapis")
    c = L.b(-18, 4, -36, 18, 7, 36)
    P = L.piel("arriba")
    F = np.kron(FIGURA, np.ones((2, 2), bool))  # 32 × 56
    M = P.pon(F[::-1], 0, 0)
    i = P.idx(M)
    for k in (1, 2):
        L.m[i[0], i[1] + k, i[2]] = NUM["oro"]
    # cara y tocado más altos; brazos cruzados
    L.cj(-8, 7, 16, 8, 11, 32, "oro", 1), L.cj(-12, 9, 2, 12, 11, 8, "oro", 1)
    P = L.piel("arriba")
    Z = P.mats("oro")
    M = P.hoja()
    M[:, ::4] = True
    P.tono(M & Z & ~P.rect(-8, 16, 8, 32), -1.8)
    P.tono(P.rect(-5, 24, -2, 26) | P.rect(2, 24, 5, 26), -6), P.tono(P.rect(-2, 19, 2, 20), -4)
    P.mat((P.rect(-8, 28, 8, 32) | P.rect(-8, 16, -6, 30) | P.rect(6, 16, 8, 30)) & Z & (P.rect(-8, 16, 8, 32)), "lapis", 1)
    Zl = P.mats("lapis") & ~P.rect(-8, 16, 8, 32)
    marco = P.rect(-18, -36, 18, 36) & ~P.rect(-16, -34, 16, 34)
    P.mat(marco & Zl, "oro", -1)
    for lado in CUATRO:
        Pq = L.piel(lado)
        Pq.tono(Pq.rect(-40, 3, 40, 4), -2.5)
        M = Pq.hoja()
        M[::6, :] = True
        Pq.tono(M & Pq.mats("oro") & Pq.rect(-40, 0, 40, 3), -2)
    return pieza(P_(L.sin_piso()))


def lapida():
    L = Lz(24, 38, 10, 229, mx=2, my=2)
    r = L.r
    G = L.gemelo()
    L.cj(-12, 0, -5, 12, 4, 5), L.cj(-10, 4, -4, 10, 30, 4), L.cj(-8, 30, -4, 8, 35, 4), L.cj(-5, 35, -4, 5, 38, 4)
    L.quita(4, 30, -6, 12, 40, 6), L.quita(8, 24, -6, 12, 30, 0)
    acabar(L, r, 100, (30, 40), mug=5)
    P = L.piel("frente")
    P.luz(G, P.pon(s_cuadros(12, 2), -1, 20) | P.pon(s_barras(2, (2, 3), 1), -1, 9))
    grieta(P, r, 4, 30, 16, -0.3)
    verde(L, r, 1.2, 0.5)
    L.mata(-13, 2, -7, -5, 6, -4)
    return pieza(P_(L.sin_piso()), P_(G))


RUNAS = [letras(x) for x in ("#.#\n#.#\n###\n..#\n..#", "###\n#..\n###\n#..\n#..", "#..\n##.\n#.#\n##.\n#..", "#.#\n.#.\n#.#\n.#.\n#.#", "###\n#.#\n#.#\n#.#\n###", ".#.\n###\n.#.\n.#.\n.#.")]


def menhir():
    L = Lz(28, 72, 20, 231, mx=2, my=2)
    r = L.r
    G = L.gemelo()
    L.cj(-14, 0, -10, 14, 22, 10), L.cj(-13, 22, -9, 12, 46, 9), L.cj(-11, 46, -8, 11, 62, 8), L.cj(-8, 62, -6, 8, 68, 6), L.cj(-5, 68, -5, 3, 72, 4)
    L.quita(8, 54, -12, 14, 64, 12), L.quita(-16, 36, -12, -11, 46, 0)
    acabar(L, r, (14, 22), (30, 44), mug=8)
    for q, lado in enumerate(("frente", "atras")):
        P = L.piel(lado)
        M = P.hoja()
        for k in range(4):
            P.pon(np.kron(RUNAS[(k * 2 + q * 3) % 6], np.ones((2, 2), bool)), -1 + (k % 2), 54 - k * 13, M)
        P.luz(G, M)
        grieta(P, r, r.integers(-8, 8), 70, 30, r.uniform(-0.3, 0.3))
    verde(L, r, 1.0, 0.5)
    L.mata(-16, 0, -12, -8, 6, -8), L.mata(6, 60, 2, 12, 64, 8)
    return pieza(P_(L.sin_piso()), P_(G))


def caldero():
    L = Lz(54, 35, 54, 233, mx=2, my=2)
    r = L.r
    G = L.gemelo()
    for a, c, y0, y1 in ((21, 13, 5, 11), (27, 19, 11, 29), (27, 19, 31, 35), (24, 16, 29, 31)):
        L.cj(-a, y0, -c, a, y1, c, "hierro", -1), L.cj(-c, y0, -a, c, y1, a, "hierro", -1)
    L.quita(-22, 33, -15, 22, 36, 15), L.quita(-15, 33, -22, 15, 36, 22), L.quita(-19, 33, -19, 19, 36, 19)
    L.cj(-22, 32, -15, 22, 33, 15, "negro"), L.cj(-15, 32, -22, 15, 33, 22, "negro"), L.cj(-19, 32, -19, 19, 33, 19, "negro")
    for sx in (-1, 1):
        for sz in (-1, 1):
            L.cj(min(sx * 20, sx * 14), 0, min(sz * 20, sz * 14), max(sx * 20, sx * 14), 9, max(sz * 20, sz * 14), "hierro", -1.5)
    for lado in CUATRO:
        P = L.piel(lado)
        Z = P.mats("hierro")
        P.tono(Z & (gordo(r, P.n, 3) > 0.8), 1.0)
        P.tono(P.rect(-27, 29, 27, 30) | P.rect(-27, 13, 27, 14), -2)
        M = P.hoja()
        for a in range(-24, 26, 6):
            P.rect(a, 32, a + 2, 34, M)
        P.tono(M & Z, 2.5)
        P.tono(P.rect(-10, 18, 10, 19) | P.rect(-10, 23, 10, 24) | P.rect(-10, 18, -9, 24) | P.rect(9, 18, 10, 24), 2)
        P.mat(Z & (gordo(r, P.n, 2) > 0.9) & P.rect(-27, 5, 27, 14), "brasaRoca", 0)
    P = L.piel("arriba")
    Zc = P.mats("negro")
    P.luz(G, Zc, "caldo", surco=0)
    partes = [P_(L.sin_piso()), P_(G)]
    # burbujas: cuadritos oscuros sobre el caldo (otra capa, un pelo más arriba)
    return partes


def arma(tipo="A"):
    L = Lz(22, 48, 6, 235 if tipo == "A" else 236, mx=2, my=2, bajo=4)
    r = L.r
    if tipo == "A":
        L.cj(-3, -4, -1, 3, 30, 1, "hierro", 1), L.cj(-1, -4, -2, 1, 30, 2, "hierro", 2)
        L.cj(-8, 30, -2, 8, 33, 2, "oro"), L.cj(-9, 29, -2, -7, 35, 2, "oro"), L.cj(7, 29, -2, 9, 35, 2, "oro")
        L.cj(-1, 33, -1, 1, 43, 1, "tronco"), L.cj(-2, 43, -2, 2, 47, 2, "oro")
        L.quita(-3, 20, -2, -1, 24, 2)
        P = L.piel("frente")
        g = gordo(r, P.n, 2)
        P.mat(P.mats("hierro") & (g > 0.8), "brasaRoca", 1)
        P.tono(P.rect(-1, 35, 1, 36) | P.rect(-1, 38, 1, 39) | P.rect(-1, 41, 1, 42), -2.5)
        giro = (0, 0, 9)
    else:
        L.cj(-1, -4, -1, 2, 46, 2, "tronco")
        L.cj(-9, 30, -1, 10, 42, 2, "hierro"), L.cj(-11, 27, 0, -7, 45, 1, "hierro", 2), L.cj(8, 27, 0, 12, 45, 1, "hierro", 2)
        L.quita(-6, 30, -2, -3, 33, 3), L.quita(4, 39, -2, 7, 42, 3)
        L.cj(-1, 46, -1, 2, 48, 2, "oro")
        for lado in ("frente", "atras"):
            P = L.piel(lado)
            g = gordo(r, P.n, 2)
            P.mat(P.mats("hierro") & (g > 0.82), "brasaRoca", 1)
            P.mat(P.rect(-1, 33, 2, 39) & P.mats("hierro"), "oro", 0)
            P.tono(P.rect(-1, 10, 2, 11) | P.rect(-1, 18, 2, 19) | P.rect(-1, 14, 2, 15), -2.5)
        giro = (0, 0, -8)
    L.sin_piso()
    return pieza(P_(L, (0, 0, 0), giro))


def yunque():
    L = Lz(56, 45, 28, 237, mx=2, my=2)
    r = L.r
    L.cj(-14, 0, -12, 14, 24, 12, "tronco"), L.cj(-12, 0, -14, 12, 24, 14, "tronco")
    L.cj(-15, 14, -13, 15, 19, 13, "hierro"), L.cj(-13, 14, -15, 13, 19, 15, "hierro")
    L.cj(-14, 24, -10, 14, 29, 10, "hierro", -1), L.cj(-8, 29, -7, 8, 37, 7, "hierro", -1), L.cj(-20, 37, -10, 20, 45, 10, "hierro")
    L.cj(-26, 39, -6, -20, 45, 6, "hierro"), L.cj(-28, 41, -3, -26, 45, 3, "hierro"), L.cj(20, 40, -9, 26, 45, 9, "hierro")
    # raíces del tronco
    L.cj(-18, 0, -4, -14, 6, 4, "tronco", -1), L.cj(14, 0, -6, 19, 5, 2, "tronco", -1), L.cj(-4, 0, 14, 6, 5, 17, "tronco", -1)
    for lado in CUATRO:
        P = L.piel(lado)
        tablas(P, r, 5, veta=1.0)
        P.tono(P.mats("hierro") & (gordo(r, P.n, 3) > 0.8), 1.2)
        P.tono(P.rect(-30, 43, 30, 44) & P.mats("hierro"), 2.0)
        M = P.hoja()
        for a in range(-13, 14, 5):
            P.rect(a, 16, a + 1, 17, M)
        P.tono(M & P.mats("hierro"), 3)
    P = L.piel("arriba")
    P.tono(P.mats("hierro"), 1.0)
    P.tono(P.rect(12, -6, 16, -2), -4)
    Z = P.mats("tronco")
    for q in (3, 6, 9):
        P.tono((P.rect(-q, -q, q, q) & ~P.rect(-q + 1, -q + 1, q - 1, q - 1)) & Z, -1.5)
    return pieza(P_(L.sin_piso(), (0, -0.2, 0)))


def horno():
    L = Lz(80, 184, 88, 239, mx=4, my=4)
    r = L.r
    G, G2 = L.gemelo(), L.gemelo()
    c = [L.cj(-40, 0, -44, 40, 8, 44), L.cj(-37, 8, -41, 37, 60, 41), L.cj(-40, 60, -44, 40, 68, 44)]
    L.cj(-32, 68, -36, 32, 82, 38), L.cj(-24, 82, -28, 24, 96, 34)  # campana
    ch = L.cj(-16, 96, -10, 16, 172, 22)  # chimenea
    L.cj(-19, 110, -13, 19, 116, 25), L.cj(-20, 172, -14, 20, 178, 26), L.cj(-14, 178, -8, 14, 184, 20)
    L.quita(-10, 180, -4, 10, 186, 16)
    L.cj(-10, 178, -4, 10, 180, 16, "negro")
    # boca de 5×5
    L.quita(-20, 12, -46, 20, 52, -14)
    L.cj(-20, 8, -41, 20, 12, -14, "carbon")
    L.cj(-20, 12, -15, 20, 52, -14, "negro")
    L.cj(-26, 6, -46, 26, 12, -41), L.cj(-26, 12, -44, -20, 52, -41), L.cj(20, 12, -44, 26, 52, -41), L.cj(-26, 52, -45, 26, 58, -41)  # marco de la boca
    L.cj(-8, 52, -46, 8, 62, -41, "oro")  # clave
    # leños y repisa lateral
    L.cj(40, 0, -30, 46, 20, 20, "piedra", -1), L.cj(-14, 12, -30, 14, 17, -18, "tronco", -2)
    L.muerde(c[0], 3, (3, 6), 1), L.muerde(c[2], 3, (3, 6), 2), L.muerde(L.b(-16, 96, -10, 16, 172, 22), 3, (2, 5), 3, 0.3)
    L.quita(26, 60, 30, 44, 72, 48), L.quita(-22, 172, 10, -12, 180, 28)
    acabar(L, r, filas=[0, 8, 20, 30, 40, 50, 60, 68, 82, 96, 110, 116, 130, 144, 158, 172, 178, 184], ancho=(12, 26), mug=10)
    P = L.piel("frente")
    # hollín arriba de la boca y en la chimenea
    T = np.zeros(P.n, np.float32)
    for k in range(34):
        T[int(P.c0[0] - 22 + k // 3):int(P.c0[0] + 22 - k // 3), int(P.c0[1] + 58 + k)] = -2.6 * (1 - k / 34)
    P.tono(P.mats("piedra"), T)
    for lado in CUATRO:
        Pq = L.piel(lado)
        T = np.zeros(Pq.n, np.float32)
        for k in range(16):
            T[:, int(Pq.c0[1] + 183 - k)] = -2.5 * (1 - k / 16)
        Pq.tono(Pq.mats("piedra"), T)
    # fuego en la boca: fondo encendido en dos colores y brasas
    Pb = L.piel("frente", L.b(-20, 12, -15, 20, 52, -14))
    F = letras("""
........#...........
.......##....#......
...#...###..##......
..##..####.###...#..
..###.########..##..
.####################
.####################
######################
######################
""")
    Fm = Pb.pon(np.kron(F, np.ones((2, 2), bool))[:, :40], 0, 21)
    Pb.luz(G, Fm, "fuegoBajo", surco=0)
    Fi = Pb.pon(np.kron(letras("....#.....\n...##..#..\n..###.##..\n.########.\n##########"), np.ones((2, 2), bool)), 0, 17)
    Pb.luz(G2, Fi, "amarillo", surco=0)
    Pc = L.piel("arriba", L.b(-20, 8, -41, 20, 12, -14))
    M = Pc.hoja()
    for a, b, w in ((-16, -38, 5), (-6, -34, 6), (6, -39, 5), (12, -30, 4), (-14, -26, 4), (0, -24, 5)):
        Pc.rect(a, b, a + w, b + w - 1, M)
    Pc.luz(G, M & Pc.mats("carbon"), "fuegoBajo", surco=0)
    # emblema de sol dorado en la chimenea
    Pe = L.piel("frente", ch)
    S = np.kron(SOL, np.ones((2, 2), bool))
    Ms = Pe.pon(S, 0, 146)
    Pe.mat(Ms, "oro", 1)
    D = Ms.copy()
    D[1:] |= Ms[:-1]
    D[:, 1:] |= Ms[:, :-1]
    D[:-1] |= Ms[1:]
    D[:, :-1] |= Ms[:, 1:]
    Pe.tono(D & ~Ms, -2.4)
    L.prot[Pe.idx(D)] = True
    Po = L.piel("frente", L.b(-8, 52, -46, 8, 62, -41))
    Po.tono(Po.pon(s_marco(8, 6, 1), 0, 57), -2.5)
    greca(L.piel("der"), 62, -40, 40, 8, 5, -1.8), greca(L.piel("izq"), 62, -40, 40, 8, 5, -1.8)
    for lado in CUATRO:
        Pq = L.piel(lado)
        grieta(Pq, r, r.integers(-12, 12), 170, 40, r.uniform(-0.3, 0.3)), grieta(Pq, r, r.integers(-30, 30), 58, 30, r.uniform(-0.3, 0.3))
        tablas(Pq, r, 100)
    verde(L, r, 0.7, 0.3, lados=("der", "izq", "atras"))
    L.mata(-42, 6, 30, -34, 12, 46), L.mata(30, 66, 34, 42, 72, 46)
    return pieza(P_(L.sin_piso()), P_(G), P_(G2))


TOPES_C = dict(Tienda=600, Fogata=260, Caja=120, Barril=160, Vasija=180, Estandarte=320, Botin=380, Jaula=300, Huesos=300, Totem=380, Sarcofago=420, TapaSarcofago=420, Lapida=160, Menhir=220,
               Caldero=320, ArmaA=120, ArmaB=140, Yunque=260, Horno=900)
PIEZAS_C = {"Tienda": tienda, "Fogata": fogata, "Caja": caja_, "Barril": barril, "Vasija": vasija, "Estandarte": estandarte, "Botin": botin, "Jaula": jaula, "Huesos": huesos, "Totem": totem,
            "Sarcofago": sarcofago, "TapaSarcofago": tapa_sarcofago, "Lapida": lapida, "Menhir": menhir, "Caldero": caldero, "ArmaA": lambda: arma("A"), "ArmaB": lambda: arma("B"), "Yunque": yunque, "Horno": horno}


def hacer(nombre, piezas, topes, carpeta="sal", solo=None):
    M = Mod(nombre)
    for n, f in piezas.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"])
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²")
    resumen(ficha, topes)
    return ficha


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    carpeta = sys.argv[2] if len(sys.argv) > 2 else "sal"
    solo = sys.argv[3].split(",") if len(sys.argv) > 3 else None
    if que in ("ruinas", "todo"):
        hacer("Ruinas", PIEZAS_R, TOPES_R, carpeta, solo)
    if que in ("campamento", "todo"):
        hacer("Campamento", PIEZAS_C, TOPES_C, carpeta, solo)
