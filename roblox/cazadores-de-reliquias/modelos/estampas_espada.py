# Estampas de la espada: filo de acero con orilla de oro y brasa. La media luna limpia, el corte que cruza, la X que parte la pantalla,
# las hojas que brotan del piso, la luna que vuela y la espada gigante que cae y se clava.
import numpy as np
from estampas_base import *

K, A, G = "Espada", "Acero", "Cuero"
for _k, _v in {
    A: "FFFFFF E4EEF8 B2C6DE 7C92B8 53648E 343C64 161830",  # la hoja
    G: "F0C48A C8905A 9A663E 704432 50302C 351E22 1C0E14",  # el puño
}.items():
    ESCALAS[_k] = [C(x) for x in _v.split()]


def espada(L, x, y, a, k, brasa=0.0, hoja=False):
    """La espada del Guardián. (x, y) = su punta, `a` = hacia dónde apunta, k = tamaño (1 = 74 de largo). brasa 0..1: qué tan encendida.
    hoja: sólo la hoja (lo demás sigue bajo el piso)."""
    c, s = np.cos(a), np.sin(a)
    u, v = -((L.X - x) * c + (L.Y - y) * s) / k, (-(L.X - x) * s + (L.Y - y) * c) / k
    if 0.6 * s + 0.8 * c > 0:
        v = -v  # la luz viene de arriba a la izquierda: v < 0 es la cara clara
    e = max(0.55, 0.62 / k)
    largo = 200 if hoja else 47
    w = np.where(u < 13, 7.2 * np.clip(u / 13, 0, 1) ** 0.8, 7.2 - 0.6 * np.clip((u - 13) / 34, 0, 1))
    m = (u >= 0) & (u < largo) & (np.abs(v) < w)
    L.pon(m, 3.6, A)
    L.pon(m & (v < 0), 1.6, A)
    L.pon(m & (np.abs(v) > w - 1.6 * e), 0, A)
    L.pon(m & (v > w - 1.6 * e), 2 - 2 * brasa, A)
    L.pon(m & (np.abs(np.mod(u * 0.9 + v * 0.7, 23) - 9) < 1.0) & (v < 0), 0, A)  # el brillo que cruza la hoja
    canal = m & (np.abs(v) < 1.5 * e + 0.5) & (u > 9)
    L.pon(canal, 3.4 - 2.6 * brasa, K)
    L.pon(canal & (np.abs(v) < 0.8 * e), 2 - 2 * brasa, K)
    for q in np.arange(19, min(largo, 90), 9.5):
        r = np.abs(v) + np.abs(u - q)
        L.pon(m & (r < 3.6), 3, K)
        L.pon(m & (r < 2.2), 1 - brasa, K)
    if hoja:
        return
    # la guarda: un sol cuadrado con rayos y dos brazos
    for lado in (-1, 1):
        for q, l in ((0.62, 15.0), (-0.30, 11.5)):
            du, dv = u - 51, v
            p, z = -du * np.sin(q) + dv * lado * np.cos(q), du * np.cos(q) + dv * lado * np.sin(q)
            L.pon((p > 0) & (p < l) & (np.abs(z) < 2.3 * (1 - p / l) + 0.5), 2.2 if lado < 0 else 3.2, K)
        z = v * lado
        brazo = (z > 4) & (z < 17.5) & (np.abs(u - 51) < np.where(z > 13.2, 3.2, 2.0))
        L.pon(brazo, 3 if lado > 0 else 2.2, K)
        L.pon(brazo & (u < 51 - np.where(z > 13.2, 3.2, 2.0) + 1.3), 1, K)
    q = np.maximum(np.maximum(np.abs(u - 51), np.abs(v)), (np.abs(u - 51) + np.abs(v)) * 0.72)
    L.pon(q < 7.0, 3 + 0.8 * (v > 0), K)
    L.pon((q < 7.0) & (q > 5.4) & (v - (u - 51) < 0), 1, K)
    g = np.maximum(np.abs(u - 51), np.abs(v))
    L.pon(g < 3.6, 4, K)
    L.pon(g < 2.8, 1 - brasa, K)
    puno = (u > 57.5) & (u < 69) & (np.abs(v) < 2.5)
    L.pon(puno, 2.4 + 1.6 * (v > 0) + 1.4 * (np.mod(u, 3.6) < 1.1), G)
    q = np.abs(u - 71.5) + np.abs(v)
    L.pon(q < 5.4, 3, K)
    L.pon((q < 5.4) & (v < 0) & (u < 71.5), 1, K)


def esquirla(L, x, y, a, largo, ancho, tono=1.0, escala=K):
    """Un pedazo de hoja que vuela: rombo largo con su cara clara y su cara honda."""
    if largo < 1.2:
        cuadro(L, x, y, 1.2, tono, escala)
        return
    c, s = np.cos(a), np.sin(a)
    u, v = ((L.X - x) * c + (L.Y - y) * s) / largo, (-(L.X - x) * s + (L.Y - y) * c) / ancho
    if 0.6 * s - 0.8 * c > 0:
        v = -v
    m = np.abs(u) + np.abs(v) < 1
    L.pon(m, tono + 2, escala)
    L.pon(m & (v > 0), tono, escala)


@estampa("EstEspadaEstalla", amplia=2, nota="el golpe de la espada: un sol de hojas de luz que salen disparadas; centrado")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, K, puntas=8)
    k = (i - 2) / 13
    sale = 1 - (1 - np.clip((k + 0.16) / 0.34, 0, 1)) ** 2.4
    apaga = suave(0.42, 1.0, k)
    r = np.random.RandomState(8)
    if k < 0.62:  # el resplandor redondo del centro
        w = (1 - k / 0.62) ** 0.7
        for g, tono in ((19, 4), (15.5, 3), (11.5, 2), (7.5, 1), (4.5, 0)):
            disco(L, x0, y0, g * w * (0.6 + 0.4 * sale), tono, K)
    for j in range(14):
        larga = j % 2 == 0
        a = j / 14 * 2 * np.pi + 0.11 + r.uniform(-0.09, 0.09)
        l = (r.uniform(25, 31) if larga else r.uniform(13, 19))
        fuera = l * sale + 5 * k
        mide = l * (0.52 if larga else 0.42) * (1 - 0.85 * apaga)
        d = fuera - mide
        cae = 7 * k * k
        esquirla(L, x0 + np.cos(a) * d, y0 + np.sin(a) * d - cae, a + 0.7 * (k - 0.35) * r.uniform(-1, 1) * (k > 0.35), mide, (3.7 if larga else 2.7) * (1 - 0.6 * apaga), 0.3 + 2.2 * k)
    if k < 0.3:
        estrella(L, x0, y0, 30 * (1 - k), 3.4 * (1 - k / 0.3), 4, 0.0, 0, K)
    L.limpia(2)
    L.contorno(K)
    brasas(L, t, 7, 20, 31, K, x0, y0, cae=14)


@estampa("EstEspadaBrota", amplia=2, nota="tres hojas de espada que brotan del piso entre luz, brillan y se quiebran; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.05) / 0.17, 0, 1)) ** 2.2
    rompe = suave(0.62, 1.0, t)
    brasa = float(np.clip(1 - suave(0.2, 0.55, t), 0, 1))
    late = 0.5 + 0.5 * np.sin(i * 1.7)
    if t < 0.62:  # la luz que sube con ellas
        w = (1 - t / 0.62) ** 0.8
        for g, tono in ((1, 4), (0.74, 3), (0.46, 2)):
            alto = 50 * sube * g * (0.85 + 0.15 * late)
            L.pon((L.Y < alto * (1 - (np.abs(L.X) / (25 * g * w + 0.1)) ** 1.6)) & (np.mod(L.X * 1.3 + 3 * np.sin(L.Y * 0.2 + i), 5) > 1.0 + 2 * t), tono, K)
        L.limpia()
    espada(L, -15 - 2 * sube, 41 * sube + 1, np.radians(107), 0.62, brasa, True)
    espada(L, 16 + 2 * sube, 36 * sube + 1, np.radians(71), 0.56, brasa, True)
    espada(L, 0, 60 * sube + 1, np.pi / 2, 0.95, brasa, True)
    L.quita(L.Y < 0.6)
    L.limpia()
    L.contorno(K)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 20, 4, 26, 15, 18)
    pie = 25 * sube * (1 - suave(0.5, 1, t))  # la rendija de lumbre por donde salieron
    if pie > 2:
        o = (4.6 + 1.6 * np.sin(L.X * 0.9 + i * 2.1)) * np.sqrt(np.clip(1 - (L.X / pie) ** 2, 0, 1))
        L.pon((L.Y < o + 1.4) & (L.Y >= 0.6) & (np.abs(L.X) < pie), 4, K)
        L.pon((L.Y < o) & (L.Y >= 0.6), 2, K)
        L.pon((L.Y < o * 0.55) & (L.Y >= 0.6) & (np.abs(L.X) < pie * 0.8), 0, K)
    if i in (0, 1, 2):
        estrella(L, 0, 4, (26, 31, 24)[i], (5, 6, 3)[i], 4, 0.0, 0, K)
        L.quita(L.Y < 0.6)
    brasas(L, t, 11, 14, 30, K, 0, 6, cae=20)


@estampa("EstEspadaTajo", amplia=2, nota="el tajo limpio de la espada: filo blanco afuera, oro y brasa que se deshacen en rayas; barre por enfrente, visto por la espalda")
def _(L, i, t):
    def orilla(atras, t):
        return 0.62 + 0 * atras
    m = medialuna(L, t, orilla, grueso=0.56, come=0)
    d, s = m["d"], m["s"]
    # se corta en rayas que siguen al filo: más huecas hacia la cola y hacia adentro
    raya = ruido(d * 7.5 + 3, m["u"] * 2.2 + 5, 4)
    hueco = np.clip(1.25 - s * 1.5, 0, 1) * 0.72 + suave(0.45, 0.9, t) * 1.3 + (1 - d) * 0.16
    si = m["si"] & (raya > hueco - 0.12)
    calor = np.where(d > 0.86, 1.3, np.where(d > 0.6, 0.0, 1.2 + (0.6 - d) * 6.6)) + 1.7 * (1 - s) ** 1.4 + 1.5 * suave(0.4, 1, t)
    L.pon(si, np.clip(calor, 0, 5), K)
    # un segundo filo, delgado, por dentro
    q = (np.abs(d - 0.16) < 0.045) & m["si"] & (s > 0.25) & (t < 0.52)
    L.pon(q, 1 + 2 * (1 - s), K)
    L.limpia()
    L.contorno(K)
    if m["cabeza"] < 1 or i < 6:  # la punta brilla
        x, y = m["punta"](min(1, m["cabeza"]) * 0.99, 1.16)
        g = (8, 12, 14, 12, 8, 4)[min(i, 5)]
        estrella(L, x, y, g + 2, g * 0.24, 4, 0.0, 2, K)
        estrella(L, x, y, g, g * 0.16, 4, 0.0, 0, K)
    r = np.random.RandomState(3)
    for j in range(15):  # chispas que salen por donde va pasando
        q, nace = r.uniform(0.1, 0.95), r.uniform(0.0, 0.12)
        k = (t - 0.05 - q * 0.2 - nace) / r.uniform(0.3, 0.5)
        if 0 < k < 1:
            x, y = m["punta"](q, 1.18 + 0.42 * (1 - (1 - k) ** 2) * r.uniform(0.6, 1.3))
            esquirla(L, x + 3 * k, y - 5 * k * k, r.uniform(0, 3.1), 2.6 * (1 - k), 1.1, 0.6 + 2 * k)


@estampa("EstEspadaCorte", amplia=2, nota="un corte recto que aparece de golpe con su destello y se abre en dos; acostado: el juego lo gira; centrado")
def _(L, i, t):
    y0 = L.n * 0.5
    x, y = L.X, L.Y - y0
    if i == 0:
        L.pon((np.abs(y) < 1.6 * (1 - np.abs(x) / 31)) & (x < 14), 0, K)
        L.contorno(K, 3)
        return
    k = (i - 1) / 14
    largo = 31 * (1 - 0.25 * suave(0.45, 1, k))
    abre = 5.4 * suave(0.16, 0.8, k)  # las dos mitades se separan
    w = np.interp(k, [0, 0.08, 0.3, 0.7, 1], [5.6, 6.4, 3.8, 1.7, 0.2]) * np.clip(1 - (np.abs(x) / largo) ** 1.7, 0, None)
    come = ruido(x * 0.22 + 7, y * 0.3 + 2 + k * 3, 5) > suave(0.4, 1.05, k) * 0.95 - 0.03
    for lado in ((0,) if abre < 0.6 else (-1, 1)):
        q = np.abs(y - lado * abre * np.clip(1 - (np.abs(x) / largo) ** 2, 0, 1) + 0.03 * x * lado)
        for g, tono in ((1.0, 4), (0.76, 3), (0.54, 1), (0.34, 0)):
            L.pon((q < w * g) & (np.abs(x) < largo) & come, min(5, tono + 2.6 * suave(0.2, 0.9, k)), K)
    if k < 0.36:
        g = 1 - k / 0.36
        estrella(L, 0, y0, 17 * g, 3.4 * g, 4, np.pi / 4, 1, K)
        disco(L, 0, y0, 5.4 * g, 0, K)
    L.limpia()
    L.contorno(K)
    r = np.random.RandomState(6)
    for j in range(12):
        px, vy, nace = r.uniform(-24, 24), r.uniform(5, 15) * (1 if j % 2 else -1), r.uniform(0, 0.2)
        f = (k - nace) / 0.6
        if 0 < f < 1:
            esquirla(L, px * (1 + 0.2 * f), y0 + vy * (1 - (1 - f) ** 2), r.uniform(0, 3.1), 2.8 * (1 - f), 1.2, 0.6 + 2.2 * f)


@estampa("EstEspadaCruz", n=96, amplia=1, nota="los dos cortes en X que parten la pantalla: entra uno, lo cruza el otro, revientan y se quiebran en esquirlas; centrada")
def _(L, i, t):
    y0 = L.n * 0.5
    c = np.cos(np.radians(38)), np.sin(np.radians(38))

    def corte(signo, w, llega, tonos, larga=1.0):
        dx, dy = L.X, L.Y - y0
        u, v = dx * c[0] + dy * c[1] * signo, -dx * c[1] * signo + dy * c[0]
        p = np.clip(1 - (np.abs(u) / (57 * larga)) ** 1.8, 0, None)
        comba = v + 0.0016 * u * u * -signo  # apenas curvo: es el filo que pasó
        for g, tono in tonos:
            L.pon((np.abs(comba) < w * g * p) & (u * signo * (1 if signo > 0 else -1) < 57 * (2 * llega - 1)), tono, K)
    plenos = ((1.0, 4), (0.8, 3), (0.6, 2), (0.42, 1), (0.26, 0))
    if i == 0:
        corte(1, 4.2, 0.8, ((1, 1), (0.6, 0)))
        L.contorno(K, 3)
        return
    if i == 1:
        corte(1, 8.5, 1, plenos)
        corte(-1, 4.5, 0.85, ((1, 1), (0.6, 0)))
        L.contorno(K, 4)
        return
    k = (i - 2) / 13
    w = np.interp(k, [0, 0.12, 0.4, 0.75, 1], [11.5, 9.5, 6.4, 3.4, 1.2])
    enfria = 2.4 * suave(0.25, 0.95, k)
    corte(-1, w, 1, [(g, min(5, q + enfria)) for g, q in plenos])
    corte(1, w * 1.06, 1, [(g, min(5, q + enfria)) for g, q in plenos])
    if 0.2 < k < 0.95:  # por dentro se abre la rendija
        for q in (-1, 1):
            corte(q, w * 0.34 * suave(0.2, 0.6, k), 1, ((1, 6),), 0.86)
    if k < 0.5:
        g = (1 - k / 0.5) ** 0.8  # el cruce: un rombo al blanco
        for q, tono in ((19, 2), (15, 1), (11, 0)):
            L.pon(np.abs(L.X) + np.abs(L.Y - y0) * 1.15 < q * g, tono, K)
    L.limpia()
    rompe = suave(0.5, 1.0, k)
    L.contorno(K)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, y0, 9, 60, 15, 12)
    r = np.random.RandomState(4)
    for j in range(26):  # hojas de luz que salen volando
        a, l, nace = r.uniform(0, 2 * np.pi), r.uniform(20, 46), r.uniform(0, 0.12)
        f = (k - nace) / r.uniform(0.5, 0.8)
        if 0 < f < 1:
            d = l * (1 - (1 - f) ** 2.2)
            esquirla(L, np.cos(a) * d, y0 + np.sin(a) * d - 12 * f * f, a + f * 2, r.uniform(3.4, 6.4) * (1 - f) ** 0.6, 1.9 * (1 - 0.5 * f), 0.2 + 2.6 * f)


@estampa("EstEspadaGigante", n=96, amplia=1, nota="la espada gigante: cae, se clava hasta media hoja, enciende el piso y se quiebra en luz; abajo del cuadro es el piso")
def _(L, i, t):
    k = 1.62
    punta = (46, 2, -36)[i] if i < 3 else -36 + (2.2, -0.8, 0)[min(i - 3, 2)]
    brasa = float(np.interp(i, [0, 2, 7, 10, 12], [1, 1, 0.45, 0.6, 1]))
    if i < 3:  # la estela de la caída
        for x, w, l in ((0, 10, 60), (-14, 3, 44), (14, 3, 48), (-23, 2, 30), (23, 2, 34)):
            for g, tono in ((1, 4), (0.62, 2), (0.3, 0)):
                L.pon((np.abs(L.X - x) < w * g * np.clip((L.Y - punta) / 14, 0, 1)) & (L.Y > max(punta, 0)) & (L.Y < punta + 30 + l), tono, K)
    elif i < 10:  # el pilar de luz detrás: oscuro, para que la espada se lea encima
        w = (1 - (i - 3) / 7) ** 0.6
        for g, tono in ((36, 5), (30, 4), (22, 3.4)):
            borde = g * w * (1 + 0.10 * np.sin(L.Y * 0.30 + i * 2.2 + g)) * np.clip(1.04 - (L.Y / 95) ** 3, 0, 1)
            L.pon(np.abs(L.X) < borde, tono, K)
        for x in range(-30, 31, 6):  # rayas de luz que suben
            y = (i * 17 + x * 31) % 78
            L.pon((np.abs(L.X - x) < 0.9) & (np.abs(L.Y - y - 8) < 9) & (np.abs(L.X) < 30 * w), 2, K)
    fuego = 1 - (1 - np.clip((i - 1.5) / 4, 0, 1)) ** 2 if i >= 2 else 0
    baja = suave(0.6, 1.0, t)
    if fuego > 0:  # la lumbre del piso, detrás de la hoja
        h = np.full(L.X.shape, -1.0)
        for x, alto, ancho, s in ((-40, 15, 7, 0.4), (-30, 24, 8, 2.1), (-19, 30, 8, 4.4), (19, 31, 8, 1.2), (30, 23, 8, 3.6), (40, 14, 7, 5.1)):
            h = np.maximum(h, lengua(L, t * 3, x * (0.7 + 0.3 * fuego), 0.5, max(1, alto * fuego * (1 - baja)), ancho, s))
        tono_llama(L, h, K)
    antes = (L.tono.copy(), L.cual.copy())
    L.tono[:] = -1
    espada(L, 0, punta, -np.pi / 2, k, brasa)
    L.contorno(K)  # su propio filo oscuro: resalta sobre la lumbre
    si = L.tono >= 0
    L.tono[~si], L.cual[~si] = antes[0][~si], antes[1][~si]
    L.quita(L.Y < 1)
    L.limpia()
    if i in (5, 6, 7, 8):  # un brillo recorre la hoja
        y = 6 + (i - 5) * 11
        estrella(L, -7, y, 11, 2.2, 4, 0.0, 0, K)
    L.contorno(K)
    rompe = suave(0.76, 1.0, t)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 34, 5, 80, 28, 2)  # se la lleva la luz: casi no cae
    if i in (2, 3, 4):  # el golpe contra el piso
        g = (1.0, 0.8, 0.45)[i - 2]
        for q, alto, tono in ((47, 21, 3), (44, 15, 2), (38, 10, 0)):  # chato: la hoja se tiene que ver
            L.pon(L.Y < alto * g * np.clip(1 - np.abs(L.X) / (q * g), 0, 1) ** 1.7 + 1.5 * (np.abs(L.X) < q * g), tono, K)
    r = np.random.RandomState(12)
    for j in range(20):  # piedras y esquirlas que levanta
        a, v = r.uniform(0.3, 2.84), r.uniform(26, 50)
        f = (t - 0.13 - r.uniform(0, 0.05)) / r.uniform(0.35, 0.55)
        if 0 < f < 1:
            esquirla(L, np.cos(a) * v * f * 1.1, 2 + np.sin(a) * v * f * 1.6 - 52 * f * f, a + f * 4, r.uniform(2.6, 5.4) * (1 - 0.6 * f), 2.1, 0.4 + 2.6 * f)
    L.quita(L.Y < 1)


@estampa("EstEspadaProa", modo="ciclo", amplia=2, nota="la estocada vista por la espalda: una corona de hojas de luz que se abre alrededor del cuerpo; hueca en medio; centrada")
def _(L, i, t):
    y0 = L.n * 0.5
    x, y = L.X, L.Y - y0
    r, a = np.hypot(x, y), np.arctan2(y, x)
    for j in range(16):  # rayas que se escapan hacia afuera
        q = np.radians(-28 + 236 * (j + 0.5) / 16)
        f = (t * 2 + j * 0.381) % 1
        d0, l = 13 + 13 * f, 7 * np.sin(np.pi * f) + 1
        c, s = np.cos(q), np.sin(q)
        linea(L, (c * d0, y0 + s * d0), (c * (d0 + l), y0 + s * (d0 + l)), 0.7, 0.5, 2 + 2 * f, K)
    for j in range(11):  # las hojas: largas arriba, cortas a los lados
        q = np.radians(-18 + 216 * j / 10)
        alto = 0.55 + 0.45 * np.sin(np.clip(q, 0, np.pi))
        l = (17.5 if j % 2 == 0 else 12.5) * alto * (0.86 + 0.14 * np.sin(2 * np.pi * (t * 2 + j * 0.29)))
        cristal(L, np.cos(q) * 12.4, y0 + np.sin(q) * 12.4, q, l, 3.5 if j % 2 == 0 else 2.7, K, tonos=(0, 1, 3, 4), hombro=0.3)
    arco = (y > -8 - 2 * np.sin(x * 0.5 + 2 * np.pi * t))
    for r0, r1, tono in ((10.6, 14.8, 3), (11.2, 14.0, 1), (11.8, 13.4, 0)):
        L.pon((r > r0) & (r < r1) & arco, tono, K)
    L.contorno(K)


@estampa("EstEspadaBola", modo="ciclo", amplia=2, nota="la luna cortante: media luna de filo blanco, ladeada, con la brasa que se le va quedando atrás; centrada")
def _(L, i, t):
    q = np.radians(-34)
    dx, dy = L.X, L.Y - L.n * 0.5
    x, y = dx * np.cos(q) - dy * np.sin(q), dx * np.sin(q) + dy * np.cos(q)
    y = y - 7
    r1, r2 = np.hypot(x, y + 19), np.hypot(x / 1.02, y + 30)
    afuera = 28.5 - r1  # > 0 dentro del círculo grande
    adentro = r2 - 28.0
    ancho = np.clip(1 - (np.abs(x) / 28.5) ** 2.4, 0, 1)
    m = (afuera > 0) & (adentro > 0) & (np.abs(x) < 28)
    f = np.clip(afuera / np.maximum(afuera + adentro, 1e-3), 0, 1)  # 0 = filo, 1 = orilla de atrás
    raya = ruido(x * 0.42 + 8, y * 0.12 + 3 - 0 * t, 7)
    L.pon(m, np.clip(np.interp(f, [0, 0.16, 0.3, 0.55, 0.8, 1], [1, 0, 0, 1.4, 2.6, 3.6]), 0, 5), K)
    # jirones de brasa hacia atrás, en ciclo
    for j in range(11):
        px = -25 + j * 5
        base = -19 + np.sqrt(max(0, 28.0 ** 2 - px * px)) - 9.6 + (np.abs(px) / 25) ** 2 * 4
        largo = (13 - 0.017 * px * px) * (0.62 + 0.38 * np.sin(2 * np.pi * (t * (1 + j % 2) + j * 0.37)))
        w = 2.5
        v = (base + 2 - y) / max(largo, 1)
        cola = (v > 0) & (v < 1) & (np.abs(x - px) < w * (1 - v)) & ~m
        L.pon(cola, 2.6 + 2 * v, K)
    L.limpia()
    L.contorno(K)
    for s in (-1, 1):  # las dos puntas brillan
        a = np.arctan2(8.5, 27.0 * s)
        px, py = 27.0 * s, -10.5
        X, Y = px * np.cos(-q) - (py + 7) * np.sin(-q), px * np.sin(-q) + (py + 7) * np.cos(-q)
        g = 4.4 + 2.2 * np.sin(2 * np.pi * (t * 2 + (s > 0) * 0.5))
        estrella(L, X, Y + L.n * 0.5, g, 1.3, 4, 0.0, 0, K)
    g = np.random.RandomState(9)
    for j in range(9):  # esquirlas que se le caen
        k = (t + g.uniform()) % 1
        px = g.uniform(-20, 20)
        X, Y = px * np.cos(-q) - (-6 - 22 * k) * np.sin(-q), px * np.sin(-q) + (-6 - 22 * k) * np.cos(-q)
        esquirla(L, X, Y + L.n * 0.5, g.uniform(0, 3), 2.8 * (1 - k), 1.2, 0.8 + 2.4 * k)


@estampa("EstEspadaAura", modo="ciclo", n=48, amplia=2, nota="el filo que se enciende alrededor del cuerpo: puntas de luz de oro que suben; abajo del cuadro es el piso")
def _(L, i, t):
    puntas = [(-19, 21, 3.0, 0.1, 1), (-13.5, 32, 3.6, 0.6, 1), (-7, 41, 4.0, 0.3, 1), (0, 46, 4.4, 0.85, 1), (7, 42, 4.0, 0.5, 1), (13.5, 33, 3.6, 0.15, 1), (19, 22, 3.0, 0.75, 1)]
    for x, alto, w, f, _v in puntas:
        q = 0.80 + 0.20 * np.sin(2 * np.pi * (t * 2 + f))
        h = alto * q
        v = L.Y / h
        inclina = x * (1 + 0.10 * v)
        perfil = np.clip(1 - np.abs(v - 0.28) / np.where(v < 0.28, 0.42, 0.72), 0, 1) ** 0.8  # como hoja de espada: ancha abajo, filo arriba
        for g, tono in ((1.0, 4), (0.74, 3), (0.48, 2), (0.24, 0)):
            L.pon((v >= 0) & (v < 1) & (np.abs(L.X - inclina) < (w + 1.2) * perfil * g), tono, K)
    L.pon((L.Y < 3.4 + 1.2 * np.sin(L.X * 0.8 + 2 * np.pi * t)) & (np.abs(L.X) < 20), 2, K)
    L.pon((L.Y < 1.8) & (np.abs(L.X) < 18), 0, K)
    L.limpia()
    L.contorno(K)
    g = np.random.RandomState(2)
    for j in range(8):
        k = (t + g.uniform()) % 1
        esquirla(L, g.uniform(-20, 20), 6 + 38 * k, np.pi / 2 + 0.3, 2.8 * np.sin(k * np.pi), 1.1, 0.4 + 2 * k)


@estampa("EstEspadaOnda", n=128, amplia=1, nota="el filo que da la vuelta por el piso: dos medias lunas que se persiguen en un aro; visto desde arriba")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 19.0)
    ancho = min(ancho, fuera * 0.24)  # delgadas desde el principio: gordas se ven como otra cosa
    f = np.mod(a / (2 * np.pi) * 2 + t * 1.5, 1)  # 0 = la cola, 1 = la punta de cada media luna
    w = ancho * f ** 0.8 * np.clip((1 - f) * 14, 0, 1) ** 0.6 + 0.6 * (1 - t)
    d = (fuera - r) / np.maximum(w, 0.4)
    vivo = (d > 0) & (d < 1)
    raya = ruido(d * 6 + 2, f * 5, 3) > np.clip(0.95 - f * 1.5, 0, 1) * 0.7 + suave(0.5, 1.05, t) * 0.9 - 0.05
    tono = np.interp(d, [0, 0.10, 0.12, 0.34, 0.6, 1], [1.4, 1, 0, 0.6, 2.2, 3.6]) + 2.4 * suave(0.35, 1, t) + 1.4 * (1 - f)
    L.pon(vivo & raya, np.clip(tono, 0, 5), K)
    L.pon((np.abs(r - fuera - 2.2) < 0.8) & (np.mod(a * 9, 1) > 0.2 + 0.7 * t), min(5, 2 + 3 * t), K)
    L.limpia()
    L.contorno(K)
    if t < 0.6:
        for s in (0, 1):  # el brillo va en la punta de cada una
            q = (1 - 1.5 * t + s) * np.pi - 0.02
            g = 9 * (1 - t / 0.6) + 2
            estrella(L, np.cos(q) * (fuera - ancho * 0.25), L.n / 2 + np.sin(q) * (fuera - ancho * 0.25), g, g * 0.2, 4, 0.0, 0, K)


@estampa("EstEspadaSello", modo="fija", n=128, amplia=4, nota="el sello de la espada: ocho hojas en rueda, dos aros con símbolos y dos espadas cruzadas; visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, K)
    for j in range(8):  # hojas hacia afuera
        q = j / 8 * 2 * np.pi
        cristal(L, np.cos(q) * 47, L.n / 2 + np.sin(q) * 47, q, 16.5, 4.8, K, tonos=(0, 1, 3, 4), hombro=0.35)
        q = (j + 0.5) / 8 * 2 * np.pi
        cristal(L, np.cos(q) * 50, L.n / 2 + np.sin(q) * 50, q, 9, 3.0, K, tonos=(1, 2, 3, 4), hombro=0.35)
    L.contorno(K, 5)
    aro(49, 53.4, 4); aro(50.2, 52.2, 1)
    aro(33.6, 38.2, 4); aro(34.8, 37.0, 2)
    for j in range(8):
        q = (j + 0.5) / 8 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 43.6, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.2 + 3.5).astype(int), np.floor(u / 1.2 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(j * 3) % 8][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 3, K)
    for j in range(24):  # rayitos del aro de adentro
        q = j / 24 * 2 * np.pi
        linea(L, (np.cos(q) * 29, L.n / 2 + np.sin(q) * 29), (np.cos(q) * 32.6, L.n / 2 + np.sin(q) * 32.6), 0.8, 0.5, 3 if j % 3 else 2, K)
    for q in (np.radians(52), np.radians(128)):  # las dos espadas cruzadas
        espada(L, np.cos(q) * 27, L.n / 2 + np.sin(q) * 27 + 2, q, 0.74, 0.5)
    L.contorno(K)


@estampa("EstEspadaHuella", modo="fija", n=96, amplia=5, nota="el piso cortado: rendijas largas al rojo que se cruzan, con piedritas; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    r = np.random.RandomState(21)
    cortes = ((0.42, 45, 5.2, (0, 1)), (0.30, 34, 3.6, (-6, 17)), (0.55, 33, 3.4, (7, -17)), (2.45, 43, 4.4, (3, -1)), (2.62, 26, 2.6, (-17, -9)))
    for paso, (tono, g) in enumerate(((5, 1.5), (4, 1.12), (2, 0.82), (6, 0.5))):
        for a, l, w, (cx, cy) in cortes:
            dx, dy = L.X - cx, L.Y - y0 - cy
            u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
            muerde = 0.75 + 0.5 * ruido(u * 0.3 + 4, a * 7, 3)
            L.pon(np.abs(v) < w * g * muerde * np.clip(1 - (np.abs(u) / l) ** 1.6, 0, None), tono, K)
    for a, l, w, (cx, cy) in cortes[:3]:  # el corazón, al blanco
        dx, dy = L.X - cx, L.Y - y0 - cy
        u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        L.pon((np.abs(v) < 1.0) & (np.abs(u) < l * 0.42) & (np.mod(u, 9) > 2), 1, K)
    for j in range(26):
        q, d = r.uniform(0, 2 * np.pi), r.uniform(13, 42)
        x, y = np.cos(q) * d, y0 + np.sin(q) * d
        cuadro(L, x, y, r.choice((1.4, 2.4, 3.2)), r.choice((2, 3, 4, 5)), G)
    L.limpia(2)


@estampa("EstEspadaBocanada", n=32, amplia=4, nota="esquirlas de luz que se abren y se apagan; suelta, centrada")
def _(L, i, t):
    y0 = L.n / 2
    r = np.random.RandomState(14)
    if i <= 1:
        estrella(L, 0, y0, (9, 13)[i], (3, 3.4)[i], 4, 0.4, 0, K)
        L.contorno(K, 3)
        return
    for j in range(7):
        a = j / 7 * 2 * np.pi + r.uniform(-0.3, 0.3)
        d = r.uniform(7, 12.5) * (1 - (1 - t) ** 2)
        g = r.uniform(3.4, 5.4) * (1 - suave(0.35, 1.0, t)) + 0.6 * (t < 0.95)
        esquirla(L, np.cos(a) * d, y0 + np.sin(a) * d - 4 * t * t, a + r.uniform(-1.6, 1.6) * t, g, 1.9 * (1 - 0.5 * t) + 0.3, 0.2 + 3 * t)
    if t < 0.4:
        disco(L, 0, y0, 5 * (1 - t / 0.4), 1, K)
    L.contorno(K)
