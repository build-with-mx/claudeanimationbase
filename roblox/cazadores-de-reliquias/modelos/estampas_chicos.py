# Estampas de los enemigos chicos: cada uno pega con su propio dibujo, distinto de los del jugador. El sable del saqueador, las vendas de
# la momia, el hacha en llamas del esqueleto y el puño de piedra del centinela. Todas centradas y de frente, como las ve quien recibe.
import numpy as np
from estampas_base import *
from estampas_runas import bloque

S, A, V, H, P, R, M = "Saqueo", "Arena", "Venda", "Hueso", "Piedra", "Runas", "Maldicion"
for _k, _v in {
    S: "FFF8E4 FFDFA0 F6A650 E2482A AE1F20 680F1A 22050A",  # acero rojo del desierto
    A: "FFF6DC FBE0A6 E9BE74 C7934C 976534 5F3C22 26140C",
    V: "FFFDF0 F3E7C4 DAC794 B59C66 877141 58472B 1E170E",
    H: "FFFFF6 F8ECCB FFC870 FF7E22 CF3910 74190F 1E0807",
}.items():
    ESCALAS[_k] = [C(x) for x in _v.split()]


def barrido(L, t, cx, cy, rx, ry, inclina, a0, a1, cab=(-0.02, 0.24), col=(0.16, 1.1)):
    """Un corte que corre por un arco de elipse (grados, de a0 a a1) recostado `inclina` grados. Devuelve f = qué tan afuera está cada pixel
    en puntos (0 = sobre el arco, negativo = adentro), u = por dónde va, s = 0 en la cola … 1 en la cabeza, visto y punta(q, sale)."""
    w = np.radians(inclina)
    dx, dy = L.X - cx, L.Y - cy
    p, q = dx * np.cos(w) + dy * np.sin(w), -dx * np.sin(w) + dy * np.cos(w)
    r, a = np.hypot(p / rx, q / ry), np.degrees(np.arctan2(q / ry, p / rx))
    u = 0.5 + ((a - (a0 + a1) / 2 + 180) % 360 - 180) / (a1 - a0)
    cabeza, cola = -0.05 + 1.1 * suave(cab[0], cab[1], t), -0.1 + 1.05 * suave(col[0], col[1], t) ** 1.15
    s = np.clip((u - cola) / max(cabeza - cola, 1e-3), 0, 1)
    f = (r - 1) * np.hypot(p, q) / np.maximum(r, 1e-6)

    def punta(z, sale=0.0):
        b = np.radians(a0 + (a1 - a0) * z)
        g, h = np.cos(b) * rx, np.sin(b) * ry
        n = max(np.hypot(g, h), 1e-6)
        g, h = g * (1 + sale / n), h * (1 + sale / n)
        return cx + g * np.cos(w) - h * np.sin(w), cy + g * np.sin(w) + h * np.cos(w)
    return dict(f=f, u=u, s=s, visto=(u > cola) & (u < cabeza), punta=punta, cabeza=float(np.clip(cabeza, 0, 1)), cola=float(np.clip(cola, 0, 1)))


def granos(L, t, sem, n, punta, escala, sale=11.0, cae=8.0, hasta=0.24):
    """Lo que salta del filo mientras corre: nace donde va la cabeza y vuela hacia afuera."""
    r = np.random.RandomState(sem)
    for _ in range(n):
        q = r.uniform(0.12, 0.98)
        k = (t - q * hasta - 0.02) / r.uniform(0.35, 0.6)
        if not 0 <= k < 1:
            continue
        x, y = punta(q, r.uniform(0.25, 1.0) * sale * (1 - (1 - k) ** 2))
        cuadro(L, x + r.uniform(-2, 2), y - cae * k * k, 2.6 if k < 0.4 else 1.8 if k < 0.75 else 1.0, 0.6 + 3 * k, escala)


@estampa("EstChicosSable", amplia=2, nota="el sable del saqueador: tajo largo y recostado de acero rojo que se deshilacha en hebras, con arena; de frente y centrado")
def _(L, i, t):
    m = barrido(L, t, -13, 47, 40, 25, -34, 62, -98)
    f, u, s = m["f"], m["u"], m["s"]
    lleno = np.sin(np.pi * s ** 0.75) ** 0.75
    acaba = 1 - 0.55 * suave(0.4, 1, t)
    ancho = 18.5 * lleno * acaba
    # las hebras: cada una es un pedazo de ancho que se queda atrás; entre una y otra se ve el fondo
    hebra = np.floor(np.clip(-f / np.maximum(ancho, 1e-3), 0, 0.999) * 5)
    corta = np.take([0.0, 0.06, 0.18, 0.30, 0.46], hebra.astype(int)) + 0.12 * ruido(hebra * 3.1, u * 6, 4)
    hueco = (np.mod(np.clip(-f / np.maximum(ancho, 1e-3), 0, 0.999) * 5, 1) > 0.74) & (hebra >= 1)
    si = m["visto"] & (f < 1.6 * lleno) & (f > -ancho) & (ancho > 0.8) & (s > corta) & (s < 1 - 0.09 * hebra) & ~hueco
    si &= ruido(L.X * 0.2, L.Y * 0.2 - t * 5, 5) > suave(0.55, 1.0, t) * 0.95 - 0.02
    d = np.clip(-f / np.maximum(ancho, 1e-3), 0, 1)
    L.pon(si, 4.4, S)
    L.pon(si & (d < 0.72), 3.4, S)
    L.pon(si & (d < 0.27), 2, S)
    L.pon(si & (d < 0.16), 1, S)
    L.pon(si & (d < 0.075) & (t < 0.75), 0, S)
    L.limpia(4)
    if t < 0.3:  # la punta: una chispa alargada por donde va
        x, y = m["punta"](m["cabeza"], -1)
        x2, y2 = m["punta"](max(m["cabeza"] - 0.16, 0), 1)
        linea(L, (x2, y2), (x, y), 3.4, 0.8, 0, S)
    L.contorno(S)
    granos(L, t, 4, 26, m["punta"], A)


@estampa("EstChicosEstalla", amplia=2, nota="el golpe del sable: polvareda de arena que sale en montones, con esquirlas rojas que la cruzan; centrado")
def _(L, i, t):
    y0 = L.n / 2 - 2
    if i < 2:
        fogonazo(L, i, 0, y0 + 2, S, 0.95, 7)
        return
    crece = 1 - (1 - np.clip((t - 0.03) / 0.45, 0, 1)) ** 2.4
    r = np.random.RandomState(31)
    for j in range(17):  # los montones: los de afuera salen más y se quedan más chicos
        a = j * 2.39996 + 0.4
        l = 21 * np.sqrt((j + 0.5) / 17)
        k = np.clip((t - 0.05 - 0.05 * r.uniform()) / (0.5 + 0.018 * l + r.uniform(-0.06, 0.12)), 0, 1)
        g = (8.8 - 0.12 * l) * r.uniform(0.75, 1.25) * (0.6 + 0.5 * crece) * np.sqrt(max(0.0, 1 - k ** 2.2))
        if g > 1:
            bola(L, np.cos(a) * l * (0.35 + 0.85 * crece), y0 + np.sin(a) * l * 0.82 * (0.35 + 0.8 * crece) + 5 * k, g, 1.0 + 2.8 * k, A)
    L.limpia(3)
    L.contorno(A)
    apaga = 1 - suave(0.4, 0.78, t)
    for a, l, w in ((0.42, 30, 3.6), (1.25, 24, 2.8), (2.05, 31, 3.8), (2.95, 22, 2.6), (3.85, 28, 3.2), (5.0, 26, 3.0), (5.75, 20, 2.4)):  # las esquirlas, desparejas
        if apaga > 0.03:
            f = suave(0.0, 0.34, t)
            de, a_ = l * 0.34 * (1 + 1.1 * suave(0.2, 0.8, t)), l * (0.6 + 0.4 * f)
            if a_ - de > 2:
                pico(L, 0, y0 + 2, a, de - 1.6, a_ + 1.6, (w + 1.5) * apaga, 6, S)
                pico(L, 0, y0 + 2, a, de, a_, w * apaga, 3 + t, S)
                pico(L, 0, y0 + 2, a, de + 2, a_ - 2, w * 0.45 * apaga, 0.8, S)
    brasas(L, t, 9, 16, 29, S, 0, y0, cae=13)


def mano(L, x, y, a, k, luz):
    """La mano vendada, abierta: (x, y) = la palma, `a` = hacia dónde apuntan los dedos, k = tamaño (1 = 36 de largo), luz 0..1 = lumbre verde
    entre las vendas."""
    c, s = np.cos(a), np.sin(a)
    u, v = ((L.X - x) * c + (L.Y - y) * s) / k, (-(L.X - x) * s + (L.Y - y) * c) / k
    e = 0.9 / k

    def dedo(u0, v0, u1, v1, g0, g1, sem):
        w = np.array([u1 - u0, v1 - v0])
        q = np.clip(((u - u0) * w[0] + (v - v0) * w[1]) / (w @ w), 0, 1)
        n = np.hypot(*w)
        lado = (-(u - u0) * w[1] + (v - v0) * w[0]) / n
        g = g0 + (g1 - g0) * q
        lejos = np.hypot(u - u0 - q * w[0], v - v0 - q * w[1])
        L.pon(lejos < g + e, 5.6, V)
        m = lejos < g
        L.pon(m, 2.2, V)
        L.pon(m & (lado > g * 0.15), 1, V)
        L.pon(m & (lado < -g * 0.5), 3.6, V)
        vueltas = np.mod(q * n / 3.9 + lado * 0.12 + sem, 1)
        L.pon(m & (vueltas < 0.24), 4.4 - 0.6 * (lado > 0), V)
        L.pon(m & (vueltas < 0.24) & (np.abs(lado) < g * 0.6) & (np.mod(np.floor(q * n / 3.9 + sem), 2) == 0), 3.2 - 2.4 * luz, M)
    dedo(-17, 0, -4, 0, 4.6, 5.2, 0.2)  # la muñeca
    dedo(-3, -5, 9, -12.5, 2.9, 2.0, 0.5)  # el pulgar
    for j, (v0, largo, abre) in enumerate(((-4.6, 14.5, -1.4), (-0.9, 17.5, -0.2), (2.8, 16.5, 1.2), (6.2, 12.5, 3.0))):
        dedo(3, v0, 3 + largo, v0 * 1.25 + abre, 2.5, 1.7, 0.3 * j)
    palma = (np.abs(u + 0.5) < 6.2) & (np.abs(v - 0.6) < 7.4)
    L.pon((np.abs(u + 0.5) < 6.2 + e) & (np.abs(v - 0.6) < 7.4 + e) & ~(u > 5), 5.6, V)
    L.pon(palma, 2.2, V)
    L.pon(palma & (v > 1), 1.2, V)
    L.pon(palma & (v < -4), 3.4, V)
    vueltas = np.mod((u + 0.5 * v) / 4.1, 1)
    L.pon(palma & (vueltas < 0.24), 4.2, V)
    L.pon(palma & (vueltas < 0.24) & (np.hypot(u, v) < 5), 3 - 2.4 * luz, M)
    # del lado del brazo las vendas van sueltas: se deshilachan y se vuelven lumbre
    roto = (u < -9) & (np.mod(np.floor((v + 8) / 2.6) * 0.37 + 0.2, 1) * 9 < -9 - u + 2)
    L.quita(roto)
    L.pon((L.tono >= 0) & (u < -11.5) & (np.abs(v) < 4), 2.2, M)


@estampa("EstChicosVendas", amplia=2, nota="el manotazo de la momia: una mano vendada que barre en diagonal, con lumbre verde entre las vendas y las estelas de sus dedos; de frente y centrado")
def _(L, i, t):
    h = suave(-0.05, 0.27, t)
    lugar = lambda z: (15 - 17 * z, 38 - 11 * z, np.radians(64 + 134 * z))  # la palma y hacia dónde apuntan los dedos
    x, y, a = lugar(h)
    seca = suave(0.32, 0.92, t)
    for j in range(4):  # las estelas: van por donde pasaron los dedos
        q1 = h * 0.98
        q0 = np.clip(1.05 * suave(0.2, 0.95, t) - 0.04 * j, 0, 1)
        if q1 - q0 < 0.05:
            continue
        lejos = 10.5 + 4.6 * j
        px = []
        for z in np.linspace(q0, q1, 12):
            xz, yz, az = lugar(z)
            px.append((xz + np.cos(az) * lejos, yz + np.sin(az) * lejos))
        w = (1.5 + 0.35 * j) * np.sin(np.pi * np.linspace(0.03, 0.80, 12)) ** 0.7 * (1 - 0.65 * seca)
        for g, tono in ((1.0, 3.4 + seca), (0.6, 2 + seca), (0.25, 0.4 + seca)):
            tira(L, px, w * g, tono, M)
    L.limpia(3)
    L.contorno(M)
    rompe = suave(0.4, 0.95, t)
    fondo = (L.tono.copy(), L.cual.copy())
    L.tono[:] = -1
    mano(L, x, y, a, 0.92 + 0.16 * h, 1 - 0.7 * suave(0.35, 0.7, t))
    L.contorno(M)
    if rompe > 0:  # se deshace en hilachas verdes
        n = ruido(L.X * 0.55, L.Y * 0.24 - t * 3, 4) + 0.12 * ruido(L.X * 1.3, L.Y * 1.3, 8)
        L.pon((L.tono >= 0) & (n < rompe * 1.12 + 0.12), 2 + 1.5 * rompe, M)
        L.quita(n < rompe * 1.12)
        L.limpia(3)
    vacio = L.tono < 0
    L.tono[vacio], L.cual[vacio] = fondo[0][vacio], fondo[1][vacio]
    brasas(L, t, 14, 16, 30, M, -4, 30, cae=-6, desde=0.14)


@estampa("EstChicosHacha", amplia=2, nota="el hachazo del esqueleto: baja recto y pesado, filo de hueso y una melena de lumbre detrás; de frente y centrado")
def _(L, i, t):
    m = barrido(L, t, -30, 30, 47, 35, 0, 62, -52, cab=(-0.02, 0.2), col=(0.2, 1.1))
    f, u, s = m["f"], m["u"], m["s"]
    lleno = np.clip(np.sin(np.pi * s ** 0.7), 0, 1) ** 0.7
    acaba = 1 - 0.45 * suave(0.45, 1, t)
    # la melena: lenguas que se quedan arriba, por donde vino el hacha
    corre = u + np.clip(-f, 0, 40) * 0.011
    lenguas = 0.55 + 0.45 * np.sin(corre * 34 - t * 5 + 1.7 * np.sin(corre * 11 + t * 4)) * np.clip(-f / 14, 0, 1)
    ancho = 25 * lleno * acaba * (0.45 + 0.75 * lenguas * np.clip(s * 1.6, 0, 1))
    vivo = ruido(L.X * 0.19, L.Y * 0.19 - t * 5, 9) > suave(0.52, 1.0, t) * 0.95 - 0.02
    si = m["visto"] & (f < 2.2 * lleno) & (f > -ancho) & (ancho > 1) & vivo
    d = np.clip(-f / np.maximum(ancho, 1e-3), 0, 1)
    L.pon(si, 5, H)
    L.pon(si & (d < 0.84), 4, H)
    L.pon(si & (d < 0.62), 3, H)
    L.pon(si & (d < 0.40), 2, H)
    filo = si & (f > -5.4 * lleno * acaba)
    L.pon(filo, 1, H)
    L.pon(filo & (f > -2.6 * lleno * acaba) & (t < 0.8), 0, H)
    L.limpia(4)
    if t < 0.28:
        x, y = m["punta"](m["cabeza"], -2)
        x2, y2 = m["punta"](max(m["cabeza"] - 0.2, 0), 0)
        linea(L, (x2, y2), (x, y), 5.0, 1.0, 0, H)
    L.contorno(H)
    granos(L, t, 12, 24, m["punta"], H, 13, -4, 0.2)


def puno(L, x, y, k, calor, destello=0.0):
    """El puño de piedra, de frente: cuatro dedos arriba, el pulgar cruzado y las juntas de oro. k = tamaño (1 = 34 de ancho)."""
    L.pon((np.abs(L.X - x) < 17.5 * k) & (np.abs(L.Y - y) < 15.5 * k), 5, P)
    bloque(L, x - 16.5 * k, x + 16.5 * k, y - 14.5 * k, y + 1 * k, 3.4 - destello, 0, P)
    for j in range(4):
        x0 = x + (-16.5 + 8.35 * j) * k
        alto = (13.2, 14.6, 14.2, 12.6)[j]
        bloque(L, x0, x0 + 7.5 * k, y - 1.5 * k, y + alto * k, 2.4 + 0.25 * (j % 2) - destello, 2.4 * k, P)
        bloque(L, x0, x0 + 7.5 * k, y - 8.0 * k, y - 2.4 * k, 3.2 - destello, 0, P)
    bloque(L, x - 17.5 * k, x + 3.5 * k, y - 13.5 * k, y - 6.4 * k, 2.2 - destello, 1.6 * k, P)
    for j in range(1, 4):
        xj = x + (-16.95 + 8.35 * j) * k
        L.pon((np.abs(L.X - xj) < 0.62 + 0.5 * destello) & (L.Y > y - 2 * k) & (L.Y < y + 12.4 * k), 3 - 2.6 * calor, R)
    L.pon((np.abs(L.Y - (y - 2 * k)) < 0.62 + 0.5 * destello) & (np.abs(L.X - x) < 16.5 * k), 3 - 2.6 * calor, R)


@estampa("EstChicosPuno", amplia=2, nota="el puñetazo del centinela: un puño de piedra que se te viene encima, pega con un destello de oro y se desmorona; de frente y centrado")
def _(L, i, t):
    y0 = L.n / 2 - 1
    k = 0.30 + 0.82 * suave(-0.06, 0.26, t)
    if 0.2 < t < 0.62:  # el destello, detrás: puntas desparejas
        f = 1 - (t - 0.2) / 0.42
        for a, l in ((0.55, 31), (1.42, 26), (2.35, 32), (3.2, 25), (3.95, 31), (4.85, 26), (5.7, 30)):
            pico(L, 0, y0, a, 8, l, 7.5 * f + 0.6, 3, R)
            pico(L, 0, y0, a, 8, l - 3, 4.4 * f, 1, R)
        L.contorno(R)
    rompe = suave(0.42, 1.0, t)
    puno(L, 0, y0, k, 1 - 0.6 * suave(0.34, 0.62, t), 1.6 if 0.24 < t < 0.36 else 0)
    if t <= 0.24:  # las rayas de la prisa
        for j in range(9):
            a = j / 9 * 2 * np.pi + 0.35
            pico(L, 0, y0, a, 21 * k + 3, 31, 1.5, 1 + j % 2, R)
    L.contorno(P)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, y0, 5, 24, 17, 22)
        L.limpia(3)
    brasas(L, t, 3, 14, 30, R, 0, y0, cae=12, desde=0.2)


# ---------------------------------------------------------------- los tres de la nieve: lobo de cristal, lobo alfa y guerrero escarchado
K, F, Z, B = "Colmillo", "Fauces", "Mazo", "Zuncho"
for _k, _v in {
    K: "E6FFFA 7CFFEA 35C4C4 1D8F98 13636E 0D3C48 06181F",  # cristal turquesa
    F: "F6EAFF DDB8FF B07CFF 8A52E0 4F1FA8 2A1460 120828",  # violeta y casi negro
    Z: "F4FCFF CFF4FA 8FD0E8 4E9FDC 2C68B8 16356E 0A1734",  # hielo azul
    B: "FFF6D2 F4D58A CFA24C 94702E 5E4620 3A2A14 0A1734",  # el bronce de los aros y del mango
}.items():
    ESCALAS[_k] = [C(x) for x in _v.split()]


def astillas(L, t, sem, n, y0, escala, desde=0.26, lejos=30.0, cae=9.0, largo=7.0):
    """Astillas de cristal que saltan a los dos lados de la mordida, giran un poco y caen."""
    r = np.random.RandomState(sem)
    for j in range(n):
        lado = 1 if j % 2 else -1
        k = (t - desde - r.uniform(0, 0.08)) / r.uniform(0.45, 0.7)
        v, sube, l, giro = lejos * r.uniform(0.45, 1.0), r.uniform(-7, 12), largo * r.uniform(0.6, 1.2), r.uniform(-0.9, 0.9)
        if not 0 <= k < 1:
            continue
        s = 1 - (1 - k) ** 2.2
        x, y = lado * (4 + v * s), y0 + sube * s - cae * k * k
        a = (0 if lado > 0 else np.pi) + giro + lado * 1.6 * k
        g = l * (1 - k) ** 0.7
        if g > 1.6:
            cristal(L, x - np.cos(a) * g / 2, y - np.sin(a) * g / 2, a, g, max(0.9, g * 0.26), escala, (0, 1, 2, 3) if k < 0.5 else (1, 2, 3, 4))
        else:
            cuadro(L, x, y, 1.4, 2, escala)


def mordida_luz(L, t, y0, escala, de=0.19, a=0.36):
    """El destello de la mordida: chispazos inclinados, todos para el mismo lado, donde chocan los colmillos. (Una raya acostada con un
    colmillo claro en medio se leía como una cruz.)"""
    if not de <= t <= a:
        return
    f = 1 - (t - de) / (a - de)
    for x, l in ((-25, 6), (-14, 9), (-4, 7), (7, 11), (18, 8), (27, 5)):
        for w, tono in ((2.6, 1), (1.5, 0)):
            pico(L, x, y0, 1.05, -l * (0.5 + 0.5 * f), l * (0.5 + 0.5 * f), w * f + 0.5, tono, escala)


@estampa("EstChicosColmillos", amplia=2, nota="la mordida del lobo de cristal: dos hileras de colmillos de hielo turquesa, desparejos, que se cierran de golpe con un destello en la línea de la mordida y saltan en astillas; de frente y centrado")
def _(L, i, t):
    y0 = L.n / 2
    cierra = suave(0.0, 0.2, t)
    abre = 15.0 * (1 - cierra) ** 1.6 + 1.2 * suave(0.36, 0.6, t)      # qué tan separadas van las dos hileras
    crece = 0.55 + 0.45 * suave(-0.1, 0.16, t)
    rompe = suave(0.4, 0.95, t)
    arriba = ((-19, 7.5, 2.6), (-12.5, 16.5, 3.6), (-5.5, 9.5, 2.8), (1.5, 7.0, 2.5), (8.5, 15.0, 3.4), (15.5, 9.0, 2.7), (21.5, 6.0, 2.2))      # (x, largo, medio ancho): dos largos y varios chicos
    abajo = ((-22, 5.5, 2.2), (-16, 9.5, 2.7), (-9, 7.0, 2.5), (-2, 14.5, 3.3), (5, 8.0, 2.6), (12, 16.0, 3.5), (18.5, 8.5, 2.6))
    for fila, sube in ((arriba, 1), (abajo, -1)):
        for x, l, w in fila:
            x, l, w = x * 1.22, l * crece * 1.5, w * crece * 1.45
            raiz = y0 + sube * (abre + 18.5 * crece - 0.009 * x * x)                 # las raíces van en arco: la boca es redonda
            cristal(L, x * (0.9 + 0.1 * crece), raiz, -sube * np.pi / 2, l, w, K, hombro=0.35)
    L.contorno(K)
    if rompe > 0:
        antes = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        en_pedazos(L, antes, rompe, 0, y0, 7, 30, 20, 13)
        L.limpia(3)
    mordida_luz(L, t, y0, K)
    astillas(L, t, 5, 14, y0, K)
    if 0.19 <= t <= 0.3:
        L.contorno(K, 4)


def colmillo_curvo(L, x, y, sube, lado, largo, ancho, escala):
    """Una garra curva: nace en (x, y), baja (sube = -1) o sube (sube = 1) y se encorva hacia `lado`."""
    px, an = [], []
    for q in np.linspace(0, 1, 9):
        px.append((x + lado * largo * 0.30 * q * q, y + sube * largo * q))
        an.append(ancho * (1 - q) ** 0.75 * (0.8 + 0.2 * np.sin(np.pi * min(q * 2.2, 1))))
    an[-1] = 0.0
    tira(L, px, an, 4, escala)
    tira(L, [(a - lado * 0.5, b) for a, b in px[:-1]], [w * 0.62 for w in an[:-1]], 2, escala)
    tira(L, [(a - lado * w * 0.42, b) for (a, b), w in zip(px[1:-2], an[1:-2])], [max(0.6, w * 0.22) for w in an[1:-2]], 0, escala)


@estampa("EstChicosGarra", amplia=2, nota="el zarpazo del lobo alfa: tres surcos gruesos y curvos, casi paralelos, que corren en diagonal de arriba a la derecha hacia abajo a la izquierda, con el centro casi blanco y el borde casi negro, y astillas de cristal violeta; de frente y centrado")
def _(L, i, t):
    surcos = ((55.5, 6.6, -25, -65, 0.03), (71.5, 9.2, -17, -72, 0.0), (87.5, 6.6, -29, -62, 0.05))      # (radio, grueso, de dónde, a dónde, cuánto tarda): el de en medio, más largo y más gordo
    acaba = 1 - 0.75 * suave(0.4, 0.9, t)
    ms = []
    for j, (r_, g, a0, a1, tarda) in enumerate(surcos):
        m = barrido(L, t - tarda, -49, 76, r_, r_, 0, a0, a1, cab=(-0.02, 0.22), col=(0.2, 1.05))
        ms.append(m)
        f, u, s = m["f"], m["u"], m["s"]
        f = f + 75 * np.clip(u - 0.7, 0, 1) ** 2 + 45 * np.clip(0.22 - u, 0, 1) ** 2     # los extremos en gancho: se encorvan hacia adentro
        lleno = np.sin(np.pi * np.clip(s, 0, 1) ** 0.8) ** 0.7                 # grueso en medio, en punta en los dos extremos
        medio = g * lleno * acaba / 2
        d = np.abs(f) / np.maximum(medio, 1e-3)
        hila = 0.10 + 0.32 * ruido(f * 0.9 + 7 * j, u * 2.0, 4 + j)             # la cola se deshilacha: unas hebras se quedan más atrás que otras
        si = m["visto"] & (d < 1) & (medio > 0.7) & (s > hila * (1 - 0.6 * lleno))
        si &= ruido(L.X * 0.2, L.Y * 0.2 - t * 5, 5 + j) > suave(0.55, 1.0, t) * 0.95 - 0.02
        L.pon(si, 5, F)
        L.pon(si & (d < 0.86), 4, F)
        L.pon(si & (d < 0.66), 3, F)
        L.pon(si & (d < 0.46), 2, F)
        L.pon(si & (d < 0.27), 1, F)
        L.pon(si & (d < 0.13) & (t < 0.75), 0, F)
        if 0.04 < t - tarda < 0.3:  # la cabeza brillante, por delante
            x, y = m["punta"](m["cabeza"], 0)
            x2, y2 = m["punta"](max(m["cabeza"] - 0.14, 0), 0)
            linea(L, (x2, y2), (x, y), g * 0.3, 0.7, 0, F)
    L.limpia(4)
    L.contorno(F)
    if t < 0.1:      # las puntas de las tres garras que abren el corte
        for j, m in enumerate(ms):
            x, y = m["punta"](0.0, 0)
            colmillo_curvo(L, x + 3 - 2 * t * 30, y + 6 - 2 * t * 30, -1, -1.3, 13 + 3 * (j == 1), 3.6 + 0.8 * (j == 1), F)
        L.contorno(F)
    r = np.random.RandomState(6)
    for k in range(15):  # astillas de cristal: saltan del surco por donde va pasando la cabeza
        m = ms[k % 3]
        q, lado = r.uniform(0.15, 0.95), (1 if k % 2 else -1)
        e = (t - 0.05 - q * 0.2 - surcos[k % 3][4]) / r.uniform(0.4, 0.62)
        sale, giro, l = r.uniform(5, 11), r.uniform(0, 6.28), r.uniform(4.5, 7.5)
        if not 0 <= e < 1:
            continue
        x, y = m["punta"](q, lado * (3 + sale * (1 - (1 - e) ** 2)))
        g = l * (1 - e) ** 0.7
        if g > 1.8:
            cristal(L, x, y - 7 * e * e, giro + 2 * e, g, max(0.9, g * 0.28), F, (0, 1, 2, 4))
        else:
            cuadro(L, x, y - 7 * e * e, 1.4, 2, F)
    L.contorno(F)


def temp_mazo(L, x, y, k, destello=0.0, ladeo=0.2):
    """El mazo, visto por quien lo recibe: un témpano cuadrado con dos aros de bronce y su mango, un poco ladeado. k = tamaño (1 = 30 de lado)."""
    a = 14 * k
    X, Y = L.X, L.Y
    L.X, L.Y = x + (X - x) * np.cos(ladeo) + (Y - y) * np.sin(ladeo), y - (X - x) * np.sin(ladeo) + (Y - y) * np.cos(ladeo)
    mango = (np.abs(L.X - x) < 3.4 * k) & (L.Y > y) & (L.Y < y + a + 30 * k)
    L.pon(mango, 5, B)
    L.pon(mango & (L.X < x + 0.6 * k), 4, B)
    L.pon(mango & (np.mod(L.Y - y + (L.X - x) * 0.6, 7 * k) < 2.2 * k), 3, B)                  # la correa que lo envuelve
    L.pon((np.abs(L.X - x) < 6.5 * k) & (np.abs(L.Y - y - a - 1.5 * k) < 2.6 * k), 2.6 - destello, B)
    L.pon((np.abs(L.X - x) < a + 1) & (np.abs(L.Y - y) < a + 1), 6, Z)
    bloque(L, x - a, x + a, y - a, y + a, 3.0 - destello, 2.6 * k, Z)
    cara = (np.abs(L.X - x) < a - 1.5 * k) & (np.abs(L.Y - y) < a - 1.5 * k)
    for corre, ancho, tono in ((0, 2.6, 2), (5, 1.0, 1)):                                      # dos vetas del hielo, no una reja
        L.pon(cara & (np.abs(L.X - x + (L.Y - y) - (corre - 1) * k) < ancho * k), tono - destello, Z)
    for s in (-1, 1):                                                                         # los dos aros
        zy = y + s * 9.4 * k
        m = (np.abs(L.Y - zy) < 2.7 * k) & (np.abs(L.X - x) < a + 1.4 * k)
        L.pon(m, 2.8 - destello, B)
        L.pon(m & (L.Y > zy + 1.0 * k), 1.4 - destello, B)
        L.pon(m & (L.Y < zy - 1.5 * k), 4.4, B)
    L.X, L.Y = X, Y


@estampa("EstChicosMazo", amplia=2, nota="el mazazo del guerrero escarchado: el témpano cuadrado de su mazo cae desde arriba, pega con un destello blanco azulado y revienta una corona de picos de hielo con nieve que vuela; de frente y centrado")
def _(L, i, t):
    piso = 13.0
    cae = suave(-0.04, 0.21, t)
    k = 0.42 + 0.58 * cae
    tiembla = -2.0 if 0.2 < t < 0.3 else 0.0
    ym = piso + 15 * k + 34 * (1 - cae) ** 1.5 + tiembla                 # el centro del témpano: baja hasta apoyarse en el piso
    brota = suave(0.2, 0.36, t)
    seca = suave(0.52, 0.9, t)
    if brota > 0:        # la corona: picos desparejos que salen del piso hacia arriba y hacia los lados
        r = np.random.RandomState(4)
        for a, l, w in ((14, 23, 3.4), (33, 17, 2.8), (52, 29, 4.2), (71, 20, 3.0), (93, 33, 4.6), (114, 19, 3.0), (131, 27, 4.0), (150, 16, 2.8), (167, 22, 3.2)):
            f = np.clip(brota * 1.25 - 0.25 * r.uniform(), 0, 1) * (1 - seca) ** (0.7 + 0.6 * r.uniform())
            if l * f > 3:
                b = np.radians(a)
                cristal(L, np.cos(b) * 9.0, piso - 2 + np.sin(b) * 3.0 - 5 * seca, b, l * f * 1.32, w * 1.2 * (0.5 + 0.5 * f) * (1 - 0.5 * seca), Z, hombro=0.3)
        L.limpia(3)
        L.contorno(Z)
    if t < 0.5:
        rompe = suave(0.3, 0.5, t)
        fondo = (L.tono.copy(), L.cual.copy())
        L.tono[:] = -1
        temp_mazo(L, 0, ym, k, 1.6 if 0.2 < t < 0.3 else 0.0)
        L.contorno(Z)
        if rompe > 0:
            antes = (L.tono.copy(), L.cual.copy())
            L.tono[:] = -1
            en_pedazos(L, antes, rompe, 0, ym, 3, 20, 16, 20)
            L.limpia(3)
        vacio = L.tono < 0
        L.tono[vacio], L.cual[vacio] = fondo[0][vacio], fondo[1][vacio]
    if 0.2 < t < 0.4:    # el destello del golpe, a ras del piso
        f = 1 - (t - 0.2) / 0.2
        for lado in (0.0, np.pi):
            pico(L, 0, piso, lado, -2, 31, 3.2 * f + 1.8, 2, Z)
            pico(L, 0, piso, lado, -2, 28, 2.4 * f + 0.6, 0, Z)
    r = np.random.RandomState(8)
    for j in range(11):  # montoncitos de nieve que vuelan y caen
        a, v, vive = np.radians(r.uniform(18, 162)), r.uniform(17, 31), r.uniform(0.5, 0.75)
        q = (t - 0.21 - 0.05 * r.uniform()) / vive
        if 0 <= q < 1:
            s = 1 - (1 - q) ** 2
            bola(L, np.cos(a) * v * s * 1.1, piso + np.sin(a) * v * s * 1.5 - 26 * q * q, 3.6 * (1 - q) ** 0.8 * r.uniform(0.7, 1.2), 0.6 + 2.2 * q, Z, volumen=1.2)
    L.contorno(Z)
    if t <= 0.2:     # las rayas de la caída: a los lados del mango, por donde vino
        for j, dx in enumerate((-13, -7, 11, 16)):
            linea(L, (dx * k * 1.2, ym + 16 * k + 4), (dx * k * 1.2, min(63, ym + 16 * k + 13 + 6 * (j % 2))), 0.6, 0.4, 3, Z)
