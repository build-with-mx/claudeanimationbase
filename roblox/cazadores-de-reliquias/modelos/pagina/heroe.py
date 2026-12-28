# El cazador de las portadas, en cubitos: pelo claro en picos, ojos que brillan, bufanda roja y una hombrera de piedra como la del Guardián.
from base import *
P = dict(piel=(232, 170, 124), piel2=(206, 138, 98), piel3=(246, 194, 150), blanco=(250, 250, 255), iris=(70, 240, 226), iris2=(190, 255, 246), negro=(30, 20, 40), ceja=(120, 132, 176),
         pelo=(222, 230, 250), pelo2=(172, 186, 226), pelo3=(128, 140, 194), pelo4=(255, 255, 255), rojo=(214, 40, 52), rojo2=(160, 22, 46), rojo3=(246, 84, 70),
         tela=(40, 44, 84), tela2=(28, 30, 62), tela3=(60, 68, 118), oro=(250, 190, 62), oro2=(196, 122, 34), oro3=(255, 232, 140), cuero=(112, 66, 42), cuero2=(78, 44, 34), cuero3=(150, 94, 58),
         piedra=(176, 148, 112), piedra2=(132, 106, 82), piedra3=(210, 184, 144), glifo=(60, 236, 214), boca=(120, 40, 44), musgo=(96, 146, 56))
N = {n: i + 1 for i, n in enumerate(P)}; PAL = list(P.values())
BR = {N['iris']: 1, N['iris2']: 1, N['glifo']: 1}
def nada(w, d, h): return np.zeros((w, d, h), int)
def caja(a, x0, y0, z0, x1, y1, z1, t): a[max(x0, 0):x1 + 1, max(y0, 0):y1 + 1, max(z0, 0):z1 + 1] = N[t] if t else 0
def redondea(a, r=2):  # le quita las orillas filosas a un bloque
    w, d, h = a.shape; i = np.indices(a.shape); f = [np.minimum(i[k], s - 1 - i[k]) for k, s in enumerate((w, d, h))]
    dos = np.sort(np.stack(f), 0); a[(dos[0] + dos[1]) < r] = 0; a[dos.sum(0) < r + 1] = 0
def sombra(a, de, a_, f):  # cambia de tono donde diga f(x, y, z)
    x, y, z = np.indices(a.shape); a[(a == N[de]) & f(x, y, z)] = N[a_]
def pico(a, ids, k, base, punta, r0, curva=(0, 0, 0), r1=.35, plano=1.0, fino=.75):
    """Un mechón: grueso en la base, en punta y curvo. Claro hacia la punta, con vetas a lo largo."""
    b, p, c = np.array(base, float), np.array(punta, float), np.array(curva, float); x = np.stack(np.indices(a.shape), -1).reshape(-1, 3) + .0
    eje = (p - b) / np.linalg.norm(p - b); u = np.cross(eje, (0, 1, 0)); u = u / max(np.linalg.norm(u), 1e-6); v = np.cross(eje, u)
    mejor = np.full(len(x), 9.0); t_ = np.zeros(len(x)); lado_ = np.zeros(len(x))
    for t in np.linspace(0, 1, 40):
        q = b + (p - b) * t + c * math.sin(math.pi * t); r = r0 * (1 - t) ** fino + r1; e = x - q; s, w, l = e @ u, e @ v, e @ eje
        d = np.sqrt(s * s + (w / plano) ** 2 + l * l) / r; m = d < mejor; mejor[m] = d[m]; t_[m] = t; lado_[m] = (s / r)[m]
    ok = mejor <= 1; q = x[ok].astype(int); tt = t_[ok]; l = lado_[ok]
    n = np.where(tt < .22, 'pelo2', np.where(tt < .8, 'pelo', 'pelo4')); n = np.where((l > .45) & (tt < .8), 'pelo2', n); n = np.where((l > .7) & (tt < .6), 'pelo3', n); n = np.where((np.abs(l + .1) < .13) & (tt < .7) & (tt > .1), 'pelo2', n); n = np.where((l < -.45) & (tt > .25), 'pelo4', n)
    a[q[:, 0], q[:, 1], q[:, 2]] = np.array([N[k_] for k_ in n]); ids[q[:, 0], q[:, 1], q[:, 2]] = k

def cabeza(gesto='sonrie'):
    w, d, h = 22, 18, 20; a = nada(w, d, h); a[:] = N['piel']; redondea(a, 2)
    sombra(a, 'piel', 'piel2', lambda x, y, z: (z < 1) | ((x + y * 2 + z * 3) % 29 == 0))
    for x0, e in ((3, 1), (14, -1)):  # los ojos: x0…x0+4
        caja(a, x0, 0, 7, x0 + 4, 0, 12, 'blanco'); i0 = x0 + 1
        caja(a, i0, 0, 7, i0 + 2, 0, 12, 'iris'); caja(a, i0 + 1, 0, 8, i0 + 1, 0, 10, 'negro'); caja(a, i0, 0, 11, i0, 0, 12, 'iris2')
        caja(a, x0, 0, 6, x0 + 4, 0, 6, 'piel2')
        for k in range(7):  # la ceja, inclinada hacia la nariz
            x = x0 - 1 + k if e > 0 else x0 + 5 - k; z = 15 - (k * 3) // 6
            caja(a, x, 0, z - 1, x, 0, z, 'pelo3'); caja(a, x, 0, z - 2, x, 0, z - 2, 'negro')
    caja(a, 10, 0, 6, 11, 0, 6, 'piel2')
    if gesto == 'sonrie':  # media sonrisa
        for x, z in ((8, 3), (9, 2), (10, 2), (11, 2), (12, 2), (13, 2), (14, 3), (15, 4)): caja(a, x, 0, z, x, 0, z, 'negro')
        caja(a, 9, 0, 3, 13, 0, 3, 'blanco'); caja(a, 9, 0, 4, 14, 0, 4, 'negro')
    else:  # grita
        caja(a, 7, 0, 1, 14, 0, 5, 'negro'); caja(a, 8, 0, 5, 13, 0, 5, 'blanco'); caja(a, 9, 0, 1, 12, 0, 2, 'boca')
    for x, z in ((3, 5), (3, 4), (5, 4), (5, 3), (5, 2)): caja(a, x, 0, z, x, 0, z, 'glifo')  # la marca de la reliquia
    return a
def pelo():
    m = 20; w, d, h = 22 + 2 * m, 18 + 2 * m, 20 + 2 * m; a = nada(w, d, h); ids = nada(w, d, h)
    X, Y, Z = np.indices(a.shape); X = X - m; Y = Y - m; Z = Z - m
    cas = (X >= -2) & (X <= 23) & (Y >= -1) & (Y <= 20) & (Z >= 17) & (Z <= 22); cas |= (X >= -2) & (X <= 23) & (Y >= 7) & (Y <= 20) & (Z >= 4) & (Z < 17)
    esq = (np.minimum(X + 2, 23 - X) + (22 - Z) < 3) | (np.minimum(20 - Y, Y + 1) + (22 - Z) < 3) | (np.minimum(X + 2, 23 - X) + (20 - Y) < 3)
    a[cas & ~esq] = N['pelo2']; ids[cas & ~esq] = 1
    B = lambda p: tuple(k + m for k in p)
    M_ = [  # de atrás para adelante: el último queda encima
        ((11, 20, 8), (11, 33, 1), 6, (0, 2, 2)), ((4, 20, 13), (-6, 34, 12), 6, (0, 0, 3)), ((18, 20, 13), (30, 34, 14), 6, (0, 0, 3)),
        ((1, 15, 10), (-14, 20, 4), 5.5, (0, 0, 3)), ((21, 15, 10), (36, 21, 5), 5.5, (0, 0, 3)),
        ((3, 14, 18), (-15, 16, 22), 6.5, (0, 0, 3)), ((19, 14, 18), (38, 17, 24), 6.5, (0, 0, 3)),
        ((7, 12, 20), (-4, 14, 37), 6.8, (-1, 0, 0)), ((16, 12, 20), (28, 15, 37), 6.8, (1, 0, 0)), ((11, 9, 21), (12, 9, 39), 7, (1, 0, 0)),
        ((3, 5, 20), (-10, 1, 29), 5.5, (0, 0, 2)), ((19, 5, 20), (33, 1, 30), 5.5, (0, 0, 2)), ((8, 4, 21), (3, -3, 33), 5.2, (0, 0, 0)), ((15, 4, 21), (20, -3, 34), 5.2, (0, 0, 0)),
        ((-1, 4, 15), (-4, -1, 1), 2.8, (-1, 0, 0)), ((22, 4, 15), (25, -1, 1), 2.8, (1, 0, 0)),
        ((18, 0, 21), (27, -4, 11), 4.2, (1, -3, 2)), ((3, 0, 21), (-6, -4, 11), 4.2, (-1, -3, 2)), ((14, 0, 22), (17, -4, 14.5), 3.9, (1, -3, 1)), ((9, 0, 22), (9.5, -5, 12), 4.4, (-2, -3, 1))]
    for i, (b, p, g, c) in enumerate(M_): pico(a, ids, i + 2, B(b), B(p), g, c)
    den = (X >= 0) & (X <= 21) & (Y >= 0) & (Y <= 17) & (Z >= 0) & (Z <= 19); a[den] = 0; ids[den] = 0
    bajo = np.zeros(a.shape, bool)  # donde un mechón pasa por encima de otro, el de abajo va en sombra
    for eje in (0, 1, 2):
        for s in (1, -1): q = np.roll(ids, s, eje); bajo |= (ids > 0) & (q > ids)
    a[bajo] = N['pelo3']; return a, (11 + m, 9 + m, 0 + m)
def bufanda():
    a = nada(26, 22, 9); a[:] = N['rojo']; redondea(a, 3); sombra(a, 'rojo', 'rojo2', lambda x, y, z: (z + (x + y) // 5) % 4 == 0); sombra(a, 'rojo', 'rojo3', lambda x, y, z: (z + (x + y) // 5) % 4 == 2); return a
def cola(largo=62, alto=11, sube=10, onda=5, vueltas=1.6, fase=0.0):  # el pedazo de bufanda que vuela
    w, d, h = largo + 4, 26, 60; a = nada(w, d, h)
    for i in range(largo * 3):
        t = i / (largo * 3); x = int(2 + t * largo); y = 13 + onda * math.sin(vueltas * 6.283 * t + fase); z = 26 + sube * t + 4 * math.sin(vueltas * 4.2 * t + 1 + fase); g = alto * (1 - .25 * t)
        for k in range(int(g)):
            zz = int(z - g / 2 + k + 2.2 * math.sin(t * 9 + k * .3)); tn = 'rojo2' if (k in (0, int(g) - 1) or math.cos(vueltas * 6.283 * t + fase) < -.55) else ('rojo3' if k % 4 == 1 and math.cos(vueltas * 6.283 * t + fase) > .2 else 'rojo')
            if t > .9 and k % 4 == 3: continue
            caja(a, x, int(y), zz, x, int(y) + 1, zz, tn)
    return a, (2, 13, 26)
def torso():
    w, d, h = 24, 13, 24; a = nada(w, d, h); a[:] = N['tela']; redondea(a, 2)
    sombra(a, 'tela', 'tela2', lambda x, y, z: (x + z * 2 + y) % 11 == 0); sombra(a, 'tela', 'tela3', lambda x, y, z: (x * 2 + z + y) % 13 == 0)
    caja(a, 9, 0, 0, 9, 0, 23, 'oro2'); caja(a, 14, 0, 0, 14, 0, 23, 'oro2'); caja(a, 10, 0, 0, 13, 0, 23, 'cuero2')
    for z in range(3, 22, 4): caja(a, 11, 0, z, 12, 0, z + 1, 'oro')
    for x in range(24):  # la correa del pecho
        z = 21 - int(x * .8); caja(a, x, 0, z, x, 0, z + 3, 'cuero'); caja(a, x, 0, z, x, 0, z, 'cuero2'); caja(a, x, 0, z + 3, x, 0, z + 3, 'cuero3')
    caja(a, 0, 0, 0, 23, 12, 3, 'cuero'); caja(a, 0, 0, 0, 23, 12, 0, 'cuero2'); caja(a, 9, 0, 0, 14, 0, 4, 'oro'); caja(a, 10, 0, 1, 13, 0, 3, 'oro2'); caja(a, 11, 0, 1, 12, 0, 3, 'glifo'); return a
def hombrera(piedra=True):
    w, d, h = 17, 18, 14; a = nada(w, d, h); a[:] = N['piedra' if piedra else 'oro']; redondea(a, 2); q, o, c = ('piedra', 'piedra2', 'piedra3') if piedra else ('oro', 'oro2', 'oro3')
    r = np.random.default_rng(3).random(a.shape); a[(a == N[q]) & (r < .16)] = N[o]; a[(a == N[q]) & (r > .9)] = N[c]
    for x0, x1 in ((0, 4), (12, 16)):
        for z0, z1 in ((0, 3), (10, 13)): caja(a, x0, 0, z0, x1, 0, z1, 'oro'); caja(a, x0 + 1, 0, z0 + 1, x1 - 1, 0, z1 - 1, 'oro3')
    g = [(4, 9, 3, 3), (4, 9, 10, 10), (4, 4, 3, 10), (12, 12, 3, 10)]
    caja(a, 5, 0, 3, 11, 0, 3, 'glifo'); caja(a, 5, 0, 10, 11, 0, 10, 'glifo'); caja(a, 5, 0, 3, 5, 0, 10, 'glifo'); caja(a, 11, 0, 3, 11, 0, 10, 'glifo'); caja(a, 7, 0, 5, 9, 0, 8, 'glifo'); caja(a, 8, 0, 6, 8, 0, 7, 'piedra2')
    for y0, y1 in ((0, 3), (14, 17)):
        for z0, z1 in ((0, 3), (10, 13)):
            for x in (0, 16): caja(a, x, y0, z0, x, y1, z1, 'oro')
    for x in (0, 16): caja(a, x, 5, 3, x, 12, 3, 'glifo'); caja(a, x, 5, 10, x, 12, 10, 'glifo'); caja(a, x, 5, 3, x, 5, 10, 'glifo'); caja(a, x, 12, 3, x, 12, 10, 'glifo'); caja(a, x, 8, 5, x, 9, 8, 'glifo')
    redondea(a, 2); m = np.random.default_rng(8).random(a.shape); a[(a > 0) & (np.indices(a.shape)[2] > 11) & (m < .35)] = N['musgo']; return a
def brazo():
    a = nada(11, 11, 14); a[:] = N['tela']; redondea(a, 2); sombra(a, 'tela', 'tela2', lambda x, y, z: (x + z * 2 + y) % 9 == 0); sombra(a, 'tela', 'tela3', lambda x, y, z: (x * 2 + z + y) % 11 == 0); return a
def antebrazo():
    a = nada(12, 12, 15); a[:] = N['cuero']; caja(a, 0, 0, 3, 11, 11, 11, 'oro'); redondea(a, 2); sombra(a, 'oro', 'oro2', lambda x, y, z: (z == 3) | (z == 11) | ((x + z) % 7 == 0)); sombra(a, 'oro', 'oro3', lambda x, y, z: (z == 9))
    for y in (0, 11): caja(a, 4, y, 5, 7, y, 8, 'glifo')
    for x in (0, 11): caja(a, x, 4, 5, x, 7, 8, 'glifo')
    return a
def mano():
    a = nada(12, 13, 11); a[:] = N['cuero']; redondea(a, 2); sombra(a, 'cuero', 'cuero2', lambda x, y, z: ((x in (3, 6, 9)) if np.isscalar(x) else np.isin(x, (3, 6, 9))) & (y < 3)); sombra(a, 'cuero', 'cuero3', lambda x, y, z: (z > 8)); return a

class Heroe:
    """Origen: en medio del cinturón. Frente: −Y. La derecha del cazador es −X (a la izquierda de quien lo ve)."""
    def __init__(self, gesto='sonrie', cola_=None):
        self.raiz = bpy.data.objects.new('heroe', None); bpy.context.scene.collection.objects.link(self.raiz)
        v = lambda n, a, piv, g=2, **k: vox(n, a, PAL, .1, piv, BR, grupo=g, **k)
        self.torso = v('torso', torso(), (12, 6.5, 0)); self.cabeza = v('cabeza', cabeza(gesto), (11, 9, 0), azar=.02); a, piv = pelo(); self.pelo = v('pelo', a, piv, azar=.03)
        self.bufanda = v('bufanda', bufanda(), (13, 11, 0)); a, piv = cola(**(cola_ or {})); self.cola = v('cola', a, piv)
        self.homD = v('homD', hombrera(), (8.5, 9, 4)); self.homI = v('homI', hombrera(), (8.5, 9, 4))
        self.braD, self.braI = v('braD', brazo(), (5.5, 5.5, 14)), v('braI', brazo(), (5.5, 5.5, 14)); self.antD, self.antI = v('antD', antebrazo(), (6, 6, 15)), v('antI', antebrazo(), (6, 6, 15)); self.manD, self.manI = v('manD', mano(), (6, 6.5, 9)), v('manI', mano(), (6, 6.5, 9))
    def pose(self, pos=(0, 0, 0), giro=(0, 0, 0), escala=1, torso=(0, 0, 0), cabeza=(0, 0, 0), cola=(0, 0, 180), braD=(0, 0, 0), codoD=(0, 0, 0), braI=(0, 0, 0), codoI=(0, 0, 0), manD=(0, 0, 0), manI=(0, 0, 0), base=None):
        coloca(self.raiz, pos, giro, escala)
        if base: self.raiz.matrix_world = base
        coloca(self.torso, (0, 0, 0), torso, 1, self.raiz); T = self.torso
        coloca(self.bufanda, (0, 0, 2.25), (0, 0, 0), 1, T); coloca(self.cabeza, (0, -.1, 2.85), cabeza, 1, T); coloca(self.pelo, (0, 0, 0), (0, 0, 0), 1, self.cabeza); coloca(self.cola, (.6, .9, 2.7), cola, 1, T)
        for l, e, b, c, m in (('D', -1, braD, codoD, manD), ('I', 1, braI, codoI, manI)):
            br, an, ma, ho = getattr(self, 'bra' + l), getattr(self, 'ant' + l), getattr(self, 'man' + l), getattr(self, 'hom' + l)
            coloca(br, (e * 1.65, 0, 2.15), b, 1, T); coloca(an, (0, 0, -1.25), c, 1, br); coloca(ma, (0, 0, -1.4), m, 1, an); coloca(ho, (e * .15, 0, -.15), (0, 0, 0) if e < 0 else (0, 0, 0), 1, br)
        return self
