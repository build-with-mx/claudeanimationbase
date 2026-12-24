"""Fotos del Dios Olvidado. Uso: fotos_dios.py [vistas|frente|fase2|ataque|todo]   (para revisar: cerca, hoja2, revisa)"""
import json, math, random, sys
import numpy as np
from PIL import Image
from fotos import *

T = "JefeDios"
SOLO2 = ["Noche", "Sombra", "Brillo"]          # piezas que sólo existen en la fase 2
SOLO1 = ["Torso", "Cabeza", "Mascara", "Regazo", "MantoMedio", "MantoBajo"]   # piezas que se apagan (o se caen) en la fase 2
FONDO = "#232A36"
YD = 19.0                                       # altura del centro del disco (studs)
RELIQUIAS = ("Cubo", "Mascara", "Espada", "Engrane", "Pluma", "Jade")
ALTO_R = 3.75                                  # altura de la órbita de las reliquias en reposo (studs), igual que en dios.py
LUZ = dict(fuerza=2.2, desde=[-16, 26, -22], contra="#7fa8ff", contraF=1.2, radio=34)


def reposo():
    """Fase 1, quieto: es la postura con la que sale del taller."""
    return {}


def orbita(t=0.0, radio=14.75, alto=ALTO_R, sube=0.0, inclina=0.0):
    """Pose de las seis reliquias en su órbita. t = vueltas; radio y alto en studs; inclina = grados que se ladea el anillo (sube por la derecha del jefe)."""
    p = {}
    for k, n in enumerate(RELIQUIAS):
        a0 = math.radians(25 + 60 * k)
        a = a0 + 2 * math.pi * t
        x0, z0 = round(118 * math.sin(a0)) / 8, round(-118 * math.cos(a0)) / 8
        x, z = radio * math.sin(a), -radio * math.cos(a)
        y = alto + sube * math.sin(2 * a + k) + x * math.tan(math.radians(inclina))
        p["Reliquia" + n] = dict(pos=[x - x0, y - ALTO_R, z - z0], rot=[0, -math.degrees(a - a0), 0])
    return p


def vivo():
    """Fase 1 con vida para el retrato: cabeza apenas ladeada, anillos del disco a medio giro, manos a distinta altura, placas del manto desfasadas."""
    p = {"Cabeza": dict(rot=[3, -4, 0]), "AreteD": dict(rot=[0, 0, 5]), "AreteI": dict(rot=[0, 0, -7]),
         "Disco": dict(pos=[0, .75, 0]), "AnilloMedio": dict(rot=[0, 0, 22.5]), "LunaD": dict(rot=[0, 0, -6]), "LunaI": dict(rot=[0, 0, -6]),
         "Nucleo": dict(rot=[20, 35, 0]),
         "MantoMedio": dict(pos=[0, -.25, 0]), "MantoBajo": dict(pos=[0, -.3, 0]),
         "Peldano1": dict(pos=[0, -.3, -.2], rot=[0, 8, 0]), "Peldano2": dict(pos=[.3, -.6, -.3]), "Peldano3": dict(pos=[-.4, -.9, -.5], rot=[0, 20, 0]),
         "ManoAltaD": dict(pos=[.5, .6, -.5]), "ManoAltaI": dict(pos=[-.3, -.4, 0]), "ManoMediaD": dict(pos=[0, .4, -1.5]), "ManoMediaI": dict(pos=[0, -.5, -.5]),
         "ManoBajaD": dict(pos=[.5, -.3, -1]), "ManoBajaI": dict(pos=[-.5, .5, 0])}
    p.update(orbita(t=.045, sube=.5))
    return p


def fase2(abre=4.0, gira=14, t=0.1, radio=17.0):
    """Eclipse: las piezas de mármol se cambian por las de noche, la máscara ya cayó, el disco se parte en dos medias lunas que se separan y se ladean,
    aparecen las manos de sombra y las reliquias suben encendidas a girar alrededor del pecho."""
    p = {n: dict(oculta=True) for n in SOLO1}
    p.update({"LunaD": dict(pos=[abre, 0, 0], rot=[0, 0, -gira]), "LunaI": dict(pos=[-abre, 0, 0], rot=[0, 0, gira]),
              "AnilloMedio": dict(rot=[0, 0, 45]), "Nucleo": dict(rot=[35, 45, 0], pos=[0, 0, -.6]),
              "NocheMantoMedio": dict(pos=[0, -.5, 0]), "NocheMantoBajo": dict(pos=[0, -.6, 0]),
              "Peldano1": dict(pos=[.6, -.6, -.6], rot=[10, 25, 0]), "Peldano2": dict(pos=[-.8, -1, -.5], rot=[0, 40, 12]), "Peldano3": dict(pos=[.9, -1.4, -1], rot=[20, 10, 0])})
    p.update(orbita(t=t, radio=radio, alto=12, sube=.8, inclina=14))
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
        if o and ("pos" in o or "rot" in o):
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


def hoja(nombre, pose=None, sin=(), giros=(0, 35, 90, 180), lado=700, sube=16, fondo=FONDO, fuerza=2.1):
    """Hoja 2×2 sin perspectiva, como `vistas` del taller pero con menos sol y menos resplandor (el mármol y el oro se quemaban)."""
    pose = pose or {}
    ficha = json.loads((SAL / f"{T}.json").read_text())
    zs = [z for z in ficha["piezas"] if not any(z["nombre"].startswith(s) for s in sin) and not pose.get(z["nombre"], {}).get("oculta")]
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in zs) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in zs) for i in range(3)]
    m = [(a + b) / 2 for a, b in zip(lo, hi)]
    orto = 1.06 * max(hi[1] - lo[1], hi[0] - lo[0], hi[2] - lo[2])
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{nombre}_{i}", orto=orto, camara=[m[0] - 90 * math.sin(a), m[1] + 90 * math.tan(math.radians(sube)), m[2] - 90 * math.cos(a)], mira=m, fondo=fondo,
                       cosas=[dict(modelo=T, pose=pose, sin=list(sin))], brillo=.2, brilloU=.82,
                       luz=dict(fuerza=fuerza, desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=orto * .8)))
    junta4(nombre, fs, lado)


def cerca(pose=None, sin=SOLO2, nombre=None):
    """Hoja de acercamientos: la cara, lo que ve el jugador (desde abajo), el pecho con el manto y una mano."""
    k = dict(pose=pose or {}, sin=sin, fondo=FONDO, brillo=.2, brilloU=.82, luz=LUZ)
    junta4(nombre or T + "_cerca", [
        retrato(T, T + "_c0", (-9, 23, -40), (0, 22.3, -3), fov=30, **k),
        retrato(T, T + "_c1", (-20, 1.5, -58), (0, 13.5, 0), fov=42, **k),
        retrato(T, T + "_c2", (10, 14, -38), (0, 9.3, -2), fov=38, **k),
        retrato(T, T + "_c3", (34, 20, -22), (12, 17.3, -1), fov=40, **k)])


def hoja2():
    """Hoja de la fase 2: frente, tres cuartos, el rostro de luz de cerca y desde abajo."""
    k = dict(pose=fase2(), fondo="#10131C", brillo=.3, brilloU=.72, luz=dict(LUZ, fuerza=1.7))
    junta4(T + "_hoja2", [
        retrato(T, T + "_d0", (0, 16, -84), (0, 15, 0), fov=30, **k),
        retrato(T, T + "_d1", (-34, 12, -72), (0, 15, 0), fov=30, **k),
        retrato(T, T + "_d2", (-7, 22, -40), (0, 21.7, -3), fov=30, **k),
        retrato(T, T + "_d3", (22, 2, -52), (0, 14, 0), fov=40, **k)])


# ───────────── las fotos que se entregan ─────────────
ORO = ("#FFFBE6", "#FFF2B8", "#FFD75A", "#E8A51C")
VIOLETAS = ("#F1ECFF", "#D7B4FF", "#B26BFF", "#6A2FD0")


def frente():
    return retrato(T, T + "_frente", (-24, 24, -93), (0, 14.4, 0), pose=vivo(), sin=SOLO2, fov=25.5, fondo=FONDO, brillo=.24, brilloU=.8,
                   luz=dict(fuerza=2.2, desde=[-18, 24, -24], contra="#7fa8ff", contraF=1.3, radio=36),
                   focos=[dict(c="#7FE8FF", f=10, en=[0, 12.7, -6], r=10)])


def foto2():
    pose = fase2(abre=5.5, gira=18, t=.2)
    pose["NocheCabeza"] = dict(rot=[4, 5, 0])
    pose.update({"ManoAltaD": dict(pos=[1, 1.5, -1], rot=[0, 0, -6]), "ManoAltaI": dict(pos=[-1, 1.2, -1], rot=[0, 0, 6]),
                 "ManoMediaD": dict(pos=[.5, 0, -2]), "ManoMediaI": dict(pos=[-.5, .5, -2]),
                 "SombraAltaD": dict(pos=[0, .5, 0]), "SombraBajaI": dict(pos=[0, -.5, 0])})
    cara = mundo("NocheCabeza", [0, 20.75, -5], pose)
    return retrato(T, T + "_fase2", (30, 5.5, -98), (0, 15, 0), pose=pose, fov=26, fondo="#0B0D16", brillo=.34, brilloU=.72, ambiente=.4,
                   luz=dict(base=.8, fuerza=1.7, desde=[14, 24, -26], contra="#B26BFF", contraF=1.3, contraDesde=[-18, 6, 20], radio=38),
                   focos=[dict(c="#FFF2B8", f=26, en=[cara[0], cara[1], cara[2] - 2.5], r=12), dict(c="#B26BFF", f=18, en=[0, 6, -12], r=14)])


def casilla(x, z, lado, c, neon=1.0, a=None, lleno=0.0, g=.4):
    e = anillo(x, .13, z, lado, g, c, neon, .14, a)
    if lleno:
        e.append(dict(g="caja", t=[lado, .05, lado], en=[x, .1, z], c=c, neon=.6, a=lleno, suma=True))
    return e


def ataque():
    """«Juicio de luz y sombra»: el piso se parte en dos por donde mira el jefe. La mitad de luz (su derecha) estalla en columnas cuadradas, casilla sí, casilla no;
    en la mitad de sombra ya se dibujan las casillas que estallarán después. El jugador acaba de cruzar la raya."""
    en = [0, 3.5, 12]
    pose = fase2(abre=4.5, gira=16, t=.52, radio=19)
    pose["NocheCabeza"] = dict(rot=[-7, 0, 0])
    pose.update({"ManoAltaD": dict(pos=[3, 4, -2], rot=[-20, 0, -14]), "ManoMediaD": dict(pos=[1, 3, -3], rot=[-40, 0, 0]), "ManoBajaD": dict(pos=[4, 2, -4], rot=[0, 0, -160]),
                 "ManoAltaI": dict(pos=[-1, 1, 0]), "ManoBajaI": dict(pos=[-2, 1, -2]),
                 "SombraAltaI": dict(pos=[-1, 2, -3]), "SombraMediaI": dict(pos=[-2, 1, -5], rot=[-25, 0, 0]), "SombraBajaI": dict(pos=[-1, 0, -4])})
    r = random.Random(11)
    ex = []
    # la raya que parte el piso
    ex.append(dict(g="caja", t=[.5, .2, 150], en=[0, .14, -30], c="#FFFFFF", neon=1.2))
    ex.append(dict(g="caja", t=[.18, 3.2, 150], en=[0, 1.7, -30], c="#FFF2B8", neon=.8, a=.16, suma=True))
    # mitad de luz: columnas en las casillas que tocan (las de junto a la cámara se dejan sólo como casilla para no tapar la foto)
    for i in range(8):
        for j in range(12):
            x, z = 4 + 8 * i, 24 - 8 * j
            if abs(x - en[0]) < 12 and z > -2:
                continue
            if (i + j) % 2 == 0:
                ex += casilla(x, z, 7.2, ORO[1], 1.1, None, .22, .5)
                if z < -14 or x > 44:
                    continue
                h = r.uniform(9, 15)
                for w, a in ((6.4, .04), (3.8, .08), (1.4, .35)):
                    ex.append(dict(g="caja", t=[w, h, w], en=[x, h / 2, z], c=ORO[1] if w > 2 else ORO[0], neon=.8, a=a, suma=True))
                for _ in range(6):
                    w, y = r.uniform(.3, .7), r.uniform(1, h * .9)
                    ex.append(dict(g="caja", t=[w, w * r.uniform(1, 3), w], en=[x + r.uniform(-3.2, 3.2), y, z + r.uniform(-3.2, 3.2)], c=r.choice(ORO[:3]), neon=1.1))
            else:
                ex += casilla(x, z, 7.2, ORO[3], .5, .5, .05, .3)
    # mitad de sombra: el aviso de lo que sigue (casillas contrarias) y estrellas que suben
    ex.append(dict(g="caja", t=[64, .05, 96], en=[-32, .09, -20], c="#5A2FC0", neon=.5, a=.06, suma=True))
    for i in range(8):
        for j in range(12):
            x, z = -4 - 8 * i, 24 - 8 * j
            if abs(x - en[0]) < 12 and z > -2:
                continue
            if (i + j) % 2 == 1:
                ex += casilla(x, z, 7.2, VIOLETAS[2], .9, None, .12, .4)
                ex += anillo(x, .13, z, 3.2, .3, VIOLETAS[1], .9, .14, None, 45)
            for _ in range(2):
                w = r.uniform(.18, .4)
                ex.append(dict(g="caja", t=[w, w, w], en=[x + r.uniform(-3.5, 3.5), r.uniform(.4, 5), z + r.uniform(-3.5, 3.5)], c=r.choice(VIOLETAS[:2]), neon=1.1))
    # el rayo de la media luna de luz
    o = mundo("LunaD", [7.5, YD, 3.6], pose, en)
    fin = [20, .3, -14]
    d = [fin[k] - o[k] for k in range(3)]
    largo = math.sqrt(sum(q * q for q in d))
    ex += rayo(o, d, largo, (ORO[3], ORO[2], ORO[0]), (1.0, 3.4), 5) + golpe(fin[0], fin[2], 4, .9, ORO)
    cara = mundo("NocheCabeza", [0, 20.75, -5], pose, en)
    cosas = piso(6, ("JefeDiosLosaA", "JefeDiosLosaB", "JefeDiosLosaC")) + [dict(modelo="Jugador", en=[-5, 0, -24], giro=205)]
    return retrato(T, T + "_ataque", (-15, 8, -64), (3, 14.5, 0), pose=pose, cosas=cosas, extra=ex, fov=46, ancho=1500, alto=1400, fondo="#05060B", niebla=["#05060B", 95, 190],
                   brillo=.3, brilloU=.8, brilloR=.25, ambiente=.34, luz=dict(base=.75, fuerza=2.0, desde=[20, 26, -20], contra="#8A4DFF", contraF=1.1, contraDesde=[-20, 8, -10]),
                   focos=[dict(c="#FFE9A0", f=50, en=[24, 6, -16], r=44), dict(c="#B26BFF", f=50, en=[-22, 5, -18], r=40), dict(c="#FFF2B8", f=24, en=[cara[0], cara[1], cara[2] - 2.5], r=12)]), en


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
