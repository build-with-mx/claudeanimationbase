"""Fotos de las piezas de la Tumba. Uso: fotos_tumba.py <salida> Pieza[:giro],Pieza… [tmp] [col=N] [orto=N] [sube=N] [lado=N] [y=N]
Cada pieza en su cuadro, de frente, con un Jugador al lado y una luz parecida a la de la sala."""
import json
import math
import subprocess
import sys
from pathlib import Path
from PIL import Image

AQUI = Path(__file__).parent
SAL = AQUI / "sal"
TMP = SAL / "Tumba_tmp"
E = 2.0


def main():
    a = sys.argv[1:]
    sal, piezas = a[0], a[1].split(",")
    op = dict(x.split("=") for x in a[2:] if "=" in x)
    base = TMP / "Tumba" if "tmp" in a else SAL / "Tumba"
    F = {z["nombre"]: z for z in json.loads(Path(str(base) + ".json").read_text())["piezas"]}
    lado = int(op.get("lado", 700))
    fs = []
    for i, p in enumerate(piezas):
        p, g = (p.split(":") + ["0"])[:2]
        g = float(g)
        lo, hi = [9e9] * 3, [-9e9] * 3
        for z in F.values():
            if z["nombre"] == p or z["padre"] == p:
                for k in range(3):
                    lo[k], hi[k] = min(lo[k], E * (z["centro"][k] - z["tam"][k] / 2)), max(hi[k], E * (z["centro"][k] + z["tam"][k] / 2))
        t = [h - l for l, h in zip(lo, hi)]
        c = F[p]["centro"]
        orto = float(op.get("orto", 1.1 * max(t) + 1.5))
        cy = float(op.get("y", (lo[1] + hi[1]) / 2))
        cx, cz = (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2
        an, su = math.radians(g), math.radians(float(op.get("sube", 8)))
        cosas = [dict(modelo="Tumba", solo=p, en=[c[0] * E, c[1] * E, c[2] * E], giro=0, escala=E)]
        if "sinj" not in a:
            cosas.append(dict(modelo="Jugador", en=[lo[0] - 3, 0, lo[2] - 1], giro=0))
        fs.append(dict(n=f"tt{i}", ancho=lado, alto=lado, orto=orto, camara=[cx - 300 * math.sin(an) * math.cos(su), cy + 300 * math.sin(su), cz - 300 * math.cos(an) * math.cos(su)], mira=[cx, cy, cz], cosas=cosas, fondo="#2a1c18", brillo=.25, brilloU=.85,
                       extra=[] if "sinp" in a else [dict(g="caja", t=[400, 1, 400], en=[0, -0.5, 0], c="#6b4c30")],
                       luz=dict(sol="#ffe2b8", fuerza=2.5, base=1.0, cielo="#d8c0a8", piso="#7a5638", contra="#ffb060", contraF=.7, desde=[-40, 60, -70], radio=orto)))
    ruta = TMP / f"plan_{Path(sal).stem}.json"
    ruta.write_text(json.dumps(dict(modelos={"Tumba": str(base), "Jugador": str(SAL / "Jugador")}, fotos=fs)))
    subprocess.run(["nice", "-n", "5", "node", str(AQUI / "visor.mjs"), str(ruta), str(TMP), "0", "1"])
    ruta.unlink()
    col = int(op.get("col", min(4, len(fs))))
    fil = math.ceil(len(fs) / col)
    h = Image.new("RGB", (lado * col, lado * fil))
    for i in range(len(fs)):
        h.paste(Image.open(TMP / f"tt{i}.png").convert("RGB"), (lado * (i % col), lado * (i // col)))
        (TMP / f"tt{i}.png").unlink()
    h.save(sal)
    print(sal, h.size)


main()
