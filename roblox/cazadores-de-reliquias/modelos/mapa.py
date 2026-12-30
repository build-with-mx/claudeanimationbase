# El mapa del mundo para el menú: 240 x 312 cuadritos, uno por cada 4 studs, en cuatro dibujos que se mueven; la lámina de sus piezas
# sueltas (flecha del jugador, placas de nivel, listones…) y la flecha del rastro de «Guíame».
#   python mapa.py [carpeta de salida]
#   lee   src/shared/RelieveDatos.luau, RojaDatos.luau y Config.luau: si el terreno o un campamento cambian, el dibujo cambia con ellos
#   pinta imagenes/MapaMundo.png (cuadros 1 y 2), MapaMundoB.png (3 y 4), UiMapa.png y Rastro.png, todo guardado al doble o más
#   y escribe src/client/Menu/LaminaMapa.luau (dónde quedó cada cosa) e imagenes/mapa.png (el del LEEME del juego)
# Todo se pinta desde cero con numpy: el suelo sale de los datos y cada cosa (templos, jefes, campamentos) es un dibujito
# escrito aquí mismo letra por letra (cada letra es un color de PAL).
import os, math, re, sys
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
JUEGO = os.path.dirname(AQUI)
W, H = 240, 312


PLACA_JEFE = {'JefePiedra': (120, 53), 'JefeFaraon': (40, 127), 'JefeGuerra': (197, 127), 'JefeDragon': (32, 79), 'JefeLeviatan': (32, 168),
              'JefeDios': (32, 210), 'JefeFenix': (207, 66), 'JefeAutomata': (207, 170), 'JefeAlba': (207, 208)}


def lee(ruta):
    with open(os.path.join(JUEGO, 'src', ruta), encoding='utf-8') as f:
        return f.read()


def datos():
    """el mundo del juego, ya en cuadritos del dibujo (el norte es Z negativo)"""
    t, roja, config = lee('shared/RelieveDatos.luau'), lee('shared/RojaDatos.luau'), lee('shared/Config.luau')
    def px(x): return round(120 + float(x) / 4, 1)
    def py(z): return round(180 + float(z) / 4, 1)
    def p(x, z): return [px(x), py(z)]
    def r(x0, z0, x1, z1): return [px(x0), py(z0), px(x1), py(z1)]
    def bloque(n, de=t): return re.search(n + r' = \{(.*?)\n\t\}', de, re.S)[1]
    def lista(n): return [[q, px(x), py(z), float(k)] for q, x, z, k in re.findall(r'\{ "(\w+)", (-?[\d.]+), (-?[\d.]+), ([\d.]+)', bloque(n))]
    enemigos = config[config.index('Config.Enemigos'):]
    def nivel(tipo): return int(re.search(r'\n\t' + tipo + r' = \{.*?\bnivel = (\d+)', enemigos, re.S)[1])
    campos = '\n'.join(x for x in re.search(r'Config\.Campamentos = \{(.*?)\n\}', config, re.S)[1].split('\n') if 'dentro = ' not in x)  # los de los lugares apartados no salen en este mapa: ahí se entra por su puerta
    return dict(
        terreno=dict(en=[70, 15], filas=re.findall(r'"([^"]+)"', bloque('Filas'))),
        arboles=lista('Arboles'), rocas=lista('Rocas'), matas=lista('Matas'),
        senderos=[[px(a), py(b), float(g)] for a, b, g in re.findall(r'\{ (-?[\d.]+), (-?[\d.]+), (-?[\d.]+) \}', bloque('Huellas'))],
        rio=[p(a, b) for a, b in re.findall(r'\{ (-?[\d.]+), (-?[\d.]+) \}', bloque('Cauce'))],
        campamentos=[dict(tipo=a, x=px(b), y=py(d), nivel=nivel(a)) for a, b, d in re.findall(r'tipo = "(\w+)", x = (-?[\d.]+), z = (-?[\d.]+)', campos)],
        roja=dict(filas=re.findall(r'"([^"]+)"', bloque('Filas', roja)),
                  senderos=[p(a, b) for a, b in re.findall(r'\{ (-?[\d.]+), (-?[\d.]+), -?[\d.]+ \}', bloque('Huellas', roja))],
                  **{k: [[q, px(x), py(z)] for q, x, z in re.findall(r'\{ "(\w+)", (-?[\d.]+), (-?[\d.]+)', bloque(n, roja))]
                     for k, n in (('arboles', 'Arboles'), ('rocas', 'Rocas'), ('costras', 'Costras'), ('gigantes', 'Gigantes'))}),
        jefes={k: nivel(k) for k in PLACA_JEFE},
        caminos=[r(-9, -480, 9, -80), r(-226, -269, 226, -251), r(-9, 80, 9, 141), r(-135, -9, -90, 9)],
        lugares=dict(ceiba=p(-86, -118), piramide=p(-104, -454), acueducto=[p(188, -447), p(164, -447), p(140, -447), p(120, -447)], cascada=p(112.6, -447),
                     puente_norte=p(0, -300), puente_oeste=p(-88, -260), puerta_verde=p(0, -204), guardianes=[p(-24, -334), p(24, -334)],
                     brazo_caido=p(122, -116), elevador=p(142, -86), pluma_eterna=p(158, -310), barco=p(-146, -102), campanario=p(-126, -350),
                     puerta_sellos=p(-150, 0), altar=p(-28, 0), forja=p(50, 0), cofre_elegido=p(0, 5), estatua=p(-47, 0), arco_norte=p(0, -82),
                     arco_sur=p(0, 82), aparicion=p(0, 40), coliseo=p(0, 300), colosos=[p(34, 386)],  # su gemelo queda bajo la placa de los esqueletos
                    
                     puerta_tumba=p(-214, -260), puerta_fortaleza=p(214, -260), grieta=p(158, -478)),  # grieta: por ahí se entra al valle nevado
        vinetas=dict(cima=[5, 34, 60, 88], abismo=[5, 138, 60, 174], atrio=[5, 178, 60, 214], nido=[180, 34, 235, 88], fundicion=[180, 138, 235, 174],
                     pedestal=[180, 178, 235, 214]),
    )


D = datos()


def hx(s):
    s = s.lstrip('#')
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


CONT = (29, 20, 38)
PAL = {
    'k': CONT,
    # piedra gris azul
    'a': hx('34364e'), 'b': hx('666a82'), 'c': hx('989cae'), 'd': hx('c8ccd6'),
    # piedra de arena (templo)
    's': hx('6e4a2e'), 't': hx('b08850'), 'u': hx('dcb878'), 'v': hx('f6e2a8'),
    # oro
    'g': hx('8f4a1c'), 'h': hx('d98f27'), 'i': hx('f8cb4a'), 'j': hx('fff4b0'),
    # turquesa
    'q': hx('125c6c'), 'r': hx('1fb0ae'), 'w': hx('62e8d8'), 'x': hx('d2fff6'),
    # verde
    'G': hx('1f5a32'), 'H': hx('3c9c3e'), 'I': hx('86d84e'), 'J': hx('e0ff9a'),
    # rojo
    'R': hx('6e1426'), 'S': hx('c2263a'), 'T': hx('f0564a'), 'U': hx('ffb08a'),
    # morado
    'O': hx('2a1648'), 'P': hx('4a2480'), 'Q': hx('7a3cc0'), 'V': hx('b070f0'), 'W': hx('e0b8ff'),
    # madera
    'm': hx('3f2a26'), 'n': hx('6f4631'), 'o': hx('9a673d'), 'p': hx('c48f58'),
    # fuego
    'D': hx('e0421c'), 'F': hx('ff8a1c'), 'E': hx('ffd23c'), 'Y': hx('fff6a0'),
    # blanco, hueso
    'Z': hx('ffffff'), 'B': hx('f0e8d0'), 'C': hx('b8a888'), 'A': hx('7c6c5c'),
    # azul
    'L': hx('1c2c6e'), 'M': hx('2c54c0'), 'N': hx('5c94f0'), 'X': hx('a8d0ff'),
    # roca oscura (zona roja, fortaleza)
    'K': hx('2a2238'), 'e': hx('46405c'), 'f': hx('625c7c'),
    # jade
    '1': hx('0f4a3a'), '2': hx('1f8a5c'), '3': hx('5cd08c'), '4': hx('b8f8c8'),
    # hierro y cobre (fundición)
    '5': hx('3a4450'), '6': hx('6a7a84'), '7': hx('b86a34'), '8': hx('f0a050'),
    # rosa del alba
    '9': hx('ff6aa8'), '0': hx('ffc0dc'),
}
PAPEL = [hx(c) for c in ('7a5c3c', 'c8a870', 'ecd8a0', 'fff6d0')]
TINTA = hx('a8844e')    # dibujos suaves en el papel
TINTA2 = hx('7a5c3c')   # tinta fuerte (líneas de puntos, siluetas)
QUEMA = hx('4a3424')


# ------------------------------------------------------------------ herramientas
def spr(txt, pal=None):
    """un dibujito escrito con letras -> RGBA; '.' es vacío"""
    p = dict(PAL)
    if pal:
        p.update(pal)
    filas = [f for f in txt.split('\n') if f.strip() != '']
    w = max(len(f) for f in filas)
    a = np.zeros((len(filas), w, 4), np.uint8)
    for y, f in enumerate(filas):
        for x, ch in enumerate(f):
            if ch not in '. ':
                a[y, x, :3] = p[ch]
                a[y, x, 3] = 255
    return a


def borde(s, c=CONT, esquinas=False):
    """le pone contorno oscuro por fuera (crece 1 pixel por lado)"""
    h, w = s.shape[:2]
    o = np.zeros((h + 2, w + 2, 4), np.uint8)
    m = np.zeros((h + 2, w + 2), bool)
    m[1:-1, 1:-1] = s[:, :, 3] > 0
    v = np.zeros_like(m)
    v[1:, :] |= m[:-1, :]; v[:-1, :] |= m[1:, :]; v[:, 1:] |= m[:, :-1]; v[:, :-1] |= m[:, 1:]
    if esquinas:
        v[1:, 1:] |= m[:-1, :-1]; v[:-1, :-1] |= m[1:, 1:]; v[1:, :-1] |= m[:-1, 1:]; v[:-1, 1:] |= m[1:, :-1]
    v &= ~m
    o[v, :3] = c; o[v, 3] = 255
    o[1:-1, 1:-1][m[1:-1, 1:-1]] = s[m[1:-1, 1:-1]]
    return o


def espejo(s):
    return s[:, ::-1].copy()


def sim(txt):
    """dibujo simétrico: se escribe la mitad izquierda y la columna del centro"""
    filas = [f for f in txt.split('\n') if f.strip() != '']
    w = max(len(f) for f in filas)
    filas = [f.ljust(w, '.') for f in filas]
    return '\n'.join(f + f[-2::-1] for f in filas)


def oscurece(c, k=0.66):
    c = np.asarray(c, float)
    return (c * k * np.array([0.86, 0.94, 1.06])).clip(0, 255).astype(np.uint8)


def pon(L, s, x, y, ancla='cb', sombra=False):
    """pone el dibujito s en el lienzo; ancla: c centro / l izquierda / r derecha  +  b base / t arriba / m en medio"""
    h, w = s.shape[:2]
    x0 = int(round(x - (w - 1) / 2.0)) if ancla[0] == 'c' else (int(round(x)) if ancla[0] == 'l' else int(round(x)) - w + 1)
    y0 = int(round(y)) - h + 1 if ancla[1] == 'b' else (int(round(y)) if ancla[1] == 't' else int(round(y - (h - 1) / 2.0)))
    HH, WW = L.shape[:2]
    if sombra:
        for yy in range(h):
            for xx in range(w):
                if s[yy, xx, 3] and (yy + 1 >= h or xx + 1 >= w or not s[yy + 1, xx + 1, 3]):
                    X, Y = x0 + xx + 1, y0 + yy + 1
                    if 0 <= X < WW and 0 <= Y < HH and (yy >= h - 3):
                        L[Y, X, :3] = oscurece(L[Y, X, :3])
    ya, yb = max(0, y0), min(HH, y0 + h)
    xa, xb = max(0, x0), min(WW, x0 + w)
    if ya >= yb or xa >= xb:
        return (x0, y0, x0 + w - 1, y0 + h - 1)
    t = s[ya - y0:yb - y0, xa - x0:xb - x0]
    m = t[:, :, 3] > 0
    L[ya:yb, xa:xb, :3][m] = t[:, :, :3][m]
    if L.shape[2] == 4:
        L[ya:yb, xa:xb, 3][m] = 255
    return (x0, y0, x0 + w - 1, y0 + h - 1)


def azar(x, y, s=0):
    """número fijo 0..1 para cada pixel (para repartir matitas sin que cambie de una corrida a otra)"""
    n = (np.asarray(x, np.int64) * 374761393 + np.asarray(y, np.int64) * 668265263 + s * 2147483647) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    n = n ^ (n >> 16)
    return (n & 0xffff) / 65535.0


def manchas(w, h, paso, s):
    """ruido suave (manchas grandes) entre 0 y 1"""
    r = np.random.RandomState(s)
    gw, gh = w // paso + 3, h // paso + 3
    g = r.rand(gh, gw)
    yy, xx = np.mgrid[0:h, 0:w]
    fx, fy = xx / paso, yy / paso
    ix, iy = fx.astype(int), fy.astype(int)
    tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    return (g[iy, ix] * (1 - tx) + g[iy, ix + 1] * tx) * (1 - ty) + (g[iy + 1, ix] * (1 - tx) + g[iy + 1, ix + 1] * tx) * ty


def rect(L, x0, y0, x1, y1, c):
    """incluye el final"""
    L[max(0, int(y0)):int(y1) + 1, max(0, int(x0)):int(x1) + 1, :3] = c


def punto(L, x, y, c):
    x, y = int(x), int(y)
    if 0 <= x < L.shape[1] and 0 <= y < L.shape[0]:
        L[y, x, :3] = c
        if L.shape[2] == 4:
            L[y, x, 3] = 255


def linea(L, x0, y0, x1, y1, c):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        t = i / max(1, n)
        punto(L, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)


ANIMA = []      # cosas que se mueven: (qué, x, y, extra)
LUGARES = {}    # dónde quedó cada dibujo que se toca


# ------------------------------------------------------------------ el papel
def papel():
    L = np.zeros((H, W, 4), np.uint8)
    L[:, :, :3] = PAPEL[2]
    L[:, :, 3] = 255
    m1 = manchas(W, H, 26, 11)
    m2 = manchas(W, H, 9, 12)
    v = m1 * 0.7 + m2 * 0.3
    L[v > 0.60, :3] = PAPEL[3]
    osc = hx('dcc488')
    L[v < 0.36, :3] = osc
    # manchas de humedad: aros finos
    m3 = manchas(W, H, 17, 13)
    aro = (np.abs(m3 - 0.72) < 0.012) & (v < 0.6)
    L[aro, :3] = PAPEL[1]
    # la orilla: rota y quemada
    yy, xx = np.mgrid[0:H, 0:W]
    d = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)).astype(float)
    ang = np.where((xx < yy) & (xx < W - 1 - xx) | (W - 1 - xx < yy) & (W - 1 - xx < H - 1 - yy) & (xx > W // 2), yy, xx)
    rot = manchas(W, H, 5, 14) * 3.2 + manchas(W, H, 13, 15) * 2.6
    dd = d - rot
    L[dd < 2.4, :3] = hx('d8bc80')
    L[dd < 1.2, :3] = PAPEL[1]
    L[dd < 0.2, :3] = PAPEL[0]
    L[dd < -0.9, :3] = QUEMA
    fuera = dd < -2.3
    L[fuera] = 0
    # mordidas
    for (cx, cy, r) in ((0, 150, 5), (239, 96, 4.5), (150, 311, 4.5), (60, 0, 4), (239, 250, 3.5), (0, 262, 3.2), (196, 0, 3.2)):
        q = np.hypot(xx - cx, yy - cy)
        L[(q < r + 2.2) & (L[:, :, 3] > 0), :3] = PAPEL[1]
        L[(q < r + 1.2) & (L[:, :, 3] > 0), :3] = PAPEL[0]
        L[(q < r + 0.4) & (L[:, :, 3] > 0), :3] = QUEMA
        L[q < r - 0.5] = 0
    return L


# ------------------------------------------------------------------ el suelo, de los datos
TX, TY = D['terreno']['en']
FILAS = D['terreno']['filas']
MAT = np.full((H, W), ' ', dtype='<U1')
ALT = np.zeros((H, W), int)
for j, f in enumerate(FILAS):
    for i, ch in enumerate(f):
        y, x = TY + j, TX + i
        if ch.isdigit():
            MAT[y, x] = 'g'; ALT[y, x] = int(ch)
        else:
            MAT[y, x] = ch
MAT[160:215, 70:170] = 'r'      # pasto del refugio
MAT[215:296, 70:170] = 'z'      # zona roja: ceniza por escalones; cada letra de RojaDatos, la suya
for j, f in enumerate(D['roja']['filas']):
    for i, ch in enumerate(f):
        y, x = 215 + j, 70 + i
        if ch.isdigit():
            ALT[y, x] = int(ch)
        elif ch in 'TUWY':      # las gradas del trono
            MAT[y, x] = 'O'; ALT[y, x] = 'TUWY'.index(ch) + 1
        else:
            MAT[y, x] = {'~': '^', 'k': 'K', 'h': 'H', 'r': 'R', 'v': 'V', 'l': 'O', 'c': 'c', 'F': 'Y'}[ch]
            ALT[y, x] = 2 if ch == 'F' else 0
MAT[160:200, 98:143] = 'P'      # plaza
MAT[14:297, 64:70] = 'C'; MAT[14:297, 170:177] = 'C'    # acantilados
MAT[8:15, 64:177] = 'N'         # acantilado del norte (de frente)
MAT[296:299, 64:177] = 'C'
MAT[95:136, 24:64] = 'T'        # tumba
MAT[95:136, 177:217] = 'F'      # fortaleza

PASTO = [hx(c) for c in ('58b03c', '60b63e', '6abc40', '74c244', '7ec848', '88ce4c', '92d450', '9cda56')]
PASTO_S = hx('3c9440')      # sombra verde azul
PASTO_L = hx('b0e260')      # luz amarilla
TIERRA = [hx(c) for c in ('5a3828', '8a5a34', 'b07c48', 'd0a060')]
ARENA = [hx(c) for c in ('c89c58', 'e8c880', 'f8e4a8', 'fff4cc')]
AGUA = [hx(c) for c in ('14808c', '1fb0ae', '4cd8c8', 'b8fff0')]
FRIO = [hx(c) for c in ('3c8a70', '58a888', '7cc4a0')]
QUEM = [hx(c) for c in ('2e2430', '4a3a3e', '66504c')]
LODO = [hx(c) for c in ('3c2c40', '584460', '74607a')]
LOSA = [hx(c) for c in ('8a8478', 'b4ae9c', 'd4ceb8', 'ece8d4')]
ROCA = [hx(c) for c in ('2c2c48', '4a4c6c', '6c7090', '9498b0')]
LAVA = [hx(c) for c in ('a82814', 'f0601c', 'ffc03c', 'fff6a0')]


def suelo(L):
    yy, xx = np.mgrid[0:H, 0:W]
    a1 = azar(xx, yy, 1); a2 = azar(xx // 2, yy, 2); a3 = azar(xx, yy, 3)
    g = MAT == 'g'
    # pasto por altura
    for h in range(8):
        L[g & (ALT == h), :3] = PASTO[h]
    # matitas: rayitas claras y oscuras, pocas
    t = g & (a2 > 0.94) & (ALT < 3)
    L[t, :3] = PASTO[2]
    t = g & (azar(xx // 2, yy, 5) > 0.955)
    for h in range(8):
        L[t & (ALT == h), :3] = PASTO[max(0, h - 1)] if h else hx('4aa23a')
    r = MAT == 'r'
    L[r, :3] = hx('6cc244')
    L[r & (azar(xx // 2, yy, 7) > 0.93), :3] = hx('84d24c')
    L[r & (azar(xx // 2, yy, 8) > 0.965), :3] = hx('58ae3c')
    # materiales
    for ch, rampa in (('a', ARENA[1:]), ('t', TIERRA[1:]), ('q', QUEM), ('l', LODO), ('f', FRIO), ('p', LOSA[1:])):
        m = MAT == ch
        L[m, :3] = rampa[1]
        L[m & (azar(xx // 2, yy, 21) > 0.86), :3] = rampa[2]
        L[m & (azar(xx // 2, yy, 22) > 0.90), :3] = rampa[0]
    # orillas de cada material sobre el pasto: un pixel de sombra abajo y a la derecha
    for ch, osc in (('a', ARENA[0]), ('t', TIERRA[1]), ('q', QUEM[0]), ('l', LODO[0]), ('f', FRIO[0]), ('p', LOSA[0])):
        m = MAT == ch
        ab = m & ~np.roll(m, -1, 0)
        de = m & ~np.roll(m, -1, 1)
        L[ab | de, :3] = osc
    q = MAT == 'q'
    L[q & (a1 > 0.975), :3] = LAVA[1]
    # agua
    w = MAT == '~'
    L[w, :3] = AGUA[1]
    arriba = w & ~np.roll(w, 1, 0)
    L[arriba, :3] = AGUA[0]
    izq = w & ~np.roll(w, 1, 1)
    L[izq & ~arriba, :3] = AGUA[0]
    aba = w & ~np.roll(w, -1, 0) & ~arriba
    L[aba, :3] = AGUA[2]
    # las lomas: cara de tierra hacia el sur, filo a los lados
    A = ALT.copy()
    for y in range(TY, TY + len(FILAS)):
        for x in range(TX, TX + 100):
            if MAT[y, x] != 'g':
                continue
            h = A[y, x]
            hs = A[y + 1, x] if MAT[y + 1, x] in 'gatqlfp~' else h
            if MAT[y + 1, x] != 'g' and MAT[y + 1, x] in 'atqlfp~':
                hs = 0
            if h > hs:
                d = min(3, h - hs + 1)
                for k in range(d):
                    if y + 1 + k < H and (MAT[y + 1 + k, x] in 'gatqlfp~'):
                        c = TIERRA[2] if k == 0 else (TIERRA[1] if k < d - 1 else TIERRA[0])
                        L[y + 1 + k, x, :3] = c
                # musgo que cuelga
                if azar(x, y, 31) > 0.55:
                    L[y + 1, x, :3] = hx('3c8c3a')
                L[y, x, :3] = PASTO[min(7, h + 1)]
    for y in range(TY, TY + len(FILAS)):
        for x in range(TX, TX + 100):
            if MAT[y, x] != 'g':
                continue
            h = A[y, x]
            if MAT[y, x + 1] == 'g' and A[y, x + 1] < h and tuple(L[y, x + 1, :3]) in [tuple(p) for p in PASTO]:
                L[y, x + 1, :3] = PASTO_S
            if MAT[y, x - 1] == 'g' and A[y, x - 1] < h:
                L[y, x, :3] = PASTO_L if h >= 2 else PASTO[min(7, h + 2)]
            if MAT[y - 1, x] == 'g' and A[y - 1, x] < h:
                L[y, x, :3] = PASTO[min(7, h + 2)]
    # plaza del refugio: losas claras
    p = MAT == 'P'
    L[p, :3] = hx('ecdcb0')
    L[p & ((xx - 98) % 6 == 5) & ((yy - 160) % 8 < 4), :3] = hx('d4c090')
    L[p & ((xx - 95) % 6 == 5) & ((yy - 160) % 8 >= 4), :3] = hx('d4c090')
    L[p & ((yy - 160) % 4 == 3), :3] = hx('d4c090')
    L[p & (azar(xx // 3, yy // 2, 41) > 0.9) & ((yy - 160) % 4 != 3), :3] = hx('f8ecc8')
    rect(L, 98, 160, 142, 160, hx('fff6d8')); rect(L, 98, 160, 98, 199, hx('fff6d8'))
    rect(L, 98, 199, 142, 199, hx('b09860')); rect(L, 142, 160, 142, 199, hx('b09860'))
    suelo_rojo(L)


def camino(L, x0, y0, x1, y1, vertical):
    """camino empedrado"""
    c0, c1, c2 = hx('a88c5c'), hx('d8c08c'), hx('f0deb0')
    rect(L, x0, y0, x1, y1, c1)
    if vertical:
        rect(L, x0, y0, x0, y1, c0); rect(L, x1, y0, x1, y1, c0)
        for y in range(int(y0), int(y1) + 1):
            if y % 3 == 0:
                punto(L, x0 + 1 + (y // 3) % 2, y, c0)
                punto(L, x0 + 2 + (y // 3) % 2, y, c0)
            elif azar(x0, y, 61) > 0.6:
                punto(L, x0 + 1 + int(azar(x0, y, 62) * 3), y, c2)
    else:
        rect(L, x0, y0, x1, y0, c0); rect(L, x0, y1, x1, y1, c0)
        for x in range(int(x0), int(x1) + 1):
            if x % 4 == 0:
                punto(L, x, y0 + 1 + (x // 4) % 2, c0)
                punto(L, x, y0 + 2 + (x // 4) % 2, c0)
            elif azar(x, y0, 61) > 0.6:
                punto(L, x, y0 + 1 + int(azar(x, y0, 62) * 3), c2)


def senderos(L):
    """senderos de tierra: bolitas a lo largo de las huellas"""
    for (x, y, g) in D['senderos']:
        xi, yi = int(round(x)), int(round(y))
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            X, Y = xi + dx, yi + dy
            if MAT[Y, X] == 'g':
                L[Y, X, :3] = TIERRA[2] if (dx + dy) < 2 else TIERRA[1]
    for (x, y, g) in D['senderos']:
        xi, yi = int(round(x)), int(round(y))
        if MAT[yi, xi] == 'g' and azar(xi, yi, 71) > 0.5:
            L[yi, xi, :3] = TIERRA[3]


def piedra_bloques(L, x0, y0, x1, y1, rampa, alto=3, largo=5, sem=0, musgo=0.0, signos=0.0):
    """muro de bloques: luz arriba, junta oscura abajo"""
    for y in range(int(y0), int(y1) + 1):
        f = (y - int(y0)) // alto
        for x in range(int(x0), int(x1) + 1):
            k = (x + f * (largo // 2 + 1) + sem) % largo
            c = rampa[1]
            if (y - int(y0)) % alto == 0:
                c = rampa[2]
            if (y - int(y0)) % alto == alto - 1 or k == 0:
                c = rampa[0]
            if c is rampa[1] and azar(x // 2, y, sem + 3) > 0.9:
                c = rampa[2]
            L[y, x, :3] = c
    if musgo:
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                if azar(x // 2, y // 2, sem + 5) < musgo:
                    L[y, x, :3] = hx('3c9c3e') if azar(x, y, sem + 6) > 0.4 else hx('86d84e')
    if signos:
        for y in range(int(y0) + 1, int(y1) - 1, 3):
            for x in range(int(x0) + 1, int(x1) - 1):
                if azar(x, y, sem + 9) < signos:
                    k = int(azar(x, y, sem + 10) * 3)
                    if k == 0:      # cuadrito con punto
                        for dx, dy in ((0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2)):
                            punto(L, x + dx, y + dy, PAL['w'] if dy == 0 else PAL['r'])
                    elif k == 1:    # bloque
                        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                            punto(L, x + dx, y + dy, PAL['w'] if dy < 1 else PAL['r'])
                    else:           # dos rayas
                        for dx, dy in ((0, 0), (1, 0), (2, 0), (0, 2), (1, 2)):
                            punto(L, x + dx, y + dy, PAL['w'] if dy == 0 else PAL['r'])


def acantilados(L):
    R = ROCA
    # norte: de frente, alto
    piedra_bloques(L, 64, 6, 176, 14, R, alto=3, largo=7, sem=1, musgo=0.10, signos=0.035)
    rect(L, 64, 4, 176, 5, hx('58a83c')); rect(L, 64, 4, 176, 4, hx('86d84e'))
    for x in range(64, 177):
        if azar(x, 0, 81) > 0.6:
            punto(L, x, 6, hx('3c9c3e'))
        if azar(x, 0, 82) > 0.85:
            punto(L, x, 7, hx('3c9c3e'))
    # lados: se les ve la cima y un filo
    for (x0, x1, lado) in ((64, 69, -1), (170, 176, 1)):
        piedra_bloques(L, x0, 6, x1, 298, R, alto=4, largo=4, sem=3 + lado, musgo=0.13, signos=0.02)
        if lado < 0:
            rect(L, x0, 6, x0, 298, R[2]); rect(L, x1, 15, x1, 295, R[0])
        else:
            rect(L, x0, 15, x0, 295, R[3]); rect(L, x1, 6, x1, 298, R[0])
    # sur
    piedra_bloques(L, 64, 296, 176, 299, R, alto=4, largo=6, sem=7, musgo=0.08)
    rect(L, 64, 296, 176, 296, R[3])
    # sombra del acantilado oeste y del norte sobre la selva
    for y in range(15, 296):
        for x in (70, 71):
            if MAT[y, x] in 'grzcOHRVY':
                L[y, x, :3] = oscurece(L[y, x, :3], 0.78 if x == 70 else 0.9)
    for x in range(70, 170):
        if MAT[15, x] in 'g':
            L[15, x, :3] = oscurece(L[15, x, :3], 0.75)


def contorno_mundo(L):
    m = MAT != ' '
    m[4:8, 64:177] = True; m[296:300, 64:177] = True
    v = np.zeros_like(m)
    v[1:, :] |= m[:-1, :]; v[:-1, :] |= m[1:, :]; v[:, 1:] |= m[:, :-1]; v[:, :-1] |= m[:, 1:]
    s = np.zeros_like(m)
    s[2:, 2:] = m[:-2, :-2]
    s[1:, 1:] |= v[:-1, :-1]
    L[s & ~m & ~v & (L[:, :, 3] > 0), :3] = PAPEL[1]
    L[v & ~m, :3] = CONT
    L[v & ~m, 3] = 255


# ------------------------------------------------------------------ la selva: árboles, rocas, matas
_AR = {'G': hx('14483a'), 'H': hx('247c40'), 'I': hx('44a844'), 'J': hx('8cdc54')}
ARBOL = {
    'ArbolA': spr('''
..HII..
.HIJIH.
HIJIIHG
HIIIHHG
GHIHHGG
.GGHGG.
...n...
...m...''', _AR),
    'ArbolB': spr('''
..HIIH..
.HIJJIH.
HIIIIHHG
.GHHHGG.
..GnGG..
...n....
...m....''', _AR),
    'ArbolC': spr('''
..II..
.IJIH.
.HIHG.
HIJIHG
HIIHHG
GHHHGG
.GnG..
..n...
..m...''', _AR),
    'Palmera': spr('''
.HI.IH.
HIJHJIH
I.HoH.G
H..n..G
...o...
...n...
..n....
..m....''', _AR),
    'ArbolSeco': spr('''
n...o
.n.n.
..nn.
o.n..
.nn..
..m..'''),
}
ROCA_S = {
    'PenascoA': spr('''
.cdc.
cdccb
bccba
.aba.'''),
    'PenascoB': spr('''
.dc.
ccba
bbaa'''),
}
MATA = spr('''
.I.
IHG''')
CEIBA = borde(spr('''
.....HHIIIIHH.........
...HIIIJJJIIIHHH.HH...
.HHIJJJIIIIHIIIIIIIH..
HIIJIIIIHHHIIJJJIIIHG.
HIJIIHHHGHIIIJIIIHHHGG
GHIIHHGGHHIIIIIHHHGGG.
.GHHHGGnGGHHIHHHGGGnG.
..GGGG.noGGGHHGGGnnG..
.........noGGGGGnn....
..........noonnnn.....
..........noon........
..........poon........
..........poon........
..........poon........
..........poon........
..........poon........
..........poon........
..........poon........
.........ppoon........
.........poooon.......
........ppoooonn......
.......pooo.oon.nn....
......poo..noo...nn...'''))
PIRAMIDE = borde(spr('''
.......vvvvv.......
.......uukuu.......
.......tukut.......
.....vvvvvvvvv.....
.....uuuvtvuuts....
...vvvvvvvvvvvvv...
...uuIuuvtvuuuts...
...tHIttvtvtttss...
.vvvvvvvvvvvvvvvvv.
.uuuuuuuvtvuuHuuts.
.ttttttuvtvtHIHtss.
vvvvvvvvvvvvvvvvvvv
uuHuuuuuvtvuuuuuuts
tHIHttttvtvttttttss'''))
PUERTA_VERDE = borde(spr('''
.HIIIIIH.
HIJIIIHHG
cHHkkkHHa
cdk...kba
cb.....ba
cdI...Hba
cb.....ba
cb.....ba'''))
GUARDIAN_E = borde(spr('''
.cd.
cwwb
cddb
.cb.
cdcb
ccba'''))
CAMPANARIO = borde(spr('''
....232....
..2333332..
.233434321.
12222222221
.SgkhhkgR..
.Sk.ih.kR..
.S..hg..R..
.S......R..
.Scccccba..''')[:, :11])
GRIETA = borde(spr('''
..ZZ...........
.ZZZZ..........
.ZZXXN.........
ZZXXNMK........
ZXXNNMK...KZZZ.
XXNNMMLK.KZZZZZ
XNNMMMLKwwKXZZZ
XNNMMLKwxKLXXZZ
NNMMLKwxKLMNXXZ
NNMMLKwxwKLMNXX
NMMLLLKwxwKLMNN
NMMLLKwxxwKLMNN
ZMLLKwxxZxwKLMZ
ZZZKwxZxxZxwKZZ'''))      # la Grieta Helada: peña alta a la izquierda, peña baja y ancha a la derecha, y entre las dos la rajada turquesa, abierta por arriba
NIEVE_M = (spr('.ZZZ..\nZZZZZd\n.dZZd.'), spr('..ZZ.\ndZZZZ\n.ddd.'), spr('ZZZ\ndZd'))      # manchas de nieve sobre el pasto


def escarcha(s):
    """el mismo árbol, escarchado: sus verdes pasan a azul verdoso claro"""
    o = s.copy()
    v = (s[:, :, 3] > 0) & (s[:, :, 1].astype(int) > s[:, :, 0]) & (s[:, :, 1].astype(int) > s[:, :, 2])
    luz = s[:, :, :3].astype(int).sum(2)
    for tope, col in ((1000, 'f0ffff'), (520, 'bcecec'), (400, '78c4c8'), (290, '3a808c')):
        o[v & (luz < tope), :3] = hx(col)
    return o


BARCO = borde(spr('''
.....n......
...BBnB.....
..BBBnBB....
..BBCnBB....
..BCBnBC....
...C.nC.....
m....n...nn.
nmHoonoIoon.
.noppHpoon..
..nnooonn...'''))
PLUMA = borde(spr('''
..E..
.EF..
.FFD.
.FED.
DFEFD
DFYFD
.DFD.
.KDK.
KeKeK'''))
ELEVADOR = borde(spr('''
5666665
5E...r5
5F...75
5.....5
5.....5
6.787.6
6877786'''))
BRAZO = borde(spr('''
.6r66h6c.
6rr6hh6dc
5665I655b'''))
SELLOS = borde(spr('''
E.........E
h.hhihihh.h
uuuLMMMLuuu
uuLMdddMLuu
uLMdkkkdMLu
uMdkxwwkdMu
uMdkwwrkdMu
uMdkwrrkdMu
uLMdkkkdMLt
utLMdddMLts
ttuLMMMLtss
tssssssssss'''))
PUENTE_V = spr('''
n.....n
o.....o
n.....n
o.....o
n.....n
o.....o
n.....n''')
PUENTE_H = spr('''
nonononon
.........
.........
.........
.........
.........
mnmnmnmnm''')

# ------------------------------------------------------------------ campamentos (unos 12 x 10)
CAMPO = {
    'Saqueador': borde(spr('''
.....T.......
....TTS......
...TTSSR.....
...TUSSR.....
..TTTkSRR....
..TUkkkSR..E.
.TTTkkkSRR.F.
.TUTkkkRRRnDn''')),
    'Centinela': borde(spr('''
.....cd......
.cd..cdb...d.
.cdb.cwb..cdb
cwdb.cdb..cwb
cddb.cwb.cddb
cwdb.cdb.cwdb
cbba.cba.cbba
.w.wwxxxww.w.''')),
    'Espiritu': borde(spr('''
.ddd.....ddd..
dddcb...dddcb.
dbbcb...dbbcb.
dddcb...dddcb.
dbbcb.dd.dbcb.
dddcbdddcbdcb.
GbbbGdbbcbbbG.
.GGG.dddcbGG..
.....bbbba....''')),
    'Momia': borde(spr('''
...hijjh.....
..hikkkih....
..ikBBBki....
..ikEkEki..v.
..ikBCBki.vuv
..hkBBCkh.uuu
..ikCBBki....
..ikBCBki....
..hikkkih....
...ghhhg.....''')),
    'Chacal': borde(spr('''
.e..e.......
.fe.fe......
.feeee......
.fieeeee....
.feeeeeK....
.hihK.......
.feeK....hh.
.feeeK..hSSh
.feeeeK.hSSh
uuuuuuu..hh.
ttttttt.....''')),
    'Esqueleto': borde(spr('''
..BB..B.B.B..
.BBBB.B.B.B.B
.BkBkBBBBBBBB
.BBBB.B.B.B.B
..BkB.B.B.B.B
..B.B.C.C.C.C
......C.C.C..''')),
    'Brujo': borde(spr('''
.........VW.
..kkkkkk.QV.
.kIJIIIHk.n.
.kPQQQQPk.n.
.kPQVQQPk.n.
..kPPPPk..n.
.nDkkkkDn.n.''')),
}


def selva(L, cosas):
    """junta todo lo de la selva en la lista de cosas (se pintan de arriba a abajo)"""
    lug = D['lugares']
    libres = [(c['x'], c['y'], 10, 6, 12) for c in D['campamentos']]
    for nombre, rx, arr, aba in (('ceiba', 5, 4, 8), ('piramide', 12, 4, 18), ('puerta_verde', 6, 3, 12), ('barco', 8, 3, 12),
                                 ('campanario', 8, 3, 12), ('pluma_eterna', 5, 3, 12), ('elevador', 6, 3, 10), ('brazo_caido', 6, 3, 8),
                                 ('cascada', 6, 6, 10)):
        libres.append((lug[nombre][0], lug[nombre][1], rx, arr, aba))
    for g in lug['guardianes']:
        libres.append((g[0], g[1], 4, 3, 10))
    for a in lug['acueducto']:
        libres.append((a[0], a[1], 5, 8, 8))
    libres.append((lug['grieta'][0], lug['grieta'][1] - 2, 13, 17, 2))

    def libre(x, y, ancho=4):
        for (cx, cy, rx, arr, aba) in libres:
            if abs(x - cx) < rx and -arr < y - cy < aba:
                return False
        if abs(x - 120) < 3 + ancho and 58 < y < 172:      # el camino del centro
            return False
        if 117 < y < 124:                                   # no tapar el camino de lado a lado
            return False
        if 97 - ancho < x < 143 + ancho and y < 70:        # el templo
            return False
        return True

    puestos = []
    for (t, x, y, k) in D['arboles']:
        if not libre(x, y):
            continue
        s = ARBOL[t]
        if azar(int(x * 7), int(y * 7), 91) > 0.5:
            s = espejo(s)
        cosas.append((y, s, x, y, 'cb', True))
        puestos.append((x, y))
    # relleno: junto a cada árbol de verdad, uno o dos más para que se lea como bosque
    for i, (t, x, y, k) in enumerate(D['arboles']):
        for j in range(2):
            a = azar(i, j, 92) * 6.28
            r = 4.5 + azar(i, j, 93) * 3.5
            nx, ny = x + math.cos(a) * r, y + math.sin(a) * r * 0.8
            xi, yi = int(round(nx)), int(round(ny))
            if not (72 < nx < 168 and 18 < ny < 158) or MAT[yi, xi] != 'g' or not libre(nx, ny):
                continue
            if any(abs(nx - a_) < 4 and abs(ny - b_) < 3 for a_, b_ in puestos):
                continue
            if any(math.hypot(nx - sx, ny - sy) < 3.5 for sx, sy, _ in D['senderos']):
                continue
            nombre = ('ArbolA', 'ArbolB', 'ArbolC')[(i + j) % 3] if t != 'ArbolSeco' else 'ArbolSeco'
            cosas.append((ny, ARBOL[nombre] if (i + j) % 2 else espejo(ARBOL[nombre]), nx, ny, 'cb', True))
            puestos.append((nx, ny))
    for (t, x, y, k) in D['rocas']:
        if libre(x, y, 1):
            cosas.append((y, ROCA_S[t], x, y, 'cb', True))
    n = 0
    for (t, x, y, k) in D['matas']:
        n += 1
        xi, yi = int(round(x)), int(round(y))
        if not libre(x, y, 0) or not (0 <= yi < H):
            continue
        if t == 'MataFlor':
            c = (PAL['9'], PAL['E'], PAL['Z'], PAL['T'])[n % 4]
            cosas.append((y, spr('a\nb', {'a': c, 'b': PAL['H']}), x, y, 'cb', False))
        elif t == 'Nenufar':
            cosas.append((y - 50, spr('ab', {'a': PAL['I'], 'b': PAL['9'] if n % 2 else PAL['J']}), x, y, 'cb', False))
        elif t == 'Junco':
            cosas.append((y, spr('a\nb\nb', {'a': PAL['p'], 'b': PAL['G']}), x, y, 'cb', False))
        elif t == 'Bambu':
            cosas.append((y, spr('I.I\nHIH\nH.H\nG.G'), x, y, 'cb', False))
        elif t == 'TroncoCaido':
            cosas.append((y, spr('opon\n.mm.'), x, y, 'cb', False))
        elif t == 'PiedraRio':
            cosas.append((y - 50, spr('dc\n.b'), x, y, 'cb', False))
        elif n % 5 == 0:
            cosas.append((y, MATA if n % 2 else espejo(MATA), x, y, 'cb', False))
    # hitos
    cx, cy = lug['ceiba']
    cosas.append((cy + 2, CEIBA, cx + 2, cy + 2, 'cb', True))
    cx, cy = lug['piramide']
    cosas.append((cy + 9, PIRAMIDE, cx - 2, cy + 9, 'cb', True))
    cx, cy = lug['puerta_verde']
    cosas.append((cy + 2, PUERTA_VERDE, cx, cy + 2, 'cb', True))
    for g in lug['guardianes']:
        cosas.append((g[1] + 2, GUARDIAN_E, g[0], g[1] + 2, 'cb', True))
    for nombre, s, dy in (('campanario', CAMPANARIO, 4), ('barco', BARCO, 3), ('pluma_eterna', PLUMA, 3), ('elevador', ELEVADOR, 3),
                          ('brazo_caido', BRAZO, 1), ('puerta_sellos', SELLOS, 5)):
        cx, cy = lug[nombre]
        caja = None
        cosas.append((cy + dy, s, cx, cy + dy, 'cb', True, nombre))
    cx, cy = lug['grieta']       # la entrada al valle nevado: detrás del acueducto roto, lo único azul de esa esquina
    gx, gy = int(round(cx)), int(round(cy)) - 3
    for s, dx, dy in ((NIEVE_M[0], -10, 0), (NIEVE_M[2], 8, -6), (NIEVE_M[2], -9, -9), (NIEVE_M[1], -1, 1), (NIEVE_M[2], -16, -5)):
        cosas.append((gy - 60, s, gx + dx, gy + dy, 'cb', False))
    for t, dx, dy in (('ArbolA', -11, -2), ('ArbolB', -13, -10)):
        cosas.append((gy + dy, escarcha(ARBOL[t]), gx + dx, gy + dy, 'cb', True))
    cosas.append((gy - 1, escarcha(ARBUSTO), gx + 8, gy, 'cb', False))
    cosas.append((gy, GRIETA, gx, gy, 'cb', True, 'Valle'))
    ANIMA.append(('grieta', int(round(gx - (GRIETA.shape[1] - 1) / 2.0)), gy - GRIETA.shape[0] + 1, 0))
    ac = np.zeros((11, 23, 4), np.uint8)
    def r_(x0, y0, x1, y1, c):
        ac[y0:y1 + 1, x0:x1 + 1, :3] = c; ac[y0:y1 + 1, x0:x1 + 1, 3] = 255
    r_(0, 0, 22, 0, AGUA[2]); r_(0, 1, 22, 1, PAL['d']); r_(0, 2, 22, 2, PAL['c']); r_(0, 3, 22, 3, PAL['b'])
    for x in (3, 9, 15, 21):
        r_(x, 4, x + 1, 9, PAL['c']); r_(x + 1, 4, min(22, x + 1), 9, PAL['b']); r_(x, 4, x, 4, PAL['d'])
        if x > 3:
            ac[4, x - 1, :3] = PAL['b']; ac[4, x - 1, 3] = 255
        if x < 21:
            ac[4, x + 2, :3] = PAL['b']; ac[4, x + 2, 3] = 255
    for x in (1, 7, 12, 18):
        ac[2, x, :3] = PAL['H']; ac[3, x, :3] = PAL['I'] if x % 2 else PAL['H']
    cosas.append((70, borde(ac), 149, 60, 'lt', True))
    ANIMA.append(('cascada', 146, 61, 6))
    cx, cy = lug['puente_norte']
    cosas.append((cy - 40, PUENTE_V, 120, cy + 3, 'cb', False))
    cx, cy = lug['puente_oeste']
    cosas.append((cy - 40, PUENTE_H, cx, cy + 3, 'cb', False))


def campamentos(L, cosas):
    cuenta = {}
    for c in D['campamentos']:
        t = c['tipo']
        cuenta[t] = cuenta.get(t, 0) + 1
        s = CAMPO[t]
        h, w = s.shape[:2]
        cosas.append((c['y'] + h / 2.0, s, c['x'], c['y'], 'cm', True, t + str(cuenta[t])))
        x0 = int(round(c['x'] - (w - 1) / 2.0)); y0 = int(round(c['y'] - (h - 1) / 2.0))
        if t == 'Saqueador':
            ANIMA.append(('fuego', x0 + 12, y0 + 7, cuenta[t]))
        elif t == 'Espiritu':
            ANIMA.append(('niebla', x0, y0, ((3, 8), (11, 9), (7, 10), (1, 10))))
        elif t == 'Brujo':
            ANIMA.append(('humo_brujo', x0 + 5, y0 - 1, 0))
        elif t == 'Centinela':
            ANIMA.append(('brillo', x0 + 7, y0 + 8, cuenta[t] % 4))


def pinta_cosas(L, cosas):
    for c in sorted(cosas, key=lambda c: c[0]):
        caja = pon(L, c[1], c[2], c[3], c[4], c[5])
        if len(c) > 6:
            LUGARES[c[6]] = dict(caja=list(caja))


# ------------------------------------------------------------------ los jefes, en chiquito
J_PIEDRA = borde(spr('''
......hhvvvvvvvhh......
......hvvuuuuuvvh......
......vuwwwuwwwut......
hvvvh.vuwuuuuuwut.hvvvh
vwwwt.vuuuYEFuuut.vwwwt
vwuwt.vuuuEEFuuut.vwuwt
vwwwt.vuuuFFDuuut.vwwwt
vuuut.vuwuuuuuwut.vuuut
tssss.vuwwwuwwwut.tssss
......hhttttttthh......
........vuuuuut........
......hvvvt.hvvvt......
......vwwut.vwwut......
......tssss.tssss......'''))
J_FARAON = borde(spr(sim('''
.........E
........hE
......hiij
....hMMMMM
...hiiiiii
..hMMMhiij
..iiiihLIi
.hMMMMhiij
.iiiiihiih
.hMMMMhigg
.iiiiihhii
.hMMMM.hii
.iiiih..hL
.hMMM...hL
..hh....hL
.........h''')))
J_GUERRA = borde(spr('''
..F.........SSS.......
.OFO.......STTS.......
.OEO....h..SSSS..h....
.OFO....hhPQQQQPhh....
.OEO.....PQFEEFQP.....
.OFO....PQQQQQQQQP....
.OEO..hhQVQPhhPQQhhhh.
.OFO.hQVQPQSTTSPhSSSSh
hhhhhhQQPPQSTTSPhSiiSh
.hih..PP.PQQQQQPhSiiSh
.OhO.....PQPPPQP.hSSh.
.........QQP.PQQ..hh..
........hPPP.PPPh.....
........kkkk.kkkk.....'''))


def torre_cara(alto=10):
    return borde(spr('''
v.v.v.v
vvvvvvv
uuuuuut
ukwukwt
uuuuuut
uutttut
uuuuuut
uuIuuut
tuuuutt
ttttsss'''))


CARA_GIGANTE = borde(spr('''
..IvvIIvvvv..
.vuuuwwwuuIt.
.vuuuwrwuuut.
vvuuuwwwuuuts
vukkkuuukkkts
vukwkuuukwkts
vuuuuutuuuuts
vuIuutttuuuts
vutkkkkkkktts
vutvkvkvkvtts
vuttttttttsts
.ttsssssssss.'''))


def templo(L, cosas):
    """templo hundido: murallas, agua, la cara gigante y el Guardián"""
    x0, y0, x1, y1 = 97, 20, 143, 61
    S, T, U, V = PAL['s'], PAL['t'], PAL['u'], PAL['v']
    # agua y losas
    rect(L, 99, 26, 141, 58, AGUA[1])
    for y in range(27, 58):
        for x in range(100, 141):
            i, j = (x - 100) % 6, (y - 27) % 5
            esquina = (x < 107 or x > 133) and (y < 33 or y > 51)
            if i < 5 and j < 4 and not esquina:
                c = U
                if j == 0 or i == 0:
                    c = V
                if j == 3:
                    c = T
                L[y, x, :3] = c
            elif not esquina and j == 4:
                L[y, x, :3] = AGUA[0]
    rect(L, 99, 26, 141, 26, AGUA[0])
    # calzada del centro y plaza del jefe
    rect(L, 117, 44, 123, 60, U); rect(L, 117, 44, 117, 60, V); rect(L, 123, 44, 123, 60, T)
    for y in range(46, 60, 3):
        rect(L, 118, y, 122, y, T)
    rect(L, 106, 29, 134, 49, AGUA[1]); rect(L, 106, 29, 134, 29, AGUA[0]); rect(L, 106, 29, 106, 49, AGUA[0])
    rect(L, 108, 31, 132, 47, S); rect(L, 108, 31, 131, 46, V); rect(L, 109, 32, 131, 46, T)
    rect(L, 110, 33, 130, 45, hx('8a6840'))
    for (x, y) in ((110, 33), (130, 33), (110, 45), (130, 45)):
        punto(L, x, y, PAL['w'])
    for x in range(113, 129, 3):
        punto(L, x, 33, PAL['r']); punto(L, x, 45, PAL['r'])
    rect(L, 117, 47, 123, 50, U); rect(L, 117, 47, 117, 50, V); rect(L, 123, 47, 123, 50, T)
    # murallas
    piedra_bloques(L, x0, y0, x1, 26, (S, T, U), alto=3, largo=6, sem=2, musgo=0.07, signos=0.03)
    rect(L, x0, y0 - 1, x1, y0 - 1, V)
    for xa in (x0, x1 - 2):
        rect(L, xa, 26, xa + 2, y1, U); rect(L, xa, 26, xa, y1, V); rect(L, xa + 2, 26, xa + 2, y1, T)
        for y in range(28, y1, 4):
            rect(L, xa, y, xa + 2, y, T)
    piedra_bloques(L, x0, 58, x1, y1, (S, T, U), alto=2, largo=5, sem=4, musgo=0.08)
    rect(L, x0, 57, x1, 57, V)
    rect(L, 117, 57, 123, y1, U); rect(L, 116, 57, 116, y1, S); rect(L, 124, 57, 124, y1, S)
    rect(L, 117, 57, 123, 57, hx('e8cc90'))
    # palmitas y lirios en las pozas
    for (x, y) in ((102, 29), (137, 30), (103, 54), (136, 55)):
        punto(L, x, y, PAL['I']); punto(L, x + 1, y, PAL['H']); punto(L, x + 2, y + 1, PAL['9'])
    t = torre_cara()
    for (x, y) in ((100, 27), (140, 27)):
        cosas.append((y, t, x, y, 'cb', False))
    for (x, y) in ((100, 62), (140, 62)):
        cosas.append((y + 30, t, x, y, 'cb', True))
    cosas.append((28, CARA_GIGANTE, 120, 28, 'cb', False))
    cosas.append((46, J_PIEDRA, 120, 45, 'cb', True, 'JefePiedra'))
    # pebeteros junto a la cara
    for x in (110, 130):
        cosas.append((29, borde(spr('h.h\nhhh\n.t.')), x, 28, 'cb', False))
        ANIMA.append(('fuego', x, 24, 1))


def tumba(L, cosas):
    x0, y0, x1, y1 = 24, 95, 63, 135
    M, N, O, P = PAL['m'], PAL['n'], PAL['o'], PAL['p']
    rect(L, x0, y0, x1, y1, N)
    # piso
    rect(L, 27, 103, 60, 132, hx('a07848'))
    for y in range(103, 133):
        for x in range(27, 61):
            if (y - 103) % 5 == 4 or (x - 27 + ((y - 103) // 5) * 3) % 7 == 6:
                L[y, x, :3] = hx('84603c')
            elif azar(x // 2, y, 101) > 0.9:
                L[y, x, :3] = PAL['t']
    rect(L, 27, 103, 60, 103, PAL['s']); rect(L, 27, 103, 27, 132, PAL['t'])
    # muro del fondo, de frente, con filo de oro
    piedra_bloques(L, x0, y0, x1, 102, (M, N, O), alto=3, largo=6, sem=11)
    rect(L, x0, y0, x1, y0, PAL['i']); rect(L, x0, y0 + 1, x1, y0 + 1, PAL['h'])
    for x in range(x0 + 3, x1 - 1, 5):
        punto(L, x, 98, PAL['i']); punto(L, x + 1, 98, PAL['h']); punto(L, x, 99, PAL['h'])
    # muros de lado y de enfrente
    rect(L, x0, 102, x0 + 2, y1, O); rect(L, x0, 102, x0, y1, P); rect(L, x0 + 2, 103, x0 + 2, y1, M)
    rect(L, x1 - 2, 102, x1, y1, O); rect(L, x1 - 2, 102, x1 - 2, y1, P); rect(L, x1, 102, x1, y1, M)
    rect(L, x0, y1 - 2, x1, y1, N); rect(L, x0, y1 - 2, x1, y1 - 2, P); rect(L, x0, y1, x1, y1, M)
    for x in range(x0 + 2, x1, 4):
        punto(L, x, y1 - 1, M)
    # alfombra azul hasta la puerta
    rect(L, 45, 113, 69, 117, PAL['M']); rect(L, 45, 113, 69, 113, PAL['i']); rect(L, 45, 117, 69, 117, PAL['h'])
    for x in range(47, 69, 4):
        punto(L, x, 115, PAL['N'])
    # tarima del faraón
    rect(L, 31, 111, 49, 119, PAL['h']); rect(L, 32, 110, 48, 120, PAL['h'])
    rect(L, 32, 111, 48, 119, PAL['L']); rect(L, 33, 112, 47, 118, PAL['M'])
    rect(L, 32, 111, 48, 111, PAL['i'])
    # montones de oro y vasijas
    oro = spr('''
..j..
.iji.
hiihg''')
    for (x, y) in ((30, 107), (57, 107), (57, 130), (52, 124), (35, 128)):
        cosas.append((y, oro, x, y, 'cb', True))
    col = borde(spr('''
iji
vut
vut
vut
vut
hhg'''))
    for (x, y) in ((29, 124), (58, 124), (53, 109)):
        cosas.append((y, col, x, y, 'cb', True))
    cosas.append((119, J_FARAON, 40, 117, 'cb', True, 'JefeFaraon'))
    # la puerta en el acantilado
    rect(L, 64, 111, 69, 119, PAL['n']); rect(L, 64, 110, 69, 110, PAL['i']); rect(L, 64, 111, 69, 111, PAL['h'])
    rect(L, 64, 112, 69, 112, PAL['m']); rect(L, 64, 118, 69, 118, PAL['m']); rect(L, 64, 119, 69, 119, PAL['h'])
    rect(L, 64, 113, 69, 117, PAL['M']); rect(L, 64, 113, 69, 113, PAL['i']); rect(L, 64, 117, 69, 117, PAL['h'])
    for y in (109, 121):
        cosas.append((y, borde(spr('h.h\nhhh')), 71, y, 'cb', False))
        ANIMA.append(('fuego', 71, y - 3, 0))


def fortaleza(L, cosas):
    x0, y0, x1, y1 = 177, 95, 216, 135
    K, E, F = PAL['K'], PAL['e'], PAL['f']
    rect(L, x0, y0, x1, y1, K)
    # lava
    rect(L, 180, 103, 213, 132, LAVA[1])
    ANIMA.append(('lava', 180, 103, (213, 132)))
    # isla del centro
    for y in range(104, 127):
        r = min(y - 104, 126 - y)
        q = max(0, 3 - r)
        rect(L, 186 + q, y, 207 - q, y, E)
    for y in range(105, 124):
        r = min(y - 105, 123 - y)
        q = max(0, 3 - r)
        rect(L, 187 + q, y, 206 - q, y, F)
    rect(L, 189, 105, 204, 105, hx('8a84a8'))
    rect(L, 187, 124, 206, 126, PAL['O'])
    for x in range(189, 206, 4):
        punto(L, x, 109, E); punto(L, x + 2, 113, E); punto(L, x, 117, E); punto(L, x + 2, 121, E)
    rect(L, 193, 110, 200, 118, PAL['P']); rect(L, 194, 111, 199, 117, PAL['Q']); rect(L, 196, 113, 197, 115, PAL['i'])
    # puente desde la puerta
    rect(L, 170, 113, 187, 117, PAL['o']); rect(L, 170, 113, 187, 113, PAL['n']); rect(L, 170, 117, 187, 117, PAL['m'])
    for x in range(171, 187, 3):
        rect(L, x, 114, x, 116, PAL['n'])
    # muro del fondo con almenas y estandartes
    piedra_bloques(L, x0, y0, x1, 102, (K, E, F), alto=3, largo=6, sem=13)
    for x in range(x0, x1 + 1, 4):
        rect(L, x, y0 - 2, x + 1, y0 - 1, E); punto(L, x, y0 - 2, F)
    rect(L, x0, 102, x0 + 2, y1, E); rect(L, x0, 102, x0, y1, F); rect(L, x0 + 2, 103, x0 + 2, y1, K)
    rect(L, x1 - 2, 102, x1, y1, E); rect(L, x1 - 2, 102, x1 - 2, y1, F); rect(L, x1, 102, x1, y1, K)
    rect(L, x0, y1 - 2, x1, y1, E); rect(L, x0, y1 - 2, x1, y1 - 2, F); rect(L, x0, y1, x1, y1, K)
    rect(L, x0, 113, x0 + 2, 117, PAL['o']); rect(L, x0, 113, x0 + 2, 113, PAL['n']); rect(L, x0, 117, x0 + 2, 117, PAL['m'])
    for x in (184, 197, 210):
        ANIMA.append(('estandarte', x, 96, 0))
    torre = borde(spr('''
f.f.f
fffee
feeeK
fEFeK
feeeK
feeKK
eeKKK'''))
    for (x, y) in ((179, 101), (214, 101)):
        cosas.append((y, torre, x, y, 'cb', False))
    for (x, y) in ((179, 136), (214, 136)):
        cosas.append((y + 30, torre, x, y, 'cb', True))
    cosas.append((119, J_GUERRA, 197, 117, 'cb', True, 'JefeGuerra'))
    # la puerta en el acantilado: arco oscuro con estandartes y antorchas
    rect(L, 170, 110, 176, 111, K); rect(L, 170, 119, 176, 120, K)
    rect(L, 170, 110, 176, 110, F)
    for y in (109, 123):
        cosas.append((y, borde(spr('e.e\neee')), 168, y, 'cb', False))
        ANIMA.append(('fuego', 168, y - 3, 2))
    ANIMA.append(('estandarte', 172, 104, 1)); ANIMA.append(('estandarte', 172, 121, 1))


def elipse(L, cx, cy, rx, ry, c, r0=0.0):
    y0, y1 = int(cy - ry - 1), int(cy + ry + 2)
    x0, x1 = int(cx - rx - 1), int(cx + rx + 2)
    for y in range(max(0, y0), min(L.shape[0], y1)):
        for x in range(max(0, x0), min(L.shape[1], x1)):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if r0 * r0 <= d <= 1.0:
                L[y, x, :3] = c


# ------------------------------------------------------------------ el refugio
ALTAR = borde(spr('''
....W....
...WVQ...
...VVQ...
..WVQQP..
..VVQPP..
...VQP...
.cdQPcb..
cddccbba.
.cbbbba..''')[:, :8])
FORJA = borde(spr('''
....ccd....
....cbb....
....cdb....
...cddcb...
...cdccb...
..cddcccb..
..cdkkkcb..
..cdkFEkb.a
..cckEYkbaa
..cbkkkkb.a
.cbbbbbbbaa'''))
ESTATUA = borde(spr('''
.cd.
cddb
cddb
.cb.
cddb
cdhb
cddb
vuut
ttts'''))
ARCO = borde(spr('''
.HIIHIIIIHIH.
HIJIIHIIJIIHG
nopoowwwooonm
nopkkkkkkkonm
nok.......knm
nok.......knm
now.......wnm
nok.......knm
nok.......knm'''))
PEBETERO = borde(spr('''
h.h
hih
.t.
.s.'''))
PILAR = borde(spr('''
HIH
vut
uwt
uut
uwt
tts'''))
ARBOLITO = spr('''
..HII..
.HIJJH.
HIJIIHG
HIIIHHG
GHIHHGG
.GGHGG.
...n...
...m...''', {'H': hx('4cac40'), 'I': hx('98e058'), 'G': hx('2a7438')})
ARBUSTO = spr('''
.II.
IJIH
HIHG''', {'H': hx('4cac40'), 'I': hx('98e058'), 'G': hx('2a7438')})


# El pueblo del refugio y sus afueras salen de los planos del juego (un cuadro del plano = un pixel del mapa).
def _plano(texto):
    m = re.search(r'Plano = \{\s*x0 = (-?\d+), z0 = (-?\d+),\s*filas = \{(.*?)\n\t*\},?\s*\}', texto, re.S)
    return re.findall(r'"([^"]*)"', m[3])


_aldea, _afueras = lee('shared/Aldea.luau'), lee('shared/Afueras.luau')
ALDEA = _plano(_aldea)          # empieza en el pixel (98, 160)
AFUERAS = _plano(_afueras)      # empieza en el pixel (70, 160)
AF_COSAS = [(n, 120 + float(x) / 4, 180 + float(z) / 4) for n, x, z in re.findall(r'\{ "(\w+)", (-?[\d.]+), (-?[\d.]+), -?[\d.]+, [\d.]+ \}', _afueras)]
ESTELAS = [(120 + float(x) / 4, 180 + float(z) / 4) for x, z in
           re.findall(r'\{ (-?[\d.]+), (-?[\d.]+) \}', re.search(r'Afueras\.Estelas = \{(.*?)\}\n', _afueras, re.S)[1])]
CAMPOS = [(180 + float(z0) / 4, 180 + float(z1) / 4, q) for z0, z1, q in re.findall(r'z0 = (-?[\d.]+), x1 = -?[\d.]+, z1 = (-?[\d.]+), que = "(\w+)"', _afueras)]
PRACTICA = [(q, 120 + float(x) / 4, 180 + float(z) / 4) for q, x, z in re.findall(r'que = "(\w+)", x = (-?[\d.]+), z = (-?[\d.]+), giro = -?[\d.]+, alto', _aldea)]
ANIMALES = [(q, 120 + float(x) / 4, 180 + float(z) / 4) for q, x, z in re.findall(r'que = "(\w+)", x = (-?[\d.]+), z = (-?[\d.]+), giro = -?[\d.]+, talla', _aldea)]
FRANJA = (70, 160, 170, 215)    # lo único que pinta el refugio: x de 70 a 169, y de 160 a 214
COLOR_SELLO = [hx(c) for c in ('2bf0e0', 'ffe9a0', 'ffb629', 'ff8a1e', 'ff4a3a', 'ff6a14', '3fa8ff', '6bffb8')]     # Config.Sellos, en su orden
_V = {'H': hx('4cac40'), 'I': hx('98e058'), 'G': hx('2a7438')}
ARBOL_CHICO = spr("""
.HIH.
HIJIH
HIIHG
GHHGG
..n..""", _V)
PALMITA = spr("""
I.H.I
.IHI.
H.n.G
..n..
..m..""", _V)
CASA_PAJA = borde(spr("""
..hih..
.hijih.
hiihihg
ggggggg
.BEBnC.
.BBBnC."""))
CASA_TORRE = borde(spr("""
...T...
..TUS..
.TTSSR.
TTUSSRR
.vuuut.
.vEEut.
.vuuut.
TTUSSRR
.vuuut.
.vunut.
.vunut."""))
CASA_AZUL = borde(spr("""
.XNNNM.
XNNNNML
NMMMMLL
XNNNNML
NMMMMLL
XNNNNML
LLLLLLL
.BEBnC.
.BBBnC."""))
TROJE = borde(spr("""
..hih..
.hijih.
hiihihg
.ggggg.
.onnom.
.onnom."""))
ESTELA = spr("""
cdb
cZb
cZb
kkk""")
COLOSO_CAIDO = borde(spr("""
.IccddH..
cdddddcb.
cdkwwdcbb
cdkwwdcba
cddddccb.
.cHbbbI.."""))
COLOSO_MANO = borde(spr("""
c.c.c
cdccb
.cbb."""))
FUENTE = borde(spr("""
.cdc.
cwwwb
cwwwb
.bbb."""))
POZO = borde(spr("""
nnn
cLb
cbb"""))
TABLERO = borde(spr("""
BvB
vBB
n.n"""))
MUNECO = borde(spr("""
.i
ih
hg
.n"""))
DIANA = borde(spr("""
ZZZ
ZSZ
ZZZ"""))
CAPIBARA = spr("""
.oo.
ooon
m..m""")
_LL = {'Z': hx('fff4dc'), 'B': hx('e8d4a8'), 'C': hx('7a5a3c')}
LLAMA_A = [spr(a_, _LL) for a_ in ("""
Z..
ZBB
.BB
.C.C""", """
Z..
ZBB
.BB
.CC.""", """
Z..
ZBB
.BB
.C.C""", """
Z..
ZBB
.BB
C..C""")]
VECINO = [spr('a\nb\nb', {'a': hx('f0c090'), 'b': PAL[c_]}) for c_ in 'QTr']
PALO = borde(spr("""
op
on
om"""))
CARRETA = borde(spr("""
oppo
nkok"""))
PLATANO = spr("""
IHI
GHE
.n.""", dict(_V, E=PAL['E'], n=PAL['n']))
RCOSAS = []     # lo del refugio se pinta al final, y sólo dentro de su franja


def letra_refugio(x, y):
    """qué hay en el suelo de la franja: la letra del plano de la aldea o del de las afueras"""
    if 98 <= x < 98 + len(ALDEA[0]) and 160 <= y < 160 + len(ALDEA):
        return ALDEA[y - 160][x - 98]
    f = AFUERAS[y - 160] if 0 <= y - 160 < len(AFUERAS) else ''
    return f[x - 70] if 0 <= x - 70 < len(f) else ' '


def suelo_refugio(L):
    x0, y0, x1, y1 = FRANJA
    V = {(x, y): letra_refugio(x, y) for x in range(x0 - 1, x1 + 1) for y in range(y0 - 1, y1 + 1)}
    quemado = [(x, y) for (x, y), c in V.items() if c == 'q']
    for y in range(y0, y1):
        campo = next((i for i, (a, b, q) in enumerate(CAMPOS) if a - 0.5 <= y <= b + 0.5), 0)
        for x in range(x0, x1):
            ch = V[(x, y)]
            if ch == ' ':
                continue
            ab, de, ar = V[(x, y + 1)], V[(x + 1, y)], V[(x, y - 1)]
            if ch == 'p':
                c = hx('6cc244')
                if azar(x // 2, y, 7) > 0.93:
                    c = hx('84d24c')
                elif azar(x // 2, y, 8) > 0.965:
                    c = hx('58ae3c')
                if y >= 204:        # el pasto se seca hacia la frontera
                    d = min([abs(x - a) + abs(y - b) for a, b in quemado if abs(x - a) < 4 and abs(y - b) < 4] or [9])
                    if d <= 1:
                        c = hx('8a7a3c')
                    elif d <= 3:
                        c = hx('86a83c') if (x + y) % 2 else hx('7c9838')
            elif ch == '.':
                c = hx('ecdcb0')
                if (y - 160) % 4 == 3 or (x - 98 + ((y - 160) // 4) * 3) % 6 == 5:
                    c = hx('d4c090')
                elif azar(x // 3, y // 2, 41) > 0.9:
                    c = hx('f8ecc8')
                if ar == 'p':
                    c = hx('fff6d8')
                if ab == 'p' or de == 'p':
                    c = hx('b09860')
            elif ch == 'c':
                c = hx('d8c08c')
                if V[(x - 1, y)] not in 'c ' or de not in 'c ' or (ar not in 'c .' and ar != ' '):
                    c = hx('a88c5c')
                elif (x + 2 * y) % 5 == 0:
                    c = hx('b8a070')
                elif azar(x, y, 61) > 0.8:
                    c = hx('f0deb0')
            elif ch == 't':
                c = TIERRA[2]
                if ab == 'p':
                    c = TIERRA[1]
                elif azar(x // 2, y, 21) > 0.8:
                    c = TIERRA[3]
            elif ch == 'a':
                c = ARENA[2]
                if ab not in 'a' or de not in 'a':
                    c = ARENA[0]
                elif azar(x // 2, y, 22) > 0.85:
                    c = ARENA[1]
                elif azar(x // 2, y, 23) > 0.9:
                    c = ARENA[3]
            elif ch == 's':
                que = CAMPOS[campo][2] if CAMPOS else ''
                fila = y - int(round(CAMPOS[campo][0]))
                if fila % 2 == 1:
                    c = hx('5c3a22') if (x + fila) % 4 else hx('74502e')
                else:
                    a_, b_ = {'FlorA': ('ffc828', 'fff09a'), 'Junco': ('b07838', 'e0b070')}.get(que, ('3f7cf0', 'a8d4ff'))
                    luz = (x + fila) % 3 == 0
                    c = hx(b_) if luz else hx(a_)
                    if luz and que == 'FlorB':
                        ANIMA.append(('brillo_azul', x, y, (x * 3 + y) % 4))
                if ab != 's':
                    c = hx('3e2616')
            else:   # quemado
                c = QUEM[1]
                if azar(x // 3, y // 2, 51) > 0.7:
                    c = QUEM[0]
                elif azar(x // 2, y, 52) > 0.9:
                    c = QUEM[2]
                if ar == 'p':
                    c = hx('5a4a34')
                if azar(x, y, 53) > 0.975 and y < 213:
                    ANIMA.append(('ascua', x, y, int(azar(x, y, 54) * 4)))
            L[y, x, :3] = c
        for x in (70, 71):      # la sombra del acantilado
            L[y, x, :3] = oscurece(L[y, x, :3], 0.78 if x == 70 else 0.9)


def refugio(L, cosas):
    lug = D['lugares']
    suelo_refugio(L)
    # lo de siempre, en su lugar: altar, forja, estatua y los dos arcos
    cosas.append((lug['altar'][1] + 5, ALTAR, lug['altar'][0] + 1, lug['altar'][1] + 5, 'cb', True, 'Altar'))
    cosas.append((lug['forja'][1] + 6, FORJA, lug['forja'][0], lug['forja'][1] + 6, 'cb', True, 'Forja'))
    ANIMA.append(('humo', lug['forja'][0], lug['forja'][1] - 7, 0))
    ANIMA.append(('brasa', lug['forja'][0], lug['forja'][1] + 3, 0))
    cosas.append((lug['estatua'][1] + 5, ESTATUA, lug['estatua'][0] - 3, lug['estatua'][1] + 5, 'cb', True))
    for n in ('arco_norte', 'arco_sur'):
        cosas.append((lug[n][1] + 3, ARCO, 120, lug[n][1] + 3, 'cb', True))
    # lo que asoma por arriba de la franja se queda como estaba (dos columnas de la ruina y un arbusto)
    for (x, y) in ((100, 164), (140, 164)):
        cosas.append((y, PILAR, x, y, 'cb', True))
    pts = []
    for n in range(400):
        x = 72 + int(azar(n, 1, 111) * 96); y = 164 + int(azar(n, 2, 112) * 49)
        if (96 < x < 144 and y < 203) or abs(x - 120) < 6 or (x < 98 and 170 < y < 190):
            continue
        if any(abs(x - a) < 8 and abs(y - b) < 7 for a, b in pts):
            continue
        if (x > 146 and y < 168) or (x < 94 and y < 166):
            continue
        pts.append((x, y))
    for i, (x, y) in enumerate(pts):
        if y < 163 and i % 3 == 0:
            cosas.append((y, ARBUSTO, x, y, 'cb', True))
        elif y < 168 and i % 3 == 1:
            cosas.append((y, ARBOLITO if i % 2 else espejo(ARBOLITO), x, y, 'cb', True))
    R = RCOSAS
    ocupado = []
    def pone(s, x, y, sombra=True, guarda=True):
        """con la base en (x, y); nada se sale de la franja por arriba"""
        y = max(y, FRANJA[1] + s.shape[0] - 1)
        R.append((y, s, x, y, 'cb', sombra))
        if guarda:
            ocupado.append((x - s.shape[1] / 2 - 1, y - s.shape[0] - 1, x + s.shape[1] / 2 + 1, y + 1))
    # donde apareces: un ruedo turquesa en el piso
    cx, cy = lug['aparicion']
    for dx, dy, c in ((-2, -1, 'r'), (-1, -2, 'r'), (0, -2, 'w'), (1, -2, 'r'), (2, -1, 'r'), (-3, 0, 'r'), (3, 0, 'r'),
                      (-2, 1, 'q'), (-1, 2, 'q'), (0, 2, 'q'), (1, 2, 'q'), (2, 1, 'q'), (0, 0, 'w')):
        punto(L, cx + dx, cy + dy, PAL[c])
    # las tres casas: paja, torre de teja y la larga de teja azul
    pone(CASA_PAJA, 100, 194); pone(CASA_TORRE, 108, 200); pone(CASA_AZUL, 139, 193)
    ANIMA.append(('humito', 102, 186, 0))
    for (x, y) in ((99, 192), (107, 194), (108, 194), (138, 191)):
        ANIMA.append(('ventana', x, y, (x + y) % 4))
    # el mercado: cuatro toldos rayados a los lados de la calzada norte, y sus guirnaldas
    for (x, y, a_, b_) in ((115, 168, 'T', 'R'), (125, 168, 'N', 'M'), (115, 173, 'E', 'h'), (125, 173, 'I', 'G')):
        pone(borde(spr('aZaZa\naZaZa\nbCbCb\nn...n', {'a': PAL[a_], 'b': PAL[b_]})), x, y)
    for y in (166, 171):
        for x, c in ((119, 'T'), (120, 'E'), (121, 'w')):
            punto(L, x, y + (1 if x == 120 else 0), PAL[c])
    # el estanque con sus capibaras
    elipse(L, 106, 168.5, 5.7, 3.8, PAL['c']); elipse(L, 106, 169, 5.7, 3.6, PAL['a'])
    elipse(L, 106, 168.5, 4.8, 2.9, AGUA[1]); elipse(L, 105.5, 168, 3.4, 1.6, AGUA[2])
    punto(L, 109, 170, PAL['I']); punto(L, 110, 169, PAL['I']); punto(L, 109, 169, PAL['9'])
    for i, (x, y) in enumerate(((104, 167), (107, 168), (103, 169), (106, 170))):
        ANIMA.append(('brillo', x, y, i))
    ocupado.append((99, 163, 112, 173))
    pone(CAPIBARA, 109, 174, True, False); pone(espejo(CAPIBARA), 102, 174, True, False)
    # la fuente, el pozo, el tablero del mapa y la fogata
    pone(FUENTE, 131, 194)
    ANIMA.append(('chorro', 131, 190, 0))
    pone(POZO, 114, 200); pone(TABLERO, 129, 188)
    pone(spr('n.n\nmnm'), 109, 189, False)
    ANIMA.append(('fuego', 109, 188, 2))
    # el patio de práctica: muñecos de paja ladeados y dianas
    for i, (q, x, y) in enumerate(PRACTICA):
        if q == 'Muneco':
            pone(MUNECO if i % 2 else espejo(MUNECO), round(x), round(y) + 2)
        else:
            pone(DIANA, round(x) - 1, round(y) + 2)
    # la avenida de las ocho estelas: de dos en dos desde el refugio, cada una con el color de su jefe
    for i in range(len(ESTELAS)):
        s = ESTELA.copy()
        s[1:3, 1, :3] = COLOR_SELLO[i % 8]
        pone(s, 97 - (i // 2) * 4, 171 if i % 2 == 0 else 191)     # más separadas que de verdad (2.5), para que se lean sueltas
    ocupado += [(82, 166, 100, 173), (82, 186, 100, 193), (74, 171, 90, 188)]
    # el coloso caído: la cabeza con su ojo turquesa y la mano
    pone(COLOSO_CAIDO, 80, 201); pone(COLOSO_MANO, 90, 198)
    # las huertas: cerca, platanar, troje, carreta, costales y la llama
    for (a_, b_, q) in CAMPOS:
        for y in range(int(a_), int(b_) + 2):
            punto(L, 147, y, PAL['p'] if y % 2 else PAL['m'])
        ocupado.append((145, a_ - 1, 158, b_ + 2))
    ANIMA.append(('cuadros', 151, 199, LLAMA_A))
    ocupado.append((147, 194, 155, 200))
    ocupado.append((112, 182, 128, 198))    # la flecha del jugador
    for (n, x, y) in AF_COSAS:
        xi, yi = int(round(x)), int(round(y))
        if not (FRANJA[0] <= xi < FRANJA[2] and FRANJA[1] <= yi < FRANJA[3]):
            continue
        if n == 'Platanera':
            pone(PLATANO, xi, yi + 1, False)
        elif n == 'CasaA':
            pone(TROJE, xi, yi + 3)
        elif n == 'Carreta':
            pone(CARRETA, xi, yi + 1)
        elif n == 'Costales':
            pone(spr('BC\nBB'), xi + 1, yi + 2)
        elif n == 'Empalizada':
            pone(PALO, xi, yi + 1, True, False); pone(PALO, xi + 1, yi + 1, True, False)
        elif n == 'CraneoBestia':
            pone(spr('BBB\nkBk\n.C.'), xi, yi + 1, False)
    for (n, x, y) in AF_COSAS:
        xi, yi = int(round(x)), int(round(y))
        if not (FRANJA[0] + 2 <= xi < FRANJA[2] - 2 and FRANJA[1] <= yi < FRANJA[3]):
            continue
        if n in ('ArbolSeco', 'ArbolMuerto'):
            pone(ARBOL['ArbolSeco'], xi, min(yi + 1, 210), False)
        elif n.startswith('Penasco'):
            pone(ROCA_S[n], xi, yi + 1)
        elif n.startswith('Arbol') or n == 'Palmera':
            s = PALMITA if n == 'Palmera' else (ARBOLITO if n == 'ArbolA' else ARBOL_CHICO)
            yb = yi + 2
            if any(x0 < xi + 3 and xi - 3 < x1 and y0 < yb and yb - s.shape[0] < y1 for x0, y0, x1, y1 in ocupado):
                continue
            pone(s if xi % 2 else espejo(s), xi, yb)
    # unos pocos árboles dentro del pueblo
    for (x, y, s) in ((99, 168, PALMITA), (111, 164, ARBOL_CHICO), (142, 201, ARBOL_CHICO), (128, 201, ARBOL_CHICO), (103, 203, ARBOL_CHICO)):
        pone(s, x, y)
    # un vecino que va por la calzada
    ANIMA.append(('vecino', 121, 177, 0))
    # flores sueltas en el pasto
    for n in range(90):
        x = 72 + int(azar(n, 1, 311) * 96); y = 163 + int(azar(n, 2, 312) * 40)
        if n % 3 == 0 and all(letra_refugio(x + dx, y + dy) == 'p' for dx in (-1, 0, 1) for dy in (0, 1)):
            punto(L, x, y, (PAL['9'], PAL['E'], PAL['Z'], PAL['T'])[n % 4]); punto(L, x, y + 1, hx('4cac40'))


def refugio_despues(L):
    """pinta lo del refugio encima de todo, pero sólo dentro de su franja"""
    x0, y0, x1, y1 = FRANJA
    M = L.copy()
    for c in sorted(RCOSAS, key=lambda c: c[0]):
        pon(M, c[1], c[2], c[3], c[4], c[5])
    L[y0:y1, x0:x1] = M[y0:y1, x0:x1]


# ------------------------------------------------------------------ la zona roja: el campo de batalla de los gigantes
CENIZA = [hx(c) for c in ('4a3f50', '554959', '605464', '6c6070', '796d7d', '867a8a', '94889a', '9e92a2')]
CARA = [hx(c) for c in ('382c40', '2a2032', '1e1526')]      # los cortes de las lomas, que miran al sur
COSTRA = [hx(c) for c in ('3a1c22', '5e2420', 'a83c1c')]
SUELOS_ROJOS = {     # letra de RojaDatos: (letra de MAT, sombra, base, luz)
    'c': ('c', hx('4c3e4a'), hx('81707a'), hx('9a8a92')),      # la calzada
    'l': ('O', hx('4e4250'), hx('887a82'), hx('a69a9e')),      # losas viejas
    'h': ('H', hx('6e5c58'), hx('a6927e'), hx('cdbb9e')),      # hueso molido
    'r': ('R', hx('4e2228'), hx('85402f'), hx('a65a40')),      # tierra roja
    'v': ('V', hx('2e1e48'), hx('54397a'), hx('7450a0')),      # veneno
    'F': ('Y', hx('3e3038'), hx('6a5458'), hx('83696a')),      # el patio de un fortín
}
def suelo_rojo(L):
    """la ceniza en escalones, los suelos de cada rincón y el río de lava, cuadrito por cuadrito de RojaDatos"""
    yy, xx = np.mgrid[0:H, 0:W]
    z = MAT == 'z'
    for h in range(8):
        L[z & (ALT == h), :3] = CENIZA[h]
        L[z & (ALT == h) & (azar(xx // 2, yy, 52) > 0.95), :3] = CENIZA[min(7, h + 1)]
        L[z & (ALT == h) & (azar(xx // 3, yy // 2, 51) > 0.93), :3] = CENIZA[h - 1] if h else hx('41374a')
    for letra, (m_, osc, base, luz) in SUELOS_ROJOS.items():
        m = MAT == m_
        L[m, :3] = base
        L[m & (azar(xx // 2, yy, 53) > 0.84), :3] = luz
        L[m & (azar(xx // 2, yy, 54) > 0.88), :3] = osc
        if m_ in 'cOY':     # losas: su junta
            L[m & (yy % 3 == 2) & (azar(xx // 3, yy, 55) > 0.35), :3] = osc
        else:               # se deshace en la orilla
            fuera = m & (~np.roll(m, -1, 0) | ~np.roll(m, -1, 1))
            L[fuera, :3] = osc
    k = MAT == 'K'
    L[k, :3] = COSTRA[1]
    L[k & (azar(xx, yy, 56) > 0.72), :3] = COSTRA[2]
    L[k & (azar(xx, yy, 57) > 0.72), :3] = COSTRA[0]
    # la lava: oscura bajo la orilla del norte, encendida en la del sur
    w = MAT == '^'
    L[w, :3] = LAVA[1]
    L[w & ~np.roll(w, 1, 0), :3] = LAVA[0]
    L[w & ~np.roll(w, 1, 1) & np.roll(w, 1, 0), :3] = LAVA[0]
    L[w & ~np.roll(w, -1, 0), :3] = LAVA[2]
    # los escalones de ceniza: cara al sur, luz en la orilla de arriba y a la izquierda, sombra a la derecha
    alto = lambda y, x: ALT[y, x] if 215 <= y < 295 and 70 <= x < 170 else 0
    for y in range(215, 295):
        for x in range(70, 170):
            h = alto(y, x)
            if not h:
                continue
            h2 = alto(y + 1, x) if y < 294 else h
            if h > h2:
                d = min(3, h - h2 + 1)
                for i in range(1, d + 1):
                    if y + i < 295 and MAT[y + i, x] not in '^ ' and alto(y + i, x) < h:
                        L[y + i, x, :3] = CARA[0 if i == 1 else 1 if i < d else 2]
                L[y, x, :3] = CENIZA[min(7, h + 2)] if MAT[y, x] == 'z' else SUELOS_ROJOS['F'][3]
            if x < 169 and alto(y, x + 1) < h and MAT[y, x + 1] in 'zK':
                L[y, x + 1, :3] = CARA[0]
            if x > 70 and alto(y, x - 1) < h and MAT[y, x] == 'z':
                L[y, x, :3] = CENIZA[min(7, h + 1)]
    # senderos de losa sobre la ceniza
    for (x, y) in D['roja']['senderos']:
        xi, yi = int(round(x)), int(round(y))
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            X, Y = xi + dx, yi + dy
            if 70 <= X < 170 and 215 <= Y < 295 and MAT[Y, X] == 'z' and ALT[Y, X] == 0:
                L[Y, X, :3] = hx('8c7e88') if dy == 0 else hx('3e3344')
    # costras que flotan
    for (q, x, y) in D['roja']['costras']:
        xi, yi = int(round(x)), int(round(y))
        for dx, dy, c in ((0, 0, hx('6a4038')), (1, 0, hx('52302e')), (0, 1, hx('341c22')), (1, 1, hx('2a161c'))):
            if MAT[yi + dy, xi + dx] == '^':
                L[yi + dy, xi + dx, :3] = c
    # los puentes de piedra: uno de norte a sur y otro de oriente a poniente
    for (cx, cy, acostado) in ((120, 230.5, False), (90.5, 255, True)):
        a0, a1 = (int(cy - 5), int(cy + 6)) if not acostado else (int(cx - 5), int(cx + 6))
        b0 = int(cx - 3) if not acostado else int(cy - 2)
        for a in range(a0, a1 + 1):
            for b in range(6):
                c = (PAL['f'], hx('9a8a92'), hx('b4a6aa'), hx('b4a6aa'), hx('9a8a92'), PAL['K'])[b]
                if b in (0, 5) and (a - a0) % 4 == 1:
                    c = PAL['c'] if b == 0 else PAL['e']
                elif b not in (0, 5) and a % 3 == 0:
                    c = hx('7a6a74')
                L[(a, b0 + b) if not acostado else (b0 + b, a)][:3] = c
            for b in (-1, 6):   # su contorno
                L[(a, b0 + b) if not acostado else (b0 + b, a)][:3] = CONT


FUERTE = '''
c.c.c.....c.c.c
fffff.c.c.fffff
fcffeffffffcffe
eSeeefeeefeeSee
eSfeeeKKKeefSee
eeeefKKKKKfeeee
eKeeeKKKKKeeeKe
KeeeeKKKKKeeeeK'''
COLMILLOS = spr('''
..BBB
.BBC.
BBC..
BC...
oh...
fFe..
eeK..''')
COLMILLOS = borde(np.concatenate([COLMILLOS, np.zeros((7, 3, 4), np.uint8), espejo(COLMILLOS)], 1))
G_ESPADA = borde(spr('''
.hii....
.iwgw...
..nm....
..Snh...
i.hiihg.
.ghhhg..
..dcb...
..dwcb..
...dcb..
...dwcb.
.ffdcbe.
ffeffeeK'''))
G_LANZA = borde(spr('''
......i.
.....ihg
..SSSno.
.STThno.
..SSTn..
.STTSn..
..S.hg..
....no..
...no...
...nm...
.ffnmfe.
ffefeeeK'''))
G_YELMO = borde(spr('''
B.....TTTT....
BB...TSSSTT...
.BB.TSSRRSST..
..BoihhooRSS.B
..oohooioooSBB
.ohoooihoooRB.
.ihhhhihooohg.
.hKKKKgihooog.
.hKKKKgoihoog.
.hKKKKgooihom.
.oKKKKgmoomm..'''))
G_ESCUDO = borde(spr('''
...iihhg....
..ihoooohh..
.ihoooooo...
.hoihhhioo.h
ihokhhhkohgg
ihhwkhkwhohg
hhohhihhhohg
.hohBkkBohg.
.ghohhhhoog.
..gghhhgg...
....ggg.....'''))
G_MANO = borde(spr('''
.B.B.B...
.c.c.c.B.
.f.f.f.c.
Bfffffff.
cffwwwfe.
.efwffe..
..effee..
.hihihi..
feooeefK.'''))
G_HACHA = borde(spr('''
ih.........
gnm........
.Sno.......
.SSno......
.S..no...d.
....hno.dc.
.d...hihcb.
dcb..chhg..
dccbcwwchg.
.dcccwccb..
..dcccccb..
.f.dcccb.f.
ffeefeefeeK'''))
G_TRONO = borde(spr(sim('''
....i..i
....ihii
...hhiii
...effhf
...ewwfh
...efBKB
B.hhhhhh
CBhfffff
B.hfqqqq
CBhfqffq
.hhfqfqq
.ihfqfff
.hhfqqqq
eefffffe
ffffffff
eKeeeeee''')))
G_CARA = borde(spr('''
.ffcf.fcf.
ffffffffff
ihhhhhhhhi
fKFEfeEFKe
ffffceffff
feKKKKKKfe
BeKFEEFKeB
CeFEYYEFeC
eeFEYYEFee
eKFEYEEFKe'''))
FLECHA = borde(spr('B.B\nBSB\nBSB\n.o.\n.o.\n.n.'), hx('2a2032'))
FLECHA2 = borde(spr('.B.B.\nBSBB.\nBBSo.\n..oo.\n...n.\n...nn'), hx('2a2032'))
QUEMADO = spr('''
k...k
.k.k.
.kkF.
..k..
.Ek..
..kk.''')
BASALTO = {'BasaltoA': borde(spr('.f.\ncef\ncfe\neeK')), 'BasaltoB': borde(spr('f..\ncfe\neeK')), 'BasaltoC': borde(spr('..f..\n.fcef\nfcfec\nceffe\neeeeK'))}


def espada_puente(L):
    """la espada caída de plano sobre el río: el puño hacia el coliseo"""
    a = math.radians(-25)
    ux, uy = -math.sin(a), -math.cos(a)      # de la guarda a la punta
    cx, cy = px_de(114), py_de(250)
    tra = {}
    for i in range(-60, 60):
        t = i / 6.0
        for j in range(-8, 9):
            s_ = j / 6.0
            x, y = int(round(cx + ux * t - uy * s_)), int(round(cy + uy * t + ux * s_))
            if -8.4 <= t <= -6.2:
                c = PAL['o'] if abs(s_) < 0.7 else None
            elif -6.2 < t < -5.2:
                c = PAL['i']
            elif t >= -5.2 and t < 8.6:
                c = (PAL['d'] if s_ < -0.3 else PAL['c'] if s_ < 0.5 else PAL['b']) if abs(s_) < (1.25 if t < 7.4 else 0.6) else None
            elif t < -8.4 and t > -9.6:
                c = PAL['h'] if abs(s_) < 1.2 else None
            else:
                c = None
            if c is not None:
                tra[(x, y)] = c
    gx, gy = cx - ux * 5.7, cy - uy * 5.7
    for j in range(-3, 4):
        tra[(int(round(gx - uy * j)), int(round(gy + ux * j)))] = PAL['h'] if abs(j) < 3 else PAL['g']
    for (x, y) in list(tra):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in tra:
                punto(L, x + dx, y + dy, CONT)
    for (x, y), c in tra.items():
        punto(L, x, y, c)
    for t in (-2.5, 0.5, 3.5):       # sus letras
        punto(L, round(cx + ux * t), round(cy + uy * t), PAL['w'])


def px_de(x): return 120 + x / 4.0
def py_de(z): return 180 + z / 4.0


COLOSO = borde(spr('''
..fff..
.fcffe.
.fKKKe.
.eFKFK.
.feKee.
fffeeee
fefeeKe
ffeeeKe
KeeeeKK'''))


PILAR_ROJO = borde(spr('''
eTe
efK
eSK
efK
eeK'''))


def coliseo(L, cosas):
    cx, cy = D['lugares']['coliseo']
    K, E, F = PAL['K'], PAL['e'], PAL['f']
    elipse(L, cx, cy + 5, 22.5, 16.5, CONT)
    elipse(L, cx, cy + 4, 21.5, 15.5, hx('4a3444'))
    for x in range(int(cx) - 20, int(cx) + 21, 4):
        for y in range(int(cy) + 6, int(cy) + 20):
            if tuple(L[y, x, :3]) == tuple(hx('4a3444')):
                L[y, x, :3] = hx('32222e')
    elipse(L, cx, cy, 22.5, 16.5, CONT)
    elipse(L, cx, cy, 21.5, 15.5, hx('c09c88'))
    elipse(L, cx, cy + 0.6, 21.0, 14.9, hx('94706c'))
    elipse(L, cx, cy + 0.6, 19.0, 13.2, hx('b08878'))
    elipse(L, cx, cy + 1.2, 18.6, 12.6, hx('7a5860'))
    elipse(L, cx, cy + 1.0, 16.4, 10.8, CONT)
    elipse(L, cx, cy + 2.0, 15.4, 9.8, hx('8a5444'))
    elipse(L, cx, cy + 3.0, 15.0, 9.0, hx('a06a4c'))
    elipse(L, cx, cy + 2.5, 11.5, 6.8, LAVA[1], 0.90)
    elipse(L, cx, cy + 2.5, 6.5, 3.8, LAVA[1], 0.80)
    cy += 2
    for a in range(8):
        t = a * math.pi / 4 + 0.39
        pass
    elipse(L, cx, cy + 0.5, 3.4, 2.2, PAL['R'])
    elipse(L, cx, cy + 0.5, 2.4, 1.4, PAL['S'])
    rect(L, cx - 1, cy, cx + 1, cy + 1, PAL['T']); punto(L, cx, cy, PAL['E'])
    cy -= 2
    ANIMA.append(('coliseo', cx, cy + 3, 0))
    # entradas
    rect(L, cx - 2, cy + 12, cx + 2, cy + 19, CONT); rect(L, cx - 1, cy + 12, cx + 1, cy + 19, hx('2a1c24'))
    rect(L, cx - 2, cy - 15, cx + 2, cy - 9, hx('7a5860')); rect(L, cx - 1, cy - 14, cx + 1, cy - 9, hx('2a1c24'))
    pilar = borde(spr('''
HIH
ffe
fFe
fee
feK'''))
    for a in range(8):
        t = a * math.pi / 4 + math.pi / 8
        x = cx + math.cos(t) * 20.5; y = cy + math.sin(t) * 14.5 + 3
        cosas.append((y, pilar, x, y, 'cb', False))
        if a % 2 == 0:
            ANIMA.append(('fuego', round(x), round(y) - 7, a))
    LUGARES['Coliseo'] = dict(caja=[int(cx - 23), int(cy - 20), int(cx + 23), int(cy + 21)])


def zona_roja(L, cosas):
    ANIMA.append(('magma', 70, 215, (169, 294)))
    espada_puente(L)
    coliseo(L, cosas)
    for (x, y) in D['lugares']['colosos']:
        cosas.append((y + 3, COLOSO, x, y + 3, 'cb', True))
    # lo que dejaron los gigantes; cada dibujo pisa donde está en el juego
    DIBUJO = dict(EspadaGigante=(G_ESPADA, 2, 3), LanzaGigante=(G_LANZA, -2, 3), YelmoGigante=(G_YELMO, 0, 4), EscudoGigante=(G_ESCUDO, 0, 4),
                  HachaGigante=(G_HACHA, 0, 5), ManoGigante=(G_MANO, 0, 6), TronoGigante=(G_TRONO, 0, 2), CaraVolcan=(G_CARA, 0, 4))
    ocupado = [(c['x'], c['y'], 11, 9) for c in D['campamentos']] + [(77, 288, 12, 10), (163, 288, 12, 10), (73, 255, 4, 6), (120, 230, 6, 8), (90, 255, 8, 4)]
    for (q, x, y) in D['roja']['gigantes']:
        ocupado.append((x, y - 3, 9, 9))
        if q in DIBUJO:
            s, dx, dy = DIBUJO[q]
            cosas.append((y + dy, s, x + dx, y + dy, 'cb', q not in ('CaraVolcan', 'TronoGigante')))
    # los dos fortines: el del poniente con pendones rojos, el del oriente azules
    for (x, tela) in ((77, None), (163, {'S': PAL['N']})):
        cosas.append((294, borde(spr(FUERTE, tela)), x, 294, 'cb', False))
        for dx in (-5, 5):
            ANIMA.append(('fuego', x + dx, 285, dx % 4))
    # lo suelto: flechas del tamaño de un árbol, troncos quemados que aún arden y columnas de basalto
    puesto = []
    for (q, x, y) in D['roja']['arboles'] + D['roja']['rocas']:
        if any(abs(x - a) < w_ and abs(y - b) < h_ for a, b, w_, h_ in ocupado) or any(abs(x - a) < 6 and abs(y - b) < 6 for a, b in puesto):
            continue
        if ((x - 120) / 26.0) ** 2 + ((y - 257) / 23.0) ** 2 < 1 or MAT[int(y), int(x)] not in 'zHRVO':
            continue
        puesto.append((x, y))
        s = FLECHA if q == 'FlechaA' else FLECHA2 if q == 'FlechaB' else QUEMADO if q == 'ArbolBrasa' else BASALTO.get(q)
        if s is None:
            continue
        cosas.append((y + 1, s, x, y + 1, 'cb', True))
        if q == 'ArbolBrasa':
            ANIMA.append(('brasa', round(x) + 1, round(y) - 2, 0))
    # la frontera: raya de brasas y pilares rojos encendidos
    rect(L, 70, 214, 169, 214, PAL['R']); rect(L, 70, 215, 169, 215, PAL['S']); rect(L, 70, 216, 169, 216, hx('3a1420'))
    for x in range(72, 169, 4):
        punto(L, x, 215, PAL['F'])
    ANIMA.append(('frontera', 70, 215, 0))
    for x in (74, 85, 96, 107, 133, 144, 155, 166):
        cosas.append((217, PILAR_ROJO, x, 217, 'cb', True))
        ANIMA.append(('fuego', x, 210, x % 4))
    cosas.append((221, COLMILLOS, 119.5, 221, 'cb', True))      # la entrada: dos colmillos con sus braseros


# ------------------------------------------------------------------ los lugares apartados: estampas en el papel
J_DRAGON = borde(spr('''
........................P..........
..............P........PQP.........
.............PQP......PQiQP........
....i..i....PQiQP....PQVQiQP.......
...hi.hi...PQVQiQP..PQVQQiQQP......
..33333h..PQVQQiQQPPQVQQQQiQQP.....
.3334332..PQQPQQPQQPQQPQQPQQPP.....
33V3332221.PP.PP.2222.PP.PP........
3333322233222222233333222221.......
.k3k32.12333333333223333333221.....
.ZkZ...12233322223333222223332.....
........1223332..1111....12332.....
.........12333222222222222332...4..
..........122333333333333321...343.
....h.h....1112222222222111.12.232.
...hhhhh......11111111111..12321...
...........................1221....'''))
J_LEVIATAN_CABEZA = borde(spr('''
....T.T.T....
...SNNNNNT...
..MMMMMMMMN..
.MMxwMMMMMMN.
MMMwwMMMMMMMB
MMMMMMMkBkBkB
LMMMMMMMMMMM.
.LLMBkBkBkB..
..LLLMMMMM...
....LLLLL....'''))
J_DIOS = borde(spr(sim('''
........hi
.......hij
.....hhiiE
....hiikki
....hcdddd
...hhcdwwd
...ihcdxwd
....hcdddb
.....cddkk
.....hcddd
....hiihii
...hi.cdwx
......cdww
.....hiiii
....cdcdcd
...hiiiiii''')))
MANO = borde(spr('''
c.d.c
cdddb
.cwb.
.ccb.'''))
J_FENIX_A = borde(spr(sim('''
.D................
.SD..............F
DSSD............FE
DSTSD...........FE
.STTSDD.........hi
.FTTTSSDD......hSS
..FTTTTSSDD....SkS
..EFTTTTTSSSD..SSi
...EFFTTTTTSSSSSSS
.....EFFTTTTTSSShi
.......EFFFTTTSSiE
...........FFTSSSi
.............TSSSS
............F.hS.S
...........FE.h...
..........E.......''')))
J_FENIX_B = borde(spr(sim('''
.................F
................FE
................FE
................hi
.....DDDD......hSS
...DDSSSSDDD...SkS
..DSSTTTTSSSDD.SSi
.DSTTTTTTTTSSSSSSS
.STTFFFTTTTTTSSShi
DSTFE..FFFTTTTSSiE
DTFE......FFTTSSSi
STF.........FTSSSS
TFE.........F.hS.S
FE.........FE.h...
E.........E.......''')))
J_AUTOMATA = borde(spr('''
.......5666665.......
.......65hEh56.......
.......6566656.......
..66666666666666666..
.6rr6667hhihh7666rr6.
6r66r67hiYEFih76r66r6
6r66r6hiEEEFFih6r66r6
6r66r67hiFFDih76r66r6
6hiih667hhihh766hiih6
6hEEh6.6777776.6hEEh6
6hiih6.6r666r6.6hiih6
5666r5.66r6r66.5r6665
.5555..6665666..5555.
......6r66.66r6......
......6666.6666......
.....56676.67665.....
.....5555...5555.....''', {'6': hx('9aaab0'), '5': hx('56646e')}))
J_ALBA = borde(spr('''
......E......
.....EjE.....
......h......
i.i..hih..i.i
jiji.i9i.ijij
.jijih0hijij.
..jjihihijj..
.....dZc.....
.....dZc.....
.....d9c.....
.....dZc.....
.....d0c.....
.....dZc.....
.....dZc.....
......d......'''))
VINETA = {}


def mascara_vineta(w, h, sem):
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)).astype(float)
    come = manchas(w, h, 4, sem) * 2.6 + manchas(w, h, 9, sem + 1) * 1.6 - 0.9
    m = d >= come
    # esquinas redondas
    for (cx, cy) in ((4.5, 4.5), (w - 5.5, 4.5), (4.5, h - 5.5), (w - 5.5, h - 5.5)):
        en = ((xx < 5) if cx < w / 2 else (xx > w - 6)) & ((yy < 5) if cy < h / 2 else (yy > h - 6))
        m &= ~(en & (np.hypot(xx - cx, yy - cy) > 5.2))
    return m


def pon_vineta(L, nombre, V, sem):
    x0, y0, x1, y1 = D['vinetas'][nombre]
    w, h = x1 - x0, y1 - y0
    m = mascara_vineta(w, h, sem)
    VINETA[nombre] = (x0, y0, m)
    s = np.zeros((h, w, 4), np.uint8)
    s[:, :, :3] = V[:h, :w, :3]
    s[:, :, 3] = m * 255
    s = borde(s, hx('3a2618'))
    # sombra en el papel
    som = s.copy(); som[:, :, :3] = PAPEL[1]
    pon(L, som, x0, y0, 'lt')
    pon(L, s, x0 - 1, y0 - 1, 'lt')
    return x0, y0


def bandas(V, cortes, colores):
    h = V.shape[0]
    y0 = 0
    for c, col in zip(list(cortes) + [h], colores):
        V[y0:c, :, :3] = col
        y0 = c


def nube(V, x, y, w, claro, sombra):
    elipse(V, x, y + 1, w, 2.2, sombra)
    elipse(V, x - w * 0.35, y - 1, w * 0.45, 2.4, claro)
    elipse(V, x + w * 0.3, y - 0.5, w * 0.5, 2.0, claro)
    elipse(V, x, y, w * 0.9, 1.6, claro)


DRAGON_CABEZA = borde(spr('''
.....i...i.
....hi..hi.
..3333333h.
.33433V332.
3343333322.
4333322221.
.3k3k3.21..
..ZkZ......'''))
DRAGON_ALAS = borde(spr('''
....P..........P....
...PQP........PQP...
..PQiQP......PQiQP..
.PQVQiQP....PQVQiQP.
PQVQQiQQP..PQVQQiQQP
PQQPQQPQQ..PQQPQQPQQ
.PP.PP.P....PP.PP.P.'''))


def dragon(V, cx, by):
    """el dragón de jade enroscado: tres vueltas apiladas, cuello, cabeza con cuernos, alas moradas y la cola con su cristal"""
    J1, J2, J3, J4 = PAL['1'], PAL['2'], PAL['3'], PAL['4']
    pon(V, DRAGON_ALAS, cx + 4, by - 18, 'cb')
    # la cola, por la derecha
    cola = [(cx + 12 + i * 0.9, by - 3 - 0.09 * i * i) for i in range(9)]
    for (x, y) in cola:
        elipse(V, x, y, 2.4, 2.4, CONT)
    for i, (x, y) in enumerate(cola):
        elipse(V, x, y, 1.4, 1.4, J2 if i < 7 else J3)
    pon(V, borde(spr('.4.\n434\n.3.')), round(cola[-1][0]) + 1, round(cola[-1][1]) - 1, 'cb')
    for k, (ox, oy, rx, ry) in enumerate(((0, -4, 15, 4.6), (1, -9.5, 11.5, 4.2), (0, -14.5, 8, 3.6))):
        x, y = cx + ox, by + oy
        elipse(V, x, y + 0.8, rx + 1, ry + 1.2, CONT)
        elipse(V, x, y, rx, ry, J2)
        elipse(V, x, y + 1.3, rx, ry - 0.6, J1, 0.84)
        elipse(V, x - 1, y - 1.2, rx - 2.5, ry - 2.2, J3)
        elipse(V, x - 2, y - 1.8, rx - 6, max(0.6, ry - 3.2), J4)
        n = int(rx // 3)
        for i in range(-n, n + 1):
            px_ = round(x + i * 3.2)
            py_ = round(y + ry * 0.45 * max(0.0, 1 - (i * 3.2 / rx) ** 2) ** 0.5 + 0.5)
            if abs(i * 3.2) < rx - 2:
                punto(V, px_, py_, PAL['V']); punto(V, px_, py_ + 1, PAL['Q'])
    # el cuello y la cabeza, a la izquierda
    cuello = [(cx - 5 - i * 0.75, by - 16 - i * 1.0 + 0.05 * i * i) for i in range(8)]
    for (x, y) in cuello:
        elipse(V, x, y, 3.2, 3.2, CONT)
    for (x, y) in cuello:
        elipse(V, x, y, 2.2, 2.2, J2)
    for (x, y) in cuello:
        elipse(V, x - 0.8, y - 0.4, 1.0, 1.4, J3)
    pon(V, DRAGON_CABEZA, round(cuello[-1][0]) - 3, round(cuello[-1][1]) + 2, 'cb')


def v_cima(L):
    w, h = 55, 54
    V = np.zeros((h, w, 3), np.uint8)
    bandas(V, (12, 24, 36), (hx('1c1a4c'), hx('2a2868'), hx('3c3688'), hx('5448a4')))
    for (x, y) in ((4, 4), (11, 9), (20, 3), (7, 17), (27, 8), (16, 14), (50, 30), (3, 27), (51, 5)):
        punto(V, x, y, hx('fff6d0'))
    elipse(V, 39, 14, 11.5, 11.5, hx('d8c890'))
    elipse(V, 38.5, 13.5, 11, 11, hx('fff0b8'))
    elipse(V, 43, 10, 3, 2, hx('ecd490')); elipse(V, 34, 19, 2, 2, hx('ecd490')); elipse(V, 44, 19, 2, 1.4, hx('ecd490'))
    # montañas lejanas
    for (cx, alto, an) in ((6, 16, 9), (48, 13, 10), (17, 9, 7), (38, 8, 6)):
        for y in range(alto):
            q = int(an * (y + 1) / alto)
            rect(V, cx - q, 44 - alto + y, cx + q, 44 - alto + y, hx('3a3478') if y > 2 else hx('b8b0f0'))
            rect(V, cx + q // 3 + 1, 44 - alto + y, cx + q, 44 - alto + y, hx('2c2862') if y > 2 else hx('8880d0'))
    # el pico
    R = (hx('34364e'), hx('585c7c'), hx('8488a4'), hx('b8bccc'))
    for y in range(34, 54):
        q = int(11 + (y - 34) * 0.75 + (2 if (y // 3) % 2 else 0))
        rect(V, 27 - q, y, 27 + q, y, R[1])
        rect(V, 27 - q, y, 27 - q + 2, y, R[2])
        rect(V, 27 + q - 3 - (y % 3), y, 27 + q, y, R[0])
        if y % 5 == 1:
            rect(V, 27 - q + 4, y, 27 - q + 8, y, R[2])
    # patio
    rect(V, 6, 33, 48, 33, R[3]); rect(V, 6, 34, 48, 34, R[2]); rect(V, 7, 35, 47, 36, R[0])
    for x in range(8, 48, 5):
        punto(V, x, 34, R[1])
    # columnas rojas con remate de jade, sueltas
    col = borde(spr('''
232
STR
STR
STR
STR
cdb'''))
    pon(V, col, 3, 33, 'cb'); pon(V, col, 52, 33, 'cb')
    # la campana
    camp = borde(spr('''
.hih.
hijih
hiiih
iiihh
..h..'''))
    pon(V, camp, 47, 33, 'cb')
    dragon(V, 28, 37)
    # mar de nubes
    for (x, y, an) in ((5, 45, 8), (49, 46, 9), (16, 51, 9), (40, 52, 10), (2, 53, 6), (53, 53, 6)):
        nube(V, x, y, an, hx('f0ecff'), hx('a8a0e0'))
    x0, y0 = pon_vineta(L, 'cima', V, 21)
    ANIMA.append(('vaho', x0 + 9, y0 + 16, 0))
    LUGARES['JefeDragon'] = dict(caja=[x0 + 10, y0 + 7, x0 + 46, y0 + 38])


def v_abismo(L):
    w, h = 55, 36
    V = np.zeros((h, w, 3), np.uint8)
    bandas(V, (7, 17, 28), (hx('1c5ca8'), hx('164890'), hx('103474'), hx('0c2458')))
    # rayos de luz
    for (x, an) in ((8, 3), (22, 2), (44, 3)):
        for y in range(0, 12):
            rect(V, x + y // 3, y, x + y // 3 + an - y // 5, y, hx('2470bc') if y < 7 else hx('1c5ca8'))
    # fondo del mar
    for x in range(w):
        a = int(31 + 1.5 * math.sin(x * 0.5) + (azar(x // 3, 0, 141) > 0.6))
        rect(V, x, a, x, h - 1, hx('0a1a40')); punto(V, x, a, hx('18306c'))
    # la burbuja de aire
    elipse(V, 27, 19, 13.5, 13.5, hx('b8f0ff'))
    elipse(V, 27, 19, 12.5, 12.5, hx('3c9cd8'))
    elipse(V, 26, 18, 10.5, 10.5, hx('58bce8'))
    elipse(V, 22, 13, 3, 1.6, hx('b8f0ff'))
    rect(V, 17, 26, 37, 27, hx('2c7cb8')); rect(V, 15, 28, 39, 31, hx('0a1a40'))
    # el templo hundido adentro
    t = borde(spr('''
....dddd....
...drwwrd...
..cccccccb..
..cr.cc.rb..
..cb.cc.bb..
..cb.rr.bb..
.ccccccccbb.
cddddddddccb'''))
    pon(V, t, 27, 24, 'cb')
    # el leviatán, alrededor
    pts = []
    for i in range(0, 60):
        a = math.radians(150 + i * 4.2)
        pts.append((27 + math.cos(a) * 21, 19 - math.sin(a) * 13.5))
    for i, (x, y) in enumerate(pts):
        r = 1.0 + 2.2 * math.sin(min(1.0, i / 14.0) * 1.57)
        elipse(V, x, y, r + 1, r + 1, CONT)
    for i, (x, y) in enumerate(pts):
        r = 1.0 + 2.2 * math.sin(min(1.0, i / 14.0) * 1.57)
        elipse(V, x, y, r, r, PAL['M'])
    for i, (x, y) in enumerate(pts):
        r = 1.0 + 2.2 * math.sin(min(1.0, i / 14.0) * 1.57)
        elipse(V, x + 0.3, y + r * 0.5, r * 0.8, r * 0.5, PAL['L'])
        if i % 5 == 2:
            punto(V, round(x), round(y), PAL['w']); punto(V, round(x), round(y - 1), PAL['x'])
        if i % 6 == 0 and i > 3:
            a = math.radians(150 + i * 4.2)
            punto(V, round(x + math.cos(a) * (r + 1.5)), round(y - math.sin(a) * (r + 1.5)), PAL['T'])
            punto(V, round(x + math.cos(a) * (r + 0.6)), round(y - math.sin(a) * (r + 0.6)), PAL['S'])
    # aleta de la cola
    pon(V, borde(spr('..N\n.NM\nNMM\n.NM\n..N')), 11, 8, 'cb')
    pon(V, espejo(J_LEVIATAN_CABEZA), 42, 15, 'cb')
    # burbujas
    for (x, y) in ((5, 8), (49, 6), (47, 14), (9, 20)):
        punto(V, x, y, hx('b8f0ff'))
    x0, y0 = pon_vineta(L, 'abismo', V, 31)
    ANIMA.append(('burbujas', x0, y0, 0))
    LUGARES['JefeLeviatan'] = dict(caja=[x0 + 4, y0 + 3, x0 + 51, y0 + 34])


def v_atrio(L):
    w, h = 55, 36
    V = np.zeros((h, w, 3), np.uint8)
    bandas(V, (8, 18), (hx('4c8ce8'), hx('74b0f8'), hx('a8d4ff')))
    for (x, y, an) in ((7, 6, 6), (47, 9, 7), (27, 3, 5)):
        nube(V, x, y, an, hx('ffffff'), hx('c8dcf8'))
    # el halo
    elipse(V, 27, 11, 11.5, 11.5, PAL['h'], 0.86)
    elipse(V, 27, 11, 11.0, 11.0, PAL['i'], 0.9)
    elipse(V, 27, 11, 9.6, 9.6, hx('d8ecff'))
    # la plaza blanca y dorada
    rect(V, 4, 24, 50, 24, hx('ffffff')); rect(V, 3, 25, 51, 27, hx('e8ecf8')); rect(V, 3, 28, 51, 28, PAL['i']); rect(V, 4, 29, 50, 30, hx('a8b0d0'))
    rect(V, 6, 31, 48, 31, hx('8088b0'))
    for x in range(6, 50, 6):
        punto(V, x, 26, hx('c0c8e0')); punto(V, x + 3, 25, PAL['i'])
    col = borde(spr('''
hih
ZdZ
Zdc
Zdc
Zdc
Zdc
hih'''))
    for x in (4, 50):
        pon(V, col, x, 25, 'cb')
    pon(V, J_DIOS, 27, 27, 'cb')
    pon(V, MANO, 11, 12, 'cb'); pon(V, espejo(MANO), 43, 12, 'cb')
    pon(V, MANO, 13, 21, 'cb'); pon(V, espejo(MANO), 41, 21, 'cb')
    for (x, y, an) in ((6, 33, 8), (48, 33, 8), (27, 35, 12)):
        nube(V, x, y, an, hx('ffffff'), hx('c8dcf8'))
    x0, y0 = pon_vineta(L, 'atrio', V, 41)
    ANIMA.append(('halo', x0 + 27, y0 + 11, 0))
    LUGARES['JefeDios'] = dict(caja=[x0 + 16, y0 + 0, x0 + 38, y0 + 28])


def v_nido(L):
    w, h = 55, 54
    V = np.zeros((h, w, 3), np.uint8)
    bandas(V, (10, 20, 30), (hx('1c1028'), hx('34142c'), hx('5a1828'), hx('7e2424')))
    for (x, y) in ((5, 4), (48, 7), (9, 14), (44, 17), (51, 26)):
        punto(V, x, y, PAL['F'])
    # el volcán
    R = (hx('1c1424'), hx('3a2a3c'), hx('5c4458'), hx('806078'))
    for y in range(24, 54):
        q = int(8 + (y - 24) * 0.85 + (1 if (y // 2) % 2 else 0))
        rect(V, 27 - q, y, 27 + q, y, R[1])
        rect(V, 27 - q, y, 27 - q + 2 + (y % 2), y, R[2])
        rect(V, 27 + q - 4 - (y % 3), y, 27 + q, y, R[0])
    # ríos de lava
    for (x, dx, y1) in ((24, -0.45, 54), (29, 0.3, 46), (33, 0.8, 54)):
        fx = x
        for y in range(25, y1):
            fx += dx + (0.6 if (y // 4) % 2 else -0.5) * 0.6
            punto(V, round(fx), y, LAVA[1]); punto(V, round(fx) + 1, y, LAVA[2] if y < 36 else LAVA[1]); punto(V, round(fx) + 2, y, LAVA[0])
    # el cráter ardiendo
    elipse(V, 27, 24, 10.5, 3.6, CONT)
    elipse(V, 27, 24, 9.5, 2.8, LAVA[1])
    elipse(V, 27, 24, 7, 1.6, LAVA[2])
    elipse(V, 27, 24, 4, 0.9, LAVA[3])
    rect(V, 17, 26, 37, 26, R[2])
    # lago de lava abajo
    rect(V, 0, 50, 10, 53, LAVA[1]); rect(V, 44, 49, 54, 53, LAVA[1]); rect(V, 0, 50, 10, 50, LAVA[2]); rect(V, 44, 49, 54, 49, LAVA[2])
    x0, y0 = pon_vineta(L, 'nido', V, 51)
    ANIMA.append(('fenix', x0 + 27, y0 + 22, 0))
    ANIMA.append(('chispas', x0 + 27, y0 + 22, 0))
    LUGARES['JefeFenix'] = dict(caja=[x0 + 9, y0 + 5, x0 + 45, y0 + 23])


def engrane(V, cx, cy, r, giro, c0, c1, c2):
    for k in range(8):
        a = k * math.pi / 4 + giro
        x, y = cx + math.cos(a) * (r + 0.6), cy + math.sin(a) * (r + 0.6)
        rect(V, round(x) - 0, round(y) - 0, round(x) + 1, round(y) + 1, c0)
    elipse(V, cx + 0.5, cy + 0.5, r, r, c0)
    elipse(V, cx + 0.5, cy + 0.5, r - 1, r - 1, c1)
    elipse(V, cx, cy, r - 1.6, r - 1.6, c2)
    elipse(V, cx + 0.5, cy + 0.5, max(1.0, r * 0.35), max(1.0, r * 0.35), c0)


def v_fundicion(L):
    w, h = 55, 36
    V = np.zeros((h, w, 3), np.uint8)
    V[:, :] = hx('1c1826')
    H5, H6, C7, C8 = PAL['5'], PAL['6'], PAL['7'], PAL['8']
    # muro del fondo: placas de hierro
    for y in range(0, 28):
        for x in range(w):
            c = hx('242a36')
            if y % 7 == 6 or (x + (y // 7) * 4) % 9 == 0:
                c = hx('161a22')
            elif y % 7 == 0:
                c = hx('303a48')
            V[y, x] = c
    # ventanas con lumbre
    for x in (8, 42):
        rect(V, x, 16, x + 4, 22, CONT); rect(V, x + 1, 17, x + 3, 21, LAVA[1]); rect(V, x + 1, 17, x + 3, 18, LAVA[2]); rect(V, x + 1, 20, x + 3, 20, CONT)
    # tubos de cobre
    rect(V, 0, 3, w - 1, 4, C7); rect(V, 0, 3, w - 1, 3, C8)
    for x in (3, 20, 34, 51):
        rect(V, x, 2, x + 1, 5, H6)
    # pilares
    for x in (0, 50):
        rect(V, x, 0, x + 4, 30, H5); rect(V, x, 0, x, 30, H6); rect(V, x + 4, 0, x + 4, 30, hx('20262e'))
        for y in range(4, 30, 6):
            rect(V, x, y, x + 4, y, PAL['r']); punto(V, x + 2, y + 2, C8)
    # piso con rejas de lava
    rect(V, 0, 28, w - 1, 28, H6); rect(V, 0, 29, w - 1, h - 1, hx('3a4450'))
    for x in range(2, w, 6):
        rect(V, x, 31, x + 3, 33, LAVA[1]); rect(V, x, 31, x + 3, 31, LAVA[2]); rect(V, x + 1, 31, x + 1, 33, hx('1c2028')); rect(V, x + 3, 31, x + 3, 33, hx('1c2028'))
    pon(V, J_AUTOMATA, 27, 29, 'cb')
    x0, y0 = pon_vineta(L, 'fundicion', V, 61)
    ANIMA.append(('engranes', x0, y0, 0))
    LUGARES['JefeAutomata'] = dict(caja=[x0 + 16, y0 + 10, x0 + 38, y0 + 30])


def alba(color):
    """la estampa del Pedestal del Alba: a color, o en silueta de tinta (misma forma)"""
    w, h = 55, 36
    V = np.zeros((h, w, 3), np.uint8)
    if color:
        bandas(V, (6, 12, 18, 23), (hx('5c4aa8'), hx('a858a8'), hx('f07a8c'), hx('ffb070'), hx('ffe08c')))
        elipse(V, 27, 27, 9, 9, hx('fff6c0'))
        elipse(V, 27, 27, 7, 7, hx('ffffff'))
        for (x, y, an) in ((8, 9, 6), (46, 13, 7)):
            nube(V, x, y, an, hx('ffc8c0'), hx('d878a0'))
    else:
        V[:, :] = PAPEL[2]
    T1 = TINTA2 if not color else None
    T0 = hx('b08c54')
    T1 = hx('5a3c24') if not color else None

    def c(nombre):
        if color:
            return PAL[nombre] if len(nombre) == 1 else hx(nombre)
        return T1
    # colinas
    for x in range(w):
        a = int(29 - 3 * math.sin(x * 0.11 + 1) - (2 if 18 < x < 36 else 0))
        rect(V, x, a, x, h - 1, hx('3c7c48') if color else T0)
        punto(V, x, a, hx('86d84e') if color else T1)
    if not color:
        for x in range(2, w - 2, 3):
            punto(V, x, 32 + (x % 2), T1)
    # la torre rota
    S = spr('''
.d......c...
.dc....dc...
ddcc..ddcb..
dccc.dccbb..
dcccddccbb..
dckccccccb..
dcccccckbb..
dccccccccb..
dcckcccccb..
dcccccccbb..
dccccckccb..
dcccccccbb..
ddccccccbbb.
dcccccccbbbb''')
    E = spr('''
.......E.......
......EjE......
.......h.......
i.i...hih...i.i
jiji..i9i..ijij
.jiji.h0h.ijij.
..jjiihihiijj..
....jjdZcjj....
......dZc......
......d9c......
......dZc......
......d0c......
......dZc......
......dZc......''')
    if not color:
        S[S[:, :, 3] > 0, :3] = T0
        S = borde(S, T1)
        E = E[3:]      # dormida: sin el brillo de arriba
        hoja = np.zeros(E.shape[:2], bool)
        for c_ in ('d', 'Z', 'c', '9', '0'):
            hoja |= (E[:, :, :3] == np.array(PAL[c_])).all(2) & (E[:, :, 3] > 0)
        hoja[:4] = False
        E[(E[:, :, 3] > 0) & ~hoja, :3] = T0
        E[hoja, :3] = PAPEL[3]
        E = borde(E, T1)
    else:
        S = borde(S)
        E = borde(E)
    pon(V, S, 27, 32, 'cb')
    pon(V, E, 27, 22, 'cb')
    if color:
        for (x, y) in ((12, 22), (42, 20), (20, 5), (36, 4)):
            punto(V, x, y, hx('ffffff')); punto(V, x + 1, y - 1, hx('fff6c0'))
    else:
        for (x, y) in ((8, 10), (44, 8), (40, 15)):
            punto(V, x, y, T1); punto(V, x + 1, y + 1, T1); punto(V, x + 2, y, T1)
        for k in range(5):      # rayos del alba, en tinta
            a = math.radians(200 + k * 35)
            for r in range(13, 18, 2):
                punto(V, round(27 + math.cos(a) * r), round(10 + math.sin(a) * r * 0.7), T0)
    m = mascara_vineta(w, h, 71)
    s = np.zeros((h, w, 4), np.uint8)
    s[:, :, :3] = V
    s[:, :, 3] = m * 255
    return s


def v_pedestal(L):
    x0, y0, x1, y1 = D['vinetas']['pedestal']
    s = alba(False)
    # sólo la tinta: lo que no es papel
    papel_ = (s[:, :, 0] == PAPEL[2][0]) & (s[:, :, 1] == PAPEL[2][1]) & (s[:, :, 2] == PAPEL[2][2])
    m = s[:, :, 3] > 0
    yy, xx = np.mgrid[0:s.shape[0], 0:s.shape[1]]
    d = np.minimum(np.minimum(xx, s.shape[1] - 1 - xx), np.minimum(yy, s.shape[0] - 1 - yy))
    s[papel_ | ~m | (d < 3), 3] = 0
    pon(L, s, x0, y0, 'lt')
    LUGARES['JefeAlba'] = dict(caja=[x0 + 19, y0 + 4, x0 + 35, y0 + 33])


# ------------------------------------------------------------------ dibujos de tinta en el papel
def tinta(L, x, y, c=None):
    """un punto de tinta: sólo se pinta sobre el papel"""
    x, y = int(round(x)), int(round(y))
    if 0 <= x < W and 0 <= y < H and MAT[y, x] == ' ' and L[y, x, 3] > 0:
        p = tuple(int(v) for v in L[y, x, :3])
        if p in [tuple(q) for q in PAPEL[2:]] or p in (hx('dcc488'), hx('d8bc80')):
            L[y, x, :3] = c or TINTA


def t_linea(L, x0, y0, x1, y1, c=None):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        k = i / max(1, n)
        tinta(L, x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, c)


def t_montana(L, x, y, a, h):
    """pico de tinta con su sombra rayada"""
    t_linea(L, x - a, y, x, y - h); t_linea(L, x, y - h, x + a, y)
    for k in range(2, h - 1, 2):
        q = a * k / h
        t_linea(L, x + 1, y - h + k + 1, x + q * 0.7, y - h + k + 1 + q * 0.3)
    t_linea(L, x - a * 0.35, y - h * 0.62, x - a * 0.1, y - h * 0.45)
    t_linea(L, x - a * 0.1, y - h * 0.45, x + a * 0.1, y - h * 0.6)


def t_duna(L, x, y, a):
    for i in range(-a, a + 1):
        tinta(L, x + i, y - round(2.2 * math.cos(i / a * 1.57)))
    for i in range(0, a - 2, 2):
        tinta(L, x + i + 1, y - round(2.2 * math.cos(i / a * 1.57)) + 2 + i // 3)


def t_olas(L, x, y, n):
    for k in range(n):
        for i, d in enumerate((0, -1, -1, 0)):
            tinta(L, x + k * 6 + i, y + d)


def tintas(L):
    # sierras del norte
    for (x, y, a, h) in ((14, 28, 8, 12), (30, 30, 11, 17), (46, 28, 8, 11), (22, 31, 5, 6),
                         (192, 28, 9, 13), (210, 30, 12, 18), (226, 27, 7, 10), (200, 31, 5, 6)):
        t_montana(L, x, y, a, h)
    # dunas del oeste (hacia la tumba) y del este
    for (x, y, a) in ((12, 100, 7), (14, 112, 6), (11, 126, 7), (28, 228, 9), (46, 234, 8), (16, 240, 7)):
        t_duna(L, x, y, a)
    for (x, y, a, h) in ((226, 108, 6, 9), (229, 124, 5, 7), (222, 131, 4, 5)):
        t_montana(L, x, y, a, h)
    # la serpiente de mar: tres lomos que salen del agua, cabeza y cola
    for (x, y, r) in ((24, 278, 6), (37, 278, 5), (48, 279, 3.5)):
        for i in range(0, 181, 5):
            a = math.radians(i)
            tinta(L, x + math.cos(a) * r, y - math.sin(a) * r * 1.4, TINTA2)
            tinta(L, x + math.cos(a) * (r - 1), y - math.sin(a) * (r - 1) * 1.4)
            if i % 45 == 20:
                tinta(L, x + math.cos(a) * (r + 1.6), y - math.sin(a) * (r + 1.6) * 1.4, TINTA2)
    for (dx, dy) in ((0, 0), (0, -1), (0, -2), (0, -3), (0, -4), (0, -5), (0, -6), (1, -7), (2, -8), (3, -8), (4, -8), (5, -7), (6, -6), (7, -6),
                     (8, -5), (7, -4), (6, -4), (5, -3), (4, -3), (3, -2), (3, -1), (3, 0), (4, -9), (3, -10), (9, -5)):
        tinta(L, 9 + dx, 278 + dy, TINTA2)
    for (dx, dy) in ((1, -6), (1, -5), (1, -4), (2, -6), (2, -5), (2, -4), (2, -3), (1, -3), (1, -2), (1, -1), (2, -2), (2, -1), (3, -5), (5, -5), (2, -7), (3, -7), (4, -7)):
        tinta(L, 9 + dx, 278 + dy)
    tinta(L, 13, 272, TINTA2)
    for (dx, dy) in ((0, 0), (1, -1), (2, -2), (2, -3), (3, -4), (4, -4), (1, 0), (2, -1), (3, -2)):
        tinta(L, 53 + dx, 278 + dy, TINTA2)
    t_olas(L, 6, 281, 9); t_olas(L, 14, 286, 6); t_olas(L, 10, 260, 3); t_olas(L, 34, 264, 3); t_olas(L, 22, 292, 5)
    # la brújula: una flecha hacia arriba, nada más
    cx, cy = 209, 262
    for dy in range(0, 24):
        tinta(L, cx, cy + dy, TINTA2)
    for k in range(0, 7):
        for dx in range(-k, k + 1):
            tinta(L, cx + dx, cy - 6 + k, TINTA2 if abs(dx) == k or k == 6 else TINTA)
    for (dx, dy) in ((-1, 19), (-2, 20), (-3, 21), (1, 19), (2, 20), (3, 21), (-1, 22), (-2, 23), (-3, 24), (1, 22), (2, 23), (3, 24)):
        tinta(L, cx + dx, cy + dy, TINTA2)
    for i in range(0, 360, 15):
        a = math.radians(i)
        if abs(math.cos(a)) > 0.25:
            tinta(L, cx + math.cos(a) * 15, cy + 9 + math.sin(a) * 15)
    # dunas y pajaritos del sureste
    for (x, y, a) in ((196, 232, 8), (222, 238, 7), (192, 296, 8), (224, 294, 7)):
        t_duna(L, x, y, a)
    for (x, y) in ((186, 246), (230, 252), (40, 248), (224, 16), (16, 12)):
        tinta(L, x, y); tinta(L, x + 1, y + 1); tinta(L, x + 2, y); tinta(L, x + 3, y - 1)


def puntos_de_tinta(L):
    """líneas de puntos de cada estampa a su puerta en la selva"""
    lug = D['lugares']
    rutas = (
        ((60, 82), (66, 88), (74, 91), lug['campanario']),
        ((60, 158), (67, 157), (74, 156), lug['barco']),
        ((60, 190), (66, 186), (72, 183), lug['puerta_sellos']),
        ((180, 82), (174, 90), (167, 97), lug['pluma_eterna']),
        ((180, 160), (172, 160), (165, 160), lug['elevador']),
    )
    ocupado = np.zeros((H, W), bool)
    for v in LUGARES.values():
        x0, y0, x1, y1 = v['caja']
        ocupado[max(0, y0):y1 + 1, max(0, x0):x1 + 1] = True
    for r in rutas:
        pts = []
        for (a, b) in zip(r[:-1], r[1:]):
            n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])))
            for i in range(n):
                pts.append((round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)))
        for i, (x, y) in enumerate(pts):
            if i % 4 != 0 or ocupado[y - 1:y + 2, x - 1:x + 3].any():
                continue
            if MAT[y, x] == ' ' and MAT[y, x + 1] == ' ':
                if L[y, x, 3] and tuple(int(v) for v in L[y, x, :3]) != tuple(hx('3a2618')):
                    L[y, x, :3] = hx('5a3c24'); L[y, x + 1, :3] = hx('5a3c24')
            else:
                L[y + 1, x:x + 2, :3] = CONT
                L[y, x, :3] = PAPEL[3]; L[y, x + 1, :3] = PAPEL[3]


# ------------------------------------------------------------------ lo que se mueve (cuatro cuadros que dan vuelta)
LLAMA = [spr(t) for t in ('''
.E.
.F.
FEF
DYD''', '''
..E
.F.
FEF
DYD''', '''
.E.
.FF
FYF
DED''', '''
E..
.F.
FEF
DYD''')]
PAJARO = [spr('T.T\n.E.'), spr('...\nTET'), spr('.E.\nT.T'), spr('...\nTET')]
PAJARO2 = [spr(t, {'T': hx('ffffff'), 'E': hx('ffd23c')}) for t in ('T.T\n.E.', '...\nTET', '.E.\nT.T', '...\nTET')]


def anima(L, f, AGUA_M):
    L = L.copy()
    # brillos que corren por el río
    ys, xs = np.nonzero(AGUA_M)
    for y, x in zip(ys, xs):
        k = (x + 2 * y + 2 * f) % 8
        if azar(x // 3, y // 2, 201) > 0.45:
            if k == 0:
                L[y, x, :3] = AGUA[3]
            elif k == 1:
                L[y, x, :3] = AGUA[2]
    for (que, x, y, e) in ANIMA:
        if que == 'fuego':
            pon(L, LLAMA[(f + (e if isinstance(e, int) else 0)) % 4], x, y, 'cb')
        elif que == 'lava':
            x1, y1 = e
            n = manchas(x1 - x + 1, y1 - y + 1, 5, 211)
            v = n + (0.0, 0.05, 0.10, 0.05)[f]
            z = L[y:y1 + 1, x:x1 + 1, :3]
            base = (z[:, :, 0] == LAVA[1][0]) & (z[:, :, 1] == LAVA[1][1]) & (z[:, :, 2] == LAVA[1][2])
            z[base & (v > 0.60)] = LAVA[2]
            z[base & (v > 0.74)] = LAVA[3]
            z[base & (n < 0.30)] = LAVA[0]
            z[base & (n < 0.22)] = hx('5a1c24')
        elif que == 'magma':        # el río de lava: más costra y menos blanco que la de la fundición
            x1, y1 = e
            n = manchas(x1 - x + 1, y1 - y + 1, 4, 61)
            m = np.roll(n, f - 1, 1) * 0.35 + n * 0.65
            z = L[y:y1 + 1, x:x1 + 1, :3]
            base = (z == np.array(LAVA[1])).all(2)
            z[base & (m > 0.62)] = LAVA[2]
            z[base & (m > 0.80)] = LAVA[3]
            z[base & (n < 0.26)] = LAVA[0]
        elif que == 'estandarte':
            if e == 0:
                s = spr(('QVQ\nQiQ\nQVQ\nQiQ\nQVQ\nQVQ\nQ.Q', 'QVQ\nQiQ\nQVQ\nQiQ\nQVQ\n.QVQ\n.Q.Q', 'QVQ\nQiQ\nQVQ\nQiQ\nQVQ\nQVQ\nQ.Q',
                         'QVQ\nQiQ\nQVQ\nQiQ\n.QVQ\nQVQ\nQ.Q')[f])
                pon(L, borde(s), x, y, 'ct')
            else:
                s = spr(('QV.\nQiV\nQV.', 'QVV\nQi.\nQV.', 'QV.\nQiV\nQVV', 'QV.\nQi.\nQVV')[f])
                pon(L, borde(s), x, y, 'lt')
        elif que == 'humo':
            for i in range(4):
                h = i * 4 + f
                yy = y - h
                xx = x + (0, 1, 1, 0, -1, -1, 0, 1, 1, 2, 2, 1, 1, 0, 0, 0)[h]
                if h < 5:
                    pon(L, spr('dd.\ndcd\n.cc'), xx, yy, 'cb')
                elif h < 10:
                    pon(L, spr('dd\ndc'), xx, yy, 'cb')
                elif h < 14:
                    pon(L, spr('d'), xx, yy, 'cb')
        elif que == 'humo_brujo':
            for i in range(3):
                h = i * 4 + f
                xx = x + (0, 1, 1, 0, -1, -1, 0, 1, 1, 1, 0, 0)[h]
                if h < 6:
                    pon(L, spr('VW\nQV'), xx, y - h, 'cb')
                elif h < 11:
                    pon(L, spr('W'), xx, y - h, 'cb')
            punto(L, x + (f % 2) * 2 - 1, y + 2, PAL['J'])
        elif que == 'brasa':
            c = (PAL['F'], PAL['E'], PAL['Y'], PAL['E'])[f]
            punto(L, x, y, c); punto(L, x - 1, y + 1, (PAL['E'], PAL['F'], PAL['E'], PAL['Y'])[f])
        elif que == 'coliseo':
            c = (PAL['T'], PAL['F'], PAL['E'], PAL['F'])[f]
            rect(L, x - 1, y - 1, x + 1, y, c); punto(L, x, y, (PAL['E'], PAL['Y'], PAL['Z'], PAL['Y'])[f])
        elif que == 'frontera':
            for xx in range(70, 170):
                if tuple(L[y, xx, :3]) in (tuple(PAL['S']), tuple(PAL['F'])):
                    L[y, xx, :3] = PAL['F'] if (xx + f) % 4 == 0 else PAL['S']
        elif que == 'cascada':
            for yy in range(y, y + e):
                for dx in range(3):
                    k = (yy - f + dx * 2) % 4
                    L[yy, x + dx, :3] = (hx('ffffff'), AGUA[3], AGUA[2], AGUA[3])[k]
            for dx in range(-1, 4):
                punto(L, x + dx, y + e, hx('ffffff') if (dx + f) % 2 == 0 else AGUA[3])
            for dx in (-2, 4):
                punto(L, x + dx, y + e + (f % 2), AGUA[3])
        elif que == 'niebla':
            for i, (dx, dy) in enumerate(e):
                k = (dx + f * (1 if i % 2 else -1)) % 4
                xx = x + dx + ((f if i % 2 else -f) % 4) - 2
                punto(L, xx, y + dy, PAL['J']); punto(L, xx + 1, y + dy, PAL['I'])
        elif que == 'fenix':
            pon(L, (J_FENIX_A, J_FENIX_B)[f % 2], x, y + (f % 2), 'cb')
        elif que == 'chispas':
            for i, dx in enumerate((-14, -9, 11, 16, -19, 20)):
                h = (i * 3 + f) % 4 + (i % 2) * 4
                punto(L, x + dx + (h % 3 - 1), y - 8 - h * 2 + i, (PAL['E'], PAL['F'], PAL['F'], PAL['D'], PAL['D'], PAL['D'], PAL['D'], PAL['D'])[h])
            c = (LAVA[3], LAVA[2], LAVA[3], LAVA[2])[f]
            rect(L, x - 3 - (f % 2), y + 4, x + 3 + (f % 2), y + 4, c)
        elif que == 'vaho':
            for i in range(3):
                h = i * 4 + f
                if h < 4:
                    pon(L, spr('4Z\nZ4'), x - h, y + h // 3, 'cb')
                elif h < 8:
                    pon(L, spr('4.\n.4'), x - h, y + h // 3, 'cb')
                elif h < 11:
                    punto(L, x - h, y + h // 3, PAL['4'])
        elif que == 'burbujas':
            for i, (dx, dy) in enumerate(((5, 12), (49, 10), (47, 22), (9, 26), (51, 30), (3, 20))):
                h = (i + f) % 4
                punto(L, x + dx + (h % 2), y + dy - h * 2, hx('b8f0ff'))
            punto(L, x + 22 + f % 2, y + 13, hx('ffffff'))
        elif que == 'halo':
            for k in range(3):
                a = math.radians(f * 30 + k * 120 + 20)
                xx, yy = round(x + math.cos(a) * 10.6), round(y + math.sin(a) * 10.6)
                if tuple(L[yy, xx, :3]) in (tuple(PAL['i']), tuple(PAL['h'])):
                    L[yy, xx, :3] = hx('ffffff')
        elif que == 'engranes':
            C7, C8 = PAL['7'], PAL['8']
            engrane(L, x + 10, y + 10, 4.2, f * math.pi / 16, hx('5a3420'), C7, C8)
            engrane(L, x + 44, y + 10, 4.2, -f * math.pi / 16 + 0.3, hx('5a3420'), C7, C8)
            for xx in range(x + 2, x + 54, 6):
                c = (LAVA[2], LAVA[3], LAVA[2], LAVA[1])[(f + xx // 6) % 4]
                if tuple(L[y + 31, xx, :3]) in (tuple(LAVA[1]), tuple(LAVA[2]), tuple(LAVA[3])):
                    L[y + 31, xx, :3] = c
                    L[y + 31, xx + 2, :3] = c
        elif que == 'pajaro':
            pon(L, (PAJARO2 if e else PAJARO)[f], x + (0, 1, 2, 1)[f], y - (0, 1, 0, 0)[f], 'cb')
            punto(L, x + 1 + (0, 1, 2, 1)[f], y + 5, oscurece(L[y + 5, x + 1 + (0, 1, 2, 1)[f], :3], 0.8))
        elif que == 'brillo_azul':
            if f == e:
                punto(L, x, y, PAL['X'])
        elif que == 'ascua':
            punto(L, x, y, (LAVA[1], LAVA[2], LAVA[0], QUEM[2])[(f + e) % 4])
        elif que == 'humito':
            for i in range(2):
                h = i * 4 + f
                punto(L, x + (0, 1, 1, 0, 0, 1, 1, 2)[h], y - h, PAL['d'] if h < 5 else PAL['c'])
                if h < 3:
                    punto(L, x + (0, 1, 1)[h] + 1, y - h, PAL['c'])
        elif que == 'ventana':
            punto(L, x, y, (PAL['E'], PAL['Y'], PAL['E'], PAL['F'])[(f + e) % 4])
        elif que == 'cuadros':
            pon(L, e[f], x, y, 'cb')
        elif que == 'chorro':
            punto(L, x, y, hx('ffffff') if f % 2 == 0 else AGUA[3])
            punto(L, x, y + 1, AGUA[3] if f % 2 == 0 else hx('ffffff'))
            punto(L, x - 1 + 2 * (f % 2), y + 2, AGUA[3])
        elif que == 'vecino':
            pon(L, VECINO[e], x, y + (0, 1, 2, 1)[f], 'cb')
        elif que == 'grieta':       # el brillo turquesa de la abertura parpadea despacio
            for k, (dx, dy) in enumerate(((9, 11), (8, 13), (9, 14), (8, 10), (9, 12), (8, 8))):      # de 4 a 6 cuadritos que cambian
                if f == 2 or (f in (1, 3) and k < 4):
                    punto(L, x + dx, y + dy, hx('ffffff') if (k + f) % 2 == 0 else PAL['x'])
        elif que == 'brillo':
            if f == e:
                punto(L, x, y, hx('ffffff'))
            elif (f + 1) % 4 == e or (f - 1) % 4 == e:
                punto(L, x, y, PAL['x'])
    return L


# ------------------------------------------------------------------ las piezas sueltas (UiMapa)
FONDO = hx('1b1630')
COLOR3 = {  # sombra, color, luz, centro oscuro
    'V': (hx('1f5a32'), hx('3c9c3e'), hx('86d84e'), hx('14301e')),
    'A': (hx('8f4a1c'), hx('d98f27'), hx('f8cb4a'), hx('3a2410')),
    'R': (hx('6e1426'), hx('c2263a'), hx('f0564a'), hx('3a0e1c')),
}


def grueso(s, n=2):
    for _ in range(n):
        s = borde(s, esquinas=False)
    return s


def recorta(s, w, h):
    """centra el dibujo en un lienzo de w x h"""
    o = np.zeros((h, w, 4), np.uint8)
    sh, sw = s.shape[:2]
    y0, x0 = (h - sh) // 2, (w - sw) // 2
    o[max(0, y0):max(0, y0) + min(h, sh), max(0, x0):max(0, x0) + min(w, sw)] = s[max(0, -y0):max(0, -y0) + min(h, sh), max(0, -x0):max(0, -x0) + min(w, sw)]
    return o


def p_flechas():
    recta = '''
.....#.....
.....#.....
....###....
....###....
...#####...
...#####...
..#######..
..#######..
.#########.
.###...###.
###.....###'''
    diag = '''
.........##
......#####
...#######.
.#########.
...#######.
.....#####.
.....####..
......###..
......###..
.......#...
...........'''
    def pinta(txt, es_diag):
        f = [r for r in txt.split('\n') if r]
        a = np.zeros((11, 11, 4), np.uint8)
        for y in range(11):
            for x in range(11):
                if f[y][x] != '#':
                    continue
                lado = (x + y - 10) if es_diag else (x - 5)
                c = PAL['Z'] if lado < 0 else (PAL['x'] if lado == 0 else PAL['w'])
                borde_der = (x == 10 or f[y][x + 1] != '#') if not es_diag else (y == 10 or f[y + 1][x] != '#')
                if lado > 0 and borde_der:
                    c = PAL['r']
                if lado > 1 and ((y >= 9) if not es_diag else (y >= 7)):
                    c = PAL['r']
                a[y, x, :3] = c; a[y, x, 3] = 255
        return grueso(a, 2)
    r, d = pinta(recta, False), pinta(diag, True)
    out = {}
    for k in range(4):
        out['Yo%d' % (k * 2)] = np.rot90(r, -k).copy()
        out['Yo%d' % (k * 2 + 1)] = np.rot90(d, -k).copy()
    return out


def p_aros():
    out = {}
    for i, (r, g, salto) in enumerate(((5.0, 2.0, 0), (8.0, 2.0, 0), (10.6, 1.4, 2), (12.2, 1.0, 3))):
        a = np.zeros((27, 27, 4), np.uint8)
        for y in range(27):
            for x in range(27):
                d = math.hypot(x - 13, y - 13)
                ang = int((math.degrees(math.atan2(y - 13, x - 13)) + 360) / 15)
                if r - g <= d <= r:
                    if salto and ang % salto != 0:
                        continue
                    c = PAL['x'] if d < r - g * 0.5 and i < 2 else (PAL['w'] if i < 3 else PAL['r'])
                    a[y, x, :3] = c; a[y, x, 3] = 255
        if i < 2:
            a = recorta(borde(a), 27, 27)
        else:
            b = borde(a, hx('125c6c'))
            a = recorta(b, 27, 27) if i == 2 else a
        out['Aro%d' % (i + 1)] = a
    return out


def p_senal(brillo):
    s = spr('''
...jiih...
...jiih...
...jiih...
...jiih...
...jiih...
...jiih...
jjjjiihhhh
.jiiiihhg.
..jiiihg..
...jihg...
....ig....'''[1:].replace('\n...jiih...\n...jiih...\n...jiih...\n', '\n...jiih...\n...jiih...\n...jiih...\n'))
    s = spr('''
....jiihg....
....jiihg....
....jiihg....
....jiihg....
....jiihg....
....jiihg....
.jjjjiihgggg.
..jiiiihhhg..
...jiiihhg...
....jiihg....
.....jig.....
......h......''')[:, 1:12]
    if brillo:
        m = (s[:, :, 3] > 0)
        yy, xx = np.mgrid[0:s.shape[0], 0:s.shape[1]]
        raya = m & ((xx + yy) % 9 == 6)
        s[raya, :3] = hx('ffffff')
    else:
        m = (s[:, :, 3] > 0)
        yy, xx = np.mgrid[0:s.shape[0], 0:s.shape[1]]
        raya = m & ((xx + yy) % 9 == 2)
        s[raya, :3] = PAL['j']
    s = borde(s)
    return recorta(s, 13, 15) if s.shape[0] <= 15 else s[:15]


def placa(w, h, tono, jefe=False):
    sombra, color, luz, centro = COLOR3[tono]
    a = np.zeros((h, w, 4), np.uint8)
    y0 = 4 if jefe else 0
    hh = h - y0
    def caja(x0, ya, x1, yb, c, esq):
        for y in range(ya, yb + 1):
            for x in range(x0, x1 + 1):
                if esq and (x in (x0, x1)) and (y in (ya, yb)):
                    continue
                a[y, x, :3] = c; a[y, x, 3] = 255
    caja(0, y0, w - 1, h - 1, CONT, True)
    if jefe:
        caja(1, y0 + 1, w - 2, h - 2, PAL['h'], False)
        a[y0 + 1, 1:w - 1, :3] = PAL['j']; a[y0 + 1:h - 2, 1, :3] = PAL['i']; a[h - 2, 1:w - 1, :3] = PAL['g']; a[y0 + 2:h - 1, w - 2, :3] = PAL['g']
        caja(2, y0 + 2, w - 3, h - 3, centro, False)
        a[y0 + 2:h - 2, 2, :3] = color; a[y0 + 2:h - 2, w - 3, :3] = color
        # corona: tres puntas con su gema, y cuernitos a los lados
        cx = w // 2
        cor = spr('''
h...i...h
ih.iji.hi
ihijCjihg
iiiiCiihg
jiiiiihgg''', {'C': luz})
        cor = borde(cor)
        ch, cw = cor.shape[:2]
        z = a[0:ch, cx - cw // 2:cx - cw // 2 + cw]
        m = cor[:, :, 3] > 0
        z[m] = cor[m]
        a[y0 + 1, 1:w - 1, :3] = np.where((a[y0 + 1, 1:w - 1, :3] == np.array(CONT)).all(1)[:, None], PAL['i'], a[y0 + 1, 1:w - 1, :3])
        for x in (1, w - 2):
            a[y0 - 1, x, :3] = PAL['i']; a[y0 - 1, x, 3] = 255
            a[y0 - 2, x, :3] = PAL['j']; a[y0 - 2, x, 3] = 255
            for (dx, dy) in ((-1, -1), (1, -1), (-1, -2), (1, -2), (0, -3)):
                if 0 <= x + dx < w and a[y0 + dy, x + dx, 3] == 0:
                    a[y0 + dy, x + dx, :3] = CONT; a[y0 + dy, x + dx, 3] = 255
            for dx in (-1, 1):
                if 0 <= x + dx < w and a[y0, x + dx, 3] == 0:
                    pass
    else:
        caja(1, 1, w - 2, h - 2, color, False)
        a[1, 1:w - 1, :3] = luz; a[1:h - 1, 1, :3] = luz; a[h - 2, 1:w - 1, :3] = sombra; a[2:h - 1, w - 2, :3] = sombra
        a[1, 1, :3] = luz; a[h - 2, w - 2, :3] = sombra
        caja(2, 2, w - 3, h - 3, centro, False)
    return a


def p_vencido():
    return recorta(borde(spr('''
.........ij
........ijh
I......ijh.
HI....ijh.I
.ij..ijh.IH
H.ijijh..H.
IH.ijh..HI.
.HH.h..HH..
..HHHHHH...''')), 13, 11)


def p_pregunta():
    return recorta(borde(spr('''
...jiiih...
..jiiiihh..
.jiih.iihg.
.jih...ihg.
.hhg..jihg.
.....jiihg.
....jiihg..
....jihg...
....jihg...
....hhgg...
...........
....jiih...
....jihg...
....hhgg...''')), 15, 17)[:17]


def p_letrero(dibujo):
    a = np.zeros((13, 13, 4), np.uint8)
    for y in range(13):
        for x in range(13):
            d = math.hypot(x - 6, y - 6)
            if d <= 6.3:
                c = PAL['o']
                if d > 5.2:
                    c = PAL['p'] if (x + y) < 12 else PAL['m']
                elif (y % 4 == 1):
                    c = PAL['n']
                a[y, x, :3] = c; a[y, x, 3] = 255
    s = spr(dibujo)
    h, w = s.shape[:2]
    sb = borde(s)
    pon(a, sb, 6, 6, 'cm')
    return borde(a)


def p_liston(rojo):
    w, h = 36, 13
    if rojo:
        C = dict(l=hx('8a1c2c'), m=hx('6e1426'), s=hx('4a0e1c'), o=PAL['i'], q=PAL['g'], d=hx('3a0a16'))
    else:
        C = dict(l=PAPEL[3], m=PAPEL[2], s=PAPEL[1], o=PAPEL[1], q=PAPEL[0], d=PAPEL[0])
    a = np.zeros((h, w, 4), np.uint8)
    def r(x0, y0, x1, y1, c):
        a[y0:y1 + 1, x0:x1 + 1, :3] = c; a[y0:y1 + 1, x0:x1 + 1, 3] = 255
    # las colas dobladas (atrás, más abajo y más oscuras)
    for lado in (0, 1):
        xs = (lambda x: x) if lado == 0 else (lambda x: w - 1 - x)
        for y in range(3, 12):
            corte = abs(y - 7) if y < 12 else 0
            for x in range(0, 8):
                if x < 4 - corte:
                    continue
                X = xs(x)
                a[y, X, :3] = C['s'] if y > 3 else C['m']; a[y, X, 3] = 255
        for y in range(10, 12):
            for x in range(6, 9):
                if x - 6 <= 11 - y + 0:
                    X = xs(x)
                    a[y, X, :3] = C['d']; a[y, X, 3] = 255
    # la banda del frente
    r(5, 1, w - 6, 9, C['m'])
    r(5, 1, w - 6, 1, C['l'])
    r(5, 9, w - 6, 9, C['s'])
    if rojo:
        r(5, 2, w - 6, 2, C['o']); r(5, 8, w - 6, 8, C['q'])
    else:
        r(5, 2, w - 6, 2, C['l'])
    a = borde(a[:, :])
    return a[1:-1, 1:-1] if a.shape[1] > w else a


CIFRA = {
    '0': '.###.#...##...##...##...##...##...#.###.', '1': '..#...##....#....#....#....#....#...###.',
    '2': '.###.#...#....#...#...#...#...#....#####', '3': '.###.#...#....#..##.....#....##...#.###.',
    '4': '...#...##..#.#.#..#.#####...#....#....#.', '5': '######....####.....#....#....##...#.###.',
    '6': '.###.#....#....####.#...##...##...#.###.', '7': '#####....#...#...#....#...#....#....#...',
    '8': '.###.#...##...#.###.#...##...##...#.###.', '9': '.###.#...##...##...#.####....#....#.###.',
}


def numero(L, texto, cx, y, c=(255, 255, 255)):
    """5 x 8 cuadritos cada cifra"""
    w = len(texto) * 6 - 1
    x0 = int(cx - w // 2)
    for i, ch in enumerate(texto):
        g = CIFRA[ch]
        for k, v in enumerate(g):
            if v == '#':
                punto(L, x0 + i * 6 + k % 5, y + k // 5, c)


def piezas():
    P = {}
    P.update(p_flechas())
    P.update(p_aros())
    P['Senal1'] = p_senal(False); P['Senal2'] = p_senal(True)
    for t in 'VAR':
        P['Nivel1' + t] = placa(11, 12, t); P['Nivel2' + t] = placa(19, 12, t)
        P['Jefe1' + t] = placa(17, 16, t, True); P['Jefe2' + t] = placa(25, 16, t, True)
    P['Vencido'] = p_vencido()
    P['Pregunta'] = p_pregunta()
    P['Altar'] = p_letrero('''
..W..
.WVQ.
.VVQ.
WVQQP
.VQP.
..Q..''')
    P['Forja'] = p_letrero('''
.dc....
dccb...
.cb.n..
..ddddc
..bccb.
...cb..
..dccb.''')
    P['Coliseo'] = p_letrero('''
d.....d
.d...d.
..d.d..
...c...
.hc.ch.
hh...hh''')
    P['Liston'] = p_liston(False); P['ListonRojo'] = p_liston(True)
    s = alba(True)
    m = s[:, :, 3] > 0
    dentro = np.zeros_like(m)
    dentro[1:-1, 1:-1] = m[1:-1, 1:-1] & m[:-2, 1:-1] & m[2:, 1:-1] & m[1:-1, :-2] & m[1:-1, 2:]
    s[m & ~dentro, :3] = hx('3a2618')
    P['Alba'] = s
    return P


def lamina(P):
    """acomoda las piezas en una lámina con 2 pixeles vacíos alrededor de cada una"""
    orden = sorted(P.keys(), key=lambda k: (-P[k].shape[0], k))
    for lado_w, lado_h in ((128, 128), (256, 128), (256, 256)):
        S = np.zeros((lado_h, lado_w, 4), np.uint8)
        pos = {}
        x, y, alto = 2, 2, 0
        cabe = True
        for k in orden:
            h, w = P[k].shape[:2]
            if x + w + 2 > lado_w:
                x = 2; y += alto + 4; alto = 0
            if y + h + 2 > lado_h:
                cabe = False; break
            S[y:y + h, x:x + w] = P[k]
            pos[k] = [x * 2, y * 2, w * 2, h * 2]
            x += w + 4; alto = max(alto, h)
        if cabe:
            return S, pos
    raise SystemExit('las piezas no caben')

def pinta_base():
    L = papel()
    tintas(L)
    suelo(L)
    for (x0, y0, x1, y1), v in zip(D['caminos'], (True, False, True, False)):
        camino(L, round(x0), round(y0), round(x1) , round(y1), v)
    senderos(L)
    acantilados(L)
    contorno_mundo(L)
    agua_m = (MAT == '~')
    cosas = []
    selva(L, cosas)
    campamentos(L, cosas)
    templo(L, cosas)
    tumba(L, cosas)
    fortaleza(L, cosas)
    refugio(L, cosas)
    zona_roja(L, cosas)
    pinta_cosas(L, cosas)
    refugio_despues(L)
    agua_m &= (L[:, :, :3] == np.array(AGUA[1])).all(2)
    v_cima(L); v_abismo(L); v_atrio(L); v_nido(L); v_fundicion(L); v_pedestal(L)
    puntos_de_tinta(L)
    ANIMA.append(('pajaro', 135, 110, 0)); ANIMA.append(('pajaro', 100, 128, 1))
    return L, agua_m


def grande(a, k):
    return np.repeat(np.repeat(a, k, 0), k, 1)


PLACA_VALLE = (161, 34)
LETRERO = {'Altar': (105, 180), 'Forja': (145, 178)}    # a un lado de su dibujo: arriba taparían el mercado y el patio de práctica
LISTON = {'Ruinas': (120, 8), 'Refugio': (120, 207), 'ZonaRoja': (120, 303)}
AJUSTE = {'Brujo1': (165, 91), 'Centinela1': (141, 132), 'Centinela2': (90, 147), 'Centinela5': (87, 229), 'Saqueador3': (153, 227), 'Esqueleto2': (104, 278), 'Brujo2': (160, 277)}     # placas de campamento que se mueven un poco para no tapar a su vecino


def lugares_json():
    out = {}
    cuenta = {}
    for c in D['campamentos']:
        t = c['tipo']
        cuenta[t] = cuenta.get(t, 0) + 1
        k = t + str(cuenta[t])
        x0, y0, x1, y1 = LUGARES[k]['caja']
        ancho = 11 if c['nivel'] < 10 else 19
        px_ = min(169 - ancho // 2, x1 + 2 + (ancho - 11) // 2)
        px_, py_ = AJUSTE.get(k, (px_, y1 + 1))
        out[k] = dict(centro=[(x0 + x1) // 2, (y0 + y1) // 2], placa=[px_, py_], caja=[x0, y0, x1, y1], nivel=c['nivel'])
    for k, (px_, py_) in PLACA_JEFE.items():
        x0, y0, x1, y1 = LUGARES[k]['caja']
        out[k] = dict(centro=[(x0 + x1) // 2, (y0 + y1) // 2], placa=[px_, py_], caja=[x0, y0, x1, y1])
    for k in ('Altar', 'Forja', 'Coliseo'):
        x0, y0, x1, y1 = LUGARES[k]['caja']
        out[k] = dict(centro=[(x0 + x1) // 2, (y0 + y1) // 2], placa=list(LETRERO.get(k, ((x0 + x1) // 2, y0 - (5 if k != 'Coliseo' else -22)))), caja=[x0, y0, x1, y1])
    x0, y0, x1, y1 = LUGARES['Valle']['caja']      # la Grieta Helada: su placa va arriba, donde no tapa el acueducto, la cascada ni el Nido
    out['Valle'] = dict(centro=[(x0 + x1) // 2, (y0 + y1) // 2], placa=list(PLACA_VALLE), caja=[x0, y0, x1, y1],
                        nivel=int(re.search(r'Nieve = \{ nivel = (\d+)', lee('shared/Config.luau'))[1]))
    nombres = dict(campanario='PuertaCima', barco='PuertaAbismo', puerta_sellos='PuertaAtrio', pluma_eterna='PuertaNido', elevador='PuertaFundicion')
    for a, b in nombres.items():
        x0, y0, x1, y1 = LUGARES[a]['caja']
        out[b] = dict(centro=[(x0 + x1) // 2, (y0 + y1) // 2], caja=[x0, y0, x1, y1])
    out['PuertaTumba'] = dict(centro=[67, 115], caja=[64, 110, 69, 119])
    out['PuertaFortaleza'] = dict(centro=[173, 115], caja=[170, 110, 176, 120])
    out['liston'] = {k: list(v) for k, v in LISTON.items()}
    return out


def pon_m(L, s, cx, cy):
    """pone una pieza centrada en (cx, cy)"""
    pon(L, s, cx, cy, 'cm')


LETRA = {
    'A': '.###.#...##...#######...##...##...#', 'E': '######....#....####.#....#....#####', 'F': '######....#....####.#....#....#....',
    'G': '.###.#...##....#.####...##...#.###.', 'I': '.###...#....#....#....#....#...###.', 'J': '..###...#....#....#....#.#..#..##..',
    'N': '#...###..###..##.#.##..###..###...#', 'O': '.###.#...##...##...##...##...#.###.', 'R': '####.#...##...#####.#.#..#..#.#...#',
    'S': '.#####....#.....###.....#....#####.', 'U': '#...##...##...##...##...##...#.###.', 'Z': '#####....#...#...#...#...#....#####', ' ': '.' * 35,
}


def hoja_entera(cuadro, P, lug):
    """el mapa con todo puesto, para el LEEME del juego: niveles de verdad y nombres de las zonas"""
    L = cuadro.copy()
    def ponle(nivel, pieza, v, sube):
        n = str(nivel)
        pon_m(L, P['%s%d%s' % (pieza, len(n), 'V' if nivel <= 10 else 'A' if nivel <= 20 else 'R')], *v['placa'])
        numero(L, n, v['placa'][0], v['placa'][1] - sube)
    for v in lug.values():
        if 'nivel' in v:
            ponle(v['nivel'], 'Nivel', v, 4)
    for k, nivel in D['jefes'].items():
        if k != 'JefeAlba':  # ése hay que encontrarlo
            ponle(nivel, 'Jefe', lug[k], 2)
    pon_m(L, P['Pregunta'], 207, 204)
    for k in ('Altar', 'Forja', 'Coliseo'):
        pon_m(L, P[k], *lug[k]['placa'])
    for k, t in (('Ruinas', 'RUINAS'), ('Refugio', 'REFUGIO'), ('ZonaRoja', 'ZONA ROJA')):
        s = P['ListonRojo' if k == 'ZonaRoja' else 'Liston']
        ancho, (cx, cy) = len(t) * 6 + 22, LISTON[k]
        pon_m(L, np.concatenate([s[:, :12], np.repeat(s[:, 12:13], ancho - 24, 1), s[:, -12:]], 1), cx, cy)
        for i, ch in enumerate(t):
            for q, v in enumerate(LETRA[ch]):
                if v == '#':
                    punto(L, cx - len(t) * 3 + i * 6 + q % 5, cy - 4 + q // 5, hx('fff4b0') if k == 'ZonaRoja' else hx('563a28'))
    return L


def encimadas(lug):
    """ninguna placa debe tapar a otra"""
    cajas, mal = {}, []
    for k, v in lug.items():
        if k != 'liston' and 'placa' in v and k not in ('Altar', 'Forja', 'Coliseo'):
            w_ = (25 if k.startswith('Jefe') else (19 if v.get('nivel', 0) >= 10 else 11)); h_ = 16 if k.startswith('Jefe') else 12
            cajas[k] = (v['placa'][0] - w_ // 2, v['placa'][1] - h_ // 2, v['placa'][0] + w_ // 2, v['placa'][1] + h_ // 2)
    ks = list(cajas)
    for i, k in enumerate(ks):
        for o in ks[i + 1:]:
            a, b = cajas[k], cajas[o]
            if a[0] <= b[2] and b[0] <= a[2] and a[1] <= b[3] and b[1] <= a[3]:
                mal.append(k + '+' + o)
    return mal


def rastro(tonos=('e2fff8', '62e8d8', '2ababe', '127a96')):
    """la flecha que corre por el piso: 16 x 16 cuadritos, a x16 para que Roblox no la emborrone"""
    n = 16
    M = np.zeros((n, n), bool)
    for x in range(1, 15):
        y = 2 + int(abs(x - 7.5))
        M[y:y + 6, x] = True
    orilla = M.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            orilla |= np.roll(np.roll(M, dy, 0), dx, 1)
    a = np.zeros((n, n, 4), np.uint8)
    a[:, :, :3] = hx('12102e')  # también bajo lo transparente: así la orilla no se ensucia al achicarla
    a[orilla, 3] = 255
    for x in range(n):
        for i, y in enumerate(np.where(M[:, x])[0]):
            a[y, x, :3] = hx(tonos[0 if i == 0 and x < 8 else 1 if i <= 2 else 2 if i <= 4 else 3])
    return grande(a, 16)


def escribe_lamina(pos, lug):
    """lo que lee el juego: dónde está cada lugar en el dibujo y cada pieza en su lámina"""
    lista = lambda v: '{ ' + ', '.join(str(int(x)) for x in v) + ' }'
    puertas = {k[6:]: v['centro'] for k, v in lug.items() if k in ('PuertaCima', 'PuertaAbismo', 'PuertaAtrio', 'PuertaNido', 'PuertaFundicion')}
    o = ['--!strict',
         '-- Dónde está cada cosa en el mapa pintado (en cuadritos del dibujo) y cada pieza en la lámina UiMapa (en pixeles de la imagen). Lo escribe',
         '-- modelos/mapa.py: no se edita a mano. `placa`: el centro de la placa de su nivel; `caja`: lo que se toca.',
         'return {', '\tPiezas = {']
    o += ['\t\t%s = %s,' % (k, lista(v)) for k, v in sorted(pos.items())]
    o += ['\t} :: { [string]: { number } },', '\tLugares = {']
    o += ['\t\t%s = { centro = %s, placa = %s, caja = %s },' % (k, lista(v['centro']), lista(v['placa']), lista(v['caja']))
          for k, v in lug.items() if k != 'liston' and not k.startswith('Puerta')]
    o += ['\t} :: { [string]: { centro: { number }, placa: { number }, caja: { number } } },',
          '\tListon = { ' + ', '.join('%s = %s' % (k, lista(v)) for k, v in lug['liston'].items()) + ' } :: { [string]: { number } },',
          '\t-- Por dónde se entra a los lugares que quedan aparte.',
          '\tPuertas = { ' + ', '.join('%s = %s' % (k, lista(v)) for k, v in puertas.items()) + ' } :: { [string]: { number } },', '}', '']
    with open(os.path.join(JUEGO, 'src/client/Menu/LaminaMapa.luau'), 'w', encoding='utf-8') as f:
        f.write('\n'.join(o))


if __name__ == '__main__':
    salida = sys.argv[1] if len(sys.argv) > 1 else AQUI
    os.makedirs(os.path.join(salida, 'imagenes'), exist_ok=True)
    def guarda(nombre, a):
        Image.fromarray(a).save(os.path.join(salida, 'imagenes', nombre + '.png'))
    L, agua_m = pinta_base()
    cuadros = [anima(L, f, agua_m) for f in range(4)]
    guarda('MapaMundo', grande(np.concatenate(cuadros[:2], 1), 2))
    guarda('MapaMundoB', grande(np.concatenate(cuadros[2:], 1), 2))
    P = piezas()
    S, pos = lamina(P)
    guarda('UiMapa', grande(S, 2))
    guarda('Rastro', rastro())  # turquesa: al lugar que elegiste en el mapa
    guarda('RastroOro', rastro(('fff8ce', 'f8cb4a', 'de9226', '96541c')))  # dorada: a lo que toca en tu misión
    lug = lugares_json()
    escribe_lamina(pos, lug)
    Image.fromarray(grande(hoja_entera(cuadros[0], P, lug), 4)).save(os.path.join(JUEGO, 'imagenes', 'mapa.png'), optimize=True)
    mal = encimadas(lug)
    print('mapa pintado; placas encimadas:', ', '.join(mal) or 'ninguna')
    sys.exit(1 if mal else 0)
