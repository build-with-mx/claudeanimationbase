"""Piezas del poder de Hielo: cristales, dagas, flor, ola, losas y nube. Salen en sal/Hielo.glb y sal/Hielo.json.

Todo mide lo que mide en el juego a escala 1 (studs) y nace de su base: el punto (0, 0, 0) de cada pieza queda en el piso (o en el centro
de lo que vuela). Los pétalos de la flor y los picos se inclinan hacia afuera; los corazones de luz (_luz) son sólo rayas en los cantos.
"""
import sys
from pathlib import Path

import numpy as np

from facetas import HIELO, Kit, cristal, hielo, liso, losa, rot

HONDO = ["#0E2A6B", "#17479A", "#236FC8", "#3A9BE8", "#6CC8F8", "#A9E8FF", "#DDF8FF", "#FFFFFF"]


def afuera(angulo, ladeo, torcido=0.0):
    """Giro que acuesta un cristal `ladeo` grados hacia el rumbo `angulo` (0 = −Z, crece hacia +X)."""
    return rot("y", -angulo) @ rot("x", -ladeo) @ rot("y", torcido)


def rumbo(angulo, r, y=0.0):
    a = np.radians(angulo)
    return np.array([np.sin(a) * r, y, -np.cos(a) * r])


def corona(cuerpos, cuantos, r0, ladeo, escala, semilla, desorden=1.0, desde=0.0, abre=360.0):
    """Un aro de cristales que se abren hacia afuera."""
    r = np.random.default_rng(semilla)
    s = []
    for k in range(cuantos):
        a = desde + (k + 0.5 * (cuantos > 1)) * abre / cuantos + r.uniform(-1, 1) * desorden * abre / cuantos * 0.22
        e = escala * (1 + r.uniform(-0.16, 0.16) * desorden)
        s.append((cuerpos[k % len(cuerpos)], afuera(a, ladeo + r.uniform(-5, 5) * desorden, r.uniform(0, 360)), e, rumbo(a, r0 * (1 + r.uniform(-0.1, 0.1) * desorden))))
    return s


def racimo(cuerpos, semilla, cuantos, radio, alto, ladeo, rumbo0=0.0, abanico=360.0, centro=None):
    """Puñado de cristales: el más alto en medio y los demás cada vez más chicos y más acostados."""
    r = np.random.default_rng(semilla)
    s = [(centro or cuerpos[0], afuera(rumbo0, ladeo * 0.12), alto / (centro or cuerpos[0]).largo, (0, 0, 0))]
    for k in range(cuantos - 1):
        f = (k + 1) / cuantos
        a = rumbo0 + ((k * 137.5) % abanico) - (abanico / 2 if abanico < 360 else 0)
        c = cuerpos[(k + 1) % len(cuerpos)]
        s.append((c, afuera(a, ladeo * (0.35 + 0.75 * f) + r.uniform(-6, 6), r.uniform(0, 360)), alto * (0.86 - 0.52 * f) / c.largo, rumbo(a, radio * (0.25 + 0.75 * f))))
    return s


# ---- cuerpos que se repiten (así caben todos en una textura)
A = cristal(10, 1.5, 6, 0.30, semilla=1, densidad=4)
B = cristal(8, 1.05, 5, 0.38, semilla=2, densidad=4, filo=(0, 2))
C = cristal(5, 0.9, 5, 0.42, semilla=3, densidad=5, filo=(1,))
PETALO = cristal(12, 1.9, 6, 0.46, base=0.42, semilla=4, densidad=4, filo=(0, 3), grueso=0.2)
AGUJA = cristal(9, 0.55, 4, 0.62, base=0.62, semilla=5, densidad=5, tonos=HONDO, filo=(0, 2), grueso=0.34)
HOJA = cristal(5.6, 0.62, 4, 0.72, base=0.55, irregular=0.06, semilla=6, densidad=7, tonos=HONDO, filo=(0, 2), desde=0.05, grueso=0.3)
MANGO = cristal(1.9, 0.52, 4, 0.8, base=0.8, irregular=0.1, semilla=7, densidad=7, tonos=HONDO, filo=())
CASCO = cristal(2.0, 0.5, 5, 0.5, base=0.35, irregular=0.4, semilla=8, densidad=8, filo=(1,), desde=0.1, grueso=0.3)
PLACA = losa(3.4, 0.42, 7, semilla=1)
PLACA2 = losa(2.5, 0.36, 6, semilla=2)
NUBE = ["#2F5FB8", "#4A86DA", "#76B4F2", "#A8D8FC", "#CFEEFF", "#EAF9FF", "#FFFFFF", "#FFFFFF"]
BULTO = cristal(3.0, 2.0, 7, 0.42, base=0.55, irregular=0.25, semilla=9, densidad=4, tonos=NUBE, filo=())


def aplasta(G, x=1.0, y=1.0, z=1.0):
    return np.asarray(G) @ np.diag([x, y, z])


def armar():
    k = Kit("Hielo")
    # puñados sueltos: se clavan donde haga falta
    k.pieza("RacimoA", racimo([A, B, C], 11, 8, 2.6, 11.5, 46))
    k.pieza("RacimoB", racimo([B, C, B], 12, 7, 2.0, 7.6, 52))
    k.pieza("RacimoC", racimo([C, B], 13, 5, 1.2, 4.2, 58))
    # la ola: cada bloque es más alto que el anterior y se echa hacia adelante (−Z)
    for i, (alto, ancho) in enumerate(((5.0, 2.6), (7.6, 3.2), (10.6, 3.9), (14.0, 4.8))):
        r = np.random.default_rng(40 + i)
        s = []
        for j in range(5 + i):
            x = (j / (4 + i) - 0.5) * 2 * ancho
            lado = abs(x) / ancho
            c = (A, B, A, C)[(j + i) % 4]
            s.append((c, rot("z", -x / ancho * 26) @ rot("x", -(24 + r.uniform(-8, 10))) @ rot("y", r.uniform(0, 360)), alto * (1 - 0.42 * lado + r.uniform(-0.08, 0.08)) / c.largo, (x, 0, r.uniform(-0.8, 0.8))))
        for j in range(4 + i):
            x = r.uniform(-1, 1) * ancho
            c = (C, B)[j % 2]
            s.append((c, rot("z", -x / ancho * 40) @ rot("x", -r.uniform(34, 58)) @ rot("y", r.uniform(0, 360)), alto * r.uniform(0.3, 0.46) / c.largo, (x * 1.1, 0, -r.uniform(0.6, 1.8))))
        k.pieza(f"Ola{i + 1}", s)
    # la flor de la Ventisca: tres coronas y su corazón
    k.pieza("FlorFuera", corona([PETALO], 11, 6.6, 63, 1.12, 21) + corona([B, C], 11, 5.8, 74, 0.9, 22, desde=16))
    k.pieza("FlorMedio", corona([PETALO], 9, 3.9, 40, 1.14, 23, desde=20) + corona([AGUJA], 9, 4.4, 52, 0.86, 24))
    k.pieza("FlorDentro", corona([PETALO], 6, 1.7, 17, 1.2, 25, desde=10) + corona([B], 6, 2.2, 27, 0.95, 26, desde=40))
    k.pieza("FlorCorazon", [(A, rot("y", 20), 1.75, (0, 0, 0))])
    # lo que vuela (el centro de la pieza es su propio centro; la punta mira a −Z)
    P = rot("x", -90)
    k.pieza("Daga", [(HOJA, aplasta(P, 1.35, 1, 0.62), 1.0, (0, 0, 0)), (MANGO, aplasta(rot("x", 90), 1.1, 1, 0.7), 1.0, (0, 0, 0)),
                     (HOJA, aplasta(rot("y", 62) @ P, 1.1, 1, 0.6), 0.3, (0, 0, -0.2)), (HOJA, aplasta(rot("y", -62) @ P, 1.1, 1, 0.6), 0.3, (0, 0, -0.2))])
    k.pieza("Carambano", [(AGUJA, aplasta(rot("x", 180), 1.5, 1, 1.5), 1.0, (0, 0, 0)), (AGUJA, rot("x", 180) @ rot("z", 9), 0.55, (0.5, 0.1, 0.1)), (AGUJA, rot("x", 180) @ rot("z", -11), 0.42, (-0.5, 0, 0.3)), (AGUJA, rot("x", 168), 0.36, (0, 0, -0.5))])
    k.pieza("Pedazo", [(CASCO, np.eye(3), 1.0, (0, 0, 0))])
    k.pieza("PedazoB", [(CASCO, rot("z", 90), 0.7, (0.6, 0, 0)), (CASCO, rot("z", -60), 0.55, (0.3, 0.1, 0))])
    # piso
    r = np.random.default_rng(31)
    k.pieza("Losas", [(PLACA if j % 2 else PLACA2, rot("y", r.uniform(0, 360)) @ rot("x", r.uniform(-7, 7)), r.uniform(0.6, 1.0), rumbo(j * 137.5, 1.6 + 1.12 * j ** 0.86, r.uniform(-0.1, 0.05))) for j in range(12)])
    # la nube: bultos claros; el corazón de luz se ve entre ellos
    r = np.random.default_rng(32)
    s = []
    for j in range(13):
        a, d = j * 137.5, 1.0 + 1.9 * np.sqrt(j)
        e = 1.5 - 0.055 * d ** 1.2
        s.append((BULTO, aplasta(rot("y", r.uniform(0, 360)), 1.25, 0.72, 1.25), e, rumbo(a, d, r.uniform(-0.4, 0.5))))
    k.pieza("Nube", s)
    k.exportar(Path(__file__).parent / "sal")


if __name__ == "__main__":
    armar()
