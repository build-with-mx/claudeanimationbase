"""Estampados góticos · grupo C: detalles chicos (3-10 cm) y tiras para manga.

Uso:  python3 marca/linea/estampados-goticos/c.py          (todas)
      python3 marca/linea/estampados-goticos/c.py 12 13    (solo esas)

Formas simples y fuertes, casi sin achurado (a 3-10 cm las líneas finas se pierden). Anillo
oscuro de 0.9 mm; las separaciones internas salen como línea oscura.
"""
import math

from comun import D, np, salida, piezas_pedidas, espejar, ANILLO
import partes as P

R = ANILLO['c']
HUECO = 1.1          # < 2 × anillo: sale como línea oscura


# ---------------------------------------------------------------- 10 cruz botonada

def cruz_botonada():
    """Cruz latina con remates de bola trilobulada, punta abajo y un rombo calado en el cruce."""
    L = D.Lienzo(42, 64, px_mm=12, sobre=3)
    c = np.array([0.0, -10.0])
    cruz = P.cruz_latina(c, 58, brazo=17.5, grueso=7.6, remate=4.6)
    L.poner(cruz)
    L.quitar(P.rombo(c, 2.6, 3.4))
    # arista central del palo de abajo (da volumen con una sola línea)
    L.linea(np.array([c + (0, 5.5), c + (0, 34)]), 0.55, v=0)
    espejar(L)
    return L


# ---------------------------------------------------------------- 11 destello

def destello():
    """Estrella de ocho puntas (cuatro largas, cuatro cortas) cada punta larga lleva su arista
    y el centro es un botón redondo."""
    L = D.Lienzo(64, 64, px_mm=12, sobre=3)
    radios = [30, 13, 24, 13, 30, 13, 24, 13]          # arriba, diagonal, derecha, ...
    pts = []
    for i, r in enumerate(radios):
        a = math.radians(-90 + i * 45)
        pts.append((r * math.cos(a), r * math.sin(a)))
        a2 = math.radians(-90 + i * 45 + 22.5)
        pts.append((6.0 * math.cos(a2), 6.0 * math.sin(a2)))
    est = np.array(pts)
    L.poner(est)
    # aristas de las puntas largas
    for i in (0, 2, 4, 6):
        a = math.radians(-90 + i * 45)
        d = np.array([math.cos(a), math.sin(a)])
        L.linea(np.array([d * 6.0, d * (radios[i] - 4.0)]), 0.55, v=0)
    # centro: botón redondo
    L.quitar(D.elipse((0, 0), 5.0, 5.0), margen=0)
    L.poner(D.elipse((0, 0), 4.1, 4.1))
    return L


# ---------------------------------------------------------------- 12 tira de espinas

def tira_espinas():
    """Tira vertical para la manga: dos ramas de espino trenzadas, con púas hacia fuera en cada
    vuelta y las puntas de las ramas afiladas."""
    W, H = 40, 300
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    y0, y1 = -142.0, 142.0
    lam, amp, g = 44.0, 6.6, 5.6
    y = np.linspace(y0, y1, 3000)
    fases = (0.0, math.pi)
    ramas = [np.stack([amp * np.sin(2 * math.pi * (y - y0) / lam + f), y], 1) for f in fases]

    def ancho(s):
        return g * np.clip(np.minimum(s, 1 - s) / 0.035, 0, 1) ** 0.6 + 0.3
    for r in ramas:
        L.poner(P.banda_curva(r, ancho))
    # cruces: en cada cruce va encima una rama, alternando
    n_cruces = int((y1 - y0) / (lam / 2))
    for m in range(1, n_cruces + 1):
        yc = y0 + m * lam / 2
        if yc > y1 - 3:
            break
        r = ramas[m % 2]
        sel = np.abs(r[:, 1] - yc) < lam * 0.2
        seg = r[sel]
        L.quitar(P.banda_curva(seg, g + 2 * HUECO))
        L.poner(P.banda_curva(seg, g))
    # púas: en lo más abierto de cada rama, hacia fuera, alternando la inclinación
    esp = []
    for i, f in enumerate(fases):
        for m in range(-2, 20):
            t = (math.pi / 2 - f + m * math.pi)
            yc = y0 + t / (2 * math.pi) * lam
            if yc < y0 + 10 or yc > y1 - 10:
                continue
            x = amp * math.sin(2 * math.pi * (yc - y0) / lam + f)
            lado = 1 if x > 0 else -1
            incl = -1 if m % 2 == 0 else 1
            d = np.array([lado * math.cos(math.radians(32)), incl * math.sin(math.radians(32))])
            p = np.array([x + lado * g * 0.25, yc])
            esp += D.espina(p, d, 7.4, g * 0.52, curva=0.12 * incl * lado)
    L.quitar(esp, margen=HUECO * 0.8)
    L.poner(esp)
    return L


# ---------------------------------------------------------------- 13 tira de cadena

def tira_cadena():
    """Tira vertical de cadena: eslabones de frente (con ventana) y de canto, alternados; los de
    canto llevan una línea de arista."""
    W, H = 30, 300
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    camino = np.array([(0.0, -141.0), (0.0, 141.0)])
    frente, canto = P.cadena_eslabones(camino, largo=22.0, ancho=14.0, grueso=3.4, inicio=0.0)
    # que la cadena quede centrada: medir lo que ocupa y moverla
    ys = np.concatenate([e[:, 1] for e, _ in frente] + [b[:, 1] for b in canto])
    dy = -(ys.min() + ys.max()) / 2
    frente = [(D.mover(e, 0, dy), D.mover(v, 0, dy)) for e, v in frente]
    canto = [D.mover(b, 0, dy) for b in canto]
    P.dibujar_cadena(L, frente, canto, HUECO)
    for b in canto:
        c = b.mean(0)
        L.linea(np.array([c + (0.9, -6.0), c + (0.9, 6.0)]), 0.5, v=0)
    return L


# ---------------------------------------------------------------- 14 daga chica

def daga_chica():
    """Daga gótica chica apuntando hacia abajo, sin achurado: arista, guarda de bolas, puño y
    pomo de rueda."""
    L = D.Lienzo(32, 100, px_mm=14, sobre=3)
    p = P.daga(largo_hoja=104, ancho_hoja=17, ancho_guarda=48, largo_puno=32, r_pomo=8, grueso_guarda=7)
    total = p['y_pomo_fin'] + 104 + 7 / 2
    k = 92 / total
    centro_y = (p['y_pomo_fin'] - (104 + 7 / 2 - 1)) / 2 * k
    q = P.transformar_partes(p, 180, (0.0, centro_y), escala=k)
    P.dibujar_arma(L, q, R, HUECO, sombrear=False, puno_rayas=False)
    # puño: tres vueltas de alambre como líneas
    pie, boca = q['eje_puno']
    for t in (0.3, 0.55, 0.8):
        m = pie + (boca - pie) * t
        L.linea(np.array([m + (-2.6, -0.8), m + (2.6, 0.8)]), 0.5, v=0)
    espejar(L)
    return L


# ---------------------------------------------------------------- 15 rosario

def rosario():
    """Tira de rosario: cuentas en un cordón, una cuenta grande cada siete, una medalla en rombo
    y una cruz botonada colgando abajo."""
    W, H = 34, 230
    L = D.Lienzo(W, H, px_mm=12, sobre=3)
    y_top, y_med = -111.0, 44.0
    L.poner(P.rect(-0.8, y_top, 0.8, y_med))
    cuentas = []
    y = y_top + 4.6
    i = 0
    while y < y_med - 12:
        grande = i % 8 == 7
        r = 5.4 if grande else 4.0
        if grande:
            y += 1.6
        cuentas.append((np.array([0.0, y]), r))
        y += r + (5.4 if grande else 4.0) + 2.6 + (1.6 if grande else 0)
        i += 1
    for c, r in cuentas:
        P.encima(L, D.elipse(c, r, r, n=120), HUECO)
        # sombra: media luna oscura abajo a la derecha
        L.linea(P.arco(c, r - 1.35, 0, 100, 30), 0.55, v=0)
    # medalla en rombo con una cruz calada
    m = np.array([0.0, y_med])
    P.encima(L, P.rombo(m, 9.0, 11.5), HUECO)
    L.quitar(P.rect(-1.0, y_med - 5.5, 1.0, y_med + 5.5))
    L.quitar(P.rect(-3.8, y_med - 2.6, 3.8, y_med - 0.6))
    # cordón a la cruz y cruz
    L.poner(P.rect(-0.8, y_med + 11, 0.8, y_med + 17))
    cc = np.array([0.0, y_med + 17 + 16.5])
    cruz = P.cruz_latina(cc, 50, brazo=15.5, grueso=6.6, remate=4.0)
    P.encima(L, cruz, HUECO)
    L.quitar(P.rombo(cc, 2.2, 2.9))
    espejar(L)
    return L


# ---------------------------------------------------------------- 16 clavo

def clavo():
    """Clavo forjado de cabeza cuadrada, de sección cuadrada: cara de luz y cara de sombra con
    arista al centro y dos líneas en la sombra."""
    L = D.Lienzo(24, 96, px_mm=14, sobre=3)
    yt, yb = -44.0, 45.0
    cab = np.array([(-10, yt), (10, yt), (11, yt + 3.0), (8.5, yt + 6.5), (-8.5, yt + 6.5), (-11, yt + 3.0)])
    P.encima(L, cab, HUECO)
    L.linea(np.array([(-10.4, yt + 3.0), (10.4, yt + 3.0)]), 0.5, v=0)
    s0 = yt + 6.5
    vastago = np.array([(-4.4, s0), (4.4, s0), (3.4, yb - 14), (0.0, yb), (-3.4, yb - 14)])
    P.encima(L, vastago, HUECO)
    L.linea(np.array([(0.0, s0 + 1.0), (0.0, yb - 1.5)]), 0.5, v=0)
    for dx in (1.5, 2.8):
        L.linea(np.array([(dx, s0 + 3.0), (dx * 0.78, yb - 16 + dx * 2)]), 0.45, v=0)
    return L


# ---------------------------------------------------------------- 17 alas chicas

def alas_chicas():
    """Par de alas abiertas (sin nada al centro: van sobre otra pieza o solas en la nuca)."""
    L = D.Lienzo(96, 66, px_mm=12, sobre=3)
    k = 0.235          # a escala 1 un ala mide x -12..181, y -192..57 desde la raíz
    der = P.ala((3.0, 68 * k), escala=k, giro=0, n_plumas=9, filas=2)
    izq = P.espejo_ala(der)
    for a in (izq, der):
        P.dibujar_ala(L, a, R, HUECO, sombrear=False, raquis=True)
    espejar(L)
    return L


# ---------------------------------------------------------------- 18 sello

def sello():
    """Sello de lacre sin letras: borde de cera irregular, anillo de puntos y una cruz con
    resplandor de puntas en el disco del centro."""
    L = D.Lienzo(72, 72, px_mm=12, sobre=3)
    rng = np.random.default_rng(7)
    th = np.linspace(0, 2 * math.pi, 400, endpoint=False)
    k = rng.uniform(0, 2 * math.pi, 3)
    r = 33.0 + 1.0 * np.sin(5 * th + k[0]) + 0.7 * np.sin(9 * th + k[1]) + 0.5 * np.sin(13 * th + k[2])
    L.poner(np.stack([r * np.cos(th), r * np.sin(th)], 1))
    # disco hundido: anillo oscuro
    L.quitar(D.elipse((0, 0), 24.0, 24.0), margen=0)
    L.poner(D.elipse((0, 0), 23.0, 23.0))
    # anillo de puntos calados entre el disco y el borde
    for i in range(16):
        a = 2 * math.pi * i / 16
        L.quitar(D.elipse((28.4 * math.cos(a), 28.4 * math.sin(a)), 1.8, 1.8, n=40))
    # cruz con cuatro puntas de resplandor en las diagonales
    c = np.array([0.0, -1.5])
    for i in range(4):
        a = math.radians(45 + 90 * i)
        d = np.array([math.cos(a), math.sin(a)])
        P.encima(L, D.espina(c + d * 6.0, d, 12.0, 3.4), HUECO)
    cruz = P.cruz_latina(c, 36, brazo=11.5, grueso=5.6, remate=3.4)
    P.encima(L, cruz, HUECO)
    espejar(L)
    return L


PIEZAS = {
    10: (cruz_botonada, 'cruz-botonada', 'Cruz botonada'),
    11: (destello, 'destello', 'Destello de ocho puntas'),
    12: (tira_espinas, 'tira-espinas', 'Tira de espinas para manga'),
    13: (tira_cadena, 'tira-cadena', 'Tira de cadena para manga'),
    14: (daga_chica, 'daga-chica', 'Daga chica'),
    15: (rosario, 'rosario', 'Tira de rosario'),
    16: (clavo, 'clavo', 'Clavo forjado'),
    17: (alas_chicas, 'alas-chicas', 'Alas chicas'),
    18: (sello, 'sello', 'Sello de lacre sin letras'),
}

if __name__ == '__main__':
    for n in piezas_pedidas(PIEZAS):
        f, nombre, titulo = PIEZAS[n]
        salida(f(), n, nombre, titulo, R)
