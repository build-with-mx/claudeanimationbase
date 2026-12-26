"""VECINOS: lo común de los siete vecinos del refugio (personas de pixel art con el esqueleto de chico.py).
Ayudas para esculpir en medidas del modelo, pieles, la cara simpática (ojos grandes con brillo, cejas, sonrisa, chapas) y las fotos.
8 cubitos = 1 stud, frente −Z, +X es SU derecha, pie en y = 0."""
import os
import sys
from chico import *

AQUI = os.path.dirname(os.path.abspath(__file__))

# pieles (de oscuro a claro; sombras hacia el vino, luces hacia el durazno)
_P = dict(base=4, ruido=.22, filo=.55)
material("pielClara", Material(["#6E3F38", "#8C5546", "#AB7058", "#C88C6E", "#E0A888", "#EFC0A2", "#F8D6BC", "#FFE9D6"], **_P))
material("pielTrigo", Material(["#55301F", "#72442B", "#8F5A39", "#AC734A", "#C58D60", "#D9A77A", "#E8C096", "#F4D8B4"], **_P))
material("pielMorena", Material(["#40211A", "#592F22", "#74402C", "#905438", "#AA6B48", "#C0835C", "#D39C74", "#E3B690"], **_P))
material("pielOscura", Material(["#24120F", "#351B15", "#49271D", "#5F3526", "#774632", "#8E5940", "#A56E50", "#BC8664"], **_P))
material("ojoN", Material(["#120C18", "#1D1424", "#2B1F33"], base=0, ruido=0, filo=0))
material("ojoBlanco", Material(["#C9D2DE", "#F4F7FA", "#FFFFFF"], base=2, ruido=0, filo=0))
material("chapa", Material(["#B8504A", "#D9685C", "#EE8672"], base=1, ruido=0, filo=0))
material("bocaV", Material(["#3A0F14", "#5A161C", "#7E2228"], base=1, ruido=0, filo=0))
material("turq", Material(luz="#2BF0E0", derrame=1, fuerza=.3))
material("oscuro", Material(["#0B0810", "#120D18", "#1A1422", "#241C2E"], base=1, ruido=.2, filo=.2))


def _i(L, a):
    o = L.origen
    return [int(round(v - o[k % 3])) for k, v in enumerate(a)]


def caja(L, x0, y0, z0, x1, y1, z1, mat, tono=0):
    """Caja en medidas del modelo (no de la rejilla). mat=None quita."""
    return L.caja(*_i(L, (x0, y0, z0, x1, y1, z1)), mat, tono)


def par(L, x0, y0, z0, x1, y1, z1, mat, tono=0):
    """La misma caja a los dos lados (x0 < x1 positivos → también en −x1 … −x0)."""
    return caja(L, x0, y0, z0, x1, y1, z1, mat, tono), caja(L, -x1, y0, z0, -x0, y1, z1, mat, tono)


def tono(L, x0, y0, z0, x1, y1, z1, d):
    a = _i(L, (x0, y0, z0, x1, y1, z1))
    L.t[a[0]:a[3], a[1]:a[4], a[2]:a[5]] += d


def pinta(L, x0, y0, z0, x1, y1, z1, mat, d=0):
    """Cambia el material sólo donde ya hay algo (pintar sin esculpir)."""
    a = _i(L, (x0, y0, z0, x1, y1, z1))
    z = np.s_[a[0]:a[3], a[1]:a[4], a[2]:a[5]]
    si = L.m[z] != AIRE
    L.m[z][si] = NUM[mat]
    L.t[z][si] = d


def dibujo(L, texto, x0, y1, z, mats, eje="z", fondo=1):
    """Dibujo de texto sobre una cara que mira a −Z (eje "z") o a ±X ("x"): cada letra un material (mats = {letra: (material, tono)}); '.' no pinta.
    (x0, y1) = esquina de arriba a SU derecha vista de frente… es decir: la columna 0 queda en x0 y avanza hacia −X (como se ve en la foto de frente)."""
    for v, fila in enumerate(texto.strip("\n").split("\n")):
        for u, ch in enumerate(fila):
            if ch in mats:
                m, d = mats[ch]
                if eje == "z":
                    caja(L, x0 - u - 1, y1 - v - 1, z, x0 - u, y1 - v, z + fondo, m, d)
                else:
                    caja(L, z, y1 - v - 1, x0 + u, z + fondo, y1 - v, x0 + u + 1, m, d)


def cara(L, zf, piel, y, sep=2, ojo=(2, 3), iris=None, ceja="oscuro", ceja_dy=1, ceja_tilt=0, boca="sonrisa", boca_y=None, chapas=True, nariz=True, pecas=False, ancho_boca=3,
         blanco=True, pestana=True, cerrados=False):
    """La cara simpática, pintada sobre el frente de la cabeza (z = zf). y = renglón de abajo de los ojos; sep = del centro al borde interior del ojo.
    ojo = (ancho, alto) de la pupila; con `blanco` lleva un cuadrito blanco a cada lado. ceja_tilt: +1 alegres (suben por fuera), −1 serias (bajan hacia la nariz).
    boca: "sonrisa", "grande" (abierta con dientes), "linea", "o". cerrados: ojos sonrientes cerrados (arco)."""
    w, h = ojo
    W = w + (2 if blanco else 0)
    for s in (1, -1):
        def cj(a0, y0, a1, y1, m, d=0):
            x0, x1 = sorted((s * a0, s * a1))
            caja(L, x0, y0, zf, x1, y1, zf + 1, m, d)
        if cerrados:
            cj(sep, y + h - 1, sep + W, y + h, "ojoN")
            cj(sep, y + h - 2, sep + 1, y + h - 1, "ojoN"), cj(sep + W - 1, y + h - 2, sep + W, y + h - 1, "ojoN")
        else:
            if blanco:
                cj(sep, y, sep + W, y + h, "ojoBlanco", -1)
            p0 = sep + (1 if blanco else 0)
            cj(p0, y, p0 + w, y + h, "ojoN")
            if iris:
                cj(p0, y, p0 + w, y + 1, iris, 1)
            x = p0 + w - 1 if s > 0 else p0            # brillo: del mismo lado en los dos ojos (la luz viene de su derecha)
            cj(x, y + h - 1, x + 1, y + h, "ojoBlanco")
            if pestana:
                cj(sep, y + h, sep + W, y + h + 1, "ojoN", 1)
        if ceja:
            cy = y + h + (1 if pestana and not cerrados else 0) + ceja_dy
            cj(sep - 1, cy, sep + W + 1, cy + 1, ceja)
            if ceja_tilt > 0:
                cj(sep + W, cy, sep + W + 1, cy + 1, piel), cj(sep + W - 1, cy + 1, sep + W + 1, cy + 2, ceja)
            if ceja_tilt < 0:
                cj(sep - 1, cy, sep, cy + 1, piel), cj(sep - 1, cy - 1, sep + 1, cy, ceja)
        if chapas:
            cj(sep + W - 1, y - 2, sep + W + 1, y - 1, "chapa")
        if pecas:
            for dx, dy in ((0, -1), (2, -1), (1, -2), (3, -2)):
                cj(sep + dx, y + dy, sep + dx + 1, y + dy + 1, piel, -2)
    if nariz:
        caja(L, -1, y - 2, zf - 1, 1, y, zf, piel, 1)
        tono(L, -1, y - 2, zf - 1, 1, y - 1, zf, -1)
    by = (y - 5) if boca_y is None else boca_y
    a = ancho_boca
    if boca == "sonrisa":
        caja(L, -a + 1, by, zf, a - 1, by + 1, zf + 1, "bocaV", -1)
        caja(L, -a, by + 1, zf, -a + 1, by + 2, zf + 1, "bocaV", -1), caja(L, a - 1, by + 1, zf, a, by + 2, zf + 1, "bocaV", -1)
    elif boca == "grande":
        caja(L, -a, by, zf, a, by + 2, zf + 1, "bocaV")
        caja(L, -a + 1, by + 1, zf, a - 1, by + 2, zf + 1, "ojoBlanco")
        caja(L, -a - 1, by + 2, zf, -a, by + 3, zf + 1, "bocaV", -1), caja(L, a, by + 2, zf, a + 1, by + 3, zf + 1, "bocaV", -1)
    elif boca == "linea":
        caja(L, -a + 1, by, zf, a - 1, by + 1, zf + 1, "bocaV", -1)
        caja(L, a - 1, by + 1, zf, a, by + 2, zf + 1, "bocaV", -1)
    elif boca == "o":
        caja(L, -1, by, zf, 1, by + 2, zf + 1, "bocaV")


def mano(L, piel, x0, x1, y0, y1, z0=-5, z1=5, pulgar=True, d=0):
    """Mano gorda (derecha): bloque con pulgar hacia el frente y dos surcos de dedos."""
    n = caja(L, x0, y0, z0, x1, y1, z1, piel, d)
    L.bisel(n.c, 1)
    if pulgar:
        caja(L, x0 + 2, y0 + 3, z0 - 2, x1 - 3, y1 - 3, z0, piel, d + 1)
    for z in (z0 + 3, z0 + 6):
        caja(L, x1 - 3, y0, z, x1, y0 + 5, z + 1, None)
        caja(L, x0, y0, z, x1, y0 + 1, z + 1, None)
    return n


# ───────────── fotos (una cosa a la vez: el visor con un solo proceso) ─────────────
def _fotos():
    import fotos as FO
    if not getattr(FO, "_uno", False):
        t = FO.tomar
        FO.tomar = lambda fs, n="plan", partes=4: t(fs, n, 1)
        FO._uno = True
    return FO


def vistas(nombre, pose=None, sufijo="_vistas", **k):
    FO = _fotos()
    FO.vistas(nombre, pose, nombre=nombre + sufijo, **k)


def retrato(nombre, pose=None, camara=(-5.5, 4.6, -12.5), mira=(0, 3.3, 0), n=None, tam=1000, fov=30, extra=(), cosas=()):
    FO = _fotos()
    FO.tomar([FO.retrato(nombre, n or nombre + "_frente", camara, mira, pose=pose, fov=fov, ancho=tam, alto=tam, extra=list(extra), cosas=list(cosas),
                         fondo="#2A3350", luz=dict(desde=[-12, 22, -20], radio=9))], nombre + "_r")
    p = os.path.join(AQUI, "sal", nombre + "_r.json")
    if os.path.exists(p):
        os.remove(p)


def mueve(nombre, alto, como="Saqueador"):
    """Hoja con las animaciones de verdad del juego (las del Saqueador, que es el más parecido a una persona)."""
    import mueve as MV
    MV.CHICOS[nombre] = alto
    MV.COMO[nombre] = como
    return MV.uno(nombre)


def brazos(pose, hombro=(0, 0, 0), codo=(0, 0, 0), lado="Right", mano=(0, 0, 0)):
    pose[lado + "UpperArm"] = dict(rot=list(hombro))
    pose[lado + "LowerArm"] = dict(rot=list(codo))
    pose[lado + "Hand"] = dict(rot=list(mano))
    return pose


SENTADO = {"RightUpperLeg": dict(rot=[90, 0, 0]), "LeftUpperLeg": dict(rot=[90, 0, 0]), "RightLowerLeg": dict(rot=[-90, 0, 0]), "LeftLowerLeg": dict(rot=[-90, 0, 0])}


# ───────────── el cuerpo en blanco: cada vecino lo viste encima ─────────────
def puntos(cadera=16, cuello=31, hombro=(10, 28), brazo=(6.5, 6), rodilla=9, pierna=5, codo_x=3.5):
    """Los nueve puntos del esqueleto a partir de pocas medidas (cubitos). brazo = (largo de arriba, largo de abajo)."""
    hx, hy = hombro
    return dict(raiz=(0, cadera, 0), cintura=(0, cadera + 3, 0), cuello=(0, cuello, 0), hombro=(hx, hy, 0), codo=(hx + codo_x, hy - brazo[0], 0),
                muneca=(hx + codo_x, hy - brazo[0] - brazo[1], 0), cadera=(pierna, cadera, 0), rodilla=(pierna, rodilla, 0), tobillo=(pierna, 3, 0))


def cabeza(C, piel, hw=9, hd=8, alto=17, sem=1, margen=(10, 16, 12)):
    """Cuello + cabeza cabezona con orejas. Regresa (lienzo, y de la barbilla, y de la coronilla). El frente de la cara queda en z = −hd."""
    y0 = int(C.puntos["cuello"][1]) - 1
    mx, my, mz = margen
    H = Lienzo(2 * (hw + mx), alto + 5 + my, 2 * (hd + mz), (-(hw + mx), y0 - 4, -(hd + mz)), semilla=sem)
    H.dentro = NUM[piel]
    caja(H, -3, y0 - 2, -3, 3, y0 + 2, 3, piel, -2)
    hdc = caja(H, -hw, y0, -hd, hw, y0 + alto, hd, piel)
    H.bisel(hdc.c, 1)
    H.bisel(hdc.c, 2, "y")
    par(H, hw, y0 + 5, -2, hw + 1, y0 + 9, 1, piel, -1)
    return H, y0, y0 + alto


def tronco(C, mat, piel, tw=8, td=5, hombros=10, sem=2, margen=(12, 8, 14), cuello_piel=True):
    """Pecho (cintura−2 … cuello+1) y cadera (cadera−4 … cintura+2), cada uno en su lienzo."""
    cy, ky, ry = int(C.puntos["cintura"][1]), int(C.puntos["cuello"][1]), int(C.puntos["raiz"][1])
    mx, my, mz = margen
    T = Lienzo(2 * (hombros + mx), ky - cy + 4 + 2 * my, 2 * (td + mz), (-(hombros + mx), cy - 2 - my, -(td + mz)), semilla=sem)
    pe = caja(T, -tw, cy - 2, -td, tw, ky, td, mat)
    T.bisel(pe.c, 1, "y")
    ho = caja(T, -hombros - 1, ky - 5, -td + 1, hombros + 1, ky + 1, td - 1, mat)
    T.bisel(ho.c, 1)
    if cuello_piel:
        caja(T, -4, ky, -4, 4, ky + 2, 4, piel, -1)
    B = Lienzo(2 * (tw + mx), 9 + 2 * my, 2 * (td + mz), (-(tw + mx), ry - 4 - my, -(td + mz)), semilla=sem + 1)
    caja(B, -tw, ry - 4, -td, tw, cy + 2, td, mat)
    return T, B


def brazo(C, mat_arriba, mat_abajo, piel, g=3, gm=4, sem=4, mano_mat=None, margen=6):
    """Brazo derecho en tres lienzos: de arriba (hombro+2 … codo−2), de abajo (codo+2 … muñeca−1) y mano gorda (muñeca+1 … −7)."""
    hx, hy = C.puntos["hombro"][:2]
    cx, cy = C.puntos["codo"][:2]
    mx, my = C.puntos["muneca"][:2]
    x = int(round(cx))
    hy, cy, my = int(round(hy)), int(round(cy)), int(round(my))
    A = Lienzo(2 * (g + margen) + 2, hy - cy + 5 + 2 * margen, 2 * (g + margen), (x - g - margen - 1, cy - 2 - margen, -(g + margen)), semilla=sem)
    A.dentro = NUM[mat_arriba]
    a = caja(A, x - g, cy - 2, -g, x + g, hy + 2, g, mat_arriba)
    A.bisel(a.c, 1)
    caja(A, x - g - 1, hy - 2, -g, x - g, hy + 2, g, mat_arriba)          # el hombro se mete al pecho
    G = Lienzo(2 * (g + margen), cy - my + 4 + 2 * margen, 2 * (g + margen), (x - g - margen, my - 1 - margen, -(g + margen)), semilla=sem + 1)
    G.dentro = NUM[mat_abajo]
    gg = caja(G, x - g, my - 1, -g, x + g, cy + 2, g, mat_abajo)
    G.bisel(gg.c, 1, "y")
    N = Lienzo(2 * (gm + margen), 9 + 2 * margen, 2 * (gm + margen), (x - gm - margen, my - 7 - margen, -(gm + margen)), semilla=sem + 2)
    N.dentro = NUM[mano_mat or piel]
    mano(N, mano_mat or piel, x - gm + (1 if gm > 3 else 0), x + gm, my - 7, my + 1, z0=-gm, z1=gm)
    return A, G, N


def pierna(C, mat_arriba, mat_abajo, mat_pie, g=4, gz=4, largo_pie=9, sem=7, margen=5, suela="oscuro", hueco=1):
    """Pierna derecha en tres lienzos: muslo (rodilla−2 … cadera+2), espinilla (2 … rodilla+2) y pie (0 … 5, hacia el frente)."""
    px, hy = C.puntos["cadera"][:2]
    ry = int(round(C.puntos["rodilla"][1]))
    x, hy = int(round(px)), int(round(hy))
    P = Lienzo(2 * (g + margen), hy - ry + 4 + 2 * margen, 2 * (gz + margen), (x - g - margen, ry - 2 - margen, -(gz + margen)), semilla=sem)
    P.dentro = NUM[mat_arriba]
    p = caja(P, x - g + hueco, ry - 2, -gz, x + g, hy + 2, gz, mat_arriba)
    P.bisel(p.c, 1, "y")
    Q = Lienzo(2 * (g + margen), ry + 2 + 2 * margen, 2 * (gz + margen), (x - g - margen, 2 - margen, -(gz + margen)), semilla=sem + 1)
    Q.dentro = NUM[mat_abajo]
    q = caja(Q, x - g + hueco, 2, -gz, x + g, ry + 2, gz, mat_abajo)
    Q.bisel(q.c, 1, "y")
    F = Lienzo(2 * (g + margen), 5 + 2 * margen, gz + largo_pie + 2 * margen, (x - g - margen, 0, -(largo_pie + margen)), semilla=sem + 2)
    F.dentro = NUM[mat_pie]
    f = caja(F, x - g + hueco, 0, -largo_pie + 2, x + g + 1, 5, gz + 1, mat_pie)
    pu = caja(F, x - g + hueco, 0, -largo_pie, x + g + 1, 4, -largo_pie + 3, mat_pie, 1)
    F.bisel(pu.c, 1, "x")
    caja(F, x - g + hueco, 0, -largo_pie, x + g + 1, 1, gz + 1, suela, -1)
    return P, Q, F


def tira(origen, x0, x1, y0, y1, z, mat, sem, g=2, picos=(), rayas=(), mat_raya=None):
    """Tira que cuelga (bufanda, trenza, cinta): caja delgada con picos comidos abajo y rayas."""
    L = Lienzo(x1 - x0 + 6, y1 - y0 + 6, g + 6, origen, sem)
    L.dentro = NUM[mat]
    caja(L, x0, y0, z, x1, y1, z + g, mat)
    for y in rayas:
        caja(L, x0, y, z, x1, y + 1, z + g, mat_raya or mat, 0 if mat_raya else -2)
    for x, h in picos:
        caja(L, x, y0, z, x + 1, y0 + h, z + g, None)
    return L


def final(C, nombre, pose=None, camara=(-5.5, 4.6, -12.5), mira=(0, 3.2, 0)):
    """Lo de siempre al correr el archivo: exportar; con `vistas`, la hoja de cuatro lados; con `fotos`, además el retrato."""
    C.exportar("sal")
    if "vistas" in sys.argv or "fotos" in sys.argv:
        vistas(nombre)
    if "fotos" in sys.argv:
        retrato(nombre, pose, camara, mira)


VECINOS = ("Herrera", "Mercader", "Guardiana", "Maestra", "Cartografo", "Hortelana", "Abuelo")


def hoja_vecinos(n="Vecinos_hoja", paso=7.5, giro_jugador=0):
    """Los siete en fila, de frente, con el Jugador a la derecha para medir."""
    FO = _fotos()
    cosas = [dict(modelo=v, en=[-i * paso, 0, 0], pose={}) for i, v in enumerate(VECINOS)]
    cosas.append(dict(modelo="Jugador", en=[-len(VECINOS) * paso, 0, 0], giro=giro_jugador))
    cx = -len(VECINOS) * paso / 2
    FO.tomar([dict(n=n, ancho=3000, alto=640, fov=10, camara=[cx - 4, 11, -85], mira=[cx, 3.2, 0], cosas=cosas, extra=[dict(g="caja", t=[90, .4, 14], en=[cx, -.2, 0], c="#3A4258")],
                   fondo="#2A3350", luz=dict(desde=[-12, 22, -20], radio=9), brillo=.3, brilloU=.88)], "Vecinos_r")
    p = os.path.join(AQUI, "sal", "Vecinos_r.json")
    if os.path.exists(p):
        os.remove(p)


if __name__ == "__main__":
    hoja_vecinos()
