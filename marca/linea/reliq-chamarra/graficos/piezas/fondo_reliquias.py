"""Fondo · Reliquias: estampado de repetición, módulo de 20 × 20 cm sin costuras.

Reliquias chicas (18-45 mm) con el mismo trazo espinoso de las letras RELIQ: cruces de espinas
de tres tamaños, dagas, clavos sueltos, Sagrados Corazones chicos (llamas y banda de espinas),
ramas de espinas y destellos de cuatro puntas. Tiene que leerse como un estampado tonal fino,
no como ruido: tinta en ~20 % del área, separaciones parejas, todo casi derecho.

Reparto (disco de Poisson con distancia «toroidal», la que da la vuelta por los bordes del
módulo): de la reliquia más grande a la más chica, cada una prueba muchas posiciones y giros al
azar y se queda con la que más aire deja a su alrededor; dos iguales no quedan juntas ni a la
misma altura o en la misma vertical (al repetir se verían filas). Luego se relaja: cada una se
mueve un poco hacia donde tiene más aire. Al final los destellos tapan, uno por uno, el hueco
más grande que quede.

Módulo exacto: se dibuja en un lienzo de 250 × 250 mm con cada reliquia en su lugar y sus copias
corridas ±200 mm (las 9), y el archivo se recorta al centro de 200 × 200 mm. Cada reliquia se
dibuja una vez y se pega en sus copias a desplazamientos enteros de píxel: las copias son
idénticas y la unión no se nota.

Entrega: archivos/fondo-reliquias.svg/.pdf/-300dpi.png (módulo) y fondo-reliquias-hoja.*
(3 × 4 módulos = 60 × 80 cm, para recortar con la pieza de la prenda en Illustrator).

    python3 marca/linea/reliq-chamarra/graficos/piezas/fondo_reliquias.py
    FONDO_RAPIDO=1 FONDO_TMP=<carpeta> ...   prueba a baja resolución, solo vista rápida 3 × 3
    FONDO_SEMILLA=<n> ...                     otro reparto (la semilla fija da siempre el mismo)
"""
import math
import os
import sys
import time

from PIL import Image, ImageDraw, ImageFilter

import comun
from comun import D, np
import vector

RAPIDO = os.environ.get('FONDO_RAPIDO') == '1'
TMP = os.environ.get('FONDO_TMP', '')               # carpeta para vistas rápidas (opcional)

MOD = 200.0                  # módulo (mm)
M = 25.0                     # margen del lienzo alrededor del módulo
LADO = MOD + 2 * M
PX, SOBRE = (6, 2) if RAPIDO else (12, 3)
K = PX * SOBRE               # px/mm del dibujo fino
HUECO = 1.2                  # hueco alrededor de cada reliquia (si algo se le acerca)
G = 2                        # px/mm de la rejilla del reparto
N = int(MOD * G)
BANDA = 0.4                  # entre dos iguales, separación mínima en x y en y: 0.4 × MOD/cuantas
PESO_FILA = 0.5              # cuánto castiga el reparto quedar en la misma fila o columna que otra igual
SEMILLA_REPARTO = int(os.environ.get('FONDO_SEMILLA', '5'))   # elegida entre 16: sin filas ni columnas y aire mínimo 7.5 mm


# ================================================================ utilidades

def _dilatar(a, n):
    """Dilata una máscara booleana n píxeles (octágono: cruz y cuadrado alternados)."""
    for i in range(n):
        b = a.copy()
        b[1:] |= a[:-1]; b[:-1] |= a[1:]
        c = b.copy()
        if i % 2 == 0:
            c[:, 1:] |= b[:, :-1]; c[:, :-1] |= b[:, 1:]
        else:
            c[:, 1:] |= a[:, :-1]; c[:, :-1] |= a[:, 1:]
        a = c
    return a


def _dilatar_toro(a, i):
    """Un paso de dilatación que da la vuelta por los bordes (rejilla toroidal)."""
    b = a | np.roll(a, 1, 0) | np.roll(a, -1, 0)
    if i % 2 == 0:
        return b | np.roll(b, 1, 1) | np.roll(b, -1, 1)
    return b | np.roll(a, 1, 1) | np.roll(a, -1, 1)


def distancia_toro(ocupado, tope):
    """Distancia (px de la rejilla) de cada celda a la tinta más cercana, dando la vuelta."""
    d = np.full(ocupado.shape, float(tope), np.float32)
    if not ocupado.any():
        return d
    d[ocupado] = 0
    a = ocupado.copy()
    for i in range(1, tope):
        a2 = _dilatar_toro(a, i)
        d[a2 & ~a] = i
        a = a2
        if a.all():
            break
    return d


def cortar(L, formas, margen, dentro=None, margen_dentro=2.0):
    """Hueco: borra la tinta bajo `formas` y `margen` mm alrededor (como L.quitar con margen,
    pero dilatando una máscara: rápido con cientos de púas). `dentro`: solo sobre esas formas."""
    polys = [p for p in D._lista(formas) if len(p) >= 3]
    if not polys:
        return
    k = min(L.px_mm, 12)
    todo = np.vstack(polys)
    x0, y0 = todo.min(0) - margen - 1.0
    x1, y1 = todo.max(0) + margen + 1.0
    W, H = int(math.ceil((x1 - x0) * k)), int(math.ceil((y1 - y0) * k))

    def raster(ps):
        tmp = Image.new('L', (W, H), 0)
        d = ImageDraw.Draw(tmp)
        for p in ps:
            if len(p) >= 3:
                d.polygon([tuple(v) for v in (p - (x0, y0)) * k], fill=255)
        return np.asarray(tmp) > 127
    a = _dilatar(raster(polys), int(round(margen * k)))
    if dentro is not None:
        a &= _dilatar(raster(D._lista(dentro)), int(round(margen_dentro * k)))
    m = Image.fromarray((a * 255).astype(np.uint8))
    m = m.resize((int(round(W * L.k / k)), int(round(H * L.k / k))), Image.BILINEAR)
    m = m.point(lambda v: 255 if v >= 128 else 0)
    L.img.paste(0, (int(round((x0 + L.ancho / 2) * L.k)), int(round((y0 + L.alto / 2) * L.k))), m)


def limpiar(L, area_min=1.6, hueco_min=1.2):
    """Quita motas sueltas (< area_min mm²) y tapa agujeros diminutos (< hueco_min mm²):
    en serigrafía las motas se caen y los agujeros se tapan. Devuelve cuántas de cada una."""
    k = L.px_mm
    quit, tap = 0, 0
    for c in vector.contornos(L.mascara(), 0.5, area_min=0.5):
        a = vector.area(c) / k ** 2
        p = (c + 0.5) / k - (L.ancho / 2, L.alto / 2)
        if 0 < a < area_min:
            L.quitar([p], margen=0.15); quit += 1
        elif -hueco_min < a < 0:
            L.poner([p], margen=0.15); tap += 1
    return quit, tap


def gota(p, largo_mm, ancho=0.7):
    """Goteo como los de las letras RELIQ: línea fina pareja que se afila en aguja en su último
    tercio. Siempre cuelga derecho hacia abajo (se pone después de girar la reliquia)."""
    c = np.stack([np.full(30, p[0]), p[1] + np.linspace(0, largo_mm, 30)], 1)
    return D.trazo(c, lambda s: ancho * np.where(s < 0.6, 1 - 0.1 * s, (1 - 0.06) * ((1 - s) / 0.4) ** 1.2))


def raya(p0, p1, ancho, punta=(0.0, 0.25)):
    """Línea recta de grosor parejo que se afila en sus extremos (para calados)."""
    c = np.stack([np.linspace(p0[0], p1[0], 24), np.linspace(p0[1], p1[1], 24)], 1)
    return D.trazo(c, lambda s: ancho * D.ahusado(s, punta[0], punta[1], 0.5), paso=0.15)


def centrar(ops):
    """Mueve la reliquia para que el centro de su caja quede en (0, 0)."""
    pts = np.vstack([p for op in ops if op[0] == 'poner' for p in D._lista(op[1]) if len(p) >= 3])
    c = (pts.min(0) + pts.max(0)) / 2
    out = []
    for op in ops:
        if op[0] == 'gota':
            out.append(('gota', [(np.asarray(p, float) - c, lg, w) for p, lg, w in op[1]]))
        else:
            out.append((op[0], D.mover(op[1], -c[0], -c[1])) + tuple(op[2:]))
    return out


# ================================================================ reliquias
# Cada una devuelve una lista de operaciones en coordenadas locales (mm, y hacia abajo):
# ('poner', formas) · ('quitar', formas) · ('cortar', formas, margen[, dentro]) ·
# ('gota', [(punto, largo, ancho)]). El orden es el de las capas: lo de delante abre antes
# su hueco con 'cortar' y luego se pone.

def cruz(rng, alto, grosor, n_gotas=0, cruce=0.31, prop=0.64, pelos=0.75):
    """Cruz de espinas (el trazo de gorro_cruz a escala chica): cuatro brazos del centro hacia
    fuera, cada uno acaba en tres agujas; nudo de lados cóncavos; goteos bajo el travesaño."""
    g = grosor
    ancho = alto * prop
    y0, y1 = -alto / 2, alto / 2
    yc = y0 + alto * cruce
    F = []
    for b in ((0, y0 + 0.41 * g), (0, y1 - 0.41 * g), (-ancho / 2 + 0.41 * g, yc), (ancho / 2 - 0.41 * g, yc)):
        a = np.array((0.0, yc)); b = np.array(b, float); d = b - a
        u = d / np.linalg.norm(d); nrm = np.array([-u[1], u[0]])
        a = a - u * g * 0.7
        cl = D.suave([a, a + d * 0.35 + nrm * 0.07 * g * rng.uniform(0.5, 1.3),
                      a + d * 0.7 - nrm * 0.055 * g * rng.uniform(0.5, 1.3), b], 30)
        lb = np.linalg.norm(d)
        f, _ = D.espinoso(cl, lambda s: g * (1.08 - 0.28 * s), rng, cada=max(1.6 * g, lb / 3.2),
                          largo_esp=(1.0, 1.8), angulo=(16, 34), adelante=0.92, puntas=(0, 0.30),
                          sin_espinas=(min(0.3, 1.4 * g / lb), 0.0), pelos=pelos, ancho_esp=0.32)
        F += f
        F += D.punta_partida(b - u * g * 0.9, d, g * 2.1, g * 0.42, n=3, abre=28, rng=rng)
    t = np.linspace(0, 2 * np.pi, 120, endpoint=False); rr = g * 1.05
    F.append(np.stack([rr * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 1.6,
                       yc + rr * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** 1.6], 1))
    ops = [('poner', F)]
    if n_gotas:
        lados = [-1, 1] if n_gotas > 1 else [int(rng.choice([-1, 1]))]
        xs = [lado * rng.uniform(g * 1.6, ancho * 0.34) for lado in lados]
        lg = (alto * 0.14, alto * 0.24)
        ops.append(('gota', [((x, yc + g * 0.25), rng.uniform(*lg), 0.7) for x in xs]))
    return ops


def daga(rng, largo=40.0, n_gotas=0):
    """Daga, punta abajo: hoja con filo calado y púas hacia la punta; guardamano espinoso que se
    curva hacia la hoja; puño amarrado (calados); pomo en rombo con tres agujas."""
    s = largo / 40.0
    Lb, wb = 22.5 * s, 4.4 * s
    gw, gt = 8.8 * s, 2.9 * s
    gl, gg = 7.0 * s, 3.3 * s
    ph, pw = 4.4 * s, 4.6 * s
    c = np.stack([np.zeros(90), np.linspace(0.2 * gt, Lb, 90)], 1)

    def perfil(q):
        u = np.clip((q - 0.36) / 0.64, 0, 1)
        return wb * (1 - 0.07 * q) * (1 - u ** 1.7)
    hoja, _ = D.espinoso(c, perfil, rng, cada=7.0 * s, largo_esp=(0.95, 1.3), angulo=(12, 19), adelante=1.0,
                         puntas=(0, 0), sin_espinas=(0.22, 0.30), ancho_esp=0.3, pelos=0.3,
                         largo_pelo=(0.12, 0.3), aspereza=0.04)
    q = np.linspace(0, 1, 400)
    q1 = q[perfil(q) >= 3.0][-1]
    arista = raya((0, 0.2 * gt + Lb * 0.07), (0, 0.2 * gt + Lb * q1), 0.85, punta=(0.08, 0.3))
    guarda = []
    for lado in (-1, 1):
        cg = D.suave([(0, 0), (lado * gw * 0.45, -0.35 * s), (lado * gw * 0.82, 0.2 * s), (lado * gw, 2.2 * s)], 20)
        f, _ = D.espinoso(cg, lambda q: gt * (1 - 0.42 * q), rng, cada=gw * 0.6, largo_esp=(1.3, 1.7),
                          angulo=(26, 38), lados=(-lado,), adelante=1.0, puntas=(0, 0.5),
                          sin_espinas=(0.4, 0.12), pelos=0.22, largo_pelo=(0.15, 0.35), aspereza=0.04)
        guarda += f
    guarda.append(np.array([(0, -2.3 * s), (2.1 * s, 0.15 * gt), (0, 2.6 * s), (-2.1 * s, 0.15 * gt)]))
    ya = -gt * 0.5 - 0.9 * s
    yb = ya - gl
    tt = np.linspace(0, 1, 14)
    wg = gg / 2 * (1 + 0.1 * np.sin(np.pi * tt))
    puno = [np.vstack([np.stack([-wg, ya + (yb - ya) * tt], 1), np.stack([wg, ya + (yb - ya) * tt], 1)[::-1]])]
    amarre = []
    for i in range(3):
        yi = ya + (yb - ya) * (i + 0.85) / 3.6
        amarre += raya((-gg * 0.8, yi + 0.65 * s), (gg * 0.8, yi - 0.65 * s), 0.8, punta=(0, 0))
    yp = yb - 0.9 * s - ph / 2
    pomo = [np.array([(0, yp - ph / 2), (pw / 2, yp), (0, yp + ph / 2), (-pw / 2, yp)])]
    pomo += D.punta_partida((0, yp - ph * 0.3), (0, -1), 5.4 * s, 1.5 * s, n=3, abre=28, rng=rng)
    ops = [('poner', hoja), ('quitar', arista), ('poner', puno), ('quitar', amarre),
           ('cortar', guarda, 1.0), ('poner', guarda), ('cortar', pomo, 0.9), ('poner', pomo)]
    if n_gotas:
        lados = [-1, 1] if n_gotas > 1 else [int(rng.choice([-1, 1]))]
        ops.append(('gota', [((lado * rng.uniform(wb / 2 + 2.8 * s, gw * 0.7), gt * 0.3),
                               rng.uniform(5.0, 8.0) * s, 0.7) for lado in lados]))
    return ops


def clavo(rng, largo=27.0):
    """Clavo forjado suelto: cabeza plana irregular con espolones, vástago recto que se afila en
    aguja, borde áspero con púas hacia la punta y arista calada a lo largo."""
    s = largo / 27.0
    w0 = 3.4 * s
    c = np.stack([np.zeros(100), np.linspace(0, largo, 100)], 1)

    def perfil(q):
        u = np.clip((q - 0.5) / 0.5, 0, 1)
        return w0 * (1 - 0.12 * q) * (1 - u ** 1.5)
    cuerpo, _ = D.espinoso(c, perfil, rng, cada=7.0 * s, largo_esp=(0.95, 1.3), angulo=(13, 20), adelante=1.0,
                           puntas=(0, 0), sin_espinas=(0.18, 0.35), ancho_esp=0.3, pelos=0.4,
                           largo_pelo=(0.15, 0.35), aspereza=0.05)
    cw, ch = 9.6 * s, 2.5 * s
    j = lambda e=0.12: rng.uniform(-e, e) * s
    abajo = [(-cw * 0.47, 0.05 + j()), (-cw * 0.25, 0.5 + j(0.05)), (0, 0.55), (cw * 0.25, 0.5 + j(0.05)),
             (cw * 0.47, 0.05 + j())]
    arriba = [(cw * 0.47, -ch * 0.92 + j()), (cw * 0.25, -ch * 1.0 + j()), (0, -ch * 1.03),
              (-cw * 0.25, -ch * 0.99 + j()), (-cw * 0.47, -ch * 0.9 + j())]
    cabeza = np.vstack([D.suave(abajo, 8), [(cw / 2, -ch * 0.42 + j())], D.suave(arriba, 8),
                        [(-cw / 2, -ch * 0.42 + j())]])
    cuerpo.append(cabeza)
    for lado in (-1, 1):
        cuerpo += D.espina((lado * cw * 0.45, -ch * 0.45), (lado, -rng.uniform(0.0, 0.12)),
                           rng.uniform(2.2, 2.9) * s, ch * 0.55, curva=0.06 * lado)
    for x in (-cw * 0.22, cw * 0.05, cw * 0.3) + rng.uniform(-0.6, 0.6, 3):
        cuerpo += D.espina((x, -ch * 0.85), (rng.uniform(-0.45, 0.45), -1), rng.uniform(0.7, 1.1), 0.6)
    q = np.linspace(0, 1, 300)
    q1 = q[perfil(q) >= 2.95][-1]
    qa = np.linspace(0.05, q1, 60)
    ca = np.stack([0.1 * perfil(qa), qa * largo], 1)
    arista = D.trazo(ca, lambda u: 0.8 * D.ahusado(u, 0.06, 0.3, 0.5), paso=0.15)
    return [('poner', cuerpo), ('quitar', arista)]


def trenza(cb, perf_ancho, amp, rng, vuelta=5.0, margen=0.7):
    """Dos ramas torcidas a lo largo de cb (corona de espinas): ops para dibujarlas con hueco en
    cada cruce (la de encima abre su hueco en la de abajo)."""
    P = D.remuestrear(cb, 0.2)
    n = len(P)
    s = np.linspace(0, 1, n)
    nr = D.normales(P)
    k = D.largo(P) / vuelta
    fase = 2 * np.pi * (k * s + 0.05 * np.sin(2 * np.pi * 3 * s + rng.uniform(0, 6))) + rng.uniform(0, 6)
    env = np.minimum(1, np.minimum(s / 0.12, (1 - s) / 0.12)) ** 0.6
    debajo, encima, nucleo = [], [], []
    for signo, w0 in ((1, 1.0), (-1, 0.9)):
        c = P + nr * (signo * amp * env * np.sin(fase))[:, None]
        w = perf_ancho(s) * w0 * (1 + 0.06 * D.ruido(n, rng, periodo=10, octavas=2))
        quads = D.trazo(c, w, 0.2)
        cf = np.cos(fase) * signo
        nq = len(quads)
        for jq, qd in enumerate(quads):
            i = min(n - 1, int(round((jq + 0.5) / nq * (n - 1))))
            (encima if cf[i] > 0 else debajo).append(qd)
            if cf[i] > 0.6:
                nucleo.append(qd)
    return [('poner', debajo), ('cortar', nucleo, margen, debajo, 0.1), ('poner', encima)], debajo + encima


def corazon_sagrado(rng, ancho=22.0):
    """Sagrado Corazón chico: tres llamas que salen de arriba, corazón de borde áspero con un
    brillo calado, y corona de espinas (dos ramas torcidas) que lo cruza y sobresale con púas."""
    s = ancho / 22.0
    cont = D.corazon((0, 0), ancho, n=360, punta=1.12)
    ymin, ymax = cont[:, 1].min(), cont[:, 1].max()
    H = ymax - ymin
    dip = cont[0]

    def lengua(base, h, wmax, b1, b2, b3):
        base = np.asarray(base, float)
        cl = D.bez(base, base + (b1, -h * 0.36), base + (b2, -h * 0.72), base + (b3, -h), 60)
        pf = lambda q: wmax * np.minimum(1, (q + 0.1) / 0.3) ** 0.45 * (1 - q) ** 1.35
        f, _ = D.espinoso(cl, pf, rng, cada=1e9, puntas=(0, 0), pelos=0.5, largo_pelo=(0.15, 0.35),
                          aspereza=0.08)
        return f
    # la llama del centro nace en la hendidura; las de los lados salen de ella por encima de los
    # lóbulos (así las tres son una sola mancha y ninguna queda como mota suelta)
    llamas = (lengua(dip + (0, 1.0 * s), 15.5 * s, 4.8 * s, 1.6 * s, -1.9 * s, 0.9 * s)
              + lengua(dip + (-0.7 * s, -4.4 * s), 9.0 * s, 3.4 * s, -1.2 * s, -4.0 * s, -2.4 * s)
              + lengua(dip + (0.7 * s, -4.4 * s), 8.4 * s, 3.4 * s, 1.2 * s, 3.9 * s, 2.3 * s))
    n = len(cont)
    k0 = int(n * 0.06)
    borde = cont[k0:n - k0 + 1]
    i_der = int(np.argmax(cont[:, 0]))
    nrc = D.normales(cont)
    fuera = 1 if nrc[i_der][0] > 0 else -1
    rim, _ = D.espinoso(borde, 1.3 * s, rng, cada=1e9, lados=(fuera,), puntas=(0, 0), pelos=0.8,
                        largo_pelo=(0.25, 0.6), aspereza=0.10)
    punta = cont[int(np.argmax(cont[:, 1]))]
    cuerpo = [cont] + rim + D.espina(punta - (0, 1.6 * s), (0, 1), 3.0 * s, 1.7 * s)
    # corona de espinas
    yb = ymin + 0.42 * H
    xs = 0.67 * ancho
    cb = D.suave([(-xs, yb - 0.5 * s), (-xs * 0.35, yb + 1.0 * s), (xs * 0.35, yb + 1.0 * s), (xs, yb - 0.7 * s)], 30)
    cb = D.rotar(cb, rng.uniform(-8, -3), (0, yb))
    w_rama = lambda q: 1.4 * s * np.minimum(1, np.minimum(q / 0.08, (1 - q) / 0.08)) ** 0.5
    ops_tr, ramas = trenza(cb, w_rama, 0.75 * s, rng, vuelta=11.0 * s)
    puas = []
    # púas: dos en cada punta (fuera del corazón) y tres sobre el corazón
    for i, (sp, lado, lg) in enumerate(((0.07, 1, 4.4), (0.12, -1, 3.8), (0.30, 1, 3.2), (0.55, -1, 3.2),
                                        (0.74, 1, 3.2), (0.88, 1, 3.8), (0.93, -1, 4.4))):
        p, tg, nrb = D.en(cb, sp + rng.uniform(-0.015, 0.015))
        sentido = -1 if sp < 0.5 else 1
        d = D.rotar_vec(tg * sentido, rng.uniform(38, 55) * lado * sentido)
        b = p + nrb * lado * 0.6 * s
        puas += D.espina(b, d, lg * rng.uniform(0.9, 1.1) * s, 0.95 * s, curva=rng.uniform(-0.1, 0.1))
    return ([('poner', llamas), ('cortar', cuerpo, 1.0), ('poner', cuerpo),
             ('cortar', ramas + puas, 1.0), ('poner', puas)] + ops_tr)


def rama(rng, largo=24.0):
    """Rama de espinas: varita arqueada que nace roma (quebrada) y acaba en aguja, con pocas
    agujas largas a destiempo que apuntan hacia la punta (casi todas por fuera del arco) y una
    ramita corta."""
    s = largo / 24.0
    L2 = largo / 2
    comba = rng.uniform(3.6, 4.6) * s
    c = D.suave([(-L2, comba * 0.55), (-L2 * 0.45, -comba * 0.25), (L2 * 0.2, -comba * 0.45), (L2, comba * 0.45)], 24)
    perf = lambda q: 1.65 * s * (1 - 0.4 * q) * np.minimum(1, (1 - q) / 0.22) ** 0.8 * np.minimum(1, q / 0.05 + 0.5)
    F, pf = D.espinoso(c, perf, rng, cada=1e9, puntas=(0, 0), pelos=0.35, largo_pelo=(0.25, 0.5), aspereza=0.08)
    fuera = 1 if D.en(c, 0.5)[2][1] < 0 else -1          # lado de arriba: por fuera del arco
    sps = np.array([0.16, 0.36, 0.52, 0.70, 0.84]) + rng.uniform(-0.04, 0.04, 5)
    lados = [fuera, fuera, -fuera, fuera, fuera]
    if rng.uniform() < 0.5:
        lados[1], lados[2] = lados[2], lados[1]
    largos = np.array([4.6, 5.2, 3.0, 4.4, 3.4]) * rng.uniform(0.88, 1.1, 5)
    for sp, lado, lg in zip(sps, lados, largos):
        p, t, nr = D.en(c, sp)
        wi = float(pf(sp))
        d = D.rotar_vec(t, rng.uniform(36, 50) * lado)
        F += D.espina(p + nr * lado * wi * 0.3, d, lg * s * (1 - 0.2 * sp), rng.uniform(1.0, 1.2) * s,
                      curva=-0.08 * lado)
    sp = rng.uniform(0.24, 0.3)
    p, t, nr = D.en(c, sp)
    d = D.rotar_vec(t, 40 * -fuera)
    c2 = D.suave([p, p + d * 3.2 * s + nr * -fuera * 0.4 * s, p + d * 6.5 * s], 12)
    f2, _ = D.espinoso(c2, lambda q: 1.25 * s * (1 - q) ** 0.8, rng, cada=1e9, puntas=(0, 0), pelos=0.2)
    F += f2
    return [('poner', F)]


def destello(rng, r=5.0):
    """Destello de cuatro puntas (la de arriba más larga), de agujas cóncavas."""
    F = []
    for ang, f, wb in ((-90, 1.0, 1.8), (90, 0.86, 1.8), (0, 0.6, 1.4), (180, 0.6, 1.4)):
        d = np.array([math.cos(math.radians(ang)), math.sin(math.radians(ang))])
        F += D.espina(-d * 0.4, d, r * f * rng.uniform(0.94, 1.06) + 0.4, wb, afilado=1.6)
    F.append(D.poligono_reg((0, 0), 1.15, 4, 0))
    return [('poner', F)]


# tipo, familia, cuántas por módulo, tamaños (mm), giro máximo (°), fábrica(rng, tamaño, i)
TIPOS = [
    ('cruz_g', 'cruz', 4, (41.0, 45.0), 8, lambda r, t, i: cruz(r, t, 0.7 + 0.08 * t, n_gotas=2 if i % 2 == 0 else 1)),
    ('daga', 'arma', 5, (37.0, 42.0), 20, lambda r, t, i: daga(r, t, n_gotas=(2, 0, 1, 0, 1)[i % 5])),
    ('corazon', 'corazon', 4, (19.0, 21.0), 15, lambda r, t, i: corazon_sagrado(r, t)),
    ('cruz_m', 'cruz', 4, (28.0, 32.0), 8, lambda r, t, i: cruz(r, t, 0.7 + 0.08 * t, n_gotas=i % 2, pelos=0.6)),
    ('clavo', 'arma', 4, (24.0, 29.0), 20, lambda r, t, i: clavo(r, t)),
    ('rama', 'rama', 4, (22.0, 27.0), 20, lambda r, t, i: rama(r, t)),
    ('cruz_c', 'cruz', 5, (18.0, 21.0), 8, lambda r, t, i: cruz(r, t, 0.7 + 0.08 * t, pelos=0.45)),
]
REFLEJABLES = {'clavo', 'rama'}


# ================================================================ reparto toroidal

def girar_ops(ops, giro, reflejo=False):
    out = []
    for op in ops:
        if op[0] == 'gota':
            pts = []
            for p, lg, w in op[1]:
                q = np.array([[-p[0] if reflejo else p[0], p[1]]])
                pts.append((D.rotar(q, giro)[0], lg, w))
            out.append(('gota', pts))
        else:
            f = D.espejo(op[1]) if reflejo else op[1]
            out.append((op[0], D.rotar(f, giro)) + tuple(op[2:]))
    return out


def huella(ops):
    """Máscara de la tinta de la reliquia en la rejilla del reparto (G px/mm), con su borde."""
    polys = [p for op in ops if op[0] == 'poner' for p in D._lista(op[1]) if len(p) >= 3]
    for op in ops:
        if op[0] == 'gota':
            for p, lg, w in op[1]:
                polys += gota(p, lg, w)
    todo = np.vstack(polys)
    x0, y0 = (np.floor(todo.min(0) * G) - 2).astype(int)
    x1, y1 = (np.ceil(todo.max(0) * G) + 2).astype(int)
    im = Image.new('L', (int(x1 - x0), int(y1 - y0)), 0)
    d = ImageDraw.Draw(im)
    for p in polys:
        d.polygon([tuple(v) for v in p * G - (x0, y0)], fill=255, outline=255)
    a = np.asarray(im) > 0
    er = a & np.roll(a, 1, 0) & np.roll(a, -1, 0) & np.roll(a, 1, 1) & np.roll(a, -1, 1)
    ys, xs = np.nonzero(a)
    by, bx = np.nonzero(a & ~er)
    return {'x': xs + x0, 'y': ys + y0, 'bx': bx + x0, 'by': by + y0}


def tamano_visual(tipo, tam):
    return tam * (1.35 if tipo == 'corazon' else 1.0)


def instancias():
    """Todas las reliquias del módulo (sin lugar todavía), de la más grande a la más chica."""
    lista = []
    for ti, (tipo, fam, cuantas, (t0, t1), giro, fab) in enumerate(TIPOS):
        tams = np.linspace(t0, t1, cuantas)
        np.random.default_rng(100 + ti).shuffle(tams)
        for i in range(cuantas):
            semilla = 1000 * (ti + 1) + i
            ops = centrar(fab(np.random.default_rng(semilla), float(tams[i]), i))
            # aire con otra igual: ~85 % del lado de la red hexagonal con `cuantas` por módulo
            # (así las del mismo tipo se reparten por todo el módulo y no hacen parejas ni filas)
            hexa = math.sqrt(2 * MOD ** 2 / (cuantas * math.sqrt(3)))
            lista.append({'tipo': tipo, 'fam': fam, 'tam': float(tams[i]), 'giro_max': giro, 'ops': ops,
                          'semilla': semilla, 'reflejo': tipo in REFLEJABLES and i % 2 == 1,
                          'aire_igual': max(20.0, 0.85 * hexa - tamano_visual(tipo, float(tams[i]))),
                          'banda': BANDA * MOD / cuantas})
    return lista


class Reparto:
    """Estado del reparto en la rejilla toroidal: cuántas reliquias tocan cada celda (todas, por
    tipo y por familia) y la huella de cada una en sus giros posibles."""

    def __init__(self, tope_mm=40, tope_igual_mm=80):
        self.tope = int(tope_mm * G)
        self.tope_igual = int(tope_igual_mm * G)
        self.todo = np.zeros((N, N), np.int16)
        self.tipo, self.fam = {}, {}
        self.items = []

    def _celdas(self, it, cx=None, cy=None, ai=None):
        h = it['huellas'][it['ai'] if ai is None else ai]
        cx = it['cx'] if cx is None else cx
        cy = it['cy'] if cy is None else cy
        return (h['y'] + cy) % N, (h['x'] + cx) % N

    def _sumar(self, it, v):
        iy, ix = self._celdas(it)
        self.todo[iy, ix] += v
        self.tipo.setdefault(it['tipo'], np.zeros((N, N), np.int16))[iy, ix] += v
        self.fam.setdefault(it['fam'], np.zeros((N, N), np.int16))[iy, ix] += v

    def mapas(self, it):
        """Distancias (sin contar a `it` si ya está puesta): a todo, a su tipo y a su familia."""
        vacio = np.zeros((N, N), np.int16)
        otras = [o for o in self.items if o is not it and o['tipo'] == it['tipo']]
        return (distancia_toro(self.todo > 0, self.tope),
                distancia_toro(self.tipo.get(it['tipo'], vacio) > 0, self.tope_igual),
                distancia_toro(self.fam.get(it['fam'], vacio) > 0, self.tope),
                np.array([o['cx'] for o in otras]), np.array([o['cy'] for o in otras]))

    def nota(self, it, mapas, cx, cy, ai, aire_igual, aire_familia):
        h = it['huellas'][ai]
        iy, ix = (h['by'] + cy) % N, (h['bx'] + cx) % N
        d, dt, df, ox, oy = mapas
        aire = float(d[iy, ix].min()) / G
        ai_t = float(dt[iy, ix].min()) / G
        ai_f = float(df[iy, ix].min()) / G
        aire_igual = it.get('aire_igual', aire_igual)
        # filas y columnas: dos iguales a la misma altura (o en la misma vertical) se leen como fila
        # al repetir el módulo; se castiga quedar a menos de `banda` mm de otra igual en x o en y
        fila = 0.0
        if len(ox):
            ddx = float(np.abs((cx - ox + N // 2) % N - N // 2).min()) / G
            ddy = float(np.abs((cy - oy + N // 2) % N - N // 2).min()) / G
            banda = it.get('banda', 0.0)
            fila = max(0.0, banda - ddx) + max(0.0, banda - ddy)
        return (aire - 1.5 * max(0.0, aire_igual - ai_t) - 0.8 * max(0.0, aire_familia - ai_f)
                - PESO_FILA * fila), aire

    def poner(self, it, nueva=False):
        if nueva:
            self.items.append(it)
        self._sumar(it, 1)

    def quitar(self, it):
        self._sumar(it, -1)


def huellas_de(inst):
    angs = np.linspace(-inst['giro_max'], inst['giro_max'], 9)
    return angs, [huella(girar_ops(inst['ops'], a, inst['reflejo'])) for a in angs]


def repartir(lista, semilla=SEMILLA_REPARTO, candidatos=300, aire_min=4.0, aire_igual=34.0, aire_familia=16.0,
             pasadas=(9.0, 6.0, 4.0, 2.5, 1.5), n_destellos=9, verbose=True):
    """Disco de Poisson toroidal con «mejor candidata» y después relajación.

    1. De la más grande a la más chica, cada reliquia prueba `candidatos` lugares y giros y se
       queda con el que deja más aire (distancia a la tinta más cercana, dando la vuelta por los
       bordes del módulo). Castiga quedar cerca de otra igual o de la misma familia, y quedar
       a la misma altura (o en la misma vertical) que otra igual: al repetir el módulo eso se
       leería como filas o columnas.
    2. Relajación: varias pasadas en las que cada reliquia, por turnos, se mueve un poco (cada
       pasada menos) y se queda donde más aire tiene: los huecos se emparejan.
    3. Destellos: uno por uno en el hueco más grande, lejos de otros destellos."""
    rng = np.random.default_rng(semilla)
    R = Reparto()
    for inst in lista:
        angs, hs = huellas_de(inst)
        it = dict(inst, angs=angs, huellas=hs)
        mp = R.mapas(it)
        mejor = None
        for _ in range(candidatos):
            ai = int(rng.integers(0, len(angs)))
            cx, cy = int(rng.integers(0, N)), int(rng.integers(0, N))
            nt, aire = R.nota(it, mp, cx, cy, ai, aire_igual, aire_familia)
            if aire >= aire_min and (mejor is None or nt > mejor[0]):
                mejor = (nt, cx, cy, ai)
        if mejor is None:
            if verbose:
                print('  sin lugar: %s %.0f mm' % (inst['tipo'], inst['tam']))
            continue
        _, it['cx'], it['cy'], it['ai'] = mejor
        R.poner(it, nueva=True)
    def mover(it, radio, intentos, lejos=0):
        """Prueba `intentos` lugares a menos de `radio` mm (y `lejos` en cualquier parte del
        módulo) y deja la reliquia donde mejor nota saca."""
        R.quitar(it)
        mp = R.mapas(it)
        mejor = R.nota(it, mp, it['cx'], it['cy'], it['ai'], aire_igual, aire_familia) + (it['cx'], it['cy'], it['ai'])
        r = int(radio * G)
        for j in range(intentos + lejos):
            if j < intentos:
                dx, dy = rng.integers(-r, r + 1, 2)
                ai = int(np.clip(it['ai'] + rng.integers(-2, 3), 0, len(it['angs']) - 1))
                cx, cy = (it['cx'] + int(dx)) % N, (it['cy'] + int(dy)) % N
            else:
                ai = int(rng.integers(0, len(it['angs'])))
                cx, cy = int(rng.integers(0, N)), int(rng.integers(0, N))
            nt, aire = R.nota(it, mp, cx, cy, ai, aire_igual, aire_familia)
            if nt > mejor[0] and (aire >= aire_min or aire > mejor[1]):
                mejor = (nt, aire, cx, cy, ai)
        it['cx'], it['cy'], it['ai'] = mejor[2:]
        it['aire'] = mejor[1]
        R.poner(it)

    for radio in pasadas:
        for k in rng.permutation(len(R.items)):
            mover(R.items[k], radio, 90)
    # las que quedaron más apretadas buscan lugar en todo el módulo; luego un último ajuste fino
    for _ in range(3):
        for it in sorted(R.items, key=lambda d: d['aire'])[:5]:
            mover(it, 6.0, 60, lejos=300)
    for k in rng.permutation(len(R.items)):
        mover(R.items[k], 2.0, 60)
    aires = []
    for it in R.items:
        R.quitar(it)
        d = distancia_toro(R.todo > 0, R.tope)
        h = it['huellas'][it['ai']]
        aires.append(float(d[(h['by'] + it['cy']) % N, (h['bx'] + it['cx']) % N].min()) / G)
        R.poner(it)
    dist = distancia_toro(R.todo > 0, R.tope)
    puestas = [dict(it, x=it['cx'] / G - MOD / 2, y=it['cy'] / G - MOD / 2, giro=float(it['angs'][it['ai']]),
                    aire=a) for it, a in zip(R.items, aires)]
    # destellos
    gl = np.zeros((N, N), bool)
    for i in range(n_destellos):
        dg = distancia_toro(gl, R.tope)
        nota = np.where(dg >= 34 * G, dist, 0)
        iy, ix = np.unravel_index(int(np.argmax(nota)), nota.shape)
        hueco = float(dist[iy, ix]) / G
        if hueco < 10.0:
            break
        r = float(np.clip(hueco - 5.0, 4.2, 6.2))
        sem = 9000 + i
        ops = destello(np.random.default_rng(sem), r)
        giro = float(rng.uniform(-10, 10))
        h = huella(girar_ops(ops, giro))
        jy, jx = (h['y'] + iy) % N, (h['x'] + ix) % N
        R.todo[jy, jx] += 1
        gl[jy, jx] = True
        dist = distancia_toro(R.todo > 0, R.tope)
        puestas.append({'tipo': 'destello', 'fam': 'destello', 'tam': r, 'ops': ops, 'semilla': sem,
                        'reflejo': False, 'x': ix / G - MOD / 2, 'y': iy / G - MOD / 2, 'giro': giro,
                        'aire': hueco})
    if verbose:
        a = np.array(aires)
        print('  aire entre reliquias: mín %.1f · media %.1f · máx %.1f mm' % (a.min(), a.mean(), a.max()))
        txt = []
        for tipo in dict.fromkeys(it['tipo'] for it in R.items):
            its = [it for it in R.items if it['tipo'] == tipo]
            dmin = min((float(np.hypot(*((np.array([a['cx'] - b['cx'], a['cy'] - b['cy']]) + N / 2) % N - N / 2))) / G
                        for a in its for b in its if a is not b), default=0)
            txt.append('%s %.0f' % (tipo, dmin))
        print('  centros iguales más cercanos (mm): ' + ' · '.join(txt))
    return puestas, R.todo > 0, dist


def medir_reparto(ocupado, dist):
    """Cobertura local (ventanas de 60 mm que dan la vuelta) y hueco más grande."""
    a = ocupado.astype(np.float32)
    w = int(60 * G)
    c = np.cumsum(np.cumsum(np.pad(a, ((0, w), (0, w)), mode='wrap'), 0), 1)
    c = np.pad(c, ((1, 0), (1, 0)))
    loc = (c[w:w + N, w:w + N] - c[:N, w:w + N] - c[w:w + N, :N] + c[:N, :N]) / (w * w)
    return {'cobertura': float(a.mean()), 'local_min': float(loc.min()), 'local_max': float(loc.max()),
            'local_std': float(loc.std()), 'hueco_max': float(dist.max()) / G}


# ================================================================ dibujo

def dibujar_reliquia(inst):
    """Dibuja la reliquia (girada) en su propio lienzo fino centrado en (0, 0)."""
    ops = girar_ops(inst['ops'], inst['giro'], inst['reflejo'])
    polys = [p for op in ops if op[0] in ('poner', 'cortar') for p in D._lista(op[1]) if len(p) >= 3]
    for op in ops:
        if op[0] == 'gota':
            for p, lg, w in op[1]:
                polys += gota(p, lg, w)
    medio = int(math.ceil(np.abs(np.vstack(polys)).max() + HUECO + 2.0))
    Lz = D.Lienzo(2 * medio, 2 * medio, px_mm=PX, sobre=SOBRE)
    for op in ops:
        if op[0] == 'poner':
            Lz.poner(op[1])
        elif op[0] == 'quitar':
            Lz.quitar(op[1])
        elif op[0] == 'cortar':
            cortar(Lz, op[1], *op[2:])
        elif op[0] == 'gota':
            for p, lg, w in op[1]:
                Lz.poner(gota(p, lg, w))
    quit, tap = limpiar(Lz)
    if quit and os.environ.get('FONDO_DEPURAR') == '1':
        print('  %s %.0f: %d motas quitadas' % (inst['tipo'], inst['tam'], quit))
    # hueco alrededor (por si una reliquia vecina se acercó de más)
    a = np.asarray(Lz.img.reduce(SOBRE)) > 127
    h = Image.fromarray((_dilatar(a, int(round(HUECO * PX))) * 255).astype(np.uint8))
    h = h.resize(Lz.img.size, Image.NEAREST)
    return Lz, h, medio


def componer(puestas):
    L = D.Lienzo(LADO, LADO, px_mm=PX, sobre=SOBRE)
    choques = 0
    lim = MOD / 2 + 3.0
    for inst in puestas:
        x = round(inst['x'] * K) / K
        y = round(inst['y'] * K) / K
        Lz, h, medio = dibujar_reliquia(inst)
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                cx, cy = x + i * MOD, y + j * MOD
                if cx + medio < -lim or cx - medio > lim or cy + medio < -lim or cy - medio > lim:
                    continue
                caja = (int(round((cx - medio + LADO / 2) * K)), int(round((cy - medio + LADO / 2) * K)))
                debajo = L.img.crop(caja + (caja[0] + h.size[0], caja[1] + h.size[1]))
                if np.asarray(debajo, np.uint16)[np.asarray(h) > 0].max(initial=0) > 0:
                    choques += 1
                L.img.paste(0, caja, mask=h)
                L.img.paste(255, caja, mask=Lz.img)
    return L, choques


def vista_rapida(L, ruta, veces=2, fondo=(155, 155, 155)):
    """PNG rápido del módulo repetido veces × veces, con el contorno oscuro simulado."""
    k = L.px_mm
    a = np.asarray(L.img.reduce(L.sobre)) > 127
    x0 = int(round(M * k)); n = int(round(MOD * k))
    a = a[x0:x0 + n, x0:x0 + n]
    a = np.tile(a, (veces, veces))
    r = int(round(comun.CONTORNO_MM * k))
    dil = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * r + 1))) > 127
    img = np.zeros(a.shape + (3,), np.uint8)
    img[:] = fondo
    img[dil] = (20, 11, 13)
    img[a] = (111, 21, 35)
    Image.fromarray(img).save(ruta)


def cobertura(L):
    k = L.px_mm
    a = np.asarray(L.img.reduce(L.sobre)) > 127
    x0 = int(round(M * k)); n = int(round(MOD * k))
    r = int(round(comun.CONTORNO_MM * k))
    a2 = a[x0 - r - 1:x0 + n + r + 1, x0 - r - 1:x0 + n + r + 1]
    dil = np.asarray(Image.fromarray((a2 * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * r + 1))) > 127
    return float(a[x0:x0 + n, x0:x0 + n].mean()), float(dil[r + 1:r + 1 + n, r + 1:r + 1 + n].mean())


# ================================================================ salida

def main():
    t0 = time.time()
    lista = instancias()
    lista.sort(key=lambda d: -tamano_visual(d['tipo'], d['tam']))
    puestas, ocupado, dist = repartir(lista)
    st = medir_reparto(ocupado, dist)
    print('reparto: %d reliquias (%d destellos) · cobertura en rejilla %.1f %% · local %.1f-%.1f %% · hueco máx %.1f mm · %.1f s'
          % (len(puestas), sum(p['tipo'] == 'destello' for p in puestas), st['cobertura'] * 100,
             st['local_min'] * 100, st['local_max'] * 100, st['hueco_max'], time.time() - t0))
    L, choques = componer(puestas)
    cv, cc = cobertura(L)
    print('dibujo: tinta vino %.1f %% · con contorno %.1f %% · choques %d · %.1f s' % (cv * 100, cc * 100, choques,
                                                                                       time.time() - t0))
    if TMP:
        vista_rapida(L, os.path.join(TMP, 'rapida-3x3.png'), veces=3)
    if RAPIDO:
        return
    titulo = 'Reliq · fondo de reliquias (módulo repetible) · 20 × 20 cm'
    r = D.exportar(L, comun.ARCHIVOS, 'fondo-reliquias', titulo=titulo, contorno_mm=comun.CONTORNO_MM,
                   color=comun.VINO, color_contorno=comun.CONTORNO, recorte=(M, M, MOD, MOD),
                   nota='Módulo de 200 × 200 mm que repite sin costuras en x y en y.')
    print('fondo-reliquias: %.0f x %.0f mm, %d curvas, %d contornos · %.1f s'
          % (r['ancho_mm'], r['alto_mm'], r['nodos'], r['contornos'], time.time() - t0))
    hoja = D.hoja_repetida(r['svg'], 3, 4, os.path.join(comun.ARCHIVOS, 'fondo-reliquias-hoja.svg'),
                           'Reliq · fondo de reliquias · hoja de 3 × 4 módulos · 60 × 80 cm')
    D.pdf_y_vistas([r['svg']], comun.VISTAS, fondos=comun.FONDOS, ancho_px=1000)
    D.pdf_y_vistas([hoja], comun.VISTAS, fondos=comun.FONDOS, ancho_px=900)
    m = Image.open(r['png'])
    w, h = m.size
    hoja_png = Image.new('RGBA', (w * 3, h * 4), (0, 0, 0, 0))
    for j in range(4):
        for i in range(3):
            hoja_png.paste(m, (i * w, j * h))
    hoja_png.save(os.path.join(comun.ARCHIVOS, 'fondo-reliquias-hoja-300dpi.png'), dpi=(D.DPI, D.DPI))
    print('fondo-reliquias-hoja: 600 x 800 mm · %.1f s' % (time.time() - t0))


if __name__ == '__main__':
    main()
