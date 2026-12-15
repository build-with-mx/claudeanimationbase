"""Bordado: de la silueta limpia de un rótulo (rotulo.py) a los mapas con los que se dibuja bordado a máquina.

Un bordado no es una tinta: son hilos tendidos uno junto a otro. Aquí se calculan dos estilos.

  'realce' (el normal): bordado con relieve, abultado y redondo como un cojín. Es el aspecto del bordado sobre relleno
    (en taller: bordado 3D con foam, o satén acolchado) con la puntada larga siguiendo cada trazo:
      · el lomo: cada trazo se levanta en medio punto, más cuanto más ancho es, hasta ALTO_REALCE mm;
      · las fibras: hilos largos que corren a lo largo del trazo, un poco sesgados, y convergen en las puntas;
        cada uno con su alto y su tono, de modo que el brillo dibuja el sentido del hilo;
      · la orilla: dentada, porque cada hilo entra a la tela en un punto distinto.
  'plano': bordado corriente, sin relleno debajo. La puntada va atravesada al trazo; un trazo ancho no admite puntadas
    de lado a lado (un hilo de más de ~7 mm se engancha), así que va en relleno tipo tatami, con sus rayitas, y los
    hilos se agrupan en unas pocas direcciones con una costura entre grupo y grupo.

capa(sil, ppm, estilo) devuelve los mapas a `ppm` pixeles por milímetro, con `mg` mm de margen alrededor del rótulo:
  color (RGB 0..1), alfa (cuánto cubre el hilo), lomo (mm de relieve del trazo, sin el detalle de los hilos), fibra
  (mm que sube o baja cada hilo sobre ese lomo), ang (ángulo del hilo en radianes, 0 = acostado, medido con la y hacia
  abajo) y el recuento que sirve para pedir cotización: área bordada y puntadas aproximadas.
guardar() los escribe como imágenes para el render (estudio.py).

Las medidas del hilo son las de un bordado comercial corriente (hilo del número 40, hilos a ~0.4 mm uno de otro,
puntada de relleno de 4 mm, satén hasta 7 mm). Son valores de dibujo: los definitivos los pone quien poncha el diseño.
"""
import math, numpy as np
from PIL import Image
import rotulo
from rotulo import gblur, dilata, erosiona
f32 = np.float32

HILO = 0.40          # mm entre un hilo y el de junto
SATEN_MAX = 7.0      # mm: lo más largo que puede ser una puntada de satén; un trazo más ancho va en relleno
PUNTADA = 4.0        # mm: largo de puntada del relleno
ALTO = 0.60          # mm que se levanta un trazo ancho sobre la tela (uno angosto, menos)
COLOR = (130, 46, 68)                # hilo vino
ALTO_REALCE = 2.2    # mm: lo más que se levanta el bordado con relieve (un foam de 2 a 3 mm ya cosido)
SESGO = 16.0         # grados que se aparta el hilo del sentido del trazo en el bordado con relieve
TOPE_MAPA = 3.0      # mm: el mapa de relieve guarda de 0 a TOPE_MAPA; FIBRA_MAPA: el de fibras, de -FIBRA_MAPA a +FIBRA_MAPA
FIBRA_MAPA = 0.3

def sstep(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-9), 0, 1); return t * t * (3 - 2 * t)
def _azar(n, k=0):
    """Número al azar entre 0 y 1 para cada entero de n (siempre el mismo para el mismo entero)."""
    x = (n.astype(np.int64) * 73856093 + k * 19349663 + 83492791) & 0x7fffffff
    x = (x * 1103515245 + 12345) & 0x7fffffff; x ^= x >> 13; x = (x * 1664525 + 1013904223) & 0x7fffffff; x ^= x >> 11
    return (x & 0xffffff).astype(f32) / f32(0x1000000)
def _amplia(a, W, H):
    return np.asarray(Image.fromarray(np.ascontiguousarray(a, f32), 'F').resize((W, H), Image.BILINEAR))
def _reduce(a, W, H):
    return np.asarray(Image.fromarray(np.ascontiguousarray(a, f32), 'F').resize((W, H), Image.BOX))

def distancia(sil, ppm, mg):
    """Distancia exacta de cada punto a la orilla del rótulo, en mm (positiva adentro), en una malla de ppm px/mm."""
    W = int(math.ceil((sil['ancho'] + 2 * mg) * ppm)); H = int(math.ceil((sil['alto'] + 2 * mg) * ppm))
    A = []; B = []
    for c, _ in sil['lazos']:
        c = rotulo._simplifica(c, 0.02) + mg; A.append(c); B.append(np.roll(c, -1, 0))
    A = np.vstack(A).astype(f32); AB = np.vstack(B).astype(f32) - A; l2 = (AB * AB).sum(1) + 1e-12
    yy, xx = np.mgrid[0:H, 0:W]; P = np.stack([(xx.ravel() + 0.5) / ppm, (yy.ravel() + 0.5) / ppm], 1).astype(f32)
    d = np.empty(len(P), f32); paso = max(1000, int(6e6 // len(A)))
    for i in range(0, len(P), paso):
        ap = P[i:i + paso, None, :] - A[None]; t = np.clip((ap * AB[None]).sum(-1) / l2[None], 0, 1)
        q = ap - t[..., None] * AB[None]; d[i:i + paso] = np.sqrt((q * q).sum(-1).min(1))
    dentro = rotulo.raster(sil, ppm, mg, ss=2)[:H, :W] > 0.5
    return np.where(dentro, d.reshape(H, W), -d.reshape(H, W))

def ancho_de_trazo(m, ppm, tope=14.0, paso=0.5):
    """Ancho del trazo en cada punto, mm: el diámetro del círculo más grande que cabe en la letra y lo tapa."""
    w = np.zeros(m.shape, f32); r = paso / 2
    while r <= tope / 2:
        a = dilata(erosiona(m, r * ppm), r * ppm) & m
        if not a.any(): break
        w[a] = 2 * r; r += paso / 2
    return np.where(m, np.maximum(w, paso / 2), 0).astype(f32)

def direcciones(cov, w, ppm, escala, grupos=True):
    """Ángulo del hilo en cada punto (radianes; con la y hacia abajo), ya agrupado en unas pocas direcciones.
    El hilo atraviesa el trazo. Qué es "atravesar" se mide a dos tamaños (el del trazo ancho y el del trazo fino) y en
    cada punto se usa el que corresponde a su ancho. Después las direcciones se agrupan: cada grupo es un "objeto" del
    ponchado, con todos sus hilos paralelos, y entre un grupo y otro queda una costura.
    Devuelve los ángulos de los grupos y, para cada uno, cuánto le toca cada punto (gana el mayor)."""
    def tensor(sg, sj):
        b = gblur(cov, sg * ppm); gy, gx = np.gradient(b)
        return gblur(gx * gx, sj * ppm), gblur(gx * gy, sj * ppm), gblur(gy * gy, sj * ppm)
    f = tensor(0.0030 * escala, 0.008 * escala); g = tensor(0.013 * escala, 0.027 * escala)
    nf = f[0] + f[2] + 1e-12; ng = g[0] + g[2] + 1e-12
    a = sstep(0.013 * escala, 0.030 * escala, w)                       # 0 = trazo fino, 1 = trazo ancho
    J = [f[i] / nf * (1 - a) + g[i] / ng * a for i in range(3)]
    if not grupos:                                                     # campo continuo: coseno y seno del doble del ángulo, suavizados
        n = np.sqrt((J[0] - J[2]) ** 2 + 4 * J[1] ** 2) + 1e-9; sg = 0.006 * escala * ppm
        return gblur((J[0] - J[2]) / n, sg), gblur(2 * J[1] / n, sg)
    ang = 0.5 * np.arctan2(2 * J[1], J[0] - J[2])                      # hacia donde más cambia la silueta: a través del trazo
    m = cov > 0.5
    h, _ = np.histogram(np.degrees(ang[m]) % 180, bins=180, range=(0, 180)); h = h.astype(f32)
    k = np.exp(-0.5 * (np.minimum(np.arange(180), 180 - np.arange(180)) / 5.0) ** 2)
    hs = np.real(np.fft.ifft(np.fft.fft(h) * np.fft.fft(k)))
    picos = [i for i in np.argsort(-hs) if hs[i] >= hs[(i - 1) % 180] and hs[i] >= hs[(i + 1) % 180] and hs[i] > 0.03 * hs.max()]
    centros = []
    for i in picos:
        if all(min(abs(i - c), 180 - abs(i - c)) >= 24 for c in centros): centros.append(int(i))
        if len(centros) == 7: break
    centros = np.radians(np.array(centros, f32) + 0.5)
    # cada punto, a la dirección más parecida; el voto se suaviza para que las costuras entre grupos queden limpias
    c2, s2 = np.cos(2 * ang), np.sin(2 * ang)
    return centros, [gblur(c2 * math.cos(2 * c) + s2 * math.sin(2 * c), 0.005 * escala * ppm) for c in centros]

def puntadas(area_mm2, relieve, saten=False):
    """Puntadas aproximadas, como rango, para pedir cotización. Un bordado comercial lleva del orden de 150 a 220
    puntadas por cm2 de relleno con su base; con relieve (espuma bajo satén al doble de densidad, o capas de base) se
    sube a 180 a 300, y la letra chica en satén, más apretada, a 200 a 400. Es una regla gruesa: la cuenta buena sale
    del ponchado."""
    a, b = (200, 400) if saten else (180, 300) if relieve else (150, 220); cm2 = area_mm2 / 100.0
    r = lambda x: int(max(500, round(x / 500.0) * 500))
    return [r(a * cm2), r(b * cm2)]

def capa_plana(sil, ppm, mg=5.0, color=COLOR, semilla=7):
    """Los mapas del bordado plano de una silueta (ver arriba)."""
    escala = sil['ancho']
    W = int(math.ceil((sil['ancho'] + 2 * mg) * ppm)); H = int(math.ceil((sil['alto'] + 2 * mg) * ppm))
    pb = min(ppm, max(4.0, 1300.0 / (sil['ancho'] + 2 * mg)))          # los campos suaves se calculan en una malla más gruesa
    Wb = int(math.ceil((sil['ancho'] + 2 * mg) * pb)); Hb = int(math.ceil((sil['alto'] + 2 * mg) * pb))
    db = distancia(sil, pb, mg); mb = db > 0
    wb = ancho_de_trazo(mb, pb, tope=min(16.0, 0.08 * escala + 2.0))
    centros, votos = direcciones(rotulo.raster(sil, pb, mg, ss=2)[:Hb, :Wb], wb, pb, escala)
    # a la malla fina
    d = _amplia(db, W, H); sw = max(0.6, 0.002 * escala * pb)                       # el ancho del trazo, sin escalones
    w = _amplia(gblur(wb, sw) / np.maximum(gblur(mb.astype(f32), sw), 0.05), W, H)
    mejor = np.full((H, W), -9.0, f32); grupo = np.zeros((H, W), np.int32)
    for i, v in enumerate(votos):
        v = _amplia(v, W, H); gana = v > mejor; mejor[gana] = v[gana]; grupo[gana] = i
    del mejor, votos
    yy, xx = np.mgrid[0:H, 0:W]; X = ((xx + 0.5) / ppm).astype(f32); Y = ((yy + 0.5) / ppm).astype(f32); del xx, yy
    ang = centros[grupo]; ca, sa = np.cos(ang), np.sin(ang)
    fase = _azar(np.arange(len(centros)), semilla)[grupo]
    s = (-X * sa + Y * ca) / HILO + fase                               # en qué hilo se está (cada entero, un hilo)
    u = X * ca + Y * sa; del X, Y                                      # y a qué altura de ese hilo, mm
    fila = np.floor(s).astype(np.int64); f = (s - fila).astype(f32); del s
    az = _azar(fila * 16 + grupo, semilla + 1); az2 = _azar(fila * 16 + grupo, semilla + 2)
    lomo_hilo = np.sqrt(np.clip(1 - (2 * f - 1) ** 2, 0, 1))          # corte de un hilo: media caña (0 en el surco, 1 en lo alto)
    # relleno: en los trazos anchos cada hilo se parte en puntadas de PUNTADA mm, con las perforaciones escalonadas
    rell = sstep(SATEN_MAX - 0.7, SATEN_MAX + 0.7, w)
    corr = ((fila % 4) * 0.25 + 0.10 * (az2 - 0.5)) * PUNTADA
    du = np.abs((u - corr + PUNTADA / 2) % PUNTADA - PUNTADA / 2); del u, corr
    perf = np.exp(-(du / 0.22) ** 2) * rell                            # 1 justo donde la aguja baja
    # costura entre dos grupos de hilos (donde cambian de dirección): un surco fino
    cost = np.zeros((H, W), f32)
    cost[:, 1:] = np.maximum(cost[:, 1:], grupo[:, 1:] != grupo[:, :-1]); cost[1:, :] = np.maximum(cost[1:, :], grupo[1:, :] != grupo[:-1, :])
    cost = np.clip(gblur(cost, 0.12 * ppm) * 0.12 * ppm * 2.5, 0, 1)
    # orilla: cada hilo da la vuelta en un punto un poco distinto y su lomo llega más lejos que sus surcos
    de = d + 0.10 * (az - 0.5) + 0.09 * (lomo_hilo - 0.65)
    alfa = np.clip(de * ppm * 0.9 + 0.5, 0, 1).astype(f32)
    # relieve
    hw = np.maximum(w / 2, 0.25); hombro = np.minimum(hw, 1.25)
    t = np.clip(d / hombro, 0, 1); sube = np.sqrt(1 - (1 - t) ** 2)    # hombro redondo
    panza = np.sqrt(np.clip(1 - (1 - np.clip(d / hw, 0, 1)) ** 2, 0, 1))                     # y lomo hasta el centro del trazo
    hmax = (0.30 + (ALTO - 0.30) * sstep(1.0, 4.5, w)) * (0.97 + 0.06 * az)
    lomo = hmax * sube * (0.80 + 0.20 * panza * (1 - rell)) * (1 - 0.16 * cost)               # satén abombado, relleno plano
    alto = lomo + 0.13 * (lomo_hilo - 0.785) * np.clip(d / 0.3 + 0.4, 0, 1) - 0.15 * perf * lomo_hilo - 0.05 * cost
    # color: el hilo, algo distinto uno de otro; el surco entre hilos y la perforación reciben menos luz
    torcido = 0.5 + 0.5 * np.sin(2 * np.pi * (du / 0.55 + 0.9 * f + az))                      # torzal del hilo
    luz = (0.92 + 0.14 * az) * (0.60 + 0.40 * lomo_hilo ** 0.8) * (1 - 0.13 * perf) * (0.96 + 0.05 * torcido) * (1 - 0.22 * cost)
    luz = luz * (0.80 + 0.20 * sstep(0.0, 0.5, d))                     # y en la orilla el hilo ya va bajando
    rgb = (np.array(color, f32) / 255)[None, None, :] * luz[..., None]
    # recuento para cotizar: área, y puntadas (cada puntada cubre su largo por la separación entre hilos; más la base)
    area = float((db > 0).sum()) / pb ** 2
    return dict(estilo='plano', hilo=tuple(color), color=rgb.astype(f32), alfa=alfa, lomo=lomo.astype(f32), fibra=(alto - lomo).astype(f32), ang=ang.astype(f32),
                ppm=float(ppm), mg=float(mg), ancho=sil['ancho'], alto_mm=sil['alto'], area_mm2=area, relieve=float(lomo.max()),
                puntadas=puntadas(area, False), direcciones=[float(math.degrees(c)) for c in centros],
                relleno=float((wb[mb] > SATEN_MAX).mean()))

def _fibras(cx, sy, dentro, ppm, largo, semilla):
    """Hilos largos que siguen un campo de direcciones: un ruido fino se promedia a lo largo de la línea que pasa por
    cada punto (convolución integral de línea). cx, sy: coseno y seno del ángulo del hilo, en una malla gruesa del mismo
    encuadre. dentro: dónde hace falta (malla fina). Devuelve, en la malla fina, un valor por punto con media 0 y
    desviación 1: los puntos de un mismo hilo valen parecido y los del hilo de junto, otra cosa."""
    H, W = dentro.shape; hb, wb = cx.shape; ky, kx = hb / H, wb / W
    g = np.random.default_rng(semilla)
    fino = gblur(g.standard_normal((H, W)).astype(f32), 0.050 * ppm)                               # la fibra: ~0.15 mm
    n = max(2, int(round(0.42 * ppm)))                                                             # el hilo: ~0.4 mm
    grueso = _amplia(g.standard_normal((H // n + 2, W // n + 2)).astype(f32), W, H)
    ruido = fino / fino.std() + 0.85 * grueso / grueso.std(); del fino, grueso
    idx = np.flatnonzero(dentro); y0 = (idx // W).astype(f32); x0 = (idx % W).astype(f32)
    paso = max(1.0, 0.11 * ppm); pasos = int(round(largo / 2 * ppm / paso))
    suma = ruido.ravel()[idx].astype(f32); peso = 1.0
    for sentido in (1.0, -1.0):
        x = x0.copy(); y = y0.copy(); vx = vy = None
        for k in range(1, pasos + 1):
            j = np.clip((y * ky).astype(np.int32), 0, hb - 1) * wb + np.clip((x * kx).astype(np.int32), 0, wb - 1)
            nx = cx.ravel()[j]; ny = sy.ravel()[j]
            if vx is None: nx = nx * sentido; ny = ny * sentido
            else:                                                       # el campo no tiene sentido: se sigue de frente
                gira = np.where(nx * vx + ny * vy < 0, -1.0, 1.0).astype(f32); nx = nx * gira; ny = ny * gira
            vx, vy = nx, ny; x += vx * paso; y += vy * paso
            w = 0.5 + 0.5 * math.cos(math.pi * k / (pasos + 1))        # el hilo se desvanece hacia sus puntas
            j = np.clip(np.rint(y).astype(np.int32), 0, H - 1) * W + np.clip(np.rint(x).astype(np.int32), 0, W - 1)
            suma += w * ruido.ravel()[j]; peso += w
    f = np.zeros(H * W, f32); v = suma / peso; f[idx] = (v - v.mean()) / (v.std() + 1e-9)
    return f.reshape(H, W)

def capa_realce(sil, ppm, mg=5.0, color=COLOR, semilla=7, tope=ALTO_REALCE, sesgo=SESGO, cruza=False):
    """Los mapas del bordado con relieve de una silueta (ver arriba). cruza=True tiende el hilo atravesado al trazo
    (el satén clásico sobre foam) en vez de a lo largo."""
    escala = sil['ancho']
    W = int(math.ceil((sil['ancho'] + 2 * mg) * ppm)); H = int(math.ceil((sil['alto'] + 2 * mg) * ppm))
    pb = min(ppm, max(4.0, 1300.0 / (sil['ancho'] + 2 * mg)))          # los campos suaves se calculan en una malla más gruesa
    Wb = int(math.ceil((sil['ancho'] + 2 * mg) * pb)); Hb = int(math.ceil((sil['alto'] + 2 * mg) * pb))
    db = distancia(sil, pb, mg); mb = db > 0
    wb = ancho_de_trazo(mb, pb, tope=min(24.0, 0.09 * escala + 2.0))
    # sentido del hilo: el del trazo (o atravesado), un poco sesgado; sin agrupar, cambia poco a poco con la letra
    c2, s2 = direcciones(rotulo.raster(sil, pb, mg, ss=2)[:Hb, :Wb], wb, pb, escala, grupos=False)
    ang = 0.5 * np.arctan2(s2, c2) + math.radians(sesgo if cruza else 90.0 + sesgo)
    # lomo: medio punto a lo ancho del trazo, más alto cuanto más ancho (hasta `tope`)
    sg = 0.8 * pb; mf = mb.astype(f32)
    hw = _amplia(gblur(wb * mf, sg) / np.maximum(gblur(mf, sg), 0.05), W, H) / 2
    d = _amplia(db, W, H)
    hmax = np.clip(0.62 * hw, 0.30, tope)
    t = np.clip((d + 0.10) / np.maximum(hw, 0.25), 0, 1)               # el relleno asoma una décima fuera de la orilla
    lomo = hmax * np.sqrt(1 - (1 - t) ** 2)
    lomo = gblur(lomo, 0.10 * ppm) * (d > -0.10)
    # fibras
    largo = float(np.clip(0.035 * escala, 3.0, 9.0))                   # mm de hilo a la vista entre dos entradas a la tela
    if cruza: largo = 2.0                                              # satén: el hilo va de orilla a orilla de un trazo angosto
    F = _fibras(np.cos(ang).astype(f32), np.sin(ang).astype(f32), d > -0.35, ppm, largo, semilla)
    Fc = np.clip(F / 2.2, -1, 1)
    de = d + 0.11 * Fc                                                 # orilla dentada: cada hilo entra donde le toca
    alfa = np.clip(de * ppm * 0.9 + 0.5, 0, 1).astype(f32)
    fibra = (0.085 * Fc * sstep(-0.05, 0.5, d)).astype(f32)            # mm que sube o baja cada hilo
    luz = (1.0 + 0.16 * Fc) * (0.84 + 0.16 * sstep(0.0, 0.7, d))       # el hilo hundido se ve más oscuro; en la orilla ya va bajando
    rgb = (np.array(color, f32) / 255)[None, None, :] * luz[..., None]
    area = float(mb.sum()) / pb ** 2
    return dict(estilo='realce', hilo=tuple(color), color=rgb.astype(f32), alfa=alfa, lomo=lomo.astype(f32), fibra=fibra, ang=ang.astype(f32),
                ppm=float(ppm), mg=float(mg), ancho=sil['ancho'], alto_mm=sil['alto'], area_mm2=area, relieve=float(lomo.max()),
                puntadas=puntadas(area, True, cruza), direcciones=[], relleno=0.0 if cruza else 1.0)

def capa(sil, ppm, estilo='realce', **k):
    """Los mapas del bordado de una silueta, en el estilo que se pida: 'realce' (con relieve) o 'plano'."""
    return (capa_realce if estilo == 'realce' else capa_plana)(sil, ppm, **k)

def guardar(c, base):
    """Escribe los mapas para el render: <base>.png (color del hilo), <base>_m.png (rojo = lo que sube o baja cada hilo,
    de -FIBRA_MAPA a +FIBRA_MAPA mm; verde = cuánto cubre el hilo), <base>_h.png (relieve del trazo de 0 a TOPE_MAPA mm,
    en gris de 16 bits) y <base>_d.png (dirección del hilo: rojo y verde = coseno y seno del doble del ángulo)."""
    a = c['alfa']
    # fuera de la letra el color se rellena con el del hilo: así la orilla no jala negro al suavizarse
    col = c['color'] * a[..., None] + (np.array(c.get('hilo', COLOR), f32) / 255 * 0.8)[None, None, :] * (1 - a[..., None])
    Image.fromarray((np.clip(col, 0, 1) * 255 + 0.5).astype(np.uint8)).save(base + '.png')
    m = np.stack([np.clip(0.5 + c['fibra'] / (2 * FIBRA_MAPA), 0, 1), a, np.zeros_like(a)], -1)
    Image.fromarray((m * 255 + 0.5).astype(np.uint8)).save(base + '_m.png')
    Image.fromarray((np.clip(c['lomo'] / TOPE_MAPA, 0, 1) * 65535 + 0.5).astype(np.uint16)).save(base + '_h.png')
    g = c['ang']; d = np.stack([0.5 + 0.5 * np.cos(2 * g), 0.5 + 0.5 * np.sin(2 * g), np.zeros_like(g)], -1)
    Image.fromarray((d * 255 + 0.5).astype(np.uint8)).save(base + '_d.png')

if __name__ == '__main__':
    import sys
    if len(sys.argv) < 5: sys.exit('uso: python3 bordado.py <foto> <x0,y0,x1,y1> <ancho_mm> <salida_sin_extensión> [px_por_mm=16] [realce|plano]')
    foto = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(f32) / 255
    sil = rotulo.a_ancho(foto, tuple(int(v) for v in sys.argv[2].split(',')), float(sys.argv[3]))
    c = capa(sil, float(sys.argv[5]) if len(sys.argv) > 5 else 16.0, sys.argv[6] if len(sys.argv) > 6 else 'realce'); guardar(c, sys.argv[4])
    print('bordado %s: %.1f x %.1f mm, %.0f cm2 de hilo, relieve hasta %.1f mm, unas %d a %d puntadas'
          % (c['estilo'], c['ancho'], c['alto_mm'], c['area_mm2'] / 100, c['relieve'], *c['puntadas']))
