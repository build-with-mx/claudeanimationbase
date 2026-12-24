"""Hoja del equipo de Alba: muñeco de bloques de frente, tres cuartos por atrás y de lado, y la capa sola extendida.
Uso: fotos_equipo_alba.py [Modelo] [nombre]   (Modelo = Equipo o Equipo_prueba)"""
import sys
import fotos_armas as F
from fotos_armas import pon, caja, gira_y, plan, LUZ, FONDO, PIEL, ROPA


def maniqui(E, o, g):
    def en(p):
        q = gira_y(p, g)
        return [o[0] + q[0], o[1] + q[1], o[2] + q[2]]
    ex = [caja([2, 1.6, 1], en([0, 0, 0]), ROPA, rot=[0, g, 0]), caja([1.2, 1.2, 1.2], en([0, 1.4, 0]), PIEL, rot=[0, g, 0]),
          caja([1, 2, 1], en([1.5, -0.2, 0]), PIEL, rot=[0, g, 0]), caja([1, 2, 1], en([-1.5, -0.2, 0]), PIEL, rot=[0, g, 0]),
          caja([0.95, 2.2, 1], en([0.5, -1.9, 0]), "#4A4E5C", rot=[0, g, 0]), caja([0.95, 2.2, 1], en([-0.5, -1.9, 0]), "#4A4E5C", rot=[0, g, 0])]
    cs = [pon(E, "CascoAlba", en([0, 1.4, 0]), (0, g, 0), luces={}),
          pon(E, "HombreraAlba", en([1.5, 0.215, 0]), (0, g, 0), luces={}),
          pon(E, "HombreraAlba", en([-1.5, 0.215, 0]), (0, g + 180, 0), luces={})]
    for i in range(1, 7):
        cs.append(pon(E, f"CapaAlba{i}", en([0, 0.72 - 0.75 * (i - 1), 0.6 + 0.012 * i * i]), (-2.0 * i, g, 0), luces={}))
    return cs, ex


def hoja(E="Equipo", n="EquipoAlba_hoja", ancho=1400, alto=800):
    cosas, extra = [], []
    for k, g in enumerate((20, 215, 90)):
        c, e = maniqui(E, [(6.8, 0.0, -5.0)[k], 0.3, 0], g)
        cosas += c
        extra += e
    for i in range(1, 7):      # la capa sola, extendida y plana, con el dibujo hacia la cámara
        cosas.append(pon(E, f"CapaAlba{i}", [-8.5, 2.6 - 0.75 * (i - 1), 0], (0, 180, 0), luces={}))
    plan([dict(n=n, ancho=ancho, alto=alto, orto=11.8, camara=[1, 1.7, -80], mira=[0, -0.1, 0], cosas=cosas, extra=extra, fondo=FONDO, brillo=.28, brilloU=.9,
               luz=dict(LUZ, desde=[-14, 26, -30], radio=14, contraDesde=[18, 10, 24]))])


if __name__ == "__main__":
    hoja(*sys.argv[1:3])
