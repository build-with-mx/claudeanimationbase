"""Fotos de la selva. Uso: fotos_selva.py [prueba|lejos|pieza Nombre|cerca A,B,C|hoja|talud|escena|todo]   (SELVA_TMP=1 lee sal/Selva_tmp)"""
import math, os, random, sys
from pathlib import Path
import fotos_naturaleza as F
from fotos_naturaleza import plan, pon, ficha, caja, jugador, fila, SAL, CIELO, LUZ
from PIL import Image

S, PL = "Selva", "Plantas"
if os.environ.get("SELVA_TMP"):
    F.DE[S] = SAL / "Selva_tmp"
PASTO, PARED, AGUA = "#5d7d2c", "#6a4526", "#2f8fb0"
TALUDES = ["TaludA", "TaludB", "TaludC"]


def loma(x0, z0, x1, z1, y, r, alto=2, base=None, lados="NSEO", roca=False):
    """Una meseta de caja de (x0, z0) a (x1, z1) con la tapa en y, forrada de taludes. Regresa (cosas, extra)."""
    base = y - alto if base is None else base
    cosas, extra = [], [caja([x1 - x0, y - base + 4, z1 - z0], [(x0 + x1) / 2, (y + base - 4) / 2, (z0 + z1) / 2], PASTO)]
    extra.append(caja([x1 - x0 - .1, y - base + 3.9, z1 - z0 - .1], [(x0 + x1) / 2, (y + base - 4) / 2 - .06, (z0 + z1) / 2], PARED))

    def tramo(a0, a1, f):
        a = a0
        while a < a1 - 0.01:
            if roca and a1 - a >= 8:
                f(r.choice(["TaludRocaA", "TaludRocaB"]), a + 4)
                a += 8
            elif roca:
                f("TaludRocaC", a + 2)
                a += 4
            elif a1 - a >= 8:
                f(r.choice(TALUDES), a + 4)
                a += 8
            else:
                f("TaludD", a + 2)
                a += 4
    yy = y - (4 if roca else 2)
    if "S" in lados:
        tramo(x0, x1, lambda p, a: cosas.append(pon(S, p, a, yy, z0, 0)))
    if "N" in lados:
        tramo(x0, x1, lambda p, a: cosas.append(pon(S, p, a, yy, z1, 180)))
    if "E" in lados:
        tramo(z0, z1, lambda p, a: cosas.append(pon(S, p, x1, yy, a, 90)))
    if "O" in lados:
        tramo(z0, z1, lambda p, a: cosas.append(pon(S, p, x0, yy, a, -90)))
    return cosas, extra


def camara_juego(x, z, mira_yaw=0, atras=13, alto=8, baja=20, y=0):
    """La cámara del juego: `atras` studs detrás del jugador, `alto` arriba, mirando `baja` grados hacia abajo."""
    q = math.radians(mira_yaw)
    dx, dz = math.sin(q), math.cos(q)
    cam = [x - dx * atras, y + alto, z - dz * atras]
    d = 40
    return cam, [cam[0] + dx * d, cam[1] - math.tan(math.radians(baja)) * d, cam[2] + dz * d]


def prueba(n="Selva_prueba", lejos=False):
    """Los siete taludes en una loma, de cerca (10 studs) o de lejos (60)."""
    r = random.Random(3)
    cosas, extra = [], [caja([400, 1, 400], [0, -0.5, 0], PASTO)]
    x = -24
    for p in ("TaludA", "TaludB", "TaludC", "TaludD", "TaludA", "TaludC", "TaludB"):
        w = 4 if p == "TaludD" else 8
        cosas.append(pon(S, p, x + w / 2, 0, 0, 0))
        x += w
    x1 = x
    for a in range(0, 16, 8):
        cosas.append(pon(S, TALUDES[a // 8], x1, 0, a + 4, 90))
    extra += [caja([x1 + 24, 2, 40], [(x1 - 24) / 2, 1, 20], PASTO)]
    x = -24
    for p in ("TaludRocaA", "TaludRocaB", "TaludRocaC", "TaludRocaA"):
        w = 4 if p == "TaludRocaC" else 8
        cosas.append(pon(S, p, x + w / 2, 2, 16, 0))
        x += w
    cosas.append(pon(S, "TaludRocaB", x, 2, 20, 90))
    extra += [caja([x + 24, 4, 30], [(x - 24) / 2, 4, 31], PASTO)]
    for a in range(int(x), int(x1), 8):
        cosas.append(pon(S, r.choice(TALUDES), a + 4, 2, 16, 0))
        extra += [caja([8, 2, 24], [a + 4, 3, 28], PASTO)]
    cosas.append(jugador(-15, -5))
    if lejos:
        cam, mira = [0, 14, -58], [4, 2, 6]
        fov = 40
    else:
        cam, mira = camara_juego(-8, -7, 25)
        fov = 70
    plan([dict(n=n, ancho=1800, alto=1100, fov=fov, camara=cam, mira=mira, cosas=cosas, extra=extra, fondo=CIELO, brillo=.2, brilloU=.9,
               luz=dict(LUZ, radio=60, desde=[-30, 60, -50]))])


def cerca(n, nombres, dist=None, alto=None, sep=1.5, mira_y=None, giro=0, ancho=2000, alto_px=900):
    c, x = fila(S, nombres, 0, 4, sep)
    h = max(ficha(S)[p]["tam"][1] for p in nombres)
    dist = dist or max(x * 0.88, h * 2.4) + 3
    for q in c:
        q["giro"] = giro
    plan([dict(n=n, ancho=ancho, alto=alto_px, fov=30, camara=[-x / 2 - 2, alto or (h * .5 + dist * .22), -dist], mira=[-x / 2 - 2, mira_y or h * .42, 0], cosas=c + [jugador(-1, 0)], extra=[caja([400, 1, 400], [0, -0.5, 0], PASTO)],
               fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(LUZ, radio=max(20, x * .7), desde=[30, 60, -50]))])


def frente_taludes(n="Selva_t_cerca"):
    """Las siete piezas de frente, sin perspectiva, para revisar pixel por pixel; arriba las de roca."""
    cosas, extra = [], [caja([400, 1, 400], [0, -0.5, 0], PASTO)]
    x = 0
    for p in ("TaludA", "TaludB", "TaludC", "TaludD"):
        w = 4 if p == "TaludD" else 8
        cosas.append(pon(S, p, -(x + w / 2), 0, 0, 0))
        x += w
    extra.append(caja([x, 2, 6], [-x / 2, 1, 3], PASTO))
    x2 = 0
    for p in ("TaludRocaA", "TaludRocaB", "TaludRocaC"):
        w = 4 if p == "TaludRocaC" else 8
        cosas.append(pon(S, p, -(x2 + w / 2), 2.6, 1, 0))
        x2 += w
    extra.append(caja([x2, 4, 5], [-x2 / 2, 4.6, 3.5], PASTO))
    plan([dict(n=n, ancho=2000, alto=560, orto=7.8, camara=[-14, 16, -60], mira=[-14, 3.3, 0], cosas=cosas, extra=extra, fondo=CIELO, brillo=.2, brilloU=.9,
               luz=dict(LUZ, radio=30, desde=[-30, 60, -50]))])


def jug(x, y, z, giro=180):
    j = jugador(x, z, giro)
    j["en"][1] = y
    return j


def hoja(n="Selva_hoja"):
    """Todas las piezas en cuatro filas, cada fila con su Jugador para medir."""
    filas = [(["TaludA", "TaludB", "TaludC", "TaludD", "TaludRocaA", "TaludRocaB", "TaludRocaC", "Junco", "Nenufar", "PiedraRio", "Huella"], -64),
             (["Barricada", "Reja", "Empalizada", "Alambique", "Carreta", "TroncoCaido", "PlazaRunas", "EsfingeChica"], -36),
             (["Platanera", "HongoGigante", "Toldo", "Costillar", "CraneoBestia"], -2),
             (["Urna", "MataFlor", "HongoMedio", "HojaGigante", "Bambu", "ArbolMuerto", "Atalaya"], 60)]
    cosas, W = [], 0
    anchos = []
    for nombres, z in filas:
        c, x = fila(S, nombres, z, 6, 2.2)
        anchos.append(x)
        W = max(W, x)
    for (nombres, z), x in zip(filas, anchos):
        c, _ = fila(S, nombres, z, 6 + (W - x) / 2, 2.2)
        cosas += c + [jugador(-(2 + (W - x) / 2), z)]
    plan([dict(n=n, ancho=2800, alto=1750, fov=24, camara=[-W / 2 - 1, 92, -232], mira=[-W / 2 - 1, 7, -6], cosas=cosas, extra=[caja([600, 1, 600], [-W / 2, -0.5, 0], PASTO)],
               fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(LUZ, radio=95, desde=[40, 80, -70]))])


def plantitas(r, x0, z0, x1, z1, y, n, nombres=("PastoA", "PastoB", "PastoC", "FlorA", "FlorB", "Trebol", "PastoA", "PastoB")):
    return [pon(PL, r.choice(nombres), r.uniform(x0, x1), y, r.uniform(z0, z1), r.choice([0, 90, 180, -90])) for _ in range(n)]


def rio(x0, z0, x1, z1):
    """Agua a ras de y = 0 con su orilla de tierra mojada."""
    return [caja([x1 - x0 + 1.2, .08, z1 - z0 + 1.2], [(x0 + x1) / 2, 0.0, (z0 + z1) / 2], "#4a3a22"), caja([x1 - x0, .1, z1 - z0], [(x0 + x1) / 2, 0.02, (z0 + z1) / 2], AGUA),
            caja([x1 - x0 - 3, .1, z1 - z0 - 3], [(x0 + x1) / 2, 0.03, (z0 + z1) / 2], "#3fa6c4")]


def foto_talud(n="Selva_talud"):
    """Loma de tres escalones hecha con los taludes, con esquinas; pasto y plantas arriba, un pedazo de río y el Jugador. Cámara del juego."""
    r = random.Random(11)
    cosas, extra = [], [caja([500, 1, 500], [0, -0.5, 0], PASTO)]
    for (x0, z0, x1, z1, y) in ((-28, 6, 12, 60, 2), (-20, 12, 4, 60, 4), (-12, 18, -4, 60, 6)):
        c, e = loma(x0, z0, x1, z1, y, r, lados="SEO")
        cosas += c
        extra += e
    cosas += plantitas(r, -27, 7, 11, 11, 2, 14) + plantitas(r, -19, 13, 3, 17, 4, 10) + plantitas(r, -11, 19, -5, 30, 6, 8) + plantitas(r, 5, 13, 11, 40, 2, 8) + plantitas(r, -27, 13, -21, 40, 2, 8)
    cosas += [pon(PL, "ArbolA", -8, 6, 30, 20), pon(PL, "MataA", -6, 6, 21), pon(PL, "Helecho", -10, 6, 24), pon(PL, "MataB", -17, 4, 14.5), pon(PL, "Helecho", 1, 4, 15), pon(PL, "Palmera", 8, 2, 26),
              pon(PL, "Tocon", -24, 2, 9), pon(PL, "Hongo", -2, 4, 13.5), pon(S, "MataFlor", 7, 2, 16, 30), pon(S, "HojaGigante", -25, 2, 22, 0), pon(PL, "ArbolB", -24, 2, 36, 0)]
    # un pedazo de río al pie de la loma
    extra += rio(-40, -5, -5, 4.2)
    cosas += [pon(S, "Junco", -8, 0, 4.4, 0), pon(S, "Junco", -19, 0, 4.6, 90), pon(S, "Junco", -29, 0, 4.4, 180), pon(S, "Junco", -4.4, 0, 1, 90),
              pon(S, "Nenufar", -9, 0.05, 0, 0), pon(S, "Nenufar", -16, 0.05, -2.2, 90), pon(S, "Nenufar", -22, 0.05, 1.6, 180), pon(S, "PiedraRio", -14, -0.85, 2.2, 20), pon(S, "PiedraRio", -26, -0.85, -2, 200)]
    cosas += plantitas(r, -3, -8, 30, 5, 0, 12) + [jug(1, 0, -4, 180)]
    cam, mira = camara_juego(1, -4, -8)
    plan([dict(n=n, ancho=1920, alto=1080, fov=70, camara=cam, mira=mira, cosas=cosas, extra=extra, fondo=CIELO, brillo=.2, brilloU=.9, luz=dict(LUZ, radio=60, desde=[-30, 60, -50]))])


def escena(n="Selva_escena", camara=None, mira=None, fov=55):
    """Claro del bosque con campamento de bandidos."""
    r = random.Random(5)
    cosas, extra = [], [caja([600, 1, 600], [0, -0.5, 0], PASTO), caja([44, .06, 40], [0, 0.0, 14], "#7a6a3a"), caja([30, .06, 28], [1, 0.01, 13], "#8a7440")]
    # lomas al fondo y a los lados
    for (x0, z0, x1, z1, y, lados) in ((-70, 46, 70, 110, 2, "SEO"), (-58, 54, 30, 110, 4, "SEO"), (-40, 62, 10, 110, 6, "SEO"), (-84, -10, -34, 44, 2, "ESN"), (-84, -2, -42, 44, 4, "ESN"), (-84, 6, -50, 44, 6, "ESN"), (44, 10, 84, 44, 6, "OSN")):
        c, e = loma(x0, z0, x1, z1, y, r, lados=lados)
        cosas += c
        extra += e
    c, e = loma(36, 2, 84, 44, 4, r, alto=4, lados="OSN", roca=True)
    cosas += c
    extra += e
    # empalizada en arco, con hueco de entrada
    for k in range(-5, 6):
        if k in (0,):
            continue
        a = math.radians(k * 13)
        cosas.append(pon(S, "Empalizada", 36 * math.sin(a) * 1.0, 0, 6 + 36 * math.cos(a), 180 + k * 13))
    cosas += [pon(S, "Atalaya", -19, 0, 26, 160), pon(S, "Carreta", 14, 0, 4, 35), pon(S, "Toldo", 12, 0, 24, 200), pon(S, "Barricada", -9, 0, -6, 10), pon(S, "Barricada", 6, 0, -9, -12),
              pon(S, "Alambique", -3, 0, 30, 180), pon(S, "TroncoCaido", -24, 0, -2, 25), pon(S, "Urna", 27, 0, -3, -20), pon(S, "Huella", -2, 0.02, -20, 90), pon(S, "Huella", -1, 0.02, -29, 90)]
    cosas += [pon(S, "Platanera", -29, 0, 6, 0), pon(S, "Platanera", 30, 0, 12, 120), pon(S, "Platanera", -39, 2, 30, 200), pon(S, "Platanera", 38, 0, -8, 60), pon(S, "Platanera", -6, 2, 52, 40),
              pon(S, "Bambu", 34, 0, 34, 0), pon(S, "Bambu", 30, 0, 39, 90), pon(S, "Bambu", -36, 0, -14, 0), pon(S, "Bambu", 24, 2, 50, 200), pon(S, "HojaGigante", -28, 0, -10, 0), pon(S, "HojaGigante", 22, 0, -12, 90),
              pon(S, "HojaGigante", -30, 0, 22, 180), pon(S, "MataFlor", -39, 2, 3, 0), pon(S, "MataFlor", 42, 0, 0, 90), pon(S, "MataFlor", 16, 2, 49, 0), pon(S, "HongoGigante", -60, 6, 22, 0), pon(S, "HongoMedio", -46, 4, 10, 0), pon(S, "HojaGigante", 40, 4, 8, 0), pon(S, "MataFlor", 47, 6, 16, 0), pon(S, "Platanera", 42, 4, 30, 30), pon(S, "HongoMedio", -30, 0, -20, 0),
              pon(S, "ArbolMuerto", 58, 6, 26, 0), pon(S, "CraneoBestia", 44, 0, -22, -50)]
    arb = ["ArbolA", "ArbolB", "ArbolC", "Palmera", "ArbolA", "ArbolB"]
    for x, y, z in ((-52, 4, 60, ), (-34, 6, 70), (-14, 6, 68), (4, 6, 72), (22, 4, 62), (42, 2, 58), (60, 2, 52), (-66, 6, 12), (-72, 6, 36), (-60, 0, -22), (72, 6, 36), (70, 6, 14), (-24, 6, 84), (-2, 6, 90), (-46, 6, 86),
                    (40, 4, 80), (58, 2, 76), (-78, 2, 60), (78, 2, 60), (-56, 0, -30), (56, 0, -34)):
        cosas.append(pon(PL, r.choice(arb), x, y, z, r.choice([0, 90, 180, -90])))
    cosas += plantitas(r, -32, -34, 34, 44, 0, 50) + plantitas(r, -41, -9, -35, 43, 2, 8) + plantitas(r, -49, -1, -43, 43, 4, 8) + plantitas(r, 37, 3, 43, 43, 4, 8) + plantitas(r, -56, 48, 28, 53, 2, 14) + plantitas(r, -56, 56, 8, 61, 4, 10) + [pon(PL, "Helecho", x, y, z) for x, y, z in ((-38, 2, 18), (33, 0, 20), (-20, 2, 49), (8, 2, 48), (-47, 4, 20))]
    cosas += [jug(-3, 0, -14, 180)]
    plan([dict(n=n, ancho=1920, alto=1200, fov=fov, camara=camara or [-6, 17, -52], mira=mira or [0, 7, 20], cosas=cosas, extra=extra, fondo=CIELO, brillo=.2, brilloU=.9,
               luz=dict(LUZ, radio=95, desde=[-50, 80, -60]))])



if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que == "prueba":
        prueba()
    if que == "tcerca":
        frente_taludes()
    if que == "lejos":
        prueba("Selva_lejos", True)
    if que == "pieza":
        F.una(S, sys.argv[2], n=f"Selva_p_{sys.argv[2]}")
    if que == "cerca":
        cerca(sys.argv[2], sys.argv[3].split(","), *[float(v) for v in sys.argv[4:8]])
    if que in ("hoja", "todo"):
        hoja()
    if que in ("talud", "todo"):
        foto_talud()
    if que in ("escena", "todo"):
        escena()
