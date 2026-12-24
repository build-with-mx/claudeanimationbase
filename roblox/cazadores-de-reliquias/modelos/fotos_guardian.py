"""Retratos del Guardián. Uso: fotos_guardian.py [vistas|frente|roto|ataque|templo|todo]"""
import json, math, random, subprocess, sys
from pathlib import Path
AQUI = Path(__file__).parent
SAL = AQUI / "sal"
F1 = dict(modelo="JefePiedra", sin=["PuntaA", "PuntaB", "PuntaC", "PuntaD", "Escombro", "Brasa", "Pupila"])


def plan(fotos, n="plan", partes=1):
    usados = {c["modelo"] for f in fotos for c in f["cosas"]}
    (SAL / f"{n}.json").write_text(json.dumps(dict(modelos={m: str(SAL / m) for m in usados}, fotos=fotos)))
    ps = [subprocess.Popen(["node", str(AQUI / "visor.mjs"), str(SAL / f"{n}.json"), str(SAL), str(i), str(partes)]) for i in range(partes)]
    for p in ps:
        p.wait()


def roto(abre=1.35, sube=2.5, nucleo=1.1, gira=(0, 0, 0)):
    """Fase 2: sin piernas, trozos separados, pirámide abajo."""
    ficha = json.loads((SAL / "JefePiedra.json").read_text())
    pose = {"Corazon": dict(pos=[0, sube, 0], rot=list(gira))}
    c0 = next(z for z in ficha["piezas"] if z["nombre"] == "Corazon")["centro"]
    for z in ficha["piezas"]:
        if z["nombre"].startswith("Trozo") and z["junta"]:
            d = [a - b for a, b in zip(z["centro"], c0)]
            pose[z["nombre"]] = dict(pos=[x / 8 * abre for x in d], rot=[d[1] * .3 * abre, d[0] * .1 * abre, -d[0] * .3 * abre])
    pose["Trozo5"] = dict(pos=[0, 0, -nucleo])
    pose["Nucleo"] = dict(pos=[0, 0, -nucleo])
    for q in "DI":
        for n in ("Muslo", "Espinilla", "Pie"):
            pose[n + q] = dict(oculta=True)
    return pose


def anillo(x, y, z, lado, g, c, neon=1.6, alto=.12, a=None, giro=0):
    """Cuadrado de luz en el piso (cuatro barras)."""
    s = lado / 2
    r = []
    for dx, dz, w, d in ((0, s, lado + g, g), (0, -s, lado + g, g), (s, 0, g, lado - g), (-s, 0, g, lado - g)):
        q = math.radians(giro)
        r.append(dict(g="caja", t=[w, alto, d], en=[x + dx * math.cos(q) + dz * math.sin(q), y, z - dx * math.sin(q) + dz * math.cos(q)], rot=[0, giro, 0], c=c, neon=neon, **({"a": a, "suma": True} if a else {})))
    return r


def golpe(x, z, sem, fuerza=1.0):
    """Puñetazo contra el piso: cuadros de luz, columna, chispas y piedras."""
    r = random.Random(sem)
    e = []
    for lado, g, c, a in ((4, .5, "#FFF6C8", None), (8.5, .55, "#FFE36A", None), (14, .6, "#FFC22E", None), (19, .45, "#F08A12", .55)):
        e += anillo(x, .12, z, lado * fuerza, g, c, 1.1, .16, a)
    e.append(dict(g="caja", t=[14 * fuerza, .05, 14 * fuerza], en=[x, .09, z], c="#FF9A1C", neon=.5, a=.25, suma=True))
    for w, a in ((.9, .8), (2.0, .22)):
        e.append(dict(g="caja", t=[w, 7, w], en=[x, 3.5, z], c="#FFE59A", neon=.9, a=a, suma=True))
    for k in range(26):
        q, h = r.uniform(0, 2 * math.pi), r.uniform(3, 9)
        d = r.uniform(2.5, 6.5) * fuerza
        for t in range(4):
            f = .35 + t * .22
            w = .5 - t * .09
            e.append(dict(g="caja", t=[w, w * r.uniform(1, 3.4), w], en=[x + math.cos(q) * d * f, h * f * .9, z + math.sin(q) * d * f], rot=[0, 45 * r.random(), math.degrees(-math.cos(q)) * .4], c=("#FFF6C8", "#FFE36A", "#FFB92A", "#F58A14")[t], neon=1.05))
    return e


def piedras(cx, cz, n, sem, radio=9, alto=9, tam=(.5, 1.5)):
    r = random.Random(sem)
    s = []
    for k in range(n):
        q, d = r.uniform(0, 2 * math.pi), r.uniform(.35, 1) * radio
        s.append(dict(modelo="JefePiedra", sin=[], pose={}, solo=f"Escombro{r.randint(1, 8)}", en=[cx + math.cos(q) * d, r.uniform(.8, alto), cz + math.sin(q) * d], rot=[r.uniform(0, 90), r.uniform(0, 90), r.uniform(0, 90)], escala=r.uniform(*tam)))
    return s


def rayo(o, d, largo):
    """Rayo dorado que se abre, hecho de bloques."""
    r = random.Random(3)
    n = math.sqrt(sum(x * x for x in d))
    d = [x / n for x in d]
    yaw, pit = math.degrees(math.atan2(-d[0], -d[2])), math.degrees(math.asin(d[1]))
    lado = (math.cos(math.radians(yaw)), 0, -math.sin(math.radians(yaw)))
    arr = (lado[1] * d[2] - lado[2] * d[1], lado[2] * d[0] - lado[0] * d[2], lado[0] * d[1] - lado[1] * d[0])
    e = []
    pasos = 34
    for k in range(pasos):
        f = (k + .5) / pasos
        L = largo * f
        w = 1.5 + 5.5 * f
        p = [o[i] + d[i] * L for i in range(3)]
        for m, c, a, ne in ((1.0, "#E8820F", .30, .8), (.72, "#FFC22E", .55, .8), (.4, "#FFF3B8", 1, 1.0)):
            e.append(dict(g="caja", t=[w * m * r.uniform(.94, 1.06), w * m * r.uniform(.94, 1.06), largo / pasos * 1.02], en=p, rot=[pit, yaw, 0], c=c, neon=ne, a=a, **({"suma": True} if m > .5 else {})))
        for _ in range(2):
            q, s = r.uniform(0, 2 * math.pi), w * r.uniform(.6, 1.05)
            t = r.uniform(.25, .75)
            e.append(dict(g="caja", t=[t, t, t], en=[p[i] + (lado[i] * math.cos(q) + arr[i] * math.sin(q)) * s for i in range(3)], rot=[pit, yaw, 0], c=r.choice(["#FFF6C8", "#FFE36A", "#FFB92A"]), neon=1.1))
    return e


def mundo(p, sube, gira):
    """Un punto del cuerpo (en studs, sin mover) ya girado con la pose de `roto`."""
    c = [0, 9 + 7.5, 0]
    a, b, g = [math.radians(x) for x in gira]
    x, y, z = [p[i] - c[i] for i in range(3)]
    x, y = x * math.cos(g) - y * math.sin(g), x * math.sin(g) + y * math.cos(g)
    y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
    x, z = x * math.cos(b) + z * math.sin(b), -x * math.sin(b) + z * math.cos(b)
    return [x + c[0], y + c[1] + sube, z + c[2]]


def ataque():
    gira, sube = (8, 34, 4), 5
    pose = roto(1.5, sube, 2.0, gira)
    dedos = {}
    for q, (x, z, g) in {"D": (15.5, -13, -14), "I": (-13, -16, 12)}.items():
        s = 1 if q == "D" else -1
        a0 = [(64 + 50) / 8 * s, (72 + 66 - 8) / 8, -.5]
        pose["Palma" + q] = dict(pos=[x - a0[0], 9.4 - a0[1], z - a0[2]], rot=[24, g, 9 * s])
        for k in (1, 2, 3):
            pose[f"Dedo{k}{q}"] = dict(rot=[-18 - 4 * k, 0, 0])
    o = mundo([0, 16.5, -8.6], sube, gira)
    b = mundo([0, 16.5, -20], sube, gira)
    cosas = [dict(modelo="JefePiedra", pose=pose, sin=["Escombro", "Piedrita"])]
    cosas += [dict(modelo=("LosaA", "LosaB", "LosaC")[(i * 2 + j) % 3], en=[i * 16, 0, j * 16], giro=90 * ((i + 2 * j) % 4)) for i in range(-4, 5) for j in range(-4, 4)]
    cosas += piedras(15.5, -13, 13, 1) + piedras(-13, -16, 13, 2) + piedras(0, -14, 12, 5, 20, 16, (.4, 1.3))
    ex = golpe(15.5, -13, 1) + golpe(-13, -16, 2) + rayo(o, [b[i] - o[i] for i in range(3)], 46)
    return dict(n="ataque", ancho=1500, alto=1400, fov=36, camara=[17, 10, -71], mira=[1.2, 13.6, 0], fondo="#07080C", niebla=["#07080C", 60, 130], brillo=.34, brilloU=.8, brilloR=.25, ambiente=.3,
                luz=dict(base=.7, fuerza=2.4, contra="#ff8a3a", contraF=1.2), cosas=cosas, extra=ex,
                focos=[dict(c="#FFB53A", f=60, en=[15.5, 2.5, -17], r=26), dict(c="#FFB53A", f=60, en=[-13, 2.5, -20], r=26), dict(c="#FFC857", f=46, en=[o[i] + (b[i] - o[i]) * .9 for i in range(3)], r=26)])


def templo():
    c = []
    # al fondo: ruinas que se pierden en la niebla
    for k, (x, z, n) in enumerate(((-34, 78, 5), (34, 80, 5), (-58, 92, 4), (60, 90, 4), (-14, 100, 6), (16, 104, 6), (-80, 74, 5), (84, 76, 5), (-44, 116, 6), (46, 118, 6), (0, 124, 5))):
        for y in range(n):
            c.append(dict(modelo="Fuste", en=[x, 16 * y, z], giro=90 * (k % 4), escala=1.0))
        if k % 3:
            c.append(dict(modelo="Capitel", en=[x, 16 * n, z]))
    for i in range(-5, 6):
        for j in range(-6, 6):
            c.append(dict(modelo="LosaC" if (i, j) in ((-1, -3), (1, -3), (-2, -1), (2, -1), (0, -4)) else ("LosaA", "LosaB")[(i + j) % 2], en=[i * 16, 0, j * 16], giro=90 * ((i * 3 + j) % 4)))
    def col(x, z, n, giro=0):
        c.append(dict(modelo="Basa", en=[x, 0, z], giro=giro))
        for k in range(n):
            c.append(dict(modelo="Fuste", en=[x, 4.75 + 16 * k, z], giro=giro + 90 * k))
        c.append(dict(modelo="Capitel", en=[x, 4.75 + 16 * n, z], giro=giro))
    for s in (1, -1):
        col(s * 25, -27, 2, 0), col(s * 27, 2, 2, 90), col(s * 25, 27, 2), col(s * 46, 14, 3, 90), col(s * 48, 44, 3), col(s * 15, 58, 3, 90)
        for z in (-14, 12, 34):
            c.append(dict(modelo="Antorcha", en=[s * 20, 0, z]))
        for k, (x, y, z) in enumerate(((22, 41, -31), (27, 41, -30), (17, 47, -20), (12, 48, -8), (24, 41, -2))):
            c.append(dict(modelo=("LianaA", "LianaB")[k % 2], en=[s * x, y, z], giro=70 * k, escala=1.25))
        for k, (x, z, q) in enumerate(((19, -28, "RocaA"), (23.5, -37, "RocaB"), (15, -33, "RocaB"), (30, -14, "RocaA"), (20, 6, "RocaB"))):
            c.append(dict(modelo=q, en=[s * x, 0, z], giro=33 * k * s, escala=1 + .25 * (k % 3)))
        for k, (x, z) in enumerate(((21, -22), (28, -21), (22, 10), (32, 3))):
            c.append(dict(modelo="Mata", en=[s * x, 0, z], giro=50 * k, escala=1.2 + .2 * (k % 2)))
    for i in range(-1, 2):
        for j in range(-1, 2):
            pass
    c.append(dict(modelo="Altar", en=[0, 4.5, 14]))
    for x in (-16, 0, 16):
        for z, y in ((14, 0), (30, 0), (-2, 0)):
            c.append(dict(modelo="Altar" if False else "Grada", en=[x, y, z - 6], giro=0)) if y is None else None
    for y, z0, w in ((0, -4, 2), (2.25, 0, 1)):
        for x in range(-w, w + 1):
            c.append(dict(modelo="Grada", en=[x * 16, y, z0]))
        for s in (1, -1):
            for z in (z0 + 10, z0 + 26):
                c.append(dict(modelo="Grada", en=[s * (w * 16 + 6), y, z], giro=-90 * s))
    ex = []
    for x in (-7, -3.5, 3.5, 7):
        for z in (7, 21):
            ex.append(dict(g="caja", t=[1.6, 16, 1.6], en=[x, 14.5, z], c="#17F2D4", neon=.55, a=.16, suma=True))
    r = random.Random(4)
    for k in range(70):
        w = r.uniform(.12, .32)
        ex.append(dict(g="caja", t=[w, w, w], en=[r.uniform(-9, 9), r.uniform(7, 24), r.uniform(5, 23)], c="#5CFFE6", neon=1.4))
    pose = roto(.12, 9.5, 0, (3, 24, 0))
    pose["Trozo5"], pose["Nucleo"] = dict(pos=[0, 0, 0]), dict(pos=[0, 0, -.5])
    pose["Pupila"] = dict(pos=[0, 0, -.15])
    for q, s in (("D", 1), ("I", -1)):
        pose["Palma" + q] = dict(pos=[s * 1.5, 7.5, -3], rot=[-28, -26 * s, 24 * s])
    jefe = dict(modelo="JefePiedra", pose=pose, sin=["Brasa"], en=[0, 0, 12])
    c += [jefe, dict(modelo="Jugador", en=[0, 0, -31], giro=180)]
    return dict(n="templo", ancho=1500, alto=1370, fov=47, camara=[0, 7.4, -66], mira=[0, 14.6, 0], fondo="#2C63A8", niebla=["#2C63A8", 54, 178], brillo=.5, brilloU=.66, ambiente=.3,
                luz=dict(cielo="#6f9be0", piso="#2a2f3c", base=1.0, sol="#FFE3B0", fuerza=2.5, desde=[-10, 34, -34], contra="#3f86ff", contraF=2.4, contraDesde=[8, 26, 40], radio=60),
                cosas=c, extra=ex, focos=[dict(c="#FF9A3C", f=70, en=[s * 19, 7.5, z - 1], r=30) for s in (1, -1) for z in (-14, 12, 34)] + [dict(c="#22F0D2", f=150, en=[0, 9, 14], r=34), dict(c="#FFD79A", f=60, en=[0, 9, -40], r=30)])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "vistas"
    fs = []
    if que in ("vistas", "todo"):
        for i, (n, x) in enumerate((("v_frente", 0), ("v_tres", 35), ("v_lado", 90), ("v_atras", 180))):
            a = math.radians(x)
            fs.append(dict(n=n, ancho=700, alto=700, orto=31, camara=[-60 * math.sin(a), 12 + 16, -60 * math.cos(a)], mira=[0, 11.5, 0], cosas=[F1], luz=dict(desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)])))
    if que in ("frente", "todo"):
        fs.append(dict(n="frente", ancho=1500, alto=1200, fov=26, camara=[-17, 17, -66], mira=[0, 11.3, 0], cosas=[F1], brillo=.42))
    if que in ("roto", "todo"):
        fs.append(dict(n="roto", ancho=1200, alto=1200, fov=34, camara=[-28, 8, -58], mira=[0, 12.5, 0], fondo="#0B0D12", brillo=.75, cosas=[dict(modelo="JefePiedra", pose=roto(), sin=["Escombro"])]))
    if que in ("ataque", "todo"):
        fs.append(ataque())
    if que in ("templo", "todo"):
        fs.append(templo())
    plan(fs, "plan_" + que, min(4, len(fs)))
