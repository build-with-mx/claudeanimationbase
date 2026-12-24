"""Cámara del taller: retratos, hojas de vistas y efectos dibujados (cuadros de luz, rayos, golpes) para revisar un jefe.
Todo en studs, con los ejes de Roblox (frente −Z). Los efectos son sólo para la foto; en el juego los hace el código."""
import json, math, random, subprocess
from pathlib import Path
from PIL import Image
AQUI = Path(__file__).parent
SAL = AQUI / "sal"


def tomar(fotos, n="plan", partes=4):
    """Dibuja una lista de fotos. Cada foto: dict(n=nombre, ancho, alto, camara, mira, fov (o orto=alto en studs), fondo, cosas=[…], extra=[…], luz={…}, focos=[…], niebla=[color, desde, hasta], brillo, brilloU).
    cosas: dict(modelo=…, en=[x,y,z], giro=grados, escala=…, pose={pieza: dict(pos=[…], rot=[x,y,z], oculta=True)}, sin=[prefijos que no se dibujan]).
    extra: cajas sueltas dict(g="caja", t=[ancho,alto,largo], en=[…], rot=[…], c="#…", neon=1.0 (brilla), a=0.5 (transparente), suma=True (luz que se suma))."""
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    (SAL / f"{n}.json").write_text(json.dumps(dict(modelos={m: str(SAL / m) for m in usados}, fotos=fotos)))
    partes = min(partes, len(fotos))
    ps = [subprocess.Popen(["node", str(AQUI / "visor.mjs"), str(SAL / f"{n}.json"), str(SAL), str(i), str(partes)]) for i in range(partes)]
    for p in ps:
        p.wait()


def vistas(modelo, pose=None, sin=(), alto=None, lado=700, nombre=None, giros=(0, 35, 90, 180), sube=16):
    """Hoja 2×2: frente, tres cuartos, costado y espalda, sin perspectiva. Queda en sal/<nombre>.png."""
    ficha = json.loads((SAL / f"{modelo}.json").read_text())
    zs = [z for z in ficha["piezas"] if not any(z["nombre"].startswith(s) for s in sin) and not (pose or {}).get(z["nombre"], {}).get("oculta")]
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in zs) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in zs) for i in range(3)]
    m = [(a + b) / 2 for a, b in zip(lo, hi)]
    orto = alto or 1.12 * max(hi[1] - lo[1], hi[0] - lo[0], hi[2] - lo[2])
    nombre = nombre or f"{modelo}_vistas"
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{nombre}_{i}", ancho=lado, alto=lado, orto=orto, camara=[m[0] - 90 * math.sin(a), m[1] + 90 * math.tan(math.radians(sube)), m[2] - 90 * math.cos(a)], mira=m, cosas=[dict(modelo=modelo, pose=pose or {}, sin=list(sin))], brillo=.25, brilloU=.92,
                       luz=dict(desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=orto * .8)))
    tomar(fs, nombre)
    h = Image.new("RGB", (lado * 2, lado * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{nombre}_{i}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{nombre}_{i}.png").unlink()
    h.save(SAL / f"{nombre}.png")


def retrato(modelo, n, camara, mira, pose=None, sin=(), extra=(), cosas=(), fov=30, ancho=1400, alto=1300, **mas):
    """Una foto con perspectiva del jefe (más lo que se quiera agregar)."""
    return dict(n=n, ancho=ancho, alto=alto, fov=fov, camara=list(camara), mira=list(mira), cosas=[dict(modelo=modelo, pose=pose or {}, sin=list(sin))] + list(cosas), extra=list(extra), **{**dict(brillo=.3, brilloU=.88), **mas})


def piso(n=4, tipos=("LosaA", "LosaB", "LosaC")):
    """Piso de losas del templo (hay que haber corrido templo.py)."""
    return [dict(modelo=tipos[(i * 2 + j) % len(tipos)], en=[i * 16, 0, j * 16], giro=90 * ((i + 2 * j) % 4)) for i in range(-n, n + 1) for j in range(-n, n + 1)]


def anillo(x, y, z, lado, g, c, neon=1.1, alto=.14, a=None, giro=0):
    """Cuadro de luz en el piso (cuatro barras)."""
    s, q, r = lado / 2, math.radians(giro), []
    for dx, dz, w, d in ((0, s, lado + g, g), (0, -s, lado + g, g), (s, 0, g, lado - g), (-s, 0, g, lado - g)):
        r.append(dict(g="caja", t=[w, alto, d], en=[x + dx * math.cos(q) + dz * math.sin(q), y, z - dx * math.sin(q) + dz * math.cos(q)], rot=[0, giro, 0], c=c, neon=neon, **({"a": a, "suma": True} if a else {})))
    return r


def golpe(x, z, sem=1, fuerza=1.0, colores=("#FFF6C8", "#FFE36A", "#FFC22E", "#F08A12")):
    """Impacto en el piso: cuadros concéntricos, columna de luz y chispas cuadradas."""
    r, e = random.Random(sem), []
    for (lado, g, a), c in zip(((4, .5, None), (8.5, .55, None), (14, .6, None), (19, .45, .55)), colores):
        e += anillo(x, .12, z, lado * fuerza, g, c, 1.1, .16, a)
    e.append(dict(g="caja", t=[14 * fuerza, .05, 14 * fuerza], en=[x, .09, z], c=colores[3], neon=.5, a=.25, suma=True))
    for w, a in ((.9, .8), (2.0, .22)):
        e.append(dict(g="caja", t=[w, 7, w], en=[x, 3.5, z], c=colores[1], neon=.9, a=a, suma=True))
    for k in range(26):
        q, h, d = r.uniform(0, 2 * math.pi), r.uniform(3, 9), r.uniform(2.5, 6.5) * fuerza
        for t in range(4):
            f, w = .35 + t * .22, .5 - t * .09
            e.append(dict(g="caja", t=[w, w * r.uniform(1, 3.4), w], en=[x + math.cos(q) * d * f, h * f * .9, z + math.sin(q) * d * f], rot=[0, 45 * r.random(), 0], c=colores[t], neon=1.05))
    return e


def rayo(o, d, largo, colores=("#E8820F", "#FFC22E", "#FFF3B8"), ancho=(1.5, 7.0), sem=3):
    """Rayo que se abre, hecho de bloques, desde `o` hacia la dirección `d`."""
    r = random.Random(sem)
    n = math.sqrt(sum(x * x for x in d))
    d = [x / n for x in d]
    yaw, pit = math.degrees(math.atan2(-d[0], -d[2])), math.degrees(math.asin(d[1]))
    lado = (math.cos(math.radians(yaw)), 0, -math.sin(math.radians(yaw)))
    arr = (lado[1] * d[2] - lado[2] * d[1], lado[2] * d[0] - lado[0] * d[2], lado[0] * d[1] - lado[1] * d[0])
    e, pasos = [], 34
    for k in range(pasos):
        f = (k + .5) / pasos
        w, p = ancho[0] + (ancho[1] - ancho[0]) * f, [o[i] + d[i] * largo * f for i in range(3)]
        for m, c, a, ne in ((1.0, colores[0], .3, .8), (.72, colores[1], .55, .8), (.4, colores[2], 1, 1.0)):
            e.append(dict(g="caja", t=[w * m * r.uniform(.94, 1.06), w * m * r.uniform(.94, 1.06), largo / pasos * 1.02], en=p, rot=[pit, yaw, 0], c=c, neon=ne, a=a, **({"suma": True} if m > .5 else {})))
        for _ in range(2):
            q, s, t = r.uniform(0, 2 * math.pi), w * r.uniform(.6, 1.05), r.uniform(.25, .75)
            e.append(dict(g="caja", t=[t, t, t], en=[p[i] + (lado[i] * math.cos(q) + arr[i] * math.sin(q)) * s for i in range(3)], rot=[pit, yaw, 0], c=r.choice([colores[1], colores[2]]), neon=1.1))
    return e
