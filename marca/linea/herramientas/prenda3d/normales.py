"""Mapa de normales para el .glb: el tejido waffle más el relieve del mapa de material (canalé, costuras, pespuntes).
Así el relieve que el visor calcula por su cuenta también se ve al abrir el .glb en Blender u otro programa.

Uso: python3 normales.py <material.png> <uv.json> <salida.jpg> [lado=2048]
"""
import sys, json, numpy as np
from PIL import Image
mat, uvj, out = sys.argv[1:4]; N = int(sys.argv[4]) if len(sys.argv) > 4 else 2048
mmuv = 1 / [i for i in json.load(open(uvj))['islands'] if i['name'] == 'Frente'][0]['scale']
M = np.asarray(Image.open(mat).convert('RGB').resize((N, N), Image.LANCZOS)).astype(np.float32) / 255
px, py = np.meshgrid(np.arange(N) + 0.5, np.arange(N) + 0.5)
mx = px / N * mmuv; my = (N - py) / N * mmuv                      # mm sobre la textura, igual que en el visor
def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def waffle(mx, my):                                              # la misma función que usa el visor
    ax = np.abs((mx / 3.2) % 1 - 0.5) * 2; ay = np.abs((my / 3.2) % 1 - 0.5) * 2
    return np.maximum(ss(0.30, 0.95, ax), ss(0.30, 0.95, ay))
h = 0.30 * waffle(mx, my) * M[..., 1] + (M[..., 0] - 0.5) * 2.6    # altura en mm
mmpx = mmuv / N
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * mmpx)         # pendiente hacia la derecha de la imagen
gy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) / (2 * mmpx)         # pendiente hacia arriba de la imagen
n = np.stack([-gx, -gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8)).save(out, quality=90, subsampling=0)
print('normales', out, N, 'px')
