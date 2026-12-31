# Estampas de la marea: agua viva. Todo se levanta, se riza y revienta en espuma: olas, gotas, rizos y espuma en racimos (ni un pico).
import numpy as np
from estampas_base import *

E = "Marea"


def espuma(L, x, y, r, sem=0, n=4):
    """Un racimo de espuma: varias bolitas blancas pegadas, con su sombra turquesa por debajo."""
    if r < 0.8:
        return
    g = np.random.RandomState(300 + sem)
    for j in range(n):
        a, l, k = g.uniform(0, 2 * np.pi), g.uniform(0.35, 0.8) * r, g.uniform(0.5, 0.8)
        bola(L, x + np.cos(a) * l, y + np.sin(a) * l * 0.8, r * k, 0.9, E, volumen=1.5)
    bola(L, x, y, r * 0.72, 0.5, E, volumen=1.3)


def gota(L, x, y, r, ang, cola=2.2, tono=2.4):
    """Una gota que vuela hacia `ang`: cabeza redonda y cola que se afila hacia atrás."""
    if r < 0.6:
        return
    linea(L, (x, y), (x - np.cos(ang) * r * cola, y - np.sin(ang) * r * cola), r * 0.85, 0.3, 3.4, E)
    bola(L, x, y, r, tono, E, volumen=1.8)
    if r > 1.6:
        cuadro(L, x - r * 0.3, y + r * 0.35, max(1.0, r * 0.4), 0, E)


def burbuja(L, x, y, r, tono=1):
    """Una burbuja: aro claro, hueca, con su brillo."""
    if r < 0.9:
        return
    d = np.hypot(L.X - x, L.Y - y)
    L.pon((d <= r) & (d > r - 1.15), tono, E)
    if r > 2.4:
        cuadro(L, x - r * 0.38, y + r * 0.38, 1.0, 0, E)


def franjas(d, cortes, tonos, fin):
    """Tonos en franjas: d < cortes[j] -> tonos[j]; si no, fin."""
    return np.select([d < c for c in cortes], tonos, fin).astype(float)


@estampa("EstMareaTajo", amplia=2, nota="media luna de agua: lomo azul hondo por dentro, turquesa y una orilla de espuma en racimos por fuera; suelta gotas")
def _(L, i, t):
    def orilla(atras, t):
        return 0.25 + 0.75 * np.abs(np.sin(atras * 16 - t * 5)) ** 0.6  # los racimos de la orilla
    m = medialuna(L, t, orilla, grueso=0.58, come=5)
    d, s, u = m["d"], m["s"], m["u"]
    tono = franjas(d, (0.12, 0.36, 0.58, 0.74, 0.87), (5, 4, 3, 2, 1), 0)
    veta = (np.sin(u * 46 + d * 5 - t * 9) > 0.72) & (d > 0.14) & (d < 0.58)  # vetas claras que corren con el agua
    tono = np.where(veta, tono - 1, tono) + 1.6 * suave(0.55, 1, t)
    L.pon(m["si"], np.clip(tono, 0, 5), E)
    if 1 <= i <= 5:  # el rizo que va por delante
        x, y = m["punta"](m["cabeza"], 0.97)
        g = (6.5, 7.5, 7, 5.5, 4)[i - 1]
        bola(L, x, y, g, 3.0, E, volumen=1.7)
        espuma(L, x + 1, y + g * 0.55, g * 0.5, 3 + i)
    L.limpia()
    L.contorno(E)
    r = np.random.RandomState(31)
    for j in range(13):  # gotas que se le escapan hacia afuera
        nace, q = r.uniform(0.04, 0.5), r.uniform(0.1, 0.95)
        k = (t - nace) / 0.42
        if 0 <= k < 1 and q < m["cabeza"] + 0.05:
            f = 1.12 + 0.34 * (1 - (1 - k) ** 2)
            x, y = m["punta"](q, f)
            a = np.radians(204 - 228 * q)
            gota(L, x, y - 6 * k * k, 2.6 * (1 - k) ** 0.6, a - 0.6 * k, 1.6)


TALLOS = None


def _tallos():
    global TALLOS
    if TALLOS is None:
        g = np.random.RandomState(6)
        TALLOS = [(j / 9 * 2 * np.pi + g.uniform(-0.2, 0.2), (28, 19, 24.5)[j % 3] + g.uniform(-2, 1.5), g.uniform(4.6, 6.2)) for j in range(9)]
    return TALLOS


@estampa("EstMareaEstalla", amplia=2, nota="salpicadura: una corona de lenguas de agua desiguales con su gota en la punta; las gotas se sueltan, caen y queda la espuma")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, E, puntas=8)
    abre = 1 - (1 - np.clip((t - 0.04) / 0.24, 0, 1)) ** 3
    cae = suave(0.42, 1.0, t)
    for j, (a, l, w) in enumerate(_tallos()):  # las lenguas: se van soltando desde el pie
        ll, de = l * abre, 4 + l * 0.95 * suave(0.45, 0.9, t)
        if ll - de > 2:
            pico(L, x0, y0, a, de, ll, w * 1.25, 4, E, onda=1.6, sem=j)
            pico(L, x0, y0, a, de, ll * 0.96, w * 0.85, 3, E, onda=1.6, sem=j)
            pico(L, x0 - 0.8, y0 + 0.8, a, de + 1, ll * 0.9, w * 0.4, 2, E, onda=1.6, sem=j)
    aro = 12.5 * abre + 5 * cae  # el cuenco de en medio, que se abre en aro y se deshace
    d = np.hypot(L.X - x0, L.Y - y0)
    hueco = aro * suave(0.3, 0.8, t) * 0.86
    si = (d < aro) & (d >= hueco) & (ruido(L.X * 0.2, L.Y * 0.2, 9) > suave(0.66, 1.0, t) * 1.05 - 0.03)
    L.pon(si, franjas((d - hueco) / max(aro - hueco, 1e-3), (0.25, 0.55, 0.85), (4, 3, 2), 3), E)
    if t < 0.4:
        c = 1 - t / 0.4
        disco(L, x0, y0, 3 + 8 * c, 1, E)
        disco(L, x0, y0, 2 + 6 * c, 0, E)
    for j in range(7):  # racimos de espuma en la orilla del cuenco
        a = (j + 0.5) / 7 * 2 * np.pi + 0.3
        rr = (aro + 0.5) * (1 + 0.3 * cae)
        espuma(L, x0 + np.cos(a) * rr, y0 + np.sin(a) * rr - 4 * cae * cae, (3.9 if j % 2 else 3.1) * abre * (1 - 0.8 * suave(0.6, 1, t)), j)
    for j, (a, l, w) in enumerate(_tallos()):  # la gota de cada punta: se suelta y cae
        f = l * abre * (1 + 0.2 * cae)
        g = (w * 0.95) * (0.5 + 0.5 * abre) * (1 - 0.8 * suave(0.6, 1, t))
        x, y = x0 + np.cos(a) * f, y0 + np.sin(a) * f - 10 * cae * cae
        if g > 0.8:
            disco(L, x, y, g + 0.6, 4, E)
            bola(L, x, y, g, 2.9, E, volumen=1.7)
            cuadro(L, x - g * 0.35, y + g * 0.35, max(1.0, g * 0.42), 0, E)
    L.limpia()
    L.contorno(E)
    brasas(L, t, 15, 16, 31, E, x0, y0, cae=12)


@estampa("EstMareaBrota", amplia=2, nota="chorro: sube de golpe, arriba se abre en fuente (seis arcos que caen hacia los lados) y se deshace en gotas; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.05) / 0.2, 0, 1)) ** 3
    cae = suave(0.6, 1.0, t)
    alto = 45 * sube - 8 * cae
    flaco = (1 - cae) ** 0.7
    # la fuente de arriba: arcos que salen de la copa y caen (primero los de atrás)
    abre = np.clip((sube - 0.4) / 0.6, 0, 1) * np.clip(t / 0.3, 0, 1)
    for j, (vx, vy, w) in enumerate(((-0.55, 1.0, 2.6), (0.55, 1.0, 2.6), (-1.0, 0.8, 3.1), (1.0, 0.8, 3.1), (-0.28, 1.25, 2.4), (0.3, 1.25, 2.4))):
        s1, s0 = abre * (0.55 + 0.45 * suave(0.2, 0.6, t)), 0.95 * suave(0.55, 0.95, t)
        if s1 - s0 < 0.05:
            continue
        ss = np.linspace(s0, s1, 9)
        px, py = vx * 26 * ss, alto - 2 + vy * 22 * ss - 44 * ss * ss
        for q in range(8):
            g = w * (1 - 0.35 * ss[q])
            linea(L, (px[q], py[q]), (px[q + 1], py[q + 1]), g + 0.9, g + 0.9, 4, E)
        for q in range(8):
            g = w * (1 - 0.35 * ss[q])
            linea(L, (px[q], py[q]), (px[q + 1], py[q + 1]), g, g, 3 if j < 4 else 2, E)
            linea(L, (px[q] - 0.6, py[q] + 0.8), (px[q + 1] - 0.6, py[q + 1] + 0.8), g * 0.4, g * 0.4, 2 if j < 4 else 1, E)
        bola(L, px[-1], py[-1], w * 1.35, 2.8, E, volumen=1.7)  # la gota gorda con que acaba
    v = np.clip(L.Y / max(alto, 1e-3), 0, 1)
    ancho = (5.2 + 6 * (1 - v) ** 2.2 + 1.5 * v ** 3) * flaco + 0.9 * np.sin(L.Y * 0.42 - t * 20)  # gordo en el pie
    cx = 1.3 * np.sin(L.Y * 0.2 + t * 12) * v
    u = (L.X - cx) / np.maximum(ancho, 1e-3)
    si = (L.Y <= alto) & (L.Y >= 0) & (np.abs(u) < 1) & (flaco > 0.12)
    tono = franjas(u, (-0.74, -0.36, 0.0, 0.5), (4, 3, 2, 3), 4)
    tono = np.where((np.abs(u + 0.16) < 0.1) & (np.sin(L.Y * 0.5 - t * 26) > -0.3), 0, tono)  # el hilo blanco que sube
    tono = np.where((u > 0.5) & (np.sin(L.Y * 0.36 - t * 22 + 2) > 0.5), 5, tono)
    if i == 0:
        tono = np.minimum(tono, 1)
    L.pon(si, tono + 1.2 * cae, E)
    if sube > 0.5 and cae < 0.8:  # la copa de espuma
        espuma(L, 0, alto + 1, 6.4 * abre * (1 - cae), 20, 5)
    for j in range(5):  # la espuma del pie
        x = (j - 2) * 6.2
        k = np.clip(t * 1.15 + 0.1 * (j % 2), 0, 1)
        espuma(L, x * (0.75 + 0.5 * k), 3.2 + 1.5 * (j % 2), 4.4 * np.sin(np.pi * k ** 0.55) ** 0.7, 40 + j)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    r = np.random.RandomState(8)
    for j in range(10):  # gotas sueltas
        nace, vx, vy = r.uniform(0.14, 0.5), r.uniform(-1, 1) * 26, r.uniform(8, 20)
        k = (t - nace) / 0.5
        if 0 <= k < 1:
            x, y = vx * k, 45 * min(1, sube) - 4 + vy * k - 46 * k * k
            if y > 2:
                gota(L, x, y, 2.2 * (1 - k * 0.6), np.arctan2(vy - 92 * k, vx), 1.5)


@estampa("EstMareaAura", modo="ciclo", n=48, amplia=2, nota="domo de agua que respira detrás del cuerpo: orilla brillante que ondula, olas que le dan la vuelta por dentro, espuma al pie y burbujas")
def _(L, i, t):
    fase = 2 * np.pi * t
    x0, y0 = 0.0, 17.0
    a = np.arctan2(L.Y - y0, L.X - x0)
    d = np.hypot(L.X - x0, (L.Y - y0) * 0.94)
    R = 21.0 * (1 + 0.035 * np.sin(fase)) + 1.3 * np.sin(a * 6 + fase * 2) + 0.8 * np.sin(a * 4 - fase)
    q = d / R
    tono = franjas(q, (0.5, 0.74, 0.9), (5, 4, 3), 1)
    tono = np.where((q > 0.9) & (a < 0.3) & (a > -2.6), 2, tono)  # la orilla, menos encendida por abajo y a la derecha
    for k, (r0, amp) in enumerate(((0.62, 0.05), (0.36, 0.05))):  # olas que dan la vuelta por dentro
        ola = np.abs(q - r0 - amp * np.sin(a * 5 + fase * (1 if k else -1) + k * 2)) < 0.045
        tono = np.where(ola & (np.sin(a * 2.5 - fase + k * 1.4) > -0.2), 2 + k, tono)
    L.pon(q < 1, tono, E)
    L.pon((q < 0.84) & (q > 0.72) & (a > 1.75) & (a < 2.75), 0, E)  # el brillo
    cuadro(L, x0 - 15.5, y0 + 5.5, 2, 0, E)
    for j in range(7):  # la espuma del pie, que hierve
        k = (t + j * 0.29) % 1
        espuma(L, (j - 3) * 6.2, 3 + 1.2 * np.sin(fase + j * 2.2), 3.4 + 1.2 * np.sin(np.pi * k), 60 + j, 3)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    g = np.random.RandomState(3)
    for j in range(9):  # burbujas que suben por dentro y por fuera
        x, dd, r = g.uniform(-21, 21), g.uniform(), g.uniform(1.6, 3.0)
        k = (t + dd) % 1
        burbuja(L, x + 2 * np.sin(k * 7 + j), 8 + 38 * k, r * np.sin(np.pi * k) ** 0.5)


@estampa("EstMareaQueda", modo="ciclo", n=24, amplia=4, nota="un charquito del que sube una burbuja, crece y revienta")
def _(L, i, t):
    disco(L, 0, 1.2, 10, 4, E, aplasta=0.24)
    disco(L, -0.5, 1.5, 8, 3, E, aplasta=0.22)
    disco(L, -2, 1.7, 4, 1, E, aplasta=0.2)
    k = t / 0.8
    if k < 1:
        r = 2.6 + 4.4 * k ** 0.7
        y = 4.5 + r + 6 * k
        x = 0.9 * np.sin(k * 9)
        disco(L, x, y, r, 3, E, aplasta=1 + 0.08 * np.sin(k * 20))
        disco(L, x, y, r - 1.1, 2, E)
        disco(L, x + r * 0.2, y - r * 0.2, r * 0.62, 3, E)
        d = np.hypot(L.X - x, L.Y - y)
        L.pon((d < r) & (d > r - 1.2) & (L.X - x < 0) & (L.Y - y > -r * 0.3), 1, E)
        cuadro(L, x - r * 0.4, y + r * 0.42, max(1, r * 0.34), 0, E)
        L.quita(L.Y < 1)
        L.contorno(E)
    else:
        L.quita(L.Y < 1)
        L.contorno(E)
        q = (t - 0.8) / 0.2
        for j in range(7):  # revienta: gotitas hacia todos lados
            a = j / 7 * 2 * np.pi + 0.3
            cuadro(L, np.cos(a) * (5 + 6 * q), 17.5 + np.sin(a) * (5 + 6 * q) - 3 * q * q, 2 if q < 0.5 else 1, 0 if q < 0.5 else 1, E)


@estampa("EstMareaBola", modo="ciclo", n=48, amplia=2, nota="la gota viva: una gota gorda de agua que tiembla, con la cabeza por delante (abajo del cuadro), su cola que culebrea y gotas que deja")
def _(L, i, t):
    fase = 2 * np.pi * t
    x0, y0 = 0.0, 16.0
    for j in range(4):  # gotas que va dejando
        k = (t * 2 + j * 0.25) % 1
        gota(L, (-12, 11, -7, 8)[j] * (0.6 + 0.4 * k), y0 + 14 + 17 * k, 3.0 * (1 - k) ** 0.5, -np.pi / 2, 1.3)
    s = np.clip((L.Y - y0) / 30, 0, 1)  # 0 en la cabeza, 1 en la punta de la cola
    cx = x0 + 3.4 * np.sin(s * 5 - fase * 2) * s
    a = np.arctan2(L.Y - y0, L.X - cx)
    R = 13.2 * (1 + 0.07 * np.sin(3 * a + fase) + 0.045 * np.sin(5 * a - fase * 2))  # tiembla
    ancho = np.where(L.Y > y0, R * (1 - s) ** 0.8 * (1 + 0.1 * np.sin(s * 9 - fase * 2)), R)
    q = np.where(L.Y > y0, np.abs(L.X - cx) / np.maximum(ancho, 1e-3), np.hypot(L.X - cx, L.Y - y0) / R)
    si = (q < 1) & (L.Y < y0 + 30)
    luz = -(L.X - cx) / np.maximum(ancho, 1) * 0.6 + np.clip((L.Y - y0) / 13, -1, 1) * 0.5 + np.sqrt(np.clip(1 - q * q, 0, 1)) * 0.6
    L.pon(si, np.clip(3.9 - luz * 1.7, 2, 5), E)
    L.pon(si & (q > 0.82), 4.6, E)
    L.pon(si & (q > 0.84) & (L.Y < y0 - 5), 1, E)  # la espuma que empuja por delante
    for j in range(3):
        b = -np.pi / 2 + (j - 1) * 0.6
        espuma(L, x0 + np.cos(b) * 12.6, y0 + np.sin(b) * 12.6, 2.5 + 0.5 * np.sin(fase * 2 + j * 2), 80 + j, 3)
    L.pon(si & (np.abs(q - 0.5) < 0.09) & (L.X < cx) & (L.Y > y0 + 6) & (np.sin(L.Y * 0.6 - fase * 3) > -0.2), 1, E)  # el hilo de luz de la cola
    disco(L, x0 - 5, y0 + 4.6, 3.0, 0, E)  # el brillo
    cuadro(L, x0 - 0.6, y0 + 8, 1.6, 0, E)
    burbuja(L, x0 + 4.4, y0 - 2.5, 2.6, 2)
    L.limpia()
    L.contorno(E)


@estampa("EstMareaOnda", n=128, amplia=1, nota="aro de espuma que corre por el piso: turquesa por dentro, racimos blancos por fuera; visto desde arriba")
def _(L, i, t):
    r, a, k, R, W = aro_que_corre(L, i, 22.0)
    rizo = np.abs(np.sin(a * 10 + 0.7 * np.sin(a * 3) + 0.4)) ** 0.7
    fuera = R + W * (0.10 + 0.52 * rizo)
    dentro = R - W * 0.42
    si = (r < fuera) & (r > dentro)
    q = (r - dentro) / np.maximum(fuera - dentro, 1e-3)
    if t > 0.5:
        si &= ruido(L.X * 0.13, L.Y * 0.13, 6) > suave(0.5, 1.05, t) * 0.9
    tono = franjas(q, (0.14, 0.34, 0.5, 0.68), (4, 3, 2, 1), 0)
    tono = np.where((q > 0.14) & (q < 0.5) & (np.sin(a * 37 + r * 0.5) > 0.82), 1, tono)
    L.pon(si, tono + 1.5 * suave(0.6, 1, t) * (q < 0.6), E)
    L.limpia()
    L.contorno(E)
    g = np.random.RandomState(4)
    for j in range(16):  # burbujas que deja atrás
        b, f = g.uniform(0, 2 * np.pi), g.uniform(0.3, 0.8)
        if t > 0.2 and t < 0.95:
            burbuja(L, np.cos(b) * R * f, L.n / 2 + np.sin(b) * R * f, 2.6 * np.sin(np.pi * t), 2)


@estampa("EstMareaSello", modo="fija", n=128, amplia=4, nota="el sello de la marea: catorce olas que dan la vuelta, una banda de ondas, y al centro la gota sobre sus ondas; visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, E)
    n = 14
    f = (a / (2 * np.pi) * n) % 1  # cada ola: sube despacio y cae de golpe, con su rizo
    cresta = 55 + 6.4 * np.sin(np.pi * f ** 1.5) ** 0.6  # lomos redondos, cargados hacia un lado
    L.pon((r >= 54) & (r <= cresta), np.where(r > cresta - 1.7, 0, np.where(f > 0.6, 2, 3)), E)
    for j in range(n):  # el rizo de cada ola
        q = (j + 0.78) / n * 2 * np.pi
        disco(L, np.cos(q) * 60.6, L.n / 2 + np.sin(q) * 60.6, 2.3, 0, E)
    aro(52, 54.5, 1); aro(50.2, 52, 4)
    aro(36, 50.2, 5)
    for k, (r0, amp, tono) in enumerate(((46.6, 1.7, 2), (43.2, 1.7, 3), (39.8, 1.7, 2))):  # la banda de ondas
        L.pon(np.abs(r - r0 - amp * np.sin(a * 16 + k * 1.3)) < 0.85, tono, E)
    aro(34.2, 36, 1); aro(32.8, 34.2, 3)
    L.pon(r < 32.8, 4, E)
    for r0, tono, corte in ((27.5, 3, 0.36), (21, 2, 0.4), (14.5, 2, 0.34)):  # ondas del centro, en tramos
        L.pon((np.abs(r - r0) < 1.0) & (ruido(a * 2.2 + r0, r0 * 0.3, 2) > corte), tono, E)
    for j in range(9):  # burbujas
        q = j / 9 * 2 * np.pi + 0.2
        burbuja(L, np.cos(q) * 24.3, L.n / 2 + np.sin(q) * 24.3, 2.2 if j % 2 else 1.5, 1)
    # la gota
    gy = L.n / 2 - 1.5
    cuerpo = (np.hypot(x, L.Y - gy) < 7.6) | ((L.Y - gy > 2) & (L.Y - gy < 13.5) & (np.abs(x) < 6.6 * (1 - (L.Y - gy - 2) / 11.5) ** 0.8))
    L.pon(cuerpo, np.where(x < -2.5, 1, 2), E)
    L.pon(cuerpo & (x > 3.2), 3, E)
    disco(L, -3, gy + 1.5, 1.7, 0, E)
    L.contorno(E)


@estampa("EstMareaHuella", modo="fija", n=96, amplia=5, nota="el charco que queda: agua honda con ondas y orilla de espuma, visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    orilla = 34 + 3.6 * np.sin(a * 3 + 0.5) + 2.6 * np.sin(a * 5 + 2) + 1.2 * np.sin(a * 7 + 1)
    q = r / orilla
    L.pon(r < orilla, franjas(q, (0.36, 0.7), (5, 4), 3), E)  # más hondo al centro
    for r0, corte, tono in ((0.2, 0.3, 3), (0.42, 0.42, 3), (0.62, 0.45, 2), (0.8, 0.4, 2)):  # ondas, en tramos
        L.pon((np.abs(r - orilla * r0) < 1.0) & (ruido(a * 2.5 + r0 * 9, r0 * 5, 3) > corte), tono, E)
    rizo = np.abs(np.sin(a * 11 + 1.2 * np.sin(a * 2)))
    L.pon((r < orilla) & (r > orilla - 2.2 - 2.6 * rizo), 1, E)
    L.pon((r < orilla) & (r > orilla - 1.0 - 1.6 * rizo), 0, E)
    g = np.random.RandomState(14)
    for j in range(7):  # racimos sueltos
        q, f = g.uniform(0, 2 * np.pi), g.uniform(0.25, 0.7)
        espuma(L, np.cos(q) * 35 * f, L.n / 2 + np.sin(q) * 35 * f, g.uniform(2.2, 3.4), j, 3)
    for j in range(9):  # charquitos alrededor
        q = j / 9 * 2 * np.pi + g.uniform(-0.2, 0.2)
        f, rr = g.uniform(41.5, 44.5), g.uniform(1.6, 3.2)
        disco(L, np.cos(q) * f, L.n / 2 + np.sin(q) * f, rr, 4, E)
        disco(L, np.cos(q) * f - 0.5, L.n / 2 + np.sin(q) * f + 0.5, rr * 0.5, 1, E)
    L.contorno(E, 5)


@estampa("EstMareaBocanada", n=32, amplia=4, nota="una bocanada de espuma que se abre en aro y suelta gotas")
def _(L, i, t):
    y0 = L.n * 0.48
    humo(L, t, 21, y0, [(0.45, E, 0.2, 1.6), (1, E, 1.6, 3.6)], n=6, radio=4.8, abre=7.6, sube=-2.0)
    r = np.random.RandomState(6)
    for j in range(6):
        a, k = j / 6 * 2 * np.pi + r.uniform(-0.3, 0.3), np.clip(t * 1.15, 0, 1)
        d = 4 + 9.5 * (1 - (1 - k) ** 2)
        if k < 1:
            gota(L, np.cos(a) * d, y0 + np.sin(a) * d - 6 * k * k, 2.3 * (1 - k) ** 0.7, a - 1.2 * k, 1.5)
    L.limpia()
    L.contorno(E)


@estampa("EstMareaEstela", n=32, amplia=4, nota="una gota redonda que se achica y deja su aro: la cola de lo que vuela")
def _(L, i, t):
    y0, q = L.n / 2, (1 - t) ** 0.75
    d = np.hypot(L.X, L.Y - y0)
    if t > 0.15:
        ra = 5 + 9 * t
        L.pon((d < ra) & (d > ra - 1.3) & (ruido(L.X * 0.4, L.Y * 0.4, 2) > 0.2 + 0.5 * t), 2 if t < 0.6 else 3, E)
    bola(L, 0, y0, 8.4 * q, 2.4 + 1.2 * t, E, volumen=1.9)
    if t < 0.55:
        disco(L, -2.6 * q, y0 + 2.8 * q, 2.2 * q, 0, E)
    L.contorno(E, 5 if t < 0.8 else 6)


@estampa("EstMareaTromba", modo="ciclo", n=96, amplia=1, nota="la tromba: un embudo de agua que gira, angosto en el piso y ancho arriba, con su corona de espuma; abajo del cuadro es el piso")
def _(L, i, t):
    fase = 2 * np.pi * t
    g = np.random.RandomState(27)
    aros = [(5, 9, 4.2), (14, 12, 4.8), (25, 16, 5.4), (37, 21, 6.0), (50, 27, 6.4), (63, 33, 6.6), (76, 39, 6.2)]
    rachas = [(g.uniform(0, 2 * np.pi), g.uniform(1.7, 2.5)) for _ in range(len(aros) * 3)]
    for atras in (True, False):  # primero lo que pasa por detrás, más hondo
        if not atras:  # el cuerpo del embudo, entre las dos mitades
            v = np.clip(L.Y / 80, 0, 1)
            R = 7 + 31 * v ** 1.25
            cx = 2.4 * np.sin(fase + v * 4)
            u = (L.X - cx) / R
            L.pon((L.Y > 0) & (L.Y < 78) & (np.abs(u) < 0.86), franjas(u, (-0.5, 0.2), (4, 5), 5) + ((np.sin(L.Y * 0.55 + u * 5 - fase * 2) > 0.55) * -1.0), E)
        for j, (yc, R, w) in enumerate(aros):
            cx = 2.4 * np.sin(fase + j * 0.7)
            s = np.clip((L.X - cx) / R, -1, 1)
            alto = 0.22 * R * np.sqrt(1 - s * s)
            y = yc + (alto if atras else -alto) + 1.1 * np.sin(fase * 2 + j)
            q = np.arctan2(np.sqrt(1 - s * s) * (1 if atras else -1), s)
            for m in range(3):
                a0, largo = rachas[j * 3 + m]
                f = ((q - a0 - m * 2.1 - fase * (1 if j % 2 else 2)) % (2 * np.pi)) / largo
                g_ = np.where(f < 1, np.sin(np.pi * np.clip(f, 0, 1) ** 0.6) ** 0.8, 0) * w * (0.75 if atras else 1)
                d = np.abs(L.Y - y)
                si = (np.abs(L.X - cx) < R) & (f < 1)
                for k, tono in ((1.0, 5 if atras else 3), (0.66, 4 if atras else 2), (0.34, 3 if atras else 0)):
                    L.pon(si & (d < g_ * k), tono, E)
    for j in range(9):  # la corona de espuma de arriba
        q = j / 9 * 2 * np.pi + fase / 9 * 1
        if np.sin(q) < 0.4:
            espuma(L, 2.4 * np.sin(fase + 4) + np.cos(q) * 39, 82 - 6 * np.sin(q) + 1.2 * np.sin(fase * 2 + j * 2), 5.2, 90 + j)
    for j in range(5):  # y la del pie
        espuma(L, (j - 2) * 6.5, 3 + 1.2 * np.sin(fase + j * 2.4), 4.4, 120 + j, 3)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    for j in range(16):  # gotas que arrastra
        a0, R, y, v = g.uniform(0, 2 * np.pi), g.uniform(0.9, 1.25), g.uniform(8, 86), g.choice((1, 2))
        q = a0 + fase * v
        x, yy = (8 + 34 * (y / 80) ** 1.25) * R * np.cos(q), y - 3 * np.sin(q)
        if yy > 1 and np.sin(q) > -0.5:
            cuadro(L, x, yy, 2.0 if np.sin(q) > 0 else 1.2, 0 if np.sin(q) > 0 else 2, E)


@estampa("EstMareaOla", n=96, amplia=1, nota="la ola gigante, de perfil: se levanta del piso, riza su cresta hacia la derecha con el tubo oscuro debajo y revienta en espuma; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.07) / 0.22, 0, 1)) ** 2.6
    rompe = suave(0.7, 1.0, t)
    k = max(0.03, sube * (1 - 0.82 * rompe))  # qué tan alta va
    X, Y = L.X + 4 + 7 * rompe, L.Y / k
    lomo = 86 * suave(-56, 16, X) ** 0.85  # la espalda de la ola
    cab = np.hypot(X - 10, Y - 60)  # la cabeza redonda
    tubo = np.hypot(X - 23, Y - 47)  # el hueco de abajo del rizo
    pie = 4 + 30 * (1 - suave(4, 44, X))  # donde la cara baja al piso por delante
    cuerpo = ((Y < lomo) & (X < 12)) | (cab < 26.5)
    si = (cuerpo & (tubo > 17.5)) | ((X >= 0) & (Y < pie))
    si &= (L.Y >= 0)
    a = np.arctan2(Y - 47, X - 23)
    tono = franjas(tubo, (21, 26, 33, 41, 50), (5, 5, 4, 3, 2), 3)
    veta = np.sin(a * 11 + tubo * 0.16 - t * 30) > 0.8  # vetas que suben por la cara hacia el rizo
    tono = np.where(veta & (tubo > 20.5) & (tubo < 52), tono - 1, tono)
    tono = np.where((X >= 0) & (Y < pie) & (tubo > 17.5) & (Y < 16), np.minimum(tono, 3) , tono)
    L.pon(si, np.clip(tono, 2, 5), E)
    # el labio que cae: más claro por arriba
    L.pon(si & (cab < 26.5) & (cab > 21.5) & (Y > 52), 2, E)
    L.pon(si & (cab < 26.5) & (cab > 24.2) & (Y > 56), 1, E)
    if sube > 0.3:  # espuma en racimos por toda la cresta y en la punta del rizo
        for j in range(11):
            q = np.radians(158 - j * 15.5 + 4 * np.sin(t * 22 + j))
            x, y = 10 + np.cos(q) * 26.5, 60 + np.sin(q) * 26.5
            espuma(L, x - 4 - 7 * rompe, y * k, (5.2 if j % 2 else 4.2) * min(1, k * 1.5) * (1 + 0.8 * rompe), 150 + j)
        for j in range(4):  # la espalda
            x = -44 + j * 11.5
            espuma(L, x - 4 - 7 * rompe, 86 * suave(-56, 16, x) ** 0.85 * k + 0.5, 3.6 * min(1, k * 1.5), 170 + j, 3)
    for j in range(8):  # la espuma del pie; al reventar se vuelve todo espuma
        x = -40 + j * 11.5
        g = 4.2 + 1.2 * np.sin(t * 25 + j * 2) + 7.5 * np.sin(np.pi * rompe) * (0.6 + 0.4 * (j % 2))
        espuma(L, x, 3 + g * 0.45 + 8 * rompe * (j % 3) * (1 - rompe), g * min(1, sube * 2) * (1 - 0.8 * suave(0.9, 1, t)), 190 + j, 5 if rompe > 0.1 else 3)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    r = np.random.RandomState(19)
    for j in range(16):  # gotas que salen de la cresta y del rizo
        nace, vx, vy = r.uniform(0.1, 0.8), r.uniform(-0.3, 1) * 22, r.uniform(4, 22)
        q = (t - nace) / 0.3
        if 0 <= q < 1:
            x0, y0 = (30, 58) if j % 2 else (r.uniform(-20, 20), 80)
            x, y = x0 - 4 + vx * q, y0 * k + vy * q - 40 * q * q
            if y > 2:
                gota(L, x, y, 2.6 * (1 - q * 0.6), np.arctan2(vy - 80 * q, vx), 1.4)
