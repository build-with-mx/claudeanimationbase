"""Fotos de Alba, la Espada Viviente. Uso: fotos_alba.py [vistas|frente|fase2|ataque|prueba|prueba2|todo]"""
import json, math, random, sys
import numpy as np
from PIL import Image
from fotos import *
from taller import matriz
from alba import orbita

T = "JefeAlba"
F2 = ["Yelmo", "Hombrera", "Guante", "Capa", "Filo", "Brillo"]   # lo que sólo existe en la fase 2


def euler(R):
    """Grados (x, y, z) de una matriz de giro, en el orden de Roblox (YXZ)."""
    return [math.degrees(v) for v in (math.asin(max(-1, min(1, -R[1][2]))), math.atan2(R[0][2], R[2][2]), math.atan2(R[1][0], R[1][1]))]


def lleva(k, a, giro):
    """Pose que deja la espada vencida k (0–5) con la guarda en `a` (cubitos) y el giro pedido (grados, absoluto)."""
    p, g = orbita(k)
    return dict(pos=[(a[i] - p[i]) / 8 for i in range(3)], rot=euler(matriz(giro) @ matriz(g).T))


def reposo(t=0.0):
    """Fase 1 en reposo: párpado a medias (mira con desdén)."""
    return {"Parpado1": dict(pos=[0, -.75, 0])}


# alas de espadas de la fase 2: (ángulo desde la vertical, distancia de la guarda al centro, fondo) de arriba a abajo; centro en (0, 186), detrás de la capa
ALAS2 = ((40, 62, 2), (62, 64, 0), (84, 60, 4))
ORDEN2 = ((0, 4, 5), (3, 1, 2))      # qué espadas van a la derecha y cuáles a la izquierda


def fase2(pliega=-8, extra=None):
    """Fase 2: sin roca ni cadenas, las alas de oro recogidas hacia abajo y las seis espadas abiertas detrás como alas."""
    pose = {"Roca": dict(oculta=True), "Parpado1": dict(pos=[0, .25, 0]), "ParpadoBajo": dict(pos=[0, -.12, 0]),
            "AlaD": dict(rot=[0, 0, -pliega]), "AlaI": dict(rot=[0, 0, pliega]), "Rayos": dict(rot=[0, 0, 22])}
    for s, ks in zip((1, -1), ORDEN2):
        for (ang, d, z), k in zip(ALAS2, ks):
            a = math.radians(ang)
            pose[f"Vencida{k + 1}"] = lleva(k, (s * d * math.sin(a), 186 + d * math.cos(a), 23 + z), (0, 0, s * (180 - ang)))
    pose.update(extra or {})
    return pose


SIN2 = ["Roca", "Cadena"]


def una(n, giro=0, pose=None, sin=F2, alto=27, mira=(0, 13.2, 0), lado=900, sube=10, fondo=None):
    a = math.radians(giro)
    return dict(n=n, ancho=lado, alto=lado, orto=alto, camara=[mira[0] - 90 * math.sin(a), mira[1] + 90 * math.tan(math.radians(sube)), mira[2] - 90 * math.cos(a)], mira=list(mira),
                cosas=[dict(modelo=T, pose=pose or reposo(), sin=list(sin))], brillo=.4, luz=dict(desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=alto * .8),
                **({"fondo": fondo} if fondo else {}))


def hoja4(nombre, fs, lado=900, col=2):
    """Junta varias fotos cuadradas en una sola hoja."""
    tomar(fs, "plan_alba", 4)
    h = Image.new("RGB", (lado * col, lado * ((len(fs) + col - 1) // col)))
    for i, f in enumerate(fs):
        q = SAL / f"{f['n']}.png"
        h.paste(Image.open(q).convert("RGB"), ((i % col) * lado, (i // col) * lado))
        q.unlink()
    h.save(SAL / f"{nombre}.png")


def luces(a, radio, mira=(0, 0, 0)):
    """Sol y contraluz que giran con la cámara (para que la vista de atrás no salga quemada)."""
    c, q = math.cos(a), math.sin(a)
    return dict(desde=[-14 * c - 20 * q, 26, -20 * c + 14 * q], contraDesde=[18 * c + 24 * q, 14, 24 * c - 18 * q], radio=radio)


def mis_vistas():
    """Hoja 2×2 de la fase 1: frente, tres cuartos, costado y espalda (sin perspectiva)."""
    fs = []
    for i, g in enumerate((0, 35, 90, 180)):
        f = una(f"v{i}", g, reposo(), F2, 31, (0, 13.5, 0), 700, 16)
        f["luz"] = luces(math.radians(g), 26)
        fs.append(f)
    hoja4(T + "_vistas", fs, 700, 2)


def frente():
    """Retrato de tres cuartos de la fase 1, desde abajo: impone."""
    return retrato(T, T + "_frente", [-20, 8.5, -56], [0.4, 13.4, 0], reposo(), F2, fov=28, luz=dict(radio=30))


def retrato2():
    """Retrato de la fase 2: el caballero fantasma con las alas de espadas."""
    pose = fase2(extra={"Yelmo": dict(rot=[4, -6, 0]), "Capa2": dict(rot=[-5, 0, 0]), "Capa3": dict(rot=[-7, 0, 0])})
    return retrato(T, T + "_fase2", [-22, 12, -73], [0, 17.8, 0], pose, SIN2, fov=28, fondo="#141722", brillo=.5,
                   luz=dict(radio=40, base=.75, fuerza=2.5, contra="#ff8fa3", contraF=.8, contraDesde=[20, 10, 26]),
                   focos=[dict(c="#FFC27A", f=40, en=[0, 5, -16], r=34), dict(c="#FF8FA3", f=60, en=[0, 30, 16], r=40)])


ROSA = ("#FFF3E0", "#FFC27A", "#FF8FA3", "#E8527A")       # del centro hacia afuera


def marca(x, z, lado=5.5, sem=0):
    """Aviso en el piso: cuadro de luz rosa con otro girado dentro (ahí va a caer una espada)."""
    e = anillo(x, .1, z, lado, .38, "#FF8FA3", 1.15, .12) + anillo(x, .1, z, lado * .5, .3, "#FFC27A", 1.15, .12, giro=45)
    e.append(dict(g="caja", t=[lado, .04, lado], en=[x, .07, z], c="#FF8FA3", neon=.5, a=.22, suma=True))
    return e


def ataque():
    """«Juicio del alba» (fase 2): el caballero clava a Alba en el piso y las seis espadas llueven sobre cuadros marcados."""
    r = random.Random(7)
    art, giro, baja = np.array([0, 12.5, 0]), (-7, 0, 5), np.array([0, -3.3, 0])
    punta = art + baja + matriz(giro) @ (np.array([0, 1.0, 0]) - art)
    px, pz = float(punta[0]), float(punta[2])
    pose = fase2(-24, {"Espada": dict(pos=list(baja), rot=list(giro)), "Yelmo": dict(pos=[0, .9, .3], rot=[13, 0, -3]),
                       "HombreraD": dict(pos=[.5, 1.3, 0], rot=[0, 0, 14]), "HombreraI": dict(pos=[-.5, 1.0, 0], rot=[0, 0, -12]),
                       "Capa1": dict(rot=[-30, 0, 0]), "Capa2": dict(rot=[-24, 0, 4]), "Capa3": dict(rot=[-20, 0, -5]), "Rayos": dict(rot=[0, 0, 45]),
                       "Pupila": dict(pos=[0, -.12, 0])})
    ex, focos = [], []
    # las tres que ya cayeron (clavadas) y las tres que vienen en el aire, cada una sobre su marca
    def lugar(s, d):          # s = hacia la izquierda de la foto, d = hacia la cámara (studs desde el jefe)
        return round(.945 * s - .326 * d, 1), round(-.326 * s - .945 * d, 1)
    caidas = ((0, *lugar(17, 9), 64, (6, -25, -7)), (3, *lugar(-15, 15), 66, (-5, 30, 8)), (4, *lugar(-27, -3), 60, (4, -60, 5)))
    vienen = ((1, *lugar(25, -6), 17, (9, 40, -6)), (2, *lugar(-23, 6), 21, (-6, -10, 4)), (5, *lugar(-33, -8), 13, (5, 25, 7)))
    for i, (k, x, z, largo, g) in enumerate(caidas):
        pose[f"Vencida{k + 1}"] = lleva(k, (x * 8, largo - 9, z * 8), g)
        ex += golpe(x, z, 20 + i, .42, ROSA)
        focos.append(dict(c="#FF9FA8", f=34, en=[x, 2, z - 2], r=16))
    for i, (k, x, z, y, g) in enumerate(vienen):
        pose[f"Vencida{k + 1}"] = lleva(k, (x * 8, y * 8, z * 8), g)
        ex += marca(x, z)
        for w, a in ((.28, .42), (.8, .1)):
            ex.append(dict(g="caja", t=[w, 15, w], en=[x, y + 9, z], c="#FFC27A", neon=.9, a=a, suma=True))
        for j in range(7):
            w = r.uniform(.2, .45)
            ex.append(dict(g="caja", t=[w, w * r.uniform(1, 3), w], en=[x + r.uniform(-1.2, 1.2), y + r.uniform(2, 13), z + r.uniform(-1.2, 1.2)], c=r.choice(ROSA[:3]), neon=1.1))
    # la clavada: cuadros de luz que se abren, columna, grietas de luz por las juntas del piso y losas rotas volando
    ex += golpe(px, pz, 3, 1.55, ROSA)
    for lado, g, c, a in ((36, .5, "#FF8FA3", .5), (46, .4, "#E8527A", .32)):
        ex += anillo(px, .11, pz, lado, g, c, 1.0, .12, a)
    for q in range(8):
        a = math.radians(45 * q + 12)
        x, z, d = px, pz, 0
        for paso in range(5):                         # grieta en escalera: tramos rectos que cambian de rumbo
            l = r.uniform(2.2, 4.2)
            if paso % 2 == 0:
                ex.append(dict(g="caja", t=[l, .16, .34], en=[x + math.copysign(l / 2, math.cos(a)), .1, z], c=ROSA[min(3, paso // 2 + 1)], neon=1.1))
                x += math.copysign(l, math.cos(a))
            else:
                ex.append(dict(g="caja", t=[.34, .16, l], en=[x, .1, z + math.copysign(l / 2, math.sin(a))], c=ROSA[min(3, paso // 2 + 1)], neon=1.1))
                z += math.copysign(l, math.sin(a))
    for k in range(46):                                # cuadros de luz que suben alrededor de la herida
        q, d, w = r.uniform(0, 2 * math.pi), r.uniform(5, 15), r.uniform(.35, .95)
        ex.append(dict(g="caja", t=[w, w, w], en=[px + math.cos(q) * d, r.uniform(.6, 11) * (1.25 - d / 20), pz + math.sin(q) * d], c=r.choice(ROSA), neon=1.1))
    for w, h, a in ((.9, 44, .3), (2.6, 44, .08)):     # columna de luz
        ex.append(dict(g="caja", t=[w, h, w], en=[px, h / 2, pz], c="#FFC27A", neon=.9, a=a, suma=True))
    for k in range(44):
        q, d, w = r.uniform(0, 2 * math.pi), r.uniform(4, 15), r.uniform(.6, 1.9)
        ex.append(dict(g="caja", t=[w, w * r.uniform(.5, 1), w], en=[px + math.cos(q) * d, r.uniform(.8, 9) * (1.25 - d / 19), pz + math.sin(q) * d], rot=[r.uniform(0, 90), r.uniform(0, 90), r.uniform(0, 90)],
                       c=r.choice(["#9A8262", "#7E6A50", "#B39A74", "#6A5A46"])))
    focos += [dict(c="#FFB07A", f=120, en=[px, 3, pz - 5], r=34), dict(c="#FF8FA3", f=90, en=[px + 6, 2.5, pz + 6], r=30), dict(c="#FF8FA3", f=60, en=[0, 30, 14], r=40)]
    return dict(n=T + "_ataque", ancho=1400, alto=1300, fov=40, camara=[-25.5, 7, -74], mira=[0.5, 14.2, 0], fondo="#07080C", niebla=["#07080C", 70, 140], brillo=.36, brilloU=.78, brilloR=.25, ambiente=.22,
                luz=dict(base=.42, fuerza=1.5, contra="#ff8fa3", contraF=1.5, radio=46), cosas=[dict(modelo=T, pose=pose, sin=SIN2)] + piso(4), extra=ex, focos=focos)


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "vistas"
    if que in ("vistas", "todo"):
        mis_vistas()
    fs = []
    if que in ("frente", "todo"):
        fs.append(frente())
    if que in ("fase2", "todo"):
        fs.append(retrato2())
    if que in ("ataque", "todo"):
        fs.append(ataque())
    if fs:
        tomar(fs, "plan_alba", min(3, len(fs)))
    if que == "prueba":
        hoja4(T + "_p1", [una("a0", 0, alto=31, mira=(0, 13.5, 0), lado=700), una("a1", 35, alto=31, mira=(0, 13.5, 0), lado=700), una("a4", 180, alto=31, mira=(0, 13.5, 0), lado=700),
                          una("a2", 0, fase2(), SIN2, 44, (0, 18, 0), lado=700), una("a3", 35, fase2(), SIN2, 44, (0, 18, 0), lado=700), una("a5", 180, fase2(), SIN2, 44, (0, 18, 0), lado=700)], 700, 3)
    if que == "prueba2":
        hoja4(T + "_p2", [una("a0", 180, fase2(), SIN2, 44, (0, 18, 0), lado=700), una("a1", 90, fase2(), SIN2, 44, (0, 18, 0), lado=700),
                          una("a2", 0, fase2(), SIN2, 15, (0, 26, 0), sube=0, lado=700), una("a3", 30, reposo(), F2, 15, (0, 9, 0), sube=14, lado=700)], 700, 2)
