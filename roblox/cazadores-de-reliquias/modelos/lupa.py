# python -I lupa.py EstNombre salida.png [cuadros 0,3,6] [aumento]: algunos cuadros de una estampa, grandes, sobre pasto y sobre noche
import glob, importlib, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, AQUI)
import numpy as np
from PIL import Image
import estampas_base as b
n, sal = sys.argv[1:3]
for f in sorted(glob.glob(os.path.join(AQUI, "estampas_*.py"))):  # sólo su familia
    m = os.path.basename(f)[:-3]
    if m != "estampas_base" and n.lower().startswith("est" + m[9:]): importlib.import_module(m)
cs = [x.imagen() for x in b.cuadros(n)]
cuales = [int(x) for x in sys.argv[3].split(",")] if len(sys.argv) > 3 else [0, 3, 6, 9, 12, 15]
k = int(sys.argv[4]) if len(sys.argv) > 4 else 5
cs = [cs[min(i, len(cs) - 1)] for i in cuales]
filas = []
for fondo in ((110, 150, 60), (18, 22, 40)):
    f = np.concatenate([np.where(c[..., 3:] > 0, c[..., :3], np.array(fondo, np.uint8)) for c in cs], 1)
    filas.append(f)
o = np.concatenate(filas, 0).repeat(k, 0).repeat(k, 1)
Image.fromarray(o.astype(np.uint8)).save(sal)
