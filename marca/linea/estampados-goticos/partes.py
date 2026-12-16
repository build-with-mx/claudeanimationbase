"""Partes que comparten los estampados góticos: espada, daga, corazón, alas, cadena, alambre de
púas, rama de espinas, rayos y arcos góticos.

Todo en mm, origen al centro del lienzo, y hacia abajo (como `dibujo.Lienzo`). Cada parte se
dibuja en coordenadas propias (apuntando hacia arriba) y se lleva a su lugar con `colocar`.
La luz viene de arriba a la izquierda (convención de `drawing-rules.md`, ley 5): las sombras y el
achurado van abajo y a la derecha de cada forma.
"""
import math

import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union

from comun import D

LUZ = np.array([-0.55, -0.835])          # dirección hacia la luz (arriba a la izquierda), unitaria


# ---------------------------------------------------------------- geometría básica

def rect(x0, y0, x1, y1):
    return np.array([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], float)


def arco(c, r, a0, a1, n=None):
    """Arco de circunferencia (grados; con y hacia abajo, 90° apunta abajo)."""
    if n is None:
        n = max(6, int(abs(a1 - a0) / 1.2) + 1)
    a = np.radians(np.linspace(a0, a1, n))
    return np.stack([c[0] + r * np.cos(a), c[1] + r * np.sin(a)], 1)


def ojiva(w, r, y0=0.0):
    """Arco apuntado de (-w/2, y0) a (w/2, y0), punta hacia arriba; r = radio de cada arco."""
    cx = r - w / 2
    phi = math.degrees(math.acos(min(1.0, cx / r)))
    izq = arco((cx, y0), r, 180, 180 + phi)
    der = arco((-cx, y0), r, -phi, 0)
    return np.vstack([izq, der[1:]])


def alto_ojiva(w, r):
    cx = r - w / 2
    return math.sqrt(r * r - cx * cx)


def lanceta(w, r, y_pie, y_arranque):
    """Ventana apuntada: lados rectos de y_pie a y_arranque y arco encima."""
    return np.vstack([[(-w / 2, y_pie)], ojiva(w, r, y_arranque), [(w / 2, y_pie)]])


def mitad(izq):
    """Contorno cerrado a partir de su mitad izquierda (de abajo a la punta), reflejado en x = 0."""
    izq = np.asarray(izq, float)
    return np.vstack([izq, D.espejo(izq)[1:]])


def cadena(*tramos):
    out = [np.asarray(tramos[0], float)]
    for t in tramos[1:]:
        out.append(np.asarray(t, float)[1:])
    return np.vstack(out)


def rombo(c, rx, ry=None):
    ry = rx if ry is None else ry
    return np.array([(c[0], c[1] - ry), (c[0] + rx, c[1]), (c[0], c[1] + ry), (c[0] - rx, c[1])], float)


def colocar(formas, ang, pos=(0.0, 0.0), escala=1.0):
    """Formas dibujadas apuntando hacia arriba: escala, gira (0 arriba, 90 a la derecha, 180
    abajo, -90 a la izquierda; positivo = horario) y lleva a `pos`."""
    if escala != 1.0:
        formas = D.escalar(formas, escala)
    return D.mover(D.rotar(formas, ang), pos[0], pos[1])


def a_poly(f):
    p = Polygon(np.asarray(f, float))
    return p if p.is_valid else p.buffer(0)


def de_poly(g):
    """Shapely → lista de anillos exteriores (N×2). Los agujeros se ignoran."""
    out = []
    geoms = getattr(g, 'geoms', [g])
    for p in geoms:
        if p.is_empty or not hasattr(p, 'exterior'):
            continue
        out.append(np.asarray(p.exterior.coords, float)[:-1])
    return out


def union(*formas):
    return de_poly(unary_union([a_poly(f) for f in D._lista(list(formas)) if len(f) >= 3]))


def engrosar(f, mm):
    return de_poly(a_poly(f).buffer(mm, join_style=1))


def banda_curva(c, ancho, paso=0.3):
    """Polígono (un solo anillo) de una curva con ancho variable (número, función de s o arreglo).
    Las puntas quedan romas si el ancho no llega a 0."""
    c = D.remuestrear(np.asarray(c, float), paso)
    n = len(c)
    s = np.linspace(0, 1, n)
    if callable(ancho):
        w = np.asarray(ancho(s), float)
    elif np.ndim(ancho) == 0:
        w = np.full(n, float(ancho))
    else:
        w = np.interp(s, np.linspace(0, 1, len(ancho)), np.asarray(ancho, float))
    nr = D.normales(c)
    izq = c + nr * (w[:, None] / 2)
    der = c - nr * (w[:, None] / 2)
    return np.vstack([izq, der[::-1]])


def encima(L, formas, margen=1.3):
    """Pone las formas delante de lo que ya hay: primero recorta un hueco alrededor (al exportar,
    un hueco más angosto que 2 × anillo sale como línea oscura de separación)."""
    L.quitar(formas, margen=margen)
    L.poner(formas)


def tono_lateral(n_lado, base=0.55):
    """Tono de una cara plana según hacia dónde mira (n_lado unitario, en el plano): de cara a la
    luz 0, de espaldas `base` + 0.4."""
    d = float(np.dot(n_lado, LUZ))
    return float(np.clip(base - 0.45 * d, 0, 1))


# ---------------------------------------------------------------- espada y daga

def hoja_filo(largo, ancho, punta=0.16, estrecha=0.3):
    """Hoja recta de doble filo apuntando hacia arriba desde y=0: ancho en la base, se estrecha un
    `estrecha` hasta el arranque de la punta (último `punta` del largo), que es casi recta y aguda.
    Devuelve (contorno, filo_izq, filo_der) con los filos de la base a la punta."""
    t = np.linspace(0, 1, 200)
    hw = ancho / 2 * (1 - estrecha * t)
    tp = 1 - punta
    m = t > tp
    u = (t[m] - tp) / punta
    hw[m] = ancho / 2 * (1 - estrecha * tp) * np.clip(1 - u, 0, 1) ** 0.8
    y = -t * largo
    izq = np.stack([-hw, y], 1)
    der = np.stack([hw, y], 1)
    cont = np.vstack([izq, der[::-1][1:-1]])
    return cont, izq, der


def guarda_gotica(ancho, grueso, caida=0.10, r_bola=None):
    """Guarda (gavilanes) que se curvan un poco hacia la hoja, se afinan y rematan en una bola.
    Centro en (0, 0), hoja hacia y < 0. Devuelve (barra, bolas)."""
    hw = ancho / 2
    r_bola = r_bola or grueso * 0.62
    s = np.linspace(0, 1, 80)
    xf = hw - r_bola
    cx = s * xf
    cy = -caida * hw * s ** 2.0
    g = lambda q: grueso * (1 - 0.45 * q ** 1.2)
    der = banda_curva(np.stack([cx, cy], 1), g, paso=0.25)
    barra = union(der, D.espejo(der), rect(-grueso, -grueso / 2, grueso, grueso / 2))[0]
    # la bola sigue la tangente del gavilán
    ang = math.atan2(-2.0 * caida * hw, xf)
    cb = np.array([xf + 0.55 * r_bola * math.cos(ang), -caida * hw + 0.55 * r_bola * math.sin(ang)])
    bola = D.elipse(cb, r_bola, r_bola, n=90)
    return barra, [bola, D.espejo(bola)]


def espada(largo_hoja=230.0, ancho_hoja=20.0, ancho_guarda=86.0, largo_puno=56.0, r_pomo=11.0,
           grueso_guarda=7.5):
    """Espada larga gótica apuntando hacia arriba; origen en el centro de la guarda.
    Devuelve un dict de partes (polígonos) y líneas guía."""
    y0 = -grueso_guarda / 2
    hoja, fi, fd = hoja_filo(largo_hoja, ancho_hoja)
    hoja = D.mover(hoja, 0, y0 + 1.0)
    fi, fd = D.mover(fi, 0, y0 + 1.0), D.mover(fd, 0, y0 + 1.0)
    arista = np.array([(0, y0 - 9.0), (0, y0 + 1.0 - largo_hoja * 0.97)])
    barra, remates = guarda_gotica(ancho_guarda, grueso_guarda, caida=0.10)
    # escudete: punta gótica corta que baja sobre la hoja desde la guarda
    esc_w = ancho_hoja * 0.34
    escudete = mitad(np.array([(-esc_w, y0 + 1), (-esc_w, y0 - 2.5), (0, y0 - 9.5)]))
    # puño: barril, con virola arriba y abajo
    y1 = grueso_guarda / 2
    yp = y1 + largo_puno
    t = np.linspace(0, 1, 40)
    hwp = 4.6 + 1.0 * np.sin(np.pi * t)
    puno = np.vstack([np.stack([-hwp, y1 + t * largo_puno], 1), np.stack([hwp, y1 + t * largo_puno], 1)[::-1]])
    vir1 = rect(-6.2, y1 - 0.5, 6.2, y1 + 3.0)
    vir2 = rect(-6.2, yp - 3.0, 6.2, yp + 0.6)
    # pomo de rueda con botón
    cp = np.array([0.0, yp + r_pomo - 0.4])
    pomo = D.elipse(cp, r_pomo, r_pomo, n=160)
    boton = mitad(np.array([(-3.2, cp[1] + r_pomo - 1.5), (-3.2, cp[1] + r_pomo + 2.2), (0, cp[1] + r_pomo + 4.6)]))
    return {'hoja': hoja, 'filo_i': fi, 'filo_d': fd, 'arista': arista, 'barra': barra,
            'remates': remates, 'escudete': escudete, 'puno': puno, 'virolas': [vir1, vir2],
            'pomo': pomo, 'centro_pomo': cp, 'r_pomo': r_pomo, 'boton': boton,
            'eje_puno': (np.array([0.0, yp]), np.array([0.0, y1])), 'y_pomo_fin': cp[1] + r_pomo + 4.6}


def daga(largo_hoja=110.0, ancho_hoja=16.0, ancho_guarda=46.0, largo_puno=34.0, r_pomo=7.0,
         grueso_guarda=6.0):
    """Daga: la misma construcción que la espada, más corta y con la hoja más ancha."""
    return espada(largo_hoja, ancho_hoja, ancho_guarda, largo_puno, r_pomo, grueso_guarda)


def transformar_partes(p, ang, pos, escala=1.0):
    out = {}
    for k, v in p.items():
        if k in ('r_pomo', 'y_pomo_fin'):
            out[k] = v * escala
        elif k == 'centro_pomo':
            out[k] = colocar(np.asarray(v)[None], ang, pos, escala)[0]
        elif k == 'eje_puno':
            out[k] = tuple(colocar(np.asarray(q)[None], ang, pos, escala)[0] for q in v)
        else:
            out[k] = colocar(v, ang, pos, escala)
    out['ang'] = ang
    return out


def dibujar_arma(L, p, anillo, hueco=1.3, sombrear=True, paso=1.5, cruzado=None, puno_rayas=True):
    """Dibuja una espada o daga ya colocada (`transformar_partes`), de atrás hacia delante:
    hoja, guarda, puño, pomo."""
    ang = math.radians(p['ang'])
    eje = np.array([math.sin(ang), -math.cos(ang)])       # de la guarda a la punta
    lat = np.array([-eje[1], eje[0]])                     # a un lado del eje
    lado = 1 if np.dot(lat, LUZ) < 0 else -1              # lado en sombra
    a0, a1 = p['arista'][0], p['arista'][1]
    largo_a = float(np.linalg.norm(a1 - a0))
    encima(L, p['hoja'], hueco)
    if sombrear:
        # mitad en sombra: líneas a lo largo de la arista, más gruesas junto a ella, que se
        # afilan hacia el filo y hacia la punta
        def tono(X, Y):
            u = ((X - a0[0]) * lat[0] + (Y - a0[1]) * lat[1]) * lado
            v = ((X - a0[0]) * eje[0] + (Y - a0[1]) * eje[1]) / largo_a
            t = 0.95 - 0.055 * np.clip(u, 0, 30) - 0.5 * np.clip((v - 0.7) / 0.3, 0, 1)
            return np.where(u > 0.3, t, 0.0)
        guia = np.array([a0 - eje * 40, a1 + eje * 40])
        D.achurado(L, p['hoja'], guia, tono, paso_mm=paso, contorno_mm=anillo, desde=0.3, hasta=0.75,
                   cruzado=cruzado, fase=0.5)
    L.linea(p['arista'], 0.7, v=0)
    # guarda
    encima(L, [p['barra']] + list(p['remates']), hueco)
    encima(L, p['escudete'], hueco)
    # puño: vueltas de alambre que nacen en el lado de la sombra
    encima(L, p['puno'], hueco)
    if puno_rayas:
        pie, boca = p['eje_puno']
        e2 = (boca - pie) / np.linalg.norm(boca - pie)
        l2 = np.array([-e2[1], e2[0]])
        l2 = l2 if np.dot(l2, LUZ) < 0 else -l2

        def tono_p(X, Y):
            u = (X - pie[0]) * l2[0] + (Y - pie[1]) * l2[1]
            return np.clip(0.55 + u / 9.0, 0, 1)
        D.achurado(L, p['puno'], ('eje', pie, boca, 0.28), tono_p, paso_mm=max(paso, 1.6), contorno_mm=anillo,
                   desde=0.2, hasta=0.6, margen=0.6, punta_mm=2.0)
    encima(L, p['virolas'], hueco * 0.8)
    encima(L, [p['boton']], hueco * 0.8)
    encima(L, [p['pomo']], hueco)
    cp, rp = p['centro_pomo'], p['r_pomo']
    L.quitar(D.elipse(cp, rp * 0.6, rp * 0.6))
    L.poner(D.elipse(cp, rp * 0.6 - 0.7, rp * 0.6 - 0.7))


# ---------------------------------------------------------------- corazón, llamas, corona

def contorno_corazon(c, ancho, punta=1.18, muesca=6.0):
    """Corazón con hombros llenos y punta un poco alargada (simétrico)."""
    p = D.corazon((0, 0), ancho, n=900, punta=punta)
    x, y = p[:, 0].copy(), p[:, 1].copy()
    arriba = np.clip(-y / (ancho * 0.18), 0, 1) ** 1.5
    y -= muesca * np.exp(-(x / (ancho * 0.12)) ** 2) * arriba
    return np.stack([x, y], 1) + c


def relieve(forma, caja, res=2.0, blur=0.22):
    """Altura 0..1 de un cojín con la silueta `forma`: función z(X, Y) en mm (para guías de campo)."""
    from PIL import Image, ImageDraw, ImageFilter
    x0, y0, x1, y1 = (float(v) for v in caja)
    W, H = int((x1 - x0) * res) + 2, int((y1 - y0) * res) + 2
    im = Image.new('L', (W, H), 0)
    ImageDraw.Draw(im).polygon([tuple((q - (x0, y0)) * res) for q in np.asarray(forma)], fill=255)
    r = blur * min(x1 - x0, y1 - y0) * res
    z = np.asarray(im.filter(ImageFilter.GaussianBlur(r)), float) / 255
    z = np.clip((z - 0.25) / 0.75, 0, 1) ** 0.6

    def f(X, Y):
        i = np.clip(((Y - y0) * res).astype(int), 0, H - 1)
        j = np.clip(((X - x0) * res).astype(int), 0, W - 1)
        return z[i, j]
    return f


def lengua(base, puntos, ancho, curva=0.85):
    """Lengua de fuego: banda a lo largo de una curva suave por `puntos` (desde la base), ancho
    `ancho` en la base que se afila hasta una punta aguda."""
    c = D.suave(np.vstack([base, puntos]), 20)
    w = lambda s: ancho * (1 - s) ** curva * (0.85 + 0.3 * np.sin(np.pi * s * 0.9))
    return banda_curva(c, w, paso=0.25), c


def llamas(c, ancho, alto, hueco=1.3):
    """Corona de llamas simétrica que nace en c: cinco lenguas separadas (la central más alta, las
    de los lados se abren y se curvan hacia fuera con la punta hacia arriba). Devuelve la lista de
    lenguas de atrás hacia delante (las de fuera primero)."""
    F = []
    # (x base, ancho base, puntos de la línea media relativos a (x base, c_y), en fracción)
    defs = [(-0.34, 0.20, [(-0.16, -0.30), (-0.34, -0.50), (-0.36, -0.70), (-0.26, -0.84)]),
            (-0.17, 0.22, [(-0.07, -0.40), (-0.16, -0.68), (-0.08, -0.92), (-0.13, -1.08)])]
    for xb, wb, pts in defs:
        b = np.array([c[0] + xb * ancho, c[1]])
        q = np.array([(b[0] + dx * ancho, c[1] + dy * alto) for dx, dy in pts])
        f, _ = lengua(b, q, wb * ancho, curva=1.0)
        F.append([f, D.espejo(f, c[0])])
    # central: ojival y simétrica, la más alta
    izq = D.bez((c[0] - 0.13 * ancho, c[1] + 1), (c[0] - 0.17 * ancho, c[1] - 0.45 * alto),
                (c[0] - 0.02 * ancho, c[1] - 0.80 * alto), (c[0], c[1] - 1.25 * alto), 60)
    F.append([mitad(izq - (c[0], 0)) + (c[0], 0)])
    return F


def cruz_latina(c, alto, brazo=None, grueso=None, remate=None):
    """Cruz latina con remates de bola trilobulada (botonada) en los tres extremos de arriba y una
    punta abajo. c = cruce de los brazos."""
    g = grueso or alto * 0.13
    brazo = brazo or alto * 0.34
    rb = remate or g * 0.75
    arriba = alto * 0.33
    abajo = alto - arriba
    F = [rect(c[0] - g / 2, c[1] - arriba + rb * 0.6, c[0] + g / 2, c[1] + abajo - g * 0.6),
         rect(c[0] - brazo + rb * 0.6, c[1] - g / 2, c[0] + brazo - rb * 0.6, c[1] + g / 2)]
    for d in ((0, -1), (-1, 0), (1, 0)):
        d = np.array(d, float)
        n = np.array([-d[1], d[0]])
        e = np.array(c) + d * ((arriba if d[1] else brazo) - rb)
        F.append(D.elipse(e, rb, rb, n=60))
        F.append(D.elipse(e - d * rb * 0.35 + n * rb * 0.95, rb * 0.62, rb * 0.62, n=50))
        F.append(D.elipse(e - d * rb * 0.35 - n * rb * 0.95, rb * 0.62, rb * 0.62, n=50))
    F.append(mitad(np.array([(c[0] - g / 2, c[1] + abajo - g * 1.6), (c[0] - g * 0.95, c[1] + abajo - g * 0.9),
                             (c[0], c[1] + abajo)]) - (c[0], 0)) + (c[0], 0))
    return union(*F)


def corona(centro, rx, ry, k, amp, grueso, giro=0.0, n=3000):
    """Corona de espinas: dos ramas trenzadas alrededor de una elipse (th de 0 a 2·pi; th en (0, pi)
    es el frente, abajo en pantalla). Devuelve un dict con las ramas (curvas cerradas), th, la
    base y los cruces [(th, rama de encima)]."""
    th = np.linspace(0, 2 * math.pi, n, endpoint=False)
    base = D.rotar(np.stack([rx * np.cos(th), ry * np.sin(th)], 1), giro) + centro
    nb = D.normales(np.vstack([base[-1:], base, base[:1]]))[1:-1]
    ramas = [base + nb * (amp * np.sin(k * th + f))[:, None] for f in (0.0, math.pi)]
    cruces = [(m * math.pi / k, m % 2) for m in range(2 * k)]
    return {'ramas': ramas, 'th': th, 'base': base, 'nb': nb, 'cruces': cruces, 'k': k, 'amp': amp,
            'grueso': grueso}


def lienzo_como(L):
    return D.Lienzo(L.ancho, L.alto, L.px_mm, L.sobre)


def componer(L, C, Cg, zona=None):
    """Pega la capa C delante de lo que hay en L: recorta Cg (C engrosada con el hueco) y pone C,
    solo dentro de `zona` (formas en mm; None = todo)."""
    from PIL import Image, ImageDraw, ImageChops
    caja = Cg.img.getbbox()
    if caja is None:
        return
    a = L.img.crop(caja)
    c = C.img.crop(caja)
    g = Cg.img.crop(caja)
    if zona is not None:
        Z = Image.new('L', L.img.size, 0)
        dz = ImageDraw.Draw(Z)
        for p in D._lista(zona):
            dz.polygon(L._px(p), fill=255)
        z = Z.crop(caja)
        c = ImageChops.multiply(c, z)
        g = ImageChops.multiply(g, z)
    a = ImageChops.subtract(a, g)
    a = ImageChops.lighter(a, c)
    L.img.paste(a, caja[:2])
    L.d = ImageDraw.Draw(L.img)


def _tramo(c, th, a, b):
    """Puntos de la curva cerrada con th en [a, b] (a < b, puede pasar de 2·pi)."""
    t = np.concatenate([th, th + 2 * math.pi])
    cc = np.vstack([c, c])
    m = (t >= a) & (t <= b)
    return cc[m]


def capa_corona(L, co, hueco, espina=None, rng=None, cada=1, hueco_ext=None):
    """La corona entera en dos lienzos nuevos: (C, Cg) = la corona con sus cruces y espinas, y la
    misma engrosada `hueco` (para recortar lo que tapa). Se pega con `componer`, por mitades:
    la de atrás antes del corazón y la de delante después (zona = medio plano del eje mayor)."""
    C, Cg = lienzo_como(L), lienzo_como(L)
    he = hueco if hueco_ext is None else hueco_ext
    g, th, k = co['grueso'], co['th'], co['k']
    cerrar = lambda r: np.vstack([r, r[:3]])
    for r in co['ramas']:
        C.poner(banda_curva(cerrar(r), g))
        Cg.poner(banda_curva(cerrar(r), g + 2 * he))
    dt = math.pi / k
    for t0, cual in co['cruces']:
        seg = _tramo(co['ramas'][cual], th, t0 - 0.55 * dt + 2 * math.pi, t0 + 0.55 * dt + 2 * math.pi) \
            if t0 - 0.55 * dt < 0 else _tramo(co['ramas'][cual], th, t0 - 0.55 * dt, t0 + 0.55 * dt)
        C.quitar(banda_curva(seg, g + 2 * hueco))
        C.poner(banda_curva(seg, g))
    if espina:
        out = []
        for i, f in enumerate((0.0, math.pi)):
            for m in range(0, 2 * k, cada):
                t = ((math.pi / 2 + m * math.pi - f) / k) % (2 * math.pi)
                j = int(np.argmin(np.abs(th - t)))
                if min(abs(math.sin(th[j])), 1) < 0.45:      # en los costados la corona da la vuelta
                    continue
                nr = co['nb'][j] * np.sign(math.sin(k * th[j] + f))
                tg = np.array([nr[1], -nr[0]])
                lado = 1 if (m // 2) % 2 == 0 else -1
                p = co['ramas'][i][j] + nr * g * 0.3
                j2 = rng.uniform(0.85, 1.1) if rng is not None else 1.0
                d = nr * math.cos(math.radians(30)) + tg * lado * math.sin(math.radians(30))
                out += D.espina(p, d, espina * j2, g * 0.55, curva=0.12 * lado)
        C.quitar(out, margen=hueco * 0.8)
        C.poner(out)
        Cg.poner(out, margen=he)
    return C, Cg


def medio_plano(centro, giro, abajo=True, R=2000.0):
    """Polígono del medio plano bajo (o sobre) la recta por `centro` girada `giro` grados."""
    q = np.array([(-R, 0), (R, 0), (R, R), (-R, R)], float)
    if not abajo:
        q[:, 1] *= -1
    return D.rotar(q, giro) + centro


# ---------------------------------------------------------------- alas

def pluma(base, ang, largo, ancho, curva=0.06, punta=0.30, redonda=False):
    """Pluma: banda a lo largo de una línea media algo curva que sale de `base` a `ang` grados
    (0 = derecha, 90 = abajo). Sale angosta, se ensancha y acaba en punta (o redonda).
    Devuelve (contorno, línea media)."""
    a = math.radians(ang)
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]])
    b = np.asarray(base, float)
    c = D.bez2(b, b + d * largo * 0.5 + n * curva * largo, b + d * largo, 40)

    def w(s):
        sube = np.clip(s / 0.14, 0, 1) ** 0.5
        u = np.clip((s - (1 - punta)) / punta, 0, 1)
        baja = np.sqrt(1 - u ** 2) if redonda else (1 - u ** 1.6) ** 0.75
        return ancho * (0.45 + 0.55 * sube) * baja
    return banda_curva(c, w, paso=0.25), c


def ala(raiz=(0.0, 0.0), escala=1.0, n_plumas=15, filas=3, giro=0.0):
    """Ala derecha extendida (la izquierda con D.espejo): sube del hombro a la muñeca y abre las
    remeras en abanico. Devuelve dict: 'plumas' (lista de filas, de atrás hacia delante; cada fila
    de la punta del ala hacia el hombro: [(contorno, línea media)]), 'hombro' (masa del borde de
    ataque, va encima de todo) y 'brazo' (curva del borde de ataque)."""
    R = np.asarray(raiz, float)
    k = escala
    brazo_pts = np.array([(0, 0), (12, -40), (36, -78), (72, -104), (112, -116)]) * k + R
    brazo = D.suave(brazo_pts, 30)
    filas_out = []
    conf = [(1.00, n_plumas, 0.0), (0.52, n_plumas - 4, 6.0), (0.30, n_plumas - 6, 11.0)][:filas]
    for fi, (fl, nf, off) in enumerate(conf):
        fila = []
        for i in range(0 if fi == 0 else 1, nf):
            u = 1 - i / (nf - 1)                         # de la punta (1) al hombro (0)
            uu = 0.03 + 0.95 * u if fi == 0 else 0.05 + 0.70 * u
            p, t, nr = D.en(brazo, uu)
            ang = 96 - 150 * u ** 1.05
            if fi == 0:
                largo = (60 + 54 * math.sin(math.pi * min(1, u * 1.2) * 0.5) ** 1.4) * k
                if u > 0.86:
                    largo *= 1 - 1.0 * (u - 0.86)
                ancho = 16.0 * k
            else:
                largo = (52 + 30 * u) * fl * k
                ancho = (17.0 - 3 * fi) * k
            # nacen debajo del borde de ataque (hacia dentro del ala)
            b = p + np.array([0.0, 1.0]) * (off + 2.0) * k
            fila.append(pluma(b, ang, largo, ancho, curva=0.05, punta=0.32 if fi == 0 else 0.5,
                              redonda=fi > 0))
        filas_out.append(fila)
    c = D.remuestrear(brazo, 0.5)
    c = c[:int(len(c) * 0.97)]
    nr = D.normales(c)
    nr = nr * np.sign(nr[len(nr) // 2, 1] + 1e-9)          # hacia dentro del ala (abajo)
    sv = np.linspace(0, 1, len(c))
    w = (15 * (1 - sv) ** 0.8 + 3.0) * k
    arriba_ = c - nr * 1.0
    festones = 7
    q = (sv * festones) % 1.0
    w = w * (1 + 0.22 * np.sqrt(np.clip(1 - (2 * q - 1) ** 2, 0, 1)) * (sv < 0.97))
    abajo_ = c + nr * w[:, None]
    # punta redondeada del hombro
    pt = D.bez(arriba_[-1], arriba_[-1] + (c[-1] - c[-8]) * 0.8, abajo_[-1] + (c[-1] - c[-8]) * 0.8, abajo_[-1], 16)
    hombro = np.vstack([arriba_, pt[1:-1], abajo_[::-1]])
    out = {'plumas': filas_out, 'brazo': brazo, 'brazo_pts': brazo_pts, 'hombro': hombro}
    if giro:
        g = lambda f: D.rotar(f, giro, R)
        out = {'plumas': [[(g(c), g(cl)) for c, cl in fila] for fila in filas_out], 'brazo': g(brazo),
               'brazo_pts': g(brazo_pts), 'hombro': g(hombro)}
    return out


def dibujar_ala(L, a, anillo, hueco=1.3, sombrear=True, paso=1.5, raquis=True):
    """Dibuja un ala de `ala()` (o su espejo con `espejo_ala`): remeras, coberteras y hombro, de
    atrás hacia delante. Cada remera lleva su raquis (línea al centro) y, con `sombrear`, unas
    líneas a lo largo del lado en sombra junto a la base (la tapa la pluma de encima)."""
    for fi, fila in enumerate(a['plumas']):
        for cont, cl in fila:
            encima(L, cont, hueco)
            if not sombrear and not raquis:
                continue
            d = cl[-1] - cl[0]
            largo = float(np.linalg.norm(d))
            d = d / largo
            n = np.array([-d[1], d[0]])
            lado = 1 if np.dot(n, LUZ) < 0 else -1          # lado de la sombra
            if sombrear and fi == 0:
                b0 = cl[0]

                def tono(X, Y, b0=b0, d=d, n=n, lado=lado, largo=largo):
                    s = ((X - b0[0]) * d[0] + (Y - b0[1]) * d[1]) / largo
                    u = ((X - b0[0]) * n[0] + (Y - b0[1]) * n[1]) * lado
                    return np.where(u > 0.8, np.clip(1.05 - 1.25 * s, 0, 1), 0.0)
                D.achurado(L, cont, cl, tono, paso_mm=paso, contorno_mm=anillo, desde=0.25, hasta=0.7,
                           margen=0.7)
            if raquis and fi == 0:
                q = cl[int(len(cl) * 0.10):int(len(cl) * 0.78)]
                L.quitar(banda_curva(q, lambda s: 0.75 * (1 - s) ** 0.5 + 0.0))
    encima(L, a['hombro'], hueco)
    if sombrear:
        br = a['brazo']
        hb = a['hombro']
        cen = hb.mean(0)

        def tono_h(X, Y):
            # más oscuro hacia el borde de abajo (lejos del brazo)
            d = np.min(np.hypot(X[..., None] - br[::8, 0], Y[..., None] - br[::8, 1]), -1)
            return np.clip(d / 14.0, 0, 1) * 0.95
        D.achurado(L, hb, br, tono_h, paso_mm=paso, contorno_mm=anillo, desde=0.35, hasta=0.85, margen=0.7)


def espejo_ala(a, x0=0.0):
    return {'plumas': [[(D.espejo(c, x0), D.espejo(cl, x0)[::-1]) for c, cl in fila] for fila in a['plumas']],
            'hombro': D.espejo(a['hombro'], x0), 'brazo': D.espejo(a['brazo'], x0)[::-1],
            'brazo_pts': D.espejo(a['brazo_pts'], x0)[::-1]}


def vesica(c, ancho, alto, n=200):
    """Almendra gótica (vesica) con punta arriba y abajo, centro c."""
    h, l = ancho / 2, alto / 2
    R = (l * l + h * h) / (2 * h)
    cx = R - h
    a = math.degrees(math.asin(l / R))
    izq = arco((cx, 0), R, 180 - a, 180 + a, n)
    return np.vstack([izq, D.espejo(izq)[1:-1]]) + c


def ojo(c, ancho, alto, curva_arriba=1.0):
    """Abertura del ojo en almendra horizontal: arco de arriba más alto que el de abajo."""
    t = np.linspace(0, 1, 120)
    x = (t - 0.5) * ancho
    arriba = -alto * 0.62 * np.sin(np.pi * t) ** 0.85 * curva_arriba
    abajo = alto * 0.38 * np.sin(np.pi * t) ** 1.1
    up = np.stack([x, arriba], 1)
    dn = np.stack([x, abajo], 1)[::-1][1:-1]
    return np.vstack([up, dn]) + c, up + c, dn[::-1] + c


def recortar(formas, zona):
    """Formas recortadas a la zona (polígono): intersección con shapely."""
    z = a_poly(zona)
    out = []
    for f in D._lista(formas):
        if len(f) < 3:
            continue
        out += de_poly(a_poly(f).intersection(z))
    return out


def restar(formas, quita):
    """Formas menos otras formas (shapely)."""
    q = unary_union([a_poly(f) for f in D._lista([quita]) if len(f) >= 3])
    out = []
    for f in D._lista(formas):
        if len(f) >= 3:
            out += de_poly(a_poly(f).difference(q))
    return out


# ---------------------------------------------------------------- rosa y hojas

def petalo(c, ang, r0, r1, abre, festón=0.0, n=80):
    """Pétalo visto desde arriba: nace en el radio r0 (base angosta) y se abre en abanico hasta
    r1 con la orilla redonda; `abre` = medio ángulo de la orilla (grados). festón: muesca al
    centro de la orilla (pétalo de rosa)."""
    a = math.radians(ang)
    t = np.linspace(-1, 1, n)
    # orilla: arco con una muesca suave al centro
    th = a + np.radians(abre) * t
    rr = r1 * (1 - 0.06 * (1 - t ** 2)) - festón * np.exp(-(t / 0.18) ** 2)
    rr = r1 - (r1 - rr)
    orilla = np.stack([c[0] + rr * np.cos(th), c[1] + rr * np.sin(th)], 1)
    # lados: de la base a los extremos de la orilla, abombados hacia fuera
    b = np.array([c[0] + r0 * math.cos(a), c[1] + r0 * math.sin(a)])
    izq = D.bez2(b, (b + orilla[0]) / 2 + (orilla[0] - b) @ np.array([[0, 1], [-1, 0]]) * -0.18, orilla[0], 30)
    der = D.bez2(orilla[-1], (b + orilla[-1]) / 2 + (orilla[-1] - b) @ np.array([[0, 1], [-1, 0]]) * 0.18, b, 30)
    return np.vstack([izq, orilla[1:-1], der[:-1]]), orilla


def rosa(L, c, R, anillo, hueco=1.3, sombrear=True, paso=1.5, giro=0.0, labio=True, semilla=3):
    """Rosa vista de frente: dos coronas de pétalos anchos que se enciman en espiral (cada uno tapa
    al anterior), una copa de pétalos cerrados y un botón con un pliegue en S. Cada pétalo lleva
    el labio de la orilla vuelto (línea cortada junto a parte de la orilla) y sombra en anillos
    junto a su base."""
    rng = np.random.default_rng(semilla)
    c = np.asarray(c, float)
    coronas = [(5, 0.12, 1.00, 44, giro), (5, 0.10, 0.76, 42, giro + 36), (3, 0.08, 0.52, 62, giro + 15)]
    for k, (n, f0, f1, abre, g0) in enumerate(coronas):
        for i in range(n):
            ang = g0 - 90 + i * 360.0 / n + rng.uniform(-7, 7)
            r1 = R * f1 * rng.uniform(0.95, 1.04)
            p, orilla = petalo(c, ang, R * f0, r1, abre * rng.uniform(0.92, 1.08), festón=R * 0.05)
            encima(L, p, hueco)
            if sombrear:
                r_in = R * (coronas[k + 1][2] if k + 1 < len(coronas) else 0.28)

                def tono(X, Y, r_in=r_in, r1=r1):
                    r = np.hypot(X - c[0], Y - c[1])
                    lado = ((X - c[0]) * LUZ[0] + (Y - c[1]) * LUZ[1]) / np.maximum(r, 1e-6)
                    return np.clip(1.05 - (r - r_in) / ((r1 - r_in) * 0.8) - 0.3 * lado, 0, 1)
                D.achurado(L, p, ('anillos', c), tono, paso_mm=paso, contorno_mm=anillo, desde=0.3, hasta=0.8,
                           margen=0.7)
            if labio:
                m = len(orilla)
                a0 = int(m * rng.uniform(0.05, 0.25))
                a1 = int(m * rng.uniform(0.6, 0.85))
                o = orilla[a0:a1]
                o = c + (o - c) * (1 - 3.0 / r1)
                L.quitar(banda_curva(o, lambda s: 0.85 * np.sin(np.pi * s) ** 0.5))
    # botón: disco con un pliegue en S (dos medias lunas que se abrazan)
    rb = R * 0.28
    boton = D.elipse(c, rb, rb * 0.95, giro=giro)
    encima(L, boton, hueco)
    t = np.linspace(0, 1, 60)
    s1 = np.stack([c[0] + rb * 0.75 * np.cos(np.pi * (0.9 + 1.0 * t)), c[1] + rb * 0.45 * np.sin(np.pi * (0.9 + t)) - rb * 0.1], 1)
    s2 = np.stack([c[0] + rb * 0.7 * np.cos(np.pi * (-0.1 + 1.0 * t)), c[1] + rb * 0.5 * np.sin(np.pi * (-0.1 + t)) + rb * 0.12], 1)
    for q in (s1, s2):
        L.quitar(banda_curva(q, lambda s: 0.9 * np.sin(np.pi * s) ** 0.4 + 0.05))


def hoja_rosal(base, ang, largo, ancho, anillo, L=None, hueco=1.3, sombrear=True, paso=1.5, dientes=7):
    """Hoja de rosal: almendra con la orilla dentada, nervio central cortado y nervios en V
    (achurado desde el nervio, en la mitad en sombra). Si L es None solo devuelve el contorno."""
    a = math.radians(ang)
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]])
    b = np.asarray(base, float)
    s = np.linspace(0, 1, 160)
    w = ancho / 2 * np.sin(np.pi * s ** 0.85) ** 0.9
    # dientes: sierra hacia la punta
    q = (s * dientes) % 1.0
    w = w * (1 + 0.10 * (q - 0.5) * (s > 0.12) * (s < 0.94))
    cl = b + np.outer(s * largo, d) + np.outer(0.06 * largo * np.sin(np.pi * s), n)
    izq = cl + n * w[:, None]
    der = cl - n * w[:, None]
    cont = np.vstack([izq, der[::-1][1:-1]])
    if L is None:
        return cont, cl
    encima(L, cont, hueco)
    lado = 1 if np.dot(n, LUZ) < 0 else -1
    if sombrear:
        def tono(X, Y):
            u = ((X - b[0]) * n[0] + (Y - b[1]) * n[1]) * lado
            v = ((X - b[0]) * d[0] + (Y - b[1]) * d[1]) / largo
            return np.where(u > 0.5, np.clip(0.95 - 0.08 * u - 0.4 * v, 0, 1), 0.0)
        # nervios en V: rectas a 40° del nervio central hacia la punta
        ang_v = ang + lado * 40 * -1
        D.achurado(L, cont, ang_v, tono, paso_mm=paso * 1.3, contorno_mm=anillo, desde=0.3, hasta=0.7, margen=0.7)
    L.quitar(banda_curva(cl[8:-14], lambda s: 0.9 * (1 - s) + 0.6))
    return cont, cl


# ---------------------------------------------------------------- cadena y alambre de púas

def estadio(c, largo, ancho, ang=0.0, n=60):
    """Óvalo de lados rectos (eslabón) centrado en c, largo a lo largo de `ang` grados."""
    r = ancho / 2
    h = max(0.0, largo / 2 - r)
    a1 = arco((h, 0), r, -90, 90, n // 2)
    a2 = arco((-h, 0), r, 90, 270, n // 2)
    return D.rotar(np.vstack([a1, a2]), ang) + np.asarray(c, float)


def cadena_eslabones(camino, largo=14.0, ancho=8.0, grueso=2.2, inicio=0.0):
    """Eslabones a lo largo de una curva: alternan de frente (anillo con ventana) y de canto
    (barra). Devuelve [(tipo, formas)] en orden: primero los de frente, luego los de canto."""
    c = D.remuestrear(np.asarray(camino, float), 0.25)
    L = D.largo(c)
    paso = largo - grueso * 1.15
    frente, canto = [], []
    s = inicio
    i = 0
    while s <= L:
        p, t, nr = D.en(c, s / L)
        ang = math.degrees(math.atan2(t[1], t[0]))
        if i % 2 == 0:
            ext = estadio(p, largo, ancho, ang)
            ven = estadio(p, largo - 2 * grueso, ancho - 2 * grueso, ang)
            frente.append((ext, ven))
        else:
            canto.append(estadio(p, largo, grueso * 1.25, ang))
        s += paso
        i += 1
    return frente, canto


def dibujar_cadena(L, frente, canto, hueco=1.2, zona=None):
    for ext, ven in frente:
        encima(L, ext, hueco)
        L.quitar(ven)
    for b in canto:
        encima(L, b, hueco)


def alambre(camino, grueso=1.6, torsion=7.0, cada=22.0, puas=5.5, n=2):
    """Alambre de púas: dos hilos torcidos a lo largo de la curva y, cada `cada` mm, un nudo con
    cuatro púas en X. Devuelve (hilos [curvas], nudos [(centro, tangente)])."""
    c = D.remuestrear(np.asarray(camino, float), 0.25)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
    nr = D.normales(c)
    hilos = []
    for f in range(n):
        off = grueso * 0.55 * np.sin(2 * np.pi * s / torsion + f * np.pi)
        hilos.append(c + nr * off[:, None])
    nudos = []
    q = cada / 2
    while q < s[-1] - 4:
        p, t, _ = D.en(c, q / s[-1])
        nudos.append((p, t))
        q += cada
    return hilos, nudos


def pua_x(p, t, largo, ancho):
    """Cuatro púas en X sobre el punto p (alambre con tangente t) más el nudo enrollado."""
    t = np.asarray(t, float)
    F = []
    for a in (35, 145, 215, 325):
        d = D.rotar_vec(t, a)
        F += D.espina(np.asarray(p) + d * 0.8, d, largo, ancho)
    nudo = estadio(p, ancho * 2.6, ancho * 1.9, math.degrees(math.atan2(t[1], t[0])))
    return F, nudo


def soga(L, c, ancho, paso=3.4, ang=38.0, corte=0.7):
    """Cortes diagonales a lo largo de un hilo (curva c, ancho mm): se lee torcido como alambre o
    cuerda. Los cortes se recortan al hilo."""
    c = D.remuestrear(np.asarray(c, float), 0.25)
    hilo = banda_curva(c, ancho)
    Lc = D.largo(c)
    s = paso / 2
    cortes = []
    while s < Lc - paso / 3:
        p, t, n = D.en(c, s / Lc)
        d = D.rotar_vec(n, ang)
        cortes.append(banda_curva(np.array([p - d * ancho, p + d * ancho]), corte))
        s += paso
    L.quitar(recortar(cortes, hilo))


def alambre_torcido(L, c, grueso=3.0, paso=3.3, hueco=0.9, giro=28.0):
    """Alambre torcido dibujado como una fila de óvalos inclinados (cada vuelta del par de hilos),
    cada uno delante del anterior con su línea de separación."""
    c = D.remuestrear(np.asarray(c, float), 0.2)
    Lc = D.largo(c)
    s = 0.0
    while s <= Lc:
        p, t, n = D.en(c, min(1.0, s / Lc))
        ang = math.degrees(math.atan2(t[1], t[0])) + giro
        encima(L, D.elipse(p, paso * 0.95, grueso / 2, n=40, giro=ang), hueco)
        s += paso
