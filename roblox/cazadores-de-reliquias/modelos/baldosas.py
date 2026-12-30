"""Las texturas de pixel art del mapa: una por material de Roblox. Se pintan por código, se repiten sin costura y van casi
blancas porque Roblox las multiplica por el color de cada pieza. Un cuadrito = 1/8 de stud, como en los cuerpos.

    python baldosas.py [Slate …]     → sal/baldosas/<Material>.png (512×512) y sal/baldosas/hoja.jpg
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

AQUI = Path(__file__).resolve().parent
SAL = AQUI / "sal" / "baldosas"
CUADRITO = 1 / 8  # studs

# De lo más oscuro a lo más claro: las sombras tiran a violeta y las luces a crema.
PIEDRA = [(.30, .28, .37), (.47, .44, .52), (.63, .60, .65), (.765, .74, .755), (.875, .855, .845), (.955, .94, .91), (1, .995, .97)]
MUSGO = [(.30, .44, .20), (.43, .62, .25), (.58, .80, .32), (.76, .97, .42)]
PASTO = [(.44, .60, .34), (.58, .76, .41), (.71, .89, .48), (.82, .97, .56), (.93, 1, .66)]
ARENA = [(.70, .64, .58), (.83, .78, .70), (.92, .88, .80), (.98, .95, .88), (1, 1, .96)]
MADERA = [(.34, .27, .27), (.52, .43, .40), (.68, .58, .52), (.82, .73, .65), (.93, .86, .77), (1, .96, .88)]
METAL = [(.36, .30, .36), (.55, .48, .50), (.73, .67, .64), (.87, .83, .78), (.96, .94, .88), (1, 1, 1)]
OXIDO = [(.50, .26, .16), (.70, .38, .20), (.88, .54, .28)]
# La lava trae sus colores ya puestos (la pieza va casi blanca): lo que alumbra se multiplica por el color y en oscuro no se vería.
LAVA = [(.055, .035, .05), (.10, .065, .08), (.155, .10, .11), (.22, .15, .155), (.29, .20, .19), (.37, .26, .24)]


class Lienzo:
    def __init__(self, n: int, sem: int, pal, tono: int):
        self.n, self.r, self.pal = n, np.random.default_rng(sem), pal
        self.t = np.full((n, n), tono, int)  # tono de cada cuadrito
        self.encima: dict[tuple[int, int], tuple] = {}  # colores que no son de la paleta
        self.junta = np.zeros((n, n), bool)

    def pon(self, x, y, t):
        self.t[int(y) % self.n, int(x) % self.n] = np.clip(t, 0, len(self.pal) - 1)

    def mas(self, x, y, d):
        v = self.t[int(y) % self.n, int(x) % self.n]
        self.pon(x, y, v + d)

    def color(self, x, y, c):
        self.encima[int(x) % self.n, int(y) % self.n] = c

    def manchas(self, cuantas, tam, d, sobre=None):
        """Grupitos de cuadritos un tono arriba o abajo: rompen lo liso sin ensuciar."""
        for _ in range(cuantas):
            x, y = self.r.integers(0, self.n, 2)
            for _ in range(self.r.integers(tam[0], tam[1] + 1)):
                if (sobre is None or sobre(x % self.n, y % self.n)) and not self.junta[y % self.n, x % self.n]:
                    self.mas(x, y, d)
                x += self.r.integers(-1, 2)
                y += self.r.integers(-1, 2)

    def grieta(self, x, y, largo, dx=0, dy=1):
        for _ in range(largo):
            self.pon(x, y, 1)
            self.mas(x + 1, y + (0 if dy else 1), 1)
            if self.r.random() < .45:
                if dy:
                    x += self.r.choice([-1, 1])
                else:
                    y += self.r.choice([-1, 1])
            x += dx
            y += dy

    def cuelga(self, x, y, largo, pal=MUSGO):
        """Musgo que nace arriba y baja: más claro arriba, con sombra en la punta."""
        for k in range(largo):
            i = len(pal) - 1 - min(len(pal) - 1, int(k * len(pal) / max(1, largo)))
            if self.r.random() < .25:
                i = max(0, i - 1)
            self.color(x, y + k, pal[i])
        self.encima.pop((int(x) % self.n, int(y + largo) % self.n), None)
        self.mas(x, y + largo, -1)

    def imagen(self, px=None):
        a = np.array(self.pal)[self.t]
        for (x, y), c in self.encima.items():
            a[y, x] = c
        im = Image.fromarray((np.clip(a, 0, 1) * 255).round().astype("uint8"), "RGB")
        lado = 512 if px is None else px * self.n
        return im.resize((lado, lado), Image.NEAREST)


def hiladas(L: Lienzo, altos, anchos, junta=1, esquina=0, varia=(-1, 0, 0, 0, 1), base=4, roto=.12, luz=1):
    """Bloques en hileras trabadas. Cada uno con su tono, filo de luz arriba y a la izquierda, sombra abajo y a la derecha."""
    n, r, bloques = L.n, L.r, []
    y = 0
    corr = 0
    for fila, h in enumerate(altos):
        corr += int(r.integers(anchos[0] // 2, anchos[0])) if fila else 0
        x, fin = corr, corr + n
        while x < fin:
            w = int(r.integers(anchos[0], anchos[1] + 1))
            if fin - x - w < anchos[0]:
                w = fin - x
            bloques.append((x, y, w, h))
            x += w
        y += h
    assert y == n, (y, n)
    for x0, y0, w, h in bloques:
        b = base + int(r.choice(varia))
        W, H = w - junta, h - junta
        for j in range(h):
            for i in range(w):
                x, y = x0 + i, y0 + j
                d = min(i, W - 1 - i) + min(j, H - 1 - j)
                if i >= W or j >= H or (esquina and d < esquina):
                    L.pon(x, y, 1 if (i < W and j < H) else 0 if r.random() < .75 else 1)
                    L.junta[y % n, x % n] = True
                    continue
                t = b
                if (j == 0 or i == 0) and r.random() > roto:
                    t = b + luz
                elif (j == H - 1 or i == W - 1) and r.random() > roto * .6:
                    t = b - 1
                if (j == H - 1 and i == W - 1) or (esquina and d == esquina and j > H / 2):
                    t = b - 1
                L.pon(x, y, t)
        # una mella en alguna orilla
        if r.random() < .5 and W > 5 and H > 5:
            i = int(r.integers(1, W - 3))
            for k in range(int(r.integers(2, 4))):
                L.pon(x0 + i + k, y0 + H - 1, 1)
                L.mas(x0 + i + k, y0 + H - 2, -1)
    return bloques


def reparte(r, total, lo, hi):
    a = []
    while sum(a) < total:
        a.append(int(r.integers(lo, hi + 1)))
        falta = total - sum(a)
        if falta < lo:
            a[-1] += falta
    if a[-1] > hi + lo // 2:
        s = a.pop()
        a += [s // 2, s - s // 2]
    return a


def musgo_en(L, bloques, prob, largo=(1, 4), ancho=(3, 9)):
    for x0, y0, w, h in bloques:
        if L.r.random() < prob:
            a = int(L.r.integers(ancho[0], min(ancho[1], w - 1) + 1))
            i0 = int(L.r.integers(0, max(1, w - a)))
            for i in range(a):
                orilla = min(i, a - 1 - i)
                L.cuelga(x0 + i0 + i, y0 - 1, int(L.r.integers(largo[0], largo[1] + 1)) + (1 if orilla > 1 else 0))


def slate():
    """Sillares grandes, como los del templo: con grietas, mellas y algo de musgo en las juntas."""
    L = Lienzo(64, 11, PIEDRA, 4)
    b = hiladas(L, [22, 20, 22], (22, 34))
    L.manchas(26, (3, 9), -1)
    L.manchas(18, (2, 6), 1)
    for x0, y0, w, h in b:
        if L.r.random() < .6:
            L.grieta(x0 + int(L.r.integers(3, w - 3)), y0, int(L.r.integers(5, h - 6)))
        if L.r.random() < .3:
            L.grieta(x0 + w - 2, y0 + int(L.r.integers(4, h - 4)), int(L.r.integers(4, 9)), -1, 0)
    musgo_en(L, b, .45)
    return L


def cobblestone():
    """Piedras medianas trabadas: muros y caminos."""
    L = Lienzo(64, 23, PIEDRA, 4)
    b = hiladas(L, [11, 10, 12, 9, 11, 11], (9, 17), junta=1, esquina=2, varia=(-1, -1, 0, 0, 1))
    L.manchas(34, (2, 5), -1)
    L.manchas(22, (2, 4), 1)
    for x0, y0, w, h in b:
        if L.r.random() < .16:
            L.grieta(x0 + int(L.r.integers(3, w - 2)), y0 + 1, h - 4)
    musgo_en(L, b, .3, (1, 3), (3, 7))
    return L


def limestone():
    """Tambores y pilares: bloques anchos y lisos con vetas suaves."""
    L = Lienzo(64, 5, PIEDRA, 5)
    b = hiladas(L, [32, 32], (28, 36), varia=(0, 0, -1), base=5)
    for _ in range(9):
        x, y = L.r.integers(0, 64, 2)
        for k in range(int(L.r.integers(8, 20))):
            if not L.junta[y % 64, (x + k) % 64]:
                L.mas(x + k, y, -1)
            if L.r.random() < .14:
                y += L.r.choice([-1, 1])
    L.manchas(16, (2, 5), -1)
    for _ in range(7):  # poros
        x, y = L.r.integers(0, 64, 2)
        L.pon(x, y, 2), L.pon(x + 1, y, 3), L.pon(x, y + 1, 6)
    for x0, y0, w, h in b[:3]:
        L.grieta(x0 + int(L.r.integers(5, w - 5)), y0, int(L.r.integers(8, 18)))
    musgo_en(L, b, .35, (1, 4), (4, 9))
    return L


def marble():
    """Mármol pulido con vetas en diagonal."""
    L = Lienzo(64, 8, PIEDRA, 5)
    hiladas(L, [32, 32], (32, 32), varia=(0,), base=5, roto=0)
    for k in range(6):
        x, y = int(L.r.integers(0, 64)), int(L.r.integers(0, 64))
        for _ in range(int(L.r.integers(20, 44))):
            if not L.junta[y % 64, x % 64]:
                L.pon(x, y, 3 if k % 2 else 4)
                L.pon(x + 1, y, 4)
            x += 1
            y += int(L.r.choice([0, 1, 1, 2]))
    L.manchas(10, (2, 5), 1)
    return L


def rock():
    """Acantilado: bloques enormes en capas, rotos, con repisas de luz y musgo que cuelga."""
    n = 128
    L = Lienzo(n, 31, PIEDRA, 4)
    b = hiladas(L, reparte(L.r, n, 14, 26), (18, 44), junta=2, esquina=2, varia=(-1, -1, 0, 0, 1), roto=.08)
    for x0, y0, w, h in b:
        # la repisa: dos hileras de luz arriba y panza en sombra
        for i in range(2, w - 3):
            if L.r.random() < .8:
                L.mas(x0 + i, y0 + 1, 1)
            for k in range(int(L.r.integers(2, 5))):
                L.mas(x0 + i, y0 + h - 4 - k, -1)
        # facetas: triángulos de otro tono
        for _ in range(2):
            fx, fy, t = x0 + int(L.r.integers(2, w - 4)), y0 + int(L.r.integers(3, h - 5)), int(L.r.choice([-1, 1]))
            for k in range(int(L.r.integers(4, 9))):
                for i in range(k):
                    if i < w - 6 and not L.junta[(fy + k) % n, (fx + i) % n]:
                        L.mas(fx + i, fy + k, t)
        if L.r.random() < .55:
            L.grieta(x0 + int(L.r.integers(4, w - 4)), y0, int(L.r.integers(6, h - 3)))
    L.manchas(60, (3, 8), -1)
    L.manchas(40, (2, 6), 1)
    musgo_en(L, b, .4, (2, 7), (5, 16))
    return L


def grass():
    """Pasto: matas de puntas claras con su sombra, y alguna flor."""
    n = 128
    L = Lienzo(n, 41, PASTO, 2)
    # claros y oscuros grandes, a pedazos
    for t, cuantas in ((1, 26), (3, 20)):
        for _ in range(cuantas):
            x, y = L.r.integers(0, n, 2)
            for _ in range(int(L.r.integers(40, 110))):
                L.pon(x, y, t), L.pon(x + 1, y, t)
                x += L.r.integers(-1, 2)
                y += L.r.integers(-1, 2)
    for _ in range(330):
        x, y = L.r.integers(0, n, 2)
        base = int(L.t[y % n, x % n])
        for dx, alto in ((-1, 2), (0, int(L.r.integers(3, 5))), (1, 2), (2, int(L.r.integers(1, 4)))):
            for k in range(alto):
                L.pon(x + dx, y - k, base + (2 if k == alto - 1 else 1 if k else 0))
            L.pon(x + dx, y + 1, base - 1)
    for _ in range(26):  # huecos oscuros
        x, y = L.r.integers(0, n, 2)
        L.pon(x, y, 0), L.pon(x + 1, y, 0), L.pon(x, y - 1, 1)
    for k in range(9):
        x, y = L.r.integers(0, n, 2)
        c = [(1, 1, 1), (1, .95, .55), (1, .80, .86)][k % 3]
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            L.color(x + dx, y + dy, c)
        L.color(x, y, (1, .82, .35))
    return L


def espiral(L, x0, y0, lado, t):
    """El símbolo del templo: cuadros uno dentro de otro, tallados."""
    for m, cual in ((2, t), (5, t)):
        a = lado - 1 - m
        for k in range(m, a + 1):
            for x, y in ((k, m), (k, a), (m, k), (a, k)):
                L.pon(x0 + x, y0 + y, cual)
        for k in range(m + 1, a):
            L.mas(x0 + k, y0 + m + 1, 0), L.mas(x0 + k, y0 + a + 1, 1)


def sandstone():
    """Piso de losas cuadradas, gastado, con algún símbolo tallado."""
    n, lado = 128, 16
    L = Lienzo(n, 53, PIEDRA, 4)
    b = []
    talladas = {(2, 1), (6, 5)}
    for fy in range(n // lado):
        for fx in range(n // lado):
            x0, y0 = fx * lado, fy * lado
            t = 4 + int(L.r.choice([-1, 0, 0, 0, 1]))
            for j in range(lado):
                for i in range(lado):
                    if i == lado - 1 or j == lado - 1:
                        L.pon(x0 + i, y0 + j, 1 if L.r.random() < .85 else 2)
                        L.junta[y0 + j, x0 + i] = True
                    elif i == 0 or j == 0:
                        L.pon(x0 + i, y0 + j, t + (1 if L.r.random() < .88 else 0))
                    elif i == lado - 2 or j == lado - 2:
                        L.pon(x0 + i, y0 + j, t - 1)
                    else:
                        L.pon(x0 + i, y0 + j, t)
            for cx, cy in ((0, 0), (lado - 2, 0), (0, lado - 2), (lado - 2, lado - 2)):
                if L.r.random() < .55:
                    L.pon(x0 + cx, y0 + cy, 2)
            b.append((x0, y0, lado, lado))
            if (fx, fy) in talladas:
                espiral(L, x0, y0, lado - 1, 2)
            elif L.r.random() < .3:
                L.grieta(x0 + int(L.r.integers(3, 12)), y0, int(L.r.integers(5, 13)))
    L.manchas(90, (3, 8), -1)
    L.manchas(60, (2, 5), 1)
    musgo_en(L, b, .1, (1, 3), (3, 7))
    return L


def sand():
    """Arena con ondas del viento y granitos."""
    n = 64
    L = Lienzo(n, 61, ARENA, 2)
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    a = 2 * np.pi / n
    onda = np.sin(a * (3 * Y + 2.2 * np.sin(a * X) + 1.1 * np.sin(2 * a * X + 1)) * 1.0 + 0)
    L.t[onda > .55] = 3
    L.t[onda > .93] = 4
    L.t[onda < -.8] = 1
    L.manchas(40, (1, 3), 1)
    L.manchas(40, (1, 3), -1)
    for _ in range(10):
        x, y = L.r.integers(0, n, 2)
        L.pon(x, y, 0), L.pon(x, y - 1, 4)
    return L


def wood():
    """Tronco: vetas de arriba abajo con nudos."""
    n = 64
    L = Lienzo(n, 71, MADERA, 3)
    x = 0
    for w in reparte(L.r, n, 4, 8):
        t = 3 + int(L.r.choice([-1, 0, 0, 1]))
        L.t[:, [(x + i) % n for i in range(w)]] = t
        L.t[:, x % n] = np.minimum(5, t + 1)
        L.t[:, (x + w - 1) % n] = 1
        x += w
    for _ in range(46):
        x, y = L.r.integers(0, n, 2)
        d = int(L.r.choice([-1, 1]))
        for k in range(int(L.r.integers(5, 18))):
            L.mas(x, y + k, d)
    for _ in range(3):  # nudos
        x, y = L.r.integers(4, n - 4, 2)
        for dx, dy, t in ((0, -2, 1), (-1, -1, 1), (1, -1, 1), (-2, 0, 1), (2, 0, 1), (-1, 1, 1), (1, 1, 1), (0, 2, 4), (0, -1, 2), (-1, 0, 2), (0, 0, 0), (1, 0, 2), (0, 1, 3)):
            L.pon(x + dx, y + dy, t)
    return L


def woodplanks():
    """Tablas clavadas."""
    n = 64
    L = Lienzo(n, 73, MADERA, 4)
    b = hiladas(L, [16, 16, 16, 16], (64, 64), varia=(-1, 0, 0, 1), base=4)
    for _ in range(40):
        x, y = L.r.integers(0, n, 2)
        for k in range(int(L.r.integers(6, 22))):
            if not L.junta[y % n, (x + k) % n]:
                L.mas(x + k, y, -1)
    for i, (x0, y0, w, h) in enumerate(b):
        corte = int(L.r.integers(10, 54))
        for j in range(h - 1):
            L.pon(x0 + corte, y0 + j, 1), L.mas(x0 + corte + 1, y0 + j, 1)
        for dx in (-3, 4):
            for dy in (3, 11):
                L.pon(x0 + corte + dx, y0 + dy, 0), L.pon(x0 + corte + dx, y0 + dy - 1, 5)
    return L


def metal():
    """Placas con remaches y rayones; con color dorado son los adornos del templo."""
    n = 64
    L = Lienzo(n, 83, METAL, 3)
    for y0 in (0, 32):
        for x0 in (0, 32):
            t = 3 + (1 if (x0 + y0) % 64 else 0)
            for j in range(32):
                for i in range(32):
                    if i == 31 or j == 31:
                        v = 0
                    elif i == 0 or j == 0:
                        v = 5
                    elif i == 30 or j == 30:
                        v = t - 2
                    elif i in (1,) or j in (1,):
                        v = min(5, t + 1)
                    else:
                        v = t
                    L.pon(x0 + i, y0 + j, v)
            for k in range(6, 25):  # recuadro hundido
                L.pon(x0 + k, y0 + 6, 1), L.pon(x0 + 6, y0 + k, 1), L.pon(x0 + k, y0 + 24, 5), L.pon(x0 + 24, y0 + k, 5)
            for cx in (3, 27):
                for cy in (3, 27):
                    L.pon(x0 + cx, y0 + cy, 5), L.pon(x0 + cx + 1, y0 + cy, 4), L.pon(x0 + cx, y0 + cy + 1, 4), L.pon(x0 + cx + 1, y0 + cy + 1, 1)
    for _ in range(14):
        x, y = L.r.integers(0, n, 2)
        for k in range(int(L.r.integers(3, 7))):
            L.mas(x + k, y - k, 1)
    L.manchas(20, (2, 5), -1)
    return L


def corrodedmetal():
    L = metal()
    L.r = np.random.default_rng(91)
    for _ in range(26):
        x, y = L.r.integers(0, 64, 2)
        for _ in range(int(L.r.integers(10, 46))):
            L.color(x, y, OXIDO[int(L.r.choice([0, 1, 1, 2]))])
            x += L.r.integers(-1, 2)
            y += L.r.choice([-1, 0, 1, 1])
    return L


def fabric():
    """Tela: trama fina y dobleces."""
    n = 64
    L = Lienzo(n, 97, PIEDRA, 5)
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    L.t[(X + Y) % 4 == 0] = 4
    for x0, w in ((6, 5), (22, 7), (41, 4), (54, 6)):
        for i in range(w):
            L.t[:, (x0 + i) % n] -= 1 if i in (0, w - 1) else 2
        L.t[:, (x0 + w) % n] = 6
    L.t = np.clip(L.t, 1, 6)
    for _ in range(8):
        x, y = L.r.integers(0, n, 2)
        L.pon(x, y, 2), L.pon(x + 1, y, 2), L.pon(x, y + 1, 6)
    return L


def basalt():
    """Piedra negra en columnas."""
    n = 64
    L = Lienzo(n, 101, PIEDRA, 4)
    x = 0
    for w in reparte(L.r, n, 9, 15):
        y = int(L.r.integers(0, n))
        corte = 0
        while corte < n:
            h = int(min(n - corte, L.r.integers(18, 34)))
            if n - corte - h < 10:
                h = n - corte
            t = 4 + int(L.r.choice([-1, 0, 0, 1]))
            for j in range(h):
                for i in range(w):
                    v = 0 if i == w - 1 or j == h - 1 else t + 1 if i == 0 or j == 0 else t - 1 if i >= w - 3 else t
                    L.pon(x + i, y + corte + j, v)
            corte += h
        x += w
    L.manchas(30, (2, 6), -1)
    L.manchas(18, (2, 5), 1)
    return L


def ground():
    """Tierra con piedritas."""
    n = 64
    L = Lienzo(n, 103, ARENA, 2)
    L.manchas(70, (6, 22), -1)
    L.manchas(40, (4, 12), 1)
    for _ in range(18):
        x, y = L.r.integers(0, n, 2)
        w = int(L.r.integers(2, 4))
        for i in range(w):
            L.pon(x + i, y, 4), L.pon(x + i, y + 1, 3), L.pon(x + i, y + 2, 0)
    return L


def crackedlava():
    """Zona roja: placas quemadas con la lava asomando entre ellas. Devuelve también lo que brilla."""
    n = 128
    L = Lienzo(n, 113, LAVA, 3)
    # placas: cada cuadrito es de la semilla más cercana, con distancia de cubos para que salgan esquinadas
    k = 26
    P = L.r.integers(0, n, (k, 2))
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    D = []
    for px, py in P:
        dx, dy = np.abs(X - px), np.abs(Y - py)
        dx, dy = np.minimum(dx, n - dx), np.minimum(dy, n - dy)
        D.append(np.maximum(dx, dy) + .45 * np.minimum(dx, dy))
    D = np.array(D) + L.r.random((k, 1, 1)) * 3
    D += np.repeat(np.repeat(L.r.random((1, n // 2, n // 2)) * 1.6, 2, 1), 2, 2)  # orillas mordidas
    o = np.sort(D, 0)
    quien, borde = np.argmin(D, 0), o[1] - o[0]
    tono = L.r.choice([2, 3, 3, 4], k)
    L.t = tono[quien]
    arriba, izq = np.roll(borde, 1, 0), np.roll(borde, 1, 1)
    raja = borde < 1.5
    L.t[(np.roll(raja, 1, 0) | np.roll(raja, 1, 1)) & ~raja] += 1
    L.t[(np.roll(raja, -1, 0) | np.roll(raja, -1, 1)) & ~raja] -= 1
    L.junta = raja
    L.manchas(80, (3, 9), -1)
    L.manchas(46, (2, 6), 1)
    L.t = np.clip(L.t, 0, 5)
    viva = np.zeros((n, n))
    # sólo brilla parte de las rajas: tramos vivos y tramos apagados
    calor = np.zeros((n, n))
    for _ in range(9):
        px, py = L.r.integers(0, n, 2)
        dx, dy = np.abs(X - px), np.abs(Y - py)
        dx, dy = np.minimum(dx, n - dx), np.minimum(dy, n - dy)
        calor = np.maximum(calor, 1 - np.hypot(dx, dy) / L.r.integers(16, 34))
    for y in range(n):
        for x in range(n):
            if raja[y, x]:
                c = calor[y, x] + (.25 if borde[y, x] < .6 else 0)
                if c > .55:
                    L.color(x, y, (1, .93, .55)); viva[y, x] = 1
                elif c > .28:
                    L.color(x, y, (1, .62, .22)); viva[y, x] = .7
                elif c > .08:
                    L.color(x, y, (.95, .34, .14)); viva[y, x] = .4
                else:
                    L.pon(x, y, 0)
    L.brilla = viva
    return L


TODAS = {"Slate": slate, "Cobblestone": cobblestone, "Limestone": limestone, "Marble": marble, "Rock": rock, "Grass": grass,
         "Sandstone": sandstone, "Sand": sand, "Wood": wood, "WoodPlanks": woodplanks, "Metal": metal, "CorrodedMetal": corrodedmetal,
         "Fabric": fabric, "Basalt": basalt, "Ground": ground, "CrackedLava": crackedlava}
# un color de pieza real del mapa para la hoja de muestra
MUESTRA = {"Slate": (120, 112, 98), "Cobblestone": (205, 182, 135), "Limestone": (205, 182, 135), "Marble": (168, 158, 136), "Rock": (120, 112, 98),
           "Grass": (142, 138, 88), "Sandstone": (186, 150, 104), "Sand": (214, 174, 112), "Wood": (149, 121, 93), "WoodPlanks": (128, 90, 62),
           "Metal": (244, 184, 70), "CorrodedMetal": (149, 107, 69), "Fabric": (122, 16, 22), "Basalt": (88, 79, 95), "Ground": (72, 62, 54), "CrackedLava": (230, 230, 230)}


# Agua (material Glacier en el juego): casi blanca, tirando a azul en las sombras; el juego la tiñe con el color de la pieza.
AGUA = [(.54, .64, .76), (.67, .76, .85), (.79, .86, .915), (.89, .94, .965), (1, 1, 1)]


def glacier():
    """Agua oscura y quieta: manchas grandes y suaves en cuatro tonos y algún reflejo corto. Sin espuma ni crestas (ésas van en Olas.png)."""
    n = 128
    L = Lienzo(n, 131, AGUA, 2)
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    X, Y = (X // 2) * 2 + 1, (Y // 2) * 2 + 1          # manchas en cuadros de 2: orillas gordas
    a = 2 * np.pi / n
    # ondas largas que dan la vuelta completa (frecuencias enteras): no hay costura
    f = (np.sin(a * (2 * Y + 9 * np.sin(a * X) + 5 * np.sin(2 * a * X + 1.3)))
         + 0.8 * np.sin(a * (3 * Y - X) + 2.5 * np.sin(a * 2 * X + 0.6))
         + 0.6 * np.sin(a * (X + 5 * Y) + 1.9 * np.sin(a * 3 * Y + 2.0) + 0.9)
         + 0.45 * np.sin(a * (4 * X - 2 * Y) + 2.1))
    L.t[:] = 2
    L.t[f > 0.75] = 3
    L.t[f < -0.55] = 1
    L.t[f < -1.55] = 0
    # las manchas más anchas a lo ancho que a lo alto: orillas con dientes cortos
    for _ in range(46):
        x, y = L.r.integers(0, n, 2)
        t = int(L.t[y, x])
        for i in range(int(L.r.integers(3, 8))):
            L.pon(x + i, y, t)
    L.manchas(26, (2, 5), -1)
    L.manchas(16, (2, 4), 1)
    L.t = np.clip(L.t, 0, 3)
    # reflejos: rayitas cortas sobre lo más claro
    hechos = 0
    while hechos < 22:
        x, y = L.r.integers(0, n, 2)
        if L.t[y, x] != 3:
            continue
        w = int(L.r.integers(3, 7))
        for i in range(w):
            L.pon(x + i, y, 4)
        L.pon(x + w, y + 1, 4) if L.r.random() < .4 else None
        hechos += 1
    return L


TODAS["Glacier"] = glacier
MUESTRA["Glacier"] = (24, 84, 108)


# --- El Valle del Coloso Dormido: nieve, hielo del lago y hielo viejo. De 16 studs los tres. ---
NIEVE = [(.80, .85, .95), (.85, .89, .965), (.90, .93, .98), (.95, .965, .99), (1, 1, 1)]
HIELO = [(.50, .65, .82), (.60, .74, .88), (.69, .81, .92), (.78, .87, .95), (.88, .94, .98), (1, 1, 1)]
VIEJO = [(.66, .74, .87), (.74, .81, .91), (.81, .87, .94), (.875, .92, .965), (.94, .96, .985), (1, 1, 1)]


def _ruido_p(r, n, celdas):
    """Ruido suave que da la vuelta completa (sin costura): una rejilla de azar agrandada con curva."""
    g = r.random((celdas, celdas))
    u = np.arange(n) * celdas / n
    i, f = u.astype(int), u % 1
    f = f * f * (3 - 2 * f)
    a, b = g[i % celdas], g[(i + 1) % celdas]
    filas = a * (1 - f[:, None]) + b * f[:, None]
    return filas[:, i % celdas] * (1 - f[None]) + filas[:, (i + 1) % celdas] * f[None]


def _placas(r, n, k, cubo=0.0, mordida=0.0):
    """Placas por semilla más cercana, dando la vuelta. Devuelve de quién es cada cuadrito y qué tan cerca está la junta."""
    P = r.integers(0, n, (k, 2))
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    D = []
    for px, py in P:
        dx, dy = np.abs(X - px), np.abs(Y - py)
        dx, dy = np.minimum(dx, n - dx), np.minimum(dy, n - dy)
        D.append(np.hypot(dx, dy) * (1 - cubo) + (np.maximum(dx, dy) + .45 * np.minimum(dx, dy)) * cubo)
    D = np.array(D) + r.random((k, 1, 1)) * 4
    if mordida:
        D += np.repeat(np.repeat(r.random((1, n // 2, n // 2)) * mordida, 2, 1), 2, 2)
    o = np.sort(D, 0)
    return np.argmin(D, 0), o[1] - o[0], P


def snow():
    """Nieve: montoncitos suaves con su sombra azulada abajo a la derecha y su filo claro arriba a la izquierda, surcos de viento y brillos."""
    n = 128
    L = Lienzo(n, 151, NIEVE, 3)
    r = L.r
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    # ondulaciones grandes, apenas un tono abajo: que no sea una plasta
    L.manchas(26, (20, 60), -1)                                   # hondonadas chicas, apenas un tono abajo
    L.t = np.clip(L.t, 2, 3)
    # montoncitos: más anchos que altos, repartidos sin encimarse mucho
    hechos, puestos = [], 0
    while puestos < 34:
        cx, cy = r.integers(0, n, 2)
        rx = int(r.integers(6, 14)); ry = max(3, int(rx * r.uniform(.45, .65)))
        if any(min(abs(cx - a), n - abs(cx - a)) < (rx + b) * .9 and min(abs(cy - c_), n - abs(cy - c_)) < (ry + d) * 1.3 for a, c_, b, d in hechos):
            continue
        hechos.append((cx, cy, rx, ry)); puestos += 1
        dx = (X - cx + n // 2) % n - n // 2; dy = (Y - cy + n // 2) % n - n // 2
        u, v = dx / rx, dy / ry
        d = np.hypot(u, v); lado = (u + v * 1.25) / 1.6          # > 0 abajo a la derecha
        dentro = d <= 1
        L.t[dentro] = 3
        L.t[dentro & (lado < -.45) & (d > .42)] = 4               # filo claro
        L.t[dentro & (lado > .50) & (d > .50)] = 2                # panza en sombra
        L.t[dentro & (lado > .70) & (d > .72)] = 1
        fuera = (np.hypot((dx - 1.5) / (rx + 1), (dy - 1.5) / (ry + 1)) <= 1) & ~dentro & (lado > .2)
        L.t[fuera] = np.minimum(L.t[fuera], 2)                    # su sombra en el piso
    # surcos de viento: rayitas cortas, casi acostadas, con su filo claro arriba
    for _ in range(34):
        x, y = r.integers(0, n, 2)
        for i in range(int(r.integers(5, 12))):
            L.pon(x + i, y, 2); L.pon(x + i, y - 1, 4)
            if r.random() < .22:
                y += 1
    # brillos: cuadritos blancos sueltos sobre lo claro, pocos
    q = 0
    while q < 46:
        x, y = r.integers(0, n, 2)
        if L.t[y, x] == 3:
            L.pon(x, y, 4); q += 1
    return L


def ice():
    """Lago congelado: placas grandes con grietas blancas que se ramifican, vetas claras en diagonal, burbujas en grupitos y zonas hondas."""
    n = 128
    L = Lienzo(n, 163, HIELO, 2)
    r = L.r
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    quien, borde, P = _placas(r, n, 6)
    L.t[:] = 2
    hondo = _ruido_p(r, n, 8) * .6 + _ruido_p(r, n, 13) * .4      # zonas hondas: más oscuras, en dos escalones
    L.t[hondo < .40] -= 1
    # vetas en diagonal, como los rayos del bloque del coloso: en manojos de dos o tres
    veta = np.zeros((n, n), bool)
    for _ in range(18):
        x, y = r.integers(0, n, 2)
        for k in range(int(r.integers(2, 4))):
            largo, x0, y0 = int(r.integers(10, 30)), x + k * int(r.integers(4, 8)), y + int(r.integers(-3, 4))
            for i in range(largo):
                veta[(y0 - i) % n, (x0 + i) % n] = veta[(y0 - i) % n, (x0 + i + 1) % n] = True
    L.t[veta] += 1
    # grietas: las juntas de las placas, blancas, con un cuadrito de sombra debajo
    raja = (quien != np.roll(quien, 1, 0)) | (quien != np.roll(quien, 1, 1))   # un hilo de un cuadrito: sin cuñas
    L.junta = raja.copy()
    bajo = np.roll(raja, 1, 0) & ~raja
    L.t[bajo] = np.maximum(L.t[bajo] - 1, 0)
    L.t[raja] = 5
    # ramitas: salen de una grieta y se meten a la placa en diagonal, se bifurcan y se acaban antes de tocar otra
    ys, xs = np.nonzero(raja)
    for _ in range(44):
        i = int(r.integers(0, len(xs))); x, y = int(xs[i]), int(ys[i])
        dx, dy = int(r.choice([-1, 1])), int(r.choice([-1, 1]))
        ramas = [(x, y, dx, dy, int(r.integers(12, 34)))]
        while ramas:
            x, y, dx, dy, largo = ramas.pop()
            for k in range(largo):
                x += dx if r.random() < .8 else 0
                y += dy if r.random() < .62 else 0
                if k > 2 and L.junta[(y + dy) % n, (x + dx) % n]:
                    break
                if not L.junta[y % n, x % n]:
                    L.pon(x, y, 5 if k < largo * .6 else 4); L.junta[y % n, x % n] = True
                if k == largo // 2 and largo > 9 and r.random() < .6:
                    ramas.append((x, y, dx, -dy if r.random() < .5 else 0 or dy, largo // 2))
    # burbujas atrapadas: grupitos de puntos claros con su sombrita
    for _ in range(13):
        x, y = r.integers(0, n, 2)
        for _ in range(int(r.integers(3, 7))):
            bx, by = x + int(r.integers(-5, 6)), y + int(r.integers(-4, 5))
            if L.junta[by % n, bx % n] or L.junta[(by + 1) % n, (bx + 1) % n]:
                continue
            L.pon(bx, by, 5); L.mas(bx + 1, by + 1, -1)
            if r.random() < .35:
                L.pon(bx + 1, by, 4)
    return L


def salt():
    """Hielo viejo y opaco (material Salt): caras facetadas grandes en escalones, con nieve metida en las juntas."""
    n = 128
    L = Lienzo(n, 173, VIEJO, 2)
    r = L.r
    X, Y = np.meshgrid(np.arange(n), np.arange(n))
    quien, borde, P = _placas(r, n, 8, cubo=1.0, mordida=1.2)
    k = len(P)
    tono = r.choice([2, 2, 3], k)
    L.t = tono[quien]
    # cada bloque se parte en dos caras por una diagonal que pasa por su centro: una más clara que la otra
    px, py = P[quien, 0], P[quien, 1]
    dx = (X - px + n // 2) % n - n // 2; dy = (Y - py + n // 2) % n - n // 2
    inc = r.choice([-1.0, -.5, .5, 1.0], k)[quien]
    cara = (dy - dx * inc + r.integers(-4, 5, k)[quien]) < 0
    L.t[cara] += 1
    cara2 = (dy + dx * inc * .6 - 9 - r.integers(0, 8, k)[quien]) > 0                # otra faceta, abajo: en sombra
    L.t[cara2] -= 1
    arista = cara & ~np.roll(cara, 1, 0)                           # la arista entre las dos caras, un hilo de luz
    L.t[arista & (borde > 3)] += 1
    # escalón: luz en la orilla de arriba a la izquierda, sombra en la de abajo a la derecha
    junta = borde < 1.5
    L.junta = junta
    L.t[(np.roll(junta, 1, 0) | np.roll(junta, 1, 1)) & ~junta] += 1
    som = (np.roll(junta, -1, 0) | np.roll(junta, -1, 1) | np.roll(junta, -2, 0)) & ~junta
    L.t[som] -= 1
    L.t = np.clip(L.t, 0, 4)
    # nieve en las juntas: blanca, más gorda a ratos, con su sombra azul abajo
    gorda = _ruido_p(r, n, 8)
    nieve = junta | ((borde < 3.4) & (gorda > .5))
    L.t[np.roll(nieve, 1, 0) & ~nieve] = np.maximum(L.t[np.roll(nieve, 1, 0) & ~nieve] - 1, 0)
    L.t[nieve] = 5
    L.t[nieve & np.roll(~nieve, -1, 0) & (gorda < .5)] = 4
    L.junta = nieve
    L.manchas(26, (4, 10), -1)
    L.manchas(18, (3, 7), 1)
    L.t = np.where(nieve, L.t, np.clip(L.t, 0, 4))
    return L


TODAS.update({"Snow": snow, "Ice": ice, "Salt": salt})
MUESTRA.update({"Snow": (176, 194, 226), "Ice": (118, 190, 228), "Salt": (158, 198, 234)})


def main():
    SAL.mkdir(parents=True, exist_ok=True)
    pide = sys.argv[1:] or list(TODAS)
    datos = json.loads((SAL / "baldosas.json").read_text()) if (SAL / "baldosas.json").exists() else {}
    for nombre in pide:
        L = TODAS[nombre]()
        L.imagen().save(SAL / f"{nombre}.png", optimize=True)
        d = {"studs": L.n * CUADRITO}
        if hasattr(L, "brilla"):
            Image.fromarray((L.brilla * 255).astype("uint8"), "L").resize((512, 512), Image.NEAREST).save(SAL / f"{nombre}_brilla.png", optimize=True)
            d["brilla"] = True
        datos[nombre] = d
    (SAL / "baldosas.json").write_text(json.dumps(datos, indent=1))
    # hoja: cada una a 16 studs de lado, con el color de una pieza del mapa
    lado, col = 384, 4
    hoja = Image.new("RGB", (lado * col, lado * -(-len(TODAS) // col)), (16, 18, 30))
    for i, nombre in enumerate(TODAS):
        if not (SAL / f"{nombre}.png").exists():
            continue
        im = Image.open(SAL / f"{nombre}.png").convert("RGB")
        studs = datos[nombre]["studs"]
        k = int(round(16 / studs))
        t = im.resize((lado // k, lado // k), Image.BOX if k > 1 else Image.BOX)
        g = Image.new("RGB", (lado, lado))
        for a in range(k):
            for b in range(k):
                g.paste(t, (a * (lado // k), b * (lado // k)))
        a = np.asarray(g) / 255 * np.array(MUESTRA[nombre]) / 255
        if datos[nombre].get("brilla"):
            m = np.asarray(Image.open(SAL / f"{nombre}_brilla.png").resize((lado, lado), Image.BOX)) / 255
            a = a * (1 + m[..., None] * 1.2)
        hoja.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")), ((i % col) * lado, (i // col) * lado))
    hoja.save(SAL / "hoja.jpg", quality=92)
    print("hechas:", ", ".join(pide))


if __name__ == "__main__":
    main()
