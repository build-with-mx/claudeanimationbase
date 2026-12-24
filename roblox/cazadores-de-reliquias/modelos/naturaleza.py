"""Naturaleza en pixel art para «Cazadores de Reliquias»: dos modelos, `Plantas` y `Riscos`.

Uso: naturaleza.py [plantas|riscos|todo] [carpeta]
Todo se esculpe con bloques gordos (pocos triángulos) y el detalle se PINTA: cambiar tono o material no cuesta triángulos.
`Riscos` se esculpe a 1/3 de su tamaño: el juego lo agranda ×3 (1 cubito = 3/8 de stud).
"""
import sys
from taller import *

for _n, _m in {
    # roca: sombra gris azulada, luz ocre; poco saturada para poder teñirla por zona
    "roca": Material(["#191724", "#262435", "#383548", "#4C4858", "#615B66", "#797172", "#93887E", "#AEA18A", "#C8B997", "#E2D3AB"], 5),
    "tierra": Material(["#1E110E", "#321C13", "#4A2B19", "#643D21", "#7F522C", "#9A6A3C", "#B48550"], 3, ruido=0.7),
    "hoja": Material(["#0B2824", "#0E3A2A", "#14522C", "#206E2B", "#38902F", "#5DAE33", "#8ACA3D", "#B9E257", "#E2F588"], 4, ruido=0.55, filo=0.75),
    "tronco": Material(["#1B1120", "#2D1C28", "#43282B", "#5B392D", "#754F34", "#906841", "#AC8454", "#C6A06C"], 3, ruido=0.7),
    "carbon": Material(["#07060A", "#100D13", "#1B161C", "#292027", "#392C30", "#4C3B3A", "#625048"], 2, ruido=0.7),
    "petalo": Material(["#8A4A0A", "#C27C0E", "#EBA616", "#FFC62E", "#FFE066", "#FFF3B0"], 3, ruido=0.4),
    "petaloB": Material(["#0B4A55", "#0F7480", "#17A3A6", "#3FD0C4", "#8DEEDD", "#D6FFF4"], 2, ruido=0.4),
    "petaloC": Material(["#9A3D6A", "#C95C8C", "#EB8DB0", "#F7BFD2", "#FFE6EE", "#FFFFFF"], 4, ruido=0.4),
    "sombrero": Material(["#0A1F33", "#0F3350", "#164C6E", "#20698A", "#3690A6", "#62BDC0"], 2, ruido=0.5),
    "tallo": Material(["#B9B39A", "#D4CFB6", "#EAE6D0", "#F8F5E6"], 1, ruido=0.4),
    "coco": Material(["#2A160C", "#452612", "#633A1A", "#825026"], 1, ruido=0.5),
}.items():
    material(_n, _m)

IDX = {l: i for i, l in enumerate(LADOS)}


class Lz(Lienzo):
    """Lienzo que puede esconder caras que nadie ve (la base contra el piso, la espalda contra el muro…) para no gastar triángulos.
    veo: máscara de bits por cubito (bit IDX[lado]) de las caras que sí se dibujan; oculto[lado]: cubitos cuya cara de ese lado no se dibuja."""
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.veo, self.oculto = None, {}

    def esconder(self, lado, M):
        self.oculto[lado] = self.oculto.get(lado, False) | M

    def sin_piso(self, y=0):
        M = np.zeros(self.m.shape, bool)
        M[:, y, :] = True
        self.esconder("abajo", M)

    def hornear(self):
        c = super().hornear()
        for lado, i in IDX.items():
            vis, j, col, me, ru = c[lado]
            if self.veo is not None:
                vis = vis & (((self.veo >> i) & 1) > 0)
            if lado in self.oculto:
                vis = vis & ~self.oculto[lado]
            c[lado] = (vis, j, col, me, ru)
        return c


def bits(*lados):
    return sum(1 << IDX[l] for l in lados)


def particion(r, total, lo, hi):
    """Corta [0, total) en tramos de lo..hi."""
    c = [0]
    while total - c[-1] > hi:
        c.append(c[-1] + int(r.integers(lo, hi + 1)))
    if total - c[-1] < lo * 0.6 and len(c) > 1:
        c.pop()
    c.append(total)
    return list(zip(c[:-1], c[1:]))


def gordo(r, forma, k):
    """Azar en cuadros de k×k(×k): manchas de pixel gordo."""
    n = [s // k + 1 for s in forma]
    a = r.random(n)
    for e in range(len(forma)):
        a = np.repeat(a, k, e)
    return a[tuple(slice(0, s) for s in forma)]


class Vista:
    """La piel de un lienzo vista desde un lado. Los dibujos van en [a, y]: a = x (frente, atrás) o z (der, izq); y hacia arriba.
    Para "arriba": [x, z]."""
    def __init__(self, L, lado):
        self.L, self.lado = L, lado
        self.eje, sg = LADOS[lado]
        sol = L.m > 0
        d = sol.argmax(self.eje) if sg < 0 else sol.shape[self.eje] - 1 - np.flip(sol, self.eje).argmax(self.eje)
        ok = sol.any(self.eje)
        self.d, self.ok = (d.T, ok.T) if self.eje == 0 else (d, ok)
        self.n = self.d.shape
        self.sg = sg

    def tres(self, a, y, k):
        return (k, y, a) if self.eje == 0 else (a, k, y) if self.eje == 1 else (a, y, k)

    def idx(self, M):
        M = M & self.ok
        a, y = np.nonzero(M)
        return self.tres(a, y, self.d[M])

    def tono(self, M, dt):
        i = self.idx(M)
        self.L.t[i] = np.clip(self.L.t[i] + dt, -9, 9)

    def mat(self, M, mat, tono=None, sobre=None):
        M = M & self.ok
        i = self.idx(M)
        tt = None if tono is None or np.isscalar(tono) else tono[M]
        if sobre:
            si = np.isin(self.L.m[i], [NUM[s] for s in sobre])
            i = tuple(q[si] for q in i)
            tt = None if tt is None else tt[si]
        self.L.m[i] = NUM[mat]
        if tono is not None:
            self.L.t[i] = tono if tt is None else tt

    def labios(self):
        """Orillas de repisa: cubitos de la piel que tienen aire encima."""
        a, y = np.nonzero(self.ok)
        k = self.d[self.ok]
        arr = self.L.m[self.tres(a, np.minimum(y + 1, self.n[1] - 1), k)] == 0
        M = np.zeros(self.n, bool)
        M[a, y] = arr
        return M

    def material(self):
        M = np.zeros(self.n, np.uint8)
        M[self.ok] = self.L.m[self.idx(self.ok)]
        return M


# ───────────── pintura de roca ─────────────
def pinta_roca(V, r, H, juntas=1.0):
    """Estratos, uniones verticales, grietas y sombra bajo los voladizos, todo pintado sobre la piel."""
    na, ny = V.n
    # estratos: rayas casi horizontales que se cortan
    y = int(r.integers(3, 7))
    while y < ny - 2:
        w = escalones(na, 12, 2, int(r.integers(1 << 30)))
        M = np.zeros(V.n, bool)
        a = 0
        while a < na:
            n = int(r.integers(16, 52))
            if r.random() < 0.78:
                aa = np.arange(a, min(na, a + n))
                yy = np.clip(y + w[aa], 0, ny - 1)
                M[aa, yy] = True
            a += n + int(r.integers(0, 8))
        V.tono(M, -1.7 * juntas)
        B = np.zeros_like(M)
        B[:, :-1] = M[:, 1:]
        V.tono(B & ~M, 0.9)
        y += int(r.integers(5, 11))
    # uniones verticales cortas
    for _ in range(int(na * ny / 620 * juntas)):
        a, y0, n = int(r.integers(1, na - 1)), int(r.integers(0, ny)), int(r.integers(5, 15))
        M = np.zeros(V.n, bool)
        M[a, y0:y0 + n] = True
        V.tono(M, -1.5)
        B = np.zeros_like(M)
        B[a - V.sg if 0 < a - V.sg < na else a, y0:y0 + n] = True
        V.tono(B, 0.6)
    # grietas que bajan temblando
    for _ in range(int(na * ny / 2600) + 2):
        a, y0, n = float(r.integers(2, na - 2)), int(r.integers(ny // 5, ny)), int(r.integers(14, 44))
        M = np.zeros(V.n, bool)
        da = r.uniform(-0.5, 0.5)
        for j in range(n):
            if not (0 <= int(a) < na and y0 - j >= 0):
                break
            M[int(a), y0 - j] = True
            a += da + r.integers(-1, 2) * 0.75
        V.tono(M, -3)
        B = np.zeros_like(M)
        B[1:] = M[:-1]
        V.tono(B & ~M, 0.8)
    # sombra pintada bajo lo que vuela
    d = V.d.astype(int)
    S = np.zeros(V.n, np.float32)
    for j in range(1, 9):
        arriba = np.full_like(d, 9999)
        arriba[:, :-j] = d[:, j:]
        okk = np.zeros_like(V.ok)
        okk[:, :-j] = V.ok[:, j:]
        tapa = okk & ((d - arriba) * (-V.sg) > 1) if V.sg < 0 else okk & ((arriba - d) > 1)
        S = np.maximum(S, tapa * (1 - j / 9))
    i = V.idx(S > 0)
    V.L.t[i] -= 1.8 * S[(S > 0) & V.ok]


def pasto_arriba(L, r, lleno=0.3, tierra=True, mat="hoja", lleno_piedra=0.5):
    """Pasto en todo lo que mira al cielo, con manchas de tierra y roca; debajo, una franja de tierra."""
    sol = L.m > 0
    top = sol & ~correr(sol, 1, 1)
    top[:, -1, :] = sol[:, -1, :]
    a = ruido3(L.m.shape, (9, 400, 9), int(r.integers(1 << 30)))
    g = gordo(r, L.m.shape, 2)
    verde = top & (a > np.where(L.m == NUM["piedra"], lleno_piedra, lleno)) & np.isin(L.m, [NUM["roca"], NUM["piedra"], NUM["tierra"]])
    cafe = top & ~verde & (a > lleno - 0.12) & (L.m == NUM["roca"])
    L.m[verde] = NUM[mat]
    L.t[verde] = np.where(g > 0.82, 2, np.where(g > 0.55, 1, np.where(g < 0.2, -1.5, 0)))[verde]
    L.m[cafe] = NUM["tierra"]
    if tierra:
        for k in (1, 2):
            b = correr(verde, 1, k) & sol & (L.m == NUM["roca"])
            L.m[b] = NUM["tierra"]
            L.t[b] = -0.5 * k + (g[b] > 0.6)
    return verde


def escurre(V, r, largo=(0, 0, 1, 2, 3, 4, 6, 9), mat="hoja", fuerza=1.0):
    """El pasto de las repisas escurre por la pared: tiras de 2 de ancho, de largo distinto, en manchones."""
    na, ny = V.n
    lab = V.labios() & (V.material() == NUM[mat])
    onda = ruido3((na, 1, 1), 14, int(r.integers(1 << 30)))[:, 0, 0]
    hilo = np.repeat(r.integers(0, len(largo), na // 2 + 1), 2)[:na]
    g = gordo(r, V.n, 2)
    M = np.zeros(V.n, bool)
    for a, y in zip(*np.nonzero(lab)):
        l = int(largo[hilo[a]] * float(np.clip((onda[a] - 0.42) * 5, 0, 1.7)) * fuerza + 0.5)
        for k in range(1, l + 1):
            if y - k < 0 or not V.ok[a, y - k] or V.d[a, y - k] != V.d[a, y]:
                break
            M[a, y - k] = True
    T = np.where(g > 0.8, 2, np.where(g > 0.5, 1, np.where(g < 0.22, -2, 0))).astype(np.float32)
    P = np.zeros_like(M)  # la punta de cada tira, más oscura
    P[:, 1:] = M[:, 1:] & ~M[:, :-1]
    T[P] -= 1
    V.mat(M, mat, T)
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]
    V.tono(S & ~M, -1.2)
    return M


def liana_pintada(V, r, a, y, largo, mat="hoja"):
    """Liana delgada pintada que cuelga desde (a, y), con hojitas a los lados."""
    na, ny = V.n
    d0 = None
    for k in range(largo):
        yy = y - k
        if yy < 0 or not (1 <= a < na - 2) or not V.ok[a, yy]:
            break
        if d0 is not None and abs(int(V.d[a, yy]) - d0) > 5:
            break
        d0 = int(V.d[a, yy])
        M = np.zeros(V.n, bool)
        M[a, yy] = True
        V.mat(M, mat, -2)
        if k % 4 == 1:
            s = 1 if (k // 4) % 2 else -1
            M = np.zeros(V.n, bool)
            M[min(a, a + 2 * s):max(a, a + 2 * s) + 1, max(0, yy - 2):yy + 1] = True
            M[a, :] = False
            V.mat(M, mat, float(r.integers(0, 3)))
        if r.random() < 0.08:
            a += int(r.integers(-1, 2))


def hiladas(C, lado, paso=12, ancho=(12, 24), sem=1, hondo=-2.2):
    r = np.random.default_rng(sem)
    a, b = C.tam(lado)
    v = 0
    while v < b:
        alto = paso + int(r.integers(-2, 3))
        if v:
            C.junta(lado, [(0, v), (a - 1, v)], hondo, 1.2)
        u = int(r.integers(4, ancho[1]))
        while u < a - 3:
            C.junta(lado, [(u, v), (u, min(b - 1, v + alto))], hondo, 1.0)
            u += int(r.integers(*ancho))
        v += alto


def simbolo(C, G, lado, M, mat="turquesa"):
    """Símbolo de luz pegado encima de la piel (malla aparte `_luz`): no parte la cara de piedra. Alrededor, surco oscuro pintado."""
    D = M.copy()
    D[1:] |= M[:-1]
    D[:-1] |= M[1:]
    D[:, 1:] |= M[:, :-1]
    D[:, :-1] |= M[:, 1:]
    C.tono(lado, D & ~M, -2.5)
    C.tono(lado, M, -3)
    C.brasa(lado, M, G, (mat,), sobre=("piedra", "piedraOscura", "roca", "oro", "sombrero", "tronco", "carbon", "hoja", "petaloB"))


def frente_min(L, x0, x1, y0, y1):
    """La z más salida de la piel en esa ventana (vista de frente)."""
    s = L.m[x0:x1, y0:y1] > 0
    d = np.where(s.any(2), s.argmax(2), 9999)
    return int(d.min())


def empotrar(L, x0, y0, x1, y1, sale, mat="piedra", tono=0, fondo=None):
    """Bloque de ruina metido en la pared: sale `sale` cubitos de lo más salido de la roca en ese lugar."""
    z = frente_min(L, x0, x1, y0, y1)
    s = L.m[x0:x1, y0:y1] > 0
    zz = int(np.where(s.any(2), s.argmax(2), 0).max()) + 2 if fondo is None else fondo
    z0 = max(1, z - sale)
    return L.caja(x0, y0, z0, x1, y1, max(zz, z + 2), mat, tono), z0


# ───────────── riscos ─────────────
MX, MZ = 8, 14


def bloques_risco(L, r, W, H, D, alturas=(14, 34), anchos=(12, 40), tope=(0, 4, 10, 18, 26), retiro=(-7, 0, 5, 9, 13, 16), plano=None, mete=(-5, 0, 0, 3, 7, 12)):
    """Pared por capas: cada estrato es una fila de bloques con su propio fondo; las de arriba se van metiendo (repisas) o salen (voladizos).
    plano = (x0, x1, y0, y1, z): zona que se deja lisa para tallar algo. Regresa la lista de bloques (x0, y0, z, x1, y1)."""
    bandas = particion(r, H, *alturas)
    zb, lista = MZ, []
    zfin = MZ + D
    for k, (y0, y1) in enumerate(bandas):
        if k:
            zb = int(np.clip(zb + r.choice(retiro), MZ - 2, MZ + D - 26))
        ultimo = k == len(bandas) - 1
        cols = particion(r, W, *anchos)
        for x0, x1 in cols:
            z = min(zb + int(r.choice(mete)), MZ + D - 16)
            yy = y1
            if ultimo:
                yy = max(y0 + 6, H - int(r.choice(tope)))
            # las orillas nunca quedan a ras de la del vecino: pares a la izquierda, nones a la derecha
            if x0 == 0:
                z, yy = z - z % 2, yy - yy % 2 if ultimo else yy
            if x1 == W:
                z, yy = z - z % 2 + 1, yy - yy % 2 + 1 if ultimo else yy
            if plano and x0 < plano[1] and x1 > plano[0] and y0 < plano[3] and yy > plano[2]:
                z = plano[4]
            L.caja(MX + x0, y0, z, MX + x1, yy, zfin, "roca", float(r.choice([-0.8, 0, 0, 0, 0.7])))
            lista.append((MX + x0, y0, z, MX + x1, yy))
    return lista


def contrafuertes(L, r, W, H, cuantos=3):
    """Costillas de roca que suben desde el piso: rompen las fajas horizontales y dan sombra de lado."""
    for _ in range(cuantos):
        w, h = int(r.integers(12, 24)), int(r.integers(H // 4, H * 5 // 8))
        x = MX + int(r.integers(3, W - w - 3))
        s = L.m[x:x + w, 0:h] > 0
        d = np.where(s.any(2), s.argmax(2), 9999)
        z = int(np.percentile(d[d < 9999], 30)) - int(r.integers(4, 9))
        z = max(2, z)
        L.caja(x, 0, z, x + w, h, z + 14, "roca", float(r.choice([-0.6, 0, 0.6])))
        L.caja(x + 3, h, z + 3, x + w - int(r.integers(2, 7)), h + int(r.integers(4, 12)), z + 14, "roca", 0.4)


def mordidas(L, r, lista, cuantas=8):
    """Pedazos caídos en los cantos de enfrente de algunos bloques (cambian la silueta; pocos y gordos)."""
    for j in r.permutation(len(lista))[:cuantas]:
        x0, y0, z, x1, y1 = lista[j]
        w, h, p = int(r.integers(6, 13)), int(r.integers(3, 8)), int(r.integers(3, 6))
        x = x0 if r.random() < 0.5 else max(x0, x1 - w)  # en una esquina: gasta menos
        if r.random() < 0.7:
            L.m[x:x + w, y1 - h:y1, z:z + p] = AIRE  # canto de arriba
        else:
            L.m[x:x + w, y0:y0 + h, z:z + p] = AIRE  # canto de abajo (hueco en sombra)


def chimenea(L, x, y0, y1, ancho=3, hondo=5):
    """Grieta vertical esculpida: sigue la piel."""
    s = L.m[x:x + ancho, y0:y1] > 0
    d = np.where(s.any(2), s.argmax(2), 9999).min(0)
    for j, y in enumerate(range(y0, y1)):
        if d[j] < 9999:
            L.m[x:x + ancho, y, d[j]:d[j] + hondo] = AIRE
            L.t[x - 1:x + ancho + 1, y, d[j]:d[j] + hondo + 2] -= 1.5


def penasco(L, r, x0, x1, y1, z0, z1, mat="roca"):
    """Roca suelta de dos bloques."""
    L.caja(x0, 0, z0, x1, y1, z1, mat, float(r.choice([-0.6, 0, 0.6])))
    w, d = x1 - x0, z1 - z0
    L.caja(x0 + int(w * 0.25), 0, z0 + 2, x1 - int(w * 0.2), y1 + max(3, y1 // 2), z1, mat, 0.5)


def copetes(L, r, V, cuantos, mat="hoja"):
    """Matas de pasto en bloque sobre las orillas de las repisas: un bloque que cuelga por delante y una hoja parada."""
    lab = V.labios() & (V.material() == NUM[mat])
    aa, yy = np.nonzero(lab)
    hechos = 0
    for _ in range(cuantos * 6):
        if hechos >= cuantos or not len(aa):
            break
        j = int(r.integers(len(aa)))
        a, y = int(aa[j]), int(yy[j])
        z = int(V.d[a, y])
        w = int(r.integers(6, 12))
        a0 = max(1, a - w // 2)
        if not lab[a0:a0 + w, y].all() or (V.d[a0:a0 + w, y] != z).any():
            continue
        hechos += 1
        h = int(r.integers(3, 6))
        cajas = [(a0, a0 + w, y - h + 1, y + 2, z - 2, z + 3)]
        q = a0 + int(r.integers(1, max(2, w - 5)))
        cajas.append((q, q + min(5, w - 2), y - h - 3, y - h + 1, z - 2, z + 1))  # segundo piso, más angosto
        q = a0 + int(r.integers(0, w - 2))
        cajas.append((q, q + 2, y + 2, y + 2 + int(r.integers(3, 7)), z, z + 2))  # hoja parada
        for k, (xa, xb, ya, yb, za, zb) in enumerate(cajas):
            ya, za = max(1, ya), max(0, za)
            q = np.s_[xa:xb, ya:yb, za:zb]
            L.m[q] = NUM[mat]
            g = gordo(r, L.m[q].shape, 2)
            L.t[q] = np.where(g > 0.7, 2, np.where(g < 0.25, -1, 0.5)) - (k == 1) * 1.0 + (k == 2)


def liana_bloque(L, r, V, a, y, largo, mat="hoja"):
    """Liana gorda en bloque pegada a la pared: tramos de 2×2 con racimos de hojas."""
    z = int(V.d[a, y])
    yy = y
    while yy > y - largo and yy > 2:
        n = int(r.integers(12, 20))
        if V.ok[a, max(0, yy - n)]:
            z = min(z, int(V.d[a, max(0, yy - n):yy + 1].min()))
        L.m[a:a + 2, max(1, yy - n):yy + 1, z - 2:z] = NUM[mat]
        L.t[a:a + 2, max(1, yy - n):yy + 1, z - 2:z] = -1.5
        s = int(r.choice([-2, 0]))
        L.m[a + s:a + s + 4, max(1, yy - n):max(1, yy - n) + 5, z - 3:z] = NUM[mat]
        L.t[a + s:a + s + 4, max(1, yy - n):max(1, yy - n) + 5, z - 3:z] = 1.5
        yy -= n


def tonos_generales(L, r, H):
    """Abajo más frío y oscuro, arriba más cálido; manchas grandes."""
    y = np.arange(L.m.shape[1], dtype=np.float32)[None, :, None]
    L.t += (y / H - 0.5) * 1.8
    L.t += (ruido3(L.m.shape, 26, int(r.integers(1 << 30))) - 0.5) * 2.2


# ruinas empotradas ───────────
def ruina_columna(L, G, x, y0, h, sem=1):
    """Pedazo de columna con basa y capitel, medio tragada por la roca."""
    r = np.random.default_rng(sem)
    C, z = empotrar(L, x - 9, y0, x + 9, y0 + 7, 7)
    C.junta("frente", [(6, 0), (6, 6)]), C.junta("frente", [(13, 0), (13, 6)])
    Cf, _ = empotrar(L, x - 6, y0 + 7, x + 6, y0 + h - 8, 5, fondo=z + 12)
    hiladas(Cf, "frente", 11, (20, 30), sem)
    hiladas(Cf, "der", 11, (20, 30), sem + 1), hiladas(Cf, "izq", 11, (20, 30), sem + 2)
    Cc, _ = empotrar(L, x - 10, y0 + h - 8, x + 10, y0 + h, 8, fondo=z + 12)
    c = Cc.c
    L.m[c[0]:c[0] + 6, c[4] - 4:c[4], c[2]:c[2] + 5] = AIRE  # capitel roto
    Cc.junta("frente", [(8, 0), (8, 7)])
    w, q = Cf.tam("frente")
    M = cuadros(Cf.hoja("frente"), 1, q // 2 - 5, 10, 2)
    rect(M, 5, q // 2 + 8, 2, 2), rect(M, 5, q // 2 + 12, 2, 4), rect(M, 5, q // 2 - 9, 2, 2)
    simbolo(Cf, G, "frente", M)
    Cf.grieta("frente", 3, 0, 0.3, 1, q // 2, sem)
    return Cc


def ruina_arco(L, G, x, y0, sem=2):
    """Puerta tapiada: jambas, dintel con signos y un hueco oscuro con escalones."""
    C, z = empotrar(L, x - 22, y0, x + 22, y0 + 44, 4)
    hiladas(C, "frente", 10, (11, 20), sem)
    Cl, _ = empotrar(L, x - 27, y0 + 44, x + 27, y0 + 55, 7)  # dintel
    hiladas(Cl, "frente", 12, (18, 28), sem + 1)
    z = C.c[2]
    L.m[x - 11:x + 11, y0 + 4:y0 + 38, z:z + 9] = AIRE  # hueco
    L.caja(x - 11, y0 + 4, z + 9, x + 11, y0 + 38, z + 12, "piedraOscura", -2)
    L.caja(x - 14, y0, z - 4, x + 14, y0 + 4, z + 12, "piedra", 0.5)  # umbral
    L.caja(x - 11, y0 + 4, z + 4, x + 11, y0 + 8, z + 12, "piedra", -1)  # escalón adentro
    L.caja(x - 11, y0 + 8, z + 6, x - 2, y0 + 27, z + 12, "piedraOscura", 0)  # tapia caída a un lado
    L.m[x + 16:x + 22, y0 + 30:y0 + 44, z:z + 5] = AIRE  # jamba rota
    M = Cl.hoja("frente")
    for u in (8, 23, 38):
        marco(M, u, 2, 8, 7, 2)
    rect(M, 26, 4, 2, 3)
    simbolo(Cl, G, "frente", M)
    M = C.hoja("frente")
    for u in (3, 38):
        rect(M, u, 10, 3, 3), rect(M, u, 16, 3, 8), rect(M, u, 27, 3, 3)
    simbolo(C, G, "frente", M)
    C.grieta("frente", 8, 0, 0.3, 1, 30, sem)
    return Cl


def ruina_muro(L, G, x, y0, w=46, h=34, sem=3):
    """Paño de muro con una greca grande, roto por un lado."""
    C, z = empotrar(L, x - w // 2, y0, x + w // 2, y0 + h, 4)
    hiladas(C, "frente", 11, (12, 22), sem)
    L.m[x + w // 2 - 9:x + w // 2, y0 + h - 12:y0 + h, z:z + 6] = AIRE  # esquina rota
    L.m[x + w // 2 - 5:x + w // 2, y0 + h - 20:y0 + h - 12, z:z + 6] = AIRE
    C2, _ = empotrar(L, x - w // 2 - 3, y0 + h - 6, x + w // 2 - 12, y0 + h, 7, fondo=z + 10)  # cornisa
    C2.junta("frente", [(12, 0), (12, 5)]), C2.junta("frente", [(26, 0), (26, 5)])
    C.tono("frente", marco(C.hoja("frente"), 11, 8, 25, 25, 1), -2.5)
    M = espiral(C.hoja("frente"), 14, 11, 19, 3)
    simbolo(C, G, "frente", M)
    M = C.hoja("frente")
    rect(M, 40, 14, 3, 3), rect(M, 40, 20, 3, 6)
    simbolo(C, G, "frente", M)
    C.grieta("frente", 6, 0, 0.4, 1, 26, sem)
    return C2


def acabar_risco(L, r, H, lados=("frente",), copete=6, lianas=2, pintadas=7, lleno=0.3):
    """Pasto arriba, escurridos, matas en bloque y lianas."""
    pasto_arriba(L, r, lleno)
    for lado in lados:
        V = Vista(L, lado)
        escurre(V, r)
        lab = V.labios()
        aa, yy = np.nonzero(lab & (V.material() == NUM["hoja"]))
        for _ in range(pintadas):
            if len(aa):
                j = int(r.integers(len(aa)))
                liana_pintada(V, r, int(aa[j]), int(yy[j]) - 1, int(r.integers(14, 42)))
    V = Vista(L, "frente")
    copetes(L, r, V, copete)
    V = Vista(L, "frente")
    lab = V.labios() & (V.material() == NUM["hoja"])
    aa, yy = np.nonzero(lab)
    for _ in range(lianas):
        if len(aa):
            j = int(r.integers(len(aa)))
            if 3 < aa[j] < V.n[0] - 5:
                liana_bloque(L, r, V, int(aa[j]), int(yy[j]), int(r.integers(26, 60)))


def lienzo_risco(W, H, D, sem, extra_y=12):
    nx, nz = W + 2 * MX, D + MZ + 1
    L = Lz(nx, H + extra_y, nz, (-nx / 2, 0, -(MZ + D / 2)), semilla=sem)
    G = Lienzo(nx, H + extra_y, nz, (-nx / 2, 0, -(MZ + D / 2)), semilla=sem)
    L.sin_piso()
    return L, G


def cerrar_risco(L, D):
    """La espalda es un plano liso (un solo cuadro) y la base no se dibuja."""
    pass


def risco(sem, H, D, ruina, W=118, sem2=0):
    r = np.random.default_rng(sem)
    L, G = lienzo_risco(W, H, D, sem)
    lista = bloques_risco(L, r, W, H, D)
    contrafuertes(L, r, W, H, 3)
    mordidas(L, r, lista, 8)
    xs = sorted({b[0] for b in lista if MX + 12 < b[0] < MX + W - 12})
    for x in list(r.choice(xs, min(2, len(xs)), replace=False)) if xs else []:
        y0 = int(r.integers(10, H // 2))
        chimenea(L, int(x) - 1, y0, min(H - 8, y0 + int(r.integers(30, 70))))
    # rocas caídas al pie
    for _ in range(3):
        w = int(r.integers(10, 22))
        x = int(r.integers(MX + 2, MX + W - w - 2))
        z = frente_min(L, x, x + w, 0, 6)
        penasco(L, r, x, x + w, int(r.integers(6, 14)), z - int(r.integers(5, 10)), z + 3)
    tonos_generales(L, r, H)
    pinta_roca(Vista(L, "frente"), r, H)
    for lado in ("izq", "der"):
        pinta_roca(Vista(L, lado), r, H)
    ruina(L, G, r)
    acabar_risco(L, np.random.default_rng(sem + 100 + sem2), H)
    return L, G


def ruinas_A(L, G, r):
    c = ruina_columna(L, G, MX + 34, 26, 62, 5)
    c2 = ruina_columna(L, G, MX + 84, 26, 40, 6)
    C, z = empotrar(L, MX + 20, 20, MX + 98, 26, 9)  # grada que las une
    hiladas(C, "frente", 6, (14, 24), 4)


def ruinas_B(L, G, r):
    ruina_arco(L, G, MX + 62, 0, 7)


def ruinas_C(L, G, r):
    ruina_muro(L, G, MX + 44, 52, 46, 36, 9)
    ruina_columna(L, G, MX + 96, 28, 44, 11)


# el rostro ───────────
def cuelga(V, r, a0, a1, y, largo, lleno=0.8, mat="hoja"):
    """Mata pintada que cuelga desde la fila y: larga al centro, deshilachada a los lados (no gasta triángulos)."""
    n = a1 - a0
    onda = ruido3((n, 1, 1), 5, int(r.integers(1 << 30)))[:, 0, 0]
    hilo = np.repeat(r.random(n // 2 + 1), 2)[:n]
    M = np.zeros(V.n, bool)
    for i in range(n):
        l = int(largo * np.sin(np.pi * (i + 0.5) / n) ** 0.6 * (0.35 + 0.65 * onda[i]) * (0.55 + 0.75 * hilo[i]) + 1.5)
        M[a0 + i, max(0, y - l):y + 1] = True
    g = gordo(r, V.n, 2)
    M &= (g < lleno) | (np.arange(V.n[1])[None, :] > y - 3)
    T = np.where(g > 0.62, 2, np.where(g > 0.4, 1, np.where(g < 0.15, -2, 0))).astype(np.float32)
    V.mat(M, mat, T)
    S = np.zeros_like(M)
    S[:, :-1] = M[:, 1:]
    V.tono(S & ~M, -1.2)


def risco_cara(sem=41, H=186, D=64, W=118):
    r = np.random.default_rng(sem)
    L, G = lienzo_risco(W, H, D, sem)
    zc = MZ + 20  # plano donde se talla la cara
    lista = bloques_risco(L, r, W, H, D, plano=(6, W - 6, 30, 172, zc), retiro=(0, 4, 6, 8), alturas=(20, 30))
    mordidas(L, r, lista, 3)
    tonos_generales(L, r, H)
    for lado in ("frente", "izq", "der"):
        pinta_roca(Vista(L, lado), r, H)
    cx = MX + W // 2
    P = "piedra"

    def caja(x0, y0, x1, y1, sale, tono=0, mat=P, fondo=zc + 10):
        x0, x1 = sorted((x0, x1))
        return L.caja(cx + x0, y0, zc - sale, cx + x1, y1, fondo, mat, tono)

    base = caja(-44, 34, 44, 150, 4, -0.6)
    hiladas(base, "frente", 13, (14, 26), 3)
    toc = caja(-48, 134, 48, 156, 9, 0.4)  # tocado
    hiladas(toc, "frente", 22, (22, 34), 5)
    cop = caja(-18, 156, 18, 170, 7, 0.2)  # remate
    cop.junta("frente", [(12, 0), (12, 13)]), cop.junta("frente", [(24, 0), (24, 13)])
    caja(-32, 156, -18, 163, 6), caja(18, 156, 32, 163, 6)
    for s in (-1, 1):
        ceja = caja(s * 18, 122, s * 44, 134, 14, 0.7)  # ceja de fuera, alta
        ceja.junta("frente", [(13, 0), (13, 11)])
        caja(s * 3, 116, s * 18, 129, 14, 0.5)  # ceja de dentro, baja: ceño
        x0, x1 = sorted((s * 13, s * 41))
        L.m[cx + x0:cx + x1, 102:122, zc - 4:zc + 2] = AIRE  # cuenca
        ojo = L.caja(cx + x0, 102, zc + 2, cx + x1, 122, zc + 10, "piedraOscura", -2.5)
        M = ojo.hoja("frente")
        marco(M, 4, 6, 20, 11, 2)
        rect(M, 12, 10, 4, 3)
        simbolo(ojo, G, "frente", M)
        pom = caja(s * 13, 84, s * 42, 102, 8, 0.3)  # pómulo
        pom.junta("frente", [(0, 9), (28, 9)]), pom.junta("frente", [(14, 0), (14, 9)])
        ore = caja(s * 44, 78, s * 54, 126, 6, -0.3)  # orejera
        M = marco(ore.hoja("frente"), 2, 32, 6, 8, 2)
        simbolo(ore, G, "frente", M)
        ore.junta("frente", [(0, 20), (9, 20)])
        com = caja(s * 26, 62, s * 42, 84, 6, 0)  # mejilla baja
        com.junta("frente", [(0, 11), (15, 11)])
    nar = caja(-7, 96, 7, 126, 16, 0.8)
    nar.junta("frente", [(0, 14), (13, 14)])
    nar2 = caja(-12, 84, 12, 98, 20, 1.0)
    L.m[cx - 9:cx - 4, 84:88, zc - 20:zc - 14] = AIRE
    L.m[cx + 4:cx + 9, 84:88, zc - 20:zc - 14] = AIRE
    lab = caja(-26, 75, 26, 84, 11, 0.5)  # labio de arriba
    L.m[cx - 30:cx + 30, 58:75, zc - 6:zc + 3] = AIRE  # boca: ranura con las puntas caídas
    L.caja(cx - 30, 58, zc + 3, cx + 30, 75, zc + 10, "piedraOscura", -2.5)
    quij = caja(-34, 40, 34, 58, 10, 0.2)
    caja(-22, 58, 22, 63, 10, 0.2)  # labio de abajo: deja las comisuras abiertas hacia abajo
    for u in (-21, -10, 2, 13):
        caja(u, 67, u + 8, 75, 8, 1.8)  # dientes
    for s in (-1, 1):
        caja(s * 23, 58, s * 29, 67, 8, 1.8)  # colmillos de abajo
    hiladas(quij, "frente", 10, (16, 26), 8)
    caja(-20, 34, 20, 40, 8, -0.2)
    # signos
    M = toc.hoja("frente")
    rombo(M, 48, 11, 9, 2)
    rect(M, 47, 10, 3, 3)
    cuadros(M, 15, 5, 13, 2), cuadros(M, 69, 5, 13, 2)
    simbolo(toc, G, "frente", M)
    M = quij.hoja("frente")
    rect(M, 32, 5, 4, 4), rect(M, 32, 11, 4, 5)
    simbolo(quij, G, "frente", M)
    # el tiempo: un lado roto, grietas, musgo
    L.m[cx + 30:cx + 50, 140:160, zc - 9:zc - 4] = AIRE
    L.m[cx + 40:cx + 50, 128:140, zc - 9:zc - 4] = AIRE
    L.m[cx - 36:cx - 26, 40:48, zc - 10:zc - 4] = AIRE
    for C in (toc, nar, quij, base):
        w, q = C.tam("frente")
        C.grieta("frente", int(r.integers(4, w - 4)), 0, r.uniform(-0.4, 0.4), 1, q, int(r.integers(99)))
    base.grieta("frente", 20, 30, 0.5, 1, 60, 5), base.grieta("frente", 70, 50, -0.3, 1, 50, 6)
    rr = np.random.default_rng(sem + 7)
    pasto_arriba(L, rr, 0.3, lleno_piedra=0.58)
    V = Vista(L, "frente")
    escurre(V, rr)
    cuelga(V, rr, cx - 46, cx - 26, 134, 16), cuelga(V, rr, cx + 34, cx + 46, 122, 22), cuelga(V, rr, cx + 6, cx + 30, 58, 14)
    cuelga(V, rr, cx - 50, cx - 34, 156, 16), cuelga(V, rr, cx - 12, cx + 2, 84, 9)
    lab_ = V.labios() & (V.material() == NUM["hoja"])
    aa, yy = np.nonzero(lab_ & (np.abs(np.arange(V.n[0]) - cx)[:, None] > 46))
    for _ in range(6):
        j = int(rr.integers(len(aa)))
        liana_pintada(V, rr, int(aa[j]), int(yy[j]) - 1, int(rr.integers(14, 42)))
    copetes(L, rr, V, 5)
    V = Vista(L, "frente")
    liana_bloque(L, rr, V, cx + 40, 150, 44)
    return L, G


# torre ───────────
def risco_alto(sem=51, W=106, H=252, D=80):
    """Aguja de roca para las esquinas: se ve por los cuatro lados."""
    r = np.random.default_rng(sem)
    nx, nz = W + 2 * MX, D + 2 * MZ
    L = Lz(nx, H + 30, nz, (-nx / 2, 0, -nz / 2), semilla=sem)
    G = Lienzo(nx, H + 30, nz, (-nx / 2, 0, -nz / 2), semilla=sem)
    L.sin_piso()
    bandas = particion(r, H, 22, 40)
    n = len(bandas)
    for k, (y0, y1) in enumerate(bandas):
        f = k / max(1, n - 1)
        e = int(4 + 24 * f ** 1.4)  # se adelgaza hacia arriba
        if r.random() < 0.3 and k:
            e -= 5  # panza que vuela
        ez = int(e * D / W)
        x0, x1, z0, z1 = MX + e, MX + W - e, MZ + ez, MZ + D - ez
        j = lambda: int(r.integers(-3, 4))
        L.caja(x0 + j(), y0, z0 + j(), x1 + j(), y1, z1 + j(), "roca", float(r.choice([-0.7, 0, 0.6])))
        for _ in range(3):  # contrafuertes: bloques que salen por un lado
            w, d = int(r.integers(16, (x1 - x0) * 2 // 3)), int(r.integers(14, (z1 - z0) * 2 // 3))
            xa, za = int(r.integers(x0 - 5, x1 - w + 6)), int(r.integers(z0 - 5, z1 - d + 6))
            ya = y0 if r.random() < 0.7 else y0 + int(r.integers(4, 10))
            L.caja(xa, ya, za, xa + w, y1 - int(r.integers(0, 8)), za + d, "roca", float(r.choice([-0.7, 0, 0.6])))
    # en la punta: lo que queda de un portal
    y1 = bandas[-1][1]
    L.caja(MX + 30, y1, MZ + 24, MX + 76, y1 + 4, MZ + 54, "piedra", 0)
    for xa, hh in ((34, 22), (62, 14)):
        C = L.caja(MX + xa, y1 + 4, MZ + 30, MX + xa + 9, y1 + 4 + hh, MZ + 40, "piedra", 0.3)
        hiladas(C, "frente", 8, (20, 30), xa)
        M = C.hoja("frente")
        rect(M, 3, 5, 3, 3), rect(M, 3, 10, 3, 5)
        simbolo(C, G, "frente", M)
    C = L.caja(MX + 31, y1 + 26, MZ + 29, MX + 58, y1 + 32, MZ + 41, "piedra", 0.6)
    C.junta("frente", [(13, 0), (13, 5)])
    for _ in range(4):
        w = int(r.integers(12, 22))
        x = int(r.integers(MX, MX + W - w))
        z = frente_min(L, x, x + w, 0, 6)
        penasco(L, r, x, x + w, int(r.integers(7, 15)), max(1, z - int(r.integers(5, 10))), z + 3)
    tonos_generales(L, r, H)
    for lado in ("frente", "izq", "der", "atras"):
        pinta_roca(Vista(L, lado), r, H)
    # ruinas: una escalera tallada y un nicho con signo
    yb = bandas[2][0]
    C, z = empotrar(L, MX + 36, yb, MX + 70, yb + 40, 4)
    hiladas(C, "frente", 10, (12, 20), 4)
    L.m[MX + 46:MX + 60, yb + 6:yb + 30, z:z + 6] = AIRE
    L.caja(MX + 46, yb + 6, z + 6, MX + 60, yb + 30, z + 9, "piedraOscura", -2)
    M = np.zeros((14, 24), bool)
    Cn = Caras(L, (MX + 46, yb + 6, z + 6, MX + 60, yb + 30, z + 9))
    M = cuadros(Cn.hoja("frente"), 2, 5, 10, 2)
    rect(M, 6, 18, 2, 4)
    simbolo(Cn, G, "frente", M)
    Cl, _ = empotrar(L, MX + 32, yb + 40, MX + 74, yb + 48, 3)
    L.bisel(Cl.c, 1)
    M = Cl.hoja("frente")
    for u in (6, 18, 30):
        marco(M, u, 2, 6, 5, 2)
    simbolo(Cl, G, "frente", M)
    rr = np.random.default_rng(sem + 3)
    acabar_risco(L, rr, H, lados=("frente", "izq", "der", "atras"), copete=6, lianas=2, pintadas=5)
    for lado in ("izq", "der"):
        V = Vista(L, lado)
    return L, G


def roca_suelta(sem, w, h, d):
    """Peñasco con musgo (medidas en cubitos del modelo; el juego lo agranda ×3)."""
    r = np.random.default_rng(sem)
    nx, nz = w + 8, d + 8
    L = Lz(nx, h + 12, nz, (-nx / 2, 0, -nz / 2), semilla=sem)
    L.sin_piso()
    b = (4, 0, 4, 4 + w, int(h * 0.58), 4 + d)
    L.caja(*b, "roca", -0.4)
    L.bisel(b, 2, "y")
    b2 = (4 + int(w * 0.16), 0, 4 + int(d * 0.2), 4 + int(w * 0.8), h, 4 + int(d * 0.84))
    L.caja(*b2, "roca", 0.4)
    L.bisel(b2, 2, "y")
    L.caja(4 + int(w * 0.3), h, 4 + int(d * 0.36), 4 + int(w * 0.62), h + max(2, h // 6), 4 + int(d * 0.7), "roca", 0.6)
    L.caja(4 + int(w * 0.6), 0, 2, 4 + w + 2, int(h * 0.36), 4 + int(d * 0.45), "roca", 0)
    L.caja(2, 0, 4 + int(d * 0.55), 4 + int(w * 0.36), int(h * 0.3), 4 + d + 2, "roca", 0.2)
    L.m[4:4 + int(w * 0.3), int(h * 0.36):int(h * 0.58), 4:4 + int(d * 0.3)] = AIRE  # esquina caída
    tonos_generales(L, r, h)
    for lado in ("frente", "izq", "der", "atras"):
        pinta_roca(Vista(L, lado), r, h, 0.8)
    pasto_arriba(L, r, 0.42)
    for lado in ("frente", "izq", "der", "atras"):
        escurre(Vista(L, lado), r, fuerza=0.8)
    V = Vista(L, "frente")
    copetes(L, r, V, 2)
    return L


# islas flotantes ───────────
def isla(sem, W, H, D, yp, fajas, flotan=4):
    """Roca que flota: meseta de pasto arriba (a la altura yp) y por debajo una punta de fajas que se van cerrando, con raíces colgando.
    fajas: (grosor, cuánto se cierra por lado). Regresa (L, G, r, caja de la meseta)."""
    r = np.random.default_rng(sem)
    m = 6
    nx, nz = W + 2 * m, D + 2 * m
    L = Lz(nx, H + 4, nz, (-nx / 2, 0, -nz / 2), semilla=sem)
    G = Lienzo(nx, H + 4, nz, (-nx / 2, 0, -nz / 2), semilla=sem)
    y, e = yp, 0
    for k, (g, cierra) in enumerate(fajas):
        e += cierra
        ez = int(e * D / W)
        x0, x1, z0, z1 = m + e, m + W - e, m + ez, m + D - ez
        j = lambda q=4: int(r.integers(-q, q + 1))
        y0 = max(0, y - g)
        L.caja(x0 + j(), y0, z0 + j(), x1 + j(), y, z1 + j(), "roca", float(r.choice([-0.7, 0, 0.6])))
        for _ in range(3 if k < len(fajas) - 1 else 0):  # bloques que sobresalen o cuelgan
            w, d = int(r.integers((x1 - x0) // 4, (x1 - x0) * 2 // 3)), int(r.integers((z1 - z0) // 4, (z1 - z0) * 2 // 3))
            xa, za = int(r.integers(x0 - 5, x1 - w + 6)), int(r.integers(z0 - 5, z1 - d + 6))
            L.caja(max(1, xa), max(0, y0 - int(r.integers(0, 10))), max(1, za), min(nx - 1, xa + w), y - int(r.integers(0, 4)), min(nz - 1, za + d), "roca", float(r.choice([-0.7, 0, 0.6])))
        y = y0
    L.m[:, yp:, :] = AIRE
    for sx in (0, 1):  # esquinas comidas en dos escalones: la planta deja de ser un cuadro
        for sz in (0, 1):
            a, b = int(W * r.uniform(0.1, 0.22)), int(D * r.uniform(0.1, 0.22))
            for (aa, bb) in ((a, b), (int(a * 1.9), int(b * 0.45)), (int(a * 0.45), int(b * 1.9))):
                L.m[(nx - m - aa if sx else 0):(nx if sx else m + aa), :, (nz - m - bb if sz else 0):(nz if sz else m + bb)] = AIRE
    for _ in range(flotan):  # piedras sueltas que flotan junto a la isla
        g = int(r.integers(9, 17))
        a = r.uniform(0, 6.28)
        x, z = int(nx / 2 + np.cos(a) * W * 0.36 - g / 2), int(nz / 2 + np.sin(a) * D * 0.36 - g / 2)
        y0 = int(r.integers(4, max(5, yp - 40)))
        L.caja(x, y0, z, x + g, y0 + g - 2, z + g, "roca", float(r.choice([-0.5, 0, 0.5])))
        L.caja(x + 2, y0 - 4, z + 2, x + g - 3, y0, z + g - 2, "roca", -0.5)
    return L, G, r, (m, m + W, m, m + D)


def acabar_isla(L, G, r, H, yp, raices_=5, lianas=6):
    tonos_generales(L, r, H)
    sel = L.m == NUM["roca"]
    for lado in ("frente", "izq", "der", "atras"):
        pinta_roca(Vista(L, lado), r, H)
    pasto_arriba(L, r, 0.24)
    for lado in ("frente", "izq", "der", "atras"):
        escurre(Vista(L, lado), r, (0, 1, 2, 3, 4, 6, 9, 12))
    # raíces y lianas que cuelgan de la panza
    sol = L.m > 0
    bajo = sol & ~correr(sol, 1, -1)
    xs, ys, zs = np.nonzero(bajo & (np.arange(L.m.shape[1])[None, :, None] > yp * 0.35))
    for k in range(raices_ + lianas):
        j = int(r.integers(len(xs)))
        x, y, z = int(xs[j]), int(ys[j]), int(zs[j])
        if k < raices_:
            l = int(r.integers(10, 34))
            L.m[x:x + 3, max(0, y - l):y, z:z + 3] = NUM["tronco"]
            L.t[x:x + 3, max(0, y - l):y, z:z + 3] = -0.5
            L.m[x:x + 2, max(0, y - l - 8):max(0, y - l), z:z + 2] = NUM["tronco"]
        else:
            tira(L, r, x, z, y, int(r.integers(16, 40)), (3, 6), (12, 20))
    pinta_corteza(L, r)
    pinta_hojas(L, r, luz=0.0)


def pilar(L, G, x, y, z, g, h, sem=1, signo=True):
    C = L.caja(x, y, z, x + g, y + h, z + g, "piedra", 0.3)
    hiladas(C, "frente", 9, (20, 30), sem), hiladas(C, "atras", 9, (20, 30), sem + 1), hiladas(C, "der", 9, (20, 30), sem + 2), hiladas(C, "izq", 9, (20, 30), sem + 3)
    if signo and h > 16:
        for lado in ("frente", "atras"):
            M = C.hoja(lado)
            marco(M, g // 2 - 3, 4, 6, 6, 2), rect(M, g // 2 - 1, 12, 2, 4)
            simbolo(C, G, lado, M)
    return C


def isla_a(sem=91):
    """Isla grande (70×60×60 studs ya agrandada) con un templo en ruinas y un árbol."""
    W, H, D, yp = 186, 160, 158, 84
    L, G, r, (x0, x1, z0, z1) = isla(sem, W, H, D, yp, [(14, 0), (14, 12), (16, 16), (18, 18), (22, 20)])
    cx, cz = (x0 + x1) // 2, (z0 + z1) // 2
    L.caja(cx - 14, 0, cz - 10, cx + 10, 14, cz + 12, "roca", -0.5)  # la punta
    L.caja(x0 + 16, yp, z0 + 60, x0 + 86, yp + 8, z1 - 14, "roca", 0.4)  # loma del árbol
    acabar_isla(L, G, r, H, yp)
    # templo: tarima de dos gradas, cuatro pilares (dos rotos), dintel y un muro con greca
    tx, tz = x0 + 100, z0 + 26
    C = L.caja(tx, yp, tz, tx + 70, yp + 5, tz + 62, "piedra", 0)
    hiladas(C, "frente", 5, (12, 22), 3), hiladas(C, "der", 5, (12, 22), 4), hiladas(C, "atras", 5, (12, 22), 5), hiladas(C, "izq", 5, (12, 22), 6)
    C = L.caja(tx + 8, yp + 5, tz + 8, tx + 62, yp + 10, tz + 54, "piedra", 0.4)
    hiladas(C, "arriba", 12, (12, 20), 7)
    yb = yp + 10
    pilar(L, G, tx + 12, yb, tz + 10, 9, 44, 1), pilar(L, G, tx + 49, yb, tz + 10, 9, 44, 2)
    pilar(L, G, tx + 12, yb, tz + 42, 9, 26, 3), pilar(L, G, tx + 49, yb, tz + 42, 9, 12, 4, False)
    C = L.caja(tx + 8, yb + 44, tz + 8, tx + 62, yb + 52, tz + 21, "piedra", 0.6)  # dintel
    for lado in ("frente", "atras"):
        hiladas(C, lado, 9, (16, 26), 8)
        M = C.hoja(lado)
        rombo(M, 27, 4, 4, 2)
        marco(M, 8, 1, 7, 6, 2), marco(M, 39, 1, 7, 6, 2)
        simbolo(C, G, lado, M)
    L.caja(tx + 20, yb + 52, tz + 10, tx + 46, yb + 57, tz + 19, "piedra", 0.2)
    C = L.caja(tx + 22, yb, tz + 44, tx + 49, yb + 22, tz + 50, "piedra", -0.3)  # muro del fondo
    for lado in ("frente", "atras"):
        hiladas(C, lado, 8, (10, 18), 9)
        simbolo(C, G, lado, espiral(C.hoja(lado), 7, 4, 13, 2))
    # árbol
    ax, az = x0 + 50, z0 + 96
    tronco(L, r, [(ax, az, 14, yp + 8, yp + 30), (ax + 2, az, 11, yp + 30, yp + 50)])
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        cj(L, ax + dx * 9, az + dz * 9, 8 if dx else 5, 8 if dz else 5, yp + 8, yp + 14, "tronco", -0.4)
    L.m[:, :yp, :][(L.m[:, :yp, :] == NUM["tronco"]) & False] = 0
    r2 = np.random.default_rng(sem + 1)
    racimo(L, r2, ax + 2, yp + 60, az, 30, 14, 28, lobulos=2)
    racimo(L, r2, ax - 22, yp + 46, az + 16, 18, 9, 16, lobulos=0)
    racimo(L, r2, ax + 26, yp + 48, az - 14, 16, 8, 16, lobulos=0)
    sel = np.zeros(L.m.shape, bool)
    sel[:, yp + 30:, :] = True
    h = (L.m == NUM["hoja"]) & sel
    L.t[h] = 0
    Lt = L.m.copy()
    L.m[(L.m == NUM["hoja"]) & ~sel] = 255  # que la pintura de copa no toque el pasto
    pinta_hojas(L, r2)
    L.m[L.m == 255] = NUM["hoja"]
    # musgo que cuelga del dintel
    V = Vista(L, "frente")
    cuelga(V, r2, tx + 10, tx + 30, yb + 44, 14)
    return L, G


def isla_b(sem=93):
    """Isla chica (36×34×34 studs) con un arco."""
    W, H, D, yp = 96, 90, 90, 48
    L, G, r, (x0, x1, z0, z1) = isla(sem, W, H, D, yp, [(10, 0), (12, 10), (14, 12), (12, 12)])
    acabar_isla(L, G, r, H, yp, 5, 3)
    cx, cz = (x0 + x1) // 2, (z0 + z1) // 2
    C = L.caja(cx - 26, yp, cz - 10, cx + 26, yp + 4, cz + 10, "piedra", 0)
    hiladas(C, "frente", 4, (10, 18), 2), hiladas(C, "atras", 4, (10, 18), 3)
    pilar(L, G, cx - 22, yp + 4, cz - 5, 10, 26, 1), pilar(L, G, cx + 12, yp + 4, cz - 5, 10, 18, 2, False)
    C = L.caja(cx - 26, yp + 30, cz - 7, cx + 2, yp + 38, cz + 7, "piedra", 0.5)
    for lado in ("frente", "atras"):
        hiladas(C, lado, 8, (14, 22), 5)
        M = C.hoja(lado)
        rombo(M, 14, 4, 4, 2)
        simbolo(C, G, lado, M)
    L.caja(cx + 6, yp + 4, cz + 12, cx + 30, yp + 11, cz + 22, "piedra", -0.4)  # el pedazo caído
    r2 = np.random.default_rng(sem + 1)
    L2 = L.m.copy()
    L.m[L.m == NUM["hoja"]] = 255
    racimo(L, r2, cx - 30, yp + 9, cz + 22, 12, 9, 10, lobulos=1)
    pinta_hojas(L, r2)
    L.m[L.m == 255] = NUM["hoja"]
    V = Vista(L, "frente")
    cuelga(V, r2, cx - 24, cx - 6, yp + 30, 12)
    return L, G


def hacer_riscos(carpeta="sal", solo=None):
    M = Modelo("Riscos")
    piezas = {
        "RiscoA": lambda: risco(11, 176, 62, ruinas_A),
        "RiscoB": lambda: risco(23, 160, 58, ruinas_B),
        "RiscoC": lambda: risco(37, 192, 64, ruinas_C),
        "RiscoCara": risco_cara,
        "RiscoAlto": risco_alto,
        "IslaA": isla_a,
        "IslaB": isla_b,
        "PenascoA": lambda: (roca_suelta(61, 32, 22, 26), None),
        "PenascoB": lambda: (roca_suelta(67, 21, 16, 18), None),
    }
    for n, f in piezas.items():
        if solo and n not in solo:
            continue
        L, G = f()
        M.pieza(n, "", (0, 0, 0), L)
        if G is not None and (G.m > 0).any():
            M.pieza(n, "", (0, 0, 0), G)
    return M.exportar(carpeta)


# ═════════════ PLANTAS ═════════════
def cj(L, cx, cz, w, d, y0, y1, mat="hoja", tono=0.0):
    """Caja por su centro en planta (cx, cz), ancho w (x) y fondo d (z)."""
    x0, z0 = int(round(cx - w / 2)), int(round(cz - d / 2))
    return L.caja(max(0, x0), max(0, int(y0)), max(0, z0), x0 + int(w), int(y1), z0 + int(d), mat, tono)


def pinta_hojas(L, r, mat="hoja", luz=1.0, k=2):
    """Hojitas de k×k en cuatro tonos; claro lo que mira al cielo y oscuro lo de abajo de cada racimo."""
    sel = L.m == NUM[mat]
    if not sel.any():
        return
    g = gordo(r, L.m.shape, k)
    g2 = ruido3(L.m.shape, 7, int(r.integers(1 << 30)))
    t = np.where(g > 0.8, 2.0, np.where(g > 0.52, 1.0, np.where(g < 0.2, -1.6, 0.0))) + (g2 - 0.5) * 1.6
    ny = L.m.shape[1]
    arr = np.zeros(L.m.shape, np.int16)  # cuántos cubitos de hoja hay encima sin hueco
    aba = np.zeros(L.m.shape, np.int16)
    for y in range(ny - 2, -1, -1):
        arr[:, y] = np.where(sel[:, y + 1], arr[:, y + 1] + 1, 0)
    for y in range(1, ny):
        aba[:, y] = np.where(sel[:, y - 1], aba[:, y - 1] + 1, 0)
    t += luz * (np.where(arr < 2, 1.6, np.where(arr < 5, 0.8, 0.0)) - np.where(aba < 2, 2.2, np.where(aba < 5, 1.2, np.where(aba < 9, 0.5, 0.0))))
    L.t[sel] += t[sel]


def pinta_corteza(L, r, mat="tronco"):
    """Vetas verticales y nudos."""
    sel = L.m == NUM[mat]
    nx, ny, nz = L.m.shape
    v = r.choice([-1.4, -0.6, 0, 0, 0.5, 1.0], (nx // 2 + 1, 1, nz // 2 + 1))
    v = np.repeat(np.repeat(v, 2, 0), 2, 2)[:nx, :, :nz]
    corte = ruido3(L.m.shape, (5, 22, 5), int(r.integers(1 << 30)))
    t = v * (corte > 0.3) + (ruido3(L.m.shape, (6, 9, 6), int(r.integers(1 << 30))) < 0.22) * -1.6
    L.t[sel] += np.broadcast_to(t, L.m.shape)[sel]


def racimo(L, r, cx, cy, cz, rx, ry, rz, mat="hoja", lobulos=2, paso=2):
    """Racimo de hojas en bloques: una masa ancha con las esquinas comidas, un copete encima, una panza debajo y lóbulos a los lados."""
    q = lambda v: int(round(v / paso)) * paso
    cx, cy, cz, rx, ry, rz = q(cx), q(cy), q(cz), q(rx), max(4, q(ry)), q(rz)
    h = max(2, q(ry * 0.5))
    C = cj(L, cx, cz, 2 * rx, 2 * rz, cy - h, cy + h, mat)
    x0, y0, z0, x1, y1, z1 = C.c
    ex, ez = max(2, q(rx * 0.4)), max(2, q(rz * 0.4))
    for sx, sz in ((0, 0), (1, 1), (0, 1), (1, 0)):  # esquinas comidas, cada una distinta
        if r.random() < 0.8:
            a, b = max(2, q(ex * r.uniform(0.5, 1.2))), max(2, q(ez * r.uniform(0.5, 1.2)))
            L.m[(x1 - a if sx else x0):(x1 if sx else x0 + a), y0:y1, (z1 - b if sz else z0):(z1 if sz else z0 + b)] = AIRE
    dx, dz = q(r.uniform(-0.25, 0.25) * rx), q(r.uniform(-0.25, 0.25) * rz)
    cj(L, cx + dx, cz + dz, q(1.25 * rx), q(1.25 * rz), cy + h, cy + ry, mat)
    cj(L, cx - dx, cz - dz, q(1.2 * rx), q(1.2 * rz), cy - ry, cy - h, mat)
    for k in range(lobulos):
        a = r.uniform(0, 2 * np.pi)
        ux, uz = np.cos(a), np.sin(a)
        m = max(abs(ux), abs(uz))
        ux, uz = ux / m, uz / m
        w, d = q(rx * r.uniform(0.8, 1.1)), q(rz * r.uniform(0.8, 1.1))
        yy = cy + q(r.uniform(-0.6, 0.3) * ry)
        hh = max(2, q(ry * r.uniform(0.3, 0.45)))
        cj(L, cx + q(ux * rx), cz + q(uz * rz), w, d, yy - hh, yy + hh, mat)


def tira(L, r, x, z, y, largo, gordura=(3, 6), tramo=(8, 14), mat="hoja"):
    """Liana que cuelga desde y hacia abajo: una ristra de racimos de bloque, gordos y medianos alternados, que se va corriendo de lado
    (cada racimo claro arriba y oscuro en la punta)."""
    yy, fin, k = y, max(1, y - largo), int(r.integers(2))
    while yy > fin:
        gordo_ = k % 2 == 0
        n = int(r.integers(*tramo))
        n = min(n if gordo_ else max(4, n * 2 // 3), yy - fin)
        resto = (yy - n - fin) / max(1, largo)
        w = int(r.integers(gordura[1] - 1, gordura[1] + 2)) if gordo_ else int(r.integers(gordura[0], gordura[0] + 2))
        d = max(3, w - int(r.integers(0, 3)))
        if resto < 0.12:
            w, d = max(2, w - 3), max(2, d - 3)
        x += int(r.integers(-1, 2)) * (2 if gordo_ else 1)
        x0, z0 = x - w // 2, z - d // 2
        q = np.s_[max(0, x0):x0 + w, max(0, yy - n):yy, max(0, z0):z0 + d]
        L.m[q] = NUM[mat]
        f = np.linspace(-2.0, 1.5, n)[None, -L.m[q].shape[1]:, None]
        L.t[q] = f - (0 if gordo_ else 0.8)
        yy -= n
        k += 1


def carta(L, eje, k, M, mat, T=None):
    """Lámina de un cubito de grueso que sólo enseña sus dos caras grandes. M[a, y]; eje 2: plano z = k; eje 0: plano x = k."""
    if L.veo is None:
        L.veo = np.full(L.m.shape, 63, np.uint8)
    a, y = np.nonzero(M)
    i = (a, y, np.full_like(a, k)) if eje == 2 else (np.full_like(a, k), y, a)
    nuevo = L.m[i] == 0
    L.m[i] = NUM[mat]
    L.t[i] = 0 if T is None else T[M]
    b = bits("frente", "atras") if eje == 2 else bits("der", "izq")
    L.veo[i] = np.where(nuevo, b, L.veo[i] | b)


def hojas_pasto(r, W, H, cuantas, alto=(0.5, 1.0), ancho=2):
    """Dibujo de una mata: hojas de `ancho` que salen del centro y se doblan hacia fuera en tramos pegados. Regresa (M, T) en [a, y]."""
    M = np.zeros((W, H), bool)
    T = np.zeros((W, H), np.float32)
    for i in range(cuantas):
        f = (i + 0.5) / cuantas * 2 - 1 + r.uniform(-0.1, 0.1)  # −1 … 1: a qué lado se abre
        s = 1 if f > 0 else -1
        a = int(round(W / 2 - ancho / 2 + f * W * 0.24))
        h = max(5, int(H * r.uniform(*alto) * (1 - 0.3 * abs(f))))
        tramos = 1 + (abs(f) > 0.2) + (abs(f) > 0.55)
        cortes = [h] if tramos == 1 else [int(h * 0.6), h] if tramos == 2 else [int(h * 0.45), int(h * 0.78), h]
        y = 0
        tono = float(r.choice([-0.8, 0, 0.7]))
        for t, y1 in enumerate(cortes):
            y0 = max(0, y - 2) if t else 0
            a0 = int(np.clip(a + s * t * ancho, 0, W - ancho))
            M[a0:a0 + ancho, y0:y1] = True
            T[a0:a0 + ancho, y0:y1] = tono - 1.8 + 4.2 * np.arange(y0, y1)[None, :] / H
            y = y1
    return M, T


def pasto(sem, W=26, H=16, hojas=(5, 4), alto=(0.6, 1.0), punta=None):
    L = Lz(W + 2, H + 2, W + 2, (-(W + 2) / 2, 0, -(W + 2) / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = (W + 2) // 2
    for eje, n, k in ((2, hojas[0], c), (0, hojas[1], c + 1)):
        M, T = hojas_pasto(r, W + 2, H, n, alto)
        if punta:  # espiguita clara en lo más alto
            a, y = np.nonzero(M)
            j = y.argmax()
            T[max(0, a[j] - 1):a[j] + 2, y[j] - 2:y[j] + 1] = 5
        carta(L, eje, k, M, "hoja", T + 1.2)
    return L


def flor(sem, mat, n=5, W=24, H=13, luz=None):
    """Mata baja con flores de bloque sobre tallos de lámina."""
    L = Lz(W + 4, H + 6, W + 4, (-(W + 4) / 2, 0, -(W + 4) / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = (W + 4) // 2
    M, T = hojas_pasto(r, W + 4, H * 3 // 4, 4, (0.6, 1.0))
    carta(L, 2, c, M, "hoja", T + 0.6)
    M, T = hojas_pasto(r, W + 4, H * 3 // 4, 3, (0.6, 1.0))
    carta(L, 0, c, M, "hoja", T + 0.6)
    ang = r.uniform(0, 6.28)
    for i in range(n):
        a = ang + i * 2 * np.pi / n + r.uniform(-0.3, 0.3)
        d = r.uniform(0.2, 0.4) * W if i else 0
        x, z = int(c + d * np.cos(a)), int(c + d * np.sin(a))
        h = int(H * r.uniform(0.55, 1.0)) if i else H
        g = int(r.choice([4, 5, 5, 6])) if i else 6
        L.m[x, 0:h, z] = NUM["hoja"]
        L.t[x, 0:h, z] = -1
        x0, z0 = x - g // 2, z - g // 2
        q = np.s_[x0:x0 + g, h:h + 2, z0:z0 + g]
        L.m[q] = NUM[mat]
        tt = np.full(L.m[q].shape, -1.0)
        tt[0, :, 0] = tt[-1, :, 0] = tt[0, :, -1] = tt[-1, :, -1] = 0.8  # puntas de pétalo claras
        if mat == "petaloC":
            tt += -2 if i % 2 else 1.5  # rosadas y blancas
        if g >= 4 and not luz:
            tt[1:-1, :, 1:-1] = -2.2 if mat != "petaloC" else (1.5 if i % 2 else -3.5)
        L.t[q] = tt
        if luz and g >= 4:
            L.m[x0 + 1:x0 + g - 1, h + 2, z0 + 1:z0 + g - 1] = NUM[luz]
    L.esconder("abajo", L.m > 0)
    return L


def trebol(sem, W=40):
    """Tapete bajo: sólo se dibuja su cara de arriba (dos pisos de hojas redonditas)."""
    L = Lz(W + 2, 4, W + 2, (-(W + 2) / 2, 0, -(W + 2) / 2), semilla=sem)
    r = np.random.default_rng(sem)
    L.veo = np.full(L.m.shape, bits("arriba"), np.uint8)
    c = (W + 2) / 2
    for piso, cuantas, radio in ((0, 15, 0.46), (1, 7, 0.32)):
        for i in range(cuantas):
            a, d = r.uniform(0, 6.28), r.uniform(0, 1) ** 0.6 * W * radio
            g = int(r.choice([6, 8, 8, 10])) if piso == 0 else int(r.choice([4, 6]))
            x, z = int((c + d * np.cos(a) - g / 2) // 2 * 2), int((c + d * np.sin(a) - g / 2) // 2 * 2)
            x, z = int(np.clip(x, 0, W + 2 - g)), int(np.clip(z, 0, W + 2 - g))
            y = piso
            L.m[x:x + g, y, z + 2:z + g - 2] = NUM["hoja"]
            L.m[x + 2:x + g - 2, y, z:z + g] = NUM["hoja"]
            L.t[x:x + g, y, z:z + g] = r.choice([-1, 0, 0.6]) + piso * 1.5
            L.t[x + g // 2 - 1:x + g // 2 + 1, y, z:z + g] -= 1.2  # la cruz del trébol
            L.t[x:x + g, y, z + g // 2 - 1:z + g // 2 + 1] -= 1.2
    g = gordo(r, L.m.shape, 2)
    L.t += np.where(g > 0.85, 1.2, 0)
    blancas = (gordo(r, L.m.shape, 2) > 0.972) & (L.m > 0)
    L.m[blancas], L.t[blancas] = NUM["petaloC"], 1
    return L


def mata(sem, W, H, D, flores=None, racimos=5):
    """Arbusto de racimos en bloque."""
    L = Lz(W + 8, H + 4, D + 8, (-(W + 8) / 2, 0, -(D + 8) / 2), semilla=sem)
    L.sin_piso()
    r = np.random.default_rng(sem)
    cx, cz = (W + 8) / 2, (D + 8) / 2
    racimo(L, r, cx + 1, H * 0.56, cz, W * 0.27, H * 0.42, D * 0.27, lobulos=1)
    for i in range(racimos):
        a = i * 2 * np.pi / racimos + r.uniform(-0.3, 0.3)
        h = H * r.uniform(0.2, 0.34)
        f = r.uniform(0.15, 0.22)
        racimo(L, r, cx + np.cos(a) * W * (0.47 - f), h, cz + np.sin(a) * D * (0.47 - f), W * f, h, D * f, lobulos=0)
    for x0, x1, z0, z1 in ((0, 4, 0, D + 8), (W + 4, W + 8, 0, D + 8), (0, W + 8, 0, 4), (0, W + 8, D + 4, D + 8)):
        L.m[x0:x1, :, z0:z1] = AIRE
    pinta_hojas(L, r)
    if flores:
        sol = L.m > 0
        piel = sol & ~(correr(sol, 1, 1) & correr(sol, 0, 1) & correr(sol, 0, -1) & correr(sol, 2, 1) & correr(sol, 2, -1))
        g = gordo(r, L.m.shape, 3)
        y = np.arange(L.m.shape[1])[None, :, None]
        f = piel & (g > 0.93) & (y > H * 0.3)
        L.m[f] = NUM[flores]
        L.t[f] = r.choice([-1, 0.5, 1.5], int(f.sum()))
        for _ in range(4):  # unas flores en bloque
            a = r.uniform(0, 6.28)
            x, z = int(cx + np.cos(a) * W * 0.25), int(cz + np.sin(a) * D * 0.25)
            col = np.nonzero(L.m[x, :, z])[0]
            if len(col):
                L.m[x - 1:x + 2, col.max() + 1:col.max() + 3, z - 1:z + 2] = NUM[flores]
                L.t[x - 1:x + 2, col.max() + 1:col.max() + 3, z - 1:z + 2] = 1
    return L


def helecho(sem=5, W=56, H=32):
    """Hojas grandes en arco que caen: cuatro largas en cruz y cuatro cortas en diagonal."""
    n = W + 4
    L = Lz(n, H + 2, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = n // 2
    A = np.zeros((n, H + 2, n), np.uint8)
    T = np.zeros((n, H + 2, n), np.float32)
    # una hoja hacia +x, en tramos: (desde, hasta, y0, y1, medio ancho)
    larga = [(1, 9, 2, 11, 3), (7, 17, 8, 13, 5), (15, 25, 6, 11, 5), (23, 29, 0, 8, 3)]
    for giro in range(4):
        f = r.uniform(0.85, 1.0)
        for (a, b, y0, y1, w) in larga:
            y0, y1 = int(y0 * f * H / 13), int(y1 * f * H / 13)
            a, b = int(a * W / 56), int(b * W / 56)
            box = np.zeros_like(A, bool)
            box[c + a:c + b, y0:y1, c - w:c + w] = True
            box = np.rot90(box, giro, (0, 2))
            A[box] = 1
        xs = np.arange(n)[:, None, None] - c
        zs = np.arange(n)[None, None, :] - c
        raya = ((xs // 2) % 2 * 1.6 - 0.8) * (np.abs(zs) > 0) + (np.abs(zs) < 1) * 2.0 - (np.abs(zs) >= 3) * 0.6
        raya = np.broadcast_to(raya, A.shape)
        T = np.where(np.rot90(np.ones_like(A, bool), giro, (0, 2)), T, T)
    # cortas en diagonal: escalera de cubos
    for sx, sz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        for k, (d, y0, y1, g) in enumerate(((2, 8, 18, 7), (8, 2, 12, 5))):
            x0, z0 = c + sx * d - (g if sx < 0 else 0), c + sz * d - (g if sz < 0 else 0)
            A[x0:x0 + g, y0:y1, z0:z0 + g] = 1
    A[c - 3:c + 3, 0:8, c - 3:c + 3] = 1
    L.m[A > 0] = NUM["hoja"]
    # hojuelas pintadas: rayas a lo ancho de cada hoja y nervio claro
    xs = np.abs(np.arange(n)[:, None, None] - c)
    zs = np.abs(np.arange(n)[None, None, :] - c)
    lejos, cerca = np.maximum(xs, zs), np.minimum(xs, zs)
    y = np.arange(H + 2)[None, :, None]
    t = (lejos // 2 % 2) * 1.6 - 0.6 + (cerca < 1) * 1.8 - (lejos < 6) * 1.5 + (lejos - 14) / 14.0
    L.t[...] = np.broadcast_to(t, A.shape)
    L.esconder("abajo", L.m > 0)
    return L


def hongo(sem=7):
    """Racimo de hongos de sombrero azul con laminillas y motas de luz."""
    n = 28
    L = Lz(n, 26, n, (-n / 2, 0, -n / 2), semilla=sem)
    G = Lienzo(n, 26, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    L.veo = np.full(L.m.shape, 63, np.uint8)
    for (x, z, h, g) in ((10, 15, 15, 12), (20, 10, 9, 8), (8, 6, 6, 6), (21, 20, 5, 6)):
        cj(L, x, z, 3 if g > 6 else 2, 3 if g > 6 else 2, 0, h, "tallo", 0)
        L.t[:, :h // 2, :] -= 0.0
        cj(L, x, z, g - 4, g - 4, h - 1, h, "turquesa")  # laminillas que alumbran
        C = cj(L, x, z, g, g, h, h + 2, "sombrero", -0.5)
        C2 = cj(L, x, z, g - 4, g - 4, h + 2, h + (4 if g > 6 else 3), "sombrero", 1.2)
        if g > 6:
            M = C.hoja("arriba")
            rect(M, 1, 1, 2, 2), rect(M, g - 3, g - 4, 2, 2)
            if g > 8:
                rect(M, 1, g - 3, 2, 2)
                M2 = C2.hoja("arriba")
                rect(M2, 2, 3, 2, 2)
                simbolo(C2, G, "arriba", M2)
            simbolo(C, G, "arriba", M)
    # un tapete de musgo debajo
    for (x, z, g) in ((14, 14, 16), (20, 8, 8), (8, 20, 8)):
        q = np.s_[x - g // 2:x + g // 2, 0, z - g // 2:z + g // 2]
        nuevo = L.m[q] == 0
        L.m[q] = np.where(nuevo, NUM["hoja"], L.m[q])
        L.t[q] = np.where(nuevo, r.choice([-1, 0, 1], L.m[q].shape), L.t[q])
        L.veo[q] = np.where(nuevo, bits("arriba"), L.veo[q])
    L.esconder("abajo", L.m > 0)
    return L, G


def musgo_tronco(L, r, umbral=0.45, mat="tronco"):
    """Musgo pintado en lo que mira al cielo de un tronco o raíz."""
    sol = L.m > 0
    top = (L.m == NUM[mat]) & ~correr(sol, 1, 1)
    a = ruido3(L.m.shape, (8, 300, 8), int(r.integers(1 << 30)))
    g = gordo(r, L.m.shape, 2)
    v = top & (a > umbral)
    L.m[v] = NUM["hoja"]
    L.t[v] = np.where(g > 0.75, 2, np.where(g < 0.25, -1, 0.5))[v]


def tocon(sem=9):
    """Tronco cortado con raíces, anillos pintados, musgo y un retoño."""
    n = 44
    L = Lz(n, 30, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = n // 2
    cj(L, c, c, 20, 14, 0, 14, "tronco"), cj(L, c, c, 14, 20, 0, 14, "tronco"), cj(L, c, c, 17, 17, 0, 14, "tronco")
    cj(L, c - 5, c + 3, 6, 8, 14, 19, "tronco", 0.5)  # astilla que quedó parada
    cj(L, c - 6, c + 4, 3, 4, 19, 23, "tronco", 0.8)
    for (dx, dz) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        l = int(r.integers(7, 12))
        cj(L, c + dx * (10 + l / 2 - 1), c + dz * (10 + l / 2 - 1), l if dx else 6, 6 if dx else l, 0, int(r.integers(5, 8)), "tronco", -0.3)
        cj(L, c + dx * (10 + l + 1), c + dz * (10 + l + 1), 5 if dx else 4, 4 if dx else 5, 0, 3, "tronco", -0.6)
    pinta_corteza(L, r)
    # anillos del corte
    xs = np.arange(n)[:, None] - c + 0.5
    zs = np.arange(n)[None, :] - c + 0.5
    d = np.maximum(np.abs(xs), np.abs(zs))
    top = (L.m[:, 13, :] == NUM["tronco"]) & (L.m[:, 14, :] == 0)
    L.t[:, 13, :] = np.where(top, np.where(d.astype(int) % 3 == 0, 1.0, 3.2) - (d > 8) * 2.5, L.t[:, 13, :])
    V = Vista(L, "arriba")
    musgo_tronco(L, r, 0.5)
    for lado in ("frente", "izq", "der", "atras"):
        escurre(Vista(L, lado), r, (0, 1, 2, 3, 5))
    # retoño
    L.m[c + 6, 14:21, c - 4] = NUM["hoja"]
    cj(L, c + 6, c - 4, 4, 4, 20, 23, "hoja", 1.5)
    cj(L, c + 8, c - 4, 3, 3, 16, 18, "hoja", 0.5)
    L.sin_piso()
    return L


def raiz(sem=13):
    """Raíz gruesa que sale del suelo, hace un arco y vuelve a entrar (12×5×3 studs)."""
    W, H, D = 96, 40, 24
    L = Lz(W + 4, H + 4, D + 8, (-(W + 4) / 2, 0, -(D + 8) / 2), semilla=sem)
    r = np.random.default_rng(sem)
    cz = (D + 8) // 2
    tramos = [(0, 14, 0, 13, 12), (9, 26, 9, 23, 12), (21, 42, 19, 32, 10), (37, 62, 27, 38, 10), (57, 76, 20, 32, 10), (71, 88, 9, 24, 8), (83, 96, 0, 13, 8)]
    for k, (x0, x1, y0, y1, g) in enumerate(tramos):
        dz = (0, 0, 1, 2, 2, 1, 0)[k]
        L.caja(2 + x0, y0, cz - g // 2 + dz, 2 + x1, y1, cz + g // 2 + dz, "tronco", 0)
    # una raíz hija que baja por delante y raicillas colgando
    L.caja(40, 14, cz - 9, 46, 28, cz - 4, "tronco", -0.4), L.caja(38, 0, cz - 12, 44, 16, cz - 7, "tronco", -0.6)
    L.caja(60, 12, cz + 6, 63, 22, cz + 9, "tronco", -1), L.caja(28, 8, cz - 1, 30, 20, cz + 1, "tronco", -1)
    # corteza a lo largo: vetas que siguen la raíz
    sel = L.m == NUM["tronco"]
    g = gordo(r, (L.m.shape[0], L.m.shape[1] // 2 + 1, L.m.shape[2] // 2 + 1), 1)
    g = np.repeat(np.repeat(g, 2, 1), 2, 2)[:, :L.m.shape[1], :L.m.shape[2]]
    gl = ruido3(L.m.shape, (14, 3, 3), sem)
    L.t[sel] += np.where(gl > 0.62, 1.0, np.where(gl < 0.36, -1.4, 0))[sel]
    musgo_tronco(L, r, 0.4)
    for lado in ("frente", "atras"):
        escurre(Vista(L, lado), r, (0, 1, 2, 3, 5, 7))
    L.sin_piso()
    return L


def liana(sem, tiras, ancho, largo, fondo=10, cortina=False):
    """Lianas que cuelgan: el origen es el punto de donde cuelgan (arriba, al centro)."""
    L = Lz(ancho + 6, largo + 2, fondo + 4, (-(ancho + 6) / 2, -(largo + 2), -(fondo + 4) / 2), semilla=sem)
    r = np.random.default_rng(sem)
    y = largo + 2
    for (fx, fz, fl, gordura, tramo) in tiras:
        tira(L, r, int(3 + fx * ancho), int(2 + fz * fondo), y, int(largo * fl), gordura, tramo)
    if cortina:  # lo que se monta sobre el dintel
        L.caja(3, y - 5, 2, 3 + ancho, y, 2 + fondo, "hoja", 1.2)
        L.caja(3 + ancho // 5, y - 9, 1, 3 + ancho * 3 // 5, y - 4, 1 + fondo, "hoja", 0.3)
    g = gordo(r, L.m.shape, 2)
    L.t += np.where(g > 0.8, 1.4, np.where(g < 0.22, -1.3, 0))
    return L


def hiedra(sem=17, W=72, H=88):
    """Hiedra que trepa por un muro: su espalda está en z = 0 y mira a −Z. Casi toda es una calca (sólo cara de frente) con racimos en bloque."""
    nz = 5
    L = Lz(W + 2, H + 2, nz, (-(W + 2) / 2, 0, -nz), semilla=sem)
    r = np.random.default_rng(sem)
    L.veo = np.full(L.m.shape, 63, np.uint8)
    k = 4  # gordura de la calca
    gw, gh = (W + 2) // k, (H + 2) // k
    M = np.zeros((gw, gh), bool)
    for brote in range(9):  # guías que suben y se abren
        a, y = gw * (0.1 + 0.8 * (brote + r.uniform(0, 0.8)) / 9), 0
        alto = gh * r.uniform(0.5, 1.0) * (1 - 0.55 * abs(brote - 4) / 4.5)
        while y < alto:
            g = 3 if y < alto * 0.35 else 2 if y < alto * 0.75 else 1
            M[int(np.clip(a, 0, gw - g)):int(np.clip(a, 0, gw - g)) + g, y:y + 2] = True
            y += 1
            if r.random() < 0.45:
                a += r.choice([-1, 1])
            if r.random() < 0.24 and y > 2:  # racimo a un lado
                s = int(r.choice([-1, 1]))
                aa = int(np.clip(a + s * 2, 0, gw - 3))
                M[aa:aa + 3, y:y + 2] = True
    M[:, 0] |= np.repeat(r.random(gw // 2 + 1) < 0.8, 2)[:gw]
    Mf = np.kron(M, np.ones((k, k), bool))[:W + 2, :H + 2]
    Mf = np.pad(Mf, ((0, W + 2 - Mf.shape[0]), (0, H + 2 - Mf.shape[1])))
    a, y = np.nonzero(Mf)
    L.m[a, y, nz - 1] = NUM["hoja"]
    L.veo[a, y, nz - 1] = bits("frente")
    # racimos en bloque encima
    aa, yy = np.nonzero(M)
    for j in r.permutation(len(aa))[:16]:
        x0, y0 = int(aa[j]) * k, int(yy[j]) * k
        g = int(r.choice([4, 6, 8]))
        L.m[x0:x0 + g, y0:y0 + g - 2, nz - 3:nz - 1] = NUM["hoja"]
        L.t[x0:x0 + g, y0:y0 + g - 2, nz - 3:nz - 1] = 1.2
        L.veo[x0:x0 + g, y0:y0 + g - 2, nz - 3:nz - 1] = 63 - bits("atras")
    # hojas pintadas: cada cuadro de 4 es una hoja con su orilla oscura y su nervio
    g = gordo(r, L.m.shape, k)
    xs, ys = np.arange(W + 2)[:, None, None] % k, np.arange(H + 2)[None, :, None] % k
    t = np.where(g > 0.7, 1.4, np.where(g < 0.3, -1.2, 0)) - ((xs == 0) | (ys == 0)) * 1.3 + ((xs == 2) & (ys >= 2)) * 0.8
    g2 = gordo(r, L.m.shape, 2)
    L.t += np.broadcast_to(t, L.m.shape) + (g2 > 0.8) * 0.8 + (np.arange(H + 2)[None, :, None] / H - 0.5) * 1.5
    return L


# árboles ───────────
def tronco(L, r, tramos, mat="tronco", canto=14):
    """tramos: (cx, cz, ancho, y0, y1). Con los cantos matados."""
    for cx, cz, g, y0, y1 in tramos:
        C = cj(L, cx, cz, g, g, y0, y1, mat)
        if g >= canto:
            L.bisel(C.c, 2, "y")


def raices(L, r, cx, cz, g, largo=(14, 26), alto=(10, 18), mat="tronco", cuantas=4):
    """Contrafuertes: raíces en escalón que bajan del tronco al piso."""
    for k, (dx, dz) in enumerate(((1, 0), (0, 1), (-1, 0), (0, -1), (1, 1), (-1, -1))[:cuantas]):
        l, h = int(r.integers(*largo)), int(r.integers(*alto))
        w = int(r.integers(5, 8))
        if dx and dz:
            for j in range(3):
                q = g / 2 - 2 + j * 5
                cj(L, cx + dx * q, cz + dz * q, 6, 6, 0, max(2, h - j * (h // 3)), mat, -0.3)
            continue
        m = l // 2
        cj(L, cx + dx * (g / 2 + m / 2 - 2), cz + dz * (g / 2 + m / 2 - 2), m + 2 if dx else w, w if dx else m + 2, 0, h, mat, -0.2)
        cj(L, cx + dx * (g / 2 + m + (l - m) / 2 - 2), cz + dz * (g / 2 + m + (l - m) / 2 - 2), (l - m) if dx else w - 2, w - 2 if dx else (l - m), 0, h // 2, mat, -0.5)


def rama(L, r, x, y, z, dx, dz, pasos, g=8, sube=10, corre=10, mat="tronco"):
    """Rama en escalera desde (x, y, z) hacia (dx, dz): tramos acostados unidos por codos; regresa la punta."""
    for k in range(pasos):
        gg = max(4, g - 2 * k)
        cj(L, x + dx * corre / 2, z + dz * corre / 2, corre + gg if dx else gg, corre + gg if dz else gg, y, y + gg, mat, -0.3)
        x, z = x + dx * corre, z + dz * corre
        if sube > gg - 2 and k < pasos - 1:
            cj(L, x, z, gg, gg, y, y + sube + 2, mat, -0.3)  # codo
        if k < pasos - 1:
            y += sube
    return x, y, z


def acabar_arbol(L, r, musgo=0.6):
    pinta_corteza(L, r)
    pinta_hojas(L, r)
    # musgo pintado en lo alto de raíces y ramas
    sol = L.m > 0
    top = (L.m == NUM["tronco"]) & ~correr(sol, 1, 1)
    a = ruido3(L.m.shape, (7, 300, 7), int(r.integers(1 << 30)))
    v = top & (a > musgo)
    L.m[v] = NUM["hoja"]
    L.t[v] = r.choice([-1, 0, 1, 2], int(v.sum()))
    L.sin_piso()


def arbol_a(sem=71):
    """Selva: tronco grueso con contrafuertes, copa ancha y plana de siete racimos con huecos. 24 studs de alto, copa de 22."""
    n, H = 184, 196
    L = Lz(n, H, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = n // 2
    tronco(L, r, [(c, c, 22, 0, 26), (c + 1, c, 18, 26, 70), (c + 3, c + 1, 16, 70, 112), (c + 4, c + 2, 14, 112, 140)])
    raices(L, r, c, c, 22, (16, 28), (12, 22), cuantas=6)
    copa = []
    for k in range(6):
        a = k * np.pi / 3 + r.uniform(-0.25, 0.25) + 0.3
        d = r.uniform(50, 58)
        copa.append((c + 4 + d * np.cos(a), r.uniform(130, 148), c + d * np.sin(a), r.uniform(24, 31), r.uniform(13, 18), r.uniform(22, 28)))
    for (x, y, z, rx, ry, rz) in copa:  # ramas hacia cada racimo
        dx, dz = x - (c + 4), z - c
        if abs(dx) > abs(dz) * 1.6:
            rama(L, r, c + 4, 104, c + 2, int(np.sign(dx)), 0, 3, 10, 9, 12)
        elif abs(dz) > abs(dx) * 1.6:
            rama(L, r, c + 4, 100, c + 2, 0, int(np.sign(dz)), 3, 10, 9, 12)
        else:
            rama(L, r, c + 4, 108, c + 2, int(np.sign(dx)), int(np.sign(dz)), 3, 8, 8, 9)
    racimo(L, r, c + 4, 164, c + 2, 38, 22, 36, lobulos=3)
    for (x, y, z, rx, ry, rz) in copa:
        racimo(L, r, x, y, z, rx, ry, rz, lobulos=1)
    for k in (0, 3, 5):  # lianas que cuelgan de la copa
        x, y, z, rx, ry, rz = copa[k]
        tira(L, r, int(x + r.uniform(-0.5, 0.5) * rx), int(z + r.uniform(-0.5, 0.5) * rz), int(y - ry * 0.4), int(r.integers(26, 54)), (3, 5), (12, 20))
    acabar_arbol(L, r)
    return L


def arbol_b(sem=73):
    """Alto y delgado, con tres pisos de copa y lianas largas. 30 studs de alto, copa de 14."""
    n, H = 120, 244
    L = Lz(n, H, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = n // 2
    tronco(L, r, [(c, c, 16, 0, 30), (c - 1, c, 13, 30, 90), (c + 1, c + 1, 12, 90, 150), (c + 3, c, 10, 150, 200), (c + 4, c - 1, 8, 200, 222)])
    raices(L, r, c, c, 16, (10, 18), (8, 16), cuantas=4)
    pisos = [(c - 26, 166, c + 6, 24, 13, 22), (c + 30, 176, c - 10, 22, 12, 22), (c + 6, 170, c + 30, 20, 11, 20), (c + 2, 186, c - 30, 20, 11, 18),
             (c - 8, 204, c - 4, 26, 13, 24), (c + 12, 224, c + 2, 22, 13, 22)]
    rama(L, r, c + 3, 150, c, -1, 0, 2, 8, 6, 12), rama(L, r, c + 3, 158, c, 1, 0, 2, 8, 7, 12)
    rama(L, r, c + 3, 154, c, 0, 1, 2, 8, 6, 12), rama(L, r, c + 3, 168, c, 0, -1, 2, 8, 6, 12)
    for (x, y, z, rx, ry, rz) in pisos:
        racimo(L, r, x, y, z, rx, ry, rz, lobulos=1)
    for (x, z, y, l) in ((c - 40, c + 8, 160, 86), (c + 44, c - 12, 170, 64), (c + 8, c + 44, 164, 100), (c - 20, c - 14, 196, 50), (c + 2, c - 44, 180, 40)):
        tira(L, r, x, z, y, l, (3, 5), (14, 24))
    acabar_arbol(L, r)
    # una liana pintada que sube enroscada por el tronco
    for lado in ("frente", "der", "atras", "izq"):
        V = Vista(L, lado)
        aa = np.arange(V.n[0])
        for y in range(34, 150):
            a = int(c - 8 + ((y // 2 + {"frente": 0, "der": 8, "atras": 16, "izq": 24}[lado]) % 32) * 0.6)
            M = np.zeros(V.n, bool)
            M[a:a + 2, y] = True
            V.mat(M, "hoja", float(((y // 3) % 3) - 1), sobre=("tronco",))
    return L


def arbol_c(sem=77):
    """Chico y torcido. 14 studs de alto."""
    n, H = 104, 116
    L = Lz(n, H, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = n // 2
    tronco(L, r, [(c - 8, c, 14, 0, 22), (c - 3, c + 1, 12, 16, 40), (c + 6, c + 2, 11, 34, 54), (c + 2, c - 2, 10, 50, 70), (c - 6, c - 3, 8, 64, 84)])
    raices(L, r, c - 8, c, 14, (8, 16), (6, 12), cuantas=4)
    rama(L, r, c + 8, 44, c + 2, 1, 0, 2, 8, 8, 10)
    rama(L, r, c + 2, 60, c, 0, 1, 2, 6, 7, 9)
    for (x, y, z, rx, ry, rz) in ((c - 14, 92, c - 8, 26, 14, 24), (c + 28, 70, c + 4, 20, 11, 18), (c + 6, 80, c + 26, 18, 10, 16), (c - 28, 74, c + 10, 16, 9, 16), (c + 12, 98, c - 16, 18, 10, 18)):
        racimo(L, r, x, y, z, rx, ry, rz, lobulos=1)
    tira(L, r, c + 34, c + 6, 64, 30, (3, 5), (10, 16)), tira(L, r, c - 34, c + 12, 68, 22, (3, 5), (10, 16))
    acabar_arbol(L, r)
    return L


def arbol_seco(sem=79):
    """Quemado: carbón con brasas en las grietas. 20 studs de alto."""
    n, H = 112, 164
    L = Lz(n, H, n, (-n / 2, 0, -n / 2), semilla=sem)
    G = Lienzo(n, H, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = n // 2
    M = "carbon"
    tr = [(c, c, 18, 0, 24), (c + 1, c, 15, 24, 60), (c - 1, c + 1, 13, 60, 96), (c - 3, c + 1, 10, 96, 124), (c - 4, c, 7, 124, 146)]
    tronco(L, r, tr, M, 16)
    L.m[c - 6:c - 1, 146:158, c - 2:c + 2] = NUM[M]
    raices(L, r, c, c, 18, (10, 18), (7, 13), M, 3)
    for (y, dx, dz, pasos, g, sube, corre) in ((70, 1, 0, 2, 10, 14, 14), (90, -1, 0, 2, 9, 14, 12), (58, 0, -1, 1, 8, 10, 12)):
        x, yy, z = rama(L, r, c, y, c, dx, dz, pasos, g, sube, corre, M)
        L.m[int(x) - 2:int(x) + 2, int(yy) - 2:int(yy) + int(r.integers(8, 18)), int(z) - 2:int(z) + 2] = NUM[M]  # punta seca hacia arriba
    pinta_corteza(L, r, M)
    # ceniza clara en lo que mira al cielo
    sol = L.m > 0
    top = sol & ~correr(sol, 1, 1)
    L.t[top] += 2.2
    # brasas: grietas que suben por el tronco y las ramas
    for lado in ("frente", "der", "atras", "izq"):
        V = Vista(L, lado)
        Mb, Mc = np.zeros(V.n, bool), np.zeros(V.n, bool)
        for _ in range(5):
            a, y = float(r.integers(c - 7, c + 7)), int(r.integers(4, 110))
            for j in range(int(r.integers(12, 34))):
                if 0 <= int(a) < V.n[0] and y + j < V.n[1]:
                    (Mc if j % 7 == 3 else Mb)[int(a), y + j] = True
                a += r.integers(-1, 2) * 0.6
        for Mx, mm in ((Mb, "brasa"), (Mc, "brasaClara")):
            i = V.idx(Mx)
            G.m[i] = NUM[mm]
            if G.cara is None:
                G.cara, G.alza = np.full(G.m.shape, -1, np.int8), 0.16
            G.cara[i] = IDX[lado]
        D = Mb | Mc
        D2 = D.copy()
        D2[1:] |= D[:-1]
        D2[:-1] |= D[1:]
        V.tono(D2 & ~D, -1.5)
    L.sin_piso()
    return L, G


def palmera(sem=83):
    """Tronco curvo de anillos y penacho de hojas en arco. 18 studs de alto."""
    n, H = 124, 150
    L = Lz(n, H, n, (-n / 2, 0, -n / 2), semilla=sem)
    r = np.random.default_rng(sem)
    c = n // 2
    x = c - 10
    y = 0
    for k, (dx, h, g) in enumerate(((0, 22, 10), (3, 22, 9), (4, 22, 9), (3, 22, 8), (1, 20, 8), (-1, 18, 7))):
        x += dx
        cj(L, x, c, g, g, y, y + h, "tronco", 0)
        y += h
    top = y  # 126
    sel = L.m == NUM["tronco"]
    yy = np.arange(H)[None, :, None]
    L.t[sel] += np.broadcast_to(np.where(yy % 6 == 0, -2.2, np.where(yy % 6 == 1, 1.2, 0)), L.m.shape)[sel]
    cj(L, x, c, 12, 12, top - 2, top + 4, "hoja", -1.5)
    for (dx, dz) in ((3, 2), (-3, 1), (0, -4)):
        cj(L, x + dx * 1.5, c + dz * 1.5, 5, 5, top - 7, top - 2, "coco", 0)
    # hojas: escalera que sube, se abre y cae
    A = L.m.copy()
    hoja_ = [(4, 18, 4, 10, 5), (15, 32, 8, 13, 5), (29, 44, 2, 9, 4), (41, 52, -12, 3, 3)]
    for giro, f in ((0, 1.0), (1, 0.92), (2, 1.0), (3, 0.9)):
        box = np.zeros(L.m.shape, bool)
        for (a, b, y0, y1, w) in hoja_:
            a, b = int(a * f), int(b * f)
            box[c + a:c + b, top + y0:top + y1, c - w:c + w] = True
        box = np.rot90(box, giro, (0, 2))
        box = np.roll(box, x - c, 0)
        L.m[box & (L.m == 0)] = NUM["hoja"]
    for sx, sz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):  # diagonales, más cortas y altas
        for (d, y0, y1, g) in ((3, 5, 12, 8), (10, 9, 16, 8), (17, -2, 11, 6)):
            x0, z0 = x + sx * d - (g if sx < 0 else 0), c + sz * d - (g if sz < 0 else 0)
            q = np.s_[x0:x0 + g, top + y0:top + y1, z0:z0 + g]
            L.m[q] = np.where(L.m[q] == 0, NUM["hoja"], L.m[q])
    xs = np.abs(np.arange(n)[:, None, None] - x)
    zs = np.abs(np.arange(n)[None, None, :] - c)
    lejos, cerca = np.maximum(xs, zs), np.minimum(xs, zs)
    hoja = L.m == NUM["hoja"]
    t = (lejos // 2 % 2) * 1.8 - 0.9 + ((cerca < 1) | (np.abs(xs - zs) < 1)) * 1.4 + (yy - top - 4) / 10.0
    L.t[hoja] = np.broadcast_to(t, L.m.shape)[hoja]
    L.sin_piso()
    return L


def hacer_plantas(carpeta="sal", solo=None):
    M = Modelo("Plantas")
    T, T2 = (4, 7), (4, 8)
    piezas = {
        "PastoA": lambda: (pasto(101, 30, 17, (6, 5)), None),
        "PastoB": lambda: (pasto(103, 26, 21, (5, 4), (0.7, 1.0), punta=True), None),
        "PastoC": lambda: (pasto(107, 34, 13, (7, 6), (0.7, 1.0)), None),
        "FlorA": lambda: (flor(111, "petalo", 5), None),
        "FlorB": lambda: (flor(113, "petaloB", 3, luz="turquesa"), None),
        "FlorC": lambda: (flor(117, "petaloC", 5), None),
        "Trebol": lambda: (trebol(119), None),
        "MataA": lambda: (mata(121, 40, 28, 40, racimos=4), None),
        "MataB": lambda: (mata(123, 64, 40, 56, "petalo", 6), None),
        "Helecho": lambda: (helecho(), None),
        "Hongo": hongo,
        "Tocon": lambda: (tocon(), None),
        "Raiz": lambda: (raiz(), None),
        "LianaA": lambda: (liana(131, [(0.5, 0.5, 1.0, T, (12, 18)), (0.16, 0.3, 0.7, T, (12, 18)), (0.84, 0.7, 0.48, T, (12, 16)), (0.6, 0.15, 0.3, T, (10, 14))], 24, 96), None),
        "LianaB": lambda: (liana(133, [(0.5, 0.5, 1.0, T2, (20, 30)), (0.14, 0.4, 0.78, T2, (20, 30)), (0.86, 0.6, 0.58, T2, (18, 28)), (0.32, 0.8, 0.36, T, (16, 24))], 40, 160, 14), None),
        "LianaC": lambda: (liana(137, [(0.06, 0.5, 0.9, T, (16, 24)), (0.25, 0.3, 0.5, T, (14, 22)), (0.45, 0.6, 1.0, T, (16, 24)), (0.68, 0.4, 0.42, T, (14, 20)), (0.92, 0.6, 0.75, T, (16, 24)), (0.8, 0.3, 0.3, T, (12, 18))], 80, 72, 8, True), None),
        "Hiedra": lambda: (hiedra(), None),
        "ArbolA": lambda: (arbol_a(), None),
        "ArbolB": lambda: (arbol_b(), None),
        "ArbolC": lambda: (arbol_c(), None),
        "ArbolSeco": arbol_seco,
        "Palmera": lambda: (palmera(), None),
    }
    for n, f in piezas.items():
        if solo and n not in solo:
            continue
        L, G = f()
        M.pieza(n, "", (0, 0, 0), L)
        if G is not None and (G.m > 0).any():
            M.pieza(n, "", (0, 0, 0), G)
    return M.exportar(carpeta)


def resumen(ficha, k=1):
    t = {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3))
        a["tri"] += z["triangulos"]
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], z["centro"][i] - z["tam"][i] / 2)
            a["hi"][i] = max(a["hi"][i], z["centro"][i] + z["tam"][i] / 2)
    for n, a in t.items():
        print(f"  {n:11s} {a['tri']:5d} tri   " + " × ".join(f"{(h - l) * k:.1f}" for l, h in zip(a["lo"], a["hi"])) + "   y0=%.2f" % (a["lo"][1] * k))


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    carpeta = sys.argv[2] if len(sys.argv) > 2 else "sal"
    solo = sys.argv[3].split(",") if len(sys.argv) > 3 else None
    if que in ("riscos", "todo"):
        resumen(hacer_riscos(carpeta, solo), 3)
    if que in ("plantas", "todo"):
        resumen(hacer_plantas(carpeta, solo), 1)
