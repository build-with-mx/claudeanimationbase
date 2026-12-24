"""Fotos del Dragón de Jade. Uso: fotos_dragon.py [vistas|frente|fase2|ataque|todo]   (para revisar: cerca, revisa1, hoja2, juntas, revisa, finales)"""
import json, math, random, sys
import numpy as np
from PIL import Image
from fotos import *

T = "JefeDragon"
SOLO2 = ["Grieta", "AlaLuz", "Cristal", "AroPerla"]               # piezas que sólo se ven en la fase 2
SOLO1 = ["PlacaPecho", "Teja", "Estandarte"]                      # piezas que se caen al pasar a la fase 2
FONDO = "#232A36"


def reposo():
    return {}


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
    por = {z["nombre"]: z for z in json.loads((SAL / f"{T}.json").read_text())["piezas"] if z.get("junta", True)}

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


def junta4(nombre, fotos, lado=700):
    for f in fotos:
        f.update(ancho=lado, alto=lado)
    tomar(fotos, nombre + "_plan", 2)
    h = Image.new("RGB", (lado * 2, lado * 2))
    for i, f in enumerate(fotos):
        h.paste(Image.open(SAL / f"{f['n']}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{f['n']}.png").unlink()
    h.save(SAL / f"{nombre}.png")
    (SAL / f"{nombre}_plan.json").unlink(missing_ok=True)


def hoja(nombre, pose=None, sin=(), giros=(0, 35, 90, 180), lado=700, sube=16, fondo=FONDO):
    ficha = json.loads((SAL / f"{T}.json").read_text())
    zs = [z for z in ficha["piezas"] if not any(z["nombre"].startswith(s) for s in sin)]
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in zs) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in zs) for i in range(3)]
    m = [(a + b) / 2 for a, b in zip(lo, hi)]
    orto = 1.06 * max(hi[1] - lo[1], hi[0] - lo[0], hi[2] - lo[2])
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{nombre}_{i}", orto=orto, camara=[m[0] - 90 * math.sin(a), m[1] + 90 * math.tan(math.radians(sube)), m[2] - 90 * math.cos(a)], mira=m, fondo=fondo,
                       cosas=[dict(modelo=T, pose=pose or {}, sin=list(sin))], brillo=.22, brilloU=.85,
                       luz=dict(fuerza=2.5, desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=orto * .8)))
    junta4(nombre, fs, lado)


def cerca(pose=None, sin=SOLO2, nombre=None):
    """Acercamientos: cara de frente, cara 3/4, vista del jugador (desde abajo), lomo por detrás."""
    k = dict(pose=pose or {}, sin=sin, fondo=FONDO)
    junta4(nombre or T + "_cerca", [
        retrato(T, T + "_c0", (0, 22, -66), (0, 23, -22), fov=30, **k),
        retrato(T, T + "_c1", (-24, 25, -52), (0, 23.5, -20), fov=30, **k),
        retrato(T, T + "_c2", (-16, 3, -54), (0, 13, -8), fov=42, **k),
        retrato(T, T + "_c3", (-30, 22, 40), (0, 12, 2), fov=40, **k)])


def revisa1(pose=None, sin=SOLO2, nombre=None):
    """Para revisar la postura: costado, vista del jugador, desde arriba y por detrás."""
    k = dict(pose=pose or {}, sin=sin, fondo=FONDO)
    junta4(nombre or T + "_revisa1", [
        retrato(T, T + "_r0", (-120, 14, 2), (0, 15, 2), fov=30, **k),
        retrato(T, T + "_r1", (-20, 4, -72), (0, 17, -8), fov=44, **k),
        retrato(T, T + "_r2", (0, 150, 44), (0, 8, 4), fov=30, **k),
        retrato(T, T + "_r3", (64, 30, 100), (0, 13, 4), fov=30, **k)])


VIOLETAS = ("#F6E6FF", "#F0B8FF", "#B45CFF", "#6E2CC4")


def _ficha():
    return {z["nombre"]: z for z in json.loads((SAL / f"{T}.json").read_text())["piezas"]}


def boca():
    """Punto (studs, en el modelo sin mover) de donde sale el aliento: entre los colmillos."""
    from dragon import CABEZA_GIRO, matriz
    return [float(v) for v in np.array(_ficha()["Cabeza"]["articulacion"]) + matriz((CABEZA_GIRO, 0, 0)) @ np.array([0, -20, -74.0]) / 8]


def alas(sube, abre, punta=0.6):
    """Las dos alas a la vez: `sube` grados hacia arriba y `abre` grados hacia el frente (lo contrario las pliega hacia atrás)."""
    p = {}
    for q, s in (("D", 1), ("I", -1)):
        p[f"Ala{q}1"] = dict(rot=[0, s * abre, s * sube])
        p[f"Ala{q}2"] = dict(rot=[0, s * abre * punta, s * sube * punta])
        p[f"Ala{q}3"] = dict(rot=[0, s * abre * punta, s * sube * punta * .6])
    return p


def vivo():
    """Fase 1 con un poco de vida para el retrato: voltea a ver a quien llega, entreabre el hocico, las alas abiertas (la de cerca más alta), los bigotes al aire y la cola en alto."""
    p = alas(4, 14)
    p.update({"Cuello2": dict(rot=[0, 8, 0]), "Cuello3": dict(rot=[0, 9, -3]), "Cuello4": dict(rot=[-3, 9, -3]), "Cabeza": dict(rot=[1, 10, -5]), "Mandibula": dict(rot=[-8, 0, 0]),
              "BigoteD1": dict(rot=[0, 0, 8]), "BigoteD2": dict(rot=[-8, -8, 0]), "BigoteI1": dict(rot=[0, 0, 6]), "BigoteI2": dict(rot=[6, 10, 0]),
              "AlaI1": dict(rot=[0, -16, -9]), "AlaD1": dict(rot=[0, 22, 12]), "AlaD2": dict(rot=[0, 8, 6]), "Cola3": dict(rot=[-4, -6, 0]), "Cola4": dict(rot=[-8, -8, 0]), "Cola5": dict(rot=[-10, -10, 0])})
    return p


def fase2(sube=12, abre=10, boca_=16, perla=(0, -1.2, -5.5)):
    """Fase 2: ya sin placas, tejas ni estandartes (van en SOLO1). La perla sale a flotar frente al pecho con su aro, las alas de energía se abren y suben, la cabeza se alza y ruge."""
    p = alas(sube, abre)
    p.update({"Perla": dict(pos=list(perla)), "AroPerla": dict(rot=[0, 0, 45]),
              "Cuello3": dict(rot=[5, 0, 0]), "Cuello4": dict(rot=[5, 0, 0]), "Cabeza": dict(rot=[6, 0, 0]), "Mandibula": dict(rot=[-boca_, 0, 0]),
              "BigoteD1": dict(rot=[0, 0, 12]), "BigoteI1": dict(rot=[0, 0, -12]), "Cola4": dict(rot=[-8, 0, 0]), "Cola5": dict(rot=[-12, 0, 0])})
    return p


def hoja2(nombre=None, pose=None):
    """Hoja de la fase 2: frente, tres cuartos, costado y de lejos (60 m), para ver que el cambio se nota."""
    k = dict(pose=pose or fase2(), sin=SOLO1, fondo="#12161F", brillo=.3, brilloU=.75)
    junta4(nombre or T + "_hoja2", [
        retrato(T, T + "_d0", (0, 16, -120), (0, 17, 0), fov=30, **k),
        retrato(T, T + "_d1", (-62, 12, -92), (0, 16, 0), fov=30, **k),
        retrato(T, T + "_d2", (-125, 16, 4), (0, 17, 4), fov=30, **k),
        retrato(T, T + "_d3", (-110, 30, -180), (0, 16, 0), fov=40, **k)])


def juntas_cerca():
    """Para revisar uniones: cuello de lado en reposo y doblado, patas de lado y cola por detrás."""
    k = dict(sin=SOLO2, fondo=FONDO)
    dobla = {"Cuello1": dict(rot=[-25, 0, 0]), "Cuello2": dict(rot=[30, 0, 0]), "Cuello3": dict(rot=[-30, 0, 0]), "Cabeza": dict(rot=[25, 0, 0]),
             "Cola2": dict(rot=[0, 30, 0]), "Cola3": dict(rot=[-25, 0, 0]), "Cola4": dict(rot=[0, -30, 0]), "HombroI": dict(rot=[25, 0, 0]), "AntebrazoI": dict(rot=[-30, 0, 0]), "PiernaI": dict(rot=[25, 0, 0])}
    junta4(T + "_juntas", [
        retrato(T, T + "_j0", (-70, 20, -8), (0, 20, -8), fov=30, pose={}, **k),
        retrato(T, T + "_j1", (-70, 20, -8), (0, 20, -8), fov=30, pose=dobla, **k),
        retrato(T, T + "_j2", (-70, 8, 2), (0, 8, 2), fov=30, pose=dobla, **k),
        retrato(T, T + "_j3", (-30, 30, 80), (0, 10, 16), fov=30, pose=dobla, **k)])


# ───────────── las fotos que se entregan ─────────────
def frente():
    return retrato(T, T + "_frente", (-80, 7, -100), (-2, 16.3, 3), pose=vivo(), sin=SOLO2, fov=24, fondo=FONDO, brillo=.28, brilloU=.9,
                   luz=dict(fuerza=2.3, desde=[-22, 30, -26], contra="#7fa8ff", contraF=1.3, radio=48),
                   focos=[dict(c="#B45CFF", f=70, en=[-2, 9, -17], r=14)])


def foto2():
    pose = fase2(sube=16, abre=2, boca_=18)
    pose["Cuello2"] = dict(rot=[0, 8, 0])
    pose["Cuello3"] = dict(rot=[0, 8, 0])
    pose["Cuello4"] = dict(rot=[0, 8, 0])
    pose["Cabeza"] = dict(rot=[-2, 8, -4])
    pose["AlaD1"], pose["AlaD2"] = dict(rot=[0, 16, 22]), dict(rot=[0, 6, 10])
    perla = mundo("Perla", _ficha()["Perla"]["articulacion"], pose)
    return retrato(T, T + "_fase2", (-66, 10, -114), (1, 17.5, 2), pose=pose, sin=SOLO1, fov=23.5, fondo="#0C0F16", brillo=.32, brilloU=.78, ambiente=.4,
                   luz=dict(base=.8, fuerza=2.2, desde=[-14, 28, -26], contra="#B45CFF", contraF=.9, contraDesde=[16, 10, 24], radio=48),
                   focos=[dict(c="#F0B8FF", f=40, en=[perla[0], perla[1], perla[2] - 3], r=12), dict(c="#B45CFF", f=120, en=[0, 30, 10], r=26)])


def abanico(cx, cz, r0, r1, corte, a1, a0, paso=3.0, sem=1):
    """Aviso en abanico hecho de cuadritos (ángulos en grados desde el frente −Z, positivos hacia −X). El fuego barre de a1 hacia a0: de `corte` a a1 ya ardió
    (charco con llamas); de a0 a `corte` es el aviso que falta."""
    r, e = random.Random(sem), []
    n = int(r1 / paso) + 1
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            x, z = i * paso, j * paso
            d, a = math.hypot(x, z), math.degrees(math.atan2(-x, -z))
            if not (r0 <= d <= r1 and a0 <= a <= a1):
                continue
            orilla = d < r0 + paso or d > r1 - paso or a < a0 + 180 * paso / (math.pi * d) or a > a1 - 180 * paso / (math.pi * d)
            if a > corte:                                                                    # ya pasó el fuego: piso que arde
                f = 1 - (a - corte) / max(1, a1 - corte)
                e.append(dict(g="caja", t=[paso - .35, .08, paso - .35], en=[cx + x, .12, cz + z], c=r.choice(VIOLETAS[1:3]), neon=.45 + .5 * f, a=.5 + .4 * f, suma=True))
                if r.random() < .35 + .4 * f:
                    w, h = r.uniform(.3, .7), r.uniform(.8, 4.2) * (.4 + f)
                    e.append(dict(g="caja", t=[w, h, w], en=[cx + x + r.uniform(-1, 1), h / 2 + r.uniform(0, 1.5 * f), cz + z + r.uniform(-1, 1)], c=r.choice(VIOLETAS[:3]), neon=1.0, a=.85, suma=True))
            elif orilla or (i + j) % 2 == 0:                                                 # aviso: orilla llena y tablero adentro
                e.append(dict(g="caja", t=[paso - .5, .06, paso - .5], en=[cx + x, .11, cz + z], c="#F0B8FF" if orilla else "#B45CFF", neon=.75 if orilla else .4, a=.8 if orilla else .45, suma=True))
    return e


def brote(x, z, alto, sem=1, giro=0):
    """Racimo de cristales que brota del piso (cajas inclinadas con la punta encendida) y su cuadro en el piso."""
    r, e = random.Random(sem), anillo(x, .12, z, 5.2, .4, "#B45CFF", .9, .12, None, giro)
    for k, (dx, dz, f, inc) in enumerate(((0, 0, 1, 0), (1.3, .4, .6, 18), (-1.2, .6, .55, -20), (.3, -1.3, .45, 12), (-.5, 1.2, .35, -10))):
        h, w = alto * f, 1.9 * (.55 + .45 * f)
        rot = [inc * .6, giro + 20 * k, inc]
        e.append(dict(g="caja", t=[w, h, w], en=[x + dx, h / 2 - .2, z + dz], rot=rot, c="#7030B8", r=.35))
        e.append(dict(g="caja", t=[w * .7, h * .3, w * .7], en=[x + dx - math.sin(math.radians(inc)) * h * .55, h * 1.02, z + dz], rot=rot, c="#F0B8FF", neon=1.0))
    for _ in range(10):
        q, d, t = r.uniform(0, 2 * math.pi), r.uniform(1.5, 4), r.uniform(.25, .55)
        e.append(dict(g="caja", t=[t, t, t], en=[x + math.cos(q) * d, r.uniform(.4, alto * .8), z + math.sin(q) * d], rot=[0, 45 * r.random(), 0], c=r.choice(VIOLETAS[:3]), neon=1.05))
    return e


def ataque():
    """«Aliento del templo» en la fase 2: agachado, barre el piso con fuego violeta de su izquierda a su derecha. Por donde pasó el piso arde; adelante se ve el aviso
    en abanico, y el jugador corre para salir de él con la perla persiguiéndolo (cuadro que lo sigue). Al fondo quedan los cristales que brotaron en fila."""
    en = [0, 0, 12]
    pose = fase2(sube=20, abre=6, boca_=26, perla=(0, 0, 0))
    giro = -12                                                                               # hacia dónde apunta la cabeza en este instante (negativo: a su derecha)
    pose.update({"Cuello1": dict(rot=[-12, giro * .2, 0]), "Cuello2": dict(rot=[-14, giro * .25, 0]), "Cuello3": dict(rot=[2, giro * .25, 0]), "Cuello4": dict(rot=[8, giro * .3, 0]),
                 "Cabeza": dict(rot=[8, 0, -4]), "BigoteD1": dict(rot=[0, 0, 14]), "BigoteI1": dict(rot=[0, 0, -14]),
                 "Cola2": dict(rot=[-6, 0, 0]), "Cola3": dict(rot=[-10, 0, 0]), "Cola4": dict(rot=[-12, 0, 0]), "Cola5": dict(rot=[-14, 0, 0])})
    jugador = [25, 0, -22]
    descanso = _ficha()["Perla"]["articulacion"]
    meta = [jugador[0] + 12, 7.5, jugador[2] + 5]                                           # la perla ya casi lo alcanza
    pose["Perla"] = dict(pos=[meta[i] - descanso[i] - en[i] for i in range(3)])
    pose["AroPerla"] = dict(rot=[0, 0, 20])
    o = mundo("Cabeza", boca(), pose, en)
    a = math.radians(giro - 1)
    fin = [en[0] - math.sin(a) * 47, .4, en[2] - math.cos(a) * 47]
    d = [fin[i] - o[i] for i in range(3)]
    largo = math.sqrt(sum(q * q for q in d))
    ex = rayo(o, d, largo, ("#6E2CC4", "#B45CFF", "#F6E6FF"), (1.5, 7.5), 5) + golpe(fin[0], fin[2], 3, 1.1, VIOLETAS)
    ex += abanico(en[0], en[2], 20, 56, giro, 50, -44, 3.0, 4)
    for k, (x, z) in enumerate(((-30, 6), (-36, -3), (-42, -12), (-48, -21))):                # cristales en fila (ataque anterior)
        ex += brote(x, z, 5 + 1.6 * k, 20 + k, 12 * k)
    ex += anillo(meta[0], .13, meta[2], 6.5, .5, "#F0B8FF", 1.0, .14) + anillo(meta[0], .13, meta[2], 3.4, .4, "#B45CFF", .9, .14, None, 45)
    ex.append(dict(g="caja", t=[.5, meta[1] - 2, .5], en=[meta[0], (meta[1] - 2) / 2, meta[2]], c="#F0B8FF", neon=.8, a=.3, suma=True))
    cosas = piso(6, ("JefeDragonLosaA", "JefeDragonLosaB", "JefeDragonLosaC")) + [dict(modelo="Jugador", en=jugador, giro=235)]
    return retrato(T, T + "_ataque", (82, 11, -76), (11.5, 14.6, -14), pose=pose, sin=SOLO1, cosas=cosas, extra=ex, fov=37, ancho=1500, alto=1400, fondo="#07080C", niebla=["#07080C", 120, 220],
                   brillo=.32, brilloU=.82, brilloR=.25, ambiente=.36, luz=dict(base=.8, fuerza=2.4, desde=[14, 28, -22], contra="#B45CFF", contraF=.8, radio=60),
                   focos=[dict(c="#B45CFF", f=60, en=[fin[0], 3, fin[2] - 2], r=28), dict(c="#F0B8FF", f=40, en=[o[0], o[1] - 1, o[2] - 3], r=16),
                          dict(c="#F0B8FF", f=40, en=[meta[0], meta[1], meta[2] - 3], r=12)]), en


def juntas3(nombre="JefeDragon_finales"):
    """Las tres fotos finales en una hoja chica, para revisarlas de un vistazo."""
    h = Image.new("RGB", (2100, 700), "#000000")
    for i, n in enumerate(("frente", "fase2", "ataque")):
        im = Image.open(SAL / f"{T}_{n}.png").convert("RGB")
        im.thumbnail((700, 700))
        h.paste(im, (i * 700 + (700 - im.width) // 2, (700 - im.height) // 2))
    h.save(SAL / f"{nombre}.png")


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que in ("vistas", "todo", "revisa"):
        hoja(T + "_vistas", reposo(), SOLO2)
    if que in ("cerca",):
        cerca()
    if que in ("revisa1",):
        revisa1()
    if que in ("hoja2", "revisa"):
        hoja2()
    if que in ("juntas",):
        juntas_cerca()
    fs = []
    if que in ("frente", "todo", "finales"):
        fs.append(frente())
    if que in ("fase2", "todo", "finales"):
        fs.append(foto2())
    if que in ("ataque", "todo", "finales"):
        f, en = ataque()
        f["cosas"][0]["en"] = en
        fs.append(f)
    if fs:
        tomar(fs, T + "_plan", min(3, len(fs)))
        (SAL / f"{T}_plan.json").unlink(missing_ok=True)
    if que == "finales":
        juntas3()
