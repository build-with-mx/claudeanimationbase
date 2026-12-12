"""Boceto v2: la estrella que cae da una vuelta completa al brazo (espiral).

Dibuja la manga como un tubo visto desde 4 lados y el molde abierto (como se borda).
Uso: python3 -I manga_espiral.py <salida.svg> <pylib>
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from manga import (ACERO, FONDO, GRAFITO, GRAFITO_OSC, PLATA, d_of, end_star_A,  # noqa: E402
                   logo_star)
from shapely import affinity  # noqa: E402

K = 8.0          # px por cm
LARGO = 60.0     # largo de manga sin puno (cm)
C_TOP = 52.0     # contorno arriba (cm)
C_BOT = 28.0     # contorno arriba del puno (cm)
Y0, Y1 = 8.0, 60.0 - 3.0 - 2.5  # inicio de la estela y centro de la estrella (cm desde el hombro)
VUELTAS = 1.0


def contorno(y):
    return C_TOP + (C_BOT - C_TOP) * y / LARGO


def helice(t):
    """Devuelve (y_cm, theta) a lo largo de la estela. theta 0 = lado de afuera."""
    y = Y0 + (Y1 - 3.0 - Y0) * t
    return y, 2 * math.pi * VUELTAS * t


def lerp_col(a, b, f):
    pa = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    pb = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(x + (y - x) * f):02X}" for x, y in zip(pa, pb))


def estela(proj):
    """proj(t) -> (x, y, visible). Satin que se adelgaza -> trazos -> puntos."""
    out, oculto = [], []
    n = 600
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        x0, y0, v0 = proj(t0)
        x1, y1, v1 = proj(t1)
        if not (v0 and v1):
            if abs(x1 - x0) < 30:
                oculto.append(f"M{x0:.1f} {y0:.1f} L{x1:.1f} {y1:.1f}")
            continue
        if abs(x1 - x0) > 30:
            continue
        if t0 < 0.42:
            f = t0 / 0.42
            w = (0.75 - 0.45 * f) * K * min(1.0, 0.15 + f * 6)
            out.append(f'<line x1="{x0:.1f}" y1="{y0:.1f}" x2="{x1:.1f}" y2="{y1:.1f}" stroke="{PLATA}" '
                       f'stroke-width="{w:.2f}" stroke-linecap="round"/>')
    # trazos cortados
    t = 0.44
    while t < 0.7:
        f = (t - 0.44) / 0.26
        seg, gap = 0.04 - 0.028 * f, 0.009 + 0.014 * f
        pts = [proj(t + seg * j / 12) for j in range(13)]
        if all(p[2] for p in pts) and abs(pts[0][0] - pts[-1][0]) < 60:
            d = "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y, _ in pts)
            out.append(f'<path d="{d}" fill="none" stroke="{lerp_col(PLATA, ACERO, f)}" '
                       f'stroke-width="{(0.28 - 0.12 * f) * K:.2f}" stroke-linecap="round"/>')
        t += seg + gap
    # puntos
    t = 0.73
    while t < 0.97:
        f = (t - 0.73) / 0.24
        x, y, v = proj(t)
        if v:
            out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{(0.17 - 0.07 * f) * K:.2f}" fill="{ACERO}"/>')
        t += 0.016 + 0.02 * f
    hid = (f'<path d="{" ".join(oculto)}" fill="none" stroke="#4A515C" stroke-width="1.2" '
           f'stroke-dasharray="3 4"/>') if oculto else ""
    return hid + "\n".join(out)


def vista_tubo(cx, oy, phi, titulo):
    """Manga como tubo, vista desde el angulo phi (0 afuera, 90 frente, 180 dentro, 270 atras)."""
    def R(y):
        return contorno(y) / (2 * math.pi) * K

    s = []
    top, bot = R(0), R(LARGO)
    s.append(f'<path d="M{cx - top:.1f} {oy} Q{cx} {oy - 14} {cx + top:.1f} {oy} L{cx + bot:.1f} {oy + LARGO * K} '
             f'L{cx - bot:.1f} {oy + LARGO * K} Z" fill="{GRAFITO}" stroke="#3A404A" stroke-width="1.5"/>')
    # sombra lateral para dar volumen
    s.append(f'<path d="M{cx + top * 0.55:.1f} {oy + 2} L{cx + top:.1f} {oy} L{cx + bot:.1f} {oy + LARGO * K} '
             f'L{cx + bot * 0.55:.1f} {oy + LARGO * K} Z" fill="#000" opacity="0.18"/>')
    cuff = 6 * K
    s.append(f'<rect x="{cx - bot:.1f}" y="{oy + LARGO * K}" width="{2 * bot:.1f}" height="{cuff}" rx="3" '
             f'fill="{GRAFITO_OSC}" stroke="#3A404A" stroke-width="1.5"/>')
    # costura de abajo del brazo (lado de dentro, theta = 180)
    rel = math.pi - math.radians(phi)
    if math.cos(rel) > 0.05:
        xs = [cx + R(y) * math.sin(rel) for y in (0, LARGO)]
        s.append(f'<line x1="{xs[0]:.1f}" y1="{oy}" x2="{xs[1]:.1f}" y2="{oy + LARGO * K}" stroke="#4A515C" '
                 f'stroke-width="1.2" stroke-dasharray="5 4"/>')

    def proj(t):
        y, th = helice(t)
        r = th - math.radians(phi)
        return cx + R(y) * math.sin(r), oy + y * K, math.cos(r) > 0.08

    s.append(estela(proj))
    rel = 2 * math.pi * VUELTAS - math.radians(phi)
    c = math.cos(rel)
    if c > 0.15:
        st = logo_star(cx + R(Y1) * math.sin(rel), oy + Y1 * K, 5 * K)
        st = affinity.scale(st, c, 1, origin="centroid")
        s.append(f'<path d="{d_of(st)}" fill="{PLATA}"/>')
    s.append(f'<text x="{cx}" y="{oy - 30}" text-anchor="middle" class="tit">{titulo}</text>')
    return "\n".join(s)


def molde(cx, oy):
    """Manga abierta (molde) tal como entra a la maquina de bordar. Centro = lado de afuera."""
    s = []
    top, bot = C_TOP / 2 * K, C_BOT / 2 * K
    H = LARGO * K
    s.append(f'<path d="M{cx - top:.1f} {oy + 40} C{cx - top * 0.5:.1f} {oy + 30} {cx - top * 0.45:.1f} {oy - 50} '
             f'{cx} {oy - 50} C{cx + top * 0.45:.1f} {oy - 50} {cx + top * 0.5:.1f} {oy + 30} {cx + top:.1f} {oy + 40} '
             f'L{cx + bot:.1f} {oy + H} L{cx - bot:.1f} {oy + H} Z" fill="{GRAFITO}" stroke="#3A404A" '
             f'stroke-width="1.5"/>')
    s.append(f'<line x1="{cx}" y1="{oy - 50}" x2="{cx}" y2="{oy + H}" stroke="#4A515C" stroke-width="1" '
             f'stroke-dasharray="2 6"/>')

    def proj(t):
        y, th = helice(t)
        frac = (th / (2 * math.pi) + 0.5) % 1.0 - 0.5  # -0.5..0.5 alrededor del centro
        return cx + frac * contorno(y) * K, oy + y * K, True

    s.append(estela(proj))
    s.append(end_star_A(cx, oy + Y1 * K, 5 * K))
    for x0, x1 in ((cx - top, cx - bot), (cx + top, cx + bot)):
        s.append(f'<line x1="{x0:.1f}" y1="{oy + 40}" x2="{x1:.1f}" y2="{oy + H}" stroke="{ACERO}" stroke-width="2" '
                 f'stroke-dasharray="7 5"/>')
    s.append(f'<text x="{cx}" y="{oy - 80}" text-anchor="middle" class="tit">Molde abierto (así se borda)</text>')
    s.append(f'<text x="{cx}" y="{oy + H + 26}" text-anchor="middle" class="nota">'
             f'Las orillas punteadas se cosen juntas: la estela debe coincidir ahí.</text>')
    return "\n".join(s)


def main(out):
    W, H = 1800, 920
    p = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">',
         '<style>.tit{font:600 19px Inter,sans-serif;fill:#D6DBE0}.nota{font:15px Inter,sans-serif;fill:#8A939D}'
         '.h1{font:44px "Pirata One",serif;fill:#D6DBE0}.sub{font:17px Inter,sans-serif;fill:#8A939D}'
         '.txt{font:15px Inter,sans-serif;fill:#B8BFC6}</style>',
         f'<rect width="{W}" height="{H}" fill="{FONDO}"/>',
         '<text x="60" y="84" class="h1">Sudadera sin capucha · La estrella que da la vuelta</text>',
         '<text x="60" y="116" class="sub">La estela rodea el brazo una vuelta completa: sale del hombro por fuera, '
         'pasa por el frente, por dentro, por atrás y cae en el puño.</text>']
    for i, (phi, tit) in enumerate([(0, "Afuera"), (90, "Frente"), (180, "Dentro"), (270, "Atrás")]):
        p.append(vista_tubo(150 + i * 200, 230, phi, tit))
    p.append(molde(1290, 230))
    notas = ["Línea punteada fina = la parte que queda del otro lado del brazo.",
             "Estela de unos 75 cm · empieza 8 cm bajo el hombro · estrella de 5 cm a 3 cm del puño.",
             "Se borda con la manga abierta; el taller alinea la estela en la costura de abajo del brazo",
             "(ahí queda un corte de 1 cm, casi no se ve porque es el lado de dentro)."]
    for i, t in enumerate(notas):
        p.append(f'<text x="60" y="{H - 120 + i * 24}" class="txt">{t}</text>')
    p.append('</svg>')
    with open(out, "w") as f:
        f.write("\n".join(p))


if __name__ == "__main__":
    main(sys.argv[1])
