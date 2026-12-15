"""Del cuadro de medidas de una prenda terminada al patrón de corte a tamaño real.

Prenda: manga larga de hombro caído con cuello de canalé (la térmica Reliq), con o sin puños.
Piezas: frente, espalda, manga, tira de cuello y, si lleva, puño. Todo en milímetros.
Con forro_frente 1 lleva además el forro del frente (doble fondo: tapa por dentro el revés del bordado del pecho): el
mismo trazo y los mismos márgenes que el frente (se hilvana a él y se cose como una sola capa; dentro de las costuras por
fuera se recorta después a 3 mm), pero termina forro_sobre_doblez mm arriba del doblez del bajo, dentro del dobladillo.
Con vista_cuello (mm bajo la costura del cuello, al centro de la espalda) lleva una vista de cuello que tapa por dentro el
bordado de la nuca: llega vista_hombro mm a lo largo de cada hombro y su orilla de abajo queda suelta. Con vista_capas 2
se corta doble y las dos capas se cosen por esa curva (margen de 6 mm) y se voltean; con 1, la curva va sin margen y se
remata con overlock.
Sin puños (alto_puno 0 o ausente en medidas.json) la manga es una sola pieza que llega hasta su orilla y termina en
dobladillo; como la manga se va angostando, el margen de ese dobladillo va en espejo (se abre hacia la orilla): así, al
doblarlo hacia adentro, mide lo mismo que la manga que tiene encima y no jala.

Uso:  python3 patron.py <medidas.json> <carpeta_salida> [contorno_de_cabeza_mm] [--idioma en]
      (con el contorno de cabeza revisa además que el cuello pase; ese dato no se guarda en ningún archivo)
      Con --idioma en los rótulos del patrón van en inglés y los archivos se llaman pattern-plotter.pdf,
      pattern-letter.pdf y pattern.dxf (patron.json es el mismo).
Sale: patron-ploteo.pdf   una sola hoja a tamaño real, para plotter de 90 cm de ancho (piezas completas)
      patron-carta.pdf    lo mismo en hojas carta para imprimir en casa y pegar (medias piezas, al doblez)
      patron.dxf          piezas completas para talleres que trabajan con computadora (milímetros)
      patron.json         medidas, largo de cada costura y comprobaciones
El patrón incluye márgenes de costura. Es una propuesta: se valida cosiendo una muestra.
"""
import json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from idioma import _

MM = 72 / 25.4                      # puntos de PDF por milímetro
CARTA = (215.9, 279.4)              # hoja carta en mm
TEJA = (190.0, 250.0)               # parte útil de cada hoja carta (lo demás es margen de la impresora)


# ---------------------------------------------------------------- geometría
def bezier(p0, p1, p2, p3, n=48):
    """Curva de Bézier cúbica como lista de n+1 puntos."""
    pts = []
    for i in range(n + 1):
        t = i / n; a = (1 - t) ** 3; b = 3 * (1 - t) ** 2 * t; c = 3 * (1 - t) * t * t; d = t ** 3
        pts.append((a * p0[0] + b * p1[0] + c * p2[0] + d * p3[0], a * p0[1] + b * p1[1] + c * p2[1] + d * p3[1]))
    return pts


def largo(pts):
    return sum(math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1))


def punto_en(pts, s):
    """Punto a la distancia s desde el inicio de una línea quebrada, y la dirección ahí."""
    for i in range(len(pts) - 1):
        d = math.dist(pts[i], pts[i + 1])
        if s <= d or i == len(pts) - 2:
            t = 0 if d == 0 else min(1.0, s / d)
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]
            return (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t), ((x1 - x0) / (d or 1), (y1 - y0) / (d or 1))
        s -= d


def espejo(pts):
    """La misma línea del otro lado del centro (x -> -x), recorrida al revés para seguir el contorno."""
    return [(-x, y) for x, y in reversed(pts)]


def area(V):
    return sum(V[i][0] * V[(i + 1) % len(V)][1] - V[(i + 1) % len(V)][0] * V[i][1] for i in range(len(V))) / 2


def desplazar(V, dist):
    """Línea de corte: el contorno V (antihorario) corrido hacia afuera; dist[i] es el margen de la arista i
    (de V[i] a V[i+1]). Las esquinas se resuelven cruzando las dos orillas corridas (a inglete)."""
    n = len(V); rectas = []
    for i in range(n):
        (x0, y0), (x1, y1) = V[i], V[(i + 1) % n]
        d = math.hypot(x1 - x0, y1 - y0) or 1.0
        dx, dy = (x1 - x0) / d, (y1 - y0) / d
        rectas.append(((x0 + dy * dist[i], y0 - dx * dist[i]), (dx, dy)))        # normal hacia afuera = (dy, -dx)
    out = []
    for i in range(n):
        (p, d1), (q, d2) = rectas[i - 1], rectas[i]
        cruz = d1[0] * d2[1] - d1[1] * d2[0]
        if abs(cruz) < 1e-3:                                                   # casi alineadas: no hay esquina
            out.append(q)
        else:
            t = ((q[0] - p[0]) * d2[1] - (q[1] - p[1]) * d2[0]) / cruz
            out.append((p[0] + d1[0] * t, p[1] + d1[1] * t))
    return out


class Pieza:
    """Una pieza del patrón. `tramos`: los bordes en orden antihorario, cada uno con nombre, puntos y margen."""

    def __init__(self, nombre, cortar, tela, tramos, mitad=False):
        self.nombre, self.cortar, self.tela, self.tramos, self.mitad = nombre, cortar, tela, tramos, mitad
        self.piquetes = []          # (punto sobre la costura, normal hacia afuera, margen, etiqueta)
        self.lineas = []            # líneas interiores: (p0, p1, estilo, etiqueta)
        self.notas = []
        self.elastico = False       # canalé: la flecha marca hacia dónde estira
        V, D = [], []
        for t in tramos:
            pts = t['pts']
            for i in range(len(pts) - 1):
                V.append(pts[i]); D.append(t['margen'])
        self.costura, self.margenes = V, D
        self.corte = desplazar(V, D)
        assert area(V) > 0, nombre + ': el contorno debe ir en sentido antihorario'
        xs = [p[0] for p in self.corte]; ys = [p[1] for p in self.corte]
        self.caja = (min(xs), min(ys), max(xs), max(ys))

    def tramo(self, nombre):
        return next(t for t in self.tramos if t['nombre'] == nombre)

    def piquete(self, nombre_tramo, s, etiqueta=''):
        """Piquete a s mm del inicio del tramo (si s es negativo, desde el final)."""
        t = self.tramo(nombre_tramo); L = largo(t['pts'])
        p, d = punto_en(t['pts'], s if s >= 0 else L + s)
        self.piquetes.append((p, (d[1], -d[0]), t['margen'], etiqueta))

    @property
    def ancho(self): return self.caja[2] - self.caja[0]

    @property
    def alto(self): return self.caja[3] - self.caja[1]


# ---------------------------------------------------------------- la prenda
def trazar(m):
    """Dibuja las piezas a partir de las medidas de la prenda terminada (mm).
    El origen del cuerpo es el punto alto del hombro (donde la costura del hombro toca el cuello), y hacia abajo es negativo."""
    HC = m['pecho'] / 2; L = m['largo']; SX = m['hombros'] / 2; AH = m['sisa']
    NX = m['cuello_ancho'] / 2; RIB = m['canale_cuello']
    th = math.radians(m['inclinacion_hombro'])
    MG = m['margen']; DOB = m['dobladillo']
    N = (NX, 0.0)                                           # punto alto del hombro
    T = (SX, -(SX - NX) * math.tan(th))                      # punta del hombro (caído)
    U = (HC, T[1] - AH)                                      # axila
    u = (-math.cos(th), math.sin(th))                        # dirección del hombro, hacia el cuello
    n = (math.sin(th), math.cos(th))                         # perpendicular al hombro, hacia arriba y afuera
    # Sisa: casi recta (la manga es de copa plana). Solo sus últimos centímetros giran para llegar a la punta del
    # hombro a escuadra con la costura del hombro: así frente, espalda y manga quedan lisos al unirse, sin pico.
    d = math.dist(U, T); c = ((T[0] - U[0]) / d, (T[1] - U[1]) / d); k = min(45.0, 0.2 * d)
    sisa = bezier(U, (U[0] + c[0] * d * 0.5, U[1] + c[1] * d * 0.5), (T[0] - n[0] * k, T[1] - n[1] * k), T)
    hombro = [T, N]

    def cuello(caida):
        """Media curva del escote: del punto alto del hombro al centro. Sale a escuadra con el hombro."""
        k0 = 0.5523 * caida; k1 = 0.5523 * NX
        return bezier(N, (N[0] - n[0] * k0, N[1] - n[1] * k0), (k1, -caida), (0.0, -caida))

    MF = m['margen_forro'] or MG

    def cuerpo(nombre, caida, mitad, forro=False):
        """Frente o espalda; con forro=True, el forro del frente (mismo trazo, otros márgenes y más corto abajo)."""
        yb = -L + m['forro_sobre_doblez'] if forro else -L    # orilla de abajo (en la tela principal, la raya del doblez)
        nb, mb, mf = ('orilla', 0.0, MF) if forro else ('bajo', DOB, MG)
        costado = [(HC, yb), U]; esc = cuello(caida)
        lados = [dict(nombre='costado', pts=costado, margen=MG), dict(nombre='sisa', pts=sisa, margen=mf),
                 dict(nombre='hombro', pts=hombro, margen=mf)]
        tela = 'de forro' if forro else 'principal'
        if mitad:
            tr = ([dict(nombre=nb, pts=[(0.0, yb), (HC, yb)], margen=mb)] + lados + [dict(nombre='cuello', pts=esc, margen=MG),
                  dict(nombre='doblez', pts=[(0.0, -caida), (0.0, yb)], margen=0.0)])
            p = Pieza(nombre, 1, tela, tr, mitad=True)
            p.hilo = ((HC * 0.85, -L * 0.25), (HC * 0.85, -L * 0.8)); p.centro_texto = (HC * 0.45, -L * 0.45)
        else:
            izq = [dict(nombre=t['nombre'] + ' izq', pts=espejo(t['pts']), margen=t['margen']) for t in reversed(lados)]
            tr = ([dict(nombre=nb, pts=[(-HC, yb), (HC, yb)], margen=mb)] + lados
                  + [dict(nombre='cuello', pts=esc + espejo(esc)[1:], margen=MG)] + izq)
            p = Pieza(nombre, 1, tela, tr)
            p.piquete('cuello', largo(esc), 'centro'); p.piquete('sisa izq', largo(sisa) / 2)
            if not forro: p.piquete('bajo', HC, 'centro')
            p.hilo = ((HC * 0.62, -L * 0.25), (HC * 0.62, -L * 0.8)); p.centro_texto = (0.0, -L * 0.45)
        p.piquete('sisa', largo(sisa) / 2)
        return p

    def vista():
        """Vista de cuello de la espalda (media luna), pieza completa: arriba el escote, a los lados un tramo del hombro y
        abajo una curva que queda suelta: con dos capas, margen de 6 mm para coserlas y voltearlas; con una, sin margen y
        rematada con overlock."""
        c = m['cuello_caida_espalda']; B = (0.0, -c - m['vista_cuello']); a = m['vista_hombro']
        Ph = (N[0] - u[0] * a, N[1] - u[1] * a)              # en la costura del hombro, a de la orilla del cuello
        kx, ky = 0.55 * Ph[0], 0.55 * (Ph[1] - B[1])
        orilla = bezier(B, (B[0] + kx, B[1]), (Ph[0] - n[0] * ky, Ph[1] - n[1] * ky), Ph)
        esc = cuello(c)
        doble = m['vista_capas'] >= 2; mo = 6.0 if doble else 0.0
        tr = [dict(nombre='orilla libre', pts=orilla, margen=mo), dict(nombre='hombro', pts=[Ph, N], margen=MF),
              dict(nombre='cuello', pts=esc + espejo(esc)[1:], margen=MG), dict(nombre='hombro izq', pts=espejo([Ph, N]), margen=MF),
              dict(nombre='orilla libre izq', pts=espejo(orilla), margen=mo)]
        p = Pieza('VISTA DE CUELLO', 2 if doble else 1, 'de forro', tr)
        if doble: p.notas = ['Las dos capas se cosen por la curva de abajo, derecho con derecho, y se voltean.']
        p.piquete('cuello', largo(esc), 'centro')
        p.hilo = ((Ph[0] * 0.49, B[1] * 0.78), (Ph[0] * 0.49, B[1] * 0.31)); p.centro_texto = (0.0, B[1] * 0.62); p.tam = 0.42
        return p

    # Manga de copa plana: su borde de arriba mide lo mismo que las dos sisas juntas
    SIN_PUNO = m['alto_puno'] <= 0                          # sin puños: la manga llega de una pieza hasta su orilla
    TW = 2 * largo(sisa); SE = m['boca_manga']; LM = m['manga'] - m['alto_puno']
    DOBM = m['dobladillo_manga']
    SEd = SE + DOBM * (TW - SE) / LM                        # ancho del margen del dobladillo en su orilla (en espejo: se abre)

    def manga(mitad):
        bajo_brazo = dict(nombre='bajo el brazo', pts=[(SE / 2, -LM), (TW / 2, 0.0)], margen=MG)
        yb = -LM - DOBM if SIN_PUNO else -LM                # hasta dónde baja la pieza
        if SIN_PUNO:                                        # la orilla ya es la línea de corte; la boca es la raya de doblez
            vuelta = dict(nombre='vuelta del dobladillo', pts=[(SEd / 2, yb), (SE / 2, -LM)], margen=MG, rotulo=False)
            boca = [dict(nombre='orilla', pts=[((0.0 if mitad else -SEd / 2), yb), (SEd / 2, yb)], margen=0.0, rotulo=False), vuelta]
        else:
            vuelta = None
            boca = [dict(nombre='boca', pts=[((0.0 if mitad else -SE / 2), -LM), (SE / 2, -LM)], margen=MG)]
        if mitad:
            tr = boca + [bajo_brazo, dict(nombre='copa', pts=[(TW / 2, 0.0), (0.0, 0.0)], margen=MG),
                         dict(nombre='doblez', pts=[(0.0, 0.0), (0.0, yb)], margen=0.0)]
            p = Pieza('MANGA', 2, 'principal', tr, mitad=True)
            p.hilo = ((SE * 0.27, -LM * 0.5), (SE * 0.27, -LM * 0.92)); p.centro_texto = (TW * 0.21, -LM * 0.25)
        else:
            izq = [dict(nombre='bajo el brazo izq', pts=espejo(bajo_brazo['pts']), margen=MG)]
            if SIN_PUNO: izq.append(dict(nombre='vuelta del dobladillo izq', pts=espejo(vuelta['pts']), margen=MG, rotulo=False))
            tr = boca + [bajo_brazo, dict(nombre='copa', pts=[(TW / 2, 0.0), (-TW / 2, 0.0)], margen=MG)] + izq
            p = Pieza('MANGA', 2, 'principal', tr)
            p.piquete('copa', TW / 2, 'hombro')
            if not SIN_PUNO: p.piquete('boca', SE / 2, 'centro')
            p.piquete('copa', 3 * TW / 4)
            p.hilo = ((-SE * 0.3, -LM * 0.5), (-SE * 0.3, -LM * 0.92)); p.centro_texto = (0.0, -LM * 0.28)
        if SIN_PUNO:                                        # raya por donde se dobla el dobladillo: ahí mide la boca ya terminada
            x0 = 0.0 if mitad else -SE / 2 - MG
            p.lineas.append(((x0, -LM), (SE / 2 + MG, -LM), 'doblez', ('boca · %.1f cm · doblar aquí: dobladillo de %.1f cm', SE / 20 if mitad else SE / 10, DOBM / 10)))
            for sx in ((1,) if mitad else (1, -1)):         # piquetes en los dos extremos de la raya de doblez
                p.piquetes.append(((sx * SE / 2, -LM), (sx * 1.0, 0.0), MG, ''))
        p.piquete('copa', TW / 4)
        return p

    # Canalé: tiras rectas que se doblan a la mitad y se cosen estiradas
    esc_f, esc_e = cuello(m['cuello_caida_frente']), cuello(m['cuello_caida_espalda'])
    escote = 2 * (largo(esc_f) + largo(esc_e))
    tira_l = round(escote * m['cuello_proporcion'])

    def rect(nombre, cortar, w, h, tela):
        pts = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
        tr = [dict(nombre='abajo', pts=[pts[0], pts[1]], margen=MG), dict(nombre='lado', pts=[pts[1], pts[2]], margen=MG),
              dict(nombre='arriba', pts=[pts[2], pts[3]], margen=MG), dict(nombre='lado izq', pts=[pts[3], pts[0]], margen=MG)]
        p = Pieza(nombre, cortar, tela, tr); p.elastico = True
        p.lineas.append(((-w / 2 - MG, 0.0), (w / 2 + MG, 0.0), 'doblez', 'doblar aquí'))
        p.hilo = ((-w * 0.3, -h * 0.27), (w * 0.3, -h * 0.27)); p.centro_texto = (0.0, h * 0.25)
        return p

    tira = rect('TIRA DE CUELLO', 1, tira_l, 2 * RIB, 'canalé del cuello')
    kq = m['cuello_proporcion']
    marcas = [(kq * largo(esc_e), 'hombro'), (tira_l / 2, 'centro frente'), (tira_l - kq * largo(esc_e), 'hombro')]
    for s, et in marcas:
        tira.piquete('abajo', s, et); tira.piquete('arriba', tira_l - s, et)
    tira.notas = ['Los dos extremos se unen en el centro de la espalda.']
    punos = []
    if not SIN_PUNO:
        puno = rect('PUÑO', 2, m['puno'], 2 * m['alto_puno'], 'canalé de los puños')
        puno.piquete('abajo', m['puno'] / 2, 'centro'); puno.piquete('arriba', m['puno'] / 2, 'centro')
        puno.notas = ['Los extremos se unen y esa costura va con la de abajo del brazo.']
        punos = [puno]

    forros = []
    if m['forro_frente']: forros.append((cuerpo('FORRO DEL FRENTE', m['cuello_caida_frente'], False, True),
                                        cuerpo('FORRO DEL FRENTE', m['cuello_caida_frente'], True, True)))
    if m['vista_cuello'] > 0: vi = vista(); forros.append((vi, vi))
    piezas = dict(
        completas=[cuerpo('FRENTE', m['cuello_caida_frente'], False), cuerpo('ESPALDA', m['cuello_caida_espalda'], False),
                   manga(False), tira] + punos + [f for f, _m in forros],
        mitades=[cuerpo('FRENTE', m['cuello_caida_frente'], True), cuerpo('ESPALDA', m['cuello_caida_espalda'], True),
                 manga(True), tira] + punos + [h for _f, h in forros])

    # --- medidas que salen del trazo y comprobaciones
    bajo_brazo = math.hypot((TW - SE) / 2, LM)
    interior = 2 * (largo(desplazar_abierta(esc_f, RIB)) + largo(desplazar_abierta(esc_e, RIB)))   # orilla libre del canalé
    datos = dict(
        costuras=dict(costado=L + U[1], hombro=math.dist(T, N), sisa=largo(sisa), sisa_recta=math.dist(T, U), copa_manga=TW,
                      bajo_el_brazo=bajo_brazo, escote_frente=2 * largo(esc_f), escote_espalda=2 * largo(esc_e), escote=escote,
                      tira_de_cuello=tira_l, boca_manga=SE, bajo=2 * HC),
        puntos=dict(punta_hombro=T, axila=U, caida_hombro=-T[1]),
        cuello=dict(orilla_libre=interior, proporcion_tira=tira_l / escote, proporcion_geometrica=interior / escote),
        manga=dict(ancho_arriba=TW / 2, largo_sin_puno=LM))
    if SIN_PUNO:
        datos['costuras']['orilla_del_dobladillo_de_manga'] = SEd
        datos['manga']['dobladillo'] = DOBM
    else:
        datos['costuras']['puno'] = m['puno']; datos['manga']['fruncido_puno'] = SE / m['puno']
    return piezas, datos


def desplazar_abierta(pts, d):
    """Una curva abierta corrida d mm hacia su derecha (para medir la orilla libre del canalé, por dentro del escote).
    Donde la curva gira más cerrada que d, la corrida se cruza consigo misma: esos puntos (los que quedan a menos de d
    de la curva original) se quitan."""
    out = []
    for i, p in enumerate(pts):
        a = pts[max(0, i - 1)]; b = pts[min(len(pts) - 1, i + 1)]
        L = math.dist(a, b) or 1.0; dx, dy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        out.append((p[0] + dy * d, p[1] - dx * d))
    def lejos(q):                                               # distancia de q a la curva original
        m = 1e18
        for i in range(len(pts) - 1):
            (x0, y0), (x1, y1) = pts[i], pts[i + 1]; vx, vy = x1 - x0, y1 - y0; n2 = vx * vx + vy * vy or 1.0
            t = min(1.0, max(0.0, ((q[0] - x0) * vx + (q[1] - y0) * vy) / n2))
            m = min(m, math.hypot(q[0] - x0 - vx * t, q[1] - y0 - vy * t))
        return m
    limpio = [q for q in out if lejos(q) >= abs(d) * 0.985]
    return limpio if len(limpio) >= 2 else out


def comprobar(m, datos, cabeza=None):
    """Revisa lo que un patrón debe cumplir para poder coserse. Devuelve una lista de (bien, texto)."""
    c = datos['costuras']; r = []
    r.append((abs(c['copa_manga'] - 2 * c['sisa']) < 0.5, 'copa de la manga %.1f mm = dos sisas %.1f mm' % (c['copa_manga'], 2 * c['sisa'])))
    pr = datos['cuello']['proporcion_tira']
    r.append((0.75 <= pr <= 0.90, 'la tira de cuello mide %.0f %% del escote (lo usual en canalé: 75 a 90 %%)' % (pr * 100)))
    if 'fruncido_puno' in datos['manga']:
        fr = datos['manga']['fruncido_puno']
        r.append((1.0 <= fr <= 1.6, 'la boca de la manga mide %.2f veces el puño (el canalé se estira al coser; hasta 1.6)' % fr))
    else:                                                       # sin puño: la mano tiene que pasar por la boca de la manga
        r.append((c['boca_manga'] >= 230, 'la boca de la manga mide %.0f mm de contorno (para que pase la mano sin forzar: 230 o más)' % c['boca_manga']))
        d = datos['manga']['dobladillo']; arriba = c['boca_manga'] + d * (c['copa_manga'] - c['boca_manga']) / datos['manga']['largo_sin_puno']
        r.append((abs(c['orilla_del_dobladillo_de_manga'] - arriba) < 0.5, 'el dobladillo de la manga, ya doblado, mide %.1f mm: igual que la manga a esa altura (%.1f mm)'
                  % (c['orilla_del_dobladillo_de_manga'], arriba)))
    r.append((c['costado'] > 150, 'costado de %.0f mm' % c['costado']))
    if cabeza:                                                  # la tira suelta mide tira_de_cuello: eso es lo que tiene que dar de sí
        est = cabeza / c['tira_de_cuello'] - 1; est2 = cabeza / c['escote'] - 1
        r.append((est <= 0.55, 'para pasar una cabeza de %.0f mm el canalé del cuello estira %.0f %% (aguanta bien hasta ~55 %%)' % (cabeza, est * 100)))
        r.append((est2 <= 0.25, 'y la costura del escote estira %.0f %% (una costura elástica aguanta ~25 %%)' % (max(0, est2) * 100)))
    return r


# ---------------------------------------------------------------- dibujo en PDF
def _texto(cv, x, y, s, tam=10, negrita=False, ang=0, centro=True, gris=0.0):
    cv.saveState(); cv.translate(x * MM, y * MM); cv.rotate(ang)
    cv.setFillGray(gris); cv.setFont('Helvetica-Bold' if negrita else 'Helvetica', tam)
    (cv.drawCentredString if centro else cv.drawString)(0, 0, s); cv.restoreState()


def _linea(cv, pts, ancho=0.8, punteado=None, gris=0.0, cerrar=False):
    cv.saveState(); cv.setLineWidth(ancho); cv.setStrokeGray(gris); cv.setLineJoin(1); cv.setLineCap(1)
    cv.setDash(punteado or [])
    pa = cv.beginPath(); pa.moveTo(pts[0][0] * MM, pts[0][1] * MM)
    for x, y in pts[1:]: pa.lineTo(x * MM, y * MM)
    if cerrar: pa.close()
    cv.drawPath(pa, stroke=1, fill=0); cv.restoreState()


def _flecha(cv, p0, p1, doble=True, ancho=0.9, punta=9.0):
    _linea(cv, [p0, p1], ancho); f = punta * 0.36
    for a, b in ((p0, p1), (p1, p0)) if doble else ((p1, p0),):
        L = math.dist(a, b) or 1; dx, dy = (b[0] - a[0]) / L, (b[1] - a[1]) / L
        _linea(cv, [(a[0] + dx * punta - dy * f, a[1] + dy * punta + dx * f), a, (a[0] + dx * punta + dy * f, a[1] + dy * punta - dx * f)], ancho)


def dibujar(cv, p, ox, oy, rot, m, pie):
    """Dibuja la pieza p con la esquina inferior izquierda de su caja en (ox, oy) mm. rot: 0 o 90 grados."""
    x0, y0, x1, y1 = p.caja
    cv.saveState()
    if rot == 90:
        cv.translate((ox + (y1 - y0)) * MM, oy * MM); cv.rotate(90); cv.translate(-x0 * MM, -y0 * MM)
    else:
        cv.translate((ox - x0) * MM, (oy - y0) * MM)
    _linea(cv, p.corte, 1.1, cerrar=True)                                         # línea de corte
    for t in p.tramos:                                                           # línea de costura, tramo por tramo
        pts = t['pts']
        if t['nombre'].startswith('doblez'):
            _linea(cv, pts, 1.1, [14, 4, 2, 4])
            (a, b) = pts[0], pts[-1]; mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            _texto(cv, mx + 5, my, _('DOBLEZ DE LA TELA · no cortar por esta línea'), 10, True, 90)
            for yy in (a[1] + (b[1] - a[1]) * 0.12, a[1] + (b[1] - a[1]) * 0.88):   # corchete del doblez
                _linea(cv, [(a[0], yy), (a[0] + 14, yy)], 0.9)
        elif t['margen'] > 0:
            _linea(cv, pts, 0.5, [5, 3], 0.35)
        L = largo(pts)
        if L > 90 and not t['nombre'].startswith('doblez') and not p.elastico and t.get('rotulo', True):    # nombre y largo de cada costura
            con_piquete = not p.mitad and t['nombre'] in ('cuello', 'bajo', 'copa', 'boca')   # llevan piquete al centro
            q, d = punto_en(pts, L * (0.3 if con_piquete else 0.5)); ang = math.degrees(math.atan2(d[1], d[0]))
            if ang > 90 or ang < -90: ang += 180
            nx, ny = -d[1], d[0]                                                  # hacia adentro de la pieza
            et = '%s · %.1f cm' % (_(t['nombre'].replace(' izq', '')), L / 10)
            if t['nombre'] == 'bajo' and p.nombre in ('FRENTE', 'ESPALDA'): et += _(' · dobladillo de %.1f cm') % (m['dobladillo'] / 10)
            _texto(cv, q[0] + nx * 7, q[1] + ny * 7 - (2.5 if abs(ang) < 45 else 0), et, 8.5, False, ang, True, 0.25)
    for (q, nn, mg, et) in p.piquetes:                                           # piquetes: del corte a la costura
        f = max(0.0, mg - 10.0)                                                     # del corte hacia adentro, 10 mm como mucho
        _linea(cv, [(q[0] + nn[0] * mg, q[1] + nn[1] * mg), (q[0] + nn[0] * f, q[1] + nn[1] * f)], 1.3)
        if et and not p.elastico:
            _texto(cv, q[0] - nn[0] * 9, q[1] - nn[1] * 9 - 1.5, _(et), 7.5, False, 0, True, 0.25)
    for (a, b, estilo, et) in p.lineas:
        _linea(cv, [a, b], 0.7, [10, 3, 2, 3], 0.2)
        if et and not p.elastico:                                                # raya de doblez con su texto (dobladillo de la manga)
            _texto(cv, (a[0] + b[0]) / 2 if not p.mitad else a[0] + (b[0] - a[0]) * 0.52, a[1] + 3.0, _(et[0]) % et[1:] if isinstance(et, tuple) else _(et), 8.5, False, 0, True, 0.25)
    _flecha(cv, p.hilo[0], p.hilo[1])
    hx, hy = (p.hilo[0][0] + p.hilo[1][0]) / 2, (p.hilo[0][1] + p.hilo[1][1]) / 2
    cx, cy = p.centro_texto
    if p.elastico:                                                              # tira de canalé: todo cabe en su mitad de arriba
        _texto(cv, hx, hy + 2.5, _('hacia aquí estira el canalé (los canales corren a lo corto)'), 7.5, False, 0, True, 0.15)
        _texto(cv, cx, cy + 1.5, _('%s · cortar %d en %s · margen de %.0f mm incluido') % (_(p.nombre), p.cortar, _(p.tela), m['margen']), 9, True)
        for j, s in enumerate(p.notas + ['La línea del centro es el doblez: la tira va doble.']):
            _texto(cv, cx, cy - 3.2 - j * 3.9, _(s), 7.5, False, 0, True, 0.15)
    else:
        f = getattr(p, 'tam', 1.0)                                                # piezas chicas: letra más chica
        _texto(cv, hx - 4, hy, _('HILO · a lo largo de la tela'), 9 * max(f, 0.8), False, 90)
        _texto(cv, cx, cy + 16 * f, _(p.nombre) + (_(' (mitad)') if p.mitad else ''), 30 * f, True)
        lin = [_('Cortar %d%s · tela %s') % (p.cortar, _(' al doblez') if p.mitad else '', _(p.tela))] + ([pie] if f >= 1 else []) + [
               _('Márgenes incluidos: %.0f mm de costura') % m['margen'] + (_(' · %.0f mm de dobladillo') % m['dobladillo'] if p.nombre in ('FRENTE', 'ESPALDA') else '')
               + (_(' · %.0f mm de dobladillo en la boca') % m['dobladillo_manga'] if p.nombre == 'MANGA' and m['alto_puno'] <= 0 else '')] + [_(x) for x in p.notas]
        for j, s in enumerate(lin): _texto(cv, cx, cy - 2 * f - j * 7 * max(f, 0.65), s, 11.5 * max(f, 0.65), False, 0, True, 0.15)
    cv.restoreState()


def _cuadro_prueba(cv, x, y):
    _linea(cv, [(x, y), (x + 100, y), (x + 100, y + 100), (x, y + 100)], 0.9, cerrar=True)
    for i in range(1, 10):
        _linea(cv, [(x + i * 10, y), (x + i * 10, y + (5 if i != 5 else 9))], 0.5)
        _linea(cv, [(x, y + i * 10), (x + (5 if i != 5 else 9), y + i * 10)], 0.5)
    _texto(cv, x + 50, y + 58, _('CUADRO DE PRUEBA'), 10, True)
    _texto(cv, x + 50, y + 49, '10 × 10 cm', 13, True)
    _texto(cv, x + 50, y + 38, _('Mídelo con regla antes de cortar.'), 7.5)
    _texto(cv, x + 50, y + 33, _('Si no mide 10 cm, la impresión'), 7.5)
    _texto(cv, x + 50, y + 28, _('no está a tamaño real (100 %).'), 7.5)


def _leyenda(cv, x, y, m, piezas, titulo, sub):
    """Bloque de título con la lista de piezas y los signos. (x, y) es su esquina superior izquierda."""
    _texto(cv, x, y - 9, titulo, 17, True, centro=False)
    _texto(cv, x, y - 16, sub, 9.5, centro=False, gris=0.2)
    yy = y - 26
    for p in piezas:
        _texto(cv, x, yy, _('%s%s — cortar %d%s en %s') % (_(p.nombre), _(' (mitad)') if p.mitad else '', p.cortar, _(' al doblez') if p.mitad else '',
                                                           _(p.tela) if p.elastico else _('tela ' + p.tela)), 8.5, centro=False); yy -= 4.6
    yy -= 2
    _linea(cv, [(x, yy), (x + 16, yy)], 1.1); _texto(cv, x + 19, yy - 1, _('línea de corte (ya incluye el margen)'), 8, centro=False); yy -= 5
    _linea(cv, [(x, yy), (x + 16, yy)], 0.5, [5, 3], 0.35); _texto(cv, x + 19, yy - 1, _('línea de costura'), 8, centro=False); yy -= 5
    _linea(cv, [(x + 8, yy + 2), (x + 8, yy - 2.5)], 1.2); _texto(cv, x + 19, yy - 1, _('piquete: marca para casar dos piezas (corte de 3 mm en la orilla)'), 8, centro=False); yy -= 5
    _flecha(cv, (x, yy), (x + 16, yy), punta=3.0); _texto(cv, x + 19, yy - 1, _('hilo: esta flecha va a lo largo de la tela (el tejido estira más a lo ancho)'), 8, centro=False)


def acomodo_ploteo(piezas, ancho=900.0, sep=14.0, borde=10.0):
    """Acomoda las piezas completas en un rollo de 90 cm: cuerpo y, a su lado, las tiras de canalé giradas."""
    P = {p.nombre: p for p in piezas}
    fr, es, ma, ti, pu = P['FRENTE'], P['ESPALDA'], P['MANGA'], P['TIRA DE CUELLO'], P.get('PUÑO')
    fo, vi = P.get('FORRO DEL FRENTE'), P.get('VISTA DE CUELLO')
    cab = 78.0 + 4.6 * (len(piezas) - 4)                         # alto del título (crece con la lista de piezas)
    alto = cab + fr.alto + es.alto + ma.alto + 4 * sep + borde + (sep + fo.alto if fo else 0)
    y = alto - borde - cab - sep
    lug = []
    y -= fr.alto; lug.append((fr, borde, y, 0))
    xd = borde + fr.ancho + sep                                  # columna derecha, junto al frente
    assert xd + max(ti.alto, pu.alto if pu else 0) <= ancho - borde and ti.ancho + (sep + pu.ancho if pu else 0) <= fr.alto, 'las tiras no caben junto al frente'
    lug.append((ti, xd, y + fr.alto - ti.ancho, 90))
    if pu: lug.append((pu, xd, y + fr.alto - ti.ancho - sep - pu.ancho, 90))
    y -= sep + es.alto; lug.append((es, borde, y, 0))
    prueba = (min(xd, ancho - borde - 100), y + es.alto - 100)
    if vi:                                                       # la vista, girada, junto a la espalda y bajo el cuadro de prueba
        assert xd + vi.alto <= ancho - borde and vi.ancho + 100 + sep <= es.alto, 'la vista de cuello no cabe junto a la espalda'
        lug.append((vi, xd, y + es.alto - 100 - sep - vi.ancho, 90))
    y -= sep + ma.alto; lug.append((ma, borde, y, 0))
    if fo: y -= sep + fo.alto; lug.append((fo, borde, y, 0))
    return lug, (ancho, alto), cab, prueba


def acomodo_carta(piezas, sep=10.0):
    """Acomoda las medias piezas en una retícula de hojas carta: arriba las dos mitades del cuerpo, abajo la media
    manga y, a su lado, las tiras de canalé, el cuadro de prueba y la lista de piezas."""
    P = {p.nombre: p for p in piezas}
    fr, es, ma, ti, pu = P['FRENTE'], P['ESPALDA'], P['MANGA'], P['TIRA DE CUELLO'], P.get('PUÑO')
    b = 5.0; pu_ancho, pu_alto = (pu.ancho, pu.alto) if pu else (0.0, 0.0)
    extra = [q for q in (P.get('FORRO DEL FRENTE'), P.get('VISTA DE CUELLO')) if q]     # tercera fila: forro y vista
    cols = math.ceil(max(fr.ancho + es.ancho + sep, ma.ancho + sep + ti.alto + sep + pu_ancho, sum(q.ancho + sep for q in extra))
                     / TEJA[0] + 2 * b / TEJA[0] - 1e-9)
    ancho = cols * TEJA[0]
    alto_piezas = max(fr.alto, es.alto) + sep + max(ma.alto, ti.ancho) + 2 * b + (sep + max(q.alto for q in extra) if extra else 0)
    filas = math.ceil(alto_piezas / TEJA[1]); alto = filas * TEJA[1]
    y = alto - b - max(fr.alto, es.alto)
    lug = [(fr, b, y, 0), (es, b + fr.ancho + sep, y, 0)]
    y2 = y - sep - ma.alto; lug.append((ma, b, y2, 0))
    xd = b + ma.ancho + sep
    lug.append((ti, xd, y - sep - ti.ancho, 90))
    if pu: lug.append((pu, xd + ti.alto + sep, y - sep - pu.alto, 0))
    y3, x3 = y - sep - max(ma.alto, ti.ancho) - sep, b
    for q in extra: lug.append((q, x3, y3 - q.alto, 0)); x3 += q.ancho + sep
    px, py = xd + ti.alto + sep, y - sep - pu_alto - (sep if pu else 0) - 100   # cuadro de prueba: entero dentro de una sola hoja
    c, f = int((px + 50) // TEJA[0]), int((py + 50) // TEJA[1])
    px = min(max(px, c * TEJA[0] + 22), (c + 1) * TEJA[0] - 108); py = min(max(py, f * TEJA[1] + 8), (f + 1) * TEJA[1] - 116)
    return lug, (ancho, alto), (cols, filas), (px, py)


def pdf_ploteo(ruta, piezas, m, rot):
    from reportlab.pdfgen import canvas
    lug, (W, H), cab, prueba = acomodo_ploteo(piezas)
    cv = canvas.Canvas(ruta, pagesize=(W * MM, H * MM)); cv.setTitle(rot['titulo'] + _(' · patrón a tamaño real')); cv.setAuthor(rot['marca'])
    _leyenda(cv, 12, H - 10, m, piezas, rot['titulo'], rot['sub'] + _(' · ESCALA 1:1 · imprimir al 100 %, sin "ajustar a la hoja"'))
    _cuadro_prueba(cv, *prueba)
    for p, x, y, r in lug: dibujar(cv, p, x, y, r, m, rot['pie'])
    _texto(cv, W / 2, 4, _('%s · hoja de %.0f × %.0f cm · márgenes de costura incluidos') % (rot['titulo'], W / 10, H / 10), 8, gris=0.3)
    cv.showPage(); cv.save()
    return (W, H)


def _toca(pol, caja):
    """¿El polígono pol toca el rectángulo caja = (x0, y0, x1, y1)? (una arista lo cruza, o uno contiene al otro)"""
    x0, y0, x1, y1 = caja
    def dentro(p):                                              # punto dentro del polígono (regla par-impar)
        c = False
        for i in range(len(pol)):
            (ax, ay), (bx, by) = pol[i], pol[(i + 1) % len(pol)]
            if (ay > p[1]) != (by > p[1]) and p[0] < ax + (p[1] - ay) * (bx - ax) / (by - ay): c = not c
        return c
    if dentro(((x0 + x1) / 2, (y0 + y1) / 2)): return True
    for i in range(len(pol)):                                   # recorte de cada arista contra el rectángulo (Liang-Barsky)
        (ax, ay), (bx, by) = pol[i], pol[(i + 1) % len(pol)]
        t0, t1 = 0.0, 1.0; dx, dy = bx - ax, by - ay; fuera = False
        for p, q in ((-dx, ax - x0), (dx, x1 - ax), (-dy, ay - y0), (dy, y1 - ay)):
            if p == 0:
                if q < 0: fuera = True; break
            else:
                r = q / p
                if p < 0: t0 = max(t0, r)
                else: t1 = min(t1, r)
        if not fuera and t0 <= t1: return True
    return False


def _en_hoja(p, ox, oy, rot):
    """La línea de corte de la pieza ya colocada en la hoja (mismas cuentas que dibujar)."""
    x0, y0, x1, y1 = p.caja
    if rot == 90: return [(ox + (y1 - y0) - (y - y0), oy + (x - x0)) for x, y in p.corte]
    return [(ox + x - x0, oy + y - y0) for x, y in p.corte]


def pdf_carta(ruta, piezas, m, rot):
    from reportlab.pdfgen import canvas
    lug, (W, H), (cols, filas), (lx, ly) = acomodo_carta(piezas)
    ocupado = [_en_hoja(p, x, y, r) for p, x, y, r in lug] + [[(lx - 2, ly - 70), (lx + 150, ly - 70), (lx + 150, ly + 102), (lx - 2, ly + 102)]]
    usada = {(f, c): any(_toca(pol, (c * TEJA[0], (filas - 1 - f) * TEJA[1], (c + 1) * TEJA[0], (filas - f) * TEJA[1])) for pol in ocupado)
             for f in range(filas) for c in range(cols)}
    hojas = sum(usada.values())
    cv = canvas.Canvas(ruta, pagesize=(CARTA[0] * MM, CARTA[1] * MM)); cv.setTitle(rot['titulo'] + _(' · patrón en hojas carta')); cv.setAuthor(rot['marca'])
    mx, my = (CARTA[0] - TEJA[0]) / 2, (CARTA[1] - TEJA[1]) / 2
    letra = lambda f: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'[f]
    # el dibujo completo, guardado una vez y repetido (recortado) en cada hoja
    cv.beginForm('patron', 0, 0, W * MM, H * MM)       # sin estos límites el dibujo se recorta al tamaño de una hoja
    for p, x, y, r in lug: dibujar(cv, p, x, y, r, m, rot['pie'])
    _cuadro_prueba(cv, lx, ly)
    _leyenda(cv, lx, ly - 12, m, piezas, rot['titulo'], rot['sub'])
    cv.endForm()
    # portada con las instrucciones y el mapa de armado
    _texto(cv, 18, CARTA[1] - 24, rot['titulo'], 17, True, centro=False)
    _texto(cv, 18, CARTA[1] - 31, rot['sub'] + _(' · patrón en hojas carta'), 10, centro=False, gris=0.2)
    pasos = [_('1. Imprime todas las hojas al 100 % (tamaño real). En la ventana de impresión NO elijas "ajustar a la página".'),
             _('2. Antes de seguir, mide con regla el cuadro de prueba de la hoja %s: debe medir 10 × 10 cm.') % (letra(filas - 1 - int((ly + 50) // TEJA[1])) + str(int((lx + 50) // TEJA[0]) + 1)),
             _('3. Cada hoja trae un marco. Recorta el margen blanco de la derecha y el de abajo, justo por el marco.'),
             _('4. Pega las hojas con cinta siguiendo el mapa: la letra es la fila (A arriba) y el número la columna (1 a la izquierda).'),
             _('   Los rombos de los bordes deben coincidir con los de la hoja vecina.'),
             _('5. Recorta cada pieza por la línea continua. La línea punteada es la costura: ahí no se corta.'),
             _('6. FRENTE, ESPALDA y MANGA vienen a la mitad: su orilla recta marcada "doblez" se pone sobre el doblez de la tela.'),
             _('7. Son %d hojas. Las casillas grises del mapa quedan vacías y no se imprimen.') % hojas,
             _('8. Si prefieres una sola hoja grande, lleva patron-ploteo.pdf a un centro de copiado con plotter.')]
    for j, s in enumerate(pasos): _texto(cv, 18, CARTA[1] - 44 - j * 6, s, 9, centro=False)
    e = min(150.0 / W, 150.0 / H); ox, oy = (CARTA[0] - W * e) / 2, 22.0
    cv.saveState(); cv.translate(ox * MM, oy * MM); cv.scale(e, e); cv.doForm('patron'); cv.restoreState()
    for f in range(filas):
        for c in range(cols):
            x, y = ox + c * TEJA[0] * e, oy + (filas - 1 - f) * TEJA[1] * e
            if not usada[(f, c)]:
                cv.saveState(); cv.setFillGray(0.86); cv.rect(x * MM, y * MM, TEJA[0] * e * MM, TEJA[1] * e * MM, stroke=0, fill=1); cv.restoreState()
            _linea(cv, [(x, y), (x + TEJA[0] * e, y), (x + TEJA[0] * e, y + TEJA[1] * e), (x, y + TEJA[1] * e)], 0.4, None, 0.45, True)
            _texto(cv, x + 4.5, y + TEJA[1] * e - 5.5, letra(f) + str(c + 1), 9, True, gris=0.35)
    _texto(cv, CARTA[0] / 2, oy - 6, _('Mapa de armado (%.0f × %.0f cm ya pegado)') % (W / 10, H / 10), 9, gris=0.2)
    cv.showPage()
    for f in range(filas):
        for c in range(cols):
            if not usada[(f, c)]: continue
            X, Y = c * TEJA[0], (filas - 1 - f) * TEJA[1]
            cv.saveState()
            pa = cv.beginPath(); pa.rect(mx * MM, my * MM, TEJA[0] * MM, TEJA[1] * MM); cv.clipPath(pa, stroke=0, fill=0)
            cv.translate((mx - X) * MM, (my - Y) * MM); cv.doForm('patron'); cv.restoreState()
            _linea(cv, [(mx, my), (mx + TEJA[0], my), (mx + TEJA[0], my + TEJA[1]), (mx, my + TEJA[1])], 0.4, None, 0.5, True)
            for (px, py) in ((mx + TEJA[0] / 2, my), (mx + TEJA[0] / 2, my + TEJA[1]), (mx, my + TEJA[1] / 2), (mx + TEJA[0], my + TEJA[1] / 2)):
                _linea(cv, [(px - 3, py), (px, py + 3), (px + 3, py), (px, py - 3)], 0.5, None, 0.3, True)     # rombos para casar hojas
            _texto(cv, mx + 9, my + TEJA[1] - 9, letra(f) + str(c + 1), 16, True, gris=0.55)
            _texto(cv, CARTA[0] / 2, my - 7, _('%s · hoja %s%d (fila %s, columna %d) · tamaño real (100 %%)') % (rot['titulo'], letra(f), c + 1, letra(f), c + 1), 7.5, gris=0.3)
            cv.showPage()
    cv.save()
    return (cols, filas, hojas), (W, H)


# ---------------------------------------------------------------- DXF (para talleres con computadora)
def dxf(ruta, piezas):
    """DXF sencillo (R12, solo entidades), en milímetros y sin acentos, con las piezas una junto a otra.
    Capas: CORTE, COSTURA, PIQUETES, HILO, DOBLEZ (por donde se doblan las tiras de canalé y el dobladillo de la manga
    sin puño) y TEXTO."""
    o = []
    def ent(*kv):
        for k, v in zip(kv[::2], kv[1::2]): o.append(str(k)); o.append(('%.3f' % v) if isinstance(v, float) else str(v))
    def poli(capa, pts, cerrada):
        ent(0, 'POLYLINE', 8, capa, 66, 1, 70, 1 if cerrada else 0)
        for x, y in pts: ent(0, 'VERTEX', 8, capa, 10, float(x), 20, float(y))
        ent(0, 'SEQEND', 8, capa)
    def sin_acentos(s):
        return s.translate(str.maketrans('áéíóúñÁÉÍÓÚÑ', 'aeiounAEIOUN'))
    ent(0, 'SECTION', 2, 'ENTITIES')
    x = 0.0
    for p in piezas:
        dx, dy = x - p.caja[0], -p.caja[1]
        mv = lambda pts: [(a + dx, b + dy) for a, b in pts]
        poli('CORTE', mv(p.corte), True); poli('COSTURA', mv(p.costura), True)
        for (q, nn, mg, et) in p.piquetes:
            a, b = mv([(q[0] + nn[0] * mg, q[1] + nn[1] * mg), q])
            ent(0, 'LINE', 8, 'PIQUETES', 10, float(a[0]), 20, float(a[1]), 11, float(b[0]), 21, float(b[1]))
        a, b = mv(list(p.hilo)); ent(0, 'LINE', 8, 'HILO', 10, float(a[0]), 20, float(a[1]), 11, float(b[0]), 21, float(b[1]))
        for (a, b, estilo, et) in p.lineas:
            a, b = mv([a, b]); ent(0, 'LINE', 8, 'DOBLEZ', 10, float(a[0]), 20, float(a[1]), 11, float(b[0]), 21, float(b[1]))
        c = mv([p.centro_texto])[0]
        ent(0, 'TEXT', 8, 'TEXTO', 10, float(c[0] - 60), 20, float(c[1]), 40, 12.0, 1, sin_acentos((_('%s  CORTAR %d') % (_(p.nombre), p.cortar) + '  ' + (_(p.tela) if p.elastico else _('tela ' + p.tela))).upper()))
        x += p.ancho + 30
    ent(0, 'ENDSEC', 0, 'EOF')
    open(ruta, 'w', encoding='ascii').write('\n'.join(o) + '\n')


# ---------------------------------------------------------------- programa
def cargar(ruta):
    cfg = json.load(open(ruta, encoding='utf-8'))
    m = {k: float(v) for k, v in cfg['medidas_mm'].items()}
    for k, v in dict(inclinacion_hombro=14, margen=10, dobladillo=25, cuello_proporcion=0.82, alto_puno=0, dobladillo_manga=20,
                     forro_frente=0, margen_forro=0, forro_sobre_doblez=5, vista_cuello=0, vista_hombro=50, vista_capas=2).items(): m.setdefault(k, v)
    return cfg, m


def rotulos(cfg):
    return dict(marca=cfg.get('marca', ''), titulo='%s · %s' % (cfg.get('marca', ''), cfg.get('prenda', '')),
                sub=_('%s · versión %s · %s') % (cfg.get('talla', ''), cfg.get('version', '1'), cfg.get('fecha', '')),
                pie='%s · %s · %s' % (cfg.get('marca', ''), cfg.get('prenda', ''), cfg.get('talla', '')))


if __name__ == '__main__':
    import idioma
    args = [a for a in sys.argv[1:]]; IDI = 'es'
    if '--idioma' in args: i = args.index('--idioma'); IDI = args[i + 1]; del args[i:i + 2]
    idioma.usar(IDI); EN = IDI == 'en'
    cfg, m = cargar(args[0]); out = args[1]; os.makedirs(out, exist_ok=True)
    cfg, avisos = idioma.textos(cfg, args[0], IDI)
    for a in avisos: print('AVISO:', a)
    piezas, datos = trazar(m); rot = rotulos(cfg)
    hoja = pdf_ploteo(out + ('/pattern-plotter.pdf' if EN else '/patron-ploteo.pdf'), piezas['completas'], m, rot)
    (cols, filas, hojas), armado = pdf_carta(out + ('/pattern-letter.pdf' if EN else '/patron-carta.pdf'), piezas['mitades'], m, rot)
    dxf(out + ('/pattern.dxf' if EN else '/patron.dxf'), piezas['completas'])
    rev = comprobar(m, datos); cab = comprobar(m, datos, float(args[2]))[len(rev):] if len(args) > 2 else []
    res = dict(medidas_mm=m, costuras_mm={k: round(v, 1) for k, v in datos['costuras'].items()},
               cuello={k: round(v, 3) for k, v in datos['cuello'].items()}, manga={k: round(v, 2) for k, v in datos['manga'].items()},
               caida_hombro_mm=round(datos['puntos']['caida_hombro'], 1),
               piezas=[dict(nombre=p.nombre, cortar=p.cortar, tela=p.tela, ancho_mm=round(p.ancho, 1), alto_mm=round(p.alto, 1)) for p in piezas['completas']],
               ploteo_mm=[round(v) for v in hoja], carta=dict(columnas=cols, filas=filas, hojas=hojas, armado_mm=[round(v) for v in armado]),
               comprobaciones=[dict(bien=b, texto=t) for b, t in rev])
    json.dump(res, open(out + '/patron.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    for b, t in rev + cab: print('BIEN ' if b else 'OJO  ', t)
    print('ploteo %.0f × %.0f mm · carta %d hojas + portada (retícula de %d × %d)' % (hoja[0], hoja[1], hojas, cols, filas))
    for p in piezas['completas']: print('  %-15s %6.1f × %6.1f mm  cortar %d' % (p.nombre, p.ancho, p.alto, p.cortar))
    if idioma.FALTAN: print('AVISO: textos sin traducir en idioma.py:\n  ' + '\n  '.join(idioma.FALTAN))
    print('BIEN' if all(b for b, _t in rev + cab) else 'REVISAR')
