"""Los cuatro cofres del tesoro en pixel art 3D, de la misma familia que los jefes.
    CofreComun     madera vieja, herrajes de bronce, musgo y raíces; luz dorada (#FFD34A)
    CofreRaro      madera azul noche, plata y cristales celestes que le brotan (#60C4FF)
    CofreInfernal  hierro negro y hueso: cuernos, ojos y dientes que muerden; grietas de lava (#FF581E)
    CofreElegido   templo de mármol y oro con alas de bloque y un sol (#FFE282)
Piezas de cada uno: Caja (con su base de ruina), Tapa (bisagra atrás), Tesoro (monedas, gemas y reliquia) y un adorno que flota.
Medidas en cubitos (8 = 1 stud): caja de 48 × 32, frente a −Z, apoyada en y = 0.
    python cofres.py          → sal/Cofre*.glb/.json/_color.png
    python cofres.py fotos    → además sal/cofres.png (cerrados arriba, abiertos abajo)
"""
import sys
import numpy as np
from taller import *

BX, BZ, Y0, Y1 = 24, 16, 3, 23          # media caja en X y en Z; de dónde a dónde sube la caja (la tapa empieza en Y1)
BISAGRA = (0, Y1, BZ)
ABRE = 105                              # grados que gira la tapa hacia atrás (en el juego: −105 con sus ejes)

# ───────────── materiales ─────────────
material("madera", Material(["#1C1009", "#2C190D", "#402512", "#573319", "#6E4322", "#86552D", "#9D693B", "#B57F4C", "#CC975F"], 4, 0.0, 0.9, 0.7, 1.0))
material("bronce", Material(["#1E180E", "#382B15", "#553F1E", "#755628", "#957033", "#B38C44", "#CFAA5B", "#E7C87A", "#F8E4A2"], 4, 0.25, 0.5, 0.6, 1.1))
material("patina", Material(["#0E2A24", "#16443A", "#216052", "#307E6C", "#479B86", "#69B9A1", "#93D4BD"], 3, 0.05, 0.8, 0.7, 0.8))
material("raiz", Material(["#150E08", "#231810", "#33241A", "#463224", "#5A4230", "#70543E", "#87684E"], 3, 0.0, 0.95, 0.6, 1.1))
material("forroRojo", Material(["#22040C", "#3A0814", "#560D1D", "#741427", "#931D33", "#B02C42", "#C94A5B"], 3, 0.0, 0.95, 0.5, 0.7))
material("maderaAzul", Material(["#060818", "#0A0F2A", "#10173E", "#172154", "#1F2D6C", "#293B86", "#374EA2", "#4D67BE", "#6E88D6"], 3, 0.0, 0.85, 0.6, 1.0))
material("plata", Material(["#1E222E", "#343A4A", "#4E5668", "#6A7386", "#8892A6", "#A7B1C3", "#C6CEDC", "#E2E8F1", "#F8FAFD"], 3, 0.25, 0.5, 0.5, 1.0))
material("cristal", Material(["#0A2A56", "#104580", "#1766AE", "#2388D4", "#3CA6EE", "#60C4FF", "#96DBFF", "#D0F0FF"], 2, 0.05, 0.45, 0.3, 1.1))
material("forroAzul", Material(["#0A0620", "#150B38", "#221252", "#321B6E", "#44278A", "#5A38A6", "#7550C0"], 3, 0.0, 0.95, 0.5, 0.7))
material("pizarra", Material(["#0C0E18", "#151927", "#202638", "#2C344A", "#3A445D", "#4B5671", "#5F6B87", "#77849F"], 4, 0.0, 0.92, 0.9, 1.0))
material("hierro", Material(["#060608", "#0D0D11", "#16161C", "#212129", "#2E2E39", "#3E3E4B", "#525262", "#6B6B7E", "#8A8A9E"], 3, 0.2, 0.5, 0.7, 1.3))
material("hueso", Material(["#32291E", "#54483A", "#786A54", "#9A8B6E", "#B8AA8A", "#D2C6A6", "#E6DDC2", "#F5F0DC"], 3, 0.0, 0.9, 0.5, 0.9))
material("carne", Material(["#1A0306", "#2E060A", "#460A0E", "#621012", "#801A16", "#9E2A1C", "#BA4126"], 3, 0.0, 0.8, 0.6, 0.8))
material("oroViejo", Material(["#2E1803", "#4F2C06", "#73440A", "#96600F", "#B67C17", "#D09824", "#E4B43C", "#F2CE62"], 4, 0.25, 0.5, 0.6, 1.1))
material("marmol", Material(["#4E4A62", "#6C6882", "#8C889E", "#A9A6B8", "#C3C1CE", "#D8D7E0", "#E9E8EE", "#F6F6F9"], 4, 0.0, 0.75, 0.45, 0.8))
material("forroOro", Material(["#5A3206", "#84500A", "#AE7010", "#D09018", "#E8AC26", "#F7C640", "#FFE070"], 3, 0.2, 0.5, 0.5, 0.8))
material("monedas", Material(["#3A1C04", "#643608", "#8E540C", "#B47412", "#D4921A", "#EAAE28", "#F8C844", "#FFE27A"], 3, 0.2, 0.55, 0.5, 0.8))
material("rubi", Material(["#3A0410", "#64081A", "#920E24", "#C01830", "#E33248", "#F5667A", "#FFA6B4"], 3, 0.1, 0.3, 0.3, 1.3))
material("esmeralda", Material(["#04301A", "#084A26", "#0E6A36", "#188C48", "#2AAE5E", "#52CE82", "#90EAAE"], 3, 0.1, 0.3, 0.3, 1.3))
material("zafiro", Material(["#060B2C", "#0A1548", "#0F2268", "#153188", "#2853BE", "#3F6FD8", "#6C97EC", "#A6C4F8"], 4, 0.1, 0.3, 0.3, 1.3))
material("amatista", Material(["#22093A", "#3A1060", "#541A88", "#7028AE", "#8E40CE", "#AE64E6", "#CE94F6"], 3, 0.1, 0.3, 0.3, 1.3))
material("perla", Material(["#8A8490", "#B0AAB6", "#D0CCD6", "#E8E6EC", "#F8F7FA", "#FFFFFF"], 3, 0.1, 0.3, 0.2, 1.2))
material("dorada", Material(luz="#FFD34A", derrame=2, fuerza=0.4))
material("celeste", Material(luz="#60C4FF", derrame=3, fuerza=0.42))
material("lava", Material(luz="#FF581E", derrame=3, fuerza=0.5))
material("sol", Material(luz="#FFE282", derrame=3, fuerza=0.4))


# ───────────── ayudas: todo en coordenadas del modelo ─────────────
def lienzo(x0, y0, z0, x1, y1, z1, semilla, dentro):
    L = Lienzo(int(x1 - x0), int(y1 - y0), int(z1 - z0), (x0, y0, z0), semilla)
    L.xyz = np.ogrid[x0:x1, y0:y1, z0:z1]
    L.dentro = NUM[dentro]
    L.hueco = np.zeros(L.m.shape, bool)
    return L


def Z(L, x0, y0, z0, x1, y1, z1):
    x, y, z = L.xyz
    return (x >= x0) & (x < x1) & (y >= y0) & (y < y1) & (z >= z0) & (z < z1)


def ZZ(L, x0, y0, z0, x1, y1, z1):
    return Z(L, x0, y0, z0, x1, y1, z1) | Z(L, -x1, y0, z0, -x0, y1, z1)


def todo(L, si):
    return np.broadcast_to(si, L.m.shape)


def pon(L, si, mat, t=0):
    si = todo(L, si)
    L.m[si] = NUM[mat] if mat else AIRE
    L.t[si] = t


def es(L, *mats):
    return np.isin(L.m, [NUM[m] for m in mats])


def pinta(L, si, mat, t=0, solo=None):
    si = todo(L, si) & (L.m > 0)
    if solo:
        si = si & es(L, *([solo] if isinstance(solo, str) else solo))
    L.m[si], L.t[si] = NUM[mat], t


def tono(L, si, d, solo=None):
    si = todo(L, si)
    if solo:
        si = si & es(L, *([solo] if isinstance(solo, str) else solo))
    L.t[si] = np.clip(L.t[si] + d, -9, 9)


def vecinos(s):
    v = np.zeros_like(s)
    for eje in range(3):
        v |= correr(s, eje, 1) | correr(s, eje, -1)
    return v


def forrar(L, zona, mat, t=0):
    """Una capa de `mat` por fuera de lo sólido, dentro de `zona` (herrajes, placas, costras)."""
    si = vecinos(L.m > 0) & (L.m == 0) & todo(L, zona) & ~L.hueco
    pon(L, si, mat, t)
    return si


def caras(L, x0, y0, z0, x1, y1, z1):
    o = L.origen.astype(int)
    return Caras(L, (x0 - o[0], y0 - o[1], z0 - o[2], x1 - o[0], y1 - o[1], z1 - o[2]))


def dib(texto):
    """Dibujo de texto → {letra: máscara [v][u]}."""
    f = [r for r in texto.strip("\n").splitlines()]
    w = max(len(r) for r in f)
    a = np.array([list(r.ljust(w)) for r in f])
    return {c: a == c for c in set(a.ravel()) if c not in " ."}


def estampa(L, x0, y1, z, texto, mats, fuera=0):
    """Pega un dibujo en el frente: su esquina de arriba a la izquierda (de quien mira) va en x0 (+X del cofre), y1; z = capa. mats = {letra: (material, tono)}."""
    for c, M in dib(texto).items():
        v, u = np.nonzero(M)
        for a, b in zip(v, u):
            if c in mats:
                m, t = mats[c]
                for k in range(fuera + 1):
                    pon(L, Z(L, x0 - b - 1, y1 - a - 1, z - k, x0 - b, y1 - a, z - k + 1), m, t)


def base(L, mat, semilla, hx=29, hz=21, mordidas=10, grada=True):
    """Losa de ruina rota bajo el cofre (hasta 60 × 44)."""
    r = np.random.default_rng(semilla)
    x, y, z = L.xyz
    pon(L, Z(L, -hx, 0, -hz, hx, 2, hz), mat)
    if grada:
        pon(L, Z(L, -hx + 3, 2, -hz + 3, hx - 3, 3, hz - 3), mat, 1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            n = int(r.integers(2, 6))
            for k in range(n):
                q = (x * sx + (sx < 0) * -1 >= hx - (n - k)) & (z * sz + (sz < 0) * -1 >= hz - 1 - k)
                pon(L, q & (y < 3), None)
    for k in range(mordidas):
        a, d = int(r.integers(2, 5)), int(r.integers(1, 3))
        if r.random() < .6:
            p, s = int(r.integers(-hx + 4, hx - 6)), int(r.choice([-1, 1]))
            pon(L, Z(L, p, 0, hz - d if s > 0 else -hz, p + a, 3, hz if s > 0 else -hz + d), None)
        else:
            p, s = int(r.integers(-hz + 4, hz - 6)), int(r.choice([-1, 1]))
            pon(L, Z(L, hx - d if s > 0 else -hx, 0, p, hx if s > 0 else -hx + d, 3, p + a), None)
    losa = (L.m == NUM[mat])
    tono(L, losa & ((x % 13 == 6) | (z % 11 == 5)), -2.2)
    tono(L, losa & (((x + 1) % 13 == 6) | ((z + 1) % 11 == 5)), 0.8)


def caja(L, mat, forro):
    """La caja hueca: 2 cubitos de pared + 1 de forro."""
    pon(L, Z(L, -BX, Y0, -BZ, BX, Y1, BZ), mat)
    pon(L, Z(L, -BX + 2, Y0 + 2, -BZ + 2, BX - 2, Y1, BZ - 2), forro)
    L.hueco = todo(L, Z(L, -BX + 3, Y0 + 3, -BZ + 3, BX - 3, 99, BZ - 3)).copy()
    pon(L, L.hueco, None)


def rendija(L, luz):
    """Por la unión de la tapa se escapa la luz del tesoro: la última hilera se mete un cubito y brilla."""
    fila = Z(L, -BX, Y1 - 1, -BZ, BX, Y1, BZ)
    dentro = Z(L, -BX + 1, Y1 - 1, -BZ + 1, BX - 1, Y1, BZ - 1)
    pon(L, fila & ~dentro, None)
    pon(L, dentro & ~Z(L, -BX + 2, Y1 - 1, -BZ + 2, BX - 2, Y1, BZ - 2), luz)


def tapa(L, mat, forro, perfil, eje="z"):
    """Tapa de bóveda por gradas: perfil = [(medio ancho, alto)…] de fuera hacia dentro. eje = hacia dónde se curva."""
    hueco = np.zeros(L.m.shape, bool)
    for w, h in perfil:
        pon(L, Z(L, -BX, Y1, -w, BX, h, w) if eje == "z" else Z(L, -w, Y1, -BZ, w, h, BZ), mat)
    for w, h in perfil:
        if w > 3 and h - 3 > Y1:
            hueco |= todo(L, Z(L, -BX + 3, Y1, -w + 3, BX - 3, h - 3, w - 3) if eje == "z" else Z(L, -w + 3, Y1, -BZ + 3, w - 3, h - 3, BZ - 3))
    pon(L, hueco, None)
    L.hueco = hueco
    pinta(L, vecinos(hueco), forro)
    x, y, z = L.xyz
    pinta(L, (y == Y1) & ~vecinos(hueco) & (L.m == NUM[forro]), mat)


def tablas(L, zona, eje, paso, semilla, mat, fase=0):
    """Tablones: cada uno con su tono, juntas oscuras y un corte a media tabla."""
    r = np.random.default_rng(semilla)
    q = L.xyz[eje] - fase
    n = np.floor(q / paso).astype(int)
    lo = int(n.min())
    t = r.uniform(-.9, .9, int(n.max()) - lo + 1)
    zona = todo(L, zona) & (L.m == NUM[mat])
    L.t[zona] += np.broadcast_to(t[n - lo], L.m.shape)[zona]
    tono(L, zona & (q % paso == 0), -2.6)
    tono(L, zona & (q % paso == 1), 0.7)
    otro = 0 if eje != 0 else 2
    corte = r.integers(int(L.xyz[otro].min()) + 6, int(L.xyz[otro].max()) - 6, len(t))
    tono(L, zona & (L.xyz[otro] == np.broadcast_to(corte[n - lo], np.broadcast_shapes(n.shape, L.xyz[otro].shape))), -2)


def cintas(L, mat, bandas=((13, 17),), y0=Y0, y1=Y1 - 1, remache=4):
    """Flejes de metal que abrazan la pieza, con remaches."""
    x, y, z = L.xyz
    for a, b in bandas:
        si = forrar(L, ((np.abs(x + .5) > a) & (np.abs(x + .5) < b)) & (y >= y0) & (y < y1), mat)
        m = (a + b) / 2
        tono(L, si & (np.abs(np.abs(x + .5) - m) < 1) & (((y + z) % remache) == 0), 2.5)


def esquineros(L, mat, n=5, y0=Y0, y1=Y1 - 1):
    x, y, z = L.xyz
    ax, az = np.abs(x + .5), np.abs(z + .5)
    si = forrar(L, (ax > BX - n) & (az > BZ - n) & (((y >= y0) & (y < y0 + n) & ((ax > BX - 2) | (az > BZ - 2) | (y < y0 + 2))) | ((y >= y1 - n) & (y < y1) & ((ax > BX - 2) | (az > BZ - 2) | (y >= y1 - 2)))), mat)
    tono(L, si & ((x + y + z) % 3 == 0), 1.5)
    return si


def raiz(L, puntos, g=2, mat="raiz"):
    """Raíz o liana: una línea gruesa de punto a punto que sólo ocupa aire."""
    for (a, b) in zip(puntos, puntos[1:]):
        n = int(max(abs(b[i] - a[i]) for i in range(3))) + 1
        for k in range(n + 1):
            p = [round(a[i] + (b[i] - a[i]) * k / n) for i in range(3)]
            si = todo(L, Z(L, p[0], p[1], p[2], p[0] + g, p[1] + g, p[2] + g)) & (L.m == 0)
            pon(L, si, mat, (k % 3 == 0) * 1.0)


def monton(S, mat, semilla, alto=9, orilla=17, gemas=(), ngemas=7, monedas=12, chispa=None):
    """Montón de monedas dentro de la caja, con gemas medio enterradas, monedas sueltas y destellos."""
    r = np.random.default_rng(semilla)
    x, y, z = S.xyz
    nx, _, nz = S.m.shape
    ix, iz = np.floor(x / 3).astype(int), np.floor((z + 1) / 3).astype(int)
    hx, hz = ix * 3 + 1.5, iz * 3 + .5
    ru = r.random((int(ix.max() - ix.min()) + 1, int(iz.max() - iz.min()) + 1))[(ix - ix.min())[:, 0, 0]][:, (iz - iz.min())[0, 0, :]][:, None, :]
    h = np.floor(orilla + alto * (1 - (hx / 23) ** 2 - (hz / 15) ** 2) + (ru - .5) * 2.6)
    dentro = (np.abs(x + .5) < BX - 3) & (np.abs(z + .5) < BZ - 3)
    pon(S, dentro & (y >= orilla - 4) & (y < h), mat)
    cima = todo(S, dentro & (y == h - 1))
    S.t[cima] += (np.broadcast_to(ru, S.m.shape)[cima] > .72) * 1.5 - (np.broadcast_to(ru, S.m.shape)[cima] < .25) * 1.5
    fino = r.random(S.m.shape)
    S.t[cima & (fino > .88)] += 2
    S.t[cima & (fino < .12)] -= 2
    H = np.broadcast_to(h, (nx, 1, nz))[:, 0, :]
    ox, oy, oz = (int(v) for v in S.origen)

    def alto_en(px, pz):
        return int(H[px - ox, pz - oz])
    for k in range(monedas):                                   # monedas sueltas: discos acostados y de canto
        px, pz = int(r.integers(-BX + 6, BX - 8)), int(r.integers(-BZ + 5, BZ - 7))
        hy = max(alto_en(px, pz), alto_en(px + 2, pz + 2))
        if k % 3:
            pon(S, Z(S, px, hy, pz, px + 3, hy + 1, pz + 3), mat, 1.5)
            pon(S, Z(S, px + 1, hy, pz + 1, px + 2, hy + 1, pz + 2), mat, -1.5)
        else:
            pon(S, Z(S, px, hy - 1, pz, px + 1, hy + 2, pz + 3), mat, 1.5)
    for k in range(ngemas):
        px, pz = int(r.integers(-BX + 5, BX - 7)), int(r.integers(-BZ + 5, BZ - 7))
        hy = alto_en(px, pz) - 1
        g = gemas[k % len(gemas)]
        pon(S, Z(S, px, hy, pz, px + 2, hy + 2, pz + 2), g, 0)
        pon(S, Z(S, px, hy + 1, pz, px + 1, hy + 2, pz + 1), g, 3)
    if chispa:
        for k in range(4):
            px, pz = int(r.integers(-BX + 6, BX - 7)), int(r.integers(-BZ + 5, BZ - 6))
            hy = alto_en(px, pz)
            if S.m[px - ox, hy - oy, pz - oz] == 0:
                pon(S, Z(S, px, hy, pz, px + 1, hy + 1, pz + 1), chispa)
    return alto_en


def flota(M, nombre, padre, punto, L, gira=.6, sube=1.5, fase=0, eje=(0, 1, 0)):
    M.pieza(nombre, padre, punto, L, flota=dict(eje=list(eje), gira=gira, sube=round(sube / M.escala, 4), fase=fase))


# ════════════════════════ COFRE COMÚN ════════════════════════
def comun():
    M = Modelo("CofreComun")
    C = lienzo(-32, 0, -24, 32, 30, 24, 101, "madera")
    x, y, z = C.xyz
    base(C, "piedra", 3)
    B = caras(C, -32, 0, -24, 32, 3, 24)
    B.tapete("arriba", 2, 2, 22, 14, .7, 1, grueso=1)          # musgo en las losas
    B.tapete("arriba", 40, 30, 62, 46, .75, 2, grueso=1)
    caja(C, "madera", "forroRojo")
    tablas(C, Z(C, -BX, Y0, -BZ, BX, Y1, BZ), 1, 5, 7, "madera", Y0)
    rendija(C, "dorada")
    cintas(C, "bronce", ((12, 16),))
    e = esquineros(C, "bronce")
    pinta(C, e & (x > 0) & (z < 0) & (y < 6) & ((x + y) % 2 == 0), "patina")
    # cerradura: placa de bronce con el ojo de la llave encendido
    pon(C, Z(C, -5, 11, -18, 5, 22, -16), "bronce")
    pon(C, Z(C, -4, 10, -18, 4, 11, -16), "bronce", -1)
    pon(C, Z(C, -3, 9, -18, 3, 10, -16), "bronce", -1)
    pon(C, Z(C, -6, 19, -18, 6, 21, -16), "bronce", 1)
    pon(C, Z(C, -1, 12, -18, 1, 15, -17), None)
    pon(C, Z(C, -2, 15, -18, 2, 18, -17), None)
    pon(C, Z(C, -1, 12, -17, 1, 15, -16), "dorada")
    pon(C, Z(C, -2, 15, -17, 2, 18, -16), "dorada")
    for xx, yy in ((-4, 12), (3, 12), (-4, 19), (3, 19)):
        tono(C, Z(C, xx, yy, -18, xx + 1, yy + 1, -17), 3)
    pinta(C, Z(C, 3, 14, -18, 5, 17, -16), "patina")
    # fondo vacío: forro rojo con rombos, dos monedas olvidadas y una telaraña
    piso = Z(C, -21, Y0 + 2, -13, 21, Y0 + 3, 13)
    tono(C, piso & ((np.abs(x) + np.abs(z)) % 6 == 0), 2)
    pon(C, Z(C, -14, 6, 4, -11, 7, 7), "oro", 1)
    pon(C, Z(C, 8, 6, -6, 11, 7, -3), "oro", 1)
    pon(C, Z(C, 12, 6, 2, 14, 8, 4), "rubi", 1)
    for k in range(5):
        pon(C, Z(C, 20 - k, 6 + k, 12, 21 - k, 7 + k, 13), "perla")
        pon(C, Z(C, 20, 6 + k, 12 - k, 21, 7 + k, 13 - k), "perla")
    # raíces que lo abrazan desde la losa y musgo que escurre
    raiz(C, [(27, 1, -20), (25, 3, -18), (24, 8, -18), (21, 14, -18), (19, 19, -18), (19, 21, -18)])
    raiz(C, [(24, 8, -18), (25, 12, -17), (25, 17, -14), (25, 21, -10)], 1)
    raiz(C, [(-29, 1, 12), (-26, 3, 8), (-26, 9, 5), (-26, 15, 6), (-26, 21, 9)])
    raiz(C, [(-26, 9, 5), (-26, 12, -2), (-26, 16, -8)], 1)
    raiz(C, [(-22, 2, -19), (-12, 2, -20), (-6, 2, -22)], 2)
    F = caras(C, -BX, Y0, -BZ - 1, BX, Y1, BZ + 1)
    F.musgo("frente", 27, 43, 1, 9, .7, 4, grueso=1)
    F.musgo("izq", 2, 18, 1, 8, .7, 5, grueso=1)
    M.pieza("Caja", "", (0, 0, 0), C)

    T = lienzo(-28, 20, -20, 28, 46, 20, 102, "madera")
    x, y, z = T.xyz
    tapa(T, "madera", "forroRojo", [(16, 27), (15, 30), (13, 33), (10, 35), (6, 37)])
    tablas(T, T.m == NUM["madera"], 2, 4, 9, "madera")
    cintas(T, "bronce", ((12, 16),), Y1, 99)
    pon(T, T.m == NUM["bronce"], "bronce")
    quita = Z(T, 12, 33, -8, 17, 40, 4) & (T.m == NUM["bronce"])   # un fleje se rompió
    pon(T, quita, None)
    forrar(T, (np.abs(np.abs(x + .5) - BX) < 2) & ((np.abs(z + .5) > 13) | (y < Y1 + 3)), "bronce")   # cantoneras
    pon(T, Z(T, -3, Y1, -18, 3, 28, -16), "bronce", 1)        # aldaba
    pon(T, Z(T, -2, 28, -17, 2, 30, -16), "bronce", 1)
    tono(T, Z(T, -1, 25, -18, 1, 27, -17), 3)
    A = caras(T, -BX, Y1, -BZ, BX, 37, BZ)
    A.tapete("arriba", 4, 6, 24, 26, .8, 11)
    A.musgo("frente", 2, 14, 9, 7, .7, 13, grueso=1)
    raiz(T, [(-19, 24, 16), (-17, 30, 14), (-14, 34, 11), (-10, 36, 8), (-6, 37, 5), (-3, 37, 1)], 2)
    raiz(T, [(-14, 34, 11), (-20, 34, 8), (-25, 30, 6), (-25, 25, 5)], 1)
    M.pieza("Tapa", "Caja", BISAGRA, T)

    S = lienzo(-22, 12, -14, 22, 38, 14, 103, "oro")
    h = monton(S, "monedas", 21, 9, 16, ("rubi", "esmeralda", "zafiro", "rubi", "amatista"), 7, 10, "dorada")
    # reliquia: ídolo de jade con tocado y ojos de oro, medio enterrado en las monedas
    cx, cz = -8, 2
    b = h(cx, cz) - 2
    pon(S, Z(S, cx - 3, b, cz - 2, cx + 3, b + 6, cz + 3), "patina", 0)          # cuerpo
    pon(S, Z(S, cx - 4, b + 2, cz - 1, cx + 4, b + 5, cz + 2), "patina", -1)     # brazos cruzados
    pon(S, Z(S, cx - 3, b + 6, cz - 3, cx + 3, b + 11, cz + 3), "patina", 1)     # cabeza
    pon(S, Z(S, cx - 4, b + 10, cz - 3, cx + 4, b + 12, cz + 3), "oro", 1)       # tocado
    pon(S, Z(S, cx - 2, b + 12, cz - 2, cx + 2, b + 13, cz + 2), "oro", 2)
    for sx in (cx - 2, cx + 1):
        pon(S, Z(S, sx, b + 8, cz - 4, sx + 1, b + 9, cz - 3), "oro", 3)         # ojos
    pon(S, Z(S, cx - 1, b + 6, cz - 4, cx + 1, b + 7, cz - 3), "patina", -2)     # boca
    pon(S, Z(S, cx - 1, b + 3, cz - 3, cx + 1, b + 5, cz - 2), "rubi", 2)        # gema en el pecho
    for k, (px, pz) in enumerate(((6, -9), (8, -10), (10, -9), (12, -8), (14, -9), (15, -7))):
        pon(S, Z(S, px, h(px, pz), pz, px + 1, h(px, pz) + 1, pz + 1), "perla", 2)
    pon(S, Z(S, 9, h(10, 3) - 1, 2, 14, h(10, 3) + 1, 5), "bronce", 1)           # daga con funda
    pon(S, Z(S, 14, h(10, 3), 3, 19, h(10, 3) + 1, 4), "plata", 3)
    pon(S, Z(S, 8, h(10, 3) - 1, 1, 9, h(10, 3) + 2, 6), "oro", 2)
    M.pieza("Tesoro", "Caja", (0, Y0 + 3, 0), S)

    L = lienzo(-20, 30, -20, 20, 50, 20, 104, "oro")                          # luciérnagas
    for px, py, pz in ((-16, 44, -10), (12, 40, -16), (15, 47, 6), (-9, 36, -17), (2, 48, -4)):
        pon(L, Z(L, px, py, pz, px + 1, py + 1, pz + 1), "dorada")
    flota(M, "Luciernagas", "Caja", (0, 40, 0), L, .35, 2.5)
    return M


# ════════════════════════ COFRE RARO ════════════════════════
def prisma(L, x0, y0, z0, g, alto, dx=0, dz=0, lado=1, mat="cristal", luz="celeste"):
    """Cristal de bloque: columna de g × g que sube inclinada por tramos y termina en una faceta cortada al sesgo, con el filo de luz."""
    paso = 3
    for k in range(alto):
        f = (k // paso) * paso / alto
        px, pz = x0 + round(dx * f), z0 + round(dz * f)
        j = k - (alto - g)                                     # cuánto se ha comido la faceta
        a, b = (px + max(0, j), px + g) if lado > 0 else (px, px + g - max(0, j))
        pon(L, Z(L, a, y0 + k, pz, b, y0 + k + 1, pz + g), mat, -1.5 + 4 * k / alto)
        if lado > 0:
            tono(L, Z(L, px + g - 1, y0 + k, pz, px + g, y0 + k + 1, pz + g), 1.5)
        else:
            tono(L, Z(L, px, y0 + k, pz, px + 1, y0 + k + 1, pz + g), 1.5)
        if luz and j >= 0:                                     # filo encendido de la faceta
            q = a if lado > 0 else b - 1
            pon(L, Z(L, q, y0 + k, pz, q + 1, y0 + k + 1, pz + g), luz)


def raro():
    M = Modelo("CofreRaro")
    C = lienzo(-32, 0, -24, 32, 32, 24, 201, "maderaAzul")
    x, y, z = C.xyz
    base(C, "pizarra", 8, mordidas=8)
    caja(C, "maderaAzul", "forroAzul")
    tablas(C, Z(C, -BX, Y0, -BZ, BX, Y1, BZ), 0, 6, 17, "maderaAzul")
    rendija(C, "celeste")
    # marco de plata y filigrana
    forrar(C, (y >= Y0) & (y < Y1 - 1) & ((y < Y0 + 2) | (y >= Y1 - 3) | ((np.abs(x + .5) > BX - 2) & (np.abs(z + .5) > BZ - 2))), "plata")
    tono(C, (C.m == NUM["plata"]) & (x % 6 == 2) & ((y == Y0) | (y == Y1 - 3)), 2.5)
    filigrana = """
....#.......#....
...#.#.....#.#...
..#...#...#...#..
.#..#..#.#..#..#.
..#...#...#...#..
...#.#.....#.#...
....#.......#....
"""
    for x0 in (21, -4):
        estampa(C, x0, 16, -16, filigrana, {"#": ("plata", 1)})
    # cerradura: rombo de plata con un cristal encendido
    cerr = """
....##....
...####...
..##oo##..
.##oOOo##.
##oOOOOo##
##oOOOOo##
.##oOOo##.
..##oo##..
...####...
....##....
"""
    estampa(C, 5, 21, -17, cerr, {"#": ("plata", 1), "o": ("cristal", 2)}, 1)
    estampa(C, 5, 21, -18, cerr, {"O": ("celeste", 0)})
    # estrellas en la madera (por los costados y atrás)
    r = np.random.default_rng(5)
    for k in range(16):
        px, py = int(r.integers(-20, 20)), int(r.integers(8, 18))
        if C.m[px + 32, py, 16 + 24 - 1] == NUM["maderaAzul"]:
            pon(C, Z(C, px, py, 15, px + 1, py + 1, 16), "celeste")
    for k in range(10):
        pz, py = int(r.integers(-11, 11)), int(r.integers(8, 18))
        pon(C, Z(C, (23 if k % 2 else -24), py, pz, (24 if k % 2 else -23), py + 1, pz + 1), "celeste")
    # fondo vacío: terciopelo morado con una estrella de plata y escarcha
    estrella = """
.....#.....
.....#.....
....###....
..#######..
###########
..#######..
....###....
.....#.....
.....#.....
"""
    for c, Mk in dib(estrella).items():
        v, u = np.nonzero(Mk)
        for a, b in zip(v, u):
            pon(C, Z(C, -5 + b, Y0 + 2, -4 + a, -4 + b, Y0 + 3, -3 + a), "plata", 1)
    for px, pz in ((-19, -11), (17, 9), (-15, 10), (12, -12), (18, -4)):
        pon(C, Z(C, px, 6, pz, px + 2, 7, pz + 2), "cristal", 2)
    # cristales que brotan de la losa y revientan la esquina de la caja
    prisma(C, 22, 2, -22, 5, 21, 5, -1)
    prisma(C, 17, 2, -23, 4, 13, -3, -1, -1)
    prisma(C, 27, 2, -18, 3, 11, 3, 3)
    prisma(C, 13, 2, -22, 2, 6, -2, 0, -1)
    prisma(C, -31, 2, 10, 5, 17, -1, -3, -1)
    prisma(C, -28, 2, 16, 3, 10, 2, 2)
    M.pieza("Caja", "", (0, 0, 0), C)

    T = lienzo(-28, 20, -22, 28, 52, 22, 202, "maderaAzul")
    x, y, z = T.xyz
    tapa(T, "maderaAzul", "forroAzul", [(16, 28), (14, 32), (11, 35), (7, 37)])
    tablas(T, T.m == NUM["maderaAzul"], 0, 6, 19, "maderaAzul")
    forrar(T, (np.abs(np.abs(x + .5) - BX) < 2) | ((y < Y1 + 2) & (np.abs(x + .5) < BX)), "plata")       # marco
    forrar(T, (np.abs(z + .5) < 2) & (y > 36), "plata", 1)                                              # cumbrera
    tono(T, (T.m == NUM["plata"]) & (x % 6 == 2) & (y > 36), 2.5)
    luna = """
..####..
.##..##.
##......
##......
##......
.##..##.
..####..
"""
    for c, Mk in dib(luna).items():                                                                    # media luna de plata en la tapa
        v, u = np.nonzero(Mk)
        for a, b in zip(v, u):
            col = T.m[:, :, :][(-4 + b) + 28, :, (-4 + a) + 22]
            hy = int(np.nonzero(col)[0].max()) + 20
            pon(T, Z(T, -4 + b, hy, -4 + a, -3 + b, hy + 1, -3 + a), "plata", 2)
    pon(T, Z(T, -3, Y1, -18, 3, 27, -16), "plata", 1)                                                  # aldaba
    pon(T, Z(T, -1, 24, -19, 1, 26, -18), "celeste")
    r = np.random.default_rng(6)
    for k in range(14):                                                                                # estrellas
        px, pz = int(r.integers(-20, 20)), int(r.integers(-13, 13))
        col = T.m[px + 28, :, pz + 22]
        hy = int(np.nonzero(col)[0].max()) + 20
        if T.m[px + 28, hy - 20, pz + 22] == NUM["maderaAzul"]:
            pon(T, Z(T, px, hy, pz, px + 1, hy + 1, pz + 1), "celeste")
    # cristales que revientan la tapa por la derecha del cofre
    prisma(T, 11, 30, 0, 6, 20, 4, 2)
    prisma(T, 18, 28, -6, 4, 14, 4, -3)
    prisma(T, 6, 33, 7, 4, 12, -3, 3, -1)
    prisma(T, 17, 29, 8, 3, 9, 3, 3)
    prisma(T, -21, 27, 10, 3, 10, -3, 2, -1)
    pon(T, T.hueco, None)                                                                              # que no asomen por dentro
    M.pieza("Tapa", "Caja", BISAGRA, T)

    S = lienzo(-22, 12, -14, 22, 38, 14, 203, "plata")
    h = monton(S, "plata", 31, 9, 16, ("zafiro", "amatista", "cristal", "zafiro", "amatista"), 9, 10, "celeste")
    # reliquia: orbe de cristal en un aro de plata
    cx, cz = 6, 0
    b = h(cx, cz) - 1
    pon(S, Z(S, cx - 3, b, cz - 3, cx + 3, b + 2, cz + 3), "plata", 1)
    pon(S, Z(S, cx - 2, b + 2, cz - 2, cx + 2, b + 3, cz + 2), "plata", -1)
    pon(S, Z(S, cx - 3, b + 3, cz - 3, cx + 3, b + 9, cz + 3), "cristal", 1)
    for sx in (-3, 2):
        for sz in (-3, 2):
            pon(S, Z(S, cx + sx, b + 3, cz + sz, cx + sx + 1, b + 9, cz + sz + 1), None)
            pon(S, Z(S, cx + sx, b + 3, cz - 3, cx + sx + 1, b + 4, cz + 3), None)
            pon(S, Z(S, cx - 3, b + 3, cz + sz, cx + 3, b + 4, cz + sz + 1), None)
            pon(S, Z(S, cx + sx, b + 8, cz - 3, cx + sx + 1, b + 9, cz + 3), None)
            pon(S, Z(S, cx - 3, b + 8, cz + sz, cx + 3, b + 9, cz + sz + 1), None)
    pon(S, Z(S, cx - 1, b + 5, cz - 3, cx + 1, b + 7, cz - 2), "celeste")
    pon(S, Z(S, cx - 1, b + 8, cz - 1, cx + 1, b + 9, cz + 1), "celeste")
    pon(S, Z(S, cx - 3, b + 5, cz - 1, cx - 2, b + 7, cz + 1), "celeste")
    pon(S, Z(S, cx + 2, b + 5, cz - 1, cx + 3, b + 7, cz + 1), "celeste")
    # diadema de plata con zafiro
    dx, dz = -12, -3
    b = h(dx, dz) - 1
    pon(S, Z(S, dx - 3, b, dz - 3, dx + 4, b + 3, dz + 4), "plata", 1)
    pon(S, Z(S, dx - 2, b, dz - 2, dx + 3, b + 3, dz + 3), None)
    pon(S, Z(S, dx - 2, b, dz - 2, dx + 3, b + 1, dz + 3), "forroAzul")
    for px in (dx - 3, dx, dx + 3):
        pon(S, Z(S, px, b + 3, dz - 3, px + 1, b + 5, dz - 2), "plata", 2)
    pon(S, Z(S, dx, b + 1, dz - 4, dx + 1, b + 2, dz - 3), "zafiro", 2)
    M.pieza("Tesoro", "Caja", (0, Y0 + 3, 0), S)

    K = lienzo(-16, 38, -16, 16, 56, 16, 204, "cristal")                       # esquirlas de cristal que giran arriba
    prisma(K, -14, 41, -3, 4, 11, 0, 0)
    prisma(K, 9, 45, 6, 3, 8, 0, 0, -1)
    prisma(K, 2, 40, -13, 3, 7, 0, 0)
    flota(M, "Cristales", "Caja", (0, 46, 0), K, .5, 2)
    return M


# ════════════════════════ COFRE INFERNAL ════════════════════════
def grieta_luz(L, puntos, luz="lava", lado="frente", z=None):
    """Raya quebrada de luz sobre la piel del frente (z = capa a pintar)."""
    for (a, b) in zip(puntos, puntos[1:]):
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
        for k in range(n + 1):
            px, py = round(a[0] + (b[0] - a[0]) * k / n), round(a[1] + (b[1] - a[1]) * k / n)
            col = L.m[px - int(L.origen[0]), py - int(L.origen[1]), :]
            s = np.nonzero(col)[0]
            if len(s):
                L.m[px - int(L.origen[0]), py - int(L.origen[1]), s.min() if z is None else z - int(L.origen[2])] = NUM[luz]


def colmillo(L, x0, y0, largo, ancho, sentido, z=-18, mat="hueso"):
    """Colmillo triangular: sentido +1 sube desde y0, −1 baja desde y0."""
    for k in range(largo):
        w = max(1, round(ancho * (1 - k / largo) + .2))
        a = x0 + (ancho - w) // 2
        yy = y0 + k if sentido > 0 else y0 - 1 - k
        pon(L, Z(L, a, yy, z, a + w, yy + 1, z + 2), mat, 1 + (k == largo - 1))
        tono(L, Z(L, a, yy, z, a + 1, yy + 1, z + 2), -1.5)


def cuerno(L, x0, y0, z0, sx, largo=16, g=5, mat="hueso"):
    """Cuerno de bloque: sale de lado, sube y se curva hacia el frente, cada tramo más delgado."""
    px, py, pz = x0, y0, z0
    tramos = [(4, 0, 0, g), (3, 3, 0, g), (2, 4, -1, g - 1), (1, 4, -2, g - 2), (0, 3, -2, g - 3), (-1, 3, -2, max(1, g - 4))]
    for k, (dx, dy, dz, gg) in enumerate(tramos):
        o = (g - gg) // 2
        x1 = px + sx * dx
        a, b = min(px, x1), max(px, x1) + gg
        pon(L, Z(L, a + o * (sx > 0) - 0, py + o, pz + o, b - o * (sx < 0), py + o + max(gg, dy + gg), pz + o + gg), mat, k * .5 - 1)
        if k % 2 == 0:
            tono(L, Z(L, a, py + o, pz + o, b, py + o + 1, pz + o + gg), -2)
        px, py, pz = x1, py + dy, pz + dz


def infernal():
    M = Modelo("CofreInfernal")
    C = lienzo(-32, 0, -24, 32, 32, 24, 301, "hierro")
    x, y, z = C.xyz
    base(C, "pizarra", 13, mordidas=12)
    pinta(C, C.m == NUM["pizarra"], "hierro")
    tono(C, (C.m == NUM["hierro"]) & (y < 3), -1)
    # grietas de lava en la losa
    r = np.random.default_rng(3)
    for k in range(7):
        px, pz = int(r.integers(-27, 27)), int(r.choice([-20, -19, 18, 19])) if k % 2 else int(r.integers(-18, 18))
        if k % 2 == 0:
            px = int(r.choice([-28, -27, 26, 27]))
        for q in range(int(r.integers(3, 7))):
            hy = 2 if abs(px) < 26 and abs(pz) < 18 else 1
            if abs(px) < 29 and abs(pz) < 21 and C.m[px + 32, hy, pz + 24]:
                pon(C, Z(C, px, hy, pz, px + 1, hy + 1, pz + 1), "lava")
            px += int(r.integers(-1, 2)); pz += int(r.integers(-1, 2))
    caja(C, "hierro", "carne")
    # placas remachadas
    placa = Z(C, -BX, Y0, -BZ, BX, Y1, BZ) & (C.m == NUM["hierro"])
    tono(C, placa & ((x % 12 == 0) | (y == 12)), -2.5)
    tono(C, placa & (((x + 1) % 12 == 0) | (y == 13)), 1.2)
    tono(C, placa & ((x % 12 == 2) | (x % 12 == 10)) & ((y == 5) | (y == 10) | (y == 15) | (y == 20)), 3)
    rendija(C, "lava")
    # costillas de hueso que lo abrazan y esquinas de hierro con púas
    esq = esquineros(C, "hierro", 4)
    tono(C, esq, 1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            px, pz = (BX if sx > 0 else -BX - 2), (BZ if sz > 0 else -BZ - 2)
            pon(C, Z(C, px, 6, pz, px + 2, 8, pz + 2), "hierro", 2)
            pon(C, Z(C, px, 17, pz, px + 2, 19, pz + 2), "hierro", 2)
    # grietas de lava en el frente y los costados
    grieta_luz(C, [(-22, 20), (-20, 16), (-21, 13), (-19, 9), (-20, 5)])
    grieta_luz(C, [(-20, 16), (-18, 15), (-19, 13)])
    grieta_luz(C, [(22, 6), (20, 9), (21, 12), (19, 15)])
    grieta_luz(C, [(8, 4), (9, 7), (7, 9), (8, 12)])
    grieta_luz(C, [(-9, 4), (-8, 6), (-10, 8)])
    # dientes de abajo: colmillos de hueso que suben frente a la tapa, con su encía
    pon(C, Z(C, -20, 18, -17, 20, 20, -16), "carne", 1)
    for x0 in (-15, -6, 3, 12):
        colmillo(C, x0, 19, 6, 3, 1)
    for pz, alto in ((-9, 3), (-1, 4), (7, 3)):
        for sx in (-1, 1):
            px = BX if sx > 0 else -BX - 2
            pon(C, Z(C, px, 19, pz, px + 2, 22 + alto, pz + 2), "hueso", 1)
            pon(C, Z(C, px, 22 + alto - 1, pz + 1, px + 2, 22 + alto, pz + 2), None)
    # fondo vacío: garganta de carne con un pozo de lava
    piso = Z(C, -21, Y0 + 2, -13, 21, Y0 + 3, 13)
    pinta(C, piso, "brasaRoca", 1)
    rr = ruido3((64, 1, 48), 5, 9)
    pinta(C, piso & (rr > .56), "lava")
    tono(C, (C.m == NUM["carne"]) & (y % 4 == 0) & (y > Y0 + 3), -2)
    for px, pz in ((-16, 6), (10, -8), (14, 8)):                                # huesos tirados
        pon(C, Z(C, px, 6, pz, px + 6, 7, pz + 1), "hueso")
        pon(C, Z(C, px - 1, 6, pz - 1, px + 1, 7, pz + 2), "hueso", 1)
    # huesos tirados en la losa
    pon(C, Z(C, -22, 2, -21, -15, 3, -20), "hueso", 1)
    pon(C, Z(C, -23, 2, -22, -21, 3, -19), "hueso", 2)
    pon(C, Z(C, 20, 2, 18, 27, 3, 19), "hueso", 1)
    pon(C, Z(C, 26, 2, 17, 28, 3, 20), "hueso", 2)
    M.pieza("Caja", "", (0, 0, 0), C)

    T = lienzo(-36, 20, -26, 36, 52, 20, 302, "hierro")
    x, y, z = T.xyz
    tapa(T, "hierro", "carne", [(16, 33), (14, 36), (10, 38)])
    placa = (T.m == NUM["hierro"])
    tono(T, placa & ((x % 12 == 0) | (np.abs(z) == 8)), -2.5)
    tono(T, placa & ((x % 12 == 2) | (x % 12 == 10)) & (np.abs(z) % 5 == 2), 3)
    cintas(T, "hueso", ((19, 22),), Y1 + 3, 99, 5)
    # ceño de hierro y ojos de lava rasgados
    pon(T, ZZ(T, 3, 31, -18, 18, 33, -16), "hierro", 1)
    pon(T, ZZ(T, 2, 30, -18, 8, 31, -16), "hierro", 1)
    pon(T, ZZ(T, 12, 33, -18, 19, 34, -16), "hierro", 1)
    pon(T, Z(T, -2, 26, -18, 2, 32, -16), "hierro", 1)                           # entrecejo
    pon(T, Z(T, -1, 25, -19, 1, 30, -18), "hueso", 0)
    for a, b, yy in ((6, 15, 30), (4, 14, 29), (4, 12, 28), (5, 9, 27)):
        pon(T, ZZ(T, a, yy, -16, b, yy + 1, -15), "lava")
    tono(T, Z(T, -17, 26, -16, 17, 31, -15), -2, "hierro")
    # dientes de arriba: muerden por delante de la caja
    pon(T, Z(T, -21, Y1, -17, 21, Y1 + 3, -16), "carne", 1)                      # encía
    for x0 in (-20, -11, -2, 7, 16):
        colmillo(T, x0, Y1 + 2, 8, 4, -1)
    for pz, largo in ((-13, 4), (-5, 5), (3, 4), (11, 5)):
        for sx in (-1, 1):
            px = BX if sx > 0 else -BX - 2
            pon(T, Z(T, px, Y1 - largo + 2, pz, px + 2, Y1 + 2, pz + 2), "hueso", 1)
            pon(T, Z(T, px, Y1 - largo + 2, pz, px + 2, Y1 - largo + 3, pz + 1), None)
    # cuernos y cresta de púas
    cuerno(T, 22, 29, -3, 1)
    cuerno(T, -27, 29, -3, -1)
    pon(T, Z(T, -34, 41, -9, -27, 52, -1), None)                                 # el izquierdo está roto
    for px, alto in ((-15, 2), (-9, 4), (-3, 3), (2, 5), (8, 3), (13, 2)):
        pon(T, Z(T, px, 38, -1, px + 3, 38 + alto, 2), "hierro", 1)
        pon(T, Z(T, px + 1, 38 + alto, 0, px + 2, 39 + alto, 1), "hueso", 1)
    M.pieza("Tapa", "Caja", BISAGRA, T)

    S = lienzo(-22, 12, -14, 22, 38, 14, 303, "oroViejo")
    h = monton(S, "oroViejo", 41, 9, 16, ("rubi", "rubi", "amatista", "rubi"), 8, 10, "lava")
    # reliquia: cráneo con cuernos y ojos de lava sobre el montón
    cx, cz = 3, 1
    b = h(cx, cz) - 1
    pon(S, Z(S, cx - 4, b + 2, cz - 4, cx + 4, b + 9, cz + 4), "hueso")          # bóveda
    pon(S, Z(S, cx - 3, b + 9, cz - 3, cx + 3, b + 10, cz + 3), "hueso", 1)
    pon(S, Z(S, cx - 3, b, cz - 4, cx + 3, b + 2, cz + 1), "hueso", -1)          # quijada
    for x0 in (cx - 3, cx + 1):
        pon(S, Z(S, x0, b + 4, cz - 4, x0 + 2, b + 7, cz - 3), None)             # cuencas
        pon(S, Z(S, x0, b + 4, cz - 3, x0 + 2, b + 7, cz - 2), "lava")
    pon(S, Z(S, cx - 1, b + 2, cz - 4, cx + 1, b + 4, cz - 3), "hierro", -2)     # nariz
    for px in (cx - 3, cx - 1, cx + 1):
        pon(S, Z(S, px, b, cz - 4, px + 1, b + 2, cz - 3), "hierro", -2)         # dientes
    for sx in (-1, 1):                                                           # cuernos de hierro
        a = cx + 4 if sx > 0 else cx - 7
        pon(S, Z(S, a, b + 6, cz - 1, a + 3, b + 8, cz + 1), "hierro", 2)
        a2 = cx + 6 if sx > 0 else cx - 8
        pon(S, Z(S, a2, b + 8, cz - 1, a2 + 2, b + 12, cz + 1), "hierro", 2)
        a3 = cx + 6 if sx > 0 else cx - 7
        pon(S, Z(S, a3, b + 12, cz - 1, a3 + 1, b + 14, cz), "hierro", 3)
    # daga negra clavada
    dx, dz = -13, 2
    b = h(dx, dz)
    pon(S, Z(S, dx, b - 2, dz, dx + 1, b + 5, dz + 2), "hierro", 2)
    pon(S, Z(S, dx, b + 5, dz - 2, dx + 1, b + 6, dz + 4), "oroViejo", 2)
    pon(S, Z(S, dx, b + 6, dz, dx + 1, b + 9, dz + 2), "carne", 2)
    pon(S, Z(S, dx, b + 9, dz, dx + 1, b + 10, dz + 2), "rubi", 2)
    M.pieza("Tesoro", "Caja", (0, Y0 + 3, 0), S)

    K = lienzo(-18, 36, -18, 18, 58, 18, 304, "hierro")                         # brasas que suben
    for px, py, pz, g in ((-12, 44, -8, 2), (9, 40, -13, 1), (13, 49, 4, 2), (-5, 53, 6, 1), (2, 46, -15, 1), (-15, 39, 5, 1)):
        pon(K, Z(K, px, py, pz, px + g, py + g, pz + g), "lava")
    flota(M, "Brasas", "Caja", (0, 46, 0), K, .45, 3)
    return M


# ════════════════════════ COFRE DEL ELEGIDO ════════════════════════
def elegido():
    M = Modelo("CofreElegido")
    C = lienzo(-38, 0, -24, 38, 50, 24, 401, "marmol")
    x, y, z = C.xyz
    base(C, "marmol", 21, mordidas=3)
    pinta(C, (C.m == NUM["marmol"]) & (y == 2) & ((np.abs(x + .5) > 24) | (np.abs(z + .5) > 16)), "oro")   # filete de oro en la grada
    caja(C, "marmol", "zafiro")
    rendija(C, "sol")
    # vetas doradas del mármol
    r = np.random.default_rng(4)
    for k in range(9):
        px, py = int(r.integers(-22, 22)), int(r.integers(6, 20))
        for q in range(int(r.integers(4, 9))):
            if abs(px) < 23 and Y0 < py < Y1 - 2:
                tono(C, Z(C, px, py, -16, px + 1, py + 1, -15), -2.2)
                tono(C, Z(C, px, py, 15, px + 1, py + 1, 16), -2.2)
            px += int(r.choice([-1, 1])); py += int(r.integers(-1, 2))
    # zócalo y cornisa de oro, columnas en las esquinas y a los lados de la puerta
    forrar(C, (y >= Y0) & (y < Y0 + 2) & ((np.abs(x + .5) > BX - 1) | (np.abs(z + .5) > BZ - 1)), "oro")
    forrar(C, (y >= Y1 - 4) & (y < Y1 - 1) & ((np.abs(x + .5) > BX - 1) | (np.abs(z + .5) > BZ - 1)), "oro", 1)
    for cxx in (-22, -10, 8, 20):
        pon(C, Z(C, cxx, Y0 + 2, -18, cxx + 3, Y1 - 4, -16), "marmol", 1)
        tono(C, Z(C, cxx + 1, Y0 + 2, -18, cxx + 2, Y1 - 4, -17), -2)
        pon(C, Z(C, cxx - 1, Y0 + 2, -18, cxx + 4, Y0 + 4, -16), "oro")
        pon(C, Z(C, cxx - 1, Y1 - 6, -18, cxx + 4, Y1 - 4, -16), "oro", 1)
    for sx in (-1, 1):
        for pz in (-14, 12):
            px = BX if sx > 0 else -BX - 2
            pon(C, Z(C, px, Y0 + 2, pz, px + 2, Y1 - 4, pz + 3), "marmol", 1)
    # puerta con el sol: disco de oro con rayos y centro de luz
    sol = """
......#......
.#....#....#.
..#...#...#..
...#.ooo.#...
....ooooo....
...ooOOOoo...
###ooOOOoo###
...ooOOOoo...
....ooooo....
...#.ooo.#...
..#...#...#..
.#....#....#.
......#......
"""
    estampa(C, 7, 19, -17, sol, {"#": ("oro", 1), "o": ("oro", 2), "O": ("oro", 2)})
    estampa(C, 7, 19, -18, sol, {"o": ("oro", 2), "O": ("sol", 0)})
    # alas de bloque a los costados: un brazo de oro que sube hacia afuera y plumas de mármol que cuelgan de él
    for sx in (-1, 1):
        for k, largo in enumerate((9, 13, 17, 16, 12)):
            a = 24 + k * 3
            y1 = 25 + k * 5
            x0, x1 = (a, a + 3) if sx > 0 else (-a - 3, -a)
            z0 = 2 + (k + 1) // 2
            pon(C, Z(C, x0, y1 - largo, z0, x1, y1, z0 + 4), "marmol", 1 - (k % 2) * 1.5)
            pon(C, Z(C, x0 + (sx < 0), y1 - largo - 2, z0 + 1, x1 - (sx > 0), y1 - largo, z0 + 3), "marmol", 1)      # punta de la pluma
            tono(C, Z(C, x0, y1 - largo, z0, x1, y1 - largo + 1, z0 + 4), -2)
            ext = (x1 - 1, x1) if sx > 0 else (x0, x0 + 1)
            tono(C, Z(C, ext[0], y1 - largo, z0, ext[1], y1, z0 + 4), -2)                                        # raya entre plumas
            pon(C, Z(C, x0, y1, z0, x1, y1 + 3, z0 + 4), "oro", 1)                                               # brazo de oro
            pon(C, Z(C, x0 + (sx > 0) * 1, y1 + 3, z0, x1 - (sx < 0) * 1, y1 + 5, z0 + 4), "oro", 2)
        x0, x1 = (36, 38) if sx > 0 else (-38, -36)
        pon(C, Z(C, x0, 46, 5, x1, 50, 8), "oro", 2)                                                             # remate
        x0, x1 = (24, 27) if sx > 0 else (-27, -24)
        pon(C, Z(C, x0, 12, -3, x1, 22, 3), "oro")                                                               # broche del ala
        q = x0 + 2 if sx > 0 else x0
        pon(C, Z(C, q, 15, -1, q + 1, 19, 1), "sol")
    # fondo vacío: terciopelo azul con un sol de oro bordado
    for c, Mk in dib(sol).items():
        v, u = np.nonzero(Mk)
        for a, b in zip(v, u):
            pon(C, Z(C, -6 + b, Y0 + 2, -6 + a, -5 + b, Y0 + 3, -5 + a), "oro", 1 if c == "#" else 2)
    M.pieza("Caja", "", (0, 0, 0), C)

    T = lienzo(-30, 20, -22, 30, 46, 20, 402, "marmol")
    x, y, z = T.xyz
    tapa(T, "marmol", "zafiro", [(24, 26), (20, 29), (15, 32), (10, 34), (5, 36)], "x")
    # tejado: tejas de mármol, cornisa y cumbrera de oro, frontón con el sol
    tono(T, (T.m == NUM["marmol"]) & (z % 6 == 0) & (y > Y1 + 2), -2)
    forrar(T, (y < Y1 + 2), "oro", 1)
    forrar(T, (np.abs(x + .5) < 3) & (y > 34), "oro", 1)
    forrar(T, (np.abs(z + .5) > BZ - 2) & (y >= Y1 + 2) & ~((np.abs(z + .5) > BZ) & (y < 99) & (np.abs(x + .5) < 24 - (y - Y1) * 1.75)), "oro")
    soli = """
..#.#.#..
...ooo...
#.oOOOo.#
..oOOOo..
#########
"""
    estampa(T, 5, 31, -17, soli, {"#": ("oro", 2), "o": ("oro", 2)})
    estampa(T, 5, 31, -17, soli, {"O": ("sol", 0)})
    pon(T, Z(T, -2, 37, -18, 2, 40, -15), "oro", 2)                              # remate
    pon(T, Z(T, -1, 40, -17, 1, 42, -16), "oro", 3)
    for sx in (-1, 1):
        px = 22 if sx > 0 else -25
        pon(T, Z(T, px, 26, -18, px + 3, 29, -15), "oro", 2)
        pon(T, Z(T, px + 1, 29, -17, px + 2, 31, -16), "oro", 3)
    M.pieza("Tapa", "Caja", BISAGRA, T)

    S = lienzo(-22, 12, -14, 22, 40, 14, 403, "oro")
    h = monton(S, "monedas", 51, 10, 16, ("perla", "cristal", "rubi", "perla", "zafiro"), 9, 12, "sol")
    # reliquia: corona con alas y un sol
    cx, cz = 0, 1
    b = h(cx, cz) - 1
    pon(S, Z(S, cx - 4, b, cz - 4, cx + 4, b + 4, cz + 4), "oro", 2)
    pon(S, Z(S, cx - 3, b + 1, cz - 3, cx + 3, b + 4, cz + 3), None)
    pon(S, Z(S, cx - 3, b, cz - 3, cx + 3, b + 2, cz + 3), "forroRojo", 1)
    for px in (cx - 4, cx - 1, cx + 3):
        pon(S, Z(S, px, b + 4, cz - 4, px + (2 if px == cx - 1 else 1), b + 6, cz - 3), "oro", 3)
        pon(S, Z(S, px, b + 4, cz + 3, px + (2 if px == cx - 1 else 1), b + 6, cz + 4), "oro", 3)
    pon(S, Z(S, cx - 1, b + 6, cz - 4, cx + 1, b + 8, cz - 3), "sol")
    pon(S, Z(S, cx - 1, b + 1, cz - 5, cx + 1, b + 3, cz - 4), "rubi", 2)
    for sx in (-1, 1):
        for k in range(3):
            x0 = cx + (4 + 2 * k if sx > 0 else -6 - 2 * k)
            pon(S, Z(S, x0, b + 2 + k * 2, cz - 1, x0 + 2, b + 6 + k * 2, cz + 1), "perla", 1 - k)
    # cetro de oro recostado
    px, pz = -17, -9
    for k in range(14):
        hy = h(px + k, pz + k // 3)
        pon(S, Z(S, px + k, hy, pz + k // 3, px + k + 1, hy + 1, pz + k // 3 + 1), "oro", 3)
    M.pieza("Tesoro", "Caja", (0, Y0 + 3, 0), S)

    K = lienzo(-10, 42, -3, 10, 62, 3, 404, "oro")                               # un sol que gira sobre el cofre
    aro = """
.......#.......
.......#.......
..#....#....#..
...#.ooooo.#...
....oo...oo....
...oo.....oo...
...o...O...o...
###o..OOO..o###
...o...O...o...
...oo.....oo...
....oo...oo....
...#.ooooo.#...
..#....#....#..
.......#.......
.......#.......
"""
    estampa(K, 8, 59, 0, aro, {"#": ("oro", 2), "o": ("oro", 1), "O": ("sol", 0)})
    flota(M, "Sol", "Caja", (0, 51, 0), K, .7, 1.5)
    return M


COFRES = dict(CofreComun=comun, CofreRaro=raro, CofreInfernal=infernal, CofreElegido=elegido)


def fotos(nombres=None, salida="cofres", lado=640, filas=None):
    """sal/cofres.png: los cuatro en fila, cerrados arriba y abiertos abajo."""
    from PIL import Image
    from fotos import tomar, SAL
    nombres = nombres or list(COFRES)
    abierta = {"Tapa": dict(rot=[ABRE, 0, 0])}
    filas = filas or [({}, [9.5, 12.5, -22], [0, 3.2, .4]), (abierta, [9.5, 15, -22], [0, 4.1, .4])]
    fs = []
    for fila, (pose, camara, mira) in enumerate(filas):
        for i, n in enumerate(nombres):
            fs.append(dict(n=f"{salida}_{fila}_{i}", ancho=lado, alto=lado, fov=24, camara=camara, mira=mira, fondo="#232A36",
                           cosas=[dict(modelo=n, pose=pose)], brillo=.3, luz=dict(desde=[-12 if camara[2] < 0 else 12, 24, -18 if camara[2] < 0 else 18], radio=14, fuerza=2.2, base=.75)))
    tomar(fs, salida + "_plan")
    h = Image.new("RGB", (lado * len(nombres), lado * len(filas)))
    for fila in range(len(filas)):
        for i in range(len(nombres)):
            a = SAL / f"{salida}_{fila}_{i}.png"
            h.paste(Image.open(a).convert("RGB"), (i * lado, fila * lado))
            a.unlink()
    (SAL / f"{salida}_plan.json").unlink(missing_ok=True)
    h.save(SAL / f"{salida}.png")


def fotos_revision():
    """sal/cofres_vacios.png: abiertos ya sin tesoro (arriba) y cerrados por detrás (abajo)."""
    vacia = {"Tapa": dict(rot=[ABRE, 0, 0]), "Tesoro": dict(oculta=True)}
    fotos(None, "cofres_vacios", 640, [(vacia, [6, 20, -17], [0, 3.6, 1.5]), ({}, [-10, 12.5, 22], [0, 3.2, -.4])])


def revisar(f, M):
    """Lo que pide el juego de cada cofre."""
    ps = {p["nombre"]: p for p in f["piezas"]}
    mal = []
    for n, padre in (("Caja", ""), ("Tapa", "Caja"), ("Tesoro", "Caja")):
        if n not in ps or ps[n]["padre"] != padre:
            mal.append(f"falta {n} (padre «{padre}»)")
    if not mal:
        c = ps["Caja"]
        if abs(c["centro"][1] - c["tam"][1] / 2) > .01:
            mal.append("la caja no está apoyada en y = 0")
        if list(ps["Caja"]["articulacion"]) != [0, 0, 0]:
            mal.append("la articulación de la Caja debe ser (0, 0, 0)")
    if f["triangulos"] > 5000:
        mal.append(f"{f['triangulos']} triángulos (máximo 5,000)")
    if len(f["piezas"]) > 9:
        mal.append(f"{len(f['piezas'])} mallas (máximo 9)")
    if M.W > 512 or M.H > 256:
        mal.append(f"textura de {M.W}×{M.H} (máximo 512×256)")
    print("\n".join("  MAL  " + m for m in mal) or "  sirve para el juego")
    return not mal


if __name__ == "__main__":
    cuales = [a for a in sys.argv[1:] if a in COFRES] or list(COFRES)
    bien = True
    for n in cuales:
        M = COFRES[n]()
        f = M.exportar("sal")
        bien &= revisar(f, M)
    if "fotos" in sys.argv:
        fotos(cuales if len(cuales) < 4 else None, "cofres" if len(cuales) == 4 else "cofres_prueba")
        if len(cuales) == 4:
            fotos_revision()
    print("todos sirven para el juego" if bien else "HAY COSAS MAL")
