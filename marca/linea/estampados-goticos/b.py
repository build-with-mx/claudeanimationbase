"""Estampados góticos · grupo B: piezas medianas para el pecho (20-28 cm).

Uso:  python3 marca/linea/estampados-goticos/b.py          (todas)
      python3 marca/linea/estampados-goticos/b.py 6 8      (solo esas)

Arte original, construido con geometría. Sombreado de grabado solo con pocas líneas (piezas de
pecho: una capa, del lado de la sombra). Anillo oscuro de 1.2 mm.
"""
import math

from comun import D, np, salida, piezas_pedidas, ANILLO
import partes as P

R = ANILLO['b']
HUECO = 1.6          # separación entre partes (< 2 × anillo: sale como línea oscura)


def cruz_tallada(L, c, arriba, abajo, brazo, g, punta=None, sombrear=True, paso=1.7):
    """Cruz latina tallada en punta de diamante: cada brazo tiene una arista al centro y termina
    en punta; las caras que miran abajo o a la derecha van achuradas a lo largo del brazo."""
    c = np.asarray(c, float)
    h = g / 2
    pt = punta if punta is not None else g * 0.75
    out = np.array([(0, -arriba), (h, -arriba + pt), (h, -h), (brazo - pt, -h), (brazo, 0), (brazo - pt, h),
                    (h, h), (h, abajo - pt), (0, abajo), (-h, abajo - pt), (-h, h), (-brazo + pt, h),
                    (-brazo, 0), (-brazo + pt, -h), (-h, -h), (-h, -arriba + pt)]) + c
    P.encima(L, out, HUECO)
    caras = [  # (polígono, ángulo de las líneas)
        (np.array([(0, 0), (h, -h), (h, -arriba + pt), (0, -arriba)]) + c, 90),
        (np.array([(0, 0), (h, h), (h, abajo - pt), (0, abajo)]) + c, 90),
        (np.array([(0, 0), (h, h), (brazo - pt, h), (brazo, 0)]) + c, 0),
        (np.array([(0, 0), (-h, h), (-brazo + pt, h), (-brazo, 0)]) + c, 0),
    ]
    if sombrear:
        for f, a in caras:
            D.achurado(L, f, a, 0.75, paso_mm=paso, contorno_mm=R, desde=0.3, hasta=0.7, margen=0.9)
    # aristas: ejes y diagonales de las esquinas de dentro al centro
    for q in ([(0, -arriba + 1.2), (0, abajo - 1.2)], [(-brazo + 1.2, 0), (brazo - 1.2, 0)],
              [(-h, -h), (h, h)], [(-h, h), (h, -h)]):
        L.linea(np.asarray(q, float) + c, 0.75, v=0)
    return out


# ---------------------------------------------------------------- 05 cruz alada

def cruz_alada():
    """Cruz tallada en punta de diamante con dos alas abiertas detrás del travesaño."""
    W, H = 260, 260
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    C = np.array([0.0, -12.0])
    der = P.ala((12, 4), escala=0.52, giro=-14, n_plumas=13)
    izq = P.espejo_ala(der)
    for a in (izq, der):
        P.dibujar_ala(L, a, R, HUECO, sombrear=True, paso=1.7)
    cruz_tallada(L, C, 80, 132, 50, 22)
    return L


# ---------------------------------------------------------------- 06 cruz con corona de espinas

def cruz_espinas():
    """Cruz tallada con una corona de espinas trenzada colgada del palo, bajo el travesaño: la mitad de atrás de
    la corona pasa detrás de la cruz y la de delante, encima."""
    W, H = 200, 280
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    g = 26.0
    C = np.array([0.0, -38.0])
    rng = np.random.default_rng(11)
    cc, giro = C + (0, 54), -8          # colgada del palo, bajo el travesaño
    co = P.corona(cc, 46.0, 17.0, 6, 4.0, 6.4, giro=giro)
    Cc, Cg = P.capa_corona(L, co, 1.4, espina=8.5, rng=rng)
    P.componer(L, Cc, Cg, P.medio_plano(cc, giro, abajo=False))
    cruz_tallada(L, C, 86, 166, 72, g)
    P.componer(L, Cc, Cg, P.medio_plano(cc, giro, abajo=True))
    return L


# ---------------------------------------------------------------- 07 corazón en llamas con daga

def corazon_daga():
    """Corazón en llamas atravesado en diagonal por una daga (la hoja entra arriba a la izquierda
    y la punta sale abajo a la derecha)."""
    W, H = 220, 260
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    HC = np.array([0.0, 28.0])
    AN = 128.0
    cont = P.contorno_corazon(HC, AN, punta=1.15)
    top = cont[:, 1].min()
    ang = 180 - 36                      # la daga apunta abajo a la derecha
    eje = np.array([math.sin(math.radians(ang)), -math.cos(math.radians(ang))])
    guarda = HC - eje * 78
    pd = P.transformar_partes(P.daga(largo_hoja=150, ancho_hoja=17, ancho_guarda=52, largo_puno=36,
                                     r_pomo=8, grueso_guarda=7), ang, guarda)
    # hoja detrás del corazón (sale la punta abajo a la izquierda)
    P.encima(L, pd['hoja'], HUECO)
    for f in P.llamas(np.array([0.0, top + 14]), AN * 0.62, 52):
        P.encima(L, f, HUECO)
    P.encima(L, cont, HUECO)
    x0, y0 = cont.min(0) - 3
    x1, y1 = cont.max(0) + 3
    z = P.relieve(cont, (x0, y0, x1, y1))
    campo = lambda X, Y: (X - HC[0]) * 0.45 + (Y - HC[1]) * 0.9 - 22 * z(X, Y)

    def tono(X, Y):
        u = ((X - HC[0]) * 0.55 + (Y - HC[1]) * 0.835) / (AN * 0.5)
        return np.clip(0.42 + 0.6 * u + 0.25 * (1 - z(X, Y)), 0, 1)
    D.achurado(L, cont, ('campo', campo), tono, paso_mm=1.8, contorno_mm=R, desde=0.25, hasta=0.75)
    n = len(cont)
    lob = cont[int(n * 0.745):int(n * 0.875)]
    nr = D.normales(lob)
    for d, a0, a1, w in ((6.0, 0.12, 0.88, 3.2),):
        tr = lob + nr * d * np.sign(np.dot(nr.mean(0), HC - lob.mean(0)))
        tr = tr[int(len(tr) * a0):int(len(tr) * a1)]
        L.quitar(P.banda_curva(D.suave(tr[::6], 10), lambda s: w * np.sin(np.pi * s) ** 0.8))
    # empuñadura delante (arriba a la derecha) y la punta que sale por abajo a la izquierda
    sale = P.restar(pd['hoja'], cont)
    for f in sale:
        if abs(P.a_poly(f).area) > 4:
            P.encima(L, f, HUECO)
    sin_hoja = dict(pd)
    sin_hoja['hoja'] = np.zeros((0, 2))
    encima_guarda = [pd['barra']] + list(pd['remates'])
    P.encima(L, encima_guarda, HUECO)
    P.encima(L, pd['escudete'], HUECO)
    P.encima(L, pd['puno'], HUECO)
    pie, boca = pd['eje_puno']
    D.achurado(L, pd['puno'], ('eje', pie, boca, 0.28), 0.8, paso_mm=1.8, contorno_mm=R, desde=0.2, hasta=0.6,
               margen=0.6)
    P.encima(L, pd['virolas'], HUECO * 0.8)
    P.encima(L, [pd['boton']], HUECO * 0.8)
    P.encima(L, [pd['pomo']], HUECO)
    cp, rp = pd['centro_pomo'], pd['r_pomo']
    L.quitar(D.elipse(cp, rp * 0.58, rp * 0.58))
    L.poner(D.elipse(cp, rp * 0.58 - 0.8, rp * 0.58 - 0.8))
    return L


# ---------------------------------------------------------------- 08 cruz con cadenas

def cruz_cadenas():
    """Cruz tallada con una cadena que la cruza en aspa sobre el travesaño y cuelga a los lados."""
    W, H = 220, 270
    L = D.Lienzo(W, H, px_mm=10, sobre=3)
    C = np.array([0.0, -30.0])
    # cadena de atrás: un tramo que pasa por detrás
    # la cadena pasa por detrás del travesaño en las puntas y cuelga por delante en guirnalda
    xa = 52.0
    detras = [D.suave([(-xa - 4, C[1] + 16), (-xa - 9, C[1]), (-xa - 4, C[1] - 15)], 10),
              D.suave([(xa + 4, C[1] - 15), (xa + 9, C[1]), (xa + 4, C[1] + 16)], 10)]
    for d in detras:
        fr, ca = P.cadena_eslabones(d, 15, 9.5, 2.4)
        P.dibujar_cadena(L, fr, ca, 1.2)
    cruz_tallada(L, C, 92, 150, 64, 24)
    t = np.linspace(-1, 1, 200)
    guir = np.stack([t * (xa + 4), C[1] + 16 + 62 * (1 - t ** 2) ** 1.1], 1)
    colg = [np.array([(-xa - 4, C[1] + 16), (-xa - 2, C[1] + 70), (-xa, C[1] + 110)]),
            np.array([(xa + 4, C[1] + 16), (xa + 2, C[1] + 58), (xa, C[1] + 84)])]
    for camino in [guir] + colg:
        fr, ca = P.cadena_eslabones(D.suave(camino, 8) if len(camino) < 10 else camino, 15, 9.5, 2.4)
        P.dibujar_cadena(L, fr, ca, 1.4)
    return L


PIEZAS = {
    5: (cruz_alada, 'cruz-alada', 'Cruz alada'),
    6: (cruz_espinas, 'cruz-espinas', 'Cruz con corona de espinas'),
    7: (corazon_daga, 'corazon-daga', 'Corazón en llamas con daga'),
    8: (cruz_cadenas, 'cruz-cadenas', 'Cruz con cadenas'),
}

if __name__ == '__main__':
    for n in piezas_pedidas(PIEZAS):
        f, nombre, titulo = PIEZAS[n]
        salida(f(), n, nombre, titulo, R)
