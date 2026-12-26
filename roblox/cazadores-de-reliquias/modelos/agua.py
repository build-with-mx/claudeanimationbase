"""El agua de los patios, con los mismos tonos que el río de la selva y en cuatro cuadros: la quieta, que mece sus reflejos, y la que cae.

    python agua.py [carpeta de salida]      # Agua1…4.png (64 studs de lado) y AguaCae1…4.png (16 studs de lado)

En el juego va encima de una pieza lisa del mismo color (Obra.mosaico, client/Mosaicos). 1 pixel = 1/4 de stud. Necesita numpy y Pillow.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from lava import N, cae, limpia, placas, suave

TONOS = np.array([(16, 84, 108), (22, 104, 124), (30, 126, 140), (46, 150, 154), (78, 180, 170), (132, 212, 192), (206, 242, 226), (244, 255, 248)], np.uint8)


def mece():
    r = np.random.default_rng(8)
    sitios = []
    while len(sitios) < 150:
        p = r.random(2) * N
        if all(np.hypot(min(abs(p[0] - a), N - abs(p[0] - a)), min(abs(p[1] - b), N - abs(p[1] - b))) > 14 for a, b in sitios):
            sitios.append(tuple(p))
    fase, radio = r.random(len(sitios)) * 2 * np.pi, r.uniform(1.4, 3, len(sitios))
    y, x = np.meshgrid(np.arange(N, dtype=float), np.arange(N, dtype=float), indexing="ij")
    tx, ty = (suave(51, 20) - .5) * 12, (suave(52, 20) - .5) * 12
    hondo, manchas, corta = suave(53, 6) * .55 + suave(54, 13) * .45, suave(55, 42), suave(56, 30)
    gx, gy = (suave(58, 16) - .5) * 34 + (suave(59, 50) - .5) * 9, (suave(60, 16) - .5) * 34 + (suave(61, 50) - .5) * 9
    hondo = hondo[(y + gy).astype(int) % N, (x + gx).astype(int) % N]  # torcido: sin orillas derechas
    brillos = list(zip(r.integers(0, N, 46), r.integers(0, N, 46), r.integers(0, 4, 46), r.integers(2, 5, 46)))
    for q in range(4):
        t = q * np.pi / 2
        s = [((a + np.cos(t + f) * w) % N, (b + np.sin(t + f) * w) % N) for (a, b), f, w in zip(sitios, fase, radio)]
        _, d = placas(s, (x + tx) % N, (y + ty) % N)
        L = np.where(hondo < .39, 0, 1)
        L = np.where((hondo > .53) & (manchas > .42), 2, L)
        red = hondo + (corta - .5) * .9 + .1 * np.sin(t + suave(57, 9) * 2 * np.pi)  # la red de luz se corta a trechos
        L = np.where((d < 1.5) & (red > .4), 2, L)
        L = np.where((d < .8) & (red > .5), 3, L)
        L = np.where((d < .8) & (red > .72), 4, L)
        L = limpia(L, 1)
        for a, b, k, largo in brillos:  # rayitas que prenden un instante
            e = (q + k) % 4
            if e < 2:
                L[b, [(a + i) % N for i in range(largo + 1 - e)]] = 5 + (e == 0 and largo > 3)
        yield L


if __name__ == "__main__":
    sal = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent / "imagenes"
    sal.mkdir(parents=True, exist_ok=True)
    for i, L in enumerate(mece(), 1):
        Image.fromarray(TONOS[L], "RGB").save(sal / f"Agua{i}.png", optimize=True)
        print(f"Agua{i}", {k: round(float((L == k).mean()), 3) for k in range(len(TONOS))})
    for i, L in enumerate(cae(), 1):  # las mismas cortinas de la lava: su gota más caliente aquí es la espuma
        Image.fromarray(TONOS[np.array([7, 6, 5, 4, 3])[L]], "RGB").save(sal / f"AguaCae{i}.png", optimize=True)
