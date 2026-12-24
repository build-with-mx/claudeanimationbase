"""Fotos del Fénix de Ceniza. Uso: fotos_fenix.py [vistas|frente|fase2|ataque|todo]  (entrega)   ·   [huevo|rev1|rev2|rev4]  (hojas de revisión)"""
import json, math, random, sys
from pathlib import Path
from PIL import Image
from fotos import tomar, retrato, piso, anillo, golpe, SAL

T = "JefeFenix"
F2 = ["Huevo", "Halo", "Corona", "AlaLuz"]          # lo que sólo existe en la fase 2 (o en el renacer)
SIN2 = ["Huevo", "Placa", "Cresta"]                 # lo que ya no está en la fase 2
SOLO_HUEVO = ["Torso", "Placa", "Corazon", "Cuello", "Cabeza", "Mandibula", "Cresta", "Ala", "Pluma", "Muslo", "Pata", "Garra", "Cola", "Halo", "Corona"]
AZUL = {"#FF6A14": "#8FE9FF", "#FFD34A": "#FFFFFF"}  # en la segunda vida las luces de fuego se vuelven blanco-azules


def ficha():
    return json.loads((SAL / f"{T}.json").read_text())


def fase2(extra=None):
    """Pose base de la fase 2: se quitan las plumas rojas de la mano (las reemplazan las de luz)."""
    pose = {p["nombre"]: dict(oculta=True) for p in ficha()["piezas"] if p.get("fase") == 1}
    pose.update(extra or {})
    return pose


def luces(a, radio):
    c, q = math.cos(a), math.sin(a)
    return dict(desde=[-14 * c - 20 * q, 26, -20 * c + 14 * q], contraDesde=[18 * c + 24 * q, 14, 24 * c - 18 * q], radio=radio)


def una(n, giro=0, pose=None, sin=F2, alto=40, mira=(0, 12, 0), lado=800, sube=10, luz2=False, **mas):
    """Una vista sin perspectiva girada `giro` grados alrededor del jefe."""
    a = math.radians(giro)
    cosa = dict(modelo=T, pose=pose or {}, sin=list(sin))
    if luz2:
        cosa["luces"] = AZUL
    return dict(n=n, ancho=lado, alto=lado, orto=alto, camara=[mira[0] - 90 * math.sin(a), mira[1] + 90 * math.tan(math.radians(sube)), mira[2] - 90 * math.cos(a)], mira=list(mira),
                cosas=[cosa], **{**dict(brillo=.3, brilloU=.9, luz=luces(a, alto * .8)), **mas})


def hoja(nombre, fs, lado=800, col=2, partes=2):
    """Junta varias fotos cuadradas en una sola hoja."""
    tomar(fs, "plan_fenix", partes)
    h = Image.new("RGB", (lado * col, lado * ((len(fs) + col - 1) // col)))
    for i, f in enumerate(fs):
        q = SAL / f"{f['n']}.png"
        h.paste(Image.open(q).convert("RGB"), ((i % col) * lado, (i // col) * lado))
        q.unlink()
    h.save(SAL / f"{nombre}.png")
    (SAL / "plan_fenix.json").unlink()


def reposo():
    """Fase 1 posado: la postura con que se esculpió, con la cabeza un poco vuelta y el pico entreabierto."""
    return {"Cuello2": dict(rot=[0, -8, 0]), "Cabeza": dict(rot=[-4, -10, 0]), "Mandibula": dict(rot=[-9, 0, 0])}


def frente():
    """Retrato de tres cuartos de la fase 1, desde abajo."""
    return retrato(T, T + "_frente", [-31, 6.5, -88], [0.2, 11.8, 4], reposo(), F2, fov=28, luz=dict(radio=44))


def retrato2():
    """Retrato de la fase 2: plumas de luz en la mano del ala, halo girado medio paso y corona; las luces de fuego pasan a blanco-azul."""
    pose = fase2({"Ala1D": dict(rot=[0, 0, -6]), "Ala1I": dict(rot=[0, 0, 6]), "Ala3D": dict(rot=[0, 0, 10]), "Ala3I": dict(rot=[0, 0, -10]),
                  "Cuello2": dict(rot=[0, 5, 0]), "Cabeza": dict(rot=[-6, 8, 0]), "Mandibula": dict(rot=[-12, 0, 0]), "Halo": dict(rot=[0, 0, 15])})
    f = retrato(T, T + "_fase2", [20, 6, -102], [-0.5, 16.2, 4], pose, SIN2, fov=28, fondo="#10131C", brillo=.42,
                luz=dict(radio=46, base=.7, fuerza=2.3, contra="#8FE9FF", contraF=1.3, contraDesde=[-18, 16, 26]),
                focos=[dict(c="#8FE9FF", f=70, en=[0, 24, 14], r=40), dict(c="#FFFFFF", f=40, en=[0, 9, -10], r=26)])
    f["cosas"][0]["luces"] = AZUL
    return f


FUEGO = ("#FFF3B0", "#FFD34A", "#FF9A22", "#FF6A14", "#C8320C")     # del centro de la llama hacia afuera


def vuelo(extra=None):
    """Pasada rasante: el cuerpo echado al frente y ladeado, las garras por delante, alas abiertas de par en par y la cola tendida atrás."""
    pose = {"Torso": dict(pos=[0, 1.6, 0], rot=[-32, 0, -10]), "Cuello1": dict(rot=[8, 0, 0]), "Cuello2": dict(rot=[8, 0, 0]), "Cuello3": dict(rot=[6, 0, 0]),
            "Cabeza": dict(rot=[2, 0, 8]), "Mandibula": dict(rot=[-24, 0, 0]),
            "Ala1D": dict(rot=[0, 0, -16]), "Ala1I": dict(rot=[0, 0, 4]), "Ala2D": dict(rot=[0, 0, 8]), "Ala2I": dict(rot=[0, 0, -12]), "Ala3D": dict(rot=[0, 0, 8]), "Ala3I": dict(rot=[0, 0, -10]),
            "MusloD": dict(rot=[-34, 0, 0]), "MusloI": dict(rot=[-18, 0, 0]), "PataD": dict(rot=[-22, 0, 0]), "PataI": dict(rot=[-30, 0, 0]), "GarraD": dict(rot=[30, 0, 0]), "GarraI": dict(rot=[36, 0, 0])}
    for k in range(5):
        pose[f"Cola{k + 1}"] = dict(rot=[8 + 3 * abs(k - 2), 0, 0])
    pose.update(extra or {})
    return pose


def ataque():
    """«Estela de ceniza»: pasada rasante a lo largo de un carril; detrás queda el camino ardiendo y delante el aviso todavía marcado en el piso."""
    r = random.Random(11)
    g = 38                                                   # rumbo del ave
    a = math.radians(g)
    fx, fz = -math.sin(a), -math.cos(a)                      # hacia dónde vuela
    lx, lz = math.cos(a), -math.sin(a)                       # su costado
    ancho = 10.0

    def P(d, s=0.0):                                         # punto del carril: d studs adelante del ave, s al costado
        return fx * d + lx * s, fz * d + lz * s

    ex, focos = [], []
    # delante: el aviso del carril, hecho de cuadritos (dos orillas punteadas, relleno tenue y flechas en escalera que corren hacia donde va)
    for i in range(0, 30):
        d = 8 + i * 2.3
        for q in (-ancho / 2, ancho / 2):
            x, z = P(d, q)
            ex.append(dict(g="caja", t=[1.5, .16, 1.5], en=[x, .1, z], rot=[0, g, 0], c="#FF8A1E", neon=1.15))
    for d0 in (14, 30, 46):
        for j, q in enumerate((-3.2, -1.6, 0, 1.6, 3.2)):
            x, z = P(d0 + 3.2 - abs(q), q)
            ex.append(dict(g="caja", t=[1.2, .14, 1.2], en=[x, .1, z], rot=[0, g, 0], c="#FFD34A", neon=1.1))
    x, z = P(42, 0)
    ex.append(dict(g="caja", t=[ancho, .04, 68], en=[x, .06, z], rot=[0, g, 0], c="#FF6A14", neon=.6, a=.3, suma=True))
    # detrás: el camino de fuego (charco): losetas al rojo, lenguas cuadradas que suben y brasas
    for i in range(0, 20):
        d = -10 - i * 3.0
        fr = 1 - i / 26                                      # lo más viejo ya se apaga
        for s in (-3.3, 0, 3.3):
            x, z = P(d + r.uniform(-.5, .5), s + r.uniform(-.4, .4))
            ex.append(dict(g="caja", t=[3.0, .16, 2.8], en=[x, .1, z], rot=[0, g, 0], c=r.choice(FUEGO[2:]), neon=.95 * fr + .15))
        for _ in range(7):
            s, w = r.uniform(-ancho / 2 + .6, ancho / 2 - .6), r.uniform(.7, 1.7)
            h = r.uniform(1.6, 6.0) * fr * (1.2 - abs(s) / ancho)
            x, z = P(d + r.uniform(-1.5, 1.5), s)
            for k, (m, c) in enumerate(((1.0, FUEGO[3]), (.66, FUEGO[2]), (.36, FUEGO[1]))):
                ex.append(dict(g="caja", t=[w * m, h * (1 + k * .32), w * m], en=[x, h * (1 + k * .32) / 2 + .1, z], rot=[0, g, 0], c=c, neon=1.05, a=.9 if k == 0 else 1))
        for _ in range(5):
            w = r.uniform(.25, .6)
            x, z = P(d + r.uniform(-2, 2), r.uniform(-ancho / 2 - 2, ancho / 2 + 2))
            ex.append(dict(g="caja", t=[w, w, w], en=[x, r.uniform(1.5, 11) * fr + .5, z], rot=[0, r.uniform(0, 90), 0], c=r.choice(FUEGO[:4]), neon=1.1))
        if i % 3 == 0:
            x, z = P(d, 0)
            focos.append(dict(c="#FF7A1E", f=70 * fr + 10, en=[x, 2.5, z], r=22))
    for s in (-ancho / 2, ancho / 2):                        # orillas del charco
        x, z = P(-39, s)
        ex.append(dict(g="caja", t=[.45, .14, 60], en=[x, .1, z], rot=[0, g, 0], c="#FF6A14", neon=1.0, a=.7, suma=True))
    # las plumas de la mano dejan dos surcos de chispas
    for lado in (-1, 1):
        for k in range(26):
            w = r.uniform(.25, .7)
            x, z = P(-r.uniform(1, 16), lado * r.uniform(11, 19))
            ex.append(dict(g="caja", t=[w, w, w * r.uniform(1, 3)], en=[x, r.uniform(2.5, 9), z], rot=[0, g, 0], c=r.choice(FUEGO[:4]), neon=1.1))
    focos += [dict(c="#FFB050", f=110, en=[fx * 6, 4, fz * 6], r=34), dict(c="#FF6A14", f=90, en=[-fx * 8, 3, -fz * 8], r=30)]
    return dict(n=T + "_ataque", ancho=1400, alto=1300, fov=40, camara=[2, 14, -64], mira=[-2.5, 9.8, 0], fondo="#07080C", niebla=["#07080C", 80, 170], brillo=.36, brilloU=.78, brilloR=.25, ambiente=.22,
                luz=dict(base=.42, fuerza=1.6, contra="#FF7A1E", contraF=1.6, radio=50), cosas=[dict(modelo=T, pose=vuelo(), sin=F2, giro=g)] + piso(5), extra=ex, focos=focos)


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "vistas"
    if que == "rev1":      # revisión: costado entero, cabeza de perfil / tres cuartos / frente (sin alas), cola desde atrás y frente entero
        sa = F2 + ["Ala", "Pluma"]
        hoja(T + "_rev1", [una("r0", 90, alto=38, mira=(0, 13, 9), lado=700), una("r1", 90, None, sa, alto=10.5, mira=(0, 21.3, -1.5), sube=0, lado=700),
                           una("r2", 40, None, sa, alto=10.5, mira=(0, 21.3, -1.5), sube=4, lado=700), una("r3", 0, None, sa, alto=10.5, mira=(0, 21.3, -1.5), sube=-6, lado=700),
                           una("r4", 150, alto=50, mira=(0, 11, 8), sube=24, lado=700), una("r5", 0, alto=46, mira=(0, 12, 0), sube=6, lado=700)], 700, 3, 3)
    if que == "rev2":      # fase 2: frente, tres cuartos, costado, espalda
        p = fase2()
        hoja(T + "_rev2", [una("s0", 0, p, SIN2, 46, (0, 15, 3), luz2=True), una("s1", 35, p, SIN2, 46, (0, 15, 3), luz2=True),
                           una("s2", 90, p, SIN2, 46, (0, 15, 3), luz2=True), una("s3", 180, p, SIN2, 46, (0, 15, 3), luz2=True)])
    if que == "rev4":      # mezcla: cabeza de perfil y tres cuartos, frente entero y tres cuartos trasero; fase 2 de frente, tres cuartos y corona
        sa, p = F2 + ["Ala", "Pluma"], fase2()
        hoja(T + "_rev4", [una("r1", 90, None, sa, alto=10.5, mira=(0, 21.3, -1.5), sube=0, lado=700), una("r2", 40, None, sa, alto=10.5, mira=(0, 21.3, -1.5), sube=4, lado=700),
                           una("r5", 0, alto=46, mira=(0, 12, 0), sube=6, lado=700), una("r4", 150, alto=50, mira=(0, 11, 8), sube=24, lado=700),
                           una("s0", 0, p, SIN2, 48, (0, 15, 3), luz2=True, lado=700), una("s1", 35, p, SIN2, 48, (0, 15, 6), luz2=True, lado=700),
                           una("s2", 25, p, SIN2, 15, (0, 23.5, 0), sube=4, luz2=True, lado=700), una("s3", 90, p, SIN2, 46, (0, 15, 9), luz2=True, lado=700)], 700, 4, 3)
    if que == "huevo":
        hoja(T + "_rev3", [una("h0", 0, None, SOLO_HUEVO, 14, (0, 5.5, 0)), una("h1", 140, None, SOLO_HUEVO, 14, (0, 5.5, 0)),
                           una("h2", 30, {"HuevoArriba": dict(pos=[0, 3, 0], rot=[10, 0, 14])}, SOLO_HUEVO, 18, (0, 7, 0)),
                           una("h3", 180, fase2(), SIN2, 50, (0, 15, 6), sube=14, luz2=True)])
        (SAL / f"{T}_rev3.png").replace(SAL / f"{T}_huevo.png")
    fs = []
    if que in ("vistas", "todo"):
        vs = [una(f"v{i}", g, None, F2, 47, (0, 13, 6), 700, 16, brillo=.25, brilloU=.92) for i, g in enumerate((0, 35, 90, 180))]
        hoja(T + "_vistas", vs, 700, 2, 2)
    if que in ("frente", "todo"):
        fs.append(frente())
    if que in ("fase2", "todo"):
        fs.append(retrato2())
    if que in ("ataque", "todo"):
        fs.append(ataque())
    if fs:
        tomar(fs, "plan_fenix", min(3, len(fs)))
        (SAL / "plan_fenix.json").unlink()
