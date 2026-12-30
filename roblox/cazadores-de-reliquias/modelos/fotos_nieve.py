"""Fotos del valle nevado. Uso: fotos_nieve.py [hoja|talud|lejos|orillas|guarida|campamento|bestia|fila A,B,C|pieza Nombre|todo] [carpeta de donde leer el modelo]"""
import math, random, sys
from pathlib import Path
import fotos_naturaleza as F
from fotos_naturaleza import plan, pon, ficha, caja, jugador, fila, SAL
from fotos_selva import camara_juego, jug

S = "Nieve"
PISO, PISO2, PARED = "#c6d8f0", "#c6d8f0", "#2a2c58"
CIELO = "#0e1c46"
# luna fría y clara por delante a la izquierda; de contra, el verde agua de la aurora
LUNA = dict(desde=[-40, 60, -55], radio=60, fuerza=1.15, base=0.5, cielo="#b4c8f4", piso="#5a6ea8", sol="#e4eeff", contra="#57e8d8", contraF=0.7)
ORILLAS = ["OrillaNieveA", "OrillaNieveB", "OrillaNieveC"]
NOCHE = LUNA
K = dict(fondo=CIELO, brillo=.2, brilloU=.93, ambiente=.25)


def p(nombre, x, y, z, giro=0, escala=1.0):
    return pon(S, nombre, x, y, z, giro, escala)


def aurora(z=260, x0=-300, x1=300):
    """Cortinas de aurora al fondo (cajas de luz), nada más para dar el ambiente de la postal."""
    r = random.Random(4)
    extra = []
    x = x0
    while x < x1:
        w = r.choice([6, 8, 10, 14])
        h = r.uniform(40, 110)
        y = 70 + 30 * math.sin(x / 70.0) + r.uniform(-8, 8)
        extra.append(caja([w, h, 1], [x + w / 2, y + h / 2, z], r.choice(["#1c8f8a", "#27b3a4", "#3fd0bc", "#178078"]), neon=r.uniform(.5, .9)))
        x += w
    return extra


def loma(x0, z0, x1, z1, y, r, lados="NSEO", orilla=None, alto=2):
    """Meseta de caja forrada con orillas. orilla: 'nieve' | 'pena' para todos los lados, o dict por lado."""
    cosas = []
    extra = [caja([x1 - x0, .1, z1 - z0], [(x0 + x1) / 2, y - .05, (z0 + z1) / 2], PISO),
             caja([x1 - x0 - .04, alto + 3, z1 - z0 - .04], [(x0 + x1) / 2, y - (alto + 3) / 2 - .08, (z0 + z1) / 2], PARED)]

    def tramo(a0, a1, tipo, f):
        grandes = {"nieve": ORILLAS, "pena": ["PenaNieveA", "PenaNieveB"]}[tipo]
        chica = {"nieve": "OrillaNieveD", "pena": "PenaNieveC"}[tipo]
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
        t = orilla.get(lado, "nieve") if isinstance(orilla, dict) else (orilla or "nieve")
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


def regados(r, x0, z0, x1, z1, y, n, nombres=("MataNieveA", "MataNieveB", "MataNieveB")):
    return [p(r.choice(nombres), r.uniform(x0, x1), y, r.uniform(z0, z1), r.choice([0, 90, 180, -90])) for _ in range(n)]


def arma_talud():
    """Loma de tres escalones (el de en medio, doble por la derecha), con vereda, pinos, rocas y matas."""
    r = random.Random(11)
    cosas, extra = [], [caja([400, .1, 400], [0, -.06, 0], PISO)]
    for (x0, z0, x1, z1, y, o) in ((-32, 8, 24, 70, 2, {}), (-24, 16, 16, 70, 4, {}), (-16, 24, 8, 70, 6, {})):
        c, e = loma(x0, z0, x1, z1, y, r, lados="SEO", orilla=o)
        cosas += c
        extra += e
    c, e = loma(32, 4, 56, 70, 4, r, lados="SO", orilla="pena", alto=4)      # una meseta de escalón doble a la derecha
    cosas += c
    extra += e
    cosas += [p("HuellaNieve", 0, 0, -22, 90), p("HuellaNieve", .5, 0, -13, 84), p("HuellaNieve", 1.5, 0, -4, 80), p("HuellaNieve", 2.5, 0, 4.5, 90)]
    cosas += regados(r, -31, 9, 23, 15, 2, 7) + regados(r, -23, 17, 15, 23, 4, 5) + regados(r, -15, 25, 7, 34, 6, 4) + regados(r, -30, -12, 30, 6, 0, 9)
    cosas += [p("PinoNieveA", -22, 4, 34, 20), p("PinoNieveB", -27, 2, 12, 70), p("PinoNieveC", -13, 0, 3, 0), p("PinoNieveB", 14, 4, 26, 200), p("PinoNieveC", 20, 2, 12, 90),
              p("PinoNieveA", 44, 4, 30, 100), p("PinoNieveC", 36, 4, 9, 30), p("PinoSeco", 9, 2, 12, 20), p("PinoNieveB", -40, 0, 14, 130), p("PinoNieveA", -2, 6, 44, 250),
              p("RocaNieveB", -8, 0, -3, 30), p("RocaNieveA", 26, 0, -2, 100), p("RocaNieveC", -44, 0, -4, 20), p("RocaNieveB", 2, 4, 20, 200), p("TroncoNieve", 12, 0, -9, 25),
              p("MonticuloA", -16, 0, -12, 10), p("MonticuloB", 12, 2, 10.5, 0), p("MonticuloB", 27, 0, 8, 90), p("HuesosNieve", -5, 0, -9, 40) if "HuesosNieve" in ficha(S) else p("MataNieveB", -5, 0, -9),
              jug(1.5, 0, -6, 180)]
    return cosas, extra


def foto_talud(n="Nieve_talud", cam=None, mira=None, fov=70, ancho=1920, alto=1080):
    cosas, extra = arma_talud()
    c, m = camara_juego(1.5, -6, -6)
    plan([dict(n=n, ancho=ancho, alto=alto, fov=fov, camara=cam or c, mira=mira or m, cosas=cosas, extra=extra + aurora(), luz=NOCHE, **K)], "Nieve_plan")


def foto_lejos():
    foto_talud("Nieve_talud_lejos", [-14, 26, -64], [2, 3, 10], 42)


def foto_orillas(n="Nieve_orillas"):
    """Las orillas de frente y de cerca, pegadas unas con otras, con el piso arriba."""
    cosas, extra = [], [caja([300, 1, 300], [0, -.5, 0], PISO)]
    for k, (lista, y, z, alto) in enumerate(((["OrillaNieveA", "OrillaNieveC", "OrillaNieveB", "OrillaNieveD", "OrillaNieveA"], 0, 0, 2), (["PenaNieveA", "PenaNieveC", "PenaNieveB", "PenaNieveA"], 5, 3, 4))):
        x = 0
        for nombre in lista:
            w = round(ficha(S)[nombre]["tam"][0])
            cosas.append(p(nombre, -(x + w / 2), y, z, 0))
            x += w
        extra.append(caja([x, alto, 4], [-x / 2, y + alto / 2 - .03, z + 2.03], PARED))
        extra.append(caja([x, .1, 4], [-x / 2, y + alto - .05, z + 2], PISO))
    cosas.append(jug(-3, 0, -3, 180))
    plan([dict(n=n, ancho=1800, alto=1000, fov=20, camara=[-13, 17, -64], mira=[-17, 4.2, 0], cosas=cosas, extra=extra, luz=dict(LUNA, radio=30), **K)], "Nieve_plan")


def foto_fila(n, nombres, giro=0, dist=None):
    c, x = fila(S, nombres, 0, 4, 2)
    for q in c:
        if giro:
            q.update(p(q["solo"], q["en"][0] - ficha(S)[q["solo"]]["centro"][0], 0, 0, giro))
    h = max(ficha(S)[q]["tam"][1] for q in nombres)
    d = dist or max(x * .9, h * 2.2) + 4
    plan([dict(n=n, ancho=1800, alto=1000, fov=30, camara=[-x / 2 + 3, h * .45 + d * .28, -d], mira=[-x / 2, h * .42, 0], cosas=c + [jugador(-1, 0)], extra=[caja([400, 1, 400], [0, -.5, 0], PISO)],
               luz=dict(LUNA, radio=max(20, x * .7)), **K)], "Nieve_plan")


FILAS = [(["OrillaNieveA", "OrillaNieveB", "OrillaNieveC", "OrillaNieveD", "PenaNieveA", "PenaNieveB", "PenaNieveC", "HuellaNieve", "MonticuloA", "MonticuloB"], -84),
         (["MataNieveA", "MataNieveB", "HuesosNieve", "RocaNieveB", "RocaNieveA", "RocaNieveC", "TroncoNieve", "FogataAzul", "Trineo", "PendonHielo", "TiendaNieve", "PiedraAlfa"], -54),
         (["PinoNieveC", "PinoNieveB", "PinoNieveA", "PinoSeco", "MuroHelado", "MuroHeladoRoto", "CostillaBestia"], -14),
         (["GuaridaLobos", "CraneoNieve", "TorreHelada"], 66)]


def hoja(n="Nieve_hoja"):
    filas = [([q for q in nombres if q in ficha(S)], z) for nombres, z in FILAS]
    filas = [f for f in filas if f[0]]
    anchos = [fila(S, nombres, z, 6, 2.5)[1] for nombres, z in filas]
    W = max(anchos)
    cosas, extra = [], [caja([700, 1, 700], [-W / 2, -.5, 0], PISO)]
    for (nombres, z), x in zip(filas, anchos):
        c, _ = fila(S, nombres, z, 6 + (W - x) / 2, 2.5)
        cosas += c + [jugador(-(2 + (W - x) / 2), z)]
    plan([dict(n=n, ancho=2600, alto=1700, fov=24, camara=[-W / 2 - 1, 120, -270], mira=[-W / 2 - 1, 7, 0], cosas=cosas, extra=extra, luz=dict(LUNA, radio=110, desde=[40, 80, -70]), **K)], "Nieve_plan")


def foto_guarida(n="Nieve_guarida", cam=None, mira=None, fov=50):
    """La guarida entre pinos, de noche, con la piedra del alfa y huesos."""
    r = random.Random(7)
    cosas, extra = [], [caja([600, .1, 600], [0, -.05, 0], PISO)]
    cosas += [p("GuaridaLobos", 0, 0, 20), p("PiedraAlfa", -26, 0, -6, 35), p("HuesosNieve", -6, 0, 4, 20), p("HuesosNieve", 9, 0, 1, 130), p("HuesosNieve", -15, 0, -14, 250),
              p("PinoNieveA", -30, 0, 30, 10), p("PinoNieveA", 28, 0, 34, 120), p("PinoNieveB", 24, 0, 8, 60), p("PinoNieveB", -44, 0, 8, 200), p("PinoNieveC", 34, 0, -6, 0),
              p("PinoNieveB", 4, 0, 46, 90), p("PinoNieveA", -10, 0, 56, 300), p("PinoSeco", 18, 0, -12, 40), p("PinoNieveC", -40, 0, -16, 90), p("PinoNieveA", 52, 0, 20, 200),
              p("RocaNieveA", 22, 0, 22, 50), p("RocaNieveB", -20, 0, 14, 0), p("RocaNieveC", -52, 0, 30, 100), p("TroncoNieve", 10, 0, -22, -20), p("MonticuloA", 30, 0, -22, 30),
              p("MonticuloB", -10, 0, -24, 0), jug(3, 0, -14, 180)]
    cosas += regados(r, -40, -30, 40, 0, 0, 14)
    plan([dict(n=n, ancho=1920, alto=1200, fov=fov, camara=cam or [10, 14, -52], mira=mira or [-3, 6, 12], cosas=cosas, extra=extra + aurora(), luz=dict(NOCHE, radio=70), **K)], "Nieve_plan")


def foto_campamento(n="Nieve_campamento", cam=None, mira=None, fov=50):
    """Atalaya, dos muros, dos tiendas, fogata, trineo y pendón."""
    r = random.Random(9)
    cosas, extra = [], [caja([600, .1, 600], [0, -.05, 0], PISO)]
    cosas += [p("TorreHelada", 22, 0, 22), p("MuroHelado", 6, 0, 24), p("MuroHeladoRoto", -8, 0, 24), p("MuroHelado", -22, 0, 24), p("TiendaNieve", -12, 0, 6, -25), p("TiendaNieve", 14, 0, 2, 40),
              p("FogataAzul", 1, 0, -4), p("Trineo", -24, 0, -10, 60), p("PendonHielo", 9, 0, -9, 15), p("PendonHielo", -28, 0, 20, 0),
              p("PinoNieveA", -40, 0, 34, 0), p("PinoNieveB", 40, 0, 6, 80), p("PinoNieveA", 44, 0, 40, 200), p("PinoNieveC", -36, 0, 0, 0), p("PinoSeco", 32, 0, -12, 10),
              p("RocaNieveB", 22, 0, -14, 0), p("MonticuloA", -6, 0, -22, 0), p("MonticuloB", 18, 0, -20, 40), p("TroncoNieve", -4, 0, -10, 10), p("HuellaNieve", 2, 0, -28, 90),
              p("HuellaNieve", 2, 0, -19, 86), jug(4, 0, -12, 180)]
    cosas += regados(r, -40, -34, 40, -6, 0, 10)
    plan([dict(n=n, ancho=1920, alto=1200, fov=fov, camara=cam or [-6, 16, -56], mira=mira or [2, 9, 10], cosas=cosas, extra=extra + aurora(), luz=dict(NOCHE, radio=70),
               focos=[dict(c="#6fc4ff", f=60, en=[1, 3, -4], r=22)], **K)], "Nieve_plan")


def foto_bestia(n="Nieve_bestia"):
    """El lago: cráneo y cinco costillas de mayor a menor; se camina por dentro."""
    cosas, extra = [], [caja([600, .1, 600], [0, -.05, 0], PISO), caja([70, .06, 150], [0, .02, 30], "#7fb6e0", r=.3)]
    cosas.append(p("CraneoNieve", 0, 0, -18))
    for k, (z, e) in enumerate(((6, 1.0), (22, 1.0), (38, .92), (53, .8), (66, .66))):
        cosas.append(p("CostillaBestia", 0, 0, z, 0, e))
    cosas += [jug(0, 0, 14, 180), p("RocaNieveA", -30, 0, 10, 0), p("PinoNieveB", 36, 0, 30, 0), p("PinoNieveA", -40, 0, 50, 0)]
    plan([dict(n=n, ancho=1920, alto=1200, fov=45, camara=[38, 22, -58], mira=[0, 8, 18], cosas=cosas, extra=extra + aurora(), luz=dict(NOCHE, radio=80), **K)], "Nieve_plan")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    resto = sys.argv[2:]
    if resto and Path(resto[-1]).is_dir():
        F.DE[S] = Path(resto.pop())
    if que == "orillas":
        foto_orillas()
    if que == "fila":
        foto_fila("Nieve_fila", resto[0].split(","), *[float(v) for v in resto[1:3]])
    if que == "pieza":
        F.una(S, resto[0], n=f"Nieve_p_{resto[0]}")
    if que in ("hoja", "todo"):
        hoja()
    if que in ("talud", "todo"):
        foto_talud()
    if que == "lejos":
        foto_lejos()
    if que in ("guarida", "todo"):
        foto_guarida()
    if que in ("campamento", "todo"):
        foto_campamento()
    if que == "bestia":
        foto_bestia()
