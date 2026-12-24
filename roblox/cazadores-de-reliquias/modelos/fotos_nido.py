"""Fotos del Nido de Ceniza. Uso: fotos_nido.py [pieza Nombre[,Nombre] [tmp] | techo Nombre [tmp] | hoja | escena | entrada | todo] [chica]"""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
F = "Nido"
DONDE = {F: SAL / F}
CIELO, PASTO = "#3D7BD9", "#5c8f3a"
FICHAS = {}
CHICA = "chica" in sys.argv
LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.7, base=1.0, cielo="#c9d8f5", piso="#59604a")
F2 = ["Huevo", "Halo", "Corona", "AlaLuz"]          # del Fénix: lo que sólo existe en su segunda vida
REPOSO = {"Cuello2": dict(rot=[0, -8, 0]), "Cabeza": dict(rot=[-4, -10, 0]), "Mandibula": dict(rot=[-9, 0, 0])}


def plan(fotos, n="Nido_plan"):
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
    n = f"Nido_p_{pieza}"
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
    """Vista desde arriba (para el piso y el sello)."""
    cosas, x = [], 0
    for p in piezas:
        lo, hi = caja_de(F, p)
        cosas.append(pon(F, p, x - lo[0], 0, 0))
        x += hi[0] - lo[0] + 1
    cosas.append(jugador(x + 2, 0))
    plan([dict(n="Nido_techo", ancho=lado, alto=lado, orto=max(x + 6, 30), camara=[x / 2, 200, -0.5], mira=[x / 2, 0, 0], cosas=cosas, fondo="#2c3550", brillo=.22, brilloU=.9,
               luz=dict(LUZ, radio=x * .7 + 10, desde=[-30, 80, -40]))])


def hoja():
    filas = [(["LosaN", "LosaNViva", "Grieta", "SelloFenix", "MontonCeniza", "HuevoFosil"], -74),
             (["ColumnaNRota", "ColumnaN", "PlumaPetrea", "Colada", "NidoGrande", "PlumaEterna"], -36),
             (["CraterB", "CraterA"], 14)]
    cosas, sep = [], 4
    anchos = [sum(caja_de(F, p)[1][0] - caja_de(F, p)[0][0] + sep for p in nombres) for nombres, z in filas]
    W = max(anchos)
    for (nombres, z), w in zip(filas, anchos):
        x = -W / 2 + (W - w) / 2
        for p in nombres:
            lo, hi = caja_de(F, p)
            cosas.append(pon(F, p, x - lo[0], 0.25 if lo[1] < -0.1 else 0, z, local=(0, 0, 0 if p != "Colada" else 2)))
            x += hi[0] - lo[0] + sep
    cosas += [jugador(-W / 2 - 3 + (W - anchos[0]) / 2, -74), jugador(-W / 2 + (W - anchos[1]) / 2 - 3, -36), jugador(-44, 6)]
    plan([dict(n="Nido_hoja", ancho=2600, alto=1500, fov=17, camara=[-6, 130, -330], mira=[0, 14, -24], cosas=cosas, extra=[caja([700, 1, 700], [0, -0.5, 0], "#3b3e46")],
               fondo="#2A3140", brillo=.22, brilloU=.9, luz=dict(LUZ, radio=W * .55, desde=[40, 70, -60]))])


AP = 74.0      # del centro de la arena al centro del paño


def en_muro(q, local, pieza):
    a = math.radians(q)
    return pon(F, pieza, AP * math.sin(a), 0, AP * math.cos(a), q, local=local)


def escena(n="Nido_escena", camara=(-50, 17, -42), mira=(7, 11, 40), fov=52):
    cosas, extra, focos = [], [], []
    extra.append(caja([500, 1, 500], [0, -0.5, 0], "#15161c"))
    for i in range(-6, 6):
        for j in range(-5, 6):
            x, z = i * 14 + 7, j * 14 + 7
            d = math.hypot(x, z)
            if d > 78 or (i in (-1, 0) and j in (-1, 0)):
                continue
            cosas.append(pon(F, "LosaNViva" if d > 55 else "LosaN", x, 0.25, z, 90 * ((i + 2 * j) % 4)))
    cosas.append(pon(F, "SelloFenix", 0, 0.25, 0))
    for k, q in enumerate((-75, -45, -15, 15, 45, 75)):
        t = "CraterB" if k % 2 == 1 else "CraterA"
        cosas.append(en_muro(q, (0, 0, 0), t))
        a = math.radians(q)
        if t == "CraterA":
            cosas.append(en_muro(q, (-1, 0, -0.5), "Colada"))
            focos.append(dict(en=[(AP - 9) * math.sin(a), 6, (AP - 9) * math.cos(a)], c="#FF6A14", f=120, r=34))
            focos.append(dict(en=[(AP - 8) * math.sin(a), 26, (AP - 8) * math.cos(a)], c="#FF6A14", f=70, r=30))
    cosas.append(pon(F, "NidoGrande", 0, 0, 59))
    focos.append(dict(en=[0, 9, 52], c="#FFD34A", f=90, r=26))
    for x, z in ((-37, 48), (38, 47)):
        cosas.append(pon(F, "ColumnaN", x, 0, z, 0 if x < 0 else 90))
        focos.append(dict(en=[x, 22, z - 2], c="#FF6A14", f=110, r=30))
    cosas += [pon(F, "ColumnaNRota", -27, 0, 24, 0), pon(F, "ColumnaNRota", 29, 0, -21, 180)]
    cosas += [pon(F, "PlumaPetrea", -52, 0, 30, 20), pon(F, "PlumaPetrea", 55, 0, 22, 200), pon(F, "PlumaPetrea", 22, 0, 56, -30)]
    cosas += [pon(F, "MontonCeniza", -48, 0, 8, 60), pon(F, "MontonCeniza", 47, 0, 34, -30), pon(F, "MontonCeniza", -22, 0, 50, 10)]
    cosas += [pon(F, "HuevoFosil", 40, 0, 6, 20), pon(F, "HuevoFosil", -40, 0, 40, -30)]
    for q, d in ((-58, 62), (62, 60), (-28, 62), (30, 64)):
        a = math.radians(q)
        cosas.append(pon(F, "Grieta", d * math.sin(a), 0.5, d * math.cos(a), q + 20))
    cosas.append(dict(modelo="JefeFenix", en=[0, 0, 8], giro=0, sin=F2, pose=REPOSO))
    focos.append(dict(en=[0, 14, -4], c="#FF8A3A", f=60, r=26))
    cosas.append(jugador(-31, -17, 145))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=focos, fondo="#141c33", brillo=.34, brilloU=.82, niebla=["#161c2e", 100, 320],
               ambiente=.3, luz=dict(LUZ, radio=110, desde=[-25, 110, -40], fuerza=2.2, base=.6, cielo="#8fa6cf", piso="#3a2420", contraF=.8, sol="#dfe6ff"))])


def entrada(n="Nido_entrada", camara=(-6, 13, -46), mira=(0, 9, 2), fov=46):
    cosas, extra = [], [caja([900, 1, 900], [0, -0.5, 0], PASTO)]
    cosas.append(pon(F, "PlumaEterna", 0, 0, 0))
    try:
        for p, x, z, g in (("ArbolA", -40, 34, 0), ("ArbolB", 38, 30, 40), ("MataB", -26, -4, 0), ("MataA", 24, -8, 0), ("Helecho", -14, -12, 0), ("PastoA", 12, -14, 0), ("PastoB", -20, 8, 0), ("FlorA", 18, 6, 0), ("Palmera", 54, 6, 0)):
            c = ficha("Plantas")[p]["centro"]
            cosas.append(dict(modelo="Plantas", solo=p, en=[x + c[0], c[1], z + c[2]], giro=0))
        for p, x, z, g in (("MuroB", -34, 22, 0), ("Obelisco", 30, 22, 0), ("Escombro", -30, -16, 0)):
            c = ficha("Ruinas")[p]["centro"]
            cosas.append(dict(modelo="Ruinas", solo=p, en=[x + c[0], c[1], z + c[2]], giro=0))
        for k, (p, x) in enumerate((("RiscoCara", -88), ("RiscoA", -42), ("RiscoB", 2), ("RiscoC", 46), ("RiscoAlto", 90))):
            c = ficha("Riscos")[p]["centro"]
            cosas.append(dict(modelo="Riscos", solo=p, en=[x + c[0] * 3, c[1] * 3, 110 + c[2] * 3], giro=0, escala=3))
    except Exception as e:
        print("sin adornos:", e)
        cosas = [c for c in cosas if c["modelo"] == F]
    cosas.append(jugador(9, -12, 200))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=[dict(en=[0, 6, -4], c="#FF6A14", f=50, r=18)], fondo="#2F66C8", brillo=.3, brilloU=.86,
               niebla=["#3a6cc0", 120, 420], luz=dict(LUZ, radio=60, desde=[-50, 80, -70], fuerza=2.6, base=.95))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if "tmp" in sys.argv:
        DONDE[F] = SAL / "Nido_tmp" / F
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
