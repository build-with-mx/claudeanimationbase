"""Las imagenes publicas del juego: el icono, las portadas y las de los dos pases.

    python pases.py <carpeta de los dibujos> <carpeta de las fotos> <salida>

- Los pases (512 x 512) se arman aqui con los dibujos del propio juego, en un lienzo de 64 x 64 puntos ampliado x8.
- El icono y las portadas son fotos de la vista pruebas/vistas/portada.luau, tomadas con ESCALA=2; aqui solo se dejan a su medida.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

N = 64
Y, X = np.mgrid[0:N, 0:N].astype(float)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
TRAMA = np.tile(BAYER, (N // 4, N // 4))
TINTA = (12, 10, 26)


def tonos(v, escala):
    """v de 0 a 1 -> color de la escala, con tramado en los cambios."""
    n = len(escala) - 1
    k = np.clip(np.floor(np.clip(v, 0, 1) * n + TRAMA), 0, n).astype(int)
    return np.array(escala, float)[k]


def chico(im):
    """Quita la ampliacion con la que se guardan los dibujos del juego."""
    a = np.asarray(im)
    for k in (8, 4, 3, 2):
        if a.shape[0] % k == 0 and all((a[i::k, j::k] == a[::k, ::k]).all() for i in range(k) for j in range(k)):
            return Image.fromarray(a[::k, ::k])
    return im


def cuadro(carpeta, nombre, i, veces=4):
    im = Image.open(Path(carpeta) / f"{nombre}.png").convert("RGBA")
    lado = im.width // veces
    return chico(im.crop(((i % veces) * lado, (i // veces) * lado, (i % veces + 1) * lado, (i // veces + 1) * lado)))


def solo_lo_grande(im):
    """Deja solo la figura principal: fuera chispas sueltas."""
    a = np.asarray(im).copy()
    libre = a[..., 3] > 90
    mejor, visto = None, np.zeros(libre.shape, bool)
    for j, i in zip(*np.nonzero(libre)):
        if visto[j, i]:
            continue
        pila, trozo = [(j, i)], []
        visto[j, i] = True
        while pila:
            y, x = pila.pop()
            trozo.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    q = (y + dy, x + dx)
                    if 0 <= q[0] < libre.shape[0] and 0 <= q[1] < libre.shape[1] and libre[q] and not visto[q]:
                        visto[q] = True
                        pila.append(q)
        if mejor is None or len(trozo) > len(mejor):
            mejor = trozo
    queda = np.zeros(libre.shape, bool)
    for q in mejor:
        queda[q] = True
    a[~queda] = 0
    return Image.fromarray(a)


def pega(L, im, cx, cy, tenue=1.0, tinte=None):
    a = np.asarray(im, float)
    h, w = a.shape[:2]
    x0, y0 = round(cx - w / 2), round(cy - h / 2)
    for j in range(max(0, -y0), min(h, N - y0)):
        for i in range(max(0, -x0), min(w, N - x0)):
            if a[j, i, 3] > 90:
                c = a[j, i, :3] * tenue
                if tinte is not None:
                    c = c * .35 + np.array(tinte) * .65
                L[y0 + j, x0 + i] = c


def borde(L, claro, hondo):
    """Marco de metal de tres puntos, con remaches en las esquinas."""
    m = np.minimum.reduce([X, Y, N - 1 - X, N - 1 - Y])
    L[m == 0] = TINTA
    L[m == 1] = claro
    L[m == 2] = TINTA
    L[m == 3] = np.array(hondo)
    for cx in (2, N - 3):
        for cy in (2, N - 3):
            d = np.maximum(np.abs(X - cx), np.abs(Y - cy))
            L[d <= 3] = TINTA
            L[d <= 2] = claro
            L[d <= 1] = np.array(claro) * .62
            L[d <= 0] = TINTA


def silueta(m):
    g = m.copy()
    g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
    return g


def katana(L, a, b, curva):
    """Katana de a (mango) a b (punta); el filo queda del lado de abajo."""
    a, b = np.array(a, float), np.array(b, float)
    u = (b - a) / np.linalg.norm(b - a)
    v = np.array([-u[1], u[0]])
    s = (X - a[0]) * u[0] + (Y - a[1]) * u[1]
    largo = np.linalg.norm(b - a)
    guarda = largo * .25
    k = np.clip((s - guarda) / (largo - guarda), 0, 1)
    t = (X - a[0]) * v[0] + (Y - a[1]) * v[1] + curva * k * k
    ancho = 2.1 * np.clip((largo - s) / 7.0, 0, 1) ** .55
    hoja = (s > guarda) & (s < largo) & (np.abs(t) <= ancho)
    mango = (s > 0) & (s <= guarda - 1) & (np.abs(t) < 1.6)
    disco = (np.abs(s - guarda) < 1.1) & (np.abs(t) < 4.0)
    pomo = (np.abs(s + .5) < 1.6) & (np.abs(t) < 2.6)
    todo = hoja | mango | disco | pomo
    tinta = silueta(todo)
    luz = silueta(tinta)
    halo = silueta(luz)
    L[halo] = L[halo] * .3 + np.array((30, 210, 160)) * .7
    L[luz] = (170, 255, 226)
    L[tinta] = TINTA
    r = t / np.maximum(ancho, .5)
    acero = np.zeros(L.shape)
    acero[:] = (178, 192, 222)
    acero[r < -.3] = (104, 116, 160)
    acero[r > .3] = (236, 244, 255)
    acero[r > .72] = (64, 230, 172)
    L[hoja] = acero[hoja]
    L[hoja & (np.abs((s % 13) - 6 - t * .8) < .8) & (r < .72)] = (255, 255, 255)
    L[disco | pomo] = (222, 150, 44)
    L[(disco | pomo) & (t < -.6)] = (255, 220, 118)
    L[disco & (t > 2.6)] = (152, 88, 34)
    L[mango] = (16, 84, 74)
    L[mango & (((s + t) % 4) < 1.4)] = (240, 236, 214)


def nube(semilla, celdas):
    """Ruido suave de 0 a 1."""
    rng = np.random.default_rng(semilla)
    g = rng.random((celdas + 2, celdas + 2))
    x, y = X / N * celdas, Y / N * celdas
    i, j = x.astype(int), y.astype(int)
    fx, fy = x - i, y - j
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    return (g[j, i] * (1 - fx) + g[j, i + 1] * fx) * (1 - fy) + (g[j + 1, i] * (1 - fx) + g[j + 1, i + 1] * fx) * fy


def katana_del_dragon(carpeta):
    """El dragon de jade con la katana entre los dientes."""
    d = np.hypot(X - 32, Y - 27)
    L = tonos(1.05 - d / 42, [(7, 12, 28), (8, 24, 44), (8, 44, 62), (10, 74, 82), (16, 104, 100)])
    cabeza = cuadro(carpeta, "EstDragonCabeza", 9)
    pega(L, cabeza, 32, 25)
    dientes = L.copy()
    katana(L, (7, 53), (59, 33), 7.0)
    colmillo = (dientes.min(axis=2) > 200) & (Y > 29) & (Y < 41)
    L[colmillo] = dientes[colmillo]
    borde(L, (248, 203, 74), (24, 120, 104))
    return L


def poder_del_cosmos(carpeta):
    d = np.hypot(X - 32, (Y - 31) * 1.1)
    v = 1.0 - d / 44 + (nube(5, 4) - .5) * .55 + (nube(8, 9) - .5) * .25
    L = tonos(v, [(8, 6, 26), (18, 10, 48), (36, 16, 84), (64, 26, 128), (104, 44, 176), (176, 62, 200)])
    rng = np.random.default_rng(11)
    for _ in range(60):
        x, y = rng.integers(5, N - 5, 2)
        L[y, x] = [(255, 255, 255), (150, 200, 255), (236, 150, 255)][rng.integers(0, 3)]
    pega(L, solo_lo_grande(cuadro(carpeta, "EstCosmosPlaneta", 0)), 32, 31)
    borde(L, (248, 203, 74), (110, 52, 196))
    return L


if __name__ == "__main__":
    dibujos, fotos, salida = sys.argv[1], Path(sys.argv[2]), Path(sys.argv[3])
    for nombre, hacer in (("pase-katana-del-dragon", katana_del_dragon), ("pase-poder-del-cosmos", poder_del_cosmos)):
        a = np.clip(hacer(dibujos), 0, 255).astype(np.uint8)
        Image.fromarray(a).resize((512, 512), Image.NEAREST).save(salida / f"{nombre}.png", optimize=True)
        print(nombre)
    for escena in ("duelo", "guardian", "dragon", "leviatan"):
        for f in sorted(fotos.glob(f"*-{escena}.png"))[-1:]:
            im = Image.open(f).convert("RGB")
            if im.size != (1920, 1080):
                im = im.resize((1920, 1080), Image.LANCZOS)
            im.save(salida / f"portada-{escena}.png", optimize=True)
            print("portada", escena)
    for f in sorted(fotos.glob("*-icono.png"))[-1:]:
        im = Image.open(f).convert("RGB").crop((0, 0, 950, 950))  # de 1024 x 1024: el cubo casi llena el cuadro
        a = np.asarray(im, float)
        y, x = np.mgrid[-1:1:950j, -1:1:950j]
        fuera = np.clip((np.maximum(abs(x), abs(y) * 0.96) - 0.72) / 0.28, 0, 1)[..., None]  # la orilla se apaga: chiquito, el cubo se recorta mejor
        im = Image.fromarray((a * (1 - 0.62 * fuera)).astype(np.uint8))
        im.resize((512, 512), Image.LANCZOS).save(salida / "icono-del-juego.png", optimize=True)
        print("icono")
