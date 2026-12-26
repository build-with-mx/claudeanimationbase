"""Fotos de la aldea. Uso: fotos_aldea.py [cerca n A,B,C | hoja | escena | barrio | todo]   (ALDEA_TMP=1 lee sal/Aldea_tmp)"""
import math, os, random, sys
import fotos_naturaleza as F
from fotos_naturaleza import plan, pon, ficha, caja, jugador, fila, SAL, LUZ

A, RU, PL = "Aldea", "Ruinas", "Plantas"
if os.environ.get("ALDEA_TMP"):
    F.DE[A] = SAL / "Aldea_tmp"
PASTO, LOSA, CIELO = "#6f8f3a", "#b99a63", "#e9a25c"          # cielo de atardecer
TARDE = dict(LUZ, desde=[-50, 45, -60], fuerza=2.6, base=1.05, cielo="#ffd9a8", piso="#7a6a48")
JUNTAS = dict(Capibara=("CapibaraCabeza", (0, 2.6, -1.25)), Llama=("LlamaCabeza", (0, 6.0, -1.75)), MunecoPie=("MunecoCuerpo", (0, 1.4, 0)))


def gira(dx, dz, giro):
    q = math.radians(giro)
    return dx * math.cos(q) + dz * math.sin(q), -dx * math.sin(q) + dz * math.cos(q)


def pieza(p, x, y, z, giro=0):
    """Una pieza de la aldea con su compañera (cabeza o cuerpo) puesta donde va."""
    c = [pon(A, p, x, y, z, giro)]
    if p in JUNTAS:
        q, (dx, dy, dz) = JUNTAS[p]
        ex, ez = gira(dx, dz, giro)
        c.append(pon(A, q, x + ex, y + dy, z + ez, giro))
    return c


def filaA(nombres, z, x0=0, sep=2.0, giro=0):
    cosas, x = [], x0
    for p in nombres:
        t = ficha(A)[p]["tam"]
        w = t[0] if giro % 180 == 0 else t[2]
        x += w / 2
        cosas += pieza(p, -x, 0, z, giro)
        x += w / 2 + sep
    return cosas, x


def camara_juego(x, z, mira_yaw=0, atras=13, alto=8, baja=20, y=0):
    q = math.radians(mira_yaw)
    dx, dz = math.sin(q), math.cos(q)
    cam = [x - dx * atras, y + alto, z - dz * atras]
    d = 40
    return cam, [cam[0] + dx * d, cam[1] - math.tan(math.radians(baja)) * d, cam[2] + dz * d]


def cerca(n, nombres, dist=None, alto=None, sep=1.5, giro=0, ancho=2000, alto_px=900, mira_y=None):
    c, x = filaA(nombres, 4, 0, sep, giro)
    h = max(ficha(A)[p]["tam"][1] for p in nombres)
    dist = dist or max(x * 0.88, h * 2.4) + 3
    plan([dict(n=n, ancho=ancho, alto=alto_px, fov=30, camara=[-x / 2 - 2, alto or (h * .5 + dist * .22), -dist], mira=[-x / 2 - 2, mira_y or h * .42, 0], cosas=c + [jugador(-1, 0)],
               extra=[caja([400, 1, 400], [0, -0.5, 0], PASTO)], fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(TARDE, radio=max(20, x * .7), desde=[30, 60, -50]))])


FILAS = [(["OrillaLosa", "Valla", "Banca", "Jardinera", "Costales", "CapibaraBebe", "Capibara", "Guacamaya", "Llama", "MunecoPie", "Diana", "Armero", "Senal", "Poste"], -78),
         (["PuestoFruta", "PuestoTela", "PuestoPocion", "PuestoBarro", "Tablero", "Pozo", "Tendedero"], -50),
         (["Huerto", "Fogon", "Fuente", "Estanque", "MosaicoPlaza"], 2),
         (["CasaA", "CasaB", "CasaC", "Guirnalda"], 64)]


def hoja(n="Aldea_hoja"):
    """Todas las piezas en filas, cada fila con su Jugador para medir."""
    cosas, W, anchos = [], 0, []
    for nombres, z in FILAS:
        c, x = filaA(nombres, z, 6, 2.4)
        anchos.append(x)
        W = max(W, x)
    for (nombres, z), x in zip(FILAS, anchos):
        c, _ = filaA(nombres, z, 6 + (W - x) / 2, 2.4)
        cosas += c + [jugador(-(2 + (W - x) / 2), z)]
    for q in cosas:                                            # la guirnalda cuelga: se queda a su altura
        pass
    plan([dict(n=n, ancho=2800, alto=1750, fov=24, camara=[-W / 2 - 1, 112, -276], mira=[-W / 2 - 1, 6, -8], cosas=cosas, extra=[caja([700, 1, 700], [-W / 2, -0.5, 0], PASTO)],
               fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(TARDE, radio=110, desde=[40, 80, -70]))])


def plantitas(r, x0, z0, x1, z1, y, n, nombres=("PastoA", "PastoB", "PastoC", "FlorA", "FlorB", "Trebol", "PastoA", "PastoB")):
    return [pon(PL, r.choice(nombres), r.uniform(x0, x1), y, r.uniform(z0, z1), r.choice([0, 90, 180, -90])) for _ in range(n)]


def avenida():
    """La avenida del refugio: el jugador nace en z = −36 mirando a +Z; puestos a los lados, postes con guirnaldas cruzando, el arco al fondo y las casas detrás."""
    r = random.Random(4)
    cosas, extra = [], [caja([700, 1, 700], [0, -0.5, 0], PASTO), caja([20, .1, 96], [0, 0.0, -12], LOSA), caja([44, .1, 44], [0, 0.0, 38], LOSA)]
    for z in range(-56, 20, 8):                                 # orillas rotas de la avenida
        cosas += [pon(A, "OrillaLosa", -12, 0, z + 4, 90), pon(A, "OrillaLosa", 12, 0, z + 4, -90)]
    cosas += [pon(A, "MosaicoPlaza", 0, 0.05, 38)]
    cosas += pieza("PuestoFruta", -19.5, 0, -10, -90) + pieza("PuestoTela", -19.5, 0, 8, -90) + pieza("PuestoPocion", 19.5, 0, -10, 90) + pieza("PuestoBarro", 19.5, 0, 8, 90)
    cosas += [pon(A, "Costales", -18, 0, -20.5, -80), pon(A, "Costales", 18.5, 0, 18, 100), pon(A, "Jardinera", -16, 0, 18, -90), pon(A, "Banca", 16, 0, -21, 90)]
    for z in (-20, -1, 18):
        cosas += [pon(A, "Poste", -13, 0, z, 0), pon(A, "Poste", 13, 0, z, 180), pon(A, "Guirnalda", 0, 0, z, 0)]
    cosas += [pon(A, "Tablero", -18, 0, -25, -25), pon(A, "Senal", 14.5, 0, -26, 0), pon(A, "Guacamaya", 13, 14.0, -1, -60)]
    cosas += pieza("Fuente", 0, 0.3, 38)
    cosas += [pon(RU, "Arco", 0, 0, 62, 0)]
    cosas += [pon(A, "CasaB", -22, 0, 70, 0), pon(A, "CasaA", 23, 0, 72, 0), pon(A, "CasaC", -40, 0, 36, -90), pon(A, "CasaA", 40, 0, 40, 90), pon(A, "CasaB", 46, 0, 68, 20)]
    cosas += pieza("Capibara", -10, 0, 24, 150) + pieza("Llama", 26, 0, 30, 200) + [pon(A, "CapibaraBebe", -7, 0, 25.5, 200), pon(A, "Banca", -30, 0, 22, -90), pon(A, "Pozo", 28, 0, 52, 0)]
    for x, z, p in ((-60, 14, "ArbolA"), (60, 8, "ArbolB"), (-62, 66, "Palmera"), (66, 56, "ArbolA"), (-6, 100, "ArbolB"), (38, 104, "Palmera"), (-44, -20, "ArbolB"), (46, -16, "ArbolA"), (-46, 96, "ArbolA")):
        cosas.append(pon(PL, p, x, 0, z, r.choice([0, 90, 180])))
    cosas += plantitas(r, -34, -50, -26, 30, 0, 14) + plantitas(r, 26, -50, 34, 30, 0, 14)
    return cosas, extra


def escena(n="Aldea_escena"):
    cosas, extra = avenida()
    cosas.append(jugador(0, -36, 0))
    cam, mira = camara_juego(0, -36, 0)
    plan([dict(n=n, ancho=1920, alto=1080, fov=70, camara=cam, mira=mira, cosas=cosas, extra=extra, fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(TARDE, radio=90))])


def barrio(n="Aldea_barrio"):
    """El barrio: casa A, casa B, fogón, huerto, pozo, tendedero y capibaras."""
    r = random.Random(9)
    cosas, extra = [], [caja([700, 1, 700], [0, -0.5, 0], PASTO), caja([30, .08, 26], [0, 0.0, 2], "#a58a55")]
    cosas += [pon(A, "CasaA", -16, 0, 22, 0), pon(A, "CasaB", 10, 0, 26, 0), pon(A, "Fogon", 0, 0, 0, 0), pon(A, "Huerto", 27, 0, 2, 90), pon(A, "Pozo", -22, 0, 0, 0), pon(A, "Tendedero", -2, 0, 14.5, 8)]
    cosas += pieza("Capibara", -9, 0, -5, -35) + pieza("Capibara", 9.5, 0, -2, 30) + [pon(A, "CapibaraBebe", -5.5, 0, -8, 20), pon(A, "CapibaraBebe", 12.5, 0, -5, -20)]
    cosas += pieza("Llama", -13, 0, 9, -40) + [pon(A, "Valla", 18, 0, -10, 0), pon(A, "Valla", 26, 0, -10, 0), pon(A, "Jardinera", -6, 0, 12.6, 0), pon(A, "Banca", 16, 0, 15, 0), pon(A, "Poste", 1, 0, 16.5, 90)]
    for x, z, p in ((-36, 30, "ArbolA"), (30, 36, "ArbolB"), (-2, 42, "Palmera"), (42, 14, "Palmera"), (-40, 4, "ArbolB")):
        cosas.append(pon(PL, p, x, 0, z, 0))
    cosas += plantitas(r, -34, -16, 34, -10, 0, 16) + plantitas(r, -34, 4, -26, 30, 0, 8)
    cosas.append(jugador(3, -10, 20))
    plan([dict(n=n, ancho=1920, alto=1080, fov=50, camara=[4, 13, -42], mira=[-1, 6, 10], cosas=cosas, extra=extra, fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(TARDE, radio=70))])


if __name__ == "__main__":
    q = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if q == "cerca":
        cerca(sys.argv[2], sys.argv[3].split(","), giro=float(sys.argv[4]) if len(sys.argv) > 4 else 0)
    if q in ("hoja", "todo"):
        hoja()
    if q in ("escena", "todo"):
        escena()
    if q in ("barrio", "todo"):
        barrio()
    if q == "alto":                                           # piezas planas vistas desde arriba
        nombres = sys.argv[3].split(",")
        c, x = filaA(nombres, 0, 0, 2)
        plan([dict(n=sys.argv[2], ancho=2000, alto=1000, fov=30, camara=[-x / 2, x * .75, -x * .8], mira=[-x / 2, 0, 0], cosas=c + [jugador(-1, -6)],
                   extra=[caja([400, 1, 400], [0, -0.5, 0], PASTO)], fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(TARDE, radio=max(20, x * .7), desde=[30, 60, -50]))])
