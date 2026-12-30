"""El Valle del Coloso Dormido: el coloso dentro de su bloque de hielo, losas, riscos, cascada, cueva, grieta y cristales. Un modelo: `Glaciar`.

Uso: glaciar.py [carpeta] [Pieza,Pieza…]      (sin argumentos escribe sal/Glaciar.glb/.json con todo)
     glaciar.py choques                        (escribe sal/Glaciar_choques.json y la comprueba contra sal/Glaciar.json)
Con lista de piezas escribe en sal/Glaciar_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.

ESCALA: la de `Gigantes` y `Fortaleza`: crece ×2 en el juego; un cubito = 1/4 de stud DEL JUEGO (k = 1) o 1/2 (k = 2, lo enorme).
Todo se escribe en studs del juego; frente −Z, y = 0 el suelo. «Pegado» = espalda en z = 0, sale hacia −Z, sin caras atrás.
OJO: +X es la derecha DE LA PIEZA; quien la mira de frente ve +X a su izquierda. Aquí `u = −x` es «a la derecha de quien mira».
Herramientas de gigantes.py (se importan, no se copian)."""
import json
import math
import sys

import gigantes as GI
from gigantes import *

# ───────────── materiales: manda el azul ─────────────
material("hieloG", Material(["#143F7E", "#1F5FA8", "#2C74B8", "#3D8AC6", "#529FD2", "#6AB4DC", "#8FD0E8", "#B4E6F4", "#CFF4FA"], 4, 0, 0.6, 0.35, 1.0))      # hielo: de #1F5FA8 a #8FD0E8, filos #CFF4FA
material("hondoG", Material(["#0C1E4E", "#102A64", "#15387C", "#1B4892", "#2259A6", "#2C6CB8", "#3A80C6", "#4A90CE", "#5AA0D6"], 3, 0, 0.7, 0.3, 0.5))                  # hielo por dentro: azul profundo
material("vidrioG", Material(["#2E63B0", "#3C74BE", "#4A86CC", "#5E9AD8", "#78B0E2", "#98C8EC", "#BCDFF5", "#DDF1FB"], 2, 0, 0.4, 0.25, 0.6))               # la capa de enfrente: azul claro con vetas casi blancas
material("nieveG", Material(["#8098C8", "#93ACD8", "#A6BEE4", "#B9D0EE", "#C8DCF4", "#D6E6F8", "#E4F0FC"], 4, 0, 1.0, 0.3, 0.6))                           # nieve: de #B9D0EE a #E4F0FC, nunca blanco puro
material("colosoG", Material(["#0E1636", "#14204A", "#1B2B5E", "#243872", "#2D4686", "#36539A", "#3E5FA6", "#567AC0", "#6E93D0"], 1, 0, 0.9, 0.3, 0.55))    # piedra azul marino del coloso
material("rocaG", Material(["#1C2342", "#2A3358", "#364170", "#434F82", "#4F5D8E", "#5A6A98", "#7484B0", "#8E9EC6"], 3, 0, 1.0, 0.5, 0.9))                 # roca azul violeta de los riscos
material("penaG", Material(["#2E2A3A", "#433C48", "#5A5058", "#72666A", "#8A7D7C", "#A1958E", "#B8ADA2", "#CEC5B8"], 3, 0, 1.0, 0.6, 0.9))                 # la peña de la selva (tibia) que parte la grieta
material("cristalG", Material(["#0E4A56", "#146A72", "#1C8C8E", "#2AB0A8", "#3FCFC0", "#57E8D8", "#8EF4E6", "#C4FCF2"], 3, 0.1, 0.35, 0.3, 1.2))            # cristal verde agua
material("sombraG", Material(["#0E1A40", "#142552", "#1B3266", "#24407A", "#2E508E", "#3A62A2", "#4C78B8", "#6690C8"], 2, 0, 0.8, 0.3, 0.3))                                     # lo que se adivina dentro del hielo
material("troncoG", Material(["#1E1C30", "#2C2940", "#3D384E", "#50495C", "#655D6C", "#7C7480"], 2, 0, 1.0, 0.5, 0.8))                                     # pino seco
material("auroraG", Material(luz="#57E8D8", derrame=2, fuerza=0.35))
material("auroraC", Material(luz="#C4FFF2", derrame=1, fuerza=0.2))
material("ambarG", Material(luz="#FFC860", derrame=2, fuerza=0.4))
material("corazonG", Material(luz="#E8A040", derrame=1, fuerza=0.25))
HIELOS = ("hieloG",)
SEIS = CUATRO + ("arriba", "abajo")
Z0 = -16.5                       # el centro (en z) del coloso dentro del nicho


# ───────────── herramientas ─────────────
def solo_(L, *lados):
    """Sólo se escriben las caras de esos lados."""
    return sin_caras(L, *[q for q in SEIS if q not in lados])


def sin_orilla(L, *lados):
    """De esos lados quita sólo las caras del plano de más afuera (las que quedan contra el muro o el piso)."""
    for lado in lados:
        eje, mas = dict(izq=(0, 0), der=(0, 1), abajo=(1, 0), arriba=(1, 1), frente=(2, 0), atras=(2, 1))[lado]
        hay = np.where((L.m > 0).any(tuple(e for e in range(3) if e != eje)))[0]
        M = np.zeros(L.m.shape, bool)
        M[tuple(slice(None) if e != eje else int(hay[-1] if mas else hay[0]) for e in range(3))] = True
        L.esconder(lado, M)
    return L


def pegado(L):
    """Espalda en z = 0 y sin caras atrás ni abajo."""
    M = np.zeros(L.m.shape, bool)
    M[:, :, L.cz - 1:] = True
    L.esconder("atras", M)
    return L.sin_piso()


def forma(L, si, mat="hieloG", tono=0.0):
    si = np.broadcast_to(si, L.m.shape)
    L.m[si] = NUM[mat] if mat else 0
    L.t[si] = tono


def caja_r(L, x0, y0, z0, x1, y1, z1):
    """Caja de rejilla (para `L.piel(lado, caja)`) dada en studs."""
    q = L.q
    return (L.cx + q(x0), L.cy + q(y0), L.cz + q(z0), L.cx + q(x1), L.cy + q(y1), L.cz + q(z1))


def azar(*v):
    """Número fijo entre 0 y 1 para cada casilla (enteros)."""
    s = 0.0
    for i, q in enumerate(v):
        s = s + np.asarray(q, float) * (12.9898, 78.233, 37.719, 4.581)[i]
    return np.abs(np.sin(s) * 43758.5453) % 1.0


def ab(P):
    a, b = AB(P)
    return np.broadcast_to(a, P.n).astype(np.float32), np.broadcast_to(b, P.n).astype(np.float32)


def de_frente(P, a):
    """`a` de la piel convertida en «a la derecha de quien la mira»."""
    return -a if P.lado in ("frente", "der") else a


def hielo_p(P, sem=0, celda=10.0, mats=HIELOS, fuerza=1.0, vetas=0.5, alto=None, grad=(-1.1, 0.9), periodo=7.0, veta_t=2.6):
    """Hielo pintado: facetas grandes (dos familias de diagonales), más claro arriba, y vetas diagonales casi blancas como en la postal."""
    a, b = ab(P)
    u = de_frente(P, a)
    M = P.mats(*mats)
    if not M.any():
        return
    uq, bq = np.floor(u), np.floor(b)
    f1 = np.floor((uq * 0.85 + bq * 0.5 + 300) / celda)
    f2 = np.floor((-uq * 0.42 + bq * 0.9 + 300) / (celda * 1.35))
    T = (np.round(azar(f1, f2, sem) * 4) / 4 - 0.5) * 2.2 * fuerza
    P.tono(M, T.astype(np.float32))
    if P.eje != 1:
        alto = alto or float(b[M].max())
        P.tono(M, (np.round(np.interp(b, [0, alto], grad) * 2) / 2).astype(np.float32))
    if vetas:
        v = u - b * 0.55 + 500
        li = np.floor(v / periodo)
        fr = v - li * periodo
        hv = azar(li, sem + 3)
        tramo = ((b * 0.045 + hv * 9) % 1.0) < 0.55
        g = P.L.k * 0.25
        P.tono(M & (fr < 2 * g + 0.01) & (hv < vetas) & tramo, veta_t)
        P.tono(M & (fr >= 2 * g + 0.01) & (fr < 4 * g + 0.01) & (hv < vetas * 0.5) & tramo, veta_t * 0.45)


def roca_p(P, sem=0, ancho=6.0, alto=9.0, mats=("rocaG",), fuerza=1.0, grad=(-0.9, 0.7), tope=46.0):
    """Roca en bloques verticales: cada columna de su tono, partida a alturas distintas, junta oscura y canto de arriba claro."""
    a, b = ab(P)
    M = P.mats(*mats)
    if not M.any():
        return
    g = P.L.k * 0.25
    col = np.floor((a + 200) / ancho)
    col = col + (azar(col, sem + 9) < 0.5) * ((a + 200 - col * ancho) > ancho * 0.55) * 0.5        # la mitad de las columnas, partidas en dos
    des = azar(col, sem + 1) * alto
    fil = np.floor((b + des) / alto)
    T = (np.round(azar(col, fil, sem) * 4) / 4 - 0.5) * 2.0 * fuerza
    fa, fb = (a + 200) - col * ancho, (b + des) - fil * alto
    T = T - 1.6 * (fa < g + 0.01) + 0.5 * ((fa >= g + 0.01) & (fa < 2 * g + 0.01)) - 1.2 * (fb < g + 0.01) * (azar(col, fil, sem + 5) < 0.6) + 0.8 * (fb > alto - g - 0.01)
    T = T + np.round(np.interp(b, [0, tope], grad) * 2) / 2
    P.tono(M, T.astype(np.float32))


def nevar(L, g=(1, 2), celda=4, sobre=("hieloG", "rocaG", "penaG"), sem=0, mat="nieveG", lleno=1.0, zona=None):
    """Nieve en todo lo que mira al cielo: los cubitos de más arriba de cada columna se vuelven nieve (más gorda a manchones)."""
    sol = L.m > 0
    encima = np.flip(np.cumsum(np.flip(sol, 1), 1), 1) - sol                      # cuántos macizos tiene arriba
    r = np.random.default_rng(L.semilla * 7 + sem)
    q = gordo(r, (sol.shape[0], sol.shape[2]), celda)
    G = (g[0] + np.floor(q * (g[1] - g[0] + 0.999))).astype(int)
    if lleno < 1:
        G = np.where(gordo(r, (sol.shape[0], sol.shape[2]), celda * 2) < lleno, G, 0)
    M = sol & (encima < G[:, None, :]) & np.isin(L.m, [NUM[n] for n in sobre])
    if zona is not None:
        M &= np.broadcast_to(zona, M.shape)
    L.m[M] = NUM[mat]
    L.t[M] = np.where(encima[M] == 0, 0.4, -0.6)
    return M


def carambano(L, x, y, z, largo, w=1.0, mat="hieloG"):
    """Carámbano que cuelga de (x, y, z): dos o tres tramos que adelgazan. Medidas en studs."""
    p = 1.0 / L.f
    w = max(p, round(w / p) * p)
    n = 3 if largo >= 3 and w >= 3 * p else 2 if w >= 2 * p else 1
    y1 = y
    for i in range(n):
        wi = max(p, round(w * (n - i) / n / p) * p)
        li = largo * (0.45 if i == 0 and n > 1 else 0.6 if i == 1 and n == 3 else 1.0) if i < n - 1 else None
        y0 = y - largo if i == n - 1 else y - largo * ((i + 1) / n) * 0.8
        L.B(x - wi / 2, y0, z - wi / 2, x + wi / 2, y1, z + wi / 2, mat, 0.8 + i * 0.6)
        y1 = y0


def burbujas(P, n, sem=0, tono=2.4, zona=None):
    """Burbujas atrapadas: puntos claros en racimos."""
    r = np.random.default_rng(sem)
    ok = np.argwhere(P.ok if zona is None else (P.ok & zona))
    if not len(ok):
        return
    M = P.hoja()
    for _ in range(n):
        a0, b0 = ok[int(r.integers(len(ok)))]
        for _ in range(int(r.integers(2, 6))):
            a1, b1 = int(a0 + r.integers(-3, 4)), int(b0 + r.integers(-5, 6))
            if 0 <= a1 < P.n[0] and 0 <= b1 < P.n[1]:
                M[a1, b1] = True
    P.tono(M, tono)


def linea(P, pts, g=1, M=None):
    """Raya quebrada entre puntos (studs) de `g` cubitos de gruesa."""
    M = P.hoja() if M is None else M
    f = P.L.f
    for (a0, b0), (a1, b1) in zip(pts[:-1], pts[1:]):
        n = int(max(abs(a1 - a0), abs(b1 - b0)) * f * 2) + 2
        for t in np.linspace(0, 1, n):
            i, j = int(math.floor((a0 + (a1 - a0) * t) * f)) + P.c0[0], int(math.floor((b0 + (b1 - b0) * t) * f)) + P.c0[1]
            M[max(0, i):max(0, i + g), max(0, j):max(0, j + g)] = True
    return M


def rombo_m(P, a0, b0, r, hueco=0.0):
    a, b = ab(P)
    d = np.abs(np.floor(a * P.L.f) / P.L.f + 0.5 / P.L.f - a0) + np.abs(np.floor(b * P.L.f) / P.L.f + 0.5 / P.L.f - b0)
    return (d <= r) & (d > hueco)


def espiral_m(P, a0, b0, n=3, g=1, paso=2, mano=1):
    """Espiral cuadrada sencilla (una sola, de línea gruesa): `n` vueltas, línea de `g` cubitos y `paso` cubitos de hueco."""
    M = P.hoja()
    f = P.L.f
    i, j = int(round(a0 * f)) + P.c0[0], int(round(b0 * f)) + P.c0[1]
    d, largo = 0, g + paso
    dirs = [(1, 0), (0, 1), (-1, 0), (0, -1)] if mano > 0 else [(-1, 0), (0, 1), (1, 0), (0, -1)]
    for k in range(n * 4):
        da, db = dirs[d % 4]
        for _ in range(largo):
            M[max(0, i):max(0, i + g), max(0, j):max(0, j + g)] = True
            i, j = i + da, j + db
        M[max(0, i):max(0, i + g), max(0, j):max(0, j + g)] = True
        d += 1
        if k % 2 == 1:
            largo += g + paso
    return M


def dib(P, D, a, b, M=None):
    """Pega un dibujo ([v][u], v hacia abajo, como se ve de frente) centrado en (a, b) (studs); lo que no cabe se recorta."""
    M = P.hoja() if M is None else M
    Q = D[::-1].T if P.eje != 1 else D.T
    if P.lado in ("frente", "der"):                 # en estas pieles `a` crece hacia la izquierda de quien mira
        Q = Q[::-1]
    a0, b0 = int(round(a * P.L.f + P.c0[0] - Q.shape[0] / 2)), int(round(b * P.L.f + P.c0[1] - Q.shape[1] / 2))
    i0, j0, i1, j1 = max(0, a0), max(0, b0), min(M.shape[0], a0 + Q.shape[0]), min(M.shape[1], b0 + Q.shape[1])
    if i1 > i0 and j1 > j0:
        M[i0:i1, j0:j1] |= Q[i0 - a0:i1 - a0, j0 - b0:j1 - b0]
    return M


def canto_p(P, mats, luz=1.6, g=1, repisas=1.0):
    """El filo de arriba, claro (casi blanco en el hielo); los labios de las repisas de más abajo, `repisas` veces eso."""
    M = P.labios() & P.mats(*mats)
    b = np.broadcast_to(np.arange(P.n[1])[None, :], P.n)
    cima = M & (b == np.where(P.ok, b, -1).max(1, keepdims=True))
    P.tono(cima, luz)
    if repisas:
        P.tono(M & ~cima, luz * repisas)


# ═════════════ 1. EL COLOSO ═════════════
def nicho_m(u, y, m=0.0):
    """El hueco del coloso visto de frente (u = a la derecha de quien mira): sigue el contorno del témpano, más angosto en la cabeza que en los hombros,
    con las cuatro esquinas en escalones disparejos. m = cuánto más grande (el vidrio lo tapa con 1 stud de sobra)."""
    techo = np.select([u < -23 - m, u < -19 - m, u < -10 - m, u > 24 + m, u > 20 + m, u > 15 + m], [46, 50, 54, 48, 52, 55], 58) + 2 * m
    piso = np.select([u < -24 - m, u < -21 - m, u > 25 + m, u > 22 + m], [5, 3, 4, 2.5], 1) - m
    return (np.abs(u) < 27 + m) & (y > piso) & (y < techo)


SOMBRA_C = ((-7.5, 7.5, 44, 55.5), (-16, 16, 31, 44), (-11, 11, 17, 31), (14.5, 25.5, 9, 43), (-25.5, -14.5, 9, 43), (-14, 14, 1, 17))      # el coloso visto de frente (x0, x1, y0, y1)
CIMA = [(-38, 42), (-35, 48), (-31, 54), (-26, 57), (-18, 60), (-10, 62), (-3, 64), (5, 66), (13, 68), (20, 70), (31, 66), (34, 60), (36, 48), (38, 38), (40, 0)]      # el contorno del témpano: desde u, hasta qué alto


def coloso_hielo():
    """El témpano (84 × 70 × 28, pegado): pico a la derecha de quien mira, hombro que sube en escalones disparejos por la izquierda, caída brusca a la derecha; hueco al frente.
    Una losa grande al frente (z = −28) y, detrás, dos contrafuertes más bajos que le dan fondo."""
    L = Zs(84, 70, 56, 900, k=2, m=1.0)
    x, y, z = L.xyz(0.5)
    u = -x
    top = np.select([u >= a for a, _ in CIMA[::-1]], [h for _, h in CIMA[::-1]], 0) + 0 * y
    zf = -28 + 0 * u + 0 * y
    zf = zf + np.where((u < -20) & (y > 38 + (np.floor((u + 38) / 3) * 3) * 1.45), 2.0, 0)       # faceta: la esquina de arriba a la izquierda entra dos studs
    zf = zf + np.where((u > 33.5), 2.5, 0)                                         # y la orilla derecha
    zf = zf + np.where((u > 13) & (u < 31) & (y > 62 + np.floor((31 - u) / 6) * 2.0), 1.5, 0)
    losa_ = (y < top) & (z > zf) & (z < 0) & (u > -38) & ((u < 38) | ((y > 34) & (z > -24) & (z < -4)))
    forma(L, losa_, "hieloG")
    top2 = np.select([u < -38, u > 37], [np.floor(np.interp(u, [-42, -38], [27, 39]) / 3) * 3, np.floor(np.interp(u, [37, 42], [31, 17]) / 3) * 3 + 1], 0)
    forma(L, (y < top2) & (z > -19 + np.where(np.abs(u) > 40, 4, 0)) & (z < 0) & (np.abs(u) < 42), "hieloG", -0.4)                 # contrafuertes
    for cx, cz, l in ((38.75, -22.5, 4), (39.25, -19, 2.5), (38.75, -15, 5.5), (39.25, -10.5, 2), (38.75, -6.5, 3.5)):             # carámbanos bajo el saliente de la derecha
        carambano(L, -cx, 34, cz, l, 1.0)
    # el hueco y el rebaje donde entra el vidrio
    forma(L, nicho_m(u, y, 1.0) & (z < -25.5), None)
    hueco = np.broadcast_to(nicho_m(u, y) & (z < -8) & (z > -29), L.m.shape)
    L.m[hueco] = 0
    junto = hueco.copy()
    for e in range(3):
        junto |= correr(hueco, e, 1) | correr(hueco, e, -1)
    dentro = junto & (L.m > 0)
    forma(L, dentro, "hondoG")
    # paredes, techo y piso: del color del hielo de afuera (así el hueco no se ve como una caja)
    L.t[dentro] = np.broadcast_to(np.round(np.interp(z, [-25, -17, -8], [6.0, 5.5, 5.0]) * 2) / 2 + 0 * x + 0 * y, L.m.shape)[dentro]
    # hielo del piso, que le agarra los pies; y carámbanos en el techo del hueco
    for s in (-1, 1):
        L.B(s * 0.5, 1, -25, s * 15.5, 2.5, -9, "hondoG", 4.5)
        L.B(s * 3, 1, -25.5, s * 13, 3.5, -22.5, "hondoG", 5.5)
    for cx, yt, cz, l in ((25, 46, -20, 2.5), (21, 50, -14, 3), (13, 54, -22, 2.5), (-17, 55, -21, 3.5), (-22, 52, -15, 4.5), (-25.5, 48, -22, 2.5), (9, 58, -12, 2.5), (-12, 58, -11, 3)):
        carambano(L, cx, yt, cz, l, 1.0, "hieloG")
    # pintura de afuera
    for i, lado in enumerate(("frente", "der", "izq")):
        hielo_p(L.piel(lado), 11 + i, 13.0, alto=70, vetas=0.8, periodo=6.0, grad=(-0.9, 0.7))
        canto_p(L.piel(lado), HIELOS, 1.8, repisas=0.5)
    hielo_p(L.piel("arriba"), 15, 9.0, vetas=0)
    # el fondo del hueco: azul medio detrás del coloso y más claro hacia la orilla (en facetas), con burbujas y grietas claras
    P = L.piel("frente", caja_r(L, -27.5, 0.5, -8, 27.5, 58.5, -7.5))
    a, b = ab(P)
    aq, bq = np.floor(a / 2) * 2 + 1, np.floor(b / 2) * 2 + 1
    d = np.full(P.n, 99.0, np.float32)
    for x0, x1, y0, y1 in SOMBRA_C:
        d = np.minimum(d, np.hypot(np.maximum(0, np.maximum(x0 - aq, aq - x1)), np.maximum(0, np.maximum(y0 - bq, bq - y1))))
    d = d + (azar(np.floor((aq + bq) / 8), np.floor((aq - bq) / 10), 4) - 0.5) * 4
    F = P.mats("hondoG")
    P.tono(F, (-np.round(np.interp(d, [0, 3, 6, 9], [3.5, 2.5, 1.0, 0.0]) * 2) / 2).astype(np.float32))
    r = np.random.default_rng(5)
    burbujas(P, 26, 3, 1.4, F)
    for a0, b0, n, da in ((-20, 50, 60, 0.5), (15, 55, 70, -0.35), (-8, 30, 40, 0.6), (22, 28, 44, 0.3), (-23, 20, 30, -0.4)):
        grieta(P, r, a0 * 2, b0 * 2, n, da, -1.0, 1.6)
    nevar(L, (2, 4), 6, sem=1)
    # montones de nieve al pie de los contrafuertes
    for x0, x1, z0, z1, h in ((36.5, 42, -24, -17, 2.5), (38, 42, -22, -18.5, 4), (-42, -37, -23, -17, 2), (-41, -38.5, -21.5, -18, 3.5), (38, 42, -28, -24, 1.0), (-42, -38, -27, -23, 1.5)):
        L.B(x0, 0, z0, x1, h, z1, "nieveG", 0.3)
    return pieza(P4(pegado(L)))


def coloso_vidrio():
    """La capa de hielo que tapa el nicho (56 × 60 × 2.5, z de −28 a −25.5): pocas facetas grandes, vetas diagonales, una grieta larga y el boquete del aliento."""
    L = Zs(56, 60, 5, 905, k=1, m=0.25)
    x, y, z = L.xyz(0.25)
    u = -x
    forma(L, nicho_m(u, y, 1.0) & (z > -0.75) & (z < 1.25), "vidrioG", 0.0)
    uq, yq = np.floor(u / 6) * 6 + 3, np.floor(y / 6) * 6 + 3     # facetas grandes, con la orilla en escalones de 6 studs
    d1 = uq * 0.75 + yq * 0.6
    cabe = nicho_m(u, y, 1.0)
    forma(L, cabe & (z < -0.5) & (z > -1.25) & (d1 > 8) & (d1 < 34), "vidrioG", 0.7)       # una banda diagonal que sale medio stud
    L.Q(-0.75, 42.0, -2, 0.75, 43.0, 2)                           # el boquete del aliento: chico y debajo de la barbilla, para que no le pinte una boca oscura
    L.Q(-0.25, 43.0, -2, 0.5, 43.5, 2)
    P = L.piel("frente")
    hielo_p(P, 21, 16.0, ("vidrioG",), 0.5, 0.85, 60, (-0.5, 0.5), 6.0, 4.5)
    r = np.random.default_rng(8)
    M = linea(P, [(9, 60), (7.5, 55), (4, 52), (3, 47), (1, 43.5)], 1)
    M |= linea(P, [(-1, 42), (-3, 39), (-2.5, 34), (-6, 28), (-5, 22), (-8, 16)], 1)
    M |= linea(P, [(4, 52), (8, 47), (9, 42)], 1) | linea(P, [(-2.5, 34), (2, 30), (3, 25)], 1)
    P.tono(M, -1.6)
    P.tono(np.roll(M, 1, 0) & ~M, 3.0)
    a, b = ab(P)
    P.tono(P.ok & (np.hypot(a, (b - 42.6) * 1.2) < 2.0) & (np.hypot(a, (b - 42.6) * 1.2) >= 1.0), 1.2)      # escarcha alrededor del boquete
    sin_orilla(L, "der", "izq", "arriba", "abajo")
    sin_caras(L, "atras")
    return pieza(P4(L, (0, 0, -26.75)))


def placas(P, cortes_b=(), cortes_a=(), mats=("colosoG",), hondo=-2.4, luz=0.9):
    """Uniones hundidas pintadas: rayas oscuras con su canto claro debajo o al lado. Medidas en studs."""
    a, b = ab(P)
    g = 1.0 / P.L.f
    M = P.mats(*mats)
    for c in cortes_b:
        P.tono(M & (b >= c) & (b < c + g), hondo), P.tono(M & (b >= c - g) & (b < c), luz)
    for c in cortes_a:
        P.tono(M & (a >= c) & (a < c + g), hondo), P.tono(M & (a >= c + g) & (a < c + 2 * g), luz * 0.6)


def piedra_p(L, sem=0, celda=7, lados=CUATRO, alto=None, grad=(-0.8, 0.7)):
    """La piedra del coloso: manchones gordos y más clara arriba."""
    for i, lado in enumerate(lados):
        P = L.piel(lado)
        M = P.mats("colosoG")
        if not M.any():
            continue
        a, b = ab(P)
        q = gordo(np.random.default_rng(sem + i), P.n, 2)
        n = ruido3((*P.n, 1), celda, sem + i)[..., 0]
        P.tono(M & (n > 0.62) & (q > 0.3), 0.6), P.tono(M & (n < 0.36) & (q > 0.3), -0.6)
        if lado != "arriba":
            h = alto or float(b[M].max())
            P.tono(M, (np.round(np.interp(b, [float(b[M].min()), h], grad) * 2) / 2).astype(np.float32))


def coloso_cabeza():
    """Cabeza de bloque (15 × 14 × 12): cuello en y = 42. Casco plano que sobresale, dos ojos ámbar a medio cerrar, pómulos, quijada y una muesca en la ceja."""
    L = Zs(15, 13.5, 13, 910, k=1, bajo=0.5, m=0.5)                  # local: y − 42, z − Z0
    L.B(-4, -0.5, -3.5, 4, 2.5, 3.5, "colosoG", -1.0)               # cuello
    L.B(-6, 2, -5, 6, 10, 5.5, "colosoG", 0.0)                      # cara
    L.B(-5.5, 2, -5.75, 5.5, 4.75, 4.5, "colosoG", 0.2)             # quijada
    for s in (-1, 1):
        L.B(s * 4.25, 4.75, -5.5, s * 6.75, 7.25, 3, "colosoG", 0.3)      # pómulos
    L.B(-7.5, 9.5, -6.5, 7.5, 13.5, 5.5, "colosoG", 0.5)            # el casco: frente ancha que sobresale
    L.Q(4.75, 11.5, -7, 8, 14, -4.5), L.Q(5.75, 10.75, -7, 8, 11.5, -5.5)      # la muesca rota de la ceja (a la izquierda de quien mira)
    L.Q(-8, 12.75, -7, -6.25, 14, -5.75)
    for s in (-1, 1):                                               # los ojos: dos rectángulos limpios de 3.5 × 1.75, sin nada que los tape
        x0, x1 = sorted((s * 1.0, s * 4.5))
        L.B(x0, 6.75, -5.25, x1, 8.5, -4.75, "ambarG")
    piedra_p(L, 3, grad=(-0.4, 0.4))
    P = L.piel("frente")
    S = P.mats("colosoG")
    P.tono(S & rombo_m(P, 0, 11.5, 1.3, 0.55), 1.2), P.tono(S & rombo_m(P, 0, 11.5, 0.55), -1.0)          # un rombo en la frente del casco
    return pieza(P4(sin_caras(L, "abajo"), (0, 42, Z0)))


CORAZON = (0, 37.0)              # centro del corazón (x, y) en el coloso


def coloso_torso():
    """Torso (32 × 27 × 13): de la cadera (y = 17) a los hombros (y = 44); ancho arriba, angosto en la cintura; placas, símbolos casi apagados y el corazón."""
    L = Zs(32, 27, 13, 920, k=2, m=0.5)                             # local: y − 17, z − Z0
    for x1, y0, y1, z0, z1 in ((9, 0, 7, -5.5, 5.5), (12.5, 7, 15, -6, 6), (16, 15, 27, -6, 6.5)):
        L.B(-x1, y0, z0, x1, y1, z1, "colosoG", 0.0)
    for s in (-1, 1):                                               # pectorales: dos placas que salen medio stud
        L.B(min(s * 2.5, s * 14.5), 16.5, -6.5, max(s * 2.5, s * 14.5), 25.5, -6, "colosoG", 0.3)
    x, y, z = L.xyz(0.5)
    d = np.maximum(np.abs(x), np.abs(y - (CORAZON[1] - 17)))
    forma(L, (d <= 3) & (z < -5.5) & (z > -7), "colosoG", 0.6)        # el corazón: un marco cuadrado de piedra… (en rombo, de lejos parecía una cruz)
    forma(L, (d <= 2) & (z < -5.5) & (z > -7), None)
    forma(L, (d <= 2) & (z < -5.5) & (z > -6), "corazonG")            # …con su luz, tenue, adentro
    piedra_p(L, 5, grad=(-0.4, 0.5))
    P = L.piel("frente")
    S = P.mats("colosoG")
    a, b = ab(P)
    for s in (-1, 1):                                                                              # una espiral sencilla en cada pectoral, en espejo, casi apagada
        E = espiral_m(P, s * 8.5, 21.0, 2, 1, 1, s)
        P.tono(S & E, -1.0), P.tono(S & np.roll(E, -1, 1) & ~E, 1.4)
        P.tono(S & rombo_m(P, s * 6.5, 11.0, 1.6, 0.6), 1.2)
    grieta(P, L.r, -18, 44, 22, 0.4, -1.0, -1.0), grieta(P, L.r, 20, 20, 14, -0.3, -1.0, -1.0)
    return pieza(P4(sin_caras(L, "abajo"), (0, 17, Z0)))


def coloso_brazo(s):
    """Brazo (11 × 34 × 11) que cuelga del hombro (x = ±20, y = 41) hasta y = 9: hombrera, brazo, antebrazo con banda y puño. s = +1: SU derecha (cadenas rotas de hielo); −1: su izquierda (rajada)."""
    L = Zs(11, 2, 11, 930 + (s > 0), k=2, bajo=32, m=0.5)           # local: y − 41, x ∓ 20, z − Z0
    L.B(-5.5, -5, -5.5, 5.5, 2, 5.5, "colosoG", 0.4)                # hombrera
    L.B(-4.5, 0.5, -4.5, 4.5, 2, 4.5, "colosoG", 0.8) if False else None
    L.B(-3.5, -14, -3.5, 3.5, -5, 3.5, "colosoG", -0.3)             # brazo
    L.B(-4.5, -24, -4.5, 4.5, -13, 4.5, "colosoG", 0.0)             # antebrazo
    L.B(-5, -32, -5, 5, -23.5, 5, "colosoG", 0.3)                   # puño
    L.Q(-6, -6, -6, s * -6 + (0 if s < 0 else 0), -5, 6) if False else None
    if s < 0:                                                       # la rajada: un tajo que le abre la hombrera y el brazo
        L.Q(1.5, -3.5, -6, 3.0, 2.5, -4.0), L.Q(0.5, -6.5, -6, 2.0, -3.5, -4.5), L.Q(2.5, 0.5, -6, 4.0, 2.5, -3.0)
    piedra_p(L, 7 + s, alto=2, grad=(-0.4, 0.5))
    for lado in CUATRO:
        P = L.piel(lado)
        S = P.mats("colosoG")
        a, b = ab(P)
        P.tono(S & (b < -17) & (b >= -20), 0.8)                     # la banda grabada del antebrazo
        for c in (-3, 0, 3):
            P.tono(S & rombo_m(P, c, -18.5, 1.0, 0.0), 1.4)
        if lado == "frente" and s < 0:
            grieta(P, L.r, 6, -12, 30, -0.25, -1.0, -1.0)
    partes = [P4(L, (s * 20, 41, Z0))]
    if s > 0:                                                       # cadenas rotas de hielo en la muñeca
        K = Zs(11, 1, 11, 936, k=2, bajo=8, m=0.5)
        K.B(-5.5, -1.5, -5.5, 5.5, 0, 5.5, "hieloG", 0.5)
        K.Q(-5, -2, -5, 5, 1, 5)
        for (cx, cz, l) in ((-5.25, -5.25, 6), (4.75, -5.25, 3.5), (-5.25, 3, 4.5)):
            for i in range(int(l / 1.5)):
                K.B(cx - (0.5 if i % 2 else 0), -1.5 - (i + 1) * 1.5, cz, cx + 1 + (0 if i % 2 else 0.5) - 0.5, -1.5 - i * 1.5 - 0.5, cz + 0.5 + (0.5 if i % 2 else 0), "hieloG", 0.8 if i % 2 else 0.0)
        for lado in CUATRO:
            canto_p(K.piel(lado), HIELOS, 1.2)
        partes.append(P4(K, (s * 20, 41 - 21.5, Z0)))
    return pieza(*partes)


def coloso_piernas():
    """Piernas (28 × 20 × 13): dos piernas gruesas y separadas, de y = 1 a y = 21 (lo de arriba de 17 queda metido en el torso)."""
    L = Zs(28, 20, 13, 940, k=2, m=0.5)                             # local: y − 1, z − Z0
    for s in (-1, 1):
        f = lambda a, b: (min(s * a, s * b), max(s * a, s * b))
        (x0, x1) = f(1.5, 14)
        L.B(x0, 0, -6.5, x1, 3.5, 6.5, "colosoG", -0.4)             # pie
        (x0, x1) = f(2.5, 13)
        L.B(x0, 3.5, -5, x1, 10, 5.5, "colosoG", 0.0)               # espinilla
        (x0, x1) = f(3.5, 12)
        L.B(x0, 7.5, -6, x1, 11, -5, "colosoG", 0.6)                # rodillera
        (x0, x1) = f(2, 13.5)
        L.B(x0, 10, -5.5, x1, 14, 5.5, "colosoG", 0.2)              # muslo
    L.B(-13.5, 13, -6, 13.5, 16, 6, "colosoG", 0.4)                 # cinturón
    L.B(-3.5, 10.5, -6.5, 3.5, 16, -5.5, "colosoG", 0.8)            # el faldón del centro
    L.B(-8.5, 16, -5, 8.5, 20, 5, "colosoG", -1.0)                  # por dentro del torso (no se ve: para que no se abra hueco al respirar)
    piedra_p(L, 9, grad=(-0.4, 0.4))
    for lado in CUATRO:
        P = L.piel(lado)
        S = P.mats("colosoG")
        a, b = ab(P)
        if lado in ("frente", "atras"):
            P.tono(S & rombo_m(P, 0, 13.0, 1.6, 0.6), 1.2)
            for s in (-1, 1):
                P.tono(S & rombo_m(P, s * 7.75, 9.2, 1.2, 0.5), 1.2)
    return pieza(P4(sin_caras(L, "abajo"), (0, 1, Z0)))


# ═════════════ 2. LOSAS Y RISCOS ═════════════
def losa(sem, w, h, d, alza=0.7, inclina=0.12, punta=0.0):
    """Losa de hielo suelta: planos inclinados, el filo de arriba casi blanco, vetas diagonales. alza: qué tanto del alto tiene la orilla baja; se ve por todos lados."""
    L = Zs(w, h, d, sem, k=2, m=0.5)
    x, y, z = L.xyz(0.5)
    u = -x
    paso = 3.0 if h > 20 else 1.5
    top = h - np.floor(h * (1 - alza) * (w / 2 - u) / w / paso) * paso
    yq = np.floor(y / (h / 4.01)) * (h / 4.01)
    zf = -d / 2 + np.floor(yq * inclina * 2) / 2                     # se echa para atrás al subir
    zb = d / 2 - np.floor(yq * inclina * 0.6 * 2) / 2 - np.where(u < -w * 0.15, 1.5, 0)
    lado = np.abs(u) < w / 2 - np.where(y > h * 0.55, np.where(u < 0, 1.0, 0.0), 0.0) - punta * np.clip(y / h - 0.5, 0, 1) * w * 0
    forma(L, (y < top) & (z > zf) & (z < zb) & lado, "hieloG")
    # una faceta que muerde la esquina de enfrente
    forma(L, (u > w * 0.2) & (z < zf + 1.5) & (y > h * 0.35 + (w / 2 - u) * 1.2), None)
    for i, lad in enumerate(CUATRO):
        P = L.piel(lad)
        hielo_p(P, sem + i, max(6.0, w * 0.4), alto=h, vetas=0.7, periodo=5.0)
        canto_p(P, HIELOS, 2.4, repisas=0.25)
        a, b = ab(P)
        P.tono(P.mats("hieloG") & (b < 1.5), -0.8)
    hielo_p(L.piel("arriba"), sem + 9, 6.0, vetas=0, fuerza=0.4)
    P = L.piel("arriba")
    P.tono(P.mats("hieloG"), 1.6)
    nevar(L, (1, 1), 4, lleno=0.45, sem=2)
    L.B(-w / 2, 0, -d / 2, -w / 2 + w * 0.45, 1.0 if h > 20 else 0.5, -d / 2 + 2, "nieveG", 0.2)
    return L.sin_piso()


def losa_a():
    return pieza(P4(losa(950, 26, 46, 13, 0.72, 0.07)))


def losa_b():
    return pieza(P4(losa(953, 18, 27, 11, 0.6, 0.09)))


def losa_c():
    return pieza(P4(losa(956, 17, 12, 11, 0.5, 0.12)))


ORILLA_R = dict(izq=(40.0, -10.0), der=(41.0, -11.0))        # alto y frente de las dos orillas de todo risco: la derecha tapa a la izquierda del vecino


def risco(tipo):
    """Pared de montaña (44 × 46 × 16, pegada): bloques verticales de roca azul violeta, repisas con nieve gorda, vetas de hielo.
    Las orillas (2 studs de cada lado) son iguales en los tres: casan en cualquier orden."""
    sem = dict(A=960, B=970, C=980)[tipo]
    L = Zs(44, 46, 32, sem, k=2, m=0.5)
    # columnas: (x0, x1, alto, frente, desde dónde se mete, cuánto se mete)
    cols = dict(A=[(-20, -13, 44, -13, 30, 3), (-13, -5, 37, -16, 0, 0), (-5, 3, 46, -12, 36, 4), (3, 11, 33, -15, 20, 2.5), (11, 18, 42, -13, 26, 4)],
                B=[(-20, -12, 35, -15, 22, 3), (-12, -6, 46, -12, 38, 3), (-6, 4, 29, -13, 0, 0), (4, 10, 43, -14, 30, 3), (10, 18, 38, -16, 14, 4)],
                C=[(-20, -14, 41, -12, 32, 3), (-14, -4, 46, -15, 24, 3), (-4, 2, 32, -10, 0, 0), (2, 12, 45, -16, 34, 4), (12, 18, 34, -13, 16, 3)])[tipo]
    L.B(-22, 0, ORILLA_R["izq"][1], -20, ORILLA_R["izq"][0], 0, "rocaG", 0.0)
    L.B(18, 0, ORILLA_R["der"][1], 22, ORILLA_R["der"][0], 0, "rocaG", 0.0)
    for x0, x1, h, zf, h2, m in cols:
        L.B(x0, 0, zf, x1, h2 or h, 0, "rocaG", 0.0)
        if h2:
            L.B(x0 + (1 if (x0 + sem) % 2 else 0), h2, zf + m, x1 - (0 if (x0 + sem) % 2 else 1), h, 0, "rocaG", 0.0)
    for x0, x1, h, zf in dict(A=[(-18, -15, 9, -16), (6, 10, 6, -16)], B=[(-16, -13, 7, -16), (0, 3, 11, -15.5)], C=[(-11, -8, 8, -16), (13, 17, 6, -16)])[tipo]:
        L.B(x0, 0, zf, x1, h, zf + 4, "rocaG", 0.3)                 # peñas al pie
    if tipo == "A":                                                 # una lengua de hielo que baja
        for x0, x1, y0, y1, zf in ((-13, -5, 31, 37, -16.0), (-12, -6, 37, 38.5, -14), (-12.5, -6, 19, 31, -16.0), (-11.5, -7, 9, 19, -16.0), (-10.5, -8, 3, 9, -16.0), (-10, -9, 0, 3, -16.0)):
            L.B(x0, y0, zf, x1, y1, zf + 3, "hieloG", 0.5)
        carambano(L, -6.5, 31, -14.5, 3.5, 1.0), carambano(L, -12, 19, -15, 2.5, 1.0)
    if tipo == "B":                                                 # repisa con dos pinitos secos
        L.B(-7, 13, -16, 5, 15.5, -11, "rocaG", 0.4)
    if tipo == "C":                                                 # una rajada con cristales verde agua
        L.Q(-4.5, 0, -16, -1, 22, -5), L.Q(-4, 22, -16, -2, 28, -6), L.Q(-3.5, 28, -16, -2.5, 31, -8)
        for x0, x1, y0, y1, zc in ((-4.5, -3.5, 0, 8, -11), (-3.5, -2, 3, 13, -9.5), (-2, -1, 0, 5.5, -12), (-4.5, -3, 11, 18, -9), (-2.5, -1, 14, 21.5, -10), (-3.5, -2.5, 20, 26, -8.5)):
            L.B(x0, y0, zc, x1, y1, -5, "cristalG", 0.5)
            L.B(x0, y0 + 1, zc - 0.5, x1, y1 - 1.5, zc, "auroraG")
    for i, lado in enumerate(("frente", "der", "izq")):
        P = L.piel(lado)
        roca_p(P, sem + i, 7.0, 12.0)
        hielo_p(P, sem + 4, 8.0, alto=40, vetas=0.6, periodo=4.0)
        canto_p(P, HIELOS, 1.6)
        if lado == "frente":                                        # vetas de hielo pintadas en la roca: cortas y quebradas
            r = np.random.default_rng(sem)
            for k in range(5):
                a0, b0 = float(r.uniform(-16, 14)), float(r.uniform(12, 40))
                pts = [(a0, b0)]
                for _ in range(int(r.integers(2, 4))):
                    pts.append((pts[-1][0] + float(r.uniform(2, 5)), pts[-1][1] - float(r.uniform(1.5, 5))))
                V = linea(P, pts, 1) & P.mats("rocaG")
                P.mat(V, "hieloG", 1.5)
    nevar(L, (2, 4), 4, sem=3, zona=np.abs(L.xyz(0.5)[0]) < 18)
    nevar(L, (2, 2), 4, sem=3)
    partes = [P4(pegado(L))]
    if tipo == "B":
        for (px, py, pz, h, sm) in ((-4.5, 15.5, -14, 9, 1), (2, 15.5, -13, 6.5, 2)):
            partes.append(P4(pino_seco(sem + sm, h), (px, py, pz)))
    return pieza(*partes)


def pino_seco(sem, h):
    """Arbolito pelón: tronco torcido y una rama por lado, a distinta altura y con la punta caída (de frente nunca se cruzan)."""
    L = Zs(5, h, 5, sem, k=2, m=0.5)
    mitad = math.floor(h * 0.55 * 2) / 2
    L.B(-0.5, 0, -0.5, 0.5, mitad, 0.5, "troncoG", 0.0)
    L.B(0, mitad, -0.5, 0.5, h, 0.5, "troncoG", 0.2)
    for f, x0, x1, punta in ((0.34, 0.5, 2.5, 2.0), (0.62, -2.0, 0, -2.0)):
        y = math.floor(h * f * 2) / 2
        L.B(x0, y, -0.5, x1, y + 0.5, 0.5, "troncoG", 0.3)
        L.B(punta, y - 1, -0.5, punta + 0.5, y, 0.5, "troncoG", -0.2)
    nevar(L, (1, 1), 2, sobre=("troncoG",), lleno=0.8)
    return sin_caras(L, "abajo")


# ═════════════ 3. LUGARES ═════════════
def cascada():
    """Cascada congelada (28 × 42 × 14, pegada). Pasillo detrás: z de −1 a −9, 9 de alto, de x = −14 (boca abierta) a x = 8. Cortina de z = −9 a −13 con dos rendijas."""
    L = Zs(28, 42, 28, 1000, k=2, m=0.5)
    x, y, z = L.xyz(0.5)
    # chorros de hielo: (x0, x1, alto de la cresta, frente abajo). Cada uno nace pegado al risco y se va echando hacia afuera al caer.
    cols = [(-14, -11.5, 37, -11), (-11.5, -8, 40, -13), (-8, -5.5, 39, -11.5), (-5.5, -1.5, 42, -13), (-1.5, 1.5, 40, -11), (1.5, 5.5, 41.5, -13), (5.5, 8.5, 39, -11.5), (8.5, 12, 40.5, -13), (12, 14, 36, -10.5)]
    for i, (x0, x1, h, zf) in enumerate(cols):
        for f, zz in ((0.62 + 0.05 * (i % 3), zf), (0.86 + 0.02 * (i % 2), zf + 2.5), (0.95, zf + 6), (1.0, min(-3.0, zf + 9.5))):
            L.B(x0, 0, zz, x1, math.floor(h * f * 2) / 2, 0, "hieloG", 0.0)
    L.Q(-14.5, 0, -9, 8, 9, -1)                                     # el pasillo
    L.B(-14, 0, -1, 14, 30, 0, "hieloG", -0.5)                      # la pared de atrás
    for cx, y0, y1 in ((-3.5, 1.5, 7.5), (3.5, 1.0, 6.0)):          # dos rendijas con luz verde agua
        L.Q(cx - 0.5, y0, -14, cx + 0.5, y1, -9)
        L.B(cx - 0.5, y0, -11.5, cx + 0.5, y1, -11, "auroraG")
    for cx, cz, l in ((-10, -3, 1.0), (-6, -6, 1.5), (-1, -4, 1.0), (3, -7, 1.5), (6, -3, 1.0)):
        carambano(L, cx, 9 + l, cz, l, 0.5)
    for i, lado in enumerate(("frente", "der", "izq")):
        P = L.piel(lado)
        hielo_p(P, 31 + i, 9.0, alto=42, vetas=0.3)
        a, b = ab(P)
        M = P.mats("hieloG")
        P.tono(M & (np.floor(a * 2) % 3 == 0), -0.7), P.tono(M & (np.floor(a * 2) % 5 == 1), 0.8)       # estrías de agua que caía
        canto_p(P, HIELOS, 1.6)
    # por dentro: azul hondo
    dentro = (x > -14) & (x < 8.6) & (y < 9.6) & (z > -9.6) & (z < -0.4) & (L.m > 0)
    L.m[np.broadcast_to(dentro, L.m.shape) & (L.m == NUM["hieloG"])] = NUM["hondoG"]
    L.t[np.broadcast_to(dentro, L.m.shape) & (L.m == NUM["hondoG"])] = 2.0
    nevar(L, (1, 2), 3, sem=4, zona=(y > 38.5) | (z > -3.5))
    partes = [P4(pegado(L))]
    Pz = Zs(28, 0.25, 28, 1005, k=1, m=0.25)                        # la poza congelada, plana
    Pz.B(-14, 0, -14, 14, 0.25, -8.5, "hieloG", 1.0)
    P = Pz.piel("arriba")
    hielo_p(P, 39, 5.0, vetas=0.6, periodo=3.0)
    partes.append(P4(solo_(Pz, "arriba", "frente", "der", "izq")))
    return pieza(*partes)


def cueva():
    """Peñasco de roca y hielo con cueva (34 × 23 × 26): boca hacia −Z de 11 × 10 libres y sin escalón; adentro 15 × 11 × 17. Terminado por los cuatro lados.
    Es un montón de columnas de roca de distinto alto (como los riscos), con hielo en las esquinas y un dintel de hielo sobre la boca."""
    L = Zs(34, 23, 26, 1010, k=2, m=0.5)
    x, y, z = L.xyz(0.5)
    r = np.random.default_rng(1010)
    xs, zs = [-17, -12.5, -7.5, -2, 3.5, 8, 12.5, 17], [-13, -9, -4, 1.5, 6.5, 10, 13]
    for i, (x0, x1) in enumerate(zip(xs[:-1], xs[1:])):
        for j, (z0, z1) in enumerate(zip(zs[:-1], zs[1:])):
            cx, cz = (x0 + x1) / 2 - 1.5, (z0 + z1) / 2 + 1.0
            h = 23.5 * max(0.0, 1 - (cx / 21) ** 2 - (cz / 16.5) ** 2) ** 0.6 + float(r.uniform(-2.5, 2.0))
            h = min(23, max(8.0 if (i in (0, 6) or j in (0, 5)) else 14.5, round(h * 2) / 2))
            if (i, j) == (2, 3):
                h = 23
            hielo = (i, j) in ((0, 0), (0, 1), (6, 0), (6, 4), (6, 5), (0, 5), (5, 0), (1, 5))
            L.B(x0, 0, z0, x1, h, z1, "hieloG" if hielo else "rocaG", 0.3 if hielo else 0.0)
    L.B(-7, 10, -13, 7, 13, -11, "hieloG", 0.6)                     # dintel de hielo sobre la boca
    L.Q(-5.5, 0, -14, 5.5, 10, -8)                                  # la boca: 11 × 10
    L.Q(-7.5, 0, -9, 7.5, 11, 8)                                    # adentro: 15 × 11 × 17
    dentro = (np.abs(x) < 8.1) & (y < 11.6) & (z > -13) & (z < 8.6) & (L.m > 0) & ((np.abs(x) > 5.5) | (y > 10) | (z > -9))
    forma(L, dentro & (z > -11), "hondoG", 2.5)
    for cx, cz, l in ((-5, -5, 1.5), (-2, 0, 1.0), (3, -3, 1.5), (5.5, 4, 1.0), (-4.5, 5, 1.5), (0.5, 6, 1.0), (2, -7, 1.0)):
        carambano(L, cx, 11, cz, l, 0.5, "hieloG")
    for cx, cy, cz in ((-7.5, 4, -4), (-7.5, 7, 3), (7, 3.5, 0), (7, 7.5, 5), (-2, 5, 8), (3.5, 8, 8), (-7.5, 2, 6), (7, 6, -6)):      # cristales chicos encendidos en las paredes
        if abs(cx) > 6:
            s = 1 if cx > 0 else -1
            L.B(min(cx, cx + s * 0.5), cy, cz, max(cx, cx + s * 0.5), cy + 1.5, cz + 1, "auroraG")
        else:
            L.B(cx, cy, cz - 0.5, cx + 1, cy + 1.5, cz, "auroraG")
    carambano(L, -6, 10, -12, 0.5, 0.5), carambano(L, 6.25, 13, -12.5, 2.5, 1.0), carambano(L, -6.5, 13, -12.5, 1.5, 1.0)
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        roca_p(P, 51 + i, 5.0, 9.0, tope=23)
        hielo_p(P, 55 + i, 7.0, alto=20, vetas=0.6, periodo=4.0)
        canto_p(P, HIELOS, 1.6)
    nevar(L, (1, 3), 4, sem=5)
    return pieza(P4(L.sin_piso()))


def repisa():
    """Saliente de hielo para subir brincando (10 × 6 × 7, pegada). y = 0 es donde se pisa; baja en punta hasta y = −6 con carámbanos."""
    L = Zs(10, 0.5, 14, 1020, k=1, bajo=6.25, m=0.25)
    L.B(-5, -1.25, -7, 5, 0, 0, "hieloG", 0.4)
    L.B(-4.25, -2.5, -6, 4, -1.25, 0, "hieloG", 0.0)
    L.B(-3, -3.75, -4.5, 3.25, -2.5, 0, "hieloG", -0.3)
    L.B(-1.5, -5, -3, 2, -3.75, 0, "hieloG", -0.6)
    L.B(-0.5, -6, -1.5, 0.75, -5, 0, "hieloG", -0.8)
    for cx, cz, y0, l in ((-4.25, -6.25, -1.25, 2.5), (3.75, -6.0, -1.25, 1.75), (-2.25, -5.25, -2.5, 2.0), (2.5, -3.75, -3.75, 1.5), (0.5, -6.25, -1.25, 1.25)):
        carambano(L, cx, y0, cz, l, 0.5)
    for i, lado in enumerate(("frente", "der", "izq")):
        P = L.piel(lado)
        hielo_p(P, 61 + i, 4.0, vetas=0.6, periodo=2.5, alto=0.01, grad=(0, 0))
        canto_p(P, HIELOS, 1.2)
    P = L.piel("arriba")
    P.mat(P.ok, "nieveG", 0.3)
    a, b = ab(P)
    q = gordo(L.r, P.n, 3)
    P.mat(P.ok & (q > 0.72) & (b > -6.5), "hieloG", 2.0)
    M = np.zeros(L.m.shape, bool)
    M[:, :, L.cz - 1:] = True
    L.esconder("atras", M)
    return pieza(P4(L))


def _figura(tipo):
    """El guerrero dibujado con polígonos (studs, como se ve de frente): {parte: máscara [v][u]} a 4 cubitos por stud, en una hoja de 9 × 14."""
    from PIL import Image, ImageDraw
    if tipo == "A":                 # a medio paso, cubriéndose con el antebrazo; la lanza inclinada al otro lado
        D = dict(capa=[[(1.2, 8.8), (3.4, 3.0), (2.4, 1.4), (0.6, 4.8)]],
                 lanza=[[(0.8, 0.2), (1.3, 0.2), (3.9, 12.4), (3.4, 12.4)], [(3.1, 12.2), (4.2, 12.2), (4.0, 13.6)]],
                 cuerpo=[[(-2.6, 0), (-1.2, 0), (0.0, 4.8), (-1.5, 4.8)], [(-3.3, 0), (-1.2, 0), (-1.2, 0.7), (-3.3, 0.7)], [(0.9, 0), (2.2, 0), (1.3, 4.8), (0.0, 4.8)], [(0.9, 0), (2.9, 0), (2.9, 0.7), (0.9, 0.7)],
                         [(-1.6, 4.6), (1.4, 4.6), (1.9, 8.7), (-2.0, 8.7)], [(1.3, 8.6), (2.2, 8.4), (3.1, 6.6), (2.3, 6.2)]],
                 casco=[[(-1.1, 8.7), (1.1, 8.7), (1.1, 10.7), (-1.1, 10.7)], [(-1.5, 10.0), (1.5, 10.0), (1.2, 10.9), (-1.2, 10.9)], [(-0.4, 10.9), (0.4, 10.9), (0.4, 11.6), (-0.4, 11.6)]],
                 brazo=[[(-2.0, 8.7), (-1.2, 7.8), (-3.2, 7.4), (-3.5, 8.3)], [(-3.5, 7.5), (-2.7, 7.3), (-0.3, 9.6), (-0.9, 10.3)]])
    else:                           # rodilla en tierra, la cabeza baja, apoyado en la lanza
        D = dict(capa=[[(0.9, 7.4), (3.3, 2.2), (3.5, 0.3), (1.3, 3.4)]],
                 lanza=[[(-2.2, 0.2), (-1.7, 0.2), (-4.0, 12.0), (-4.4, 11.8)], [(-4.5, 11.6), (-3.6, 11.9), (-4.3, 13.2)]],
                 cuerpo=[[(-0.5, 3.9), (1.0, 3.9), (0.9, 0.6), (-0.5, 0.6)], [(-0.5, 0), (2.7, 0), (2.7, 0.8), (-0.5, 0.8)], [(0.0, 3.1), (0.0, 4.5), (-2.9, 4.7), (-2.9, 3.4)], [(-3.1, 0), (-1.9, 0), (-1.9, 3.6), (-3.1, 3.6)],
                         [(-3.8, 0), (-1.9, 0), (-1.9, 0.7), (-3.8, 0.7)], [(-1.0, 3.7), (1.3, 3.7), (0.8, 7.5), (-2.2, 7.3)], [(-1.9, 7.1), (-1.3, 6.3), (-2.9, 5.3), (-3.4, 6.0)]],
                 casco=[[(-2.7, 7.1), (-0.5, 7.1), (-0.5, 9.1), (-2.7, 9.1)], [(-3.1, 8.4), (-0.2, 8.4), (-0.5, 9.3), (-2.8, 9.3)], [(-2.0, 9.3), (-1.2, 9.3), (-1.2, 10.0), (-2.0, 10.0)]],
                 brazo=[])
    sale = {}
    for n, polis in D.items():
        im = Image.new("1", (36, 56), 0)
        dr = ImageDraw.Draw(im)
        for p in polis:
            dr.polygon([((u + 4.5) * 4, (14 - v) * 4) for u, v in p], fill=1)
        sale[n] = np.asarray(im).astype(bool)
    return sale


def estatua(tipo):
    """Guerrero antiguo congelado a medio paso (9 × 14 × 8): bloque de hielo tosco y agrietado con la figura adentro (cascos, capa, lanza inclinada)."""
    sem = 1030 if tipo == "A" else 1040
    L = Zs(9, 14, 8, sem, k=1, m=0.25)
    # escalones del bloque, en u (a la derecha de quien mira): el copete queda del lado de la punta de la lanza
    for u0, u1, z0, z1, h in ((-4.5, 4.5, -4, 4, 8.5), (-4.25, 4.5, -3.5, 3.75, 12), (-1.75, 4.5, -3, 3, 14)) if tipo == "A" else ((-4.5, 4.5, -4, 4, 8), (-4.5, 3.25, -3.75, 3.5, 11), (-4.5, 0.5, -3, 3, 14)):
        L.B(-u1, 0, z0, -u0, h, z1, "hieloG", 0.0)
    L.Q(-4.6, 6.5, -4.1, -3.5, 14.1, -2.5), L.Q(3.25, 4.5, 2.5, 4.6, 14.1, 4.1), L.Q(-4.6, 0, 2.75, -3.0, 3.5, 4.1), L.Q(2.5, 10.5, -4.1, 4.6, 14.1, -3.25)      # esquinas que se cayeron
    F = _figura(tipo)
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        hielo_p(P, sem + i, 4.0, alto=14, vetas=0.6, periodo=2.5)
        canto_p(P, HIELOS, 1.6, repisas=0.4)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        H = P.mats("hieloG")
        for n, t in (("capa", -1.6), ("lanza", 3.6), ("cuerpo", 0.0), ("brazo", 1.6), ("casco", 2.6)):
            D = F[n] if lado == "frente" else F[n][:, ::-1]
            M = dib(P, D, 0, 7.0) & (H | P.mats("sombraG"))
            P.mat(M, "sombraG", t if lado == "frente" else t * 0.5 - 0.5)
        Q = P.mats("sombraG")                                       # un halo claro alrededor: el hielo que lo envuelve
        P.tono(dilata(Q, 1) & ~Q & H, 1.0)
        for a0, b0, n_, da in ((-8, 50, 26, 0.3), (10, 30, 18, -0.4), (-2, 44, 14, 0.5)):
            grieta(P, L.r, a0, b0, n_, da, -1.0, 2.6)
    nevar(L, (1, 2), 3, sem=6)
    return pieza(P4(L.sin_piso()))


def grieta_helada():
    """La puerta (26 × 29 × 13): una peña partida en dos por un hielo que crece hacia afuera; en medio la rendija (6 × 13, más angosta arriba) llena de luz verde agua."""
    L = Zs(26, 29, 13, 1050, k=2, m=0.5)
    for x0, x1, z0, z1, h in ((-13, -3, -6.5, 6.5, 14), (-12, -3.5, -6, 6, 21), (-10.5, -4, -5, 5, 26), (-8.5, -4.5, -4, 4, 29),
                              (3, 13, -6.5, 6.5, 12), (3.5, 12, -6, 6, 18), (4, 10, -5, 5.5, 22), (4.5, 8, -4, 4, 24.5)):
        L.B(x0, 0, z0, x1, h, z1, "penaG", 0.0)
    # el hielo que la parte: sale por enfrente y por atrás
    for x0, x1, z0, z1, y0, h in ((-5, 5, -5.5, 5.5, 0, 17), (-4, 4, -6.5, 6.5, 0, 15), (-3, 3.5, -4, 4, 15, 21), (-5.5, -3, -6.5, 6.5, 0, 9), (3, 6, -6.5, 6.5, 0, 7), (-2, 1.5, -3, 3, 21, 24)):
        L.B(x0, y0, z0, x1, h, z1, "hieloG", 0.4)
    # la rendija: 6 de ancho abajo, más angosta arriba, 13 de alto
    for x1, y0, y1 in ((3, 0, 5), (2.5, 5, 9), (1.5, 9, 11.5), (1.0, 11.5, 13)):
        L.Q(-x1, y0, -7, x1, y1, 7)
        L.B(-x1, y0, -0.5, x1, y1, 0.5, "auroraG")
    for i, lado in enumerate(CUATRO):
        P = L.piel(lado)
        roca_p(P, 71 + i, 5.0, 6.0, ("penaG",), tope=29)
        hielo_p(P, 75 + i, 6.0, alto=24, vetas=0.6, periodo=3.5)
        canto_p(P, HIELOS, 1.6)
        # escarcha que trepa por la piedra
        a, b = ab(P)
        q = ruido3((*P.n, 1), 5, 80 + i)[..., 0]
        F = P.mats("penaG") & (q + np.abs(a) * (0.03 if lado in ("frente", "atras") else 0) + b * 0.016 < 0.62)
        P.mat(F & (gordo(L.r, P.n, 2) > 0.35), "nieveG", -0.6)
    nevar(L, (1, 1), 3, sem=7, sobre=("hieloG", "penaG"))
    for x0, x1, z0, z1, h in ((-9, 9, -6.5, -5, 1.0), (-6, 6, 5, 6.5, 1.0)):
        L.B(x0, 0, z0, min(x1, -3), h, z1, "nieveG", 0.0), L.B(max(x0, 3), 0, z0, x1, h, z1, "nieveG", 0.0)
    partes = [P4(L.sin_piso())]
    for sem, w, h, (px, py, pz), g in ((1, 2.0, 9, (-5.5, 0, -5.0), (-4, 0, 24)), (2, 1.5, 6.5, (5.5, 0, -5.25), (-4, 0, -28)), (3, 2.0, 8, (4.5, 0, 5.0), (4, 0, -22)), (4, 1.5, 6, (-5, 0, 5.25), (4, 0, 26))):
        partes.append(en_(prisma(1055 + sem, w, h, 1, False, 2, "hieloG")[0], (px, py - 0.5, pz), g))
    return pieza(*partes)


# ═════════════ 4. PARA REGAR ═════════════
def prisma(sem, w, h, punta=1, luz=True, k=1, mat="cristalG"):
    """Un cristal: prisma cuadrado con punta escalonada. El corazón (una franja al centro de cada cara) va encendido."""
    L = Zs(w, h, w, sem, k=k, m=0.25)
    p = 1.0 / L.f
    hp = h - punta * max(p, w / 4)
    L.B(-w / 2, 0, -w / 2, w / 2, hp, w / 2, mat, 0.0)
    for i in range(punta):
        wi = w / 2 * (punta - i) / (punta + 1)
        wi = max(p / 2, round(wi / p) * p)
        L.B(-wi, hp + i * (h - hp) / punta, -wi, wi, hp + (i + 1) * (h - hp) / punta, wi, mat, 0.6)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = ab(P)
        M = P.mats(mat)
        P.tono(M, (np.round(np.interp(b, [0, h], [-1.5, 1.5]))).astype(np.float32))
        P.tono(M & (a < -w / 2 + p), 1.5)
    partes = [L]
    if luz:
        G = L.gemelo(0.15)
        for lado in (CUATRO if luz is True else luz):
            P = L.piel(lado)
            a, b = ab(P)
            P.luz(G, P.ok & (np.abs(a) < w / 4 + 0.01) & (b > h * 0.12) & (b < hp - h * 0.12), "auroraG", surco=0)
        partes.append(G)
    return [sin_caras(q, "abajo") for q in partes]


def racimo(lista, luces=True):
    """lista = [(sem, w, h, puntas, (x, z), (giroX, giroZ), ¿encendido?)]"""
    partes = []
    for sem, w, h, pu, (px, pz), (gx, gz), enc in lista:
        for q in prisma(sem, w, h, pu, enc):
            partes.append(en_(q, (px, -0.4 if (gx or gz) else 0, pz), (gx, 0, gz)))
    return pieza(*partes)


def cristal_a():
    return racimo([(1061, 2.5, 11.5, 2, (0.2, 0), (0, 0), True), (1062, 2.0, 8.5, 1, (-1.6, -0.4), (-5, 13), False), (1063, 1.75, 7.0, 1, (1.9, 0.6), (6, -15), False),
                   (1064, 1.5, 5.0, 1, (0.2, -1.9), (-20, 4), False), (1065, 1.5, 4.5, 1, (-0.6, 1.9), (20, 6), False)])


def cristal_b():
    return racimo([(1071, 1.75, 6.5, 1, (0.1, 0), (0, 0), True), (1072, 1.25, 4.5, 1, (-1.1, 0.3), (-6, 14), False), (1073, 1.25, 3.75, 1, (1.2, -0.9), (-12, -16), False),
                   (1074, 1.0, 3.0, 0, (0, 1.5), (24, 0), False)])


def cristal_c():
    return racimo([(1081, 1.0, 3.0, 0, (0.1, 0), (0, 0), ("frente", "atras")), (1082, 0.75, 2.3, 0, (-0.6, 0.4), (14, 14), False), (1083, 0.75, 1.9, 0, (0.65, -0.4), (-16, -15), False)])


def carambanos(tipo):
    """Fila de carámbanos que cuelga. Origen: el centro de su orilla de arriba, espalda en z = 0; bajan hacia −Y. A: 11 × 8 × 2; B: 6 × 5 × 1.6."""
    w, h, d = (11, 8, 2) if tipo == "A" else (6, 5, 1.5)
    L = Zs(w, 0.25, d * 2, 1090 if tipo == "A" else 1095, k=1, bajo=h, m=0.25)
    L.B(-w / 2, -1.0, -d, w / 2, 0, 0, "hieloG", 0.6)
    lista = ((-4.5, 4.5, 1.5), (-2.25, 7.0, 2.0), (0.5, 3.5, 1.5), (2.75, 5.75, 1.5), (4.75, 2.5, 1.0)) if tipo == "A" else ((-2.0, 2.75, 1.25), (0.0, 4.0, 1.5), (2.0, 0, 1.0))
    for cx, l, wi in lista:
        n = 2
        x0 = round((cx - wi / 2) * 4) / 4
        if not l:
            L.B(x0, -3.0, -wi, x0 + wi, -1, 0, "hieloG", 0.6)
            continue
        L.B(x0, -1 - l * 0.55, -wi, x0 + wi, -1, 0, "hieloG", 0.3)
        w2 = max(0.5, round(wi * 0.5 * 4) / 4)
        xm = round((x0 + (wi - w2) / 2) * 4) / 4
        L.B(xm, -1 - l, -w2, xm + w2, -1 - l * 0.55, 0, "hieloG", 1.0)
    for i, lado in enumerate(("frente", "der", "izq")):
        P = L.piel(lado)
        a, b = ab(P)
        M = P.mats("hieloG")
        P.tono(M, (np.round(np.interp(b, [-h, 0], [1.6, -0.6]) * 2) / 2).astype(np.float32))
        P.tono(M & (np.floor(a * 4) % 5 == 0), 1.0)
    P = L.piel("arriba")
    P.mat(P.ok, "nieveG", 0.0)
    M = np.zeros(L.m.shape, bool)
    M[:, :, L.cz - 1:] = True
    L.esconder("atras", M)
    return pieza(P4(L))


# ═════════════ la lista ═════════════
TOPES = dict(ColosoHielo=1700, ColosoVidrio=260, ColosoCabeza=420, ColosoTorso=700, ColosoBrazoD=380, ColosoBrazoI=380, ColosoPiernas=420, LosaHieloA=220, LosaHieloB=160, LosaHieloC=130,
             RiscoNieveA=260, RiscoNieveB=260, RiscoNieveC=260, CascadaHelada=620, CuevaHielo=760, RepisaHielo=110, EstatuaHieloA=320, EstatuaHieloB=320, GrietaHelada=780,
             CristalA=130, CristalB=80, CristalC=44, CarambanosA=90, CarambanosB=50)
MEDIDAS = dict(ColosoHielo=(84, 70, 28), ColosoVidrio=(56, 60, 2.5), ColosoCabeza=(15, 14, 12), ColosoTorso=(32, 27, 13), ColosoBrazoD=(11, 34, 11), ColosoBrazoI=(11, 34, 11), ColosoPiernas=(28, 20, 13),
               LosaHieloA=(26, 46, 13), LosaHieloB=(18, 27, 11), LosaHieloC=(17, 12, 11), RiscoNieveA=(44, 46, 16), RiscoNieveB=(44, 46, 16), RiscoNieveC=(44, 46, 16), CascadaHelada=(28, 42, 14),
               CuevaHielo=(34, 23, 26), RepisaHielo=(10, 6, 7), EstatuaHieloA=(9, 14, 8), EstatuaHieloB=(9, 14, 8), GrietaHelada=(26, 29, 13), CristalA=(9, 12, 8), CristalB=(5.5, 7, 5),
               CristalC=(3.4, 3.6, 3), CarambanosA=(11, 8, 2), CarambanosB=(6, 5, 1.5))                         # studs DEL JUEGO
PIEZAS = {"ColosoHielo": coloso_hielo, "ColosoVidrio": coloso_vidrio, "ColosoCabeza": coloso_cabeza, "ColosoTorso": coloso_torso, "ColosoBrazoD": lambda: coloso_brazo(1), "ColosoBrazoI": lambda: coloso_brazo(-1),
          "ColosoPiernas": coloso_piernas, "LosaHieloA": losa_a, "LosaHieloB": losa_b, "LosaHieloC": losa_c, "RiscoNieveA": lambda: risco("A"), "RiscoNieveB": lambda: risco("B"), "RiscoNieveC": lambda: risco("C"),
          "CascadaHelada": cascada, "CuevaHielo": cueva, "RepisaHielo": repisa, "EstatuaHieloA": lambda: estatua("A"), "EstatuaHieloB": lambda: estatua("B"), "GrietaHelada": grieta_helada,
          "CristalA": cristal_a, "CristalB": cristal_b, "CristalC": cristal_c, "CarambanosA": lambda: carambanos("A"), "CarambanosB": lambda: carambanos("B")}
GI.SIN_SUELO = ("RepisaHielo", "CarambanosA", "CarambanosB")           # éstas sí se ven por debajo de y = 0
GI.TOPES, GI.MEDIDAS = TOPES, MEDIDAS                                   # los usa revisar_g

# ───────────── bloques de choque: {pieza: [(x, y, z, ancho, alto, fondo, giroX, giroY, giroZ)]} en studs del juego, frente −Z, desde el origen de la pieza ─────────────
CHOQUES = {
    "ColosoHielo": [(0, 21, -14, 76, 42, 28, 0, 0, 0), (-5, 49.5, -14, 62, 15, 28, 0, 0, 0), (-15.5, 60.5, -14, 37, 7, 28, 0, 0, 0), (-25.5, 67, -14, 11, 6, 28, 0, 0, 0),      # el témpano, macizo por enfrente (el vidrio queda dentro)
                    (40, 16.5, -9.5, 4, 33, 19, 0, 0, 0), (-40, 14, -9.5, 4, 28, 19, 0, 0, 0)],                                                                    # contrafuertes
    "LosaHieloA": [(0, 16.5, 0, 26, 33, 13, 0, 0, 0), (-6.5, 39.5, 0, 13, 13, 12, 0, 0, 0)],
    "LosaHieloB": [(0, 8, 0, 18, 16, 11, 0, 0, 0), (-4.5, 21.5, 0, 9, 11, 10, 0, 0, 0)],
    "LosaHieloC": [(0, 3, 0, 17, 6, 11, 0, 0, 0), (-4.25, 9, 0, 8.5, 6, 10, 0, 0, 0)],
    "CascadaHelada": [(0, 13, -11, 28, 26, 4, 0, 0, 0),             # la cortina
                      (11, 4.5, -5, 6, 9, 8, 0, 0, 0),              # la pared que cierra el pasillo por +X
                      (0, 22.5, -4.5, 28, 27, 9, 0, 0, 0),          # el techo del pasillo y todo el hielo de arriba
                      (-3, 4.5, -0.5, 22, 9, 1, 0, 0, 0)],          # la pared del fondo
    "CuevaHielo": [(-12.25, 6, 0, 9.5, 12, 26, 0, 0, 0), (12.25, 6, 0, 9.5, 12, 26, 0, 0, 0),      # paredes
                   (0, 6, 10.5, 15, 12, 5, 0, 0, 0),                                                # fondo
                   (-6.5, 5, -11, 2, 10, 4, 0, 0, 0), (6.5, 5, -11, 2, 10, 4, 0, 0, 0),             # jambas de la boca
                   (0, 11.5, -11, 15, 3, 4, 0, 0, 0),                                               # dintel
                   (0, 15, 0, 24, 8, 22, 0, 0, 0), (-2, 20.5, 1, 13, 5, 12, 0, 0, 0)],              # techo y copete
    "RepisaHielo": [(0, -0.6, -3.5, 10, 1.2, 7, 0, 0, 0)],
    "EstatuaHieloA": [(0, 7, 0, 9, 14, 8, 0, 0, 0)],
    "EstatuaHieloB": [(0, 7, 0, 9, 14, 8, 0, 0, 0)],
    "GrietaHelada": [(-8, 11, 0, 10, 22, 13, 0, 0, 0), (8, 10, 0, 10, 20, 13, 0, 0, 0), (0, 17, 0, 6, 8, 9, 0, 0, 0)],      # las dos mitades y el hielo de encima de la rendija (la rendija queda libre)
    "CristalA": [(0, 5, 0, 5, 10, 5, 0, 0, 0)],
    "CristalB": [(0, 3, 0, 3, 6, 3, 0, 0, 0)],
}


def escribir_choques(ruta="sal/Glaciar_choques.json", ficha="sal/Glaciar.json"):
    """Escribe la tabla y comprueba cada caja contra la ficha (.json: centro y tamaño en unidades del modelo, ×2 = studs del juego, ya en el sentido del juego)."""
    open(ruta, "w", encoding="utf8").write(json.dumps({n: [[round(float(v), 3) for v in c] for c in cs] for n, cs in CHOQUES.items()}, ensure_ascii=False, indent=1))
    F = json.loads(open(ficha, encoding="utf8").read())
    mal = 0
    for n, cs in CHOQUES.items():
        lo, hi = np.full(3, 9e9), np.full(3, -9e9)
        for z in F["piezas"]:
            if z["nombre"].split("_luz")[0] == n:
                c, t = np.array(z["centro"]) * 2, np.array(z["tam"]) * 2
                lo, hi = np.minimum(lo, c - t / 2), np.maximum(hi, c + t / 2)
        a = np.min([np.array(c[:3]) - np.array(c[3:6]) / 2 for c in cs], 0)
        b = np.max([np.array(c[:3]) + np.array(c[3:6]) / 2 for c in cs], 0)
        fuera = float(max((lo - a).max(), (b - hi).max()))
        ok = fuera <= 0.6
        mal += not ok
        print(f"  {n:14s} {len(cs)} cajas; pieza x[{lo[0]:.1f},{hi[0]:.1f}] y[{lo[1]:.1f},{hi[1]:.1f}] z[{lo[2]:.1f},{hi[2]:.1f}]; cajas x[{a[0]:.1f},{b[0]:.1f}] y[{a[1]:.1f},{b[1]:.1f}] z[{a[2]:.1f},{b[2]:.1f}] {'bien' if ok else f'¡¡se sale {fuera:.2f}!!'}")
    print("choques:", ruta, "TODO BIEN" if not mal else f"{mal} MAL")


if __name__ == "__main__":
    import time
    t0 = time.time()
    args = [a for a in sys.argv[1:]]
    if args and args[0] == "choques":
        escribir_choques()
        sys.exit(0)
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Glaciar_tmp"
    ficha = hacer_g("Glaciar", PIEZAS, carpeta, solo)
    revisar_g(ficha)
    print(f"{time.time() - t0:.0f} s")
