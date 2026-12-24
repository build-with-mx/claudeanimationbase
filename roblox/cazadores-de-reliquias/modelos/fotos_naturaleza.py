"""Fotos de la naturaleza. Uso: fotos_naturaleza.py [riscos|plantas|escena|pieza Modelo Nombre|todo]"""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
CIELO = "#3D7BD9"


def plan(fotos, n="Naturaleza_plan"):
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    (SAL / f"{n}.json").write_text(json.dumps(dict(modelos={m: str((DE.get(m) or SAL) / m) for m in usados}, fotos=fotos)))
    subprocess.run(["nice", "-n", "10", "node", str(AQUI / "visor.mjs"), str(SAL / f"{n}.json"), str(SAL), "0", "1"])
    (SAL / f"{n}.json").unlink()


FICHAS = {}
DE = {}  # modelo → otra carpeta de donde leerlo (para pruebas)


def ficha(modelo):
    if modelo not in FICHAS:
        FICHAS[modelo] = {z["nombre"]: z for z in json.loads(((DE.get(modelo) or SAL) / f"{modelo}.json").read_text())["piezas"]}
    return FICHAS[modelo]


def pon(modelo, pieza, x, y, z, giro=0, escala=1.0):
    """Una pieza suelta con su origen en (x, y, z)."""
    c = ficha(modelo)[pieza]["centro"]
    q = math.radians(giro)
    cx, cz = c[0] * math.cos(q) + c[2] * math.sin(q), -c[0] * math.sin(q) + c[2] * math.cos(q)
    return dict(modelo=modelo, solo=pieza, en=[x + cx * escala, y + c[1] * escala, z + cz * escala], giro=giro, escala=escala)


def caja(t, en, c, **k):
    return dict(g="caja", t=t, en=en, c=c, **k)


def jugador(x, z, giro=180):
    return dict(modelo="Jugador", en=[x, 0, z], giro=giro)


LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.7, base=1.0, cielo="#c9d8f5", piso="#59604a")


def hoja_riscos(n="Riscos_hoja", ancho=2600, alto=1300):
    cosas, x, xs = [], 0, []
    for p in ("RiscoA", "RiscoB", "RiscoC", "RiscoCara", "RiscoAlto"):
        w = ficha("Riscos")[p]["tam"][0] * 3
        x += w / 2
        cosas.append(pon("Riscos", p, -x, 0, 0, 0, 3))
        xs.append(x)
        x += w / 2 + 6
    cosas += [pon("Riscos", "PenascoA", -xs[1], 0, -40, 0, 3), pon("Riscos", "PenascoB", -xs[1] - 22, 0, -40, 0, 3), jugador(-xs[1] + 14, -40)]
    cosas += [pon("Riscos", "IslaA", -x - 46, 26, 0, 25, 3), pon("Riscos", "IslaB", -x - 40, 4, -70, -20, 3), jugador(-xs[0] + 20, -20)]
    x += 90
    cx = -x / 2
    suelo = [caja([x + 400, 1, 500], [cx, -0.5, -60], "#5c8f3a")]
    plan([dict(n=n, ancho=ancho, alto=alto, fov=26, camara=[cx + 30, 70, -x * 1.1 - 40], mira=[cx, 40, 0], cosas=cosas, extra=suelo, fondo=CIELO, brillo=.22, brilloU=.9,
               luz=dict(LUZ, radio=x * .6, desde=[60, 80, -80]))])


PL = "Plantas"


def fila(modelo, nombres, z, x0=0, sep=2.0, y=0, cuelga=False, escala=1.0):
    cosas, x = [], x0
    for p in nombres:
        w = ficha(modelo)[p]["tam"][0] * escala
        x += w / 2
        cosas.append(pon(modelo, p, -x, (ficha(modelo)[p]["tam"][1] + 1 if cuelga else 0) + y, z, 0, escala))
        x += w / 2 + sep
    return cosas, x


def hoja_plantas(n="Plantas_hoja", modelo=PL):
    chicas = ["PastoA", "PastoB", "PastoC", "FlorA", "FlorB", "FlorC", "Trebol", "Hongo", "MataA", "MataB", "Helecho", "Tocon", "Raiz"]
    c1, x1 = fila(modelo, chicas, -26, 6, 2.2)
    c2, x2 = fila(modelo, ["ArbolC", "Palmera", "ArbolA", "ArbolB", "ArbolSeco"], 6, 0, 3)
    c3, x3 = fila(modelo, ["LianaA", "LianaB", "LianaC"], -8, x2 + 4, 4, cuelga=True)
    c4 = [pon(modelo, "Hiedra", -(x2 + 30), 0, -6.4)]
    muro = [caja([12, 13, 1], [-(x2 + 30), 6.5, -5.9], "#b79a66"), caja([24, 1, 3], [-(x2 + 13), 21.6, -8], "#8a6a40")]
    cosas = c1 + c2 + c3 + c4 + [jugador(-(x1 + 4), -26)]
    W = x2 + 40
    plan([dict(n=n, ancho=2600, alto=1250, fov=24, camara=[-W / 2 - 8, 30, -140], mira=[-W / 2, 11.5, 0], cosas=cosas, extra=muro + [caja([400, 1, 400], [-W / 2, -0.5, 0], "#5c8f3a")],
               fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(LUZ, radio=70, desde=[40, 70, -60]))])


def cerca(n, nombres, modelo=PL, dist=22, alto=8, sep=1.5, mira_y=2, cuelga=False, ancho=2000, alto_px=900, giro=0):
    """Fila vista de cerca con el jugador, para revisar."""
    c, x = fila(modelo, nombres, 0, 4, sep, cuelga=cuelga)
    for q in c:
        q["giro"] = giro
    plan([dict(n=n, ancho=ancho, alto=alto_px, fov=26, camara=[-x / 2 - 4, alto, -dist], mira=[-x / 2, mira_y, 0], cosas=c + [jugador(-1, 0)], extra=[caja([400, 1, 400], [0, -0.5, 0], "#5c8f3a")],
               fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(LUZ, radio=max(20, x * .7), desde=[30, 60, -50]))])


def una(modelo, pieza, n=None, escala=1.0, dist=None, giros=(0, 40, 90, 180), lado=700, sube=18, carpeta=None):
    """Hoja 2×2 de una pieza."""
    z = ficha(modelo)[pieza]
    t = [v * escala for v in z["tam"]]
    orto = 1.15 * max(t)
    fs = []
    n = n or f"Naturaleza_{pieza}"
    cy = (z["centro"][1]) * escala
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=[-200 * math.sin(a), cy + 200 * math.tan(math.radians(sube)), -200 * math.cos(a)], mira=[0, cy, 0],
                       cosas=[pon(modelo, pieza, 0, 0, 0, 0, escala), dict(modelo="Jugador", en=[t[0] / 2 + 3, 0, 0], giro=180)], fondo=CIELO, brillo=.22, brilloU=.9,
                       extra=[caja([400, 1, 400], [0, -0.5, 0], "#5c8f3a")],
                       luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6) , 70, -60 * math.cos(a + .6)])))
    plan(fs)
    h = Image.new("RGB", (lado * 2, lado * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{n}_{i}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{n}_{i}.png").unlink()
    h.save(SAL / f"{n}.png")


def escena(n="Naturaleza_escena", camara=(4, 11, -66), mira=(0, 17, 30), fov=52, ancho=1800, alto=1200):
    """Un rincón armado con las piezas repetidas, visto con la cámara del juego (detrás y un poco arriba del jugador)."""
    import random
    r = random.Random(5)
    R, P = "Riscos", "Plantas"
    cosas = []
    # riscos al fondo, uno junto a otro cada 40 studs
    for k, p in enumerate(["RiscoC", "RiscoA", "RiscoB", "RiscoCara", "RiscoA", "RiscoC"]):
        cosas.append(pon(R, p, -100 + 40 * k, 0, 62, 0, 3))
    cosas.append(pon(R, "RiscoAlto", -128, 0, 52, 0, 3))
    cosas.append(pon(R, "RiscoB", -142, 0, 10, 90, 3))
    cosas.append(pon(R, "RiscoA", 142, 0, 10, -90, 3))
    cosas.append(pon(R, "IslaA", -70, 96, 150, 20, 3))
    cosas.append(pon(R, "IslaB", 64, 120, 170, -30, 3))
    cosas.append(pon(R, "IslaB", -150, 130, 220, 60, 3))
    cosas += [pon(R, "PenascoA", -34, 0, 30, 20, 3), pon(R, "PenascoB", 30, 0, 36, 200, 3), pon(R, "PenascoB", -50, 0, -8, 90, 3), pon(R, "PenascoA", 58, 0, 8, 140, 3)]
    # camino de losas hacia la puerta
    extra = [caja([600, 1, 600], [0, -0.5, 0], "#4d8a34")]
    for j in range(-6, 3):
        for i in (-1, 0):
            cosas.append(dict(modelo=("LosaA", "LosaB")[(i + j) % 2], en=[i * 16 + 8, 0.3, j * 16 + 8], giro=90 * ((i + 2 * j) % 4)))
    # árboles
    for (p, x, z, g) in (("ArbolA", -44, 26, 30), ("ArbolB", 40, 34, 100), ("ArbolC", 34, -12, 200), ("ArbolA", 84, 30, 250), ("ArbolB", -82, 34, 10), ("ArbolC", -30, -22, 90),
                         ("Palmera", -66, 4, 0), ("ArbolSeco", 70, -10, 0), ("ArbolB", 110, 12, 70), ("ArbolA", -112, 10, 160)):
        cosas.append(pon(P, p, x, 0, z, g))
    for (p, x, z, g) in (("MataB", -24, 14, 0), ("MataA", 22, 4, 90), ("MataA", -19, -26, 180), ("MataB", 26, 26, 270), ("Helecho", -22, -6, 30), ("Helecho", 21, -24, 0), ("Helecho", 44, 12, 60),
                         ("Tocon", 24, -40, 20), ("Raiz", -30, 2, 20), ("Hongo", 20, -34, 0), ("Hongo", -38, 22, 90), ("MataA", -58, 22, 0), ("MataB", 60, 34, 45), ("Raiz", 48, 22, 100)):
        cosas.append(pon(P, p, x, 0, z, g))
    for k in range(260):
        x, z = r.uniform(-110, 110), r.uniform(-62, 46)
        if abs(x) < 17:
            continue
        p = r.choice(["PastoA", "PastoB", "PastoC"] * 6 + ["FlorA", "FlorB", "FlorC", "FlorA", "Trebol", "Trebol"])
        cosas.append(pon(P, p, x, 0, z, r.choice([0, 90, 180, 270])))
    for k in range(26):  # pasto que rompe la orilla del camino
        z = r.uniform(-64, 46)
        s = r.choice([-1, 1])
        cosas.append(pon(P, r.choice(["Trebol", "PastoC", "PastoA"]), s * r.uniform(15, 18), 0, z, r.choice([0, 90])))
    # lianas y hiedra en la puerta del risco
    cosas += [pon(P, "LianaC", -19, 21, 46.3, 0), pon(P, "LianaA", -42, 30, 47, 0), pon(P, "LianaB", 8, 36, 47, 0), pon(P, "Hiedra", -6, 0, 48.4, 0)]
    cosas.append(jugador(camara[0] - 3, camara[2] + 22))
    plan([dict(n=n, ancho=ancho, alto=alto, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, fondo="#2F6FD0", niebla=["#5A8FE0", 150, 620],
               brillo=.25, brilloU=.86, luz=dict(LUZ, radio=130, desde=[-50, 80, -70], fuerza=2.8))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    import os
    if os.environ.get("NAT_TMP"):
        DE[os.environ["NAT_TMP"].split(":")[0]] = Path(os.environ["NAT_TMP"].split(":")[1])
    if que == "pieza":
        una(sys.argv[2], sys.argv[3], escala=float(sys.argv[4]) if len(sys.argv) > 4 else 1.0)
    if que == "cerca":
        cerca(sys.argv[2], sys.argv[3].split(","), sys.argv[4] if len(sys.argv) > 4 else PL, *[float(v) for v in sys.argv[5:9]], cuelga=len(sys.argv) > 9)
    if que in ("plantas", "todo"):
        hoja_plantas(modelo=sys.argv[2] if len(sys.argv) > 2 else PL)
    if que in ("escena", "todo"):
        escena()
    if que in ("riscos", "todo"):
        hoja_riscos()
