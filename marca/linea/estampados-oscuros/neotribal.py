"""Familia NEO-TRIBAL / cyber-sigilism (piezas 01-05), una tinta, vector exacto.

01 espalda     pieza grande simétrica: núcleo denso de hueso sobre una daga (~33 × 37 cm)
02 pierna      panel largo para el frente de una pierna de jean (~27 × 92 cm) y su espejo:
               columna de vértebras en ese con tres nudos y dos barridos que cruzan la rodilla
03 manga       columna de vértebras que baja por el brazo con tres nudos (~10 × 56 cm)
04 hombro      la espalda partida: alas solo hacia el brazo, cruza la costura (~23 × 30 cm)
05 sigilo      marca de pecho, la espalda en chico (~11 × 12 cm)

Todo se dibuja con el motor `herramientas/graficos/trazos.py` (trazos con perfil de ancho que se
afilan en las puntas, uniones con filete, cruces por encima con hueco). Aquí solo viven las
ayudas de composición propias de esta familia (núcleo denso, barbas, rajas, ecos, halo de púas).

Ejecutar:
  python3 neotribal.py              todas las piezas (svg/, png/, vistas/ y revisión de impresión)
  python3 neotribal.py 1 3          solo las piezas 01 y 03
  python3 neotribal.py 1 --rapido   vista chica para iterar (no escribe archivos finales)
"""
import math
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'herramientas', 'graficos'))
import trazos as T  # noqa: E402

P = T.perfil


# ================================================================ ayudas

def convexo(t, u0=0.4, u1=0.9):
    """+1 si la orilla izquierda del trazo es la de afuera de la curva (convexa) entre u0 y u1."""
    m = (t.u >= u0) & (t.u <= u1)
    th = np.unwrap(np.arctan2(t.t[m, 1], t.t[m, 0]))
    return 1 if th[-1] - th[0] > 0 else -1


def barbas(t, us, largo, ancho, lado=None, angulo=26, giro=-7, q=1.8, r=0.45):
    """Espinas largas del lado convexo (o `lado`): salen tangentes, se abren `angulo` grados
    (20-28) y luego se doblan como su madre (giro < 0: regresan hacia la dirección del padre)."""
    if lado is None:
        lado = convexo(t, max(0.0, us[0] - 0.1), min(1.0, us[-1] + 0.08))
    bs = T.espinas(t, us, lado=lado, largo=largo, giro=giro, angulo=angulo, ancho=ancho, q=q,
                   suelta=0.3, raiz_atras=1.6)
    return [asegurar(b, 6.0) for b in bs]


def raja(t, u0, u1, ancho, desplaz=0.2, lado=None):
    """Raja grabada dentro del trazo (para restar): corre cerca de la orilla convexa."""
    if lado is None:
        lado = convexo(t, u0, u1)
    return T.linea_interior(t, u0, u1, desplaz * lado, ancho).forma()


def eco(t, hueco, ancho, u0, u1, lado=None):
    """Línea eco del lado cóncavo (o `lado`), con hueco que se abre hacia la punta."""
    if lado is None:
        lado = -convexo(t, u0, u1)
    return T.paralela(t, lado, hueco, ancho, u0, u1)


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


def acabado(forma, cierre=0.28):
    """Red de seguridad de impresión: engruesa cuellos, tapa los huecos más angostos que
    2·cierre mm (rendijas que se cerrarían solas en la tinta), llena poros y quita islas."""
    f = reforzar(forma)
    f = f.cerrar(cierre) if cierre else f
    return tapar_poros(sin_islas(f))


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


# ================================================================ dibujo de línea (el núcleo)
#
# En las referencias el núcleo NO es tinta llena con hoyos: son huesos, tendones y garras dibujados
# a LÍNEA (contorno fino con el interior oscuro), con cuentas sólidas y una media luna de sombra
# que engruesa la línea de un lado. Lo sólido queda para las garras grandes y las púas finas.
# Ese contraste (línea contra sólido) es la jerarquía.

def capas(lista, res=None):
    """Dibuja de atrás hacia adelante: cada (silueta, tinta) tapa lo que quedó detrás de su
    silueta y pone su tinta. Las líneas de atrás terminan en la orilla de la pieza de adelante.
    (Se calcula por pieza: su tinta menos las siluetas de adelante que la tocan, y al final se une
    todo de una vez; da lo mismo que ir pintando en orden, pero no se vuelve lento con cientos.)"""
    items = [(None, res)] if res is not None else []
    items += [(None if s is None else T.como_forma(s), T.como_forma(t)) for s, t in lista]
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


def masa(capas_haz, cierre=4.0, hueco=0.6):
    """Capa que tapa todo lo de atrás dentro del núcleo (la unión de los huesos con los huecos de
    entre ellos llenos): así detrás del haz solo asoma lo que sale por fuera."""
    sil = T.unir([s for s, _ in capas_haz]).cerrar(cierre)
    return (sil.engrosar(hueco) if hueco else sil, T.Forma())


def solido(t, hueco=0.6):
    """Capa sólida: tapa lo de atrás dejando un hueco de `hueco` mm alrededor (así lo que pasa
    por detrás se lee como otra capa y no se pega de lado)."""
    f = T.como_forma(t)
    return (f.engrosar(hueco) if hueco else f, f)


def talon(raiz, angulo, largo, ancho, giro=30.0, tension=1.2, nudo=0.18):
    """Garra biomecánica: raíz en bulbo con nudillo, cintura, vientre y punta de navaja larga."""
    c = T.clotoide(np.asarray(raiz, float), angulo, largo, giro, tension)
    nud = [(0.08, nudo, 0.06), (0.2, -0.12, 0.05)] if nudo else ()
    return T.Trazo(c, ancho, P(0.36, 0.55, 0.0, 0.8, 1.8, nudos=nud))


def suave_al_azar(rng, lo, hi, n=4):
    """Función de u ∈ [0, 1] que pasea suave entre lo y hi (para que un grosor cambie a lo largo
    de la pieza sin verse mecánico)."""
    vals = rng.uniform(lo, hi, n)
    return lambda u: np.clip(T._suave1d(vals, np.asarray(u, float)), lo, hi)


def interior(t, gl, gr, minimo=0.75):
    """Hueco interior de un trazo con orilla de grosor VARIABLE: gl(u) / gr(u) = grosor de la
    línea izquierda / derecha (mm). Donde el hueco quedaría más angosto que `minimo`, la pieza se
    queda sólida. Devuelve la Forma del hueco (para restar) o una Forma vacía."""
    dl, dr = t.lados()
    il = dl - gl(t.u)
    ir = dr - gr(t.u)
    ok = (il + ir) >= minimo
    if ok.sum() < 8:
        return T.Forma()
    # tramo continuo más largo
    d = np.diff(np.concatenate([[0], ok.astype(int), [0]]))
    ini, fin = np.nonzero(d == 1)[0], np.nonzero(d == -1)[0]
    k = int(np.argmax(fin - ini))
    a, b = ini[k], fin[k]
    if b - a < 8:
        return T.Forma()
    L = t.c[a:b] + t.n[a:b] * il[a:b, None]
    R = t.c[a:b] - t.n[a:b] * ir[a:b, None]
    poly = np.vstack([L, T.Trazo._arco(L[-1], R[-1], t.t[b - 1]), R[::-1],
                      T.Trazo._arco(R[0], L[0], -t.t[a])])
    return T.Forma.de_poligonos([poly])


def cuencas(t, rng, n, tam=(1.5, 4.0), borde=0.85, zona=(0.18, 0.78)):
    """1 a n huecos (cuencas) dentro de un trazo sólido: ranuras curvas que siguen al trazo, con
    panza y extremos redondos (como el canal de un hueso o la cuenca de un nudillo). Cada hueco
    mide `tam` mm de ancho y deja al menos `borde` mm de tinta a cada lado."""
    us = np.sort(rng.uniform(*zona, n))
    for i in range(1, len(us)):
        us[i] = max(us[i], us[i - 1] + 0.22)
    out = []
    dl, dr = t.lados()
    for u in us[us < zona[1] + 0.08]:
        wl, wr = np.interp(u, t.u, dl), np.interp(u, t.u, dr)
        disp = wl + wr - 2 * borde
        hw = min(rng.uniform(*tam), disp)
        if hw < tam[0]:
            continue
        hl = hw * rng.uniform(2.0, 3.6)
        du = hl / max(t.L, 1e-9)
        u0, u1 = u - du * 0.4, u + du * 0.6
        if u0 < 0.03 or u1 > 0.95:
            continue
        m = (t.u >= u0) & (t.u <= u1)
        if m.sum() < 6:
            continue
        # cabe a lo largo: el hueco se afila donde la pieza adelgaza
        wloc = dl[m] + dr[m] - 2 * borde
        off = ((dl[m] - dr[m]) / 2)[:, None]
        c = t.c[m] + t.n[m] * off
        v = np.linspace(0, 1, m.sum())
        perf = np.minimum(P(rng.uniform(0.35, 0.55), 0, 0, 1.0, 1.2)(v) * hw, np.maximum(wloc, 0))
        if perf.max() < tam[0]:
            continue
        pf = (lambda vv, pp=perf, vs=v, h=hw: np.interp(vv, vs, pp) / h)
        out.append(T.Trazo(c, hw, pf, minimo=0.6).forma())
    return out


def tinta_pieza(t, rng, solida, g=(0.7, 3.5), huecos=(1, 2), tam=(1.5, 3.2), zona=(0.12, 0.55)):
    """Tinta de una pieza del núcleo. Sólida: hueso lleno con 1-3 cuencas. A línea: orilla de
    grosor variable (gruesa de un lado, fina del otro, y cambia a lo largo)."""
    f = t.forma()
    if solida:
        nh = huecos[0] + int(rng.random() < 0.3) * (huecos[1] - huecos[0])
        hs = cuencas(t, rng, nh, tam, zona=zona)
        return f - T.unir(hs) if hs else f
    s = 1 if rng.random() < 0.5 else -1
    pesada = suave_al_azar(rng, max(g[0], (g[0] + g[1]) / 2 - 0.4), g[1])
    ligera = suave_al_azar(rng, g[0], (g[0] + g[1]) / 2)
    gl, gr = (pesada, ligera) if s > 0 else (ligera, pesada)
    hueco = interior(t, gl, gr)
    return f - hueco if not hueco.vacia else f


def tendon(centro, angulo, largo, ancho, rng):
    """Tendón / hueso largo: tubo con un nudo (cóndilo) en un extremo o en los dos, cintura y una
    ligera ese. No termina en punta de hoja: los extremos son redondos y con bulto."""
    k = rng.uniform(-1.6, 1.6)
    c = T.espina_curvatura(np.zeros(2), angulo, largo, [k, -k * 0.4, k * 0.8])
    c = c - c[len(c) // 2] + np.asarray(centro, float)
    dos = rng.random() < 0.2
    nud = [(0.05, rng.uniform(0.25, 0.45), 0.05), (0.5, -rng.uniform(0.15, 0.3), 0.2)]
    if dos:
        nud.append((0.95, rng.uniform(0.2, 0.4), 0.05))
        pf = P(0.5, 0.7, 0.75, 0.6, 0.6, nudos=nud)
    else:
        pf = P(0.3, 0.7, 0.0, 0.6, 1.6, nudos=nud)   # cóndilo en la raíz, punta afilada
    return T.Trazo(c, ancho, pf, tapa='redonda')


def ovalo(centro, rx, ry, angulo, rng):
    """Óvalo orgánico (cuenca, vértebra vista de frente, huevo)."""
    return T.burbuja(centro, rx, ry, angulo, irregular=0.08, semilla=int(rng.integers(1 << 30)),
                     puntos=8)


def tinta_ovalo(f, rx, ry, angulo, centro, rng, solida):
    """Anillo de grosor variable (más grueso del lado de la sombra) o, si es sólido, óvalo lleno
    con una cuenca chica corrida a un lado."""
    r = min(rx, ry)
    if solida:
        if r < 2.2:
            return f
        hr = rng.uniform(0.7, min(1.6, r - 1.2))
        a = rng.uniform(0, 2 * math.pi)
        off = (r - hr - 0.9) * rng.uniform(0.2, 0.8)
        cen = np.asarray(centro) + off * np.array([math.cos(a), math.sin(a)])
        return f - T.burbuja(cen, hr * rng.uniform(1.0, 1.5), hr, angulo, irregular=0.06,
                             semilla=int(rng.integers(1 << 30)), puntos=7)
    g1, g2 = rng.uniform(0.8, 1.3), rng.uniform(1.8, 3.2)
    if r - (g1 + g2) / 2 < 0.8:
        return f
    a = rng.uniform(0, 2 * math.pi)
    d = (g2 - g1) / 2
    cen = np.asarray(centro) + d * np.array([math.cos(a), math.sin(a)])
    inner = T.burbuja(cen, rx - (g1 + g2) / 2, ry - (g1 + g2) / 2, angulo, irregular=0.1,
                      semilla=int(rng.integers(1 << 30)), puntos=7)
    return f - (inner & f.engrosar(-0.75))


def haz(puntos, flujo, semilla=0, largo=(26, 52), ancho=(4, 10), dev=24, g=(0.7, 3.5),
        mezcla=(0.5, 0.3, 0.2, 0.0), solidas=0.45, orden=None, escala=None, hueco=0.6,
        alargar=None, caja=None, rizo=(120, 210), tam=(1.5, 3.2), ovalos=None, r_ovalo=(2.5, 6.0),
        garra_giro=(30, 75), zona_hueco=(0.12, 0.55), voltear=0.0):
    """Haz de piezas encimadas (el núcleo denso) con vocabulario de hueso y criatura: garras con
    nudillo, ganchos con rizo, tendones con cóndilo y óvalos (cuencas, vértebras), en proporción
    `mezcla`. ~`solidas` de las piezas son hueso lleno con cuencas; las demás van a línea con orilla
    de grosor variable (`g`, mm). ovalos(p) → probabilidad de óvalo en ese punto (p. ej. más junto
    al eje). puntos: centros (N×2); flujo(p) → ángulo (grados). Devuelve capas (silueta, tinta) de
    atrás hacia adelante (por omisión los de afuera detrás). hueco: corte negro alrededor de cada
    pieza (lo de atrás termina a esa distancia de lo de adelante: se lee frente y fondo)."""
    rng = np.random.default_rng(semilla)
    pts = np.asarray(puntos, float)
    mezcla = np.asarray(mezcla, float) / np.sum(mezcla)
    items = []
    for p in pts:
        a = flujo(p) + rng.uniform(-dev, dev)
        if rng.random() < voltear(p) if callable(voltear) else rng.random() < voltear:
            a += 180                          # piezas a contrapelo: el haz se trenza
        L = rng.uniform(*largo)
        w = rng.uniform(*ancho)
        e = escala(p) if escala is not None else 1.0
        w, L = w * e, L * (0.5 + 0.5 * e)
        if alargar is not None:
            L = L * alargar(p)
        mz = mezcla.copy()
        if ovalos is not None:
            po = ovalos(p)
            mz = np.concatenate([mz[:3] * (1 - po) / max(mz[:3].sum(), 1e-9), [po]])
        k = rng.choice(4, p=mz / mz.sum())
        s = 1 if rng.random() < 0.5 else -1
        g1, g2 = rng.uniform(*garra_giro), rng.uniform(*rizo)
        t1 = rng.uniform(1.1, 1.9)
        sol = rng.random() < solidas
        if k == 3:
            rx = rng.uniform(*r_ovalo) * (0.6 + 0.4 * e)
            ry = rx * rng.uniform(0.55, 0.85)
            f = ovalo(p, rx, ry, a, rng)
            items.append((f.engrosar(hueco) if hueco else f, tinta_ovalo(f, rx, ry, a, p, rng, sol)))
            continue
        while True:
            if k == 0:            # garra: la raíz (con nudillo) queda un poco detrás del centro
                t = talon(p - _dir(a) * L * 0.3, a, L, w, s * g1, t1)
            elif k == 1:          # gancho: sale recto y remata en rizo
                t = talon(p - _dir(a) * L * 0.25, a, L * 0.7, w * 0.9, s * g2, 2.0, 0.25)
            else:                 # tendón con cóndilo
                t = tendon(p, a, L * 0.8, w * 0.85, rng)
            if cabe(t, caja) or L < 12:
                break
            L *= 0.85
        f = t.forma()
        items.append((f.engrosar(hueco) if hueco else f,
                      tinta_pieza(t, rng, sol, g, tam=tam, zona=zona_hueco)))
    if orden is None:
        orden = np.argsort(-np.hypot(*(pts - pts.mean(0)).T) + rng.uniform(-6, 6, len(pts)))
    return [items[i] for i in orden]


# ================================================================ piezas sólidas

def garra_s(raiz, rumbo, punta, ancho, tension=0.8, vientre=0.3, q=1.9, sesgo=0.4, contra=0.0,
            raiz_w=0.35):
    """Garra / cimitarra sólida que va de `raiz` (escondida en el núcleo) a `punta`: vientre ancho
    cerca de la raíz, filo de navaja largo y cóncavo."""
    return asegurar(T.garra_a(raiz, rumbo, punta, ancho, tension=tension, contra=contra,
                              vientre=vientre, raiz=raiz_w, p=1.0, q=q, sesgo=sesgo))


def luna(a, rumbo, b, ancho, tension=0.5, vientre=0.46, p=1.5, q=1.9, sesgo=0.4, contra=0.0):
    """Media luna de dos puntas: sale de la punta `a` con rumbo `rumbo` y remata en la punta `b`.
    Las dos puntas quedan aseguradas (lo más fino que 0.55 mm no pasa de 7 mm)."""
    return asegurar(T.garra_a(a, rumbo, b, ancho, tension=tension, contra=contra, vientre=vientre,
                              raiz=0.0, p=p, q=q, sesgo=sesgo), 7.0)


def con_barbas(t, us, largo, ancho, lado=None):
    """Forma del trazo con barbas en el lado convexo, unidas con filete."""
    return T.filete(t, barbas(t, us, largo, ancho, lado), r=0.5)


def cabe(t, caja, margen=3.0):
    """¿La curva del trazo queda dentro de la caja (x0, y0, x1, y1) del diseño?"""
    if caja is None:
        return True
    x0, y0, x1, y1 = caja
    c = t.c
    return (c[:, 0].min() >= x0 + margen and c[:, 0].max() <= x1 - margen and
            c[:, 1].min() >= y0 + margen and c[:, 1].max() <= y1 - margen)


def _dif(a, b):
    return (a - b + 180) % 360 - 180


def _dir(a):
    r = math.radians(a)
    return np.array([math.cos(r), math.sin(r)])


def poisson(caja, dentro, radio, semilla=0, n=6000):
    """Puntos repartidos al azar sin amontonarse (distancia mínima `radio`, número o función)."""
    rng = np.random.default_rng(semilla)
    x0, y0, x1, y1 = caja
    c = rng.uniform((x0, y0), (x1, y1), (n, 2))
    c = c[[dentro(p) for p in c]]
    acc = []
    for p in c:
        r = radio(p) if callable(radio) else radio
        if all(np.hypot(*(p - q)) >= r for q in acc):
            acc.append(p)
    return np.array(acc)


# ================================================================ 01 espalda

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


def perfil_puntos(puntos, p=1.5, q=1.8, u_p=0.08, u_q=0.1):
    """Perfil de ancho dado por puntos (u, fracción), con puntas de navaja cóncavas en los dos
    extremos (exponentes p en la raíz y q en la punta, en los tramos u_p y u_q)."""
    us, ws = zip(*puntos)
    base = _pchip(us, ws)

    def f(u):
        u = np.asarray(u, float)
        w = base(u)
        a = np.clip(u / u_p, 0, 1) ** p
        b = np.clip((1 - u) / u_q, 0, 1) ** q
        return np.maximum(w * a * b, 0)
    return f


def daga(y0, y1, puntos, ancho, canal=None, w_canal=1.3, puntas=(1.0, 1.7, 0.02, 0.16)):
    """Hoja sobre el eje (de y0 a y1) con PANZA (perfil por puntos), punta de navaja y canal
    (raja) corto con puntas. puntas = (p, q, u_p, u_q) del afilado arriba y abajo.
    Devuelve (trazo, forma)."""
    t = T.Trazo(np.array([[0, y0], [0, y1]]), ancho, perfil_puntos(puntos, *puntas))
    t = asegurar(t, 7.0)
    f = t.forma()
    if canal:
        u0, u1 = canal
        ca = T.Trazo(t.tramo(u0, u1), w_canal, P(0.45, 0, 0, 1.3, 1.5), minimo=0.6)
        f = f - ca.forma()
    return t, f


def vertebras(espina, u0, u1, n, ancho=(10, 16, 10), hueco=(2.0, 3.6), corte=0.8, ganchos=True,
              semilla=0, sin_hueco=(), hacia=1, muesca=0.32, cintura=0.7, p_hueco=0.75, forma='v'):
    """Columna de VÉRTEBRAS sólidas a lo largo de una curva. Cada vértebra es un cuerpo en
    chevrón: arriba una muesca en V donde encaja la punta de la anterior, cintura a los lados y
    abajo una punta (apófisis) que entra en la siguiente, separadas por un corte negro de `corte`
    mm. Dos ganchos a los lados se doblan hacia la cola (hacia = +1: hacia el final de la curva).
    Una cuenca de `hueco` mm en ~p_hueco de ellas. El ancho crece y vuelve a bajar (ancho =
    (inicio, medio, fin), mm, o función de u). `n` vértebras iguales a lo largo, o una lista de
    cortes en u. forma='caja' da cuerpos rectos (puño de daga). Devuelve (silueta, tinta)."""
    rng = np.random.default_rng(semilla)
    t = T.Trazo(espina, 1.0, T.perfil_constante())
    us = np.linspace(u0, u1, n + 1) if np.isscalar(n) else np.asarray(n, float)
    n = len(us) - 1
    if hacia < 0:
        us = us[::-1]

    def wd(k):
        um = (us[k] + us[k + 1]) / 2
        v = k / max(n - 1, 1)
        return float(ancho(um)) if callable(ancho) else float(_pchip([0, 0.5, 1], ancho)(v))

    def a_global(s, nn):
        """(s a lo largo en mm, n lateral en mm) → punto."""
        s = np.asarray(s, float)
        u = np.clip(s / t.L, 0, 1)
        pts = np.array([t.punto(x) for x in u])
        nor = np.array([t.normal(x) for x in u])
        return pts + nor * np.asarray(nn, float)[:, None]

    sil, tinta = [], []
    sg = 1 if hacia > 0 else -1
    for k in range(n):
        w = wd(k)
        s0, s1 = us[k] * t.L, us[k + 1] * t.L
        s0, s1 = s0 + sg * corte / 2, s1 - sg * corte / 2
        Ls = abs(s1 - s0)
        wn = wd(k + 1) if k + 1 < n else w * 0.9
        dN = muesca * w * (0 if forma == 'caja' else 1)          # profundidad de la muesca de arriba
        dP = muesca * wn * (0 if forma == 'caja' else 1)         # largo de la punta de abajo
        if k == n - 1 and forma != 'caja':
            dP = muesca * w * 1.6
        # contorno del lado derecho (n > 0) de arriba hacia abajo, luego espejo
        ss = [s0 + sg * dN, s0, s0 + sg * 0.42 * Ls, s0 + sg * 0.78 * Ls, s1, s1 + sg * dP]
        nn = [0.0, 0.5 * w, 0.5 * w * cintura, 0.5 * w * (cintura + 0.08), 0.5 * w * 0.86, 0.0]
        if forma == 'caja':
            nn = [0.0, 0.5 * w, 0.5 * w * cintura, 0.5 * w * cintura, 0.5 * w, 0.0]
        der = T.catmull_rom(np.stack([ss, nn], 1)[1:-1], paso=0.1)
        lado_d = np.vstack([[ss[0], nn[0]], der, [ss[-1], nn[-1]]])
        lado_i = lado_d[::-1].copy()
        lado_i[:, 1] *= -1
        loc = np.vstack([lado_d, lado_i[1:-1]])
        poly = a_global(loc[:, 0], loc[:, 1])
        cuerpo = T.Forma.de_poligonos([poly])
        partes = []
        if ganchos:
            uc = np.clip((s0 + sg * 0.3 * Ls) / t.L, 0, 1)
            a = t.angulo(uc) if hacia > 0 else t.angulo(uc) + 180
            for lado in (1, -1):
                raiz = t.punto(uc) + t.normal(uc) * lado * w * 0.3
                ang = a - hacia * lado * rng.uniform(64, 80)
                g = T.garra(raiz, ang, w * rng.uniform(0.55, 0.7), hacia * lado * rng.uniform(55, 80),
                            w * 0.28, tension=1.3, vientre=0.25, raiz=0.75, p=0.9, q=1.7)
                partes.append(asegurar(g, 4.0))
        f = T.filete(cuerpo, partes, r=0.45) if partes else cuerpo
        ti = f
        if k not in sin_hueco and rng.random() < p_hueco:
            hw = min(rng.uniform(*hueco), w * cintura - 1.8)
            if hw >= 1.4:
                uc = np.clip((s0 + sg * (0.38 * Ls + dN * 0.5)) / t.L, 0, 1)
                a0 = t.angulo(uc) if hacia > 0 else t.angulo(uc) + 180
                ti = f - T.burbuja(t.punto(uc), min(Ls * 0.24, hw * 0.7), hw / 2, a0, irregular=0.06,
                                   semilla=int(rng.integers(1 << 30)), puntos=8)
        sil.append(f)
        tinta.append(ti)
    return T.unir(sil), T.unir(tinta)


def daga_completa(y_pomo=-160, y_guarda=-64, y_punta=170, ancho_hoja=20, semilla=0):
    """Daga sobre el eje apuntando abajo: pomo en púa, puño de vértebras, guarda en cruz con las
    puntas dobladas hacia la hoja, y hoja con panza (ancha bajo la guarda y afilándose en curva).
    Devuelve (silueta, tinta)."""
    th, hoja = daga(y_guarda + 3, y_punta,
                    [(0, 0.78), (0.1, 1.0), (0.24, 0.86), (0.44, 0.45), (0.7, 0.3), (1.0, 0.16)],
                    ancho_hoja, canal=(0.05, 0.36))
    # puño de vértebras (sin ganchos: se lee como puño forrado de hueso)
    y_p = y_pomo + 26
    s_p, t_p = vertebras(np.array([[0, y_guarda - 3], [0, y_p]]), 0, 1, 4, ancho=(11, 12, 10.5),
                         hueco=(1.6, 1.9), semilla=semilla, ganchos=False, corte=0.8,
                         forma='caja', p_hueco=1.0)
    # pomo: púa que sube, con dos ganchitos que bajan
    pomo = T.Trazo(np.array([[0, y_p - 1], [0, y_pomo]]), 9, P(0.25, 0.6, 0.0, 0.7, 1.7))
    pomo_g = [asegurar(T.garra((lado * 2.5, y_p - 4), -90 + lado * 60, 15, -lado * 80, 3.6,
                               tension=1.2, vientre=0.2, raiz=0.7, q=1.6), 5.0) for lado in (1, -1)]
    pomo_f = T.filete(pomo, pomo_g, r=0.5)
    # guarda en cruz: barra que se afila hacia los lados y dobla la punta hacia la hoja
    gu = [asegurar(T.garra((0, y_guarda), 90 - lado * 90, 34, lado * 46, 7.5, tension=2.2,
                           vientre=0.18, raiz=0.85, p=0.8, q=1.6), 6.0) for lado in (1, -1)]
    boss = T.Trazo(np.array([[0, y_guarda - 7], [0, y_guarda + 8]]), 11, P(0.45, 0, 0, 1.0, 1.0))
    guarda = T.filete(boss, gu, r=0.6)
    sil = T.unir(th.forma(), s_p, pomo_f, guarda)
    tinta = T.unir((hoja - guarda.engrosar(0.8)) - s_p.engrosar(0.8),
                   pomo_f - s_p.engrosar(0.8), t_p - guarda.engrosar(0.8), guarda)
    return sil, tinta


def espalda(hombro=False, escala=1.0):
    """Pieza de la espalda. Con `hombro`, las medias lunas solo salen hacia un lado (el del brazo),
    la daga es más corta y se quita la media luna de abajo: así nace la pieza del hombro.
    `escala` < 1: la pieza se reducirá después; los cortes y líneas finas se engruesan antes para
    seguir cumpliendo las reglas de impresión al tamaño final."""
    c = np.array([0.0, -44.0])

    def ancho_mitad(y):
        v = abs((y - c[1]) / 100)
        return 50 * max(0.0, 1 - v ** 1.7) ** 0.7

    def flujo(p):
        v = p - c
        rad = math.degrees(math.atan2(v[1] * 1.15, v[0] + 10))
        vert = -90.0 if v[1] < 0 else 90.0
        w = math.exp(-max(p[0], 0) / 14)
        return rad * (1 - w) + vert * w

    caja = (-180, -200, 180, 200)
    pts = poisson((0, c[1] - 100, 56, c[1] + 100), lambda p: p[0] < ancho_mitad(p[1]) - 3, 9.0,
                  semilla=7)

    def flujo_haz(p):
        # columna: las piezas corren a lo largo de la daga y se abren poco hacia afuera
        v = p - c
        base = -90.0 if v[1] < 0 else 90.0
        abre = 55 * min(1.0, max(p[0], 0) / 45) * (1 if v[1] < 0 else -1)
        return base + abre
    capas_ = []
    # --- detrás: pocas púas finas (halo), de largos muy distintos y solo en los huecos
    hal = [(-58, 118), (-24, 46), (8, 96), (30, 34), (50, 70), (70, 24), (94, 58)]
    rng = np.random.default_rng(3)
    for a, L in hal:
        o = c + _dir(a) * 42
        t = T.garra(o, a, L, (1 if _dif(flujo(o), a) > 0 else -1) * rng.uniform(14, 40),
                    rng.uniform(1.5, 2.4), tension=0.9, vientre=0.1, raiz=0.7, p=1.0, q=1.6)
        if cabe(t, caja):
            capas_.append(solido(asegurar(t), 0))
    n_halo = len(capas_)
    # --- nivel medio: garras curvas de 5-9 mm que acompañan a las medias lunas (por dentro)
    # (más cortas y más curvas que su media luna vecina: no corren paralelas a ella)
    medias = [garra_s((26, -112), -40, (58, -150), 6.5, tension=0.9),
              garra_s((34, -86), -50, (96, -108), 8.0, tension=1.0),
              garra_s((40, -44), -30, (94, -26), 7.0, tension=1.0),
              garra_s((36, -6), 2, (82, 52), 8.5, tension=0.9),
              garra_s((26, 22), 28, (58, 98), 6.5, tension=0.9),
              garra_s((14, 44), 64, (14, 118), 5.0, tension=0.8)]
    for t in medias:
        capas_.append(solido(con_barbas(t, (0.6,), 9, 1.6), 0.6))
    # --- medias lunas sólidas; las raíces salen escalonadas a lo largo de la daga (no de un punto).
    # Silueta de escudo: ancha en los hombros y cerrándose hacia la punta de la daga.
    C1 = garra_s((10, -124), -84, (48, -194), 15, tension=0.55, sesgo=0.3, contra=-26)
    C2 = garra_s((18, -98), -14, (162, -174), 15, tension=0.75)
    W = garra_s((26, -64), -20, (165, -75), 10.5, tension=0.65)
    C3 = garra_s((24, -24), 16, (130, 142), 13, tension=0.5)
    C4 = garra_s((12, 14), 46, (40, 172), 16, tension=0.32, sesgo=0.45)
    capas_.append(solido(eco(C2, (2.6, 6.0), 2.6, 0.3, 0.8)))
    capas_.append(solido(eco(C3, (2.4, 5.0), 2.2, 0.34, 0.78)))
    # barbas: 2 por media luna grande; quedan sueltas 10-16 mm (el resto nace dentro de la madre)
    capas_lunas = capas_[-2:]
    capa_c4 = None
    for t, us, L, w, sl in ((C1, (0.46, 0.64), (24, 20), (2.2, 1.9), (0.14, 0.4, 1.1)),
                            (C4, (0.46, 0.66), (26, 21), (2.3, 1.9), (0.12, 0.38, 1.1)),
                            (C2, (0.5, 0.68), (26, 21), (2.4, 2.0), (0.14, 0.42, 1.1)),
                            (C3, (0.46, 0.64), (25, 20), (2.2, 1.9), (0.14, 0.38, 1.0)),
                            (W, (0.56,), 20, 1.9, None)):
        f = con_barbas(t, us, L, w)
        if sl:
            f = f - raja(t, *sl, desplaz=0.22)
        capas_.append(solido(f, 0.8))
        capas_lunas.append(capas_[-1])
        if t is C4:
            capa_c4 = capas_[-1]
    # --- núcleo: haz denso (piezas de 4-10 mm, la mitad sólidas con cuencas)
    hz = haz(pts, flujo_haz, semilla=5, largo=(24, 50), ancho=(4, 10), solidas=0.45, caja=caja,
             voltear=lambda p: 0.4 if p[0] < 24 else 0.0, dev=20, hueco=0.6 / escala,
             g=(0.7 / escala, 3.5),
             escala=lambda p: 0.7 + 0.3 * min(1.0, max(p[0] - 4, 0) / 20))
    nucleo = [masa(hz, cierre=0.9, hueco=0.0)] + hz
    if not hombro:
        todo = T.simetrico(capas(capas_ + nucleo))
        sil, tinta = daga_completa()
    else:
        # lado del brazo: todo menos la media luna de abajo; lado del cuello: solo garras medianas
        # y núcleo (sin púas finas ni medias lunas: orilla limpia junto al cuello)
        sin_c4 = [l for l in capas_ if l is not capa_c4]
        fuera = set(id(l) for l in capas_lunas + capas_[:n_halo])
        der = capas(sin_c4 + nucleo)
        izq = capas([l for l in sin_c4 if id(l) not in fuera] + nucleo)
        mitad = lambda lado: T.Forma.de_poligonos([np.array([[0, -300], [lado * 300, -300],
                                                             [lado * 300, 300], [0, 300]], float)])
        todo = (T.simetrico(der) & mitad(1)) | (T.simetrico(izq) & mitad(-1))
        sil, tinta = daga_completa(y_punta=112)
    # --- daga encima (corte de 0.8 mm)
    return (todo - sil.engrosar(0.8)) | tinta


def p01_espalda():
    return espalda()


# ================================================================ 02 pierna de jean

def halo_nudo(n, k, angs, caja, rng, largo=(26, 58), r0=13.0, ancho=(1.4, 2.0)):
    """Púas finas que salen de un nudo, en los ángulos dados, acortadas hasta caber."""
    out = []
    for a in angs:
        o = np.asarray(n, float) + _dir(a) * r0 * k
        L = rng.uniform(*largo) * (0.6 + 0.4 * k)
        g = (1 if a % 360 < 180 else -1) * rng.uniform(14, 34)
        w = rng.uniform(*ancho)
        t = T.garra(o, a, L, g, w, tension=0.9, vientre=0.1, raiz=0.7, p=1.0, q=1.6)
        while not cabe(t, caja, 1) and L > 14:
            L *= 0.85
            t = T.garra(o, a, L, g, w, tension=0.9, vientre=0.1, raiz=0.7, p=1.0, q=1.6)
        if cabe(t, caja, 1):
            out.append(solido(asegurar(t, 7.0), 0))
    return out


def p02_pierna():
    """Frente de la pierna derecha: la columna baja en ESE (pegada a la costura de afuera arriba,
    cruza hacia la rodilla y regresa), con tres nudos de tamaños y distancias distintas. Dos barridos
    largos cruzan la rodilla por encima de lo demás."""
    caja = (-142, -470, 132, 470)
    espina = T.catmull_rom([(-112, -458), (-110, -330), (-88, -150), (-52, 40), (-76, 200),
                            (-100, 300), (-104, 452)])
    tes = T.Trazo(espina, 1.0, T.perfil_constante())
    NUDOS = [((-110, -330), 1.0), ((-52, 40), 0.7), ((-100, 300), 0.5)]

    def flujo(p):
        n, k = min(NUDOS, key=lambda nk: np.hypot(*(p - np.asarray(nk[0]))) / nk[1])
        v = p - np.asarray(n)
        return T.angulo_de(v) if np.hypot(*v) > 1e-6 else 90.0

    capas_ = []
    rng = np.random.default_rng(20)
    # --- halo de púas finas en cada nudo
    for (n, k), angs in zip(NUDOS, ((-160, -118, -76, -40, 6, 40, 128, 168),
                                    (-150, -100, -20, 14, 76, 120, 160),
                                    (-130, -60, 10, 70, 150))):
        capas_ += halo_nudo(n, k, angs, caja, rng, largo=(40, 110), r0=24)
    # --- garras medianas (6-10 mm) hacia la costura de afuera: la pieza da la vuelta a la pierna
    for r, rb, pt, w in (((-116, -344), -110, (-134, -424), 10), ((-116, -318), 118, (-134, -258), 8),
                         ((-60, 34), -150, (-134, -36), 9), ((-60, 50), 150, (-134, 112), 8),
                         ((-106, 304), 136, (-134, 352), 7)):
        t = garra_s(r, rb, pt, w, tension=0.7)
        capas_.append(solido(con_barbas(t, (0.55,), 13, 1.6), 0.8))
    # --- medias lunas de cada nudo: brazos curvos que se abren como estrella (ninguno termina en
    # el nudo siguiente ni cierra una panza con otro)
    G = [  # nudo 1 (muslo, el grande)
        (garra_s((-102, -342), 4, (48, -452), 26, tension=0.45), (0.46, 0.64), (28, 22), (2.6, 2.1)),
        (garra_s((-98, -322), 56, (124, -262), 22, tension=0.45), (0.46, 0.64), (28, 22), (2.5, 2.0)),
        (garra_s((-102, -312), 84, (52, -150), 14, tension=0.5), (0.5, 0.68), (22, 18), (2.0, 1.7)),
        # nudo 2 (rodilla)
        (garra_s((-44, 32), -2, (112, -58), 18, tension=0.45), (0.46, 0.64), (26, 20), (2.2, 1.8)),
        # nudo 3 (espinilla, el chico)
        (garra_s((-92, 294), -2, (62, 228), 14, tension=0.45), (0.48, 0.66), (24, 19), (2.0, 1.7)),
        (garra_s((-94, 310), 28, (42, 442), 13, tension=0.45), (0.5,), 20, 1.7),
    ]
    for t, us, L, w in G:
        if not cabe(t, caja, 0):
            print('  fuera de la caja:', np.round(t.c.min(0)), np.round(t.c.max(0)))
        if t.ancho >= 24:
            capas_.append(solido(eco(t, (3.0, 8.0), 3.2, 0.3, 0.82)))
        f = con_barbas(t, us, L, w)
        if t.ancho >= 16:
            f = f - raja(t, 0.12, 0.4, 1.2, desplaz=0.24)
        capas_.append(solido(f, 0.8))
    # --- núcleos en los nudos (detrás de la columna)
    for i, (n, k) in enumerate(NUDOS):
        u_n = np.argmin(np.hypot(*(espina - np.asarray(n)).T)) / (len(espina) - 1)
        hz = nudo_columna(n, k, tes.angulo(u_n), 11 + 7 * i, caja)
        capas_ += [masa(hz, cierre=0.9, hueco=0.0)] + hz
    # --- columna de vértebras: 10 mm entre nudos, hasta 16 en el nudo grande
    def ancho_v(u):
        y = tes.punto(u)[1]
        return 10 + sum(6 * k * math.exp(-((y - n[1]) / (60 * k)) ** 2) for n, k in NUDOS)

    us = cortes_vertebras(tes, 0.03, 0.95, lambda u: 0.95 * ancho_v(u))
    sv, tv = vertebras(espina, 0, 1, us, ancho=ancho_v, hueco=(2.0, 3.4), semilla=5, hacia=1,
                       p_hueco=0.6)
    capas_.append((sv.engrosar(0.8), tv))
    # --- remate arriba: la columna nace en una púa hacia la cintura
    capas_.append(solido(garra_s((-110, -436), -92, (-114, -468), 8, tension=0.5, vientre=0.2,
                                 raiz_w=0.6), 0.8))
    # --- dos barridos largos que cruzan la rodilla por encima de todo (corte de 0.8 mm)
    # (van casi paralelos, como un tajo en diagonal: no forman una X)
    S1 = luna((-130, -96), 30, (116, 176), 15, tension=0.55, sesgo=0.42, contra=-10)
    S2 = luna((-122, -6), 40, (40, 222), 10, tension=0.6, sesgo=0.4, contra=-8)
    for S, w in ((S1, 2.1), (S2, 1.7)):
        if not cabe(S, caja, 0):
            print('  barrido fuera de la caja:', np.round(S.c.min(0)), np.round(S.c.max(0)))
        capas_.append(solido(con_barbas(S, (0.5, 0.68), (24, 19), (w, w * 0.82)), 0.8))
    return capas(capas_)


def p02_piernas():
    der = p02_pierna()
    return [('02-pierna-derecha', 'Pierna de jean neo-tribal (derecha, vista de frente)', der),
            ('02-pierna-izquierda', 'Pierna de jean neo-tribal (izquierda, vista de frente)',
             ('espejo', '02-pierna-derecha'))]


# ================================================================ 03 manga

def cortes_vertebras(t, u0, u1, largo):
    """Posiciones (u) de los cortes entre vértebras: el largo de cada vértebra es largo(u) mm."""
    us = [u0]
    while us[-1] < u1:
        us.append(us[-1] + largo(us[-1]) / t.L)
    us = np.array(us)
    return u0 + (us - u0) * (u1 - u0) / (us[-1] - u0)


def nudo(centro, tam, flujo, semilla, caja, radio=7.5, R=26.0, largo=(16, 32), ancho=(4, 8.5),
         solidas=0.45):
    """Nudo del núcleo: haz denso (piezas de hueso y garra) alrededor de `centro`, de tamaño
    relativo `tam` (1.0 = el principal)."""
    if os.environ.get('NT_SIN_NUCLEO'):          # para iterar la composición rápido
        return [(T.circulo(centro, R * tam * 0.8), T.circulo(centro, R * tam * 0.8))]
    c = np.asarray(centro, float)
    Rk = R * tam
    pts = poisson((c[0] - Rk, c[1] - Rk * 1.25, c[0] + Rk, c[1] + Rk * 1.25),
                  lambda p: ((p[0] - c[0]) / Rk) ** 2 + ((p[1] - c[1]) / (Rk * 1.25)) ** 2 < 1,
                  radio * (0.75 + 0.25 * tam), semilla=semilla)
    e = 0.7 + 0.3 * tam
    return haz(pts, flujo, semilla=semilla + 1, largo=(largo[0] * e, largo[1] * e),
               ancho=(ancho[0] * e, ancho[1] * e), solidas=solidas, caja=caja, dev=26,
               tam=(2.0, 3.0))


def nudo_columna(centro, tam, eje, semilla, caja, R=(42.0, 84.0), radio=9.0, largo=(24, 50),
                 ancho=(4, 10), solidas=0.45, borde=16.0):
    """Nudo como el núcleo de la espalda: un huso de piezas que corren a lo largo de la columna
    (`eje`: ángulo de la columna en el nudo, grados) y se abren hacia afuera. R = (medio ancho,
    medio alto) para tam 1. Los puntos a menos de `borde` mm de la caja se descartan (no se
    encogen: así no quedan migajas en la orilla)."""
    if os.environ.get('NT_SIN_NUCLEO'):
        return [(T.circulo(centro, R[0] * tam * 0.8), T.circulo(centro, R[0] * tam * 0.8))]
    c = np.asarray(centro, float)
    rx, ry = R[0] * tam, R[1] * tam
    r = math.radians(eje - 90)
    cr, sr = math.cos(r), math.sin(r)

    def local(p):                      # (x a lo ancho, y a lo largo de la columna)
        d = np.asarray(p, float) - c
        return np.array([d[0] * cr + d[1] * sr, -d[0] * sr + d[1] * cr])

    def dentro(p):
        x, y = local(p)
        v = abs(y) / ry
        if v >= 1:
            return False
        if not (caja[0] + borde < p[0] < caja[2] - borde and caja[1] + borde < p[1] < caja[3] - borde):
            return False
        return abs(x) < rx * (1 - v ** 1.7) ** 0.7 - 3

    def flujo(p):
        x, y = local(p)
        base = -90.0 if y < 0 else 90.0
        abre = 55 * min(1.0, abs(x) / (45 * tam)) * (1 if y < 0 else -1)
        a = base + abre if x >= 0 else 180 - (base + abre)
        return a + (eje - 90)

    m = max(rx, ry)
    pts = poisson((c[0] - m, c[1] - m, c[0] + m, c[1] + m), dentro, radio * (0.8 + 0.2 * tam),
                  semilla=semilla)
    e = 0.75 + 0.25 * tam
    return haz(pts, flujo, semilla=semilla + 1, largo=(largo[0] * e, largo[1] * e),
               ancho=(ancho[0] * e, ancho[1] * e), solidas=solidas, caja=caja, dev=20,
               voltear=lambda p: 0.4 if abs(local(p)[0]) < 22 * tam else 0.0,
               escala=lambda p: 0.7 + 0.3 * min(1.0, max(abs(local(p)[0]) - 4, 0) / (20 * tam)))


def p03_manga():
    caja = (-50, -276, 50, 276)
    espina = T.catmull_rom([(2, -262), (-4, -150), (4, -20), (-3, 120), (2, 262)])
    tes = T.Trazo(espina, 1.0, T.perfil_constante())
    NUDOS = [((-1.5, -200), 1.0), ((1.5, 10), 0.65), ((-1, 170), 0.45)]

    def flujo(p):
        n, k = min(NUDOS, key=lambda nk: np.hypot(*(p - np.asarray(nk[0]))))
        v = p - np.asarray(n)
        return T.angulo_de(v) if np.hypot(*v) > 1e-6 else 90.0

    capas_ = []
    rng = np.random.default_rng(50)
    # --- halo de púas finas en cada nudo (más en el grande)
    for (n, k), angs in zip(NUDOS, ((-150, -128, -52, -30, 36, 58, 124, 146),
                                    (-140, -40, 40, 70, 112, 142), (-38, 44, 136, 150))):
        for a in angs:
            o = np.asarray(n) + _dir(a) * 13 * k
            L = rng.uniform(26, 58) * (0.6 + 0.4 * k)
            t = T.garra(o, a, L, (1 if a % 360 < 180 else -1) * rng.uniform(14, 34),
                        rng.uniform(1.4, 2.0), tension=0.9, vientre=0.1, raiz=0.7, p=1.0, q=1.6)
            while not cabe(t, caja, 1) and L > 14:
                L *= 0.85
                t = T.garra(o, a, L, (1 if a % 360 < 180 else -1) * 20, 1.6, tension=0.9,
                            vientre=0.1, raiz=0.7, p=1.0, q=1.6)
            if cabe(t, caja, 1):
                capas_.append(solido(asegurar(t), 0))
    # --- medias lunas que alternan de lado, del tamaño de su nudo
    G = [(garra_s((-6, -194), 128, (-16, -44), 15, tension=0.4), (0.44, 0.62), (20, 16), (2.2, 1.8)),
         (garra_s((6, -188), 40, (34, -126), 9, tension=0.6), (0.5,), 15, 1.6),
         (garra_s((5, 14), 58, (16, 148), 12, tension=0.42), (0.46, 0.64), (18, 14), (2.0, 1.7)),
         (garra_s((-5, 16), 140, (-32, 68), 7, tension=0.6), (0.5,), 13, 1.4),
         (garra_s((-5, 173), 122, (-12, 256), 8.5, tension=0.42), (0.5,), 15, 1.5),
         (garra_s((5, 176), 42, (26, 226), 5.5, tension=0.6), None, None, None)]
    for t, us, L, w in G:
        if not cabe(t, caja, 0):
            print('  fuera de la caja:', np.round(t.c.min(0)), np.round(t.c.max(0)))
        f = con_barbas(t, us, L, w) if us else t.forma()
        if t.ancho >= 12:
            f = f - raja(t, 0.12, 0.42, 1.0, desplaz=0.24)
        capas_.append(solido(f, 0.8))
    # --- arriba: un solo cuerno dominante en ese, hacia el hombro
    cu = garra_s((1, -206), -100, (-16, -274), 12, tension=0.5, contra=34, sesgo=0.3)
    capas_.append(solido(con_barbas(cu, (0.5,), 16, 1.8), 0.8))
    # --- costillas entre nudos, solo del lado libre (enfrente de cada media luna larga): rompen
    # la cadena de vértebras iguales
    for lado, ys, Ls in ((1, (-122, -96, -70), (24, 31, 26)), (-1, (70, 96, 122), (26, 31, 22))):
        for y, L in zip(ys, Ls):
            x = np.interp(y, espina[:, 1], espina[:, 0])
            t = garra_s((x + lado * 3, y), 90 - lado * 70, (x + lado * L, y + 0.75 * L), 5.0,
                        tension=0.8, vientre=0.3)
            capas_.append(solido(t, 0.8))
    # --- núcleos en los nudos (detrás de la columna)
    for i, (n, k) in enumerate(NUDOS):
        hz = nudo(n, k, flujo, 31 + 7 * i, caja)
        capas_ += [masa(hz, cierre=0.9, hueco=0.0)] + hz
    # --- columna: vértebras sólidas y continuas de 12 a 16 mm, más anchas en los nudos
    def ancho_v(u):
        y = tes.punto(u)[1]
        return 12 + sum(4 * k * math.exp(-((y - n[1]) / (34 * k)) ** 2) for n, k in NUDOS)

    def largo_v(u):
        return 0.95 * ancho_v(u)

    us = cortes_vertebras(tes, 0.04, 0.93, largo_v)
    sv, tv = vertebras(espina, 0, 1, us, ancho=ancho_v, hueco=(2.0, 3.0), semilla=3, hacia=1)
    capas_.append((sv.engrosar(0.8), tv))
    # --- remate abajo: la columna termina en hoja hacia el puño
    capas_.append(solido(garra_s((1, 232), 90, (0, 275), 7, tension=0.5, vientre=0.2, raiz_w=0.6), 0.8))
    return capas(capas_)


# ================================================================ 04 hombro

def p04_hombro(escala=0.86):
    """La espalda partida: misma daga y mismo núcleo, pero las medias lunas solo salen hacia el
    brazo y la daga es más corta. Va sobre el hombro: el pomo cae en la espalda, la punta baja al
    pecho y la costura del hombro cruza el núcleo."""
    return espalda(hombro=True, escala=escala).escalar(escala)


# ================================================================ 05 sigilo de pecho

def p05_sigilo(escala=1.18):
    """Marca chica de pecho: el mismo lenguaje que la espalda, pero con menos piezas, más gruesas,
    para que se lea a 2 m. Se dibuja a ~9 cm y se amplía `escala` veces (queda de ~11 cm): así
    los cortes del núcleo quedan de ≥ 0.75 mm y las líneas de ≥ 0.7 mm sin perder densidad."""
    c = np.array([0.0, -4.0])

    def ancho_mitad(y):
        v = abs((y - c[1]) / 26)
        return 15 * max(0.0, 1 - v ** 1.6) ** 0.75

    def flujo(p):
        v = p - c
        rad = math.degrees(math.atan2(v[1] * 1.15, v[0] + 3))
        vert = -90.0 if v[1] < 0 else 90.0
        w = math.exp(-max(p[0], 0) / 5)
        return rad * (1 - w) + vert * w

    caja = (-50, -50, 50, 50)
    pts = poisson((0, c[1] - 26, 16, c[1] + 26), lambda p: p[0] < ancho_mitad(p[1]) - 1, 5.6, semilla=3)
    capas_ = []
    # halo: ninguna púa junto a la punta de arriba de la daga
    rng = np.random.default_rng(8)
    for a, L in ((-66, 24), (-38, 15), (-12, 27), (14, 17), (38, 28), (60, 18), (84, 22), (112, 14)):
        o = c + _dir(a) * 9
        if o[0] < 2.5:
            continue
        t = T.garra(o, a, L, (1 if _dif(flujo(o), a) > 0 else -1) * rng.uniform(14, 36),
                    rng.uniform(1.1, 1.4), tension=0.9, vientre=0.1, raiz=0.7, p=1.0, q=1.6)
        capas_.append(solido(asegurar(t, 5.0, 0.6), 0))
    C1 = garra_s((4, -24), -56, (13, -45), 5.0, tension=0.45, sesgo=0.4)
    C2 = garra_s((7, -20), -8, (40, -36), 4.6, tension=0.7)
    W = garra_s((8, -10), -18, (42, -19), 3.6, tension=0.65)
    C3 = garra_s((8, 2), 16, (36, 30), 4.2, tension=0.5)
    C4 = garra_s((4, 6), 50, (11, 45), 5.0, tension=0.35, sesgo=0.45)
    # una sola barba (6 mm sueltos) en C1 y en C4; C2, C3 y W quedan limpias
    capas_.append(solido(con_barbas(C1, (0.5,), 10.5, 1.25), 0.75))
    capas_.append(solido(con_barbas(C4, (0.55,), 10.5, 1.2), 0.75))
    for t in (C2, C3, W):
        capas_.append(solido(t, 0.75))
    hz = haz(pts, flujo, semilla=4, largo=(9, 17), ancho=(3.6, 5.6), g=(0.66, 1.8), hueco=0.66,
             solidas=0.6, tam=(1.0, 1.4), garra_giro=(20, 55), mezcla=(0.6, 0.2, 0.2, 0), caja=caja,
                    escala=lambda p: 0.7 + 0.3 * min(1.0, max(p[0] - 1, 0) / 8))
    capas_ += [masa(hz, cierre=0.8, hueco=0.0)] + hz
    der = capas(capas_)
    todo = T.simetrico(der)
    # daga con panza (ancha arriba del centro y afilándose en curva), canal corto y guarda chica
    th, hoja = daga(-46, 46, [(0, 0.5), (0.22, 0.8), (0.36, 1.0), (0.5, 0.82), (0.66, 0.55),
                              (0.85, 0.42), (1.0, 0.3)], 7.0, canal=(0.25, 0.55), w_canal=0.95,
                    puntas=(1.5, 1.7, 0.14, 0.18))
    gu = [asegurar(T.garra((0, -20), 90 - lado * 90, 9.5, lado * 50, 2.6, tension=2.0, vientre=0.2,
                           raiz=0.85, p=0.8, q=1.6), 3.0, 0.6) for lado in (1, -1)]
    guarda = T.unir(gu)
    sil = th.forma() | guarda
    hoja = (hoja - guarda.engrosar(0.66)) | guarda
    return ((todo - sil.engrosar(0.66)) | hoja).escalar(escala)


PIEZAS = {
    1: ('01-espalda', 'Espalda neo-tribal', p01_espalda),
    2: ('02-pierna', 'Pierna de jean neo-tribal', p02_piernas),
    3: ('03-manga', 'Manga neo-tribal', p03_manga),
    4: ('04-hombro', 'Hombro y pecho neo-tribal', p04_hombro),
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
                forma = acabado(forma)
            if rapido:
                ruta = os.path.join(os.environ.get('PREVIA', '/tmp'), nom + '-previa.png')
                caja = previa(forma, ruta)
                terminadas[nom] = forma
                print(nom, 'caja mm', caja, '->', ruta)
                continue
            for intento in range(7):
                r = T.exportar(forma, AQUI, nom, titulo=tit,
                               carpeta_revision=os.environ.get('REVISION'))
                malos = [p for p in r['revision']['problemas']
                         if p[0] in ('cuello', 'hilo', 'canal', 'hueco_cerrado')]
                if not malos or intento == 6:      # lo exportado es lo que se revisó
                    break
                print('  corrigiendo', len(malos), 'detalles de impresión…', flush=True)
                forma = tapar_poros(sin_islas(parchar(forma, malos, T.lienzo_de(forma, 2.0),
                                                      intento)))
            terminadas[nom] = forma
            print(nom, '%.1f × %.1f cm' % (r['ancho_cm'], r['alto_cm']), 'nodos', r['nodos'],
                  'revisión', 'OK' if r['revision']['ok'] else 'ERRORES', r['revision']['conteo'],
                  flush=True)


if __name__ == '__main__':
    main(sys.argv[1:])
