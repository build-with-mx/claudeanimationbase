"""Estampado por capas: arma la textura de la prenda por capas, como un diseño y no como una foto pegada.

  1. Tela nueva y limpia: negro lavado con desgaste en costuras y orillas (sin las arrugas de la foto).
  2. Tinta: de cada foto se separa lo estampado (la diferencia con el tono de la tela en esa zona) y se pasa a la tela nueva.
  3. Humo: el humo del frente sigue hacia los costados, da la vuelta a la espalda y rodea las mangas.
  4. Rótulos: el rótulo del pecho y el de la nuca no van con el resto de la tinta. Se borran de la foto y se vuelven a
     poner como una capa aparte: silueta limpia (rotulo.py), centrada en la prenda y de un solo color. Según la técnica
     que pida fotos_reliq.py van bordados (bordado.py: hilos, dirección de puntada y relieve; lo normal) o en puff print
     (tinta que se infla). Deja rotulos.json con su lugar y, si van bordados, los mapas finos bordado_*.png.
  5. Confección: costuras a la vista con hilo lila, dobladillo (una banda con relieve) y etiqueta tejida. El cuello y los puños de canalé
     son piezas aparte (cosidas en la simulación) y aquí reciben su propio tejido. Si la prenda no trae puños (CUFF = 0 en
     pattern.json), cada manga es una sola pieza y termina en su propio dobladillo, igual que el bajo.
Además escribe un "mapa de material": rojo = relieve (canalé, costuras, pespuntes, rótulos), verde = dónde hay tejido
waffle, azul = dónde hay tinta puff (el render le da otro acabado: mate y sin pelusa).

Uso: python3 estampado.py <carpeta_sim> <foto_frente> <foto_espalda> <textura.png> <material.png> [tam=4096] [fuente.ttf] [--liso]
Con --liso la prenda va sin estampado: tela lisa, solo con los rótulos (bordados o en puff), el canalé, las costuras y la
etiqueta. Las fotos se siguen pidiendo porque de ellas se calca el rótulo.
"""
import sys, json, math, os, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fotos_reliq import fotos
import rotulo, bordado
LISO = '--liso' in sys.argv; sys.argv = [a for a in sys.argv if a != '--liso']     # sin estampado: solo tela y rótulos
SIM, FFRONT, FBACK, OUT, OUTM = sys.argv[1:6]
N = int(sys.argv[6]) if len(sys.argv) > 6 else 4096
FONT = sys.argv[7] if len(sys.argv) > 7 else None
pat = json.load(open(SIM + '/pattern.json')); M = pat['medidas']; uv = json.load(open(SIM + '/uv.json'))
ISL = {i['name']: i for i in uv['islands']}
HC, L, NW, FD, BD, SX, SD, AH, SL, SE, CW, RIB, CUFF = [M[k] for k in ('HC', 'L', 'NW', 'FD', 'BD', 'SX', 'SD', 'AH', 'SL', 'SE', 'CW', 'RIB', 'CUFF')]
TW = 2 * math.hypot(HC - SX, AH)
LM = SL - CUFF                                   # largo de la manga sin el puño (el puño es otra pieza)
SIN_PUNO = CUFF <= 0                             # sin puños: la manga llega de una pieza hasta su orilla
def medio_ancho(t): return TW / 2 - (TW / 2 - SE / 2) * np.clip(t / LM, 0, 1)     # medio ancho de la manga a t mm de la copa
FOTOS = fotos(M)
f32 = np.float32
front = np.asarray(Image.open(FFRONT).convert('RGB')).astype(f32) / 255
back = np.asarray(Image.open(FBACK).convert('RGB')).astype(f32) / 255

# ---------- paleta ----------
BASE = np.array([41, 40, 44], f32) / 255        # negro lavado, casi neutro
GASTE = np.array([92, 90, 94], f32) / 255       # a dónde tira la tela cuando se desgasta
LILA = np.array([124, 111, 138], f32) / 255     # canalé del cuello
HILO = np.array([150, 138, 162], f32) / 255     # hilo de las costuras a la vista
VINO = np.array([150, 66, 86], f32) / 255
PUFF = np.array([122, 62, 78], f32) / 255       # tinta puff de los rótulos: el vino del concepto, parejo y opaco
ALTO_PUFF = 1.25                                # cuánto se levanta la tinta puff en un rótulo grande, mm (en uno chico, menos)
                                                # (el mapa de relieve guarda de -1.3 a +1.3 mm: no pasar de ahí)
HEM = 28.0                                      # alto del dobladillo, mm
HEM_M = 22.0                                    # alto del dobladillo de la manga cuando no lleva puño, mm
LT = LM - (HEM_M + 9.0 if SIN_PUNO else 0.0)    # hasta dónde llega el dibujo de la manga, en mm desde la copa: con puño, hasta su
                                                # costura; sin puño se detiene poco antes del dobladillo, como en el cuerpo
ALTO_HEM = 0.85                                 # cuánto sobresale el dobladillo (tela doble), mm de relieve
GAN = 1.12                                      # fuerza de la tinta

# ---------- utilidades ----------
def sample(img, X, Y):
    h, w = img.shape[:2]
    X = np.clip(X, 0, w - 1.001); Y = np.clip(Y, 0, h - 1.001)
    x0 = X.astype(np.int32); y0 = Y.astype(np.int32); fx = (X - x0)[..., None]; fy = (Y - y0)[..., None]
    return (img[y0, x0] * (1 - fx) + img[y0, x0 + 1] * fx) * (1 - fy) + (img[y0 + 1, x0] * (1 - fx) + img[y0 + 1, x0 + 1] * fx) * fy
def sstep(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-9), 0, 1); return t * t * (3 - 2 * t)
def vnoise(X, Y, cell, seed):
    gx = X / cell; gy = Y / cell; x0 = np.floor(gx).astype(np.int64); y0 = np.floor(gy).astype(np.int64); fx = gx - x0; fy = gy - y0
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    def h(i, j):
        n = (i * 374761393 + j * 668265263 + seed * 974711) & 0xffffffff; n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
        return ((n ^ (n >> 16)) & 0xffff) / 65535.0
    return ((h(x0, y0) * (1 - fx) + h(x0 + 1, y0) * fx) * (1 - fy) + (h(x0, y0 + 1) * (1 - fx) + h(x0 + 1, y0 + 1) * fx) * fy).astype(f32)
def gblur(a, sig):
    """Desenfoque gaussiano exacto (por FFT, con bordes reflejados)."""
    p = int(3 * sig) + 1; sq = a.ndim == 2
    if sq: a = a[..., None]
    b = np.pad(a, ((p, p), (p, p), (0, 0)), mode='reflect')
    fy = np.fft.fftfreq(b.shape[0])[:, None]; fx = np.fft.rfftfreq(b.shape[1])[None, :]
    k = np.exp(-2 * (np.pi * sig) ** 2 * (fx * fx + fy * fy))
    out = np.stack([np.fft.irfft2(np.fft.rfft2(b[..., c]) * k, s=b.shape[:2]) for c in range(b.shape[2])], -1)[p:-p, p:-p].astype(f32)
    return out[..., 0] if sq else out
def polymask(shape, draw, feather):
    im = Image.new('L', (shape[1], shape[0]), 0); draw(ImageDraw.Draw(im))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(feather))).astype(f32) / 255
def mix(a, b, m):
    m = np.asarray(m, f32)
    if m.ndim == 0: return a * (1 - m) + b * m
    return a * (1 - m[..., None]) + b * m[..., None]
def dist_poly(X, Y, pts):
    P = np.array(pts, f32); seg = np.linalg.norm(np.diff(P, axis=0), axis=1); arc = np.concatenate([[0], np.cumsum(seg)])
    best = np.full(X.shape, 1e9, f32); barc = np.zeros(X.shape, f32)
    for k in range(len(P) - 1):
        ax, ay = P[k]; bx, by = P[k + 1]; dx, dy = bx - ax, by - ay; l2 = dx * dx + dy * dy + 1e-9
        t = np.clip(((X - ax) * dx + (Y - ay) * dy) / l2, 0, 1); d = np.hypot(X - (ax + t * dx), Y - (ay + t * dy))
        m = d < best; best = np.where(m, d, best); barc = np.where(m, arc[k] + t * seg[k], barc)
    return best, barc

def a_foto(F, X, Y):
    """De milímetros del patrón (X desde el centro de la prenda, Y desde el hombro) a pixeles de la foto.
    'cx' es por dónde pasa el eje del dibujo. Si el dibujo viene girado en la foto ('giro' = grados en sentido horario y
    la fila sobre la que gira, donde se midió 'cx'), aquí se endereza: en la prenda queda derecho y sobre el centro."""
    s = F['s']; u = X * s; v = F['ancla'][0] + (F['ancla'][1] - Y) * s
    if 'giro' not in F: return F['cx'] + u, v
    a = math.radians(F['giro'][0]); y0 = F['giro'][1]; v = v - y0
    return F['cx'] + u * math.cos(a) - v * math.sin(a), y0 + u * math.sin(a) + v * math.cos(a)

def rellenar(img, hueco):
    """Rellena una zona de la foto con lo que la rodea, de la orilla hacia adentro (lo cercano manda)."""
    out = img.copy(); ok = (~hueco).astype(f32)
    for sg in (1.5, 3.0, 6.0, 12.0, 24.0, 48.0):
        if ok.min() > 0.5: break
        num = gblur(out * ok[..., None], sg); den = gblur(ok, sg)
        nuevo = (ok < 0.5) & (den > 0.2)
        out[nuevo] = num[nuevo] / den[nuevo][..., None]; ok[nuevo] = 1
    return out

def sin_rotulo(photo, F):
    """La foto sin su rótulo: lo rojo de la caja se rellena con lo que tiene alrededor (tela, humo o el arco que pasa por
    detrás). El rótulo se vuelve a poner aparte, limpio, centrado y en relieve.
    El relleno solo trae el tono (queda liso, como desenfocado). El detalle se toma del otro lado del dibujo: el arco es
    simétrico respecto a su eje, y donde una letra tapaba un lado casi siempre el lado contrario está a la vista."""
    x0, y0, x1, y1 = F['rotulo']['caja']; mg = 60
    hueco = rotulo.mancha(photo, F['rotulo']['caja'])
    ya, yb, xa, xb = max(0, y0 - mg), min(photo.shape[0], y1 + mg), max(0, x0 - mg), min(photo.shape[1], x1 + mg)
    hh = hueco[ya:yb, xa:xb]; base = rellenar(photo[ya:yb, xa:xb], hh)
    # espejo respecto al eje del dibujo (una recta inclinada 'giro' grados que pasa por cx en la fila de giro)
    a = math.radians(F['giro'][0]) if 'giro' in F else 0.0; c = np.array([F['cx'], F['giro'][1] if 'giro' in F else 0.0], f32)
    n = np.array([math.cos(a), math.sin(a)], f32)                      # normal al eje
    px, py = np.meshgrid(np.arange(xa, xb, dtype=f32), np.arange(ya, yb, dtype=f32))
    k = 2 * ((px - c[0]) * n[0] + (py - c[1]) * n[1]); mx = px - k * n[0]; my = py - k * n[1]
    dentro = (mx >= 0) & (mx < photo.shape[1] - 1) & (my >= 0) & (my < photo.shape[0] - 1)
    esp = sample(photo, mx, my); libre = dentro & (sample(hueco.astype(f32)[..., None], mx, my)[..., 0] < 0.02)
    P = gblur(photo[ya:yb, xa:xb], 1.0)
    det = esp - gblur(esp, 4.0)                                        # solo el detalle fino del lado contrario
    hay = gblur((np.abs(P - gblur(P, 4.0)).max(-1) > 0.02).astype(f32), 6.0)    # cuánto dibujo fino hay por ahí en este lado
    w = gblur((hh & libre).astype(f32), 1.2) * hh * sstep(0.05, 0.25, hay)       # donde es pura tela o humo liso no se inventa nada
    out = photo.copy(); out[ya:yb, xa:xb] = np.where(hh[..., None], np.clip(base + det * w[..., None], 0, 1), photo[ya:yb, xa:xb])
    print('  rótulo borrado de la foto: %d pixeles (con detalle del lado contrario en %d)' % (hueco.sum(), (w > 0.5).sum()))
    return out

# ---------- 2. tinta: separar lo estampado de la tela de la foto ----------
def tinta(photo, F, nombre, margen):
    """Devuelve (delta, alfa): cuánto más clara que la tela es cada zona, y dónde hay estampado.
    La foto trae tejido y arrugas con casi el mismo brillo que el humo tenue, así que el brillo solo no alcanza:
    solo cuenta como estampado lo que queda cerca de tinta clara de verdad (blancos, cremas, vino)."""
    P = gblur(photo, 1.5)                                        # quita la cuadrícula del tejido de la foto
    lum = P.mean(-1)
    ex, ey, ea, eb = F['cuello']
    def draw(d):
        d.polygon([tuple(p) for p in F['visible']], fill=255)
        for g in ('manga_izq', 'manga_der'):
            if g in F: d.polygon([tuple(p) for p in F[g]['ext']] + [tuple(p) for p in F[g]['int']][::-1], fill=255)
        d.ellipse([ex - ea - 10, ey - eb - 10, ex + ea + 10, ey + eb + 10], fill=0)
    prenda = polymask(photo.shape, draw, 3)
    rel = (P[..., 0] - P[..., 2]) / np.maximum(lum, 0.04)        # la tela de la foto es azulada; la tinta, neutra o cálida
    fuerte = np.maximum(sstep(0.40, 0.52, lum) * sstep(-0.16, -0.11, rel), sstep(-0.06, 0.02, rel) * sstep(0.10, 0.16, lum)) * (prenda > 0.5)
    corte = 1.0
    if 'bajo' in F:
        # La foto es de la prenda tendida: bajo la línea del dobladillo siguen el dobladillo y, más abajo, la otra cara de
        # la prenda, que asoma (y el piso). Nada de eso es estampado de esta cara: se corta poco antes de la línea.
        yb = np.interp(np.arange(photo.shape[1]), [p[0] for p in F['bajo']], [p[1] for p in F['bajo']]).astype(f32)[None, :]
        corte = 1 - sstep(yb - 30, yb - 10, np.arange(photo.shape[0], dtype=f32)[:, None])
        fuerte = fuerte * (corte > 0.5)
    zona = sstep(0.015, 0.10, gblur(fuerte, margen))            # zona del dibujo, con margen para el humo
    lisa = ((prenda > 0.5) & (gblur(fuerte, 12) < 0.02) & (lum < 0.42)).astype(f32)   # pixeles que son solo tela
    n1 = gblur(P * lisa[..., None], 45); d1 = gblur(lisa, 45)
    n2 = gblur(P * lisa[..., None], 200); d2 = gblur(lisa, 200)
    glob = np.median(P[lisa > 0.5], 0)
    f2 = mix(np.broadcast_to(glob, P.shape), n2 / np.maximum(d2, 1e-4)[..., None], sstep(0.02, 0.15, d2))
    tono = mix(f2, n1 / np.maximum(d1, 1e-4)[..., None], sstep(0.08, 0.35, d1))    # tono de la tela en cada zona de la foto
    delta = P - tono                                             # se pasa tal cual (también lo más oscuro que la tela)
    delta = delta * sstep(0.02, 0.07, np.abs(delta).max(-1))[..., None]   # lo que casi no se distingue de la tela es tela
    a = zona * corte
    print('  tinta %s: tela de la foto %s, estampado en %.0f%% de la prenda' % (nombre, (glob * 255).round(0), 100 * a[prenda > 0.5].mean()))
    return delta, a

# ---------- atlas ----------
PPM = ISL['Frente']['scale'] * N                 # pixeles de textura por mm
MMUV = 1 / ISL['Frente']['scale']
atlas = np.zeros((N, N, 3), f32); atlas[:] = BASE
hmap = np.zeros((N, N), f32)                     # relieve en mm
wmask = np.ones((N, N), f32)                     # 1 = tejido waffle, 0 = canalé / etiqueta
pmask = np.zeros((N, N), f32)                    # 1 = tinta puff
def panel_grid(name):
    i = ISL[name]; s = i['scale']; ox, oy = i['offset']; w, h = i['size_mm']
    x0 = int(math.floor(ox * N)); x1 = int(math.ceil((ox + w * s) * N)); y1 = N - int(math.floor(oy * N)); y0 = N - int(math.ceil((oy + h * s) * N))
    pad = 10; x0 = max(0, x0 - pad); x1 = min(N, x1 + pad); y0 = max(0, y0 - pad); y1 = min(N, y1 + pad)
    px, py = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
    lx = (px / N - ox) / s; ly = ((N - py) / N - oy) / s
    return (x0, y0, x1, y1), lx.astype(f32), ly.astype(f32)
def put(rect, img, H, Wm, Pf=None):
    x0, y0, x1, y1 = rect; atlas[y0:y1, x0:x1] = np.clip(img, 0, 1); hmap[y0:y1, x0:x1] = H; wmask[y0:y1, x0:x1] = Wm
    if Pf is not None: pmask[y0:y1, x0:x1] = Pf

# ---------- 1. tela ----------
def tela(lx, ly, seed, alto):
    """Negro lavado: manchas suaves de lavado, hilo irregular y un poco más claro hacia arriba (sol)."""
    wash = 0.5 * vnoise(lx, ly, 140, seed) + 0.3 * vnoise(lx, ly, 47, seed + 1) + 0.2 * vnoise(lx, ly, 13, seed + 2)
    hilo = vnoise(lx * 3.0, ly, 1.1, seed + 3) * 0.6 + vnoise(lx, ly, 0.55, seed + 4) * 0.4
    sol = sstep(0.55, 1.0, ly / alto)
    v = (0.86 + 0.30 * wash) * (0.90 + 0.20 * hilo) * (1 + 0.10 * sol)
    col = BASE[None, None, :] * v[..., None]
    return mix(col, GASTE[None, None, :] * (0.8 + 0.4 * wash)[..., None], 0.05 * sol + 0.05 * sstep(0.62, 0.9, wash))
def gastar(out, d, ancho, fuerza, X, Y, seed):
    """Desgaste: la tela se aclara pegada a una orilla o costura (d = mm de distancia)."""
    n = vnoise(X, Y, 6.0, seed) * 0.6 + vnoise(X, Y, 1.6, seed + 1) * 0.4
    k = fuerza * np.exp(-(d / ancho) ** 2) * sstep(0.25, 0.8, n)
    return mix(out, GASTE[None, None, :] * (0.85 + 0.3 * n)[..., None], np.clip(k, 0, 1))
def pespunte(out, H, d, arc, color, largo=3.2, hueco=1.3, ancho=0.45, fuerza=0.85, alto=0.18):
    """Puntadas: rayitas a lo largo de una línea (d = distancia a la línea, arc = avance sobre ella)."""
    fase = (arc % (largo + hueco)); on = sstep(0, 0.35, fase) * (1 - sstep(largo - 0.35, largo, fase))
    k = np.exp(-(d / ancho) ** 2) * on
    return mix(out, np.broadcast_to(color, out.shape), fuerza * k), H + alto * k
def canale(X, Y, r, col, seed, paso=2.4):
    """Canalé: r = coordenada que cruza los canales, en mm."""
    c = 0.5 - 0.5 * np.cos(r / paso * 2 * np.pi)
    wash = 0.6 * vnoise(X, Y, 40, seed) + 0.4 * vnoise(X, Y, 9, seed + 1)
    v = (0.74 + 0.34 * c) * (0.86 + 0.28 * wash)
    return col[None, None, :] * v[..., None], 0.34 * (c - 0.5)

def dobladillo(out, H, lx, ly, alto, seed):
    """Dobladillo: la orilla (ly = 0) va doblada hacia adentro `alto` mm y cosida con dos pespuntes; ahí la tela es doble.
    Por fuera se nota como una banda apenas más alta que el resto: un escalón donde termina el doblez (con su raya de
    sombra arriba), los dos pespuntes hundidos y la orilla de abajo redonda. Y como en toda prenda lavada, lo que
    sobresale se gasta más: el escalón y el doblez quedan más claros. (El grosor de la orilla lo pone malla.py.)"""
    banda = 1 - sstep(alto - 0.7, alto + 0.7, ly)
    out = out * (1 - 0.46 * np.exp(-((ly - alto - 0.8) / 1.0) ** 2))[..., None]                      # sombra donde la banda se despega del cuerpo
    H = H + ALTO_HEM * banda + 0.20 * np.exp(-((ly - alto + 1.6) / 1.3) ** 2) - 0.45 * (1 - sstep(0.0, 2.6, ly))
    n = vnoise(lx, ly, 18.0, seed + 44)
    out = mix(out, GASTE[None, None, :] * (0.85 + 0.3 * n)[..., None], banda * (0.08 + 0.07 * sstep(0.2, 0.8, n)))    # la banda, un poco más lavada
    for off in (alto - 3.0, alto - 8.5):
        H = H - 0.16 * np.exp(-((ly - off) / 0.9) ** 2)                                              # cada pespunte hunde la tela
        out, H = pespunte(out, H, ly - off, lx, BASE * 2.1, largo=2.8, hueco=1.1, fuerza=0.62, alto=0.14)
        out = out * (1 - 0.12 * np.exp(-((ly - off) / 2.2) ** 2) * (0.5 + vnoise(lx, ly, 5.0, seed + 41)))[..., None]   # fruncido del pespunte
    claro = GASTE[None, None, :] * (0.85 + 0.3 * vnoise(lx, ly, 3.0, seed + 46))[..., None]
    for d, parejo, ancho, fuerza, sd in ((ly, 0.24, 1.6, 0.45, 45), (np.abs(ly - alto + 1.3), 0.28, 1.5, 0.50, 43)):   # doblez de abajo y escalón de arriba
        out = mix(out, claro, parejo * np.exp(-(d / 1.2) ** 2))                                      # una raya pareja y tenue...
        out = gastar(out, d, ancho, fuerza, lx, ly, seed + sd)                                       # ...y encima el desgaste, a manchas
    return gastar(out, ly, 4.0, 0.38, lx, ly, seed + 42), H

# ---------- 3. capa de tinta del cuerpo (dibujo + humo que sigue hacia los costados) ----------
INKF = INKB = INKFL = None
MASCARAS = {}
BORDE_IZQ = [(392, 232), (388, 388), (400, 700), (410, 1000), (425, 1300), (440, 1400), (440, 1520)]      # hasta dónde deja ver la manga, foto del frente
BORDE_DER = [(1248, 222), (1246, 395), (1215, 600), (1195, 800), (1185, 1000), (1190, 1200), (1196, 1400), (1200, 1540)]
def capa_cuerpo(nombre, photo, INK, F, X, Y, seed, baja=None):
    """Tinta de la foto sobre el cuerpo. Devuelve (tinta ya multiplicada por su cobertura, cobertura).
    'baja' es la tinta desenfocada: con ella el humo sigue más allá de donde la manga tapaba la foto (en espejo y difuminado)."""
    s = F['s']; PX, PY = a_foto(F, X, Y)
    if nombre not in MASCARAS:
        ex, ey, ea, eb = F['cuello']
        def draw(d):
            d.polygon([tuple(p) for p in F['visible']], fill=255)
            d.ellipse([ex - ea - 10, ey - eb - 10, ex + ea + 10, ey + eb + 10], fill=0)
            if 'texto_malo' in F: d.rectangle(F['texto_malo'], fill=0)
            for ln in F.get('quitar', []): d.line([tuple(p) for p in ln], fill=0, width=46)
        MASCARAS[nombre] = polymask(photo.shape, draw, 36)[..., None]
    m0 = sample(MASCARAS[nombre], PX, PY)[..., 0]
    lo = 0.56 + 0.22 * vnoise(X, Y, 26, seed + 80)                # orilla ondulada, como difuminada con aerógrafo
    m = sstep(lo, np.minimum(lo + 0.3, 0.99), m0)
    a = sample(INK[1][..., None], PX, PY)[..., 0] * m
    ink = sample(INK[0], PX, PY) * a[..., None]
    if baja is not None:
        xl = np.interp(PY, [p[1] for p in BORDE_IZQ], [p[0] for p in BORDE_IZQ]); xr = np.interp(PY, [p[1] for p in BORDE_DER], [p[0] for p in BORDE_DER])
        xl = xl + 20; xr = xr - 20                                # el espejo va un poco adentro, lejos de la sombra de la manga
        fuera = np.where(PX < xl, xl - PX, np.where(PX > xr, PX - xr, 0)) / s          # mm más allá de lo visible
        PXm = np.where(PX < xl, 2 * xl - PX, np.where(PX > xr, 2 * xr - PX, PX))
        n = vnoise(X, Y, 55, seed + 81); ly = Y + L
        alcance = 85 + 70 * n
        env = (1 - sstep(0.3 * alcance, alcance, fuera)) * (1 - sstep(360 + 90 * n, 470 + 90 * n, ly)) * sstep(HEM + 4, HEM + 40, ly)
        grano = 0.62 + 0.76 * (0.5 * vnoise(X, Y, 9, seed + 82) + 0.3 * vnoise(X, Y, 3.6, seed + 83) + 0.2 * vnoise(X, Y, 1.5, seed + 84))   # el humo no es liso
        ext = sample(baja, PXm, PY) * ((1 - m) * env * grano)[..., None]
        ink = ink + ext; a = np.clip(a + (1 - m) * env * sstep(0.03, 0.2, ext.max(-1)), 0, 1)
    return ink, a

# ---------- 4. rótulos en puff print ----------
_ERF = np.array([math.erf(v / math.sqrt(2)) for v in np.linspace(-4, 4, 801)], f32) * 0.5 + 0.5      # tabla de la curva normal
def capa_puff(sil, alto):
    """Silueta → lo que hace falta para pintarla en puff: cobertura, distancia a la orilla en mm (+ adentro) y qué tan
    arropado por tinta está cada punto (0 en la orilla, 1 en medio de un trazo ancho; de ahí sale el lomo)."""
    ppm = 2.0 * PPM; mg = 5.0
    cov = rotulo.raster(sil, ppm, mg)
    # la tinta se infla hacia todos lados: redondea las puntas y cierra un poco los rincones (menos en un rótulo chico,
    # que lleva menos tinta). El arte que se manda a imprimir va con las esquinas vivas: esto lo hace la tinta sola.
    cov = sstep(0.24, 0.66, gblur(cov, float(np.clip(sil['ancho'] / 700, 0.12, 0.30)) * ppm))
    sg = 0.5                                                           # mm
    b = np.clip(gblur(cov, sg * ppm), 0.0, 1.0)
    d = sg * np.interp(b, _ERF, np.linspace(-4, 4, 801)).astype(f32)   # de "cuánta tinta hay alrededor" a distancia a la orilla
    lomo = sstep(0.5, 0.98, np.clip(gblur(cov, 1.7 * ppm), 0.0, 1.0))
    return dict(cov=gblur(cov, 0.5 * ppm / PPM), d=d, lomo=lomo, ppm=ppm, mg=mg, ancho=sil['ancho'], alto=sil['alto'], h=alto)
def puff(out, H, Wm, Pf, X, Y, C, xc, yc, seed):
    """Pinta un rótulo en puff print con su centro en (xc, yc) mm del patrón.
    El puff es una tinta que se infla al curarse: queda levantada (algo más de 1 mm en un trazo ancho, menos en uno
    delgado), con la orilla redonda y un lomo suave al centro; pareja de color, mate y lisa: tapa casi todo el tejido.
    Lo que la rodea recibe un poco de su sombra."""
    tx = (X - xc + C['ancho'] / 2 + C['mg']) * C['ppm']; ty = (yc + C['alto'] / 2 + C['mg'] - Y) * C['ppm']
    hh, ww = C['cov'].shape; ins = (tx >= 0) & (tx < ww - 1) & (ty >= 0) & (ty < hh - 1)
    if not ins.any(): return out, H, Wm, Pf
    ys, xs = np.where(ins); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    tx, ty, Xs, Ys = tx[y0:y1, x0:x1], ty[y0:y1, x0:x1], X[y0:y1, x0:x1], Y[y0:y1, x0:x1]; ins = ins[y0:y1, x0:x1]
    a = np.where(ins, sample(C['cov'][..., None], tx, ty)[..., 0], 0); d = np.where(ins, sample(C['d'][..., None], tx, ty)[..., 0], -9.0)
    panza = np.where(ins, sample(C['lomo'][..., None], tx, ty)[..., 0], 0)
    r = 1.1                                                            # mm: lo que tarda la orilla en subir
    t = np.clip(d / r, 0, 1); hombro = (1 - (1 - t) ** 2.4) ** (1 / 2.4)     # pared casi a plomo y hombro redondo
    perfil = 0.74 * hombro + 0.26 * panza                              # y de ahí sube despacio hasta el centro del trazo
    grano = vnoise(Xs, Ys, 0.45, seed) * 0.6 + vnoise(Xs, Ys, 1.4, seed + 1) * 0.4          # poro fino de la espuma
    lomo = 0.5 * vnoise(Xs, Ys, 7.0, seed + 2) + 0.5 * vnoise(Xs, Ys, 19.0, seed + 3)       # la tinta no sube idéntica en todo el rótulo
    col = PUFF[None, None, :] * ((0.90 + 0.10 * sstep(0.0, 1.6, d)) * (0.965 + 0.07 * grano) * (0.97 + 0.06 * lomo))[..., None]
    sub = out[y0:y1, x0:x1]
    sub = sub * (1 - 0.36 * np.exp(-(np.clip(-d, 0, None) / 1.1) ** 2) * (1 - a))[..., None]        # sombra de contacto alrededor
    out[y0:y1, x0:x1] = mix(sub, col, a)
    H[y0:y1, x0:x1] = H[y0:y1, x0:x1] * (1 - a) + a * C['h'] * (perfil * (0.94 + 0.06 * lomo) + 0.03 * (grano - 0.5))
    Wm[y0:y1, x0:x1] = Wm[y0:y1, x0:x1] * (1 - 0.82 * a); Pf[y0:y1, x0:x1] = np.maximum(Pf[y0:y1, x0:x1], a)
    return out, H, Wm, Pf

def capa_bordado(sil, nombre, color, estilo, **k):
    """Silueta → bordado. Los mapas finos (con cada hilo) se guardan aparte para el render; aquí se quedan los que caben
    en la textura general de la prenda: color medio del hilo, cuánto cubre y el relieve del trazo, sin el de cada hilo."""
    c = bordado.capa(sil, float(np.clip(4800.0 / (sil['ancho'] + 10.0), 12.0, 32.0)), estilo, color=color, **k)
    bordado.guardar(c, os.path.join(SIM, 'bordado_' + nombre))
    H0, W0 = c['alfa'].shape; k = 2.0 * PPM / c['ppm']; W1, H1 = max(8, int(round(W0 * k))), max(8, int(round(H0 * k)))
    red = lambda a: np.asarray(Image.fromarray(np.ascontiguousarray(a, f32), 'F').resize((W1, H1), Image.BOX))
    cov = red(c['alfa']); col = np.stack([red(c['color'][..., i] * c['alfa']) for i in range(3)], -1) / np.maximum(cov, 0.02)[..., None]
    tono = 1.0 + 0.09 * red(np.cos(2 * c['ang']))                       # el hilo acostado se ve más claro que el parado
    cabe = min(1.0, 1.25 / max(c['relieve'], 1e-6))                     # el mapa general de relieve llega a 1.3 mm: el bordado alto se guarda a escala
    r = dict(bordado=True, cov=cov, col=col * tono[..., None], h=red(c['lomo'] * c['alfa']) * cabe, halo=np.clip(gblur(cov, 1.1 * 2.0 * PPM), 0, 1),
             ppm=W1 * c['ppm'] / W0, mg=c['mg'], ancho=sil['ancho'], alto=sil['alto'], px=(W0, H0), ppm_fino=c['ppm'], estilo=c['estilo'],
             relieve=c['relieve'], area=c['area_mm2'], puntadas=c['puntadas'], direcciones=c['direcciones'], relleno=c['relleno'])
    return r
def bordar(out, H, Wm, Pf, X, Y, C, xc, yc, seed):
    """Pone un rótulo bordado con su centro en (xc, yc) mm del patrón, a la resolución de la textura general: el color
    del hilo, su relieve y la sombra y el aplastado del tejido alrededor. El hilo tapa el waffle por completo."""
    tx = (X - xc + C['ancho'] / 2 + C['mg']) * C['ppm'] - 0.5; ty = (yc + C['alto'] / 2 + C['mg'] - Y) * C['ppm'] - 0.5
    hh, ww = C['cov'].shape; ins = (tx >= 0) & (tx < ww - 1) & (ty >= 0) & (ty < hh - 1)
    if not ins.any(): return out, H, Wm, Pf
    ys, xs = np.where(ins); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    tx, ty = tx[y0:y1, x0:x1], ty[y0:y1, x0:x1]; ins = ins[y0:y1, x0:x1]
    a = np.where(ins, sample(C['cov'][..., None], tx, ty)[..., 0], 0); halo = np.where(ins, sample(C['halo'][..., None], tx, ty)[..., 0], 0) * (1 - a)
    col = sample(C['col'], tx, ty); h = np.where(ins, sample(C['h'][..., None], tx, ty)[..., 0], 0)
    sub = out[y0:y1, x0:x1] * (1 - 0.30 * np.clip(2.2 * halo, 0, 1))[..., None]                 # sombra de contacto alrededor
    out[y0:y1, x0:x1] = mix(sub, col, a)
    H[y0:y1, x0:x1] = H[y0:y1, x0:x1] * (1 - a) + h - 0.06 * np.clip(2.2 * halo, 0, 1)          # el bordado jala la tela de su orilla
    Wm[y0:y1, x0:x1] = Wm[y0:y1, x0:x1] * (1 - a) * (1 - 0.45 * np.clip(2.2 * halo, 0, 1))
    return out, H, Wm, Pf

# ---------- CUERPO ----------
def cuerpo(name, photo, INK, F, caida, seed, es_frente):
    rect, lx, ly = panel_grid(name)
    X = lx - HC; Y = ly - L
    fab = tela(lx, ly, seed, L)
    ink, a = capa_cuerpo(name, photo, INK, F, X, Y, seed, INKFL if es_frente else None)
    out = fab + ink * GAN
    if not es_frente:
        # el humo del frente da la vuelta por los costados: espalda(X) = frente(-X), y se deshace hacia el centro
        e = HC - np.abs(X)                                       # mm desde la costura del costado
        fi, fa = capa_cuerpo('Frente', front, INKF, FOTOS['frente'], -X, Y - 0.18 * e, 11, INKFL)
        n = vnoise(X, Y, 60, seed + 70)
        largo = 120 + 80 * n; alto = 440 - 1.7 * e + 60 * n
        env = (1 - sstep(largo - 90, largo, e)) * (1 - sstep(alto - 90, alto, ly))
        out = out + fi * (env * (1 - a))[..., None] * GAN * 0.92
    H = np.zeros(lx.shape, f32); Wm = np.ones(lx.shape, f32); Pf = np.zeros(lx.shape, f32)
    if ROTULOS:                                                  # rótulos en puff: pecho (frente) y nuca (espalda), sobre el centro
        C, yc = ROTULOS['pecho' if es_frente else 'nuca']
        out, H, Wm, Pf = (bordar if C.get('bordado') else puff)(out, H, Wm, Pf, X, Y, C, 0.0, yc, seed + 90)
    elif not es_frente: out = texto_espalda(out, X, Y)
    # --- costuras a la vista (hombro y sisa): orilla cruda de 6 mm hacia el cuerpo, con hilo lila ---
    for pts, sd in (([(NW, 0), (SX, -SD)], 20), ([(-NW, 0), (-SX, -SD)], 21), ([(SX, -SD), (HC, -SD - AH)], 22), ([(-SX, -SD), (-HC, -SD - AH)], 23)):
        d, arc = dist_poly(X, Y, pts)
        fle = vnoise(X, Y, 1.3, seed + sd) * 1.6 + vnoise(X, Y, 4.0, seed + sd + 9) * 1.2      # orilla deshilachada
        solapa = 1 - sstep(5.0 + fle - 0.6, 5.0 + fle + 0.6, d)
        cruda = GASTE[None, None, :] * (0.55 + 0.5 * vnoise(X * 4, Y, 0.9, seed + sd + 3))[..., None]
        out = mix(out, mix(out, cruda, 0.55), solapa)
        out = out * (1 - 0.40 * np.exp(-((d - 6.4 - fle) / 1.3) ** 2) * (d > 5 + fle))[..., None]   # sombra bajo la solapa
        H += 0.55 * solapa - 0.25 * np.exp(-(d / 0.9) ** 2)
        out, H = pespunte(out, H, d - 2.6, arc, HILO, fuerza=0.8)
        out = gastar(out, d, 12, 0.35, X, Y, seed + sd + 5)
    # costados: costura normal (hacia adentro), solo sombra y desgaste
    dl = np.minimum(HC - X, HC + X)
    out = out * (1 - 0.30 * np.exp(-(dl / 1.4) ** 2))[..., None]
    out = gastar(out, dl, 9, 0.30, X, Y, seed + 30)
    H -= 0.3 * np.exp(-(dl / 1.2) ** 2)
    out, H = dobladillo(out, H, lx, ly, HEM, seed)                # dobladillo del bajo
    # --- costura del cuello (el canalé es otra pieza): sombra, pespunte lila y desgaste del lado del cuerpo ---
    curve = curva_cuello(caida)
    sel = (np.abs(X) < NW + RIB + 26) & (Y > -(caida + RIB + 26))
    ys, xs = np.where(sel); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    Xs, Ys = X[y0:y1, x0:x1], Y[y0:y1, x0:x1]
    d, arc = dist_poly(Xs, Ys, curve)
    sub = out[y0:y1, x0:x1]; Hs = H[y0:y1, x0:x1]
    sub = sub * (1 - 0.45 * np.exp(-((d - RIB - 0.7) / 1.0) ** 2))[..., None]     # sombra de la costura del cuello
    Hs = Hs + 0.30 * (1 - sstep(5.6, 6.6, d - RIB))                               # el margen de costura queda planchado hacia el cuerpo
    sub, Hs = pespunte(sub, Hs, d - RIB - 4.2, arc, HILO, fuerza=0.75)
    sub = gastar(sub, d - RIB, 9, 0.30, Xs, Ys, seed + 9)
    out[y0:y1, x0:x1] = sub
    H[y0:y1, x0:x1] = Hs - 0.35 * np.exp(-((d - RIB) / 0.9) ** 2)
    # --- etiqueta tejida en el bajo (solo frente) ---
    if es_frente and FONT:
        ex0, ey0, ew, eh = 52.0, 8.5, 36.0, 13.0                               # mm desde el costado izquierdo y desde el bajo
        ppm = 14.0; W_, H_ = int(ew * ppm), int(eh * ppm)
        im = Image.new('L', (W_, H_), 0); f = ImageFont.truetype(FONT, int(8.6 * ppm)); dr = ImageDraw.Draw(im)
        bb = dr.textbbox((0, 0), 'Reliq', font=f)
        dr.text(((W_ - (bb[2] - bb[0])) / 2 - bb[0], (H_ - (bb[3] - bb[1])) / 2 - bb[1]), 'Reliq', font=f, fill=255)
        al = np.asarray(im.filter(ImageFilter.GaussianBlur(0.9))).astype(f32) / 255
        tx = (lx - ex0) * ppm; ty = (ey0 + eh - ly) * ppm
        ins = (tx >= 0) & (tx < W_ - 1) & (ty >= 0) & (ty < H_ - 1)
        ta = np.where(ins, sample(al[..., None], tx, ty)[..., 0], 0)
        box = sstep(-0.3, 0.3, np.minimum(np.minimum(lx - ex0, ex0 + ew - lx), np.minimum(ly - ey0, ey0 + eh - ly)))
        tejido = 0.90 + 0.10 * np.cos(ly / 0.55 * 2 * np.pi)                     # trama fina de la etiqueta
        lab = LILA[None, None, :] * 1.25 * tejido[..., None]
        lab = mix(lab, np.broadcast_to(VINO * 0.85, lab.shape), ta)
        out = out * (1 - 0.35 * (1 - box) * sstep(-2.2, -0.2, np.minimum(np.minimum(lx - ex0, ex0 + ew - lx), np.minimum(ly - ey0, ey0 + eh - ly))))[..., None]
        out = mix(out, lab, box); H = np.where(box > 0.5, ALTO_HEM + 0.35, H); Wm = Wm * (1 - box)      # la etiqueta va cosida encima del dobladillo
        en = (ly > ey0 - 2) & (ly < ey0 + eh + 2)                                # solo a lo alto de la etiqueta
        ys, xs = np.where(en); r0, r1 = ys.min(), ys.max() + 1
        for xx in (ex0 + 1.4, ex0 + ew - 1.4):                                  # costura en los dos extremos
            arc = np.clip(ly[r0:r1] - ey0, 0.4, eh - 0.4) - 0.4                  # las puntadas no se salen de la etiqueta
            dd = np.hypot(lx[r0:r1] - xx, ly[r0:r1] - np.clip(ly[r0:r1], ey0 + 0.4, ey0 + eh - 0.4))
            out[r0:r1], H[r0:r1] = pespunte(out[r0:r1], H[r0:r1], dd, arc, BASE * 0.7, largo=1.6, hueco=0.8, ancho=0.35, fuerza=0.8, alto=0.1)
    put(rect, out, H, Wm, Pf)

def curva_cuello(caida):
    """Borde libre del cuello (el del canalé), de un hombro al otro, en mm del patrón."""
    k = 0.5523; tt = np.linspace(0, 1, 60)[:, None]
    def bez(p0, c1, c2, p1): return ((1 - tt) ** 3 * p0 + 3 * (1 - tt) ** 2 * tt * c1 + 3 * (1 - tt) * tt ** 2 * c2 + tt ** 3 * p1)
    A = bez(np.array([NW, 0.]), np.array([NW, -caida * k]), np.array([NW * k, -caida]), np.array([0, -caida]))
    return np.vstack([[NW, 12.0], A, A[::-1][1:] * [-1, 1], [-NW, 12.0]]).astype(f32)

# ---------- CUELLO Y PUÑOS DE CANALÉ (piezas aparte) ----------
def cuello(name, caida, seed):
    rect, lx, ly = panel_grid(name)
    X = lx - ISL[name]['size_mm'][0] / 2; Y = ly - (caida + RIB)
    d, arc = dist_poly(X, Y, curva_cuello(caida))                             # d = mm desde el borde libre
    rib, hr = canale(X, Y, arc, LILA, seed + 7)
    rib = rib * (0.82 + 0.18 * sstep(0, 3.0, d))[..., None] * (1 - 0.22 * sstep(RIB - 7, RIB, d))[..., None]
    rib = gastar(rib, d, 2.2, 0.55, X, Y, seed + 8)                           # orilla del cuello gastada
    put(rect, rib, hr + 0.45 - 0.30 * sstep(RIB - 2.0, RIB, d) + 0.25 * np.exp(-(d / 1.6) ** 2), np.zeros(lx.shape, f32))
def puno(name, seed):
    rect, lx, ly = panel_grid(name)
    rib, hr = canale(lx, ly, lx, BASE * 1.22, seed + 5)
    rib = rib * (0.84 + 0.16 * sstep(0, 4, ly))[..., None] * (1 - 0.25 * sstep(CUFF - 6, CUFF, ly))[..., None]
    rib = gastar(rib, ly, 2.5, 0.6, lx, ly, seed + 33)                        # orilla del puño gastada
    put(rect, rib, hr + 0.40 - 0.30 * sstep(CUFF - 2.0, CUFF, ly) + 0.25 * np.exp(-(ly / 1.6) ** 2), np.zeros(lx.shape, f32))

def texto_espalda(out, X, Y):
    """'Reliq' pequeño bajo el cuello de la espalda, con la fuente y como tinta plana. Solo se usa si las fotos no traen
    un rótulo que calcar ('rotulo' en fotos_reliq.py); si lo traen, la nuca lleva ese mismo rótulo, en puff."""
    if not FONT: return out
    ppm = 8.0; W_, H_ = int(120 * ppm), int(40 * ppm)
    im = Image.new('L', (W_, H_), 0); f = ImageFont.truetype(FONT, int(21 * ppm))
    d = ImageDraw.Draw(im); bb = d.textbbox((0, 0), 'Reliq', font=f)
    d.text(((W_ - (bb[2] - bb[0])) / 2 - bb[0], (H_ - (bb[3] - bb[1])) / 2 - bb[1]), 'Reliq', font=f, fill=255)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.2))).astype(f32) / 255
    cy = -(BD + RIB + 24)
    tx = (X + 60) * ppm; ty = (cy + 20 - Y) * ppm
    inside = (tx >= 0) & (tx < W_ - 1) & (ty >= 0) & (ty < H_ - 1)
    al = np.where(inside, sample(a[..., None], tx, ty)[..., 0], 0)
    al = al * (0.55 + 0.45 * vnoise(X, Y, 1.1, 91)) * 0.95
    return mix(out, np.broadcast_to(VINO, out.shape), al)

# ---------- MANGAS ----------
def media_manga(photo, INK, G, d, t):
    """Mitad de manga: d = mm desde la línea alta, t = mm desde la copa. Devuelve la tinta que le toca."""
    s = (G['y1'] - G['y0']) / LT
    PY = G['y0'] + t * s
    xo = np.interp(PY, [p[1] for p in G['ext']], [p[0] for p in G['ext']])
    xi = np.interp(PY, [p[1] for p in G['int']], [p[0] for p in G['int']])
    hw = medio_ancho(t)
    dr = np.sign(xi - xo)
    est = np.clip(hw * s / (np.abs(xi - xo) + 1e-6), 1.0, G.get('estira', 1.25))
    PX = (xo + xi) / 2 + dr * (d - hw / 2) * s / est
    w = photo.shape[1]
    n = vnoise(d, t, 30, 77)
    m = sstep(6, 40 + 50 * n, (PX - xo) * dr) * sstep(16, 50 + 50 * n, (xi - PX) * dr) * sstep(2, 30, PX) * sstep(2, 30, w - 1 - PX)
    if SIN_PUNO: m = m * sstep(-10, 30, t * s) * (1 - sstep(LT - 16 + 12 * vnoise(d, t, 14, 78), LT + 1, t))   # se deshace antes del dobladillo
    else: m = m * sstep(-10, 30, t * s) * (1 - sstep(LT * s - 6, LT * s + 6, t * s))
    a = sample(INK[1][..., None], PX, PY)[..., 0] * m
    return sample(INK[0], PX, PY) * a[..., None], a
def manga(name, frente, espalda, frente_en_x_negativo, seed):
    rect, lx, ly = panel_grid(name)
    X = lx - TW / 2; t = LM - ly; lyc = ly + CUFF           # lyc = mm desde la orilla del puño
    fab = tela(lx, lyc, seed, SL)
    d = np.abs(X)
    Fh, Fa = media_manga(*frente, d, t); Bh, Ba = media_manga(*espalda, d, t)
    Fl, _ = media_manga(frente[0], (INKFL, np.ones(INKFL.shape[:2], f32)), frente[2], d, t)
    sgn = -1.0 if frente_en_x_negativo else 1.0
    wf = sstep(-22, 22, X * sgn)
    hw = medio_ancho(t)
    orilla = 1 - sstep(hw - 14, hw - 1, d)
    ink = Bh * (1 - wf)[..., None] + Fh * wf[..., None]; a = Ba * (1 - wf) + Fa * wf
    # el humo del puño (mitad de frente) sigue en la mitad de espalda: en espejo en las dos uniones y se deshace al centro
    lejos = np.minimum(d, hw - d) / (hw / 2)
    tope = 120 + 60 * vnoise(lx, ly, 50, seed + 60)
    wb = (1 - wf) * (1 - sstep(0.35 + 0.3 * vnoise(lx, ly, 40, seed + 61), 0.95, lejos)) * (1 - sstep(CUFF + tope - 70, CUFF + tope, lyc)) * (1 - Ba)
    if SIN_PUNO: wb = wb * sstep(HEM_M + 4, HEM_M + 30, ly)       # el humo tampoco pisa el dobladillo
    grano = 0.62 + 0.76 * (0.5 * vnoise(lx, ly, 9, seed + 62) + 0.3 * vnoise(lx, ly, 3.6, seed + 63) + 0.2 * vnoise(lx, ly, 1.5, seed + 64))
    ink = ink + Fl * (wb * grano)[..., None] * 0.9; a = np.clip(a + Fa * wb, 0, 1)
    out = fab + ink * orilla[..., None] * GAN
    H = np.zeros(lx.shape, f32); Wm = np.ones(lx.shape, f32)
    # costura de la sisa (la solapa cruda queda del lado del cuerpo; aquí solo la sombra y el desgaste)
    out = out * (1 - 0.40 * np.exp(-(t / 1.5) ** 2))[..., None]; H -= 0.3 * np.exp(-(t / 1.2) ** 2)
    out = gastar(out, t, 10, 0.30, lx, ly, seed + 31)
    # costura de abajo del brazo
    ds = hw - d
    out = out * (1 - 0.28 * np.exp(-(ds / 1.4) ** 2))[..., None]; out = gastar(out, ds, 8, 0.25, lx, ly, seed + 32)
    if SIN_PUNO:
        # sin puño: la manga termina en su propio dobladillo, como el bajo
        out, H = dobladillo(out, H, lx, ly, HEM_M, seed)
    else:
        # costura con el puño (el puño es otra pieza): la manga llega fruncida, con sombra y pespunte lila
        frunce = (0.5 - 0.5 * np.cos(lx / 5.5 * 2 * np.pi)) * np.exp(-ly / 9.0)
        out = out * (1 - 0.22 * frunce)[..., None]; H -= 0.25 * frunce
        out = out * (1 - 0.45 * np.exp(-((ly - 0.7) / 1.1) ** 2))[..., None]
        H += 0.30 * (1 - sstep(5.6, 6.6, ly)) - 0.35 * np.exp(-(ly / 0.9) ** 2)
        out, H = pespunte(out, H, ly - 4.0, lx, HILO, fuerza=0.7)
        out = gastar(out, ly, 8, 0.25, lx, ly, seed + 34)
    put(rect, out, H, Wm)

print('estampado por capas, textura de', N, 'px')
Ff, Fb = FOTOS['frente'], FOTOS['espalda']
ROTULOS = None
if 'rotulo' not in Ff and os.path.exists(SIM + '/rotulos.json'):
    os.remove(SIM + '/rotulos.json')                     # el de una corrida anterior: Blender le pondría un bordado que ya no va
if 'rotulo' in Ff:
    # El rótulo del concepto se calca una vez (limpio) y se usa dos veces: grande en el pecho y chico en la nuca.
    Rt = Ff['rotulo']; lmin = Rt.get('linea_min', 1.0); crece = Ff['s0'] / Ff['s']    # el rótulo crece con la talla, igual que el dibujo
    sp = rotulo.silueta(front, Rt['caja'], 1 / Ff['s'], lmin)
    yp = Ff['ancla'][1] - (sp['centro_foto'][1] - Ff['ancla'][0]) / Ff['s']        # a la altura que tiene en la foto
    sn = rotulo.a_ancho(front, Rt['caja'], Rt['ancho_nuca'] * crece, lmin)
    yn = -(BD + RIB) - Rt['bajo_cuello_nuca'] * crece - sn['alto'] / 2
    TEC = Rt.get('tecnica', 'bordado')                                             # 'bordado' o 'puff'
    if TEC == 'bordado':
        hilo = tuple(Rt.get('hilo', bordado.COLOR)); EST = Rt.get('estilo', 'realce')  # 'realce' (con relieve) o 'plano'
        # en la nuca los trazos miden de 1 a 3 mm: no admiten espuma (pide 3 mm o más). Va en satén (el hilo atraviesa
        # el trazo) apenas realzado con capas de base, menos de 1 mm
        kn = dict(tope=0.7, cruza=True) if EST == 'realce' else {}
        ROTULOS = dict(pecho=(capa_bordado(sp, 'pecho', hilo, EST), yp), nuca=(capa_bordado(sn, 'nuca', hilo, EST, **kn), yn))
    else:
        ROTULOS = dict(pecho=(capa_puff(sp, ALTO_PUFF), yp), nuca=(capa_puff(sn, 0.6 * ALTO_PUFF), yn))
    datos = dict(tecnica=TEC, **({'estilo': EST} if TEC == 'bordado' else {}))
    for n, pz, s_, yc, caida in (('pecho', 'Frente', sp, yp, FD), ('nuca', 'Espalda', sn, yn, BD)):
        C = ROTULOS[n][0]; bajo = -(caida + RIB) - (yc + s_['alto'] / 2)
        print('  rótulo %s, %s: %.1f x %.1f cm, centrado; su orilla de arriba queda %.1f cm bajo la costura del cuello'
              % ('del pecho' if n == 'pecho' else 'de la nuca', ('bordado con relieve' if EST == 'realce' else 'bordado') if TEC == 'bordado' else 'en puff',
                 s_['ancho'] / 10, s_['alto'] / 10, bajo / 10))
        # dónde quedó, en mm de su pieza (x desde la orilla izquierda, y desde el bajo): lo usa estudio.py para los acercamientos
        r = dict(pieza=pz, x=HC, y=L + yc, ancho=round(float(s_['ancho']), 1), alto=round(float(s_['alto']), 1), bajo_cuello=round(float(bajo), 1))
        if TEC == 'bordado':
            # el rectángulo de la textura (u0, v0, u1, v1) que ocupan los mapas finos del bordado
            isl = ISL[pz]; e = isl['scale']; W0, H0 = C['px']; x0 = HC - s_['ancho'] / 2 - C['mg']; y1 = L + yc + s_['alto'] / 2 + C['mg']
            r.update(mapas='bordado_' + n, uv=[isl['offset'][0] + x0 * e, isl['offset'][1] + (y1 - H0 / C['ppm_fino']) * e,
                                               isl['offset'][0] + (x0 + W0 / C['ppm_fino']) * e, isl['offset'][1] + y1 * e],
                     estilo=C['estilo'], relieve=round(C['relieve'], 2), tope_mapa=bordado.TOPE_MAPA, fibra_mapa=bordado.FIBRA_MAPA,
                     area_cm2=round(C['area'] / 100, 1), puntadas=C['puntadas'], direcciones=[round(x) for x in C['direcciones']], relleno=round(C['relleno'], 2))
            print('    %.0f cm2 de hilo, relieve hasta %.1f mm, unas %d a %d puntadas (regla gruesa: la cuenta buena la da el ponchado)'
                  % (C['area'] / 100, C['relieve'], *C['puntadas']))
        datos[n] = r
    json.dump(datos, open(SIM + '/rotulos.json', 'w'), indent=1)
    front = sin_rotulo(front, Ff)
INKF = tinta(front, Ff, 'frente', 60); INKB = tinta(back, Fb, 'espalda', 40)
_g = np.clip(gblur((INKF[0] * INKF[1][..., None]).mean(-1), 11.0), 0, None)
INKFL = (0.36 * (1 - np.exp(-_g / 0.36)))[..., None] * np.array([1.0, 0.98, 0.93], f32)   # solo humo: sin color ni formas reconocibles
if LISO:                                                         # sin estampado: toda la tinta (dibujo y humo) en cero
    INKF = (INKF[0] * 0, INKF[1] * 0); INKB = (INKB[0] * 0, INKB[1] * 0); INKFL = INKFL * 0
    print('  sin estampado (--liso): solo tela, rótulos, canalé, costuras y etiqueta')
cuerpo('Frente', front, INKF, Ff, FD, 11, True)
cuerpo('Espalda', back, INKB, Fb, BD, 12, False)
manga('Manga L', (front, INKF, Ff['manga_der']), (back, INKB, Fb['manga_izq']), True, 13)
manga('Manga R', (front, INKF, Ff['manga_izq']), (back, INKB, Fb['manga_izq']), False, 14)
cuello('Cuello frente', FD, 15); cuello('Cuello espalda', BD, 16)
if not SIN_PUNO: puno('Puno L', 17); puno('Puno R', 18)
Image.fromarray((np.clip(atlas, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT)
mat = np.stack([np.clip(0.5 + hmap / 2.6, 0, 1), wmask, pmask], -1)
Image.fromarray((mat * 255 + 0.5).astype(np.uint8)).save(OUTM)
print('textura', OUT, '| material', OUTM, '| mm por unidad de textura %.1f' % MMUV)
