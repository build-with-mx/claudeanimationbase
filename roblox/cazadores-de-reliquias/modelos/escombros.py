"""Escombros de los jefes: lo que salta, cae y se levanta cuando pegan. Cubos de templo con grietas y grecas (Guardián), esquirlas y picos de
obsidiana (Señor de la Guerra), chatarra (Autómata), arenisca y olas de arena (Faraón), mármol (Alba) y losas de piso en gris para bañarlas del
color de cada sala. Todo de caras planas con pixeles pintados; los cubos se tallan cortándoles las esquinas con planos.
"""
from pathlib import Path

import numpy as np

import taller
from facetas import LUZ, Cuerpo, Kit, cristal, rot
from formas_b import cara_hacia, luz_cara
from formas_c import barbas, pluma
from golpe import PIEDRA
from hielo import afuera

TEMPLO = ["#2B1A0C", "#452D17", "#634727", "#82633B", "#9C7C4F", "#B3925F", "#C4A46E", "#D3B680", "#E4CC9A", "#F7E8BF"]
ARENISCA = ["#4A2E14", "#6B4520", "#8C6030", "#AD7F44", "#C89C5A", "#DDB673", "#EACB8C", "#F3DBA4", "#FAEABF", "#FFF7DC"]
MARMOL = ["#5A3F57", "#7C5C74", "#A07F93", "#C2A5B2", "#D9C2C9", "#E8D8DA", "#F2E6E4", "#F8F0EC", "#FDF8F3", "#FFFFFF"]
GRIS = ["#232127"] + PIEDRA + ["#F0EAE4"]
HIERRO = ["#140D0B", "#241712", "#3A231A", "#543224", "#6E4530", "#8A5C3E", "#A67650", "#C2936A", "#DDB48C", "#F6DDBC"]
OBSIDIANA = ["#06030B", "#100919", "#1B112B", "#2A1C42", "#40305E", "#665088", "#A48CCB", "#F4EAFF"]
AURORA = ["#FFF8DC", "#FFE68A", "#FFC542", "#FF9838", "#FF6446", "#EC3C64", "#BE2678", "#741C6E"]  # del gozne encendido a la orilla morada
TURQUESA = ["#0A6E66", "#12B8A4", "#7CFFEA"]
ORO = ["#7A4409", "#B87812", "#E8A51C", "#FFD147", "#FFF0A8"]
T0, O0 = 10, 13  # dónde empiezan el turquesa y el oro en la lista de tonos


def corta(caras, planos):
    """Corta un sólido convexo (lista de polígonos) con planos (normal, distancia) y tapa cada corte."""
    caras = [(np.array(p, float), d) for p, d in caras]
    for n, dist in planos:
        n = np.array(n, float)
        n = n / np.linalg.norm(n)
        nuevas, orilla = [], []
        for p, d in caras:
            s = p @ n - dist
            q = []
            for i in range(len(p)):
                j = (i + 1) % len(p)
                if s[i] <= 0:
                    q.append(p[i])
                if s[i] * s[j] < 0:
                    x = p[i] + (p[j] - p[i]) * s[i] / (s[i] - s[j])
                    q.append(x)
                    orilla.append(x)
            if len(q) >= 3:
                nuevas.append((np.array(q), d))
        if len(orilla) >= 3:
            o = np.array(orilla)
            c = o.mean(0)
            u = np.cross(n, [0.3, 0.9, 0.31])
            u = u / np.linalg.norm(u)
            v = np.cross(n, u)
            a = np.arctan2((o - c) @ v, (o - c) @ u)
            o = o[np.argsort(a)]
            limpia = [o[0]]
            for x in o[1:]:
                if np.linalg.norm(x - limpia[-1]) > 1e-5:
                    limpia.append(x)
            if len(limpia) > 2 and np.linalg.norm(limpia[0] - limpia[-1]) < 1e-5:
                limpia.pop()
            if len(limpia) >= 3:
                nuevas.append((np.array(limpia), dict(corte=True)))
        caras = nuevas
    return caras


def caja(w, h, f):
    x, y, z = w / 2, h / 2, f / 2
    P = lambda a, b, c: [a * x, b * y, c * z]
    return [([P(1, -1, -1), P(-1, -1, -1), P(-1, 1, -1), P(1, 1, -1)], dict(cual="frente")), ([P(-1, -1, 1), P(1, -1, 1), P(1, 1, 1), P(-1, 1, 1)], dict(cual="atras")),
            ([P(1, -1, 1), P(1, -1, -1), P(1, 1, -1), P(1, 1, 1)], dict(cual="der")), ([P(-1, -1, -1), P(-1, -1, 1), P(-1, 1, 1), P(-1, 1, -1)], dict(cual="izq")),
            ([P(1, 1, -1), P(-1, 1, -1), P(-1, 1, 1), P(1, 1, 1)], dict(cual="arriba")), ([P(-1, -1, -1), P(1, -1, -1), P(1, -1, 1), P(-1, -1, 1)], dict(cual="abajo"))]


def ordena(p, n):
    """Empieza el polígono por un lado tendido, para que los ladrillos queden derechos."""
    mejor, cual = -1, 0
    for i in range(len(p)):
        e = p[(i + 1) % len(p)] - p[i]
        l = np.linalg.norm(e)
        if l < 1e-6:
            continue
        e = e / l
        recto = (abs(e[1]) < 0.02) * 1.0 if abs(n[1]) < 0.7 else (max(abs(e[0]), abs(e[2])) > 0.995) * 1.0
        # de los tendidos, el de abajo (así la fila de arriba es la de arriba)
        abajo = -p[i][1] if abs(n[1]) < 0.7 else -p[i][2]
        v = recto * 10 + abajo * 0.5 + l * 0.05
        if v > mejor:
            mejor, cual = v, i
    return np.roll(p, -cual, 0)


def grieta(r, w, h):
    M = np.zeros((h, w), bool)
    x, y = (r.integers(0, w), 0) if r.random() < 0.5 else (0, r.integers(0, h))
    for _ in range(int((w + h) * 0.55)):
        if 0 <= x < w and 0 <= y < h:
            M[y, x] = True
        if r.random() < 0.5:
            x += r.integers(-1, 2)
        else:
            y += 1 if r.random() < 0.7 else 0
        if r.random() < 0.35:
            x += 1
    return M


def de_piedra(ladrillo=(9, 6), glifo=None, caras=("frente",), oro=(), rajas=1, claro=0.0, tono=T0 + 1):
    """Cómo se pinta un bloque: hiladas de ladrillo, cantos vivos, manchas, grietas, y en algunas caras una greca metida o un marco de oro."""
    def pinta(c, k, mundo, q, n, borde, lados, datos):
        h, w = borde.shape
        u, v = np.meshgrid(np.arange(w), np.arange(h))
        t = np.full((h, w), 4.6 + claro + float(n @ LUZ) * 2.3 + c.r.uniform(-0.25, 0.25))
        grano = np.kron(c.r.random((h // 2 + 1, w // 2 + 1)), np.ones((2, 2)))[:h, :w]
        t = t + np.where(grano > 0.82, 0.9, np.where(grano < 0.2, -0.9, 0))
        if not datos.get("corte") and ladrillo:
            a, b = ladrillo
            fila = v // b
            junta = (v % b == b - 1) | ((u + (fila % 2) * (a // 2) + 2) % a == a - 1)
            alto = (v % b == 0) | ((u + (fila % 2) * (a // 2) + 2) % a == 0)
            t = np.where(alto, t + 0.9, t)
            t = np.where(junta, t - 2.6, t)
            for _ in range(c.r.integers(0, rajas + 1)):
                M = grieta(c.r, w, h)
                t = np.where(np.roll(M, 1, 1) & ~M, t + 0.9, t)
                t = np.where(M, 0.8, t)
        # cantos: arriba y a los lados encienden, abajo se hunde
        t = np.where(borde < 1.0, np.where(v > h * 0.6, t - 1.2, t + 2.2), t)
        t = np.clip(t, 0, 9)
        cual = datos.get("cual")
        if glifo is not None and cual in caras:
            G = glifo
            gh, gw = G.shape
            y0, x0 = (h - gh) // 2, (w - gw) // 2
            if y0 >= 1 and x0 >= 1:
                Z = np.zeros((h, w), bool)
                Z[y0:y0 + gh, x0:x0 + gw] = G
                sombra = (np.roll(Z, 1, 0) | np.roll(Z, 1, 1)) & ~Z
                t = np.where(sombra, 1, t)
                t = np.where(Z, tono, t)
                t = np.where(Z & ~np.roll(Z, 1, 0), tono + 1, t)
        if cual in oro:
            m = np.minimum(np.minimum(u, w - 1 - u), np.minimum(v, h - 1 - v))
            M = m < 3
            brillo = ((u + v) % 9 < 2)
            t = np.where(M, O0 + 2, t)
            t = np.where(M & (m == 0), O0 + 3, t)
            t = np.where(M & (m == 2), O0 + 0, t)
            t = np.where(M & (m == 1) & brillo, O0 + 4, t)
        return t
    return pinta


def bloque(tam, densidad, tonos, pinta, cortes=(), semilla=0, extras=TURQUESA + ORO):
    c = Cuerpo(tam[1], densidad, list(tonos) + list(extras), pinta, semilla)
    for p, d in corta(caja(*tam), cortes):
        n = np.cross(p[1] - p[0], p[2] - p[0])
        ln = np.linalg.norm(n)
        if ln < 1e-7:
            continue
        c.cara(ordena(p, n / ln), **d)
    return c


def mellas(tam, r, cuantas, hondo=0.32):
    """Planos que rompen esquinas y cantos al azar."""
    x, y, z = np.array(tam) / 2
    s = []
    for _ in range(cuantas):
        e = np.array([r.choice([-1, 1]) * r.uniform(0.6, 1), r.choice([-1, 1]) * r.uniform(0.6, 1), r.choice([-1, 1]) * r.uniform(0.6, 1)])
        if r.random() < 0.4:
            e[r.integers(0, 3)] *= 0.15
        n = e / np.linalg.norm(e)
        esq = abs(n[0]) * x + abs(n[1]) * y + abs(n[2]) * z
        s.append((n, esq - r.uniform(0.45, 1.0) * hondo * min(tam)))
    return s


def ventana(c, tam, medio, grueso, centro):
    """Luz pegada a cada cara: un marco cuadrado y su punto."""
    for eje in range(3):
        for s in (-1, 1):
            n = np.zeros(3)
            n[eje] = s
            U = np.zeros(3)
            U[(eje + 1) % 3] = 1
            W = np.cross(n, U)
            o = n * (tam[eje] / 2 + 0.03)

            def cuadro(a0, b0, a1, b1):
                c.luces.append(np.array([o + U * a0 + W * b0, o + U * a1 + W * b0, o + U * a1 + W * b1, o + U * a0 + W * b1]))
            m, g = medio, grueso
            if g:
                cuadro(-m, -m, m, -m + g), cuadro(-m, m - g, m, m), cuadro(-m, -m + g, -m + g, m - g), cuadro(m - g, -m + g, m, m - g)
            if centro:
                cuadro(-centro, -centro, centro, centro)


def engrane(r0, r1, r2, alto, dientes, densidad, tonos, semilla):
    """Rueda dentada con su hoyo: r0 hoyo, r1 fondo del diente, r2 punta."""
    def pinta(c, k, mundo, q, n, borde, lados, datos):
        t = np.full(borde.shape, 4.2 + float(n @ LUZ) * 2.6)
        r = np.hypot(mundo[..., 0], mundo[..., 2])
        if abs(n[1]) > 0.5:
            t = np.where(np.abs(r - (r0 + r1) / 2) < 0.12, t - 2, t)
            t = np.where(r > r1 - 0.1, t + 1.0, t)
        t = np.where(c.r.random(borde.shape) > 0.86, t - 1.3, t)
        return np.where(borde < 0.9, t + 0.7, t)
    c = Cuerpo(alto, densidad, tonos, pinta, semilla)
    n = dientes * 2
    a = np.radians(np.arange(n + 1) * 360 / n)
    P = lambda i, r, y: np.array([np.cos(a[i]) * r, y, -np.sin(a[i]) * r])
    h = alto / 2
    for i in range(n):
        R = r2 if i % 2 == 0 else r1
        c.cara([P(i, r0, h), P(i, R, h), P(i + 1, R, h), P(i + 1, r0, h)])
        c.cara([P(i, R, -h), P(i, r0, -h), P(i + 1, r0, -h), P(i + 1, R, -h)])
        c.cara([P(i, R, -h), P(i + 1, R, -h), P(i + 1, R, h), P(i, R, h)])
        c.cara([P(i + 1, r0, -h), P(i, r0, -h), P(i, r0, h), P(i + 1, r0, h)])
        for j, s in ((i, -1), (i + 1, 1)):
            if i % 2 == 0:
                q = [P(j, r1, -h), P(j, r2, -h), P(j, r2, h), P(j, r1, h)]
                c.cara(q if s < 0 else q[::-1])
    return c


def prisma(radio, largo, lados, densidad, tonos, semilla, pinta=None):
    """Tubo o cabeza de tornillo, parado sobre su centro."""
    def metal(c, k, mundo, q, n, borde, lados_, datos):
        t = np.full(borde.shape, 4.4 + float(n @ LUZ) * 2.8)
        if abs(n[1]) > 0.5:
            r = np.hypot(mundo[..., 0], mundo[..., 2])
            t = np.where(r < radio * 0.62, 1.0, t + 1)
        else:
            y = np.abs(mundo[..., 1])
            t = np.where((largo / 2 - y) < 0.28, t + 1.4, t)
            t = np.where(np.abs(largo / 2 - y - 0.34) < 0.09, t - 2.2, t)
        t = np.where(c.r.random(borde.shape) > 0.84, t - 1.5, t)
        return t
    c = Cuerpo(largo, densidad, tonos, pinta or metal, semilla)
    a = np.radians(np.arange(lados) * 360 / lados)
    A = np.stack([np.cos(a) * radio, np.full(lados, -largo / 2), -np.sin(a) * radio], 1)
    B = A + [0, largo, 0]
    c.cara(list(B))
    c.cara(list(A[::-1]))
    for i in range(lados):
        j = (i + 1) % lados
        c.cara([A[i], A[j], B[j], B[i]])
    return c


def ola(semilla, ancho=5.4, alto=12.0, densidad=4):
    """Un tramo de ola de arena que se enrosca hacia −Z: se ponen varios de lado."""
    r = np.random.default_rng(semilla)

    def pinta(c, k, mundo, q, n, borde, lados, datos):
        x, y, z = mundo[..., 0], mundo[..., 1], mundo[..., 2]
        f = np.clip(y / alto, 0, 1)
        t = 2.0 + f * 4.6 + float(n @ LUZ) * 1.6
        # vetas que suben en curva por su panza
        ve = np.sin((y * 1.9 + z * 1.3 + 0.9 * np.sin(x * 1.1 + semilla)) * 1.7)
        t = t + np.where(ve > 0.62, 1.7, np.where(ve < -0.7, -1.4, 0))
        t = t + np.where(c.r.random(borde.shape) > 0.86, 1.2, 0) - np.where(c.r.random(borde.shape) > 0.9, 1.4, 0)
        t = np.where(f > 0.9, np.maximum(t, 8), t)
        return np.clip(t, 0, 9)
    c = Cuerpo(alto, densidad, ARENISCA, pinta, semilla)
    # perfil: (z, y) de la panza a la cresta y de regreso por la espalda
    panza = [(-2.7, 0), (-1.0, 1.6), (0.3, 4.0), (0.5, 6.6), (-0.4, 9.0), (-1.9, 10.4)]
    cresta = [(-3.5, 10.2), (-4.3, 9.1)]
    lomo = [(-3.4, 11.4), (-1.0, 12.0), (1.3, 10.6), (2.5, 7.6), (3.2, 4.0), (4.0, 0)]
    perfil = panza + cresta + lomo
    COL = 3
    m = np.zeros((COL + 1, len(perfil), 3))
    for i in range(COL + 1):
        baja = 1.0 if i in (0, COL) else r.uniform(0.9, 1.08)
        for j, (z, y) in enumerate(perfil):
            lejos = 1 if 4 <= j <= 9 else 0.4
            m[i, j] = [(i / COL - 0.5) * ancho, y * (1 + (baja - 1) * (y / alto)) + r.uniform(-0.18, 0.18) * lejos * (y > 0), z + r.uniform(-0.25, 0.25) * lejos]
        if i in (0, COL):  # las orillas embonan con el tramo de junto
            m[i, :, 1:] = [[z, 0][::-1] if False else [y, z] for z, y in perfil]
    for i in range(COL):
        for j in range(len(perfil) - 1):
            a, b, d, e = m[i, j], m[i + 1, j], m[i + 1, j + 1], m[i, j + 1]
            for tri in ((b, a, e), (b, e, d)):
                if np.linalg.norm(np.cross(tri[1] - tri[0], tri[2] - tri[0])) > 1e-4:
                    c.cara(list(tri))
    # tapas de los lados, en abanico desde adentro
    for i, s in ((0, 1), (COL, -1)):
        cen = np.array([m[i, 0, 0], 4.5, 1.6])
        for j in range(len(perfil) - 1):
            q = [cen, m[i, j], m[i, j + 1]]
            c.cara(q if s > 0 else [q[0], q[2], q[1]])
    return c


def filo(largo, ancho, semilla, tonos, densidad=8, grueso=0.17):
    """Una pluma que es la hoja de una espada: recazo angosto, gavilanes, dos filos y punta."""
    c = Cuerpo(largo, densidad, tonos, barbas, semilla)
    est = [(0.0, 0.13), (0.2, 0.15), (0.21, 0.72), (0.235, 0.8), (0.25, 0.34), (0.62, 0.38), (0.84, 0.46), (1.0, 0.0)]
    P = lambda t, x, f=0.0: np.array([x, t * largo, 0.05 * largo * t * t + f])
    for (t0, w0), (t1, w1) in zip(est, est[1:]):
        for lado in (-1, 1):
            for f in (-1, 1):
                g0, g1 = f * grueso * (1 - t0 * 0.6), f * grueso * (1 - t1 * 0.6)
                q = [P(t0, 0, g0), P(t0, lado * w0 * ancho), P(t1, lado * w1 * ancho), P(t1, 0, g1)]
                cara_hacia(c, q[:2] + [P(t1, 0)] if w1 == 0 else q, (0, 0, f), ancho=ancho)
    for f in (-1, 1):  # la canal encendida
        a, s = 0.07 * ancho + 0.02, f * (grueso * 1.05 + 0.02)
        luz_cara(c, [P(0.26, -a, s * 0.86), P(0.26, a, s * 0.86), P(0.8, a * 0.6, s * 0.53), P(0.8, -a * 0.6, s * 0.53)], (0, 0, f))
    return c


def ala(s, largas, cortas):
    """Media corona de hojas: gozne en el origen, abierta hacia s·X y hacia arriba, con plumas cortas tapando el nacimiento."""
    copias = []
    for j in range(8):
        f = j / 7
        a = -20 + 100 * f                       # de vencida a casi parada
        l = 15 + 12 * np.sin(np.pi * (0.16 + 0.6 * f))
        copias.append((largas[j % 2], np.diag([s, 1, 1]) @ rot("z", a - 90) @ rot("y", 10) @ np.diag([1.2, 1, 1.2]), l / 7, (s * 1.6 * np.cos(np.radians(a)), 1.6 * np.sin(np.radians(a)), 0.16 * j)))
    for j in range(8):
        f = j / 7
        a = -14 + 98 * f
        copias.append((cortas[j % 2], np.diag([s, 1, 1]) @ rot("z", a - 90) @ rot("y", -14) @ np.diag([1.3, 1, 1.4]), (9.5 + 3.6 * np.sin(np.pi * f)) / 7, (s * 0.9 * np.cos(np.radians(a)), 0.9 * np.sin(np.radians(a)), -0.5 + 0.06 * j)))
    return copias


def armar():
    k = Kit("Escombros")
    I = np.eye(3)
    r = np.random.default_rng(7)
    esp = taller.espiral(np.zeros((11, 11), bool), 0, 0, 11, 2)
    cua = taller.cuadros(np.zeros((9, 9), bool), 0, 0, 9, 1)
    rom = taller.rombo(np.zeros((11, 11), bool), 5, 5, 5, 1)
    rom[5, 5] = True

    def suelto(nombre, tam, tonos, pinta, cuantas, semilla, densidad=8, hondo=0.32):
        k.pieza(nombre, [(bloque(tam, densidad, tonos, pinta, mellas(tam, np.random.default_rng(semilla), cuantas, hondo), semilla), I, 1, (0, 0, 0))], conluz=False)
    LADOS = ("frente", "atras", "der", "izq", "arriba", "abajo")
    # Guardián
    suelto("CuboTemplo1", (2.4, 2.4, 2.4), TEMPLO, de_piedra((10, 7), rajas=2), 4, 21)
    suelto("CuboTemplo2", (2.8, 2.2, 2.4), TEMPLO, de_piedra((11, 9), glifo=esp, caras=("frente", "der", "arriba", "atras")), 3, 22, hondo=0.22)
    suelto("CuboTemplo3", (1.7, 2.7, 1.8), TEMPLO, de_piedra((7, 6), rajas=2), 5, 23, hondo=0.42)
    tam = (6, 6, 6)
    b = bloque(tam, 6, TEMPLO, de_piedra((12, 9), glifo=np.kron(rom, np.ones((2, 2), bool)), caras=LADOS, oro=LADOS, rajas=1), mellas(tam, np.random.default_rng(31), 4, 0.16), 31)
    ventana(b, tam, 2.25, 0.22, 0)
    k.pieza("BloqueTemplo", [(b, I, 1, (0, 0, 0))], luz="#17F2D4")
    tam = (3, 3, 3)
    esquinas = [((x, y, z), 2.05 * 1.5 / np.sqrt(3) * 1.12) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    b = bloque(tam, 8, TEMPLO, de_piedra(None, oro=LADOS), esquinas, 32)
    ventana(b, tam, 0.98, 0.2, 0.5)
    k.pieza("OrbeTemplo", [(b, I, 1, (0, 0, 0))], luz="#FFD34A")
    # piso de cualquier sala (en gris: se baña con su color)
    for i in range(3):
        tam = [(4.6, 1.3, 4.4), (4.0, 1.1, 4.8), (3.2, 1.2, 3.6)][i]
        suelto(f"LosaRota{i + 1}", tam, GRIS, de_piedra((13, 11), rajas=3, claro=0.6), 5, 40 + i, 6, 0.75)
    # Señor de la Guerra
    vidrio = dict(tonos=OBSIDIANA, densidad=6, filo=(1, 3), desde=0.1, grueso=0.12, irregular=0.4)
    E = [cristal(3.4, 0.95, 5, 0.42, base=0.35, semilla=50 + i, hunde=0, **vidrio) for i in range(2)]
    for i, c in enumerate(E):
        k.pieza(f"Esquirla{i + 1}", [(c, I, 1, (0, -1.6, 0))], luz="#FF5A1E")
    G = [cristal(10, 1.7, 5, 0.6, base=0.9, semilla=54 + i, **vidrio) for i in range(3)]
    k.pieza("PicoObsidiana1", [(G[0], rot("x", -5), 1, (0, 0, 0)), (G[1], afuera(60, 20), 0.62, (0.9, 0, 0.2)), (G[2], afuera(-100, 26), 0.55, (-0.8, 0, -0.2)), (G[1], afuera(170, 30, 60), 0.42, (0, 0, -0.8))], luz="#FF5A1E")
    k.pieza("PicoObsidiana2", [(G[2], rot("z", 6), 0.95, (0.3, 0, 0)), (G[0], afuera(-40, 17), 0.74, (-0.7, 0, 0.5)), (G[1], afuera(110, 33), 0.5, (0.9, 0, -0.5))], luz="#FF5A1E")
    # Autómata
    k.pieza("Chatarra1", [(engrane(0.55, 1.25, 1.7, 0.6, 8, 8, HIERRO, 60), I, 1, (0, 0, 0))], conluz=False)

    def lamina(c, kk, mundo, q, n, borde, lados, datos):
        h, w = borde.shape
        u, v = np.meshgrid(np.arange(w), np.arange(h))
        t = np.full((h, w), 4.0 + float(n @ LUZ) * 2.2)
        ox = np.kron(c.r.random((h // 3 + 1, w // 3 + 1)), np.ones((3, 3)))[:h, :w]
        t = t + np.where(ox > 0.7, -1.8, np.where(ox < 0.18, 1.2, 0))
        if h > 8 and w > 8:
            m = np.minimum(np.minimum(u, w - 1 - u), np.minimum(v, h - 1 - v))
            t = np.where((m == 2) & ((u + v) % 5 == 0), 9, t)
        return np.where(borde < 1, t + 1.6, t)
    tam = (2.8, 0.4, 2.0)
    k.pieza("Chatarra2", [(bloque(tam, 8, HIERRO, lamina, mellas(tam, np.random.default_rng(62), 3, 1.4), 62), I, 1, (0, 0, 0))], conluz=False)
    k.pieza("Chatarra3", [(prisma(0.55, 3.0, 8, 8, HIERRO, 63), rot("z", 90), 1, (0, 0, 0))], conluz=False)
    k.pieza("Chatarra4", [(prisma(0.8, 0.6, 6, 8, HIERRO, 64), I, 1, (0, 0.9, 0)), (prisma(0.38, 2.0, 6, 8, HIERRO, 65), I, 1, (0, -0.4, 0))], conluz=False)
    # Faraón
    suelto("Arenisca1", (2.6, 2.2, 2.2), ARENISCA, de_piedra((12, 6), glifo=cua, caras=("frente", "der", "atras"), tono=O0 + 2, claro=0.3), 4, 71, hondo=0.3)
    suelto("Arenisca2", (1.9, 2.8, 1.8), ARENISCA, de_piedra((8, 5), rajas=2, claro=0.3), 5, 72, hondo=0.42)
    for i in range(2):
        k.pieza(f"OlaArena{i + 1}", [(ola(80 + i), I, 1, (0, 0, 0))], conluz=False)
    # Alba
    suelto("Marmol1", (2.5, 2.0, 2.3), MARMOL, de_piedra(None, oro=("frente", "arriba"), claro=0.8), 5, 91, hondo=0.4)
    suelto("Marmol2", (1.8, 2.6, 1.7), MARMOL, de_piedra((9, 7), rajas=2, claro=0.8), 5, 92, hondo=0.45)
    HO = [filo(7, 1.0, 95, AURORA), filo(7, 0.84, 96, AURORA)]
    PL = [pluma(7, 1.0, 97, AURORA), pluma(7, 0.86, 98, AURORA, dobla=0.1, muescas=(0.34, 0.5, 0.68, 0.8))]
    for q, s in (("D", 1), ("I", -1)):
        k.pieza("AlaAurora" + q, ala(s, HO, PL), luz="#FFF6CC")
    k.exportar(Path(__file__).parent / "sal")


if __name__ == "__main__":
    armar()
