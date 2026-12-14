"""Estampado por capas: arma la textura de la prenda por capas, como un diseño y no como una foto pegada.

  1. Tela nueva y limpia: negro lavado con desgaste en costuras y orillas (sin las arrugas de la foto).
  2. Tinta: de cada foto se separa lo estampado (la diferencia con el tono de la tela en esa zona) y se pasa a la tela nueva.
  3. Humo: el humo del frente sigue hacia los costados, da la vuelta a la espalda y rodea las mangas.
  4. Confección: costuras a la vista con hilo lila, dobladillo (una banda con relieve) y etiqueta tejida. El cuello y los puños de canalé
     son piezas aparte (cosidas en la simulación) y aquí reciben su propio tejido. Si la prenda no trae puños (CUFF = 0 en
     pattern.json), cada manga es una sola pieza y termina en su propio dobladillo, igual que el bajo.
Además escribe un "mapa de material" que el visor usa para el relieve (canalé, costuras, pespuntes).

Uso: python3 estampado.py <carpeta_sim> <foto_frente> <foto_espalda> <textura.png> <material.png> [tam=4096] [fuente.ttf]
"""
import sys, json, math, os, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fotos_reliq import fotos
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
def panel_grid(name):
    i = ISL[name]; s = i['scale']; ox, oy = i['offset']; w, h = i['size_mm']
    x0 = int(math.floor(ox * N)); x1 = int(math.ceil((ox + w * s) * N)); y1 = N - int(math.floor(oy * N)); y0 = N - int(math.ceil((oy + h * s) * N))
    pad = 10; x0 = max(0, x0 - pad); x1 = min(N, x1 + pad); y0 = max(0, y0 - pad); y1 = min(N, y1 + pad)
    px, py = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
    lx = (px / N - ox) / s; ly = ((N - py) / N - oy) / s
    return (x0, y0, x1, y1), lx.astype(f32), ly.astype(f32)
def put(rect, img, H, Wm):
    x0, y0, x1, y1 = rect; atlas[y0:y1, x0:x1] = np.clip(img, 0, 1); hmap[y0:y1, x0:x1] = H; wmask[y0:y1, x0:x1] = Wm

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
    s = F['s']; PX = F['cx'] + X * s; PY = F['ancla'][0] + (F['ancla'][1] - Y) * s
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
    H = np.zeros(lx.shape, f32); Wm = np.ones(lx.shape, f32)
    if not es_frente: out = texto_espalda(out, X, Y)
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
        for xx in (ex0 + 1.4, ex0 + ew - 1.4):                                  # costura en los dos extremos
            out, H = pespunte(out, H, lx - xx, ly, BASE * 0.7, largo=1.6, hueco=0.8, ancho=0.35, fuerza=0.8 * 1.0, alto=0.1)
    put(rect, out, H, Wm)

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
    """'Reliq' pequeño bajo el cuello de la espalda (en la foto venía mal escrito)."""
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
INKF = tinta(front, Ff, 'frente', 60); INKB = tinta(back, Fb, 'espalda', 40)
_g = np.clip(gblur((INKF[0] * INKF[1][..., None]).mean(-1), 11.0), 0, None)
INKFL = (0.36 * (1 - np.exp(-_g / 0.36)))[..., None] * np.array([1.0, 0.98, 0.93], f32)   # solo humo: sin color ni formas reconocibles
cuerpo('Frente', front, INKF, Ff, FD, 11, True)
cuerpo('Espalda', back, INKB, Fb, BD, 12, False)
manga('Manga L', (front, INKF, Ff['manga_der']), (back, INKB, Fb['manga_izq']), True, 13)
manga('Manga R', (front, INKF, Ff['manga_izq']), (back, INKB, Fb['manga_izq']), False, 14)
cuello('Cuello frente', FD, 15); cuello('Cuello espalda', BD, 16)
if not SIN_PUNO: puno('Puno L', 17); puno('Puno R', 18)
Image.fromarray((np.clip(atlas, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT)
mat = np.stack([np.clip(0.5 + hmap / 2.6, 0, 1), wmask, np.zeros_like(wmask)], -1)
Image.fromarray((mat * 255 + 0.5).astype(np.uint8)).save(OUTM)
print('textura', OUT, '| material', OUTM, '| mm por unidad de textura %.1f' % MMUV)
