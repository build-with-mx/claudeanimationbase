# Estampas de la Serpiente Emplumada: viento con dientes. Plumas largas de quetzal (turquesa que tira a azul, raquis claro, punta coral),
# cintas de viento crema, largas y curvas, y colmillos de marfil. Nada de fuego, agua ni cristales; en el piso, nada rojo.
import numpy as np
from estampas_base import *

S = "Serpiente"
P = "Plumon"
V = "Viento"


def pluma(L, a, b, ancho, corta=0.0, sem=0, hondo=0):
    """Una pluma de a (el cañón) a b (la punta): hoja larga, mitad clara y mitad oscura, raquis crema y punta coral.
    `corta` 0..1 la deja sin su parte de atrás (para las que se van deshaciendo)."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    v = b - a
    largo = float(np.hypot(*v))
    if largo < 3 or ancho < 0.7:
        return
    e = v / largo
    u = ((L.X - a[0]) * e[0] + (L.Y - a[1]) * e[1]) / largo          # 0 en el cañón, 1 en la punta
    w = -(L.X - a[0]) * e[1] + (L.Y - a[1]) * e[0]                    # de lado
    q = np.clip((u - 0.14) / 0.86, 0, 1)
    medio = ancho * np.sin(np.pi * q ** 0.72) ** 0.7 * (u > 0.14)     # la hoja: más ancha pasada la mitad
    hoja = (np.abs(w) < medio) & (u > max(0.14, corta)) & (u <= 1)
    for k, pos in enumerate((0.42 + 0.07 * (sem % 3), 0.68)):         # dos muescas, una por lado: es pluma, no hoja de árbol
        lado = 1 if (k + sem) % 2 else -1
        hoja &= ~((np.abs(u - pos + np.abs(w) / largo * 0.9) < 1.1 / largo) & (w * lado > ancho * 0.35))
    L.pon(hoja, np.where(w > 0, 2, 3) + hondo, S)
    L.pon(hoja & (np.abs(w) > medio - 1.1) & (w < 0), 4 + hondo, S)
    punta = hoja & (u > 0.74)
    L.pon(punta, np.where(w > 0, 3, 4), P)                            # la punta coral (despierta: amarilla y azul)
    L.pon((np.abs(w) < 0.62) & (u > corta) & (u < 0.9), 1, V)         # el raquis claro, que también es el cañón


def viento(L, puntos, ancho, tono=1, puntas=True):
    """Una cinta de viento que pasa por esos puntos: crema, con su orilla de sombra azul abajo y afilada en las dos puntas."""
    n = len(puntos)
    an = [ancho * (np.sin(np.pi * (j + 0.5) / n) ** 0.6 if puntas else 1) for j in range(n)]
    tira(L, [(x, y - 0.9) for x, y in puntos], [w + 0.3 for w in an], 4, V)
    tira(L, puntos, an, tono, V)


def arco(cx, cy, rx, ry, a0, a1, n=9):
    return [(cx + rx * np.cos(a), cy + ry * np.sin(a)) for a in np.linspace(a0, a1, n)]


def plumon(L, x, y, r, sem=0):
    """Un copo de plumón coral: tres cuadritos pegados."""
    if r < 0.7:
        return
    g = np.random.RandomState(40 + sem)
    for j in range(3):
        cuadro(L, x + g.uniform(-r, r) * 0.6, y + g.uniform(-r, r) * 0.6, max(1, r * g.uniform(0.7, 1.1)), 2 + j % 2, P)
    cuadro(L, x, y, max(1, r * 0.7), 1, P)


def plumitas(L, t, sem, n, abre, x0, y0, cae=10, desde=0.1):
    """Plumitas sueltas (un trazo de dos tonos) que saltan y caen meciéndose."""
    g = np.random.RandomState(sem)
    for j in range(n):
        a, v, nace, m = g.uniform(0, 2 * np.pi), g.uniform(0.5, 1.0), g.uniform(desde, desde + 0.3), g.uniform(0, 6)
        k = (t - nace) / 0.6
        if 0 <= k < 1:
            f = 1 - (1 - k) ** 2
            x = x0 + np.cos(a) * abre * v * f + 2.5 * np.sin(m + k * 7)
            y = y0 + np.sin(a) * abre * v * f + 3 * k - cae * k * k
            g2 = 0.9 * np.sin(m + k * 7)
            l = 3.2 * (1 - 0.5 * k)
            linea(L, (x - l * np.cos(g2), y - l * np.sin(g2)), (x + l * np.cos(g2), y + l * np.sin(g2)), 0.9, 0.5, 3 if j % 3 else 2, S)
            cuadro(L, x + l * np.cos(g2), y + l * np.sin(g2), 1.2, 3, P)


@estampa("EstSerpienteTajo", amplia=2, nota="medialuna de plumas: siete plumas delgadas de quetzal, una tras otra, recostadas sobre una cinta de viento crema; barre de izquierda a derecha, visto por la espalda")
def _(L, i, t):
    m = medialuna(L, t, lambda atras, t: 0.2, grueso=0.4, come=5)
    si, d = m["si"], m["d"]
    L.pon(si & (d < 0.3), np.where(d < 0.12, 3, 1), V)           # la cinta de viento, por dentro: delgada
    cab = m["cabeza"]
    cola = -0.1 + 1.0 * suave(0.14, 1.12, t) ** 1.15
    for j in range(8):
        q = 0.02 + j * 0.115
        if cola - 0.06 < q < cab - 0.1:
            a, b = m["punta"](q - 0.07, 0.84), m["punta"](q + 0.2, 1.3 + 0.1 * (j % 2))
            pluma(L, a, b, 2.5, sem=j, hondo=1)
    L.limpia()
    L.contorno(S)
    if 1 <= i <= 5:
        x, y = m["punta"](cab, 1.02)
        plumon(L, x, y, 3.2 - 0.4 * i, i)
    plumitas(L, t, 31, 5, 16, 0, 30, cae=8, desde=0.3)


@estampa("EstSerpienteEstalla", amplia=2, nota="reventón de plumas: nueve plumas grandes, rectas y desparejas, que salen disparadas de un copo de plumón coral y crema; se separan y caen meciéndose")
def _(L, i, t):
    x0, y0 = 0.0, L.n * 0.5
    abre = 1 - (1 - np.clip((t + 0.05) / 0.32, 0, 1)) ** 3
    va = suave(0.3, 1.0, t)
    n = 9
    g = np.random.RandomState(5)
    for j in range(n):
        a = j / n * 2 * np.pi + 0.28 + g.uniform(-0.22, 0.22)
        l = (20, 13, 17)[j % 3]
        lejos = g.uniform(0.6, 1.25)
        de = 3 + (8 * abre + 12 * va) * lejos
        cae = 8 * va * va
        k = min(1, abre * 1.4)
        p0 = (x0 + np.cos(a) * de, y0 + np.sin(a) * de - cae)
        p1 = (x0 + np.cos(a) * (de + l * k), y0 + np.sin(a) * (de + l * k) - cae)
        if t < 0.88:
            pluma(L, p0, p1, 3.6 * (1 - 0.5 * suave(0.6, 0.9, t)), sem=j)
    L.limpia()
    L.contorno(S)
    k = abre * (1 - suave(0.2, 0.55, t))                 # el copo del centro
    for j in range(6):
        a = j * 1.05 + 0.4
        cuadro(L, x0 + np.cos(a) * 5 * abre, y0 + np.sin(a) * 4 * abre, 5.5 * k, 1 if j % 2 else 2, V if j % 2 else P)
    cuadro(L, x0, y0, 7 * k, 0, V)
    plumitas(L, t, 12, 9, 26, x0, y0, cae=12)


@estampa("EstSerpienteBrota", amplia=2, nota="manojo de plumas: siete plumas largas de quetzal que salen disparadas del piso hacia arriba, en abanico cerrado, con rayas rectas de viento crema entre ellas; arriba se sueltan")
def _(L, i, t):
    sube = 1 - (1 - np.clip((t + 0.06) / 0.26, 0, 1)) ** 2.6
    va = suave(0.55, 1.0, t)
    for j, x in enumerate((-13, -5, 4, 12)):              # el viento: rayas rectas que suben
        l = (40, 52, 46, 36)[j] * sube * (1 - 0.6 * va)
        y = 1 + 30 * va + 6 * ((t * 3 + j * 0.3) % 1)
        if l > 4:
            viento(L, [(x * (1 + 0.5 * va), y), (x * (1.1 + 0.6 * va), y + l * 0.5), (x * (1.2 + 0.7 * va), y + l)], 1.2, 1 if j % 2 else 0)
    orden = (0, 6, 1, 5, 2, 4, 3)                         # la de en medio, encima
    for j in orden:
        q = (j - 3) / 3
        ang = np.radians(90 - q * (21 + 12 * va))
        l = (56 - 13 * abs(q) - 4 * (j % 2)) * sube
        if va > 0 and (j * 0.43 + 0.2) % 1 < va * 1.1:
            continue
        de = 2 + 16 * va * (1 + 0.3 * abs(q))
        p0 = (q * 5 + np.cos(ang) * de, 1 + np.sin(ang) * de)
        p1 = (q * 5 + np.cos(ang) * (de + l), 1 + np.sin(ang) * (de + l))
        pluma(L, p0, p1, 3.9, sem=j, hondo=1 if j % 2 else 0)
    L.limpia()
    L.contorno(S)
    plumitas(L, t, 21, 7, 22, 0, 34, cae=8, desde=0.4)


@estampa("EstSerpienteBola", modo="ciclo", n=48, amplia=2, nota="la pluma que vuela girando como bumerán, vista de frente: una pluma grande que da vueltas con su hilo de viento curvo detrás")
def _(L, i, t):
    c = (0.0, L.n / 2)
    a = -t * 2 * np.pi
    viento(L, arco(c[0], c[1], 17, 17, a + 0.5, a + 2.3, 9), 1.7, 1)
    viento(L, arco(c[0], c[1], 17, 17, a + 0.5 + np.pi, a + 2.3 + np.pi, 9), 1.7, 1)
    d = np.array([np.cos(a), np.sin(a)])
    pluma(L, (c[0] - d[0] * 20, c[1] - d[1] * 20), (c[0] + d[0] * 20, c[1] + d[1] * 20), 5.2, sem=1)
    L.limpia()
    L.contorno(S)
    plumon(L, c[0] - d[0] * 19, c[1] - d[1] * 19, 2.4, i)


@estampa("EstSerpienteOnda", n=128, amplia=1, nota="aro de viento que corre por el piso: cinta crema con plumas de quetzal acostadas sobre él, todas mirando hacia donde gira")
def _(L, i, t):
    r, a, k, R, W = aro_que_corre(L, i, 14)
    va = suave(0.55, 1.0, t)
    si = (r < R) & (r > R - W * 0.55) & (ruido(a * 3.2, r * 0.07, 3) > va * 1.15 - 0.05)
    L.pon(si, np.where(r > R - 1.6, 3, 1), V)
    n = 16
    for j in range(n):
        if va > 0 and (j * 0.61) % 1 < va:
            continue
        b = j / n * 2 * np.pi + 0.15 * t
        rr = R - 1
        l = (13 + 4 * (j % 2)) * min(1, k * 2) / max(rr, 8)
        p0 = (rr * np.cos(b), L.n / 2 + rr * np.sin(b))
        p1 = ((rr + 5) * np.cos(b + l), L.n / 2 + (rr + 5) * np.sin(b + l))
        pluma(L, p0, p1, 3.3, sem=j)
    L.limpia()
    L.contorno(S)


@estampa("EstSerpienteAura", modo="ciclo", n=48, amplia=2, nota="a los lados del cuerpo: hilos de viento crema que suben en curva, como paréntesis, y dos plumas que suben con ellos; el centro queda libre")
def _(L, i, t):
    for lado in (-1, 1):
        for j in range(3):
            f = (t + j / 3 + (0.17 if lado > 0 else 0)) % 1
            y = 3 + f * 38
            alto = 13 * np.sin(np.pi * f) ** 0.6 + 2
            x = lado * (11 + 6 * np.sin(np.pi * f))
            pts = [(x + lado * 4.5 * np.sin(np.pi * q), y + q * alto) for q in np.linspace(0, 1, 7)]
            viento(L, pts, 1.5 * np.sin(np.pi * f) ** 0.5 + 0.3, 1 if j % 2 else 0)
        f = (t + (0.5 if lado > 0 else 0)) % 1
        x, y = lado * (19 - 3 * f), 5 + f * 34
        inc = np.pi / 2 - lado * 0.35
        if 0.05 < f < 0.92:
            pluma(L, (x - 5.5 * np.cos(inc), y - 5.5 * np.sin(inc)), (x + 5.5 * np.cos(inc), y + 5.5 * np.sin(inc)), 2.4, sem=lado + 1)
    L.limpia()
    L.contorno(S)


@estampa("EstSerpienteQueda", modo="ciclo", n=24, amplia=4, nota="una pluma de quetzal que cae meciéndose de un lado a otro, como hoja")
def _(L, i, t):
    f = t * 2 * np.pi
    x, y = 4.5 * np.sin(f), 12 + 1.5 * np.cos(2 * f)
    inc = 0.25 + 0.75 * np.cos(f)                       # se ladea hacia donde se mece
    d = np.array([np.sin(inc), np.cos(inc)])
    pluma(L, (x + d[0] * 8.5, y + d[1] * 8.5), (x - d[0] * 8.5, y - d[1] * 8.5), 3.0, sem=1)
    L.limpia(2)
    L.contorno(S)


def greca(L, cx, cy, ang, tono, escala, lado=2.0):
    """Una pirámide escalonada (tres escalones) que apunta hacia afuera: nunca un gancho."""
    e = np.array([np.cos(ang), np.sin(ang)])
    u = (L.X - cx) * e[0] + (L.Y - cy) * e[1]
    w = -(L.X - cx) * e[1] + (L.Y - cy) * e[0]
    paso = np.floor(u / lado)
    L.pon((u >= 0) & (paso < 3) & (np.abs(w) < (3 - paso) * lado * 0.62), tono, escala)


def escudo(r, a, n, r0, r1, fase):
    """Una hilera de n plumas encimadas, sin huecos, de r0 a r1, con la orilla picuda. Devuelve (dónde, tono 0..6)."""
    f = np.mod(a / (2 * np.pi) * n + fase, 1)
    q = np.clip((r - r0) / (r1 - r0), 0, 1)
    hoja = (r >= r0) & (r < r1) & (np.abs(f - 0.5) < 0.5 * np.clip((1 - q) / 0.3, 0, 1) ** 0.8 + 0.02)
    tono = np.where(f > 0.5, 2, 3)
    tono = np.where(f < 0.1, 5, tono)                              # la sombra de la pluma de al lado: van encimadas
    tono = np.where((np.abs(f - 0.5) < 0.055) & (q < 0.86), 1, tono)   # el raquis
    tono = np.where((q > 0.8) & (np.abs(f - 0.5) >= 0.055), 1, tono)    # la punta, clara
    return hoja, tono


@estampa("EstSerpienteSello", modo="fija", n=128, amplia=4, nota="escudo de plumas: dos hileras de veinte plumas encimadas, sin huecos y de orilla picuda, un aro de grecas escalonadas y, en medio, una espiral de viento; en el piso, sin coral")
def _(L, i, t):
    cy = L.n / 2
    r = np.hypot(L.X, L.Y - cy)
    a = np.arctan2(L.Y - cy, L.X)
    hoja, tono = escudo(r, a, 20, 40, 61, 0.0)                    # la hilera de afuera…
    L.pon(hoja, tono, S)
    hoja, tono = escudo(r, a, 20, 24, 47, 0.5)                    # …y la de adentro, encima y corrida media pluma
    L.pon(hoja, np.where(tono == 3, 4, np.where(tono == 2, 3, tono)), S)
    L.pon((r > 17) & (r < 25), 5, S)                              # el aro de las grecas
    L.pon((r > 23.6) & (r < 25), 3, S)
    L.pon((r > 17) & (r < 18.2), 3, S)
    for j in range(10):
        b = (j + 0.5) / 10 * 2 * np.pi
        greca(L, 18 * np.cos(b), cy + 18 * np.sin(b), b, 1, V, 1.6)
    L.pon(r < 17, 4, S)
    esp = np.mod(r - 3.2 * (a + np.pi) / (2 * np.pi) * 2, 6.4)    # la espiral de viento
    L.pon((r < 15.5) & (r > 2.2) & (esp < 2.2), 1, V)
    L.pon((r < 15.5) & (r > 2.2) & (esp >= 2.2) & (esp < 3.0), 3, V)
    L.pon(r < 3, 0, V)
    L.contorno(S)


@estampa("EstSerpienteHuella", modo="fija", n=96, amplia=5, nota="lo que deja en el piso: tres surcos curvos de viento y cuatro plumas de quetzal tiradas, sin coral")
def _(L, i, t):
    cy = L.n / 2
    for j, (rx, a0, a1) in enumerate(((30, 0.4, 2.3), (22, 2.9, 4.9), (36, 3.6, 5.6))):
        pts = arco(0, cy, rx, rx * 0.8, a0, a1, 11)
        an = [1.9 * np.sin(np.pi * (k + 0.5) / 11) ** 0.6 for k in range(11)]
        tira(L, pts, an, 4 if j else 3, V)
    g = np.random.RandomState(3)
    for j in range(4):
        b = j * 1.57 + 0.6
        x, y = 20 * np.cos(b), cy + 17 * np.sin(b)
        inc = b + 1.3 + g.uniform(-0.4, 0.4)
        a_, b_ = (x - 8 * np.cos(inc), y - 8 * np.sin(inc)), (x + 8 * np.cos(inc), y + 8 * np.sin(inc))
        pluma(L, a_, b_, 3.2, sem=j)
    L.tono[(L.cual == L._id(P))] = 1                    # en el piso las puntas van claras, no coral
    L.cual[(L.cual == L._id(P))] = L._id(S)
    L.limpia()
    L.contorno(S)


@estampa("EstSerpienteBocanada", n=32, amplia=4, nota="plumón: un copo coral y crema que se abre, flota y se achica")
def _(L, i, t):
    c = L.n / 2
    k = (1 - (1 - min(1, t * 3)) ** 2) * (1 - 0.8 * suave(0.5, 1, t))
    g = np.random.RandomState(8)
    for j in range(5):
        a, l = g.uniform(0, 6.28), g.uniform(3, 8) * (0.5 + 0.5 * t)
        x, y = np.cos(a) * l, c + np.sin(a) * l + 3 * t
        cuadro(L, x, y, max(1, 4.4 * k * g.uniform(0.6, 1)), 1 if j % 2 else 2, V if j % 2 else P)
    cuadro(L, 0, c + 2 * t, max(1, 5 * k), 1, P)
    L.contorno(P)


@estampa("EstSerpienteEstela", n=32, amplia=4, nota="una plumita turquesa de punta coral que se achica: la cola de lo que vuela")
def _(L, i, t):
    c = L.n / 2
    l = 11 * (1 - 0.75 * t)
    inc = 0.7 + 1.2 * t
    pluma(L, (-l * np.cos(inc), c - l * np.sin(inc)), (l * np.cos(inc), c + l * np.sin(inc)), 3.4 * (1 - 0.6 * t), sem=2)
    L.limpia(2)
    L.contorno(S)


def colmillo(L, x, y, sube, largo, ancho):
    """Un colmillo de marfil que nace en (x, y) y apunta hacia `sube` (1 arriba, -1 abajo), apenas curvo."""
    pts, an = [], []
    for q in np.linspace(0, 1, 7):
        pts.append((x + 0.12 * largo * q * q * np.sign(-x if x else 1), y + sube * largo * q))
        an.append(ancho * (1 - q) ** 0.8 + 0.3)
    tira(L, [(px + 0.8, py) for px, py in pts], an, 3, V)
    tira(L, pts, [w * 0.8 for w in an], 0, V)


@estampa("EstSerpienteColmillos", n=96, amplia=1, nota="la mordida vista de frente: dos encías turquesa emplumadas con sus hileras de colmillos de marfil (dos largos y varios chicos) que se cierran de golpe; destello crema en la línea y plumas que saltan")
def _(L, i, t):
    y0 = L.n / 2
    cierra = suave(0.0, 0.22, t)
    abre = 24 * (1 - cierra) ** 1.5 + 1.5 * suave(0.4, 0.7, t)
    va = suave(0.55, 1.0, t)
    crece = 0.6 + 0.4 * suave(-0.1, 0.18, t)
    for sube, largos in ((1, (5, 8, 27, 7, 5, 7, 27, 8, 5)), (-1, (5, 20, 7, 5, 6, 5, 7, 20, 5))):
        if va > 0.92:
            break
        xs = np.linspace(-30, 30, 9)
        lomo = lambda x: y0 + sube * (abre + (13 - 0.0045 * x * x) * crece) + sube * 10 * va
        for x, l in zip(xs, largos):
            colmillo(L, x * crece, lomo(x) - sube * 2, -sube, l * crece * (1 - 0.5 * va), 3.2 * crece)
        yy = y0 + sube * (abre + (13 - 0.0045 * L.X ** 2) * crece) + sube * 10 * va
        d = (L.Y - yy) * sube
        encia = (d > -2.5) & (d < 9 * crece) & (np.abs(L.X) < 36 * crece) & (ruido(L.X * 0.2, L.Y * 0.2, 6) > va * 1.2 - 0.1)
        L.pon(encia, np.where(d < 0, 5, np.where(d < 3 * crece, 4, np.where(d < 6 * crece, 3, 2))), S)
        if va < 0.5:
            for x in (-36, 36):                       # plumón coral en las comisuras
                plumon(L, x * crece, lomo(x) + sube * 3, 4.5 * crece, int(x) + sube)
    L.limpia()
    L.contorno(S)
    if 0.16 <= t <= 0.5:                               # el destello de la mordida
        k = 1 - abs(t - 0.26) / 0.26
        L.pon(np.abs(L.Y - y0) < (0.6 + 3.4 * k) * np.clip(1 - np.abs(L.X) / (40 * k + 4), 0, 1), 0, V)
    plumitas(L, t, 17, 12, 40, 0, y0, cae=10, desde=0.2)


@estampa("EstSerpientePenacho", n=96, amplia=1, nota="el penacho: abanico enorme de trece plumas largas de quetzal que se abre de golpe desde abajo, tiembla y se deshace en plumas sueltas; base con una banda de grecas")
def _(L, i, t):
    abre = 1 - (1 - np.clip((t + 0.04) / 0.26, 0, 1)) ** 3
    bota = 1 + 0.07 * np.sin(np.clip((t - 0.2) / 0.25, 0, 1) * np.pi)
    va = suave(0.62, 1.0, t)
    n = 13
    x0, y0 = 0.0, 6.0
    for j in range(n):
        q = j / (n - 1)
        ang = np.radians(90 + (q - 0.5) * 150 * abre)
        l = (74 if j % 2 == 0 else 64) * (0.4 + 0.6 * abre) * bota * (1 - 0.3 * abs(q - 0.5))
        if va > 0 and (j * 0.38) % 1 < va * 1.05:
            continue
        cae = 12 * va * va
        de = 10 + 10 * va
        p0 = (x0 + np.cos(ang) * de, y0 + np.sin(ang) * de - cae)
        p1 = (x0 + np.cos(ang) * (de + l), y0 + np.sin(ang) * (de + l) - cae)
        pluma(L, p0, p1, 4.6, sem=j)
    r = np.hypot(L.X - x0, L.Y - y0)
    banda = (r < 14) & (L.Y > y0 - 2) & (ruido(L.X * 0.2, L.Y * 0.2, 2) > va * 1.2 - 0.1)
    L.pon(banda, 5, S)
    L.pon(banda & (r > 11), 1, V)
    L.limpia()
    L.contorno(S)
    plumitas(L, t, 23, 12, 44, 0, 44, cae=14, desde=0.5)
