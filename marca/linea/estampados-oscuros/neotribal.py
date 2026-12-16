"""Familia NEO-TRIBAL / cyber-sigilism (piezas 01-05), una tinta, vector exacto. Segunda vuelta.

01 espalda     «alas de espinas»: núcleo-sigilo denso al centro y dos alas de 6 navajas curvas
               en abanico hacia arriba y afuera, con barbas; garras cortas hacia abajo (~34 × 30 cm)
02 pierna      panel largo para el frente de una pierna de jean (~28 × 91 cm) y su espejo: masa
               orgánica densa a lo largo de la costura de afuera (más pesada en muslo y rodilla) y
               medias lunas grandes que barren el frente hacia la entrepierna y regresan
03 manga       la misma masa trenzada bajando por el brazo, con navajas chicas (~10 × 55 cm)
04 hombro      flama de espinas ASIMÉTRICA: nace en el hombro y se derrama manga abajo (~23 × 30 cm)
05 sigilo      marca de pecho de 10 cm: núcleo y alas en chico, con trazos y huecos más gruesos

Vocabulario común (el «núcleo trenzado», `Nucleo`): a lo largo de un eje corre una masa de hueso y
tendón dibujada sobre todo a LÍNEA (hebras que se trenzan con puntales y cuentas adentro), con una
cascada de garras encimadas que crecen alejándose de cada foco (grandes y encima cerca del foco,
chicas y debajo lejos; unas a contrapelo), tendones sólidos que se desgarran, vainas de hueso con
dos surcos desfasados en cada foco y nudillos con rajas de almendra (nunca hoyos redondos en par:
se leen como ojos). Todo va en capas: cada pieza corta un hueco negro alrededor de sí misma en lo
que queda detrás, así se leen frente y fondo y aparecen las rajas y huecos chicos. Nada se repite
como unidad: largos, grosores y posiciones salen al azar con semilla fija (siempre igual).

Jerarquía 4 : 2 : 1 — principal (medias lunas / plumas / lenguas: 18-30 mm en la raíz en la
pierna y la espalda, 10-13 mm en la manga, 7-9 mm en el sigilo), secundario (espinas y garras
del núcleo, la mitad) y fino (barbas y púas, 1.1-3.4 mm). Las medias lunas se resuelven con giro
fijo y punta dada (`navaja`): tensión 0.8, barbas en el lado convexo a distancias desiguales.

Todo se dibuja con el motor `herramientas/graficos/trazos.py` (no se modifica aquí).

Ejecutar:
  python3 neotribal.py              todas las piezas (svg/, png/, vistas/ y revisión de impresión)
  python3 neotribal.py 1 3          solo las piezas 01 y 03
  python3 neotribal.py 1 --rapido   vista chica para iterar (no escribe archivos finales; va a
                                    $PREVIA, alto en px con $PREVIA_PX)
  REVISION=carpeta python3 ...      además dibuja la revisión de impresión de cada pieza ahí
El sigilo (05) se revisa también con trazo ≥ 0.8 mm y hueco ≥ 0.7 mm (`LIMITES`).
"""
import math
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'herramientas', 'graficos'))
import trazos as T  # noqa: E402

P = T.perfil


# ================================================================ ayudas generales

def _dif(a, b):
    return (a - b + 180) % 360 - 180


def _dir(a):
    r = math.radians(a)
    return np.array([math.cos(r), math.sin(r)])


def _pchip(x, y):
    """Interpolación cúbica monótona (Fritsch-Carlson): sin rebotes entre los puntos dados."""
    x, y = np.asarray(x, float), np.asarray(y, float)
    h = np.diff(x)
    d = np.diff(y) / h
    m = np.zeros_like(y)
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(y) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])

    def f(u):
        u = np.clip(np.asarray(u, float), x[0], x[-1])
        i = np.clip(np.searchsorted(x, u) - 1, 0, len(x) - 2)
        t = (u - x[i]) / h[i]
        h00, h10 = 2 * t ** 3 - 3 * t ** 2 + 1, t ** 3 - 2 * t ** 2 + t
        h01, h11 = -2 * t ** 3 + 3 * t ** 2, t ** 3 - t ** 2
        return h00 * y[i] + h10 * h[i] * m[i] + h01 * y[i + 1] + h11 * h[i] * m[i + 1]
    return f


def convexo(t, u0=0.4, u1=0.9):
    """+1 si la orilla izquierda del trazo es la de afuera de la curva (convexa) entre u0 y u1."""
    m = (t.u >= u0) & (t.u <= u1)
    th = np.unwrap(np.arctan2(t.t[m, 1], t.t[m, 0]))
    return 1 if th[-1] - th[0] > 0 else -1


def asegurar(t, punta_mm=9.0, minimo=0.55):
    """Mismo trazo, pero su punta no se queda más fina que `minimo` mm salvo en los últimos
    `punta_mm` mm (una punta de navaja larguísima y finísima no aguanta la impresión)."""
    if t.ancho <= minimo * 1.2:
        return t
    base, L, W = t.perfil, t.L, t.ancho

    def f(u):
        u = np.asarray(u, float)
        b = base(u)
        rampa = np.clip((1 - u) * L / punta_mm, 0, 1) ** 0.75
        piso = minimo / W * rampa * np.clip(u * L / punta_mm, 0, 1) ** 0.75
        return (b ** 4 + piso ** 4) ** 0.25
    return T.Trazo(t.c, W, f, t.sesgo, t.tapa, minimo=t.minimo)


def barbas(t, us, largo, ancho, lado=None, angulo=26, giro=-7, q=1.8, minimo=0.55):
    """Espinas largas del lado convexo (o `lado`): salen tangentes, se abren `angulo` grados
    (20-30) y luego se doblan como su madre (giro < 0: regresan hacia la dirección del padre)."""
    if lado is None:
        lado = convexo(t, max(0.0, us[0] - 0.1), min(1.0, us[-1] + 0.08))
    bs = T.espinas(t, us, lado=lado, largo=largo, giro=giro, angulo=angulo, ancho=ancho, q=q,
                   suelta=0.3, raiz_atras=1.6)
    return [asegurar(b, 6.0, minimo) for b in bs]


def raja(t, u0, u1, ancho, desplaz=0.2, lado=None):
    """Raja grabada dentro del trazo (para restar): corre cerca de la orilla convexa."""
    if lado is None:
        lado = convexo(t, u0, u1)
    return T.linea_interior(t, u0, u1, desplaz * lado, ancho).forma()


def cabe(t, caja, margen=3.0):
    """¿La curva del trazo queda dentro de la caja (x0, y0, x1, y1) del diseño?"""
    if caja is None:
        return True
    x0, y0, x1, y1 = caja
    c = t.c
    return (c[:, 0].min() >= x0 + margen and c[:, 0].max() <= x1 - margen and
            c[:, 1].min() >= y0 + margen and c[:, 1].max() <= y1 - margen)


def garra_s(raiz, rumbo, punta, ancho, tension=0.8, vientre=0.3, q=1.9, sesgo=0.4, contra=0.0,
            raiz_w=0.35, minimo=0.55):
    """Garra / cimitarra sólida que va de `raiz` (escondida en el núcleo) a `punta`: vientre ancho
    cerca de la raíz, filo de navaja largo y cóncavo."""
    return asegurar(T.garra_a(raiz, rumbo, punta, ancho, tension=tension, contra=contra,
                              vientre=vientre, raiz=raiz_w, p=1.0, q=q, sesgo=sesgo), 9.0, minimo)


# ================================================================ limpieza para impresión

def sin_islas(forma, min_mm=1.3, area_min=0.6):
    """Quita islas chicas (pedacitos que quedan al cruzar trazos finos)."""
    polys = forma.poligonos()
    if not polys:
        return forma
    areas = np.array([T._area(p) for p in polys])
    signo = np.sign(areas[np.argmax(np.abs(areas))])
    quedan = []
    for p, a in zip(polys, areas):
        if np.sign(a) == signo:
            ext = max(np.ptp(p[:, 0]), np.ptp(p[:, 1]))
            if abs(a) < area_min or ext < min_mm:
                continue
        quedan.append(p)
    return T.Forma.de_poligonos(quedan)


def reforzar(forma, ancho_min=0.5, extra=0.2):
    """Engruesa los CUELLOS: tramos de tinta más finos que `ancho_min` que tocan tinta gruesa en
    dos lugares separados (una línea que se adelgaza entre dos uniones). Las puntas afiladas tocan
    lo grueso en un solo lugar y se quedan filosas."""
    import shapely
    g = forma.a_shapely()
    r = ancho_min / 2
    grueso = g.buffer(-r, quad_segs=8).buffer(r, quad_segs=8)
    fino = g.difference(grueso)
    if fino.is_empty:
        return forma
    parches = []
    for comp in getattr(fino, 'geoms', [fino]):
        if comp.area < 1e-4:
            continue
        toque = comp.buffer(0.03, quad_segs=4).intersection(grueso)
        if toque.is_empty:
            continue
        toque = toque.buffer(0.2, quad_segs=4)
        n = len(getattr(toque, 'geoms', [toque]))
        if n >= 2:
            parches.append(comp.buffer(extra, quad_segs=8))
    if not parches:
        return forma
    return forma | T.Forma.de_shapely(shapely.union_all(parches))


def sin_hilos(forma, ancho_min=0.8):
    """Quita los pedazos de tinta SUELTOS que en ningún punto llegan a `ancho_min` (astillas de
    una púa que asoma entre dos capas): en una pieza chica se pierden al imprimir. Las puntas
    finas pegadas a algo grueso no se tocan."""
    import shapely
    g = forma.a_shapely()
    partes = [p for p in getattr(g, 'geoms', [g])
              if not p.buffer(-ancho_min / 2, quad_segs=8).is_empty]
    if len(partes) == len(getattr(g, 'geoms', [g])):
        return forma
    return T.Forma.de_shapely(shapely.union_all(partes))


def tapar_poros(forma, min_mm=1.2, area_min=1.0):
    """Llena los huecos encerrados muy chicos (poros que en la prenda se tapan o se ven como
    polvo)."""
    polys = forma.poligonos()
    if not polys:
        return forma
    areas = np.array([T._area(p) for p in polys])
    signo = np.sign(areas[np.argmax(np.abs(areas))])
    quedan = []
    for p, a in zip(polys, areas):
        if np.sign(a) != signo:
            ext = max(np.ptp(p[:, 0]), np.ptp(p[:, 1]))
            if abs(a) < area_min or ext < min_mm:
                continue
        quedan.append(p)
    return T.Forma.de_poligonos(quedan)


def acabado(forma, cierre=0.28, ancho_min=0.5, poro=1.2):
    """Red de seguridad de impresión: engruesa cuellos, tapa los huecos más angostos que
    2·cierre mm (rendijas que se cerrarían solas en la tinta), llena poros y quita islas."""
    f = reforzar(forma, ancho_min)
    f = f.cerrar(cierre) if cierre else f
    return tapar_poros(sin_islas(f), poro, poro * 0.8)


def parchar(forma, problemas, caja, intento=0):
    """Arregla en el vector lo que la revisión de impresión marcó en el PNG: engruesa la tinta
    alrededor de cada cuello / hilo y tapa cada canal angosto (solo en un círculo chico).
    Si un detalle sobrevive a la pasada anterior, la siguiente es un poco más fuerte."""
    x0, y0 = caja[0], caja[1]
    k = min(max(intento - 2, 0), 4)      # las 3 primeras pasadas son iguales; luego sube
    parches_mas = []
    for tipo, x, y, L in problemas:
        cx, cy = x + x0, y + y0
        D = T.circulo((cx, cy), L / 2 + 0.7 + 0.3 * k)
        local = forma & D
        if local.vacia:
            continue
        if tipo in ('cuello', 'hilo'):
            parches_mas.append(local.engrosar(0.16 + 0.05 * k) & D.engrosar(0.2))
        elif tipo in ('canal', 'hueco_cerrado'):
            parches_mas.append(local.cerrar(0.4 + 0.15 * k) & D)
    if parches_mas:
        forma = forma | T.unir(parches_mas)
    return forma


def previa(forma, ruta, dpi=70, alto_px=1100):
    cv = T.curvas_bezier(forma, tol=0.05)
    caja = T.lienzo_de(forma, 3)
    m = T.rasterizar(cv, caja, dpi=dpi, sobre=3, migaja_px=0)
    T.vista_tela(m, ruta, dpi=dpi, alto_px=alto_px, margen_mm=6)
    return caja


# ================================================================ capas (frente y fondo)

def unir_rapido(formas):
    """Unión de muchas formas encimadas: la unión en cascada de shapely (GEOS) es mucho más
    rápida que sumar cientos de contornos de un jalón con pathops; si falla, árbol por pares."""
    import shapely
    formas = [T.como_forma(f) for f in formas if f is not None]
    formas = [f for f in formas if not f.vacia]
    if not formas:
        return T.Forma()
    if len(formas) == 1:
        return formas[0]
    try:
        g = shapely.union_all([shapely.make_valid(f.a_shapely()) for f in formas])
        return T.Forma.de_shapely(g)
    except Exception:
        while len(formas) > 1:
            formas = [formas[i] | formas[i + 1] if i + 1 < len(formas) else formas[i]
                      for i in range(0, len(formas), 2)]
        return formas[0]


def capas(lista):
    """Dibuja de atrás hacia adelante: cada (silueta, tinta) tapa lo que quedó detrás de su
    silueta y pone su tinta. (Se calcula por pieza: su tinta menos las siluetas de adelante que la
    tocan, y al final se une todo de una vez: da lo mismo que ir pintando en orden.)"""
    items = [(None if s is None else T.como_forma(s), T.como_forma(t)) for s, t in lista]
    cajas_s = [None if s is None or s.vacia else np.array(s.caja()) for s, _ in items]
    visibles = []
    for i, (_, tinta) in enumerate(items):
        if tinta.vacia:
            continue
        ct = np.array(tinta.caja())
        frente = [items[j][0] for j in range(i + 1, len(items))
                  if cajas_s[j] is not None and cajas_s[j][0] <= ct[2] and cajas_s[j][2] >= ct[0]
                  and cajas_s[j][1] <= ct[3] and cajas_s[j][3] >= ct[1]]
        visibles.append(tinta - unir_rapido(frente) if frente else tinta)
    return unir_rapido(visibles)


def solido(t, hueco=0.7):
    """Capa sólida: tapa lo de atrás dejando un hueco de `hueco` mm alrededor (así lo que pasa
    por detrás se lee como otra capa y no se pega de lado)."""
    f = T.como_forma(t)
    return (f.engrosar(hueco) if hueco else f, f)


# ================================================================ núcleo trenzado

def _marco(E, u):
    """Puntos y normales (izquierda) del eje E (Trazo) en las posiciones u (arreglo 0..1)."""
    u = np.clip(np.atleast_1d(np.asarray(u, float)), 0, 1)
    x = np.interp(u, E.u, np.arange(len(E.u)))
    i = np.clip(np.floor(x).astype(int), 0, len(E.c) - 2)
    f = (x - i)[:, None]
    p = E.c[i] * (1 - f) + E.c[i + 1] * f
    n = E.n[i] * (1 - f) + E.n[i + 1] * f
    return p, n / np.linalg.norm(n, axis=1, keepdims=True)


def _suave(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def _paseo(rng, largo_mm, paso_mm, amp):
    """Ruido suave (función de s en mm): valores al azar cada `paso_mm` unidos con Catmull-Rom."""
    n = max(3, int(largo_mm / paso_mm) + 3)
    v = rng.uniform(-amp, amp, n)
    return lambda s: T._suave1d(v, np.clip(np.asarray(s, float) / largo_mm, 0, 1))


def suave_al_azar(rng, lo, hi, n=4):
    """Función de u ∈ [0, 1] que pasea suave entre lo y hi (para que un grosor cambie a lo largo
    de la pieza sin verse mecánico)."""
    vals = rng.uniform(lo, hi, n)
    return lambda u: np.clip(T._suave1d(vals, np.asarray(u, float)), lo, hi)


def interior(t, gl, gr, minimo=0.8):
    """Hueco interior de un trazo con orilla de grosor VARIABLE: gl(u) / gr(u) = grosor de la
    línea izquierda / derecha (mm). Donde el hueco quedaría más angosto que `minimo`, la pieza se
    queda sólida. Devuelve (Forma del hueco, il, ir, a, b): il/ir = distancia del eje a la orilla
    interior de cada lado y [a, b) el tramo de muestras donde hay hueco."""
    dl, dr = t.lados()
    il = dl - gl(t.u)
    ir = dr - gr(t.u)
    ok = (il + ir) >= minimo
    vacio = (T.Forma(), il, ir, 0, 0)
    if ok.sum() < 8:
        return vacio
    d = np.diff(np.concatenate([[0], ok.astype(int), [0]]))
    ini, fin = np.nonzero(d == 1)[0], np.nonzero(d == -1)[0]
    j = int(np.argmax(fin - ini))
    a, b = ini[j], fin[j]
    if b - a < 8:
        return vacio
    L = t.c[a:b] + t.n[a:b] * il[a:b, None]
    R = t.c[a:b] - t.n[a:b] * ir[a:b, None]
    poly = np.vstack([L, T.Trazo._arco(L[-1], R[-1], t.t[b - 1]), R[::-1],
                      T.Trazo._arco(R[0], L[0], -t.t[a])])
    return T.Forma.de_poligonos([poly]), il, ir, a, b


class Nucleo:
    """Masa orgánica / biomecánica a lo largo de un eje: el vocabulario de toda la familia.

    Como en las referencias, la masa NO es tinta llena: es dibujo de LÍNEA sobre la tela oscura.
    Hebras gruesas que se trenzan (pasan por encima y por debajo, con hueco), dibujadas a contorno
    de grosor variable y con una cadena de cuentas y puntales adentro (celdas = muchos huecos
    chicos); tendones sólidos delgados entre ellas; huesos con nudillo; costillas curvas que cruzan
    y se salen como garra; y un fleco de espinas por la orilla. Lo sólido grande queda para las
    medias lunas: ese contraste (encaje contra sólido) es la jerarquía.

    eje: polilínea (mm). medio(u): medio ancho de la masa (mm) en u ∈ [0, 1] a lo largo del eje.
    k: escala de los detalles (1 = pierna; < 1 piezas chicas). hueco: corte negro entre capas (mm).
    lado: None = la masa ocupa los dos lados del eje; +1 / −1 = solo ese lado (para reflejar con
    `simetrico` y hacer un núcleo-sigilo).
    linea: (fina, gruesa) mm del contorno de las hebras.
    """

    def __init__(self, eje, medio, semilla, k=1.0, hueco=0.85, lado=None, linea=(1.3, 3.6),
                 minimo=0.55):
        self.E = T.Trazo(eje, 1.0, T.perfil_constante())
        self.S = self.E.L
        self.medio = medio
        self.rng = np.random.default_rng(semilla)
        self.k = k
        self.hueco = hueco
        self.lado = lado
        self.linea = linea
        self.minimo = minimo
        self.items = []                     # (z, silueta, tinta)
        self.wmax = float(max(medio(np.linspace(0, 1, 400))))

    # ---- geometría
    def lugar(self, u, x):
        """Punto(s) en u a una fracción x del medio ancho (x > 0: a la izquierda del eje)."""
        u = np.clip(np.atleast_1d(np.asarray(u, float)), 0, 1)
        p, n = _marco(self.E, u)
        w = np.asarray(self.medio(u), float)
        return p + n * (np.atleast_1d(x) * w)[:, None]

    def angulo(self, u):
        return self.E.angulo(float(np.clip(u, 0, 1)))

    def rel(self, u):
        """Ancho local relativo al máximo (0..1)."""
        return float(self.medio(np.clip(u, 0, 1))) / self.wmax

    def poner(self, z, trazo_o_forma, tinta=None, hueco=None, silueta=None):
        f = T.como_forma(trazo_o_forma)
        h = self.hueco if hueco is None else hueco
        sil = silueta if silueta is not None else (f.engrosar(h) if h else f)
        self.items.append((z, sil, f if tinta is None else tinta))

    def _x(self, x):
        """Núcleo de un solo lado: no deja que nada cruce el eje más de un poco."""
        if self.lado:
            return np.maximum(np.asarray(x) * self.lado, -0.12) * self.lado
        return x

    # ---- hebras trenzadas (lo más grande del núcleo)
    def hebras(self, n=3, ancho=(0.42, 0.62), amp=(0.3, 0.5), lam=(150, 260), cuentas=True,
               z=(0.5, 0.7), puntas=(0.0, 1.0), modo='llena', hoyos=(0.32, 0.62),
               celdas=('cuenta', 'puntal', 'fibra')):
        """`n` hebras gruesas a lo largo de todo el eje que se cruzan unas con otras (trenza
        irregular: cada una con su ritmo). En los cruces se alternan: una pasa por encima, en el
        siguiente por debajo."""
        rng, k = self.rng, self.k
        S = self.S
        ss = np.linspace(0, S, max(200, int(S / 0.6)))
        uu = ss / S
        fase0 = rng.uniform(0, 2 * math.pi)
        hs = []
        for i in range(n):
            a = rng.uniform(*amp)
            ritmo = _paseo(rng, S, 70 * k, 0.35)            # el largo de onda cambia a lo largo
            l0 = rng.uniform(*lam) * k
            fase = fase0 + 2 * math.pi * i / n + rng.uniform(-0.5, 0.5)
            th = np.cumsum(np.full_like(ss, ss[1] - ss[0]) / (l0 * (1 + ritmo(ss)))) * 2 * math.pi
            c0 = (0.5 if self.lado else 0.0) * (self.lado or 0)
            ruido = _paseo(rng, S, 40 * k, 0.1)
            x = c0 + a * np.sin(th + fase) * (0.5 if self.lado else 1.0) + ruido(ss)
            x = self._x(x)
            # ancho de la hebra: nudillos y cinturas al azar, se afila en las puntas
            w = rng.uniform(*ancho) * np.asarray(self.medio(uu))
            s_ = rng.uniform(10, 40) * k
            while s_ < S:
                amp_n = rng.uniform(0.12, 0.3) * (1 if rng.random() < 0.55 else -0.8)
                w = w * (1 + amp_n * np.exp(-((ss - s_) / (rng.uniform(5, 14) * k)) ** 2))
                s_ += rng.uniform(22, 60) * k
            u0, u1 = puntas
            c = self.lugar(uu, x)
            m = (uu >= u0) & (uu <= u1)
            c, w, us = c[m], w[m], uu[m]
            v = (us - us[0]) / max(us[-1] - us[0], 1e-9)
            punta = np.clip(v / 0.06, 0, 1) ** 0.8 * np.clip((1 - v) / 0.08, 0, 1) ** 1.2
            w = np.maximum(w * punta, 0)
            W = float(w.max())
            t = T.Trazo(c, W, (lambda vv, vs=v, ws=w / W: np.interp(vv, vs, ws)))
            hs.append((t, x[m], us))
        # tinta de cada hebra: contorno de grosor variable + cuentas y puntales adentro
        items = []
        for t, x, us in hs:
            f = t.forma()
            if modo == 'llena':
                items.append([t, f, f - self._hoyos(t, hoyos, solo_rajas=bool(self.lado)),
                              rng.uniform(*z), x, us])
                continue
            g1, g2 = self.linea
            pes = suave_al_azar(rng, (g1 + g2) / 2, g2, 6)
            lig = suave_al_azar(rng, g1, (g1 + g2) / 2, 6)
            gl, gr = (pes, lig) if rng.random() < 0.5 else (lig, pes)
            hueco_f, il, ir, a, b = interior(t, lambda u: gl(u) * k ** 0.3, lambda u: gr(u) * k ** 0.3,
                                             minimo=2.0 * k)
            tinta = f - hueco_f if not hueco_f.vacia else f
            if cuentas and not hueco_f.vacia:
                tinta = tinta | (self._celdas(t, il, ir, a, b, celdas) & hueco_f.engrosar(0.01))
            items.append([t, f, tinta, rng.uniform(*z), x, us])
        for it in items:
            self.poner(it[3], it[1], it[2])
        # cruces: en cruces alternos la hebra de atrás pasa por encima (parche local)
        for i in range(len(items)):
            for j in range(i + 1, len(items)):
                A, B = items[i], items[j]
                if A[3] > B[3]:
                    A, B = B, A                       # A queda atrás
                xa = np.interp(np.linspace(0, 1, 3000), A[5], A[4])
                xb = np.interp(np.linspace(0, 1, 3000), B[5], B[4])
                d = xa - xb
                cruces = np.nonzero(np.diff(np.sign(d)) != 0)[0]
                for q, ci in enumerate(cruces):
                    if q % 2 == 0:
                        continue
                    u = ci / 2999
                    cen = self.lugar(u, xa[ci])[0]
                    r = 1.3 * float(self.medio(u)) * (A[0].ancho / max(self.wmax, 1e-9) + 0.4)
                    D = T.circulo(cen, r)
                    sil = (A[1] & D).engrosar(self.hueco) & B[1].engrosar(self.hueco * 2)
                    if sil.vacia:
                        continue
                    self.items.append((B[3] + 0.002, sil, A[2] & D))
        self.trazos_hebras = [it[0] for it in items]
        return self.trazos_hebras

    def _hoyos(self, t, tam=(0.32, 0.62), borde=None, tope=7.0, solo_rajas=False):
        """Huecos de una hebra sólida (para restar): una cadena de óvalos de tamaños y distancias
        desiguales cerca del centro (como los agujeros de una columna), rajas largas junto a una
        orilla que cambian de lado, y de vez en cuando un par de huecos chicos encimados."""
        rng, k = self.rng, self.k
        borde = borde or 1.5 * k
        out = []
        dl, dr = t.lados()
        s = rng.uniform(3, 18) * k
        while s < t.L - 6 * k:
            u = s / t.L
            i = min(int(np.searchsorted(t.s, s)), len(t.s) - 1)
            w = dl[i] + dr[i]
            r = rng.random()
            if w < 2 * borde + 1.6 * k:
                s += 5 * k
                continue
            cen = t.c[i] + t.n[i] * (dl[i] - dr[i]) / 2
            ang = T.angulo_de(t.t[i])
            if r < 0.62 and not solo_rajas:
                hw = min(rng.uniform(*tam) * w, w - 2 * borde, tope * k)
                hl = hw * rng.uniform(1.2, 2.6)
                off = rng.uniform(-0.18, 0.18) * w
                c2 = cen + t.n[i] * off
                if rng.random() < 0.55:
                    out.append(T.burbuja(c2, hl / 2, hw / 2, ang + rng.uniform(-12, 12),
                                         irregular=0.14, semilla=int(rng.integers(1 << 30)),
                                         puntos=8))
                else:
                    out.append(T.ojal(c2, hl, hw, ang + rng.uniform(-15, 15),
                                      curva=rng.uniform(-35, 35)))
                if rng.random() < 0.25 and hw > 3.5 * k:        # hueco chico pegado al grande
                    h2 = hw * rng.uniform(0.35, 0.5)
                    c3 = c2 + _dir(ang) * (hl / 2 + h2 * 0.9 + 1.3 * k) * rng.choice([-1, 1])
                    out.append(T.ojal(c3, h2 * 2.0, h2, ang + rng.uniform(-30, 30)))
                s += hl + rng.uniform(1.6, 2.2) * k + rng.uniform(0, 1.6) * hw
            else:
                # raja larga junto a una orilla
                L = rng.uniform(2.0, 4.5) * w
                u1 = min(0.96, u + L / t.L)
                if (u1 - u) * t.L > 8 * k:
                    lado = 1 if rng.random() < 0.5 else -1
                    out.append(T.linea_interior(t, u, u1, lado * rng.uniform(0.35, 0.55),
                                                max(0.75, rng.uniform(0.8, 1.3) * k)).forma())
                s += L * rng.uniform(0.4, 0.8)
        return unir_rapido(out)

    def _celdas(self, t, il, ir, a, b, tipos=('cuenta', 'puntal', 'fibra')):
        """Lo que va dentro del hueco de una hebra, a distancias desiguales: cuentas (anillo de
        grosor desigual o cuenta llena con cuenca), puntales curvos de orilla a orilla y fibras
        sueltas a lo largo. El hueco queda partido en celdas y rajas de muchos tamaños."""
        rng, k = self.rng, self.k
        out = []
        ds = max(t.s[1] - t.s[0], 1e-6)
        s = t.s[a] + rng.uniform(2, 14) * k
        fin = t.s[b - 1]
        while s < fin - 4 * k:
            i = min(max(int(np.searchsorted(t.s, s)), a), b - 1)
            wi = il[i] + ir[i]                      # ancho del hueco ahí
            if wi < 3.2 * k:
                s += 4 * k
                continue
            cen = t.c[i] + t.n[i] * (il[i] - ir[i]) / 2
            ang = T.angulo_de(t.t[i])
            r = rng.random()
            if 'cuenta' not in tipos:
                r = 0.42 + r * 0.38 if 'fibra' not in tipos else 0.42 + r * 0.58
            if r < 0.42 and wi > 5.0 * k:
                # cuenta: óvalo alargado; anillo de grosor desigual o lleno con cuenca chica
                ry = wi / 2 - rng.uniform(0.95, 1.6) * k
                rx = ry * rng.uniform(1.0, 2.4)
                ov = T.burbuja(cen, rx, ry, ang + rng.uniform(-15, 15), irregular=0.13,
                               semilla=int(rng.integers(1 << 30)), puntos=8)
                if rng.random() < 0.55:
                    g1, g2 = rng.uniform(1.0, 1.4) * k, rng.uniform(1.8, 3.2) * k
                    if ry - (g1 + g2) / 2 > 0.9 * k:
                        sg = 1 if rng.random() < 0.5 else -1
                        c2 = cen + t.n[i] * sg * (g2 - g1) / 2
                        hu = T.burbuja(c2, rx - (g1 + g2) / 2, ry - (g1 + g2) / 2, ang,
                                       irregular=0.15, semilla=int(rng.integers(1 << 30)), puntos=7)
                        ov = ov - (hu & ov.engrosar(-0.95 * k))
                elif ry > 2.4 * k and ry - 1.4 >= 0.75:       # (en piezas chicas no cabe)
                    hr = rng.uniform(0.75, min(1.5, ry - 1.4)) * k
                    c2 = cen + _dir(ang) * rx * rng.uniform(-0.4, 0.4)
                    ov = ov - T.ojal(c2, hr * rng.uniform(2.2, 4.0), hr, ang + rng.uniform(-20, 20),
                                     curva=rng.uniform(-30, 30))
                out.append(ov)
                s += rx * 2 + rng.uniform(1.0, 9.0) * k
            elif r < 0.8:
                # puntal: barra curva de orilla a orilla (costilla interior)
                lado = 1 if rng.random() < 0.5 else -1
                p0 = t.c[i] + t.n[i] * lado * (il[i] if lado > 0 else ir[i]) * 1.15
                j = min(b - 1, i + int(rng.uniform(0.2, 1.1) * wi / ds))
                p1 = t.c[j] - t.n[j] * lado * (ir[j] if lado > 0 else il[j]) * 1.15
                d = p1 - p0
                w = rng.uniform(1.4, 2.6) * k
                pt = T.garra_a(p0, T.angulo_de(d) + rng.uniform(-35, 35), p1, w, tension=0.6,
                               vientre=rng.uniform(0.2, 0.55), raiz=0.8, p=1.0, q=1.3)
                out.append(pt.forma())
                s += rng.uniform(3, 14) * k
            else:
                # fibra suelta a lo largo del hueco (deja dos rajas a los lados)
                L = rng.uniform(1.5, 4.0) * wi
                j = min(b - 1, i + int(L / ds))
                if j - i < 10:
                    s += 5 * k
                    continue
                off = rng.uniform(-0.25, 0.25)
                cc = t.c[i:j] + t.n[i:j] * ((il[i:j] - ir[i:j]) / 2 + off * (il[i:j] + ir[i:j]) / 2)[:, None]
                w = min(rng.uniform(1.3, 2.4) * k, wi * 0.35)
                fb = T.Trazo(cc, w, P(rng.uniform(0.3, 0.6), 0, 0, 1.1, 1.6), minimo=0.0)
                out.append(asegurar(fb, 4.0 * k, self.minimo).forma())
                s += L * rng.uniform(0.5, 1.0)
        return unir_rapido(out)

    # ---- tendones sólidos delgados (entre las hebras)
    def tendones(self, n=4, largo=(60, 160), ancho=(2.6, 6.0), z=(0.1, 0.45), salen=0.35):
        rng, k = self.rng, self.k
        S = self.S
        for _ in range(int(n * S / (300 * k))):
            L = rng.uniform(*largo) * k
            s0 = rng.uniform(-0.2 * L, S - 0.5 * L)
            s1 = min(S, s0 + L)
            s0 = max(0.0, s0)
            if s1 - s0 < 20 * k or self.rel((s0 + s1) / 2 / S) < 0.3:
                continue
            ss = np.linspace(s0, s1, max(16, int((s1 - s0) / 0.8)))
            v = (ss - s0) / (s1 - s0)
            ruido = _paseo(rng, S, 35 * k, 0.25)
            x = rng.uniform(-0.75, 0.75) + ruido(ss) if not self.lado else \
                self.lado * (rng.uniform(0.15, 0.85) + ruido(ss))
            lado_s = np.sign(x[-1]) or 1
            if rng.random() < salen:                    # la punta se sale como garra
                x = x + (lado_s * rng.uniform(1.25, 1.7) - x) * _suave((v - 0.6) / 0.4)
            x = self._x(x)
            c = self.lugar(ss / S, x)
            nud = [(rng.uniform(0.2, 0.4), rng.uniform(0.2, 0.4), 0.05),
                   (rng.uniform(0.5, 0.65), -rng.uniform(0.15, 0.3), 0.07)]
            w = rng.uniform(*ancho) * k * (0.6 + 0.4 * self.rel((s0 + s1) / 2 / S))
            t = asegurar(T.Trazo(c, w, P(rng.uniform(0.3, 0.5), 0, 0, 1.2, 1.8, nudos=nud)),
                         6.0 * k, self.minimo)
            f = t.forma()
            if rng.random() < 0.35 and t.L > 40 * k:          # se desgarra: la punta se abre en dos
                b = T.brotar(t, rng.uniform(0.5, 0.7), 1 if rng.random() < 0.5 else -1,
                             t.L * rng.uniform(0.25, 0.4), giro=rng.uniform(-10, 20),
                             angulo=rng.uniform(16, 26), ancho=max(1.4 * k, t.ancho * 0.5))
                f = T.filete(f, asegurar(b, 5.0 * k, self.minimo), r=0.4 * k)
            self.poner(rng.uniform(*z), f)

    # ---- cascada de garras (lo que da la masa)
    def cascada(self, focos, paso=(5, 12), ancho=(5, 13), largo=(0.9, 2.1), abre=(16, 40),
                giro=(10, 70), radio=120, hueca=0.25, z=(0.3, 0.8), rajas=0.45, cruza=(0.0, 0.4),
                corto=None, barba=0.3, contra=0.18, salto=0.12, tension=(0.6, 1.0),
                vientre=(0.22, 0.38)):
        """Garras encimadas en cascada a lo largo del eje. Crecen ALEJÁNDOSE del foco más cercano
        (`focos` = [(u, peso)]): cerca de un foco son grandes y quedan encima; lejos, más chicas y
        debajo. Entre dos focos las cascadas se encuentran y se trenzan. Cada garra nace del otro
        lado del eje (cruza el centro), se abre hacia afuera y regresa con el flujo; unas llevan
        raja, otras van huecas (a línea) y otras con una cadena de huecos en la raíz."""
        rng, k = self.rng, self.k
        S = self.S
        corto = corto or {}
        s = rng.uniform(0, paso[1]) * k
        ultimo, racha = 0, 0
        while s < S - 4 * k:
            u = s / S
            fu, peso = min(focos, key=lambda f: abs(f[0] - u) / f[1])
            d_mm = abs(u - fu) * S
            cerca = math.exp(-d_mm / (radio * k * peso))
            hw = float(self.medio(u))
            if self.rel(u) < 0.12:
                s += paso[0] * k
                continue
            dirc = 1 if u >= fu else -1
            if rng.random() < contra and d_mm > 25 * k:
                dirc = -dirc                          # a contrapelo: rompe la espina de pescado
            if rng.random() < salto:
                s += rng.uniform(*paso) * k * 1.5      # hueco en la cascada (deja asomar lo de atrás)
                continue
            if self.lado:
                lado = self.lado
            else:
                lado = 1 if rng.random() < 0.5 else -1
                if lado == ultimo:
                    racha += 1
                    if racha >= 2:
                        lado, racha = -lado, 0
                else:
                    racha = 0
                ultimo = lado
            fl = corto.get(lado, 1.0)
            x0 = -lado * rng.uniform(*cruza) if not self.lado else lado * rng.uniform(0.0, 0.3)
            o = self.lugar(u, x0)[0]
            base = self.angulo(u) + (0 if dirc > 0 else 180)
            # la punta cae afuera de la orilla, más lejos cerca del foco
            alcance = rng.uniform(*largo) * (0.7 + 0.45 * cerca)
            xf = lado * (0.55 + 0.6 * fl * alcance / largo[1])
            uf = float(np.clip(u + dirc * rng.uniform(0.6, 1.5) * hw * alcance / S, 0, 1))
            if abs(uf - u) * S < 6 * k:
                s += paso[0] * k
                continue
            pf = self.lugar(uf, xf)[0]
            directo = T.angulo_de(pf - o)
            ab = rng.uniform(*abre) * (0.6 + 0.4 * fl)
            # sale más abierta que la línea directa y regresa con el flujo (media luna)
            a = directo - lado * dirc * ab
            w = rng.uniform(*ancho) * k * (0.5 + 0.5 * cerca) * (0.55 + 0.45 * self.rel(u))
            try:
                t = T.garra_a(o, a, pf, w, tension=rng.uniform(*tension),
                              vientre=rng.uniform(*vientre), raiz=rng.uniform(0.3, 0.6), p=1.0,
                              q=1.85, sesgo=0.35)
            except Exception:
                s += paso[0] * k
                continue
            L = t.L
            t = asegurar(t, 7.0 * k, self.minimo)
            f = t.forma()
            tinta = f
            r = rng.random()
            if r < hueca and w > 7 * k:
                g1, g2 = self.linea
                gl = suave_al_azar(rng, g1 * k ** 0.3, g2 * k ** 0.3, 3)
                gr = suave_al_azar(rng, g1 * k ** 0.3, (g1 + g2) / 2 * k ** 0.3, 3)
                hu = interior(t, gl, gr, minimo=1.6 * k)[0]
                if not hu.vacia:
                    tinta = f - hu
            elif r < hueca + rajas and w > 4.5 * k:
                u0 = rng.uniform(0.08, 0.2)
                tinta = f - raja(t, u0, u0 + rng.uniform(0.25, 0.5), max(0.7, rng.uniform(0.8, 1.2) * k),
                                 desplaz=rng.uniform(0.15, 0.3))
            elif w > 7.5 * k:
                tinta = f - self._hoyos(t, (0.3, 0.5), solo_rajas=bool(self.lado))
            if rng.random() < barba and w > 4 * k:
                bb = barbas(t, (rng.uniform(0.5, 0.72),), rng.uniform(0.25, 0.4) * L,
                            max(1.2 * k, 0.3 * w), minimo=self.minimo)
                f = T.filete(f, bb, r=0.4 * k)
                tinta = T.filete(tinta, bb, r=0.4 * k)
            zz = z[0] + (z[1] - z[0]) * cerca + rng.uniform(-0.04, 0.04)
            self.poner(zz, f, tinta)
            s += rng.uniform(*paso) * k * (1.3 - 0.5 * cerca)

    # ---- vaina: el hueso grande de cada foco
    def vaina(self, u0, tam=1.0, z=1.0, largo=2.8, ancho=0.24, garritas=(4, 6), rajas=True):
        """Hueso largo en forma de huso sobre el eje en u0 (el centro de un foco): nudillos en la
        orilla, puntas de navaja arriba y abajo, dos surcos grabados desfasados (uno largo de un
        lado, otro corto del otro) y garritas que salen de los lados a distancias distintas. Sin
        hoyos redondos: en una pieza al centro, dos o tres hoyos se leen como cara."""
        rng, k = self.rng, self.k
        hw = float(self.medio(u0))
        L = largo * hw * tam
        ua = float(np.clip(u0 - L / 2 / self.S * rng.uniform(0.85, 1.15), 0, 1))
        ub = float(np.clip(u0 + L / 2 / self.S * rng.uniform(0.85, 1.15), 0, 1))
        us = np.linspace(ua, ub, 200)
        ruido = _paseo(rng, self.S, 25 * k, 0.06)
        x = ruido(us * self.S) + (self.lado * 0.2 if self.lado else 0)
        c = self.lugar(us, x)
        nud = [(rng.uniform(0.25, 0.35), rng.uniform(0.12, 0.2), 0.05),
               (rng.uniform(0.62, 0.72), rng.uniform(0.12, 0.22), 0.05)]
        t = T.Trazo(c, 2 * hw * ancho * tam, P(rng.uniform(0.44, 0.54), 0, 0, 1.2, 1.5, nudos=nud))
        t = asegurar(t, 8.0 * k, self.minimo)
        f = t.forma()
        gs = []
        m = int(rng.integers(garritas[0], garritas[1] + 1))
        us_g = np.sort(rng.uniform(0.12, 0.85, m))
        for i in range(1, m):
            us_g[i] = max(us_g[i], us_g[i - 1] + 0.09)
        for i, uu in enumerate(us_g[us_g < 0.9]):
            lado = (1 if i % 2 == 0 else -1) * (1 if rng.random() < 0.8 else -1)
            if self.lado:
                lado = self.lado
            gs.append(T.brotar(t, float(uu), lado, rng.uniform(0.3, 0.6) * L * (1.2 - uu),
                               giro=rng.uniform(-15, 25), angulo=rng.uniform(32, 55),
                               ancho=max(2.4 * k, t.ancho_en(float(uu)) * rng.uniform(0.35, 0.5)),
                               tension=1.0, suelta=0.3))
        gs = [asegurar(g, 6.0 * k, self.minimo) for g in gs]
        sil = T.filete(f, gs, r=0.8 * k)
        tinta = sil
        if rajas:
            a1 = rng.uniform(0.1, 0.18)
            tinta = tinta - raja(t, a1, a1 + rng.uniform(0.4, 0.5), max(0.8, 1.15 * k), 0.32, 1)
            a2 = rng.uniform(0.48, 0.58)
            tinta = tinta - raja(t, a2, a2 + rng.uniform(0.22, 0.3), max(0.8, 1.0 * k), 0.34, -1)
        self.poner(z, sil, tinta)
        return t

    # ---- racimos de nudillos (bultos de hueso con rajas)
    def nudillos(self, us, tam=(0.55, 0.85), n=(3, 6), z=(0.72, 0.95), r=(0.2, 0.38)):
        """Racimos de nudillos de hueso encimados en las posiciones `us` (0..1 a lo largo del eje)
        con tamaño relativo `tam`. Cada nudillo es un bulto irregular LLENO con 1-3 rajas en forma
        de almendra (nunca un hoyo redondo grande: dos hoyos redondos juntos se leen como ojos) y
        a veces una garrita; se enciman con hueco (el de adelante corta al de atrás)."""
        rng, k = self.rng, self.k
        tams = list(tam) if np.ndim(tam) else [tam] * len(us)
        for u0, tm in zip(us, tams):
            hw = float(self.medio(u0))
            m = int(rng.integers(n[0], n[1] + 1))
            for q in range(m):
                du = rng.uniform(-1.0, 1.0) * hw * tm / self.S
                u = float(np.clip(u0 + du, 0, 1))
                x = rng.uniform(-0.5, 0.5) if not self.lado else self.lado * rng.uniform(0.15, 0.7)
                cen = self.lugar(u, x)[0]
                rx = hw * rng.uniform(*r) * tm * 1.5
                ry = rx * rng.uniform(0.42, 0.62)
                ang = self.angulo(u) + rng.uniform(-35, 35)
                f = T.burbuja(cen, rx, ry, ang, irregular=0.2, semilla=int(rng.integers(1 << 30)),
                              puntos=int(rng.integers(7, 11)),
                              pico=(ang + rng.choice([0, 180]), rx * rng.uniform(0.3, 0.6)))
                tinta = f
                hs = []
                for _ in range(int(rng.integers(1, 4))):
                    hw_ = rng.uniform(1.4, 2.8) * k
                    if min(rx, ry) < hw_ + 3.0 * k:
                        break
                    off = rng.uniform(-0.45, 0.45, 2) * (rx - hw_ * 2, ry - hw_ * 2)
                    cr, sr = math.cos(math.radians(ang)), math.sin(math.radians(ang))
                    c2 = cen + np.array([off[0] * cr - off[1] * sr, off[0] * sr + off[1] * cr])
                    hs.append(T.ojal(c2, hw_ * rng.uniform(2.2, 4.2), hw_, ang + rng.uniform(-50, 50),
                                     curva=rng.uniform(-50, 50)))
                if hs:
                    tinta = tinta - (unir_rapido(hs) & f.engrosar(-1.3 * k))
                if rng.random() < 0.6:
                    ga = ang + rng.choice([-1, 1]) * rng.uniform(50, 130)
                    gt = T.garra(cen + _dir(ga) * min(rx, ry) * 0.6, ga, rx * rng.uniform(1.0, 1.9),
                                 rng.choice([-1, 1]) * rng.uniform(40, 90), min(rx, ry) * 0.6,
                                 tension=1.2, vientre=0.2, raiz=0.8, q=1.8)
                    gt = asegurar(gt, 5.0 * k, self.minimo)
                    f = T.filete(f, gt, r=0.6 * k)
                    tinta = T.filete(tinta, gt, r=0.6 * k)
                self.poner(rng.uniform(*z), f, tinta)

    # ---- huesos con nudillo, dibujados a línea
    def huesos(self, cada=(45, 95), largo=(22, 48), ancho=(8, 15), z=(0.75, 0.95)):
        rng, k = self.rng, self.k
        S = self.S
        s = rng.uniform(0.2, 1.0) * cada[0] * k
        while s < S - 12 * k:
            u = s / S
            rel = self.rel(u)
            if rel > 0.3:
                x = rng.uniform(-0.6, 0.6) if not self.lado else self.lado * rng.uniform(0.2, 0.75)
                cen = self.lugar(u, x)[0]
                a = self.angulo(u) + rng.uniform(-40, 40)
                L = rng.uniform(*largo) * k * (0.7 + 0.3 * rel)
                w = rng.uniform(*ancho) * k * (0.7 + 0.3 * rel)
                kk = rng.uniform(-2.0, 2.0) / k
                c = T.espina_curvatura(np.zeros(2), a, L, [kk, -kk * 0.3, kk * 0.7])
                c = c - c[len(c) // 2] + cen
                nud = [(0.06, rng.uniform(0.3, 0.5), 0.06), (0.94, rng.uniform(0.25, 0.45), 0.06),
                       (rng.uniform(0.4, 0.6), -rng.uniform(0.18, 0.3), 0.16)]
                t = T.Trazo(c, w, P(0.5, 0.7, 0.65, 0.55, 0.55, nudos=nud), tapa='redonda')
                f = t.forma()
                g1, g2 = self.linea
                pes = suave_al_azar(rng, (g1 + g2) / 2, g2, 3)
                lig = suave_al_azar(rng, g1, (g1 + g2) / 2, 3)
                gl, gr = (pes, lig) if rng.random() < 0.5 else (lig, pes)
                hu = interior(t, lambda uu: gl(uu) * k ** 0.3, lambda uu: gr(uu) * k ** 0.3,
                              minimo=1.6 * k)[0]
                tinta = f - hu if not hu.vacia else f
                # garrita del nudillo
                if rng.random() < 0.6:
                    ue = rng.choice([0.08, 0.92])
                    ga = t.angulo(ue) + (180 if ue < 0.5 else 0) + rng.choice([-1, 1]) * rng.uniform(25, 60)
                    gt = T.garra(t.punto(ue), ga, w * rng.uniform(1.2, 2.2),
                                 rng.choice([-1, 1]) * rng.uniform(30, 70), w * 0.45,
                                 tension=1.2, vientre=0.2, raiz=0.8, q=1.8)
                    gt = asegurar(gt, 5.0 * k, self.minimo)
                    f = T.filete(f, gt, r=0.5 * k)
                    tinta = T.filete(tinta, gt, r=0.5 * k)
                self.poner(rng.uniform(*z), f, tinta)
            s += rng.uniform(*cada) * k

    # ---- costillas: garras curvas que nacen adentro y se salen por la orilla
    def costillas(self, cada=(18, 44), ancho=(3.0, 5.5), largo=(1.4, 2.4), z=(0.3, 0.98),
                  barre=(25, 60), corto=None):
        """corto = {lado: factor} acorta las costillas que salen hacia ese lado."""
        rng, k = self.rng, self.k
        corto = corto or {}
        S = self.S
        s = rng.uniform(*cada) * k
        while s < S - 10 * k:
            u = s / S
            hw = float(self.medio(u))
            if self.rel(u) > 0.28:
                lado = (1 if rng.random() < 0.5 else -1) if not self.lado else self.lado
                sentido = 1 if rng.random() < 0.6 else -1     # hacia abajo o hacia arriba del eje
                o = self.lugar(u, -lado * rng.uniform(0.0, 0.5) if not self.lado else lado * 0.1)[0]
                fin_u = np.clip(u + sentido * rng.uniform(0.4, 1.1) * hw / S, 0, 1)
                fl = corto.get(lado, 1.0)
                fin = self.lugar(fin_u, lado * (1 + (rng.uniform(*largo) - 1) * fl)
                                 * (0.55 if self.lado else 1))[0]
                d = fin - o
                rumbo = T.angulo_de(d) - lado * sentido * rng.uniform(*barre) * (1 if True else 0)
                w = rng.uniform(*ancho) * k * (0.6 + 0.4 * self.rel(u))
                t = T.garra_a(o, rumbo, fin, w, tension=rng.uniform(0.6, 0.9),
                              vientre=rng.uniform(0.2, 0.4), raiz=0.6, p=1.0, q=1.9, sesgo=0.3)
                t = asegurar(t, 7.0 * k, self.minimo)
                f = t.forma()
                if rng.random() < 0.45 and t.ancho > 3.2 * k:     # barba en el lado convexo
                    f = T.filete(f, barbas(t, (rng.uniform(0.55, 0.72),), rng.uniform(8, 16) * k,
                                           max(1.2 * k, t.ancho * 0.36), minimo=self.minimo),
                                 r=0.4 * k)
                self.poner(rng.uniform(*z), f)
            s += rng.uniform(*cada) * k

    # ---- fleco de espinas por la orilla
    def garras(self, cada=(16, 40), largo=(18, 55), ancho=(2.6, 6.5), z=(0.0, 0.25),
               lados=(1, -1), corto=None, abre=(30, 65)):
        """corto = {lado: (factor de largo, apertura máxima)} para el lado que da a una orilla del
        diseño (p. ej. la costura): ahí las espinas son más cortas y se pegan al flujo."""
        rng, k = self.rng, self.k
        S = self.S
        corto = corto or {}
        for lado in lados:
            if self.lado and lado != self.lado:
                continue
            fl, amax = corto.get(lado, (1.0, abre[1]))
            s = rng.uniform(0, cada[1]) * k
            while s < S - 8 * k:
                u = s / S
                rel = self.rel(u)
                if rel > 0.22:
                    o = self.lugar(u, lado * rng.uniform(0.55, 0.85))[0]
                    sentido = 1 if rng.random() < 0.65 else -1
                    base = self.angulo(u) if sentido > 0 else self.angulo(u) + 180
                    a = base - lado * sentido * rng.uniform(min(abre[0], amax - 5), amax)
                    L = rng.uniform(*largo) * k * (0.55 + 0.45 * rel) * fl
                    g = lado * sentido * rng.uniform(20, 75)
                    w = rng.uniform(*ancho) * k * (0.6 + 0.4 * rel)
                    t = T.garra(o, a, L, g, w, tension=rng.uniform(0.8, 1.5), vientre=0.22,
                                raiz=0.75, p=0.9, q=1.8)
                    self.poner(rng.uniform(*z), asegurar(t, 6.0 * k, self.minimo))
                s += rng.uniform(*cada) * k

    def capas(self):
        """(silueta, tinta) de atrás hacia adelante, por profundidad."""
        return [(s, t) for z, s, t in sorted(self.items, key=lambda it: it[0])]


def nucleo_completo(eje, medio, semilla, k=1.0, hueco=0.85, lado=None, linea=(1.3, 3.6),
                    hebras=None, tendones=None, huesos=False, costillas=None, garras=None,
                    nudillos=False, cascada=False, vainas=False, minimo=0.55):
    """Núcleo con todas sus capas (cada grupo con sus parámetros: dict, o False para omitirlo)."""
    N = Nucleo(eje, medio, semilla, k, hueco, lado, linea, minimo)
    for nom, kw in (('garras', garras), ('tendones', tendones), ('hebras', hebras),
                    ('cascada', cascada), ('costillas', costillas), ('huesos', huesos),
                    ('nudillos', nudillos)):
        if kw is not False:
            getattr(N, nom)(**(kw or {}))
    N.vainas_ = [N.vaina(**v) for v in (vainas or [])]
    return N


# ================================================================ navajas (nivel principal)

def resolver_rumbo(o, punta, giro, tension=0.8):
    """(rumbo, largo) de la clotoide de giro FIJO que sale de `o` y cae en `punta` (Newton
    amortiguado). Así se elige cuánto dobla una media luna y dónde remata."""
    o, p = np.asarray(o, float), np.asarray(punta, float)
    d = p - o
    L = float(np.hypot(*d)) * 1.1
    a = math.degrees(math.atan2(d[1], d[0])) - giro / 2

    def fin(a, L):
        return T.clotoide(o, a, L, giro, tension, paso=max(0.5, L / 400))[-1]
    for _ in range(60):
        f0 = fin(a, L) - p
        if np.hypot(*f0) < 0.05:
            break
        J = np.stack([(fin(a + 0.3, L) - p - f0) / 0.3, (fin(a, L + 0.5) - p - f0) / 0.5], 1)
        try:
            dx = np.linalg.solve(J, -f0)
        except np.linalg.LinAlgError:
            break
        k = min(1.0, 15.0 / max(np.abs(dx).max(), 1e-9))
        a += dx[0] * k
        L = max(5.0, L + dx[1] * k)
    return a, L


def navaja(raiz, punta, giro, ancho, tension=0.8, barbas_=(), largo_b=(22, 16), ancho_b=(2.6, 2.0),
           raja_=(0.08, 0.36), vientre=0.3, sesgo=0.45, q=1.9, p=0.9, raiz_w=0.3, minimo=0.55,
           lado_b=None, eco_=None):
    """Media luna principal de `raiz` (escondida en el núcleo) a `punta`, doblando `giro` grados
    (la curvatura crece hacia la punta: tensión 0.6-0.9). Lleva 2-3 barbas en el lado convexo a
    distancias desiguales, una raja grabada junto a la orilla de afuera y, si se pide, una línea
    eco fina del lado cóncavo (eco_ = (hueco ini, hueco fin, ancho, u0, u1)).
    Devuelve (trazo, forma)."""
    a, L = resolver_rumbo(raiz, punta, giro, tension)
    t = T.garra(raiz, a, L, giro, ancho, tension=tension, vientre=vientre, raiz=raiz_w, p=p, q=q,
                sesgo=sesgo)
    t = asegurar(t, 9.0, minimo)
    f = t.forma()
    if barbas_:
        f = T.filete(f, barbas(t, barbas_, largo_b, ancho_b, lado=lado_b, minimo=minimo), r=0.5)
    if raja_:
        f = f - raja(t, raja_[0], raja_[1], max(0.8, ancho * 0.045), desplaz=0.3)
    if eco_:
        h0, h1, w, u0, u1 = eco_
        e = T.paralela(t, -convexo(t, u0, u1), (h0, h1), w, u0, u1)
        f = f | asegurar(e, 6.0, minimo).forma()
    return t, f


# ================================================================ 02 pierna de jean

def p02_pierna(semilla=11):
    """Frente de la pierna derecha (la costura de afuera queda a la IZQUIERDA del dibujo).

    La masa corre pegada a la costura de afuera y tiene tres focos (muslo, rodilla, espinilla):
    en cada uno, una vaina de hueso y una ráfaga de medias lunas (principal) que barren el frente
    hacia la entrepierna y regresan, más espinas medianas (secundario) entre ellas y barbas finas.
    Muslo y rodilla pesan más; la espinilla es la ráfaga chica. Las medias lunas se enciman con
    hueco (la de la rodilla que sube pasa por encima de la del muslo que baja)."""
    caja = (-140, -455, 140, 455)
    eje = T.catmull_rom([(-96, -446), (-94, -380), (-88, -280), (-84, -150), (-80, -20),
                         (-84, 120), (-94, 260), (-98, 380), (-98, 446)])
    # medio ancho (mm) a lo largo: muslo 44, entre 30, rodilla 40, espinilla 28, bastilla 18
    medio = _pchip([0, 0.04, 0.18, 0.34, 0.51, 0.65, 0.8, 0.95, 1.0],
                   [6, 28, 46, 28, 43, 29, 27, 16, 6])
    focos = [(0.2, 1.0), (0.52, 0.9), (0.8, 0.55)]
    N = nucleo_completo(eje, medio, semilla, k=1.0, hueco=1.15, linea=(1.6, 4.2),
                        hebras=dict(n=2, ancho=(0.85, 1.05), amp=(0.18, 0.3), lam=(240, 380),
                                    modo='linea', z=(0.05, 0.1)),
                        tendones=dict(n=4, largo=(90, 200), ancho=(3.0, 6.0), z=(0.0, 0.9)),
                        cascada=dict(focos=focos, paso=(6, 12), ancho=(8, 18), largo=(0.6, 1.6),
                                     abre=(8, 34), corto={-1: 0.5}, cruza=(0.0, 0.35),
                                     tension=(0.4, 0.8), vientre=(0.3, 0.42)),
                        costillas=False,
                        garras=False,
                        nudillos=dict(us=[0.17, 0.25, 0.49, 0.56, 0.78], tam=(1.0, 0.8, 0.9, 0.8, 0.6),
                                      n=(1, 3), r=(0.14, 0.24), z=(0.45, 0.8)),
                        vainas=[dict(u0=0.2, tam=1.0), dict(u0=0.52, tam=0.95),
                                dict(u0=0.8, tam=0.75)])
    capas_ = []
    # --- secundario (5-12 mm): espinas de cada foco que abren el hueco entre sus dos medias lunas
    # y una que sube pegada a la cadera; fino (1.4-2.4 mm): púas largas sueltas en los huecos
    for r, pt, g, w, bs, lb, wb in (
            ((-88, -304), (-58, -452), -28, 10, (0.6,), 16, 1.8),         # sube a la cadera
            ((-84, -274), (96, -318), -34, 12, (0.55, 0.73), (18, 14), (2.0, 1.7)),
            ((-78, 18), (104, 22), 26, 11, (0.56, 0.75), (18, 13), (1.9, 1.6)),
            ((-92, 282), (62, 302), 28, 8, (0.6,), 14, 1.6),
            ((-94, 318), (-56, 450), 22, 7, (), 0, 0),                    # baja a la bastilla
    ):
        t, f = navaja(r, pt, g, w, tension=0.8, barbas_=bs, largo_b=lb, ancho_b=wb, raja_=None,
                      vientre=0.28, raiz_w=0.4)
        if not cabe(t, caja, 0):
            print('  espina fuera de la caja:', np.round(t.c.min(0)), np.round(t.c.max(0)))
        capas_.append(solido(f, 0.9))
    for r, pt, g in (((-80, -286), (60, -390), -40), ((-80, -240), (40, -150), 36),
                     ((-74, 30), (40, -60), -38), ((-74, 52), (40, 150), 34),
                     ((-88, 290), (20, 220), -30)):
        t, f = navaja(r, pt, g, 2.2, tension=0.9, raja_=None, vientre=0.15, raiz_w=0.6, q=1.6)
        capas_.insert(0, solido(f, 0.0))
    # --- principal: medias lunas (raíz escondida en la masa). Cada foco echa una que sube y otra
    # que baja; la que sube de un foco cruza por encima a la que baja del foco de arriba.
    L = [
        navaja((-84, -296), (100, -446), -95, 26, barbas_=(0.55, 0.68, 0.82), largo_b=(30, 22),
               ancho_b=(3.2, 2.4)),
        navaja((-84, -252), (122, 30), 85, 30, barbas_=(0.5, 0.64, 0.8), largo_b=(34, 24),
               ancho_b=(3.4, 2.6), eco_=(2.4, 6.5, 2.6, 0.3, 0.78)),
        navaja((-78, -6), (112, -280), -90, 26, barbas_=(0.57, 0.74), largo_b=(30, 22),
               ancho_b=(3.1, 2.4)),
        navaja((-78, 40), (118, 330), 95, 29, barbas_=(0.52, 0.66, 0.83), largo_b=(32, 23),
               ancho_b=(3.3, 2.5), eco_=(2.4, 6.0, 2.4, 0.3, 0.76)),
        navaja((-92, 262), (100, 120), -85, 20, barbas_=(0.58, 0.77), largo_b=(24, 18),
               ancho_b=(2.6, 2.0)),
        navaja((-92, 298), (40, 446), 80, 18, barbas_=(0.62,), largo_b=22, ancho_b=2.3),
    ]
    for t, f in L:
        if not cabe(t, caja, 0):
            print('  navaja fuera de la caja:', np.round(t.c.min(0)), np.round(t.c.max(0)))
        capas_.append(solido(f, 1.0))
    if os.environ.get('NT_SIN_NUCLEO'):
        sil = T.Trazo(eje, 1, lambda u: 2 * medio(u) / 44).forma()
        return capas(capas_ + [(sil, sil)])
    return capas(capas_ + N.capas())


def p02_piernas():
    der = p02_pierna()
    return [('02-pierna-derecha', 'Pierna de jean neo-tribal (derecha, vista de frente)', der),
            ('02-pierna-izquierda', 'Pierna de jean neo-tribal (izquierda, vista de frente)',
             ('espejo', '02-pierna-derecha'))]


# ================================================================ 01 espalda: alas de espinas

def eje_recto(y0, y1, x=0.0):
    return np.array([[x, y0], [x, y1]], float)


def espina_central(y0, y1, ancho, semilla, nudos=((0.3, 0.22), (0.62, 0.16)), garritas=(), k=1.0,
                   rajas=((0.12, 0.46), (0.55, 0.8)), w_raja=1.1):
    """Hueso-daga sobre el eje (simétrico): huso con nudillos, puntas de navaja arriba y abajo,
    garritas en pares y un surco al centro partido en dos tramos (sin hoyos: no hace cara).
    garritas = [(u, largo, ancho, angulo, giro)] del lado derecho; se reflejan."""
    nud = [(u, a, 0.045) for u, a in nudos]
    t = T.Trazo(eje_recto(y0, y1), ancho, P(0.34, 0, 0, 1.2, 1.6, nudos=nud))
    t = asegurar(t, 8.0 * k)
    gs = []
    for u, L, w, ang, g in garritas:
        b = T.brotar(t, u, -1, L, giro=g, angulo=ang, ancho=w, tension=1.0, suelta=0.3)
        gs.append(asegurar(b, 5.0 * k))
    f = T.filete(t, gs, r=0.6 * k) if gs else t.forma()
    f = T.simetrico(f)
    tinta = f
    for u0, u1 in rajas:
        ca = T.Trazo(t.tramo(u0, u1), w_raja * k, P(0.45, 0, 0, 1.3, 1.5), minimo=0.6 * k)
        tinta = tinta - ca.forma()
    return f, tinta


def ala(plumas, garras_, k=1.0, hueco=0.9, minimo=0.55):
    """Un ala (lado derecho): `plumas` = [(raíz, punta, giro, ancho, barbas, eco)] de arriba hacia
    abajo; la de arriba queda atrás y cada una tapa con hueco la orilla de la de arriba, como
    plumas encimadas. Las raíces se esconden en el núcleo. `garras_` = garras cortas de abajo."""
    capas_ = []
    for r, pt, g, w, bs, ec in plumas:
        lb = (0.3 * w + 22 * k, 0.24 * w + 15 * k)
        t, f = navaja(r, pt, g, w, barbas_=bs, largo_b=lb, ancho_b=(0.13 * w, 0.1 * w),
                      eco_=ec, raja_=(0.1, 0.36), minimo=minimo)
        capas_.append(solido(f, hueco))
    for r, pt, g, w, bs in garras_:
        t, f = navaja(r, pt, g, w, barbas_=bs, largo_b=0.9 * w + 4, ancho_b=0.17 * w, raja_=None,
                      vientre=0.28, raiz_w=0.4, minimo=minimo)
        capas_.append(solido(f, hueco))
    return capas_


def corona(y, alto, ancho, k=1.0):
    """Remate de arriba del eje: púa central alta y dos cuernos que se abren y regresan (no una
    cabeza: nada redondo ni hoyos arriba). Mitad derecha + reflejo."""
    c = T.Trazo(eje_recto(y + alto * 0.35, y - alto), ancho, P(0.3, 0.6, 0, 0.9, 1.8))
    cu = garra_s((ancho * 0.2, y + alto * 0.2), -70, (ancho * 1.5, y - alto * 0.72), ancho * 0.55,
                 tension=0.7, contra=-18, raiz_w=0.6)
    cu2 = garra_s((ancho * 0.3, y + alto * 0.3), -30, (ancho * 1.9, y - alto * 0.22), ancho * 0.32,
                  tension=0.8, raiz_w=0.6)
    f = T.filete(c, [cu, cu2], r=0.6 * k)
    return T.simetrico(f)


def p01_espalda():
    """Alas de espinas (~34 × 30 cm): un núcleo-sigilo denso sobre el eje y dos alas de seis
    navajas en abanico que suben y se abren, la más larga arriba, encimadas como plumas, con barbas;
    abajo solo dos garras cortas por lado. Se dibuja la mitad derecha y se refleja."""
    # --- ala derecha: raíces juntas dentro del núcleo, direcciones en abanico
    plumas = [
        ((10, -70), (100, -148), -92, 22, (0.55, 0.69, 0.84), (2.0, 5.0, 2.0, 0.34, 0.8)),
        ((12, -62), (146, -134), -84, 22, (0.53, 0.68, 0.83), (2.0, 4.6, 1.8, 0.36, 0.78)),
        ((14, -54), (166, -96), -76, 21, (0.56, 0.72), None),
        ((15, -46), (166, -50), -68, 19, (0.54, 0.73), None),
        ((15, -38), (150, -8), -60, 17, (0.58, 0.76), None),
        ((14, -30), (120, 24), -52, 15, (0.62,), None),
    ]
    garras_ = [((14, 48), (54, 116), 48, 11, (0.62,)),
               ((10, 76), (30, 134), 34, 8, ())]
    capas_ala = ala(plumas, garras_)
    # --- núcleo-sigilo (solo la mitad derecha; se refleja)
    medio = _pchip([0, 0.07, 0.28, 0.46, 0.6, 0.74, 0.9, 1.0], [2, 12, 32, 25, 17, 21, 10, 2])
    N = nucleo_completo(eje_recto(-150, 142), medio, 13, k=0.8, hueco=0.85, lado=1,
                        linea=(1.3, 3.4),
                        hebras=dict(n=1, ancho=(0.9, 1.05), amp=(0.15, 0.25), lam=(110, 170),
                                    modo='linea', puntas=(0.12, 1.0), celdas=('puntal',)),
                        tendones=dict(n=4, largo=(50, 110), ancho=(2.6, 5.0)),
                        cascada=dict(focos=[(0.3, 1.0), (0.74, 0.6)], paso=(5, 10), ancho=(7, 14),
                                     largo=(0.7, 1.5), abre=(10, 36), radio=70),
                        costillas=False, garras=False)
    der = capas(capas_ala + N.capas())
    todo = T.simetrico(der)
    # --- espina central y corona encima (corte de 0.9 mm)
    sil, tinta = espina_central(-128, 146, 15, 5, garritas=[(0.3, 30, 4.0, 40, 30),
                                                           (0.5, 24, 3.4, 46, 20),
                                                           (0.74, 20, 3.0, 50, -10)], k=0.9)
    cor = corona(-120, 42, 9)
    sil = sil | cor
    tinta = tinta | cor
    return (todo - sil.engrosar(0.9)) | tinta


# ================================================================ 03 manga

def p03_manga():
    """Manga (~10 × 55 cm), sin vértebras: el núcleo trenzado de hueso baja por el centro del
    brazo con tres focos (hombro, codo, antebrazo; el de arriba pesa más). Cada foco echa dos
    medias lunas: salen hacia una orilla, corren pegadas a ella y regresan con la punta hacia el
    centro; la que sube de un foco se encima (con hueco) a la que baja del foco de arriba, del
    mismo lado, y así cada tramo cambia de lado sin repetir. Arriba remata un cuerno hacia la
    costura del hombro y abajo una hoja hacia el puño."""
    caja = (-50, -276, 50, 276)
    eje = T.catmull_rom([(2, -268), (-3, -170), (3, -40), (-3, 100), (1, 200), (0, 266)])
    medio = _pchip([0, 0.05, 0.2, 0.36, 0.5, 0.64, 0.8, 0.94, 1.0],
                   [3, 15, 24, 14, 21, 13, 16, 9, 3])
    focos = [(0.2, 1.0), (0.5, 0.85), (0.8, 0.6)]
    N = nucleo_completo(eje, medio, 23, k=0.62, hueco=0.85, linea=(1.3, 3.2),
                        hebras=dict(n=2, ancho=(0.85, 1.05), amp=(0.2, 0.32), lam=(130, 210),
                                    modo='linea', z=(0.05, 0.1)),
                        tendones=dict(n=3, largo=(60, 130), ancho=(2.2, 4.2), z=(0.0, 0.9)),
                        cascada=dict(focos=focos, paso=(5, 10), ancho=(7, 14), largo=(0.7, 1.6),
                                     abre=(10, 34), cruza=(0.0, 0.35), tension=(0.4, 0.8),
                                     vientre=(0.3, 0.42), radio=90),
                        costillas=False, garras=False,
                        nudillos=dict(us=[0.15, 0.25, 0.5, 0.79], tam=(1.0, 0.8, 0.9, 0.7),
                                      n=(1, 2), r=(0.16, 0.26), z=(0.45, 0.8)),
                        vainas=[dict(u0=0.2, tam=1.0), dict(u0=0.5, tam=0.9),
                                dict(u0=0.8, tam=0.75)])
    capas_ = []
    # --- fino: púas largas sueltas detrás, en los huecos entre medias lunas
    for r, pt, g in (((2, -196), (-30, -250), 40), ((0, -120), (34, -60), -34),
                     ((0, 40), (-34, 96), 30), ((0, 128), (32, 196), -30)):
        t, f = navaja(r, pt, g, 1.8, tension=0.9, raja_=None, vientre=0.15, raiz_w=0.6, q=1.6)
        capas_.append(solido(f, 0.0))
    # --- secundario (4-7 mm): espinas que abren el hueco entre las dos medias lunas de cada foco
    for r, pt, g, w, bs in (((0, -168), (-44, -196), -30, 6.5, (0.6,)),
                            ((2, -150), (46, -138), 28, 6.0, ()),
                            ((0, 6), (44, -12), -26, 6.0, (0.62,)),
                            ((-2, 18), (-42, 34), 24, 5.0, ()),
                            ((0, 168), (-40, 180), 22, 4.6, ())):
        t, f = navaja(r, pt, g, w, tension=0.8, barbas_=bs, largo_b=11, ancho_b=1.4, raja_=None,
                      vientre=0.28, raiz_w=0.4)
        if not cabe(t, caja, 0):
            print('  espina fuera de la caja:', np.round(t.c.min(0)), np.round(t.c.max(0)))
        capas_.append(solido(f, 0.85))
    # --- principal (10-13 mm): dos medias lunas por foco; raíz escondida en el núcleo
    L = [
        navaja((-2, -178), (22, -270), -64, 11, barbas_=(0.56, 0.74), largo_b=(15, 12),
               ancho_b=(1.9, 1.5)),                                     # cuerno al hombro
        navaja((2, -150), (-18, -30), -84, 13, barbas_=(0.52, 0.66, 0.82), largo_b=(17, 13),
               ancho_b=(2.0, 1.6), eco_=(1.6, 3.6, 1.4, 0.3, 0.74)),
        navaja((2, -12), (-16, -128), 78, 12, barbas_=(0.55, 0.73), largo_b=(16, 12),
               ancho_b=(1.9, 1.5)),                                     # cruza la de arriba
        navaja((-2, 14), (14, 128), 80, 12, barbas_=(0.5, 0.67, 0.8), largo_b=(16, 12),
               ancho_b=(1.9, 1.5), eco_=(1.6, 3.4, 1.3, 0.3, 0.72)),
        navaja((-2, 150), (12, 44), -74, 10, barbas_=(0.58, 0.77), largo_b=(14, 11),
               ancho_b=(1.7, 1.4)),
        navaja((2, 176), (-8, 270), 60, 9, barbas_=(0.6,), largo_b=13, ancho_b=1.5),  # al puño
    ]
    for t, f in L:
        if not cabe(t, caja, 0):
            print('  navaja fuera de la caja:', np.round(t.c.min(0)), np.round(t.c.max(0)))
        capas_.append(solido(f, 0.9))
    return capas(capas_ + N.capas())


# ================================================================ 04 hombro: flama de espinas

def lengua(o, a, L, g, w, contra=0.0, tension=0.8, barbas_=(), largo_b=(18, 14), ancho_b=(2.2, 1.8),
           raja_=(0.08, 0.32), minimo=0.55):
    """Lengua de flama: sale de `o` con rumbo `a`, se hunde (contra, cerca de la raíz) y la punta
    lame de regreso (giro): una ese tensa. Barbas en el lado convexo, raja junto a la orilla.
    Devuelve (trazo, forma)."""
    t = T.garra(o, a, L, g, w, tension=tension, contra=contra, vientre=0.3, raiz=0.3, p=0.9, q=1.9,
                sesgo=0.4)
    t = asegurar(t, 9.0, minimo)
    f = t.forma()
    if barbas_:
        f = T.filete(f, barbas(t, barbas_, largo_b, ancho_b, minimo=minimo), r=0.5)
    if raja_:
        f = f - raja(t, raja_[0], raja_[1], max(0.8, w * 0.045), desplaz=0.3)
    return t, f


def p04_hombro():
    """Flama de espinas ASIMÉTRICA (~23 × 30 cm): nace pesada en el hombro (arriba a la izquierda) y
    se derrama manga abajo hacia la derecha. Las lenguas salen del núcleo hacia abajo y afuera, se
    hunden y lamen de regreso con la punta (ese), las del medio son las más largas; del otro lado
    solo espinas cortas. La pieza va con la costura del hombro arriba."""
    eje = T.catmull_rom([(-66, -140), (-48, -88), (-24, -26), (-2, 38), (12, 96), (18, 138)])
    medio = _pchip([0, 0.07, 0.28, 0.6, 0.85, 1], [4, 26, 29, 19, 11, 3])
    N = nucleo_completo(eje, medio, 41, k=0.8, hueco=0.85, linea=(1.3, 3.4),
                        hebras=dict(n=2, ancho=(0.75, 0.95), amp=(0.2, 0.32), lam=(120, 200),
                                    modo='linea', celdas=('puntal', 'fibra')),
                        tendones=dict(n=4, largo=(50, 120), ancho=(2.6, 5.2)),
                        cascada=dict(focos=[(0.12, 1.0)], paso=(5, 10), ancho=(7, 14),
                                     largo=(0.7, 1.6), abre=(10, 36), radio=140, corto={1: 0.6}),
                        nudillos=dict(us=[0.1, 0.22], tam=(1.0, 0.8), n=(1, 2), r=(0.16, 0.26),
                                      z=(0.5, 0.8)),
                        costillas=False, garras=False,
                        vainas=[dict(u0=0.17, tam=0.9)])
    capas_ = []
    # --- espinas cortas del lado de adelante (secundario)
    for o, a, L, g, w in (((-60, -108), 196, 46, -40, 9), ((-40, -46), 184, 40, -34, 8),
                          ((-16, 30), 172, 32, -28, 7)):
        t = asegurar(T.garra(o, a, L, g, w, tension=0.8, vientre=0.3, raiz=0.4, p=0.9, q=1.9,
                             sesgo=0.4))
        capas_.append(solido(t, 0.85))
    # --- lenguas (principal): de arriba hacia abajo; la de abajo tapa con hueco a la de arriba
    lenguas = [
        ((-50, -110), -6, 132, -60, 19, 34, (0.6, 0.78)),
        ((-40, -82), 14, 164, -82, 21, 44, (0.56, 0.7, 0.84)),
        ((-28, -50), 32, 172, -90, 21, 40, (0.55, 0.69, 0.83)),
        ((-14, -16), 50, 156, -86, 18, 30, (0.58, 0.75)),
        ((-2, 20), 64, 126, -70, 15, 22, (0.6, 0.78)),
        ((10, 56), 76, 92, -50, 12, 14, (0.62,)),
    ]
    caja = (-112, -150, 118, 150)
    for o, a, L, g, w, ct, bs in lenguas:
        t, f = lengua(o, a, L, g, w, contra=ct, barbas_=bs, largo_b=(0.3 * w + 14, 0.24 * w + 10),
                      ancho_b=(0.13 * w, 0.1 * w))
        if not cabe(t, caja, 0):
            print('  lengua fuera de la caja:', np.round(t.c.min(0)), np.round(t.c.max(0)))
        capas_.append(solido(f, 0.9))
    # --- púas finas sueltas entre las lenguas
    for o, a, L, g in (((-36, -96), -18, 104, -40), ((-24, -66), 6, 114, -50),
                       ((-10, -28), 32, 106, -56)):
        t = asegurar(T.garra(o, a, L, g, 2.0, tension=0.9, vientre=0.12, raiz=0.6, p=1.0, q=1.6))
        capas_.insert(0, solido(t, 0.0))
    return capas(capas_ + N.capas())


# ================================================================ 05 sigilo de pecho

SIGILO_MIN = (0.8, 0.7)       # trazo y hueco mínimos (mm) del sigilo: a 10 cm todo va más grueso


def p05_sigilo(semilla=3, corte=1.0):
    """Marca de pecho (~10 cm): las alas de espinas de la espalda en chico, con MENOS piezas y más
    gruesas para que se lea a 2 m: cuatro navajas por ala (la de arriba la más larga), dos garras
    abajo, un núcleo de garras encimadas y la espina central con su corona encima. Trazo mínimo
    ~0.8 mm y hueco mínimo ~0.7 mm (se revisa aparte con esos números al exportar)."""
    mn, hu = SIGILO_MIN[0] + 0.05, SIGILO_MIN[1] + 0.1
    capas_ = []
    # --- ala derecha (principal): raíces juntas dentro del núcleo, abanico hacia arriba y afuera
    plumas = [
        ((3.0, -21), (28, -46), -90, 9.0, (0.56, 0.74), (1.0, 2.3, 1.4, 0.36, 0.76)),
        ((3.6, -17), (45, -37), -80, 8.6, (0.54, 0.71), (1.0, 2.1, 1.3, 0.38, 0.74)),
        ((4.2, -13), (48, -16), -68, 7.6, (0.6,), None),
        ((4.4, -9), (41, 4), -56, 6.6, (0.64,), None),
    ]
    for r, pt, g, w, bs, ec in plumas:
        t, f = navaja(r, pt, g, w, barbas_=bs, largo_b=(10, 8), ancho_b=(1.7, 1.4),
                      raja_=(0.1, 0.38), minimo=mn, eco_=ec)
        capas_.append(solido(f, hu))
    # --- púas sueltas detrás de las plumas: asoman en los huecos entre puntas (más densidad)
    for r, pt, g, w in (((4, -18), (36, -47), -40, 3.4), ((4, -14), (48, -29), -36, 3.2),
                        ((4, -10), (47, -4), -30, 3.0), ((3, 12), (15, 44), 30, 2.8)):
        t, f = navaja(r, pt, g, w, tension=0.9, raja_=None, vientre=0.15, raiz_w=0.6, q=1.6,
                      minimo=mn)
        capas_.insert(0, solido(f, 0.0))
    # --- garras cortas hacia abajo
    for r, pt, g, w, bs in (((4, 9), (18, 33), 46, 5.2, (0.6,)), ((3, 17), (9, 40), 32, 3.8, ())):
        t, f = navaja(r, pt, g, w, barbas_=bs, largo_b=7, ancho_b=1.4, raja_=None, vientre=0.28,
                      raiz_w=0.4, minimo=mn)
        capas_.append(solido(f, hu))
    # --- núcleo (mitad derecha): garras encimadas en cascada y tendones, nada fino
    medio = _pchip([0, 0.15, 0.45, 0.75, 1.0], [1, 7.5, 11.5, 6.5, 1])
    N = nucleo_completo(eje_recto(-36, 8), medio, semilla, k=0.42, hueco=hu, lado=1,
                        linea=(1.0, 1.7), minimo=mn,
                        hebras=False,
                        tendones=dict(n=3, largo=(40, 70), ancho=(3.0, 4.4), salen=0.5),
                        cascada=dict(focos=[(0.42, 1.0)], paso=(4, 7), ancho=(9, 16),
                                     largo=(0.9, 1.6), abre=(12, 34), radio=80, hueca=0.0,
                                     rajas=0.5, barba=0.0, salto=0.08, contra=0.0),
                        costillas=False, garras=False)
    der = capas(capas_ + N.capas())
    todo = T.simetrico(der)
    # --- espina central y corona encima
    sil, tinta = espina_central(-40, 46, 5.4, 5, garritas=[(0.22, 8, 1.6, 40, 30),
                                                          (0.4, 10, 1.7, 44, 24),
                                                          (0.57, 8.5, 1.5, 48, 12),
                                                          (0.76, 7, 1.4, 52, -10)],
                                k=0.45, nudos=((0.3, 0.24), (0.48, 0.18), (0.66, 0.16)),
                                rajas=((0.14, 0.44), (0.56, 0.78)), w_raja=1.9)
    cor = corona(-36, 13, 3.0, k=0.5)
    sil = sil | cor
    tinta = tinta | cor
    return sin_hilos((todo - sil.engrosar(corte)) | tinta, SIGILO_MIN[0])


def sin_borde(inf, mascara, dpi=300):
    """Quita de un informe de revisión los «canal» de un píxel pegados a las esquinas del PNG: con
    hueco_min ≥ 0.7 mm la revisión los marca en cualquier imagen (también en un rectángulo de
    prueba), y ahí solo hay margen vacío, no dibujo."""
    alto, ancho = (np.asarray(mascara.shape, float) - 1) / dpi * 25.4
    def borde(p):
        return (p[0] == 'canal' and p[3] < 0.3 and
                (min(p[1], ancho - p[1]) < 0.3 or min(p[2], alto - p[2]) < 0.3))
    probs = [p for p in inf['problemas'] if not borde(p)]
    errores = ('cuello', 'hilo', 'canal', 'hueco_cerrado', 'mota', 'agujero')
    conteo = {}
    for p in probs:
        conteo[p[0]] = conteo.get(p[0], 0) + 1
    return dict(inf, problemas=probs, conteo=conteo,
                ok=not any(p[0] in errores for p in probs))


# trazo y hueco mínimos propios (mm) de las piezas chicas
LIMITES = {'05-sigilo': SIGILO_MIN}

PIEZAS = {
    1: ('01-espalda', 'Espalda neo-tribal: alas de espinas', p01_espalda),
    2: ('02-pierna', 'Pierna de jean neo-tribal', p02_piernas),
    3: ('03-manga', 'Manga neo-tribal', p03_manga),
    4: ('04-hombro', 'Hombro neo-tribal: flama de espinas', p04_hombro),
    5: ('05-sigilo', 'Sigilo de pecho neo-tribal', p05_sigilo),
}


def main(args):
    rapido = '--rapido' in args
    nums = [int(a) for a in args if a.isdigit()] or sorted(PIEZAS)
    for n in nums:
        nombre, titulo, fn = PIEZAS[n]
        salidas = fn()
        if not isinstance(salidas, list):
            salidas = [(nombre, titulo, salidas)]
        terminadas = {}
        for nom, tit, forma in salidas:
            if isinstance(forma, tuple) and forma[0] == 'espejo':
                forma = terminadas[forma[1]].espejo(0)       # ya viene revisada y corregida
            elif not rapido:
                # (también en el sigilo: un acabado más fuerte engruesa astillas y cierra las
                # líneas de corte entre plumas; lo que falte lo arregla el parche local de abajo)
                forma = acabado(forma)
            if rapido:
                ruta = os.path.join(os.environ.get('PREVIA', '/tmp'), nom + '-previa.png')
                caja = previa(forma, ruta, alto_px=int(os.environ.get('PREVIA_PX', 1100)))
                terminadas[nom] = forma
                print(nom, 'caja mm', caja, '->', ruta)
                continue
            for intento in range(7):
                r = T.exportar(forma, AQUI, nom, titulo=tit,
                               carpeta_revision=os.environ.get('REVISION'))
                probs = r['revision']['problemas']
                lim = LIMITES.get(nom)
                if lim:      # pieza chica: además se revisa con su trazo y hueco mínimos propios
                    r['estricta'] = sin_borde(T.revisar_impresion(r['mascara'], ancho_min=lim[0],
                                                                  hueco_min=lim[1]), r['mascara'])
                    probs = probs + r['estricta']['problemas']
                malos = [p for p in probs if p[0] in ('cuello', 'hilo', 'canal', 'hueco_cerrado')]
                if not malos or intento == 6:      # lo exportado es lo que se revisó
                    break
                print('  corrigiendo', len(malos), 'detalles de impresión…', flush=True)
                forma = tapar_poros(sin_islas(parchar(forma, malos, T.lienzo_de(forma, 2.0),
                                                      intento)))
            terminadas[nom] = forma
            print(nom, '%.1f × %.1f cm' % (r['ancho_cm'], r['alto_cm']), 'nodos', r['nodos'],
                  'revisión', 'OK' if r['revision']['ok'] else 'ERRORES', r['revision']['conteo'],
                  flush=True)
            if 'estricta' in r:
                print('   revisión estricta %.1f / %.1f mm:' % LIMITES[nom],
                      'OK' if r['estricta']['ok'] else 'ERRORES', r['estricta']['conteo'], flush=True)


if __name__ == '__main__':
    main(sys.argv[1:])
