"""Ilustracion realista: sudadera sin capucha con la estrella que da la vuelta a la manga.

Vista "flat lay" (prenda acostada, de frente) + acercamiento al puno.
Felpa, pliegues, costuras, resorte y bordado satinado dibujados puntada por puntada.
Uso: python3 -I sudadera_realista.py <salida.svg>
"""
import math
import random
import sys

S = 6.6           # px por cm en la vista general
CX = 640          # centro de la prenda
RND = random.Random(11)

TELA = "#2B3038"
NECK = [9.5]      # profundidad del cuello en cm (frente 9.5, espalda 3)
VIEW = ['frente']
LOGO_STAR = [(140.6, 110.7), (176.4, 112.3), (148.3, 134.6), (157.9, 169.2), (128.0, 149.4),
             (98.1, 169.2), (107.7, 134.6), (79.6, 112.3), (115.4, 110.7), (128.0, 77.1)]


# ---------- geometria basica ----------
def add(a, b):
    return (a[0] + b[0], a[1] + b[1])


def mul(a, k):
    return (a[0] * k, a[1] * k)


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def fmt(pts):
    return " L".join(f"{x:.2f} {y:.2f}" for x, y in pts)


def mirror(p):
    return (2 * CX - p[0], p[1])


ANG = math.radians(47)
D = (math.sin(ANG), math.cos(ANG))         # eje de la manga (hacia el puno)
N = (math.cos(ANG), -math.sin(ANG))        # perpendicular (hacia afuera)
BX = CX + 30 * S                           # orilla del cuerpo
SH_TOP = (BX + 6, 250.0)                   # hombro caido
SH_BOT = (BX - 6, 250.0 + 30 * S)          # axila
C0 = lerp(SH_TOP, SH_BOT, 0.5)
C1 = add(C0, mul(D, 58 * S))               # costura del puno
HALF_CUFF = 6.6 * S


def edge_out(u):
    base = lerp(SH_TOP, add(C1, mul(N, HALF_CUFF)), u)
    return add(base, mul(N, 7 * math.sin(math.pi * u)))


def edge_in(u):
    base = lerp(SH_BOT, add(C1, mul(N, -HALF_CUFF)), u)
    return add(base, mul(N, -4 * math.sin(math.pi * u)))


def sleeve_pt(u, v):
    """u 0 hombro -> 1 puno; v -1 lado de dentro -> +1 lado de afuera."""
    return lerp(edge_in(u), edge_out(u), (v + 1) / 2)


# ---------- prenda ----------
def body_path():
    hem_y = 245 + 70 * S
    x = BX
    neck_l, neck_r = (CX - 10.5 * S, 214.0), (CX + 10.5 * S, 214.0)
    pts = [f"M{neck_l[0]:.1f} {neck_l[1]:.1f}",
           f"Q{CX} {214 + NECK[0] * S:.1f} {neck_r[0]:.1f} {neck_r[1]:.1f}",
           f"L{SH_TOP[0]:.1f} {SH_TOP[1]:.1f}",
           f"L{SH_BOT[0]:.1f} {SH_BOT[1]:.1f}",
           f"Q{x + 2} {hem_y - 160:.1f} {x} {hem_y:.1f}",
           f"L{2 * CX - x} {hem_y:.1f}",
           f"Q{2 * CX - x - 2} {hem_y - 160:.1f} {2 * CX - SH_BOT[0]:.1f} {SH_BOT[1]:.1f}",
           f"L{2 * CX - SH_TOP[0]:.1f} {SH_TOP[1]:.1f} Z"]
    return " ".join(pts)


def sleeve_path(mir=False):
    n = 30
    outer = [edge_out(i / n) for i in range(n + 1)]
    inner = [edge_in(i / n) for i in range(n + 1)][::-1]
    pts = outer + inner
    if mir:
        pts = [mirror(p) for p in pts]
    return "M" + fmt(pts) + " Z"


def cuff_path(mir=False):
    a = add(C1, mul(N, HALF_CUFF - 2))
    b = add(C1, mul(N, -HALF_CUFF + 2))
    c = add(b, mul(D, 6.2 * S))
    d = add(a, mul(D, 6.2 * S))
    pts = [a, add(d, mul(N, -1.5)), add(c, mul(N, 1.5)), b]
    if mir:
        pts = [mirror(p) for p in pts]
    return pts


def rib_lines(a, b, d, c, count, cls):
    """Lineas de resorte entre la orilla a-b (arriba) y d-c (abajo)."""
    out = []
    for i in range(count + 1):
        t = i / count
        p = lerp(a, b, t)
        q = lerp(d, c, t)
        out.append(f'<line x1="{p[0]:.2f}" y1="{p[1]:.2f}" x2="{q[0]:.2f}" y2="{q[1]:.2f}" class="{cls}"/>')
    return out


def hem():
    hem_y = 245 + 70 * S
    top = hem_y - 7 * S
    x = BX
    out = [f'<path d="M{2 * CX - x - .5} {top:.1f} L{x + .5} {top:.1f} L{x} {hem_y + 2:.1f} '
           f'L{2 * CX - x} {hem_y + 2:.1f} Z" fill="url(#gRib)"/>']
    out += rib_lines((2 * CX - x, top), (x, top), (2 * CX - x, hem_y), (x, hem_y), 170, "rib")
    out.append(f'<line x1="{2 * CX - x}" y1="{top:.1f}" x2="{x}" y2="{top:.1f}" class="costura"/>')
    out.append(f'<line x1="{2 * CX - x}" y1="{top - 4:.1f}" x2="{x}" y2="{top - 4:.1f}" class="pespunte"/>')
    return out


def collar():
    # cuello redondo de resorte, 2.6 cm
    w = 2.6 * S
    out = []
    lx, rx, y = CX - 10.5 * S, CX + 10.5 * S, 214.0
    # interior (espalda vista por dentro del cuello)
    out.append(f'<path d="M{lx:.1f} {y:.1f} Q{CX} {y + NECK[0] * S:.1f} {rx:.1f} {y:.1f} Q{CX} {y - 4.5 * S:.1f} {lx:.1f} '
               f'{y:.1f} Z" fill="#1A1D22"/>')
    out.append(f'<path d="M{lx + 12:.1f} {y + 2:.1f} Q{CX} {y - 3.2 * S:.1f} {rx - 12:.1f} {y + 2:.1f}" '
               f'fill="none" stroke="#0E1013" stroke-width="5" filter="url(#blur3)" opacity=".8"/>')
    # banda de resorte
    outer_l, outer_r = (lx - w * 0.95, y - 2), (rx + w * 0.95, y - 2)
    band = (f'M{outer_l[0]:.1f} {outer_l[1]:.1f} Q{CX} {y + NECK[0] * S + w * 1.6:.1f} {outer_r[0]:.1f} {outer_r[1]:.1f} '
            f'L{rx:.1f} {y:.1f} Q{CX} {y + NECK[0] * S:.1f} {lx:.1f} {y:.1f} Z')
    out.append(f'<path d="{band}" fill="url(#gRibCollar)"/>')
    for i in range(141):
        t = i / 140

        def q(p0, p1, p2, t):
            return ((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
                    (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1])
        a = q((lx, y), (CX, y + NECK[0] * S), (rx, y), t)
        b = q(outer_l, (CX, y + NECK[0] * S + w * 1.6), outer_r, t)
        out.append(f'<line x1="{a[0]:.2f}" y1="{a[1]:.2f}" x2="{b[0]:.2f}" y2="{b[1]:.2f}" class="rib"/>')
    out.append(f'<path d="M{outer_l[0]:.1f} {outer_l[1]:.1f} Q{CX} {y + NECK[0] * S + w * 1.6:.1f} {outer_r[0]:.1f} '
               f'{outer_r[1]:.1f}" class="costura" fill="none"/>')
    out.append(f'<path d="M{outer_l[0] - 3:.1f} {outer_l[1] + 3:.1f} Q{CX} {y + NECK[0] * S + w * 1.6 + 5:.1f} '
               f'{outer_r[0] + 3:.1f} {outer_r[1] + 3:.1f}" class="pespunte" fill="none"/>')
    return out


def cuffs():
    out = []
    for mir in (False, True):
        a, d, c, b = cuff_path(mir)
        out.append(f'<path d="M{fmt([a, d, c, b])} Z" fill="url(#gRib)"/>')
        out += rib_lines(a, b, d, c, 34, "rib")
        out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" class="costura"/>')
    return out


def seams():
    out = []
    for mir in (False, True):
        m = mirror if mir else (lambda p: p)
        p0, p1 = m(SH_TOP), m(SH_BOT)
        c = m((SH_TOP[0] + 6, (SH_TOP[1] + SH_BOT[1]) / 2))
        out.append(f'<path d="M{p0[0]:.1f} {p0[1]:.1f} Q{c[0]:.1f} {c[1]:.1f} {p1[0]:.1f} {p1[1]:.1f}" '
                   f'class="costura" fill="none"/>')
        off = -4 if not mir else 4
        out.append(f'<path d="M{p0[0] + off:.1f} {p0[1] + 2:.1f} Q{c[0] + off:.1f} {c[1]:.1f} {p1[0] + off:.1f} '
                   f'{p1[1] - 2:.1f}" class="pespunte" fill="none"/>')
    return out


def folds():
    """Pliegues suaves: sombras y luces difuminadas."""
    sh, hi = [], []
    # manga derecha (la del bordado) y su espejo
    for mir in (False, True):
        m = mirror if mir else (lambda p: p)
        for (u0, v0, u1, v1, w) in [(0.08, -0.9, 0.35, 0.2, 10), (0.4, -0.95, 0.62, 0.4, 8),
                                    (0.7, -0.8, 0.86, 0.6, 7), (0.2, 0.9, 0.55, 0.65, 9)]:
            a, b = m(sleeve_pt(u0, v0)), m(sleeve_pt(u1, v1))
            mid = lerp(a, b, 0.5)
            sh.append(f'<path d="M{a[0]:.1f} {a[1]:.1f} Q{mid[0] + 8:.1f} {mid[1] - 6:.1f} {b[0]:.1f} {b[1]:.1f}" '
                      f'stroke-width="{w}"/>')
            hi.append(f'<path d="M{a[0] - 6:.1f} {a[1] - 7:.1f} Q{mid[0]:.1f} {mid[1] - 14:.1f} {b[0] - 6:.1f} '
                      f'{b[1] - 7:.1f}" stroke-width="{w * 0.6:.1f}"/>')
    # cuerpo
    for (x0, y0, x1, y1, w) in [(-17, 310, -14, 640, 22), (15, 330, 11, 660, 20), (27, 470, 25, 660, 14),
                                (-27, 480, -25, 650, 14)]:
        x0, x1 = CX + x0 * S, CX + x1 * S
        sh.append(f'<path d="M{x0} {y0} Q{(x0 + x1) / 2 + 10} {(y0 + y1) / 2} {x1} {y1}" stroke-width="{w}" '
                  f'opacity=".55"/>')
        hi.append(f'<path d="M{x0 + 14} {y0} Q{(x0 + x1) / 2 + 24} {(y0 + y1) / 2} {x1 + 14} {y1}" '
                  f'stroke-width="{w * 0.5:.1f}"/>')
    # arrugas bajo la axila
    for i in range(4):
        y = SH_BOT[1] + 4 + i * 10
        sh.append(f'<path d="M{BX - 4 - i * 3} {y} q-22 6 -40 {14 + i * 4}" stroke-width="4"/>')
        sh.append(f'<path d="M{2 * CX - BX + 4 + i * 3} {y} q22 6 40 {14 + i * 4}" stroke-width="4"/>')
    return (f'<g fill="none" stroke="#000" opacity=".34" filter="url(#blur7)" stroke-linecap="round">'
            f'{"".join(sh)}</g>'
            f'<g fill="none" stroke="#6E7785" opacity=".22" filter="url(#blur6)" stroke-linecap="round">'
            f'{"".join(hi)}</g>')


# ---------- bordado ----------
def satin_color(theta, base=0.0):
    """Brillo del hilo segun la direccion de la puntada (luz desde arriba a la izquierda)."""
    light = math.radians(-135)
    k = abs(math.cos(theta - light))
    k = 0.45 + 0.55 * k ** 1.6 + base
    k = max(0.25, min(1.08, k))
    r = round(150 * k + 40)
    g = round(155 * k + 42)
    b = round(160 * k + 46)
    return f"#{min(r, 255):02X}{min(g, 255):02X}{min(b, 255):02X}"


def spiral_state(t):
    """theta 60 -> -360 grados (vuelta y algo). Devuelve (u, v, visible)."""
    u = 0.0 + (0.85 - 0.0) * t
    th = 72 - 432 * t
    th = (th + 180) % 360 - 180
    vis = abs(th) <= 90
    return u, math.sin(math.radians(th)) * 0.97, vis, th


def ribbon(t0, t1, w_fn, n=260):
    """Satin a lo largo de la espiral entre t0 y t1 (solo partes visibles). w_fn(t) en px."""
    out = []
    pts, ts = [], []
    for i in range(n + 1):
        t = t0 + (t1 - t0) * i / n
        u, v, vis, _ = spiral_state(t)
        if vis:
            pts.append(sleeve_pt(u, v))
            ts.append(t)
    if len(pts) < 3:
        return ""
    L, R = [], []
    for i, p in enumerate(pts):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, len(pts) - 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dy) or 1
        nx, ny = -dy / ln, dx / ln
        w = w_fn(ts[i]) / 2
        L.append((p[0] + nx * w, p[1] + ny * w))
        R.append((p[0] - nx * w, p[1] - ny * w))
    shape = "M" + fmt(L + R[::-1]) + " Z"
    cid = f"rib{RND.randint(0, 10 ** 9)}"
    out.append(f'<clipPath id="{cid}"><path d="{shape}"/></clipPath>')
    out.append(f'<path d="{shape}" fill="#8F969D"/>')
    lines = []
    # puntadas: cada 0.55 px, cruzando la cinta en diagonal
    acc = 0.0
    for i in range(1, len(pts)):
        a, b = pts[i - 1], pts[i]
        seg = math.hypot(b[0] - a[0], b[1] - a[1])
        acc += seg
        while acc > 0.55:
            acc -= 0.55
            f = 1 - acc / seg if seg else 0
            p = lerp(a, b, f)
            dx, dy = b[0] - a[0], b[1] - a[1]
            ln = math.hypot(dx, dy) or 1
            tx, ty = dx / ln, dy / ln
            nx, ny = -ty, tx
            w = w_fn(ts[i]) / 2 + 1
            sk = 0.55  # inclinacion de la puntada
            p1 = (p[0] + nx * w + tx * w * sk, p[1] + ny * w + ty * w * sk)
            p2 = (p[0] - nx * w - tx * w * sk, p[1] - ny * w - ty * w * sk)
            th = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
            col = satin_color(th, RND.uniform(-0.08, 0.08))
            lines.append(f'<line x1="{p1[0]:.2f}" y1="{p1[1]:.2f}" x2="{p2[0]:.2f}" y2="{p2[1]:.2f}" '
                         f'stroke="{col}"/>')
    out.append(f'<g clip-path="url(#{cid})" stroke-width=".42">{"".join(lines)}</g>')
    # brillo central y borde
    out.append(f'<path d="{shape}" fill="url(#gSheen)" opacity=".35"/>')
    out.append(f'<path d="{shape}" fill="none" stroke="#6E757C" stroke-width=".35"/>')
    return "\n".join(out)


def dots(t0, t1):
    out = []
    t = t0
    while t < t1:
        f = (t - t0) / (t1 - t0)
        u, v, vis, _ = spiral_state(t)
        if vis:
            p = sleeve_pt(u, v)
            r = (0.17 - 0.07 * f) * S * 1.05
            out.append(f'<circle cx="{p[0]:.2f}" cy="{p[1]:.2f}" r="{r:.2f}" fill="url(#gDot)"/>')
            for k in (-1, 0, 1):
                out.append(f'<line x1="{p[0] - r * .8:.2f}" y1="{p[1] + k * r * .45 - r * .25:.2f}" '
                           f'x2="{p[0] + r * .8:.2f}" y2="{p[1] + k * r * .45 + r * .25:.2f}" '
                           f'stroke="#5B636C" stroke-width=".18" opacity=".7"/>')
        t += 0.012 + 0.016 * f
    return "".join(out)


def star(cx, cy, size, rot_deg):
    xs = [p[0] for p in LOGO_STAR]
    ys = [p[1] for p in LOGO_STAR]
    k = size / (max(xs) - min(xs))
    ox, oy = sum(xs) / 10, (min(ys) + max(ys)) / 2 + 2
    r = math.radians(rot_deg)
    pts = []
    for x, y in LOGO_STAR:
        x, y = (x - ox) * k, (y - oy) * k
        pts.append((cx + x * math.cos(r) - y * math.sin(r), cy + x * math.sin(r) + y * math.cos(r)))
    C = (cx, cy)
    out = [f'<path d="M{fmt(pts)} Z" fill="#7D848B"/>']
    for i in range(1, 10, 2):           # puntas en indices impares
        tip, a, b = pts[i], pts[i - 1], pts[(i + 1) % 10]
        spine = math.atan2(tip[1] - C[1], tip[0] - C[0])
        for half, (p, side) in enumerate(((a, -1), (b, 1))):
            cid = f"st{i}{half}{RND.randint(0, 10 ** 9)}"
            out.append(f'<clipPath id="{cid}"><path d="M{fmt([C, p, tip])} Z"/></clipPath>')
            lines = []
            ln = math.hypot(tip[0] - C[0], tip[1] - C[1])
            n = int(ln / 0.42)
            for j in range(n):
                q = lerp(C, tip, j / n)
                ang = spine + side * math.radians(62)   # puntada en "V" hacia la punta
                L = size * 0.45
                x2, y2 = q[0] + math.cos(ang) * L, q[1] + math.sin(ang) * L
                col = satin_color(ang, 0.04 if side < 0 else -0.02)
                lines.append(f'<line x1="{q[0]:.2f}" y1="{q[1]:.2f}" x2="{x2:.2f}" y2="{y2:.2f}" stroke="{col}"/>')
            out.append(f'<g clip-path="url(#{cid})" stroke-width=".36">{"".join(lines)}</g>')
    out.append(f'<path d="M{fmt(pts)} Z" fill="url(#gSheen)" opacity=".3"/>')
    out.append(f'<path d="M{fmt(pts)} Z" fill="none" stroke="#5E656C" stroke-width=".4"/>')
    # cordoncillo central de cada punta (la arista)
    for i in range(1, 10, 2):
        out.append(f'<line x1="{cx:.2f}" y1="{cy:.2f}" x2="{pts[i][0]:.2f}" y2="{pts[i][1]:.2f}" '
                   f'stroke="#6B7279" stroke-width=".35" opacity=".8"/>')
    return "".join(out)


def sparkle(cx, cy, R, rot, base=0.0):
    """Estrellita de 4 puntas tipo destello, bordada en satinado (puntada en V por punta)."""
    r0 = math.radians(rot)
    C = (cx, cy)
    tips = [(cx + R * math.cos(r0 + k * math.pi / 2 - math.pi / 2),
             cy + R * math.sin(r0 + k * math.pi / 2 - math.pi / 2)) for k in range(4)]

    def curve(i, n=10):
        p0, p2 = tips[i], tips[(i + 1) % 4]
        ang = r0 + i * math.pi / 2 - math.pi / 4
        c = (cx + 0.1 * R * math.cos(ang), cy + 0.1 * R * math.sin(ang))
        return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * c[0] + t * t * p2[0],
                 (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * c[1] + t * t * p2[1]) for t in (j / n for j in range(n + 1))]
    curves = [curve(i) for i in range(4)]
    outline = []
    for cv in curves:
        outline += cv[:-1]
    d = "M" + fmt(outline) + " Z"
    out = [f'<path d="{d}" fill="#80878E"/>']
    if R < 2.2:      # muy chica: solo relleno con brillo
        out.append(f'<path d="{d}" fill="{satin_color(math.radians(-100), base)}"/>')
        return "".join(out)
    for i in range(4):
        tip = tips[i]
        spine = math.atan2(tip[1] - cy, tip[0] - cx)
        halves = [(curves[i - 1][5:], -1), (curves[i][:6], 1)]
        for pts, side in halves:
            cid = f"sp{RND.randint(0, 10 ** 12)}"
            out.append(f'<clipPath id="{cid}"><path d="M{fmt([C] + pts)} Z"/></clipPath>')
            n = max(4, int(R / 0.4))
            lines = []
            for j in range(n):
                q = lerp(C, tip, j / n)
                ang = spine + side * math.radians(64)
                x2, y2 = q[0] + math.cos(ang) * R * 0.5, q[1] + math.sin(ang) * R * 0.5
                col = satin_color(ang, base + (0.05 if side < 0 else -0.03))
                lines.append(f'<line x1="{q[0]:.2f}" y1="{q[1]:.2f}" x2="{x2:.2f}" y2="{y2:.2f}" stroke="{col}"/>')
            out.append(f'<g clip-path="url(#{cid})" stroke-width=".34">{"".join(lines)}</g>')
    out.append(f'<path d="{d}" fill="url(#gSheen)" opacity=".28"/>')
    out.append(f'<path d="{d}" fill="none" stroke="#5E656C" stroke-width=".3"/>')
    return "".join(out)


def embroidery():
    """Estela de destellos: grandes y juntos arriba, cada vez mas chicos y separados, y la estrella al final."""
    out, dust = [], []
    rnd = random.Random(5)
    pts = []
    # Una sola espiral del cuello al puno: el hombro es un cono (cuello -> sisa) y sigue la manga.
    w, y = 2.6 * S, 214.0
    ol, orr = (CX - 10.5 * S - w * 0.95, y - 2), (CX + 10.5 * S + w * 0.95, y - 2)
    cc = (CX, y + 9.5 * S + w * 1.6)

    def collar_pt(ta, drop=0.6 * S):
        return ((1 - ta) ** 2 * ol[0] + 2 * (1 - ta) * ta * cc[0] + ta * ta * orr[0],
                (1 - ta) ** 2 * ol[1] + 2 * (1 - ta) * ta * cc[1] + ta * ta * orr[1] + drop)
    NT, NB = collar_pt(0.97, 0.3 * S), collar_pt(0.78, 0.8 * S)

    def tube(ug, v):
        if ug >= 0:
            return sleeve_pt(ug, v)
        k = ug + 1.0                      # 0 en el cuello -> 1 en la costura del hombro
        top = lerp(NT, SH_TOP, k)
        bot = lerp(NB, SH_BOT, k)
        top = (top[0], top[1] + 0.35 * S)
        return lerp(bot, top, (v + 1) / 2)
    def quad(p0, c, p2, ta):
        return ((1 - ta) ** 2 * p0[0] + 2 * (1 - ta) * ta * c[0] + ta * ta * p2[0],
                (1 - ta) ** 2 * p0[1] + 2 * (1 - ta) * ta * c[1] + ta * ta * p2[1])
    raw = []   # (punto, theta, rotacion, tipo)
    # Recorrido dibujado por el usuario sobre la vista de frente (coordenadas de esa imagen):
    # sale del centro del cuello, sigue la linea del cuello y del hombro, baja por la manga
    # ondulando como espiral y termina en la estrella del puno.
    trazo = [(455, 240), (480, 258), (500, 268), (512, 272), (522, 262), (545, 249), (575, 239), (605, 233),
             (628, 235), (645, 250)]
    gp = [((X + 56) / 0.82, (Y - 18) / 0.82 - 40 + (2.2 * S if 520 < X < 660 and Y < 262 else 0)) for X, Y in trazo]
    # union con la manga: punto de la costura del hombro donde llega el trazo
    V0 = 0.62
    gp.append(sleeve_pt(0.0, V0))

    def catmull(p0, p1, p2, p3, t):
        t2, t3 = t * t, t * t * t
        return tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                            + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in (0, 1))
    ext = [gp[0]] + gp + [gp[-1]]
    m = len(gp) - 1
    for i in range(m):
        for j in range(60):
            p = catmull(ext[i], ext[i + 1], ext[i + 2], ext[i + 3], j / 60)
            raw.append((p, 0.0, -8 - 30 * (i + j / 60) / m, "cuello"))
    # espiral alrededor de la manga: dos vueltas, termina al frente junto al puno
    th0 = math.degrees(math.asin(V0 / 0.95))
    TH_END = -710.0
    n = 4000
    for i in range(n + 1):
        t = i / n
        th = th0 + (TH_END - th0) * t
        thn = (th + 180) % 360 - 180
        v = math.sin(math.radians(thn)) * 0.95
        raw.append((sleeve_pt(0.86 * t, v), thn, -47, "manga"))
    total = sum(math.hypot(raw[i][0][0] - raw[i - 1][0][0], raw[i][0][1] - raw[i - 1][0][1])
                for i in range(1, len(raw)))
    run = 0.0
    for i, (p, th, rot0, kind) in enumerate(raw):
        if i:
            run += math.hypot(p[0] - raw[i - 1][0][0], p[1] - raw[i - 1][0][1])
        pts.append((run / total, p, True, th, rot0, kind))
    # recorre la espiral por distancia (en cm de tela), dejando puntos visibles y ocultos
    acc, nxt = 0.0, 0.0
    for i in range(1, len(pts)):
        t, p, vis, th, rot0, cuerpo = pts[i]
        p0 = pts[i - 1][1]
        acc += math.hypot(p[0] - p0[0], p[1] - p0[1]) / S
        if acc < nxt:
            continue
        f = t                                   # 0 en el cuello -> 1 en el puno
        nxt = acc + 0.75 + 2.2 * f ** 1.6        # separacion en cm
        if t > 0.98:
            break
        R = (1.3 - 0.85 * f) * S * rnd.uniform(0.6, 1.1) * min(1.0, 0.55 + acc / 6)       # radio: 13 mm -> 4.5 mm
        spread = (2.6 - 1.9 * f) * S * min(1.0, 0.25 + acc / 4)
        dx, dy = rnd.uniform(-spread, spread) * 0.6, rnd.uniform(-spread, spread)
        sc = {'cuello': 0.35}.get(cuerpo, 0.6)
        q = (p[0] + (dx * N[0] + dy * D[0]) * sc, p[1] + (dx * N[1] + dy * D[1]) * sc)
        vis_here = abs(th) <= 86 if VIEW[0] == 'frente' else abs(th) >= 94
        base = 0.08 - 0.35 * f                  # plata -> acero
        rot = rot0 + rnd.uniform(-14, 14)
        items = [sparkle(q[0], q[1], max(R, 2.6), rot, base)]
        # satelites: 1-2 destellos chicos como en el emoji
        for _ in range(rnd.choice((0, 1, 1, 2)) if f < 0.8 else 0):
            a = rnd.uniform(0, 2 * math.pi)
            dd = R * rnd.uniform(1.5, 2.3)
            items.append(sparkle(q[0] + math.cos(a) * dd, q[1] + math.sin(a) * dd, max(R * 0.42, 2.6),
                                 rot, base - 0.05))
        # polvo de estrellas: puntos de 2 mm
        dd_items = []
        for _ in range(int(3 * (1 - f)) + 1):
            a = rnd.uniform(0, 2 * math.pi)
            dd = R * rnd.uniform(1.6, 3.4)
            dd_items.append(f'<circle cx="{q[0] + math.cos(a) * dd:.2f}" cy="{q[1] + math.sin(a) * dd:.2f}" '
                            f'r="{0.1 * S:.2f}" fill="url(#gDot)"/>')
        if vis_here:
            out += items
            dust += dd_items
    if VIEW[0] == 'frente':
        p = sleeve_pt(0.905, math.sin(math.radians(-710 + 720)) * 0.95)
        out.append(star(p[0], p[1], 5.0 * S, -40))
    return (f'<g clip-path="url(#cPrenda{VIEW[0]})"><g filter="url(#raise)">{"".join(dust)}{"".join(out)}</g></g>')


# ---------- documento ----------
def defs():
    return f'''<defs>
<filter id="blur3" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="3"/></filter>
<filter id="blur6" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="6"/></filter>
<filter id="blur7" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="7"/></filter>
<filter id="shadow" x="-10%" y="-10%" width="120%" height="130%"><feGaussianBlur stdDeviation="14"/></filter>
<filter id="raise" x="-5%" y="-5%" width="110%" height="110%">
  <feGaussianBlur in="SourceAlpha" stdDeviation=".7" result="b"/>
  <feOffset in="b" dx=".7" dy="1" result="o"/>
  <feFlood flood-color="#000" flood-opacity=".75"/><feComposite in2="o" operator="in" result="s"/>
  <feMerge><feMergeNode in="s"/><feMergeNode in="SourceGraphic"/></feMerge>
</filter>
<filter id="fleece" x="0" y="0" width="100%" height="100%">
  <feTurbulence type="fractalNoise" baseFrequency=".95" numOctaves="3" seed="4"/>
  <feColorMatrix type="matrix" values="0 0 0 0 .55  0 0 0 0 .58  0 0 0 0 .64  1.6 0 0 0 -.78"/>
</filter>
<filter id="fleeceDark" x="0" y="0" width="100%" height="100%">
  <feTurbulence type="fractalNoise" baseFrequency=".7" numOctaves="2" seed="9"/>
  <feColorMatrix type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 1.5 0 0 -.72"/>
</filter>
<filter id="dye" x="0" y="0" width="100%" height="100%">
  <feTurbulence type="fractalNoise" baseFrequency=".004 .009" numOctaves="3" seed="2"/>
  <feColorMatrix type="matrix" values="0 0 0 0 .5  0 0 0 0 .54  0 0 0 0 .6  1.2 0 0 0 -.5"/>
</filter>
<filter id="concrete" x="0" y="0" width="100%" height="100%">
  <feTurbulence type="fractalNoise" baseFrequency=".55" numOctaves="4" seed="7"/>
  <feColorMatrix type="matrix" values="0 0 0 0 .5  0 0 0 0 .53  0 0 0 0 .58  1 0 0 0 -.42"/>
</filter>
<radialGradient id="gVig" cx="45%" cy="45%" r="75%"><stop offset="0" stop-color="#000" stop-opacity="0"/>
  <stop offset="1" stop-color="#000" stop-opacity=".75"/></radialGradient>
<linearGradient id="gLight" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8A95A5" stop-opacity=".16"/>
  <stop offset=".55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".35"/></linearGradient>
<linearGradient id="gRib" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#262A31"/>
  <stop offset="1" stop-color="#2E333B"/></linearGradient>
<linearGradient id="gRibCollar" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2F343C"/>
  <stop offset="1" stop-color="#262A31"/></linearGradient>
<linearGradient id="gSheen" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF" stop-opacity=".55"/>
  <stop offset=".45" stop-color="#FFF" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".5"/></linearGradient>
<radialGradient id="gDot" cx="35%" cy="30%" r="80%"><stop offset="0" stop-color="#B9C0C7"/>
  <stop offset=".6" stop-color="#7E868F"/><stop offset="1" stop-color="#4E555D"/></radialGradient>
<style>.rib{{stroke:#1B1E23;stroke-width:.9;opacity:.85}}
.costura{{stroke:#1A1D22;stroke-width:1.3}}
.pespunte{{stroke:#4A525D;stroke-width:.8;stroke-dasharray:2.2 1.6;opacity:.9}}</style>
</defs>'''


def prenda(view):
    VIEW[0] = view
    NECK[0] = 9.5 if view == 'frente' else 3.0
    p = [f'<clipPath id="cPrenda{view}"><path d="{body_path()}"/><path d="{sleeve_path()}"/>'
         f'<path d="{sleeve_path(True)}"/></clipPath>']
    # sombra en el piso
    p.append(f'<g filter="url(#shadow)" opacity=".85" transform="translate(10 16)"><path d="{body_path()}" fill="#000"/>'
             f'<path d="{sleeve_path()}" fill="#000"/><path d="{sleeve_path(True)}" fill="#000"/></g>')
    p.append(f'<g><path d="{sleeve_path()}" fill="{TELA}"/><path d="{sleeve_path(True)}" fill="{TELA}"/>'
             f'<path d="{body_path()}" fill="{TELA}"/></g>')
    # texturas y luz, recortadas a la prenda
    p.append(f'<g clip-path="url(#cPrenda{view})">'
             '<rect x="0" y="0" width="1300" height="1100" filter="url(#dye)" opacity=".18"/>'
             f'{folds()}'
             '<rect x="0" y="0" width="1300" height="1100" filter="url(#fleece)" opacity=".22"/>'
             '<rect x="0" y="0" width="1300" height="1100" filter="url(#fleeceDark)" opacity=".35"/>'
             '<rect x="0" y="0" width="1300" height="1100" fill="url(#gLight)"/>'
             f'<g fill="none" stroke="#000" stroke-width="26" opacity=".45" filter="url(#blur7)">'
             f'<path d="{sleeve_path()}"/><path d="{sleeve_path(True)}"/></g>'
             '</g>')
    p += seams()
    p += hem()
    p += cuffs()
    p += collar()
    # borde de la prenda
    p.append(f'<g fill="none" stroke="#15181C" stroke-width="1.2" opacity=".9"><path d="{body_path()}"/>'
             f'<path d="{sleeve_path()}"/><path d="{sleeve_path(True)}"/></g>')
    p.append(embroidery())
    return "\n".join(p)


def main(out):
    W, H = 1900, 1260
    SC, OY = 0.82, 18
    OXF, OXB = -56.0, 874.0

    def cf(p):        # coordenadas de la prenda -> lienzo (frente)
        return (OXF + p[0] * SC, OY + (p[1] + 40) * SC)

    def cb(p):        # espalda (vista en espejo)
        return (OXB + (2 * CX - p[0]) * SC, OY + (p[1] + 40) * SC)
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 {W} {H}" '
         f'width="{W}" height="{H}">', defs(),
         f'<rect width="{W}" height="{H}" fill="#101318"/>',
         f'<rect width="{W}" height="{H}" filter="url(#concrete)" opacity=".16"/>',
         f'<rect width="{W}" height="{H}" fill="url(#gVig)"/>',
         f'<g id="frente" transform="translate({OXF} {OY}) scale({SC}) translate(0 40)">{prenda("frente")}</g>',
         f'<g id="espalda" transform="translate({OXB} {OY}) scale({SC}) translate({2 * CX} 40) scale(-1 1)">'
         f'{prenda("espalda")}</g>']
    s.append(f'<text x="{cf((CX, 0))[0]:.0f}" y="690" text-anchor="middle" class="vista">FRENTE</text>')
    s.append(f'<text x="{cb((CX, 0))[0]:.0f}" y="690" text-anchor="middle" class="vista">ESPALDA</text>')
    z1 = cf((CX + 10 * S, 250 + 2.5 * S))
    z2 = cb(sleeve_pt(0.45, 0.0))
    z3 = cf(lerp(sleeve_pt(0.83, 0.0), sleeve_pt(0.905, 0.0), 0.5))
    zooms = [("frente", z1, (60, 800, 570, 390), "Frente: sigue la línea del cuello y del hombro y empieza a girar"),
             ("espalda", z2, (665, 800, 570, 390), "Espalda: la espiral pasa por atrás del brazo"),
             ("frente", z3, (1270, 800, 570, 390), "Puño: se apagan a hilo acero y llega la estrella")]
    ZS = 3.2
    for k, (ref, (ZX, ZY), (bx, by, bw, bh), cap) in enumerate(zooms):
        s.append(f'<clipPath id="cZoom{k}"><rect x="{bx}" y="{by}" width="{bw}" height="{bh}" rx="6"/></clipPath>')
        s.append(f'<g clip-path="url(#cZoom{k})"><rect x="{bx}" y="{by}" width="{bw}" height="{bh}" fill="#101318"/>'
                 f'<g transform="translate({bx + bw / 2} {by + bh / 2}) scale({ZS}) translate({-ZX:.1f} {-ZY:.1f})">'
                 f'<use href="#{ref}"/></g>'
                 f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" fill="url(#gVig)" opacity=".45"/></g>')
        s.append(f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" rx="6" fill="none" stroke="#3A414B" '
                 f'stroke-width="1.2"/>')
        zw, zh = bw / ZS, bh / ZS
        s.append(f'<rect x="{ZX - zw / 2:.1f}" y="{ZY - zh / 2:.1f}" width="{zw:.1f}" height="{zh:.1f}" rx="3" '
                 f'fill="none" stroke="#8A939D" stroke-width="1" stroke-dasharray="4 4" opacity=".75"/>')
        s.append(f'<text x="{bx + 16}" y="{by + bh - 16}" class="tag">{k + 1}</text>')
        s.append(f'<text x="{ZX - zw / 2 + 4:.1f}" y="{ZY - zh / 2 - 6:.1f}" class="tag2">{k + 1}</text>')
        s.append(f'<text x="{bx}" y="{by - 14}" class="cap">{k + 1} · {cap}</text>')
    s.append('<style>.h1{font:40px "Pirata One",serif;fill:#D6DBE0}.sub{font:16px Inter,sans-serif;fill:#8A939D}'
             '.cap{font:14px Inter,sans-serif;fill:#8A939D}.tag{font:600 15px Inter,sans-serif;fill:#D6DBE0}'
             '.tag2{font:600 12px Inter,sans-serif;fill:#8A939D}'
             '.vista{font:600 13px Inter,sans-serif;fill:#8A939D;letter-spacing:4px}</style>')
    s.append('<text x="60" y="70" class="h1">Sudadera sin capucha · Del cuello al puño</text>')
    s.append('<text x="60" y="100" class="sub">Drop 01 · Línea Silencio · felpa grafito 400 g · una estela de '
             'destellos bordados en plata que sigue el cuello y el hombro, gira en espiral por la manga y se apaga hacia acero hasta la estrella del puño</text>')
    s.append(f'<text x="60" y="{H - 28}" class="cap">Sigue tu trazo por el cuello y el hombro; en la manga da dos vueltas en espiral: lo que no se ve de frente '
             f'está en la espalda. Manga izquierda de quien la usa.</text>')
    s.append('</svg>')
    with open(out, "w") as f:
        f.write("\n".join(s))


if __name__ == "__main__":
    main(sys.argv[1])
