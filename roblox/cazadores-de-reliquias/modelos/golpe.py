"""Piezas de impacto para armas y poderes pesados: media luna de tres capas de luz, cráter de losas, piedras y espolones.

Las lunas son pura luz (el juego les pone el color): Luna1 es la de atrás y más ancha, Luna3 el filo blanco. Radio 10, planas en XZ y con el
filo hacia −Z. Las piedras van en gris para que el juego las bañe con el color del suelo.
"""
from pathlib import Path

import numpy as np

from facetas import LUZ, Cuerpo, Kit, cristal, losa, rot
from hielo import afuera, aplasta, rumbo

PIEDRA = ["#2B2930", "#3D3A42", "#524E57", "#6A656D", "#858087", "#A29C9F", "#C0B9B8", "#DCD4CE"]


def piedra(c, k, mundo, q, n, borde, lados, datos):
    """Roca: un tono por cara, manchas de 2×2 pixeles y canto de arriba más claro."""
    h, w = borde.shape
    N = len(c.tonos) - 1
    grano = np.kron(c.r.random((h // 2 + 1, w // 2 + 1)), np.ones((2, 2)))[:h, :w]
    t = 2.6 + max(0, n[1]) * 1.3 + float(n @ LUZ) * 1.5 + c.r.uniform(-0.3, 0.3)
    t = t + np.where(grano > 0.84, 1.0, np.where(grano < 0.2, -1.0, 0))
    arriba = lados[len(lados) // 2] if len(lados) == 4 else borde
    t = np.where(arriba < 1.0, t + 1.6, t)
    return np.clip(np.where(borde < 0.0, t - 1, t), 0, N)


def luna(ancho, alto, dientes, semilla, radio=10.0, abre=80, paso=5, desde=0.0):
    """Media luna plana. dientes = cuánto se deshilacha el lado de adentro (en studs)."""
    c = Cuerpo(1, 0.02, ["#FFFFFF"], lambda c, k, m, q, n, b, l, d: np.zeros(b.shape), semilla)
    r = np.random.default_rng(semilla)
    a = np.radians(np.arange(-abre, abre + 0.1, paso))
    w = ancho * np.cos(a / np.radians(abre) * np.pi / 2) ** 0.7
    w[0] = w[-1] = 0.02
    fuera = radio - desde * np.cos(a / np.radians(abre) * np.pi / 2)
    P = lambda ang, rr, y: np.array([np.sin(ang) * rr, y, -np.cos(ang) * rr])

    def cara(pts, hacia):
        p = np.array(pts)
        n = np.cross(p[1] - p[0], p[2] - p[0])
        c.cara(p if n @ hacia > 0 else p[::-1])

    for i in range(len(a) - 1):
        extra = dientes * r.random() ** 1.6 * np.cos(a[i] / np.radians(abre) * np.pi / 2)
        r0, r1 = fuera[i] - w[i] - extra, fuera[i + 1] - w[i + 1] - extra
        for y in (alto, -alto):
            cara([P(a[i], fuera[i], y), P(a[i + 1], fuera[i + 1], y), P(a[i + 1], r1, y), P(a[i], r0, y)], np.array([0, y, 0]))
        m = (a[i] + a[i + 1]) / 2
        cara([P(a[i], fuera[i], -alto), P(a[i + 1], fuera[i + 1], -alto), P(a[i + 1], fuera[i + 1], alto), P(a[i], fuera[i], alto)], P(m, 1, 0))
        cara([P(a[i], r0, -alto), P(a[i + 1], r1, -alto), P(a[i + 1], r1, alto), P(a[i], r0, alto)], -P(m, 1, 0))
    return c


def armar():
    k = Kit("Golpe")
    k.pieza("Luna1", [(luna(4.2, 0.08, 2.6, 1), np.eye(3), 1, (0, 0, 0))], sololuz=True, luz="#FF7A1E")
    k.pieza("Luna2", [(luna(2.5, 0.14, 1.3, 2, desde=0.12), np.eye(3), 1, (0, 0, 0))], sololuz=True, luz="#FFD682")
    k.pieza("Luna3", [(luna(1.0, 0.2, 0.35, 3, desde=0.25, abre=74), np.eye(3), 1, (0, 0, 0))], sololuz=True, luz="#FFFFFF")
    R = [cristal(2.3, 1.15, 5, 0.42, base=0.62, irregular=0.4, semilla=60 + i, densidad=5, tonos=PIEDRA, pinta=piedra, filo=(), hunde=0) for i in range(3)]
    for i, c in enumerate(R):  # sueltas: su centro es el centro
        k.pieza(f"Roca{i + 1}", [(c, np.eye(3), 1, (0, -1.1, 0))])
    L = [losa(2.5, 0.8, 5, semilla=70 + i, densidad=4, tonos=PIEDRA, pinta=piedra) for i in range(3)]
    r = np.random.default_rng(80)

    def crater(cuantas, radio, tam, ladeo, semilla):
        r = np.random.default_rng(semilla)
        s = []
        for j in range(cuantas):
            a = (j + r.uniform(-0.25, 0.25)) * 360 / cuantas
            s.append((L[j % 3], afuera(a, -(ladeo + r.uniform(-10, 12))) @ rot("y", r.uniform(0, 360)), tam * r.uniform(0.78, 1.2), rumbo(a, radio * r.uniform(0.93, 1.08), tam * 0.5)))
        return s
    k.pieza("Crater", crater(11, 6.2, 1.0, 46, 81) + crater(7, 3.6, 0.62, 30, 82))
    k.pieza("CraterChico", crater(7, 3.0, 0.62, 48, 83))
    E = [cristal(8, 1.5, 5, 0.5, base=0.8, irregular=0.35, semilla=64 + i, densidad=4, tonos=PIEDRA, pinta=piedra, filo=()) for i in range(2)]
    k.pieza("Espolon", [(E[0], rot("x", -14), 1.0, (0, 0, 0)), (E[1], afuera(70, 34), 0.66, (1.0, 0, 0)), (E[1], afuera(-75, 38), 0.6, (-1.1, 0, 0.1)), (E[0], afuera(10, 52, 90), 0.5, (0, 0, -1.2)), (R[0], rot("y", 40), 1.0, (1.9, 0, 1.0)), (R[1], rot("y", 140), 0.8, (-1.8, 0, 1.0))])
    k.exportar(Path(__file__).parent / "sal")


if __name__ == "__main__":
    armar()
