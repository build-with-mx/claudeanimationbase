# Termina la foto como pixel art: contorno oscuro, orillas con luz, tonos contados y resplandor a cuadritos.
import numpy as np
from PIL import Image
def lin(c):
    c = np.asarray(c, float) / 255; return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def corre(a, dx, dy):
    b = np.roll(a, (dy, dx), (0, 1)).copy()
    if dy > 0: b[:dy] = a[:1] if a.ndim == 2 else a[:1]
    if dy < 0: b[dy:] = a[-1:]
    if dx > 0: b[:, :dx] = a[:, :1]
    if dx < 0: b[:, dx:] = a[:, -1:]
    return b
def tono(c, exp=1.0, sat=1.12):  # de lineal a pantalla, sin quemar el color
    x = np.maximum(c * exp, 0); y = x * (2.51 * x + .03) / (x * (2.43 * x + .59) + .14); y = np.clip(y, 0, 1) ** (1 / 2.2)
    g = (y * [.3, .59, .11]).sum(-1, keepdims=True); return np.clip(g + (y - g) * sat, 0, 1)
def vecinos(z, campo):  # posición de cada cuadrito frente a la cámara
    h, w = z.shape; f = h / 2 / np.tan(campo / 2); y, x = np.mgrid[0:h, 0:w]
    return np.stack([(x + .5 - w / 2) / f * z, -(y + .5 - h / 2) / f * z, -z], -1)
def orillas(img, r, contorno=.22, hueco=.62, filo=1.34, salto=.035, grupos=True):
    """Contorno donde un cuerpo tapa a otro; más claro donde sale una arista y más oscuro donde se mete."""
    a = r['color'][..., 3] > .5; z = np.where(a, r['lejos'][..., 0], 1e4); n = r['normal'][..., :3] * 2 - 1; p = vecinos(z, float(r['campo']))
    g = np.round(r['numero'][..., 2] * 255) + (~a) * 99; k = np.ones(a.shape); borde = np.zeros(a.shape, bool); claro = np.zeros(a.shape); osc = np.zeros(a.shape)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        z2, n2, p2, g2 = corre(z, dx, dy), corre(n, dx, dy), corre(p, dx, dy), corre(g, dx, dy)
        lejos = z2 - z > salto * z
        borde |= lejos & ((g2 != g) if grupos else True)
        d = (n * n2).sum(-1); junto = np.abs(z2 - z) < salto * z
        conv = ((n - n2) * (p - p2)).sum(-1) > 0
        claro = np.maximum(claro, junto & (d < .6) & conv); osc = np.maximum(osc, (junto & (d < .6) & ~conv) | (lejos & (g2 == g)))
    suave = (np.round(r['numero'][..., 2] * 255) == 2); k = np.where(claro > 0, np.where(suave, 1 + (filo - 1) * .35, filo), k); k = np.where(osc > 0, np.where(suave, 1 - (1 - hueco) * .45, hueco), k); out = img * k[..., None]
    out = np.where(borde[..., None], img * contorno + np.array([.05, .03, .10]) * .6, out)
    return np.clip(out, 0, 1), borde & a, a
def tonos(img, n=6, trama=.5):  # cuenta los tonos, con trama de tablero entre uno y otro
    h, w = img.shape[:2]; b = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
    t = np.tile(b, (h // 4 + 1, w // 4 + 1))[:h, :w, None]; return np.clip(np.round(img * n + t * trama) / n, 0, 1)
def difumina(a, r):  # cajas repetidas: el resplandor sale cuadrado, como en la referencia
    for _ in range(2):
        for eje in (0, 1):
            c = np.cumsum(np.pad(a, [(r + 1, r) if e == eje else (0, 0) for e in range(a.ndim)], mode='edge'), eje, dtype=float); n = a.shape[eje]
            i = np.arange(n); a = (np.take(c, i + 2 * r + 1, eje) - np.take(c, i, eje)) / (2 * r + 1)
    return a
def resplandor(img, fuerza=.6, desde=.8, radios=(2, 6, 14), mascara=None):
    m = img.max(-1, keepdims=True); b = img * np.clip((m - desde) / (1 - desde), 0, 1)
    if mascara is not None: b = b * mascara[..., None]
    s = sum(difumina(b, r) for r in radios) / len(radios); s = np.round(s * 24) / 24
    return 1 - (1 - img) * (1 - np.clip(s * fuerza * 2, 0, 1))
def agranda(img, k): return Image.fromarray((np.clip(img, 0, 1) * 255 + .5).astype(np.uint8)).resize((img.shape[1] * k, img.shape[0] * k), Image.NEAREST)

def cuerpo(r, exp=1.0, sat=1.12, blanco=.35, **k):
    """La figura terminada: (imagen, dónde hay figura, lo que brilla ya en pantalla)."""
    l = r['luz'][..., :3]; m = l.max(-1) > .2; col = r['color'][..., :3]
    img = tono(col, exp, sat); g = np.clip(l, 0, 1) ** (1 / 2.2)
    d = m.astype(int); den = m & np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)  # el corazón, más blanco
    g = np.where(den[..., None], g + (1 - g) * blanco, g); img = np.where(m[..., None], g, img)
    img2, b, a = orillas(img, r, **k); img2 = np.where((m & ~b)[..., None], g, img2); return img2, a, np.where(m[..., None], g, 0)
def brillo(img, luz, fuerza=.9, radios=(2, 5, 12), pasos=24):
    s = sum(difumina(luz, r) for r in radios) / len(radios); s = np.round(s * pasos) / pasos; return 1 - (1 - img) * (1 - np.clip(s * fuerza, 0, 1))
def mezcla(c0, c1, t): return np.asarray(c0, float) / 255 * (1 - t[..., None]) + np.asarray(c1, float) / 255 * t[..., None]
def degrada(t, colores):  # varios colores, t de 0 a 1
    n = len(colores) - 1; x = np.clip(t, 0, 1) * n; i = np.minimum(x.astype(int), n - 1); c = np.array(colores, float) / 255; f = (x - i)[..., None]; return c[i] * (1 - f) + c[i + 1] * f
def trama(t, n):  # escalones con trama de tablero
    h, w = t.shape; b = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47; b = np.tile(b, (h // 4 + 1, w // 4 + 1))[:h, :w]; return np.clip(np.round(t * n + b * .9) / n, 0, 1)
def orilla_de_luz(img, a, color, lado=(1, -1), fuerza=.8, ancho=1):  # un filo de luz en la orilla de la figura, del lado de donde viene
    m = np.zeros(a.shape)
    for k in range(1, ancho + 1): m = np.maximum(m, (a & ~corre(a, -lado[0] * k, -lado[1] * k)) * (1 - (k - 1) / (ancho + 1)))
    return img + (np.asarray(color, float) / 255 - img) * (m * fuerza)[..., None]
def sobre(fondo, img, a): return np.where(a[..., None], img, fondo)
def chico(archivo, lados=(168, 112, 84)):
    im = Image.open(archivo).convert('RGB'); return [im.resize((l, l), Image.LANCZOS) for l in lados]
