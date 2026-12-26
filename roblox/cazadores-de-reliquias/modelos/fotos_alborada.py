"""Fotos de las piezas de la cima de Alba.
  fotos_alborada.py <salida.png> piso                        → el piso desde arriba y con la cámara del juego
  fotos_alborada.py <salida.png> Pieza[:giro],Pieza… [tmp] [col=N] [orto=N] [sube=N] [lado=N] [y=N] [lib]
Cada pieza en su cuadro, de frente, con un Jugador al lado y la luz del amanecer."""
import json
import math
import subprocess
import sys
from pathlib import Path
from PIL import Image

AQUI = Path(__file__).resolve().parent
SAL = AQUI / "sal"
TMP = SAL / "Alborada_tmp"
TMP.mkdir(parents=True, exist_ok=True)
E = 2.0
LUNA = dict(sol="#ffe6c4", fuerza=1.7, base=0.95, cielo="#c9a6d8", piso="#8a6a86", contra="#ff9fb0", contraF=.45)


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
    base = TMP / "Alborada" if "tmp" in a else SAL / "Alborada"
    F = {z["nombre"]: z for z in json.loads(Path(str(base) + ".json").read_text())["piezas"]}
    modelos = {"T": str(base), "Jugador": str(SAL / "Jugador")}
    if a[1] == "piso":
        c = F["SueloAlba"]["centro"]
        cosas = [dict(modelo="T", solo="SueloAlba", en=[v * E for v in c], giro=0, escala=E), dict(modelo="Jugador", en=[0, 0.22, 40], giro=0)]
        agua = [dict(g="caja", t=[600, 1, 600], en=[0, -14, 0], c="#8d78b8")]
        luz = dict(LUNA, desde=[30, 60, -90], radio=120)
        fotos = [dict(n="p0", ancho=1400, alto=1400, orto=150, camara=[0, 300, 0.01], mira=[0, 0, 0], fondo="#8d78b8", brillo=.2, brilloU=.9, ambiente=.4, luz=luz, cosas=cosas, extra=agua)]
        for i, (x, z, g) in enumerate(((0, -40, 180), (0, 44, 0), (-44, 10, -100))):
            cs = [cosas[0], dict(cosas[1], en=[x, 0.22, z], giro=g)]
            fotos.append(dict(n=f"p{i + 1}", ancho=1400, alto=1400, fondo="#f2b79a" if g != 180 else "#a77fc0", brillo=.3, brilloU=.86, ambiente=.12, luz=luz, cosas=cs, extra=agua, **ojo(x, z, g)))
        corre(modelos, fotos, sal, 2, (1000, 1000))
        return
    if a[1] == "escena":                                                                   # todo puesto en su lugar, con la cámara del juego
        def pon(p, x, y, z, g=0.0, k=1.0):
            c, q = F[p]["centro"], math.radians(g)
            X, Y, Z = (v * E * k for v in c)
            return dict(modelo="T", solo=p, en=[x + X * math.cos(q) + Z * math.sin(q), y + Y, z - X * math.sin(q) + Z * math.cos(q)], giro=g, escala=E * k)
        lista = json.loads((AQUI / "datos/alborada_lugares.json").read_text())
        cosas = [pon(*q) for q in lista if q[0] in F]
        if "jefe" in a:
            modelos["Jefe"] = str(SAL / "JefeAlba")
            cosas.append(dict(modelo="Jefe", en=[0, 1.2, 0], giro=180, escala=float(op.get("jefe_k", 1))))
        luz = dict(LUNA, desde=[-40, 50, -120], radio=130)
        extra = [dict(g="caja", t=[900, 1, 900], en=[0, -20, 0], c="#c9a6cc")]
        fotos = []
        for i, v in enumerate((op.get("vistas") or "0/-40/180;0/40/0;-30/-20/200;30/20/60").split(";")):
            q = [float(t) for t in v.split("/")]
            if len(q) == 3:
                fotos.append(dict(n=f"e{i}", ancho=1792, alto=828, fondo="#e9b7b0", brillo=.25, brilloU=.86, ambiente=.12, luz=luz, cosas=cosas + [dict(modelo="Jugador", en=[q[0], 0.22, q[1]], giro=q[2])], extra=extra, **ojo(*q)))
            else:
                fotos.append(dict(n=f"e{i}", ancho=1792, alto=828, fondo="#e9b7b0", brillo=.25, brilloU=.86, ambiente=.12, luz=luz, cosas=cosas, extra=extra, camara=q[:3], mira=q[3:6], fov=70))
        corre(modelos, fotos, sal, int(op.get("col", 2)), (int(op.get("lado", 960)), int(op.get("lado", 960)) * 414 // 896))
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
                       fondo="#6f5a92", brillo=.25, brilloU=.85, extra=[] if "sinp" in a else [dict(g="caja", t=[400, 1, 400], en=[0, -0.5, 0], c="#b89aa4")],
                       luz=dict(LUNA, desde=[-60, 90, -80], radio=orto)))
    corre(modelos, fs, sal, int(op.get("col", min(4, len(fs)))), (lado, lado))


main()
