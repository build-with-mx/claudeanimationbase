"""La pantalla de carga: el titulo del juego, letra por letra, y el fondo sacado de una foto del propio juego.

    python portada.py <salida> [<foto.png>]   ->  PortadaTitulo.png (y Portada.png si se da la foto)
    python portada.py retoca <portada.png>…   ->  las de la página del juego: el cielo de noche y el agua con ondas

La foto es la vista pruebas/vistas/portada.luau con --dato escena=carga y ESCALA=2.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

LETRAS = {
    'C': '.#########/##########/###....###/###.....##/###......./###......./###......./###......./###.....##/###....###/##########/.#########',
    'A': '..######../.########./####..####/###....###/###....###/###....###/##########/##########/###....###/###....###/###....###/###....###',
    'Z': '##########/##########/##.....###/......####/.....####./....####../...####.../..####..../.####...../###.....##/##########/##########',
    'D': '########../#########./###...####/###....###/###....###/###....###/###....###/###....###/###....###/###...####/#########./########..',
    'O': '.########./##########/###....###/###....###/###....###/###....###/###....###/###....###/###....###/###....###/##########/.########.',
    'R': '#########./##########/###....###/###....###/###....###/###...####/#########./########../###.####../###..####./###...####/###....###',
    'E': '##########/##########/###.....##/###......./###..##.../#######.../#######.../###..##.../###......./###.....##/##########/##########',
    'S': '.#########/##########/###.....##/###......./####....../.########./..########/......####/.......###/##.....###/##########/#########.',
    'L': '####....../####....../.###....../.###....../.###....../.###....../.###....../.###....../.###....##/.###....##/##########/##########',
    'I': '######/######/.####./.####./.####./.####./.####./.####./.####./.####./######/######',
    'Q': '.########./##########/###....###/###....###/###....###/###....###/###....###/###.##.###/###.######/###..#####/##########/.######.##',
    'U': '####..####/####..####/.##....##./###....###/###....###/###....###/###....###/###....###/###....###/####..####/##########/.########.',
}
LETRAS['U'] = '###....###/###....###/###....###/###....###/###....###/###....###/###....###/###....###/###....###/####..####/##########/.########.'
TINTA = (24, 14, 34)
SOMBRA = (58, 22, 60)
# de arriba a abajo: el oro viejo del guardián
ORO = [(255, 250, 206), (255, 232, 130), (255, 210, 78), (246, 182, 52), (224, 146, 42), (190, 106, 40), (146, 72, 40)]
MUSGO = [(170, 226, 92), (104, 176, 64), (58, 124, 58), (30, 78, 50)]
TURQ = [(240, 255, 250), (150, 255, 236), (64, 224, 208), (24, 150, 160), (14, 84, 108)]


def palabra(t, hueco, k):
    """La máscara de una palabra, con cada cuadro del dibujo de k×k."""
    trozos = []
    for i, c in enumerate(t):
        m = np.array([[x == '#' for x in r] for r in LETRAS[c].split('/')])
        trozos.append(m)
        if i < len(t) - 1:
            trozos.append(np.zeros((12, hueco), bool))
    m = np.concatenate(trozos, 1)
    return np.kron(m, np.ones((k, k), bool))


def corre(m, dy, dx):
    o = np.zeros_like(m)
    H, W = m.shape
    o[max(0, dy):H + min(0, dy), max(0, dx):W + min(0, dx)] = m[max(0, -dy):H + min(0, -dy), max(0, -dx):W + min(0, -dx)]
    return o


def crece(m, n):
    for _ in range(n):
        m = m | corre(m, 1, 0) | corre(m, -1, 0) | corre(m, 0, 1) | corre(m, 0, -1)
    return m


class Lienzo:
    def __init__(self, w, h):
        self.a = np.zeros((h, w, 4), np.uint8)

    def pon(self, m, color, alfa=255):
        self.a[m] = (*color, alfa)


def letras(L, m, azar, musgo=True):
    """Pinta una palabra como piedra dorada: canto claro arriba y a la izquierda, oscuro abajo, grietas y musgo."""
    H, W = m.shape
    ys = np.where(m.any(1))[0]
    y0, y1 = ys[0], ys[-1]
    yy = np.mgrid[0:H, 0:W][0]
    dentro = m & corre(m, 1, 0) & corre(m, -1, 0) & corre(m, 0, 1) & corre(m, 0, -1)
    f = (yy - y0) / max(1, y1 - y0)
    trama = ((np.mgrid[0:H, 0:W].sum(0)) % 2) * 0.05
    paso = np.clip(((f + trama) * 5.2).astype(int) + 1, 1, 5)
    for i in range(1, 6):
        L.pon(m & (paso == i), ORO[i])
    arriba, izq = m & ~corre(m, 1, 0), m & ~corre(m, 0, 1)
    abajo, der = m & ~corre(m, -1, 0), m & ~corre(m, 0, -1)
    L.pon(izq, ORO[1])
    L.pon(der, ORO[5])
    L.pon(abajo, ORO[6])
    L.pon(corre(abajo, -1, 0) & dentro, ORO[5])
    L.pon(arriba, ORO[0])
    # grietas: quebradas cortas que bajan
    for _ in range(W // 16):
        x, y = azar.integers(0, W), azar.integers(y0, y1 - 4)
        for _ in range(azar.integers(4, 9)):
            if 0 <= x < W and 0 <= y < H and dentro[y, x]:
                L.a[y, x] = (*ORO[6], 255)
                if x + 1 < W and dentro[y, x + 1]:
                    L.a[y, x + 1] = (*ORO[2], 255)
            y += 1
            x += azar.integers(-1, 2)
    if musgo:
        x = 0
        while x < W:
            if azar.random() < 0.34:
                for q in range(x, min(W, x + azar.integers(4, 11))):
                    c = np.where(arriba[:, q])[0]
                    if len(c):
                        cae = int(azar.integers(1, 4)) + (2 if azar.random() < 0.2 else 0)
                        for k in range(cae):
                            if c[0] + k < H and m[c[0] + k, q]:
                                L.a[c[0] + k, q] = (*MUSGO[min(k, 2)], 255)
                x += 14
            x += 5


def nucleo(L, x, y, w, h):
    """El corazón del guardián dentro de la O: un cuadro que brilla."""
    for k, t in enumerate([4, 3, 2, 1]):
        if w - 2 * k > 0 and h - 2 * k > 0:
            L.a[y + k:y + h - k, x + k:x + w - k] = (*TURQ[t], 255)
    cx, cy = x + w // 2, y + h // 2
    L.a[cy - 2:cy + 2, cx - 1:cx + 1] = (*TURQ[0], 255)


def titulo():
    azar = np.random.default_rng(7)
    K = 2
    uno, dos, de = palabra('CAZADORES', 1, K), palabra('RELIQUIAS', 2, K), palabra('DE', 1, 1)
    M = 8
    W = max(uno.shape[1], dos.shape[1]) + 2 * M
    W += W % 2
    y1, yd, y2 = M, M + 24 + 6, M + 24 + 6 + 12 + 6
    H = y2 + 24 + M + 3
    m = np.zeros((H, W), bool)
    capas = []
    for x, y in ((uno, y1), (de, yd), (dos, y2)):
        c = np.zeros_like(m)
        h, w = x.shape
        c[y:y + h, (W - w) // 2:(W - w) // 2 + w] = x
        capas.append(c)
        m |= c
    # las dos varas a los lados del «DE»
    vara = np.zeros_like(m)
    medio = yd + 6
    lado = (W - de.shape[1]) // 2
    for y, a in ((medio - 1, 0), (medio, 0)):
        vara[y, M + 14 + a:lado - 8] = True
        vara[y, lado + de.shape[1] + 8:W - M - 14 - a] = True
    for x in (lado - 12, W - lado + 11, M + 13, W - M - 14):  # sus remates en rombo
        for d in range(-3, 4):
            vara[medio - 1 + d if d < 0 else medio + d - 1, x - (3 - abs(d)):x + (3 - abs(d)) + 1] = True
    m |= vara
    L = Lienzo(W, H)
    borde = crece(m, 2)
    L.pon(corre(borde, 3, 0), SOMBRA)
    L.pon(borde, TINTA)
    for c in capas:
        letras(L, c, azar, musgo=c is not capas[1])
    L.pon(vara, ORO[3])
    L.pon(vara & ~corre(vara, 1, 0), ORO[1])
    L.pon(vara & ~corre(vara, -1, 0), ORO[5])
    # la O de CAZADORES es la sexta letra: de la columna 5·11 a la 5·11+10
    x = (W - uno.shape[1]) // 2 + (5 * 11 + 3) * K
    nucleo(L, x, y1 + 2 * K, 4 * K, 8 * K)
    return L.a


CELESTE = (101, 191, 227)  # el cielo liso de las fotos


def retoca(a, k=4):
    """Lo que la foto deja liso: el cielo de día que se cuela entre las piedras se vuelve noche, y el agua lleva ondas. `k`: puntos por cuadro."""
    azar = np.random.default_rng(7)
    alto, ancho = a.shape[:2]

    def en_cuadros(n, m):
        r = azar.random((alto // (k * n) + 2, ancho // (k * m) + 2))
        return np.kron(r, np.ones((k * n, k * m)))[:alto, :ancho]
    cielo = np.abs(a - np.array(CELESTE) / 255).max(2) < 0.06
    noche = np.array([[10, 17, 46], [15, 25, 62], [22, 36, 80], [32, 50, 98]]) / 255
    if cielo.any():
        y = np.nonzero(cielo.any(1))[0]
        f = np.clip((np.arange(alto) - y[0]) / max(1, y[-1] - y[0]), 0, 1)[:, None] * 2.6 + en_cuadros(1, 4) * 1.2 - 0.3
        a[cielo] = noche[np.clip(np.round(f), 0, 3).astype(int)][cielo]
        estrella = (en_cuadros(1, 1) > 0.975) & cielo & (np.arange(alto)[:, None] % k < k // 2) & (np.arange(ancho)[None, :] % k < k // 2)
        a[estrella] = np.array([214, 226, 255]) / 255
    agua = (a[..., 0] < 0.09) & (a[..., 1] > 0.5) & (a[..., 1] < 0.68) & (a[..., 2] > 0.5) & (a[..., 2] < 0.7)
    onda = en_cuadros(1, 5)
    a[agua & (onda > 0.86)] = np.array([72, 204, 196]) / 255
    a[agua & (onda < 0.16)] = np.array([0, 122, 138]) / 255


def fondo(ruta):
    """La foto a 1024×576, con menos colores y la izquierda en penumbra, para que ahí se lean el título y la barra."""
    im = Image.open(ruta).convert('RGB')
    w, h = im.size
    alto = round(w * 9 / 16)
    im = im.crop((0, (h - alto) // 2, w, (h - alto) // 2 + alto)).resize((1024, 576), Image.BOX)
    a = np.asarray(im).astype(float) / 255
    retoca(a)
    gris = a.mean(2, keepdims=True)
    a = np.clip(gris + (a - gris) * 1.12, 0, 1)
    xx = np.linspace(0, 1, 1024)[None, :, None]
    yy = np.linspace(0, 1, 576)[:, None, None]
    # en escalones, como el resto del dibujo
    sombra = 0.74 * np.clip((0.62 - xx) / 0.40, 0, 1) ** 1.1 * (1 - 0.35 * np.clip((yy - 0.72) / 0.28, 0, 1))
    sombra = np.round(sombra * 24) / 24
    noche = np.array([0.055, 0.045, 0.135])
    a = a * (1 - sombra) + noche * sombra
    im = Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8))
    return im.quantize(224, method=Image.MEDIANCUT, dither=Image.NONE)


if __name__ == '__main__':
    if sys.argv[1] == 'retoca':  # las portadas de la página del juego, en su mismo archivo
        for ruta in sys.argv[2:]:
            a = np.asarray(Image.open(ruta).convert('RGB')).astype(float) / 255
            retoca(a, max(4, round(a.shape[1] / 256)))
            Image.fromarray((np.clip(a, 0, 1) * 255).round().astype(np.uint8)).save(ruta, optimize=True)
        sys.exit()
    sal = Path(sys.argv[1])
    t = titulo()
    k = 1024 // t.shape[1]
    im = Image.fromarray(np.kron(t, np.ones((k, k, 1), np.uint8)))
    im.save(sal / 'PortadaTitulo.png')
    print('PortadaTitulo', im.size, 'cuadro de', k)
    if len(sys.argv) > 2:
        f = fondo(sys.argv[2])
        f.save(sal / 'Portada.png')
        print('Portada', f.size)
