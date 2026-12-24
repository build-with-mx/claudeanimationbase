"""Fotos de la Fundición Hundida. Uso: fotos_fundicion.py [pieza Nombre [tmp] | cerca n P1,P2 | hoja | escena | entrada | todo]"""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
F = "Fundicion"
DONDE = {F: SAL / F}
CIELO, PASTO = "#3D7BD9", "#5c8f3a"
FICHAS = {}
LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.7, base=1.0, cielo="#c9d8f5", piso="#59604a")
SIN1 = ["Eslabon", "Chatarra", "Garra", "Arco", "OjoRojo", "Sobrecarga", "Llamarada"]


def plan(fotos, n="Fundicion_plan"):
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    (SAL / f"{n}.json").write_text(json.dumps(dict(modelos={m: str(DONDE.get(m, SAL / m)) for m in usados}, fotos=fotos)))
    subprocess.run(["nice", "-n", "10", "node", str(AQUI / "visor.mjs"), str(SAL / f"{n}.json"), str(SAL), "0", "1"])
    (SAL / f"{n}.json").unlink()


def ficha(modelo):
    if modelo not in FICHAS:
        FICHAS[modelo] = {z["nombre"]: z for z in json.loads(Path(str(DONDE.get(modelo, SAL / modelo)) + ".json").read_text())["piezas"]}
    return FICHAS[modelo]


def caja_de(modelo, p):
    """Caja (lo, hi) de una pieza con sus luces, medida desde su origen."""
    lo, hi = [9e9] * 3, [-9e9] * 3
    for z in ficha(modelo).values():
        if z["nombre"] == p or z["padre"] == p:
            for i in range(3):
                lo[i], hi[i] = min(lo[i], z["centro"][i] - z["tam"][i] / 2), max(hi[i], z["centro"][i] + z["tam"][i] / 2)
    return lo, hi


def pon(modelo, pieza, x, y, z, giro=0, escala=1.0, local=(0, 0, 0)):
    """Una pieza con su origen en (x, y, z) girada `giro` en Y; `local` = corrimiento antes de girar (para colgar cosas de otra)."""
    c = ficha(modelo)[pieza]["centro"]
    q = math.radians(giro)
    px, py, pz = c[0] * escala + local[0], c[1] * escala + local[1], c[2] * escala + local[2]
    return dict(modelo=modelo, solo=pieza, en=[x + px * math.cos(q) + pz * math.sin(q), y + py, z - px * math.sin(q) + pz * math.cos(q)], giro=giro, escala=escala)


def caja(t, en, c, **k):
    return dict(g="caja", t=t, en=en, c=c, **k)


def jugador(x, z, giro=180, y=0):
    return dict(modelo="Jugador", en=[x, y, z], giro=giro)


def una(pieza, n=None, giros=(0, 40, 90, 180), lado=700, sube=18, fondo=CIELO):
    lo, hi = caja_de(F, pieza)
    tam = [h - l for l, h in zip(lo, hi)]
    orto = 1.15 * max(tam) + 2
    n = n or f"Fundicion_p_{pieza}"
    cy = (lo[1] + hi[1]) / 2
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=[-200 * math.sin(a), cy + 200 * math.tan(math.radians(sube)), -200 * math.cos(a)], mira=[0, cy, 0],
                       cosas=[pon(F, pieza, 0, 0, 0), dict(modelo="Jugador", en=[hi[0] + 3, min(0, lo[1]), 0], giro=180)], fondo=fondo, brillo=.22, brilloU=.9,
                       extra=[caja([400, 1, 400], [0, min(-0.5, lo[1] - 0.5), 0], "#4a4d48")], luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs)
    h = Image.new("RGB", (lado * 2, lado * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{n}_{i}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{n}_{i}.png").unlink()
    h.save(SAL / f"{n}.png")


def hoja():
    filas = [(["LosaF", "RejillaF", "CanalF", "Chorro", "Gancho", "EngraneMedio", "TuboF", "MontonB", "MontonA", "Viga"], -70),
             (["ColumnaRota", "ColumnaF", "EngraneMayor", "Crisol", "Elevador", "JaulaF", "BrazoCaido"], -30),
             (["ParedB", "ParedA"], 14)]
    cosas, W, sep = [], 0, 4
    anchos = []
    for nombres, z in filas:
        anchos.append(sum(caja_de(F, p)[1][0] - caja_de(F, p)[0][0] + sep for p in nombres))
    W = max(anchos)
    for (nombres, z), w in zip(filas, anchos):
        x = -W / 2 + (W - w) / 2
        for p in nombres:
            lo, hi = caja_de(F, p)
            cosas.append(pon(F, p, x - lo[0], -lo[1] if lo[1] < -0.7 else 0, z))
            x += hi[0] - lo[0] + sep
    cosas.append(jugador(-W / 2 - 3, -70))
    cosas.append(jugador(-W / 2 + 30, -30)), cosas.append(jugador(-30, 6))
    plan([dict(n="Fundicion_hoja", ancho=2600, alto=1500, fov=17, camara=[-6, 130, -330], mira=[0, 14, -24], cosas=cosas, extra=[caja([700, 1, 700], [0, -0.5, 0], "#55584f")],
               fondo="#2A3140", brillo=.22, brilloU=.9, luz=dict(LUZ, radio=W * .55, desde=[40, 70, -60]))])


def llama(x, y, z, k=1.0):
    e = []
    for dy, w, c, n in ((0, 1.5, "#FF5A12", 1.0), (.7, 1.1, "#FF8E1C", 1.05), (1.5, .75, "#FFC03A", 1.1), (2.2, .4, "#FFE890", 1.15)):
        e.append(caja([w * k, 1.0 * k, w * k], [x + (.12 if dy in (.7, 2.2) else -.1) * k, y + (dy + .4) * k, z], c, neon=n, rot=[0, 20 * dy, 0]))
    return e


AP = 69.5      # del centro de la sala al centro del muro


def en_muro(q, local, pieza, giro_extra=0):
    """Una pieza pegada al muro que está a `q` grados: local = (x, y, z) medido desde el origen del muro."""
    a = math.radians(q)
    return pon(F, pieza, AP * math.sin(a), 0, AP * math.cos(a), q, local=local)


def escena(n="Fundicion_escena", camara=(3, 15, -66), mira=(0, 14, 20), fov=48):
    cosas, extra, focos = [], [], []
    extra.append(caja([400, 1, 400], [0, -0.5, 0], "#23262a"))
    for i in range(-5, 6):
        for j in range(-4, 6):
            x, z = i * 14, j * 14 + 6
            if math.hypot(x, z) > 74:
                continue
            if i == 1 and j >= -1:
                cosas.append(pon(F, "CanalF", x + 14, 0, z, 90)), extra.append(caja([9, .5, 14], [x + 7, 0, z], "#5d665c")), cosas.append(pon(F, "LosaF", x, 0, z, 0))
                continue
            p = "RejillaF" if (i, j) in ((-2, -1), (2, -2), (-3, 2), (3, 1), (0, 3), (-1, -3)) else "LosaF"
            cosas.append(pon(F, p, x, 0, z, 90 * ((i + 2 * j) % 4)))
            if p == "RejillaF":
                focos.append(dict(en=[x, 3, z], c="#FFB629", f=50, r=22))
    for k, q in enumerate((-75, -45, -15, 15, 45, 75)):
        t = "ParedB" if k % 2 == 0 else "ParedA"
        cosas.append(en_muro(q, (0, 0, 0), t))
        a = math.radians(q)
        if t == "ParedB":
            cosas.append(en_muro(q, (0, 23, -0.6), "EngraneMayor"))
        else:
            cosas.append(en_muro(q, (-9, 37, -3.0), "EngraneMedio"))
            focos.append(dict(en=[(AP - 8) * math.sin(a) + 6 * math.cos(a), 11, (AP - 8) * math.cos(a) - 6 * math.sin(a)], c="#FFB629", f=120, r=34))
    cosas.append(en_muro(-30, (0, 0, -5.4), "TuboF")), cosas.append(en_muro(30, (0, 0, -5.4), "TuboF")), cosas.append(en_muro(0, (0, 20, -5.4), "TuboF"))
    cosas += [pon(F, "ColumnaF", -30, 0, 36, 0), pon(F, "ColumnaF", 50, 0, 22, 90), pon(F, "ColumnaRota", -46, 0, 2, 180)]
    cosas += [pon(F, "MontonA", -22, 0, 54, 15), pon(F, "MontonB", 44, 0, 44, -40), pon(F, "MontonB", -54, 0, 26, 100), pon(F, "MontonA", 52, 0, 8, -70)]
    # crisol colgado, vaciando sobre el canal
    cx, cy, cz = 28, 24, 38
    cosas.append(pon(F, "Crisol", cx, cy, cz, 0))
    cosas.append(pon(F, "Chorro", cx, cy - 1.6, cz - 8.6, 0, escala=1.0))
    for s in (-1, 1):
        cosas.append(pon(F, "Gancho", cx + s * 4, cy + 6.8 + 17, cz + 0.0, 90))
    focos.append(dict(en=[cx, cy + 4, cz - 4], c="#FFB629", f=150, r=40)), focos.append(dict(en=[cx, 3, cz - 10], c="#FFB629", f=90, r=26))
    cosas.append(pon(F, "Viga", -50, 41, 46, 20)), cosas.append(pon(F, "Viga", 58, 38, 30, 200)), cosas.append(pon(F, "Viga", -20, 44, 60, -8))
    cosas.append(dict(modelo="JefeAutomata", en=[-8, 0, 14], giro=8, sin=SIN1))
    focos.append(dict(en=[-2, 12, 2], c="#FFB629", f=70, r=24))
    cosas.append(jugador(1, -30))
    # luz de día que baja por el techo roto
    for x, z, w in ((-8, 20, 16), (20, 40, 10)):
        extra.append(caja([w, 60, w], [x, 30, z], "#9fc4ff", neon=0.0) ) if False else None
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=focos, fondo="#0d1220", brillo=.34, brilloU=.82, niebla=["#141a26", 90, 300],
               ambiente=.3, luz=dict(LUZ, radio=110, desde=[-25, 110, -40], fuerza=2.3, base=.55, cielo="#8fa6cf", piso="#3a2c22", contraF=.8))])


def entrada(n="Fundicion_entrada", camara=(-2, 17, -60), mira=(-1, 6, 4), fov=46):
    cosas, extra = [], [caja([900, 1, 900], [0, -0.5, 0], PASTO)]
    cosas += [pon(F, "Elevador", -20, 0, 10), pon(F, "JaulaF", -20, 0, 10), pon(F, "BrazoCaido", 16, 0, -4, 8)]
    try:
        for p, x, z, g in (("ArbolA", -50, 40, 0), ("ArbolB", 44, 36, 40), ("MataB", -40, -8, 0), ("MataA", 34, -10, 0), ("Helecho", -6, -8, 0), ("PastoA", 2, -16, 0), ("PastoB", -24, -14, 0), ("FlorA", 26, -18, 0), ("Palmera", 60, 10, 0)):
            cosas.append(dict(modelo="Plantas", solo=p, en=[x + ficha("Plantas")[p]["centro"][0], ficha("Plantas")[p]["centro"][1], z + ficha("Plantas")[p]["centro"][2]], giro=0))
        for p, x, z, g in (("MuroB", -10, 40, 0), ("Obelisco", 36, 30, 0), ("Escombro", -46, 14, 0), ("Losas", 28, -6, 0)):
            c = ficha("Ruinas")[p]["centro"]
            cosas.append(dict(modelo="Ruinas", solo=p, en=[x + c[0], c[1], z + c[2]], giro=0))
        for k, (p, x) in enumerate((("RiscoCara", -88), ("RiscoA", -42), ("RiscoB", 2), ("RiscoC", 46), ("RiscoAlto", 90))):
            c = ficha("Riscos")[p]["centro"]
            cosas.append(dict(modelo="Riscos", solo=p, en=[x + c[0] * 3, c[1] * 3, 110 + c[2] * 3], giro=0, escala=3))
    except Exception as e:
        print("sin adornos:", e)
        cosas = [c for c in cosas if c["modelo"] == F]
    cosas.append(jugador(-4, -24))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=[dict(en=[-20, 17, 0], c="#FFB629", f=60, r=22)], fondo="#2F66C8", brillo=.3, brilloU=.86,
               niebla=["#3a6cc0", 120, 420], luz=dict(LUZ, radio=70, desde=[-50, 80, -70], fuerza=2.6, base=.95))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if "tmp" in sys.argv:
        DONDE[F] = SAL / "Fundicion_tmp" / F
    if que == "pieza":
        for p in sys.argv[2].split(","):
            una(p)
    if que in ("hoja", "todo"):
        hoja()
    if que in ("escena", "todo"):
        escena()
    if que in ("entrada", "todo"):
        entrada()
