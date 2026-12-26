"""Las herramientas para hacer un terreno de escalones sobre una cuadrícula: ruido, distancias, lomas en bloques, cajas y sembrado.
Las usan `relieve.py` (la selva) y `roja.py` (la zona roja). Necesita numpy."""
import numpy as np


def al_tramo(ax, az, bx, bz, x, z):
    dx, dz = bx - ax, bz - az
    t = np.clip(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
    return np.hypot(x - ax - t * dx, z - az - t * dz)


def a_la_linea(p, x, z):  # qué tan lejos queda (x, z) de esa línea quebrada
    return np.minimum.reduce([al_tramo(*a, *b, x, z) for a, b in zip(p[:-1], p[1:])])


def curva(p, pasos=10):
    out = [p[0]]
    for i in range(len(p) - 1):
        a, b, c, d = p[max(0, i - 1)], p[i], p[i + 1], p[min(len(p) - 1, i + 2)]
        for k in range(1, pasos + 1):
            t = k / pasos
            out.append(tuple(.5 * (2 * b[e] + (c[e] - a[e]) * t + (2 * a[e] - 5 * b[e] + 4 * c[e] - d[e]) * t * t
                                   + (3 * b[e] - a[e] - 3 * c[e] + d[e]) * t ** 3) for e in range(2)))
    return out


def corre(M, di, dj):
    o = np.zeros_like(M)
    a, b = M.shape
    o[max(0, di):a + min(0, di), max(0, dj):b + min(0, dj)] = M[max(0, -di):a + min(0, -di), max(0, -dj):b + min(0, -dj)]
    return o


def abrir(M, ki, kj):  # quita lo que mida menos de ki×kj
    P = np.pad(M, 3, mode="edge")
    e, r = np.ones_like(P), np.zeros_like(P)
    for i in range(ki):
        for j in range(kj):
            e &= corre(P, -i, -j)
    for i in range(ki):
        for j in range(kj):
            r |= corre(e, i, j)
    return r[3:-3, 3:-3]


def mayor(M):  # el rectángulo más grande que cabe en M: (renglón, columna, alto, ancho)
    alto, mejor = np.zeros(M.shape[1], int), (0, None)
    for i in range(M.shape[0]):
        alto = np.where(M[i], alto + 1, 0)
        pila = []
        for j in range(M.shape[1] + 1):
            h, k = alto[j] if j < M.shape[1] else 0, j
            while pila and pila[-1][1] >= h:
                k, a = pila.pop()
                if a * (j - k) > mejor[0]:
                    mejor = (a * (j - k), (i - a + 1, k, a, j - k))
            pila.append((k, h))
    return mejor[1]


def cajas(M):
    M, out = M.copy(), []
    while M.any():
        i, j, h, w = mayor(M)
        M[i:i + h, j:j + w] = False
        out.append((i, j, h, w))
    return out


def en_bloques(M, cuantos):  # de 2×2 cuadros; un bloque se llena si le tocan al menos `cuantos` de sus cuatro
    a, b = M.shape[0] // 2, M.shape[1] // 2
    return M[:a * 2, :b * 2].reshape(a, 2, b, 2).sum((1, 3)) >= cuantos


def escalones(alt, libre):
    """Las lomas en bloques de 8 studs, que se ven macizas, como de cubos, y gastan la mitad de piezas. `libre`: bloques donde sí puede subir."""
    bloques, abajo = np.zeros(libre.shape, int), np.ones(libre.shape, bool)
    for n in range(1, 8):
        m = en_bloques((alt >= n).astype(int), 3) & libre & abajo
        m = abrir(m, 2, 2) if n == 1 else abrir(m, 1, 2) | abrir(m, 2, 1)
        v = np.pad(m, 1, mode="edge").astype(int)  # un diente suelto se quita y un hueco de un bloque se llena
        vecinos = v[:-2, 1:-1] + v[2:, 1:-1] + v[1:-1, :-2] + v[1:-1, 2:]
        abajo = (m & (vecinos >= 2) | (vecinos >= 3)) & libre & abajo
        bloques[abajo] = n
    return bloques


def suaviza(alt):  # nunca más de dos escalones de golpe
    for _ in range(8):
        v = np.pad(alt, 1, mode="edge")
        alt = np.minimum(alt, np.minimum.reduce([v[:-2, 1:-1], v[2:, 1:-1], v[1:-1, :-2], v[1:-1, 2:]]) + 2)
    return alt


def lua(v):
    return f'"{v}"' if isinstance(v, str) else f"{v:g}"


def tabla(nombre, lista, por=8):
    r = ["{ " + ", ".join(lua(x) for x in q) + " }" for q in lista]
    return [f"\t{nombre} = {{"] + ["\t\t" + ", ".join(r[k:k + por]) + "," for k in range(0, len(r), por)] + ["\t} :: { { any } },"]


class Cuadricula:
    """`nx` por `nz` cuadros de `c` studs desde la esquina (x0, z0). X y Z: el centro de cada cuadro, por [renglón z, columna x]."""

    def __init__(self, x0, z0, c, nx, nz):
        self.x0, self.z0, self.c, self.nx, self.nz = x0, z0, c, nx, nz
        self.X, self.Z = np.meshgrid(x0 + c * (np.arange(nx) + .5), z0 + c * (np.arange(nz) + .5))

    def ruido(self, escala, semilla):
        r = np.random.default_rng(semilla)
        g = r.random((int(self.nz * self.c / escala) + 3, int(self.nx * self.c / escala) + 3))
        a, b = (self.X - self.x0) / escala, (self.Z - self.z0) / escala
        i, j = a.astype(int), b.astype(int)
        u, v = a - i, b - j
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        return (g[j, i] * (1 - u) + g[j, i + 1] * u) * (1 - v) + (g[j + 1, i] * (1 - u) + g[j + 1, i + 1] * u) * v

    def lejos(self, M):  # de cada cuadro al más cercano de M, en studs
        f, c = np.nonzero(M)
        J, I = np.meshgrid(np.arange(self.nx), np.arange(self.nz))
        out = np.full(M.shape, 1e9)
        for k in range(0, len(f), 64):
            out = np.minimum(out, np.sqrt((I[..., None] - f[k:k + 64]) ** 2 + (J[..., None] - c[k:k + 64]) ** 2).min(-1))
        return out * self.c

    def en(self, M, x, z):
        return M[int(np.clip((z - self.z0) // self.c, 0, self.nz - 1)), int(np.clip((x - self.x0) // self.c, 0, self.nx - 1))].item()

    def caja(self, i, j, h, w):  # centro x, z y medidas
        return self.x0 + (j + w / 2) * self.c, self.z0 + (i + h / 2) * self.c, w * self.c, h * self.c


class Vivero:
    """Va sembrando sin encimar: entre las de su capa respeta `radio`; a las de otras capas nada más no les pisa el pie."""

    def __init__(self, cuadricula, nivel, donde, semilla):  # donde: x menor, x mayor, z menor, z mayor
        self.g, self.nivel, self.donde, self.r, self.puestas = cuadricula, nivel, donde, np.random.default_rng(semilla), []

    def cabe(self, x, z, capa, radio, pie):
        return all((x - a) ** 2 + (z - b) ** 2 >= (max(radio, r) if c == capa else pie + p + .8) ** 2 for a, b, c, r, p in self.puestas)

    def parejo(self, x, z, r):  # el pie no queda a medio escalón
        return len({self.g.en(self.nivel, x + a * r, z + b * r) for a in (-1, 0, 1) for b in (-1, 0, 1)}) == 1

    def sembrar(self, capa, cuantos, tipos, radio, pie, vale, intentos=9000):
        out, nombres, pesos = [], list(tipos), np.array(list(tipos.values()), float)
        for _ in range(intentos):
            if len(out) >= cuantos:
                break
            x, z = self.r.uniform(*self.donde[:2]), self.r.uniform(*self.donde[2:])
            if vale(x, z) and self.parejo(x, z, pie) and self.cabe(x, z, capa, radio, pie):
                que = str(self.r.choice(nombres, p=pesos / pesos.sum()))
                self.puestas.append((x, z, capa, radio, pie))
                out.append((que, round(x, 1), round(z, 1), round(self.r.uniform(.86, 1.16), 2), int(self.r.integers(0, 360))))
        return out


def huellas(veredas, vale, cada=8.6):  # por dónde va cada sendero: x, z y hacia dónde (grados)
    out = []
    for p in veredas:
        c = curva(p, 24)
        falta = 5.0
        for (ax, az), (bx, bz) in zip(c[:-1], c[1:]):
            largo = float(np.hypot(bx - ax, bz - az))
            while largo and falta <= largo:
                x, z = ax + (bx - ax) * falta / largo, az + (bz - az) * falta / largo
                if vale(x, z):
                    out.append((round(x, 1), round(z, 1), int(round(np.degrees(np.arctan2(-(bz - az), bx - ax))))))
                falta += cada
            falta -= largo
    return out
