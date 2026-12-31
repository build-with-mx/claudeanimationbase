# Estampas de las dagas del escarabajo: lo más rápido del juego. Rayas finísimas de turquesa con el brillo de oro del caparazón, élitros
# que se abren y sueltan luz, escarabajos que salen de la arena y la Reina, de frente y con las alas abiertas.
import numpy as np
from estampas_base import *

K, O = "Dagas", "Oro"


def _loc(L, x, y, a):
    dx, dy = L.X - x, L.Y - y
    return dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)


def raya(L, x, y, a, largo, ancho, oro=0.0, come=0.0, sem=3):
    """Un corte derecho, de punta a punta: centro blanco, orilla turquesa. (x, y) = su centro; largo = de ahí a cada punta.
    oro 0..1: por dónde va el brillo de oro (de una punta a la otra). come 0..1: se deshace."""
    if largo < 1 or ancho < 0.3:
        return
    u, v = _loc(L, x, y, a)
    q = np.clip(1 - (np.abs(u) / largo) ** 2.2, 0, None) ** 0.9
    w = ancho * q
    vivo = np.abs(u) < largo
    if come > 0:
        vivo &= ruido(u * 0.33 + sem, v * 0.5 + 2 * sem, sem) > come * 1.05 - 0.05
    L.pon(vivo & (np.abs(v) < w + 0.9), 3, K)
    L.pon(vivo & (np.abs(v) < w * 0.72 + 0.3), 2, K)
    L.pon(vivo & (np.abs(v) < w * 0.42), 0, K)
    if oro > 0:  # el destello del caparazón, que corre por el filo
        p = (oro * 2 - 1) * largo
        L.pon(vivo & (np.abs(u - p) < largo * 0.16) & (np.abs(v) < w * 0.72 + 0.3), 1, O)
        L.pon(vivo & (np.abs(u - p) < largo * 0.07) & (np.abs(v) < w * 0.42 + 0.2), 0, O)


def lasca(L, x, y, a, largo, ancho, tono=1.0, escala=K):
    """Un pedacito de caparazón: rombo largo con una cara clara y otra honda."""
    if largo < 1.2:
        cuadro(L, x, y, 1.2, tono, escala)
        return
    u, v = _loc(L, x, y, a)
    m = np.abs(u) / largo + np.abs(v) / max(ancho, 0.5) < 1
    L.pon(m, tono + 2, escala)
    L.pon(m & (v > 0), tono, escala)


def destello(L, x, y, g, a=0.55):
    """El brillo del caparazón: una raya ladeada con su punto. Nunca derecha ni cruzada."""
    u, v = _loc(L, x, y, a)
    L.pon(np.abs(u) / max(g, 1) + np.abs(v) / max(g * 0.2, 0.7) < 1, 0, O)
    cuadro(L, x, y, max(1.2, g * 0.3), 0, O)


def elitro(L, x, y, a, largo, ancho, lado, tono=0.0):
    """Media tapa del caparazón: sale de su bisagra (x, y) hacia `a`; `lado` (1 o -1) dice de qué lado queda su panza."""
    u, v = _loc(L, x, y, a)
    v = v * lado
    f = np.clip(u / max(largo, 1e-3), 0, 1)
    w = ancho * np.clip(np.minimum(f * 6 + 0.45, 1), 0, 1) * np.clip(1 - f ** 2.6, 0, 1) ** 0.6
    m = (u >= 0) & (u <= largo) & (v > -0.6) & (v < w)
    L.pon(m, 4 + tono, K)
    L.pon(m & (v < w * 0.72), 3 + tono, K)
    L.pon(m & (v < w * 0.45) & (f > 0.08), 2 + tono, K)
    L.pon(m & (np.abs(v - w * 0.3) < max(0.7, ancho * 0.09)) & (f > 0.2) & (f < 0.62), 1, K)  # el brillo de la tapa
    L.pon(m & (v < 0.9), 2, O)  # el canto de oro, donde se juntan las dos
    L.pon(m & (np.mod(u, max(3.0, largo / 5)) < 0.9) & (v > w * 0.5), 5, K)


def bicho(L, x, y, k, bate, a=np.pi / 2):
    """Un escarabajo chico visto por arriba, volando hacia `a`. k = medio largo del cuerpo; bate 0..1 = qué tan abiertas lleva las alas."""
    if k < 2.2:  # de lejos: tres cuadritos
        cuadro(L, x, y, max(1.2, k), 2, K)
        cuadro(L, x + np.cos(a) * k * 0.9, y + np.sin(a) * k * 0.9, max(1.2, k * 0.7), 1, O)
        return
    u, v = _loc(L, x, y, a)
    for lado in (-1, 1):  # las alas de velo, por debajo
        uu, vv = _loc(L, x + np.cos(a) * k * 0.3, y + np.sin(a) * k * 0.3, a + lado * (2.45 - 0.55 * bate))
        L.pon((uu > 0) & (uu < k * 1.75) & (np.abs(vv) < k * 0.4 * np.clip(1 - (uu / (k * 1.75)) ** 2, 0, 1)), 1, K)
    L.pon((u > -k * 1.15) & (u < k * 0.3) & (np.abs(v) < k * 0.5 * np.clip(1 - (np.clip(-u, 0, None) / (k * 1.15)) ** 2, 0, 1) ** 0.5), 5, K)  # el vientre
    for lado in (-1, 1):  # las tapas, que se abren desde el pecho
        uu, vv = _loc(L, x + np.cos(a) * k * 0.3, y + np.sin(a) * k * 0.3, a + np.pi - lado * (0.1 + 0.3 * bate))
        vv = vv * lado
        m = (uu > 0) & (uu < k * 1.6) & (vv > -0.2) & (vv < k * 0.85 * np.clip(1 - (np.clip(uu, 0, None) / (k * 1.6)) ** 2.4, 0, 1) ** 0.6)
        L.pon(m, 3, K)
        L.pon(m & (vv > k * 0.5), 4, K)
        L.pon(m & (vv < k * 0.4) & (uu > k * 0.35) & (uu < k * 1.0), 2, K)
    L.pon((u > k * 0.25) & (u < k * 0.85) & (np.abs(v) < k * 0.55), 2, O)  # el pecho
    L.pon((u > k * 0.25) & (u < k * 0.85) & (np.abs(v) < k * 0.2), 1, O)
    L.pon((u >= k * 0.85) & (u < k * 1.3) & (np.abs(v) < k * 0.33), 3, O)  # la cabeza


# ---------------------------------------------------------------- el golpe
@estampa("EstDagasTajo", amplia=2, nota="el doble tajo: dos rayas finísimas, una de turquesa y otra de oro, que barren de izquierda a derecha; visto por la espalda")
def _(L, i, t):
    r = medialuna(L, t, lambda atras, t: 0.0 * atras, grueso=0.19, come=5)
    si, d, s = r["si"], r["d"], r["s"]
    L.pon(si, 4, K)
    L.pon(si & (d > 0.42), 2, K)
    L.pon(si & (d > 0.58) & (d < 0.9), 0, K)
    L.pon(si & (d < 0.26) & (s > 0.3), 1, O)  # la segunda daga, por dentro y un paso atrás
    L.limpia()
    L.contorno(K)
    if t < 0.5:
        x, y = r["punta"](r["cabeza"], 1.02)
        destello(L, x, y, 7.5 * (1 - t / 0.5) + 2, 0.4)
    g = np.random.RandomState(4)
    for j in range(7):  # lascas de caparazón que se quedan atrás
        q, f = g.uniform(0.1, 0.9), 0
        f = (t - 0.1 - q * 0.28) / 0.5
        if 0 < f < 1:
            x, y = r["punta"](q, 1.08 + 0.3 * f)
            lasca(L, x, y - 5 * f * f, q * 5 + f * 3, 3.0 * (1 - f), 1.2, 0 + 2 * f, O if j % 2 else K)


@estampa("EstDagasCorte", amplia=2, nota="un corte derecho de punta a punta del cuadro: se abre desde el centro, corre su brillo de oro y se cierra; acostado, centrado")
def _(L, i, t):
    y0 = L.n / 2
    abre = suave(-0.02, 0.16, t)
    cierra = suave(0.42, 1.0, t)
    raya(L, 0, y0, 0, 31 * abre, 2.5 * (1 - cierra) ** 1.3 + 0.35 * (t < 0.95), oro=np.clip(t / 0.55, 0, 1) if t < 0.55 else 0, come=suave(0.6, 1.05, t), sem=3)
    L.contorno(K)
    if t < 0.3:
        destello(L, 0, y0, 9 * (1 - t / 0.3) + 2, 0.5)
    g = np.random.RandomState(6)
    for j in range(8):
        x, f = g.uniform(-26, 26), (t - 0.12 - g.uniform(0, 0.2)) / 0.55
        lado = 1 if j % 2 else -1
        if 0 < f < 1:
            lasca(L, x + 4 * f, y0 + lado * (2 + 12 * f) - 6 * f * f, j + f * 4, 2.8 * (1 - f), 1.1, 2 * f, O if j % 3 == 0 else K)


@estampa("EstDagasFilo", n=128, amplia=1, nota="el último corte, el que cruza toda la pantalla: una raya larguísima y fina con su brillo de oro; acostado, centrado")
def _(L, i, t):
    y0 = L.n / 2
    abre = suave(-0.02, 0.12, t)
    cierra = suave(0.38, 1.0, t)
    raya(L, 0, y0, 0, 63 * abre, 3.1 * (1 - cierra) ** 1.3 + 0.4 * (t < 0.95), oro=np.clip(t / 0.4, 0, 1) if t < 0.4 else 0, come=suave(0.6, 1.05, t), sem=5)
    if t < 0.5:  # su eco: una raya más fina, pegada
        raya(L, 6, y0 - 5.5 + 2 * t, 0, 50 * suave(0.05, 0.22, t), 1.2 * (1 - t / 0.5), sem=9)
    L.contorno(K)
    if t < 0.3:
        destello(L, 0, y0, 16 * (1 - t / 0.3) + 2, 0.45)
    g = np.random.RandomState(26)
    for j in range(16):
        x, f = g.uniform(-56, 56), (t - 0.1 - g.uniform(0, 0.25)) / 0.55
        lado = 1 if j % 2 else -1
        if 0 < f < 1:
            lasca(L, x + 5 * f, y0 + lado * (3 + 16 * f) - 8 * f * f, j + f * 4, 3.4 * (1 - f), 1.3, 2 * f, O if j % 3 == 0 else K)


@estampa("EstDagasCruz", n=96, amplia=1, nota="las dos dagas cruzan: dos cortes desiguales, uno largo y otro corto que llega después; nunca una cruz derecha; centrado")
def _(L, i, t):
    y0 = L.n / 2
    for a, largo, ancho, cx, cy, tarde, sem in ((np.radians(27), 46, 3.2, -2, 1, 0.0, 3), (np.radians(-52), 33, 2.5, 7, -3, 0.13, 8)):
        tt = t - tarde
        if tt < 0:
            continue
        abre, cierra = suave(-0.02, 0.14, tt), suave(0.4, 0.92, tt)
        raya(L, cx, y0 + cy, a, largo * abre, ancho * (1 - cierra) ** 1.3 + 0.4 * (tt < 0.85), oro=np.clip(tt / 0.45, 0, 1) if tt < 0.45 else 0, come=suave(0.55, 0.95, tt), sem=sem)
    L.contorno(K)
    if 0.12 < t < 0.5:
        destello(L, 4, y0, 13 * (1 - (t - 0.12) / 0.38) + 2, 0.2)
    g = np.random.RandomState(16)
    for j in range(14):
        q, d = g.uniform(0, 2 * np.pi), g.uniform(10, 40)
        f = (t - 0.14 - g.uniform(0, 0.15)) / 0.6
        if 0 < f < 1:
            lasca(L, np.cos(q) * d * (0.4 + f), y0 + np.sin(q) * d * (0.4 + f) - 8 * f * f, q + f * 5, 4.2 * (1 - f), 1.5, 2 * f, O if j % 3 == 0 else K)


@estampa("EstDagasEstalla", amplia=2, nota="el caparazón que se abre: las dos tapas se separan en V y de en medio sale un abanico de rayas finas de luz; centrado")
def _(L, i, t):
    y0 = L.n / 2
    hx, hy = 0, y0 - 13
    g = np.random.RandomState(7)
    abre = suave(0.0, 0.22, t)
    for j in range(13):  # las rayas: finas, desiguales, sobre todo hacia arriba
        a = np.radians(-28 + 236 * (j + 0.5) / 13 + g.uniform(-5, 5))
        largo = g.uniform(24, 38) * (0.72 + 0.28 * (j % 2)) * (0.75 + 0.25 * np.sin(a))
        f = np.clip((t - 0.05 - 0.012 * (j % 3)) / 0.55, 0, 1)
        if f <= 0 or t > 0.9:
            continue
        d0 = 4 + largo * 0.92 * suave(0.3, 1, f) ** 1.2
        d1 = 4 + largo * (1 - (1 - f) ** 2.6)
        if d1 - d0 > 1.2:
            m = (d0 + d1) / 2
            raya(L, hx + np.cos(a) * m, hy + np.sin(a) * m, a, (d1 - d0) / 2, 1.8 * (1 - 0.7 * f), oro=0.85 if j % 3 == 0 else 0)
    if t < 0.74:  # las dos tapas: se abren de golpe, tiemblan y se van
        ang = np.radians(5 + 58 * abre + 16 * suave(0.3, 0.74, t))
        tam = (0.55 + 0.45 * abre) * (1 - 0.8 * suave(0.46, 0.74, t))
        lejos = 9 * suave(0.3, 0.74, t)
        for lado in (-1, 1):
            a = np.pi / 2 - lado * ang
            elitro(L, hx + lado * (0.8 + lejos * np.sin(ang)), hy + lejos * 0.6, a, 30 * tam, 11.5 * tam, -lado)
    if t < 0.42:  # la luz de adentro
        k = 1 - t / 0.42
        estrella(L, hx, hy + 2, 8 + 17 * k * abre, 3.6 * k + 0.6, 7, 0.22, 1, K, desigual=0.45)
        disco(L, hx, hy + 2, 1 + 6.5 * k, 0, K)
    L.limpia(2)
    L.contorno(K)
    for j in range(12):
        a, d = g.uniform(0, np.pi), g.uniform(14, 34)
        f = (t - 0.16 - g.uniform(0, 0.18)) / 0.6
        if 0 < f < 1:
            lasca(L, hx + np.cos(a) * d * (0.3 + f), hy + np.sin(a) * d * (0.3 + f) - 12 * f * f, a + f * 6, 3.4 * (1 - f), 1.3, 2 * f, O if j % 2 else K)


@estampa("EstDagasBrota", amplia=2, nota="la arena se abre y de su luz salen escarabajos volando; abajo del cuadro es el piso")
def _(L, i, t):
    g = np.random.RandomState(9)
    sube = 1 - (1 - np.clip(t / 0.3, 0, 1)) ** 2
    baja = suave(0.45, 0.95, t)
    alto = 50 * sube * (1 - 0.8 * baja)
    for j in range(9):  # chorros de arena, finos
        x0 = -11 + 22 * j / 8
        h = alto * (1 - 0.55 * abs(x0) / 11) * g.uniform(0.75, 1.1)
        if h < 2:
            continue
        v = L.Y / h
        x = x0 * (1 + 1.3 * v ** 1.4)
        w = (2.3 - 1.9 * v) * (1 - 0.5 * baja)
        m = (v >= 0) & (v < 1) & (np.abs(L.X - x) < w) & (ruido(L.X * 0.4 + j, L.Y * 0.2 - t * 9, 2) > baja * 0.9 - 0.08)
        L.pon(m, 4 - 1.2 * (1 - v), O)
        L.pon(m & (np.abs(L.X - x) < w * 0.45), 2 - (v < 0.35), O)
    if t < 0.6:  # la luz del hueco
        k = 1 - t / 0.6
        for ancho, alto2, tono in ((13, 22, 3), (9, 16, 2), (5, 10, 0)):
            L.pon(L.Y < alto2 * k * sube * np.clip(1 - (np.abs(L.X) / (ancho * (0.5 + 0.5 * sube))) ** 1.6, 0, 1), tono, K)
    L.limpia()
    L.contorno(K)
    for j in range(6):  # los escarabajos que salen
        a = np.radians(90 + (-62, 40, -24, 66, 8, -44)[j])
        v, sale = g.uniform(40, 58), 0.08 + 0.05 * j
        f = (t - sale) / (0.92 - sale)
        if 0 < f < 1:
            d = v * (1 - (1 - f) ** 1.8)
            x, y = np.cos(a) * d * 0.62, 5 + np.sin(a) * d
            bicho(L, x, y, 4.4 * (1 - 0.5 * suave(0.7, 1, f)), 0.5 + 0.5 * np.sin((i + j) * np.pi), a)
    for j in range(10):  # granos que caen
        x, f = g.uniform(-20, 20), (t - 0.1 - g.uniform(0, 0.3)) / 0.55
        if 0 < f < 1:
            cuadro(L, x * (0.5 + f), 2 + g.uniform(18, 40) * (f - f * f) * 2.6, 1.7 * (1 - 0.5 * f), 2 + 2 * f, O)
    L.quita(L.Y < 1)


@estampa("EstDagasAura", modo="ciclo", n=48, amplia=2, nota="las alas que se encienden a los lados del cuerpo: dos abanicos de agujas de luz que suben; hueco en medio; abajo es el piso")
def _(L, i, t):
    g = np.random.RandomState(5)
    for lado in (-1, 1):
        for j in range(6):
            a = np.radians(90 - lado * (16 + 13 * j))
            late = 0.82 + 0.18 * np.sin(2 * np.pi * (t * 2 + j * 0.23 + (lado > 0) * 0.5))
            largo = (39 - 4.6 * j) * late
            x0, y0 = lado * (4.5 + 0.9 * j), 2 + 1.5 * j
            u, v = _loc(L, x0, y0, a)
            f = np.clip(u / largo, 0, 1)
            w = (2.2 - 0.2 * j) * np.clip(f * 5, 0, 1) ** 0.6 * (1 - f) ** 0.7
            m = (u > 0) & (u < largo)
            L.pon(m & (np.abs(v) < w + 0.9), 4, K)
            L.pon(m & (np.abs(v) < w + 0.2), 2 if j % 2 == 0 else 3, K)
            L.pon(m & (np.abs(v) < w * 0.45), 0 if j % 2 == 0 else 1, K)
            b = (t * 2 + j * 0.31) % 1  # el brillo de oro que le sube
            L.pon(m & (np.abs(f - b) < 0.09) & (np.abs(v) < w + 0.2), 1, O)
    L.limpia()
    L.contorno(K)
    for j in range(7):
        k = (t + g.uniform()) % 1
        lado = 1 if j % 2 else -1
        lasca(L, lado * g.uniform(8, 21), 4 + 40 * k, 1.2 + j, 2.6 * np.sin(k * np.pi), 1.0, 0.4 + 2 * k, O if j % 3 == 0 else K)


@estampa("EstDagasOnda", n=128, amplia=1, nota="la rueda de filos que se abre por el piso: ocho hojas finas, una tras otra, con su lasca de oro; visto desde arriba")
def _(L, i, t):
    r, a, k, fuera, ancho = aro_que_corre(L, i, 15.0)
    ancho = min(ancho, fuera * 0.2)
    f = np.mod(a / (2 * np.pi) * 8 + t * 1.2, 1)  # 0 = la cola de cada hoja, 1 = su punta
    w = ancho * f ** 1.1 * np.clip((1 - f) * 10, 0, 1) ** 0.6 + 0.5 * (1 - t)
    d = (fuera - r) / np.maximum(w, 0.4)
    vivo = (d > 0) & (d < 1) & (f > 0.2 + 0.3 * t)
    raya_ = ruido(d * 5 + 2, f * 4, 3) > suave(0.55, 1.05, t) * 0.95 - 0.05
    tono = np.interp(d, [0, 0.14, 0.3, 0.6, 1], [1, 0, 1, 2.3, 3.4]) + 2.2 * suave(0.4, 1, t) + 1.2 * (1 - f)
    L.pon(vivo & raya_, np.clip(tono, 0, 5), K)
    L.pon(vivo & raya_ & (f > 0.82) & (d < 0.6), 1, O)  # la punta, de oro
    L.pon((np.abs(r - fuera - 2.0) < 0.7) & (np.mod(a * 12.7, 1) > 0.45 + 0.5 * t), min(5, 2 + 3 * t), K)
    L.limpia()
    L.contorno(K)


@estampa("EstDagasQueda", modo="ciclo", n=24, amplia=4, nota="un escarabajo que se queda volando en su sitio, batiendo las alas; abajo es el piso")
def _(L, i, t):
    y = 12.5 + 1.6 * np.sin(2 * np.pi * t)
    bicho(L, 0.5 * np.sin(4 * np.pi * t), y, 4.6, 0.5 + 0.5 * np.sin(2 * np.pi * t * 4), np.pi / 2)
    L.contorno(K)
    L.pon((L.Y < 2.2) & (np.abs(L.X) < 4.5 - 1.2 * np.sin(2 * np.pi * t)), 4, K)  # su luz en el piso


@estampa("EstDagasSello", modo="fija", n=128, amplia=4, nota="el disco de la Reina: el escarabajo de alas abiertas con su sol, un aro de signos y una corona de dagas; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    x, y = L.X, L.Y - y0
    r = np.hypot(x, y)
    for j in range(18):  # las dagas, hacia afuera: una larga y dos cortas
        q = j / 18 * 2 * np.pi + 0.09
        l = 15.5 if j % 3 == 0 else 9.5
        cristal(L, np.cos(q) * 46.5, y0 + np.sin(q) * 46.5, q, l, 3.6 if j % 3 == 0 else 2.6, K, tonos=(0, 1, 3, 4), hombro=0.28)
        if j % 3 == 0:
            L.pon(rombo_(x, y, np.cos(q) * 45.6, np.sin(q) * 45.6, 2.6), 1, O)
    L.contorno(K, 5)
    for r0, r1, tono, e in ((47.6, 51.6, 4, K), (48.8, 50.4, 1, K), (33.0, 37.0, 4, K), (34.2, 35.8, 2, O)):
        L.pon((r >= r0) & (r <= r1), tono, e)
    for j in range(9):  # los signos del aro
        q = (j + 0.5) / 9 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 42.2, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.15 + 3.5).astype(int), np.floor(u / 1.15 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(j * 3 + 1) % 8][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 2 if j % 2 else 3, K if j % 2 else O)
    for j in range(27):
        q = j / 27 * 2 * np.pi
        linea(L, (np.cos(q) * 28.6, y0 + np.sin(q) * 28.6), (np.cos(q) * 31.6, y0 + np.sin(q) * 31.6), 0.8, 0.5, 3 if j % 3 else 1, K)
    # el escarabajo, de alas abiertas hacia arriba
    for lado in (-1, 1):
        for n, (ang, largo, ancho, tono) in enumerate(((58, 26.5, 5.2, 3), (36, 25.5, 4.8, 2), (14, 22.5, 4.4, 3), (-8, 17.5, 3.8, 4))):
            a = np.radians(90 - lado * (90 - ang))
            u, v = _loc(L, lado * 3.5, y0 + 1.5 - n * 1.2, a)
            f = np.clip(u / largo, 0, 1)
            m = (u > 0) & (u < largo) & (np.abs(v) < ancho * (0.45 + 0.55 * f) * np.clip((1 - f) * 4, 0, 1) ** 0.6)
            L.pon(m, tono + 1, K)
            L.pon(m & (v * lado < 0), tono, K)
            L.pon(m & (np.abs(np.mod(u, 6.5) - 1) < 0.7) & (f > 0.3), 5, K)
    cuerpo = (np.abs(x) < 6.2 * np.clip(1 - ((y + 5) / 13.5) ** 2, 0, 1) ** 0.5) & (np.abs(y + 5) < 13.5)
    L.pon(cuerpo, 3, O)
    L.pon(cuerpo & (x < 0), 2, O)
    L.pon(cuerpo & (y < -3), 3, K)
    L.pon(cuerpo & (y < -3) & (x < 0), 2, K)
    L.pon(cuerpo & (y < -3) & (np.abs(x) < 0.8), 5, K)
    L.pon(cuerpo & (np.abs(y + 3) < 0.7), 5, O)
    L.pon(cuerpo & (np.abs(y - 3.2) < 0.7), 5, O)
    disco(L, 0, y0 + 16.5, 6.2, 2, O)  # el sol que empuja
    disco(L, 0, y0 + 16.5, 4.4, 1, O)
    disco(L, 0, y0 + 16.5, 2.2, 0, O)
    for lado in (-1, 1):  # las patas de adelante, que lo sostienen
        linea(L, (lado * 4, y0 + 7), (lado * 7.5, y0 + 13), 1.1, 0.8, 3, O)
        linea(L, (lado * 5, y0 - 12), (lado * 9.5, y0 - 19), 1.1, 0.7, 3, O)
    L.contorno(K)


def rombo_(x, y, cx, cy, r):
    return np.abs(x - cx) + np.abs(y - cy) <= r


@estampa("EstDagasHuella", modo="fija", n=96, amplia=5, nota="el piso rayado por las dagas: cortes finos de dos en dos, con polvo de oro; visto desde arriba")
def _(L, i, t):
    y0 = L.n / 2
    r = np.random.RandomState(31)
    cortes = ((0.36, 44, 2.4, (0, 3)), (0.42, 37, 1.9, (4, -5)), (2.52, 40, 2.2, (-3, -2)), (2.44, 27, 1.6, (-12, 9)), (1.30, 30, 1.8, (15, 2)), (1.21, 21, 1.4, (21, -6)), (0.9, 18, 1.3, (-22, -14)))
    for tono, g, mas in ((5, 1.0, 1.5), (4, 1.0, 0.6), (2, 0.6, 0.0)):
        for a, l, w, (cx, cy) in cortes:
            u, v = _loc(L, cx, y0 + cy, a)
            L.pon(np.abs(v) < (w * g + mas) * np.clip(1 - (np.abs(u) / l) ** 2, 0, None) ** 0.8 * (np.abs(u) < l), tono, K)
    for a, l, w, (cx, cy) in cortes[:4]:
        u, v = _loc(L, cx, y0 + cy, a)
        L.pon((np.abs(v) < 0.7) & (np.abs(u) < l * 0.5) & (np.mod(u, 11) > 3), 1, K)
    for j in range(24):
        q, d = r.uniform(0, 2 * np.pi), r.uniform(10, 42)
        cuadro(L, np.cos(q) * d, y0 + np.sin(q) * d, r.choice((1.4, 2.4)), r.choice((2, 3, 4)), O)
    L.limpia(2)


@estampa("EstDagasBocanada", n=32, amplia=4, nota="lascas de caparazón que se abren y se apagan; suelta, centrada")
def _(L, i, t):
    y0 = L.n / 2
    r = np.random.RandomState(14)
    if i <= 1:
        destello(L, 0, y0, (8, 12)[i], 0.5)
        L.contorno(K, 3)
        return
    for j in range(7):
        a = j / 7 * 2 * np.pi + r.uniform(-0.3, 0.3)
        d = r.uniform(7, 12.5) * (1 - (1 - t) ** 2)
        g = r.uniform(3.2, 5.0) * (1 - suave(0.35, 1.0, t)) + 0.6 * (t < 0.95)
        lasca(L, np.cos(a) * d, y0 + np.sin(a) * d - 3 * t * t, a + r.uniform(-1.6, 1.6) * t, g, 1.7 * (1 - 0.5 * t) + 0.3, 0.2 + 3 * t, O if j % 3 == 0 else K)
    L.contorno(K)


# ---------------------------------------------------------------- la Reina
def reina(L, abre, bate=0.0, ojos=1.0, luz=0.0):
    """La Reina de frente, parada en el aire: corona, pecho de oro con su joya, vientre rayado en punta, tapas arriba y velos abajo.
    abre 0..1: qué tan abiertas lleva las alas; bate: cuánto las sube ahora; luz 0..1: toda encendida (cuando llega)."""
    x, y = L.X, L.Y
    ax = np.abs(x)
    # los velos (por debajo de todo)
    for lado in (-1, 1):
        dx, dy = (x * lado - 8), y - 61
        r, th = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx))
        a1 = -74 + (96 + 10 * bate) * abre
        a0 = -78 + 22 * abre
        R = (16 + 23 * abre) * (0.86 + 0.14 * np.abs(np.sin(np.radians(th - a0) * 4.5)))
        m = (dx > -1) & (th > a0) & (th < a1) & (r < R) & (r > 2)
        L.pon(m, 1, K)
        L.pon(m & (r > R - 2.6), 2, K)
        L.pon(m & (np.mod(th - a0, 19) < 2.4) & (r > 6), 3, K)
        L.pon(m & (th > a1 - 7), 2, K)
    # las tapas
    for lado in (-1, 1):
        a = np.radians(-80 + (106 + 9 * bate) * abre)
        u, v = _loc(L, 0, 0, 0)
        dx, dy = x * lado - 8.5, y - 71
        u, v = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        largo, ancho = 26 + 13 * abre, 7.5 + 1.5 * abre
        f = np.clip(u / largo, 0, 1)
        w = ancho * np.clip(f * 4 + 0.5, 0, 1) * np.clip(1 - f ** 3, 0, 1) ** 0.5
        m = (u > 0) & (u < largo) & (v < w * 0.55) & (v > -w)
        L.pon(m, 4, K)
        L.pon(m & (v > -w * 0.25), 3, K)
        L.pon(m & (np.mod(u + v * 1.4, 8.5) < 1.2), 5, K)  # las nervaduras
        L.pon(m & (np.abs(v + w * 0.05) < 1.0) & (f > 0.25) & (f < 0.7), 2, K)  # el brillo del caparazón
        L.pon(m & (v > w * 0.55 - 1.7), 1, O)  # canto de oro, arriba
        L.pon(m & (u > largo - 1.7), 2, O)
    # las patas
    for py, largo, cae in ((66, 10, 9), (52, 12, 12), (40, 10, 13)):
        for lado in (-1, 1):
            x1 = lado * (9 + largo)
            linea(L, (lado * 7, py), (x1, py - 2), 1.3, 1.2, 3, O)
            linea(L, (x1, py - 2), (x1 + lado * 1.5, py - cae), 1.3, 0.9, 4, O)
    # el vientre, rayado y en punta
    wv = np.where(y > 40, 10.5, 10.5 * np.clip((y - 8) / 32, 0, 1) ** 0.8)
    m = (y < 56) & (y > 8) & (ax < wv)
    banda = np.mod(y, 9) < 4.2
    L.pon(m, 4, K)
    L.pon(m & banda, 3, K)
    L.pon(m & (x < -wv * 0.35), 5, K)
    L.pon(m & banda & (x > wv * 0.35), 2, K)
    L.pon(m & (ax < 1.3), 2, O)
    # el pecho de oro con su joya
    m = (y >= 54) & (y < 74) & (ax < 12.5 - 1.5 * (y > 70))
    L.pon(m, 2, O)
    L.pon(m & (y > 70), 1, O)
    L.pon(m & (y < 57), 4, O)
    L.pon(m & (x < -8.5), 3, O)
    j = ax + np.abs(y - 64)
    L.pon(m & (j < 6.2), 4, O)
    L.pon(m & (j < 4.6), 1 - luz, K)
    L.pon(m & (j < 2.2), 0, K)
    # la cabeza y la corona
    m = (y >= 74) & (y < 84) & (ax < 7.5)
    L.pon(m, 2, O)
    L.pon(m & (y > 81), 1, O)
    L.pon(m & (y < 76), 4, O)
    ojo = m & (ax > 2.2) & (ax < 6.2) & (y > 77) & (y < 81)
    L.pon(ojo, 2 - 2 * ojos, K)
    L.pon((y >= 84) & (y < 86.5) & (ax < 7.5), 1, O)
    for px, alto in ((-6.4, 4), (-2.2, 5.5), (2.2, 5.5), (6.4, 4)):
        L.pon((np.abs(x - px) < 1.2) & (y >= 86.5) & (y < 86.5 + alto), 0 if abs(px) < 3 else 1, O)
    L.pon((ax < 1.0) & (y >= 86.5) & (y < 90), 2, K)
    if luz > 0:  # recién llegada: es pura luz
        lleno = L.tono >= 0
        L.pon(lleno & (ruido(x * 0.2, y * 0.2 + 3, 4) < luz * 1.1), 0 if luz > 0.6 else 1, K)


@estampa("EstDagasReina", n=96, amplia=1, nota="la Reina de frente: sube hecha de luz, abre las alas de golpe, las bate y se deshace en lascas; abajo es el piso")
def _(L, i, t):
    sube = suave(-0.02, 0.2, t)
    abre = suave(0.1, 0.3, t) * (1 - 0.25 * suave(0.82, 0.95, t))
    bate = np.sin((i - 4) * np.pi / 2) if 4 <= i <= 12 else 0.0
    reina(L, abre, bate, ojos=suave(0.15, 0.3, t), luz=1 - suave(0.02, 0.24, t))
    if sube < 1:  # todavía viene saliendo: de abajo hacia arriba
        corre = int(round((1 - sube) * 40))
        if corre > 0:
            L.tono = np.roll(L.tono, corre, 0)
            L.cual = np.roll(L.cual, corre, 0)
            L.tono[:corre] = -1
    if t > 0.84:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, suave(0.84, 1.02, t), 0, 50, 5, 70, 26, 8)
    L.contorno(K)
    g = np.random.RandomState(3)
    if 0.24 < t < 0.9:  # lascas de luz que se le caen de las alas
        for j in range(10):
            k = (t * 2 + g.uniform()) % 1
            lado = 1 if j % 2 else -1
            lasca(L, lado * g.uniform(14, 44), g.uniform(40, 86) - 24 * k, j + k * 3, 2.8 * np.sin(k * np.pi), 1.1, 0.3 + 2 * k, O if j % 3 == 0 else K)
