"""Fotos del Autómata en Ruinas. Uso: fotos_automata.py [hoja|hoja2|cara|vistas|frente|fase2|ataque|todo]"""
import json, math, random, sys
from pathlib import Path
from PIL import Image
from fotos import *

T = "JefeAutomata"
SIN1 = ["Eslabon", "Chatarra", "Garra", "Arco", "OjoRojo", "Sobrecarga", "Llamarada"]   # lo que sólo existe en la fase 2 (o lo clona el juego)
SIN2 = ["Eslabon", "PlacaSuelta"]
REPOSO = {"Ojo": dict(pos=[-.5, 0, 0]), "Mandibula": dict(rot=[4, 0, 0]), "Cabeza": dict(rot=[0, 6, 0])}
HOMBRO2, CODO2, MUNECA2 = (-14.5, 18.5, 0), 6.5, 6.5      # hombro del brazo de chatarra (studs) y largo de sus dos huesos


def _m(rot):
    """Matriz de un giro (x, y, z) en grados, en el orden YXZ que usan el visor y Roblox."""
    x, y, z = [math.radians(a) for a in rot]
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return [[cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx], [cx * sz, cx * cz, -sx], [-sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx]]


def _por(A, B):
    return [[sum(A[i][k] * B[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def _t(A):
    return [[A[j][i] for j in range(3)] for i in range(3)]


def _euler(R):
    return [math.degrees(math.asin(max(-1, min(1, -R[1][2])))), math.degrees(math.atan2(R[0][2], R[2][2])), math.degrees(math.atan2(R[1][0], R[1][1]))]


def _hacia(d, giro=0):
    """Matriz que lleva un hueso que cuelga (0, −1, 0) a la dirección d, con un giro extra sobre su propio eje."""
    n = math.sqrt(sum(x * x for x in d))
    d = [x / n for x in d]
    a = [-d[2], 0, d[0]]                      # (0,−1,0) × d
    s, c = math.sqrt(sum(x * x for x in a)), -d[1]
    if s < 1e-6:
        R = [[1, 0, 0], [0, 1, 0], [0, 0, 1]] if c > 0 else [[1, 0, 0], [0, -1, 0], [0, 0, -1]]
    else:
        a = [x / s for x in a]
        K = [[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]
        K2 = _por(K, K)
        R = [[(i == j) + s * K[i][j] + (1 - c) * K2[i][j] for j in range(3)] for i in range(3)]
    return _por(R, _m([0, giro, 0]))


def brazo2(d1, d2, giro1=0, giro2=0, padre=(0, 0, 0)):
    """Giros locales del brazo de chatarra para que el brazo apunte a d1 y el antebrazo (con la garra) a d2. `padre`: giro del torso."""
    P = _m(padre)
    R1, R2 = _hacia(d1, giro1), _hacia(d2, giro2)
    return _euler(_por(_t(P), R1)), _euler(_por(_t(R1), R2))


def fase2(d1=(-.85, -.2, -.3), d2=(-.12, .95, -.3), abre=26, t=0.0, torso=(-4, 0, 0), mas=None):
    """Sobrecarga: horno abierto, ojo rojo, quijada caída y el brazo de chatarra armado y en alto."""
    b, c = brazo2(d1, d2, 0, 25, torso)
    p = {"Torso": dict(rot=list(torso)), "PuertaD": dict(rot=[0, -118, 0]), "PuertaI": dict(rot=[0, 118, 0]), "Mandibula": dict(rot=[9, 0, 0]), "Fogon": dict(pos=[0, 0, -.25]),
         "EngranePecho": dict(rot=[0, 0, 15 + t]), "EngraneCintura": dict(rot=[0, 11 + t, 0]), "EngraneEspalda": dict(rot=[0, 0, 50 + t]), "EngraneHombroD": dict(rot=[41 + t, 0, 0]),
         "EngraneMunon": dict(rot=[66 + t, 0, 0]), "ChatarraEngrane": dict(rot=[0, 0, 31 + t]), "Cabeza": dict(rot=[-5, 8, 0]), "Ojo": dict(pos=[-.6, 0, 0]),
         "ChatarraHombro": dict(pos=[-.6, .8, -.3], rot=[0, 12, -8]), "ChatarraBrazo": dict(rot=b), "ChatarraAntebrazo": dict(rot=c),
         "BrazoD": dict(rot=[16, 0, 5]), "AntebrazoD": dict(rot=[14, 0, 0]),
         "ChatarraCubo1": dict(rot=[20, 40, 0]), "ChatarraCubo3": dict(rot=[0, 30, 30]), "ChatarraPlaca1": dict(rot=[0, 25, 0])}
    for k in (1, 2, 3):
        q = math.radians(120 * (k - 1))
        p[f"GarraDedo{k}"] = dict(rot=[abre * math.cos(q), 0, -abre * math.sin(q)])
    p.update(mas or {})
    return p


FICHA = None


def mundo(pose, pieza, punto):
    """A dónde va a dar (en studs) un punto de una pieza con la pose puesta: la misma cuenta que hace el visor."""
    global FICHA
    FICHA = FICHA or {z["nombre"]: z for z in json.loads((SAL / f"{T}.json").read_text())["piezas"] if z["junta"]}
    p = list(punto)
    while pieza:
        z, o = FICHA[pieza], pose.get(pieza)
        if o:
            a, R = z["articulacion"], _m(o.get("rot", [0, 0, 0]))
            q = [p[i] - a[i] for i in range(3)]
            p = [sum(R[i][k] * q[k] for k in range(3)) + a[i] + o.get("pos", [0, 0, 0])[i] for i in range(3)]
        pieza = z["padre"]
    return p


def chispas(centro, radio, n, sem, colores=("#FFF3B8", "#FFD45A", "#FFB629"), tam=(.12, .34)):
    """Chispas cuadradas sueltas (sólo para la foto)."""
    r = random.Random(sem)
    return [dict(g="caja", t=[w := r.uniform(*tam), w, w], en=[centro[i] + r.uniform(-1, 1) * radio[i] for i in range(3)], rot=[0, r.uniform(0, 90), 0], c=r.choice(colores), neon=1.2) for _ in range(n)]


def vapor(o, d, largo, sem, n=16, ancho=(.5, 2.2)):
    """Chorro de vapor en cubos blancos que se abren (sólo para la foto)."""
    r = random.Random(sem)
    e = []
    for k in range(n):
        f = (k + .5) / n
        w = ancho[0] + (ancho[1] - ancho[0]) * f
        e.append(dict(g="caja", t=[w, w, w], en=[o[i] + d[i] * largo * f + r.uniform(-.3, .3) * w for i in range(3)], c="#E9E4D4", neon=.5, a=.3 * (1 - f * .7), suma=True))
    return e


def retrato2():
    pose = fase2()
    garra, codo, horno = mundo(pose, "GarraPalma", [-13.5, 3, 0]), mundo(pose, "ChatarraAntebrazo", [-13.5, 12, 0]), mundo(pose, "Torso", [0, 12, -8.5])
    ex = chispas(garra, (3.2, 3.2, 2.5), 34, 1) + chispas(codo, (3, 2.6, 2.4), 26, 2) + chispas(mundo(pose, "MunonI", [-10.5, 17, 0]), (2.2, 2, 2), 18, 3) + chispas([horno[0], horno[1] + 3, horno[2] - 1], (3, 3.5, 1.2), 22, 4, ("#FFF3B8", "#FFB629", "#FF6A1E"))
    return retrato(T, f"{T}_fase2", [-20, 8.5, -74], [-3.3, 13.7, 0], pose, SIN2, ex, fov=34, fondo="#120E16", brillo=.5, brilloU=.7,
                   focos=[dict(c="#FFB629", f=70, en=[garra[0] + 1, garra[1] - 1, garra[2] - 4], r=22), dict(c="#FF7A1E", f=80, en=[horno[0], horno[1], horno[2] - 5], r=24), dict(c="#FF3A1E", f=40, en=[0, 20, -13], r=14)])


def ataque():
    """Puño de pistón: el martillo sale disparado con su cadena y revienta el piso; el brazo de chatarra carga atrás."""
    torso = (-9, 16, 0)
    pose = fase2((-.7, -.1, .35), (-.45, .88, .1), 34, 20, torso, {"BrazoD": dict(rot=[66, -6, 0]), "AntebrazoD": dict(rot=[10, 0, 0]), "PistonD": dict(pos=[0, -3.2, 0]), "PunoD": dict(oculta=True),
                                                                 "Cabeza": dict(rot=[-8, -12, 0]), "Ojo": dict(pos=[.9, 0, 0]), "Mandibula": dict(rot=[9, 0, 0]), "PiernaD": dict(rot=[-6, 0, 0])})
    punta = mundo(pose, "PistonD", [11.75, 4.4, 0])
    fx, fz = 13.5, -33.0
    puno = dict(modelo=T, solo="PunoD", en=[fx, 4.5, fz], rot=[48, 8, 0], pose={}, sin=[])
    arriba = [fx - .3, 6.6, fz + 2.5]
    d = [arriba[i] - punta[i] for i in range(3)]
    largo = math.sqrt(sum(x * x for x in d))
    yaw, pit = math.degrees(math.atan2(-d[0], -d[2])), math.degrees(math.asin(d[1] / largo))
    n = int(largo / 2.25)
    cadena = [dict(modelo=T, solo="Eslabon", en=[punta[i] + d[i] * (k + .5) / n for i in range(3)], rot=[pit, yaw, 90 * (k % 2)], escala=1.45, pose={}, sin=[]) for k in range(n)]
    r = random.Random(5)
    cascajo = []
    for k in range(15):
        q, dd = r.uniform(.2, 2.6) + (math.pi if k % 2 else 0) * .0 + math.pi * .75, r.uniform(6, 13)
        cascajo.append(dict(modelo=T, solo="ChatarraCubo1", en=[fx + math.cos(q) * dd, r.uniform(.6, 6.5), fz + math.sin(q) * dd], rot=[r.uniform(0, 90), r.uniform(0, 90), r.uniform(0, 90)], escala=r.uniform(.35, .8), pose={}, sin=[]))
    garra, codo = mundo(pose, "GarraPalma", [-13.5, 3, 0]), mundo(pose, "AntebrazoD", [11.75, 12, 0])
    ex = golpe(fx, fz, 3, 1.35, ("#FFF6C8", "#FFE08A", "#FFB629", "#F07A12"))
    ex += anillo(fx, .1, fz, 30, .5, "#FFB629", 1.0, .12, .5) + anillo(fx, .1, fz, 36, .35, "#F07A12", .9, .1, .35)
    ex += chispas(garra, (3, 3, 2.5), 30, 1) + chispas(punta, (1.6, 1.6, 1.6), 16, 6) + vapor(codo, [.85, .5, .2], 9, 2) + vapor(codo, [-.6, .7, .3], 7, 3, 12) + vapor(mundo(pose, "Cabeza", [0, 17.6, -7.6]), [.1, -.35, -.93], 8, 4, 12, (.4, 1.8))
    cosas = piso(5) + [puno] + cadena + cascajo + [dict(modelo="Jugador", en=[23.5, 0, -19], giro=215, sin=["Espada"])]
    return retrato(T, f"{T}_ataque", [49, 8, -60], [9.2, 8.6, -20], pose, SIN2, ex, cosas, fov=40, ancho=1500, alto=1400, fondo="#07080C", niebla=["#07080C", 70, 150], brillo=.36, brilloU=.78, brilloR=.25, ambiente=.32,
                   luz=dict(base=.75, fuerza=2.4, contra="#ff8a3a", contraF=1.3),
                   focos=[dict(c="#FFB53A", f=90, en=[fx, 3, fz - 5], r=30), dict(c="#FFB629", f=50, en=[garra[0], garra[1], garra[2] - 3], r=20), dict(c="#FF7A1E", f=60, en=[1, 12, -14], r=22)])


def hoja(nombre, pose=None, sin=SIN1, giros=(0, -35, -90, 180), lado=700, sube=14, alto=None, partes=2, mira=None):
    """Hoja 2×2 sin perspectiva (como `vistas`, pero con sólo dos navegadores a la vez para no acaparar la máquina)."""
    ficha = json.loads((SAL / f"{T}.json").read_text())
    zs = [z for z in ficha["piezas"] if not any(z["nombre"].startswith(s) for s in sin) and not (pose or {}).get(z["nombre"], {}).get("oculta")]
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in zs) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in zs) for i in range(3)]
    m = mira or [(a + b) / 2 for a, b in zip(lo, hi)]
    orto = alto or 1.1 * max(hi[1] - lo[1], hi[0] - lo[0], hi[2] - lo[2])
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{nombre}_{i}", ancho=lado, alto=lado, orto=orto, camara=[m[0] - 90 * math.sin(a), m[1] + 90 * math.tan(math.radians(sube)), m[2] - 90 * math.cos(a)], mira=m,
                       cosas=[dict(modelo=T, pose=pose or {}, sin=list(sin))], brillo=.4,
                       luz=dict(desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=orto * .8)))
    tomar(fs, nombre + "_plan", partes)
    n = len(giros)
    h = Image.new("RGB", (lado * min(2, n), lado * ((n + 1) // 2)))
    for i in range(n):
        h.paste(Image.open(SAL / f"{nombre}_{i}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{nombre}_{i}.png").unlink()
    h.save(SAL / f"{nombre}.png")
    (SAL / f"{nombre}_plan.json").unlink()


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "hoja"
    if que == "hoja":
        hoja(f"{T}_hoja", REPOSO)
    if que == "hoja2":
        hoja(f"{T}_hoja2", fase2(), SIN2, giros=(0, -35, 90, 180), alto=46, mira=[-3, 14, 0])
    if que == "cara":
        hoja(f"{T}_cara", REPOSO, giros=(0, -40), lado=800, alto=15, mira=[0, 15.5, -4], sube=6)
    if que in ("vistas", "todo"):
        hoja(f"{T}_vistas", REPOSO, giros=(0, -35, 90, 180))
    fs = []
    if que in ("frente", "todo"):
        fs.append(retrato(T, f"{T}_frente", [25, 9.5, -60], [2.2, 11.6, 0], REPOSO, SIN1, fov=27, brillo=.36, brilloU=.72))
    if que in ("fase2", "todo"):
        fs.append(retrato2())
    if que in ("ataque", "todo"):
        fs.append(ataque())
    if fs:
        tomar(fs, f"{T}_plan", 2)
        (SAL / f"{T}_plan.json").unlink()
