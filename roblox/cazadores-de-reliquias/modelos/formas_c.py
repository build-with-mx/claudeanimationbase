"""Formas del Fénix (caras planas): sus plumas, el fuego celeste con el que renace, la brasa que cae del cielo y lo que queda de él.

Uso: python formas_c.py   arma el kit PoderFenix en sal/
Medidas en studs, frente −Z, las piezas de piso nacen en y = 0. Las plumas apuntan al frente: la punta en −Z y el cañón en +Z.
"""
import numpy as np

from facetas import LUZ, Cuerpo, Kit, rot
from formas_b import LAVA, SAL, agrieta, bola, cara_hacia, fuego, gota, grano, lengua, luz_cara, pon, roca_lava, rumbo, uno

PLUMA = ["#2C0710", "#5A0E18", "#93161D", "#C82A1C", "#EC5A1E", "#FF9426", "#FFC83E", "#FFF0A0"]
CELESTE = ["#0C1C5C", "#153A9C", "#1E62D0", "#2F92F0", "#5CC0FA", "#98E2FF", "#D2F6FF", "#FFFFFF"]
FLAMA = ["#0B1A66", "#123A9E", "#1C62CE", "#2C90EA", "#54B8F8", "#8CDCFF", "#C6F4FF", "#FFFFFF"]
LAVA_AZUL = ["#0E0D16", "#191926", "#282A3C", "#3A4058", "#0F48B4", "#2C90EA", "#8CDCFF", "#F0FCFF"]
CENIZA = ["#1E1A20", "#2D282F", "#3F3940", "#544C54", "#6B626A", "#857B81", "#A2989B", "#FF9A3A"]
Z = rot("x", -90)  # +Y del cuerpo → −Z


# ------------------------------------------------------------------ plumas
def barbas(c, k, mundo, q, n, borde, lados, datos):
    """De la raíz oscura a la punta encendida, con las barbas en diagonal y la orilla viva."""
    N = len(c.tonos) - 1
    t = np.clip(mundo[..., 1] / c.largo, 0, 1)
    raya = (mundo[..., 1] - np.abs(mundo[..., 0]) * 1.15) * c.densidad / 3.4
    b = raya - np.floor(raya)
    tono = 0.9 + t ** 1.25 * (N - 1.7) + float(n @ LUZ) * 0.8 + np.where(b < 0.34, -1.2, 0)
    tono = np.where(np.abs(mundo[..., 0]) < 0.13 * datos.get("ancho", 1), tono + 1.4, tono)
    return np.clip(np.where(borde < 1.0, tono + 1.2, tono), 0, N)


def pluma(largo, ancho, semilla, tonos, dobla=0.07, densidad=8, muescas=(0.38, 0.58, 0.76), grueso=0.1):
    """Una pluma de vuelo: cañón, barba más ancha de un lado, muescas que miran a la punta y un lomo que la dobla hacia atrás."""
    c = Cuerpo(largo, densidad, tonos, barbas, semilla)
    r = np.random.default_rng(semilla)
    est = [(0.0, 0.05), (0.14, 0.07), (0.22, 0.66)]
    for m in muescas:
        w = np.interp(m, [0, 0.4, 0.6, 0.8, 1], [0.6, 1.0, 0.98, 0.72, 0.2])
        est += [(m, w * r.uniform(0.96, 1.06)), (m + 0.02, w * r.uniform(0.7, 0.78))]
    est += [(0.9, 0.46), (1.0, 0.0)]
    P = lambda t, x, f=0.0: np.array([x + 0.05 * largo * np.sin(t * 2.4) * t, t * largo, dobla * largo * t * t + f])
    for i in range(len(est) - 1):
        (t0, w0), (t1, w1) = est[i], est[i + 1]
        for lado, suyo in ((-1, 1.0), (1, 0.74)):
            for f in (-1, 1):
                g0, g1 = f * grueso * (1 - t0 * 0.7), f * grueso * (1 - t1 * 0.7)
                q = [P(t0, 0, g0), P(t0, lado * w0 * ancho * suyo), P(t1, lado * w1 * ancho * suyo), P(t1, 0, g1)]
                if w1 == 0:
                    q = q[:2] + [P(t1, 0)]
                cara_hacia(c, q, (0, 0, f), ancho=ancho)
    for f in (-1, 1):  # el cañón encendido
        for t0, t1 in ((0.0, 0.3), (0.3, 0.62), (0.62, 0.94)):
            a, b = 0.055 * ancho + 0.03, 0.055 * ancho + 0.03 if t1 < 0.9 else 0.01
            s = f * (grueso * 1.1 + 0.02)
            luz_cara(c, [P(t0, -a, s * (1 - t0 * 0.7)), P(t0, a, s * (1 - t0 * 0.7)), P(t1, b, s * (1 - t1 * 0.7)), P(t1, -b, s * (1 - t1 * 0.7))], (0, 0, f))
    return c


# ------------------------------------------------------------------ llamas (las mismas del poder de fuego, con otros colores y otras semillas)
def cuerpos_de(tonos):
    d = dict(tonos=tonos)
    return dict(
        G=[lengua(10, 1.75, 21, 7, onda=0.19, cae=0.30, tuerce=80, **d), lengua(10, 1.95, 22, 7, onda=0.16, cae=0.22, tuerce=-60, parte=0.7, **d), lengua(10, 1.65, 23, 7, onda=0.22, cae=0.34, tuerce=95, parte=0.5, **d)],
        M=[lengua(6, 1.2, 24, 5, onda=0.2, cae=0.3, tuerce=60, densidad=5, **d), lengua(6, 1.35, 25, 5, onda=0.17, cae=0.2, tuerce=-70, parte=0.72, densidad=5, **d)],
        C=[lengua(3, 0.7, 26, 4, onda=0.2, cae=0.3, tuerce=50, densidad=6, venas=False, **d), lengua(3, 0.8, 27, 4, onda=0.17, cae=0.18, tuerce=-50, densidad=6, venas=False, **d)],
        PET=[lengua(11, 2.9, 28, 5, onda=0.10, cae=0.16, tuerce=40, parte=0.62, flaco=0.42, **d), lengua(11, 2.6, 29, 5, onda=0.13, cae=0.22, tuerce=-50, parte=0.5, flaco=0.45, **d)],
        ALTA=[lengua(15, 2.7, 30, 6, onda=0.13, cae=0.10, tuerce=110, parte=0.6, densidad=3.5, **d), lengua(15, 2.4, 31, 6, onda=0.16, cae=0.14, tuerce=-90, parte=0.72, densidad=3.5, **d)],
        GOTA=gota(1.0, 0.24, 32, tonos=tonos))


def manojo(B, alto, semilla, medianas, chicas, abre=1.0):
    G, M, C = B["G"], B["M"], B["C"]
    r = np.random.default_rng(semilla + 70)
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
    for j in range(2 + medianas // 2):
        s.append((B["GOTA"], rot("y", r.uniform(0, 360)) @ rot("z", r.uniform(-25, 25)), alto * r.uniform(0.07, 0.1), (r.uniform(-0.2, 0.2) * alto, alto * r.uniform(0.62, 0.9), -alto * r.uniform(0.25, 0.45))))
    return s


def corona(cuerpos, radio, cuantas, largos, ladeo, semilla, chicos, chicas=0, largo_chicas=(0.3, 0.45), desde=0.0, gira=28, fuera=1.1):
    r = np.random.default_rng(semilla)
    s = []
    for j in range(cuantas):
        a = desde + (j + r.uniform(-0.2, 0.2)) * 360 / cuantas
        h = largos[0] + (largos[1] - largos[0]) * ((j * 0.618 + r.uniform(0, 0.25)) % 1)
        s.append(pon(cuerpos[(j * 2 + j // 3) % len(cuerpos)], h, a, ladeo + r.uniform(-6, 6), rumbo(a, radio * r.uniform(0.94, 1.06), -0.05 * h), gira=r.uniform(-gira, gira), espejo=bool(j % 2), ancho=1.1))
    for j in range(chicas):
        a = desde + (j + 0.5 + r.uniform(-0.2, 0.2)) * 360 / chicas
        h = largos[1] * r.uniform(*largo_chicas)
        s.append(pon(chicos[j % len(chicos)], h, a, ladeo * 1.2 + r.uniform(-6, 10), rumbo(a, radio * fuera * r.uniform(0.95, 1.05), -0.05 * h), gira=r.uniform(-40, 40), espejo=bool(j % 2), ancho=1.2))
    return s


def ascua(B, tonos, semilla):
    """Un carbón que cae: la piedra agrietada abajo y sus llamas arrastradas hacia arriba."""
    r = np.random.default_rng(semilla)
    PIE = agrieta(bola(1.55, 1, 0.2, (1.0, 1.05, 0.95), tonos, roca_lava, 6, semilla), 4, 5, semilla, ancho=0.1)
    s = [(PIE, rot("y", 30) @ rot("z", 12), 1, (0, 1.6, 0))]
    for j in range(6):
        a = j * 60 + r.uniform(-14, 14)
        h = (6.2, 3.6, 5.2, 3.2, 5.8, 4.0)[j]
        c = (B["M"] + B["C"])[j % 4] if h < 4 else B["M"][j % 2]
        s.append(pon(c, h, a, 4 + r.uniform(-3, 5), rumbo(a, 1.05, 1.7), gira=180 + r.uniform(-30, 30), espejo=bool(j % 2), ancho=1.5))
    return s


# ------------------------------------------------------------------ el montón de ceniza
def polvo(c, k, mundo, q, n, borde, lados, datos):
    """Ceniza: un tono por cara, grano grueso, y rescoldos en las grietas de abajo."""
    N = len(c.tonos) - 1
    g = grano(c, borde.shape)
    t = 2.6 + float(n @ LUZ) * 2.2 + c.r.uniform(-0.4, 0.4) + np.where(g > 0.82, 1.0, np.where(g < 0.2, -1.0, 0))
    t = np.clip(np.where(borde < 1.0, t + 0.7, t), 0, N - 1)
    for i in datos.get("grieta", ()):
        t = np.where(lados[i] + (g - 0.5) * 0.8 < 1.1, N, t)
    return t


def fenix_kit():
    k = Kit("PoderFenix")
    LZ, LA = "#FFF2A8", "#E8FBFF"
    PR = [pluma(7, 1.0, 51, PLUMA), pluma(7, 0.86, 52, PLUMA, dobla=0.1, muescas=(0.34, 0.5, 0.68, 0.8))]
    PA = [pluma(7, 1.0, 53, CELESTE), pluma(7, 0.86, 54, CELESTE, dobla=0.1, muescas=(0.34, 0.5, 0.68, 0.8))]
    k.pieza("PlumaBrasa", [(PR[0], Z, 1, (0, 0, 3.5))], luz=LZ)
    k.pieza("PlumaCeleste", [(PA[0], Z, 1, (0, 0, 3.5))], luz=LA)
    # alas enormes de luz que se abren cuando renace: gozne en el origen, abiertas hacia +X y hacia arriba
    for q, s in (("D", 1), ("I", -1)):
        copias = []
        for j in range(9):
            f = j / 8
            a = 8 + 88 * f                      # de casi tendida a casi parada
            largo = 15 + 9 * np.sin(np.pi * (0.25 + 0.6 * f))
            copias.append((PA[j % 2], np.diag([s, 1, 1]) @ rot("z", a - 90) @ rot("y", 12) @ np.diag([1.25, 1, 1.4]), largo / 7, (s * 1.2 * np.cos(np.radians(a)), 1.2 * np.sin(np.radians(a)), 0.18 * j)))
        for j in range(7):                      # las cortas, que tapan el nacimiento de las largas
            f = j / 6
            a = 14 + 78 * f
            copias.append((PA[(j + 1) % 2], np.diag([s, 1, 1]) @ rot("z", a - 90) @ rot("y", -14) @ np.diag([1.5, 1, 1.4]), (8.5 + 3 * np.sin(np.pi * f)) / 7, (s * 0.8 * np.cos(np.radians(a)), 0.8 * np.sin(np.radians(a)), -0.5 + 0.06 * j)))
        k.pieza("AlaCeleste" + q, copias, luz=LA)
    B = cuerpos_de(FLAMA)
    k.pieza("CelesteA", manojo(B, 7, 0, 2, 3), luz=LA)
    k.pieza("CelesteB", manojo(B, 10, 1, 3, 4), luz=LA)
    k.pieza("CelesteC", manojo(B, 14, 2, 4, 4), luz=LA)
    k.pieza("AnilloCeleste", corona([B["M"][0], B["C"][0], B["M"][1], B["M"][0], B["C"][1]], 9.4, 16, (4.2, 8.2), 16, 61, B["C"]), luz=LA)
    k.pieza("FlorCelesteA", corona(B["PET"], 5.0, 9, (9.8, 12.0), 50, 62, B["C"], chicas=9, largo_chicas=(0.34, 0.5), gira=14, fuera=1.4), luz=LA)
    k.pieza("FlorCelesteB", corona(B["ALTA"], 2.3, 6, (12.5, 15.4), 5, 63, B["M"], chicas=6, largo_chicas=(0.36, 0.52), desde=20, gira=60, fuera=1.5), luz=LA)
    R = cuerpos_de(["#6E0A0C", "#A8120C", "#DC2C0A", "#F65C0E", "#FF9214", "#FFC42E", "#FFEA70", "#FFFBD6"])
    k.pieza("Ascua", ascua(R, LAVA, 81), luz="#FFB43C")
    k.pieza("AscuaCeleste", ascua(B, LAVA_AZUL, 82), luz=LA)
    MON = agrieta(bola(5.4, 2, 0.13, (1, 0.46, 0.92), CENIZA, polvo, 5, 91), 5, 7, 91, ancho=0.07)
    CHI = agrieta(bola(1.7, 1, 0.18, (1, 0.55, 0.9), CENIZA, polvo, 5, 92), 1, 3, 92, ancho=0.07)
    k.pieza("MontonCeniza", [(MON, np.eye(3), 1, (0, -0.2, 0)), (CHI, rot("y", 40), 1, (5.6, 0, -3.4)), (CHI, rot("y", 200), 0.8, (-5.4, 0, 3.6)), (CHI, rot("y", 110), 0.55, (3.4, 0, 5.4))], luz="#FF8A2E")
    k.exportar(SAL)


if __name__ == "__main__":
    fenix_kit()
