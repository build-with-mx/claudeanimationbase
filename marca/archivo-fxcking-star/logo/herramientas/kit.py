"""Kit del logo FXCKING STAR ("La X que brilla").

Uso: python3 -I kit.py <carpeta-kit> <ruta-PirataOne.ttf> <ruta-con-fonttools-y-shapely>
Escribe los SVG maestros en negro; los colores y los íconos se sacan con export_variants.py.
"""
import os, sys
sys.argv = [sys.argv[0], os.path.join(sys.argv[1], "_tmp"), sys.argv[2], sys.argv[3]]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import construir as c
from shapely import affinity
from shapely.ops import unary_union

KIT = os.path.dirname(c.OUT)

def fit(g, h):
    """Escala una figura a una altura y la pega al origen."""
    minx, miny, maxx, maxy = g.bounds
    s = h / (maxy - miny)
    g = affinity.scale(g, s, s, origin=(0, 0))
    minx, miny, *_ = g.bounds
    g = affinity.translate(g, -minx, -miny)
    return g, g.bounds[2], g.bounds[3]

def write(name, g, w, h, title, pad=0):
    g = affinity.translate(g, pad, pad)
    with open(os.path.join(KIT, name), "w") as f:
        f.write(c.svg(c.to_d(g), w + 2*pad, h + 2*pad, title))

# Símbolo: maestro y versión chica (trazo fino más grueso, aire más abierto, estrella más grande)
sym = c.concept_c()
sym_small = c.concept_c(thin_w=112, halo=40, star_r=190)
write("simbolo.svg", sym, 256, 256, "FXCKING STAR - simbolo")
write("simbolo-chico.svg", sym_small, 256, 256, "FXCKING STAR - simbolo para tamano chico")

# Logotipo (con la X que brilla)
word, ww, wh = c.wordmark(x_star=True)
word, ww, wh = fit(word, 160)
write("logotipo.svg", word, ww, wh, "FXCKING STAR - logotipo", pad=8)

# Símbolo recortado a su contorno
s_t, sw, sh = fit(sym, 240)

# Horizontal: símbolo 1.5 veces la altura del logotipo, separado por media estrella
gap = 70
hz = unary_union([s_t, affinity.translate(word, sw + gap, (sh - wh) / 2)])
write("horizontal.svg", hz, sw + gap + ww, sh, "FXCKING STAR - logo horizontal", pad=12)

# Apilado: símbolo arriba, logotipo abajo, centrados
st_s, ssw, ssh = fit(sym, 300)
w2, ww2, wh2 = fit(word, 120)
W = max(ssw, ww2)
ap = unary_union([affinity.translate(st_s, (W - ssw) / 2, 0), affinity.translate(w2, (W - ww2) / 2, ssh + 50)])
write("apilado.svg", ap, W, ssh + 50 + wh2, "FXCKING STAR - logo apilado", pad=12)
print("listo", KIT)
