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
