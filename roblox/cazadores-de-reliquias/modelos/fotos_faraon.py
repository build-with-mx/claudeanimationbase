"""Fotos del Faraón Maldito. Uso: fotos_faraon.py [vistas|frente|fase2|ataque|todo]   (para revisar: cerca, hoja2, revisa)"""
import json, math, random, sys
import numpy as np
from PIL import Image
from fotos import *

T = "JefeFaraon"
SOLO2 = ["Craneo", "Mandibula", "Canopo", "Llama"]          # piezas que sólo se ven en la fase 2
FONDO = "#232A36"
VERDES = ("#F2FFD0", "#B6FF3C", "#4DFF5A", "#1FA838")
CANOPOS = ((84, -84), (84, 84), (-84, 84), (-84, -84))      # dónde descansan los vasos (cubitos), igual que en faraon.py


def reposo():
    """Fase 1, quieto: es la postura con la que sale del taller."""
    return {}


def vivo():
    """Fase 1 con un poco de vida para el retrato: cabeza ladeada, cayado adelantado, mayal colgando, pedazos a distinta altura."""
    return {"Collar": dict(rot=[-4, -5, -2]), "PalmaD": dict(pos=[.6, 2.6, 1.5], rot=[-8, 10, -8]), "PalmaI": dict(pos=[-.4, -1.2, 2], rot=[4, -12, 8]),
            "Tira1": dict(rot=[0, 0, 5]), "Tira2": dict(rot=[0, 0, 9]), "Tira3": dict(rot=[0, 0, 13]),
            "PupilaD": dict(pos=[.12, -.06, 0]), "PupilaI": dict(pos=[.12, -.06, 0]),
            "Punta": dict(pos=[.3, -.2, 0], rot=[0, 14, 5]), "Escombro1": dict(pos=[.4, .5, 0], rot=[20, 30, 0]), "Escombro3": dict(pos=[-.5, .3, 0]),
            "Esquirla": dict(pos=[-.6, .5, 0], rot=[0, 0, 8]), "Venda1": dict(rot=[0, 0, 6]), "Venda2": dict(rot=[0, 0, -5]), "CobraCabeza": dict(rot=[-6, 0, 0])}


def fase2(abre=28, t=0.0, quijada=16, radio=15.0, manos=True):
    """La máscara abierta como puerta, el cráneo asomado, la cobra de pie, las costillas abiertas y los vasos en su órbita (t = vueltas). La barba ya se cayó."""
    p = {"MitadD": dict(rot=[0, -abre, 0]), "MitadI": dict(rot=[0, abre, 0]), "Barba": dict(oculta=True),
         "Craneo": dict(pos=[0, .5, -1.7], rot=[-5, 0, 0]), "Mandibula": dict(rot=[-quijada, 0, 0]),
         "CobraA": dict(pos=[0, .3, -.5], rot=[14, 0, 0]), "CobraB": dict(rot=[10, 0, 0]), "CobraCabeza": dict(rot=[-28, 0, 0]),
         "CostillaD": dict(rot=[0, -55, 0]), "CostillaI": dict(rot=[0, 55, 0]), "Corazon": dict(pos=[0, 0, -.6]),
         "Esquirla": dict(pos=[-1.5, .6, 0], rot=[0, 0, 14]), "Punta": dict(pos=[0, -.4, 0], rot=[0, 30, 6])}
    if manos:
        p.update({"PalmaD": dict(pos=[3.5, 5.5, -2], rot=[-14, 0, -18]), "PalmaI": dict(pos=[-3.5, 5.5, -2], rot=[-14, 0, 18])})
    for k in range(4):
        a = 2 * math.pi * (t + k / 4) + math.pi / 4
        x0, z0 = CANOPOS[k]
        x, z = radio * math.sin(a), -radio * math.cos(a)
        p[f"Canopo{k + 1}"] = dict(pos=[x - x0 / 8, .9 * math.sin(a * 2 + k), z - z0 / 8], rot=[0, math.degrees(math.atan2(-x, -z)) - math.degrees(math.atan2(-x0, -z0)), 0])
    return p


# ───────────── dónde queda un punto de una pieza ya con la pose (para apuntar rayos y luces) ─────────────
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
    por = {z["nombre"]: z for z in json.loads((SAL / f"{T}.json").read_text())["piezas"] if z["junta"]}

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


# ───────────── hojas para revisar ─────────────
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


def hoja(nombre, pose=None, sin=(), giros=(0, 35, 90, 180), lado=700, sube=16, fondo=FONDO):
    """Hoja 2×2 sin perspectiva, como `vistas` del taller pero con menos resplandor (tanto oro junto se quemaba)."""
    ficha = json.loads((SAL / f"{T}.json").read_text())
    zs = [z for z in ficha["piezas"] if not any(z["nombre"].startswith(s) for s in sin)]
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in zs) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in zs) for i in range(3)]
    m = [(a + b) / 2 for a, b in zip(lo, hi)]
    orto = 1.08 * max(hi[1] - lo[1], hi[0] - lo[0], hi[2] - lo[2])
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{nombre}_{i}", orto=orto, camara=[m[0] - 90 * math.sin(a), m[1] + 90 * math.tan(math.radians(sube)), m[2] - 90 * math.cos(a)], mira=m, fondo=fondo,
                       cosas=[dict(modelo=T, pose=pose or {}, sin=list(sin))], brillo=.22, brilloU=.8,
                       luz=dict(fuerza=2.5, desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=orto * .8)))
    junta4(nombre, fs, lado)


def cerca(pose=None, sin=SOLO2, nombre=None):
    """Hoja de acercamientos: cara, vista del jugador (desde abajo), pecho y mano."""
    k = dict(pose=pose or {}, sin=sin, fondo=FONDO)
    junta4(nombre or T + "_cerca", [
        retrato(T, T + "_c0", (0, 16.5, -34), (0, 15.5, 0), fov=26, **k),
        retrato(T, T + "_c1", (-22, 2, -44), (0, 11.5, 0), fov=34, **k),
        retrato(T, T + "_c2", (6, 5, -24), (0, 5.5, 0), fov=30, **k),
        retrato(T, T + "_c3", (26, 9, -24), (12, 6.5, -1), fov=30, **k)])


def hoja2():
    """Hoja de la fase 2: frente, tres cuartos, el cráneo de cerca y por detrás."""
    k = dict(pose=fase2(), fondo="#12161F", brillo=.3, brilloU=.75)
    junta4(T + "_hoja2", [
        retrato(T, T + "_d0", (0, 12, -74), (0, 11.5, 0), fov=30, **k),
        retrato(T, T + "_d1", (-30, 9, -62), (0, 11.5, 0), fov=32, **k),
        retrato(T, T + "_d2", (-5, 13.5, -34), (0, 14.6, 0), fov=28, **k),
        retrato(T, T + "_d3", (26, 20, 60), (0, 11.5, 0), fov=32, **k)])


# ───────────── las fotos que se entregan ─────────────
def frente():
    return retrato(T, T + "_frente", (-27, 3.5, -92), (0, 11.1, 0), pose=vivo(), sin=SOLO2, fov=19.5, fondo=FONDO, brillo=.3, brilloU=.74,
                   luz=dict(fuerza=2.7, desde=[-16, 24, -22], contra="#7fa8ff", contraF=1.3, radio=30),
                   focos=[dict(c="#4DFF5A", f=8, en=[0, 5.5, -6], r=9)])


def foto2():
    pose = fase2(t=.055, radio=17.5)
    pose["Collar"] = dict(rot=[-4, 3, 0])
    pose["PalmaD"], pose["PalmaI"] = dict(pos=[2, 7.5, 0], rot=[-12, 0, -16]), dict(pos=[-2, 6.5, 0], rot=[-12, 0, 16])
    for k in range(4):
        pose[f"Canopo{k + 1}"]["pos"][1] -= 2.2
    ojo = mundo("Craneo", [0, 15.8, -7], pose)
    return retrato(T, T + "_fase2", (9, 5, -96), (0, 11.2, 0), pose=pose, fov=24.5, fondo="#0C0F16", brillo=.32, brilloU=.74, ambiente=.4,
                   luz=dict(base=.85, fuerza=2.4, desde=[10, 26, -26], contra="#3BFF6A", contraF=.7, contraDesde=[-16, 4, 22], radio=36),
                   focos=[dict(c="#4DFF5A", f=22, en=ojo, r=12), dict(c="#4DFF5A", f=14, en=[0, 5.5, -7], r=9)])


def sello(x, z, lado, c="#4DFF5A", neon=1.0, a=None, lleno=0.0):
    """Sello en el piso: cuadro, rombo adentro y punto al centro."""
    e = anillo(x, .13, z, lado, .45, c, neon, .14, a) + anillo(x, .13, z, lado * .5, .35, c, neon, .14, a, 45)
    e.append(dict(g="caja", t=[.9, .14, .9], en=[x, .13, z], rot=[0, 45, 0], c=c, neon=neon))
    if lleno:
        e.append(dict(g="caja", t=[lado, .05, lado], en=[x, .1, z], c=c, neon=.6, a=lleno, suma=True))
    return e


def ataque():
    """«Juicio del cráneo»: el rayo verde barre el piso de derecha a izquierda; por donde pasó quedan sellos ardiendo y adelante se dibujan los avisos."""
    en = [0, 3.5, 8]
    pose = fase2(abre=30, t=-.01, quijada=30, radio=16.5)
    pose["Collar"] = dict(rot=[-13, 15, 0])
    pose["PalmaD"] = dict(pos=[3, 5.5, -3], rot=[-30, 10, -20])
    pose["PalmaI"] = dict(pos=[-8, 7.5, -1], rot=[-22, -18, 26])
    o = mundo("Craneo", [0, 12.3, -4.6], pose, en)
    fin = [-9, .4, -27]
    d = [fin[i] - o[i] for i in range(3)]
    largo = math.sqrt(sum(q * q for q in d))
    r = random.Random(7)
    ex = rayo(o, d, largo, ("#1FA838", "#4DFF5A", "#F2FFD0"), (1.3, 4.6), 5) + golpe(fin[0], fin[2], 3, .95, VERDES)
    camino = [(17, -20.5), (11.5, -25), (5, -27.8), (-2, -28.4)]              # por donde ya pasó: sellos que arden
    for k, (x, z) in enumerate(camino):
        f = (k + 1) / len(camino)
        ex += sello(x, z, 6.2, "#4DFF5A", .5 + .5 * f, None, .1 + .14 * f)
        for _ in range(int(5 + 9 * f)):
            w, h = r.uniform(.25, .6), r.uniform(.8, 3.6) * f
            ex.append(dict(g="caja", t=[w, h, w], en=[x + r.uniform(-2.6, 2.6), h / 2 + r.uniform(0, 1.6 * f), z + r.uniform(-2.6, 2.6)], c=r.choice(VERDES[1:3]), neon=1.0, a=.85, suma=True))
    for x, z in ((-16, -24), (-22, -19)):                                          # por donde va a pasar: aviso
        ex += sello(x, z, 6.2, "#B6FF3C", .55, .7)
    boca = mundo("Craneo", [0, 12.3, -5.5], pose, en)
    cosas = piso(5, ("JefeFaraonLosaA", "JefeFaraonLosaB", "JefeFaraonLosaC")) + [dict(modelo="Jugador", en=[11, 0, -41], giro=170)]
    return retrato(T, T + "_ataque", (8, 9, -78), (-4.5, 9.6, -6), pose=pose, cosas=cosas, extra=ex, fov=38, ancho=1500, alto=1400, fondo="#07080C", niebla=["#07080C", 90, 170],
                   brillo=.34, brilloU=.8, brilloR=.25, ambiente=.34, luz=dict(base=.8, fuerza=2.4, contra="#35FF6E", contraF=.8),
                   focos=[dict(c="#4DFF5A", f=60, en=[fin[0], 2.5, fin[2] - 2], r=26), dict(c="#B6FF3C", f=30, en=boca, r=16), dict(c="#4DFF5A", f=30, en=[2.5, 2, -27], r=18)]), en


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    if que in ("vistas", "todo", "revisa"):
        hoja(T + "_vistas", reposo(), SOLO2)
    if que in ("cerca", "revisa"):
        cerca()
    if que in ("hoja2", "revisa"):
        hoja2()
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
