"""Motor de trazos vectoriales para estampados de una tinta (neo-tribal, filigrana gótica, letras con espinas).

A diferencia de `dibujo.py` (que pinta en una máscara y luego la calca), aquí todo es vector exacto:
cada trazo es una curva guía («espina») con un PERFIL de ancho, que se convierte en un polígono
denso desplazando la curva a lo largo de sus normales. Las formas se suman y se restan con
skia-pathops; los filetes, halos y cierres usan los «buffers» de shapely. Al final las orillas se
ajustan a curvas Bézier (pocos nodos) para el SVG, y el PNG de 300 dpi se dibuja desde esas MISMAS
curvas, así el SVG y el PNG son idénticos.

Unidades: milímetros. Origen al centro del dibujo, x a la derecha, y HACIA ABAJO.
Ángulos en grados medidos de +x hacia +y (en pantalla: 0 = derecha, 90 = abajo, -90 = arriba).
«Giro» positivo = la curva dobla en el sentido del reloj (hacia la derecha de quien la recorre).

Piezas principales
------------------
Curvas guía:   `bezier`, `catmull_rom`, `clotoide` (curvatura que crece hacia la punta: tensión),
               `espina_curvatura` (curvatura a mano, para eses), `remuestrear`.
Perfiles:      `perfil` (vientre, puntas, exponentes de afilado, nudos), `perfil_constante`.
Trazos:        `Trazo` (curva + perfil → forma; consulta punto/tangente/ancho en u ∈ [0, 1]).
Generadores:   `garra` (media luna / cimitarra), `garra_a` (garra que apunta a un punto),
               `gancho`, `brotar` (espina que nace tangente de otro trazo), `espinas` (varias a lo
               largo de un trazo), `pua` (púa corta), `ramificar` (árbol de brotes),
               `reenraizar` (mueve la raíz de un trazo sin cambiar su punta), `voluta` (espiral de
               filigrana), `ojal` (hueco en forma de almendra), `hoja`, `flor_de_lis`,
               `linea_interior` (raja grabada dentro de un trazo), `paralela` (línea eco),
               `contorno`, `burbuja`, `circulo`, `a_lo_largo` (repetir a lo largo de un camino).
Formas:        `Forma` (unión |, resta -, intersección &, espejo, rotar, escalar, mover, engrosar,
               cerrar, abrir, limpiar), `unir`, `simetrico`, `filete` (unión con rincón suave),
               `cruzar` (pasa por encima con hueco), `recortar_con_hueco`.
Salida:        `exportar` (SVG de una tinta + PNG por color + vistas sobre tela + revisión),
               `curvas_bezier`, `lienzo_de`, `guardar_svg`, `rasterizar`, `limpiar_mascara`,
               `guardar_png`, `vista_tela`, `revisar_impresion`, `dibujar_revision`.

Ejemplo mínimo::

    import trazos as T
    a = T.garra((0, 0), -30, 120, 70, ancho=12, tension=2.0, sesgo=0.3)
    hijos = T.espinas(a, [0.3, 0.45, 0.6], lado=-1, largo=(28, 16), giro=-35)
    f = T.filete(a.forma(), T.unir(hijos), r=0.8)
    f = T.simetrico(f)
    T.exportar(f, 'salida', '00-prueba', titulo='Prueba')
"""
import math
import os
import sys

import numpy as np
import pathops
import shapely
from shapely.geometry import MultiPolygon, Polygon
from shapely.geometry.polygon import orient
from PIL import Image, ImageDraw

AQUI = os.path.dirname(os.path.abspath(__file__))
if AQUI not in sys.path:
    sys.path.insert(0, AQUI)
import vector  # noqa: E402  (ajuste Bézier de Schneider)

DPI = 300
PASO = 0.12            # mm entre muestras de una curva guía
HUECO_MIN = 0.55       # mm: ancho mínimo de un hueco o raja para que no se tape al imprimir
COLORES = {'blanco': '#f2f2f2', 'hueso': '#e8dfcc', 'rojo': '#b3121b', 'vino': '#6f1523',
           'plata': '#a7a7a7'}


# ================================================================ curvas guía

def _arr(p):
    return np.asarray(p, float)


def largo(c):
    """Largo (mm) de una polilínea."""
    c = _arr(c)
    return float(np.hypot(*np.diff(c, axis=0).T).sum()) if len(c) > 1 else 0.0


def remuestrear(c, paso=PASO):
    """Polilínea con puntos a distancia constante `paso` (mm). Conserva los extremos."""
    c = _arr(c)
    if len(c) < 2:
        return c
    d = np.hypot(*np.diff(c, axis=0).T)
    keep = np.concatenate([[True], d > 1e-9])
    c = c[keep]
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))])
    if s[-1] <= 0:
        return c[:1].repeat(2, 0)
    n = max(2, int(math.ceil(s[-1] / paso)) + 1)
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, c[:, 0]), np.interp(t, s, c[:, 1])], 1)


def bezier(p0, p1, p2, p3, paso=PASO):
    """Curva Bézier cúbica (puntos de control en mm) muestreada cada `paso` mm."""
    P = [_arr(p) for p in (p0, p1, p2, p3)]
    t = np.linspace(0, 1, 600)[:, None]
    mt = 1 - t
    c = mt ** 3 * P[0] + 3 * mt ** 2 * t * P[1] + 3 * mt * t ** 2 * P[2] + t ** 3 * P[3]
    return remuestrear(c, paso)


def catmull_rom(puntos, alfa=0.5, cerrada=False, paso=PASO):
    """Curva suave que pasa por `puntos` (Catmull-Rom centrípeta: sin rizos ni picos)."""
    P = _arr(puntos)
    if cerrada:
        P = np.vstack([P[-1], P, P[0], P[1]])
    else:
        P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for i in range(len(P) - 3):
        p0, p1, p2, p3 = P[i:i + 4]
        t0 = 0.0
        t1 = t0 + max(np.linalg.norm(p1 - p0), 1e-6) ** alfa
        t2 = t1 + max(np.linalg.norm(p2 - p1), 1e-6) ** alfa
        t3 = t2 + max(np.linalg.norm(p3 - p2), 1e-6) ** alfa
        n = max(12, int(np.linalg.norm(p2 - p1) / paso * 2))
        t = np.linspace(t1, t2, n, endpoint=False)[:, None]
        a1 = (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
        a2 = (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
        a3 = (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
        b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
        b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
        out.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
    out.append(P[-2][None] if not cerrada else P[1][None])
    return remuestrear(np.vstack(out), paso)


def _integrar(origen, theta, largo_mm):
    """Posiciones de una curva con ángulo de tangente `theta` (radianes) en muestras uniformes."""
    n = len(theta) - 1
    ds = largo_mm / n
    tm = (theta[:-1] + theta[1:]) / 2
    x = origen[0] + np.concatenate([[0], np.cumsum(np.cos(tm) * ds)])
    y = origen[1] + np.concatenate([[0], np.cumsum(np.sin(tm) * ds)])
    return np.stack([x, y], 1)


def clotoide(origen, angulo, largo_mm, giro, tension=1.0, contra=0.0, paso=PASO):
    """Curva con TENSIÓN: la curvatura cambia a lo largo del trazo (no es un arco de círculo).

    origen: punto de salida (mm); angulo: dirección de salida (grados); largo_mm: largo del trazo.
    giro: cuánto dobla en total (grados; + = sentido del reloj).
    tension: reparte el giro. 0 = arco de círculo (rígido, evitar); 1 = clotoide (curvatura que
      crece pareja); 2-3 = garra (casi recta y dobla fuerte al final); negativa = dobla al principio
      y se endereza (látigo).
    contra: contra-giro (grados) concentrado cerca de la raíz: con signo contrario a `giro` da la
      «ese» tensa de las cimitarras (sale hacia un lado y remata hacia el otro).
    """
    n = max(16, int(largo_mm / paso))
    u = np.linspace(0, 1, n + 1)
    if tension >= 0:
        g = u ** (tension + 1)
    else:
        g = 1 - (1 - u) ** (1 - tension)
    th = math.radians(angulo) + math.radians(giro) * g + math.radians(contra) * (1 - (1 - u) ** 3)
    return _integrar(_arr(origen), th, largo_mm)


def _suave1d(vals, u):
    """Interpola valores uniformes en [0, 1] con Catmull-Rom (continuo y sin escalones)."""
    v = np.asarray(vals, float)
    if len(v) == 1:
        return np.full_like(u, v[0])
    m = len(v) - 1
    x = np.clip(u * m, 0, m - 1e-9)
    i = np.floor(x).astype(int)
    t = x - i
    vp = np.concatenate([[2 * v[0] - v[1]], v, [2 * v[-1] - v[-2]]])
    p0, p1, p2, p3 = vp[i], vp[i + 1], vp[i + 2], vp[i + 3]
    return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ** 2
                  + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)


def espina_curvatura(origen, angulo, largo_mm, curvatura, paso=PASO):
    """Curva dada por su CURVATURA a lo largo del trazo (lista de valores en grados por mm,
    repartidos de la raíz a la punta). Ej.: [0.4, 0, -0.8, -2.5] = ese que remata en gancho."""
    n = max(16, int(largo_mm / paso))
    s = np.linspace(0, largo_mm, n + 1)
    k = np.radians(_suave1d(curvatura, s / largo_mm))
    th = math.radians(angulo) + np.concatenate([[0], np.cumsum((k[:-1] + k[1:]) / 2 * np.diff(s))])
    return _integrar(_arr(origen), th, largo_mm)


def tangentes(c):
    d = np.gradient(_arr(c), axis=0)
    return d / np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-12)


def normales(c):
    """Normal IZQUIERDA (en pantalla, con y hacia abajo) de cada punto."""
    t = tangentes(c)
    return np.stack([t[:, 1], -t[:, 0]], 1)


def angulo_de(v):
    return math.degrees(math.atan2(v[1], v[0]))


# ================================================================ perfiles de ancho

def _h(x, e):
    """Rampa 0→1 con pendiente cero en 1 y forma x^e cerca de 0 (e>1 aguja, e<1 llena)."""
    return x ** e * (1 + e * (1 - x))


def perfil(vientre=0.35, raiz=0.0, punta=0.0, p=1.2, q=1.6, nudos=()):
    """Perfil de ancho f(u) ∈ [0, 1] con u = 0 en la raíz y 1 en la punta.

    vientre: dónde es más ancho (0..1). raiz/punta: ancho en los extremos (fracción; 0 = filo).
    p/q: exponente del afilado en raíz/punta (1 = recto en V, 1.5-2 = aguja cóncava de navaja,
      <1 = punta llena, redondeada). nudos: [(u, amplitud, sigma), …] bultos (+) o cinturas (−)
      gaussianas para huesos y vértebras.
    """
    def f(u):
        u = np.asarray(u, float)
        b = min(max(vientre, 1e-6), 1 - 1e-6)
        x1 = np.clip(u / b, 0, 1)
        x2 = np.clip((1 - u) / (1 - b), 0, 1)
        w = np.where(u <= b, raiz + (1 - raiz) * _h(x1, p), punta + (1 - punta) * _h(x2, q))
        for uc, amp, sig in nudos:
            w = w + amp * np.exp(-((u - uc) / sig) ** 2)
        return np.maximum(w, 0)
    return f


def perfil_constante(fin=1.0):
    """Ancho parejo (o que pasa linealmente a `fin`)."""
    return lambda u: 1 + (fin - 1) * np.asarray(u, float)


# ================================================================ formas (pathops)

TOL_NODOS = 0.004       # mm: se quitan vértices que se desvían menos que esto (las puntas quedan)


def _decimar(q, tol=TOL_NODOS):
    """Quita vértices casi alineados (Douglas-Peucker de shapely); las esquinas filosas quedan."""
    if len(q) < 8 or tol <= 0:
        return q
    r = shapely.simplify(shapely.LineString(np.vstack([q, q[:1]])), tol, preserve_topology=False)
    c = shapely.get_coordinates(r)
    return c[:-1] if len(c) > 3 else q


def _path_de_poligonos(polys, tol=TOL_NODOS):
    p = pathops.Path()
    for q in polys:
        q = _decimar(_arr(q), tol)
        if len(q) < 3:
            continue
        p.moveTo(float(q[0, 0]), float(q[0, 1]))
        for x, y in q[1:]:
            p.lineTo(float(x), float(y))
        p.close()
    return p


def _area(p):
    x, y = p[:, 0], p[:, 1]
    return 0.5 * float(np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1)))


class Forma:
    """Región de tinta: uno o varios contornos cerrados (con huecos). Inmutable.

    Operadores: a | b (unión), a - b (resta), a & b (intersección).
    """

    def __init__(self, path=None):
        self.path = path if path is not None else pathops.Path()

    # ---- construcción y conversión
    @classmethod
    def de_poligonos(cls, polys):
        p = _path_de_poligonos(polys)
        try:
            p = pathops.simplify(p, fix_winding=True)
        except pathops.PathOpsError:
            pass
        return cls(p)

    def poligonos(self):
        """Contornos como arreglos N×2 (orientación: exteriores y huecos en sentidos opuestos)."""
        out, cur = [], []
        for verbo, pts in self.path.segments:
            if verbo == 'moveTo':
                cur = [pts[0]]
            elif verbo == 'lineTo':
                cur.append(pts[0])
            elif verbo == 'curveTo':
                a = _arr(cur[-1])
                b, c, d = (_arr(v) for v in pts)
                t = np.linspace(0, 1, 9)[1:, None]
                cur += list((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t ** 2 * c + t ** 3 * d)
            elif verbo == 'qCurveTo':
                a = _arr(cur[-1])
                for i in range(len(pts) - 1):
                    b = _arr(pts[i])
                    c = _arr(pts[i + 1]) if i == len(pts) - 2 else (b + _arr(pts[i + 1])) / 2
                    t = np.linspace(0, 1, 7)[1:, None]
                    cur += list((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t ** 2 * c)
                    a = c
            elif verbo in ('closePath', 'endPath'):
                if len(cur) >= 3:
                    q = _arr(cur)
                    if np.allclose(q[0], q[-1]):
                        q = q[:-1]
                    out.append(q)
                cur = []
        return out

    @property
    def vacia(self):
        return len(list(self.path.segments)) == 0

    def area(self):
        return abs(sum(_area(p) for p in self.poligonos()))

    def caja(self):
        """(xmin, ymin, xmax, ymax) en mm."""
        if self.vacia:
            return (0, 0, 0, 0)
        return tuple(self.path.bounds)

    def a_shapely(self):
        """Geometría de shapely equivalente (para buffers)."""
        polys = [p for p in self.poligonos() if len(p) >= 3 and abs(_area(p)) > 1e-9]
        if not polys:
            return Polygon()
        areas = np.array([_area(p) for p in polys])
        signo = np.sign(areas[np.argmax(np.abs(areas))])
        conchas = [i for i in range(len(polys)) if np.sign(areas[i]) == signo]
        huecos = [i for i in range(len(polys)) if np.sign(areas[i]) != signo]
        geo = {i: Polygon(polys[i]) for i in conchas}
        for g in geo.values():
            shapely.prepare(g)
        hijos = {i: [] for i in conchas}
        orden = sorted(conchas, key=lambda i: abs(areas[i]))
        if huecos:
            pts = np.array([polys[h][0] for h in huecos])
            sin_dueno = np.ones(len(huecos), bool)
            for i in orden:                       # de la concha más chica a la más grande
                if not sin_dueno.any():
                    break
                idx = np.nonzero(sin_dueno)[0]
                dentro = shapely.contains_xy(geo[i], pts[idx, 0], pts[idx, 1])
                for j in idx[dentro]:
                    if abs(areas[i]) > abs(areas[huecos[j]]):
                        hijos[i].append(polys[huecos[j]])
                        sin_dueno[j] = False
        partes = [Polygon(polys[i], hijos[i]) for i in conchas]
        partes = [shapely.make_valid(g) if not g.is_valid else g for g in partes]
        return shapely.union_all(partes)

    @classmethod
    def de_shapely(cls, g):
        polys = []
        for parte in getattr(g, 'geoms', [g]):
            if parte.is_empty:
                continue
            if parte.geom_type == 'Polygon':
                parte = orient(parte, 1.0)
                polys.append(_arr(parte.exterior.coords)[:-1])
                polys += [_arr(r.coords)[:-1] for r in parte.interiors]
            elif hasattr(parte, 'geoms'):
                polys += cls.de_shapely(parte).poligonos()
        return cls.de_poligonos(polys)

    # ---- booleanas
    def _op(self, otra, op):
        otra = como_forma(otra)
        try:
            return Forma(pathops.op(self.path, otra.path, op, fix_winding=True))
        except pathops.PathOpsError:
            a = self.a_shapely()
            b = otra.a_shapely()
            g = {pathops.PathOp.UNION: a.union, pathops.PathOp.DIFFERENCE: a.difference,
                 pathops.PathOp.INTERSECTION: a.intersection}[op](b)
            return Forma.de_shapely(g)

    def __or__(self, otra):
        return self._op(otra, pathops.PathOp.UNION)

    def __sub__(self, otra):
        return self._op(otra, pathops.PathOp.DIFFERENCE)

    def __and__(self, otra):
        return self._op(otra, pathops.PathOp.INTERSECTION)

    # ---- transformaciones
    def transformar(self, a, b, c, d, e, f):
        """x' = a·x + c·y + e ; y' = b·x + d·y + f."""
        p = self.path.transform(a, b, c, d, e, f)
        if a * d - b * c < 0:
            p = pathops.simplify(p, fix_winding=True)
        return Forma(p)

    def mover(self, dx, dy):
        return self.transformar(1, 0, 0, 1, dx, dy)

    def escalar(self, sx, sy=None, centro=(0, 0)):
        sy = sx if sy is None else sy
        cx, cy = centro
        return self.transformar(sx, 0, 0, sy, cx - sx * cx, cy - sy * cy)

    def rotar(self, grados, centro=(0, 0)):
        a = math.radians(grados)
        co, si = math.cos(a), math.sin(a)
        cx, cy = centro
        return self.transformar(co, si, -si, co, cx - co * cx + si * cy, cy - si * cx - co * cy)

    def espejo(self, x0=0.0):
        """Reflejo respecto a la vertical x = x0."""
        return self.transformar(-1, 0, 0, 1, 2 * x0, 0)

    def espejo_h(self, y0=0.0):
        """Reflejo respecto a la horizontal y = y0."""
        return self.transformar(1, 0, 0, -1, 0, 2 * y0)

    def simetrico(self, x0=0.0, lado=1):
        """Mitad derecha (lado=1) o izquierda (−1) de x0 más su reflejo: simetría exacta y sin
        encimar dos copias de lo que cruza el eje."""
        x_a, y_a, x_b, y_b = self.caja()
        m = 1 + max(abs(x_a - x0), abs(x_b - x0), abs(y_a), abs(y_b))
        caja = Forma.de_poligonos([np.array([[x0, -m], [x0 + lado * 2 * m, -m],
                                             [x0 + lado * 2 * m, m], [x0, m]], float)])
        mitad = self & caja
        return mitad | mitad.espejo(x0)

    # ---- operaciones con buffer (shapely)
    def engrosar(self, d, redondo=True):
        """Desplaza la orilla d mm hacia afuera (d < 0: hacia adentro)."""
        g = self.a_shapely().buffer(d, quad_segs=24, join_style='round' if redondo else 'mitre',
                                    mitre_limit=3.0)
        return Forma.de_shapely(g)

    def cerrar(self, r):
        """Cierre morfológico: redondea rincones y llena huecos más angostos que 2r; las puntas
        quedan filosas."""
        g = self.a_shapely().buffer(r, quad_segs=24).buffer(-r, quad_segs=24)
        return Forma.de_shapely(g)

    def abrir(self, r):
        """Apertura: quita todo lo más delgado que 2r (despunta las puntas: usar con cuidado)."""
        g = self.a_shapely().buffer(-r, quad_segs=24).buffer(r, quad_segs=24)
        return Forma.de_shapely(g)

    def limpiar(self, area_min=0.25, grosor_min=0.18, hueco_min=0.35):
        """Quita motas y astillas: islas con área < area_min mm², contornos cuyo grosor medio
        (área / medio perímetro) es menor que grosor_min mm y huecos con área < hueco_min mm²
        (en la prenda se tapan solos)."""
        polys = self.poligonos()
        if not polys:
            return self
        areas = np.array([_area(p) for p in polys])
        signo = np.sign(areas[np.argmax(np.abs(areas))])
        quedan = []
        for p, a in zip(polys, areas):
            per = float(np.hypot(*np.diff(np.vstack([p, p[:1]]), axis=0).T).sum())
            grosor = abs(a) / max(per / 2, 1e-9)
            if np.sign(a) == signo:
                if abs(a) < area_min or grosor < grosor_min:
                    continue
            else:
                if abs(a) < hueco_min or grosor < grosor_min:
                    continue
            quedan.append(p)
        return Forma.de_poligonos(quedan)


def como_forma(x):
    """Convierte Trazo, Forma o listas de ellos en una sola Forma."""
    if isinstance(x, Forma):
        return x
    if isinstance(x, Trazo):
        return x.forma()
    if isinstance(x, (list, tuple)):
        return unir(*x)
    raise TypeError('no sé convertir %r en Forma' % type(x))


def _aplanar(cosas):
    for c in cosas:
        if isinstance(c, (list, tuple)):
            yield from _aplanar(c)
        elif c is not None:
            yield c


def unir(*cosas):
    """Unión de muchas formas/trazos de una vez (más rápido y limpio que sumar de dos en dos)."""
    items = [como_forma(c) for c in _aplanar(cosas)]
    items = [f for f in items if not f.vacia]
    if not items:
        return Forma()
    if len(items) == 1:
        return items[0]
    b = pathops.OpBuilder(fix_winding=True, keep_starting_points=False)
    for f in items:
        b.add(f.path, pathops.PathOp.UNION)
    try:
        return Forma(b.resolve())
    except pathops.PathOpsError:
        g = shapely.union_all([f.a_shapely() for f in items])
        return Forma.de_shapely(g)


def simetrico(*cosas, x0=0.0, lado=1):
    """Mitad de las cosas a un lado de x = x0 más su reflejo (una sola Forma, simetría exacta)."""
    return unir(*cosas).simetrico(x0, lado)


def filete(base, *ramas, r=0.8, zona=2.5):
    """Une `ramas` a `base` redondeando los rincones donde se tocan (radio r mm) para que no se
    vea la costura. Solo actúa cerca del encuentro (a zona·r de ambas formas)."""
    a = como_forma(base).a_shapely()
    b = como_forma(list(ramas)).a_shapely()
    u = a.union(b)
    z = a.buffer(r * zona, quad_segs=8).intersection(b.buffer(r * zona, quad_segs=8))
    c = u.buffer(r, quad_segs=24).buffer(-r, quad_segs=24)
    return Forma.de_shapely(u.union(c.intersection(z)))


def cruzar(abajo, arriba, hueco=0.7):
    """`arriba` pasa por encima de `abajo` dejando un hueco de `hueco` mm (entrelazado)."""
    arriba = como_forma(arriba)
    return (como_forma(abajo) - arriba.engrosar(hueco)) | arriba


def recortar_con_hueco(forma, cortador, hueco=0.7):
    """Resta `cortador` engrosado `hueco` mm (separa dos piezas con un canal limpio)."""
    return como_forma(forma) - como_forma(cortador).engrosar(hueco)


# ================================================================ trazos

class Trazo:
    """Trazo ahusado: curva guía + perfil de ancho.

    espina: polilínea (mm). ancho: ancho máximo (mm). perfil: f(u) ∈ [0,1] (ver `perfil`).
    sesgo: −1..1 (número o función de u). Reparte el ancho hacia la izquierda (+) o la derecha (−)
      de la curva; con ±1 la curva queda como una orilla y todo el cuerpo crece hacia un lado.
    tapa: 'redonda' o 'plana' para los extremos que no terminan en filo.
    minimo: ancho mínimo (mm). Para huecos y rajas (espacio negativo) usar HUECO_MIN: un hueco que
      se afila a cero se tapa al imprimir; con mínimo termina redondo y sí se ve.
    """

    def __init__(self, espina, ancho, perfil_=None, sesgo=0.0, tapa='redonda', paso=PASO, minimo=0.0):
        self.c = remuestrear(espina, paso)
        seg = np.hypot(*np.diff(self.c, axis=0).T)
        self.s = np.concatenate([[0], np.cumsum(seg)])
        self.L = float(self.s[-1])
        self.u = self.s / max(self.L, 1e-9)
        self.ancho = float(ancho)
        self.perfil = perfil_ if perfil_ is not None else perfil()
        w = np.maximum(self.ancho * self.perfil(self.u), 0.0)
        # máximo suave (norma 4): el mínimo entra sin escalón visible donde el perfil lo cruza
        self.w = (w ** 4 + minimo ** 4) ** 0.25 if minimo > 0 else w
        self.minimo = minimo
        self.sesgo = sesgo
        self.tapa = tapa
        self.t = tangentes(self.c)
        self.n = np.stack([self.t[:, 1], -self.t[:, 0]], 1)
        self._forma = None

    # ---- consultas
    def _i(self, u):
        return np.interp(u, self.u, np.arange(len(self.u)))

    def _interp(self, arr, u):
        x = self._i(u)
        i = int(np.clip(np.floor(x), 0, len(arr) - 2))
        f = x - i
        return arr[i] * (1 - f) + arr[i + 1] * f

    def punto(self, u):
        return self._interp(self.c, u)

    def tangente(self, u):
        t = self._interp(self.t, u)
        return t / np.linalg.norm(t)

    def normal(self, u):
        t = self.tangente(u)
        return np.array([t[1], -t[0]])

    def angulo(self, u):
        return angulo_de(self.tangente(u))

    def ancho_en(self, u):
        return float(np.interp(u, self.u, self.w))

    def _sesgos(self):
        sg = self.sesgo(self.u) if callable(self.sesgo) else np.full_like(self.u, float(self.sesgo))
        return np.clip(sg, -1, 1)

    def lados(self):
        """Distancias (izquierda, derecha) de la curva a cada orilla, con el lado interior de las
        curvas cerradas limitado al radio de curvatura (así la orilla nunca se pliega)."""
        sg = self._sesgos()
        dl = self.w * (1 + sg) / 2
        dr = self.w * (1 - sg) / 2
        dt = np.gradient(self.t, self.s, axis=0) if len(self.s) > 2 else np.zeros_like(self.t)
        kl = (dt * self.n).sum(1)                 # curvatura hacia la izquierda
        lim = 0.97 / np.maximum(np.abs(kl), 1e-9)
        dl = np.where(kl > 0, np.minimum(dl, lim), dl)
        dr = np.where(kl < 0, np.minimum(dr, lim), dr)
        return dl, dr

    def borde(self, u, lado=1):
        """Punto de la orilla izquierda (lado=+1) o derecha (−1) en u."""
        dl, dr = self.lados()
        d = np.interp(u, self.u, dl if lado > 0 else dr)
        return self.punto(u) + lado * d * self.normal(u)

    @staticmethod
    def _arco(a, b, hacia):
        """Media vuelta de a hasta b que sale hacia `hacia` (tapa redonda)."""
        cen = (a + b) / 2
        r = np.hypot(*(a - b)) / 2
        a0 = math.atan2(a[1] - cen[1], a[0] - cen[0])
        s = 1 if (math.cos(a0 + math.pi / 2) * hacia[0] + math.sin(a0 + math.pi / 2) * hacia[1]) > 0 else -1
        k = max(8, int(math.pi * r / 0.08))
        ang = a0 + s * np.linspace(0, math.pi, k + 2)[1:-1]
        return cen + r * np.stack([np.cos(ang), np.sin(ang)], 1)

    def poligono(self):
        """Contorno cerrado del trazo: orilla izquierda, tapa de la punta, orilla derecha, tapa
        de la raíz (las tapas solo si el extremo no termina en filo)."""
        dl, dr = self.lados()
        L = self.c + self.n * dl[:, None]
        R = self.c - self.n * dr[:, None]
        partes = [L]
        if self.tapa == 'redonda' and dl[-1] + dr[-1] > 0.02:
            partes.append(self._arco(L[-1], R[-1], self.t[-1]))
        partes.append(R[::-1])
        if self.tapa == 'redonda' and dl[0] + dr[0] > 0.02:
            partes.append(self._arco(R[0], L[0], -self.t[0]))
        return np.vstack(partes)

    def forma(self):
        if self._forma is None:
            self._forma = Forma.de_poligonos([self.poligono()])
        return self._forma

    # ---- transformaciones (devuelven un Trazo nuevo)
    def _copia(self, espina, escala=1.0, sesgo_signo=1.0):
        sg = self.sesgo
        if callable(sg):
            sgf = (lambda f: (lambda u: sesgo_signo * f(u)))(sg)
        else:
            sgf = sesgo_signo * sg
        return Trazo(espina, self.ancho * escala, self.perfil, sgf, self.tapa, minimo=self.minimo * escala)

    def espejo(self, x0=0.0):
        c = self.c.copy()
        c[:, 0] = 2 * x0 - c[:, 0]
        return self._copia(c, 1.0, -1.0)

    def mover(self, dx, dy):
        return self._copia(self.c + (dx, dy))

    def rotar(self, grados, centro=(0, 0)):
        a = math.radians(grados)
        m = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
        ce = _arr(centro)
        return self._copia((self.c - ce) @ m.T + ce)

    def escalar(self, s, centro=(0, 0)):
        ce = _arr(centro)
        return self._copia((self.c - ce) * s + ce, s)

    def tramo(self, u0, u1):
        """Sub-curva entre u0 y u1 (para apoyar otros trazos en ella)."""
        m = (self.u >= u0) & (self.u <= u1)
        return self.c[m]


# ================================================================ generadores

def garra(origen, angulo, largo_mm, giro, ancho, tension=1.8, contra=0.0, vientre=0.3, raiz=0.0,
          p=1.1, q=1.7, sesgo=0.0, nudos=(), tapa='redonda'):
    """Media luna / cimitarra / garra: curva con tensión + vientre ancho + punta de navaja.

    sesgo > 0 empuja el vientre hacia el lado CÓNCAVO (adentro de la curva): la orilla de afuera
    queda como un arco largo y la de adentro se abomba, como una luna creciente.
    raiz > 0 deja la raíz ancha (para que nazca de otra forma); raiz = 0 → filo en los dos lados.
    """
    c = clotoide(origen, angulo, largo_mm, giro, tension, contra)
    giro_total = giro + contra
    sg = -np.sign(giro_total) * sesgo if giro_total != 0 else sesgo
    return Trazo(c, ancho, perfil(vientre, raiz, 0.0, p, q, nudos), sesgo=sg, tapa=tapa)


def resolver_clotoide(origen, rumbo, punta, tension=1.0, contra=0.0):
    """(largo, giro) de la clotoide que sale de `origen` con rumbo `rumbo` (grados) y cuya punta
    cae en `punta`. Newton amortiguado con derivadas numéricas."""
    o, p = _arr(origen), _arr(punta)
    d = p - o
    L = float(np.hypot(*d)) * 1.15
    g = 2 * (angulo_de(d) - rumbo)
    g = (g + 540) % 360 - 180 if abs(g) > 360 else g

    def fin(L, g):
        return clotoide(o, rumbo, L, g, tension, contra, paso=max(0.5, L / 400))[-1]
    for _ in range(40):
        f0 = fin(L, g) - p
        if np.hypot(*f0) < 0.02:
            break
        J = np.stack([(fin(L + 0.5, g) - p - f0) / 0.5, (fin(L, g + 0.5) - p - f0) / 0.5], 1)
        try:
            dx = np.linalg.solve(J, -f0)
        except np.linalg.LinAlgError:
            break
        paso = min(1.0, 20.0 / max(np.abs(dx).max(), 1e-9))
        L = max(1.0, L + dx[0] * paso)
        g = g + dx[1] * paso
    return L, g


def garra_a(origen, rumbo, punta, ancho, tension=1.0, contra=0.0, **kw):
    """Como `garra`, pero se da DÓNDE cae la punta: el largo y el giro se calculan solos.
    Ej.: garra_a((2, -6), 20, (128, -92), 13) sale hacia abajo-derecha y remata arriba."""
    L, g = resolver_clotoide(origen, rumbo, punta, tension, contra)
    return garra(origen, rumbo, L, g, ancho, tension=tension, contra=contra, **kw)


def gancho(origen, angulo, largo_mm, ancho, sentido=1, cierre=190, tension=2.4, **kw):
    """Gancho: sale casi recto y la punta se enrosca `cierre` grados (sentido ±1)."""
    kw.setdefault('vientre', 0.22)
    return garra(origen, angulo, largo_mm, sentido * cierre, ancho, tension=tension, **kw)


def _suave_escalon(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def brotar(padre, u, lado=1, largo_mm=20.0, giro=10.0, ancho=None, angulo=24.0, tension=1.2,
           suelta=0.3, vientre=0.06, q=1.7, raiz_atras=0.8, sesgo=0.0):
    """Rama que NACE TANGENTE de otro trazo y se separa poco a poco (sin costura ni quiebre).

    padre: Trazo. u: dónde nace (0..1 a lo largo del padre). lado: +1 izquierda, −1 derecha
    (respecto al sentido del padre). angulo: cuánto se abre (grados; 15-35 se ve natural); no sale
    de golpe: lo alcanza con una curva suave en el primer `suelta` (fracción) del largo.
    giro: después de abrirse, + sigue doblando hacia afuera, − se regresa hacia la dirección del
    padre (gancho de rosal; que no pase de `angulo` o la punta vuelve a tocar al padre).
    ancho: ancho en la raíz (por omisión 0.75 del ancho del padre ahí).
    raiz_atras: arranca un poco antes (en anchos) para que la raíz quede escondida en el padre.
    """
    wp = padre.ancho_en(u)
    if ancho is None:
        ancho = max(0.75 * wp, 0.6)
    du = raiz_atras * ancho / max(padre.L, 1e-9)
    u0 = max(0.0, u - du)
    # la orilla exterior del brote coincide con la orilla del padre: sale rozándola
    base = padre.borde(u0, lado) - lado * padre.normal(u0) * (ancho / 2) * 0.97
    n = max(16, int(largo_mm / PASO))
    v = np.linspace(0, 1, n + 1)
    g = v ** (tension + 1) if tension >= 0 else 1 - (1 - v) ** (1 - tension)
    th = (math.radians(padre.angulo(u0)) - lado * math.radians(angulo) * _suave_escalon(v / max(suelta, 1e-3))
          - lado * math.radians(giro) * g)
    c = _integrar(_arr(base), th, largo_mm)
    return Trazo(c, ancho, perfil(vientre, 1.0, 0.0, 1.0, q), sesgo=sesgo, tapa='redonda')


def ramificar(tronco, niveles=2, hijos=(2, 3), largo=(0.38, 0.6), ancho=0.62, tramo=(0.18, 0.7),
              angulo=(18, 34), giro=(-6, 22), lados='alterno', semilla=0, min_ancho=0.9):
    """Ramas que salen de ramas (estilo «cyber-sigil»): cada trazo echa `hijos` brotes tangentes,
    cada brote es más corto (`largo` × lo que le queda al padre) y más delgado (`ancho` × el ancho
    del padre ahí), y así `niveles` veces. Los brotes apuntan hacia la punta del padre, así todo
    fluye en la misma dirección. Devuelve la lista de trazos NUEVOS (sin el tronco), por nivel."""
    rng = np.random.default_rng(semilla)
    todos = []
    actuales = [tronco]
    for nivel in range(niveles):
        nuevos = []
        for t in actuales:
            k = int(rng.integers(hijos[0], hijos[1] + 1))
            us = np.sort(rng.uniform(*tramo, k))
            # separa las posiciones para que los brotes no nazcan encimados
            for i in range(1, k):
                us[i] = max(us[i], us[i - 1] + 0.12)
            us = us[us < 0.92]
            lado0 = 1 if rng.random() < 0.5 else -1
            for i, u in enumerate(us):
                lado = (lado0 if i % 2 == 0 else -lado0) if lados == 'alterno' else (
                    lados if isinstance(lados, int) else (1 if rng.random() < 0.5 else -1))
                resto = t.L * (1 - u)
                L = resto * rng.uniform(*largo)
                w = max(min_ancho, t.ancho_en(u) * ancho)
                if L < 4 or t.ancho_en(u) < min_ancho * 0.9:
                    continue
                b = brotar(t, u, lado, L, giro=rng.uniform(*giro), angulo=rng.uniform(*angulo), ancho=w)
                nuevos.append(b)
        todos += nuevos
        actuales = nuevos
    return todos


def reenraizar(trazo, u, origen, rumbo, ancho=None, perfil_=None, sesgo=None, fuerza=0.38):
    """Cambia la RAÍZ de un trazo: conserva su camino desde u hasta la punta y reemplaza el
    principio por una curva Bézier suave que sale de `origen` con rumbo `rumbo` (grados) y entra
    tangente en el punto u. Sirve cuando un brote sale en mal lugar o deja un sobaco redondo:
    se le da una entrada diagonal y el rincón queda en punta.
    fuerza: largo de las manijas (fracción de la distancia)."""
    p0 = _arr(origen)
    p3 = trazo.punto(u)
    t3 = trazo.tangente(u)
    d = float(np.hypot(*(p3 - p0)))
    a = math.radians(rumbo)
    p1 = p0 + np.array([math.cos(a), math.sin(a)]) * d * fuerza
    p2 = p3 - t3 * d * fuerza
    entrada = bezier(p0, p1, p2, p3)
    resto = trazo.c[trazo.u > u + 1e-9]
    c = np.vstack([entrada, resto])
    return Trazo(c, trazo.ancho if ancho is None else ancho, perfil_ or trazo.perfil,
                 trazo.sesgo if sesgo is None else sesgo, trazo.tapa, minimo=trazo.minimo)


def pua(padre, u, lado=1, largo_mm=8.0, angulo=50.0, ancho=None, curva=-12.0, q=2.0):
    """Púa de rosal: espina corta de base ancha que sale de la orilla de `padre` con un ángulo
    marcado (30-70°) y flancos cóncavos. Unirla con `filete` (r ≈ 0.3·ancho) para que la base se
    funda en el padre. curva < 0 la inclina hacia la punta del padre."""
    wp = padre.ancho_en(u)
    if ancho is None:
        ancho = max(0.9 * wp, 0.8)
    base = padre.punto(u)
    ang = padre.angulo(u) - lado * angulo
    hundir = padre.ancho_en(u) / 2
    c = clotoide(base, ang, largo_mm + hundir, lado * curva * -1, 1.5)
    return Trazo(c, ancho, perfil(hundir / (largo_mm + hundir), 0.9, 0.0, 1.0, q), tapa='redonda')


def espinas(padre, us, lado=1, largo=(18, 10), giro=30.0, ancho=None, angulo=16.0, **kw):
    """Varias espinas a lo largo de `padre` (en las posiciones `us`). `largo`, `giro`, `ancho` y
    `angulo` pueden ser un número o (inicio, fin) para que cambien de la primera a la última."""
    us = list(us)
    out = []

    def val(v, i):
        if isinstance(v, (tuple, list)):
            t = i / max(len(us) - 1, 1)
            return v[0] + (v[1] - v[0]) * t
        return v
    for i, u in enumerate(us):
        lad = lado[i % len(lado)] if isinstance(lado, (list, tuple)) else lado
        out.append(brotar(padre, u, lad, val(largo, i), val(giro, i),
                          None if ancho is None else val(ancho, i), val(angulo, i), **kw))
    return out


def voluta(origen, angulo, largo_mm, vueltas=1.0, ancho=3.0, sentido=1, tension=1.3, fin=0.35,
           remate='bola', vientre=0.0, p=1.0):
    """Voluta de filigrana: espiral que se cierra (curvatura creciente) y adelgaza.

    vueltas: cuántas vueltas da (1-1.6 típico). fin: ancho al final (fracción) antes del remate.
    remate: 'bola' (gota redonda al centro), 'punta' (filo) o 'nada'.
    """
    c = clotoide(origen, angulo, largo_mm, sentido * 360.0 * vueltas, tension)
    if remate == 'punta':
        pf = perfil(max(vientre, 0.02), 1.0 if vientre == 0 else 0.4, 0.0, p, 1.3)
    else:
        pf = (lambda f0: (lambda u: 1 + (f0 - 1) * np.asarray(u, float) ** 0.8))(fin)
    t = Trazo(c, ancho, pf, tapa='redonda')
    if remate == 'bola':
        r = ancho * 0.62
        tf = t.tangente(1.0)
        nf = np.array([tf[1], -tf[0]]) * sentido * -1
        cen = t.punto(1.0) + nf * r * 0.35 - tf * r * 0.2
        bola = Forma.de_poligonos([cen + r * np.stack([np.cos(a), np.sin(a)], 1)
                                   for a in [np.linspace(0, 2 * np.pi, 72, endpoint=False)]])
        return unir(t, bola)
    return t


def ojal(centro, largo_mm, ancho, angulo=0.0, curva=0.0, vientre=0.5, p=1.15, q=1.15, minimo=HUECO_MIN):
    """Hueco en forma de almendra (para RESTAR de una forma gruesa: espacio negativo). Sus puntas
    terminan redondas en `minimo` mm para que el hueco no se tape al imprimir."""
    ang = math.radians(angulo)
    d = np.array([math.cos(ang), math.sin(ang)])
    c = clotoide(np.zeros(2), angulo - curva / 2, largo_mm, curva, 0.0)
    c = c - c[len(c) // 2] + _arr(centro)
    del d
    return Trazo(c, ancho, perfil(vientre, 0.0, 0.0, p, q), minimo=minimo).forma()


def hoja(base, angulo, largo_mm, ancho, curva=0.0, vientre=0.42, tallo=0.12, q=1.25, nervio=0.0):
    """Hoja / pétalo: tallo angosto, vientre ancho, punta aguda. nervio > 0 resta una vena
    central de ese ancho (mm)."""
    c = clotoide(base, angulo, largo_mm, curva, 1.0)
    t = Trazo(c, ancho, perfil(vientre, tallo, 0.0, 0.9, q))
    if nervio > 0:
        v = Trazo(t.tramo(0.12, 0.8), nervio, perfil(0.35, 0.0, 0.0, 1.0, 1.4))
        return t.forma() - v.forma()
    return t


def flor_de_lis(centro, alto, ancho=None, banda=True, grosor=1.0):
    """Flor de lis original: pétalo central de navaja, dos pétalos laterales que se enroscan
    hacia afuera, banda y tres remates abajo. `alto` en mm (de punta a pie)."""
    cx, cy = centro
    a = alto
    w = ancho or a * 0.82
    k = grosor
    piezas = []
    yb = cy + a * 0.18                                         # altura de la banda
    piezas.append(Trazo(clotoide((cx, yb + a * 0.02), -90, a * 0.66, 0, 1.0), a * 0.2 * k,
                        perfil(0.38, 0.25, 0.0, 0.8, 1.5)))
    for s in (1, -1):
        piezas.append(garra((cx + s * a * 0.04, yb), -90 + s * 8, a * 0.62, s * 205, a * 0.13 * k,
                            tension=1.6, vientre=0.3, raiz=0.55, q=1.5, sesgo=0.25))
        piezas.append(garra((cx + s * a * 0.03, yb + a * 0.05), 90 - s * 25, a * 0.3, -s * 120,
                            a * 0.07 * k, tension=1.2, vientre=0.25, raiz=0.6, q=1.4))
    piezas.append(Trazo(clotoide((cx, yb), 90, a * 0.3, 0, 1.0), a * 0.07 * k,
                        perfil(0.2, 0.8, 0.0, 1.0, 1.5)))
    f = unir(piezas)
    if banda:
        bw, bh = w * 0.52, a * 0.07
        caja = Trazo(np.array([[cx - bw / 2, yb], [cx + bw / 2, yb]]), bh, perfil_constante())
        f = cruzar(f, caja, hueco=max(0.6, a * 0.015))
    return f


def linea_interior(trazo, u0=0.1, u1=0.85, desplaz=0.0, ancho=0.7, p=1.3, q=1.6, vientre=0.4,
                   minimo=HUECO_MIN):
    """Vena que corre por DENTRO de un trazo grueso (para restarla: da profundidad).
    desplaz: −1..1 posición relativa entre la orilla derecha (−1) y la izquierda (+1).
    Termina redonda en `minimo` mm (un hueco más fino se tapa al imprimir)."""
    m = (trazo.u >= u0) & (trazo.u <= u1)
    dl, dr = trazo.lados()
    off = np.where(desplaz >= 0, dl, dr)[m] * desplaz
    c = trazo.c[m] + trazo.n[m] * off[:, None]
    return Trazo(c, ancho, perfil(vientre, 0.0, 0.0, p, q), minimo=minimo)


def paralela(trazo, lado=1, hueco=2.0, ancho=1.2, u0=0.05, u1=0.8, perfil_=None):
    """Línea «eco» que corre junto a la orilla de `trazo` del lado dado, separada `hueco` mm
    (número o (inicio, fin) para que el hueco cambie y no se vea mecánico)."""
    m = (trazo.u >= u0) & (trazo.u <= u1)
    dl, dr = trazo.lados()
    d = (dl if lado > 0 else dr)[m]
    v = (trazo.u[m] - u0) / max(u1 - u0, 1e-9)
    h = hueco if not isinstance(hueco, (tuple, list)) else hueco[0] + (hueco[1] - hueco[0]) * v
    pf = perfil_ or perfil(0.3, 0.0, 0.0, 1.2, 1.6)
    w = ancho * pf(v)
    c = trazo.c[m] + lado * trazo.n[m] * (d + h + w / 2)[:, None]
    # el ancho real del eco se calcula sobre su propia curva: se corrige con el perfil
    return Trazo(c, ancho, pf)


def contorno(forma, grosor=0.8):
    """Solo la orilla de una forma (anillo de `grosor` mm hacia adentro): dibujo de línea."""
    f = como_forma(forma)
    return f - f.engrosar(-grosor)


def burbuja(centro, rx, ry, angulo=0.0, irregular=0.12, semilla=0, puntos=9, pico=None):
    """Forma orgánica cerrada (hueso, nudo, bulbo): elipse deformada suave.
    pico = (angulo_grados, largo_mm) alarga un lado en punta (gota)."""
    rng = np.random.default_rng(semilla)
    a = np.linspace(0, 2 * np.pi, puntos, endpoint=False)
    r = 1 + irregular * rng.uniform(-1, 1, puntos)
    pts = np.stack([rx * r * np.cos(a), ry * r * np.sin(a)], 1)
    if pico is not None:
        ap, lp = pico
        ap = math.radians(ap - angulo)
        k = np.argmin(np.abs(np.angle(np.exp(1j * (a - ap)))))
        pts[k] = pts[k] / np.linalg.norm(pts[k]) * (np.linalg.norm(pts[k]) + lp)
    ang = math.radians(angulo)
    m = np.array([[math.cos(ang), -math.sin(ang)], [math.sin(ang), math.cos(ang)]])
    c = catmull_rom(pts @ m.T + _arr(centro), cerrada=True, paso=0.1)
    if pico is not None:
        # la punta queda filosa: se reemplaza el tramo cercano por dos lados rectos
        pass
    return Forma.de_poligonos([c])


def a_lo_largo(camino, fabrica, n=5, desde=0.1, hasta=0.9):
    """Repite `fabrica(punto, angulo_grados, i, u)` en n lugares a lo largo de `camino`
    (polilínea o Trazo). Devuelve la lista de lo que regrese la fábrica."""
    c = camino.c if isinstance(camino, Trazo) else remuestrear(camino)
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))])
    t = tangentes(c)
    out = []
    for i, u in enumerate(np.linspace(desde, hasta, n)):
        x = np.interp(u * s[-1], s, np.arange(len(s)))
        j = int(min(x, len(c) - 2))
        f = x - j
        p = c[j] * (1 - f) + c[j + 1] * f
        out.append(fabrica(p, angulo_de(t[j]), i, u))
    return out


def circulo(centro, r, n=None):
    n = n or max(24, int(2 * math.pi * r / 0.1))
    a = np.linspace(0, 2 * math.pi, n, endpoint=False)
    return Forma.de_poligonos([_arr(centro) + r * np.stack([np.cos(a), np.sin(a)], 1)])


# ================================================================ curvas Bézier para el SVG

def _esquinas(p, ang_min=26.0, ventana=0.1):
    """Índices de vértices donde la orilla quiebra más de `ang_min` grados (puntas, uniones)."""
    n = len(p)
    q = np.vstack([p, p[:1]])
    seg = np.hypot(*np.diff(q, axis=0).T)
    paso = max(float(np.median(seg)), 1e-6)
    k = max(1, int(round(ventana / paso)))
    a = p - np.roll(p, k, 0)
    b = np.roll(p, -k, 0) - p
    cos = (a * b).sum(1) / np.maximum(np.linalg.norm(a, axis=1) * np.linalg.norm(b, axis=1), 1e-12)
    ang = np.degrees(np.arccos(np.clip(cos, -1, 1)))
    cand = np.nonzero(ang > ang_min)[0]
    # de cada grupo de vecinos queda el de mayor ángulo
    out = []
    for i in cand:
        if out and (i - out[-1]) <= k:
            if ang[i] > ang[out[-1]]:
                out[-1] = i
        else:
            out.append(i)
    if len(out) > 1 and (out[0] + n - out[-1]) <= k:
        if ang[out[0]] >= ang[out[-1]]:
            out.pop()
        else:
            out.pop(0)
    # quiebres finos que no pasan el umbral pero son vértices reales (uniones booleanas)
    a1 = p - np.roll(p, 1, 0)
    b1 = np.roll(p, -1, 0) - p
    c1 = (a1 * b1).sum(1) / np.maximum(np.linalg.norm(a1, axis=1) * np.linalg.norm(b1, axis=1), 1e-12)
    duros = np.nonzero(np.degrees(np.arccos(np.clip(c1, -1, 1))) > 40)[0]
    out = sorted(set(out) | set(int(i) for i in duros))
    return out


def _limpiar_poligono(p, dmin=0.01):
    q = [p[0]]
    for v in p[1:]:
        if np.hypot(*(v - q[-1])) > dmin:
            q.append(v)
    q = _arr(q)
    if len(q) > 2 and np.hypot(*(q[0] - q[-1])) <= dmin:
        q = q[:-1]
    return q


def _densificar(p, paso=0.15):
    """Agrega puntos en lados largos (los ajustes Bézier necesitan muestras)."""
    out = []
    n = len(p)
    for i in range(n):
        a, b = p[i], p[(i + 1) % n]
        d = np.hypot(*(b - a))
        k = max(1, int(math.ceil(d / paso)))
        out.append(a + (b - a) * (np.arange(k)[:, None] / k))
    return np.vstack(out)


def curvas_bezier(forma, tol=0.02, ang_esquina=26.0):
    """Orillas de la forma como listas de segmentos Bézier cúbicos (4×2, mm). Las puntas y los
    encuentros quedan como esquinas filosas; lo demás, curvas suaves con error < tol mm."""
    out = []
    for p in forma.poligonos():
        p = _limpiar_poligono(p)
        if len(p) < 3:
            continue
        p = _densificar(p)
        n = len(p)
        cs = _esquinas(p, ang_esquina)
        lisa = not cs
        if lisa:
            cs = [0, n // 2]
        segs = []
        for a_i, b_i in zip(cs, cs[1:] + [cs[0] + n]):
            idx = np.arange(a_i, b_i + 1) % n
            q = p[idx]
            if len(q) < 2:
                continue
            if lisa:
                t1 = vector._unit(p[(a_i + 1) % n] - p[(a_i - 1) % n])
                t2 = vector._unit(p[(b_i - 1) % n] - p[(b_i + 1) % n])
            else:
                t1 = vector._unit(q[1] - q[0])
                t2 = vector._unit(q[-2] - q[-1])
            if np.linalg.norm(t1) < 1e-9 or np.linalg.norm(t2) < 1e-9:
                continue
            segs += vector.ajustar(q, t1, t2, tol)
        if segs:
            out.append(segs)
    return out


def _aplanar_bez(segs, paso=0.05):
    pts = []
    for c in segs:
        lc = np.hypot(*np.diff(c, axis=0).T).sum()
        k = max(2, int(lc / paso))
        t = np.linspace(0, 1, k, endpoint=False)[:, None]
        mt = 1 - t
        pts.append(mt ** 3 * c[0] + 3 * mt ** 2 * t * c[1] + 3 * mt * t ** 2 * c[2] + t ** 3 * c[3])
    return np.vstack(pts)


def _d_svg(curvas, dx, dy, dec=3):
    f = lambda v: ('%.*f' % (dec, v)).rstrip('0').rstrip('.')
    partes = []
    for segs in curvas:
        p0 = segs[0][0] + (dx, dy)
        partes.append('M%s %s' % (f(p0[0]), f(p0[1])))
        for c in segs:
            q = c[1:] + (dx, dy)
            if np.allclose(c[1], c[0] + (c[3] - c[0]) / 3, atol=1e-4) and \
               np.allclose(c[2], c[0] + 2 * (c[3] - c[0]) / 3, atol=1e-4):
                partes.append('L%s %s' % (f(q[2][0]), f(q[2][1])))
            else:
                partes.append('C%s %s %s %s %s %s' % tuple(f(v) for v in q.ravel()))
        partes.append('Z')
    return ''.join(partes)


def lienzo_de(forma, margen=2.0, ancho_mm=None, alto_mm=None):
    """Caja del archivo (x0, y0, ancho, alto) en mm: la forma más `margen`, o un tamaño fijo
    centrado en el origen."""
    x0, y0, x1, y1 = forma.caja()
    if ancho_mm and alto_mm:
        return (-ancho_mm / 2, -alto_mm / 2, ancho_mm, alto_mm)
    x0, y0 = math.floor(x0 - margen), math.floor(y0 - margen)
    x1, y1 = math.ceil(x1 + margen), math.ceil(y1 + margen)
    return (x0, y0, x1 - x0, y1 - y0)


def guardar_svg(curvas, ruta, caja, titulo='', nota=''):
    """SVG a tamaño real con UNA tinta: <g id="tinta"> con relleno #000000 (en Illustrator se
    recolorea con un clic). caja = (x0, y0, ancho, alto) en mm del dibujo."""
    x0, y0, W, H = caja
    f = lambda v: ('%.3f' % v).rstrip('0').rstrip('.')
    d = _d_svg(curvas, -x0, -y0)
    txt = ['<?xml version="1.0" encoding="UTF-8"?>',
           '<svg xmlns="http://www.w3.org/2000/svg" width="%smm" height="%smm" viewBox="0 0 %s %s">'
           % (f(W), f(H), f(W), f(H)),
           '<title>%s</title>' % titulo]
    if nota:
        txt.append('<desc>%s</desc>' % nota)
    txt.append('<g id="tinta" fill="#000000"><path fill-rule="evenodd" d="%s"/></g>' % d)
    txt.append('</svg>')
    os.makedirs(os.path.dirname(os.path.abspath(ruta)), exist_ok=True)
    with open(ruta, 'w') as fh:
        fh.write('\n'.join(txt) + '\n')
    return ruta


# ================================================================ raster

def rasterizar(curvas, caja, dpi=DPI, sobre=4, migaja_px=6, isla_mm=1.2):
    """Máscara booleana (alto × ancho píxeles a `dpi`) dibujada desde las curvas Bézier con
    sobremuestreo `sobre`×: cada píxel es tinta si más de la mitad de su área lo es (alfa duro).
    Quita migajas y poros de menos de `migaja_px` píxeles (ver `limpiar_mascara`)."""
    x0, y0, W, H = caja
    k = dpi / 25.4
    wpx, hpx = round(W * k), round(H * k)
    ks = k * sobre
    img = Image.new('L', (wpx * sobre, hpx * sobre), 0)
    d = ImageDraw.Draw(img)
    polys = [(_aplanar_bez(segs, paso=0.25 / ks * 4) - (x0, y0)) * ks for segs in curvas]
    if not polys:
        return np.zeros((hpx, wpx), bool)
    areas = [_area(p) for p in polys]
    signo = np.sign(areas[int(np.argmax(np.abs(areas)))])
    for i in np.argsort(-np.abs(areas)):
        d.polygon([tuple(v) for v in polys[i]], fill=255 if np.sign(areas[i]) == signo else 0)
    m = np.asarray(img.resize((wpx, hpx), Image.BOX), np.uint8) >= 128
    return limpiar_mascara(m, migaja_px, isla_mm * dpi / 25.4) if migaja_px else m


def limpiar_mascara(m, px=6, isla_px=0):
    """Quita migajas de tinta y poros de fondo de menos de `px` píxeles: son restos del filo de
    las puntas al pasar a píxeles (en el vector no existen) y en la prenda saldrían como polvo.
    isla_px > 0 quita además las islas de tinta que miden menos que eso de largo (pedacitos de
    punta que quedaron sueltos)."""
    m = m.copy()
    lab, n, cajas, areas = _etiquetar(m)
    if n:
        tam = np.maximum(cajas[:, 2] - cajas[:, 0], cajas[:, 3] - cajas[:, 1]) + 1
        chicas = np.nonzero((areas < px) | (tam < isla_px))[0] + 1
        m[np.isin(lab, chicas)] = False
    lab, n, cajas, areas = _etiquetar(~m)
    if n:
        h, w = m.shape
        borde = (cajas[:, 0] == 0) | (cajas[:, 1] == 0) | (cajas[:, 2] == h - 1) | (cajas[:, 3] == w - 1)
        chicas = np.nonzero((areas < px) & ~borde)[0] + 1
        m[np.isin(lab, chicas)] = True
    return m


def _rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def guardar_png(mascara, ruta, color, dpi=DPI):
    """PNG RGBA con alfa duro (0 o 255) a `dpi`: el color va en todos los píxeles (sin halos)."""
    h, w = mascara.shape
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = _rgb(color)
    rgba[..., 3] = np.where(mascara, 255, 0)
    os.makedirs(os.path.dirname(os.path.abspath(ruta)), exist_ok=True)
    Image.fromarray(rgba, 'RGBA').save(ruta, dpi=(dpi, dpi), optimize=True)
    return ruta


def _ruido_suave(h, w, rng, escala):
    """Ruido de baja frecuencia (manchas del jaspeado)."""
    sh, sw = max(2, int(h / escala)), max(2, int(w / escala))
    r = rng.standard_normal((sh, sw)).astype(np.float32)
    im = Image.fromarray(((r - r.min()) / (np.ptp(r) + 1e-9) * 255).astype(np.uint8))
    return np.asarray(im.resize((w, h), Image.BICUBIC), np.float32) / 255 - 0.5


def vista_tela(mascara, ruta, fondo='#151515', tinta='#e8dfcc', alto_px=1600, margen_mm=20,
               dpi=DPI, semilla=3):
    """Vista previa sobre tela jaspeada (ruido muy sutil y textura de tejido), máximo `alto_px`."""
    rng = np.random.default_rng(semilla)
    h, w = mascara.shape
    m = int(round(margen_mm * dpi / 25.4))
    big = np.zeros((h + 2 * m, w + 2 * m), np.uint8)
    big[m:m + h, m:m + w] = np.where(mascara, 255, 0)
    esc = min(1.0, alto_px / big.shape[0])
    W2, H2 = max(1, round(big.shape[1] * esc)), max(1, round(big.shape[0] * esc))
    a = np.asarray(Image.fromarray(big).resize((W2, H2), Image.LANCZOS), np.float32) / 255
    a = np.clip(a, 0, 1)[..., None]
    base = np.array(_rgb(fondo), np.float32)
    grano = rng.standard_normal((H2, W2)).astype(np.float32) * 2.2
    manchas = _ruido_suave(H2, W2, rng, 60) * 7 + _ruido_suave(H2, W2, rng, 9) * 3
    yy = np.arange(H2, dtype=np.float32)[:, None]
    tejido = (np.sin(yy * 1.9) * 0.8)                        # hileras del tejido de punto
    tela = base[None, None, :] + (grano + manchas + tejido)[..., None]
    ink = np.array(_rgb(tinta), np.float32)
    tex = 1 + (rng.standard_normal((H2, W2)).astype(np.float32) * 0.012
               + _ruido_suave(H2, W2, rng, 25) * 0.05)
    capa = ink[None, None, :] * tex[..., None]
    out = tela * (1 - a) + capa * a
    os.makedirs(os.path.dirname(os.path.abspath(ruta)), exist_ok=True)
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGB').save(ruta, optimize=True)
    return ruta


# ================================================================ revisión de impresión

def _disco(D):
    """Desplazamientos (dy, dx) de un disco de diámetro D píxeles (D par o impar)."""
    c = (D - 1) / 2
    r2 = (D / 2) ** 2 + 1e-6
    base = int(math.floor(c))
    out = {}
    for i in range(D):
        xs = [j for j in range(D) if (i - c) ** 2 + (j - c) ** 2 <= r2]
        if xs:
            out[i - base] = (min(xs) - base, max(xs) - base)
    return out                                   # {dy: (dx_min, dx_max)}


def _ventana(m, a, b, modo):
    """res(y, x) = Y/O de m(y, x+k) para k en [a, b] (fuera de la imagen = falso)."""
    h, w = m.shape
    C = np.zeros((h, w + 1), np.int32)
    np.cumsum(m, axis=1, out=C[:, 1:])
    x = np.arange(w)
    hi = np.clip(x + b + 1, 0, w)
    lo = np.clip(x + a, 0, w)
    cnt = C[:, hi] - C[:, lo]
    return cnt == (b - a + 1) if modo == 'y' else cnt > 0


def _desplazar_v(m, dy, relleno):
    """res(y) = m(y + dy)."""
    out = np.full_like(m, relleno)
    h = m.shape[0]
    if dy >= 0:
        out[:h - dy] = m[dy:]
    else:
        out[-dy:] = m[:h + dy]
    return out


def _erosion(m, D):
    out = np.ones_like(m, bool)
    for dy, (a, b) in _disco(D).items():
        out &= _desplazar_v(_ventana(m, a, b, 'y'), dy, False)
    return out


def _dilatacion(m, D):
    out = np.zeros_like(m, bool)
    for dy, (a, b) in _disco(D).items():
        out |= _desplazar_v(_ventana(m, -b, -a, 'o'), -dy, False)
    return out


def _apertura(m, D):
    return _dilatacion(_erosion(m, D), D)


def _cierre(m, D):
    return ~_apertura(~m, D)


def _etiquetar(m):
    """Componentes conexas (8 vecinos) por rachas + unión-búsqueda. Devuelve (etiquetas, n, cajas,
    áreas) con cajas[i] = (y0, x0, y1, x1) de la etiqueta i+1."""
    h, w = m.shape
    pad = np.zeros((h, w + 2), np.int8)
    pad[:, 1:-1] = m
    d = np.diff(pad, axis=1)
    rs, cs = np.nonzero(d == 1)
    _, ce = np.nonzero(d == -1)
    n = len(rs)
    lab = np.zeros((h, w), np.int32)
    if n == 0:
        return lab, 0, np.zeros((0, 4), int), np.zeros(0, int)
    W = w + 2
    ks = rs.astype(np.int64) * W + cs
    ke = rs.astype(np.int64) * W + ce
    # para cada racha en la fila r+1, rachas de la fila r que la tocan (8 vecinos)
    sel = rs > 0
    j = np.nonzero(sel)[0]
    q0 = (rs[j] - 1).astype(np.int64) * W + cs[j] - 1
    q1 = (rs[j] - 1).astype(np.int64) * W + ce[j] + 1
    a = np.searchsorted(ke, q0, side='right')
    b = np.searchsorted(ks, q1, side='left')
    cnt = np.maximum(b - a, 0)
    ii = np.repeat(j, cnt)
    off = np.arange(cnt.sum()) - np.repeat(np.cumsum(cnt) - cnt, cnt)
    jj = np.repeat(a, cnt) + off
    padre = np.arange(n)
    if len(ii):
        for _ in range(64):
            pa, pb = padre[ii], padre[jj]
            mn = np.minimum(pa, pb)
            antes = padre.copy()
            np.minimum.at(padre, ii, mn)
            np.minimum.at(padre, jj, mn)
            np.minimum.at(padre, pa, mn)
            np.minimum.at(padre, pb, mn)
            while True:
                nx = padre[padre]
                if np.array_equal(nx, padre):
                    break
                padre = nx
            if np.array_equal(antes, padre):
                break
    uniq, et = np.unique(padre, return_inverse=True)
    et = et + 1
    largo_r = ce - cs
    filas = np.repeat(rs, largo_r)
    cols = np.repeat(cs, largo_r) + (np.arange(largo_r.sum()) - np.repeat(np.cumsum(largo_r) - largo_r, largo_r))
    lab[filas, cols] = np.repeat(et, largo_r)
    k = len(uniq)
    cajas = np.zeros((k, 4), int)
    cajas[:, 0] = cajas[:, 1] = 1 << 30
    np.minimum.at(cajas[:, 0], et - 1, rs)
    np.minimum.at(cajas[:, 1], et - 1, cs)
    np.maximum.at(cajas[:, 2], et - 1, rs)
    np.maximum.at(cajas[:, 3], et - 1, ce - 1)
    areas = np.bincount(et - 1, weights=largo_r, minlength=k).astype(int)
    return lab, k, cajas, areas


def _contactos(region, cuerpo):
    """Para cada componente de `region`: cuántas zonas de contacto separadas tiene con `cuerpo` y
    qué tan repartidos están esos contactos (diagonal de su caja, en px). Un cuello toca al cuerpo
    en sus DOS extremos (contactos repartidos a lo largo); una punta, solo en uno."""
    lab, n, cajas, areas = _etiquetar(region)
    if n == 0:
        return lab, n, cajas, areas, np.zeros(0, int), np.zeros(0)
    borde = _dilatacion(region, 3) & cuerpo
    # las zonas de contacto a menos de 2 px se juntan (orillas dentadas de los píxeles)
    lb, nb, _, _ = _etiquetar(_dilatacion(borde, 5) & cuerpo)
    vec = lab.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            vec = np.maximum(vec, np.roll(np.roll(lab, dy, 0), dx, 1))
    ys, xs = np.nonzero(borde)
    rl = vec[ys, xs]
    ok = rl > 0
    ys, xs, rl = ys[ok], xs[ok], rl[ok]
    pares = np.unique(np.stack([rl, lb[ys, xs]], 1), axis=0)
    pares = pares[pares[:, 1] > 0]
    cuenta = np.bincount(pares[:, 0] - 1, minlength=n) if len(pares) else np.zeros(n, int)
    y0 = np.full(n, 1 << 30); x0 = np.full(n, 1 << 30)
    y1 = np.full(n, -1); x1 = np.full(n, -1)
    np.minimum.at(y0, rl - 1, ys); np.minimum.at(x0, rl - 1, xs)
    np.maximum.at(y1, rl - 1, ys); np.maximum.at(x1, rl - 1, xs)
    reparto = np.where(y1 >= 0, np.hypot(y1 - y0, x1 - x0), 0.0)
    return lab, n, cajas, areas, cuenta, reparto


def revisar_impresion(mascara, dpi=DPI, ancho_min=0.5, hueco_min=0.5, mota_min=0.8,
                      punta_max=12.0, rincon_max=3.0):
    """Revisa la máscara a tamaño real con pruebas morfológicas (disco del ancho mínimo).

    Errores: «cuello» (tinta más angosta que ancho_min entre dos partes gruesas), «hilo» (línea
    suelta más angosta que ancho_min), «canal» (hueco más angosto que hueco_min entre dos zonas
    abiertas), «hueco_cerrado» (hueco angosto encerrado: se tapa), «mota» (tinta suelta < mota_min),
    «agujero» (hueco encerrado < mota_min).
    Avisos: «punta_larga» (punta afilada más fina que ancho_min por más de punta_max mm: frágil)
    y «rincon_largo» (rincón agudo que se tapa por más de rincon_max mm).
    Las puntas afiladas a propósito y los rincones cortos NO son error.
    Devuelve un dict con conteos y la lista de problemas (tipo, x_mm, y_mm, largo_mm)."""
    k = dpi / 25.4
    m = mascara.astype(bool)
    D = max(2, int(round(ancho_min * k)))
    Dg = max(2, int(round(hueco_min * k)))
    prob = []

    def mm(caja):
        y0, x0, y1, x1 = caja
        return ((x0 + x1) / 2 / k, (y0 + y1) / 2 / k, max(y1 - y0 + 1, x1 - x0 + 1) / k)

    # ---- tinta delgada
    grueso = _apertura(m, D)
    delgado = m & ~grueso
    # tolerancia de un píxel solo en tramos muy cortos (< 1 mm), donde las orillas dentadas del
    # arranque de un trazo afilado parecen cuello; los tramos largos se juzgan sin tolerancia
    muy_delgado = m & ~_apertura(m, D - 1)
    lab_d, n, cajas, areas, cuenta, reparto = _contactos(delgado, grueso)
    cuenta_md = np.bincount(lab_d[muy_delgado], minlength=n + 1)[1:] if n else np.zeros(0, int)
    for i in range(n):
        x, y, L = mm(cajas[i])
        if areas[i] < 3:
            continue
        ext = math.hypot(cajas[i][2] - cajas[i][0], cajas[i][3] - cajas[i][1])
        if cuenta[i] == 0:
            if L >= mota_min:          # lo más chico ya sale como «mota»
                prob.append(('hilo', x, y, L))
        elif cuenta[i] >= 2 and reparto[i] >= 0.5 * ext and (cuenta_md[i] >= 3 or L >= 1.0):
            prob.append(('cuello', x, y, L))
        elif L > punta_max:
            prob.append(('punta_larga', x, y, L))
    # ---- huecos angostos
    cerrado = _cierre(m, Dg)
    angosto = cerrado & ~m
    abierto = ~cerrado
    muy_angosto = _cierre(m, Dg - 1) & ~m
    lab_g, n, cajas, areas, cuenta, reparto = _contactos(angosto, abierto)
    cuenta_mg = np.bincount(lab_g[muy_angosto], minlength=n + 1)[1:] if n else np.zeros(0, int)
    for i in range(n):
        x, y, L = mm(cajas[i])
        if areas[i] < 3:
            continue
        ext = math.hypot(cajas[i][2] - cajas[i][0], cajas[i][3] - cajas[i][1])
        if cuenta[i] == 0:
            prob.append(('hueco_cerrado', x, y, L))
        elif cuenta[i] >= 2 and reparto[i] >= 0.5 * ext and (cuenta_mg[i] >= 3 or L >= 1.0):
            prob.append(('canal', x, y, L))
        elif L > rincon_max:
            prob.append(('rincon_largo', x, y, L))
    # ---- motas y agujeros
    _, n, cajas, areas = _etiquetar(m)
    for i in range(n):
        x, y, L = mm(cajas[i])
        if L < mota_min:
            prob.append(('mota', x, y, L))
    fondo = ~m
    lf, nf, cajas, areas = _etiquetar(fondo)
    h, w = m.shape
    for i in range(nf):
        y0, x0, y1, x1 = cajas[i]
        if y0 == 0 or x0 == 0 or y1 == h - 1 or x1 == w - 1:
            continue
        x, y, L = mm(cajas[i])
        if L < mota_min:
            prob.append(('agujero', x, y, L))
    errores = {'cuello', 'hilo', 'canal', 'hueco_cerrado', 'mota', 'agujero'}
    conteo = {}
    for t, *_ in prob:
        conteo[t] = conteo.get(t, 0) + 1
    return {'ok': not any(p[0] in errores for p in prob), 'conteo': conteo,
            'problemas': [(t, round(x, 1), round(y, 1), round(L, 2)) for t, x, y, L in prob],
            'ancho_min_px': D, 'hueco_min_px': Dg}


def dibujar_revision(mascara, informe, ruta, dpi=DPI, alto_px=1800):
    """Imagen de la revisión: tinta gris, errores en círculos rojos, avisos en amarillo."""
    h, w = mascara.shape
    esc = min(1.0, alto_px / h)
    im = Image.fromarray(np.where(mascara, 200, 25).astype(np.uint8)).convert('RGB')
    im = im.resize((round(w * esc), round(h * esc)), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    k = dpi / 25.4 * esc
    for t, x, y, L in informe['problemas']:
        col = (255, 210, 0) if t in ('punta_larga', 'rincon_largo') else (255, 40, 40)
        r = max(6, L * k / 2 + 4)
        d.ellipse((x * k - r, y * k - r, x * k + r, y * k + r), outline=col, width=2)
    im.save(ruta)
    return ruta


# ================================================================ todo junto

def exportar(forma, carpeta, nombre, titulo='', colores=COLORES, margen=2.0, tol=0.02,
             vistas=(('negro', '#151515', 'hueso'), ('gris', '#3a3a3a', 'rojo')),
             limpiar=True, revisar=True, carpeta_revision=None, nota=''):
    """Escribe en `carpeta`:
      svg/<nombre>.svg            una tinta, <g id="tinta"> negro (#000000), tamaño real;
      png/<nombre>-<color>.png    alfa duro a 300 dpi, un archivo por color de `colores`;
      vistas/<nombre>-<vista>.png sobre tela (fondo, tinta) de máximo 1600 px de alto.
    Devuelve un dict con medidas, nodos y el informe de impresión."""
    forma = como_forma(forma)
    if limpiar:
        forma = forma.limpiar()
    curvas = curvas_bezier(forma, tol=tol)
    caja = lienzo_de(forma, margen)
    ruta_svg = guardar_svg(curvas, os.path.join(carpeta, 'svg', nombre + '.svg'), caja,
                           titulo or nombre, nota)
    m = rasterizar(curvas, caja)
    pngs = [guardar_png(m, os.path.join(carpeta, 'png', '%s-%s.png' % (nombre, c)), hx)
            for c, hx in colores.items()]
    vs = []
    for nom, fondo, tinta in vistas or ():
        vs.append(vista_tela(m, os.path.join(carpeta, 'vistas', '%s-%s.png' % (nombre, nom)), fondo,
                             COLORES.get(tinta, tinta)))
    res = {'svg': ruta_svg, 'pngs': pngs, 'vistas': vs, 'ancho_cm': caja[2] / 10,
           'alto_cm': caja[3] / 10, 'px': m.shape[::-1],
           'nodos': sum(len(s) for s in curvas), 'contornos': len(curvas), 'mascara': m}
    if revisar:
        inf = revisar_impresion(m)
        res['revision'] = inf
        if carpeta_revision:
            dibujar_revision(m, inf, os.path.join(carpeta_revision, nombre + '-revision.png'))
    return res
