"""Rótulo de un solo color (para bordado, puff print o serigrafía): lo saca de la foto de concepto y lo deja como silueta limpia.

La foto de concepto trae el rótulo a unos 2 pixeles por milímetro y con el tejido encima: calcarlo tal cual da letras
de orilla temblorosa. Aquí se hace lo que haría quien lo vectoriza a mano:
  1. se mide qué tan rojo es cada pixel (la tela es azulada y el dibujo gris: solo el rótulo es rojo) y se amplía;
  2. se cierran las rendijas y se quitan los pelos más finos de lo que la técnica puede hacer (una columna de
     bordado de menos de ~1 mm no se sostiene, y el puff se infla y la tapa). En un tamaño chico, además, el trazo se
     engorda un poco, los agujeros demasiado angostos se rellenan y las letras se separan: es la versión "chica";
  3. se sigue cada contorno, se buscan sus esquinas, y entre esquina y esquina se deja una recta (si lo era) o una
     curva suave. Así los palos quedan derechos y las puntas, definidas.

Como módulo lo usan estampado.py y bordado.py (silueta → hilos o relieve en la textura). Como programa escribe el
arte a tamaño real para el taller (quien poncha el bordado parte de este vector):

  python3 rotulo.py <foto> <x0,y0,x1,y1> <ancho_mm> <salida_sin_extensión> [linea_min_mm=1.0] [giro_grados=0]

y deja <salida>.png (300 ppp, negro sobre blanco, a tamaño real) y <salida>.svg (vector, en milímetros).
"""
import sys, math, numpy as np
from PIL import Image, ImageDraw
f32 = np.float32
K = 6                                  # cuánto se amplía la foto para trazar

def gblur(a, sig):
    p = int(3 * sig) + 1
    b = np.pad(a, ((p, p), (p, p)), mode='reflect')
    fy = np.fft.fftfreq(b.shape[0])[:, None]; fx = np.fft.rfftfreq(b.shape[1])[None, :]
    k = np.exp(-2 * (np.pi * sig) ** 2 * (fx * fx + fy * fy))
    return np.fft.irfft2(np.fft.rfft2(b) * k, s=b.shape)[p:-p, p:-p].astype(f32)

def _disco(m, r):
    """Parte del disco de radio r (px) que cae sobre la máscara, alrededor de cada pixel."""
    n = int(math.ceil(r)) + 1; yy, xx = np.mgrid[-n:n + 1, -n:n + 1]; k = ((xx * xx + yy * yy) <= r * r).astype(f32)
    b = np.pad(m.astype(f32), n, mode='edge'); kk = np.zeros(b.shape, f32); kk[:2 * n + 1, :2 * n + 1] = k
    kk = np.roll(kk, (-n, -n), (0, 1))
    return (np.fft.irfft2(np.fft.rfft2(b) * np.fft.rfft2(kk), s=b.shape)[n:-n, n:-n] / k.sum()).astype(f32), k.sum()
def dilata(m, r):
    if r < 0.6: return m
    c, n = _disco(m, r); return c > 0.5 / n
def erosiona(m, r):
    if r < 0.6: return m
    c, n = _disco(m, r); return c > 1 - 0.5 / n

def campo(foto, caja):
    """Qué tan 'rótulo' es cada pixel de la caja (0 = tela o dibujo, 1 = tinta roja), ampliado K veces."""
    x0, y0, x1, y1 = caja
    C = foto[y0:y1, x0:x1]
    q = C[..., 0] - 0.5 * (C[..., 1] + C[..., 2])
    dentro = q > 0.5 * np.percentile(q, 99)
    q0 = np.median(q[dentro]); f0 = np.median(q[~dentro])
    qn = np.clip((q - f0) / (q0 - f0), -0.5, 1.6).astype(f32)
    h, w = qn.shape
    return np.asarray(Image.fromarray(gblur(qn, 1.2), 'F').resize((w * K, h * K), Image.BICUBIC))

def mancha(foto, caja, crece=2.5):
    """Máscara (del tamaño de la foto) con todo lo rojo de la caja, engordado `crece` pixeles: lo que hay que borrar de la
    foto para quitarle el rótulo, con su orilla difusa. Las motas rojas sueltas, lejos de las letras, no cuentan."""
    x0, y0, x1, y1 = caja; C = foto[y0:y1, x0:x1]
    q = C[..., 0] - 0.5 * (C[..., 1] + C[..., 2]); dentro = q > 0.5 * np.percentile(q, 99)
    q0 = np.median(q[dentro]); f0 = np.median(q[~dentro]); qn = gblur(((q - f0) / (q0 - f0)).astype(f32), 1.0)
    cerca = gblur((qn > 0.5).astype(f32), 5.0) > 0.10                 # junto a una letra de verdad
    m = np.zeros(foto.shape[:2], bool); m[y0:y1, x0:x1] = dilata((qn > 0.18) & cerca, crece)
    return m

def lazos(m):
    """Contornos de una máscara, como polígonos cerrados sobre las esquinas de los pixeles."""
    m = np.pad(m.astype(bool), 1)
    sal = {}
    def agrega(ys, xs, ax, ay, bx, by):
        for y, x in zip(ys.tolist(), xs.tolist()): sal.setdefault((x + ax, y + ay), []).append((x + bx, y + by))
    ys, xs = np.nonzero(m[1:, :] & ~m[:-1, :]); agrega(ys + 1, xs, 0, 0, 1, 0)        # afuera arriba: arista de arriba, hacia la derecha
    ys, xs = np.nonzero(m[:, :-1] & ~m[:, 1:]); agrega(ys, xs, 1, 0, 1, 1)            # afuera a la derecha: hacia abajo
    ys, xs = np.nonzero(m[:-1, :] & ~m[1:, :]); agrega(ys, xs, 1, 1, 0, 1)            # afuera abajo: hacia la izquierda
    ys, xs = np.nonzero(m[:, 1:] & ~m[:, :-1]); agrega(ys, xs + 1, 0, 1, 0, 0)        # afuera a la izquierda: hacia arriba
    out = []
    while sal:
        ini = next(iter(sal)); p = ini; ant = None; L = [p]
        while True:
            c = sal[p]
            if len(c) == 1 or ant is None: q = c.pop()
            else:                                                      # dos salidas (pixeles que se tocan en diagonal): la que gira a la derecha
                d = (p[0] - ant[0], p[1] - ant[1]); der = (-d[1], d[0])
                i = 0 if (c[0][0] - p[0], c[0][1] - p[1]) == der else 1; q = c.pop(i)
            if not c: del sal[p]
            ant, p = p, q
            if p == ini: break
            L.append(p)
        out.append(np.array(L, np.float64) - 1.0)                      # -1: se quita el relleno
    return out
def area(P):
    x, y = P[:, 0], P[:, 1]; return 0.5 * float(np.sum(x * np.roll(y, -1) - np.roll(x, -1) * y))

def _uniforme(P, paso):
    d = np.linalg.norm(np.roll(P, -1, 0) - P, axis=1); s = np.concatenate([[0], np.cumsum(d)]); n = max(8, int(round(s[-1] / paso)))
    t = np.arange(n) * s[-1] / n; Q = np.vstack([P, P[:1]])
    return np.stack([np.interp(t, s, Q[:, 0]), np.interp(t, s, Q[:, 1])], 1)
def _suave_cerrado(P, sig):
    n = len(P); f = np.fft.rfftfreq(n); k = np.exp(-2 * (np.pi * sig) ** 2 * f * f)
    return np.stack([np.fft.irfft(np.fft.rfft(P[:, j]) * k, n) for j in (0, 1)], 1)
def _recta(Q):
    """Recta que mejor pasa por unos puntos: (punto, dirección)."""
    c = Q.mean(0); u, s, vt = np.linalg.svd(Q - c, full_matrices=False); return c, vt[0]
def _cruce(c1, d1, c2, d2):
    A = np.array([d1, -d2]).T
    if abs(np.linalg.det(A)) < 0.05: return None
    t = np.linalg.solve(A, c2 - c1); return c1 + t[0] * d1
def _dp(Q, tol):
    """Douglas-Peucker sobre una línea (abierta, o cerrada si termina donde empieza): índices de los puntos que se quedan."""
    keep = np.zeros(len(Q), bool); keep[0] = keep[-1] = True; pila = [(0, len(Q) - 1)]
    while pila:
        a, b = pila.pop()
        if b - a < 2: continue
        d = Q[b] - Q[a]; nrm = np.hypot(*d)
        if nrm < 1e-9: dist = np.hypot(Q[a + 1:b, 0] - Q[a, 0], Q[a + 1:b, 1] - Q[a, 1])      # línea cerrada: lo más lejano del inicio
        else: dist = np.abs((Q[a + 1:b, 0] - Q[a, 0]) * d[1] - (Q[a + 1:b, 1] - Q[a, 1]) * d[0]) / nrm
        i = int(np.argmax(dist))
        if dist[i] > tol: keep[a + 1 + i] = True; pila += [(a, a + 1 + i), (a + 1 + i, b)]
    return np.nonzero(keep)[0]
_PASO, _S1 = 1.3, 3.5                  # px ampliados entre puntos del contorno, y cuántos puntos se promedian para quitar el escalonado

def _tramos(P, tol):
    """Contorno calcado (px) → (contorno suavizado que empieza en una punta y termina donde empieza, índices de los
    vértices que lo resumen en tramos rectos a menos de `tol` px)."""
    A = _suave_cerrado(_uniforme(P, _PASO), _S1)
    c = A.mean(0); i0 = int(np.argmax(((A - c) ** 2).sum(1)))          # se empieza en una punta (el punto más lejano del centro)
    Q = np.vstack([np.roll(A, -i0, 0), A[i0:i0 + 1]])
    I = list(_dp(Q, tol)); k = 1
    while k < len(I) - 1 and len(I) > 4:                               # dos tramos seguidos casi en línea son uno solo (un palo es una recta)
        a, v, b = Q[I[k - 1]], Q[I[k]], Q[I[k + 1]]; d1 = v - a; d2 = b - v
        g = abs(math.degrees(math.atan2(d1[0] * d2[1] - d1[1] * d2[0], d1 @ d2)))
        dd = b - a; dev = abs((v[0] - a[0]) * dd[1] - (v[1] - a[1]) * dd[0]) / (np.hypot(*dd) + 1e-9)
        if g < 7.0 and dev < 1.2 * tol: del I[k]; k = max(1, k - 1)
        else: k += 1
    return Q, np.array(I)

def limpia(P, tol, radio, palo=None, ang=30.0):
    """Contorno cerrado calcado (px) → contorno limpio (px), como lo dejaría quien lo vectoriza a mano:
    1. se reduce a los pocos tramos rectos que lo siguen a menos de `tol` px (adiós al temblor de la orilla);
    2. cada tramo se cambia por la recta que mejor pasa por sus puntos, y los vértices, por el cruce de esas rectas;
    3. donde el trazo quiebra más de `ang` grados queda una esquina; donde quiebra menos, una curva suave que toma a
       lo más `radio` px de cada tramo.
    `palo` = dirección (grados) de los palos de las letras: los tramos largos casi paralelos a ella se enderezan."""
    if len(P) < 60 * _PASO: return _suave_cerrado(_uniforme(P, _PASO), _S1)
    Q, I = _tramos(P, tol); m = len(I) - 1                             # m tramos
    if m < 3: return Q[:-1]
    recs = []
    for k in range(m):
        a, b = I[k], I[k + 1]; L = np.linalg.norm(Q[b] - Q[a]); corte = int(min(0.7 * tol, 0.2 * L) / _PASO)
        S = Q[a + corte:b - corte + 1] if b - a - 2 * corte >= 3 else Q[[a, b]]
        cc, d = _recta(S)
        if d @ (Q[b] - Q[a]) < 0: d = -d
        if palo is not None and L > 7 * tol:
            t = math.radians(palo); u = np.array([math.cos(t), math.sin(t)]); u = u if u @ d > 0 else -u
            if abs(d[0] * u[1] - d[1] * u[0]) < math.sin(math.radians(3.5)): d = u      # casi paralelo al palo: paralelo
        recs.append((cc, d))
    V = []
    for k in range(m):                                                 # vértice k: entre el tramo k-1 y el k
        p = Q[I[k]]; x = _cruce(*recs[k - 1], *recs[k])
        if x is not None and np.linalg.norm(x - p) < 1.4 * tol: p = x
        V.append(p)
    V = np.array(V); out = []
    for k in range(m):
        p0, p, p1 = V[k - 1], V[k], V[(k + 1) % m]
        a = p - p0; b = p1 - p; la, lb = np.linalg.norm(a), np.linalg.norm(b)
        giro = abs(math.degrees(math.atan2(a[0] * b[1] - a[1] * b[0], a @ b)))
        if giro >= ang or la < 1e-6 or lb < 1e-6: out.append(p[None]); continue        # esquina
        da = min(la / 2, radio); db = min(lb / 2, radio)
        q0 = p - a / la * da; q1 = p + b / lb * db; t = np.linspace(0, 1, max(4, int((da + db) / (2 * _PASO))))[:, None]
        out.append((1 - t) ** 2 * q0 + 2 * (1 - t) * t * p + t ** 2 * q1)                # curva: de medio tramo a medio tramo
    return np.vstack(out)

def direccion_palos(L, tol, largo):
    """Dirección dominante (grados, cerca de la vertical) de los tramos de más de `largo` px: los palos de las letras."""
    ang = []; peso = []
    for P in L:
        if len(P) < 60 * _PASO: continue
        Q, I = _tramos(P, tol)
        for a, b in zip(I[:-1], I[1:]):
            d = Q[b] - Q[a]; l = np.hypot(*d); t = math.degrees(math.atan2(d[1], d[0])) % 180
            if l > largo and abs(t - 90) < 8: ang.append(t); peso.append(l)
    return float(np.average(ang, weights=peso)) if ang else 90.0

def _dentro(P, q):
    """¿El punto q cae dentro del contorno P?"""
    x, y = P[:, 0], P[:, 1]; x2, y2 = np.roll(x, -1), np.roll(y, -1)
    c = ((y > q[1]) != (y2 > q[1])) & (q[0] < (x2 - x) * (q[1] - y) / np.where(y2 == y, 1e-30, y2 - y) + x)
    return bool(c.sum() % 2)
def _denso(P, paso):
    """Puntos a lo largo del contorno, uno cada `paso` mm."""
    Q = np.vstack([P, P[:1]]); o = []
    for a, b in zip(Q[:-1], Q[1:]):
        n = max(1, int(math.ceil(float(np.hypot(*(b - a))) / paso))); o.append(a + (b - a) * (np.arange(n) / n)[:, None])
    return np.vstack(o)
def _cabe(P, d, ppm=40.0):
    """¿Cabe un círculo de diámetro d (mm) dentro del contorno P?"""
    o = P.min(0) - 1.0; W, H = np.ceil((P.max(0) - o + 1.0) * ppm).astype(int)
    im = Image.new('L', (int(W), int(H)), 0); ImageDraw.Draw(im).polygon([(float((x - o[0]) * ppm), float((y - o[1]) * ppm)) for x, y in P], fill=255)
    return bool(erosiona(np.asarray(im) > 127, 0.5 * d * ppm).any())
def _hueco(A, B):
    """Distancia más corta entre dos grupos de puntos, mm."""
    return min(float(np.sqrt((((A[i:i + 400, None, :] - B[None, :, :]) ** 2).sum(-1)).min())) for i in range(0, len(A), 400))
def _letras(out):
    """Agrupa los contornos por letra, de izquierda a derecha: cada pieza rellena es una letra, salvo las piezas
    sueltas que caen sobre otra más ancha (el punto de la i), que van con ella; cada agujero va con su letra."""
    llenos = [i for i, (c, e) in enumerate(out) if e]; caja = {i: (out[i][0][:, 0].min(), out[i][0][:, 0].max()) for i in llenos}
    G = []
    for i in sorted(llenos, key=lambda i: caja[i][0] - caja[i][1]):                 # de la pieza más ancha a la más angosta
        cx = 0.5 * (caja[i][0] + caja[i][1])
        for g in G:
            if g['x0'] <= cx <= g['x1']: g['ids'].append(i); break
        else: G.append(dict(ids=[i], x0=caja[i][0], x1=caja[i][1]))
    for i, (c, e) in enumerate(out):
        if e: continue
        for g in G:
            if any(_dentro(out[j][0], c[0]) for j in g['ids'] if out[j][1]): g['ids'].append(i); break
    return sorted(G, key=lambda g: g['x0'])
def separa(out, hueco):
    """Corre a la derecha las letras que quedaron a menos de `hueco` mm de la anterior (pasa al achicar y engordar el
    rótulo): en un tamaño chico las letras van más sueltas, como en cualquier tipografía. Devuelve cuánto creció."""
    G = _letras(out); corrido = 0.0
    for k in range(1, len(G)):
        if corrido:
            for i in G[k]['ids']: out[i] = (out[i][0] + np.array([corrido, 0.0]), out[i][1])
        A = np.vstack([_denso(out[i][0], 0.05) for i in G[k - 1]['ids'] if out[i][1]]); extra = 0.0
        for _ in range(8):
            d = _hueco(A, np.vstack([_denso(out[i][0], 0.05) for i in G[k]['ids'] if out[i][1]]))
            if d >= hueco - 0.01 or extra > 2.5 * hueco: break
            dx = (hueco - d) * 1.05 + 0.01; extra += dx
            for i in G[k]['ids']: out[i] = (out[i][0] + np.array([dx, 0.0]), out[i][1])
        corrido += extra
    return corrido

def silueta(foto, caja, mm_px, linea_min=1.0, giro=0.0, engorda=None):
    """Rótulo limpio a partir de la foto, ya al tamaño al que se va a imprimir.
    `mm_px` = milímetros impresos por pixel de foto: con él se elige el tamaño (el mismo rótulo sirve grande y chico).
    `linea_min` = el trazo y la rendija más finos que la técnica puede imprimir, en mm: lo más fino se quita o se cierra,
    así que un rótulo chico sale con letras más simples. `giro` = grados que el rótulo viene girado en la foto (sentido
    horario) y que se quitan.
    Devuelve dict(lazos=[(contorno en mm, y hacia abajo, origen en la esquina de la caja del rótulo; ¿es relleno?)],
    ancho, alto, palo, centro_foto)."""
    ppm = K / mm_px                                                   # px ampliados por mm impreso
    A = (caja[2] - caja[0]) * mm_px                                   # ancho de la caja ya impresa: de ahí salen las tolerancias
    tol = max(0.45, A / 285.0) * ppm; radio = max(2.0, A / 52.0) * ppm
    m = campo(foto, caja) > 0.5
    r = 0.5 * linea_min * ppm                                         # medio ancho mínimo
    m = erosiona(dilata(m, 0.8 * r), 0.8 * r)                         # rendijas más finas que el mínimo: se cierran
    # Los trazos finos de la letra (en la foto miden unos 3 px): si a este tamaño salen más finos que el mínimo, todo
    # el rótulo se engorda un poco (versión "chica" del logotipo); si no, solo se quitan los pelos sueltos.
    fino = min(0.2, 0.5 * (linea_min - 3.2 * mm_px)) if engorda is None else engorda
    m = dilata(m, fino * ppm) if fino > 0.02 else dilata(erosiona(m, r), r)
    L = lazos(m); Ar = [area(l) for l in L]; sg = 1.0 if Ar[int(np.argmax(np.abs(Ar)))] > 0 else -1.0
    amax = max(abs(a) for a in Ar); amin = 1.5 * ppm ** 2             # motas y agujeritos de menos de 1.5 mm2: fuera...
    L = [(l, a) for l, a in zip(L, Ar) if abs(a) >= amin and not (a * sg > 0 and abs(a) < 0.01 * amax)]      # ...y las manchas sueltas que no son letra
    palo = direccion_palos([l for l, a in L], tol, A / 26.0 * ppm)
    out = [(limpia(l, tol, radio, palo) / ppm, a * sg > 0) for l, a in L]
    P = np.vstack([c for c, e in out if e]); c0 = (P.min(0) + P.max(0)) / 2
    if giro:
        ca, sa = math.cos(math.radians(giro)), math.sin(math.radians(giro))
        out = [((c - c0) @ np.array([[ca, -sa], [sa, ca]]) + c0, e) for c, e in out]; P = np.vstack([c for c, e in out if e])
    # Lo que ni el hilo ni la tinta pueden dejar abierto: los agujeros donde no cabe un círculo de 1.2 veces el trazo
    # mínimo se rellenan, y las letras se separan hasta dejar ese mismo hueco entre ellas.
    out = [(c, e) for c, e in out if e or _cabe(c, 1.2 * linea_min)]
    if separa(out, 1.2 * linea_min): P = np.vstack([c for c, e in out if e])
    o = P.min(0); tam = P.max(0) - o
    out = [(c - o, e) for c, e in out]
    out.sort(key=lambda t: -abs(area(t[0])))
    return dict(lazos=out, ancho=float(tam[0]), alto=float(tam[1]), palo=palo, centro_foto=(caja[0] + c0[0] / mm_px, caja[1] + c0[1] / mm_px))

def a_ancho(foto, caja, ancho, linea_min=1.0, giro=0.0, engorda=None):
    """La silueta con el ancho que se pida (mm): se ajusta la escala hasta que el rótulo, ya limpio, mida eso."""
    mm_px = ancho / (caja[2] - caja[0])
    for _ in range(3): mm_px *= ancho / silueta(foto, caja, mm_px, linea_min, giro, engorda)['ancho']
    return silueta(foto, caja, mm_px, linea_min, giro, engorda)

def raster(sil, ppm, margen=0.0, ss=3):
    """Silueta → imagen de cobertura (0..1) a `ppm` px/mm, con `margen` mm alrededor."""
    W = int(math.ceil((sil['ancho'] + 2 * margen) * ppm)); H = int(math.ceil((sil['alto'] + 2 * margen) * ppm))
    im = Image.new('L', (W * ss, H * ss), 0); d = ImageDraw.Draw(im)
    for c, lleno in sil['lazos']:
        d.polygon([(float((x + margen) * ppm * ss), float((y + margen) * ppm * ss)) for x, y in c], fill=255 if lleno else 0)
    return np.asarray(im.resize((W, H), Image.LANCZOS)).astype(f32) / 255

def _simplifica(P, tol):
    """Douglas-Peucker sobre un contorno cerrado."""
    Q = np.vstack([P, P[:1]]); keep = np.zeros(len(Q), bool); keep[0] = keep[-1] = True; pila = [(0, len(Q) - 1)]
    while pila:
        a, b = pila.pop()
        if b - a < 2: continue
        d = Q[b] - Q[a]; nrm = np.hypot(*d)
        if nrm < 1e-9: dist = np.hypot(Q[a + 1:b, 0] - Q[a, 0], Q[a + 1:b, 1] - Q[a, 1])      # contorno cerrado: de vuelta al mismo punto
        else: dist = np.abs((Q[a + 1:b, 0] - Q[a, 0]) * d[1] - (Q[a + 1:b, 1] - Q[a, 1]) * d[0]) / nrm
        i = int(np.argmax(dist))
        if dist[i] > tol: keep[a + 1 + i] = True; pila += [(a, a + 1 + i), (a + 1 + i, b)]
    return Q[keep][:-1]
def svg(sil, ruta, margen=5.0, color='#000000'):
    W = sil['ancho'] + 2 * margen; H = sil['alto'] + 2 * margen; d = []
    for c, lleno in sil['lazos']:
        S = _simplifica(c, 0.03) + margen
        d.append('M' + ' L'.join('%.2f,%.2f' % (x, y) for x, y in S) + ' Z')
    open(ruta, 'w').write('<svg xmlns="http://www.w3.org/2000/svg" width="%.1fmm" height="%.1fmm" viewBox="0 0 %.1f %.1f">\n'
                          '<path fill="%s" fill-rule="evenodd" d="%s"/>\n</svg>\n' % (W, H, W, H, color, ' '.join(d)))

if __name__ == '__main__':
    if len(sys.argv) < 5: sys.exit(__doc__)
    foto = np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(f32) / 255
    caja = tuple(int(v) for v in sys.argv[2].split(',')); ancho = float(sys.argv[3]); base = sys.argv[4]
    lmin = float(sys.argv[5]) if len(sys.argv) > 5 else 1.0; giro = float(sys.argv[6]) if len(sys.argv) > 6 else 0.0
    sil = a_ancho(foto, caja, ancho, lmin, giro)
    DPI = 300; margen = 5.0
    a = raster(sil, DPI / 25.4, margen)
    Image.fromarray(((1 - a) * 255 + 0.5).astype(np.uint8)).convert('1').save(base + '.png', dpi=(DPI, DPI))
    svg(sil, base + '.svg', margen)
    print('rótulo: %.1f x %.1f mm, %d contornos, línea mínima %.1f mm | %s.png (300 ppp, margen de %.0f mm) y %s.svg' % (sil['ancho'], sil['alto'], len(sil['lazos']), lmin, base, margen, base))
