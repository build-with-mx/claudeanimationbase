# Estampas de la selva: hoja fresca, madera y UNA flor fucsia. Todo brota, se enreda y florece. El verde acompaña; manda el fucsia.
# Flores de pétalos redondos (cinco, u ocho o más); hojas anchas, nunca abanicos de puntas finas.
import numpy as np
from estampas_base import *

E, F, O = "Jungla", "Flor", "Oro"


def franjas(d, cortes, tonos, fin):
    return np.select([d < c for c in cortes], tonos, fin).astype(float)


def hoja(L, x, y, ang, largo, ancho, claro=0.0, escala=E, orilla=True):
    """Una hoja ancha desde su tallo (x, y) hacia `ang`: mitad clara, mitad honda, nervio casi blanco y orilla oscura."""
    if largo < 1.5 or ancho < 0.7:
        return
    dx, dy = L.X - x, L.Y - y
    u, v = (dx * np.cos(ang) + dy * np.sin(ang)) / largo, (-dx * np.sin(ang) + dy * np.cos(ang)) / ancho
    if np.cos(ang) > 0:
        v = -v  # la luz, siempre por la izquierda
    w = np.sin(np.pi * np.clip(u, 0, 1) ** 0.75) ** 0.8
    si = (u >= 0) & (u <= 1) & (np.abs(v) <= w)
    if orilla:
        L.pon((u >= -0.06) & (u <= 1.05) & (np.abs(v) <= w + 1.0 / ancho) & (w > 0.02), 5, escala)
    L.pon(si, np.where(v > 0, 2, 3) + claro, escala)
    L.pon(si & (np.abs(v) > 0.2) & (np.sin((u - np.abs(v) * 0.35) * 19) > 0.72), np.where(v > 0, 3, 4) + claro, escala)  # las venas
    L.pon(si & (np.abs(v) < max(0.1, 0.55 / ancho)) & (u > 0.04) & (u < 0.93), 0.6 + claro, escala)


def petalo(L, x, y, ang, largo, ancho, tono=0.0, escala=F):
    """Un pétalo redondo desde su base (x, y) hacia `ang`: hondo junto al centro, claro en la orilla y su brillo."""
    if largo < 1.2 or ancho < 0.8:
        return
    dx, dy = L.X - x, L.Y - y
    u, v = (dx * np.cos(ang) + dy * np.sin(ang)) / largo, (-dx * np.sin(ang) + dy * np.cos(ang)) / ancho
    if np.cos(ang) > 0:
        v = -v
    q = np.hypot((u - 0.58) / 0.47, v)
    cu = np.abs(v) < 0.34 + 0.9 * np.clip(u, 0, 1)  # se angosta hacia la base
    si = (q <= 1) & (u >= 0) & cu
    L.pon((np.hypot((u - 0.58) / (0.47 + 1.0 / largo), v / (1 + 1.0 / ancho)) <= 1) & (u >= -0.03) & cu, 5, escala)
    L.pon(si, franjas(u, (0.22, 0.42, 0.74), (4, 3.4, 3), 2) + tono + (v < -0.45) * 0.8, escala)
    L.pon(si & (np.hypot((u - 0.7) / 0.16, (v - 0.3) / 0.3) < 1), 1 + tono, escala)


def flor(L, x, y, r, abre=1.0, giro=0.0, n=5, tono=0.0, centro=True):
    """Una flor de frente, de `n` pétalos redondos (5, u 8 o más) que se abren de 0 a 1."""
    if r < 1.6:
        return
    for j in range(n):
        a = giro + j / n * 2 * np.pi
        petalo(L, x + np.cos(a) * r * 0.1, y + np.sin(a) * r * 0.1, a, r * (0.35 + 0.65 * abre), r * (0.5 if n <= 5 else 0.33) * (0.45 + 0.55 * abre), tono)
    if centro and r < 9.5:  # chica: un corazón cuadrado (un disco de 3 pixeles sale en forma de cruz)
        cuadro(L, x, y, 5, 5, F)
        cuadro(L, x, y, 3, 2, O)
        cuadro(L, x - 0.5, y + 0.5, 1, 0, O)
    elif centro:
        disco(L, x, y, r * 0.27 + 0.7, 5, F)
        disco(L, x, y, r * 0.27, 2, O)
        disco(L, x - r * 0.05, y + r * 0.05, r * 0.15, 0, O)


def petalito(L, x, y, g, giro, tono=2):
    """Un pétalo suelto que vuela (rombo redondeado con su brillo)."""
    if g < 0.7:
        return
    dx, dy = L.X - x, L.Y - y
    u, v = dx * np.cos(giro) + dy * np.sin(giro), -dx * np.sin(giro) + dy * np.cos(giro)
    si = (u / g) ** 2 + (v / (g * 0.58)) ** 2 <= 1
    L.pon(((u / (g + 1)) ** 2 + (v / (g * 0.58 + 1)) ** 2 <= 1) & ~si, 5, F)
    L.pon(si, np.where(v > 0, tono, tono + 1), F)
    if g > 1.8:
        cuadro(L, x - np.cos(giro) * g * 0.3, y - np.sin(giro) * g * 0.3 + 0.5, 1.0, 0, F)


def hojitas(L, t, sem, n, abre, x0, y0, cae=10, desde=0.1):
    """Hojitas y pétalos que salen volando, giran y caen."""
    r = np.random.RandomState(sem)
    for j in range(n):
        a, v, nace, vive, g0 = r.uniform(0, 2 * np.pi), abre * r.uniform(0.6, 1.15), r.uniform(0, 0.2), r.uniform(0.5, 0.8), r.uniform(0, 6)
        k = (t - desde - nace) / vive
        if not 0 <= k < 1:
            continue
        s = 1 - (1 - k) ** 2.2
        x, y = x0 + np.cos(a) * v * s, y0 + np.sin(a) * v * s - cae * k * k
        if j % 3 == 0:
            hoja(L, x, y, g0 + k * 5, 5.5 * (1 - k * 0.6), 1.8 * (1 - k * 0.5), orilla=True)
        else:
            petalito(L, x, y, 2.6 * (1 - k * 0.6), g0 + k * 7, 2 if j % 2 else 1)


@estampa("EstJunglaTajo", amplia=2, nota="el tajo con forma de hoja de plátano: verde vivo, nervio claro por en medio, orilla de afuera rasgada y pétalos que se le escapan")
def _(L, i, t):
    def orilla(atras, t):
        return 0.15 + 0.85 * (1 - ((atras * 13) % 1) ** 1.6)  # rasgada: cada tira sube despacio y se corta de golpe
    m = medialuna(L, t, orilla, grueso=0.6, come=4)
    d, s, u = m["d"], m["s"], m["u"]
    tono = franjas(d, (0.09, 0.3, 0.44, 0.53, 0.8), (5, 3, 2, 0.6, 2), 3)
    vena = (np.abs(((u * 13 + (d - 0.48) * 1.4 * np.sign(d - 0.48)) % 1) - 0.5) < 0.09) & (np.abs(d - 0.48) > 0.07)
    tono = np.where(vena, tono + 1, tono) + 1.4 * suave(0.6, 1, t)
    L.pon(m["si"], np.clip(tono, 0, 5), E)
    L.limpia()
    L.contorno(E)
    r = np.random.RandomState(12)
    for j in range(12):  # pétalos que se desprenden hacia afuera
        nace, q = r.uniform(0.04, 0.5), r.uniform(0.1, 0.95)
        k = (t - nace) / 0.45
        if 0 <= k < 1 and q < m["cabeza"] + 0.05:
            x, y = m["punta"](q, 1.14 + 0.36 * (1 - (1 - k) ** 2))
            petalito(L, x, y - 5 * k * k, 2.9 * (1 - k * 0.55), j + k * 6, 2 if j % 2 else 1)


@estampa("EstJunglaEstalla", amplia=2, nota="la flor que revienta: cinco pétalos fucsia redondos se abren de golpe sobre cinco hojas, y se van volando")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, F, puntas=8)
    abre = 1 - (1 - np.clip((t - 0.05) / 0.22, 0, 1)) ** 3
    vuela = suave(0.5, 1.0, t)
    for j in range(5):  # las hojas de atrás, entre pétalo y pétalo
        a = 0.5 + (j + 0.5) / 5 * 2 * np.pi
        hoja(L, x0 + np.cos(a) * (3 + 9 * vuela), y0 + np.sin(a) * (3 + 9 * vuela) - 6 * vuela * vuela, a + vuela * 0.8, 25 * abre * (1 - 0.7 * vuela), 7.5 * abre * (1 - 0.6 * vuela))
    for j in range(5):  # los pétalos: abren y luego cada uno sale por su lado
        a = 0.5 + j / 5 * 2 * np.pi
        lejos = 2 + 15 * vuela
        petalo(L, x0 + np.cos(a) * lejos, y0 + np.sin(a) * lejos - 7 * vuela * vuela, a + vuela * 1.5 * (1 if j % 2 else -1), 22 * abre * (1 - 0.6 * vuela), 11.5 * abre * (1 - 0.55 * vuela))
    if vuela < 0.7:  # el corazón de oro
        g = (6.4 * abre + 3 * np.clip(1 - t / 0.35, 0, 1)) * (1 - vuela / 0.7)
        disco(L, x0, y0, g + 0.8, 5, F)
        disco(L, x0, y0, g, 2, O)
        disco(L, x0 - 1, y0 + 1, g * 0.6, 0, O)
    L.limpia()
    hojitas(L, t, 7, 20, 31, x0, y0, cae=9, desde=0.42)


@estampa("EstJunglaBrota", amplia=2, nota="del piso saltan tres hojas anchas y en medio sube un capullo que abre en flor fucsia y se deshoja; abajo del cuadro es el piso")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.05) / 0.2, 0, 1)) ** 3
    cae = suave(0.66, 1.0, t)
    f = sube * (1 - 0.75 * cae)
    for ang, largo, ancho in ((152, 30, 9.5), (28, 30, 9.5), (120, 39, 10.5), (60, 39, 10.5)):  # las hojas: las de afuera primero
        a = np.radians(ang + (90 - ang) * 0.5 * (1 - sube) - (90 - ang) * 0.35 * cae)
        hoja(L, (90 - ang) * -0.05, 1.5, a, largo * f, ancho * (0.5 + 0.5 * f), claro=0.0 if i > 1 else -1.5)
    alto = 44 * sube - 6 * cae  # el tallo y su flor
    if f > 0.15:
        mece = 1.6 * np.sin(t * 9)
        linea(L, (0, 1), (mece, alto), 3.2, 2.6, 5, E)
        linea(L, (0, 1), (mece, alto), 2.1, 1.6, 3, E)
        linea(L, (-0.6, 1), (mece - 0.6, alto), 0.7, 0.6, 1, E)
        abre = suave(0.16, 0.42, t)
        if cae < 0.45:
            flor(L, mece, alto, 19 * (0.35 + 0.65 * abre) * (1 - cae), abre, 0.5 + t * 1.2, 5)
    for j in range(4):  # pasto que salta al pie
        x = (j - 1.5) * 7
        hoja(L, x, 1, np.radians(90 + (j - 1.5) * 16), 9 * np.sin(np.pi * np.clip(t * 1.1, 0, 1)) ** 0.6, 2.4, claro=1)
    L.quita(L.Y < 1)
    L.limpia()
    if t > 0.45:
        hojitas(L, t, 5, 14, 26, 1.6 * np.sin(t * 9), 40, cae=30, desde=0.45)


@estampa("EstJunglaAura", modo="ciclo", n=48, amplia=2, nota="hojas y pétalos que suben en espiral alrededor del cuerpo, sobre una mata al pie")
def _(L, i, t):
    fase = 2 * np.pi * t
    cosas = []
    for j in range(10):
        k = (t + j / 10) % 1
        q = fase * 2 + j * 2.4 + k * 5
        cosas.append((np.sin(q), 17 * np.cos(q) * (0.75 + 0.3 * k), 5 + 38 * k, k, j, q))
    for prof, x, y, k, j, q in sorted(cosas):  # las de atrás primero
        g = np.sin(np.pi * k) ** 0.5 * (0.75 if prof < 0 else 1.0)
        if j % 3 == 2:
            petalito(L, x, y, 4.6 * g, q, 1 if prof > 0 else 3)
        else:
            hoja(L, x, y, q * 0.7 + 1, 14 * g, 4.4 * g, claro=0 if prof > 0 else 1)
    for j in range(7):  # la mata del pie
        ang = 150 - j * 20
        hoja(L, (j - 3) * 4.2, 1, np.radians(ang + 5 * np.sin(fase + j)), 10 + 2 * (j % 2), 2.8, claro=0.5)
    L.quita(L.Y < 1)
    L.limpia()


@estampa("EstJunglaQueda", modo="ciclo", n=24, amplia=4, nota="una flor chica en su tallo, con dos hojas, que se mece")
def _(L, i, t):
    fase = 2 * np.pi * t
    mece = 1.3 * np.sin(fase)
    hoja(L, 0, 1.5, np.radians(155), 8, 2.6)
    hoja(L, 0, 1.5, np.radians(25), 8, 2.6)
    linea(L, (0, 1), (mece, 13), 1.5, 1.2, 5, E)
    linea(L, (0, 1), (mece, 13), 0.7, 0.6, 3, E)
    flor(L, mece, 14.5, 7.6 + 0.4 * np.sin(fase * 2), 1.0, 0.3 + 0.12 * np.sin(fase), 5)
    L.quita(L.Y < 1)


@estampa("EstJunglaBola", modo="ciclo", n=48, amplia=2, nota="el capullo que vuela: punta de espina verde por delante (abajo del cuadro), abrazado por dos hojas y con pétalos atrás")
def _(L, i, t):
    fase = 2 * np.pi * t
    x0, y0 = 0.0, 6.0
    for j in range(5):  # pétalos que deja
        k = (t * 2 + j * 0.2) % 1
        petalito(L, (-9, 8, -3, 5, 0)[j] * (0.5 + 0.6 * k), y0 + 24 + 18 * k, 3.2 * (1 - k) ** 0.5, j + fase, 1 if j % 2 else 2)
    for lado in (-1, 1):  # dos hojas que lo siguen, meciéndose
        a = np.radians(90 + lado * (34 + 8 * np.sin(fase * 2 + lado)))
        hoja(L, x0 + lado * 3, y0 + 14, a, 22, 5.2)
    # el capullo: gota fucsia cerrada, punta abajo
    v = np.clip((L.Y - y0) / 24, 0, 1)
    ancho = 8.6 * np.sin(np.pi * v ** 0.62) ** 0.8 * (1 + 0.05 * np.sin(fase * 2))
    u = L.X / np.maximum(ancho, 1e-3)
    si = (L.Y > y0) & (L.Y < y0 + 24) & (np.abs(u) < 1)
    L.pon((L.Y > y0 - 1) & (L.Y < y0 + 25) & (np.abs(L.X) < ancho + 1), 5, F)
    L.pon(si, franjas(u, (-0.55, -0.1, 0.5), (2, 3, 3.6), 4.4), F)
    L.pon(si & (np.abs(np.abs(u) - 0.42 - 0.2 * v) < 0.08), 4.6, F)  # donde montan los pétalos
    L.pon(si & (np.hypot((u + 0.45) / 0.2, (v - 0.6) / 0.16) < 1), 1, F)
    tira(L, [(0, y0 - 5), (-2.6, y0 + 3), (2.6, y0 + 3), (0, y0 - 5)], [0, 0.9, 0.9, 0], 1, E)  # la espina
    linea(L, (0, y0 - 4.5), (0, y0 + 4), 0.6, 2.8, 2, E)
    linea(L, (-0.5, y0 - 3), (-0.5, y0 + 3), 0.4, 0.8, 0, E)
    L.limpia()
    L.contorno(E)


@estampa("EstJunglaOnda", n=128, amplia=1, nota="aro de hojas que corre por el piso con pétalos fucsia por dentro, visto desde arriba")
def _(L, i, t):
    r, a, k, R, W = aro_que_corre(L, i, 22.0)
    n = 18
    u = (a / (2 * np.pi) * n) % 1
    punta = np.sin(np.pi * u) ** 0.7  # cada hoja: lomo redondo
    fuera = R + W * (0.05 + 0.6 * punta)
    dentro = R - W * 0.34
    si = (r < fuera) & (r > dentro)
    q = (r - dentro) / np.maximum(fuera - dentro, 1e-3)
    if t > 0.5:
        si &= ruido(L.X * 0.13, L.Y * 0.13, 5) > suave(0.5, 1.05, t) * 0.9
    tono = np.where(u < 0.5, 2, 3) + (q < 0.3) * 1.0
    tono = np.where(np.abs(u - 0.5) < 0.07, 0.6, tono)
    L.pon(si, tono + 1.4 * suave(0.6, 1, t), E)
    L.limpia()
    L.contorno(E)
    g = np.random.RandomState(4)
    m = 14
    for j in range(m):  # pétalos por dentro
        b = (j + 0.5) / m * 2 * np.pi
        f = R - W * 0.34 - 4
        if f > 6 and t < 0.9:
            petalito(L, np.cos(b) * f, L.n / 2 + np.sin(b) * f, 3.4 * (1 - 0.6 * t), b + 1.57, 1 if j % 2 else 2)


@estampa("EstJunglaSello", modo="fija", n=128, amplia=4, nota="el mandala de la selva: dieciséis hojas por fuera, un aro de enredadera, ocho pétalos fucsia redondos y el corazón de oro; visto desde arriba")
def _(L, i, t):
    cy = L.n / 2
    x, y = L.X, L.Y - cy
    r, a = np.hypot(x, y), np.arctan2(y, x)
    for j in range(16):  # las hojas de afuera
        q = (j + 0.5) / 16 * 2 * np.pi
        hoja(L, np.cos(q) * 43, cy + np.sin(q) * 43, q, 20, 6.4, claro=0 if j % 2 else 0.6)
    L.pon((r >= 37.5) & (r <= 45.5), 5, E)
    L.pon((r >= 39) & (r <= 44), 4, E)
    L.pon(np.abs(r - 41.5 - 1.5 * np.sin(a * 16)) < 0.9, 1.5, E)  # la enredadera
    for j in range(16):
        q = j / 16 * 2 * np.pi
        disco(L, np.cos(q) * 41.5, cy + np.sin(q) * 41.5, 1.5, 2, F)
    L.pon(r < 37.5, 5, E)
    L.pon(r < 36, 4, E)
    for j in range(8):  # ocho pétalos redondos
        q = j / 8 * 2 * np.pi
        petalo(L, np.cos(q) * 7, cy + np.sin(q) * 7, q, 28, 10.5, tono=0 if j % 2 else 0.5)
    disco(L, 0, cy, 10.5, 5, F)
    disco(L, 0, cy, 9.3, 3, O)
    disco(L, 0, cy, 7, 2, O)
    for j in range(9):
        q = j / 9 * 2 * np.pi
        disco(L, np.cos(q) * 5, cy + np.sin(q) * 5, 1.1, 0, O)
    disco(L, 0, cy, 2.2, 1, O)
    L.contorno(E)


@estampa("EstJunglaHuella", modo="fija", n=96, amplia=5, nota="la mancha de selva que queda: hoja honda con orilla clara de pasto, enredadera y siete flores chicas; vista desde arriba")
def _(L, i, t):
    cy = L.n / 2
    x, y = L.X, L.Y - cy
    r, a = np.hypot(x, y), np.arctan2(y, x)
    orilla = 33 + 3 * np.sin(a * 3 + 1) + 2.2 * np.sin(a * 5 + 2.5)
    pasto = np.abs(((a / (2 * np.pi) * 34) % 1) - 0.5) * 2  # briznas en la orilla
    fuera = orilla + 5.5 * (1 - pasto) ** 1.3
    L.pon(r < fuera, 2, E)
    L.pon(r < orilla, 3, E)
    L.pon(r < orilla - 3, np.where(ruido(x * 0.12, y * 0.12, 4) > 0.5, 4, 5), E)
    L.pon((r < orilla - 3) & (np.abs(r - 18 - 2.2 * np.sin(a * 7)) < 0.9), 2, E)  # la enredadera
    g = np.random.RandomState(31)
    for j in range(7):
        q = j / 7 * 2 * np.pi + g.uniform(-0.25, 0.25)
        f = (0, 22, 13, 24, 11, 25, 16)[j] if j else 0
        flor(L, np.cos(q) * f, cy + np.sin(q) * f, g.uniform(6.5, 8.5) if j else 9.5, 1, g.uniform(0, 1), 5, tono=0 if j % 2 else -0.6)
    for j in range(6):
        q = (j + 0.5) / 6 * 2 * np.pi
        hoja(L, np.cos(q) * 27, cy + np.sin(q) * 27, q + 1.2, 9, 2.8, claro=-0.5)
    L.contorno(E, 6)


@estampa("EstJunglaBocanada", n=32, amplia=4, nota="un puñado de pétalos y una hoja que se abren girando y caen")
def _(L, i, t):
    y0 = L.n * 0.5
    k = np.clip(t * 1.08, 0, 1)
    s = 1 - (1 - k) ** 2.2
    if t < 0.2:
        disco(L, 0, y0, 6 * (1 - t * 3), 1, F)
    for j in range(7):
        a = j / 7 * 2 * np.pi + 0.4
        d = 2 + 10.5 * s * (0.75 + 0.25 * (j % 3))
        xx, yy = np.cos(a) * d, y0 + np.sin(a) * d - 3 * k * k
        if j == 3:
            hoja(L, xx, yy, a + k * 4, 8.5 * (1 - k * 0.6), 2.6 * (1 - k * 0.5))
        else:
            petalito(L, xx, yy, 4.4 * (1 - k) ** 0.6 + 0.4, a + k * (5 if j % 2 else -5), 1 if j % 2 else 2)


@estampa("EstJunglaEstela", n=32, amplia=4, nota="un pétalo que gira y se achica: la cola de lo que vuela")
def _(L, i, t):
    y0, q = L.n / 2, (1 - t) ** 0.7
    petalito(L, 0, y0, 9.5 * q, 0.4 + t * 5, 1 if t < 0.5 else 2)
    if 0.2 < t < 0.9:
        petalito(L, 7 * t, y0 - 9 * t, 3.0 * q, t * 8, 2)


@estampa("EstJunglaLluvia", n=128, amplia=1, nota="la ráfaga de pétalos: cruza el cuadro de izquierda a derecha en una cinta que ondula, con hojas sueltas")
def _(L, i, t):
    g = np.random.RandomState(40)
    cosas = []
    for j in range(64):
        fila, tarda, vel, tam, giro = g.uniform(-1, 1), g.uniform(0, 0.42), g.uniform(0.9, 1.3), g.uniform(3.4, 6.4), g.uniform(0, 6)
        k = (t - tarda) * vel / 0.58
        if not 0 <= k <= 1:
            continue
        x = -58 + 116 * k
        y = 64 + fila * 30 * (0.45 + 0.55 * np.sin(np.pi * k)) + 13 * np.sin(k * 6 + fila * 3) - 10 * k
        cosas.append((tam * min(1.0, np.sin(np.pi * k) * 3.5), x, y, giro + k * 9, j))  # nacen y se apagan lejos de la orilla del cuadro
    for tam, x, y, giro, j in sorted(cosas):  # los grandes encima
        if j % 6 == 0:
            hoja(L, x, y, giro, tam * 2.3, tam * 0.7)
        else:
            petalito(L, x, y, tam, giro, (1, 2, 3)[j % 3])
