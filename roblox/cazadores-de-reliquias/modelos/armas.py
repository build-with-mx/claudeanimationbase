"""Armas y equipo del jugador en pixel art para «Cazadores de Reliquias»: modelos `Armas` y `Equipo`.

Uso: armas.py [armas|equipo|todo] [carpeta] [pieza,pieza…]

Escala: 16 cubitos = 1 stud real. El .glb sale con la escala normal del taller (8 cubitos = 1 stud), o sea AL DOBLE: el juego lo reduce a la mitad.
Arma: origen = centro de la empuñadura, hoja hacia −Z, filo hacia −Y, delgada en X.
"""
import json
import sys
import struct
from pathlib import Path

from taller import *

FAM, RAR = "#30E0FF", "#FFD040"

for _n, _m in {
    "familia": Material(luz=FAM, derrame=0),
    "rareza": Material(luz=RAR, derrame=0),
    "verdeLuz": Material(luz="#96FF64", derrame=1, fuerza=0.3),
    "fuegoLuz": Material(luz="#FF7624", derrame=1, fuerza=0.3),
    "acero": Material(["#1B1D2B", "#2B3042", "#3F465B", "#586178", "#77819A", "#98A3B8", "#BCC6D6", "#DDE5EE", "#F6FAFF"], 4, 0.3, 0.4, 0.4, 1.1),
    "plata": Material(["#5E5A70", "#858096", "#A9A4B2", "#C9C4CC", "#E2DEDC", "#F3EFE8", "#FFFDF6"], 4, 0.15, 0.45, 0.3, 0.8),
    "cuero": Material(["#1E0F0A", "#33190F", "#4A2616", "#63351E", "#7D4728", "#996038", "#B67C4C"], 3, ruido=0.5),
    "madera": Material(["#22130C", "#3A2114", "#55321D", "#704628", "#8C5C36", "#A87649", "#C29260"], 3, ruido=0.6),
    "hueso": Material(["#4A3F36", "#6E6152", "#93846F", "#B4A68C", "#D0C4A8", "#E6DCC2", "#F6F0DC"], 4, ruido=0.5),
    "hierro": Material(["#0C0A14", "#1A1626", "#26213A", "#353050", "#484466", "#5F5C80", "#7C7A9C", "#A3A3BE"], 3, 0.3, 0.45, 0.5, 1.1),
    "jade": Material(["#062A2A", "#0B4240", "#115E57", "#1B7C6E", "#2C9C84", "#4DBB98", "#80D8B2", "#B9F0D0"], 3, 0.15, 0.5, 0.5),
    "noche": Material(["#060D16", "#0B1826", "#122638", "#1A364A", "#254A5E", "#356274"], 2, ruido=0.5),
    "carbon": Material(["#07060A", "#120D10", "#1F1618", "#2E2022", "#402D2C", "#574038", "#70564A"], 2, ruido=0.8),
    "hielo": Material(["#1B3A66", "#2A5A8C", "#3F82B4", "#5FA8D2", "#8CCBE8", "#B8E4F6", "#DDF5FF", "#FFFFFF"], 4, 0.1, 0.25, 0.5, 1.3),
    "tormenta": Material(["#0E0C24", "#191640", "#28245E", "#3B3882", "#5553A6", "#7A7BC8", "#A9ACE6", "#DADDFB"], 3, 0.25, 0.45, 0.5),
    "roca": Material(["#191724", "#262435", "#383548", "#4C4858", "#615B66", "#797172", "#93887E", "#AEA18A", "#C8B997"], 4),
    "bronce": Material(["#1E0E06", "#3A1C0A", "#5A3010", "#7C4818", "#9C6224", "#B98036", "#D4A250", "#EBC878"], 3, 0.25, 0.5, 0.5, 1.1),
    "obsidiana": Material(["#07050E", "#0E0A1A", "#1A1230", "#281C46", "#3A2C60", "#54447E", "#7866A0", "#A898C8"], 2, 0.2, 0.3, 0.6, 1.4),
    "lapis": Material(["#070B2E", "#0E1650", "#172474", "#22369A", "#3350BC", "#5072D8", "#7C9CEC"], 3, ruido=0.5),
    "marfil": Material(["#7A6A58", "#A39078", "#C4B296", "#DDD0B4", "#EFE6CE", "#FBF6E6"], 3, ruido=0.4),
    "vidrio": Material(["#28424A", "#3F6670", "#5E8E96", "#86B6BA", "#B4D8D8", "#E0F4F0"], 3, 0.1, 0.2, 0.4),
    "cosmos": Material(["#07051A", "#0F0B2E", "#1A1446", "#281F62", "#3A2F80", "#5347A0", "#7868C0"], 2, 0.2, 0.4, 0.5),
    "planeta": Material(["#8A4A1A", "#B8702A", "#DC9A44", "#F2BE6A", "#FFDC96", "#FFF0C4"], 3, ruido=0.3),
    "telaVerde": Material(["#0F1A0C", "#1A2A14", "#27401D", "#365628", "#487034", "#5E8A44"], 2, ruido=0.6, filo=0.6),
    "telaMorada": Material(["#0C0718", "#170E2C", "#241642", "#33205A", "#452C74", "#5B3C90", "#7A58B0"], 2, ruido=0.6, filo=0.6),
    "telaRoja": Material(["#2A0608", "#4A0B0E", "#701216", "#981C1C", "#BE2E24", "#DC4C34"], 2, ruido=0.5, filo=0.6),
    "venda": Material(["#5A4A32", "#7E6B4A", "#A08C64", "#BEAA80", "#D8C69C", "#EEDDB8"], 3, ruido=0.6),
    "rojo": Material(["#3A0508", "#6A0A10", "#9C1418", "#CC2420", "#EE4A34", "#FF8A66"], 3, 0.1, 0.3, 0.4),
    "lava": Material(["#1A0806", "#3A0E08", "#6E1608", "#A8260A", "#DC480E", "#FF7A18", "#FFB434", "#FFE27A"], 3, ruido=0.6),
}.items():
    material(_n, _m)

IDX = {l: i for i, l in enumerate(LADOS)}


class Lz(Lienzo):
    """Lienzo que puede esconder caras que nadie ve (lo que queda dentro del cuerpo) para no gastar triángulos."""
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.oculto = {}

    def esconder(self, lado, M):
        self.oculto[lado] = self.oculto.get(lado, False) | M

    def hornear(self):
        c = super().hornear()
        for lado in LADOS:
            if lado in self.oculto:
                vis, j, col, me, ru = c[lado]
                c[lado] = (vis & ~self.oculto[lado], j, col, me, ru)
        return c


def esc(a, paso, fase=0.0):
    """Coordenada en escalones gordos: así las curvas salen de pocos bloques."""
    return np.floor((a - fase) / paso) * paso + paso / 2 + fase


class Perfil:
    """Dibujo de lado (Z hacia atrás, Y hacia arriba) con relieve: cada cuadro tiene material, tono y medio grosor `h` (grosor = 2h+1 cubitos en X)."""
    def __init__(self, z0, z1, y0, y1):
        self.z0, self.y0, self.nz, self.ny = z0, y0, z1 - z0, y1 - y0
        self.m = np.zeros((self.nz, self.ny), np.uint8)
        self.h = np.full((self.nz, self.ny), -1, np.int8)
        self.t = np.zeros((self.nz, self.ny), np.float32)
        self.Z, self.Y = np.meshgrid(np.arange(z0, z1) + 0.5, np.arange(y0, y1) + 0.5, indexing="ij")

    def q(self, paso, fz=0.0, fy=0.0):
        return esc(self.Z, paso, fz), esc(self.Y, paso, fy)

    def pon(self, si, mat=None, h=None, tono=None, sobre=None, mas=None):
        """mat/h/tono donde `si`. sobre: sólo donde ya hay esos materiales. mas: suma al tono."""
        si = np.asarray(si) & np.ones_like(self.m, bool)
        if sobre is not None:
            si = si & np.isin(self.m, [NUM[s] for s in sobre]) & (self.h >= 0)
        if mat is not None:
            self.m[si] = NUM[mat]
        if h is not None:
            self.h[si] = h
        if tono is not None:
            self.t[si] = tono
        if mas is not None:
            self.t[si] += mas
        return si

    def quita(self, si):
        self.h[np.asarray(si) & np.ones_like(self.m, bool)] = -1

    def caja(self, z0, z1, y0, y1):
        return (self.Z > z0) & (self.Z < z1) & (self.Y > y0) & (self.Y < y1)

    def disco(self, cz, cy, r, paso=1, rz=None):
        Z, Y = self.q(paso, cz, cy) if paso > 1 else (self.Z, self.Y)
        return ((Z - cz) / (rz or r)) ** 2 + ((Y - cy) / r) ** 2 <= 1

    def rombo(self, cz, cy, rz, ry=None):
        return np.abs(self.Z - cz) / rz + np.abs(self.Y - cy) / (ry or rz) <= 1

    def barra(self, a, b, g, paso=1):
        """Barra de grosor g entre dos puntos (z, y)."""
        Z, Y = self.q(paso) if paso > 1 else (self.Z, self.Y)
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        l = np.hypot(*d)
        u = ((Z - a[0]) * d[0] + (Y - a[1]) * d[1]) / l
        v = (-(Z - a[0]) * d[1] + (Y - a[1]) * d[0]) / l
        return (u >= 0) & (u <= l) & (np.abs(v) <= g / 2)

    def cuna(self, a, b, g0, g1, paso=1):
        """Como barra, pero se adelgaza de g0 a g1 (púas, colmillos, plumas)."""
        Z, Y = self.q(paso) if paso > 1 else (self.Z, self.Y)
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        l = np.hypot(*d)
        u = ((Z - a[0]) * d[0] + (Y - a[1]) * d[1]) / l
        v = (-(Z - a[0]) * d[1] + (Y - a[1]) * d[0]) / l
        return (u >= 0) & (u <= l) & (np.abs(v) <= (g0 + (g1 - g0) * u / l) / 2)

    def hay(self):
        return self.h >= 0

    def orilla(self, dz=0, dy=0, de=None):
        """Cuadros de `de` (o de todo) que no tienen vecino en la dirección (dz, dy)."""
        s = self.hay() if de is None else de
        v = np.zeros_like(s)
        a = [slice(None)] * 2
        b = [slice(None)] * 2
        for e, d in ((0, dz), (1, dy)):
            if d > 0:
                a[e], b[e] = slice(0, -d), slice(d, None)
            elif d < 0:
                a[e], b[e] = slice(-d, None), slice(0, d)
        v[tuple(a)] = s[tuple(b)]
        return s & ~v

    def lienzo(self, semilla=1, nx=None, clase=Lz):
        hm = int(self.h.max())
        nx = nx or 2 * hm + 3
        cx = nx // 2
        L = clase(nx, self.ny, self.nz, (-nx / 2, self.y0, self.z0), semilla)
        for k in range(hm + 1):
            si = (self.h >= k).T
            for x in {cx + k, cx - k}:
                L.m[x][si] = self.m.T[si]
                L.t[x][si] = self.t.T[si]
        L.cx = cx
        return L


def luces(nombre, carpeta="sal"):
    """Deja las luces con nombre fijo: `<Pieza>_luz` = material `familia` (#30E0FF) y `<Pieza>_luz2` = material `rareza` (#FFD040),
    y renombra esos dos materiales dentro del .glb. Las demás luces (equipo) conservan su nombre por color."""
    carpeta = Path(carpeta)
    f = json.loads((carpeta / f"{nombre}.json").read_text())
    cambio = {}
    usados = {}
    for z in f["piezas"]:
        if not z["luz"]:
            continue
        base = z["padre"] if not z["junta"] else z["nombre"]
        if z["color"] in (FAM, RAR):
            nuevo = base + ("_luz" if z["color"] == FAM else "_luz2")
            z["material"] = "familia" if z["color"] == FAM else "rareza"
        else:
            k = usados.get(base, 0) + 1
            usados[base] = k
            nuevo = base + "_luz" + ("" if k == 1 else str(k))
            z["material"] = "luz" + z["color"][1:]
        assert z["nombre"] != base, f"{base}: pieza de pura luz"
        cambio[z["nombre"]] = nuevo
    # dos pasadas para no pisar nombres
    for z in f["piezas"]:
        if z["luz"]:
            z["nombre"] = cambio[z["nombre"]]
    (carpeta / f"{nombre}.json").write_text(json.dumps(f, ensure_ascii=False, indent=1))
    b = (carpeta / f"{nombre}.glb").read_bytes()
    lj = struct.unpack("<I", b[12:16])[0]
    g = json.loads(b[20:20 + lj])
    resto = b[20 + lj:]
    for k in ("nodes", "meshes"):
        for o in g[k]:
            if o["name"] in cambio:
                o["name"] = cambio[o["name"]]
    for m in g["materials"]:
        m["name"] = {"luz" + FAM[1:]: "familia", "luz" + RAR[1:]: "rareza"}.get(m["name"], m["name"])
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    (carpeta / f"{nombre}.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + len(resto)) + struct.pack("<II", len(j), 0x4E4F534A) + j + resto)
    return f


def resumen(ficha, topes=None):
    """Tabla por pieza (con sus luces): triángulos y medida final en studs (ya reducida a la mitad)."""
    t = {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3, luces=[]))
        a["tri"] += z["triangulos"]
        if z["luz"]:
            a["luces"].append(f"{z['nombre'].split('_')[-1]}={z.get('material')}:{z['triangulos']}")
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], z["centro"][i] - z["tam"][i] / 2)
            a["hi"][i] = max(a["hi"][i], z["centro"][i] + z["tam"][i] / 2)
    mal = []
    for n, a in t.items():
        tope = topes(n) if topes else None
        pasa = "" if tope is None or a["tri"] <= tope else f"  ¡PASA DE {tope}!"
        if pasa:
            mal.append(n)
        print(f"  {n:18s} {a['tri']:4d} tri   " + " × ".join(f"{(h - l) / 2:.2f}" for l, h in zip(a["lo"], a["hi"])) + "  z %.2f…%.2f  y %.2f…%.2f  " % (a["lo"][2] / 2, a["hi"][2] / 2, a["lo"][1] / 2, a["hi"][1] / 2) + " ".join(a["luces"]) + pasa)
    print("  total", ficha["triangulos"], "| fuera de tope:", mal or "ninguna")
    return t


# ═════════════════════════ ARMAS ═════════════════════════
def mango(P, mat="cuero", z0=-10, z1=10, g=2.5, h=2, anillos="oro"):
    """Empuñadura de 1.3 studs con vueltas de cuero pintadas y un anillo en cada punta."""
    s = P.pon(P.caja(z0, z1, -g, g), mat, h)
    P.pon(s & (((P.Z + P.Y * 0.999) // 2) % 3 == 0), mas=-1.6)
    P.pon(s & (((P.Z + P.Y * 0.999) // 2) % 3 == 1), mas=0.7)
    if anillos:
        P.pon(P.caja(z0, z0 + 2, -g - 1, g + 1) | P.caja(z1 - 2, z1, -g - 1, g + 1), anillos, h + 1)
    return s


def filo_luz(P, hoja, dy=-1, desde=-999, hasta=999, mat="familia", punta=True):
    """Línea de luz de 1 cubito en la orilla de `hoja` que mira hacia dy."""
    o = P.orilla(0, dy, hoja)
    if punta:
        o |= P.orilla(-1, 0, hoja) & ((P.Y < 0) if dy < 0 else (P.Y > 0))
    return P.pon(o & (P.Z > desde) & (P.Z < hasta), mat)


def pinta(C, lado, M, mat=None, tono=None, mas=None):
    """Pinta sobre la piel de una caja sin cambiar la forma (no cuesta triángulos, salvo si `mat` es luz)."""
    i, _ = C.donde(lado, M, 0)
    ok = C.L.m[i] > 0
    i = tuple(a[ok] for a in i)
    if mat is not None:
        C.L.m[i] = NUM[mat]
    if tono is not None:
        C.L.t[i] = tono
    if mas is not None:
        C.L.t[i] += mas


def esquinas(C, lados, n=9, paso=3, mat="oro", tono=0):
    """Esquineros de oro PINTADOS (escalera de bloques) en las cuatro esquinas de cada cara."""
    for lado in lados:
        W, H = C.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        du, dv = np.minimum(u, W - 1 - u) // paso, np.minimum(v, H - 1 - v) // paso
        M = du + dv < n // paso
        pinta(C, lado, M, mat, tono)
        pinta(C, lado, M & (du + dv == n // paso - 1), mas=-2)


def sello(C, lado, cu, cv, r=7, rayos=5, centro="rareza", aro="familia"):
    """Sol cuadrado de luz: cuadro al centro, marco y rayos rectos (todo en ángulos rectos: pocos triángulos)."""
    M = C.hoja(lado)
    rect(M, cu - 2, cv - 2, 4, 4)
    pinta(C, lado, M, centro)
    M = C.hoja(lado)
    marco(M, cu - r, cv - r, 2 * r, 2 * r, 2)
    for du, dv in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        w, hh = (2, rayos) if du == 0 else (rayos, 2)
        rect(M, cu + du * (r + 2 + rayos / 2) - w / 2, cv + dv * (r + 2 + rayos / 2) - hh / 2, w, hh)
    pinta(C, lado, M, aro)
    M = C.hoja(lado)
    marco(M, cu - r + 2, cv - r + 2, 2 * r - 4, 2 * r - 4, 1)
    pinta(C, lado, M, mas=-3)


def espada():
    P = Perfil(-108, 22, -22, 22)
    Z, Y = P.Z, P.Y
    zq = esc(Z, 5, 0)
    # hoja ancha de acero: se abre un poco y cierra en punta de escalones
    medio = np.where(Z > -30, 7, np.where(zq > -82, 9, np.clip(9 - (-80 - zq) / 5 * 2, 0, 9)))
    hoja = P.pon((np.abs(Y) < medio) & (Z < -16) & (Z > -106), "acero", 1, 1)
    P.pon(hoja & (np.abs(Y) > medio - 3), mas=2)            # bisel del filo
    P.pon(hoja & (np.abs(Y) > medio - 1.5) & (Y > 0), mas=1.5)
    P.pon(hoja & (np.abs(Y) < 4) & (np.abs(Y) > 1), mas=-2)
    P.pon(hoja & (np.abs(Y) < 5) & (np.abs(Y) > 4), mas=-0.5)
    # nervio dorado, del sol hacia media hoja, y tres rombos pintados
    nervio = P.pon(P.caja(-66, -16, -1, 1), "oro", 2)
    P.pon(nervio & ((Z % 6) < 1), mas=-2.5)
    P.pon(P.caja(-100, -66, -1, 1) & hoja, mas=3)
    for z in (-38, -52, -66):
        P.pon(P.rombo(z, 0, 3.2) & hoja, "oro", tono=1)
    for s in (-1, 1):   # rayos de sol grabados en la base (pintados)
        P.pon(P.barra((-22, s * 2), (-34, s * 7), 1.6) & hoja, "oro", tono=-1)
        P.pon(P.barra((-22, s * 4), (-28, s * 8), 1.2) & hoja, "oro", tono=-1)
    filo_luz(P, hoja)
    filo_luz(P, hoja, 1, hasta=-80)
    # guarda: sol naciente. barra = horizonte; medio disco y rayos hacia la hoja
    P.pon(P.caja(-18, -12, -18, 18), "oro", 2)
    P.pon(P.caja(-19, -11, -22, -16) | P.caja(-19, -11, 16, 22), "oro", 3, 1)
    P.pon(P.caja(-17, -13, -21, -17) | P.caja(-17, -13, 17, 21), mas=-2)
    for s in (-1, 1):
        P.pon(P.cuna((-16, s * 6), (-30, s * 17), 7, 2, 2), "oro", 2, 0.5)
    d = P.disco(-17, 0, 10, 2) & (Z < -12)
    P.pon(d, "oro", 3)
    P.pon(d & ~P.disco(-17, 0, 7.5, 1), mas=1.5)
    P.pon(d & P.disco(-17, 0, 5.6, 1), mas=-2)
    P.pon(P.caja(-21, -15, -3, 3), "rareza", 3)
    P.pon(P.caja(-12, -10, -5, 5), "oro", 3, -2)
    # empuñadura y pomo
    mango(P, "cuero", -10, 10)
    pomo = P.pon(P.caja(11, 20, -3, 3) | P.caja(13, 18, -6, 6), "oro", 2)
    P.pon(P.caja(12, 19, -2, 2) | P.caja(14, 17, -5, 5), mas=-1.5)
    P.pon(P.caja(14, 17, -1.5, 1.5), "rareza", 2)
    return P.lienzo(11)


def espada_d():
    """Despierta: corona de rayos largos en la guarda, llamas de sol sobre la hoja y la punta de luz."""
    P = Perfil(-124, 22, -34, 34)
    for s in (-1, 1):
        a = P.pon(P.cuna((-14, s * 20), (-42, s * 32), 10, 3, 3), "oro", 2, 1)
        P.pon(P.caja(-36, -18, s * 26 - 1, s * 26 + 1) & a, "familia")
        P.pon(P.caja(-20, -9, s * 20 - 3, s * 20 + 3), "oro", 4, 1.5)
        f = P.pon(P.cuna((-50, s * 8), (-66, s * 18), 9, 2, 3), "oro", 1, 1)
        P.pon(P.caja(-62, -53, s * 12.5 - 1, s * 12.5 + 1) & f, "familia")
    P.pon(P.caja(-116, -102, -2, 2) | P.caja(-122, -116, -1, 1), "familia", 1)
    P.pon(P.caja(-106, -100, -4.5, 4.5), "oro", 2, 1)
    return P.lienzo(12)


def lanza():
    P = Perfil(-128, 64, -18, 18)
    Z, Y = P.Z, P.Y
    asta = P.pon(P.caja(-80, 54, -2.5, 2.5), "madera", 2)
    P.pon(asta & ((Z // 2) % 5 == 0), mas=-1.2)
    P.pon(asta & (Y > 1), mas=1)
    mango(P, "cuero", -11, 11)
    for z in (38, -40):
        P.pon(P.caja(z - 1.5, z + 1.5, -3.5, 3.5), "oro", 3)
    P.pon(P.caja(54, 58, -3.5, 3.5), "oro", 3)
    P.pon(P.caja(58, 62, -1.5, 1.5), "oro", 1, -1)
    # listones del cazador
    P.pon(P.caja(-70, -66, -15, -3), "telaMorada", 0, 2)
    P.pon(P.caja(-70, -66, -17, -15) & (Z < -68), "telaMorada", 0, 3)
    P.pon(P.caja(-65, -62, -11, -3), "telaRoja", 0, 1)
    P.pon(P.caja(-70, -62, -4, -2.5), "oro", 3)
    # cubo dorado con gema
    P.pon(P.caja(-86, -72, -4.5, 4.5), "oro", 3)
    P.pon(P.caja(-85, -73, -3.5, 3.5), mas=-1.5)
    P.pon(P.caja(-81, -77, -2, 2), "rareza", 3)
    # hoja central en forma de hoja de laurel
    zq = esc(Z, 4)
    medio = np.where(zq > -92, 5, np.where(zq > -104, 7, np.clip(7 - (-104 - zq) / 4 * 1.5, 0, 7)))
    hoja = P.pon((np.abs(Y) < medio) & (Z < -86) & (Z > -126), "acero", 1)
    P.pon(hoja & (np.abs(Y) > medio - 2), mas=2.5)
    P.pon(hoja & (np.abs(Y) < 2.5), mas=-1.5)
    P.pon(P.caja(-116, -88, -1, 1), "familia", 1)
    # alas de la punta: dos medias lunas doradas con filo de acero
    for s in (-1, 1):
        a = P.pon(P.cuna((-74, s * 5), (-100, s * 15), 8, 2, 2), "oro", 1)
        P.pon(a & P.orilla(0, s, a), "acero", tono=3)
        P.pon(a & (np.abs(Y) < 7), mas=-1)
    return P.lienzo(13)


def lanza_d():
    P = Perfil(-140, 74, -24, 24)
    for s in (-1, 1):
        a = P.pon(P.cuna((-90, s * 6), (-62, s * 21), 8, 2, 3), "oro", 2, 1)
        P.pon(P.caja(-84, -68, s * 12.5 - 1, s * 12.5 + 1) & a, "familia")
        P.pon(P.cuna((-100, s * 12), (-116, s * 16), 5, 1, 2), "acero", 1, 2)
    P.pon(P.caja(-136, -124, -1, 1) | P.caja(-130, -122, -2, 2), "familia", 1)
    P.pon(P.caja(-88, -84, -8, 8), "oro", 4, 1)
    # contera de cristal
    P.pon(P.caja(60, 64, -4, 4), "oro", 2)
    P.pon(P.caja(64, 70, -2, 2) | P.caja(64, 67, -3, 3), "familia", 1)
    return P.lienzo(14)


def martillo():
    L = Lz(48, 76, 122, (-24, -38, -100), 21)
    cx, cy = 24, 38
    zi = lambda z: int(z + 100)
    # mango de madera con cuero y anillos
    L.caja(cx - 3, cy - 3, zi(-58), cx + 3, cy + 3, zi(18), "madera")
    C = L.caja(cx - 3, cy - 3, zi(-11), cx + 3, cy + 3, zi(11), "cuero")
    for lado in ("der", "izq", "arriba", "abajo"):
        W, H = C.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        k = (u if lado in ("der", "izq") else v) + (v if lado in ("der", "izq") else u)
        pinta(C, lado, (k // 2) % 3 == 0, mas=-1.6)
    for a, b in ((16, 20), (-14, -11), (-40, -37)):
        L.caja(cx - 4, cy - 4, zi(a), cx + 4, cy + 4, zi(b), "oro")
    L.caja(cx - 2, cy - 2, zi(20), cx + 2, cy + 2, zi(22), "oro", -2)
    L.caja(cx - 5, cy - 5, zi(-58), cx + 5, cy + 5, zi(-54), "oro", -1)
    # cabeza: bloque de piedra del templo con sol grabado
    b = (cx - 17, cy - 24, zi(-94), cx + 17, cy + 24, zi(-58))
    H = L.caja(*b, "piedra")
    for lado in ("der", "izq"):
        W, Hh = H.tam(lado)
        M = H.hoja(lado)
        marco(M, 3, 5, W - 6, Hh - 10, 1)
        pinta(H, lado, M, mas=-3)
        M = H.hoja(lado)
        marco(M, 4, 6, W - 8, Hh - 12, 1)
        pinta(H, lado, M, mas=1.5)
        H.junta(lado, [(0, Hh // 2 + 12), (8, Hh // 2 + 12)]), H.junta(lado, [(W - 9, Hh // 2 - 13), (W - 1, Hh // 2 - 13)])
        H.grieta(lado, 6 if lado == "der" else W - 8, 4, 0.5, 1, 16, 5)
        sello(H, lado, W // 2, Hh // 2, 7, 5)
    for lado in ("frente", "atras"):
        W, Hh = H.tam(lado)
        M = H.hoja(lado)
        marco(M, 4, 6, W - 8, Hh - 12, 1)
        pinta(H, lado, M, mas=-3)
        M = H.hoja(lado)
        cuadros(M, W // 2 - 6, Hh // 2 - 6, 12, 2)
        pinta(H, lado, M, mas=-3.5)
        H.grieta(lado, W // 2 + 5, 0, -0.3, 1, 18, 9)
    esquinas(H, ("der", "izq", "frente", "atras"), 9, 3)
    # tapas de oro y la cara de piedra que golpea
    for s in (-1, 1):
        y0, y1 = (cy + 24, cy + 28) if s > 0 else (cy - 28, cy - 24)
        T = L.caja(cx - 19, y0, zi(-96), cx + 19, y1, zi(-56), "oro")
        for lado in ("der", "izq", "frente", "atras"):
            W, Hh = T.tam(lado)
            v, u = np.mgrid[0:Hh, 0:W]
            pinta(T, lado, (u % 8 == 3) & (v > 0) & (v < Hh - 1), mas=-3)
            pinta(T, lado, (u % 8 == 4) & (v > 0) & (v < Hh - 1), mas=1.5)
        y0, y1 = (cy + 28, cy + 31) if s > 0 else (cy - 31, cy - 28)
        F = L.caja(cx - 14, y0, zi(-91), cx + 14, y1, zi(-61), "piedra", 1)
        lado = "arriba" if s > 0 else "abajo"
        M = F.hoja(lado)
        cuadros(M, 14 - 8, 15 - 8, 16, 2)
        pinta(F, lado, M, mas=-3.5)
    # musgo pintado que escurre
    for lado, u0 in (("der", 2), ("izq", 20)):
        W, Hh = H.tam(lado)
        v, u = np.mgrid[0:Hh, 0:W]
        largo = (np.array([5, 9, 4, 7, 3, 6, 2])[(np.arange(W) // 2) % 7])[None, :]
        pinta(H, lado, (u >= u0) & (u < u0 + 13) & (v < largo), "musgo", 0)
    return L


def martillo_d():
    """Despierta: cristales de sol que brotan de las dos caras y del frente."""
    L = Lz(48, 104, 122, (-24, -52, -100), 22)
    cx, cy = 24, 52
    zi = lambda z: int(z + 100)
    for s in (-1, 1):
        def y(a, b):
            return (cy + a, cy + b) if s > 0 else (cy - b, cy - a)
        for (r, a, b, mat) in ((9, 31, 34, "oro"), (7, 34, 40, "familia"), (4, 40, 46, "familia"), (2, 46, 51, "familia")):
            L.caja(cx - r, y(a, b)[0], zi(-76) - r, cx + r, y(a, b)[1], zi(-76) + r, mat)
        for sx in (-1, 1):   # colmillos de oro en las esquinas
            for sz in (-1, 1):
                L.caja(cx + sx * 15 - 3, y(28, 36)[0], zi(-76) + sz * 16 - 3, cx + sx * 15 + 3, y(28, 36)[1], zi(-76) + sz * 16 + 3, "oro", 1)
    # pico al frente
    for (r, a, b, mat) in ((8, -97, -94, "oro"), (5, -100, -97, "familia")):
        L.caja(cx - r, cy - r, zi(a), cx + r, cy + r, zi(b), mat)
    return L


def alba():
    P = Perfil(-118, 26, -26, 26)
    Z, Y = P.Z, P.Y
    zq = esc(Z, 4)
    medio = np.where(Z > -30, 8, np.where(zq > -92, 6, np.clip(6 - (-92 - zq) / 4 * 1.2, 0, 6)))
    hoja = P.pon((np.abs(Y) < medio) & (Z < -20) & (Z > -116), "plata", 1)
    P.pon(hoja & (np.abs(Y) > medio - 1.2), "oro", tono=1)      # canto dorado pintado
    P.pon(hoja & (np.abs(Y) < 3) & (np.abs(Y) > 1), mas=-2)
    P.pon(hoja & (Y > 0) & (np.abs(Y) > 3), mas=1)
    P.pon(P.caja(-100, -30, -1, 1), "familia", 1)
    P.pon(P.caja(-30, -22, -6, 6), "oro", 2)
    P.pon(P.caja(-29, -23, -5, 5) & (np.abs(Y) > 1.5), mas=-2)
    # guarda: sol completo. Brazos que suben hacia la hoja y rayos en diagonal
    for s in (-1, 1):
        P.pon(P.caja(-18, -12, s * 8 - 8 * (s < 0) * 2 + 0, s * 8 + 16 * (s > 0)) if False else P.caja(-18, -12, min(s * 8, s * 22), max(s * 8, s * 22)), "oro", 2)
        P.pon(P.caja(-24, -12, min(s * 19, s * 24), max(s * 19, s * 24)), "oro", 2, 1)
        P.pon(P.caja(-28, -24, min(s * 21, s * 24), max(s * 21, s * 24)), "oro", 1, 2)
        P.pon(P.cuna((-21, s * 6), (-31, s * 16), 7, 3, 3), "oro", 1, 1)
        P.pon(P.cuna((-9, s * 6), (-1, s * 14), 7, 3, 3), "oro", 1, -1)
    d = P.disco(-15, 0, 10, 2)
    P.pon(d, "oro", 3)
    P.pon(d & ~P.disco(-15, 0, 7.5, 1), mas=1.5)
    P.pon(P.disco(-15, 0, 5, 2), "rareza", 3)
    # empuñadura de marfil con anillos y pomo de sol
    mango(P, "marfil", -5, 11, anillos=None)
    for z in (0, 6):
        P.pon(P.caja(z, z + 2, -3.5, 3.5), "oro", 3)
    pomo = P.pon(P.caja(13, 22, -3, 3) | P.caja(15, 20, -6, 6) | P.caja(11, 13, -2, 2), "oro", 2)
    P.pon(P.caja(16, 19, -1.5, 1.5), "rareza", 2)
    P.pon(P.caja(22, 24, -1, 1), "oro", 1)
    return P.lienzo(15)


def alba_d():
    """Despierta: alas de plumas blancas y luz que nacen del sol y un halo en la punta."""
    P = Perfil(-130, 34, -44, 44)
    for s in (-1, 1):
        for k, (ang, largo) in enumerate(((112, 38), (140, 32))):
            a = np.radians(ang)
            o = (-13 + k * 2, s * 10)
            fin = (o[0] - np.cos(a) * largo, s * (10 + np.sin(a) * largo))
            f = P.pon(P.cuna(o, fin, 10, 3, 3), "plata" if k else "oro", 1 if k else 2, 1 - k)
            P.pon(P.caja(fin[0] - 4, fin[0] + 4, fin[1] - 4, fin[1] + 4) & f, "familia")
    P.pon(P.caja(-126, -114, -1, 1), "familia", 1)
    return P.lienzo(16)


def arco():
    P = Perfil(-62, 62, -20, 28)
    Z, Y = P.Z, P.Y
    az = esc(np.abs(Z), 3)
    pts = np.array([(0, 0), (9, 0), (18, 2), (27, 6), (36, 11), (44, 16), (51, 20), (58, 18)], float)
    yc = np.round(np.interp(az, pts[:, 0], pts[:, 1]))
    g = np.round(np.interp(az, [0, 12, 40, 58], [4.5, 4.5, 3.5, 2.5])) - 0.5
    brazo = P.pon((np.abs(Y - yc) < g) & (np.abs(Z) < 58), "lapis", 1)
    tramo = (az // 9).astype(int)
    P.pon(brazo & (tramo % 2 == 1), "oro")
    P.pon(brazo & (Y - yc > g - 1.2), mas=1.5)
    P.pon(brazo & (Y - yc < -g + 1.2), mas=-1.5)
    P.pon(brazo & (tramo % 2 == 1) & (np.abs(az % 9 - 4.5) > 3.4), mas=-2)
    P.pon(brazo & (np.abs(Y - yc) < 0.6) & (tramo % 2 == 0) & (np.abs(Z) > 18) & (np.abs(Z) < 54), "familia")
    # puntas con gema
    P.pon((np.abs(Y - 20) < 4.5) & (np.abs(np.abs(Z) - 57) < 2.5), "oro", 2)
    P.pon((np.abs(Y - 20) < 1.5) & (np.abs(np.abs(Z) - 57) < 1.5), "rareza", 2)
    # empuñadura
    P.pon(P.caja(-10, 10, -3, 3), "lapis", 2)
    P.pon(P.caja(-10, 10, -3, 3) & (((Z + Y) // 2) % 3 == 0), mas=-1.5)
    P.pon(P.caja(-12, -9, -5, 5) | P.caja(9, 12, -5, 5), "oro", 3)
    # sol de Ra y alas de halcón por fuera: tres plumas en escalera
    for s in (-1, 1):
        for k, (largo, ya, yb) in enumerate(((34, -8, -4), (27, -12, -8), (19, -16, -12))):
            f = P.pon(P.caja(min(s * 4, s * largo), max(s * 4, s * largo), ya, yb), "oro", 1, 1 - k)
            P.pon(f & (np.abs(Z) > largo - 3) & (Y > yb - 2), h=-1)
            P.pon(f & (Y < ya + 1), mas=-2.5)
            P.pon(f & ((np.abs(Z) // 1) % 5 == 0), mas=-1.5)
            P.pon(f & (np.abs(Z) > largo - 6), "lapis", tono=1)
    d = P.disco(0, -8, 8, 2)
    P.pon(d, "oro", 3)
    P.pon(d & ~P.disco(0, -8, 5.5, 1), mas=1.5)
    P.pon(P.caja(-3, 3, -11, -5), "rareza", 3)
    return P.lienzo(17)


def arco_d():
    P = Perfil(-70, 70, -34, 30)
    for s in (-1, 1):
        f = P.pon(P.cuna((s * 8, -12), (s * 40, -22), 8, 2, 3), "oro", 1, 1)
        P.pon(P.caja(min(s * 14, s * 34), max(s * 14, s * 34), -18, -16) & f, "familia")
        P.pon(P.cuna((s * 6, -14), (s * 24, -30), 6, 2, 3), "oro", 1, 0)
        P.pon(P.cuna((s * 58, 22), (s * 68, 30), 5, 1, 2), "oro", 1, 1)   # cuernos en las puntas
    P.pon(P.caja(-1, 1, -24, -14) | P.caja(-3, 3, -18, -14), "familia", 1)
    return P.lienzo(18)


def luna(P, a, ra, b, rb, paso):
    Z, Y = P.q(paso)
    return ((Z - a[0]) ** 2 + (Y - a[1]) ** 2 <= ra * ra) & ((Z - b[0]) ** 2 + (Y - b[1]) ** 2 > rb * rb)


def guadana():
    P = Perfil(-98, 68, -66, 20)
    Z, Y = P.Z, P.Y
    asta = P.pon(P.caja(-80, 56, -2.5, 2.5), "hierro", 2, -1)
    P.pon(asta & ((Z // 2) % 6 == 0), mas=1.5)
    mango(P, "telaMorada", -11, 11, anillos=None)
    for k, z in enumerate((52, 14, -14, -52)):
        P.pon(P.caja(z - 1.5, z + 1.5, -3.5, 3.5), "hueso" if k % 2 == 0 else "rareza", 3)
    P.pon(P.caja(56, 60, -3.5, 3.5), "hueso", 3)
    P.pon(P.caja(60, 66, -1.5, 1.5) | P.caja(60, 63, -2.5, 2.5), "hueso", 1, -1)
    # hoja: media luna que baja y regresa hacia la mano
    A, B = (-46, -16), (-39.6, -23.7)
    ang = np.degrees(np.arctan2(esc(Y, 3) - A[1], esc(Z, 3) - A[0]))
    hoja = P.pon(luna(P, A, 46, B, 37, 3) & (Y < 3) & ((ang > 150) | (ang < -72)), "hierro", 1)
    lomo = P.orilla(-1, 0, hoja) | P.orilla(0, -1, hoja)
    P.pon(hoja, mas=1)
    P.pon(lomo, mas=-2)
    filo = (P.orilla(1, 0, hoja) | P.orilla(0, 1, hoja)) & (Y < -4)
    d = np.hypot(Z - B[0], Y - B[1])
    P.pon(hoja & (d < 37 + 4), mas=2.5)      # bisel claro junto al filo
    P.pon(filo, "familia")
    # calavera donde nace la hoja, con cuernos de hierro
    P.pon(P.caja(-88, -72, -5, 9), "hueso", 3)
    P.pon(P.caja(-91, -82, -8, -3), "hueso", 2, -1)
    P.pon(P.caja(-86, -74, 9, 11), "hueso", 2, 1)
    P.pon(P.caja(-87, -79, -1, 6), "hierro", tono=-3)
    P.pon(P.caja(-85, -81, 1, 5), "rareza", 3)
    P.pon(P.caja(-91, -88, -2, 1), "hierro", 2, -2)
    P.pon(P.caja(-79, -73, -5, -2), mas=-2)
    P.pon(P.caja(-76, -74, 2, 8), mas=-3)
    P.pon(P.caja(-90, -83, -6.5, -5.5) & ((Z // 1) % 2 == 0), "hierro", tono=-2)
    P.pon(P.cuna((-76, 9), (-62, 18), 6, 2, 2), "hierro", 2, 1)
    return P.lienzo(19)


def guadana_d():
    P = Perfil(-112, 78, -74, 36)
    Z, Y = P.Z, P.Y
    A = (-46, -16)
    for ang in (176, 204, 232, 258):   # colmillos en el lomo
        a = np.radians(ang)
        o = (A[0] + np.cos(a) * 44, A[1] + np.sin(a) * 44)
        f = (A[0] + np.cos(a - 0.2) * 58, A[1] + np.sin(a - 0.2) * 58)
        c = P.pon(P.cuna(o, f, 9, 2, 3), "hierro", 1, 1)
    P.pon(P.hay() & (P.orilla(-1, 0) | P.orilla(0, -1)) & (np.hypot(Z - A[0], Y - A[1]) > 51), "familia")
    # ala de murciélago detrás de la calavera
    w = P.pon(P.cuna((-80, 10), (-100, 32), 10, 2, 3), "hierro", 1, 0)
    P.pon(P.cuna((-74, 10), (-82, 26), 6, 2, 3), "hierro", 1, 1)
    P.pon(w & P.orilla(-1, 0, w) & (Y > 14), "familia")
    P.pon(P.caja(66, 74, -1, 1) | P.caja(66, 70, -3, 3), "familia", 1)
    return P.lienzo(20)


def dragon():
    P = Perfil(-124, 22, -22, 28)
    Z, Y = P.Z, P.Y
    zq = esc(Z, 4)
    yc = np.round(0.0012 * (np.minimum(zq, -18) + 18) ** 2)
    arriba = yc + 4.5
    abajo = yc - 4.5 + np.clip((-104 - zq) / 4, 0, 9) * 2.2
    hoja = P.pon((Y < arriba) & (Y > abajo) & (Z < -20) & (Z > -122), "plata", 1)
    P.pon(hoja & (Y - yc > 1.5), "acero", tono=-1)                       # lomo oscuro
    P.pon(hoja & (Y - yc > 0.5) & (Y - yc < 1.5) & ((Z // 3) % 2 == 0), "acero", tono=-1)   # hamon
    P.pon(hoja & (Y - yc > 3.4), mas=3)
    P.pon(hoja & P.orilla(0, -1, hoja) | (hoja & P.orilla(-1, 0, hoja) & (Y < yc)), "familia")
    # cabeza de dragón de jade que escupe la hoja
    craneo = P.pon(P.caja(-26, -10, -9, 12), "jade", 3)
    sup = P.pon(P.caja(-44, -26, 5, 12) | P.caja(-44, -39, 12, 14), "jade", 3, 1)
    inf = P.pon(P.caja(-38, -26, -11, -5) | P.caja(-30, -24, -14, -11), "jade", 2, -1)
    cab = craneo | sup | inf
    P.pon(cab & (((Z // 3) + (Y // 3)) % 2 == 0), mas=-1.2)                 # escamas pintadas
    P.pon(P.caja(-44, -10, 10, 12), mas=2)
    P.pon(P.caja(-44, -28, 5, 6.5) & ((Z // 2) % 2 == 0), "hueso", tono=2)   # dientes pintados
    P.pon(P.caja(-38, -28, -6, -5) & ((Z // 2) % 2 == 1), "hueso", tono=2)
    P.pon(P.caja(-43, -40, 1, 5), "hueso", 3, 2)                             # colmillos
    P.pon(P.caja(-37, -35, -5, -2), "hueso", 2, 2)
    P.pon(P.caja(-42, -40, 12, 13), mas=-3)
    P.pon(P.caja(-33, -27, 7, 11), "noche", tono=-2)
    P.pon(P.caja(-32, -28, 8, 11), "rareza", 3)
    P.pon(P.caja(-34, -24, 12, 15), "oro", 3, 1)                             # ceja
    P.pon(P.caja(-26, -10, -9, -7), "oro", tono=-1)
    # cuernos, melena y bigotes
    P.pon(P.cuna((-20, 14), (4, 26), 7, 2, 2), "oro", 2, 1)
    P.pon(P.cuna((-12, 10), (2, 13), 6, 2, 2), "jade", 1, 2)
    P.pon(P.cuna((-12, -8), (0, -16), 6, 2, 2), "jade", 1, 2)
    P.pon(P.caja(-52, -44, 7, 9) | P.caja(-54, -52, 9, 15), "familia", 0)
    # tsuba y empuñadura con rombos
    P.pon(P.caja(-10, -7, -8, 9), "oro", 4)
    m = P.pon(P.caja(-7, 13, -2.5, 2.5), "noche", 2)
    P.pon(m & (np.abs(((Z + 13) % 6) - 3) + np.abs(Y) < 2.2), "oro", tono=1)
    P.pon(P.caja(13, 16, -3.5, 3.5), "oro", 3)
    P.pon(P.caja(14, 16, -13, -3.5), "rojo", 0)
    P.pon(P.caja(13, 17, -17, -13), "rareza", 1)
    return P.lienzo(23)


def dragon_d():
    P = Perfil(-124, 22, -24, 40)
    Z, Y = P.Z, P.Y
    for k, z in enumerate((-50, -66, -82, -98)):   # escamas del lomo
        yc = round(0.0012 * (z + 18) ** 2)
        f = P.pon(P.cuna((z, yc + 4), (z + 9, yc + 12 - k), 8, 2, 2), "jade", 1, 1)
        P.pon(P.caja(z + 5, z + 9, yc + 9 - k, yc + 11 - k) & f, "familia" if k % 2 == 0 else "rareza")
    P.pon(P.cuna((-12, 18), (12, 36), 7, 2, 3), "oro", 2, 1)       # astas grandes
    P.pon(P.cuna((0, 26), (-10, 38), 5, 2, 3), "oro", 1, 0)
    for s in (-1, 1):                                               # aliento que abraza la hoja
        P.pon(P.caja(-62, -46, s * 7 - 1, s * 7 + 1) | P.caja(-54, -46, s * 9 - 1, s * 9 + 1), "familia", 1)
    return P.lienzo(24)


# ───────── armas conjuradas ─────────
def fuego():
    P = Perfil(-110, 22, -24, 24)
    Z, Y = P.Z, P.Y
    zq = esc(Z, 4)
    u = np.clip((-16 - zq) / 90, 0, 1)
    yc = np.round(3.2 * np.sin((-16 - zq) / 8.5) * (0.4 + u))
    medio = np.round(8.5 * (1 - u ** 1.6) + 1.2 * np.cos((-16 - zq) / 4.2))
    hoja = P.pon((np.abs(Y - yc) < medio) & (Z < -16) & (Z > -106), "lava", 1)
    r = np.abs(Y - yc) / np.maximum(medio, 1)
    P.pon(hoja, tono=np.where(r < 0.3, -3, np.where(r < 0.6, -1, 1.5))[hoja])
    costra = hoja & (ruido3((P.nz, P.ny, 1), 5, 7)[..., 0] > 0.56) & (r < 0.62)
    P.pon(costra, "carbon", tono=0)
    P.pon(hoja & (P.orilla(0, -1, hoja) | P.orilla(0, 1, hoja) | P.orilla(-1, 0, hoja)), "familia")
    # guarda de cuernos de carbón con brasas
    for s in (-1, 1):
        c = P.pon(P.cuna((-13, s * 3), (-26, s * 18), 9, 3, 3), "carbon", 2, 1)
        P.pon(c & (np.abs(Y) > 14), "lava", tono=1)
    P.pon(P.caja(-18, -10, -7, 7), "carbon", 3)
    P.pon(P.caja(-16, -12, -2, 2), "rareza", 3)
    m = P.pon(P.caja(-10, 11, -2.5, 2.5), "carbon", 2)
    P.pon(m & (((Z - Y) // 2) % 4 == 0), "lava", tono=-1)
    P.pon(P.caja(11, 15, -4, 4) | P.caja(15, 18, -2.5, 2.5), "carbon", 3, 1)
    P.pon(P.caja(12, 14, -1.5, 1.5), "rareza", 3)
    return P.lienzo(31)


def fuego_d():
    P = Perfil(-122, 22, -30, 30)
    for s in (-1, 1):
        f = P.pon(P.cuna((-22, s * 9), (-56, s * 20), 9, 2, 3), "lava", 1, 1)
        P.pon(P.caja(-48, -28, s * 14 - 1, s * 14 + 1) & f, "familia")
        P.pon(P.cuna((-20, s * 16), (-36, s * 28), 6, 2, 3), "lava", 1, 2)
    P.pon(P.caja(-118, -104, -1, 1) | P.caja(-112, -104, 1, 3) | P.caja(-110, -102, -3, -1), "familia", 1)
    return P.lienzo(32)


def hielo():
    P = Perfil(-124, 54, -20, 20)
    Z, Y = P.Z, P.Y
    asta = P.pon(P.caja(-66, 44, -2, 2), "hielo", 2, -1)
    P.pon(asta & (Y > 0), mas=2)
    P.pon(asta & ((Z // 3) % 7 == 0), mas=2)
    for k, z in enumerate((40, 14, -14, -44)):
        n = P.pon(P.caja(z - 2, z + 2, -5, 5) | P.caja(z - 4, z + 4, -3, 3), "hielo", 3, 1)
        if k % 2 == 1:
            P.pon(P.caja(z - 1, z + 1, -1.5, 1.5), "rareza", 3)
    P.pon(P.caja(44, 50, -1, 1) | P.caja(44, 47, -3, 3), "hielo", 1, 2)
    # punta: un solo carámbano con esquirlas que lo abrazan
    zq = esc(Z, 4)
    medio = np.where(zq > -70, 5, np.where(zq > -78, 8, np.clip(8 - (-78 - zq) / 4 * 0.9, 0, 8)))
    c = P.pon((np.abs(Y) < medio) & (Z < -64) & (Z > -122), "hielo", 2)
    P.pon(c & (Y > 1), mas=2)
    P.pon(c & (Y < -1), mas=-2)
    P.pon(c & (np.abs(Y) > medio - 1.2), mas=1.5)
    P.pon(c & (np.abs(Y) < medio - 3) & (Z < -100), h=1)
    P.pon(P.caja(-108, -74, -1, 1), "familia", 2)
    for s in (-1, 1):
        e = P.pon(P.cuna((-60, s * 4), (-84, s * 15), 7, 2, 2), "hielo", 1, -1.5)
        P.pon(e & P.orilla(0, s, e), mas=4)
        P.pon(P.cuna((-56, s * 3), (-66, s * 10), 5, 2, 2), "hielo", 1, 1)
    return P.lienzo(33)


def hielo_d():
    P = Perfil(-136, 54, -26, 26)
    for s in (-1, 1):
        e = P.pon(P.cuna((-70, s * 8), (-100, s * 22), 8, 2, 3), "hielo", 1, 1)
        P.pon(P.caja(-94, -78, s * 15.5 - 1, s * 15.5 + 1) & e, "familia")
    P.pon(P.caja(-134, -120, -1, 1) | P.caja(-128, -120, -2, 2), "familia", 1)
    L = P.lienzo(34, nx=31)
    cx = 15
    zi, yi = lambda z: int(z - P.z0), lambda y: int(y - P.y0)
    for s in (-1, 1):   # esquirlas hacia los lados (±X)
        for k, (x0, x1, z0, z1, g, mat) in enumerate(((3, 7, -76, -66, 3, "hielo"), (7, 11, -86, -72, 2, "hielo"), (11, 14, -94, -82, 1, "familia"))):
            a, b = (cx + x0, cx + x1 + 1) if s > 0 else (cx - x1, cx - x0 + 1)
            L.caja(a, yi(-g), zi(z0), b, yi(g), zi(z1), mat, 1 - k)
    return L


def rayo_pts():
    """Relámpago de pixel: trazos largos inclinados unidos por quiebres que regresan."""
    return [(-11, -3), (-44, 9), (-37, -7), (-78, 8), (-71, -6), (-114, 3)], [(11, 3), (34, -8), (29, 5), (52, -4)]


def rayo():
    P = Perfil(-118, 56, -18, 18)
    Z, Y = P.Z, P.Y
    ad, at = rayo_pts()
    for pts, gs in ((ad, (10, 7, 9, 6, 8)), (at, (9, 6, 7))):
        for k, (a, b) in enumerate(zip(pts, pts[1:])):
            ultimo = k == len(pts) - 2
            P.pon(P.cuna(a, b, gs[k], 1.5 if ultimo else gs[k], 3), "tormenta", 1, 4)
    cuerpo = P.hay()
    borde = P.orilla(0, 1) | P.orilla(0, -1) | P.orilla(1, 0) | P.orilla(-1, 0)
    P.pon(cuerpo & borde, mas=-4)
    for pts in (ad, at):
        for k, (a, b) in enumerate(zip(pts, pts[1:])):
            if k % 2 == 0:
                P.pon(P.barra(a, b, 3, 3) & cuerpo & ~borde, "familia")
    # empuñadura de metal de tormenta con dos guardas doradas
    m = P.pon(P.caja(-10, 10, -2.5, 2.5), "tormenta", 2, -1)
    P.pon(m & ((Z // 2) % 3 == 0), mas=-1.5)
    P.pon(P.caja(-13, -9, -7, 7) | P.caja(9, 13, -7, 7), "oro", 3)
    P.pon(P.caja(-12, -10, -1.5, 1.5) | P.caja(10, 12, -1.5, 1.5), "rareza", 3)
    return P.lienzo(35)


def rayo_d():
    P = Perfil(-126, 60, -28, 28)
    for a, b in (((-44, 9), (-60, 24)), ((-78, 8), (-94, 20)), ((-37, -7), (-54, -22)), ((-71, -6), (-86, -19)), ((34, -8), (46, -20))):
        f = P.pon(P.cuna(a, b, 7, 2, 3), "tormenta", 1, 4)
        P.pon(P.caja(b[0] - 3, b[0] + 3, b[1] - 3, b[1] + 3) & f, "rareza")
    P.pon(P.caja(-124, -112, 1, 3), "familia", 1)
    return P.lienzo(36)


def runas():
    L = Lz(40, 62, 40, (-20, -27, -20), 37)
    cx, cz, y0 = 20, 20, 27
    # puño, nudillos, pulgar, antebrazo y brazal
    PU = L.caja(cx - 14, y0 - 16, cz - 15, cx + 14, y0 + 6, cz + 15, "roca")
    for i in range(4):
        L.caja(cx - 9, y0 - 23, cz - 15 + i * 8, cx + 13, y0 - 16, cz - 15 + i * 8 + 7, "roca", 2 if i % 2 == 0 else 1)
    L.caja(cx - 16, y0 - 17, cz - 16, cx - 9, y0 - 2, cz - 7, "roca", 2)
    AN = L.caja(cx - 12, y0 + 6, cz - 12, cx + 12, y0 + 26, cz + 12, "roca", -1)
    BR = L.caja(cx - 15, y0 + 26, cz - 15, cx + 15, y0 + 32, cz + 15, "roca", 2)
    L.caja(cx - 15, y0 + 4, cz - 16, cx + 15, y0 + 8, cz + 16, "oro")
    for C, lados in ((PU, ("der", "izq", "frente", "atras")), (AN, ("der", "izq", "frente", "atras"))):
        for lado in lados:
            W, H = C.tam(lado)
            C.junta(lado, [(0, H // 2), (W - 1, H // 2)])
            C.grieta(lado, W // 3, 0, 0.4, 1, H // 2, 3 + W)
    # vetas de luz: anillo en el antebrazo y runa en el dorso (+X)
    for lado in ("der", "izq", "frente", "atras"):
        W, H = AN.tam(lado)
        M = AN.hoja(lado)
        rect(M, 0, 9, W, 2)
        pinta(AN, lado, M, "familia")
    W, H = PU.tam("der")
    M = PU.hoja("der")
    espiral(M, W // 2 - 8, 3, 16, 2)
    pinta(PU, "der", M, "familia")
    M = PU.hoja("der")
    rect(M, W // 2 - 2, 9, 4, 4)
    pinta(PU, "der", M, "rareza")
    esquinas(BR, ("der", "izq", "frente", "atras"), 6, 3)
    W, H = PU.tam("frente")
    M = PU.hoja("frente")
    cuadros(M, W // 2 - 6, 4, 12, 2)
    pinta(PU, "frente", M, mas=-3)
    return L


def runas_d():
    L = Lz(56, 84, 44, (-28, -38, -22), 38)
    cx, cz, y0 = 28, 22, 38
    for z in (-8, 8):   # picos de cristal en el codo
        for k, (x0, y, r, mat) in enumerate(((12, 26, 4, "roca"), (15, 31, 3, "familia"), (18, 37, 2, "familia"), (20, 42, 1, "familia"))):
            L.caja(cx + x0 - r, y0 + y, cz + z - r, cx + x0 + r, y0 + y + (6 if k else 5), cz + z + r, mat)
    for i in range(4):  # púas en los nudillos
        z = cz - 15 + i * 8 + 3
        L.caja(cx + 1, y0 - 26, z - 2, cx + 7, y0 - 23, z + 3, "roca", 2)
        L.caja(cx + 2, y0 - 31, z - 1, cx + 6, y0 - 26, z + 2, "familia")
        L.caja(cx + 3, y0 - 35, z, cx + 5, y0 - 31, z + 1, "familia")
    return L


def maldicion():
    P = Perfil(-100, 24, -22, 24)
    Z, Y = P.Z, P.Y
    c = (-58, 22)
    Zq, Yq = P.q(3)
    r = np.hypot(Zq - c[0], Yq - c[1])
    ang = np.degrees(np.arctan2(Yq - c[1], Zq - c[0]))      # −90 = abajo
    dentro = 26 + np.clip((-150 - ang) / 22, 0, 1) * 10          # se cierra en punta
    hoja = P.pon((r <= 36) & (r > dentro) & (ang < -36) & (ang > -172), "bronce", 1)
    P.pon(P.caja(-34, -12, -4, 3), "bronce", 1)
    todo = P.hay()
    r1 = np.hypot(Z - c[0], Y - c[1])
    P.pon(hoja & (r1 > 32), mas=2)
    P.pon(hoja & (r1 < 28.5), mas=-2)
    P.pon(hoja & (np.abs(r1 - 30.5) < 0.8) & ((np.degrees(np.arctan2(Y - c[1], Z - c[0])) // 6) % 2 == 0), "lapis", tono=1)
    P.pon(todo & (P.orilla(0, -1) | (P.orilla(-1, 0) & (Y < 6))) & (Z < -30) & (r1 > 31), "familia")
    # ojo del faraón
    P.pon(P.caja(-67, -59, -12, -6), "oro", 2, 1)
    P.pon(P.caja(-65, -61, -10.5, -7.5), "rareza", 2)
    # guarda, empuñadura con franjas y pomo
    P.pon(P.caja(-16, -10, -9, 9), "bronce", 3)
    P.pon(P.caja(-16, -10, -9, 9) & ((Y // 2) % 3 == 0), "lapis", tono=1)
    m = P.pon(P.caja(-10, 11, -2.5, 2.5), "telaVerde", 2)
    P.pon(m & ((Z // 2) % 3 == 0), mas=-1.5)
    for z in (-4, 3):
        P.pon(P.caja(z, z + 2, -3.5, 3.5), "bronce", 3)
    P.pon(P.caja(11, 16, -4.5, 4.5), "bronce", 3)
    P.pon(P.caja(16, 21, -2.5, 2.5) | P.caja(17, 20, -3.5, 3.5), "familia", 2)
    return P.lienzo(39)


def maldicion_d():
    P = Perfil(-104, 24, -24, 36)
    Z, Y = P.Z, P.Y
    c = (-58, 22)
    for ang in (-66, -96, -126):   # púas en el lomo (por dentro de la curva)
        a = np.radians(ang)
        o = (c[0] + np.cos(a) * 27, c[1] + np.sin(a) * 27)
        f = (c[0] + np.cos(a + 0.25) * 15, c[1] + np.sin(a + 0.25) * 15)
        P.pon(P.cuna(o, f, 8, 2, 3), "bronce", 1, 1)
    r1 = np.hypot(Z - c[0], Y - c[1])
    P.pon(P.hay() & (r1 < 19), "rareza")
    # cobra que se alza en la guarda
    P.pon(P.caja(-18, -12, 9, 22), "bronce", 2)
    P.pon(P.caja(-24, -10, 16, 28), "bronce", 1, 1)
    P.pon(P.caja(-28, -18, 26, 32), "bronce", 2, 1)
    P.pon(P.caja(-25, -22, 28, 30), "familia", 2)
    P.pon(P.caja(-20, -14, 18, 26) & ((Y // 2) % 2 == 0), "lapis", tono=1)
    return P.lienzo(40)


def sombra_garra():
    P = Perfil(-84, 14, -26, 16)
    pts = [(-6, 1), (-26, 6), (-45, 6), (-63, 0), (-79, -13)]
    gs = [11, 10, 8, 5, 1]
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        P.pon(P.cuna(a, b, gs[k], gs[k + 1], 3), "obsidiana", 0, 1)
    g = P.hay()
    P.pon(g & (P.orilla(0, 1)), mas=4)
    arr = np.zeros_like(g)
    arr[:, :-1] = P.orilla(0, 1)[:, 1:]
    P.pon(g & arr, mas=2)
    P.pon(g & (P.orilla(0, -1) | P.orilla(-1, 0)) & (P.Z < -24), "familia")
    return P


def copia(L, P, x0, x1, dz=0, solo=None):
    """Extruye un perfil dentro de un lienzo, entre x0 y x1."""
    si = (P.hay() if solo is None else solo).T
    for x in range(x0, x1):
        zs = slice(max(0, dz), L.m.shape[2] + min(0, dz))
        zo = slice(max(0, -dz), L.m.shape[2] - max(0, dz))
        L.m[x][:, zs][si[:, zo]] = P.m.T[:, zo][si[:, zo]]
        L.t[x][:, zs][si[:, zo]] = P.t.T[:, zo][si[:, zo]]


def sombra():
    P = sombra_garra()
    L = Lz(30, P.ny, P.nz, (-15, P.y0, P.z0), 41)
    cx = 15
    zi, yi = lambda z: int(z - P.z0), lambda y: int(y - P.y0)
    for x, dz in ((-12, 7), (-2, 0), (8, 7)):
        copia(L, P, cx + x, cx + x + 4, dz)
    C = L.caja(cx - 12, yi(-9), zi(-10), cx + 12, yi(10), zi(11), "obsidiana", 1)
    for lado in ("der", "izq", "frente", "atras"):
        W, H = C.tam(lado)
        M = C.hoja(lado)
        rect(M, 0, 4, W, 2)
        pinta(C, lado, M, "familia")
        C.grieta(lado, W // 2, 6, 0.5, 1, 10, W, hondo=4)
        v, u = np.mgrid[0:H, 0:W]
        pinta(C, lado, (v > 6) & ((u // 3 + v // 3) % 3 == 0), "telaMorada", 1)
    M = C.hoja("der")
    rect(M, C.tam("der")[0] // 2 - 2, 10, 5, 5)
    pinta(C, "der", M, "rareza")
    for x in (-12, -2, 8):   # nudillos
        L.caja(cx + x - 1, yi(10), zi(-10), cx + x + 5, yi(13), zi(-1), "obsidiana", 3)
    return L


def sombra_d():
    P = sombra_garra()
    L = Lz(30, P.ny + 16, P.nz, (-15, P.y0, P.z0), 42)
    cx = 15
    zi, yi = lambda z: int(z - P.z0), lambda y: int(y - P.y0)
    for x in (-12, -2, 8):   # espinas sobre los nudillos, hacia atrás
        for k, (y, z0, z1, mat) in enumerate(((13, -8, 0, "obsidiana"), (16, -5, 4, "obsidiana"), (19, -1, 8, "familia"), (22, 4, 11, "familia"))):
            L.caja(cx + x, yi(y), zi(z0), cx + x + 4, yi(y + 3), zi(z1), mat, 3)
    # garra del pulgar
    for k, (z0, z1, y, mat) in enumerate(((-18, -8, -11, "obsidiana"), (-28, -16, -14, "obsidiana"), (-36, -26, -18, "rareza"))):
        L.caja(cx - 15, yi(y), zi(z0), cx - 12, yi(y + 5 - k), zi(z1), mat, 3)
    return L


COSMOS_C = (-31, 0)


def cosmos():
    P = Perfil(-76, 14, -45, 45)
    Z, Y = P.Z, P.Y
    c = COSMOS_C
    Zq, Yq = P.q(3, c[0] + 1.5, 1.5)
    r = np.hypot(Zq - c[0], Yq - c[1])
    aro = P.pon((r <= 32) & (r > 26), "cosmos", 1)
    ang = np.degrees(np.arctan2(Y - c[1], Z - c[0]))
    P.pon(aro & (((ang + 11.25) // 22.5) % 2 == 0), "acero", tono=0)
    r1 = np.hypot(Z - c[0], Y - c[1])
    P.pon(aro & (np.abs(r1 - 29) < 0.8), mas=-2.5)
    for k in range(1, 8):   # ocho cuchillas menos la de la mano
        a = np.radians(k * 45)
        o = (c[0] + np.cos(a) * 30, c[1] + np.sin(a) * 30)
        f = (c[0] + np.cos(a) * 44, c[1] + np.sin(a) * 44)
        b = P.pon(P.cuna(o, f, 10, 2, 2 if k % 2 == 0 else 3), "acero" if k % 2 else "cosmos", 1, 2)
        P.pon(b & (r1 > 40), "familia" if k % 2 == 0 else "rareza")
    P.pon(P.caja(-6, 3, -8, 8) & aro, "cuero", 2)
    P.pon(P.caja(-6, 3, -8, 8) & aro & ((Y // 2) % 3 == 0), mas=-1.5)
    L = P.lienzo(43, nx=31)
    cx = 15
    zi, yi = lambda z: int(z - P.z0), lambda y: int(y - P.y0)
    # planeta con su anillo cuadrado de luz
    x, y, z = L.rejilla(3)
    pl = (x - cx - 0.5) ** 2 + (y - yi(0)) ** 2 + (z - zi(c[0])) ** 2 <= 8.2 ** 2
    L.forma(pl, "planeta")
    yy = np.arange(L.m.shape[1])[None, :, None] - yi(0)
    L.t[pl] = (np.sin(yy * 0.9) * 2 + np.zeros(L.m.shape))[pl]
    a, b = 13, 10
    X, Zz = np.arange(L.m.shape[0])[:, None] - cx, np.arange(L.m.shape[2])[None, :] - zi(c[0])
    anillo = (np.maximum(np.abs(X), np.abs(Zz + 0.5)) <= a) & (np.maximum(np.abs(X), np.abs(Zz + 0.5)) > b)
    L.m[:, yi(0), :][anillo] = NUM["rareza"]
    return L


def cosmos_d():
    P = Perfil(-84, 22, -52, 52)
    c = COSMOS_C
    Z, Y = P.Z, P.Y
    r1 = np.hypot(Z - c[0], Y - c[1])
    for k in range(1, 8):
        a = np.radians(k * 45)
        o = (c[0] + np.cos(a) * 42, c[1] + np.sin(a) * 42)
        f = (c[0] + np.cos(a) * 52, c[1] + np.sin(a) * 52)
        P.pon(P.cuna(o, f, 5, 1, 2), "familia" if k % 2 == 0 else "rareza", 1)
    Zq, Yq = P.q(3, c[0] + 1.5, 1.5)
    r = np.hypot(Zq - c[0], Yq - c[1])
    ang = np.degrees(np.arctan2(Yq - c[1], Zq - c[0]))
    arco_ = (r <= 38) & (r > 34) & ((np.abs(np.abs(ang) - 67.5) < 17) | (np.abs(np.abs(ang) - 157.5) < 17))
    P.pon(arco_, "cosmos", 1, 2)
    return P.lienzo(44)


ARMAS = dict(Espada=(espada, espada_d), Lanza=(lanza, lanza_d), Martillo=(martillo, martillo_d), Alba=(alba, alba_d), Arco=(arco, arco_d), Guadana=(guadana, guadana_d), Dragon=(dragon, dragon_d),
             Fuego=(fuego, fuego_d), Hielo=(hielo, hielo_d), Rayo=(rayo, rayo_d), Runas=(runas, runas_d), Maldicion=(maldicion, maldicion_d), Sombra=(sombra, sombra_d), Cosmos=(cosmos, cosmos_d))
TOPES = dict(cuerpo=900, despierta=450, gema=350, objeto=300)


# ───────── reliquias que flotan sobre la palma (26 cubitos ≈ 1.6 studs, centro en el origen) ─────────
def cubo(n=34, sem=1):
    L = Lz(n, n, n, (-n / 2, -n / 2, -n / 2), sem)
    return L, n // 2


CUATRO = ("der", "izq", "frente", "atras")


def gema_fuego():
    L, c = cubo(34, 51)
    B = L.caja(c - 8, c - 13, c - 8, c + 8, c - 6, c + 8, "carbon")
    L.caja(c - 10, c - 10, c - 10, c + 10, c - 7, c + 10, "carbon", 1)
    F1 = L.caja(c - 7, c - 6, c - 7, c + 7, c + 1, c + 7, "lava", -1)
    F2 = L.caja(c - 5, c + 1, c - 4, c + 4, c + 7, c + 5, "lava", 1)
    F3 = L.caja(c - 2, c + 7, c - 3, c + 2, c + 13, c + 1, "lava", 3)
    L.caja(c + 4, c + 1, c - 6, c + 7, c + 5, c - 3, "lava", 2)
    L.caja(c - 7, c + 1, c + 3, c - 4, c + 4, c + 7, "lava", 2)
    for C, w in ((F1, 2), (F2, 2)):
        for lado in CUATRO:
            W, H = C.tam(lado)
            M = C.hoja(lado)
            rect(M, W // 2 - w, 1, w * 2, H - 1)
            pinta(C, lado, M, "familia")
            M = C.hoja(lado)
            rect(M, 0, H - 2, W, 2)
            pinta(C, lado, M, mas=-2)
    M = F3.hoja("arriba")
    rect(M, 1, 1, 2, 2)
    pinta(F3, "arriba", M, "rareza")
    for lado in CUATRO:
        W, H = B.tam(lado)
        B.grieta(lado, W // 2, 0, 0.4, 1, 6, W, hondo=5)
    return L


def gema_hielo():
    L, c = cubo(34, 52)
    for (x, z, r, y0, y1, t) in ((0, 0, 4, -13, 9, 0), (-6, 3, 3, -11, 2, -1), (6, -4, 3, -12, -1, 1), (3, 7, 2, -9, 5, 2), (-4, -7, 2, -10, -3, 1)):
        C = L.caja(c + x - r, c + y0, c + z - r, c + x + r, c + y1, c + z + r, "hielo", t)
        L.caja(c + x - r + 1, c + y1, c + z - r + 1, c + x + r - 1, c + y1 + 2, c + z + r - 1, "hielo", t + 2)
        if r > 3:
            L.caja(c + x - 1, c + y1 + 2, c + z - 1, c + x + 1, c + y1 + 4, c + z + 1, "hielo", 3)
            for lado in CUATRO:
                M = C.hoja(lado)
                rect(M, 3, 3, 2, 12)
                pinta(C, lado, M, "familia")
                M = C.hoja(lado)
                rect(M, 0, 0, 2, 22)
                pinta(C, lado, M, mas=2)
    C = L.caja(c - 9, c - 14, c - 9, c + 9, c - 11, c + 9, "hielo", -2)
    M = C.hoja("arriba")
    pinta(C, "arriba", M | True, mas=0)
    L.caja(c + 6, c - 1, c - 5, c + 8, c + 1, c - 3, "rareza")
    return L


def gema_rayo():
    L, c = cubo(34, 53)
    r = 11
    # jaula de metal de tormenta: las doce aristas de un cubo, con esquinas de oro pintadas
    for e in range(3):
        for a in (-r, r - 3):
            for b in (-r, r - 3):
                lo, hi = [c - r] * 3, [c + r] * 3
                o = [x for x in range(3) if x != e]
                lo[o[0]], hi[o[0]] = c + a, c + a + 3
                lo[o[1]], hi[o[1]] = c + b, c + b + 3
                L.caja(*lo, *hi, "tormenta", 1 if e == 1 else 0)
    T = Caras(L, (c - r, c - r, c - r, c + r, c + r, c + r))
    for lado in LADOS:
        v, u = np.mgrid[0:22, 0:22]
        pinta(T, lado, (np.minimum(u, 21 - u) < 4) & (np.minimum(v, 21 - v) < 4), "oro", 0)
    L.caja(c - 5, c - 5, c - 5, c + 5, c + 5, c + 5, "familia")
    L.caja(c - 2, c - 8, c - 2, c + 2, c + 8, c + 2, "rareza")
    return L


def gema_runas():
    L, c = cubo(34, 54)
    b = (c - 11, c - 11, c - 11, c + 11, c + 11, c + 11)
    C = L.caja(*b, "piedra")
    for lado in LADOS:
        W, H = C.tam(lado)
        M = C.hoja(lado)
        marco(M, 5, 5, 12, 12, 2)
        pinta(C, lado, M, "familia")
        M = C.hoja(lado)
        rect(M, 9, 9, 4, 4)
        pinta(C, lado, M, "rareza")
        M = C.hoja(lado)
        marco(M, 3, 3, 16, 16, 1)
        pinta(C, lado, M, mas=-3)
        if lado in CUATRO:
            C.grieta(lado, 4 + (W * 3) % 7, 0, 0.3, 1, 9, W + len(lado))
    esquinas(C, LADOS, 6, 2)
    v, u = np.mgrid[0:22, 0:22]
    pinta(C, "arriba", (u < 9) & (v > 14) & ((u + v) % 5 != 0), "musgo", 0)
    largo = np.array([4, 7, 3, 6, 2, 5])[(np.arange(22) // 2) % 6][None, :]
    pinta(C, "frente", (u > 12) & (v < largo), "musgo", 0)
    pinta(C, "izq", (u < 9) & (v < largo), "musgo", 1)
    return L


def gema_maldicion():
    """Calavera de faraón: hueso, tocado de franjas y ojos de luz."""
    L, c = cubo(34, 55)
    K = L.caja(c - 10, c - 4, c - 10, c + 10, c + 11, c + 10, "hueso")
    L.caja(c - 8, c + 11, c - 8, c + 8, c + 13, c + 8, "hueso", 1)
    Q = L.caja(c - 7, c - 11, c - 10, c + 7, c - 4, c + 4, "hueso", -1)
    # frente = −Z: cuencas hundidas con luz al fondo, nariz y dientes pintados
    for x in (-7, 2):
        L.caja(c + x, c + 0, c - 10, c + x + 5, c + 5, c - 8, None)
        L.caja(c + x, c + 0, c - 8, c + x + 5, c + 5, c - 7, "familia")
    M = K.hoja("frente")
    rect(M, 9, 11, 2, 3)
    pinta(K, "frente", M, "hierro", -2)
    M = Q.hoja("frente")
    for u in range(1, 13, 3):
        rect(M, u, 2, 1, 4)
    pinta(Q, "frente", M, "hierro", -2)
    M = Q.hoja("frente")
    rect(M, 0, 0, 14, 1)
    pinta(Q, "frente", M, mas=-3)
    # tocado: franjas de oro y lapis en la tapa y los lados
    for lado in ("der", "izq", "atras", "frente"):
        W, H = K.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(K, lado, (v < 4), "oro", 0)
        pinta(K, lado, (v < 4) & (u % 4 < 2), "lapis", 1)
    v, u = np.mgrid[0:16, 0:16]
    T = Caras(L, (c - 8, c + 11, c - 8, c + 8, c + 13, c + 8))
    pinta(T, "arriba", (u % 4 < 2), "lapis", 1)
    pinta(T, "arriba", (u % 4 >= 2), "oro", 0)
    M = K.hoja("frente")
    rect(M, 9, 0, 2, 4)
    pinta(K, "frente", M, "rareza")
    for lado in ("der", "izq"):
        K.grieta(lado, 8, 5, 0.6, 1, 9, 3)
    return L


def gema_sombra():
    """Eclipse: disco negro con corona de luz."""
    P = Perfil(-17, 17, -17, 17)
    Z, Y = P.Z, P.Y
    Zq, Yq = P.q(2)
    r = np.hypot(Zq, Yq)
    P.pon(r <= 13.2, "familia", 0)
    for a, b in (((0, 12), (0, 16.5)), ((0, -12), (0, -16.5)), ((12, 0), (16.5, 0)), ((-12, 0), (-16.5, 0))):
        P.pon(P.cuna(a, b, 4, 2, 2), "familia", 0)
    d = P.pon(r <= 10.2, "obsidiana", 3)
    P.pon(d & (np.hypot(Z + 3, Y - 3) < 5), mas=2)
    P.pon(d & (np.hypot(Z, Y) > 8.5), mas=3)
    P.pon(P.caja(7, 11, 7, 11), "rareza", 2)
    return P.lienzo(56)


def gema_cosmos():
    """Agujero negro: bola oscura con un aro de luz acostado y otro de pie."""
    L, c = cubo(34, 57)
    x, y, z = L.rejilla(3)
    b = (x - c) ** 2 + (y - c) ** 2 + (z - c) ** 2 <= 7.6 ** 2
    L.forma(b, "cosmos", -2)
    X, Z = np.arange(34)[:, None] - c + 0.5, np.arange(34)[None, :] - c + 0.5
    d2 = np.maximum(np.abs(X), np.abs(Z))
    for y_ in (c - 1, c):
        L.m[:, y_, :][(d2 <= 13) & (d2 > 10)] = NUM["familia"]
        L.m[:, y_, :][(d2 <= 10) & (d2 > 8) & (L.m[:, y_, :] == 0)] = NUM["planeta"]
    aro = (d2 <= 11) & (d2 > 9)
    L.m[:, :, c][aro & (L.m[:, :, c] == 0)] = NUM["rareza"]   # aro de pie (plano XY)
    return L


GEMAS = dict(GemaFuego=gema_fuego, GemaHielo=gema_hielo, GemaRayo=gema_rayo, GemaRunas=gema_runas, GemaMaldicion=gema_maldicion, GemaSombra=gema_sombra, GemaCosmos=gema_cosmos)


# ───────── objetos de mano (origen = empuñadura, el objeto hacia −Z) ─────────
def pocion(vida):
    L = Lz(26, 26, 40, (-13, -13, -34), 61 + vida)
    c = 13
    zi = lambda z: int(z + 34)
    if vida:   # frasco redondo con corazón
        C = L.caja(c - 8, c - 8, zi(-20), c + 8, c + 8, zi(-4), "vidrio")
        L.caja(c - 6, c - 6, zi(-22), c + 6, c + 6, zi(-2), "vidrio", -1)
        N = L.caja(c - 3, c - 3, zi(-27), c + 3, c + 3, zi(-22), "vidrio", 1)
        L.caja(c - 4, c - 4, zi(-28), c + 4, c + 4, zi(-26), "oro")
        L.caja(c - 2, c - 2, zi(-31), c + 2, c + 2, zi(-28), "madera", 1)
        dib = letras("""
.##.##.
#######
#######
.#####.
..###..
...#...""")
    else:      # botella alta de energía con rayo
        C = L.caja(c - 6, c - 6, zi(-22), c + 6, c + 6, zi(-2), "vidrio")
        L.caja(c - 7, c - 7, zi(-5), c + 7, c + 7, zi(-2), "oro")
        L.caja(c - 7, c - 7, zi(-23), c + 7, c + 7, zi(-20), "oro")
        N = L.caja(c - 2, c - 2, zi(-28), c + 2, c + 2, zi(-23), "vidrio", 1)
        L.caja(c - 3, c - 3, zi(-31), c + 3, c + 3, zi(-28), "madera", 1)
        dib = letras("""
...##
..##.
.###.
.###.
.##..
##...""")
    for lado in ("der", "izq", "arriba", "abajo"):
        W, H = C.tam(lado)
        if lado in ("der", "izq"):     # u = z, v = y
            D = np.rot90(dib, 1 if lado == "der" else -1) if not vida else dib
            M = C.hoja(lado)
            h_, w_ = D.shape
            M[(H - h_) // 2:(H - h_) // 2 + h_, (W - w_) // 2:(W - w_) // 2 + w_] = D
        else:
            M = C.hoja(lado)
            rect(M, 4, 5, W - 8, H - 10) if vida else rect(M, 4, 7, W - 8, H - 13)
        pinta(C, lado, M, "familia")
        v, u = np.mgrid[0:H, 0:W]
        pinta(C, lado, ((u == 1) | (v == 1)) & ~M, mas=2)
    return L


def amuleto():
    """Escudo de piedra con marco de oro y un ojo de luz; se presenta de frente (−Z)."""
    L = Lz(26, 30, 12, (-13, -15, -17), 63)
    c, cy = 13, 15
    A = L.caja(c - 9, cy - 7, 2, c + 9, cy + 9, 8, "piedra")
    L.caja(c - 7, cy - 10, 2, c + 7, cy - 7, 8, "piedra", -1)
    L.caja(c - 4, cy - 13, 2, c + 4, cy - 10, 8, "piedra", -2)
    L.caja(c - 3, cy + 9, 3, c + 3, cy + 12, 7, "oro")
    L.caja(c - 1, cy + 10, 3, c + 1, cy + 11, 7, None)
    for lado in ("frente", "atras"):
        W, H = A.tam(lado)
        M = A.hoja(lado)
        marco(M, 0, 0, W, H, 2)
        pinta(A, lado, M, "oro", 0)
        M = A.hoja(lado)
        marco(M, 5, 4, 8, 8, 2)
        pinta(A, lado, M, "familia")
        M = A.hoja(lado)
        rect(M, 8, 7, 2, 2)
        pinta(A, lado, M, "rareza")
        A.grieta(lado, 4, 2, 0.6, 1, 8, 2)
    return L


def piedra_regreso():
    """Laja de piedra con la espiral del regreso encendida y musgo."""
    L = Lz(26, 32, 12, (-13, -16, -17), 64)
    c, cy = 13, 16
    A = L.caja(c - 9, cy - 11, 2, c + 9, cy + 11, 8, "roca")
    L.caja(c - 7, cy + 11, 2, c + 6, cy + 13, 8, "roca", 1)
    L.caja(c - 6, cy - 13, 2, c + 8, cy - 11, 8, "roca", -1)
    for lado in ("frente", "atras"):
        M = A.hoja(lado)
        espiral(M, 2, 4, 14, 2, espejo=lado == "atras")
        pinta(A, lado, M, "familia")
        v, u = np.mgrid[0:22, 0:18]
        largo = np.array([3, 5, 2, 4, 6, 2])[(np.arange(18) // 2) % 6][None, :]
        pinta(A, lado, (v < largo) & (u > 8) & ~M, "musgo", 0)
        A.grieta(lado, 13, 12, -0.5, 1, 9, 6)
    return L


OBJETOS = dict(PocionVida=lambda: pocion(True), PocionEnergia=lambda: pocion(False), Amuleto=amuleto, PiedraRegreso=piedra_regreso)


# ═════════════════════════ EQUIPO ═════════════════════════
def casco_guardian():
    """Corona de piedra del Guardián: bloque con runas turquesa, cresta con corazón dorado y musgo."""
    L = Lz(40, 44, 40, (-20, -18, -20), 71)
    c, y0 = 20, 18
    K = L.caja(c - 13, y0 - 5, c - 13, c + 13, y0 + 13, c + 13, "piedra")
    L.caja(c - 10, y0 - 12, c - 10, c + 10, y0 + 10, c + 10, None)          # la cabeza
    L.caja(c - 9, y0 - 12, c - 14, c + 9, y0 + 5, c - 9, None)              # la cara
    N = L.caja(c - 11, y0 - 11, c + 10, c + 11, y0 - 5, c + 13, "piedra", -1)   # nuca
    for s in (-1, 1):                                                       # mejillas
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        L.caja(x0, y0 - 9, c - 6, x1, y0 - 5, c + 13, "piedra", -1)
    T = L.caja(c - 9, y0 + 13, c - 9, c + 9, y0 + 16, c + 9, "piedra", 1)
    CR = L.caja(c - 4, y0 + 5, c - 16, c + 4, y0 + 20, c - 13, "piedra", 1)  # cresta
    M = CR.hoja("frente")
    marco(M, 2, 3, 4, 4, 1)
    rect(M, 3, 9, 2, 5)
    pinta(CR, "frente", M, "turquesa")
    M = CR.hoja("frente")
    rect(M, 3, 4, 2, 2)
    pinta(CR, "frente", M, "amarillo")
    for lado in ("der", "izq", "atras"):
        W, H = K.tam(lado)
        M = K.hoja(lado)
        cuadros(M, W // 2 - 5, 3, 10, 2)
        pinta(K, lado, M, "turquesa")
        K.junta(lado, [(0, 12), (W - 1, 12)])
        K.grieta(lado, 5, 0, 0.4, 1, 10, W)
        v, u = np.mgrid[0:H, 0:W]
        largo = np.array([3, 6, 2, 5, 8, 3, 4])[(np.arange(W) // 2) % 7][None, :]
        pinta(K, lado, (v < largo) & (u < 10), "musgo", 0)
    esquinas(K, ("der", "izq", "atras", "frente"), 6, 2)
    v, u = np.mgrid[0:18, 0:18]
    pinta(T, "arriba", ((u // 3 + v // 3) % 3 != 0) & (u > 6), "musgo", 1)
    L.caja(c + 3, y0 + 16, c + 1, c + 8, y0 + 18, c + 7, "musgo", 2)
    return L


def casco_faraon():
    """Nemes: tela de franjas lapis y oro, cobra en la frente con ojo verde."""
    L = Lz(44, 46, 40, (-22, -22, -20), 72)
    c, y0 = 22, 22
    K = L.caja(c - 12, y0 + 2, c - 12, c + 12, y0 + 13, c + 13, "lapis")
    L.caja(c - 10, y0 + 13, c - 10, c + 10, y0 + 15, c + 11, "lapis", 1)
    B = L.caja(c - 12, y0 - 14, c + 10, c + 12, y0 + 2, c + 13, "lapis")           # nuca
    partes = [K, B]
    for s in (-1, 1):                                                          # caídas que se abren sobre los hombros
        x0, x1 = (c + 10, c + 14) if s > 0 else (c - 14, c - 10)
        partes.append(L.caja(x0, y0 - 8, c - 9, x1, y0 + 2, c + 13, "lapis"))
        x0, x1 = (c + 11, c + 17) if s > 0 else (c - 17, c - 11)
        partes.append(L.caja(x0, y0 - 17, c - 10, x1, y0 - 8, c + 8, "lapis"))
        x0, x1 = (c + 9, c + 14) if s > 0 else (c - 14, c - 9)
        partes.append(L.caja(x0, y0 - 15, c - 13, x1, y0 + 6, c - 9, "lapis"))
    L.caja(c - 10, y0 - 12, c - 10, c + 10, y0 + 10, c + 10, None)
    L.caja(c - 9, y0 - 12, c - 14, c + 9, y0 + 6, c - 9, None)
    for C in partes:
        for lado in ("der", "izq", "frente", "atras"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            yy = C.c[4] - 1 - v
            pinta(C, lado, (yy % 5 < 2), "oro", 0)
    v, u = np.mgrid[0:21, 0:20]
    T = Caras(L, (c - 10, y0 + 13, c - 10, c + 10, y0 + 15, c + 11))
    pinta(T, "arriba", (u % 5 < 2), "oro", 0)
    F = L.caja(c - 12, y0 + 6, c - 13, c + 12, y0 + 10, c - 12, "oro", 1)          # banda de la frente
    U = L.caja(c - 2, y0 + 6, c - 16, c + 2, y0 + 17, c - 13, "oro")               # cobra
    L.caja(c - 4, y0 + 12, c - 15, c + 4, y0 + 18, c - 13, "oro", 1)
    M = hoja(8, 6)
    rect(M, 3, 1, 2, 2)
    pinta(Caras(L, (c - 4, y0 + 12, c - 15, c + 4, y0 + 18, c - 13)), "frente", M, "verdeLuz")
    M = hoja(8, 6)
    rect(M, 1, 3, 1, 3), rect(M, 6, 3, 1, 3)
    pinta(Caras(L, (c - 4, y0 + 12, c - 15, c + 4, y0 + 18, c - 13)), "frente", M, "lapis", 1)
    return L


def casco_guerra():
    """Yelmo de bronce del Dios de la Guerra: cresta, nasal, mejillas y dos cuernos que suben; brasa en la frente."""
    L = Lz(60, 50, 60, (-30, -20, -30), 73)
    c, y0 = 30, 20
    K = L.caja(c - 13, y0 + 1, c - 13, c + 13, y0 + 12, c + 13, "bronce", -1)
    L.caja(c - 11, y0 + 12, c - 11, c + 11, y0 + 15, c + 11, "bronce", 0)
    L.caja(c - 10, y0 - 12, c - 10, c + 10, y0 + 10, c + 10, None)
    L.caja(c - 9, y0 - 12, c - 14, c + 9, y0 + 5, c - 9, None)
    L.caja(c - 14, y0 + 1, c - 14, c + 14, y0 + 3, c + 14, "oro")                  # filo del borde
    L.caja(c - 10, y0 - 12, c - 10, c + 10, y0 + 3, c + 10, None)
    L.caja(c - 9, y0 - 12, c - 15, c + 9, y0 + 3, c - 9, None)
    N = L.caja(c - 12, y0 - 10, c + 10, c + 12, y0 + 1, c + 13, "bronce", -1)      # nuca
    for s in (-1, 1):                                                          # mejillas
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        Q = L.caja(x0, y0 - 11, c - 11, x1, y0 + 1, c + 2, "bronce", -1)
        lado = "der" if s > 0 else "izq"
        M = Q.hoja(lado)
        marco(M, 0, 0, 13, 12, 1)
        pinta(Q, lado, M, "oro", 0)
    L.caja(c - 2, y0 - 6, c - 14, c + 2, y0 + 5, c - 12, "oro", -1)                # nasal
    CR = L.caja(c - 2, y0 + 12, c - 15, c + 2, y0 + 20, c + 14, "oro")             # cresta
    L.caja(c - 2, y0 + 17, c - 15, c + 2, y0 + 20, c - 9, None)
    L.caja(c - 1, y0 + 20, c - 6, c + 1, y0 + 24, c + 12, "telaRoja", 1)
    G = L.caja(c - 3, y0 + 5, c - 15, c + 3, y0 + 11, c - 13, "oro", 1)            # brasa
    M = G.hoja("frente")
    rect(M, 1, 1, 4, 4)
    pinta(G, "frente", M, "fuegoLuz")
    for s in (-1, 1):                                                          # cuernos
        def xx(a, b):
            return (c + a, c + b) if s > 0 else (c - b, c - a)
        for k, (a, b, ya, yb, r) in enumerate(((13, 21, 4, 10, 3), (18, 24, 8, 16, 3), (21, 26, 14, 22, 2), (23, 26, 21, 27, 1))):
            L.caja(xx(a, b)[0], y0 + ya, c - r, xx(a, b)[1], y0 + yb, c + r, "hueso", -2 + k)
        L.caja(xx(24, 26)[0], y0 + 27, c - 1, xx(24, 26)[1], y0 + 30, c + 1, "fuegoLuz")
        L.caja(xx(12, 15)[0], y0 + 3, c - 4, xx(12, 15)[1], y0 + 11, c + 4, "oro")
    for lado in ("der", "izq", "atras"):
        W, H = K.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(K, lado, (u % 6 == 2) & (v == 8), "oro", 2)
        K.grieta(lado, 7, 0, 0.5, 1, 8, W + 1)
    return L


def hombrera_guardian():
    L = Lz(34, 30, 30, (-14, -10, -15), 74)
    cx, y0, cz = 14, 10, 15
    A = L.caja(cx - 10, y0 + 4, cz - 12, cx + 14, y0 + 15, cz + 12, "piedra")
    Bq = L.caja(cx + 9, y0 - 5, cz - 10, cx + 16, y0 + 6, cz + 10, "piedra", -1)
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)          # el brazo
    T = L.caja(cx - 6, y0 + 15, cz - 8, cx + 10, y0 + 18, cz + 8, "piedra", 1)
    for lado in ("frente", "atras"):
        W, H = A.tam(lado)
        M = A.hoja(lado)
        cuadros(M, W // 2 - 4, 1, 9, 2)
        pinta(A, lado, M, "turquesa")
        A.grieta(lado, 4, 0, 0.4, 1, 8, 4)
    M = Bq.hoja("der")
    marco(M, 6, 2, 8, 8, 2)
    pinta(Bq, "der", M, "turquesa")
    M = A.hoja("der")
    rect(M, 11, 4, 2, 2)
    pinta(A, "der", M, "amarillo")
    esquinas(A, ("frente", "atras", "der"), 6, 2)
    v, u = np.mgrid[0:16, 0:16]
    pinta(T, "arriba", ((u // 2 + v // 3) % 3 != 0), "musgo", 1)
    for lado in ("frente", "atras", "der"):
        W, H = A.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        largo = np.array([2, 5, 3, 6, 2, 4])[(np.arange(W) // 2) % 6][None, :]
        pinta(A, lado, (v < largo) & (u > W - 9), "musgo", 0)
    return L


def hombrera_guerra():
    L = Lz(40, 36, 30, (-14, -10, -15), 75)
    cx, y0, cz = 14, 10, 15
    for k, (x0, x1, ya, yb, r) in enumerate(((-9, 12, 9, 14, 12), (4, 17, 4, 10, 11), (10, 21, -2, 5, 10))):
        C = L.caja(cx + x0, y0 + ya, cz - r, cx + x1, y0 + yb, cz + r, "bronce", -k * 0.5)
        L.caja(cx + x1 - 1, y0 + ya - 1, cz - r - 1, cx + x1 + 1, y0 + ya + 2, cz + r + 1, "oro")
        for lado in ("frente", "atras"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            pinta(C, lado, (v == H - 1), "oro", -1)
            pinta(C, lado, (u % 4 == 1) & (v == 1), "oro", 2)
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)
    for k, (x, y, r) in enumerate(((4, 14, 3), (5, 18, 2), (6, 22, 1))):        # púa
        L.caja(cx + x - r, y0 + y, cz - r, cx + x + r, y0 + y + 4, cz + r, "hueso" if k < 2 else "fuegoLuz", k - 2)
    for s in (-1, 1):
        z0, z1 = (cz + 12, cz + 14) if s > 0 else (cz - 14, cz - 12)
        G = L.caja(cx - 3, y0 + 8, z0, cx + 5, y0 + 15, z1, "oro", 1)
        lado = "atras" if s > 0 else "frente"
        M = G.hoja(lado)
        rect(M, 2, 2, 4, 3)
        pinta(G, lado, M, "fuegoLuz")
    return L


def collar_faraon():
    """Usej: collar ancho de franjas de oro, lapis y turquesa con escarabajo; alas sobre los hombros."""
    L = Lz(64, 34, 28, (-32, -8, -14), 76)
    cx, cz = 32, 14
    y = lambda v: int(v + 8)
    filas_ = []
    R = L.caja(cx - 17, y(10), cz - 10, cx + 17, y(14), cz + 10, "oro")
    L.caja(cx - 7, y(10), cz - 7, cx + 7, y(15), cz + 7, None)                 # el cuello
    for k, (w, a, b, mat) in enumerate(((16, 6, 10, "lapis"), (13, 2, 6, "oro"), (9, -2, 2, "lapis"), (5, -6, -2, "oro"))):
        filas_.append((L.caja(cx - w, y(a), cz - 11, cx + w, y(b), cz - 8, mat), "frente", k))
        L.esconder("atras", np.zeros(L.m.shape, bool))
    for k, (w, a, b, mat) in enumerate(((16, 6, 10, "lapis"), (11, 2, 6, "oro"))):
        filas_.append((L.caja(cx - w, y(a), cz + 8, cx + w, y(b), cz + 11, mat), "atras", k))
    for C, lado, k in filas_:
        W, H = C.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(C, lado, (u % 4 == 1) & (v > 0), "turquesaMate" if k % 2 == 0 else "rojo", 1)
        pinta(C, lado, (v == 0), "oro", 2)
    for s in (-1, 1):                                                          # alas sobre los hombros
        def xx(a, b):
            return (cx + a, cx + b) if s > 0 else (cx - b, cx - a)
        for k, (a, b, ya, yb, r, mat) in enumerate(((17, 24, 11, 14, 9, "lapis"), (22, 29, 9, 12, 8, "oro"), (27, 32, 7, 10, 6, "lapis"))):
            C = L.caja(xx(a, b)[0], y(ya), cz - r, xx(a, b)[1], y(yb), cz + r, mat, 0)
            v, u = np.mgrid[0:2 * r, 0:b - a]
            pinta(C, "arriba", (v % 4 == 1), "oro" if mat == "lapis" else "lapis", 1)
    E = L.caja(cx - 4, y(-3), cz - 13, cx + 4, y(5), cz - 11, "oro", 1)           # escarabajo
    M = E.hoja("frente")
    rect(M, 2, 2, 4, 4)
    pinta(E, "frente", M, "verdeLuz")
    # lo que queda dentro del torso no se dibuja
    tapa = np.zeros(L.m.shape, bool)
    tapa[:, :, cz - 8:cz + 8] = True
    L.esconder("atras", tapa & (np.arange(L.m.shape[2])[None, None, :] < cz))
    L.esconder("frente", tapa & (np.arange(L.m.shape[2])[None, None, :] >= cz))
    return L


material("turquesaMate", Material(["#0B4A55", "#0F7480", "#17A3A6", "#3FD0C4", "#8DEEDD"], 2, 0.1, 0.4, 0.4))
ANCHOS = (30, 32, 36, 38, 40, 44)


def capa_dibujo(cual):
    """El dibujo completo de la espalda: material, tono y relieve en una hoja de 44 × 74 (u al centro, v hacia abajo)."""
    W, H = 44, 82
    m = np.zeros((H, W), np.uint8)
    t = np.zeros((H, W), np.float32)
    alto = np.zeros((H, W), np.int8)
    v, u = np.mgrid[0:H, 0:W]
    x = u - 21.5
    ancho = np.array(ANCHOS)[np.clip(v // 12, 0, 5)]
    tela, orilla = dict(Guardian=("telaVerde", "piedra"), Faraon=("lapis", "oro"), Guerra=("telaMorada", "bronce"))[cual]
    cuerpo = np.abs(x) < ancho / 2
    m[cuerpo] = NUM[tela]
    t[cuerpo] = (-(v // 12) * 0.35)[cuerpo]
    pl = cuerpo & (((x + 30) // 4).astype(int) % 3 == 0)          # pliegues
    t[pl] -= 1
    t[cuerpo & (((x + 31) // 4).astype(int) % 3 == 0)] += 0.6
    bor = cuerpo & (np.abs(x) > ancho / 2 - 2)
    m[bor] = NUM[orilla]
    t[bor] = 0

    def pon(M, mat, tono=0, rel=0):
        M = M & cuerpo
        m[M], t[M], alto[M] = NUM[mat], tono, rel

    if cual == "Guardian":
        pon(v < 5, "piedra", 0, 1)                                 # hombros de piedra con musgo
        pon((v < 5) & (v > 0) & (((u // 3) % 4) == 0), "piedra", -3, 1)
        largo = np.array([3, 6, 9, 4, 7, 2, 8, 5])[(u // 2) % 8]
        pon((v >= 5) & (v < 5 + largo) & ((u < 16) | (u > 33)), "musgo", 0)
        pon((v >= 5) & (v < 6 + largo // 3), "musgo", 1)
        R = np.zeros((H, W), bool)                                 # runa: cuadros y un colgante escalonado
        cuadros(R, 12, 20, 20, 3)
        rect(R, 14, 46, 16, 3), rect(R, 17, 49, 10, 3), rect(R, 20, 52, 4, 3)
        pon(R, "turquesa")
        G = np.zeros((H, W), bool)
        marco(G, 9, 17, 26, 26, 1)
        pon(G, "oro", 0)
        ped = (v > 62) & (((u // 4) % 2 == 0) | (v < 66))
        pon((v > 60) & (((u + v) // 3) % 4 == 0), "musgo", -1)
    elif cual == "Faraon":
        pon(np.abs(np.abs(x) - 9) < 1.5, "oro", 0)                 # franjas
        pon(v < 4, "oro", 1, 1)
        pon((v < 4) & (u % 4 < 2), "lapis", 1, 1)
        E = letras("""
....##..........##....
..####....##....####..
.######..####..######.
#######.######.#######
######..######..######
.####...######...####.
..##....######....##..
.........####.........
........##..##........
.......##....##.......""", 2)
        P = np.zeros((H, W), bool)
        pegar(P, E, 0, 14)
        pon(P, "oro", 1, 0)
        pon(P & (np.abs(x) > 6) & ((u // 2) % 2 == 0), "oro", -2, 0)
        pon(P & (np.abs(x) < 6) & (v > 17) & (v < 30), "oro", 2, 1)
        Gm = np.zeros((H, W), bool)
        rect(Gm, 20, 22, 4, 4)
        pon(Gm, "verdeLuz", 0, 1)
        D = np.zeros((H, W), bool)                                 # disco solar sobre el escarabajo
        rect(D, 19, 8, 6, 5)
        pon(D, "rojo", 1)
        pon((v > 66) & (v < 71), "oro", 0, 1)
        pon((v > 66) & (v < 71) & (u % 4 < 2), "turquesaMate", 1, 1)
        pon((v > 40) & (v < 60) & (np.abs(x) < 6) & ((v // 3) % 2 == 0) & (np.abs(x) > 1), "oro", -1)
    else:
        pon(v < 4, "bronce", 0, 1)
        pon((v < 4) & (u % 6 == 2) & (v == 2), "oro", 2, 1)
        r = np.hypot(esc(x, 2), esc(v - 30.0, 2))
        pon(r <= 13, "fuegoLuz")
        pon(r <= 10.5, "obsidiana", 0, 1)
        pon((r <= 10.5) & (np.hypot(x + 3, v - 27) < 4), "obsidiana", 2, 1)
        for du, dv in ((0, 1), (0, -1), (1, 0), (-1, 0)):         # los ocho picos de la corona: cuatro derechos…
            pon((np.abs(x - du * 16) < (1.5 if du == 0 else 2.5)) & (np.abs(v - 30 - dv * 16) < (1.5 if dv == 0 else 2.5)), "bronce", 2)
        for du, dv in ((1, 1), (1, -1), (-1, 1), (-1, -1)):       # …y cuatro en diagonal
            pon((np.abs(x - du * 11.5) < 1.6) & (np.abs(v - 30 - dv * 11.5) < 1.6), "bronce", 2)
        for k in range(4):                                         # lágrimas de fuego que caen del eclipse
            pon((np.abs(x) < 4 - k) & (v >= 50 + k * 4) & (v < 54 + k * 4), "bronce", 1 - k * 0.5)
        pon((np.abs(x) < 1) & (v >= 51) & (v < 60), "rojo", 2)
    return m, t, alto


def capa(cual, i):
    """Tira i (1–6): origen = centro de su borde de arriba, cuelga hacia −Y, el dibujo mira a +Z. 12 cubitos de dibujo + 1 de traslape arriba y abajo."""
    m, t, alto = capa_dibujo(cual)
    w = ANCHOS[i - 1]
    cola = 8 if i == 6 else 0
    L = Lz(46, 14 + cola, 6, (-23, -13 - cola, -1.5), 80 + i)
    v0 = (i - 1) * 12
    for dv in range(-1, 13 + cola):
        v = v0 + dv
        if not 0 <= v < 82:
            continue
        y = 13 + cola - (dv + 1)
        for u in range(44):
            if not m[v, u]:
                continue
            if dv >= 12 and i == 6:      # orilla de abajo: picos / flecos
                k = (u - 1) // 6
                tope = {"Guardian": (3, 7, 4, 8, 2, 6, 5), "Faraon": (2, 2, 2, 2, 2, 2, 2), "Guerra": (8, 4, 8, 4, 8, 4, 8)}[cual][k % 7]
                if dv - 12 >= tope or (cual == "Guerra" and abs((u - 1) % 6 - 2.5) > (2.6 if dv - 12 < tope // 2 else 1.1)):
                    continue
            x = 1 + u
            L.m[x, y, 0:3 + alto[v, u]] = m[v, u]
            L.t[x, y, 0:3 + alto[v, u]] = t[v, u]
            if MATERIALES[NOMBRES[m[v, u]]].luz:     # la luz sólo en la cara del dibujo
                L.m[x, y, 0:2] = NUM[dict(Guardian="telaVerde", Faraon="lapis", Guerra="telaMorada")[cual]]
    return L


# ───────────── equipo de Alba, la Espada Viviente: marfil + oro + azul noche, luces rosa y naranja claro ─────────────
for _n, _m in {
    "albaMarfil": Material(["#2B2646", "#463F63", "#685F7C", "#8D8494", "#B0A6A8", "#CEC4B8", "#E2D9C8", "#EFE8D8", "#F9F4E6", "#FFFDF5"], 6, 0.2, 0.45, 0.3, 1.15),
    "albaOro": Material(["#4A2A0C", "#77490F", "#A67318", "#CC9926", "#E9BA42", "#F7D263", "#FFE588", "#FFF2B6", "#FFFBE0"], 4, 0.25, 0.45, 0.5, 1.1),
    "albaNoche": Material(["#04061A", "#080D2C", "#0F1742", "#18235A", "#243274", "#344690", "#4C60AE", "#6C80C8"], 2, 0.0, 0.8, 0.5, 0.9),
    "albaRosa": Material(luz="#FF8FA3", derrame=1, fuerza=0.3),
    "albaNaranja": Material(luz="#FFC27A", derrame=1, fuerza=0.3),
}.items():
    material(_n, _m)


ALA_ALBA = """
.....##....
....###....
....##...#.
...###..##.
...##..###.
..###.###..
..######...
.######.###
.##########
.#########.
..######..."""
PLUMA_ALBA = """
....##
...###
..###.
.###..
.###..
.##..."""


def ala_alba(L, plano, grosor, arte, en, celda=2, mat="albaOro"):
    """Ala o pluma dibujada con texto (cada letra = `celda` cubitos), puesta con su esquina de abajo en `en` = (horizontal, y) y con `grosor` = (desde, hasta) en el otro eje.
    plano "zy": de lado (casco, z hacia la derecha del dibujo); "xy": de frente (hombrera). Más clara hacia las puntas y oscura en la orilla de abajo de cada pluma."""
    A = letras(arte, celda)[::-1]                    # [y][h], y hacia arriba
    ny, nh = A.shape
    yy, hh = np.mgrid[0:ny, 0:nh]
    tono = -1.5 + 3.8 * np.hypot(hh, yy) / np.hypot(nh, ny)
    abajo = np.zeros_like(A)
    abajo[celda:] = A[celda:] & ~A[:-celda]
    tono = tono - 1.8 * abajo
    for k in range(*grosor):
        for y, h in zip(*np.nonzero(A)):
            i = (k, en[1] + y, en[0] + h) if plano == "zy" else (en[0] + h, en[1] + y, k)
            L.m[i] = NUM[mat]
            L.t[i] = tono[y, h]


def casco_alba():
    """Yelmo alado del caballero del alba: marfil con filos, ceja y cresta de oro, dos alitas de tres plumas y una gema rosa en la frente. La cara queda libre."""
    L = Lz(44, 52, 44, (-22, -20, -22), 77)
    c, y0 = 22, 20
    K = L.caja(c - 13, y0 + 1, c - 13, c + 13, y0 + 12, c + 13, "albaMarfil", 0)
    T = L.caja(c - 11, y0 + 12, c - 11, c + 11, y0 + 15, c + 11, "albaMarfil", 1)
    L.caja(c - 7, y0 + 15, c - 8, c + 7, y0 + 17, c + 8, "albaMarfil", 2)
    L.caja(c - 14, y0 + 1, c - 14, c + 14, y0 + 3, c + 14, "albaOro")                  # filo del borde
    N = L.caja(c - 12, y0 - 9, c + 10, c + 12, y0 + 1, c + 13, "albaMarfil", -1)       # nuca
    L.caja(c - 13, y0 - 11, c + 10, c + 13, y0 - 8, c + 14, "albaOro", -1)
    for s in (-1, 1):                                                              # mejillas con marco de oro
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        Q = L.caja(x0, y0 - 10, c - 11, x1, y0 + 1, c + 3, "albaMarfil", -1)
        L.caja(x0, y0 - 6, c - 13, x1, y0 + 1, c - 11, "albaMarfil", 0)
        lado = "der" if s > 0 else "izq"
        M = Q.hoja(lado)
        marco(M, 0, 0, 14, 11, 1)
        pinta(Q, lado, M, "albaOro", 0)
        M = Q.hoja(lado)
        rect(M, 5, 4, 4, 3)
        pinta(Q, lado, M, mas=-2)
    L.caja(c - 10, y0 - 12, c - 10, c + 10, y0 + 10, c + 10, None)                 # la cabeza
    L.caja(c - 9, y0 - 12, c - 16, c + 9, y0 + 4, c - 9, None)                     # la cara
    # ceja de oro: baja al centro y sube en las puntas
    L.caja(c - 13, y0 + 4, c - 15, c + 13, y0 + 7, c - 12, "albaOro", 0)
    L.caja(c - 4, y0 + 2, c - 15, c + 4, y0 + 5, c - 12, "albaOro", 1)
    G = L.caja(c - 3, y0 + 6, c - 17, c + 3, y0 + 13, c - 13, "albaOro", 1)            # gema de la frente
    M = G.hoja("frente")
    rect(M, 2, 1, 2, 5), rect(M, 1, 2, 4, 3)
    pinta(G, "frente", M, "albaRosa")
    # cresta: aleta de oro que nace sobre la gema y baja escalonada hasta la nuca
    for k, (z0, z1, ya, yb) in enumerate(((-14, -10, 13, 21), (-10, 4, 15, 18), (4, 11, 14, 17))):
        L.caja(c - 1, y0 + ya, c + z0, c + 1, y0 + yb, c + z1, "albaOro", 1 - k * 0.6)
    # medallón de sol en la nuca (es lo que ve la cámara del juego)
    S = L.caja(c - 5, y0 + 1, c + 13, c + 5, y0 + 10, c + 15, "albaOro", 1)
    M = S.hoja("atras")
    rect(M, 4, 3, 2, 3)
    pinta(S, "atras", M, "albaRosa")
    M = S.hoja("atras")
    marco(M, 2, 1, 6, 7, 1)
    pinta(S, "atras", M, mas=-2.5)
    # alitas: tres plumas anchas por lado, hacia atrás y arriba, delgadas vistas desde atrás
    for s in (-1, 1):
        g = (c + 13, c + 15) if s > 0 else (c - 15, c - 13)
        ala_alba(L, "zy", g, ALA_ALBA, (c - 2, y0 + 2))
        x0, x1 = (c + 13, c + 16) if s > 0 else (c - 16, c - 13)
        R = L.caja(x0, y0 + 4, c - 3, x1, y0 + 9, c + 2, "albaOro", 2.5)                 # raíz
        lado = "der" if s > 0 else "izq"
        M = R.hoja(lado)
        marco(M, 0, 0, 5, 5, 1)
        pinta(R, lado, M, mas=-2.5)
    for lado in ("der", "izq", "atras"):
        W, H = K.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(K, lado, (u % 6 == 2) & (v == 7), "albaOro", 2)                      # remaches
        pinta(K, lado, (v == 5), mas=-2)                                        # unión de láminas
        pinta(K, lado, (v == 4), mas=1)
    return L


def hombrera_alba():
    """Tres láminas de marfil con orilla de oro, medallón de sol cuadrado con centro rosa (adelante y atrás) y una pluma corta de oro que sube."""
    L = Lz(40, 40, 32, (-14, -10, -16), 78)
    cx, y0, cz = 14, 10, 16
    for k, (x0, x1, ya, yb, r) in enumerate(((-9, 12, 9, 14, 12), (4, 17, 4, 10, 11), (10, 21, -2, 5, 10))):
        C = L.caja(cx + x0, y0 + ya, cz - r, cx + x1, y0 + yb, cz + r, "albaMarfil", -k * 0.6)
        L.caja(cx + x1 - 1, y0 + ya - 1, cz - r - 1, cx + x1 + 1, y0 + ya + 2, cz + r + 1, "albaOro")
        for lado in ("frente", "atras"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            pinta(C, lado, (v == H - 1), "albaOro", -1)
            pinta(C, lado, (v == 0), mas=1.5)
        W, H = C.tam("arriba")
        v, u = np.mgrid[0:H, 0:W]
        pinta(C, "arriba", (v == 0) | (v == H - 1), "albaOro", 0)
        pinta(C, "arriba", (v % 6 == 3), mas=-1.5)
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)              # el brazo
    for s in (-1, 1):                                                       # medallón de sol
        z0, z1 = (cz + 12, cz + 14) if s > 0 else (cz - 14, cz - 12)
        G = L.caja(cx - 3, y0 + 7, z0, cx + 5, y0 + 15, z1, "albaOro", 1)
        for (a, b, ya, yb) in ((0, 2, 15, 17), (0, 2, 5, 7), (-5, -3, 10, 12), (5, 7, 10, 12)):
            L.caja(cx + a, y0 + ya, z0, cx + b, y0 + yb, z1, "albaOro", 2)
        lado = "atras" if s > 0 else "frente"
        M = G.hoja(lado)
        rect(M, 3, 3, 2, 2)
        pinta(G, lado, M, "albaRosa")
        M = G.hoja(lado)
        marco(M, 1, 1, 6, 6, 1)
        pinta(G, lado, M, mas=-2.5)
    # pluma corta de oro que sube y se abre hacia afuera
    ala_alba(L, "xy", (cz - 1, cz + 2), PLUMA_ALBA, (cx + 1, y0 + 14))
    return L


def capa_alba_dibujo():
    """Capa de Alba en una hoja de 44 × 82: material (0 = hueco), tono, relieve y `suelto` (cuadritos de luz que ya no son tela)."""
    W, H = 44, 82
    m = np.zeros((H, W), np.uint8)
    t = np.zeros((H, W), np.float32)
    alto = np.zeros((H, W), np.int8)
    suelto = np.zeros((H, W), bool)
    v, u = np.mgrid[0:H, 0:W]
    x = u - 21.5
    dv = v - 29.5
    ancho = np.array(ANCHOS)[np.clip(v // 12, 0, 5)]
    cuerpo = (np.abs(x) < ancho / 2) & (v < 60)
    m[cuerpo] = NUM["albaNoche"]
    t[cuerpo] = (-(v // 12) * 0.3)[cuerpo]
    t[cuerpo & (((x + 30) // 4).astype(int) % 3 == 0)] -= 1          # pliegues
    t[cuerpo & (((x + 31) // 4).astype(int) % 3 == 0)] += 0.7

    def pon(M, mat, tono=0, rel=0):
        M = M & cuerpo
        m[M], t[M], alto[M] = NUM[mat], tono, rel

    pon(((u * 7 + v * 13) % 41 == 0) & (v > 8), "albaOro", 2)             # estrellitas de oro
    pon(np.abs(np.abs(x) - (ancho / 2 - 2.5)) < 0.6, "albaOro", -1)     # filete de oro
    pon(np.abs(x) > ancho / 2 - 1, "albaNaranja")                        # orilla de luz
    pon(v < 3, "albaOro", 0, 1)                                         # broche
    pon((v < 3) & (u % 6 == 2) & (v == 1), "albaOro", 3, 1)
    pon((np.abs(x) < 5) & (v < 8), "albaOro", 1, 2)
    pon((np.abs(x) < 3) & (v >= 8) & (v < 10), "albaOro", -1, 0)
    pon((np.abs(x) < 2) & (v >= 2) & (v < 6), "albaRosa", 0, 2)
    # sol cuadrado: rombo de oro pintado + cuadro alzado con aro naranja y centro rosa
    rr = np.abs(esc(x, 2)) + np.abs(esc(dv, 2))
    pon((rr <= 15) & (rr > 10), "albaOro", 0)
    pon((rr <= 15) & (rr > 13), "albaOro", 2)
    pon(rr <= 10, "albaNoche", -2)
    q = np.maximum(np.abs(x), np.abs(dv))
    pon(q < 6, "albaOro", 1, 1)
    pon((q < 5) & (q >= 3), "albaNaranja", 0, 1)
    pon(q < 3, "albaOro", 2, 1)
    pon(q < 2, "albaRosa", 0, 1)
    for du, dw in ((0, 1), (0, -1), (1, 0), (-1, 0)):                     # rayos
        pon((np.abs(x - du * 17) < (1 if du == 0 else 1.5)) & (np.abs(dv - dw * 18.5) < (2 if dw != 0 else 1)), "albaOro", 2)
    for k in range(4):                                                    # punta que cae, como el estandarte de la hoja
        pon((np.abs(x) < 4 - k) & (v >= 49 + k) & (v < 50 + k), "albaOro", 1 - k * 0.5)
    # de la fila 5 hacia abajo la tela se deshace en cuadritos de luz
    cu, cv = ((u - 2) // 4), (v - 48) // 4
    celda = (u >= 2) & (u < 42) & cuerpo
    color = np.where((cu + cv) % 4 < 2, NUM["albaRosa"], NUM["albaNaranja"])
    A = celda & (cv == 1) & (cu % 2 == 0)
    B = (u >= 2) & (u < 42) & (cv == 2)
    m[A], alto[A] = color[A], 0
    m[(v >= 56) & (v < 60)] = 0
    alto[(v >= 56) & (v < 60)] = 0
    Bl = B & (cu % 2 == 1)
    m[Bl] = color[Bl]
    Bt = B & (cu % 4 == 0)                                                # jirones de tela entre los cuadros
    m[Bt], t[Bt] = NUM["albaNoche"], -2
    for v0, n, us in ((62, 4, (4, 12, 20, 28, 36)), (68, 3, (9, 17, 25, 33)), (73, 2, (14, 29)), (77, 2, (21,))):
        for k, u0 in enumerate(us):
            z = np.s_[v0:v0 + n, u0:u0 + n]
            if v0 == 62 and k % 2 == 1:                                   # últimos jirones de tela
                m[z], t[z] = NUM["albaNoche"], -1
                continue
            m[z] = NUM["albaRosa"] if (k + v0) % 2 else NUM["albaNaranja"]
            suelto[z] = True
    suelto |= Bl
    return m, t, alto, suelto


def capa_alba(i):
    """Tira i (1–6) de la capa de Alba; mismas medidas y origen que `capa`. Las de abajo son cuadritos sueltos de luz."""
    m, t, alto, suelto = capa_alba_dibujo()
    cola = 8 if i == 6 else 0
    L = Lz(46, 14 + cola, 6, (-23, -13 - cola, -1.5), 90 + i)
    v0 = (i - 1) * 12
    for dv in range(-1 if i < 6 else 0, 13 + cola):
        v = v0 + dv
        if not 0 <= v < 82:
            continue
        y = 13 + cola - (dv + 1)
        for u in range(44):
            if not m[v, u]:
                continue
            x = 1 + u
            L.m[x, y, 0:3 + alto[v, u]] = m[v, u]
            L.t[x, y, 0:3 + alto[v, u]] = t[v, u]
            if MATERIALES[NOMBRES[m[v, u]]].luz and not suelto[v, u]:     # la luz sólo en la cara del dibujo
                L.m[x, y, 0:2] = NUM["albaNoche"]
    return L


# ───────────── equipo del Autómata en Ruinas: bronce con cardenillo + hierro negro + latón en los engranes, luz ámbar ─────────────
for _n, _m in {
    "autoBronce": Material(["#1D0C12", "#351712", "#502612", "#6E3A16", "#8D531F", "#AB6F2B", "#C68C3C", "#DEAD57", "#F1CF82"], 4, 0.3, 0.5, 0.55, 1.1),
    "autoLaton": Material(["#2E1A0A", "#51300D", "#774A12", "#9C671A", "#BE8626", "#D6A136", "#E8BE52", "#F4D67C", "#FBEAB0"], 5, 0.22, 0.6, 0.45, 1.1),
    "autoVerde": Material(["#07201F", "#0C3431", "#134A45", "#1C6358", "#2A7D6C", "#3F9A82", "#5FB699", "#8CD1B3", "#BFE9CF"], 4, 0.05, 0.9, 0.7, 0.8),
    "autoHierro": Material(["#090B0F", "#12161C", "#1E242C", "#2C343E", "#3E4853", "#535E6A", "#6E7A85", "#8E99A2"], 2, 0.3, 0.5, 0.5, 1.1),
    "autoCeleste": Material(["#2A7F9C", "#4FB6D6", "#7FE3FF", "#C9F5FF"], 2, 0.0, 0.5, 0.0, 0.0),
    "autoAmbar": Material(luz="#FFB629", derrame=1, fuerza=0.3),
    "autoAmbarClaro": Material(luz="#FFE9A6", derrame=1, fuerza=0.25),
}.items():
    material(_n, _m)

ENGRANE_AUTO = """
....###....
.##.###.##.
.#########.
..#######..
###########
###########
###########
..#######..
.#########.
.##.###.##.
....###...."""
BROCHE_AUTO = """
....####....
.##.####.##.
.##########.
..########..
############
############
############
############
..########..
.##########.
.##.####.##.
....####...."""


def manchas_auto(W, H, sem, lleno=0.3, celda=3, gotea=4):
    """Manchas de cardenillo en cuadros gordos, con lenguas que escurren hacia abajo (v crece hacia abajo)."""
    r = np.random.default_rng(sem)
    g = r.random((H // celda + 2, W // celda + 2)) < lleno
    M = np.kron(g, np.ones((celda, celda), bool))[:H, :W]
    for k in range(1, gotea + 1):                       # cada mancha escurre por columnas alternas
        baja = np.zeros_like(M)
        baja[k:] = M[:-k]
        cols = (np.arange(W) // 2 + k) % 3 == 0
        M = M | (baja & cols[None, :])
    return M


def patina_auto(C, lados, sem, lleno=0.3, tono=0):
    for j, lado in enumerate(lados):
        W, H = C.tam(lado)
        pinta(C, lado, manchas_auto(W, H, sem + j * 7, lleno * 0.6, 4, 3), "autoVerde", tono)


def engrane_auto(L, plano, grosor, en, arte=ENGRANE_AUTO, mat="autoLaton"):
    """Engrane de latón dibujado con texto, de canto en `plano` ("zy" de lado, "xy" de frente), con cubo de hierro al centro."""
    A = letras(arte, 1)[::-1]
    n = A.shape[0]
    yy, hh = np.mgrid[0:n, 0:n]
    q = np.maximum(np.abs(yy - (n - 1) / 2), np.abs(hh - (n - 1) / 2))
    for k in range(*grosor):
        for y, h in zip(*np.nonzero(A)):
            i = (k, en[1] + y, en[0] + h) if plano == "zy" else (en[0] + h, en[1] + y, k)
            L.m[i] = NUM[mat] if q[y, h] > 1.6 or q[y, h] < 0.6 else NUM["autoHierro"]
            L.t[i] = 1.2 if q[y, h] > 4.2 else (-1.5 if 1.6 < q[y, h] < 2.6 else (2 if q[y, h] < 0.6 else 0))


def casco_automata():
    """Casco de caldera del Autómata: bronce remachado con cardenillo, visera de hierro con riel y ojo ámbar cuadrado, un engrane de latón a cada lado,
    chimenea corta y antena doblada. La cara queda libre; en la nuca, la compuerta del horno con rendijas encendidas (es lo que ve la cámara)."""
    L = Lz(44, 52, 44, (-22, -20, -22), 97)
    c, y0 = 22, 20
    K = L.caja(c - 13, y0 + 1, c - 13, c + 13, y0 + 12, c + 13, "autoBronce", 0)
    T = L.caja(c - 11, y0 + 12, c - 11, c + 11, y0 + 15, c + 11, "autoBronce", 1)
    T2 = L.caja(c - 8, y0 + 15, c - 8, c + 8, y0 + 17, c + 8, "autoBronce", 2)
    patina_auto(K, ("der", "izq", "atras", "frente"), 11, 0.28)
    patina_auto(T, ("arriba", "der", "izq", "atras", "frente"), 23, 0.3)
    patina_auto(T2, ("arriba",), 31, 0.35, 1)
    for lado in ("der", "izq", "atras"):
        W, H = K.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(K, lado, (v == 5), mas=-2.2)                                      # unión de láminas
        pinta(K, lado, (v == 4), mas=1)
        pinta(K, lado, (u % 6 == 3) & (v == 2), "autoLaton", 3)                 # remaches
    L.caja(c - 14, y0 + 1, c - 14, c + 14, y0 + 3, c + 14, "autoLaton", -1)         # aro del borde
    A = L.caja(c - 12, y0 + 12, c - 12, c + 12, y0 + 13, c + 12, "autoHierro", 1)   # aro de la tapa
    N = L.caja(c - 12, y0 - 9, c + 10, c + 12, y0 + 1, c + 13, "autoHierro", 1)     # nuca de hierro
    W, H = N.tam("atras")
    v, u = np.mgrid[0:H, 0:W]
    pinta(N, "atras", (u % 6 == 3) & (v == 7), "autoLaton", 2)
    pinta(N, "atras", (v % 4 == 1) & (v < 6), mas=-1.5)
    L.caja(c - 13, y0 - 11, c + 10, c + 13, y0 - 8, c + 14, "autoLaton", -1)
    for s in (-1, 1):                                                           # mejillas de bronce con marco de hierro
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        Q = L.caja(x0, y0 - 10, c - 11, x1, y0 + 1, c + 3, "autoBronce", -1)
        L.caja(x0, y0 - 6, c - 13, x1, y0 + 1, c - 11, "autoBronce", 0)
        lado = "der" if s > 0 else "izq"
        pinta(Q, lado, manchas_auto(14, 11, 40 + s, 0.3), "autoVerde", -1)
        M = Q.hoja(lado)
        marco(M, 0, 0, 14, 11, 1)
        pinta(Q, lado, M, "autoHierro", 1)
        M = Q.hoja(lado)
        for uu, vv in ((2, 2), (11, 2), (2, 8), (11, 8)):
            rect(M, uu, vv, 1, 1)
        pinta(Q, lado, M, "autoLaton", 3)
    L.caja(c - 10, y0 - 12, c - 10, c + 10, y0 + 10, c + 10, None)                  # la cabeza
    L.caja(c - 9, y0 - 12, c - 16, c + 9, y0 + 4, c - 9, None)                      # la cara
    # visera de hierro: un riel de lado a lado por donde corre el ojo
    V = L.caja(c - 14, y0 + 4, c - 16, c + 14, y0 + 10, c - 12, "autoHierro", 1)
    W, H = V.tam("frente")
    v, u = np.mgrid[0:H, 0:W]
    pinta(V, "frente", (v >= 2) & (v < 4) & (u >= 2) & (u < W - 2), "autoHierro", -3)   # la ranura del riel
    pinta(V, "frente", (v == 4) & (u >= 2) & (u < W - 2), "autoLaton", 0)
    pinta(V, "frente", ((u == 1) | (u == W - 2)) & ((v == 1) | (v == H - 2)), "autoLaton", 3)
    for lado in ("der", "izq"):
        W2, H2 = V.tam(lado)
        v2, u2 = np.mgrid[0:H2, 0:W2]
        pinta(V, lado, (v2 == 1) & (u2 % 2 == 1), "autoLaton", 3)
    O = L.caja(c + 1, y0 + 3, c - 18, c + 9, y0 + 11, c - 12, "autoLaton", 0)      # el ojo: marco de latón, cuadro ámbar
    M = O.hoja("frente")
    rect(M, 1, 1, 6, 6)
    pinta(O, "frente", M, "autoAmbar")
    M = O.hoja("frente")
    rect(M, 3, 3, 2, 2)
    pinta(O, "frente", M, "autoAmbarClaro")
    M = V.hoja("frente")                                                        # dos lucecitas celestes al otro lado del riel
    rect(M, W - 6, 2, 1, 2), rect(M, W - 9, 2, 1, 2)
    pinta(V, "frente", M, "autoCeleste", 2)
    # compuerta del horno en la nuca (lo que ve la cámara del juego): marco de latón, rejilla de hierro y dos rendijas encendidas
    S = L.caja(c - 6, y0 + 3, c + 13, c + 6, y0 + 11, c + 15, "autoLaton", 0)
    M = S.hoja("atras")
    rect(M, 1, 1, 10, 6)
    pinta(S, "atras", M, "autoHierro", -1)
    M = S.hoja("atras")
    rect(M, 2, 2, 8, 1), rect(M, 2, 5, 8, 1)
    pinta(S, "atras", M, "autoAmbar")
    M = S.hoja("atras")
    rect(M, 5, 2, 2, 1), rect(M, 5, 5, 2, 1)
    pinta(S, "atras", M, "autoAmbarClaro")
    # un engranito de latón a cada lado
    for s in (-1, 1):
        g = (c + 13, c + 15) if s > 0 else (c - 15, c - 13)
        engrane_auto(L, "zy", g, (c - 2, y0 + 1))
    # chimenea corta (atrás, de un lado) con boca de latón y hollín
    CH = L.caja(c - 9, y0 + 15, c + 1, c - 3, y0 + 21, c + 7, "autoBronce", 0)
    patina_auto(CH, ("atras", "izq", "frente", "der"), 55, 0.35)
    B = L.caja(c - 10, y0 + 20, c, c - 2, y0 + 23, c + 8, "autoLaton", 0)
    M = B.hoja("arriba")
    rect(M, 2, 2, 4, 4)
    pinta(B, "arriba", M, "autoHierro", -3)
    # antena doblada, del otro lado, con la punta encendida
    L.caja(c + 5, y0 + 17, c + 3, c + 7, y0 + 23, c + 5, "autoHierro", 2)
    L.caja(c + 5, y0 + 23, c + 3, c + 11, y0 + 25, c + 5, "autoHierro", 3)
    L.caja(c + 9, y0 + 25, c + 3, c + 11, y0 + 28, c + 5, "autoHierro", 2)
    L.caja(c + 9, y0 + 28, c + 3, c + 11, y0 + 30, c + 5, "autoAmbar")
    return L


def hombrera_automata():
    """Medio tambor de bronce (eje de adelante hacia atrás) con aros de latón y cincho de hierro, un engrane por fuera, remaches, una rendija encendida
    adelante y atrás, y una chimenea chiquita que sale hacia arriba y atrás."""
    L = Lz(40, 40, 32, (-14, -10, -16), 98)
    cx, y0, cz = 14, 10, 16
    pasos = ((-6, 10, 12, 15), (-9, 14, 8, 13), (-9, 18, 2, 9), (9, 18, -4, 3))
    for k, (x0, x1, ya, yb) in enumerate(pasos):
        for j, (z0, z1, mat, tono) in enumerate(((-11, -9, "autoLaton", 0), (-9, -1, "autoBronce", 1), (-1, 1, "autoHierro", 1), (1, 9, "autoBronce", 1), (9, 11, "autoLaton", 0))):
            C = L.caja(cx + x0, y0 + ya, cz + z0, cx + x1, y0 + yb, cz + z1, mat, tono - k * 0.5)
            if mat == "autoBronce":
                patina_auto(C, ("arriba", "der"), 60 + k * 5 + j, 0.22, 0)
                for x in range(cx + x0 + 1, cx + x1, 4):                               # remaches junto a los aros
                    for z in ((cz + z0 + 1) if j == 1 else (cz + z1 - 2),):
                        L.m[x, y0 + yb - 1, z], L.t[x, y0 + yb - 1, z] = NUM["autoLaton"], 3
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)                         # el brazo
    # las dos bocas del tambor: tapa de bronce oscuro con filo de latón, placa de hierro remachada y rendija encendida
    S = np.zeros((40, 40), bool)
    for (x0, x1, ya, yb) in pasos:
        S[cx + x0:cx + x1, y0 + ya:y0 + yb] = True
    dentro = S.copy()
    dentro[1:] &= S[:-1]
    dentro[:-1] &= S[1:]
    dentro[:, 1:] &= S[:, :-1]
    dentro[:, :-1] &= S[:, 1:]
    xx, yy = np.mgrid[0:40, 0:40]
    xx, yy = xx - cx, yy - y0
    placa = dentro & (xx >= 10) & (yy < 8)
    marco_r = dentro & (xx >= -2) & (xx < 12) & (yy >= 8) & (yy < 13)
    rend = (xx >= 0) & (xx < 10) & (yy >= 10) & (yy < 12)
    rem = (placa & ((xx == 11) | (xx == 16)) & (yy % 3 == 0)) | (dentro & (yy == 13) & (xx % 4 == 1))
    for z in (cz - 11, cz + 10):
        for M, mat, tono in ((dentro, "autoBronce", -1.5), (placa, "autoHierro", 0), (marco_r, "autoHierro", 1), (rem, "autoLaton", 3), (rend, "autoAmbar", 0)):
            i = np.nonzero(M & (L.m[:, :, z] > 0))
            L.m[i[0], i[1], z] = NUM[mat]
            L.t[i[0], i[1], z] = tono
    engrane_auto(L, "zy", (cx + 18, cx + 20), (cz - 5, y0 - 3))                            # engrane por fuera
    # chimenea chiquita: sube y se va hacia atrás
    L.caja(cx + 1, y0 + 15, cz + 2, cx + 6, y0 + 19, cz + 7, "autoBronce", 0)
    C2 = L.caja(cx + 1, y0 + 18, cz + 4, cx + 6, y0 + 22, cz + 9, "autoBronce", 1)
    patina_auto(C2, ("atras", "der", "izq"), 81, 0.3)
    B = L.caja(cx, y0 + 21, cz + 3, cx + 7, y0 + 23, cz + 10, "autoLaton", 0)
    M = B.hoja("arriba")
    rect(M, 2, 2, 3, 3)
    pinta(B, "arriba", M, "autoHierro", -3)
    return L


def capa_automata_dibujo():
    """Manto de placas del Autómata en una hoja de 44 × 82: material (0 = hueco), tono y relieve (−1 = fondo hundido). Hileras de placas de bronce y hierro
    traslapadas como escamas, broche de engrane arriba, el símbolo del taller dentro de un engrane a la altura de la fila 3, y abajo placas rotas con luz ámbar."""
    W, H = 44, 82
    m = np.zeros((H, W), np.uint8)
    t = np.zeros((H, W), np.float32)
    alto = np.zeros((H, W), np.int8)
    v, u = np.mgrid[0:H, 0:W]
    x = u - 21.5
    f = v // 12                                             # hilera
    w = v % 12
    ancho = np.array(ANCHOS)[np.clip(f, 0, 5)]
    cuerpo = (np.abs(x) < ancho / 2) & (v < 72)
    corr = np.where(f % 2 == 0, 1, 6)                       # hileras alternas van corridas, como ladrillo
    k = (u + corr) // 10                                    # placa dentro de la hilera
    b = (u + corr) % 10
    hierro = (k + f * 2) % 3 == 0
    verde = ((k * 5 + f * 3) % 7 == 0) & ~hierro            # placas tomadas por el cardenillo
    m[cuerpo] = np.where(hierro, NUM["autoHierro"], NUM["autoBronce"])[cuerpo]
    t[cuerpo] = (-(f * 0.25) + np.where(hierro, 1.0, 0.0))[cuerpo]
    largo = np.array([4, 7, 5, 8, 3, 6, 4, 7, 5, 6])[b] + (k % 2)
    z = cuerpo & verde & (w >= 2) & (w < 2 + largo)
    m[z], t[z] = NUM["autoVerde"], -0.5
    z = cuerpo & ~hierro & ~verde & ((k + f) % 2 == 0) & (w >= 2) & (w < 5) & (b >= 6) & (b <= 8)      # manchita en la esquina
    m[z], t[z] = NUM["autoVerde"], -0.5

    def pon(M, mat=None, tono=None, rel=None, mas=None):
        M = M & (m > 0)
        if mat is not None:
            m[M] = NUM[mat]
        if tono is not None:
            t[M] = tono
        if rel is not None:
            alto[M] = rel
        if mas is not None:
            t[M] += mas

    pon((w >= 7) & (f < 5), rel=1)                          # cada hilera monta sobre la de abajo (la última va plana: pesa menos)
    pon(w == 7, mas=1.6)
    pon(w == 11, mas=-2.0)
    pon(w == 0, mas=-2.6)                                   # sombra bajo el traslape
    pon(b == 0, "autoHierro", -1.5)                         # unión entre placas
    pon(((b == 2) | (b == 8)) & (w == 9), "autoLaton", 3)   # remaches
    pon((b == 0) & (w >= 10), "autoLaton", 1)               # eslabones entre hileras
    pon(cuerpo & (np.abs(x) > ancho / 2 - 1), "autoHierro", 0)
    # barra de los hombros y broche de engrane
    pon(v < 3, "autoHierro", 1, 1)
    pon((v == 1) & (u % 6 == 2), "autoLaton", 3)
    G = np.zeros((H, W), bool)
    pegar(G, letras(BROCHE_AUTO, 1), 16, 0)
    q = np.maximum(np.abs(x), np.abs(v - 5.5))
    pon(G, "autoLaton", 0, 1)
    pon(G & (q > 4.6), mas=1.5)
    pon(G & (q < 4), rel=2)
    pon(G & (q < 3), "autoHierro", 0)
    pon(G & (q < 1), "autoAmbar")
    # el símbolo del taller dentro de un engrane
    dv = v - 29.5
    r = np.hypot(esc(x, 2), esc(dv, 2))
    q = np.maximum(np.abs(x), np.abs(dv))
    p = np.minimum(np.abs(x), np.abs(dv))
    aro = (r <= 13.2) & (r > 9.2)
    dientes = ((q >= 13) & (q < 16) & (p < 2)) | ((np.abs(np.abs(x) - 10.5) < 1.6) & (np.abs(np.abs(dv) - 10.5) < 1.6))
    pon(aro | dientes, "autoLaton", 0)
    pon((aro & (r > 11.6)) | (dientes & (r > 13.2)), mas=1.5)
    pon(aro & (r <= 10.6), mas=-2.5)
    pon(r <= 9.2, "autoHierro", -1.5)
    pon(q < 8, "autoHierro", -1, 1)
    pon((q < 8) & (q >= 7), "autoLaton", 0, 1)
    glifo = ((q < 5) & (q >= 3)) | ((p < 2) & (q >= 5) & (q < 6.5))
    pon(glifo, "autoAmbar", 0, 1)
    pon(q < 1, "autoAmbarClaro", 0, 1)

    # hacia abajo: placas rotas y disparejas; por los huecos se asoma el horno (fondo hundido con barras de luz ámbar)
    def rompe(ff, kk, corte, fondo=True, diente=2):
        z = (f == ff) & (k == kk) & (w >= corte + ((b // 4) % 2) * diente) & cuerpo
        if fondo:
            m[z], t[z], alto[z] = NUM["autoHierro"], -2, -1
            m[z & (w >= corte + 3) & (w < corte + 5) & (b >= 2) & (b <= 8)] = NUM["autoAmbar"]
        else:
            m[z], alto[z] = 0, 0

    rompe(4, 2, 4), rompe(5, 2, 3, True, 0), rompe(4, 4, 6), rompe(5, 4, 6, False, 0)
    pon((f == 5) & (b == 0) & (w >= 2) & (w < 9) & (k == 1), "autoAmbar")           # una unión que arde
    # la cola: dos placas sueltas que cuelgan de eslabones
    for (u0, u1, v1, mat) in ((5, 13, 80, "autoBronce"), (25, 33, 78, "autoHierro")):
        z = (u >= u0) & (u < u1) & (v >= 73) & (v < v1)
        m[z], t[z] = NUM[mat], -1.2 + (1.0 if mat == "autoHierro" else 0)
        t[z & (v == 73)] += 1.8
        t[z & (v == v1 - 1)] -= 2
        z2 = z & ((u == u0 + 1) | (u == u1 - 2)) & (v == 75)
        m[z2], t[z2] = NUM["autoLaton"], 3
        e = (np.abs(u - (u0 + u1 - 1) / 2) < 1.1) & (v >= 71) & (v < 74)      # eslabón
        m[e], t[e], alto[e] = NUM["autoLaton"], 0, 0
        t[e & (v == 72)] = -3
    z = (u >= 27) & (u < 31) & (v >= 78) & (v < 80)                           # de la placa de hierro cuelga una brasa
    m[z] = NUM["autoAmbar"]
    return m, t, alto


def capa_automata(i):
    """Tira i (1–6) del manto del Autómata; mismas medidas y origen que `capa`."""
    m, t, alto = capa_automata_dibujo()
    cola = 8 if i == 6 else 0
    L = Lz(46, 14 + cola, 6, (-23, -13 - cola, -1.5), 100 + i)
    v0 = (i - 1) * 12
    for dv in range(-1, 13 + cola):
        v = v0 + dv
        if not 0 <= v < 82:
            continue
        y = 13 + cola - (dv + 1)
        for u in range(44):
            if not m[v, u]:
                continue
            x = 1 + u
            L.m[x, y, 0:3 + alto[v, u]] = m[v, u]
            L.t[x, y, 0:3 + alto[v, u]] = t[v, u]
            if MATERIALES[NOMBRES[m[v, u]]].luz:                              # la luz sólo en la cara del dibujo
                L.m[x, y, 0:2 + alto[v, u]] = NUM["autoHierro"]
                L.t[x, y, 0:2 + alto[v, u]] = -2
    return L


# ───────────── equipo del Fénix de Ceniza: plumas del carmesí al amarillo + oro viejo en terrazas + roca volcánica, luz de fuego ─────────────
for _n, _m in {
    "fenixPluma": Material(["#16040A", "#2C0710", "#4A0B16", "#6E101B", "#93161D", "#B8211F", "#D63A1F", "#EC5A1E", "#F98322", "#FFAA2C", "#FFC83E", "#FFE27A"], 3, 0.0, 0.8, 0.3, 0.7),
    "fenixOro": Material(["#241204", "#422407", "#663B0C", "#8A5613", "#AC721C", "#C98F2A", "#DFAC41", "#EEC966", "#F9E29A"], 4, 0.25, 0.5, 0.5, 1.1),
    "fenixRoca": Material(["#0F0C0E", "#1B1619", "#292226", "#393034", "#4B4043", "#5F5354", "#756866", "#8C7F7A", "#A5988F", "#C2B6AA"], 3, 0.0, 0.95, 1.0, 1.0),
    "fenixFuego": Material(luz="#FF6A14", derrame=1, fuerza=0.3),
    "fenixLlama": Material(luz="#FFD34A", derrame=1, fuerza=0.25),
}.items():
    material(_n, _m)

ALETA_FENIX = """
....####
..######
########
#######.
######..
.####..."""


def cresta_fenix(L, c, y0, z0, z1, mat="fenixPluma"):
    """Cresta de tres plumas largas en abanico (de frente): la del centro derecha y alta, las de los lados inclinadas hacia afuera en escalones gordos.
    Cada pluma va del carmesí casi negro en la raíz al amarillo en la punta, con el lomo de afuera oscuro."""
    centro = ((-3, 3, 0, 17), (-2, 2, 17, 22), (-1, 1, 22, 26))
    lado = ((3, 8, 0, 7), (5, 10, 5, 12), (8, 12, 10, 17), (10, 13, 15, 20), (12, 14, 20, 22))
    for s in (0, 1, -1):
        for (a, b, ya, yb) in (centro if s == 0 else lado):
            x0, x1 = (c + a, c + b) if s >= 0 else (c - b, c - a)
            alto = 26.0 if s == 0 else 22.0
            for y in range(ya, yb):
                t = -2.0 + 10.0 * (np.floor(y / 3) * 3 / alto) ** 1.1
                L.m[x0:x1, y0 + y, z0:z1] = NUM[mat]
                L.t[x0:x1, y0 + y, z0:z1] = t
                if s == 0:
                    L.t[c - 1:c + 1, y0 + y, z0:z1] += 1.0          # la vena
                else:
                    L.t[(x1 - 1) if s > 0 else x0, y0 + y, z0:z1] -= 1.8


def plumas_fenix(L, plano, grosor, arte, en, celda=2, raiz=(0.5, 0.0), t0=-1.0, t1=8.0, mat="fenixPluma"):
    """Plumas dibujadas con texto (cada letra = `celda` cubitos) de canto en `plano` ("zy" de lado, "xy" de frente), con su esquina de abajo en `en`.
    El tono va de t0 en la raíz (`raiz` = fracción horizontal, vertical del dibujo) a t1 en la punta más lejana; la orilla de abajo de cada pluma va oscura."""
    A = letras(arte, celda)[::-1]                    # [y][h], y hacia arriba
    ny, nh = A.shape
    yy, hh = np.mgrid[0:ny, 0:nh]
    d = np.hypot((hh + 0.5) / celda - raiz[0] * nh / celda, (yy + 0.5) / celda - raiz[1] * ny / celda)
    d = np.floor(d) / max(1.0, np.floor(d[A].max()))
    tono = t0 + (t1 - t0) * d ** 1.2
    abajo = np.zeros_like(A)
    abajo[celda:] = A[celda:] & ~A[:-celda]
    tono = tono - 1.6 * abajo
    for k in range(*grosor):
        for y, h in zip(*np.nonzero(A)):
            i = (k, en[1] + y, en[0] + h) if plano == "zy" else (en[0] + h, en[1] + y, k)
            L.m[i] = NUM[mat]
            L.t[i] = tono[y, h]


def tejas_fenix(W, H, ancho=6, alto=6, corre=3, sube=0.0):
    """Plumas cortas pintadas en hileras (no cuestan triángulos): regresa cuánto sumar al tono en una hoja [v][u]. Cada hilera más clara que la de arriba."""
    v, u = np.mgrid[0:H, 0:W]
    f = v // alto
    w = v % alto
    b = (u + np.where(f % 2 == 0, 0, corre)) % ancho
    c = np.abs(b - (ancho - 1) / 2)
    t = f * sube + (w - alto / 2) * 0.35
    t = t + np.where(w == 0, -2.2, 0.0)                               # sombra bajo la hilera de arriba
    t = t + np.where(b == 0, -2.0, 0.0)                               # separación entre plumas
    t = t + np.where((w == alto - 1) & (b > 1) & (b < ancho - 1), 1.2, 0.0)       # canto claro de la punta
    t = t + np.where((w == alto - 1) & ((b == 1) | (b == ancho - 1)), -1.5, 0.0)   # esquinas redondeadas
    return t


def tinta_fenix(C, lado, T):
    """Suma al tono de toda una cara la hoja T [v][u] (pintar no cuesta triángulos)."""
    i, ok = C.donde(lado, np.ones(T.shape, bool), 0)
    val = T.reshape(-1)[ok]
    s = C.L.m[i] > 0
    C.L.t[tuple(a[s] for a in i)] += val[s]


def rombo_fenix(L, plano, k, cu, cv, n=1, g=2):
    """Rombo de fuego de cuadros gordos (cada cuadro = g cubitos; n = cuántos cuadros de radio): orilla naranja y centro amarillo, pintado en una cara:
    plano "xy" (cara z = k) o "zy" (cara x = k); (cu, cv) = centro en cubitos."""
    r = (n + 0.5) * g
    for a in range(int(cu - r), int(cu + r)):
        for b in range(int(cv - r), int(cv + r)):
            d = abs(np.floor((a - (cu - g / 2)) / g)) + abs(np.floor((b - (cv - g / 2)) / g))
            if d > n:
                continue
            i = (a, b, k) if plano == "xy" else (k, b, a)
            if L.m[i]:
                L.m[i] = NUM["fenixLlama" if d == 0 else "fenixFuego"]


def casco_fenix():
    """Diadema‑yelmo del Fénix: casquete de plumas carmesí, diadema de oro viejo en terrazas que baja en pico sobre la frente con un rombo de fuego,
    una aleta de plumas cortas hacia atrás a cada lado y cresta de cinco plumas del carmesí al amarillo. La cara queda libre."""
    L = Lz(48, 66, 46, (-24, -20, -22), 111)
    c, cz, y0 = 24, 22, 20
    K = L.caja(c - 13, y0 + 1, cz - 13, c + 13, y0 + 12, cz + 13, "fenixPluma", 0)
    T = L.caja(c - 11, y0 + 12, cz - 11, c + 11, y0 + 15, cz + 11, "fenixPluma", -1)
    for lado in ("der", "izq", "atras"):
        W, H = K.tam(lado)
        tinta_fenix(K, lado, tejas_fenix(W, H, 6, 6, 3, 1.6) - 0.5)
    W, H = T.tam("arriba")
    tinta_fenix(T, "arriba", tejas_fenix(W, H, 6, 6, 3, 0.5))
    N = L.caja(c - 12, y0 - 9, cz + 10, c + 12, y0 + 1, cz + 13, "fenixPluma", 3)       # nuca: plumas que cuelgan, más encendidas hacia la punta
    W, H = N.tam("atras")
    v, u = np.mgrid[0:H, 0:W]
    b = u % 6
    tinta_fenix(N, "atras", (v // 2) * 0.9 - 1.0 + np.where((b == 0) | (b == 5), -1.6, 0.0) + np.where((b == 2) | (b == 3), 0.7, 0.0) + np.where(v < 2, -2.0, 0.0))
    for u0 in range(0, 24, 6):                                                           # puntas de pluma en la orilla de la nuca
        L.caja(c - 12 + u0, y0 - 9, cz + 10, c - 12 + u0 + 1, y0 - 7, cz + 13, None)
        L.caja(c - 12 + u0 + 5, y0 - 9, cz + 10, c - 12 + u0 + 6, y0 - 7, cz + 13, None)
    for s in (-1, 1):                                                                    # mejillas de pluma con orilla de oro
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        Q = L.caja(x0, y0 - 10, cz - 11, x1, y0 + 1, cz + 3, "fenixPluma", 1)
        L.caja(x0, y0 - 6, cz - 13, x1, y0 + 1, cz - 11, "fenixPluma", 1)
        lado = "der" if s > 0 else "izq"
        tinta_fenix(Q, lado, tejas_fenix(14, 11, 5, 6, 2, 1.5))
        M = Q.hoja(lado)
        rect(M, 0, 9, 14, 2), rect(M, 0 if s < 0 else 12, 0, 2, 11)
        pinta(Q, lado, M, "fenixOro", 0)
    # la diadema: aro de oro alrededor y, al frente, terrazas que suben al centro
    A = L.caja(c - 14, y0 + 2, cz - 14, c + 14, y0 + 6, cz + 14, "fenixOro", 0)
    for lado in ("der", "izq", "atras"):
        W, H = A.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(A, lado, (v == 0), mas=1.2)
        pinta(A, lado, (u % 4 == 1) & (v == 2), mas=-3)                                  # greca de puntos
    L.caja(c - 10, y0 - 12, cz - 10, c + 10, y0 + 10, cz + 10, None)                     # la cabeza
    L.caja(c - 9, y0 - 12, cz - 16, c + 9, y0 + 4, cz - 9, None)                         # la cara
    for k, (hx, ya, yb, z0) in enumerate(((14, 4, 8, -16), (10, 8, 11, -16), (6, 11, 14, -17), (3, 14, 17, -17))):
        C = L.caja(c - hx, y0 + ya, cz + z0, c + hx, y0 + yb, cz - 12, "fenixOro", k * 0.5)
        W, H = C.tam("frente")
        v, u = np.mgrid[0:H, 0:W]
        pinta(C, "frente", (v == H - 1) & (np.abs(u - W / 2 + 0.5) > 4), mas=-2.5)
    # el pico: baja escalonado entre los ojos
    for k, (hx, ya, yb, z0) in enumerate(((5, 1, 4, -18), (3, -2, 1, -18), (1, -4, -2, -17))):
        L.caja(c - hx, y0 + ya, cz + z0, c + hx, y0 + yb, cz - 12, "fenixOro", 1.5 - k)
    G = L.caja(c - 6, y0 + 3, cz - 18, c + 6, y0 + 15, cz - 16, "fenixOro", 1)           # placa del rombo
    rombo_fenix(L, "xy", cz - 18, c, y0 + 9, 2, 2)
    # broche de la nuca (lo que ve la cámara): rombo de fuego en placa de oro
    S = L.caja(c - 4, y0 + 3, cz + 13, c + 4, y0 + 11, cz + 15, "fenixOro", 1)
    rombo_fenix(L, "xy", cz + 14, c, y0 + 7, 1, 2)
    # aletas: plumas cortas hacia atrás y arriba
    for s in (-1, 1):
        g = (c + 13, c + 15) if s > 0 else (c - 15, c - 13)
        plumas_fenix(L, "zy", g, ALETA_FENIX, (cz - 2, y0 - 1), 2, (0.0, 0.5), 0.0, 8.0)
        x0, x1 = (c + 13, c + 16) if s > 0 else (c - 16, c - 13)
        R = L.caja(x0, y0 + 3, cz - 5, x1, y0 + 9, cz + 1, "fenixOro", 2)                 # raíz de oro
        lado = "der" if s > 0 else "izq"
        M = R.hoja(lado)
        marco(M, 1, 1, 4, 4, 1)
        pinta(R, lado, M, mas=-3)
    # cresta: zócalo de oro en terraza y cinco plumas en abanico
    L.caja(c - 6, y0 + 15, cz - 3, c + 6, y0 + 17, cz + 7, "fenixOro", 0)
    cresta_fenix(L, c, y0 + 17, cz + 1, cz + 4)
    return L


def hombrera_fenix():
    """Hombrera del Fénix: placa de oro viejo con espiral (arriba, adelante y atrás) y, por fuera, tres hileras de plumas encimadas que caen sobre el brazo,
    cada una más encendida; entre la placa y las plumas, una rendija de fuego."""
    L = Lz(40, 40, 32, (-14, -10, -16), 112)
    cx, y0, cz = 14, 10, 16
    filas = ((6, 15, 5, 13, 12, 0.0), (9, 18, -2, 8, 9, 2.5), (11, 20, -9, 1, 6, 5.0))
    for k, (x0, x1, ya, yb, r, tono) in reversed(list(enumerate(filas))):
        C = L.caja(cx + x0, y0 + ya, cz - r, cx + x1, y0 + yb, cz + r, "fenixPluma", tono)
        for z in range(cz - r, cz + r):                                                # puntas de pluma: tres escalones
            b = (z - (cz - r)) % 6
            corte = (4, 2, 0, 0, 2, 4)[b]
            if corte:
                L.m[cx + x0:cx + x1, y0 + ya:y0 + ya + corte, z] = 0
        W, H = C.tam("der")
        v, u = np.mgrid[0:H, 0:W]
        b = u % 6
        mas = (v - H / 2) * 0.45 + np.where((b == 2) | (b == 3), 0.8, 0.0) + np.where((b == 0) | (b == 5), -1.5, 0.0) + np.where(v >= H - 3, 1.5, 0.0)
        tinta_fenix(C, "der", mas)
        for lado in ("frente", "atras"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            tinta_fenix(C, lado, (v - H / 2) * 0.45 + np.where(u % 3 == 0, -1.2, 0.0))
    # placa de oro: tapa en dos terrazas y un escudo adelante y otro atrás, con espiral
    P = L.caja(cx - 9, y0 + 12, cz - 13, cx + 13, y0 + 15, cz + 13, "fenixOro", 0)
    P2 = L.caja(cx - 6, y0 + 15, cz - 9, cx + 10, y0 + 17, cz + 9, "fenixOro", 1)
    M = P2.hoja("arriba")
    espiral(M, 3, 4, 11, 1)
    pinta(P2, "arriba", M, mas=-3.5)
    for s in (-1, 1):
        z0, z1 = (cz + 12, cz + 14) if s > 0 else (cz - 14, cz - 12)
        E = L.caja(cx - 6, y0 + 3, z0, cx + 7, y0 + 13, z1, "fenixOro", 0.5)
        L.caja(cx - 3, y0 + 1, z0, cx + 4, y0 + 3, z1, "fenixOro", -0.5)
        lado = "atras" if s > 0 else "frente"
        M = E.hoja(lado)
        espiral(M, 2, 0, 9, 1, espejo=s > 0)
        pinta(E, lado, M, mas=-3.5)
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)                     # el brazo
    # rendija encendida bajo la placa, por fuera
    x = cx + 14
    L.m[x, y0 + 11, cz - 9:cz + 9] = NUM["fenixFuego"]
    L.m[x, y0 + 11, cz - 2:cz + 2] = NUM["fenixLlama"]
    L.m[x - 1, y0 + 11, cz - 9:cz + 9] = NUM["fenixRoca"]
    return L


def capa_fenix_dibujo():
    """Las alas plegadas del Fénix en una hoja de 44 × 82: material (0 = hueco), tono y relieve. Dos alas separadas por una costura oscura; las hileras de plumas
    largas bajan en «V» hacia el centro, cada una más clara; broche de oro con rombo de fuego arriba, el ojo de la cola en la fila 3 y abajo las puntas sueltas."""
    W, H = 44, 82
    m = np.zeros((H, W), np.uint8)
    t = np.zeros((H, W), np.float32)
    alto = np.zeros((H, W), np.int8)
    v, u = np.mgrid[0:H, 0:W]
    x = u - 21.5
    ax = np.abs(x)
    lado = (x > 0).astype(int)
    col = np.clip(((ax - 0.5) // 5).astype(int), 0, 3)       # pluma dentro del ala: 0 = junto a la costura … 3 = la de afuera
    b = (ax - 0.5) % 5                                       # cuadrito dentro de la pluma (0 = lado de la costura)
    ancho = np.array(ANCHOS)[np.clip(v // 12, 0, 5)]
    fin = np.array([[81, 75, 68, 59], [78, 76, 66, 60]])[lado, col]      # dónde acaba cada pluma larga: disparejas
    cuerpo = (ax < ancho / 2) & (v < fin) & (ax < 20.5)
    cuerpo &= ~((v >= 56) & (ax < 1))                        # abajo las dos alas se separan
    baja = (3 - col) * 3                                     # la «V»: cada hilera llega más abajo junto al centro
    lim = (12, 27, 43)
    hil = (v >= lim[0] + baja).astype(int) + (v >= lim[1] + baja) + (v >= lim[2] + baja)      # 0–3
    ini = np.array([0, lim[0], lim[1], lim[2]])[hil] + np.where(hil > 0, baja, 0)
    fin_h = np.where(hil == 3, fin, np.array([lim[0], lim[1], lim[2], 0])[hil] + baja)
    f = (v - ini) / np.maximum(1, fin_h - ini)               # 0 en la raíz de la pluma, 1 en la punta
    base = np.array([-2.0, -0.4, 1.2, 3.0])[hil]
    sube = np.array([2.2, 2.6, 3.0, 5.0])[hil]
    m[cuerpo] = NUM["fenixPluma"]
    tt = base + np.floor(f * np.where(hil == 3, 7, 5)) / np.where(hil == 3, 7, 5) * sube
    bq = b                                           # las cobertoras van en espiga: bajan hacia la costura
    tt = tt + np.where(bq < 1, -2.4, 0.0) + np.where(np.abs(bq - 2.5) < 0.6, 0.7, 0.0)      # separación entre plumas y vena
    tt = tt + np.where((v - ini < 1) & (hil > 0), -2.0, 0.0)                                # sombra bajo la hilera de arriba
    tt = tt + np.where((fin_h - v <= 2) & (hil < 3), np.where(b >= 4, -2.5, 1.6), 0.0)         # punta clara con la esquina de afuera en sombra
    tt = tt + np.where((fin_h - v == 3) & (hil < 3) & (b >= 4), -1.0, 0.0)                                            # canto de la punta
    tt = np.where(ax < 1, -3.5, tt)                                                         # la costura entre las dos alas
    t[cuerpo] = tt[cuerpo]

    def pon(M, mat=None, tono=None, rel=None, mas=None):
        M = M & (m > 0)
        if mat is not None:
            m[M] = NUM[mat]
        if tono is not None:
            t[M] = tono
        if rel is not None:
            alto[M] = rel
        if mas is not None:
            t[M] += mas

    pon((hil < 3) & (fin_h - v <= 5), rel=1)                 # la punta de cada hilera monta sobre la de abajo
    # puntas sueltas: amarillas y con la orilla encendida
    pon((hil == 3) & (fin - v <= 2), tono=8)
    corte = np.where(col == 0, 4, 3)                         # desde qué cuadrito se recorta la punta (la pluma de la costura es más angosta)
    pon((hil == 3) & (fin - v >= 3) & (fin - v <= 5) & (b >= corte - 2) & (b < corte), "fenixFuego")
    punta = (hil == 3) & (fin - v <= 2) & (b >= corte)                 # punta de cuchillo, como las plumas del jefe
    m[punta] = 0
    # barra de los hombros y broche de oro en terrazas con rombo de fuego
    pon(v < 3, "fenixOro", 0, 1)
    pon((v == 1) & (u % 6 == 2), mas=3)
    pon((ax < 8) & (v < 5), "fenixOro", 0, 1)
    pon((ax < 6) & (v < 9), "fenixOro", 1, 2)
    pon((ax < 3) & (v >= 9) & (v < 11), "fenixOro", -1, 1)
    d = np.floor((ax + 1) / 2) + np.floor((np.abs(v - 4.5) + 1) / 2)
    pon(d <= 1, "fenixFuego", 0, 2)
    pon(d <= 0, "fenixLlama", 0, 2)
    # el ojo de la cola: rombo encendido sobre placa de pluma clara con orilla de oro
    dv = v - 29.5
    r = np.abs(esc(x, 2)) + np.abs(esc(dv, 2))
    pon(r <= 13, "fenixOro", 0)
    pon((r <= 13) & (r > 11), mas=1.5)
    pon(r <= 10, "fenixPluma", 6)
    pon((r <= 10) & (r > 8), mas=-2)
    d = np.floor((ax + 1) / 2) + np.floor((np.abs(dv) + 1) / 2)
    pon(d <= 2, "fenixFuego")
    pon(d <= 0, "fenixLlama")
    return m, t, alto


def capa_fenix(i):
    """Tira i (1–6) de las alas del Fénix; mismas medidas y origen que `capa`."""
    m, t, alto = capa_fenix_dibujo()
    cola = 8 if i == 6 else 0
    L = Lz(46, 14 + cola, 6, (-23, -13 - cola, -1.5), 113 + i)
    v0 = (i - 1) * 12
    for dv in range(-1, 13 + cola):
        v = v0 + dv
        if not 0 <= v < 82:
            continue
        y = 13 + cola - (dv + 1)
        for u in range(44):
            if not m[v, u]:
                continue
            x = 1 + u
            L.m[x, y, 0:3 + alto[v, u]] = m[v, u]
            L.t[x, y, 0:3 + alto[v, u]] = t[v, u]
            if MATERIALES[NOMBRES[m[v, u]]].luz:                              # la luz sólo en la cara del dibujo
                L.m[x, y, 0:2 + alto[v, u]] = NUM["fenixPluma"]
                L.t[x, y, 0:2 + alto[v, u]] = 5
    return L


# ───────────── equipo del Leviatán del Abismo: escama azul petróleo en hileras + bronce viejo con grecas + coral rojo + hueso + vela rasgada, luz celeste ─────────────
for _n, _m in {
    "leviEscama": Material(["#040A10", "#07141D", "#0B212E", "#103041", "#164256", "#1D566C", "#286D83", "#3A889B", "#58A6B4", "#86C6CE", "#BFE6E6"], 4, 0.0, 0.7, 0.4, 1.0),
    "leviBronce": Material(["#1B1006", "#33200B", "#523412", "#734B19", "#946522", "#B3822E", "#CFA040", "#E6BE5E", "#F6DA8A", "#FFF1BE"], 4, 0.25, 0.5, 0.5, 1.1),
    "leviHueso": Material(["#3D3524", "#5E5338", "#857852", "#AA9D70", "#CABE90", "#E2D8B0", "#F2EBCD", "#FCF9EA"], 5, 0.0, 0.7, 0.4, 1.1),
    "leviCoral": Material(["#2A080C", "#4E0E15", "#771720", "#A1232A", "#C63A38", "#E25E4E", "#F38C72", "#FDBFA2", "#FFE6D2"], 3, 0.0, 0.8, 0.5, 1.0),
    "leviVela": Material(["#06202B", "#0B3340", "#114A59", "#1A6475", "#278092", "#3D9DAC", "#63B9C2", "#96D4D6"], 3, 0.0, 0.8, 0.4, 0.8),
    "leviLona": Material(["#2A2B1E", "#45462F", "#636444", "#84845C", "#A3A277", "#BDBB91", "#D3D0AB", "#E6E3C6"], 4, 0.0, 0.9, 0.5, 0.8),
    "leviCeleste": Material(luz="#2BD9FF", derrame=1, fuerza=0.3),
    "leviClaro": Material(luz="#D6F8FF", derrame=1, fuerza=0.25),
}.items():
    material(_n, _m)


def escamas_levi(W, H, ancho=6, alto=5, corre=3, sube=0.0):
    """Escamas cuadradas pintadas en hileras, como las del jefe: junta oscura arriba y a un lado, canto claro abajo. Regresa cuánto sumar al tono [v][u]."""
    v, u = np.mgrid[0:H, 0:W]
    f = v // alto
    w = v % alto
    b = (u + np.where(f % 2 == 0, 0, corre)) % ancho
    t = f * sube + (w - alto / 2) * 0.3
    t = t + np.where(w == 0, -2.4, 0.0) + np.where(b == 0, -2.2, 0.0)
    t = t + np.where((w == alto - 1) & (b > 0), 1.8, 0.0)
    t = t + np.where((w == 1) & (b == 1), 1.0, 0.0)
    t = t + np.where((f * 7 + (u + np.where(f % 2 == 0, 0, corre)) // ancho * 3) % 5 == 0, -0.9, 0.0)       # una que otra escama más oscura
    return t


def rombo_levi(L, plano, k, cu, cv, n=2, g=2, fondo="leviEscama"):
    """El rombo del Leviatán en cuadros gordos: aro celeste, hueco oscuro y centro casi blanco, pintado en una cara ("xy": cara z = k; "zy": cara x = k)."""
    r = (n + 0.5) * g
    for a in range(int(cu - r), int(cu + r)):
        for b in range(int(cv - r), int(cv + r)):
            d = abs(np.floor((a - (cu - g / 2)) / g)) + abs(np.floor((b - (cv - g / 2)) / g))
            if d > n:
                continue
            i = (a, b, k) if plano == "xy" else (k, b, a)
            if L.m[i]:
                if d == n:
                    L.m[i] = NUM["leviCeleste"]
                elif d == 0:
                    L.m[i] = NUM["leviClaro"]
                else:
                    L.m[i], L.t[i] = NUM[fondo], -3


def aleta_levi(L, s, x0, y0, z0, z1, varillas=((78, 26.0), (47, 29.0), (16, 25.0)), celda=2):
    """Aleta de vela de canto (plano XY): tres varillas de hueso que salen en abanico de (x0, y0) hacia afuera (s = ±1) y arriba, y membrana entre ellas
    con la orilla clara y en ondas (más corta a media distancia entre varillas). Todo en celdas de `celda` cubitos."""
    for i in range(0, 14):
        for j in range(-1, 14):
            px, py = (i + 0.5) * celda, (j + 0.5) * celda
            r, a = np.hypot(px, py), np.degrees(np.arctan2(py, px))
            mat = tono = None
            for ar, lr in varillas:
                dx, dy = np.cos(np.radians(ar)), np.sin(np.radians(ar))
                p = px * dx + py * dy
                if 0 <= p <= lr and abs(-px * dy + py * dx) < 1.05:
                    mat, tono = "leviHueso", -3.5 + 1.5 * p / lr
            if mat is None:
                for (a0, l0), (a1, l1) in zip(varillas[:-1], varillas[1:]):
                    if a1 <= a <= a0:
                        f = (a - a1) / (a0 - a1)
                        lim = l1 + (l0 - l1) * f - 4.5 - 2.5 * np.sin(np.pi * f)
                        if r < lim:
                            mat = "leviVela"
                            tono = 2.5 if r > lim - celda * 1.2 else (-1.0 + 1.5 * np.floor(r / 5) / 3 + (1.0 if f > 0.5 else 0.0))
            if mat is None:
                continue
            xa, xb = (x0 + i * celda, x0 + (i + 1) * celda) if s > 0 else (x0 - (i + 1) * celda, x0 - i * celda)
            L.m[xa:xb, y0 + j * celda:y0 + (j + 1) * celda, z0:z1] = NUM[mat]
            L.t[xa:xb, y0 + j * celda:y0 + (j + 1) * celda, z0:z1] = tono


def cuerno_levi(L, x0, x1, y0, z0, tramos, roto=False):
    """Cuerno de coral rojo hacia atrás y arriba en tramos gordos (dy0, dy1, dz0, dz1), cada uno más claro; `roto` = sólo los dos primeros y la punta astillada clara."""
    for k, (ya, yb, za, zb) in enumerate(tramos[:2] if roto else tramos):
        C = L.caja(x0, y0 + ya, z0 + za, x1, y0 + yb, z0 + zb, "leviCoral", -1.0 + k * 1.3)
        for lado in ("der", "izq"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            tinta_fenix(C, lado, np.where((u + v * 2) % 5 == 0, -1.6, 0.0) + np.where((u * 3 + v) % 7 == 0, 1.2, 0.0))
    if roto:
        ya, yb, za, zb = tramos[1]
        L.caja(x0, y0 + yb, z0 + za, x0 + 1, y0 + yb + 2, z0 + za + 2, "leviCoral", 4)
        L.caja(x0 + 1, y0 + yb, z0 + za + 2, x1, y0 + yb + 1, z0 + zb - 1, "leviCoral", 5)


def casco_leviatan():
    """Yelmo del Leviatán: hocico de serpiente marina en bronce viejo que baja como visera, con dientes de hueso en la orilla y ojos celestes; placa con el rombo
    encendido en la frente, casquete y nuca de escamas en hileras, dos aletas de vela a los lados y dos cuernos de coral hacia atrás (uno roto). La cara queda libre."""
    L = Lz(64, 62, 56, (-32, -20, -26), 121)
    c, cz, y0 = 32, 26, 20
    K = L.caja(c - 13, y0 + 1, cz - 13, c + 13, y0 + 12, cz + 13, "leviEscama", 0)
    for lado in ("der", "izq", "atras"):
        W, H = K.tam(lado)
        tinta_fenix(K, lado, escamas_levi(W, H, 6, 5, 3, 0.5) - 0.3)
    T = L.caja(c - 11, y0 + 12, cz - 11, c + 11, y0 + 15, cz + 11, "leviBronce", 0)       # tapa de bronce con duelas y greca de puntos
    W, H = T.tam("arriba")
    v, u = np.mgrid[0:H, 0:W]
    pinta(T, "arriba", (v % 5 == 0), mas=-2.5)
    pinta(T, "arriba", (v % 5 == 1), mas=1.0)
    pinta(T, "arriba", (np.abs(u - W / 2 + 0.5) < 2), mas=1.5)
    for lado in ("der", "izq", "atras"):
        W, H = T.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(T, lado, (v == 0), mas=1.5)
        pinta(T, lado, (u % 4 < 2) & (v == 2), mas=-3)
    N = L.caja(c - 12, y0 - 9, cz + 10, c + 12, y0 + 1, cz + 13, "leviEscama", 1)         # nuca: dos hileras de escamas que cuelgan
    W, H = N.tam("atras")
    tinta_fenix(N, "atras", escamas_levi(W, H, 6, 5, 3, 1.2))
    for u0 in range(0, 24, 6):
        L.caja(c - 12 + u0, y0 - 9, cz + 10, c - 12 + u0 + 1, y0 - 7, cz + 13, None)
        L.caja(c - 12 + u0 + 5, y0 - 9, cz + 10, c - 12 + u0 + 6, y0 - 7, cz + 13, None)
    for s in (-1, 1):                                                                    # quijadas de bronce con greca cuadrada
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        Q = L.caja(x0, y0 - 10, cz - 11, x1, y0 + 1, cz + 3, "leviBronce", 0)
        L.caja(x0, y0 - 6, cz - 13, x1, y0 + 1, cz - 11, "leviBronce", 1)
        lado = "der" if s > 0 else "izq"
        M = Q.hoja(lado)
        marco(M, 3, 2, 8, 7, 1), rect(M, 6, 5, 3, 2)
        pinta(Q, lado, M, mas=-3.5)
        M = Q.hoja(lado)
        rect(M, 0, 10, 14, 1)
        pinta(Q, lado, M, mas=1.5)
    L.caja(c - 10, y0 - 12, cz - 10, c + 10, y0 + 10, cz + 10, None)                     # la cabeza
    L.caja(c - 9, y0 - 12, cz - 16, c + 9, y0 + 4, cz - 9, None)                         # la cara
    # el hocico: tres tramos de bronce que avanzan y se angostan
    S1 = L.caja(c - 13, y0 + 4, cz - 17, c + 13, y0 + 12, cz - 12, "leviBronce", 0)
    S2 = L.caja(c - 9, y0 + 4, cz - 22, c + 9, y0 + 11, cz - 17, "leviBronce", 0.5)
    S3 = L.caja(c - 7, y0 + 4, cz - 25, c + 7, y0 + 9, cz - 22, "leviBronce", 1)
    for S in (S2, S3):
        W, H = S.tam("arriba")
        v, u = np.mgrid[0:H, 0:W]
        pinta(S, "arriba", (v % 3 == 0), mas=-2.2)                                       # duelas, como el hocico del jefe
        pinta(S, "arriba", (np.abs(u - W / 2 + 0.5) < 1.5), mas=1.8)
        for lado in ("der", "izq"):
            W, H = S.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            pinta(S, lado, v == H - 1, mas=-2.5)
            pinta(S, lado, v == 0, mas=1.5)
    W, H = S3.tam("frente")
    v, u = np.mgrid[0:H, 0:W]
    pinta(S3, "frente", (v >= 1) & (v <= 2) & ((u == 3) | (u == 4) | (u == W - 4) | (u == W - 5)), mas=-5)      # narices
    pinta(S3, "frente", v == H - 1, mas=-2.5)
    for s in (-1, 1):                                                                    # ojos celestes que doblan la esquina, con ceja de bronce oscuro
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        L.m[x0:x1, y0 + 7:y0 + 10, cz - 17:cz - 14] = NUM["leviCeleste"]
        L.t[x0:x1, y0 + 10:y0 + 12, cz - 17:cz - 12] -= 2.5
        xe = c + 11 if s > 0 else c - 12
        L.m[xe, y0 + 7:y0 + 10, cz - 17] = NUM["leviClaro"]
    # dientes de hueso en la orilla del hocico; dos colmillos largos en las esquinas
    for (xa, xb, ya, za, zb) in ((-6, -4, 1, -25, -23), (-1, 1, 2, -25, -23), (4, 6, 1, -25, -23), (-9, -7, 1, -21, -19), (7, 9, 1, -21, -19),
                                 (-13, -11, -2, -17, -15), (11, 13, -2, -17, -15)):
        D = L.caja(c + xa, y0 + ya, cz + za, c + xb, y0 + 4, cz + zb, "leviHueso", -3)
        L.t[c + xa:c + xb, y0 + ya, cz + za:cz + zb] += 1.5
    # placa de la frente con el rombo encendido
    G = L.caja(c - 6, y0 + 12, cz - 15, c + 6, y0 + 22, cz - 12, "leviBronce", 1)
    M = G.hoja("frente")
    marco(M, 0, 0, 12, 10, 1)
    pinta(G, "frente", M, mas=1.5)
    rombo_levi(L, "xy", cz - 15, c, y0 + 17, 2, 2, "leviBronce")
    # broche de la nuca (lo que ve la cámara): rombo sobre placa de bronce
    L.caja(c - 5, y0 + 2, cz + 13, c + 5, y0 + 12, cz + 15, "leviBronce", 1)
    rombo_levi(L, "xy", cz + 14, c, y0 + 7, 2, 2, "leviBronce")
    # aletas de vela a los lados, con raíz de bronce
    for s in (-1, 1):
        aleta_levi(L, s, c + s * 13, y0 + 4, cz, cz + 2)
        x0, x1 = (c + 13, c + 16) if s > 0 else (c - 16, c - 13)
        R = L.caja(x0, y0 + 2, cz - 3, x1, y0 + 9, cz + 5, "leviBronce", 2)
        lado = "der" if s > 0 else "izq"
        M = R.hoja(lado)
        marco(M, 1, 1, 6, 5, 1)
        pinta(R, lado, M, mas=-3)
    # cuernos de coral hacia atrás: el derecho entero, el izquierdo roto
    tramos = ((15, 21, 2, 7), (19, 26, 5, 10), (24, 31, 9, 13), (29, 35, 12, 15))
    cuerno_levi(L, c + 5, c + 8, y0, cz, tramos)
    L.caja(c + 5, y0 + 26, cz + 2, c + 8, y0 + 29, cz + 6, "leviCoral", 2)               # una rama
    cuerno_levi(L, c - 8, c - 5, y0, cz, tramos, roto=True)
    return L


def hombrera_leviatan():
    """Hombrera del Leviatán: placa de bronce viejo con greca encendida arriba, escudos con greca adelante y atrás y, por fuera, dos hileras de escamas azules
    que caen sobre el brazo; un percebe y una ramita de coral sobre la placa."""
    L = Lz(40, 40, 32, (-14, -10, -16), 122)
    cx, y0, cz = 14, 10, 16
    filas = ((7, 16, 2, 13, 12, 0.0), (10, 19, -8, 5, 10, 1.2))
    for k, (x0, x1, ya, yb, r, tono) in reversed(list(enumerate(filas))):
        C = L.caja(cx + x0, y0 + ya, cz - r, cx + x1, y0 + yb, cz + r, "leviEscama", tono)
        n = 2 * r // 4
        for z in range(cz - r, cz + r):                                                # orilla de escamas: almenas
            b = (z - (cz - r)) % 6
            if b in (0, 5):
                L.m[cx + x0:cx + x1, y0 + ya:y0 + ya + 2, z] = 0
        W, H = C.tam("der")
        T = escamas_levi(W, H, 6, 5, 3, 0.6)[::-1][:, :]
        v, u = np.mgrid[0:H, 0:W]
        w = (H - 1 - v) % 5                                                             # hileras contadas desde abajo, para que la orilla quede en escama entera
        f = (H - 1 - v) // 5
        b = (u + np.where(f % 2 == 0, 0, 3)) % 6
        mas = np.where(w == 4, -2.4, 0.0) + np.where((b == 0) | (b == 5) if False else (b == 0), -2.2, 0.0) + np.where((w == 0) & (b > 0), 1.9, 0.0) - f * 0.5 + np.where(w == 3, 0.6, 0.0)
        tinta_fenix(C, "der", mas)
        for lado in ("frente", "atras"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            w = (H - 1 - v) % 5
            tinta_fenix(C, lado, np.where(w == 4, -2.4, 0.0) + np.where(w == 0, 1.5, 0.0) + np.where(u % 4 == 0, -1.0, 0.0))
    # placa de bronce: tapa en dos terrazas con greca encendida, y un escudo adelante y otro atrás
    P = L.caja(cx - 9, y0 + 12, cz - 13, cx + 13, y0 + 15, cz + 13, "leviBronce", 0)
    P2 = L.caja(cx - 6, y0 + 15, cz - 9, cx + 10, y0 + 17, cz + 9, "leviBronce", 1)
    M = P2.hoja("arriba")
    espiral(M, 3, 4, 11, 1)
    pinta(P2, "arriba", M, "leviCeleste")
    for lado in ("der", "frente", "atras"):
        W, H = P.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(P, lado, v == 0, mas=1.5)
        pinta(P, lado, (u % 4 < 2) & (v == 2), mas=-3)
    for s in (-1, 1):
        z0, z1 = (cz + 12, cz + 14) if s > 0 else (cz - 14, cz - 12)
        E = L.caja(cx - 6, y0 + 3, z0, cx + 7, y0 + 13, z1, "leviBronce", 0.5)
        L.caja(cx - 3, y0 + 1, z0, cx + 4, y0 + 3, z1, "leviBronce", -0.5)
        lado = "atras" if s > 0 else "frente"
        M = E.hoja(lado)
        espiral(M, 2, 0, 9, 1, espejo=s > 0)
        pinta(E, lado, M, mas=-3.5)
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)                     # el brazo
    x = cx + 14                                                                         # rendija encendida bajo la placa, por fuera
    L.m[x, y0 + 11, cz - 9:cz + 9] = NUM["leviCeleste"]
    L.m[x, y0 + 11, cz - 2:cz + 2] = NUM["leviClaro"]
    L.m[x - 1, y0 + 11, cz - 9:cz + 9] = NUM["leviEscama"]
    # percebe (atrás) y ramita de coral (adelante), sobre la terraza de la placa
    B = L.caja(cx + 3, y0 + 15, cz + 9, cx + 8, y0 + 18, cz + 13, "leviHueso", -4)
    B2 = L.caja(cx + 4, y0 + 18, cz + 10, cx + 7, y0 + 20, cz + 12, "leviHueso", -2.5)
    L.t[cx + 5, y0 + 19, cz + 10:cz + 12] = -6
    L.caja(cx - 3, y0 + 15, cz - 12, cx - 1, y0 + 22, cz - 10, "leviCoral", 0)
    L.caja(cx - 1, y0 + 18, cz - 12, cx + 2, y0 + 20, cz - 10, "leviCoral", 1.5)
    L.caja(cx + 1, y0 + 20, cz - 12, cx + 3, y0 + 23, cz - 10, "leviCoral", 3)
    L.caja(cx - 5, y0 + 20, cz - 12, cx - 3, y0 + 24, cz - 10, "leviCoral", 2.5)
    return L


VARILLAS_LEVI = ((-20, 73), (-10, 80), (0, 71), (10, 78), (20, 74))      # dónde acaba cada varilla de hueso (x, v): disparejas


def capa_leviatan_dibujo():
    """Una vela vieja hecha capa, en una hoja de 44 × 82: material (0 = hueco), tono y relieve. Arriba la barra y el broche de bronce con su cadena y el ancla;
    lona azul verdosa a rayas con cinco varillas de hueso en abanico; en la fila 3 un parche de lona clara con el rombo rojo desteñido; abajo rasgada en ondas
    entre varilla y varilla, con la orilla clara y gotas de luz."""
    W, H = 44, 82
    m = np.zeros((H, W), np.uint8)
    t = np.zeros((H, W), np.float32)
    alto = np.zeros((H, W), np.int8)
    v, u = np.mgrid[0:H, 0:W]
    x = u - 21.5
    ax = np.abs(x)
    # varillas: salen del broche (0, 6) y llegan a sus puntas; se dibujan en escalones de 3 renglones
    vq = np.floor(v / 3) * 3 + 1.5
    xs = [np.round(xe * (0.62 + 0.38 * np.clip((np.minimum(vq, 58.5) - 6) / 52.5, 0, 1))) for xe, ve in VARILLAS_LEVI]
    fin = [ve for _, ve in VARILLAS_LEVI]
    # orilla de abajo de la lona: entre dos varillas se acorta en onda, con mordidas
    borde = np.zeros((H, W))
    sector = np.zeros((H, W), int)
    fr = np.zeros((H, W))
    for k in range(4):
        dentro = (x >= xs[k]) & (x < xs[k + 1])
        f = np.clip((x - xs[k]) / np.maximum(1e-3, xs[k + 1] - xs[k]), 0, 1)
        fq = np.clip(np.floor(f * 3) / 3 + 1 / 6, 0, 1)
        b = np.where(np.abs(f - 0.5) < 0.21, (65, 62, 68, 63)[k], np.where(f < 0.5, fin[k], fin[k + 1]))       # un tajo por sector; cada punta acaba con su varilla
        borde[dentro], sector[dentro], fr[dentro] = b[dentro], k, f[dentro]
    borde = np.floor(borde)
    lona = (x >= xs[0]) & (x < xs[4]) & (v < borde) & (ax < 21.5)
    m[lona] = NUM["leviVela"]
    raya = ((u + 1) // 3) % 2
    tt = -1.2 + raya * 2.2 - (v // 12) * 0.12 + np.where(fr < 0.22, -1.0, 0.0) + np.where(fr > 0.75, 0.6, 0.0)
    tt = tt + np.where(borde - v <= 2, 0.0, 0.0)
    t[lona] = tt[lona]
    orilla = lona & (borde - v <= 2)                         # orilla clara y deshilachada
    m[orilla] = NUM["leviLona"]
    t[orilla] = np.where(borde - v <= 1, 0.5, -1.5)[orilla]
    t[lona & (borde - v == 3)] -= 1.5

    def pon(M, mat=None, tono=None, rel=None, mas=None, todo=False):
        M = M & ((m > 0) | todo)
        if mat is not None:
            m[M] = NUM[mat]
        if tono is not None:
            t[M] = tono
        if rel is not None:
            alto[M] = rel
        if mas is not None:
            t[M] += mas

    # parche de lona clara con el rombo rojo desteñido (fila 3)
    dv = v - 29.5
    r = np.abs(esc(x, 2)) + np.abs(esc(dv, 2))
    par = (ax < 10) & (np.abs(dv) < 10.5)
    pon(par, "leviLona", -1.0)
    pon(par & ((ax > 8.5) | (np.abs(dv) > 9)), mas=-2.5)                                 # costura
    pon(par & (ax > 8.5) & (v % 3 == 0), mas=2.0)
    pon(par & (np.abs(dv) > 9) & (u % 3 == 0), mas=2.0)
    aro = (r <= 8) & (r > 4)
    pon(aro, "leviCoral", 0.5)
    pon(aro & (((u * 5 + v * 3) % 7) == 0), "leviLona", -0.5)                           # desteñido
    pon(aro & (((u * 3 + v * 5) % 5) == 0), mas=-1.2)
    # varillas de hueso (pintadas; la del centro, que es recta, con relieve), con su sombra y la punta que sobresale
    for k, (xe, ve) in enumerate(VARILLAS_LEVI):
        en = (np.abs(x - xs[k] - (0.5 if k in (1, 3) else 0.0)) < (0.51 if k in (1, 3) else 1.01)) & (v >= 9) & (v < ve) & ~((k == 2) & par)
        s = (np.abs(x - xs[k] - 1.5) < 0.51) & (v >= 9) & (v < ve - 3) & (m == NUM["leviVela"])
        pon(s, mas=-1.6)
        m[en & (ax < 22)] = NUM["leviHueso"]
        t[en] = (-4.0 + 1.5 * (v - 9) / (ve - 9) + np.where(v % 6 == 0, -1.5, 0.0) + np.where(np.abs(x - xs[k]) < 0.5, 0.0, 0.0))[en]
        if k == 2:
            alto[en & (v < 60)] = 1
    # barra de los hombros, cadena de ancla y broche de bronce con el rombo
    pon(v < 3, "leviBronce", 0, 1, todo=True)
    m[(v < 3) & (ax >= 15)] = 0
    alto[(v < 3) & (ax >= 15)] = 0
    pon((v == 1) & (u % 6 == 2), mas=3)
    cad = (v >= 3) & (v < 7) & (ax >= 7) & (ax < 15) & lona                              # cadena: eslabones de 4 × 4 con ojo oscuro
    pon(cad, "leviBronce", 1.5)
    pon(cad & ((u % 4) == 3), tono=-3)
    pon(cad & (v >= 4) & (v < 6) & ((u % 4) == 1), tono=-4)
    pon((ax < 7) & (v < 5), "leviBronce", 0, 1, todo=True)
    pon((ax < 6) & (v < 10), "leviBronce", 1, 2, todo=True)
    pon((ax < 6) & (v == 9), mas=-2)
    d = np.floor((ax + 1) / 2) + np.floor((np.abs(v - 4.5) + 1) / 2)
    pon(d <= 2, "leviCeleste", 0, 2)
    pon(d <= 1, "leviBronce", -3, 2)
    pon(d <= 0, "leviClaro", 0, 2)
    # el ancla que cuelga del broche (pintada en bronce, la caña con relieve)
    pon((ax < 1) & (v >= 10) & (v < 19), "leviBronce", 2, 1)
    pon((ax < 3) & (v >= 11) & (v < 13), "leviBronce", 1, 0)
    pon((ax < 6) & (v >= 16) & (v < 18), "leviBronce", 0.5, 0)
    pon((ax >= 5) & (ax < 7) & (v >= 13) & (v < 17), "leviBronce", 1.5, 0)
    pon((ax >= 4) & (ax < 5) & (v >= 13) & (v < 14), "leviBronce", 1.5, 0)
    # gotas de luz: una en la punta de cada varilla y algunas sueltas cayendo
    for k, (xe, ve) in enumerate(VARILLAS_LEVI):
        g = (np.abs(x - xs[k]) < 1.01) & (v >= ve - 2) & (v < ve) & (m > 0) & (k in (0, 4))
        m[g] = NUM["leviCeleste"]
    for gu, gv in ((7, 52), (33, 46), (15, 58), (27, 55), (38, 57)):
        g = (u == gu) & (v >= gv) & (v < gv + 2) & (m == NUM["leviVela"])
        m[g] = NUM["leviCeleste"]
    return m, t, alto


def capa_leviatan(i):
    """Tira i (1–6) de la vela del Leviatán; mismas medidas y origen que `capa`."""
    m, t, alto = capa_leviatan_dibujo()
    cola = 8 if i == 6 else 0
    L = Lz(46, 14 + cola, 6, (-23, -13 - cola, -1.5), 123 + i)
    v0 = (i - 1) * 12
    for dv in range(-1, 13 + cola):
        v = v0 + dv
        if not 0 <= v < 82:
            continue
        y = 13 + cola - (dv + 1)
        for u in range(44):
            if not m[v, u]:
                continue
            x = 1 + u
            L.m[x, y, 0:3 + alto[v, u]] = m[v, u]
            L.t[x, y, 0:3 + alto[v, u]] = t[v, u]
            if MATERIALES[NOMBRES[m[v, u]]].luz:                              # la luz sólo en la cara del dibujo
                L.m[x, y, 0:2 + alto[v, u]] = NUM["leviVela"]
                L.t[x, y, 0:2 + alto[v, u]] = -1
    return L


# ───────────── equipo del Dragón de Jade: jade tallado en escamas + oro viejo + laca roja + cristal de jade, luz de jade ─────────────
for _n, _m in {
    "dragJade": Material(["#03100C", "#061C15", "#0B2E22", "#114332", "#185B43", "#217556", "#2F9069", "#49AB80", "#6FC49B", "#9ADDB8", "#C9F2DC"], 5, 0.06, 0.5, 0.4, 1.1),
    "dragJadeC": Material(["#173F33", "#24594A", "#377461", "#4F8F79", "#6CA790", "#8CBDA6", "#A9D0BB", "#C3E0CE", "#DBEEDF", "#F0FAF2"], 5, 0.06, 0.42, 0.4, 1.1),
    "dragCristal": Material(["#07392B", "#0E5540", "#167A58", "#229E73", "#37BF8E", "#5CD9A8", "#8FECC5", "#C2F8E0", "#EAFFF4"], 4, 0.1, 0.28, 0.35, 1.4),
    "dragOro": Material(["#261505", "#452A08", "#69430E", "#8F6017", "#B28023", "#D0A035", "#E7C052", "#F6DB80", "#FFF1B8"], 4, 0.25, 0.5, 0.45, 1.1),
    "dragLaca": Material(["#2A0709", "#480D0E", "#6C1512", "#8F1E16", "#B02A1B", "#C93E26", "#DD5A36", "#EC7D50", "#F6A377"], 4, 0.04, 0.55, 0.45, 1.1),
    "dragCrema": Material(["#5E5338", "#857852", "#AA9D70", "#CABE90", "#E2D8B0", "#F2EBCD", "#FCF9EA"], 4, 0.0, 0.8, 0.4, 0.9),
    "dragLuz": Material(luz="#4DFFC0", derrame=1, fuerza=0.3),
    "dragLuzC": Material(luz="#D8FFF0", derrame=1, fuerza=0.25),
}.items():
    material(_n, _m)


def escamas_drag(W, H, ancho=6, alto=5, corre=3, sube=0.0, abajo=False):
    """Escamas de jade pintadas en hileras: junta oscura arriba y a un lado, FILO CLARO abajo (dos cuadritos más claros en la punta). Regresa cuánto sumar al tono
    [v][u]. `abajo` = cuenta las hileras desde la orilla de abajo (para que la orilla acabe en escama entera)."""
    v, u = np.mgrid[0:H, 0:W]
    if abajo:
        v = (H - 1 - v)
        f, w = v // alto, alto - 1 - v % alto
    else:
        f, w = v // alto, v % alto
    b = (u + np.where(f % 2 == 0, 0, corre)) % ancho
    t = (-f if abajo else f) * sube + (w - alto / 2) * 0.35
    t = t + np.where(w == 0, -2.6, 0.0) + np.where(b == 0, -2.2, 0.0)
    t = t + np.where((w == alto - 1) & (b > 0), 2.4, 0.0)
    t = t + np.where((w == alto - 2) & (b > 1) & (b < ancho - 1), 0.8, 0.0)
    t = t + np.where((f * 7 + (u + np.where(f % 2 == 0, 0, corre)) // ancho * 3) % 5 == 0, -0.9, 0.0)
    return t


def perla_drag(L, plano, k, cu, cv, n=2, g=2, fondo="dragOro"):
    """La perla del dragón en cuadros gordos, pintada en una cara: aro de luz de jade, hueco oscuro y centro casi blanco ("xy": cara z = k; "zy": cara x = k)."""
    r = (n + 0.5) * g
    for a in range(int(cu - r), int(cu + r)):
        for b in range(int(cv - r), int(cv + r)):
            da, db = abs(np.floor((a - (cu - g / 2)) / g)), abs(np.floor((b - (cv - g / 2)) / g))
            d = max(da, db) if (da + db) < 2 * n else 99           # cuadro con las esquinas cortadas: se lee redonda
            if d > n:
                continue
            i = (a, b, k) if plano == "xy" else (k, b, a)
            if L.m[i]:
                if d == n:
                    L.m[i] = NUM["dragLuz"]
                elif d == 0:
                    L.m[i] = NUM["dragLuzC"]
                else:
                    L.m[i], L.t[i] = NUM[fondo], -3.5


def cuerno_drag(L, x0, x1, y0, z0, tramos, ramas):
    """Cuerno de oro hacia atrás y arriba en tramos gordos (dy0, dy1, dz0, dz1), cada uno más claro, con anillos pintados; `ramas` = puntas de venado."""
    for k, (ya, yb, za, zb) in enumerate(tramos):
        C = L.caja(x0, y0 + ya, z0 + za, x1, y0 + yb, z0 + zb, "dragOro", -1.2 + k * 1.3)
        for lado in ("der", "izq"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            tinta_fenix(C, lado, np.where((u + v) % 4 == 0, -1.8, 0.0) + np.where((u + v) % 4 == 1, 1.0, 0.0))
    for k, (ya, yb, za, zb) in enumerate(ramas):
        L.caja(x0, y0 + ya, z0 + za, x1, y0 + yb, z0 + zb, "dragOro", 2.0 + k)


def casco_dragon():
    """Corona del Dragón de Jade: casquete de escamas de jade con aro y tapa de oro, la frente del dragón (ceño de jade claro con cejas de oro, ojos de luz y
    hociquito), placa alta de oro con la perla encendida entre dos garritas, dos cuernos de oro ramificados hacia atrás, melena corta de cristal de jade en
    picos a los lados y un par de bigotes de oro que caen adelante, por fuera de la cara. La cara queda libre."""
    L = Lz(64, 64, 60, (-32, -20, -30), 131)
    c, cz, y0 = 32, 30, 20
    K = L.caja(c - 13, y0 + 1, cz - 13, c + 13, y0 + 11, cz + 13, "dragJade", 0)
    for lado in ("der", "izq", "atras"):
        W, H = K.tam(lado)
        tinta_fenix(K, lado, escamas_drag(W, H, 6, 5, 3, 0.4) - 0.2)
    A = L.caja(c - 14, y0 + 9, cz - 14, c + 14, y0 + 12, cz + 14, "dragOro", 0)            # aro de oro con greca de puntos
    for lado in ("der", "izq", "atras"):
        W, H = A.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(A, lado, v == 0, mas=1.8)
        pinta(A, lado, (u % 4 < 2) & (v == 1), mas=-3)
        pinta(A, lado, v == 2, mas=-1.2)
    T = L.caja(c - 11, y0 + 12, cz - 11, c + 11, y0 + 14, cz + 11, "dragJadeC", 0)          # tapa: tejas de jade claro, como el lomo del jefe
    W, H = T.tam("arriba")
    v, u = np.mgrid[0:H, 0:W]
    pinta(T, "arriba", (v % 4 == 0), mas=-2.6)
    pinta(T, "arriba", (v % 4 == 3), mas=1.4)
    pinta(T, "arriba", ((u + (v // 4) * 2) % 4 == 0), mas=-1.4)
    pinta(T, "arriba", (np.abs(u - W / 2 + 0.5) < 1.5), "dragOro", 1.5)
    N = L.caja(c - 12, y0 - 8, cz + 10, c + 12, y0 + 1, cz + 13, "dragJade", 1)            # nuca: escamas que cuelgan
    W, H = N.tam("atras")
    tinta_fenix(N, "atras", escamas_drag(W, H, 6, 5, 3, 0.9, abajo=True) - 0.8)
    for u0 in (5, 11, 17):
        L.caja(c - 12 + u0, y0 - 8, cz + 10, c - 12 + u0 + 2, y0 - 6, cz + 13, None)
    for s in (-1, 1):                                                                    # carrilleras de oro con una nube en greca
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        Q = L.caja(x0, y0 - 8, cz - 9, x1, y0 + 1, cz + 4, "dragOro", 0)
        lado = "der" if s > 0 else "izq"
        M = Q.hoja(lado)
        espiral(M, 3, 1, 7, 1, espejo=s < 0)
        pinta(Q, lado, M, mas=-3.5)
        M = Q.hoja(lado)
        rect(M, 0, 8, 13, 1)
        pinta(Q, lado, M, "dragLaca", 1)
    L.caja(c - 10, y0 - 12, cz - 10, c + 10, y0 + 10, cz + 10, None)                     # la cabeza
    L.caja(c - 9, y0 - 12, cz - 18, c + 9, y0 + 4, cz - 9, None)                         # la cara
    # la frente del dragón: ceño de jade claro, hociquito con narices, cejas de oro en escalón y ojos de luz en las esquinas
    F = L.caja(c - 13, y0 + 4, cz - 17, c + 13, y0 + 10, cz - 12, "dragJadeC", -0.5)
    W, H = F.tam("frente")
    v, u = np.mgrid[0:H, 0:W]
    pinta(F, "frente", v == H - 1, mas=-2.5)
    pinta(F, "frente", (v == H - 2) & (u % 3 != 0), mas=1.2)
    S = L.caja(c - 5, y0 + 4, cz - 21, c + 5, y0 + 9, cz - 17, "dragJadeC", 1.0)
    W, H = S.tam("frente")
    v, u = np.mgrid[0:H, 0:W]
    pinta(S, "frente", (v >= 1) & (v <= 2) & ((u == 2) | (u == W - 3)), mas=-6)
    pinta(S, "frente", v == H - 1, mas=-2.5)
    W, H = S.tam("arriba")
    v, u = np.mgrid[0:H, 0:W]
    pinta(S, "arriba", (v % 2 == 0), mas=-1.8)
    pinta(S, "arriba", (np.abs(u - W / 2 + 0.5) < 1.5), mas=2.0)
    for s in (-1, 1):
        x0, x1 = (c + 6, c + 14) if s > 0 else (c - 14, c - 6)
        L.caja(x0, y0 + 8, cz - 18, x1, y0 + 11, cz - 12, "dragOro", 1)                  # ceja
        xa, xb = (c + 7, c + 11) if s > 0 else (c - 11, c - 7)
        L.m[xa:xb, y0 + 5:y0 + 8, cz - 17] = NUM["dragLuz"]
        xe = c + 8 if s > 0 else c - 9
        L.m[xe, y0 + 5:y0 + 8, cz - 17] = NUM["dragLuzC"]
    # placa alta de oro (la corona), con la perla entre dos garritas
    G = L.caja(c - 6, y0 + 11, cz - 16, c + 6, y0 + 23, cz - 13, "dragOro", 0.5)
    L.caja(c - 4, y0 + 23, cz - 16, c + 4, y0 + 26, cz - 13, "dragOro", 1.5)
    L.caja(c - 2, y0 + 26, cz - 16, c + 2, y0 + 29, cz - 13, "dragOro", 2.5)
    M = G.hoja("frente")
    marco(M, 0, 0, 12, 12, 1)
    pinta(G, "frente", M, mas=1.6)
    perla_drag(L, "xy", cz - 16, c, y0 + 17, 2, 2, "dragOro")
    for s in (-1, 1):                                                                    # garritas: suben por fuera de la placa y cierran sobre la perla
        x0, x1 = (c + 6, c + 9) if s > 0 else (c - 9, c - 6)
        L.caja(x0, y0 + 11, cz - 18, x1, y0 + 21, cz - 14, "dragOro", -1)
        x0, x1 = (c + 4, c + 8) if s > 0 else (c - 8, c - 4)
        L.caja(x0, y0 + 20, cz - 19, x1, y0 + 23, cz - 16, "dragOro", 2.5)
    # broche de la nuca (lo que ve la cámara): la perla sobre placa de oro
    L.caja(c - 5, y0 + 1, cz + 13, c + 5, y0 + 11, cz + 15, "dragOro", 1)
    perla_drag(L, "xy", cz + 14, c, y0 + 6, 2, 2, "dragOro")
    # cuernos de oro ramificados hacia atrás
    tramos = ((13, 20, -1, 4), (18, 26, 3, 8), (24, 32, 7, 11), (30, 36, 10, 13))
    ramas = ((23, 26, -2, 3), (26, 31, -4, -1))
    for s in (-1, 1):
        x0, x1 = (c + 5, c + 8) if s > 0 else (c - 8, c - 5)
        cuerno_drag(L, x0, x1, y0, cz, tramos, ramas)
    # melena corta de cristal de jade: tres picos por lado, de canto
    for s in (-1, 1):
        for (xa, xb, ya, yb, tono) in ((14, 18, 4, 11, -1.0), (18, 22, 7, 13, 2.5), (13, 18, -5, 2, -2.0), (18, 21, -6, -2, 2.0)):
            x0, x1 = (c + xa, c + xb) if s > 0 else (c - xb, c - xa)
            L.caja(x0, y0 + ya, cz + 1, x1, y0 + yb, cz + 5, "dragCristal", tono)
    # bigotes de oro: salen de las cejas, van al frente, caen por fuera de la cara y rematan en una punta de cristal
    for s in (-1, 1):
        def bx(a, b):
            return (c + a, c + b) if s > 0 else (c - b, c - a)
        x0, x1 = bx(11, 13)
        L.caja(x0, y0 + 6, cz - 23, x1, y0 + 8, cz - 17, "dragOro", 1)
        x0, x1 = bx(11, 13)
        L.caja(x0, y0 - 3, cz - 25, x1, y0 + 7, cz - 23, "dragOro", 2)
        x0, x1 = bx(13, 16)
        L.caja(x0, y0 - 5, cz - 25, x1, y0 - 2, cz - 23, "dragCristal", 3)
    return L


def hombrera_dragon():
    """Hombrera del Dragón: tres hileras de escamas de jade con filo claro que caen sobre el brazo; encima, sobre un zócalo de laca roja con canto de oro,
    una cabecita de león guardián de oro que muerde un aro, y del aro cuelga un borlón rojo."""
    L = Lz(44, 42, 32, (-14, -10, -16), 132)
    cx, y0, cz = 14, 10, 16
    filas = ((6, 15, 5, 13, 12, 0.6), (9, 17, -2, 7, 11, -0.3), (11, 19, -9, 0, 10, -1.2))
    for k, (x0, x1, ya, yb, r, tono) in reversed(list(enumerate(filas))):
        C = L.caja(cx + x0, y0 + ya, cz - r, cx + x1, y0 + yb, cz + r, "dragJade", tono)
        for z in range(cz - r, cz + r):                                                # orilla en almenas: cada escama acaba en punta cuadrada
            b = (z - (cz - r) - (0 if r % 3 == 0 else r % 3)) % 6
            if k > 0 and b in (0, 5):
                L.m[cx + x0:cx + x1, y0 + ya:y0 + ya + 2, z] = 0
        W, H = C.tam("der")
        v, u = np.mgrid[0:H, 0:W]
        w = (H - 1 - v) % 5
        f = (H - 1 - v) // 5
        b = (u + np.where(f % 2 == 0, 0, 3)) % 6
        mas = np.where(w == 4, -2.6, 0.0) + np.where(b == 0, -2.2, 0.0) + np.where((w == 0) & (b > 0), 2.6, 0.0) + np.where((w == 1) & (b > 1) & (b < 5), 0.9, 0.0)
        tinta_fenix(C, "der", mas)
        for lado in ("frente", "atras"):
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            w = (H - 1 - v) % 5
            tinta_fenix(C, lado, np.where(w == 4, -2.6, 0.0) + np.where(w == 0, 2.2, 0.0) + np.where(u % 4 == 0, -1.2, 0.0))
    # zócalo de laca roja con canto de oro, y escudos de oro con nube adelante y atrás
    P = L.caja(cx - 9, y0 + 12, cz - 13, cx + 13, y0 + 15, cz + 13, "dragLaca", 0)
    for lado in ("der", "frente", "atras", "izq"):
        W, H = P.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(P, lado, v == 0, "dragOro", 2)
        pinta(P, lado, (u % 4 == 1) & (v == 1), mas=2.5)
    W, H = P.tam("arriba")
    v, u = np.mgrid[0:H, 0:W]
    pinta(P, "arriba", (u < 2) | (u >= W - 2) | (v < 2) | (v >= H - 2), "dragOro", 1)
    pinta(P, "arriba", ((u + v) % 6 == 0) & (u >= 2) & (u < W - 2) & (v >= 2) & (v < H - 2), mas=-2)
    for s in (-1, 1):
        z0, z1 = (cz + 12, cz + 14) if s > 0 else (cz - 14, cz - 12)
        E = L.caja(cx - 6, y0 + 3, z0, cx + 7, y0 + 13, z1, "dragOro", 0.5)
        L.caja(cx - 3, y0 + 1, z0, cx + 4, y0 + 3, z1, "dragOro", -0.5)
        lado = "atras" if s > 0 else "frente"
        M = E.hoja(lado)
        espiral(M, 2, 0, 9, 1, espejo=s > 0)
        pinta(E, lado, M, mas=-3.5)
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)                     # el brazo
    # cabecita de león guardián (mira hacia afuera, +X): cabeza, melena en rizos atrás, ceño, hocico y orejas
    H1 = L.caja(cx - 1, y0 + 15, cz - 6, cx + 11, y0 + 24, cz + 6, "dragOro", 0)
    L.caja(cx - 4, y0 + 15, cz - 8, cx + 3, y0 + 26, cz + 8, "dragOro", -1.5)           # melena
    L.caja(cx + 11, y0 + 15, cz - 4, cx + 15, y0 + 20, cz + 4, "dragOro", 1.5)          # hocico
    L.caja(cx + 9, y0 + 22, cz - 7, cx + 13, y0 + 25, cz + 7, "dragOro", 2.5)           # ceño
    for z0, z1 in ((cz - 8, cz - 5), (cz + 5, cz + 8)):
        L.caja(cx + 3, y0 + 24, z0, cx + 7, y0 + 28, z1, "dragOro", 2)                 # orejas
    for z0, z1 in ((cz - 5, cz - 2), (cz + 2, cz + 5)):                                  # ojos de luz bajo el ceño
        L.m[cx + 10, y0 + 20:y0 + 22, z0:z1] = NUM["dragLuz"]
    L.t[cx + 14, y0 + 18:y0 + 20, cz - 1:cz + 1] = -6                                    # nariz
    L.t[cx + 14, y0 + 15:y0 + 17, cz - 4:cz + 4] = -5                                    # boca
    L.m[cx + 14, y0 + 15:y0 + 17, cz - 3] = NUM["dragCrema"]                             # colmillos
    L.m[cx + 14, y0 + 15:y0 + 17, cz + 2] = NUM["dragCrema"]
    for z in range(cz - 8, cz + 8):                                                     # rizos de la melena, pintados
        for y in range(y0 + 15, y0 + 26):
            for x in range(cx - 4, cx + 3):
                if L.m[x, y, z] and ((z - cz + 8) // 4 + (y - y0 - 15) // 4) % 2 == 0 and x < cx + 3:
                    L.t[x, y, z] -= 1.6 if ((z - cz + 8) % 4 and (y - y0 - 15) % 4) else 3.0
    # el aro que muerde y el borlón rojo que cuelga de él
    x = cx + 15
    for (ya, yb, za, zb) in ((13, 15, -5, 5), (6, 8, -5, 5), (8, 13, -5, -3), (8, 13, 3, 5)):
        L.caja(x, y0 + ya, cz + za, x + 2, y0 + yb, cz + zb, "dragOro", 2)
    L.caja(x + 2, y0 + 4, cz - 2, x + 5, y0 + 8, cz + 2, "dragOro", 0)                  # nudo
    B = L.caja(x + 2, y0 - 7, cz - 2, x + 5, y0 + 4, cz + 2, "dragLaca", 1)             # borlón
    for lado in ("der", "frente", "atras"):
        W, H = B.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(B, lado, (u % 2 == 0), mas=-1.8)
        pinta(B, lado, v >= H - 2, "dragCrema", 1)
        pinta(B, lado, v == 2, "dragOro", 2)
    return L


def capa_dragon_dibujo():
    """El lomo del dragón hecho capa, en una hoja de 44 × 82: material (0 = hueco), tono y relieve. Arriba la barra y el broche de oro en nube en espiral;
    escamas de jade grandes que se oscurecen hacia abajo, cresta de picos de oro por el centro (con relieve), orilla roja laqueada con filete de oro, y al
    final dos puntas como la cola, con flecos claros y una gota de luz en cada una."""
    W, H = 44, 82
    m = np.zeros((H, W), np.uint8)
    t = np.zeros((H, W), np.float32)
    alto = np.zeros((H, W), np.int8)
    v, u = np.mgrid[0:H, 0:W]
    x = u - 21.5
    ax = np.abs(x)
    # silueta: hombros angostos, se ensancha en escalones (como placas encimadas) y acaba en dos puntas
    medio = np.select([v < 12, v < 24, v < 36, v < 60], [16, 18, 20, 21], 21).astype(float)
    cuerpo = (ax < medio) & (v < 60)
    # las dos colas: centradas en ±11, de 11 de ancho hasta acabar en punta, en escalones de 4 renglones
    k = np.clip((v - 60) // 5, 0, 4)
    anc = np.select([k == 0, k == 1, k == 2, k == 3], [9.5, 7.5, 5.5, 3.5], 1.5)
    cen = 11.5 + k * 0.0
    colas = (v >= 60) & (v < 82) & (np.abs(ax - cen) < anc)
    forma = cuerpo | colas
    m[forma] = NUM["dragJade"]
    # escamas grandes (8 × 6) que se oscurecen hacia abajo
    al, an = 6, 8
    f, w = v // al, v % al
    b = (u + np.where(f % 2 == 0, 2, 6)) % an
    tt = 2.2 - 4.6 * (v / 81.0) + (w - al / 2) * 0.3
    tt = tt + np.where(w == 0, -2.6, 0.0) + np.where(b == 0, -2.4, 0.0)
    tt = tt + np.where((w == al - 1) & (b > 0), 2.6, 0.0) + np.where((w == al - 2) & (b > 1) & (b < an - 1), 1.0, 0.0)
    tt = tt + np.where((w == 1) & (b == 1), 0.8, 0.0)
    tt = tt + np.where((f * 5 + (u + np.where(f % 2 == 0, 2, 6)) // an * 3) % 4 == 0, -0.8, 0.6)
    t[forma] = tt[forma]

    def pon(M, mat=None, tono=None, rel=None, mas=None, todo=False):
        M = M & ((m > 0) | todo)
        if mat is not None:
            m[M] = NUM[mat]
        if tono is not None:
            t[M] = tono
        if rel is not None:
            alto[M] = rel
        if mas is not None:
            t[M] += mas

    # panza: a cada lado de la cresta una hilera de escudos claros (como la garganta del jefe)
    # orilla roja laqueada con filete de oro por dentro
    def corre(M, du, dv):
        P = np.zeros((H + 8, W + 8), bool)
        P[4:-4, 4:-4] = M
        return P[4 - dv:4 - dv + H, 4 - du:4 - du + W]
    borde = forma & ~(corre(forma, 2, 0) & corre(forma, -2, 0))
    borde |= forma & (v >= 58) & ~corre(forma, 0, -2)
    pon(borde, "dragLaca", 0.5)
    pon(borde & (v % 4 == 0), mas=-1.8)
    filete = forma & ~borde & ~(corre(forma & ~borde, 1, 0) & corre(forma & ~borde, -1, 0))
    pon(filete, "dragOro", 1.0)
    pon(filete & (v % 6 == 0), mas=-2.5)
    # cresta: picos de oro por el centro, uno cada 6 renglones, apuntando hacia abajo; el corazón de cada uno con relieve
    cw = (v - 12) % 6
    cr = (v >= 12) & (v < 60)
    pico = cr & (ax < np.select([cw == 0, cw == 1, cw == 2, cw == 3, cw == 4], [4, 4, 3, 2, 1], 0))
    pon(pico, "dragOro", 0.5)
    pon(pico & (cw == 0), mas=2.5)
    pon(pico & (ax > 2) & (cw > 0), mas=-1.5)
    pon(pico & (cw == 4), mas=-2.0)
    pon(cr & (ax < 2) & (cw <= 2), rel=1)
    pon(cr & (ax < 5) & (cw == 5), mas=-2.5)                                              # sombra bajo cada pico
    # barra de los hombros y broche de oro: nube en espiral con la perla de luz al centro
    pon(v < 3, "dragOro", 0, 1, todo=True)
    m[(v < 3) & (ax >= 16)] = 0
    alto[(v < 3) & (ax >= 16)] = 0
    pon((v == 1) & (u % 4 < 2) & (ax < 16), mas=-3)
    pon((v == 0) & (ax < 16), mas=1.5)
    nube = ((ax < 9) & (v < 9)) | ((ax < 6) & (v < 12))
    pon(nube, "dragOro", 0.5, 2, todo=True)
    pon(((ax >= 8) | (v == 8)) & (ax < 9) & (v < 9), mas=-2)
    pon((ax < 6) & (v == 11), mas=-2.5)
    S = np.zeros((H, W), bool)                                                            # la espiral, a cada lado de la perla (espejo)
    for (ua, va, w_, h_) in ((1, 1, 6, 1), (1, 1, 1, 6), (1, 6, 4, 1), (4, 3, 1, 4), (3, 3, 2, 1)):
        S[va + 1:va + 1 + h_, 13 + ua:13 + ua + w_] = True
        S[va + 1:va + 1 + h_, 31 - ua - w_:31 - ua] = True
    pon(S, mas=-4.0)
    d = np.maximum(np.floor((ax + 1) / 2), np.floor((np.abs(v - 5.5) + 1) / 2))
    pon(d <= 1, "dragLuz", 0, 2)
    pon(d <= 0, "dragLuzC", 0, 2)
    # flecos claros en la punta de cada cola y una gota de luz
    fin = forma & (v >= 60) & ~corre(forma, 0, -1)
    pon(fin | (forma & (v >= 78)), "dragCrema", 1.0)
    pon(forma & (v >= 78) & (u % 2 == 0), mas=-2.0)
    pon((np.abs(ax - 11.5) < 1) & (v >= 72) & (v < 76), "dragLuz")
    pon((np.abs(ax - 11.5) < 1) & (v >= 73) & (v < 75), "dragLuzC")
    return m, t, alto


def capa_dragon(i):
    """Tira i (1–6) de la capa del Dragón; mismas medidas y origen que `capa`."""
    m, t, alto = capa_dragon_dibujo()
    cola = 8 if i == 6 else 0
    L = Lz(46, 14 + cola, 6, (-23, -13 - cola, -1.5), 133 + i)
    v0 = (i - 1) * 12
    for dv in range(-1, 13 + cola):
        v = v0 + dv
        if not 0 <= v < 82:
            continue
        y = 13 + cola - (dv + 1)
        for u in range(44):
            if not m[v, u]:
                continue
            x = 1 + u
            L.m[x, y, 0:3 + alto[v, u]] = m[v, u]
            L.t[x, y, 0:3 + alto[v, u]] = t[v, u]
            if MATERIALES[NOMBRES[m[v, u]]].luz:                              # la luz sólo en la cara del dibujo
                L.m[x, y, 0:2 + alto[v, u]] = NUM["dragJade"]
                L.t[x, y, 0:2 + alto[v, u]] = -2
    return L


# ───────────── equipo del Dios Olvidado: mármol gris cálido + obsidiana azul negra + oro viejo; luz de sol, celeste en el sello ─────────────
for _n, _m in {
    "diosMarmol": Material(["#27232F", "#3E3842", "#575056", "#70686A", "#89807C", "#A0978C", "#B3AB9D", "#C5BEAE", "#D5CFBF", "#E4DFD1"], 6, 0.0, 0.9, 0.5, 1.0),
    "diosObs": Material(["#05050A", "#0B0C16", "#141626", "#1F2238", "#2D3150", "#42476D", "#5F6690", "#8A92BC", "#C3CBEA"], 2, 0.06, 0.55, 0.4, 1.25),
    "diosOro": Material(["#4A2405", "#7A4409", "#A8680F", "#CF8C15", "#E8A51C", "#F5BB2C", "#FFD147", "#FFE57C", "#FFF6C2"], 4, 0.16, 0.55, 0.45, 1.1),
    "diosGrieta": Material(["#2A1160", "#4A1F96", "#6E35C8", "#9150EE", "#B26BFF", "#CC96FF", "#E6C8FF"], 4, 0.0, 0.5, 0.2, 1.0),
    "diosLuz": Material(luz="#FFF2B8", derrame=1, fuerza=0.3),
    "diosCel": Material(luz="#7FE8FF", derrame=1, fuerza=0.3),
    "diosVio": Material(luz="#B26BFF", derrame=1, fuerza=0.3),
}.items():
    material(_n, _m)


def sillares_dios(C, lado, alto=4, largo=7):
    """Juntas de sillar pintadas en una cara de mármol: hiladas de `alto` con la junta corrida a media pieza, filo claro arriba de cada una."""
    W, H = C.tam(lado)
    v, u = np.mgrid[0:H, 0:W]
    f = v // alto
    b = (u + np.where(f % 2 == 0, 0, largo // 2)) % largo
    tinta_fenix(C, lado, np.where(v % alto == alto - 1, -2.4, 0.0) + np.where(b == 0, -1.8, 0.0) + np.where((v % alto == 0) & (b > 0), 1.2, 0.0) + np.where((f * 3 + (u // largo)) % 4 == 0, -0.7, 0.3))


def casco_dios():
    """Corona del Dios Olvidado: casquete de mármol en sillares con aro de oro, corona en tres escalones (mármol, oro, mármol) con almenas de oro, la placa
    del sol al frente (cuadro de luz con rayos de oro) y, flotando detrás de la cabeza, un disco solar de dos anillos (oro por fuera, luz por dentro) con
    ocho picos escalonados. Carrilleras de obsidiana con filete de oro. La cara queda libre."""
    L = Lz(64, 64, 60, (-32, -20, -30), 151)
    c, cz, y0 = 32, 30, 20
    K = L.caja(c - 13, y0 + 1, cz - 13, c + 13, y0 + 11, cz + 13, "diosMarmol", 0)
    for lado in ("der", "izq", "atras"):
        sillares_dios(K, lado, 5, 8)
    A = L.caja(c - 14, y0 + 9, cz - 14, c + 14, y0 + 12, cz + 14, "diosOro", 0)            # aro de oro con greca de cuadros
    for lado in ("der", "izq", "atras", "frente"):
        W, H = A.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(A, lado, v == 0, mas=1.8)
        pinta(A, lado, (u % 4 < 2) & (v == 1), mas=-3)
        pinta(A, lado, v == 2, mas=-1.2)
    T1 = L.caja(c - 12, y0 + 12, cz - 12, c + 12, y0 + 16, cz + 12, "diosMarmol", 1.0)      # corona en escalones
    for lado in ("der", "izq", "atras", "frente"):
        sillares_dios(T1, lado, 4, 6)
    T2 = L.caja(c - 9, y0 + 16, cz - 9, c + 9, y0 + 19, cz + 9, "diosOro", 0.5)
    for lado in ("der", "izq", "atras", "frente"):
        W, H = T2.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(T2, lado, (u % 3 == 0), mas=-2.2)
        pinta(T2, lado, v == 0, mas=1.6)
    T3 = L.caja(c - 6, y0 + 19, cz - 6, c + 6, y0 + 21, cz + 6, "diosMarmol", 2.0)
    W, H = T3.tam("arriba")
    v, u = np.mgrid[0:H, 0:W]
    pinta(T3, "arriba", (np.maximum(np.abs(u - W / 2 + 0.5), np.abs(v - H / 2 + 0.5)) < 3), "diosOro", 1.5)
    pinta(T3, "arriba", (np.maximum(np.abs(u - W / 2 + 0.5), np.abs(v - H / 2 + 0.5)) < 1.5), "diosLuz")
    for sx in (-1, 1):                                                                   # almenas de oro en las esquinas del primer escalón
        for sz in (-1, 1):
            x0 = c + 9 if sx > 0 else c - 12
            z0 = cz + 9 if sz > 0 else cz - 12
            L.caja(x0, y0 + 16, z0, x0 + 3, y0 + 20, z0 + 3, "diosOro", 2.0)
    N = L.caja(c - 12, y0 - 8, cz + 10, c + 12, y0 + 1, cz + 13, "diosObs", 1)             # nuca de obsidiana con filete de oro abajo
    W, H = N.tam("atras")
    v, u = np.mgrid[0:H, 0:W]
    pinta(N, "atras", v >= H - 2, "diosOro", 1)
    pinta(N, "atras", (u % 6 == 0) & (v < H - 2), mas=-1.5)
    pinta(N, "atras", (u % 6 == 1) & (v < H - 2), mas=1.5)
    for s in (-1, 1):                                                                    # carrilleras de obsidiana con canto de oro
        x0, x1 = (c + 10, c + 13) if s > 0 else (c - 13, c - 10)
        Q = L.caja(x0, y0 - 8, cz - 9, x1, y0 + 1, cz + 4, "diosObs", 0.5)
        lado = "der" if s > 0 else "izq"
        M = Q.hoja(lado)
        marco(M, 0, 0, 13, 9, 1)
        pinta(Q, lado, M, "diosOro", 1)
        M = Q.hoja(lado)
        rombo(M, 6, 4, 2, 1)
        pinta(Q, lado, M, "diosGrieta", 1)
    L.caja(c - 10, y0 - 12, cz - 10, c + 10, y0 + 10, cz + 10, None)                     # la cabeza
    L.caja(c - 9, y0 - 12, cz - 18, c + 9, y0 + 4, cz - 9, None)                         # la cara
    F = L.caja(c - 13, y0 + 4, cz - 15, c + 13, y0 + 10, cz - 12, "diosMarmol", 0.5)      # frente de mármol con visera de oro
    W, H = F.tam("frente")
    v, u = np.mgrid[0:H, 0:W]
    pinta(F, "frente", v >= H - 2, "diosOro", 0.5)
    pinta(F, "frente", (v == H - 1) & (u % 3 == 0), mas=-2.5)
    pinta(F, "frente", (v < H - 2) & (u % 7 == 0), mas=-1.8)
    # la placa del sol: oro, alta, en escalón; cuadro de luz al centro y ocho rayos pintados
    G = L.caja(c - 7, y0 + 8, cz - 18, c + 7, y0 + 24, cz - 15, "diosOro", 0.5)
    L.caja(c - 5, y0 + 24, cz - 18, c + 5, y0 + 27, cz - 15, "diosOro", 1.5)
    L.caja(c - 2, y0 + 27, cz - 18, c + 2, y0 + 30, cz - 15, "diosOro", 2.5)
    W, H = G.tam("frente")
    v, u = np.mgrid[0:H, 0:W]
    du, dv = np.abs(u - W / 2 + 0.5), np.abs(v - H / 2 + 0.5)
    pinta(G, "frente", (np.maximum(du, dv) > 6) | (du > 6), mas=1.6)
    rayo = ((du < 1) | (dv < 1) | (np.abs(du - dv) < 1)) & (np.maximum(du, dv) < 6.5) & (np.maximum(du, dv) > 3)
    pinta(G, "frente", rayo, mas=-3.5)
    pinta(G, "frente", np.maximum(du, dv) < 3, "diosLuz")
    pinta(G, "frente", (np.maximum(du, dv) < 3) & (np.maximum(du, dv) > 2), "diosOro", 3.0)
    # el disco solar que flota detrás de la cabeza: dos anillos en escalones gordos y ocho picos
    dz0, dz1 = cz + 18, cz + 21
    cy = y0 + 10
    x, y = np.mgrid[0:64, 0:64]
    P = 3                                                                                # lado de cada escalón
    qx, qy = (np.floor((x - c) / P) + 0.5) * P, (np.floor((y - cy) / P) + 0.5) * P
    r = np.hypot(qx, qy)
    fuera = (r >= 17.5) & (r < 22.5)
    dentro = (r >= 9.5) & (r < 13.5)
    for z in range(dz0, dz1):
        L.m[:, :, z][fuera] = NUM["diosOro"]
        L.t[:, :, z][fuera] = (np.where((np.floor((x - c) / P) + np.floor((y - cy) / P)) % 2 == 0, 1.2, -0.8))[fuera]
        L.m[:, :, z][dentro] = NUM["diosMarmol"]
        L.t[:, :, z][dentro] = 2.0
    L.m[:, :, dz1 - 1][dentro] = NUM["diosLuz"]                                          # y por la cara de atrás (la que ve la cámara)
    for k in range(8):                                                                   # picos: largos en los ejes, cortos en las diagonales
        a = k * np.pi / 4
        largo = 9 if k % 2 == 0 else 5
        for j, (d, w) in enumerate(((22, 3), (25, 2), (28, 1)) if k % 2 == 0 else ((21, 3), (24, 1.5))):
            px, py = c + np.cos(a) * d, cy + np.sin(a) * d
            x0, y0_, x1, y1 = int(round(px - w)), int(round(py - w)), int(round(px + w)), int(round(py + w))
            x0, y0_, x1, y1 = max(x0, 0), max(y0_, 0), min(x1, 64), min(y1, 64)
            if x1 > x0 and y1 > y0_:
                L.caja(x0, y0_, dz0, x1, y1, dz1, "diosOro", 1.5 + j)
    for s in (-1, 1):                                                                    # dos tirantes de oro lo unen a la nuca (para que no parezca pegado)
        x0, x1 = (c + 4, c + 6) if s > 0 else (c - 6, c - 4)
        L.caja(x0, y0 + 4, cz + 13, x1, y0 + 6, dz0, "diosOro", -1)
    return L


def hombrera_dios():
    """Hombrera del Dios: dos losas de mármol en escalón con canto de oro que caen sobre el brazo, zócalo de obsidiana arriba y, flotando encima, una mano
    de piedra chiquita con la palma al frente (−Z) y su sello celeste encendido; debajo de ella, un rombo de oro que la sostiene sin tocarla."""
    L = Lz(44, 42, 32, (-14, -10, -16), 152)
    cx, y0, cz = 14, 10, 16
    for k, (x0, x1, ya, yb, r, tono) in reversed(list(enumerate(((5, 15, 4, 13, 12, 0.8), (9, 18, -6, 6, 11, -0.4))))):
        C = L.caja(cx + x0, y0 + ya, cz - r, cx + x1, y0 + yb, cz + r, "diosMarmol", tono)
        for lado in ("der", "frente", "atras"):
            sillares_dios(C, lado, 4, 7)
            W, H = C.tam(lado)
            v, u = np.mgrid[0:H, 0:W]
            pinta(C, lado, v >= H - 2, "diosOro", 0.5)
            pinta(C, lado, (v == H - 1) & (u % 3 == 0), mas=-2.5)
        if k == 1:                                                                       # un cuadro de sol pintado en la losa de afuera
            W, H = C.tam("der")
            v, u = np.mgrid[0:H, 0:W]
            d = np.maximum(np.abs(u - W / 2 + 0.5), np.abs(v - 4.5))
            pinta(C, "der", (d < 4) & (d > 2.5), "diosOro", 1.5)
            pinta(C, "der", d < 1.5, "diosLuz")
    P = L.caja(cx - 9, y0 + 12, cz - 13, cx + 13, y0 + 15, cz + 13, "diosObs", 1)        # zócalo de obsidiana con canto de oro
    for lado in ("der", "frente", "atras", "izq"):
        W, H = P.tam(lado)
        v, u = np.mgrid[0:H, 0:W]
        pinta(P, lado, v == 0, "diosOro", 2)
        pinta(P, lado, (u % 4 == 1) & (v == 1), mas=2.5)
    W, H = P.tam("arriba")
    v, u = np.mgrid[0:H, 0:W]
    pinta(P, "arriba", (u < 2) | (u >= W - 2) | (v < 2) | (v >= H - 2), "diosOro", 1)
    pinta(P, "arriba", ((u + v) % 5 == 0) & (u >= 2) & (u < W - 2) & (v >= 2) & (v < H - 2), "diosGrieta", 0)
    L.caja(cx - 8, y0 - 10, cz - 8, cx + 9, y0 + 10, cz + 8, None)                     # el brazo
    # rombo de oro que flota sobre el zócalo
    for (a, ya, yb) in ((3, 16, 17), (2, 17, 18)):
        L.caja(cx + 2 - a, y0 + ya, cz - a, cx + 2 + a, y0 + yb, cz + a, "diosOro", 2)
    # la mano: muñeca, palma, cuatro dedos (el de en medio más alto) y pulgar hacia afuera
    L.caja(cx - 1, y0 + 19, cz - 2, cx + 5, y0 + 21, cz + 2, "diosMarmol", -1.5)         # muñeca
    PM = L.caja(cx - 3, y0 + 21, cz - 2, cx + 7, y0 + 27, cz + 2, "diosMarmol", 0.5)     # palma
    for k, (xa, alto, tono) in enumerate(((-3, 3, 0.0), (0, 5, 1.0), (3, 4, 0.5), (5, 2, -0.5))):
        L.caja(cx + xa, y0 + 27, cz - 2, cx + xa + 2, y0 + 27 + alto, cz + 2, "diosMarmol", tono + 1)
    L.caja(cx + 7, y0 + 22, cz - 3, cx + 10, y0 + 25, cz + 1, "diosMarmol", 1.5)        # pulgar
    L.caja(cx + 8, y0 + 25, cz - 3, cx + 10, y0 + 27, cz + 1, "diosMarmol", 2.0)
    for z in (cz - 2, cz + 1):                                                           # el sello celeste: cuadro con marco de oro, en la palma (y por el dorso)
        L.m[cx:cx + 4, y0 + 22:y0 + 26, z] = NUM["diosOro"]
        L.t[cx:cx + 4, y0 + 22:y0 + 26, z] = 1.5
        L.m[cx + 1:cx + 3, y0 + 23:y0 + 25, z] = NUM["diosCel"]
    return L


def capa_dios_dibujo():
    """El manto de noche, en una hoja de 44 × 82: material (0 = hueco), tono y relieve. Arriba la barra y el broche del sol (disco de oro con el centro de
    luz); obsidiana azul con grietas violetas que bajan como raíces (pintadas; sólo los nudos son luz), estrellitas de oro que se juntan hacia abajo,
    orilla de mármol en escalones y, en la punta, tres colgantes de oro."""
    W, H = 44, 82
    m = np.zeros((H, W), np.uint8)
    t = np.zeros((H, W), np.float32)
    alto = np.zeros((H, W), np.int8)
    v, u = np.mgrid[0:H, 0:W]
    x = u - 21.5
    ax = np.abs(x)
    # silueta: hombros, se ensancha en dos escalones y luego se cierra en escalones gordos hasta la punta
    medio = np.select([v < 10, v < 22, v < 52, v < 58, v < 64, v < 70], [16, 19, 21, 17, 13, 9], 5).astype(float)
    forma = (ax < medio) & (v < 74)
    colg = (v >= 74) & (v < 80) & ((ax < 1.5) | ((np.abs(ax - 4) < 1) & (v < 78)))            # tres colgantes
    m[forma] = NUM["diosObs"]
    g = np.random.RandomState(7)
    t[forma] = (1.2 - 2.6 * (v / 81.0) + np.where((u // 4 + v // 5) % 2 == 0, 0.5, -0.4))[forma]

    def pon(M, mat=None, tono=None, rel=None, mas=None, todo=False):
        M = M & ((m > 0) | todo)
        if mat is not None:
            m[M] = NUM[mat]
        if tono is not None:
            t[M] = tono
        if rel is not None:
            alto[M] = rel
        if mas is not None:
            t[M] += mas

    def corre(M, du, dv):
        P = np.zeros((H + 8, W + 8), bool)
        P[4:-4, 4:-4] = M
        return P[4 - dv:4 - dv + H, 4 - du:4 - du + W]
    # grietas como raíces: bajan del broche en zigzag de tramos rectos y se parten
    raices = np.zeros((H, W), bool)
    nudos = []
    def raiz(uu, vv, largo, lado, hondo=0):
        while largo > 0 and 0 <= vv < 72:
            paso = int(g.randint(3, 7))
            raices[vv:vv + paso, uu:uu + (2 if hondo == 0 else 1)] = True
            vv += paso
            largo -= paso
            if g.rand() < 0.75:
                d = int(g.randint(2, 5)) * lado * (1 if g.rand() < 0.75 else -1)
                a, b = sorted((uu, uu + d))
                raices[vv - 1:vv, max(a, 0):min(b + (2 if hondo == 0 else 1), W)] = True
                uu = int(np.clip(uu + d, 2, W - 4))
            if hondo < 1 and g.rand() < 0.35:
                nudos.append((uu, vv))
                raiz(uu, vv, largo * 0.45, -lado, hondo + 1)
    for uu, lado, largo in ((21, 1, 56), (12, -1, 40), (30, 1, 44)):
        raiz(uu, 11, largo, lado)
    pon(raices, "diosGrieta", 0.5)
    pon(corre(raices, 0, -1) & raices & (v % 3 == 0), mas=1.5)
    for (uu, vv) in nudos[:6]:
        pon((np.abs(u - uu - 0.5) < 1.5) & (np.abs(v - vv) < 1.5), "diosVio")
    # estrellitas de oro: ralas arriba, juntas abajo
    for _ in range(120):
        vv = int(12 + 60 * g.rand() ** 0.45)
        uu = int(g.randint(3, W - 4))
        if m[vv, uu] == NUM["diosObs"]:
            m[vv, uu], t[vv, uu] = NUM["diosOro"], 2.5
            if g.rand() < 0.35 and vv > 40 and m[vv, uu + 1] == NUM["diosObs"]:
                m[vv:vv + 2, uu:uu + 2], t[vv:vv + 2, uu:uu + 2] = NUM["diosOro"], 3.0
    # orilla de mármol en escalones, con junta y filete de oro por dentro
    dentro = corre(forma, 3, 0) & corre(forma, -3, 0) & corre(forma, 0, -3)
    borde = forma & ~dentro & (v >= 3)
    pon(borde, "diosMarmol", 0.8)
    pon(borde & (v % 5 == 0), mas=-2.4)
    pon(borde & (v % 5 == 1), mas=1.0)
    filete = forma & dentro & ~(corre(dentro, 1, 0) & corre(dentro, -1, 0) & corre(dentro, 0, -1))
    pon(filete, "diosOro", 0.5)
    pon(filete & ((u + v) % 4 == 0), mas=-2.5)
    # barra de los hombros y broche del sol
    pon(v < 3, "diosOro", 0, 1, todo=True)
    m[(v < 3) & (ax >= 16)] = 0
    alto[(v < 3) & (ax >= 16)] = 0
    pon((v == 1) & (u % 4 < 2) & (ax < 16), mas=-3)
    pon((v == 0) & (ax < 16), mas=1.5)
    dq = np.hypot(np.floor(x / 2) * 2 + 1, np.floor((v - 6) / 2) * 2 + 1)
    pon(dq < 7.5, "diosOro", 0.5, 2, todo=True)
    pon((dq < 7.5) & (dq > 5.2), mas=-2.2)
    for k in range(8):                                                                    # rayos cortos alrededor
        a = k * np.pi / 4
        uu, vv = int(round(21.5 + np.cos(a) * 9.5 - 0.5)), int(round(6 + np.sin(a) * 9.5))
        pon((np.abs(u - uu - 0.5) < 1.2) & (np.abs(v - vv) < 1.2) & (v >= 0), "diosOro", 2.0, 1, todo=True)
    pon(dq < 3.2, "diosLuz", 0, 2)
    # colgantes
    m[colg] = NUM["diosOro"]
    t[colg] = (1.0 + np.where(v % 2 == 0, 1.0, -1.0))[colg]
    pon((ax < 1.5) & (v >= 77) & (v < 79), "diosLuz")
    return m, t, alto


def capa_dios(i):
    """Tira i (1–6) del manto del Dios; mismas medidas y origen que `capa`."""
    m, t, alto = capa_dios_dibujo()
    cola = 8 if i == 6 else 0
    L = Lz(46, 14 + cola, 6, (-23, -13 - cola, -1.5), 153 + i)
    v0 = (i - 1) * 12
    for dv in range(-1, 13 + cola):
        v = v0 + dv
        if not 0 <= v < 82:
            continue
        y = 13 + cola - (dv + 1)
        for u in range(44):
            if not m[v, u]:
                continue
            x = 1 + u
            L.m[x, y, 0:3 + alto[v, u]] = m[v, u]
            L.t[x, y, 0:3 + alto[v, u]] = t[v, u]
            if MATERIALES[NOMBRES[m[v, u]]].luz:                              # la luz sólo en la cara del dibujo
                L.m[x, y, 0:2 + alto[v, u]] = NUM["diosObs"]
                L.t[x, y, 0:2 + alto[v, u]] = -2
    return L


EQUIPO = dict(CascoGuardian=(casco_guardian, 800), CascoFaraon=(casco_faraon, 800), CascoGuerra=(casco_guerra, 800), HombreraGuardian=(hombrera_guardian, 500), HombreraGuerra=(hombrera_guerra, 500),
              CollarFaraon=(collar_faraon, 700))
for _c in ("Guardian", "Faraon", "Guerra"):
    for _i in range(1, 7):
        EQUIPO[f"Capa{_c}{_i}"] = ((lambda c=_c, i=_i: capa(c, i)), 160)
EQUIPO.update(CascoAlba=(casco_alba, 800), HombreraAlba=(hombrera_alba, 500))
for _i in range(1, 7):
    EQUIPO[f"CapaAlba{_i}"] = ((lambda i=_i: capa_alba(i)), 160)
EQUIPO.update(CascoAutomata=(casco_automata, 800), HombreraAutomata=(hombrera_automata, 500))
for _i in range(1, 7):
    EQUIPO[f"CapaAutomata{_i}"] = ((lambda i=_i: capa_automata(i)), 160)
EQUIPO.update(CascoFenix=(casco_fenix, 800), HombreraFenix=(hombrera_fenix, 500))
for _i in range(1, 7):
    EQUIPO[f"CapaFenix{_i}"] = ((lambda i=_i: capa_fenix(i)), 160)
EQUIPO.update(CascoLeviatan=(casco_leviatan, 800), HombreraLeviatan=(hombrera_leviatan, 500))
for _i in range(1, 7):
    EQUIPO[f"CapaLeviatan{_i}"] = ((lambda i=_i: capa_leviatan(i)), 160)
EQUIPO.update(CascoDragon=(casco_dragon, 800), HombreraDragon=(hombrera_dragon, 500))
for _i in range(1, 7):
    EQUIPO[f"CapaDragon{_i}"] = ((lambda i=_i: capa_dragon(i)), 160)
EQUIPO.update(CascoDios=(casco_dios, 800), HombreraDios=(hombrera_dios, 500))
for _i in range(1, 7):
    EQUIPO[f"CapaDios{_i}"] = ((lambda i=_i: capa_dios(i)), 160)


def hacer_equipo(carpeta="sal", solo=None, nombre="Equipo"):
    M = Modelo(nombre)
    for n, (f, _) in EQUIPO.items():
        if solo and n not in solo:
            continue
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    f = luces(nombre, carpeta)
    resumen(f, lambda n: EQUIPO[n][1])
    return f


def tope_arma(n):
    return 450 if n.endswith("Despierta") else 350 if n.startswith("Gema") else 300 if n in OBJETOS else 900


def hacer_armas(carpeta="sal", solo=None, nombre="Armas"):
    M = Modelo(nombre)
    for n, (cuerpo, despierta) in ARMAS.items():
        if solo and n not in solo:
            continue
        M.pieza(n, "", (0, 0, 0), cuerpo())
        if despierta:
            M.pieza(n + "Despierta", "", (0, 0, 0), despierta())
    for n, f in {**GEMAS, **OBJETOS}.items():
        if solo and n not in solo:
            continue
        M.pieza(n, "", (0, 0, 0), f())
    M.exportar(carpeta)
    f = luces(nombre, carpeta)
    resumen(f, tope_arma)
    return f


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else "todo"
    carpeta = sys.argv[2] if len(sys.argv) > 2 else "sal"
    solo = sys.argv[3].split(",") if len(sys.argv) > 3 else None
    if que in ("armas", "todo"):
        hacer_armas(carpeta, solo, "Armas" if not solo else "Armas_prueba")
    if que in ("equipo", "todo"):
        hacer_equipo(carpeta, solo, "Equipo" if not solo else "Equipo_prueba")
