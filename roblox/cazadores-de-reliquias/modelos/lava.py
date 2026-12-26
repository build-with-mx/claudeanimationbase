"""La lava: un mosaico de costras que hierve en cuatro cuadros, y la que cae de los acantilados.

    python lava.py [carpeta de salida]      # Lava1…4.png (64 studs de lado) y LavaCae1…4.png (16 studs de lado)

En el juego la lava es una pieza que alumbra sola (Neon, color CALOR) y encima lleva este dibujo, que NO es opaco: donde está más caliente deja
ver la luz de abajo y, conforme se enfría, la va tapando de rojo hasta la costra. Así brilla en cualquier celular sin texturas especiales.
1 pixel = 1/4 de stud. Necesita numpy y Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

CALOR = (255, 190, 62)  # el color de la pieza de abajo (Config.Lava.Color)
# De lo más caliente a la costra: color y qué tanto tapa (0 a 255)
TONOS = [(255, 236, 150, 0), (255, 112, 10, 120), (226, 44, 8, 186), (140, 22, 20, 226), (74, 26, 30, 255), (50, 30, 40, 255), (66, 42, 52, 255), (88, 60, 68, 255)]
N = 256


def suave(sem, celdas, n=N, m=None):  # ruido que embona consigo mismo
    m = m or n
    r = np.random.default_rng(sem).random((celdas, celdas))
    y, x = np.meshgrid(np.arange(m) / m * celdas, np.arange(n) / n * celdas, indexing="ij")
    i, j = y.astype(int), x.astype(int)
    v, u = y - i, x - j
    v, u = v * v * (3 - 2 * v), u * u * (3 - 2 * u)
    g = lambda a, b: r[a % celdas, b % celdas]
    return (g(i, j) * (1 - u) + g(i, j + 1) * u) * (1 - v) + (g(i + 1, j) * (1 - u) + g(i + 1, j + 1) * u) * v


def placas(sitios, x, y, n=N):  # de cada pixel a su costra y qué tan lejos queda la orilla
    d1, d2, cual = np.full(x.shape, 1e9), np.full(x.shape, 1e9), np.zeros(x.shape, int)
    for k, (a, b) in enumerate(sitios):
        dx, dy = np.abs(x - a), np.abs(y - b)
        d = np.hypot(np.minimum(dx, n - dx), np.minimum(dy, n - dy) * 1.12)
        mejor = d < d1
        d2 = np.where(mejor, d1, np.minimum(d2, d))
        cual = np.where(mejor, k, cual)
        d1 = np.where(mejor, d, d1)
    return cual, (d2 - d1) / 2


def limpia(L, veces=2):  # sin pixeles sueltos: cada uno toma el tono que más le rodea si nadie más lo tiene
    for _ in range(veces):
        v = np.stack([np.roll(L, s, e) for s, e in ((1, 0), (-1, 0), (1, 1), (-1, 1))])
        solo = (v == L).sum(0) == 0
        L = np.where(solo, np.sort(v, 0)[1], L)
    return L


def hierve():
    r = np.random.default_rng(12)
    sitios = []
    while len(sitios) < 118:  # costras parecidas pero no iguales: ninguna encima de otra
        p = r.random(2) * N
        if all(np.hypot(min(abs(p[0] - a), N - abs(p[0] - a)), min(abs(p[1] - b), N - abs(p[1] - b))) > 15 for a, b in sitios):
            sitios.append(tuple(p))
    fase, radio = r.random(len(sitios)) * 2 * np.pi, r.uniform(.5, 1.7, len(sitios))
    y, x = np.meshgrid(np.arange(N, dtype=float), np.arange(N, dtype=float), indexing="ij")
    tx, ty = (suave(21, 24) - .5) * 9 + (suave(22, 64) - .5) * 4, (suave(23, 24) - .5) * 9 + (suave(24, 64) - .5) * 4  # orillas mordidas
    abre, grano, vetas = suave(31, 5) * .7 + suave(32, 10) * .3, suave(33, 128), suave(34, 40)
    late = suave(35, 7) * 2 * np.pi
    burbujas = [(int(a), int(b), k) for (a, b), k in zip(r.random((40, 2)) * N, r.integers(0, 4, 40))]
    for q in range(4):
        t = q * np.pi / 2
        s = [((a + np.cos(t + f) * w) % N, (b + np.sin(t + f) * w) % N) for (a, b), f, w in zip(sitios, fase, radio)]
        cual, d = placas(s, (x + tx) % N, (y + ty) % N)
        ancho = 1.1 + 5.2 * np.clip((abre - .34) * 2.6, 0, 1) + .8 * np.sin(late + t)  # aquí se abre, allá apenas se raja
        h = d - ancho
        L = np.select([h < -3.4, h < -1.9, h < -.5, h < .9, h < 2.2], [0, 1, 2, 3, 4], 5)
        L[(h < .9) & (h >= -.5) & (ancho < 1.6)] = 2
        # la costra: un canto claro arriba a la izquierda y manchas
        arriba = np.minimum(np.roll(h, 2, 0), np.roll(h, 2, 1))
        dentro = L == 5
        L[dentro & (arriba < 2.2)] = 7
        L[dentro & (L == 5) & (vetas > .62)] = 6
        L[dentro & (L == 5) & (grano > .86)] = 4
        for a, b, k in burbujas:  # revientan por turnos donde está abierto
            e = (q + k) % 4
            if ancho[b, a] < 4 or h[b, a] > -1:
                continue
            dd = np.hypot(np.minimum(np.abs(x - a), N - np.abs(x - a)), np.minimum(np.abs(y - b), N - np.abs(y - b)))
            m = [(dd < 1.6, 2), ((dd < 3.4) & (dd > 1.8), 2), ((dd < 4.6) & (dd > 3.4), 1), (dd < 0, 0)][e]
            L[m[0] & (L < 4)] = m[1]
        yield limpia(L)


def cae(n=64):
    """Cortinas que bajan un cuarto del mosaico en cada cuadro."""
    r = np.random.default_rng(5)
    y, x = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
    hilos = suave(41, 16, n)[0] * .6 + suave(42, 8, n)[0] * .4  # por columna
    base = np.zeros((n, n))
    for _ in range(64):  # goterones largos: cabeza caliente y cola que se enfría
        a, b, largo, w, f = r.integers(0, n), r.integers(0, n), r.integers(14, 34), r.integers(1, 4), r.uniform(.5, 1)
        for k in range(largo):
            for c in range(w):
                base[(b - k) % n, (a + c) % n] = max(base[(b - k) % n, (a + c) % n], f * (1 - k / largo))
    calor = base + (hilos - .5)[None, :] * .5
    for q in range(4):
        c = np.roll(calor, q * n // 4, 0)
        L = np.select([c > .62, c > .4, c > .16, c > .0], [0, 1, 2, 3], 4)
        yield limpia(L, 1)


def pinta(L):
    return Image.fromarray(np.array(TONOS, np.uint8)[L], "RGBA")


if __name__ == "__main__":
    sal = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "imagenes"
    sal.mkdir(parents=True, exist_ok=True)
    for i, L in enumerate(hierve(), 1):
        pinta(L).save(sal / f"Lava{i}.png", optimize=True)
        print(f"Lava{i}", {k: round(float((L == k).mean()), 3) for k in range(len(TONOS))})
    for i, L in enumerate(cae(), 1):
        pinta(L).save(sal / f"LavaCae{i}.png", optimize=True)
