"""Escarchado (Tipo `Escarchado`, 7.4 studs): soldado de hace mil años que se quedó atrapado en el hielo; el hielo se rompió y echó a andar.
Su mitad derecha conserva la armadura de bronce verdoso y la tela rasgada; a la izquierda y por la espalda le creció una costra de hielo
facetado, con un racimo de cristales enorme en el hombro izquierdo. Casco antiguo abierto, cara en sombra con dos ojos azul claro y barba
de carámbanos. Una grieta le cruza el pecho y por ella brilla la luz. Mazo a dos manos: mango de madera negra con vendas y un bloque de hielo."""
from chico import *
from lobo_cristal import Z, ZZ, pon, pinta, tono, cajas, cristal      # ayudas de escultura (cajas en coordenadas del modelo, prisma de cristal)

TIPO = "Escarchado"
material("bronce", Material(["#1B221C", "#2C362B", "#3E4A3C", "#4E5F4A", "#5E7358", "#75896A", "#8DA07A", "#AEBD98", "#CFDAB8"], base=4, metal=.25, rugoso=.5, ruido=.55, filo=1.0))
material("laton", Material(["#4F4426", "#6E6038", "#8F8150", "#B0A065", "#C9B878", "#E0D29A", "#F4EBC4"], base=4, metal=.25, rugoso=.45, ruido=.4, filo=1.0))
material("tela", Material(["#10121F", "#1C2034", "#2A2F4A", "#373D5F", "#454C74", "#5A6290", "#737BA8"], base=3, ruido=.45, filo=.6))
material("cuero", Material(["#0D0B10", "#17141B", "#241F27", "#322B35", "#443B47", "#5A4F5E"], base=2, ruido=.4, filo=.8))
material("venda", Material(["#585E74", "#767C92", "#969CB0", "#B6BCCC", "#D4D8E4"], base=2, ruido=.4, filo=.8))
material("sombra", Material(["#05070C", "#0A0E17", "#111724", "#1A2233", "#263146"], base=1, ruido=.3, filo=.5))
material("piel", Material(["#33445C", "#4C5F7A", "#6A7F9C", "#8AA0BA", "#AFC2D6"], base=2, ruido=.3, filo=.7))
HIELO = ["#123E78", "#1F5FA8", "#2F76BA", "#3E8CCB", "#66AEDA", "#8FD0E8", "#B3E4F2", "#CFF4FA", "#F0FCFF"]
material("hielo", Material(HIELO, base=2, metal=.05, rugoso=.65, ruido=.3, filo=.8))
material("cristal", Material(HIELO, base=4, metal=.05, rugoso=.55, ruido=.25, filo=.7))
material("luzc", Material(luz="#6FC4FF", derrame=2, fuerza=.4))
BR, LA, TE, HI = "bronce", "laton", "tela", "hielo"


def lienzo(x0, y0, z0, x1, y1, z1, semilla, dentro="sombra", corre=(0, 0, 0)):
    L = Lienzo(int(x1 - x0), int(y1 - y0), int(z1 - z0), (x0 + corre[0], y0 + corre[1], z0 + corre[2]), semilla)
    L.xyz = np.ogrid[x0:x1, y0:y1, z0:z1]
    L.dentro = NUM[dentro]
    return L


def trozos(L, lista, mat=HI):
    """Trozos facetados: [(x0, y0, z0, x1, y1, z1, tono)]. Cada uno con su tono, para que la costra se lea como caras de cristal."""
    for *c, t in lista:
        pon(L, Z(L, *c), mat, t * .6)


def en_la_piel(L, puntos, mat="luzc", lado=-1):
    """Pinta sobre la primera capa sólida vista desde el frente (lado=-1) o desde atrás: grietas de luz."""
    x0, y0, z0 = (int(round(v)) for v in L.origen)
    for x, y in puntos:
        col = L.m[x - x0, y - y0] > 0
        if col.any():
            k = int(np.argmax(col)) if lado < 0 else len(col) - 1 - int(np.argmax(col[::-1]))
            L.m[x - x0, y - y0, k] = NUM[mat]


C = Cuerpo(TIPO, raiz=(0, 20, 0), cintura=(0, 23, 0), cuello=(0, 40, 0), hombro=(13, 36, 0), codo=(17, 28, 0), muneca=(17, 20, 0),
           cadera=(6, 20, 0), rodilla=(6, 11, 0), tobillo=(6, 4, 0))


# ───────────── cabeza: casco antiguo abierto, cara en sombra, barba de hielo ─────────────
def cabeza():
    H = lienzo(-13, 30, -14, 13, 66, 12, 11, corre=(.05, 0, .06))
    cajas(H, [(-3, 38, -3, 3, 44, 3)], "sombra")
    cajas(H, [(-8, 43, -7, 8, 55, 8), (-7, 55, -6, 7, 57, 7), (-5, 57, -4, 5, 58, 5), (-8, 41, 5, 8, 44, 9), (-7, 39, 6, 7, 41, 9)], BR)     # casquete y cubrenuca
    cajas(H, [(5, 40, -7, 8, 43, -2)], BR, par=True)                                   # carrilleras
    pon(H, ZZ(H, 7, 54, -7, 8, 55, 8), None); pon(H, Z(H, -8, 54, 7, 8, 55, 8), None); pon(H, Z(H, -8, 54, -7, 8, 55, -6), None)
    pon(H, Z(H, -5, 43, -7, 5, 51, -5), None)                                          # la cara, hundida dos cubitos
    pinta(H, Z(H, -5, 43, -5, 5, 51, -4), "sombra", 0)
    pinta(H, Z(H, -5, 43, -7, 5, 44, -4), "sombra", 0)
    pon(H, Z(H, -3, 45, -6, 3, 47, -5), "piel", -2)                                    # pómulos apenas, en sombra (sin barra de nariz)
    pon(H, ZZ(H, 1, 50, -6, 5, 51, -5), "sombra", 2)                                   # ceño
    cajas(H, [(-9, 51, -9, 9, 53, -6)], BR); pinta(H, Z(H, -9, 51, -9, 9, 52, -6), LA, 0)   # visera con orilla de latón
    cajas(H, [(-4, 58, -3, 4, 60, 4), (-2, 60, -2, 2, 61, 3)], BR)                         # casquete alto, apuntado
    cajas(H, [(-1, 60, -4, 1, 61, 5), (-1, 61, -2, 1, 62, 3), (-1, 58, 4, 1, 60, 6), (-1, 55, 7, 1, 58, 8)], LA)        # lomo bajo que corre hacia la nuca (ni penacho ni barra al frente)
    pon(H, Z(H, -6, 53, -8, 6, 55, -7), BR, 1); tono(H, Z(H, -6, 53, -8, 6, 54, -7), -2)                                 # frontal liso, con una muesca
    pon(H, Z(H, 2, 54, -8, 4, 55, -7), None)
    pinta(H, ZZ(H, 7, 40, -7, 8, 51, -6), LA, -1); pinta(H, ZZ(H, 5, 40, -7, 8, 41, -2), LA, -1)                       # filo de las carrilleras
    pon(H, Z(H, 8, 45, -1, 9, 50, 3), LA, 0); pon(H, Z(H, 8, 46, 0, 9, 49, 2), BR, -2)       # botón de la sien derecha
    for zz in (-4, 0, 4):
        pon(H, Z(H, 8, 52, zz, 9, 53, zz + 1), LA, 1)                                      # remaches
    tono(H, Z(H, -8, 44, 5, 8, 45, 9) & (H.m > 0), -2); tono(H, Z(H, -7, 41, 6, 7, 42, 9) & (H.m > 0), -2)
    # ojos: dos brasas azules rasgadas al fondo de la sombra
    pon(H, ZZ(H, 2, 48, -5, 4, 49, -4), "luzc"); pon(H, ZZ(H, 3, 49, -5, 5, 50, -4), "luzc")
    # barba de carámbanos: sale de la cara y cuelga por delante del pecho, más larga del lado izquierdo
    trozos(H, [(-4, 41, -8, 4, 45, -5, 1), (-4, 39, -10, 4, 43, -7, 0), (-4, 36, -11, 2, 40, -9, 2), (-3, 33, -11, 0, 37, -10, -1), (0, 34, -11, 2, 37, -10, 1),
               (-2, 31, -11, -1, 33, -10, 3), (1, 33, -11, 2, 34, -10, 3), (3, 37, -10, 4, 39, -9, 2)])
    # carámbanos de la visera y costra en el lado izquierdo del casco
    trozos(H, [(-9, 48, -9, -8, 51, -8, 2), (-7, 49, -9, -6, 51, -8, 3), (-9, 49, -7, -8, 51, -6, 1), (7, 50, -9, 8, 51, -8, 3),
               (-9, 44, -5, -8, 56, 8, 0), (-10, 46, -2, -9, 53, 6, 2), (-8, 55, -3, -3, 58, 7, 1), (-6, 58, 0, -3, 59, 5, 3), (-9, 41, 4, -4, 45, 10, -1), (-8, 53, 8, -2, 56, 9, 1)])
    cristal(H, -6, 58, 3, 6, 3, .3, -.35)
    cristal(H, -9, 52, 6, 4, 2, .5, -.5, luz=False)
    return H


# ───────────── tronco: bronce a su derecha, hielo a su izquierda y en toda la espalda ─────────────
def pecho():
    T = lienzo(-24, 19, -12, 17, 58, 14, 21)
    cajas(T, [(-9, 22, -5, 9, 30, 5)], TE)
    cajas(T, [(-12, 29, -7, 12, 40, 7), (-10, 27, -6, 10, 29, 6), (-5, 40, -5, 5, 42, 5)], BR)
    pon(T, ZZ(T, 11, 29, -7, 12, 30, 7), None)
    # peto derecho: placa del pectoral con cenefa, y tres launas en el vientre
    pon(T, Z(T, 1, 31, -8, 11, 39, -7), BR, 1); pinta(T, Z(T, 1, 31, -8, 11, 32, -7), LA, 0); pinta(T, Z(T, 10, 31, -8, 11, 39, -7), LA, -1)
    pon(T, Z(T, 3, 33, -9, 9, 38, -8), BR, 2); pinta(T, Z(T, 4, 34, -9, 8, 37, -8), BR, -2); pon(T, Z(T, 5, 35, -9, 7, 36, -8), LA, 1)       # recuadros encajados
    for k, y0 in enumerate((27, 24)):
        pon(T, Z(T, -1, y0, -7 + k, 10 - k, y0 + 3, -6 + k), BR, -k); pinta(T, Z(T, -1, y0, -7 + k, 10 - k, y0 + 1, -6 + k), LA, -1)
    pinta(T, Z(T, -5, 41, -5, 5, 42, 5), LA, 0)                                                 # gola
    # tahalí: una sola correa en diagonal, del hombro derecho a la cadera izquierda (se pierde bajo el hielo)
    for k in range(5):
        pon(T, Z(T, 9 - k * 1.4 - 1, 39 - k * 1.6, -9 if 31 <= 39 - k * 1.6 else -8, 9 - k * 1.4 + 2, 41 - k * 1.6, -7), "cuero", 0 if k % 3 else 2)
    # costra de hielo: le sube en diagonal por el pecho, le tapa el costado izquierdo y toda la espalda
    trozos(T, [(-13, 29, -8, -5, 41, -7, 0), (-13, 32, -9, -8, 40, -8, 2), (-12, 28, -9, -9, 32, -8, -1), (-7, 36, -9, -4, 41, -8, 1), (-10, 23, -7, -3, 29, -5, 1), (-8, 24, -8, -5, 28, -7, 3),
               (-4, 38, -8, -2, 41, -7, 2), (-14, 27, -7, -12, 41, 8, 0), (-15, 31, -5, -14, 40, 6, 2), (-13, 24, -5, -10, 28, 6, -1),
               (-13, 26, 7, 10, 41, 9, 0), (-11, 30, 9, 0, 40, 11, 1), (-9, 33, 11, -3, 38, 12, 3), (1, 34, 9, 8, 39, 10, -1), (-8, 23, 5, 6, 27, 8, 1), (10, 30, 7, 12, 38, 8, 2),
               (-13, 40, -6, -6, 42, 8, 1), (-16, 36, -4, -13, 41, 5, 2)])
    # racimo de cristales del hombro izquierdo
    for cx, y0, cz, al, an, cae, tx, pico in ((-12, 42, 1, 14, 5, .1, -.25, 1), (-8, 43, 6, 8, 4, .3, 0, 1), (-17, 40, -1, 9, 4, -.1, -.5, -1), (-11, 42, -5, 5, 3, -.3, 0, -1)):
        cristal(T, cx, y0, cz, al, an, cae, tx, pico=pico)
    # púas de hielo en la espalda
    cristal(T, -3, 36, 12, 4, 3, .9, 0, luz=False); cristal(T, 4, 33, 10, 3, 2, .9, .2, luz=False)
    # la grieta del pecho: baja quebrada por donde el hielo se separa del bronce (una sola línea, con un ramal corto)
    en_la_piel(T, [(-2, 40), (-2, 39), (-3, 38), (-3, 37), (-2, 36), (-2, 35), (-1, 34), (-1, 33), (-2, 32), (-2, 31), (-3, 30), (-3, 29), (-2, 28), (-2, 27), (-3, 26), (-4, 25), (-4, 24),
                   (-1, 30), (-1, 29), (-1, 28), (-5, 36), (-4, 37), (-6, 35), (-7, 34), (-4, 31), (-5, 30)])
    # y dos vetas en la espalda
    en_la_piel(T, [(-6, 39), (-6, 38), (-5, 37), (-5, 36), (-4, 35), (-4, 34), (3, 37), (3, 36), (4, 35)], lado=1)
    return T


def cadera():
    K = lienzo(-13, 12, -9, 13, 28, 9, 22, corre=(.04, 0, .04))
    cajas(K, [(-8, 16, -5, 8, 24, 5)], TE)
    cajas(K, [(-10, 21, -6, 10, 25, 6)], "cuero"); pinta(K, Z(K, -10, 24, -6, 10, 25, 6), LA, -1)
    pon(K, Z(K, -3, 20, -7, 3, 26, -6), LA, 0); pon(K, Z(K, -2, 21, -8, 2, 25, -7), BR, 0); pon(K, Z(K, -1, 22, -8, 1, 24, -7), "luzc")           # hebilla con una gota de luz
    for xx in (5, 8):
        pon(K, Z(K, xx, 22, -7, xx + 1, 23, -6), LA, 2)
    pon(K, Z(K, 7, 14, -5, 11, 22, 5), BR, 0); pinta(K, Z(K, 7, 14, -5, 11, 15, 5), LA, 0); pon(K, Z(K, 11, 16, -3, 12, 21, 3), BR, 2)           # escarcela derecha
    trozos(K, [(-12, 18, -6, -6, 26, 6, 0), (-13, 20, -4, -12, 25, 4, 2), (-11, 15, -5, -8, 19, 5, -1), (-8, 21, 6, 4, 25, 7, 1), (-9, 16, -7, -6, 21, -6, 2)])
    return K


# ───────────── brazos ─────────────
def brazo_alto(hielo):
    A = lienzo(8, 22, -9, 27, 50, 9, 31 + hielo, corre=(.05, .05, .05))
    cajas(A, [(12, 26, -4, 20, 38, 4)], HI if hielo else BR)
    tono(A, Z(A, 12, 26, -4, 20, 28, 4), -2)
    if not hielo:  # hombrera de bronce en tres launas
        cajas(A, [(10, 35, -6, 22, 41, 6), (11, 41, -5, 20, 42, 5), (12, 31, -5, 22, 35, 5), (13, 28, -5, 21, 31, 5)], BR)
        pon(A, Z(A, 21, 39, -6, 22, 41, 6), None)
        for y0, x1, zz in ((35, 22, 6), (31, 22, 5), (28, 21, 5)):
            pinta(A, Z(A, 10, y0, -zz, x1, y0 + 1, zz), LA, 0)
        tono(A, Z(A, 12, 31, -5, 22, 35, 5), -1)
        pon(A, Z(A, 15, 42, -2, 18, 43, 2), LA, 1)
        for zz in (-4, 3):
            pon(A, Z(A, 22, 37, zz, 23, 38, zz + 1), LA, 2)
    else:          # el izquierdo: el hielo se lo tragó (se esculpe del lado derecho y se voltea)
        trozos(A, [(10, 33, -6, 22, 40, 6, 0), (11, 40, -5, 19, 42, 5, 2), (12, 28, -5, 21, 33, 5, -1), (22, 34, -4, 23, 39, 4, 2), (13, 30, -6, 19, 36, -5, 3), (14, 29, 5, 20, 37, 7, 1)])
        cristal(A, 20, 40, 0, 6, 3, .1, .5); cristal(A, 22, 36, 3, 4, 2, .2, .9, luz=False); cristal(A, 21, 37, -4, 3, 2, -.3, .8, luz=False)
    return A


def brazo_bajo(hielo):
    A = lienzo(10, 16, -8, 26, 33, 8, 33 + hielo)
    cajas(A, [(13, 19, -4, 21, 29, 4)], BR)
    cajas(A, [(13, 25, -5, 22, 30, 5)], BR); pinta(A, Z(A, 13, 25, -5, 22, 26, 5), LA, 0)        # codera
    pinta(A, Z(A, 13, 19, -4, 21, 21, 4), LA, -1); tono(A, Z(A, 13, 22, -4, 21, 23, 4), -2)
    pon(A, Z(A, 21, 21, -2, 22, 25, 2), BR, 2)
    if hielo:
        trozos(A, [(12, 24, -6, 23, 30, 6, 0), (21, 20, -5, 22, 26, 5, 2), (13, 21, -5, 20, 25, -4, 1), (14, 19, 4, 21, 24, 5, -1)])
        cristal(A, 22, 28, 0, 4, 2, 0, .8, luz=False)
    return A


def mano(hielo):
    A = lienzo(10, 9, -8, 25, 23, 8, 35 + hielo, corre=(-.05, 0, -.05))
    cajas(A, [(13, 12, -5, 21, 21, 5)], HI if hielo else BR); pinta(A, Z(A, 13, 12, -5, 15, 18, 5), "cuero", 3)       # palma de cuero
    cajas(A, [(13, 18, -5, 21, 21, 5)], BR); pinta(A, Z(A, 13, 18, -5, 21, 19, 5), LA, 0)        # puño del guantelete
    for zz in (-5, -2, 1, 4):                                                                    # dedos gordos, con nudilleras
        pon(A, Z(A, 21, 13, zz, 22, 18, zz + 2 if zz < 4 else zz + 1), BR if not hielo else HI, 1)
    tono(A, Z(A, 13, 12, -5, 21, 13, 5), -1)
    if hielo:
        trozos(A, [(12, 15, -6, 21, 21, -5, 1), (14, 14, 5, 22, 20, 6, 0), (13, 19, -6, 22, 22, 6, 2)])
    return A


# ───────────── piernas cortas y anchas ─────────────
def muslo(hielo):
    P = lienzo(0, 7, -8, 13, 24, 8, 41 + hielo)
    cajas(P, [(3, 10, -4, 9, 22, 4)], TE)
    if not hielo:
        pon(P, Z(P, 3, 12, -5, 10, 20, -4), BR, 0); pinta(P, Z(P, 3, 12, -5, 10, 13, -4), LA, 0); pon(P, Z(P, 9, 12, -4, 10, 20, 4), BR, -1)
        pon(P, Z(P, 5, 15, -6, 8, 18, -5), BR, 2)
    else:
        trozos(P, [(2, 11, -5, 10, 21, -4, 0), (9, 12, -4, 11, 20, 5, 1), (4, 14, -6, 9, 19, -5, 2), (3, 12, 4, 9, 19, 5, -1)])
    return P


def canilla(hielo):
    P = lienzo(0, 0, -9, 13, 17, 8, 43 + hielo, corre=(.05, 0, .05))
    cajas(P, [(2, 3, -5, 10, 13, 5)], BR)
    cajas(P, [(3, 10, -6, 9, 15, -5), (4, 11, -7, 8, 14, -6)], BR); pinta(P, Z(P, 5, 12, -7, 7, 13, -6), LA, 1)       # rodillera
    pinta(P, Z(P, 2, 12, -5, 10, 13, 5), LA, 0); pinta(P, Z(P, 2, 3, -5, 10, 4, 5), LA, -1)
    tono(P, Z(P, 5, 4, -5, 7, 10, -4), 2)                                                                          # espinillera
    if hielo:
        trozos(P, [(1, 6, -6, 11, 13, 6, 0), (10, 4, -4, 12, 11, 4, 2), (3, 8, -7, 9, 14, -6, 1), (2, 3, 4, 9, 9, 6, -1)])
        cristal(P, 10, 12, 0, 4, 2, 0, .7, luz=False)
    return P


def pie(hielo):
    P = lienzo(0, 0, -11, 13, 8, 8, 45 + hielo, corre=(-.04, 0, -.04))
    cajas(P, [(2, 0, -8, 10, 4, 5), (3, 4, -4, 9, 6, 4)], "cuero")
    pon(P, Z(P, 2, 0, -9, 10, 3, -6), BR, 0); pinta(P, Z(P, 2, 0, -9, 10, 1, -6), LA, -1)                             # puntera
    pon(P, Z(P, 2, 0, 3, 10, 3, 6), BR, -1)
    if hielo:
        trozos(P, [(1, 0, -7, 11, 3, 6, 0), (2, 3, -6, 10, 5, 3, 2), (3, 0, -10, 9, 2, -7, 1)])
    return P


# ───────────── mazo de hielo ─────────────
def mazo():
    ax, ay = 17, 17          # eje del mango: pasa por el puño
    W = lienzo(ax - 7, ay - 10, -53, ax + 7, ay + 10, 17, 51, "cuero")
    x, y, z = W.xyz
    cajas(W, [(16, 16, -40, 18, 18, 14)], "cuero")
    for z0, z1 in ((-4, 4), (7, 10), (-16, -12), (-28, -26)):
        pon(W, Z(W, 16, 16, z0, 18, 18, z1), "venda", 0)
        tono(W, Z(W, 16, 16, z0, 18, 18, z1) & (z % 2 == 0), -1.5)
    pon(W, Z(W, 15, 15, 13, 19, 19, 16), BR, 0); pinta(W, Z(W, 15, 15, 13, 19, 19, 14), LA, 0)                      # contera
    pon(W, Z(W, 15, 15, -38, 19, 19, -35), BR, 0); pinta(W, Z(W, 15, 15, -36, 19, 19, -35), LA, 0)                  # casquillo
    # el bloque: un témpano facetado de 10 × 15 × 12, con las aristas rotas
    trozos(W, [(12, 10, -50, 22, 25, -38, 0), (13, 9, -48, 21, 10, -40, -1), (13, 25, -49, 21, 26, -41, 2), (14, 12, -52, 20, 23, -50, 1), (15, 14, -53, 19, 21, -52, 3)])
    for c in ((12, 24, -50, 22, 25, -49), (12, 10, -50, 22, 11, -49), (12, 24, -39, 22, 25, -38), (12, 10, -39, 22, 11, -38), (12, 10, -50, 13, 12, -38), (21, 23, -50, 22, 25, -38),
              (12, 23, -50, 13, 25, -47), (21, 10, -41, 22, 13, -38)):
        pon(W, Z(W, *c), None)
    tono(W, Z(W, 12, 18, -50, 22, 25, -44) & (W.m == NUM[HI]), 1.5); tono(W, Z(W, 12, 10, -44, 22, 16, -38) & (W.m == NUM[HI]), -1.5)       # facetas grandes en diagonal
    for z0 in (-41, -49):                                                                                          # dos zunchos de bronce paralelos que lo sujetan (no se cruzan)
        pinta(W, Z(W, 12, 9, z0, 22, 26, z0 + 2), BR, 0, HI); pinta(W, Z(W, 12, 9, z0, 22, 26, z0 + 1), LA, -1, BR)
    # corazón encendido: se ve por las dos caras y por la punta
    for xx in (12, 21):
        for c in ((15, -47, 20, -43), (14, -46, 21, -44), (20, -45, 22, -43), (13, -47, 14, -45)):
            pinta(W, Z(W, xx, c[0], c[1], xx + 1, c[2], c[3]), "luzc", 0, HI)
    pinta(W, Z(W, 16, 19, -53, 18, 21, -52), "luzc", 0, HI); pinta(W, Z(W, 16, 14, -53, 18, 16, -52), "luzc", 0, HI)
    trozos(W, [(15, 7, -47, 16, 10, -46, 3), (18, 8, -42, 19, 10, -41, 2), (16, 13, -34, 18, 16, -32, 1), (16, 14, -32, 17, 16, -30, 3)])   # carámbanos
    return W


# ───────────── lo que cuelga ─────────────
def faldon():
    N = lienzo(-8, 3, -10, 8, 23, -5, 61, TE)
    x, y, z = N.xyz
    pon(N, Z(N, -6, 7, -8, 6, 22, -6), TE, 0)
    for c in ((-6, 7, -8, -3, 10, -6), (-1, 7, -8, 1, 9, -6), (3, 7, -8, 4, 12, -6), (5, 7, -8, 6, 9, -6), (-4, 10, -8, -3, 11, -6)):
        pon(N, Z(N, *c), None)                                                         # orilla rasgada
    pinta(N, ZZ(N, 5, 9, -8, 6, 22, -7), LA, -1)                                       # cenefas a los lados
    for yy in (18, 15, 12):
        pinta(N, Z(N, -3, yy, -8, 3, yy + 1, -7), LA, -2); pinta(N, Z(N, -1, yy, -8, 1, yy + 1, -7), TE, 2)       # galones: barras partidas
    pinta(N, (y < 11) & (N.m == NUM[TE]), HI, 2); pinta(N, (y >= 11) & (y < 13) & ((x + y) % 2 == 0) & (N.m == NUM[TE]), HI, 0)     # escarcha en el ruedo
    trozos(N, [(-3, 5, -8, -2, 7, -7, 3), (1, 6, -8, 2, 9, -7, 3), (4, 4, -8, 5, 7, -7, 3)])                         # carámbanos
    return N


def capa():
    K = lienzo(-2, 16, 9, 15, 43, 14, 62, TE, corre=(0, 0, .06))
    x, y, z = K.xyz
    pon(K, Z(K, 1, 21, 10, 13, 40, 12), TE, 0)
    pon(K, Z(K, 3, 40, 10, 12, 41, 12), "cuero", 1)
    for c in ((1, 21, 10, 4, 30, 12), (4, 21, 10, 6, 26, 12), (6, 21, 10, 8, 23, 12), (10, 21, 10, 11, 25, 12), (12, 21, 10, 13, 23, 12), (1, 30, 10, 2, 34, 12), (7, 28, 10, 8, 31, 12)):
        pon(K, Z(K, *c), None)                                                         # rota en diagonal, con un tajo
    tono(K, (x % 4 == 0) & (K.m > 0), -1.5)                                            # pliegues
    orilla = (K.m == NUM[TE]) & ~correr(K.m > 0, 1, -1)
    pinta(K, orilla | correr(orilla, 1, -1), HI, 2, TE)
    pinta(K, Z(K, 1, 38, 10, 13, 39, 12), LA, -1, TE)
    return K


def armar():
    C.partes.clear()
    C.parte("Head", cabeza()); C.parte("UpperTorso", pecho()); C.parte("LowerTorso", cadera())
    for nombre, f in (("UpperArm", brazo_alto), ("LowerArm", brazo_bajo), ("Hand", mano), ("UpperLeg", muslo), ("LowerLeg", canilla), ("Foot", pie)):
        C.parte("Right" + nombre, f(0)); C.parte("Left" + nombre, f(1), espejo=True)
    C.arma(mazo())
    C.extra("Faldon", "LowerTorso", (0, 22, -7), faldon(), cuelga=dict(punta=(0, -15, 0), tope=40, dura=90))
    C.extra("Capa", "UpperTorso", (7, 40, 10), capa(), cuelga=dict(punta=(0, -17, 1.5), tope=55, dura=60, atras=True))
    return C


def cerca(nombre=None):
    """Dos fotos grandes sobre el color de la nieve: tres cuartos de frente y de espalda."""
    from fotos import tomar, retrato, SAL
    from PIL import Image
    k = dict(ancho=900, alto=900, fondo="#C6D8F0")
    tomar([retrato(TIPO, "_e0", (-20, 8, -38), (0, 3.6, -1), fov=15, **k), retrato(TIPO, "_e1", (24, 9, 34), (0, 3.6, -1), fov=15, **k)], "_cercaE", 2)
    h = Image.new("RGB", (1800, 900))
    for i in range(2):
        h.paste(Image.open(SAL / f"_e{i}.png").convert("RGB"), (i * 900, 0)); (SAL / f"_e{i}.png").unlink()
    h.save(SAL / f"{nombre or TIPO + '_cerca'}.png")


def fotos():
    import mueve
    from fotos import vistas
    vistas(TIPO)
    mueve.uno(TIPO)
    r = .7
    E = mueve.escena([(TIPO, 0, 0, [("espera", .6), ("hace", "alerta", .5, 1.4)], 0)])
    mueve.hoja(E, f"sal/{TIPO}_frente.png", momentos=[.6 + .3], columnas=1, tam=(1000, 1000), vista=(-24, 8), zoom=.6)


if __name__ == "__main__":
    import sys
    f = armar().exportar("sal")
    print(TIPO, f["triangulos"], "triángulos,", len(f["piezas"]), "mallas, textura", C.W, "×", C.H)
    if "fotos" in sys.argv:
        fotos()
