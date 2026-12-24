"""Fotos del Leviatán del Abismo. Uso: fotos_leviatan.py [vistas|frente|fase2|ataque|todo]   (para revisar: todo1, cabeza, cuerpo, hoja2)"""
import json, math, random, sys
import numpy as np
from PIL import Image
from fotos import tomar, retrato, piso, anillo, golpe, rayo, SAL

T = "JefeLeviatan"
SOLO2 = ["Espina", "Tentaculo", "Furia"]          # sólo se ven en la segunda fase
SOLO1 = ["Mascara", "Collar", "Peto", "Silla"]    # se caen al pasar a la segunda
FONDO = "#232A36"
AGUA = "#0B2836"


def ficha():
    return json.loads((SAL / f"{T}.json").read_text())


def _giro(r):
    x, y, z = np.radians(r)
    X = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Y = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Z = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Y @ X @ Z


def _m4(pos=(0, 0, 0), rot=(0, 0, 0)):
    m = np.eye(4)
    m[:3, :3], m[:3, 3] = _giro(rot), pos
    return m


def mundo(pieza, punto, pose, en=(0, 0, 0)):
    """`punto` (studs, en el modelo sin mover) de `pieza`, ya con la pose y con el jefe puesto en `en`."""
    por = {z["nombre"]: z for z in ficha()["piezas"] if z["junta"]}

    def w(n):
        if not n:
            return _m4(en)
        z, o = por[n], pose.get(n)
        m = w(z["padre"])
        if o:
            a = z["articulacion"]
            m = m @ _m4(a) @ _m4(o.get("pos", (0, 0, 0)), o.get("rot", (0, 0, 0))) @ _m4([-q for q in a])
        return m
    return [float(q) for q in (w(pieza) @ np.array([*punto, 1.0]))[:3]]


def art(pieza):
    return next(z["articulacion"] for z in ficha()["piezas"] if z["nombre"] == pieza)


def agua(y=0.0, lado=420, c=AGUA, en=(0, 0)):
    """El agua del pozo, para la foto: una losa oscura a ras."""
    return [dict(g="caja", t=[lado, .3, lado], en=[en[0], y - .15, en[1]], c=c, r=.95)]


SALIDAS = (("Cuello2", 6.4), ("ArcoD1", 5.4), ("ArcoD4", 5.4), ("ArcoI1", 4), ("ArcoI3", 4), ("Cola1", 4))     # dónde corta el agua y con qué radio


def espuma(sem=5, salidas=SALIDAS, pose=None, ondas=True, y=0.0):
    """Cubos de espuma y ondas cuadradas donde el cuerpo corta el agua."""
    r, e = random.Random(sem), []
    por = {z["nombre"]: z for z in ficha()["piezas"]}
    for n, rad in salidas:
        z = por[n]
        cx, cz = z["centro"][0], z["centro"][2]
        if n.startswith("Arco"):                       # el tramo entra inclinado: la espuma va donde toca el agua
            cx, cz = z["articulacion"][0] if n.endswith("1") else 2 * z["centro"][0] - z["articulacion"][0], z["articulacion"][2] if n.endswith("1") else 2 * z["centro"][2] - z["articulacion"][2]
        if ondas:
            for k, (lado, a) in enumerate(((rad * 2.7, .5), (rad * 3.7, .28), (rad * 4.9, .14))):
                e += anillo(cx, y + .06, cz, lado, .35, "#3E9FB8", .8, .05, a, 8 * k)
        for k in range(26):
            a, d, w = r.uniform(0, 6.283), rad * r.uniform(.85, 1.3), r.uniform(.5, 1.4)
            e.append(dict(g="caja", t=[w, r.uniform(.3, .9), w], en=[cx + d * math.cos(a), y + .15, cz + d * math.sin(a)], rot=[0, 45 * r.random(), 0], c=r.choice(["#CFEAF2", "#9CCBDA", "#F6FCFD", "#6FA9BF"]), r=.8, sinSombra=True))
    return e


def junta4(nombre, fotos, lado=700):
    """Cuatro fotos sueltas en una sola hoja 2×2 (para mirar varias cosas de un jalón)."""
    for f in fotos:
        f.update(ancho=lado, alto=lado)
    tomar(fotos, nombre + "_plan", 2)
    h = Image.new("RGB", (lado * 2, lado * 2))
    for i, f in enumerate(fotos):
        h.paste(Image.open(SAL / f"{f['n']}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{f['n']}.png").unlink()
    h.save(SAL / f"{nombre}.png")
    (SAL / f"{nombre}_plan.json").unlink(missing_ok=True)


def hoja(nombre, pose=None, sin=(), giros=(0, 35, 90, 180), lado=700, sube=16, fondo=FONDO, extra=(), piso_y=0.0, orto=None, mira=None):
    """Hoja 2×2 sin perspectiva (como `vistas` del taller), con el agua puesta y sin contar lo que queda sumergido."""
    zs = [z for z in ficha()["piezas"] if not any(z["nombre"].startswith(s) for s in sin)]
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in zs) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in zs) for i in range(3)]
    lo[1] = max(lo[1], piso_y)
    m = mira or [(a + b) / 2 for a, b in zip(lo, hi)]
    orto = orto or 1.06 * max(hi[1] - lo[1], hi[0] - lo[0], hi[2] - lo[2])
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{nombre}_{i}", orto=orto, camara=[m[0] - 160 * math.sin(a), m[1] + 160 * math.tan(math.radians(sube)), m[2] - 160 * math.cos(a)], mira=m, fondo=fondo,
                       cosas=[dict(modelo=T, pose=pose or {}, sin=list(sin))], extra=list(extra), brillo=.28, brilloU=.85,
                       luz=dict(fuerza=2.5, desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=orto * .8)))
    junta4(nombre, fs, lado)


def reposo():
    return {}


def cabeza(pose=None, sin=SOLO2, nombre=None):
    """Acercamientos a la cabeza: de frente, 3/4, desde donde mira el jugador y por detrás‑arriba."""
    c = art("Craneo")
    k = dict(pose=pose or {}, sin=sin, fondo=FONDO)
    m = [c[0], c[1] + 3, c[2] - 6]
    junta4(nombre or T + "_cabeza", [
        retrato(T, T + "_c0", (c[0], c[1] + 4, c[2] - 70), m, fov=30, **k),
        retrato(T, T + "_c1", (c[0] - 46, c[1] + 10, c[2] - 52), m, fov=30, **k),
        retrato(T, T + "_c2", (c[0] - 14, 3, c[2] - 56), [c[0], c[1] - 1, c[2] - 8], fov=44, **k),
        retrato(T, T + "_c3", (c[0] + 34, c[1] + 34, c[2] + 52), m, fov=32, **k)])


def cuerpo(pose=None, sin=SOLO2, nombre=None):
    """Acercamientos al cuerpo: arco derecho con el ancla, arco izquierdo con el mástil, cuello de costado y cola."""
    k = dict(pose=pose or {}, sin=sin, fondo=FONDO, extra=agua())
    junta4(nombre or T + "_cuerpo", [
        retrato(T, T + "_b0", (18, 9, -40), (24.5, 5, 3), fov=40, **k),
        retrato(T, T + "_b1", (-16, 8, -44), (-23, 5, -3), fov=40, **k),
        retrato(T, T + "_b2", (-90, 16, 2), (2, 15, 0), fov=36, **k),
        retrato(T, T + "_b3", (-10, 20, 80), (-6, 11, 6), fov=50, **k)])


def fase2(abre=24, sube=16, baja=26, t=0.0):
    """Fase 2: sin bronce; el hocico y la quijada se abren en cuatro, las aletas se erizan, el cuello se alza."""
    p = {}
    for q, s in (("D", 1), ("I", -1)):
        p["Hocico" + q] = dict(rot=[sube, -s * abre, 0])
        p["Quijada" + q] = dict(rot=[-baja, -s * abre * .8, 0])
        p["Aleta" + q] = dict(rot=[0, s * 10, s * 8])
    p["Craneo"] = dict(rot=[6, 0, 0])
    return p


def hoja2(nombre=None, pose=None):
    """Hoja de la fase 2: de frente, tres cuartos, la boca de cerca y de lejos con los tentáculos."""
    c = art("Craneo")
    k = dict(pose=pose or fase2(), sin=SOLO1, fondo="#12161F", brillo=.3, brilloU=.78, extra=agua())
    junta4(nombre or T + "_hoja2", [
        retrato(T, T + "_d0", (0, 14, -150), (0, 15, 0), fov=30, **k),
        retrato(T, T + "_d1", (-70, 10, -120), (0, 14, 0), fov=30, **k),
        retrato(T, T + "_d2", (c[0] - 10, c[1] - 10, c[2] - 50), (c[0], c[1] + 1, c[2] - 9), fov=36, **k),
        retrato(T, T + "_d3", (40, 34, -210), (0, 10, -4), fov=30, **k)])


def vivo():
    """Reposo con vida: la cabeza se vuelve hacia quien la mira, la quijada entreabierta, las aletas abiertas."""
    p = {"Craneo": dict(rot=[-3, -10, 3]), "Cuello4": dict(rot=[0, 5, 2]), "Cuello2": dict(rot=[0, -4, -2]), "ColaAleta": dict(rot=[0, 0, 8]),
         "AletaD": dict(rot=[0, -6, 5]), "AletaI": dict(rot=[0, 6, -5]), "Nucleo": dict(pos=[0, 0, -.2])}
    for q in "DI":
        p["Quijada" + q] = dict(rot=[-10, 0, 0])
    return p


def frente():
    return retrato(T, T + "_frente", (-52, 4.5, -106), (-1.5, 19.5, 0), pose=vivo(), sin=SOLO2, fov=25, fondo=FONDO, niebla=[FONDO, 150, 330], brillo=.3, brilloU=.82, extra=agua() + espuma(),
                   luz=dict(fuerza=2.7, desde=[-22, 26, -26], contra="#2BD9FF", contraF=1.3, contraDesde=[26, 10, 30], radio=60),
                   focos=[dict(c="#2BD9FF", f=26, en=[-6, 20, -14], r=16)])


CELESTES = ("#F2FDFF", "#9BEFFF", "#2BD9FF", "#1487B8")
VIOLETAS = ("#F4EAFF", "#C9A4FF", "#9A5CFF", "#5A2FB8")


def furia(abre=26, sube=18, baja=28, cabeza=(8, -18, 0)):
    """La fase 2 de pie: el cuello se endereza, la cabeza se alza y ruge con las cuatro partes abiertas; los tentáculos se mecen."""
    p = fase2(abre, sube, baja)
    p["Craneo"] = dict(rot=list(cabeza))
    p["Cuello2"], p["Cuello3"], p["Cuello4"] = dict(rot=[5, 0, 0]), dict(rot=[4, -4, 0]), dict(rot=[-4, -4, 0])
    for k, (a, b, c) in enumerate(((0, -12, 10), (4, 10, -14), (-6, 6, 12), (2, -10, -8))):
        p[f"Tentaculo{k + 1}A"] = dict(rot=[a, 0, b * .4])
        p[f"Tentaculo{k + 1}B"] = dict(rot=[b, 0, c])
        p[f"Tentaculo{k + 1}C"] = dict(rot=[c, 0, -b])
    return p


def foto2():
    pose = furia()
    boca = mundo("Craneo", [0, 23.5, -8], pose)
    return retrato(T, T + "_fase2", (44, 4.5, -112), (1, 17, -4), pose=pose, sin=SOLO1, fov=29, fondo="#0C0F16", niebla=["#0C0F16", 150, 340], brillo=.34, brilloU=.78, ambiente=.4,
                   extra=agua(c="#081C28") + espuma(7, SALIDAS + (("Tentaculo1A", 3), ("Tentaculo2A", 3), ("Tentaculo3A", 3), ("Tentaculo4A", 3))),
                   luz=dict(base=.8, fuerza=2.3, desde=[18, 26, -26], contra="#9A5CFF", contraF=.9, contraDesde=[-24, 16, 34], radio=70),
                   focos=[dict(c="#2BD9FF", f=70, en=boca, r=20), dict(c="#9A5CFF", f=60, en=[24, 12, 2], r=26), dict(c="#9A5CFF", f=50, en=[-22, 10, -14], r=24)])


LOSAS = ("JefeLeviatanLosaA", "JefeLeviatanLosaB", "JefeLeviatanLosaC")
POZO = (-46, -11, 46, 53)              # el pozo en la arena de la foto: x0, z0, x1, z1


def pozo(sem=3, c=AGUA):
    """Agua del pozo sobre las losas y su brocal de bloques."""
    x0, z0, x1, z1 = POZO
    r, e = random.Random(sem), [dict(g="caja", t=[x1 - x0, .3, z1 - z0], en=[(x0 + x1) / 2, .05, (z0 + z1) / 2], c=c, r=.95)]
    for a, b, fijo, eje in ((x0, x1, z0, "x"), (x0, x1, z1, "x"), (z0, z1, x0, "z"), (z0, z1, x1, "z")):
        u = a - 1
        while u < b + 1:
            l, h, g = r.choice((3, 4, 4, 5)), r.choice((.7, .9, 1.1)), r.choice((1.8, 2.2))
            if not (eje == "x" and fijo == z0 and -9 < u + l / 2 < 9):          # por aquí pasa el cuello
                e.append(dict(g="caja", t=[l - .15, h, g] if eje == "x" else [g, h, l - .15], en=[u + l / 2, h / 2, fijo] if eje == "x" else [fijo, h / 2, u + l / 2], c=r.choice(["#2B3B47", "#33454F", "#25323C"]), r=.9))
            u += l
    return e


def cuadro(x, z, lado, c="#2BD9FF", lleno=.2, paso=2.0):
    """Aviso «cuadro»: marco de cuadritos, tablero adentro y relleno que crece (el reloj)."""
    e = anillo(x, .2, z, lado, .45, c, 1.15, .14)
    n = int(lado / paso)
    for i in range(n):
        for j in range(n):
            if (i + j) % 2 == 0:
                e.append(dict(g="caja", t=[paso * .82, .05, paso * .82], en=[x - lado / 2 + (i + .5) * paso, .17, z - lado / 2 + (j + .5) * paso], c=c, neon=.75, a=.32, suma=True))
    e.append(dict(g="caja", t=[lado, .05, lado], en=[x, .15, z], c=c, neon=.6, a=lleno, suma=True))
    for dx, dz in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        e.append(dict(g="caja", t=[1.5, .5, 1.5], en=[x + dx * lado / 2, .3, z + dz * lado / 2], c="#D6F8FF", neon=1.1))
    return e


def salpica(x, y, z, n, radio, alto, sem, colores=CELESTES, tam=(.3, .9)):
    """Cubos de agua que saltan."""
    r, e = random.Random(sem), []
    for _ in range(n):
        a, d, w = r.uniform(0, 6.283), radio * r.uniform(.15, 1) ** .7, r.uniform(*tam)
        e.append(dict(g="caja", t=[w, w * r.uniform(1, 2.6), w], en=[x + d * math.cos(a), y + alto * r.uniform(.05, 1) * (1.15 - d / radio), z + d * math.sin(a)], rot=[0, 45 * r.random(), 0], c=r.choice(colores), neon=.9, a=.55, suma=True))
    return e


def onda(x, z, lado, alto=1.5, c="#2BD9FF", sem=1):
    """Onda cuadrada que se salta: muro bajo de cubos de agua con cresta de espuma."""
    r, e = random.Random(sem), anillo(x, alto / 2, z, lado, 1.0, c, .9, alto, .55)
    e += anillo(x, .12, z, lado + 2.4, .3, "#9BEFFF", .9, .1, .5)
    s, k = lado / 2, int(lado / 1.4)
    for i in range(k):
        f = -s + (i + .5) * lado / k
        for px, pz in ((f, s), (f, -s), (s, f), (-s, f)):
            w = r.uniform(.6, 1.1)
            e.append(dict(g="caja", t=[w, w, w], en=[x + px, alto + r.uniform(0, .5), z + pz], rot=[0, 45 * r.random(), 0], c=r.choice(["#F6FCFD", "#CFEAF2", "#9BEFFF"]), neon=1.0))
    return e


def ataque():
    """«Mordida del abismo» (fase 2): la cabeza se clava sobre el cuadro marcado con las cuatro partes abiertas; la mordida anterior dejó su onda."""
    pose = fase2(abre=30, sube=22, baja=22)
    for k, a in enumerate((-28, -22, 0, 10, 10)):
        pose[f"Cuello{k + 1}"] = dict(rot=[a, 0, 0])
    pose["Craneo"] = dict(rot=[0, 0, 0])
    pose["AletaD"], pose["AletaI"] = dict(rot=[0, -16, -8]), dict(rot=[0, 16, 8])
    for k, (a, b, c) in enumerate(((-6, -16, -18), (4, 8, -10), (0, 0, 0), (0, 0, 0))):
        pose[f"Tentaculo{k + 1}A"], pose[f"Tentaculo{k + 1}B"], pose[f"Tentaculo{k + 1}C"] = dict(rot=[a, 0, 0]), dict(rot=[b, 0, 0]), dict(rot=[c, 0, 0])
    bx, bz = -3, -32                                                           # donde va a caer
    boca, punta = mundo("Craneo", [-.1, 22.6, -6.6], pose), mundo("Craneo", [-.3, 20.3, -16.2], pose)
    r = random.Random(11)
    ex = pozo() + espuma(9, (("Cuello2", 6.6), ("ArcoD1", 5.4), ("ArcoD4", 5.4), ("ArcoI1", 4), ("ArcoI3", 4), ("Tentaculo1A", 3), ("Tentaculo2A", 3)), y=.2)
    ex += cuadro(bx, bz, 14, "#2BD9FF", .22)
    for k in range(30):                                                         # baba y agua que cae de las fauces
        f = r.random()
        p = [punta[i] + (r.uniform(-4, 4) if i != 1 else 0) for i in range(3)]
        w = r.uniform(.25, .6)
        ex.append(dict(g="caja", t=[w, w * r.uniform(2, 6), w], en=[p[0] + (bx - p[0]) * f * .5, punta[1] * (1 - f) - 1 + r.uniform(0, 2), p[2] + (bz - p[2]) * f * .5], c=r.choice(CELESTES[1:]), neon=.9, a=.5, suma=True))
    gx, gz = -25, -38                                                          # la mordida anterior
    ex += golpe(gx, gz, 4, .9, CELESTES) + onda(gx, gz, 22, 1.5, "#2BD9FF", 5) + salpica(gx, .2, gz, 36, 6, 7, 6, CELESTES[1:])
    ex.append(dict(g="caja", t=[9, .05, 9], en=[gx, .16, gz], c="#2BD9FF", neon=.6, a=.3, suma=True))
    cosas = piso(6, LOSAS) + [dict(modelo="Jugador", en=[7, 0, -39], giro=140)]
    return retrato(T, T + "_ataque", (38, 5, -62), (-2, 10, -20), pose=pose, sin=SOLO1, cosas=cosas, extra=ex, fov=42, ancho=1500, alto=1400, fondo="#05080C", niebla=["#05080C", 90, 210],
                   brillo=.36, brilloU=.8, brilloR=.25, ambiente=.34, luz=dict(base=.75, fuerza=2.3, desde=[14, 26, -24], contra="#2BD9FF", contraF=1.0, radio=60),
                   focos=[dict(c="#2BD9FF", f=90, en=boca, r=22), dict(c="#2BD9FF", f=60, en=[bx, 2.5, bz - 2], r=22), dict(c="#2BD9FF", f=50, en=[gx, 3, gz - 2], r=20), dict(c="#9A5CFF", f=60, en=[0, 14, 6], r=30)])


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que in ("vistas", "todo"):
        hoja(T + "_vistas", reposo(), SOLO2, extra=agua() + espuma(ondas=False))
    fs = []
    if que in ("frente", "todo", "finales"):
        fs.append(frente())
    if que in ("fase2", "todo", "finales"):
        fs.append(foto2())
    if que in ("ataque", "todo", "finales"):
        fs.append(ataque())
    if fs:
        tomar(fs, T + "_plan", min(3, len(fs)))
        (SAL / f"{T}_plan.json").unlink(missing_ok=True)
    if que in ("cabeza", "revisa"):
        cabeza()
    if que in ("cuerpo", "revisa"):
        cuerpo()
    if que in ("hoja2", "revisa"):
        hoja2()
