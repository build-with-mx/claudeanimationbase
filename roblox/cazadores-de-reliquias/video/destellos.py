#!/usr/bin/env python3
"""¿Parpadea demasiado? Cuenta los destellos de un video como las televisoras: se mira el cuarto de la pantalla que más cambia de luz, se
suma mientras siga subiendo o bajando, y cada subida con su bajada de 10 % o más es un destello. Más de 3 en un segundo le puede hacer daño
a una persona sensible a la luz (y las redes frenan esos videos).

    python3 roblox/cazadores-de-reliquias/video/destellos.py video.mp4 [detalle]
"""
import subprocess
import sys

import numpy as np

W, H, CPS, LIMITE = 54, 96, 30, 3


def luz(rgb):
    v = rgb.astype(np.float32) / 255
    v = np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)
    return v @ np.array([0.2126, 0.7152, 0.0722], np.float32)


def alternos(v):
    """Subidas y bajadas de luz que se alternan: [(cuadro, cuánto)]. `v`: la luz de cada cuadro (de 0 a 1), ya chiquita."""
    q = v[0].size // 4
    cuarto = lambda d: float(np.partition(d.ravel(), -q)[-q:].mean())
    sentido, suma, desde, cambios = 0, 0.0, 0, []
    for j in range(1, len(v)):
        d = v[j] - v[j - 1]
        a, b = cuarto(np.maximum(d, 0)), cuarto(np.maximum(-d, 0))
        x = a if a >= b else -b
        if abs(x) < 0.004:
            continue
        s = 1 if x > 0 else -1
        if s == sentido:
            suma += x
        else:
            if sentido and abs(suma) >= 0.1:
                cambios.append((desde, suma))
            sentido, suma, desde = s, x, j
    if abs(suma) >= 0.1:
        cambios.append((desde, suma))
    salen = []
    for c in cambios:
        if salen and (salen[-1][1] > 0) == (c[1] > 0):
            if abs(c[1]) > abs(salen[-1][1]):
                salen[-1] = c
        else:
            salen.append(c)
    return salen


def por_segundo(alt, n, cps=CPS):
    """Cuántos destellos hay en el segundo que empieza en cada cuadro."""
    return [sum(1 for c in alt if j <= c[0] < j + cps) / 2 for j in range(n)]


def main():
    crudo = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", sys.argv[1], "-vf", f"scale={W}:{H}:flags=area", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"],
                           capture_output=True, check=True).stdout
    v = luz(np.frombuffer(crudo, np.uint8).reshape(-1, H, W, 3))
    alt = alternos(v)
    cuenta = por_segundo(alt, len(v))
    peor = int(np.argmax(cuenta))
    print(f"Peor segundo: {cuenta[peor]:.1f} destellos (desde el {peor / CPS:.2f}). Límite: {LIMITE}. {'Pasa.' if cuenta[peor] <= LIMITE else 'NO PASA.'}")
    if len(sys.argv) > 2:
        print(" ".join(f"{c[0] / CPS:.2f}:{c[1]:+.2f}" for c in alt))
    sys.exit(0 if cuenta[peor] <= LIMITE else 1)


if __name__ == "__main__":
    main()
