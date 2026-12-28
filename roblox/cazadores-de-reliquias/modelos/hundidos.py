"""¿Tu cuerpo se hunde en lo que se ve? ¿Chocas con nada? Camina por toda una sala y, pegado a cada cosa, compara lo que choca con la pieza
esculpida que se ve ahí.

    python hundidos.py                    # las nueve salas de los jefes
    python hundidos.py Campo Nido         # sólo ésas (también Pueblo, Ruinas y ZonaRoja, que tardan más)
    python hundidos.py salida.txt         # sin volver a armar el mundo: lo que ya sacó `simular.py … choca --vista --todo`

«TE HUNDES»: tu cuerpo entra más de 0.25 studs en lo que se ve. «CHOCAS CON NADA»: el bloque se topa contigo y no hay nada dibujado ahí (las
paredes de la cortina, que esconde el telón, salen siempre). «ESTÁS DENTRO»: se puede caminar metido en la pieza. Hasta medio stud no se nota.
"""
import collections
import json
import struct
import subprocess
import sys
from pathlib import Path

import bpy  # noqa: F401  (trae mathutils)
import numpy as np
from mathutils.bvhtree import BVHTree

AQUI = Path(__file__).resolve().parent
JUEGO, RAIZ = AQUI.parent, AQUI.parents[2]
MALLAS = RAIZ / ".herramientas" / "mallas"
SALAS = ["Templo", "Pedestal", "Tumba", "Fundicion", "Campo", "Nido", "Abismo", "Cima", "Atrio"]
LADO = next((float(a[5:]) for a in sys.argv if a.startswith("lado=")), 2.0)  # cada cuántos studs se para
_kits = {}


def kit(tipo):
    if tipo in _kits:
        return _kits[tipo]
    crudo = (MALLAS / f"{tipo}.glb").read_bytes()
    ficha = {p["nombre"]: p for p in json.loads((MALLAS / f"{tipo}.json").read_text())["piezas"]}
    largo = struct.unpack("<I", crudo[12:16])[0]
    g, datos = json.loads(crudo[20:20 + largo]), crudo[28 + largo:]

    def leer(i):
        a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]
        t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(datos, t, a["count"] * n, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, n)

    sale = {}
    for n in g["nodes"]:
        if "mesh" not in n:
            continue
        for p in g["meshes"][n["mesh"]]["primitives"]:
            puntos = leer(p["attributes"]["POSITION"]).astype(float) + np.array(n.get("translation", [0, 0, 0]))
            sale.setdefault(n["name"], []).append(puntos[leer(p["indices"]).reshape(-1, 3)])
    listo = {}
    for nombre, f in ficha.items():
        t = sale.get(nombre)
        if t is None:
            continue
        t = np.concatenate(t) * np.array([-1, 1, -1]) - np.array(f["centro"])
        listo[nombre] = (t, np.array(f["tam"], float))
    _kits[tipo] = listo
    return listo


CUBO = np.array([[-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1], [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]], float) / 2
CARAS = np.array([[0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], [3, 7, 6], [3, 6, 2], [0, 4, 7], [0, 7, 3], [1, 2, 6], [1, 6, 5]])


def forma(p):
    """Triángulos en el mundo."""
    f, tam = p["forma"], p["tam"]
    if f.startswith("malla:"):
        k, n = f[6:].split("/", 1)
        t, mide = kit(k)[n] if n in kit(k) else (CUBO[CARAS] * tam, tam)
        t = t * np.where(mide > 1e-6, tam / np.maximum(mide, 1e-6), 1)
    elif f == "Cylinder":
        a = np.linspace(0, 2 * np.pi, 21)
        q = np.stack([np.zeros(21), np.cos(a) / 2, np.sin(a) / 2], 1)
        tri = []
        for i in range(20):
            u, v = q[i], q[i + 1]
            x0, x1 = np.array([-.5, 0, 0]), np.array([.5, 0, 0])
            tri += [[u + x0, u + x1, v + x1], [u + x0, v + x1, v + x0], [x1, v + x1, u + x1], [x0, u + x0, v + x0]]
        t = np.array(tri)
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); m = t.mean(1)
        mal = (n * m).sum(1) < 0
        t[mal] = t[mal][:, [0, 2, 1]]
        t = t * tam
    elif f == "Ball":
        a, b = np.linspace(0, np.pi, 9), np.linspace(0, 2 * np.pi, 17)
        P = lambda i, j: np.array([np.sin(a[i]) * np.cos(b[j]), np.cos(a[i]), np.sin(a[i]) * np.sin(b[j])]) / 2
        tri = [[P(i, j), P(i + 1, j), P(i + 1, j + 1)] for i in range(8) for j in range(16)] + [[P(i, j), P(i + 1, j + 1), P(i, j + 1)] for i in range(8) for j in range(16)]
        t = np.array(tri); n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); mal = (n * t.mean(1)).sum(1) < 0
        t[mal] = t[mal][:, [0, 2, 1]]; t = t * tam
    elif f == "WedgePart":
        c = CUBO.copy(); sin = [c[0], c[1], c[4], c[5], c[6], c[7]]  # la rampa sube hacia +Z
        A, B, C, D, E, F = sin
        t = np.array([[A, B, D], [A, D, C], [C, D, E], [C, E, F], [A, F, E], [A, E, B], [A, C, F], [B, E, D]])
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); m = t.mean(1) - np.array([0, -.16, .16]); mal = (n * m).sum(1) < 0
        t[mal] = t[mal][:, [0, 2, 1]]; t = t * tam
    else:
        t = CUBO[CARAS] * tam
    return p["pos"] + t[..., :1] * p["ejes"][0] + t[..., 1:2] * p["ejes"][1] + t[..., 2:] * p["ejes"][2]


def leer(texto):
    zonas, z = {}, None
    for l in texto.splitlines():
        c = l.strip().split("\t")
        if c[0] == "ZONA":
            z = c[1]; zonas[z] = dict(caja=[float(x) for x in c[2:6]], cosas=[])
        elif c[0] == "P" and z:
            v = np.array([float(x) for x in c[6:21]])
            zonas[z]["cosas"].append(dict(n=c[1], choca=c[2] == "1", ve=c[3] == "1", forma=c[4], mat=c[5], pos=v[:3], ejes=v[3:12].reshape(3, 3), tam=v[12:15], traje=c[21] == "1"))
    return zonas


class Monton:
    """Un montón de triángulos en el que buscar con rayos (el árbol es el de Blender)."""

    def __init__(self, cosas):
        self.quien, lo, hi, tri, de = [], [], [], [], []
        for p in cosas:
            t = forma(p)
            q = t.reshape(-1, 3)
            t = t[(t[..., 1].min(1) < 16) & (t[..., 1].max(1) > -6)]
            de.append(np.full(len(t), len(self.quien))); tri.append(t)
            self.quien.append(p); lo.append(q.min(0)); hi.append(q.max(0))
        self.lo, self.hi, self.de = np.array(lo), np.array(hi), np.concatenate(de)
        t = np.concatenate(tri)
        self.t = self.quien
        self.arbol = BVHTree.FromPolygons(t.reshape(-1, 3).tolist(), np.arange(len(t) * 3).reshape(-1, 3).tolist(), all_triangles=True)

    def rayo(self, o, d, largo):
        """El primer triángulo de cada rayo: distancia, de quién y su normal·dirección (positiva: visto por detrás)."""
        n = len(o)
        mejor, de, cara = np.full(n, np.inf), np.full(n, -1), np.zeros(n)
        busca, dq = self.arbol.ray_cast, self.de
        for i, (a, b) in enumerate(zip(o.tolist(), d.tolist())):
            _, normal, k, lejos = busca(a, b, largo)
            if k is not None:
                mejor[i], de[i], cara[i] = lejos, dq[k], normal[0] * b[0] + normal[1] * b[1] + normal[2] * b[2]
        return mejor, de, cara


INVISIBLES = ("Limite", "Cerca", "Tope", "Cortina")


def revisar(z, d):
    x0, x1, z0, z1 = d["caja"]
    choca, ve = Monton([p for p in d["cosas"] if p["choca"]]), Monton([p for p in d["cosas"] if p["ve"]])
    nx, nz = int((x1 - x0) / LADO), int((z1 - z0) / LADO)
    X, Z = np.meshgrid(x0 + (np.arange(nx) + .5) * LADO, z0 + (np.arange(nz) + .5) * LADO, indexing="ij")
    o = np.stack([X.ravel(), np.full(X.size, 7.0), Z.ravel()], 1)
    abajo = np.tile([0.0, -1.0, 0.0], (len(o), 1))
    t, de, cara = choca.rayo(o, abajo, 16)
    piso = 7 - t
    ok = np.isfinite(t) & (cara < 0)
    # cabe: ocho rayos cortos a la altura del pecho y de la cabeza
    dirs = [np.array([np.cos(a), 0, np.sin(a)]) for a in np.arange(16) * np.pi / 8]
    cerca = {}
    for h in (2.6, 4.6):
        for k, v in enumerate(dirs):
            q = np.stack([o[:, 0], piso + h, o[:, 2]], 1); q[~ok] = [1e6, 1e6, 1e6]
            cerca[h, k] = choca.rayo(q, np.tile(v, (len(q), 1)), 3.2)
    for (h, k), (t, de, cara) in cerca.items():
        ok &= ~(t < 0.5) & ~(np.isfinite(t) & (cara > 0))
    # adónde se llega
    P, OK = piso.reshape(nx, nz), ok.reshape(nx, nz)
    paso = {}
    for k, (a, b) in {0: (1, 0), 4: (0, 1), 8: (-1, 0), 12: (0, -1)}.items():
        paso[a, b] = np.minimum(cerca[2.6, k][0], cerca[4.6, k][0]).reshape(nx, nz) > LADO + 0.4
    llega, visto = np.zeros((nx, nz), bool), np.zeros((nx, nz), bool)
    for c in np.argwhere(OK):  # de todos los pedazos de piso, el más grande
        c = tuple(c)
        if visto[c]:
            continue
        este = [c]; visto[c] = True; va = 0
        while va < len(este):
            i, j = este[va]; va += 1
            for (a, b), pasa in paso.items():
                u, v = i + a, j + b
                if 0 <= u < nx and 0 <= v < nz and not visto[u, v] and OK[u, v] and pasa[i, j] and abs(P[u, v] - P[i, j]) < 2.4:
                    visto[u, v] = True; este.append((u, v))
        if len(este) > llega.sum():
            llega[:] = False; llega[tuple(np.array(este).T)] = True
    aqui = np.where(llega.ravel())[0]
    print(f"== {z}: {len(aqui)} lugares; chocan {len(choca.t)}, se ven {len(ve.t)}")
    # 1) pegado a lo que choca: ¿lo que se ve sale más que el bloque?
    hunde, nada = collections.defaultdict(list), collections.defaultdict(list)
    base = np.stack([o[:, 0], piso, o[:, 2]], 1)
    for k, v in enumerate(dirs):
        t1, q1, c1 = cerca[2.6, k]; t2, q2, c2 = cerca[4.6, k]
        tc, qc, cc = np.where(t1 <= t2, t1, t2), np.where(t1 <= t2, q1, q2), np.where(t1 <= t2, c1, c2)
        s = aqui[np.isfinite(tc[aqui]) & (cc[aqui] < -0.92)]  # de frente: al sesgo, la esquina de un bloque parece chocar con nada
        if not len(s):
            continue
        D = np.tile(v, (len(s), 1))
        sale = {h: ve.rayo(base[s] + [0, h, 0], D, 6.0) for h in (1.0, 2.2, 3.4, 4.6)}
        for i, a in enumerate(s):
            tv = np.array([sale[h][0][i] for h in (1.0, 2.2, 3.4, 4.6)])
            hondo = tc[a] - 0.5 - tv  # lo que el centro de tu cuerpo queda más allá de lo que se ve
            quien = choca.quien[qc[a]]["n"]
            if np.sort(hondo)[1] > 0.25:  # tres de las cuatro alturas
                w = ve.quien[int(sale[3.4][1][i])]["n"] if sale[3.4][1][i] >= 0 else "?"
                hunde[w, quien].append((np.sort(hondo)[1], *base[a], k))
            elif not quien.startswith(INVISIBLES) and np.min(tv) - tc[a] > 1.6:
                lado = np.array([-v[2], 0, v[0]])  # tu cuerpo es ancho: que tampoco haya nada a los lados
                w = min(ve.rayo(np.array([base[a] + lado * x + [0, h, 0]]), v[None], 6.0)[0][0] for x in (-1.0, -.5, .5, 1.0) for h in (0.6, 1.8, 3.0, 4.2))
                if w - tc[a] > 1.6:
                    nada[quien].append((min(w - tc[a], 6), *base[a], k))
    for titulo, que in (("TE HUNDES EN", hunde), ("CHOCAS CON NADA (bloque)", nada)):
        for n, l in sorted(que.items(), key=lambda x: -len(x[1]))[:14]:
            l.sort(reverse=True); m = np.array([q[0] for q in l])
            if len(l) >= 3:
                print(f"  {titulo} {n if isinstance(n, str) else ' / bloque '.join(n):42} {len(l):4} veces, medio {np.median(m):.1f}, peor {m[0]:.1f} studs en ({l[0][1]:.0f},{l[0][3]:.0f}) k={l[0][4]}")
    # 2) parado adentro de algo que se ve
    dentro = collections.defaultdict(list)
    cuenta = {}
    for h in (1.6, 3.2, 4.6):
        q = base[aqui] + [0, h, 0]
        metido = ((q[:, None] >= ve.lo[None]) & (q[:, None] <= ve.hi[None])).any(1)
        s = np.where(metido)[0]
        votos, de = np.zeros(len(aqui)), np.full((len(aqui), 8), -1)
        for k in range(0, 16, 2):
            t, w, cara = ve.rayo(q[s], np.tile(dirs[k], (len(s), 1)), 30)
            votos[s] += cara > 0; de[s, k // 2] = np.where(cara > 0, w, -1)
        cuenta[h] = (votos >= 5, de)
    m = sum(cuenta[h][0].astype(int) for h in cuenta) >= 2
    for i in np.where(m)[0]:
        w = [x for h in cuenta for x in cuenta[h][1][i] if x >= 0]
        dentro[ve.quien[collections.Counter(w).most_common(1)[0][0]]["n"]].append(base[aqui[i]])
    for n, l in sorted(dentro.items(), key=lambda x: -len(x[1]))[:16]:
        if len(l) >= 2:
            print(f"  ESTÁS DENTRO DE {n:26} {len(l):4} lugares, p. ej. ({l[len(l) // 2][0]:.0f},{l[len(l) // 2][2]:.0f})")


def main():
    quiere = [a for a in sys.argv[1:] if "=" not in a]
    if quiere and Path(quiere[0]).is_file():
        texto, quiere = Path(quiere[0]).read_text(encoding="utf8"), quiere[1:]
    else:
        orden = [sys.executable, str(RAIZ / "herramientas/simulador/simular.py"), str(JUEGO), "choca", "--vista", "--todo", "--dato", "zona=" + "+".join(quiere or SALAS)]
        texto = subprocess.run(orden, cwd=RAIZ, capture_output=True, text=True).stdout
    zonas = leer(texto)
    if not zonas:
        sys.exit(texto[-2000:] or "La vista no sacó nada")
    for z, d in zonas.items():
        if not quiere or z in quiere:
            revisar(z, d)


if __name__ == "__main__":
    main()
