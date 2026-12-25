"""Fotos de la Fosa del Abismo. Uso: fotos_abismo.py [pieza Nombre[,Nombre] [tmp] | techo Nombre [tmp] | hoja | escena | entrada | todo] [chica]"""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
F = "Abismo"
DONDE = {F: SAL / F}
PASTO = "#5c8f3a"
FICHAS = {}
CHICA = "chica" in sys.argv
LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.7, base=1.0, cielo="#c9d8f5", piso="#59604a")
AGUA = "#0B2836"
SOLO2 = ["Espina", "Tentaculo", "Furia"]          # del Leviatán: lo que sólo existe en su segunda fase
VIVO = {"Craneo": dict(rot=[-3, -10, 3]), "Cuello4": dict(rot=[0, 5, 2]), "Cuello2": dict(rot=[0, -4, -2]), "ColaAleta": dict(rot=[0, 0, 8]), "AletaD": dict(rot=[0, -6, 5]),
        "AletaI": dict(rot=[0, 6, -5]), "Nucleo": dict(pos=[0, 0, -.2]), "QuijadaD": dict(rot=[-10, 0, 0]), "QuijadaI": dict(rot=[-10, 0, 0])}


def plan(fotos, n="Abismo_plan"):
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
    n = f"Abismo_p_{pieza}"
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
    plan([dict(n="Abismo_techo", ancho=lado, alto=lado, orto=max(x + 6, 30), camara=[x / 2, 200, -0.5], mira=[x / 2, 0, 0], cosas=cosas, fondo="#2c3550", brillo=.22, brilloU=.9,
               extra=[caja([400, 1, 400], [0, -0.6, 0], AGUA)], luz=dict(LUZ, radio=x * .7 + 10, desde=[-30, 80, -40]))])


def hoja():
    filas = [(["LosaMar", "LosaMarRota", "SelloMar", "TesoroMar", "CoralAbanico", "CoralRojo", "FarolMar", "AnclaMar"], -120),
             (["ColumnaMarRota", "ColumnaMar", "CostillasMar", "Cascada", "GaleonRoto"], -62),
             (["MuroMarA", "MuroMarB", "BarcoEncallado"], 22),
             (["LomaMar", "RuinaHonda", "BosqueAlga"], -172)]
    cosas, sep = [], 4
    anchos = [sum(caja_de(F, p)[1][0] - caja_de(F, p)[0][0] + sep for p in nombres) for nombres, z in filas]
    W = max(anchos)
    for (nombres, z), w in zip(filas, anchos):
        x = -W / 2 + (W - w) / 2
        for p in nombres:
            lo, hi = caja_de(F, p)
            cosas.append(pon(F, p, x - lo[0], 0.25 if lo[1] < -0.1 else 0, z, local=(0, 0, 0 if p != "Cascada" else 2)))
            x += hi[0] - lo[0] + sep
    cosas += [jugador(-W / 2 - 3 + (W - anchos[0]) / 2, -120), jugador(-W / 2 + (W - anchos[1]) / 2 - 3, -62), jugador(-W / 2 + (W - anchos[2]) / 2 - 3, 4), jugador(-W / 2 + (W - anchos[3]) / 2 - 3, -172)]
    plan([dict(n="Abismo_hoja", ancho=2600, alto=2000, fov=22, camara=[-6, 260, -480], mira=[0, 10, -56], cosas=cosas, extra=[caja([900, 1, 900], [0, -0.5, 0], "#3b3e46")],
               fondo="#2A3140", brillo=.22, brilloU=.9, luz=dict(LUZ, radio=W * .55, desde=[40, 70, -60]))])


AP = 82.0      # del centro de la arena al centro del paño


def en_muro(q, local, pieza):
    a = math.radians(q)
    return pon(F, pieza, AP * math.sin(a), 0, AP * math.cos(a), q, local=local)


def polar(q, d):
    a = math.radians(q)
    return d * math.sin(a), d * math.cos(a)


def mar():
    """Lo que se ve por los arcos y sobre los muros: el mar en redondo, más claro hacia arriba (la superficie queda muy lejos)."""
    e = []
    for k in range(24):
        q = k * 15
        a = math.radians(q)
        for i, c in enumerate(("#062238", "#08304C", "#0B4162", "#10567C", "#176E97", "#2187B0", "#33A0C4", "#52B8D6", "#7CCDE2")):
            e.append(caja([56, 16, 2], [200 * math.sin(a), 8 + 16 * i, 200 * math.cos(a)], c, neon=1.0, rot=[0, q, 0]))
        if k % 3 == 1:
            e.append(caja([40, 2.5, 2], [197 * math.sin(a), 92 + 9 * (k % 4), 197 * math.cos(a)], "#B5ECF5", neon=1.0, a=0.5, rot=[0, q, 0]))
    return e


def escena(n="Abismo_escena", camara=(-52, 18, -50), mira=(8, 13, 40), fov=52):
    cosas, extra, focos = [], [], []
    extra.append(caja([600, 1, 600], [0, -0.38, 0], "#08202C", r=.9))
    extra += mar()
    for i in range(-7, 7):
        for j in range(-6, 7):
            x, z = i * 14 + 7, j * 14 + 7
            d = math.hypot(x, z)
            if d > 86 or (i in (-1, 0) and j in (-1, 0)):
                continue
            rota = (i * 7 + j * 13) % 5 in (0, 3) and d > 22
            cosas.append(pon(F, "LosaMarRota" if rota else "LosaMar", x, 0.25, z, 90 * ((i + 2 * j) % 4)))
    cosas.append(pon(F, "SelloMar", 0, 0.25, 0))
    for k, q in enumerate((-75, -45, -15, 15, 45, 75)):
        t = "MuroMarB" if k in (1, 5) else "MuroMarA"
        cosas.append(en_muro(q, (0, 0, 0), t))
        a = math.radians(q)
        if k in (0, 4):
            cosas.append(en_muro(q, (-9, 0, 1), "Cascada"))
            focos.append(dict(en=[(AP - 9) * math.sin(a), 5, (AP - 9) * math.cos(a)], c="#2BD9FF", f=90, r=30))
    # lo que se ve por los arcos y sobre los muros, afuera
    for p, q, d, g in (("LomaMar", -45, 104, -45), ("BosqueAlga", -50, 112, -40), ("RuinaHonda", -40, 122, -50), ("BosqueAlga", -36, 132, -30),
                       ("LomaMar", 75, 104, 75), ("RuinaHonda", 71, 114, 80), ("BosqueAlga", 80, 110, 70), ("BosqueAlga", 76, 128, 85),
                       ("RuinaHonda", 8, 112, 10), ("BosqueAlga", -14, 108, -10), ("BosqueAlga", 30, 110, 30), ("LomaMar", 20, 104, 20)):
        x, z = polar(q, d)
        cosas.append(pon(F, p, x, 0, z, g))
    x, z = polar(-13, 63)
    cosas.append(pon(F, "GaleonRoto", x, 0, z, -13))
    focos.append(dict(en=[x - 4, 6, z - 10], c="#2BD9FF", f=80, r=26))
    for (q, d, g) in ((-40, 50, 0), (38, 52, 90)):
        x, z = polar(q, d)
        cosas.append(pon(F, "ColumnaMar", x, 0, z, g))
        focos.append(dict(en=[x, 21, z - 2], c="#2BD9FF", f=90, r=28))
    cosas += [pon(F, "ColumnaMarRota", -30, 0, 14, 0), pon(F, "ColumnaMarRota", 30, 0, -24, 180)]
    cosas += [pon(F, "CostillasMar", 52, 0, 22, -60), pon(F, "CoralRojo", -58, 0, 30, 20), pon(F, "CoralRojo", 20, 0, 60, 200), pon(F, "CoralAbanico", -46, 0, 46, 30),
              pon(F, "CoralAbanico", 60, 0, 44, -40), pon(F, "CoralAbanico", -20, 0, 62, 10), pon(F, "AnclaMar", -44, 0, -6, 30), pon(F, "TesoroMar", -40, 0, 60, -20),
              pon(F, "FarolMar", -62, 0, 8, 0), pon(F, "FarolMar", 64, 0, 14, 0), pon(F, "FarolMar", 36, 0, 66, 0)]
    for x, z in ((-62, 8), (64, 14), (36, 66)):
        focos.append(dict(en=[x, 9, z - 1], c="#2BD9FF", f=50, r=18))
    cosas.append(dict(modelo="JefeLeviatan", en=[0, 0, 6], giro=0, sin=SOLO2, pose=VIVO))
    cosas.append(jugador(-33, -24, 145))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=focos, fondo="#2187B0", brillo=.3, brilloU=.84, niebla=["#0E3550", 150, 520],
               ambiente=.35, luz=dict(LUZ, radio=120, desde=[-25, 110, -40], fuerza=2.3, base=.75, cielo="#9fd0e6", piso="#1d3a44", contraF=.8, sol="#e4f6ff"))])


def entrada(n="Abismo_entrada", camara=(-17, 10, -50), mira=(1, 9, 2), fov=48):
    cosas, extra = [], [caja([900, 1, 900], [0, -0.5, 0], PASTO)]
    cosas.append(pon(F, "BarcoEncallado", 0, 0, 0))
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
    cosas.append(jugador(-5, -30, 195))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=[dict(en=[0, 5, -8], c="#2BD9FF", f=60, r=20)], fondo="#2F66C8", brillo=.3, brilloU=.86,
               niebla=["#3a6cc0", 140, 460], luz=dict(LUZ, radio=70, desde=[-50, 80, -70], fuerza=2.6, base=.95))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if "tmp" in sys.argv:
        DONDE[F] = SAL / "Abismo_tmp" / F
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
    if que == "arco":
        escena("Abismo_p_arco", (10, 9, -6), (-52, 14, 52), 50)
        escena("Abismo_p_cascada", (-40, 10, 10), (-70, 18, 26), 55)
    if que == "cerca":
        escena("Abismo_p_cerca1", (-22, 7, 30), (-40, 9, 52), 55)
        escena("Abismo_p_cerca2", (10, 9, 22), (-14, 11, 62), 55)
        escena("Abismo_p_cerca3", (-30, 8, 40), (-45, 14, 75), 55)
    if que == "entrada2":
        entrada("Abismo_p_entrada2", (-52, 22, -58), (2, 11, 4), 50)
        entrada("Abismo_p_entrada3", (-3, 7, -44), (0, 7, 0), 50)
