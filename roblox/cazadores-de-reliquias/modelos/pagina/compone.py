# Fondo, resplandor y retoque de cada opción. Uso: compone.py <cual>
import sys
from pathlib import Path
from pixel import *
SALE = Path(__file__).resolve().parents[4] / '.herramientas/pagina'; cual = sys.argv[1]; r = np.load(SALE / f'{cual}.npz'); H = r['color'].shape[0]; y, x = np.mgrid[0:H, 0:H] / H
R = np.random.default_rng(7)
def rayos(cx, cy, n, sem=1, abre=1.0):  # luz que baja del agua
    a = np.arctan2(x - cx, y - cy); k = np.random.default_rng(sem).uniform(0, 1, 64); i = ((a / abre + 1.6) * n).astype(int) % 64; return k[i]
def motas(o, n, colores, lados=(1, 2, 3), sem=3, y0=0, y1=1, donde=None):
    q = np.random.default_rng(sem)
    for _ in range(n):
        l = int(q.choice(lados)); X, Y = int(q.uniform(0, H - l)), int(q.uniform(y0, y1) * (H - l)); c = np.array(colores[q.integers(len(colores))]) / 255.
        if donde is None or not donde[Y:Y + l, X:X + l].any(): o[Y:Y + l, X:X + l] = c
    return o
if cual.startswith('lev'):
    img, a, l = cuerpo(r, 1.15, 1.18, contorno=.10)
    d = np.hypot((x - .40) * .9, y - .12); f = degrada(trama(np.clip(d * .98 - rayos(.55, -.35, 9, 5) * .10, 0, 1), 16), [(214, 255, 250), (128, 240, 246), (52, 196, 232), (24, 132, 206), (18, 74, 156)])
    f = motas(f, 60, [(200, 255, 255), (130, 236, 250)], (1, 2, 2, 3, 4), 11, .1, 1)
    img = orilla_de_luz(img, a, (150, 246, 255), (1, -1), .75, 2); o = brillo(sobre(f, img, a), l, .75); o = motas(o, 14, [(220, 255, 255)], (2, 3), 21, .3, 1)
elif cual in ('caz', 'par'):
    img, a, l = cuerpo(r, 1.08, 1.16, contorno=.10, blanco=.12)
    d = np.hypot(x - .42, y - .42); f = degrada(trama(np.clip(d * 1.15 - rayos(.42, .42, 7, 9) * .10, 0, 1), 16), [(150, 240, 250), (60, 176, 232), (32, 98, 196), (26, 48, 134), (18, 22, 84)])
    f = motas(f, 40, [(255, 210, 110), (255, 160, 60)], (1, 2, 3), 5, 0, 1); img = orilla_de_luz(img, a, (130, 230, 255), (1, -1), .7, 1); o = brillo(sobre(f, img, a), l, .55)
else:
    img, a, l = cuerpo(r, 1.12, 1.16, contorno=.10, blanco=.25)
    d = np.hypot(x - .50, y - .40); f = degrada(trama(np.clip(d * 1.25, 0, 1), 16), [(196, 130, 250), (140, 86, 226), (92, 52, 180), (54, 32, 124), (30, 20, 80)])
    f = motas(f, 26, [(220, 190, 255), (255, 236, 200), (170, 130, 240)], (1, 1, 2, 2), 17, 0, 1)
    lu = np.hypot(x - .47, y - .40) < .37; lf = degrada(trama(np.clip((x - .1 + y) * .7, 0, 1), 10), [(255, 252, 226), (252, 232, 196), (236, 200, 210)])
    for cx, cy, g in ((.22, .30, .040), (.30, .52, .055), (.36, .16, .030), (.60, .10, .036), (.18, .44, .022), (.42, .64, .034)):  # los cráteres, a cuadritos
        q = (np.abs(np.floor((x - cx) * 64) / 64) < g) & (np.abs(np.floor((y - cy) * 64) / 64) < g * .8) & ~((np.abs(x - cx) > g * .7) & (np.abs(y - cy) > g * .5)); lf = np.where(q[..., None], lf * np.array([.95, .92, .95]), lf)
    f = np.where(lu[..., None], lf, f); a_l = lu & ~(np.hypot(x - .47, y - .40) < .355); f = np.where(a_l[..., None], np.clip(f * 1.03, 0, 1), f)
    img = orilla_de_luz(img, a, (240, 200, 255), (1, -1), .7, 1); o = brillo(sobre(f, img, a), l, .55)
agranda(o, 512 // H).save(SALE / f'{cual}.png')
