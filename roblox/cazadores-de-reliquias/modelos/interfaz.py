# Piezas de pixel art del menú y de la pantalla de juego: marcos de piedra, botones, tarjetas, pedestal…
# Se corre:  python -I interfaz.py      -> imagenes/UiPiezas.png (lámina), UiMuro, UiPuerta, UiCanto (baldosas), UiPiezas_hoja.png (para verla)
#                                          UiHud.png (medallones de la pantalla de juego: su orden está en src/client/Piezas.luau)
#                                          y src/client/Menu/Lamina.luau (dónde está cada pieza: el juego la lee de ahí)
# Cada pieza se pinta a 1 pixel = 1 cuadrito y se guarda al doble, igual que los iconos (así 1 pixel de la imagen = 1 punto de pantalla
# con el menú a escala 1). Las piezas de 9 partes llevan su corte y 2 cuadritos de margen alrededor para que no se manchen entre sí.
import os, sys
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))


def hx(s, a=255):
    s = s.lstrip('#')
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


CONT = hx('1d1426')  # el mismo contorno de los iconos
NADA = (0, 0, 0, 0)
# cuatro tonos de sombra a brillo, los mismos materiales que usan los iconos
PIEDRA = [hx(c) for c in ('34364e', '666a82', '989cae', 'c8ccd6')]
ROCA = [hx(c) for c in ('241f38', '34304e', '4a4868', '666a82')]  # piedra en penumbra: paneles
ORO = [hx(c) for c in ('8f4a1c', 'd98f27', 'f8cb4a', 'fff4b0')]
TURQ = [hx(c) for c in ('125c6c', '1fb0ae', '62e8d8', 'd2fff6')]
MUSGO = [hx(c) for c in ('1f5a32', '3c9c3e', '86d84e', 'e0ff9a')]
ROJO = [hx(c) for c in ('6e1426', 'c2263a', 'f0564a', 'ffb08a')]
VERDE = [hx(c) for c in ('1f5a32', '3c9c3e', '86d84e', 'e0ff9a')]
MADERA = [hx(c) for c in ('3f2a26', '6f4631', '9a673d', 'c48f58')]
PAPEL = [hx(c) for c in ('7a5c3c', 'c8a870', 'ecd8a0', 'fff6d0')]
APAGADO = [hx(c) for c in ('26263a', '3a3b50', '4c4e66', '5e6078')]
FONDO = hx('1b1630')  # el hueco de los paneles
FONDO2 = hx('14102a')  # sombra dentro del hueco
BLANCOS = [hx(c) for c in ('8c8c98', 'c4c4cc', 'ffffff', 'ffffff')]  # para teñir con ImageColor3


def lienzo(w, h, c=NADA):
    a = np.zeros((h, w, 4), np.uint8)
    a[:, :] = c
    return a


def rect(a, x0, y0, x1, y1, c):
    """de (x0, y0) a (x1, y1) sin incluir el final; negativos cuentan desde la orilla"""
    h, w = a.shape[:2]
    x0, x1 = (x0 if x0 >= 0 else w + x0), (x1 if x1 > 0 else w + x1)
    y0, y1 = (y0 if y0 >= 0 else h + y0), (y1 if y1 > 0 else h + y1)
    a[max(0, y0):max(0, y1), max(0, x0):max(0, x1)] = c


def px(a, x, y, c):
    h, w = a.shape[:2]
    x, y = (x if x >= 0 else w + x), (y if y >= 0 else h + y)
    if 0 <= x < w and 0 <= y < h:
        a[y, x] = c


# Esquinas de pixel art: cuántos pixeles se comen en cada fila, de la orilla hacia dentro.
ESQ = {0: [], 1: [1], 2: [2, 1], 3: [3, 2, 1], 4: [4, 2, 1, 1], 5: [5, 3, 2, 1, 1], 6: [6, 4, 3, 2, 1, 1],
       8: [8, 6, 4, 3, 2, 2, 1, 1], 12: [12, 9, 7, 6, 5, 4, 3, 2, 2, 1, 1, 1]}


def tapete(w, h, r):
    """máscara de un rectángulo de esquinas redondeadas a pixel"""
    m = np.ones((h, w), bool)
    for i, n in enumerate(ESQ[r]):
        for y in (i, h - 1 - i):
            m[y, :n] = False
            m[y, w - n:] = False
    return m


def tapete2(w, h, arriba, abajo):
    m = np.ones((h, w), bool)
    for i, n in enumerate(ESQ[arriba]):
        m[i, :n] = False
        m[i, w - n:] = False
    for i, n in enumerate(ESQ[abajo]):
        m[h - 1 - i, :n] = False
        m[h - 1 - i, w - n:] = False
    return m


def encoger(m, n=1):
    """la máscara, n pixeles más adentro (vecindad de 4)"""
    for _ in range(n):
        q = m.copy()
        q[1:, :] &= m[:-1, :]
        q[:-1, :] &= m[1:, :]
        q[:, 1:] &= m[:, :-1]
        q[:, :-1] &= m[:, 1:]
        q[0, :] = q[-1, :] = False
        q[:, 0] = q[:, -1] = False
        m = q
    return m


def pinta(a, m, c):
    a[m] = c


def bisel(a, m, grosor, tonos, hundido=False):
    """Un aro de `grosor` pixeles dentro de la máscara: luz arriba y a la izquierda, sombra abajo y a la derecha."""
    dentro = encoger(m, grosor)
    aro = m & ~dentro
    h, w = m.shape
    yy, xx = np.mgrid[0:h, 0:w]
    # ¿de qué lado está cada pixel del aro? el más cercano a su orilla
    arriba, abajo = np.zeros_like(m), np.zeros_like(m)
    izq, der = np.zeros_like(m), np.zeros_like(m)
    for k in range(grosor):
        cap = encoger(m, k) & ~encoger(m, k + 1)
        s = np.roll(encoger(m, k), 1, 0)
        s[0, :] = False
        arriba |= cap & ~s
        s = np.roll(encoger(m, k), -1, 0)
        s[-1, :] = False
        abajo |= cap & ~s
        s = np.roll(encoger(m, k), 1, 1)
        s[:, 0] = False
        izq |= cap & ~s
        s = np.roll(encoger(m, k), -1, 1)
        s[:, -1] = False
        der |= cap & ~s
    luz, medio, sombra = (tonos[3], tonos[2], tonos[1]) if not hundido else (tonos[0], tonos[1], tonos[2])
    if hundido:
        luz, sombra = tonos[0], tonos[2]
    a[aro] = medio
    a[aro & (izq | arriba)] = luz
    a[aro & (der | abajo)] = sombra
    a[aro & arriba & der] = medio
    a[aro & abajo & izq] = medio
    return dentro


# ------------------------------------------------------------------ piezas de 9 partes
def losa(w=28, h=28, moho=False):
    """Panel grande: piedra tallada, filo de oro y hueco oscuro."""
    a = lienzo(w, h)
    m = tapete(w, h, 3)
    pinta(a, m, CONT)
    d = bisel(a, encoger(m), 3, PIEDRA)
    # vetas de la piedra: unos pixeles más oscuros en el aro (sólo en las esquinas, que no se estiran)
    for x, y in ((3, 2), (4, 2), (2, 5), (w - 5, h - 3), (w - 3, h - 6), (w - 6, 2), (2, h - 5)):
        if a[y, x][3] and tuple(a[y, x]) != CONT:
            px(a, x, y, PIEDRA[1])
    pinta(a, d, CONT)
    d2 = encoger(d)
    pinta(a, d2, ORO[1])  # filo de oro
    d3 = encoger(d2)
    # el oro brilla arriba y se apaga abajo
    oro = d2 & ~d3
    yy = np.mgrid[0:h, 0:w][0]
    a[oro & (yy < h // 2)] = ORO[2]
    a[oro & (yy >= h - 6)] = ORO[0]
    for x, y in ((5, 5), (w - 6, 5)):
        px(a, x, y, ORO[3])
    pinta(a, d3, CONT)
    d4 = encoger(d3)
    pinta(a, d4, FONDO)
    # sombra que cae del marco sobre el hueco
    s = d4 & ~np.roll(d4, 1, 0)
    a[s] = FONDO2
    # remaches de oro en las esquinas
    for cx, cy in ((2, 2), (w - 4, 2), (2, h - 4), (w - 4, h - 4)):
        rect(a, cx, cy, cx + 2, cy + 2, ORO[1])
        px(a, cx, cy, ORO[3])
        px(a, cx + 1, cy + 1, ORO[0])
    return a


def losa_lisa(w=20, h=20):
    """Panel chico (tiras, letreros): piedra en penumbra con filo claro."""
    a = lienzo(w, h)
    m = tapete(w, h, 2)
    pinta(a, m, CONT)
    d = bisel(a, encoger(m), 2, [ROCA[1], ROCA[2], ROCA[3], PIEDRA[2]])
    pinta(a, d, CONT)
    d2 = encoger(d)
    pinta(a, d2, ROCA[0])
    s = d2 & ~np.roll(d2, 1, 0)
    a[s] = FONDO2
    return a


def hueco(w=16, h=16, color=None):
    """Ranura hundida donde va una cosa."""
    a = lienzo(w, h)
    m = tapete(w, h, 2)
    pinta(a, m, CONT)
    d = encoger(m)
    pinta(a, d, hx('100c20'))
    d2 = encoger(d)
    pinta(a, d2, color or hx('241d3c'))
    # luz en la orilla de abajo y la derecha: se ve hundido
    aro = d & ~d2
    s = np.roll(d, -1, 0)
    s[-1, :] = False
    a[aro & ~s] = ROCA[2]
    s = np.roll(d, -1, 1)
    s[:, -1] = False
    a[aro & ~s] = ROCA[1]
    return a


def boton(tonos, hundido=False, w=16, h=18, letra=None):
    """Botón con canto: se ve alto; hundido baja 2 pixeles y pierde el canto."""
    a = lienzo(w, h)
    if hundido:
        m = np.zeros((h, w), bool)
        m[2:, :] = tapete(w, h - 2, 2)
        pinta(a, m, CONT)
        d = encoger(m)
        pinta(a, d, tonos[1])
        d2 = encoger(d)
        pinta(a, d2, tonos[1])
        s = d & ~np.roll(d, 1, 0)
        a[s] = tonos[0]
        return a
    m = tapete(w, h, 2)
    pinta(a, m, CONT)
    d = encoger(m)
    pinta(a, d, tonos[0])  # el canto
    cara = d.copy()
    cara[h - 4:, :] = False
    pinta(a, cara, tonos[2])
    # luz arriba, sombra abajo de la cara
    s = cara & ~np.roll(cara, 1, 0)
    a[s] = tonos[3]
    s = cara & ~np.roll(cara, -1, 0)
    a[s] = tonos[1]
    px(a, 2, 2, tonos[3])
    px(a, -3, 2, tonos[3])
    return a


def pestana(elegida, w=20, h=20):
    """Pestaña del riel de la izquierda. La elegida se une al panel de su derecha."""
    a = lienzo(w, h)
    if elegida:
        m = tapete(w + 3, h, 3)[:, :w]
        pinta(a, m, CONT)
        d = encoger(tapete(w + 3, h, 3))[:, :w]
        dentro = bisel(a, d, 2, PIEDRA)
        dentro[:, w - 2:] = d[:, w - 2:]
        pinta(a, dentro, ROCA[1])
        rect(a, 1, 4, 3, -4, TURQ[2])  # la luz turquesa de la que está abierta
        rect(a, 1, 4, 2, -4, TURQ[3])
        px(a, 2, 3, TURQ[1])
        px(a, 2, -4, TURQ[1])
    else:
        m = tapete(w, h, 3)
        pinta(a, m, CONT)
        d = bisel(a, encoger(m), 1, [ROCA[0], ROCA[1], ROCA[2], ROCA[3]])
        pinta(a, d, ROCA[0])
    return a


def tarjeta(w=20, h=20):
    """Fondo de una tarjeta (lo que no cambia de color)."""
    a = lienzo(w, h)
    m = tapete(w, h, 2)
    pinta(a, m, CONT)
    d = encoger(m, 3)
    pinta(a, d, hx('2a2346'))
    s = d & ~np.roll(d, 1, 0)
    a[s] = hx('1c1734')
    return a


def tarjeta_filo(w=20, h=20):
    """El marco de la tarjeta en blancos: se tiñe del color de la rareza."""
    a = lienzo(w, h)
    m = encoger(tapete(w, h, 2))
    d = encoger(m, 2)
    aro = m & ~d
    a[aro] = BLANCOS[1]
    fuera = m & ~encoger(m)
    yy, xx = np.mgrid[0:h, 0:w]
    a[fuera & ((yy < h // 2) | (xx < 2))] = BLANCOS[2]
    a[fuera & (yy >= h - 3)] = BLANCOS[0]
    dentro = encoger(m) & ~d
    a[dentro] = BLANCOS[0]
    a[dentro & (yy >= h - 4)] = BLANCOS[1]
    return a


def tarjeta_fondo_rareza(w=20, h=20):
    """Velo de color dentro de la tarjeta (blanco tenue que se tiñe): más fuerte abajo."""
    a = lienzo(w, h)
    d = encoger(tapete(w, h, 2), 3)
    yy, xx = np.mgrid[0:h, 0:w]
    # tramado a cuadros en la mitad de abajo
    a[d & (yy >= h - 7) & ((xx + yy) % 2 == 0)] = (255, 255, 255, 70)
    a[d & (yy >= h - 5)] = (255, 255, 255, 70)
    a[d & (yy >= h - 5) & ((xx + yy) % 2 == 0)] = (255, 255, 255, 110)
    return a


def eleccion(w=20, h=20):
    """Cuatro esquinas blancas alrededor de lo elegido (se tiñen de oro o del color que toque)."""
    a = lienzo(w, h)
    for sx in (0, 1):
        for sy in (0, 1):
            for i in range(6):
                for j in range(6):
                    if (i < 2 or j < 2) and not (i == 0 and j == 0):
                        x = i if sx == 0 else w - 1 - i
                        y = j if sy == 0 else h - 1 - j
                        orilla = (i == 5 and j < 2) or (j == 5 and i < 2)
                        a[y, x] = (255, 255, 255, 255) if not orilla else (200, 200, 210, 255)
    return a


def barra(llena, w=12, h=8):
    a = lienzo(w, h)
    m = tapete(w, h, 2)
    if not llena:
        pinta(a, m, CONT)
        d = encoger(m)
        pinta(a, d, hx('100c20'))
        s = d & ~np.roll(d, -1, 0)
        a[s] = ROCA[1]
        return a
    d = encoger(m)
    pinta(a, d, BLANCOS[1])
    s = d & ~np.roll(d, 1, 0)
    a[s] = BLANCOS[2]
    s = d & ~np.roll(d, -1, 0)
    a[s] = BLANCOS[0]
    return a


def pergamino(w=28, h=28):
    a = lienzo(w, h)
    m = tapete(w, h, 3)
    # orilla rota: unos pixeles menos aquí y allá (en las esquinas)
    for x, y in ((0, 5), (1, 6), (w - 1, 4), (w - 1, 5), (5, 0), (6, 0), (w - 7, h - 1), (w - 6, h - 1), (0, h - 7), (w - 1, h - 6)):
        m[y, x] = False
    pinta(a, m, CONT)
    d = encoger(m)
    pinta(a, d, PAPEL[1])
    d2 = encoger(d)
    pinta(a, d2, PAPEL[2])
    s = d & ~np.roll(d, -1, 0)
    a[s] = PAPEL[0]
    s = d & ~np.roll(d, -1, 1)
    a[s] = PAPEL[0]
    for x, y in ((4, 3), (5, 3), (3, 4), (w - 5, h - 4), (w - 4, h - 5), (w - 6, 3), (3, h - 5)):
        px(a, x, y, PAPEL[1])
    return a


def repisa(w=28, h=12):
    """Tabla de madera con sus ménsulas: se estira a lo ancho."""
    a = lienzo(w, h)
    rect(a, 0, 0, w, 6, CONT)
    rect(a, 1, 1, w - 1, 5, MADERA[2])
    rect(a, 1, 1, w - 1, 2, MADERA[3])
    rect(a, 1, 4, w - 1, 5, MADERA[1])
    for x in (3, w - 6):  # ménsulas de oro
        rect(a, x - 1, 5, x + 4, 11, CONT)
        rect(a, x, 6, x + 3, 10, ORO[1])
        rect(a, x, 6, x + 1, 10, ORO[2])
        px(a, x + 2, 9, ORO[0])
        px(a, x - 1, 10, NADA)
        px(a, x + 3, 10, NADA)
    for x in (9, 13, 18):
        px(a, x, 3, MADERA[1])
    return a


def linea(w=20, h=5):
    """Raya de oro con un rombo en medio (se estira de los lados)."""
    a = lienzo(w, h)
    rect(a, 0, 2, w, 3, ORO[1])
    rect(a, 0, 2, 2, 3, ORO[0])
    rect(a, w - 2, 2, w, 3, ORO[0])
    c = w // 2
    for dx, dy in ((0, -2), (-1, -1), (0, -1), (1, -1), (-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0), (-1, 1), (0, 1), (1, 1), (0, 2)):
        px(a, c + dx, 2 + dy, ORO[2])
    px(a, c, 2, ORO[3])
    px(a, c, 0, ORO[1])
    px(a, c, 4, ORO[0])
    return a


def arco(w=40, h=40):
    """Nicho donde se para el héroe: un arco de piedra con el fondo en penumbra."""
    a = lienzo(w, h)
    m = tapete2(w, h, 12, 2)
    pinta(a, m, CONT)
    d = bisel(a, encoger(m), 2, PIEDRA)
    pinta(a, d, CONT)
    d2 = encoger(d)
    pinta(a, d2, hx('17122c'))
    # dovelas: rayitas en el arco
    for x, y in ((6, 5), (7, 4), (w - 7, 5), (w - 8, 4), (12, 2), (w - 13, 2), (3, 10), (w - 4, 10)):
        if tuple(a[y, x]) != CONT and a[y, x][3]:
            px(a, x, y, PIEDRA[0])
    return a


# ------------------------------------------------------------------ piezas sueltas
def pedestal():
    """Pedestal de piedra con filo de oro y glifos turquesa (72 x 30)."""
    w, h = 72, 30
    a = lienzo(w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    # tapa ovalada
    cx, cy = (w - 1) / 2, 7
    tapa = ((xx - cx) / 35.5) ** 2 + ((yy - cy) / 7.2) ** 2 <= 1
    cuerpo = (np.abs(xx - cx) <= 31) & (yy >= 7) & (yy <= 22)
    base = ((xx - cx) / 33.5) ** 2 + ((yy - 22) / 6.5) ** 2 <= 1
    todo = tapa | cuerpo | base
    # contorno
    borde = todo & ~encoger(np.pad(todo, 1)[1:-1, 1:-1])
    a[todo] = PIEDRA[1]
    a[(cuerpo | base) & (xx < cx - 14)] = PIEDRA[2]
    a[(cuerpo | base) & (xx > cx + 16)] = PIEDRA[0]
    a[tapa] = PIEDRA[2]
    dentro = ((xx - cx) / 31.5) ** 2 + ((yy - cy) / 5.2) ** 2 <= 1
    a[dentro] = PIEDRA[3]
    luz = ((xx - cx) / 22) ** 2 + ((yy - cy) / 3.2) ** 2 <= 1
    a[luz] = hx('e6f4f0')
    # filo de oro bajo la tapa
    filo = (~tapa) & np.roll(tapa, 1, 0) & (cuerpo | base | tapa)
    filo2 = np.roll(filo, 1, 0) & (cuerpo | base) & ~tapa
    a[filo & todo] = ORO[2]
    a[filo2 & todo & ~filo] = ORO[1]
    # glifos turquesa en la cara
    for gx in (16, 27, 38, 49):
        for dx, dy in ((0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2), (1, 3)):
            if (gx + dx + dy) % 5 != 0:
                px(a, gx + dx, 17 + dy, TURQ[2] if dy < 2 else TURQ[1])
    a[borde] = CONT
    orilla = todo & ~np.roll(todo, -1, 0)
    a[orilla] = CONT
    return a


def halo(n=48):
    """Luz redonda en tres anillos tramados (blanca: se tiñe)."""
    a = lienzo(n, n)
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.hypot(xx - (n - 1) / 2, yy - (n - 1) / 2) / (n / 2)
    trama = (xx + yy) % 2 == 0
    a[(d < 1.0) & trama & ((xx // 1 + yy * 3) % 4 == 0)] = (255, 255, 255, 60)
    a[(d < 0.8) & trama] = (255, 255, 255, 70)
    a[d < 0.6] = (255, 255, 255, 70)
    a[(d < 0.6) & trama] = (255, 255, 255, 120)
    a[d < 0.36] = (255, 255, 255, 130)
    return a


def destello(w=24, h=40):
    """Franja inclinada de luz que recorre las tarjetas raras."""
    a = lienzo(w, h)
    for y in range(h):
        x0 = (h - 1 - y) // 2
        for k, alfa in ((0, 60), (1, 110), (2, 170), (3, 170), (4, 110), (5, 60)):
            if (k in (0, 5)) and (y % 2):
                continue
            px(a, x0 + k, y, (255, 255, 255, alfa))
    return a


GLIFOS = [
    ["0111110", "1000001", "1011101", "1010001", "1011111", "1000000", "0111111"],  # espiral
    ["0010100", "0111110", "1010101", "0010100", "0010100", "0110110", "0000000"],  # árbol
    ["1111111", "1000001", "1011101", "1010101", "1010001", "1011111", "0000000"],  # greca
    ["0001000", "0011100", "0101010", "1001001", "0011100", "0101010", "0001000"],  # sol
    ["1100011", "1010101", "0001000", "0111110", "0001000", "1010101", "1100011"],  # estrella
    ["0111110", "0100010", "0101010", "0100010", "0111110", "0001000", "0011100"],  # llave
]


def glifo(i):
    a = lienzo(9, 9)
    for y, fila in enumerate(GLIFOS[i]):
        for x, c in enumerate(fila):
            if c == '1':
                px(a, x + 1, y + 1, (255, 255, 255, 255))
    return a


SIGNOS = {
    'Mas': (["0001100000", "0001100000", "0001100000", "1111111100", "1111111100", "0001100000", "0001100000", "0001100000"], 'blanco'),
    'Equis': (["1100000110", "1110001110", "0111011100", "0011111000", "0001110000", "0011111000", "0111011100", "1110001110", "1100000110"], 'blanco'),
    'Palomita': (["0000000011", "0000000111", "0000001110", "1100011100", "1110111000", "0111110000", "0011100000", "0001000000"], 'verde'),
    'Tache': (["1100011", "1110111", "0111110", "0011100", "0111110", "1110111", "1100011"], 'rojo'),
    'Sigue': (["11000110000", "01100011000", "00110001100", "00011000110", "00110001100", "01100011000", "11000110000"], 'blanco'),
    'Duda': (["0111100", "1100110", "0000110", "0001100", "0011000", "0011000", "0000000", "0011000", "0011000"], 'blanco'),
    'Estrella': (["0001000", "0001000", "0011100", "1111111", "0111110", "0011100", "0110110", "0100010"], 'oro'),
    'Volver': (["00011000000", "00110000000", "01100000000", "11111111110", "11111111110", "01100000000", "00110000000", "00011000000"], 'blanco'),
    'Arriba': (["00011000", "00111100", "01111110", "11111111", "00011000", "00011000", "00011000"], 'verde'),
    'Punto': (["011110", "111111", "111111", "111111", "111111", "011110"], 'rojo'),
}
TONO = {'blanco': (hx('ffffff'), hx('c8ccd6')), 'verde': (hx('86d84e'), hx('3c9c3e')), 'rojo': (hx('f0564a'), hx('c2263a')), 'oro': (hx('f8cb4a'), hx('d98f27'))}


def signo(nombre, contorno=True):
    filas, tono = SIGNOS[nombre]
    w, h = max(len(f) for f in filas), len(filas)
    a = lienzo(w + 2, h + 3)
    luz, sombra = TONO[tono]
    m = np.zeros((h + 3, w + 2), bool)
    for y, fila in enumerate(filas):
        for x, c in enumerate(fila):
            if c == '1':
                m[y + 1, x + 1] = True
    if contorno:
        gordo = m.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                gordo |= np.roll(np.roll(m, dy, 0), dx, 1)
        gordo |= np.roll(m, 2, 0) | np.roll(np.roll(m, 2, 0), 1, 1) | np.roll(np.roll(m, 2, 0), -1, 1)
        a[gordo] = CONT
        a[np.roll(m, 1, 0)] = sombra
    a[m] = luz
    return a


def musgo(w=26, h=10):
    """Musgo que cuelga de una esquina."""
    a = lienzo(w, h)
    alto = [3, 4, 6, 5, 3, 4, 7, 9, 6, 4, 3, 5, 4, 2, 3, 5, 4, 2, 1, 2, 3, 2, 1, 1, 2, 1]
    for x in range(w):
        t = alto[x]
        rect(a, x, 0, x + 1, t, MUSGO[1])
        px(a, x, t - 1, MUSGO[0])
        if x % 3 == 0:
            px(a, x, 0, MUSGO[2])
        if x % 5 == 2 and t > 3:
            px(a, x, 1, MUSGO[2])
    # contorno por abajo
    b = a.copy()
    for x in range(w):
        t = alto[x]
        px(b, x, t, CONT)
        if x + 1 < w and alto[x + 1] < t:
            for y in range(alto[x + 1], t + 1):
                if b[y, x + 1][3] == 0:
                    px(b, x + 1, y, CONT)
        if x > 0 and alto[x - 1] < t:
            for y in range(alto[x - 1], t + 1):
                if b[y, x - 1][3] == 0:
                    px(b, x - 1, y, CONT)
    return b


def gema_esquina():
    """Adorno de oro para las esquinas de las tarjetas legendarias o más raras (blanco: se tiñe)."""
    a = lienzo(9, 9)
    filas = ["111111100", "122222100", "123331000", "123310000", "123100000", "121000000", "110000000", "000000000", "000000000"]
    col = {'1': CONT, '2': hx('c4c4cc'), '3': hx('ffffff')}
    for y, f in enumerate(filas):
        for x, c in enumerate(f):
            if c in col:
                px(a, x, y, col[c])
    return a


def muro(n=32):
    """Baldosa de muro en penumbra para el fondo (se repite)."""
    a = lienzo(n, n, hx('1a1530'))
    for y0, corr in ((0, 0), (8, 8), (16, 0), (24, 8)):
        rect(a, 0, y0, n, y0 + 1, hx('110d22'))
        for x in range(corr, n, 16):
            rect(a, x, y0, x + 1, y0 + 8, hx('110d22'))
        for x in range(corr + 1, n + 16, 16):
            rect(a, x % n, y0 + 1, x % n + 3, y0 + 2, hx('241e3e'))
    for x, y in ((5, 4), (20, 12), (27, 21), (11, 27), (14, 19)):
        px(a, x, y, hx('241e3e'))
    return a


def puerta(n=32):
    """Losa de piedra de la puerta que se abre al entrar (se repite a lo alto)."""
    a = lienzo(n, n, PIEDRA[1])
    for y0, corr in ((0, 0), (16, 8)):
        rect(a, 0, y0, n, y0 + 1, PIEDRA[0])
        rect(a, 0, y0 + 1, n, y0 + 2, PIEDRA[2])
        for x in range(corr, n, 16):
            rect(a, x, y0, x + 1, y0 + 16, PIEDRA[0])
            rect(a, x + 1, y0 + 1, x + 2, y0 + 16, PIEDRA[2])
    for x, y in ((5, 6), (6, 7), (21, 10), (27, 24), (11, 27), (12, 28), (3, 20)):
        px(a, x, y, PIEDRA[0])
    return a


def canto_puerta(w=10, n=32):
    """La orilla de la puerta: filo de oro y glifos."""
    a = lienzo(w, n, PIEDRA[0])
    rect(a, 0, 0, 1, n, CONT)
    rect(a, 1, 0, 3, n, ORO[1])
    rect(a, 1, 0, 2, n, ORO[2])
    rect(a, 3, 0, 4, n, CONT)
    rect(a, 4, 0, w - 1, n, PIEDRA[1])
    rect(a, w - 1, 0, w, n, CONT)
    for y in (4, 20):
        rect(a, 5, y, 8, y + 3, TURQ[2])
        px(a, 6, y + 1, TURQ[0])
    return a


# ------------------------------------------------------------------ la pantalla de juego: medallones y señales (lámina UiHud)
# Cada dibujo va en una casilla de 32 x 32 cuadritos; en blancos lo que se tiñe. Los botones chicos llevan su propio dibujo: así el
# cuadrito mide lo mismo que en los grandes.
def bola(n, lado=32):
    """máscara de un círculo de n cuadritos, en medio de la casilla"""
    yy, xx = np.mgrid[0:lado, 0:lado] + 0.5 - lado / 2
    return xx ** 2 + yy ** 2 <= (n / 2) ** 2


def medallon(n):
    """El plato de un botón: piedra pulida que se tiñe del color de la reliquia, con su contorno."""
    a = lienzo(32, 32)
    m = bola(n)
    pinta(a, m, CONT)
    d = encoger(m, 4)
    yy, xx = np.mgrid[0:32, 0:32]
    pinta(a, encoger(m, 3), hx('120c1e'))  # la rendija entre el aro y el plato
    alto = (yy - (16 - n / 2)) / n
    pinta(a, d, hx('b4b4be'))
    pinta(a, d & (alto > 0.42), hx('9c9ca8'))
    pinta(a, d & (alto > 0.37) & (alto <= 0.42) & ((xx + yy) % 2 == 0), hx('9c9ca8'))
    pinta(a, d & (alto > 0.68), hx('84848f'))
    pinta(a, d & (alto > 0.63) & (alto <= 0.68) & ((xx + yy) % 2 == 0), hx('84848f'))
    borde = d & ~encoger(d)
    pinta(a, borde & (yy < 15) & (xx < 20), hx('dcdce6'))
    pinta(a, borde & (yy > 17) & (xx > 11), hx('6c6c78'))
    return a


def aro(n, clavos=0):
    """El aro del botón, en blancos: se tiñe. `clavos`: cuántos remaches lleva arriba (uno por cada rework)."""
    a = lienzo(32, 32)
    m = encoger(bola(n))
    dentro = bisel(a, m, 2, BLANCOS)
    r = 16 - n / 2
    for x in {0: [], 1: [15], 2: [9, 21]}[clavos]:
        y = int(round(r + 1 + (0 if clavos == 1 else 2)))
        rect(a, x - 2, y - 2, x + 4, y + 4, CONT)
        for q in ((x - 2, y - 2), (x + 3, y - 2), (x - 2, y + 3), (x + 3, y + 3)):
            px(a, q[0], q[1], NADA if not m[q[1], q[0]] else (*BLANCOS[2][:3], 255))
        rect(a, x - 1, y - 1, x + 3, y + 3, BLANCOS[1])
        rect(a, x - 1, y - 1, x + 2, y + 2, BLANCOS[2])
    return a


def telon(n):
    """Todo el plato en blanco: es la sombra que sube mientras se recarga."""
    a = lienzo(32, 32)
    pinta(a, encoger(bola(n), 3), (255, 255, 255, 255))
    return a


def flecha():
    """La flecha que apunta hacia abajo: a quién le pegas y a dónde ir."""
    a = lienzo(32, 32)
    filas = ['  ######  ', '  ######  ', '  ######  ', '##########', ' ######## ', '  ######  ', '   ####   ', '    ##    ']
    f = np.array([[c == '#' for c in x] for x in filas])
    m = np.zeros((32, 32), bool)
    m[12:20, 11:21] = f
    g = m.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
        g |= np.roll(np.roll(m, dy, 0), dx, 1)
    pinta(a, g, CONT)
    pinta(a, m, BLANCOS[2])
    yy, xx = np.mgrid[0:32, 0:32]
    pinta(a, m & (xx >= 17), BLANCOS[1])
    pinta(a, m & ~np.roll(m, -1, 0) & (xx >= 16), BLANCOS[0])
    return a


def dedo():
    """La mano que toca: sale en los letreros de «usar» cuando se juega con el dedo."""
    a = lienzo(32, 32)
    filas = ['   aa         ',
             '   ab         ',
             '   ab         ',
             '   ab         ',
             '   ab         ',
             '   abaa       ',
             '   abababaa   ',
             'aa abababab   ',
             'aabaabababab  ',
             ' aabaaaaabab  ',
             ' aaaaaaaaaab  ',
             '  aaaaaaaaab  ',
             '  aaaaaaaaab  ',
             '   aaaaaaab   ',
             '   baaaaaab   ',
             '    bbbbbb    ']
    tono = {'a': hx('fff0dc'), 'b': hx('d8a888')}
    m = np.zeros((32, 32), bool)
    for j, fila in enumerate(filas):
        for i, c in enumerate(fila):
            if c != ' ':
                px(a, 9 + i, 8 + j, tono[c])
                m[8 + j, 9 + i] = True
    g = m.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
        g |= np.roll(np.roll(m, dy, 0), dx, 1)
    pinta(a, g & ~m, CONT)
    return a


def hud():
    """nombre -> dibujo, en el orden de la lámina (4 por fila). G = 30 cuadritos, C = 22."""
    return {
        'PlatoG': medallon(30), 'AroG': aro(30), 'AroG1': aro(30, 1), 'AroG2': aro(30, 2),
        'TelonG': telon(30), 'PlatoC': medallon(22), 'AroC': aro(22), 'TelonC': telon(22),
        'Flecha': flecha(), 'Dedo': dedo(),
    }


def lamina_hud():
    hoja = lienzo(128, 128)
    for i, a in enumerate(hud().values()):
        y, x = i // 4 * 32, i % 4 * 32
        hoja[y:y + 32, x:x + 32] = a
    return hoja


# ------------------------------------------------------------------ lámina
# nombre -> (dibujo, corte) ; corte = (izq, arriba, der, abajo) en cuadritos, o None si no es de 9 partes
def piezas():
    p = {}

    def pon(nombre, a, corte=None):
        p[nombre] = (a, corte)

    pon('Losa', losa(), (9, 9, 9, 9))
    pon('LosaLisa', losa_lisa(), (5, 5, 5, 5))
    pon('Hueco', hueco(), (4, 4, 4, 4))
    for nombre, tonos in (('Oro', ORO), ('Piedra', PIEDRA), ('Verde', VERDE), ('Rojo', ROJO), ('Turq', TURQ), ('Apagado', APAGADO)):
        pon('Boton' + nombre, boton(tonos), (4, 4, 4, 6))
        pon('Boton' + nombre + 'Hundido', boton(tonos, True), (4, 5, 4, 4))
    pon('Pestana', pestana(False), (5, 5, 5, 5))
    pon('PestanaElegida', pestana(True), (6, 5, 3, 5))
    pon('Tarjeta', tarjeta(), (6, 6, 6, 6))
    pon('TarjetaFilo', tarjeta_filo(), (6, 6, 6, 6))
    pon('TarjetaVelo', tarjeta_fondo_rareza(), (5, 5, 5, 8))
    pon('Eleccion', eleccion(), (7, 7, 7, 7))
    pon('Barra', barra(False), (3, 3, 3, 3))
    pon('BarraLlena', barra(True), (3, 3, 3, 3))
    pon('Pergamino', pergamino(), (9, 9, 9, 9))
    pon('Repisa', repisa(), (9, 0, 9, 0))
    pon('Linea', linea(), (3, 0, 3, 0))
    pon('Arco', arco(), (14, 14, 14, 5))
    pon('Pedestal', pedestal())
    pon('Halo', halo())
    pon('Destello', destello())
    for i in range(len(GLIFOS)):
        pon(f'Glifo{i + 1}', glifo(i))
    for n in SIGNOS:
        pon(n, signo(n))
    pon('Musgo', musgo())
    pon('Esquina', gema_esquina())
    return p


def baldosas():
    return {'UiMuro': muro(), 'UiPuerta': puerta(), 'UiCanto': canto_puerta()}


def armar():
    """Acomoda las piezas en una lámina (en filas) con 2 cuadritos de margen. Devuelve la imagen y la ficha (en pixeles de la imagen, al doble)."""
    p = piezas()
    ANCHO, M = 256, 2
    x, y, alto = M, M, 0
    lugares = {}
    for nombre, (a, corte) in p.items():
        h, w = a.shape[:2]
        if x + w + M > ANCHO:
            x, y, alto = M, y + alto + 2 * M, 0
        lugares[nombre] = (x, y, w, h, corte)
        x += w + 2 * M
        alto = max(alto, h)
    total = y + alto + M
    total = 1 << (total - 1).bit_length()  # potencia de 2
    hoja = lienzo(ANCHO, total)
    ficha = {}
    for nombre, (px0, py0, w, h, corte) in lugares.items():
        a = p[nombre][0]
        hoja[py0:py0 + h, px0:px0 + w] = a
        if corte:  # las orillas se repiten hacia el margen: al estirar no entra transparencia de fuera
            pass
        ficha[nombre] = {'x': px0 * 2, 'y': py0 * 2, 'w': w * 2, 'h': h * 2}
        if corte:
            ficha[nombre]['corte'] = [corte[0] * 2, corte[1] * 2, (w - corte[2]) * 2, (h - corte[3]) * 2]
    return hoja, ficha, p


def doble(a, k=2):
    return np.repeat(np.repeat(a, k, 0), k, 1)


def nueve(a, corte, w, h):
    """Estira una pieza de 9 partes a w x h (para bocetos y para comprobar el corte)."""
    if corte is None:
        return a
    l, t, r, b = corte
    sh, sw = a.shape[:2]
    o = lienzo(w, h)
    xs = [(0, l, 0, l), (l, sw - r, l, w - r), (sw - r, sw, w - r, w)]
    ys = [(0, t, 0, t), (t, sh - b, t, h - b), (sh - b, sh, h - b, h)]
    for sy0, sy1, dy0, dy1 in ys:
        for sx0, sx1, dx0, dx1 in xs:
            if dy1 <= dy0 or dx1 <= dx0 or sy1 <= sy0 or sx1 <= sx0:
                continue
            trozo = a[sy0:sy1, sx0:sx1]
            iy = (np.arange(dy1 - dy0) * (sy1 - sy0) // max(1, dy1 - dy0)).clip(0, sy1 - sy0 - 1)
            ix = (np.arange(dx1 - dx0) * (sx1 - sx0) // max(1, dx1 - dx0)).clip(0, sx1 - sx0 - 1)
            o[dy0:dy1, dx0:dx1] = trozo[iy][:, ix]
    return o


if __name__ == '__main__':
    destino = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, 'imagenes')
    ficha_luau = sys.argv[2] if len(sys.argv) > 2 else os.path.join(AQUI, '..', 'src', 'client', 'Menu', 'Lamina.luau')
    os.makedirs(destino, exist_ok=True)
    hoja, ficha, p = armar()
    Image.fromarray(doble(hoja), 'RGBA').save(os.path.join(destino, 'UiPiezas.png'))
    for nombre, a in baldosas().items():
        Image.fromarray(doble(a), 'RGBA').save(os.path.join(destino, nombre + '.png'))
    Image.fromarray(doble(lamina_hud()), 'RGBA').save(os.path.join(destino, 'UiHud.png'))
    # para verla: sobre gris, ampliada
    ver = Image.new('RGBA', (hoja.shape[1] * 4, hoja.shape[0] * 4), (70, 70, 84, 255))
    ver.alpha_composite(Image.fromarray(doble(hoja, 4), 'RGBA'))
    ver.convert('RGB').save(os.path.join(destino, 'UiPiezas_hoja.png'))
    # La ficha, para el juego: dónde está cada pieza en la lámina y por dónde se corta (pixeles de la imagen).
    if True:
        filas = ['--!strict', '-- Dónde está cada pieza en la lámina UiPiezas (la pinta modelos/interfaz.py, que también escribe este archivo: no se edita a mano).',
                 '-- x, y, w, h en pixeles de la imagen; corte = la parte de en medio que se estira (dentro de la pieza).',
                 'export type Pieza = { x: number, y: number, w: number, h: number, corte: { number }? }', 'local Lamina: { [string]: Pieza } = {']
        for n, q in ficha.items():
            corte = ', corte = { %d, %d, %d, %d }' % tuple(q['corte']) if 'corte' in q else ''
            filas.append('\t%s = { x = %d, y = %d, w = %d, h = %d%s },' % (n, q['x'], q['y'], q['w'], q['h'], corte))
        filas += ['}', 'return Lamina', '']
        with open(ficha_luau, 'w') as f:
            f.write('\n'.join(filas))
    print(len(ficha), 'piezas', hoja.shape[1] * 2, 'x', hoja.shape[0] * 2)
