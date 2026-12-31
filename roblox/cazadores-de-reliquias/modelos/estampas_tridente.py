# Estampas del Tridente del Abismo: el mar abierto con puntería. Espuma blanca de orilla lavanda y sombra azul marino, todo recto y en tres
# hilos paralelos (tres puntas, tres chorros). El coral va sólo en las chispas del juego: pintado aquí se veía un cuadrito naranja suelto.
import numpy as np
from estampas_base import *

T = "Tridente"


def espuma(L, x, y, r, sem=0, n=4, tono=0.5):
    """Un racimo de espuma: bolitas blancas pegadas, con su sombra lavanda por debajo."""
    if r < 0.8:
        return
    g = np.random.RandomState(700 + sem)
    for j in range(n):
        a, l, k = g.uniform(0, 2 * np.pi), g.uniform(0.35, 0.8) * r, g.uniform(0.5, 0.8)
        bola(L, x + np.cos(a) * l, y + np.sin(a) * l * 0.8, r * k, tono + 0.3, T, volumen=1.5)
    bola(L, x, y, r * 0.72, tono, T, volumen=1.2)


def gota(L, x, y, r, ang, cola=2.0):
    """Una gota recta que vuela hacia `ang`: cabeza cuadrada clara y su raya atrás."""
    if r < 0.6:
        return
    linea(L, (x, y), (x - np.cos(ang) * r * cola, y - np.sin(ang) * r * cola), r * 0.8, 0.3, 2, T)
    cuadro(L, x, y, max(1.0, r * 1.5), 0, T)


def chorro(L, a, b, w, cabeza=True, sem=0):
    """Un chorro recto de a a b: orilla lavanda, cuerpo blanco y un hilo de sombra abajo; en la punta, espuma."""
    linea(L, a, b, w * 0.5, w, 3, T)
    linea(L, a, b, w * 0.3, w * 0.66, 0, T)
    if cabeza:
        espuma(L, b[0], b[1], w * 1.5, sem, 3)


def franjas(d, cortes, tonos, fin):
    return np.select([d < c for c in cortes], tonos, fin).astype(float)


def gotas(L, t, sem, n, abre, x0, y0, cae=14, desde=0.06):
    """Gotitas cuadradas blancas que saltan y caen."""
    g = np.random.RandomState(sem)
    for j in range(n):
        a, v, nace = g.uniform(0, 2 * np.pi), g.uniform(0.5, 1.0), g.uniform(desde, desde + 0.3)
        k = (t - nace) / 0.55
        if 0 <= k < 1:
            f = 1 - (1 - k) ** 2
            x, y = x0 + np.cos(a) * abre * v * f, y0 + np.sin(a) * abre * v * f + 4 * k - cae * k * k
            cuadro(L, x, y, 2 if k < 0.55 else 1, 0 if k < 0.4 else 2, T)


@estampa("EstTridenteTajo", amplia=2, nota="tres hilos de agua finos y paralelos, uno por cada punta, que barren de izquierda a derecha y se juntan en las dos orillas; el de en medio va adelante. Sin cabeza de espuma: gigante (Rework) parecería un gusano")
def _(L, i, t):
    m = medialuna(L, t, lambda atras, t: 0.42, grueso=0.78, come=0)
    d, u = m["d"], m["u"]
    cola = -0.1 + 1.0 * suave(0.14, 1.12, t) ** 1.15
    for desde, hasta, antes in ((0.0, 0.2, 0.05), (0.4, 0.62, 0.0), (0.82, 1.0, 0.05)):  # de adentro hacia afuera
        b = (d - desde) / (hasta - desde)
        si = m["si"] & (b > 0) & (b < 1) & (u < m["cabeza"] - antes) & (u > cola + antes)
        si &= ruido(L.X * 0.17 + desde * 40, L.Y * 0.17 - t * 5, 4) > suave(0.55, 1.05, t) * 0.95 - 0.02
        tono = np.select([b < 0.3, b < 0.55], [3.0, 1.0], 0.0)
        L.pon(si, tono + 1.2 * suave(0.6, 1, t) * (tono > 0), T)
    L.limpia()
    L.contorno(T)
    r = np.random.RandomState(31)
    for j in range(12):  # gotas que se le escapan, hacia afuera y por delante
        nace, q = r.uniform(0.02, 0.5), r.uniform(0.1, 1.0)
        k = (t - nace) / 0.4
        if 0 <= k < 1 and q < m["cabeza"] + 0.08:
            x, y = m["punta"](q, 1.12 + 0.3 * (1 - (1 - k) ** 2))
            cuadro(L, x, y - 5 * k * k, 2 if k < 0.5 else 1, 0 if k < 0.5 else 2, T)


@estampa("EstTridentePunta", amplia=2, nota="los tres chorros: tres rayas blancas paralelas que salen de arriba del cuadro, bajan y revientan en espuma, la de en medio un poco más larga (el juego gira el dibujo hacia donde vuelan)")
def _(L, i, t):
    L.X, L.Y = L.n / 2 - L.Y, L.X + L.n / 2  # pintados de izquierda a derecha; en el cuadro van hacia ABAJO (el juego la gira con `cae`)
    y0 = L.n / 2
    sale = 1 - (1 - np.clip(t / 0.3, 0, 1)) ** 2.2
    cola = suave(0.3, 0.95, t)
    for j, dy in enumerate((9, 0, -9)):
        largo = 50 if j == 1 else 44
        x1 = -27 + largo * sale
        x0 = -27 + largo * cola * 0.96
        if x1 - x0 > 2:
            w = 3.0 * (1 - 0.5 * cola)
            linea(L, (x0, y0 + dy), (x1, y0 + dy), 0.6, w + 1.2, 3, T)
            linea(L, (x0 + 1, y0 + dy + 0.5), (x1, y0 + dy + 0.5), 0.3, w * 0.7, 0, T)
        if t > 0.16:  # la espuma donde revienta
            k = np.clip((t - 0.16) / 0.6, 0, 1)
            espuma(L, x1 + 1, y0 + dy, (4.6 if j == 1 else 3.8) * np.sin(np.pi * k ** 0.6) ** 0.8, 10 + j + i // 3, 4)
    if 0.2 < t < 0.5:  # la chispa de coral, sólo en la de en medio
        cuadro(L, -27 + 50 * sale, y0, 2, 0, T)
    L.limpia()
    L.contorno(T)
    gotas(L, t, 12, 9, 12, 20, y0, cae=8, desde=0.25)


@estampa("EstTridenteEstalla", amplia=2, nota="reventón de agua: un abanico de nueve chorros rectos que se abre hacia arriba y a los lados (los tres de en medio más largos), con espuma en las puntas y un racimo ancho de espuma en el centro; chispa de coral chica sólo al principio")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.42
    abre = 1 - (1 - np.clip((t + 0.04) / 0.3, 0, 1)) ** 3
    cae = suave(0.45, 1.0, t)
    n = 9
    for j in range(n):
        q = j / (n - 1)  # de izquierda a derecha
        a = np.radians(200 - 220 * q)  # abanico: un poco más abajo del horizonte a cada lado
        m = abs(q - 0.5) * 2
        l = (27, 27, 27, 21, 17)[abs(j - 4)] if abs(j - 4) < 2 else (22, 18, 15)[abs(j - 4) - 2]  # los tres de en medio, iguales, mandan
        de, ha = 4 + l * 0.9 * suave(0.35, 0.9, t), l * abre
        w = 2.8 * (1 - 0.7 * cae)
        if ha - de > 2:
            p0, p1 = (x0 + np.cos(a) * de, y0 + np.sin(a) * de), (x0 + np.cos(a) * ha, y0 + np.sin(a) * ha)
            linea(L, p0, p1, w + 1.2, w * 0.5 + 1.2, 3, T)
            linea(L, p0, p1, w * 0.7, w * 0.3, 0, T)
        espuma(L, x0 + np.cos(a) * ha, y0 + np.sin(a) * ha - 7 * cae * cae, (3.4 if j % 2 == 0 else 2.6) * abre * (1 - 0.85 * suave(0.55, 1, t)), j, 3)
    # el racimo del centro: ancho y bajo, se deshace
    k = abre * (1 - suave(0.3, 0.62, t))
    for j, dx in enumerate((-11, -5, 0, 6, 11)):
        espuma(L, x0 + dx * abre, y0 - 1 + (2 if j % 2 else 0), (5.2 if j == 2 else 4.2) * k, 30 + j, 4)
    L.limpia()
    L.contorno(T)
    if t < 0.3:  # la chispa de coral: chica y sólo al principio
        c = 1 - t / 0.3
        cuadro(L, x0, y0, 1 + 3 * c, 0, T)
    gotas(L, t, 15, 12, 30, x0, y0, cae=12)


@estampa("EstTridenteBrota", amplia=2, nota="géiser: tres chorros gordos de agua blanca que suben juntos de un pie ancho de espuma, el de en medio más alto; arriba revientan en racimos de espuma y gotas, y todo cae; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.05) / 0.22, 0, 1)) ** 3
    cae = suave(0.58, 1.0, t)
    for j, (dx, alto, w) in enumerate(((-8.5, 34, 4.6), (8.5, 30, 4.6), (0, 47, 5.6))):
        h = alto * sube * (1 - 0.25 * cae)
        base = h * cae * 0.9
        if h - base < 2:
            continue
        ww = w * (1 - 0.5 * cae)
        v = np.clip((L.Y - base) / max(h - base, 1e-3), 0, 1)
        ancho = ww * (1 + 0.7 * (1 - v) ** 2) + 0.7 * np.sin(L.Y * 0.45 - t * 20 + j)  # gordo abajo, parejo arriba: agua, no pico
        u = (L.X - dx) / np.maximum(ancho, 1e-3)
        tope = h - 7 * ruido(L.X * 0.45 + j * 7, t * 9, 5) - 3 * np.abs(u)  # la punta, rota y despareja
        si = (L.Y >= base) & (L.Y <= tope) & (np.abs(u) < 1)
        tono = franjas(u, (-0.62, 0.3), (2, 0), 2)
        tono = np.where((u > 0.62), 3, tono)
        tono = np.where((np.abs(u - 0.05) < 0.14) & (np.sin(L.Y * 0.5 - t * 26 + j) > 0.2), 1, tono)  # el agua corre hacia arriba
        L.pon(si, tono + 1.0 * cae, T)
        gp = np.random.RandomState(40 + j)
        for q in range(5):  # y arriba, agua suelta
            cuadro(L, dx + gp.uniform(-1, 1) * (ww + 1 + q), h - 1 + q * 2.4 * sube + 1.5 * np.sin(t * 20 + q), 3 - q * 0.45, 0 if q < 3 else 2, T)
    for j in range(5):  # el pie ancho de espuma
        x = (j - 2) * 7.0
        k = np.clip(t * 1.15 + 0.1 * (j % 2), 0, 1)
        espuma(L, x * (0.8 + 0.5 * k), 3.2 + 1.4 * (j % 2), 5.0 * np.sin(np.pi * k ** 0.55) ** 0.7, 40 + j)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(T)
    r = np.random.RandomState(8)
    for j in range(12):  # gotas que caen a los lados
        nace, vx, vy = r.uniform(0.14, 0.5), r.uniform(-1, 1) * 26, r.uniform(8, 20)
        k = (t - nace) / 0.5
        if 0 <= k < 1:
            x, y = vx * k, 42 * min(1, sube) + vy * k - 48 * k * k
            if y > 2:
                cuadro(L, x, y, 2 if k < 0.5 else 1, 0 if k < 0.5 else 2, T)


@estampa("EstTridenteOnda", n=128, amplia=1, nota="aro de espuma que corre por el piso: blanco, con orilla lavanda por dentro y rayitas rectas por fuera, como la estela de un barco vista desde arriba")
def _(L, i, t):
    r, a, k, Rr, W = aro_que_corre(L, i, 18.0)
    rizo = np.abs(np.sin(a * 9 + 0.5 * np.sin(a * 3))) ** 0.8
    fuera = Rr + W * (0.12 + 0.34 * rizo)
    dentro = Rr - W * 0.4
    si = (r < fuera) & (r > dentro)
    q = (r - dentro) / np.maximum(fuera - dentro, 1e-3)
    if t > 0.5:
        si &= ruido(L.X * 0.13, L.Y * 0.13, 6) > suave(0.5, 1.05, t) * 0.9
    tono = franjas(q, (0.16, 0.34), (4, 2), 0)
    tono = np.where((q > 0.34) & (np.sin(a * 36) > 0.86), 2, tono)
    L.pon(si, tono + 1.4 * suave(0.6, 1, t) * (q < 0.5), T)
    raya = (np.abs(np.sin(a * 13.5 + 0.4)) > 0.985) & (r > fuera + 1.5) & (r < fuera + 2 + 7 * np.sin(np.pi * min(1, t * 1.4)))  # salpicadura recta
    L.pon(raya, 1, T)
    L.limpia()
    L.contorno(T)


@estampa("EstTridenteAura", modo="ciclo", n=48, amplia=2, nota="detrás del cuerpo: tres hilos de agua blanca que suben paralelos, el de en medio más alto, con espuma al pie y burbujas")
def _(L, i, t):
    fase = 2 * np.pi * t
    for j, (dx, alto) in enumerate(((-11, 27), (11, 27), (0, 38))):
        h = alto + 2.2 * np.sin(fase + j * 2.1)
        v = np.clip(L.Y / h, 0, 1)
        ancho = 3.4 * (1 + 0.8 * (1 - v) ** 2) * (1 - 0.7 * v ** 4)
        u = (L.X - dx) / np.maximum(ancho, 1e-3)
        si = (L.Y > 0) & (L.Y < h) & (np.abs(u) < 1)
        tono = franjas(u, (-0.5, 0.4), (2, 0), 3)
        corre = (np.mod(L.Y * 0.09 - t * 2 + j * 0.37, 1) < 0.16) & (np.abs(u) < 0.5)  # pulsos que suben
        L.pon(si, np.where(corre, 2, tono), T)
        cuadro(L, dx, h + 2 + 1.5 * np.sin(fase * 2 + j), 2, 0, T)
    for j in range(7):  # la espuma del pie
        k = (t + j * 0.29) % 1
        espuma(L, (j - 3) * 5.4, 2.8 + 1.0 * np.sin(fase + j * 2.2), 2.8 + 1.0 * np.sin(np.pi * k), 60 + j, 3)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(T)
    g = np.random.RandomState(3)
    for j in range(7):  # burbujas que suben entre los hilos
        x, dd = g.uniform(-18, 18), g.uniform()
        k = (t + dd) % 1
        rr = 1.6 * np.sin(np.pi * k) ** 0.5 + 0.6
        d = np.hypot(L.X - x, L.Y - (8 + 34 * k))
        L.pon((d <= rr) & (d > rr - 1.1), 1, T)


@estampa("EstTridenteQueda", modo="ciclo", n=24, amplia=4, nota="una burbuja con su brillo que sube de un charquito, crece y revienta en gotitas")
def _(L, i, t):
    disco(L, 0, 1.2, 9, 3, T, aplasta=0.24)
    disco(L, -0.5, 1.5, 7, 1, T, aplasta=0.22)
    k = t / 0.78
    if k < 1:
        r = 2.4 + 3.8 * k ** 0.7
        y = 4.5 + r + 6 * k
        d = np.hypot(L.X, L.Y - y)
        L.pon(d <= r, 2, T)
        L.pon(d <= r - 1.1, 3, T)
        L.pon((d <= r - 1.1) & (L.X + (L.Y - y) > -r * 0.2), 4, T)
        cuadro(L, -r * 0.38, y + r * 0.4, max(1, r * 0.36), 0, T)
        L.quita(L.Y < 1)
        L.contorno(T)
    else:
        L.quita(L.Y < 1)
        L.contorno(T)
        q = (t - 0.78) / 0.22
        for j in range(7):
            a = j / 7 * 2 * np.pi + 0.3
            cuadro(L, np.cos(a) * (4 + 6 * q), 15.5 + np.sin(a) * (4 + 6 * q) - 3 * q * q, 2 if q < 0.5 else 1, 0 if q < 0.5 else 2, T)


@estampa("EstTridenteSello", modo="fija", n=128, amplia=4, nota="el sello del tridente: doce olas que dan la vuelta, una banda de espuma, y al centro una concha de abanico con tres puntas paralelas encima; visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, T)
    n = 12
    f = (a / (2 * np.pi) * n) % 1
    cresta = 55 + 6.6 * np.sin(np.pi * f ** 1.6) ** 0.6  # olas cargadas hacia un lado
    L.pon((r >= 54) & (r <= cresta), np.where(r > cresta - 1.8, 0, np.where(f > 0.6, 2, 3)), T)
    aro(52, 54.5, 1); aro(50.2, 52, 4)
    aro(38, 50.2, 5)
    for k, (r0, tono) in enumerate(((47, 2), (44, 3), (41, 2))):  # tres hilos paralelos que dan la vuelta, en tramos
        L.pon((np.abs(r - r0) < 0.85) & (np.mod(a / (2 * np.pi) * 9 + k * 0.33, 1) > 0.22), tono, T)
    aro(36.2, 38, 1); aro(34.8, 36.2, 3)
    L.pon(r < 34.8, 4, T)
    for j in range(9):  # burbujas
        q = j / 9 * 2 * np.pi + 0.2
        d = np.hypot(x - np.cos(q) * 29.5, y - np.sin(q) * 29.5)
        rr = 2.3 if j % 2 else 1.6
        L.pon((d <= rr) & (d > rr - 1.1), 1, T)
    # la concha: un abanico abierto hacia arriba, con sus costillas
    cy = -17.0
    rc, ac = np.hypot(x, y - cy), np.degrees(np.arctan2(y - cy, x))
    borde = 27 + 1.6 * np.abs(np.sin(np.radians(ac - 90) * 6.4))
    abanico = (rc < borde) & (ac > 24) & (ac < 156)
    L.pon(abanico, 1, T)
    L.pon(abanico & (np.abs(np.mod(ac - 24, 18.86) - 9.43) > 8.3) & (rc > 5), 3, T)  # siete costillas
    L.pon(abanico & (rc > borde - 2), 0, T)
    L.pon((np.abs(x) < 7.5) & (y - cy > -3.5) & (y - cy < 2.5), 2, T)  # la bisagra
    # las tres puntas, paralelas y juntas, sobre la concha
    for dx, h in ((-5, 9), (0, 13), (5, 9)):
        L.pon((np.abs(x - dx) < 1.7 - 1.2 * np.clip((y - 12 - h + 4) / 4, 0, 1)) & (y > 11) & (y < 12 + h), 0, T)
    L.contorno(T)


@estampa("EstTridenteHuella", modo="fija", n=96, amplia=5, nota="playa mojada: una mancha de agua lavanda con tres surcos paralelos y una orilla de espuma en ondas, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    orilla = 34 + 3.4 * np.sin(a * 3 + 0.5) + 2.4 * np.sin(a * 5 + 2) + 1.2 * np.sin(a * 7 + 1)
    L.pon(r < orilla, np.where(r < orilla * 0.55, 4, 3), T)
    for r0, corte in ((0.3, 0.35), (0.52, 0.42), (0.74, 0.4)):  # tres ondas, en tramos
        L.pon((np.abs(r - orilla * r0) < 1.0) & (ruido(a * 2.5 + r0 * 9, r0 * 5, 3) > corte), 2, T)
    rizo = np.abs(np.sin(a * 10 + 1.2 * np.sin(a * 2)))
    L.pon((r < orilla) & (r > orilla - 2.4 - 2.8 * rizo), 1, T)
    L.pon((r < orilla) & (r > orilla - 1.0 - 1.8 * rizo), 0, T)
    g = np.random.RandomState(14)
    for j in range(6):
        q, f = g.uniform(0, 2 * np.pi), g.uniform(0.3, 0.7)
        espuma(L, np.cos(q) * 35 * f, L.n / 2 + np.sin(q) * 35 * f, g.uniform(2.0, 3.0), j, 3)
    for j in range(9):  # charquitos alrededor
        q = j / 9 * 2 * np.pi + g.uniform(-0.2, 0.2)
        f, rr = g.uniform(41, 44), g.uniform(1.4, 2.8)
        disco(L, np.cos(q) * f, L.n / 2 + np.sin(q) * f, rr, 3, T)
        disco(L, np.cos(q) * f - 0.5, L.n / 2 + np.sin(q) * f + 0.5, rr * 0.5, 1, T)
    L.contorno(T, 5)


@estampa("EstTridenteBocanada", n=32, amplia=4, nota="una salpicadura de espuma blanca: racimos que se abren, se achican y sueltan gotitas")
def _(L, i, t):
    y0 = L.n * 0.48
    k = 1 - (1 - min(1, t * 1.1)) ** 2
    g = np.random.RandomState(33)
    for j in range(5):
        a = j / 5 * 2 * np.pi + g.uniform(-0.3, 0.3)
        d = 1.5 + 8 * k * g.uniform(0.7, 1.1)
        espuma(L, np.cos(a) * d, y0 + np.sin(a) * d * 0.85 - 3 * t * t, 5.2 * (1 - t) ** 0.8 * (0.5 + 0.5 * min(1, t * 6)), 90 + j, 3)
    if t < 0.4:
        espuma(L, 0, y0, 5.5 * (1 - t / 0.4) + 2, 99, 4)
    L.limpia()
    L.contorno(T)
    gotas(L, t, 6, 6, 13, 0, y0, cae=7, desde=0.05)


@estampa("EstTridenteEstela", n=32, amplia=4, nota="un copo de espuma que se achica: la cola de lo que vuela")
def _(L, i, t):
    y0, q = L.n / 2, (1 - t) ** 0.75
    bola(L, 0, y0, 8.0 * q, 0.6 + 1.6 * t, T, volumen=1.5)
    if t < 0.5:
        cuadro(L, -2.4 * q, y0 + 2.6 * q, 2.4 * q, 0, T)
    L.contorno(T, 5 if t < 0.8 else 6)


def _delfin(L, px, py, th, k=1.0):
    """Un delfín de espuma de perfil, con el hocico hacia `th`; (px, py) = su centro. Gordito, de frente redonda y hocico corto."""
    c, s = np.cos(th), np.sin(th)
    u = ((L.X - px) * c + (L.Y - py) * s) / k
    v = (-(L.X - px) * s + (L.Y - py) * c) / k
    q = np.clip((u + 20) / 37, 0, 1)
    gordo = 8.6 * np.sin(np.pi * q ** 0.66) ** 0.55 * (0.3 + 0.7 * q ** 0.5)
    w = v + 5.5 * (2 * q - 1) ** 2 - 2.5  # el lomo arqueado, como al brincar
    cuerpo = (u > -20) & (u < 17) & (np.abs(w) < gordo)
    frente = np.hypot((u - 12.5) / 1.15, w - 0.6) < 6.6  # la frente redonda
    hocico = (u >= 15) & (u < 23.5) & (np.abs(w + 2.6) < 2.1 - 0.1 * (u - 15))
    aleta = (u > -9) & (u < 2.5) & (w > 0) & (w < gordo + 8.5 * np.clip((u + 9) / 9, 0, 1) ** 1.6 * np.clip((2.5 - u) / 2.5, 0, 1) ** 0.5)  # hacia atrás
    pecho = (u > 2) & (u < 11) & (w < 0) & (w > -gordo - 6.5 * np.clip((11 - u) / 5, 0, 1) * np.clip((u - 2) / 4, 0, 1))
    du = -20 - u
    cola = (du >= 0) & (du < 8.5) & (np.abs(w) < 2.2 + 1.1 * du) & ((np.abs(w) > 0.75 * (du - 3.5)) | (du < 3.5))
    todo = cuerpo | frente | hocico | aleta | pecho | cola
    tono = np.where(w < -gordo * 0.3, 2, 0).astype(float)
    tono = np.where(w < -gordo * 0.68, 3, tono)
    tono = np.where((w > gordo * 0.5) & cuerpo, 1, tono)
    tono = np.where(aleta & ~cuerpo, 1, tono)
    tono = np.where((pecho | cola) & ~cuerpo, 2, tono)
    tono = np.where(hocico & ~frente, 1, tono)
    L.pon(todo, tono, T)
    L.pon((np.abs(u - 13) < 1.2) & (np.abs(w - 0.6) < 1.2), 5, T)  # el ojo
    L.pon((u > 15) & (u < 21) & (np.abs(w + 2.6) < 0.6), 3, T)  # la boca


@estampa("EstTridenteDelfin", n=96, amplia=1, nota="un delfín de espuma, de perfil: salta del agua a la izquierda, cruza en arco hacia la derecha y se zambulle; deja espuma donde sale y donde entra; abajo del cuadro es el agua")
def _(L, i, t):
    g = np.clip((t - 0.04) / 0.86, 0, 1)

    def va(q):
        return -30 + 60 * q, 2 + 58 * 4 * q * (1 - q)

    x, y = va(g)
    x2, y2 = va(g + 0.02)
    th = np.arctan2(y2 - y, x2 - x)
    if 0 < t < 0.97:
        _delfin(L, x, y, th, 1.12)
    L.quita(L.Y < 2)
    # la espuma: donde sale y donde entra
    sale = np.sin(np.pi * np.clip(t / 0.5, 0, 1)) ** 0.7
    entra = np.sin(np.pi * np.clip((t - 0.56) / 0.44, 0, 1)) ** 0.7
    for j in range(4):
        espuma(L, -38 + j * 5.5, 3 + (j % 2) * 2 + 4 * sale * (j % 3 == 1), 4.6 * sale, 20 + j, 4)
        espuma(L, 24 + j * 5.5, 3 + (j % 2) * 2 + 5 * entra * (j % 3 == 1), 5.2 * entra, 30 + j, 4)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(T)
    r = np.random.RandomState(5)
    for j in range(12):  # gotas que le escurren
        nace, lado = r.uniform(0.05, 0.75), r.uniform(-1, 1)
        k = (t - nace) / 0.3
        if 0 <= k < 1:
            gx, gy = va(np.clip((nace - 0.04) / 0.86, 0, 1))
            yy = gy - 4 + 6 * k - 30 * k * k
            if yy > 2:
                cuadro(L, gx + lado * 9 - 8 * k, yy, 2 if k < 0.5 else 1, 0 if k < 0.5 else 2, T)


@estampa("EstTridenteGalope", amplia=2, nota="la polvareda de espuma de un casco: revienta ancha contra el piso, salta en tres chisguetes y gotas, y se deshace; abajo del cuadro es el piso")
def _(L, i, t):
    k = np.clip(t * 1.1, 0, 1)
    abre = 1 - (1 - k) ** 2.4
    for j, dx in enumerate((-15, 0, 15)):  # tres chisguetes rectos
        h = (26, 40, 26)[j] * abre
        de = h * suave(0.4, 0.92, t)
        x0, x1 = dx * (0.5 + 0.5 * abre), dx * (0.5 + 0.9 * abre)
        if h - de > 2:
            linea(L, (x0 + (x1 - x0) * de / h, 4 + de), (x1, 4 + h), 4.6, 0.8, 3, T)
            linea(L, (x0 + (x1 - x0) * de / h, 4 + de), (x1, 4 + h - 2), 2.8, 0.3, 0, T)
    for j in range(7):
        dx = (j - 3) * 8.6 * (0.35 + 0.75 * abre)
        alto = (9, 5, 12, 7, 12, 5, 9)[j] * np.sin(np.pi * k ** 0.6) * (1 - 0.3 * k)
        espuma(L, dx, 3.5 + alto * 0.5, (7.4 if j % 2 == 0 else 5.8) * np.sin(np.pi * k ** 0.5) ** 0.8, 80 + j, 4)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(T)
    gotas(L, t, 23, 10, 28, 0, 10, cae=16)
    L.quita(L.Y < 1)
