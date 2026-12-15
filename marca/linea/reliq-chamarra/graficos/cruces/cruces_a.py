"""Cruces góticas sueltas (serie A) para la sudadera Reliq: vino, una tinta, 200 mm de alto.

Estilo gótico limpio (no black metal): bordes nítidos, simetría exacta (se dibuja una mitad o un
extremo y se refleja o gira), arcos apuntados, lóbulos, flor de lis, crestería y pináculos.
El aspecto «tallado» sale de líneas finas recortadas en la tinta.

Uso:  python3 cruces_a.py          (las seis)
      python3 cruces_a.py 3 5      (solo esas)

Reglas de impresión (a 200 mm): toda parte de tinta >= 1.6 mm, todo hueco >= 1.2 mm.
"""
import math
import sys

from PIL import Image, ImageDraw

from comun_cruces import D, np, salida_cruz, ALTO_CRUZ, CONTORNO_MM  # noqa: F401

ARRIBA = -ALTO_CRUZ / 2      # punta superior (y crece hacia abajo)
ABAJO = ALTO_CRUZ / 2        # punta inferior
HUECO = 1.4                  # ancho de los cortes que separan piezas (>= 1.2 mm)
RANURA = 1.4                 # ancho de las líneas talladas


# ---------------------------------------------------------------- distancias en la máscara

def distancia_px(dentro, R):
    """Distancia euclídea (en píxeles, centro a centro) de cada píxel `dentro` al píxel de fuera
    más cercano, hasta R (más lejos queda en R + 1). Exacta: columnas y luego filas."""
    H, W = dentro.shape
    tope = R + 1
    g = np.zeros((H, W), np.int32)
    g[0] = np.where(dentro[0], tope, 0)
    for y in range(1, H):
        g[y] = np.where(dentro[y], np.minimum(g[y - 1] + 1, tope), 0)
    for y in range(H - 2, -1, -1):
        g[y] = np.minimum(g[y], g[y + 1] + 1)
    g2 = g.astype(np.float32) ** 2
    d2 = g2.copy()
    for dx in range(1, R + 1):
        q = np.float32(dx * dx)
        np.minimum(d2[:, dx:], g2[:, :-dx] + q, out=d2[:, dx:])
        np.minimum(d2[:, :-dx], g2[:, dx:] + q, out=d2[:, :-dx])
    return np.sqrt(d2)


def _formas_a_mascara(L, formas):
    im = Image.new('L', L.img.size, 0)
    d = ImageDraw.Draw(im)
    for p in D._lista(formas):
        if len(p) >= 3:
            d.polygon(L._px(p), fill=255)
    return np.asarray(im) >= 128


def _caja(m, borde, forma):
    ys, xs = np.nonzero(m.any(1))[0], np.nonzero(m.any(0))[0]
    y0, y1 = max(0, ys[0] - borde), min(forma[0], ys[-1] + 1 + borde)
    x0, x1 = max(0, xs[0] - borde), min(forma[1], xs[-1] + 1 + borde)
    # dimensiones pares para reducir a la mitad
    y1 -= (y1 - y0) % 2
    x1 -= (x1 - x0) % 2
    return y0, y1, x0, x1


def _dist_mm(dentro, kh, R_mm, tam):
    """Distancia al borde en mm (negativa fuera) calculada a media resolución y ampliada."""
    h, w = dentro.shape
    m = dentro.reshape(h // 2, 2, w // 2, 2).mean((1, 3)) >= 0.5
    d = distancia_px(m, int(math.ceil(R_mm * kh)) + 3)
    dm = (d - 0.5) / kh
    im = Image.fromarray(dm.astype(np.float32), 'F').resize(tam, Image.BILINEAR)
    return np.asarray(im)


def bisel(L, e1, e2, zona=None, fuente=None):
    """Línea tallada: recorta la tinta que está entre e1 y e2 mm del borde (del borde de la tinta
    actual o de las formas `fuente`), solo dentro de `zona`. Sigue curvas y esquinas solas."""
    img = np.asarray(L.img).copy()
    src = _formas_a_mascara(L, fuente) if fuente is not None else img >= 128
    Z = _formas_a_mascara(L, zona) if zona is not None else src
    k = L.k
    y0, y1, x0, x1 = _caja(Z, int(e2 * k) + 8, img.shape)
    dm = _dist_mm(src[y0:y1, x0:x1], k / 2, e2, (x1 - x0, y1 - y0))
    banda = (dm > e1) & (dm < e2) & Z[y0:y1, x0:x1] & src[y0:y1, x0:x1]
    sub = img[y0:y1, x0:x1]
    sub[banda] = 0
    L.img = Image.fromarray(img)
    L.d = ImageDraw.Draw(L.img)


def abrir(L, r=0.8, zona=None, holgura=0.15):
    """Quita, dentro de `zona`, la tinta más delgada que 2r (cuñas y astillas)."""
    img = np.asarray(L.img).copy()
    tinta = img >= 128
    Z = _formas_a_mascara(L, zona) if zona is not None else tinta
    k = L.k
    y0, y1, x0, x1 = _caja(Z, int((r + 1) * k) + 8, img.shape)
    t = tinta[y0:y1, x0:x1]
    h, w = t.shape
    kh = k / 2
    m = t.reshape(h // 2, 2, w // 2, 2).mean((1, 3)) >= 0.5
    d1 = (distancia_px(m, int(r * kh) + 4) - 0.5) / kh
    nucleo = d1 > r
    d2 = distancia_px(~nucleo, int((r + holgura) * kh) + 4) / kh
    d2 = np.asarray(Image.fromarray(d2.astype(np.float32), 'F').resize((w, h), Image.BILINEAR))
    fuera = (d2 > r + holgura) & t & Z[y0:y1, x0:x1]
    sub = img[y0:y1, x0:x1]
    sub[fuera] = 0
    L.img = Image.fromarray(img)
    L.d = ImageDraw.Draw(L.img)


def cerrar(L, r=0.6, zona=None, holgura=0.1):
    """Rellena, dentro de `zona`, los huecos más angostos que 2r (ranuras finas en las horquillas
    donde se juntan dos formas): quedan como una curva redonda de radio r."""
    img = np.asarray(L.img).copy()
    tinta = img >= 128
    Z = _formas_a_mascara(L, zona) if zona is not None else np.ones_like(tinta)
    k = L.k
    y0, y1, x0, x1 = _caja(Z, int((r + 1) * k) + 8, img.shape)
    t = tinta[y0:y1, x0:x1]
    h, w = t.shape
    kh = k / 2
    m = t.reshape(h // 2, 2, w // 2, 2).mean((1, 3)) >= 0.5
    d1 = (distancia_px(~m, int(r * kh) + 4) - 0.5) / kh       # distancia del fondo a la tinta
    engordada = ~(d1 > r)
    d2 = distancia_px(engordada, int((r + holgura) * kh) + 4) / kh
    d2 = np.asarray(Image.fromarray(d2.astype(np.float32), 'F').resize((w, h), Image.BILINEAR))
    llenar = (d2 > r + holgura) & ~t & Z[y0:y1, x0:x1]
    sub = img[y0:y1, x0:x1]
    sub[llenar] = 255
    L.img = Image.fromarray(img)
    L.d = ImageDraw.Draw(L.img)


# ---------------------------------------------------------------- plan de dibujo

class Plan:
    """Lista de operaciones; al final se crea un lienzo justo a la medida de la cruz."""

    def __init__(self):
        self.ops = []

    def poner(self, *formas, margen=0.0):
        self.ops.append(('poner', formas, margen))

    def quitar(self, *formas, margen=0.0):
        self.ops.append(('quitar', formas, margen))

    def ranura(self, pts, ancho=RANURA):
        """Línea tallada (corte de ancho constante con puntas redondas)."""
        self.ops.append(('ranura', (np.asarray(pts, float), ancho), 0.0))

    def separar(self, *formas, hueco=HUECO):
        """Pone la pieza con un corte limpio alrededor (la separa de lo que toque)."""
        self.quitar(*formas, margen=hueco)
        self.poner(*formas)

    def bisel(self, e1, e2, zona=None, fuente=None):
        """Línea tallada paralela al borde, entre e1 y e2 mm hacia dentro (ver `bisel`)."""
        self.ops.append(('bisel', (e1, e2, zona, fuente), 0.0))

    def abrir(self, r=0.8, zona=None):
        """Limpia cuñas y astillas más delgadas que 2r dentro de `zona`."""
        self.ops.append(('abrir', (r, zona), 0.0))

    def cerrar(self, r=0.6, zona=None):
        """Rellena huecos más angostos que 2r dentro de `zona` (horquillas)."""
        self.ops.append(('cerrar', (r, zona), 0.0))

    def lienzo(self, borde=5.0, px_mm=8, sobre=3):
        pts = np.vstack([p for op, f, m in self.ops if op == 'poner' for p in D._lista(f)])
        hx = float(np.abs(pts[:, 0]).max()) + borde
        hy = float(np.abs(pts[:, 1]).max()) + borde
        L = D.Lienzo(2 * math.ceil(hx), 2 * math.ceil(hy), px_mm=px_mm, sobre=sobre)
        for op, f, m in self.ops:
            if op == 'poner':
                L.poner(*f, margen=m)
            elif op == 'quitar':
                L.quitar(*f, margen=m)
            elif op == 'bisel':
                bisel(L, *f)
            elif op == 'abrir':
                abrir(L, *f)
            elif op == 'cerrar':
                cerrar(L, *f)
            else:
                L.linea(f[0], f[1], v=0)
        # simetría exacta: la mitad derecha es el espejo de la izquierda (todas las cruces son
        # simétricas por construcción; esto quita diferencias de medio píxel del rasterizado)
        m = np.asarray(L.img).copy()
        h = m.shape[1] // 2
        m[:, m.shape[1] - h:] = m[:, :h][:, ::-1]
        L.img = D.Image.fromarray(m)
        L.d = D.ImageDraw.Draw(L.img)
        return L


# ---------------------------------------------------------------- geometría

def rect(x0, y0, x1, y1):
    return np.array([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], float)


def arco(c, r, a0, a1, n=None):
    """Arco de circunferencia (grados; con y hacia abajo, 90° apunta abajo)."""
    if n is None:
        n = max(6, int(abs(a1 - a0) / 1.2) + 1)
    a = np.radians(np.linspace(a0, a1, n))
    return np.stack([c[0] + r * np.cos(a), c[1] + r * np.sin(a)], 1)


def ojiva(w, r, y0=0.0):
    """Arco apuntado de (-w/2, y0) a (w/2, y0) con la punta hacia arriba; r = radio de cada arco
    (r = w: arco equilátero; r > w: lanceta; r = w/2: medio punto)."""
    cx = r - w / 2
    phi = math.degrees(math.acos(min(1.0, cx / r)))
    izq = arco((cx, y0), r, 180, 180 + phi)
    der = arco((-cx, y0), r, -phi, 0)
    return np.vstack([izq, der[1:]])


def alto_ojiva(w, r):
    cx = r - w / 2
    return math.sqrt(r * r - cx * cx)


def lanceta(w, r, y_pie, y_arranque):
    """Ventana/brazo apuntado hacia arriba: lados rectos de y_pie a y_arranque y arco encima."""
    return np.vstack([[(-w / 2, y_pie)], ojiva(w, r, y_arranque), [(w / 2, y_pie)]])


def lobulo(r, h, R=None):
    """Lóbulo gótico (medio círculo abajo, arco apuntado arriba), centro en el origen; h = distancia
    del centro a la punta. Con R se da el radio de los arcos de la punta."""
    if R is None:
        R = (h * h + r * r) / (2 * r)
    return np.vstack([ojiva(2 * r, R), arco((0, 0), r, 0, 180)[1:-1]])


def almendra(w, L):
    """Ventana en almendra (vesica): punta arriba y abajo, ancho w, largo L, centro en el origen."""
    h, l = w / 2, L / 2
    R = (l * l + h * h) / (2 * h)
    cx = R - h
    a = math.degrees(math.asin(l / R))
    izq = arco((cx, 0), R, 180 - a, 180 + a)
    return np.vstack([izq, D.espejo(izq)[1:-1]])


def rombo(c, r, ry=None):
    ry = r if ry is None else ry
    return np.array([(c[0], c[1] - ry), (c[0] + r, c[1]), (c[0], c[1] + ry), (c[0] - r, c[1])], float)


def hacia(formas, ang, pos=(0.0, 0.0)):
    """Gira formas dibujadas apuntando hacia arriba (ang: 0 arriba, 90 derecha, 180 abajo,
    -90 izquierda) y las lleva a `pos`."""
    return D.mover(D.rotar(formas, ang), pos[0], pos[1])


def mitad(izq):
    """Contorno cerrado a partir de su mitad izquierda (de abajo a la punta): refleja en x = 0."""
    izq = np.asarray(izq, float)
    return np.vstack([izq, D.espejo(izq)[1:]])


def cadena(*tramos):
    """Une tramos de curva quitando el punto repetido entre uno y otro."""
    out = [np.asarray(tramos[0], float)]
    for t in tramos[1:]:
        out.append(np.asarray(t, float)[1:])
    return np.vstack(out)


def dist_min(a, b, paso=0.25):
    """Distancia mínima entre dos contornos cerrados (para comprobar anchos de tinta)."""
    a = D.remuestrear(np.vstack([a, a[:1]]), paso)
    b = D.remuestrear(np.vstack([b, b[:1]]), paso)
    d = np.sqrt(((a[:, None, :] - b[None, :, :]) ** 2).sum(-1))
    return float(d.min())


def aviso(nombre, valor, minimo):
    if valor < minimo:
        print('  ¡ojo! %s = %.2f mm (mínimo %.2f)' % (nombre, valor, minimo))


def cuadrifolio(r, h, d, giro=0.0):
    """Cuatro lóbulos góticos alrededor del origen (apuntando a los ejes si giro=0)."""
    lob = D.mover(lobulo(r, h), 0, -d)
    return [D.rotar(lob, giro + k * 90) for k in range(4)]


def u_tallada(x_a, y_cerrado, y_abierto, e1=2.6, e2=2.6 + RANURA):
    """Ranura en U dentro de un brazo recto de medio ancho x_a que va de y_cerrado (extremo, donde
    la U se cierra) a y_abierto (donde la U queda abierta). Devuelve (cortar, reponer)."""
    s = 1 if y_abierto > y_cerrado else -1
    cortar = rect(-x_a + e1, y_cerrado + s * e1, x_a - e1, y_abierto)
    reponer = rect(-x_a + e2, y_cerrado + s * e2, x_a - e2, y_abierto + s * 0.5)
    return cortar, reponer


# ---------------------------------------------------------------- 1. flor de lis

def petalo_central(largo, b0, bm, y0):
    """Pétalo central de la flor de lis: sale angosto, se ensancha y acaba en punta gótica."""
    h = largo
    p1 = ((-b0, y0 + 1.5), (-b0 - 0.2, y0 - 0.16 * h), (-bm * 1.12, y0 - 0.24 * h), (-bm * 0.88, y0 - 0.47 * h))
    t = np.subtract(p1[3], p1[2])
    p2 = (p1[3], np.add(p1[3], t * 1.05), (-bm * 0.16, y0 - 0.82 * h), (0.0, y0 - h))
    return mitad(cadena(D.bez(*p1, 40), D.bez(*p2, 40)))


# línea media del pétalo lateral (derecho), x hacia fuera e y hacia arriba, sobre la banda
PETALO_LAT = [(4.6, -1.3), (8.0, 2.2), (11.6, 5.8), (15.0, 8.6), (18.2, 9.6), (20.8, 8.4), (21.8, 5.8),
              (21.0, 3.0)]


# hojas de la flor de abajo: suben junto al pétalo central y abren la punta hacia fuera
PETALO_INF = [(4.8, -1.3), (6.6, 3.2), (8.6, 7.4), (10.8, 11.2), (13.2, 14.4), (15.8, 16.8)]


def hoja(cl, w0, wm, sm=0.35, paso=0.12):
    """Trazo en forma de hoja a lo largo de la línea media cl: raíz de ancho w0, panza wm en la
    fracción sm y punta fina."""
    def w(s):
        a = w0 + (wm - w0) * np.sin(np.pi / 2 * np.clip(s / sm, 0, 1))
        b = wm * np.clip((1 - s) / (1 - sm), 0, 1) ** 0.9
        return np.where(s < sm, a, b) + 0.12
    return D.trazo(cl, w, paso=paso)


def flor_de_lis(largo, b0, bm, banda, escala_lat=1.0, ancho_lat=(4.2, 5.8), puntos=None):
    """Flor de lis apuntando hacia arriba. La banda va de y=-banda[1] a y=0 (ahí entra el brazo).
    Devuelve (pétalos, banda)."""
    bw, bh = banda
    y0 = -bh
    F = [petalo_central(largo, b0, bm, y0)]
    cl = D.suave([(x * escala_lat, y0 - y * escala_lat) for x, y in (puntos or PETALO_LAT)], 24)
    der = hoja(cl, ancho_lat[0] * escala_lat, ancho_lat[1] * escala_lat, sm=0.3)
    F += D.simetrico(der)
    b = np.array([(-bw, y0), (bw, y0), (bw + 1.2, y0 / 2), (bw, 0), (-bw, 0), (-bw - 1.2, y0 / 2)])
    return F, b


def u_ojiva(a, q_abierto, q_cerrado, e1=2.6, e2=2.6 + RANURA, k=0.8):
    """Ranura en U dentro de un brazo recto de medio ancho a que apunta hacia arriba desde el
    cruce: abierta en q_abierto y cerrada con un arco apuntado cuya punta exterior llega a
    q_cerrado (distancias desde el cruce). Devuelve (cortar, reponer)."""
    w1, w2 = 2 * (a - e1), 2 * (a - e2)
    R1 = k * w1
    q_arr = q_cerrado - alto_ojiva(w1, R1)
    cortar = lanceta(w1, R1, -q_abierto, -q_arr)
    reponer = lanceta(w2, R1 - (e2 - e1), -q_abierto + 0.5, -q_arr)
    return cortar, reponer


def cruz_flordelis():
    P = Plan()
    a = 8.5                     # medio ancho de los brazos
    yc = -40.0                  # centro del travesaño
    banda = (11.0, 5.0)
    largo_sup, largo_inf = 27.0, 37.0
    f_sup, b_sup = flor_de_lis(largo_sup, 3.9, 6.6, banda)
    f_inf, b_inf = flor_de_lis(largo_inf, 3.8, 6.0, banda, ancho_lat=(4.0, 5.0), puntos=PETALO_INF)
    alto_sup, alto_inf = largo_sup + banda[1], largo_inf + banda[1]
    brazo_x = 62.0              # punta de los brazos laterales
    y_top = ARRIBA + alto_sup   # pie de la banda superior
    y_bot = ABAJO - alto_inf
    x_lat = brazo_x - alto_sup
    P.poner(rect(-a, y_top, a, y_bot), rect(-x_lat, yc - a, x_lat, yc + a))
    # líneas talladas: una U por brazo con remate en ojiva junto a la flor, abierta 4 mm antes
    # del cruce
    g0 = 4.0
    for ang, L in ((0, yc - y_top), (90, x_lat), (-90, x_lat), (180, y_bot - yc)):
        cortar, reponer = u_ojiva(a, a + g0, L - HUECO - 2.6)
        P.quitar(hacia(cortar, ang, (0, yc)))
        P.poner(hacia(reponer, ang, (0, yc)))
    # rombo tallado en el cruce
    rO = 10.0
    P.quitar(rombo((0, yc), rO))
    P.poner(rombo((0, yc), rO - RANURA * math.sqrt(2)))
    # flores y bandas
    extremos = [(0, (0, y_top), f_sup, b_sup), (90, (x_lat, yc), f_sup, b_sup),
                (-90, (-x_lat, yc), f_sup, b_sup), (180, (0, y_bot), f_inf, b_inf)]
    for ang, pos, f, b in extremos:
        P.poner(hacia(f, ang, pos))
    for ang, pos, f, b in extremos:
        P.separar(hacia(b, ang, pos))
    # horquillas entre pétalos: sin ranuras finas
    P.cerrar(0.6)
    return P


# ---------------------------------------------------------------- 2. trébol

def trebol(r, h, d, s):
    """Extremo trebolado apuntando hacia arriba, con la punta del lóbulo central en y=0.
    Devuelve (lóbulos, centro del trébol)."""
    lob = lobulo(r, h)
    cy = h + d
    F = [D.mover(lob, 0, h), hacia(lob, 90, (s, cy)), hacia(lob, -90, (-s, cy))]
    return F, (0.0, cy)


def cruz_trebol():
    P = Plan()
    a = 10.0
    yc = -40.0
    brazo_x = 62.0
    r, h, d, s = 7.6, 11.8, 7.4, 8.6
    tre, (_, cy) = trebol(r, h, d, s)
    ends = [(0, (0, ARRIBA)), (90, (brazo_x, yc)), (-90, (-brazo_x, yc)), (180, (0, ABAJO))]
    P.poner(rect(-a, ARRIBA + cy, a, ABAJO - cy), rect(-brazo_x + cy, yc - a, brazo_x - cy, yc + a))
    for ang, pos in ends:
        P.poner(hacia(tre, ang, pos))
    # línea tallada que sigue todo el borde a 2.6 mm
    P.bisel(2.6, 2.6 + RANURA)
    # ventana cuadrifolia en el cruce
    P.quitar(D.mover(cuadrifolio(4.0, 5.6, 3.8), 0, yc))
    return P


# ---------------------------------------------------------------- 3. ojival

def cruz_ojival():
    P = Plan()
    a = 10.0
    yc = -40.0
    brazo_x = 60.0
    w, rr = 2 * a, 27.0             # punta de lanceta de cada brazo
    ho = alto_ojiva(w, rr)
    rl, hl, dl = 11.0, 17.0, 10.0   # lóbulos del medallón (radio, punta, distancia al centro)
    anillo = 1.8                    # corte entre medallón y brazos
    y_g = -28.5                     # la U tallada se abre aquí (desde el centro)

    largos = [(0, yc - ARRIBA), (90, brazo_x), (-90, brazo_x), (180, ABAJO - yc)]
    for ang, L in largos:
        P.poner(hacia(lanceta(w, rr, 0.0, -(L - ho)), ang, (0, yc)))
    # línea tallada en U que sigue la lanceta de cada brazo
    i = 3.2
    for ang, L in largos:
        d1, d2 = i - RANURA / 2, i + RANURA / 2
        P.quitar(hacia(lanceta(w - 2 * d1, rr - d1, y_g, -(L - ho)), ang, (0, yc)))
        P.poner(hacia(lanceta(w - 2 * d2, rr - d2, y_g + 1.0, -(L - ho)), ang, (0, yc)))
    # medallón cuadrifolio apuntado, separado por un anillo de ancho constante
    med = D.mover(cuadrifolio(rl, hl, dl), 0, yc)
    P.separar(med, hueco=anillo)
    P.abrir(0.8, zona=[D.elipse((0, yc), 34, 34)])
    # línea tallada por dentro del borde del medallón
    P.bisel(2.5, 2.5 + RANURA, zona=med)
    # tracería: cuatro ventanas en almendra y un cuadrifolio tallado en el centro
    v = D.mover(almendra(7.2, 12.0), 0, -13.8)
    for k in range(4):
        P.quitar(D.mover(D.rotar(v, k * 90), 0, yc))
    q = D.mover(cuadrifolio(2.5, 3.6, 2.9, giro=45) + [D.elipse((0, 0), 2.6, 2.6, 60)], 0, yc)
    P.bisel(0.0, RANURA, zona=q, fuente=q)
    return P


# ---------------------------------------------------------------- 4. calada

def brazo_calado(L, a, af, flare=26.0, esquina=11.0):
    """Contorno de un brazo con remate gótico ensanchado, apuntando hacia arriba desde y=0."""
    y_f = -(L - flare)
    y_e = -(L - esquina)
    p0 = (-a, 1.0)
    fl = D.bez((-a, y_f), (-a, y_f - 0.45 * (flare - esquina)), (-a - 2.2, y_e + 3.4), (-af, y_e), 30)
    gb = D.bez2((-af, y_e), (-7.0, -L + 7.6), (0.0, -L), 30)
    return mitad(cadena(np.array([p0, (-a, y_f)]), fl, gb))


def luz_rueda(n, s, rho, x_s, R):
    """Luz de un rosetón de n luces apuntando hacia +x: lados rectos paralelos a los radios (radios
    de tracería de medio ancho s), pie redondo de radio rho y cabeza apuntada de radio R que arranca
    en x_s."""
    b = math.pi / n
    sb, cb = math.sin(b), math.cos(b)
    c = s / cb
    xc = (rho + s) / sb
    # arco del pie: de la tangente de abajo, por dentro, a la de arriba
    pie = arco((xc, 0), rho, 270 - math.degrees(b), 90 + math.degrees(b), 40)
    ps = np.array([x_s, x_s * math.tan(b) - c])
    C = ps + R * np.array([sb, -cb])
    ax = C[0] + math.sqrt(R * R - C[1] ** 2)
    a0 = math.degrees(math.atan2(ps[1] - C[1], ps[0] - C[0]))
    a1 = math.degrees(math.atan2(0 - C[1], ax - C[0]))
    cab = arco(C, R, a0, a1, 40)
    arriba = np.vstack([pie[-1:], [ps], cab])          # del pie a la punta, lado y > 0
    abajo = arriba[::-1] * (1, -1)
    return np.vstack([pie, arriba[1:], abajo[1:-1]])


def luz_pie_curvo(w, r, xc, rho_pie, y_arr):
    """Luz de lanceta (arco arriba, y hacia abajo) cuyo pie es un arco de radio rho_pie alrededor
    del origen (sigue al rosetón)."""
    x0, x1 = xc - w / 2, xc + w / 2
    xs = np.linspace(x1, x0, 20)
    pie = np.stack([xs, -np.sqrt(rho_pie ** 2 - xs ** 2)], 1)
    return np.vstack([D.mover(ojiva(w, r, y_arr), xc, 0), pie])


def dist_puntos(pts, poli, paso=0.2):
    """Distancia mínima de unos puntos al borde de un polígono cerrado."""
    b = D.remuestrear(np.vstack([poli, poli[:1]]), paso)
    return np.sqrt(((np.asarray(pts)[:, None, :] - b[None]) ** 2).sum(-1)).min(1)


def borde_interior(contorno, d):
    """Lado izquierdo del contorno de un brazo (de abajo a la punta) movido d mm hacia dentro."""
    izq = contorno[: len(contorno) // 2 + 1]
    izq = izq[izq[:, 0] < -0.3]
    c = D.remuestrear(izq, 0.2)
    nr = D.normales(c)
    if nr[len(nr) // 2, 0] < 0:
        nr = -nr
    return c + nr * d


def cruz_calada():
    P = Plan()
    a, af = 14.0, 20.5
    yc = -36.0
    brazo_x = 64.0
    f = 3.5                      # marco
    m = 2.4                      # parteluz
    largos = [(0, yc - ARRIBA), (90, brazo_x), (-90, brazo_x), (180, ABAJO - yc)]
    for ang, L in largos:
        P.poner(hacia(brazo_calado(L, a, af), ang, (0, yc)))
    # rosetón: aro tallado y ocho luces radiales con cabeza apuntada
    r_aro = 16.3
    luces_ros = [D.rotar(luz_rueda(8, 0.85, 1.3, 7.4, 4.4), 45 * k - 90) for k in range(8)]
    aviso('luz-aro', r_aro - RANURA - max(np.linalg.norm(p, axis=1).max() for p in luces_ros), 1.8)
    # tracería de cada brazo: dos luces de lanceta con parteluz, óculo cuadrifolio y guardapolvo
    wl = a - f - m / 2
    xl = m / 2 + wl / 2
    ha = alto_ojiva(wl, wl)
    rho_pie = r_aro + 2.2
    e_cap = (3.5, 3.5 + RANURA)            # ranura del remate (guardapolvo)
    cortes = []
    for ang, L in largos:
        contorno = brazo_calado(L, a, af)
        q_o = L - 12.0
        cuad = lambda q: D.mover(cuadrifolio(3.0, 3.2, 2.6, giro=45), 0, -q)
        while min(dist_min(o, contorno) for o in cuad(q_o)) < e_cap[1] + 1.8:
            q_o -= 0.2
        oc = cuad(q_o)
        if ang != 180:
            # arranque del arco de las luces: lo más alto posible a 2.2 mm del óculo
            q_s = q_o - ha
            while min(dist_min(D.mover(ojiva(wl, wl, -q_s), xl, 0), o) for o in oc) < 2.2:
                q_s -= 0.2
            luces = [luz_pie_curvo(wl, wl, sx, rho_pie, -q_s) for sx in (xl, -xl)]
        else:
            # brazo largo: dos pisos con el arco arriba (hacia el cruce) y un travesaño
            luz = lambda q_ap, q_pie: D.escalar(lanceta(wl, wl, q_pie, q_ap + ha), 1, -1)
            q_a1 = rho_pie
            while min(np.linalg.norm(D.mover(luz(q_a1, q_a1 + 20), xl, 0), axis=1)) < rho_pie:
                q_a1 += 0.2
            q_f2 = q_o
            while min(dist_min(D.mover(luz(q_f2 - 20, q_f2), xl, 0), o) for o in oc) < 2.2:
                q_f2 -= 0.2
            q_t = (q_a1 + q_f2) / 2 + ha / 2  # travesaño: dos pisos del mismo largo
            luces = []
            for sx in (xl, -xl):
                luces.append(D.mover(luz(q_a1, q_t - 1.2), sx, 0))
                luces.append(D.mover(luz(q_t + 1.2, q_f2), sx, 0))
        # el guardapolvo empieza donde su borde queda a 1.8 mm de las luces
        bi = borde_interior(contorno, e_cap[1])
        dl = dist_puntos(bi, luces[1] if ang != 180 else luces[3])
        malos = -bi[dl < 1.8, 1]
        q_g = (malos.max() + 0.3) if len(malos) else L - 26.0
        cortes.append(hacia(list(oc) + luces, ang, (0, yc)))
        zona = [rect(-a - 10, -q_g, a + 10, -L - 5)]
        P.bisel(e_cap[0], e_cap[1], zona=hacia(zona, ang, (0, yc)), fuente=hacia(contorno, ang, (0, yc)))
    for c in cortes:
        P.quitar(c)
    P.quitar(D.elipse((0, yc), r_aro, r_aro, 240))
    P.poner(D.elipse((0, yc), r_aro - RANURA, r_aro - RANURA, 240))
    P.quitar(D.mover(luces_ros, 0, yc))
    return P


# ---------------------------------------------------------------- 5. pináculo

def crochet(k=1.0):
    """Crochet: hoja que brota del borde inclinada hacia la punta del brazo y enrosca la punta
    hacia fuera y abajo (como el pétalo de una flor de lis). Coordenadas locales: el borde es el
    eje x (+x = hacia donde apunta) y la hoja crece hacia -y. Devuelve polígonos."""
    pts = [(-0.8, 0.8), (1.6, -1.3), (4.0, -3.0), (6.2, -4.8), (7.4, -6.8), (7.2, -8.6), (6.0, -9.6)]
    cl = D.suave([(x * k, y * k) for x, y in pts], 24)
    return hoja(cl, 3.0 * k, 3.6 * k, sm=0.4)


def en_borde(forma, origen, adelante, afuera):
    """Coloca una forma local (x hacia adelante, -y hacia afuera) sobre un borde."""
    adelante = np.asarray(adelante, float)
    afuera = np.asarray(afuera, float)
    return np.asarray(origen, float) + forma[:, :1] * adelante - forma[:, 1:] * afuera


def pinaculo(alto, collar=(8.0, 3.2), b0=4.6, panza=2.0, boton=(2.1, 5.0)):
    """Remate de pináculo apuntando hacia arriba (pie del collar en y=0): collar, aguja conopial
    (panza convexa abajo y cuello cóncavo) y un botón en rombo con punta corta arriba.
    Devuelve (remate, collar)."""
    cw, ch = collar
    y0 = -ch
    hb = alto - ch
    bm = b0 + panza                                   # medio ancho de la panza
    kw, kh = boton
    yk = y0 - hb + kh                                 # base del botón
    s1 = D.bez((-b0, y0 + 1.5), (-bm - 0.2, y0 - 0.10 * hb), (-bm, y0 - 0.32 * hb), (-2.3, y0 - 0.56 * hb), 60)
    t = s1[-1] - s1[-2]
    t = t / np.linalg.norm(t)
    s2 = D.bez(s1[-1], s1[-1] + t * 0.12 * hb, (-1.0, yk + 0.18 * hb), (-1.0, yk), 60)
    boton_izq = np.array([(-1.0, yk), (-kw, yk - 0.38 * kh), (0.0, y0 - hb)])
    F = [mitad(cadena(s1, s2, boton_izq))]
    col = np.array([(-cw, y0), (cw, y0), (cw + 1.6, y0 / 2), (cw, 0), (-cw, 0), (-cw - 1.6, y0 / 2)])
    return F, col


def cruz_pinaculo():
    P = Plan()
    a = 5.5
    yc = -38.0
    brazo_x = 46.0
    alto_sup, alto_lat, alto_inf = 34.0, 18.0, 24.0
    y_top = ARRIBA + alto_sup
    y_bot = ABAJO - alto_inf
    x_lat = brazo_x - alto_lat
    P.poner(rect(-a, y_top, a, y_bot), rect(-x_lat, yc - a, x_lat, yc + a))
    cro = crochet(0.85)
    up, dn, rt = np.array([0.0, -1.0]), np.array([0.0, 1.0]), np.array([1.0, 0.0])

    def par(t, u, nrm, punta):
        """Par de crochets a distancia t del cruce en la dirección u, apuntando hacia `punta`."""
        out = []
        for lado in (1, -1):
            o = np.array([0.0, yc]) + u * t + nrm * lado * a
            out += [en_borde(q, o, punta, nrm * lado) for q in cro]
        return out
    # brazo de arriba: un par; brazos laterales: un par; brazo de abajo: varios, todos hacia arriba
    P.poner(par((yc - y_top) * 0.5 + 1.0, up, rt, up))
    der = par(a + (x_lat - a) * 0.5 - 3.5, rt, up, rt)
    P.poner(der, D.espejo(der))
    for t in np.linspace(a + 22.0, (y_bot - yc) - 15.0, 4):
        P.poner(par(t, dn, rt, up))
    # línea tallada por el centro de cada brazo (la arista de la aguja)
    e = 7.5
    P.ranura([(0, yc - e), (0, y_top + HUECO + 3.0)])
    P.ranura([(0, yc + e), (0, y_bot - HUECO - 3.0)])
    P.ranura([(e, yc), (x_lat - HUECO - 3.0, yc)])
    P.ranura([(-e, yc), (-x_lat + HUECO + 3.0, yc)])
    # remates
    r_sup, c_sup = pinaculo(alto_sup)
    r_lat, c_lat = pinaculo(alto_lat, b0=4.2, panza=1.1, boton=(1.8, 4.0))
    r_inf, c_inf = pinaculo(alto_inf, b0=4.4, panza=1.8, boton=(1.9, 4.4))
    ends = [(0, (0, y_top), r_sup, c_sup), (90, (x_lat, yc), r_lat, c_lat),
            (-90, (-x_lat, yc), r_lat, c_lat), (180, (0, y_bot), r_inf, c_inf)]
    for ang, pos, r, c in ends:
        P.poner(hacia(r, ang, pos))
    for ang, pos, r, c in ends:
        P.separar(hacia(c, ang, pos))
    # rombo calado en el cruce
    P.quitar(rombo((0, yc), 5.0))
    return P


# ---------------------------------------------------------------- 6. patriarcal

def punta_lanza(largo, a, hombro=12.5):
    """Hoja de lanza en rombo apuntando hacia arriba; arranca en y=0 con medio ancho a: curva
    convexa hasta el hombro (sin cuello ni púas hacia atrás) y lados cóncavos hasta la punta."""
    L = largo
    ys = -0.42 * L
    izq = cadena(np.array([(-a, 1.0), (-a, 0.0)]),
                 D.bez((-a, 0.0), (-a - 0.15 * (hombro - a), -0.18 * L), (-hombro + 0.3, ys + 0.12 * L), (-hombro, ys), 40),
                 D.bez((-hombro, ys), (-hombro * 0.55, ys - 0.20 * L), (-hombro * 0.10, -0.78 * L), (0.0, -L), 40))
    return mitad(izq)


def ranura_rombo(p0, p1, ancho=RANURA, punta=2.4):
    """Ranura recta con los dos extremos en punta (rombo alargado)."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    u = (p1 - p0) / np.linalg.norm(p1 - p0)
    n = np.array([-u[1], u[0]]) * ancho / 2
    return np.array([p0, p0 + u * punta + n, p1 - u * punta + n, p1, p1 - u * punta - n, p0 + u * punta - n])


def cruz_patriarcal():
    P = Plan()
    a = 8.0
    y1, y2 = -66.0, -25.0           # barra corta (arriba) y barra larga
    x1, x2 = 41.0, 55.0             # alcance de cada barra (punta incluida)
    Ls, Lb, Li = 18.0, 21.0, 30.0   # largo de las puntas: de arriba, de la barra larga, de abajo
    P.poner(rect(-a, ARRIBA + Ls, a, ABAJO - Li), rect(-x1 + Ls, y1 - a, x1 - Ls, y1 + a),
            rect(-x2 + Lb, y2 - a, x2 - Lb, y2 + a))
    ps, pb, pi = punta_lanza(Ls, a, hombro=12.0), punta_lanza(Lb, a), punta_lanza(Li, a, hombro=13.0)
    P.poner(hacia(ps, 0, (0, ARRIBA + Ls)), hacia(pi, 180, (0, ABAJO - Li)))
    P.poner(hacia(ps, 90, (x1 - Ls, y1)), hacia(ps, -90, (-x1 + Ls, y1)))
    P.poner(hacia(pb, 90, (x2 - Lb, y2)), hacia(pb, -90, (-x2 + Lb, y2)))
    # ranuras en rombo alargado por el centro de cada brazo (bisel), de la tachuela a la punta
    rd = 8.0                        # medio diagonal de la tachuela
    e = rd + HUECO + 2.6            # donde empieza la ranura, desde el centro del cruce
    fin = 6.5                       # la ranura acaba a esta distancia de la punta
    rs = [((0, ARRIBA + fin), (0, y1 - e)), ((0, y1 + e), (0, y2 - e)), ((0, y2 + e), (0, ABAJO - fin))]
    for y, x in ((y1, x1), (y2, x2)):
        rs += [((e, y), (x - fin, y)), ((-e, y), (-x + fin, y))]
    for p0, p1 in rs:
        P.quitar(ranura_rombo(p0, p1))
    # tachuelas en rombo en cada cruce, separadas por un corte, con una faceta tallada
    for y in (y1, y2):
        P.separar(rombo((0, y), rd))
        P.quitar(rombo((0, y), rd - 2.4))
        P.poner(rombo((0, y), rd - 2.4 - 2.0))
    return P


# ---------------------------------------------------------------- salida

CRUCES = {
    1: ('flordelis', cruz_flordelis, 'Reliq · cruz flordelisada'),
    2: ('trebol', cruz_trebol, 'Reliq · cruz trebolada gótica'),
    3: ('ojival', cruz_ojival, 'Reliq · cruz ojival con medallón'),
    4: ('calada', cruz_calada, 'Reliq · cruz calada (vitral)'),
    5: ('pinaculo', cruz_pinaculo, 'Reliq · cruz de pináculos'),
    6: ('patriarcal', cruz_patriarcal, 'Reliq · cruz patriarcal de lanzas'),
}

if __name__ == '__main__':
    nums = [int(x) for x in sys.argv[1:]] or sorted(CRUCES)
    for n in nums:
        nombre, fn, titulo = CRUCES[n]
        plan = fn()
        L = plan.lienzo()
        salida_cruz(L, n, nombre, titulo + ' · %d × %d mm' % (L.ancho - 10, ALTO_CRUZ))
