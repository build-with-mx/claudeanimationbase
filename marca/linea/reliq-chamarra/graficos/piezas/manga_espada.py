"""Manga · Espada: 8 × 45 cm por manga (la derecha es el espejo exacto de la izquierda).

Una espada gótica larga, puño en el hombro y punta hacia el puño de la manga:
- pomo: nudo en rombo de lados cóncavos con una gema calada, y de él nace una cruz de espinas
  chiquita (la cruz del gorro en miniatura: la espada lleva su reliquia);
- puño con vendas caladas que dan la vuelta al cilindro, entre dos virolas;
- guarda: el mismo nudo con gema, lengüeta sobre la hoja y gavilanes espinosos que salen en
  arco, sueltan una aguja en la esquina y bajan como garras; cuelgan tres goteos finos;
- hoja de 34 cm con filo áspero (como la pluma seca de las letras), arista calada al centro y
  punta de aguja;
- una rama de espinas (3 mm) enrollada en la hoja: pasa por delante y por detrás por turnos,
  con un abanico de púas en cada curva; se adelgaza y se abre al bajar y se esconde detrás de la
  hoja antes de la punta, que queda limpia.

Capas, de atrás hacia delante: vueltas de atrás de la rama → hoja → vueltas de delante → puño
y virolas → guarda y goteos → nudo del pomo y cruz. Cada capa abre antes un hueco alrededor de
sí misma; al exportar, el contorno oscuro llena esos huecos y quedan como líneas negras, como en
las letras RELIQ.

    python3 marca/linea/reliq-chamarra/graficos/piezas/manga_espada.py
"""
import math
import os

from PIL import Image, ImageDraw

from comun import D, np, salida
import vector

ANCHO, ALTO = 80, 450
MAX_X = 35.0            # ningún trazo pasa de x = ±35 mm (con el contorno: 71.8 mm de ancho)
SOLO_IZQ = os.environ.get('MANGA_SOLO_IZQ') == '1'     # para pruebas: solo la manga izquierda

# alturas (mm, y hacia abajo; el lienzo va de -225 a 225)
Y_CRUZ = -220.5         # punta de arriba de la cruz del pomo
Y_POMO = -190.0         # centro del nudo del pomo
Y_VIR1 = -181.0         # virola de arriba
YG = -125.0             # centro de la guarda
Y_VIR2 = YG - 11.8      # virola de abajo
Y_PUNTA = 219.5         # punta de la hoja
W_HOJA = 16.0           # ancho de la hoja junto a la guarda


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


def cortar(L, formas, margen, dentro=None, margen_dentro=2.0, fuera=None, margen_fuera=2.0):
    """Hueco: borra la tinta bajo `formas` y `margen` mm alrededor (como L.quitar con margen,
    pero dilatando una máscara: rápido con cientos de púas). `dentro`: el hueco solo se abre
    sobre esas formas engrosadas `margen_dentro` (la rama corta la hoja, no a sí misma);
    `fuera`: el hueco no se abre cerca de esas formas (a `margen_fuera` mm)."""
    polys = [p for p in D._lista(formas) if len(p) >= 3]
    if not polys:
        return
    k = 12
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
    if fuera is not None:
        a &= ~_dilatar(raster(D._lista(fuera)), int(round(margen_fuera * k)))
    m = Image.fromarray((a * 255).astype(np.uint8))
    m = m.resize((int(round(W * L.k / k)), int(round(H * L.k / k))), Image.BILINEAR)
    m = m.point(lambda v: 255 if v >= 128 else 0)
    L.img.paste(0, (int(round((x0 + L.ancho / 2) * L.k)), int(round((y0 + L.alto / 2) * L.k))), m)


def limpiar(L, area_min=2.5, hueco_min=1.2):
    """Quita motas sueltas (< area_min mm²) y tapa agujeros diminutos (< hueco_min mm²):
    en serigrafía las motas se caen y los agujeros se tapan."""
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


def nudo(c, rx, ry, p=1.6, n=200):
    """Nudo de lados cóncavos (p > 1) o caja de esquinas redondas (p < 1)."""
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return np.stack([c[0] + rx * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** p,
                     c[1] + ry * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** p], 1)


def contorno_trazo(c, ancho_f, paso=0.5):
    """Contorno cerrado de un trazo liso (un solo polígono, para recortes limpios)."""
    c = D.remuestrear(c, paso)
    w = ancho_f(np.linspace(0, 1, len(c)))
    nr = D.normales(c)
    return np.vstack([c + nr * w[:, None] / 2, (c - nr * w[:, None] / 2)[::-1]])


def gota(p, largo_mm, ancho):
    """Goteo como los de las letras RELIQ: línea fina casi pareja que solo se afila al final."""
    c = np.stack([np.full(30, p[0]), p[1] + np.linspace(0, largo_mm, 30)], 1)
    return D.trazo(c, lambda s: ancho * np.where(s < 0.82, 1 - 0.25 * s, (1 - 0.25 * 0.82) * (1 - s) / 0.18))


def aspero(c, ancho, tex, lados=(1, -1), aspereza=0.10, puntas=(0.18, 0.18), adelante=0.8,
           pelos=0.9, largo_pelo=(0.5, 1.2), ancho_pelo=(0.5, 0.8), paso=0.3, afilado=1.25,
           veto_pelo=None):
    """Trazo áspero como el de D.espinoso pero sin púas grandes (aquí se ponen a mano): grosor
    con ruido y mordidas, y pelos (púas chiquitas del borde) de tamaño absoluto en mm, como en
    las letras del pecho. `veto_pelo(base, punta)` → True: ese pelo no va.
    Devuelve (partes, perfil): partes = [(s, polígono, tipo)], s = fracción del largo donde
    nace, tipo = 'cuerpo' | 'pelo'; perfil(s) = grosor."""
    c = D.remuestrear(c, paso)
    n = len(c)
    s = np.linspace(0, 1, n)
    base = np.asarray(ancho(s), float) if callable(ancho) else np.full(n, float(ancho))
    Lc = D.largo(c)
    r = D.ruido(n, tex, periodo=max(4, 3.0 / paso), octavas=3)
    w = base * D.ahusado(s, puntas[0], puntas[1], afilado * 0.7) * (1 + aspereza * r)
    for i in np.nonzero(tex.uniform(0, 1, n) < (paso / 12.0))[0]:
        k = int(tex.integers(2, 5))
        a, b = max(0, i - k), min(n, i + k + 1)
        x = np.abs(np.arange(a, b) - i) / k
        w[a:b] *= 1 - aspereza * 1.8 * (1 - np.clip(x, 0, 1))
    quads = D.trazo(c, w, paso)
    partes = []
    j = 0
    for i in range(n - 1):
        if w[i] <= 1e-4 and w[i + 1] <= 1e-4:
            continue
        partes.append((s[i], quads[j], 'cuerpo')); j += 1
    for sp in tex.uniform(0.03, 0.97, int(Lc * pelos)):
        aw = tex.uniform(*ancho_pelo)
        p, t, nr = D.en(c, sp)
        wi = float(np.interp(sp, s, w))
        if wi < 0.25:
            continue
        lado = lados[int(tex.integers(0, len(lados)))]
        sentido = 1 if tex.uniform() < adelante else -1
        d = D.rotar_vec(t * sentido, tex.uniform(25, 70) * lado * sentido)
        b = p + nr * lado * wi * 0.42
        lg = tex.uniform(*largo_pelo)
        cv = tex.uniform(-0.05, 0.05) - 0.06 * lado * sentido
        if veto_pelo is not None and veto_pelo(b, b + d * lg):
            continue
        partes += [(sp, f, 'pelo') for f in D.espina(b, d, lg, aw, curva=cv)]
    return partes, (lambda q: np.interp(q, s, w))


def formas(partes):
    return [p for _, p, _ in partes]


# ================================================================ hoja

def ancho_hoja(s):
    """Ancho total de la hoja en s (0 = guarda, 1 = punta): se angosta poco y acaba en aguja."""
    s = np.asarray(s, float)
    w = W_HOJA * (1 - 0.27 * s)
    sc = 0.78
    u = np.clip((s - sc) / (1 - sc), 0, 1)
    return w * (1 - u ** 1.5)


def medio_ancho(y):
    """Medio ancho de la hoja a la altura y (0 fuera de la hoja)."""
    s = (np.asarray(y, float) - YG) / (Y_PUNTA - YG)
    return np.where((s >= 0) & (s <= 1), ancho_hoja(np.clip(s, 0, 1)) / 2, 0.0)


def hoja():
    """Hoja (cuerpo), su silueta en un solo polígono (para los huecos) y la arista calada."""
    eje = np.stack([np.zeros(600), np.linspace(YG, Y_PUNTA, 600)], 1)
    cuerpo = D.trazo(eje, ancho_hoja, paso=0.4)
    sil = [contorno_trazo(eje, ancho_hoja, paso=0.4)]
    # arista calada al centro: de bajo la lengüeta casi hasta la punta, afilada en los dos extremos
    ya, yb = YG + 25.0, YG + (Y_PUNTA - YG) * 0.93
    ce = np.stack([np.zeros(400), np.linspace(ya, yb, 400)], 1)
    la = yb - ya
    f0, f1 = 5.0 / la, 9.0 / la
    arista = D.trazo(ce, lambda s: np.minimum(1.0, np.minimum((s / f0) ** 0.7, ((1 - s) / f1) ** 0.8)) * 1.0,
                     paso=0.3)
    return cuerpo, sil, arista


def filo_aspero(rng, cada=4.0):
    """Borde áspero del filo, como la pluma seca de las letras: púas chiquitas que miran hacia la
    punta, más juntas cerca de la guarda y ninguna en la aguja final."""
    F = []
    for lado in (1, -1):
        y = YG + 12.0 + rng.uniform(0, cada)
        while y < YG + (Y_PUNTA - YG) * 0.72:
            h = float(medio_ancho(y))
            b = np.array([lado * (h - 0.25), y])
            d = D.rotar_vec((0, 1), -lado * rng.uniform(18, 40))
            F += D.espina(b, d, rng.uniform(0.6, 1.2), rng.uniform(0.5, 0.7))
            s_ = (y - YG) / (Y_PUNTA - YG)
            y += cada * (0.6 + 1.2 * s_) * rng.uniform(0.6, 1.4)
    return F


# ================================================================ rama de espinas enrollada

def rama(rng, tex, vueltas=4, y0=YG + 26.0, paso_v=63.0, sep=7.0, caida=0.07):
    """Rama espinosa en hélice alrededor de la hoja. Empieza y acaba detrás de la hoja (x = 0,
    lado de atrás); `caida`: las vueltas de delante bajan un poco (se ve desde arriba).
    Púas grandes solo en las curvas que asoman a los lados de la hoja: un abanico de dos o tres
    que sale del centro de la curva hacia fuera (sobre la hoja ensuciarían la arista).
    Devuelve (delante, atras): formas de cada lado de la hoja."""
    n = 4000
    u = np.linspace(0, 1, n)
    th = np.pi + u * 2 * np.pi * vueltas
    y1 = y0 + paso_v * vueltas
    ylin = y0 + (y1 - y0) * (u * 0.80 + 0.20 * u ** 2)     # más apretada junto a la guarda
    ylin += 2.2 * D.ruido(n, rng, periodo=n / 7, octavas=2)
    R = (medio_ancho(ylin) + sep * (1 - 0.15 * u)) * (1 + 0.07 * D.ruido(n, rng, periodo=n / 9, octavas=2))
    x = R * np.sin(th)
    y = ylin + caida * R * np.cos(th)
    c = np.stack([x, y], 1)
    arco = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
    arco /= arco[-1]
    frente = lambda sp: math.cos(float(np.interp(sp, arco, th))) > 0
    ancho = lambda s: 2.9 - 1.0 * s

    def libre(b, p):
        """La púa queda lejos de la hoja y dentro del lienzo."""
        for q in np.linspace(0, 1, 9):
            x_, y_ = b + (p - b) * q
            if abs(x_) < float(medio_ancho(y_)) + 2.6 or abs(x_) > MAX_X:
                return False
        return True
    partes, perfil = aspero(c, ancho, tex, puntas=(0.03, 0.03), aspereza=0.10, pelos=0.6,
                            largo_pelo=(0.5, 1.1), ancho_pelo=(0.45, 0.7))
    delante, atras = [], []
    for sp, f, tipo in partes:
        if frente(sp):
            delante.append(f)
        else:
            if tipo == 'pelo':
                ctr = f.mean(0)
                if abs(ctr[0]) < float(medio_ancho(ctr[1])) + 2.2:
                    continue
            atras.append(f)
    # abanicos de púas: en cada curva, antes del vértice hacia atrás, en el vértice hacia fuera
    # y después hacia delante (en el sentido en que baja la rama)
    for k in range(1, 2 * vueltas + 1):
        ta = np.pi + k * np.pi - np.pi / 2                 # vértice de la curva k
        abanico = [(-0.60, -26, 0.70), (-0.05, 12, 1.0), (0.52, 44, 0.78)]
        if rng.uniform() < 0.35:                            # algunas curvas con solo dos púas
            del abanico[int(rng.integers(0, 3))]
        for dth, ang, fl in abanico:
            t_ = ta + dth + rng.uniform(-0.08, 0.08)
            sp = float(np.interp(t_, th, arco))
            p, t, nr = D.en(c, sp)
            fuera = np.array([np.sign(p[0]), 0.0])
            if np.dot(nr, fuera) < 0:
                nr = -nr
            wi = float(perfil(sp))
            sentido = 1 if np.dot(t, (0, 1)) >= 0 else -1           # tangente hacia abajo
            tb = t * sentido
            # girar la normal hacia delante (ang > 0) o hacia atrás (ang < 0)
            d = nr * math.cos(math.radians(ang)) + tb * math.sin(math.radians(ang))
            d = D.rotar_vec(d, rng.uniform(-11, 11))
            lg = rng.uniform(7.0, 10.0) * fl * (1 - 0.22 * sp)
            b = p + nr * wi * 0.38
            if not libre(b, b + d * lg):
                lg *= 0.7
                if not libre(b, b + d * lg):
                    continue
            # se curva un poco hacia delante, como las púas de las letras
            giro = 1 if d[0] * tb[1] - d[1] * tb[0] > 0 else -1
            atras += D.espina(b, d, lg, wi * rng.uniform(0.42, 0.50), curva=giro * rng.uniform(0.03, 0.09))
    return delante, atras


# ================================================================ guarda, puño y pomo

def guarda(tex):
    """Nudo en rombo de lados cóncavos, lengüeta sobre la hoja y dos gavilanes: salen en arco,
    en la esquina el trazo sigue en una aguja hacia fuera y una garra baja hasta una punta fina.
    Mismas púas grandes de los dos lados; el borde áspero cambia."""
    F = [nudo((0, YG), 7.8, 9.2, p=2.3)]
    F += D.espina((0, YG + 6.0), (0, 1), 16.5, 5.0, afilado=1.0)
    brazo = D.suave([(1.5, 0.0), (9.0, -1.4), (17.0, -2.0), (23.5, -1.0), (26.8, 1.8), (28.2, 6.5),
                     (27.6, 12.5), (26.0, 18.0), (24.0, 23.5)], 24) + (0, YG)
    for lado in (1, -1):
        c = brazo.copy()
        c[:, 0] *= lado
        partes, _ = aspero(c, lambda s: np.interp(s, [0, 0.42, 0.62, 1], [6.4, 4.4, 4.0, 2.2]), tex,
                           puntas=(0, 0.32), pelos=0.22, largo_pelo=(0.5, 1.0), ancho_pelo=(0.5, 0.75),
                           lados=(-lado,), aspereza=0.08,
                           veto_pelo=lambda b, p: b[1] > YG + 11.0)   # la garra acaba limpia
        F += formas(partes)
        # púas grandes puestas a mano: dos arriba, una en la garra (todas hacia fuera)
        for sp, lg, ang in ((0.17, 7.5, 44), (0.33, 6.0, 36), (0.74, 5.0, 40)):
            p, t, nr = D.en(c, sp)
            wi = float(np.interp(sp, [0, 0.42, 0.62, 1], [6.4, 4.4, 4.0, 2.2]))
            d = D.rotar_vec(t, -ang * lado)
            F += D.espina(p - nr * lado * wi * 0.40, d, lg, wi * 0.36, curva=0.05 * lado)
        # aguja de la esquina: el trazo de arriba sigue hacia fuera y un poco hacia arriba
        F += D.espina((lado * 25.0, YG - 0.4), (lado * 1.0, -0.36), 10.0, 3.2, curva=-0.06 * lado, afilado=1.2)
    return F


def gema():
    """Rombo calado al centro de la guarda."""
    return [nudo((0, YG), 2.5, 3.2, p=2.3)]


def goteos_guarda(rng):
    """Tres goteos finos bajo los gavilanes, de distinto largo (como bajo los trazos de RELIQ)."""
    F = []
    for x, lg in ((-19.6, 15.0), (-14.0, 7.0), (16.4, 11.5)):
        F += gota((x, YG + 0.2), lg + rng.uniform(-0.8, 0.8), 1.05 * rng.uniform(0.92, 1.08))
    return F


def puno(rng):
    """Puño con vendas (líneas caladas que dan la vuelta al cilindro, a mano: ni el paso ni la
    inclinación son exactos) y dos virolas."""
    ya, yb = Y_VIR2 - 1.0, Y_VIR1 + 1.0
    pe = np.stack([np.zeros(80), np.linspace(ya, yb, 80)], 1)
    ancho = lambda s: 8.6 + 1.1 * np.sin(np.pi * s)
    cuerpo = D.trazo(pe, ancho, paso=0.4)
    vendas = []
    phi = np.linspace(-np.pi / 2, np.pi / 2, 40)
    y = ya - 3.6
    while y > yb + 4.0:
        r = ancho((ya - y) / (ya - yb)) / 2 + 0.8
        linea = np.stack([r * np.sin(phi), y + rng.uniform(1.35, 1.65) * phi], 1)
        vendas += D.trazo(linea, 1.0, paso=0.25)
        y -= 4.2 + rng.uniform(-0.25, 0.25)
    virolas = [nudo((0, Y_VIR1), 6.0, 1.8, p=0.3), nudo((0, Y_VIR2), 6.4, 1.8, p=0.3)]
    return cuerpo, vendas, virolas


def cruz_pomo(rng, alto=33.0, ancho=26.0, grosor=4.1, cruce=0.30):
    """Cruz de espinas chiquita (la del gorro en miniatura): brazos del centro hacia fuera,
    puntas partidas en tres agujas arriba y a los lados; el pie entra en el nudo del pomo."""
    y0 = Y_CRUZ
    yc = y0 + alto * cruce
    F = []
    fines = {'arriba': (0, y0 + grosor * 0.95), 'izq': (-ancho / 2 + grosor * 0.95, yc),
             'der': (ancho / 2 - grosor * 0.95, yc),
             'abajo': (0, Y_POMO)}
    for k, b in fines.items():
        a = np.array((0.0, yc)); b = np.array(b, float); d = b - a
        u = d / np.linalg.norm(d)
        a = a - u * grosor * 0.6
        cl = np.stack([np.linspace(a[0], b[0], 40), np.linspace(a[1], b[1], 40)], 1)
        if k == 'abajo':
            f, _ = D.espinoso(cl, grosor * 0.92, rng, cada=99, puntas=(0, 0), pelos=0.0,
                              aspereza=0.03)
        else:
            f, _ = D.espinoso(cl, lambda s: grosor * (1.05 - 0.2 * s), rng, cada=99, puntas=(0, 0.30),
                              pelos=0.18, largo_pelo=(0.12, 0.25), aspereza=0.06)
            F += D.punta_partida(b - u * grosor * 0.9, d, grosor * 1.8, grosor * 0.44, n=3, abre=25, rng=rng)
        F += f
    t = np.linspace(0, 2 * np.pi, 120, endpoint=False); rr = grosor * 1.05
    F.append(np.stack([rr * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 1.6,
                       yc + rr * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** 1.6], 1))
    return F


# ================================================================ composición

def dibujar():
    L = D.Lienzo(ANCHO, ALTO, px_mm=12, sobre=3)
    rng = np.random.default_rng(771)
    tex = np.random.default_rng(772)

    delante, atras = rama(np.random.default_rng(509), np.random.default_rng(510))
    cuerpo_hoja, sil_hoja, arista = hoja()
    filo = filo_aspero(np.random.default_rng(612))
    cuerpo_hoja, sil_hoja = cuerpo_hoja + filo, sil_hoja + filo
    cuerpo_puno, vendas, virolas = puno(np.random.default_rng(33))
    G = guarda(tex)

    L.poner(atras)                                   # vueltas de atrás de la rama
    cortar(L, sil_hoja, 1.3)
    L.poner(cuerpo_hoja)
    cortar(L, arista, 0.0, fuera=delante, margen_fuera=0.6)   # la arista llega hasta la rama
    cortar(L, delante, 1.2, dentro=sil_hoja, margen_dentro=0.5)
    L.poner(delante)                                 # vueltas de delante
    L.poner(cuerpo_puno)
    L.quitar(vendas)
    cortar(L, virolas, 0.9)
    L.poner(virolas)
    cortar(L, G, 1.2)
    L.poner(G)
    L.quitar(gema())
    L.poner(goteos_guarda(rng))
    pomo = [nudo((0, Y_POMO), 5.4, 7.6, p=2.5)]
    cortar(L, pomo, 1.0)
    L.poner(pomo)
    L.poner(cruz_pomo(np.random.default_rng(11)))   # la cruz nace del nudo: una sola pieza
    L.quitar([nudo((0, Y_POMO), 1.9, 2.8, p=2.3)])
    q, t = limpiar(L)
    print('limpieza: %d motas quitadas, %d agujeros tapados' % (q, t))
    return L


if __name__ == '__main__':
    L = dibujar()
    salida(L, 'manga-espada-izq', 'Reliq · espada (manga izquierda) · 8 × 45 cm', ancho_px=480)
    if not SOLO_IZQ:
        der = L.copia()                              # espejo exacto respecto al eje de la espada
        der.img = L.img.transpose(Image.FLIP_LEFT_RIGHT)
        der.d = ImageDraw.Draw(der.img)
        salida(der, 'manga-espada-der', 'Reliq · espada (manga derecha) · 8 × 45 cm', ancho_px=480)
