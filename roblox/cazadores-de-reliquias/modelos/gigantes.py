"""Lo que dejaron los gigantes: armas colosales, trono y puentes de la zona roja. Un modelo: `Gigantes`.

Uso: gigantes.py [carpeta] [Pieza,Pieza…]     (sin argumentos escribe sal/Gigantes.glb/.json con todo)
     gigantes.py revisar [tmp]                 (lee el .glb ya escrito y comprueba medidas, huecos libres, escalones, topes, nombres y colores)
     gigantes.py choques [ChoquesGigantes.luau] (la tabla de choques; con archivo, la escribe para el juego: src/server/ChoquesGigantes.luau)
Con lista de piezas escribe en sal/Gigantes_tmp/ (pruebas): así nunca se pisa el modelo completo con uno a medias.

ESCALA: el modelo crece ×2 en el juego. Un cubito mide 1/4 de stud DEL JUEGO. Aquí TODO se escribe en studs del juego
(los lienzos `Zs` convierten solos); frente −Z, y = 0 el suelo. Lo inclinado (espada, lanza, hacha, escudo, dedos) se
esculpe derecho y se gira al exportar; lo curvo (cuernos, tela, filos en arco) se esculpe derecho y se DOBLA al exportar.
El relieve se pinta; sólo se esculpe lo que cambia la silueta.
Herramientas de ruinas.py / fundicion.py / hitos.py (se importan, no se copian)."""
import sys
import math
import taller as TA
from hitos import *              # trae ruinas, fundicion, nido (ND) y naturaleza (NA)

# Los dos tonos que manda el juego (vistos con la luz roja de la zona): la piedra negra promedia #5F5469 y la ceniza de encima
# es la del piso (#6E646E … #94888C), sin cantos blancos: nunca más clara que #A69AA6. Mismas rampas que `batalla.py`.
material("basaltoG", Material(["#221A2E", "#2E253C", "#3D334B", "#4D4259", "#5F5469", "#73677F", "#897C96", "#A093AC", "#B4A8BE"], 4, 0, 0.95, 0.7, 0.8))
material("cenizaG", Material(["#4E4458", "#5F5460", "#6E646E", "#776C76", "#7F747D", "#857A84", "#8C818A", "#94888C", "#A69AA6"], 5, 0, 1.0, 0.45, 0.0))
material("aceroG", Material(["#151726", "#22263A", "#323850", "#474E6A", "#5F6887", "#7C85A4", "#9EA4C2", "#C2C2DE", "#E6E0F4"], 4, 0.25, 0.5, 0.5, 1.2))
material("filoG", Material(["#2A3148", "#434E69", "#63718F", "#8492B0", "#A4B2CE", "#C1CDE3", "#D9E3F2", "#ECF2FB", "#FBFDFF"], 4, 0.2, 0.4, 0.5, 1.2))           # filo pulido: azulado, para que no se pierda contra la ceniza
material("bronceG", Material(["#1A0D0E", "#2E1711", "#472514", "#643819", "#834F21", "#A26B2F", "#BE8A43", "#D7AC62", "#ECD08C"], 4, 0.25, 0.55, 0.55, 1.1))
material("cueroG", Material(["#160B0C", "#261310", "#3A1E15", "#522C1B", "#6B3D24", "#845231", "#9E6A43"], 3, 0, 0.9, 0.6, 0.9))
material("telaG", Material(["#22050C", "#3A0812", "#560C18", "#75111E", "#961924", "#B5272A", "#CF4234", "#E26748", "#F09668"], 4, 0, 0.95, 0.5, 0.8))
material("lavaG", Material(["#2E0812", "#4E0C14", "#761414", "#A42410", "#D0420C", "#F06C12", "#FF9A22", "#FFC64A", "#FFE88E"], 4, 0, 1.0, 0.5, 0.3))
material("carbonG", Material(["#0F0B12", "#1C141C", "#2A1E27", "#3F252B", "#66241F", "#9A2E17", "#D24A0F", "#F47A1C"], 2, 0, 1.0, 0.7, 0.75))
material("runaG", Material(["#0A2228", "#0E3A3E", "#135854", "#1B7A70", "#2B9E8E", "#49C2AC"], 2, 0, 0.9, 0.3, 0.3))
material("turqG", Material(luz="#2BF0E0", derrame=2, fuerza=0.42))
material("brasaG", Material(luz="#FF6A1A", derrame=2, fuerza=0.45))
NEGRA = ("basaltoG",)
METAL = ("aceroG", "bronceG", "oroViejoH", "hierro", "oxido")
TODOS = ("basaltoG", "cenizaG", "aceroG", "bronceG", "cueroG", "telaG", "hueso", "oroViejoH", "tronco", "oxido", "hierro")
C = 4                            # cubitos por stud del juego (con k = 1)


# ───────────── el lienzo en studs ─────────────
class Zs(Lz):
    """Lz que se mide en studs del juego. w, h, d = lo que abarca (x de −w/2 a w/2, y de −bajo a h, z de −d/2 a d/2)."""
    def __init__(self, w, h, d, sem=1, k=1, bajo=0.0, m=0.5):
        f = C / k
        self.f = f
        Lz.__init__(self, 2 * int(math.ceil(w * f / 2)), int(math.ceil(h * f)), 2 * int(math.ceil(d * f / 2)), sem, mx=int(math.ceil(m * f)), my=int(math.ceil(m * f)),
                    mz=int(math.ceil(m * f)), bajo=int(round(bajo * f)), k=k)

    def q(self, v):
        return int(round(v * self.f))

    def B(self, x0, y0, z0, x1, y1, z1, mat="basaltoG", tono=0.0):
        a = [self.q(min(x0, x1)), self.q(min(y0, y1)), self.q(min(z0, z1)), self.q(max(x0, x1)), self.q(max(y0, y1)), self.q(max(z0, z1))]
        n, c = self.m.shape, (self.cx, self.cy, self.cz)
        for i in range(6):
            a[i] = max(-c[i % 3], min(n[i % 3] - c[i % 3], a[i]))
        return self.cj(*a, mat, tono)

    def Q(self, x0, y0, z0, x1, y1, z1):
        return self.B(x0, y0, z0, x1, y1, z1, None)

    def xyz(self, paso=1.0):
        """Coordenadas (en studs) del centro de cada cubito, en escalones de `paso` studs."""
        p = max(1, int(round(paso * self.f)))
        return [v / self.f for v in ejes(self, p)]


def RR(P, a0, b0, a1, b1):
    f = P.L.f
    return P.rect(round(min(a0, a1) * f), round(min(b0, b1) * f), round(max(a0, a1) * f), round(max(b0, b1) * f))


def AB(P, paso=1):
    """Coordenadas (studs) de la hoja de una piel."""
    a, b = plano(P, paso)
    return a / P.L.f, b / P.L.f


def P4(L, en=(0, 0, 0), giro=(0, 0, 0), art=(0, 0, 0)):
    """Como P_ pero en studs."""
    return P_(L, tuple(v * C for v in en), giro, tuple(v * C for v in art))


# ───────────── exportador: los mismos cubitos con menos triángulos, y lienzos que se doblan ─────────────
def partir_min(M, corte=0):
    """Cubre lo marcado en M con el MENOR número de rectángulos (v, u, alto, ancho): cuerdas entre rincones que no se crucen
    (el mayor grupo posible) y luego un corte por cada rincón que quede. Se ve igual que con `rectangulos`, pero pesa menos."""
    if corte:
        return _rect_taller(M, corte)
    fil, col = np.nonzero(M.any(1))[0], np.nonzero(M.any(0))[0]
    if not len(fil):
        return []
    v0, v1, u0, u1 = int(fil[0]), int(fil[-1]) + 1, int(col[0]), int(col[-1]) + 1
    R = M[v0:v1, u0:u1]
    if R.all():
        return [(v0, u0, v1 - v0, u1 - u0)]
    H, W = R.shape
    Q = np.zeros((H + 2, W + 2), bool)
    Q[1:-1, 1:-1] = R
    a, b, c, d = Q[:-1, :-1], Q[:-1, 1:], Q[1:, :-1], Q[1:, 1:]                      # los cuatro cubitos alrededor de cada vértice (i, j)
    rincon = a.astype(int) + b + c + d == 3
    libreH, libreV = b & d, c & d                                                     # ¿la orilla que sale del vértice hacia la derecha / hacia abajo va por dentro?
    hs, vs = [], []
    for i in np.nonzero(rincon.any(1))[0]:
        js = np.nonzero(rincon[i])[0]
        for j0, j1 in zip(js, js[1:]):
            if libreH[i, j0:j1].all():
                hs.append((int(i), int(j0), int(j1)))
    for j in np.nonzero(rincon.any(0))[0]:
        is_ = np.nonzero(rincon[:, j])[0]
        for i0, i1 in zip(is_, is_[1:]):
            if libreV[i0:i1, j].all():
                vs.append((int(j), int(i0), int(i1)))
    # las cuerdas que se cruzan (o comparten punta) no pueden ir juntas: mayor grupo independiente = todas menos la cubierta mínima (König)
    ady = [[q for q, (j, i0, i1) in enumerate(vs) if i0 <= i <= i1 and j0 <= j <= j1] for (i, j0, j1) in hs]
    dueV, dueH = [-1] * len(vs), [-1] * len(hs)

    def aumenta(p, visto):
        for q in ady[p]:
            if q not in visto:
                visto.add(q)
                if dueV[q] < 0 or aumenta(dueV[q], visto):
                    dueV[q], dueH[p] = p, q
                    return True
        return False
    for p in range(len(hs)):
        aumenta(p, set())
    zh, zv = set(p for p in range(len(hs)) if dueH[p] < 0), set()
    pila = list(zh)
    while pila:
        p = pila.pop()
        for q in ady[p]:
            if q not in zv:
                zv.add(q)
                if dueV[q] >= 0 and dueV[q] not in zh:
                    zh.add(dueV[q])
                    pila.append(dueV[q])
    BH, BV = np.zeros((H + 2, W + 2), bool), np.zeros((H + 2, W + 2), bool)          # barreras: orilla de arriba / de la izquierda del cubito (i, j) de Q
    hecho = np.zeros_like(rincon)
    for p, (i, j0, j1) in enumerate(hs):
        if p in zh:
            BH[i + 1, j0 + 1:j1 + 1] = True
            hecho[i, j0] = hecho[i, j1] = True
    for q, (j, i0, i1) in enumerate(vs):
        if q not in zv:
            BV[i0 + 1:i1 + 1, j + 1] = True
            hecho[i0, j] = hecho[i1, j] = True
    for i, j in zip(*np.nonzero(rincon & ~hecho)):
        i, j = int(i), int(j)
        op = []
        # horizontal
        s = 1 if (Q[i, j + 1] and Q[i + 1, j + 1]) else -1
        n, jj = 0, j + 1 if s > 0 else j
        while Q[i, jj] and Q[i + 1, jj] and not BH[i + 1, jj]:
            n += 1
            sig = jj + s
            if BV[i, max(jj, sig)] or BV[i + 1, max(jj, sig)]:
                break
            jj = sig
        op.append((n, 0, s))
        s = 1 if (Q[i + 1, j] and Q[i + 1, j + 1]) else -1
        n, ii = 0, i + 1 if s > 0 else i
        while Q[ii, j] and Q[ii, j + 1] and not BV[ii, j + 1]:
            n += 1
            sig = ii + s
            if BH[max(ii, sig), j] or BH[max(ii, sig), j + 1]:
                break
            ii = sig
        op.append((n, 1, s))
        n, eje, s = min(op)
        if eje == 0:
            x0 = j + 1 if s > 0 else j + 1 - n
            BH[i + 1, x0:x0 + n] = True
        else:
            y0 = i + 1 if s > 0 else i + 1 - n
            BV[y0:y0 + n, j + 1] = True
    sale, X = [], Q.copy()
    for i in range(1, H + 1):
        while X[i].any():
            j = int(X[i].argmax())
            w = 1
            while X[i, j + w] and not BV[i, j + w]:
                w += 1
            h = 1
            while X[i + h, j:j + w].all() and not BH[i + h, j:j + w].any():
                h += 1
            X[i:i + h, j:j + w] = False
            sale.append((v0 + i - 1, u0 + j - 1, h, w))
    voraz = _rect_taller(M)
    return sale if len(sale) <= len(voraz) else voraz


def _todos(a):
    """Los rectángulos grandes que caben en `a` (matriz ya comprimida): (r0, r1, c0, c1)."""
    H, W = a.shape
    sale = set()
    for r0 in range(H):
        q = np.ones(W, bool)
        for r1 in range(r0, H):
            q = q & a[r1]
            if not q.any():
                break
            if r1 + 1 < H and (q & a[r1 + 1]).sum() == q.sum():       # todavía cabe hacia abajo: no es de los grandes
                continue
            b = np.flatnonzero(np.diff(np.concatenate([[0], q.view(np.int8), [0]])))
            for c0, c1 in zip(b[::2], b[1::2]):
                sale.add((r0, r1 + 1, int(c0), int(c1)))
    return list(sale)


def cubrir(R, O):
    """Cubre TODO lo marcado en R con pocos rectángulos que pueden pasar también por O (lo que queda entre dos cubitos macizos: no se ve).
    Así la tapa de un bloque con otro encima es una sola cara y no un marco de cuatro."""
    fil, col = np.nonzero(R.any(1))[0], np.nonzero(R.any(0))[0]
    if not len(fil):
        return []
    v0, v1, u0, u1 = int(fil[0]), int(fil[-1]) + 1, int(col[0]), int(col[-1]) + 1
    r, a = R[v0:v1, u0:u1], (R | O)[v0:v1, u0:u1]
    if a.all():
        return [(v0, u0, v1 - v0, u1 - u0)]
    base = partir_min(R)
    if len(base) <= 2:
        return base
    par = r.astype(np.int8) + a
    bf = np.concatenate([[0], np.flatnonzero((par[1:] != par[:-1]).any(1)) + 1, [par.shape[0]]])
    bc = np.concatenate([[0], np.flatnonzero((par[:, 1:] != par[:, :-1]).any(0)) + 1, [par.shape[1]]])
    r2, a2 = r[np.ix_(bf[:-1], bc[:-1])], a[np.ix_(bf[:-1], bc[:-1])]
    if r2.size > 6400:
        return base
    area = np.diff(bf)[:, None] * np.diff(bc)[None, :]
    cand, falta, elegidos = _todos(a2), r2.copy(), []
    while falta.any():
        S = np.zeros((falta.shape[0] + 1, falta.shape[1] + 1), int)
        S[1:, 1:] = falta.cumsum(0).cumsum(1)
        Z = np.zeros_like(S)
        Z[1:, 1:] = (falta * area).cumsum(0).cumsum(1)
        mejor = max(cand, key=lambda q: (S[q[1], q[3]] - S[q[0], q[3]] - S[q[1], q[2]] + S[q[0], q[2]], Z[q[1], q[3]] - Z[q[0], q[3]] - Z[q[1], q[2]] + Z[q[0], q[2]]))
        elegidos.append(mejor)
        falta[mejor[0]:mejor[1], mejor[2]:mejor[3]] = False
    # quita los que sobran y encoge cada uno a lo que sólo él cubre
    k = 0
    while k < len(elegidos):
        n = np.zeros(r2.shape, int)
        for j, q in enumerate(elegidos):
            if j != k:
                n[q[0]:q[1], q[2]:q[3]] += 1
        q = elegidos[k]
        solo = np.zeros(r2.shape, bool)
        solo[q[0]:q[1], q[2]:q[3]] = True
        solo &= r2 & (n == 0)
        if not solo.any():
            elegidos.pop(k)
            continue
        f, c = np.nonzero(solo.any(1))[0], np.nonzero(solo.any(0))[0]
        elegidos[k] = (int(f[0]), int(f[-1]) + 1, int(c[0]), int(c[-1]) + 1)
        k += 1
    if len(elegidos) >= len(base):
        return base
    return [(v0 + int(bf[q[0]]), u0 + int(bc[q[2]]), int(bf[q[1]] - bf[q[0]]), int(bc[q[3]] - bc[q[2]])) for q in elegidos]


_rect_taller = TA.rectangulos


def _caja(L):
    q = np.argwhere(L.m > 0)
    return q.min(0), q.max(0) + 1


def _por_nodos(L, V):
    """El doblez se calcula sólo en los nodos (los cortes y las orillas) y entre ellos se interpola: así las caras vecinas casan sin rendijas."""
    lo, hi = getattr(L, "caja", None) or _caja(L)
    k = getattr(L, "k", 1.0) / C
    esq, pesos = [V.copy()], [np.ones(len(V))]
    for e, cs in L.cortes.items():
        n = (np.array(sorted({int(lo[e]), int(hi[e])} | {int(c) for c in cs if lo[e] < c < hi[e]})) + L.origen[e]) * k
        i = np.clip(np.searchsorted(n, V[:, e] + 1e-6, "right") - 1, 0, len(n) - 2)
        t = (V[:, e] - n[i]) / (n[i + 1] - n[i])
        esq2, pesos2 = [], []
        for q, w in zip(esq, pesos):
            for j, u in ((i, 1 - t), (i + 1, t)):
                z = q.copy()
                z[:, e] = n[j]
                esq2.append(z), pesos2.append(w * u)
        esq, pesos = esq2, pesos2
    return sum(np.stack(L.dobla(*q.T), 1) * w[:, None] for q, w in zip(esq, pesos))


def lugar(m, V):
    """Lleva puntos de la rejilla del lienzo a su lugar en la pieza (cubitos), con su doblez y su giro."""
    L = m["L"]
    V = (np.asarray(V, float) + L.origen) * getattr(L, "k", 1.0)
    if getattr(L, "dobla", None) is not None:
        V = _por_nodos(L, V / C) * C
    V = V + m["en"]
    if any(m["giro"]):
        V = (V - m["art"]) @ matriz(m["giro"]).T + m["art"]
    return V


def esquinas(cara, alza=0.0, eps=0.0):
    eje, s, i, (v, u, h, w), _ = cara
    e1, e2 = [e for e in range(3) if e != eje]
    sale = []
    for fv, fu in ((0, 0), (0, 1), (1, 1), (1, 0)):
        p = [0.0] * 3
        p[eje] = i + (1 if s > 0 else 0) + s * alza
        p[e1] = v + h * fv + (eps if fv else -eps)
        p[e2] = u + w * fu + (eps if fu else -eps)
        sale.append(p)
    return sale


class ModG(Mod):
    """Como Mod, y además: parte las caras de los lienzos que se doblan (`L.cortes`), quita las caras que quedan metidas dentro de otra
    parte de la misma pieza o enterradas, y rehace las normales de lo doblado."""
    def exportar(self, carpeta):
        """Como en taller.py, pero cada plano se cubre con `cubrir` (menos caras, misma vista)."""
        carpeta = Path(carpeta)
        carpeta.mkdir(parents=True, exist_ok=True)
        cache, mallas = {}, []
        LUZ_ = {n: MATERIALES[NOMBRES[n]].luz for n in range(1, len(NOMBRES))}
        for nombre, padre, art, L, num, extra, espejo, en, giro in self.partes:
            if id(L) not in cache:
                caras, porluz, mac = L.hornear(), {}, L.m > 0
                for lado, (eje, s) in LADOS.items():
                    visible, _, col, metal, rug = caras[lado]
                    mio = visible
                    if L.cara is not None:
                        mio = mio & ((L.cara < 0) | (L.cara == IDX[lado]))
                    dos = (mac & correr(mac, eje, s)) if L.cara is None else np.zeros_like(mac)
                    for i in np.nonzero(mio.any(tuple(e for e in range(3) if e != eje)))[0]:
                        corte = [slice(None)] * 3
                        corte[eje] = i
                        corte = tuple(corte)
                        ms, vs = L.m[corte], mio[corte]
                        normal = vs.copy()
                        for k in np.unique(ms[vs]):
                            if LUZ_[int(k)]:
                                normal &= ms != k
                                for r in self._cubre(L, eje, vs & (ms == k), dos[corte]):
                                    porluz.setdefault(LUZ_[int(k)], []).append((eje, s, int(i), r, None))
                        if normal.any():
                            cs, me, ru = col[corte], metal[corte], rug[corte]
                            for r in self._cubre(L, eje, normal, dos[corte]):
                                v, u, h, w = r
                                z = np.s_[v:v + h, u:u + w]
                                porluz.setdefault(None, []).append((eje, s, int(i), r, (cs[z], me[z], ru[z])))
                cache[id(L)] = porluz
            for luz, caras_ in cache[id(L)].items():
                mallas.append(dict(nombre=nombre, padre=padre, art=art, L=L, luz=luz, caras=list(caras_), extra=extra, espejo=espejo, en=en, giro=giro))
        self._atlas(mallas)
        return self._escribir(mallas, carpeta)

    @staticmethod
    def _cubre(L, eje, R, O):
        """Los rectángulos de un plano; si el lienzo se dobla, cada casilla entre cortes se cubre por su cuenta."""
        cortes = getattr(L, "cortes", None)
        if not cortes:
            return cubrir(R, O)
        e1, e2 = [e for e in range(3) if e != eje]
        V, U = [sorted({0, n} | {c for c in cortes.get(e, ()) if 0 < c < n}) for e, n in ((e1, R.shape[0]), (e2, R.shape[1]))]
        sale = []
        for v0, v1 in zip(V, V[1:]):
            for u0, u1 in zip(U, U[1:]):
                if R[v0:v1, u0:u1].any():
                    sale += [(v0 + v, u0 + u, h, w) for v, u, h, w in cubrir(R[v0:v1, u0:u1], O[v0:v1, u0:u1])]
        return sale

    def _atlas(self, mallas):
        self._esconde(mallas)
        super()._atlas(mallas)

    def _esconde(self, mallas):
        grupos = {}
        for m in mallas:
            grupos.setdefault(m["nombre"], []).append(m)
        self.quitadas = {}
        for n, ms in grupos.items():
            solidos, vistos = [], set()
            for m in ms:
                clave = (id(m["L"]), m["en"], m["giro"], m["art"])
                if clave in vistos or m["L"].cara is not None or getattr(m["L"], "dobla", None) is not None:
                    continue
                vistos.add(clave)
                solidos.append((clave, m))
            for m in ms:
                clave = (id(m["L"]), m["en"], m["giro"], m["art"])
                if not m["caras"]:
                    continue
                pts, due = [], []
                for k, c in enumerate(m["caras"]):
                    eje, s, i, (v, u, h, w), _ = c
                    e1, e2 = [e for e in range(3) if e != eje]
                    a = np.unique(np.linspace(0.5, h - 0.5, min(h, 9)).round(2))
                    b = np.unique(np.linspace(0.5, w - 0.5, min(w, 9)).round(2))
                    P = np.zeros((len(a) * len(b), 3))
                    P[:, eje] = i + (1 if s > 0 else 0) + s * (0.15 + m["L"].alza)
                    P[:, e1], P[:, e2] = v + np.repeat(a, len(b)), u + np.tile(b, len(a))
                    pts.append(P), due.append(np.full(len(P), k))
                P, due = lugar(m, np.concatenate(pts)), np.concatenate(due)
                tapado = np.zeros(len(P), bool)
                for cl, o in solidos:
                    if cl == clave or (m["L"].cara is not None and cl[1:] == clave[1:] and tuple(o["L"].origen) == tuple(m["L"].origen) and o["L"].m.shape == m["L"].m.shape):
                        continue
                    L = o["L"]
                    X = P
                    if any(o["giro"]):
                        X = (X - o["art"]) @ matriz(o["giro"]) + o["art"]
                    X = np.floor((X - o["en"]) / getattr(L, "k", 1.0) - L.origen).astype(int)
                    ok = ((X >= 0) & (X < np.array(L.m.shape))).all(1)
                    tapado[ok] |= L.m[tuple(X[ok].T)] > 0
                if n not in SIN_SUELO:
                    tapado |= P[:, 1] < -0.3 * C
                libre = np.zeros(len(m["caras"]), bool)
                np.logical_or.at(libre, due, ~tapado)
                self.quitadas[n] = self.quitadas.get(n, 0) + int((~libre).sum())
                m["caras"] = [c for c, l in zip(m["caras"], libre) if l]
        mallas[:] = [m for m in mallas if m["caras"]]

    def _escribir(self, mallas, carpeta):
        nodos, accesos, vistas, datos, materiales, geom = [], [], [], bytearray(), [], []
        ficha = dict(ejes="Roblox: +X derecha, +Y arriba, frente −Z", escala=self.escala, piezas=[])

        def guarda(b, destino=None):
            while len(datos) % 4:
                datos.append(0)
            vistas.append(dict(buffer=0, byteOffset=len(datos), byteLength=len(b), **({"target": destino} if destino else {})))
            datos.extend(b)
            return len(vistas) - 1

        def acceso(a, tipo, comp, destino):
            v = guarda(a.tobytes(), destino)
            d = dict(bufferView=v, componentType=comp, count=len(a), type=tipo)
            if tipo == "VEC3":
                d["min"], d["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
            accesos.append(d)
            return len(accesos) - 1

        def png(a):
            b = io.BytesIO()
            Image.fromarray(a).save(b, "PNG", optimize=True)
            return b.getvalue()

        imagenes = [dict(bufferView=guarda(png(self.A)), mimeType="image/png"), dict(bufferView=guarda(png(self.B)), mimeType="image/png")]
        materiales.append(dict(name="pixel", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicRoughnessTexture=dict(index=1), metallicFactor=1, roughnessFactor=1)))
        luces, total, cuenta, grupos = {}, 0, {}, {}
        for m in mallas:
            grupos.setdefault((m["nombre"], m["luz"]), []).append(m)
        conpiel = {n for (n, luz) in grupos if not luz}
        for (nombre0, luz), ms in grupos.items():
            Vt, Nt, Ut, It, base = [], [], [], [], 0
            for m in ms:
                L, E4, U = m["L"], [], []
                for c, d in zip(m["caras"], m["donde"]):
                    E4 += esquinas(c, L.alza, 0.012)
                    _, _, _, (v, u, h, w), _ = c
                    U += [((d["x"] + w * fu) / self.W, (d["y"] + h * fv) / self.H) for fv, fu in ((0, 0), (0, 1), (1, 1), (1, 0))] if d else [(0, 0)] * 4
                E4 = np.array(E4)
                fuera = np.zeros((len(m["caras"]), 3))
                for k, c in enumerate(m["caras"]):
                    fuera[k, c[0]] = c[1]
                q0 = E4.reshape(-1, 4, 3)
                sg = np.sign((np.cross(q0[:, 2] - q0[:, 0], q0[:, 3] - q0[:, 1]) * fuera).sum(1))
                V = lugar(m, E4)
                if m["espejo"]:                                             # la otra mano: misma textura, volteada en X
                    V, sg = V * [-1, 1, 1], -sg
                q1 = V.reshape(-1, 4, 3)
                N = np.cross(q1[:, 2] - q1[:, 0], q1[:, 3] - q1[:, 1]) * sg[:, None]
                N /= np.maximum(1e-9, np.linalg.norm(N, axis=1))[:, None]
                for k, s in enumerate(sg):
                    b = base + 4 * k
                    It += [b, b + 1, b + 2, b, b + 2, b + 3] if s > 0 else [b, b + 2, b + 1, b, b + 3, b + 2]
                base += len(V)
                Vt.append(V), Nt.append(np.repeat(N, 4, 0)), Ut.append(np.array(U))
            V, N, U = np.concatenate(Vt) / self.escala, np.concatenate(Nt), np.concatenate(Ut)
            lo, hi = V.min(0), V.max(0)
            centro = (lo + hi) / 2
            giro = np.array([-1, 1, -1])
            V, N = ((V - centro) * giro).astype(np.float32), (N * giro).astype(np.float32)
            nombre, duena = nombre0, not luz
            if luz:
                if nombre not in conpiel:
                    conpiel.add(nombre)
                    duena = True
                else:
                    cuenta[nombre] = cuenta.get(nombre, 0) + 1
                    nombre += "_luz" + (str(cuenta[nombre]) if cuenta[nombre] > 1 else "")
                if luz not in luces:
                    c = [((x / 255) ** 2.2) for x in rgb(luz)]
                    materiales.append(dict(name="luz" + luz[1:], pbrMetallicRoughness=dict(baseColorFactor=c + [1], metallicFactor=0, roughnessFactor=1), emissiveFactor=c))
                    luces[luz] = len(materiales) - 1
            tri = len(It) // 3
            total += tri
            prim = dict(attributes=dict(POSITION=acceso(V, "VEC3", 5126, 34962), NORMAL=acceso(N, "VEC3", 5126, 34962)),
                        indices=acceso(np.array(It, np.uint32), "SCALAR", 5125, 34963), material=luces[luz] if luz else 0)
            if not luz:
                prim["attributes"]["TEXCOORD_0"] = acceso(U.astype(np.float32), "VEC2", 5126, 34962)
            geom.append(dict(name=nombre, primitives=[prim]))
            nodos.append(dict(name=nombre, mesh=len(geom) - 1, translation=[float(x) for x in centro * giro]))
            ficha["piezas"].append(dict(nombre=nombre, padre=("" if duena else nombre0), articulacion=[0, 0, 0],
                                        centro=[round(float(x), 4) for x in centro], tam=[round(float(x), 4) for x in hi - lo], triangulos=tri,
                                        luz=bool(luz), junta=duena, color=luz, atlas=self.W))
        ficha["triangulos"] = total
        g = dict(asset=dict(version="2.0", generator="taller"), scene=0, scenes=[dict(nodes=list(range(len(nodos))))], nodes=nodos, meshes=geom, materials=materiales,
                 textures=[dict(sampler=0, source=0), dict(sampler=0, source=1)], images=imagenes, samplers=[dict(magFilter=9728, minFilter=9728, wrapS=33071, wrapT=33071)],
                 accessors=accesos, bufferViews=vistas, buffers=[dict(byteLength=len(datos))])
        while len(datos) % 4:
            datos.append(0)
        j = json.dumps(g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        glb = struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(datos)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(datos), 0x004E4942) + bytes(datos)
        (carpeta / f"{self.nombre}.glb").write_bytes(glb)
        (carpeta / f"{self.nombre}.json").write_text(json.dumps(ficha, ensure_ascii=False, indent=1))
        Image.fromarray(self.A).save(carpeta / f"{self.nombre}_color.png")
        print(f"{self.nombre}: {len(nodos)} mallas, {total} triángulos, textura {self.W}×{self.H} (usada {self.usado:.0%}), {len(glb) // 1024} KB")
        return ficha


SIN_SUELO = ("PuenteNegro", "CaraVolcan")            # éstas sí se ven por debajo de y = 0


def hacer_g(nombre, piezas, carpeta="sal", solo=None):
    M = ModG(nombre)
    for n, f in piezas.items():
        if solo and n not in solo:
            continue
        for L, kw in f():
            if (L.m > 0).any():
                M.pieza(n, "", kw["articulacion"], L, en=kw["en"], giro=kw["giro"])
    ficha = M.exportar(carpeta)
    print(f"  área de textura: {M.area / 1024 ** 2:.0%} de 1024²; caras escondidas que no se escriben: {sum(M.quitadas.values())}")
    return ficha


# ───────────── doblar: se esculpe derecho (a lo largo de Y) y se curva al exportar ─────────────
def curva(pts, n=240):
    """Curva suave que pasa por los puntos (studs, 2D). Regresa (largo, f) con f(s) → x, y, cos, sen de su dirección (girada desde +Y)."""
    P = np.array(pts, float)
    Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]])
    sale = []
    for i in range(1, len(Q) - 2):
        t = np.linspace(0, 1, n // (len(P) - 1), endpoint=False)[:, None]
        p0, p1, p2, p3 = Q[i - 1], Q[i], Q[i + 1], Q[i + 2]
        sale.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    X = np.concatenate(sale + [P[-1:]])
    S = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(X, axis=0).T))])

    def f(s):
        s = np.asarray(s, float)
        e, q = 0.02 * S[-1], np.clip(s, 0, S[-1])
        u = s - q                                                      # lo que se pasa de las puntas sigue derecho
        x, y = np.interp(q, S, X[:, 0]), np.interp(q, S, X[:, 1])
        dx = np.interp(np.minimum(q + e, S[-1]), S, X[:, 0]) - np.interp(np.maximum(q - e, 0), S, X[:, 0])
        dy = np.interp(np.minimum(q + e, S[-1]), S, X[:, 1]) - np.interp(np.maximum(q - e, 0), S, X[:, 1])
        q = np.maximum(1e-9, np.hypot(dx, dy))
        return x + u * dx / q, y + u * dy / q, dy / q, -dx / q
    return float(S[-1]), f


def dobla(L, f, cada=2.0, eje=1, desde=0.0):
    """El lienzo sale deformado por f(x, y, z) → (x, y, z) (studs); se parte cada `cada` studs a lo largo de `eje`."""
    paso, c0 = max(1, int(round(cada * L.f))), (L.cx, L.cy, L.cz)[eje] + int(round(desde * L.f))
    return doblar(L, f, {eje: list(range(c0 % paso, L.m.shape[eje] + 1, paso))})


def doblar(L, f, cortes):
    """cortes = {eje: [lugares de la rejilla]}. Se llama cuando la forma ya está hecha."""
    L.dobla, L.cortes, L.caja = f, cortes, _caja(L)
    return L


def por_curva(L, f, cada=2.0, talla=None, tallaz=None):
    """Dobla el lienzo (derecho sobre Y) para que siga la curva f en el plano XY. talla(s) lo adelgaza."""
    def g(x, y, z):
        px, py, c, sn = f(y)
        k = 1.0 if talla is None else talla(y)
        kz = k if tallaz is None else tallaz(y)
        return px + x * k * c, py + x * k * sn, z * kz
    return dobla(L, g, cada)


def luces_de(L, alza=0.2):
    """Lienzo gemelo de luces que se dobla igual."""
    G = L.gemelo(alza)
    if getattr(L, "dobla", None) is not None:
        G.dobla, G.cortes, G.caja = L.dobla, L.cortes, L.caja
    return G


def sin_caras(L, *lados):
    """Caras que nadie ve (tapas metidas en otra parte)."""
    for lado in lados:
        L.esconder(lado, np.ones(L.m.shape, bool))
    return L


def en_(L, p, giro=(0, 0, 0)):
    """La parte con su origen puesto en p (studs) y girada ahí mismo."""
    return P4(L, p, giro, p)


# ───────────── pintura ─────────────
VAR_N = (-1.9, -1.2, -0.5, 0.1, 0.8, 1.5, 2.0)            # cuánto cambia de un sillar a otro: con la luz roja, si se parecen, desaparecen


def negra(L, alto=(6, 9), ancho=(10, 22), lados=CUATRO, grietas=2, mug=6, tapa=True, mats=NEGRA, var=VAR_N):
    """Sillares negros (violeta) pintados, con grietas: cada bloque de su tono, canto de arriba claro y junta oscura."""
    r = L.r
    for lado in lados:
        P = L.piel(lado)
        sillares(P, r, alto, ancho, mats, var=var)
        P.tono(P.mats(*mats), 0.3)
        if mug:
            T = np.zeros(P.n, np.float32)
            for k in range(mug):
                T[:, min(P.n[1] - 1, P.c0[1] + k)] = -1.0 * (1 - k / mug)
            P.tono(P.mats(*mats), T)
        for _ in range(grietas):
            grieta(P, r, int(r.integers(-P.c0[0] + 4, P.n[0] - P.c0[0] - 4)), int(r.integers(P.n[1] // 3, max(P.n[1] // 3 + 1, P.n[1] - P.c0[1] - 2))), int(r.integers(12, 30)), r.uniform(-0.5, 0.5))
    if tapa:
        sillares(L.piel("arriba"), r, 14, (12, 24), mats, fuerza=0.8, var=var)


def ceniza(L, lleno=0.5, sobre=TODOS, celda=13, lados=("arriba",), orilla=1.0, zona=None, canto=0.1):
    """Ceniza que se juntó encima: manchones gordos y limpios del color del piso, con la orilla sombreada y, de vez en cuando, un canto claro."""
    for lado in lados:
        P = L.piel(lado)
        r = L.r
        a = ruido3((*P.n, 1), celda, int(r.integers(1 << 30)))[..., 0]
        if orilla:                                                  # se junta más hacia las orillas
            q, lejos = P.ok.copy(), np.zeros(P.n, np.float32)
            for _ in range(6):
                q = ~dilata(~q)
                lejos += q
            a = a + orilla * (1 - lejos / 6) * 0.22
        a = np.repeat(np.repeat(a[::2, ::2], 2, 0), 2, 1)[:P.n[0], :P.n[1]]
        M = a > 0.92 - lleno * 0.8
        n = sum(np.roll(np.roll(M.astype(int), x, 0), y, 1) for x in (-1, 0, 1) for y in (-1, 0, 1))
        M = (n >= 5) & P.mats(*sobre)
        if zona is not None:
            M &= zona
        dentro = ~dilata(~M)
        g = gordo(r, P.n, 3)
        T = np.where(dentro, np.where(g > 0.72, 1.0, np.where(g < 0.25, -1.0, 0.0)), -1.6).astype(np.float32)
        T[M & ~dentro & (gordo(r, P.n, 5) < canto)] = 3.0
        P.mat(M, "cenizaG", T)


def polvo(L, largo=(0, 0, 0, 1, 2, 4), fuerza=1.0, sobre=TODOS, lados=CUATRO, corte=0.62):
    """Ceniza que escurre desde las repisas (como el musgo de la selva, pero del color del piso): poca, para no tapar el dibujo."""
    for lado in lados:
        escurre(L.piel(lado), L.r, largo, fuerza, corte=corte, mat="cenizaG", sobre=sobre)


def manchas(L, mat="oxido", sobre=("aceroG",), lleno=0.3, celda=8, lados=TODO5):
    for lado in lados:
        tapete(L.piel(lado), L.r, lleno, celda, mat, sobre)


def filos(L, mats=None, luz=1.0, sombra=1.1, canto=1.2, lados=CUATRO):
    ND.filos(L, lados, luz, sombra, canto, mats=mats)


def brasa_p(P, G, a, b, largo, da=0.0, db=-1.0, viva=True, sobre=None):
    """Grieta con brasa: pintada de lava y, si `viva`, encendida (malla de luz). (a, b) en studs."""
    f = P.L.f
    M = grieta(P, P.L.r, a * f, b * f, largo, da, db, -3.2)
    if sobre:
        M = M & P.mats(*sobre)
    P.mat(M, "lavaG", 1.0)
    if viva and G is not None:
        P.luz(G, M, "brasaG", surco=0)
    return M


SIGNOS = [GLIFOS7[0], None, GLIFOS7[2], letras(".#####.\n#.....#\n#.###.#\n#.#.#.#\n#.#.#.#\n#.#.#.#\n#.#.#.#"),
          letras("...#...\n.......\n..###..\n.......\n.#####.\n.......\n#######")]     # cuadros, espiral, rombo, puerta y barritas: nada que haga cruces
FILA = (0, 4, 2, 3)                 # para poner signos EN FILA: sin la espiral. La espiral sólo va suelta, una por cara: en fila parece greca de ganchos.


def runas(P, G, centros, k=2, vivos=(), sobre=None, tipos=None):
    """Runas: casi todas apagadas (verde azul pintado), unas pocas encendidas. centros en studs. Sin `tipos`, los de FILA."""
    f = P.L.f
    for i, (a, b) in enumerate(centros):
        t = (tipos or FILA)[i % len(tipos or FILA)]
        D = s_espiral(7, 1, i % 4) if SIGNOS[t] is None else SIGNOS[t]
        D = np.kron(D, np.ones((k, k), bool)).astype(bool)
        M = pon_s(P, D, a * f, b * f)
        if sobre:
            M &= P.mats(*sobre)
        S = np.zeros_like(M)
        S[:, :-1] = M[:, 1:]
        P.tono(S & ~M, -1.6)
        if i in vivos:
            P.luz(G, M, "turqG", surco=0)
        P.mat(M, "runaG", 1.0 if i in vivos else -0.5)


def cenefa(P, b, a0, a1, dt=-2.0, mats=NEGRA):
    """Cenefa PINTADA de dientes lisos, 5 de alto, desde la altura b y de a0 a a1 (cubitos): rayita abajo, rayita arriba y en medio cuadritos llenos de 3×3 separados por 3.
    En lugar de `greca` (ruinas.py), que dibuja ganchos en fila: aquí nada de ganchos ni meandros. La piedra se empareja debajo, para que el dibujo se lea limpio."""
    a0, a1 = int(a0), int(a1)
    F = P.rect(a0, b, a1, b + 5) & P.mats(*mats)
    if not F.any():
        return F
    i = P.idx(F)
    P.L.t[i] = P.L.t[i].mean() + (P.L.t[i] - P.L.t[i].mean()) * 0.3
    k = (a1 - a0 - 1) // 6                                           # cuántos cuadritos caben, centrados
    M = P.rect(a0, b, a1, b + 1) | P.rect(a0, b + 4, a1, b + 5)
    x = a0 + (a1 - a0 - (6 * k - 3)) // 2
    for i in range(k):
        M |= P.rect(x + 6 * i, b + 1, x + 6 * i + 3, b + 4)
    P.tono(M & P.mats(*mats), dt)
    return M


def dibujo(P, D, a, b, mat=None, tono=0.0, dt=None, sobre=None, k=1):
    """Pega un dibujo de letras centrado en (a, b) studs: lo pinta de `mat` o le cambia el tono."""
    D = np.kron(D, np.ones((k, k), bool)).astype(bool)
    M = pon_s(P, D, a * P.L.f, b * P.L.f)
    if sobre:
        M &= P.mats(*sobre)
    if mat:
        P.mat(M, mat, tono)
    if dt is not None:
        P.tono(M, dt)
    return M


def bandas(P, mats, paso=1.0, dt=-1.8, vertical=False, luz=0.8):
    """Rayas parejas pintadas (vueltas de cuero, duelas, anillos)."""
    a, b = AB(P)
    q = np.floor((a if vertical else b) / paso * 2)
    M = (q % 2 == 0) & (np.floor(((a if vertical else b) * P.L.f)) % max(1, int(paso * P.L.f)) == 0)
    P.tono(M & P.mats(*mats), dt)
    return M


def pie_roto(sem, rx, rz, n=8, hmax=2.0, en=(0, 0, 0)):
    """Losas levantadas y tierra partida alrededor de donde se clavó algo (hasta `hmax` de alto)."""
    L = Zs(2 * rx, hmax + 0.25, 2 * rz, sem, m=0.25)
    r = L.r
    for i in range(n):
        a = 2 * math.pi * (i + r.uniform(-0.3, 0.3)) / n
        d = r.uniform(0.35, 0.78)
        cx, cz = math.cos(a) * rx * d, math.sin(a) * rz * d
        w, dd = r.uniform(1.2, 2.6), r.uniform(1.2, 2.4)
        h = max(0.5, hmax * (1.15 - d * 1.1) + r.uniform(-0.2, 0.3))
        h = min(hmax, round(h * 2) / 2)
        L.B(cx - w, 0, cz - dd, cx + w, h, cz + dd, "basaltoG", float(r.uniform(-0.6, 0.6)))
        if r.random() < 0.6:
            L.B(cx - w * 0.5, h, cz - dd * 0.6, cx + w * 0.4, min(hmax, h + 0.5), cz + dd * 0.5, "basaltoG", 0.6)
    negra(L, (4, 7), (6, 12), grietas=0, mug=3)
    ceniza(L, 0.7)
    filos(L, lados=TODO5)
    L.sin_piso()
    return P4(L, en)


def tira(L, x0, x1, y0, y1, z0, z1, mat="telaG", jir=3, sem=0):
    """Jirón de tela que cuelga: caja delgada con la orilla de abajo rasgada en dientes."""
    r = np.random.default_rng(sem + 5)
    L.B(x0, y0, z0, x1, y1, z1, mat, 0.0)
    w = (x1 - x0) / jir
    for i in range(jir):
        c = float(r.uniform(0, (y1 - y0) * 0.35))
        if c > 0.2:
            L.Q(x0 + i * w, y0, z0 - 1, x0 + (i + 1) * w, y0 + round(c * 4) / 4, z1 + 1)


def pinta_tela(L, mat="telaG", orla="oroViejoH"):
    """Pliegues verticales pintados y manchas de hollín."""
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        M = P.mats(mat)
        g = np.floor(a * 2 + np.floor(b / 3)) % 5
        P.tono(M & (g == 0), -1.5), P.tono(M & (g == 1), 0.9), P.tono(M & (g == 3), -0.6)
        h = ruido3((*P.n, 1), 7, 31)[..., 0]
        P.tono(M & (h > 0.62), -1.6)


# ═════════════ LA PUERTA ROJA ═════════════
def _colmillo(L, s, cx, rx, ry, fin, r0, r1, rota):
    """Colmillo en bandas de 1.5 de alto que siguen un cuarto de óvalo. s = lado. Regresa [(y0, y1, x0, x1, rz)]."""
    ph = np.linspace(0, math.radians(fin), 400)
    xs, ys = cx + rx * np.cos(ph), 4 + ry * np.sin(ph)
    rs = r0 + (r1 - r0) * ph / ph[-1]
    bandas_, y0 = [], 4.0
    while y0 < ys[-1] + 0.01:
        sel = (ys >= y0 - 1e-6) & (ys < y0 + 1.5)
        if sel.any():
            r = float(rs[sel].mean())
            r = round(r * 4) / 4
            xa, xb = round(float(xs[sel].min()) * 2) / 2 - r, round(float(xs[sel].max()) * 2) / 2 + r
            ya, yb = y0, y0 + 1.5
            if rs[sel].min() < r0 * 0.75 and (xb - xa) > 2.6 * r:      # ya va casi acostado: banda más delgada
                ya, yb = float(ys[sel].min()) - r * 0.2, float(ys[sel].max()) + r * 0.9
            bandas_.append((ya, yb, xa, xb, r * 0.9))
        y0 += 1.5
    for i, (ya, yb, xa, xb, rz) in enumerate(bandas_):
        a, b = sorted((s * xa, s * xb))
        L.B(a, ya, -rz, b, yb, rz, "hueso", -0.4 + 0.9 * i / len(bandas_))
    if rota:                                                         # la punta quebrada: corte chato y una astilla
        ya, yb, xa, xb, rz = bandas_[-1]
        a, b = sorted((s * xa, s * (xa + 1.2)))
        L.Q(a, ya - 1, -3, b, yb + 2, 3)
    return bandas_


LLAMA = letras("""
....#....
....##...
...###...
..####.#.
.#####.#.
.######..
#######.#
###.#####
###..####
.##...##.
..#####..
""")


def puerta_roja():
    """Dos colmillos de bestia sobre basas de sillares negros (42 × 33 × 9). Paso libre 24 × 17. Los braseros van con carbones y sin llama (la pone el juego)."""
    L = Zs(42, 34, 9, 401)
    G = L.gemelo(0.2)
    r = L.r
    # la tela roja (antes que los colmillos: la tapan donde se enciman)
    tira(L, -11, -5, 18.5, 30, -0.25, 0.25, jir=5, sem=3)
    L.Q(-7.5, 18, -1, -6.5, 23, 1), L.Q(-11.5, 18, -1, -10, 21.5, 1)
    izq = _colmillo(L, -1, 0.5, 17, 28.5, 87, 3.4, 1.1, True)
    der = _colmillo(L, 1, 0.5, 17, 25.5, 84, 3.4, 0.7, False)
    # argollas de bronce
    for s, bs, cuales in ((-1, izq, (3, 9, 14)), (1, der, (2, 7, 12))):
        for i in cuales:
            ya, yb, xa, xb, rz = bs[min(i, len(bs) - 1)]
            a, b = sorted((s * (xa - 0.5), s * (xb + 0.5)))
            L.B(a, ya + 0.25, -rz - 0.5, b, yb - 0.25, rz + 0.5, "bronceG", 0.3)
    # basas: zócalo, cuerpo y collar por donde sale el colmillo
    for s in (-1, 1):
        a, b = sorted((s * 12, s * 21))
        L.B(a, 0, -4.5, b, 2, 4.5, "basaltoG", -0.4)
        a, b = sorted((s * 12.5, s * 20.5))
        L.B(a, 2, -4, b, 4.5, 4, "basaltoG", 0.0)
        a, b = sorted((s * 13.5, s * 21))
        L.B(a, 4.5, -3.75, b, 5.5, 3.75, "oroViejoH", -0.5)
    L.Q(-21.5, 0, -5, -19.5, 1.5, -3), L.Q(19, 2, 2.5, 21.5, 4.5, 5), L.Q(12, 0, 3, 13.5, 2, 5)
    # cadenas rotas
    cadena(L, L.q(-13.5), 0, L.q(17.5), L.q(26), 2, "hierro", 5)
    cadena(L, L.q(9), 0, L.q(19), L.q(27.5), 2, "hierro", 5)
    cadena(L, L.q(4.5), 0, L.q(23.5), L.q(28.5), 2, "hierro", 5)
    negra(L, (6, 9), (10, 20), grietas=1)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        s = 1 if lado == "frente" else -1
        a, b = AB(P)
        H = P.mats("hueso")
        g = ruido3((*P.n, 1), (3, 14, 1), 11)[..., 0]                # vetas del marfil y manchas de hollín
        P.tono(H & (g > 0.6), -1.3), P.tono(H & (g < 0.25), 0.7)
        P.tono(H & (b < 9), -1.5), P.tono(H & (b < 6.5), -1.2)
        dibujo(P, LLAMA, -8 * s, 25, "oroViejoH", 1.0, sobre=("telaG",), k=2)
        P.tono(P.mats("telaG") & (np.abs(a + 8 * s) > 2.6) & (np.floor(b * 2) % 9 == 0), -1.6)
        runas(P, G, [(-16.5 * s, 3.2), (16.5 * s, 3.2)], 1, vivos=(0,) if lado == "frente" else (1,), sobre=NEGRA, tipos=(1, 2))
        cenefa(P, 1, -84, -48, -1.8), cenefa(P, 1, 48, 84, -1.8)
        brasa_p(P, G, -14 * s, 2.2, 12, 0.6, -0.4, viva=(lado == "frente"), sobre=NEGRA)
    pinta_tela(L)
    ceniza(L, 0.55)
    polvo(L, sobre=NEGRA + ("hueso",))
    filos(L, lados=CUATRO)
    vasos = []                                                       # cuatro braseros de 3.5 × 1.5 × 1: dos al frente y dos atrás (se ven por los dos lados)
    for sem, s, zf in ((406, -1, -1), (407, 1, -1), (407, -1, 1), (406, 1, 1)):
        vasos += brasero(sem, (s * 16.75, 4.5, zf * 4.0), 3.5, 1.0, 1.5, pie=False, giro=(0, 0 if zf < 0 else 180, 0), lado=3, brasas=(3, 2))
    return pieza(*vasos, P_(L.sin_piso()), P_(G))


# ═════════════ LA ESPADA CLAVADA ═════════════
LEON_OJOS = [(-2.1, -0.9), (0.9, 2.1)]


def _cabeza_leon(L, y, s=1.0, mat="oroViejoH"):
    """Pomo: cabeza de león mirando a −Z. y = base."""
    L.B(-2, y - 1, -1.8, 2, y, 1.8, "bronceG", -0.4)
    L.B(-2.8, y, -2.2, 2.8, y + 4.5, 2.2, mat, 0.0)
    L.B(-3.5, y + 0.5, -1.2, -2.8, y + 4, 2.2, mat, -0.8), L.B(2.8, y + 0.5, -1.2, 3.5, y + 4, 2.2, mat, -0.8)      # melena
    L.B(-2.2, y + 4.5, -0.5, 2.2, y + 5.25, 2.2, mat, -0.8)
    L.B(-3, y + 4, -1.5, -1.75, y + 5.75, 0, mat, 0.5), L.B(1.75, y + 4, -1.5, 3, y + 5.75, 0, mat, 0.5)            # orejas
    L.B(-1.5, y + 0.25, -3, 1.5, y + 2.5, -2.2, mat, 0.6)                                                            # hocico
    L.B(-0.75, y + 1.75, -3.25, 0.75, y + 2.5, -3, "bronceG", -1.5)                                                  # nariz
    L.B(-2.5, y + 3.25, -2.5, 2.5, y + 4, -2.2, mat, 0.9)                                                            # ceño


def _pinta_leon(L, G, y):
    P = L.piel("frente")
    P.luz(G, RR(P, -2.1, y + 2.6, -0.9, y + 3.2) | RR(P, 0.9, y + 2.6, 2.1, y + 3.2), "turqG", surco=-2.5)
    P.tono(RR(P, -1.25, y + 0.5, 1.25, y + 1.0), -3.0)                # boca
    P.tono(RR(P, -0.25, y + 1.0, 0.25, y + 1.75), -2.0)
    for lado in ("der", "izq", "atras"):
        Q = L.piel(lado)
        a, b = AB(Q)
        Q.tono(Q.mats("oroViejoH") & (b > y) & (np.floor(a * 2 + b) % 3 == 0), -1.4)                                 # mechones


def _hoja_espada(L, y0, y1, w=4.0):
    """Hoja a lo largo de Y: 8 de ancho × 2.4 de grueso, lomo gordo y filos delgados."""
    L.B(-w, y0, -0.75, w, y1, 0.75, "aceroG", 0.4)
    L.B(-w + 1.25, y0, -1.25, w - 1.25, y1, 1.25, "aceroG", 0.0)


def _pinta_hoja(L, G, y0, y1, runas_y, vivos, lados=("frente", "atras")):
    for lado in lados:
        P = L.piel(lado)
        a, b = AB(P)
        A = P.mats("aceroG") & (b < y1)
        P.tono(A & (np.abs(a) < 1.0) & (b > y0) & (b < y1 - 2), -2.2)             # el canal
        P.tono(A & (np.abs(a) < 1.25) & (np.abs(a) >= 1.0) & (b > y0), 1.2)
        P.tono(A & (np.abs(a) > 3.5), 1.6)                                           # el filo, claro
        g = ruido3((*P.n, 1), (2, 16, 1), 5 + (lado == "atras"))[..., 0]
        P.tono(A & (g > 0.66) & (np.abs(a) >= 1.25), -1.0)                           # rayones a lo largo
        runas(P, G, [(0, y) for y in runas_y], 2, vivos=vivos if lado == "frente" else (), sobre=("aceroG",))


def espada_gigante():
    """Espada clavada de punta, inclinada 14° hacia +X. Se esculpe derecha (eje Y) y se gira al exportar."""
    L = Zs(18, 58, 7, 411, bajo=3)
    G = L.gemelo(0.2)
    _hoja_espada(L, -3, 37)
    for x0, y0, x1, y1 in ((-4.5, 12, -3.2, 14.5), (3, 22, 4.5, 23.5), (-4.5, 27, -3.5, 28), (3.25, 6, 4.5, 9), (-4.5, 31.5, -3.25, 33), (2.75, 14, 4.5, 15)):
        L.Q(x0, y0, -2, x1, y1, 2)                                                   # mordidas del filo
    # la guarda: dos alas disparejas que suben hacia el mango (una V abierta, nunca una barra)
    L.B(-3.25, 36.5, -1.75, 3.25, 39.5, 1.75, "oroViejoH", -0.3)
    L.B(-5.5, 37.5, -1.5, -3, 40.5, 1.5, "bronceG", 0.2), L.B(-7, 39.5, -1.25, -5, 42.5, 1.25, "bronceG", 0.5), L.B(-8, 42, -1, -6.5, 45, 1, "oroViejoH", 0.3)
    L.B(3, 37.5, -1.5, 5.5, 40, 1.5, "bronceG", 0.2), L.B(5, 39, -1.25, 6.75, 41.5, 1.25, "bronceG", -0.2)
    L.Q(6, 41, -2, 7, 42, 0)
    L.B(-1.25, 39.5, -1.25, 1.25, 50, 1.25, "cueroG", 0.0)                           # mango
    L.B(-1.5, 44, -1.5, 1.5, 46, 1.5, "telaG", 0.3)                                  # el amarre de la tela
    _cabeza_leon(L, 51)
    _pinta_hoja(L, G, 3, 37, (8, 13, 18, 23, 28, 33), (2, 4))
    for lado in CUATRO:
        P = L.piel(lado)
        bandas(P, ("cueroG",), 1.0, -2.0)
        a, b = AB(P)
        P.tono(P.mats("bronceG", "oroViejoH") & (b > 36) & (b < 46) & (np.floor(b * 2) % 4 == 0), -1.3)
    _pinta_leon(L, G, 51)
    Pf = L.piel("frente")
    dibujo(Pf, s_rombo(3, 1), 0, 38, dt=-2.5, sobre=("oroViejoH",))
    manchas(L, "oxido", ("aceroG",), 0.34, 9, CUATRO)
    ceniza(L, 0.5)
    filos(L)
    # jirones de tela roja que cuelgan derechos (lienzo aparte, sin girar)
    T = Zs(8, 16, 4, 412, m=0.25)
    tira(T, -1.75, -0.5, 1, 11, -1.75, -1.5, jir=2, sem=1), tira(T, 0.75, 2, 4, 13, 1.5, 1.75, jir=2, sem=2), tira(T, -3, -2.25, 5, 12, -0.25, 0.5, jir=1, sem=3)
    pinta_tela(T)
    x0 = -5.0
    en, giro, art = (x0, 0, 0), (0, 0, -14), (x0, 0, 0)
    return pieza(P4(L, en, giro, art), P4(G, en, giro, art), P4(T, (x0 + 11.2, 31.5, 0)), pie_roto(413, 9, 4.5, 9, 2.0, (x0 + 0.5, 0, 0)))


# ═════════════ LA LANZA ═════════════
def lanza_gigante():
    """Lanza clavada por la punta, inclinada 16° hacia −X; arriba el regatón de oro y un pendón rojo rasgado."""
    L = Zs(8, 55, 4, 421, bajo=3)
    G = L.gemelo(0.2)
    t = math.tan(math.radians(16))
    L.B(-3, -3, -0.5, 3, 2.5, 0.5, "aceroG", 0.3), L.B(-2, 2.5, -0.5, 2, 4, 0.5, "aceroG", 0.6)                   # los hombros de la moharra
    L.B(-1.6, 0, -1.6, 1.6, 5, 1.6, "bronceG", -0.2), L.B(-1.9, 5, -1.9, 1.9, 6, 1.9, "oroViejoH", -0.3)           # el cubo
    L.B(-1, 6, -1, 1, 48, 1, "tronco", -0.5)                                                                       # asta
    for y in (12, 20, 28, 36.5, 46):
        L.B(-1.35, y, -1.35, 1.35, y + 1.25, 1.35, "bronceG", 0.3)
    L.B(-1.5, 48, -1.5, 1.5, 50.5, 1.5, "oroViejoH", 0.0), L.B(-1, 50.5, -1, 1, 52.5, 1, "oroViejoH", 0.5), L.B(-0.5, 52.5, -0.5, 0.5, 54.25, 0.5, "oroViejoH", 1.2)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        Tm = P.mats("tronco")
        P.tono(Tm & (np.floor(a * 4) % 3 == 0), -1.2)
        P.tono(P.mats("oroViejoH") & (np.floor(b * 4) % 5 == 0), -1.4)
    runas(L.piel("frente"), G, [(0, 2.4)], 1, vivos=(0,), sobre=("bronceG",), tipos=(2,))
    manchas(L, "oxido", ("aceroG", "bronceG"), 0.3, 7, CUATRO)
    filos(L)
    x0 = 7.0
    # el pendón: tela grande amarrada al asta que ondea hacia +X y acaba en tres puntas rasgadas de distinto largo
    W, H = 12.75, 16.0
    T = Zs(2 * W, 0.25, 0.5, 422, bajo=H, m=0.25)                     # x local = a lo largo del vuelo; y local = hacia abajo del amarre
    T.B(0, -H, 0, W, 0, 0.25, "telaG", 0.0)
    cola = ((0.0, 5.75, 12.75), (5.75, 10.75, 9.25), (10.75, H, 11.25))   # cada punta: de dónde a dónde baja y hasta dónde llega
    for y0, y1, w in cola:
        T.Q(w, -y1, -1, W + 1, -y0, 1)
    T.Q(6.5, -5.95, -1, W + 1, -5.5, 1), T.Q(6.5, -10.95, -1, W + 1, -10.5, 1)      # las rasgaduras
    T.Q(1.75, -12.25, -1, 3.0, -10.5, 1), T.Q(2.5, -11.0, -1, 4.0, -10.0, 1), T.Q(7.0, -14.25, -1, 7.75, -12.75, 1)   # quemones
    T.Q(0.0, -H, -1, 1.75, -H + 1.25, 1), T.Q(3.5, -H, -1, 5.0, -H + 0.75, 1), T.Q(8.0, -0.75, -1, 9.0, 1, 1)
    onda = lambda x: 1.35 * np.sin(x * 0.72 + 0.4) * np.minimum(1, x / 4)
    for lado in ("frente", "atras"):
        P = T.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        R_ = P.mats("telaG")
        luz = np.cos(a * 0.72 + 0.4) * (1 if lado == "frente" else -1)                      # claro donde el pliegue mira a la luz
        P.tono(R_, (np.round(luz * 2) * 0.8).astype(np.float32))
        P.tono(R_ & (np.floor(a * 4 + b * 0.6) % 6 == 0), -0.8)
        P.tono(R_ & (b < -H + 2.0 + gordo(T.r, P.n, 4) * 2), -1.6)                          # abajo, chamuscado
        P.mat(R_ & (b > -1.75) & (b < -0.75), "oroViejoH", 0.0), P.tono(R_ & (b >= -0.75), -0.6)
        dibujo(P, s_rombo(7, 2), 4.25, -5.6, "oroViejoH", 0.5, sobre=("telaG",), k=2)
    filos(T, lados=("frente", "atras"))
    t = math.tan(math.radians(16))
    y0 = 44.5                                                          # a qué altura se amarra

    def vuela(x, y, z):
        u = np.clip(x / W, 0, 1)
        yy = y.copy()
        for c0, c1, w in cola:                                         # cada punta se va cerrando desde donde empieza la rasgadura
            m, q = (y <= -c0 + 0.05) & (y >= -c1 - 0.05), np.clip((x - 6.5) / (w - 6.5), 0, 1)
            yy = np.where(m, -(c0 + c1) / 2 + (y + (c0 + c1) / 2) * (1 - 0.9 * q ** 1.3), yy)
        yy = yy - 3.0 * u ** 1.6 * (1 - 0.35 * np.clip(-y / H, 0, 1))
        return x0 - (y0 + y) * t + 0.7 + x * (1 - 0.06 * np.clip(-y / H, 0, 1)), y0 + yy, z + onda(x) * (1 + 0.25 * y / H)
    doblar(T, vuela, {0: [T.cx + L_q(T, v) for v in (2.2, 4.4, 6.5, 8.0, 9.25, 11.25)]})
    sin_caras(T, "izq")
    en, giro, art = (x0, 0, 0), (0, 0, 16), (x0, 0, 0)
    return pieza(P4(L, en, giro, art), P4(G, en, giro, art), P4(T), *losas_rotas(423, [(x0 - 0.5, -2.8, 5.0, 3.0, 1.5, 20, 6, 4), (x0 + 2.6, -0.4, 2.6, 4.0, 1.2, 4, 14, -18), (x0 + 0.6, 2.7, 4.6, 3.0, 1.6, -20, -8, -5),
                                                                                        (x0 - 3.0, 0.8, 2.6, 4.2, 1.4, -4, 10, 18)]))


# ═════════════ EL YELMO ═════════════
def cuerno(sem, pts, r0, r1, corta=None, mat="hueso", cada=2.0, anillos=1.5):
    """Cuerno grueso que sigue la curva `pts` (plano XY) y se afila de r0 a r1 (medio ancho, studs). corta = a qué parte del largo se quebró."""
    largo, f = curva(pts)
    h = largo * (corta or 1.0)
    L = Zs(2 * r0 + 0.5, h + 0.25, 2 * r0 + 0.5, sem, m=0.25)
    L.B(-r0, 0, -r0, r0, h, r0, mat, 0.0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        H = P.mats(mat)
        P.tono(H, np.broadcast_to(np.interp(b, [0, largo * 0.35, largo], [-2.6, -0.6, 1.0]), P.n).astype(np.float32))
        P.tono(H & (np.floor(b * 4) % int(anillos * 4) == 0) & (b < largo * 0.62), -1.5)                       # anillos de crecer
        P.tono(H & (np.floor(b * 4) % int(anillos * 4) == 1) & (b < largo * 0.62), 0.7)
        g = ruido3((*P.n, 1), (2, 12, 1), sem)[..., 0]
        P.tono(H & (g > 0.68), -0.9)
    T = L.piel("arriba")
    a, b = AB(T)
    T.tono(T.mats(mat), 1.0 if corta else 0.5)
    if corta:
        T.tono(T.mats(mat) & (np.abs(a) < r0 - 0.5) & (np.abs(b) < r0 - 0.5), -3.0), T.tono(T.mats(mat) & (np.abs(a) < r0 - 1.0) & (np.abs(b) < r0 - 1.0), -1.6)
    filos(L, (mat,), 0.6, 0.6, 0.4)
    por_curva(L, f, cada, lambda q: np.interp(q, [0, largo], [1.0, r1 / r0]))
    if corta:                                                        # la quebradura: en bisel (sin cortes tan cerca que el bisel los cruce)
        L.cortes = {1: [c for c in L.cortes[1] if c <= L.cy + L_q(L, h - 2.0)]}
        g = L.dobla
        L.dobla = lambda x, y, z: g(x, y + np.where(y > h - 0.1, 0.55 * x - 0.3 * z, 0), z)
    return sin_caras(L, "abajo")


def yelmo_gigante():
    """Yelmo medio enterrado por el que se camina (28 × 26 × 33): concha redonda de láminas de bronce doblada al exportar, cincho de oro con dos cuernos
    (uno quebrado), cara con ceño, nasal y carrilleras, y crin roja de la frente a la nuca. Túnel a lo largo de Z: 14 × 11 por dentro, bocas de 10 × 10."""
    Bz, O = "bronceG", "oroViejoH"
    partes = []
    # ── el arco (de frente) y el perfil (de lado): la frente casi derecha, lo más alto en medio y la nuca que baja
    mitad = [(-8.9, -0.6), (-9.3, 4.5), (-9.2, 9.5), (-8.1, 14.2), (-4.9, 18.0)]
    S, f = curva(mitad + [(0, 19.4)] + [(-x, y) for x, y in mitad[::-1]])
    h = S / 2
    ZZ = [-15.0, -11.0, -5.5, -0.5, 4.25, 9.0, 13.0, 16.25]
    SY = [0.92, 0.965, 1.0, 1.0, 0.965, 0.885, 0.775, 0.665]
    SX = [0.96, 0.985, 1.0, 1.0, 0.99, 0.965, 0.925, 0.875]

    def en_arco(y):                                                    # a qué largo del arco queda la altura y (lado −X; antes de encoger)
        s_ = np.linspace(0, h, 600)
        return float(np.interp(y, f(s_)[1], s_)) - h
    c1, c2 = en_arco(4.75), en_arco(9.5)
    XX = [c1] + list(np.linspace(c2, -c2, 8)) + [-c1]
    hx, hz = XX[2], ZZ[4]                                              # la abolladura con su agujero (lado −X, atrás del cuerno quebrado)
    d2x, d2z = XX[7], ZZ[1]                                            # otra, sin agujero

    def concha(x, y, z):
        px, py, c, sn = f(x + h)
        d = 2.0 * np.exp(-(((x - hx) / 2.0) ** 2 + ((z - hz) / 2.4) ** 2)) + 1.1 * np.exp(-(((x - d2x) / 2.0) ** 2 + ((z - d2z) / 2.0) ** 2)) - y
        return (px + c * d) * np.interp(z, ZZ, SX), (py + sn * d) * np.interp(z, ZZ, SY), z

    def nodos(L, xs, zs):
        return {0: [L.q(v) + L.cx for v in xs], 2: [L.q(v) + L.cz for v in zs]}

    def hoyo(L):
        L.Q(hx - 2.25, -2, hz - 1.5, hx + 1.75, 2, hz + 1.5), L.Q(hx - 1.25, -2, hz - 2.5, hx + 1.0, 2, hz + 2.25), L.Q(hx + 1.0, -2, hz - 0.75, hx + 2.5, 2, hz + 1.0)
    # ── la concha: lámina plana (x = a lo largo del arco, y = hacia afuera, z = a lo largo del yelmo) que se dobla
    L = Zs(S + 0.5, 1.25, 33, 431, m=0.25)
    L.B(-h, 0, -15.0, h, 0.5, 16.25, Bz, -0.3)
    L.B(-h, 0, -5.5, h, 1.0, -0.5, O, -0.4)                            # el cincho de oro donde van los cuernos
    L.B(-h, 0, -15.0, h, 0.5, -13.75, O, -0.2)                         # la orilla de la cara
    hoyo(L)
    r, x = np.random.default_rng(77), -h                               # atrás está reventado: orilla en dientes
    while x < h:
        w = float(r.uniform(4.0, 7.5))
        L.Q(x, -1, 16.25 - float(r.choice([0, 0.75, 1.5, 2.5])), x + w, 2, 17)
        x += w
    doblar(L, concha, nodos(L, XX, ZZ[1:-1]))
    # ── el forro: lo que se ve por dentro, con menos caras
    F = Zs(S + 0.5, 0.25, 33, 432, bajo=0.25, m=0.25)
    F.B(-h, -0.25, -14.75, h, 0, 13.0, Bz, -1.0)
    hoyo(F)
    doblar(F, concha, nodos(F, XX, [-5.5, 4.25, 9.0]))
    G = luces_de(F, 0.25)
    for Lz_, lado in ((L, "arriba"), (L, "abajo"), (F, "abajo")):
        P = Lz_.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        B, A = P.mats(Bz), np.abs(a)
        fuera = lado == "arriba"
        P.tono(B, np.interp(A, [0, h * 0.55, h], [0.6, -0.3, -1.9] if fuera else [-0.2, -0.6, -1.6]).astype(np.float32))                 # claro arriba, oscuro abajo
        for z in (-11.0, -5.5, -0.5, 4.25, 9.0, 13.0):                   # juntas de las láminas y remaches a los dos lados
            P.tono((b > z - 0.25) & (b <= z), -2.4), P.tono((b > z) & (b <= z + 0.25) & B, 1.1)
            rr = (np.floor(a * 4) % 9 == 0) & ((np.abs(b - z - 0.85) < 0.13) | (np.abs(b - z + 0.85) < 0.13)) & B
            P.tono(rr, 2.6)
            P.tono(np.roll(rr, 1, 0) & B, -1.5)
        P.tono(B & (np.floor((a + np.floor(b / 4.75) * 2.7) * 4) % 38 == 0), -1.6)                                                # juntas a lo largo
        if fuera:
            Oo = P.mats(O)
            for i in range(-int(h * 2 / 3), int(h * 2 / 3)):                # la cenefa del cincho: dos rayitas y cuadritos llenos (sin ganchos)
                Q = P.pon(letras("######\n......\n.###..\n.###..\n.###..\n......\n######"), i * 6 + 3, -3 * C)
                P.tono(Q & Oo & (b > -6), -2.0)
            P.tono(Oo & ((np.abs(b + 5.1) < 0.2) | (np.abs(b + 0.9) < 0.2)), 1.2)
            P.tono(Oo & (b < -13) & (np.floor(a * 4) % 6 == 0), -1.8)
    manchas(L, "cardenillo", (Bz,), 0.2, 16, ("arriba",)), manchas(L, "oxido", (Bz,), 0.14, 9, ("arriba",)), manchas(F, "oxido", (Bz,), 0.14, 9, ("abajo",))
    P = L.piel("arriba")
    a, b = AB(P)
    ceniza(L, 0.42, celda=17, orilla=0, zona=np.broadcast_to(np.abs(a) < 9, P.n) & np.broadcast_to(np.abs(a) > 1.0, P.n))
    P = F.piel("abajo")                                                # brasas pegadas al techo por dentro
    for z, x, l, da in ((-10, 3, 24, 0.6), (-2, -4, 30, -0.7), (5, 4, 26, 0.5), (10, -3, 18, 0.8), (0, 10, 14, 0.2)):
        M = dilata(grieta(P, F.r, x * C, z * C, l, da, 0.6, -1.5))
        P.mat(M, "lavaG", 0.0)
    a, b = AB(P)
    for x, z, w, d in ((2.5, -10.5, 1.5, 0.75), (4.5, -8.5, 0.75, 1.5), (-4.5, -2.0, 1.75, 0.75), (-6.5, 0.0, 0.75, 1.25), (4.0, 5.0, 1.25, 1.0), (6.0, 7.0, 0.75, 0.75), (-2.5, 10.0, 1.5, 0.75), (10.0, 0.5, 1.0, 0.75),
                       (-1.0, -5.5, 0.75, 0.75), (1.0, 2.0, 0.75, 0.75)):
        M = RR(P, x - w / 2, z - d / 2, x + w / 2, z + d / 2)
        P.mat(dilata(M) & ~M, "lavaG", -1.0)
        P.luz(G, M, "brasaG", surco=0)
    sin_caras(F, "arriba", "der", "izq", "frente", "atras")
    L.esconder("abajo", np.broadcast_to((np.arange(L.m.shape[2]) < L.cz + 13 * C)[None, None, :], L.m.shape))
    partes += [P4(L), P4(F), P4(G)]
    # ── la cara: un marco del mismo arco que deja libres la boca y los ojos, con carrilleras salidas
    K = Zs(S + 0.5, 0.25, 33, 433, bajo=3.5, m=0.25)
    K.B(-h, -3.25, -14.75, h, 0, -13.75, Bz, -0.6)
    e0, e1 = en_arco(10.4 / 0.92), en_arco(15.6)
    for sg in (-1, 1):
        x0, x1 = sorted((sg * e0, sg * e1))
        K.Q(x0, -9, -20, x1, -1.0, 0)                                    # el hueco del ojo
        x0, x1 = sorted((-sg * h, sg * (e0 - 0.25)))
        K.B(x0, -3.25, -15.5, x1, -0.25, -14.75, Bz, 0.4)                # la carrillera, con su orilla de oro del lado de la boca
        K.B(x0, -3.25, -15.5, x1, -2.5, -14.75, O, 0.0)
    doblar(K, concha, nodos(K, XX, []))
    P = K.piel("frente")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    P.tono(P.mats(Bz) & (np.abs(a) < h - 11), 0.8)
    P.tono(P.mats(Bz) & (np.floor(a * 4) % 12 == 0) & (np.abs(b + 1.5) < 0.2), 2.6)
    manchas(K, "cardenillo", (Bz,), 0.2, 9, ("frente",)), manchas(K, "oxido", (Bz,), 0.15, 7, ("frente",))
    filos(K, lados=TODO5)
    partes.append(P4(K))
    # ── carrilleras de lado: placa salida sobre la concha, picuda, con filo de oro
    J = Zs(S + 0.5, 1.5, 33, 434, m=0.25)
    for sg in (-1, 1):
        for y0, y1, z1 in ((-0.6, 2.5, -10.75), (2.5, 6.5, -9.0), (6.5, 9.5, -7.5), (9.5, 11.5, -10.5)):
            x0, x1 = sorted((sg * en_arco(y0), sg * en_arco(y1)))
            J.B(x0, 0.5, -15.0, x1, 1.25, z1, Bz, 0.5)
    doblar(J, concha, nodos(J, XX, [-11.0]))
    P = J.piel("arriba")
    M = P.mats(Bz)
    D = M.copy()
    for _ in range(2):
        D = ~dilata(~D)
    P.mat(M & ~D, O, 0.4)
    P.tono(M & D & dilata(~D), -1.8)
    for sg in (-1, 1):
        runas(P, None, [(sg * en_arco(5.0), -12.5)], k=2, sobre=(Bz,), tipos=(1,))
    manchas(J, "cardenillo", (Bz,), 0.2, 9, ("arriba",))
    filos(J, lados=TODO5)
    sin_caras(J, "abajo")
    partes.append(P4(J))
    # ── ceño en V, frente y nasal de oro (bajan hasta y = 10.4: la boca queda libre)
    N = Zs(8, 6.5, 33, 435, m=0.25)
    y0 = 10.4
    N.B(-3.75, 3.0, -15.0, 3.75, 6.2, -14.25, Bz, 0.0)
    N.B(-0.9, 0, -16.25, 0.9, 5.0, -14.75, O, 0.3), N.B(-1.25, 0, -16.25, 1.25, 1.25, -14.75, O, 0.3)
    N.B(-1.5, 3.5, -16.5, 1.5, 6.0, -14.75, O, 0.5)
    P = N.piel("frente")
    a, b = AB(P)
    P.tono(P.mats(O) & (np.abs(a) < 0.26) & (b < 3.5), 1.6), P.tono(P.mats(O) & (a > 0.5) & (b < 3.5), -1.2)
    runas(P, None, [(0, 4.75)], k=1, sobre=(O,), tipos=(0,))
    filos(N, lados=TODO5)
    partes.append(P4(N, (0, y0, 0)))
    for sg in (-1, 1):
        W = Zs(15, 1.0, 2.5, 436 + sg, bajo=1.0, m=0.25)
        x0, x1 = sorted((0, sg * 6.6))
        W.B(x0, -0.75, -1.0, x1, 0.75, 0.75, O, 0.2)
        P = W.piel("frente")
        a, b = AB(P)
        P.tono(P.mats(O) & (np.abs(b + 0.12) < 0.13), -1.8), P.tono(P.mats(O) & (np.floor(np.abs(a) * 4) % 7 == 0) & (np.abs(b - 0.38) < 0.13), 2.0)
        filos(W, lados=TODO5)
        partes.append(en_(W, (sg * 0.4, 13.1, -15.0), (0, 0, sg * 16)))
    for sg in (-1, 1):
        W = Zs(11, 0.9, 2, 446 + sg, bajo=0.5, m=0.25)
        x0, x1 = sorted((0, sg * 5.0))
        W.B(x0, -0.25, -0.75, x1, 0.75, 0.5, O, 0.0), W.B(x0, -0.5, -0.5, sg * 1.5, -0.25, 0.5, Bz, 0.0)
        filos(W, lados=TODO5)
        partes.append(en_(W, (sg * 2.9, 10.6, -14.9), (0, 0, sg * 10)))
    # ── los cuernos: gruesos, hacia afuera y arriba; el de −X está quebrado y su punta quedó tirada
    base = [(8.7, 11.6), (11.3, 12.7), (12.7, 16.2), (12.3, 20.6), (10.8, 25.2)]
    sa = en_arco(11.8)
    ang = math.degrees(math.atan2(*[float(v[0]) for v in f(np.array([sa + h]))[2:][::-1]]))      # cómo mira la concha en ese lugar
    pa = [float(v[0]) for v in concha(np.array([sa]), np.array([1.05]), np.array([-3.0]))]
    ladea = (-10, 0, 0)
    for sg, corta in ((1, None), (-1, 0.42)):
        q = cuerno(437, [(sg * (x - base[0][0]), y - base[0][1]) for x, y in base], 1.95, 0.42, corta, cada=2.75)
        partes.append(en_(q, (sg * base[0][0], base[0][1], -3.0), ladea))
        A = Zs(6, 1.6, 6, 438, m=0.25)                                    # el anillo de oro de la base
        A.B(-2.4, 0, -2.4, 2.4, 1.25, 2.4, O, 0.2)
        for lado in CUATRO:
            Q_ = A.piel(lado)
            a, b = AB(Q_)
            Q_.tono(Q_.mats(O) & (np.abs(b - 0.6) < 0.13), -2.0)
        filos(A, lados=TODO5)
        sin_caras(A, "abajo")
        partes.append(en_(A, (-sg * pa[0], pa[1], -3.0), (0, 0, -sg * (90 + ang))))
    T = cuerno(439, [(0, 0), (-0.9, 3.0), (-0.4, 6.4)], 1.25, 0.35, cada=3.0)
    partes.append(en_(T, (-11.9, 0.35, -5.4), (-88, 0, 0)))
    # ── la crin: peine de oro y mechones rojos, de la frente a la nuca, echados hacia atrás
    camino = [(z, 19.4 * y + 0.27) for z, y in zip(ZZ, SY)]
    S2, f2 = curva([(-15.6, camino[0][1] - 0.6)] + camino[1:-1] + [(15.0, 14.1)])
    m = S2 / 2
    X = Zs(2.5, 7.5, S2 + 0.5, 440, m=0.25)
    X.B(-0.9, 0, -m, 0.9, 1.25, m, O, 0.0)
    r = np.random.default_rng(12)
    z, i = -m + 0.5, 0
    while z < m - 1.0:
        w = float(r.uniform(2.0, 3.0))
        alto = float(np.interp((z + m) / S2, [0, 0.12, 0.35, 0.6, 0.85, 1], [3.0, 4.6, 6.2, 6.1, 4.9, 3.2])) - (1.0 if i % 2 else 0.0) + float(r.uniform(-0.3, 0.3))
        X.B(-0.9, 1.0, z, 0.9, alto, min(m - 0.25, z + w), "telaG", -0.5 if i % 2 else 0.4)
        z, i = z + w, i + 1
    for lado in ("der", "izq", "frente"):
        P = X.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        R_ = P.mats("telaG")
        P.tono(R_, np.interp(b, [1.2, 3.0, 6.0], [-2.0, 0.0, 1.0]).astype(np.float32))
        if lado != "frente":
            g = np.floor(a * 4 + np.floor(b * 1.1)) % 5
            P.tono(R_ & (g == 0), -1.5), P.tono(R_ & (g == 2), 0.9)
            P.tono(P.mats(O) & (np.floor(a * 4) % 8 == 0), -2.0), P.tono(P.mats(O) & (np.floor(a * 4) % 8 == 1), 1.2)
    filos(X, ("telaG", O), 0.8, 0.8, 0.6, lados=("der", "izq"))
    sin_caras(X, "abajo")

    def crin(x, y, z):
        pz, py, c, sn = f2(z + m)
        return x, py - sn * y, np.minimum(16.45, pz - c * y + 0.5 * np.maximum(0, y - 1.0))
    doblar(X, crin, {2: [L_q(X, v) + X.cz for v in np.linspace(-m, m, 9)[1:-1]], 1: [L_q(X, 1.0) + X.cy]})
    partes.append(P4(X))
    # ── la ceniza que se le amontonó a los lados
    partes += montones(470, [(-11.6, -0.4, 4.2, 8.0, 2.0, 0, 3, 28), (-11.5, 8.8, 4.4, 8.5, 2.6, 0, 0, 32), (11.6, 5.0, 4.4, 14.0, 2.4, 0, 2, -32), (11.8, -8.6, 4.0, 8.0, 1.4, 0, -3, -22)])
    return pieza(*partes)


# ═════════════ EL ESCUDO ═════════════
FIERA_OJOS = ((-4.2, -1.8), (1.8, 4.2))
RAYOS13 = (3.6, 2.0, 4.2, 2.6, 3.2, 1.6, 4.4, 2.4, 3.8, 1.8, 3.0, 4.0, 2.2)


def escudo_gigante():
    """Escudo redondo de 32 recargado sobre una peña, echado hacia atrás 32°. Se esculpe de pie (disco en XY) y se gira."""
    L = Zs(33, 33, 10, 441)
    G = L.gemelo(0.2)
    x, y, z = L.xyz(1.5)
    d = np.hypot(x, y - 16)
    zf = L.xyz(1)[2]
    L.forma((d <= 16) & (zf > -0.5) & (zf < 1.25), "bronceG", -0.3)
    L.forma((d <= 16) & (d > 13.4) & (zf > -1.0) & (zf < 1.25), "oroViejoH", 0.0)          # el aro
    L.forma((d <= 6.8) & (zf > -1.5) & (zf < 0), "bronceG", 0.4)                           # el centro alzado
    ang = np.degrees(np.arctan2(y - 16, x))
    L.forma((ang > 118) & (ang < 152) & (d > 10.5) & (zf > -3) & (zf < 3), None)             # el pedazo arrancado
    L.forma((ang > 108) & (ang <= 118) & (d > 13.4) & (zf > -3) & (zf < 3), None)
    # la cara de fiera
    M = "oroViejoH"
    L.B(-5.5, 18, -2.5, 5.5, 20, -1.5, M, 0.5)                                              # ceño
    L.B(-2.25, 11.5, -3.25, 2.25, 17.5, -1.5, M, 0.2), L.B(-1.5, 11.5, -3.75, 1.5, 13.5, -3.25, "bronceG", -1.4)   # hocico y nariz
    L.B(-5.5, 12, -2.25, -2.25, 15.5, -1.5, M, -0.3), L.B(2.25, 12, -2.25, 5.5, 15.5, -1.5, M, -0.3)                # mejillas
    L.B(-2.75, 9, -2.5, -1.5, 11.5, -1.75, "hueso", 0.5), L.B(1.5, 9, -2.5, 2.75, 11.5, -1.75, "hueso", 0.5)        # colmillos
    L.B(-7, 19.5, -2, -4.5, 22, -1.5, M, 0.0), L.B(4.5, 19.5, -2, 7, 22, -1.5, M, 0.0)                              # orejas
    L.B(-6.5, 22, -2, -5.25, 23.25, -1.5, M, 0.6), L.B(5.25, 22, -2, 6.5, 23.25, -1.5, M, 0.6)
    P = L.piel("frente")
    a, b = AB(P)
    dd = np.hypot(a, b - 16)
    an = (np.degrees(np.arctan2(b - 16, a)) + 360 + 7) % 360
    k = np.floor(an / (360 / 13)).astype(int) % 13
    largo = np.array(RAYOS13)[k]
    medio = np.abs(an - (k + 0.5) * 360 / 13) * math.pi / 180 * dd                           # distancia al eje del rayo
    rayo = (dd > 13.4 - largo) & (dd <= 13.4) & (medio < (dd - (13.4 - largo)) * 0.42 + 0.2)
    P.mat(rayo & P.mats("bronceG"), "oroViejoH", 0.6)
    P.tono(P.mats("bronceG") & (dd > 6.8) & (dd < 7.4), -2.2)
    P.tono(P.mats("oroViejoH") & (dd > 13.4) & (np.floor(an / 9) % 2 == 0) & (dd < 15.3), -1.2)   # el aro, a tramos
    P.luz(G, RR(P, -4.2, 16.4, -2.2, 17.4) | RR(P, 2.2, 16.4, 4.2, 17.4), "turqG", surco=-2.6)
    P.tono(RR(P, -1.75, 12.0, 1.75, 12.5), -3.0)
    P.tono(P.mats("bronceG") & (dd < 6.8) & (np.floor(an / 12) % 2 == 0) & (dd > 4.5), -1.3)       # melena
    Pa = L.piel("atras")
    a, b = AB(Pa)
    dd = np.hypot(a, b - 16)
    Pa.mat(Pa.mats("bronceG") & (dd < 12.5), "tronco", -0.5)                                 # el forro de madera
    Pa.tono(Pa.mats("tronco") & (np.floor(a * C) % 10 == 0), -2.0)
    Pa.mat(Pa.mats("tronco") & (np.abs(b - 16) < 1.25), "bronceG", 0.0)                      # las abrazaderas
    Pa.mat(Pa.mats("tronco") & (np.abs(b - 24) < 0.75), "bronceG", -0.3), Pa.mat(Pa.mats("tronco") & (np.abs(b - 8) < 0.75), "bronceG", -0.3)
    manchas(L, "cardenillo", ("bronceG",), 0.25, 10, ("frente", "atras"))
    manchas(L, "oxido", ("bronceG",), 0.18, 7, ("frente", "atras"))
    filos(L, lados=("frente", "atras"))
    zb, hund, inc = -8.5, 3.2, 32
    en, giro, art = (0, -hund, zb), (inc, 0, 0), (0, -hund, zb)
    # la peña (sin girar) por el lado +X, bajo la espalda del escudo
    R = Zs(12, 21, 8, 442, m=0.25)                                    # local: x − 9, z − 5
    R.B(-4.5, 0, -2.5, 4.5, 12.5, 3.5, "basaltoG", -0.4), R.B(-3.5, 12.5, -0.5, 3.5, 17.5, 3.5, "basaltoG", 0.0), R.B(-2, 17.5, 1.5, 2.5, 20.5, 3.5, "basaltoG", 0.3)
    R.B(-5.5, 0, -1, -4.5, 6, 3.5, "basaltoG", -0.6), R.B(-2.5, 0, -3.5, 3, 5, -2.5, "basaltoG", -0.2)
    R.Q(3, 9, -3, 5, 13, 0), R.Q(-5, 10, 2, -3, 13, 4)
    negra(R, (8, 13), (10, 20), grietas=2)
    ceniza(R, 0.6)
    polvo(R, sobre=NEGRA)
    filos(R, lados=TODO5)
    R.sin_piso()
    return pieza(P4(L, en, giro, art), P4(G, en, giro, art), P4(R, (9, 0, 5)))


# ═════════════ EL HACHA ═════════════
def losas_rotas(sem, lista, mat="basaltoG"):
    """Losas que levantó el golpe: tablones de piedra ladeados. lista = [(x, z, ancho, fondo, alto que asoma, giroX, giroY, giroZ)]."""
    partes = []
    for i, (x, z, w, d, h, gx, gy, gz) in enumerate(lista):
        L = Zs(w, h + 1.0, d, sem + i % 3, m=0.25)
        L.B(-w / 2, 0, -d / 2, w / 2, h + 1.0, d / 2, mat, 0.2)
        negra(L, (5, 8), (6, 12), grietas=1, mug=0)
        ceniza(L, 0.55, celda=8)
        filos(L, NEGRA, lados=TODO5)
        sin_caras(L, "abajo")
        partes.append(en_(L, (x, -1.0, z), (gx, gy, gz)))
    return partes


def carbones(L, x0, z0, x1, z1, y, sem, lado=3, brasas=(5, 1)):
    """Llena un tazón (en cubitos, de x0,z0 a x1,z1) de carbones sueltos de 1 a 3 cubitos de alto sobre una cama al rojo en y; más altos en medio y algún hueco.
    lado = lo más ancho de un carbón; brasas = cuántas encendidas (arriba, por cada costado): cuadritos sueltos de 2 × 2 o menos. Los apagados van en la textura.
    Regresa las dos mallas de luz: #FF6A1A y #FF9A2A."""
    r = np.random.default_rng(sem)
    G = [L.gemelo(0.2), L.gemelo(0.2)]
    L.cj(x0, y - 1, z0, x1, y, z1, "lavaG", -0.5)
    trozos, sueltos = [(x0, z0, x1, z1)], []
    while trozos:                                                    # se parte al azar hasta que cada carbón mide de 2 a `lado`
        a, b, c, d = trozos.pop()
        w, h = c - a, d - b
        if max(w, h) <= lado:
            sueltos.append((a, b, c, d))
        elif w >= h:
            k = a + int(r.integers(2, w - 1))
            trozos += [(a, b, k, d), (k, b, c, d)]
        else:
            k = b + int(r.integers(2, h - 1))
            trozos += [(a, b, c, k), (a, k, c, d)]
    sueltos.sort()
    antes = 0
    for a, b, c, d in sueltos:
        lejos = max(abs(a + c - x0 - x1) / (x1 - x0), abs(b + d - z0 - z1) / (z1 - z0))               # 0 en medio, 1 en la orilla
        alto = int(np.clip(round(3.2 - 2.2 * lejos + r.uniform(-0.9, 0.9)), 0 if 0.3 < lejos else 1, 3))
        if alto == antes:
            alto += -1 if alto == 3 else 1 if alto < 2 else int(r.choice((-1, 1)))
        antes = alto
        if alto:
            L.cj(a, y, b, c, y + alto, d, "carbonG", float(r.uniform(-0.6, 0.5)))
    caja, vez = L.b(x0, y - 1, z0, x1, y + 3, z1), 0
    for cara, cuantas in [("arriba", brasas[0])] + [(q, brasas[1]) for q in CUATRO]:
        P = L.piel(cara, caja)
        q = r.uniform(-1.1, 1.1, (P.n[0] // 2 + 1, P.n[1] // 2 + 1)).astype(np.float32)
        P.tono(P.mats("carbonG"), np.repeat(np.repeat(q, 2, 0), 2, 1)[:P.n[0], :P.n[1]])               # cada 2 × 2, su tono: se lee como carbón menudo
        a, b = plano(P, 1)
        V = P.mats("carbonG") & ((P.d - L.cy < y + 2) if cara == "arriba" else np.broadcast_to(b > y + 1, P.n))      # arriba, no en los más altos (la malla de luz pasaría de 0.5 sobre el borde); de lado, sólo lo que asoma
        lugares = np.argwhere(V)
        if not len(lugares):
            continue
        medio = lugares.mean(0)
        orden = np.argsort(np.abs((lugares - medio) / (np.ptp(lugares, axis=0) + 1)).max(1) + r.uniform(0, 0.45, len(lugares)))
        cerca = P.hoja()
        for i, j in lugares[orden]:
            if not cuantas:
                break
            w, h = ((2, 2), (2, 1), (1, 2), (2, 2))[int(r.integers(4))]
            Z = np.s_[i:i + w, j:j + h]
            if i + w > P.n[0] or j + h > P.n[1] or not V[Z].all() or cerca[Z].any() or np.ptp(P.d[Z]):
                continue
            M = P.hoja()
            M[Z] = True
            cual = int(vez % 3 == 0)                                  # una de cada tres, de las claras
            P.luz(G[cual], M, ("brasaG", "fuegoH")[cual], surco=0)
            P.tono(dilata(M) & ~M & V, 2.6)                           # lo de junto, al rojo
            cerca |= dilata(dilata(M))
            cuantas, vez = cuantas - 1, vez + 1
    return G


def brasero(sem, en, w, d, h, pie=True, giro=(0, 0, 0), lado=5, brasas=(12, 2)):
    """Brasero cuadrado: caja de bronce con costillas y orilla de oro, llena casi hasta el borde de carbones y brasas (nada sube más de 0.5 sobre la orilla). SIN llama: la pone el juego."""
    L = Zs(w + 0.5, h + 1.0, d + 0.5, sem, m=0.25)
    if pie:
        L.B(-w / 2 + 0.5, 0, -d / 2 + 0.25, w / 2 - 0.5, 0.5, d / 2 - 0.25, "bronceG", -1.4)
    L.B(-w / 2, 0.5 if pie else 0, -d / 2, w / 2, h, d / 2, "bronceG", -0.3), L.B(-w / 2, h - 0.25, -d / 2, w / 2, h, d / 2, "oroViejoH", -1.7)
    for cara in CUATRO:
        P = L.piel(cara)
        a, b = AB(P)
        M = P.mats("bronceG") & (b > (0.5 if pie else -1))
        P.tono(M & (np.floor(a * 4) % 5 == 0), -1.8), P.tono(M & (np.floor(a * 4) % 5 == 1), 0.8)
    if pie:
        manchas(L, "cardenillo", ("bronceG",), 0.2, 6, CUATRO)
    filos(L, lados=CUATRO)
    x0, x1, z0, z1, y = L.q(-w / 2) + 1, L.q(w / 2) - 1, L.q(-d / 2) + 1, L.q(d / 2) - 1, L.q(h) - 1
    L.quita(x0, y, z0, x1, y + 1, z1)
    return [en_(Q, en, giro) for Q in (L, *carbones(L, x0, z0, x1, z1, y, sem, lado, brasas))]


def pico_(sem, w, h, d, mat="oroViejoH", chueco=0.0, corta=None, fin=0.12):
    """Pico de corona que se afila hacia arriba; chueco = cuánto se le va de lado la punta; corta = a qué alto se partió (en bisel)."""
    hh = corta or h
    L = Zs(w, hh, d, sem, m=0.25)
    L.B(-w / 2, 0, -d / 2, w / 2, hh, d / 2, mat, 0.0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        P.tono(P.ok, np.broadcast_to(np.interp(b, [0, h], [-1.0, 1.2]), P.n).astype(np.float32))
        if lado in ("frente", "atras"):
            P.tono(P.ok & (np.abs(a) < 0.26), 1.2), P.tono(P.ok & (np.abs(np.abs(a) - 0.65) < 0.13), -1.2)
    if corta:
        P = L.piel("arriba")
        a, b = AB(P)
        P.tono(P.ok & (np.abs(a) < w / 2 - 0.3) & (np.abs(b) < d / 2 - 0.3), -3.0)
    filos(L)
    k = lambda y: np.interp(y, [0, h], [1.0, fin])

    def g(x, y, z):
        t = np.maximum(0, y) / h
        return x * k(y) + chueco * t ** 1.7, y - abs(chueco) * 0.35 * t ** 2 + (np.where(y > hh - 0.1, min(0.55, 0.6 * hh / w) * x, 0) if corta else 0), z * np.sqrt(k(y))
    doblar(L, g, {1: [L_q(L, hh * q) + L.cy for q in ((0.35, 0.68) if chueco else (0.3,) if corta else (0.5,))]})
    return sin_caras(L, "abajo")


def montones(sem, lista):
    """Ceniza amontonada contra algo: bloques ladeados que se hunden en el suelo. lista = [(x, z, ancho, fondo, alto, giroX, giroY, giroZ)]."""
    partes = []
    for i, (x, z, w, d, h, gx, gy, gz) in enumerate(lista):
        L = Zs(w, 0.25, d, sem + i, bajo=1.0, m=0.25)
        L.B(-w / 2, -1.0, -d / 2, w / 2, 0, d / 2, "cenizaG", 0.0)
        for lado in TODO5:
            P = L.piel(lado)
            g = gordo(L.r, P.n, 5)
            P.tono(P.ok & (g > 0.7), 0.9), P.tono(P.ok & (g < 0.28), -0.9)
        partes.append(en_(L, (x, h / 2, z), (gx, gy, gz)))
    return partes


def tela_onda(sem, w, h, puntas=3, onda=0.8, cada=2.0, vuela=0.0, mat="telaG"):
    """Tira de tela roja que cuelga de su orilla de arriba (y = 0) hacia abajo, ondea en Z y se va de lado; punta rasgada."""
    L = Zs(w, 0.25, 0.25, sem, bajo=h, m=0.25)
    r = np.random.default_rng(sem)
    L.B(-w / 2, -h, 0, w / 2, 0, 0.25, mat, 0.0)
    q = w / puntas
    for i in range(puntas):                                           # colas de distinto largo, cortadas al sesgo
        c = float(r.uniform(0.08, 0.42)) * h
        L.Q(-w / 2 + i * q, -h, -1, -w / 2 + (i + 0.5) * q, -h + c, 1), L.Q(-w / 2 + (i + 0.5) * q, -h, -1, -w / 2 + (i + 1) * q, -h + c * 0.45, 1)
    for lado in ("frente", "atras"):
        P = L.piel(lado)
        a, b = AB(P)
        T = P.mats(mat)
        g = np.floor((a + b * 0.12) * 1.6) % 4
        P.tono(T & (g == 0), -1.6), P.tono(T & (g == 1), 0.8), P.tono(T & (g == 2), 0.2)
        P.tono(T & (b < -h * 0.72), -1.3)
        P.tono(T & (np.abs(a) > w / 2 - 0.3), 1.0)
    return dobla(L, lambda x, y, z: (x + vuela * (y / h) ** 2, y, z + onda * np.sin(-y * 2.4 / max(3.0, h) * 2 + sem) * np.minimum(1, -y / 3)), cada)


def eslabones(sem, n, r=0.55, l=1.5, mat="hierro"):
    """Cadena que cuelga de y = 0 hacia abajo: eslabones alternos con el hueco pintado."""
    L = Zs(2 * r + 0.5, 0.25, 2 * r + 0.5, sem, bajo=n * (l - 0.35) + 0.5, m=0.25)
    for i in range(n):
        y1 = -i * (l - 0.35)
        if i % 2 == 0:
            L.B(-r, y1 - l, -0.25, r, y1, 0.25, mat, 0.6)
        else:
            L.B(-0.25, y1 - l, -r, 0.25, y1, r, mat, 0.0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        for i in range(n):
            if (i % 2 == 0) == (lado in ("frente", "atras")):
                y1 = -i * (l - 0.35)
                P.tono(RR(P, -0.25, y1 - l + 0.5, 0.25, y1 - 0.4), -3.0)
    return L


def hacha_gigante():
    """Hacha de UN solo filo, clavada: hoja de media luna de 15 × 16 (acero oscuro, filo pulido ancho y claro, signo turquesa, dos mellas), medio
    enterrada; el mango sale de su ojo hacia arriba y hacia +X (38°) y remata a y = 36. Local: +Y = mango, +X = lado del filo."""
    ang, E = -38, (-6.6, 10.75, 0.0)
    giro = (0, 0, ang)
    partes = []
    # ── el filo: banda pulida, ancha y clara, que se dobla en arco (radio 13, centro en x = 1.5)
    R, X0, S = 13.0, 1.5, 15.5
    F = Zs(8, S, 2.5, 451, bajo=S, m=0.25)                                                     # local: x = −3.5 (adentro) … 0 (el corte); y = a lo largo del arco
    F.B(-3.5, -S, -0.75, 0, S, 0.75, "filoG", 0.0)
    for y0, y1, h in ((6.5, 7.25, 1.5), (-0.25, 0.75, 1.25)):                                  # las dos mellas
        F.Q(-h, y0, -2, 1, y1, 2), F.Q(-h + 0.75, y0 - 0.5, -2, 1, y1 + 0.25, 2)
    for lado in ("frente", "atras"):
        P = F.piel(lado)
        a, b = AB(P)
        a = np.broadcast_to(a, P.n)
        P.tono(P.ok, np.where(a > -0.5, 4.0, np.where(a > -1.5, 1.4, np.where(a > -1.75, 2.6, np.where(a > -2.75, -0.7, -3.2)))).astype(np.float32))
        g = ruido3((*P.n, 1), (12, 2, 1), 7)[..., 0]
        P.tono(P.ok & (g > 0.68) & (a > -2.75) & (a < -0.5), -0.9), P.tono(P.ok & (g < 0.2) & (a > -2.75), 0.7)            # rayones del afilado, hacia el corte
    filos(F, ("filoG",), 0.5, 0.6, 0.4)

    def arco(x, y, z):
        q = y / R
        rr = R + x
        punta = np.clip((np.abs(y) - 11.5) / (S - 11.5), 0, 1)                                 # los cuernos de la media luna se afilan y se cierran
        rr = R - (R - rr) * (1 - 0.8 * punta) - 0.7 * punta ** 2
        return X0 + rr * np.cos(q), rr * np.sin(q), z * np.interp(x, [-3.5, -1.0, 0.0], [1.0, 0.8, 0.2])
    doblar(F, arco, {1: [F.cy + L_q(F, v) for v in (-13.5, -11.5, -9, -6.5, -4, -1.75, 1.5, 4, 6, 8, 10, 11.5, 13.5)]})
    sin_caras(F, "arriba", "abajo")
    partes.append(en_(F, E, giro))
    # ── el cuerpo: UNA placa de acero oscuro en abanico: sale angosta del ojo y se abre en curva hasta el filo
    LX, H_, RI = 9.5, 6.5, R - 3.0
    M = Zs(20, H_, 2.5, 452, bajo=H_, m=0.25)
    M.B(0, -H_, -1, LX, H_, 1, "aceroG", -1.2)
    for lado in ("frente", "atras"):
        P = M.piel(lado)
        a, b = AB(P)
        a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
        a = np.abs(a)
        P.tono(P.ok, np.interp(a, [1, LX], [-0.9, 0.5]).astype(np.float32))
        g = gordo(M.r, P.n, 3)
        P.tono(P.ok & (g > 0.78), 0.6), P.tono(P.ok & (g < 0.22), -0.6)                          # martillado
        P.tono(P.ok & (np.abs(b) > H_ - 0.5), 1.9), P.tono(P.ok & (np.abs(np.abs(b) - (H_ - 0.88)) < 0.13), -1.8)       # canto de arriba y de abajo
        P.tono(P.ok & (np.abs(a - (LX - 0.62)) < 0.13), -1.9), P.tono(P.ok & (np.abs(a - (LX - 0.88)) < 0.13), 1.5)      # raya que sigue al filo
        P.tono(P.ok & (np.abs(np.abs(b) - 4.12) < 0.13) & (a > 3) & (a < LX - 1.4), -1.8), P.tono(P.ok & (np.abs(np.abs(b) - 3.88) < 0.13) & (a > 3) & (a < LX - 1.4), 1.0)
    manchas(M, "oxido", ("aceroG",), 0.24, 9, ("frente", "atras"))
    filos(M, ("aceroG",))

    def abanico(x, y, z):
        t, q = x / LX, y / H_ * math.radians(64)
        k = np.clip(t, 0, 2) ** 1.8
        x1, y1, y0 = X0 + RI * np.cos(q), RI * np.sin(q), 2.4 * y / H_
        return 1.5 + (x1 - 1.5) * t, y0 + (y1 - y0) * k, z * np.interp(t, [0, 0.8, 1], [1, 1, 0.78])
    doblar(M, abanico, {0: [M.cx + L_q(M, v) for v in (4.0, 7.0)], 1: [M.cy + L_q(M, v) for v in (-4.25, -2.25, 0, 2.25, 4.25)]})
    partes.append(en_(sin_caras(M, "der", "izq"), E, giro))
    # la placa del signo: cuadrada, con marco de oro
    M = Zs(20, 3.25, 3, 454, bajo=3.25, m=0.25)
    M.B(3.25, -3, -1.25, 9.25, 3, 1.25, "aceroG", -1.9)
    G = M.gemelo(0.25)
    for lado in ("frente", "atras"):
        P = M.piel(lado)
        a, b = AB(P)
        P.mat((np.abs(b) > 2.5) | (np.abs(np.abs(a) - 6.25) > 2.5), "oroViejoH", 0.2)
        P.tono(P.mats("oroViejoH") & (np.floor((np.abs(a) - 6.25 + b) * 2) % 5 == 0), -1.2)
        P.luz(G, pon_s(P, s_cuadros(17, 3), 6.25 * C, 0), "turqG", surco=-1.6)
    filos(M, lados=TODO5)
    partes += [en_(M, E, giro), en_(G, E, giro)]
    # ── el ojo: bloque de bronce con cinchos de oro, y el pico de atrás (corto y macizo: no es otra hoja)
    O = Zs(6, 5, 5, 455, bajo=5, m=0.25)
    O.B(-2.25, -3.5, -1.75, 2.25, 3.5, 1.75, "bronceG", 0.0)
    for y0, y1 in ((-4.25, -3.0), (3.0, 4.25)):
        O.B(-2.5, y0, -2, 2.5, y1, 2, "oroViejoH", 0.2)
    O.B(-3.0, -1.75, -1.25, -2.25, 1.75, 1.25, "bronceG", -0.4)
    for lado in CUATRO:
        P = O.piel(lado)
        rem(P, -9, 10, 0, 6)
        dibujo(P, s_rombo(4, 1), 0, 0, dt=-2.4, sobre=("bronceG",))
    manchas(O, "cardenillo", ("bronceG",), 0.25, 8, CUATRO)
    filos(O, lados=TODO5)
    partes.append(en_(O, E, giro))
    K = Zs(4, 7.5, 3, 456, m=0.25)                                                              # el pico: derecho sobre Y, se dobla hacia abajo
    K.B(-1.4, 0, -1.0, 1.4, 6, 1.0, "aceroG", -0.4), K.B(-0.75, 5.5, -0.5, 0.75, 6.25, 0.5, "aceroG", 0.8)
    filos(K, ("aceroG",))
    lk, fk = curva([(0, 0), (-0.15, 3.0), (-0.75, 6.0)])
    por_curva(K, fk, 1.75, lambda s_: np.interp(s_, [0, 6.25], [1.0, 0.24]))
    partes.append(en_(K, girado((E[0] - 2.6, E[1], 0), E, giro), (0, 0, ang + 90)))
    # ── el mango: madera oscura con una curva suave, cuero, anillos de bronce y remate de oro
    H = Zs(4, 34, 4, 457, bajo=6, m=0.25)
    H.B(-1.15, -5.5, -1.15, 1.15, 31, 1.15, "tronco", 0.2)
    H.B(-1.35, 13, -1.35, 1.35, 20, 1.35, "cueroG", 0.3)
    for y in (8.0, 12.25, 20.0, 23.5):
        H.B(-1.6, y, -1.6, 1.6, y + 1.0, 1.6, "bronceG", 0.4)
    H.B(-1.5, 28.75, -1.5, 1.5, 31.0, 1.5, "oroViejoH", 0.2)
    H.B(-1.45, 25.75, -1.45, 1.45, 27.5, 1.45, "telaG", 0.2)                                    # el amarre de la tela
    for lado in CUATRO:
        P = H.piel(lado)
        a, b = AB(P)
        P.tono(P.mats("tronco") & (np.floor(a * 4 + np.floor(b / 5)) % 4 == 0), -1.3), P.tono(P.mats("tronco") & (np.floor(a * 4 + np.floor(b / 5)) % 4 == 2), 0.7)
        P.tono(P.mats("cueroG") & (np.floor((b + a * 0.7) * 2) % 3 == 0), -1.9)
    manchas(H, "cardenillo", ("bronceG",), 0.25, 6, CUATRO)
    filos(H)
    ondea = lambda y: 0.9 * np.sin(np.clip(y, 0, 32) / 32 * math.pi)
    dobla(H, lambda x, y, z: (x - ondea(y), y, z), 5.0)
    partes.append(en_(H, E, giro))
    # ── cadenas y tela que cuelgan a plomo del mango
    def en_mango(y, dx=0.0):
        return girado((E[0] - ondea(y) + dx, E[1] + y, 0), E, giro)
    x, y, _ = en_mango(20.5)
    partes.append(en_(eslabones(458, 7), (x + 1.0, y - 0.6, 0)))
    x, y, _ = en_mango(26.4)
    partes.append(en_(tela_onda(459, 3.0, 11.0, 3, 0.9, vuela=-2.0), (x, y - 0.4, -1.75)))
    partes.append(en_(tela_onda(460, 2.0, 7.0, 2, 0.7, vuela=1.2), (x - 0.6, y - 0.6, 1.6), (0, 15, 0)))
    # ── la tierra que partió
    partes += losas_rotas(461, [(-8.6, -1.8, 4.6, 3.8, 1.2, 10, 24, 17), (-3.6, -3.0, 6.0, 3.2, 1.9, 27, -10, 4), (2.4, -2.7, 4.0, 3.4, 1.1, 14, 22, -7), (6.8, -1.6, 4.4, 3.0, 1.5, 12, 34, -20),
                                (-7.2, 2.7, 5.0, 3.0, 1.7, -22, -18, 12), (-1.2, 3.1, 4.6, 3.2, 1.2, -14, 12, 3), (4.4, 2.7, 5.4, 3.0, 1.8, -24, -16, -14)])
    return pieza(*partes)


def L_q(L, v):
    return int(round(v * L.f))


# ═════════════ LA MANO ═════════════
def _dedo(sem, largo, pulgar=False):
    """Un dedo que se encorva hacia −Z (nace en y = 0): piedra tallada, coyunturas de hueso y garra de hueso."""
    L = Zs(3.75, largo + 0.25, 3.75, sem, m=0.25)
    u = lambda t: round(t * largo * 4) / 4
    L.B(-1.45, 0, -1.4, 1.45, u(0.76), 1.4, "basaltoG", 0.1)
    for t in (0.36, 0.7):                                                    # coyunturas
        L.B(-1.65, u(t), -1.6, 1.65, u(t) + 1.0, 1.6, "hueso", -0.3)
    L.B(-1.3, u(0.76), -1.25, 1.3, largo, 1.25, "hueso", 0.3)                # la garra
    negra(L, (6, 9), (6, 10), grietas=1, mug=0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        H = P.mats("hueso")
        g = ruido3((*P.n, 1), (3, 9, 1), sem)[..., 0]
        P.tono(H & (g > 0.62), -1.0)
        P.tono(H & (b > u(0.76) + 0.25), np.broadcast_to(np.interp(b, [u(0.78), largo], [-1.6, 1.0]), P.n).astype(np.float32))
        P.tono(P.mats("basaltoG"), np.broadcast_to(np.interp(b, [0, largo * 0.7], [-0.9, 0.5]), P.n).astype(np.float32))
    P = L.piel("atras")                                                     # el lomo del dedo mira al cielo: ahí se junta la ceniza
    a, b = AB(P)
    ceniza(L, 0.34, lados=("atras",), sobre=NEGRA, zona=np.broadcast_to(b > largo * 0.3, P.n))
    filos(L, lados=CUATRO)
    k = largo / 11.0
    pts = [(0, 0), (0.6, 3.1), (-0.3, 6.0), (-3.0, 7.9), (-6.3, 7.3)] if not pulgar else [(0, 0), (0.4, 3.2), (-0.6, 6.2), (-2.8, 8.2), (-5.4, 8.3)]
    lc, f = curva([(z * k, y * k) for z, y in pts])
    m = lc / largo

    def g(x, y, z):
        pz, py, c, sn = f(y * m)
        q = np.interp(y, [0, largo * 0.72, largo * 0.8, largo], [1.0, 0.88, 0.86, 0.2])
        return x * q, py + z * q * sn, pz + z * q * c
    doblar(L, g, {1: [L.cy + L_q(L, u(t)) for t in (0.2, 0.36, 0.53, 0.7, 0.85)]})
    return sin_caras(L, "abajo")


def mano_gigante():
    """Mano de piedra y hueso que sale de la tierra desde la muñeca, los cinco dedos abiertos y encorvados parejo, como queriendo agarrar el cielo."""
    L = Zs(14, 15, 9, 462, bajo=1)
    L.B(-4.5, -1, -2.5, 4.5, 7.5, 3, "basaltoG", -0.5)                               # muñeca
    L.B(-3, -1, -3, 3, 2.5, -2.5, "hueso", -0.6), L.B(-4.75, 0, -1, -4.5, 2.5, 2, "hueso", -0.4)           # hueso a la vista donde se cayó la piedra
    L.B(-5.5, 2.5, -3.5, 5.5, 6, 4, "bronceG", 0.0)                                  # brazalete
    L.B(-5.75, 3.75, -3.75, 5.75, 4.75, 4.25, "oroViejoH", 0.2)
    L.B(-6.5, 7, -2, 6.5, 14.5, 3, "basaltoG", 0.0)                                  # palma
    L.B(-6, 7, -2.75, -1, 9.75, -2, "basaltoG", 0.5), L.B(1.5, 7.0, -2.75, 6, 9.25, -2, "basaltoG", 0.5)           # los cojines de la palma
    L.B(-6.75, 13.5, -2.25, 6.75, 14.75, 3.25, "hueso", -0.5)                        # los nudillos
    negra(L, (6, 9), (8, 16), grietas=3, mug=0)
    for lado in CUATRO:
        P = L.piel(lado)
        a, b = AB(P)
        rem(P, -L.cx, L.cx, 5.3 * C, 5), rem(P, -L.cx, L.cx, 2.9 * C, 5)
        P.tono(P.mats("hueso") & (np.floor(a * 2) % 5 == 0), -1.3)
    P = L.piel("frente")
    M = brasa_p(P, None, 3.4, 13, 16, 0.3, -0.8, False, NEGRA)
    manchas(L, "cardenillo", ("bronceG",), 0.25, 8, CUATRO)
    ceniza(L, 0.4)
    filos(L, lados=TODO5)
    L.sin_piso()

    def palma(x, y, z):                                                             # más angosta hacia la muñeca
        q = np.interp(y, [6.2, 7.0, 10.5, 14.75], [1.0, 0.8, 1.0, 1.02])
        return x * q, y, z * np.interp(y, [6.2, 7.0, 10.5], [1.0, 0.9, 1.0])
    doblar(L, palma, {1: [L.cy + L_q(L, v) for v in (6.0, 7.0, 10.5)]})
    G = luces_de(L)
    runas(P, G, [(-0.5, 11.6)], 2, vivos=(0,), sobre=NEGRA, tipos=(1,))
    o = (-0.5, 0, 0)
    partes = [P4(L, o), P4(G, o)]
    for i, (x, y, gz, gx, lg) in enumerate(((-5.2, 13.4, 17, 0, 10.2), (-1.8, 14.0, 6, -4, 11.4), (1.7, 14.0, -5, -5, 11.7), (5.1, 13.4, -16, -2, 10.8))):
        partes.append(en_(_dedo(465 + i, lg), (x - 0.5, y, 0.6), (gx, 0, gz)))
    partes.append(en_(_dedo(469, 10.8, True), (4.2, 7.7, 0.0), (-8, 24, -52)))         # el pulgar
    # el anillo de oro con gema turquesa
    A = Zs(5, 3, 6, 463, m=0.25)
    A.B(-1.8, 0.25, -1.75, 1.8, 1.6, 1.75, "oroViejoH", 0.3)
    A.B(-1, 0, -2.25, 1, 1.85, -1.75, "oroViejoH", 0.8), A.B(-0.6, 0.35, -2.5, 0.6, 1.5, -2.25, "turqG")
    filos(A, lados=TODO5)
    q = (-1.8 - 0.5, 14.0, 0.6)
    partes.append(P4(A, (q[0], q[1] + 1.1, q[2] + 0.2), (-4, 0, 6), q))
    partes += losas_rotas(464, [(-5.8, -3.4, 5.5, 3.6, 1.4, 12, 14, 10), (0.4, -4.6, 5.0, 3.4, 1.5, 20, -8, -3), (6.0, -2.4, 4.6, 4.4, 1.3, 6, 16, -16), (-7.0, 2.8, 4.2, 4.8, 1.5, -6, -10, 18),
                                (-1.4, 5.9, 5.6, 3.6, 1.6, -18, 6, 3), (5.4, 4.6, 4.8, 4.4, 1.4, -14, -12, -12)])
    return pieza(*partes)


# ═════════════ EL TRONO ═════════════
FIERA = letras("""
##........##
###......###
############
#..######..#
#..######..#
############
.####..####.
.##########.
.#.#.##.#.#.
.#........#.
..########..
""")


def _espada_rota(sem, largo=9.0):
    """Espada rota chica (para clavar en el respaldo): hoja mellada con el corte arriba."""
    L = Zs(3, largo + 0.5, 1.5, sem, m=0.25)
    L.B(-1, 0, -0.25, 1, largo - 1, 0.25, "aceroG", 0.3), L.B(-0.5, 0, -0.5, 0.5, largo - 2, 0.5, "aceroG", -0.4)
    L.B(-1, largo - 1, -0.25, 0, largo, 0.25, "aceroG", 0.8)
    L.Q(0.5, largo - 3.5, -1, 1.5, largo - 2.5, 1), L.Q(-1.5, 3, -1, -0.6, 4, 1)
    manchas(L, "oxido", ("aceroG",), 0.4, 6, CUATRO)
    filos(L)
    return L


def trono_gigante():
    """El trono vacío del rey de los gigantes (48 × 46 × 24). Escalones de 2 sobre la cuadrícula de 4 del terreno:
    y = 2 en x ±24 desde z = −12; y = 4 en x ±20 desde z = −8; y = 6 en x ±16 desde z = −4; asiento y = 8 en x ±12, z 0…8;
    brazos x ±12…±16 hasta y = 14; respaldo z 8…12, 32 de ancho abajo, hasta y = 46."""
    L = Zs(48, 46, 24, 471)
    G = L.gemelo(0.2)
    L.B(-24, 0, -12, 24, 2, 12, "basaltoG", -0.5)
    L.B(-20, 2, -8, 20, 4, 12, "basaltoG", -0.2)
    L.B(-16, 4, -4, 16, 6, 12, "basaltoG", 0.0)
    L.B(-16, 6, 0, 16, 8, 12, "basaltoG", 0.2)
    for s in (-1, 1):                                                               # brazos
        a, b = sorted((s * 12, s * 16))
        L.B(a, 8, 0, b, 13, 8, "basaltoG", 0.3)
        L.B(a, 13, 0, b, 14, 8, "oroViejoH", 0.0)
        L.B(a, 8, 0, b, 14, 3, "oroViejoH", -0.2)                                   # la cabeza de fiera, al frente
        a2, b2 = sorted((s * 12.75, s * 15.25))
        L.B(a2, 8.5, -0.5, b2, 11, 0, "oroViejoH", 0.5)                             # hocico (sale 0.5)
    # respaldo
    L.B(-16, 8, 8, 16, 28, 12, "basaltoG", 0.0)
    L.B(-13, 28, 8, 13, 32, 12, "basaltoG", 0.2)
    L.B(-16, 28, 8.5, -13, 30, 11.5, "basaltoG", 0.4), L.B(13, 28, 8.5, 16, 29.25, 11.5, "basaltoG", 0.4)
    L.B(-16, 8, 7.75, -14, 28, 8, "oroViejoH", -0.2), L.B(14, 8, 7.75, 16, 28, 8, "oroViejoH", -0.2)               # jambas de oro
    L.B(-14, 26, 7.75, 14, 28, 8, "oroViejoH", 0.0)
    # la cabeza de piedra del rey gigante: frente, pómulos y quijada salidos; cuencas hundidas (los ojos, el ceño y la corona van encima)
    L.B(-8.5, 32, 7.5, 8.5, 39, 12, "basaltoG", 0.3)
    L.B(-9.25, 32, 7, -5.75, 35, 12, "basaltoG", 0.6), L.B(5.75, 32, 7, 9.25, 35, 12, "basaltoG", 0.6)            # pómulos
    L.B(-5.75, 30.25, 7, 5.75, 31.5, 8, "basaltoG", 0.5)                                                          # quijada
    L.Q(-5.5, 34.25, 7, -0.9, 37.5, 8), L.Q(0.9, 34.25, 7, 5.5, 37.5, 8)                                          # cuencas
    L.Q(-4.75, 31.5, 7, 4.75, 33.25, 8)                                                                           # la boca
    # la tela roja que cae por un lado (pegada al respaldo y sobre el brazo de −X)
    tira(L, -12, -6.5, 9, 30, 7.5, 7.75, jir=4, sem=7)
    L.B(-16.25, 9.5, 2.5, -16, 14.25, 7, "telaG", 0.0), L.B(-16.25, 14, 2.5, -12, 14.25, 7, "telaG", 0.3)
    L.Q(-16.5, 9.5, 2.5, -15.9, 11, 4)
    # mordidas (lejos de las huellas)
    L.Q(21, 0, 9, 24.5, 2.5, 12.5), L.Q(-24.5, 1, 10, -22.5, 2.5, 12.5), L.Q(13, 26, 10.5, 16.5, 28.5, 12.5)
    negra(L, (6, 9), (12, 26), grietas=4, mug=0, tapa=True)
    Pf = L.piel("frente")
    a, b = AB(Pf)
    for yy, x0, z0 in ((0, 24, -12), (2, 20, -8), (4, 16, -4)):                     # contrahuellas con cenefa de dientes
        Pc = L.piel("frente", L.b(L.q(-x0), L.q(yy), L.q(z0), L.q(x0), L.q(yy + 2), L.q(z0) + 2))
        cenefa(Pc, L.q(yy) + 2, L.q(-x0) + 4, L.q(x0) - 4, -2.0)
    # el respaldo: tablero hundido pintado, signo grande apagado y dos ojos enormes en lo alto
    Pr = L.piel("frente", L.b(-64, L.q(8), L.q(7), 64, L.q(46), L.q(12)))
    a, b = AB(Pr)
    Pr.tono(Pr.mats("basaltoG") & (np.abs(a) < 13.5) & (b > 9) & (b < 25.5), -0.5)
    marco_p(Pr, L.q(-13.5), L.q(9), L.q(13.5), L.q(25.5), 1, -2.4)
    runas(Pr, G, [(2.5, 18)], 6, vivos=(), sobre=NEGRA, tipos=(1,))
    runas(Pr, G, [(10.75, 14.5), (10.75, 21)], 2, vivos=(1,), sobre=NEGRA, tipos=(0, 2))
    Pr.luz(G, RR(Pr, -5.25, 34.5, -1.25, 36.5) | RR(Pr, 1.25, 34.5, 5.25, 36.5), "turqG", surco=-2.6)
    Pr.tono((RR(Pr, -5.5, 34.25, -0.9, 37.5) | RR(Pr, 0.9, 34.25, 5.5, 37.5) | RR(Pr, -4.75, 31.5, 4.75, 33.25)) & Pr.mats("basaltoG"), -2.6)   # cuencas y boca, a la sombra
    brasa_p(Pr, G, -9, 22, 26, 0.3, -1, True, NEGRA), brasa_p(Pr, G, 11, 16, 16, -0.4, -1, False, NEGRA)
    for s in (-1, 1):                                                               # caras de fiera de los brazos
        Pb = L.piel("frente", L.b(L.q(min(s * 12, s * 16)), L.q(8), L.q(-1), L.q(max(s * 12, s * 16)), L.q(14), L.q(3)))
        dibujo(Pb, FIERA, s * 14, 11.4, dt=-2.6, sobre=("oroViejoH",))
        Pb.luz(G, RR(Pb, s * 14 - 1.25, 12.0, s * 14 - 0.5, 12.5) | RR(Pb, s * 14 + 0.5, 12.0, s * 14 + 1.25, 12.5), "turqG", surco=0)
    for lado in ("der", "izq"):
        P = L.piel(lado)
        cenefa(P, L.q(10), L.q(3), L.q(7.75), -1.8)
        runas(P, G, [(10, 18)], 2, vivos=(), sobre=NEGRA, tipos=(2,))
    Pa = L.piel("atras")
    runas(Pa, G, [(0, 18)], 6, vivos=(), sobre=NEGRA, tipos=(0,))
    # las huellas: lisas; sólo dibujo (losas, una fila de cuadritos y ceniza). Nada rojo: en el juego, una raya roja en el piso avisa un golpe
    Pt = L.piel("arriba")
    a, b = AB(Pt)
    for x0, z0 in ((24, -12), (20, -8), (16, -4)):
        Pt.tono(Pt.mats("basaltoG") & (np.abs(b - (z0 + 0.25)) < 0.25) & (np.abs(a) < x0), 1.2)                    # canto claro del escalón
    for x0, z1 in ((20, -8), (16, -4), (16, 0)):                                     # fila de cuadritos oscuros al fondo de cada huella
        Pt.tono(Pt.mats("basaltoG") & (np.abs(a) < x0 - 1) & (b > z1 - 0.75) & (b < z1 - 0.25) & (np.floor(a * 4 + 1) % 6 < 2), -2.2)
    asiento = (np.abs(a) < 12) & (b > 0) & (b < 8)
    Pt.tono(asiento & Pt.mats("basaltoG") & ((np.abs(a) > 11) | (b < 0.75)), -1.4)
    pinta_tela(L)
    ceniza(L, 0.45, zona=~asiento)
    polvo(L, sobre=NEGRA, lados=("atras", "der", "izq"))
    filos(L, lados=CUATRO)
    partes = [P_(L.sin_piso()), P_(G)]
    E = _espada_rota(472)
    for x, y, z, gz, gx in ((-14.5, 29, 10, 24, 0), (14.6, 28.5, 10.5, -32, 0), (18.5, 3, 11, -14, -8), (-19.6, 1.5, 10.5, 20, 6)):
        partes.append(P4(E, (x, y, z), (gx, 0, gz), (x, y, z)))
    # ── costillas de gigante que abrazan el respaldo por los lados
    for yy, lg in ((11.0, 1.0), (15.5, 1.2), (20.0, 1.05), (24.0, 0.8)):
        for sg in (-1, 1):
            q = cuerno(473, [(0, 0), (sg * 2.6 * lg, 0.6 * lg), (sg * 4.1 * lg, 2.8 * lg), (sg * 3.7 * lg, 5.4 * lg)], 0.75, 0.25, cada=2.75, anillos=9)
            partes.append(en_(q, (sg * 15.8, yy, 10.0)))
    # ── ceño en V, nariz y colmillos
    O = "oroViejoH"
    N = Zs(3, 5, 2, 474, m=0.25)
    N.B(-0.9, 0, -0.75, 0.9, 4.25, 0.75, O, 0.2), N.B(-1.4, 0, -1.0, 1.4, 1.25, 0.75, O, 0.4)
    P = N.piel("frente")
    a, b = AB(P)
    P.tono(P.ok & (np.abs(a) < 0.26), 1.4), P.tono(P.ok & (a > 0.5), -1.2)
    filos(N, lados=TODO5)
    partes.append(en_(N, (0, 33.6, 7.25)))
    for sg in (-1, 1):
        W = Zs(15, 1.0, 2.5, 475 + sg, bajo=1.0, m=0.25)
        x0, x1 = sorted((0, sg * 6.7))
        W.B(x0, -0.75, -1.0, x1, 0.75, 0.75, O, 0.3)
        P = W.piel("frente")
        a, b = AB(P)
        P.tono(P.ok & (np.abs(b + 0.12) < 0.13), -1.8), P.tono(P.ok & (np.floor(np.abs(a) * 4) % 7 == 0) & (np.abs(b - 0.38) < 0.13), 2.0)
        filos(W, lados=TODO5)
        partes.append(en_(W, (sg * 0.3, 36.9, 7.25), (0, 0, sg * 13)))
        partes.append(en_(pico_(477, 1.25, 2.2, 1.0, "hueso"), (sg * 3.4, 31.3, 7.4)))
        partes.append(en_(pico_(477, 1.0, 1.5, 1.0, "hueso"), (sg * 1.2, 33.4, 7.4), (0, 0, 180)))
    # ── la corona rota: aro ladeado y picos desiguales (uno partido, uno chueco)
    A, ladeo = (0, 38.5, 9.5), 4
    B_ = Zs(20, 2.0, 5.5, 478, m=0.25)
    B_.B(-9.5, 0, -2.6, 9.5, 1.75, 2.4, O, 0.0), B_.B(-9.75, 0, -2.75, 9.75, 0.5, 2.5, O, 0.4)
    B_.Q(4.9, 1.0, -3, 6.4, 2, 3)                                                  # mella del aro
    for lado in ("frente", "atras"):
        P = B_.piel(lado)
        for i in range(-2, 3):
            dibujo(P, s_rombo(5, 1), i * 3.75, 1.0, dt=-2.4)
    for lado in ("der", "izq"):
        dibujo(B_.piel(lado), s_rombo(5, 1), 0, 1.0, dt=-2.4)
    filos(B_, lados=TODO5)
    partes.append(en_(B_, A, (0, 0, ladeo)))
    for x, z, w, h, d, ch, co in ((-8.0, -1.7, 2.8, 5.0, 1.5, 0, 2.2), (-4.3, -1.8, 3.0, 5.0, 1.5, 0, None), (-0.6, -1.8, 2.6, 3.6, 1.4, -1.3, None), (3.1, -1.8, 3.1, 5.7, 1.5, 0, None), (7.8, -1.7, 2.7, 4.2, 1.4, 1.7, None),
                                  (-6.2, 1.5, 2.4, 3.0, 1.2, 0, None), (-2.4, 1.5, 2.6, 4.6, 1.2, 0, None), (1.2, 1.5, 2.4, 3.0, 1.2, 0, 1.3), (5.6, 1.5, 2.4, 2.6, 1.2, -0.6, None)):
        q = girado((A[0] + x, A[1] + 1.6, A[2] + z), A, (0, 0, ladeo))
        partes.append(en_(pico_(479, w, h, d, O, ch, co), q, (0, 0, ladeo)))
    return pieza(*partes)


# ═════════════ EL PUENTE NEGRO ═════════════
def _piso_puente(ax):
    """Altura del camino (cubitos) a la distancia ax del centro (cubitos): 0 en la punta (88), 12 de 40 hacia adentro."""
    return 12 if ax <= 40 else 12 * (88 - ax) / 48


def puente_negro():
    """Costado de puente de sillares negros (44 × 11 × 3.4), hermano de PuenteLado: bocas al rojo vivo y pilares con brasero (carbones sin llama: la pone el juego)."""
    L = Zs(44, 9.5, 3.5, 481, bajo=2)
    G = L.gemelo(0.2)
    r = L.r
    x = -88
    while x < 88:
        t = 2 * int(round((_piso_puente(abs(x + 1)) + 10.4) / 2))
        L.cj(x, -8, -5, x + 2, t, 7, "basaltoG", 0.0)
        x += 2
    for a in range(-84, 88, 12):                                                     # almenas gastadas
        t = 2 * int(round((_piso_puente(abs(a + 2)) + 10.4) / 2))
        L.cj(a, t - 2, -8, a + 4, 40, 9, None)
    L.cj(14, 17, -8, 30, 40, 9, None), L.cj(18, 14, -8, 26, 40, 9, None), L.cj(20, 12, -8, 24, 40, 2, None), L.cj(-28, 19, -8, -20, 40, 0, None)    # el tramo mordido
    L.cj(-88, -8, -6, 88, -5, 7, "basaltoG", -0.5)
    bocas = hueco_arco(L, 0, -8, 20, 8, -8, 0) + hueco_arco(L, -66, -8, 12, 3, -8, 0) + hueco_arco(L, 66, -8, 12, 3, -8, 0)
    for s in (-1, 1):
        a, b = (34, 46) if s > 0 else (-46, -34)
        L.cj(a, -8, -7, b, 25, 7, "basaltoG", 0.2), L.cj(a - 1, 22, -7, b + 1, 25, 7, "basaltoG", 0.6)
    negra(L, (5, 7), (10, 20), grietas=3, mug=0)
    P = L.piel("frente")
    a, b = plano(P, 1)
    fondo = P.ok & (P.d >= L.cz - 1) & P.mats("basaltoG") & (b < 9)                  # el fondo de las bocas: al rojo vivo, de naranja (abajo) a vino (arriba)
    g = gordo(r, P.n, 2)
    P.mat(fondo, "lavaG", np.clip(3.2 - (b + 8) * 0.55 + (g - 0.5) * 1.6, -4, 4).astype(np.float32))
    P.luz(G, fondo & (b < -2.5 + (g > 0.7) * 2), "brasaG", surco=0)
    for cx, ya, w, gg, n in ((0, -12, 20, 4, 11), (-66, -9, 12, 3, 7), (66, -9, 12, 3, 7)):
        d = np.hypot(a - cx, b - ya)
        M = P.mats("basaltoG") & (P.d < L.cz - 1) & (b >= ya) & (d >= w - 1) & (d < w + gg + 3) & (b < 12)
        P.tono(M, 1.0)
        P.tono(M & (np.floor(np.arctan2(b - ya, a - cx) / (math.pi / n)) % 2 == 0), -0.9)
        P.mat(P.mats("basaltoG") & (P.d < L.cz - 1) & (d >= w - 1) & (d < w + 1.5) & (b >= ya), "lavaG", -2.0)      # el canto del arco, tomado por el calor
    P.tono(P.mats("basaltoG") & (b < -1) & (P.d < L.cz - 1), -1.2)
    for s in (-1, 1):
        cara_p(P, G, s * 40, 14, 10, ojos=False, mat=NEGRA)
        P.luz(G, P.rect(s * 40 - 3, 15, s * 40 - 1, 16) | P.rect(s * 40 + 1, 15, s * 40 + 3, 16), "brasaG", surco=0)
    cenefa(P, 11, -30, 30, -1.8)
    runas(P, G, [(-14.5, 1.2), (14.5, 1.2)], 1, vivos=(0,), sobre=NEGRA, tipos=(1, 2))
    Pb = L.piel("atras")
    cenefa(Pb, 15, -30, 30, -1.6)
    for s in (-1, 1):
        cara_p(Pb, G, s * 40, 17, 10, ojos=False, mat=NEGRA)
    brasa_p(P, G, -13, 4.5, 14, 0.5, -0.6, False, NEGRA), brasa_p(P, G, 18, 3, 12, -0.5, -0.5, False, NEGRA)
    ceniza(L, 0.5)
    polvo(L, sobre=NEGRA)
    filos(L, lados=CUATRO)
    L.sin_piso()
    en = (0, -0.4, -0.2)
    partes = [P_(L, en=en), P_(G, en=en)]
    for s, sem in ((-1, 484), (1, 487)):
        partes += brasero(sem, (s * 10, 6.15, -0.05), 4.75, 3.4, 1.2)
    return pieza(*partes)


# ═════════════ LA ESPADA PUENTE ═════════════
def ala(sem, pts, w0, w1, h0, h1, mat="bronceG", punta=True, cada=2.5, remate="oroViejoH"):
    """Ala de guarda: barra que sigue una curva acostada (pts en el plano XZ, studs) y se adelgaza; queda apoyada en y = 0. w = ancho, h = alto."""
    largo, f = curva(pts)
    L = Zs(w0 + 0.25, largo + 0.25, 2 * h0 + 0.5, sem, m=0.25)           # x = ancho, y = a lo largo, z = alto (0 … h0)
    L.B(-w0 / 2, 0, 0, w0 / 2, largo, h0, mat, 0.0)
    L.B(-w0 / 2, largo * 0.8, 0, w0 / 2, largo, h0, remate, 0.4)
    for y in (0.3, 0.55):
        L.B(-w0 / 2, largo * y, 0, w0 / 2, largo * y + 0.75, h0, remate, 0.2)
    if not punta:
        L.Q(-w0, largo - 0.75, -1, -w0 * 0.1, largo + 1, h0 + 1)
    P = L.piel("atras")                                                 # la cara de arriba
    a, b = AB(P)
    P.tono(P.mats(mat) & (np.abs(a) < 0.26), -1.6), P.tono(P.mats(mat) & (np.abs(np.abs(a) - 0.38) < 0.13), 1.0)
    manchas(L, "cardenillo", (mat,), 0.25, 7, ("atras", "der", "izq"))
    filos(L, lados=("atras", "der", "izq"))
    t, k = (lambda y: np.interp(y, [0, largo], [1.0, w1 / w0])), (lambda y: np.interp(y, [0, largo], [1.0, h1 / h0]))

    def g(x, y, z):
        px, pz, c, sn = f(y)
        return px - x * t(y) * c, z * k(y), pz - x * t(y) * sn          # (se voltea x para no dejar las caras al revés)
    dobla(L, g, cada)
    return sin_caras(L, "abajo", "frente")


def espada_puente():
    """Otra espada, tirada de plano sobre el río (24 × 4.5 × 70): se cruza caminando por su hoja. Punta a −Z. Cara de arriba plana a y = 1.7."""
    o = -7.0                                                          # z local = mundo − 7 (va de −35 a +35)
    Y = 1.75                                                          # con `en` baja 0.05: queda en 1.7
    # ── la hoja, con punta que se cierra de z = −23 a −28
    H = Zs(9, 2, 58, 491, m=0.25)
    H.B(-4, 0, -28, 4, Y, 24, "aceroG", 0.0)
    H.B(-4, 0, -28, -3, 0.5, 24, None), H.B(3, 0, -28, 4, 0.5, 24, None)                                             # el filo: bisel por abajo (arriba queda plano)
    H.Q(-4.5, -1, -14, -3.25, 3, -12), H.Q(3.5, -1, 5, 4.5, 3, 6.5), H.Q(3, -1, -19, 4.5, 3, -18), H.Q(-4.5, -1, 15, -3.5, 3, 16)
    G = H.gemelo(0.2)
    P = H.piel("arriba")
    a, b = AB(P)
    a, b = np.broadcast_to(a, P.n), np.broadcast_to(b, P.n)
    A = P.mats("aceroG")
    canal = (b > -21.5) & (b < 21.5)
    P.tono(A & (np.abs(a) < 1.0) & canal, -2.2)
    P.tono(A & (np.abs(a) >= 1.0) & (np.abs(a) < 1.25) & canal, 1.2)
    P.tono(A & (np.abs(a) < 1.25) & ((np.abs(b + 21.4) < 0.13) | (np.abs(b - 21.4) < 0.13)), -1.2)
    P.tono(A & (np.abs(a) > 3.5), 1.6), P.tono(A & (np.abs(np.abs(a) - 3.4) < 0.13), -1.0)
    P.tono(A & (b < -23) & (np.abs(a) < 0.3), 1.4)
    g = ruido3((*P.n, 1), (2, 16, 1), 5)[..., 0]
    P.tono(A & (g > 0.66) & (np.abs(a) >= 1.25), -1.0)
    runas(P, G, [(0, z) for z in (-18, -12, -6, 0, 6, 12, 18)], 2, vivos=(1, 4, 5), sobre=("aceroG",))
    for lado in ("der", "izq"):                                       # al rojo por la orilla de abajo, en medio (donde pasa la lava)
        Q = H.piel(lado)
        a, b = AB(Q)
        calor = np.clip(1 - np.abs(a) / 13, 0, 1)
        gq = gordo(H.r, Q.n, 2)
        rojo = Q.mats("aceroG") & (b < calor * 1.6 + (gq - 0.5) * 0.5)
        Q.mat(rojo, "lavaG", np.clip(3.5 - b * 3.2 - (1 - calor) * 2, -3, 4).astype(np.float32))
        Q.luz(G, rojo & (b < 0.5) & (calor > 0.45), "brasaG", surco=0)
    manchas(H, "oxido", ("aceroG",), 0.26, 10, ("arriba", "der", "izq"))
    ceniza(H, 0.16)
    filos(H, lados=("der", "izq"))
    afila = lambda z: np.interp(z, [-28, -25.5, -23], [0.05, 0.66, 1.0])
    doblar(H, lambda x, y, z: (x * afila(z), y, z), {2: [H.cz + L_q(H, -23), H.cz + L_q(H, -25.5)]})
    luces = G
    luces.dobla, luces.cortes, luces.caja = H.dobla, H.cortes, H.caja
    partes = [P4(H, (0, -0.05, 0)), P4(luces, (0, -0.05, 0))]
    # ── lo tieso: el centro de la guarda, el mango y el pomo (cabeza de león que mira al cielo)
    L = Zs(10, 4.75, 84, 492, m=0.25)
    G = L.gemelo(0.2)
    L.B(-4.5, 0, 23 + o, 4.5, 2, 26 + o, "oroViejoH", -0.3)
    L.B(-1.7, 0, 25.5 + o, 1.7, 2, 38 + o, "cueroG", 0.0)
    L.B(-2, 0, 31 + o, 2, 2.25, 32.5 + o, "telaG", 0.2)
    M = "oroViejoH"
    L.B(-2.25, 0, 37.5 + o, 2.25, 2.25, 38.5 + o, "bronceG", -0.4)
    L.B(-2.75, 0, 38.5 + o, 2.75, 3.5, 42 + o, M, 0.0)
    L.B(-1.5, 3.5, 38.75 + o, 1.5, 4.25, 40.75 + o, M, 0.6)          # hocico
    L.B(-0.75, 4.25, 38.75 + o, 0.75, 4.5, 39.5 + o, "bronceG", -1.5)
    L.B(-2.75, 3.5, 41 + o, -1.5, 4.25, 42 + o, M, 0.5), L.B(1.5, 3.5, 41 + o, 2.75, 4.25, 42 + o, M, 0.5)          # orejas
    P = L.piel("arriba")
    a, b = AB(P)
    b = b - o
    P.luz(G, RR(P, -2.6, 39.75 + o, -1.6, 40.5 + o) | RR(P, 1.6, 39.75 + o, 2.6, 40.5 + o), "turqG", surco=-2.5)     # ojos del león
    P.tono(P.mats("cueroG") & (np.floor(b * 2 + np.abs(a)) % 3 == 0), -2.0)
    dibujo(P, s_rombo(5, 1), 0, 24.5 + o, dt=-2.4, sobre=("oroViejoH",))
    for lado in ("der", "izq"):
        Q = L.piel(lado)
        a, b = AB(Q)
        Q.tono(Q.mats("cueroG") & (np.floor(a * 2) % 3 == 0), -2.0)
    ceniza(L, 0.12)
    filos(L, lados=TODO5)
    partes += [P4(L, (0, -0.05, -o)), P4(G, (0, -0.05, -o))]
    # ── las alas: echadas hacia el mango; la de −X entera y larga, la de +X quebrada
    partes.append(P4(ala(493, [(-3.8, 23.9), (-7.4, 24.2), (-10.4, 25.6), (-11.4, 28.2)], 2.6, 1.1, 2.0, 1.25), (0, -0.05, 0)))
    partes.append(P4(ala(494, [(3.8, 23.9), (7.2, 24.4), (9.6, 26.0)], 2.6, 1.7, 2.0, 1.6, punta=False, remate="bronceG"), (0, -0.05, 0)))
    return pieza(*partes)


# ═════════════ LA CARA DEL VOLCÁN ═════════════
def cara_volcan():
    """Cara colosal de piedra que vomita la lava (30 × 30 × 13). Espalda plana en z = 0; labio de abajo (pila) a y = 10 hasta z = −11."""
    L = Zs(30, 28, 26, 501, bajo=2, m=0.25)
    G = L.gemelo(0.2)
    N = "basaltoG"
    L.B(-13, -2, -8, 13, 23.5, 0, N, 0.0)                              # el cráneo
    L.B(-9, -2, -9, 9, 8.5, 0, N, -0.4)                                # el mentón
    L.B(-7, 8.5, -11, 7, 10, 0, N, 0.3)                                # el labio de abajo: la pila
    L.B(-7, 10, -11, -5.5, 11, -8, N, 0.5), L.B(5.5, 10, -11, 7, 11, -8, N, 0.5)
    L.B(-5.5, 6.5, -10, 5.5, 8.5, -9, N, 0.0)
    for s in (-1, 1):                                                  # los puños / colmillos de roca que flanquean
        a, b = sorted((s * 9, s * 14.5))
        L.B(a, -2, -13, b, 9, -8, N, -0.3)
        a, b = sorted((s * 9.75, s * 13.75))
        L.B(a, 9, -12.25, b, 12.5, -8, N, 0.1)
        a, b = sorted((s * 10.5, s * 13))
        L.B(a, 12.5, -11.5, b, 15, -8, "hueso", 0.0)
        a, b = sorted((s * 11, s * 12.5))
        L.B(a, 15, -10.75, b, 16.75, -8.5, "hueso", 0.8)
        a, b = sorted((s * 5.5, s * 12))
        L.B(a, 8.5, -9, b, 17, 0, N, 0.0)                              # mejillas
    L.Q(-5.5, 10, -8, 5.5, 17, -2.5)                                   # la boca
    L.B(-5.5, 9.5, -11, 5.5, 10, -2.5, "fuegoH")                       # lava encendida en la pila
    L.B(-5.5, 10, -3, 5.5, 13, -2.5, "fuegoH"), L.B(-4, 10, -3.5, 4, 11.5, -3, "fuegoHC")
    L.B(-7, 17, -9.5, 7, 18.25, -8, N, 0.5)                            # labio de arriba
    for a, b, h in ((-5.5, -4.25, 2.25), (-3.5, -2.5, 1.25), (2.5, 3.5, 1.25), (4.25, 5.5, 2.25)):
        L.B(a, 17 - h, -9, b, 17, -8.25, "hueso", 0.4)                 # dientes
    L.B(-3, 17.5, -11.5, 3, 21, -8, N, 0.6), L.B(-4.5, 17.5, -10.5, 4.5, 19.25, -8, N, 0.3), L.B(-2, 21, -10.5, 2, 23.5, -8, N, 0.8)     # nariz
    for s in (-1, 1):
        a, b = sorted((s * 4.5, s * 10.5))
        L.Q(a, 19.5, -8, b, 21.5, -7.25)                               # cuencas
        L.B(a, 19.5, -7.25, b, 21.5, -7, "lavaG", -1.5)
        a2, b2 = sorted((s * 5.5, s * 9.5))
        L.B(a2, 19.75, -7.5, b2, 21, -7.25, "fuegoH")
        a, b = sorted((s * 2, s * 12))
        L.B(a, 21.5, -10.5, b, 23.5, -8, N, 0.7)                       # cejas pesadas
        a, b = sorted((s * 9, s * 13.5))
        L.B(a, 20.5, -10, b, 22, -8, N, 0.4)
    L.B(-12, 23.5, -9.5, 12, 25, 0, "oroViejoH", -0.3)                 # la diadema
    # tocado de columnas de basalto
    r = L.r
    xs, x = [], -15.0
    for w, h, zf in ((2.5, 22, -6), (2.5, 25.5, -8), (3, 27, -9), (2.5, 26, -8.5), (3, 28, -9.5), (3, 27.25, -9), (3, 28, -9.5), (2.5, 26.5, -8.5), (3, 27.5, -9), (2.5, 25, -8), (2.5, 23, -6)):
        y0 = 25 if abs(x + w / 2) < 12 else 5
        L.B(x, y0, zf if y0 > 20 else -6.5, x + w, h, 0, N, float(r.uniform(-0.6, 0.6)))
        x += w
    L.Q(-15.5, 3, -7, -13, 7.5, -3), L.Q(6.5, 26, -10, 9.5, 29, -5), L.Q(-9, 0, -9.5, -6.5, 3, -8)
    negra(L, (8, 12), (12, 24), grietas=4, mug=8)
    P = L.piel("frente")
    a, b = AB(P)
    for cx in (-13.75, -11.25, -8.5, -5.75, -2.75, 0.25, 3.25, 6, 8.75, 11.5, 13.75):
        P.tono(P.mats(N) & (b > 25) & (np.abs(a - cx - 1.25) < 0.13), -2.4)
    P.tono(P.mats("oroViejoH") & (np.floor(a) % 3 == 0), -1.6)
    brasa_p(P, G, -10, 17, 22, 0.2, -1, True, (N,)), brasa_p(P, G, 9, 9, 18, -0.3, -1, True, (N,)), brasa_p(P, G, -3, 6, 16, 0.5, -0.8, False, (N,))
    brasa_p(P, G, 11, 19, 12, 0.3, -1, False, (N,))
    P.tono(RR(P, -1.75, 17.5, -0.75, 18.25) | RR(P, 0.75, 17.5, 1.75, 18.25), -3.0)                                  # fosas
    lab = P.mats(N) & (np.abs(a) < 7) & (b > 6.5) & (b < 10)
    P.mat(lab & (b > 9.4), "lavaG", 0.0)
    for lado in ("der", "izq"):
        Q = L.piel(lado)
        brasa_p(Q, G, -4, 16, 18, 0.3, -1, lado == "der", (N,))
    ceniza(L, 0.5)
    polvo(L, sobre=NEGRA)
    filos(L, lados=CUATRO)
    return pieza(P_(L.sin_piso()), P_(G))


# ═════════════ exportar ═════════════
TOPES = dict(PuertaRoja=1100, EspadaGigante=950, LanzaGigante=650, YelmoGigante=1300, EscudoGigante=850, HachaGigante=800, ManoGigante=950, TronoGigante=2000, PuenteNegro=850,
             EspadaPuente=750, CaraVolcan=1200)
MEDIDAS = dict(PuertaRoja=(42, 33, 9), EspadaGigante=(18, 56, 9), LanzaGigante=(14, 52, 9), YelmoGigante=(28, 26, 33), EscudoGigante=(32, 24, 17), HachaGigante=(28, 36, 10),
               ManoGigante=(20, 23, 17), TronoGigante=(48, 46, 24), PuenteNegro=(44, 10, 3.4), EspadaPuente=(24, 4.5, 70), CaraVolcan=(30, 30, 13))       # en studs DEL JUEGO
# (PuenteNegro: el fuego lo pone el juego; la piedra con sus carbones llega a 7.9)
PIEZAS = {"PuertaRoja": puerta_roja, "EspadaGigante": espada_gigante, "LanzaGigante": lanza_gigante, "YelmoGigante": yelmo_gigante, "EscudoGigante": escudo_gigante,
          "HachaGigante": hacha_gigante, "ManoGigante": mano_gigante, "TronoGigante": trono_gigante, "PuenteNegro": puente_negro, "EspadaPuente": espada_puente, "CaraVolcan": cara_volcan}


def revisar_g(ficha):
    """Medidas en studs del juego (el modelo crece ×2) y triángulos contra el tope."""
    t = {}
    for z in ficha["piezas"]:
        n = z["nombre"].split("_luz")[0]
        a = t.setdefault(n, dict(tri=0, lo=[9e9] * 3, hi=[-9e9] * 3))
        a["tri"] += z["triangulos"]
        for i in range(3):
            a["lo"][i] = min(a["lo"][i], 2 * (z["centro"][i] - z["tam"][i] / 2))
            a["hi"][i] = max(a["hi"][i], 2 * (z["centro"][i] + z["tam"][i] / 2))
    mal = []
    for n, a in t.items():
        tam = [h - l for l, h in zip(a["lo"], a["hi"])]
        print(f"  {n:14s} {a['tri']:5d}/{TOPES[n]:5d} {'  ' if a['tri'] <= TOPES[n] else '¡¡'} " + " × ".join(f"{v:5.2f}" for v in tam)
              + "   x[%.2f,%.2f] y[%.2f,%.2f] z[%.2f,%.2f]" % (a["lo"][0], a["hi"][0], a["lo"][1], a["hi"][1], a["lo"][2], a["hi"][2]))
        for e, (v, q) in enumerate(zip(tam, MEDIDAS[n])):
            if abs(v - q) > q * 0.05:
                mal.append(f"{n}: {'xyz'[e]} mide {v:.2f}, se pidió {q}")
        if a["tri"] > TOPES[n]:
            mal.append(f"{n}: {a['tri']} triángulos, tope {TOPES[n]}")
    print("\n".join(["REVISAR:"] + mal) if mal else "medidas y triángulos: bien")
    print(f"  mallas: {len(ficha['piezas'])}, triángulos: {ficha['triangulos']}")


# ───────────── choques: cajas para el juego (studs del juego, frente −Z; giro en grados = `Orientation` de Roblox) ─────────────
def choques():
    """{pieza: [(qué, tipo, centro, medida, giro)]}. tipo: piso (se pisa), muro (tapa el paso), alto (arriba de donde llega el jugador: sólo tiros y cámara; se puede ahorrar)."""
    def rec(x0, y0, z0, x1, y1, z1):                                 # caja derecha, por sus esquinas
        return tuple((a + b) / 2 for a, b in ((x0, x1), (y0, y1), (z0, z1))), (x1 - x0, y1 - y0, z1 - z0), (0, 0, 0)

    def loc(E, giro, x0, y0, z0, x1, y1, z1):                        # caja escrita en las medidas de una parte girada en E
        c, t, _ = rec(x0, y0, z0, x1, y1, z1)
        return tuple(float(v) for v in girado(tuple(E[i] + c[i] for i in range(3)), E, giro)), t, giro

    def tramo(x0, y0, x1, y1, grueso, z0, z1):                       # barra ladeada en el plano XY, de un punto a otro
        return ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (grueso, math.hypot(x1 - x0, y1 - y0), z1 - z0), (0, 0, -math.degrees(math.atan2(x1 - x0, y1 - y0)))

    def acostada(x0, z0, x1, z1, ancho, y0, y1):                     # barra acostada en el plano XZ
        return ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (math.hypot(x1 - x0, z1 - z0), y1 - y0, ancho), (0, -math.degrees(math.atan2(z1 - z0, x1 - x0)), 0)
    T = {}

    def pon(n, que, tipo, caja):
        T.setdefault(n, []).append((que, tipo, *caja))
    lados = ((-1, "−X"), (1, "+X"))
    # ── PuertaRoja
    for s, e in lados:
        n = "PuertaRoja"
        pon(n, f"basa {e}", "muro", rec(min(s * 12, s * 21), 0, -4.5, max(s * 12, s * 21), 2, 4.5))
        pon(n, f"basa {e}, arriba", "muro", rec(min(s * 12.5, s * 20.75), 2, -4, max(s * 12.5, s * 20.75), 5.5, 4))
        pon(n, f"braseros {e}", "muro", rec(min(s * 15, s * 18.5), 5.5, -4.5, max(s * 15, s * 18.5), 7.25, 4.5))
        pts = [(17.5, 5.5), (17.0, 11.0), (16.0, 16.5), (13.6, 22.5), (10.3, 27.7), (2.0, 32.5)] if s < 0 else [(17.4, 5.5), (16.8, 11.0), (15.3, 16.5), (12.6, 22.0), (9.4, 26.0), (1.9, 29.4)]
        for i in range(5):
            (xa, ya), (xb, yb) = pts[i], pts[i + 1]
            pon(n, f"colmillo {e}, tramo {i + 1} (y {ya:g}–{yb:g})", "muro" if i < 2 else "alto", tramo(s * xa, ya, s * xb, yb, (6.4, 6.0, 5.6, 5.0, 3.8 if s < 0 else 3.2)[i], *((-2.8, 2.8), (-2.6, 2.6), (-2.25, 2.25), (-1.9, 1.9), (-1.4, 1.4))[i]))
    # ── EspadaGigante
    n, E, gi = "EspadaGigante", (-5.0, 0, 0), (0, 0, -14)
    pon(n, "hoja", "muro", loc(E, gi, -4, -1, -1.2, 4, 37, 1.2))
    pon(n, "losas del pie", "piso", rec(-11.75, 0, -3.5, 1.5, 1.25, 4.25))
    pon(n, "guarda", "alto", loc(E, gi, -5.5, 36.5, -1.75, 5.5, 40.5, 1.75))
    pon(n, "ala −X", "alto", loc(E, gi, -8, 40.5, -1.25, -5, 45, 1.25))
    pon(n, "mango", "alto", loc(E, gi, -1.5, 40.5, -1.5, 1.5, 50, 1.5))
    pon(n, "pomo", "alto", loc(E, gi, -3.25, 50, -2.5, 3.25, 56.5, 2.25))
    # ── LanzaGigante
    n, E, gi = "LanzaGigante", (7.0, 0, 0), (0, 0, 16)
    pon(n, "cubo", "muro", loc(E, gi, -1.9, -1, -1.9, 1.9, 6, 1.9))
    pon(n, "asta (toda)", "muro", loc(E, gi, -1.15, 6, -1.15, 1.15, 54, 1.15))
    pon(n, "losas del pie", "piso", rec(3, 0, -4, 11, 1.25, 3.75))
    # ── YelmoGigante
    n = "YelmoGigante"
    for s, e in lados:
        q = lambda x0, y0, z0, x1, y1, z1: rec(min(s * x0, s * x1), y0, z0, max(s * x0, s * x1), y1, z1)
        pon(n, f"pared {e}, frente", "muro", q(8.6, 0, -14, 10.4, 10, 5))
        pon(n, f"pared {e}, atrás", "muro", q(8.1, 0, 5, 9.6, 10, 14.5))
        pon(n, f"carrillera {e}", "muro", q(5.5, 0, -16.5, 10.1, 11.5, -14))
    pon(n, "cara: frente y ceño", "muro", rec(-8.6, 11.8, -16.5, 8.6, 15, -14))
    pon(n, "cara: frente, arriba", "alto", rec(-6.2, 15, -16.25, 6.2, 18, -13))
    pon(n, "cara: nasal", "muro", rec(-1.4, 10.4, -16.5, 1.4, 11.8, -14.4))
    for s, e in lados:
        pon(n, f"techo {e}, frente", "alto", tramo(s * 9.6, 10, s * 5.2, 18.3, 1.8, -14, 5))
        pon(n, f"techo {e}, medio", "alto", tramo(s * 9.0, 10, s * 4.9, 16.6, 1.6, 5, 10.75))
        pon(n, f"techo {e}, atrás", "alto", tramo(s * 8.3, 9.8, s * 4.5, 14.2, 1.4, 10.75, 15.25))
    pon(n, "techo, frente", "alto", rec(-5.2, 17.5, -13, 5.2, 19.4, 5))
    pon(n, "techo, medio", "alto", rec(-4.9, 15.9, 5, 4.9, 17.9, 10.75))
    pon(n, "techo, atrás", "alto", rec(-4.5, 13, 10.75, 4.5, 15.2, 16))
    pon(n, "crin", "alto", rec(-1, 19, -13.5, 1, 24.5, 14))
    pon(n, "cuerno +X, abajo", "alto", tramo(9.6, 11.4, 13.0, 16.6, 3.6, -5.6, -1.6))
    pon(n, "cuerno +X, arriba", "alto", tramo(13.0, 16.6, 11.4, 25.0, 2.0, -6.4, -3.6))
    pon(n, "cuerno −X, quebrado", "alto", tramo(-9.6, 11.4, -12.6, 15.6, 3.6, -5.4, -1.6))
    # ── EscudoGigante (el disco, en cuatro tablones que siguen su vuelta; sin el pedazo arrancado)
    n, E, gi = "EscudoGigante", (0.0, -3.2, -8.5), (32, 0, 0)
    pon(n, "disco, orilla de abajo", "muro", loc(E, gi, -9.5, 3, -1, 9.5, 6, 1.25))
    pon(n, "disco, abajo", "muro", loc(E, gi, -13, 6, -1, 13, 10.5, 1.25))
    pon(n, "disco, en medio", "muro", loc(E, gi, -16, 10.5, -1, 16, 20.5, 1.25))
    pon(n, "disco, arriba", "muro", loc(E, gi, -7, 20.5, -1, 13, 26, 1.25))
    pon(n, "disco, hasta arriba", "alto", loc(E, gi, -5, 26, -1, 8.5, 31.5, 1.25))
    pon(n, "cara de fiera", "muro", loc(E, gi, -5.5, 9, -2.75, 5.5, 20, -1))
    pon(n, "peña, abajo", "muro", rec(3.5, 0, 2.5, 13.5, 6, 8.5))
    pon(n, "peña, en medio", "muro", rec(4.5, 6, 2.5, 13.5, 12.5, 8.5))
    pon(n, "peña, frente", "muro", rec(6.5, 0, 1.5, 12, 5, 2.5))
    pon(n, "peña, arriba", "muro", rec(5.5, 12.5, 4.5, 12.5, 17.5, 8.5))
    pon(n, "peña, punta", "alto", rec(7, 17.5, 6.5, 11.5, 20.5, 8.5))
    # ── HachaGigante
    n, E, gi = "HachaGigante", (-6.6, 10.75, 0.0), (0, 0, -38)
    pon(n, "hoja, cuello", "muro", loc(E, gi, 2.5, -4, -1.2, 5.5, 4, 1.2))
    pon(n, "hoja, en medio", "muro", loc(E, gi, 5.5, -9, -1.1, 11.25, 9, 1.1))
    pon(n, "hoja, filo", "muro", loc(E, gi, 11.25, -6, -0.75, 14.25, 6, 0.75))
    pon(n, "ojo", "muro", loc(E, gi, -2.5, -4.25, -2, 2.5, 4.25, 2))
    pon(n, "pico de atrás", "muro", loc(E, gi, -7.5, -1.0, -0.8, -2.5, 1.1, 0.8))
    pon(n, "mango", "muro", loc(E, gi, -2.0, 4.25, -1.35, 1.15, 31, 1.35))
    pon(n, "losas del pie", "piso", rec(-10.5, 0, -4.25, 8.5, 1.25, 4.25))
    # ── ManoGigante
    n = "ManoGigante"
    pon(n, "muñeca y brazalete", "muro", rec(-6.1, 0, -3.6, 5.1, 6.1, 4.1))
    pon(n, "palma", "muro", rec(-7.0, 6.1, -2.4, 6.0, 14.75, 3.1))
    for que, E, gi, lg in (("dedo de −X", (-5.7, 13.4, 0.6), (0, 0, 17), 10.2), ("dedo del anillo", (-2.3, 14.0, 0.6), (-4, 0, 6), 11.4), ("dedo de en medio", (1.2, 14.0, 0.6), (-5, 0, -5), 11.7), ("dedo de +X", (4.6, 13.4, 0.6), (-2, 0, -16), 10.8)):
        k = lg / 11.0
        pon(n, que, "alto", loc(E, gi, -1.6, 0.5, -1.3 * k, 1.6, 6.6 * k, 2.0 * k))
        pon(n, que + ", garra", "alto", loc(E, gi, -1.35, 5.4 * k, -6.2 * k, 1.35, 9.0 * k, -1.3 * k))
    E, gi, k = (4.2, 7.7, 0.0), (-8, 24, -52), 10.8 / 11
    pon(n, "pulgar", "muro", loc(E, gi, -1.6, 1.0, -1.5, 1.6, 6.6 * k, 1.8))
    pon(n, "pulgar, garra", "muro", loc(E, gi, -1.35, 6.0 * k, -5.2 * k, 1.35, 9.4 * k, -1.3))
    pon(n, "losas del pie", "piso", rec(-8.5, 0, -5.75, 7.75, 1.25, 7.25))
    # ── TronoGigante
    n = "TronoGigante"
    pon(n, "escalón 1", "piso", rec(-24, 0, -12, 24, 2, 12))
    pon(n, "escalón 2", "piso", rec(-20, 2, -8, 20, 4, 12))
    pon(n, "escalón 3", "piso", rec(-16, 4, -4, 16, 6, 12))
    pon(n, "asiento", "piso", rec(-16, 6, 0, 16, 8, 12))
    for s, e in lados:
        pon(n, f"brazo {e}", "muro", rec(min(s * 12, s * 16), 8, -0.5, max(s * 12, s * 16), 14, 8))
    pon(n, "respaldo", "muro", rec(-16, 8, 7.75, 16, 30, 12))
    pon(n, "arma recargada −X", "muro", loc((-19.6, 1.5, 10.5), (6, 0, 20), -0.9, 0, -0.5, 0.9, 9, 0.5))
    pon(n, "arma recargada +X", "muro", loc((18.5, 3, 11), (-8, 0, -14), -0.9, 0, -0.5, 0.9, 9, 0.5))
    for s, e in lados:
        pon(n, f"costillas {e}", "alto", rec(min(s * 16, s * 20.5), 11, 9.25, max(s * 16, s * 20.5), 30, 10.75))
    pon(n, "cabeza", "alto", rec(-9.25, 30, 7.25, 9.25, 38.5, 12))
    pon(n, "corona", "alto", loc((0, 38.5, 9.5), (0, 0, 4), -9.75, 0, -2.75, 9.75, 4.5, 2.5))
    # ── PuenteNegro (y = 0 es el camino en tierra)
    n = "PuenteNegro"
    pon(n, "pretil plano", "muro", rec(-7.5, -2.1, -1.4, 7.5, 5.4, 1.7))
    for s, e in lados:
        c = math.degrees(math.atan2(3, 12))
        cx, cy = 17.25, (17.25 - 22) * -0.25 + 2.5                                              # el filo de arriba sigue al piso, 2.5 más alto
        h = 4.4
        q = math.radians(c)
        pon(n, f"pretil en rampa {e}", "muro", ((s * (cx - h / 2 * math.sin(q)), cy - h / 2 * math.cos(q), 0.15), (9.9, h, 3.1), (0, 0, -s * c)))
        pon(n, f"pilar {e}", "muro", rec(min(s * 7.5, s * 12.5), -2.1, -1.8, max(s * 7.5, s * 12.5), 7.4, 1.7))
    # ── EspadaPuente
    n = "EspadaPuente"
    pon(n, "hoja (se camina)", "piso", rec(-4, 0, -23, 4, 1.7, 23))
    pon(n, "punta, primer tramo", "piso", rec(-3.3, 0, -25.5, 3.3, 1.7, -23))
    pon(n, "punta, segundo tramo", "piso", rec(-1.5, 0, -27.5, 1.5, 1.7, -25.5))
    pon(n, "guarda, centro", "piso", rec(-4.5, 0, 23, 4.5, 1.95, 26))
    pon(n, "guarda, ala −X", "piso", acostada(-10.2, 25.4, -4.4, 24.0, 2.0, 0, 1.75))
    pon(n, "guarda, punta del ala −X", "piso", acostada(-11.4, 28.4, -10.2, 25.4, 1.3, 0, 1.4))
    pon(n, "guarda, ala +X", "piso", acostada(4.4, 24.0, 9.4, 25.8, 2.0, 0, 1.8))
    pon(n, "mango", "piso", rec(-1.7, 0, 26, 1.7, 2, 38))
    pon(n, "pomo", "muro", rec(-2.75, 0, 38, 2.75, 3.5, 42))
    # ── CaraVolcan
    n = "CaraVolcan"
    pon(n, "cuerpo, abajo", "muro", rec(-13, -2, -8, 13, 8.5, 0))
    pon(n, "mentón", "muro", rec(-9, -2, -9, 9, 8.5, -8))
    pon(n, "labio de abajo (pila)", "muro", rec(-7, 8.5, -11, 7, 10, 0))
    for s, e in lados:
        q = lambda x0, y0, z0, x1, y1, z1: rec(min(s * x0, s * x1), y0, z0, max(s * x0, s * x1), y1, z1)
        pon(n, f"columna {e}", "muro", q(9, -2, -13, 14.5, 9, -8))
        pon(n, f"columna {e}, arriba", "muro", q(9.75, 9, -12.25, 13.75, 12.5, -8))
        pon(n, f"colmillo {e}", "muro", q(10.5, 12.5, -11.5, 13, 16, -8))
        pon(n, f"mejilla {e}", "muro", q(5.5, 8.5, -9, 13, 17, 0))
        pon(n, f"costado {e}", "muro", q(13, 5, -6.5, 15, 22.5, 0))
    pon(n, "fondo de la boca", "muro", rec(-5.5, 10, -2.5, 5.5, 17, 0))
    pon(n, "labio de arriba y ojos", "alto", rec(-13, 17, -8.5, 13, 21.5, 0))
    pon(n, "nariz", "alto", rec(-3.5, 17.5, -11.25, 3.5, 21.5, -8.5))
    pon(n, "cejas y diadema", "alto", rec(-12.25, 21.5, -10, 12.25, 25, 0))
    pon(n, "tocado", "alto", rec(-12, 25, -8.75, 12, 27.5, 0))
    return T


def tabla_choques():
    """La tabla en Markdown (y sal/Gigantes_choques.json, para que la lea un programa)."""
    import json
    T = choques()
    f = lambda v: "(" + ", ".join(f"{round(float(x), 2) + 0:g}".replace("-", "−") for x in v) + ")"
    r = []
    for n in PIEZAS:
        r += [f"### {n}", "| bloque | tipo | centro (x, y, z) | medida (x, y, z) | giro (x, y, z)° |", "|---|---|---|---|---|"]
        r += [f"| {q} | {t} | {f(c)} | {f(m)} | {f(g) if any(abs(x) > 1e-6 for x in g) else '0'} |" for q, t, c, m, g in T[n]]
        r.append("")
    open("sal/Gigantes_choques.json", "w").write(json.dumps({n: [dict(que=q, tipo=t, centro=[round(float(x), 3) for x in c], medida=[round(float(x), 3) for x in m], giro=[round(float(x), 3) for x in g])
                                                                 for q, t, c, m, g in v] for n, v in T.items()}, ensure_ascii=False, indent=1))
    return "\n".join(r)


# De qué es cada bloque, por si el modelo no llega: Negra (piedra), Hueso, Acero, Bronce o Madera. Gana el primero con que empiece su nombre.
DE = {"PuertaRoja": [("colmillo", "H"), ("", "N")], "EspadaGigante": [("hoja", "A"), ("losas", "N"), ("mango", "M"), ("", "B")],
      "LanzaGigante": [("asta", "M"), ("losas", "N"), ("", "B")], "YelmoGigante": [("cuerno", "H"), ("", "B")],
      "EscudoGigante": [("peña", "N"), ("", "B")], "HachaGigante": [("mango", "M"), ("losas", "N"), ("", "A")],
      "ManoGigante": [("muñeca", "B"), ("losas", "N"), ("", "H")], "TronoGigante": [("arma", "A"), ("", "N")], "PuenteNegro": [("", "N")],
      "EspadaPuente": [("hoja", "A"), ("punta, ", "A"), ("mango", "M"), ("", "B")], "CaraVolcan": [("colmillo", "H"), ("", "N")]}
ALTO_SI = {"YelmoGigante": ("techo", "cara")}                  # de lo que queda arriba de donde se llega, sólo el techo del yelmo hace falta


def choques_luau(ruta):
    """Los choques que usa el juego. Las gradas del trono no: van con el piso (EscenarioRoja.trono)."""
    def n(v):
        t = f"{round(round(float(v), 3), 2):.2f}".rstrip("0").rstrip(".")
        return "0" if t in ("-0", "") else t
    r = ["--!strict", "-- Con qué se choca en lo que dejaron los gigantes. Lo escribe `modelos/gigantes.py choques` midiendo la pieza esculpida: no se corrige a mano.",
         "-- Cada renglón: de qué es (Negra, Hueso, Acero, Bronce o Madera; sólo se ve si su modelo no llega), su centro (x, y, z), su medida (x, y, z)",
         "-- y su giro en grados (x, y, z), todo respecto al origen de la pieza y con su frente hacia −Z.", "local Choques: { [string]: { { any } } } = {"]
    for pieza, bloques in choques().items():
        r.append(f"\t{pieza} = {{")
        for que, tipo, centro, medida, giro in bloques:
            if (tipo == "alto" and not que.startswith(ALTO_SI.get(pieza, ("·",)))) or (pieza == "TronoGigante" and tipo == "piso"):
                continue
            de = next(k for t, k in DE[pieza] if que.startswith(t))
            r.append(f'\t\t{{ "{de}", ' + ", ".join(n(v) for v in (*centro, *medida, *giro)) + f" }}, -- {que}")
        r.append("\t},")
    open(ruta, "w", encoding="utf8").write("\n".join(r + ["}", "", "return Choques", ""]))


# ───────────── comprobación de lo ya escrito (lee el .glb, en el sentido del juego: studs del juego, frente −Z) ─────────────
def leer_glb(ruta):
    """{malla: (triángulos (n,3,3), normales (n,3,3))} y la lista de texturas (ancho, alto)."""
    import io, json, struct
    from PIL import Image
    d = open(ruta, "rb").read()
    nj = struct.unpack("<I", d[12:16])[0]
    g, b = json.loads(d[20:20 + nj]), d[20 + nj + 8:]

    def lee(i, t, k):
        a = g["accessors"][i]
        return np.frombuffer(b, t, a["count"] * k, g["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, k)
    T = {}
    for nodo in g["nodes"]:
        pr = g["meshes"][nodo["mesh"]]["primitives"][0]
        I = lee(pr["indices"], np.uint32, 1).reshape(-1, 3)
        V = (lee(pr["attributes"]["POSITION"], np.float32, 3) + np.array(nodo["translation"])) * [-1, 1, -1] * 2
        N = lee(pr["attributes"]["NORMAL"], np.float32, 3) * [-1, 1, -1]
        T[nodo["name"]] = (V[I], N[I])
    im = []
    for q in g.get("images", []):
        v = g["bufferViews"][q["bufferView"]]
        im.append(Image.open(io.BytesIO(b[v["byteOffset"]:v["byteOffset"] + v["byteLength"]])).size)
    return T, im


def recorta(T, lo, hi):
    """Los pedazos de triángulo que caen dentro de la caja lo…hi: devuelve sus puntos (lista de polígonos)."""
    sale = []
    lo, hi = np.array(lo, float), np.array(hi, float)
    toca = np.all(T.max(1) > lo, 1) & np.all(T.min(1) < hi, 1)
    for t in T[toca]:
        P = [q for q in t.astype(float)]
        for e in range(3):
            for s, v in ((1, lo[e]), (-1, -hi[e])):
                Q = []
                for i in range(len(P)):
                    a, b = P[i], P[(i + 1) % len(P)]
                    da, db = s * a[e] - v, s * b[e] - v
                    if da >= 0:
                        Q.append(a)
                    if (da > 0) != (db > 0) and da != db:
                        Q.append(a + (b - a) * (da / (da - db)))
                P = Q
                if not P:
                    break
            if not P:
                break
        if len(P) >= 3:
            P = np.array(P)
            if np.linalg.norm(np.cross(P[1:-1] - P[0], P[2:] - P[0]).sum(0)) > 0.002:
                sale.append(P)
    return sale


# Dónde pone el juego su fuego: (cuál, centro x, orilla y, centro z, ancho y fondo del tazón por dentro), en studs del juego respecto al origen de la pieza.
BRASEROS = dict(PuertaRoja=[(f"{e}, {c}", s * 16.75, 6.0, z, 3.0, 0.5) for s, e in ((-1, "−X"), (1, "+X")) for z, c in ((-4.0, "al frente"), (4.0, "atrás"))],
                PuenteNegro=[(e, s * 10.0, 7.4, -0.05, 4.5, 3.0) for s, e in ((-1, "−X"), (1, "+X"))])


def carbon_medido(V, x, y, z, w, d):
    """Mide en el .glb un brasero: (orilla, lo más bajo, el promedio y lo más alto de sus carbones). V = triángulos de la pieza."""
    A = V[np.all(V[..., 1] > y - 0.6, 1) & np.all(V[..., 1] < y + 8, 1) & (np.abs(V[..., 0] - x).min(1) < w) & (np.abs(V[..., 2] - z).min(1) < d + 0.5)]
    u, v = A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]
    det = u[:, 0] * v[:, 2] - u[:, 2] * v[:, 0]
    A, u, v, det = [q[np.abs(det) > 1e-6] for q in (A, u, v, det)]

    def arriba(px, pz):
        qx, qz = px - A[:, 0, 0], pz - A[:, 0, 2]
        s, t = (qx * v[:, 2] - qz * v[:, 0]) / det, (u[:, 0] * qz - u[:, 2] * qx) / det
        ok = (s > -1e-3) & (t > -1e-3) & (s + t < 1.001)
        return (A[:, 0, 1] + s * u[:, 1] + t * v[:, 1])[ok].max(initial=-99.0)
    dentro = np.array([arriba(x + i, z + j) for i in np.arange(-w / 2 + 0.125, w / 2, 0.25) for j in np.arange(-d / 2 + 0.125, d / 2, 0.25)])
    orilla = [arriba(x + sx * (w / 2 + 0.125), z + j) for sx in (-1, 1) for j in np.arange(-d / 2 + 0.125, d / 2, 0.25)]
    return float(np.median(orilla)), float(dentro.min()), float(dentro.mean()), float(dentro.max())


def comprobar(ruta):
    """Huecos libres, escalones, caminos, topes, nombres, texturas y caras al derecho. Imprime cada renglón con «bien» o «¡¡ MAL»."""
    T, im = leer_glb(ruta)
    Z = {}
    for n, (V, _) in T.items():
        Z.setdefault(n.split("_luz")[0], []).append(V)
    Z = {n: np.concatenate(v) for n, v in Z.items()}
    malos = []

    def di(ok, texto):
        print(("  bien   " if ok else "  ¡¡ MAL ") + texto)
        if not ok:
            malos.append(texto)

    def libre(n, lo, hi, que):
        P = recorta(Z[n], np.array(lo) + 0.05, np.array(hi) - 0.05)
        if P:
            Q = np.concatenate(P)
            que += f"  → estorba en x[{Q[:, 0].min():.2f},{Q[:, 0].max():.2f}] y[{Q[:, 1].min():.2f},{Q[:, 1].max():.2f}] z[{Q[:, 2].min():.2f},{Q[:, 2].max():.2f}]"
        di(not P, f"{n}: {que}")

    def techo(n, lo, hi):
        """Lo más alto dentro de la columna."""
        P = recorta(Z[n], lo, hi)
        return max((q[:, 1].max() for q in P), default=-99)

    def piso(n, y, x0, x1, z0, z1, que, sobra=0.1):
        """La cara de arriba está a `y` en toda el área y nada sobresale más de `sobra`."""
        t = techo(n, (x0 + 0.02, y - 0.5, z0 + 0.02), (x1 - 0.02, y + 20, z1 - 0.02))
        A = 0.0                                                    # área plana que sí está a esa altura
        for q in recorta(Z[n], (x0, y - 0.06, z0), (x1, y + sobra, z1)):
            if np.ptp(q[:, 1]) < 0.03:
                c = np.cross(q[1:-1] - q[0], q[2:] - q[0]).sum(0)
                A += max(0.0, abs(c[1]) / 2)
        lleno = A / ((x1 - x0) * (z1 - z0))
        di(t <= y + sobra + 0.02 and lleno > 0.97, f"{n}: {que}: lo más alto {t:.2f} (piso a {y}), {min(1, lleno) * 100:.0f} % plano")

    di(set(Z) == set(PIEZAS), f"nombres exactos ({len(Z)} de {len(PIEZAS)})" + ("" if set(Z) == set(PIEZAS) else f": faltan {sorted(set(PIEZAS) - set(Z))}, sobran {sorted(set(Z) - set(PIEZAS))}"))
    di(len(im) == 2 and max(im[0] + im[1]) <= 1024, f"una sola hoja de textura (color y, aparte, brillo/metal, como en Hitos): {im}")
    for n, V in Z.items():
        di(len(V) <= TOPES[n], f"{n}: {len(V)} triángulos de {TOPES[n]}")
    alr = 0
    for n, (V, N) in T.items():
        g = np.cross(V[:, 1] - V[:, 0], V[:, 2] - V[:, 0])
        alr += int(((g * N.mean(1)).sum(1) < 0).sum())
    di(alr == 0, f"caras al revés: {alr}")
    if "PuertaRoja" in Z:
        libre("PuertaRoja", (-12, 0.05, -9), (12, 17, 9), "paso libre 24 × 17")
    if "YelmoGigante" in Z:
        libre("YelmoGigante", (-5, 0.05, -20), (5, 10, 20), "bocas y pasillo 10 × 10 de punta a punta, sin escalón")
        libre("YelmoGigante", (-7, 0.05, -9), (7, 8, 9), "por dentro 14 de ancho hasta y = 8")
        libre("YelmoGigante", (-4, 0.05, -9), (4, 11, 9), "por dentro 11 de alto en medio")
    if "EscudoGigante" in Z:
        libre("EscudoGigante", (-12, 0, 2), (0, 8, 9.2), "hueco de atrás 12 × 8, x −12 … 0, z +2 … +9.2")
        libre("EscudoGigante", (-16.6, 0, 2), (3.45, 8, 9.2), "el hueco entero: x −16.5 … +3.45 (abierto por −X y por +Z)")
    if "TronoGigante" in Z:
        for y, x, z0, z1, q in ((2, 24, -12, -8, "primer escalón"), (4, 20, -8, -4, "segundo escalón"), (6, 16, -4, 0, "tercer escalón"), (8, 12, 0, 8, "asiento")):
            piso("TronoGigante", y, -x, x, z0, z1 - (0.5 if y == 6 else 0.6 if y == 8 else 0), q)
        for s in (-1, 1):
            piso("TronoGigante", 2, min(s * 20, s * 24), max(s * 20, s * 24), -8, 0, f"primer escalón, costado {'−+'[s > 0]}X")
            piso("TronoGigante", 4, min(s * 16, s * 20), max(s * 16, s * 20), -4, 0, f"segundo escalón, costado {'−+'[s > 0]}X")
            t = techo("TronoGigante", (min(s * 12.05, s * 15.95), 8, 0.05), (max(s * 12.05, s * 15.95), 30, 6))
            di(abs(t - 14) < 0.6, f"TronoGigante: brazo {'−+'[s > 0]}X llega a y = {t:.2f} (se pidió 14)")
        libre("TronoGigante", (-12, 8.1, 0), (12, 30, 7.4), "sobre el asiento, despejado hasta y = 30 y hasta z = 7.4")
        libre("TronoGigante", (-16, 6.1, -4), (16, 40, -0.5), "sobre el tercer escalón (las cabezas de los brazos salen 0.5)")
    if "PuenteNegro" in Z:
        V = Z["PuenteNegro"]
        for x, y in ((21, 0.25), (16, 1.5), (13.4, 2.15), (3, 3), (0, 3)):
            t = [techo("PuenteNegro", (s * x - 0.4, y, -1.9), (s * x + 0.4, 30, 1.75)) for s in (-1, 1)]
            di(all(y + 2.0 <= v <= y + 3.0 for v in t), f"PuenteNegro: pretil en x = ±{x}: {t[0]:.2f} y {t[1]:.2f} (camino a {y}, se pidió +2.6)")
        di(V[..., 2].max() <= 1.72, f"PuenteNegro: espalda en z = {V[..., 2].max():.2f}")
    if "EspadaPuente" in Z:
        piso("EspadaPuente", 1.7, -3.5, 3.5, -23, 23, "hoja plana")
        t = techo("EspadaPuente", (-14, 0, 23), (14, 9, 27.5))
        print(f"         EspadaPuente: la guarda llega a y = {t:.2f}; mango {techo('EspadaPuente', (-3, 0, 28), (3, 9, 38)):.2f}; pomo {techo('EspadaPuente', (-6, 0, 41.2), (6, 9, 60)):.2f}")
    if "CaraVolcan" in Z:
        libre("CaraVolcan", (-5.5, 10.1, -13.2), (5.5, 14.7, -5), "boca libre de 11 de ancho, y 10 … 14.7 (de ahí a 17 cuelgan los colmillos)")
        t = techo("CaraVolcan", (-4.5, 8, -11), (4.5, 12, -7))
        di(abs(t - 10) < 0.15, f"CaraVolcan: labio de abajo a y = {t:.2f} hasta z = −11")
        di(Z["CaraVolcan"][..., 2].max() <= 0.02, f"CaraVolcan: espalda en z = {Z['CaraVolcan'][..., 2].max():.2f}")
    for n, lista in BRASEROS.items():
        for cual, x, y, z, w, d in lista if n in Z else []:
            o, bajo, medio, alto = carbon_medido(Z[n], x, y, z, w, d)
            di(abs(o - y) < 0.02 and -0.3 <= bajo - y and y <= medio and alto <= y + 0.51, f"{n}: brasero {cual}: orilla {o:.2f}, carbones de {bajo:.2f} a {alto:.2f} (promedio {medio:.2f}), sin llama encima")
    print("\nTODO BIEN" if not malos else f"\n{len(malos)} cosas MAL")
    return malos


if __name__ == "__main__":
    import time
    t0 = time.time()
    args = [a for a in sys.argv[1:]]
    if args and args[0] == "revisar":
        sys.exit(1 if comprobar("sal/Gigantes_tmp/Gigantes.glb" if "tmp" in args else "sal/Gigantes.glb") else 0)
    if args and args[0] == "choques":
        print(choques_luau(args[1]) or "listo" if len(args) > 1 else tabla_choques())
        sys.exit(0)
    solo = args[1].split(",") if len(args) > 1 else None
    carpeta = args[0] if args else "sal"
    if solo and carpeta == "sal":
        carpeta = "sal/Gigantes_tmp"
    ficha = hacer_g("Gigantes", PIEZAS, carpeta, solo)
    revisar_g(ficha)
    print(f"{time.time() - t0:.0f} s")
