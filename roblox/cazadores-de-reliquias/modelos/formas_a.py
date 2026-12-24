"""Formas de los poderes de criaturas y piedra tallada, de cubitos gordos.
Uso: python formas_a.py [Kit…] [hoja] [escena] [nofotos]. Sin kit arma los cinco.
Cada pieza sale ya a su medida final (factor 1) con su gozne en el origen; el frente es −Z."""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from taller import Lienzo, Material, Modelo, NUM, MATERIALES, material, correr, matriz, Caras, espiral, cuadros, rect, marco, trazo

AQUI = Path(__file__).parent
SAL = AQUI / "sal"

# ───────────── materiales ─────────────
material("jade", Material(["#04211B", "#083528", "#0C4C38", "#126649", "#1A835C", "#27A172", "#48BE8C", "#7DDBAC", "#BFF3D4"], 4, 0.1, 0.6, 0.7))
material("agua", Material(["#062F45", "#0A4A66", "#0D6C8A", "#1192AE", "#1EB8CF", "#4FD9E4", "#98F0F0", "#DDFFFA"], 4, 0.0, 0.7, 0.5, 1.2))
material("hueso", Material(["#4E3720", "#7C5F38", "#A98A57", "#CDB27E", "#E8D5A6", "#F8EDCB", "#FFFBEA"], 4, 0.0, 0.8, 0.5))
material("boca", Material(["#3A0612", "#5E0A1A", "#8A1024", "#B81C30", "#DC3A45", "#F26A68"], 2, ruido=0.4))
material("luzOjo", Material(luz="#FFF2A0", derrame=2, fuerza=0.35))
# segador
material("noche", Material(["#07030F", "#0E0720", "#170C33", "#221247", "#2F1A5E", "#3F2478", "#553496", "#7450B8"], 2, 0.0, 0.9, 0.6, 1.0))
material("magenta", Material(["#3A0638", "#5E0A58", "#8A1080", "#B81CA6", "#DC3AC6", "#F26AE0", "#FFA8F2"], 3, 0.0, 0.8, 0.4, 1.2))
material("luzMag", Material(luz="#FF4AE8", derrame=2, fuerza=0.4))
material("lunaP", Material(["#0A0618", "#130B2A", "#1D1240", "#2A1B58", "#3A2772", "#4E378E", "#6A52AC", "#8E78C8"], 3, 0.05, 0.8, 0.9, 1.0))
material("luzLuna", Material(luz="#F2E8FF", derrame=3, fuerza=0.45))
# alas
material("turq", Material(["#053A3A", "#085A58", "#0C7E78", "#10A698", "#1CCBB6", "#52E6CE", "#9CF6E2", "#DFFFF6"], 4, 0.1, 0.6, 0.5, 1.1))
material("rojo", Material(["#3E0606", "#6A0A08", "#9A120A", "#CC200C", "#EE3A10", "#FF5E1E"], 3, 0.0, 0.8, 0.5, 1.0))
material("naranjaF", Material(["#8A2A04", "#B84608", "#E0660C", "#FF8A14", "#FFAA2A", "#FFC850"], 3, 0.0, 0.8, 0.5, 1.0))
material("amar", Material(["#B87808", "#E0A010", "#FFC81E", "#FFDE48", "#FFF08A", "#FFFBD0"], 3, 0.0, 0.8, 0.4, 1.0))
material("luzFuego", Material(luz="#FFE66A", derrame=2, fuerza=0.4))
material("acero", Material(["#5A6682", "#7C89A6", "#9DAAC4", "#BCC8DC", "#D8E1EE", "#EEF3FA", "#FFFFFF"], 4, 0.15, 0.4, 0.4, 1.2))
material("luzAla", Material(luz="#FFF8D8", derrame=2, fuerza=0.35))
# coloso y faraón
material("roca", Material(["#241A12", "#3A2B1D", "#54402B", "#70583C", "#8C734F", "#A68C63", "#BEA57A", "#D4BE94", "#EAD9B4"], 4))
material("rocaO", Material(["#140F0C", "#221A14", "#33271D", "#473728", "#5C4935", "#735D45", "#8B7458"], 3))
material("luzTurq", Material(luz="#17F2D4", derrame=2, fuerza=0.42))
material("lapis", Material(["#070E3A", "#0C1A5C", "#122A82", "#1A3EA8", "#2A58CC", "#4A7EE6", "#82AEF8"], 3, 0.1, 0.6, 0.5, 1.1))
material("venda", Material(["#4A3A22", "#6E5A38", "#93794E", "#B49A68", "#D0B986", "#E6D5A8", "#F6ECCC"], 4, 0.0, 0.9, 0.7))
material("carne", Material(["#1E1A10", "#2E2A18", "#434024", "#5A5830", "#74703E"], 2))
material("luzFar", Material(luz="#6CFFB0", derrame=2, fuerza=0.42))
material("verdeE", Material(["#062A1C", "#0A4630", "#0E6644", "#148A5A", "#22AE74", "#4CD096"], 3, 0.2, 0.4, 0.4, 1.2))


# ───────────── escultura ─────────────
class Pz:
    """Una pieza: rejilla que va de `lo` a `hi` (cubitos, con el gozne en 0,0,0)."""
    def __init__(self, lo, hi, sem=1):
        self.lo = np.array(lo, int)
        n = np.array(hi, int) - self.lo
        self.L = Lienzo(*n, origen=lo, semilla=sem)
        self.L.dentro = NUM["rocaO"]
        self.ejes = np.meshgrid(*[np.arange(k) + a + 0.5 for k, a in zip(n, lo)], indexing="ij", sparse=True)

    def g(self, paso=1, f=(0, 0, 0)):
        """Coordenadas de cada cubito, en escalones de `paso`."""
        if paso == 1:
            return self.ejes
        return [(np.floor((e - d) / paso) + 0.5) * paso + d for e, d in zip(self.ejes, f)]

    @property
    def s(self):
        return self.L.m > 0

    def pon(self, si, mat, tono=0, libre=False):
        si = np.broadcast_to(si, self.L.m.shape)
        if libre:
            si = si & ~self.s
        self.L.m[si] = NUM[mat]
        self.L.t[si] = tono
        return si

    def quita(self, si):
        self.L.m[np.broadcast_to(si, self.L.m.shape)] = 0

    def pinta(self, si, mat=None, tono=None, mas=None, de=None):
        """Cambia material o tono sólo donde ya hay algo (de = sólo sobre esos materiales)."""
        si = np.broadcast_to(si, self.L.m.shape) & self.s
        if de:
            si = si & np.isin(self.L.m, [NUM[d] for d in ([de] if isinstance(de, str) else de)])
        if mat:
            self.L.m[si] = NUM[mat]
            if tono is None and mas is None:
                self.L.t[si] = 0
        if tono is not None:
            self.L.t[si] = tono
        if mas is not None:
            self.L.t[si] += mas
        return si

    def es(self, *mats):
        return np.isin(self.L.m, [NUM[m] for m in mats])

    def piel(self, lados=(0, 1, 2)):
        """Cubitos sólidos con aire junto."""
        s = self.s
        p = np.zeros_like(s)
        for e in lados:
            p |= ~correr(s, e, 1) | ~correr(s, e, -1)
        return p & s

    def orilla(self, si, eje, d):
        """De lo marcado, lo que no tiene marcado al vecino en esa dirección."""
        si = np.broadcast_to(si, self.L.m.shape)
        return si & ~correr(si, eje, d)


def _caras(self, lo, hi):
    """Las caras de una caja (en cubitos del modelo), para juntas, grietas, musgo y sellos."""
    return Caras(self.L, (*(np.array(lo, int) - self.lo), *(np.array(hi, int) - self.lo)))


def _bloque(self, lo, hi, mat="roca", tono=0, bisel=0, pica=0, sem=0):
    self.pon(caja(self.g(1), lo, hi), mat, tono)
    c = (*(np.array(lo, int) - self.lo), *(np.array(hi, int) - self.lo))
    if bisel:
        self.L.bisel(c, bisel)
    if pica:
        self.L.despostillar(c, pica, 3, sem)
    return Caras(self.L, c)


def _estampa(self, C, lado, M, mat="luzTurq", sobre=("roca", "rocaO", "oro")):
    """Dibujo de luz al ras de la piel (sin hundir: cuesta pocos triángulos)."""
    i = C.en(lado, C.piel(lado, M))
    si = np.isin(self.L.m[i], [NUM[q] for q in sobre])
    i = tuple(a[si] for a in i)
    self.L.m[i], self.L.t[i] = NUM[mat], 0


Pz.caras, Pz.bloque, Pz.estampa = _caras, _bloque, _estampa


def bola(g, c, r):
    r = (r, r, r) if np.isscalar(r) else r
    return sum(((a - b) / k) ** 2 for a, b, k in zip(g, c, r)) <= 1


def caja(g, lo, hi):
    (x, y, z), (a, b, c), (d, e, f) = g, lo, hi
    return (x >= a) & (x < d) & (y >= b) & (y < e) & (z >= c) & (z < f)


def cap(g, a, b, ra, rb=None, plano=None):
    """Cápsula de a a b que adelgaza de ra a rb. plano=(eje, medio grosor) la aplasta."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    t = np.clip(sum((q - o) * k for q, o, k in zip(g, a, d)) / max(1e-6, float(d @ d)), 0, 1)
    dist = sum((q - o - t * k) ** 2 for q, o, k in zip(g, a, d))
    r = ra + ((ra if rb is None else rb) - ra) * t
    si = dist <= r * r
    if plano:
        e, w = plano
        si = si & (np.abs(g[e] - (a[e] + t * d[e])) <= w)
    return si


def tubo(g, pts, r0, r1=None, plano=None):
    """Cápsulas en cadena por los puntos; el radio va de r0 a r1."""
    r1 = r0 if r1 is None else r1
    largo = [math.dist(p, q) for p, q in zip(pts, pts[1:])]
    tot, ac, si = sum(largo), 0, False
    for p, q, l in zip(pts, pts[1:], largo):
        ra, rb = r0 + (r1 - r0) * ac / tot, r0 + (r1 - r0) * (ac + l) / tot
        si = si | cap(g, p, q, ra, rb, plano)
        ac += l
    return si


def llama(g, base, punta, r, plano=None, panza=0.35):
    """Mechón: gordo cerca de la base y en punta."""
    b, p = np.array(base, float), np.array(punta, float)
    m = b + (p - b) * panza
    return cap(g, b, m, r * 0.7, r, plano) | cap(g, m, p, r, 0.4, plano)


def octa(x, y, ancho=0.9, corte=1.42):
    """Distancia de octágono (para cuerpos de serpiente)."""
    ax, ay = np.abs(x) / ancho, np.abs(y)
    return np.maximum(np.maximum(ax, ay), (ax + ay) / corte)


def dibujo(texto):
    """Renglones con # → matriz [v][u]."""
    r = texto.strip("\n").split("\n")
    a = max(len(x) for x in r)
    return np.array([[c == "#" for c in x.ljust(a)] for x in r])


# ───────────── exportar a medida ─────────────
def escalar_glb(kit, factor):
    """Multiplica el tamaño de cada pieza por su factor (nombre → número) en el .glb y en la ficha."""
    ruta = SAL / f"{kit}.glb"
    b = ruta.read_bytes()
    nj = struct.unpack_from("<I", b, 12)[0]
    g = json.loads(b[20:20 + nj])
    datos = bytearray(b[20 + nj + 8:])
    for nodo in g["nodes"]:
        f = factor[nodo["name"].split("_luz")[0]]
        nodo["translation"] = [x * f for x in nodo["translation"]]
        ac = g["accessors"][g["meshes"][nodo["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
        v = g["bufferViews"][ac["bufferView"]]
        o = v.get("byteOffset", 0)
        a = np.frombuffer(bytes(datos[o:o + ac["count"] * 12]), np.float32) * np.float32(f)
        datos[o:o + ac["count"] * 12] = a.tobytes()
        a = a.reshape(-1, 3)
        ac["min"], ac["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    ruta.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(datos)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(datos), 0x004E4942) + bytes(datos))
    fj = SAL / f"{kit}.json"
    ficha = json.loads(fj.read_text())
    for z in ficha["piezas"]:
        f = factor[z["nombre"].split("_luz")[0]]
        for k in ("articulacion", "centro", "tam"):
            z[k] = [round(x * f, 4) for x in z[k]]
        z["cubitosPorStud"] = round(1 / f, 3)
    ficha["escala"] = 1
    ficha["nota"] = "piezas a su medida final (factor 1); cada una con su gozne en el origen"
    fj.write_text(json.dumps(ficha, ensure_ascii=False, indent=1))
    return ficha


def armar(kit, piezas, topes):
    """piezas: [(nombre, Pz, cubitos por stud, espejo)]. Exporta y avisa si algo se pasa."""
    M = Modelo(kit, escala=1)
    for n, P, e, esp in piezas:
        M.pieza(n, "", (0, 0, 0), P.L, espejo=esp)
    M.exportar(SAL)
    ficha = escalar_glb(kit, {n: 1 / e for n, P, e, esp in piezas})
    tri, luz, tam = {}, {}, {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        tri[n] = tri.get(n, 0) + z["triangulos"]
        if z["luz"]:
            luz[n] = z["triangulos"]
        else:
            tam[n] = z
    for n in tri:
        z = tam[n]
        lo = [round(c - t / 2, 2) for c, t in zip(z["centro"], z["tam"])]
        hi = [round(c + t / 2, 2) for c, t in zip(z["centro"], z["tam"])]
        print(f"  {n:18s} {tri[n]:5d} tri (luz {luz.get(n, 0):4d}) {'¡PASA!' if tri[n] > topes.get(n, 1200) else '':7s} tam {z['tam']}  de {lo} a {hi}")
    print(f"  total {sum(tri.values())} tri, textura {M.W}×{M.H} {'¡GRANDE!' if max(M.W, M.H) > 256 else ''}")
    return ficha


# ───────────── fotos ─────────────
def _sola(kit, F, n, en=(0, 0, 0), giro=0, rot=None, escala=1):
    c = dict(modelo=kit, en=list(en), giro=giro, escala=escala, pose={x: dict(oculta=True) for x in F if x.split("_luz")[0] != n})
    if rot:
        c["rot"] = list(rot)
    return c


VISTAS = {}  # pieza → desde dónde se le toma la foto de la hoja ("_pieza" → acercamiento)
for _n in ("HalconAlaD", "HalconAlaI", "AveAlaD", "AveAlaI"):
    VISTAS[_n], VISTAS["_" + _n] = (-0.5, 1.5, -1.3), 0.95
for _n in ("AlaLuzD", "AlaLuzI", "LunaNegra"):
    VISTAS[_n], VISTAS["_" + _n] = (-0.8, 0.3, -2.1), 0.85


for _n in ("HalconCuerpo", "AveCuerpo"):
    VISTAS["_" + _n] = 0.75


def _letra(t):
    try:
        return ImageFont.load_default(size=t)
    except TypeError:
        return ImageFont.load_default()


def hoja(kit, lado=440, col=4, vista=(-1.6, 0.6, -1.5)):
    from fotos import tomar
    F = {z["nombre"]: z for z in json.loads((SAL / f"{kit}.json").read_text())["piezas"]}
    cual = [n for n in F if "_luz" not in n]
    fs = []
    for i, n in enumerate(cual):
        z = F[n]
        c, t = z["centro"], max(z["tam"]) * 1.3
        v = VISTAS.get(n, vista)
        t *= VISTAS.get("_" + n, 1)
        fs.append(dict(n=f"fa_{kit}_{i}", ancho=lado, alto=lado, fov=28, camara=[c[0] + t * v[0], c[1] + t * v[1], c[2] + t * v[2]], mira=c, cosas=[_sola(kit, F, n)],
                       fondo="#24304a", brillo=.3, brilloU=.9, luz=dict(desde=[-14, 26, -20], radio=t)))
    tomar(fs, f"fa_plan_{kit}", 2)
    fil = -(-len(cual) // col)
    H = Image.new("RGB", (col * lado, fil * lado), (20, 26, 40))
    d = ImageDraw.Draw(H)
    for i, n in enumerate(cual):
        f = SAL / f"fa_{kit}_{i}.png"
        H.paste(Image.open(f).convert("RGB"), (i % col * lado, i // col * lado))
        f.unlink()
        d.text((i % col * lado + 10, i // col * lado + 8), n, fill="#ffffff", font=_letra(22))
    H.save(SAL / f"{kit}_hoja.png")
    (SAL / f"fa_plan_{kit}.json").unlink()


def ver(kit, n, lado=520):
    """Una pieza desde cuatro lados (para corregir): sal/fa_ver_<pieza>.png."""
    from fotos import tomar
    F = fichas(kit)
    z = F[n]
    c, t = z["centro"], max(z["tam"]) * 1.1
    fs = [dict(n=f"fa_v_{n}_{i}", ancho=lado, alto=lado, fov=26, camara=[c[0] + t * v[0], c[1] + t * v[1], c[2] + t * v[2]], mira=c, cosas=[_sola(kit, F, n)],
               fondo=fondo, brillo=.3, brilloU=.9, luz=dict(desde=[-14, 26, -20], radio=t))
          for i, (v, fondo) in enumerate([((-1.2, .5, -1.9), "#24304a"), ((-2.3, .25, 0), "#24304a"), ((1.3, .9, 1.7), "#24304a"), ((0, .15, -2.3) if "arriba" not in sys.argv else (0.01, 2.4, -0.3), "#7fa8d8")])]
    if "arriba" in sys.argv:
        fs[3] = dict(n=f"fa_v_{n}_3", ancho=lado, alto=lado, orto=t, camara=[c[0], c[1] + 60, c[2] - 1], mira=c, cosas=[_sola(kit, F, n)], fondo="#7fa8d8", brillo=.15, brilloU=.95)
    tomar(fs, f"fa_plan_v_{n}", 2)
    H = Image.new("RGB", (4 * lado, lado))
    for i in range(4):
        f = SAL / f"fa_v_{n}_{i}.png"
        H.paste(Image.open(f).convert("RGB"), (i * lado, 0))
        f.unlink()
    H.save(SAL / f"fa_ver_{n}.png")
    (SAL / f"fa_plan_v_{n}.json").unlink()


MONO = "#d8b48a"


def _mono(x, z):
    return [dict(g="caja", t=[2, 3, 1], en=[x, 3.5, z], c="#3f7fd0"), dict(g="caja", t=[2, 2, 1], en=[x, 1, z], c="#4a4a58"), dict(g="caja", t=[1.2, 1.2, 1.2], en=[x, 5.6 - .6, z], c=MONO)]


def foto_escena(kit, cosas, camara, mira, monos=((0, -8),), extra=(), fov=36, nombre=None, negro=False, **mas):
    from fotos import tomar
    piso = [dict(g="caja", t=[300, 1, 300], en=[0, -.5, 0], c="#3c5a34")]
    ex = piso + [c for m in monos for c in _mono(*m)] + list(extra)
    n = nombre or f"{kit}_escena"
    f = dict(n=n, ancho=1500, alto=820, fov=fov, camara=list(camara), mira=list(mira), cosas=cosas, extra=ex, fondo="#7fa8d8", brillo=.4, brilloU=.85, luz=dict(desde=[-30, 50, -40], radio=70))
    f.update(mas)
    tomar([f], f"fa_plan_{kit}_e", 1)
    (SAL / f"fa_plan_{kit}_e.json").unlink()
    if negro:  # silueta chica en negro, para juzgar de lejos
        im = Image.open(SAL / f"{n}.png").convert("RGB")
        im.resize((375, 205), Image.LANCZOS).save(SAL / f"{n}_chica.png")


def fichas(kit):
    return {z["nombre"]: z for z in json.loads((SAL / f"{kit}.json").read_text())["piezas"]}


# ═════════════ 1. PoderDragon (4 cubitos = 1 stud) ═════════════
def escamas(P, de="jade", lado=4):
    """Escamas: hileras alternadas con la orilla de abajo oscura y un toque claro arriba."""
    x, y, z = P.g(1)
    fila = np.floor(y / lado)
    zz = z + (fila % 2) * lado / 2
    P.pinta((y % lado < 1) | (zz % lado < 1), mas=-1.3, de=de)
    P.pinta((y % lado >= lado - 1) & (zz % lado >= 1) & (zz % lado < 3), mas=1.0, de=de)


def lomo(P, g, dientes, y0, mat="agua"):
    """Aleta del lomo: dientes (z, alto, ancho) echados hacia atrás."""
    for z0, h, w in dientes:
        P.pon(llama(g, (0, y0 - 1, z0), (0, y0 + h, z0 + h * 0.8), w, plano=(0, 1.1)), mat)


def tramo(P, g, r0=8.0, largo=11.0, cierra=1.7):
    """Tramo de cuerpo como cuenta de collar: octágono más gordo al centro."""
    x, y, z = g
    s = r0 - cierra * (z / largo) ** 2
    si = (octa(x, y) <= s) & (np.abs(z) <= largo)
    P.pon(si, "jade")
    P.pinta(y < -3.2, "oro")
    return si


def pinta_cuerpo(P):
    x, y, z = P.g(1)
    escamas(P)
    P.pinta((z % 4 < 1), mas=-2.0, de="oro")  # placas de la panza
    P.pinta((z % 4 >= 3), mas=1.0, de="oro")
    P.pinta((y > -3.2) & (y < -2.2), mas=-2.5, de="jade")  # sombra sobre la panza
    P.pinta(y > 5, mas=0.8, de="jade")


def rombo_luz(P, cy=0.0, cz=0.0, r=3.2, mat="luzOjo", desde=6.5):
    """Escama de luz en cada costado (sólo la capa de afuera)."""
    x, y, z = P.g(1)
    P.pinta(P.piel((0,)) & (np.abs(x) > desde) & (np.abs(y - cy) + np.abs(z - cz) <= r), mat)


def dragon_cuerpo():
    P = Pz((-10, -10, -12), (10, 20, 18), 3)
    g = P.g(2)
    tramo(P, g)
    pinta_cuerpo(P)
    lomo(P, g, [(-8, 9, 4.2), (1, 6, 3.4), (7, 3.5, 2.4)], 7)
    rombo_luz(P)
    return P


def dragon_pata():
    P = Pz((-22, -22, -16), (22, 20, 18), 4)
    g = P.g(2)
    x, y, z = g
    ax = np.abs(x)
    tramo(P, g)
    pinta_cuerpo(P)
    lomo(P, g, [(-8, 8, 4.0), (2, 5, 3.0)], 7)
    G = [ax, y, z]
    P.pon(bola(G, (8, 0, 0), (5, 6, 6)), "jade", 1)  # hombro
    P.pon(tubo(G, [(8, 0, 0), (15, -4, 1), (16, -12, -2)], 4.2, 3.2), "jade")
    P.pon(caja(G, (12, -12, -6), (20, -9, 2)), "oro", 1)  # ajorca
    P.pon(caja(G, (12, -16, -8), (20, -12, 2)), "jade", -1)  # garra
    for dx, dz in ((12, -14), (16, -16), (20, -14)):
        P.pon(caja(G, (dx - 1, -17, dz + 4), (dx + 1, -14, -6)), "hueso", 0)
        P.pon(caja(G, (dx - 1, -20, dz), (dx + 1, -16, dz + 4)), "hueso", 1)
    P.pon(caja(G, (15, -18, 2), (17, -14, 6)), "hueso", 1)
    escamas(P)
    return P


def dragon_cola():
    P = Pz((-10, -14, -4), (10, 24, 34), 5)
    g = P.g(2)
    x, y, z = g
    s = 8.0 * np.clip(1 - z / 20.0, 0, 1) ** 0.7
    si = (octa(x, y) <= s) & (z >= -3) & (z < 18)
    P.pon(si, "jade")
    P.pinta(y < -3.2 * s / 8, "oro")
    pinta_cuerpo(P)
    lomo(P, g, [(0, 7, 3.6), (7, 4.5, 2.6)], 6)
    # llama de pelo
    for b, p, r in [((0, 1, 11), (0, 18, 31), 5.5), ((0, 0, 13), (0, 2, 32), 4.4), ((0, -1, 12), (0, -11, 27), 3.8), ((0, 3, 10), (0, 19, 19), 3.2)]:
        P.pon(llama(g, b, p, r, plano=(0, 3.1)), "agua")
    P.pon(llama(g, (2, 1, 13), (8, 7, 27), 3.0), "agua", 1)
    P.pon(llama(g, (-2, -1, 13), (-8, 0, 25), 2.8), "agua", -1)
    P.pon(caja(g, (-6, -6, 8), (6, 6, 12)) & (np.abs(x) + np.abs(y) < 10), "oro", 1)  # anillo
    x1, y1, z1 = P.g(1)
    P.pinta((z1 > 12) & ((y1 + z1) % 6 < 2), mas=1.5, de="agua")
    P.pinta(P.piel() & (z1 > 26), "luzOjo", de="agua")
    return P


def dragon_cabeza():
    P = Pz((-22, -8, -36), (22, 30, 22), 1)
    g = P.g(2)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    # cráneo y hocico
    P.pon(caja(G, (0, 0, -14), (10, 14, 6)) & (ax + y <= 21) & (ax + z <= 13), "jade")
    P.pon(caja(G, (0, 0, -32), (6, 10, -14)) & (y <= 9.4 + (z + 14) * 0.15), "jade")
    P.pon(caja(G, (0, 2, -34), (6, 10, -28)) & (ax + y <= 13), "jade", 1)  # nariz
    P.pon(caja(G, (0, 0, -34), (6, 2, -6)), "oro")  # labio
    P.pon(caja(G, (0, 8, -24), (2, 11, -14)), "oro", 1)  # puente
    # ceja y ojo
    P.pon(caja(G, (4, 11, -18), (12, 15, -6)) & (y <= 13 + (z + 18) * 0.34), "oro")
    P.pinta(caja(G, (8, 7, -14), (10, 11, -8)), "luzOjo")
    P.pinta(caja(G, (6, 7, -14), (8, 11, -12)), "luzOjo")
    # cuernos de hueso, en escalones gordos
    for lo, hi, t in [((5, 13, -8), (9, 19, -2), -1), ((6, 17, -4), (10, 22, 6), 0), ((7, 20, 4), (10, 25, 14), 0), ((8, 23, 12), (10, 27, 19), 1),
                      ((10, 18, 0), (14, 21, 6), 0), ((12, 20, 4), (15, 24, 10), 1)]:
        P.pon(caja(G, lo, hi), "hueso", t)
    # melena: aletas planas que se abren hacia atrás
    Y0 = [0 * ax, y, z]
    perfil = llama(Y0, (0, 10, 2), (0, 18, 22), 4.6) | llama(Y0, (0, 5, 2), (0, 4, 20), 4.0) | llama(Y0, (0, 1, 2), (0, -9, 15), 3.6)
    sale = 7 + 2 * np.floor(np.clip(z - 4, 0, 99) / 6)
    P.pon(perfil & (ax >= sale) & (ax < sale + 4) & (z > 0), "agua", libre=True)
    P.pon(llama(g, (0, 12, 3), (0, 24, 21), 5.5, plano=(0, 3.1)), "agua", 1, libre=True)
    # bigotes en escalones
    for lo, hi in [((5, 3, -32), (10, 5, -30)), ((8, 5, -30), (16, 7, -28)), ((14, 5, -28), (16, 7, -20)), ((16, 3, -22), (18, 5, -12)), ((18, 0, -14), (20, 4, -6)), ((18, -4, -8), (20, 0, 0)), ((16, -6, -2), (18, -3, 2))]:
        P.pon(caja(G, lo, hi), "agua", 1)
    # colmillos
    P.pon(caja(G, (4, -6, -32), (6, 0, -30)), "hueso", 1)
    P.pon(caja(G, (4, -2, -26), (6, 0, -24)), "hueso")
    P.pon(caja(G, (4, -2, -20), (6, 0, -18)), "hueso")
    # nariz y pintura
    P.pinta(caja(G, (2, 6, -35), (4, 8, -33)), "boca", -1)
    escamas(P)
    x1, y1, z1 = P.g(1)
    P.pinta(z1 < -4, mas=1.0, de="agua")
    P.pinta(z1 > 8, mas=1.2, de="agua")
    P.pinta(z1 < 8, mas=-1.2, de="agua")
    P.pinta(P.piel() & (z1 > 18), "luzOjo", de="agua")
    return P


def dragon_quijada():
    P = Pz((-10, -18, -32), (10, 8, 8), 2)
    g = P.g(2)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    P.pon(caja(G, (0, -5, -30), (6, 0, 4)) & (ax <= 4 + np.clip((z + 20) * 0.25, 0, 2)) & (y >= -5 + np.clip((-z - 22) * 0.25, 0, 2)), "jade")
    P.pon(bola(G, (5, -1, 0), (3.5, 4.5, 5)), "jade", 1)
    P.pinta(y < -3, "oro")
    P.pinta(caja(G, (0, -2, -28), (2, 0, -4)), "boca")
    P.pon(caja(G, (4, -4, -22), (8, -1, -16)), "jade", 1)
    P.pon(caja(G, (6, -1, -21), (8, 5, -19)), "hueso", 1)
    P.pon(caja(G, (6, -1, -19), (8, 2, -17)), "hueso")
    P.pon(caja(G, (2, 0, -30), (4, 2, -28)), "hueso")
    P.pon(caja(G, (4, 0, -12), (6, 2, -10)), "hueso")
    # barba
    for b, p, r in [((0, -4, -24), (0, -16, -12), 4.0), ((0, -4, -16), (0, -12, -3), 3.2), ((0, -4, -27), (0, -10, -24), 2.4)]:
        P.pon(llama(g, b, p, r, plano=(0, 2.1)), "agua")
    escamas(P)
    x1, y1, z1 = P.g(1)
    P.pinta((z1 % 4 < 1), mas=-2.0, de="oro")
    P.pinta((y1 + z1) % 6 < 2, mas=1.5, de="agua")
    return P


def poder_dragon():
    ps = [("DragonCabeza", dragon_cabeza(), 4, False), ("DragonQuijada", dragon_quijada(), 4, False), ("DragonCuerpo", dragon_cuerpo(), 4, False),
          ("DragonPata", dragon_pata(), 4, False), ("DragonCola", dragon_cola(), 4, False)]
    return armar("PoderDragon", ps, dict(DragonCuerpo=500, DragonQuijada=500, DragonCola=800, DragonPata=900))


def escena_dragon():
    k = "PoderDragon"
    F = fichas(k)
    # cadena ondulada: la cabeza al frente y arriba
    pts = []
    for i in range(18):
        t = i * 3.6
        pts.append(np.array([-22 + t * 0.95 + 0, 9 + 4.5 * math.sin(t * 0.22 + 0.6) - t * 0.03, 6 * math.sin(t * 0.16)]))
    cosas = []

    def pon(n, a, b, abre=0):
        d = (a - b) / np.linalg.norm(a - b)
        yaw, pit = math.degrees(math.atan2(-d[0], -d[2])), math.degrees(math.asin(d[1]))
        return yaw, pit

    for i in range(1, 15):
        a, b = pts[i], pts[i + 1]
        yaw, pit = pon("", a, b)
        cosas.append(_sola(k, F, "DragonPata" if i in (3, 10) else "DragonCuerpo", en=(a + b) / 2, rot=[pit, yaw, 0]))
    yaw, pit = pon("", pts[0], pts[1])
    cab = pts[1] + (pts[0] - pts[1]) * 0.3
    cosas.append(_sola(k, F, "DragonCabeza", en=cab, rot=[pit + 8, yaw, 0]))
    cosas.append(_sola(k, F, "DragonQuijada", en=cab, rot=[pit - 22, yaw, 0]))
    yaw, pit = pon("", pts[15], pts[16])
    cosas.append(_sola(k, F, "DragonCola", en=pts[15], rot=[pit, yaw, 0]))
    foto_escena(k, cosas, [-16, 16, -62], [6, 8, 0], monos=((-24, -10),), negro=True)


# ═════════════ 2. PoderSegador (3 cubitos = 1 stud) ═════════════
HOMBRO_SEGADOR = (18, 42, 0)  # cubitos: (6, 14, 0) studs


def segador():
    P = Pz((-28, -3, -16), (28, 72, 20), 11)
    g = P.g(2)
    x, y, z = g
    ax, az = np.abs(x), np.abs(z)
    G = [ax, y, z]
    y4 = (np.floor(y / 4) + 0.5) * 4  # el talle cambia en escalones altos
    # túnica: ancha arriba, se afila y se ladea hacia abajo como humo
    cx = np.round(7 * np.sin(np.clip(40 - y4, 0, 44) / 40 * 2.9) / 2) * 2
    cz = np.round(np.clip(40 - y4, 0, 99) * 0.14 / 2) * 2
    xr, zr = x - cx, z - cz
    w = np.where(y4 < 28, 2.5 + y4 * 0.32, 11.5 + (y4 - 28) * 0.2)
    d = np.where(y4 < 28, 2.5 + y4 * 0.18, 7.6)
    cuerpo = (np.abs(xr) <= w) & (np.abs(zr) <= d) & (np.abs(xr) / w + np.abs(zr) / d <= 1.6) & (y >= -2) & (y < 46)
    gajo = np.floor((np.arctan2(zr, xr) + np.pi) / (2 * np.pi) * 10).astype(int) % 10
    largo = np.array([0, 12, 4, 18, 0, 8, 22, 2, 14, 6])[gajo]
    P.pon(cuerpo & ((y >= largo) | ((np.abs(xr) < w * 0.5) & (np.abs(zr) < d * 0.6))), "noche")
    P.pinta(y < largo + 2, "magenta", -1)
    P.pinta((y < largo + 2) & (largo >= 8), "luzMag")
    for ex, ey, ez in [(-2, 2, -6), (12, 8, -4), (10, 1, 8), (-6, 10, 8)]:  # jirones sueltos
        P.pon(caja(g, (ex, ey, ez), (ex + 2, ey + 4, ez + 2)), "magenta", -2)
    # capa: hombros caídos y tiras que cuelgan cada vez más largas hacia afuera
    pico = np.array([4, 12, 6, 16, 9, 24, 15])[np.clip(np.floor(ax / 4).astype(int), 0, 6)] + np.where(x < 0, 0, 3) * (ax > 8)
    capa = (ax < 26) & (az < 10 - ax * 0.12) & (y < 49 - ax * 0.4) & (y >= 41 - pico) & ~cuerpo
    capa = np.broadcast_to(capa, P.L.m.shape)
    P.pon(capa, "noche", 1.5)
    P.pon(P.orilla(capa, 1, -1) & (y < 40), "magenta", 0)
    P.pinta(P.orilla(capa, 1, -1) & (y < 26), "luzMag")
    # capucha con pico y hueco
    P.pon(bola([x, y4, z], (0, 52, 0), (12, 11, 11)) & (y >= 44), "noche", 1)
    P.pon(cap(g, (0, 58, 2), (0, 68, 8), 6.5, 3.5) | cap(g, (0, 68, 8), (0, 62, 17), 3.5, 1.2), "noche", 1)
    hueco = bola([x, y4, z], (0, 51, -9), (7, 7.5, 8))
    hh = np.broadcast_to(hueco, P.L.m.shape)
    P.pinta((correr(hh, 0, 2) | correr(hh, 0, -2) | correr(hh, 1, 2) | correr(hh, 1, -2)) & ~hh & (z < -6) & (y < 58), "magenta", 1, de="noche")
    P.quita(hueco)
    P.pinta(bola(g, (0, 51, -9), (9, 9.5, 10)), tono=-4, de="noche")
    P.pon(caja(G, (2, 48, -4), (6, 50, -2)) | caja(G, (4, 50, -4), (6, 52, -2)), "luzMag")
    # sello del pecho
    x1, y1, z1 = P.g(1)
    dd = np.maximum(np.abs(x1), np.abs(y1 - 34))  # cuadros, que cuestan poco
    P.pinta(P.piel((2,)) & (z1 < 0) & (((dd <= 5) & (dd > 4)) | (dd <= 1) | ((np.abs(x1) <= 1) & (y1 < 28) & (y1 > 22))), "luzMag", de="noche")
    return P


def segador_brazo():
    P = Pz((-10, -16, -30), (10, 10, 6), 12)
    g = P.g(2)
    x, y, z = g
    rr = 4.2 + np.clip(-z, 0, 18) * 0.2
    P.pon((octa(x, y, 1.0) <= rr) & (z >= -18) & (z < 4), "noche", 1)
    P.pon(caja(g, (-6, -14, -18), (6, -2, -4)) & (y >= -5 - np.array([9, 4, 7, 2, 8, 5, 1])[np.clip(((z + 18) // 2).astype(int), 0, 6)]), "noche", 0)
    P.quita((octa(x, y, 1.0) <= rr - 2) & (z < -14))
    x1, y1, z1 = P.g(1)
    P.pinta((z1 < -17) & (y1 > -6), "magenta", 0, de="noche")
    P.pinta(P.orilla(P.s, 1, -1) & (y1 < -4), "magenta", 0, de="noche")
    P.pinta(P.orilla(P.s, 1, -1) & (y1 < -9), "luzMag")
    g1 = P.g(1)
    for sx in (-3, 1):  # dos huesos
        P.pon(caja(g1, (sx, -1, -22), (sx + 2, 1, -13)), "hueso", -1)
    P.pon(caja(g1, (-4, -2, -22), (4, 2, -20)), "hueso", 0)
    # puño que agarra un palo vertical
    P.pon(caja(g1, (-4, -4, -28), (4, 4, -21)), "hueso", 1)
    P.quita(caja(g1, (-1, -9, -25), (1, 9, -23)))
    P.quita(caja(g1, (-4, -4, -28), (-3, 4, -27)) | caja(g1, (3, -4, -28), (4, 4, -27)))
    P.pinta((z1 < -23) & ((y1 + 4) % 2 < 1) & (y1 > -4), mas=-3, de="hueso")
    P.pon(caja(g1, (-6, -1, -27), (-4, 2, -22)), "hueso", 0)  # pulgar
    P.pon(caja(g1, (-4, 4, -27), (4, 5, -24)) & ((x1 + 4) % 2 < 1), "hueso", 2)  # nudillos
    return P


def luna_negra():
    P = Pz((-20, -25, -4), (20, 25, 4), 13)
    x, y, z = P.g(2)
    x1, y1, z1 = P.g(1)
    fuera = np.hypot(x - 5, y)
    dentro = np.hypot(x - 15, y - 1.5)
    luna = (fuera <= 24) & (dentro > 21)
    grueso = np.where(fuera > 21.5, 1, np.where((fuera > 19) | (dentro < 24), 2, 3))
    P.pon(luna & (np.abs(z1) < grueso), "lunaP")
    P.pinta(dentro < 23.5, "luzLuna")
    # cráteres por las dos caras
    cara = P.piel((2,))
    for cx, cy, r in [(-12, 6, 4.2), (-9, -9, 3.0), (-15, -3, 1.8), (-5, 16, 2.4), (-13, 14, 1.4), (-3, -17, 2.0), (-16, 4, 1.2), (-8, 0, 1.3)]:
        dc = np.hypot(x1 - cx, y1 - cy)
        P.pinta(cara & (dc <= r + 1) & (dc > r), mas=2.5, de="lunaP")
        P.pinta(cara & (dc <= r), mas=-2.5, de="lunaP")
        if r > 2.5:
            P.quita(cara & (dc <= r - 1) & (np.abs(z1) > 2))
    P.pinta(fuera > 22.5, mas=1.5, de="lunaP")
    return P


def poder_segador():
    ps = [("Segador", segador(), 3, False), ("SegadorBrazo", segador_brazo(), 3, False), ("LunaNegra", luna_negra(), 3, False)]
    return armar("PoderSegador", ps, dict(SegadorBrazo=600))


def escena_segador():
    k = "PoderSegador"
    F = fichas(k)
    h = [c / 3 for c in HOMBRO_SEGADOR]
    cosas = [_sola(k, F, "Segador"), _sola(k, F, "SegadorBrazo", en=h, rot=[18, -14, 0]), _sola(k, F, "LunaNegra", en=(-15, 15, 6), rot=[0, 0, -14])]
    palo = [dict(g="caja", t=[.5, 16, .5], en=[h[0] + 1.6, h[1] + 4.2, h[2] - 7.4], rot=[18, -14, 0], c="#2a1a40")]
    foto_escena(k, cosas, [-10, 12, -62], [-3, 11, 0], monos=((9, -9),), extra=palo, negro=True)


# ═════════════ 3. PoderAlas (4 cubitos = 1 stud; AlaLuz 3) ═════════════
HOMBRO_AVE = (5, 2, -3)  # cubitos desde el centro del cuerpo: (1.25, 0.5, −0.75) studs; el izquierdo en −x
BRAZO_ALA = [(0, -2), (12, -8), (26, -6), (42, 4)]  # orilla de adelante del ala (x, z)


def _orilla_ala(x):
    xs, zs = zip(*BRAZO_ALA)
    return np.interp(x, xs, zs)


def ala(sem, fuego=False):
    """Ala derecha: gozne en el hombro (origen), abierta hacia +X, plumas hacia atrás (+Z)."""
    P = Pz((-4, -4, -12), (56, 10, 48), sem)
    g = P.g(2)
    x, y, z = g
    sube = np.floor(np.clip(x, 0, 99) / 14)  # el ala sube un poco hacia la punta
    yy = y - sube
    zle = np.round(_orilla_ala(x) / 2) * 2
    dz = z - zle
    # plumas anchas: (x0, ancho, largo, cuánto se abre)
    if fuego:
        plumas = [(2, 6, 20, 0), (8, 6, 28, .05), (14, 6, 22, .1), (20, 6, 32, .15), (26, 6, 26, .22), (32, 6, 34, .3), (38, 4, 26, .4)]
    else:
        plumas = [(2, 6, 21, 0), (8, 6, 23, 0), (14, 6, 24, .05), (20, 6, 26, .1), (26, 6, 29, .18), (32, 6, 32, .26), (38, 4, 29, .36)]
    for i, (x0, w, l, ab) in enumerate(plumas):
        onda = np.round(np.sin(dz * 0.22 + i * 1.7) * 0.9) * 2 if fuego else 0
        xs = x - np.round(ab * dz / 2) * 2 - onda
        punta = np.clip((l - dz) / (l * 0.6) + 0.1, 0.34, 1) if fuego else np.clip((l - dz) / 4 + 0.5, 0, 1)
        si = (np.abs(xs - (x0 + w / 2)) < w / 2 * punta + 0.1) & (dz >= 2) & (dz < l) & (yy >= -1 + i % 2) & (yy < 1 + i % 2)
        f = dz / l
        if fuego:
            P.pon(si, "amar", 0)
            P.pinta(si & (f >= 0.3), "naranjaF", 0)
            P.pinta(si & (f >= 0.6), "rojo", 1)
            P.pinta(si & (f >= 0.86), "rojo", -1.5)
        else:
            P.pon(si, "turq", 1.5 * (i % 2) - 0.5)
            P.pinta(si & (dz >= l - 8), "lapis", 0)
            P.pinta(si & (dz >= l - 8) & (dz < l - 6), "oro", 1)
            if i >= 3:
                P.pinta(si & (dz >= l - 2), "luzOjo")
    # cobertoras en ondas y brazo gordo al frente
    onda2 = 10 - (np.floor((x + 3) / 6) % 2) * 2 - np.clip(x - 30, 0, 99) * 0.2
    P.pon((dz >= 0) & (dz < onda2) & (x >= 0) & (x < 42) & (yy >= 1) & (yy < 3), "naranjaF" if fuego else "oro", 0)
    P.pon((dz >= 0) & (dz < 4) & (x >= 0) & (x < 44) & (yy >= 0) & (yy < 4), "amar" if fuego else "oro", 1.5)
    P.pon(caja(g, (24, 0, -8), (30, 6, -2)), "amar" if fuego else "oro", 2)  # muñeca
    P.pon(caja(g, (-3, -2, -5), (3, 4, 3)), "amar" if fuego else "oro", 0)  # hombro
    x1, y1, z1 = P.g(1)
    d1 = z1 - _orilla_ala(x1)
    if fuego:
        P.pinta((d1 < 3) & (x1 > 3), "luzFuego", de="amar")
    else:
        P.pinta((d1 > 4) & (d1 < 5.5) & (y1 > 1), mas=-2, de="oro")
        P.pinta(caja(g, (26, 4, -6), (28, 6, -4)), "luzOjo")
    return P


def cola_plumas(P, g, z0, mats):
    x, y, z = g
    for i, (cx, l, ab) in enumerate([(0, 17, 0), (-5, 13, -.4), (5, 13, .4)]):
        dz = z - z0
        xs = x - np.round(ab * dz / 2) * 2
        si = (np.abs(xs - cx) < 3.1 * np.clip((l - dz) / 4 + 0.5, 0, 1)) & (dz >= 0) & (dz < l) & (y >= -1 - (i > 0)) & (y < 1 - (i > 0))
        P.pon(si, mats[0], i % 2)
        P.pinta(si & (dz > l * 0.45) & (dz < l * 0.62), mats[3])
        P.pinta(si & (dz > l * 0.78), mats[1])
        P.pinta(si & (dz > l - 2), mats[2])


def halcon_cuerpo():
    P = Pz((-12, -10, -22), (12, 12, 28), 31)
    g = P.g(2)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    P.pon(bola(g, (0, 0, 1), (6, 5.6, 11)), "oro")
    P.pinta((y > 0.5) & (z > -6), "turq", 0)  # lomo
    P.pon(bola(g, (0, 3, -11), (5.4, 5.4, 6)), "hueso", 1)  # cabeza
    P.pinta((y > 6) | ((y > 4) & (z > -10)), "turq", 1, de="hueso")  # tocado
    P.pon(caja(G, (0, 1, -20), (2, 6, -15)), "oro", 1)  # pico
    P.pon(caja(G, (0, -2, -22), (2, 3, -19)), "lapis", -1)
    P.pinta(caja(G, (2, 3, -16), (6, 5, -12)), "luzOjo")
    P.pinta(caja(G, (3, -1, -15), (6, 3, -13)), "lapis", 0, de="hueso")  # lágrima
    P.pinta((z >= -8) & (z < -6), "lapis", 0)  # collar
    P.pinta((z >= -6) & (z < -4), "oro", 2)
    cola_plumas(P, g, 8, ("turq", "oro", "luzOjo", "lapis"))
    for sx in (-4, 2):  # garras recogidas
        P.pon(caja(g, (sx, -8, 2), (sx + 2, -4, 8)), "oro", -2)
        P.pon(caja(g, (sx, -8, -1), (sx + 2, -6, 2)), "lapis", -1)
    x1, y1, z1 = P.g(1)
    P.pinta((z1 % 4 < 1) & (y1 < 0) & (z1 > -4), mas=-2, de="oro")
    escamas(P, de="turq")
    return P


def ave_cuerpo():
    P = Pz((-14, -12, -22), (14, 16, 34), 32)
    g = P.g(2)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    P.pon(bola(g, (0, 0, 0), (5.6, 5.4, 10)), "naranjaF")
    P.pinta(y < -1, "amar", 0)
    P.pinta((y > 2) & (z > -4), "rojo", 1)
    P.pon(bola(g, (0, 3, -11), (5, 5, 5.6)), "naranjaF", 1)
    P.pinta((y < 2) & (z < -6), "amar", 1, de="naranjaF")
    P.pon(caja(G, (0, 1, -20), (2, 5, -15)), "amar", 2)  # pico
    P.pon(caja(G, (0, -1, -22), (2, 3, -19)), "amar", 0)
    P.pinta(caja(G, (2, 3, -16), (6, 5, -12)), "luzFuego")
    # cresta y cola de lenguas gordas
    for b, p, r, m, t in [((0, 6, -12), (0, 15, 2), 3.2, "rojo", 1), ((0, 2, 6), (0, 8, 32), 5.0, "rojo", 0), ((0, -2, 6), (0, -8, 24), 4.0, "naranjaF", 0)]:
        P.pon(llama(g, b, p, r, plano=(0, 2.1)), m, t, libre=True)
    for b, p, r, m in [((3, 0, 6), (11, 3, 27), 3.8, "naranjaF"), ((2, -1, 6), (6, -3, 18), 3.0, "amar")]:
        P.pon(llama(G, b, p, r), m, 0, libre=True)
    x1, y1, z1 = P.g(1)
    P.pinta((z1 > 14) & (z1 < 22), "naranjaF", 1, de="rojo")
    P.pinta(P.piel() & (z1 > 25), "luzFuego")
    P.pinta(P.piel() & (y1 > 12), "luzFuego")
    P.pinta(P.piel() & (y1 < -3.5) & (z1 > -8) & (z1 < 6), "luzFuego")  # brasa del pecho
    return P


def ala_luz():
    """Ala de hojas de espada: gozne en la raíz, sube y se abre hacia +X; plana de cara a ±Z."""
    P = Pz((-6, -14, -4), (36, 46, 4), 33)
    x, y, z = P.g(2)
    x1, y1, z1 = P.g(1)
    brazo = [(0, 0), (8, 10), (13, 20)]
    P.pon(tubo([x, y, 0 * x], [(a, b, 0) for a, b in brazo], 3.2, 2.4) & (np.abs(z1) < 3), "oro", 0)
    # (dónde nace en el brazo, ángulo, largo, ancho)
    hojas = [(1.0, 64, 25, 6.2), (.84, 46, 28, 6.2), (.66, 28, 27, 6.0), (.48, 10, 24, 5.6), (.3, -10, 19, 5.0), (.12, -32, 14, 4.4)]
    for i, (t, ang, l, w) in enumerate(hojas):
        ox, oy = np.interp(t * 2, [0, 1, 2], [p[0] for p in brazo]), np.interp(t * 2, [0, 1, 2], [p[1] for p in brazo])
        c, sn = math.cos(math.radians(ang)), math.sin(math.radians(ang))
        u, v = (x - ox) * c + (y - oy) * sn, -(x - ox) * sn + (y - oy) * c
        si = (u >= 1) & (u < l) & (np.abs(v) <= w / 2 * np.clip((l - u) / 7 + 0.15, 0, 1)) & (z1 >= -2 + i % 2 * 2) & (z1 < i % 2 * 2)
        P.pon(si, "acero", 0)
        P.pinta(si & (v < -0.5), mas=-1.2)
        P.pinta(si & (v >= -0.5), mas=1.5)  # media hoja en sombra: se lee el filo del centro
        P.pinta(si & (u >= l - 4), "luzAla")
        P.pon((u >= 1) & (u < 4) & (np.abs(v) <= w / 2 + 2) & (np.abs(z1) < 2), "oro", 1)  # guarda
    P.pon((np.maximum(np.abs(x), np.abs(y)) <= 4) & (np.abs(z1) < 3), "oro", 1)  # broche
    P.pinta((np.maximum(np.abs(x), np.abs(y)) <= 2), "luzAla")
    return P


def poder_alas():
    ah, af, al = ala(34), ala(35, True), ala_luz()
    ps = [("HalconCuerpo", halcon_cuerpo(), 4, False), ("HalconAlaD", ah, 4, False), ("HalconAlaI", ah, 4, True),
          ("AveCuerpo", ave_cuerpo(), 4, False), ("AveAlaD", af, 4, False), ("AveAlaI", af, 4, True),
          ("AlaLuzD", al, 3, False), ("AlaLuzI", al, 3, True)]
    return armar("PoderAlas", ps, dict(HalconCuerpo=800, AveCuerpo=800))


def escena_alas():
    k = "PoderAlas"
    F = fichas(k)
    h = [c / 4 for c in HOMBRO_AVE]
    cosas = []
    for n, en, yaw, cae, bate in (("Halcon", (-22, 13, 2), 20, -42, 14), ("Ave", (22, 14, 4), -25, -48, -10)):
        Rm = matriz((cae, yaw, 0))
        cosas.append(_sola(k, F, n + "Cuerpo", en=en, rot=[cae, yaw, 0]))
        for lado, sx in (("D", 1), ("I", -1)):
            p = np.array(en) + Rm @ np.array([sx * h[0], h[1], h[2]])
            cosas.append(_sola(k, F, f"{n}Ala{lado}", en=p, rot=[cae, yaw, sx * bate]))
    cosas += [_sola(k, F, "AlaLuzD", en=(0.6, 3.6, -11.4)), _sola(k, F, "AlaLuzI", en=(-0.6, 3.6, -11.4))]
    foto_escena(k, cosas, [-4, 12, -64], [0, 9, 0], monos=((0, -12),), negro=True)


# ═════════════ 4. PoderColoso (4 cubitos = 1 stud) ═════════════
def hiladas(C, lados, alto=8, largo=12):
    """Juntas de bloques en las caras: hiladas cuatrapeadas."""
    for lado in lados:
        W, H = C.tam(lado)
        for k, v in enumerate(range(alto, H, alto)):
            C.junta(lado, [(0, v), (W - 1, v)])
        for k, v in enumerate(range(0, H, alto)):
            for u in range(largo // 2 * (k % 2) + largo // 2, W - 2, largo):
                C.junta(lado, [(u, v + 1), (u, min(H - 1, v + alto - 1))], hondo=-2, claro=0)


def glifo(n, cual, g=2):
    """Glifos inventados de líneas rectas, en una hoja de n×n."""
    M = np.zeros((n, n), bool)
    if cual == 0:
        espiral(M, 0, 0, n, g)
    elif cual == 1:
        cuadros(M, 0, 0, n, g)
    elif cual == 2:  # peine
        rect(M, 0, 0, n, g)
        for u in range(0, n, 2 * g):
            rect(M, u, 0, g, n - g)
        rect(M, 0, n - g, g, g)
    elif cual == 3:  # escalera
        k = n // 3
        trazo(M, [(0, n - g), (k, n - g), (k, n - k - g), (2 * k, n - k - g), (2 * k, 0), (n - g, 0)], g)
        rect(M, 0, 0, g, g)
    elif cual == 4:  # ojo
        marco(M, 0, n // 4, n, n // 2, g)
        rect(M, n // 2 - g // 2, 0, g, n)
    else:  # espiral al revés con punto
        espiral(M, 0, 0, n, g, giro=2, espejo=True)
    return M


def pega(M, G, u, v):
    M[v:v + G.shape[0], u:u + G.shape[1]] |= G[:M.shape[0] - v, :M.shape[1] - u]
    return M


def puno_coloso():
    P = Pz((-22, -20, -27), (24, 20, 28), 41)
    g = P.g(1)
    x, y, z = g
    mano = P.bloque((-18, -14, -8), (18, 14, 9), "roca", 0, pica=3, sem=1)
    frente = [-20, -22, -21, -18]
    for i in range(4):
        x0, zf = -18 + i * 9, frente[i]
        P.bloque((x0, -3, zf), (x0 + 8, 14, -8), "roca", (i % 2) * 0.6)
        P.bloque((x0, -14, zf + 3), (x0 + 8, -3, -8), "roca", -0.6 + (i % 2) * 0.6)
        P.pon(caja(g, (x0 + 1, 14, zf + 1), (x0 + 7, 16, zf + 8)), "oro", 1)  # nudillera
        if i < 3:
            P.pon(caja(g, (x0 + 8, -12, zf + 5), (x0 + 9, 12, -8)), "luzTurq")  # luz entre los dedos
    P.pon(caja(g, (-18, -4, -19), (17, -3, -8)), "rocaO", -2)
    pulgar = P.bloque((-3, -16, -25), (19, -7, -17), "roca", 1, bisel=1)
    pulgar.junta("frente", [(14, 0), (14, 8)])
    P.pon(caja(g, (15, -16, -26), (19, -9, -25)), "oro", 0)  # uña
    # muñeca rota con corazón de luz y muñequera de oro
    mu = P.bloque((-13, -11, 9), (13, 11, 24), "rocaO", 1, pica=5, sem=5)
    M = mu.hoja("atras")
    marco(M, 6, 5, 14, 12, 2)
    rect(M, 11, 9, 4, 4)
    P.estampa(mu, "atras", M)
    banda = P.bloque((-18, -15, 11), (18, 15, 19), "oro", 0, bisel=1)
    for lado in ("arriba", "abajo", "der", "izq"):
        W, H = banda.tam(lado)
        M = banda.hoja(lado)
        for u in range(3, W - 6, 9):
            pega(M, glifo(4, 1, 1), u, 2)
        P.estampa(banda, lado, M)
        banda.junta(lado, [(0, 1), (W - 1, 1)], hondo=-2)
        banda.junta(lado, [(0, H - 2), (W - 1, H - 2)], hondo=-2)
    # dorso: greca encendida y juntas
    M = mano.hoja("arriba")
    pega(M, glifo(13, 0, 2), 11, 2)
    rect(M, 2, 7, 6, 2), rect(M, 28, 7, 6, 2)
    P.estampa(mano, "arriba", M)
    for lado in ("der", "izq"):
        M = mano.hoja(lado)
        pega(M, glifo(9, 1, 2), 4, 9)
        P.estampa(mano, lado, M)
    mano.grieta("arriba", 3, 2, 1, 0.4, 14, 3)
    mano.grieta("abajo", 20, 3, -1, 0.5, 16, 4)
    hiladas(mano, ("abajo",), 8, 12)
    return P


def cabeza_coloso():
    P = Pz((-40, -4, -24), (40, 66, 18), 42)
    g = P.g(1)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    # hombros disparejos que asoman
    hi = P.bloque((-38, -3, -10), (-14, 27, 14), "roca", 0, pica=5, sem=1)
    hd = P.bloque((14, -3, -12), (37, 20, 13), "roca", -0.5, pica=6, sem=2)
    P.quita(caja(g, (-38, 20, -10), (-31, 27, 14)) | caja(g, (30, 13, -12), (37, 20, 13)))
    pecho = P.bloque((-16, -3, -12), (16, 20, 13), "rocaO", 1)
    hiladas(hi, ("frente", "atras", "izq"), 8, 12)
    hiladas(hd, ("frente", "atras", "der"), 8, 12)
    P.pon(caja(g, (-32, 27, -12), (-16, 30, 15)), "oro", 0)  # hombrera
    P.pon(caja(g, (-33, 20, -12), (-30, 27, 15)), "oro", 1)
    M = hi.hoja("frente")
    pega(M, glifo(13, 0, 3), 5, 10)
    P.estampa(hi, "frente", M)
    M = hd.hoja("frente")
    pega(M, glifo(11, 3, 3), 5, 6)
    P.estampa(hd, "frente", M)
    # cabeza: quijada ancha, frente angosta
    cab = P.bloque((-16, 18, -16), (16, 56, 14), "roca", 0.5, pica=4, sem=3)
    P.pon(caja(g, (-18, 18, -15), (18, 34, 12)) & (ax <= 18 - np.clip(y - 28, 0, 9) * 0.34), "roca", 0)  # quijada
    hiladas(cab, ("atras", "der", "izq"), 10, 14)
    # ceño: dos losas que bajan hacia el centro
    P.pon(caja(G, (0, 40, -21), (18, 52, -14)) & (y >= 47 - np.floor(ax / 3) * -1 - 6 + np.floor(ax / 4) * 0) & (y >= 41 + np.floor(ax / 4) * 1.0) & (y < 49 + np.floor(ax / 4) * 1.0), "roca", 1.5)
    P.quita(caja(G, (3, 36, -16), (14, 42, -13)))  # cuencas
    P.pon(caja(G, (4, 37, -14), (13, 40, -13)) & (y < 40 - (ax < 7)), "luzTurq")
    P.pinta(caja(G, (2, 35, -14), (15, 43, -12)), tono=-3, de=("roca",))
    # nariz, boca dura y mentón
    P.pon(caja(G, (0, 29, -21), (3, 42, -16)) | caja(G, (0, 29, -22), (5, 34, -16)), "roca", 1.5)
    P.quita(caja(G, (0, 24, -16), (10, 26, -14)) | caja(G, (8, 22, -16), (11, 25, -14)))
    P.pinta(caja(G, (0, 22, -15), (12, 27, -13)), tono=-4, de=("roca",))
    P.pon(caja(G, (0, 17, -20), (9, 22, -16)), "roca", 1)
    P.pon(caja(G, (11, 28, -17), (13, 35, -16)) | caja(G, (14, 30, -17), (16, 34, -16)), "luzTurq")  # marcas de la mejilla
    # tocado de oro con cresta y orejeras
    P.pon(caja(G, (0, 52, -19), (19, 57, 16)), "oro", 0)
    P.pon(caja(G, (0, 57, -15), (14, 61, 13)) | caja(G, (0, 61, -10), (9, 64, 9)), "roca", 0)
    P.pon(caja(G, (0, 50, -22), (5, 66, -17)) & (ax < 5 - np.clip(y - 60, 0, 9) * 0.6), "oro", 1.5)
    P.pon(caja(G, (0, 54, -23), (2, 58, -22)), "luzTurq")
    P.pon(caja(G, (16, 30, -6), (22, 52, 8)), "roca", -0.5)
    P.pon(caja(G, (17, 26, -4), (22, 30, 4)), "oro", 0)
    P.pinta(caja(G, (0, 52, -19), (19, 53, 16)) | caja(G, (0, 56, -19), (19, 57, 16)), mas=-2, de="oro")
    x1 = x
    P.pinta((np.floor((ax + 2) / 5) % 2 == 0) & (y >= 53) & (y < 56) & (z < -17), "luzTurq", de="oro")
    # desgaste: grietas, musgo y escombro
    cab.grieta("frente", 24, 2, 0.5, 1, 22, 5)
    cab.grieta("der", 6, 4, 0.4, 1, 20, 6)
    for (a, b, c), t in [((-28, 0, -20), 6), ((22, 0, -19), 4), ((31, 0, -17), 3)]:
        P.bloque((a, -2, b + c), (a + t + 1, t, c + t), "roca", -1)
    return P


def monolito(ancho, alto, sem, glifos, corte):
    P = Pz((-ancho // 2 - 4, -3, -7), (ancho // 2 + 4, alto + 2, 7), sem)
    g = P.g(1)
    x, y, z = g
    w = ancho // 2
    P.bloque((-w - 2, -3, -5), (w + 2, 4, 5), "rocaO", 0, pica=3, sem=sem)  # zócalo
    C = P.bloque((-w, 4, -3), (w, alto, 3), "roca", 0, pica=4, sem=sem + 1)
    if corte > 0:  # punta rota en diagonal de escalones
        P.quita((y > alto - 2 - np.floor((x + w) / 4) * corte))
    else:  # remate en escalera
        P.quita((y > alto - 4) & (np.abs(x) > w - 3) | (y > alto - 8) & (x > w - 6))
    b0 = alto - 16
    P.pon(caja(g, (-w - 1, b0, -4), (w + 1, b0 + 4, 4)), "oro", 0)
    n = ancho - 8
    for lado, orden in (("frente", glifos), ("atras", glifos[::-1])):
        M = C.hoja(lado)
        v = 13
        for q in orden:
            if v + n > alto - 5:
                break
            pega(M, glifo(n, q, 2), 4, v)
            v += n + 2
        P.estampa(C, lado, M, sobre=("roca",))
    hiladas(C, ("der", "izq"), 8, 99)
    C.grieta("frente", 2, 6, 1, 0.3, 8, sem)
    return P


def piedra_runa():
    P = Pz((-9, -9, -9), (9, 9, 9), 45)
    C = P.bloque((-8, -8, -8), (8, 8, 8), "roca", 0, bisel=2, pica=3, sem=2)
    for i, lado in enumerate(("frente", "atras", "der", "izq", "arriba", "abajo")):
        M = C.hoja(lado)
        pega(M, glifo(8, i, 2), 4, 4)
        P.estampa(C, lado, M)
    return P


def poder_coloso():
    ps = [("PunoColoso", puno_coloso(), 4, False), ("CabezaColoso", cabeza_coloso(), 4, False), ("MonolitoA", monolito(20, 48, 43, [0, 4, 1, 3], 2), 4, False),
          ("MonolitoB", monolito(16, 36, 44, [5, 2, 1], 0), 4, False), ("PiedraRuna", piedra_runa(), 16 / 3, False)]
    return armar("PoderColoso", ps, dict(MonolitoA=600, MonolitoB=500, PiedraRuna=300))


def escena_coloso():
    k = "PoderColoso"
    F = fichas(k)
    cosas = [_sola(k, F, "CabezaColoso", en=(2, 0, 6)), _sola(k, F, "PunoColoso", en=(-17, 7, -4), rot=[-20, 25, 8]), _sola(k, F, "MonolitoA", en=(21, 0, 0), giro=-20),
             _sola(k, F, "MonolitoB", en=(28, 0, -6), giro=25), _sola(k, F, "PiedraRuna", en=(-8, 4, -14), rot=[20, 30, 10]), _sola(k, F, "PiedraRuna", en=(13, 2.5, -13), rot=[-10, 60, 30])]
    foto_escena(k, cosas, [-8, 14, -62], [4, 7, 0], monos=((-2, -16),), negro=True)


# ═════════════ 5. PoderFaraon (máscara 3, mano 4, calavera y escarabajo 6 cubitos por stud) ═════════════
def mascara_faraon():
    P = Pz((-27, -4, -17), (27, 60, 13), 51)
    g = P.g(1)
    x, y, z = g
    # la grieta: a la derecha de ella todo se corre 2 afuera y 2 abajo
    corte = np.select([y < 9, y < 19, y < 30, y < 41, y < 49], [-3, -7, -2, -6, -1], -5) + 0 * x
    der = x > corte
    xw, yw = np.where(der, x - 2, x), np.where(der, y + 2, y)
    ax = np.abs(xw)
    G = [ax, yw, z + 0 * x]
    zz = G[2]
    # tocado: ancho arriba, alas a los lados y dos caídas junto a la cara
    yb = np.floor(yw / 3) * 3 + 1.5  # el contorno cambia con las franjas
    ancho = np.select([yb < 6, yb < 30, yb < 44], [17, 17 + (yb - 6) * 0.25, 23 - (yb - 30) * 0.25], 19.5 - (yb - 44) * 0.75)
    ancho = np.round(ancho)
    toc = (ax <= ancho) & (yw >= 0) & (yw < 56) & (zz >= -8) & (zz < 9 - np.floor(np.clip(yw - 45, 0, 99) / 3) * 1.5) & ~((ax < 10) & (yw < 13))
    P.pon(toc, "lapis", 0)
    P.pinta((np.floor(yw / 3) % 2 == 0), "oro", 0, de="lapis")
    P.pon(caja(G, (0, 42, -10), (15, 46, -8)), "oro", 1.5)  # cinta de la frente
    # cara de oro
    cara = caja(G, (0, 12, -12), (11, 42, -6)) & (ax <= 11 - np.clip(20 - yw, 0, 9) * 0.7) & (ax + np.clip(yw - 38, 0, 9) <= 12)
    P.pon(cara, "oro", 0.5)
    P.pon(caja(G, (0, 25, -15), (2, 34, -12)) | caja(G, (0, 24, -14), (3, 27, -12)), "oro", 1.5)  # nariz
    P.pon(caja(G, (0, 19, -13), (5, 21, -12)), "oro", -2)  # boca
    P.pinta(caja(G, (0, 21, -12), (4, 22, -11)), mas=-2.5)
    P.pon(caja(G, (11, 26, -9), (13, 34, -5)), "oro", -1)  # orejas
    P.pinta(caja(G, (2, 31, -12), (12, 38, -11)), "lapis", -1, de="oro")  # pintura del ojo
    P.pinta(caja(G, (11, 33, -13), (16, 36, -7)), "lapis", -1, de=("oro", "lapis"))
    P.pinta(caja(G, (3, 33, -12), (10, 36, -11)) & (ax + (yw - 33) * 0 < 10), "luzFar")
    P.pinta(caja(G, (2, 39, -12), (12, 41, -11)), "lapis", 0, de="oro")  # ceja
    # barba trenzada
    P.pon(caja(G, (0, 0, -12), (3, 13, -8)) | caja(G, (0, 0, -14), (4, 4, -8)), "lapis", 0)
    P.pinta((np.floor(yw / 2) % 2 == 0) & (yw < 12) & (ax < 4) & (zz < -7), "oro", 0, de="lapis")
    # joya de la frente: rombo escalonado con gema (inventada)
    P.pon(caja(G, (0, 41, -13), (2, 51, -10)) | caja(G, (0, 43, -13), (4, 49, -10)), "oro", 1.5)
    P.pinta(caja(G, (0, 45, -14), (1, 47, -12)), "luzFar")
    # cuello y collar ancho en la base
    P.pon(caja(G, (0, 2, -7), (8, 14, 5)), "oro", -1.5)
    col = caja(G, (0, 0, -11), (19, 9, 7)) & (ax <= 19 - np.clip(yw - 4, 0, 9)) & (zz >= -11 + np.clip(ax - 12, 0, 9) * 0.6)
    P.pon(col, "oro", 0, libre=True)
    P.pinta(col & (np.floor(yw / 2) % 3 == 1), "turq", 0, de="oro")
    P.pinta(col & (np.floor(yw / 2) % 3 == 2) & (yw < 6), "lapis", 0, de="oro")
    # la grieta de luz, hundida
    raja = (x > corte) & (x <= corte + 2) | (np.broadcast_to(der, P.L.m.shape) != correr(np.broadcast_to(der, P.L.m.shape), 1, -1))
    raja = np.broadcast_to(raja, P.L.m.shape) & P.s
    orilla = raja & P.piel()
    P.L.m[raja] = NUM["luzFar"]
    P.quita(orilla)
    # desgaste
    x1 = x
    P.pinta((ruido(P, 6, 3) > 0.62) & (yw > 4), mas=-1.5, de=("oro", "lapis"))
    return P


def ruido(P, celda, sem):
    from taller import ruido3
    return ruido3(P.L.m.shape, celda, sem)


def mano_momia():
    P = Pz((-22, -3, -20), (22, 44, 12), 52)
    g = P.g(1)
    x, y, z = g
    zc = np.round(-np.clip(y, 0, 99) * 0.16) + 0 * x  # se inclina hacia el frente
    R = [x + 0 * zc, y + 0 * zc, z - zc]
    P.pon(caja(R, (-5, -3, -4), (5, 12, 4)), "venda", 0)  # antebrazo
    P.pon(caja(R, (-9, 11, -3), (10, 24, 4)) & (np.abs(x - 0.5) <= 7 + np.clip(y - 11, 0, 3)), "venda", 0.5)  # palma
    # dedos gordos de tres tramos que se cierran hacia el frente: (x0, alto extra, se abre)
    for x0, h, ab in [(-9, -2, -2), (-4, 2, -1), (1, 3, 0), (6, 0, 2)]:
        P.pon(caja(R, (x0, 23, -2), (x0 + 4, 30, 3)), "venda", 0)
        P.pon(caja(R, (x0 + ab, 29, -6), (x0 + ab + 4, 34 + h, -1)), "venda", 0.5)
        P.pon(caja(R, (x0 + ab, 31 + h, -11), (x0 + ab + 4, 35 + h, -5)), "venda", 1)
        P.pon(caja(R, (x0 + ab + 1, 27 + h, -12), (x0 + ab + 3, 32 + h, -10)), "luzFar")  # uña de luz
    P.pon(caja(R, (9, 13, -4), (14, 19, 2)), "venda", 0)  # pulgar
    P.pon(caja(R, (12, 17, -8), (16, 23, -3)), "venda", 0.5)
    P.pon(caja(R, (12, 21, -12), (16, 25, -7)), "venda", 1)
    P.pon(caja(R, (13, 17, -13), (15, 22, -11)), "luzFar")
    # vendas: fajas anchas en diagonal, pocos huecos con carne oscura y luz adentro
    faja = y + np.floor(x / 4) + np.floor(z / 4)
    P.pinta(np.floor(faja / 3) % 2 == 0, mas=1.2, de="venda")
    P.pinta(faja % 3 < 1, mas=-2.5, de="venda")
    for lo, hi in [((-2, 3, -5), (4, 7, 0)), ((-7, 13, -4), (-3, 16, 0)), ((3, 19, -4), (8, 21, 0)), ((-5, 6, 0), (-3, 10, 5))]:
        P.pinta(caja(R, lo, hi) & P.piel(), "carne", 0, de="venda")
    P.pinta(caja(R, (-4, 17, -4), (3, 19, -2)) | caja(R, (-1, 4, -5), (3, 6, -3)), "luzFar")
    # vendas sueltas: tiras en escalera que salen del brazo y de la muñeca
    for lo, hi in [((-9, 7, 0), (-4, 9, 2)), ((-13, 5, 0), (-8, 7, 2)), ((-17, 3, 0), (-12, 5, 2)), ((-19, 5, 0), (-17, 9, 2)),
                   ((9, 9, 1), (14, 11, 3)), ((13, 11, 1), (17, 13, 3)), ((16, 13, 1), (20, 15, 3)), ((18, 15, 1), (20, 20, 3)),
                   ((-13, 22, -2), (-8, 24, 0)), ((-15, 16, -2), (-13, 24, 0))]:
        P.pon(caja(g, lo, hi), "venda", 1.5, libre=True)
    return P


def calaverita():
    P = Pz((-10, -10, -11), (10, 10, 11), 53)
    g = P.g(1)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    g2 = P.g(2)
    P.pon(bola(g2, (0, 2, 1), (8.2, 7.2, 9.2)), "hueso", 0)  # cráneo
    P.pon(caja(G, (0, -8, -8), (6, 0, 2)), "hueso", -0.5)  # cara y dientes de arriba
    P.pon(caja(G, (5, -4, -8), (8, -1, 0)), "hueso", 0.5)  # pómulos
    P.pon(caja(G, (0, 3, -9), (7, 5, -6)) & (ax > 1), "hueso", 1)  # ceja
    P.quita(caja(G, (2, -1, -9), (6, 3, -6)))  # cuencas
    P.pon(caja(G, (2, -1, -7), (6, 3, -6)), "luzFar")
    P.quita(caja(G, (0, -4, -9), (1, -2, -7)))
    P.pinta(caja(G, (0, -5, -8), (2, -1, -6)), tono=-4, de="hueso")
    P.pinta((y < -6) & (z < -6) & (np.floor(x / 2) % 2 == 0), mas=-2.5, de="hueso")  # dientes
    P.pinta((y < -5) & (y >= -6) & (z < -6), mas=-3, de="hueso")
    C = P.caras((-8, -5, -8), (8, 9, 10))
    C.grieta("arriba", 9, 2, 0.4, 1, 10, 2)
    return P


def calaverita_quijada():
    P = Pz((-9, -13, -10), (9, 2, 6), 54)
    g = P.g(1)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    P.pon(caja(G, (0, -12, -8), (6, -9, 1)) & (ax <= 6 - np.clip(-5 - z, 0, 2)), "hueso", -0.5)  # mentón
    P.pon(caja(G, (5, -12, -3), (7, -9, 4)), "hueso", 0)
    P.pon(caja(G, (6, -10, 1), (8, 1, 4)), "hueso", 0.5)  # ramas que suben al gozne
    P.pon(caja(G, (0, -9, -8), (5, -8, -6)) & (np.floor(x / 2) % 2 != 0), "hueso", 2)  # dientes
    P.pinta((y < -11), mas=-1.5)
    return P


def escarabajo_oro():
    P = Pz((-14, -6, -10), (14, 8, 10), 55)
    g = P.g(1)
    x, y, z = g
    ax = np.abs(x)
    G = [ax, y, z]
    P.pon(bola(P.g(2), (0, 0, 1), (4.6, 3.4, 6.6)), "oro", 0)  # cuerpo
    P.pinta((z > -1) & (y < 0), "lapis", 0)
    P.pon(caja(G, (0, -2, -8), (3, 2, -4)), "oro", 1)  # cabeza
    P.pon(caja(G, (2, 0, -10), (4, 2, -7)), "lapis", 0)  # cuernos
    P.pinta(caja(G, (0, 2, -4), (2, 4, -2)), "luzFar")
    # élitros abiertos en V y alas de turquesa debajo
    abre = np.floor((z + 2) / 3)
    P.pon((ax >= 2 + abre) & (ax < 7 + abre) & (y >= 2) & (y < 4) & (z >= -2) & (z < 9), "oro", 1)
    P.pon(caja(G, (3, 0, -3), (13, 2, 6)) & (z <= 6 - np.clip(ax - 9, 0, 9)), "turq", 1)
    P.pinta(caja(G, (10, 0, -3), (14, 2, 9)), "luzFar", de="turq")
    for dz in (-3, 1, 5):  # patas
        P.pon(caja(G, (4, -3, dz), (7, -1, dz + 2)), "lapis", -1)
    P.pinta((z > 0) & (ax < 1) & (y > 0), mas=-3, de=("oro", "lapis"))
    P.pinta((np.floor(z / 2) % 2 == 0) & (ax >= 4) & (y >= 2), mas=-1.5, de="oro")
    return P


def poder_faraon():
    ps = [("MascaraFaraon", mascara_faraon(), 3, False), ("ManoMomia", mano_momia(), 4, False), ("Calaverita", calaverita(), 6, False),
          ("CalaveritaQuijada", calaverita_quijada(), 6, False), ("EscarabajoOro", escarabajo_oro(), 6, False)]
    return armar("PoderFaraon", ps, dict(ManoMomia=900, Calaverita=500, CalaveritaQuijada=300, EscarabajoOro=500))


def escena_faraon():
    k = "PoderFaraon"
    F = fichas(k)
    cosas = [_sola(k, F, "MascaraFaraon", en=(0, 0, 6)), _sola(k, F, "ManoMomia", en=(-15, 0, -6), giro=15), _sola(k, F, "ManoMomia", en=(16, 0, -2), giro=-30),
             _sola(k, F, "Calaverita", en=(-9, 8, -14), rot=[0, 20, 0]), _sola(k, F, "CalaveritaQuijada", en=(-9, 8, -14), rot=[-28, 20, 0]),
             _sola(k, F, "Calaverita", en=(9, 11, -12), rot=[10, -25, 8]), _sola(k, F, "CalaveritaQuijada", en=(9, 11, -12), rot=[-4, -25, 8]),
             _sola(k, F, "EscarabajoOro", en=(5, 4, -18), rot=[-25, 15, 0]), _sola(k, F, "EscarabajoOro", en=(-4, 14, -10), rot=[-30, -20, 10])]
    foto_escena(k, cosas, [-6, 12, -58], [0, 8, 0], monos=((-12, -22),), negro=True)


KITS = dict(PoderDragon=(poder_dragon, escena_dragon), PoderSegador=(poder_segador, escena_segador), PoderAlas=(poder_alas, escena_alas), PoderColoso=(poder_coloso, escena_coloso), PoderFaraon=(poder_faraon, escena_faraon))

if __name__ == "__main__":
    pide = [a for a in sys.argv[1:] if a[0].isupper()] or list(KITS)
    modo = [a for a in sys.argv[1:] if a[0].islower()]
    for k in pide:
        arma, esc = KITS[k]
        if "sinarmar" not in modo:
            arma()
        if "nofotos" in modo:
            continue
        for v in modo:
            if v.startswith("ver="):
                for n in v[4:].split(","):
                    ver(k, n)
        if any(v.startswith("ver=") for v in modo):
            continue
        ambas = "hoja" not in modo and "escena" not in modo
        if ambas or "hoja" in modo:
            hoja(k)
        if ambas or "escena" in modo:
            esc()
