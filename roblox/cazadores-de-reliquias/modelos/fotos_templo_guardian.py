"""Fotos de las piezas del Templo.
  fotos_templo_guardian.py <salida.png> piso                        → el piso desde arriba y con la cámara del juego
  fotos_templo_guardian.py <salida.png> Pieza[:giro],Pieza… [tmp] [col=N] [orto=N] [sube=N] [lado=N] [y=N] [lib]
Cada pieza en su cuadro, de frente, con un Jugador al lado y la luz de luna del templo."""
import json
import math
import subprocess
import sys
from pathlib import Path
from PIL import Image

AQUI = Path(__file__).resolve().parent
SAL = AQUI / "sal"
TMP = SAL / "Templo_tmp"
TMP.mkdir(parents=True, exist_ok=True)
E = 2.0
LUNA = dict(sol="#e8ecff", fuerza=1.5, base=0.95, cielo="#8fa8d8", piso="#3f5a5e", contra="#6fb4ff", contraF=.5)


def ojo(x, z, g, baja=20, atras=22, alto=8):
    a, q = math.radians(g), math.radians(baja)
    f = [-math.sin(a) * math.cos(q), -math.sin(q), -math.cos(a) * math.cos(q)]
    c = [x + math.sin(a) * atras, alto, z + math.cos(a) * atras]
    return dict(camara=c, mira=[c[i] + f[i] * 50 for i in range(3)], fov=70)


def corre(modelos, fotos, sal, col, tam):
    ruta = TMP / f"plan_{Path(sal).stem}.json"
    ruta.write_text(json.dumps(dict(modelos=modelos, fotos=fotos)))
    subprocess.run(["nice", "-n", "5", "node", str(AQUI / "visor.mjs"), str(ruta), str(TMP), "0", "1"], stdout=subprocess.DEVNULL)
    ruta.unlink()
    fil = math.ceil(len(fotos) / col)
    h = Image.new("RGB", (tam[0] * col, tam[1] * fil))
    for i, f in enumerate(fotos):
        r = TMP / f"{f['n']}.png"
        h.paste(Image.open(r).convert("RGB").resize(tam), (tam[0] * (i % col), tam[1] * (i // col)))
        r.unlink()
    h.save(sal)
    print(sal, h.size)


def main():
    a = sys.argv[1:]
    sal = a[0]
    op = dict(x.split("=") for x in a[2:] if "=" in x)
    base = TMP / "Templo" if "tmp" in a else SAL / "Templo"
    F = {z["nombre"]: z for z in json.loads(Path(str(base) + ".json").read_text())["piezas"]}
    modelos = {"T": str(base), "Jugador": str(SAL / "Jugador")}
    if a[1] == "piso":
        c = F["SueloG"]["centro"]
        cosas = [dict(modelo="T", solo="SueloG", en=[v * E for v in c], giro=0, escala=E), dict(modelo="Jugador", en=[0, 0.22, 40], giro=0)]
        agua = [dict(g="caja", t=[400, 1, 400], en=[0, -0.5, 0], c="#0f5f86")]
        luz = dict(LUNA, desde=[-40, 80, 30], radio=120)
        fotos = [dict(n="p0", ancho=1200, alto=1200, orto=176, camara=[0, 300, 7.01], mira=[0, 0, 7], fondo="#0b1830", brillo=.2, brilloU=.9, ambiente=.4, luz=luz, cosas=cosas, extra=agua)]
        for i, (x, z, g) in enumerate(((0, 40, 0), (-10, 6, -30), (48, 10, 70))):
            cs = [cosas[0], dict(cosas[1], en=[x, 0.22, z], giro=g)]
            fotos.append(dict(n=f"p{i + 1}", ancho=1200, alto=1200, fondo="#12284a", brillo=.3, brilloU=.86, ambiente=.12, luz=luz, cosas=cs, extra=agua, **ojo(x, z, g)))
        corre(modelos, fotos, sal, 2, (1000, 1000))
        return
    lado, fs = int(op.get("lado", 760)), []
    for i, p in enumerate(a[1].split(",")):
        p, g = (p.split(":") + ["0"])[:2]
        g = float(g)
        lo, hi = [9e9] * 3, [-9e9] * 3
        for z in F.values():
            if z["nombre"] == p or z["padre"] == p:
                for k in range(3):
                    lo[k], hi[k] = min(lo[k], E * (z["centro"][k] - z["tam"][k] / 2)), max(hi[k], E * (z["centro"][k] + z["tam"][k] / 2))
        t = [h - l for l, h in zip(lo, hi)]
        c = F[p]["centro"]
        orto = float(op.get("orto", 1.06 * max(t) + 1.5))
        cy, cx, cz = float(op.get("y", (lo[1] + hi[1]) / 2)), (lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2
        an, su = math.radians(g), math.radians(float(op.get("sube", 8)))
        cosas = [dict(modelo="T", solo=p, en=[v * E for v in c], giro=0, escala=E)]
        if "sinj" not in a:
            cosas.append(dict(modelo="Jugador", en=[lo[0] - 3, 0, lo[2] - 1], giro=0))
        fs.append(dict(n=f"tt{i}", ancho=lado, alto=lado, orto=orto, camara=[cx - 300 * math.sin(an) * math.cos(su), cy + 300 * math.sin(su), cz - 300 * math.cos(an) * math.cos(su)], mira=[cx, cy, cz], cosas=cosas,
                       fondo="#1a2c48", brillo=.25, brilloU=.85, extra=[] if "sinp" in a else [dict(g="caja", t=[400, 1, 400], en=[0, -0.5, 0], c="#27414f")],
                       luz=dict(LUNA, desde=[-60, 90, -80], radio=orto)))
    corre(modelos, fs, sal, int(op.get("col", min(4, len(fs)))), (lado, lado))


main()
