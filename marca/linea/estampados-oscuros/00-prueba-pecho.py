"""00 · Prueba de pecho neo-tribal (una tinta, ~28 × 22 cm).

Pieza simétrica para probar el motor `trazos.py`: una «semilla» central de la que BROTAN las
garras (raíces fundidas con filete, sin costuras), dos alas dominantes, una X de guadañas que se
cruzan por encima/debajo con hueco, y una capa fina de enredaderas con púas.

Ejecutar:  python3 00-prueba-pecho.py           (escribe svg/, png/, vistas/)
           python3 00-prueba-pecho.py --rapido  (solo una vista chica para iterar)
"""
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..', 'herramientas', 'graficos'))
import trazos as T  # noqa: E402

P = T.perfil


def semilla():
    """Cuerpo central: lente vertical recorrida en los dos sentidos (para brotar hacia arriba o
    hacia abajo) y su forma tallada."""
    abajo = T.Trazo(np.array([[0, -62], [0, 64]]), 24, P(0.46, 0, 0, 0.95, 1.05))
    arriba = T.Trazo(np.array([[0, 64], [0, -62]]), 24, P(0.54, 0, 0, 1.05, 0.95))
    return abajo, arriba


def mitad_derecha():
    ab, ar = semilla()
    B = {}
    # --- primario: ala enorme que barre hacia el hombro y remata hacia arriba
    B['A1'] = T.brotar(ar, 0.6, -1, 190, giro=-58, angulo=80, ancho=21, tension=0.85, suelta=0.26,
                       vientre=0.27, q=2.0)
    # --- secundario: garra baja que se enrosca hacia adentro (raíz que agarra)
    B['D1'] = T.brotar(ab, 0.62, 1, 128, giro=-118, angulo=78, ancho=12, tension=0.9, suelta=0.26,
                       vientre=0.3, q=1.9)
    # --- terciarios gruesos: cuernos delgados arriba y abajo
    B['A2'] = T.brotar(ar, 0.8, -1, 92, giro=-22, angulo=36, ancho=5.5, tension=0.8, suelta=0.25,
                       vientre=0.3, q=1.8)
    B['D2'] = T.brotar(ab, 0.82, 1, 70, giro=-30, angulo=30, ancho=4.5, tension=0.8, suelta=0.25,
                       vientre=0.3, q=1.8)
    # raíces diagonales: el camino del ala se conserva, la entrada a la semilla se hace en diagonal
    # para que los «sobacos» entre ala, espina media y garra queden en punta (no en U redonda)
    B['A1'] = T.reenraizar(B['A1'], 0.3, (3, -10), -42)
    B['D1'] = T.reenraizar(B['D1'], 0.3, (3, 15), 40)
    return ab, B, None, None


def lado_convexo(t, u0=0.5, u1=0.9):
    """+1 si la orilla izquierda es la de afuera de la curva (convexa) entre u0 y u1, si no −1."""
    m = (t.u >= u0) & (t.u <= u1)
    th = np.unwrap(np.arctan2(t.t[m, 1], t.t[m, 0]))
    return 1 if th[-1] - th[0] > 0 else -1


def detallar(t, barbas=(), slit=None, eco=None, r=0.45):
    """Púas en la orilla convexa (hacia la punta), raja interior y línea eco en la cóncava."""
    conv = lado_convexo(t, *(barbas[0][0] - 0.1, barbas[0][-1] + 0.05) if barbas else (0.2, 0.7))
    f = t.forma()
    if barbas:
        us, largo, ancho = barbas
        bs = T.espinas(t, us, lado=conv, largo=largo, giro=4, angulo=30, ancho=ancho, q=1.9)
        f = T.filete(f, bs, r=r)
    if slit:
        cs = lado_convexo(t, slit[0], slit[1])
        f = f - T.linea_interior(t, slit[0], slit[1], 0.18 * cs, slit[2]).forma()
    extra = []
    if eco:
        ce = lado_convexo(t, eco[2], eco[3])
        extra.append(T.paralela(t, -ce, eco[0], eco[1], eco[2], eco[3]))
    return f, extra


def eco_extra(t, hueco, ancho, u0, u1):
    """Segunda línea eco, más lejos y más corta, del lado cóncavo."""
    return T.paralela(t, -lado_convexo(t, u0, u1), hueco, ancho, u0, u1)


def construir():
    ab, B, _, _ = mitad_derecha()
    A1, D1 = B['A1'], B['D1']
    a1, e_a1 = detallar(A1, ([0.58, 0.7, 0.81], (20, 10), (4.0, 2.2)), (0.09, 0.62, 1.4),
                        ((2.0, 4.6), 1.5, 0.2, 0.6))
    d1, e_d1 = detallar(D1, ([0.5, 0.64], (12, 8), (2.8, 2.0)), (0.1, 0.6, 1.1),
                        ((1.6, 3.4), 1.2, 0.2, 0.55))
    # punta partida: una segunda punta delgada se despega del lado cóncavo cerca del final
    concavo = -lado_convexo(A1, 0.7, 0.95)
    P2 = T.brotar(A1, 0.74, concavo, 36, giro=-8, angulo=16, ancho=3.4, tension=1.0, q=2.0)
    a1 = T.filete(a1, P2, r=0.5)
    a2, _ = detallar(B['A2'], ([0.6, 0.76], (8, 5), (2.0, 1.4)))
    d2, _ = detallar(B['D2'], ([0.62], 7, 1.8))
    # --- capa fina
    finos = [eco_extra(A1, (9.0, 13.5), 1.1, 0.26, 0.5)]
    abajo_ala = -lado_convexo(A1, 0.15, 0.35)          # la orilla de abajo del ala cerca de la raíz
    V = T.brotar(A1, 0.24, abajo_ala, 80, giro=-24, angulo=20, ancho=2.6, tension=1.0, q=1.4)
    arriba_garra = -lado_convexo(D1, 0.15, 0.35)
    V2 = T.brotar(D1, 0.26, arriba_garra, 58, giro=-20, angulo=22, ancho=2.2, tension=1.0, q=1.4)
    v2 = T.filete(V2, [T.pua(V2, 0.55, arriba_garra, 3.0, 55, ancho=1.4)], r=0.35)
    v_ = T.filete(V, [T.pua(V, u, abajo_ala, 3.2, 55, ancho=1.5) for u in (0.45, 0.62)], r=0.35)
    # espina media con horquilla y púas
    M = T.brotar(ab, 0.5, 1, 118, giro=-6, angulo=88, ancho=5, tension=1.4, suelta=0.2,
                 vientre=0.2, q=1.9)
    M = T.reenraizar(M, 0.22, (3, 3), 16)
    Fa = T.brotar(M, 0.44, 1, 44, giro=-16, angulo=26, ancho=2.8, q=1.9)
    Fb = T.brotar(M, 0.56, -1, 34, giro=-14, angulo=26, ancho=2.4, q=1.9)
    m_ = T.filete(M, [Fa, Fb] + [T.pua(M, u, s, 3.0, 55, ancho=1.8) for u, s in ((0.28, 1), (0.34, -1), (0.7, 1))],
                  r=0.45)
    # púas de la semilla
    K = [T.brotar(ab, 0.13, 1, 16, giro=-20, angulo=50, ancho=3.4),
         T.brotar(ab, 0.9, 1, 14, giro=20, angulo=50, ancho=3.0),
         T.pua(ab, 0.3, 1, 5.5, 62, ancho=3.2), T.pua(ab, 0.72, 1, 5.0, 62, ancho=3.0)]
    # rizo en el hueco entre ala y espina media: rompe la lectura de «antifaz» y da densidad
    R = T.brotar(ab, 0.36, 1, 29, giro=-58, angulo=64, ancho=3.2, tension=0.8, suelta=0.25,
                 vientre=0.12, q=1.7)
    r_ = T.filete(R, [T.pua(R, 0.42, -lado_convexo(R, 0.3, 0.6), 3.0, 55, ancho=1.6)], r=0.35)
    cuerpo = T.filete(ab, [a1, d1, a2, d2, m_, r_], r=1.2)
    cuerpo = T.filete(cuerpo, K, r=0.6)
    cuerpo = T.filete(cuerpo, [v_, v2], r=0.5)
    der = T.unir(cuerpo, e_a1, e_d1, finos)
    todo = T.simetrico(der)
    # eje: púa de arriba y daga de abajo, con espinitas hacia la punta
    arriba = T.Trazo(np.array([[0, -40], [0, -97]]), 6.5, P(0.0001, 1.0, 0, 1, 2.0,
                                                               nudos=[(0.42, 0.3, 0.03)]))
    abajo = T.Trazo(np.array([[0, 40], [0, 103]]), 6.5, P(0.0001, 1.0, 0, 1, 1.7,
                                                            nudos=[(0.36, 0.3, 0.03)]))
    esp = []
    for tr, us in ((arriba, (0.5, 0.68)), (abajo, (0.46, 0.62, 0.76))):
        for u in us:
            for s in (1, -1):
                esp.append(T.brotar(tr, u, s, 9 * (1.1 - u), giro=-6, angulo=34, ancho=1.8))
    eje = T.filete(T.unir(arriba, abajo), esp, r=0.4)
    todo = todo | eje
    # talla de la semilla: vena central y venas en V (como columna), no un «ojo»
    talla = [T.ojal((0, 2), 84, 1.7, 90)]
    # pocas venas con jerarquía: las de arriba siguen a las alas, las de abajo a las garras
    for y, L, ang, giro, w in ((-30, 8.0, -40, -10, 1.4), (-14, 11.5, -34, -12, 1.8),
                               (12, 10.5, 34, 12, 1.7), (28, 7.0, 40, 10, 1.3)):
        v = T.Trazo(T.clotoide((2.5, y), ang, L, giro, 1.0), w, P(0.35, 0.6, 0, 1, 1.5), minimo=T.HUECO_MIN)
        talla += [v.forma(), v.espejo().forma()]
    todo = todo - T.unir(talla)
    return todo


if __name__ == '__main__':
    forma = construir()
    if '--rapido' in sys.argv:
        cv = T.curvas_bezier(forma)
        caja = T.lienzo_de(forma, 4)
        m = T.rasterizar(cv, caja, dpi=60, sobre=3)
        T.vista_tela(m, sys.argv[-1] if sys.argv[-1].endswith('.png') else '/tmp/rapido.png',
                     dpi=60, alto_px=600, margen_mm=4)
        print('caja', caja, 'nodos', sum(len(c) for c in cv))
    else:
        r = T.exportar(forma, AQUI, '00-prueba-pecho', titulo='Prueba de pecho neo-tribal')
        print({k: v for k, v in r.items() if k not in ('mascara', 'revision')})
        print(r['revision']['conteo'])
