# Estampas de Alba, la espada del amanecer: alas de plumas de luz, soles tallados y la hoja alada. De blanco a oro, a durazno y a rosa:
# los colores de cuando sale el sol.
import numpy as np
from estampas_base import *

K, H = "Alba", "AlbaHoja"
ESCALAS[H] = [C(x) for x in "FFFFFF F4F0FA D6D4EC A9A2CC 7E6FA6 54406E 2A1638".split()]  # la hoja, blanca con sombra lila


def pluma(L, x, y, a, largo, ancho, tonos=(0, 1, 2, 3, 5), curva=0.0, escala=K, filo=True):
    """Una pluma que nace en (x, y) y apunta hacia `a`: punta clara, cañón, cara de luz y cara de sombra. tonos = punta, luz, sombra, cañón, filo."""
    c, s = np.cos(a), np.sin(a)
    u, v = ((L.X - x) * c + (L.Y - y) * s) / max(largo, 1e-3), -(L.X - x) * s + (L.Y - y) * c
    v = v - curva * largo * u * u
    if c < 0:
        v = -v  # la luz siempre por arriba
    w = ancho * np.clip(u / 0.26, 0.2, 1) ** 0.7 * np.clip(1 - (np.clip(u - 0.26, 0, None) / 0.74) ** 1.9, 0, 1) ** 0.85
    if largo > 9:  # las muescas de la orilla
        for q in (0.44, 0.66):
            w = np.where(v < 0, np.minimum(w, ancho * (0.42 + 5.0 * np.abs(u - q))), w)
    if filo:
        L.pon((u > -0.02) & (u < 1 + 0.9 / largo) & (np.abs(v) < w + 0.95), tonos[4], escala)
    m = (u >= 0) & (u <= 1) & (np.abs(v) < w)
    L.pon(m, tonos[2], escala)
    L.pon(m & (v > -0.1 * ancho), tonos[1], escala)
    L.pon(m & (u > 0.62), tonos[0], escala)
    L.pon(m & (u < 0.26), tonos[2], escala)
    if ancho > 1.6:
        L.pon(m & (np.abs(v + 0.08 * ancho) < 0.55) & (u < 0.8), tonos[3], escala)
    if largo > 12:
        L.pon((u > -0.2) & (u < 0.1) & (np.abs(v) < 0.75), tonos[3], escala)


def ala(L, x, y, lado, k, abre, n=8, tonos=(0, 1, 2, 3, 5), bate=0.0):
    """Un ala de frente. (x, y) = donde nace; lado 1 = derecha; abre 0..1 = cerrada a abierta de par en par."""
    brazo = [np.array(p) * k for p in ((0, 0), (6, 8), (13, 13.5), (21, 15.5))]
    giro = np.radians(-52 * (1 - abre) + bate)
    c, s = np.cos(giro), np.sin(giro)
    pts = [np.array((x + lado * (p[0] * c - p[1] * s) * (0.35 + 0.65 * abre), y + p[0] * s + p[1] * c)) for p in brazo]

    def donde(q):  # q = 0 en la punta, 1 en el cuerpo
        z = (1 - q) * (len(pts) - 1)
        i = min(int(z), len(pts) - 2)
        return pts[i] + (pts[i + 1] - pts[i]) * (z - i)

    def hacia(q):
        g = np.radians((64 - 140 * q ** 0.86) * (0.25 + 0.75 * abre) - 74 * (1 - abre) + bate * (1 - q))
        return g if lado > 0 else np.pi - g
    for j in range(n):
        q = j / (n - 1)
        p = donde(q * 0.96)
        pluma(L, p[0], p[1], hacia(q), k * (27 - 12 * q ** 0.7), max(0.9, k * 2.7), tonos, -0.10 * lado)
    m = max(3, n - 3)
    for j in range(m):  # las plumas cortas de encima
        q = 0.06 + 0.9 * j / (m - 1)
        p = donde(q)
        pluma(L, p[0], p[1], hacia(q), k * (12.5 - 4 * q), max(0.8, k * 2.5), (1, 0, 1, 2, 4), -0.10 * lado)
    for g, tono in ((2.3, 5), (1.6, 2), (0.9, 0)):
        tira(L, pts, [k * g * 1.1, k * g, k * g * 0.9, k * g * 0.4], tono, K)


def sol(L, x, y, r, giro=0.0, rayos=1.0, nucleo=0.0, n=12):
    """El sol tallado: disco de oro con su aro de muescas y rayos de hoja, largos y cortos."""
    if rayos > 0.02:
        for j in range(n * 2):
            a = giro + j / (n * 2) * 2 * np.pi
            larga = j % 2 == 0
            cristal(L, x + np.cos(a) * r * 0.96, y + np.sin(a) * r * 0.96, a, r * (0.86 if larga else 0.42) * rayos, max(1.2, r * (0.17 if larga else 0.12)), K, tonos=(0, 1, 3, 4), hombro=0.28)
        L.contorno(K, 5)
    dx, dy = L.X - x, L.Y - y
    q, a = np.hypot(dx, dy), np.arctan2(dy, dx) - giro * 0.5
    L.pon(q < r, 4, K)
    L.pon(q < r * 0.93, 2.6, K)
    if r > 9:
        L.pon((q < r * 0.86) & (q > r * 0.70) & (np.mod(a / (2 * np.pi) * n + 0.25, 1) < 0.5), 4, K)
        L.pon((q < r * 0.66) & (q > r * 0.60), 4, K)
    L.pon(q < r * 0.60, 1.6 - nucleo, K)
    L.pon(q < r * 0.40, 0, K)


def hoja_alba(L, x, y, a, k, brasa=0.0):
    """La Hoja del Alba. (x, y) = su punta, `a` = hacia dónde apunta, k = tamaño (1 = 78 de largo)."""
    c, s = np.cos(a), np.sin(a)
    u, v = -((L.X - x) * c + (L.Y - y) * s) / k, (-(L.X - x) * s + (L.Y - y) * c) / k
    if 0.6 * s + 0.8 * c > 0:
        v = -v
    e = max(0.5, 0.6 / k)
    w = np.where(u < 16, 5.2 * np.clip(u / 16, 0, 1) ** 0.75, 5.2)
    m = (u >= 0) & (u < 52) & (np.abs(v) < w)
    L.pon(m, 2.6, H)
    L.pon(m & (v < 0), 0.6, H)
    L.pon(m & (np.abs(v) > w - 1.5 * e), 0, K)
    for q in (-1, 1):
        L.pon(m & (np.abs(v - q * 1.9) < 0.62 * max(1, 0.7 / k)) & (u > 11), 3 - 2 * brasa, K)
    L.pon(m & (np.abs(np.mod(u * 0.9 + v * 0.7, 21) - 9) < 1.0), 0, H)
    # la guarda: sol cuadrado con dos cuernos hacia la hoja
    for lado in (-1, 1):
        z = v * lado
        brazo = (z > 4) & (z < 16) & (np.abs(u - 56) < 2.3)
        cuerno = (z > 12.4) & (z < 16.6) & (u > 45) & (u < 58) & (z < 16.6 - np.clip(48 - u, 0, 9))
        for g, tono in ((brazo | cuerno, 3.4 if lado > 0 else 2.4), ((brazo & (u < 55)) | (cuerno & (z > 15)), 1.2)):
            L.pon(g, tono, K)
        for q, l in ((-0.62, 10.0), (-1.05, 8.0)):
            du = u - 56
            p, h = -du * np.sin(q) + z * np.cos(q), du * np.cos(q) + z * np.sin(q)
            L.pon((p > 0) & (p < l) & (np.abs(h) < 1.9 * (1 - p / l) + 0.5), 3, K)
    q = np.maximum(np.maximum(np.abs(u - 56), np.abs(v)), (np.abs(u - 56) + np.abs(v)) * 0.72)
    L.pon(q < 7.4, 3 + 0.8 * (v > 0), K)
    L.pon((q < 7.4) & (q > 5.8) & (v - (u - 56) < 0), 1, K)
    g = np.maximum(np.abs(u - 56), np.abs(v))
    L.pon(g < 4.2, 4, K)
    L.pon(g < 3.2, 1.4 - brasa, K)
    puno = (u > 63) & (u < 73.5) & (np.abs(v) < 2.3)
    L.pon(puno, 1 + 1.4 * (v > 0) + 1.6 * (np.mod(u, 3.6) < 1.2), H)
    q = np.abs(u - 76) + np.abs(v)
    L.pon(q < 5.2, 3, K)
    L.pon((q < 5.2) & (v < 0), 1, K)


@estampa("EstAlbaTajo", amplia=2, nota="el tajo que es un ala: plumas de luz de blanco a rosa; barre por enfrente, visto por la espalda")
def _(L, i, t):
    def orilla(atras, t):
        f = np.mod(atras * 13, 1)
        return 0.95 * np.clip(1 - np.abs(2 * f - 0.9) ** 2.2, 0, 1)
    m = medialuna(L, t, orilla, grueso=0.60, come=0)
    d, s, u = m["d"], m["s"], m["u"]
    rho = np.hypot(L.X / 22.5, (L.Y - 24) / 17.5)
    f = np.mod((u + 0.16 * np.clip(rho - 1, 0, 1)) * 13, 1)
    se_va = suave(0.42, 0.92, t)
    # las plumas se van soltando de la cola a la cabeza
    cual = np.floor((u + 0.16 * np.clip(rho - 1, 0, 1)) * 13)
    queda = np.mod(np.sin(cual * 12.9898) * 43758.5453, 1) * 0.5 + 0.5 * s > se_va * 1.05
    si = m["si"] & queda
    calor = np.interp(d, [0, 0.25, 0.5, 0.78, 1], [4.4, 3.2, 1.8, 0.4, 0]) + 2.2 * (1 - s) ** 1.6 + 1.6 * se_va
    L.pon(si, np.clip(calor, 0, 5), K)
    L.pon(si & (f < 0.12) & (d > 0.30), np.clip(calor + 2.2, 3, 5), K)  # la rendija entre pluma y pluma
    L.pon(si & (np.abs(f - 0.55) < 0.07) & (d > 0.35) & (d < 0.8), np.clip(calor + 1, 1, 5), K)  # el cañón
    L.limpia()
    L.contorno(K)
    if i < 6:
        x, y = m["punta"](min(1, m["cabeza"]) * 0.99, 1.16)
        g = (8, 12, 14, 12, 8, 4)[i]
        estrella(L, x, y, g + 2, g * 0.26, 8, 0.0, 2, K, 0.55)
        estrella(L, x, y, g, g * 0.17, 8, 0.0, 0, K, 0.55)
    r = np.random.RandomState(5)
    for j in range(9):  # plumas sueltas
        q, nace = r.uniform(0.1, 0.95), r.uniform(0.02, 0.2)
        k = (t - 0.05 - q * 0.2 - nace) / r.uniform(0.4, 0.6)
        if 0 < k < 1:
            x, y = m["punta"](q, 1.2 + 0.4 * (1 - (1 - k) ** 2) * r.uniform(0.6, 1.2))
            pluma(L, x + 3 * k, y - 4 * k * k, r.uniform(0, 6.3) + 2 * k, 6.5 * (1 - 0.6 * k), 1.5, (0, 1, 2, 3, 6))


@estampa("EstAlbaEstalla", amplia=2, nota="el golpe del amanecer: un sol de rayos filosos que revienta en plumas; centrado")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, K, puntas=12)
    k = (i - 2) / 13
    sale = float(1 - (1 - np.clip((k + 0.3) / 0.42, 0, 1)) ** 2.4)
    r = np.random.RandomState(4)
    n = 13
    for j in range(n):  # los rayos: largos y cortos, desiguales, que se van adelgazando
        a = j / n * 2 * np.pi + 0.3 + r.uniform(-0.1, 0.1)
        l = r.uniform(24, 31) if j % 2 == 0 else r.uniform(15, 21)
        f = float(suave(0.18 + 0.02 * (j % 5), 0.62, k))
        desde = 5 + (l - 7) * f
        if l * sale - desde > 1.5:
            cristal(L, x0 + np.cos(a) * desde, y0 + np.sin(a) * desde, a, l * sale - desde, 4.6 * (1 - 0.75 * f), K, tonos=(0, 1, 3, 4), hombro=0.25)
    L.contorno(K, 5)
    if k < 0.6:
        g = 12.5 * (1 - (k / 0.6) ** 1.6)
        for q, tono in ((1.0, 4), (0.86, 2.6), (0.64, 1), (0.44, 0)):
            disco(L, x0, y0, g * q, tono, K)
    for j in range(13):  # las plumas que se sueltan
        a = j / 13 * 2 * np.pi + r.uniform(-0.2, 0.2)
        f = (k - 0.10 - r.uniform(0, 0.14)) / 0.72
        if 0 < f < 1:
            d = 9 + r.uniform(15, 23) * (1 - (1 - f) ** 2)
            pluma(L, x0 + np.cos(a) * d, y0 + np.sin(a) * d - 8 * f * f, a + r.uniform(-2.2, 2.2) * f, 11.5 * (1 - 0.6 * f ** 2), 2.5 * (1 - 0.5 * f), (0, 1, 2, 3, 6))
    L.limpia(2)
    L.contorno(K)
    brasas(L, t, 7, 16, 31, K, x0, y0, cae=6)


@estampa("EstAlbaBrota", amplia=2, nota="una hoja de luz con alas que sale del piso, las abre y se deshace en plumas; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.06) / 0.18, 0, 1)) ** 2.2
    abre = float(1 - (1 - np.clip((t - 0.08) / 0.22, 0, 1)) ** 3)
    va = suave(0.62, 1.0, t)
    alto = 60 * sube
    if i == 0:
        for g, tono in ((3.4, 3), (2.2, 1), (1.1, 0)):
            L.pon((np.abs(L.X) < g * (1 - L.Y / 62)) & (L.Y >= 0), tono, K)
        L.contorno(K, 4)
        return
    # el resplandor de atrás, en franjas que suben
    w = 13 * (1 - t) ** 0.6
    franja = np.mod(L.Y - i * 3.0, 8) > 1.2 + 5 * t
    for g, tono in ((1.0, 5), (0.72, 4)):
        L.pon((np.abs(L.X) < w * g * np.clip(1.05 - (L.Y / max(alto, 1)) ** 2, 0, 1)) & (L.Y >= 0) & franja, tono, K)
    if abre > 0.05 and va < 0.55:
        for lado in (-1, 1):
            ala(L, lado * 4, 20 + 3 * abre, lado, 0.76 * (0.5 + 0.5 * abre), abre, 6, bate=6 * np.sin(i * 1.1))
    # la hoja
    if va < 0.75:
        ancho = 5.6 * (1 - 0.5 * suave(0.45, 0.75, t))
        perfil = np.clip((alto - L.Y) / 17, 0, 1) ** 0.8 * ancho
        L.pon((np.abs(L.X) < perfil + 1.2) & (L.Y < alto) & (L.Y >= 0), 5, K)
        m = (np.abs(L.X) < perfil) & (L.Y < alto) & (L.Y >= 0)
        L.pon(m, 2.4, H)
        L.pon(m & (L.X < 0), 0.6, H)
        L.pon(m & (np.abs(L.X) > perfil - 1.2), 0, K)
        for q in (-1, 1):
            L.pon(m & (np.abs(L.X - q * 2.1) < 0.6) & (L.Y < alto - 12) & (ancho > 4), 3, K)
        L.pon(m & (np.abs(np.mod(L.Y * 0.9 + L.X * 0.7 - i * 2, 19) - 9) < 1.1), 0, H)
    L.limpia()
    if va > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, va * 0.9, 0, 26, 3, 30, 14, -16)
    r = np.random.RandomState(6)
    for j in range(9):  # las plumas que suelta
        nace = 0.28 + 0.045 * j
        f = (t - nace) / 0.42
        if 0 < f < 1:
            q = 1 if j % 2 else -1
            pluma(L, q * (6 + 17 * f + r.uniform(0, 5)), r.uniform(18, 40) + 10 * f - 18 * f * f, r.uniform(0, 6.3) + 3 * f * q, 8 * (1 - 0.5 * f), 1.8, (0, 1, 2, 3, 5))
    L.contorno(K)
    if i <= 3:
        g = (1.0, 0.9, 0.55)[i - 1]
        for q, h, tono in ((31, 12, 2), (26, 8, 0)):
            L.pon(L.Y < h * g * np.clip(1 - np.abs(L.X) / (q * g), 0, 1) ** 1.6 + 1.4 * (np.abs(L.X) < q * g), tono, K)
    brasas(L, t, 12, 12, 26, K, 0, 8, cae=-8)
    L.quita(L.Y < 0.6)


@estampa("EstAlbaAura", modo="ciclo", n=64, amplia=2, nota="las alas de luz en la espalda de quien ataca, batiendo; el cuerpo queda en medio; abajo del cuadro es el piso")
def _(L, i, t):
    b = np.sin(2 * np.pi * t)
    for lado in (-1, 1):
        ala(L, lado * 2.4, 14, lado, 0.64, 0.93 + 0.07 * b, 6, bate=9 * b)
    L.limpia()
    L.contorno(K)
    r = np.random.RandomState(2)
    for j in range(6):
        k = (t + r.uniform()) % 1
        cuadro(L, r.uniform(-20, 20), 4 + 38 * k, 1.6 if k < 0.6 else 1.1, 1 + 3 * k, K)
    for x, f in ((-15, 0.1), (17, 0.6)):  # dos plumas que caen
        k = (t + f) % 1
        pluma(L, x + 2 * np.sin(6.3 * k), 17 - 15 * k, 2.4 + np.sin(6.3 * k), 6, 1.4, (0, 1, 2, 3, 6))


@estampa("EstAlbaOnda", n=128, amplia=1, nota="el aro del amanecer: plumas de luz que corren por el piso hacia afuera; visto desde arriba")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 15.0)
    ancho = min(ancho, fuera * 0.36)
    n = 22
    f = np.mod(a / (2 * np.pi) * n + 0.10 * (r - fuera), 1)
    punta = ancho * (0.45 + 0.75 * np.clip(1 - np.abs(2 * f - 1) ** 2.0, 0, 1))  # las plumas, hacia afuera
    d = (r - (fuera - ancho * 0.55)) / np.maximum(punta, 0.3)
    cual = np.floor(a / (2 * np.pi) * n + 0.10 * (r - fuera))
    queda = np.mod(np.sin(cual * 78.233) * 43758.5453, 1) > suave(0.5, 0.95, t)
    si = (d > 0) & (d < 1) & queda
    tono = np.interp(d, [0, 0.15, 0.45, 0.8, 1], [0, 0.4, 1.6, 2.8, 4]) + 2 * suave(0.35, 1, t)
    L.pon(si, np.clip(tono, 0, 5), K)
    L.pon(si & (f < 0.13) & (d > 0.12), 5, K)
    L.pon((np.abs(r - fuera + ancho * 0.8) < 0.9) & (t < 0.7), 2 + 3 * t, K)
    L.limpia()
    L.contorno(K)


@estampa("EstAlbaSello", modo="fija", n=128, amplia=4, nota="el sello del amanecer: un sol tallado entre dos aros con símbolos y plumas por fuera; visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r = np.hypot(x, y)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, K)
    for j in range(20):  # plumas hacia afuera
        q = j / 20 * 2 * np.pi
        pluma(L, np.cos(q) * 49, L.n / 2 + np.sin(q) * 49, q, 14 if j % 2 == 0 else 10.5, 3.6, (0, 1, 2, 4, 5))
    aro(49, 53, 4); aro(50.0, 51.9, 1)
    aro(32.6, 36.4, 4); aro(33.6, 35.4, 2)
    for j in range(8):
        q = (j + 0.5) / 8 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 42.7, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.25 + 3.5).astype(int), np.floor(u / 1.25 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(j * 5 + 2) % 8][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 3, K)
        q = j / 8 * 2 * np.pi
        cuadro(L, np.cos(q) * 42.7, L.n / 2 + np.sin(q) * 42.7, 3.2, 2, K)
    sol(L, 0, L.n / 2, 15.5, 0.13, 1.0, 0.4, 10)
    L.contorno(K)


@estampa("EstAlbaHuella", modo="fija", n=96, amplia=5, nota="la luz quemada en el piso: rayos de sol grabados, desiguales; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    r = np.random.RandomState(8)
    x, y = L.X, L.Y - y0
    q, a = np.hypot(x, y), np.arctan2(y, x)
    n = 15
    rayos = [(j / n * 2 * np.pi + r.uniform(-0.09, 0.09), r.uniform(25, 45), r.uniform(2.4, 4.2)) for j in range(n)]
    for g, tono in ((1.45, 5), (1.0, 4), (0.62, 2), (0.26, 0)):
        for b, l, w in rayos:
            u, v = x * np.cos(b) + y * np.sin(b), -x * np.sin(b) + y * np.cos(b)
            L.pon((u > 11) & (u < l * (0.8 + 0.2 * g)) & (np.abs(v) < w * g * np.clip(1 - (u - 11) / (l - 11), 0, 1) ** 0.7), tono, K)
    for r0, r1, tono in ((8, 15.5, 5), (9, 14.4, 4), (10, 13.2, 2)):
        L.pon((q > r0) & (q < r1) & ((ruido(x * 0.3, y * 0.3, 2) > 0.16) | (tono == 5)), tono, K)
    for j in range(22):
        b, d = r.uniform(0, 2 * np.pi), r.uniform(18, 44)
        cuadro(L, np.cos(b) * d, y0 + np.sin(b) * d, r.choice((1.4, 2.4)), r.choice((1, 2, 3, 4)), K)
    L.limpia(2)


@estampa("EstAlbaSol", n=96, amplia=1, nota="el sol tallado que se abre, gira, truena y se cierra en aros; centrado")
def _(L, i, t):
    y0 = L.n * 0.5
    crece = float(1 - (1 - np.clip((t + 0.05) / 0.32, 0, 1)) ** 2.6)
    baja = suave(0.72, 1.0, t)
    if i == 0:
        disco(L, 0, y0, 9, 2, K)
        disco(L, 0, y0, 6, 0, K)
        L.contorno(K, 4)
        return
    r = 23.5 * crece * (1 - 0.35 * baja)
    late = 0.86 + 0.14 * np.sin(i * 1.9)
    sol(L, 0, y0, r, t * 1.5, crece * late * (1 - baja) ** 0.7, 0.6 + 0.6 * np.sin(i * 1.3), 12)
    L.contorno(K)
    if baja > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, baja, 0, y0, 6, 60, 22, 0)
    g = np.random.RandomState(3)
    for j in range(16):  # luz que se junta y luego se escapa
        f = (t * 2 + g.uniform()) % 1
        a = g.uniform(0, 2 * np.pi)
        d = (46 - 22 * f) if t < 0.45 else (24 + 22 * f)
        cuadro(L, np.cos(a) * d, y0 + np.sin(a) * d, 2.2 if f < 0.6 else 1.3, 1 + 3 * f, K)


@estampa("EstAlbaAlada", n=96, amplia=1, nota="la Hoja del Alba cae, se clava, abre las alas de par en par y amanece detrás; se va en plumas; abajo del cuadro es el piso (lo pintado ocupa los tres cuartos de abajo)")
def _(L, i, t):
    k = 0.80
    punta = (52, 14, -5)[i] if i < 3 else -5
    brasa = float(np.interp(i, [0, 2, 7, 11], [1, 1, 0.3, 0.8]))
    abre = float(1 - (1 - np.clip((i - 2.4) / 4.0, 0, 1)) ** 2.6)
    if i < 3:
        for x, w, l in ((0, 7, 60), (-10, 2.6, 44), (10, 2.6, 48), (-18, 1.6, 30), (18, 1.6, 34)):
            for g, tono in ((1, 4), (0.62, 2), (0.3, 0)):
                L.pon((np.abs(L.X - x) < w * g * np.clip((L.Y - punta) / 14, 0, 1) * np.clip((punta + 30 + l - L.Y) / 34, 0, 1)) & (L.Y > max(punta, 0)), tono, K)
    else:
        sube = float(1 - (1 - np.clip((i - 2) / 5, 0, 1)) ** 2)
        sol(L, 0, 4 + 31 * sube, 17.5 * (0.5 + 0.5 * sube), t * 1.6, 0.86 + 0.1 * np.sin(i * 1.7), 0.6, 12)
        L.contorno(K)
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        for lado in (-1, 1):
            ala(L, lado * 3, 35, lado, 0.94 * (0.45 + 0.55 * abre), abre, 10, bate=-27 * abre + 5 * np.sin(i * 0.9))
        L.contorno(K)
        si = L.tono >= 0
        L.tono[~si], L.cual[~si] = antes[0][~si], antes[1][~si]
    antes = (L.tono.copy(), L.cual.copy())
    L.tono[:] = -1
    hoja_alba(L, 0, punta, -np.pi / 2, k, brasa)
    L.contorno(K)
    si = L.tono >= 0
    L.tono[~si], L.cual[~si] = antes[0][~si], antes[1][~si]
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(K)
    rompe = suave(0.76, 1.0, t)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 34, 5, 90, 20, -14)
        r = np.random.RandomState(7)
        for j in range(12):
            a = r.uniform(0.1, 3.0)
            d = r.uniform(14, 44) * (0.5 + 0.5 * rompe)
            pluma(L, np.cos(a) * d, 30 + np.sin(a) * d * 0.8, r.uniform(0, 6.3) + rompe, 10 * (1 - 0.6 * rompe), 2.2, (0, 1, 2, 3, 6))
    if i in (2, 3, 4):
        g = (1.0, 0.8, 0.45)[i - 2]
        for q, alto, tono in ((47, 16, 3), (44, 11, 2), (38, 6, 0)):
            L.pon(L.Y < alto * g * np.clip(1 - np.abs(L.X) / (q * g), 0, 1) ** 1.7 + 1.5 * (np.abs(L.X) < q * g), tono, K)
    L.quita(L.Y < 1)


@estampa("EstAlbaAmanece", amplia=2, nota="el sol que sale del piso: medio disco tallado con rayos largos y una franja de luz pegada al horizonte; se va en plumas; abajo del cuadro es el piso")
def _(L, i, t):
    sube = float(1 - (1 - np.clip((t + 0.06) / 0.26, 0, 1)) ** 2.4)
    va = suave(0.60, 1.0, t)
    if i > 0:
        late = 0.9 + 0.1 * np.sin(i * 1.7)
        r0 = 17.0 * (0.45 + 0.55 * sube) * (1 - 0.25 * va)
        sol(L, 0, -9 + 12 * sube, r0, 0.13 + t * 1.1, 0.95 * sube * late, 0.4, 13)
        L.contorno(K)
    if va > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, va, 0, -6, 4, 40, 22, -20)
    # la franja de luz del horizonte: ancha y baja, tapa el canto del sol
    g = (0.75, 1.0, 1.0, 1.0, 1.0, 0.97, 0.94, 0.9, 0.86, 0.8, 0.72, 0.62, 0.5, 0.36, 0.2, 0)[i]
    if g > 0:
        for q, alto, tono in ((31.5, 6.5, 4), (30, 4.8, 3), (26, 3.2, 1.6), (20, 1.8, 0)):
            borde = alto * g ** 0.7 * np.clip(1 - np.abs(L.X) / (q * g), 0, 1) ** 0.8
            L.pon((L.Y < borde + 0.9) & (np.abs(L.X) < q * g), tono, K)
    L.limpia()
    L.contorno(K)
    r = np.random.RandomState(9)
    for j in range(8):  # plumas que saltan
        f = (t - 0.10 - 0.045 * j) / 0.5
        if 0 < f < 1:
            a = np.radians(r.uniform(25, 155))
            d = 19 + r.uniform(4, 13) * (1 - (1 - f) ** 2)
            pluma(L, np.cos(a) * d, 6 + np.sin(a) * d - 9 * f * f, r.uniform(0, 6.3) + 3 * f, 8.5 * (1 - 0.6 * f), 2.0, (0, 1, 2, 3, 6))
    brasas(L, t, 10, 14, 27, K, 0, 8, cae=-6)
    L.quita(L.Y < 0.6)


@estampa("EstAlbaHaz", amplia=2, nota="el rayo del amanecer, de arriba a abajo del cuadro: corazón blanco y orillas de pluma que corren hacia abajo, con pulsos de luz; revienta abajo como sol y se apaga afilándose")
def _(L, i, t):
    abre = (0.22, 0.75, 1.0, 1.0, 0.98, 0.95, 0.9, 0.84, 0.76, 0.66, 0.55, 0.44, 0.33, 0.22, 0.12, 0.05)[i]
    d = np.abs(L.X)
    pulso = sum(np.exp(-((L.Y - (72 - ((i * 9.0 + j * 27.0) % 81))) / 5.0) ** 2) for j in range(3))  # luz que baja a tirones
    w = (9.0 + 2.6 * pulso) * abre
    u = np.mod((L.Y + d * 0.9 + i * 5.0) / 7.5, 1)
    borde = w + 5.6 * abre * np.clip(1 - np.abs(2 * u - 0.7) ** 1.7, 0, 1)
    largo = (L.Y >= 6) & (L.Y <= 63 - 56 * suave(0.6, 1.0, t))
    q = d / np.maximum(borde, 0.4)
    tono = np.interp(q, [0, 0.24, 0.28, 0.46, 0.50, 0.70, 0.74, 1.0], [0, 0, 1, 1, 2, 2.4, 3.4, 4.6])
    L.pon(largo & (d < borde), tono, K)
    L.pon(largo & (d < borde) & (d > w * 0.8) & (u < 0.13), 5, K)  # la rendija entre pluma y pluma
    r = np.random.RandomState(3)
    for j in range(6):  # plumas que se le sueltan a los lados
        f = (t * 1.5 + j / 6) % 1
        if 0.1 < t < 0.85:
            s = 1 if j % 2 else -1
            pluma(L, s * (13 + 15 * f), r.uniform(20, 60) - 12 * f, (0.5 if s > 0 else 2.6) + r.uniform(-0.8, 0.8) + 2 * f, 11 * (1 - 0.5 * f), 1.9 * (1 - 0.4 * f), (0, 1, 2, 3, 6))
    if 1 <= i <= 11:  # abajo revienta como sol
        g = (8, 13, 16, 16, 15, 14, 12, 10, 8, 6, 3)[i - 1]
        for j in range(11):
            a = j / 11 * 2 * np.pi + 0.2 + i * 0.05
            cristal(L, np.cos(a) * g * 0.7, 10 + np.sin(a) * g * 0.5, a, g * (1.0 if j % 2 else 0.6), max(1.2, g * 0.2), K, tonos=(0, 1, 3, 4), hombro=0.3)
        for r0, to in ((0.78, 3), (0.6, 1.4), (0.42, 0)):
            disco(L, 0, 10, g * r0, to, K, aplasta=0.8)
        L.quita(L.Y < 1)
    L.limpia(2)
    L.contorno(K)


@estampa("EstAlbaBocanada", n=32, amplia=4, nota="una pluma de luz que da vueltas y se apaga; suelta, centrada")
def _(L, i, t):
    y0 = L.n / 2
    a = 0.6 + 4.2 * t
    l = 21 * (1 - 0.55 * t ** 1.5) * (1 if t < 0.8 else 1 - (t - 0.8) * 3)
    w = 4.6 * (0.55 + 0.45 * abs(np.cos(2.2 * t * np.pi))) * (1 - 0.5 * t)
    e = 2.4 * suave(0.35, 1, t)
    pluma(L, -np.cos(a) * l * 0.5, y0 - np.sin(a) * l * 0.5, a, max(2, l), max(0.9, w), (0 + e, min(5, 1 + e), min(5, 2 + e), min(5, 3 + e), 5), 0.1)
    L.contorno(K)
