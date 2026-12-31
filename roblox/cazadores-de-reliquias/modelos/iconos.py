# Lámina de iconos de pixel art (32x32) para la pantalla del juego: dieciséis por renglón, en el orden de datos/iconos_lista.json.
# Se corre:  python -I iconos.py          -> imagenes/Iconos.png, Iconos_hoja.png, Iconos_botones.png
#            python -I iconos.py a b      -> además imagenes/Iconos_zona.png con las celdas a..b ampliadas
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
COLUMNAS = 16  # la misma que en laminas.py y en src/shared/Iconos.luau
N = 32
YY, XX = np.mgrid[0:N, 0:N]

def hx(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))

CONT = hx('1d1426')      # contorno: casi negro tirando a morado

# ------------------------------------------------------------------ materiales
# cada material: 4 tonos de sombra a brillo, con cambio de matiz (sombra fría, luz cálida)
MAT = {
    'acero':    ['3d4264', '8a90ad', 'c8cede', 'ffffff'],
    'oro':      ['8f4a1c', 'd98f27', 'f8cb4a', 'fff4b0'],
    'madera':   ['3f2a26', '6f4631', '9a673d', 'c48f58'],
    'cuero':    ['4a2a22', '80492c', 'b06f3c', 'd89a5a'],
    'arenisca': ['6b4f3e', 'a98a62', 'd3ba8a', 'f0e1b6'],
    'piedra':   ['34364e', '666a82', '989cae', 'c8ccd6'],
    'roca':     ['2a2032', '4b3b4a', '705862', '957c7c'],
    'marfil':   ['8a7672', 'd6c6a6', 'f4ead0', 'ffffff'],
    'hueso':    ['6e5c5c', 'b8aa92', 'e6dcc0', 'fffbe8'],
    'turq':     ['125c6c', '1fb0ae', '62e8d8', 'd2fff6'],
    'jade':     ['0d5a55', '17a07c', '2be0a8', 'baffdf'],
    'jadeosc':  ['083c44', '0f6e62', '17a07c', '2be0a8'],
    'hoja_luna': ['2a2440', '57506f', '8a84a6', 'c9c2e4'],
    'negro':    ['120a1c', '1d1230', '2c1c48', '3e2a62'],
    'venda':    ['6e5a4a', 'b9a584', 'e2d4b0', 'fff7da'],
    'arena':    ['7c5a2c', 'c9994a', 'f1ce7a', 'fff1b4'],
    'nube':     ['2a2a5e', '4b4b90', '7474bc', 'a6a6e6'],
    'rojo':     ['6e1426', 'c2263a', 'f0564a', 'ffb08a'],
    'azul':     ['1c2f7a', '2f5fd0', '5c9cff', 'c4e4ff'],
    'azulrey':  ['141c5c', '2438a6', '3d62d8', '86a8ff'],
    'verde':    ['1f5a32', '3c9c3e', '86d84e', 'e0ff9a'],
    'morado':   ['3a1670', '7030c8', 'a868ff', 'e2c4ff'],
    'rosa':     ['8a2456', 'e0488c', 'ff8cb4', 'ffe0ec'],
    'hierro':   ['262a3c', '4a5068', '767e98', 'aab2c8'],
    'bronce':   ['5a3420', '9c6234', 'd0964c', 'f4d08a'],
    'cobre':    ['1c4a4a', '2f8478', '5cc0a0', 'b4f0cc'],
    'papel':    ['7a5c3c', 'c8a870', 'ecd8a0', 'fff6d0'],
    'gris':     ['5a5e74', '9a9eb0', 'd0d4de', 'ffffff'],
    # familias: tonos de sus efectos (color y color2 del juego)
    'Espada':   ['a8380f', 'ff6e1e', 'ffd682', 'fff8dc'],
    'Lanza':    ['4a2fa8', '7d5aeb', 'b9a2ff', 'ffe2a0'],
    'Martillo': ['9c3210', 'eb5a14', 'ffb450', 'fff0b4'],
    'Alba':     ['c8741e', 'ffb432', 'ffeaa5', 'ffffff'],
    'Arco':     ['156a80', '3cc8d7', 'a5f2ee', 'ffffff'],
    'Guadana':  ['7a1f9e', 'be5aff', 'ff4696', 'ffd0e8'],
    'Dragon':   ['1b55b8', '2882ff', '23e1aa', 'd2fff0'],
    'Fuego':    ['b0301a', 'ff821e', 'ffdc50', 'fffbd0'],
    'Hielo':    ['3a78c0', '8ce1ff', 'd5f5ff', 'ffffff'],
    'Rayo':     ['4444c8', '7d7dff', 'c4c4ff', 'ffffff'],
    'Runas':    ['b4501a', 'ff781e', 'ffbe46', 'fff0b0'],
    'Maldicion': ['3f8a2a', '96eb5a', 'd8ff9c', 'ffffff'],
    'Sombra':   ['3a1470', '6a2cc0', '963cff', 'dcb4ff'],
    'Cosmos':   ['b03ca8', 'ff5adc', '5adcff', 'e6fbff'],
}

def R(mat):
    if isinstance(mat, str):
        mat = MAT[mat]
    return np.array([hx(c) if isinstance(c, str) else c for c in mat], np.uint8)

def C(c, t=1):
    """color: 'material' + tono, o '#hex' directo"""
    if isinstance(c, tuple):
        return c
    if c in MAT:
        return hx(MAT[c][t])
    return hx(c)

# ------------------------------------------------------------------ formas (máscaras de 32x32)
def vacio():
    return np.zeros((N, N), bool)

def poli(*pts):
    im = Image.new('L', (N, N), 0)
    ImageDraw.Draw(im).polygon([(float(x), float(y)) for x, y in pts], fill=255, outline=255)
    return np.array(im) > 0

def rect(x0, y0, x1, y1):
    return (XX >= x0) & (XX <= x1) & (YY >= y0) & (YY <= y1)

def elip(cx, cy, rx, ry=None, ang=0):
    ry = rx if ry is None else ry
    a = math.radians(ang)
    u = (XX - cx) * math.cos(a) - (YY - cy) * math.sin(a)
    v = (XX - cx) * math.sin(a) + (YY - cy) * math.cos(a)
    return (u / rx) ** 2 + (v / ry) ** 2 <= 1.0

def aro(cx, cy, rx, ry, g, ang=0):
    return elip(cx, cy, rx, ry, ang) & ~elip(cx, cy, rx - g, ry - g, ang)

def arco(cx, cy, rx, ry, a0, a1, n=48):
    """puntos de un arco; ángulos en grados, 0 = derecha, 90 = arriba"""
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cy - ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

def suave(pts, n=8):
    """curva suave que pasa por los puntos"""
    p = [pts[0]] + list(pts) + [pts[-1]]
    out = []
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * ((2 * b[j]) + (-a[j] + c[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                    + (-a[j] + 3 * b[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    out.append(tuple(pts[-1]))
    return out

def trazo(pts, g0, g1=None, ini=0.0, fin=1.0):
    """línea gruesa que pasa por los puntos; el grosor va de g0 a g1. ini/fin recortan el recorrido"""
    g1 = g0 if g1 is None else g1
    m = vacio()
    segs = [(pts[i], pts[i + 1]) for i in range(len(pts) - 1)]
    lens = [math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in segs]
    tot = sum(lens) or 1.0
    rec = 0.0
    for (a, b), ln in zip(segs, lens):
        k = max(1, int(ln / 0.3))
        for i in range(k + 1):
            f = (rec + ln * i / k) / tot
            if f < ini or f > fin:
                continue
            x = a[0] + (b[0] - a[0]) * i / k
            y = a[1] + (b[1] - a[1]) * i / k
            r = (g0 + (g1 - g0) * f) / 2
            if r < 0.75:
                xi, yi = int(round(x)), int(round(y))
                if 0 <= xi < N and 0 <= yi < N:
                    m[yi, xi] = True
            else:
                m |= (XX - x) ** 2 + (YY - y) ** 2 <= r * r
        rec += ln
    return m

def giro(ox, oy, ang):
    """marco girado: u a lo largo (hacia la punta), v de lado. Devuelve la función que pasa (u,v) a la celda"""
    a = math.radians(ang)
    dx, dy = math.cos(a), -math.sin(a)
    px, py = -dy, dx
    def f(*uv):
        return [(ox + u * dx + v * px, oy + u * dy + v * py) for u, v in uv]
    f.lado = -1 if (-px - py) > 0 else 1      # lado (signo de v) que mira a la luz de arriba a la izquierda
    return f

def estrella(cx, cy, R1, R2, n=4, rot=90):
    pts = []
    for i in range(2 * n):
        r = R1 if i % 2 == 0 else R2
        a = math.radians(rot + i * 180 / n)
        pts.append((cx + r * math.cos(a), cy - r * math.sin(a)))
    return poli(*pts)

def dil(m, diag=False):
    o = m.copy()
    o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
    if diag:
        o[1:, 1:] |= m[:-1, :-1]; o[:-1, :-1] |= m[1:, 1:]; o[1:, :-1] |= m[:-1, 1:]; o[:-1, 1:] |= m[1:, :-1]
    return o

def ero(m):
    return ~dil(~m)

def espejo(m):
    return m[:, ::-1]

def mueve(m, dx, dy):
    o = vacio()
    ys, xs = np.nonzero(m)
    ok = (xs + dx >= 0) & (xs + dx < N) & (ys + dy >= 0) & (ys + dy < N)
    o[ys[ok] + dy, xs[ok] + dx] = True
    return o

DENTRO = rect(2, 2, 29, 29)      # 1 pixel libre + 1 de contorno

# ------------------------------------------------------------------ lienzo
class Lienzo:
    def __init__(s):
        s.c = np.zeros((N, N, 3), np.uint8)
        s.a = vacio()
        s.sin = []          # pixeles sueltos sin contorno (chispas)

    def p(s, m, mat, modo='b', cont=False, c=None):
        """pinta la máscara. modo: 'b' bisel (luz arriba-izquierda), 'o' bola, número = tono plano"""
        m = m & DENTRO
        if not m.any():
            return m
        rp = R(mat)
        if cont:
            s.c[dil(m) & ~m & s.a] = CONT
        if isinstance(modo, int):
            t = np.full((N, N), modo)
        elif modo == 'o':
            ys, xs = np.nonzero(m)
            if c is None:
                c = ((xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, max(xs.max() - xs.min(), ys.max() - ys.min()) / 2 + 0.5)
            d = ((XX - c[0]) * -0.62 + (YY - c[1]) * -0.72) / c[2]
            t = np.where(d > 0.62, 3, np.where(d > 0.12, 2, np.where(d > -0.5, 1, 0)))
        else:
            arr = np.pad(m, 1)
            luz = ~arr[:-2, 1:-1] | ~arr[1:-1, :-2]
            som = ~arr[2:, 1:-1] | ~arr[1:-1, 2:]
            t = np.where(luz, 2, np.where(som, 0, 1))
        s.c[m] = rp[np.clip(t, 0, len(rp) - 1)][m]
        s.a |= m
        return m

    def px(s, pts, col, t=1):
        col = C(col, t)
        for x, y in pts:
            x, y = int(round(x)), int(round(y))
            if 2 <= x <= 29 and 2 <= y <= 29:
                s.c[y, x] = col
                s.a[y, x] = True

    def lin(s, pts, col, t=1):
        """línea de 1 pixel por los puntos"""
        m = trazo(pts, 1) & DENTRO
        s.c[m] = C(col, t)
        s.a |= m

    def oscuro(s, m):
        """raya de contorno por dentro (separa partes)"""
        m = m & s.a
        s.c[m] = CONT

    def borra(s, m):
        s.a &= ~m

    def chispa(s, pts, col, t=3):
        s.sin += [(int(x), int(y), C(col, t)) for x, y in pts]

    def fin(s):
        borde = dil(s.a) & ~s.a
        s.c[borde] = CONT
        a = s.a | borde
        for x, y, col in s.sin:
            if 1 <= x <= 30 and 1 <= y <= 30:
                s.c[y, x] = col
                a[y, x] = True
        out = np.zeros((N, N, 4), np.uint8)
        out[..., :3] = s.c
        out[..., 3] = np.where(a, 255, 0)
        out[~a] = 0
        return out

def estela(L, pts, g0, g1, fam, nucleo=True, t=(1, 2, 3)):
    """estela de energía: borde del color2 de la familia, centro claro"""
    L.p(trazo(pts, g0, g1), fam, t[0])
    L.p(trazo(pts, max(g0 * 0.5, 1), max(g1 * 0.5, 0.5), fin=0.8) if g0 >= g1 else
        trazo(pts, max(g0 * 0.5, 0.5), max(g1 * 0.5, 1), ini=0.2), fam, t[1])
    if nucleo and max(g0, g1) >= 4:
        if g0 >= g1:
            L.p(trazo(pts, 1, 1, fin=0.35), fam, t[2])
        else:
            L.p(trazo(pts, 1, 1, ini=0.65), fam, t[2])

def destello(L, cx, cy, r, col='#ffffff', col2=None):
    """destello de cuatro puntas"""
    for d in range(-r, r + 1):
        L.px([(cx + d, cy), (cx, cy + d)], col2 if (col2 and abs(d) > r // 2) else col)

def llama(L, base, punta, g, fam='Fuego', medio=None, tonos=(1, 2, 3)):
    """lengua de fuego de base ancha a punta fina"""
    mid = medio or ((base[0] + punta[0]) / 2, (base[1] + punta[1]) / 2)
    pts = suave([base, mid, punta], 10)
    L.p(trazo(pts, g, 0.6), fam, tonos[0])
    if g >= 3:
        L.p(trazo(pts, g * 0.55, 0.5, fin=0.7), fam, tonos[1])
    if g >= 5.5:
        L.p(trazo(pts, g * 0.25, 0.5, fin=0.4), fam, tonos[2])

# ------------------------------------------------------------------ armas (como las del juego)
def a_espada(L, x, y, ang, largo, hoja='acero', ancho=4.0, gw=9.0, alba=False):
    """espada recta: pomo en (x,y), punta hacia ang"""
    f = giro(x, y, ang)
    hw = ancho / 2
    g = 6.0
    s = f.lado
    L.p(poli(*f((g, -hw), (largo - 3.5, -hw), (largo, 0), (largo - 3.5, hw), (g, hw))), hoja, 1)
    L.p(poli(*f((g, 0), (largo, 0), (largo - 3.5, s * hw), (g, s * hw))), hoja, 2)
    L.p(trazo(f((g + 1, s * (hw - 0.4)), (largo - 4, s * (hw - 0.4))), 1), hoja, 3)
    L.p(trazo(f((g, -s * hw), (largo - 3.5, -s * hw)), 1), hoja, 0)
    if not alba:
        L.p(trazo(f((g, 0), (g + (largo - g) * 0.45, 0)), 1), 'oro', 1)
    L.p(trazo(f((2, 0), (g - 1, 0)), 2), 'madera' if not alba else 'marfil', 'b', cont=True)
    L.p(trazo(f((0.8, 0), (1.2, 0)), 3), 'oro', 'b', cont=True)
    if alba:      # guarda con alitas
        L.p(poli(*f((g - 1.5, -gw / 2), (g + 2.5, -gw / 2 - 1), (g + 0.5, -2), (g + 0.5, 2), (g + 2.5, gw / 2 + 1), (g - 1.5, gw / 2))), 'oro', 'b', cont=True)
    else:
        L.p(poli(*f((g - 1.6, -gw / 2), (g + 0.4, -gw / 2), (g + 0.4, gw / 2), (g - 1.6, gw / 2))), 'oro', 'b', cont=True)
    cx, cy = f((g - 0.4, 0))[0]
    L.p(elip(cx, cy, 2.1), 'oro', 'o', cont=True)
    L.px([(cx, cy)], '#ff5a2a' if not alba else '#ff8cb4')

def a_lanza(L, x, y, ang, largo, g=2.0, pico=7.0):
    """lanza: asta de madera con anillos de oro, corona de oro y punta de acero"""
    f = giro(x, y, ang)
    s = f.lado
    b = largo - pico
    L.p(trazo(f((0, 0), (b, 0)), g), 'madera', 'b')
    for u in (largo * 0.18, largo * 0.42):
        L.p(trazo(f((u, 0), (u + 0.6, 0)), g), 'oro', 2)
    w = max(1.7, pico * 0.27)
    L.p(poli(*f((b, -0.8), (b + pico * 0.4, -w), (largo, 0), (b + pico * 0.4, w), (b, 0.8))), 'acero', 1)
    L.p(poli(*f((b, 0), (b + pico * 0.4, s * w), (largo, 0))), 'acero', 2)
    L.p(trazo(f((b + pico * 0.3, s * (w - 0.8)), (largo - 2, s * 0.3)), 1), 'acero', 3)
    if pico >= 9:      # corona con dos púas
        for sg in (-1, 1):
            L.p(trazo(f((b - 0.5, sg * 1.2), (b + 0.5, sg * (w + 2)), (b + pico * 0.42, sg * (w + 2.6))), 2, 1.2), 'oro', 'b', cont=True)
        L.p(trazo(f((b - 1.6, 0), (b + 0.4, 0)), g + 2.4), 'oro', 'b', cont=True)
    else:
        L.p(poli(*f((b - 1.4, -w - 0.8), (b + 0.4, -w - 0.8), (b + 0.4, w + 0.8), (b - 1.4, w + 0.8))), 'oro', 'b', cont=True)

def a_martillo(L, x, y, ang, largo, hw=7.0, hh=4.5):
    """martillo: mango de madera y bloque de arenisca con tapas y sello de oro"""
    f = giro(x, y, ang)
    L.p(poli(*f((0, -1.2), (largo - hh, -1.2), (largo - hh, 1.2), (0, 1.2))), 'madera', 'b')
    L.p(trazo(f((largo - hh - 2.5, 0), (largo - hh - 1.5, 0)), 3.4), 'oro', 'b', cont=True)
    L.p(trazo(f((0.5, 0), (1, 0)), 3.2), 'oro', 'b', cont=True)
    L.p(poli(*f((largo - hh, -hw), (largo + hh, -hw), (largo + hh, hw), (largo - hh, hw))), 'arenisca', 'b', cont=True)
    tp = max(1.6, hw * 0.18)
    for sg in (-1, 1):
        L.p(poli(*f((largo - hh - 0.6, sg * hw), (largo + hh + 0.6, sg * hw), (largo + hh + 0.6, sg * (hw - tp)), (largo - hh - 0.6, sg * (hw - tp)))), 'oro', 'b', cont=True)
    cx, cy = f((largo, 0))[0]
    L.p(poli(*f((largo - 1.8, -1.8), (largo + 1.8, -1.8), (largo + 1.8, 1.8), (largo - 1.8, 1.8))), 'oro', 'b')
    L.px([(cx, cy)], '#ff7a2a')

def a_flecha(L, x, y, ang, largo, cab=5.0, pluma='turq', asta=('madera', 2)):
    """flecha: cola en (x,y)"""
    f = giro(x, y, ang)
    s = f.lado
    L.p(trazo(f((1, 0), (largo - cab + 1, 0)), 1.6), asta[0], asta[1])
    L.p(poli(*f((0, -2.4), (3.5, -0.5), (3.5, 0.5), (0, 2.4), (1.2, 0))), pluma, 'b')
    L.p(poli(*f((largo - cab, -cab * 0.6), (largo, 0), (largo - cab, cab * 0.6), (largo - cab + 1.2, 0))), 'oro', 1, cont=True)
    L.p(poli(*f((largo - cab, s * cab * 0.6), (largo, 0), (largo - cab + 1.2, 0))), 'oro', 2)
    L.px(f((largo - 1.5, 0)), 'oro', 3)

def a_pluma(L, x, y, ang, largo, w=2.6, mat='marfil', raquis='oro'):
    """pluma: cañón en (x,y)"""
    f = giro(x, y, ang)
    s = f.lado
    L.p(poli(*f((1, 0), (largo * 0.35, -w), (largo * 0.8, -w * 0.8), (largo, 0), (largo * 0.8, w * 0.8), (largo * 0.35, w))), mat, 1)
    L.p(poli(*f((1, 0), (largo * 0.35, s * w), (largo * 0.8, s * w * 0.8), (largo, 0))), mat, 2)
    L.p(trazo(f((-1, 0), (largo - 1.5, 0)), 1), raquis, 2)
    L.px(f((largo, 0)), mat, 3)

CAB_DRAGON = ["..hh..............",
              ".hH...hh..........",
              "hH...hH.3333......",
              "...2233333k3222...",
              "..223332kyy22222..",
              ".1222222222222232.",
              "11222222222222k221",
              "111222222222222221",
              ".1111w11w11w11w11.",
              "..011wmmwmmwmmw...",
              "..0011mmmmwmmwm11.",
              "...0011111111111..",
              ".....00000000....."]

def cabeza_dragon(L, x, y, mat='jade', ojo='#fff27a'):
    """cabeza de dragón de perfil mirando a la derecha (18x13), esquina en (x,y)"""
    ley = {'0': (mat, 0), '1': (mat, 1), '2': (mat, 2), '3': (mat, 3), 'h': ('hueso', 2), 'H': ('hueso', 1),
           'y': hx(ojo.lstrip('#')), 'k': CONT, 'w': hx('ffffff'), 'm': ('Dragon', 0)}
    sello(L, x, y, CAB_DRAGON, ley)

# ------------------------------------------------------------------ registro
ICONOS = {}
def icono(nombre):
    def deco(fn):
        ICONOS[nombre] = fn
        return fn
    return deco

# ================================================================== ATAQUES
@icono('Espada2')            # corte giratorio: aro con la hoja
def _(L):
    pts = arco(15.5, 16, 11.5, 11.5, 50, 345)
    estela(L, pts, 5, 1, 'Espada')
    a_espada(L, 8, 24, 47, 21.5)

@icono('Espada3')            # estocada: hoja lanzada con estela
def _(L):
    f = giro(9, 22, 45)
    for v, u0, u1, g in ((-5.5, 15, -6, 3.2), (5.5, 15, -6, 3.2), (0, 0, -10, 3.6)):
        estela(L, f((u0, v), (u1, v)), g, 0.6, 'Espada', nucleo=False)
    a_espada(L, 9, 22, 45, 27.5, ancho=4.6, gw=9)


@icono('Espada4')            # luna cortante: media luna de energía que vuela
def _(L):
    base = elip(13, 16, 13.4) & ~elip(7.4, 16, 12.6)
    L.p(base, 'Espada', 0)
    L.p(elip(13, 16, 13.4) & ~elip(8.6, 16, 12.9), 'Espada', 1)
    L.p(elip(13, 16, 13.4) & ~elip(10.4, 16, 13.2), 'Espada', 2)
    L.p(elip(13, 16, 13.4) & ~elip(12.0, 16, 13.4) & rect(0, 7, 31, 25), 'Espada', 3)
    for y, x0, x1 in ((9, 2, 9), (16, 2, 12), (23, 2, 9)):
        estela(L, [(x1, y), (x0, y)], 2.2, 0.6, 'Espada', nucleo=False)

@icono('Lanza2')             # barrido: la lanza abre una media luna ancha
def _(L):
    luna = elip(15.5, 12, 14.5, 15.5) & ~elip(15.5, 7, 15.5, 14.5)
    L.p(luna, 'Lanza', 0)
    L.p(elip(15.5, 12, 14.5, 15.5) & ~elip(15.5, 8.4, 15.2, 15), 'Lanza', 1)
    L.p(elip(15.5, 12, 14.5, 15.5) & ~elip(15.5, 10.2, 14.8, 15.4), 'Lanza', 2)
    L.p(elip(15.5, 12, 14.5, 15.5) & ~elip(15.5, 11.2, 14.6, 15.4) & rect(8, 0, 23, 31), 'Lanza', 3)
    a_lanza(L, 2, 19, 26.57, 30.5, g=2.6, pico=10)

@icono('Lanza3')             # salto del cazador: arco del salto y lanza que cae
def _(L):
    L.p(aro(22, 27.5, 7.5, 2, 1.3), 'Lanza', 1)
    pts = suave([(3, 28), (3, 15), (9, 5), (15, 7), (19, 13)], 10)
    estela(L, pts, 1, 5, 'Lanza')
    a_lanza(L, 11, 7, -45, 25, g=2.4, pico=9.5)

@icono('Lanza4')             # lluvia de lanzas
def _(L):
    L.p(aro(15.5, 27, 13.5, 2.6, 1.4), 'Lanza', 1)
    for x, y, lg in ((6.5, 4, 17), (24.5, 5, 17), (15.5, 7, 20)):
        L.p(trazo([(x, y + 2), (x, y - 6)], 2.4, 0.8), 'Lanza', 1)
        L.p(trazo([(x, y + 1), (x, y - 3)], 1, 0.8), 'Lanza', 2)
        a_lanza(L, x, y, -90, lg, g=2, pico=8)

@icono('Martillo2')          # terremoto: el piso revienta
def _(L):
    L.p(poli((2, 20), (13, 16), (15, 21), (12, 29), (2, 29)), 'arenisca', 'b')
    L.p(poli((29, 20), (18, 16), (16, 21), (19, 29), (29, 29)), 'arenisca', 'b')
    L.p(poli((12, 22), (15.5, 17), (19, 22), (18, 29), (13, 29)), 'Martillo', 1)
    L.p(poli((14, 23), (15.5, 20), (17, 23), (16.5, 29), (14.5, 29)), 'Martillo', 2)
    L.lin([(8, 19), (7, 23), (9, 25), (8, 29)], 'Martillo', 1)
    L.lin([(23, 19), (24, 23), (22, 25), (23, 29)], 'Martillo', 1)
    L.lin([(3, 24), (6, 24)], 'arenisca', 0); L.lin([(25, 24), (28, 24)], 'arenisca', 0)
    a_martillo(L, 15.5, 2, -90, 9.5, hw=9, hh=4)
    L.p(rect(3, 11, 5, 13), 'arenisca', 'b'); L.p(rect(26, 10, 28, 12), 'arenisca', 'b')
    L.p(trazo([(9, 17), (4, 15)], 1.8, 1), 'Martillo', 2); L.p(trazo([(22, 17), (27, 15)], 1.8, 1), 'Martillo', 2)

@icono('Martillo3')          # golpe ascendente
def _(L):
    pts = suave([(3, 24), (11, 29), (21, 27), (27, 20)], 10)
    estela(L, pts, 1, 6.5, 'Martillo')
    a_martillo(L, 6, 27, 45, 21, hw=7, hh=4.6)
    L.p(rect(4, 6, 6, 8), 'arenisca', 'b'); L.p(rect(9, 2, 10, 3), 'arenisca', 'b')
    L.p(trazo([(5, 13), (5, 17)], 1.6, 0.8), 'Martillo', 2); L.p(trazo([(10, 7), (10, 11)], 1.6, 0.8), 'Martillo', 2)

@icono('Martillo4')          # juicio del titán: puño de piedra gigante
def _(L):
    L.p(aro(15.5, 26.5, 13.5, 3.2, 1.5), 'Martillo', 1)
    for p, q in (((4, 23), (2, 19)), ((27, 23), (29, 19))):
        L.p(trazo([p, q], 2.2, 1), 'Martillo', 2)
    L.p(rect(10, 2, 21, 6), 'arenisca', 'b')
    L.p(rect(8, 5, 23, 8), 'oro', 'b', cont=True)
    L.p(poli((7, 9), (24, 9), (25, 12), (25, 22), (23, 25), (8, 25), (6, 22), (6, 12)), 'arenisca', 'b', cont=True)
    for x in (10, 15, 20):
        L.oscuro(rect(x, 17, x, 25))
    L.oscuro(rect(7, 16, 24, 16))
    for x in (7, 11, 16, 21):
        L.px([(x, 17), (x + 1, 17), (x + 2, 17)], 'arenisca', 3)
    L.p(poli((6, 12), (15, 11), (17, 13), (16, 15), (6, 15)), 'arenisca', 'b', cont=True)
    L.px([(12, 21), (22, 20), (18, 22)], 'arenisca', 0)
    L.p(rect(14, 6, 17, 7), 'Martillo', 2)

@icono('Alba2')              # paso de luz: tajo de luz que deja plumas
def _(L):
    pts = [(2, 27), (29, 6)]
    L.p(trazo(pts, 1, 4.5), 'Alba', 1)
    L.p(trazo(pts, 1, 2.2, ini=0.15), 'Alba', 2)
    L.p(trazo(pts, 1, 1, ini=0.5), 'Alba', 3)
    a_pluma(L, 13, 5, 205, 10.5, 2.8)
    a_pluma(L, 28, 17, 222, 11, 2.8)
    a_pluma(L, 14, 28, 180, 8, 2.2)

@icono('Alba3')              # corona solar: el sol sale bajo tus pies
def _(L):
    for a in range(0, 181, 30):
        r1 = 15.5 if a % 60 == 0 else 13
        ca, sa = math.cos(math.radians(a)), -math.sin(math.radians(a))
        ba = math.radians(a + 90)
        bx, by = math.cos(ba) * 2.2, -math.sin(ba) * 2.2
        L.p(poli((15.5 + ca * 9 + bx, 24 + sa * 9 + by), (15.5 + ca * r1 * 1.0, 24 + sa * r1), (15.5 + ca * 9 - bx, 24 + sa * 9 - by)) & rect(0, 0, 31, 24), 'Alba', 1)
        L.p(trazo([(15.5 + ca * 9, 24 + sa * 9), (15.5 + ca * (r1 - 2.5), 24 + sa * (r1 - 2.5))], 1) & rect(0, 0, 31, 24), 'Alba', 2)
    sol = elip(15.5, 24, 8.6) & rect(0, 0, 31, 24)
    L.p(sol, 'Alba', 1, cont=True)
    L.p(elip(15.5, 24, 7) & rect(0, 0, 31, 24), 'Alba', 2)
    L.p(elip(14.5, 23.5, 4.2) & rect(0, 0, 31, 24), 'Alba', 3)
    L.p(rect(2, 25, 29, 26), 'Alba', 1)
    L.p(rect(5, 25, 26, 25), 'Alba', 2)
    L.p(rect(6, 28, 25, 28), 'Alba', 0); L.p(rect(11, 29, 20, 29), 'Alba', 0)

@icono('Alba4')              # juicio del amanecer: rayo de sol hasta el horizonte
def _(L):
    L.p(poli((7, 18), (29, 2), (29, 17), (12, 28)), 'Alba', 0)
    L.p(poli((7, 19), (29, 4), (29, 15), (11, 27)), 'Alba', 1)
    L.p(poli((7, 21), (29, 6.5), (29, 12.5), (10, 26)), 'Alba', 2)
    L.p(poli((7, 22.5), (29, 8.5), (29, 10.5), (9, 24.5)), 'Alba', 3)
    L.p(elip(8, 23, 6), 'Alba', 1, cont=True)
    L.p(elip(8, 23, 4.6), 'Alba', 2)
    L.p(elip(7.4, 22.4, 2.6), 'Alba', 3)
    L.chispa([(20, 4), (25, 20), (17, 26)], 'Alba', 2)

@icono('Arco2')              # flecha perforante: atraviesa aros en fila
def _(L):
    aros = ((8, 10.5), (15, 8.5), (21, 6.5))
    for cx, ry in aros:
        L.p(aro(cx, 15.5, 3.2, ry, 1.5) & (XX < cx), 'Arco', 1)
    a_flecha(L, 2, 15.5, 0, 28, cab=8)
    for cx, ry in aros:
        m = aro(cx, 15.5, 3.2, ry, 1.5) & (XX >= cx)
        L.p(m, 'Arco', 2, cont=True)
        L.p(m & (YY < 13), 'Arco', 3)

@icono('Arco3')              # vuelo del halcón: alas de oro
def _(L):
    ala = poli((14, 17), (12, 11), (8, 5), (4, 2), (2, 4), (2, 9), (4, 12), (3, 15), (6, 16), (6, 19), (9, 19), (10, 22), (14, 22))
    for m in (ala, espejo(ala)):
        L.p(m, 'oro', 'b')
    plum = trazo([(4, 5), (10, 14)], 1) | trazo([(3, 10), (9, 16)], 1) | trazo([(7, 16), (12, 19)], 1)
    L.p(plum, 'oro', 0); L.p(espejo(plum), 'oro', 0)
    pun = rect(2, 2, 4, 5) & ala | rect(2, 13, 4, 16) & ala | rect(5, 18, 7, 20) & ala | rect(9, 20, 11, 22) & ala
    L.p(pun, 'Arco', 1); L.p(espejo(pun), 'Arco', 1)
    L.p(poli((13, 24), (18, 24), (20, 29), (15.5, 27), (11, 29)), 'oro', 'b', cont=True)
    L.p(elip(15.5, 19, 3.2, 6), 'bronce', 'b', cont=True)
    L.p(elip(15.5, 12.5, 3), 'marfil', 'o', cont=True)
    L.px([(15, 15), (16, 15), (15, 16), (16, 16)], 'oro', 1)
    L.px([(14, 12), (17, 12)], CONT)
    L.px([(15, 20), (16, 20), (15, 22), (16, 22)], 'bronce', 3)

@icono('Arco4')              # lluvia de Ra: el sol dispara sus flechas
def _(L):
    for a in range(0, 360, 45):
        ca, sa = math.cos(math.radians(a)), -math.sin(math.radians(a))
        L.p(trazo([(15.5 + ca * 4.5, 7 + sa * 4.5), (15.5 + ca * 7.6, 7 + sa * 7.6)], 2), 'oro', 1)
    L.p(elip(15.5, 7, 4.8), 'oro', 'o', cont=True)
    L.px([(14, 5), (15, 5), (14, 6)], '#ffffff')
    for x, y, lg in ((6.5, 12, 14), (24.5, 11, 14), (15.5, 16, 13.5)):
        L.p(trazo([(x, y + 1), (x, y - 5 if x != 15.5 else y - 1)], 1), 'Arco', 2)
        a_flecha(L, x, y, -90, lg, cab=6.5, asta=('Arco', 3))

@icono('Guadana2')           # cosecha: la hoja gira y te cura
def _(L):
    c = 15.5
    estela(L, arco(c, c, 11.6, 11.6, 128, 395), 5, 1, 'Guadana')
    m = trazo(arco(c, c, 11.4, 11.4, 132, 38), 6.4, 1)
    L.p(m, 'hoja_luna', 2, cont=True)
    L.p(m & elip(c, c, 11), 'hoja_luna', 1)
    L.p(m & ~elip(c, c, 13.2), 'Guadana', 3)
    L.p(m & ~elip(c, c, 12.4) & elip(c, c, 13.2), 'hoja_luna', 3)
    L.p(rect(4, 5, 9, 10), 'hueso', 'b', cont=True)
    L.p(rect(6, 7, 7, 8), 'oro', 2)
    cor = corazon(c, 15.5, 3.4)
    L.p(cor, 'rosa', 'b', cont=True)
    L.px([(13, 14), (12, 14)], '#ffffff')

@icono('Guadana3')           # media luna errante: la hoja sale volando
def _(L):
    for y, x0, x1 in ((7, 2, 10), (16, 2, 8), (25, 3, 11)):
        estela(L, [(x1, y), (x0, y)], 2.2, 0.6, 'Guadana', nucleo=False)
    m = elip(15, 16, 13.5) & ~elip(9.5, 14.5, 11.5)
    L.p(m, 'hoja_luna', 1)
    L.p(m & ~elip(13.5, 16, 13.2), 'Guadana', 1)
    L.p(m & elip(11.5, 15, 12.6), 'hoja_luna', 2)
    L.p(m & elip(10.4, 14.8, 12.2), 'hoja_luna', 3)
    L.p(m & ~elip(14.4, 16, 13.4), 'Guadana', 3)
    L.p(poli((8, 2), (13, 2), (14, 6), (9, 7)), 'hueso', 'b', cont=True)
    L.px([(11, 4)], 'oro', 2)

@icono('Guadana4')           # luna negra: una guadaña gigante baja de la luna
def _(L):
    L.p(elip(13.5, 15, 11.6), 'Guadana', 1)
    L.p(elip(13.5, 15, 10.4), 'negro', 1)
    L.p(elip(12, 13.5, 7.6), 'negro', 2)
    L.px([(9, 10), (10, 10), (9, 11), (15, 18), (16, 18), (10, 20), (17, 11)], 'negro', 3)
    L.p(aro(13.5, 15, 11.6, 11.6, 1.3) & (XX + YY < 24), 'Guadana', 3)
    L.p(trazo([(25, 4), (22, 29)], 2.4), 'hueso', 1, cont=True)
    L.p(trazo([(24.5, 4), (21.5, 29)], 1), 'hueso', 2)
    hoja = elip(16.5, 16.5, 13.5, 13.5) & ~elip(18.5, 20, 13, 13.6) & rect(0, 0, 25, 31)
    L.p(hoja, 'hoja_luna', 2, cont=True)
    L.p(hoja & ~elip(17.4, 18, 13.2, 13.4), 'hoja_luna', 3)
    L.p(hoja & elip(18.5, 19, 13, 13.6), 'Guadana', 2)
    L.p(rect(22, 2, 27, 7), 'oro', 'b', cont=True)
    L.px([(24, 4), (25, 4)], 'rojo', 2)

@icono('Dragon2')            # colmillo: las fauces se cierran
def _(L):
    L.p(poli((3, 12), (16, 11), (24, 13), (24, 19), (14, 20), (3, 20)), ['0c1c4a'], 0)
    L.p(poli((3, 14), (9, 14), (13, 16), (9, 18), (3, 18)), 'Dragon', 1)
    L.p(poli((3, 15.5), (7, 15.5), (9, 16), (7, 17), (3, 17)), 'Dragon', 2)
    L.p(trazo([(6, 5), (2, 2)], 3, 1), 'hueso', 2)
    L.p(trazo([(11, 4), (8, 2)], 2.4, 1), 'hueso', 2)
    sup = poli((2, 6), (10, 4), (19, 3), (25, 5), (29, 9), (29, 13), (26, 12), (20, 12), (12, 13), (2, 13))
    L.p(sup, 'jade', 'b')
    L.p(poli((12, 4), (19, 4), (24, 6), (18, 6), (12, 6)), 'jade', 3)
    inf = poli((2, 19), (12, 19), (20, 20), (26, 20), (29, 19), (28, 24), (23, 28), (14, 29), (2, 27))
    L.p(inf, 'jade', 'b')
    L.p(poli((2, 23), (14, 24), (24, 23), (23, 28), (14, 29), (2, 27)), 'jadeosc', 2)
    for x, h in ((26.5, 5), (21.5, 3.6), (17, 2.6)):
        L.p(poli((x - 1, 12), (x + 1, 12), (x, 12 + h)), [hx('ffffff')], 0, cont=True)
    for x, h in ((24, 4.6), (19, 3), (14.5, 2.2)):
        L.p(poli((x - 1, 20), (x + 1, 20), (x, 20 - h)), [hx('ffffff')], 0, cont=True)
    L.oscuro(trazo([(12, 6), (19, 7)], 1))
    L.p(rect(14, 8, 18, 9), ['fff27a'], 0)
    L.px([(17, 8), (17, 9)], CONT)
    L.px([(26, 8), (27, 9)], 'jade', 0)
    L.px([(5, 8), (8, 9), (6, 10), (5, 23), (8, 22)], 'jade', 3)

@icono('Dragon3')            # espiral ascendente: el dragón sube enroscado
def _(L):
    n = 120
    def pt(i):
        t = i / n
        th = 2 * math.pi * 2.25 * t + 2.9
        return (14.5 + (10.5 - 5 * t) * math.cos(th), 26.5 - 15 * t + 2.6 * math.sin(th)), math.sin(th) > 0
    P = [pt(i) for i in range(n + 1)]
    def tramos(delante):
        out, cur = [], []
        for (p, fr) in P:
            if fr == delante:
                cur.append(p)
            elif cur:
                out.append(cur); cur = []
        if cur:
            out.append(cur)
        return out
    for tr in tramos(False):
        L.p(trazo(tr, 2.6), 'jadeosc', 1)
    for tr in tramos(True):
        if len(tr) < 3:
            continue
        m = trazo(tr, 4.4)
        L.p(m, 'jade', 'b', cont=True)
        L.p(trazo([(x, y + 1.5) for x, y in tr], 1.2) & m, 'Dragon', 1)
    cabeza_dragon(L, 11, 2)
    L.chispa([(27, 16), (3, 12), (28, 26)], 'Dragon', 2)

@icono('Dragon4')            # dragón celeste: un dragón entero que vuela
def _(L):
    pts = suave([(28, 29), (22, 25), (15, 23), (8, 21), (4, 15), (7, 9), (13, 8)], 10)
    for i in (20, 28, 36, 44, 52):
        x, y = pts[i]
        dx, dy = x - 14, y - 15
        d = math.hypot(dx, dy)
        L.p(trazo([(x + dx / d * 2, y + dy / d * 2), (x + dx / d * 5, y + dy / d * 5)], 2, 1), 'Dragon', 2)
    m = trazo(pts, 1.2, 6)
    L.p(m, 'jade', 'b')
    L.p(trazo([(x + 1.3, y - 1.3) if i < 30 else (x + 1.6, y + 0.6) for i, (x, y) in enumerate(pts)], 1.4, 1.4, ini=0.15, fin=0.9) & m, 'Dragon', 1)
    cabeza_dragon(L, 11, 3)
    L.p(trazo([(27, 10), (29, 13), (28, 17)], 1.4, 1), 'oro', 2)

@icono('Fuego2')             # bola ígnea
def _(L):
    for p, g in (((3, 4), 7), ((2, 13), 6), ((12, 2), 6)):
        llama(L, (19, 19), p, g + 4, tonos=(0, 1, 2))
    L.p(elip(19, 19, 9.4), 'Fuego', 0)
    L.p(elip(19, 19, 8.4), 'Fuego', 1)
    L.p(elip(19.6, 19.6, 6.2), 'Fuego', 2)
    L.p(elip(20.4, 20.4, 3.4), 'Fuego', 3)
    L.p(trazo([(8, 8), (15, 15)], 2.5, 1), 'Fuego', 2)
    L.p(trazo([(6, 15), (12, 18)], 2, 1), 'Fuego', 2)
    L.p(trazo([(15, 6), (18, 12)], 2, 1), 'Fuego', 2)

@icono('Fuego3')             # anillo de llamas
def _(L):
    cx, cy, rx, ry = 15.5, 20.5, 12, 6
    for a in (25, 50, 75, 105, 130, 155):       # llamas de atrás
        x, y = cx + rx * math.cos(math.radians(a)), cy - ry * math.sin(math.radians(a))
        llama(L, (x, y), (x + 1, y - 11 - (70 < a < 110) * 3), 5.5, tonos=(0, 1, 2))
    L.p(elip(cx, cy, rx + 1.5, ry + 1.5), 'Fuego', 0)
    L.p(elip(cx, cy - 0.5, rx - 2.5, ry - 2), 'negro', 1)
    L.p(aro(cx, cy, rx + 1.5, ry + 1.5, 3.2) & (YY > cy - 1), 'Fuego', 1)
    L.p(aro(cx, cy, rx + 0.6, ry + 0.6, 1.4) & (YY > cy), 'Fuego', 2)
    for a, h in ((180, 6), (212, 5), (245, 5), (295, 5), (328, 5), (0, 6)):   # llamas de delante
        x, y = cx + rx * math.cos(math.radians(a)), cy - ry * math.sin(math.radians(a))
        llama(L, (x, y + 1.5), (x + 1, y - h), 5.5, medio=(x - 0.6, y - h * 0.45))

@icono('Fuego4')             # meteoro
def _(L):
    llama(L, (11, 20), (28, 2), 17, tonos=(0, 1, 2))
    llama(L, (13, 18), (29, 9), 9, tonos=(1, 2, 3))
    llama(L, (11, 16), (21, 2), 9, tonos=(1, 2, 3))
    L.p(elip(10.5, 20.5, 8.6), 'Fuego', 2)
    L.p(elip(10.5, 20.5, 7.2), 'roca', 'o', cont=True)
    L.p(elip(12, 18, 1.6), 'roca', 0); L.p(elip(8, 23, 1.3), 'roca', 0)
    L.lin([(5, 19), (8, 20), (9, 18)], 'Fuego', 1)
    L.lin([(11, 25), (13, 23), (15, 24)], 'Fuego', 1)
    L.px([(13, 14), (6, 16)], 'roca', 3)

def pico_hielo(L, bx0, bx1, by, ax, ay, mat='Hielo'):
    """cristal en punta: cara clara a la izquierda, cara media a la derecha"""
    mx = (bx0 + bx1) / 2 + (ax - (bx0 + bx1) / 2) * 0.3
    L.p(poli((bx0, by), (ax, ay), (bx1, by)), mat, 1, cont=True)
    L.p(poli((bx0, by), (ax, ay), (mx, by)), mat, 2)
    L.p(poli((mx + 1.5, by), (ax, ay + 2), (bx1, by)), mat, 0)
    L.p(poli((mx, by), (ax, ay), (mx + 1.5, by)), mat, 1)
    L.p(trazo([(bx0 + 1.2, by - 1), (ax, ay + 1.5)], 1), mat, 3)

@icono('Hielo2')             # picos de hielo en fila
def _(L):
    pico_hielo(L, 2, 9, 28, 5, 17)
    pico_hielo(L, 17, 29, 28, 25, 2)
    pico_hielo(L, 7, 19, 28, 13, 9)
    L.p(rect(2, 28, 29, 29), 'Hielo', 0)
    L.px([(4, 28), (5, 28), (11, 28), (12, 28), (13, 28), (22, 28), (23, 28)], 'Hielo', 2)

@icono('Hielo3')             # paso helado: punta de hielo que se desliza
def _(L):
    for y, x0 in ((9, 3), (15.5, 2), (22, 4)):
        L.p(trazo([(15, y), (x0, y)], 3, 0.8), 'Hielo', 0)
        L.p(trazo([(15, y), (x0 + 3, y)], 1.2, 0.8), 'Hielo', 1)
    L.p(rect(2, 27, 26, 28), 'Hielo', 0)
    L.p(rect(4, 27, 22, 27), 'Hielo', 2)
    A, B, Cc, D = (29, 15.5), (18, 5), (11, 15.5), (18, 26)
    L.p(poli(A, B, Cc, D), 'Hielo', 1, cont=True)
    L.p(poli(A, B, (19, 15.5)), 'Hielo', 2)
    L.p(poli(B, Cc, (19, 15.5)), 'Hielo', 3)
    L.p(poli(Cc, D, (19, 15.5)), 'Hielo', 1)
    L.p(poli(A, D, (19, 15.5)), 'Hielo', 0)
    L.p(trazo([B, (19, 15.5), D], 1) | trazo([Cc, A], 1), 'Hielo', 2)
    L.p(trazo([(17, 8), (13, 14.5)], 1), [hx('ffffff')], 0)
    L.chispa([(25, 6), (27, 24), (8, 4)], '#ffffff')

@icono('Hielo4')             # ventisca
def _(L):
    estela(L, arco(15.5, 15.5, 12.5, 12.5, 100, 200), 1, 3.6, 'Hielo', nucleo=False, t=(0, 1, 2))
    estela(L, arco(15.5, 15.5, 12.5, 12.5, 280, 380), 1, 3.6, 'Hielo', nucleo=False, t=(0, 1, 2))
    cx, cy = 15.5, 15.5
    m = vacio()
    for a in (90, 30, 150):
        ca, sa = math.cos(math.radians(a)), -math.sin(math.radians(a))
        m |= trazo([(cx - ca * 10.5, cy - sa * 10.5), (cx + ca * 10.5, cy + sa * 10.5)], 2)
        for sg in (-1, 1):
            bx, by = cx + sg * ca * 6.5, cy + sg * sa * 6.5
            for da in (-55, 55):
                cb, sb = math.cos(math.radians(a + da)), -math.sin(math.radians(a + da))
                m |= trazo([(bx, by), (bx + sg * cb * 3.6, by + sg * sb * 3.6)], 1.6)
    L.p(m, 'Hielo', 2, cont=True)
    L.p(m & (XX + YY < 30), 'Hielo', 3)
    L.p(elip(cx, cy, 2.6), 'Hielo', 1, cont=True)
    L.p(elip(cx, cy, 1.2), 'Hielo', 3)

def rayo(L, pts, g0, g1, fam='Rayo', nucleo='#ffffff'):
    L.p(trazo(pts, g0 + 2, g1 + 1.5), fam, 1)
    L.p(trazo(pts, g0, g1), fam, 2)
    L.p(trazo(pts, max(g0 - 2, 1), 1), nucleo if isinstance(nucleo, list) else [nucleo] * 4, 0)

@icono('Rayo2')              # relámpago: un rayo cae del cielo
def _(L):
    oro4 = ['c8862a', 'ffd778', 'fff4c0', 'ffffff']
    L.p(aro(12.5, 26.5, 11, 2.8, 1.4), 'Rayo', 1)
    L.p(poli((19, 2), (8, 15), (14, 15.5), (9, 27), (25, 11), (18, 10.5), (26, 2)), 'Rayo', 1)
    L.p(poli((20, 3), (10.5, 14.2), (16.5, 14.6), (12.5, 22.5), (22.5, 12.2), (16, 11.6), (24, 3)), 'Rayo', 2)
    L.p(trazo([(21.5, 4), (13.5, 13), (18, 13.4), (11.5, 24)], 1.6), 'Rayo', 3)
    L.p(estrella(10, 25.5, 5.6, 2), oro4, 1, cont=True)
    L.p(estrella(10, 25.5, 3.4, 1.4), oro4, 3)
    L.chispa([(3, 19), (21, 21), (24, 17)], oro4[1])

@icono('Rayo3')              # parpadeo: cruzas el campo hecho un rayo
def _(L):
    pts = [(2, 24), (10, 15), (11, 21), (19, 11), (20, 17), (25, 9)]
    L.p(trazo(pts, 2, 5.5), 'Rayo', 1)
    L.p(trazo(pts, 1, 3), 'Rayo', 2)
    L.p(trazo(pts, 1, 1.2, ini=0.3), 'Rayo', 3)
    L.p(estrella(24.5, 8.5, 6.5, 2.2), ['ffd778', 'ffd778', 'fff4c0', 'ffffff'], 1, cont=True)
    L.p(estrella(24.5, 8.5, 4, 1.5), ['ffd778', 'ffd778', 'fff4c0', 'ffffff'], 3)
    for x, y, s in ((4, 12, 2), (8, 7, 1), (14, 27, 2), (22, 25, 1)):
        L.p(rect(x, y, x + s, y + s), 'Rayo', 1)

@icono('Rayo4')              # tormenta: nube y rayos alrededor
def _(L):
    oro4 = ['c8862a', 'ffd778', 'fff4c0', 'ffffff']
    for pts in ([(7, 14), (4, 20), (8, 20), (4, 27)], [(24, 14), (27, 19), (23, 20), (27, 27)]):
        L.p(trazo(pts, 2.6, 1.2), oro4, 1)
        L.p(trazo(pts, 1, 1), oro4, 2)
    pts = [(17, 14), (12, 21), (17, 21), (13, 29)]
    L.p(trazo(pts, 3.6, 1.4), oro4, 1)
    L.p(trazo(pts, 1.6, 1), oro4, 3)
    nube = elip(8, 10, 5.5) | elip(15, 7.5, 6) | elip(22.5, 9.5, 6) | rect(4, 10, 27, 14)
    L.p(nube, 'nube', 'b', cont=True)
    L.p((elip(8, 12, 4) | elip(15.5, 11.5, 5) | elip(22.5, 12, 4.5)) & rect(0, 12, 31, 14), 'nube', 0)
    L.p(elip(13.5, 6, 3, 2), 'nube', 3); L.px([(6, 8), (7, 7), (21, 6), (22, 6)], 'nube', 3)

def greca(L, x, y, col, t=2, s=1):
    """espiral cuadrada de 7x7 (la greca del guardián)"""
    pts = []
    for i in range(7):
        pts += [(x + i, y), (x, y + i), (x + i, y + 6)]
    for i in range(5):
        pts += [(x + 6, y + 2 + i), (x + 2 + i, y + 2)]
    pts += [(x + 2, y + 3), (x + 2, y + 4), (x + 3, y + 4), (x + 4, y + 4)]
    L.px(pts, col, t)

@icono('Runas2')             # círculo rúnico: sello de luz
def _(L):
    c = 15.5
    L.p(aro(c, c, 13.6, 13.6, 2.6), 'Runas', 1)
    L.p(aro(c, c, 13.0, 13.0, 1.2), 'Runas', 2)
    L.p(aro(c, c, 9.4, 9.4, 1.2), 'Runas', 0)
    for a in range(0, 360, 45):
        x, y = c + 13 * math.cos(math.radians(a)), c - 13 * math.sin(math.radians(a))
        if a % 90 == 0:
            L.p(poli((x - 2.5, y), (x, y - 2.5), (x + 2.5, y), (x, y + 2.5)), 'turq', 2, cont=True)
            L.px([(x, y)], 'turq', 3)
        else:
            L.px([(x, y)], 'Runas', 3)
    L.p(rect(10, 10, 21, 21), 'piedra', 'b')
    greca(L, 12, 12, 'Runas', 2)
    L.px([(15, 15), (16, 15), (15, 16)], 'Runas', 3)

@icono('Runas3')             # salto del coloso: caes como una roca
def _(L):
    for x, y0 in ((10, 2), (15.5, 2), (21, 2)):
        estela(L, [(x, 13), (x, y0)], 4.4, 1, 'Runas', nucleo=False)
    L.p(aro(15.5, 26.5, 13.5, 3, 1.5), 'Runas', 1)
    L.p(poli((2, 25), (5, 21), (7, 25)), 'piedra', 'b'); L.p(poli((24, 25), (27, 20), (29, 25)), 'piedra', 'b')
    L.p(rect(7, 9, 24, 26), 'piedra', 'b', cont=True)
    L.p(rect(7, 9, 24, 11) | rect(7, 24, 24, 26), 'oro', 'b', cont=True)
    g = greca_m(12, 14, 1)
    L.p(mueve(g, 1, 1), 'piedra', 0)
    L.p(g, 'Runas', 2)
    L.px([(9, 14), (22, 21)], 'piedra', 0)

@icono('Runas4')             # despertar del coloso: el suelo se parte en tres oleadas
def _(L):
    def cresta(x0, x1, base, alt, n, desf):
        w = (x1 - x0) / n
        m = rect(x0, base - 1, x1, base)
        for i in range(n):
            h = alt * (0.65 + 0.35 * ((i * 7 + desf) % 3) / 2)
            cx = x0 + w * (i + 0.5)
            m |= poli((cx - w * 0.62, base), (cx + ((i + desf) % 2 - 0.5) * 1.5, base - h), (cx + w * 0.62, base))
        return m
    for x0, x1, base, alt, n, d in ((8, 23, 11, 6.5, 3, 1), (5, 26, 19, 7.5, 4, 0), (2, 29, 28, 8.5, 4, 2)):
        L.p(rect(x0, base, x1, base + 1), 'Runas', 2)
        L.p(rect(x0 + 2, base, x1 - 2, base), 'Runas', 3)
        m = cresta(x0, x1, base - 1, alt, n, d)
        L.p(m, 'piedra', 'b', cont=True)
        L.p(m & mueve(m, 2, 0) & mueve(m, 0, 2) & ~mueve(m, -3, 0), 'piedra', 0)

@icono('Maldicion2')         # plaga de arena: remolino
def _(L):
    capas = ((26.5, 3.2, 1), (22, 5.5, -1), (17, 8, 1.5), (11.5, 10.5, -1), (6, 12.5, 0.5))
    for y, rx, dx in capas:
        cx = 15.5 + dx
        m = elip(cx, y, rx, 2.9)
        L.p(m, 'arena', 'b', cont=True)
        L.p(trazo([(cx - rx * 0.55, y - 0.6), (cx + rx * 0.2, y - 0.9)], 1), 'arena', 3)
        L.p(trazo([(cx - rx * 0.2, y + 1.4), (cx + rx * 0.7, y + 0.8)], 1), 'arena', 0)
    for x, y in ((3, 20), (27, 17), (6, 27), (26, 25)):
        L.p(rect(x, y, x + 1, y + 1), 'Maldicion', 1)
    L.px([(28, 22), (4, 15), (24, 28)], 'Maldicion', 2)

@icono('Maldicion3')         # paso de la momia: momia que se lanza con los brazos por delante
def _(L):
    for pts in ([(14, 13), (7, 9), (2, 11)], [(13, 19), (6, 21), (2, 18)], [(13, 24), (8, 27), (3, 26)]):
        s = suave(pts)
        L.p(trazo(s, 2.6, 1.4), 'venda', 'b')
    L.p(trazo([(15, 22), (12, 29)], 3.4), 'venda', 'b')
    L.p(trazo([(19, 22), (22, 29)], 3.4), 'venda', 'b')
    L.p(poli((13, 11), (22, 11), (22, 23), (12, 24)), 'venda', 'b', cont=True)
    for y in (14, 18):
        L.p(trazo([(20, y), (28, y - 1)], 3.2), 'venda', 'b', cont=True)
        L.px([(29, y - 1), (29, y - 2)], 'Maldicion', 1)
    L.p(elip(18.5, 7, 4.8, 4.6), 'venda', 'b', cont=True)
    L.p(rect(16, 6, 23, 8), 'negro', 0)
    L.px([(18, 7), (21, 7)], 'Maldicion', 2)
    for a, b in (((13, 14), (20, 12)), ((13, 18), (21, 20)), ((13, 22), (20, 22)), ((15, 4), (22, 4)), ((15, 10), (21, 10))):
        L.oscuro(trazo([a, b], 1))
    L.chispa([(26, 6), (27, 24), (6, 5)], 'Maldicion', 2)

@icono('Maldicion4')         # juicio del faraón: vendas malditas que atrapan
def _(L):
    for pts in ([(10, 10), (5, 7), (3, 2)], [(21, 10), (25, 5), (29, 4)], [(9, 21), (4, 23), (2, 28)], [(22, 21), (27, 24), (28, 29)]):
        L.p(trazo(suave(pts), 3), 'venda', 'b')
    L.p(elip(15.5, 15.5, 10.4), 'venda', 'b', cont=True)
    for k in (-9, -3, 9, 15):
        L.oscuro(trazo([(5, 15.5 + k * 0.6 - 3), (26, 15.5 + k * 0.6 + 3)], 1) & elip(15.5, 15.5, 10))
    ojo = poli((8, 15.5), (12, 12), (19, 12), (23, 15.5), (19, 19), (12, 19))
    L.p(ojo, 'negro', 0)
    L.p(elip(15.5, 15.5, 4.2, 3), 'Maldicion', 1)
    L.p(elip(15.5, 15.5, 2.6, 2.4), 'Maldicion', 2)
    L.p(rect(15, 13, 16, 18), 'negro', 0)
    L.px([(14, 14)], '#ffffff')

@icono('Sombra2')            # orbe del vacío: atrae
def _(L):
    c = 15.5
    for a in (20, 110, 200, 290):
        pts = [(c + (14 - 6.5 * k / 10) * math.cos(math.radians(a + k * 9)), c - (14 - 6.5 * k / 10) * math.sin(math.radians(a + k * 9))) for k in range(11)]
        estela(L, pts, 0.8, 3.4, 'Sombra', nucleo=False, t=(1, 2, 3))
    L.p(elip(c, c, 9), 'Sombra', 2)
    L.p(elip(c, c, 7.8), 'Sombra', 1)
    L.p(elip(c + 0.6, c + 0.6, 6.4), 'Sombra', 0)
    L.p(elip(c + 1, c + 1, 4.6), 'negro', 0)
    L.p(aro(c, c, 9, 9, 1.2) & (XX + YY < 27), 'Sombra', 3)
    L.px([(12, 11), (13, 11), (12, 12)], 'Sombra', 3)

@icono('Sombra3')            # paso sombrío: sombra encapuchada que se lanza
def _(L):
    capa = poli((19, 3), (24, 3), (27, 7), (28, 13), (26, 18), (27, 23), (25, 29), (20, 26), (16, 29), (14, 24),
                (8, 27), (10, 21), (2, 22), (8, 16), (2, 13), (10, 11), (13, 6))
    L.p(capa, 'Sombra', 1)
    L.p(capa & mueve(capa, -3, 0) & mueve(capa, 0, 2), 'Sombra', 0)
    L.p(capa & ~mueve(capa, 1, 1) | capa & ~mueve(capa, 0, 1), 'Sombra', 2)
    L.p(capa & ~mueve(capa, -1, 1) & (XX > 22), 'Sombra', 3)
    L.p(elip(22, 9.5, 3.8, 3.6), 'negro', 0)
    L.px([(20, 9), (20, 10), (23, 9), (23, 10)], 'Sombra', 3)
    L.px([(20, 9), (23, 9)], '#ffffff')
    for y, x0, x1 in ((8, 3, 9), (18, 2, 5), (27, 3, 6)):
        L.p(trazo([(x1, y), (x0, y)], 1.8, 0.8), 'Sombra', 2)

@icono('Sombra4')            # eclipse: oscuridad que explota
def _(L):
    c = 15.5
    for a in range(0, 360, 45):
        r1 = 14.5 if a % 90 == 0 else 12.5
        ca, sa = math.cos(math.radians(a)), -math.sin(math.radians(a))
        ba = math.radians(a + 90)
        bx, by = math.cos(ba) * 2.6, -math.sin(ba) * 2.6
        L.p(poli((c + ca * 7 + bx, c + sa * 7 + by), (c + ca * r1, c + sa * r1), (c + ca * 7 - bx, c + sa * 7 - by)), 'Sombra', 2)
        L.p(trazo([(c + ca * 8, c + sa * 8), (c + ca * (r1 - 3), c + sa * (r1 - 3))], 1), 'Sombra', 3)
    L.p(elip(c, c, 9.2), 'Sombra', 3)
    L.p(elip(c, c, 8.2), [hx('ffffff')] * 4, 0)
    L.p(elip(c + 0.5, c + 0.5, 7.2), 'negro', 0)
    L.p(aro(c + 0.5, c + 0.5, 7.2, 7.2, 1.2) & (XX + YY > 36), 'negro', 2)

def planeta(L, cx, cy, r, bandas=('Cosmos',)):
    L.p(elip(cx, cy, r), ['8a2a9c', 'ff5adc', 'ff9ae8', 'ffe0f6'], 'o')
    m = elip(cx, cy, r)
    L.p(m & ((YY == int(cy - r * 0.35)) | (YY == int(cy + r * 0.3)) | (YY == int(cy + r * 0.3) + 1)), ['8a2a9c', 'c83cb4'], 1)
    L.p(m & ~elip(cx - 1, cy - 1, r), ['8a2a9c'], 0)

@icono('Cosmos2')            # anillos de Saturno que se abren
def _(L):
    c = 15.5
    anillos = ((14.5, 7.4, ['1c6a9c', '5adcff', 'e6fbff']), (10.8, 5.2, ['8a2a9c', 'ff5adc', 'ffc0f0']), (7.2, 3, ['a8742a', 'ffe27a', 'ffffff']))
    for rx, ry, rp in anillos:
        L.p(aro(c, c, rx, ry, 1.7) & (YY < c), rp, 0)
    planeta(L, c, c, 4.6)
    for rx, ry, rp in anillos:
        fr = aro(c, c, rx, ry, 1.7) & (YY >= c)
        L.p(fr, rp, 1, cont=True)
        L.p(fr & (XX < c + 2) & (YY > c + ry * 0.5), rp, 2)
    L.chispa([(4, 4), (27, 27), (26, 4), (5, 27)], '#ffffff')

@icono('Cosmos3')            # salto estelar: estrella fugaz
def _(L):
    L.p(trazo([(22, 9), (2, 29)], 7, 0.8), 'Cosmos', 0)
    L.p(trazo([(21, 12), (4, 29)], 3, 0.8), 'Cosmos', 1)
    L.p(trazo([(19, 8), (5, 22)], 3, 0.8), 'Cosmos', 2)
    L.p(trazo([(21, 10), (10, 21)], 1.6, 0.8), 'Cosmos', 3)
    L.p(estrella(21.5, 9.5, 8, 3), 'Cosmos', 2, cont=True)
    L.p(estrella(21.5, 9.5, 5.5, 2.2), 'Cosmos', 3)
    L.p(elip(21.5, 9.5, 1.6), [hx('ffffff')], 0)
    L.chispa([(6, 6), (27, 24), (11, 3)], 'Cosmos', 3)

@icono('Cosmos4')            # agujero negro: remolino que se lo traga todo
def _(L):
    c = 15.5
    for a0, rp in ((0, 2), (180, 1)):
        pts = [(c + (4 + 10 * k / 30) * math.cos(math.radians(a0 + k * 11)), c - (4 + 10 * k / 30) * math.sin(math.radians(a0 + k * 11))) for k in range(31)]
        L.p(trazo(pts, 5, 1), 'Cosmos', rp)
        L.p(trazo(pts, 2, 0.6, fin=0.7), 'Cosmos', 3 if rp == 2 else 2)
    L.p(elip(c, c, 7), 'Cosmos', 3)
    L.p(elip(c, c, 6), 'Cosmos', 1)
    L.p(elip(c, c, 5), 'negro', 0)
    L.p(aro(c, c, 5, 5, 1.1) & (XX + YY > 34), 'negro', 2)
    L.chispa([(4, 4), (27, 6), (5, 27), (27, 27)], '#ffffff')

# ================================================================== BOTONES (marfil y turquesa)
def bota(L, x, y, mat='marfil', suela='turq'):
    """bota de perfil con la punta a la derecha; (x,y) esquina de arriba de la caña"""
    m = poli((x, y + 1), (x + 7, y + 1), (x + 7, y + 9), (x + 13, y + 11), (x + 15, y + 14), (x + 15, y + 16), (x, y + 16))
    L.p(m, mat, 'b')
    L.p(rect(x - 1, y, x + 8, y + 2), suela, 'b', cont=True)
    L.p(rect(x - 1, y + 16, x + 15, y + 17), suela, 0, cont=True)
    L.p(rect(x - 1, y + 16, x + 15, y + 16), suela, 1)
    L.oscuro(trazo([(x + 1, y + 11), (x + 6, y + 11)], 1))
    L.px([(x + 9, y + 12), (x + 10, y + 12)], mat, 3)

def ala(L, x, y, mat='turq'):
    """alita de tres plumas que sale de (x,y) hacia arriba y atrás"""
    plumas = (((0, 0), (-5, -1), (-11, -8), (-6, -6), (-2, -4)),
              ((0, -1), (-3, -5), (-7, -11), (-3, -9), (1, -4)),
              ((1, -2), (0, -7), (-1, -12), (2, -9), (3, -3)))
    for pl in plumas:
        L.p(poli(*[(x + a, y + b) for a, b in pl]), mat, 'b', cont=True)

@icono('Esquivar')
def _(L):
    for y, x0, x1 in ((19, 2, 9), (23, 4, 10), (27, 2, 9)):
        L.p(trazo([(x1, y), (x0, y)], 2.2, 0.8), 'turq', 1)
    bota(L, 13, 11)
    ala(L, 14, 15, 'turq')

@icono('PasoVeloz')          # te desvaneces en cuadritos y apareces más allá
def _(L):
    def galon(x):
        return poli((x, 5), (x + 5, 5), (x + 12, 15.5), (x + 5, 26), (x, 26), (x + 7, 15.5))
    g1 = galon(7)
    cuad = ((XX // 3 + YY // 3) % 2 == 0)
    L.p(g1 & cuad, 'turq', 1)
    L.p(galon(16), 'marfil', 'b')
    for x, y, s in ((3, 8, 2), (2, 15, 3), (4, 22, 2), (6, 12, 1), (7, 19, 1), (2, 27, 1), (3, 4, 1)):
        L.p(rect(x, y, x + s - 1, y + s - 1), 'turq', 2 if s == 3 else 1)

@icono('Fijar')              # retícula con ojo
def _(L):
    for sx in (0, 1):
        for sy in (0, 1):
            x = 2 if sx == 0 else 29
            y = 2 if sy == 0 else 29
            dx = 1 if sx == 0 else -1
            dy = 1 if sy == 0 else -1
            m = rect(min(x, x + dx * 7), min(y, y + dy * 2), max(x, x + dx * 7), max(y, y + dy * 2)) | \
                rect(min(x, x + dx * 2), min(y, y + dy * 7), max(x, x + dx * 2), max(y, y + dy * 7))
            L.p(m, 'turq', 'b')
    ojo = poli((5, 15.5), (11, 10), (20, 10), (26, 15.5), (20, 21), (11, 21))
    L.p(ojo, 'marfil', 'b')
    L.p(elip(15.5, 15.5, 4.6), 'turq', 'o', cont=True)
    L.p(elip(15.5, 15.5, 2), 'negro', 0)
    L.px([(14, 14)], '#ffffff')

@icono('Candado')
def _(L):
    L.p(aro(15.5, 11, 7.5, 8, 3) & rect(0, 0, 31, 12), 'hierro', 'b')
    L.p(rect(8, 11, 10, 15) | rect(21, 11, 23, 15), 'hierro', 'b')
    L.p(rect(5, 14, 26, 29), 'hierro', 'b', cont=True)
    L.p(rect(5, 14, 26, 16) | rect(5, 27, 26, 29), 'oro', 'b', cont=True)
    L.p(elip(15.5, 20.5, 3.4), 'oro', 'o', cont=True)
    L.p(elip(15.5, 20, 1.2) | rect(15, 20, 16, 23), 'negro', 0)
    L.px([(7, 18), (24, 18), (7, 25), (24, 25)], 'hierro', 3)

@icono('Menu')               # morral de cazador
def _(L):
    L.p(aro(15.5, 10, 8.5, 8, 2.4) & rect(0, 0, 31, 10), 'cuero', 'b')
    L.p(poli((5, 11), (26, 11), (28, 16), (28, 26), (25, 29), (6, 29), (3, 26), (3, 16)), 'cuero', 'b', cont=True)
    L.p(poli((4, 11), (27, 11), (28, 17), (22, 21), (15.5, 22), (9, 21), (3, 17)), 'cuero', 'b', cont=True)
    L.p(poli((5, 12), (26, 12), (26, 13), (5, 13)), 'cuero', 3)
    L.p(rect(13, 19, 18, 25), 'oro', 'b', cont=True)
    L.p(rect(15, 21, 16, 23), 'cuero', 0)
    L.px([(6, 25), (8, 26), (25, 25), (23, 26)], 'cuero', 3)
    L.p(rect(7, 15, 8, 16) | rect(23, 15, 24, 16), 'turq', 2)

# ================================================================== piezas comunes
def greca_m(x, y, s=1):
    """máscara de la greca (espiral cuadrada de 7x7) ampliada s veces"""
    g = ["#######",
         "#......",
         "#.#####",
         "#.#...#",
         "#.###.#",
         "#.....#",
         "#######"]
    m = vacio()
    for j, fila in enumerate(g):
        for i, ch in enumerate(fila):
            if ch == '#':
                m |= rect(x + i * s, y + j * s, x + i * s + s - 1, y + j * s + s - 1)
    return m

def corazon(cx, cy, r):
    return elip(cx - r * 0.95, cy - r * 0.5, r) | elip(cx + r * 0.95, cy - r * 0.5, r) | \
        poli((cx - r * 1.9, cy - r * 0.15), (cx + r * 1.9, cy - r * 0.15), (cx, cy + r * 2.1))

def engranaje(cx, cy, r1, r2, n=8, ancho=2.2):
    m = elip(cx, cy, r2)
    for i in range(n):
        a = math.radians(i * 360 / n)
        ca, sa = math.cos(a), -math.sin(a)
        px_, py_ = -sa * ancho, ca * ancho
        m |= poli((cx + ca * (r2 - 1) + px_, cy + sa * (r2 - 1) + py_), (cx + ca * r1 + px_ * 0.7, cy + sa * r1 + py_ * 0.7),
                  (cx + ca * r1 - px_ * 0.7, cy + sa * r1 - py_ * 0.7), (cx + ca * (r2 - 1) - px_, cy + sa * (r2 - 1) - py_))
    return m

def calavera(L, cx, cy, s=1.0, mat='hueso', ojo=None):
    """calavera de frente; s = escala (1 ≈ 16 px de ancho)"""
    cr = elip(cx, cy, 8 * s, 7 * s) | rect(cx - 5 * s, cy + 3 * s, cx + 5 * s, cy + 10 * s)
    L.p(cr, mat, 'b', cont=True)
    for sg in (-1, 1):
        L.p(elip(cx + sg * 3.6 * s, cy + 1 * s, 2.5 * s, 2.7 * s), 'negro', 0)
        if ojo:
            L.px([(cx + sg * 3.6 * s, cy + 1.4 * s)], ojo, 2)
    L.px([(cx - 0.5, cy + 5 * s), (cx + 0.5, cy + 5 * s), (cx - 0.5, cy + 4 * s)], CONT)
    for dx in (-3, 0, 3):
        L.oscuro(rect(cx + dx * s, cy + 7.5 * s, cx + dx * s, cy + 10 * s))
    L.px([(cx - 4 * s, cy - 4 * s), (cx - 3 * s, cy - 5 * s)], mat, 3)

def frasco(L, liq, simbolo=None):
    """poción: frasco redondo con corcho"""
    L.p(rect(12, 3, 19, 6), 'madera', 'b')
    L.p(rect(11, 7, 20, 9), 'gris', 'b', cont=True)
    L.p(rect(13, 9, 18, 13), 'gris', 2)
    cuerpo = elip(15.5, 19.5, 10, 9.5)
    L.p(cuerpo, 'gris', 2, cont=True)
    L.p(cuerpo & ero(cuerpo) & (YY >= 15), liq, 'o', c=(15.5, 21, 9))
    L.p(cuerpo & ero(cuerpo) & (YY == 15), liq, 3)
    L.p(trazo(arco(15.5, 19.5, 7.5, 7.2, 110, 170), 1.6), [hx('ffffff')], 0)
    L.px([(21, 25), (22, 24)], liq, 3)
    L.px([(9, 13), (22, 13)], 'gris', 1)

# ================================================================== FAMILIAS
@icono('Espada')
def _(L):
    a_espada(L, 5, 26, 45, 31.5, ancho=5.2, gw=13)

@icono('Lanza')
def _(L):
    L.p(poli((19, 14), (25, 17), (21, 19), (23, 22), (18, 19)), 'morado', 'b')
    a_lanza(L, 3, 28, 45, 36, g=2.4, pico=11)

@icono('Martillo')
def _(L):
    a_martillo(L, 15.5, 29, 90, 18.5, hw=12.5, hh=6.5)
    L.px([(8, 8), (9, 13), (20, 14), (22, 7)], 'arenisca', 0)
    L.p(rect(6, 14, 8, 16), 'verde', 1)

@icono('Alba')               # hoja marfil, guarda de oro con alas y ojo rosa
def _(L):
    L.p(poli((13, 5), (15.5, 2), (18, 5), (18, 18), (13, 18)), 'marfil', 1)
    L.p(poli((13, 5), (15.5, 2), (15.5, 18), (13, 18)), 'marfil', 2)
    L.p(rect(14, 5, 14, 17), 'marfil', 3)
    L.p(rect(15, 6, 16, 17), 'oro', 2)
    L.p(rect(14, 22, 17, 26), 'marfil', 'b')
    L.p(rect(14, 24, 17, 24), 'oro', 1)
    L.p(elip(15.5, 27.5, 2), 'oro', 'o', cont=True)
    al = poli((14, 18), (9, 17), (4, 13), (2, 14), (3, 18), (5, 19), (4, 21), (7, 22), (8, 24), (12, 22), (14, 22))
    for m in (al, espejo(al)):
        L.p(m, 'oro', 'b', cont=True)
    L.oscuro(trazo([(5, 16), (9, 20)], 1)); L.oscuro(trazo([(26, 16), (22, 20)], 1))
    L.p(elip(15.5, 19.5, 4.2), 'oro', 'o', cont=True)
    L.p(elip(15.5, 19.5, 2.6), 'rosa', 2)
    L.p(rect(15, 18, 16, 21), 'negro', 0)
    L.px([(14, 18)], '#ffffff')

@icono('Arco')               # arco dorado con sol y flecha
def _(L):
    pts = arco(6, 15.5, 13, 13.5, -78, 78)
    L.lin([(8.6, 2.5), (8.6, 28.5)], 'gris', 2)
    a_flecha(L, 4, 15.5, 0, 25.5, cab=6)
    L.p(trazo(pts, 3.4), 'oro', 'b', cont=True)
    L.p(trazo(arco(6, 15.5, 11.6, 12.2, -66, 66), 1), 'azulrey', 2)
    L.p(rect(8, 2, 11, 3) | rect(8, 28, 11, 29), 'oro', 2, cont=True)
    for a in range(0, 360, 45):
        ca, sa = math.cos(math.radians(a)), -math.sin(math.radians(a))
        L.p(trazo([(18.5 + ca * 3, 15.5 + sa * 3), (18.5 + ca * 6, 15.5 + sa * 6)], 1.6), 'oro', 1, cont=True)
    L.p(elip(18.5, 15.5, 3.8), 'oro', 'o', cont=True)
    L.px([(18, 15), (19, 15), (18, 16), (19, 16)], '#ff5a2a')

@icono('Guadana')            # asta oscura, cabeza de hueso y hoja de luna con filo morado
def _(L):
    L.p(trazo([(10, 6), (6, 29)], 2.4), 'negro', 3)
    L.p(trazo([(9.4, 6), (5.4, 29)], 1), 'morado', 1)
    for u in (0.35, 0.7):
        x, y = 10 - 4 * u, 6 + 23 * u
        L.px([(x - 1, y), (x, y), (x + 1, y)], 'oro', 2)
    L.px([(6, 29), (5, 29)], 'hueso', 2)
    hoja = poli((12, 2), (19, 2), (25, 5), (28, 10), (29, 19), (26, 13), (22, 9), (17, 8), (12, 8))
    L.p(hoja, 'hoja_luna', 1, cont=True)
    L.p(poli((12, 2), (19, 2), (25, 5), (28, 10), (28, 14), (24, 8), (18, 5), (12, 5)), 'hoja_luna', 2)
    L.p(trazo([(13, 3), (19, 3), (24, 6)], 1), 'hoja_luna', 3)
    L.p(trazo([(12, 8), (17, 8), (22, 9), (26, 13), (29, 19)], 1.4), 'Guadana', 1)
    L.p(trazo([(4, 9), (8, 7)], 2.6, 1), 'hoja_luna', 1)
    L.p(rect(7, 2, 13, 8), 'hueso', 'b', cont=True)
    L.p(rect(9, 4, 11, 6), 'oro', 2)
    L.px([(10, 5)], 'negro', 0)

@icono('Dragon')             # katana con guarda de dragón de jade
def _(L):
    pts = suave([(12, 20), (19, 14), (24, 8), (27, 2)], 10)
    L.p(trazo(pts, 4.6, 1.2), 'acero', 1)
    L.p(trazo([(x - 0.9, y - 0.9) for x, y in pts], 2.2, 1), 'acero', 2)
    L.p(trazo([(x - 1.4, y - 1.4) for x, y in pts], 1, 1, fin=0.8), 'acero', 3)
    L.p(trazo([(x + 1.6, y + 1.6) for x, y in pts], 1.2, 1, fin=0.9), 'jade', 2)
    f = giro(3, 29, 45)
    L.p(trazo(f((0, 0), (10, 0)), 3.4), 'jadeosc', 2)
    for u in (2, 4.8, 7.6):
        L.px(f((u, 0)), 'oro', 2)
        L.px(f((u + 0.8, 0.8)), 'oro', 2)
    L.p(trazo(f((0, 0), (0.5, 0)), 3.8), 'oro', 'b', cont=True)
    L.p(trazo(f((11.5, -5.5), (11.5, 5.5)), 3.4), 'jade', 'b', cont=True)
    L.p(trazo(f((12, -6), (15.5, -8)), 2.2, 1), 'jade', 3, cont=True)
    L.p(trazo(f((12, 6), (15.5, 8)), 2.2, 1), 'jade', 2, cont=True)
    c = f((11.5, 0))[0]
    L.p(elip(c[0], c[1], 2.2), 'oro', 'o', cont=True)

@icono('Fuego')
def _(L):
    llama(L, (8, 24), (5, 10), 7, medio=(5, 18), tonos=(0, 1, 2))
    llama(L, (23, 24), (27, 12), 7, medio=(26, 19), tonos=(0, 1, 2))
    L.p(elip(15.5, 21, 9.6, 8.4), 'Fuego', 0)
    m = trazo(suave([(15.5, 22), (13, 13), (18, 8), (16, 2)], 10), 15, 0.8)
    L.p(m, 'Fuego', 0)
    L.p(elip(15.5, 21.5, 8.2, 7.2) | trazo(suave([(15.5, 22), (13.5, 14), (17.5, 9), (16, 4)], 10), 12, 0.8), 'Fuego', 1)
    L.p(elip(15.5, 22.5, 6, 5.6) | trazo(suave([(15.5, 23), (14.5, 17), (17, 13), (16, 9)], 10), 8, 0.8), 'Fuego', 2)
    L.p(elip(15.5, 24, 3.4, 3.6) | trazo([(15.5, 24), (16, 17)], 4, 0.8), 'Fuego', 3)

@icono('Hielo')
def _(L):
    def cristal(x0, x1, ytop, ybase, punta):
        cx = (x0 + x1) / 2
        m = poli((x0, ytop + punta), (cx, ytop), (x1, ytop + punta), (x1, ybase), (x0, ybase))
        L.p(m, 'Hielo', 1, cont=True)
        L.p(poli((x0, ytop + punta), (cx, ytop), (cx - 0.5, ybase), (x0, ybase)), 'Hielo', 2)
        L.p(poli((cx + 1.5, ytop + punta * 0.6), (x1, ytop + punta), (x1, ybase), (cx + 1.5, ybase)), 'Hielo', 0)
        L.p(trazo([(x0 + 1, ytop + punta + 1), (x0 + 1, ybase - 2)], 1), 'Hielo', 3)
        L.p(trazo([(x0 + 1, ytop + punta), (cx, ytop + 1)], 1), 'Hielo', 3)
    cristal(3, 10, 13, 28, 4)
    cristal(20, 28, 10, 28, 5)
    cristal(9, 21, 2, 28, 7)
    L.p(poli((2, 29), (6, 25), (11, 27), (15, 24), (21, 27), (25, 25), (29, 29)), 'Hielo', 2, cont=True)
    L.p(rect(2, 29, 29, 29), 'Hielo', 0)
    L.chispa([(25, 5), (5, 8)], '#ffffff')

@icono('Rayo')
def _(L):
    b = poli((19, 2), (6, 17), (13, 17), (9, 29), (26, 12), (18, 12), (24, 2))
    L.p(b, 'Rayo', 1)
    L.p(poli((19.5, 3.5), (9, 15.8), (15, 15.8), (12, 25), (23, 13.2), (16, 13.2), (22, 3.5)), 'Rayo', 2)
    L.p(trazo([(20.5, 4), (12.5, 14.5), (16.5, 14.5), (13, 23)], 1.6), 'Rayo', 3)
    oro4 = ['c8862a', 'ffd778', 'fff4c0', 'ffffff']
    L.p(rect(2, 6, 4, 8) | rect(26, 22, 28, 24), oro4, 1)
    L.px([(5, 24), (27, 6)], oro4[1])

@icono('Runas')              # bloque de piedra con greca turquesa y oro
def _(L):
    L.p(rect(3, 3, 28, 28), 'piedra', 'b')
    L.p(rect(3, 3, 28, 5) | rect(3, 26, 28, 28), 'oro', 'b', cont=True)
    g = greca_m(9, 9, 2)
    L.p(mueve(g, 1, 1), 'piedra', 0)
    L.p(g, 'turq', 2)
    L.p(g & mueve(g, 1, 0) & (YY % 2 == 1), 'turq', 3)
    L.px([(5, 9), (26, 20), (6, 22)], 'piedra', 0)
    L.px([(15, 15), (16, 15), (15, 16), (16, 16)], 'oro', 3)

@icono('Maldicion')          # calavera de faraón
def _(L):
    nemes = poli((6, 4), (25, 4), (28, 9), (29, 26), (23, 29), (8, 29), (2, 26), (3, 9))
    L.p(nemes, 'oro', 'b')
    for y in range(5, 30, 4):
        L.p(nemes & ero(nemes) & rect(0, y + 2, 31, y + 3), 'azulrey', 2)
    calavera(L, 15.5, 15, 0.92, ojo='Maldicion')
    L.p(rect(13, 2, 18, 6), 'oro', 'b', cont=True)
    L.px([(15, 4), (16, 4)], 'Maldicion', 1)

@icono('Sombra')             # eclipse
def _(L):
    c = 15.5
    L.p(elip(c, c, 13.4), 'Sombra', 0)
    L.p(elip(c, c, 12.2), 'Sombra', 1)
    L.p(elip(c, c, 11), 'Sombra', 2)
    L.p(elip(c - 0.6, c - 0.6, 10.2), 'Sombra', 3)
    L.p(elip(c + 0.8, c + 0.8, 9.6), 'negro', 0)
    L.p(aro(c + 0.8, c + 0.8, 9.6, 9.6, 1.4) & (XX + YY > 40), 'negro', 2)
    L.p(estrella(7.5, 7.5, 5.5, 1.6), [hx('ffffff')], 0)
    L.px([(20, 21), (22, 19)], 'negro', 3)

@icono('Cosmos')             # planeta con anillo
def _(L):
    c = 15.5
    cyan = ['2a8cc8', '5adcff', 'e6fbff']
    m = aro(c, c, 14.6, 5.4, 2.6, ang=-24)
    L.p(m, cyan, 0)
    planeta(L, c, c, 8.6)
    fr = m & ((YY - c) > (XX - c) * math.tan(math.radians(-24)))
    L.p(fr, cyan, 1, cont=True)
    L.p(fr & ~mueve(m, 0, -1), cyan, 2)
    L.chispa([(5, 5), (26, 27), (27, 5)], '#ffffff')

# ================================================================== OBJETOS
@icono('PocionVida')
def _(L):
    frasco(L, 'rojo')
    L.p(corazon(15.5, 21, 2), 'rojo', 3)

@icono('PocionEnergia')
def _(L):
    frasco(L, 'azul')
    L.p(poli((17, 17), (13, 22), (15.5, 22), (14, 26), (18.5, 20.5), (16, 20.5)), 'azul', 3)

@icono('Amuleto')            # amuleto de piedra con gema
def _(L):
    L.p(aro(15.5, 9, 9, 8, 1.6) & rect(0, 0, 31, 11), 'cuero', 2)
    L.p(rect(13, 9, 18, 12), 'oro', 'b', cont=True)
    cuerpo = poli((8, 12), (23, 12), (26, 16), (26, 23), (15.5, 29), (5, 23), (5, 16))
    L.p(cuerpo, 'arenisca', 'b', cont=True)
    L.p(aro(15.5, 19, 6.4, 6.4, 1.4), 'oro', 2)
    L.p(elip(15.5, 19, 4.4), 'turq', 'o', cont=True)
    L.px([(14, 17)], '#ffffff')
    L.px([(8, 15), (23, 24), (9, 23)], 'arenisca', 0)

@icono('PiedraRegreso')      # piedra con espiral de portal
def _(L):
    p = poli((9, 3), (21, 2), (27, 8), (29, 19), (24, 28), (11, 29), (4, 24), (2, 12))
    L.p(p, 'piedra', 'b')
    L.p(poli((9, 3), (21, 2), (27, 8), (20, 6), (10, 7), (4, 14), (2, 12)), 'piedra', 2)
    pts = [(15.5 + (0.6 + k * 0.22) * math.cos(k * 0.36), 16 - (0.6 + k * 0.22) * math.sin(k * 0.36)) for k in range(42)]
    L.p(trazo(pts, 3.2), 'turq', 0)
    L.p(trazo(pts, 1.8), 'turq', 2)
    L.p(trazo(pts[:14], 1), 'turq', 3)
    L.px([(6, 21), (24, 23), (23, 7)], 'piedra', 0)

# ================================================================== DATOS
@icono('Vida')
def _(L):
    m = corazon(15.5, 13.5, 6.9)
    L.p(m, 'rojo', 1)
    L.p(m & ~mueve(m, 1, 1) | m & ~mueve(m, 2, 2) & (XX + YY < 30), 'rojo', 2)
    L.p(m & ~mueve(m, -2, -2), 'rojo', 0)
    L.p(elip(9.5, 9.5, 2.6, 2) , 'rojo', 3)
    L.px([(8, 9), (9, 9)], '#ffffff')

@icono('Fuerza')             # dos espadas cruzadas
def _(L):
    a_espada(L, 26.5, 26.5, 135, 31, ancho=4.2, gw=10)
    a_espada(L, 4.5, 26.5, 45, 31, ancho=4.2, gw=10)

@icono('Poder')              # destello de cuatro puntas
def _(L):
    oro4 = ['c8862a', 'ffc83c', 'fff0a0', 'ffffff']
    L.p(estrella(15.5, 15.5, 14, 4.2), oro4, 1)
    L.p(estrella(15.5, 15.5, 10.5, 3), oro4, 2)
    L.p(estrella(15.5, 15.5, 6, 2), oro4, 3)
    L.p(estrella(15.5, 15.5, 14, 4.2) & ~estrella(14.5, 14.5, 13.6, 4), oro4, 0)
    L.p(estrella(24.5, 6.5, 4, 1.2), oro4, 2); L.p(estrella(6.5, 25.5, 3, 1), oro4, 2)

@icono('Velocidad')          # bota con ala
def _(L):
    bota(L, 13, 11, 'cuero', 'oro')
    ala(L, 14, 15, 'marfil')

@icono('Energia')            # rayo en un orbe
def _(L):
    c = 15.5
    L.p(elip(c, c, 13.4), 'azul', 'o')
    L.p(aro(c, c, 13.4, 13.4, 1.4), 'azul', 0)
    L.p(aro(c, c, 13.4, 13.4, 1.4) & (XX + YY < 26), 'azul', 3)
    b = poli((18, 5), (9, 16.5), (14.5, 16.5), (12, 26), (22, 13.5), (16.5, 13.5), (21, 5))
    L.p(b, ['c8862a', 'ffd23c', 'fff4a0', 'ffffff'], 1, cont=True)
    L.p(b & mueve(b, 1, 1) & mueve(b, -1, 0), ['fff4a0'], 0)

@icono('Monedas')            # moneda antigua con greca
def _(L):
    c = 15.5
    L.p(elip(c, c, 13.4), 'oro', 'b')
    L.p(aro(c, c, 11.2, 11.2, 1.2), 'oro', 0)
    L.p(aro(c - 0.5, c - 0.5, 11.2, 11.2, 1), 'oro', 3)
    g = greca_m(9, 9, 2)
    L.p(mueve(g, 1, 1), 'oro', 0)
    L.p(g, 'oro', 3)

# los tres paquetes de monedas de la tienda: unas cuantas, una vasija llena y un tesoro con corona
def moneda(L, cx, cy, r):
    """de frente, con su canto y un cuadrito en medio (centro entero y radio en .5: así sale redonda)"""
    m = elip(cx, cy, r)
    L.p(m, 'oro', 1, cont=True)
    L.p(m & ~mueve(m, -1, -1), 'oro', 0)
    L.p(m & ~mueve(m, 1, 1), 'oro', 3)
    d = elip(cx, cy, r - 2)
    L.p(d, 'oro', 2)
    L.p(d & ~mueve(d, 1, 1), 'oro', 0)
    L.p(rect(cx - 1, cy - 1, cx + 1, cy + 1), 'oro', 3)
    L.p(rect(cx, cy, cx + 1, cy + 1), 'oro', 1)

def acostada(L, x, y, w=9):
    """una moneda acostada, vista un poco desde arriba: (x, y) es su esquina de arriba a la izquierda"""
    L.p(rect(x + 1, y, x + w - 2, y + 3) | rect(x, y + 1, x + w - 1, y + 2), 'oro', 1, cont=True)
    L.p(rect(x + 1, y, x + w - 2, y) | rect(x, y + 1, x + w - 1, y + 1), 'oro', 2)
    L.p(rect(x + 2, y, x + w // 2, y), 'oro', 3)
    L.p(rect(x + 1, y + 3, x + w - 2, y + 3), 'oro', 0)

def gemita(L, x, y, mat):
    """gema tallada de 7 x 6"""
    m = poli((x + 1, y), (x + 5, y), (x + 6, y + 2), (x + 3, y + 5), (x, y + 2))
    L.p(m, mat, 1, cont=True)
    L.p(m & rect(x, y, x + 2, y + 2), mat, 2)
    L.p(m & rect(x + 5, y + 1, x + 6, y + 5), mat, 0)
    L.px([(x + 2, y + 1)], mat, 3)

@icono('Monedas1')
def _(L):
    for k in range(3):
        acostada(L, 3, 24 - 4 * k, 11)
    for k in range(4):
        acostada(L, 13 + k % 2, 21 - 4 * k, 11)
    acostada(L, 10, 25, 11)
    moneda(L, 22, 21, 6.5)

@icono('Monedas2')
def _(L):
    for x, y in ((12, 2), (8, 5), (15, 5), (12, 7)):                     # lo que asoma
        acostada(L, x, y, 9)
    cuerpo = elip(15.5, 20.5, 12.6, 8.4) & rect(0, 13, 31, 27) | rect(10, 26, 21, 28)
    L.p(rect(10, 11, 21, 15), 'cobre', 1, cont=True)                     # el cuello
    L.p(cuerpo, 'cobre', 1, cont=True)
    L.p(cuerpo & ~mueve(cuerpo, 2, 1), 'cobre', 2)
    L.p(cuerpo & ~mueve(cuerpo, -3, -1), 'cobre', 0)
    L.p(rect(8, 9, 23, 11), 'cobre', 'b', cont=True)                     # la boca
    L.p(rect(9, 9, 16, 9), 'cobre', 3)
    franja = cuerpo & rect(0, 18, 31, 22)
    L.p(franja, 'bronce', 1)
    L.p(cuerpo & (rect(0, 18, 31, 18) | rect(0, 22, 31, 22)), 'bronce', 0)
    for x in range(4, 28, 4):                                            # escalones
        L.p((rect(x, 20, x + 1, 21) | rect(x + 1, 19, x + 2, 20)) & franja, 'bronce', 3)
    L.p(rect(8, 15, 11, 16), 'cobre', 3)
    moneda(L, 25, 25, 4.5)
    acostada(L, 2, 25, 8)

@icono('Monedas3')
def _(L):
    corona = poli((9, 11), (8, 4), (12, 7.5), (15.5, 2), (19, 7.5), (23, 4), (22, 11))
    L.p(corona, 'oro', 'b')
    L.p(rect(9, 9, 22, 11), 'oro', 1, cont=True)
    L.p(rect(9, 9, 22, 9), 'oro', 3)
    L.p(rect(14, 9, 17, 10), 'rojo', 1); L.px([(14, 9), (15, 9)], 'rojo', 3)
    L.px([(11, 10), (20, 10)], 'turq', 2)
    for y, xs in ((12, (7, 15)), (15, (4, 11, 18)), (18, (3, 9, 16, 20)), (21, (2, 8, 14, 21)), (25, (2, 9, 13, 21))):
        for x in xs:
            acostada(L, x, y, 9)
    gemita(L, 5, 17, 'rojo')
    moneda(L, 21, 21, 6.5)
    gemita(L, 9, 23, 'turq')

@icono('Esencia')            # gema alargada de jefe
def _(L):
    m = poli((15.5, 2), (22, 9), (22, 22), (15.5, 29), (9, 22), (9, 9))
    L.p(m, 'morado', 1)
    L.p(poli((15.5, 2), (9, 9), (9, 22), (15.5, 29), (13, 22), (13, 9)), 'morado', 2)
    L.p(poli((15.5, 2), (22, 9), (22, 22), (15.5, 29), (18.5, 22), (18.5, 9)), 'morado', 0)
    L.p(poli((15.5, 3), (13.5, 9), (17.5, 9)), 'morado', 3)
    L.p(rect(10, 10, 11, 20), 'morado', 3)
    L.px([(11, 9)], '#ffffff')
    for x, y in ((5, 6), (26, 10), (4, 22), (26, 24)):
        destello(L, x, y, 1, C('morado', 3))

@icono('Nivel')              # estrella
def _(L):
    oro4 = ['c8862a', 'ffc83c', 'fff0a0', 'ffffff']
    e = estrella(15.5, 16.5, 14.4, 6.2, n=5)
    L.p(e, oro4, 'b')
    L.p(e & ero(ero(e)), oro4, 1)
    L.p(estrella(15, 16, 6.5, 3, n=5), oro4, 2)
    L.px([(13, 13), (14, 12)], '#ffffff')

@icono('Mision')             # pergamino con sello
def _(L):
    L.p(rect(6, 5, 25, 26), 'papel', 2)
    L.p(rect(6, 5, 7, 26), 'papel', 3); L.p(rect(24, 5, 25, 26), 'papel', 1)
    L.p(rect(3, 2, 28, 6), 'papel', 'b', cont=True)
    L.p(rect(3, 25, 28, 29), 'papel', 'b', cont=True)
    L.p(rect(3, 3, 4, 5) | rect(27, 3, 28, 5) | rect(3, 26, 4, 28) | rect(27, 26, 28, 28), 'papel', 0)
    for y, x1 in ((9, 22), (12, 20), (15, 22), (18, 15)):
        L.p(rect(9, y, x1, y), 'papel', 0)
    L.p(elip(20.5, 20.5, 3.8), 'rojo', 'o', cont=True)
    L.px([(20, 20), (21, 21)], 'rojo', 0)

# ================================================================== EQUIPO (como el juego de piedra del guardián)
@icono('Cabeza')             # casco de piedra y oro
def _(L):
    casco = (elip(15.5, 15, 12.5, 12.5) & rect(0, 0, 31, 15)) | rect(3, 15, 28, 21) | poli((3, 21), (11, 21), (9, 28), (5, 28)) | poli((28, 21), (20, 21), (22, 28), (26, 28))
    L.p(casco, 'arenisca', 'b')
    L.p(casco & elip(12, 10, 7, 5), 'arenisca', 2)
    L.p(poli((7, 16), (14, 17), (14, 20), (8, 20)) | poli((24, 16), (17, 17), (17, 20), (23, 20)), 'negro', 0)
    L.p(rect(3, 12, 28, 14), 'oro', 'b', cont=True)
    L.p(rect(14, 2, 17, 11), 'oro', 'b', cont=True)        # la cresta acaba en la banda: si bajara por la nariz dibujaría una cruz
    L.p(poli((15.5, 5), (18.5, 8.5), (15.5, 12), (12.5, 8.5)), 'turq', 2, cont=True)
    L.px([(15, 8), (15, 7)], '#ffffff')
    L.p(rect(6, 5, 10, 6) | rect(21, 6, 24, 7), 'verde', 2, cont=True)
    L.px([(7, 10), (24, 10), (5, 24), (26, 24), (22, 9)], 'arenisca', 0)
    L.p(rect(5, 27, 9, 28) | rect(22, 27, 26, 28), 'oro', 2, cont=True)

@icono('Hombros')            # hombrera de placas
def _(L):
    p3 = poli((9, 22), (24, 22), (22, 28), (11, 28))
    p2 = poli((5, 16), (27, 16), (26, 23), (7, 23))
    p1 = poli((3, 17), (3, 10), (8, 4), (19, 2), (26, 6), (28, 13), (28, 17))
    for m in (p3, p2):
        L.p(m, 'arenisca', 'b', cont=True)
        ys = np.nonzero(m.any(axis=1))[0]
        L.p(m & (YY >= ys.max() - 1), 'oro', 2)
    L.p(p1, 'arenisca', 'b', cont=True)
    L.p(p1 & (YY >= 15), 'oro', 'b', cont=True)
    L.p(p1 & elip(11, 8, 7, 3.4), 'arenisca', 3)
    L.p(rect(11, 6, 20, 13), 'oro', 'b', cont=True)
    L.p(rect(13, 8, 18, 11), 'turq', 2)
    L.p(rect(15, 9, 16, 10), 'turq', 3)
    L.p(poli((4, 9), (8, 4), (12, 3), (8, 6), (5, 10)), 'verde', 2)
    L.px([(6, 13), (24, 11), (9, 20), (23, 19), (13, 25)], 'arenisca', 0)

@icono('Espalda')            # capa
def _(L):
    capa = poli((9, 5), (22, 5), (26, 14), (28, 27), (24, 29), (20, 27), (15.5, 29), (11, 27), (7, 29), (3, 27), (5, 14))
    L.p(capa, 'verde', 0)
    L.p(capa & ero(capa), ['173f2a', '1f5a32', '2f7a3c'], 1)
    L.p(capa & ~mueve(capa, 1, 0) | capa & ~mueve(capa, -1, 0), 'arenisca', 2)
    for x in (9, 15, 21):
        L.p(trazo([(x, 12), (x - 1, 27)], 1) & ero(capa), ['173f2a'], 0)
    L.p(rect(7, 3, 24, 6), 'oro', 'b', cont=True)
    L.p(rect(10, 10, 20, 20), 'turq', 0)
    L.p(greca_m(12, 12, 1), 'turq', 2)
    L.p(aro(15, 15, 6.5, 6.5, 1) | rect(10, 10, 20, 10) | rect(10, 20, 20, 20) | rect(10, 10, 10, 20) | rect(20, 10, 20, 20), 'turq', 2)

# ================================================================== JEFES
@icono('JefePiedra')         # cubo guardián con núcleo dorado
def _(L):
    L.p(rect(3, 4, 28, 28), 'arenisca', 'b')
    L.p(poli((3, 4), (28, 4), (28, 6), (3, 6)), 'arenisca', 3)
    for x, y in ((3, 4), (25, 4), (3, 25), (25, 25)):
        L.p(rect(x, y, x + 3, y + 3), 'oro', 'b', cont=True)
    for x, y in ((6, 9), (21, 9), (6, 20), (21, 20)):
        L.p(rect(x, y, x + 4, y + 4), 'turq', 2)
        L.p(rect(x + 1, y + 1, x + 3, y + 3), 'arenisca', 0)
        L.px([(x + 2, y + 2), (x + 3, y + 2)], 'turq', 3)
    L.p(rect(11, 11, 20, 20), 'oro', 'b', cont=True)
    L.p(rect(13, 13, 18, 18), ['c8862a', 'ffc83c', 'fff0a0', 'ffffff'], 2)
    L.p(rect(15, 15, 16, 16), 'negro', 0)
    L.p(rect(14, 6, 17, 9) | rect(14, 22, 17, 25), 'turq', 2)
    L.p(rect(8, 2, 13, 4) | rect(20, 3, 24, 4) | rect(3, 7, 4, 10), 'verde', 2, cont=True)
    L.px([(9, 16), (23, 15), (12, 24)], 'arenisca', 0)

@icono('JefeAlba')           # guarda de la espada con el ojo rosa y alitas
def _(L):
    for tip, g in (((2, 14), 4.5), ((2, 8), 5), ((5, 3), 5), ((10, 2), 4.5)):
        m = trazo([(11, 13), tip], g, 2)
        L.p(m, 'oro', 'b', cont=True); L.p(espejo(m), 'oro', 'b', cont=True)
    L.p(poli((11, 20), (20, 20), (20, 29), (11, 29)), 'marfil', 'b')
    L.p(rect(14, 22, 17, 29), 'azulrey', 0)
    L.px([(15, 24), (16, 24), (15, 27), (16, 27)], 'rosa', 2)
    L.p(poli((6, 9), (15.5, 6), (25, 9), (26, 16), (20, 22), (11, 22), (5, 16)), 'oro', 'b', cont=True)
    L.p(poli((7, 14.5), (11, 11), (20, 11), (24, 14.5), (20, 19), (11, 19)), 'negro', 0)
    ojo = elip(15.5, 15, 6.4, 3.6)
    L.p(ojo, 'rosa', 2)
    L.p(ojo & (YY > 16), 'rosa', 1)
    L.p(rect(15, 12, 16, 18), 'negro', 0)
    L.px([(12, 13), (11, 14)], '#ffffff')
    L.p(rect(14, 3, 17, 6), 'oro', 'b', cont=True)

@icono('JefeFaraon')         # máscara de faraón
def _(L):
    nemes = poli((8, 3), (23, 3), (27, 8), (29, 24), (25, 29), (6, 29), (2, 24), (4, 8))
    L.p(nemes, 'oro', 'b')
    for y in range(4, 30, 4):
        L.p(nemes & ero(nemes) & rect(0, y + 2, 31, y + 3), 'azulrey', 2)
    cara = poli((9, 9), (22, 9), (23, 20), (19, 27), (12, 27), (8, 20))
    L.p(cara, 'oro', 'b', cont=True)
    L.p(cara & rect(16, 0, 31, 31) & ero(cara), 'oro', 1)
    L.p(cara & rect(0, 0, 15, 31) & ero(cara), 'oro', 2)
    L.p(rect(9, 12, 14, 15) | rect(17, 12, 22, 15), 'azulrey', 0)
    L.p(rect(11, 13, 12, 14) | rect(19, 13, 20, 14), 'Maldicion', 1)
    L.px([(11, 13), (19, 13)], 'Maldicion', 3)
    L.p(rect(15, 14, 16, 19), 'oro', 3)
    L.oscuro(rect(13, 22, 18, 22))
    L.p(rect(14, 26, 17, 29), 'azulrey', 2, cont=True)
    L.p(rect(14, 2, 17, 7), 'oro', 'b', cont=True)
    L.px([(15, 4), (16, 4)], 'rojo', 2)
    L.px([(19, 16), (19, 17), (20, 18)], 'Maldicion', 1)

@icono('JefeAutomata')       # cabeza de robot antiguo de bronce
def _(L):
    L.p(rect(14, 2, 17, 5), 'bronce', 'b')
    L.p(rect(2, 12, 5, 21) | rect(26, 12, 29, 21), 'cobre', 'b')
    L.p(rect(5, 5, 26, 27), 'bronce', 'b', cont=True)
    L.p(rect(5, 5, 26, 8), 'cobre', 'b', cont=True)
    L.p(rect(7, 10, 13, 16) | rect(18, 10, 24, 16), 'negro', 0)
    amb = ['c85a14', 'ffa028', 'ffe078', 'ffffff']
    L.p(rect(8, 11, 12, 15) | rect(19, 11, 23, 15), amb, 1)
    L.p(rect(9, 12, 11, 14) | rect(20, 12, 22, 14), amb, 2)
    L.px([(10, 13), (21, 13)], '#ffffff')
    L.p(rect(8, 19, 23, 25), 'negro', 0)
    for x in range(9, 23, 3):
        L.p(rect(x, 20, x + 1, 24), amb, 1)
        L.px([(x, 20)], amb[2])
    L.px([(6, 9), (25, 9), (6, 26), (25, 26)], 'bronce', 3)
    L.p(rect(15, 10, 16, 17), 'cobre', 1)
    L.px([(20, 6), (21, 6), (9, 26)], 'verde', 2)

@icono('JefeGuerra')         # yelmo con cuernos, ceja de oro en «V» y ojos naranjas (sin nariguera larga: con la banda hacía una cruz)
def _(L):
    cu = poli((8, 13), (3, 10), (2, 3), (4, 2), (6, 7), (11, 9))
    L.p(cu, 'hueso', 'b'); L.p(espejo(cu), 'hueso', 'b')
    for x0, x1, y0 in ((9, 12, 5), (19, 22, 5), (13, 18, 2)):   # penacho de tres mechones
        L.p(rect(x0, y0, x1, 9), 'rojo', 'b', cont=True)
    y = poli((9, 7), (22, 7), (26, 12), (26, 23), (21, 29), (10, 29), (5, 23), (5, 12))
    L.p(y, ['1c1638', '3a2c6a', '5c4a94', '8a78c0'], 'b', cont=True)
    ceja = poli((5, 10), (15.5, 15), (26, 10), (26, 14), (15.5, 19.4), (5, 14)) & y
    L.oscuro(dil(ceja, True) & y)
    L.p(ceja, 'oro', 'b')
    L.p(rect(14, 14, 17, 17), 'rojo', 2, cont=True)
    nar = ['c83c14', 'ff7a1e', 'ffd250', 'ffffff']
    ojo = poli((7, 17), (13, 20), (13, 21.4), (8, 20))
    for m in (ojo, espejo(ojo)):
        m = m & ~dil(ceja)
        L.oscuro(dil(m) & y & ~ceja)
        L.p(m, nar, 1)
    L.px([(9, 20), (10, 20), (22, 20), (21, 20)], nar[2])
    L.oscuro(rect(10, 24, 21, 28) & y)
    for x in (11, 14, 17, 20):
        L.p(rect(x, 24, x, 27) & y, nar, 1)
        L.px([(x, 25)], nar[2])
    L.p((rect(5, 23, 7, 24) | rect(24, 23, 26, 24)) & y, 'oro', 2)

@icono('JefeFenix')          # cabeza de fénix en llamas
def _(L):
    for p, q, g in (((12, 12), (5, 2), 7), ((16, 10), (14, 2), 7), ((20, 10), (23, 2), 6), ((9, 16), (2, 10), 6), ((8, 22), (2, 20), 5)):
        llama(L, p, q, g, tonos=(0, 1, 2))
    cab = elip(15.5, 17.5, 8.6, 8.4)
    L.p(cab, 'rojo', 'o')
    L.p(poli((6, 21), (15, 20), (19, 25), (17, 29), (8, 29), (4, 25)), 'rojo', 'b', cont=True)
    for x, y in ((8, 24), (12, 23), (10, 27), (14, 26)):
        L.px([(x, y), (x + 1, y + 1), (x + 2, y)], 'Fuego', 1)
    L.p(poli((19, 15), (27, 17), (29, 21), (24, 21), (20, 22)), 'oro', 'b', cont=True)
    L.p(poli((20, 22), (25, 22), (22, 25)), 'oro', 0, cont=True)
    L.p(elip(16, 15.5, 2.6), ['fff27a'], 0, cont=True)
    L.p(rect(16, 15, 17, 16), 'negro', 0)
    L.px([(15, 14)], '#ffffff')
    L.px([(11, 13), (12, 12), (9, 17)], 'rojo', 3)

@icono('JefeLeviatan')       # cabeza de serpiente marina, de frente
def _(L):
    mar = ['12304e', '1f5a7c', '2f8cae', '7fd4e0']
    al = poli((8, 12), (2, 5), (3, 12), (2, 17), (4, 22), (8, 20))
    for m in (al, espejo(al)):
        L.p(m, 'cobre', 'b')
    ray = trazo([(8, 14), (3, 7)], 1) | trazo([(8, 16), (3, 14)], 1) | trazo([(8, 18), (4, 20)], 1)
    L.p(ray & al, 'hueso', 2); L.p(espejo(ray) & espejo(al), 'hueso', 2)
    cu = poli((11, 7), (9, 2), (13, 5)); L.p(cu, 'rojo', 'b'); L.p(espejo(cu), 'rojo', 'b')
    cab = poli((10, 5), (21, 5), (25, 11), (25, 19), (21, 25), (10, 25), (6, 19), (6, 11))
    L.p(cab, mar, 'b', cont=True)
    L.p(poli((12, 5), (19, 5), (18, 13), (13, 13)), mar, 2)
    L.p(rect(13, 6, 18, 8), 'oro', 'b', cont=True)
    for m in (poli((8, 12), (13, 14), (13, 16), (9, 15)),):
        L.p(m, ['2ab4ff', '6ae8ff', 'd8ffff'], 1, cont=True); L.p(espejo(m), ['2ab4ff', '6ae8ff', 'd8ffff'], 1, cont=True)
    L.px([(11, 14), (20, 14)], '#ffffff')
    L.p(poli((8, 20), (23, 20), (22, 28), (17, 29), (14, 29), (9, 28)), mar, 'b', cont=True)
    L.p(rect(9, 21, 22, 25), 'negro', 0)
    for x in (9, 12, 15, 18, 21):
        L.p(poli((x - 0.5, 21), (x + 1.5, 21), (x + 0.5, 24)), [hx('ffffff')], 0)
    for x in (11, 14, 17, 20):
        L.px([(x, 25), (x, 24)], '#e6dcc0')
    L.px([(14, 17), (17, 17)], mar[0])
    L.px([(8, 9), (23, 9)], mar[3])

@icono('JefeDragon')         # cabeza de dragón de jade, de frente
def _(L):
    cu = poli((9, 10), (5, 6), (3, 2), (6, 3), (9, 6), (12, 8))
    L.p(cu, 'hueso', 'b'); L.p(espejo(cu), 'hueso', 'b')
    cu2 = poli((7, 14), (3, 13), (2, 10), (5, 11))
    L.p(cu2, 'oro', 'b'); L.p(espejo(cu2), 'oro', 'b')
    cab = poli((10, 6), (21, 6), (25, 12), (24, 20), (20, 28), (11, 28), (7, 20), (6, 12))
    L.p(cab, 'jade', 'b', cont=True)
    L.p(poli((13, 6), (18, 6), (17, 14), (14, 14)), 'jade', 2)
    L.p(poli((11, 20), (20, 20), (21, 26), (18, 29), (13, 29), (10, 26)), 'jadeosc', 2, cont=True)
    for m in (poli((8, 13), (13, 15), (13, 17), (9, 16)),):
        L.p(m, 'negro', 0); L.p(espejo(m), 'negro', 0)
    L.px([(10, 15), (11, 15), (20, 15), (21, 15)], 'morado', 2)
    L.px([(11, 16), (20, 16)], 'morado', 3)
    L.px([(13, 22), (18, 22)], 'negro', 0)
    L.p(rect(12, 25, 19, 26), 'negro', 0)
    for x in (12, 14, 17, 19):
        L.px([(x, 25)], '#ffffff')
    L.p(trazo([(10, 23), (5, 25), (3, 29)], 1.6, 1), 'oro', 2)
    L.p(trazo([(21, 23), (26, 25), (28, 29)], 1.6, 1), 'oro', 2)
    L.px([(9, 9), (22, 9), (15, 9), (16, 9)], 'jade', 3)

@icono('JefeDios')           # máscara dorada partida en día y noche
def _(L):
    m = poli((9, 5), (22, 5), (26, 10), (26, 20), (21, 28), (10, 28), (5, 20), (5, 10))
    cor = poli((5, 9), (4, 2), (9, 5), (12, 2), (15.5, 5), (19, 2), (22, 5), (27, 2), (26, 9))
    L.p(cor & (XX < 16), 'oro', 'b'); L.p(cor & (XX >= 16), 'azulrey', 'b')
    L.p(m & (XX < 16), 'oro', 'b', cont=True)
    L.p(m & (XX >= 16), ['101440', '1e2a7a', '3448b0', '7088e0'], 'b', cont=True)
    L.p(rect(8, 13, 13, 16), 'oro', 0); L.p(rect(18, 13, 23, 16), 'negro', 0)
    L.p(rect(9, 14, 12, 15), ['ffffff'], 0)
    L.p(rect(19, 14, 22, 15), ['6ae8ff'], 0)
    L.p(rect(15, 6, 15, 27), 'oro', 3); L.p(rect(16, 6, 16, 27), 'negro', 1)
    L.p(rect(11, 22, 15, 23), 'oro', 0); L.p(rect(16, 22, 20, 23), 'negro', 0)
    # sol y luna en la frente
    L.p(elip(10.5, 9, 2), ['ffffff'], 0)
    L.p(elip(21, 9, 2.2) & ~elip(22, 8.4, 1.8), ['d8e4ff'], 0)
    L.px([(24, 18), (20, 25), (23, 22)], '#d8e4ff')
    L.px([(7, 19), (11, 25)], 'oro', 3)

# ================================================================== RUNAS DE JEFE (misma loseta, cambia el símbolo)
def loseta(L, simbolo, ramp):
    """loseta de piedra con marco de oro; simbolo = máscara que se enciende"""
    L.p(rect(2, 2, 29, 29), 'oro', 'b')
    L.p(rect(4, 4, 27, 27), 'piedra', 'b', cont=True)
    L.p(rect(6, 6, 25, 25), ['20223a'], 0)
    L.p(rect(6, 6, 25, 6) | rect(6, 6, 6, 25), ['15162a'], 0)
    for x, y in ((2, 2), (28, 2), (2, 28), (28, 28)):
        L.p(rect(x, y, x + 1, y + 1), 'oro', 3)
    s = simbolo & rect(7, 7, 24, 24)
    L.p(mueve(s, 1, 1) & rect(7, 7, 24, 24), ramp, 0)       # resplandor bajo el símbolo
    L.p(s, ramp, 2)
    L.p(s & ~mueve(s, -1, 0) & ~mueve(s, 0, -1) | s & mueve(s, 1, 1) & ~mueve(s, -1, -1), ramp, 1)
    L.p(s & ~mueve(s, 1, 0) & ~mueve(s, 0, 1), ramp, 3)

@icono('RunaPiedra')         # roca
def _(L):
    s = poli((9, 23), (8, 17), (12, 10), (19, 8), (23, 13), (24, 23))
    s &= ~trazo([(12, 10), (15, 15), (8, 17)], 1) & ~trazo([(15, 15), (24, 18)], 1) & ~trazo([(15, 15), (16, 23)], 1)
    loseta(L, s, ['0c4a58', '1fb0ae', '62e8d8', 'd2fff6'])

@icono('RunaAlba')           # filo de espada
def _(L):
    s = poli((23, 8), (23, 11), (14, 20), (11, 20), (11, 17), (20, 8)) | trazo([(8, 15), (16, 23)], 2.2) | trazo([(10, 21), (8, 23)], 2.4)
    loseta(L, s, ['8a2456', 'e0488c', 'ff8cb4', 'ffe0ec'])

@icono('RunaFaraon')         # escarabajo
def _(L):
    # visto desde arriba: cabeza, tórax, las dos alas cerradas y seis patas
    dib = """
.#..............#.
.##....####....##.
..##.########.##..
...#.########.#...
......######......
..##.########.##..
.##.##########.##.
....##########....
..................
.##.####..####.##.
..#.####..####.#..
...#####..#####...
...#####..#####...
...#####..#####...
..#.####..####.#..
.##..###..###..##.
.#....##..##....#.
..................""".split()
    s = vacio()
    for j, fila in enumerate(dib):
        for i, q in enumerate(fila):
            s[7 + j, 7 + i] = q == '#'
    loseta(L, s, ['2a6a1e', '6cc83c', 'b4f478', 'f0ffc8'])

@icono('RunaAutomata')       # engranaje
def _(L):
    s = engranaje(15.5, 15.5, 8.8, 6.2, 8, 1.9) & ~elip(15.5, 15.5, 2.6)
    loseta(L, s, ['8a4410', 'f08c1e', 'ffc850', 'fff4c0'])

@icono('RunaGuerra')         # espadas cruzadas
def _(L):
    s = trazo([(8, 8), (22, 22)], 3) | trazo([(23, 8), (9, 22)], 3) | trazo([(17, 23), (23, 17)], 1.8) | trazo([(14, 23), (8, 17)], 1.8)
    loseta(L, s, ['7a1414', 'e03a28', 'ff8a5a', 'ffe0c0'])

@icono('RunaFenix')          # pluma encendida
def _(L):
    s = poli((9, 22), (10, 15), (14, 9), (21, 7), (23, 12), (19, 19), (13, 22)) & ~trazo([(10, 22), (20, 10)], 1)
    s |= trazo([(10, 22), (8, 24)], 1.5) | rect(22, 17, 23, 18) | rect(20, 21, 21, 22) | rect(23, 21, 23, 21)
    loseta(L, s, ['8a3410', 'ff7a1e', 'ffcf50', 'fffbd0'])

@icono('RunaLeviatan')       # ola
def _(L):
    s = trazo(suave([(8, 22), (8, 14), (13, 9), (19, 9), (22, 13), (20, 17), (16, 16)], 10), 3) | rect(7, 21, 24, 23)
    s |= trazo([(21, 20), (24, 18)], 1.6)
    loseta(L, s, ['123c8a', '2f8cf0', '7fd0ff', 'e0f8ff'])

@icono('RunaDragon')         # ojo de dragón
def _(L):
    alm = elip(15.5, 9.5, 10.5, 11.5) & elip(15.5, 21.5, 10.5, 11.5)
    s = (alm & ~ero(ero(alm))) | poli((15.5, 11), (18, 15.5), (15.5, 20), (13, 15.5)) | rect(15, 10, 16, 21)
    loseta(L, s, ['3a1670', '8a40e0', 'c090ff', 'f0e0ff'])

@icono('RunaDios')           # sol
def _(L):
    s = elip(15.5, 15.5, 4)
    for a in range(0, 360, 45):
        ca, sa = math.cos(math.radians(a)), -math.sin(math.radians(a))
        s |= trazo([(15.5 + ca * 6, 15.5 + sa * 6), (15.5 + ca * 8.6, 15.5 + sa * 8.6)], 2)
    loseta(L, s, ['a87a28', 'ffd250', 'fff4b0', 'ffffff'])

# ================================================================== RAREZAS (la misma gema tallada)
def gema(L, ramp):
    A, B, Cc, D, E = (9, 4), (22, 4), (28, 11), (15.5, 29), (3, 11)
    L.p(poli(A, B, Cc, D, E), ramp, 1)
    L.p(poli(E, A, (10, 11)), ramp, 2)                       # corona izquierda
    L.p(poli(A, B, (21, 11), (10, 11)), ramp, 2)             # mesa
    L.p(poli((11, 5), (20, 5), (19, 9), (12, 9)), ramp, 3)
    L.p(poli(B, Cc, (21, 11)), ramp, 1)                      # corona derecha
    L.p(poli(E, (10, 11), D), ramp, 1)                       # pabellón izquierdo
    L.p(poli((10, 11), (21, 11), D), ramp, 2)                # pabellón centro
    L.p(poli((21, 11), Cc, D), ramp, 0)                      # pabellón derecho
    L.p(poli((16, 12), (21, 12), (16, 27)), ramp, 1)
    L.p(rect(4, 11, 27, 11), ramp, 3)
    L.p(trazo([(10, 12), (14.5, 25)], 1), ramp, 3)
    L.p(trazo([A, (10, 11)], 1) | trazo([B, (21, 11)], 1), ramp, 1)
    L.px([(6, 9), (7, 8), (12, 6), (13, 6)], '#ffffff')

RAREZA = {
    'Comun':      ['5c6078', '9ea2b6', 'd4d8e2', 'ffffff'],
    'Raro':       ['1c2f8a', '2f6ae0', '6cb0ff', 'd4ecff'],
    'Epico':      ['3a1670', '7a34d0', 'b47aff', 'ecd4ff'],
    'Legendario': ['8f4a1c', 'e09a20', 'ffd24a', 'fff6b4'],
    'Mitico':     ['6e1020', 'c8202e', 'ff5a4a', 'ffc0a0'],
    'Secreto':    ['145a2c', '24a040', '6ee060', 'd8ffb0'],
    'Divino':     ['b88a3c', 'f4dc8c', 'fff8d8', 'ffffff'],
    'Infernal':   ['16060c', '4a0c14', 'a81a1a', 'ff5a28'],
}
for _n in ('Comun', 'Raro', 'Epico', 'Legendario', 'Mitico', 'Secreto'):
    ICONOS[_n] = (lambda n: (lambda L: gema(L, RAREZA[n])))(_n)

@icono('Divino')             # con destello
def _(L):
    gema(L, RAREZA['Divino'])
    L.p(estrella(23.5, 7.5, 6.5, 1.6), [hx('ffffff')], 0, cont=True)
    L.p(estrella(6.5, 21.5, 3.6, 1.1), [hx('ffffff')], 0, cont=True)
    L.chispa([(4, 4), (27, 20), (25, 27), (3, 15)], '#fff0a0')

@icono('Infernal')           # en llamas
def _(L):
    for p, q, g in (((7, 14), (3, 2), 8), ((15, 10), (14, 2), 7), ((24, 14), (27, 3), 8), ((5, 22), (2, 14), 6), ((26, 22), (29, 15), 6), ((11, 8), (9, 2), 5), ((20, 8), (21, 2), 5)):
        llama(L, p, q, g, tonos=(0, 1, 2))
    L.p(dil(poli((9, 4), (22, 4), (28, 11), (15.5, 29), (3, 11))), [CONT], 0)
    gema(L, RAREZA['Infernal'])
    L.px([(11, 15), (12, 17), (19, 13), (17, 20)], 'Fuego', 1)

# ================================================================== MENÚ
@icono('Cofre')
def _(L):
    L.p(rect(3, 14, 28, 27), 'madera', 'b')
    tapa = poli((3, 14), (3, 9), (6, 5), (25, 5), (28, 9), (28, 14))
    L.p(tapa, 'madera', 'b', cont=True)
    L.p(tapa & rect(0, 5, 31, 6), 'madera', 3)
    for x in (3, 26):
        L.p(rect(x, 5, x + 2, 27) & (tapa | rect(3, 14, 28, 27)), 'oro', 'b', cont=True)
    L.p(rect(3, 13, 28, 15), 'oro', 'b', cont=True)
    L.p(rect(3, 26, 28, 28), 'oro', 'b', cont=True)
    L.p(rect(13, 12, 18, 19), 'oro', 'b', cont=True)
    L.p(rect(15, 15, 16, 17), 'negro', 0)
    L.px([(9, 9), (10, 9), (21, 20), (9, 21)], 'madera', 3)
    L.oscuro(rect(8, 17, 11, 17)); L.oscuro(rect(20, 23, 24, 23))

@icono('Altar')              # altar con cristal morado
def _(L):
    L.p(poli((15.5, 2), (20, 8), (20, 14), (15.5, 18), (11, 14), (11, 8)), 'morado', 1)
    L.p(poli((15.5, 2), (11, 8), (11, 14), (15.5, 18), (14, 13), (14, 8)), 'morado', 2)
    L.p(poli((15.5, 2), (20, 8), (20, 14), (15.5, 18), (18, 13), (18, 8)), 'morado', 0)
    L.p(rect(12, 8, 12, 12), 'morado', 3)
    L.p(rect(6, 18, 25, 21), 'piedra', 'b', cont=True)
    L.p(rect(9, 21, 22, 25), 'piedra', 'b', cont=True)
    L.p(rect(4, 25, 27, 29), 'piedra', 'b', cont=True)
    L.p(rect(6, 18, 25, 18), 'oro', 2)
    L.p(rect(14, 22, 17, 24), 'morado', 2)
    L.chispa([(6, 8), (25, 5), (24, 12), (7, 13)], 'morado', 3)

@icono('Tienda')             # bolsa de monedas
def _(L):
    L.p(poli((10, 3), (14, 5), (17, 3), (21, 5), (20, 9), (11, 9)), 'cuero', 'b')
    L.p(elip(15.5, 19.5, 11.5, 9.6) | poli((11, 9), (20, 9), (24, 14), (7, 14)), 'cuero', 'b', cont=True)
    L.p(elip(12, 16, 4.5, 3), 'cuero', 3)
    L.p(rect(10, 8, 21, 10), 'oro', 'b', cont=True)
    L.p(elip(15.5, 20.5, 5.4), 'oro', 'o', cont=True)
    L.p(rect(14, 18, 17, 18) | rect(14, 18, 14, 23) | rect(14, 23, 17, 23) | rect(16, 20, 17, 21), 'oro', 0)
    L.px([(23, 24), (24, 22), (7, 23)], 'cuero', 0)

@icono('Secretos')           # mapa viejo con marca
def _(L):
    m = poli((3, 6), (11, 3), (20, 6), (28, 3), (28, 25), (20, 28), (11, 25), (3, 28))
    L.p(m, 'papel', 2)
    L.p(m & rect(11, 0, 19, 31), 'papel', 1)
    L.p(m & rect(3, 0, 4, 31), 'papel', 3)
    L.p(m & ~mueve(m, 0, -1), 'papel', 0)
    L.px([(6, 22), (7, 20), (8, 17), (7, 14), (9, 12), (12, 11), (14, 13), (16, 15), (19, 15)], 'madera', 0)
    L.p(trazo([(20, 10), (25, 15)], 1.8) | trazo([(25, 10), (20, 15)], 1.8), 'rojo', 1)
    L.p(poli((5, 8), (8, 7), (8, 10), (5, 11)), 'turq', 1)
    L.px([(14, 21), (15, 20), (16, 21), (22, 22), (23, 21), (24, 22)], 'verde', 0)

@icono('Guia')               # libro antiguo
def _(L):
    L.p(rect(5, 4, 27, 28), 'papel', 2)
    L.p(rect(6, 26, 27, 28), 'papel', 1)
    for y in (26, 28):
        L.p(rect(7, y, 26, y), 'papel', 0)
    L.p(rect(4, 3, 26, 26), 'rojo', 'b', cont=True)
    L.p(rect(4, 3, 7, 26), 'rojo', 0)
    L.p(rect(4, 5, 7, 6) | rect(4, 22, 7, 23), 'oro', 2)
    L.p(poli((16.5, 7), (22.5, 14), (16.5, 21), (10.5, 14)), 'oro', 'b', cont=True)      # una gema en la pasta (ni aros con rayos ni cruces)
    L.p(poli((16.5, 10), (20, 14), (16.5, 18), (13, 14)), 'turq', 2)
    L.p(poli((16.5, 10), (20, 14), (16.5, 14)), 'turq', 3)
    L.p(poli((13, 14), (16.5, 14), (16.5, 18)), 'turq', 1)
    for x, y in ((10, 5), (24, 5), (10, 24), (24, 24)):
        L.px([(x, y)], 'oro', 2)

@icono('Exclusivo')          # corona con gema
def _(L):
    c = poli((3, 24), (2, 8), (8, 15), (11, 5), (15.5, 13), (20, 5), (23, 15), (29, 8), (28, 24))
    L.p(c, 'oro', 'b')
    L.p(rect(3, 23, 28, 28), 'oro', 'b', cont=True)
    for x, y in ((2, 7), (11, 4), (20, 4), (29, 7)):
        L.p(elip(x if x < 15 else x, y, 1.8), 'oro', 'o', cont=True)
    L.p(poli((15.5, 14), (19, 18), (15.5, 22), (12, 18)), 'rojo', 'b', cont=True)
    L.px([(15, 17)], '#ffffff')
    L.p(rect(6, 25, 8, 26) | rect(23, 25, 25, 26), 'turq', 2)
    L.px([(7, 18), (24, 18)], 'oro', 3)

@icono('Ajustes')            # engranaje
def _(L):
    g = engranaje(15.5, 15.5, 14, 10.4, 8, 3)
    L.p(g, 'gris', 'b')
    L.p(elip(15.5, 15.5, 8), 'gris', 1)
    L.p(aro(15.5, 15.5, 8, 8, 1) & (XX + YY > 31), 'gris', 2)
    L.p(aro(15.5, 15.5, 8, 8, 1) & (XX + YY <= 31), 'gris', 0)
    L.p(elip(15.5, 15.5, 4.4), 'negro', 0)
    L.borra(elip(15.5, 15.5, 3.4))

@icono('Mejoras')            # yunque con flecha hacia arriba
def _(L):
    L.p(poli((15.5, 2), (22, 9), (18, 9), (18, 14), (13, 14), (13, 9), (9, 9)), 'verde', 'b')
    L.p(poli((2, 16), (26, 16), (29, 17), (26, 21), (20, 22), (20, 25), (24, 26), (24, 29), (7, 29), (7, 26), (11, 25), (11, 22), (6, 21)), 'hierro', 'b')
    L.p(rect(3, 16, 27, 17), 'hierro', 3)
    L.px([(13, 24), (14, 26), (9, 28)], 'hierro', 2)

@icono('Pelea')              # calavera sobre espadas cruzadas
def _(L):
    a_espada(L, 27, 28, 135, 33, ancho=4, gw=9)
    a_espada(L, 4, 28, 45, 33, ancho=4, gw=9)
    calavera(L, 15.5, 11, 0.78, ojo='rojo')

@icono('Rework')             # estrella doble que asciende
def _(L):
    oro4 = ['c8862a', 'ffc83c', 'fff0a0', 'ffffff']
    for x in (8, 15.5, 23):
        L.p(trazo([(x, 29), (x, 20 if x != 15.5 else 23)], 2.2, 0.8), 'turq', 1)
    e2 = estrella(22, 17, 7, 3, n=5)
    L.p(e2, oro4, 'b')
    e = estrella(12.5, 11.5, 10.6, 4.6, n=5)
    L.p(e, oro4, 'b', cont=True)
    L.p(e & ero(ero(e)), oro4, 1)
    L.p(estrella(12, 11, 4.6, 2.2, n=5), oro4, 2)
    L.px([(11, 9)], '#ffffff')

def sello(L, x, y, filas, ley, esp=False):
    """estampa un dibujo hecho pixel a pixel; ley: letra -> (material, tono) o color"""
    for j, fila in enumerate(filas):
        if esp:
            fila = fila[::-1]
        for i, ch in enumerate(fila):
            if ch in ley:
                v = ley[ch]
                L.px([(x + i, y + j)], v[0], v[1]) if isinstance(v, tuple) and isinstance(v[0], str) else L.px([(x + i, y + j)], v)

# ================================================================== EQUIPO DE LOS JEFES
# Cada pieza con su silueta: la cabeza de frente, el par de hombreras, la espalda extendida vista por detrás.
EQ = {
    'noche':  ['0e1030', '1c2252', '2e3878', '5a68b0'],
    'coral':  ['7a1f2c', 'c8404a', 'f07a70', 'ffc0b0'],
    'mar':    ['123e52', '1f6c80', '3aa0ac', '8adce0'],
    'aleta':  ['2a7a84', '5cc0c0', 'a0e8e0', 'e0fff8'],
    'lava':   ['6e1418', 'c22c1c', 'f0701e', 'ffd050'],
    'musgo':  ['2a5a20', '4e9a2c', '8ed040', 'd8f890'],
    'manto':  ['12301e', '1f5230', '2f7a40', '58a858'],
    'vino':   ['160c24', '2a1840', '40285c', '5c3c80'],
    'durazno': ['c86a4a', 'f09a5c', 'ffc070', 'ffe8b0'],
    'vacio':  ['0a0812', '14101e', '1e182c', '2c2440'],
}
MAT.update({'eq_' + k: v for k, v in EQ.items()})
EQ = {k: 'eq_' + k for k in EQ}

def par(m):
    return m | espejo(m)

def tejas(m, alto=4, ancho=6):
    """rayas de escamas o ladrillos dentro de la máscara (para sombrear)"""
    return m & ((YY % alto == 0) | ((XX + (YY // alto) * (ancho // 2)) % ancho == 0))

# ---------------------------------------------------------------- Piedra
@icono('CabezaPiedra')       # casco de sillares con musgo y glifos turquesa
def _(L):
    c = rect(4, 8, 27, 27) | rect(12, 3, 19, 8)
    cara = rect(11, 17, 20, 27)
    L.p(c & ~cara, 'arenisca', 'b')
    L.p(rect(4, 15, 27, 15) & ~cara, 'arenisca', 0)
    L.p(rect(4, 8, 11, 9) | rect(20, 8, 27, 9) | rect(13, 3, 16, 3) | rect(24, 10, 27, 11), EQ['musgo'], 2)
    L.p(rect(8, 10, 9, 10) | rect(22, 9, 23, 9), EQ['musgo'], 1)
    for x in (5, 22):
        L.p(rect(x, 18, x + 4, 24), 'turq', 2)
        L.p(rect(x + 1, 19, x + 3, 23), 'arenisca', 0)
        L.px([(x + 2, 21)], 'turq', 3)
    L.p(rect(14, 5, 17, 13), 'turq', 2)
    L.p(rect(15, 6, 16, 8), 'arenisca', 0)
    L.px([(15, 11), (16, 11)], 'turq', 3)

@icono('HombrosPiedra')      # dos bloques de roca con musgo y un glifo
def _(L):
    b = rect(2, 8, 13, 19) | rect(2, 19, 8, 25)
    L.p(par(b), 'arenisca', 'b')
    L.p(par(rect(2, 8, 13, 9) | rect(9, 10, 12, 10)), EQ['musgo'], 2)
    L.p(par(rect(3, 10, 5, 10)), EQ['musgo'], 1)
    L.p(par(rect(5, 12, 10, 17)), 'turq', 2)
    L.p(par(rect(6, 13, 9, 16)), 'arenisca', 0)
    L.p(par(rect(7, 14, 8, 15)), 'turq', 3)
    L.p(par(rect(3, 21, 5, 23)), 'turq', 1)
    L.oscuro(par(rect(2, 19, 8, 19)))

@icono('EspaldaPiedra')      # manto verde con el glifo cuadrado
def _(L):
    m = poli((7, 3), (24, 3), (27, 26), (24, 29), (21, 26), (18, 29), (15.5, 26), (13, 29), (10, 26), (7, 29), (4, 26))
    L.p(m, EQ['manto'], 'b')
    L.p(m & (YY >= 20) & ((XX + YY) % 4 == 0), EQ['musgo'], 1)
    L.p(rect(6, 3, 25, 5), 'arenisca', 'b', cont=True)
    L.p(rect(9, 8, 22, 19), 'oro', 1)
    L.p(rect(10, 9, 21, 18), 'turq', 2)
    L.p(rect(12, 11, 19, 16), EQ['manto'], 0)
    L.p(rect(14, 13, 17, 14) | rect(17, 12, 17, 14), 'turq', 3)
    L.p(rect(12, 21, 19, 22), 'turq', 2)
    L.px([(15, 24), (16, 24)], 'turq', 3)

# ---------------------------------------------------------------- Alba
@icono('CabezaAlba')         # yelmo blanco con rayos de oro a los lados
def _(L):
    for s in (0, 1):
        r = poli((8, 13), (2, 3), (6, 4), (11, 10)) | poli((9, 10), (8, 2), (11, 3), (13, 9)) | poli((6, 16), (2, 10), (4, 9), (9, 14))
        L.p(espejo(r) if s else r, 'oro', 'b')
    c = (elip(15.5, 16, 9.5, 9) & (YY <= 20)) | rect(6, 20, 25, 23) | rect(6, 23, 10, 28) | rect(21, 23, 25, 28)
    L.p(c, 'marfil', 'b', cont=True)
    L.p(rect(8, 11, 23, 11) | rect(7, 15, 24, 15), 'marfil', 0)
    L.p(rect(5, 19, 26, 21), 'oro', 'b', cont=True)
    L.p(poli((15.5, 9), (19, 14), (15.5, 19), (12, 14)), 'oro', 'b', cont=True)
    L.p(rect(14, 12, 17, 16), 'rosa', 2)
    L.px([(14, 12)], '#ffffff')

@icono('HombrosAlba')        # placas blancas en escalera con su rayo
def _(L):
    p = rect(8, 12, 14, 16) | rect(5, 15, 12, 19) | rect(2, 18, 10, 23)
    L.p(par(poli((9, 12), (5, 3), (8, 4), (12, 11))), 'oro', 'b')
    L.p(par(p), 'marfil', 'b')
    L.p(par(rect(8, 16, 12, 16) | rect(5, 19, 10, 19) | rect(2, 23, 10, 24)), 'oro', 2)
    L.p(par(rect(8, 10, 13, 15)), 'oro', 'b', cont=True)
    L.p(par(rect(10, 12, 11, 13)), 'rosa', 2)

@icono('EspaldaAlba')        # capa de noche estrellada que se deshace en cuadros
def _(L):
    m = rect(7, 3, 24, 22)
    L.p(m, 'oro', 2)
    L.p(rect(8, 4, 23, 21), EQ['noche'], 1)
    L.p(rect(8, 4, 23, 4) | rect(8, 4, 8, 21), EQ['noche'], 2)
    L.px([(10, 7), (21, 8), (11, 17), (20, 18), (19, 6), (10, 12)], 'oro', 3)
    L.p(poli((15.5, 7), (21, 13), (15.5, 19), (10, 13)), 'oro', 1)
    L.p(poli((15.5, 9), (19, 13), (15.5, 17), (12, 13)), EQ['noche'], 0)
    L.p(rect(14, 11, 17, 15), EQ['durazno'], 2)
    L.p(rect(13, 2, 18, 5), 'rosa', 2, cont=True)
    for i, x in enumerate(range(7, 25, 3)):
        L.p(rect(x, 22, x + 1, 23), 'rosa' if i % 2 else EQ['durazno'], 2)
    for x, y, c in ((9, 25, 0), (14, 25, 1), (19, 25, 0), (23, 26, 1), (12, 28, 1), (17, 28, 0)):
        L.p(rect(x, y, x + 1, y + 1), 'rosa' if c else EQ['durazno'], 2)

# ---------------------------------------------------------------- Faraon
@icono('CabezaFaraon')       # tocado de franjas azul y oro
def _(L):
    m = poli((9, 5), (22, 5), (27, 15), (28, 28), (21, 28), (21, 15), (10, 15), (10, 28), (3, 28), (4, 15))
    L.p(m, 'azulrey', 'b')
    L.p(m & (YY % 4 == 1), 'oro', 2)
    L.p(m & (YY % 4 == 1) & (XX > 22), 'oro', 1)
    L.p(rect(10, 13, 21, 15), 'oro', 'b', cont=True)
    L.p(rect(14, 2, 17, 10), 'oro', 'b', cont=True)
    L.p(rect(13, 2, 18, 4), 'oro', 'b', cont=True)
    L.p(rect(15, 6, 16, 8), 'rojo', 2)

@icono('HombrosFaraon')      # collar ancho de cuentas con su joya
def _(L):
    fuera = elip(15.5, 7, 14, 17) & (YY >= 7)
    dentro = elip(15.5, 6, 7.5, 9)
    d = np.hypot((XX - 15.5) / 14, (YY - 7) / 17)
    m = fuera & ~dentro
    L.p(m, 'oro', 'b')
    L.p(m & (d > 0.66) & (d <= 0.8), 'azulrey', 2)
    L.p(m & (d > 0.8) & (d <= 0.9), 'turq', 2)
    L.p(m & (d > 0.66) & (d <= 0.9) & (XX % 4 == 0), 'oro', 1)
    L.p(m & (d > 0.9) & (XX % 3 == 0), 'rojo', 2)
    L.p(rect(12, 20, 19, 28), 'oro', 'b', cont=True)
    L.p(rect(14, 22, 17, 26), 'verde', 2)
    L.px([(14, 22)], 'verde', 3)

@icono('EspaldaFaraon')      # capa azul que se abre, con escarabajo de oro
def _(L):
    m = poli((10, 3), (21, 3), (27, 27), (4, 27))
    L.p(m, 'azulrey', 'b')
    L.p(m & ((XX == 12) | (XX == 19)), 'oro', 2)
    L.p(m & ~ero(ero(m)) & (YY > 5) & (YY < 25), 'oro', 2)
    L.p(rect(9, 2, 22, 4), 'oro', 'b', cont=True)
    L.p(rect(14, 6, 17, 7), 'rojo', 2)
    L.p(elip(15.5, 12.5, 3.6, 3), 'oro', 'o', cont=True)
    L.p(rect(15, 12, 16, 13), 'verde', 3)
    for y in (18, 21):
        L.p(rect(13, y, 14, y + 1) | rect(17, y, 18, y + 1), 'oro', 2)
    L.p(rect(4, 25, 27, 26), 'turq', 2)
    L.p(rect(4, 27, 27, 28) & (XX % 2 == 0), 'oro', 2)
    L.p(rect(4, 27, 27, 28) & (XX % 2 == 1), 'oro', 0)

# ---------------------------------------------------------------- Automata
@icono('CabezaAutomata')     # caldera de cobre con chimenea, antena y visor
def _(L):
    L.lin([(23, 9), (23, 5), (26, 5), (26, 3)], 'hierro', 2)
    L.px([(26, 2)], 'Fuego', 1)
    L.p(rect(12, 2, 19, 4) | rect(13, 4, 18, 8), 'bronce', 'b')
    c = (elip(15.5, 15, 11, 8) & (YY <= 15)) | rect(5, 15, 26, 26)
    L.p(c, 'bronce', 'b', cont=True)
    L.p(c & (YY <= 13) & ((XX * 3 + YY * 5) % 7 < 3), 'cobre', 1)
    L.p(rect(4, 13, 27, 14), 'oro', 2)
    L.p(rect(5, 17, 26, 22), 'hierro', 'b', cont=True)
    L.p(rect(8, 17, 13, 22), 'Fuego', 2)
    L.p(rect(9, 18, 12, 21), 'Fuego', 3)
    L.p(rect(18, 19, 19, 20) | rect(22, 19, 23, 20), 'turq', 3)
    L.px([(6, 24), (10, 24), (21, 24), (25, 24)], 'oro', 3)
    L.borra(rect(12, 25, 19, 27))

@icono('HombrosAutomata')    # cajas de cobre con chimenea y engrane
def _(L):
    L.p(par(rect(8, 5, 12, 6) | rect(9, 6, 11, 10)), 'bronce', 'b')
    L.p(par(rect(4, 10, 14, 22)), 'bronce', 'b')
    L.p(par(rect(4, 10, 14, 11)), 'oro', 2)
    L.p(par(rect(7, 13, 12, 14)), 'Fuego', 2)
    L.p(par(rect(10, 17, 14, 22)), 'hierro', 1)
    L.p(par(rect(11, 18, 11, 18) | rect(13, 18, 13, 18) | rect(11, 21, 11, 21) | rect(13, 21, 13, 21)), 'oro', 3)
    g = engranaje(5.5, 19.5, 5, 3.4, 8, 1.3)
    L.p(par(g), 'oro', 'b', cont=True)
    L.p(par(elip(5.5, 19.5, 1.2)), 'bronce', 0)

@icono('EspaldaAutomata')    # capa de placas remachadas con un engrane grande
def _(L):
    m = rect(8, 3, 23, 8) | rect(6, 8, 25, 18) | rect(5, 18, 26, 25) | rect(8, 25, 11, 29) | rect(20, 25, 23, 29)
    L.p(m, 'bronce', 'b')
    L.p(m & tejas(m, 5, 8), 'bronce', 0)
    L.p(m & ((XX // 4 + YY // 5) % 3 == 0) & ~tejas(m, 5, 8), 'hierro', 1)
    L.p(m & ((XX * 5 + YY * 3) % 11 == 0), 'cobre', 1)
    L.p(rect(8, 3, 23, 4), 'hierro', 2)
    g = engranaje(15.5, 13.5, 8, 6, 8, 1.8)
    L.p(g, 'oro', 'b', cont=True)
    L.p(elip(15.5, 13.5, 4), 'hierro', 0)
    L.p(rect(14, 12, 17, 15), 'Fuego', 2)
    L.px([(14, 12)], 'Fuego', 3)
    L.p(rect(9, 27, 10, 28) | rect(21, 27, 22, 28) | rect(13, 21, 18, 22), 'Fuego', 2)

# ---------------------------------------------------------------- Guerra
@icono('CabezaGuerra')       # yelmo oscuro de cuernos blancos y cresta roja
def _(L):
    cu = trazo(suave([(8, 14), (4, 12), (3, 7), (5, 2)]), 4.4, 1.2)
    for s in (0, 1):
        L.p(espejo(cu) if s else cu, 'hueso', 'b')
    L.px([(5, 2), (5, 3), (26, 2), (26, 3)], 'Fuego', 1)
    L.p(rect(11, 2, 20, 6), 'rojo', 'b')
    c = (elip(15.5, 15, 9, 9) & (YY <= 15)) | rect(7, 15, 24, 28)
    visor = rect(10, 16, 21, 19) | rect(14, 19, 17, 28)
    L.p(c & ~rect(12, 24, 19, 28), 'madera', 'b', cont=True)
    L.p(visor, EQ['vacio'], 1)
    L.p(rect(6, 12, 25, 13) | rect(15, 7, 16, 12), 'oro', 2)
    L.p(rect(9, 15, 22, 15) | rect(9, 15, 9, 20) | rect(22, 15, 22, 20) | rect(13, 20, 13, 23) | rect(18, 20, 18, 23), 'oro', 1)
    L.px([(11, 17), (12, 17), (19, 17), (20, 17)], 'Fuego', 1)

@icono('HombrosGuerra')      # placas en escalera con púa de hueso
def _(L):
    L.p(par(trazo([(10, 11), (9, 7), (10, 3)], 3.4, 1.2)), 'hueso', 'b')
    L.px([(10, 2), (10, 3), (21, 2), (21, 3)], 'Fuego', 1)
    p = poli((14, 11), (7, 11), (2, 20), (2, 25), (10, 25), (14, 18))
    L.p(par(p), 'madera', 'b')
    L.p(par(p & ((XX + YY * 2) % 6 == 0) & (XX < 9)), 'oro', 1)
    L.p(par(p & ~ero(p) & (YY >= 19)), 'oro', 2)
    L.p(par(rect(9, 13, 13, 17)), 'oro', 'b', cont=True)
    L.p(par(rect(10, 14, 12, 16)), 'Fuego', 1)
    L.p(par(rect(11, 14, 11, 14)), 'Fuego', 3)

@icono('EspaldaGuerra')      # estandarte oscuro con el eclipse
def _(L):
    m = poli((8, 3), (23, 3), (25, 29), (20, 25), (15.5, 29), (11, 25), (6, 29))
    L.p(m, EQ['vino'], 'b')
    L.p(m & ~ero(m) & (YY < 24), 'madera', 2)
    L.p(rect(7, 2, 24, 4), 'madera', 'b', cont=True)
    L.px([(9, 3), (13, 3), (18, 3), (22, 3)], 'oro', 3)
    L.p(elip(15.5, 12.5, 5.6), 'Fuego', 1)
    L.p(elip(15.5, 12.5, 4.2), EQ['vacio'], 0)
    L.p(aro(15.5, 12.5, 4.2, 4.2, 1) & (XX + YY < 27), EQ['vino'], 3)
    L.p(rect(13, 21, 18, 21), 'madera', 2)
    L.p(poli((14, 23), (17, 23), (15.5, 27)), 'Fuego', 1)
    L.px([(15, 6), (16, 6)], 'oro', 2)

# ---------------------------------------------------------------- Fenix
@icono('CabezaFenix')        # diadema de oro con penacho de llamas
def _(L):
    for x0, x1, yp, g in ((15.5, 4, 8, 4), (15.5, 27, 8, 4), (15.5, 9, 4, 4.4), (15.5, 22, 4, 4.4), (15.5, 15.5, 2, 5)):
        f = trazo([(x0, 19), ((x0 + x1) / 2, (19 + yp) / 2 + 1), (x1, yp)], g, 1)
        L.p(f, EQ['lava'], 1, cont=True)
        L.p(trazo([(x0, 19), ((x0 + x1) / 2, (19 + yp) / 2 + 1), (x1, yp)], g, 1, ini=0.45), EQ['lava'], 2)
        L.p(trazo([(x0, 19), ((x0 + x1) / 2, (19 + yp) / 2 + 1), (x1, yp)], g * 0.6, 1, ini=0.75), EQ['lava'], 3)
    b = (elip(15.5, 20, 12, 7) & ~elip(15.5, 16, 12, 6.5)) | rect(4, 19, 7, 24) | rect(24, 19, 27, 24)
    L.p(b, 'oro', 'b', cont=True)
    g = poli((15.5, 16), (20, 21), (15.5, 29), (11, 21))
    L.p(g, 'oro', 'b', cont=True)
    L.p(poli((15.5, 19), (18, 21.5), (15.5, 25), (13, 21.5)), 'Fuego', 1)
    L.px([(15, 21), (16, 21)], 'Fuego', 3)

@icono('HombrosFenix')       # placa de oro con plumas de brasa que cuelgan
def _(L):
    for i, (x, y1) in enumerate(((3, 27), (6, 29), (9, 27), (12, 24))):
        f = poli((x - 1.5, 14), (x + 1.5, 14), (x + 1.5, y1 - 3), (x, y1), (x - 1.5, y1 - 3))
        L.p(par(f), EQ['lava'], 1, cont=True)
        L.p(par(f & (YY >= y1 - 6)), EQ['lava'], 2)
        L.p(par(f & (YY >= y1 - 2)), EQ['lava'], 3)
    L.p(par(rect(2, 7, 14, 15)), 'oro', 'b', cont=True)
    L.p(par(rect(5, 9, 11, 13)), 'oro', 0)
    L.p(par(rect(6, 10, 10, 12)), 'oro', 2)
    L.p(par(rect(8, 11, 10, 11)), 'oro', 0)
    L.p(par(rect(2, 5, 9, 7)), 'oro', 'b', cont=True)

@icono('EspaldaFenix')       # alas abiertas de plumas encendidas
def _(L):
    ala = poli((14, 9), (9, 3), (3, 4), (2, 10), (2, 17), (4, 22), (6, 18), (8, 26), (10, 20), (12, 29), (14, 21))
    L.p(par(ala), EQ['lava'], 1)
    L.p(par(ala & (YY >= 12 + (XX % 4))), EQ['lava'], 2)
    L.p(par(ala & (YY >= 19 + (XX % 4))), EQ['lava'], 3)
    L.p(par(ala & (YY < 8 + XX * 0.2) & (XX < 12)), EQ['lava'], 0)
    L.oscuro(par(rect(5, 9, 5, 16) | rect(9, 9, 9, 18) | rect(13, 11, 13, 19)))
    L.p(rect(12, 5, 19, 12), 'oro', 'b', cont=True)
    L.p(rect(14, 7, 17, 10), 'Fuego', 1)
    L.px([(14, 7), (15, 7)], 'Fuego', 3)
    L.p(poli((14, 12), (17, 12), (15.5, 18)), 'oro', 'b', cont=True)

# ---------------------------------------------------------------- Leviatan
@icono('CabezaLeviatan')     # yelmo de escamas con aletas y coral
def _(L):
    L.p(trazo([(11, 9), (10, 5), (11, 2)], 2.4, 1.6) | trazo([(10, 6), (7, 4)], 1.8) | trazo([(18, 9), (19, 5)], 2.2, 1.6) | trazo([(19, 7), (22, 4)], 1.6), EQ['coral'], 'b')
    al = poli((9, 16), (2, 6), (2, 12), (4, 14), (2, 18), (8, 20))
    L.p(par(al), EQ['aleta'], 'b')
    L.lin([(8, 17), (3, 8)], 'hueso', 2)
    L.lin([(23, 17), (28, 8)], 'hueso', 2)
    c = (elip(15.5, 16, 8.5, 8) & (YY <= 16)) | rect(7, 16, 24, 28)
    L.p(c & ~rect(12, 22, 19, 28), EQ['mar'], 'b', cont=True)
    L.p(c & tejas(c, 3, 4) & ~rect(12, 22, 19, 28) & (YY > 10), EQ['mar'], 0)
    L.p(rect(8, 17, 23, 21) | rect(13, 21, 18, 22), 'oro', 'b', cont=True)
    L.px([(11, 19), (20, 19)], EQ['vacio'], 0)
    L.p(rect(13, 9, 18, 14), 'oro', 'b', cont=True)
    L.p(rect(14, 10, 17, 13), 'turq', 2)
    L.px([(15, 11), (16, 12)], 'turq', 3)

@icono('HombrosLeviatan')    # placa de oro sobre escamas, con rama de coral
def _(L):
    L.p(par(trazo([(8, 9), (8, 5), (6, 2)], 2.2, 1.4) | trazo([(8, 6), (11, 3)], 1.6)), EQ['coral'], 'b')
    e = rect(2, 14, 12, 26) | rect(12, 14, 14, 20)
    L.p(par(e), EQ['mar'], 'b')
    L.p(par(e & tejas(e, 3, 4) & (YY > 15)), EQ['mar'], 0)
    L.p(par(rect(2, 26, 12, 26) & (XX % 2 == 0)), 'turq', 3)
    L.p(par(rect(3, 9, 14, 15)), 'oro', 'b', cont=True)
    L.p(par(rect(6, 11, 11, 13)), 'oro', 0)
    L.p(par(rect(7, 12, 9, 12)), 'oro', 3)

@icono('EspaldaLeviatan')    # capa de mareas que acaba en tiras largas
def _(L):
    m = rect(8, 3, 23, 16)
    for x0, x1, y1 in ((5, 7, 26), (9, 11, 29), (13, 14, 23), (16, 18, 28), (20, 22, 24), (24, 26, 29)):
        m |= rect(x0, 12, x1, y1)
    m |= poli((8, 5), (23, 5), (26, 16), (5, 16))
    L.p(m, EQ['mar'], 'b')
    L.p(m & (XX % 4 == 0) & (YY > 6), EQ['mar'], 0)
    L.p(m & ~ero(m) & (YY > 14), 'hueso', 1)
    L.p(rect(8, 2, 23, 4), 'oro', 'b', cont=True)
    L.p(rect(13, 2, 18, 6), 'turq', 2, cont=True)
    L.px([(14, 3), (17, 5)], 'turq', 3)
    L.p(rect(10, 8, 21, 16), 'arenisca', 1, cont=True)
    L.p(aro(15.5, 12, 4, 3.6, 1.3), EQ['coral'], 1)
    L.px([(6, 25), (10, 28), (17, 27), (25, 28), (21, 23)], 'turq', 3)

# ---------------------------------------------------------------- Dragon
@icono('CabezaDragon')       # corona de jade con astas de oro
def _(L):
    asta = trazo([(12, 12), (9, 7), (9, 2)], 2.6, 1.4) | trazo([(9, 7), (5, 5), (4, 2)], 2, 1.2) | trazo([(10, 9), (13, 5)], 1.8, 1.2)
    L.p(par(asta), 'oro', 'b')
    c = (elip(15.5, 17, 10, 8) & (YY <= 17)) | rect(5, 17, 26, 27)
    L.p(c & ~rect(11, 22, 20, 28), 'jade', 'b', cont=True)
    L.p(c & tejas(c, 3, 5) & ~rect(11, 22, 20, 28) & (YY > 11), 'jadeosc', 1)
    L.p(rect(5, 19, 26, 21), 'oro', 'b', cont=True)
    L.p(poli((15.5, 8), (21, 13), (19, 21), (12, 21), (10, 13)), 'oro', 'b', cont=True)
    L.p(rect(13, 12, 18, 17), 'jade', 2)
    L.p(rect(14, 13, 17, 16), 'jade', 3)
    L.px([(15, 14), (16, 15)], EQ['vacio'], 0)
    L.p(rect(3, 21, 4, 26) | rect(27, 21, 28, 26), 'rojo', 1)

@icono('HombrosDragon')      # cúpulas de oro sobre escamas de jade con borla roja
def _(L):
    e = rect(2, 15, 13, 25)
    L.p(par(e), 'jade', 'b')
    L.p(par(e & tejas(e, 3, 4) & (YY > 16)), 'jadeosc', 1)
    L.p(par(rect(2, 14, 14, 15)), 'rojo', 1)
    d = elip(8.5, 13, 6.5, 8) & (YY <= 13)
    L.p(par(d), 'oro', 'o', cont=True)
    L.p(par(rect(7, 8, 10, 11)), 'jade', 3)
    L.p(par(rect(8, 9, 9, 10)), EQ['vacio'], 0)
    L.p(par(rect(2, 22, 3, 29)), 'rojo', 'b', cont=True)
    L.p(par(rect(2, 21, 3, 22)), 'oro', 2)

@icono('EspaldaDragon')      # lomo de escamas con espinazo de oro y dos colas
def _(L):
    m = poli((8, 3), (23, 3), (26, 20), (24, 27), (21, 29), (18, 22), (15.5, 20), (13, 22), (10, 29), (7, 27), (5, 20))
    L.p(m, 'rojo', 1)
    j = ero(m)
    L.p(j, 'jade', 'b')
    L.p(j & tejas(j, 3, 5), 'jadeosc', 1)
    L.p(rect(9, 2, 22, 5), 'oro', 'b', cont=True)
    L.p(rect(14, 3, 17, 5), 'jade', 3)
    for y in (8, 12, 16):
        L.p(poli((13, y), (18, y), (15.5, y + 3)), 'oro', 'b', cont=True)
    L.px([(10, 28), (21, 28)], 'marfil', 3)

# ---------------------------------------------------------------- Dios
@icono('CabezaDios')         # aro de sol detrás de un casco de mármol
def _(L):
    oro4 = ['a8641a', 'f0a82c', 'ffd860', 'fff6c0']
    h = aro(15.5, 12.5, 11.5, 11.5, 2.6)
    for a in (90, 141, 39, 192, -12):
        ca, sa = math.cos(math.radians(a)), -math.sin(math.radians(a))
        h |= poli((15.5 + ca * 14.5, 12.5 + sa * 14.5), (15.5 + ca * 10 - sa * 2.6, 12.5 + sa * 10 + ca * 2.6), (15.5 + ca * 10 + sa * 2.6, 12.5 + sa * 10 - ca * 2.6))
    L.p(h, oro4, 'b')
    c = rect(8, 13, 23, 28)
    L.p(c & ~rect(12, 23, 19, 28), 'marfil', 'b', cont=True)
    L.p(c & tejas(c, 4, 8) & (YY < 23), 'marfil', 0)
    L.p(rect(7, 20, 24, 22), oro4, 'b', cont=True)
    L.p(poli((15.5, 9), (20, 13), (20, 20), (11, 20), (11, 13)), oro4, 'b', cont=True)
    L.p(rect(14, 13, 17, 17), oro4, 3)
    L.px([(15, 14), (16, 14), (15, 15), (16, 15)], '#ffffff')

@icono('HombrosDios')        # sillares de mármol con una mano abierta encima
def _(L):
    mano = rect(6, 6, 10, 11) | rect(6, 3, 6, 6) | rect(8, 2, 8, 6) | rect(10, 3, 10, 6) | rect(4, 7, 5, 9) | rect(7, 11, 9, 13)
    L.p(par(mano), 'marfil', 'b')
    L.p(par(rect(8, 8, 8, 9)), 'turq', 3)
    b = rect(2, 14, 14, 23) | rect(2, 23, 9, 26)
    L.p(par(b), 'marfil', 'b')
    L.p(par(b & tejas(b, 4, 6) & (YY > 15)), 'marfil', 0)
    L.p(par(rect(2, 13, 14, 14)), EQ['noche'], 1)
    L.p(par(rect(2, 22, 14, 23)), 'oro', 2)
    L.p(par(rect(5, 17, 8, 20)), 'oro', 'b', cont=True)
    L.p(par(rect(6, 18, 7, 19)), 'oro', 3)

@icono('EspaldaDios')        # manto del firmamento: hoja negra con sol, grieta violeta y polvo de oro
def _(L):
    m = poli((9, 3), (22, 3), (26, 10), (26, 18), (21, 25), (17, 27), (17, 29), (14, 29), (14, 27), (10, 25), (5, 18), (5, 10))
    L.p(m, 'marfil', 'b')
    d = ero(ero(m))
    L.p(dil(d) & m, 'oro', 1)
    L.p(d, EQ['vacio'], 1)
    L.lin([(18, 9), (17, 12), (20, 14), (18, 17), (20, 20), (18, 23)], 'morado', 2)
    L.lin([(17, 12), (14, 14), (15, 17)], 'morado', 2)
    L.px([(19, 11), (19, 16), (19, 22)], 'morado', 3)
    L.px([(10, 16), (12, 18), (9, 19), (13, 21), (11, 22), (15, 22), (12, 24), (14, 19), (8, 14)], 'oro', 2)
    s = elip(15.5, 6, 3.6) | rect(10, 5, 21, 7)
    L.p(s, 'oro', 'b', cont=True)
    L.p(elip(15.5, 6, 2), 'oro', 3)
    L.p(rect(14, 27, 17, 29), 'oro', 'b', cont=True)

# ================================================================== SONIDOS DE VICTORIA (Config.Memes)
CONT_M = ['1d1426'] * 4      # el contorno, como si fuera un material

def rayas(L, pts, col='oro', t=3):
    """rayitas de sonido o de velocidad: [(x0, y0, x1, y1), ...]"""
    for x0, y0, x1, y1 in pts:
        L.lin([(x0, y0), (x1, y1)], col, t)

@icono('MemeBocina')         # megáfono rojo que grita
def _(L):
    L.p(poli((4, 14), (8, 13), (8, 20), (4, 19)), 'hierro', 'b')
    cono = poli((8, 13), (20, 5), (20, 28), (8, 20))
    L.p(cono, 'rojo', 'b', cont=True)
    L.p(cono & poli((8, 14), (20, 7), (20, 11), (8, 16)), 'rojo', 3)
    L.p(cono & rect(13, 0, 15, 31), 'marfil', 2)
    L.p(elip(20.5, 16.5, 2.6, 11.6), 'marfil', 'b', cont=True)
    L.p(elip(20.5, 16.5, 1.1, 8.6), 'rojo', 0)
    L.p(poli((8, 20), (12, 22), (12, 27), (8, 27)), 'hierro', 'b', cont=True)
    rayas(L, [(25, 8, 28, 5), (26, 16, 29, 16), (25, 25, 28, 28)])

@icono('MemeKazoo')          # trompeta de oro con su banderín
def _(L):
    L.p(rect(2, 11, 4, 16), 'oro', 'b')
    L.p(rect(4, 12, 20, 15), 'oro', 'b', cont=True)
    L.p(poli((18, 12), (24, 10), (28, 5), (29, 5), (29, 22), (28, 22), (24, 17), (18, 15)), 'oro', 'b', cont=True)
    L.p(rect(28, 6, 29, 21), 'oro', 3)
    for x in (9, 12, 15):                                                # los pistones
        L.p(rect(x, 8, x + 1, 12), 'acero', 2, cont=True)
        L.p(rect(x, 7, x + 1, 8), 'oro', 3)
    tela = poli((6, 16), (18, 16), (18, 27), (15, 24.5), (12, 27), (9, 24.5), (6, 27))
    L.p(tela, 'morado', 'b', cont=True)
    L.p(rect(6, 16, 18, 17), 'oro', 1)
    L.p(estrella(12, 21, 3.4, 1.5, n=5), 'oro', 3)

@icono('MemeRisas')          # máscara de comedia, llorando de risa
def _(L):
    cara = poli((4, 4), (27, 4), (28, 9), (27, 19), (22, 26), (15.5, 29), (9, 26), (4, 19), (3, 9))
    L.p(cara, 'oro', 'b')
    L.p(cara & elip(11, 9, 8, 4), 'oro', 2)
    for x in (6, 18):                                                    # ojos apretados de risa
        L.lin([(x, 12), (x + 3.5, 9), (x + 7, 12)], CONT)
        L.lin([(x, 13), (x + 3.5, 10), (x + 7, 13)], CONT)
    boca = poli((8, 16), (23, 16), (21, 22), (15.5, 25), (10, 22))
    L.p(boca, 'negro', 0, cont=True)
    L.p(boca & rect(0, 16, 31, 17), 'marfil', 3)
    L.p(boca & elip(15.5, 25, 4.4, 3), 'rojo', 1)
    for x in (3, 27):                                                    # lágrimas
        L.p(poli((x, 13), (x + 1.4, 16), (x + 0.7, 18.4), (x - 0.7, 18.4), (x - 1.4, 16)), 'azul', 2, cont=True)

@icono('MemeAbucheo')        # máscara de tragedia con un tomatazo
def _(L):
    cara = poli((4, 4), (27, 4), (28, 9), (27, 19), (22, 26), (15.5, 29), (9, 26), (4, 19), (3, 9))
    L.p(cara, 'azulrey', 'b')
    L.p(cara & elip(11, 9, 8, 4), 'azulrey', 2)
    for x, y in ((7, 12), (18, 12)):
        L.p(elip(x + 3, y + 1, 2.6, 2.4), 'negro', 0)
        L.px([(x + 2, y)], '#ffffff')
    L.lin([(6, 10), (12, 7)], CONT); L.lin([(25, 10), (19, 7)], CONT)
    boca = poli((9, 25), (10, 21), (15.5, 18.5), (21, 21), (22, 25), (15.5, 22))
    L.p(boca, 'negro', 0, cont=True)
    t = elip(22.5, 6.5, 5.6, 4.6) | poli((17, 8), (20, 8), (19, 14), (18, 14)) | poli((23, 9), (26, 9), (25.5, 17), (24, 17)) | rect(28, 11, 29, 12) | rect(14, 4, 15, 5)
    L.p(t, 'rojo', 'o', cont=True, c=(22.5, 7, 6))
    L.px([(20, 4), (21, 4), (20, 5)], 'rojo', 3)
    L.px([(23, 7), (25, 5), (24, 9)], 'arena', 2)

@icono('MemeResbalon')       # cáscara de plátano en el piso
def _(L):
    ama = ['a86a12', 'f0b020', 'ffdc4c', 'fff6b0']
    L.p(poli((14, 5), (18, 5), (19, 13), (13, 13)), ama, 'b')            # la punta
    L.p(rect(14, 2, 17, 5), 'madera', 1, cont=True)
    L.p(trazo(suave([(14, 12), (7, 15), (3.5, 24)]), 5, 2.2), ama, 'b', cont=True)
    L.p(trazo(suave([(18, 12), (25, 15), (28, 24)]), 5, 2.2), ama, 'b', cont=True)
    L.p(trazo(suave([(16, 12), (15, 19), (17, 27)]), 5.4, 2.4), ama, 'b', cont=True)
    L.lin(suave([(16, 14), (15, 19), (16, 25)]), 'marfil', 2)
    L.p(trazo(suave([(12.5, 13), (8, 16), (6, 21)]), 1), 'marfil', 2)
    L.p(trazo(suave([(20, 13), (24, 16), (26, 21)]), 1), 'marfil', 2)
    for x, y in ((3, 25), (28, 25), (17, 28)):
        L.px([(x, y)], 'madera', 0)
    rayas(L, [(4, 6, 7, 9), (24, 9, 27, 6)], 'gris', 2)

@icono('MemeBoing')          # caja de sorpresa: una estrella con cara salta en su resorte
def _(L):
    for k, y in enumerate((20, 17, 14, 11)):
        dx = (0, 1, 0, -1)[k]
        L.p(aro(15.5 + dx, y, 6.2, 2.7, 1.5), 'acero', 'b', cont=k > 0)
    L.p(estrella(15.5, 7, 6.4, 2.9, n=5), 'oro', 'b', cont=True)
    L.px([(14, 6), (14, 7), (17, 6), (17, 7)], CONT)                     # carita
    L.p(rect(6, 21, 25, 29), 'rojo', 'b', cont=True)
    for x in (7, 13, 19):
        L.p(poli((x, 28), (x + 2.5, 24), (x + 5, 28)), 'oro', 1)
    L.p(rect(5, 20, 26, 22), 'oro', 'b', cont=True)
    rayas(L, [(4, 13, 6, 15), (4, 7, 7, 8), (27, 13, 25, 15), (27, 7, 24, 8)], 'gris', 2)

@icono('MemeCabra')          # cabra de perfil, gritando
def _(L):
    L.p(poli((3, 29), (15, 29), (17, 18), (9, 12), (5, 17)), 'marfil', 'b')              # el cuello
    L.p(poli((8, 29), (13, 29), (15, 22), (12, 22)), 'marfil', 1)
    L.p(poli((14, 17), (25, 22), (25, 25), (20, 26), (13, 23)), 'marfil', 'b', cont=True)   # la quijada
    L.p(poli((17, 14), (27, 16), (25, 22), (16, 19)), 'negro', 0, cont=True)             # la boca
    L.p(poli((18, 18), (25, 20), (24, 22), (18, 20)), 'rosa', 1)
    L.p(elip(15, 12, 7, 6) | poli((16, 7), (24, 9), (28, 12), (28, 16), (24, 17), (15, 16)), 'marfil', 'o', cont=True, c=(17, 12, 9))
    L.p(rect(23, 16, 26, 17), 'marfil', 3)                                               # los dientes
    L.p(rect(26, 11, 28, 13), 'rosa', 1); L.px([(26, 14)], CONT)
    L.p(trazo(suave([(14, 7), (10, 3), (5, 4), (3, 9)]), 4.2, 1.8), 'madera', 'b', cont=True)   # el cuerno, con sus anillos
    L.px([(12, 4), (12, 5), (9, 3), (9, 4), (6, 4), (6, 5)], 'madera', 0)
    L.p(poli((11, 11), (4, 13), (4, 16), (7, 17), (11, 14)), 'arenisca', 'b', cont=True)  # la oreja
    L.p(rect(6, 14, 8, 15), 'rosa', 1)
    L.p(rect(16, 9, 20, 12), 'arena', 3, cont=True)                                      # ojo de cabra: la pupila va acostada
    L.p(rect(17, 10, 19, 11), CONT_M, 0)
    L.p(poli((17, 26), (22, 26), (19, 30)), 'arenisca', 'b', cont=True)                  # la barba

@icono('MemePatito')         # patito de hule
def _(L):
    ama = ['b8720e', 'f4b01c', 'ffde48', 'fff8b8']
    cuerpo = elip(14, 21.5, 11, 6.8) | poli((3, 15), (2, 13), (8, 18), (6, 22))
    L.p(cuerpo, ama, 'o', c=(14, 21, 11))
    L.p(elip(19, 10.5, 7.2, 7), ama, 'o', cont=True, c=(19, 10, 7))
    L.p(elip(12.5, 21, 5.4, 3.2), ama, 1, cont=True)
    L.p(elip(12, 20, 4, 1.6), ama, 2)
    L.p(poli((24, 10), (29, 11), (29, 13), (24, 14.5)), 'rojo', 2, cont=True)
    L.p(rect(25, 12, 29, 12), 'rojo', 1)
    L.p(rect(20, 7, 22, 10), CONT_M, 0); L.px([(20, 7), (21, 7), (20, 8)], '#ffffff')
    L.lin([(2, 28), (6, 27), (10, 28), (15, 27), (20, 28), (25, 27), (29, 28)], 'azul', 3)
    L.p(aro(5, 7, 2.6, 2.6, 1), 'azul', 3)
    L.px([(26, 3), (27, 3)], 'azul', 3)

@icono('MemeVillano')        # diablillo que se ríe
def _(L):
    for f in (lambda m: m, espejo):
        L.p(f(poli((6, 11), (3, 3), (11, 7))), 'rojo', 'b')
        L.p(f(poli((4, 14), (1.5, 11), (2, 18), (5, 19))), 'morado', 1, cont=True)
    cara = elip(15.5, 17, 12, 11.4)
    L.p(cara, 'morado', 'o', c=(15.5, 16, 12))
    for f in (lambda m: m, espejo):
        L.p(f(poli((7, 12), (14, 15), (13, 18), (9, 18))), 'arena', 3, cont=True)
        L.p(f(rect(11, 15, 12, 17)), CONT_M, 0)
        L.lin([(6, 10), (14, 14)] if f(rect(0, 0, 3, 3))[0, 0] else [(25, 10), (17, 14)], CONT)
    boca = poli((6, 20), (25, 20), (22, 25), (15.5, 27), (9, 25))
    L.p(boca, 'negro', 0, cont=True)
    L.p(boca & (rect(0, 20, 31, 21) | rect(0, 25, 31, 27)), 'marfil', 3)
    for x in (9, 12, 15, 18, 21):
        L.px([(x, 20), (x, 21)], CONT)

@icono('MemeCaja')           # caja registradora: ¡ka-chin!
def _(L):
    L.p(rect(8, 3, 23, 9), 'bronce', 'b')
    L.p(rect(10, 4, 21, 7), 'verde', 0, cont=True)
    L.p(rect(12, 5, 13, 6) | rect(15, 5, 16, 6) | rect(18, 5, 19, 6), 'verde', 3)
    cuerpo = poli((6, 10), (25, 10), (28, 21), (3, 21))
    L.p(cuerpo, 'bronce', 'b', cont=True)
    for y, x0, d in ((12, 8, 4), (15, 7, 5), (18, 6, 5)):                # teclas
        for k in range(4):
            x = x0 + k * d
            L.p(rect(x, y, x + 1, y + 1), 'turq' if k == 3 else 'rojo' if y == 18 else 'marfil', 2, cont=True)
    L.p(rect(27, 7, 28, 13), 'acero', 2, cont=True)                      # la palanca
    L.p(rect(26, 4, 29, 7), 'rojo', 'b', cont=True)
    L.p(rect(2, 22, 29, 29), 'madera', 'b', cont=True)                   # el cajón abierto
    L.p(rect(4, 23, 27, 25), 'negro', 0)
    for x in (6, 11, 16, 21):
        L.p(rect(x, 23, x + 3, 25), 'oro', 2); L.p(rect(x, 23, x + 3, 23), 'oro', 3)
    L.p(rect(13, 27, 18, 28), 'oro', 1)
    rayas(L, [(3, 4, 5, 6), (2, 9, 4, 9)])

@icono('MemeGong')           # gong de oro con su mazo
def _(L):
    L.p(rect(3, 3, 5, 29) | rect(26, 3, 28, 29), 'madera', 'b')
    L.p(rect(2, 3, 29, 6), 'rojo', 'b', cont=True)
    L.p(rect(2, 27, 8, 29) | rect(23, 27, 29, 29), 'madera', 'b', cont=True)
    L.lin([(11, 7), (12, 10)], 'marfil', 1); L.lin([(20, 7), (19, 10)], 'marfil', 1)
    L.p(elip(15.5, 17.5, 9.4), 'oro', 'o', cont=True)
    L.p(aro(15.5, 17.5, 7, 7, 1), 'oro', 0)
    L.p(elip(15.5, 17.5, 3), 'oro', 3, cont=False)
    L.p(trazo([(28, 27), (20, 20)], 1.8), 'madera', 2, cont=True)
    L.p(elip(20, 20, 3), 'rojo', 'o', cont=True)

@icono('MemeDisco')          # disco rayado
def _(L):
    L.p(elip(14.5, 17, 12.4), 'negro', 2)
    for r in (10.8, 8.8, 6.8):
        L.p(aro(14.5, 17, r, r, 1), 'negro', 0)
    for tajo in (poli((14.5, 17), (3, 9), (8, 3)), poli((14.5, 17), (26, 25), (21, 31))):   # el brillo de los surcos
        L.p(elip(14.5, 17, 12.4) & tajo & ~aro(14.5, 17, 10.8, 10.8, 1) & ~aro(14.5, 17, 8.8, 8.8, 1), 'hoja_luna', 1)
    L.p(elip(14.5, 17, 4.6), 'rojo', 'b', cont=True)
    L.p(rect(14, 16, 15, 17), 'negro', 0)
    L.lin([(23, 7), (20, 10), (23, 12), (20, 15)], 'turq', 2)            # el rayón
    L.p(rect(26, 3, 29, 6), 'acero', 'b', cont=True)                     # el brazo
    L.p(trazo([(27.5, 7), (27.5, 15), (22, 21)], 1.8), 'acero', 2, cont=True)
    L.p(rect(19, 20, 22, 23), 'oro', 'b', cont=True)

@icono('MemePastelazo')      # pastel de crema que vuela
def _(L):
    base = poli((4, 19), (27, 19), (24, 27), (7, 27))
    L.p(base, 'arena', 'b')
    for x in range(7, 26, 4):
        L.p(rect(x, 20, x, 26), 'arena', 0)
    crema = elip(15.5, 17, 13, 4) | elip(9, 13.5, 5, 4) | elip(21, 13.5, 5.4, 4.2) | elip(15, 10, 5.4, 4.4) | rect(4, 18, 6, 22) | rect(13, 18, 15, 23) | rect(23, 18, 24, 21)
    L.p(crema, 'marfil', 'o', cont=True, c=(15, 13, 11))
    L.p(elip(15, 5.4, 3), 'rojo', 'o', cont=True)
    L.lin([(16, 3), (18, 2)], 'verde', 1)
    for x, y, c in ((8, 13, 'rosa'), (12, 10, 'turq'), (19, 11, 'oro'), (23, 14, 'rosa'), (15, 15, 'morado'), (10, 17, 'oro'), (20, 17, 'turq')):
        L.px([(x, y), (x + 1, y)], c, 1)
    L.p(rect(2, 9, 3, 10) | rect(28, 7, 29, 8) | rect(27, 11, 27, 11), 'marfil', 3)

@icono('MemeTren')           # locomotora de vapor
def _(L):
    L.p(elip(8, 4.6, 5, 2.4) | elip(14, 3.6, 3, 1.8), 'gris', 'o')       # el humo
    L.p(rect(5, 8, 9, 14), 'hierro', 'b', cont=True)                     # chimenea
    L.p(rect(4, 8, 10, 9), 'oro', 2, cont=True)
    L.p(rect(3, 13, 20, 22), 'rojo', 'b', cont=True)                     # caldera
    L.p(rect(3, 15, 20, 15), 'rojo', 3)
    L.p(rect(8, 13, 8, 22) | rect(14, 13, 14, 22), 'oro', 1)
    L.p(elip(13.5, 12, 2.4, 2.4) & rect(0, 0, 31, 12), 'oro', 2, cont=True)
    L.p(rect(19, 8, 28, 22), 'azulrey', 'b', cont=True)                  # cabina
    L.p(rect(18, 6, 29, 8), 'oro', 'b', cont=True)
    L.p(rect(21, 11, 26, 15), 'arena', 3, cont=True)
    L.p(rect(2, 21, 29, 23), 'hierro', 'b', cont=True)
    L.p(rect(2, 16, 3, 18), 'arena', 3, cont=True)                       # el farol
    L.p(poli((2, 24), (2, 29), (5, 29), (5, 24)), 'oro', 1, cont=True)   # el quitapiedras
    for x0, x1 in ((7, 11), (14, 18), (22, 28)):                         # ruedas
        y0 = 29 - (x1 - x0)
        L.p(elip((x0 + x1) / 2, (y0 + 29) / 2, (x1 - x0) / 2 + 0.45), 'hierro', 'b', cont=True)
        m = (x1 - x0) // 2 - 1
        L.p(rect(x0 + 1 + (m > 1), y0 + 1 + (m > 1), x1 - 1 - (m > 1), 28 - (m > 1)), 'oro', 'b')

@icono('MemeCerdito')        # cerdito
def _(L):
    for f in (lambda m: m, espejo):
        L.p(f(poli((4, 3), (12, 7), (6, 14))), 'rosa', 'b')
        L.p(f(poli((6, 6), (10, 8), (7, 11))), 'rosa', 0)
    L.p(elip(15.5, 17, 12.4, 11.4), 'rosa', 'o', cont=True, c=(15.5, 16, 12))
    for x in (8, 21):                                                    # ojitos redondos
        L.p(rect(x, 12, x + 2, 15), CONT_M, 0); L.px([(x, 12)], '#ffffff')
    L.p(elip(15.5, 20, 6.2, 4.4), 'rosa', 3, cont=True)
    L.p(rect(12, 18, 13, 21) | rect(18, 18, 19, 21), 'rosa', 0)
    L.p(rect(5, 18, 7, 19) | rect(24, 18, 26, 19), 'rojo', 2)
    L.lin([(12, 26), (14, 27), (17, 27), (19, 26)], 'rosa', 0)

@icono('MemeCorneta')        # cono de fiesta que revienta en confeti
def _(L):
    cono = poli((3, 29), (12, 12), (20, 20))
    L.p(cono, 'morado', 'b')
    for a, b in (((7, 21), (11, 25)), ((9.5, 16.5), (15.5, 22.5))):
        L.p(cono & trazo([a, b], 2.4), 'oro', 2)
    L.p(elip(16, 16, 6, 2.6, ang=-45), 'oro', 'b', cont=True)
    L.p(elip(16, 16, 4.2, 1.2, ang=-45), 'negro', 1)
    L.p(trazo(suave([(17, 13), (15, 9), (18, 6), (16, 3)]), 1.6), 'turq', 2, cont=True)
    L.p(trazo(suave([(19, 15), (23, 17), (26, 14), (29, 16)]), 1.6), 'rosa', 1, cont=True)
    L.p(trazo([(18, 14), (22, 10)], 1.6), 'oro', 3, cont=True)
    for x, y, c, t in ((22, 4, 'rojo', 2), (26, 8, 'verde', 2), (20, 8, 'azul', 2), (28, 4, 'oro', 2), (10, 6, 'rosa', 1), (25, 21, 'morado', 2), (28, 24, 'turq', 1), (24, 27, 'oro', 2), (12, 3, 'oro', 3)):
        L.p(rect(x, y, x + 1, y + 1), c, t, cont=True)

@icono('MemeSorpresa')       # regalo con una pregunta: sale uno al azar
def _(L):
    L.p(rect(5, 13, 26, 29), 'morado', 'b')
    L.p(rect(3, 9, 28, 14), 'morado', 2, cont=True)
    L.p(rect(3, 9, 28, 9), 'morado', 3); L.p(rect(3, 14, 28, 14), 'morado', 0)
    for f in (lambda m: m, espejo):                                      # el moño
        L.p(f(aro(10.5, 5.6, 5, 3.4, 1.9, ang=-18)), 'oro', 'b', cont=True)
    L.p(rect(14, 4, 17, 9), 'oro', 'b', cont=True)
    q = trazo(arco(15.5, 19.5, 3.6, 3, 190, -70), 2) | rect(15, 22, 16, 24)
    L.p(q | rect(15, 26, 16, 27), 'oro', 3, cont=True)

# ================================================================== PARA LOS AVISOS
@icono('Espera')             # reloj de arena
def _(L):
    vidrio = poli((9, 6), (22, 6), (22, 9), (17, 15), (17, 16), (22, 22), (22, 25), (9, 25), (9, 22), (14, 16), (14, 15), (9, 9))
    L.p(vidrio, 'hoja_luna', 3)
    L.p(vidrio & (rect(9, 6, 10, 25) | rect(0, 0, 0, 0)), 'gris', 3)
    L.p(poli((11, 9), (20, 9), (16, 14), (15, 14)), 'arena', 2)
    L.p(rect(15, 14, 16, 21), 'arena', 2)
    L.p(poli((10, 25), (21, 25), (21, 23), (16, 19), (15, 19), (10, 23)), 'arena', 'b')
    for y in (3, 25):
        L.p(rect(6, y, 25, y + 3), 'oro', 'b', cont=True)
    for x in (6, 24):
        L.p(rect(x, 7, x + 1, 24), 'madera', 'b', cont=True)

@icono('Campana')            # campana de bronce que suena
def _(L):
    L.p(aro(15.5, 5, 3.4, 3, 1.4), 'oro', 'b')
    cuerpo = poli((13, 6), (18, 6), (21, 10), (22, 19), (25, 23), (6, 23), (9, 19), (10, 10))
    L.p(cuerpo, 'bronce', 'b', cont=True)
    L.p(cuerpo & rect(11, 8, 13, 21), 'bronce', 3)
    L.p(cuerpo & rect(0, 12, 31, 13), 'jade', 1)
    L.p(rect(5, 22, 26, 24), 'oro', 'b', cont=True)
    L.p(rect(14, 25, 17, 28), 'hierro', 'b', cont=True)
    for k in (-1, 1):                                                    # el sonido
        L.lin([(15.5 + k * 9.5, 9), (15.5 + k * 11.5, 13), (15.5 + k * 11, 17)], 'oro', 3)

@icono('Refugio')            # casa de piedra con la luz prendida
def _(L):
    L.p(rect(7, 14, 24, 28), 'arenisca', 'b')
    m = rect(8, 16, 23, 27)
    L.p(m & ((YY % 4 == 0) | ((XX + 3 * (YY // 4 % 2)) % 6 == 0)), 'arenisca', 1)
    L.p(rect(21, 4, 24, 12), 'piedra', 'b', cont=True)                   # la chimenea
    techo = poli((15.5, 3), (29, 15), (2, 15))
    L.p(techo, 'rojo', 'b', cont=True)
    L.p(techo & (YY % 4 == 1), 'rojo', 0)
    L.p(rect(2, 14, 29, 16), 'madera', 'b', cont=True)
    L.p(rect(10, 20, 14, 28), 'madera', 'b', cont=True)                  # la puerta
    L.px([(13, 24)], 'oro', 3)
    L.p(rect(18, 19, 21, 23), 'arena', 3, cont=True)                     # la ventana
    L.p(rect(2, 28, 29, 29), 'verde', 'b', cont=True)

@icono('Reinicio')           # tus puntos dan la vuelta y regresan: una flecha redonda con la estrella de los niveles
def _(L):
    vuelta = trazo(arco(15.5, 16.5, 11, 11, 118, -196), 4.6)
    L.p(vuelta, 'turq', 'b', cont=True)
    L.p(poli((3.5, 3.5), (15.5, 2.5), (12, 13.5)), 'turq', 'b', cont=True)   # la punta
    L.px([(6, 5), (7, 5), (8, 5), (9, 4)], 'turq', 3)
    oro4 = ['c8862a', 'ffc83c', 'fff0a0', 'ffffff']
    e = estrella(15.5, 17.5, 7.2, 3.3, n=5)
    L.p(e, oro4, 'b', cont=True)
    L.p(e & ero(e), oro4, 1)
    L.px([(15, 14), (14, 16)], '#fff0a0')

# --- misiones: las cabezas de los enemigos chicos y los avisos del cazador ---
@icono('Saqueador')          # saqueador de tumbas: sombrero café rojizo, ojos amarillos en la sombra y paliacate rojo
def _(L):
    som = ['4a1c16', '8a3620', 'b85230', 'e08a58']
    pal = ['7a1a14', 'c03020', 'ec5a3c', 'ffa070']
    ama = ['c88a10', 'ffc820', 'fff07a', 'ffffff']
    L.p(poli((2, 29), (4, 26), (27, 26), (29, 29)), 'cuero', 'b')                  # los hombros
    L.p(rect(5, 12, 26, 26), som, 'b', cont=True)                                 # la capucha
    L.p(rect(7, 14, 24, 20), 'negro', 0)                                          # la sombra del ala
    ojo = poli((8, 15), (14, 17.5), (14, 19), (8, 19))
    L.p(ojo | espejo(ojo), ama, 1)
    L.p(rect(9, 17, 11, 18) | rect(20, 17, 22, 18), ama, 2)
    L.p(rect(12, 18, 13, 19) | rect(18, 18, 19, 19), CONT_M, 0)                   # las pupilas
    banda = poli((6, 21), (25, 21), (26, 25), (20, 29), (11, 29), (5, 25))        # el paliacate
    L.p(banda, pal, 'b', cont=True)
    L.p(rect(12, 19, 19, 21), pal, 2, cont=True)                                  # el bulto de la nariz
    L.p(rect(12, 19, 19, 19), pal, 3)
    L.lin([(8, 24), (12, 26), (15, 28)], pal[0]); L.lin([(23, 24), (19, 26), (17, 28)], pal[0])
    L.px([(7, 22), (8, 22), (9, 22), (10, 22)], pal[3])
    copa = poli((10, 3), (17, 2), (21, 4), (22, 10), (9, 10), (9, 5))             # el sombrero
    L.p(copa, som, 'b', cont=True)
    L.p(rect(9, 8, 22, 9), 'negro', 2); L.p(rect(14, 8, 17, 9), 'oro', 2)
    L.px([(11, 4), (12, 4), (11, 5)], som[3])
    ala = poli((2, 12), (6, 10), (25, 10), (29, 12), (29, 13), (2, 13))
    L.p(ala, som, 'b', cont=True)
    L.p(rect(4, 11, 20, 11), som, 3)

@icono('Centinela')          # centinela de piedra: bloque de arenisca con musgo, cresta de oro y un solo ojo turquesa
def _(L):
    L.p(poli((2, 29), (5, 27), (26, 27), (29, 29)), 'arenisca', 'b')              # los hombros
    L.p(rect(9, 4, 18, 6), 'oro', 'b')                                            # la cresta
    L.p(rect(11, 2, 16, 4), 'marfil', 'b', cont=True)
    cab = rect(4, 7, 27, 27)
    L.p(cab, 'arenisca', 'b', cont=True)
    L.p(rect(5, 8, 26, 8), 'arenisca', 3)
    L.px([(7, 11), (8, 12), (21, 13), (6, 20), (25, 22), (9, 10), (9, 25)], 'arenisca', 0)   # picaduras
    L.p(rect(12, 7, 15, 14), 'oro', 'b', cont=True)                               # la tira de la frente
    L.p(rect(3, 14, 28, 16), 'arenisca', 'b', cont=True)                          # la ceja
    L.p(rect(4, 14, 27, 14), 'arenisca', 3)
    L.p(rect(7, 17, 24, 22), 'negro', 0)                                          # la rendija
    L.p(rect(13, 17, 18, 22), 'turq', 1)
    L.p(rect(13, 17, 17, 21), 'turq', 2)
    L.p(rect(14, 18, 15, 19), 'turq', 3)
    L.p(rect(10, 19, 11, 20) | rect(20, 19, 21, 20), 'turq', 0)                   # el resplandor
    L.p(rect(7, 24, 24, 27), 'arenisca', 2, cont=True)                            # la rejilla de abajo
    for x in (10, 14, 17, 21):
        L.p(rect(x, 24, x, 27), CONT_M, 0)
    mus = poli((19, 5), (24, 4), (28, 6), (29, 10), (27, 13), (26, 9), (23, 12), (22, 8), (19, 8))   # el musgo
    L.p(mus, 'verde', 'b', cont=True)
    L.p(rect(21, 5, 23, 5) | rect(25, 6, 26, 6), 'verde', 3)
    L.p(rect(3, 9, 4, 12), 'verde', 2, cont=True)

@icono('Espiritu')           # espíritu de las ruinas: yelmo gris pálido con cresta, ojos azul hielo y llamas azules
def _(L):
    fan = ['4a5674', '8a98b4', 'c6d0e0', 'ffffff']
    fue = ['2a78d0', '4cc0ff', '9ce4ff', 'ffffff']
    for pts, g in (([(22, 12), (25, 7), (24, 2)], 5), ([(26, 14), (29, 10), (28, 6)], 3.4), ([(7, 12), (4, 8), (5, 4)], 3.6)):   # las llamas
        L.p(trazo(suave(pts), g, 1), fue, 1)
        L.p(trazo(suave(pts), g * 0.45, 0.6, fin=0.7), fue, 2)
    L.p(poli((2, 29), (5, 25), (26, 25), (29, 29)), fan, 'b')                     # los hombros
    L.p(rect(3, 25, 28, 26), 'marfil', 1, cont=True)
    yel = poli((12, 3), (19, 3), (23, 6), (25, 10), (25, 19), (6, 19), (6, 10), (8, 6))
    L.p(yel, fan, 'b', cont=True)
    for y in (6, 9):
        L.p(yel & ero(yel) & rect(0, y, 31, y), fan, 0)                           # las láminas del yelmo
    L.p(rect(14, 2, 17, 11), 'marfil', 'b', cont=True)                            # la cresta
    L.p(rect(14, 2, 17, 11) & (YY % 3 == 1), 'oro', 1)
    L.p(rect(8, 12, 23, 18), 'negro', 0)                                          # la visera
    ojo = poli((10, 13), (14, 15), (14, 17), (11, 17), (10, 15))
    L.p(ojo | espejo(ojo), fue, 1)
    L.px([(10, 13), (10, 14), (11, 14), (21, 13), (21, 14), (20, 14)], '#ffffff')
    L.px([(12, 17), (13, 17), (18, 17), (19, 17)], fue[2])
    boz = poli((7, 19), (24, 19), (24, 23), (21, 26), (10, 26), (7, 23))          # el bozal
    L.p(boz, fan, 'b', cont=True)
    L.p(rect(13, 19, 18, 23), fan, 2, cont=True)
    L.p(rect(13, 19, 18, 19), fan, 3)
    L.px([(9, 21), (10, 21), (21, 21), (22, 21), (9, 23), (22, 23)], fan[0])
    L.chispa([(20, 2), (29, 3), (3, 2)], fue[2])

@icono('Momia')              # momia: media máscara de oro y azul, y del otro lado vendas con un ojo verde y dientes
def _(L):
    ver = ['0a6a1c', '22d83c', '8cff7a', 'ffffff']
    L.p(poli((2, 29), (5, 26), (26, 26), (29, 29)), 'venda', 'b')                 # los hombros
    L.p(rect(2, 27, 12, 29), 'oro', 'b', cont=True)
    cab = poli((6, 5), (25, 5), (27, 8), (27, 24), (24, 27), (7, 27), (4, 24), (4, 8))
    L.p(cab, 'venda', 'b', cont=True)
    L.p(cab & ero(cab) & (XX >= 15) & ((YY % 4 == 0) | ((YY % 4 == 2) & (XX % 7 == 3))), 'venda', 0)   # las vendas
    L.p(rect(20, 3, 23, 5), 'venda', 'b', cont=True)                              # el nudo
    mas = poli((6, 5), (17, 5), (16, 9), (18, 12), (15, 16), (16, 20), (13, 23), (13, 27), (7, 27), (4, 24), (4, 8))   # la máscara rota
    L.p(mas, 'oro', 'b', cont=True)
    L.p(mas & ero(mas) & rect(0, 5, 31, 10) & (XX % 4 < 2), 'azulrey', 2)          # el tocado a rayas
    L.p(mas & ero(mas) & rect(4, 11, 6, 24) & (YY % 4 < 2), 'azulrey', 2)
    L.p(rect(8, 2, 11, 5), 'oro', 'b', cont=True); L.px([(9, 3), (10, 3)], 'azulrey', 2)
    L.oscuro(rect(6, 11, 16, 11) & mas)
    L.p(rect(7, 13, 13, 17), 'azulrey', 1)                                        # el ojo pintado
    L.p(rect(8, 14, 12, 16), 'negro', 0)
    L.p(rect(9, 14, 11, 16), ver, 1); L.px([(9, 14), (10, 14)], ver[2])
    L.p(rect(8, 23, 11, 23), 'oro', 0)                                            # la boca de la máscara
    L.px([(10, 20), (11, 20)], 'oro', 0)
    L.p(elip(21.5, 14.5, 4.6, 4.2), 'negro', 0)                                   # la cuenca
    L.p(rect(20, 13, 23, 16), ver, 1)
    L.p(rect(20, 13, 22, 15), ver, 2); L.px([(20, 13)], '#ffffff')
    L.px([(19, 14), (19, 15), (24, 14), (24, 15), (21, 12), (22, 17)], ver[0])
    L.p(rect(15, 20, 26, 24), 'negro', 0)                                         # la boca con dientes
    for x in (16, 19, 22):
        L.p(rect(x, 20, x + 1, 21), 'marfil', 3)
    for x in (17, 20, 23):
        L.p(rect(x, 23, x + 1, 24), 'marfil', 2)

@icono('Chacal')             # guardián chacal: cabeza negra de orejas largas con oro, ojos verdes y colmillos
def _(L):
    neg = ['1a1a2a', '383c56', '5a6080', '8890b0']
    ver = ['0a6a1c', '22d83c', '8cff7a', 'ffffff']
    L.p(poli((2, 29), (4, 27), (27, 27), (29, 29)), 'oro', 'b')                   # el collar
    L.p(rect(3, 28, 28, 28) & (XX % 4 < 2), 'azulrey', 2)
    ore = poli((5, 15), (3, 5), (5, 2), (7, 2), (13, 13))
    den = poli((7, 12), (5, 6), (6, 5), (10, 12))
    for m, d in ((ore, den), (espejo(ore), espejo(den))):
        L.p(m, neg, 'b', cont=True)
        L.p(d, 'oro', 1); L.p(d & (XX % 31 < 7) & ero(d), 'oro', 2)
    cab = poli((6, 12), (25, 12), (27, 16), (26, 22), (21, 26), (10, 26), (5, 22), (4, 16))
    L.p(cab, neg, 'b', cont=True)
    L.p(cab & ero(cab) & rect(0, 15, 31, 16), neg, 2)
    L.p(rect(5, 12, 26, 14), 'oro', 'b', cont=True)                               # la diadema
    L.p(rect(6, 13, 25, 13) & (XX % 4 >= 2), 'azulrey', 2)
    L.p(rect(13, 10, 18, 14), 'oro', 'b', cont=True)
    L.p(rect(15, 11, 16, 13), 'rojo', 2)
    ojo = poli((6, 16), (13, 18), (13, 20), (8, 20), (6, 18))
    L.oscuro(dil(ojo | espejo(ojo)) & cab)
    L.p(ojo | espejo(ojo), ver, 1)
    L.p(rect(8, 17, 10, 18) | rect(21, 17, 23, 18), ver, 2)
    L.px([(8, 17), (23, 17)], '#ffffff')
    L.p(rect(11, 19, 12, 20) | rect(19, 19, 20, 20), ver, 0)
    hoc = poli((12, 19), (19, 19), (21, 23), (20, 28), (11, 28), (10, 23))        # el hocico
    L.p(hoc, neg, 'b', cont=True)
    L.p(rect(13, 20, 18, 20), neg, 3)
    L.p(rect(14, 22, 17, 23), CONT_M, 0); L.px([(14, 22)], neg[3])                # la nariz
    L.p(rect(11, 26, 20, 26), CONT_M, 0)
    L.p(rect(12, 26, 13, 28) | rect(18, 26, 19, 28), 'marfil', 3, cont=True)      # los colmillos

@icono('Esqueleto')          # esqueleto guerrero: cabeza cuadrada de hueso con casco, penacho rojo, ojos naranjas y dientotes
def _(L):
    nar = ['c83c14', 'ff7a1e', 'ffd250', 'ffffff']
    for k in (0, 1):                                                              # las hojas de la espalda
        h = poli((2, 22), (2, 8), (3, 4), (5, 12), (5, 22))
        h = espejo(h) if k else h
        L.p(h, 'hierro', 'b')
        L.p(h & rect(0, 13, 31, 20) & (XX % 31 >= 3), nar, 1)
        L.p(h & rect(0, 15, 31, 17) & (XX % 31 >= 3), nar, 2)
    L.p(poli((3, 29), (6, 27), (25, 27), (28, 29)), 'hueso', 'b')
    L.p(rect(12, 3, 19, 6) | rect(13, 2, 18, 3), 'rojo', 'b')                         # el penacho
    L.px([(14, 3), (15, 3)], 'rojo', 3)
    cab = rect(5, 9, 26, 21)
    L.p(cab, 'hueso', 'b', cont=True)
    L.p(rect(7, 20, 24, 28), 'hueso', 'b', cont=True)                             # la quijada
    L.p(rect(5, 6, 26, 10), 'hierro', 'b', cont=True)                             # el casco
    L.p(rect(5, 8, 26, 9), 'oro', 2)
    L.oscuro(rect(5, 11, 26, 11))
    L.p(rect(13, 5, 18, 10), 'oro', 'b', cont=True)
    L.p(rect(7, 12, 13, 17) | rect(18, 12, 24, 17), 'negro', 0)                   # los ojos
    L.p(rect(9, 13, 12, 16) | rect(19, 13, 22, 16), nar, 1)
    L.p(rect(9, 13, 11, 15) | rect(19, 13, 21, 15), nar, 2)
    L.px([(9, 13), (19, 13)], '#ffffff')
    L.p(rect(15, 17, 16, 18), 'hueso', 0)                                         # la nariz, un cuadrito
    L.p(rect(8, 20, 23, 27), 'marfil', 2)                                         # los dientotes
    L.p(rect(8, 20, 23, 20), 'marfil', 3)
    L.p(rect(8, 23, 23, 24), CONT_M, 0)
    for x in (11, 15, 16, 20):
        L.p(rect(x, 20, x, 27), CONT_M, 0)
    L.p(rect(12, 25, 14, 27), 'oro', 2)                                           # su diente de oro

@icono('Brujo')              # brujo: capucha morada con corona de hierro y una cara de brasa con ojos y boca encendidos
def _(L):
    mor = ['2a1c4a', '4a3478', '6e52a4', '9c84d0']
    bra = ['a03410', 'f0701a', 'ffb030', 'fff0a0']
    L.p(poli((2, 29), (5, 25), (26, 25), (29, 29)), mor, 'b')                     # los hombros
    L.p(rect(11, 2, 20, 9), mor, 'b')                                             # la punta del gorro
    L.p(rect(12, 4, 19, 4) | rect(12, 7, 19, 7), mor, 0)
    cap = poli((5, 11), (26, 11), (27, 24), (23, 27), (8, 27), (4, 24))
    L.p(cap, mor, 'b', cont=True)
    L.p(poli((8, 13), (23, 13), (24, 23), (21, 26), (10, 26), (7, 23)), 'negro', 0)
    car = poli((10, 14), (21, 14), (23, 17), (23, 22), (20, 25), (11, 25), (8, 22), (8, 17))
    L.p(car, bra, 1)
    L.p(car & ero(car) & rect(0, 0, 31, 18), bra, 1)
    L.p(car & ~ero(car) & (YY > 19), bra, 0)
    ojo = poli((9, 15), (14, 17.5), (14, 19), (10, 19), (9, 17))
    L.p(ojo | espejo(ojo), bra, 3)
    L.px([(12, 19), (13, 19), (18, 19), (19, 19)], CONT)
    L.p(rect(10, 21, 21, 23), CONT_M, 0)                                          # la boca de dientes de sierra
    L.px([(11, 21), (13, 21), (15, 21), (16, 21), (18, 21), (20, 21), (12, 23), (14, 23), (17, 23), (19, 23)], bra[1])
    L.p(rect(11, 22, 20, 22), bra, 3)
    cor = rect(3, 9, 28, 12)                                                      # la corona de hierro
    L.p(cor, 'hierro', 'b', cont=True)
    for x in (3, 9, 21, 27):
        L.p(rect(x, 7, x + 1, 9), 'hierro', 'b', cont=True)
    L.p(rect(14, 8, 17, 12), bra, 2, cont=True); L.px([(14, 8), (15, 8)], bra[3])
    L.chispa([(4, 4), (27, 3), (24, 6)], bra[2])

@icono('Llamado')            # signo de admiración dorado y gordo: alguien tiene una misión para ti
def _(L):
    oro4 = ['c8862a', 'ffc83c', 'fff0a0', 'ffffff']
    can = ['6a3414', '9a5a1a', 'c8862a', 'ffc83c']
    palo = poli((11, 2), (20, 2), (21, 3), (21, 6), (19, 19), (12, 19), (10, 6), (10, 3))
    bola = rect(12, 22, 19, 28) | rect(11, 23, 20, 27)
    L.p(mueve(palo, 2, 1) | mueve(bola, 2, 1), can, 1)                            # el canto
    L.p(palo, oro4, 'b', cont=True)
    L.p(palo & ero(palo), oro4, 1)
    L.p(rect(12, 5, 13, 14), oro4, 2); L.p(rect(12, 5, 13, 7), oro4, 3)
    L.p(bola, oro4, 'b', cont=True)
    L.p(bola & ero(bola), oro4, 1)
    L.p(rect(13, 24, 14, 25), oro4, 3)
    L.chispa([(5, 6), (6, 6), (5, 7), (6, 7), (26, 12), (27, 12), (26, 13), (27, 13), (6, 22), (25, 24), (4, 14), (27, 4)], oro4[2])

@icono('Cumplida')           # pergamino con su sello y una palomita verde grande: misión lista para cobrar
def _(L):
    L.p(rect(5, 6, 22, 26), 'papel', 'b')
    L.p(rect(6, 8, 21, 8), 'papel', 0)
    for y, x1 in ((11, 19), (14, 17), (17, 19)):
        L.p(rect(8, y, x1, y), 'cuero', 1)
    for y in (3, 25):                                                             # los rollos
        L.p(rect(3, y, 24, y + 3), 'papel', 'b', cont=True)
        L.p(rect(4, y, 23, y), 'papel', 3)
        L.px([(3, y + 1), (3, y + 2), (24, y + 1), (24, y + 2)], 'cuero', 1)
    L.p(rect(7, 19, 12, 24) & ~rect(7, 19, 7, 19) & ~rect(12, 19, 12, 19) & ~rect(7, 24, 7, 24) & ~rect(12, 24, 12, 24), 'rojo', 'b', cont=True)   # el sello
    L.p(rect(9, 21, 10, 22), 'rojo', 0)
    pal = trazo([(13, 16), (18, 22), (27, 7)], 4.6)                               # la palomita
    vd = ['14702a', '2cc040', '7af060', 'e0ffb0']
    L.p(pal, vd, 'b', cont=True)
    L.p(pal & ero(pal), vd, 1)
    L.px([(25, 8), (26, 7), (24, 10), (13, 16)], vd[3])

@icono('Encargos')           # tablero de madera con tres papeles clavados
def _(L):
    L.p(rect(6, 23, 8, 29) | rect(23, 23, 25, 29), 'madera', 'b')                 # las patas
    L.p(rect(2, 4, 29, 24), 'madera', 'b', cont=True)                             # el marco
    L.p(rect(4, 6, 27, 22), 'cuero', 1)                                           # el fondo
    L.p(rect(4, 6, 27, 6), 'cuero', 0)
    L.p(rect(4, 14, 27, 14) & (XX % 6 != 0), 'cuero', 0)
    def papel(x0, y0, x1, y1, mat, pin):
        L.p(rect(x0, y0, x1, y1), mat, 2, cont=True)
        L.p(rect(x0, y1, x1, y1), mat, 1)
        for y in range(y0 + 3, y1 - 1, 2):
            L.p(rect(x0 + 1, y, x1 - 1 - (y % 4 == 0), y), 'cuero', 2)
        cx = (x0 + x1) // 2
        L.p(rect(cx, y0 - 1, cx + 1, y0), pin, 2, cont=True)
    papel(5, 8, 11, 17, 'papel', 'rojo')
    papel(14, 7, 20, 14, 'marfil', 'azul')
    papel(18, 13, 25, 21, 'papel', 'rojo')
    L.px([(2, 4), (29, 4), (2, 24), (29, 24)], 'madera', 0)
    L.p(rect(3, 4, 28, 4), 'madera', 3)

# --- amigos y novedades ---
@icono('Amigos')             # dos cazadores hombro con hombro: atrás capucha turquesa, adelante la capucha verde del héroe
def _(L):
    p1 = ['5a2a2a', '8a4a32', 'b06a42', 'd08a58']
    p2 = ['8a4a32', 'c8824e', 'eab07a', 'ffd8a8']
    L.p(poli((2, 29), (2, 24), (5, 21), (15, 21), (18, 24), (18, 29)), 'turq', 'b')            # el de atrás
    cap = elip(9.5, 12, 7.6, 8.4) | poli((6, 5), (10, 2), (13, 5))
    L.p(cap, 'turq', 'b', cont=True)
    L.px([(6, 7), (7, 6), (8, 5)], 'turq', 3)
    car = elip(9.5, 13.5, 4.8, 4.9)
    L.oscuro(dil(car) & cap)
    L.p(car, p1, 2); L.p(car & (YY <= 10), p1, 1); L.p(car & (XX >= 14), p1, 1)
    L.p(rect(7, 12, 7, 14) | rect(11, 12, 11, 14), CONT_M, 0)
    L.px([(7, 16), (8, 17), (9, 17), (10, 17), (11, 16)], p1[0])
    hom = poli((10, 29), (10, 26), (13, 23), (27, 23), (29, 26), (29, 29))                      # el de adelante
    L.p(hom, 'verde', 'b', cont=True)
    cap = elip(20.5, 15, 8.6, 9.2) | poli((17, 7), (21, 4), (24, 7))
    L.p(cap, 'verde', 'b', cont=True)
    L.px([(15, 10), (16, 9), (17, 8), (14, 12)], 'verde', 3)
    L.p(cap & rect(26, 12, 29, 22), 'verde', 0)
    car = elip(20.5, 16.5, 5.8, 5.6)
    L.oscuro(dil(car) & cap)
    L.p(car, p2, 2); L.p(car & (YY <= 12), p2, 1); L.p(car & (XX >= 25), p2, 1)
    L.p(rect(17, 15, 18, 17) | rect(23, 15, 24, 17), CONT_M, 0)
    L.px([(17, 15), (23, 15)], '#ffffff')
    L.px([(18, 19), (19, 20), (20, 20), (21, 20), (22, 20), (23, 19)], p2[0])
    L.px([(16, 18), (25, 18)], 'rosa', 2)
    L.p(rect(19, 24, 22, 26), 'oro', 'b', cont=True)                                            # el broche

@icono('Novedades')          # cuerno de caza de latón con correa de cuero y tres rayitas de sonido
def _(L):
    lat = ['8f4a1c', 'd98f27', 'f8cb4a', 'fff4b0']
    L.p(trazo(suave([(7, 22), (8, 28), (14, 29), (19, 26), (20, 22)]), 1.6), 'cuero', 2)          # la correa
    cur = suave([(3, 16), (5, 21), (11, 23), (17, 20), (21, 13)], 10)
    cu = trazo(cur, 2.2, 9.5)
    L.p(cu, lat, 'b', cont=True)
    L.p(cu & ero(cu), lat, 1)
    L.p(trazo(suave([(5, 19), (7, 21), (12, 21.5), (16, 18), (18, 13)], 10), 1, 2.2, ini=0.3), lat, 3)   # el brillo
    L.p(trazo(suave([(8, 24), (13, 25), (19, 22), (23, 16)], 10), 1, 1.6), lat, 0)               # la sombra de abajo
    for f in (0.34, 0.66):                                                                       # los anillos donde se amarra la correa
        i = int(f * (len(cur) - 1)); a, b = cur[i], cur[i + 1]
        dx, dy = b[0] - a[0], b[1] - a[1]; n = math.hypot(dx, dy); g = 2.2 + 7.3 * f + 1
        an = trazo([(a[0] - dy / n * g / 2, a[1] + dx / n * g / 2), (a[0] + dy / n * g / 2, a[1] - dx / n * g / 2)], 1.6)
        L.p(an, 'cuero', 1)
    L.p(rect(2, 14, 4, 16), lat, 'b', cont=True)                                                 # la boquilla
    boca = elip(22.5, 11.5, 6.6, 3.4, -32)
    L.p(boca, lat, 'b', cont=True)
    L.p(elip(22.5, 11.5, 4.8, 1.9, -32), 'negro', 1)
    L.lin([(20, 5), (19, 3)], lat[3]); L.lin([(25, 5), (28, 2)], lat[3]); L.lin([(28, 9), (30, 8)], lat[3])   # el sonido

@icono('Valle')              # el Valle del Coloso Dormido: pico de hielo nevado, la aurora verde agua detrás y los dos ojos ámbar del coloso
def _(L):
    noche = ['0c1a40', '12285a', '1a3a74', '2a5a9a']
    aur = ['5a48c0', '1fc4ae', '3cebc0', 'b4ffe0']
    hie = ['24509c', '3f82d0', '78bcf0', 'd4f0ff']
    L.p(rect(2, 2, 29, 29), noche, 1)
    L.p(rect(2, 2, 29, 5), noche, 0)
    banda = trazo(suave([(1, 13), (8, 9), (16, 12), (24, 8), (31, 11)]), 3.2)       # la orilla viva de la aurora
    for x in range(2, 30):                                                        # sus rayitos hacia arriba, con la punta violeta
        ys = np.nonzero(banda[:, x])[0]
        if len(ys) == 0:
            continue
        alto = (5, 8, 4, 7, 9, 5, 6)[x % 7]
        L.p(rect(x, ys.min() - alto, x, ys.min()), aur, 1)
        L.p(rect(x, ys.min() - alto, x, ys.min() - alto + 1), aur, 0)
    L.p(banda, aur, 2)
    L.p(mueve(banda, 0, 1) & banda & mueve(banda, 0, -1), aur, 3)
    L.px([(5, 4), (26, 3), (14, 3)], '#e8f4ff')
    pico = poli((15.5, 7), (20, 12), (22, 11), (28, 22), (29, 29), (2, 29), (4, 21), (9, 14), (11, 15))
    L.p(pico, hie, 'b', cont=True)
    L.p(pico & (XX >= 17) & ero(pico), hie, 0)                                    # la cara en sombra
    L.p(pico & ero(pico) & ((XX - YY) % 7 == 0) & (XX < 17), hie, 3)              # vetas del hielo, en diagonal
    nieve = poli((15.5, 7), (20, 12), (22, 11), (24, 15), (21, 14), (19, 17), (16, 13), (13, 17), (11, 15), (9, 14), (7, 17), (9, 14), (11, 15))
    L.p(nieve & pico, 'gris', 3)
    L.p(nieve & pico & (XX >= 18), 'Hielo', 2)
    L.p(rect(10, 19, 21, 23), hie, 0)                                             # la sombra del coloso dentro del hielo
    L.p(rect(11, 20, 13, 21) | rect(18, 20, 20, 21), 'oro', 2)                    # sus ojos
    L.px([(11, 20), (18, 20)], 'oro', 3)
    L.p(poli((2, 29), (2, 26), (8, 25), (15, 27), (23, 25), (29, 27), (29, 29)), 'gris', 3, cont=True)      # la nieve del piso
    L.p(rect(2, 29, 29, 29), 'Hielo', 2)

def _lobo(L, pelo, claro, ojo, cristal, grande=False):
    """cabeza de lobo de frente: orejas puntiagudas, cristales del lomo asomando detrás, ojos encendidos y hocico claro"""
    k = 1.35 if grande else 1.0
    ore = poli((4, 16), (2, 6), (3, 3), (5, 3), (12, 11), (12, 15))
    den = poli((5, 13), (4, 7), (9, 12), (9, 14))
    for m, d in ((ore, den), (espejo(ore), espejo(den))):
        L.p(m, pelo, 'b', cont=True)
        L.p(d, ['5a2a4a'] * 4, 0)
    for (x, y, h, g, inc) in ((16.5, 11, 6.5 * k, 2.4 * k, 2.0), (12.5, 11, 4.5 * k, 1.8, 1.0), (20, 11, 4 * k, 1.6, 1.5)):      # los cristales del lomo, asomando entre las orejas
        cr = poli((x - g, y + 2), (x - g * 0.3 + inc, y - h), (x + g * 0.6 + inc, y - h + 1.5), (x + g, y + 2))
        L.p(cr, cristal, 'b', cont=True)
        L.p(cr & (XX <= x) & ero(cr), cristal, 3)
    cab = poli((8, 10), (23, 10), (26, 14), (29, 20), (25, 21), (26, 24), (22, 24), (20, 27), (11, 27), (9, 24), (5, 24), (6, 21), (2, 20), (5, 14))
    L.p(cab, pelo, 'b', cont=True)
    L.p(rect(14, 11, 17, 15) & cab, pelo, 2)                                      # la frente, un tono arriba
    mej = poli((2, 20), (8, 18), (10, 24), (5, 24), (6, 21))
    L.p((mej | espejo(mej)) & cab & ero(cab), claro, 1)                           # las mejillas en punta, más claras
    L.p(rect(6, 21, 8, 22) | rect(23, 21, 25, 22), claro, 2)
    ceja = poli((6, 14), (13, 16), (13, 17), (6, 15))
    L.p((ceja | espejo(ceja)), pelo, 0)                                           # el ceño
    ojo_m = poli((7, 16), (13, 18), (13, 19), (9, 19), (7, 18))
    L.oscuro(dil(ojo_m | espejo(ojo_m)) & cab & (YY >= 16))
    L.p(ojo_m | espejo(ojo_m), ojo, 1)
    L.p(rect(9, 17, 11, 18) | rect(20, 17, 22, 18), ojo, 2)
    L.px([(9, 17), (22, 17)], ojo[3])
    hoc = poli((12, 18), (19, 18), (21, 22), (20, 28), (11, 28), (10, 22))
    L.p(hoc, claro, 'b', cont=True)
    L.p(rect(13, 18, 18, 20), pelo, 1)                                            # el puente de la nariz, oscuro
    L.p(rect(14, 21, 17, 23), CONT_M, 0); L.px([(14, 21)], claro[3])              # la nariz
    L.p(rect(11, 26, 20, 26), CONT_M, 0)
    L.p(rect(12, 26, 13, 28) | rect(18, 26, 19, 28), 'marfil', 3, cont=True)      # los colmillos

@icono('LoboCristal')        # lobo de cristal: gris azulado, ojos turquesa encendidos y cristales verde agua en el lomo
def _(L):
    _lobo(L, ['1e2236', '3c4662', '5e6c8c', '8e9cba'], ['4a5674', '8a96b4', 'b8c4dc', 'eef4ff'], ['0c7a84', '22d8cc', '8cfff0', 'ffffff'], ['0e6a70', '1fb8b0', '5ce8d8', 'c8fff4'])

@icono('Alfa')               # el alfa: lobo negro con melena gris, ojos lila, colmillos largos y un cristal morado enorme
def _(L):
    mel = poli((2, 14), (5, 12), (26, 12), (29, 14), (29, 24), (26, 29), (5, 29), (2, 24))      # la melena gris, erizada
    L.p(mel, ['4a5068', '767e98', 'a4acc4', 'd8deec'], 'b', cont=True)
    L.p(mel & ero(mel) & ((XX + 2 * YY) % 5 == 0), ['4a5068', '767e98', 'a4acc4', 'd8deec'], 0)
    _lobo(L, ['0e0e1a', '22243a', '3c4058', '6a7090'], ['2a2c44', '555a78', '8a90ac', 'c8cee0'], ['6a2cc0', 'b06cff', 'e6c4ff', 'ffffff'], ['4a1a9a', '8a48e0', 'b888ff', 'ecd8ff'], grande=True)
    L.p(rect(11, 26, 13, 29) | rect(18, 26, 20, 29), 'marfil', 3, cont=True)      # colmillos más largos
    L.p(rect(10, 13, 12, 14) | rect(19, 13, 21, 14), ['4a5068', '767e98', 'a4acc4', 'd8deec'], 2)       # cejas canosas

@icono('Escarchado')         # guerrero escarchado: yelmo verde olivo de ala ancha, ojos azules encendidos y medio cuerpo tomado por el hielo
def _(L):
    oli = ['2e3a2c', '55683e', '7e9450', 'b4c478']
    hie = ['2f6ab8', '58a8e8', '9cd8f8', 'e8faff']
    ojo = ['1a6ae0', '4ab8ff', 'b4ecff', 'ffffff']
    for (x, y, h, g, inc) in ((25, 13, 11, 3, 1.5), (28, 17, 7, 2, 1.0), (21, 9, 7, 2.4, 1.5)):       # los cristales que le crecen de un lado
        cr = poli((x - g, y + 4), (x - 0.5 + inc, y - h), (x + 1 + inc, y - h + 1), (x + g, y + 4))
        L.p(cr, hie, 'b', cont=True)
        L.p(cr & ero(cr) & ((XX - YY) % 3 == 0), hie, 3)
    L.p(poli((2, 29), (4, 25), (27, 25), (29, 29)), oli, 'b')                     # los hombros: uno de armadura y uno de hielo
    L.p(poli((18, 29), (19, 25), (27, 25), (29, 29)), hie, 'b')
    L.p(rect(3, 27, 13, 27), 'arena', 1)
    L.p(rect(7, 13, 24, 26), oli, 'b', cont=True)                                 # las carrilleras del yelmo
    L.p(rect(8, 23, 9, 23) | rect(8, 19, 9, 19), 'arena', 1)
    L.p(rect(10, 14, 21, 20), 'negro', 0)                                         # la cara, a oscuras
    L.p(rect(11, 17, 13, 18) | rect(18, 17, 20, 18), ojo, 1)                      # los ojos encendidos
    L.p(rect(12, 17, 13, 18) | rect(18, 17, 19, 18), ojo, 2)
    L.px([(13, 18), (18, 18)], ojo[3])
    L.px([(11, 16), (20, 16)], ojo[0])                                            # el ceño
    barba = poli((10, 21), (21, 21), (21, 25), (19, 28), (17, 25), (15.5, 29), (14, 25), (12, 28), (10, 25))      # la barba de carámbanos
    L.p(barba, hie, 'b', cont=True)
    L.p(barba & ero(barba) & (XX % 3 == 1), hie, 3)
    media = poli((21, 13), (24, 13), (24, 26), (22, 26), (22, 20))                # la carrillera de ese lado, ya de hielo
    L.p(media, hie, 'b', cont=True)
    ala = poli((2, 13), (6, 9), (25, 9), (29, 13), (28, 14), (3, 14))            # el ala del yelmo
    copa = poli((8, 9), (11, 4), (14, 2), (17, 2), (20, 4), (23, 9))
    L.p(copa, oli, 'b', cont=True)
    L.p(copa & (YY % 3 == 0) & ero(copa), oli, 0)                                 # las hiladas de la copa
    L.p(rect(14, 2, 17, 3), 'arena', 2, cont=True)
    L.p(ala, oli, 'b', cont=True)
    L.p(rect(3, 13, 28, 13) & ala, 'arena', 1)                                    # el canto claro del ala
    L.p(rect(3, 13, 12, 13), 'arena', 2)

# --- mascotas: las crías de los jefes y la huella de su pestaña ---
def _ojote(L, x, y, w, h, mat, pup=True):
    """ojo grande de cría: cuadro de color con contorno, pupila oscura y brillo blanco arriba a la izquierda"""
    m = rect(x, y, x + w - 1, y + h - 1)
    L.oscuro(dil(m, True) & ~m)
    L.p(m, mat, 1)
    L.p(rect(x, y, x + w - 1, y), mat, 2)
    L.p(rect(x, y + h - 1, x + w - 1, y + h - 1), mat, 0)
    if pup:
        L.p(rect(x + 2, y + 1, x + w - 2, y + h - 2), CONT_M, 0)
    L.p(rect(x + 1, y + 1, x + 2, y + 2), ['ffffff'], 0)

@icono('CriaPiedra')         # Guardiancito: cubito de piedra con musgo, retoño, ojo ámbar en marco de oro y chapetas turquesa
def _(L):
    amb = ['c85a14', 'ffa028', 'ffe078', 'ffffff']
    L.p(rect(6, 26, 11, 29) | rect(20, 26, 25, 29), 'oro', 'b')                                   # los pies
    cubo = rect(4, 9, 27, 26) & ~rect(4, 9, 4, 9) & ~rect(27, 9, 27, 9) & ~rect(4, 26, 4, 26) & ~rect(27, 26, 27, 26)
    L.p(cubo, 'arenisca', 'b', cont=True)
    L.p(cubo & rect(5, 10, 26, 10), 'arenisca', 3)
    L.p(cubo & (rect(4, 23, 7, 26) | rect(24, 23, 27, 26)), 'oro', 'b', cont=True)                # esquinas de oro
    mus = poli((4, 9), (27, 9), (27, 12), (24, 11), (22, 14), (19, 11), (16, 13), (12, 11), (9, 14), (7, 11), (4, 13))
    L.p(mus, 'verde', 'b', cont=True)                                                             # el musgo
    L.p(rect(15, 5, 16, 9), 'verde', 1, cont=True)                                                # el retoño
    for h in (poli((15, 6), (10, 2), (8, 4), (12, 7)), poli((16, 6), (21, 2), (23, 4), (19, 7))):
        L.p(h, 'verde', 'b', cont=True)
    L.px([(10, 3), (11, 4), (20, 3), (21, 3)], 'verde', 3)
    L.p(rect(10, 14, 21, 24), 'oro', 'b', cont=True)                                              # el ojo
    L.p(rect(12, 16, 19, 22), amb, 1); L.p(rect(12, 16, 19, 17), amb, 2)
    L.p(rect(14, 18, 18, 22), CONT_M, 0)
    L.p(rect(13, 17, 14, 18), ['ffffff'], 0); L.px([(18, 22)], amb[1])
    L.p(rect(6, 19, 8, 20) | rect(23, 19, 25, 20), 'turq', 2)                                     # las chapetas
    L.px([(6, 16), (25, 15)], 'arenisca', 0)

@icono('CriaAlba')           # Albita: espadita viva ladeada, con un ojo rosa, moño, alitas de oro disparejas y hoja ancha de marfil
def _(L):
    f = giro(14.5, 11.5, -66)
    L.p(poli(*f((4, -4.6), (13, -4.6), (19, 0), (13, 4.6), (4, 4.6))), 'marfil', 'b')              # la hoja ancha
    L.p(poli(*f((5, -4.6), (13, -4.6), (18, -0.5), (5, -0.5))), 'marfil', 2)
    L.p(poli(*f((5, 0.8), (17, 0.8), (13, 4.6), (5, 4.6))), 'marfil', 1)
    for u in (7.5, 11):
        L.p(trazo(f((u, -1), (u + 1.4, 1)), 2), 'rosa', 2)
    for tip, g in ((( -4, -13), 4.6), ((1, -14), 5), ((5, -12), 4.4)):                             # ala grande (arriba a la izquierda)
        L.p(trazo(f((1, -4)) + f(tip), g, 2), 'oro', 'b', cont=True)
    for tip, g in (((-2, 10), 4), ((3, 10.5), 4)):                                                 # ala chica
        L.p(trazo(f((1, 4)) + f(tip), g, 2), 'oro', 'b', cont=True)
    mo = f((-6, -3), (-6, 3), (-8.5, 0))
    L.p(elip(mo[0][0], mo[0][1], 2.6) | elip(mo[1][0], mo[1][1], 2.6), 'rosa', 'b', cont=True)    # el moño
    L.p(rect(int(mo[2][0]) , int(mo[2][1]), int(mo[2][0]) + 2, int(mo[2][1]) + 2), 'oro', 'b', cont=True)
    L.p(elip(14.5, 11.5, 6.6), 'oro', 'o', cont=True)                                             # la guarda redonda
    ojo = elip(14.5, 11.5, 4.3)
    L.oscuro(dil(ojo) & ~ojo)
    L.p(ojo, 'rosa', 2); L.p(ojo & (YY > 12), 'rosa', 1)
    L.p(rect(14, 10, 16, 14), CONT_M, 0)
    L.p(rect(12, 9, 13, 10), ['ffffff'], 0)

@icono('CriaFaraon')         # Faraoncito: tocado ancho a rayas, carita redonda de oro con ojos verdes enormes, barbita y cuerpecito de vendas
def _(L):
    ver = ['0a6a1c', '22d83c', '8cff7a', 'ffffff']
    car = ['a85a14', 'e89a2a', 'ffc84a', 'fff0a0']
    L.p(rect(11, 22, 20, 29), 'venda', 'b')                                                       # el cuerpecito
    L.p(rect(12, 25, 19, 25) | rect(12, 27, 19, 27), 'venda', 0)
    L.p(rect(7, 25, 9, 27) | rect(22, 25, 24, 27), 'venda', 'b')                                  # las manitas
    toc = poli((9, 4), (22, 4), (27, 8), (29, 17), (28, 23), (21, 24), (10, 24), (3, 23), (2, 17), (4, 8))
    L.p(toc, 'oro', 'b', cont=True)
    L.p(toc & ero(toc) & (((XX <= 8) | (XX >= 23)) & (YY % 4 >= 2) | (YY <= 8) & (XX % 4 >= 2)), 'azulrey', 2)
    L.p(rect(14, 2, 17, 6), 'oro', 'b', cont=True); L.px([(15, 4), (16, 4)], 'rojo', 2)            # el broche
    cara = elip(15.5, 15.5, 7.6, 7.4)
    L.oscuro(dil(cara) & ~cara)
    L.p(cara, car, 'o')
    _ojote(L, 9, 12, 5, 6, ver); _ojote(L, 18, 12, 5, 6, ver)
    L.px([(14, 20), (15, 21), (16, 21), (17, 20)], car[0])
    L.p(rect(7, 18, 8, 19) | rect(23, 18, 24, 19), 'rojo', 3)
    L.p(rect(14, 23, 17, 26), 'oro', 'b', cont=True); L.p(rect(14, 24, 17, 24), 'azulrey', 2)     # la barbita

@icono('CriaAutomata')       # Tuerca: cajita de cobre con tapa gris, foquito en la antena, un ojo ámbar enorme y otro chico celeste
def _(L):
    amb = ['c85a14', 'ffa028', 'ffe078', 'ffffff']
    cob = ['5a3420', '9c6234', 'd0964c', 'f4d08a']
    L.p(rect(8, 27, 13, 29) | rect(18, 27, 23, 29), 'oro', 'b')                                   # los pies
    L.p(rect(10, 22, 21, 27), cob, 'b')                                                           # el cuerpo
    L.p(rect(13, 23, 18, 26), 'oro', 'b', cont=True); L.p(rect(15, 24, 16, 25), amb, 2)           # el engrane
    L.p(rect(2, 19, 7, 25), 'cobre', 'b', cont=True)                                              # el puño grandote
    L.p(rect(20, 4, 21, 8), 'hierro', 2)                                                          # la antena
    L.p(rect(19, 2, 22, 4), amb, 'b', cont=True)
    cab = rect(5, 9, 26, 22) & ~rect(5, 22, 5, 22) & ~rect(26, 22, 26, 22)
    L.p(cab, cob, 'b', cont=True)
    L.p(cab & (rect(21, 18, 26, 22) | rect(5, 10, 7, 13)), 'cobre', 1)                            # verdín
    L.p(rect(4, 7, 27, 10), 'piedra', 'b', cont=True)                                             # la tapa
    L.p(rect(6, 6, 11, 7), 'verde', 2, cont=True)
    L.p(rect(7, 11, 17, 21), 'oro', 'b', cont=True)                                               # el ojo grande
    L.p(rect(9, 13, 15, 19), amb, 1); L.p(rect(9, 13, 15, 14), amb, 2)
    L.p(rect(11, 15, 15, 19), CONT_M, 0); L.p(rect(10, 14, 11, 15), ['ffffff'], 0); L.px([(15, 19)], amb[1])
    L.p(rect(20, 13, 24, 17), 'negro', 0)                                                         # el ojo chico
    L.oscuro(dil(rect(20, 13, 24, 17)) & ~rect(20, 13, 24, 17))
    L.p(rect(21, 14, 23, 16), ['2a9ad0', '7fe3ff', 'e0fbff'], 1); L.px([(21, 14)], '#ffffff')
    L.px([(19, 20), (20, 20), (21, 20)], cob[0])

@icono('CriaGuerra')         # Guerrerito: casco morado redondeado con penacho rojo, visor de oro con ojos de ascua, espadita ancha y escudo rojo
def _(L):
    obs = ['2a2050', '4a3a86', '6c5ab4', '9a8ad8']
    asc = ['c83c14', 'ff7a1e', 'ffd250', 'ffffff']
    f = giro(8, 19, 114)                                                                          # la espadita, inclinada y ancha
    L.p(poli(*f((0, -2.8), (13, -2.8), (17, 0), (13, 2.8), (0, 2.8))), 'acero', 'b')
    L.p(trazo(f((6, 0), (13, 0)), 1.4), asc, 1)
    L.p(rect(8, 27, 13, 29) | rect(17, 27, 22, 29), 'oro', 'b')                                   # los pies
    L.p(rect(12, 2, 19, 7) & ~rect(12, 2, 12, 2) & ~rect(19, 2, 19, 2), 'rojo', 'b')              # el penacho
    L.px([(14, 3), (15, 3)], 'rojo', 3)
    cas = poli((9, 6), (22, 6), (26, 9), (27, 13), (27, 23), (24, 27), (7, 27), (4, 23), (4, 13), (5, 9))
    L.p(cas, obs, 'b', cont=True)
    L.p(cas & rect(6, 8, 20, 8), obs, 3)
    L.p(rect(6, 12, 25, 21), 'oro', 'b', cont=True)                                               # el visor
    L.p(rect(8, 14, 23, 19), 'negro', 0)
    for x in (9, 18):
        L.p(rect(x, 14, x + 4, 19) & ~rect(x, 14, x, 14) & ~rect(x + 4, 19, x + 4, 19), asc, 1)
        L.p(rect(x + 1, 15, x + 3, 17), asc, 2); L.p(rect(x + 1, 15, x + 2, 16), ['ffffff'], 0)
    esc = poli((21, 21), (29, 21), (29, 26), (25, 29), (21, 26))                                  # el escudo
    L.p(esc, 'rojo', 'b', cont=True)
    L.lin([(23, 23), (25, 25), (27, 23)], 'oro', 2)

@icono('CriaFenix')          # Polluelo de Ceniza: cabezota roja redonda con copete de llama, ojazos oscuros, piquito y pancita gris
def _(L):
    fue = ['a02814', 'e04a1c', 'ff7a2a', 'ffb050']
    cen = ['3a3440', '5a5460', '7c7684', 'a8a2ac']
    L.p(rect(10, 28, 13, 29) | rect(18, 28, 21, 29), 'oro', 'b')                                  # las patitas
    L.p(elip(15.5, 23.5, 7.2, 5.4), cen, 'o')                                                     # la pancita de ceniza
    L.p(rect(14, 24, 17, 26), 'oro', 2)
    for a in (poli((7, 19), (2, 17), (3, 21), (2, 24), (7, 25)),):                                # las alitas
        L.p(a, fue, 'b', cont=True); L.p(espejo(a), fue, 'b', cont=True)
    L.p(poli((12, 7), (13, 2), (16, 5), (19, 2), (21, 5), (19, 8)), ['e04a1c', 'ff9a1e', 'ffd84a', 'fff6b0'], 'b')   # el copete
    cab = elip(15.5, 13.5, 10.4, 8.6)
    L.p(cab, fue, 'o', cont=True)
    for x in (10.5, 20.5):
        L.p(elip(x, 13.5, 4, 3.8), fue, 3)
    for x in (9, 19):
        m = rect(x, 11, x + 3, 15)
        L.p(m, CONT_M, 0); L.p(rect(x, 11, x + 1, 12), ['ffffff'], 0)
    pico = poli((13, 15), (18, 15), (17, 19), (15.5, 20), (14, 19))
    L.p(pico, 'arena', 'b', cont=True)
    L.px([(6, 10), (7, 9)], fue[3])

@icono('CriaLeviatan')       # Leviatancito: cabezota marina ancha con aletas de picos, cuernitos de coral, ojos celestes y su colita
def _(L):
    mar = ['14506a', '1f8098', '3ab0c0', '8ae0e0']
    cel = ['1a90d0', '2bd9ff', 'b0f4ff', 'ffffff']
    col = suave([(22, 20), (27, 18), (28, 12), (26, 7)])                                           # la colita
    L.p(trazo(col, 4.5, 2), mar, 'b')
    L.p(poli((26, 8), (22, 3), (26, 5), (29, 2), (28, 8)), 'cobre', 'b', cont=True)               # aleta de la cola, en dos picos
    al = poli((6, 12), (2, 8), (3, 13), (2, 16), (3, 19), (2, 23), (6, 21))                        # la aleta de la izquierda
    L.p(al, 'cobre', 'b')
    for x in (9, 19):                                                                             # cuernitos de coral, en ramita
        L.p(trazo([(x, 9), (x, 5), (x - 2, 2)], 2) | trazo([(x, 6), (x + 2, 3)], 1.6), ['a02c44', 'e0566a', 'ff96a0'], 'b')
    cab = poli((7, 8), (20, 8), (24, 11), (25, 20), (22, 25), (6, 25), (4, 20), (4, 11))
    L.p(cab, mar, 'b', cont=True)
    L.p(cab & rect(7, 9, 19, 9), mar, 3)
    L.p(rect(12, 9, 16, 12), 'oro', 'b', cont=True); L.p(rect(14, 10, 14, 11), cel, 1)            # el escudito
    _ojote(L, 6, 13, 6, 6, cel); _ojote(L, 16, 13, 6, 6, cel)
    qui = poli((5, 21), (24, 21), (22, 26), (18, 28), (10, 28), (6, 26))                           # la quijada
    L.p(qui, ['4a6a8a', '7a9ab8', 'b4cce0', 'e8f4ff'], 'b', cont=True)
    L.p(rect(8, 21, 9, 23) | rect(19, 21, 20, 23), ['ffffff'], 0)
    L.px([(13, 20), (15, 20)], mar[0])
    L.chispa([(27, 23), (28, 26), (2, 4)], cel[2])

@icono('CriaDragon')         # Dragoncito de Jade: cabezota verde con cuernitos, ojos violeta, bigotes de oro, pancita lila y una alita
def _(L):
    vio = ['5a1ea8', 'b45cff', 'e0b4ff', 'ffffff']
    L.p(poli((20, 22), (27, 15), (29, 17), (29, 25), (26, 23), (24, 26), (21, 25)), 'morado', 'b')   # la alita
    L.lin([(21, 23), (27, 16)], 'oro', 2)
    L.p(rect(10, 27, 13, 29) | rect(17, 27, 20, 29), 'oro', 'b')                                  # las patitas
    L.p(rect(10, 20, 20, 27), 'jade', 'b')                                                        # el cuerpecito
    L.p(rect(12, 22, 18, 27), ['6a5a9a', '9a8acc', 'c8baf0'], 1); L.p(rect(12, 24, 18, 24) | rect(12, 26, 18, 26), ['6a5a9a'], 0)
    for c in (poli((7, 8), (6, 2), (8, 3), (11, 7)), poli((20, 7), (23, 3), (25, 2), (24, 8))):   # cuernitos, arriba de la cabeza
        L.p(c, 'marfil', 'b')
    cab = poli((8, 6), (23, 6), (26, 9), (27, 17), (24, 21), (7, 21), (4, 17), (5, 9))
    L.p(cab, 'jade', 'b', cont=True)
    L.p(cab & rect(8, 7, 20, 7), 'jade', 3)
    L.p(rect(14, 4, 17, 6), ['4ab890', '8fe8c0', 'd0fff0'], 'b', cont=True)                       # la melenita menta
    _ojote(L, 6, 10, 6, 6, vio); _ojote(L, 19, 10, 6, 6, vio)
    hoc = rect(12, 14, 19, 21)
    L.p(hoc, ['17907a', '2bc8a0', '7ae8c4', 'd0fff0'], 'b', cont=True)                             # el hociquito
    L.p(rect(13, 16, 14, 17) | rect(17, 16, 18, 17), 'jadeosc', 0)
    L.px([(14, 20), (15, 20), (16, 20), (17, 20)], '#0d5a55')
    L.p(trazo(suave([(11, 18), (7, 21), (5, 26)]), 1.8, 1), 'oro', 2, cont=True)                  # los bigotes
    L.p(trazo(suave([(20, 18), (23, 22), (22, 27)]), 1.8, 1), 'oro', 2, cont=True)

@icono('CriaDios')           # Diosecito Olvidado: cabecita de piedra con gorro de oro en escalones, ojos celestes y dos tablillas que flotan a los lados
def _(L):
    cel = ['2a9ad0', '7fe8ff', 'd8fbff', 'ffffff']
    L.p(rect(9, 22, 22, 29), 'piedra', 'b')                                                       # el cuerpecito
    L.p(rect(9, 22, 22, 23) | rect(9, 28, 22, 29), 'oro', 'b', cont=True)
    L.p(rect(12, 25, 13, 26) | rect(18, 25, 19, 26), 'negro', 0)
    L.p(rect(2, 7, 6, 13), 'oro', 'b'); L.p(rect(3, 9, 5, 11), 'negro', 1); L.px([(4, 10)], '#fff2b8')        # las tablillas
    L.p(rect(25, 12, 29, 18), 'oro', 'b'); L.p(rect(26, 14, 28, 16), 'negro', 1); L.px([(27, 15)], '#fff2b8')
    L.p(rect(2, 20, 5, 24), 'piedra', 'b'); L.p(rect(3, 21, 4, 22), cel, 1)                       # las manitas sueltas
    L.p(rect(26, 22, 29, 26), 'piedra', 'b'); L.p(rect(27, 23, 28, 24), cel, 1)
    cab = rect(8, 10, 23, 21) & ~rect(8, 21, 8, 21) & ~rect(23, 21, 23, 21)
    L.p(cab, 'piedra', 'b', cont=True)
    gor = rect(13, 2, 18, 3) | rect(10, 4, 21, 6) | rect(8, 7, 23, 9) | rect(7, 10, 24, 11)       # el gorro en escalones
    L.p(gor, 'oro', 'b', cont=True)
    L.p(rect(8, 8, 23, 8), 'bronce', 0)
    L.p(rect(14, 6, 17, 9), 'negro', 1, cont=True); L.p(rect(15, 7, 16, 8), ['fff2b8'], 0)
    L.p(rect(7, 5, 9, 7), 'verde', 2, cont=True)                                                  # la matita de musgo
    _ojote(L, 9, 13, 5, 5, cel); _ojote(L, 18, 13, 5, 5, cel)
    L.p(rect(15, 15, 16, 20), 'piedra', 2); L.p(rect(14, 19, 17, 20), 'piedra', 2)
    L.px([(11, 20), (20, 20)], 'rosa', 2)

@icono('Huella')             # huella de patita dorada: almohadilla grande y cuatro deditos
def _(L):
    oro4 = ['c8862a', 'ffc83c', 'fff0a0', 'ffffff']
    alm = elip(15.5, 23, 8.2, 5.6) | elip(10.8, 22, 4.2, 4.2) | elip(20.2, 22, 4.2, 4.2) | elip(15.5, 20, 4.8, 4)
    partes = [alm, elip(5.6, 13, 3.2, 4), elip(11.6, 7.5, 3.3, 4.4), elip(19.4, 7.5, 3.3, 4.4), elip(25.4, 13, 3.2, 4)]
    for m in partes:
        L.p(m, oro4, 'b')
        L.p(m & ero(m), oro4, 1)
    L.p(rect(11, 20, 13, 21) | rect(11, 5, 12, 6) | rect(19, 5, 20, 6) | rect(5, 11, 5, 12) | rect(24, 11, 25, 12), oro4, 3)
    L.p(alm & ~mueve(alm, -1, -1) & ero(alm), oro4, 0)

# --- dagas del escarabajo y reliquia de la marea ---
TQ = ['0b4a5c', '17a79a', '2ee2cd', 'c2fff4']        # esmalte turquesa, sombra azul petróleo
ORO5 = ['8f5a1c', 'e0a030', 'ffce54', 'fff4b0']
MAR = ['0b3f63', '12659a', '1c93c8', '35c0e6']
MARC = ['35c0e6', '7fe2f5', 'c9f6ff', 'ffffff']

def _escarabajo(L, cx, cy, r, ang=90, patas=True):
    """escarabajo de oro visto desde arriba; la cabeza apunta hacia ang"""
    f = giro(cx, cy, ang)
    if patas:
        for u, du in ((r * 0.5, r * 0.5), (0, 0), (-r * 0.5, -r * 0.5)):
            for s in (-1, 1):
                L.p(trazo(f((u, s * r * 0.5), (u + du, s * (r * 0.76 + 2.2))), 1.4), ORO5, 0)
    cab = f((r * 1.05, 0))[0]
    L.p(elip(cab[0], cab[1], max(1.4, r * 0.46)), ORO5, 1)
    cu = elip(cx, cy, r, r * 0.78, ang)
    L.p(cu, ORO5, 'o', cont=True)
    if r >= 3:
        L.p(trazo(f((-r, 0), (r * 0.3, 0)), 1) & cu, ORO5, 0)                    # donde se juntan las alas
        L.p(trazo(f((r * 0.3, -r), (r * 0.3, r)), 1) & cu, ORO5, 0)

def _daga(L, esp=False):
    """daga curva que sube hacia la izquierda: hoja turquesa con lomo de oro (esp = su espejo)"""
    e = espejo if esp else (lambda m: m)
    hoja = poli(*(suave([(14, 22), (8, 15), (4, 3)]) + suave([(4, 3), (11, 11), (18, 19)])))
    L.p(e(hoja), TQ, 1, cont=True)
    L.p(e(hoja & mueve(hoja, -2, 1)), TQ, 2)
    L.p(e(trazo(suave([(9, 14), (6, 8)]), 1)), TQ, 3)
    L.p(e(trazo(suave([(13, 21), (7.5, 14.5), (4, 3)]), 1.8, 1) & dil(hoja)), ORO5, 2)            # el lomo
    L.p(e(trazo([(17, 22), (21, 28)], 2.6)), 'cuero', 'b', cont=True)
    L.p(e(trazo([(12.5, 23.5), (19, 18.5)], 2.2)), ORO5, 'b', cont=True)
    L.p(e(rect(20, 27, 22, 29)), ORO5, 'b', cont=True)

@icono('Dagas')              # Dagas del Escarabajo: dos dagas curvas en V abierta, turquesa con lomo de oro, y el escarabajo en medio
def _(L):
    _daga(L, esp=True)
    _daga(L)
    _escarabajo(L, 15.5, 9.5, 3.9)
    L.px([(14, 8), (14, 9)], ORO5[3])

@icono('Dagas2')             # Danza de filos: tres cortes en media luna, cada uno más grande, alrededor de la daga
def _(L):
    for r, a0, a1, g in ((6.5, 110, 215, 3.8), (9.8, -30, 80, 4.6), (12.6, 190, 330, 5.4)):
        pts = arco(15.5, 15.5, r, r, a0, a1)
        h = len(pts) // 2
        m = trazo(pts[:h + 1], 1, g) | trazo(pts[h:], g, 1)
        L.p(m, TQ, 1)
        L.p(m & ~elip(15.5, 15.5, r - 0.3), TQ, 2)
        L.p(m & ~elip(15.5, 15.5, r + g / 2 - 1.6), ORO5, 2)
    f = giro(11.5, 20.5, 50)
    L.p(poli(*f((3, -2.2), (9.5, -2.2), (13, 0), (9.5, 2.2), (3, 2.2))), TQ, 2, cont=True)
    L.p(trazo(f((3, -1.8), (9.5, -1.8)), 1), ORO5, 2)
    L.p(trazo(f((4, 0.6), (10, 0.6)), 1), TQ, 3)
    L.p(trazo(f((0, 0), (2, 0)), 2), 'cuero', 'b', cont=True); L.p(trazo(f((2.8, -2.4), (2.8, 2.4)), 1.6), ORO5, 2, cont=True)

@icono('Dagas3')             # Vuelo del escarabajo: un escarabajo de oro lanzado en diagonal con una estela turquesa y otra de oro
def _(L):
    L.p(trazo(suave([(2, 20), (8, 19), (15, 14)]), 1, 5), TQ, 1)
    L.p(trazo(suave([(5, 20), (10, 18), (15, 14)]), 1, 2.4), TQ, 2)
    L.p(trazo(suave([(5, 29), (11, 25), (17, 18)]), 1, 4.4), ORO5, 1)
    L.p(trazo(suave([(9, 27), (13, 23), (17, 18)]), 1, 2), ORO5, 3)
    _escarabajo(L, 20, 11.5, 6, ang=40)
    L.px([(19, 8), (20, 8), (18, 9)], ORO5[3])
    L.chispa([(3, 25), (2, 16), (9, 29)], TQ[3])

@icono('Dagas4')             # Mil escarabajos: uno grande con las alas abiertas hacia arriba y cuatro chicos alrededor
def _(L):
    ala = poli((13, 12), (9, 4), (3, 2), (2, 8), (4, 13), (10, 16))
    for m in (ala, espejo(ala)):
        L.p(m, TQ, 'b', cont=True)
    L.p(trazo([(12, 12), (4, 4)], 1) | trazo([(11, 14), (3, 9)], 1), TQ, 3)
    L.p(espejo(trazo([(12, 12), (4, 4)], 1) | trazo([(11, 14), (3, 9)], 1)), TQ, 0)
    _escarabajo(L, 15.5, 13, 5.6)
    L.px([(13, 10), (13, 11)], ORO5[3])
    for x, y, a in ((5, 22, 130), (11, 27, 100), (21, 27, 70), (27, 21, 50)):
        _escarabajo(L, x, y, 2.4, ang=a, patas=False)

@icono('Marea')              # Reliquia de la Marea: caracol de mar de nácar con una gota azul viva en la boca y espuma abajo
def _(L):
    nac = ['8a78b0', 'd4c4e4', 'f6eef8', 'ffffff']
    L.p(poli((3, 3), (8, 4), (6, 8)), nac, 'b')                                                   # la punta
    for cx, cy, rx, ry in ((8, 8.5, 4, 3.4), (11.5, 13, 6, 5)):                                   # las vueltas de la espira
        L.p(elip(cx, cy, rx, ry, 35), nac, 'o', cont=True)
    cu = elip(17, 19, 10, 7.6, 20)
    L.p(cu, nac, 'o', cont=True)
    L.p(trazo(arco(17, 19, 8.4, 6, 100, 200), 1) & cu, ['ff707c'], 0)                             # una veta coral
    L.px([(9, 10), (10, 11), (6, 6)], '#ff707c')
    boca = elip(20.5, 20, 5.4, 5, 20)
    L.oscuro(dil(boca) & ~boca)
    L.p(boca, MAR, 0); L.p(boca & ~mueve(boca, -1, -1), nac, 2)
    gota = elip(20.5, 21, 2.6, 2.6) | poli((20.5, 16), (22.5, 20), (18.5, 20))
    L.p(gota, MARC, 0); L.p(gota & ero(gota), MARC, 1); L.px([(19, 20), (20, 19)], '#ffffff')
    for x, r in ((4, 2.4), (8, 2), (12, 2.6), (17, 2), (22, 2.6), (27, 2.2)):                      # la espuma
        L.p(elip(x, 28, r, r), MARC, 3)
    L.p(rect(2, 28, 29, 29), MARC, 2)
    L.chispa([(27, 22), (3, 22)], MARC[2])

@icono('Marea2')             # Remolino: embudo de agua visto de lado y desde arriba, con un solo brazo gordo que da la vuelta, y espuma
def _(L):
    emb = poli((3, 12), (28, 12), (22, 22), (17, 29), (14, 29), (9, 22))
    L.p(emb, MAR, 'b')
    for y in (17, 21, 25):
        L.p(emb & ero(emb) & (trazo([(3, y - 1), (28, y + 1)], 1)), MAR, 3)
    boca = elip(15.5, 11.5, 13.4, 7.2)
    L.p(boca, MAR, 2, cont=True)
    esp = [(15.5 + (1.5 + 10.5 * t) * math.cos(-t * 8.2 + 2.6), 11.5 + (0.8 + 5.4 * t) * math.sin(-t * 8.2 + 2.6)) for t in [i / 60 for i in range(61)]]
    L.p(trazo(esp, 1, 4.4) & boca, MARC, 1)                                                       # el brazo
    L.p(trazo(esp, 0.6, 1.8, ini=0.35) & boca, MARC, 3)
    L.p(rect(13, 11, 18, 12), MAR, 0)
    for x, y in ((3, 9), (7, 5), (13, 3), (20, 3), (25, 6), (28, 10)):                             # la espuma
        L.p(rect(x, y, x + 1, y + 1), MARC, 3)
    L.chispa([(5, 20), (26, 19), (10, 27)], MARC[2])

@icono('Marea3')             # Cabalgar la ola: una ola redonda que avanza a la derecha con la cresta enroscada y rayas de velocidad
def _(L):
    ola = poli((5, 29), (6, 22), (10, 14), (15, 8), (21, 5), (26, 7), (29, 12), (28, 17), (25, 19), (25, 14), (22, 11), (18, 13), (17, 19), (20, 25), (27, 29))
    L.p(ola, MAR, 2)
    L.p(ola & ~mueve(ola, 3, 0) & (YY > 9), MAR, 1)
    L.p(poli((18, 13), (22, 11), (25, 14), (25, 19), (22, 21), (19, 20), (17, 19)), MAR, 0)       # el hueco bajo la cresta
    L.p(trazo(suave([(11, 15), (15, 10), (21, 7), (26, 9), (28, 14), (26, 18)]), 2.6, 3.4), MARC, 3)   # la cresta de espuma
    L.p(trazo(suave([(9, 22), (12, 16), (16, 12)]), 1.6), MARC, 1)
    L.p(trazo(suave([(12, 26), (14, 20)]), 1.4), MARC, 0)
    L.p(rect(25, 19, 26, 20) | rect(23, 22, 24, 23), MARC, 3)
    L.p(rect(2, 28, 29, 29), MARC, 2)
    for y, x1 in ((9, 9), (13, 6), (18, 4)):                                                       # la velocidad
        L.p(rect(2, y, x1, y), MARC, 2)

@icono('Marea4')             # Maremoto: la ola gigante de frente, con la cola de una ballena asomando arriba
def _(L):
    cola = poli((14, 16), (14, 9), (7, 7), (3, 3), (10, 3), (15.5, 6), (21, 3), (28, 3), (24, 7), (17, 9), (17, 16))
    L.p(cola, MAR, 'b')
    L.p(cola & rect(0, 3, 31, 4), MAR, 2)
    ola = poli((2, 29), (2, 18), (5, 14), (10, 16), (15.5, 13), (21, 16), (26, 14), (29, 18), (29, 29))
    L.p(ola, MAR, 2, cont=True)
    L.p(ola & (YY >= 24), MAR, 1)
    cre = trazo([(2, 18), (5, 14), (10, 16), (15.5, 13), (21, 16), (26, 14), (29, 18)], 3)
    L.p(cre, MARC, 3)
    L.p(mueve(cre, 0, 2) & ola & ~cre, MARC, 1)
    for x in (6, 12, 19, 25):
        L.p(trazo([(x, 20), (x - 1, 26)], 1.4), MARC, 0)
    L.chispa([(5, 9), (26, 10), (11, 11), (20, 11)], MARC[2])

GRAN = ['24387a', '3c60b0', '6a98ec', 'a6caff']
NIEV = ['a6caff', 'e0efff', 'ffffff', 'ffffff']
AMB = ['b4641a', 'f2a028', 'ffd255', 'fff0a6']
HOJA = ['1c6a2c', '38a844', '60d654', 'b4f08c']
FUCS = ['8a1c5c', 'd83c8c', 'ff5caa', 'ffb0d8']

def _puno(L, x0, y0, alto, largo, brazo=0, abajo=False, eco=None):
    """Puño de granito que pega hacia la derecha (o hacia abajo): cuatro dedos doblados, uno por renglón, con nieve en los nudillos; el pulgar
    cruzado encima, la pulsera de ámbar y, si `brazo`, lo que se ve del brazo. `alto`: el grueso de cada dedo; `largo`: el de los dedos. `eco`: todo en esa rampa, como
    el puño de hace un momento."""
    GR, NI, AM = (eco, eco, eco) if eco else (GRAN, NIEV, AMB)
    def r(u0, v0, u1, v1):
        return rect(x0 + v0, y0 + u0, x0 + v1, y0 + u1) if abajo else rect(x0 + u0, y0 + v0, x0 + u1, y0 + v1)
    paso = alto + 1
    todo = 4 * paso - 2                                                                           # el último renglón de los cuatro dedos
    banda = 2 if alto < 3 else 3
    if brazo:
        L.p(r(0, paso // 2 + 1, brazo - 1, todo - paso // 2 - 1), GR, 'b', cont=True)
    b = brazo
    L.p(r(b + banda, 0, b + banda + largo - 2, todo), GR, 1, cont=True)                         # la mano
    for i in range(4):
        v = i * paso
        saca = 1 if i in (1, 2) else 0                                                            # los de en medio salen un poco más
        d = r(b + banda + 2, v, b + banda + largo - 1 + saca, v + alto - 1)
        L.p(d, GR, 'b', cont=True)
        L.p(r(b + banda + largo - 3 + saca, v, b + banda + largo - 1 + saca, v + alto - 1), NI, 2)
        L.p(r(b + banda + largo - 3 + saca, v + alto - 1, b + banda + largo - 1 + saca, v + alto - 1), NI, 0)
    p = r(b + banda, paso - 1, b + banda + max(3, largo // 2), todo - paso - 1)                   # el pulgar
    L.p(p, GR, 2, cont=True)
    L.p(r(b + banda, paso - 1, b + banda + max(3, largo // 2), paso - 1), GR, 3)
    L.p(r(b, 1, b + banda - 1, todo - 1), AM, 1, cont=True)                                      # la pulsera
    L.p(r(b, 1, b, todo - 1), AM, 3); L.p(r(b + 1, 1, b + 1, todo - 1), AM, 2)

@icono('Punos')              # Puños del Coloso: un puño de granito que pega de frente, con nieve en los nudillos, pulsera de ámbar y las chispas del golpe
def _(L):
    _puno(L, 1, 6, 4, 13, brazo=6)
    for y, s in ((6, -1), (24, 1)):                                                               # lo que salta del golpe
        L.px([(26, y), (27, y + s), (28, y + 2 * s), (27, y), (28, y + s)], AMB[2]); L.px([(29, y + 3 * s)], AMB[3])
    L.p(rect(28, 15, 30, 15), AMB, 2)
    L.chispa([(22, 2), (22, 28), (30, 9), (30, 21)], NIEV[1])

@icono('Punos2')             # Ráfaga de montaña: el puño que sale tantas veces que se ven, atrás, los de hace un momento
def _(L):
    _puno(L, 1, 16, 3, 10, eco=['24387a', '2c458e', '3450a0', '3c5cb0'])
    _puno(L, 8, 9, 3, 10, eco=['4a70c4', '6a98ec', '8ab4f8', 'a6caff'])
    _puno(L, 15, 2, 3, 11)
    for y in (4, 7):                                                                              # la estela
        L.p(rect(4, y, 10, y), NIEV, 2)
    L.chispa([(26, 22), (29, 26), (22, 28), (2, 11)], NIEV[1])

@icono('Punos3')             # Avalancha: el puño que cae de nudillos, con rayas de caída, sobre la ola de nieve que se abre a los lados
def _(L):
    for x, y0 in ((8, 3), (23, 3), (25, 7), (6, 7)):
        L.p(rect(x, y0, x, y0 + 5), NIEV, 0)
    ola = poli((2, 30), (2, 25), (5, 20), (8, 21), (11, 26), (20, 26), (23, 21), (26, 20), (29, 25), (29, 30))
    L.p(ola, NIEV, 1, cont=True)
    L.p(ola & ~mueve(ola, 0, 2), NIEV, 2)
    L.p(ola & (YY >= 29), NIEV, 0)
    _puno(L, 9, 1, 3, 13, brazo=6, abajo=True)
    for x, y in ((3, 18), (28, 18), (2, 14), (29, 14)):
        L.p(rect(x - 1, y - 1, x, y), NIEV, 2, cont=True)

@icono('Punos4')             # Furia del gigante: la cara del coloso, de granito, con nieve en la frente, ojos y corazón de ámbar
def _(L):
    L.p(rect(2, 23, 29, 29), GRAN, 'b', cont=True)                                                # los hombros
    L.p(rect(2, 23, 8, 24) | rect(23, 23, 29, 24), NIEV, 2)
    L.p(rect(14, 26, 17, 29), AMB, 2); L.p(rect(15, 27, 16, 28), AMB, 3)                          # el corazón
    cab = rect(7, 3, 24, 22)
    L.p(cab, GRAN, 'b', cont=True)
    L.p(rect(7, 3, 24, 5), NIEV, 2); L.p(rect(7, 6, 24, 6) & ((XX % 4) < 2), NIEV, 1)             # nieve en la frente
    L.p(rect(8, 10, 23, 11), GRAN, 0)                                                             # el ceño
    for x in (10, 18):
        L.p(rect(x, 12, x + 3, 15), AMB, 2, cont=True); L.p(rect(x + 1, 12, x + 2, 13), AMB, 3)   # los ojos
    L.p(rect(15, 14, 16, 17), GRAN, 2)
    L.p(rect(11, 19, 20, 19), GRAN, 0)                                                            # la boca, una junta
    L.p(rect(13, 20, 13, 22) | rect(18, 20, 18, 22), GRAN, 0)
    L.px([(8, 16), (9, 17), (9, 18)], AMB[2])                                                     # una grieta encendida

def _petalos(L, cx, cy, r, w, n=5, rot=-90, mat=None, punta=False):
    mat = mat or FUCS
    for i in range(n):
        a = math.radians(rot + i * 360 / n)
        m = elip(cx + math.cos(a) * r, cy + math.sin(a) * r, w * 1.25, w, -math.degrees(a))
        L.p(m, mat, 'o', cont=True)
        L.p(trazo([(cx + math.cos(a) * r * 0.5, cy + math.sin(a) * r * 0.5), (cx + math.cos(a) * r * 1.3, cy + math.sin(a) * r * 1.3)], 1) & m, mat, 0)

@icono('Jungla')             # Reliquia de la Selva: la flor fucsia de cinco pétalos redondos, con su centro de oro y una hoja
def _(L):
    L.p(trazo(suave([(15, 18), (13, 24), (15, 29)]), 2), HOJA, 1, cont=True)                      # el tallo
    hoja = poli(*suave([(15, 26), (21, 20), (29, 21)]), *suave([(29, 21), (24, 28), (15, 26)]))
    L.p(hoja, HOJA, 'b', cont=True); L.p(trazo([(16, 26), (27, 22)], 1) & hoja, HOJA, 0)
    _petalos(L, 15.5, 12, 6.2, 4.2)
    L.p(elip(15.5, 12, 3.2), ORO5, 'o', cont=True)
    L.px([(14, 11), (15, 10)], ORO5[3])

@icono('Jungla2')            # Raíces hambrientas: raíces que brotan del piso y se cierran en jaula, con espinas y un brote adentro
def _(L):
    raiz = ['3c2a18', '6a4a26', '9a7038', 'c8a060']
    L.p(elip(15.5, 21, 3, 3.4), FUCS, 'o', cont=True)                                             # el brote, atrapado
    L.p(rect(15, 24, 16, 27), HOJA, 1)
    for pts, g in (([(4, 29), (3, 18), (8, 8), (15, 4)], 3.4), ([(27, 29), (28, 18), (23, 8), (16, 4)], 3.4),
                   ([(10, 29), (9, 19), (12, 11), (15.5, 7)], 2.6), ([(21, 29), (22, 19), (19, 11), (15.5, 7)], 2.6)):
        L.p(trazo(suave(pts), g, 1.2), raiz, 'b', cont=True)
    L.p(trazo(suave([(15.5, 29), (15.5, 16), (15.5, 9)]), 2.2, 1.2), raiz, 2, cont=True)
    for x, y, dx in ((3, 20, -1), (5, 13, -1), (28, 20, 1), (26, 13, 1)):                         # las espinas
        L.p(poli((x, y - 1), (x + dx * 3, y - 2), (x, y + 1)), raiz, 3, cont=True)
    L.p(rect(2, 28, 29, 29), HOJA, 1); L.p(rect(2, 28, 29, 28) & ((XX % 3) == 0), HOJA, 3)
    for x, y in ((14, 3), (18, 2)):
        L.p(rect(x, y, x + 1, y + 1), HOJA, 2, cont=True)                                         # hojitas en la punta

@icono('Jungla3')            # Flor de vida: la flor abierta vista de arriba, con el centro de oro que alumbra y motas de luz que suben
def _(L):
    _petalos(L, 15.5, 18, 8.4, 4.4, n=7, rot=-90, mat=['d83c8c', 'ff8cc4', 'ffc4e0', 'fff0f8'])
    L.p(elip(15.5, 18, 6.4), ORO5, 2, cont=True)                                                   # el resplandor de oro
    L.p(elip(15.5, 18, 6.4) & (((XX + YY) % 2) == 0), ORO5, 3)
    L.p(elip(15.5, 18, 3.6), ['ffce54', 'fff4b0', 'ffffff', 'ffffff'], 'o')
    for x, y, g in ((6, 6, 1), (15, 3, 1), (25, 7, 1), (10, 9, 0), (21, 4, 0), (28, 13, 0), (3, 12, 0)):   # la luz que sube
        L.p(rect(x, y, x + g, y + g), ORO5, 3 if g else 2, cont=bool(g))
    L.px([(15, 8), (16, 9)], ORO5[2])

@icono('Jungla4')            # Flor devoradora: la flor gigante con la boca abierta y colmillos, sobre su tallo con hojas
def _(L):
    L.p(trazo(suave([(15.5, 20), (14, 25), (15.5, 29)]), 3), HOJA, 1, cont=True)
    for s in (-1, 1):
        h = poli((15.5, 27), (15.5 + s * 6, 22), (15.5 + s * 13, 24), (15.5 + s * 7, 29))
        L.p(h, HOJA, 'b', cont=True)
    arr = poli((3, 13), (5, 6), (10, 2), (15.5, 4), (21, 2), (26, 6), (28, 13), (22, 12), (15.5, 13), (9, 12))   # la quijada de arriba
    aba = poli((3, 15), (9, 17), (15.5, 16), (22, 17), (28, 15), (25, 21), (19, 24), (12, 24), (6, 21))          # la de abajo
    boca = poli((4, 12), (27, 12), (27, 17), (4, 17))
    L.p(boca, ['3a0c28', '5c1440', '5c1440', '5c1440'], 1, cont=True)
    L.p(arr, FUCS, 'o', cont=True); L.p(aba, FUCS, 'b', cont=True)
    for x, y in ((8, 5), (13, 7), (20, 6), (24, 9), (10, 21), (20, 21)):                           # las pintas
        L.p(rect(x, y, x + 1, y + 1), FUCS, 3)
    for x in (6, 11, 17, 23):                                                                     # los colmillos
        L.p(poli((x, 12), (x + 3, 12), (x + 1.5, 16)), 'marfil', 2, cont=True)
    for x in (9, 14, 20):
        L.p(poli((x, 17.5), (x + 3, 17.5), (x + 1.5, 14)), 'marfil', 2, cont=True)
    L.px([(10, 8), (22, 8)], '#fff27a')

# --- fin ---
# ================================================================== láminas
HIER = ['232840', '4c5474', '8a93b4', 'd6dcee']        # hierro del Carcelero, con la orilla de acero claro
CARM = ['8a1034', 'e02c50', 'ff4e68', 'ffc4cc']        # su luz
BRON = ['5a3420', 'a8683a', 'e2a452', 'fff0b4']        # bronce de reloj
DURA = ['a8583c', 'f0946c', 'ffb08c', 'ffe2c8']        # arena de durazno
VIOL = ['34328c', '5c58cc', '8e8aff', 'd8d6ff']        # violeta del Tiempo

def _eslabon(L, x, y, ang, largo=7.0, ancho=4.6, de_canto=False, mat=None):
    """un eslabón: de frente es un aro alargado; de canto, una barra"""
    mat = mat or HIER
    if de_canto:
        a = math.radians(ang)
        dx, dy = math.cos(a) * largo / 2, -math.sin(a) * largo / 2
        L.p(trazo([(x - dx, y - dy), (x + dx, y + dy)], 2.0), mat, 'b', cont=True)
    else:
        L.p(elip(x, y, largo / 2 + 0.6, ancho / 2 + 0.4, ang) & ~elip(x, y, largo / 2 - 1.4, ancho / 2 - 1.5, ang), mat, 'b', cont=True)

def _ojo(L, cx, y, k=1, brillo=2):
    """el ojo de la llave: redondo arriba y abierto abajo, simétrico. cx: columna izquierda de las dos del centro"""
    m = rect(cx - k, y, cx + 1 + k, y + 1 + 2 * k) & ~(rect(cx - k, y, cx - k, y) | rect(cx + 1 + k, y, cx + 1 + k, y)) if k > 1 else rect(cx - 1, y, cx + 2, y + 2)
    m |= rect(cx, y + 2 + k, cx + 1, y + 3 + 2 * k)
    m |= rect(cx - 1, y + 3 + 2 * k, cx + 2, y + 3 + 2 * k)
    L.oscuro(dil(m) & ~m)
    L.p(m, CARM, brillo); L.px([(cx, y + 1), (cx + 1, y + 1)], CARM[3])

def _candado(L, x, y, w, h, k=2):
    """el candado del Carcelero, cerrado (w par): cuerpo de hierro con el canto de arriba claro y el ojo de la llave encendido"""
    cx = x + w // 2 - 1
    r = w // 3
    m = rect(cx - r, y - r - 1, cx + 1 + r, y + 1) & ~rect(cx - r + 2, y - r + 1, cx - 1 + r, y + 1)
    m &= ~(rect(cx - r, y - r - 1, cx - r, y - r - 1) | rect(cx + 1 + r, y - r - 1, cx + 1 + r, y - r - 1))
    L.p(m, HIER, 'b', cont=True); L.p(m & ~mueve(m, 1, 0) & ~mueve(m, 0, 1), HIER, 3)
    L.p(rect(x, y, x + w - 1, y + h - 1), HIER, 'b', cont=True)
    L.p(rect(x, y, x + w - 1, y), HIER, 3); L.p(rect(x, y + h - 2, x + w - 1, y + h - 1), HIER, 0)
    _ojo(L, cx, y + (3 if k > 1 else 2), k)

@icono('Cadenas')            # Cadenas del Carcelero: el candado de hierro con el ojo de la llave encendido, colgando de su cadena
def _(L):
    _eslabon(L, 6.5, 7, -50, 9.5, 7.0)
    _eslabon(L, 11.5, 10.5, -20, 8.0, 4.6, de_canto=True)
    _candado(L, 10, 15, 18, 15)
    L.px([(12, 17), (25, 17), (12, 26), (25, 26)], HIER[3])                                       # remaches
    L.chispa([(6, 20), (4, 16), (7, 25), (28, 8)], CARM[2])

@icono('Cadenas2')           # Ven para acá: la cadena tirante y en la punta el gancho del candado abierto; las rayas jalan hacia ti
def _(L):
    _eslabon(L, 6, 25, 40, 9.5, 6.6)
    _eslabon(L, 10.5, 21, 40, 8, 4, de_canto=True)
    gan = trazo(suave([(18, 14), (17.5, 7), (22, 3.6), (27, 6), (27.5, 12)]), 3.6, 3.0)            # el arco, abierto
    L.p(gan, HIER, 'b', cont=True)
    L.p(poli((25, 11), (30, 11), (26, 17)), HIER, 3, cont=True)                                    # y su punta
    cu = rect(12, 13, 21, 21)
    L.p(cu, HIER, 'b', cont=True); L.p(rect(12, 13, 21, 13), HIER, 3)
    L.p(rect(15, 16, 18, 18), CARM, 2, cont=True); L.px([(15, 16), (16, 16)], CARM[3])
    for x0, x1, y in ((22, 29, 20), (18, 28, 24), (14, 24, 28)):                                   # el jalón
        L.p(rect(x0, y, x1, y), CARM, 1); L.p(rect(x0, y, x0 + 3, y), CARM, 3)

@icono('Cadenas3')           # Torbellino de hierro: la cadena entera girando en rueda, con el candado en la punta y su estela roja
def _(L):
    for a0, a1, r in ((95, 215, 5.2), (275, 395, 5.2)):                                            # el viento, adentro
        L.p(trazo(arco(15.5, 15.5, r, r, a0, a1), 2.4, 0.8), CARM, 1)
        L.p(trazo(arco(15.5, 15.5, r, r, a0, a0 + 60), 1), CARM, 3)
    n = 9
    for i in range(1, n):                                                                          # los eslabones, uno parado y otro acostado
        a = 330 + i * 360 / n
        x, y = 15.5 + 11 * math.cos(math.radians(a)), 15.5 - 11 * math.sin(math.radians(a))
        _eslabon(L, x, y, a + 90, 8.4, 5.4, de_canto=i % 2 == 0)
    _candado(L, 19, 19, 10, 10, k=1)

@icono('Cadenas4')           # Bajo llave: la jaula de hierro colgada de su aro, con la luz roja entre los barrotes y el candado cerrado al frente
def _(L):
    L.p(aro(15.5, 4, 3.4, 3, 1.6), HIER, 2, cont=True)
    dentro = rect(5, 9, 26, 26)
    L.p(dentro, CARM, 0); L.p(elip(15.5, 18, 9, 7.5) & dentro, CARM, 1); L.p(elip(15.5, 18, 5.5, 5) & dentro, CARM, 2)
    for x in (4, 8, 12, 18, 22, 26):
        L.p(rect(x, 9, x + 1, 27), HIER, 1); L.p(rect(x, 9, x, 27), HIER, 3)
    tapa = poli((4, 10), (6, 8), (12, 6), (19, 6), (25, 8), (27, 10))
    L.p(tapa, HIER, 'b', cont=True)
    L.p(rect(3, 26, 28, 29), HIER, 'b', cont=True); L.p(rect(3, 26, 28, 26), HIER, 3)
    _candado(L, 10, 17, 12, 11, k=1)

def _caratula(L, cx, cy, r, h, m, cara=None, marca=True):
    """carátula de reloj: aro de bronce, cara de arena clara y dos manecillas violetas (h, m: ángulo en grados; 90 = arriba)"""
    L.p(elip(cx, cy, r), BRON, 'o', cont=True)
    L.oscuro(aro(cx, cy, r - 2.2, r - 2.2, 1.0))
    L.p(elip(cx, cy, r - 3.0), cara or DURA, 3)
    L.p(elip(cx, cy, r - 3.0) & ~mueve(elip(cx, cy, r - 3.0), -1, -1), cara or DURA, 2)
    if marca:
        for i in range(12):
            a = math.radians(i * 30)
            q = r - 4.4
            L.px([(cx + math.cos(a) * q, cy - math.sin(a) * q)], BRON[1])
    for a, largo, g in ((h, r * 0.42, 2.2), (m, r * 0.64, 1.6)):
        a = math.radians(a)
        L.p(trazo([(cx, cy), (cx + math.cos(a) * largo, cy - math.sin(a) * largo)], g, 1.0), VIOL, 0)
    L.p(elip(cx, cy, 1.4), BRON, 2)

@icono('Tiempo')             # Reliquia del Tiempo: reloj de bronce con cara de arena y manecillas violetas, medio enterrado en su arena
def _(L):
    L.p(rect(13, 2, 18, 5), BRON, 'b', cont=True)                                                  # la corona
    _caratula(L, 15.5, 15.5, 11.6, 35, 118)
    duna = poli((2, 29), (2, 27), (6, 25), (10, 26), (15, 24.5), (21, 26.5), (26, 24), (29, 26), (29, 29))
    L.p(duna, DURA, 1, cont=True); L.p(duna & ~mueve(duna, 0, 1), DURA, 3); L.p(duna & (YY >= 29), DURA, 0)
    L.px([(12, 7), (11, 8)], '#ffffff')
    L.chispa([(3, 6), (28, 5), (2, 18)], VIOL[2])

@icono('Tiempo2')            # Arenas lentas: el reloj de arena que se voltea sobre un remolino de arena que corre alrededor
def _(L):
    L.p(elip(15.5, 24, 13.4, 5), DURA, 0, cont=True)                                               # el remolino, en el piso
    L.p(elip(15.5, 23.4, 12.6, 4.2), DURA, 1); L.p(aro(15.5, 23.4, 12.6, 4.2, 1.6), DURA, 2)
    L.p(trazo(arco(15.5, 23.6, 9.4, 2.8, 170, 330), 1), DURA, 3); L.p(trazo(arco(15.5, 23.4, 12, 3.8, 20, 110), 1), DURA, 3)
    f = giro(15.5, 13, 66)
    vid = poli(*f((-7.6, -5), (-7.6, 5), (-1.2, 1), (1.2, 1), (7.6, 5), (7.6, -5), (1.2, -1), (-1.2, -1)))
    L.p(vid, ['8e8aff', 'c4c2ff', 'e6e5ff', 'ffffff'], 2, cont=True)
    L.p(poli(*f((2.4, -1.6), (2.4, 1.6), (7, 4.6), (7, -4.6))) & vid, DURA, 1)
    L.p(poli(*f((-7.6, -5), (-7.6, 5), (-5, 3.2), (-5, -3.2))) & vid, DURA, 1)
    L.p(trazo(f((-5, 0), (3, 0)), 1), DURA, 0)
    for u in (-9, 9):
        L.p(poli(*f((u - 1.4, -6.4), (u + 1.4, -6.4), (u + 1.4, 6.4), (u - 1.4, 6.4))), BRON, 'b', cont=True)
    for x, y in ((4, 17), (3, 13), (27, 15), (28, 19), (25, 10)):                                   # granos que suben con la vuelta
        L.p(rect(x, y, x + 1, y + 1), DURA, 2, cont=True)
    L.chispa([(6, 6), (28, 5)], VIOL[2])

@icono('Tiempo3')            # Segundo robado: el cronómetro sale disparado y deja atrás dos copias suyas, cada vez más claras
def _(L):
    for x, r, t in ((6.5, 5.0, 1), (11.5, 6.6, 2)):
        L.p(elip(x, 17, r), VIOL, t, cont=True); L.p(elip(x, 17, r - 2), VIOL, t - 1)
    L.p(rect(18, 5, 22, 8), BRON, 'b', cont=True)
    L.p(rect(25, 8, 27, 10), BRON, 1, cont=True)
    _caratula(L, 19.6, 17.4, 9.4, 0, 60, marca=False)
    for y, x0, x1 in ((6, 3, 10), (28, 4, 12), (26, 2, 6)):
        L.p(rect(x0, y, x1, y), DURA, 2)

@icono('Tiempo4')            # Hora detenida: la tortuga del tiempo de frente, con su caparazón de reloj y su sonrisa tranquila
def _(L):
    pie = ['2a2f86', '4a55c8', '7c88f2', 'c4ccff']                                                # azul noche, como en el juego
    for x in (3, 23):
        L.p(rect(x, 22, x + 5, 29), pie, 'b', cont=True); L.p(rect(x, 28, x + 5, 29), pie, 0)      # las patas
    L.p(elip(15.5, 13, 13, 11), ['1c2258', '343e9c', '5461d0', '9aa6ff'], 'o', cont=True)          # el caparazón
    L.p(aro(15.5, 12, 10.2, 9.2, 1.4), BRON, 1)
    L.oscuro(aro(15.5, 12, 9.6, 8.6, 1.0))
    L.p(elip(15.5, 12, 8.8, 7.8), DURA, 3)
    for i in range(12):
        a = math.radians(i * 30)
        L.px([(15.5 + math.cos(a) * 7.2, 12 - math.sin(a) * 6.2)], BRON[1])
    L.p(rect(15, 6, 16, 14), VIOL, 0); L.p(rect(14, 9, 17, 11), VIOL, 0); L.p(rect(15, 6, 15, 13), VIOL, 1)   # las dos en las doce
    cab = rect(10, 17, 21, 28) & ~(rect(10, 17, 10, 17) | rect(21, 17, 21, 17) | rect(10, 28, 10, 28) | rect(21, 28, 21, 28))
    L.p(cab, pie, 'b', cont=True); L.p(rect(11, 18, 20, 19), pie, 3)
    for x in (12, 18):
        L.p(rect(x, 21, x + 1, 23), ['1c2436'], 0); L.px([(x, 21)], '#ffffff')
    L.p(rect(13, 26, 18, 26), pie, 0); L.px([(12, 25), (19, 25)], pie[0])                           # la sonrisa

NACA = ['5c6c9c', 'aebfe0', 'e4edfb', 'ffffff']        # nácar del Tridente
CORA = ['8a2a44', 'e0605c', 'ff8e7c', 'ffd0c2']        # su coral
ESPU = ['3f7fb8', '8cc8ec', 'dcf2ff', 'ffffff']        # espuma

def _tridente(L, x, y, ang, largo, w=5.4, g=2.4, punta=11.0, asta=2.6, cinta=(0.4,), perla=1.6):
    """el tridente de nácar: cola en (x,y), puntas hacia ang; tres puntas parejas que salen de una concha"""
    f = giro(x, y, ang)
    s = f.lado
    b = largo - punta
    L.p(trazo(f((0, 0), (b, 0)), asta), NACA, 'b', cont=True)
    for u in cinta:
        L.p(trazo(f((b * u, 0), (b * u + 1, 0)), asta), CORA, 2)
    for v in (-w, w, 0):                                                                           # las puntas, parejas: la de en medio, más larga
        l = largo if v == 0 else largo - 2.6
        q = punta * 0.42                                                                            # lo que mide el filo de la punta
        L.p(poli(*f((b, v - g / 2), (l - q, v - g / 2 - 0.4), (l + 0.6, v), (l - q, v + g / 2 + 0.4), (b, v + g / 2))), NACA, 1, cont=True)
        L.p(trazo(f((b + 1, v + s * g * 0.3), (l - 1.6, v + s * g * 0.2)), 1), NACA, 3)
    con = poli(*f((b - 4, -1.4), (b - 1.6, -w - 0.6), (b + 0.8, -w - 1.6), (b + 1.8, 0), (b + 0.8, w + 1.6), (b - 1.6, w + 0.6), (b - 4, 1.4)))
    L.p(con, NACA, 'b', cont=True)                                                                 # la concha de abanico
    px, py = f((b - 0.8, 0))[0]
    L.p(elip(px, py, perla), CORA, 'o', cont=True)                                                 # la perla

@icono('Tridente')           # Tridente del Abismo: la cabeza de nácar, con su concha, su perla y las tres puntas parejas
def _(L):
    _tridente(L, 3, 28.5, 47, 35.5, w=7, g=2.6, punta=16.5, asta=3.2, cinta=(0.25, 0.6), perla=2.2)
    L.chispa([(4, 10), (6, 13), (26, 27), (22, 29)], CORA[2])

@icono('Tridente2')          # Ida y vuelta: sale derecho, y una ola lo trae de regreso
def _(L):
    vuelta = suave([(28, 13), (28, 22), (20, 27), (10, 26.5)])
    L.p(trazo(vuelta, 2.4, 5.0), ESPU, 0, cont=True); L.p(trazo(vuelta, 1.2, 2.8), ESPU, 1); L.p(trazo(vuelta, 1, 1, ini=0.35), ESPU, 3)
    L.p(poli((11, 21), (11, 31), (3, 26.5)), ESPU, 1, cont=True); L.p(poli((10, 24), (10, 27), (5, 26.4)), ESPU, 3)
    _tridente(L, 3, 20.5, 36, 28, w=5.4, g=2, punta=13, asta=2.2)

@icono('Tridente3')          # Remolque: el tridente jala derecho, montado en la ola que levanta
def _(L):
    ola = poli((2, 29), (2, 25), (7, 23), (12, 19), (18, 17), (24, 18), (28, 22), (29, 26), (26, 24), (23, 23), (21, 25), (23, 29))
    L.p(ola, ESPU, 1, cont=True); L.p(ola & (YY >= 27), ESPU, 0)
    L.p(ola & ~mueve(ola, 0, 1), ESPU, 3); L.p(trazo(suave([(6, 26), (12, 22.5), (18, 20.5), (22, 20.5)]), 1), ESPU, 3)
    _tridente(L, 2, 10, 0, 28, w=5.4, g=2.2, punta=12.5, asta=2.6)
    L.chispa([(27, 14), (29, 19), (3, 19), (7, 17)], ESPU[2])

@icono('Tridente4')          # Estampida del mar: un caballo de espuma con la crin hecha ola
def _(L):
    cue = poli((14, 10), (24, 9), (29, 18), (29, 29), (12, 29), (15, 21))                         # el cuello
    L.p(cue, ESPU, 1); L.p(poli((13, 29), (16, 20), (19, 22), (18, 29)), ESPU, 0)
    cab = poli((12, 6), (18, 5), (21, 12), (17, 20), (12, 22), (9, 25), (5, 25), (3, 22), (4, 18), (8, 12))
    L.p(cab, ESPU, 2, cont=True)
    L.p(poli((8, 12), (12, 6), (13, 7), (9, 14), (5, 19), (4, 19)), ESPU, 3)                       # la luz del hocico
    L.p(poli((17, 20), (12, 22), (9, 25), (7, 25), (11, 20), (16, 17)), ESPU, 1)                   # la quijada
    L.p(poli((12, 8), (12, 2), (17, 6)), ESPU, 3, cont=True); L.p(poli((13, 7), (13, 4), (15, 6)), CORA, 2)   # la oreja
    for x, y, r in ((27, 25, 3.6), (27, 18, 3.9), (24, 11.5, 3.9), (19, 6.5, 3.4)):                # la crin: rizos de ola
        L.p(elip(x, y, r), ESPU, 1, cont=True); L.p(elip(x - 0.7, y - 0.8, r - 1.2), ESPU, 3)
    L.p(rect(10, 13, 11, 14), CORA, 1); L.oscuro(rect(9, 12, 12, 12)); L.px([(10, 13)], '#ffffff')  # el ojo encendido
    L.oscuro(rect(5, 21, 5, 21)); L.oscuro(rect(6, 23, 9, 23))

SERP = ['0d4a6c', '1b98b4', '3fdcdc', 'c4fff0']        # turquesa de la Serpiente Emplumada
CORL = ['8e2846', 'f0604e', 'ff9c80', 'ffe0cc']        # el coral de sus plumas
PANZ = ['a8764a', 'ecc688', 'fff0c4', 'ffffff']        # su panza y sus colmillos
AIRE = ['7f9ab0', 'cfe0e6', 'f2fbfb', 'ffffff']        # viento

def _pluma(L, x, y, ang, largo, ancho=4.6, mat=None, pun=None):
    """una pluma de hoja: el cañón en (x,y), la punta hacia ang, con su raya clara y la punta de otro color"""
    mat, pun = mat or SERP, pun or CORL
    f = giro(x, y, ang)
    a = ancho / 2
    hoja = poli(*f((0, -0.5), (largo * 0.3, -a * 0.8), (largo * 0.68, -a), (largo, 0), (largo * 0.68, a), (largo * 0.3, a * 0.8), (0, 0.5)))
    L.p(hoja, mat, 1, cont=True)
    L.p(hoja & poli(*f((0, 0), (largo * 0.3, f.lado * a), (largo * 0.7, f.lado * a * 1.1), (largo, 0))), mat, 2)
    L.p(hoja & poli(*f((largo * 0.66, -a * 1.3), (largo + 1, -a), (largo + 1, a), (largo * 0.66, a * 1.3))), pun, 1)
    L.p(trazo(f((0, 0), (largo * 0.62, 0)), 1), mat, 3)

@icono('Serpiente')          # Serpiente Emplumada: su cabeza de perfil, con el penacho abierto y el cuello en curva
def _(L):
    cue = suave([(6, 31), (7, 25), (12, 20.5), (17, 16)])
    L.p(trazo(cue, 9.5, 8), SERP, 'b', cont=True)                                                  # el cuello
    L.p(trazo([(x + 2.2, y + 2.4) for x, y in cue], 3.6, 3), PANZ, 1); L.p(trazo([(x + 1.6, y + 1.8) for x, y in cue], 1), PANZ, 2)
    for ang, l in ((196, 11), (170, 13.5), (145, 15), (120, 15), (96, 13)):                        # el penacho
        _pluma(L, 15.5, 13.5, ang, l, 5)
    cab = poli((12, 9), (18, 7.5), (24, 9), (30, 13), (30, 16), (25, 18), (18, 20), (13, 18))
    L.p(cab, SERP, 'b', cont=True)
    L.p(poli((14, 9), (18, 8), (24, 10), (29, 13), (24, 12), (18, 11)), SERP, 3)                   # la luz de arriba
    qui = poli((15, 19), (22, 18.5), (28, 19), (27, 22), (21, 23.5), (15, 22))
    L.p(qui, SERP, 1, cont=True); L.p(poli((17, 19), (27, 19), (25, 20.5), (18, 21)), CORL, 0)     # la quijada, entreabierta
    L.p(poli((25, 17.5), (28, 17), (26.6, 21.6)), PANZ, 3)                                         # el colmillo
    L.oscuro(rect(18, 12, 22, 15)); L.p(rect(19, 12, 21, 14), ['c8741e', 'ffc83c', 'ffe48c', 'ffffff'], 1); L.oscuro(rect(20, 12, 20, 14)); L.px([(19, 12)], '#ffffff')
    L.oscuro(rect(28, 14, 28, 14))

@icono('Serpiente2')         # Mordida relámpago: la boca abierta que se lanza, con los colmillos por delante y las rayas de lo rápido que va
def _(L):
    for y, x0 in ((6, 1), (16, 0), (26, 2)):
        L.p(rect(x0, y, x0 + 7, y), AIRE, 2)
    for ang, l in ((150, 12), (180, 13), (210, 12)):
        _pluma(L, 13, 15.5, ang, l, 5)
    arr = poli((8, 11), (13, 5), (21, 3), (29, 6), (30, 9), (27, 11), (20, 12), (14, 16), (9, 17))
    aba = poli((8, 16), (13, 18), (19, 22), (26, 23), (29, 25), (26, 28), (18, 28.5), (11, 25))
    L.p(poli((11, 12), (20, 12), (27, 11), (26, 23), (19, 22), (11, 19)), ['4a1024', '7c1c34', 'b03048', 'd8566a'], 1, cont=True)   # adentro de la boca
    L.p(trazo(suave([(12, 16.5), (16, 18), (21, 18.4)]), 2.2, 1.2), CORL, 1)                       # la lengua
    L.p(arr, SERP, 'b', cont=True); L.p(poli((13, 7), (21, 4), (28, 7), (21, 6.5), (14, 10)), SERP, 3)
    L.p(aba, SERP, 'b', cont=True); L.p(poli((14, 20), (20, 24), (27, 25), (20, 26), (13, 23)), PANZ, 1)
    for x, y, l in ((26, 11, 6), (20.5, 12, 3.4), (16, 13.4, 2.4)):                                # los colmillos de arriba
        L.p(poli((x - 1.2, y - 0.4), (x + 1.2, y - 0.4), (x + 0.4, y + l)), PANZ, 3)
    for x, y, l in ((23.4, 23, 4), (18.4, 21.4, 2.6)):                                             # y los de abajo
        L.p(poli((x - 1, y + 0.4), (x + 1, y + 0.4), (x, y - l)), PANZ, 3)
    L.oscuro(rect(15, 7, 19, 10)); L.p(rect(16, 8, 18, 9), ['c8741e', 'ffc83c', 'ffe48c', 'ffffff'], 1); L.oscuro(rect(17, 8, 17, 9)); L.px([(16, 8)], '#ffffff')

@icono('Serpiente3')         # Montar el viento: ella ondula hacia adelante, echada, con el viento por encima
def _(L):
    for pts in ([(1, 6), (8, 4), (15, 6), (22, 4.5)], [(4, 11), (10, 9.4), (16, 11)]):
        c = suave(pts); L.p(trazo(c, 2.2, 1), AIRE, 1, cont=True); L.p(trazo(c, 1), AIRE, 3)
    cue = suave([(1, 21), (5, 26), (11, 26), (15, 20.5), (20, 18), (24, 20)])
    L.p(trazo(cue, 5, 7.6), SERP, 'b', cont=True)
    L.p(trazo([(x, y + 2.2) for x, y in cue], 1.4, 2.4), PANZ, 1)
    for f in (0.2, 0.42, 0.62):                                                                    # las plumas del lomo, peinadas para atrás
        i = int(f * (len(cue) - 1)); x, y = cue[i]
        _pluma(L, x + 1, y - 2.2, 158, 8, 4)
    for ang, l in ((182, 9), (156, 11), (132, 10)):
        _pluma(L, 21, 17, ang, l, 4.4)
    cab = poli((18, 16), (23, 14), (28, 17), (31, 21), (30, 24), (24, 25), (19, 23))
    L.p(cab, SERP, 'b', cont=True); L.p(poli((20, 16), (23, 15), (28, 18), (30, 21), (25, 18)), SERP, 3)
    L.p(rect(22, 23, 30, 23), PANZ, 1)
    L.oscuro(rect(23, 18, 26, 20)); L.p(rect(24, 18, 25, 19), ['c8741e', 'ffc83c', 'ffe48c', 'ffffff'], 1); L.px([(24, 18)], '#ffffff')
    L.p(trazo(suave([(3, 30), (12, 31), (20, 29.4), (28, 30)]), 1.6, 1), AIRE, 2)

@icono('Serpiente4')         # Vuelo de la serpiente: de frente, levantada, con el penacho abierto y la boca abierta
def _(L):
    for ang, l in ((-4, 14), (184, 14), (20, 15.5), (160, 15.5), (44, 16), (136, 16), (67, 16), (113, 16), (90, 16)):
        _pluma(L, 16, 16.5, ang, l, 6)
    cab = poli((9, 13), (12, 9), (20, 9), (23, 13), (23, 18), (20, 21), (12, 21), (9, 18))
    L.p(cab, SERP, 'b', cont=True); L.p(poli((12, 10), (20, 10), (21, 12), (11, 12)), SERP, 3)
    boca = poli((11, 20), (21, 20), (21, 27), (18.5, 30), (13.5, 30), (11, 27))
    L.p(boca, ['4a1024', '7c1c34', 'b03048', 'd8566a'], 1, cont=True); L.p(poli((14, 25), (18, 25), (18, 28), (14, 28)), CORL, 1)
    L.p(poli((12, 28), (20, 28), (18, 31), (14, 31)), SERP, 1, cont=True)
    for x in (12.6, 19.4):
        L.p(poli((x - 1.4, 20), (x + 1.4, 20), (x, 25.4)), PANZ, 3)
    for x, s in ((12, 1), (18, -1)):
        L.oscuro(rect(x - 1, 13, x + 2, 16)); L.p(rect(x, 14, x + 1, 15), ['c8741e', 'ffc83c', 'ffe48c', 'ffffff'], 1); L.px([(x if s > 0 else x + 1, 14)], '#ffffff')
    L.p(poli((10, 11), (14, 13), (14, 12), (11, 10)), SERP, 0); L.p(poli((22, 11), (18, 13), (18, 12), (21, 10)), SERP, 0)
    L.oscuro(rect(14, 18, 14, 18)); L.oscuro(rect(18, 18, 18, 18))

def pinta_icono(nombre):
    L = Lienzo()
    if nombre in ICONOS:
        ICONOS[nombre](L)
    return L.fin()

def color3(txt):
    return tuple(int(v) for v in txt[txt.index('(') + 1:txt.index(')')].split(','))

def mezcla(a, b, f):
    return tuple(int(round(a[i] + (b[i] - a[i]) * f)) for i in range(3))

def boton(icono_rgba, col, col2, tam=62, ic=40):
    """botón redondeado como en el juego, con el icono a 40 px"""
    fondo = mezcla(col2, hx('12141E'), 0.62)
    im = Image.new('RGBA', (tam, tam), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, tam - 1, tam - 1], radius=14, fill=col + (255,))
    d.rounded_rectangle([2, 2, tam - 3, tam - 3], radius=12, fill=fondo + (255,))
    g = Image.fromarray(icono_rgba).resize((ic, ic), Image.NEAREST)
    im.alpha_composite(g, ((tam - ic) // 2, (tam - ic) // 2))
    return im

def principal():
    lista = json.load(open(os.path.join(AQUI, 'datos', 'iconos_lista.json'), encoding='utf-8'))
    datos = json.load(open(os.path.join(AQUI, 'datos', 'iconos_datos.json'), encoding='utf-8'))
    sal = os.path.join(AQUI, 'imagenes')
    os.makedirs(sal, exist_ok=True)
    fuente = ImageFont.load_default()
    arte = {it['nombre']: pinta_icono(it['nombre']) for it in lista}
    falta = [it['nombre'] for it in lista if it['nombre'] not in ICONOS]

    # la lámina
    filas = max(it['celda'] for it in lista) // COLUMNAS + 1
    lam = Image.new('RGBA', (COLUMNAS * N, filas * N), (0, 0, 0, 0))
    for it in lista:
        n = it['celda']
        lam.paste(Image.fromarray(arte[it['nombre']]), ((n % COLUMNAS) * N, (n // COLUMNAS) * N))
    lam.save(os.path.join(sal, 'Iconos.png'))
    a = np.array(lam)
    assert set(np.unique(a[..., 3])) <= {0, 255}

    # hoja de revisión x4 con nombres
    Z, PIE = 4, 14
    hoja = Image.new('RGBA', (COLUMNAS * N * Z, filas * (N * Z + PIE)), hx('232838') + (255,))
    d = ImageDraw.Draw(hoja)
    for it in lista:
        n = it['celda']
        x, y = (n % COLUMNAS) * N * Z, (n // COLUMNAS) * (N * Z + PIE)
        g = Image.fromarray(arte[it['nombre']]).resize((N * Z, N * Z), Image.NEAREST)
        hoja.alpha_composite(g, (x, y))
        d.text((x + 4, y + N * Z), it['nombre'], fill=(200, 205, 220, 255), font=fuente)
    hoja.convert('RGB').save(os.path.join(sal, 'Iconos_hoja.png'))

    # botones de ataque por familia
    fams = list(datos.keys())
    T, SEP = 62, 8
    ancho_col = 96 + 3 * (T + SEP)
    bot = Image.new('RGBA', (2 * ancho_col + 20, 7 * (T + SEP) + SEP), hx('232838') + (255,))
    d = ImageDraw.Draw(bot)
    for i, fam in enumerate(fams):
        col, col2 = color3(datos[fam]['color']), color3(datos[fam]['color2'])
        x0, y0 = 10 + (i // 7) * ancho_col, SEP + (i % 7) * (T + SEP)
        d.text((x0, y0 + 24), fam, fill=(200, 205, 220, 255), font=fuente)
        for k in (2, 3, 4):
            b = boton(arte[f'{fam}{k}'], col, col2)
            bot.alpha_composite(b, (x0 + 90 + (k - 2) * (T + SEP), y0))
    bot.convert('RGB').save(os.path.join(sal, 'Iconos_botones.png'))

    # zona ampliada para revisar de cerca (opcional): celdas a..b, x6, con su botón al lado
    if len(sys.argv) >= 3:
        a0, b0 = int(sys.argv[1]), int(sys.argv[2])
        its = [it for it in lista if a0 <= it['celda'] <= b0]
        Z2, POR = 7, 7
        cw, ch = N * Z2 + 12, N * Z2 + 14 + 70
        zona = Image.new('RGBA', (POR * cw, ((len(its) + POR - 1) // POR) * ch), hx('232838') + (255,))
        d = ImageDraw.Draw(zona)
        for i, it in enumerate(its):
            x, y = (i % POR) * cw, (i // POR) * ch
            fam = next((f for f in fams if it['nombre'].startswith(f)), None) if it['grupo'] in ('ataque', 'familia') else None
            col, col2 = (color3(datos[fam]['color']), color3(datos[fam]['color2'])) if fam else ((120, 130, 160), (40, 46, 70))
            fondo = mezcla(col2, hx('12141E'), 0.62)
            d.rectangle([x + 2, y + 2, x + N * Z2 + 1, y + N * Z2 + 1], fill=fondo + (255,))
            zona.alpha_composite(Image.fromarray(arte[it['nombre']]).resize((N * Z2, N * Z2), Image.NEAREST), (x + 2, y + 2))
            d.text((x + 4, y + N * Z2 + 3), f"{it['celda']} {it['nombre']}", fill=(220, 225, 235, 255), font=fuente)
            zona.alpha_composite(boton(arte[it['nombre']], col, col2), (x + 4, y + N * Z2 + 17))
            zona.alpha_composite(Image.fromarray(arte[it['nombre']]), (x + 80, y + N * Z2 + 30))
        zona.convert('RGB').save(os.path.join(sal, 'Iconos_zona.png'))
    # el equipo de los jefes: a tamaño de menú (64), a la mitad (32) y en silueta, sobre el café del menú
    eq = [it for it in lista if it['grupo'] == 'equipo_jefe']
    if eq:
        CAFE = hx('3a2a22')
        cw = 72
        filas = [eq[i::3] for i in range(3)]          # cabezas, hombros, espaldas
        he = Image.new('RGBA', (9 * cw * 2 + 8, 3 * 150 + 8), CAFE + (255,))
        d = ImageDraw.Draw(he)
        for r, fila in enumerate(filas):
            for k, it in enumerate(fila):
                g = Image.fromarray(arte[it['nombre']])
                x, y = 8 + k * cw * 2, 8 + r * 150
                he.alpha_composite(g.resize((64, 64), Image.NEAREST), (x, y))
                he.alpha_composite(g, (x + 72, y))
                sil = np.array(g).copy(); sil[..., :3] = (14, 10, 12)
                sg = Image.fromarray(sil)
                he.alpha_composite(sg.resize((64, 64), Image.NEAREST), (x, y + 70))
                he.alpha_composite(sg, (x + 72, y + 70))
                d.text((x, y + 136), it['nombre'], fill=(230, 215, 190, 255), font=fuente)
        he = he.resize((he.width * 2, he.height * 2), Image.NEAREST)
        he.convert('RGB').save(os.path.join(sal, 'Iconos_equipo.jpg'), quality=95)
    print('iconos pintados:', len(lista) - len(falta), 'de', len(lista), '| faltan:', falta)

if __name__ == '__main__':
    principal()
