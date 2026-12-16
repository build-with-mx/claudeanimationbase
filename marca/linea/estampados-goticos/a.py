"""Estampados góticos · grupo A: piezas grandes para la espalda (hasta 30 × 38 cm).

Uso:  python3 marca/linea/estampados-goticos/a.py          (todas)
      python3 marca/linea/estampados-goticos/a.py 2        (solo esa)

Arte original, construido con geometría (sin calcar obras ajenas). Iconografía católica y
gótica de dominio público: Sagrado Corazón, espadas, ojo en resplandor, alas, arco ojival.
Sombreado de grabado con `D.achurado` (luz arriba a la izquierda).
"""
import math

from comun import D, np, salida, piezas_pedidas, espejar, ANILLO
import partes as P

R = ANILLO['a']
HUECO = 1.3          # separación entre partes (sale como línea oscura: < 2 × anillo)


# ---------------------------------------------------------------- 01 ojo alado

def rayos(L, centro, rx, ry, r0, n, giro0=-90.0, saltar=None, ancho=(4.2, 3.0), corto=0.78):
    """Resplandor: n rayos rectos y afilados desde r0 hasta un óvalo rx × ry, uno largo y uno corto.
    saltar(a) -> True para no dibujar el rayo de ángulo a (grados, 0 = derecha, 90 = abajo)."""
    for i in range(n):
        a = giro0 + i * 360.0 / n
        an = ((a + 180) % 360) - 180
        if saltar is not None and saltar(an):
            continue
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        rmax = 1 / math.sqrt((d[0] / rx) ** 2 + (d[1] / ry) ** 2)
        r1 = r0 + (rmax - r0) * (1.0 if i % 2 == 0 else corto)
        if r1 - r0 < 12:
            continue
        L.poner(D.espina(centro + d * r0, d, r1 - r0, ancho[i % 2]))


def ojo_alado():
    """Ojo que todo lo ve en una almendra gótica (vesica) con marco tallado y resplandor por
    dentro, dos alas extendidas detrás, rayos alrededor y una cruz pequeña en la punta."""
    W, H = 300, 300
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    C = np.array([0.0, 14.0])                 # centro del ojo y de la almendra
    VA, VH = 92.0, 138.0                      # almendra: ancho y alto
    # rayos detrás de todo
    rayos(L, C + (0, -4), 124, 128, 62, 44, ancho=(4.4, 3.2),
          saltar=lambda a: a <= -124 or -56 <= a <= 14 or a >= 166)
    # alas
    der = P.ala((30, 20), escala=0.66, giro=-16)
    izq = P.espejo_ala(der)
    P.dibujar_ala(L, izq, R, HUECO)
    P.dibujar_ala(L, der, R, HUECO)
    # cruz en la punta de la almendra (detrás del marco)
    cruz = P.cruz_latina(np.array([0.0, C[1] - VH / 2 - 16]), 40)
    P.encima(L, cruz, HUECO)
    # marco: almendra exterior, ranura tallada, campo interior
    ext = P.vesica(C, VA, VH)
    P.encima(L, ext, HUECO)
    medio = P.vesica(C, VA - 11, VH - 15)
    L.quitar(medio)
    L.poner(P.vesica(C, VA - 12.4, VH - 16.6))
    dentro = P.vesica(C, VA - 20, VH - 26)
    L.quitar(dentro)
    L.poner(P.vesica(C, VA - 21.4, VH - 27.6))
    # resplandor dentro: rayos cortados en el vino, del ojo hacia el marco
    campo = P.vesica(C, VA - 26, VH - 33)
    for i in range(36):
        a = i * 10.0 + 5
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        largo = 60 if i % 2 == 0 else 44
        rayo = P.recortar(D.espina(C + d * 22, d, largo, 1.25 if i % 2 == 0 else 0.95), campo)
        L.quitar(P.restar(rayo, P.engrosar(P.ojo(C, 58, 30)[0], 4.0)))
    # ojo
    ab, arriba, abajo = P.ojo(C, 58, 30)
    L.quitar(ab, margen=2.6)                                    # párpado: borde oscuro grueso
    L.poner(P.engrosar(ab, 0.0)[0])
    L.quitar(ab)                                                # el blanco del ojo: tela
    # iris (vino) con pupila (vino) separada por una línea, y fibras del iris
    ci = C + (0, -1.5)
    ri = 11.5
    L.poner(D.elipse(ci, ri, ri))
    L.quitar(ab, margen=0) if False else None
    for i in range(20):
        a = i * 18.0
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        L.quitar(D.espina(ci + d * 5.8, d, 4.6, 0.75))
    L.quitar(D.elipse(ci, 5.3, 5.3))
    L.poner(D.elipse(ci, 4.6, 4.6))
    # brillo arriba a la izquierda
    L.quitar(D.elipse(ci + (-4.2, -4.6), 2.2, 1.8, giro=-30))
    # recorta el iris al ojo (el párpado tapa arriba y abajo)
    fuera = [np.vstack([ab, ab[:1]])]
    m = P.engrosar(ab, 0.0)[0]
    # pliegue del párpado de arriba
    pl = arriba[12:-12] + (0, -6.0)
    pl = pl * (1, 1)
    L.quitar(P.banda_curva(pl, lambda s: 1.2 * np.sin(np.pi * s) ** 0.6))
    return L


# ---------------------------------------------------------------- 02 corazón y espadas

def corazon_espadas():
    """Sagrado Corazón con llamas, cruz y corona de espinas trenzada, delante de dos espadas
    largas cruzadas en aspa (puntas arriba) y un resplandor de rayos."""
    W, H = 300, 380
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    rng = np.random.default_rng(7)
    HC = np.array([0.0, 30.0])              # centro del corazón
    ANCHO = 150.0
    cont = P.contorno_corazon(HC, ANCHO)
    top = cont[:, 1].min()
    # rayos (lo de más atrás): alrededor del centro, salteando donde van las espadas
    RC = HC + (0, -26)
    for i in range(40):
        a = -90 + i * 9.0
        if any(abs(((a - s + 180) % 360) - 180) < 5 for s in (-90 - 35, -90 + 35)) or 22 < a < 158:
            continue
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        largo = 1.0 if i % 2 == 0 else 0.78
        # contorno de los rayos: óvalo en punta
        rx, ry = 138, 172
        rmax = 1 / math.sqrt((d[0] / rx) ** 2 + (d[1] / ry) ** 2)
        r0 = 108
        r1 = r0 + (rmax - r0) * largo
        if r1 - r0 < 15:
            continue
        L.poner(D.espina(RC + d * r0, d, r1 - r0, 4.2 if i % 2 == 0 else 3.0))
    # espadas cruzadas
    for ang in (35, -35):
        eje = np.array([math.sin(math.radians(ang)), -math.cos(math.radians(ang))])
        guarda = HC + np.array([0, 4]) - eje * 78
        p = P.transformar_partes(P.espada(largo_hoja=250, ancho_hoja=21, ancho_guarda=72), ang, guarda)
        P.dibujar_arma(L, p, R, hueco=HUECO)
    # llamas y cruz (detrás del corazón)
    for f in P.llamas(np.array([0.0, top + 16]), ANCHO * 0.62, 62):
        P.encima(L, f, HUECO)
    cruz = P.cruz_latina(np.array([0.0, top - 70]), 50)
    P.encima(L, cruz, HUECO)
    # corona: lo de atrás (asoma a los lados del corazón)
    cc, giro = HC + (0, -8), -5
    co = P.corona(cc, ANCHO * 0.55, 30, 7, 4.6, 7.0, giro=giro)
    C, Cg = P.capa_corona(L, co, HUECO, espina=8.5, rng=rng)
    P.componer(L, C, Cg, P.medio_plano(cc, giro, abajo=False))
    # corazón
    P.encima(L, cont, HUECO)
    x0, y0 = cont.min(0) - 3
    x1, y1 = cont.max(0) + 3
    z = P.relieve(cont, (x0, y0, x1, y1))
    campo = lambda X, Y: (X - HC[0]) * 0.45 + (Y - HC[1]) * 0.9 - 26 * z(X, Y)

    def tono(X, Y):
        u = ((X - HC[0]) * 0.55 + (Y - HC[1]) * 0.835) / (ANCHO * 0.5)
        return np.clip(0.42 + 0.55 * u + 0.25 * (1 - z(X, Y)), 0, 1)
    D.achurado(L, cont, ('campo', campo), tono, paso_mm=1.6, contorno_mm=R, cruzado=None)
    # brillos: comas recortadas arriba a la izquierda
    # brillos: dos astillas que siguen la curva del lóbulo izquierdo (arriba a la izquierda)
    n = len(cont)
    lobulo = cont[int(n * 0.745):int(n * 0.875)]
    nr = D.normales(lobulo)
    for d, a0, a1, w in ((6.5, 0.12, 0.88, 3.2), (11.5, 0.45, 0.72, 2.4)):
        tr = (lobulo - nr * d * np.sign(np.dot(nr.mean(0), HC - lobulo.mean(0))) * -1)
        tr = tr[int(len(tr) * a0):int(len(tr) * a1)]
        L.quitar(P.banda_curva(D.suave(tr[::6], 10), lambda s: w * np.sin(np.pi * s) ** 0.8))
    # corona: el frente
    P.componer(L, C, Cg, P.medio_plano(cc, giro, abajo=True))
    return L


# ---------------------------------------------------------------- 03 cáliz y dagas

def perfil_a_forma(der):
    """Contorno cerrado de un objeto torneado a partir de su perfil derecho (x >= 0) de arriba abajo."""
    der = np.asarray(der, float)
    return np.vstack([der, D.espejo(der)[::-1][::-1][::-1]])


def torneado(der):
    der = np.asarray(der, float)
    izq = der.copy()
    izq[:, 0] *= -1
    return np.vstack([der, izq[::-1]])


def caliz_dagas():
    """Cáliz gótico (copa en tulipán, nudo con gemas, pie ancho) con la hostia arriba en un
    resplandor, delante de dos dagas cruzadas en aspa (puntas abajo). Sombreado de torneado:
    anillos que rodean cada parte, más oscuros a la derecha."""
    W, H = 260, 380
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    k = 1.32                     # escala del cáliz (medidas de abajo en mm antes de escalar)
    Y = -6.0                     # altura de la boca de la copa
    HO = np.array([0.0, Y - 62.0])   # centro de la hostia
    # resplandor de la hostia
    for i in range(32):
        a = -90 + i * 360 / 32
        if -14 < a < 194:
            continue
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        largo = (70 if i % 2 == 0 else 50) * (1 - 0.25 * max(0, math.sin(math.radians(a))))
        L.poner(D.espina(HO + d * 34, d, largo, 3.6 if i % 2 == 0 else 2.6))
    # dagas cruzadas detrás (puntas abajo, puños arriba a los lados de la hostia)
    for ang in (180 - 32, 180 + 32):
        eje = np.array([math.sin(math.radians(ang)), -math.cos(math.radians(ang))])
        guarda = np.array([0.0, Y + 76 * k]) - eje * 124
        pd = P.transformar_partes(P.daga(largo_hoja=190, ancho_hoja=18, ancho_guarda=58, largo_puno=40,
                                         r_pomo=8.5, grueso_guarda=7), ang, guarda)
        P.dibujar_arma(L, pd, R, hueco=HUECO)
    # hostia: disco con borde tallado y cruz cortada
    P.encima(L, D.elipse(HO, 26, 26), HUECO)
    L.quitar(D.elipse(HO, 22.5, 22.5))
    L.poner(D.elipse(HO, 21.8, 21.8))
    cr = D.mover(P.union(P.rect(-2.2, -14, 2.2, 14), P.rect(-9.5, -6.7, 9.5, -2.3))[0], HO[0], HO[1])
    L.quitar(P.engrosar(cr, 1.6)[0])
    L.poner(cr)
    # partes del cáliz (perfil derecho, de arriba abajo; y desde la boca)
    def esc(pts):
        return [(x * k, Y + y * k) for x, y in pts]
    copa = D.suave(esc([(34, 0), (33, 14), (28, 30), (19, 44), (11, 52)]), 16)
    copa = np.vstack([copa, esc([(11, 56)])])
    collar = D.suave(esc([(10, 53), (15, 54.5), (16.5, 57), (15, 59.5), (10, 61)]), 8)
    nudo = D.suave(esc([(5, 70), (12, 72), (16, 78), (12, 84), (5, 86)]), 12)
    pie = D.suave(esc([(5, 96), (8, 104), (16, 114), (30, 122), (40, 126)]), 14)
    pie = np.vstack([pie, esc([(40, 131)])])
    fuste = P.rect(-5 * k, Y + 54 * k, 5 * k, Y + 100 * k)
    # de atrás hacia delante: fuste, pie, nudo, collar, copa
    eje = lambda y0, y1: (np.array([0.0, Y + y1 * k]), np.array([0.0, Y + y0 * k]))
    def tono_t(X, Y_, ancho):
        return np.clip(0.28 + 0.75 * X / ancho, 0, 1)
    P.encima(L, fuste, HUECO)
    D.achurado(L, fuste, 90, lambda X, Y_: tono_t(X, Y_, 6 * k), paso_mm=1.6,
               contorno_mm=R, desde=0.45, hasta=0.9)
    fpie = torneado(pie)
    P.encima(L, fpie, HUECO)
    D.achurado(L, fpie, ('eje',) + eje(96, 131) + (0.22,), lambda X, Y_: tono_t(X, Y_, 40 * k), paso_mm=1.6,
               contorno_mm=R, desde=0.3, hasta=0.85)
    L.quitar(P.banda_curva(np.array(esc([(-40, 126.5), (40, 126.5)])), 0.7))
    fnudo = torneado(nudo)
    P.encima(L, fnudo, HUECO)
    D.achurado(L, fnudo, ('eje',) + eje(70, 86) + (0.25,), lambda X, Y_: tono_t(X, Y_, 16 * k), paso_mm=1.5,
               contorno_mm=R, desde=0.3, hasta=0.85)
    for gx in (-8.5, 0.0, 8.5):       # gemas del nudo: rombos de tela
        L.quitar(P.rombo((gx * k, Y + 78 * k), 2.6, 3.4), margen=0)
    fcopa = torneado(copa)
    P.encima(L, fcopa, HUECO)
    D.achurado(L, fcopa, ('eje',) + eje(0, 56)[::-1] + (-0.2,), lambda X, Y_: tono_t(X, Y_, 34 * k),
               paso_mm=1.6, contorno_mm=R, desde=0.3, hasta=0.85)
    fcollar = torneado(np.array(collar))
    P.encima(L, fcollar, HUECO)
    # boca: elipse con el interior oscuro (líneas apretadas)
    boca = D.elipse((0, Y), 34 * k, 7.5, n=160)
    P.encima(L, boca, HUECO)
    interior = D.elipse((0, Y + 0.8), 34 * k - 3.5, 5.0, n=160)
    L.quitar(interior)
    L.poner(D.elipse((0, Y + 1.4), 34 * k - 4.4, 3.9, n=160))
    D.achurado(L, interior, 0, 0.95, paso_mm=1.5, contorno_mm=R, desde=0.2, hasta=0.5, margen=0.5)
    # cruz grabada al frente de la copa
    cc = np.array([0.0, Y + 22 * k])
    cr = D.mover(P.union(P.rect(-1.8, -13, 1.8, 15), P.rect(-8, -6.7, 8, -3.1))[0], cc[0], cc[1])
    L.quitar(P.engrosar(cr, 1.6)[0])
    L.poner(cr)
    return L


# ---------------------------------------------------------------- 04 ventana gótica

def ventana():
    """Arco ojival de catedral con columnas, capiteles y escalón; dentro, una cruz con remates
    trilobulados delante de un fondo grabado (oscuro arriba, como un nicho) del que salen rayos de
    luz (cortes que dejan ver la tela). Remate de flor en la clave del arco."""
    W, H = 260, 370
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    AN = 200.0                       # ancho exterior del arco
    Y0 = 0.0                         # arranque del arco (altura de los capiteles)
    YB = 154.0                       # piso
    BANDA = 15.0                     # grueso del arco (arquivolta)
    COL = 17.0                       # ancho de cada columna
    # campo interior
    ai = AN - 2 * BANDA
    campo = P.lanceta(ai, ai * 0.8, YB, Y0)
    L.poner(campo)
    # rayos de luz desde el cruce de la cruz (ventanas de tela, en cuña)
    CC = np.array([0.0, 6.0])       # cruce de la cruz
    for i in range(24):
        a = i * 15.0 + 7.5
        d = np.array([math.cos(math.radians(a)), math.sin(math.radians(a))])
        nr = np.array([-d[1], d[0]])
        r0, r1 = 6.0, 260.0
        w0, w1 = (3.6, 13.0) if i % 2 == 0 else (3.4, 8.0)
        cuña = np.array([CC + d * r0 + nr * w0 / 2, CC + d * r1 + nr * w1 / 2, CC + d * r1 - nr * w1 / 2,
                         CC + d * r0 - nr * w0 / 2])
        L.quitar(P.recortar(cuña, P.engrosar(campo, -3.6)[0]))
    # sombreado del nicho: líneas horizontales, más oscuras arriba (bajo el arco)
    def tono_campo(X, Y):
        d = np.hypot((X - CC[0]) * 1.15, Y - CC[1])
        return np.clip((d - 38.0) / 105.0, 0, 1) * 0.95 + 0.12 * np.clip(-(Y - Y0) / 100, 0, 1)
    D.achurado(L, campo, 0, tono_campo, paso_mm=1.8, contorno_mm=R, desde=0.3, hasta=0.85)
    # cruz delante
    cruz = P.cruz_latina(CC, 170, brazo=56, grueso=21, remate=14)[0]
    cruz = D.mover(cruz, 0, 0)
    # hueco ancho alrededor (sale como tela con borde oscuro), con las esquinas de dentro redondeadas
    cierre = P.a_poly(cruz).buffer(9, join_style=1).buffer(-9, join_style=1)
    L.quitar(P.de_poly(cierre.buffer(3.8, join_style=1)))
    L.poner(cruz)
    L.quitar(P.engrosar(cruz, -4.2)[0])
    L.poner(P.engrosar(cruz, -4.9)[0])
    # arquivolta: banda del arco con dos molduras
    ext = P.lanceta(AN, AN * 0.8, Y0 + 0.01, Y0)
    ext = P.ojiva(AN, AN * 0.8, Y0)
    inn = P.ojiva(ai, ai * 0.8, Y0)
    arco_banda = np.vstack([ext, inn[::-1]])
    P.encima(L, arco_banda, HUECO)
    mid = P.ojiva(AN - BANDA, (AN - BANDA) * 0.8, Y0)
    L.quitar(P.banda_curva(mid, 0.75))
    # columnas con capitel y basa
    for sx in (-1, 1):
        x = sx * (AN / 2 - BANDA / 2)
        fuste = P.rect(x - COL / 2 + 2, Y0 + 12, x + COL / 2 - 2, YB - 12)
        P.encima(L, fuste, HUECO)
        D.achurado(L, fuste, 90, lambda X, Y, x=x: np.clip(0.25 + (X - x) / 9.0, 0, 1), paso_mm=1.6,
                   contorno_mm=R, desde=0.35, hasta=0.85)
        capitel = np.array([(x - COL / 2 - 4, Y0), (x + COL / 2 + 4, Y0), (x + COL / 2 + 4, Y0 + 4),
                            (x + COL / 2 - 1, Y0 + 12.5), (x - COL / 2 + 1, Y0 + 12.5), (x - COL / 2 - 4, Y0 + 4)])
        P.encima(L, capitel, HUECO)
        basa = [P.rect(x - COL / 2 - 1, YB - 12.5, x + COL / 2 + 1, YB - 6), P.rect(x - COL / 2 - 4, YB - 6, x + COL / 2 + 4, YB)]
        P.encima(L, basa, HUECO)
    # escalón
    P.encima(L, [P.rect(-AN / 2 - 8, YB, AN / 2 + 8, YB + 9)], HUECO)
    P.encima(L, [P.rect(-AN / 2 - 16, YB + 9, AN / 2 + 16, YB + 19)], HUECO)
    # remate de la clave: flor de tres pétalos sobre el arco
    top = Y0 - P.alto_ojiva(AN, AN * 0.8)
    fl = P.cruz_latina(np.array([0.0, top - 16]), 42, brazo=16, grueso=5.6, remate=3.3)
    L.quitar(P.recortar(P.engrosar(fl[0], HUECO)[0], P.rect(-50, -400, 50, top - 4)))
    L.poner(fl)
    return L


PIEZAS = {
    1: (ojo_alado, 'ojo-alado', 'Ojo que todo lo ve con alas'),
    4: (ventana, 'ventana-gotica', 'Ventana gótica con cruz'),
    3: (caliz_dagas, 'caliz-dagas', 'Cáliz con dagas cruzadas'),
    2: (corazon_espadas, 'corazon-espadas', 'Sagrado Corazón con espadas cruzadas'),
}

if __name__ == '__main__':
    for n in piezas_pedidas(PIEZAS):
        f, nombre, titulo = PIEZAS[n]
        salida(f(), n, nombre, titulo, R)
