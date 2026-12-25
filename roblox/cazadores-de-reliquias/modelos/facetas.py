"""Taller de formas facetadas (cristales, dagas, astillas) para los efectos de los ataques.

Se modela con caras planas, cada una pintada con una función del lugar donde está el pixel; un cuerpo se esculpe una vez y se repite girado y a
otra escala. Al exportar, el kit entero se pasa a cubos (en_cubos.py) y sale con el mismo formato de taller.py: un .glb y su ficha .json.
"""
import numpy as np

from taller import rgb

LUZ = np.array([-0.45, 0.72, -0.53])  # de arriba, a la izquierda y de frente
LUZ = LUZ / np.linalg.norm(LUZ)


def rot(eje, grados):
    a = np.radians(grados)
    c, s = np.cos(a), np.sin(a)
    x, y, z = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[eje] if isinstance(eje, str) else np.array(eje) / np.linalg.norm(eje)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


class Cuerpo:
    """Un sólido de caras planas, crecido hacia +Y desde el origen. `caras`: polígonos en orden antihorario visto desde afuera."""
    def __init__(self, largo, densidad, tonos, pinta, semilla=0):
        self.largo, self.densidad, self.tonos, self.pinta = largo, densidad, np.array([rgb(t) for t in tonos], np.uint8), pinta
        self.caras, self.luces, self.r = [], [], np.random.default_rng(semilla + 11)
        self.hecho = None

    def cara(self, pts, **datos):
        p = np.array(pts, float)
        n = np.cross(p[1] - p[0], p[2] - p[0])
        self.caras.append((p, n / np.linalg.norm(n), datos))

    def hornear(self):
        """Pinta cada cara: su propio cuadro de pixeles, con u a lo largo de su primer lado y v hacia arriba de la cara."""
        if self.hecho:
            return self.hecho
        self.hecho = []
        for k, (p, n, datos) in enumerate(self.caras):
            U = p[1] - p[0]
            U = U / np.linalg.norm(U)
            V = np.cross(n, U)
            uv = np.stack([(p - p[0]) @ U, (p - p[0]) @ V], 1)
            lo, hi = uv.min(0), uv.max(0)
            w, h = np.maximum(1, np.ceil((hi - lo) * self.densidad - 1e-6)).astype(int)
            v, u = np.mgrid[0:h, 0:w] + 0.5
            q = np.stack([u, h - v], -1) / self.densidad + lo  # la fila 0 es la de arriba
            mundo = p[0] + q[..., :1] * U + q[..., 1:] * V
            # distancia a cada lado (para los cantos), en pixeles
            borde = np.full((h, w), 1e9)
            lados = []
            for a, b in zip(uv, np.roll(uv, -1, 0)):
                e = (b - a) / max(1e-9, np.linalg.norm(b - a))
                d = ((q - a) @ np.array([-e[1], e[0]])) * self.densidad
                lados.append(d)
                borde = np.minimum(borde, d)
            t = self.pinta(self, k, mundo, q, n, borde, lados, datos)
            col = self.tonos[np.clip(np.round(t), 0, len(self.tonos) - 1).astype(int)]
            self.hecho.append((p, n, (uv - lo) * self.densidad / [w, h], col))
        return self.hecho


def hielo(c, k, mundo, q, n, borde, lados, datos):
    """Cristal: hondo abajo y claro arriba, un tono por cara según la luz, cantos vivos, vetas de reflejo en diagonal y la mera punta en blanco."""
    N = len(c.tonos) - 1
    alto = np.clip(mundo[..., 1] / c.largo, 0, 1)
    luz = float(n @ LUZ)
    t = 0.5 + alto ** 1.3 * (N - 3.4) + luz * 1.5 + c.r.uniform(-0.6, 0.6)
    fase = c.r.uniform(0, 9)
    veta = (q[..., 0] * 1.0 + q[..., 1] * 0.55 + fase) * c.densidad / 11
    f = veta - np.floor(veta)
    t = t + np.where(f < 0.16, 1.6, np.where(f < 0.3, 0.8, 0)) * (0.35 + 0.65 * alto)
    t = np.where((f > 0.7) & (f < 0.86), t - 1.0, t)
    if len(lados) == 4:  # cantos de los costados: uno enciende y el otro hunde
        t = np.where(lados[3] < 1.0, t + 2.4, t)
        t = np.where(lados[1] < 1.0, t - 1.0, t)
    else:
        punta = np.clip((alto - 0.8) / 0.2, 0, 1)
        t = t + 0.3 + punta ** 1.5 * 3.2
        t = np.where(borde < 1.0, np.maximum(t + 1.5, N - 1.6), t)
    chispa = c.r.random(t.shape) < 0.012
    return np.where(chispa, N, t)


def liso(c, k, mundo, q, n, borde, lados, datos):
    """Losa: cara de arriba clara con grietas, costados hondos."""
    N = len(c.tonos) - 1
    t = np.full(borde.shape, 1.2 + max(0, n[1]) * 1.7 + float(n @ LUZ))
    r = np.hypot(mundo[..., 0], mundo[..., 2])
    a = np.arctan2(mundo[..., 2], mundo[..., 0])
    t = t + 0.9 * np.sin(a * 5 + c.r.uniform(0, 6)) * (r > 0.8)
    if n[1] > 0.7:
        rayo = np.abs(((a * 7 / (2 * np.pi) + 0.35 * np.sin(r * 1.3) + 10) % 1) - 0.5) * r
        t = np.where(rayo < 0.07, N, t)
    return np.where(borde < 1.0, t + 1.8, t)


HIELO = ["#10307A", "#1A50A8", "#2878D0", "#3FA2EA", "#6CC6F8", "#A2E4FF", "#D6F7FF", "#FFFFFF"]


def cristal(largo, radio, lados=6, punta=0.3, base=0.72, irregular=0.22, semilla=0, densidad=4, tonos=HIELO, pinta=hielo, hunde=0.05, filo=(0, 2, 4), desde=0.28, grueso=0.16):
    """Prisma que se ensancha y termina en punta. filo: qué aristas llevan una raya de luz, desde qué altura y qué tan ancha (en radios)."""
    c = Cuerpo(largo, densidad, tonos, pinta, semilla)
    c.cristal = dict(largo=largo, radio=radio, punta=punta, base=base, hunde=hunde, filo=bool(filo), semilla=semilla)  # para cubitos.py: se esculpe por escalones
    r = np.random.default_rng(semilla + 3)
    ang = np.radians(np.arange(lados) * 360 / lados + r.uniform(-1, 1, lados) * irregular * 90 / lados)
    rad = radio * (1 + r.uniform(-1, 1, lados) * irregular)
    anillo = np.stack([np.cos(ang) * rad, np.zeros(lados), -np.sin(ang) * rad], 1)  # antihorario visto desde arriba
    y0, y1 = -hunde * largo, largo * (1 - punta)
    A, B = anillo * base + [0, y0, 0], anillo + [0, y1, 0]
    P = np.array([r.uniform(-1, 1) * radio * 0.35, largo, r.uniform(-1, 1) * radio * 0.35])
    for i in range(lados):
        j = (i + 1) % lados
        c.cara([A[i], A[j], B[j], B[i]])
        c.cara([B[i], B[j], P])
    for i in filo:
        i %= lados
        fuera = anillo[i] / np.linalg.norm(anillo[i])
        for lado in (-1, 1):
            v = anillo[(i + lado) % lados] - anillo[i]
            v = v / np.linalg.norm(v)
            n = np.cross([0, 1, 0], v) * (1 if lado > 0 else -1)
            n = -n if n @ fuera < 0 else n
            e = 0.02 * radio + 0.015
            a = A[i] + (B[i] - A[i]) * desde + n * e
            b, p = B[i] + n * e, P + fuera * e
            g = grueso * radio
            q = [a, a + v * g * 0.25, b + v * g, b] if lado > 0 else [a + v * g * 0.25, a, b, b + v * g]
            c.luces += [np.array(q), np.array([b, b + v * g, p] if lado > 0 else [b + v * g, b, p])]
    return c


def losa(radio, alto, lados=7, semilla=0, densidad=5, tonos=HIELO, pinta=liso):
    """Placa del piso: polígono desigual con canto en bisel."""
    c = Cuerpo(alto, densidad, tonos, pinta, semilla)
    r = np.random.default_rng(semilla + 5)
    ang = np.radians(np.arange(lados) * 360 / lados + r.uniform(-14, 14, lados))
    rad = radio * r.uniform(0.72, 1.08, lados)
    d = np.stack([np.cos(ang), np.zeros(lados), -np.sin(ang)], 1)
    A, B = d * rad[:, None], d * (rad[:, None] * 0.9) + [0, alto, 0]
    c.cara(list(B))
    for i in range(lados):
        j = (i + 1) % lados
        c.cara([A[i], A[j], B[j], B[i]])
    return c


class Kit:
    """Varias piezas con una sola textura. Cada pieza junta copias de cuerpos: (cuerpo, giro 3×3, escala, lugar)."""
    def __init__(self, nombre):
        self.nombre, self.piezas = nombre, []

    def pieza(self, nombre, copias, luz="#EAFBFF", conluz=True, sololuz=False, **extra):
        self.piezas.append((nombre, copias, luz, conluz, sololuz, extra))

    def exportar(self, carpeta):
        """<Kit>.glb/.json/_color.png, ya en cubos."""
        import en_cubos
        return en_cubos.exportar(self, carpeta)
