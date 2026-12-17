"""11-15 · Familia FILIGRANA GÓTICA (una tinta): espada de espalda, collar, cruz de pecho, tira de
manga y panel de flor de lis.

Ornamento gótico dibujado como vector exacto con el motor `herramientas/graficos/trazos.py`.

Segunda vuelta (revisión de dirección de arte): la filigrana de la primera versión se veía
«peluda» (muchas púas chicas con gancho, orillas con grumos y rayitas recortadas). Regla nueva
para toda la familia (ver «filigrana LIMPIA» más abajo):
- enredaderas LISAS que se afilan con tensión, sin venas recortadas ni rayitas;
- POCAS espinas GRANDES y filosas (`espina_limpia`): 3-5 por tramo, de 4-12 mm, curvas hacia la
  punta del tallo, solo en el lado convexo y a distancias desiguales;
- remates en VOLUTA que termina en punta de aguja (`vid`, `secundaria`), puestos a mano donde
  importa la composición, y pocos rellenos automáticos (solo huecos grandes, anchos ≥ 2.3 mm);
- más masa y entrelazado junto al centro de cada pieza, menos hacia la orilla.
Piezas: 11 espada con gloria y escudo de filigrana; 12 collar (cadena de espinas con colgantes y
dije); 13 cruz de navajas con corona trenzada y anillo de espinas; 14 tira de manga; 15 (nueva)
panel de manga/costado con flor de lis gótica propia en un marco de mandorla de espinas.
El volumen de metal sale de ACHURADO en un bisel (líneas de 0.85 mm con huecos de 0.9 mm).
Mínimos de impresión (serigrafía plastisol): líneas y huecos ≥ 0.9 mm salvo puntas afiladas a
propósito; antes de exportar, `limpiar_impresion` cierra rendijas de menos de 0.8 mm, quita
hilos sueltos y engruesa cuellos; `exportar` revisa 0.5 mm de línea, 0.5 mm de hueco y motas.

Ejecutar:  python3 filigrana.py              (todas: 11 12 13 14 15 y la hoja de contacto)
           python3 filigrana.py 11 15        (solo esas)
           python3 filigrana.py 11 --rapido  (vista chica en $FILIGRANA_TMP o /tmp, sin archivos finales)
           python3 filigrana.py --hoja       (solo la hoja de contacto, con los PNG ya hechos)
"""
import math
import os
import sys

import numpy as np
import shapely
from shapely.geometry import LineString, Point, Polygon

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'herramientas', 'graficos'))
import trazos as T  # noqa: E402

P = T.perfil
GRAB = 0.9           # mm: ancho mínimo de venas y rajas (la plastisol se abre ~0.1 mm por orilla)
HUECO = 0.9          # mm: hueco entre capas y en los cruces
TINTA_MIN = 0.9      # mm: tinta mínima que debe quedar junto a una vena


# ================================================================ curvas de rizo y gancho

def espiral(origen, angulo, largo, vueltas=0.7, sentido=1, crec=3.2, paso=T.PASO):
    """Curva que dobla cada vez más: curvatura ∝ exp(crec·u). Con pocas vueltas (0.3-0.8) y crec
    alto (3-4) sale casi recta y remata en GANCHO de hoz; con más vueltas se enrosca."""
    n = max(32, int(largo / paso))
    u = np.linspace(0, 1, n + 1)
    g = (np.exp(crec * u) - 1) / (np.exp(crec) - 1)
    th = math.radians(angulo) + sentido * math.radians(360 * vueltas) * g
    return T._integrar(np.array(origen, float), th, largo)


def perfil_gancho(crec, vientre=0.16, raiz=0.3, q=1.9, caida=0.55, p=1.0, punta=0.3):
    """Ancho de un gancho: sube hasta el vientre, baja suave mientras la curva se cierra y en el
    último `punta` del largo se afila en navaja cóncava (q ≈ 1.9)."""
    def f(u):
        u = np.asarray(u, float)
        sube = np.where(u < vientre, raiz + (1 - raiz) * T._h(np.clip(u / max(vientre, 1e-6), 0, 1), p), 1.0)
        baja = np.exp(-crec * caida * np.clip(u - vientre, 0, None))
        x = np.clip((1 - u) / punta, 0, 1)
        return sube * baja * T._h(x, q)
    return f


def gancho(origen, angulo, largo, ancho, vueltas=0.6, sentido=1, crec=3.2, vientre=0.16, raiz=0.3,
           caida=0.55, sesgo=0.2, q=1.9, punta=0.3, p=1.0):
    """Trazo que sale con `angulo`, dobla cada vez más y termina en gancho de navaja."""
    c = espiral(origen, angulo, largo, vueltas, sentido, crec)
    return T.Trazo(c, ancho, perfil_gancho(crec, vientre, raiz, q, caida, p=p, punta=punta), sesgo=-sentido * sesgo)


def brotar_gancho(padre, u, lado=1, largo=30.0, ancho=None, vueltas=0.5, crec=3.2, angulo=26.0,
                  suelta=0.25, sentido=None, raiz_atras=0.8, vientre=0.1, caida=0.5, q=1.9, sesgo=0.0):
    """Gancho que NACE TANGENTE de `padre` (sin costura) y luego dobla hasta la punta de navaja.
    sentido: hacia dónde dobla (+1 reloj). Por omisión se aleja del padre (−lado)."""
    if sentido is None:
        sentido = -lado
    wp = padre.ancho_en(u)
    if ancho is None:
        ancho = max(0.75 * wp, 0.8)
    du = raiz_atras * ancho / max(padre.L, 1e-9)
    u0 = max(0.0, u - du)
    base = padre.borde(u0, lado) - lado * padre.normal(u0) * (ancho / 2) * 0.97
    n = max(32, int(largo / T.PASO))
    v = np.linspace(0, 1, n + 1)
    g = (np.exp(crec * v) - 1) / (np.exp(crec) - 1)
    th = (math.radians(padre.angulo(u0)) - lado * math.radians(angulo) * T._suave_escalon(v / max(suelta, 1e-3))
          + sentido * math.radians(360 * vueltas) * g)
    c = T._integrar(np.asarray(base, float), th, largo)
    return T.Trazo(c, ancho, perfil_gancho(crec, vientre, 1.0, q, caida), sesgo=-sentido * sesgo)


def lado_convexo(t, u0=0.3, u1=0.7):
    """+1 si la orilla izquierda es la de afuera de la curva entre u0 y u1, si no −1."""
    m = (t.u >= u0) & (t.u <= u1)
    th = np.unwrap(np.arctan2(t.t[m, 1], t.t[m, 0]))
    return 1 if th[-1] - th[0] > 0 else -1


# ================================================================ detalle: barbas, púas, venas

def barbas(t, us=(0.58, 0.70, 0.81), largos=(18, 15, 12), lado=None, angulo=30.0, giro=-10.0,
           ancho_rel=0.5, ancho_min=1.3, q=1.9):
    """Barbas: espinas largas que salen del lado convexo a ~30° y siguen la curva (giro < 0
    las regresa hacia la dirección del padre). Nunca a la misma distancia entre sí."""
    out = []
    for u, L in zip(us, largos):
        s = lado if lado is not None else lado_convexo(t, max(0, u - 0.1), min(1, u + 0.1))
        w = max(ancho_min, t.ancho_en(u) * ancho_rel)
        out.append(T.brotar(t, u, s, L, giro=giro, angulo=angulo, ancho=w, tension=1.0, suelta=0.28,
                            vientre=0.08, q=q))
    return out


TAM_PUAS = ((1.9, 2.5), (3.0, 3.8), (4.6, 5.8))     # espinas de rosal en 3 tamaños (mm)


def puas(t, us, lado=None, tam=None, angulo=54, curva=-14, q=1.9, ancho_rel=0.6, semilla=0):
    """Púas de rosal en la orilla `lado` (por omisión la convexa) de `t`, apuntando a la punta.
    tam: lista de largos (mm) o None = mezcla de los 3 tamaños según el ancho del trazo."""
    rng = np.random.default_rng(semilla)
    out = []
    for i, u in enumerate(us):
        s = lado if lado is not None else lado_convexo(t, max(0, u - 0.08), min(1, u + 0.08))
        w = t.ancho_en(u)
        if tam is not None:
            L = tam[i % len(tam)]
        else:
            k = 2 if w > 7 and rng.random() < 0.45 else (1 if w > 3.5 and rng.random() < 0.6 else 0)
            L = rng.uniform(*TAM_PUAS[k])
        out.append(T.pua(t, u, s, L, angulo, ancho=max(1.0, min(w * ancho_rel, L * 0.62)), curva=curva, q=q))
    return out


def venas(t, us=(0.22, 0.4), largos=(13, 8), desplaz=(0.38, 0.5), lado=None, ancho=1.15):
    """Venas cortas y afiladas (espacio negativo, para RESTAR) del lado convexo del trazo `t`, a
    distancias distintas de la orilla. Terminan en 0.65 mm redondos (un hueco a cero se tapa)."""
    out = []
    dl, dr = t.lados()
    for u, L, d in zip(us, largos, desplaz):
        s = lado if lado is not None else lado_convexo(t, max(0, u - 0.05), min(1, u + 0.15))
        u1 = min(0.95, u + L / max(t.L, 1e-9))
        m = (t.u >= u) & (t.u <= u1)
        if m.sum() < 8:
            continue
        v = (t.u[m] - u) / max(u1 - u, 1e-9)
        lad = (dl if s > 0 else dr)[m]
        off = lad * d * (1 - 0.35 * v)                     # se acerca al eje: no corre paralela
        c = t.c[m] + s * t.n[m] * off[:, None]
        out.append(T.Trazo(c, ancho, P(0.32, 0.0, 0.0, 1.1, 1.5), minimo=0.65).forma())
    return T.unir(out)


def cortar(pos, cortes, tinta=TINTA_MIN):
    """Resta `cortes` de `pos` solo donde quedan a ≥ `tinta` mm de toda orilla de la tinta (así una
    vena nunca deja un hilo). Lo que queda más angosto que 0.6 mm se quita."""
    pos = T.como_forma(pos)
    cortes = T.como_forma(cortes)
    if cortes.vacia:
        return pos
    ok = (cortes & pos.engrosar(-tinta)).abrir(0.3)
    return pos - ok


def tronco(origen, angulo, largo, ancho, vueltas=0.68, sentido=1, crec=3.0, vientre=0.14, raiz=0.4,
           caida=0.5, sesgo=0.22, barb=((0.58, 18), (0.70, 15), (0.81, 12)), n_puas=4, vena=True,
           semilla=0, ancho_barba=0.45):
    """Tronco de filigrana: hoz grande con tensión (dobla cada vez más y remata en gancho de
    navaja), barbas largas en el lado convexo, púas de 3 tamaños y 2 venas cortas.
    Devuelve (forma, cortes, trazo)."""
    t = gancho(origen, angulo, largo, ancho, vueltas=vueltas, sentido=sentido, crec=crec, vientre=vientre,
               raiz=raiz, caida=caida, sesgo=sesgo)
    ramas = []
    if barb:
        ramas += barbas(t, [u for u, _ in barb], [L for _, L in barb], ancho_rel=ancho_barba)
    if n_puas:
        rng = np.random.default_rng(semilla)
        us = np.sort(rng.uniform(0.18, 0.5, n_puas))
        for i in range(1, len(us)):
            us[i] = max(us[i], us[i - 1] + 0.06)
        ramas += puas(t, us[us < 0.55], semilla=semilla)
    f = filete_local(t, ramas, r=0.8)
    cortes = venas(t) if vena and ancho >= 6 else T.Forma()
    return f, cortes, t


def espina_gancho(puntos, giro=150.0, largo_gancho=30.0, crec=2.0):
    """Guía de tronco dibujada a mano: curva suave por `puntos` (Catmull-Rom) que remata en un
    gancho de `giro`° (signo = sentido; + reloj) cuya curvatura crece hacia la punta.
    Devuelve (curva, u_gancho) con u_gancho = dónde empieza el gancho (0..1)."""
    c = T.catmull_rom(puntos)
    if not giro:
        return c, 1.0
    tg = c[-1] - c[-6]
    cola = espiral(c[-1], T.angulo_de(tg), largo_gancho, abs(giro) / 360.0, 1 if giro > 0 else -1, crec)
    L1 = T.largo(c)
    return np.vstack([c, cola[1:]]), L1 / (L1 + largo_gancho)


def perfil_tronco(u_g, vientre=0.2, raiz=0.75, medio=0.55, q=1.7, p=1.0):
    """Ancho de un tronco: sube hasta el vientre, baja parejo hasta `medio` donde empieza el
    gancho (u_g) y ahí se afila en navaja (q)."""
    def f(u):
        u = np.asarray(u, float)
        sube = raiz + (1 - raiz) * T._h(np.clip(u / max(vientre, 1e-6), 0, 1), p)
        x = np.clip((u - vientre) / max(u_g - vientre, 1e-6), 0, 1)
        cuerpo = 1 - (1 - medio) * x ** 1.2
        y = np.clip((1 - u) / max(1 - u_g, 1e-6), 0, 1)
        return np.where(u < vientre, sube, np.where(u < u_g, cuerpo, medio * T._h(y, q)))
    return f


def tronco_guia(guia, ancho, vientre=0.2, raiz=0.75, medio=0.55, q=1.7, sesgo=0.18, barb=None, n_puas=4,
                vena=True, semilla=0, ancho_barba=0.45, filete=0.9):
    """Tronco sobre una guía dibujada a mano (`espina_gancho` → (curva, u_gancho)): cuerpo que se
    afina parejo y remata en gancho de navaja, con barbas en el lado convexo, púas de 3 tamaños y
    2 venas cortas. Devuelve (forma, cortes, trazo)."""
    c, u_g = guia
    t = T.Trazo(c, ancho, perfil_tronco(u_g, vientre, raiz, medio, q), sesgo=sesgo * -lado_convexo_guia(c))
    ramas = []
    if barb:
        ramas += barbas(t, [u for u, _ in barb], [L for _, L in barb], ancho_rel=ancho_barba)
    if n_puas:
        rng = np.random.default_rng(semilla)
        us = np.sort(rng.uniform(0.15, 0.55, n_puas))
        for i in range(1, len(us)):
            us[i] = max(us[i], us[i - 1] + 0.06)
        ramas += puas(t, us[us < 0.6], semilla=semilla)
    f = filete_local(t, ramas, r=filete)
    cortes = venas(t) if vena and ancho >= 6 else T.Forma()
    return f, cortes, t


def lado_convexo_guia(c):
    th = np.unwrap(np.arctan2(*np.diff(c, axis=0)[:, ::-1].T))
    return 1 if th[-1] - th[0] > 0 else -1


# ================================================================ filigrana LIMPIA (segunda vuelta)
# La primera versión se veía «peluda» (como oruga): demasiadas púas chicas con gancho, orilla con
# grumos y rayitas recortadas dentro de las enredaderas. Regla nueva para toda la familia:
# - enredaderas lisas que se afilan con tensión, SIN venas recortadas;
# - POCAS espinas GRANDES y filosas: 3-5 por tramo, de 4-12 mm, curvas hacia la punta del tallo,
#   solo en el lado convexo y a distancias desiguales;
# - remates en VOLUTA que termina en punta de aguja;
# - más masa y entrelazado junto al centro de la pieza y menos hacia la orilla.

def espina_limpia(t, u, lado, largo, ancho=None, angulo=46.0, curva=26.0, q=1.85):
    """Espina de rosal limpia sobre el trazo `t`: nace escondida en el eje del padre, sale por la
    orilla `lado` a `angulo`° y se curva `curva`° hacia la punta del padre (garra). Base ancha con
    flancos cóncavos (q) y punta de aguja. `largo` = lo que sobresale de la orilla (mm)."""
    wp = t.ancho_en(u)
    if ancho is None:
        ancho = float(np.clip(0.36 * largo, 1.5, 0.72 * wp))
    a = math.radians(angulo)
    hundir = 0.5 * wp / max(math.sin(a), 0.3)
    c = T.clotoide(t.punto(u), t.angulo(u) - lado * angulo, largo + hundir, lado * curva, 1.4)
    return T.Trazo(c, ancho, P(hundir / (largo + hundir), 0.95, 0.0, 1.0, q))


def posiciones_desiguales(n, u0, u1, rng, irregular=(0.55, 1.65)):
    """`n` posiciones entre u0 y u1 con separaciones desiguales (nunca un ritmo parejo)."""
    g = rng.uniform(*irregular, n + 1)
    g[0] *= 0.5
    return u0 + (u1 - u0) * np.cumsum(g)[:-1] / g[:-1].sum() * (n / (n + 0.35))


def espinas_limpias(t, n=4, u0=0.12, u1=0.72, k=0.62, extra=3.0, tam=(4.0, 12.0), lado=None, semilla=0,
                    ancho_min=2.6, angulo=(40, 52), curva=(18, 30)):
    """`n` espinas limpias en el lado convexo de `t` (o en `lado`), a distancias desiguales entre
    u0 y u1. Largo ≈ k·ancho local + extra, dentro de `tam` (mm): más grandes donde el tallo es
    grueso, más chicas hacia la punta."""
    rng = np.random.default_rng(semilla)
    out = []
    for u in posiciones_desiguales(n, u0, u1, rng):
        w = t.ancho_en(u)
        if w < ancho_min:
            continue
        s = lado if lado is not None else lado_convexo(t, max(0, u - 0.08), min(1, u + 0.08))
        L = float(np.clip((k * w + extra) * rng.uniform(0.85, 1.15), *tam))
        out.append(espina_limpia(t, u, s, L, angulo=rng.uniform(*angulo), curva=rng.uniform(*curva)))
    return out


def vid(guia, ancho, vientre=0.12, raiz=0.85, medio=0.5, q=1.8, sesgo=0.12, espinas=4, u_esp=(0.14, 0.7),
        semilla=0, filete=0.8, lado_esp=None, tam=(4.0, 12.0), k_esp=0.62):
    """Enredadera limpia sobre una guía (`espina_gancho` → (curva, u_voluta)): cuerpo liso que se
    afina con tensión y remata en voluta con punta de aguja; `espinas` espinas limpias en el lado
    convexo. Devuelve (forma, trazo)."""
    c, u_g = guia
    t = T.Trazo(c, ancho, perfil_tronco(u_g, vientre, raiz, medio, q), sesgo=sesgo * -lado_convexo_guia(c))
    es = espinas_limpias(t, espinas, *u_esp, semilla=semilla, lado=lado_esp, tam=tam, k=k_esp) if espinas else []
    return filete_local(t, es, r=filete), t


def pincho(pts, ancho, vientre=0.1, raiz=0.9, q=1.85):
    """Pincho: espina recta o apenas curva por `pts` que termina en punta de aguja."""
    return T.Trazo(T.catmull_rom(pts), ancho, P(vientre, raiz, 0.0, 1.0, q))


def secundaria(G, padre, pts, giro, lg, ancho, crec=1.6, raiz=0.9, medio=0.5, vientre=0.15, nivel=None):
    """Rama PUESTA A MANO en el crecimiento `G`: guía por `pts` (el primer punto escondido dentro
    del padre) que remata en voluta de `giro`° (largo `lg` mm) o, con giro = 0, en pincho recto.
    Se teje (cruza por encima/debajo de lo que corte limpio) y se une al padre con filete.
    Devuelve el índice del elemento."""
    if giro:
        f, t = vid(espina_gancho(pts, giro, lg, crec=crec), ancho, vientre=vientre, raiz=raiz, medio=medio,
                   q=1.8, sesgo=0.15, espinas=0)
    else:
        t = pincho(pts, ancho, vientre, raiz)
        f = t.forma()
    if nivel is None:
        nivel = G.el[padre]['nivel'] + 1 if padre is not None else 1
    i, _ = G.tejer(t, f.a_shapely(), nivel)
    G.el[i]['padre'] = padre
    return i


def filete_local(base, ramas, r=0.8, zona=2.5):
    """Como `trazos.filete` pero tolera listas vacías."""
    ramas = [x for x in T._aplanar([ramas])]
    if not ramas:
        return T.como_forma(base)
    return T.filete(base, *ramas, r=r, zona=zona)


# ================================================================ achurado (volumen de metal)

def achurar(zona, angulo, ancla, paso=1.75, ancho=0.85, fin=0.15, q=0.9, largo_min=1.6, fase=0.0):
    """Achurado de una tinta: líneas rectas a `angulo` (grados) separadas `paso` mm dentro de
    `zona` (shapely). Cada línea es gruesa (`ancho`) en el extremo más cercano a `ancla` (shapely,
    la orilla oscura) y se afila hacia el otro (la luz) hasta `fin`·ancho. Con ancho 0.85 y paso
    1.75 el hueco entre líneas es ≥ 0.9 mm."""
    if zona.is_empty:
        return T.Forma()
    a = math.radians(angulo)
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]])
    x0, y0, x1, y1 = zona.bounds
    cen = np.array([(x0 + x1) / 2, (y0 + y1) / 2])
    R = math.hypot(x1 - x0, y1 - y0)
    out = []
    pf = P(1e-6, 1.0, fin, 1.0, q)
    for o in np.arange(-R / 2 + fase % paso, R / 2, paso):
        ln = LineString([cen + n * o - d * R, cen + n * o + d * R])
        seg = zona.intersection(ln)
        for s in getattr(seg, 'geoms', [seg]):
            if s.is_empty or s.geom_type != 'LineString' or s.length < largo_min:
                continue
            c = np.asarray(s.coords)
            p0, p1 = c[0], c[-1]
            if ancla.distance(Point(p1)) < ancla.distance(Point(p0)):
                p0, p1 = p1, p0
            out.append(T.Trazo(np.array([p0, p1]), ancho, pf, tapa='plana'))
    return T.unir(out)


def perfil_hoja(base=1.0, cintura=0.8, punta_u=0.8, q=1.6):
    """Ancho de una hoja de espada: casi recta con leve angostura y punta ojival al final."""
    def f(u):
        u = np.asarray(u, float)
        cuerpo = base + (cintura - base) * np.clip(u / punta_u, 0, 1)
        x = np.clip((1 - u) / (1 - punta_u), 0, 1)
        return cuerpo * np.where(u < punta_u, 1.0, 1 - (1 - x) ** q)
    return f


def _semiplano(p, d, lado, R=2000.0):
    """Semiplano (polígono grande) del lado `lado` (+1: adelante en la dirección d) de la recta
    que pasa por p perpendicular a d."""
    d = np.asarray(d, float) / np.linalg.norm(d)
    n = np.array([-d[1], d[0]])
    p = np.asarray(p, float)
    a, b = p - n * R, p + n * R
    return Polygon([a, b, b + lado * d * R, a + lado * d * R])


def biselar(t, solido=1, canal=None, arista=40.0, achurado=(0.0, 0.74), angulo_ach=65.0, banda=1.1,
            hueco=HUECO, paso=1.75, fin=0.12, w_arista=0.95, angulo_ref=None, sesgo_fin=50.0):
    """Volumen de metal en un trazo (recto o curvo) a UNA tinta: un bisel SÓLIDO (lado `solido`:
    +1 = el de la normal izquierda) y el otro ACHURADO entre achurado=(u0, u1) (orilla sólida de
    `banda` mm y líneas a `angulo_ach`° del eje que se afilan hacia la arista; fuera de ese tramo,
    sólido). El final del achurado va en diagonal (`sesgo_fin`°): las líneas se acortan poco a poco.
    canal = (u0, u1, ancho_mm): canal negro en el eje que se angosta hasta ser la ARISTA (hueco de
    `w_arista` mm) que termina `arista` mm antes de la punta. Devuelve la Forma."""
    S = t.forma().a_shapely()
    dl, dr = t.lados()
    izq = Polygon(np.vstack([t.c, (t.c + t.n * (dl[:, None] + 1))[::-1]])).buffer(0)
    der = Polygon(np.vstack([t.c, (t.c - t.n * (dr[:, None] + 1))[::-1]])).buffer(0)
    sol, ach = (izq, der) if solido > 0 else (der, izq)
    sol = sol.intersection(S)
    ach = ach.intersection(S)
    negro = None
    if canal:
        u0, u1, wc = canal
        u2 = max(u1 + 0.02, 1 - arista / t.L)
        tr = t.tramo(u0, u2)
        k = (u1 - u0) / (u2 - u0)
        pf = (lambda k: (lambda u: np.where(np.asarray(u) < k, 1.0,
                                            np.maximum(w_arista / wc, 1 - (np.asarray(u) - k) / 0.08))))(k)
        negro = T.Trazo(tr, wc, pf, minimo=w_arista).forma().a_shapely()
    core = S.buffer(-banda, quad_segs=12)
    band = ach.difference(core)
    zona = ach.intersection(core).difference(sol.buffer(hueco, quad_segs=12))
    lado_ach = -solido
    corte = Polygon()
    for u, sgn in ((achurado[0], -1), (achurado[1], 1)):
        if (sgn < 0 and u <= 0.001) or (sgn > 0 and u >= 0.999):
            continue
        p = t.punto(u)
        d = t.tangente(u) * sgn
        nn = t.normal(u) * lado_ach                    # hacia la orilla del bisel achurado
        # recta de corte inclinada: del lado de la arista corta antes que en la orilla
        a = math.radians(sesgo_fin)
        dc = nn * math.cos(a) + d * math.sin(a)
        dc /= np.linalg.norm(dc)
        R = 2000.0
        q0 = p - dc * R
        q1 = p + dc * R
        nd = np.array([-dc[1], dc[0]])
        if np.dot(nd, d) < 0:
            nd = -nd
        corte = corte.union(Polygon([q0, q1, q1 + nd * R, q0 + nd * R]))
    bajo = ach.intersection(corte)
    zona = zona.difference(corte.buffer(hueco))
    if negro is not None:
        zona = zona.difference(negro.buffer(0.05))
    if angulo_ref is None:
        angulo_ref = T.angulo_de(t.c[-1] - t.c[0])
    ang = angulo_ref + (-angulo_ach if solido > 0 else angulo_ach)
    zona_ext = zona.union(band.intersection(zona.buffer(0.45)))       # las líneas se funden en la orilla
    lineas = achurar(zona_ext, ang, band, paso=paso, ancho=0.85, fin=fin)
    tinta = T.Forma.de_shapely(shapely.union_all([sol, band, bajo])) | lineas
    if negro is not None:
        tinta = tinta - T.Forma.de_shapely(negro)
    return tinta


def hoja_biselada(p0, p1, ancho, perfil_=None, tapa='plana', **kw):
    """Hoja de navaja recta de p0 (raíz) a p1 (punta) con `biselar`. Devuelve (forma, trazo)."""
    t = T.Trazo(np.array([np.asarray(p0, float), np.asarray(p1, float)]), ancho, perfil_ or perfil_hoja(), tapa=tapa)
    return biselar(t, **kw), t


# ================================================================ capas

def tapar(abajo, arriba, hueco=HUECO, cierre=1.3):
    """`arriba` tapa a `abajo` con un hueco de `hueco` mm. Los huecos angostos entre piezas de
    `arriba` se consideran tapados (así no asoman astillas de la capa de atrás)."""
    arriba = T.como_forma(arriba)
    tapa = arriba.cerrar(cierre) if cierre else arriba
    return (T.como_forma(abajo) - tapa.engrosar(hueco)) | arriba


def silueta(forma):
    """La forma con sus huecos rellenos (solo contornos exteriores)."""
    g = T.como_forma(forma).a_shapely()
    partes = [Polygon(p.exterior) for p in getattr(g, 'geoms', [g]) if p.geom_type == 'Polygon']
    return T.Forma.de_shapely(shapely.union_all(partes))


def capas(*capas_, hueco=HUECO, cierre=1.3):
    """Apila capas de atrás hacia adelante: cada una tapa a las de atrás dejando un hueco.
    (forma, 'opaca') tapa también lo que se vería por sus ventanas."""
    total = T.Forma()
    for c in capas_:
        opaca = isinstance(c, tuple) and len(c) == 2 and c[1] == 'opaca'
        c = T.como_forma(c[0] if opaca else c)
        if c.vacia:
            continue
        if total.vacia:
            total = c
        elif opaca:
            total = (total - silueta(c).engrosar(hueco)) | c
        else:
            total = tapar(total, c, hueco, cierre)
    return total


# ================================================================ crecimiento con entrelazado

ESTORBO = 99         # nivel de los elementos que solo estorban al crecer (no se dibujan con lo crecido)


class Crecer:
    """Llena una región con filigrana que BROTA de trazos padre o se acomoda en los huecos.

    Un trazo nuevo se acepta si queda dentro de `region` y a ≥ `hueco` mm de lo demás (salvo su
    padre, al que toca solo en la raíz) o si CRUZA limpio a otros trazos (ángulo ≥ 35°, lejos de
    sus puntas y de otros cruces): en cada cruce uno pasa por encima y el otro se corta con un
    hueco de `hueco` mm (entrelazado; a lo largo de un trazo los cruces alternan arriba/abajo).
    Al final cada brote se une a su padre con un filete local (sin muescas)."""

    def __init__(self, region, obstaculos=None, hueco=HUECO, semilla=0, cruces=0.7, flujo=None):
        self.region = region
        shapely.prepare(region)
        self.hueco = hueco
        self.rng = np.random.default_rng(semilla)
        self.obst = obstaculos.buffer(hueco) if obstaculos is not None and not obstaculos.is_empty else None
        if self.obst is not None:
            shapely.prepare(self.obst)
        self.el = []             # dicts: t, g, nivel, padre, b
        self.cortes = []
        self.cruces = []         # (arriba, abajo, punto, radio)
        self.p_cruce = cruces    # probabilidad de aceptar un trazo que cruza a otros
        self.flujo = flujo       # f(x, y) → rumbo (grados) para los trazos sueltos
        self.ang_cruce = 32.0    # ángulo mínimo de un cruce (grados)
        self.cruza_nivel0 = True # ¿se puede cruzar a los troncos (nivel 0)?
        self.stats = {}

    def agregar(self, trazo, geo=None, nivel=0, cortes=None, padre=None, cruces=()):
        g = geo if geo is not None else trazo.forma().a_shapely()
        self.el.append(dict(t=trazo, g=g, nivel=nivel, padre=padre, b=g.bounds))
        k = len(self.el) - 1
        if cortes is not None and not T.como_forma(cortes).vacia:
            self.cortes.append(T.como_forma(cortes))
        arriba = self.rng.random() < 0.5
        for j, pc, R, _ in sorted(cruces, key=lambda c: c[3]):
            self.cruces.append(((k, j) if arriba else (j, k)) + (pc, R))
            arriba = not arriba
        return k

    def _no(self, por):
        self.stats[por] = self.stats.get(por, 0) + 1
        return False, None

    def _cerca(self, g, h, salvo=()):
        x0, y0, x1, y1 = g.bounds
        out = []
        for j, e in enumerate(self.el):
            if j in salvo:
                continue
            a0, b0, a1, b1 = e['b']
            if a0 > x1 + h or a1 < x0 - h or b0 > y1 + h or b1 < y0 - h:
                continue
            if e['g'].distance(g) < h:
                out.append(j)
        return out

    def _cruces_con(self, g, trazo, j):
        """Cruces limpios del trazo nuevo (g, trazo) con el elemento j: lista de (j, punto, radio,
        u_nuevo) o None si en algún lugar solo lo roza o lo cruza mal."""
        e = self.el[j]
        te = e['t']
        if te is None or e['nivel'] == ESTORBO or (e['nivel'] == 0 and not self.cruza_nivel0):
            return self._nc('sin_t')
        inter = g.intersection(e['g'])
        comps = [p for p in getattr(inter, 'geoms', [inter]) if p.geom_type == 'Polygon' and p.area > 0.02]
        if not comps:
            return self._nc('vacio')
        h = self.hueco
        out = []
        for comp in comps:
            pc = np.array(comp.centroid.coords[0])
            i1 = int(np.argmin(np.hypot(*(trazo.c - pc).T)))
            i2 = int(np.argmin(np.hypot(*(te.c - pc).T)))
            u1, u2 = trazo.u[i1], te.u[i2]
            if not (0.08 <= u1 <= 0.84 and 0.06 <= u2 <= 0.88):
                return self._nc('u')
            if np.hypot(*(te.c[i2] - pc)) > te.w[i2] / 2 + 0.4 or np.hypot(*(trazo.c[i1] - pc)) > trazo.w[i1] / 2 + 0.4:
                return self._nc('fuera_eje')
            w1, w2 = trazo.w[i1], te.w[i2]
            if w1 < 1.3 or w2 < 1.3:
                return self._nc('delgado')
            cosang = abs(float(np.dot(trazo.t[i1], te.t[i2])))
            if cosang > math.cos(math.radians(self.ang_cruce)):
                return self._nc('angulo')
            sen = math.sqrt(max(1 - cosang * cosang, 1e-6))
            if comp.area > 1.6 * w1 * w2 / sen:
                return self._nc('area')
            R = (w1 + w2) / 2 / sen + (w1 + w2) / 2 + h + 1.0
            for c in self.cruces:
                if j in (c[0], c[1]) and np.hypot(*(c[2] - pc)) < R + c[3]:
                    return self._nc('junto')
            D = Point(pc).buffer(R, quad_segs=12)
            mio = g.intersection(D).difference(e['g'].buffer(h, quad_segs=8))
            mio = [p for p in getattr(mio, 'geoms', [mio]) if p.area > 0.05]
            suyo = e['g'].intersection(D).difference(g.buffer(h, quad_segs=8))
            suyo = [p for p in getattr(suyo, 'geoms', [suyo]) if p.area > 0.05]
            if len(mio) != 2 or len(suyo) != 2 or min(p.area for p in mio + suyo) < 0.6:
                return self._nc('partes')
            out.append((j, pc, R, u1))
        return out

    def _nc(self, por):
        self.stats['x_' + por] = self.stats.get('x_' + por, 0) + 1
        return None

    def tejer(self, t, f=None, nivel=0, cortes=None):
        """Agrega el trazo `t` (forma `f`) a mano, cruzando por encima/debajo a todo lo que toque.
        Devuelve (índice, número de cruces); los toques que no son cruces limpios se reportan."""
        g = (f if f is not None else t.forma()).a_shapely() if not hasattr(f, 'geom_type') else f
        cr = []
        for j in self._cerca(g, self.hueco):
            cj = self._cruces_con(g, t, j)
            if cj:
                cr += cj
            else:
                print('    aviso: el trazo toca al elemento %d sin cruzarlo limpio' % j)
        return self.agregar(t, g, nivel, cortes, cruces=cr), len(cr)

    def _cabe(self, g, i_padre, raiz, pua=False, trazo=None):
        """(acepta, cruces) con cruces = lista de (j, punto, radio, u)."""
        if g.is_empty or not self.region.contains(g.buffer(-0.05)):
            return self._no('region')
        if self.obst is not None and self.obst.intersects(g):
            return self._no('obst')
        h = self.hueco
        salvo = ()
        partes = [g]
        if i_padre is not None:
            salvo = (i_padre,)
            padre = self.el[i_padre]['g']
            if not pua:
                resto = g.difference(padre.buffer(h))
                partes = [p for p in getattr(resto, 'geoms', [resto]) if p.area > 0.3]
                if len(partes) != 1 or partes[0].area < 0.25 * g.area:
                    return self._no('padre')
                if trazo is not None:
                    m = trazo.u > 0.45
                    pts = shapely.points(trazo.c[m][::4])
                    d = shapely.distance(padre, pts) - trazo.w[m][::4] / 2
                    if d.size and d.min() < h:
                        return self._no('regresa')
        choques = []
        for j in self._cerca(g, h, salvo=salvo):
            e = self.el[j]
            if raiz is not None and Point(raiz).distance(e['g']) < 2 * h and partes[0].distance(e['g']) >= h:
                continue                     # el abuelo pegado a la raíz del padre
            choques.append(j)
        if not choques:
            return True, []
        if pua or trazo is None:
            return self._no('choque_pua')
        if len(choques) > 4:
            return self._no('choques')
        if self.rng.random() > self.p_cruce:
            return self._no('azar')
        cruces = []
        for j in choques:
            cj = self._cruces_con(g, trazo, j)
            if not cj:
                return self._no('cruce_mal')
            cruces += cj
        us = sorted(c[3] for c in cruces)
        if any((b - a) * trazo.L < 7.0 for a, b in zip(us, us[1:])):
            return self._no('cruces_juntos')
        lejos = g.difference(shapely.union_all([Point(pc).buffer(R) for _, pc, R, _ in cruces]))
        for j in set(c[0] for c in cruces):
            if not lejos.is_empty and lejos.distance(self.el[j]['g']) < h:
                return self._no('cruce_roza')
        return True, cruces

    def brote(self, i, u, lado, largo, ancho, vueltas=0.8, crec=3.4, angulo=30.0, sentido=None, caida=0.4,
              q=1.9, encoger=(1.0, 0.88, 0.76, 0.64), nombre=''):
        """Brote PUESTO A MANO (voluta o gancho) que nace tangente del elemento `i` en u. lado:
        'conv' / 'conc' (lado convexo o cóncavo del padre ahí) o ±1. Si choca, prueba más corto
        (`encoger`). Devuelve el índice nuevo o None (y lo avisa)."""
        padre = self.el[i]['t']
        if isinstance(lado, str):
            cv = lado_convexo(padre, max(0, u - 0.1), min(1, u + 0.1))
            lado = cv if lado == 'conv' else -cv
        for f in encoger:
            t = brotar_gancho(padre, u, lado, largo * f, max(1.6, ancho * (0.85 + 0.15 * f)), vueltas=vueltas,
                              crec=crec, angulo=angulo, sentido=sentido, sesgo=0.15, caida=caida, q=q)
            g, ok, cr = self._probar(t, i)
            if ok:
                return self.agregar(t, g, self.el[i]['nivel'] + 1, None, padre=i, cruces=cr)
        print('    no cupo el brote %s (padre %d, u %.2f): %s' % (nombre, i, u, self.stats))
        return None

    def _probar(self, t, i_padre):
        g = t.forma().a_shapely()
        ok, cr = self._cabe(g, i_padre, t.punto(0.0) if i_padre is not None else None, trazo=t)
        return g, ok, cr

    def brotes(self, intentos=400, nivel_max=3, tipos=(('gancho', 0.6), ('rizo', 0.25), ('espina', 0.15)),
               largo=(0.3, 0.62), ancho=(0.5, 0.72), ancho_min=1.6, ancho_max=9.0, largo_min=8.0,
               largo_max=80.0, tramo=(0.12, 0.72), grabar_desde=6.0, lados=(1, -1), peso_nivel=None,
               escala=(1.0, 0.45), hacia_padre=0.2, esbeltez=4.5, vueltas_gancho=(0.28, 0.55),
               vueltas_rizo=(0.6, 0.85)):
        """Intenta `intentos` brotes; devuelve cuántos aceptó. Primero grandes, luego chicos.
        esbeltez: largo mínimo en anchos (un brote corto y ancho se ve como grumo)."""
        rng = self.rng
        nombres = [t for t, _ in tipos]
        pesos = np.array([w for _, w in tipos], float)
        pesos /= pesos.sum()
        pn = peso_nivel or (1, 0.8, 0.6, 0.4)
        ok = 0
        for it in range(intentos):
            esc = escala[0] + (escala[1] - escala[0]) * it / max(intentos - 1, 1)
            cand = [i for i, e in enumerate(self.el) if e['t'] is not None and e['nivel'] < nivel_max
                    and e['t'].ancho > ancho_min * 1.3]
            if not cand:
                break
            w = np.array([self.el[i]['t'].ancho * pn[min(self.el[i]['nivel'], 3)] for i in cand])
            i = cand[rng.choice(len(cand), p=w / w.sum())]
            padre, nivel = self.el[i]['t'], self.el[i]['nivel']
            u = rng.uniform(*tramo)
            wp = padre.ancho_en(u)
            a = float(np.clip(wp * rng.uniform(*ancho) * (0.6 + 0.4 * esc), ancho_min, ancho_max))
            L = float(np.clip(padre.L * (1 - u) * rng.uniform(*largo) * esc, largo_min, largo_max))
            if a < ancho_min or wp < ancho_min:
                continue
            lado = int(rng.choice(lados))
            tipo = nombres[rng.choice(len(nombres), p=pesos)]
            an = rng.uniform(18, 34)
            se = int(rng.choice((-lado, lado), p=(1 - hacia_padre, hacia_padre)))
            vg = rng.uniform(*vueltas_gancho)
            vr = rng.uniform(*vueltas_rizo)
            cg = rng.uniform(3.0, 4.0)
            gi = rng.uniform(-14, 6)
            t = g = None
            cr = []
            for f_l in (1.0, 0.8, 0.64, 0.5):          # busca el largo que quepa
                L2 = L * f_l
                if L2 < largo_min:
                    break
                a2 = max(ancho_min, min(a * (0.75 + 0.25 * f_l), L2 / esbeltez))
                try:
                    if tipo == 'gancho':
                        t = brotar_gancho(padre, u, lado, L2, a2, vueltas=vg, crec=cg, angulo=an, sentido=se, sesgo=0.15)
                    elif tipo == 'rizo':
                        t = brotar_gancho(padre, u, lado, L2, a2, vueltas=vr, crec=rng.uniform(2.4, 3.0), angulo=an,
                                          sentido=se, sesgo=0.15, caida=0.7)
                    else:
                        t = T.brotar(padre, u, lado, L2, giro=gi, angulo=an * 0.8, ancho=a2, tension=1.0,
                                     suelta=0.3, vientre=0.08, q=1.9)
                except Exception:
                    t = None
                    break
                g, okk, cr = self._probar(t, i)
                if okk:
                    break
                t = None
            if t is None:
                continue
            cortes = None
            if a2 >= grabar_desde and t.L > 30:
                cortes = venas(t, us=(0.18,), largos=(min(12, 0.25 * t.L),), desplaz=(0.4,))
            self.agregar(t, g, nivel + 1, cortes, padre=i, cruces=cr)
            ok += 1
        return ok

    def huecos(self, n=200, d_min=6.0, puntos=60):
        """Puntos de la región más lejos de la tinta (los huecos), del más grande al más chico."""
        rng = self.rng
        x0, y0, x1, y1 = self.region.bounds
        geos = [e['g'] for e in self.el if e['nivel'] != ESTORBO]
        if self.obst is not None:
            geos.append(self.obst)
        arbol = shapely.STRtree(geos)
        pts = []
        while len(pts) < puntos * 4:
            p = rng.uniform((x0, y0), (x1, y1), size=(400, 2))
            dentro = shapely.contains_xy(self.region, p[:, 0], p[:, 1])
            pts += list(p[dentro])
        pts = np.array(pts[:puntos * 4])
        sp = shapely.points(pts)
        idx = arbol.nearest(sp)
        d = shapely.distance(sp, np.array(geos, dtype=object)[idx])
        d = np.minimum(d, shapely.distance(sp, self.region.boundary))
        orden = np.argsort(-d)
        return [(pts[i], d[i]) for i in orden[:puntos] if d[i] >= d_min]

    def ramas(self, raices, ancho_min=1.6, factor=(0.58, 0.5), vueltas=((0.5, 0.66), (0.3, 0.5)), crec=(2.4, 3.4),
              hijos=((0.2, 1, 0.62, 0.6), (0.4, -1, 0.5, 0.56), (0.6, 1, 0.38, 0.52)), max_n=4000, encoger=(1.0, 0.82, 0.66),
              angulo=(20, 34), jitter=0.05, grabar_desde=5.5, hacia_padre=0.12, esbeltez=4.5, intentos_rama=5,
              filtro=None, caida=0.45):
        """Filigrana ORDENADA: ramas que brotan de ramas con jerarquía de anchos (cada nivel ≈ 0.55 del
        anterior). raices = [(i_elemento, u, lado, largo, ancho), ...] son los primeros brotes. Cada
        rama aceptada agrega sus hijos: (u, lado relativo (+1 convexo, −1 cóncavo: el bolsillo de la
        curva), fracción del largo, fracción del ancho). Se procesan de la más grande a la más chica
        (como empacar círculos). Las ramas grandes rematan en gancho abierto, las chicas en garfio.
        filtro(x, y, ancho) → False descarta la rama que nacería ahí (para que la filigrana sea más
        densa al centro y más suelta hacia la orilla)."""
        import heapq
        rng = self.rng
        cola = []
        for k, r in enumerate(raices):
            i, u, lado, L, w = r
            heapq.heappush(cola, (-(L * w), k, i, u, lado, L, w))
        cnt = len(raices)
        n = 0
        while cola and n < max_n:
            _, _, i, u, lado, L, w = heapq.heappop(cola)
            padre = self.el[i]['t']
            nivel = self.el[i]['nivel']
            if w < ancho_min:
                continue
            if filtro is not None:
                p0 = padre.punto(u)
                if not filtro(p0[0], p0[1], w):
                    continue
            grande = w >= 4.0
            hecho = None
            for intento in range(intentos_rama):
                vu = rng.uniform(*(vueltas[0] if grande else vueltas[1]))
                cr = rng.uniform(*crec)
                an = rng.uniform(*angulo)
                se = -lado if rng.random() > hacia_padre else lado
                uu = float(np.clip(u + rng.uniform(-jitter, jitter) * (1 + intento), 0.05, 0.9))
                for f in encoger:
                    L2, w2 = L * f, max(ancho_min, w * (0.8 + 0.2 * f))
                    if L2 < esbeltez * w2:
                        w2 = L2 / esbeltez
                        if w2 < ancho_min:
                            break
                    try:
                        t = brotar_gancho(padre, uu, lado, L2, w2, vueltas=vu, crec=cr, angulo=an, sentido=se,
                                          sesgo=0.15, caida=caida)
                    except Exception:
                        break
                    g, ok, cruz = self._probar(t, i)
                    if ok:
                        hecho = (t, g, cruz, L2, w2)
                        break
                if hecho is not None:
                    break
            if hecho is None:
                continue
            t, g, cruz, L2, w2 = hecho
            cortes = None
            if w2 >= grabar_desde and t.L > 30:
                cortes = venas(t, us=(0.2,), largos=(min(13, 0.22 * t.L),), desplaz=(0.42,))
            k = self.agregar(t, g, nivel + 1, cortes, padre=i, cruces=cruz)
            n += 1
            conv = lado_convexo(t, 0.15, 0.7)
            for hu, hl, fl, fw in hijos:
                cnt += 1
                heapq.heappush(cola, (-(L2 * fl * w2 * fw), cnt, k, hu, conv * hl, L2 * fl, w2 * fw))
        return n

    def rellenar(self, rondas=6, por_ronda=40, d_min=4.0, ancho=(0.32, 0.5), ancho_min=1.6, ancho_max=7.0,
                 nivel_max=4, intentos=8, giro=(90, 230), alcance=(1.7, 2.8), filtro=None):
        """Brotes DIRIGIDOS a los huecos: para cada hueco grande busca el trazo más cercano y le
        hace brotar un gancho que entra al hueco y se enrosca ahí. Devuelve cuántos puso."""
        rng = self.rng
        n = 0
        for _ in range(rondas):
            hs = self.huecos(d_min=d_min, puntos=por_ronda)
            if not hs:
                break
            con_t = [i for i, e in enumerate(self.el) if e['t'] is not None and e['nivel'] < nivel_max
                     and e['nivel'] != ESTORBO and e['t'].ancho >= ancho_min * 1.4]
            if not con_t:
                break
            geos = np.array([self.el[i]['g'] for i in con_t], dtype=object)
            for p, d in hs:
                if filtro is not None and not filtro(p[0], p[1], d):
                    continue
                pp = Point(p)
                dist = shapely.distance(geos, pp)
                orden = np.argsort(dist)[:3]
                puesto = False
                for oi in orden:
                    i = con_t[oi]
                    t = self.el[i]['t']
                    k = int(np.argmin(np.hypot(*(t.c - p).T)))
                    uk = t.u[k]
                    dv = p - t.c[k]
                    lado = 1 if np.dot(dv, t.n[k]) > 0 else -1
                    dp = float(np.hypot(*dv))
                    for _i in range(intentos):
                        L = dp + d * rng.uniform(*alcance)
                        u = uk - rng.uniform(0.2, 0.9) * L * 0.45 / max(t.L, 1e-9)
                        if u < 0.06 or u > 0.86:
                            continue
                        wp = t.ancho_en(u)
                        a = float(np.clip(d * rng.uniform(*ancho), ancho_min, min(ancho_max, 0.8 * wp)))
                        if a < ancho_min or L < 5 * a:
                            continue
                        gi = rng.uniform(*giro)
                        an = rng.uniform(22, 40)
                        try:
                            tb = brotar_gancho(t, u, lado, L, a, vueltas=max(0.05, (gi - an) / 360),
                                               crec=rng.uniform(2.2, 3.4), angulo=an, sentido=-lado, sesgo=0.15)
                        except Exception:
                            continue
                        g, ok, cr = self._probar(tb, i)
                        if ok:
                            self.agregar(tb, g, self.el[i]['nivel'] + 1, None, padre=i, cruces=cr)
                            n += 1
                            puesto = True
                            break
                    if puesto:
                        break
        return n

    def lunas(self, rondas=6, por_ronda=40, d_min=5.0, largo=(2.4, 3.6), ancho=(0.09, 0.14), ancho_min=1.8,
              ancho_max=7.0, giro=(70, 200), crec=(1.4, 2.8), barba=0.0):
        """Medias lunas sueltas (ambas puntas afiladas) acomodadas en los HUECOS más grandes, siguiendo
        el flujo; pueden cruzar a otros trazos (entrelazado). Devuelve cuántas puso."""
        rng = self.rng
        n = 0
        for _ in range(rondas):
            for p, d in self.huecos(d_min=d_min, puntos=por_ronda):
                L = float(np.clip(d * rng.uniform(*largo), 10, 140))
                w = float(np.clip(L * rng.uniform(*ancho), ancho_min, ancho_max))
                rumbo = (self.flujo(*p) if self.flujo else rng.uniform(0, 360)) + rng.normal(0, 18)
                s = 1 if rng.random() < 0.5 else -1
                gi = rng.uniform(*giro)
                ok = False
                for f_l in (1.0, 0.8, 0.62):
                    L2 = L * f_l
                    w2 = max(ancho_min, w * (0.7 + 0.3 * f_l))
                    a = math.radians(rumbo)
                    ini = np.asarray(p) - np.array([math.cos(a), math.sin(a)]) * L2 * 0.42
                    t = gancho(ini, rumbo - s * gi * 0.3, L2, w2, vueltas=gi / 360, sentido=s,
                               crec=rng.uniform(*crec), raiz=0.0, vientre=0.38, caida=0.25, p=1.3, sesgo=0.3)
                    g, okk, cr = self._probar(t, None)
                    if okk:
                        ok = True
                        break
                if not ok:
                    continue
                self.agregar(t, g, 1, None, padre=None, cruces=cr)
                n += 1
        return n

    def espinar(self, cada=7.0, angulo=(48, 62), ancho_rel=0.55, ancho_min=1.0, solo_nivel=None, prob=0.8,
                ancho_trazo=2.0):
        """Púas de rosal de 3 tamaños en la orilla convexa de los trazos (donde quepan)."""
        rng = self.rng
        n = 0
        for i, e in enumerate(list(self.el)):
            t, nivel = e['t'], e['nivel']
            if t is None or t.ancho < ancho_trazo or (solo_nivel is not None and nivel not in solo_nivel):
                continue
            k = int(t.L / cada)
            for j in range(k):
                if rng.random() > prob:
                    continue
                u = (j + rng.uniform(0.3, 0.7)) / max(k, 1)
                wu = t.ancho_en(u)
                if u < 0.12 or u > 0.85 or wu < 1.6:
                    continue
                lado = lado_convexo(t, max(0, u - 0.06), min(1, u + 0.06))
                cls = 2 if wu > 6 and rng.random() < 0.35 else (1 if wu > 3.2 and rng.random() < 0.55 else 0)
                L = rng.uniform(*TAM_PUAS[cls])
                pu = T.pua(t, u, lado, L, rng.uniform(*angulo), ancho=max(ancho_min, min(wu * ancho_rel, L * 0.6)),
                           curva=-14, q=1.9)
                g2 = pu.forma().a_shapely()
                # la púa no puede caer en la zona de un cruce de su padre
                if any(i in (c[0], c[1]) and np.hypot(*(c[2] - pu.punto(0.0))) < c[3] + 1 for c in self.cruces):
                    continue
                ok, _ = self._cabe(g2, i, pu.punto(0.0), pua=True)
                if ok:
                    self.agregar(None, g2, 9, padre=i)
                    n += 1
        return n

    def espinar_limpio(self, cada=24.0, n_max=5, ancho_trazo=2.8, u=(0.1, 0.72), k=0.62, extra=3.0,
                       tam=(4.0, 12.0), niveles=None, filtro=None, angulo=(46, 58), curva=(24, 36)):
        """Espinas LIMPIAS (ver `espina_limpia`) en el lado convexo de cada trazo de al menos
        `ancho_trazo` mm: una cada ~`cada` mm de largo, hasta `n_max` (3-5 por tramo), a distancias
        desiguales y del tamaño del tallo. Solo se aceptan las que no tocan a nada más."""
        rng = self.rng
        n = 0
        for i, e in enumerate(list(self.el)):
            t, nivel = e['t'], e['nivel']
            if t is None or nivel in (ESTORBO, 9) or t.ancho < ancho_trazo:
                continue
            if niveles is not None and nivel not in niveles:
                continue
            m = int(np.clip(round(t.L / cada), 0, n_max))
            if m == 0:
                continue
            for u_ in posiciones_desiguales(m, u[0], u[1], rng):
                w = t.ancho_en(u_)
                if w < 2.2:
                    continue
                p0 = t.punto(u_)
                if filtro is not None and not filtro(p0[0], p0[1], w):
                    continue
                s = lado_convexo(t, max(0, u_ - 0.08), min(1, u_ + 0.08))
                L = float(np.clip((k * w + extra) * rng.uniform(0.85, 1.15), *tam))
                hecho = False
                for f in (1.0, 0.8, 0.64):
                    es = espina_limpia(t, u_, s, max(tam[0], L * f), angulo=rng.uniform(*angulo),
                                       curva=rng.uniform(*curva))
                    g2 = es.forma().a_shapely()
                    if any(i in (c[0], c[1]) and np.hypot(*(c[2] - p0)) < c[3] + 2 for c in self.cruces):
                        break
                    ok, _ = self._cabe(g2, i, p0, pua=True)
                    if ok:
                        self.agregar(es, g2, 9, padre=i)
                        n += 1
                        hecho = True
                        break
                del hecho
        return n

    def forma(self, filete=(0.4, 1.2), solo=None):
        """Todo lo crecido como (Forma, cortes): aplica los cruces (lo de abajo se corta con hueco
        cerca del cruce) y une cada brote a su padre con un filete local de radio ∝ su ancho."""
        h = self.hueco
        geos = [e['g'] for e in self.el]
        tapas = {}
        for a, b, pc, R in self.cruces:
            corte = geos[a].intersection(Point(pc).buffer(R + 2 * h)).buffer(h, quad_segs=12)
            tapas.setdefault(b, []).append(corte)
        tinta = []
        for k, g in enumerate(geos):
            if self.el[k]['nivel'] == ESTORBO:
                tinta.append(None)
                continue
            if k in tapas:
                g = g.difference(shapely.union_all(tapas[k]))
            tinta.append(g)
        vivos = [k for k in range(len(tinta)) if tinta[k] is not None and not tinta[k].is_empty]
        arbol = shapely.STRtree([tinta[k] for k in vivos])
        dibujar = [k for k in vivos if solo is None or solo(self.el[k])]
        rellenos = []
        for k in dibujar:
            e = self.el[k]
            p = e['padre']
            if p is None or tinta[p] is None:
                continue
            t = e['t']
            w = t.ancho if t is not None else 1.5
            r = float(np.clip(0.3 * w, filete[0], filete[1]))
            raiz = Point(t.punto(0.0) if t is not None else np.array(e['g'].centroid.coords[0]))
            alc = (0.45 * t.L if t is not None else 6.0) + 3 * r
            caja = raiz.buffer(alc)
            a_ = tinta[p].intersection(caja)
            b_ = tinta[k].intersection(caja)
            if a_.is_empty or b_.is_empty:
                continue
            u = a_.union(b_)
            z = a_.buffer(r * 2.5, quad_segs=6).intersection(b_.buffer(r * 2.5, quad_segs=6))
            c = u.buffer(r, quad_segs=16).buffer(-r, quad_segs=16)
            fill = c.intersection(z).difference(u)
            if fill.is_empty:
                continue
            otros = [vivos[i] for i in arbol.query(fill.buffer(h)) if vivos[i] not in (k, p)]
            if otros:
                fill = fill.difference(shapely.union_all([tinta[o] for o in otros]).buffer(h))
            rellenos.append(fill)
        f = T.Forma.de_shapely(shapely.union_all([tinta[k] for k in dibujar] + rellenos))
        c = T.unir(self.cortes)
        return f, (c & f.engrosar(-TINTA_MIN)).abrir(0.3) if not c.vacia else c

    def densidad(self):
        g = shapely.union_all([e['g'] for e in self.el if e['nivel'] != ESTORBO])
        return g.intersection(self.region).area / self.region.area


def tapar_huecos(forma, area_max=6.0):
    """Rellena los huecos ENCERRADOS de menos de `area_max` mm² (manchitas negras sin forma que
    quedan donde se juntan raíces)."""
    g = T.como_forma(forma).a_shapely()
    out = []
    for p in getattr(g, 'geoms', [g]):
        if p.geom_type != 'Polygon':
            continue
        keep = [r for r in p.interiors if Polygon(r).area >= area_max]
        out.append(Polygon(p.exterior, keep))
    return T.Forma.de_shapely(shapely.union_all(out))


def reforzar_cuellos(forma, r=0.31, extra=0.22, vueltas=2):
    """Red de seguridad antes de exportar: tinta más angosta que 2·r mm que une DOS partes gruesas
    (un cuello, no una punta) se engruesa `extra` mm por lado."""
    g = T.como_forma(forma).a_shapely()
    for _ in range(vueltas):
        gruesa = g.buffer(-r, quad_segs=12).buffer(r, quad_segs=12)
        delgada = g.difference(gruesa)
        refuerzos = []
        for comp in getattr(delgada, 'geoms', [delgada]):
            if comp.is_empty or comp.area < 0.01:
                continue
            toque = comp.buffer(0.03).intersection(gruesa)
            n = len([p for p in getattr(toque, 'geoms', [toque]) if not p.is_empty and p.area > 1e-4])
            if n >= 2:
                refuerzos.append(comp.buffer(extra, quad_segs=8))
        if not refuerzos:
            break
        g = g.union(shapely.union_all(refuerzos))
    return T.Forma.de_shapely(g)


def limpiar_impresion(forma, hueco=0.4, hilo=0.27, mota=0.8):
    """Paso final antes de exportar: (1) cierra los huecos de menos de 2·`hueco` mm (canales y
    rendijas que la malla taparía; los huecos de diseño son de 0.9 mm y no se tocan); (2) quita
    las piezas sueltas de tinta más delgadas que 2·`hilo` mm o más chicas que `mota` mm; (3)
    engruesa los cuellos delgados."""
    g = shapely.make_valid(T.como_forma(forma).a_shapely()).buffer(0)
    g = g.buffer(hueco, quad_segs=16).buffer(-hueco, quad_segs=16).union(g)
    partes = []
    for p_ in getattr(g, 'geoms', [g]):
        if p_.is_empty or p_.buffer(-hilo).is_empty:
            continue
        x0, y0, x1, y1 = p_.bounds
        if max(x1 - x0, y1 - y0) < mota:
            continue
        partes.append(p_)
    g = shapely.make_valid(reforzar_cuellos(T.Forma.de_shapely(shapely.union_all(partes))).a_shapely()).buffer(0)
    g = g.buffer(hueco, quad_segs=16).buffer(-hueco, quad_segs=16).union(g)   # el refuerzo pudo angostar huecos
    g = shapely.make_valid(reforzar_cuellos(T.Forma.de_shapely(g)).a_shapely()).buffer(0)  # y el cierre, cuellos
    g = g.buffer(hueco, quad_segs=16).buffer(-hueco, quad_segs=16).union(g)
    return T.Forma.de_shapely(g)


# ================================================================ formas de apoyo

def sector(c, r0, r1, a0, a1, n=48):
    """Polígono (shapely) de sector de anillo entre radios r0..r1 y ángulos a0..a1 (grados)."""
    a = np.radians(np.linspace(a0, a1, n))
    cx, cy = c
    ext = np.stack([cx + r1 * np.cos(a), cy + r1 * np.sin(a)], 1)
    intr = np.stack([cx + r0 * np.cos(a[::-1]), cy + r0 * np.sin(a[::-1])], 1)
    return Polygon(np.vstack([ext, intr]))


def ojiva(base, ancho, alto, angulo=-90.0, apunte=0.9, n=40):
    """Arco apuntado (lanceta) de `ancho` × `alto` (shapely) con la base centrada en `base`,
    apuntando hacia `angulo` (grados; −90 = arriba). apunte: radio de los arcos en anchos."""
    r = ancho * apunte
    h_arco = math.sqrt(max(r * r - (r - ancho / 2) ** 2, 1e-9))
    y_arr = -max(alto - h_arco, 0)
    pts = [(-ancho / 2, 0), (-ancho / 2, y_arr)]
    for a in np.linspace(math.pi, math.pi + math.asin(min(h_arco / r, 1)), n):
        pts.append((-ancho / 2 + r + r * math.cos(a), y_arr + r * math.sin(a)))
    for a in np.linspace(-math.asin(min(h_arco / r, 1)), 0, n):
        pts.append((ancho / 2 - r + r * math.cos(a), y_arr + r * math.sin(a)))
    pts.append((ancho / 2, 0))
    g = Polygon(pts)
    g = shapely.affinity.rotate(g, angulo + 90, origin=(0, 0))
    return shapely.affinity.translate(g, *base)


def vesica(c, ancho, alto, angulo=90.0):
    """Almendra gótica (vesica): dos arcos que se cortan en punta (Forma). angulo = eje largo."""
    w, h = ancho / 2, alto / 2
    r = (w * w + h * h) / (2 * w)
    a = math.asin(h / r)
    t = np.linspace(-a, a, 80)
    der = np.stack([w - r + r * np.cos(t), r * np.sin(t)], 1)
    izq = np.stack([-(w - r + r * np.cos(t[::-1])), r * np.sin(t[::-1])], 1)
    pts = np.vstack([der, izq])
    pts = pts[:, ::-1] * np.array([1, 1])               # eje largo en x
    ang = math.radians(angulo)
    m = np.array([[math.cos(ang), -math.sin(ang)], [math.sin(ang), math.cos(ang)]])
    return T.Forma.de_poligonos([pts @ m.T + np.asarray(c, float)])


def rayo_s(centro, angulo, r0, r1, ancho, s=6.0, raiz=0.55, q=1.9, vientre=0.1):
    """Rayo de gloria con una ese leve (dobla `s`° hacia un lado y regresa): no es una regla."""
    a = math.radians(angulo)
    o = np.asarray(centro, float) + r0 * np.array([math.cos(a), math.sin(a)])
    L = r1 - r0
    k = s / L * 2.2
    c = T.espina_curvatura(o, angulo - s * 0.35, L, [k, k * 0.4, -k * 0.5, -k * 0.9])
    return T.Trazo(c, ancho, P(vientre, raiz, 0, 1.0, q))


import shapely.affinity  # noqa: E402


# ================================================================ 11 · espada de gloria (espalda)

def rosa_traceria(c, r=62.0, n=16, banda=5.0, r_anillo=33.0, w_anillo=2.8, r_cubo=13.0, nervio=(2.0, 3.0)):
    """Rosetón INVERTIDO: la tracería es tinta (banda exterior, anillo, nervios que se ensanchan hacia
    afuera, cabezas de lanceta en punta) y el vidrio es negro."""
    disco = Point(c).buffer(r, quad_segs=64)
    huecos = []
    for i in range(n):
        a0 = 360.0 * i / n - 90
        a1 = 360.0 * (i + 1) / n - 90
        am = (a0 + a1) / 2
        # vidrio de adentro: entre el cubo y el anillo
        s_in = sector(c, r_cubo + 1.0, r_anillo - w_anillo / 2, a0, a1)
        huecos.append(s_in.buffer(-nervio[0] / 2, join_style=2))
        # lanceta de afuera: entre el anillo y la banda, con cabeza apuntada
        r_a, r_b = r_anillo + w_anillo / 2, r - banda
        s_out = sector(c, r_a, r_b, a0, a1).buffer(-(nervio[0] + nervio[1]) / 4, join_style=2)
        ancho_cab = 2 * (r_b - 10) * math.sin(math.radians(180.0 / n)) - nervio[1]
        am_r = math.radians(am)
        base = (c[0] + (r_a + 1) * math.cos(am_r), c[1] + (r_a + 1) * math.sin(am_r))
        cab = ojiva(base, ancho_cab * 1.25, r_b - r_a - 1.6, angulo=am, apunte=0.85)
        huecos.append(s_out.intersection(cab))
    g = disco.difference(shapely.union_all(huecos))
    return T.Forma.de_shapely(g)


def gavilan(c, s, largo=90.0, ancho=13.0, caida=20.0, barbas_=((0.52, 13), (0.68, 9))):
    """Brazo de la guarda: sale horizontal, baja `caida`° hacia la hoja, se afina de 13 a 6 mm y
    termina en navaja; bisel de arriba sólido y el de abajo achurado; 2 barbas abajo."""
    ang0 = 0.0 if s > 0 else 180.0
    cc = T.clotoide(c, ang0, largo, s * caida, tension=1.3)

    def pf(u):
        u = np.asarray(u, float)
        cuerpo = 1 - 0.54 * np.clip(u / 0.8, 0, 1)
        x = np.clip((1 - u) / 0.2, 0, 1)
        return np.where(u < 0.8, cuerpo, 0.46 * T._h(x, 1.9))
    t = T.Trazo(cc, ancho, pf, tapa='plana')
    f = biselar(t, solido=1 if s > 0 else -1, achurado=(0.1, 0.72), angulo_ach=58, banda=1.0)
    lado_abajo = -1 if s > 0 else 1
    bs = [T.brotar(t, u, lado_abajo, L, giro=-8, angulo=32, ancho=max(1.6, t.ancho_en(u) * 0.42), tension=1.0,
                   suelta=0.28, vientre=0.08, q=1.9) for u, L in barbas_]
    return filete_local(f, bs, r=0.7), t


def espada(cx=0.0, yg=-92.0, y_punta=205.0, hoja=23.0):
    """Espada vertical, punta abajo: hoja de 23 mm con bisel sólido y bisel achurado, canal de
    4.5 mm que se vuelve arista; guarda de gavilanes caídos con barbas; gema de almendra engastada;
    puño con alambre en diagonal; pomo con remate en punta."""
    hojaf, th = hoja_biselada((cx, yg + 5), (cx, y_punta), hoja, perfil_hoja(1.0, 0.84, 0.8, 1.6),
                              canal=(0.035, 0.5, 4.5), arista=42.0, achurado=(0.0, 0.72), solido=1)
    piezas = [hojaf]
    for s in (1, -1):
        g, _ = gavilan((cx + s * 8, yg), s)
        piezas.append(g)
    # puño con alambre en diagonal (rajas de 1 mm)
    yp0, yp1 = yg - 8, yg - 56
    puno = T.Trazo(np.array([[cx, yp0], [cx, yp1]]), 11.5, P(0.5, 0.86, 0.86, 0.6, 0.6), tapa='plana').forma()
    rajas = [T.Trazo(np.array([[cx - 7, y + 2.6], [cx + 7, y - 2.6]]), 1.05, T.perfil_constante()).forma()
             for y in np.arange(yp1 + 3.5, yp0 - 1, 4.6)]
    puno = cortar(puno, T.unir(rajas), tinta=0.0)
    # pomo: tuerca en almendra con canal, collarín y remate en punta de 18 mm con dos garfios
    y_pomo = yp1 - 8.5
    pomo = vesica((cx, y_pomo), 15, 18, angulo=90)
    pomo = pomo - vesica((cx, y_pomo), 4.4, 11, angulo=90)
    collar = T.Trazo(np.array([[cx - 8, yp1 - 0.6], [cx + 8, yp1 - 0.6]]), 2.6, P(0.5, 0.6, 0.6, 1, 1))
    pua_sup = T.Trazo(np.array([[cx, y_pomo - 6], [cx, y_pomo - 9 - 18]]), 6.5, P(0.1, 0.7, 0, 1.0, 1.9))
    garfios = [gancho((cx + s * 1.6, y_pomo - 10.5), -90 + s * 62, 13, 3.0, vueltas=0.28, sentido=s, crec=3.5,
                      raiz=0.9, vientre=0.1) for s in (1, -1)]
    cabeza = T.unir(pomo, pua_sup, garfios)
    cabeza = T.cruzar(cabeza, collar, hueco=HUECO)
    empuñadura = T.cruzar(cabeza, puno, hueco=HUECO)
    # escudete (langet) facetado sobre el cruce: punta hacia la hoja y remate corto hacia arriba;
    # una cara sólida y la otra achurada, como la hoja (nada de gema en ojo)
    esc = shapely.union_all([ojiva((cx, yg - 4), 21, 30, angulo=90, apunte=0.95).buffer(0.01),
                             ojiva((cx, yg - 3.6), 21, 13, angulo=-90, apunte=0.8).buffer(0.01)]).buffer(-0.01)
    esc_t = T.Trazo(np.array([[cx, yg - 16.5], [cx, yg + 36]]), 21, T.perfil_constante())
    sol = esc.intersection(_semiplano((cx, 0), (1, 0), 1))
    lado_a = esc.intersection(_semiplano((cx, 0), (1, 0), -1))
    core = esc.buffer(-1.1)
    band = lado_a.difference(core)
    zona = lado_a.intersection(core).difference(sol.buffer(HUECO))
    lin = achurar(zona.union(band.intersection(zona.buffer(0.45))), 90 + 65, band, fin=0.12)
    joya = T.Forma.de_shapely(shapely.union_all([sol, band])) | lin
    del esc_t
    f = capas(T.unir(piezas), empuñadura, (joya, 'opaca'))
    return f, th


def pieza_11(semilla=1):
    """Espalda (~32 × 42 cm): espada vertical con gloria de rayos, rosetón de tracería y filigrana
    LIMPIA en forma de escudo, puesta a mano (mitad derecha, reflejada): 4 troncos en C y 2
    enredaderas que se cruzan; volutas que cuelgan de los troncos y rematan en aguja; una rama que
    cruza el tronco de arriba junto a la guarda; pinchos rectos; y 3-5 espinas grandes por tramo
    en el lado convexo. Sin venas recortadas ni púas chicas."""
    C = (0.0, -92.0)
    esp, th = espada(0, C[1], 205)
    # rayos de gloria: 3 largos (100/70/45 %) y 3 anchos, con ese leve y separación irregular
    def rmax(phi):
        return min(118 + 46 * math.sin(math.radians(min(phi, 90))) ** 1.2, 148 / max(math.sin(math.radians(phi)), 0.2))
    phis = [10.5, 19.0, 28.5, 37.0, 46.5, 55.0, 64.5, 73.5]
    clases = [(0.45, 2.2), (1.0, 5.5), (0.45, 2.2), (0.7, 3.5), (0.45, 2.2), (1.0, 5.5), (0.45, 2.2), (0.7, 3.5)]
    rayos = []
    for i, (phi, (k, w)) in enumerate(zip(phis, clases)):
        r1 = 60 + (rmax(phi) - 60) * k
        rayos.append(rayo_s(C, -90 + phi, 59, r1, w, s=6 + (i % 3)))
    ray = T.simetrico(T.unir(rayos))
    rosa = rosa_traceria(C, 62)
    G = filigrana_11(esp)
    fo, _ = G.forma()
    fil = T.simetrico(fo)
    return capas(ray, rosa, fil, esp)


def filigrana_11(esp, semilla=1, rellenar=True, espinar=True):
    """Crecimiento de la filigrana de la pieza 11 (mitad derecha) según `P11`."""
    G = Crecer(Polygon(P11['region']), esp.a_shapely(), hueco=HUECO, semilla=semilla, cruces=0.8)
    for pts, gi, lg, w, rz in P11['troncos']:
        f, t = vid(espina_gancho(pts, gi, lg, crec=0.9), w, vientre=0.2, raiz=rz, medio=0.55, q=1.7, sesgo=0.18,
                   espinas=0)
        G.tejer(t, f.a_shapely(), 0)
    nombres = {}
    for k, (padre, pts, gi, lg, w) in enumerate(P11['ramas']):
        nombres['r%d' % k] = secundaria(G, nombres[padre] if isinstance(padre, str) else padre, pts, gi, lg, w)
    # los huecos que quedan se llenan con volutas que brotan del trazo más cercano (de las grandes
    # a las chicas; las chicas solo cerca del centro)
    if rellenar:
        for dm in P11['huecos']:
            G.rellenar(rondas=2, por_ronda=30, d_min=dm, ancho=P11['ancho_rell'], ancho_min=3.0, ancho_max=7.0,
                       giro=(240, 330), alcance=(1.3, 2.0), filtro=P11['filtro'])
    G.region = G.region.buffer(14)              # las espinas de la orilla pueden salir del escudo
    if espinar:
        n = G.espinar_limpio(cada=P11['cada'], ancho_trazo=2.8, u=(0.1, 0.78))
        print('  filigrana 11: %d elementos, %d espinas, %d cruces' % (len(G.el) - n, n, len(G.cruces)))
    G.nombres = nombres
    return G


# troncos de la pieza 11: (guía, giro de la voluta, largo de la voluta, ancho, ancho en la raíz)
# ramas puestas a mano de la pieza 11: (padre, guía, giro de la voluta, largo de la voluta, ancho);
# padre = índice del tronco (0 arriba … 3 abajo) o None (nace de la espada); giro 0 = pincho recto
P11 = dict(region=[(4, -74), (70, -80), (130, -80), (156, -66), (160, -30), (148, 8), (124, 44), (94, 78), (62, 108),
                   (36, 134), (18, 152), (4, 154)],
           troncos=[([(2, -50), (44, -58), (96, -56), (130, -40), (142, -18)], 225, 50, 18, 0.75),
                    ([(2, 8), (30, 22), (62, 42), (92, 46), (112, 34)], -215, 40, 13.5, 0.75),
                    ([(2, 58), (24, 67), (46, 82), (60, 98)], 205, 32, 10.5, 0.75),
                    ([(2, 102), (14, 112), (22, 124)], -195, 22, 7.0, 0.75),
                    ([(2, 40), (24, 26), (46, 10), (66, -6)], 200, 30, 6.0, 0.9),       # cruza B
                    ([(2, 92), (20, 78), (38, 62), (52, 52)], 190, 22, 4.8, 0.9)],      # cruza C
           cada=40.0, huecos=(15, 12, 10, 8.5, 7.5), ancho_rell=(0.42, 0.56),
           filtro=lambda x, y, d: (y > -46 or x < 60) and d >= 7.5 + 0.05 * max(0.0, math.hypot(x, y + 80) - 50),
           ramas=[
    (None, [(2, -4), (14, -16), (24, -30), (32, -46), (40, -62), (52, -74), (66, -79)], 165, 16, 6.0),  # r0 cruza A
    (0, [(46, -56), (51, -44), (54, -32), (52, -20)], -230, 30, 8.0),                 # r1 voluta junto a la guarda
    (0, [(80, -56), (90, -46), (98, -34), (100, -22)], 220, 28, 8.0),                 # r2 voluta de en medio
    (0, [(72, -56), (74, -46), (75, -36), (76, -26)], 0, 0, 5.5),                      # r3 pincho colgante
    (1, [(80, 46), (88, 54), (90, 64), (86, 72)], 210, 22, 5.5),                      # r4
    (2, [(40, 76), (45, 86), (47, 96), (45, 104)], -200, 18, 5.0),                    # r5
    (None, [(2, 126), (10, 134), (18, 146), (25, 160)], 0, 0, 5.0),                   # r6 pincho de la punta
    (0, [(122, -42), (117, -32), (112, -22), (111, -12)], -200, 16, 5.0),             # r7 voluta junto a la curva de A
])


# ================================================================ 12 · collar de espinas

def dije(c, k=1.0):
    """Dije central propio: argolla que cuelga de la cadena, empuñadura corta, gavilanes que se
    doblan hacia abajo en garfio (con una barba arriba) y hoja de daga de ~38 mm con un bisel
    sólido y el otro achurado. `c` = punto de la cadena del que cuelga."""
    cx, cy = c
    y_g = cy + 13.5 * k                      # guarda
    arg = shapely.affinity.scale(Point(cx, cy + 6.2 * k).buffer(1.0, quad_segs=24), 3.6 * k, 4.6 * k)
    argolla = T.Forma.de_shapely(arg.difference(arg.buffer(-1.7)))
    puno = T.Trazo(np.array([[cx, cy + 10.3 * k], [cx, y_g + 1.0]]), 4.2 * k, T.perfil_constante(),
                   tapa='plana').forma()
    hoja, th = hoja_biselada((cx, y_g + 1.2), (cx, y_g + 40 * k), 9.0 * k, perfil_hoja(1.0, 0.86, 0.55, 1.4),
                             canal=None, achurado=(0.05, 0.6), solido=1, banda=0.95, angulo_ach=62)
    gav = []
    for s in (1, -1):
        guia = espina_gancho([(cx, y_g), (cx + s * 6 * k, y_g - 0.6 * k), (cx + s * 12 * k, y_g + 1.4 * k)],
                             s * 175, 11 * k, crec=1.4)
        f, _, t = tronco_guia(guia, 4.6 * k, raiz=1.0, vientre=0.3, medio=0.62, vena=False, n_puas=0,
                              barb=((0.48, 6.0 * k),), filete=0.5, ancho_barba=0.5)
        gav.append(f)
    cuerpo = T.unir(gav, puno)
    return capas(argolla, cuerpo, (hoja, 'opaca'))


def cadena_espinas(A=124.0, B=43.0, c0=4.0, ancho=(3.5, 5.5), fin=30.0):
    """Rama de espinas que sigue un arco de elipse (una sola curva continua, sin quiebres). Su ancho
    respira entre 3.5 y 5.5 mm y en los últimos `fin` mm se afina a cero. Devuelve (Trazo, y(x))."""
    a = np.linspace(math.pi * 0.985, math.pi * 0.015, 1400)
    xs, ys = A * np.cos(a), -c0 + B * np.sin(a)
    guia = np.stack([xs, ys], 1)
    L = T.largo(guia)
    f_fin = fin / L

    def pf(u):
        u = np.asarray(u, float)
        r = (ancho[0] + (ancho[1] - ancho[0]) * (0.5 + 0.5 * np.cos(2 * math.pi * (u - 0.5) * 3.0))) / ancho[1]
        x = np.clip(np.minimum(u, 1 - u) / f_fin, 0, 1)
        return r * T._h(x, 1.3)
    t = T.Trazo(guia, ancho[1], pf)
    return t, (lambda x: float(np.interp(x, xs, ys)))


def _local(cad, u, pts):
    """Puntos (a lo largo, hacia abajo) en el marco local de la cadena en u → coordenadas reales.
    'hacia abajo' es la normal derecha de la cadena (que va de izquierda a derecha)."""
    p0 = cad.punto(u)
    t = cad.tangente(u)
    n = -cad.normal(u)                      # normal derecha = hacia abajo
    return [tuple(p0 + a * t + b * n) for a, b in pts]


def colgante(cad, u, tipo, h, w):
    """Colgante que nace de la cadena en u: 'pincho' (gota de navaja de largo h: cuello delgado,
    vientre arriba y punta de aguja) o 'tridente' (pincho central más corto y dos volutas que se
    abren hacia afuera y suben, como una flor de lis invertida). Devuelve la forma."""
    if tipo == 'pincho':
        t = T.Trazo(T.catmull_rom(_local(cad, u, [(0, -1.0), (0.04 * h, 0.5 * h), (0.1 * h, h)])), w,
                    P(0.26, 0.45, 0.0, 1.0, 1.7))
        return t.forma()
    partes = [T.Trazo(T.catmull_rom(_local(cad, u, [(0, -1.0), (0.02 * h, 0.35 * h), (0.05 * h, 0.66 * h)])),
                      0.85 * w, P(0.3, 0.45, 0.0, 1.0, 1.7)).forma()]
    for s in (1, -1):
        pts = _local(cad, u, [(s * 0.2 * w, -0.8), (s * 1.0 * w, 0.32 * h), (s * 1.9 * w, 0.68 * h)])
        f, _ = vid(espina_gancho(pts, -s * 200, 0.32 * h, crec=1.6), 0.7 * w, vientre=0.2, raiz=0.6, medio=0.45,
                   q=1.8, sesgo=0.1, espinas=0)
        partes.append(f)
    return T.unir(partes)


def pieza_12(semilla=3):
    """Cuello (~25 × 10 cm): collar de joyería bajo el cuello. Una rama de espinas sigue un arco
    continuo y se afina a cero en las puntas, con POCAS espinas grandes arriba (5 por lado, 5-8.5
    mm, curvas hacia la punta, a distancias desiguales). De ella cuelgan, alternados y cada vez
    más chicos hacia las puntas, gotas de navaja y tridentes (pincho central y dos volutas que se
    abren y rematan en aguja, como flor de lis invertida); al centro cuelga un dije propio."""
    cad, yc = cadena_espinas()
    esp = []
    for u, L in P12['espinas_cadena']:
        esp.append(espina_limpia(cad, u, 1, L, ancho=min(0.3 * L, 0.7 * cad.ancho_en(u) + 0.5), angulo=44,
                                 curva=24))
    col = []
    for u, tipo, h, w in P12['colgantes']:
        col.append(colgante(cad, u, tipo, h, w))
    esp = T.unir(esp)
    col = T.unir(col)
    cadena = filete_local(cad, [col, col.espejo(0)], r=1.6)        # rincón suave donde cuelgan
    cadena = filete_local(cadena, [esp, esp.espejo(0)], r=0.6)
    todo = T.Forma.de_shapely(shapely.make_valid(cadena.a_shapely()).buffer(0))
    dj = dije((0, 40.0))
    return capas(todo, dj)


# espinas de la cadena (u a lo largo del arco, largo en mm); colgantes (u, tipo, largo, ancho)
# de la mitad derecha, cada vez más chicos hacia la punta
P12 = dict(espinas_cadena=[(0.56, 7.5), (0.625, 5.5), (0.705, 8.5), (0.77, 6.0), (0.86, 5.0)],
           colgantes=[(0.59, 'pincho', 25, 4.4), (0.665, 'tridente', 19, 4.4), (0.745, 'pincho', 15, 3.4),
                      (0.825, 'tridente', 12, 3.4), (0.895, 'pincho', 7, 2.6)])


# ================================================================ 13 · cruz de navajas

def brazo_navajas(c, ang, largo, ancho, flancos=(0.75, 0.55), abre=12.0, solido=1, desde=0.0,
                  achurado=(0.06, 0.66), canal=(0.08, 0.45, 2.4)):
    """Brazo de cruz hecho de un MANOJO de 3 navajas: la del centro (100 %) con bisel achurado y
    dos de flanco más cortas (fracciones `flancos`, izquierda y derecha) que se abren `abre`° y
    pasan por detrás con hueco; sus tres puntas forman un remate trilobulado afilado."""
    a = math.radians(ang)
    d = np.array([math.cos(a), math.sin(a)])
    n = np.array([-d[1], d[0]])
    o = np.asarray(c, float)
    centro, th = hoja_biselada(o + d * desde, o + d * largo, ancho, perfil_hoja(1.0, 0.82, 0.74, 1.5),
                               canal=canal, arista=22.0, achurado=achurado, solido=solido,
                               banda=1.0, w_arista=0.95)
    flanco = []
    for s, fr in zip((1, -1), flancos):
        if not fr:
            continue
        x0 = max(desde + 10.0, largo * 0.3)              # nacen detrás de la hoja central
        L = max(largo * fr - x0, 14.0)
        wf = ancho * 0.62
        b = o + d * x0 + n * s * (0.5 * ancho + 0.5 * wf - 2.2)
        t = T.Trazo(T.clotoide(b, ang + s * abre, L, -s * abre * 0.4, 1.3), wf, perfil_hoja(0.95, 0.85, 0.42, 1.25))
        f = t.forma() - T.Trazo(t.tramo(0.1, 0.7), 1.0, T.perfil_constante(), minimo=1.0).forma()
        flanco.append(f)
    return capas(T.unir(flanco), (centro, 'opaca')), th


def corona_trenzada(r=23.0, amp=2.6, n=3, ancho=2.7, libre=11.0):
    """Corona de espinas: dos hebras que ondulan alrededor del centro y se cruzan 2·n veces (una
    por encima y otra por debajo, alternando); espinas hacia afuera en las crestas."""
    th = np.linspace(0, 2 * math.pi, 721)
    hebras, trazos = [], []
    for i in range(2):
        rr = r + amp * np.sin(n * th + i * math.pi)
        pts = np.stack([rr * np.cos(th), rr * np.sin(th)], 1)
        t = T.Trazo(pts, ancho, T.perfil_constante(), tapa='redonda')
        trazos.append(t)
        hebras.append(t.forma().a_shapely())
    # cruces en sin(n·th)=0
    cortes = [[], []]
    for k in range(2 * n):
        ang = k * math.pi / n
        pc = Point(r * math.cos(ang), r * math.sin(ang))
        arriba = k % 2
        zona = hebras[arriba].intersection(pc.buffer(ancho * 2.2)).buffer(HUECO, quad_segs=12)
        cortes[1 - arriba].append(zona)
    tinta = []
    for i in range(2):
        g = hebras[i].difference(shapely.union_all(cortes[i]))
        tinta.append(T.Forma.de_shapely(g))
    # espinas LIMPIAS: en cada cresta exterior de cada hebra, una grande y una chica a distancia
    # desigual (antes eran tres púas chicas por cresta y se veía peludo)
    esp = []
    for i, t in enumerate(trazos):
        for k in range(n):
            # crestas de la hebra i: n·th + iπ = π/2 + 2πk
            th0 = (math.pi / 2 + 2 * math.pi * k - i * math.pi) / n
            for dth, L, w in ((0.03, 7.0, 2.4), (-0.23, 4.2, 1.8)):
                u = ((th0 + dth) % (2 * math.pi)) / (2 * math.pi)
                p_ = t.punto(u)
                nn = t.normal(u)
                lado = 1 if nn @ p_ > 0 else -1
                es = espina_limpia(t, u, lado, L, ancho=w, angulo=50, curva=26)
                # sin espinas encima de los brazos de la cruz (dejaban rayitas al cortar las capas)
                if any(abs(q[1]) < libre or abs(q[0]) < libre for q in (es.punto(0.55), es.punto(1.0))):
                    continue
                esp.append(es)
    return T.unir(tinta, esp)


def foco_13():
    """La cruz de navajas y la corona trenzada del centro, ya entrelazadas (una sola forma)."""
    C = (0.0, 0.0)
    arr, _ = brazo_navajas(C, -90, 92, 13, (0.75, 0.55), abre=5, solido=1)
    der, _ = brazo_navajas(C, 0, 80, 12, (0.55, 0.75), abre=5, solido=1)
    izq, _ = brazo_navajas(C, 180, 80, 12, (0.75, 0.55), abre=5, solido=-1)
    abj, _ = brazo_navajas(C, 90, 182, 14, (0.0, 0.0), solido=-1, achurado=(0.05, 0.36),
                           canal=(0.05, 0.55, 2.4))
    horiz = T.unir(der, izq)
    vert = T.unir(arr, abj)
    cruz = capas(horiz, vert)
    corona = corona_trenzada(r=24.0, amp=3.0, ancho=3.1)
    # la corona pasa por encima de los brazos laterales y por debajo del vertical
    zona_h = Polygon([(-60, -9), (60, -9), (60, 9), (-60, 9)])
    zona_v = Polygon([(-9, -60), (9, -60), (9, 60), (-9, 60)])
    cg, crz = corona.a_shapely(), cruz.a_shapely()
    crz = crz.difference(cg.intersection(zona_h).buffer(HUECO))
    cg = cg.difference(silueta(T.Forma.de_shapely(crz)).a_shapely().intersection(zona_v).buffer(HUECO))
    cruz, corona = T.Forma.de_shapely(crz), T.Forma.de_shapely(cg)
    return T.unir(cruz, corona)


def pieza_13(semilla=5):
    """Pecho (~18 × 28 cm): cruz de fuste largo con brazos de navajas en manojo (3 por brazo,
    escalonadas 100/75/55 %) con remate trilobulado; al cruce, una corona de espinas trenzada como
    único foco. Detrás, un ANILLO de filigrana LIMPIA (segunda vuelta): dos enredaderas en C por
    lado que pasan por detrás de la cruz y rematan en voluta con aguja junto al brazo, volutas
    que entran al anillo, dos enredaderas que cruzan el anillo junto al fuste (entrelazado) y
    pinchos que salen hacia afuera; 3-5 espinas grandes por tramo en el lado convexo."""
    foco = foco_13()
    G = filigrana_13(foco, semilla)
    fo, _ = G.forma()
    return capas(T.simetrico(fo), foco)


def filigrana_13(foco, semilla=5, rellenar=True, espinar=True):
    """Crecimiento del anillo de la pieza 13 (mitad derecha) según `P13`."""
    reg = (Point(0, 0).buffer(P13['r_ext']).intersection(_semiplano((1.4, 0), (1, 0), 1))
           .difference(Point(0, 0).buffer(P13['r_int'])))
    G = Crecer(reg, foco.engrosar(0.2).a_shapely(), hueco=HUECO, semilla=semilla, cruces=0.8)
    for pts, gi, lg, w, rz in P13['troncos']:
        f, t = vid(espina_gancho(pts, gi, lg, crec=1.0), w, vientre=0.2, raiz=rz, medio=0.55, q=1.7, sesgo=0.18,
                   espinas=0)
        G.tejer(t, f.a_shapely(), 0)
    nombres = {}
    for k, (padre, pts, gi, lg, w) in enumerate(P13['ramas']):
        nombres['r%d' % k] = secundaria(G, nombres[padre] if isinstance(padre, str) else padre, pts, gi, lg, w)
    if rellenar:
        for dm in P13['huecos']:
            G.rellenar(rondas=2, por_ronda=30, d_min=dm, ancho=(0.4, 0.55), ancho_min=2.6, ancho_max=5.0,
                       giro=(240, 320), alcance=(1.3, 1.9))
    G.region = G.region.buffer(10)
    if espinar:
        n = G.espinar_limpio(cada=P13['cada'], ancho_trazo=2.6, u=(0.1, 0.78), tam=(4.0, 8.5), extra=2.6)
        print('  anillo 13: %d elementos, %d espinas, %d cruces' % (len(G.el) - n, n, len(G.cruces)))
    G.nombres = nombres
    return G


# anillo de la pieza 13 (mitad derecha). troncos: (guía, giro de la voluta, largo de la voluta,
# ancho, ancho en la raíz); ramas: (padre, guía, giro, largo de la voluta, ancho), giro 0 = pincho
P13 = dict(r_int=29.0, r_ext=66.0, cada=24.0, huecos=(10, 8.5),
           troncos=[([(2, -57), (22, -55), (40, -45), (52, -30), (56, -14)], 210, 24, 7.5, 0.8),
                    ([(2, 57), (22, 55), (40, 45), (52, 30), (56, 14)], -210, 24, 7.5, 0.8)],
           ramas=[
    (None, [(2, -33), (14, -42), (26, -55), (38, -66), (52, -73)], 0, 0, 5.2),        # r0 cruza A y sale
    (None, [(2, 35), (14, 44), (26, 56), (37, 65), (48, 70)], 0, 0, 4.8),            # r1 cruza B y sale
    (0, [(46, -39), (42, -34), (40, -28), (41, -22)], 195, 17, 4.4),                 # r2 voluta que cuelga
    (1, [(46, 39), (42, 34), (40, 28), (41, 22)], -195, 17, 4.4),                     # r3
])


# ================================================================ 14 · tira de manga

def corona_espinas(c, k=1.0):
    """Remate de arriba: corona de espinas. Una media luna cóncava hacia arriba de la que suben
    cinco espinas en abanico (la del centro más alta) que se abren hacia afuera."""
    cx, cy = c
    base = T.Trazo(T.catmull_rom([(cx - 16 * k, cy - 6 * k), (cx - 8 * k, cy - 0.5 * k), (cx, cy + 1.2 * k),
                                  (cx + 8 * k, cy - 0.5 * k), (cx + 16 * k, cy - 6 * k)]), 4.6 * k,
                   P(0.5, 0.0, 0.0, 1.5, 1.5))
    puntas = [T.Trazo(T.clotoide((cx, cy), -90, 40 * k, 0, 1.0), 6.0 * k, P(0.08, 0.7, 0, 1.0, 1.9))]
    for s in (1, -1):
        puntas.append(gancho((cx + s * 5 * k, cy - 1 * k), -90 + s * 16, 28 * k, 4.4 * k, vueltas=0.08, sentido=s,
                             crec=2.0, raiz=0.8, vientre=0.1, punta=0.5))
        puntas.append(gancho((cx + s * 10.5 * k, cy - 2.5 * k), -90 + s * 38, 19 * k, 3.4 * k, vueltas=0.1, sentido=s,
                             crec=2.0, raiz=0.8, vientre=0.1, punta=0.5))
        puntas.append(gancho((cx + s * 13 * k, cy - 3 * k), s * 25 if s > 0 else 180 - 25, 14 * k, 2.8 * k,
                             vueltas=0.22, sentido=s, crec=2.4, raiz=0.8, vientre=0.1))
    return filete_local(base, puntas, r=0.8)


def nudo_espinas(c, k=1.0):
    """Nudo de espinas sobre el tallo: un verticilo de púas (sin cuenta): dos grandes que suben
    hacia afuera curvándose y dos chicas que bajan, en 3 tamaños; todas nacen del tallo con filete."""
    cx, cy = c
    seg = T.Trazo(np.array([[cx, cy - 7 * k], [cx, cy + 7 * k]]), 4.4 * k, T.perfil_constante(), tapa='plana')
    ramas = []
    for s in (1, -1):
        ramas.append(T.Trazo(T.clotoide((cx + s * 1.2 * k, cy - 1.0 * k), -90 + s * 52, 11 * k, s * 16, 1.2),
                             3.4 * k, P(0.05, 0.9, 0, 1.0, 1.9)))
        ramas.append(T.Trazo(T.clotoide((cx + s * 1.2 * k, cy + 3.2 * k), 90 - s * 58, 6.5 * k, -s * 14, 1.2),
                             2.6 * k, P(0.05, 0.9, 0, 1.0, 1.9)))
        ramas.append(T.Trazo(T.clotoide((cx + s * 1.2 * k, cy - 5.0 * k), -90 + s * 28, 4.2 * k, s * 8, 1.2),
                             1.9 * k, P(0.05, 0.9, 0, 1.0, 1.9)))
    return filete_local(seg, ramas, r=0.6)


def daga_barbada(cx, y_guarda, y_punta, ancho=13.0):
    """Daga de abajo: gavilanes cortos que caen con punta de navaja y una barba; hoja con bisel
    achurado, dos pares de barbas hacia atrás junto a la guarda y punta de navaja larga."""
    hojaf, th = hoja_biselada((cx, y_guarda + 2), (cx, y_punta), ancho, perfil_hoja(1.0, 0.72, 0.52, 1.35),
                              canal=(0.04, 0.3, 2.6), arista=30.0, achurado=(0.0, 0.5), solido=1, banda=1.0,
                              w_arista=0.95)
    piezas = [hojaf]
    for s in (1, -1):
        g, _ = gavilan((cx + s * 3, y_guarda), s, largo=26, ancho=6.5, caida=24, barbas_=((0.55, 7.5),))
        piezas.append(g)
        for u, L in ((0.1, 11), (0.2, 8)):
            p0 = th.punto(u) + s * np.array([th.ancho_en(u) / 2 - 1.0, 0])
            piezas.append(T.Trazo(T.clotoide(p0, -90 + s * 28, L, s * 10, 1.2), 3.0, P(0.06, 0.8, 0, 1.0, 1.9)))
    return T.unir(piezas)


def pieza_14(semilla=11):
    """Manga (~9 × 50 cm): tira vertical. Corona de espinas arriba, un tallo que se afina de 5.5 a
    3.5 mm, cuatro módulos que se achican hacia el puño (1, 0.85, 0.72, 0.6) separados por nudos de
    espinas, y una daga barbada abajo. En los módulos 1 y 3 dos eses se cruzan sobre el tallo
    (una por encima, otra por debajo) y rematan en ganchos que apuntan hacia arriba; en el 2 dos
    rizos cuelgan de arriba; en el 4 dos garras suben en V. La filigrana crece alrededor."""
    y_top, y_guarda, y_punta = 44.0, 392.0, 497.0
    tallo = T.Trazo(np.array([[0, y_top - 4], [0, y_guarda]]), 5.5, lambda u: 1 - (2.0 / 5.5) * np.asarray(u))
    corona = corona_espinas((0, y_top - 2), 1.0)
    # módulos: (y_arriba, escala, tipo)
    mods = []
    y = y_top + 6
    ks = (1.0, 0.85, 0.72, 0.6)
    H = (y_guarda - 4 - y) / sum(ks)              # alto + hueco del módulo de escala 1
    for k, tipo in zip(ks, ('x', 'cuelga', 'x', 'v')):
        h = (H - 9) * k
        mods.append((y, k, tipo, h))
        y += H * k
    nudos = [nudo_espinas((0, m[0] + m[3] + 3.5 * m[1]), m[1]) for m in mods[:-1]]
    eses_d, eses_i, otros = [], [], []
    # segunda vuelta: las eses, rizos y garras son enredaderas LIMPIAS (`vid`): cuerpo liso que se
    # afila, remate en voluta con aguja y 2-3 espinas grandes en el lado convexo (sin barbas ni
    # púas chicas)
    for y0, k, tipo, h in mods:
        if tipo == 'x':
            pts = [(-15 * k, y0 + 6 * k), (-6 * k, y0 + 20 * k), (6 * k, y0 + 38 * k), (17 * k, y0 + 56 * k),
                   (22 * k, y0 + 70 * k)]
            f, t = vid(espina_gancho(pts, -215, 34 * k, crec=0.9), 6.5 * k, raiz=0.0, vientre=0.28, medio=0.6,
                       q=1.7, sesgo=0.18, espinas=3, u_esp=(0.42, 0.72), semilla=int(y0), tam=(3.5, 7.5))
            eses_d.append((f, t))
            eses_i.append((f.espejo(0), t.espejo(0)))
        elif tipo == 'cuelga':
            pts = [(1.5, y0 + 4 * k), (12 * k, y0 + 0 * k), (26 * k, y0 + 8 * k), (31 * k, y0 + 30 * k)]
            f, t = vid(espina_gancho(pts, 215, 40 * k, crec=0.9), 6.5 * k, raiz=0.8, vientre=0.2, medio=0.6,
                       q=1.7, sesgo=0.18, espinas=3, u_esp=(0.2, 0.62), semilla=int(y0), tam=(3.5, 7.5))
            otros.append((f, t))
        else:
            pts = [(1.5, y0 + h * 0.95), (8 * k, y0 + h * 0.66), (17 * k, y0 + h * 0.4), (26 * k, y0 + h * 0.2)]
            f, t = vid(espina_gancho(pts, 60, 20 * k, crec=1.4), 6.0 * k, raiz=0.8, vientre=0.2, medio=0.55,
                       q=1.7, sesgo=0.18, espinas=2, u_esp=(0.3, 0.66), semilla=int(y0), tam=(3.5, 7.0))
            otros.append((f, t))
    # tejido: el tallo queda abajo, la ese izquierda en medio y la derecha encima
    base = capas(tallo.forma(), T.unir([f for f, _ in eses_i]), T.unir([f for f, _ in eses_d]))
    base = T.unir(base, [f for f, _ in otros], [f.espejo(0) for f, _ in otros])
    # filigrana (mitad derecha): POCAS volutas que brotan de las eses, rizos y garras, de una sola
    # generación, con remate en aguja; los huecos grandes se llenan con volutas medianas
    reg = Polygon([(1.6, y_top + 2), (43.5, y_top + 2), (43.5, y_guarda - 8), (1.6, y_guarda - 8)])
    daga = daga_barbada(0, y_guarda, y_punta)
    obst = T.unir(corona, nudos, daga).engrosar(0.3).a_shapely()
    G = Crecer(reg, obst, hueco=HUECO, semilla=semilla, cruces=0.6)
    G.cruza_nivel0 = False
    G.agregar(tallo, tallo.forma().a_shapely(), 0)
    raices = []
    for f, t in eses_d + eses_i + otros:
        i = G.agregar(t, f.a_shapely(), 0)
        conv = lado_convexo(t, 0.2, 0.7)
        sc = t.ancho / 6.5
        for u, l in ((0.24, -conv), (0.46, -conv), (0.62, conv)):
            if t.punto(u)[0] > 3:
                raices.append((i, u, l, 30 * sc, 0.62 * t.ancho_en(u)))
    G.ramas(raices, angulo=(30, 44), vueltas=((0.55, 0.7), (0.5, 0.66)), crec=(2.0, 2.8),
            encoger=(1.0, 0.82, 0.66), hijos=((0.3, -1, 0.5, 0.66),), ancho_min=2.3, esbeltez=4.5, caida=0.5)
    for dm in (7, 6, 5.2):
        G.rellenar(rondas=2, por_ronda=40, d_min=dm, ancho=(0.4, 0.55), ancho_min=2.3, ancho_max=3.8,
                   giro=(230, 310), alcance=(1.3, 1.9))
    n = G.espinar_limpio(cada=16.0, n_max=3, ancho_trazo=2.4, u=(0.12, 0.7), k=0.6, extra=2.4, tam=(3.5, 6.5))
    print('  filigrana 14: densidad %.0f %%, %d elementos, %d espinas' % (100 * G.densidad(), len(G.el) - n, n))
    fo, _ = G.forma(solo=lambda e: e['nivel'] > 0)
    fil = fo | fo.espejo(0)
    cuerpo = T.unir(base, fil)
    return capas(T.unir(cuerpo, nudos), corona, daga)


# ================================================================ 15 · panel flor de lis

def perfil_petalo(raiz=0.42, vientre=0.32, q=1.7, cuello=0.0):
    """Pétalo central de flor de lis: nace angosto (`raiz`), se abomba hasta el ancho completo en
    `vientre` y se afila en punta de navaja con flancos cóncavos (q)."""
    def f(u):
        u = np.asarray(u, float)
        sube = raiz + (1 - raiz) * T._h(np.clip(u / vientre, 0, 1), 1.0)
        y = np.clip((1 - u) / (1 - vientre), 0, 1)
        return np.where(u < vientre, sube, T._h(y, q))
    return f


def barra_facetada(y, medio, alto, punta=7.0, rombo=(4.2, 5.6)):
    """Banda de la flor de lis: barra horizontal de `alto` mm con las puntas en punta de diamante
    (`punta` mm) y un rombo calado al centro. Devuelve la forma."""
    x1 = medio
    pts = [(-x1, y), (-x1 + punta, y - alto / 2), (x1 - punta, y - alto / 2), (x1, y),
           (x1 - punta, y + alto / 2), (-x1 + punta, y + alto / 2)]
    barra = Polygon(pts)
    rw, rh = rombo
    hueco_ = Polygon([(-rw, y), (0, y - rh / 2), (rw, y), (0, y + rh / 2)])
    return T.Forma.de_shapely(barra.difference(hueco_))


def flor_lis_gotica(y_b=18.0, alto=118.0):
    """Flor de lis gótica PROPIA (no la del motor): pétalo central de navaja con bisel (un lado
    sólido, el otro achurado, arista al centro); pétalos laterales que suben, se abren y caen en
    garra con aguja, con 2 espinas limpias en el lomo; banda facetada con rombo calado; tres pies:
    pincho central y dos volutas que se abren hacia abajo y rematan en aguja.
    Devuelve (atras, adelante): lo que va detrás de la banda y la banda con el pétalo central."""
    p15 = P15
    # pétalo central (bisel como la espada de la 11 y la cruz de la 13: misma familia)
    tc = T.Trazo(np.array([[0.0, y_b + 3.0], [0.0, y_b - alto]]), p15['ancho_central'], perfil_petalo())
    central = biselar(tc, solido=1, canal=(0.08, 0.55, 2.0), arista=34.0, achurado=(0.1, 0.62), angulo_ach=62,
                      banda=1.1, w_arista=0.95)
    # pétalos laterales (mitad derecha) con espinas limpias en el lomo
    f_lat, t_lat = vid(espina_gancho(p15['lateral'], p15['giro_lat'], p15['lg_lat'], crec=1.5), p15['ancho_lat'],
                       vientre=0.34, raiz=0.5, medio=0.5, q=1.8, sesgo=0.2, espinas=0)
    es = [espina_limpia(t_lat, u, lado_convexo(t_lat, u - 0.06, u + 0.06), L, angulo=48, curva=26)
          for u, L in p15['espinas_lat']]
    lateral = filete_local(f_lat, es, r=0.7)
    # pies: voluta que se abre hacia abajo y sube en aguja
    f_pie, _ = vid(espina_gancho(p15['pie'], p15['giro_pie'], p15['lg_pie'], crec=1.6), p15['ancho_pie'],
                   vientre=0.25, raiz=0.7, medio=0.5, q=1.8, sesgo=0.15, espinas=0)
    pincho_c = T.Trazo(np.array([[0.0, y_b + 2.0], [0.0, y_b + p15['largo_pie_c']]]), p15['ancho_pie_c'],
                       P(0.22, 0.55, 0.0, 1.0, 1.75)).forma()
    atras = T.unir(T.simetrico(T.unir(lateral, f_pie)), pincho_c)
    banda = barra_facetada(y_b, p15['banda'][0], p15['banda'][1])
    return atras, central, banda


def pieza_15(semilla=7):
    """Panel de manga / costado (~12 × 30 cm, vertical, simétrico): flor de lis gótica propia
    dentro de un marco en mandorla hecho de enredaderas LIMPIAS con espinas grandes hacia afuera.
    El marco son dos enredaderas por lado: la de arriba nace en punta, CRUZA a su gemela bajo el
    pináculo, baja por el costado y remata hacia adentro en voluta con aguja junto a la banda; la
    de abajo nace en punta, cruza a su gemela sobre el pincho de abajo, sube y remata en voluta
    junto a los pies. Los pétalos laterales pasan POR ENCIMA del marco y cuelgan afuera en garra.
    Pináculo con crochets arriba y pincho largo abajo."""
    p15 = P15
    atras_flor, central, banda = flor_lis_gotica(p15['y_banda'])
    flor = capas(atras_flor, central, banda)
    # marco: mitad derecha (con las colas que cruzan al otro lado), entrelazado con su reflejo
    reg = Polygon([(-24.0, -150), (60, -150), (60, 150), (-24.0, 150)])
    G = Crecer(reg, None, hueco=HUECO, semilla=semilla, cruces=0.8)
    for pts, gi, lg, w in p15['marco']:
        f, t = vid(espina_gancho(pts, gi, lg, crec=1.2), w, vientre=0.3, raiz=0.0, medio=0.5, q=1.8, sesgo=0.15,
                   espinas=0)
        G.tejer(t, f.a_shapely(), 0)
    nombres = {}
    for k, (padre, pts, gi, lg, w) in enumerate(p15['ramas']):
        nombres['r%d' % k] = secundaria(G, nombres[padre] if isinstance(padre, str) else padre, pts, gi, lg, w)
    n = G.espinar_limpio(cada=p15['cada'], n_max=4, ancho_trazo=2.6, u=(0.2, 0.8), tam=(4.5, 9.5), extra=3.5,
                         filtro=p15['filtro_espinas'])
    print('  marco 15: %d elementos, %d espinas, %d cruces' % (len(G.el) - n, n, len(G.cruces)))
    fo, _ = G.forma()
    izq = fo.espejo(0)
    # arriba pasa encima la de la derecha; abajo, la de la izquierda (el cruce alterna)
    arriba = T.Forma.de_shapely(capas(izq, fo).a_shapely().intersection(_semiplano((0, 0), (0, -1), 1)))
    abajo = T.Forma.de_shapely(capas(fo, izq).a_shapely().intersection(_semiplano((0, 0), (0, 1), 1)))
    marco = arriba | abajo
    # pináculo con crochets y pincho de abajo (en el eje, delante del marco)
    pin = T.Trazo(np.array([[0.0, p15['pinaculo'][0]], [0.0, p15['pinaculo'][1]]]), p15['pinaculo'][2],
                  P(0.12, 0.9, 0.0, 1.0, 1.8))
    cro = [espina_limpia(pin, u, s, L, angulo=52, curva=-30) for u, L in p15['crochets'] for s in (1, -1)]
    pinaculo = filete_local(pin, cro, r=0.6)
    pie = T.Trazo(np.array([[0.0, p15['pincho_abajo'][0]], [0.0, p15['pincho_abajo'][1]]]), p15['pincho_abajo'][2],
                  P(0.1, 0.9, 0.0, 1.0, 1.8)).forma()
    # el pináculo y el pincho nacen DETRÁS del cruce del marco
    return capas(T.unir(pinaculo, pie), marco, flor)


# flor de lis y marco del panel 15 (mm, mitad derecha; y crece hacia abajo, centro en 0).
# marco: (guía, giro de la voluta, largo de la voluta, ancho); ramas: (padre, guía, giro, largo, ancho)
P15 = dict(y_banda=18.0, ancho_central=26.0, banda=(22.0, 8.5),
           lateral=[(3, 15), (9, 2), (18, -18), (25, -38), (30, -54), (36, -64)], giro_lat=200, lg_lat=34,
           ancho_lat=14.0, espinas_lat=[(0.27, 7.5), (0.42, 5.0), (0.55, 6.5)],
           pie=[(3, 21), (11, 26), (18, 33)], giro_pie=-215, lg_pie=20, ancho_pie=8.5,
           largo_pie_c=62.0, ancho_pie_c=9.0,
           marco=[([(-16, -132), (-6, -122), (6, -112), (20, -100), (33, -82), (42, -58), (47, -30), (48, -4),
                    (46, 12)], 200, 22, 6.5),
                  ([(-16, 132), (-6, 122), (6, 112), (20, 100), (32, 84), (41, 64), (46, 44)], -200, 20, 6.5)],
           cada=24.0, filtro_espinas=lambda x, y, w: x > 12,
           pinaculo=(-117.0, -152.0, 7.0), crochets=[(0.4, 5.0), (0.63, 4.0)],
           pincho_abajo=(117.0, 152.0, 6.5),
           ramas=[
    (0, [(29, -90), (37, -98), (45, -101), (51, -98)], 210, 12, 4.4),                # r0 voluta afuera, hombro
    (1, [(30, 87), (23, 84), (18, 76), (17, 66)], -200, 15, 5.0),                    # r1 voluta adentro, abajo
])


# ================================================================ salida

PIEZAS = {
    11: ('11-espada-gloria', 'Espada de gloria (espalda)', lambda: pieza_11()),
    12: ('12-collar-espinas', 'Collar de espinas (bajo el cuello)', lambda: pieza_12()),
    13: ('13-cruz-navajas', 'Cruz de navajas (pecho)', lambda: pieza_13()),
    14: ('14-tira-manga', 'Tira de manga', lambda: pieza_14()),
    15: ('15-panel-flor-de-lis', 'Panel flor de lis (manga / costado)', lambda: pieza_15()),
}


def rapido(forma, ruta, dpi=None, alto=None):
    """Vista chica para iterar (sin archivos finales)."""
    cv = T.curvas_bezier(forma)
    caja = T.lienzo_de(forma, 4)
    alto = alto or (2400 if caja[3] > 3 * caja[2] else 1400)
    dpi = dpi or min(150, alto / (caja[3] / 25.4))
    m = T.rasterizar(cv, caja, dpi=dpi, sobre=3)
    T.vista_tela(m, ruta, dpi=dpi, alto_px=alto, margen_mm=4)
    return caja


def hoja_contacto(ruta=None, px_mm=3.2, nums=None):
    """Hoja de contacto de la familia: cada pieza a la MISMA escala (tamaño real relativo) sobre
    tela casi negra, tinta hueso, su nombre y medida debajo, y una regla de 10 cm."""
    from PIL import Image, ImageDraw, ImageFont
    ruta = ruta or os.path.join(AQUI, 'vistas', 'hoja-filigrana.png')
    nums = nums or sorted(PIEZAS)
    ims = []
    for n in nums:
        nombre, titulo, _ = PIEZAS[n]
        im = Image.open(os.path.join(AQUI, 'png', nombre + '-hueso.png')).convert('RGBA')
        w_mm, h_mm = im.width / T.DPI * 25.4, im.height / T.DPI * 25.4
        im = im.resize((round(w_mm * px_mm), round(h_mm * px_mm)), Image.LANCZOS)
        ims.append((nombre, titulo, im, w_mm, h_mm))
    sep, mx, arriba, abajo = round(22 * px_mm), round(25 * px_mm), round(30 * px_mm), round(52 * px_mm)
    W = 2 * mx + sum(i[2].width for i in ims) + sep * (len(ims) - 1)
    H = arriba + max(i[2].height for i in ims) + abajo
    rng = np.random.default_rng(7)
    base = np.array([21, 21, 21], np.float32)
    ruido = rng.standard_normal((H, W)).astype(np.float32) * 2.0 + T._ruido_suave(H, W, rng, 80) * 5
    tela = np.clip(base[None, None, :] + ruido[..., None], 0, 255).astype(np.uint8)
    hoja = Image.fromarray(tela, 'RGB').convert('RGBA')
    dib = ImageDraw.Draw(hoja)
    fuentes = '/usr/share/fonts/truetype/dejavu/'
    f_tit = ImageFont.truetype(fuentes + 'DejaVuSans-Bold.ttf', round(7 * px_mm))
    f_nom = ImageFont.truetype(fuentes + 'DejaVuSans.ttf', round(4.6 * px_mm))
    f_med = ImageFont.truetype(fuentes + 'DejaVuSans.ttf', round(3.8 * px_mm))
    hueso, gris = (232, 223, 204, 255), (150, 144, 132, 255)
    dib.text((mx, round(9 * px_mm)), 'FILIGRANA GÓTICA · %d-%d · misma escala (tamaño real relativo)'
             % (min(nums), max(nums)),
             font=f_tit, fill=hueso)
    x = mx
    y_base = arriba + max(i[2].height for i in ims)
    for nombre, titulo, im, w_mm, h_mm in ims:
        hoja.alpha_composite(im, (x, arriba))
        yt = arriba + im.height + round(6 * px_mm)
        dib.text((x, yt), nombre, font=f_nom, fill=hueso)
        dib.text((x, yt + round(6.5 * px_mm)), '%s · %.1f × %.1f cm' % (titulo, w_mm / 10, h_mm / 10),
                 font=f_med, fill=gris)
        x += im.width + sep
    # regla de 10 cm (marcas cada cm)
    x0, y0 = mx, H - round(14 * px_mm)
    L = round(100 * px_mm)
    dib.rectangle([x0, y0, x0 + L, y0 + max(2, round(0.6 * px_mm))], fill=hueso)
    for c in range(11):
        xc = x0 + round(c * 10 * px_mm)
        alto = round((3.5 if c in (0, 5, 10) else 2.0) * px_mm)
        dib.rectangle([xc - 1, y0 - alto, xc + 1, y0], fill=hueso)
    dib.text((x0 + L + round(4 * px_mm), y0 - round(4.5 * px_mm)), '10 cm', font=f_med, fill=hueso)
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    hoja.convert('RGB').save(ruta, optimize=True)
    return ruta, hoja.size


if __name__ == '__main__':
    nums = [int(a) for a in sys.argv[1:] if a.isdigit()] or sorted(PIEZAS)
    if '--hoja' in sys.argv:
        print(*hoja_contacto())
        sys.exit()
    for n in nums:
        nombre, titulo, fn = PIEZAS[n]
        forma = limpiar_impresion(fn())
        if '--rapido' in sys.argv:
            caja = rapido(forma, os.path.join(os.environ.get('FILIGRANA_TMP', '/tmp'), nombre + '.png'))
            print(nombre, 'caja mm', caja)
            continue
        r = T.exportar(forma, AQUI, nombre, titulo=titulo,
                       nota='RELIQ · filigrana gótica · una tinta · tamaño real')
        print(nombre, '%.1f × %.1f cm' % (r['ancho_cm'], r['alto_cm']), r['px'], 'nodos', r['nodos'],
              'revisión', r['revision']['conteo'])
    if '--rapido' not in sys.argv and not [a for a in sys.argv[1:] if a.isdigit()]:
        print(*hoja_contacto())
