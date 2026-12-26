"""Fotos del Atrio del Cielo Olvidado. Uso: fotos_atrio.py [pieza Nombre[,Nombre] [tmp] | techo Nombre[,Nombre] [tmp] | hoja | escena | eclipse | entrada | entrada2 | todo] [chica]"""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
import fotos_dios as FD
from fotos_cima import plan, ficha, caja_de, pon, caja, jugador, circulo, polar, DONDE, SAL, CHICA

F = "Atrio"
LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.4, base=1.0, cielo="#c9d8f5", piso="#59604a")
ORDEN = ("Piedra", "Alba", "Faraon", "Automata", "Guerra", "Fenix", "Leviatan", "Dragon")
COLOR = dict(Piedra="#2BF0E0", Alba="#FFE9A0", Faraon="#FFB629", Automata="#FF8A1E", Guerra="#FF4A3A", Fenix="#FF6A14", Leviatan="#3FA8FF", Dragon="#6BFFB8")
VIOLETA = {"#FFF2B8": "#B26BFF", "#7FE8FF": "#C79BFF"}
MED = 80.0


def una(pieza, giros=(0, 40, 90, 180), lado=560, sube=18, fondo="#2c3550"):
    """Hoja de cuatro vistas de una pieza con el Jugador al lado."""
    lo, hi = caja_de(F, pieza)
    tam = [h - l for l, h in zip(lo, hi)]
    orto = 1.15 * max(tam) + 2
    n = f"Atrio_p_{pieza}"
    cy = (lo[1] + hi[1]) / 2
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=[-200 * math.sin(a), cy + 200 * math.tan(math.radians(sube)), -200 * math.cos(a)], mira=[0, cy, 0],
                       cosas=[pon(F, pieza, 0, 0, 0), dict(modelo="Jugador", en=[hi[0] + 3, min(0, lo[1]), 0], giro=180)], fondo=fondo, brillo=.22, brilloU=.9,
                       extra=[caja([400, 1, 400], [0, min(-0.5, lo[1] - 0.5), 0], "#33363c")], luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs, "Atrio_plan")
    l2 = lado // 2 if CHICA else lado
    h = Image.new("RGB", (l2 * 2, l2 * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{n}_{i}.png").convert("RGB"), ((i % 2) * l2, (i // 2) * l2))
        (SAL / f"{n}_{i}.png").unlink()
    h.save(SAL / f"{n}.png")


def techo(piezas, lado=900):
    """Vista desde arriba (para el piso)."""
    cosas, x = [], 0
    for p in piezas:
        lo, hi = caja_de(F, p)
        cosas.append(pon(F, p, x - lo[0], 0.25 if hi[1] < 1 else 0, 0))
        x += hi[0] - lo[0] + 1
    cosas.append(jugador(x + 2, 0))
    plan([dict(n="Atrio_p_techo", ancho=lado, alto=lado, orto=max(x + 6, 30), camara=[x / 2, 200, -0.5], mira=[x / 2, 0, 0], cosas=cosas, fondo="#2c3550", brillo=.22, brilloU=.9,
               extra=[caja([400, 1, 400], [0, -0.6, 0], "#33363c")], luz=dict(LUZ, radio=x * .7 + 10, desde=[-30, 80, -40]))], "Atrio_plan")


FILAS = [(["LosaNoche", "LosaEstrella", "LosaNocheRota", "Junta", "SelloSol"] + ["Emblema" + n for n in ORDEN] + ["Pedestal", "BraseroCielo", "EscalonSellos"], -190),
         (["BarandalCielo", "BarandalRoto", "ColumnaCieloRota", "ColumnaCielo", "ManoCaida", "CaraCaida", "ArcoRegreso", "EsquinaCielo"], -120),
         (["Trono", "DiscoSellos", "PuertaSellos"], -40),
         (["NubeOro", "EscaleraCielo", "TemploCielo", "IslaCielo"], 90)]


def hoja():
    cosas, sep = [], 4
    anchos = [sum(caja_de(F, p)[1][0] - caja_de(F, p)[0][0] + sep for p in nombres) for nombres, z in FILAS]
    W = max(anchos)
    for (nombres, z), w in zip(FILAS, anchos):
        x = -W / 2 + (W - w) / 2
        for p in nombres:
            lo, hi = caja_de(F, p)
            y = 0.25 if hi[1] < 1 and lo[1] < 0 else 2.5 if p.startswith("Emblema") else 14 if p == "DiscoSellos" else 0
            cosas.append(pon(F, p, x - lo[0], y, z))
            x += hi[0] - lo[0] + sep
        cosas.append(jugador(-W / 2 - 3 + (W - w) / 2, z))
    plan([dict(n="Atrio_hoja", ancho=2600, alto=2100, fov=22, camara=[-10, 320, -600], mira=[0, 12, -40], cosas=cosas, extra=[caja([1400, 1, 1400], [0, -0.5, 0], "#3b3e46")],
               fondo="#2A3140", brillo=.2, brilloU=.9, luz=dict(LUZ, radio=W * .6, desde=[40, 70, -60], fuerza=2.2))], "Atrio_plan")


# ───────────── la escena ─────────────
def cielo(extra, tonos, d=640, y0=-120, alto=62):
    for k in range(24):
        q = -172.5 + k * 15
        a = math.radians(q)
        for i, col in enumerate(tonos):
            extra.append(caja([172, alto + .2, 2], [d * math.sin(a), y0 + alto * i, d * math.cos(a)], col, neon=1.0, rot=[0, q, 0]))


def escena(n="Atrio_escena", noche=False, camara=(-10, 9.5, -60), mira=(0, 15, 30), fov=58, dios=True, jug=(-4, -38)):
    cosas, extra, focos = [], [], []
    lu = VIOLETA if noche else None

    def P(pieza, x, y, z, giro=0, escala=1.0):
        d = pon(F, pieza, x, y, z, giro, escala)
        if lu:
            d["luces"] = lu
        cosas.append(d)
    extra.append(caja([164, 1, 164], [0, -0.8, 0], "#2A3350" if not noche else "#141a30", r=.95))
    if noche:
        cielo(extra, ("#3B2A78", "#31226A", "#23175A", "#170F40"), y0=-150, alto=50)
        import random
        r = random.Random(5)
        for _ in range(170):
            q, h = r.uniform(-85, 85), r.uniform(20, 330)
            a = math.radians(q)
            s = r.choice([1.2, 1.2, 1.6, 2.4])
            extra.append(caja([s, s, .5], [520 * math.sin(a), h, 520 * math.cos(a)], r.choice(["#FFFFFF", "#E0CFFF", "#C9B0FF"]), neon=1.0, rot=[0, q, 0]))
        # el eclipse: disco negro con corona violeta, detrás del hueco del trono
        extra += circulo(0, 62, 430, 78, 6, "#B26BFF", a=.35) + circulo(0, 62, 428, 64, 4, "#E9D6FF") + circulo(0, 62, 425, 57, 4, "#07040F")
    else:
        cielo(extra, ("#F3DDB4", "#DDDCC8", "#B9D6E6", "#9CCAEC"), y0=-150, alto=50)
        extra += circulo(0, 62, 430, 84, 6, "#FFF6D0", a=.3) + circulo(0, 62, 428, 58, 4, "#FFFFFF")
    # piso
    for i in range(-5, 5):
        for j in range(-5, 5):
            x, z = i * 16 + 8, j * 16 + 8
            if abs(x) < 24 and abs(z) < 24:
                continue
            k = (i * 7 + j * 13) % 11
            P("LosaEstrella" if k in (4, 9) else "LosaNocheRota" if k in (0,) else "LosaNoche", x, 0.25, z, 90 * ((i + 2 * j) % 4))
    P("SelloSol", 0, 0.25, 0)
    for z in (-72, -56, -40, -32, 32, 40, 56, 72):
        P("Junta", 0, 0.27, z)
    # el trono al fondo (+Z) y el arco de regreso enfrente (−Z)
    P("Trono", 0, 0, MED - 8)
    P("ArcoRegreso", 0, 0, -MED + 4, 180)
    for s in (-1, 1):
        P("BraseroCielo", s * 25, 0, MED - 20)
        P("BraseroCielo", s * 16, 0, -MED + 10)
        focos.append(dict(en=[s * 25, 9, MED - 20], c="#B26BFF" if noche else "#FFE9A0", f=70, r=26))
    # orillas
    for s in (-1, 1):
        for k, z in enumerate((-54, -22, 10, 42)):
            P("BarandalRoto" if (k == 1 and s > 0) else "BarandalCielo", s * (MED - 2), 0, z + 6, 90 * s)
        for x in (-54, 54):
            P("BarandalCielo", x, 0, -MED + 2, 180)
        P("BarandalCielo" if s < 0 else "BarandalRoto", s * 48, 0, MED - 2, 0)
        for sz in (-1, 1):
            P("EsquinaCielo", s * (MED - 6), 0, sz * (MED - 6))
            focos.append(dict(en=[s * (MED - 6), 30, sz * (MED - 6)], c="#B26BFF" if noche else "#FFE9A0", f=110, r=40))
    # columnas y pedestales
    for x, z, t in ((-44, 24, "ColumnaCielo"), (44, 24, "ColumnaCielo"), (-44, -24, "ColumnaCieloRota"), (44, -24, "ColumnaCielo")):
        P(t, x, 0, z)
    lugares = [(-62, -30, 90), (-62, 2, 90), (-62, 34, 90), (-40, 64, 150), (40, 64, 210), (62, 34, 270), (62, 2, 270), (62, -30, 270)]
    for nme, (x, z, g) in zip(ORDEN, lugares):
        P("Pedestal", x, 0, z, g)
        q = math.radians(g)
        ex, ez = x - 2.75 * math.sin(q), z - 2.75 * math.cos(q)
        P("Emblema" + nme, ex, 4.5, ez, g)
        focos.append(dict(en=[x - 5.5 * math.sin(q), 4.5, z - 5.5 * math.cos(q)], c=COLOR[nme], f=26, r=9))
        extra.append(caja([4.6, 4.6, .15], [x - 2.7 * math.sin(q), 4.5, z - 2.7 * math.cos(q)], COLOR[nme], neon=.9, rot=[0, g, 0]))
    P("CaraCaida", -48, 0, 50, -25)
    P("ManoCaida", 50, 0, 50, 20)
    # afuera
    for q, d, y, g, e, t in ((-52, 170, -20, 20, 1.0, "IslaCielo"), (38, 190, -6, 200, 1.2, "IslaCielo"), (74, 150, -34, 90, 0.9, "IslaCielo"), (-80, 150, -30, 140, 0.9, "IslaCielo"),
                             (-28, 215, 4, 0, 1.2, "TemploCielo"), (56, 230, 10, 0, 1.3, "TemploCielo"), (-66, 200, -4, 0, 1.0, "TemploCielo"),
                             (18, 150, -10, 180, 1.0, "EscaleraCielo"), (-40, 135, -22, 150, 1.0, "EscaleraCielo")):
        x, z = polar(q, d)
        P(t, x, y, z, g, e)
    k = 0
    for d, y0, e in ((118, -30, 1.0), (150, -24, 1.3), (190, -16, 1.7), (235, -6, 2.2)):
        for q in range(-104, 105, int(2100 / d * e)):
            x, z = polar(q + (k % 2) * 5, d)
            P("NubeOro", x, y0 - (k % 3) * 3, z, (k * 77) % 360, e)
            k += 1
    if dios:
        cosas.append(dict(modelo="JefeDios", en=[0, 0, 26], giro=0, **(dict(pose=FD.fase2()) if noche else dict(pose=FD.vivo(), sin=FD.SOLO2))))
    cosas.append(jugador(jug[0], jug[1], 175))
    if noche:
        luz = dict(LUZ, radio=120, desde=[30, 90, 60], fuerza=1.5, base=.8, cielo="#9a86e8", piso="#2c2350", sol="#d9c8ff", contra="#B26BFF", contraF=1.0, contraDesde=[0, 30, 90])
        k2 = dict(fondo="#100A30", brillo=.34, brilloU=.8, niebla=["#2A1E5C", 260, 1500], ambiente=.45)
    else:
        luz = dict(LUZ, radio=120, desde=[-35, 110, 30], fuerza=2.3, base=1.0, cielo="#cfe0ff", piso="#6a6f80", contra="#FFE9B0", contraF=.6, contraDesde=[0, 40, 90])
        k2 = dict(fondo="#86BFEE", brillo=.2, brilloU=.9, niebla=["#BFD6EE", 260, 1400])
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=focos, luz=luz, **k2)], "Atrio_plan")


SELLOS = [(round(9.5 * math.cos(math.radians(90 - 45 * i)) * 4) / 4, round(9.5 * math.sin(math.radians(90 - 45 * i)) * 4) / 4) for i in range(8)]


def entrada(n="Atrio_entrada", encendidos=3, corre=0.0, camara=(-16, 9, -52), mira=(2, 15, 0), fov=50):
    """El refugio al atardecer: la puerta con su disco (corrido `corre` studs hacia +X), los sellos encendidos y el Jugador enfrente."""
    cosas, extra, focos = [], [caja([900, 1, 900], [0, -0.5, 0], "#B98F5E")], []
    cielo(extra, ("#F2A65A", "#F2A65A", "#EE9460", "#DE7F6E", "#B96F86", "#8A6398", "#63589C", "#474C8E"), y0=-100, alto=50)
    cosas.append(pon(F, "PuertaSellos", 0, 0, 0))
    cosas.append(pon(F, "EscalonSellos", 0, 0, -11))
    giro = -corre / 14.0                                         # lo que gira al rodar (radianes)
    dz = -2.5
    cosas.append(dict(modelo=F, solo="DiscoSellos", en=[corre, 14, dz + ficha(F)["DiscoSellos"]["centro"][2]], giro=0, rot=[0, 0, math.degrees(giro)]))
    for i, ((ex, ey), nme) in enumerate(zip(SELLOS, ORDEN)):
        x = corre + ex * math.cos(giro) - ey * math.sin(giro)
        y = 14 + ex * math.sin(giro) + ey * math.cos(giro)
        if i < encendidos:
            cosas.append(dict(modelo=F, solo="Emblema" + nme, en=[x, y, dz - 1.0 + ficha(F)["Emblema" + nme]["centro"][2]], giro=0, rot=[0, 0, math.degrees(giro)]))
            extra.append(caja([4.5, 4.5, .12], [x, y, dz - 1.02], COLOR[nme], neon=.9, rot=[0, 0, math.degrees(giro)]))
            focos.append(dict(en=[x, y, dz - 4], c=COLOR[nme], f=22, r=8))
    for s in (-1, 1):
        focos.append(dict(en=[s * 17, 35, -3], c="#FFE9A0", f=90, r=30))
    try:
        for p, x, z in (("ArbolA", -40, 26), ("ArbolB", 44, 30), ("MataB", -27, -8), ("MataA", 27, -10), ("Helecho", -24, -16), ("PastoA", 25, -18)):
            cc = ficha("Plantas")[p]["centro"]
            cosas.append(dict(modelo="Plantas", solo=p, en=[x + cc[0], cc[1], z + cc[2]], giro=0))
        for p, x, z in (("MuroB", -38, 2), ("MuroA", 38, 2)):
            cc = ficha("Ruinas")[p]["centro"]
            cosas.append(dict(modelo="Ruinas", solo=p, en=[x + cc[0], cc[1], z + cc[2]], giro=0))
    except Exception as e:
        print("sin adornos:", e)
        cosas = [q for q in cosas if q["modelo"] == F]
    cosas.append(jugador(-14, -22, 170))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=focos, fondo="#8A6398", brillo=.26, brilloU=.88,
               niebla=["#C98A78", 160, 700], luz=dict(LUZ, radio=70, desde=[-60, 40, -70], fuerza=2.3, base=.9, sol="#FFD2A0", cielo="#d8c0e8", piso="#7a5a40"))], "Atrio_plan")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if "tmp" in sys.argv:
        DONDE[F] = SAL / "Atrio_tmp" / F
    if que == "pieza":
        for p in sys.argv[2].split(","):
            una(p)
    if que == "techo":
        techo(sys.argv[2].split(","))
    if que in ("hoja", "todo"):
        hoja()
    if que in ("escena", "todo"):
        escena()
    if que in ("eclipse", "todo"):
        escena("Atrio_eclipse", noche=True)
    if que in ("entrada", "todo"):
        entrada()
    if que in ("entrada2", "todo"):
        entrada("Atrio_entrada2", 8, 16.0)
    if que == "emblemas":
        cosas = [pon(F, "Emblema" + n, -17.5 + 5 * i, 2.5, 0) for i, n in enumerate(ORDEN)]
        plan([dict(n="Atrio_p_emblemas", ancho=1600, alto=440, orto=11, camara=[-30, 20, -200], mira=[0, 2.5, 0], cosas=cosas, fondo="#2c3550", brillo=.2, brilloU=.9,
                   extra=[caja([400, 1, 400], [0, -0.5, 0], "#33363c")], luz=dict(LUZ, radio=30, desde=[-30, 60, -60]))], "Atrio_plan")
    if que == "vacia":
        escena("Atrio_p_vacia", dios=False)
    if que == "alta":
        escena("Atrio_p_alta", camara=(-20, 130, -150), mira=(0, 0, 10), fov=50)
    if que == "cerca":
        escena("Atrio_p_cerca", camara=(-30, 8, 20), mira=(-62, 6, 34), fov=55)
