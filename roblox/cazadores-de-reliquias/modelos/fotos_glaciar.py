"""Fotos del Valle del Coloso Dormido (modelo `Glaciar`).
Uso: fotos_glaciar.py [pieza Nombre[,…] | cerca Nombre[,…] | coloso | llegada | lugares | hoja | cara | choques Nombre[,…]] [tmp] [chica]
`tmp` usa sal/Glaciar_tmp/Glaciar.glb (pruebas). El visor no sabe de transparencias: lo que lleva `ColosoVidrio` se toma dos veces
(con y sin el vidrio) y se mezclan las dos fotos al 45 % (es exacto, porque el vidrio no tiene nada medio transparente delante)."""
import json
import math
import sys

import numpy as np
from PIL import Image

import fotos_gigantes as f
from fotos_gigantes import caja, jugador, como_jugador, SAL

F = "Glaciar"
f.F, f.TMP = F, SAL / "Glaciar_tmp"
f.DONDE = {F: (f.TMP if "tmp" in sys.argv else SAL) / F}
f.caja_de.__defaults__, f.pon.__defaults__ = (F, 2.0), (0, 0, 0, 0, F, None)
TMP, CHICA, pon, caja_de, plan = f.TMP, f.CHICA, f.pon, f.caja_de, f.plan
SUF = "_p" if "tmp" in sys.argv else ""
NOCHE = "#111A40"
NIEVE = "#B4C8E8"
# luz de luna: fría y clara, con un poco de verde agua de la aurora por detrás
LUNA = dict(desde=[-40, 70, -64], radio=120, sol="#d6e4ff", fuerza=2.3, base=1.0, cielo="#a8c0f0", piso="#5c6ea0", contra="#57E8D8", contraF=0.55, contraDesde=[36, 30, 40])
NEUTRA = dict(desde=[-46, 62, -56], radio=120, sol="#f4f6ff", fuerza=2.5, base=1.0, cielo="#cfdcf0", piso="#56607c", contra="#9fd0ff", contraF=0.8, contraDesde=[30, 22, 40])
FONDO = "#39466e"
COLOSO = ["ColosoHielo", "ColosoCabeza", "ColosoTorso", "ColosoBrazoD", "ColosoBrazoI", "ColosoPiernas"]
PIEZAS = ["ColosoHielo", "ColosoVidrio", "ColosoCabeza", "ColosoTorso", "ColosoBrazoD", "ColosoBrazoI", "ColosoPiernas", "LosaHieloA", "LosaHieloB", "LosaHieloC", "RiscoNieveA", "RiscoNieveB", "RiscoNieveC",
          "CascadaHelada", "CuevaHielo", "RepisaHielo", "EstatuaHieloA", "EstatuaHieloB", "GrietaHelada", "CristalA", "CristalB", "CristalC", "CarambanosA", "CarambanosB"]
CUELGA = dict(RepisaHielo=7.0, CarambanosA=9.0, CarambanosB=6.0)
PISO = caja([1800, 1, 1800], [0, -0.52, 0], NIEVE)


def coloso(x=0, y=0, z=0, giro=0, vidrio=True, sube=0.0, cabeza=0.0):
    """Las siete piezas en el mismo origen. sube = cuánto suben pecho y hombros (respira); cabeza = grados que cabecea."""
    c = [pon(p, x, y + (sube if p in ("ColosoTorso", "ColosoBrazoD", "ColosoBrazoI", "ColosoCabeza") else 0), z, giro) for p in COLOSO]
    if vidrio:
        c.append(pon("ColosoVidrio", x, y, z, giro))
    return c


def con_vidrio(fs, nombre_plan, opaco=0.45, sal=None):
    """Toma cada foto con y sin `ColosoVidrio` y las mezcla."""
    sal = sal or TMP
    sin = []
    for q in fs:
        s = dict(q, n=q["n"] + "_sv", cosas=[c for c in q["cosas"] if c.get("solo") != "ColosoVidrio"])
        sin.append(s)
    plan(fs + sin, nombre_plan, sal)
    for q in fs:
        A = np.asarray(Image.open(sal / f"{q['n']}.png").convert("RGB")).astype(np.float32)
        B = np.asarray(Image.open(sal / f"{q['n']}_sv.png").convert("RGB")).astype(np.float32)
        Image.fromarray((A * opaco + B * (1 - opaco)).round().astype(np.uint8)).save(sal / f"{q['n']}.png")
        (sal / f"{q['n']}_sv.png").unlink()


def una(p, giros=(0, 38, 90, 180), lado=640, sube=12):
    y0 = CUELGA.get(p, 0)
    lo, hi = caja_de(p)
    lo, hi = [lo[0], lo[1] + y0, lo[2]], [hi[0], hi[1] + y0, hi[2]]
    n = f"p_{p}"
    tam = [b - a for a, b in zip(lo, hi)]
    orto = 1.1 * max(max(tam), 0.8 * math.hypot(tam[0], tam[2])) + 1.5
    c = [(a + b) / 2 for a, b in zip(lo, hi)]
    fs = []
    for i, g in enumerate(giros):
        a, q = math.radians(g), math.radians(sube)
        cam = [c[0] - 300 * math.sin(a) * math.cos(q), c[1] + 300 * math.sin(q), c[2] - 300 * math.cos(a) * math.cos(q)]
        ex = [PISO] if p not in ("ColosoCabeza", "ColosoTorso", "ColosoBrazoD", "ColosoBrazoI") else []
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=cam, mira=c, cosas=[pon(p, 0, y0, 0), jugador(hi[0] + 3, lo[2] + 2)], fondo=FONDO, brillo=.22, brilloU=.9, ambiente=.45,
                       extra=ex, luz=dict(NEUTRA, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs, f"plan_{n}", TMP)
    l2 = lado // 2 if CHICA else lado
    h = Image.new("RGB", (l2 * 2, l2 * 2))
    for i in range(4):
        h.paste(Image.open(TMP / f"{n}_{i}.png").convert("RGB"), ((i % 2) * l2, (i // 2) * l2))
        (TMP / f"{n}_{i}.png").unlink()
    h.save(TMP / f"{n}.png")
    print("foto", TMP / f"{n}.png")


def aurora(z=170, y=100, ancho=700):
    """Cortinas de aurora al fondo (sólo para la foto: en el juego las pone el cielo)."""
    ex = []
    r = np.random.default_rng(3)
    n = 150
    for i in range(n):
        x = -ancho / 2 + ancho * i / (n - 1)
        h = 46 + 30 * math.sin(i * 0.11) + 14 * math.sin(i * 0.53) + r.uniform(-6, 6)
        yy = y + 22 * math.sin(i * 0.045 + 1) - h * 0.2
        ex.append(dict(g="plano", t=[ancho / n + 0.2, h], en=[x, yy, z], rot=[0, 180, 0], c="#3fd8c4", neon=0.55 + 0.25 * math.sin(i * 0.31), a=.3))
        ex.append(dict(g="plano", t=[ancho / n + 0.2, h * 0.28], en=[x, yy - h * 0.36, z - 1], rot=[0, 180, 0], c="#a8fff0", neon=0.8, a=.35))
    return ex


def valle_cosas(cerca=True):
    """El coloso al fondo con dos losas a cada lado."""
    c = coloso(0, 0, 0)
    c += [pon("LosaHieloA", -58, 0, -6, 12), pon("LosaHieloB", -76, 0, -16, -10), pon("LosaHieloA", 57, 0, -4, 170), pon("LosaHieloB", 75, 0, -15, 20), pon("LosaHieloC", 50, 0, -26, 200), pon("LosaHieloC", -47, 0, -24, 20)]
    return c


def foto_coloso():
    """De frente y un poco de lado, el Jugador al pie a 24 studs, vidrio al 45 %, dos losas a cada lado."""
    fs = [dict(n="g_coloso", ancho=1600, alto=1100, fov=38, camara=[16, 10, -168], mira=[1, 33, -14], cosas=valle_cosas() + [jugador(0, -52, 180)], extra=[PISO] + aurora(), fondo=NOCHE, brillo=.3, brilloU=.86,
               ambiente=.35, niebla=["#1A2A5C", 160, 620], luz=dict(LUNA, radio=110), focos=[dict(c="#57E8D8", f=120, r=120, en=[60, 50, 40]), dict(c="#8fb0ff", f=90, r=90, en=[0, 20, -70])])]
    con_vidrio(fs, "plan_coloso")
    Image.open(TMP / "g_coloso.png").save(SAL / f"Glaciar_coloso{SUF}.png")
    (TMP / "g_coloso.png").unlink()
    print("foto", SAL / f"Glaciar_coloso{SUF}.png")


def foto_cara():
    """De trabajo: el coloso sin vidrio, cabeza y pecho de cerca."""
    fs = [dict(n="g_cara0", ancho=900, alto=900, orto=62, camara=[0, 30, -300], mira=[0, 29, -14], cosas=coloso(vidrio=False), extra=[PISO], fondo=FONDO, brillo=.25, brilloU=.9, ambiente=.5, luz=dict(NEUTRA, radio=60)),
          dict(n="g_cara1", ancho=900, alto=900, orto=34, camara=[-90, 52, -260], mira=[0, 44, -17], cosas=[c for c in coloso(vidrio=False) if c["solo"] != "ColosoHielo"], fondo=FONDO, brillo=.25, brilloU=.9, ambiente=.5, luz=dict(NEUTRA, radio=40)),
          dict(n="g_cara2", ancho=900, alto=900, orto=62, camara=[200, 60, -220], mira=[0, 29, -14], cosas=[c for c in coloso(vidrio=False) if c["solo"] != "ColosoHielo"], fondo=FONDO, brillo=.25, brilloU=.9, ambiente=.5, luz=dict(NEUTRA, radio=60)),
          dict(n="g_cara3", ancho=900, alto=900, orto=62, camara=[-60, 50, 300], mira=[0, 29, -14], cosas=[c for c in coloso(vidrio=False, sube=0.6) if c["solo"] != "ColosoHielo"], fondo=FONDO, brillo=.25, brilloU=.9, ambiente=.5, luz=dict(NEUTRA, radio=60))]
    plan(fs, "plan_cara", TMP)
    f.junta([q["n"] for q in fs], f"Glaciar_tmp/cara", 2)


def hoja(n=None):
    """Todas en fila con el Jugador, sin encimar: tres renglones, cada uno a su escala."""
    filas = [(["ColosoHielo", "ColosoVidrio", "ColosoTorso", "ColosoCabeza", "ColosoBrazoD", "ColosoBrazoI", "ColosoPiernas"], 6, {}, 78),
             (["RiscoNieveA", "RiscoNieveB", "RiscoNieveC", "LosaHieloA", "LosaHieloB", "LosaHieloC", "CascadaHelada"], 7, dict(LosaHieloA=-25, LosaHieloB=-25, LosaHieloC=-25, CascadaHelada=-30), 56),
             (["CuevaHielo", "GrietaHelada", "EstatuaHieloA", "EstatuaHieloB", "CristalA", "CristalB", "CristalC", "RepisaHielo", "CarambanosA", "CarambanosB"], 9, dict(CuevaHielo=-20, GrietaHelada=-15, EstatuaHieloA=-20, EstatuaHieloB=-20), 34)]
    fs = []
    for k, (ps, sube, giros, alto) in enumerate(filas):
        x, cosas = 0.0, []
        for p in ps:
            lo, hi = caja_de(p)
            g = giros.get(p, 0)
            q = math.radians(g)
            es = [(X * math.cos(q) + Z * math.sin(q), -X * math.sin(q) + Z * math.cos(q)) for X in (lo[0], hi[0]) for Z in (lo[2], hi[2])]
            x0, x1, z0 = min(e[0] for e in es), max(e[0] for e in es), min(e[1] for e in es)
            y = CUELGA.get(p, 0) + (6 if p.startswith("Carambanos") else 0) - (lo[1] if p.startswith("Coloso") and p not in ("ColosoHielo", "ColosoVidrio") else 0)
            x -= x1
            cosas.append(pon(p, x, y, 0, g))
            jx = x + x0 - 2.6
            cosas.append(jugador(jx, max(z0 + 2, -14), 180))
            x = jx - 3.4
        W = -x + 3
        cx, t = x / 2 + 1.5, math.radians(sube)
        cy = alto / 2 - 4
        fs.append(dict(n=f"g_hoja{k}", ancho=2800, alto=int(2800 * alto / W), orto=alto, camara=[cx, cy + 300 * math.tan(t), -300], mira=[cx, cy, 0], cosas=cosas, fondo=FONDO, brillo=.22, brilloU=.9,
                       extra=[caja([1800, 1, 200], [0, -0.52, -40], NIEVE)], luz=dict(NEUTRA, radio=W * .56, desde=[-46, 66, -70])))
    plan(fs, "plan_hoja", TMP)
    f.junta([q["n"] for q in fs], n or "Glaciar_hoja" + SUF, 1)


def riscos_valle():
    """Riscos a los dos lados del valle y detrás del coloso, traslapados 2 studs."""
    c, r = [], np.random.default_rng(2)
    T = ["RiscoNieveA", "RiscoNieveB", "RiscoNieveC"]
    for i in range(7):
        z = -262 + i * 42
        c.append(pon(T[(i * 2) % 3], -92 - 6 * math.sin(i * 1.3), 0, z, -90))
        c.append(pon(T[(i * 2 + 1) % 3], 92 + 6 * math.sin(i * 1.7), 0, z, 90))
    for i in range(-3, 4):
        if i:
            c.append(pon(T[(i + 3) % 3], i * 42 + (20 if i > 0 else -20), 0, 14 + 6 * abs(i), 0))
    return c


def foto_llegada():
    """Con la cámara del juego (13 atrás del Jugador, 8 de alto, 20° hacia abajo, campo de 70°) a 215 studs del coloso."""
    z = -28 - 215
    fs = [dict(n="g_llegada", ancho=1600, alto=900, cosas=valle_cosas() + riscos_valle() + [jugador(0, z, 180), pon("CristalA", -24, 0, z + 30, 20), pon("CristalB", 18, 0, z + 44, 0), pon("EstatuaHieloA", -30, 0, -70, 160),
               pon("EstatuaHieloB", 26, 0, -86, 200), pon("CristalA", 44, 0, -50, 60)], extra=[PISO] + aurora(260, 150, 1100), fondo=NOCHE, brillo=.3, brilloU=.86, ambiente=.35,
               niebla=["#1A2A5C", 260, 900], luz=dict(LUNA, radio=150), **como_jugador(0, z, 0, 0, atras=13, alto=8, baja=20))]
    con_vidrio(fs, "plan_llegada")
    Image.open(TMP / "g_llegada.png").save(SAL / f"Glaciar_llegada{SUF}.png")
    (TMP / "g_llegada.png").unlink()
    print("foto", SAL / f"Glaciar_llegada{SUF}.png")


def foto_lugares():
    """Cascada (contra un risco, con su pasillo), cueva y grieta, con el Jugador en cada una."""
    k = dict(ancho=1000, alto=820, fondo=NOCHE, brillo=.3, brilloU=.86, ambiente=.4, niebla=["#1A2A5C", 200, 700])
    fs = [dict(k, n="g_lug0", cosas=[pon("CascadaHelada", 0, 0, 0), pon("RiscoNieveA", -34, 0, 1), pon("RiscoNieveC", 8, 0, 2), pon("RiscoNieveB", 50, 0, 1), jugador(-19, -6, 60), pon("CristalB", 16, 0, -18, 30),
                                  pon("CarambanosA", -22, 30, -15.5)],
               extra=[PISO], luz=dict(LUNA, radio=60), fov=70, camara=[-36, 9, -36], mira=[-4, 13, -5]),
          dict(k, n="g_lug1", cosas=[pon("CuevaHielo", 0, 0, 0), jugador(0, -20, 180), pon("CristalC", -9, 0, -15), pon("LosaHieloC", 28, 0, 6, 30), pon("EstatuaHieloB", -24, 0, -6, 150)], extra=[PISO], luz=dict(LUNA, radio=60),
               focos=[dict(c="#57E8D8", f=60, r=30, en=[0, 6, 0])], **como_jugador(4, -27, -8, 0, atras=13, alto=8, baja=6)),
          dict(k, n="g_lug2", fondo="#27402E", niebla=["#27402E", 200, 700], cosas=[pon("GrietaHelada", 0, 0, 0), jugador(-4, -16, 180)], extra=[caja([900, 1, 900], [0, -0.52, 0], "#5E7A46")],
               luz=dict(NEUTRA, sol="#fff0d0", radio=60), focos=[dict(c="#57E8D8", f=80, r=30, en=[0, 6, -8])], **como_jugador(-5, -22, 12, 0, atras=13, alto=8, baja=2))]
    plan(fs, "plan_lugares", TMP)
    f.junta([q["n"] for q in fs], f"Glaciar_lugares{SUF}", 3)


def fila(ps, alto, giro=-25, sube=9, n="fila", ancho=2000):
    """De trabajo: unas cuantas piezas en fila, grandes."""
    x, cosas = 0.0, []
    for p in ps:
        lo, hi = caja_de(p)
        q = math.radians(giro)
        es = [(X * math.cos(q) + Z * math.sin(q), -X * math.sin(q) + Z * math.cos(q)) for X in (lo[0], hi[0]) for Z in (lo[2], hi[2])]
        x0, x1, z0 = min(e[0] for e in es), max(e[0] for e in es), min(e[1] for e in es)
        x -= x1
        cosas.append(pon(p, x, CUELGA.get(p, 0) + (4 if p.startswith("Carambanos") else 0), 0, giro))
        jx = x + x0 - 2.4
        cosas.append(jugador(jx, z0 + 1, 180))
        x = jx - 3.0
    W = -x + 2
    cx, t = x / 2 + 1, math.radians(sube)
    fs = [dict(n=n, ancho=ancho, alto=int(ancho * alto / W), orto=alto, camara=[cx, alto / 2 - 2 + 300 * math.tan(t), -300], mira=[cx, alto / 2 - 2, 0], cosas=cosas, fondo=FONDO, brillo=.22, brilloU=.9,
               extra=[caja([1800, 1, 300], [0, -0.52, -40], NIEVE)], luz=dict(NEUTRA, radio=W * .56, desde=[-46, 66, -70]))]
    plan(fs, "plan_fila", TMP)
    print("foto", TMP / f"{n}.png")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que == "pieza":
        for p in (PIEZAS if sys.argv[2] == "todas" else sys.argv[2].split(",")):
            una(p)
    if que == "fila":
        fila(sys.argv[2].split(","), float(sys.argv[3]), float(sys.argv[4]) if len(sys.argv) > 4 and sys.argv[4].lstrip("-").isdigit() else -25)
    for n, g in dict(coloso=foto_coloso, cara=foto_cara, hoja=hoja, llegada=foto_llegada, lugares=foto_lugares).items():
        if que == n:
            g()
