"""Formas de los poderes de elementos (caras planas): Fuego, Rayo, Roca, Sombra, Cosmos y Luz.

Uso: python formas_b.py            arma los seis kits
     python formas_b.py PoderFuego  arma sólo ese
Cada kit sale en sal/<Kit>.glb + .json + _color.png. Medidas en studs, frente −Z, las piezas de piso nacen en y = 0.
"""
import sys
from pathlib import Path

import numpy as np

from facetas import LUZ, Cuerpo, Kit, cristal, hielo, rot

SAL = Path(__file__).parent / "sal"
TAU = 2 * np.pi


# ------------------------------------------------------------------ herramientas de forma
def uno(v):
    v = np.asarray(v, float)
    return v / max(1e-9, np.linalg.norm(v))


def afuera(angulo, ladeo, torcido=0.0):
    """Giro que acuesta un cuerpo `ladeo` grados hacia el rumbo `angulo` (0 = −Z, crece hacia +X)."""
    return rot("y", -angulo) @ rot("x", -ladeo) @ rot("y", torcido)


def rumbo(angulo, r, y=0.0):
    a = np.radians(angulo)
    return np.array([np.sin(a) * r, y, -np.cos(a) * r])


def aplasta(G, x=1.0, y=1.0, z=1.0):
    return np.asarray(G) @ np.diag([x, y, z])


def pon(c, alto, angulo=0.0, ladeo=0.0, en=(0, 0, 0), gira=0.0, espejo=False, ancho=1.0):
    """Una copia del cuerpo c, de `alto` studs, acostada `ladeo` grados hacia el rumbo `angulo`."""
    G = afuera(angulo, ladeo, gira) @ np.diag([-ancho if espejo else ancho, 1, ancho])
    return (c, G, alto / c.largo, np.asarray(en, float))


def marcos(eje, lado0=(1, 0, 0)):
    """Tangente y dos ejes de la sección en cada punto del eje, sin torcerse por el camino."""
    eje = np.asarray(eje, float)
    n = len(eje)
    T = np.zeros_like(eje)
    cos = np.ones(n)
    for i in range(n):
        a = uno(eje[i] - eje[i - 1]) if i > 0 else uno(eje[1] - eje[0])
        b = uno(eje[i + 1] - eje[i]) if i < n - 1 else a
        T[i] = uno(a + b)
        cos[i] = max(0.45, float(a @ T[i]))
    S, s = [], np.asarray(lado0, float)
    for i in range(n):
        s = s - (s @ T[i]) * T[i]
        if np.linalg.norm(s) < 1e-6:
            s = np.cross(T[i], [0.3, 0.5, 0.8])
        s = uno(s)
        S.append(s)
    return T, np.array(S), cos


def tubo(eje, ancho, grueso=None, lados=4, tuerce=0.0, fase=0.0, tonos=("#FFFFFF",), pinta=None, densidad=4, semilla=0, lado0=(1, 0, 0), horquilla=None,
         punta=True, inglete=False, largo=None):
    """Cuerpo barrido a lo largo de un eje. La sección es un polígono de `lados` (ancho en el eje S, grueso en el otro); el último punto del eje
    es la punta (o, con punta=False, una tapa plana). horquilla=(parte, abre): la punta se parte en dos, la segunda de largo `parte`."""
    eje = np.asarray(eje, float)
    n = len(eje) - (1 if punta else 0)
    ancho = np.broadcast_to(np.asarray(ancho, float), (n,)).copy()
    grueso = ancho.copy() if grueso is None else np.broadcast_to(np.asarray(grueso, float), (n,)).copy()
    d = np.linalg.norm(np.diff(eje, axis=0), axis=1)
    v = np.concatenate([[0], np.cumsum(d)]) / d.sum()
    c = Cuerpo(largo or float(np.ptp(eje[:, 1])) or d.sum(), densidad, tonos, pinta or plano, semilla)
    T, S, cos = marcos(eje, lado0)
    ang = fase + np.arange(lados) * TAU / lados
    A, ejes = [], []
    for i in range(n):
        g = np.radians(tuerce * v[i])
        s = S[i] * np.cos(g) + np.cross(T[i], S[i]) * np.sin(g)
        m = np.cross(T[i], s)
        k = 1 / cos[i] if inglete else 1
        A.append(eje[i] + np.outer(np.cos(ang) * ancho[i] * k, s) + np.outer(np.sin(ang) * grueso[i] * k, m))
        ejes.append((s, m, T[i]))
    for i in range(n - 1):
        for k in range(lados):
            j = (k + 1) % lados
            c.cara([A[i][k], A[i][j], A[i + 1][j], A[i + 1][k]], k=k, v0=v[i], v1=v[i + 1], tipo="lado")
    U, (s, m, t) = A[-1], ejes[-1]
    if not punta:
        c.cara(list(U), tipo="tapa", v0=1, v1=1, k=0)
    elif horquilla and lados == 4:
        parte, abre = horquilla
        o = eje[n - 1]
        L = np.linalg.norm(eje[-1] - o)
        P1 = eje[-1] + s * L * 0.3 * abre
        P2 = o + uno(eje[-1] - o - s * L * 0.95 * abre) * L * parte
        M = o + t * L * 0.14
        for tri, k in (((U[0], U[1], P1), 0), ((U[1], M, P1), 1), ((M, U[3], P1), 2), ((U[3], U[0], P1), 3),
                       ((U[1], U[2], P2), 1), ((U[2], U[3], P2), 2), ((U[3], M, P2), 3), ((M, U[1], P2), 0)):
            c.cara(tri, k=k, v0=v[n - 1], v1=1, tipo="punta")
        c.puntas = [P1, P2]
    else:
        for k in range(lados):
            c.cara([U[k], U[(k + 1) % lados], eje[-1]], k=k, v0=v[n - 1], v1=1, tipo="punta")
        c.puntas = [eje[-1]]
    c.anillos, c.ejes, c.eje, c.v = A, ejes, eje, v
    return c


def luz_cara(c, pts, fuera):
    """Agrega un polígono de luz, volteado para que mire hacia `fuera`."""
    p = np.array(pts, float)
    n = np.cross(p[1] - p[0], p[2] - p[0])
    c.luces.append(p if n @ np.asarray(fuera, float) >= 0 else p[::-1])


def luz_doble(c, pts):
    p = np.array(pts, float)
    c.luces += [p, p[::-1]]


def vena(c, k, desde=0.0, hasta=1.0, grueso=0.16, sube=0.03):
    """Raya de luz sobre la arista k de un tubo, entre dos alturas (0 a 1), afilada en los extremos."""
    idx = [i for i in range(len(c.anillos)) if desde - 1e-6 <= c.v[i] <= hasta + 1e-6]
    for a, b in zip(idx, idx[1:]):
        q = []
        for i in (a, b):
            s, m, t = c.ejes[i]
            p = c.anillos[i][k]
            f = uno(p - c.eje[i])
            lado = uno(np.cross(t, f))
            w = grueso * np.linalg.norm(p - c.eje[i]) * (0.25 + 0.75 * np.sin(np.pi * np.clip((c.v[i] - desde) / max(1e-6, hasta - desde), 0.04, 0.96)))
            q.append((p + f * sube - lado * w, p + f * sube + lado * w, f))
        luz_cara(c, [q[0][0], q[0][1], q[1][1], q[1][0]], q[0][2] + q[1][2])


def icosfera(sub=1):
    t = (1 + 5 ** 0.5) / 2
    V = [uno(p) for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9),
         (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(sub):
        medio, G = {}, []

        def m(a, b):
            q = (min(a, b), max(a, b))
            if q not in medio:
                V.append(uno(V[a] + V[b]))
                medio[q] = len(V) - 1
            return medio[q]
        for a, b, d in F:
            ab, bd, da = m(a, b), m(b, d), m(d, a)
            G += [(a, ab, da), (b, bd, ab), (d, da, bd), (ab, bd, da)]
        F = G
    return np.array(V), F


def bola(radio, sub=1, ruido=0.0, forma=(1, 1, 1), tonos=("#FFFFFF",), pinta=None, densidad=3, semilla=0, giro=None):
    """Esfera de caras triangulares, abollada con `ruido` y estirada con `forma`."""
    V, F = icosfera(sub)
    r = np.random.default_rng(semilla + 7)
    if giro is not None:
        V = V @ np.asarray(giro).T
    V = V * (1 + r.uniform(-1, 1, len(V)) * ruido)[:, None] * radio * np.asarray(forma, float)
    c = Cuerpo(radio * 2 * forma[1], densidad, tonos, pinta or plano, semilla)
    for f in F:
        p = V[list(f)]
        if np.cross(p[1] - p[0], p[2] - p[0]) @ p.mean(0) < 0:
            f = f[::-1]
            p = p[::-1]
        c.cara(p, tri=tuple(f))
    c.V, c.F = V, [d["tri"] for _, _, d in c.caras]
    return c


def esfera(radio, gajos=10, pisos=6, tonos=("#FFFFFF",), pinta=None, densidad=3, semilla=0, forma=(1, 1, 1)):
    """Esfera de gajos y pisos (los pisos son bandas horizontales), con los polos en ±Y."""
    c = Cuerpo(radio * 2, densidad, tonos, pinta or plano, semilla)
    lat = np.linspace(-np.pi / 2, np.pi / 2, pisos + 1)
    f = np.asarray(forma, float)
    P = lambda i, j: np.array([np.cos(lat[i]) * np.cos(j * TAU / gajos), np.sin(lat[i]), -np.cos(lat[i]) * np.sin(j * TAU / gajos)]) * radio * f
    for i in range(pisos):
        for j in range(gajos):
            if i == 0:
                c.cara([P(0, 0), P(1, j + 1), P(1, j)][::-1][::-1] if False else [P(1, j), P(0, 0), P(1, j + 1)], piso=i)
            elif i == pisos - 1:
                c.cara([P(i, j), P(i, j + 1), P(pisos, 0)], piso=i)
            else:
                c.cara([P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j)], piso=i)
    return c


def gema(largo, ancho, grueso=None, panza=0.35, tonos=("#FFFFFF",), pinta=None, densidad=4, semilla=0, lados=4):
    """Rombo estirado (dos pirámides pegadas) a lo largo de +Y, desde el origen."""
    grueso = ancho if grueso is None else grueso
    return tubo([(0, 0, 0), (0, largo * panza, 0), (0, largo, 0)], [0.02, ancho], [0.02, grueso], lados=lados, tonos=tonos, pinta=pinta, densidad=densidad, semilla=semilla, largo=largo)


# ------------------------------------------------------------------ pinturas
def plano(c, k, mundo, q, n, borde, lados, datos):
    return np.zeros(borde.shape)


def cruce(lados, datos):
    """De 0 (arista par del tubo) a 1 (arista impar) a través de la cara, y altura v a lo largo."""
    if len(lados) == 4:
        a, b = lados[3], lados[1]
        w = lados[0] / np.maximum(1e-6, lados[0] + lados[2])
    else:
        a, b = lados[2], lados[1]
        w = lados[0] / max(1e-6, float(lados[0].max()))
    f = np.clip(a / np.maximum(1e-6, a + b), 0, 1)
    if datos.get("k", 0) % 2:
        f = 1 - f
    v = datos.get("v0", 0) + (datos.get("v1", 1) - datos.get("v0", 0)) * np.clip(w, 0, 1)
    return f, v


def grano(c, forma, lado=2):
    h, w = forma
    return np.kron(c.r.random((h // lado + 1, w // lado + 1)), np.ones((lado, lado)))[:h, :w]


FUEGO = ["#6E0A0C", "#A8120C", "#DC2C0A", "#F65C0E", "#FF9214", "#FFC42E", "#FFEA70", "#FFFBD6"]


def fuego(c, k, mundo, q, n, borde, lados, datos):
    """Llama: rojo hondo en la orilla y amarillo casi blanco en el corazón; el corazón se va apagando hacia la punta y su borde es dentado."""
    N = len(c.tonos) - 1
    f, v = cruce(lados, datos)
    px = v * c.largo * c.densidad
    diente = np.abs(((px / 7.0 + c.r.uniform(0, 1)) % 1) - 0.5) * 2
    calor = f * 1.0 + 0.2 * diente - 0.5 * v ** 1.25 + 0.06 + 0.08 * float(n @ LUZ)
    if datos.get("tipo") == "punta" and datos.get("k", 0) in (1, 2) and len(lados) == 3 and datos.get("muesca"):
        calor = calor + 0.2
    t = np.round(calor * N)
    chispa = (c.r.random(t.shape) < 0.02) & (calor > 0.35)
    return np.clip(np.where(chispa, t + 2, t), 0, N)


def lengua(largo, ancho, semilla, tramos=6, onda=0.13, cae=0.28, tuerce=70, parte=0.6, abre=1.0, densidad=4, gancho=1.0, flaco=0.5, tonos=FUEGO, pinta=fuego, venas=True):
    """Una lengua de fuego: se ondula, se tuerce, se echa hacia −Z y termina partida en dos puntas."""
    r = np.random.default_rng(semilla)
    t = np.concatenate([np.linspace(0, 0.8, tramos), [1.0]])
    fase = r.uniform(0, TAU)
    signo = r.choice([-1, 1])
    x = onda * largo * np.sin(TAU * 0.8 * t + fase) * t ** 0.7
    z = -cae * largo * t ** 1.7 + 0.45 * onda * largo * np.sin(TAU * 0.55 * t + fase + 1.3) * t
    x[-1] += signo * gancho * 0.06 * largo
    z[-1] -= gancho * 0.05 * largo
    eje = np.stack([x, largo * t, z], 1)
    w = np.interp(t[:-1], [0, 0.16, 0.42, 0.8], [0.62, 1.0, 0.74, 0.34]) * ancho
    c = tubo(eje, w, w * flaco, 4, tuerce=tuerce * signo, tonos=tonos, pinta=pinta, densidad=densidad, semilla=semilla, horquilla=(parte, abre * signo), largo=largo)
    if venas:
        for k in (1, 3):
            vena(c, k, 0.0, 0.56 if k == 1 else 0.4, 0.2)
    return c


def gota(largo, ancho, semilla, tonos=FUEGO, pinta=fuego, densidad=5):
    """Chispa suelta: rombo torcido."""
    c = tubo([(0, 0, 0), (0.05 * largo, 0.4 * largo, 0), (-0.08 * largo, largo, 0)], [0.03, ancho], [0.03, ancho * 0.6], 4, tuerce=40, tonos=tonos, pinta=pinta, densidad=densidad, semilla=semilla, largo=largo)
    return c


# ------------------------------------------------------------------ PoderFuego
LAVA = ["#140B0E", "#241519", "#3A2226", "#553036", "#9A1E0A", "#EE4E0C", "#FF9C1E", "#FFE870"]


def roca_lava(c, k, mundo, q, n, borde, lados, datos):
    """Roca negra: un tono por cara, grano grueso y lava que alumbra desde las grietas."""
    N = len(c.tonos) - 1
    g = grano(c, borde.shape)
    t = 1.1 + float(n @ LUZ) * 1.3 + max(0, n[1]) * 0.5 + c.r.uniform(-0.3, 0.3) + np.where(g > 0.8, 1.0, np.where(g < 0.22, -1.0, 0))
    t = np.clip(np.where(borde < 1.0, t + 0.8, t), 0, 3)
    for i in datos.get("grieta", ()):
        d = lados[i] + (g - 0.5) * 0.8
        t = np.where(d < 0.7, 7, np.where(d < 1.4, 6, np.where(d < 2.1, 5, np.where(d < 2.8, np.maximum(t, 4), t))))
    return t


def agrieta(c, pasos, largo, semilla, ancho=0.1, sube=0.02):
    """Marca caminos de aristas de una bola como grietas: las pinta y les pone una raya de luz."""
    r = np.random.default_rng(semilla)
    vec = {}
    for a, b, d in c.F:
        for x, y in ((a, b), (b, d), (d, a)):
            vec.setdefault(x, set()).add(y)
            vec.setdefault(y, set()).add(x)
    marcadas = set()
    for _ in range(pasos):
        a = int(r.integers(len(c.V)))
        antes = None
        for _ in range(largo):
            op = [b for b in vec[a] if b != antes]
            # sigue de frente lo más posible
            if antes is not None:
                d0 = uno(c.V[a] - c.V[antes])
                op.sort(key=lambda b: -float(uno(c.V[b] - c.V[a]) @ d0) + r.uniform(0, 0.9))
            else:
                r.shuffle(op)
            b = op[0]
            marcadas.add((min(a, b), max(a, b)))
            antes, a = a, b
    for i, (p, n, d) in enumerate(c.caras):
        f = d["tri"]
        d["grieta"] = [j for j in range(3) if (min(f[j], f[(j + 1) % 3]), max(f[j], f[(j + 1) % 3])) in marcadas]
        for j in d["grieta"]:
            a, b = p[j], p[(j + 1) % 3]
            dentro = uno(np.cross(n, b - a))
            m = (a + b) / 2
            luz_cara(c, [a + n * sube, b + n * sube, m + dentro * ancho * 1.6 + n * sube], n)
    return c


def fuego_kit():
    k = Kit("PoderFuego")
    # cuerpos: lenguas grandes, medianas y chicas que se repiten giradas, y una gota
    G = [lengua(10, 1.75, 1, 7, onda=0.19, cae=0.30, tuerce=80), lengua(10, 1.95, 2, 7, onda=0.16, cae=0.22, tuerce=-60, parte=0.7),
         lengua(10, 1.65, 3, 7, onda=0.22, cae=0.34, tuerce=95, parte=0.5)]
    M = [lengua(6, 1.2, 4, 5, onda=0.2, cae=0.3, tuerce=60, densidad=5), lengua(6, 1.35, 5, 5, onda=0.17, cae=0.2, tuerce=-70, parte=0.72, densidad=5)]
    C = [lengua(3, 0.7, 6, 4, onda=0.2, cae=0.3, tuerce=50, densidad=6, venas=False), lengua(3, 0.8, 7, 4, onda=0.17, cae=0.18, tuerce=-50, densidad=6, venas=False)]
    # pétalos de la flor: anchos y echados; y llamas altas que bailan casi derechas
    PET = [lengua(11, 2.9, 11, 5, onda=0.10, cae=0.16, tuerce=40, parte=0.62, flaco=0.42), lengua(11, 2.6, 12, 5, onda=0.13, cae=0.22, tuerce=-50, parte=0.5, flaco=0.45)]
    ALTA = [lengua(15, 2.7, 13, 6, onda=0.13, cae=0.10, tuerce=110, parte=0.6, densidad=3.5), lengua(15, 2.4, 14, 6, onda=0.16, cae=0.14, tuerce=-90, parte=0.72, densidad=3.5)]
    GOTA = gota(1.0, 0.24, 8)
    LZ = "#FFF2A8"

    def manojo(alto, semilla, medianas, chicas, abre=1.0):
        r = np.random.default_rng(semilla)
        s = [pon(G[semilla % 3], alto, 0, 12, (0, -0.04 * alto, 0), gira=r.uniform(-20, 20), ancho=1.05 - 0.02 * alto)]
        for j in range(medianas):
            lado = -1 if j % 2 else 1
            a = lado * (40 + 32 * (j // 2) + r.uniform(-8, 8)) * abre
            h = alto * (0.78 - 0.14 * j + r.uniform(-0.04, 0.04))
            c = (G + M)[(semilla + j + 1) % 5] if h > 6 else M[j % 2]
            s.append(pon(c, h, a, 12 + 7 * j + r.uniform(-4, 4), rumbo(a + lado * 50, 0.1 * alto * (1 + 0.45 * j), -0.04 * h), gira=lado * 25 + r.uniform(-15, 15), espejo=lado < 0, ancho=1.1))
        for j in range(chicas):
            a = (j * 137.5 + 60 + r.uniform(-20, 20)) % 360
            h = alto * r.uniform(0.22, 0.34)
            c = (C + M)[j % 3] if h < 4.5 else M[j % 2]
            s.append(pon(c, h, a, 26 + r.uniform(-6, 10), rumbo(a, 0.2 * alto * r.uniform(0.85, 1.15), -0.05 * h), gira=r.uniform(-40, 40), espejo=j % 2 == 0, ancho=1.15))
        for j in range(2 + medianas // 2):  # chispas que se sueltan arriba
            s.append((GOTA, rot("y", r.uniform(0, 360)) @ rot("z", r.uniform(-25, 25)), alto * r.uniform(0.07, 0.1), (r.uniform(-0.2, 0.2) * alto, alto * r.uniform(0.62, 0.9), -alto * r.uniform(0.25, 0.45))))
        return s
    k.pieza("LenguaA", manojo(7, 0, 2, 3), luz=LZ)
    k.pieza("LenguaB", manojo(10, 1, 3, 4), luz=LZ)
    k.pieza("LenguaC", manojo(14, 2, 4, 4), luz=LZ)

    def corona(radio, cuantas, largos, ladeo, semilla, cuerpos, chicas=0, largo_chicas=(0.3, 0.45), desde=0.0, gira=28, cuerpos_chicos=None, fuera=1.1):
        r = np.random.default_rng(semilla)
        s = []
        for j in range(cuantas):
            a = desde + (j + r.uniform(-0.2, 0.2)) * 360 / cuantas
            h = largos[0] + (largos[1] - largos[0]) * ((j * 0.618 + r.uniform(0, 0.25)) % 1)
            c = cuerpos[(j * 2 + j // 3) % len(cuerpos)]
            s.append(pon(c, h, a, ladeo + r.uniform(-6, 6), rumbo(a, radio * r.uniform(0.94, 1.06), -0.05 * h), gira=r.uniform(-gira, gira), espejo=bool(j % 2), ancho=1.1))
        for j in range(chicas):
            a = desde + (j + 0.5 + r.uniform(-0.2, 0.2)) * 360 / chicas
            h = largos[1] * r.uniform(*largo_chicas)
            cc = cuerpos_chicos or (C + M)
            s.append(pon(cc[j % len(cc)], h, a, ladeo * 1.2 + r.uniform(-6, 10), rumbo(a, radio * fuera * r.uniform(0.95, 1.05), -0.05 * h), gira=r.uniform(-40, 40), espejo=bool(j % 2), ancho=1.2))
        return s
    k.pieza("AnilloFuego", corona(9.4, 16, (4.2, 8.2), 16, 31, [M[0], C[0], M[1], M[0], C[1]]), luz=LZ)
    k.pieza("FlorFuegoA", corona(5.0, 9, (9.8, 12.0), 50, 32, PET, chicas=9, largo_chicas=(0.34, 0.5), gira=14, cuerpos_chicos=C, fuera=1.4), luz=LZ)
    k.pieza("FlorFuegoB", corona(2.3, 6, (12.5, 15.4), 5, 33, ALTA, chicas=6, largo_chicas=(0.36, 0.52), desde=20, gira=60, cuerpos_chicos=M, fuera=1.5), luz=LZ)

    # bola de fuego: cabeza facetada y greñas que se juntan atrás como cometa
    CAB = bola(1.4, 1, 0.1, (1, 1, 1.2), FUEGO, fuego_bola, 5, 3)
    r = np.random.default_rng(41)
    s = [(CAB, np.eye(3), 1, (0, 0, -1.0))]
    for j in range(7):
        a = j * 360 / 7 + r.uniform(-15, 15)
        h = (6.4, 3.6, 5.0, 3.0, 6.8, 3.4, 4.4)[j]
        c = (M + C)[j % 4] if h < 4 else M[j % 2]
        G0 = rot("z", a) @ rot("x", 80) @ rot("y", 180 + r.uniform(-35, 35))
        s.append((c, G0 @ np.diag([1.45 if j % 2 else -1.45, 1, 1.25]), h / c.largo, rot("z", a) @ np.array([0, 0.8, -1.5])))
    k.pieza("BolaFuego", s, luz=LZ)

    # meteoro: roca abollada con espolones y lava en las grietas
    MET = agrieta(bola(4.0, 1, 0.2, (0.95, 0.88, 1.08), LAVA, roca_lava, 4, 5), 4, 6, 3, ancho=0.14)
    ESP = [cristal(3.6, 1.25, 5, 0.72, base=1.0, irregular=0.4, semilla=50 + i, densidad=4, tonos=LAVA, pinta=roca_lava, filo=(), hunde=0.3) for i in range(2)]
    r = np.random.default_rng(42)
    s = [(MET, rot("y", 20) @ rot("x", 15), 1, (0, 0, 0))]
    for j, (d, e) in enumerate((((0.5, 0.7, 0.5), 1.0), ((-0.8, 0.3, 0.6), 0.85), ((0.2, -0.6, 0.75), 0.9), ((-0.3, 0.85, -0.3), 0.7), ((0.9, -0.2, 0.1), 0.75), ((-0.6, -0.6, -0.4), 0.6))):
        d = uno(d)
        eje = uno(np.cross([0, 1, 0], d))
        G0 = rot(eje, np.degrees(np.arccos(d[1]))) @ rot("y", r.uniform(0, 360))
        s.append((ESP[j % 2], G0, e, d * 3.1))
    k.pieza("Meteoro", s, luz="#FFB43C")
    PED = agrieta(bola(1.1, 0, 0.22, (1, 0.8, 0.9), LAVA, roca_lava, 8, 9), 1, 4, 4, ancho=0.07)
    k.pieza("MeteoroPedazo", [(PED, np.eye(3), 1, (0, 0, 0))], luz="#FFB43C")
    k.exportar(SAL)


def fuego_bola(c, k, mundo, q, n, borde, lados, datos):
    """Cabeza de la bola: casi blanca al frente (−Z) y naranja hacia atrás."""
    N = len(c.tonos) - 1
    z = mundo[..., 2] / (c.largo * 0.6)
    t = 4.4 - z * 3.0 + float(n @ LUZ) * 0.8 + c.r.uniform(-0.5, 0.5)
    return np.clip(np.where(borde < 1.0, t - 1.2, t), 1, N)


# ------------------------------------------------------------------ PoderRayo
def trazo(alto, semilla, golpes=6, ancho=4.4, deriva=3.0):
    """Camino quebrado de un relámpago, de arriba hacia el piso: tramo largo que baja, tramo corto que se regresa de golpe."""
    r = np.random.default_rng(semilla)
    rumbo0 = r.uniform(0, TAU)
    p, pts, y, lado = np.array([0.0, alto, 0.0]), [], alto, 1
    pts.append(p.copy())
    cortes = np.sort(r.uniform(0.6, 1.4, golpes))
    cortes = np.cumsum(r.permutation(cortes))
    cortes = cortes / cortes[-1] * alto
    for i in range(golpes):
        a = rumbo0 + i * 0.8 + r.uniform(-0.3, 0.3)
        d = np.array([np.cos(a), 0, np.sin(a)])
        y1 = alto - cortes[i]
        p = p + d * lado * ancho * r.uniform(0.55, 1.0) + [0, y1 + 0.0 - p[1], 0]
        pts.append(p.copy())
        if i < golpes - 1:  # el regreso corto, casi horizontal (a veces sube tantito)
            a = a + r.uniform(-0.4, 0.4)
            d = np.array([np.cos(a), 0, np.sin(a)])
            p = p - d * lado * ancho * r.uniform(0.8, 1.2) + [0, r.uniform(-0.2, 1.1), 0]
            pts.append(p.copy())
            lado = lado if r.random() < 0.8 else -lado
    pts = np.array(pts)
    # que la punta caiga en el origen y la cabeza quede a `deriva` del centro
    t = (alto - pts[:, 1]) / alto
    pts[:, [0, 2]] -= np.outer(np.clip(t, 0, 1), pts[-1, [0, 2]])
    pts[:, [0, 2]] += np.outer(1 - np.clip(t, 0, 1), [np.cos(rumbo0 + 2) * deriva, np.sin(rumbo0 + 2) * deriva])
    pts[-1] = (0, 0, 0)
    return pts[::-1]  # del piso hacia arriba


def rama(desde, rumbo_, largo, semilla, tramos=3, baja=0.55):
    r = np.random.default_rng(semilla)
    d = np.array([np.cos(rumbo_), -baja, np.sin(rumbo_)])
    lado = np.array([-np.sin(rumbo_), 0.35, np.cos(rumbo_)])
    pts, p = [np.array(desde, float)], np.array(desde, float)
    for i in range(tramos):
        s = (1 if i % 2 else -1) * r.uniform(0.25, 0.5)
        p = p + (uno(d) + lado * s) * largo / tramos * r.uniform(0.8, 1.2) * (1.25 if i % 2 == 0 else 0.6)
        pts.append(p.copy())
    return np.array(pts)


def solo_luz(eje, radios, lados=4, semilla=0, punta=True):
    """Tubo de pura luz (sin textura), con las esquinas a inglete para que no adelgace en los quiebres."""
    return tubo(eje, radios, None, lados, tonos=("#FFFFFF",), pinta=plano, densidad=0.02, semilla=semilla, inglete=True, fase=np.pi / 4 if lados == 4 else 0.3, punta=punta)


def relampago(alto, semilla, gordo=1.0, golpes=6, ramas=4, ancho=4.4):
    """Devuelve las copias de un relámpago: tronco grueso arriba y fino en el piso, y ramas que salen de los quiebres hacia abajo."""
    eje = trazo(alto, semilla, golpes, ancho)
    r = np.random.default_rng(semilla + 100)
    n = len(eje) - 1
    v = eje[:-1, 1] / alto
    v = eje[:, 1] / alto
    rad = (0.14 + 0.62 * v ** 0.8) * gordo
    cuerpos = [solo_luz(eje, rad, 4, semilla, punta=False)]
    quiebres = [i for i in range(2, n) if i % 2 == 0][::-1]
    r.shuffle(quiebres)
    for j, i in enumerate(sorted(quiebres[:ramas])):
        fuera = uno((eje[i] - eje[i - 1]) * [1, 0, 1] + 1e-6)
        a = np.arctan2(fuera[2], fuera[0]) + r.uniform(-0.6, 0.6)
        L = alto * r.uniform(0.2, 0.32) * (0.6 + 0.5 * eje[i][1] / alto)
        e = rama(eje[i], a, L, semilla * 7 + j, 3 + j % 2, baja=r.uniform(0.9, 1.7))
        e[:, 1] = np.maximum(e[:, 1], 0.3)
        r0 = rad[min(i, len(rad) - 1)] * 0.7
        cuerpos.append(solo_luz(e, np.linspace(r0, r0 * 0.35, len(e) - 1), 3, semilla + j))
        if j % 2 == 0 and len(e) > 3:  # ramita de la rama
            e2 = rama(e[2], a + r.choice([-1, 1]) * 1.2, L * 0.4, semilla * 11 + j, 2, baja=0.9)
            e2[:, 1] = np.maximum(e2[:, 1], 0.2)
            cuerpos.append(solo_luz(e2, np.linspace(r0 * 0.4, r0 * 0.22, len(e2) - 1), 3, semilla + j + 9))
    return [(c, np.eye(3), 1, (0, 0, 0)) for c in cuerpos]


NUBE_T = ["#0C0E2C", "#141846", "#1E2668", "#2C3388", "#463FA2", "#6652BC", "#8B74D6", "#B9A6F0"]


def nube_trueno(c, k, mundo, q, n, borde, lados, datos):
    """Nube de tormenta: panza azul noche, lomo violeta; cada cara un tono y el canto de arriba más claro."""
    N = len(c.tonos) - 1
    g = grano(c, borde.shape, 3)
    t = 1.9 + n[1] * 1.3 + float(n @ LUZ) * 1.3 + c.r.uniform(-0.5, 0.5) + np.where(g > 0.85, 1, np.where(g < 0.15, -1, 0))
    alto = np.clip(mundo[..., 1] / (c.largo * 0.5), -1, 1)
    t = t + alto * 0.9
    return np.clip(np.where(borde < 1.0, t + 1.6, t), 0, N)


def como_luz(destino, cuerpo, G=np.eye(3), s=1.0, p=(0, 0, 0)):
    """Pasa las caras de un cuerpo a la luz de otro."""
    for pts, n, _ in cuerpo.caras:
        destino.luces.append((pts @ np.asarray(G).T) * s + np.asarray(p, float))


def rayo_kit():
    k = Kit("PoderRayo")
    DENTRO, FUERA = "#FFFDF0", "#FFD23A"
    for nombre, semilla, golpes in (("RayoA", 5, 6), ("RayoB", 12, 7)):
        k.pieza(nombre, relampago(30, semilla, 1.0, golpes), sololuz=True, luz=DENTRO)
        k.pieza(nombre + "Fuera", relampago(30, semilla, 2.0, golpes), sololuz=True, luz=FUERA)
    # centella: zigzag que vuela a −Z, gorda en medio y con dos púas
    eje = np.array([(0.3, -0.2, 3.2), (-0.9, 0.6, 1.9), (1.1, -0.4, 1.5), (-0.8, -0.8, -0.2), (0.9, 0.7, -0.6), (-0.1, 0.0, -3.2)])
    C1 = solo_luz(eje, [0.04, 0.2, 0.28, 0.32, 0.26], 4, 1)
    C2 = solo_luz(np.array([(1.1, -0.4, 1.5), (1.9, -1.0, 2.0), (1.6, -0.7, 3.0)]), [0.17, 0.1], 3, 2)
    C3 = solo_luz(np.array([(-0.8, -0.8, -0.2), (-1.7, 0.1, 0.5), (-1.5, 1.0, 1.6)]), [0.18, 0.11], 3, 3)
    k.pieza("Centella", [(c, np.eye(3), 1, (0, 0, 0)) for c in (C1, C2, C3)], sololuz=True, luz=DENTRO)
    # corona: arcos quebrados parados sobre un círculo y chispas entre ellos
    r = np.random.default_rng(7)
    s = []
    a0 = 0.0
    for j in range(6):
        abre = (78, 52, 70, 48, 74, 58)[j]
        h = (8.8, 5.2, 7.2, 4.8, 8.0, 6.0)[j]
        n = 7
        t = np.linspace(0, 1, n)
        zig = np.where(np.arange(n) % 2 == 1, 1.0, -1.0) * ((t > 0) & (t < 1)) * (1 if j % 2 else -1)
        ang = a0 + abre * t + zig * r.uniform(1, 5, n)
        rad = 7.9 + zig * r.uniform(0.3, 0.8, n) - 1.5 * np.sin(np.pi * t)
        y = h * np.sin(np.pi * t) ** 0.9 + zig * r.uniform(0.3, 0.8, n)
        eje = np.stack([np.sin(np.radians(ang)) * rad, np.maximum(y, 0.3), -np.cos(np.radians(ang)) * rad], 1)
        eje[0, 1] = eje[-1, 1] = -0.2
        gr = 0.15 + 0.3 * np.sin(np.pi * t[:-1]) ** 0.8
        s.append((solo_luz(eje, gr, 4, 20 + j), np.eye(3), 1, (0, 0, 0)))
        # chispa que salta del lomo del arco
        m = eje[3]
        e = rama(m, np.arctan2(m[2], m[0]) + r.uniform(-0.5, 0.5), r.uniform(1.6, 2.6), 30 + j, 2, baja=-r.uniform(0.2, 0.8))
        s.append((solo_luz(e, [0.2, 0.12], 3, 40 + j), np.eye(3), 1, (0, 0, 0)))
        a0 += abre * 0.77
    k.pieza("CoronaRayo", s, sololuz=True, luz=DENTRO)
    # nube de tormenta: bultos de caras grandes, panza aplanada y venas de luz por abajo
    BU = [bola(1.0, 0, 0.16, (1, 0.62, 1), NUBE_T, nube_trueno, 2.2, 60 + i) for i in range(3)]
    for b in BU:
        for i, (p, n, d) in enumerate(b.caras):  # panza plana
            p[:, 1] = np.where(p[:, 1] < -0.3, -0.3 + (p[:, 1] + 0.3) * 0.25, p[:, 1])
            nn = np.cross(p[1] - p[0], p[2] - p[0])
            b.caras[i] = (p, nn / np.linalg.norm(nn), d)
    r = np.random.default_rng(61)
    s = []
    for j in range(15):
        a, d = j * 137.5, 1.25 * np.sqrt(j) * 2.05
        e = 6.2 - 0.42 * d + r.uniform(-0.4, 0.4)
        x, z = np.sin(np.radians(a)) * d * 1.1, -np.cos(np.radians(a)) * d
        s.append((BU[j % 3], aplasta(rot("y", r.uniform(0, 360)), 1, r.uniform(0.9, 1.25), 1), e, (x, -0.7 - 0.06 * d + r.uniform(-0.3, 0.3), z)))
    # venas: zigzags pegados a la panza y dos que cuelgan
    VENAS = Cuerpo(1, 1, ["#FFFFFF"], plano)
    s.append((VENAS, np.eye(3), 1, (0, 0, 0)))
    for j in range(5):
        a = r.uniform(0, TAU)
        p0 = np.array([np.cos(a) * r.uniform(0.5, 3), -2.95, np.sin(a) * r.uniform(0.5, 3)])
        a2 = a + r.uniform(-0.6, 0.6)
        pts = [p0]
        for i in range(4):
            q = pts[-1] + np.array([np.cos(a2 + (0.9 if i % 2 else -0.7)), 0, np.sin(a2 + (0.9 if i % 2 else -0.7))]) * r.uniform(1.5, 2.8)
            q[1] = -2.95 + 0.1 * i - (1.3 * (i == 3) if j < 2 else 0)
            pts.append(q)
        como_luz(VENAS, solo_luz(np.array(pts), [0.24, 0.2, 0.16, 0.1], 3, 70 + j))
    k.pieza("NubeTrueno", s, luz="#E8E4FF")
    k.exportar(SAL)


# ------------------------------------------------------------------ PoderRoca
ROCA = ["#4A423C", "#625950", "#7A7167", "#92897E", "#A8A095", "#BDB5AA", "#D0C9BE", "#E4DED4"]


def roca(c, k, mundo, q, n, borde, lados, datos):
    """Roca clara: un tono por cara según la luz, estratos inclinados, grano grueso, un canto claro y otro hondo."""
    N = len(c.tonos) - 1
    g = grano(c, borde.shape)
    d = c.densidad
    if datos.get("tipo") == "tapa":
        t = 4.2 + float(n @ LUZ) * 1.0 + np.where(g > 0.8, 1, np.where(g < 0.2, -1, 0))
        return np.clip(np.where(borde < 1.0, t - 2.2, np.where(borde < 2.0, t + 1.0, t)), 0, N)
    y = mundo[..., 1]
    t = 2.5 + float(n @ LUZ) * 2.0 + max(0, n[1]) * 1.0 + c.r.uniform(-0.4, 0.4) + (y / c.largo - 0.45) * 1.5
    capa = (y * d + q[..., 0] * d * c.r.uniform(-0.45, 0.45) + c.r.uniform(0, 9)) / datos.get("estrato", 6.0)
    f = capa - np.floor(capa)
    t = t + np.where(f < 0.17, -1.5, 0) + np.where(np.floor(capa) % 2 == 0, 0.5, 0)
    t = t + np.where(g > 0.84, 1.0, np.where(g < 0.18, -1.0, 0))
    if len(lados) == 4:
        t = np.where(lados[2] < 1.0, t + 1.6, t)
        t = np.where(lados[3] < 1.0, t + 1.3, t)
        t = np.where(lados[1] < 1.0, t - 1.2, t)
    else:
        t = np.where(borde < 1.0, t + 1.3, t)
    return np.clip(t, 0, N)


def raja(c, i, semilla, desde=0.04, hasta=0.86, ancho=0.13, pasos=4, sube=0.03):
    """Grieta de luz en zigzag sobre la cara i (un cuadrilátero base-base-arriba-arriba), de abajo hacia arriba."""
    p, n, _ = c.caras[i]
    if len(p) != 4:
        return
    r = np.random.default_rng(semilla)
    P = lambda u, v: (p[0] * (1 - u) + p[1] * u) * (1 - v) + (p[3] * (1 - u) + p[2] * u) * v + n * sube
    u0 = r.uniform(0.35, 0.65)
    pts = [(u0 + (0.17 if j % 2 else -0.17) * r.uniform(0.5, 1.2), desde + (hasta - desde) * (j + r.uniform(-0.25, 0.25) * (0 < j < pasos)) / pasos) for j in range(pasos + 1)]
    w = np.linalg.norm(p[1] - p[0]) * ancho
    lado = uno(p[1] - p[0])
    for j in range(pasos):
        a, b = P(*pts[j]), P(*pts[j + 1])
        wa, wb = w * (1 - j / pasos) ** 0.7, w * (1 - (j + 1) / pasos) ** 0.7 + 0.01
        luz_cara(c, [a - lado * wa, a + lado * wa, b + lado * wb, b - lado * wb], n)
    if pasos >= 4:  # un ramal
        a, b = P(*pts[2]), P(pts[2][0] + r.choice([-1, 1]) * 0.3, pts[2][1] + 0.16)
        luz_cara(c, [a - lado * w * 0.5, a + lado * w * 0.5, b], n)


def laja(alto, ancho, grueso, semilla, tonos=ROCA, pinta=roca, densidad=4, lados=5, picos=(1.0, 0.72), hunde=0.06, rajas=(0,), abre=1.12):
    """Losa parada: prisma chato que se ensancha tantito y arriba se rompe en una cresta de dos picos desiguales."""
    c = Cuerpo(alto, densidad, tonos, pinta, semilla)
    r = np.random.default_rng(semilla + 5)
    ang = np.radians(np.arange(lados) * 360 / lados + r.uniform(-12, 12, lados) + 90)
    base = np.stack([np.cos(ang) * ancho * r.uniform(0.85, 1.1, lados), np.zeros(lados), -np.sin(ang) * grueso * r.uniform(0.8, 1.15, lados)], 1)
    h1 = alto * r.uniform(0.6, 0.72)
    A = base * 0.9 + [0, -hunde * alto, 0]
    B = base * abre + [0, h1, 0] + np.stack([np.zeros(lados), r.uniform(-0.08, 0.08, lados) * alto, np.zeros(lados)], 1)
    lado = r.choice([-1, 1])
    P = [np.array([lado * ancho * 0.62, alto * picos[0], r.uniform(-0.3, 0.3) * grueso]), np.array([-lado * ancho * 0.7, alto * picos[1], r.uniform(-0.3, 0.3) * grueso])]
    cual = [0 if B[i][0] * lado > -0.1 * ancho else 1 for i in range(lados)]
    for i in range(lados):
        j = (i + 1) % lados
        c.cara([A[i], A[j], B[j], B[i]], tipo="lado")
    for i in range(lados):
        j = (i + 1) % lados
        if cual[i] == cual[j]:
            c.cara([B[i], B[j], P[cual[i]]], tipo="pico")
        else:
            c.cara([B[i], B[j], P[cual[j]], P[cual[i]]], tipo="lado")
    for j, i in enumerate(rajas):
        raja(c, i % lados, semilla * 3 + j)
    return c


def prisma(alto, radio, semilla, lados=6, corte=0.35, tonos=ROCA, pinta=roca, densidad=4, hunde=0.4, rajas=(1,), estrato=9.0):
    """Columna de basalto: prisma de seis lados algo chueco con la tapa cortada en sesgo."""
    c = Cuerpo(alto, densidad, tonos, pinta, semilla)
    r = np.random.default_rng(semilla + 9)
    ang = np.radians(np.arange(lados) * 360 / lados + r.uniform(-7, 7, lados))
    base = np.stack([np.cos(ang), np.zeros(lados), -np.sin(ang)], 1) * (radio * r.uniform(0.9, 1.08, lados))[:, None]
    a = r.uniform(0, TAU)
    A = base + [0, -hunde, 0]
    B = base * 1.0 + np.stack([np.zeros(lados), alto - radio * corte + (base[:, 0] * np.cos(a) + base[:, 2] * np.sin(a)) * corte, np.zeros(lados)], 1)
    for i in range(lados):
        j = (i + 1) % lados
        c.cara([A[i], A[j], B[j], B[i]], tipo="lado", estrato=estrato)
    c.cara(list(B), tipo="tapa")
    for j, i in enumerate(rajas):
        raja(c, i % lados, semilla * 5 + j, 0.04, r.uniform(0.5, 0.85), 0.13, 6)
    return c


def roca_kit():
    k = Kit("PoderRoca")
    LZ = "#FFE2A0"
    L = [laja(10, 2.7, 0.8, 1, rajas=(0, 3)), laja(10, 2.1, 0.85, 2, picos=(1.0, 0.7), rajas=(1, 4)), laja(7, 2.5, 0.7, 3, picos=(1.0, 0.82), densidad=5, rajas=(1, 3))]
    E = [cristal(10, 1.25, 5, 0.42, base=0.8, irregular=0.4, semilla=21, densidad=4, tonos=ROCA, pinta=roca, filo=()),
         cristal(8, 1.0, 4, 0.5, base=0.85, irregular=0.45, semilla=22, densidad=4, tonos=ROCA, pinta=roca, filo=()),
         cristal(5, 0.85, 5, 0.5, base=0.8, irregular=0.4, semilla=23, densidad=5, tonos=ROCA, pinta=roca, filo=())]
    for e_, i_ in ((0, 0), (0, 4), (1, 2), (1, 6), (2, 0)):
        raja(E[e_], i_, 5 + i_)
    PIEDRA = [bola(1.0, 0, 0.25, (1, 0.7, 0.9), ROCA, roca, 5, 30 + i) for i in range(2)]

    # la ola: lajas echadas hacia −Z, la más alta en medio; espolones entre ellas y cascajo al frente
    for i, (alto, ancho) in enumerate(((4.3, 2.9), (6.8, 3.7), (9.6, 4.6), (13.2, 5.6))):
        r = np.random.default_rng(140 + i)
        s = []
        n = 3 + (i + 1) // 2
        for j in range(n):
            x = ((j + 0.5) / n - 0.5) * 2 * ancho + r.uniform(-0.2, 0.2)
            lado = abs(x) / ancho
            c = L[(j + i) % 3]
            h = alto * (1.0 - 0.5 * lado ** 1.3 + r.uniform(-0.05, 0.05)) / np.cos(np.radians(30))
            G = rot("z", -x / ancho * 22) @ rot("x", -(30 + r.uniform(-7, 8))) @ rot("y", r.uniform(-25, 25) + (180 if j % 2 else 0))
            s.append((c, G, min(h, alto * 1.12) / c.largo, (x, 0, 0.5 + r.uniform(-0.5, 0.5))))
        for j in range(2 + i):
            x = r.uniform(-1, 1) * ancho
            c = E[(j + i) % 3]
            G = rot("z", -x / ancho * 38) @ rot("x", -r.uniform(40, 60)) @ rot("y", r.uniform(0, 360))
            s.append((c, G, alto * r.uniform(0.42, 0.62) / c.largo, (x * 1.05, 0, -r.uniform(0.2, 1.2))))
        for j in range(2 + i):
            s.append((PIEDRA[j % 2], rot("y", r.uniform(0, 360)) @ rot("x", r.uniform(-30, 30)), alto * r.uniform(0.07, 0.12), (r.uniform(-1, 1) * ancho * 1.15, 0.1, -r.uniform(0.6, 2.0) - 0.1 * alto)))
        k.pieza(f"OlaRoca{i + 1}", s, luz=LZ)

    # la flor: lajas y espolones echados hacia afuera
    r = np.random.default_rng(150)
    s = []
    for j in range(8):
        a = (j + r.uniform(-0.2, 0.2)) * 45
        c = L[j % 3]
        s.append((c, afuera(a, 50 + r.uniform(-7, 7), r.uniform(-20, 20) + (180 if j % 2 else 0)), r.uniform(10.5, 13) / c.largo, rumbo(a, 5.2 * r.uniform(0.92, 1.08))))
    for j in range(8):
        a = (j + 0.5 + r.uniform(-0.2, 0.2)) * 45
        c = E[j % 3]
        s.append((c, afuera(a, 64 + r.uniform(-6, 8), r.uniform(0, 360)), r.uniform(6.5, 9.5) / c.largo, rumbo(a, 7.0 * r.uniform(0.92, 1.08))))
    for j in range(4):
        a = (j + r.uniform(-0.2, 0.2)) * 90 + 20
        c = L[(j + 1) % 3]
        s.append((c, afuera(a, 24 + r.uniform(-6, 6), r.uniform(-30, 30) + (180 if j % 2 else 0)), r.uniform(7.0, 9.6) / c.largo, rumbo(a, 2.3)))
    k.pieza("FlorRoca", s, luz=LZ)

    # columnas de basalto: apretadas, de alturas disparejas, las de afuera un poco abiertas
    C = [prisma(14, 1.2, 1, rajas=(1, 3, 5)), prisma(11, 1.1, 2, rajas=(2, 5)), prisma(8, 1.15, 3, densidad=5, rajas=(0, 3)), prisma(5, 1.05, 4, densidad=5, rajas=(1,))]
    r = np.random.default_rng(160)
    s = [(C[0], rot("y", 15), 1.0, (0.2, 0, 0.3))]
    for j, (a, d, c, e) in enumerate(((20, 2.0, 1, 1.0), (85, 2.1, 0, 0.78), (150, 2.0, 2, 1.0), (205, 2.15, 1, 0.8), (265, 2.0, 0, 0.62), (320, 2.1, 2, 0.72),
                                    (50, 3.2, 3, 1.0), (118, 3.3, 2, 0.5), (180, 3.2, 3, 0.7), (238, 3.3, 3, 1.15), (295, 3.2, 2, 0.42), (350, 3.3, 3, 0.55))):
        G = afuera(a, 2.5 * d + r.uniform(-1.5, 1.5), r.uniform(0, 360)) @ np.diag([1, e, 1])
        s.append((C[c], G, 1.0, rumbo(a, d * 0.98)))
    for j in range(5):
        s.append((PIEDRA[j % 2], rot("y", r.uniform(0, 360)), r.uniform(0.5, 0.8), rumbo(r.uniform(0, 360), r.uniform(3.0, 3.4), 0.2)))
    k.pieza("ColumnaRoca", s, luz=LZ)
    k.exportar(SAL)


# ------------------------------------------------------------------ PoderSombra
SOMBRA = ["#06030E", "#100722", "#1C0D3C", "#2C155C", "#421F84", "#5E2EAA", "#8648D2", "#B880F6"]


def sombra(c, k, mundo, q, n, borde, lados, datos):
    """Negro violeta: casi todo hondo, un tono por cara, vetas apenas, y un canto que agarra luz morada."""
    N = len(c.tonos) - 1
    g = grano(c, borde.shape)
    t = 1.3 + float(n @ LUZ) * 1.5 + c.r.uniform(-0.35, 0.35) + np.where(g > 0.88, 1.0, np.where(g < 0.12, -1.0, 0))
    if "v0" in datos:
        f, v = cruce(lados, datos)
        t = t + v * 1.4
        veta = (q[..., 0] * 0.7 + q[..., 1] + c.r.uniform(0, 9)) * c.densidad / 8
        t = t + np.where(veta - np.floor(veta) < 0.14, 1.0, 0)
        if len(lados) == 4:
            t = np.where(lados[3] < 1.0, t + 2.6, t)
            t = np.where(lados[1] < 1.0, t - 1.0, t)
        else:
            t = np.where(lados[2] < 1.0, t + 2.6, t)
    else:
        t = np.where(borde < 1.0, t + 1.8, t)
    return np.clip(t, 0, N - 1)


def garra(largo, ancho, semilla, curva=95, tramos=5, lados=4, flaco=0.6, densidad=4, tonos=SOMBRA, pinta=sombra, venas=(3,), ladea=0.0, grueso_vena=0.2, potencia=0.75):
    """Espina curva: sube y se dobla hacia −Z como una garra; filo por dentro y lomo de luz por fuera."""
    t = np.linspace(0, 1, tramos + 1)
    th = np.radians(curva) * t ** 1.25
    R = largo / max(1e-6, np.radians(curva))
    dz, dy = -np.sin(th), np.cos(th)
    paso = np.diff(t) * largo
    z = np.concatenate([[0], np.cumsum((dz[:-1] + dz[1:]) / 2 * paso)])
    y = np.concatenate([[0], np.cumsum((dy[:-1] + dy[1:]) / 2 * paso)])
    x = ladea * largo * t ** 2
    eje = np.stack([x, y, z], 1)
    w = ancho * (1 - t[:-1]) ** potencia + 0.02 * ancho
    c = tubo(eje, w, w * flaco, lados, tonos=tonos, pinta=pinta, densidad=densidad, semilla=semilla, largo=largo)
    for k in venas:
        vena(c, k, 0.06, 1.0, grueso_vena)
    c.largo = largo
    return c


def tentaculo(alto, radio, semilla, vueltas=1.6, abre=0.2, tramos=12, densidad=3.5):
    """Tentáculo enroscado: sube en espiral, adelgaza y remata en gancho afilado."""
    r = np.random.default_rng(semilla)
    t = np.linspace(0, 1, tramos + 1)
    f0 = r.uniform(0, TAU)
    A = abre * alto * (0.25 + 1.6 * t) * (1 - t) ** 0.45 + 0.05 * alto * t
    fi = f0 + TAU * vueltas * t ** 0.85
    x, z = A * np.cos(fi), A * np.sin(fi)
    eje = np.stack([x - x[0], alto * t ** 0.92, z - z[0]], 1)
    eje[-1] += [np.cos(fi[-1] + 1.2) * 0.08 * alto, -0.03 * alto, np.sin(fi[-1] + 1.2) * 0.08 * alto]  # el gancho
    w = radio * (1 - t[:-1]) ** 0.8 + 0.03 * radio
    w[0] *= 1.25
    c = tubo(eje, w, w * 0.85, 5, tuerce=200, tonos=SOMBRA, pinta=sombra, densidad=densidad, semilla=semilla, largo=alto)
    vena(c, 0, 0.03, 1.0, 0.3)
    vena(c, 2, 0.1, 0.8, 0.2)
    return c


def sol_negro(c, k, mundo, q, n, borde, lados, datos):
    """Esfera negra: lo más hondo de frente y un velo violeta hacia la orilla."""
    orilla = 1 - abs(n[2])
    t = -0.3 + orilla ** 2.5 * 4.6 + c.r.uniform(-0.4, 0.4)
    return np.clip(np.where(borde < 0.8, t + 0.8, t), 0, 5)


def sombra_kit():
    k = Kit("PoderSombra")
    LZ = "#C98BFF"
    GA = [garra(10, 1.5, 1, 100), garra(10, 1.25, 2, 70, ladea=0.12), garra(10, 1.7, 3, 125, flaco=0.5, ladea=-0.1)]
    GC = [garra(4, 0.6, 4, 80, 3, 3, densidad=6, venas=()), garra(4, 0.7, 5, 110, 3, 3, densidad=6, venas=(), ladea=0.15)]
    # orbe: esfera facetada con grietas de luz y púas que se le escapan en remolino
    ORB = agrieta(bola(1.45, 1, 0.07, (1, 1, 1), SOMBRA, sombra, 5, 2), 4, 5, 6, ancho=0.07)
    r = np.random.default_rng(71)
    s = [(ORB, np.eye(3), 1, (0, 0, 0))]
    for j in range(10):
        yy = 1 - 2 * (j + 0.5) / 10
        d = uno([np.cos(j * 2.4) * np.sqrt(1 - yy * yy), yy, np.sin(j * 2.4) * np.sqrt(1 - yy * yy)])
        eje = uno(np.cross([0, 1, 0], d))
        G0 = rot(eje, np.degrees(np.arccos(np.clip(d[1], -1, 1)))) @ rot("y", r.uniform(0, 360))
        h = (2.0, 1.3, 2.5, 1.2, 1.8, 2.7, 1.4, 2.2, 1.2, 1.7)[j]
        c = GA[j % 3] if h > 1.8 else GC[j % 2]
        s.append((c, G0 @ np.diag([1.5, 1, 1.5]), h / c.largo, d * 1.05))
    k.pieza("OrbeNegro", s, luz=LZ)

    def corona(radio, cuantas, largos, ladeo, semilla, hacia=0.0, chicas=0, radio_chicas=1.2, ancho=1.0):
        r = np.random.default_rng(semilla)
        s = []
        for j in range(cuantas):
            a = (j + r.uniform(-0.18, 0.18)) * 360 / cuantas
            h = largos[0] + (largos[1] - largos[0]) * ((j * 0.618 + r.uniform(0, 0.2)) % 1)
            c = GA[(j * 2 + j // 2) % 3]
            s.append(pon(c, h, a, ladeo + r.uniform(-6, 6), rumbo(a, radio * r.uniform(0.95, 1.05), -0.03 * h), gira=hacia + r.uniform(-18, 18), espejo=bool(j % 2), ancho=ancho))
        for j in range(chicas):
            a = (j + 0.5 + r.uniform(-0.25, 0.25)) * 360 / chicas
            c = GC[j % 2]
            s.append(pon(c, largos[1] * r.uniform(0.3, 0.45), a, ladeo * 0.8 + 25 + r.uniform(-8, 8), rumbo(a, radio * radio_chicas * r.uniform(0.95, 1.05), -0.1), gira=r.uniform(-40, 40), ancho=1.3))
        return s
    # la flor: afuera garras que se abren y levantan la punta; adentro garras altas que se cierran
    k.pieza("FlorSombraA", corona(9.4, 10, (7.6, 10.2), 86, 81, hacia=180, chicas=10, radio_chicas=1.15, ancho=1.5), luz=LZ)
    GA[:] = [garra(15, 1.9, 6, 62, 6), garra(15, 1.6, 7, 80, 6, ladea=0.1), garra(15, 2.1, 8, 48, 6, flaco=0.5, ladea=-0.08)]
    k.pieza("FlorSombraB", corona(2.9, 7, (12.6, 14.8), 15, 82, hacia=180, chicas=7, radio_chicas=1.25, ancho=1.0), luz=LZ)
    T = [tentaculo(10, 1.05, 1, 1.4, 0.2, 10), tentaculo(15, 1.4, 2, 1.9, 0.17, 14)]
    r = np.random.default_rng(83)
    for nombre, c, n in (("TentaculoA", T[0], 4), ("TentaculoB", T[1], 5)):
        s = [(c, np.eye(3), 1, (0, -0.02 * c.largo, 0))]
        for j in range(n):
            a = j * 360 / n + r.uniform(-20, 20)
            s.append(pon(GC[j % 2], c.largo * r.uniform(0.16, 0.26), a, 38 + r.uniform(-8, 8), rumbo(a, c.largo * 0.085, -0.1), gira=r.uniform(-40, 40), ancho=1.4))
        k.pieza(nombre, s, luz=LZ)
    # sol negro: esfera y, detrás de su orilla, corona de púas de luz de largos desiguales
    ESF = bola(6.0, 2, 0.0, (1, 1, 1), SOMBRA, sol_negro, 2.0, 4)
    COR = Cuerpo(1, 1, ["#FFFFFF"], plano)
    r = np.random.default_rng(84)
    n = 22
    largos = [11.0, 7.6, 9.2, 7.2, 10.2, 8.0, 7.4, 10.8, 7.8, 9.0, 7.3, 10.5, 8.4, 7.5, 9.6, 7.9, 11.0, 7.4, 8.8, 10.0, 7.6, 9.3]
    for j in range(n):
        a = (j + r.uniform(-0.2, 0.2)) * TAU / n
        d = np.array([np.cos(a), np.sin(a), 0.0])
        lado = np.array([-np.sin(a), np.cos(a), 0.0])
        w = 0.5 + 0.09 * (largos[j] - 7)
        b = d * 5.5
        tip = d * largos[j] + lado * r.uniform(-0.5, 0.5)
        for z0, z1 in ((-0.35, 0.35),):
            A_, B_, C_, D_ = b + lado * w, b + [0, 0, -0.4], b - lado * w, b + [0, 0, 0.4]
            for tri in ((A_, B_, tip), (B_, C_, tip), (C_, D_, tip), (D_, A_, tip)):
                luz_cara(COR, tri, np.cross(tri[1] - tri[0], tri[2] - tri[0]) if False else (np.mean(tri, 0) - (b + d * 1.0)))
    for j in range(7):  # unas cuantas se salen del plano para que de lado no sea una lámina
        a = j * TAU / 7 + 0.3
        ladeo = (0.5 if j % 2 else -0.5)
        d = uno([np.cos(a), np.sin(a), ladeo])
        lado = uno(np.cross(d, [0, 0, 1]))
        otro = np.cross(d, lado)
        b, tip = d * 5.4, d * r.uniform(7.4, 8.6)
        A_, B_, C_, D_ = b + lado * 0.4, b + otro * 0.4, b - lado * 0.4, b - otro * 0.4
        for tri in ((A_, B_, tip), (B_, C_, tip), (C_, D_, tip), (D_, A_, tip)):
            luz_cara(COR, tri, np.mean(tri, 0) - (b + d * 1.0))
    # aro fino pegado a la orilla
    m = 28
    for j in range(m):
        a0, a1 = j * TAU / m, (j + 1) * TAU / m
        P = lambda a, rr: np.array([np.cos(a) * rr, np.sin(a) * rr, 0.0])
        luz_doble(COR, [P(a0, 5.7), P(a1, 5.7), P(a1, 6.55), P(a0, 6.55)])
    k.pieza("SolNegro", [(ESF, np.eye(3), 1, (0, 0, 0)), (COR, np.eye(3), 1, (0, 0, 0))], luz=LZ)
    k.exportar(SAL)


# ------------------------------------------------------------------ PoderCosmos
ASTRO = ["#1A3AA6", "#2C74DE", "#52B2F4", "#98E2FF", "#E6FBFF", "#F6A6EE", "#EE58CC", "#C21CA2"]


def astro(c, k, mundo, q, n, borde, lados, datos):
    """Cristal de estrella: celeste que según la luz va de azul a casi blanco, y la punta se vuelve magenta."""
    f, v = cruce(lados, datos)
    luz = float(n @ LUZ)
    t = 1.6 + luz * 1.6 + c.r.uniform(-0.3, 0.3) + f * 0.8
    veta = (q[..., 0] + q[..., 1] * 0.6 + c.r.uniform(0, 9)) * c.densidad / 7
    t = t + np.where(veta - np.floor(veta) < 0.2, 1.0, 0)
    t = np.clip(t, 0, 4)
    d = np.abs(((q[..., 0] * c.densidad / 5.0) % 1) - 0.5) * 0.12
    t = np.where(v + d > 0.86, 7 - (luz > 0.2), np.where(v + d > 0.7, 6 - (luz > 0.2), np.where(v + d > 0.58, 5, t)))
    return np.where((borde < 1.0) & (v < 0.55), 4, t)


BANDAS = ["#2A1E70", "#4A36B0", "#6E58D8", "#3E8CE6", "#62BCF6", "#9CE0FF", "#DDF6FF", "#F2A8EC"]


def planeta_bandas(c, k, mundo, q, n, borde, lados, datos):
    """Planeta de gas: bandas horizontales celestes y violeta de anchos desiguales, con el borde ondulado y una mancha clara."""
    N = len(c.tonos) - 1
    y = mundo[..., 1] / (c.largo / 2)
    a = np.arctan2(mundo[..., 2], mundo[..., 0])
    y2 = y + 0.035 * np.sin(a * 5 + y * 9) + 0.02 * np.sin(a * 11)
    tabla = np.array([1, 2, 0, 3, 5, 4, 6, 3, 1, 2, 5, 4, 0, 2, 1, 3, 5, 6, 4, 2, 0, 1])
    t = tabla[np.clip(((y2 + 1) / 2 * len(tabla)).astype(int), 0, len(tabla) - 1)].astype(float)
    mancha = ((a - 0.9) / 0.55) ** 2 + ((y + 0.28) / 0.16) ** 2
    t = np.where(mancha < 1, 7, np.where(mancha < 1.7, 6, t))
    return np.clip(t + (float(n @ LUZ) < -0.25) * -1, 0, N)


LUNA = ["#3A0C4E", "#5C1470", "#861C92", "#B426B0", "#D844C6", "#F070DA", "#FBA6EE", "#FFE2FA"]


def planeta_roca(c, k, mundo, q, n, borde, lados, datos):
    """Planeta magenta: un tono por cara, cráteres (aro claro, fondo hondo) y grietas que alumbran."""
    N = len(c.tonos) - 1
    g = grano(c, borde.shape)
    t = 3.0 + float(n @ LUZ) * 0.9 + c.r.uniform(-0.25, 0.25) + np.where(g > 0.88, 1, np.where(g < 0.1, -1, 0))
    d = mundo / np.maximum(1e-6, np.linalg.norm(mundo, axis=-1, keepdims=True))
    for cx, r0 in c.crateres:
        ang = np.arccos(np.clip(d @ cx, -1, 1))
        t = np.where(ang < r0 * 0.7, t - 2.2, np.where(ang < r0, t + 2.2, t))
    for i in datos.get("grieta", ()):
        t = np.where(lados[i] < 0.9, 7, np.where(lados[i] < 1.8, 6, t))
    return np.clip(t, 0, N)


ANILLO = ["#24185A", "#3E2C96", "#2460BC", "#3E98D8", "#7CC4E8", "#C86EC0", "#B4349C", "#D89C2C"]


def anillo_bandas(c, k, mundo, q, n, borde, lados, datos):
    """Anillo: bandas de colores según el radio."""
    r = np.hypot(mundo[..., 0], mundo[..., 2])
    tabla = np.array([0, 1, 1, 2, 3, 3, 4, 3, 2, 1, 5, 6, 6, 5, 4, 7, 7, 4, 3, 2, 2, 1, 0, 1, 5, 6, 5, 3, 2, 1, 0, 0])
    i = np.clip(((r - 5.0) / 4.1 * len(tabla)).astype(int), 0, len(tabla) - 1)
    t = tabla[i].astype(float)
    polvo = c.r.random(t.shape) < 0.07
    return np.where(polvo, np.clip(t - 1, 0, 7), t)


def hoyo(c, k, mundo, q, n, borde, lados, datos):
    return np.full(borde.shape, 2.0 if abs(n[1]) > 0.8 else (1.0 if abs(n[1]) > 0.45 else 0.0))


def arco_luz(c, r0, r1, a0, a1, ancho, y=0.0, pasos=4, doble=True, sube=0.0):
    """Veta de luz plana en XZ: un arco de a0 a a1 (radianes) que va del radio r0 al r1, afilado en las puntas."""
    t = np.linspace(0, 1, pasos + 1)
    a, r = a0 + (a1 - a0) * t, r0 + (r1 - r0) * t
    w = ancho * np.sin(np.pi * np.clip(t, 0.0, 1.0)) ** 0.6
    P = lambda i, s: np.array([np.cos(a[i]) * (r[i] + s * w[i]), y + sube * t[i], np.sin(a[i]) * (r[i] + s * w[i])])
    for i in range(pasos):
        if i == 0:
            q = [P(0, 0), P(1, 1), P(1, -1)]
        elif i == pasos - 1:
            q = [P(i, -1), P(i, 1), P(i + 1, 0)]
        else:
            q = [P(i, -1), P(i, 1), P(i + 1, 1), P(i + 1, -1)]
        if doble:
            luz_doble(c, q)
        else:
            luz_cara(c, q, (0, 1, 0))


def cosmos_kit():
    k = Kit("PoderCosmos")
    LZ = "#FFFFFF"
    # estrella de cristal: 4 puntas largas, 4 cortas y dos chatas al frente y atrás
    PL = gema(2.1, 0.5, 0.36, 0.2, ASTRO, astro, 7, 1)
    PC = gema(1.15, 0.36, 0.3, 0.26, ASTRO, astro, 8, 2)
    PF = gema(0.8, 0.5, 0.5, 0.3, ASTRO, astro, 8, 3)
    for c_ in (PL, PC):
        vena(c_, 1, 0.1, 1.0, 0.22)
        vena(c_, 3, 0.1, 1.0, 0.22)
    s = []
    for j in range(4):
        s.append((PL, rot("z", j * 90 + 8) @ rot("y", 12), 1.0 if j % 2 == 0 else 0.86, (0, 0, 0)))
        s.append((PC, rot("z", j * 90 + 53) @ rot("y", -20), 1.0 if j % 2 else 0.8, (0, 0, 0)))
    s += [(PF, rot("x", 90), 1, (0, 0, 0)), (PF, rot("x", -90), 1, (0, 0, 0))]
    k.pieza("EstrellaC", s, luz=LZ)
    # planeta de bandas, con el eje ladeado y un hilo de luz en el ecuador
    PA = esfera(3.0, 12, 8, BANDAS, planeta_bandas, 4)
    for j in range(12):
        if j % 4 == 3:
            continue
        a0, a1 = j * TAU / 12, (j + 1) * TAU / 12
        P = lambda a, y: np.array([np.cos(a) * 3.05, y, np.sin(a) * 3.05]) * [1, 1, 1]
        luz_cara(PA, [P(a0, 0.34), P(a1, 0.34), P(a1, 0.52), P(a0, 0.52)], P((a0 + a1) / 2, 0))
    k.pieza("PlanetaA", [(PA, rot("z", 18) @ rot("x", -12), 1, (0, 0, 0))], luz="#DDF6FF")
    PB = bola(2.5, 1, 0.07, (1, 0.96, 1), LUNA, planeta_roca, 5, 6)
    r = np.random.default_rng(91)
    PB.crateres = [(uno(r.normal(size=3)), r.uniform(0.22, 0.46)) for _ in range(8)]
    agrieta(PB, 4, 5, 8, ancho=0.1)
    k.pieza("PlanetaB", [(PB, rot("y", 30), 1, (0, 0, 0))], luz="#FFD0F6")
    # anillo: tres aros con huecos, dos gajos distintos repetidos, por arriba y por abajo
    GAJ = []
    for g in range(2):
        c = Cuerpo(1, 5, ANILLO, anillo_bandas, 30 + g)
        a1 = TAU / 24
        for r0, r1 in ((5.0, 6.3), (6.55, 8.1), (8.35, 9.0)):
            P = lambda a, rr, y=0.0: np.array([np.cos(a) * rr, y, -np.sin(a) * rr])
            c.cara([P(0, r0, 0.05), P(0, r1, 0.05), P(a1, r1, 0.05), P(a1, r0, 0.05)])
            c.cara([P(0, r0, -0.05), P(a1, r0, -0.05), P(a1, r1, -0.05), P(0, r1, -0.05)])
        if g == 0:
            luz_doble(c, [P(0, 6.38), P(0, 6.48), P(a1, 6.48), P(a1, 6.38)])
        else:
            luz_doble(c, [P(0, 8.18), P(0, 8.28), P(a1 * 0.8, 8.28), P(a1 * 0.8, 8.18)])
        GAJ.append(c)
    k.pieza("AnilloSaturno", [(GAJ[(j % 3 == 0) * 1], rot("y", j * 15), 1, (0, 0, 0)) for j in range(24)], luz=LZ)
    # agujero negro: esfera negra y disco de vetas de luz, ladeado
    HOY = esfera(3.5, 12, 8, ["#020106", "#1A0C3A", "#3A1A6E"], hoyo, 2)
    DIS = Cuerpo(1, 1, ["#FFFFFF"], plano)
    r = np.random.default_rng(92)
    for j in range(12):  # aro pegado a la esfera
        arco_luz(DIS, 3.95, 3.95, j * TAU / 12, (j + 1) * TAU / 12 + 0.3, 0.3, pasos=2)
    for j in range(28):
        a0 = r.uniform(0, TAU)
        r0 = 4.5 + 7.5 * ((j * 0.618) % 1) ** 1.25
        largo = r.uniform(0.5, 1.5) * (1 if r0 > 7 else 1.5)
        arco_luz(DIS, r0, min(12.0, r0 + r.uniform(0.2, 0.9)), a0, a0 + largo, r.uniform(0.2, 0.5) * (1.25 - r0 / 16), pasos=4, sube=r.uniform(-0.3, 0.3))
    G0 = rot("z", 16) @ rot("x", -14)
    k.pieza("AgujeroNegro", [(HOY, np.eye(3), 1, (0, 0, 0)), (DIS, G0, 1, (0, 0, 0))], luz="#FFE6B0")
    k.exportar(SAL)


# ------------------------------------------------------------------ PoderLuz
ORO = ["#4A2406", "#74390A", "#9C560E", "#C27A12", "#E0A01C", "#F4C43C", "#FFE27C", "#FFF6CC"]
TURQUESA = ["#053A44", "#0A5E68", "#10868C", "#1CB0AE", "#40D2C8", "#7EEBDD", "#BEF8EE", "#F0FFFA"]
VIOLETA = ["#2A0E6E", "#44189E", "#6428C8", "#8A44E8", "#AE70F8", "#CFA4FF", "#EAD6FF", "#FFFFFF"]


def oro(c, k, mundo, q, n, borde, lados, datos):
    """Oro bruñido: un tono por cara, reflejos en diagonal y cantos vivos."""
    N = len(c.tonos) - 1
    t = 2.3 + float(n @ LUZ) * 1.6 + c.r.uniform(-0.3, 0.3) + datos.get("mas", 0)
    veta = (q[..., 0] + q[..., 1] * 0.6 + c.r.uniform(0, 9)) * c.densidad / 9
    f = veta - np.floor(veta)
    t = t + np.where(f < 0.18, 1.6, np.where((f > 0.5) & (f < 0.64), -1.0, 0))
    return np.clip(np.where(borde < 1.0, t + 1.7, t), 0, N - 1)


def pluma(c, k, mundo, q, n, borde, lados, datos):
    """Pluma: barbas en diagonal y el cañón claro."""
    N = len(c.tonos) - 1
    f, v = cruce(lados, datos)
    barba = (q[..., 0] * 1.2 + q[..., 1] + c.r.uniform(0, 5)) * c.densidad / 4
    t = 2.6 + float(n @ LUZ) * 1.6 + np.where(barba - np.floor(barba) < 0.3, -1.2, 0) + v * 1.2
    return np.clip(np.where(borde < 1.0, t + 2, t), 0, N)


def cara_hacia(c, pts, hacia, **datos):
    p = np.array(pts, float)
    if np.cross(p[1] - p[0], p[2] - p[0]) @ np.asarray(hacia, float) < 0:
        p = p[::-1]
    c.cara(p, **datos)


def gajo_sol(abre, aro, rayos, semilla, alto=0.45, densidad=4, tramos=2, filo=0.13):
    """Un gajo de corona de sol plana en XZ: tramo de aro con lomo y rayos (ángulo, medio ancho, radio de la punta, cuánto se tuerce la punta)."""
    c = Cuerpo(1, densidad, ORO, oro, semilla)
    P = lambda a, r, y=0.0: np.array([np.sin(np.radians(a)) * r, y, -np.cos(np.radians(a)) * r])
    r0, r1, r2 = aro
    for i in range(tramos):
        a0, a1 = abre * i / tramos, abre * (i + 1) / tramos
        for sg in (1, -1):
            cara_hacia(c, [P(a0, r0), P(a1, r0), P(a1, r1, sg * alto), P(a0, r1, sg * alto)], (0, sg, 0), mas=-0.8)
            cara_hacia(c, [P(a0, r1, sg * alto), P(a1, r1, sg * alto), P(a1, r2), P(a0, r2)], (0, sg, 0), mas=0.5)
            q = [P(a0, r0, sg * 0.02), P(a1, r0, sg * 0.02), P(a1, r0 + filo * 0.8, sg * (0.02 + alto * filo * 0.8 / (r1 - r0))), P(a0, r0 + filo * 0.8, sg * (0.02 + alto * filo * 0.8 / (r1 - r0)))]
            luz_cara(c, np.array(q) + [0, sg * 0.03, 0], (0, sg, 0))
    for ang, medio, punta, tuerce in rayos:
        rb = r2 - 0.25 if punta > r2 else r0 + 0.25  # los que apuntan hacia adentro nacen de la orilla de adentro
        d = np.degrees(medio / rb)
        L, Rr = P(ang - d, rb), P(ang + d, rb)
        T = P(ang + tuerce, punta)
        for sg in (1, -1):
            M = P(ang, rb - 0.25 if punta > r2 else rb + 0.25, sg * alto * 0.9)
            for a_, b_, mas in ((L, M, 1.1), (M, Rr, -1.1)):
                cara_hacia(c, [a_, b_, T], (0, sg, 0), mas=mas)
            for a_ in (L, Rr):  # filo de luz en las dos orillas
                dentro = uno(M - a_)
                luz_cara(c, np.array([a_, T, a_ + dentro * filo]) + [0, sg * 0.04, 0], (0, sg, 0))
    return c


def luz_kit():
    k = Kit("PoderLuz")
    LZ = "#FFF6C8"
    G1 = [gajo_sol(45, (5.3, 6.5, 7.7), [(11.25, 1.35, 13.0, 0), (33.75, 1.0, 10.4, 0), (0, 0.6, 3.9, 0), (22.5, 0.6, 4.3, 0)], 1 + i) for i in range(2)]
    k.pieza("SolAlba", [(G1[j % 2], rot("y", -45 * j), 1, (0, 0, 0)) for j in range(8)], luz=LZ)
    G2 = [gajo_sol(60, (2.5, 3.1, 3.8), [(10, 0.75, 6.5, 14), (30, 0.42, 4.6, 6), (44, 0.42, 4.9, 8), (22, 0.4, 1.5, -12)], 5 + i, alto=0.32, densidad=6, filo=0.09) for i in range(2)]
    k.pieza("SolAlbaB", [(G2[j % 2], rot("y", -60 * j), 1, (0, 0, 0)) for j in range(6)], luz=LZ)
    # flecha: punta de oro con aletas, plumas turquesa y vara de luz
    Z = rot("x", -90)  # +Y del cuerpo → −Z
    PUN = gema(2.6, 0.95, 0.34, 0.3, ORO, oro, 8, 11)
    ALE = gema(1.7, 0.42, 0.2, 0.25, ORO, oro, 8, 12)
    PLU = tubo([(0.1, 0, 0), (0.45, 0.6, 0), (0.62, 1.7, 0), (0.25, 2.6, 0)], [0.04, 0.36, 0.45], [0.03, 0.08, 0.08], 4, tonos=TURQUESA, pinta=pluma, densidad=9, semilla=13, largo=2.6)
    VARA = Cuerpo(1, 1, ["#FFFFFF"], plano)
    como_luz(VARA, solo_luz(np.array([(0, 0, -1.6), (0, 0, 1.0), (0, 0, 3.7), (0, 0, 4.0)]), [0.12, 0.13, 0.1], 4, 14))
    s = [(PUN, Z, 1, (0, 0, -1.4)), (ALE, rot("y", 150) @ Z, 1, (0.25, 0, -2.3)), (ALE, rot("y", -150) @ Z, 1, (-0.25, 0, -2.3)), (VARA, np.eye(3), 1, (0, 0, 0))]
    for j in range(3):
        s.append((PLU, rot("z", j * 120 + 30) @ rot("x", 90), 1, (0, 0, 1.3)))
    k.pieza("FlechaRa", s, luz=LZ)
    # punta de lanza: hoja de cristal violeta, guarda de oro con dos cuernos y arranque del asta
    HOJA = cristal(7.4, 0.95, 4, 0.74, base=0.5, irregular=0.05, semilla=16, densidad=6, tonos=VIOLETA, pinta=hielo, filo=(0, 2), desde=0.05, grueso=0.26, hunde=0)
    GUA = tubo([(0, 0, 0), (0, 0.5, 0), (0, 1.3, 0), (0, 1.9, 0), (0, 2.3, 0)], [0.34, 0.42, 0.75, 0.5, 0.3], [0.34, 0.42, 0.6, 0.45, 0.3], 6, tonos=ORO, pinta=oro, densidad=8, semilla=17, punta=False, largo=2.3)
    CUE = garra(2.2, 0.36, 18, 70, 3, 4, tonos=ORO, pinta=oro, densidad=8, venas=())
    k.pieza("PuntaLanza", [(HOJA, aplasta(Z, 1.5, 1, 0.55), 1, (0, 0, 2.2)), (GUA, Z, 1, (0, 0, 4.6)),
                           (CUE, rot("z", 90), 1, (-0.45, 0, 3.2)), (CUE, rot("z", -90), 1, (0.45, 0, 3.2)),
                           (HOJA, aplasta(rot("y", 35) @ Z, 1.3, 1, 0.5), 0.3, (0.35, 0, 2.9)), (HOJA, aplasta(rot("y", -35) @ Z, 1.3, 1, 0.5), 0.3, (-0.35, 0, 2.9))], luz="#F4E4FF")
    # taladro: tres hojas en espiral que se juntan en la punta
    TAL = Cuerpo(1, 0.02, ["#FFFFFF"], plano)
    n = 12
    for h in range(3):
        fi0 = h * TAU / 3
        anillos = []
        for i in range(1, n + 1):
            t = i / n
            Rr = 3.0 * t ** 0.9
            fi = fi0 + TAU * 1.3 * t ** 0.85
            rad = np.array([np.cos(fi), np.sin(fi), 0.0])
            tan = np.array([-np.sin(fi), np.cos(fi), 0.0])
            o = np.array([0, 0, -6 + 12 * t])
            g = 0.05 + 0.1 * t
            anillos.append([o + rad * Rr * 0.3, o + rad * Rr * 0.66 + tan * g * 1.6 + [0, 0, 0.3 * t], o + rad * Rr, o + rad * Rr * 0.66 - tan * g * 1.6 - [0, 0, 0.3 * t]])
        punta = np.array([0, 0, -6.0])
        for kk in range(4):
            cara_hacia(TAL, [anillos[0][kk], anillos[0][(kk + 1) % 4], punta], np.mean([anillos[0][kk], anillos[0][(kk + 1) % 4]], 0) - np.mean(anillos[0], 0))
        for i in range(n - 1):
            for kk in range(4):
                q = [anillos[i][kk], anillos[i][(kk + 1) % 4], anillos[i + 1][(kk + 1) % 4], anillos[i + 1][kk]]
                cara_hacia(TAL, q, np.mean(q, 0) - (np.mean(anillos[i], 0) + np.mean(anillos[i + 1], 0)) / 2)
        cara_hacia(TAL, anillos[-1], (0, 0, 1))
    k.pieza("Taladro", [(TAL, np.eye(3), 1, (0, 0, 0))], sololuz=True, luz=LZ)
    k.exportar(SAL)


KITS = {"PoderFuego": fuego_kit, "PoderRayo": rayo_kit, "PoderRoca": roca_kit, "PoderSombra": sombra_kit, "PoderCosmos": cosmos_kit, "PoderLuz": luz_kit}






if __name__ == "__main__":
    pedidos = [a for a in sys.argv[1:] if a in KITS] or list(KITS)
    for n in pedidos:
        KITS[n]()
