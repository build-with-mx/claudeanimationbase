"""Convierte una máscara (imagen en grises) en curvas vectoriales limpias.

Pasos: marching squares sobre la imagen suavizada (contorno con precisión de fracción de píxel),
detección de esquinas (puntas de espinas, filos) y ajuste de curvas Bézier cúbicas
(algoritmo de Philip J. Schneider, «An Algorithm for Automatically Fitting Digitized Curves»,
Graphics Gems, 1990). Solo usa numpy.

El resultado es una lista de contornos cerrados; cada contorno es una lista de segmentos
Bézier (p0, p1, p2, p3) en píxeles. `a_svg` los escribe como un trazado compuesto
(fill-rule evenodd: los huecos quedan huecos de verdad, no blancos).
"""
import numpy as np


# ---------------------------------------------------------------- contornos

def contornos(a, iso=0.5, area_min=4.0):
    """Contornos cerrados de la imagen `a` (valores 0..1) en el nivel `iso`.

    Devuelve una lista de arreglos (N, 2) con coordenadas (x, y) en píxeles.
    Descarta manchas de menos de `area_min` píxeles cuadrados."""
    a = np.pad(np.asarray(a, dtype=np.float32), 1)  # borde vacío: todo contorno se cierra
    h, w = a.shape
    tl, tr = a[:-1, :-1], a[:-1, 1:]
    bl, br = a[1:, :-1], a[1:, 1:]
    caso = ((tl > iso).astype(np.uint8) << 3 | (tr > iso).astype(np.uint8) << 2
            | (br > iso).astype(np.uint8) << 1 | (bl > iso).astype(np.uint8))
    ii, jj = np.nonzero((caso != 0) & (caso != 15))
    c = caso[ii, jj]
    nh = h * w  # las aristas verticales van después de las horizontales

    def arista(nombre, i, j):
        if nombre == 'T':
            return i * w + j
        if nombre == 'B':
            return (i + 1) * w + j
        if nombre == 'L':
            return nh + i * w + j
        return nh + i * w + j + 1  # 'R'

    tabla = {1: [('L', 'B')], 2: [('B', 'R')], 3: [('L', 'R')], 4: [('T', 'R')],
             6: [('T', 'B')], 7: [('T', 'L')], 8: [('T', 'L')], 9: [('T', 'B')],
             11: [('T', 'R')], 12: [('L', 'R')], 13: [('R', 'B')], 14: [('L', 'B')]}
    seg_a, seg_b = [], []
    for k, pares in tabla.items():
        m = c == k
        if not m.any():
            continue
        for e1, e2 in pares:
            seg_a.append(arista(e1, ii[m], jj[m]))
            seg_b.append(arista(e2, ii[m], jj[m]))
    # sillas (5 y 10): se decide con el promedio del centro de la celda
    for k in (5, 10):
        m = c == k
        if not m.any():
            continue
        i, j = ii[m], jj[m]
        centro = (a[i, j] + a[i, j + 1] + a[i + 1, j] + a[i + 1, j + 1]) / 4 > iso
        if k == 5:   # tr y bl dentro
            sep = [(('T', 'L'), ('R', 'B')), (('T', 'R'), ('L', 'B'))]
        else:        # tl y br dentro
            sep = [(('T', 'R'), ('L', 'B')), (('T', 'L'), ('R', 'B'))]
        for cond, pares in ((centro, sep[0]), (~centro, sep[1])):
            if not cond.any():
                continue
            for e1, e2 in pares:
                seg_a.append(arista(e1, i[cond], j[cond]))
                seg_b.append(arista(e2, i[cond], j[cond]))
    if not seg_a:
        return []
    sa = np.concatenate(seg_a)
    sb = np.concatenate(seg_b)
    n = len(sa)

    # posición de cada arista cruzada (interpolación lineal)
    def punto(e):
        e = np.asarray(e)
        hor = e < nh
        x = np.empty(len(e), np.float64)
        y = np.empty(len(e), np.float64)
        eh = e[hor]
        i, j = eh // w, eh % w
        v0, v1 = a[i, j], a[i, j + 1]
        t = (iso - v0) / np.where(v1 - v0 == 0, 1e-9, v1 - v0)
        x[hor], y[hor] = j + t, i
        ev = e[~hor] - nh
        i, j = ev // w, ev % w
        v0, v1 = a[i, j], a[i + 1, j]
        t = (iso - v0) / np.where(v1 - v0 == 0, 1e-9, v1 - v0)
        x[~hor], y[~hor] = j, i + t
        return np.stack([x - 1, y - 1], 1)  # quita el borde agregado

    # cada arista la comparten exactamente dos segmentos: se enlazan
    extremos = np.concatenate([sa, sb])
    seg_de = np.concatenate([np.arange(n), np.arange(n)])
    orden = np.argsort(extremos, kind='stable')
    ext_ord = extremos[orden]
    pareja = np.empty(2 * n, np.int64)
    # en ext_ord cada valor aparece dos veces seguidas
    pareja[orden[0::2]] = seg_de[orden[1::2]]
    pareja[orden[1::2]] = seg_de[orden[0::2]]
    vec_a = pareja[:n]      # segmento vecino por el extremo a
    vec_b = pareja[n:]      # segmento vecino por el extremo b
    assert (ext_ord[0::2] == ext_ord[1::2]).all(), 'contorno abierto'

    visto = np.zeros(n, bool)
    sa_l, sb_l, va_l, vb_l = sa.tolist(), sb.tolist(), vec_a.tolist(), vec_b.tolist()
    salida = []
    for s0 in range(n):
        if visto[s0]:
            continue
        aristas = [sa_l[s0]]
        s, fin = s0, sb_l[s0]
        visto[s0] = True
        while True:
            aristas.append(fin)
            # siguiente segmento: el que comparte la arista `fin`
            sig = va_l[s] if sa_l[s] == fin else vb_l[s]
            if sig == s0 or visto[sig]:
                break
            visto[sig] = True
            fin = sb_l[sig] if sa_l[sig] == fin else sa_l[sig]
            s = sig
        pts = punto(aristas[:-1])
        if len(pts) >= 3 and abs(area(pts)) >= area_min:
            salida.append(pts)
    return salida


def area(p):
    x, y = p[:, 0], p[:, 1]
    return 0.5 * (np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1)))


# ---------------------------------------------------------------- esquinas

def esquinas(p, k=3, angulo_max=150.0):
    """Índices de las esquinas de un contorno cerrado: puntos donde el ángulo entre
    los vecinos a distancia k es menor que `angulo_max` grados (180 = recto)."""
    n = len(p)
    if n < 2 * k + 3:
        return []
    a = np.roll(p, k, 0) - p
    b = np.roll(p, -k, 0) - p
    cos = (a * b).sum(1) / (np.linalg.norm(a, axis=1) * np.linalg.norm(b, axis=1) + 1e-12)
    ang = np.degrees(np.arccos(np.clip(cos, -1, 1)))
    cand = ang < angulo_max
    res = []
    i = 0
    # supresión de no máximos: en cada tramo de candidatos queda el más agudo
    idx = np.nonzero(cand)[0]
    if len(idx) == 0:
        return []
    grupos = np.split(idx, np.nonzero(np.diff(idx) > 1)[0] + 1)
    if len(grupos) > 1 and grupos[0][0] == 0 and grupos[-1][-1] == n - 1:
        grupos[0] = np.concatenate([grupos[-1], grupos[0]])
        grupos.pop()
    for g in grupos:
        res.append(int(g[np.argmin(ang[g])]))
    return sorted(set(res))


# ---------------------------------------------------------------- ajuste Bézier (Schneider)

def _bez(c, t):
    t = t[:, None]
    mt = 1 - t
    return mt ** 3 * c[0] + 3 * mt ** 2 * t * c[1] + 3 * mt * t ** 2 * c[2] + t ** 3 * c[3]


def _bez_d(c, t):
    t = t[:, None]
    mt = 1 - t
    return 3 * mt ** 2 * (c[1] - c[0]) + 6 * mt * t * (c[2] - c[1]) + 3 * t ** 2 * (c[3] - c[2])


def _bez_dd(c, t):
    t = t[:, None]
    return 6 * (1 - t) * (c[2] - 2 * c[1] + c[0]) + 6 * t * (c[3] - 2 * c[2] + c[1])


def _unit(v):
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v


def _param_cuerda(p):
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    return d / d[-1] if d[-1] > 0 else np.linspace(0, 1, len(p))


def _generar(p, u, t1, t2):
    p0, p3 = p[0], p[-1]
    a1 = t1[None, :] * (3 * (1 - u) ** 2 * u)[:, None]
    a2 = t2[None, :] * (3 * (1 - u) * u ** 2)[:, None]
    c00 = (a1 * a1).sum(); c01 = (a1 * a2).sum(); c11 = (a2 * a2).sum()
    b0 = (1 - u) ** 3 + 3 * (1 - u) ** 2 * u
    b1 = 3 * (1 - u) * u ** 2 + u ** 3
    tmp = p - (b0[:, None] * p0 + b1[:, None] * p3)
    x0 = (a1 * tmp).sum(); x1 = (a2 * tmp).sum()
    det = c00 * c11 - c01 * c01
    seg = np.linalg.norm(p3 - p0)
    if abs(det) > 1e-12:
        al1 = (x0 * c11 - x1 * c01) / det
        al2 = (c00 * x1 - c01 * x0) / det
    else:
        al1 = al2 = seg / 3
    eps = 1e-6 * seg
    if al1 < eps or al2 < eps:
        al1 = al2 = seg / 3
    return np.array([p0, p0 + t1 * al1, p3 + t2 * al2, p3])


def _reparam(c, p, u):
    q = _bez(c, u) - p
    d1 = _bez_d(c, u)
    d2 = _bez_dd(c, u)
    num = (q * d1).sum(1)
    den = (d1 * d1).sum(1) + (q * d2).sum(1)
    den = np.where(np.abs(den) < 1e-12, 1e-12, den)
    return np.clip(u - num / den, 0, 1)


def _error(c, p, u):
    d = np.linalg.norm(_bez(c, u) - p, axis=1)
    i = int(np.argmax(d))
    return d[i], i


def ajustar(p, t1, t2, err, prof=0):
    """Curvas Bézier que pasan por los puntos `p` (abiertos) con error máximo `err`."""
    if len(p) == 2 or prof > 30:
        d = np.linalg.norm(p[-1] - p[0]) / 3
        return [np.array([p[0], p[0] + t1 * d, p[-1] + t2 * d, p[-1]])]
    u = _param_cuerda(p)
    c = _generar(p, u, t1, t2)
    e, i = _error(c, p, u)
    if e < err:
        return [c]
    if e < err * 4:
        for _ in range(6):
            u = _reparam(c, p, u)
            c = _generar(p, u, t1, t2)
            e, i = _error(c, p, u)
            if e < err:
                return [c]
    i = min(max(i, 1), len(p) - 2)
    tc = _unit(p[i - 1] - p[i + 1])
    return (ajustar(p[:i + 1], t1, tc, err, prof + 1)
            + ajustar(p[i:], -tc, t2, err, prof + 1))


def remuestrear_cerrado(p, paso=0.6):
    """Contorno cerrado con puntos a distancia constante (en píxeles)."""
    q = np.vstack([p, p[:1]])
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    n = max(8, int(d[-1] / paso))
    s = np.linspace(0, d[-1], n, endpoint=False)
    return np.stack([np.interp(s, d, q[:, 0]), np.interp(s, d, q[:, 1])], 1)


def suavizar(p, fijos, ventana=2):
    """Promedio móvil circular (quita el escalón de los píxeles) salvo cerca de las esquinas."""
    n = len(p)
    pesos = np.array([1, 4, 6, 4, 1], float)[2 - ventana:3 + ventana]
    pesos /= pesos.sum()
    q = np.zeros_like(p)
    for i, w in enumerate(pesos):
        q += w * np.roll(p, i - ventana, 0)
    for c in fijos:
        idx = np.arange(c - 2, c + 3) % n
        q[idx] = p[idx]
    return q


def curvas(p, err=0.5, k=4, angulo_max=145.0, paso=0.6):
    """Contorno cerrado → lista de segmentos Bézier. Las esquinas quedan filosas."""
    p = remuestrear_cerrado(p, paso)
    n = len(p)
    cs = esquinas(p, k, angulo_max)
    p = suavizar(p, cs)
    lisa = not cs
    if lisa:
        # curva sin esquinas: se corta en dos puntos opuestos con tangente continua
        cs = [0, n // 2]
    segs = []
    for a_i, b_i in zip(cs, cs[1:] + [cs[0] + n]):
        idx = np.arange(a_i, b_i + 1) % n
        q = p[idx]
        if len(q) < 2:
            continue
        if lisa:
            t1 = _unit(p[(a_i + 1) % n] - p[(a_i - 1) % n])
            t2 = _unit(p[(b_i - 1) % n] - p[(b_i + 1) % n])
        else:
            m = min(2, len(q) - 1)
            t1 = _unit(q[m] - q[0])
            t2 = _unit(q[-1 - m] - q[-1])
        if np.linalg.norm(t1) < 1e-9 or np.linalg.norm(t2) < 1e-9:
            continue
        segs += ajustar(q, t1, t2, err)
    return segs


# ---------------------------------------------------------------- SVG

def trazado(segs_por_contorno, escala=1.0, dx=0.0, dy=0.0, dec=3):
    """Texto `d` de un trazado SVG (coordenadas = píxel * escala + desplazamiento)."""
    f = lambda v: ('%.*f' % (dec, v)).rstrip('0').rstrip('.')
    partes = []
    for segs in segs_por_contorno:
        if not segs:
            continue
        p0 = segs[0][0] * escala + (dx, dy)
        partes.append('M%s %s' % (f(p0[0]), f(p0[1])))
        for c in segs:
            q = c[1:] * escala + (dx, dy)
            partes.append('C%s %s %s %s %s %s' % tuple(f(v) for v in q.ravel()))
        partes.append('Z')
    return ''.join(partes)


def mascara_a_trazado(a, px_mm, err=0.5, area_min=4.0, dx=0.0, dy=0.0):
    """Máscara (0..1) con `px_mm` píxeles por milímetro → texto `d` en milímetros."""
    conts = contornos(a, 0.5, area_min)
    segs = [curvas(c, err) for c in conts]
    # el centro del píxel j está en (j + 0.5) / px_mm
    return trazado(segs, 1.0 / px_mm, dx + 0.5 / px_mm, dy + 0.5 / px_mm), conts
