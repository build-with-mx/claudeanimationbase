"""Construye los conceptos de logo de FXCKING STAR (SVG, negro sobre transparente).

Uso: python3 -I construir.py <carpeta-salida> <ruta-PirataOne.ttf> [<ruta-con-fonttools-y-shapely>]
La letra Pirata One (SIL OFL 1.1, Rodrigo Fuenzalida y Nicolás Massi) se convierte a trazos;
la X se reemplaza por una X dibujada a mano.
"""
import math, sys, os
if len(sys.argv) > 3: sys.path.insert(0, sys.argv[3])
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
from shapely.geometry import Polygon, MultiPolygon, Point
from shapely.ops import unary_union
from shapely import affinity

OUT, TTF = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)

# ---------- utilidades ----------
def star_pts(cx, cy, R, ratio, rot=-90):
    pts = []
    for i in range(10):
        a = math.radians(rot + i * 36)
        r = R if i % 2 == 0 else R * ratio
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts

def star(cx, cy, R, ratio=0.382, rot=-90):
    return Polygon(star_pts(cx, cy, R, ratio, rot))

def clean(geom, min_area=40):
    """Quita astillas y piezas diminutas que no se pueden bordar."""
    polys = [geom] if isinstance(geom, Polygon) else list(geom.geoms)
    keep = [p for p in polys if p.area >= min_area]
    return unary_union(keep).buffer(0.6, join_style=2).buffer(-0.6, join_style=2)

def to_d(geom, nd=1):
    polys = [geom] if isinstance(geom, Polygon) else list(geom.geoms)
    out = []
    for p in polys:
        for ring in [p.exterior, *p.interiors]:
            c = list(ring.coords)[:-1]
            out.append("M" + " L".join(f"{x:.{nd}f} {y:.{nd}f}" for x, y in c) + " Z")
    return " ".join(out)

def svg(d, w, h, title):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:.0f} {h:.0f}" role="img">'
            f'<title>{title}</title><path fill="#000" fill-rule="evenodd" d="{d}"/></svg>\n')

def save(name, geom, w, h, title):
    with open(os.path.join(OUT, name), "w") as f:
        f.write(svg(to_d(geom), w, h, title))

# ---------- letras de Pirata One a polígonos ----------
font = TTFont(TTF); gs = font.getGlyphSet(); cmap = font.getBestCmap()

def flatten(rec, steps=12):
    """Convierte las curvas cuadráticas/cúbicas de la letra en polígonos."""
    rings, cur, start = [], [], None
    def q(p0, p1, p2):
        return [((1-t)**2*p0[0]+2*(1-t)*t*p1[0]+t*t*p2[0], (1-t)**2*p0[1]+2*(1-t)*t*p1[1]+t*t*p2[1]) for t in [i/steps for i in range(1, steps+1)]]
    def c3(p0, p1, p2, p3):
        return [tuple((1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c+t**3*d for a, b, c, d in zip(p0, p1, p2, p3)) for t in [i/steps for i in range(1, steps+1)]]
    for op, args in rec.value:
        if op == "moveTo":
            cur = [args[0]]
        elif op == "lineTo":
            cur.append(args[0])
        elif op == "qCurveTo":
            pts = list(args); p0 = cur[-1]
            offs, end = pts[:-1], pts[-1]
            if end is None:
                end = ((offs[-1][0]+offs[0][0])/2, (offs[-1][1]+offs[0][1])/2)
            for i, o in enumerate(offs):
                e = end if i == len(offs)-1 else ((o[0]+offs[i+1][0])/2, (o[1]+offs[i+1][1])/2)
                cur += q(p0, o, e); p0 = e
        elif op == "curveTo":
            cur += c3(cur[-1], *args)
        elif op in ("closePath", "endPath"):
            if len(cur) > 2: rings.append(cur)
            cur = []
    # anillos exteriores e interiores por regla par-impar
    geom = Polygon()
    for r in rings:
        p = Polygon(r).buffer(0)
        geom = geom.symmetric_difference(p)
    return geom

def glyph(ch):
    g = cmap[ord(ch)]; pen = DecomposingRecordingPen(gs); gs[g].draw(pen)
    return flatten(pen), gs[g].width

CAP = 770  # altura de mayúsculas de Pirata One (unidades de 1000)

def custom_x(star_hole=False, thin_w=82, halo=26, star_r=172):
    """X gótica dibujada a mano: trazo grueso hacia abajo-derecha, trazo fino hacia abajo-izquierda,
    extremos cortados en bisel como pluma ancha."""
    W = 470
    thick = Polygon([(20, CAP), (165, CAP), (450, 0), (305, 0)])
    thin = Polygon([(450-thin_w, CAP), (450, CAP), (20+thin_w, 0), (20, 0)])
    g = unary_union([thick, thin])
    # biseles de pluma: corta la esquina exterior de cada extremo
    for tri in ([(20, CAP+1), (70, CAP+1), (20, CAP-60)], [(450, -1), (400, -1), (450, 60)],
                [(450, CAP+1), (450, CAP-40), (420, CAP+1)], [(20, -1), (20, 40), (50, -1)]):
        g = g.difference(Polygon(tri))
    if star_hole:
        cx, cy = 235, CAP/2
        s = star(cx, cy, star_r, 0.42, rot=90)        # y hacia arriba aquí: rot=90 apunta arriba al voltear
        g = g.difference(s.buffer(halo, join_style=2))
        g = clean(g, 900).buffer(-5, join_style=2).buffer(5, join_style=2).union(s)
    return g, W

def wordmark(text="FXCKING STAR", track=22, x_star=False):
    x, parts = 0, []
    for ch in text:
        if ch == " ":
            x += 190; continue
        if ch == "X":
            g, w = custom_x(x_star)
        else:
            g, w = glyph(ch)
        parts.append(affinity.translate(g, x, 0)); x += w + track
    g = unary_union(parts)
    g = affinity.scale(g, 1, -1, origin=(0, 0))       # y hacia abajo (SVG)
    minx, miny, maxx, maxy = g.bounds
    return affinity.translate(g, -minx, -miny), maxx - minx, maxy - miny

# ---------- símbolos (lienzo 256) ----------
C = 128
def concave_star(cx, cy, R, ratio, pull, steps=16):
    """Estrella de lados curvos hacia dentro (corte de joyería gótica)."""
    v = star_pts(cx, cy, R, ratio)
    pts = []
    for i in range(10):
        a, b = v[i], v[(i+1) % 10]
        mx, my = (a[0]+b[0])/2, (a[1]+b[1])/2
        ctl = (mx + (cx-mx)*pull, my + (cy-my)*pull)
        for k in range(steps):
            t_ = k/steps
            pts.append(((1-t_)**2*a[0]+2*(1-t_)*t_*ctl[0]+t_*t_*b[0], (1-t_)**2*a[1]+2*(1-t_)*t_*ctl[1]+t_*t_*b[1]))
    return Polygon(pts)

def facets(shape, cx, cy, R, ratio, gap):
    """Aristas talladas: un corte fino del centro hacia cada punta, que no llega al borde.
    La estrella se lee biselada, como una joya."""
    v = star_pts(cx, cy, R, ratio)
    cuts = []
    for i in range(0, 10, 2):
        x, y = v[i]; dx, dy = x-cx, y-cy; L = math.hypot(dx, dy)
        nx_, ny_ = -dy/L*gap, dx/L*gap
        a, b = 0.10, 0.62
        cuts.append(Polygon([(cx+dx*a+nx_, cy+dy*a+ny_), (cx+dx*b, cy+dy*b), (cx+dx*a-nx_, cy+dy*a-ny_)]))
    return clean(shape.difference(unary_union(cuts)), 200)

def concept_a():
    """Dije: estrella de lados curvos, afilada como joya, colgando de una argolla."""
    s = facets(concave_star(C, 152, 106, 0.40, 0.10), C, 152, 106, 0.40, 3)
    ring = Point(C, 32).buffer(21, 64).difference(Point(C, 32).buffer(11, 64))
    neck = Polygon([(C-6, 46), (C+6, 46), (C+6, 62), (C-6, 62)])
    return unary_union([s, ring, neck])

def concept_a_small():
    return concave_star(C, 138, 118, 0.40, 0.10)

def concept_b():
    """Estrella de cuchillas: cinco rombos de pluma gótica (el trazo con el que se escribe la letra)."""
    parts = []
    for i in range(5):
        a = math.radians(-90 + i*72)
        ux, uy = math.cos(a), math.sin(a); nx_, ny_ = -uy, ux
        r0, r1, rm, w = 30, 122, 56, 22
        cx, cy = C, 140
        parts.append(Polygon([(cx+ux*r0, cy+uy*r0), (cx+ux*rm+nx_*w, cy+uy*rm+ny_*w),
                              (cx+ux*r1, cy+uy*r1), (cx+ux*rm-nx_*w, cy+uy*rm-ny_*w)]))
    gem = Polygon(star_pts(C, 140, 20, 1.0)[::2])          # pentágono: la piedra del centro
    return unary_union(parts + [gem])

def concept_b_small():
    return unary_union([concept_b(), Polygon(star_pts(C, 140, 40, 1.0)[::2])])

def concept_c(**kw):
    """La X censurada se vuelve el símbolo: X gótica con una estrella en el cruce."""
    g, w = custom_x(star_hole=True, **kw)
    g = affinity.scale(g, 1, -1, origin=(0, 0))
    minx, miny, maxx, maxy = g.bounds
    s = 228 / (maxy - miny)
    g = affinity.scale(g, s, s, origin=(0, 0))
    minx, miny, maxx, maxy = g.bounds
    return affinity.translate(g, C - (minx+maxx)/2, C - (miny+maxy)/2)

if __name__ == "__main__":
    save("a-dije.svg", concept_a(), 256, 256, "FXCKING STAR - concepto A, Dije")
    save("a-dije-chico.svg", concept_a_small(), 256, 256, "FXCKING STAR - concepto A, version chica")
    save("b-cuchillas.svg", concept_b(), 256, 256, "FXCKING STAR - concepto B, Estrella de cuchillas")
    save("b-cuchillas-chico.svg", concept_b_small(), 256, 256, "FXCKING STAR - concepto B, version chica")
    save("c-x-estrella.svg", concept_c(), 256, 256, "FXCKING STAR - concepto C, X estrella")
    for name, xs in (("palabra.svg", False), ("palabra-x-estrella.svg", True)):
        g, w, h = wordmark(x_star=xs)
        s = 256 / h; g = affinity.scale(g, s, s, origin=(0, 0))
        save(name, g, w*s, 256, "FXCKING STAR - logotipo")
    g, w, h = wordmark("FXCKING STAR"); print("palabra", round(w), round(h))
