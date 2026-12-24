"""Fotos del Señor de la Guerra. Uso: fotos_guerra.py [vistas|vistas2|frente|fase2|ataque|todo]"""
import json, math, random, sys
import numpy as np
from PIL import Image
from fotos import *

T = "JefeGuerra"
SOLO2 = ["Fantasma", "Fuego", "Pico", "Brasa"]          # lo que sólo existe en la segunda fase o es efecto
FICHA = json.loads((SAL / f"{T}.json").read_text())
DATOS = json.loads((SAL / f"{T}_datos.json").read_text())
ART = {z["nombre"]: (z["padre"], np.array(z["articulacion"])) for z in FICHA["piezas"] if z["junta"]}


def hoja4(nombre, pose=None, sin=(), giros=(0, -35, 90, 180), lado=700, sube=16, partes=2, zoom=1.0, centro=None, **mas):
    """Como fotos.vistas, pero con menos procesos a la vez (la computadora se comparte) y encuadre a elegir."""
    zs = [z for z in FICHA["piezas"] if not any(z["nombre"].startswith(s) for s in sin) and not (pose or {}).get(z["nombre"], {}).get("oculta")]
    lo = [min(z["centro"][i] - z["tam"][i] / 2 for z in zs) for i in range(3)]
    hi = [max(z["centro"][i] + z["tam"][i] / 2 for z in zs) for i in range(3)]
    m = centro or [(a + b) / 2 for a, b in zip(lo, hi)]
    orto = 1.1 * max(hi[1] - lo[1], hi[0] - lo[0], hi[2] - lo[2]) / zoom
    fs = []
    for i, g in enumerate(giros):
        a = math.radians(g)
        fs.append(dict(n=f"{nombre}_{i}", ancho=lado, alto=lado, orto=orto, camara=[m[0] - 90 * math.sin(a), m[1] + 90 * math.tan(math.radians(sube)), m[2] - 90 * math.cos(a)], mira=m,
                       cosas=[dict(modelo=T, pose=pose or {}, sin=list(sin))], brillo=.4, luz=dict(desde=[-14 * math.cos(a) - 20 * math.sin(a), 26, -20 * math.cos(a) + 14 * math.sin(a)], radio=orto * .8), **mas))
    tomar(fs, nombre, partes)
    h = Image.new("RGB", (lado * 2, lado * 2))
    for i in range(4):
        h.paste(Image.open(SAL / f"{nombre}_{i}.png").convert("RGB"), ((i % 2) * lado, (i // 2) * lado))
        (SAL / f"{nombre}_{i}.png").unlink()
    h.save(SAL / f"{nombre}.png")


def matriz(giro):
    x, y, z = np.radians(giro)
    X = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    Y = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    Z = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return Y @ X @ Z


def euler(R):
    return [float(np.degrees(np.arcsin(np.clip(-R[1, 2], -1, 1)))), float(np.degrees(np.arctan2(R[0, 2], R[2, 2]))), float(np.degrees(np.arctan2(R[1, 0], R[1, 1])))]


def sobre(eje, grados):
    """Giro (x, y, z) que equivale a dar `grados` alrededor de un eje cualquiera."""
    k = np.array(eje, float)
    k /= np.linalg.norm(k)
    a = math.radians(grados)
    Kx = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return euler(np.eye(3) + math.sin(a) * Kx + (1 - math.cos(a)) * Kx @ Kx)


def mundo(pose, pieza):
    """Matriz 4×4 de una pieza con la pose (la misma cuenta que hace el visor)."""
    padre, a = ART[pieza]
    W = mundo(pose, padre) if padre else np.eye(4)
    o = pose.get(pieza)
    if o:
        A, B, Mm = np.eye(4), np.eye(4), np.eye(4)
        A[:3, 3], B[:3, 3] = a, -a
        Mm[:3, :3], Mm[:3, 3] = matriz(o.get("rot", [0, 0, 0])), o.get("pos", [0, 0, 0])
        W = W @ A @ Mm @ B
    return W


def donde(pose, pieza, punto):
    """A dónde va a dar, con la pose, un punto (studs, postura de descanso) que pertenece a esa pieza."""
    return (mundo(pose, pieza) @ np.array([*punto, 1.0]))[:3]


EJE, PLANO, ANCHO = (np.array(DATOS[k]) for k in ("filo_eje", "filo_plano", "filo_ancho"))


def latigo(pose, hueco=1.3, curva=(-10, -14, -16, -16, -14), tuerce=0):
    """Parte la hoja en sus cinco tramos: cada uno se aleja `hueco` studs del anterior y dobla `curva` grados sobre el plano de la hoja."""
    for k in range(5):
        R = matriz(sobre(PLANO, curva[k])) @ matriz(sobre(EJE, tuerce))
        pose[f"Filo{k + 1}"] = dict(pos=list(EJE * hueco), rot=euler(R))
    return pose


def fase2(extra=None):
    """Postura de la segunda fase: placas abiertas y flotando, sin escudo, espada látigo y brazos espectrales."""
    p = {"Escudo": dict(oculta=True)}
    for q, s in (("D", 1), ("I", -1)):
        p["Peto" + q] = dict(pos=[s * 1.5, 0.3, -1.3], rot=[0, -s * 32, 0])
        p["Yelmo" + q] = dict(pos=[s * 1.6, 0.9, -0.2], rot=[0, -s * 10, -s * 13])
        p["Hombrera" + q] = dict(pos=[s * 2.0, 0.7, 0.2], rot=[0, 0, -s * 14])
    p["BrazoI"] = dict(rot=[-18, 0, -10])
    p["AntebrazoI"] = dict(rot=[-30, 0, 0])
    latigo(p)
    p.update(extra or {})
    return p


def empuna(pose, puno, eje, plano, vueltas=2500, semilla=1, piezas=("BrazoD", "AntebrazoD", "ManoD")):
    """Busca a tientas los giros del brazo derecho para que el puño quede en `puno` (studs), la hoja apunte a `eje` y su plano mire a `plano`."""
    r = np.random.default_rng(semilla)
    eje, plano = np.array(eje, float) / np.linalg.norm(eje), np.array(plano, float) / np.linalg.norm(plano)
    ante = np.array(DATOS["antebrazo"])

    def falta(v):
        for k, n in enumerate(piezas):
            pose[n] = dict(rot=list(v[3 * k:3 * k + 3]))
        W = mundo(pose, "Espada")
        g = (W @ np.array([*DATOS["puno"], 1.0]))[:3]
        muneca = 1 - (mundo(pose, "AntebrazoD")[:3, :3] @ ante) @ (mundo(pose, "ManoD")[:3, :3] @ -PLANO)
        return np.sum((g - puno) ** 2) + 30 * (1 - (W[:3, :3] @ EJE) @ eje) + 12 * (1 - (W[:3, :3] @ PLANO) @ plano) + 1.5 * max(0, muneca - 0.25) + 0.0002 * np.sum(v ** 2)

    v = np.zeros(3 * len(piezas))
    mejor = falta(v)
    for i in range(vueltas):
        w = v + r.normal(0, 25 * (1 - i / vueltas) + 1.5, len(v)) * (r.random(len(v)) < 0.4)
        e = falta(w)
        if e < mejor:
            v, mejor = w, e
    falta(v)
    return mejor


BRASA = ("#FFF0C0", "#FFC24A", "#FF7A1E", "#FF4A14")


def chispas(x, y, z, n, radio, alto, sem, colores=BRASA, tam=(.25, .6)):
    r, e = random.Random(sem), []
    for _ in range(n):
        q, d, w = r.uniform(0, 2 * math.pi), r.uniform(.2, 1) * radio, r.uniform(*tam)
        e.append(dict(g="caja", t=[w, w * r.uniform(1, 2.2), w], en=[x + math.cos(q) * d, y + r.uniform(0, alto), z + math.sin(q) * d], rot=[0, 45 * r.random(), 0], c=r.choice(colores), neon=1.1))
    return e


def retratos():
    """Fase 1, tres cuartos desde abajo: que imponga."""
    return retrato(T, f"{T}_frente", [-23, 8.5, -74], [1.2, 16.9, 0], sin=SOLO2, fov=30, brillo=.42,
                   luz=dict(desde=[-16, 26, -22], radio=34), focos=[dict(c="#FF7A2E", f=55, en=[0, 15, -9], r=16)])


def foto2():
    """Fase 2: placas abiertas, cuerpo de brasa, espada látigo y las dos espadas espectrales cruzadas."""
    p = fase2()
    p["Torso"] = dict(rot=[2, -5, 0])
    p["Cabeza"] = dict(rot=[-6, 10, 0])
    p["BrazoI"] = dict(rot=[-8, 0, -22])
    p["AntebrazoI"] = dict(rot=[-52, 0, 0])
    for q, s in (("D", 1), ("I", -1)):
        p["Yelmo" + q] = dict(pos=[s * 2.5, 1.0, 0.3], rot=[0, -s * 14, -s * 9])
    e = empuna(p, np.array([16.5, 15.0, -7.5]), (0.22, 0.97, -0.08), (0.0, 0.08, 1))
    latigo(p, 1.5, (-4, -11, -14, -16, -16))
    q = donde(p, "Filo3", DATOS["punta"])
    ex = chispas(0, 13, -4, 40, 12, 16, 3, BRASA[1:]) + chispas(19, 20, -7, 34, 7, 16, 5, BRASA[1:])
    return retrato(T, f"{T}_fase2", [-24, 11, -92], [7.0, 19.9, 0], pose=p, sin=["Pico"], extra=ex, fov=33, fondo="#0B0D12", brillo=.6, brilloU=.7, ambiente=.34,
                   luz=dict(desde=[-16, 26, -22], radio=44, fuerza=2.4, contra="#9A4DFF", contraF=1.6),
                   focos=[dict(c="#FF5A1E", f=110, en=[0, 15, -8], r=22), dict(c="#9A4DFF", f=90, en=[0, 33, 4], r=30)])


def grieta_luz(x0, z0, dx, dz, largo, sem, c="#FF5A1E", ancho=.34):
    """Grieta al rojo en el piso: tramos rectos que van quebrando a los lados."""
    r, e, x, z = random.Random(sem), [], x0, z0
    px, pz, t = -dz, dx, 0
    while t < largo:
        l = r.uniform(1.2, 2.4)
        e.append(dict(g="caja", t=[abs(dx) * l + ancho, .1, abs(dz) * l + ancho], en=[x + dx * l / 2, .13, z + dz * l / 2], c=c, neon=1.1))
        x, z, t = x + dx * l, z + dz * l, t + l
        d = r.choice((-1, 1)) * r.uniform(.5, 1.1)
        e.append(dict(g="caja", t=[abs(px) * abs(d) + ancho, .1, abs(pz) * abs(d) + ancho], en=[x + px * d / 2, .13, z + pz * d / 2], c=c, neon=1.1))
        if r.random() < .5:
            x, z = x + px * d, z + pz * d
    return e


def ataque():
    """«Juicio de obsidiana»: clava la espada y revientan picos en cruz desde la herida del piso."""
    p = {"Torso": dict(rot=[-9, -8, 0]), "Cabeza": dict(rot=[-10, -10, 0]), "BrazoI": dict(rot=[-16, 0, -8])}
    c0 = np.array([9.0, 0.0, -13.5])                                  # donde entra la punta
    eje = np.array([0.05, -1, -0.10])
    eje /= np.linalg.norm(eje)
    largo = np.linalg.norm(np.array(DATOS["punta"]) - DATOS["puno"])
    e = empuna(p, c0 - eje * (largo - 1.6), eje, (0.0, 0.1, 1), vueltas=4000)
    pico = next(z for z in FICHA["piezas"] if z["nombre"] == "Pico")
    r = random.Random(7)
    cosas = [dict(modelo=T, pose=p, sin=SOLO2)] + piso(5)
    ex = golpe(c0[0], c0[2], 4, 0.8, BRASA)
    focos = [dict(c="#FF6A1E", f=120, en=[c0[0], 3, c0[2] - 2], r=30)]
    for (dx, dz, n) in ((0, -1, 4), (1, 0, 3), (-1, 0, 3), (0, 1, 0)):
        ex += grieta_luz(c0[0], c0[2], dx, dz, 5.4 * n + 6, 3 + dx + 2 * dz)
        for k in range(n):
            d = 5.0 + 5.4 * k
            esc = 0.46 + 0.15 * k + r.uniform(-.03, .03)
            x, z = c0[0] + dx * d + r.uniform(-.5, .5), c0[2] + dz * d + r.uniform(-.5, .5)
            cosas.append(dict(modelo=T, solo="Pico", en=[x, pico["tam"][1] * esc / 2 - .35, z], giro=r.uniform(0, 360), rot=[dx * 8 * 0 + r.uniform(-6, 6), 0, r.uniform(-6, 6)], escala=esc))
            ex += anillo(x, .14, z, 8.5 * esc, .4, BRASA[2], 1.1) + anillo(x, .12, z, 12 * esc, .28, BRASA[3], 1.0, a=.6) + chispas(x, 1, z, 9, 4 * esc, 12 * esc, 20 + k + int(d))
            if k % 2 == 0:
                focos.append(dict(c="#FF5A1E", f=45, en=[x, 2.5, z - 1.5], r=16))
        d = 5.0 + 5.4 * n                                             # el siguiente aún es aviso: sólo el cuadro
        x, z = c0[0] + dx * d, c0[2] + dz * d
        if dz <= 0:
            ex += anillo(x, .12, z, 5.4, .3, BRASA[1], 1.0, a=.7) + [dict(g="caja", t=[5.4, .05, 5.4], en=[x, .1, z], c=BRASA[3], neon=.6, a=.3, suma=True)]
    cosas.append(dict(modelo="Jugador", en=[-4.5, 0, -25], giro=200))
    ex += chispas(c0[0], 0.5, c0[2], 60, 16, 14, 9, BRASA[1:], (.2, .5))
    return dict(n=f"{T}_ataque", ancho=1500, alto=1400, fov=38, camara=[-35, 27, -68], mira=[4.0, 8.6, -12], fondo="#07080C", niebla=["#07080C", 70, 150], brillo=.36, brilloU=.8, brilloR=.25, ambiente=.3,
                luz=dict(base=.7, fuerza=2.3, contra="#ff8a3a", contraF=1.2, radio=50), cosas=cosas, extra=ex, focos=focos)


POSES = {}


def apunta_pose(nombre, pose):
    """Guarda la pose (redondeada) para las notas y para quien anime."""
    POSES[nombre] = {k: {a: ([round(float(x), 1) for x in b] if isinstance(b, (list, tuple)) else b) for a, b in v.items()} for k, v in pose.items()}


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "vistas"
    if que in ("vistas", "todo"):
        hoja4(f"{T}_vistas", sin=SOLO2)
    if que == "cerca":
        hoja4(f"{T}_cerca", sin=SOLO2, giros=(0, -35, 35, 150), zoom=2.1, centro=[0, 19.5, -1])
    if que in ("vistas2", "todo"):
        hoja4(f"{T}_vistas2", fase2(), sin=["Pico"], giros=(0, -35, 90, 180))
    fs = []
    if que in ("frente", "todo", "fotos"):
        fs.append(retratos())
    if que in ("fase2", "todo", "fotos"):
        fs.append(foto2())
        apunta_pose("fase2", fs[-1]["cosas"][0]["pose"])
    if que in ("ataque", "todo", "fotos"):
        fs.append(ataque())
        apunta_pose("ataque", fs[-1]["cosas"][0]["pose"])
    if fs:
        tomar(fs, f"{T}_plan", 2)
    if que == "todo":
        apunta_pose("vistas2", fase2())
        (SAL / f"{T}_poses.json").write_text(json.dumps(POSES, indent=1))
