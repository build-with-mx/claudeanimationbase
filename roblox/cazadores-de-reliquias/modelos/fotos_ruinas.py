"""Fotos de ruinas y campamento. Uso: fotos_ruinas.py [ruinas|campamento|escena|cerca nombre P1,P2 [Modelo dist alto]|pieza Modelo Nombre|todo]"""
import json, math, subprocess, sys
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
CIELO = "#3D7BD9"
PASTO = "#5c8f3a"
FICHAS = {}


def plan(fotos, n="Ruinas_plan"):
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    (SAL / f"{n}.json").write_text(json.dumps(dict(modelos={m: str(SAL / m) for m in usados}, fotos=fotos)))
    subprocess.run(["nice", "-n", "10", "node", str(AQUI / "visor.mjs"), str(SAL / f"{n}.json"), str(SAL), "0", "1"])
    (SAL / f"{n}.json").unlink()


def ficha(modelo):
    if modelo not in FICHAS:
        FICHAS[modelo] = {z["nombre"]: z for z in json.loads((SAL / f"{modelo}.json").read_text())["piezas"]}
    return FICHAS[modelo]


def pon(modelo, pieza, x, y, z, giro=0, escala=1.0, luces=None):
    """Una pieza suelta con su origen en (x, y, z)."""
    c = ficha(modelo)[pieza]["centro"]
    q = math.radians(giro)
    cx, cz = c[0] * math.cos(q) + c[2] * math.sin(q), -c[0] * math.sin(q) + c[2] * math.cos(q)
    d = dict(modelo=modelo, solo=pieza, en=[x + cx * escala, y + c[1] * escala, z + cz * escala], giro=giro, escala=escala)
    if luces:
        d["luces"] = luces
    return d


def caja(t, en, c, **k):
    return dict(g="caja", t=t, en=en, c=c, **k)


def jugador(x, z, giro=180):
    return dict(modelo="Jugador", en=[x, 0, z], giro=giro)


LUZ = dict(desde=[-40, 70, -60], radio=120, fuerza=2.7, base=1.0, cielo="#c9d8f5", piso="#59604a")


def ancho(modelo, p):
    z = ficha(modelo)[p]
    return 2 * max(abs(z["centro"][0] - z["tam"][0] / 2), abs(z["centro"][0] + z["tam"][0] / 2))


def fila(modelo, nombres, z, x0=0, sep=2.0, giro=0):
    cosas, x = [], x0
    for p in nombres:
        w = ancho(modelo, p)
        x += w / 2
        cosas.append(pon(modelo, p, -x, 0, z, giro))
        x += w / 2 + sep
    return cosas, x


def hoja(modelo, filas, n, cam=(30, -150), mira_y=9, fov=24, tam=(2600, 1300), sep=2.5):
    cosas, W = [], 0
    for nombres, z in filas:
        W = max(W, fila(modelo, nombres, z, 0, sep)[1])
    for k, (nombres, z) in enumerate(filas):
        x = fila(modelo, nombres, z, 0, sep)[1]
        cosas += fila(modelo, nombres, z, (W - x) / 2, sep)[0]
        if k == 0:
            cosas.append(jugador(-(W - x) / 2 + 3, z))
    plan([dict(n=n, ancho=tam[0], alto=tam[1], fov=fov, camara=[-W / 2 - 6, cam[0], cam[1]], mira=[-W / 2, mira_y, (filas[0][1] + filas[-1][1]) / 2], cosas=cosas, extra=[caja([600, 1, 600], [-W / 2, -0.5, 0], PASTO)],
               fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(LUZ, radio=max(40, W * .55), desde=[40, 70, -60]))])


def cerca(n, nombres, modelo="Ruinas", dist=30, alto=10, sep=1.5, mira_y=4, ancho_px=2000, alto_px=1000, giro=0, fov=26):
    """Fila vista de cerca con el jugador, para revisar."""
    c, x = fila(modelo, nombres, 0, 5, sep, giro)
    dist = max(dist, x * 1.12)
    plan([dict(n=n, ancho=ancho_px, alto=alto_px, fov=fov, camara=[-x / 2 - 4, alto + dist * .12, -dist], mira=[-x / 2 - 2, mira_y, 0], cosas=c + [jugador(-1, 0)], extra=[caja([400, 1, 400], [0, -0.5, 0], PASTO)],
               fondo=CIELO, brillo=.22, brilloU=.9, luz=dict(LUZ, radio=max(20, x * .7), desde=[30, 60, -50]))])


def una(modelo, pieza, n=None, giros=(0, 40, 90, 180), lado=700, sube=18):
    """Hoja 2×2 de una pieza: frente, tres cuartos, costado y espalda."""
    z = ficha(modelo)[pieza]
    orto = 1.15 * max(z["tam"]) + 2
    n = n or f"{modelo}_{pieza}"
    cy = z["centro"][1]
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{n}_{i}", ancho=lado, alto=lado, orto=orto, camara=[-200 * math.sin(a), cy + 200 * math.tan(math.radians(sube)), -200 * math.cos(a)], mira=[0, cy, 0],
                       cosas=[pon(modelo, pieza, 0, 0, 0), dict(modelo="Jugador", en=[z["tam"][0] / 2 + 3, 0, 0], giro=180)], fondo=CIELO, brillo=.22, brilloU=.9,
                       extra=[caja([400, 1, 400], [0, -0.5, 0], PASTO)], luz=dict(LUZ, radio=orto * .8, desde=[60 * math.sin(a + .6), 70, -60 * math.cos(a + .6)])))
    plan(fs)
    h = Image.new("RGB", (lado * 2, lado * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{n}_{i}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{n}_{i}.png").unlink()
    h.save(SAL / f"{n}.png")


def hoja_ruinas():
    hoja("Ruinas", [(["Farol", "Cristal", "Antorcha", "Pebetero", "Losas", "Escombro", "MuroC", "Grada", "PiedraEspada", "Caida"], -74),
                    (["Basa", "Fuste", "FusteLiso", "FusteRoto", "Capitel", "Altar", "Mano", "Obelisco"], -42),
                    (["MuroB", "MuroA", "Guardian", "Cabeza"], -4),
                    (["ArcoRoto", "Arco"], 36)], "Ruinas_hoja", cam=(120, -300), mira_y=10, fov=17, tam=(2600, 1500), sep=4)


def hoja_campamento():
    hoja("Campamento", [(["ArmaA", "ArmaB", "Vasija", "Caja", "Barril", "Huesos", "Botin", "Fogata", "Lapida", "Jaula", "Caldero", "Yunque"], -16),
                        (["Totem", "Menhir", "Estandarte", "TapaSarcofago", "Sarcofago", "Tienda", "Horno"], 8)], "Campamento_hoja", cam=(48, -140), mira_y=6, fov=16, tam=(2600, 1000), sep=3.0)


def llama(x, y, z, k=1.0):
    """Llama de cubos sólo para la foto (en el juego es partícula)."""
    e = []
    for dy, w, c, n in ((0, 1.5, "#FF5A12", 1.0), (.7, 1.1, "#FF8E1C", 1.05), (1.5, .75, "#FFC03A", 1.1), (2.2, .4, "#FFE890", 1.15)):
        e.append(caja([w * k, 1.0 * k, w * k], [x + (.12 if dy in (.7, 2.2) else -.1) * k, y + (dy + .4) * k, z], c, neon=n, rot=[0, 20 * dy, 0]))
    return e


def columna(x, z, partes, giro=0):
    cosas, y = [], 0
    for p in partes:
        cosas.append(pon("Ruinas", p, x, y, z, giro))
        y += {"Basa": 4, "Fuste": 10, "FusteLiso": 10, "FusteRoto": 8, "Capitel": 5}[p]
    return cosas


def escena(n="Ruinas_escena", camara=(2, 14, -64), mira=(0, 11, 20), fov=46, natural=True):
    R = "Ruinas"
    cosas, extra, focos = [], [], []
    for i in range(-3, 4):  # piso de losas del templo
        for j in range(-2, 5):
            if abs(i) == 3 and j in (-2, 4):
                continue
            cosas.append(dict(modelo=("LosaA", "LosaB", "LosaC")[(i * 2 + j) % 3], en=[i * 16, 0, j * 16], giro=90 * ((i + 2 * j) % 4)))
    extra.append(caja([900, 1, 900], [0, -0.7, 0], PASTO))
    cosas += [pon(R, "Arco", 0, 0, 44), pon(R, "Altar", 0, 0, 14), pon(R, "Grada", 0, 0, 2.5), pon(R, "Cristal", 0, 2.5, 14)]
    cosas += columna(-28, 2, ["Basa", "Fuste", "FusteLiso", "Capitel"]) + columna(28, 2, ["Basa", "FusteLiso", "FusteRoto"], 90)
    cosas += columna(-28, 26, ["Basa", "FusteLiso", "Fuste", "Fuste", "Capitel"], 90) + columna(28, 26, ["Basa", "Fuste", "FusteLiso", "Capitel"], 180)
    cosas += columna(-40, 40, ["Basa", "FusteRoto"], 180) + columna(40, 42, ["Basa", "Fuste", "Fuste", "FusteLiso", "Capitel"])
    cosas += [pon(R, "Cabeza", 47, 0, 4, 30), pon(R, "Guardian", 27, 0, 42, 0), pon(R, "Guardian", -27, 0, 42, 0), pon(R, "Mano", -38, 0, -22, -25), pon(R, "Obelisco", -46, 0, 58, 0)]
    cosas += [pon(R, "MuroA", 56, 0, 14, 80), pon(R, "MuroB", -56, 0, 12, 100), pon(R, "MuroC", -20, 0, -40, 20), pon(R, "Caida", -22, 0, -8, 25), pon(R, "Escombro", 16, 0, -10, 0), pon(R, "Escombro", 38, 0, 28, 120),
              pon(R, "Losas", 14, 0, -40, 0), pon(R, "Losas", -34, 0, -44, 90), pon(R, "Losas", 52, 0, -36, 200), pon(R, "ArcoRoto", 62, 0, 52, 70), pon(R, "PiedraEspada", -58, 0, 22, 15), pon(R, "Farol", -9, 0, -24), pon(R, "Farol", 9, 0, -24)]
    for x, z in ((-11, -10), (11, -10), (-11, 30), (11, 30)):
        cosas.append(pon(R, "Antorcha", x, 0, z))
        extra += llama(x, 7.0, z, .8)
        focos.append(dict(en=[x, 9, z], c="#FF9A3A", f=60, r=26))
    for x in (-14, 14):
        cosas.append(pon(R, "Pebetero", x, 2.5, 14 - 13 if False else 3))
    for x in (-36, 36):
        cosas.append(pon(R, "Pebetero", x, 0, 30))
        extra += llama(x, 5.4, 30, 1.5)
        focos.append(dict(en=[x, 9, 30], c="#FF9A3A", f=80, r=30))
    cosas = [c for c in cosas if not (c.get("solo") == "Pebetero" and c["en"][1] > 3 and abs(c["en"][0]) < 20)]
    if natural:
        try:
            for k, (p, x) in enumerate((("RiscoCara", -88), ("RiscoA", -42), ("RiscoB", 2), ("RiscoC", 46), ("RiscoAlto", 90))):
                cosas.append(pon("Riscos", p, x, 0, 120, 0, 3))
            for p, x, z, g in (("ArbolA", -66, 44, 0), ("ArbolB", 70, 30, 40), ("ArbolC", -62, -4, 90), ("Palmera", 62, -22, 0), ("MataB", -56, -34, 0), ("MataA", 36, -34, 0), ("Helecho", -30, -14, 0), ("Helecho", 52, 6, 50),
                               ("MataA", -62, 34, 30), ("PastoA", 20, -34, 0), ("PastoB", -14, -38, 0), ("FlorA", -26, -36, 0), ("FlorB", 26, -38, 0), ("PastoC", 6, -46, 0), ("Hongo", -50, -40, 0)):
                cosas.append(pon("Plantas", p, x, 0, z, g))
            cosas.append(pon("Plantas", "LianaC", -8, 24, 39.5))
        except Exception as e:  # si la naturaleza no está lista, la escena sale sin ella
            print("sin naturaleza:", e)
            cosas = [c for c in cosas if c["modelo"] not in ("Riscos", "Plantas")]
    cosas.append(jugador(1, -30))
    plan([dict(n=n, ancho=1800, alto=1200, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=extra, focos=focos, fondo="#2F66C8", brillo=.3, brilloU=.86, niebla=["#3a6cc0", 120, 420],
               luz=dict(LUZ, radio=110, desde=[-50, 80, -70], fuerza=2.6, base=.95))])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que == "pieza":
        una(sys.argv[2], sys.argv[3])
    if que == "cerca":
        cerca(sys.argv[2], sys.argv[3].split(","), *(sys.argv[4:5] or ["Ruinas"]), *[float(v) for v in sys.argv[5:]])
    if que in ("ruinas", "todo"):
        hoja_ruinas()
    if que in ("campamento", "todo"):
        hoja_campamento()
    if que in ("escena", "todo"):
        escena()
