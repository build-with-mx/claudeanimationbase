"""Formas del Leviatán (caras planas): el agua esculpida de sus golpes. Olas, coronas, remolino, estela, chorro, gotas, espuma y las espinas de coral negro.

Uso: python poder_mar.py            arma el kit PoderMar en sal/
     python poder_mar.py hoja       además la hoja con cada pieza
     python poder_mar.py escena     además la escena de muestra
     python poder_mar.py negro      siluetas en negro, chiquitas
Medidas en studs, frente −Z (hacia allá avanza el agua), las piezas de piso nacen en y = 0.
"""
import sys

import numpy as np

from facetas import LUZ, Cuerpo, Kit, rot
from formas_b import SAL, TAU, cruce, lengua, luz_cara, pon, rumbo, tubo, uno, vena

MAR = ["#062338", "#0B3F63", "#12659A", "#1C93C8", "#35C0E6", "#7FE2F5", "#C9F6FF", "#FFFFFF"]
CORAL = ["#160B2C", "#2A1550", "#4A2688", "#7A48C8", "#A97CF0", "#D9C2FF", "#CFC6A8", "#F4EED6"]   # seis violetas y el hueso de las puntas
LUZ_MAR = "#8FE9FF"       # el juego le pone su color (celeste, o violeta cuando se enfurece)
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16


# ------------------------------------------------------------------ cómo se pinta
def _tono_vertices(lados, tv):
    """Tono de cada pixel a partir del tono de cada vértice de la cara (cuadro o triángulo)."""
    if len(lados) == 4:
        wv = lados[0] / np.maximum(1e-6, lados[0] + lados[2])
        wu = lados[3] / np.maximum(1e-6, lados[3] + lados[1])
        return (1 - wv) * ((1 - wu) * tv[0] + wu * tv[1]) + wv * ((1 - wu) * tv[3] + wu * tv[2])
    s = np.maximum(1e-6, lados[0] + lados[1] + lados[2])
    return (lados[1] * tv[0] + lados[2] * tv[1] + lados[0] * tv[2]) / s


def agua(c, k, mundo, q, n, borde, lados, datos):
    """Agua de estampa: honda abajo y por dentro, viva en medio y blanca en la cresta; vetas en diagonal que siguen de una cara a otra,
    espuma rota donde ya casi es blanca y el cambio de tono con tramado."""
    N = len(c.tonos) - 1
    h, w = borde.shape
    yy, xx = np.mgrid[0:h, 0:w]
    if "tv" in datos:
        t = _tono_vertices(lados, datos["tv"])
    else:                                              # dedos y chorros: de la raíz a la punta, un lado más claro
        f, v = cruce(lados, datos)
        t = datos.get("t0", 0.4) + v ** datos.get("pot", 1.0) * (datos.get("t1", 6.2) - datos.get("t0", 0.4)) + (f - 0.5) * 1.6
    t = t + float(n @ LUZ) * 0.5
    veta = (mundo[..., 0] * 0.55 + mundo[..., 1] * 1.0 + mundo[..., 2] * 0.4) * c.densidad / 9.0 + getattr(c, "fase", 0.0)
    fr = veta - np.floor(veta)
    fuerza = np.clip(t / 3.0, 0.35, 1.0)
    t = t + np.where(fr < 0.13, 1.4, np.where(fr < 0.24, 0.6, np.where((fr > 0.6) & (fr < 0.72), -0.8, 0.0))) * fuerza
    g = np.kron(c.r.random((h // 2 + 1, w // 2 + 1)), np.ones((2, 2)))[:h, :w]
    t = np.where((t > 5.7) & (g > 0.45), N, t)                         # espuma
    t = np.where((t > 4.4) & (t <= 5.7) & (g > 0.9), t + 2, t)         # salpicones
    t = np.where((borde < 1.0) & (t > 2.2), t + 0.8, t)
    return np.clip(np.round(t + (B4[yy % 4, xx % 4] - 0.5) * 0.9), 0, N)


def espuma(c, k, mundo, q, n, borde, lados, datos):
    """Cubo de espuma: casi blanco arriba, sombra celeste a los lados y abajo."""
    N = len(c.tonos) - 1
    h, w = borde.shape
    t = np.full((h, w), 4.9 + float(n @ LUZ) * 1.3 + max(0.0, n[1]) * 1.2)
    if abs(n[1]) < 0.5:
        t = t - 1.6 * (np.arange(h)[:, None] >= h * 0.55)             # la parte de abajo de cada costado, en sombra
    g = c.r.random((h, w))
    t = np.where(g > 0.9, t - 1, t)
    return np.clip(np.round(np.where(borde < 1.0, t + 0.6, t)), 3, N)


def coral(c, k, mundo, q, n, borde, lados, datos):
    """Coral negro: violeta hondo que aclara hacia arriba, nudos oscuros, un canto que agarra luz y la punta de hueso."""
    f, v = cruce(lados, datos)
    t = 0.2 + v * 4.6 + float(n @ LUZ) * 1.1 + c.r.uniform(-0.3, 0.3)
    nudo = (v * c.largo * 0.85 + 0.2 * f + getattr(c, "fase", 0.0)) % 1.0
    t = t + np.where(nudo < 0.2, -1.2, np.where(nudo < 0.32, 0.7, 0.0))
    if len(lados) == 4:
        t = np.where(lados[3] < 1.0, t + 1.6, t)
    t = np.clip(np.round(t), 0, 5)
    hueso = v > datos.get("hueso", 0.8) + 0.05 * np.sin(f * 9)
    return np.where(hueso, np.where(float(n @ LUZ) > 0.1, 7, 6), t)


# ------------------------------------------------------------------ herramientas de forma
def cuad(c, a0, a1, b1, b0, fuera, tv):
    """Cuadro (o triángulo si dos puntas coinciden) que mira hacia `fuera`; su primer lado es siempre a0–a1. tv: tono de a0, a1, b1, b0."""
    p, tv = [np.asarray(x, float) for x in (a0, a1, b1, b0)], list(tv)
    for i in (3, 2, 1):                                               # quita puntas repetidas
        if np.linalg.norm(p[i] - p[i - 1]) < 1e-6:
            p.pop(i), tv.pop(i)
    if len(p) > 2 and np.linalg.norm(p[0] - p[-1]) < 1e-6:
        p.pop(), tv.pop()
    if len(p) < 3:
        return
    n = np.cross(p[1] - p[0], p[2] - p[0])
    if np.linalg.norm(n) < 1e-9:
        return
    if n @ np.asarray(fuera, float) < 0:
        if len(p) == 4:
            p, tv = [p[1], p[0], p[3], p[2]], [tv[1], tv[0], tv[3], tv[2]]
        else:
            p, tv = [p[1], p[0], p[2]], [tv[1], tv[0], tv[2]]
    c.cara(p, tv=tv)


def doble(c, pts, tv):
    """Lámina de dos caras (un dedo plano, una gota de la orilla)."""
    p = [np.asarray(x, float) for x in pts]
    c.cara(p, tv=list(tv))
    c.cara(p[::-1], tv=list(tv)[::-1])


def barre(c, S, T, tapas=(True, True), trozos=None):
    """Cuerpo barrido: S[j][k] = punto k de la sección j (cada sección es un anillo cerrado), T[j][k] su tono. Las tapas se parten en
    `trozos` (listas de índices del anillo, cada una convexa) o salen de abanico."""
    S, T = np.asarray(S, float), np.asarray(T, float)
    nj, nk = S.shape[:2]
    cen = S.mean(1)
    for j in range(nj - 1):
        tg = uno(cen[j + 1] - cen[j])
        r = S[j] - cen[j]
        giro = sum(np.cross(r[k], r[(k + 1) % nk]) @ tg for k in range(nk))
        for k in range(nk):
            m = (k + 1) % nk
            fuera = np.cross(S[j][m] - S[j][k] + S[j + 1][m] - S[j + 1][k], tg) * (1 if giro > 0 else -1)
            cuad(c, S[j][k], S[j + 1][k], S[j + 1][m], S[j][m], fuera, (T[j][k], T[j + 1][k], T[j + 1][m], T[j][m]))
    for j, lado in ((0, -1), (nj - 1, 1)):
        if not tapas[0 if lado < 0 else 1]:
            continue
        tg = uno(cen[1] - cen[0]) if lado < 0 else uno(cen[-1] - cen[-2])
        for idx in (trozos or [list(range(nk))]):
            p, tv = [S[j][i] for i in idx], [T[j][i] for i in idx]
            if np.cross(p[1] - p[0], p[2] - p[0]) @ (tg * lado) < 0:
                p, tv = p[::-1], tv[::-1]
            c.cara(p, tv=tv)


def filo(c, a, b, hacia, ancho, fuera, sube=0.04, punta=(1.0, 1.0)):
    """Raya de luz pegada al canto a–b, que entra `ancho` hacia `hacia`."""
    a, b, h, f = np.asarray(a, float), np.asarray(b, float), uno(hacia), uno(fuera) * sube
    luz_cara(c, [a + f, b + f, b + f + h * ancho * punta[1], a + f + h * ancho * punta[0]], fuera)


def nuevo(largo, densidad, semilla, tonos=MAR, pinta=agua):
    c = Cuerpo(largo, densidad, tonos, pinta, semilla)
    c.fase = float(np.random.default_rng(semilla).uniform(0, 1))
    return c


def ajusta(copias, tam=(None, None, None), piso=None, centra=(True, False, True)):
    """Estira el conjunto para que mida justo `tam` (None = ese eje no se toca); `piso` deja su punto más bajo ahí y `centra` lo centra por eje."""
    P = np.concatenate([(np.concatenate([p for p, _, _ in c.caras] + list(c.luces)) @ np.asarray(G, float).T) * s + np.asarray(en, float) for c, G, s, en in copias])
    lo, hi = P.min(0), P.max(0)
    k = np.array([1.0 if t is None else t / (h - l) for t, l, h in zip(tam, lo, hi)])
    mueve = np.array([-(l + h) / 2 * e if ce else 0.0 for l, h, e, ce in zip(lo, hi, k, centra)])
    if piso is not None:
        mueve[1] = piso - lo[1] * k[1]
    K = np.diag(k)
    return [(c, K @ np.asarray(G, float), s, K @ np.asarray(en, float) + mueve) for c, G, s, en in copias]


CUBOS = []


def cubos_base():
    """Tres cubitos de espuma distintos (uno achaflanado); todos los montones los repiten girados y a otra escala."""
    if CUBOS:
        return CUBOS
    for s, (ax, ay, az) in enumerate(((1, 1, 1), (1.25, 0.8, 1), (0.9, 1.1, 0.8))):
        c = Cuerpo(1, 4, MAR, espuma, 300 + s)
        x, y, z = ax / 2, ay / 2, az / 2
        V = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5)):
            c.cara([V[i] for i in f])
        if s < 2:                                                       # un destello encima
            c.luces.append(np.array([(-x * 0.7, y + 0.03, -z * 0.7), (-x * 0.7, y + 0.03, z * 0.7), (x * 0.7, y + 0.03, z * 0.7), (x * 0.7, y + 0.03, -z * 0.7)]))
        CUBOS.append(c)
    return CUBOS


def cubo(en, lado, semilla=0):
    """Una copia de cubito de espuma en `en`, de `lado` studs, derecha y sobre la rejilla."""
    return (cubos_base()[semilla % 3], np.eye(3), lado, np.round(np.asarray(en, float) * 4) / 4)


def dedos(semilla, tonos=MAR):
    """Dedos de agua: láminas que se curvan y acaban partidas. Grandes, medianos y chicos; se repiten por todo el kit."""
    d = dict(tonos=tonos, pinta=agua)
    D = dict(
        G=[lengua(10, 2.3, semilla + 1, 5, onda=0.10, cae=0.34, tuerce=40, parte=0.62, flaco=0.34, densidad=2.6, **d),
           lengua(10, 2.0, semilla + 2, 5, onda=0.14, cae=0.26, tuerce=-55, parte=0.5, flaco=0.38, densidad=2.6, **d),
           lengua(10, 2.5, semilla + 3, 5, onda=0.08, cae=0.42, tuerce=30, parte=0.72, flaco=0.3, densidad=2.6, **d)],
        M=[lengua(6, 1.5, semilla + 4, 4, onda=0.14, cae=0.36, tuerce=50, parte=0.6, flaco=0.36, densidad=3.2, **d),
           lengua(6, 1.3, semilla + 5, 4, onda=0.18, cae=0.24, tuerce=-60, parte=0.7, flaco=0.4, densidad=3.2, **d)],
        C=[lengua(3, 0.8, semilla + 6, 3, onda=0.16, cae=0.3, tuerce=40, flaco=0.42, densidad=4, venas=False, **d),
           lengua(3, 0.7, semilla + 7, 3, onda=0.2, cae=0.2, tuerce=-40, flaco=0.45, densidad=4, venas=False, **d)])
    for cs in D.values():
        for c in cs:
            c.fase = float(c.r.uniform(0, 1))
    return D


def dedo(largo, ancho, semilla, curva=110, tramos=3, lados=3, densidad=3.2, t0=3.0, t1=7.4):
    """Dedo de agua con forma de garra: nace hacia +Y y se enrosca hacia −Z; la punta ya es espuma."""
    t = np.linspace(0, 1, tramos + 1)
    th = np.radians(curva) * t ** 1.2
    paso = np.diff(t) * largo
    dz, dy = -np.sin(th), np.cos(th)
    z = np.concatenate([[0], np.cumsum((dz[:-1] + dz[1:]) / 2 * paso)])
    y = np.concatenate([[0], np.cumsum((dy[:-1] + dy[1:]) / 2 * paso)])
    w = ancho * (1 - t[:-1]) ** 0.6 + 0.03 * ancho
    c = tubo(np.stack([0 * t, y, z], 1), w, w * 0.6, lados, fase=0.5, tonos=MAR, pinta=agua, densidad=densidad, semilla=semilla, largo=largo)
    c.fase = float(np.random.default_rng(semilla).uniform(0, 1))
    for d in c.caras:
        d[2].update(t0=t0, t1=t1)
    vena(c, 0, 0.1, 0.92, 0.3)
    c.largo = largo
    c.punta = np.array([0, y[-1], z[-1]])
    return c


GARRAS = []


def garras():
    if not GARRAS:
        GARRAS.extend([dedo(4, 1.5, 501, 120), dedo(4, 1.2, 502, 85, tramos=2)])
    return GARRAS


def garra_en(en, largo, yaw, sube, cual, semilla, ancho=1.0, cubito=True):
    """Una garra de agua en `en`: sale hacia −Z girada `yaw` y levantada `sube` grados; con su cubo de espuma en la punta."""
    c = garras()[cual]
    G = rot("y", yaw) @ rot("x", -(90 - sube)) @ np.diag([ancho, 1, ancho])
    k = largo / c.largo
    s = [(c, G, k, np.asarray(en, float))]
    if cubito:
        s.append(cubo(np.asarray(en, float) + (G @ c.punta) * k + [0, -0.2, 0], 0.32 + 0.09 * largo, semilla))
    return s


# ------------------------------------------------------------------ gotas
def gota_mar(largo, semilla, lados=5, gorda=0.36, densidad=5):
    """Gota gorda de caras planas, centrada en el origen: panza abajo, cola hacia +Y."""
    c = nuevo(largo, densidad, semilla)
    r = np.random.default_rng(semilla)
    R = gorda * largo
    y0 = -largo / 2
    a = np.arange(lados) * TAU / lados + r.uniform(0, 1)
    A = np.stack([np.cos(a) * R * 0.72, np.full(lados, y0 + 0.12 * largo), np.sin(a) * R * 0.72], 1) * r.uniform(0.92, 1.08, (lados, 1))
    B = np.stack([np.cos(a + 0.3) * R, np.full(lados, y0 + 0.36 * largo), np.sin(a + 0.3) * R], 1)
    P0, P1 = np.array([0, y0, 0]), np.array([0.1 * largo, largo / 2, 0.04 * largo])
    for i in range(lados):
        j = (i + 1) % lados
        m = (A[i] + A[j]) / 2
        cuad(c, P0, P0, A[j], A[i], m - [0, y0 + 0.2 * largo, 0], (0.2, 0.2, 1.2, 1.2))
        cuad(c, A[i], A[j], B[j], B[i], m * [1, 0, 1], (1.2, 1.2, 2.6, 2.6))
        cuad(c, B[i], B[j], P1, P1, (B[i] + B[j]) / 2 * [1, 0, 1] + [0, 0.3 * R, 0], (2.6, 2.6, 4.8, 4.8))
    luz_cara(c, [B[0] * 1.03, B[1] * 1.03, (B[0] + B[1]) * 0.13 + P1 * 0.74], (B[0] + B[1]) * [1, 0, 1])
    return c


# ------------------------------------------------------------------ olas
def perfil_ola(k=1.0, e=0.5):
    """Corte de la pared de agua (z, y, tono), del pie de atrás al pie de adelante: lomo, cresta que se enrosca hacia −Z, labio y panza cóncava.
    k = qué tan alta, e = qué tan lejos llega el labio."""
    a = 1.5 * (e - 0.5)
    return [(4.5, -0.6, 0.6), (3.9, 3.0 * k, 1.4), (3.0, 6.2 * k, 2.4), (1.4, 8.8 * k, 3.4), (-1.0 - 0.3 * a, 10.2 * k, 3.6), (-2.6 - 0.6 * a, 9.5 * k - 0.2 * a, 4.8),
            (-3.4 - 0.6 * a, 7.5 * k - 0.5 * a, 7.0), (-2.3 - 0.4 * a, 8.0 * k, 3.6), (-1.0, 7.6 * k, 2.0), (0.8, 5.6 * k, 0.6), (1.2, 3.0 * k, 0.0), (0.2, 1.0, 1.0), (-3.0, -0.6, 2.8)]


TROZOS_OLA = [[0, 11, 12], [0, 1, 10, 11], [1, 2, 9, 10], [2, 3, 8, 9], [3, 4, 7, 8], [4, 5, 6, 7]]


def ola_mar(semilla, ks, es, cuelga, espumas):
    """Tramo de 15 de ancho. Sus dos costados son iguales (k = 0.9, e = 0.5) para que empalme con cualquier otro tramo, derecho o en espejo.
    cuelga: (columna, lugar 0–1, ancho, largo) de cada dedo de agua que gotea del labio."""
    c = nuevo(11, 2.0, semilla)
    xs = [-7.5, -4.9, -2.2, 0.9, 3.8, 7.5]
    S = [[(x, y, z) for z, y, _ in perfil_ola(k, e)] for x, k, e in zip(xs, ks, es)]
    T = [[t for _, _, t in perfil_ola(k, e)] for k, e in zip(ks, es)]
    barre(c, S, T, trozos=TROZOS_OLA)
    S = np.array(S)
    copias = []
    for j in range(5):                                                  # luz en el canto del labio
        filo(c, S[j][6], S[j + 1][6], (S[j][5] - S[j][6] + S[j + 1][5] - S[j + 1][6]), 1.0, (0, 0.6, -1), punta=(0.5 + 0.5 * (j % 2), 1.0 - 0.5 * (j % 2)))
    for i, (j, u, largo, yaw, sube, cual) in enumerate(cuelga):          # garras de agua que se descuelgan del labio
        m = S[j][5] * (1 - u) + S[j + 1][5] * u + [0, -0.1, 0.5]
        copias += garra_en(m, largo, yaw, sube, cual, semilla + i, ancho=1.0 + 0.22 * largo)
    for i, (j, k, sale, lado) in enumerate(espumas):                    # espuma en la cresta y en el pie
        p = S[j][k] * (1 - 0.35) + S[min(j + 1, 5)][k] * 0.35 + np.array(sale, float)
        copias.append(cubo(p, lado, semilla + 20 + i))
    for j, f0, f1 in ((0, 0.5, 0.3), (1, 0.2, 0.8), (3, 0.1, 0.65), (4, 0.6, 0.2)):   # vetas de luz en la panza
        a = S[j][9] * (1 - f0) + S[j][10] * f0 + [0.4, 0, -0.08]
        b = S[j + 1][8] * (1 - f1) + S[j + 1][9] * f1 + [-0.3, 0, -0.08]
        luz_cara(c, [a, a + [0.8, 0.1, 0], b + [0.35, 0.1, 0], b], (0, 0, -1))
    for j, f0, f1 in ((0, 0.7, 0.2), (2, 0.3, 0.9), (3, 0.8, 0.4), (4, 0.2, 0.7)):   # y en el lomo, por si la ven pasar
        a = S[j][1] * (1 - f0) + S[j][2] * f0 + [0.5, 0, 0.1]
        b = S[j + 1][2] * (1 - f1) + S[j + 1][3] * f1 + [-0.4, 0, 0.1]
        luz_cara(c, [a, a + [0.9, 0, 0], b + [0.4, 0, 0], b], (0, 0.3, 1))
    for q in c.luces:                                                   # nada asoma por los costados: ahí empalma el otro tramo
        q[:, 0] = np.clip(q[:, 0], -7.45, 7.45)
    return [(c, np.eye(3), 1, (0, 0, 0))] + copias


def perfil_baja(k=1.0, e=0.5):
    a = 0.6 * (e - 0.5)
    return [(2.5, -0.3, 0.6), (1.5, 1.4 * k, 2.0), (0.0, 2.4 * k, 3.2), (-1.4 - a, 2.25 * k, 4.6), (-2.2 - a, 1.4 * k - 0.3 * e, 7.0), (-1.2, 1.35 * k, 3.0), (-0.8, 0.45, 0.8), (-2.5, -0.3, 2.6)]


def ola_baja(semilla, ks, es, espumas, garritas):
    c = nuevo(2.8, 2.4, semilla)
    xs = [-7.5, -4.4, -1.0, 3.0, 7.5]
    S = np.array([[(x, y, z) for z, y, _ in perfil_baja(k, e)] for x, k, e in zip(xs, ks, es)])
    T = [[t for _, _, t in perfil_baja(k, e)] for k, e in zip(ks, es)]
    barre(c, S, T, trozos=[[0, 1, 6, 7], [1, 2, 5, 6], [2, 3, 4, 5]])
    for j in range(4):
        filo(c, S[j][4], S[j + 1][4], (S[j][3] - S[j][4] + S[j + 1][3] - S[j + 1][4]), 0.9, (0, 0.5, -1), punta=(0.5 + 0.5 * (j % 2), 1.0 - 0.5 * (j % 2)))
    copias = [cubo(S[j][k] * (1 - u) + S[j + 1][k] * u + np.array(sale, float), lado, semilla + i) for i, (j, k, u, sale, lado) in enumerate(espumas)]
    for i, (j, u, largo, yaw) in enumerate(garritas):
        copias += garra_en(S[j][4] * (1 - u) + S[j + 1][4] * u + [0, 0.05, 0.7], largo * 0.75, yaw, 10, 1, semilla + 9 + i, ancho=1.3, cubito=False)
    return [(c, np.eye(3), 1, (0, 0, 0))] + copias


# ------------------------------------------------------------------ remolino, anillo y estela
def perfil_lomo(w, h, e=1.0):
    """Corte de un lomo de agua (hacia adentro negativo, y, tono): pie de afuera en 0, cresta echada hacia adentro."""
    return [(0.0, -0.3, 0.4), (-0.3 * w, 0.6 * h, 1.8), (-0.62 * w, 0.95 * h, 3.0), (-0.88 * w, 1.0 * h, 4.8), (-(1.0 + 0.05 * e) * w, (0.7 - 0.1 * e) * h, 7.0),
            (-0.8 * w, 0.55 * h, 2.6), (-0.9 * w, -0.3, 0.2)]


def remolino(semilla, r0, r1, giro, h0, h1, w0, w1, tramos, densidad, cubitos):
    """Brazo en espiral con el origen en el centro del remolino. Visto desde arriba gira como las manecillas: el ángulo crece de +X hacia +Z
    y el brazo se va cerrando. r = radio del pie de afuera."""
    c = nuevo(h0, densidad, semilla)
    r = np.random.default_rng(semilla)
    S, T, copias = [], [], []
    for i in range(tramos + 1):
        f = i / tramos
        a = np.radians(giro) * f
        R = r0 + (r1 - r0) * f ** 0.92
        h = (h0 + (h1 - h0) * f) * (1 + 0.16 * np.sin(f * 11 + semilla) * (0 < i < tramos))
        w = (w0 + (w1 - w0) * f) * r.uniform(0.92, 1.08)
        e = r.uniform(0, 1.6)
        P = perfil_lomo(w, h, e)
        S.append([((R + d) * np.cos(a), y, (R + d) * np.sin(a)) for d, y, _ in P])
        T.append([t for _, _, t in P])
    barre(c, S, T, trozos=[[0, 1, 5, 6], [1, 2, 3, 4, 5]])
    S = np.array(S)
    for j in range(tramos):
        adentro = S[j][2] - S[j][3] + S[j + 1][2] - S[j + 1][3]
        filo(c, S[j][3], S[j + 1][3], adentro, 0.42 * np.linalg.norm(adentro) + 0.15, (0, 1, 0), punta=(1.0 - 0.6 * (j % 2), 0.4 + 0.6 * (j % 2)))
    for i, (f, lado) in enumerate(cubitos):
        j = min(tramos - 1, int(f * tramos))
        u = f * tramos - j
        p = S[j][4] * (1 - u) + S[j + 1][4] * u
        copias.append(cubo(p + uno(-p * [1, 0, 1]) * lado * 0.3 + [0, lado * (0.1 - 0.5 * (i % 2)), 0], lado, semilla + i))
    return [(c, np.eye(3), 1, (0, 0, 0))] + copias


def anillo_mar(semilla):
    """Anillo roto en ocho lomos de distinto tamaño: el agua se abulta antes de que algo salga."""
    c = nuevo(1.8, 2.8, semilla)
    r = np.random.default_rng(semilla)
    tramos = [(52, 1.75, 2.6), (28, 0.9, 1.6), (44, 1.4, 2.2), (22, 0.7, 1.4), (58, 1.6, 2.5), (34, 1.1, 1.8), (40, 1.5, 2.3), (26, 0.8, 1.5)]
    libre = (360 - sum(t[0] for t in tramos)) / len(tramos)
    a0, copias = 12.0, []
    for i, (span, h, w) in enumerate(tramos):
        S, T = [], []
        for f, kh, kw in ((0, 0.05, 0.25), (0.3 + 0.1 * r.uniform(-1, 1), 1.0, 1.0), (0.72 + 0.08 * r.uniform(-1, 1), 0.8, 0.9), (1, 0.05, 0.25)):
            a = np.radians(a0 + span * f)
            R = 7.0 - (1 - kw) * w * 0.4
            P = [(0.0, -0.2, 0.8), (-0.62 * w * kw, h * kh, 5.8 if kh > 0.5 else 2.4), (-w * kw, -0.2, 0.2)]
            S.append([((R + d) * np.cos(a), y, (R + d) * np.sin(a)) for d, y, _ in P])
            T.append([t for _, _, t in P])
        barre(c, S, T, tapas=(False, False))
        S = np.array(S)
        filo(c, S[1][1], S[2][1], S[1][0] - S[1][1] + S[2][0] - S[2][1], 0.5 * w, (0, 1, 0.0), punta=(1.0, 0.4))
        if h > 1.0:
            copias.append(cubo(S[1][1] * 0.6 + S[2][1] * 0.4 + [0, 0.15, 0], 0.4 + 0.25 * h / 1.75, semilla + i))
        a0 += span + libre
    return [(c, np.eye(3), 1, (0, 0, 0))] + copias


def estela_mar(semilla):
    """Dos hojas de agua en V con el origen en la punta: altas donde corta la aleta y bajas atrás, echadas hacia afuera."""
    c = nuevo(4.2, 2.5, semilla)
    r = np.random.default_rng(semilla)
    copias = []
    for s, kk in ((1, 1.0), (-1, 0.86)):
        S, T = [], []
        n = 5
        for i in range(n + 1):
            f = i / n
            z = 0.3 + 10.4 * f
            x = s * (0.15 + 4.3 * f ** 0.85)
            h = (5.2 * kk - (5.2 * kk - 0.9) * f ** 0.7) * (1 + 0.12 * np.sin(f * 9 + s) * (1 < i < n)) if i else 3.4 * kk
            w = 1.0 + 1.3 * f
            lean = 0.5 + 1.2 * f
            P = [(-0.3 * w, -0.2, 0.2), (0.1 * w + lean * 0.5, 0.62 * h, 2.0), (0.3 * w + lean, h, 4.6), (0.75 * w + lean * 1.25, (0.72 - 0.06 * i % 0.2) * h, 7.0), (0.55 * w + lean * 0.7, 0.45 * h, 3.0), (0.6 * w, -0.2, 1.0)]
            fue = uno([s * 1.0, 0, -0.42])                               # hacia afuera de la hoja
            S.append([(x + fue[0] * d, y, z + fue[2] * d) for d, y, _ in P])
            T.append([t for _, _, t in P])
        barre(c, S, T, trozos=[[0, 1, 4, 5], [1, 2, 3, 4]])
        S = np.array(S)
        for j in range(n):
            filo(c, S[j][2], S[j + 1][2], S[j][1] - S[j][2] + S[j + 1][1] - S[j + 1][2], 0.8, (-s * 0.3, 1, 0), punta=(1.0 - 0.6 * (j % 2), 0.4 + 0.6 * (j % 2)))
        for i, (f, lado) in enumerate(((0.12, 0.6), (0.34, 0.45), (0.6, 0.5), (0.86, 0.38)) if s > 0 else ((0.2, 0.5), (0.48, 0.55), (0.76, 0.4))):
            j = min(n - 1, int(f * n))
            u = f * n - j
            p = S[j][3] * (1 - u) + S[j + 1][3] * u
            copias.append(cubo(p + [s * 0.3, -0.1 - 0.3 * (i % 2), 0], lado, semilla + i + (5 if s < 0 else 0)))
    return ajusta([(c, np.eye(3), 1, (0, 0, 0))] + copias, (None, 4.4, 11), piso=-0.2, centra=(False, False, False))


# ------------------------------------------------------------------ coronas
def corona_mar(G1, G2, semilla=41):
    """Salpicadura grande: una pared de agua que se abre como corona, hueca en medio, con picos de distinto alto y una gota soltándose de cada pico."""
    c = nuevo(9, 2.6, semilla)
    r = np.random.default_rng(semilla)
    altos = [7.4, 2.6, 5.6, 1.6, 6.8, 3.0, 1.2, 6.2, 2.2, 4.6, 1.8, 7.2, 2.8, 4.2]
    n = len(altos)
    ang = np.cumsum(r.uniform(0.7, 1.3, n))
    ang = ang / ang[-1] * TAU
    F, D, copias = [], [], []
    for i, (a, h) in enumerate(zip(ang, altos)):
        pico = i % 2 == 0
        u = np.array([np.cos(a), 0, np.sin(a)])
        gi = np.array([-np.sin(a), 0, np.cos(a)]) * 0.14 * h                                         # la corona se tuerce al subir
        rr = [4.5, 6.3, 6.3 + 0.26 * h, 5.6 + 0.5 * h]
        yy = [-0.4, 0.24 * h, 0.62 * h, h]
        F.append([u * rr[k] + [0, yy[k], 0] + gi * max(0.0, yy[k] / h) ** 1.5 for k in range(4)])
        g = [0.5, 0.42, 0.28, 0.0]
        D.append([F[-1][k] - u * g[k] - [0, 0.1 * (k == 3), 0] for k in range(4)])
    To, Ti = [0.4, 2.2, 3.8], [0.0, 0.8, 2.4]
    for i in range(n):
        j = (i + 1) % n
        ti, tj = (7.0 if i % 2 == 0 else 4.6), (7.0 if j % 2 == 0 else 4.6)
        for k in range(3):
            fuera = (F[i][k] + F[j][k]) * [1, 0, 1]
            a0, a1 = (To + [ti])[k:k + 2]
            b0, b1 = (To + [tj])[k:k + 2]
            cuad(c, F[i][k], F[j][k], F[j][k + 1], F[i][k + 1], fuera + [0, -3 if k else 1, 0], (a0, b0, b1, a1))
            a0, a1 = (Ti + [ti])[k:k + 2]
            b0, b1 = (Ti + [tj])[k:k + 2]
            cuad(c, D[i][k], D[j][k], D[j][k + 1], D[i][k + 1], -fuera + [0, 4, 0], (a0, b0, b1, a1))
        if i % 3 == 1:                                                   # una veta de luz que sube por la pared
            u = uno((F[i][1] + F[j][1]) * [1, 0, 1]) * 0.07
            a, b = F[i][1] * 0.6 + F[j][1] * 0.4 + u, F[i][2] * 0.3 + F[j][2] * 0.7 + u
            luz_cara(c, [a, a + (F[j][1] - F[i][1]) * 0.22, b + (F[j][2] - F[i][2]) * 0.1, b], u)
        if i % 2 == 0:                                                   # pico: luz en sus dos cantos y la gota que se suelta
            tip = F[i][3]
            for v in (F[i - 1][3], F[j][3]):
                d = uno(v - tip)
                fu = uno(tip * [1, 0, 1]) + [0, 0.3, 0]
                luz_cara(c, [tip + fu * 0.05, tip + d * altos[i] * 0.6 + fu * 0.05, tip + d * altos[i] * 0.6 + fu * 0.05 - uno(tip - F[i][2]) * 0.5, tip - uno(tip - F[i][2]) * 1.0 + fu * 0.05], fu)
            sale = uno(tip - F[i][2])
            g = (G1, G2)[i // 2 % 2]
            yaw = 90 - np.degrees(ang[i]) + 180                         # la garra sigue al pico hacia afuera y se dobla hacia abajo
            largo = 1.6 + 0.36 * altos[i]
            gs = garra_en(tip - sale * 0.9, largo, yaw + 12 * (-1) ** (i // 2), 62, (i // 2) % 2, semilla + i, ancho=1.5, cubito=altos[i] <= 5)
            copias += gs
            if altos[i] > 5:
                cu, Gd, kd, en = gs[0]
                fin = en + (Gd @ cu.punta) * kd
                copias.append((g, rot("y", -np.degrees(ang[i])) @ rot("z", -(95 + 10 * (i % 3))), 0.4 + 0.05 * (i % 3), fin + uno(fin * [1, 0, 1]) * 0.8 + [0, -0.7, 0]))
    for i, (a, rr, lado) in enumerate(((0.4, 6.4, 0.9), (2.3, 6.9, 0.7), (3.6, 6.2, 1.0), (5.2, 6.8, 0.75))):   # espuma al pie
        copias.append(cubo((np.cos(a) * rr, 0.25, np.sin(a) * rr), lado, semilla + 30 + i))
    return ajusta([(c, np.eye(3), 1, (0, 0, 0))] + copias, (20, 9.4, 20), piso=-0.4)


def corona_b(D, G1, semilla=77):
    """El chorro de en medio: un tronco torcido que sube ladeado y se parte arriba en tres dedos."""
    t = np.linspace(0, 1, 5)
    eje = np.stack([0.9 * np.sin(t * 2.6) * t, 9.2 * t - 0.4, -0.7 * t ** 1.5 + 0.5 * np.sin(t * 3.4)], 1)
    w = np.array([2.5, 1.9, 1.55, 1.35, 1.5])
    c = tubo(eje, w, w * 0.9, 5, tuerce=170, tonos=MAR, pinta=agua, densidad=2.6, semilla=semilla, punta=False, largo=15)
    c.fase = 0.3
    for d in c.caras:
        d[2].update(t0=0.2, t1=4.2, pot=0.9)
    for k in (0, 2):
        vena(c, k, 0.1, 0.95, 0.22)
    s = [(c, np.eye(3), 1, (0, 0, 0))]
    cima = eje[-1]
    for j, (a, ladeo, h) in enumerate(((-20, 12, 6.6), (115, 30, 4.8), (235, 36, 3.6))):
        s.append(pon(D["M"][j % 2] if h < 5 else D["G"][1], h, a, ladeo, cima + rumbo(a, 0.55, -0.9), gira=40 * j, espejo=j == 1, ancho=1.5 if h < 5 else 1.15))
    r = np.random.default_rng(semilla)
    for j in range(5):                                                  # la falda del pie
        a = j * 72 + r.uniform(-12, 12)
        s.append(pon(D["C"][j % 2], 2.4 + 1.1 * (j % 2), a, 52 + r.uniform(-8, 8), rumbo(a, 2.2, -0.2), gira=r.uniform(-30, 30), espejo=bool(j % 2), ancho=1.5))
    s.append((G1, rot("z", 160), 0.36, cima + [1.9, 5.2, -1.0]))
    s.append((G1, rot("z", 200) @ rot("y", 50), 0.26, cima + [-2.2, 3.4, 0.9]))
    return ajusta(s, (10, 15.4, 10), piso=-0.4)


# ------------------------------------------------------------------ espinas de coral negro
def pua(largo, ancho, semilla, curva=60, lados=3, hueso=0.8, densidad=3.6, ladea=0.0):
    """Púa curva de coral negro con la punta de hueso y un filo de luz por el lomo."""
    t = np.linspace(0, 1, 5)
    th = np.radians(curva) * t ** 1.3
    paso = np.diff(t) * largo
    dz, dy = -np.sin(th), np.cos(th)
    z = np.concatenate([[0], np.cumsum((dz[:-1] + dz[1:]) / 2 * paso)])
    y = np.concatenate([[0], np.cumsum((dy[:-1] + dy[1:]) / 2 * paso)])
    eje = np.stack([ladea * largo * t ** 2, y, z], 1)
    w = ancho * (1 - t[:-1]) ** 0.7 + 0.03 * ancho
    w[1] *= 1.12                                                        # un nudo
    c = tubo(eje, w, w * 0.8, lados, fase=0.5, tonos=CORAL, pinta=coral, densidad=densidad, semilla=semilla, largo=largo)
    c.fase = float(np.random.default_rng(semilla).uniform(0, 1))
    for d in c.caras:
        d[2]["hueso"] = hueso
    vena(c, 1, 0.08, 0.76, 0.3)
    vena(c, 0, 0.3, 0.6, 0.18)
    c.largo = largo
    return c


def espina_mar(P, lista, tam):
    """Manojo de púas: (cuerpo, alto, rumbo, ladeo, x, z, giro, espejo, ancho), estirado a su medida."""
    alto = max(q[1] for q in lista)                                      # las chicas no tan chicas: que sea manojo y no una sola púa
    return ajusta([pon(P[i], h ** 0.7 * alto ** 0.3, a, ladeo * 0.85, (x, 0, z), gira=g, espejo=e, ancho=an * 1.2) for i, h, a, ladeo, x, z, g, e, an in lista], (tam[0], tam[1] + 0.3, tam[2]), piso=-0.3)


# ------------------------------------------------------------------ chorro
def estrella(z, r0, r1, giro):
    a = np.radians(giro) + np.arange(8) * TAU / 8
    rr = np.where(np.arange(8) % 2 == 0, r0, r1)
    return np.stack([np.cos(a) * rr, np.sin(a) * rr, np.full(8, z)], 1)


def chorro_mar(semilla=91):
    """Tramo de chorro: cuatro cabos torcidos como cuerda. Tuerce 135° en sus 8 de largo y su corte repite cada 90°, así que el
    siguiente tramo, girado 45° para cualquier lado, empalma justo."""
    c = nuevo(8, 2.4, semilla)
    n = 4
    S, T = [], []
    for i in range(n + 1):
        f = i / n
        S.append(estrella(4 - 8 * f, 2.5, 1.95, 135 * f))
        T.append([4.8 if k % 2 == 0 else 0.6 for k in range(8)])
    barre(c, S, T)
    S = np.array(S)
    for j in range(n):                                                  # luz en dos de los cuatro cabos
        for k in (0, 4):
            fuera = (S[j][k] + S[j + 1][k]) * [1, 1, 0]
            lado = uno(np.cross(S[j + 1][k] - S[j][k], fuera))
            g = 0.2
            e = np.array([1.02, 1.02, 1.0])
            luz_cara(c, [S[j][k] * e - lado * g, S[j][k] * e + lado * g, S[j + 1][k] * e + lado * g, S[j + 1][k] * e - lado * g], fuera)
    copias = [(c, np.eye(3), 1, (0, 0, 0))]
    for i, (f, k, lado) in enumerate(((0.3, 2, 0.5), (0.72, 6, 0.6))):  # espuma montada en los otros dos cabos (lejos de las puntas, para no estorbar el empalme)
        j = min(n - 1, int(f * n))
        u = f * n - j
        p = (S[j][k] * (1 - u) + S[j + 1][k] * u) * [0.96, 0.96, 1]
        copias.append(cubo(p, lado, semilla + i))
    return copias


def chorro_punta(D, G1, semilla=95):
    """El frente del chorro reventando hacia −Z: el cabo se abre en una flor de dedos desiguales."""
    c = nuevo(8, 2.4, semilla)
    S = [estrella(4, 2.5, 1.95, 0), estrella(1.8, 2.8, 2.1, 40), estrella(0.4, 3.1, 2.5, 70)]
    T = [[4.8 if k % 2 == 0 else 0.6 for k in range(8)], [4.8 if k % 2 == 0 else 1.2 for k in range(8)], [6.4 if k % 2 == 0 else 3.0 for k in range(8)]]
    barre(c, S, T)
    G0 = np.array([[-1.0, 0, 0], [0, 0, -1.0], [0, -1.0, 0]])            # la garra crece hacia −Z y se dobla hacia afuera
    Zm = rot("x", -90)
    s = [(c, np.eye(3), 1, (0, 0, 0))]
    r = np.random.default_rng(semilla)
    largas = [dedo(6, 1.5, 511, 105, tramos=4, densidad=2.6, t0=0.8, t1=7.2), dedo(6, 1.3, 512, 70, tramos=3, densidad=2.6, t0=0.8, t1=7.2)]
    for j, (h, an) in enumerate(((7.4, 1.0), (4.6, 1.1), (6.4, 1.2), (4.0, 1.0), (5.6, 1.1))):
        a = j * 72 + r.uniform(-14, 14)
        cu = largas[j % 2]
        G = rot("z", a) @ G0 @ rot("x", -r.uniform(0, 14)) @ np.diag([an, 1, an])
        en = rot("z", a) @ np.array([0, 1.7, 0.9])
        s.append((cu, G, h / cu.largo, en))
        if j % 2 == 0:
            s.append(cubo(en + (G @ cu.punta) * h / cu.largo, 0.6, semilla + j))
    cu = largas[1]
    s.append((cu, Zm @ rot("z", 40) @ np.diag([1.2, 1, 1.2]), 5.4 / cu.largo, (0, 0, 0.6)))                 # el dedo de en medio
    s.append((G1, Zm @ rot("z", 30), 0.3, (2.9, 2.4, -2.6)))
    s.append((G1, Zm @ rot("z", 200), 0.24, (-3.0, -1.6, -2.9)))
    return ajusta(s, (7.5, 7.5, 8), centra=(True, True, True))


# ------------------------------------------------------------------ el kit
def mar_kit():
    k = Kit("PoderMar")
    D = dedos(100)
    GA, GB, GC = gota_mar(2.6, 201, 6), gota_mar(1.8, 202, 5), gota_mar(1.2, 203, 4, gorda=0.4)
    L = dict(luz=LUZ_MAR)
    k.pieza("OlaMarA", ola_mar(1, [0.9, 1.0, 0.96, 0.8, 0.74, 0.9], [0.5, 1.0, 0.7, 0.2, 0.0, 0.5],
                               cuelga=[(0, 0.9, 3.3, 6, 0, 0), (1, 0.8, 1.5, -16, 15, 1), (3, 0.5, 2.3, 14, -5, 1)],
                               espumas=[(0, 4, (0.4, 0.3, 0), 0.9), (1, 5, (0.2, 0.25, -0.2), 0.7), (3, 4, (0, 0.3, 0), 1.0), (4, 5, (0.3, 0.3, 0), 0.6), (1, 12, (0, 0.5, -0.4), 0.8), (3, 12, (0.5, 0.4, -0.3), 0.6)]), **L)
    k.pieza("OlaMarB", ola_mar(2, [0.9, 0.76, 0.72, 0.9, 1.0, 0.9], [0.5, 0.1, 0.0, 0.8, 1.0, 0.5],
                               cuelga=[(1, 0.3, 1.4, 14, 10, 1), (3, 0.4, 2.2, -12, -5, 1), (4, 0.25, 3.3, -5, 0, 0), (4, 0.85, 1.2, 18, 20, 1)],
                               espumas=[(1, 4, (0.6, 0.3, 0), 0.7), (2, 4, (0.3, 0.3, 0), 1.0), (2, 5, (1.6, 0.3, -0.2), 0.6), (4, 4, (0.2, 0.3, 0), 0.8), (0, 12, (0.6, 0.45, -0.3), 0.7), (2, 12, (0.9, 0.45, -0.4), 0.85)]), **L)
    k.pieza("OlaBajaA", ola_baja(3, [0.9, 1.08, 0.7, 1.0, 0.9], [0.5, 1.0, 0.0, 0.9, 0.5], [(0, 2, 0.5, (0, 0.2, 0), 0.55), (1, 3, 0.6, (0, 0.2, 0), 0.4), (2, 2, 0.7, (0, 0.2, 0), 0.6), (3, 3, 0.4, (0, 0.2, 0), 0.45)], [(1, 0.2, 1.5, 10), (2, 0.8, 1.2, -12)]), **L)
    k.pieza("OlaBajaB", ola_baja(4, [0.9, 0.68, 1.08, 0.8, 0.9], [0.5, 0.0, 1.0, 0.2, 0.5], [(0, 3, 0.7, (0, 0.2, 0), 0.4), (1, 2, 0.75, (0, 0.2, 0), 0.6), (2, 3, 0.3, (0, 0.2, 0), 0.5), (3, 2, 0.5, (0, 0.2, 0), 0.4)], [(0, 0.8, 1.2, -8), (2, 0.3, 1.6, 12)]), **L)
    k.pieza("CoronaMar", corona_mar(GA, GB), **L)
    k.pieza("CoronaMarB", corona_b(D, GA), **L)
    P = [pua(8, 1.0, 401, 62), pua(8, 0.85, 402, 40, ladea=0.08, hueso=0.74), pua(8, 1.15, 403, 85, lados=4, hueso=0.84)]
    k.pieza("EspinaMarA", espina_mar(P, [(0, 8.2, 10, 8, 0.2, 0.6, 0, False, 1.25), (1, 5.6, 150, 26, -1.0, 0.2, 40, False, 1.2), (2, 4.6, 260, 34, 1.3, -0.4, 0, True, 1.1),
                                         (1, 3.4, 60, 44, 1.6, 0.9, 80, True, 1.1), (0, 2.6, 310, 50, -1.6, -1.0, 20, False, 1.1), (2, 2.2, 200, 56, -0.4, 1.6, 0, False, 1.0)], (7, 8, 6)), luz="#C9A8FF")
    k.pieza("EspinaMarB", espina_mar(P, [(1, 11.2, -8, 6, 0, 0.4, 20, False, 1.2), (0, 7.4, 190, 20, -0.6, 0.5, 0, True, 1.1), (2, 5.2, 95, 30, 0.9, 0.0, 0, False, 1.0),
                                         (0, 3.6, 300, 42, -1.2, -0.6, 60, False, 1.1), (1, 2.6, 30, 50, 1.1, -1.1, 0, True, 1.1)], (6, 11, 5)), luz="#C9A8FF")
    k.pieza("EspinaMarC", espina_mar(P, [(2, 14.2, 5, 4, 0.2, 1.2, 0, False, 1.45), (0, 10.0, 170, 16, -1.2, 0.9, 30, False, 1.3), (1, 8.0, 80, 24, 1.5, 0.4, 0, True, 1.3),
                                         (2, 5.6, 250, 34, -2.0, -0.3, 0, True, 1.15), (0, 4.4, 330, 40, 0.8, -1.4, 50, False, 1.2), (1, 3.4, 120, 50, 2.3, 1.5, 0, False, 1.2), (0, 2.6, 215, 56, -1.4, 2.0, 0, True, 1.1)], (8, 14, 7)), luz="#C9A8FF")
    k.pieza("RemolinoMar", remolino(5, 34, 12, 150, 3.4, 1.0, 7.5, 3.6, 11, 1.7,
                                    [(0.04, 1.0), (0.13, 0.7), (0.2, 1.1), (0.31, 0.8), (0.4, 0.9), (0.52, 0.6), (0.6, 0.8), (0.72, 0.6), (0.83, 0.55), (0.93, 0.45)]), **L)
    k.pieza("RemolinoMarB", remolino(6, 15, 3, 200, 1.6, 0.4, 3.6, 1.4, 11, 2.2, [(0.06, 0.55), (0.24, 0.45), (0.45, 0.5), (0.7, 0.35)]), **L)
    k.pieza("AnilloMar", anillo_mar(7), **L)
    k.pieza("EstelaMar", estela_mar(8), **L)
    k.pieza("ChorroMar", chorro_mar(), **L)
    k.pieza("ChorroMarPunta", chorro_punta(D, GA), **L)
    k.pieza("GotaMarA", [(GA, np.eye(3), 1, (0, 0, 0))], **L)
    k.pieza("GotaMarB", [(GB, np.eye(3), 1, (0, 0, 0))], **L)
    k.pieza("GotaMarC", [(GC, np.eye(3), 1, (0, 0, 0))], **L)
    k.pieza("EspumaMarA", ajusta([cubo(p, s, (0, 2, 1, 5, 8, 2, 11)[i]) for i, (p, s) in enumerate((((-1.3, -0.45, 0.2), 1.25), ((0.0, -0.3, -0.5), 1.5), ((1.3, -0.55, 0.3), 1.1), ((-0.5, 0.45, 0.1), 0.95),
                                                                   ((0.7, 0.4, 0.5), 0.8), ((-1.75, -0.7, -0.9), 0.7), ((1.75, -0.75, -0.8), 0.6)))], (4.4, 2.2, 3.2), centra=(True, True, True)), **L)
    k.pieza("EspumaMarB", ajusta([cubo(p, s, i + 9) for i, (p, s) in enumerate((((-0.7, -0.25, 0.1), 1.0), ((0.4, -0.2, -0.2), 1.15), ((0.0, 0.4, 0.2), 0.7), ((1.15, -0.45, 0.4), 0.6),
                                                                       ((-1.15, -0.5, -0.5), 0.55), ((0.5, -0.5, 0.75), 0.5)))], (3.0, 1.6, 2.2), centra=(True, True, True)), **L)
    k.exportar(SAL)
    return k


TOPES = dict(OlaMarA=420, OlaMarB=420, OlaBajaA=170, OlaBajaB=170, CoronaMar=520, CoronaMarB=350, EspinaMarA=260, EspinaMarB=260, EspinaMarC=260, RemolinoMar=420, RemolinoMarB=260,
             AnilloMar=260, EstelaMar=280, ChorroMar=220, ChorroMarPunta=300, GotaMarA=60, GotaMarB=60, GotaMarC=60, EspumaMarA=90, EspumaMarB=90)


def cuenta():
    """Triángulos (con su luz), medida y cuánta de la superficie es luz, pieza por pieza."""
    import json
    f = json.loads((SAL / "PoderMar.json").read_text())
    F = {z["nombre"]: z for z in f["piezas"]}
    total = 0
    for n, tope in TOPES.items():
        z, l = F[n], F.get(n + "_luz")
        tri = z["triangulos"] + (l["triangulos"] if l else 0)
        total += tri
        lo = [min(q["centro"][e] - q["tam"][e] / 2 for q in (z, l) if q) for e in range(3)]
        hi = [max(q["centro"][e] + q["tam"][e] / 2 for q in (z, l) if q) for e in range(3)]
        print(f"  {n:15s} {tri:4d}/{tope:<4d}{'  ¡PASA!' if tri > tope else '':9s} {hi[0] - lo[0]:5.1f} × {hi[1] - lo[1]:5.1f} × {hi[2] - lo[2]:5.1f}   x {lo[0]:6.1f}…{hi[0]:5.1f}  y {lo[1]:5.1f}…{hi[1]:5.1f}  z {lo[2]:6.1f}…{hi[2]:5.1f}")
    print("  total", total, "(tope 5200)   textura", f["piezas"][0]["atlas"])


# ------------------------------------------------------------------ fotos
def fotos_mar(que):
    pedidas = [a for a in sys.argv[1:] if a in TOPES]
    sys.argv = [sys.argv[0], "PoderMar"]
    import fotos_b as fb
    if "hoja" in que:
        fb.hoja(list(TOPES), lado=400, col=5)
    if "negro" in que:
        fb.hoja(list(TOPES), negro=True, lado=120, col=10)
    if "miradas" in que:
        from PIL import Image
        cual = pedidas or list(TOPES)[:15]
        fs = []
        for i, n in enumerate(cual):
            z = fb.F[n]
            t = max(z["tam"])
            mira = [z["centro"][0], z["centro"][1], z["centro"][2]]
            mono = [dict(g="caja", t=[2, 5, 1], en=[z["centro"][0] + z["tam"][0] / 2 + 2, 2.5 if n not in ("ChorroMar", "ChorroMarPunta") else 0, z["centro"][2]], c="#d8b48a")]
            for v, cam in enumerate(([mira[0] - t * 0.5, 4.5, mira[2] - t * 2.3], [mira[0] + t * 2.3, 5.5, mira[2] - t * 0.5], [mira[0] + t * 0.3, t * 2.4, mira[2] - t * 0.6])):
                fs.append(dict(n=f"fb_mir_{i}_{v}", ancho=500, alto=500, fov=30, camara=cam, mira=mira, cosas=[fb.sola(n)], extra=mono, fondo="#24304a", brillo=.35, brilloU=.86))
        fb.tomar(fs, "fb_PoderMar_mir")
        H = Image.new("RGB", (1500, 500 * len(cual)))
        for i in range(len(cual)):
            for v in range(3):
                H.paste(Image.open(SAL / f"fb_mir_{i}_{v}.png").convert("RGB"), (500 * v, 500 * i))
                (SAL / f"fb_mir_{i}_{v}.png").unlink()
        H.save(SAL / "fb_PoderMar_miradas.png")
    if "escena" in que:
        cosas = []

        def pon_(n, x, y, z, giro=0, **mas):
            cosas.append(fb.sola(n, en=(x, y, z), giro=giro, **mas))
        for i, n in enumerate(("OlaMarA", "OlaMarB", "OlaMarA")):       # tres tramos de la pared avanzando
            pon_(n, -44 + 14 * i, 0, 2)
        pon_("OlaBajaA", -37, 0, -12), pon_("OlaBajaB", -23, 0, -12)
        pon_("CoronaMar", 0, 0, 6), pon_("CoronaMarB", 0, 0, 6)
        for g in (0, 120, 240):                                         # el remolino cerrado con tres copias
            pon_("RemolinoMar", 52, 0, 26, g), pon_("RemolinoMarB", 52, 0, 26, g + 40)
        pon_("EspinaMarA", 22, 0, -6), pon_("EspinaMarB", 30, 0, -2, 70), pon_("EspinaMarC", 26, 0, 3, 200)
        pon_("AnilloMar", 14, 0, -18), pon_("EstelaMar", -8, 0, -22)
        for i in range(3):
            pon_("ChorroMar", -40, 16, 30 - 8 * i, rot=[0, 0, 45 * i])
        pon_("ChorroMarPunta", -40, 16, 6, rot=[0, 0, 135])
        pon_("EspumaMarA", -6, 1.1, -10), pon_("EspumaMarB", 6, 0.8, -12), pon_("GotaMarA", -3, 14, -4), pon_("GotaMarB", 5, 11, -6), pon_("GotaMarC", 9, 8, -5)
        piso = [dict(g="caja", t=[500, 1, 500], en=[0, -.5, 0], c="#123a52")]
        mono = [dict(g="caja", t=[2, 5, 1], en=[x, 2.5, z], c="#d8b48a") for x, z in ((-30, -8), (9, -8), (34, -12))]
        fb.tomar([dict(n="PoderMar_escena", ancho=1600, alto=820, fov=36, camara=[-6, 34, -92], mira=[2, 5, 4], cosas=cosas, extra=piso + mono, fondo="#0c2a3e", brillo=.45, brilloU=.82,
                       luz=dict(desde=[-30, 50, -40], radio=80))], "fb_PoderMar_esc")


if __name__ == "__main__":
    mar_kit()
    cuenta()
    fotos_mar([a for a in sys.argv[1:] if a in ("hoja", "escena", "negro", "miradas")])
