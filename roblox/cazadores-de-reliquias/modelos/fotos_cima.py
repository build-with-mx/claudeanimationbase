"""Fotos de la Cima del Dragón Dormido. Uso: fotos_cima.py [pieza Nombre[,Nombre] [tmp] | techo Nombre [tmp] | hoja | escena | entrada | todo] [chica]"""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
F = "Cima"
DONDE = {F: SAL / F}
PASTO = "#5c8f3a"
FICHAS = {}
CHICA = "chica" in sys.argv
LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.7, base=1.0, cielo="#c9d8f5", piso="#59604a")
SOLO2 = ["Grieta", "AlaLuz", "Cristal", "AroPerla"]          # del Dragón: lo que sólo existe en su segunda fase
NOCHE = "#0B1030"


def vivo():
    """El Dragón con un poco de vida (como en su retrato): voltea, entreabre el hocico, alas abiertas, cola en alto."""
    p = {}
    for q, s in (("D", 1), ("I", -1)):
        p[f"Ala{q}1"] = dict(rot=[0, s * 14, s * 4])
        p[f"Ala{q}2"] = dict(rot=[0, s * 14 * .6, s * 4 * .6])
        p[f"Ala{q}3"] = dict(rot=[0, s * 14 * .6, s * 4 * .36])
    p.update({"Cuello2": dict(rot=[0, 8, 0]), "Cuello3": dict(rot=[0, 9, -3]), "Cuello4": dict(rot=[-3, 9, -3]), "Cabeza": dict(rot=[1, 10, -5]), "Mandibula": dict(rot=[-8, 0, 0]),
              "BigoteD1": dict(rot=[0, 0, 8]), "BigoteD2": dict(rot=[-8, -8, 0]), "BigoteI1": dict(rot=[0, 0, 6]), "BigoteI2": dict(rot=[6, 10, 0]),
              "AlaI1": dict(rot=[0, -16, -9]), "AlaD1": dict(rot=[0, 22, 12]), "AlaD2": dict(rot=[0, 8, 6]), "Cola3": dict(rot=[-4, -6, 0]), "Cola4": dict(rot=[-8, -8, 0]), "Cola5": dict(rot=[-10, -10, 0])})
    return p


def plan(fotos, n="Cima_plan"):
    if CHICA:
        for f in fotos:
            f["ancho"], f["alto"] = f["ancho"] // 2, f["alto"] // 2
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    (SAL / f"{n}.json").write_text(json.dumps(dict(modelos={m: str(DONDE.get(m, SAL / m)) for m in usados}, fotos=fotos)))
    subprocess.run(["nice", "-n", "10", "node", str(AQUI / "visor.mjs"), str(SAL / f"{n}.json"), str(SAL), "0", "1"])
    (SAL / f"{n}.json").unlink()


def ficha(modelo):
    if modelo not in FICHAS:
        FICHAS[modelo] = {z["nombre"]: z for z in json.loads(Path(str(DONDE.get(modelo, SAL / modelo)) + ".json").read_text())["piezas"]}
    return FICHAS[modelo]


def caja_de(modelo, p):
    lo, hi = [9e9] * 3, [-9e9] * 3
    for z in ficha(modelo).values():
        if z["nombre"] == p or z["padre"] == p:
            for i in range(3):
                lo[i], hi[i] = min(lo[i], z["centro"][i] - z["tam"][i] / 2), max(hi[i], z["centro"][i] + z["tam"][i] / 2)
    return lo, hi


def pon(modelo, pieza, x, y, z, giro=0, escala=1.0, local=(0, 0, 0)):
    """Una pieza con su origen en (x, y, z) girada `giro` en Y; `local` = corrimiento antes de girar."""
    c = ficha(modelo)[pieza]["centro"]
    q = math.radians(giro)
    px, py, pz = c[0] * escala + local[0], c[1] * escala + local[1], c[2] * escala + local[2]
    return dict(modelo=modelo, solo=pieza, en=[x + px * math.cos(q) + pz * math.sin(q), y + py, z - px * math.sin(q) + pz * math.cos(q)], giro=giro, escala=escala)


def caja(t, en, c, **k):
    return dict(g="caja", t=t, en=en, c=c, **k)


def jugador(x, z, giro=180, y=0):
    return dict(modelo="Jugador", en=[x, y, z], giro=giro)


def una(pieza, giros=(0, 40, 90, 180), lado=560, sube=18, fondo="#2c3550"):
    """Hoja de cuatro vistas de una pieza con el Jugador al lado."""
    lo, hi = caja_de(F, pieza)
    tam = [h - l for l, h in zip(lo, hi)]
    orto = 1.15 * max(tam) + 2
    n = f"Cima_p_{pieza}"
    cy = (lo[1] + hi[1]) / 2
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=[-200 * math.sin(a), cy + 200 * math.tan(math.radians(sube)), -200 * math.cos(a)], mira=[0, cy, 0],
                       cosas=[pon(F, pieza, 0, 0, 0), dict(modelo="Jugador", en=[hi[0] + 3, min(0, lo[1]), 0], giro=180)], fondo=fondo, brillo=.22, brilloU=.9,
                       extra=[caja([400, 1, 400], [0, min(-0.5, lo[1] - 0.5), 0], "#33363c")], luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs)
    l2 = lado // 2 if CHICA else lado
    h = Image.new("RGB", (l2 * 2, l2 * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{n}_{i}.png").convert("RGB"), ((i % 2) * l2, (i // 2) * l2))
        (SAL / f"{n}_{i}.png").unlink()
    h.save(SAL / f"{n}.png")


def techo(piezas, lado=900):
    """Vista desde arriba (para el piso y el lecho)."""
    cosas, x = [], 0
    for p in piezas:
        lo, hi = caja_de(F, p)
        cosas.append(pon(F, p, x - lo[0], 0, 0))
        x += hi[0] - lo[0] + 1
    cosas.append(jugador(x + 2, 0))
    plan([dict(n="Cima_techo", ancho=lado, alto=lado, orto=max(x + 6, 30), camara=[x / 2, 200, -0.5], mira=[x / 2, 0, 0], cosas=cosas, fondo="#2c3550", brillo=.22, brilloU=.9,
               extra=[caja([400, 1, 400], [0, -0.6, 0], "#33363c")], luz=dict(LUZ, radio=x * .7 + 10, desde=[-30, 80, -40]))])


FILAS = [(["LosaCima", "LosaCimaRota", "LosaNube", "LechoDragon", "CajaOfrenda", "EstandarteJade", "FarolPiedra", "Campana", "CampanaMarco", "LeonRoto", "ArceChico"], -150),
         (["PilarDragonRoto", "PilarDragon", "ArceRojo", "MuroJadeA", "MuroJadeB", "Escalinata"], -86),
         (["Pabellon", "PuertaLuna", "Campanario"], -8),
         (["NubeCima", "PuenteCima", "PagodaLejana", "PicoCima"], 120)]


def hoja():
    cosas, sep = [], 4
    anchos = [sum(caja_de(F, p)[1][0] - caja_de(F, p)[0][0] + sep for p in nombres) for nombres, z in FILAS]
    W = max(anchos)
    for (nombres, z), w in zip(FILAS, anchos):
        x = -W / 2 + (W - w) / 2
        for p in nombres:
            lo, hi = caja_de(F, p)
            y = 0.25 if p.startswith("Losa") or p == "LechoDragon" else 9.5 if p == "Campana" else 8 if p == "Escalinata" else 6 if p == "PuenteCima" else 0
            cosas.append(pon(F, p, x - lo[0], y, z, 90 if p == "PuenteCima" and False else 0))
            x += hi[0] - lo[0] + sep
        cosas.append(jugador(-W / 2 - 3 + (W - w) / 2, z))
    plan([dict(n="Cima_hoja", ancho=2600, alto=2100, fov=22, camara=[-10, 300, -560], mira=[0, 12, -30], cosas=cosas, extra=[caja([1200, 1, 1200], [0, -0.5, 0], "#3b3e46")],
               fondo="#2A3140", brillo=.22, brilloU=.9, luz=dict(LUZ, radio=W * .6, desde=[40, 70, -60]))])


# ───────────── la escena ─────────────
def circulo(cx, cy, z, R, paso, c, **k):
    e = []
    for i in range(int(R * 2 / paso)):
        y = -R + paso * (i + 0.5)
        w = 2 * math.floor(math.sqrt(max(0, R * R - y * y)) / paso + 0.5) * paso
        if w > 0:
            e.append(caja([w, paso + .05, 2], [cx, cy + y, z], c, neon=1.0, **k))
    return e


def luna(cx, cy, z, R=62, paso=6):
    """Luna llena de escalones (cajas de luz), con sus mares más oscuros y dos halos."""
    e = circulo(cx, cy, z + 6, R * 1.34, paso * 2, "#5560D8", a=.16) + circulo(cx, cy, z + 3, R * 1.14, paso * 2, "#8F9BFF", a=.22) + circulo(cx, cy, z, R, paso, "#F6E6BE")
    for (dx, dy, rr) in ((-24, 20, 11), (-34, 8, 7), (8, 30, 8), (20, -4, 13), (34, -20, 6), (-10, -30, 9), (-36, -22, 5), (0, 6, 5), (28, 26, 5)):
        for q in circulo(cx + dx * R / 62, cy + dy * R / 62, z - 1.6, rr * R / 62, paso, "#E6D3A6"):
            q["t"][2] = 1
            e.append(q)
    return e


def estrellas(n=150, sem=7):
    import random
    r = random.Random(sem)
    e = []
    for _ in range(n):
        q, h = r.uniform(-80, 80), r.uniform(60, 330)
        a = math.radians(q)
        s = r.choice([1.2, 1.2, 1.6, 2.2])
        e.append(caja([s, s, .5], [520 * math.sin(a), h, 520 * math.cos(a)], r.choice(["#FFFFFF", "#CFE0FF", "#FFE9C0"]), neon=1.0, rot=[0, q, 0]))
    return e


def polar(q, d):
    a = math.radians(q)
    return d * math.sin(a), d * math.cos(a)


MED = 82.0      # del centro al eje del muro


def escena(n="Cima_escena", camara=(-56, 19, -84), mira=(4, 16, 30), fov=50, dragon=True, luna_=True):
    cosas, extra, focos = [], [], []
    extra.append(caja([180, 1, 180], [0, -0.8, 0], "#39463F", r=.95))                   # bajo las losas
    extra.append(caja([1400, 1, 1400], [0, -26, 0], "#4A4F8C", r=1))                    # el fondo del mar de nubes
    if luna_:      # la luna queda en la línea cámara → hueco de la puerta (un poco arriba de su centro)
        t = (340 - camara[2]) / (MED - camara[2])
        extra += luna(camara[0] + (-20 - camara[0]) * t, camara[1] + (28 - camara[1]) * t, 340, 135)
    else:
        extra += luna(0, 40, 340, 86)
    extra += estrellas()
    for k in range(24):                                 # el cielo: más claro y violeta hacia el horizonte
        q = -172.5 + k * 15
        a = math.radians(q)
        for i, c in enumerate(("#3A3F92", "#2E327E", "#24286A", "#1B1F57", "#141845", "#0E1236")):
            extra.append(caja([172, 34.2, 2], [640 * math.sin(a), -30 + 34 * i, 640 * math.cos(a)], c, neon=1.0, rot=[0, q, 0]))
    # piso
    for i in range(-5, 5):
        for j in range(-5, 5):
            x, z = i * 16 + 8, j * 16 + 8
            if abs(x) < 24 and abs(z) < 24:
                continue
            k = (i * 7 + j * 13) % 11
            cosas.append(pon(F, "LosaNube" if k == 4 else "LosaCimaRota" if k in (0, 7) else "LosaCima", x, 0.25, z, 90 * ((i + 2 * j) % 4)))
    extra.append(caja([48, .5, 48], [0, -0.02, 0], "#6F837B", r=.9))
    cosas.append(pon(F, "LechoDragon", 0, 0.25, 0))
    # fondo (+Z): puerta de luna entre dos paños por lado
    cosas.append(pon(F, "PuertaLuna", 0, 0, MED - 2))
    for x, t in ((-42, "MuroJadeA"), (-74, "MuroJadeB"), (42, "MuroJadeA"), (74, "MuroJadeA")):
        cosas.append(pon(F, t, x, 0, MED))
    # lados
    for s in (-1, 1):
        for k, z in enumerate((-48, -16, 16, 48)):
            t = "MuroJadeB" if (k == 1 and s > 0) or (k == 2 and s < 0) else "MuroJadeA"
            if s < 0 and k == 1:
                cosas.append(pon(F, "Escalinata", -MED - 8, 0, z, -90))
                continue
            cosas.append(pon(F, t, s * MED, 0, z, 90 * s))
    for sx, g in ((-1, 0), (1, 270)):
        cosas.append(pon(F, "Pabellon", sx * (MED - 6), 0, MED - 6, g))
        cosas.append(pon(F, "Pabellon", sx * (MED - 6), 0, -(MED - 6), 90 if sx < 0 else 180))
        focos.append(dict(en=[sx * (MED - 6), 12, MED - 6], c="#FFB347", f=120, r=40))
    # campanas
    for x, z, g in ((-52, 30, 35), (54, 26, -35)):
        cosas.append(pon(F, "CampanaMarco", x, 0, z, g))
        cosas.append(pon(F, "Campana", x, 11, z, g))
    for x, z, t, g in ((-30, 50, "PilarDragon", 0), (32, 52, "PilarDragon", 0), (-60, -6, "PilarDragonRoto", 90), (60, -14, "PilarDragon", 0)):
        cosas.append(pon(F, t, x, 0, z, g))
        if t == "PilarDragon":
            focos.append(dict(en=[x, 28, z - 2], c="#FFB347", f=110, r=36))
    for x, z, t, g in ((-64, 60, "ArceRojo", 20), (62, 62, "ArceRojo", 200), (-70, 14, "ArceChico", 0), (68, 40, "ArceChico", 90), (26, 70, "ArceChico", 30)):
        cosas.append(pon(F, t, x, 0, z, g))
    for x, z in ((-22, 70), (22, 70), (-72, 34), (72, 6), (-44, 4)):
        cosas.append(pon(F, "FarolPiedra", x, 0, z))
        focos.append(dict(en=[x, 7, z - 2], c="#FFB347", f=60, r=20))
    cosas += [pon(F, "LeonRoto", -36, 0, 66, 10), pon(F, "LeonRoto", 38, 0, 66, -10), pon(F, "EstandarteJade", -14, 0, 72, 0), pon(F, "EstandarteJade", 15, 0, 72, 0),
              pon(F, "CajaOfrenda", -18, 0, 60, 10), pon(F, "EstandarteJade", -76, 0, -20, 90)]
    focos += [dict(en=[-16, 30, MED - 12], c="#FFB347", f=120, r=40), dict(en=[16, 30, MED - 12], c="#FFB347", f=120, r=40)]
    # afuera
    for q, d, y, g, e in ((-50, 200, -40, 20, 1.5), (40, 210, -38, 200, 1.6), (-24, 290, -30, 90, 1.9), (72, 180, -44, 0, 1.3), (-82, 180, -42, 140, 1.3), (-4, 300, -70, 270, 1.6)):
        x, z = polar(q, d)
        cosas.append(pon(F, "PicoCima", x, y, z, g, e))
    for q, d, y in ((-37, 175, -26), (25, 165, -30), (58, 195, -20), (-66, 185, -28)):
        x, z = polar(q, d)
        cosas.append(pon(F, "PagodaLejana", x, y, z, 0, 1.2))
    k = 0
    for d, y0, e in ((112, -13, 1.0), (140, -9, 1.3), (175, -4, 1.7), (215, 2, 2.2), (265, 8, 2.8)):
        for q in range(-104, 105, int(2100 / d * e)):
            x, z = polar(q + (k % 2) * 5, d)
            cosas.append(pon(F, "NubeCima", x, y0 - (k % 3) * 3, z, (k * 77) % 360, e))
            k += 1
    x, z = polar(-44, 150)
    cosas.append(pon(F, "PuenteCima", x, 2, z, 60, 1.3))
    if dragon:
        cosas.append(dict(modelo="JefeDragon", en=[0, 0, 4], giro=0, sin=SOLO2, pose=vivo()))
    cosas.append(jugador(-22, -34, 150))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=focos, fondo=NOCHE, brillo=.34, brilloU=.86, niebla=["#2A2F66", 260, 1500],
               ambiente=.4, luz=dict(LUZ, radio=120, desde=[-45, 100, -50], fuerza=2.1, base=.85, cielo="#9fb0f0", piso="#3a3a5c", contraF=.9, sol="#dfe8ff", contra="#ffc890", contraDesde=[20, 30, 80]))])


def entrada(n="Cima_entrada", camara=(-24, 11, -64), mira=(1, 14, 2), fov=48):
    cosas, extra = [], [caja([900, 1, 900], [0, -0.5, 0], PASTO)]
    cosas.append(pon(F, "Campanario", 0, 0, 0))
    cosas.append(pon(F, "Campana", 0, 15, 0.25))
    try:
        for p, x, z, g in (("ArbolA", -44, 30, 0), ("ArbolB", 42, 24, 40), ("MataB", -26, -22, 0), ("MataA", 26, -24, 0), ("Helecho", -18, -26, 0), ("PastoA", 12, -30, 0), ("PastoB", -24, 2, 0), ("FlorA", 20, -8, 0),
                           ("Palmera", 34, 44, 0), ("ArbolA", 60, -10, 90), ("Helecho", 22, 12, 0)):
            c = ficha("Plantas")[p]["centro"]
            cosas.append(dict(modelo="Plantas", solo=p, en=[x + c[0], c[1], z + c[2]], giro=0))
        for p, x, z, g in (("MuroB", -46, 6, 0), ("Obelisco", 44, -4, 0)):
            c = ficha("Ruinas")[p]["centro"]
            cosas.append(dict(modelo="Ruinas", solo=p, en=[x + c[0], c[1], z + c[2]], giro=0))
        for k, (p, x) in enumerate((("RiscoCara", -88), ("RiscoA", -42), ("RiscoB", 2), ("RiscoC", 46), ("RiscoAlto", 90))):
            c = ficha("Riscos")[p]["centro"]
            cosas.append(dict(modelo="Riscos", solo=p, en=[x + c[0] * 3, c[1] * 3, 120 + c[2] * 3], giro=0, escala=3))
    except Exception as e:
        print("sin adornos:", e)
        cosas = [c for c in cosas if c["modelo"] == F]
    cosas.append(jugador(-3, -24, 190))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=[], fondo="#2F66C8", brillo=.3, brilloU=.86,
               niebla=["#3a6cc0", 140, 460], luz=dict(LUZ, radio=70, desde=[-50, 80, -70], fuerza=2.6, base=.95))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if "tmp" in sys.argv:
        DONDE[F] = SAL / "Cima_tmp" / F
    if que == "pieza":
        for p in sys.argv[2].split(","):
            una(p)
    if que == "techo":
        techo(sys.argv[2].split(","))
    if que in ("hoja", "todo"):
        hoja()
    if que in ("escena", "todo"):
        escena()
    if que in ("entrada", "todo"):
        entrada()
    if que == "vacia":
        escena("Cima_p_vacia", dragon=False)
    if que == "cerca":
        escena("Cima_p_cerca1", (-30, 9, 20), (-52, 9, 40), 55)
        escena("Cima_p_cerca2", (10, 10, 30), (0, 14, 80), 55)
    if que == "camaras":
        escena("Cima_p_cam1", (-56, 19, -84), (4, 15, 30), 50)
        escena("Cima_p_cam2", (-30, 15, -78), (6, 17, 40), 55)
    if que == "alta":
        escena("Cima_p_alta", (-10, 120, -150), (0, 0, 20), 50)
