"""Sudadera sin capucha segun el boceto del usuario (libreta).

- Manga raglan.
- Pecho (lado derecho de quien la usa): recuadro bordado con "I am star".
- Manga izquierda: destellos de 4 puntas por todo alrededor (frente y espalda),
  con una fila siguiendo la costura raglan desde el cuello; estrella en el puno.
- Resorte de abajo: "star star star star" alrededor (frente y espalda).
Reutiliza la prenda y las puntadas de sudadera_realista.py.
Uso: python3 -I sudadera_boceto.py <salida.svg> <pylib> <PirataOne.ttf>
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, sys.argv[2])
import sudadera_realista as sr  # noqa: E402
from fontTools.pens.boundsPen import BoundsPen  # noqa: E402
from fontTools.pens.svgPathPen import SVGPathPen  # noqa: E402
from fontTools.pens.transformPen import TransformPen  # noqa: E402
from fontTools.ttLib import TTFont  # noqa: E402

S, CX = sr.S, sr.CX
FONT = TTFont(sys.argv[3])
GS, CMAP, HM = FONT.getGlyphSet(), FONT.getBestCmap(), FONT["hmtx"]


def text_path(text, track=10):
    pen, bp, x = SVGPathPen(GS), BoundsPen(GS), 0
    for ch in text:
        g = CMAP[ord(ch)]
        GS[g].draw(TransformPen(pen, (1, 0, 0, -1, x, 0)))
        GS[g].draw(TransformPen(bp, (1, 0, 0, -1, x, 0)))
        x += HM[g][0] + track
    return pen.getCommands(), bp.bounds


UID = [0]


def satin_text(text, cx, cy, width_cm, rot=0.0):
    """Texto bordado en satinado plata, centrado en (cx, cy), con ancho en cm."""
    d, (x0, y0, x1, y1) = text_path(text)
    k = width_cm * S / (x1 - x0)
    flip = "scale(-1 1) " if sr.VIEW[0] == "espalda" else ""   # la vista de espalda va en espejo
    tf = (f"translate({cx:.2f} {cy:.2f}) {flip}rotate({rot:.1f}) scale({k:.5f}) "
          f"translate({-(x0 + x1) / 2:.1f} {-(y0 + y1) / 2:.1f})")
    UID[0] += 1
    cid = f"txt{UID[0]}"
    w, h = (x1 - x0) * k, (y1 - y0) * k
    return (f'<clipPath id="{cid}"><path transform="{tf}" d="{d}"/></clipPath>'
            f'<g filter="url(#raise)"><path transform="{tf}" d="{d}" fill="#9EA5AC"/>'
            f'<g clip-path="url(#{cid})"><rect x="{cx - w}" y="{cy - h * 2}" width="{2 * w}" height="{4 * h}" '
            f'fill="url(#pSatin)" transform="rotate({rot:.1f} {cx:.2f} {cy:.2f})"/>'
            f'<rect x="{cx - w}" y="{cy - h * 2}" width="{2 * w}" height="{4 * h}" fill="url(#gSheen)" opacity=".35"/>'
            f'</g></g>')


def collar_outer(ta, depth):
    w, y = 2.6 * S, 214.0
    ol, orr = (CX - 10.5 * S - w * 0.95, y - 2), (CX + 10.5 * S + w * 0.95, y - 2)
    c = (CX, y + depth * S + w * 1.6)
    return ((1 - ta) ** 2 * ol[0] + 2 * (1 - ta) * ta * c[0] + ta * ta * orr[0],
            (1 - ta) ** 2 * ol[1] + 2 * (1 - ta) * ta * c[1] + ta * ta * orr[1])


def raglan_top():
    return collar_outer(0.86, sr.NECK[0])


def seams():
    """Costura raglan: del cuello a la axila."""
    out = []
    for mir in (False, True):
        m = sr.mirror if mir else (lambda p: p)
        p0, p1 = m(raglan_top()), m(sr.SH_BOT)
        c = m((sr.SH_BOT[0] - 3 * S, (raglan_top()[1] + sr.SH_BOT[1]) / 2 - 2 * S))
        out.append(f'<path d="M{p0[0]:.1f} {p0[1]:.1f} Q{c[0]:.1f} {c[1]:.1f} {p1[0]:.1f} {p1[1]:.1f}" '
                   f'class="costura" fill="none"/>')
        off = 4 if not mir else -4
        out.append(f'<path d="M{p0[0] + off:.1f} {p0[1] + 1:.1f} Q{c[0] + off:.1f} {c[1]:.1f} {p1[0] + off:.1f} '
                   f'{p1[1] - 2:.1f}" class="pespunte" fill="none"/>')
    return out


def embroidery():
    view = sr.VIEW[0]
    rnd = random.Random(21 if view == "frente" else 34)
    out = []
    # 1) fila de destellos junto a la costura raglan, del cuello al hombro
    r0 = raglan_top()
    top = sr.SH_TOP
    for i in range(5 if view == "frente" else 4):
        f = 0.12 + 0.8 * i / (4 if view == "frente" else 3)
        p = sr.lerp(r0, top, f)
        p = (p[0] + rnd.uniform(-2, 2), p[1] + 2.4 * S + rnd.uniform(-2, 2))
        out.append(sr.sparkle(p[0], p[1], 1.0 * S * rnd.uniform(0.85, 1.1), -20 + rnd.uniform(-10, 10)))
    # 2) destellos por toda la manga, en filas de dos alternadas
    row = 0
    u = 0.1
    while u < 0.86:
        cols = (-0.55, 0.05, 0.62) if row % 2 else (-0.3, 0.35)
        for v0 in cols:
            v = v0 + rnd.uniform(-0.08, 0.08)
            uu = u + rnd.uniform(-0.015, 0.015)
            p = sr.sleeve_pt(uu, max(-0.78, min(0.78, v)))
            out.append(sr.sparkle(p[0], p[1], 1.15 * S * rnd.uniform(0.8, 1.1), -47 + rnd.uniform(-12, 12)))
        u += 0.075
        row += 1
    # 3) estrella en el puno (solo al frente)
    if view == "frente":
        a, d, c, b = sr.cuff_path(False)
        cc = ((a[0] + b[0] + c[0] + d[0]) / 4, (a[1] + b[1] + c[1] + d[1]) / 4)
        out.append(sr.star(cc[0], cc[1], 3.4 * S, -47))
    # 4) recuadro "I am star" en el pecho (lado derecho de quien la usa = izquierda del dibujo)
    if view == "frente":
        cx, cy = CX - 14.5 * S, 250 + 13 * S
        bw, bh = 9.5 * S, 3.9 * S
        out.append(f'<g filter="url(#raise)"><rect x="{cx - bw / 2:.1f}" y="{cy - bh / 2:.1f}" width="{bw:.1f}" '
                   f'height="{bh:.1f}" fill="none" stroke="url(#pSatin)" stroke-width="{0.32 * S:.2f}"/></g>')
        out.append(satin_text("I am star", cx, cy + 0.15 * S, 7.6))
    # 5) "star" alrededor del resorte de abajo
    hem_y = 245 + 70 * S
    yb = hem_y - 3.5 * S
    x0, x1 = 2 * CX - sr.BX, sr.BX
    n = 4
    for i in range(n):
        xc = x0 + (x1 - x0) * (i + 0.5) / n
        out.append(satin_text("star", xc, yb, 6.6))
    return f'<g>{"".join(out)}</g>'


sr.seams = seams
sr.embroidery = embroidery


def main(out):
    W, H = 1900, 1260
    SC, OY = 0.82, 18
    OXF, OXB = -56.0, 874.0

    def cf(p):
        return (OXF + p[0] * SC, OY + (p[1] + 40) * SC)

    def cb(p):
        return (OXB + (2 * CX - p[0]) * SC, OY + (p[1] + 40) * SC)
    defs = sr.defs().replace("</defs>", (
        '<pattern id="pSatin" width="1.6" height="1.6" patternUnits="userSpaceOnUse" patternTransform="rotate(38)">'
        '<rect width="1.6" height="1.6" fill="#A9B0B7"/><rect width=".7" height="1.6" fill="#D3D8DC"/>'
        '<rect x="1.25" width=".25" height="1.6" fill="#7F868D"/></pattern></defs>'))
    s = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">', defs,
         f'<rect width="{W}" height="{H}" fill="#101318"/>',
         f'<rect width="{W}" height="{H}" filter="url(#concrete)" opacity=".16"/>',
         f'<rect width="{W}" height="{H}" fill="url(#gVig)"/>',
         f'<g id="frente" transform="translate({OXF} {OY}) scale({SC}) translate(0 40)">{sr.prenda("frente")}</g>',
         f'<g id="espalda" transform="translate({OXB} {OY}) scale({SC}) translate({2 * CX} 40) scale(-1 1)">'
         f'{sr.prenda("espalda")}</g>']
    s.append(f'<text x="{cf((CX, 0))[0]:.0f}" y="690" text-anchor="middle" class="vista">FRENTE</text>')
    s.append(f'<text x="{cb((CX, 0))[0]:.0f}" y="690" text-anchor="middle" class="vista">ESPALDA</text>')
    z1 = cf((CX - 14.5 * S, 250 + 13 * S))
    z2 = cf(sr.sleeve_pt(0.82, 0.0))
    z3 = cb((CX - 5 * S, 245 + 66.5 * S))
    zooms = [("frente", z1, 3.6, (60, 800, 570, 390), "Pecho: recuadro bordado «I am star»"),
             ("frente", z2, 2.6, (665, 800, 570, 390), "Manga: destellos por todo alrededor y estrella en el puño"),
             ("espalda", z3, 2.6, (1270, 800, 570, 390), "Resorte de abajo: «star» alrededor, frente y espalda")]
    for k, (ref, (ZX, ZY), ZS, (bx, by, bw, bh), cap) in enumerate(zooms):
        s.append(f'<clipPath id="cZoom{k}"><rect x="{bx}" y="{by}" width="{bw}" height="{bh}" rx="6"/></clipPath>')
        s.append(f'<g clip-path="url(#cZoom{k})"><rect x="{bx}" y="{by}" width="{bw}" height="{bh}" fill="#101318"/>'
                 f'<g transform="translate({bx + bw / 2} {by + bh / 2}) scale({ZS}) translate({-ZX:.1f} {-ZY:.1f})">'
                 f'<use href="#{ref}"/></g>'
                 f'<rect x="{bx}" y="{by}" width="{bw}" height="{bh}" fill="url(#gVig)" opacity=".4"/></g>')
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
    s.append('<text x="60" y="70" class="h1">Sudadera sin capucha · I am star</text>')
    s.append('<text x="60" y="100" class="sub">Drop 01 · según tu boceto · manga raglan · felpa grafito 400 g · '
             'todo bordado en hilo plata</text>')
    s.append(f'<text x="60" y="{H - 28}" class="cap">Recuadro «I am star» 9.5 × 4 cm · destellos de 1.8 a 2.5 cm '
             f'por toda la manga izquierda · estrella de 3.4 cm en el puño · «star» de 6.6 cm en el resorte.</text>')
    s.append('</svg>')
    with open(out, "w") as f:
        f.write("\n".join(s))


if __name__ == "__main__":
    main(sys.argv[1])
