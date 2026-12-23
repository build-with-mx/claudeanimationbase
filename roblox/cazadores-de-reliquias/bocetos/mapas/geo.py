"""Medidas de las dos opciones de mapa, en studs (x derecha, z abajo; el centro del refugio es 0,0)."""
ESCALA = 1.25  # píxeles por stud en la imagen final, igual para las dos
APARECE = (0, 40)
VEL = 20.0
A = dict(
    nombre="A", vista=(-815, 815, -775, 500),
    # región: x0, x1, z0, z1
    regiones=dict(desierto=(-580, -230, -130, 280), volcan=(230, 580, -130, 280), mar=(230, 580, -560, -170)),
    # jefe: x, z, giro (0 = entrada hacia abajo, 90 = hacia la derecha, -90 = hacia la izquierda)
    jefes=dict(guardian=(0, -560, 0), gorgona=(-300, -260, 90), faraon=(-686, -35, 90), tiempo=(-672, 190, 90), guerra=(686, -35, -90), fenix=(672, 190, -90),
               leviatan=(405, -652, 0), viento=(690, -365, -90), cazador=(-322, 398, 0)),
    # caminos a pie desde donde apareces hasta la puerta del jefe
    rutas=dict(guardian=[(0, -480)], gorgona=[(0, -80), (-216, -260)], faraon=[(-215, 30), (-580, -35)], tiempo=[(-215, 30), (-590, 190)],
               guerra=[(215, 30), (580, -35)], fenix=[(215, 30), (590, 190)], leviatan=[(0, -80), (215, -260), (405, -572)], viento=[(0, -80), (215, -260), (608, -365)]),
)
B = dict(
    nombre="B", vista=(-655, 655, -1010, 500),
    regiones={},
    jefes=dict(guardian=(0, -880, 0), gorgona=(-240, -884, 0), leviatan=(240, -884, 0), faraon=(-526, -60, 90), tiempo=(-512, -300, 90), guerra=(526, -60, -90), fenix=(512, -300, -90), viento=(512, -560, -90)),
    rutas=dict(guardian=[(0, -800)], gorgona=[(0, -80), (-240, -800)], leviatan=[(0, -80), (240, -800)], faraon=[(-420, -60)], tiempo=[(-420, -300)], guerra=[(420, -60)], fenix=[(420, -300)], viento=[(420, -560)]),
)
def segundos(op, k):
    x, z = APARECE
    d = 0
    for a, b in op["rutas"][k]:
        d += ((a - x) ** 2 + (b - z) ** 2) ** 0.5
        x, z = a, b
    return d / VEL
if __name__ == "__main__":
    for op in (A, B):
        t = {k: round(segundos(op, k)) for k in op["rutas"]}
        print(op["nombre"], t, "promedio", round(sum(t.values()) / len(t), 1))
