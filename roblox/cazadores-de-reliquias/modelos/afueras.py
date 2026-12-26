# Lo que rodea al refugio, de acantilado a acantilado: de qué es el suelo en cada cuadro de 4 studs y qué hay encima.
#   python afueras.py                 # escribe src/shared/Afueras.luau
#   python afueras.py plano.png       # además lo dibuja visto desde arriba, para revisarlo
#   (espacio) no se toca: el refugio y sus calzadas   p pasto   t tierra   s surcos   q quemado
# Los senderos empiezan justo donde acaban los del refugio: eso lo lee de src/shared/Aldea.luau, cuyo plano se corrige a mano, letra por letra.
import math
import os
import random
import re
import sys

JUEGO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
X0, Z0, LADO = -202, -80, 4
NX, NZ = 101, 55

# lo sembrado: x0 z0 x1 z1, qué planta, paso entre plantas y entre surcos
CAMPOS = [(110, -40, 146, -12, 'FlorA', 3.4, 4), (110, -4, 146, 24, 'Junco', 3.7, 4), (110, 32, 146, 60, 'FlorB', 3.4, 4)]
# una por cada jefe que abre la puerta, de dos en dos a los lados del camino
ESTELAS = [(x, z) for x in (-101, -111, -121, -131) for z in (-13.5, 13.5)]
PLATANAR = [(158 + 12 * a + (b % 2) * 3, -34 + 12.5 * b) for b in range(5) for a in range(3)]
SIN_PLATANO = (2, 5, 9, 12, 14)
# qué x z giro talla
COSAS = '''
ArbolA 186 -62 20 1
ArbolB 172 -70 80 .95
ArbolC 158 -60 200 .9
ArbolA 126 -58 140 .9
ArbolB 194 -34 0 .9
ArbolC 192 18 45 .95
ArbolA 192 88 100 1
ArbolB 174 98 0 .9
Palmera 152 86 30 1
ArbolC 128 78 250 .9
ArbolB 112 96 190 .85
ArbolC 95 4 60 .8
Palmera 95 44 160 .85
ArbolA -176 -54 40 1
ArbolB -156 -44 200 .95
ArbolC -186 -34 0 .9
ArbolA -112 -50 280 .95
Palmera -132 -66 0 1
ArbolB -109 -30 100 .85
ArbolC -128 -30 30 .85
ArbolA -184 42 300 1
ArbolB -168 98 60 .95
ArbolC -116 32 150 .85
ArbolA -128 84 220 .95
ArbolB -112 58 10 .9
Palmera -186 88 90 .95
ArbolSeco 34 118 0 .9
ArbolSeco -30 116 130 .85
ArbolSeco 86 122 60 1
ArbolSeco -92 124 200 1
ArbolSeco 140 118 300 .9
ArbolSeco -146 120 20 .95
ArbolMuerto 176 124 40 .8
ArbolMuerto -188 122 160 .75
PenascoA 195 -50 30 1
PenascoB 184 66 100 1
PenascoA -192 66 200 1
PenascoB -140 -34 60 1
PenascoB -90 108 20 .9
PenascoA 60 122 140 .9
Valla 109 -36 90 1
Valla 109 -28 90 1
Valla 109 -16 90 1
Valla 109 0 90 1
Valla 109 8 90 1
Valla 109 20 90 1
Valla 109 36 90 1
Valla 109 44 90 1
Valla 109 56 90 1
CasaA 176 52 90 1
Carreta 154 68 -30 1
Costales 165 64 150 1
Empalizada 22 128 0 1
Empalizada 30 128 0 1
Empalizada 38 128 0 1
Empalizada 70 129 0 1
Empalizada 78 129 0 1
Empalizada 108 128 0 1
Empalizada 116 128 0 1
Empalizada 156 129 0 1
Empalizada -22 128 0 1
Empalizada -30 128 0 1
Empalizada -38 128 0 1
Empalizada -66 129 0 1
Empalizada -74 129 0 1
Empalizada -110 128 0 1
Empalizada -118 128 0 1
Empalizada -162 129 0 1
Barricada 17 118 -60 1
Barricada -17 114 55 1
Barricada 52 130 12 1
Barricada -52 131 -10 1
CraneoBestia -62 114 150 .7
Estandarte 15.5 126 0 1
Estandarte -15.5 126 0 1
'''.split('\n')[1:-1]
NATURALES = ('ArbolA', 'ArbolB', 'ArbolC', 'Palmera', 'ArbolSeco', 'ArbolMuerto', 'PenascoA', 'PenascoB')
MIDE = dict(CasaA=(18, 16), Costales=(8, 5.6), Valla=(8, .75), ArbolA=(20.4, 20.8), ArbolB=(12.8, 14.3), ArbolC=(11.5, 10.4), Palmera=(13, 11.6),
            ArbolSeco=(7.5, 4.1), ArbolMuerto=(16.4, 16.5), PenascoA=(12, 10.6), PenascoB=(8.4, 8), Carreta=(11.4, 6.4), Empalizada=(8, 1.5),
            Barricada=(9, 4.4), CraneoBestia=(13.6, 15.3), Estandarte=(5, 1.5))


def azar(i, j, k):
    random.seed((i * 73856093) ^ (j * 19349663) ^ (k * 83492791))
    return random.random()


def ruido(x, z, s, k):
    """manchas suaves de tamaño `s`, de -1 a 1"""
    i, j = math.floor(x / s), math.floor(z / s)
    fx, fz = x / s - i, z / s - j
    fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
    a = azar(i, j, k) * (1 - fx) + azar(i + 1, j, k) * fx
    b = azar(i, j + 1, k) * (1 - fx) + azar(i + 1, j + 1, k) * fx
    return (a * (1 - fz) + b * fz) * 2 - 1


# Qué tan adentro está (x, z) de cada forma; negativo, afuera.
def disco(x, z, cx, cz, r):
    return r - math.hypot(x - cx, z - cz)


def caja(x, z, x0, z0, x1, z1):
    return min(x - x0, x1 - x, z - z0, z1 - z)


def tramo(x, z, a, b, r):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = max(0, min(1, ((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz)))
    return r - math.hypot(x - a[0] - dx * t, z - a[1] - dz * t)


def letra(x, z, dentro):
    if abs(x) <= 90 and z <= 80:
        return ' '
    if abs(x) < 94 and z < 80 and dentro[int((z + 80) // LADO)][0 if x < 0 else -1] == 't':
        return 't'  # donde sale un sendero de adentro
    if abs(x) <= 11:
        return ' '  # el camino a la zona roja
    if x < -87 and x > -136 and abs(z) <= 9.5:
        return ' '  # el camino a la puerta de los sellos
    if x <= -134 and abs(z) <= 21 and x > -165:
        return ' '  # la puerta
    if caja(x, z, 133, -80, 152, -76) > 0:
        return ' '  # el elevador
    if any(caja(x, z, *c[:4]) > 0 for c in CAMPOS):
        return 's'
    tierra = max(
        caja(x, z, 90, -48, 96, -20), tramo(x, z, (92, -34), (104, -34), 7),  # donde sale el sendero del patio
        tramo(x, z, (100, -42), (112, -66), 4.6), tramo(x, z, (112, -66), (130, -76), 4.4),  # al elevador
        tramo(x, z, (101, -40), (101, 62), 4.2),  # por la orilla de las huertas
        tramo(x, z, (101, 28), (156, 28), 3.4), tramo(x, z, (156, 28), (166, 46), 4), disco(x, z, 159, 49, 9),  # entre campos, hasta la troje
        tramo(x, z, (101, 62), (92, 88), 4.2), tramo(x, z, (92, 88), (60, 104), 4.2), tramo(x, z, (60, 104), (12, 108), 4.2),  # al sur
        tramo(x, z, (-12, 104), (-58, 100), 4), tramo(x, z, (-58, 100), (-98, 76), 4), tramo(x, z, (-98, 76), (-93, 40), 4),
        tramo(x, z, (-93, 40), (-93, 10), 3.6), tramo(x, z, (-90, -54), (-97, -46), 5), tramo(x, z, (-97, -46), (-94, -10), 3.8))  # a las estelas
    if tierra + (ruido(x, z, 11, 1) * 3.2 + ruido(x, z, 5, 2) * 1.4) * 0.4 > 0:
        return 't'
    # entre más cerca de la zona roja, más quemado
    if z > 96 and ruido(x, z, 17, 5) * 0.55 + ruido(x, z, 7, 6) * 0.35 + (z - 124) / 26 > 0:
        return 'q'
    return 'p'


def limpia(f):
    """un cuadro suelto toma la letra de sus vecinos"""
    g = [list(r) for r in f]
    for i in range(NZ):
        for k in range(NX):
            if f[i][k] in ' s':
                continue
            v = [f[i + a][k + b] for a, b in ((-1, 0), (1, 0), (0, -1), (0, 1)) if 0 <= i + a < NZ and 0 <= k + b < NX and f[i + a][k + b] not in ' s']
            if v and v.count(f[i][k]) <= 1 and len(v) > 2:
                g[i][k] = max(sorted(set(v)), key=v.count)
    return [''.join(r) for r in g]


def plano():
    with open(os.path.join(JUEGO, 'src/shared/Aldea.luau'), encoding='utf-8') as f:
        dentro = re.findall(r'^\t"([.ctap]{45})",$', f.read(), re.M)
    assert len(dentro) == 40, 'no se entendió el plano del refugio'
    filas = [''.join(letra(X0 + (k + 0.5) * LADO, Z0 + (i + 0.5) * LADO, dentro) for k in range(NX)) for i in range(NZ)]
    for _ in range(3):
        filas = limpia(filas)
    for i, r in enumerate(dentro):  # los de adentro siempre siguen, aunque sea un cuadro
        for x, c in ((-92, r[0]), (92, r[-1])):
            if c == 't':
                k = int((x - X0) // LADO)
                filas[i] = filas[i][:k] + 't' + filas[i][k + 1:]
    return filas


def cosas():
    l = [c.split() for c in COSAS]
    return l + [['Platanera', round(x, 1), z, (i * 77) % 360, 1 if i % 3 else .9] for i, (x, z) in enumerate(PLATANAR) if i not in SIN_PLATANO]


def numero(s):
    v = float(s)
    return str(int(v)) if v == int(v) else repr(v)


def escribe(filas):
    renglones, renglon, grupo = [], '', None
    for q, x, z, giro, talla in cosas():
        e = '{ "%s", %s, %s, %s, %s }, ' % (q, numero(x), numero(z), numero(giro), numero(talla))
        g = 'arbol' if q in NATURALES else q
        if len(renglon) + len(e) > 150 or (g != grupo and renglon):
            renglones.append('\t' + renglon.rstrip())
            renglon = ''
        grupo = g
        renglon += e
    renglones.append('\t' + renglon.rstrip())
    campos = '\n'.join('\t{ x0 = %d, z0 = %d, x1 = %d, z1 = %d, que = "%s", paso = %s, surco = %d },' % c for c in CAMPOS)
    estelas = ', '.join('{ %s, %s }' % (numero(x), numero(z)) for x, z in ESTELAS)
    with open(os.path.join(JUEGO, 'src/shared/Afueras.luau'), 'w', encoding='utf-8') as f:
        f.write('''--!strict
-- Lo que rodea al refugio, de acantilado a acantilado: al este, las huertas y su troje; al oeste, el camino de las ocho estelas, que lleva a
-- la puerta del último; al sur, la orilla quemada y lo que queda de su empalizada. Lo que choca lo levanta el servidor (EscenarioRefugio);
-- el suelo, lo sembrado y el pasto los pone cada pantalla (Vecindario). Lo escribe modelos/afueras.py: los cambios se hacen allá.
local Aldea = require(script.Parent:WaitForChild("Aldea"))
local Afueras = {}

-- `p` pasto   `t` tierra   `s` surcos   `q` quemado. En los espacios no hay nada suyo: son el refugio y sus calzadas.
Afueras.Plano = {
	x0 = %d, z0 = %d,
	filas = {
%s
	},
} :: Aldea.Plano

-- Qué, dónde (x, z), hacia dónde da su frente (grados) y de qué tamaño.
Afueras.Cosas = {
%s
} :: { { any } }

-- Una por cada jefe que abre la puerta, en el orden de Config.Sellos: de dos en dos, desde el refugio. x, z.
Afueras.Estelas = { %s }

-- `paso`: entre planta y planta. `surco`: entre renglón y renglón.
export type Campo = { x0: number, z0: number, x1: number, z1: number, que: string, paso: number, surco: number }
Afueras.Campos = {
%s
} :: { Campo }

return Afueras
''' % (X0, Z0, '\n'.join('\t\t"' + f + '",' for f in filas), '\n'.join(renglones), estelas, campos))


def dibuja(filas, salida):
    from PIL import Image, ImageDraw, ImageFont
    e = 4  # pixeles por stud
    colores = {' ': (90, 90, 100), 'p': (120, 144, 78), 't': (176, 136, 90), 's': (120, 84, 56), 'q': (82, 62, 60)}
    im = Image.new('RGB', (NX * LADO * e, NZ * LADO * e))
    d, letras = ImageDraw.Draw(im, 'RGBA'), ImageFont.load_default(11)

    def p(x, z):
        return (x - X0) * e, (z - Z0) * e
    for i, r in enumerate(filas):
        for k, c in enumerate(r):
            x, z = p(X0 + k * LADO, Z0 + i * LADO)
            d.rectangle((x, z, x + LADO * e - 1, z + LADO * e - 1), fill=colores[c])
    todo = [(q, float(x), float(z), float(g), float(t), MIDE.get(q, (10, 10))) for q, x, z, g, t in cosas()]
    todo += [('estela', x, z, 0 if z > 0 else 180, 1, (7.2, 4)) for x, z in ESTELAS]
    for q, x, z, g, t, (w, f) in todo:
        a = math.radians(g)
        puntas = [p(x + (u * math.cos(a) + v * math.sin(a)) * t, z + (v * math.cos(a) - u * math.sin(a)) * t)
                  for u, v in ((-w / 2, -f / 2), (w / 2, -f / 2), (w / 2, f / 2), (-w / 2, f / 2))]
        d.polygon(puntas, fill=(60, 140, 60, 150) if q in NATURALES or q == 'Platanera' else (200, 170, 110, 190), outline=(30, 20, 30))
        d.line((*p(x, z), *p(x - math.sin(a) * f / 2 * t, z - math.cos(a) * f / 2 * t)), fill=(255, 255, 255), width=2)  # hacia dónde da
        d.text((p(x, z)[0] - 14, p(x, z)[1] - 5), q[:9], fill=(10, 10, 20), font=letras)
    im.save(salida)


if __name__ == '__main__':
    f = plano()
    escribe(f)
    if len(sys.argv) > 1:
        dibuja(f, sys.argv[1])
    print({c: sum(r.count(c) for r in f) for c in 'ptsq'}, len(cosas()), 'cosas')
