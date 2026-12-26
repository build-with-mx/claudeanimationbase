"""Fotos de la zona roja. Uso: fotos_batalla.py [hoja|talud|lejos|escena|orillas|fila A,B,C|pieza Nombre|todo]"""
import math, random, sys
import fotos_naturaleza as F
from fotos_naturaleza import plan, pon, ficha, caja, jugador, fila, SAL, LUZ
from fotos_selva import camara_juego, jug
from PIL import Image

S = "Roja"
PISO, PISO2, PARED = "#82767e", "#8a7e86", "#3c1c30"
CIELO = "#8a3a44"
SOL = dict(desde=[-40, 55, -60], radio=60, fuerza=2.5, base=1.0, cielo="#f0c4b4", piso="#4a3444", sol="#ffd9bc", contra="#ff7a50", contraF=1.0)
ORILLAS = ["CenizaA", "CenizaB", "CenizaC"]


def p(nombre, x, y, z, giro=0, escala=1.0):
    return pon(S, nombre, x, y, z, giro, escala)


def luz_plana(x0, z0, x1, z1, y, color, neon=1.0, **k):
    return caja([x1 - x0, .02, z1 - z0], [(x0 + x1) / 2, y, (z0 + z1) / 2], color, neon=neon, **k)


def lava(x0, z0, x1, z1):
    """El plano naranja y encima la lava pintada (64 studs de lado) sin suavizar: cada pixel de la imagen es un cuadrito."""
    extra = [luz_plana(x0, z0, x1, z1, -0.9, "#ffbe3e", 0.85)]
    im = Image.open(F.AQUI / "imagenes" / "Lava1.png").convert("RGBA")
    n = 64
    chica = im.resize((n, n), Image.NEAREST)
    lado = 64 / n
    for bx in range(math.floor(x0 / 64), math.ceil(x1 / 64)):
        for bz in range(math.floor(z0 / 64), math.ceil(z1 / 64)):
            for j in range(n):
                i = 0
                while i < n:
                    c = chica.getpixel((i, j))
                    c = (c[0] // 12 * 12, c[1] // 12 * 12, c[2] // 12 * 12, c[3])
                    k = i + 1
                    while k < n:
                        d = chica.getpixel((k, j))
                        if (d[0] // 12 * 12, d[1] // 12 * 12, d[2] // 12 * 12, d[3]) != c:
                            break
                        k += 1
                    a0, a1 = bx * 64 + i * lado, bx * 64 + k * lado
                    z = bz * 64 + j * lado
                    if c[3] > 20 and a0 >= x0 and a1 <= x1 and z0 <= z < z1:
                        extra.append(luz_plana(a0, z, a1, z + lado, -0.88, "#%02x%02x%02x" % c[:3], 0.9))
                    i = k
    return extra


def loma(x0, z0, x1, z1, y, r, lados="NSEO", orilla=None, alto=2):
    """Meseta de caja forrada con orillas. orilla: 'ceniza' | 'pena' | 'brasa' para todos los lados, o dict por lado."""
    cosas = []
    extra = [caja([x1 - x0, .1, z1 - z0], [(x0 + x1) / 2, y - .05, (z0 + z1) / 2], PISO if y <= 2 else PISO2),
             caja([x1 - x0 - .04, alto + 3, z1 - z0 - .04], [(x0 + x1) / 2, y - (alto + 3) / 2 - .08, (z0 + z1) / 2], PARED)]

    def tramo(a0, a1, tipo, f):
        grandes = {"ceniza": ORILLAS, "pena": ["PenaA", "PenaB"], "brasa": ["BrasaA", "BrasaB"]}[tipo]
        chica = {"ceniza": "CenizaD", "pena": "PenaC", "brasa": "BrasaC"}[tipo]
        a, ult = a0, None
        while a < a1 - .01:
            if a1 - a >= 8:
                ult = r.choice([g for g in grandes if g != ult])
                f(ult, a + 4)
                a += 8
            else:
                f(chica, a + 2)
                a += 4
    for lado in lados:
        t = orilla.get(lado, "ceniza") if isinstance(orilla, dict) else (orilla or "ceniza")
        yy = y - (4 if t == "pena" else 2)
        if lado == "S":
            tramo(x0, x1, t, lambda n, a: cosas.append(p(n, a, yy, z0, 0)))
        if lado == "N":
            tramo(x0, x1, t, lambda n, a: cosas.append(p(n, a, yy, z1, 180)))
        if lado == "E":
            tramo(z0, z1, t, lambda n, a: cosas.append(p(n, x1, yy, a, -90)))
        if lado == "O":
            tramo(z0, z1, t, lambda n, a: cosas.append(p(n, x0, yy, a, 90)))
    return cosas, extra


def regados(r, x0, z0, x1, z1, y, n, nombres=("MataCeniza",)):
    return [p(r.choice(nombres), r.uniform(x0, x1), y, r.uniform(z0, z1), r.choice([0, 90, 180, -90])) for _ in range(n)]


def arma_talud():
    """Loma de tres escalones: por el frente y la izquierda sube desde la ceniza; por la derecha baja a la lava."""
    r = random.Random(11)
    cosas, extra = [], []
    # piso bajo (a y = 0) con la orilla de brasa que da a la lava (x > 12)
    c, e = loma(-60, -40, 12, 6, 0, r, lados="E", orilla="brasa")
    cosas += c
    extra += e
    extra.append(caja([120, .1, 80], [-60, -.06, 46], PISO))
    for (x0, z0, x1, z1, y, o) in ((-28, 6, 12, 62, 2, {"E": "brasa"}), (-20, 14, 4, 62, 4, {}), (-12, 22, -4, 62, 6, {})):
        c, e = loma(x0, z0, x1, z1, y, r, lados="SEO", orilla=o)
        cosas += c
        extra += e
    extra += lava(12, -40, 76, 88)
    cosas += [p("CostraB", 17.5, -0.9, -2, 10), p("CostraA", 25, -0.9, 3, -25), p("CostraB", 31, -0.9, 12, 70), p("CostraA", 20, -0.9, 20, 40), p("CostraB", 37, -0.9, 30, 0)]
    cosas += regados(r, -27, 7, 11, 13, 2, 9) + regados(r, -19, 15, 3, 21, 4, 6) + regados(r, -11, 23, -5, 34, 6, 5) + regados(r, -26, -9, 9, 4, 0, 9)
    cosas += [p("FlorBrasa", -6.5, 0, 3), p("FlorBrasa", 7, 2, 9.5, 90), p("FlorBrasa", -16, 4, 17), p("FlorBrasa", 9.5, 0, -6, 180), p("Huesitos", -9, 0, -1, 30), p("Huesitos", -14, 2, 10, -60),
              p("Laja", 1, 0, -12, 80), p("Laja", -1, 0, -3.5, 68), p("BasaltoB", -23, 2, 16), p("BasaltoA", 7.5, 2, 31, 90), p("Fumarola", -16, 0, -4), p("ArbolBrasa", -20, 4, 38),
              p("FlechaA", 3, 4, 30, 40), p("FlechaA", -26, 0, 3, -60), p("Estacas", 8, 2, 18, -30), jug(1.5, 0, -6, 180)]
    return cosas, extra


def foto_talud(n="Roja_talud", cam=None, mira=None, fov=70, ancho=1920, alto=1080):
    cosas, extra = arma_talud()
    c, m = camara_juego(1.5, -6, -10)
    plan([dict(n=n, ancho=ancho, alto=alto, fov=fov, camara=cam or c, mira=mira or m, cosas=cosas, extra=extra, fondo=CIELO, brillo=.3, brilloU=.86, luz=SOL)], "Roja_plan")


def foto_lejos():
    """El mismo lugar a 60 studs."""
    foto_talud("Roja_talud_lejos", [-8, 24, -62], [2, 1, 6], 40)


def foto_orillas(n="Roja_orillas"):
    """Las orillas de frente y de cerca, pegadas unas con otras, con el piso arriba."""
    cosas, extra = [], [caja([300, 1, 300], [0, -.5, 0], PISO)]
    for k, (lista, y, z, alto) in enumerate(((["CenizaA", "CenizaC", "CenizaB", "CenizaD"], 0, 0, 2), (["BrasaA", "BrasaC", "BrasaB"], 4.4, 2, 2), (["PenaA", "PenaC", "PenaB"], 8.8, 4, 4))):
        x = 0
        for nombre in lista:
            w = ficha(S)[nombre]["tam"][0]
            w = round(w)
            cosas.append(p(nombre, -(x + w / 2), y, z, 0))
            x += w
        extra.append(caja([x, alto, 4], [-x / 2, y + alto / 2 - .03, z + 2.03], PARED))
        extra.append(caja([x, .1, 4], [-x / 2, y + alto - .05, z + 2], PISO))
        if k == 1:
            extra.append(caja([x + 1, .1, 3], [-x / 2, y + 1.1, z - .5], "#ffbe3e", neon=.9))
    plan([dict(n=n, ancho=1800, alto=1100, fov=20, camara=[-9, 19, -55], mira=[-14, 6, 0], cosas=cosas, extra=extra, fondo=CIELO, brillo=.25, brilloU=.88, luz=dict(SOL, radio=30))], "Roja_plan")


def foto_fila(n, nombres, giro=0, dist=None):
    c, x = fila(S, nombres, 0, 4, 2)
    for q in c:
        if giro:
            z = ficha(S)[q["solo"]]["centro"]
            q.update(p(q["solo"], q["en"][0] - z[0], 0, 0, giro))
    h = max(ficha(S)[q]["tam"][1] for q in nombres)
    d = dist or max(x * .9, h * 2.2) + 4
    plan([dict(n=n, ancho=1800, alto=1000, fov=30, camara=[-x / 2 + 3, h * .45 + d * .28, -d], mira=[-x / 2, h * .42, 0], cosas=c + [jugador(-1, 0)], extra=[caja([400, 1, 400], [0, -.5, 0], PISO)],
               fondo=CIELO, brillo=.3, brilloU=.86, luz=dict(SOL, radio=max(20, x * .7)))], "Roja_plan")


def hoja(n="Roja_hoja"):
    filas = [(["CenizaA", "CenizaB", "CenizaC", "CenizaD", "PenaA", "PenaB", "PenaC", "BrasaA", "BrasaB", "BrasaC"], -52),
             (["MataCeniza", "FlorBrasa", "Huesitos", "Fumarola", "CostraA", "CostraB", "Laja", "Restos", "Estacas", "PendonRojo", "PendonAzul"], -30),
             (["BasaltoB", "BasaltoA", "BasaltoC", "FlechaB", "ArbolBrasa", "FlechaA"], -4),
             (["FuerteMuro", "FuerteRoto", "FuertePuerta", "FuerteTorre"], 34)]
    anchos = [fila(S, nombres, z, 6, 2.2)[1] for nombres, z in filas]
    W = max(anchos)
    cosas, extra = [], [caja([600, 1, 600], [-W / 2, -.5, 0], PISO)]
    for (nombres, z), x in zip(filas, anchos):
        c, _ = fila(S, nombres, z, 6 + (W - x) / 2, 2.2)
        if nombres[0].startswith("Pendon") or "PendonRojo" in nombres:
            for q in c:
                if q["solo"].startswith("Pendon"):
                    q["en"][1] += 10
        cosas += c + [jugador(-(2 + (W - x) / 2), z)]
    plan([dict(n=n, ancho=2600, alto=1700, fov=24, camara=[-W / 2 - 1, 105, -240], mira=[-W / 2 - 1, 5, -8], cosas=cosas, extra=extra, fondo=CIELO, brillo=.28, brilloU=.88,
               luz=dict(SOL, radio=100, desde=[40, 80, -70]))], "Roja_plan")


def escena(n="Roja_escena", cam=None, mira=None, fov=55):
    """Un fortín en la esquina: dos paredes con su torre, el portón y el muro roto; alrededor flechas, árboles y basalto."""
    r = random.Random(5)
    cosas, extra = [], [caja([600, .1, 600], [0, -.05, 0], PISO), caja([46, .06, 46], [-5, .01, 23], "#584a60")]
    # pared del frente (z = 0, mira a −Z) y pared derecha (x = 24, mira a +X)
    for nombre, x in (("FuerteMuro", -27), ("FuertePuerta", -10), ("FuerteRoto", 7), ("FuerteMuro", 21)):
        cosas.append(p(nombre, x, 0, 0, 0))
    for nombre, z in (("FuerteMuro", 12.5), ("FuerteRoto", 26.5), ("FuerteMuro", 40.5)):
        cosas.append(p(nombre, 30, 0, z, -90))
    cosas += [p("FuerteTorre", 31, 0, 0, 0), p("FuerteTorre", -40, 0, 1, 0)]
    for nombre, z in (("FuerteMuro", 14), ("FuerteMuro", 28), ("FuerteMuro", 42)):
        cosas.append(p(nombre, -40, 0, z, 90))
    cosas += [p("PendonRojo", -18.5, 14, -3.2), p("PendonRojo", -1.5, 14, -3.2), p("PendonRojo", 21, 11.5, -2.2), p("PendonAzul", 33.4, 11.5, 14, -90), p("PendonRojo", -28, 11.5, -2.2)]
    for x, z, g in ((-52, -8, 20), (-30, -26, 140), (14, -20, 250), (46, -12, 80), (52, 24, 190), (-58, 30, 300), (40, 52, 30), (-4, 62, 110), (-26, 56, 220), (20, 66, 330), (64, 0, 10), (-70, 2, 170)):
        cosas.append(p("FlechaA", x, 0, z, g))
    cosas += [p("FlechaB", -16, 0, -20, 60), p("FlechaB", 44, 0, 36, -40), p("FlechaB", -8, 0, 30, 10), p("ArbolBrasa", -48, 0, -20, 30), p("ArbolBrasa", 38, 0, -20, -50), p("ArbolBrasa", 56, 0, 44),
              p("BasaltoA", 24, 0, -18, 20), p("BasaltoB", -24, 0, -12, 80), p("BasaltoC", 52, 0, 6, -30), p("BasaltoC", -54, 0, 14, 10), p("Restos", -4, 0, -13, 25), p("Estacas", 12, 0, -9, -20), p("Estacas", 16, 0, 24, 100),
              p("Fumarola", 2, 0, -26), p("Huesitos", -10, 0, -30, 40), p("Restos", -22, 0, 20, 190)]
    for x, z in ((-4, -40), (-4, -31), (-6, -22), (-9, -13)):
        cosas.append(p("Laja", x, 0, z, 90 + (x + 4) * 3))
    cosas += regados(r, -44, -36, 40, -6, 0, 30) + regados(r, -30, 8, 22, 36, 0, 8) + regados(r, -30, -30, 30, -6, 0, 7, ("FlorBrasa", "Huesitos"))
    cosas += [jug(-7, 0, -24, 180)]
    plan([dict(n=n, ancho=1920, alto=1200, fov=fov, camara=cam or [22, 24, -66], mira=mira or [-4, 7, 8], cosas=cosas, extra=extra, fondo=CIELO, brillo=.3, brilloU=.86,
               luz=dict(SOL, radio=90, desde=[-50, 70, -60]))], "Roja_plan")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que == "orillas":
        foto_orillas()
    if que == "fila":
        foto_fila("Roja_fila", sys.argv[2].split(","), *[float(v) for v in sys.argv[3:5]])
    if que == "pieza":
        F.una(S, sys.argv[2], n=f"Roja_p_{sys.argv[2]}")
    if que in ("hoja", "todo"):
        hoja()
    if que in ("talud", "todo"):
        foto_talud()
    if que == "lejos":
        foto_lejos()
    if que in ("escena", "todo"):
        escena()
    if que == "porton":
        escena("Roja_porton", [-12, 9, -38], [-6, 7, 4], 60)
