"""Fotos de los hitos de la selva. Uso: fotos_hitos.py [pieza Nombre[,Nombre] | lejos Nombre | hoja | acueducto | ceiba | zigurat | puente | puerta | todo] [tmp] [chica]
Los Hitos se dibujan a escala 2 (así crecen en el juego); el Jugador y las Plantas a su tamaño."""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
F = "Hitos"
E = 2.0
DONDE = {F: SAL / F}
PASTO = "#6aa84f"
CIELO = "#3D7BD9"
FICHAS = {}
CHICA = "chica" in sys.argv
LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.7, base=1.0, cielo="#c9d8f5", piso="#59604a")


def plan(fotos, n="Hitos_plan"):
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


def caja_de(p, modelo=F, e=E):
    """Caja de la pieza (con sus luces) en studs del juego."""
    lo, hi = [9e9] * 3, [-9e9] * 3
    for z in ficha(modelo).values():
        if z["nombre"] == p or z["padre"] == p:
            for i in range(3):
                lo[i], hi[i] = min(lo[i], e * (z["centro"][i] - z["tam"][i] / 2)), max(hi[i], e * (z["centro"][i] + z["tam"][i] / 2))
    return lo, hi


def pon(pieza, x, y, z, giro=0, modelo=F, escala=None):
    """Una pieza con su origen en (x, y, z) (studs del juego) girada `giro` en Y."""
    escala = (E if modelo == F else 1.0) if escala is None else escala
    c = ficha(modelo)[pieza]["centro"]
    q = math.radians(giro)
    px, py, pz = c[0] * escala, c[1] * escala, c[2] * escala
    return dict(modelo=modelo, solo=pieza, en=[x + px * math.cos(q) + pz * math.sin(q), y + py, z - px * math.sin(q) + pz * math.cos(q)], giro=giro, escala=escala)


def caja(t, en, c, **k):
    return dict(g="caja", t=t, en=en, c=c, **k)


def jugador(x, z, giro=180, y=0):
    return dict(modelo="Jugador", en=[x, y, z], giro=giro)


def planta(p, x, z, giro=0, e=1.0, y=0):
    return pon(p, x, y, z, giro, "Plantas", e)


def una(piezas, giros=(0, 40, 90, 180), lado=640, sube=14, fondo="#2c3550", n=None, mira_y=None):
    """Hoja de cuatro vistas de una pieza (o varias en el mismo origen) con el Jugador al lado."""
    piezas = [piezas] if isinstance(piezas, str) else piezas
    lo, hi = [9e9] * 3, [-9e9] * 3
    for p in piezas:
        l, h = caja_de(p)
        lo, hi = [min(a, b) for a, b in zip(lo, l)], [max(a, b) for a, b in zip(hi, h)]
    tam = [h - l for l, h in zip(lo, hi)]
    orto = 1.12 * max(tam) + 2
    n = n or f"Hitos_p_{piezas[0]}"
    cy = (lo[1] + hi[1]) / 2 if mira_y is None else mira_y
    cz = (lo[2] + hi[2]) / 2
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        s = sube if not isinstance(sube, (list, tuple)) else sube[i]
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=[-300 * math.sin(a), cy + 300 * math.tan(math.radians(s)), cz - 300 * math.cos(a)], mira=[0, cy, cz],
                       cosas=[pon(p, 0, 0, 0) for p in piezas] + [jugador(hi[0] + 3, lo[2] + 2, 180, 0)], fondo=fondo, brillo=.22, brilloU=.9,
                       extra=[caja([900, 1, 900], [0, min(-0.5, lo[1] - 0.5), 0], "#3d5a36")], luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs)
    l2 = lado // 2 if CHICA else lado
    h = Image.new("RGB", (l2 * 2, l2 * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{n}_{i}.png").convert("RGB"), ((i % 2) * l2, (i // 2) * l2))
        (SAL / f"{n}_{i}.png").unlink()
    h.save(SAL / f"{n}.png")


def lejos(piezas, d=150, n=None, alto_ojo=6):
    """La silueta a 150 studs, como la ve un jugador, y al lado en negro."""
    piezas = [piezas] if isinstance(piezas, str) else piezas
    n = n or f"Hitos_l_{piezas[0]}"
    cosas = [pon(p, 0, 0, 0) for p in piezas] + [jugador(6, -20, 180)]
    cosas += [planta("ArbolA", -34, 20, 0), planta("ArbolB", 36, 16, 40), planta("ArbolA", 50, 44, 90), planta("Palmera", -48, -6, 0)]
    lo, hi = caja_de(piezas[0])
    my = max(caja_de(p)[1][1] for p in piezas) * 0.45
    plan([dict(n=n, ancho=1100, alto=700, fov=40, camara=[-d * 0.5, alto_ojo, -d * 0.87], mira=[0, my, 0], cosas=cosas, extra=[caja([1500, 1, 1500], [0, -0.5, 0], PASTO)], fondo=CIELO,
               brillo=.24, brilloU=.9, niebla=["#7fa6dc", 120, 700], luz=dict(LUZ, radio=90, desde=[-50, 80, -70]))])


# ───────────── la hoja ─────────────
def hoja():
    """Todas en fila (de chica a grande) con el Jugador delante de cada una."""
    cosas, sep = [], 8
    fila = ["AcueductoCaido", "Estela", "TemploCaido", "PuenteLado", "TemploMuroBajo", "TemploMuro", "TemploJamba", "TemploJambaB", "TemploTorre", "AcueductoFin", "AcueductoArco", "PuertaVerde", "Zigurat", "Ceiba"]
    anchos = [caja_de("CeibaCopa" if p == "Ceiba" else p) for p in fila]
    W = sum(h[0] - l[0] + sep for l, h in anchos) - sep
    x = W / 2                                   # +X queda a la izquierda de la foto
    for p, (l, h) in zip(fila, anchos):
        x -= h[0] - l[0]
        ox = x - l[0]
        if p == "Ceiba":
            cosas += [pon("CeibaTronco", ox, 0, 10), pon("CeibaCopa", ox, 0, 10), jugador(ox + 4, -12)]
        else:
            cosas.append(pon(p, ox, 2 if p == "PuenteLado" else 0, 0))
            cosas.append(jugador(ox + (0 if p in ("AcueductoArco", "PuertaVerde", "Zigurat") else (h[0] - l[0]) / 2 + 2.5), -30 if p == "Zigurat" else -8))
        x -= sep
    plan([dict(n="Hitos_hoja", ancho=3000, alto=700, fov=11.5, camara=[20, 60, -640], mira=[0, 30, 0], cosas=cosas, extra=[caja([2400, 1, 2400], [0, -0.5, 0], PASTO)],
               fondo=CIELO, brillo=.24, brilloU=.9, luz=dict(LUZ, radio=190, desde=[50, 90, -70]))])


# ───────────── el acueducto ─────────────
def agua(x, y0, y1, z, w=3.4):
    """Cascada de cubos (sólo para la foto): columna, hilos claros y espuma al pie."""
    e = [caja([1.4, y1 - y0, w], [x - 1.0, (y0 + y1) / 2, z], "#6FCBEA", neon=.55), caja([1.0, y1 - y0, w * .6], [x - 1.5, (y0 + y1) / 2, z - .2], "#A8E6FA", neon=.7)]
    for k in range(16):
        h = 2.0 + (k % 3) * 1.2
        e.append(caja([.5, h, .6], [x - 1.9 - (k % 2) * .25, y1 - 2 - k * (y1 - y0) / 17, z + ((k * 7) % 5 - 2) * .62], "#FFFFFF", neon=.8))
    e.append(caja([2.2, 1.2, w + .6], [x - .6, y1 - .2, z], "#C9F2FF", neon=.7))
    for k in range(22):
        q, d = k * 2.4, 2.2 + (k % 4) * .9
        s = 1.6 - (k % 3) * .4
        e.append(caja([s, .8 + (k % 3) * .7, s], [x - 1.5 + d * math.cos(q), y0 + .4 + (k % 3) * .3, z + d * math.sin(q)], "#FFFFFF" if k % 3 else "#C9F2FF", neon=.75))
    return e


def acueducto(n="Hitos_acueducto", camara=(-44, 3.6, -52), mira=(4, 21, 0), fov=60):
    cosas, extra = [], [caja([1600, 1, 1600], [0, -1.5, 0], PASTO)]
    x0 = -8                                                # la punta rota queda en x ≈ −8 … −16
    cosas.append(pon("AcueductoFin", x0, 0, 0))
    for k in range(4):
        cosas.append(pon("AcueductoArco", x0 + 8 + 12 + 24 * k, 0, 0))
    # estanque y río
    for t, en, c in (([40, 1, 34], [-21, -1.3, -3], "#5c4a34"), ([36, 1.2, 30], [-21, -1.05, -3], "#2A7FA8"), ([28, 1.2, 22], [-22, -1.0, -3], "#3597BE"), ([16, 1.2, 12], [-20, -0.95, -1], "#49B3D6"),
                     ([12, 1.2, 80], [-30, -1.05, -56], "#2A7FA8"), ([7, 1.2, 80], [-30, -1.0, -56], "#3597BE")):
        extra.append(caja(t, en, c))
    extra += agua(x0 - 7.5, -0.4, 32.0, 0)
    cosas.append(pon("AcueductoCaido", -17, -1.0, -2, 20))
    # el risco del este (de donde viene) y la selva
    try:
        for k, (p, z) in enumerate((("RiscoB", -42), ("RiscoAlto", 2), ("RiscoC", 46))):
            c = ficha("Riscos")[p]["centro"]
            cosas.append(dict(modelo="Riscos", solo=p, en=[112 + c[2] * 3, c[1] * 3, z - c[0] * 3], giro=-90, escala=3))
    except Exception as ex:
        print("sin riscos:", ex)
    for p, x, z, g, e in (("ArbolA", -50, 30, 0, 1.0), ("ArbolB", 26, 34, 40, 1.0), ("ArbolA", 60, 40, 90, 1.1), ("Palmera", -58, 8, 0, 1.0), ("ArbolB", -6, 44, 0, 1.0), ("MataB", -44, -14, 0, 1.2),
                          ("Helecho", -4, -22, 0, 1.2), ("MataA", 14, -14, 0, 1.2), ("ArbolC", 34, -20, 0, 1.0), ("Helecho", -40, 8, 90, 1.2), ("ArbolA", 84, -30, 200, 1.1), ("MataB", 44, -10, 50, 1.2),
                          ("PastoA", -36, -30, 0, 1.4), ("FlorA", -12, -26, 0, 1.4), ("ArbolB", 72, 20, 10, 1.0), ("ArbolA", -84, 54, 30, 1.2), ("ArbolB", -70, 24, 30, 1.1), ("MataA", -30, 14, 0, 1.2),
                          ("PastoB", -4, -36, 0, 1.4), ("Helecho", 22, 10, 0, 1.3), ("ArbolC", -62, -24, 60, 1.0)):
        cosas.append(planta(p, x, z, g, e))
    cosas.append(jugador(-20, -25, 170, 0))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=[], fondo=CIELO, brillo=.3, brilloU=.86,
               niebla=["#6f9fe0", 160, 700], luz=dict(LUZ, radio=90, desde=[-60, 90, -70], fuerza=2.6, base=.95))])


# ───────────── la ceiba ─────────────
def selva(lista):
    return [planta(p, x, z, g, e) for p, x, z, g, e in lista]


def ceiba(n="Hitos_ceiba"):
    cosas = [pon("CeibaTronco", 0, 0, 0), pon("CeibaCopa", 0, 0, 0), jugador(3, -9, 200)]
    cosas += selva((("ArbolA", -58, 30, 0, 1.2), ("ArbolB", 56, 26, 40, 1.2), ("MataB", -24, -20, 0, 1.3), ("Helecho", 22, -22, 0, 1.3), ("ArbolC", 44, -12, 0, 1.1), ("Palmera", -46, -8, 0, 1.1),
                    ("MataA", 30, -30, 0, 1.2), ("PastoA", -10, -30, 0, 1.5), ("FlorA", 12, -34, 0, 1.5), ("ArbolA", 60, 70, 100, 1.3), ("ArbolB", -80, 60, 0, 1.3), ("Hongo", -8, -22, 0, 1.5)))
    suelo = [caja([1600, 1, 1600], [0, -0.5, 0], PASTO)]
    f1 = dict(n=n + "_a", ancho=1300, alto=1300, fov=44, camara=[-58, 9, -112], mira=[2, 31, 0], cosas=cosas, extra=suelo, focos=[], fondo=CIELO, brillo=.3, brilloU=.86,
              niebla=["#6f9fe0", 200, 800], luz=dict(LUZ, radio=95, desde=[-60, 90, -70], fuerza=2.6, base=.95))
    f2 = dict(n=n + "_b", ancho=1300, alto=1300, fov=70, camara=[10, 4.5, -30], mira=[-2, 40, 4], cosas=cosas, extra=suelo, focos=[], fondo=CIELO, brillo=.34, brilloU=.86,
              luz=dict(LUZ, radio=95, desde=[-50, 110, -40], fuerza=2.6, base=1.1))
    plan([f1, f2])
    l2 = 650 if CHICA else 1300
    h = Image.new("RGB", (l2 * 2, l2))
    for i, s in enumerate("ab"):
        h.paste(Image.open(SAL / f"{n}_{s}.png").convert("RGB"), (i * l2, 0))
        (SAL / f"{n}_{s}.png").unlink()
    h.save(SAL / f"{n}.png")


# ───────────── el zigurat ─────────────
def zigurat(n="Hitos_zigurat", camara=(-41, 10, -66), mira=(1, 8.5, -6), fov=50):
    cosas = [pon("Zigurat", 0, 0, 0), jugador(-1.5, -31, 180), pon("Estela", 15, 0, -41, -12), pon("Estela", -36, 0, -8, 30)]
    cosas += selva((("ArbolA", -50, 40, 0, 1.2), ("ArbolB", 42, 34, 40, 1.2), ("ArbolA", 60, 4, 90, 1.1), ("Palmera", -46, -4, 0, 1.1), ("MataB", -32, -22, 0, 1.2), ("Helecho", 30, -34, 0, 1.2),
                    ("ArbolB", -10, 50, 0, 1.3), ("ArbolA", 16, 58, 200, 1.4), ("MataA", 40, -22, 0, 1.2), ("PastoA", -10, -44, 0, 1.4), ("FlorA", 10, -42, 0, 1.4),
                    ("ArbolB", 80, 30, 0, 1.3), ("ArbolA", -84, 20, 60, 1.3), ("Helecho", -26, -40, 30, 1.2), ("ArbolB", -60, 70, 0, 1.4), ("MataB", 54, -30, 0, 1.2), ("ArbolC", -64, -20, 0, 1.0),
                    ("PastoB", 18, -36, 0, 1.4), ("MataA", -40, -38, 0, 1.1)))
    try:
        ficha("CofreRaro")
        cosas.append(dict(modelo="CofreRaro", en=[0, 16, 0], giro=0))
    except Exception as ex:
        print("sin cofre:", ex)
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=[caja([1600, 1, 1600], [0, -0.5, 0], PASTO)], focos=[], fondo=CIELO, brillo=.3, brilloU=.86,
               niebla=["#6f9fe0", 200, 800], luz=dict(LUZ, radio=80, desde=[-60, 90, -70], fuerza=2.6, base=.95))])


def puente(n="Hitos_p_puente"):
    """Los dos costados con una losa de prueba y el río (para revisar cómo embona)."""
    cosas = [pon("PuenteLado", 0, 0, -5 - 1.8, 0), pon("PuenteLado", 0, 0, 5 + 1.8, 180), jugador(0, 0, 90, 3.6), jugador(-30, -10, 120)]
    extra = [caja([1600, 1, 1600], [0, -2.5, 0], "#5c4a34"), caja([34, 2, 300], [0, -1.9, 0], "#2E8FB5", a=.85), caja([24.2, .6, 10], [0, 3.3, 0], "#b79a68")]
    for s in (-1, 1):
        extra.append(caja([13.5, .6, 10], [s * 18.5, 1.5, 0], "#b79a68", rot=[0, 0, s * -15.5]))
        extra.append(caja([400, 2, 400], [s * 217, -1, 0], PASTO))
    plan([dict(n=n, ancho=1600, alto=1000, fov=40, camara=[-34, 14, -52], mira=[0, 3, 0], cosas=cosas, extra=extra, focos=[], fondo=CIELO, brillo=.3, brilloU=.86,
               luz=dict(LUZ, radio=60, desde=[-60, 90, -70], fuerza=2.6, base=.95))])


def puerta(n="Hitos_p_puerta"):
    cosas = [pon("PuertaVerde", 0, 0, 0), jugador(2, -4, 180)]
    cosas += selva((("ArbolA", -36, 10, 0, 1.4), ("ArbolB", 34, 12, 40, 1.4), ("MataB", -26, -8, 0, 1.3), ("Helecho", 24, -10, 0, 1.3), ("ArbolA", 10, 40, 0, 1.5), ("ArbolB", -14, 50, 0, 1.5)))
    plan([dict(n=n, ancho=1500, alto=1100, fov=44, camara=[-20, 7, -58], mira=[0, 14, 0], cosas=cosas, extra=[caja([1600, 1, 1600], [0, -0.5, 0], PASTO)], focos=[], fondo=CIELO, brillo=.3, brilloU=.86,
               niebla=["#6f9fe0", 200, 800], luz=dict(LUZ, radio=60, desde=[-60, 90, -70], fuerza=2.6, base=.95))])


def cerca():
    """Tres acercamientos para revisar la riqueza de cerca: cabezas del zigurat, cueva de la ceiba y pilar del acueducto."""
    suelo = [caja([900, 1, 900], [0, -0.5, 0], PASTO)]
    base = dict(ancho=900, alto=700, extra=suelo, focos=[], fondo=CIELO, brillo=.3, brilloU=.86, luz=dict(LUZ, radio=40, desde=[-60, 90, -70], fuerza=2.6, base=.95))
    fs = [dict(base, n="Hitos_c_zigurat", fov=50, camara=[-13, 5.5, -41], mira=[1, 5, -22], cosas=[pon("Zigurat", 0, 0, 0), jugador(-1, -30, 200)]),
          dict(base, n="Hitos_c_ceiba", fov=55, camara=[-7, 5, -24], mira=[1, 6, 0], cosas=[pon("CeibaTronco", 0, 0, 0), pon("CeibaCopa", 0, 0, 0), jugador(3.5, -9.5, 200)]),
          dict(base, n="Hitos_c_arco", fov=55, camara=[-6, 5, -22], mira=[6, 10, 0], cosas=[pon("AcueductoArco", 0, 0, 0), pon("AcueductoArco", 24, 0, 0), jugador(3, -7, 200)])]
    plan(fs)
    h = Image.new("RGB", (2700, 700))
    for i, f in enumerate(fs):
        h.paste(Image.open(SAL / f"{f['n']}.png").convert("RGB"), (i * 900, 0))
        (SAL / f"{f['n']}.png").unlink()
    h.save(SAL / "Hitos_p_cerca.png")


def fachada_cosas():
    """La fachada del templo montada como en el juego: puerta de 25 en medio; a cada lado jamba, muro bajo, muro y torre (la de −X hundida 8)."""
    cosas = []
    for s, jamba in ((1, "TemploJamba"), (-1, "TemploJambaB")):
        cosas += [pon(jamba, s * 20.55, 0, 0), pon("TemploMuroBajo", s * 38, 0, 0), pon("TemploMuro", s * 60, 0, 0), pon("TemploTorre", s * 80, -8 if s < 0 else 0, 0)]
    cosas.append(pon("TemploCaido", 94, 0, -2, 0))
    extra = [caja([1600, 1, 1600], [0, -0.5, 0], PASTO), caja([22, 1, 200], [0, -0.42, -100], "#9a8a66"), caja([25, 1, 12], [0, -0.38, 0], "#8a7a58")]
    for s in (-1, 1):                                   # los pebeteros que pone el juego (de utilería)
        extra += [caja([4.5, 3, 4.5], [s * 16.1, 15.5, 0], "#6f6450"), caja([3.2, 1.6, 3.2], [s * 16.1, 17.6, 0], "#FF9A2A", neon=.9)]
    return cosas, extra


def fachada():
    cosas, extra = fachada_cosas()
    arboles = selva((("ArbolA", -70, 40, 0, 1.3), ("ArbolB", 50, 44, 40, 1.3), ("ArbolA", 100, 30, 90, 1.2), ("ArbolB", -104, 24, 0, 1.3), ("MataB", -40, -14, 0, 1.2), ("Helecho", 46, -12, 0, 1.2),
                     ("MataA", 70, -10, 0, 1.2), ("PastoA", -22, -20, 0, 1.4), ("Helecho", -66, -9, 30, 1.2), ("ArbolB", 10, 60, 0, 1.4), ("FlorA", 24, -22, 0, 1.4), ("MataA", -90, -12, 0, 1.2)))
    base = dict(extra=extra, focos=[], fondo=CIELO, brillo=.3, brilloU=.86, niebla=["#6f9fe0", 260, 900])
    fs = [dict(base, n="Hitos_f_a", ancho=2400, alto=900, fov=33, camara=[0, 9, -128], mira=[0, 17, 0], cosas=cosas + arboles + [jugador(2, -40, 0)], luz=dict(LUZ, radio=110, desde=[-50, 90, -80], fuerza=2.6, base=.95)),
          dict(base, n="Hitos_f_b", ancho=1200, alto=800, fov=55, camara=[36, 6, -40], mira=[66, 19, 0], cosas=cosas + arboles + [jugador(50, -18, 30)], luz=dict(LUZ, radio=80, desde=[-50, 90, -80], fuerza=2.6, base=.95)),
          dict(base, n="Hitos_f_c", ancho=1200, alto=800, fov=60, camara=[30, 8, 56], mira=[58, 15, 0], cosas=cosas + arboles + [jugador(44, 26, 200)], luz=dict(LUZ, radio=90, desde=[50, 90, 80], fuerza=2.6, base=.95))]
    plan(fs)
    w, h = fs[0]["ancho"], fs[0]["alto"]
    hj = Image.new("RGB", (w, h + fs[1]["alto"]))
    hj.paste(Image.open(SAL / "Hitos_f_a.png").convert("RGB"), (0, 0))
    hj.paste(Image.open(SAL / "Hitos_f_b.png").convert("RGB"), (0, h))
    hj.paste(Image.open(SAL / "Hitos_f_c.png").convert("RGB"), (w // 2, h))
    for q in "abc":
        (SAL / f"Hitos_f_{q}.png").unlink()
    hj.save(SAL / "Hitos_fachada.png")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if "tmp" in sys.argv:
        DONDE[F] = SAL / "Hitos_tmp" / F
    if que == "pieza":
        for p in sys.argv[2].split(","):
            una(["CeibaTronco", "CeibaCopa"] if p == "Ceiba" else p, n=f"Hitos_p_{p}")
    if que == "lejos":
        for p in sys.argv[2].split(","):
            lejos(["CeibaTronco", "CeibaCopa"] if p == "Ceiba" else p, n=f"Hitos_l_{p}")
    if que in ("hoja", "todo"):
        hoja()
    if que in ("acueducto", "todo"):
        acueducto()
    if que in ("ceiba", "todo"):
        ceiba()
    if que in ("zigurat", "todo"):
        zigurat()
    if que == "puente":
        puente()
    if que == "cerca":
        cerca()
    if que in ("fachada", "todo"):
        fachada()
    if que == "puerta":
        puerta()
