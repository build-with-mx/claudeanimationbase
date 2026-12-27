"""Piezas puestas cubo por cubo: tajos, rayos, centella, taladro, sol, flecha y punta de lanza (lo delgado y filoso no aguanta pasarse solo a cubos).

Cada función regresa un Monton: cubos sueltos sobre una rejilla. Un cubo es de textura (tono, paleta) o de pura luz (0 a 1).
La luz va en grises marcados: el juego los pinta de blanco, claro, vivo y hondo del color de cada poder (Vfx.tono).
"""
import numpy as np

from taller import NUM, Lienzo, Material, material

PI, TAU = np.pi, 2 * np.pi
ORO = ("#5A2C06", "#8A4A0A", "#B8700F", "#DE9A1C", "#F6C63E", "#FFE680", "#FFF8D8")
VIOLETA = ("#2A0E6E", "#44189E", "#6428C8", "#8A44E8", "#AE70F8", "#CFA4FF", "#EAD6FF", "#FFFFFF")
TURQUESA = ("#0A5E68", "#10868C", "#1CB0AE", "#40D2C8", "#7EEBDD", "#D8FFF6")
PLUMA_FUEGO = ("#2C0710", "#5A0E18", "#93161D", "#C82A1C", "#EC5A1E", "#FF9426", "#FFC83E", "#FFF0A0")
PLUMA_CIELO = ("#0C1C5C", "#153A9C", "#1E62D0", "#2F92F0", "#5CC0FA", "#98E2FF", "#D2F6FF", "#FFFFFF")


def gris(v):
    """El color que marca una luz de tono v: gris con una pizca de azul de más, para no confundirla con un color de verdad."""
    q = int(round(v * 254))
    return "#%02X%02X%02X" % (q, q, q + 1)


def _luz(v):
    n = f"luz:{gris(v)}"
    if n not in NUM:
        material(n, Material(luz=gris(v), derrame=1, fuerza=0.25))
    return NUM[n]


def _piel(tonos):
    n = f"mano:{tonos}"
    if n not in NUM:
        material(n, Material(list(tonos), base=0, rugoso=0.9, ruido=0.0, filo=0.35))
    return NUM[n]


class Monton:
    def __init__(self, cubo, fino=1, corre=(0, 0, 0)):
        """corre: medios cubos que se recorre todo (1 = medio cubo): así una pieza de ancho impar queda centrada."""
        self.cubo, self.fino, self.corre = cubo, fino if fino % 2 == 0 or not any(corre) else fino * 2, corre
        self.c, self.lineas = {}, {}

    def luz(self, celdas, v):
        for x in celdas:
            self.c[tuple(int(i) for i in x)] = v

    def piel(self, celdas, tono, tonos):
        for x in celdas:
            self.c[tuple(int(i) for i in x)] = (tono, tonos)

    def raya(self, celdas, v=1.0):
        """Forro de luz sobre cubos que ya están: se prenden enteros."""
        for x in celdas:
            self.lineas[tuple(int(i) for i in x)] = v

    def orilla(self, v, gordo=1):
        """El borde de color de un dibujo de pixel art, en 3D: la misma forma un cubo más gorda y volteada al revés, así que sólo se ve su lado de
        atrás, asomado alrededor. Regresa otro Monton."""
        M = Monton(self.cubo, self.fino, self.corre)
        M.reves = True
        C = set(self.c)
        for _ in range(gordo):
            C |= {(x + a, y + b, z + c) for x, y, z in C for a, b, c in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))}
        M.luz(C, v)
        return M

    reves = False

    def lienzo(self):
        f = self.fino
        C = np.array(list(self.c))
        lo, hi = C.min(0), C.max(0) + 1
        medio = np.array(self.corre) * f // 2
        L = Lienzo(*((hi - lo) * f), origen=tuple(lo * f + medio), semilla=7)
        for cel, q in self.c.items():
            x, y, z = (np.array(cel) - lo) * f
            s = np.s_[x:x + f, y:y + f, z:z + f]
            if isinstance(q, tuple):
                L.m[s], L.t[s] = _piel(q[1]), q[0]
            else:
                L.m[s] = _luz(q)
        L.reves = self.reves
        return L

    def rayas(self, L):
        """La capa de luz pegada encima del cuerpo (o None)."""
        if not self.lineas:
            return None
        from cubitos import _Rayas
        f = self.fino
        lo = np.array(list(self.c)).min(0)
        capas = []
        for v in sorted(set(self.lineas.values())):
            prende = np.zeros(L.m.shape, bool)
            for cel, q in self.lineas.items():
                if q == v:
                    x, y, z = (np.array(cel) - lo) * f
                    prende[x:x + f, y:y + f, z:z + f] = True
            _luz(v)
            capas.append(_Rayas(L, prende, f"luz:{gris(v)}"))
        return capas


# ------------------------------------------------------------------ líneas de cubos
def linea(a, b, lado):
    """Celdas de una línea gruesa de `lado` cubos entre dos puntos (en cubos), sin huecos."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    n = int(np.ceil(np.abs(b - a).max() * 1.0)) + 1
    r = set()
    antes = None
    for t in np.linspace(0, 1, n):
        q = np.floor(a + (b - a) * t - (lado - 1) / 2 + 0.5 - 1e-6).astype(int)
        paso = [q]
        if antes is not None:  # que cada cubo toque al anterior de cara
            d = q - antes
            p = antes.copy()
            for e in np.argsort(-np.abs(d)):
                if d[e]:
                    p = p.copy()
                    p[e] = q[e]
                    paso.append(p)
        antes = q
        for q in paso:
            for x in range(lado):
                for y in range(lado):
                    for z in range(lado):
                        r.add((q[0] + x, q[1] + y, q[2] + z))
    return r


def camino(pts, lados):
    r = set()
    for i in range(len(pts) - 1):
        r |= linea(pts[i], pts[i + 1], lados[min(i, len(lados) - 1)])
    return r


# ------------------------------------------------------------------ rayos
def rayo(semilla, quiebres, cubo=0.5, alto=30):
    """Relámpago de pie, con el zigzag de siempre: baja en diagonal larga, da un tirón corto de regreso y vuelve a bajar. En los tirones la diagonal
    sigue de largo, delgada: ésas son sus ramas. La punta cae en el origen. Corazón blanco con borde de color.
    quiebres: {altura: (x, z)} de la cima al piso, de dos en dos (donde acaba una diagonal y donde empieza la otra)."""
    r = np.random.default_rng(semilla)
    pts = np.array([(x, y, z) for y, x, z in quiebres], float)
    M = Monton(cubo)
    for k in range(len(pts) - 1):
        tiron = k % 2 == 1
        a, b = pts[k], pts[k + 1]
        g = 3 if a[1] > alto * 0.55 else 2
        if k == len(pts) - 2:  # la última se afila hasta la punta
            m = a + (b - a) * 0.55
            M.luz(linea(a / cubo, m / cubo, 2), 1.0)
            M.luz(linea(m / cubo, b / cubo, 1), 1.0)
        else:
            M.luz(linea(a / cubo, b / cubo, max(1, g - (1 if tiron else 0))), 1.0)
        if not tiron and 0 < k + 1 < len(pts) - 2:  # rama
            d = (b - a) / np.linalg.norm(b - a)
            largo = r.uniform(3.6, 5.2) * (0.7 + 0.5 * b[1] / alto)
            c = b + d * largo
            e = c + np.array([-d[0] * 1.6, -0.5, -d[2] * 1.6])
            f = e + d * largo * 0.6
            q = np.maximum(np.array([b, c, e, f]), [-99, 0.3, -99])
            M.luz(camino(q / cubo, [1]), 1.0)
    return [M, M.orilla(0.5)]


RAYO_A = [(30, 1.0, 0.5), (23.5, -3.6, -1.2), (22.2, 0.6, 0.6), (15.0, -5.4, 2.6), (13.8, -0.6, 0.4), (6.6, 4.6, -2.6), (5.8, 1.6, -1.2), (0, 0, 0)]
RAYO_B = [(30, -1.0, 0.0), (24.5, 3.4, 2.4), (23.4, -0.6, 0.2), (17.6, 4.4, -3.4), (16.6, 0.4, -0.6), (9.6, -5.2, 1.6), (8.6, -1.4, 0.4), (0, 0, 0)]


CENTELLA = """
......##...
.....##....
....##.....
...##......
..##.......
.########..
..#######..
......##...
.....##....
....##.....
...##......
..##.......
.##........
.#.........
#..........
"""


def centella():
    """El relámpago de siempre, acostado, con la punta hacia −Z: se reconoce de un vistazo."""
    M = Monton(0.42, 2, (-1, 0, 0))
    filas = CENTELLA.split()
    for k, fila in enumerate(filas):
        for x, c in enumerate(fila):
            if c == "#":
                M.luz([(x - 5, y, len(filas) // 2 - k) for y in ((-1, 0) if k < 12 else (0,))], 1.0)
    return [M, M.orilla(0.5), M.orilla(0.22, 2)]


# ------------------------------------------------------------------ filos
def _azar(n, semilla):
    return np.random.default_rng(semilla).random(n)


def _onda(u, semilla, veces):
    """Ruido por escalones a lo largo del arco."""
    t = _azar(veces + 2, semilla)
    return t[np.clip((np.asarray(u) * veces).astype(int), 0, veces)]


def media_luna(abre, cuadro, R=10.0, W=4.2, cubo=0.5, semilla=3, fina=False, abre_v=0.36):
    """Un cuadro de la animación de un tajo, acostado en XZ. Va de la cola (derecha, +X) a la punta (izquierda, −X), con el filo afuera.
    abre: grados que abarca. cuadro: 0 nace, 1 completo, 2 se rompe, 3 quedan trazos; 4, 5 y 6 van llegando (un cuarto, medio, tres cuartos)."""
    n = int(np.ceil((R + 0.5) / cubo)) + 1
    i = np.arange(-n, n)
    X, Z = np.meshgrid((i + 0.5) * cubo, (i + 0.5) * cubo, indexing="ij")
    r = np.hypot(X, Z)
    a = np.degrees(np.arctan2(-X, -Z))  # 0 al frente, positivo hacia la izquierda
    u = (a + abre / 2) / abre  # 0 cola … 1 punta
    giros = abre / 150
    if abre > 300:  # la vuelta completa: la punta alcanza a la cola
        a = np.where(a < -abre / 2, a + 360, a)
        u = (a + abre / 2) / abre
    dentro = (u > 0) & (u < 1)
    u = np.clip(u, 0, 1)
    ini, fin, pico, gordo = ((0.0, 0.62, 0.8, 0.8), (0.0, 1.0, 0.7, 1.0), (0.22, 1.0, 0.74, 0.62), (0.4, 1.0, 0.8, 0.4),
                             (0.0, 0.26, 0.8, 0.55), (0.0, 0.51, 0.8, 0.8), (0.0, 0.76, 0.76, 0.95))[cuadro]  # los tres últimos: va por un cuarto, por la mitad y por tres
    if cuadro > 3:
        cuadro = 0
    f = np.clip((u - ini) / (fin - ini), 0, 1)
    w = W * gordo * np.where(f < pico, (f / pico) ** 0.9, np.clip((1 - f) / (1 - pico), 0, 1) ** 0.55)
    dentro &= (u > ini) & (u < fin)
    d = (R - r) / np.maximum(w, 1e-3)
    capa = np.floor((R - r) / cubo + 1e-6)  # a cuántos cubos del filo
    # la orilla de adentro, deshilachada en vetas que siguen el arco
    veta = _onda(u, semilla, int(9 * giros)) * 0.34 + _onda(u, semilla + 1, int(23 * giros)) * 0.2
    hay = dentro & (r <= R) & (d < 1 - veta * (0.5 + 0.9 * (1 - f)))
    fila = np.clip(((R - r) / cubo).astype(int), 0, 60)
    corte = np.zeros_like(u)
    for k in range(fila.max() + 1):  # cada renglón del arco se corta en trazos por su cuenta
        m = fila == k
        corte[m] = _onda(u[m], semilla * 7 + k, int((13 + 3 * (k % 3)) * giros))
    if cuadro == 0:
        hay &= ~((corte < 0.5 * (1 - f)) & (capa > 1))
    elif cuadro == 1:
        hay &= ~((corte < 0.75 * np.clip(0.5 - f, 0, 1)) & (capa > 0))
    elif cuadro == 2:
        hay &= corte > np.where(capa < 1, 0.12, 0.42) + 0.3 * (1 - f)
    else:
        hay &= corte > np.where(capa < 1, 0.35, 0.66) + 0.15 * (1 - f)
    v = np.where(d < 0.24, 1.0, np.where(d < 0.52, 0.72, np.where(d < 0.8, 0.5, 0.25)))
    v = np.where((capa < 1) & (f > 0.18), 1.0, v)
    v = np.where((f < 0.3) & (v > 0.5), v - 0.26, v)
    if cuadro >= 2:
        v = np.where(v >= 1, 1.0, np.maximum(0.25, v - 0.1 * (cuadro - 1)))
        v = np.where(v > 0.9, 1.0, np.where(v > 0.6, 0.72, np.where(v > 0.38, 0.5, 0.25)))
    v = np.round(v * 4) / 4
    if fina:  # dos tonos: el filo blanco y su orilla de color
        v = np.where((v >= 1) | (d < 0.4), 1.0, 0.5)
    M = Monton(cubo, 2, (0, -1, 0))
    sube = np.floor((R - r) * abre_v / cubo + 0.35).astype(int)  # las dos caras se abren desde el filo, en escalones: así se ve gordo también de canto
    for x, z in zip(*np.nonzero(hay)):
        h, t = int(sube[x, z]), float(v[x, z])
        M.c[(int(x) - n, h, int(z) - n)] = M.c[(int(x) - n, -h, int(z) - n)] = t
        if h and (capa[x, z] < 3 or cuadro > 1):  # cerca del filo va macizo
            for y in range(-h + 1, h):
                M.c[(int(x) - n, y, int(z) - n)] = t
    return [M]


def luna():
    """La media luna que vuela sola (centro del arco en el origen, filo a −Z)."""
    R, W, q = 10.0, 5.0, 0.5
    n = int(np.ceil(R / q)) + 1
    i = np.arange(-n, n)
    X, Z = np.meshgrid((i + 0.5) * q, (i + 0.5) * q, indexing="ij")
    r, a = np.hypot(X, Z), np.degrees(np.arctan2(np.abs(X), -Z))
    f = np.clip(a / 84, 0, 1)
    w = W * np.sqrt(np.clip(1 - f ** 2, 0, 1)) * (1 - 0.25 * f)
    capa = np.floor((R - r) / q + 1e-6)
    lista = np.floor(a / 5).astype(int)
    fleco = _azar(40, 5)[lista] * 1.6
    hay = (a < 84) & (r <= R) & (R - r < w - fleco * (1 - f * 0.5))
    d = (R - r) / np.maximum(w, 1e-3)
    v = np.where((capa < 1) | (d < 0.22), 1.0, np.where(d < 0.48, 0.75, np.where(d < 0.76, 0.5, 0.25)))
    M = Monton(q, 2, (0, -1, 0))
    for x, z in zip(*np.nonzero(hay)):
        M.c[(int(x) - n, 0, int(z) - n)] = float(v[x, z])
    # el lomo sube un cubo donde es más ancho
    for (x, y, z), t in list(M.c.items()):
        if t >= 0.75 and abs(x + 0.5) < 11 and (x, 0, z + 2) in M.c and (x, 0, z - 2) in M.c:
            M.c[(x, 1, z)] = M.c[(x, -1, z)] = t
    return [M]


def taladro():
    """Tres hojas de luz que se enroscan hacia la punta (−Z)."""
    q, n = 0.5, 24
    M = Monton(q)
    i = np.arange(-7, 7)
    X, Y = np.meshgrid((i + 0.5) * q, (i + 0.5) * q, indexing="ij")
    r, a = np.hypot(X, Y), np.arctan2(Y, X)
    gira = lambda t: TAU * 1.15 * t ** 0.85
    for k in range(n):
        t = (k + 0.7) / n
        Rr = 3.2 * t ** 0.85
        for h in range(3):
            f0 = h * TAU / 3 + gira(t)
            f1 = h * TAU / 3 + gira((k + 1.9) / n)
            ancho = max(f1 - f0, 0.42 / max(0.4, Rr))
            da = (a - f0) % TAU
            hay = (da < ancho) & (r <= max(Rr, 0.5)) & (r > Rr * 0.42)
            for x, y in zip(*np.nonzero(hay)):
                s = r[x, y] / Rr
                M.c[(int(x) - 7, int(y) - 7, k - n // 2)] = 1.0 if s > 0.8 else 0.75 if s > 0.62 else 0.5
    for k in range(5):  # la punta, maciza
        M.luz([(x, y, k - n // 2) for x in (-1, 0) for y in (-1, 0)], 1.0)
    return [M]


# ------------------------------------------------------------------ sol, flecha y lanza
def _plancha(M, hay, alto, tono, tonos, n):
    for x, z in zip(*np.nonzero(hay)):
        for y in range(-alto[x, z] + 1, alto[x, z]):
            M.c[(int(x) - n, y, int(z) - n)] = (float(tono[x, z]), tonos)


def _fondo(hay):
    """A cuántos cubos de la orilla está cada uno (0 = en la orilla)."""
    d = np.zeros(hay.shape, int)
    m = hay.copy()
    while m.any():
        p = np.pad(m, 1)
        m = m & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
        d += m
    return d


def sol(R, cubo, molinete):
    """Corona de sol acostada en XZ: aro con lomo y ocho rayos en escalones. molinete: los rayos se tuercen, todos para el mismo lado."""
    n = int(np.ceil(R / cubo)) + 1
    i = np.arange(-n, n + 1)
    X, Z = np.meshgrid(i * cubo, i * cubo, indexing="ij")
    r, a = np.hypot(X, Z), np.arctan2(X, -Z)
    if molinete:
        r0, r1 = R * 0.36, R * 0.56
        tuerce = a - 0.5 * np.clip((r - r1) / (R - r1), 0, 1) ** 1.3
    else:
        r0, r1 = R * 0.4, R * 0.57
        tuerce = a
    hay = (r >= r0) & (r <= r1)
    rayos = np.zeros_like(hay)
    eje = np.zeros_like(hay)
    for j in range(8):
        b = (tuerce - j * TAU / 8 + PI) % TAU - PI
        punta = R if j % 2 == 0 else R * 0.86
        t = np.clip((r - r1) / (punta - r1), 0, 1)
        ancho = (R * (0.13 if j % 2 == 0 else 0.11)) * (1 - t) ** 0.8
        lado = np.abs(np.sin(b) * r)
        m = (np.abs(b) < 1.2) & (r > r1 * 0.94) & (r <= punta + cubo * 0.3)
        rayos |= m & (lado <= np.maximum(ancho, cubo * 0.55))
        eje |= m & (lado < cubo * 0.55) & (t < 0.8)
    todo = hay | rayos
    d = _fondo(todo)
    medio = (r0 + r1) / 2
    tono = np.where(d == 0, 1.6, np.where(d == 1, 3.4, 4.6))
    tono = np.where((X - Z * 0.4 < 0) & (d > 0), tono + 0.7, tono)
    tono = np.where(rayos & ~hay & (r > R * 0.8), np.maximum(tono, 4.4), tono)
    M = Monton(cubo, 2, (-1, -1, -1))
    _plancha(M, todo, np.where(d >= 1, 2, 1), tono, ORO, n)
    prende = (hay & (np.abs(r - medio) < cubo * 0.55)) | (eje & (d >= 1))
    M.raya([(int(x) - n, y, int(z) - n) for x, z in zip(*np.nonzero(prende)) for y in (-1, 0, 1)], 1.0)
    return M


def flecha():
    """Flecha de Ra (−Z): punta de oro con aletas, vara de luz y cuatro plumas turquesa."""
    q = 0.25
    M = Monton(q, 2, (-1, -1, 0))
    mitad = [0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 4]  # medio ancho de la punta, de la punta hacia atrás
    for k, w in enumerate(mitad):
        z = -16 + k
        for x in range(-w, w + 1):
            for y in range(-(w // 2), w // 2 + 1):
                if abs(x) / (w + 0.5) + abs(y) / (w // 2 + 0.5) < 1.25:
                    b = abs(x) == w or abs(y) == w // 2 and w > 1
                    M.c[(x, y, z)] = (5.2 if b else 4.2 if x + y <= 0 else 3.0, ORO)
    for s in (-1, 1):  # aletas que se van hacia atrás
        for k in range(3):
            M.c[(s * 4, 0, -5 + k)] = M.c[(s * (4 if k < 2 else 5), 0, -5 + k)] = (4.6 - k, ORO)
    M.luz([(0, 0, z) for z in range(-5, 16)], 1.0)
    alto = [1, 2, 3, 3, 3, 3, 3, 3, 2, 1]
    for k, h in enumerate(alto):
        for e in range(1, h + 1):
            t = 5 if e == h else 3.6 - (k + e) % 3 * 1.2
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                M.c[(dx * e, dy * e, 6 + k + (e - 1) // 2)] = (t, TURQUESA)
    M.raya([(0, 0, -16), (0, 0, -15), (0, 0, -14), (0, 1, -10), (0, 1, -9), (0, 1, -8), (0, 2, -7), (0, -1, -10), (0, -1, -9), (0, -1, -8), (0, -2, -7)], 1.0)
    return M


def punta_lanza():
    """Punta de lanza de luz (−Z): hoja violeta de dos filos, guarda de oro con cuernos y cubo del asta."""
    q = 0.35
    M = Monton(q, 2, (-1, -1, 0))
    mitad = [0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 4, 4, 3, 3, 2, 2]
    for k, w in enumerate(mitad):
        z = -15 + k
        for x in range(-w, w + 1):
            d = w - abs(x)
            for y in range(-min(1, d // 2 + (d > 0) * (w > 2)), min(1, d // 2 + (d > 0) * (w > 2)) + 1):
                t = 6.6 if d == 0 else 4.6 if x < 0 else 2.6
                t += 0.9 if (z + x) % 6 == 0 and d else 0
                t += 0.9 * (k < 5)
                M.c[(x, y, z)] = (min(7, t), VIOLETA)
    M.raya([(0, y, z) for y in (-1, 0, 1) for z in range(-11, 3)] + [(0, 0, z) for z in (-15, -14, -13, -12)], 1.0)
    for x in range(-6, 7):  # guarda
        for z in range(4, 7):
            for y in (-1, 0, 1):
                if abs(x) < 5 or y == 0:
                    M.c[(x, y, z)] = (5.4 if z == 4 else 4.0 if y or z == 5 else 2.2, ORO)
    for s in (-1, 1):  # cuernos hacia la punta
        for x, z in ((6, 3), (6, 2), (7, 3), (7, 2), (7, 1), (7, 0), (8, 1), (8, 0), (8, -1)):
            M.c[(s * x, 0, z)] = (5.6 if z < 1 else 4.0, ORO)
    for z in range(7, 14):  # cubo del asta
        w = 2 if z in (7, 8, 12, 13) else 1
        for x in range(-w, w + 1):
            for y in range(-w, w + 1):
                if abs(x) + abs(y) < 2 * w or w == 1:
                    M.c[(x, y, z)] = (4.6 - (y < 0) * 1.4 - (x > 0) * 0.8, ORO)
    return M


# ------------------------------------------------------------------ círculos y agujero negro
def disco(R, cubo):
    """Círculo acostado de un cubo de grueso, con su orilla aparte (tono 1) del relleno (tono 0.5)."""
    n = int(round(R / cubo))
    i = np.arange(-n, n)
    X, Z = np.meshgrid(i + 0.5, i + 0.5, indexing="ij")
    hay = np.hypot(X, Z) < n + 0.12
    d = _fondo(hay)
    M = Monton(cubo, 2, (0, -1, 0))
    for x, z in zip(*np.nonzero(hay)):
        M.c[(int(x) - n, 0, int(z) - n)] = 1.0 if d[x, z] == 0 else 0.5
    return [M]


NOCHE = ("#030208", "#0A0618", "#160B30", "#2A1458", "#45248A")


def agujero():
    """Esfera negra con un aro de luz pegado y un disco de brazos en espiral que se deshilacha hacia afuera."""
    q = 0.5
    B = Monton(q)
    n = 7
    for x in range(-n, n):
        for y in range(-n, n):
            for z in range(-n, n):
                r = np.sqrt((x + 0.5) ** 2 + (y + 0.5) ** 2 + (z + 0.5) ** 2)
                if r < n and r > n - 2.2:
                    B.c[(x, y, z)] = (0.4 + max(0, abs(y + 0.5) - 3.5) * 0.7 + (x * 3 + y * 5 + z * 7) % 5 * 0.12, NOCHE)
    D = Monton(q, 2, (0, -1, 0))
    m = 23
    i = np.arange(-m, m)
    X, Z = np.meshgrid(i + 0.5, i + 0.5, indexing="ij")
    r, a = np.hypot(X, Z), np.arctan2(Z, X)
    vuelta = (a / TAU * 3 + np.log(np.maximum(r, 1) / 7) * 1.7) % 1  # tres brazos
    lejos = np.clip((r - 9) / 13.5, 0, 1)
    ruido = _azar(97, 21)[((np.floor(r) * 7 + np.floor((a + PI) / TAU * (10 + r)) * 13).astype(int)) % 97]
    hay = (r >= 7.4) & (r < 22.6) & ((vuelta < 0.74 - 0.36 * lejos) | (r < 10)) & (ruido > 0.5 * lejos ** 1.6)
    d = np.where(r < 9, 0.0, vuelta / (0.74 - 0.36 * lejos) * 0.7 + lejos * 0.45)
    v = np.where(d < 0.3, 1.0, np.where(d < 0.6, 0.75, np.where(d < 0.9, 0.5, 0.25)))
    for x, z in zip(*np.nonzero(hay)):
        D.c[(int(x) - m, 0, int(z) - m)] = float(v[x, z])
        if r[x, z] < 9:
            D.c[(int(x) - m, 1, int(z) - m)] = D.c[(int(x) - m, -1, int(z) - m)] = float(v[x, z])
    return [B, D]


# ------------------------------------------------------------------ lo que sube girando
def giro(r0, r1, hilos, R=5.0, alto=10.0, cubo=0.5, grueso=1.5):
    """Hilos de luz que suben enroscados una vuelta: cola delgada y honda abajo, cabeza gorda y blanca arriba. r0 y r1: radio abajo y arriba."""
    M = Monton(cubo)
    n = 90
    for h in range(hilos):
        for i in range(n):
            f = i / (n - 1)
            a = h * TAU / hilos + f * TAU * 0.92
            r = (r0 + (r1 - r0) * f) * R
            g = grueso * min(1, 0.25 + f * 1.5) * (1 if f < 0.86 else (1 - f) / 0.14 * 0.8 + 0.2)
            c = np.array([np.cos(a) * r, alto * f, np.sin(a) * r])
            m = max(1, int(round(g / cubo)))
            v = 1.0 if f > 0.8 else 0.5 if f > 0.24 else 0.25
            for y in range(m):
                q = c + [0, (y - (m - 1) / 2) * cubo, 0]
                cel = tuple(np.floor(q / cubo).astype(int))
                w = 1.0 if v == 0.5 and y == m - 1 and f > 0.45 else v  # el canto de arriba, encendido
                M.c[cel] = max(M.c.get(cel, 0), w)
    return [M]


POLVO = ("#6E6E72", "#8A8A8E", "#A6A6AA", "#C2C2C6", "#DEDEE0", "#F6F6F6")


def torbellino(R=9.0, r0=2.6, alto=17.0, cubo=0.75):
    """Embudo de cubos sueltos en tres bandas que suben en espiral; gris claro, para bañarlo de arena, ceniza o agua. Se mete uno dentro de otro."""
    M = Monton(cubo, 2)
    ny = int(alto / cubo)
    azar = np.random.default_rng(33)
    for y in range(ny):
        f = (y + 0.5) / ny
        r = r0 + (R - r0) * f ** 1.35
        pasos = int(TAU * r / cubo * 2)
        for i in range(pasos):
            a = i / pasos * TAU
            fase = (a / TAU * 3 - f * 3.1) % 1
            ancho = 0.66 - 0.2 * f
            if fase > ancho:
                continue
            u = fase / ancho  # 0 orilla de adelante … 1 cola
            if u > 0.55 and _azar(211, 44)[(int(a * r / cubo / 2.5) * 5 + y * 7) % 211] < (u - 0.55) * 1.7:
                continue
            if f > 0.93 and azar.random() < 0.35:
                continue
            for k in range(2 if u < 0.5 else 1):
                q = r - k * cubo
                cel = (int(np.floor(np.cos(a) * q / cubo)), y, int(np.floor(np.sin(a) * q / cubo)))
                t = 5.0 if u < 0.12 else 3.8 - u * 2.6 + (0.6 if (y + i // 5) % 4 == 0 else 0)
                if cel not in M.c or M.c[cel][0] < t:
                    M.c[cel] = (t, POLVO)
    return [M]


def pluma(tonos, semilla=5):
    """Pluma de batalla (3.3 × 1 × 9.6), la que avienta el Fénix: vuela y se clava con la punta (−Z). Barbas en diagonal que barren hacia la punta, un lado
    más angosto que el otro, tres muescas donde se le abren; el cañón y el filo de la punta van en luz."""
    M = Monton(0.3, 1, (-1, 0, 0))
    ancho = (0, 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5, 4, 4, 4, 3, 3, 2, 1)      # el lado gordo, de la punta a donde nacen las barbas
    flaco = (0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 3, 4, 4, 4, 4, 3, 3, 3, 3, 3, 2, 2, 2, 1, 1)
    largo, n = 32, len(tonos) - 1
    muescas = {(1, 15), (1, 22), (-1, 18)}                                                    # (lado, por dónde se abre)
    r = _azar(largo * 12, semilla)
    for k in range(largo):
        z = k - largo // 2
        cae = 1 if k < 5 else 0                                                              # la punta, un pelo agachada
        for lado, borde in ((1, ancho), (-1, flaco)):
            w = borde[k] if k < len(borde) else 0
            for u in range(1, w + 1):
                if u >= 2 and any(lado == a and k + u == b for a, b in muescas):
                    continue
                f = k / len(borde)
                t = 6.4 - 5.0 * f ** 0.85 - (1.1 if (k + u) % 3 == 0 else 0) + (0.9 if u == w else 0) - (0.5 if u == 1 else 0) + (r[(k * 12 + u) % len(r)] - 0.5) * 0.5
                y = -(u // 2) - cae
                c = (lado * u, y, z)
                M.piel([c], float(np.clip(t, 0, n)), tonos)
                if u == w and k < 11:
                    M.raya([c], 0.5)                                                         # el filo, encendido
        M.luz([(0, -cae, z)], 0.5 if k < 26 else 0.75)
        if 4 < k < 28:
            M.luz([(0, 1, z)], 0.5 if k % 5 else 0.25)                                        # el lomo del cañón, con sus nudos
    return [M]


BRONCE = ("#1C110F", "#33201A", "#4E3322", "#6E4A2C", "#96693A", "#C69850")


def faro():
    """Faro de los huecos (3.5 × 18 × 3.5): el que marca por dónde se pasa entre ola y ola. Asta de bronce con vetas de luz, anillos de oro y arriba una
    linterna de cuatro columnitas con su lumbre y techo en escalones. Nace en y = 0; lo que sobra de asta se queda bajo el piso."""
    M = Monton(0.5, 1, (-1, 0, -1))
    alto = 26
    for y in range(alto):
        anillo = y % 8 in (6, 7)
        for x in range(-2, 3):
            for z in range(-2, 3):
                orilla, dentro = max(abs(x), abs(z)), abs(x) + abs(z)
                if anillo and orilla == 2 and dentro < 4 and y % 8 == 7:
                    M.piel([(x, y, z)], 4.6 if z == -2 or x == -2 else 3.2, ORO)
                elif orilla <= 1:
                    if dentro == 1 and not anillo and y % 8 not in (0, 5):
                        M.luz([(x, y, z)], 0.75)
                    else:
                        M.piel([(x, y, z)], (3.6 if dentro == 2 else 2.6) - (y % 8 == 0) * 1.4 if not anillo else 4.4, BRONCE if not anillo else ORO)
    y0 = alto
    for h, medio, t in ((0, 1, 3.0), (1, 2, 4.2), (2, 3, 5.0)):                                 # el capitel se abre en escalones
        for x in range(-medio, medio + 1):
            for z in range(-medio, medio + 1):
                M.piel([(x, y0 + h, z)], t - (0.9 if (x + z) % 2 else 0), ORO)
    y1 = y0 + 3
    for h in range(5):                                                                        # la linterna
        for x in range(-2, 3):
            for z in range(-2, 3):
                if abs(x) == 2 and abs(z) == 2:
                    M.piel([(x, y1 + h, z)], 4.8 if h in (0, 4) else 3.4, ORO)
                elif max(abs(x), abs(z)) <= 1:
                    M.luz([(x, y1 + h, z)], 1.0 if 0 < h < 4 and abs(x) + abs(z) < 2 else 0.75)
    y2 = y1 + 5
    for h, medio, t in ((0, 3, 5.2), (1, 2, 4.4), (2, 1, 3.6), (3, 0, 5.8)):                       # el techo
        for x in range(-medio, medio + 1):
            for z in range(-medio, medio + 1):
                M.piel([(x, y2 + h, z)], t - (1.0 if max(abs(x), abs(z)) < medio else 0) + (0.5 if x == -medio else 0), ORO)
    return [M]


PIEZAS = {
    "Giro2": lambda: giro(1, 1, 2, grueso=1), "Giro3": lambda: giro(1, 1, 3, grueso=1), "GiroAbre": lambda: giro(.45, 1, 3, grueso=1), "GiroCierra": lambda: giro(1, .4, 3, grueso=1), "GiroBajo": lambda: giro(.72, 1, 3, 6.5, 2.6, .5, 1),
    "GiroGrande": lambda: giro(1, 1, 3, 12, 18, 0.9, 1.8), "GiroGrandeAbre": lambda: giro(.45, 1, 3, 12, 18, 0.9, 1.8), "GiroGrandeCierra": lambda: giro(1, .4, 3, 12, 18, 0.9, 1.8),
    "Torbellino": torbellino,
    "DiscoA": lambda: disco(4, 0.5), "DiscoB": lambda: disco(8, 0.5), "DiscoC": lambda: disco(16, 0.8), "AgujeroNegro": agujero,
    "RayoA": lambda: rayo(5, RAYO_A), "RayoB": lambda: rayo(12, RAYO_B), "Centella": centella,
    "Luna": luna, "Taladro": taladro,
    "SolAlba": lambda: [sol(13.0, 0.5, False)], "SolAlbaB": lambda: [sol(6.6, 0.35, True)], "FlechaRa": lambda: [flecha()], "PuntaLanza": lambda: [punta_lanza()],
}
for _nombre, _abre in (("TajoA", 150), ("TajoB", 206), ("TajoC", 344)):
    for _k in range(4):
        PIEZAS[f"{_nombre}{_k + 1}"] = lambda a=_abre, k=_k: media_luna(a, k)
for _nombre, _abre in (("GranA", 150), ("GranC", 344)):  # los barridos de jefe: de cubito más fino (se ven a tres o cuatro veces su tamaño) y con más cuadros
    for _k, _cual in enumerate((4, 5, 6, 1, 2, 3)):
        PIEZAS[f"{_nombre}{_k + 1}"] = lambda a=_abre, k=_cual: media_luna(a, k, W=3.8, cubo=0.3125, semilla=21, abre_v=0.24)
for _nombre, _abre in (("HojaA", 150), ("HojaB", 206)):  # las delgadas, para el segundo corte de una cruz
    for _k in range(3):
        PIEZAS[f"{_nombre}{_k + 1}"] = lambda a=_abre, k=_k: media_luna(a, (1, 2, 3)[k], W=2.1, semilla=11, fina=True)
