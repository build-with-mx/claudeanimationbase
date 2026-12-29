# Motor de postales: un mundo de cubitos (numpy) visto con una camara de verdad, luz de sol con sombras,
# niebla por distancia y terminado de pixel art (tonos contados por material, trama, contorno oscuro, resplandor a cuadritos).
# No usa Blender: cada vuelta tarda segundos y una sola hebra. Las ideas de contorno/trama/resplandor vienen de estudio/pixel.py.
import math, time
import numpy as np
from PIL import Image
W, H = 480, 270
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
def trama_de(h=H, w=W): return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
def C(*c): return np.array(c, float) / 255
def mezcla(a, b, t): return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t

def ruido(shape, escala, sem=1, octavas=4, cae=.5):
    """Ruido suave 2D entre 0 y 1 (rejillas al azar agrandadas con PIL y sumadas)."""
    r = np.random.default_rng(sem); out = np.zeros(shape); amp = 1.0; tot = 0
    for o in range(octavas):
        e = max(escala / 2 ** o, 1); n = (max(int(shape[0] / e) + 3, 2), max(int(shape[1] / e) + 3, 2))
        a = Image.fromarray(r.random(n).astype(np.float32), 'F').resize((int(n[1] * e), int(n[0] * e)), Image.BICUBIC)
        out += np.asarray(a)[:shape[0], :shape[1]] * amp; tot += amp; amp *= cae
    return np.clip(out / tot, 0, 1)

def rampa(base, sombra=(40, 30, 80), luz=(255, 240, 200), n=6, bajo=.30, alto=1.22, ts=.55, tl=.38):
    """n tonos de un material: los oscuros se van hacia `sombra`, los claros hacia `luz`."""
    b = np.asarray(base, float) / 255; s = np.asarray(sombra, float) / 255; l = np.asarray(luz, float) / 255; out = []
    for i in range(n):
        t = i / (n - 1); c = b * (bajo + (alto - bajo) * t)
        c = mezcla(c, s * (bajo + .25) , (1 - t) ** 1.5 * ts) if t < .6 else mezcla(c, l, ((t - .6) / .4) ** 1.3 * tl)
        out.append(np.clip(c, 0, 1))
    return np.array(out)

class Mundo:
    def __init__(s, nx, ny, nz): s.g = np.zeros((nx, ny, nz), np.uint8); s.n = (nx, ny, nz)
    def terreno(s, h, mat, x0=0, y0=0):
        """Rellena por debajo de la altura h[x, y]; `mat` es un numero o un arreglo [x, y]."""
        nx, ny = h.shape; z = np.arange(s.n[2])[None, None, :]; m = z < h[:, :, None]; v = s.g[x0:x0 + nx, y0:y0 + ny]
        if np.isscalar(mat): v[m] = mat
        else: v[m] = np.broadcast_to(np.asarray(mat, np.uint8)[:, :, None], m.shape)[m]
    def forma(s, caja, f, mat):
        """Pone `mat` donde f(X, Y, Z) sea cierto dentro de caja = (x0, x1, y0, y1, z0, z1). mat puede ser funcion (X, Y, Z) -> arreglo."""
        x0, x1, y0, y1, z0, z1 = [int(round(v)) for v in caja]
        x0, y0, z0 = max(x0, 0), max(y0, 0), max(z0, 0); x1, y1, z1 = min(x1, s.n[0]), min(y1, s.n[1]), min(z1, s.n[2])
        if x1 <= x0 or y1 <= y0 or z1 <= z0: return
        X, Y, Z = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5, np.arange(z0, z1) + .5, indexing='ij'); m = f(X, Y, Z); v = s.g[x0:x1, y0:y1, z0:z1]
        if callable(mat): v[m] = mat(X, Y, Z)[m]
        else: v[m] = mat
    def caja(s, x0, x1, y0, y1, z0, z1, mat): s.forma((x0, x1, y0, y1, z0, z1), lambda X, Y, Z: np.ones(X.shape, bool), mat)
    def bola(s, c, r, mat, aplasta=(1, 1, 1)):
        rx, ry, rz = r * aplasta[0], r * aplasta[1], r * aplasta[2]
        s.forma((c[0] - rx - 1, c[0] + rx + 2, c[1] - ry - 1, c[1] + ry + 2, c[2] - rz - 1, c[2] + rz + 2), lambda X, Y, Z: ((X - c[0]) / rx) ** 2 + ((Y - c[1]) / ry) ** 2 + ((Z - c[2]) / rz) ** 2 <= 1, mat)
    def tubo(s, pts, radios, mat, paso=.6, aplasta=(1, 1, 1)):
        """Una bola que recorre la linea quebrada `pts`; `radios` va de punta a punta (se interpola)."""
        pts = np.asarray(pts, float); radios = np.asarray(radios, float); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
        for u in np.arange(0, d[-1] + paso, paso):
            p = np.array([np.interp(u, d, pts[:, k]) for k in range(3)]); r = np.interp(u / d[-1], np.linspace(0, 1, len(radios)), radios); s.bola(p, r, mat, aplasta)
    def local(s, o, ejes, radio, f, mat):
        """Como `forma`, pero f recibe las coordenadas (U, V, W) medidas desde `o` sobre los tres `ejes` (filas, de largo 1)."""
        o = np.asarray(o, float); R = np.asarray(ejes, float); r = np.broadcast_to(np.asarray(radio, float), (3,))
        def ff(X, Y, Z): Q = np.stack([X - o[0], Y - o[1], Z - o[2]], -1) @ R.T; return f(Q[..., 0], Q[..., 1], Q[..., 2])
        s.forma((o[0] - r[0], o[0] + r[0], o[1] - r[1], o[1] + r[1], o[2] - r[2], o[2] + r[2]), ff, mat)
    def viga(s, p0, p1, ancho, fondo=None, mat=1, r1=1., ref=(0, 1, 0)):
        """Un bloque largo de p0 a p1, de `ancho` x `fondo`; r1 lo adelgaza (o engorda) hacia p1. El `fondo` va hacia `ref`."""
        p0, p1 = np.asarray(p0, float), np.asarray(p1, float); w = p1 - p0; L = np.linalg.norm(w); w = w / L; fondo = ancho if fondo is None else fondo
        r = np.asarray(ref, float); r = r if abs(r @ w) < .95 else np.array([1., 0, 0]); u = np.cross(r, w); u /= np.linalg.norm(u); v = np.cross(w, u)
        k = lambda W: 1 + (r1 - 1) * np.clip(W / L, 0, 1)
        s.local((p0 + p1) / 2, [u, v, w], L / 2 + max(ancho, fondo) * max(1, r1), lambda U, V, W: (np.abs(U) < ancho / 2 * k(W + L / 2)) & (np.abs(V) < fondo / 2 * k(W + L / 2)) & (np.abs(W) <= L / 2), mat)
    def techo(s):  # altura del cubito mas alto de cada columna
        o = s.g > 0; return np.where(o.any(2), s.n[2] - np.argmax(o[:, :, ::-1], 2), 0)

def curva(pts, n=24):
    """Suaviza una linea de puntos (Catmull-Rom)."""
    p = np.asarray(pts, float); p = np.r_[p[:1], p, p[-1:]]; out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * ((2 * p[i]) + (-p[i - 1] + p[i + 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t * t + (-p[i - 1] + 3 * p[i] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    out.append(p[-2]); return np.array(out)

class Camara:
    def __init__(s, pos, mira, campo=40, w=W, h=H):
        s.o = np.array(pos, float); f = np.array(mira, float) - s.o; f /= np.linalg.norm(f); r = np.cross(f, (0, 0, 1)); r /= np.linalg.norm(r); u = np.cross(r, f)
        s.f, s.r, s.u, s.w, s.h = f, r, u, w, h; s.foco = h / 2 / math.tan(math.radians(campo) / 2)
        y, x = np.mgrid[0:h, 0:w]; d = f[None, None] * s.foco + r[None, None] * (x + .5 - w / 2)[..., None] - u[None, None] * (y + .5 - h / 2)[..., None]
        s.largo = np.linalg.norm(d, axis=-1); s.D = (d / s.largo[..., None]).reshape(-1, 3)
    def donde(s, p):  # en que cuadrito cae un punto del mundo (x, y) y a que distancia
        q = np.asarray(p, float) - s.o; z = q @ s.f; return s.w / 2 + (q @ s.r) / z * s.foco, s.h / 2 - (q @ s.u) / z * s.foco, z

def traza(g, o, D, solido, tmin=None):
    """Lanza los rayos por la rejilla. Regresa material, distancia, eje de la cara tocada y la celda."""
    N = D.shape[0]; dims = np.array(g.shape); o = np.broadcast_to(np.asarray(o, float), (N, 3)); Dn = np.where(np.abs(D) < 1e-9, 1e-9, D); inv = 1 / Dn
    ta = (0 - o) * inv; tb = (dims - o) * inv; tn = np.minimum(ta, tb); tf = np.maximum(ta, tb); t_in = tn.max(1); t_out = tf.min(1); t0 = np.maximum(t_in, 0)
    if tmin is not None: t0 = np.maximum(t0, tmin)
    idx = np.nonzero(t_out > t0)[0]; t = t0[idx] + 1e-4; p = o[idx] + D[idx] * t[:, None]; c = np.clip(np.floor(p).astype(np.int64), 0, dims - 1)
    paso = np.where(D[idx] > 0, 1, -1); tM = ((c + (paso > 0)) - o[idx]) * inv[idx]; tD = np.abs(inv[idx]); eje = tn.argmax(1)[idx]
    mat = np.zeros(N, np.uint8); tt = np.full(N, np.inf); ee = np.zeros(N, np.int8); cc = np.zeros((N, 3), np.int64)
    occ = g > 0; ztop = np.nonzero(occ.any((0, 1)))[0].max() if occ.any() else 0; sube = paso[:, 2] > 0
    while len(idx):
        m = g[c[:, 0], c[:, 1], c[:, 2]]; h = solido[m]
        fuera = sube & (c[:, 2] > ztop)
        if h.any() or fuera.any():
            i = idx[h]; mat[i] = m[h]; tt[i] = t[h]; ee[i] = eje[h]; cc[i] = c[h]; k = ~(h | fuera)
            idx, t, c, paso, tM, tD, eje, sube = idx[k], t[k], c[k], paso[k], tM[k], tD[k], eje[k], sube[k]
            if not len(idx): break
        a = tM.argmin(1); r = np.arange(len(idx)); t = tM[r, a]; c[r, a] += paso[r, a]; tM[r, a] += tD[r, a]; eje = a
        k = (c[r, a] >= 0) & (c[r, a] < dims[a])
        if not k.all(): idx, t, c, paso, tM, tD, eje, sube = idx[k], t[k], c[k], paso[k], tM[k], tD[k], eje[k], sube[k]
    return mat, tt, ee, cc

def luz_de_sol(g, L, opaco, blando=0.0, sem=1):
    """Cuanta luz del sol llega a cada celda (0-255). L apunta hacia el sol. `opaco[mat]` = cuanto tapa (0 a 1)."""
    L = np.asarray(L, float); L /= np.linalg.norm(L); dirs = [L]
    if blando > 0:
        r = np.random.default_rng(sem)
        for _ in range(3): q = L + r.normal(0, blando, 3); dirs.append(q / np.linalg.norm(q))
    tot = np.zeros(g.shape, np.float32)
    for Lk in dirs:
        k = int(np.abs(Lk).argmax()); gg = np.moveaxis(g, k, 0); out = np.moveaxis(tot, k, 0); a, b = [e for e in range(3) if e != k]
        n = gg.shape[0]; sa, sb = -Lk[a] / abs(Lk[k]), -Lk[b] / abs(Lk[k]); pad = int(max(abs(sa), abs(sb)) * n) + 2
        acc = np.ones((gg.shape[1] + 2 * pad, gg.shape[2] + 2 * pad), np.float32)
        orden = range(n - 1, -1, -1) if Lk[k] > 0 else range(n)
        for j, i in enumerate(orden):
            ua, ub = pad - int(round(j * sa)), pad - int(round(j * sb)); v = acc[ua:ua + gg.shape[1], ub:ub + gg.shape[2]]
            out[i] += v; v *= (1 - opaco[gg[i]])
    return np.clip(tot / len(dirs) * 255, 0, 255).astype(np.uint8)

def _caja3(a, r):
    for eje in range(3):
        c = np.cumsum(np.pad(a, [(r + 1, r) if e == eje else (0, 0) for e in range(3)], mode='edge'), eje, dtype=np.float32); n = a.shape[eje]; i = np.arange(n)
        a = (np.take(c, i + 2 * r + 1, eje) - np.take(c, i, eje)) / (2 * r + 1)
    return a
def densidad(g, solido, r=2):
    """Que tan lleno esta alrededor (a media rejilla): para oscurecer los rincones."""
    nx, ny, nz = [v // 2 * 2 for v in g.shape]; o = solido[g[:nx, :ny, :nz]].astype(np.float32).reshape(nx // 2, 2, ny // 2, 2, nz // 2, 2).mean((1, 3, 5)); return _caja3(o, r)

def _hash(x, y, z): return (((x * 73856093) ^ (y * 19349663) ^ (z * 83492791)) & 1023) / 1023.

class Foto:
    """Todo lo que se sabe de cada cuadrito despues de lanzar los rayos."""
    def __init__(s, mundo, cam, solido=None, tmin=None):
        g = mundo.g; s.cam = cam; s.sol = np.ones(256, bool) if solido is None else solido; s.sol[0] = False
        t0 = time.time(); m, t, e, c = traza(g, cam.o, cam.D, s.sol, tmin); h, w = cam.h, cam.w
        s.mat = m.reshape(h, w); s.t = t.reshape(h, w); s.eje = e.reshape(h, w); s.celda = c.reshape(h, w, 3); s.hay = s.mat > 0
        D = cam.D.reshape(h, w, 3); s.n = np.zeros((h, w, 3)); 
        for k in range(3): s.n[..., k] = np.where(s.eje == k, -np.sign(D[..., k]), 0)
        s.p = cam.o + D * np.where(s.hay, s.t, 0)[..., None]; s.D = D; s.z = s.t / cam.largo * cam.foco  # z = distancia al plano de la camara... en cuadritos por cubito: foco / z
        s.seg = time.time() - t0
    def luz(s, mundo, L, sombra8, dens=None, dens2=None, amb=.38, sol=.72, cielo=(.5, .78, 1.0), ao=.9, ao2=.6, grad=None, liso=.0, cerca=.34):
        """Un numero de 0 a 1+ por cuadrito: luz de cielo (segun hacia donde mira la cara, menos en los rincones) mas sol con su sombra."""
        L = np.asarray(L, float); L = L / np.linalg.norm(L); dims = np.array(mundo.g.shape); cn = np.clip(s.celda + s.n.astype(int), 0, dims - 1)
        lit = sombra8[cn[..., 0], cn[..., 1], cn[..., 2]] / 255.; n = s.n
        if grad is not None and liso > 0:  # la forma redonda de verdad, sacada de que tan lleno esta alrededor
            q = np.clip(s.celda // 2, 0, np.array(grad[0].shape) - 1); ns = -np.stack([gk[q[..., 0], q[..., 1], q[..., 2]] for gk in grad], -1)
            ns = ns / np.maximum(np.linalg.norm(ns, axis=-1, keepdims=True), 1e-6); n = s.n * (1 - liso) + ns * liso; n = n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-6)
        s.ns = n; ndl = np.clip(n @ L, 0, 1); nz = n[..., 2]
        if grad is not None and liso > 0:  # la sombra se pregunta en varios puntos: sin esto los escalones se sombrean solos a cuadros
            lit = lit * cerca
            for d_ in (2.2, 4.0):
                q = np.clip(np.round(s.celda + .5 + n * d_ + L * d_ * .6).astype(int), 0, dims - 1); lit = lit + sombra8[q[..., 0], q[..., 1], q[..., 2]] / 255. * (1 - cerca) / 2
        k = np.where(nz > 0, cielo[1] + (cielo[2] - cielo[1]) * nz, cielo[1] + (cielo[0] - cielo[1]) * -nz); o = np.ones(s.hay.shape)
        for d, f, lejos in ((dens, ao, 2), (dens2, ao2, 5)):
            if d is None: continue
            q = np.clip((s.celda + s.n.astype(int) * lejos) // 2, 0, np.array(d.shape) - 1); v = d[q[..., 0], q[..., 1], q[..., 2]]; o *= 1 - np.clip((v - .12) * f * 1.6, 0, .85)
        s.directa = ndl * lit; s.ao = o; return amb * k * o + sol * s.directa
    def grano(s, fino=True):
        """Un numero al azar por cubito (y por cuadro de textura si el cubito se ve grande)."""
        c = s.celda; a = _hash(c[..., 0], c[..., 1], c[..., 2])
        if not fino: return a
        px = s.cam.foco / np.maximum(s.z, 1e-3); k = np.where(px > 7, 4, np.where(px > 3.5, 2, 1)); q = np.floor((s.p + s.n * -.01) * k[..., None]).astype(np.int64)
        b = _hash(q[..., 0], q[..., 1], q[..., 2] + 7); return np.where(k > 1, a * .45 + b * .55, a)
    def contorno(s, salto=.06, grupos=None):
        """Donde un cuerpo tapa a otro mas lejano (o al cielo)."""
        t = np.where(s.hay, s.t, 1e6); b = np.zeros(s.hay.shape, bool)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            t2 = np.roll(t, (dy, dx), (0, 1)); q = (t2 - t) > salto * t
            if grupos is not None: g2 = np.roll(grupos, (dy, dx), (0, 1)); q |= (g2 != grupos) & (t2 >= t)
            b |= q
        b[0], b[-1], b[:, 0], b[:, -1] = False, False, False, False; return b & s.hay

def tonos(v, ramp, grano=None, jit=.0, tr=.9, trama=None):
    """Pasa la luz (0 a 1) a uno de los tonos de la rampa, con trama de tablero entre tono y tono."""
    n = len(ramp); x = np.clip(v, 0, 1) * (n - 1) + (trama_de(*v.shape) if trama is None else trama) * tr
    if grano is not None: x = x + (grano - .5) * jit
    return ramp[np.clip(np.round(x), 0, n - 1).astype(int)]
def escalones(t, n, tr=.9):
    return np.clip(np.round(np.clip(t, 0, 1) * n + trama_de(*t.shape) * tr) / n, 0, 1)
def degrada(t, colores, paradas=None):
    c = np.array(colores, float) / 255; n = len(c) - 1; t = np.clip(t, 0, 1)
    if paradas is not None: t = np.interp(t, paradas, np.linspace(0, 1, len(c)))
    x = t * n; i = np.minimum(x.astype(int), n - 1); f = (x - i)[..., None]; return c[i] * (1 - f) + c[i + 1] * f
def difumina(a, r):
    for _ in range(2):
        for eje in (0, 1):
            c = np.cumsum(np.pad(a, [(r + 1, r) if e == eje else (0, 0) for e in range(a.ndim)], mode='edge'), eje, dtype=float); n = a.shape[eje]; i = np.arange(n)
            a = (np.take(c, i + 2 * r + 1, eje) - np.take(c, i, eje)) / (2 * r + 1)
    return a
def brillo(img, luz, fuerza=.9, radios=(2, 5, 12), pasos=16):
    """Resplandor a escalones alrededor de lo que brilla (`luz` = imagen de lo que emite)."""
    s = sum(difumina(luz, r) for r in radios) / len(radios); s = np.round(s * fuerza * pasos + trama_de(*img.shape[:2])[..., None] * .6) / pasos; return 1 - (1 - img) * (1 - np.clip(s, 0, 1))
def sobre(fondo, img, a):
    a = a[..., None] if a.ndim == 2 else a; return fondo * (1 - a) + img * a
def guarda(img, archivo, k=4):
    im = Image.fromarray((np.clip(img, 0, 1) * 255 + .5).astype(np.uint8)); im.resize((im.width * k, im.height * k), Image.NEAREST).save(archivo); return im
def vistas(img, base):
    """Para revisar: tamano completo, 480 x 270 y miniatura de 160 x 90."""
    im = guarda(img, base + '.png'); im.save(base + '_480.png'); im.resize((160, 90), Image.LANCZOS).save(base + '_160.png')
def sello(img, filas, pal, x, y, espejo=False):
    """Pega un dibujito hecho con letras (una letra = un color de `pal`; '.' = nada). (x, y) = esquina de arriba a la izquierda."""
    for j, f in enumerate(filas):
        f = f[::-1] if espejo else f
        for i, ch in enumerate(f):
            if ch != '.' and 0 <= y + j < img.shape[0] and 0 <= x + i < img.shape[1]: img[y + j, x + i] = np.asarray(pal[ch], float) / 255 if max(pal[ch]) > 1 else pal[ch]
    return img
def luz_lisa(f, h, S8, L, amb=.30, sol=1.5, arriba=.08, x0=0, y0=0):
    """Luz para un terreno de alturas h[x, y]: usa la forma lisa de la loma (no los escalones) y pregunta la sombra un poco arriba del suelo."""
    L = np.asarray(L, float); L = L / np.linalg.norm(L); NX, NY = h.shape; NZ = S8.shape[2]
    hs = difumina(h, 2); gx, gy = np.gradient(hs); nh = np.stack([-gx, -gy, np.ones_like(hs)], -1); nh /= np.linalg.norm(nh, axis=-1, keepdims=True)
    cx, cy = np.clip(f.celda[..., 0] - x0, 0, NX - 1), np.clip(f.celda[..., 1] - y0, 0, NY - 1); zs = hs[cx, cy]; som = np.zeros(cx.shape)
    for dx_, dy_, dz_ in ((0, 0, 2), (0, 0, 5), (3, 0, 3), (-3, 0, 3), (0, 3, 3), (0, -3, 3)):
        som += S8[np.clip(cx + dx_ + x0, 0, S8.shape[0] - 1), np.clip(cy + dy_ + y0, 0, S8.shape[1] - 1), np.clip((zs + dz_).astype(int), 0, NZ - 1)] / 255. / 6
    return amb + arriba * nh[cx, cy, 2] + sol * np.clip(nh[cx, cy] @ L, 0, 1) * som, som
def prisma(U, V, W, radio, alto, lados=6, giro=0., punta=.25, corte=(0, 0)):
    """Un cristal: columna de `lados` caras que se adelgaza hacia arriba y termina en un corte inclinado."""
    r = radio * (1 - punta * np.clip(W / alto, 0, 1)); d = np.full(U.shape, -1e9)
    for k in range(lados): a = giro + k * 2 * math.pi / lados; d = np.maximum(d, U * math.cos(a) + V * math.sin(a))
    return (d < r) & (W >= -2) & (W < alto + U * corte[0] + V * corte[1])
def ejes_inclinados(incl_x=0., incl_y=0.):
    """Ejes de un cuerpo parado que se ladea: incl_x lo inclina hacia +x, incl_y hacia +y (grados)."""
    a, b = math.radians(incl_x), math.radians(incl_y); w = np.array([math.sin(a), math.sin(b), math.cos(a) * math.cos(b)]); w /= np.linalg.norm(w)
    u = np.cross((0, 1, 0), w); u /= np.linalg.norm(u); v = np.cross(w, u); return [u, v, w]
