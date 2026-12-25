# Estampas de la lanza: una falange de luz. Hojas grandes de laurel (media cara de oro, media en sombra violeta) con banderines de dos puntas:
# brotan del piso con la punta al cielo, caen en diagonal como lluvia, y la estocada es una punta de flecha con dos alas de luz detrás.
import numpy as np
from estampas_base import *

E = "Lanza"


def banderin(L, x, y, fx, fy, largo, ancho, fase, onda=1.0):
    """La tela violeta cosida en (x, y) que se va hacia (fx, fy): ondea y acaba partida en dos puntas."""
    if largo < 2 or ancho < 0.8:
        return
    n = max(np.hypot(fx, fy), 1e-6)
    fx, fy = fx / n, fy / n
    dx, dy = L.X - x, L.Y - y
    a, b = dx * fx + dy * fy, -dx * fy + dy * fx
    s = np.clip(a / largo, 0, 1)
    c = onda * ancho * 0.6 * np.sin(s * 5.2 - fase) * s
    h = ancho * (1 - 0.18 * s)
    e = np.abs(b - c)
    si = (a >= 0) & (a <= largo) & (e < h)
    si &= ~((s > 0.58) & (e < h * (s - 0.58) / 0.42 * 0.95))  # el corte entre las dos puntas
    pliegue = np.sin(s * 5.2 - fase + 0.9)
    L.pon(si, np.where(pliegue > 0.35, 3, np.where(pliegue < -0.45, 5, 4)), E)
    L.pon(si & (a < 1.5), 2, E)  # el cosido de oro junto al asta


def lanza(L, x, y, ang, largo, w=3.2, hoja=0.3, band=None, desde=0.0, corta=0.0, luz=False, fino=1.1):
    """Una lanza con el cabo en (x, y) que apunta hacia `ang`: asta fina, anillo de oro y hoja de laurel con nervio (una mitad de oro
    y la otra en sombra violeta; blanco sólo el filo y la punta). band = (dónde va de 0 a 1, fase, largo, ancho, (fx, fy)).
    `desde`: de qué parte en adelante se pinta (para deshacerla desde el cabo); `corta`: pixeles de la punta que no se pintan (enterrada)."""
    if largo < 4:
        return
    ca, sa = np.cos(ang), np.sin(ang)
    dx, dy = L.X - x, L.Y - y
    u, v = dx * ca + dy * sa, -dx * sa + dy * ca
    j = largo * (1 - hoja)
    if band and band[0] >= desde:
        qb_, fase, lb, wb, (fx, fy) = band
        banderin(L, x + ca * largo * qb_, y + sa * largo * qb_, fx, fy, lb, wb, fase)
    vivo = (u >= largo * desde) & (u <= largo - corta)
    asta = vivo & (u >= 0) & (u <= j) & (np.abs(v) <= fino)
    L.pon(asta, np.where(v > 0, 1, 3) if not luz else 0, E)
    qb = np.clip((u - j) / max(largo - j, 1e-3), 0, 1)
    perfil = np.where(qb < 0.36, (qb / 0.36) ** 0.7, ((1 - qb) / 0.64) ** 0.85)
    m = w * perfil
    hj = vivo & (u >= j) & (np.abs(v) < m)
    if luz:
        L.pon(hj, 0, E)
        return
    tono = np.where(v > 0, np.where(v < m * 0.5, 1, 2), np.where(-v < m * 0.5, 3, 4))
    tono = np.where((v > 0) & (v > m - 1.0), 0, tono)  # el filo
    tono = np.where(qb > 0.86, 0, tono)  # la punta
    L.pon(hj, tono, E)
    L.pon(hj & (np.abs(v) < 0.5) & (qb > 0.06) & (qb < 0.8), 2, E)  # el nervio
    anillo = vivo & (np.abs(u - j) < 1.3) & (np.abs(v) < w * 0.5 + 0.8)
    L.pon(anillo, np.where(v > 0, 1, 2), E)


def rombo(L, x, y, r, tono, alto=1.6):
    if r < 0.5:
        return
    L.pon(np.abs(L.X - x) / r + np.abs(L.Y - y) / (r * alto) <= 1, tono, E)


def chispa(L, x, y, r):
    """El destello de la punta: un rombo claro con su orilla de oro."""
    rombo(L, x, y, r, 2, 1.5)
    rombo(L, x, y, r * 0.55, 0, 1.5)


def aguja(L, x, y, a, desde, hasta, ancho, violeta=False):
    """Un rayo recto: de oro con corazón claro, o violeta."""
    t3 = (5, 4, 3) if violeta else (3, 2, 0)
    if hasta - desde < 2 or ancho < 0.5:
        return
    dx, dy = L.X - x, L.Y - y
    u, v = dx * np.cos(a) + dy * np.sin(a), np.abs(-dx * np.sin(a) + dy * np.cos(a))
    q = (u - desde) / (hasta - desde)
    m = np.where(q < 0.3, q / 0.3, (1 - q) / 0.7)
    for k, g in ((t3[0], 1.0), (t3[1], 0.68), (t3[2], 0.3)):
        L.pon((q > 0) & (q < 1) & (v < ancho * (m - 1 + g)), k, E)


def clavada(L, x, y, incl, largo, tl, w=3.0, cae_t=0.2, va=0.0, luz0=True, hoja=0.44):
    """Una lanza que cae del cielo y se clava en (x, y) con la hoja abajo. `tl`: su tiempo (menos de 0 = no ha salido; hasta `cae_t` cae;
    luego vibra clavada). `incl`: grados que se recuesta. `va` 0..1: se deshace desde el cabo. Devuelve si ya está clavada."""
    if tl < 0 or va >= 1:
        return False
    cayendo = tl < cae_t
    tiembla = 0 if cayendo else 3.5 * np.sin((tl - cae_t) * 46) * np.exp(-(tl - cae_t) * 9)
    ang = np.radians(-90 - incl - tiembla)
    d = np.array([np.cos(ang), np.sin(ang)])
    entierra = 2.0 + largo * 0.02
    lejos = (1 - tl / cae_t) ** 1.2 * 80 if cayendo else 0
    cabo = np.array([x, y]) + d * entierra - d * largo - d * lejos
    if cayendo:  # el banderín, estirado hacia atrás como cola de cometa
        band = (0.1, tl * 40, largo * 0.42, largo * 0.07, (-d[0], -d[1]))
    else:
        band = (0.16, tl * 14, largo * 0.25, largo * 0.07, (1.0, -0.3 - 0.2 * np.sin(tl * 9)))
    lanza(L, cabo[0], cabo[1], ang, largo, w, hoja, band, desde=va, corta=0 if cayendo else entierra, luz=cayendo and luz0 and tl < cae_t * 0.5)
    if va > 0:  # donde se va deshaciendo, rombos
        p = cabo + d * largo * va
        rombo(L, p[0] + 2 * np.sin(va * 20), p[1] + 2, 1.8, 0 if va < 0.5 else 2)
        rombo(L, p[0] - 3, p[1] + 6 + 4 * va, 1.3, 3)
    if not cayendo and tl < cae_t + 0.22:  # el destello plano al clavarse
        k = 1 - (tl - cae_t) / 0.22
        r = largo * 0.16 * (1.4 - 0.6 * k)
        for s_ in (-1, 1):  # dos rayitas a ras de piso y la chispa
            linea(L, (x + s_ * 2, y), (x + s_ * r, y + 0.5), 1.0 * k + 0.4, 0.4, 2, E)
        chispa(L, x, y + 2, 1 + 2.6 * k)
    return not cayendo


@estampa("EstLanzaEstalla", amplia=2, nota="el golpe de la punta: filos de oro y de violeta, desiguales, que salen de un rombo de luz y se van")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    if i <= 1:
        return fogonazo(L, i, x0, y0, E, puntas=9)
    g = np.random.RandomState(6)
    abre = 1 - (1 - np.clip((t - 0.05) / 0.4, 0, 1)) ** 2.4
    c = 1 - suave(0.3, 0.98, t)
    if t < 0.4:  # la nube violeta de picos que queda atrás
        k = 1 - suave(0.18, 0.42, t)
        estrella(L, x0, y0, 14 + 9 * abre, 8 * k + 1, 17, 0.3, 5, E, 0.4)
        estrella(L, x0, y0, 11 + 8 * abre, 6.5 * k + 1, 17, 0.3, 4, E, 0.4)
    for j, l in enumerate((31, 17, 23, 14, 30, 19, 25, 15, 31, 16, 21, 18, 28)):
        a = j / 13 * 2 * np.pi + 0.21 + g.uniform(-0.09, 0.09)
        largo = l * (0.55 + 0.45 * abre)
        sale = largo * 0.8 * suave(0.28, 1, t)
        aguja(L, x0, y0, a, 1 + sale, largo + sale * 0.12, (5.6 if j % 2 == 0 else 4.4) * c ** 0.7, violeta=j % 2 == 1)
    if t < 0.42:
        k = 1 - t / 0.42
        rombo(L, x0, y0, 9 * k + 2, 2, 1.25)
        rombo(L, x0, y0, 6.5 * k + 1, 0, 1.25)
    L.limpia()
    L.contorno(E)
    for j in range(8):
        a, v = g.uniform(0, 2 * np.pi), g.uniform(16, 29)
        k = np.clip((t - 0.1 - 0.02 * j) / 0.8, 0, 1)
        if 0 < k < 1:
            rombo(L, x0 + np.cos(a) * v * (1 - (1 - k) ** 2), y0 + np.sin(a) * v * (1 - (1 - k) ** 2) + 3 * k, 2.4 * (1 - k) + 0.6, (2, 3)[j % 2] if k > 0.4 else 0)


@estampa("EstLanzaBrota", amplia=2, nota="tres lanzas que salen del piso, la de en medio alta y las otras abiertas, con sus banderines; al final se quiebran; abajo del cuadro es el piso")
def _(L, i, t):
    crece = 1 - (1 - np.clip((t + 0.05) / 0.18, 0, 1)) ** 3
    rompe = suave(0.68, 1.0, t)
    fase = t * 16
    for j, (x, a, l, w) in enumerate(((-6, 110, 47, 5.8), (6, 70, 47, 5.8), (0, 90, 61, 7.2))):
        f = np.clip(crece * 1.25 - 0.06 * (2 - j), 0, 1)
        if f > 0.08:
            q = np.radians(a)
            ll = l * f
            band = (0.48, fase + j * 1.7, (12, 12, 15)[j] * f, (3.8, 3.8, 4.8)[j], ((-1, 1, 1)[j], -0.35)) if f > 0.6 else None
            lanza(L, x - np.cos(q) * 4, 0.5 - np.sin(q) * 4, q, ll + 4, w, (0.4 * l) / (ll + 4), band, luz=i == 0, fino=1.4)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 20, 5, 40, 14, 22)
    if t < 0.4:  # la luz del pie
        k = 1 - t / 0.4
        for a, l in ((8, 17), (172, 17)):
            aguja(L, 0, 1, np.radians(a), 2, l * (1.3 - 0.5 * k), 2.4 * k)
        disco(L, 0, 0, 8 * k, 1, E, aplasta=0.5)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    for j, (x, y) in enumerate(((0, 58), (-18, 41), (18, 41))):
        k = (t * 3 + j * 0.31) % 1
        if 0.14 < t < 0.66 and k < 0.5:
            chispa(L, x, y, 1 + 2.4 * np.sin(k * 2 * np.pi))
    g = np.random.RandomState(8)
    for j in range(8):  # rombos al quebrarse
        k = np.clip((t - 0.68) / 0.32, 0, 1)
        if 0 < k < 1:
            x, y = g.uniform(-18, 18), g.uniform(10, 54)
            rombo(L, x * (1 + 0.4 * k), y + 8 * k, 2.6 * (1 - k) + 0.5, (0, 2, 3)[j % 3])


def fina(a, t):
    u = a * 7
    return np.clip(1 - np.abs((u % 1) * 2 - 1) * 2.2, 0, 1) * (0.4 + 0.6 * ruido(np.floor(u) * 0.6, 0.2, 3))


@estampa("EstLanzaTajo", amplia=2, nota="el barrido de la lanza: media luna delgada, filo claro, velo de oro y bastante violeta, con rombos en la cola")
def _(L, i, t):
    m = medialuna(L, t, fina, grueso=0.46)
    si, d, s = m["si"], m["d"], m["s"]
    tono = np.where(d < 0.12, 0, np.where(d < 0.26, 1, np.where(d < 0.42, 2, np.where(d < 0.66, 3, 4))))
    L.pon(si, tono + 2.6 * (1 - s) ** 1.4 * (d > 0.12), E)
    L.limpia()
    L.contorno(E)
    g = np.random.RandomState(4)
    for j in range(6):
        q = g.uniform(0.05, 0.85)
        k = (m["cabeza"] - q) * 2.4
        if 0 < k < 1 and t > 0.06:
            x, y = m["punta"](q, 1.1 + 0.16 * k)
            rombo(L, x, y + 2 * k, 2.6 * (1 - k) + 0.5, 0 if k < 0.4 else (2, 3)[j % 2])
    if 0.03 < t < 0.5:
        x, y = m["punta"](m["cabeza"] - 0.02, 0.98)
        chispa(L, x, y, 3.6 * (1 - t))


@estampa("EstLanzaPunzada", amplia=2, nota="la estocada como la ve quien juega: la hoja arriba (lejos) y detrás dos alas de luz que se abren hacia abajo, con el hueco para quien la da; blanco y oro por dentro, jirones violeta por fuera")
def _(L, i, t):
    va = 1 - (1 - np.clip((t + 0.05) / 0.17, 0, 1)) ** 2.2
    fin = suave(0.42, 1.0, t)
    yb = 6 + 28 * va + 1.5 * t  # el pie de la hoja
    lado = np.where(L.X < 0, 0.37, 0.0)
    largo = yb + 1
    u = (yb + 3 - L.Y) / largo  # 0 junto a la hoja, 1 en la cola
    q = np.clip(u, 0, 1)
    ax = np.abs(L.X)
    sierra = (q * 3.0 - t * 3.0 + lado) % 1  # picos que miran hacia atrás
    ancho = (12.5 * (1 - q) ** 0.5 + 1.0) * (1 - 0.72 * fin)
    c = 1.5 + 23.5 * q ** 1.45 * (0.55 + 0.45 * va)  # por dónde va cada ala
    dentro, fuera = c - ancho * 0.30, c + ancho * (0.36 + 0.78 * sierra ** 1.3 * np.clip(q * 5, 0, 1))
    d = (ax - dentro) / np.maximum(fuera - dentro, 1e-3)
    si = (u > 0) & (u < 1 - 0.55 * fin) & (d > 0) & (d < 1)
    if fin > 0:
        si &= ruido(L.X * 0.28, L.Y * 0.16 + t * 7, 4) > fin * 1.05 - 0.12
    tono = np.where(d < 0.15, 0, np.where(d < 0.32, 1, np.where(d < 0.47, 2, np.where(d < 0.72, 3, 4))))
    L.pon(si, tono + 1.6 * fin * (d > 0.2) + 0.9 * (q > 0.72), E)
    k = 1 - 0.75 * suave(0.6, 1.0, t)
    lanza(L, 0.0, yb - 7 * k, np.pi / 2, 34 * k, 8.8 * k, 0.8, None, luz=i == 0, fino=1.6)
    L.quita(L.Y < 1)
    if t > 0.72:
        L.quita(ruido(L.X * 0.4, L.Y * 0.4, 6) < suave(0.72, 1.02, t) * 1.05)
    L.limpia()
    L.contorno(E)
    if 0.08 < t < 0.5:
        chispa(L, 0, min(yb + 25, 59), 5.0 * (1 - (t - 0.08) / 0.42))
    g = np.random.RandomState(5)
    for j in range(8):  # rombos que se quedan atrás
        s_, q0 = (-1, 1)[j % 2], g.uniform(0.25, 0.9)
        e = np.clip((t - 0.1 - 0.03 * j) / 0.7, 0, 1)
        if 0 < e < 1:
            rombo(L, s_ * (6 + 25 * q0 ** 1.35 + 5 * e), yb * (1 - q0) + 3 - 4 * e, 2.4 * (1 - e) + 0.5, (0, 2, 3)[j % 3])


@estampa("EstLanzaAlza", amplia=2, nota="una lanza que brota del piso con la punta al cielo, recostada hacia la derecha, y su banderín; tiembla, y al final se quiebra; abajo del cuadro es el piso")
def _(L, i, t):
    sale = 1 - (1 - np.clip((t + 0.05) / 0.16, 0, 1)) ** 3
    a = np.radians(90 - 12 - 4 * np.sin(t * 55) * np.exp(-t * 11))
    d = np.array([np.cos(a), np.sin(a)])
    largo = 62.0
    cabo = np.array([-7.0, -4.0]) - d * (1 - sale) * largo * 0.9
    band = (0.5, t * 15, 17.0, 5.2, (-1.0, -0.28)) if sale > 0.55 else None
    lanza(L, cabo[0], cabo[1], a, largo, 7.6, 0.42, band, luz=i == 0, fino=1.6)
    rompe = suave(0.7, 1.0, t)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, 24, 9, 34, 13, 20)
    if t < 0.42:  # la luz del pie
        k = 1 - t / 0.42
        for b, l in ((9, 20), (171, 18), (38, 12), (146, 11)):
            aguja(L, -7, 0.5, np.radians(b), 1, l * (1.3 - 0.5 * k), 4.6 * k)
        disco(L, -7, 0, 8 * k, 0, E, aplasta=0.5)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    g = np.random.RandomState(8)
    for j in range(6):
        k = np.clip((t - 0.04 - 0.03 * j) / 0.6, 0, 1)
        if 0 < k < 1:
            rombo(L, -7 + g.uniform(-17, 19) * (0.3 + 0.7 * k), 3 + 30 * k * g.uniform(0.5, 1.1), 2.5 * (1 - k) + 0.5, (0, 2, 3)[j % 3])


LLUVIA = [  # x, piso, largo, cuándo sale
    (-32, 13, 34, 0.02), (-10, 13, 34, 0.16), (15, 13, 34, 0.09), (31, 12, 34, 0.26),
    (-22, 8, 40, 0.22), (4, 8, 40, 0.05), (25, 7, 40, 0.34),
    (-36, 3, 47, 0.3), (-8, 2, 47, 0.38), (14, 3, 47, 0.18),
]


@estampa("EstLanzaLluvia", n=96, amplia=1, nota="una tanda entera: diez lanzas en diagonal que llegan una tras otra a tres fondos, se clavan con su chispa y se quedan con el banderín al aire; abajo del cuadro es el piso")
def _(L, i, t):
    va = suave(0.74, 1.0, t)
    for j, (x, y, l, nace) in enumerate(LLUVIA):
        clavada(L, x, y, 14.0, l, t - nace, w=3.0 + l * 0.048, cae_t=0.13, va=np.clip(va * 1.2 - 0.02 * j, 0, 1), luz0=False)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)


@estampa("EstLanzaAura", modo="ciclo", n=48, amplia=2, nota="dos lanzas cruzadas a la espalda con sus banderines ondeando; el cruce queda detrás del cuerpo")
def _(L, i, t):
    fase = 2 * np.pi * t
    for s in (-1, 1):
        a = np.radians(90 - s * 27)
        lanza(L, -s * 10, 1.0, a, 46 + 1.2 * np.sin(fase + s), 3.6, 0.3, (0.6, fase * 2 + s, 13, 4.2, (s, -0.3)))
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    for j in range(5):
        k = (t + j / 5) % 1
        rombo(L, (-20, 15, -7, 21, 4)[j], 4 + 40 * k, 2.2 * np.sin(np.pi * k), (0, 3, 2)[j % 3])


@estampa("EstLanzaOnda", n=128, amplia=1, nota="aro delgado de luz con puntas de lanza hacia afuera, que corre por el piso; visto desde arriba")
def _(L, i, t):
    r, a, k, R, W = aro_que_corre(L, i, 20.0)
    n = 16
    u = (a / (2 * np.pi) * n) % n
    j = np.floor(u).astype(int) % n
    f = np.abs((u % 1) * 2 - 1)
    punta = np.clip(1 - f * 3.2, 0, 1) * np.where(j % 2 == 0, 1.0, 0.6)
    fuera = R + W * (0.1 + 0.85 * punta)
    dentro = R - W * 0.26
    si = (r < fuera) & (r > dentro)
    q = (r - dentro) / np.maximum(fuera - dentro, 1e-3)
    if t > 0.5:
        si &= ruido(L.X * 0.12, L.Y * 0.12, 5) > suave(0.5, 1.05, t) * 0.9
    en_aro = r < R + W * 0.1
    L.pon(si, np.where(en_aro, np.where(r < R - W * 0.12, 4, np.where(r < R - W * 0.02, 2, 0)), np.where(f < 0.08, 1, np.where(q < 0.55, 2, 3))) + 2 * suave(0.45, 1, t), E)
    L.contorno(E)
    brasas(L, t, 7, 18, 54, E, 0, L.n / 2, cae=0)


@estampa("EstLanzaSello", modo="fija", n=128, amplia=4, nota="el sello de la lanza: aros finos, símbolos de las ruinas y ocho hojas de lanza que apuntan al centro; visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r = np.hypot(x, y)

    def aro(r0, r1, tono):
        L.pon((r >= r0) & (r <= r1), tono, E)
    for j in range(32):
        q = j / 32 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q), -x * np.sin(q) + y * np.cos(q)
        l = 63.5 if j % 2 == 0 else 60
        L.pon((u > 56) & (u < l) & (np.abs(v) < 1.4 * (l - u) / (l - 56) + 0.4), 2 if j % 2 == 0 else 4, E)
    aro(55, 57, 4); aro(53, 55, 1); aro(51.6, 53, 4)
    aro(37.5, 39, 4); aro(36, 37.5, 2); aro(34.8, 36, 5)
    for j in range(12):
        q = (j + 0.5) / 12 * 2 * np.pi
        u, v = x * np.cos(q) + y * np.sin(q) - 45, -x * np.sin(q) + y * np.cos(q)
        si, sj = np.floor(v / 1.15 + 3.5).astype(int), np.floor(u / 1.15 + 3.5).astype(int)
        ok = (si >= 0) & (si < 7) & (sj >= 0) & (sj < 7)
        L.pon(ok & (SIGNOS[(j * 3 + 2) % 8][np.clip(sj, 0, 6), np.clip(si, 0, 6)] == 1), 1 if j % 2 else 3, E)
    for j in range(8):
        q = j / 8 * 2 * np.pi + np.pi / 8
        lanza(L, np.cos(q) * 33, L.n / 2 + np.sin(q) * 33, q + np.pi, 24, 3.6, hoja=0.8)
    aro(5.5, 7, 2); aro(4.4, 5.5, 4)
    L.pon(r < 2.4, 0, E)
    L.contorno(E, 5)


@estampa("EstLanzaHuella", modo="fija", n=96, amplia=5, nota="donde se clavó: un hueco en rombo que todavía brilla y siete grietas de luz, sobre una quemada chica de orilla rota; visto desde arriba")
def _(L, i, t):
    x, y = L.X, L.Y - L.n / 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    g = np.random.RandomState(17)
    picos = 13
    u = (a / (2 * np.pi) * picos) % picos
    j = np.floor(u).astype(int)
    largo = g.uniform(17, 34, picos)
    f = np.abs((u % 1) * 2 - 1)
    orilla = 13 + (largo[j] - 13) * np.clip(1 - f * 1.25, 0, 1)
    m = ruido(x * 0.16 + 3, y * 0.16, 5)
    L.pon(r < orilla, np.where(m > 0.55, 5, 6), E)
    for q in range(7):
        ang = q / 7 * 2 * np.pi + 0.4 + g.uniform(-0.22, 0.22)
        l = g.uniform(32, 45)
        pts = quebrado((np.cos(ang) * 6, L.n / 2 + np.sin(ang) * 6), (np.cos(ang) * l, L.n / 2 + np.sin(ang) * l), 7, 2.3, 60 + q)
        c = pts[3]
        fin = (c[0] + np.cos(ang + (0.6, -0.6)[q % 2]) * 13, c[1] + np.sin(ang + (0.6, -0.6)[q % 2]) * 13)
        for w, tono in ((2.7, 5), (1.7, 4), (0.9, 2)):
            for b in range(len(pts) - 1):
                k = b / (len(pts) - 1)
                linea(L, pts[b], pts[b + 1], w * (1 - 0.5 * k), w * (0.85 - 0.5 * k), tono, E)
            linea(L, c, fin, w * 0.6, 0.35, tono, E)
    rombo(L, 0, L.n / 2, 11, 2, 1.25)
    rombo(L, 0, L.n / 2, 9, 4, 1.25)
    rombo(L, 0, L.n / 2, 7, 6, 1.25)
    L.contorno(E, 6)


@estampa("EstLanzaBocanada", n=32, amplia=4, nota="un soplo violeta del que salen astillas de luz hacia afuera: colas y golpes chicos")
def _(L, i, t):
    y0 = L.n * 0.48
    humo(L, t, 27, y0, [(1, E, 3.0, 5.4)], n=5, radio=4.6, abre=6.6, sube=2.5)
    if t < 0.18:
        rombo(L, 0, y0, 6.5 * (1 - t * 2.4), 0, 1.2)
    g = np.random.RandomState(19)
    k = np.clip(t * 1.12, 0, 1)
    s = 1 - (1 - k) ** 2
    for j in range(7):
        a, v = j / 7 * 2 * np.pi + g.uniform(-0.3, 0.3), g.uniform(8, 12)
        l = (7.5 if j % 2 else 5.5) * (1 - k) ** 0.6
        if k < 1:
            aguja(L, 0, y0 + 2 * k, a, v * s * 0.8, v * s * 0.8 + l, 2.6 * (1 - 0.5 * k), violeta=j % 3 == 2)
    L.limpia()
    L.contorno(E, 6)


def gigante(L, t, luz=False):
    """La lanza gigante, clavada de punta: hoja ancha con media cara en sombra y líneas grabadas, collar de oro, asta y un banderín grande."""
    X, Y = L.X, L.Y
    alto, w = 46.0, 11.5
    q = np.clip((Y - 1) / alto, 0, 1)
    perfil = np.where(q < 0.66, (q / 0.66) ** 0.85, ((1 - q) / 0.34) ** 0.7)
    hoja = (Y >= 1) & (Y <= 1 + alto) & (np.abs(X) < w * perfil)
    asta = (Y > 44) & (np.abs(X) < 2.2)
    if not luz:
        banderin(L, 1.5, 70, 1.0, -0.16 - 0.1 * np.sin(t * 20), 31, 8.5, t * 22)
    L.pon((Y >= 0) & (Y <= 2 + alto) & (np.abs(X) < w * perfil + 1.5), 5, E)
    if luz:
        L.pon(hoja | asta, 0, E)
        return
    L.pon(asta, np.where(X < -0.4, 1, np.where(X < 0.9, 2, 4)), E)
    L.pon(asta & ((Y - 50) % 11 < 2.0) & (Y > 58), 5, E)  # amarres del asta
    m = w * perfil
    tono = np.where(X < 0, np.where(-X > m - 1.6, 0, np.where(-X > m * 0.45, 2, 1)), np.where(X > m - 1.8, 5, np.where(X > m * 0.45, 4, 3)))
    L.pon(hoja, tono, E)
    L.pon(hoja & (Y < 6), 0, E)
    L.pon(hoja & (np.abs(X) < 0.8), 2, E)  # el nervio
    for y0 in (17, 24):  # líneas grabadas, en punta de flecha
        v = np.abs(Y - y0 - np.abs(X) * 0.9) < 0.8
        L.pon(hoja & v & (np.abs(X) > 1.5) & (np.abs(X) < m - 2.4), np.where(X < 0, 3, 5), E)
    L.pon(np.abs(X) / 3.4 + np.abs(Y - 34) / 7.5 <= 1, 5, E)  # la gema
    L.pon(np.abs(X) / 2.2 + np.abs(Y - 34) / 5.6 <= 1, 3, E)
    L.pon(np.abs(X + 0.5) / 1.0 + np.abs(Y - 35.2) / 2.6 <= 1, 0, E)
    collar = (np.abs(X) < 6.4) & (Y >= 45.5) & (Y < 50.5)
    L.pon(collar, np.where(X < -2, 1, np.where(X < 3, 2, 4)), E)
    L.pon((np.abs(X) < 4.6) & (Y >= 50.5) & (Y < 52.5), np.where(X < 0, 2, 4), E)


@estampa("EstLanzaGigante", n=96, amplia=1, nota="la lanza gigante: cae como un rayo, se clava, ondea su banderín entre aros de luz y se va hacia arriba; abajo del cuadro es el piso")
def _(L, i, t):
    cae = (1 - np.clip(t / 0.18, 0, 1)) ** 1.3 * 92
    va = suave(0.78, 1.0, t)
    gigante(L, t, luz=(t <= 0.14) or va > 0.7)
    if cae > 0.5 or va > 0:
        k = int(round(cae + va * 30))
        for m, vacio in ((L.tono, -1), (L.cual, 0)):
            v = np.full_like(m, vacio)
            v[:L.n - k] = m[k:]
            m[:] = v
        if cae > 0.5:
            lleno = L.tono >= 0
            L.pon((np.abs(L.X) < 5.4) & (L.Y > cae + 40) & ~lleno, 4, E)
            L.pon((np.abs(L.X) < 3.2) & (L.Y > cae + 40) & ~lleno, 2, E)
    if va > 0:
        L.quita(ruido(L.X * 0.3, L.Y * 0.12 - t * 6, 4) < va * 0.9)
    if 0.2 < t < 0.78:  # los aros de luz alrededor del asta
        for j, (yy, rx) in enumerate(((58, 15), (88, 8))):
            k = (t * 2.5 + j * 0.4) % 1
            rr = rx * (0.7 + 0.5 * k)
            dd = np.hypot(L.X / rr, (L.Y - yy) / (rr * 0.3))
            frente = (L.Y < yy) | (np.abs(L.X) > 3.4)
            L.pon((np.abs(dd - 1) < 0.14) & frente, 2 if k < 0.5 else 4, E)
    if 0.16 <= t < 0.6:  # el golpe: rayos a ras de piso
        c = 1 - (t - 0.16) / 0.44
        for j, (a, l) in enumerate(((5, 40), (175, 40), (20, 30), (160, 30), (40, 20), (140, 20))):
            aguja(L, 0, 1, np.radians(a), 4, l * (1.25 - 0.5 * c), 4.4 * c ** 0.6, violeta=j >= 2 and j < 4)
    L.quita(L.Y < 1)
    L.limpia()
    L.contorno(E)
    if 0.16 < t < 0.32:
        k = 1 - (t - 0.16) / 0.16
        disco(L, 0, 2, 26 * k + 8, 1, E, aplasta=0.22)
        disco(L, 0, 2, 18 * k + 4, 0, E, aplasta=0.22)
    for j in range(7):
        k = (t * 1.6 + j / 7) % 1
        if 0.22 < t < 0.95:
            rombo(L, (-30, 24, -18, 36, -38, -12, 30)[j], 6 + 70 * k, 2.8 * np.sin(np.pi * k), (0, 3, 2)[j % 3])
