"""Cruces góticas sueltas de la chamarra Reliq, grupo B (7 a 12), en rojo vino.

Estilo gótico limpio (lo contrario de las piezas «black metal» de la chamarra): bordes nítidos,
simetría exacta de izquierda a derecha, ornamento de piedra tallada o plata fundida. El aspecto
tallado sale de líneas finas recortadas de la tinta (biseles, canales).

    python3 cruces_b.py          # todas
    python3 cruces_b.py 8 10     # solo esas

Cada cruz mide 200 mm de punta a punta (se puede imprimir a 8-10 cm). Reglas de impresión a
200 mm: partes de tinta de 1.6 mm o más, cortes de 1.2 mm o más (un cierre morfológico final
rellena cualquier corte más fino), puntas finas permitidas.
"""
import math
import sys

from PIL import Image, ImageDraw

from comun_cruces import D, np, salida_cruz, ALTO_CRUZ, CONTORNO_MM  # noqa: F401
import vector

PX, SOBRE = 8, 3
K = PX * SOBRE                 # píxeles por mm en la máscara de trabajo
ALTO_LIENZO = ALTO_CRUZ + 10   # 5 mm arriba y abajo para el contorno
ANCHO_TRABAJO = 180            # lienzo de trabajo; al final se recorta al ancho justo
CORTE = 1.4                    # ancho de las líneas talladas (queda en ~1.35; mínimo 1.2)
SEPARA = 1.5                   # separación entre una pieza y otra


# ---------------------------------------------------------------- máscaras

def lienzo(ancho=ANCHO_TRABAJO, alto=ALTO_LIENZO):
    return D.Lienzo(ancho, alto, px_mm=PX, sobre=SOBRE)


def mask(*formas, lineas=()):
    """Máscara (bool) de las formas en el lienzo de trabajo. `lineas`: [(pts, ancho)]."""
    L = lienzo()
    if formas:
        L.poner(*formas)
    for pts, w in lineas:
        L.linea(pts, w)
    return np.asarray(L.img) > 127


def mask_circulos(circulos):
    L = lienzo()
    for c, r in circulos:
        L.circulo(c, r)
    return np.asarray(L.img) > 127


def _contornos(m):
    """Bordes de la máscara fina (coordenadas continuas de dibujo, en píxeles)."""
    return [c + 0.5 for c in vector.contornos(m.astype(np.float32), 0.5, area_min=1.0)]


def _discos(m, r_mm, valor):
    im = Image.fromarray((m * 255).astype(np.uint8), 'L')
    d = ImageDraw.Draw(im)
    r = r_mm * K
    paso = max(0.75, r / 7)
    for c in _contornos(m):
        p = np.vstack([c, c[:1]])
        for a, b in zip(p[:-1], p[1:]):
            n = max(1, int(np.linalg.norm(b - a) / paso))
            for t in np.arange(n) / n:
                x, y = a + (b - a) * t
                d.ellipse((x - r, y - r, x + r, y + r), fill=valor)
    return np.asarray(im) > 127


def erosion(m, r):
    return _discos(m, r, 0) if r > 0 else m


def dilatacion(m, r):
    return _discos(m, r, 255) if r > 0 else m


def apertura(m, r):
    """Quita las partes más delgadas que 2r (redondea sus extremos)."""
    return dilatacion(erosion(m, r), r)


def cierre(m, r):
    """Rellena los huecos y cortes más angostos que 2r (no toca las puntas)."""
    return erosion(dilatacion(m, r), r)


def bisel(m, adentro=2.0, ancho=CORTE, region=None):
    """Línea tallada paralela al borde de la forma, a `adentro` mm del borde."""
    e1 = erosion(m, adentro)
    lin = e1 & ~erosion(e1, ancho)
    if region is not None:
        lin &= region
    return apertura(lin, ancho / 2 - 0.04)


def simetrizar(m):
    """Copia exacta de la mitad izquierda en la derecha (simetría perfecta al píxel)."""
    n = m.shape[1] // 2
    m = m.copy()
    m[:, m.shape[1] - n:] = m[:, :n][:, ::-1]
    return m


def limpiar(m, area_min=0.4):
    """Borra motas de tinta y tapa agujeros de menos de `area_min` mm² (p. ej. píxeles sueltos
    en la punta de una aguja)."""
    im = Image.fromarray((m * 255).astype(np.uint8), 'L')
    d = ImageDraw.Draw(im)
    for c in vector.contornos(m.astype(np.float32), 0.5, area_min=0.0):
        a = vector.area(c)
        if abs(a) / K ** 2 < area_min:
            q = [tuple(v) for v in c + 0.5]
            if len(q) >= 3:
                d.polygon(q, fill=0 if a > 0 else 255, outline=0 if a > 0 else 255)
    return np.asarray(im) > 127


def entregar(m, num, nombre, titulo, simetrica=True):
    """Limpia (cierre de 0.5 mm: rellena cortes de menos de 1 mm; quita motas), vuelve a
    reflejar para simetría exacta, recorta al ancho justo y exporta."""
    m = limpiar(cierre(m, 0.5))
    if simetrica:
        m = simetrizar(m)
    cols = np.nonzero(m.any(0))[0]
    filas = np.nonzero(m.any(1))[0]
    W0 = m.shape[1]
    xmax = max(W0 / 2 - cols[0], cols[-1] + 1 - W0 / 2) / K
    alto = (filas[-1] + 1 - filas[0]) / K
    ancho = 2 * math.ceil(xmax + 5)
    x0 = (W0 - ancho * K) // 2
    L = D.Lienzo(ancho, ALTO_LIENZO, px_mm=PX, sobre=SOBRE)
    L.img = Image.fromarray((m[:, x0:x0 + ancho * K] * 255).astype(np.uint8), 'L')
    L.d = ImageDraw.Draw(L.img)
    print('cruz %d: tinta %.1f x %.1f mm' % (num, 2 * xmax, alto))
    return salida_cruz(L, num, nombre, titulo)


# ---------------------------------------------------------------- geometría

def arco(c, r, a0, a1, n=48):
    t = np.radians(np.linspace(a0, a1, n))
    return np.stack([c[0] + r * np.cos(t), c[1] + r * np.sin(t)], 1)


def unir(*tramos):
    """Une tramos de curva en un solo contorno (quita puntos repetidos)."""
    out = []
    for t in tramos:
        t = np.asarray(t, float)
        if out and np.linalg.norm(out[-1][-1] - t[0]) < 1e-6:
            t = t[1:]
        out.append(t)
    return np.vstack(out)


def cerrar_medio(medio):
    """Contorno completo, simétrico respecto al eje del brazo (b = 0), desde su mitad b >= 0."""
    medio = np.asarray(medio, float)
    return np.vstack([medio, (medio * (1, -1))[::-1]])


def espejo_b(formas):
    if isinstance(formas, np.ndarray) and formas.ndim == 2:
        return (formas * (1, -1))[::-1]
    return [espejo_b(f) for f in formas]


def al_mundo(formas, origen, ang):
    """De coordenadas del brazo (a hacia fuera, b de lado) al lienzo. ang: grados (0 = derecha,
    90 = abajo, -90 = arriba)."""
    r = math.radians(ang)
    u = np.array([math.cos(r), math.sin(r)])
    v = np.array([-u[1], u[0]])
    M = np.stack([u, v])
    o = np.asarray(origen, float)
    if isinstance(formas, np.ndarray) and formas.ndim == 2:
        return formas @ M + o
    return [al_mundo(f, origen, ang) for f in formas]


# ================================================================ 7 · puñal

def casco(pts):
    """Envolvente convexa (cadena monótona)."""
    p = sorted(map(tuple, np.asarray(pts, float)))

    def media(seq):
        h = []
        for q in seq:
            while len(h) >= 2 and ((h[-1][0] - h[-2][0]) * (q[1] - h[-2][1])
                                   - (h[-1][1] - h[-2][1]) * (q[0] - h[-2][0])) <= 0:
                h.pop()
            h.append(q)
        return h
    a, b = media(p), media(p[::-1])
    return np.array(a[:-1] + b[:-1])


def lagrima(c, d, r, R, ang):
    """Lóbulo en lágrima: círculo de radio r a distancia d de c, con punta a distancia R."""
    u = np.array([math.cos(math.radians(ang)), math.sin(math.radians(ang))])
    c = np.asarray(c, float)
    return casco(np.vstack([D.elipse(c + u * d, r, r, n=90), [c + u * R]]))


def flor_puntiaguda(esc=1.0):
    """Remate «flor puntiaguda» sobre el eje a (base en a = 0, largo 21 × esc): lanza central
    y dos pétalos en media luna que nacen del borde de la barra con una curva lisa, abrazan la
    lanza y acaban en punta hacia delante y hacia fuera (flor de lis en botón; nada apunta
    hacia atrás)."""
    out = []
    lanza = unir(D.bez((0.5, 2.6), (4.2, 2.6), (4.8, 5.6), (8.4, 5.6), 30),
                 D.bez((8.4, 5.6), (12.2, 5.6), (15.8, 2.0), (21.0, 0.0), 40))
    out.append(cerrar_medio(lanza))
    pet = unir(D.bez((-2.4, 5.2), (0.6, 5.2), (1.0, 9.6), (5.0, 12.0), 40),
               D.bez((5.0, 12.0), (7.0, 13.1), (9.0, 13.3), (11.2, 13.4), 30),
               D.bez((11.2, 13.4), (8.4, 10.6), (7.6, 7.6), (5.2, 4.4), 40), [[3.0, 2.0]])
    out += [pet, espejo_b(pet)]
    return [f * esc for f in out]


def cuadrifolio_agudo(c, R, giro=0.0):
    """Cuadrifolio gótico de lóbulos redondos acabados en punta, radio exterior R."""
    out = [D.elipse(c, R * 0.42, R * 0.42)]
    for k in range(4):
        out.append(lagrima(c, R * 0.42, R * 0.4, R, giro + 90 * k))
    return out


def cruz_punal():
    yc = -38.0
    g = 5.2                                   # media altura del travesaño (guarda)
    F = []

    # guarda: brazos laterales con remate de flor
    xe = 44.0
    guarda = np.array([[-xe, yc - g], [xe, yc - g], [xe, yc + g], [-xe, yc + g]])
    F.append(guarda)
    F += al_mundo(flor_puntiaguda(), (xe, yc), 0)
    F += al_mundo(flor_puntiaguda(), (-xe, yc), 180)

    # placa central en rombo (cubre el cruce)
    rombo = np.array([[0, yc - 17], [12.5, yc], [0, yc + 17], [-12.5, yc]])
    F.append(rombo)

    # remate de arriba (flor chica, sin cuenta) con la punta justo en y = -100; nace dentro
    # del pomo de rueda, así la unión es lisa
    esc = 0.72
    y_flor = -100.0 + 21.0 * esc
    Rp = 8.0
    yp = y_flor + Rp - 1.5
    F += al_mundo(flor_puntiaguda(esc), (0, y_flor), -90)
    F.append(D.elipse((0, yp), Rp, Rp))

    # empuñadura abarrilada, de la placa al pomo
    yg0, yg1 = yc - 9.0, yp + Rp - 1.0
    emp = D.bez((4.4, yg0), (5.1, yg0 - 7), (5.1, yg1 + 7), (4.4, yg1), 30)
    F.append(np.vstack([emp, (emp * (-1, 1))[::-1]]))

    # hoja de doble filo
    yb0 = yc + g
    medio = D.bez((10.5, yb0 - 3), (10.5, 30.0), (7.5, 72.0), (0.0, 100.0), 80)
    hoja_c = np.vstack([[[0, yb0 - 3]], medio, (medio * (-1, 1))[::-1]])
    F.append(hoja_c)

    m = mask(*F)
    # pomo: cuadrifolio calado
    m &= ~mask(*cuadrifolio_agudo((0, yp), 6.0, 0))
    # hoja: bisel de los filos (bajo la guarda; cada línea acaba sola, con final redondo,
    # antes de juntarse con la otra) y canal central (≤ 2.6 mm: con el contorno queda una
    # ranura oscura llena, sin rayita de fondo)
    reg = mask(np.array([[-30, yb0 + 2.4], [30, yb0 + 2.4], [30, 66], [-30, 66]]))
    m &= ~bisel(mask(hoja_c), 2.4, region=reg)
    y_c0, y_c1 = yc + 21.0, 50.0
    canal = D.trazo(np.array([[0, y_c0], [0, y_c1]]), lambda t: 2.6 - 1.0 * t)
    m &= ~mask(*canal)
    m &= ~mask_circulos([((0, y_c0), 1.3), ((0, y_c1), 0.8)])
    # rombo: bisel y gema hundida
    m &= ~bisel(mask(rombo), 2.0)
    m &= ~mask(np.array([[0, yc - 5.6], [3.6, yc], [0, yc + 5.6], [-3.6, yc]]))
    # guarda: bisel a lo largo de cada brazo (entre el rombo y el collar)
    reg_g = mask(np.array([[-41.0, yc - 9], [-14.5, yc - 9], [-14.5, yc + 9], [-41.0, yc + 9]]))
    m &= ~bisel(mask(guarda), 1.9, region=reg_g)
    # empuñadura: galones (V) tallados
    lin = []
    y_gal = yc - 17.0 - 3.6                 # primer galón, sobre la punta del rombo
    n_gal = int((y_gal - yg1 - 1.0) // 4.4) + 1
    for i in range(n_gal):
        y = y_gal - i * 4.4
        lin.append((np.array([[-2.4, y + 1.3], [0, y], [2.4, y + 1.3]]), CORTE))
    m &= ~mask(lineas=lin)
    return simetrizar(m)


# ================================================================ 8 · facetada

def pua_en(borde, a, s, lado_tip=1.0):
    """Púa hacia atrás (hacia el cruce) que sale del borde del brazo en a, a escala s.
    borde(a) = media anchura del brazo. Devuelve (salida, vuelta): los dos tramos del contorno
    (mitad b > 0). La punta queda roma (0.25 mm) para que no se rompa en píxeles sueltos."""
    w = borde(a)
    p_out = np.array([a - 2.6 * s, borde(a - 2.6 * s)])
    tip = np.array([a - 8.2 * s, w + 6.0 * s])
    p_in = np.array([a + 1.6 * s, borde(a + 1.6 * s) - 0.2 * s])
    salida = D.bez(p_out, (a - 3.8 * s, w + 1.6 * s), (a - 5.6 * s, w + 4.6 * s), tip, 24)
    u = salida[-1] - salida[-2]
    u /= np.linalg.norm(u)
    tip2 = tip + 0.3 * np.array([u[1], -u[0]])       # hacia dentro de la púa: punta roma
    vuelta = D.bez(tip2, (a - 4.4 * s, w + 4.3 * s), (a - 1.0 * s, w + 1.4 * s), p_in, 24)
    return salida, vuelta


def cruz_facetada():
    yc = -40.0
    C = np.array([0.0, yc])
    h0, h1 = 9.4, 4.3          # media anchura en el cruce y al pie de la aguja
    agu = 28.0                 # largo de la aguja (desde las púas)

    def brazo(L, puas_extra=(), concavo=0.0):
        """Mitad (b >= 0) del contorno de un brazo de largo L: lados que se adelgazan (más
        cóncavos con `concavo`), un par de púas al pie de la aguja y púas extra [(a, escala)]."""
        ab = L - agu
        # perfil del fuste: de h0 (en a = h0) a h1 (en ab), cóncavo
        fuste = D.bez((h0, h0), (h0 + (ab - h0) * (0.35 - 0.2 * concavo), h0 - (h0 - h1) * (0.62 + 0.3 * concavo)),
                      (ab - (ab - h0) * 0.3, h1 + 0.15), (ab, h1), 200)

        def borde(a):
            return float(np.interp(a, fuste[:, 0], fuste[:, 1]))
        aguja = D.bez((ab + 1.6, h1 - 0.2), (ab + 9.0, h1 - 1.1), (L - 10.0, 0.9), (L, 0.0), 50)
        tramos = [np.array([[-h0, h0], [h0, h0]])]
        a_prev = h0
        for a, s in sorted(puas_extra) + [(ab, 1.0)]:
            sal, vue = pua_en(borde, a, s)
            sel = fuste[(fuste[:, 0] > a_prev) & (fuste[:, 0] < sal[0, 0])]
            tramos += [sel, sal, vue]
            a_prev = vue[-1, 0]
        tramos.append(aguja)
        medio = unir(*tramos)
        return cerrar_medio(medio), medio

    brazos = {}
    F = []
    # las agujas se alargan 0.45 mm: su último medio milímetro es más fino que un píxel
    for nombre, L, ang, extra, conc in (('arriba', 60.45, -90, (), 0.0),
                                        ('abajo', 140.42, 90, ((66.0, 0.72),), 1.0),
                                        ('der', 58.45, 0, (), 0.0), ('izq', 58.45, 180, (), 0.0)):
        pol, medio = brazo(L, extra, conc)
        brazos[nombre] = (L, ang, medio, extra)
        F.append(al_mundo(pol, C, ang))
    m = mask(*F)
    # fondo de las muescas entre púa y brazo: relleno redondo hasta donde el hueco mide 2.6 mm
    # (con el contorno de 1.4 mm el fondo de la muesca queda oscuro y la rayita de fondo es mínima)
    cajas = []
    for nombre, (L, ang, medio, extra) in brazos.items():
        for a, s in list(extra) + [(L - agu, 1.0)]:
            for sb in (1, -1):
                caja = np.array([[a - 9.5 * s, sb * 1.0], [a + 3.0 * s, sb * 1.0],
                                 [a + 3.0 * s, sb * (h1 + 7.0 * s)], [a - 9.5 * s, sb * (h1 + 7.0 * s)]])
                cajas.append(al_mundo(caja, C, ang))
    m |= cierre(m, 1.3) & mask(*cajas)

    # tallado: arista central de cada brazo (canal que se angosta de 2.0 a 1.4 mm, de la gema
    # hasta la aguja) e ingletes de la gema hacia cada esquina interior, que se detienen 1.6 mm
    # antes de la esquina: los brazos siguen unidos y el contorno exterior queda limpio
    gema = 5.6
    cortes = []
    for nombre, (L, ang, medio, extra) in brazos.items():
        sel = medio[medio[:, 0] > L - agu + 3]
        a_fin = float(np.interp(-2.6, -sel[:, 1], sel[:, 0]))
        a0 = gema + 0.3
        cortes += al_mundo(D.trazo(np.array([[a0, 0], [a_fin, 0]]), lambda t: 2.0 - 0.6 * t), C, ang)
        cortes.append(al_mundo(D.elipse((a_fin, 0), 0.7, 0.7, n=40), C, ang))
    r_esq = h0 * math.sqrt(2)
    for k in range(4):
        ang = 45 + 90 * k
        a1 = r_esq - 1.6 - 0.7
        cortes += al_mundo(D.trazo(np.array([[gema * 0.72, 0], [a1, 0]]), lambda t: 1.8 - 0.4 * t), C, ang)
        cortes.append(al_mundo(D.elipse((a1, 0), 0.7, 0.7, n=40), C, ang))
    m &= ~mask(*cortes)
    # contorno de la gema (rombo con vértices sobre los ejes)
    g = D.poligono_reg(C, gema, 4, 0)
    m &= ~mask(*D.trazo(np.vstack([g, g[:1]]), 1.5))
    return simetrizar(m)


# ================================================================ 9 · resplandor

def estrella4(c, R, r, giro=0.0):
    """Estrella de cuatro puntas de lados rectos (puntas a radio R, entrantes a radio r)."""
    c = np.asarray(c, float)
    t = np.radians(giro + np.arange(8) * 45.0)
    rr = np.where(np.arange(8) % 2 == 0, R, r)
    return c + np.stack([rr * np.cos(t), rr * np.sin(t)], 1)


def medallon(c, d=5.2, r=5.8):
    """Medallón cuadrilobulado (remate de cruz procesional): cuatro lóbulos redondos de radio r
    a distancia d del centro, con muescas suaves entre ellos."""
    return [D.elipse(np.asarray(c, float) + d * np.array([math.cos(t), math.sin(t)]), r, r, n=120)
            for t in np.radians([0, 90, 180, 270])] + [D.elipse(c, d, d, n=90)]


def cruz_resplandor():
    yc = -36.0
    C = np.array([0.0, yc])
    h = 6.0                                    # media anchura de los brazos
    Rm = 11.0                                  # radio exterior del medallón (d + r)

    cruz, centros = [], []
    for L, ang in ((64.0, -90), (136.0, 90), (53.0, 0), (53.0, 180)):
        aM = L - Rm
        cruz += al_mundo([np.array([[-h, -h], [aM, -h], [aM, h], [-h, h]])], C, ang)
        cm = al_mundo(np.array([[aM, 0.0]]), C, ang)[0]
        cruz += medallon(cm)
        centros.append((cm, ang, aM))
    mc = mask(*cruz)
    # unión brazo-medallón: curva cóncava lisa (sin escalón entre el borde del brazo y el lóbulo)
    cajas = [al_mundo(np.array([[aM - Rm - 3, -h - 4], [aM, -h - 4], [aM, h + 4], [aM - Rm - 3, h + 4]]), C, ang)
             for cm, ang, aM in centros]
    mc |= cierre(mc, 1.6) & mask(*cajas)

    # tallado de la cruz: bisel solo en los tramos rectos de cada brazo (no en los medallones
    # ni en el cruce), estrella de cuatro puntas en el cruce y otra chica en cada medallón
    tramos = []
    for cm, ang, aM in centros:
        tramos.append(al_mundo(np.array([[h + 4.2, -h - 1], [aM - Rm - 1.0, -h - 1],
                                         [aM - Rm - 1.0, h + 1], [h + 4.2, h + 1]]), C, ang))
    tallado = bisel(mc, 1.7, region=mask(*tramos))
    tallado |= mask(estrella4(C, 7.6, 2.4))
    for cm, ang, aM in centros:
        tallado |= mask(estrella4(cm, 6.8, 2.3))
    m = mc & ~tallado

    # resplandor: triángulos rectos (base plana, el ancho mayor en la base, punta de 0.25 mm).
    # Por cuadrante: largo a 22.5°, corto a 33.75°, principal a 45°, corto, largo. Cada base
    # queda a 4 mm o más de los brazos y de los rayos vecinos (con el contorno se ve la tela).
    tipos = {'P': (18.0, 70.0, 3.8), 'L': (35.0, 63.0, 3.2), 'S': (33.5, 50.0, 2.4)}
    rayos = []
    for q in range(4):
        for phi, t in ((22.5, 'L'), (33.75, 'S'), (45.0, 'P'), (56.25, 'S'), (67.5, 'L')):
            r0, r1, w = tipos[t]
            tri = np.array([[r0, -w / 2], [r1, -0.12], [r1, 0.12], [r0, w / 2]])
            rayos.append(al_mundo(tri, C, q * 90 + phi))
    m |= mask(*rayos) & ~dilatacion(mc, 3.0)
    return simetrizar(m)


# ================================================================ 10 · forja

def voluta(p0, ang0, tramos, n_por=60):
    """Curva por curvatura: tramos = [(largo, k_ini, k_fin)], k en 1/mm (+ gira hacia +b)."""
    pts = [np.asarray(p0, float)]
    th = math.radians(ang0)
    for L, k0, k1 in tramos:
        s = np.linspace(0, L, n_por)
        ds = L / (n_por - 1)
        for i in range(1, n_por):
            k = k0 + (k1 - k0) * (s[i] / L)
            th += k * ds
            pts.append(pts[-1] + ds * np.array([math.cos(th), math.sin(th)]))
    return np.array(pts)


def petalo(c, ang, r0, R, w, pm=0.38):
    """Pétalo en ojiva sobre la dirección `ang` (grados): nace en punta a r0 del centro c, es
    más ancho (w) a la fracción `pm` de su largo y se afila en una punta larga hasta R."""
    m = r0 + pm * (R - r0)
    medio = unir(D.bez((r0, 0.0), (r0, w * 0.18), (r0 + 0.25 * (m - r0), w / 2), (m, w / 2), 40),
                 D.bez((m, w / 2), (m + 0.25 * (R - m), w / 2), (R - 0.5 * (R - m), w * 0.14), (R, 0.0), 40))
    return al_mundo(cerrar_medio(medio), c, ang)


def cruz_forja():
    yc = -40.0
    C = np.array([0.0, yc])
    hb = 2.6                       # media anchura de la barra de hierro
    lanza_largo = 15.0
    ANCHO_V = (3.2, 2.6)           # ancho de las volutas (raíz, punta)
    R_BOLA = 1.95                  # bola del extremo de cada voluta

    def punta_lanza():
        out = [np.array([[-1.4, 4.2], [1.4, 4.2], [1.4, -4.2], [-1.4, -4.2]])]      # collar
        lanza = unir(D.bez((0.8, 2.4), (3.5, 2.6), (3.6, 5.6), (6.0, 5.6), 24),
                     D.bez((6.0, 5.6), (8.5, 5.6), (11.0, 2.2), (lanza_largo, 0.0), 30))
        out.append(cerrar_medio(lanza))
        return out

    def abrazadera(a):
        return np.array([[a - 1.6, -hb - 1.3], [a + 1.6, -hb - 1.3], [a + 1.6, hb + 1.3], [a - 1.6, hb + 1.3]])

    def hierro(c):
        w0, w1 = ANCHO_V
        return D.trazo(c, lambda t: w0 + (w1 - w0) * t, paso=0.2) + [D.elipse(c[-1], R_BOLA, R_BOLA, n=60)]

    def par(formas):
        return formas + espejo_b(formas)

    def rama(a0, largo_tallo):
        """Voluta larga (lado b > 0): nace en la barra a 90°, se dobla para correr junto a ella
        (a 4.6 mm: con el contorno se ve la tela) y al final se enrolla hacia fuera y hacia
        atrás (C)."""
        c = voluta((a0, -0.5), 90, [(14.0, -0.105, -0.105), (largo_tallo, 0.0, 0.0),
                                    (6.0, 0.0, 0.13), (16.0, 0.13, 0.34)])
        return hierro(c), c

    def cuerno(a0):
        c = voluta((a0, -0.5), 62, [(7.5, 0.02, 0.09), (18.0, 0.09, 0.30)])
        return hierro(c), c

    raices = []                    # (a, ang, sentido) de cada raíz de cuerno, para rellenar la cuña

    def brazo(L, ang, lira, collares=()):
        aT = L - lanza_largo
        out = [np.array([[0, -hb], [aT, -hb], [aT, hb], [0, hb]])]
        out += [f + (aT, 0) for f in punta_lanza()]
        a_r = aT - 26.0
        r, c = rama(a_r, 4.0)
        out += par(r)
        if lira:
            a1 = lira
            cu1, c1 = cuerno(a1)
            # eje de la lira: las bolas de los dos cuernos quedan a 4.3 mm (se ve la tela)
            ext = min(float(c1[:, 0].min()) - 1.6, float(c1[-1, 0]) - R_BOLA)
            eje = ext - 2.15
            cu2 = [np.column_stack([2 * eje - f[:, 0], f[:, 1]])[::-1] for f in cu1]
            out += par(cu1) + par(cu2)
            raices.append((a1, ang, 1.0))
            raices.append((2 * eje - a1, ang, -1.0))
        out += [abrazadera(a) for a in collares]
        return out

    F = []
    for L, ang, lira, col in ((60.0, -90, None, ()), (140.0, 90, 64.0, (34.0, 84.0)),
                              (58.0, 0, None, ()), (58.0, 180, None, ())):
        F += al_mundo(brazo(L, ang, lira, col), C, ang)
    m = mask(*F)
    # cuña entre cada cuerno de la lira y la barra donde nace: fondo redondeado (las volutas
    # largas nacen a 90°, así que su esquina ya es abierta y no hace falta)
    cajas = []
    for a, ang, sentido in raices:
        for sb in (1, -1):
            caja = np.array([[a - 1.0 * sentido, sb * hb * 0.5], [a + 6.0 * sentido, sb * hb * 0.5],
                             [a + 6.0 * sentido, sb * 7.0], [a - 1.0 * sentido, sb * 7.0]])
            cajas.append(al_mundo(caja, C, ang))
    m |= cierre(m, 1.2) & mask(*cajas)

    # roseta del cruce: botón al centro y ocho pétalos en ojiva, sueltos (separados entre sí y
    # del botón por cortes de 1.3 mm o más): cuatro grandes en las diagonales y cuatro chicos
    # sobre las barras. Las barras terminan en un arco a 12.6 mm del centro.
    R_BOT = 3.3
    ros = [D.elipse(C, R_BOT, R_BOT)]
    ros += [petalo(C, 45 + 90 * k, R_BOT + 1.9, 15.5, 5.6) for k in range(4)]
    ros += [petalo(C, 90 * k, R_BOT + 2.5, 11.0, 3.6) for k in range(4)]
    mr = mask(*ros)
    m &= ~(mask_circulos([(C, 11.0 + 1.6)]) | dilatacion(mr, SEPARA))
    m |= mr
    return simetrizar(m)


# ================================================================ 11 · corazón

def vesica(c, ancho, alto, n=120):
    """Mandorla gótica (óvalo en punta arriba y abajo) centrada en c."""
    R = (ancho ** 2 / 4 + alto ** 2 / 4) / ancho
    k = R - ancho / 2
    t = math.degrees(math.asin(alto / 2 / R))
    der = arco((-k, 0), R, -t, t, n)
    izq = arco((k, 0), R, 180 - t, 180 + t, n)
    return np.vstack([der, izq]) + np.asarray(c, float)


def cruz_corazon():
    yc = -39.0
    C = np.array([0.0, yc])
    h = 8.4
    LT, RB = 16.5, 2.5            # largo de la lanceta (sin la bola) y radio de la bola
    VA, VH = 32.0, 52.0           # mandorla del cruce: ancho y alto

    def lanceta():
        """Remate en lanceta con bola (base en a = 0): el brazo se ensancha con una curva suave,
        se cierra en punta de arco y la punta remata en una bola, como un pináculo."""
        medio = unir([[-2.0, h], [0.0, h]],
                     D.bez((0.0, h), (2.4, h), (3.6, h + 1.7), (5.8, h + 1.7), 30),
                     D.bez((5.8, h + 1.7), (9.4, h + 1.7), (13.4, 4.4), (LT, 1.0), 40),
                     [[LT + 1.2, 1.0]])
        return cerrar_medio(medio)

    def brazo(L):
        aT = L - LT - 1.2 - 2 * RB + 0.6
        return ([np.array([[-h, -h], [aT, -h], [aT, h], [-h, h]]), lanceta() + (aT, 0)],
                [D.elipse((aT + LT + 1.2 + RB - 0.6, 0), RB, RB)])

    cruz, bolas = [], []
    for L, ang in ((61.0, -90), (139.0, 90), (53.0, 0), (53.0, 180)):
        c, b = brazo(L)
        cruz += al_mundo(c, C, ang)
        bolas += al_mundo(b, C, ang)
    ves = vesica(C, VA, VH)
    mc = mask(*cruz)
    mv = mask(ves)
    # unión brazos-mandorla: curva cóncava lisa
    mc = mc | mv
    caja_v = mask(np.array([[-VA / 2 - 4, yc - VH / 2 - 4], [VA / 2 + 4, yc - VH / 2 - 4],
                            [VA / 2 + 4, yc + VH / 2 + 4], [-VA / 2 - 4, yc + VH / 2 + 4]]))
    mc |= cierre(mc, 1.6) & caja_v

    # bisel: sigue los brazos y las lancetas, y se detiene antes de la mandorla (corte simétrico)
    lejos = ~(mask(np.array([[-VA / 2 - 2.5, yc - h - 1], [VA / 2 + 2.5, yc - h - 1],
                             [VA / 2 + 2.5, yc + h + 1], [-VA / 2 - 2.5, yc + h + 1]]))
              | mask(np.array([[-h - 1, yc - VH / 2 - 2.5], [h + 1, yc - VH / 2 - 2.5],
                               [h + 1, yc + VH / 2 + 2.5], [-h - 1, yc + VH / 2 + 2.5]]))
              | dilatacion(mv, 2.5))
    m = mc & ~bisel(mc, 2.2, region=lejos)
    m |= mask(*bolas)

    # sagrado corazón dentro de la mandorla: corazón, llama de tres lenguas y cruz pequeña
    hc = yc + 6.0
    cor = D.corazon((0.0, hc), 19.5)
    arriba = cor[cor[:, 1] < hc]
    y_n = float(arriba[np.argmin(np.abs(arriba[:, 0])), 1])         # muesca de arriba
    yb = y_n + 1.6                                                    # base de la llama (dentro)
    media_llama = unir(D.bez((0.0, yb - 13.0), (0.9, yb - 10.4), (2.7, yb - 8.6), (2.4, yb - 5.6), 30),
                       D.bez((2.4, yb - 5.6), (3.5, yb - 7.0), (5.5, yb - 7.8), (6.0, yb - 11.0), 30),
                       D.bez((6.0, yb - 11.0), (7.7, yb - 8.0), (8.0, yb - 3.6), (5.4, yb), 30))
    llama = np.vstack([media_llama, D.espejo(media_llama)])
    bw = 1.5                                                          # media anchura de la cruz chica
    y0 = yb - 11.0                                                    # pie de la cruz (en la punta)
    y_top = y0 - 12.5
    cruzita = [np.array([[-bw, y0], [bw, y0], [bw, y_top], [-bw, y_top]]),
               np.array([[-4.5, y_top + 3.2], [4.5, y_top + 3.2], [4.5, y_top + 6.0], [-4.5, y_top + 6.0]])]
    emblema = [cor, llama] + cruzita
    mh = mask(*emblema)
    m &= ~dilatacion(mh, SEPARA)
    m |= mh & ~bisel(mask(cor), 1.9)
    return simetrizar(m)


# ================================================================ 12 · goteo

def gota(x, y0, largo, hn=1.5, rb=2.4, fillete=2.4):
    """Gota que cuelga desde (x, y0): menisco, cuello y bulbo redondo. Largo total hasta abajo."""
    T = largo - rb
    t = np.linspace(0, T, 120)
    Lb = min(2.8 * rb, T * 0.7)
    xx = np.clip((t - (T - Lb)) / Lb, 0, 1)
    hh = hn + fillete * np.exp(-t / 1.3) + (rb - hn) * (3 * xx ** 2 - 2 * xx ** 3)
    der = np.stack([x + hh, y0 + t], 1)
    cap = arco((x, y0 + T), rb, 0, 180, 40)
    izq = np.stack([x - hh, y0 + t], 1)[::-1]
    return unir(der, cap, izq)


def cruz_goteo():
    yc = -40.0
    C = np.array([0.0, yc])
    h = 8.4
    lt, ah, ex = 22.0, 5.5, 3.4          # remate en cometa: largo, dónde es más ancho, cuánto sale

    def cometa():
        medio = unir([[-2.0, h], [0.0, h]],
                     D.bez((0.0, h), (1.8, h + 0.2), (3.6, h + ex), (ah, h + ex), 24),
                     D.bez((ah, h + ex), (ah + 4.0, h + ex), (lt - 7.0, 2.4), (lt, 0.0), 40))
        return cerrar_medio(medio)

    cruz = []
    for L, ang in ((60.0, -90), (140.0, 90), (56.0, 0), (56.0, 180)):
        aT = L - lt
        cruz += al_mundo([np.array([[-h, -h], [aT, -h], [aT, h], [-h, h]]), cometa() + (aT, 0)], C, ang)
    mc = mask(*cruz)
    mc = simetrizar(cierre(mc, 2.0))          # esquinas de adentro del cruce redondeadas
    # bisel: sigue brazos y cometas y se detiene antes del cruce, que queda liso para el cuadrifolio
    s = h + 2.8
    lejos = ~mask(np.array([[-s, yc - s], [s, yc - s], [s, yc + s], [-s, yc + s]]))
    m = mc & ~bisel(mc, 2.2, region=lejos)
    # cuadrifolio tallado en el cruce: cuatro círculos (r 3.6) con muescas claras entre lóbulos
    q = cierre(mask_circulos([(C + 4.0 * np.array([math.cos(math.radians(90 * k)),
                                                    math.sin(math.radians(90 * k))]), 3.6)
                              for k in range(4)] + [(C, 4.0)]), 0.8)
    m &= ~(dilatacion(q, CORTE) & ~q)
    m = simetrizar(m)
    borde = ~erosion(mc, 2.0)                 # las gotas solo tocan la franja exterior

    def borde_inferior(x):
        """y del borde de abajo del travesaño en la columna x (medido en la máscara)."""
        col = int(round((x + ANCHO_TRABAJO / 2) * K))
        filas = np.nonzero(mc[:int(round((yc + 20 + ALTO_LIENZO / 2) * K)), col])[0]
        return (filas[-1] + 0.5) / K - ALTO_LIENZO / 2

    rng = np.random.default_rng(12)
    gotas = []
    x_cometa = 56.0 - lt + ah                 # punto más bajo del remate lateral
    # (x, largo, media anchura del cuello): posiciones y largos irregulares; cada lado varía un
    # poco (casi simétrica). Entre gota y gota quedan 4 mm o más de tela.
    for x, lg, an in ((14.8, 29.0, 1.55), (23.2, 12.5, 1.35), (31.1, 20.0, 1.45), (x_cometa, 34.0, 1.7)):
        for sgn in (1, -1):
            xx = sgn * (x + rng.uniform(-0.15, 0.15))
            y0 = borde_inferior(xx) - 1.0
            gotas.append(gota(xx, y0, lg * rng.uniform(0.85, 1.2), hn=an * rng.uniform(0.96, 1.04),
                              rb=an * 1.65, fillete=0.0))
    mg = mask(*gotas)
    # menisco: curva cóncava (2.2 mm) donde cada gota nace, sin llegar a unir dos gotas
    raiz = dilatacion(mg & dilatacion(mc, 0.3), 3.8)
    menisco = cierre(mc | mg, 2.2) & raiz
    m |= (mg | menisco) & borde
    return m


CRUCES = {
    7: (cruz_punal, 'punal', 'Reliq · cruz puñal', True),
    8: (cruz_facetada, 'facetada', 'Reliq · cruz facetada', True),
    9: (cruz_resplandor, 'resplandor', 'Reliq · cruz con resplandor', True),
    10: (cruz_forja, 'forja', 'Reliq · cruz de hierro forjado', True),
    11: (cruz_corazon, 'corazon', 'Reliq · cruz con sagrado corazón', True),
    12: (cruz_goteo, 'goteo', 'Reliq · cruz que gotea', False),   # gotas casi simétricas
}

if __name__ == '__main__':
    nums = [int(a) for a in sys.argv[1:]] or sorted(CRUCES)
    for n in nums:
        f, nombre, titulo, simetrica = CRUCES[n]
        entregar(f(), n, nombre, titulo + ' · 200 mm', simetrica)
