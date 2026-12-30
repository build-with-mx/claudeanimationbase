"""Adelgaza la textura de los modelos ya esculpidos, sin tocar sus figuras ni un solo punto de sus colores.

    python adelgaza.py <carpeta con los .glb y .json> <carpeta de salida> [Tipo …]

Por qué: Roblox guarda completa y sin comprimir cualquier textura en modo pixel art (`ResampleMode = Pixelated`), se vea de cerca o de lejos, y cada
modelo lleva dos: la de color y la de brillo. Una hoja de 1024×1024 ocupa unos 11 MB; entre el refugio, la selva y la zona roja hay una docena, y un
celular de 2 a 4 GB se queda sin memoria. Aquí:

  1. los recortes de color se acomodan otra vez, bien juntos, y la hoja se queda del tamaño justo (en ese modo Roblox respeta cualquier medida);
  2. las caras iguales se guardan una sola vez, también si una es la otra en espejo o acostada;
  3. en los escenarios la hoja de brillo se vuelve de 4×4: piedra, oro y jade brillan parejo. De cerca casi no se nota, y los techos ya no se queman en
     blanco con el sol. Jefes, armas, equipo y cofres conservan su brillo punto por punto;
  4. lo que se ve desde el mapa de seis lugares apartados (`PUERTAS`: la entrada de cada jefe) se va a un modelo aparte. Sin eso, quien anda en la
     selva cargaba con la sala completa del Autómata, del Fénix, del Leviatán, del Dragón y del Dios, y con el valle nevado, por una pieza de cada uno.

Comprueba cara por cara que el color haya quedado igual. `todo.py` lo corre solo: los modelos enteros quedan en `.herramientas/mallas/enteras`, y los
que se suben, en `.herramientas/mallas`.
"""
import io
import json
import shutil
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ESCENARIOS = {"Aldea", "Riscos", "Plantas", "Selva", "Ruinas", "Campamento", "Hitos", "Roja", "Gigantes", "Suelos", "Templo", "Tumba", "Fortaleza",
              "Alborada", "Fundicion", "Nido", "Abismo", "Cima", "Atrio", "Glaciar", "Nieve", "Puertas"}  # brillan parejo
BRILLA = 0.12  # los demás guardan su brillo punto por punto si de su superficie brilla más que esto
PUERTAS = {
    "Atrio": ["PuertaSellos", "DiscoSellos", "EscalonSellos", "EmblemaPiedra", "EmblemaAlba", "EmblemaFaraon", "EmblemaAutomata", "EmblemaGuerra", "EmblemaFenix", "EmblemaLeviatan", "EmblemaDragon"],
    "Fundicion": ["Elevador", "JaulaF", "BrazoCaido"],
    "Nido": ["PlumaEterna"],
    "Abismo": ["BarcoEncallado"],
    "Cima": ["Campana", "Campanario"],
    "Glaciar": ["GrietaHelada"],
}
DOBLE = {"Glaciar": 2}  # los que el juego agranda al ponerlos (JUEGOS en server/Plantillas): lo suyo que va a Puertas, que no se agranda, sale ya de su tamaño
MULTIPLO, LADO = 16, 1024  # con lados múltiplos de 16, las primeras reducciones de la hoja quedan exactas


# ───────────── leer ─────────────
class Glb:
    def __init__(self, archivo: Path):
        b = archivo.read_bytes()
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20 : 20 + n])
        self.b, self.base = b, 28 + n
        self.ficha = json.loads(archivo.with_suffix(".json").read_text("utf-8"))
        self.nombre = archivo.stem
        self.color, self.brillo = (self.imagen(i) for i in range(2))

    def imagen(self, i):
        v = self.j["bufferViews"][self.j["images"][i]["bufferView"]]
        o = self.base + v.get("byteOffset", 0)
        return np.asarray(Image.open(io.BytesIO(self.b[o : o + v["byteLength"]])).convert("RGB"))

    def datos(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        o = self.base + v.get("byteOffset", 0) + a.get("byteOffset", 0)
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(self.b, {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]], a["count"] * k, o).reshape(-1, k).copy()

    def piezas(self):
        """Cada malla con lo suyo: puntos, caras y de dónde sale el color de cada cara."""
        H, W = self.color.shape[:2]
        B = self.brillo if self.brillo.shape == self.color.shape else np.broadcast_to(self.brillo[0, 0], self.color.shape)
        T = np.concatenate([self.color, B[..., 1:]], 2)  # rojo, verde, azul, rugoso, metal
        sale = []
        for nodo, f in zip(self.j["nodes"], self.ficha["piezas"], strict=True):
            assert nodo["name"] == f["nombre"], (self.nombre, nodo["name"], f["nombre"])
            (z,) = self.j["meshes"][nodo["mesh"]]["primitives"]
            a = z["attributes"]
            p = dict(nombre=nodo["name"], en=nodo["translation"], ficha=dict(f), V=self.datos(a["POSITION"]), N=self.datos(a["NORMAL"]), I=self.datos(z["indices"]),
                     material=self.j["materials"][z["material"]], caras=None)
            if "TEXCOORD_0" in a:
                uv = self.datos(a["TEXCOORD_0"]).astype(float) * [W, H]
                q = np.round(uv).astype(int)
                assert np.abs(uv - q).max() < 0.01 and len(q) % 4 == 0, f"{self.nombre}.{p['nombre']}: sus colores no van por cuadritos enteros"
                q = q.reshape(-1, 4, 2)
                lo, hi = q.min(1), q.max(1)
                esquina = q == hi[:, None]  # de cada punto: ¿a la derecha?, ¿abajo?
                assert (esquina | (q == lo[:, None])).all()
                p["caras"] = [(T[y:y1, x:x1], e) for (x, y), (x1, y1), e in zip(lo, hi, esquina)]
            sale.append(p)
        return sale


# ───────────── acomodar ─────────────
def formas(c):
    """Las ocho maneras de poner un recorte: (recorte, acostado, de cabeza, en espejo)."""
    for t in (False, True):
        a = c.transpose(1, 0, 2) if t else c
        for v in (False, True):
            b = a[::-1] if v else a
            for h in (False, True):
                yield (b[:, ::-1] if h else b), t, v, h


def girar(e, t, v, h):
    """Las esquinas de una cara, después de poner su recorte de esa manera."""
    x, y = (e[:, 1], e[:, 0]) if t else (e[:, 0], e[:, 1])
    return np.stack([x ^ h, y ^ v], 1)


def llenar(lista, W):
    """Los acomoda de alto a bajo, cada uno donde quede más abajo; devuelve el alto que ocupan."""
    cielo = np.zeros(W, int)
    for r in lista:
        w, h = r["w"] + 2, r["h"] + 2
        v = np.lib.stride_tricks.sliding_window_view(cielo, w)
        tope = v.max(1)
        x = int(np.lexsort((np.arange(len(tope)), tope * w - v.sum(1), tope))[0])
        r["x"], r["y"] = x + 1, int(tope[x]) + 1
        cielo[x : x + w] = tope[x] + h
    return int(cielo.max())


def sube(n):
    return -(-int(n) // MULTIPLO) * MULTIPLO


def parecido(c):
    """Un número que queda cerca para colores parecidos: de lejos Roblox reduce la hoja y cada cara se mezcla un poco con sus vecinas."""
    q = (c[..., :3].reshape(-1, 3).mean(0) / 16).astype(int)
    return sum(((int(q[k]) >> b) & 1) << (3 * b + k) for b in range(4) for k in range(3))


def acomodar(piezas, parejo):
    vistos = {}
    for p in piezas:
        p["donde"] = []
        for c, e in p["caras"] or []:
            c = c[..., :3] if parejo else c
            mejor = max(((f.shape[0], f.shape[1], f.tobytes()), i) for i, (f, *_) in enumerate(formas(c)))  # parado: así se amontonan mejor
            clave, i = mejor
            f, t, v, h = list(formas(c))[i]
            if clave not in vistos:
                vistos[clave] = dict(h=f.shape[0], w=f.shape[1], c=f.copy())
            p["donde"].append((vistos[clave], girar(e, t, v, h)))
    lista = sorted(vistos.values(), key=lambda r: (-r["h"], -r["w"], parecido(r["c"])))
    area = sum((r["h"] + 2) * (r["w"] + 2) for r in lista)
    ancho = max(r["w"] + 2 for r in lista)
    alto = max(r["h"] + 2 for r in lista)
    pruebas = []
    centro = max(np.sqrt(area / 0.96), ancho)
    for W in sorted({min(LADO, max(sube(ancho), sube(centro * k))) for k in (1, 1.04, 1.1, 1.2, 1.35, 1.5)}):
        if area / W > LADO * 1.0 or alto > LADO:
            continue
        H = sube(llenar(lista, W))
        if H <= LADO:
            pruebas.append((W * H, abs(W - H), W, H))
    assert pruebas, f"no cabe en {LADO}×{LADO}"
    _, _, W, H = min(pruebas)
    llenar(lista, W)
    n = 3 if parejo else 5
    T = np.zeros((H, W, n), np.uint8)
    T[...] = lista[0]["c"].reshape(-1, n).mean(0)
    for r in lista:
        x, y, h, w = r["x"], r["y"], r["h"], r["w"]
        T[y - 1 : y + h + 1, x - 1 : x + w + 1] = np.pad(r["c"], ((1, 1), (1, 1), (0, 0)), "edge")
    return T, W, H, len(lista), area


# ───────────── escribir ─────────────
def escribir(nombre, piezas, meta, salida, parejo):
    T, W, H, cuantos, area = acomodar(piezas, parejo)
    # ¿quedó igual? cada cara, vista con sus esquinas nuevas, contra su recorte de antes
    for p in piezas:
        for (c, e), (r, n) in zip(p["caras"] or [], p["donde"]):
            z = T[r["y"] : r["y"] + r["h"], r["x"] : r["x"] + r["w"]]
            bien = False
            for f, t, v, h in formas(c[..., :z.shape[2]]):
                if f.shape == z.shape and (girar(e, t, v, h) == n).all() and (f == z).all():
                    bien = True
                    break
            assert bien, f"{nombre}.{p['nombre']}: una cara cambió de color"
    datos, vistas, accesos, mallas, nodos, materiales = bytearray(), [], [], [], [], []

    def guarda(b, destino=None):
        while len(datos) % 4:
            datos.append(0)
        vistas.append(dict(buffer=0, byteOffset=len(datos), byteLength=len(b), **({"target": destino} if destino else {})))
        datos.extend(b)
        return len(vistas) - 1

    def acceso(a, tipo, comp, destino):
        d = dict(bufferView=guarda(a.tobytes(), destino), componentType=comp, count=len(a), type=tipo)
        if tipo == "VEC3":
            d["min"], d["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
        accesos.append(d)
        return len(accesos) - 1

    def png(a):
        b = io.BytesIO()
        Image.fromarray(a).save(b, "PNG", optimize=True)
        return b.getvalue()

    A = T[..., :3]
    if parejo:  # el brillo que más se repite, para todo
        lisos = np.concatenate([c[..., 3:].reshape(-1, 2) for p in piezas for c, _ in p["caras"] or []])
        valores, veces = np.unique(lisos, axis=0, return_counts=True)
        B = np.zeros((4, 4, 3), np.uint8)
        B[..., 1:] = valores[veces.argmax()]
    else:
        B = np.zeros((H, W, 3), np.uint8)
        B[..., 1:] = T[..., 3:]
    imagenes = [dict(bufferView=guarda(png(x)), mimeType="image/png") for x in (A, B)]
    materiales.append(dict(name="pixel", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicRoughnessTexture=dict(index=1), metallicFactor=1, roughnessFactor=1)))
    luces, fichas = {}, []
    for p in piezas:
        if p["caras"] is None:
            clave = json.dumps(p["material"], sort_keys=True)
            if clave not in luces:
                materiales.append(p["material"])
                luces[clave] = len(materiales) - 1
            cual = luces[clave]
        else:
            cual = 0
        prim = dict(attributes=dict(POSITION=acceso(p["V"], "VEC3", 5126, 34962), NORMAL=acceso(p["N"], "VEC3", 5126, 34962)),
                    indices=acceso(p["I"], "SCALAR", {"u4": 5125, "u2": 5123}[p["I"].dtype.str[1:]], 34963), material=cual)
        if p["caras"] is not None:
            u = np.concatenate([(n * [r["w"], r["h"]] + [r["x"], r["y"]]) for r, n in p["donde"]]) / [W, H]
            prim["attributes"]["TEXCOORD_0"] = acceso(u.astype(np.float32), "VEC2", 5126, 34962)
        mallas.append(dict(name=p["nombre"], primitives=[prim]))
        nodos.append(dict(name=p["nombre"], mesh=len(mallas) - 1, translation=p["en"]))
        fichas.append({**p["ficha"], "atlas": W})
    g = dict(asset=dict(version="2.0", generator="taller"), scene=0, scenes=[dict(nodes=list(range(len(nodos))))], nodes=nodos, meshes=mallas, materials=materiales,
             textures=[dict(sampler=0, source=0), dict(sampler=0, source=1)], images=imagenes, samplers=[dict(magFilter=9728, minFilter=9728, wrapS=33071, wrapT=33071)],
             accessors=accesos, bufferViews=vistas, buffers=[dict(byteLength=len(datos))])
    while len(datos) % 4:
        datos.append(0)
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    (salida / f"{nombre}.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(datos)) + struct.pack("<II", len(j), 0x4E4F534A) + j
                                           + struct.pack("<II", len(datos), 0x004E4942) + bytes(datos))
    (salida / f"{nombre}.json").write_text(json.dumps({**meta, "piezas": fichas, "triangulos": sum(f["triangulos"] for f in fichas)}, ensure_ascii=False, indent=1), "utf-8")
    Image.fromarray(A).save(salida / f"{nombre}_color.png")
    return W, H, cuantos, area / (W * H)


def brilla(piezas):
    """Cuánto de su superficie no es mate como piedra."""
    todo = suyo = 0
    for p in piezas:
        for c, _ in p["caras"] or []:
            todo += c.shape[0] * c.shape[1]
            suyo += int(((c[..., 3] < 215) | (c[..., 4] > 12)).sum())
    return suyo / max(1, todo)


def pesa(W, H, brillo):
    """Lo que ocupa: cuatro bytes por punto, más sus reducciones; el doble si lleva su hoja de brillo."""
    return W * H * 4 * 4 / 3 * (2 if brillo else 1) / 2**20


def adelgazar(de: Path, a: Path, tipos=()):
    """Pasa los modelos de una carpeta a otra. `Puertas` sólo se rehace si están los seis de donde sale."""
    a.mkdir(parents=True, exist_ok=True)
    antes = ahora = 0.0
    puertas, meta = [], {}
    pide = set(tipos or [f.stem for f in de.glob("*.glb")] + ["Puertas"])
    if faltan := [t for t in PUERTAS if not (de / f"{t}.glb").exists()]:
        pide.discard("Puertas")
        print(f"  Puertas: se queda como estaba (falta {', '.join(faltan)})")

    def anota(tipo, viejo, W, H, n, lleno, parejo):
        nonlocal antes, ahora
        x = pesa(viejo.color.shape[1], viejo.color.shape[0], viejo.brillo.shape == viejo.color.shape) if viejo else 0.0
        y = pesa(W, H, not parejo)
        antes, ahora = antes + x, ahora + y
        era = f"{viejo.color.shape[1]:4d}×{viejo.color.shape[0]:<4d}" if viejo else "  nueva  "
        print(f"  {tipo:14s} {era} → {W:4d}×{H:<4d} ({lleno:.0%} llena, {n} recortes, brillo {'parejo' if parejo else 'suyo'}): {x:5.1f} → {y:4.1f} MB", flush=True)

    for f in sorted(de.glob("*.glb")):
        if f.stem not in pide and not ("Puertas" in pide and f.stem in PUERTAS):
            continue
        g = Glb(f)
        try:
            piezas = g.piezas()
        except AssertionError as e:
            print(f"  {f.stem}: se queda como está ({e})")
            for x in (f, f.with_suffix(".json")):
                shutil.copy(x, a)
            continue
        meta = {k: v for k, v in g.ficha.items() if k not in ("piezas", "triangulos")}
        if f.stem in PUERTAS:
            lleva = set(PUERTAS[f.stem])
            va = [p for p in piezas if (p["nombre"] if p["ficha"]["junta"] else p["ficha"]["padre"]) in lleva]
            assert {p["nombre"] for p in va if p["ficha"]["junta"]} == lleva, f"{f.stem}: le falta alguna de {sorted(lleva)}"
            for p in va:
                k = DOBLE.get(f.stem, 1)
                p["V"], p["en"] = p["V"] * np.float32(k), [x * k for x in p["en"]]
                p["ficha"].update({c: [round(x * k, 4) for x in p["ficha"][c]] for c in ("articulacion", "centro", "tam")})
            puertas += va
            piezas = [p for p in piezas if all(p is not q for q in va)]
        if f.stem in pide:
            parejo = f.stem in ESCENARIOS or brilla(piezas) < BRILLA
            anota(f.stem, g, *escribir(f.stem, piezas, meta, a, parejo), parejo)
    if "Puertas" in pide:
        assert len({p["nombre"] for p in puertas}) == len(puertas), "dos puertas se llaman igual"
        anota("Puertas", None, *escribir("Puertas", puertas, dict(ejes=meta["ejes"], escala=meta["escala"]), a, True), True)
    print(f"  en la memoria de un celular: {antes:.0f} → {ahora:.0f} MB")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    adelgazar(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3:])
