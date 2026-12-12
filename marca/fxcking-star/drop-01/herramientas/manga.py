"""Boceto: sudadera sin capucha (crewneck) - estrella que cae por la manga y se apaga.

Genera un SVG con: la prenda completa (ubicacion) y tres finales para el puno:
A estrella del logo, B estrella partida en dos, C estrella rota en pedazos.
Uso: python3 -I manga.py <salida.svg> <pylib>
"""
import math
import random
import sys

sys.path.insert(0, sys.argv[2])
from shapely import affinity  # noqa: E402
from shapely.geometry import LineString, Polygon  # noqa: E402
from shapely.ops import split  # noqa: E402

GRAFITO = "#2B3038"
GRAFITO_OSC = "#22262D"
PLATA = "#C3C8CD"
ACERO = "#6B7580"
NIEBLA = "#D6DBE0"
FONDO = "#0B0D10"
PX_CM = 11.0  # escala de los paneles de manga

# Estrella del logo (subtrazo de kit/simbolo.svg)
LOGO_STAR = [(140.6, 110.7), (176.4, 112.3), (148.3, 134.6), (157.9, 169.2), (128.0, 149.4),
             (98.1, 169.2), (107.7, 134.6), (79.6, 112.3), (115.4, 110.7), (128.0, 77.1)]


def logo_star(cx, cy, size):
    p = Polygon(LOGO_STAR)
    minx, miny, maxx, maxy = p.bounds
    s = size / (maxx - minx)
    c = p.centroid
    p = affinity.translate(p, -c.x, -c.y)
    p = affinity.scale(p, s, s, origin=(0, 0))
    return affinity.translate(p, cx, cy)


def d_of(geom):
    polys = [geom] if geom.geom_type == "Polygon" else list(geom.geoms)
    out = []
    for g in polys:
        for ring in [g.exterior, *g.interiors]:
            pts = list(ring.coords)[:-1]
            out.append("M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z")
    return " ".join(out)


def bezier(p0, p1, p2, t):
    a = (1 - t) ** 2
    b = 2 * (1 - t) * t
    c = t * t
    return (a * p0[0] + b * p1[0] + c * p2[0], a * p0[1] + b * p1[1] + c * p2[1])


def trail(p0, p1, p2, scale=1.0, seed=7):
    """Estela que se apaga: satin solido -> trazos cortados -> puntos sueltos."""
    rnd = random.Random(seed)
    els = []
    n = 400
    pts = [bezier(p0, p1, p2, i / n) for i in range(n + 1)]
    # 1) tramo solido que se adelgaza (0 - 0.42)
    end1 = int(n * 0.42)
    left, right = [], []
    for i in range(end1 + 1):
        t = i / end1
        w = (0.75 - 0.45 * t) * PX_CM * scale / 2  # 7.5 mm -> 3 mm
        w *= min(1.0, 0.15 + t * 6)  # punta afilada arriba
        x0, y0 = pts[max(i - 1, 0)]
        x1, y1 = pts[min(i + 1, n)]
        dx, dy = x1 - x0, y1 - y0
        ln = math.hypot(dx, dy) or 1
        nx, ny = -dy / ln, dx / ln
        x, y = pts[i]
        left.append((x + nx * w, y + ny * w))
        right.append((x - nx * w, y - ny * w))
    poly = left + right[::-1]
    els.append(f'<path d="M{" L".join(f"{x:.1f} {y:.1f}" for x, y in poly)} Z" fill="{PLATA}"/>')
    # 2) trazos cada vez mas cortos y separados (0.45 - 0.72)
    t = 0.44
    k = 0
    while t < 0.7:
        f = (t - 0.44) / 0.26
        seg = (0.055 - 0.04 * f)
        gap = 0.012 + 0.02 * f
        a, b = int(t * n), int(min(t + seg, 0.7) * n)
        d = "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts[a:b + 1])
        col = PLATA if f < 0.5 else ACERO
        w = (0.28 - 0.12 * f) * PX_CM * scale
        els.append(f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w:.2f}" stroke-linecap="round"/>')
        t += seg + gap
        k += 1
    # 3) puntos que se dispersan (0.75 - 0.9)
    t = 0.73
    while t < 0.95:
        f = (t - 0.73) / 0.22
        x, y = bezier(p0, p1, p2, t)
        jit = 0.35 * PX_CM * scale * f
        x += rnd.uniform(-jit, jit)
        y += rnd.uniform(-jit * 0.5, jit * 0.5)
        r = (0.17 - 0.07 * f) * PX_CM * scale  # 3.4 mm -> 2 mm de diametro
        els.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.2f}" fill="{ACERO}"/>')
        t += 0.02 + 0.028 * f
    return "\n".join(els)


def end_star_A(cx, cy, size):
    return f'<path d="{d_of(logo_star(cx, cy, size))}" fill="{PLATA}"/>'


def end_star_B(cx, cy, size):
    st = logo_star(cx, cy, size)
    ang = math.radians(-62)
    L = size
    cut = LineString([(cx - L * math.cos(ang), cy - L * math.sin(ang)),
                      (cx + L * math.cos(ang), cy + L * math.sin(ang))])
    parts = sorted(split(st, cut).geoms, key=lambda g: g.centroid.x)
    gap = 0.3 * PX_CM
    a = affinity.rotate(affinity.translate(parts[0], -gap, -gap * 0.3), 4, origin=(cx, cy))
    b = affinity.rotate(affinity.translate(parts[1], gap, gap * 1.8), -12, origin=(cx, cy))
    return (f'<path d="{d_of(a)}" fill="{PLATA}"/>'
            f'<path d="{d_of(b)}" fill="{PLATA}"/>')


def end_star_C(cx, cy, size):
    st = logo_star(cx, cy, size)
    cuts = [((-1.0, -0.15), (1.0, 0.25)), ((-0.25, -1.0), (0.2, 1.0)), ((0.15, -1.0), (1.0, 0.7))]
    pieces = [st]
    for (ax, ay), (bx, by) in cuts:
        ln = LineString([(cx + ax * size, cy + ay * size), (cx + bx * size, cy + by * size)])
        nxt = []
        for p in pieces:
            nxt.extend(split(p, ln).geoms)
        pieces = nxt
    out = []
    for p in pieces:
        if p.area < 4:
            continue
        c = p.centroid
        vx, vy = c.x - cx, c.y - cy
        ln = math.hypot(vx, vy) or 1
        push = 0.4 * PX_CM
        drop = 0.6 * PX_CM * max(0, vy / ln + 0.3)
        q = affinity.translate(p, vx / ln * push, vy / ln * push + drop)
        q = affinity.rotate(q, (vx / ln) * 8, origin="centroid")
        out.append(f'<path d="{d_of(q)}" fill="{PLATA}"/>')
    return "".join(out)


def sleeve_panel(ox, oy, label, title, ender, note):
    """Manga extendida, vista por fuera. 60 cm de largo + puno 6 cm."""
    H = 60 * PX_CM
    top_w = 26 * PX_CM
    bot_w = 14 * PX_CM
    cuff = 6 * PX_CM
    cx = ox + top_w / 2
    tl, tr = (ox, oy), (ox + top_w, oy)
    bl, br = (cx - bot_w / 2, oy + H), (cx + bot_w / 2, oy + H)
    s = []
    s.append(f'<path d="M{tl[0]} {tl[1]} Q{cx} {oy - 2.2 * PX_CM} {tr[0]} {tr[1]} L{br[0]} {br[1]} '
             f'L{bl[0]} {bl[1]} Z" fill="{GRAFITO}" stroke="#3A404A" stroke-width="1.5"/>')
    # puno de resorte
    s.append(f'<rect x="{bl[0] + 2}" y="{oy + H}" width="{bot_w - 4}" height="{cuff}" rx="3" fill="{GRAFITO_OSC}" '
             f'stroke="#3A404A" stroke-width="1.5"/>')
    for i in range(1, 16):
        x = bl[0] + 2 + (bot_w - 4) * i / 16
        s.append(f'<line x1="{x:.1f}" y1="{oy + H + 3}" x2="{x:.1f}" y2="{oy + H + cuff - 3}" '
                 f'stroke="#30353D" stroke-width="1"/>')
    # costura del hombro (linea punteada)
    s.append(f'<path d="M{tl[0]} {tl[1]} Q{cx} {oy - 2.2 * PX_CM} {tr[0]} {tr[1]}" fill="none" '
             f'stroke="#4A515C" stroke-width="1.2" stroke-dasharray="4 4"/>')
    # estela: empieza 8 cm bajo el hombro, termina 3 cm arriba del puno
    p0 = (cx - 7.5 * PX_CM, oy + 8 * PX_CM)
    p1 = (cx + 5.5 * PX_CM, oy + 30 * PX_CM)
    star_y = oy + H - 3 * PX_CM - 2.2 * PX_CM
    p2 = (cx + 0.8 * PX_CM, star_y - 3.2 * PX_CM)
    s.append(trail(p0, p1, p2))
    s.append(ender(cx + 0.8 * PX_CM, star_y, 5 * PX_CM))
    # cotas
    xr = ox + top_w + 22
    s.append(f'<g stroke="{ACERO}" stroke-width="1" fill="none">'
             f'<line x1="{xr}" y1="{oy}" x2="{xr}" y2="{p0[1]}"/>'
             f'<line x1="{xr - 5}" y1="{oy}" x2="{xr + 5}" y2="{oy}"/>'
             f'<line x1="{xr - 5}" y1="{p0[1]}" x2="{xr + 5}" y2="{p0[1]}"/>'
             f'<line x1="{xr}" y1="{star_y + 2.2 * PX_CM}" x2="{xr}" y2="{oy + H}"/>'
             f'<line x1="{xr - 5}" y1="{star_y + 2.2 * PX_CM}" x2="{xr + 5}" y2="{star_y + 2.2 * PX_CM}"/>'
             f'<line x1="{xr - 5}" y1="{oy + H}" x2="{xr + 5}" y2="{oy + H}"/></g>')
    s.append(f'<text x="{xr + 8}" y="{(oy + p0[1]) / 2 + 4}" class="cota">8 cm</text>')
    s.append(f'<text x="{xr + 8}" y="{oy + H - 1.0 * PX_CM}" class="cota">3 cm</text>')
    s.append(f'<text x="{xr + 8}" y="{oy + H + cuff / 2 + 4}" class="cota">puño</text>')
    # titulos
    s.append(f'<text x="{ox}" y="{oy - 62}" class="letra">{label}</text>')
    s.append(f'<text x="{ox + 34}" y="{oy - 62}" class="tit">{title}</text>')
    s.append(f'<text x="{ox}" y="{oy - 40}" class="nota">{note}</text>')
    return "\n".join(s)


def crewneck(ox, oy, w):
    """Vista de frente de la sudadera oversize con la estela en la manga izquierda (del que la usa)."""
    k = w / 100.0
    P = lambda x, y: f"{ox + x * k:.1f} {oy + y * k:.1f}"  # noqa: E731
    body = (f'M{P(30, 6)} Q{P(50, 13)} {P(70, 6)} L{P(84, 10)} L{P(100, 58)} L{P(88, 62)} L{P(80, 36)} '
            f'L{P(80, 92)} L{P(20, 92)} L{P(20, 36)} L{P(12, 62)} L{P(0, 58)} L{P(16, 10)} Z')
    s = [f'<path d="{body}" fill="{GRAFITO}" stroke="#3A404A" stroke-width="1.5" stroke-linejoin="round"/>']
    s.append(f'<path d="M{P(30, 6)} Q{P(50, 13)} {P(70, 6)} Q{P(50, 18)} {P(30, 6)} Z" fill="{GRAFITO_OSC}" '
             f'stroke="#3A404A" stroke-width="1.2"/>')
    s.append(f'<path d="M{P(20, 86)} L{P(80, 86)}" stroke="#3A404A" stroke-width="1.2"/>')
    s.append(f'<path d="M{P(0, 58)} L{P(12, 62)} M{P(100, 58)} L{P(88, 62)}" stroke="#3A404A" stroke-width="1.2"/>')
    s.append(f'<path d="M{P(2.5, 53)} L{P(14, 57.5)} M{P(97.5, 53)} L{P(86, 57.5)}" stroke="#3A404A" '
             f'stroke-width="1" stroke-dasharray="3 3"/>')
    # estela pequena en la manga derecha del dibujo (= izquierda de quien la usa)
    p0, p1, p2 = (84.5, 16), (93.5, 32), (93.2, 47)
    pts = [bezier(p0, p1, p2, i / 40) for i in range(17)]
    s.append(f'<path d="M{" L".join(P(x, y) for x, y in pts)}" fill="none" stroke="{PLATA}" '
             f'stroke-width="{1.3 * k:.2f}" stroke-linecap="round"/>')
    for i in range(18, 39, 3):
        x, y = bezier(p0, p1, p2, i / 40)
        s.append(f'<circle cx="{ox + x * k:.1f}" cy="{oy + y * k:.1f}" r="{0.45 * k:.2f}" fill="{ACERO}"/>')
    st = logo_star(ox + 93.6 * k, oy + 50.3 * k, 3.4 * k)
    s.append(f'<path d="{d_of(st)}" fill="{PLATA}"/>')
    s.append(f'<text x="{ox + 50 * k:.1f}" y="{oy + 101 * k:.1f}" text-anchor="middle" class="nota">'
             f'Frente · Grafito · la estrella va en la manga izquierda</text>')
    return "\n".join(s)


def main(out):
    W, H = 1800, 1120
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">',
             '<style>'
             '.tit{font:600 20px Inter, sans-serif;fill:#D6DBE0}'
             '.letra{font:28px "Pirata One", serif;fill:#C3C8CD}'
             '.nota{font:15px Inter, sans-serif;fill:#8A939D}'
             '.cota{font:13px Inter, sans-serif;fill:#8A939D}'
             '.h1{font:44px "Pirata One", serif;fill:#D6DBE0}'
             '.sub{font:17px Inter, sans-serif;fill:#8A939D}'
             '.txt{font:15px Inter, sans-serif;fill:#B8BFC6}'
             '</style>',
             f'<rect width="{W}" height="{H}" fill="{FONDO}"/>',
             '<text x="60" y="84" class="h1">Sudadera sin capucha · La estrella que cae</text>',
             '<text x="60" y="116" class="sub">Drop 01 · Línea Silencio · Grafito · bordado en plata que se apaga '
             'hacia acero · boceto para elegir el final</text>']
    parts.append(crewneck(60, 190, 400))
    # notas tecnicas bajo la prenda
    notas = [
        "Idea: la estrella cae por la manga y se va apagando…",
        "pero al llegar al puño sigue ahí. Stars never fade.",
        "",
        "Cómo se borda el desvanecido:",
        "1. Arriba: relleno satinado de 7.5 mm que se adelgaza a 3 mm.",
        "2. Centro: trazos cortados, cada vez más cortos (puntada corrida).",
        "3. Abajo: puntos sueltos de 3.4 mm a 2 mm, hilo plata → acero.",
        "4. Final: la estrella de 5 cm, satinado plata.",
        "",
        "Largo de la estela: unos 45 cm.",
        "Se borda con la manga abierta, antes de coserla.",
        "El bordado termina 3 cm arriba del puño: el resorte",
        "se estira y deformaría la estrella.",
    ]
    for i, t in enumerate(notas):
        parts.append(f'<text x="60" y="{640 + i * 26}" class="txt">{t}</text>')
    x0 = 560
    for i, (lab, tit, fn, nota) in enumerate([
        ("A", "Estrella del logo", end_star_A, "La misma estrella de la X que brilla."),
        ("B", "Estrella partida", end_star_B, "Rota en dos, las mitades se separan."),
        ("C", "Estrella en pedazos", end_star_C, "Se rompe en piezas que caen."),
    ]):
        parts.append(sleeve_panel(x0 + i * 410, 230, lab, tit, fn, nota))
    parts.append('</svg>')
    with open(out, "w") as f:
        f.write("\n".join(parts))


if __name__ == "__main__":
    main(sys.argv[1])
