"""Ficha técnica de la prenda (PDF carta) a partir del mismo archivo de medidas que usa patron.py.

Uso:  python3 ficha.py <medidas.json> <carpeta_salida> [--idioma en] [--html]
Sale: ficha-tecnica.pdf (con --idioma en: tech-pack.pdf, en inglés y con las medidas también en pulgadas), con
      1. vista de frente a escala 1:10 y tabla de medidas de la prenda terminada
      2. vista de espalda y detalles de confección
      3. materiales, piezas a cortar y acomodo sobre la tela
      4. largo de cada costura y orden de costura
      5. puntadas, acabados, estampado, cuidado y plan de la muestra
      6 y 7. (si el medidas.json trae 'bordado') rótulos bordados: dónde van, medida, técnica y fotos del modelo 3D;
         indicaciones para el taller de bordado y la prueba antes de bordar la prenda
Los dibujos salen del mismo trazo que el patrón (patron.trazar), así que tienen sus proporciones exactas.
Los textos (materiales, pasos, estampado…) van en el medidas.json de cada prenda; en inglés, en su medidas.en.json
(ver idioma.py).
Necesita node con playwright (Chromium) para pasar la página a PDF.
"""
import html, json, math, os, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import idioma, patron
from idioma import _, pulg
from patron import bezier, largo, punto_en, desplazar_abierta

E = html.escape
TINTA, COTA = '#1d1c1f', '#964256'


def cm(v, d=1):
    """Milímetros a centímetros, como texto con d decimales."""
    return '%.*f' % (d, v / 10)


def v(p, d, k=1.0):
    return (p[0] + d[0] * k, p[1] + d[1] * k)


def esp(pts):
    return [(-x, y) for x, y in pts]


def P(pts, cerrar=False):
    """Lista de puntos (mm, y hacia arriba) como trazo de SVG (y hacia abajo)."""
    return 'M' + ' L'.join('%.1f %.1f' % (x, -y) for x, y in pts) + (' Z' if cerrar else '')


def paralela(pts, d):
    """La misma línea corrida d mm hacia la izquierda de su recorrido (negativo: hacia la derecha)."""
    return desplazar_abierta(pts, -d)


def esquina(p0, p1, p2):
    """Curva suave que sale de p0, se acerca a la esquina p1 y llega a p2."""
    c1 = (p0[0] + (p1[0] - p0[0]) * 2 / 3, p0[1] + (p1[1] - p0[1]) * 2 / 3)
    c2 = (p2[0] + (p1[0] - p2[0]) * 2 / 3, p2[1] + (p1[1] - p2[1]) * 2 / 3)
    return bezier(p0, c1, c2, p2, 14)


def aclarar(hexa, f):
    """Mezcla un color con blanco (f = cuánto blanco, de 0 a 1)."""
    r, g, b = (int(hexa[i:i + 2], 16) for i in (1, 3, 5))
    return '#%02x%02x%02x' % tuple(round(c + (255 - c) * f) for c in (r, g, b))


class Plano:
    """La prenda tendida en plano, tal como queda al unir las piezas del patrón: las mangas salen a escuadra de la
    sisa (así se tiende sin arrugas para medirla). Lleva las cotas con las letras de la tabla de medidas."""

    def __init__(self, m, piezas, datos, col):
        self.m, self.col = m, col; self.rotulos = []
        pz = {p.nombre: p for p in piezas['completas']}
        self.fr, self.es = pz['FRENTE'], pz['ESPALDA']
        self.vi, self.fo = pz.get('VISTA DE CUELLO'), pz.get('FORRO DEL FRENTE')   # por dentro: vista de la nuca y forro
        T = self.T = datos['puntos']['punta_hombro']; U = self.U = datos['puntos']['axila']
        self.HC = m['pecho'] / 2; self.L = m['largo']; self.NX = m['cuello_ancho'] / 2; self.RIB = m['canale_cuello']
        d = math.dist(T, U)
        c = self.c = ((U[0] - T[0]) / d, (U[1] - T[1]) / d)       # a lo largo de la sisa, del hombro a la axila
        a = self.a = (-c[1], c[0])                                # a lo largo de la manga, hacia el puño
        self.sin_puno = m['alto_puno'] <= 0                       # sin puños: la manga llega de una pieza hasta su orilla
        self.LM = m['manga'] - m['alto_puno']; self.SE2 = m['boca_manga'] / 2; self.TW2 = datos['manga']['ancho_arriba']
        self.q1 = v(T, a, self.LM); self.q2 = v(self.q1, c, self.SE2)
        if self.sin_puno:
            self.h = 0.0; self.k = [self.q1, self.q1, self.q2, self.q2]                                 # la orilla de la manga
        else:
            self.h = m['alto_puno']; w = m['puno'] / 4
            m0 = v(self.q1, c, self.SE2 / 2)
            self.k = [v(m0, c, -w), v(v(m0, c, -w), a, self.h), v(v(m0, c, w), a, self.h), v(m0, c, w)]     # el puño
        # letras de la tabla de medidas, en orden (con puños: A a N, las de siempre)
        claves = (['pecho', 'largo', 'hombros', 'manga', 'sisa', 'boca'] + ([] if self.sin_puno else ['puno', 'alto_puno'])
                  + ['cuello', 'caida_frente', 'caida_espalda', 'canale', 'bajo', 'dobladillo'] + (['dobladillo_manga'] if self.sin_puno else []))
        self.letra = {k: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'[i] for i, k in enumerate(claves)}

    def _manga(self, s, pes):
        """Piezas del dibujo de una manga. s = 1: la derecha del dibujo; s = -1: su espejo. pes: a cuántos mm va el pespunte."""
        T, U, a, c, q1, q2, k = self.T, self.U, self.a, self.c, self.q1, self.q2, self.k
        du = math.dist(U, q2); ub = ((q2[0] - U[0]) / du, (q2[1] - U[1]) / du)
        f = (lambda pts: pts) if s == 1 else esp
        if self.sin_puno:                                         # sin puño: la manga termina recta, con su dobladillo de dos pespuntes
            sisa = self.fr.tramo('sisa')['pts']; dm = self.m['dobladillo_manga']; abre = (self.TW2 - self.SE2) / self.LM
            dob = [[v(v(q1, a, -dy), c, 3.0), v(v(q1, a, -dy), c, self.SE2 + dy * abre - 3.0)] for dy in (dm, dm - 5.5)]
            return dict(contorno=f([T, q1, q2, U]), relleno=f([T, q1, q2, U] + sisa[1:-1]), dobladillo=[f(x) for x in dob])
        R = 36.0                                                  # la manga se recoge en sus últimos centímetros
        arriba = [T] + esquina(v(q1, a, -R), q1, k[0])
        abajo = esquina(k[3], q2, v(q2, ub, -R)) + [U]
        canales = []
        for i in range(1, 8):
            p0 = (k[0][0] + (k[3][0] - k[0][0]) * i / 8, k[0][1] + (k[3][1] - k[0][1]) * i / 8)
            canales.append([p0, v(p0, a, self.h)])
        frunces = []
        for i in range(1, 6):
            p0 = (k[0][0] + (k[3][0] - k[0][0]) * i / 6, k[0][1] + (k[3][1] - k[0][1]) * i / 6)
            abre = (i - 3) * 0.055                                # se abren en abanico hacia la manga
            frunces.append([p0, v(v(p0, a, -24), c, abre * 24)])
        sisa = self.fr.tramo('sisa')['pts']                       # de la axila a la punta del hombro
        g = dict(contorno=arriba + abajo, relleno=arriba + abajo + sisa[1:-1], puno=list(k), canales=canales, frunces=frunces,
                 pespunte=[v(k[0], a, -pes), v(k[3], a, -pes)])
        return {n: ([f(x) for x in q] if n in ('canales', 'frunces') else f(q)) for n, q in g.items()}

    @property
    def rot_frente(self):                                          # ¿lleva rótulo en el frente? (se mueven unas cotas)
        return any(r['vista'] == 'frente' for r in self.rotulos)

    def svg(self, vista, escala=10.0, recorte=None):
        """vista: 'frente' o 'espalda'. escala: 10 = 1:10. recorte = (x0, y0, x1, y1) en mm de la prenda saca solo
        esa zona, como detalle: ahí los pespuntes van a su distancia real y se dibuja la orilla del margen a la vista.
        En la vista general los pespuntes se separan un poco más de la cuenta para que se distingan."""
        m, HC, L, NX, RIB, T, U, col = self.m, self.HC, self.L, self.NX, self.RIB, self.T, self.U, self.col
        frente = vista == 'frente'; self.esc = ESC = escala; det = recorte is not None
        pc, ph = (4.0, 3.0) if det else (7.0, 7.0)                 # pespunte de cuello y puños, y de hombros y sisas
        pz = self.fr if frente else self.es
        esc_f = self.fr.tramo('cuello')['pts']; esc_e = self.es.tramo('cuello')['pts']
        esc = esc_f if frente else esc_e
        o = []; add = o.append
        th = math.radians(m['inclinacion_hombro']); Q = (NX - math.cos(th) * RIB, math.sin(th) * RIB)   # donde el canalé dobla sobre el hombro
        def libre(caida):
            """Orilla libre del canalé de un hombro al otro. En la espalda la costura gira muy cerrado junto al hombro y
            una paralela exacta se cruzaría consigo misma; por eso se traza como la costura, pero desde Q."""
            yc = -caida + RIB; k0 = 0.5523 * (Q[1] - yc); k1 = 0.5523 * Q[0]
            media = bezier(Q, (Q[0] - math.sin(th) * k0, Q[1] - math.cos(th) * k0), (k1, yc), (0.0, yc))
            return media + patron.espejo(media)[1:]
        gr = lambda mm_papel: mm_papel * ESC                       # grosores y tamaños se piden en mm de papel
        L1 = 'stroke="%s" stroke-width="%.2f" stroke-linejoin="round" stroke-linecap="round"' % (TINTA, gr(0.30))
        L2 = 'stroke="%s" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round"' % (TINTA, gr(0.13))
        L3 = 'fill="none" stroke="%s" stroke-width="%.2f" stroke-linecap="round"' % (TINTA, gr(0.09))
        PES = 'fill="none" stroke="%s" stroke-width="%.2f" stroke-dasharray="%.1f %.1f"' % (col['hilo'], gr(0.17), gr(0.75), gr(0.5))
        DOB = 'fill="none" stroke="%s" stroke-width="%.2f" stroke-dasharray="%.1f %.1f"' % (TINTA, gr(0.12), gr(0.75), gr(0.5))
        for s in (1, -1):                                          # mangas y puños (van detrás del cuerpo)
            g = self._manga(s, pc)
            add('<path d="%s" fill="%s" stroke="none"/>' % (P(g['relleno'], True), col['cuerpo']))
            add('<path d="%s" fill="none" %s/>' % (P(g['contorno']), L1))
            if self.sin_puno:
                for q in g['dobladillo']: add('<path d="%s" %s/>' % (P(q), DOB))
                continue
            add('<path d="%s" fill="%s" %s/>' % (P(g['puno'], True), col['puno'], L1))
            for q in g['canales']: add('<path d="%s" %s/>' % (P(q), L3))
            for q in g['frunces']: add('<path d="%s" %s/>' % (P(q), L3))
            add('<path d="%s" %s/>' % (P(g['pespunte']), PES))
        add('<path d="%s" fill="%s" %s/>' % (P(pz.costura, True), col['cuerpo'], L1))                 # cuerpo
        for r in self.rotulos:                                     # rótulos bordados, a su tamaño y en su lugar
            if r['vista'] == vista: add(rotulo_path(r, m, col['bordado']))
        if frente:                                                 # por la abertura se ve la espalda por dentro
            add('<path d="%s" fill="%s" stroke="none"/>' % (P(esc_f + list(reversed(esc_e)), True), col['interior']))
            add('<path d="%s" fill="%s" %s/>' % (P(esc_e + list(reversed(libre(m['cuello_caida_espalda']))), True), col['cuello_dentro'], L2))
            ew, eh, baja = 46.0, 17.0, 7.0                         # etiqueta de la nuca
            add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#fff" %s/>' % (-ew / 2, m['cuello_caida_espalda'] + baja, ew, eh, L2))
        ext = paralela(esc, -RIB) if frente else libre(m['cuello_caida_espalda'])
        add('<path d="%s" fill="%s" %s/>' % (P(esc + list(reversed(ext)), True), col['cuello'], L1))
        n = max(12, int(largo(esc) / 8.5))
        for i in range(1, n):                                      # canales del cuello
            p0, _d = punto_en(esc, largo(esc) * i / n); p1, _d = punto_en(ext, largo(ext) * i / n)
            add('<path d="%s" %s/>' % (P([p0, p1]), L3))
        add('<path d="%s" %s/>' % (P(paralela(esc, pc)[2:-2]), PES))                                   # pespunte junto al cuello
        tn = math.tan(math.radians(m['inclinacion_hombro']))
        for s in (1, -1):                                          # pespuntes de sisa y hombro
            sisa = pz.tramo('sisa')['pts']; sisa = sisa if s == 1 else esp(sisa)
            hom = [(s * (T[0] - 6), T[1] + 6 * tn), (s * (NX + 12), -12 * tn)]
            if det:                                                # orilla cruda del margen, que queda por fuera
                add('<path d="%s" %s/>' % (P(paralela(sisa, 6 * s)[:-4]), L3))
                if not (self.fo and frente): add('<path d="%s" %s/>' % (P(paralela(hom, 6 * s)), L3))
            add('<path d="%s" %s/>' % (P(paralela(sisa, ph * s)[:-3] if det else paralela(sisa, ph * s)), PES))
            if not (self.fo and frente):                           # con forro, el hombro va cargado a la espalda: su pespunte no se ve de frente
                add('<path d="%s" %s/>' % (P(paralela(hom, ph * s)), PES))
        for dy in (m['dobladillo'], m['dobladillo'] - 5.5):          # dobladillo de doble pespunte
            add('<path d="%s" %s/>' % (P([(-HC + 4, -L + dy), (HC - 4, -L + dy)]), DOB))
        if frente:                                                 # etiqueta tejida sobre el dobladillo
            add('<rect x="%.1f" y="%.1f" width="36" height="13" fill="#fff" %s/>' % (-HC + 52, L - 8.5 - 13, L2))
        if det:
            x0, y0, x1, y1 = recorte
            return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%.0f %.0f %.0f %.0f" width="%.2fmm" height="%.2fmm">%s</svg>'
                    % (x0, -y1, x1 - x0, y1 - y0, (x1 - x0) / ESC, (y1 - y0) / ESC, ''.join(o)))
        cot, caja = self._cotas(vista)
        o += cot
        x1, ymax, ymin = caja
        return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%.0f %.0f %.0f %.0f" width="%.2fmm" height="%.2fmm" font-family="Inter, sans-serif">%s</svg>'
                % (-x1, -ymax, 2 * x1, ymax - ymin, 2 * x1 / ESC, (ymax - ymin) / ESC, ''.join(o)))

    def _cotas(self, vista):
        """Líneas de medida con su letra (las de la tabla). Devuelve los trazos y los límites del dibujo."""
        m, HC, L, NX, RIB, T, U, a, c = self.m, self.HC, self.L, self.NX, self.RIB, self.T, self.U, self.a, self.c
        ESC = self.esc
        o = []; gr = lambda mm_papel: mm_papel * ESC
        r = gr(2.4); fino = gr(0.15)
        LC = 'fill="none" stroke="%s" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round"' % (COTA, fino)

        def letra(ctr, s):
            o.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#fff" stroke="%s" stroke-width="%.2f"/>' % (ctr[0], -ctr[1], r, COTA, fino))
            o.append('<text x="%.1f" y="%.1f" font-size="%.1f" font-weight="700" text-anchor="middle" fill="%s">%s</text>' % (ctr[0], -ctr[1] + gr(1.08), gr(3.0), COTA, s))

        def cota(p0, p1, s, pos=0.5, fuera=None):
            d = math.dist(p0, p1) or 1; ux, uy = (p1[0] - p0[0]) / d, (p1[1] - p0[1]) / d
            o.append('<path d="%s" %s/>' % (P([p0, p1]), LC))
            for q, sg in ((p0, 1), (p1, -1)):
                if d >= 75:                                        # puntas de flecha
                    f, g = gr(1.2), gr(0.45)
                    o.append('<path d="%s" %s/>' % (P([(q[0] + sg * ux * f - uy * g, q[1] + sg * uy * f + ux * g), q, (q[0] + sg * ux * f + uy * g, q[1] + sg * uy * f - ux * g)]), LC))
                else:                                              # medida corta: topes
                    g = gr(0.8)
                    o.append('<path d="%s" %s/>' % (P([(q[0] - uy * g, q[1] + ux * g), (q[0] + uy * g, q[1] - ux * g)]), LC))
            med = (p0[0] + (p1[0] - p0[0]) * pos, p0[1] + (p1[1] - p0[1]) * pos)
            if fuera:
                ctr = v(med, fuera); o.append('<path d="%s" %s/>' % (P([med, ctr]), LC)); letra(ctr, s)
            else:
                letra(med, s)

        def punta(p, fuera, s):                                    # letra con una línea que señala un punto
            o.append('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (p[0], -p[1], gr(0.32), COTA))
            o.append('<path d="%s" %s/>' % (P([p, v(p, fuera)]), LC)); letra(v(p, fuera), s)

        def guia(p0, p1):
            o.append('<path d="%s" fill="none" stroke="%s" stroke-width="%.2f" stroke-dasharray="%.1f %.1f"/>' % (P([p0, p1]), COTA, gr(0.1), gr(0.4), gr(0.4)))

        k = self.k; h = self.h; e = (-c[0], -c[1])                 # e: hacia afuera de la manga, por arriba
        lt = self.letra
        x1 = max(p[0] for p in k) + 31 + r + 4
        if vista == 'frente':
            ya = U[1] - 25
            cota((-HC, ya), (HC, ya), lt['pecho'], 0.88 if self.rot_frente else 0.70)
            cota((-NX, 0), (-NX, -L), lt['largo'], 0.60)
            for s in (1, -1):
                guia((s * T[0], T[1]), (s * T[0], 104)); guia((s * NX, 0), (s * NX, 47)); guia((s * HC, -L), (s * HC, -L - 44))
            cota((-T[0], 96), (T[0], 96), lt['hombros']); cota((-NX, 39), (NX, 39), lt['cuello'])
            fin = v(T, a, self.LM + h)                             # manga derecha del dibujo: su largo, por fuera
            guia(T, v(T, e, 42)); guia(k[1], v(fin, e, 42)); cota(v(T, e, 34), v(fin, e, 34), lt['manga'])
            TL, UL = (-T[0], T[1]), (-U[0], U[1]); aL, cL, eL = (-a[0], a[1]), (-c[0], c[1]), (-e[0], e[1])
            kL = esp(k)
            cota(v(TL, aL, 30), v(UL, aL, 30), lt['sisa'])         # sisa, del lado de la manga izquierda
            if self.sin_puno:                                      # sin puño, la boca se mide en la orilla de la manga
                guia(kL[1], v(kL[1], aL, 39)); guia(kL[2], v(kL[2], aL, 39)); cota(v(kL[1], aL, 31), v(kL[2], aL, 31), lt['boca'])
                dm = m['dobladillo_manga']                         # y el dobladillo de la manga, en la derecha del dibujo
                punta(v(v(self.q1, c, self.SE2 * 0.55), a, -dm / 2), (a[0] * 30 + c[0] * 16, a[1] * 30 + c[1] * 16), lt['dobladillo_manga'])
            else:
                s0 = self.LM - 44; ancho = self.SE2 + (self.TW2 - self.SE2) * 44 / self.LM
                cota(v(TL, aL, s0), v(v(TL, aL, s0), cL, ancho), lt['boca'])  # boca de la manga
                guia(kL[1], v(kL[1], aL, 39)); guia(kL[2], v(kL[2], aL, 39)); cota(v(kL[1], aL, 31), v(kL[2], aL, 31), lt['puno'])
                cota(v(kL[0], eL, 14), v(kL[1], eL, 14), lt['alto_puno'], fuera=(eL[0] * 42, eL[1] * 42))
            guia((-NX, 0), (NX, 0)); cota((0, 0), (0, -m['cuello_caida_frente']), lt['caida_frente'], 1.0, fuera=(0, -30 if self.rot_frente else -62))
            esc = self.fr.tramo('cuello')['pts']
            p, d = punto_en(esc, largo(esc) * 0.27)
            punta(v(p, (d[1], -d[0]), RIB / 2), (112, -40), lt['canale'])
            cota((-HC, -L - 36), (HC, -L - 36), lt['bajo'])
            punta((HC * 0.48, -L + m['dobladillo'] / 2), (20, 72), lt['dobladillo'])
            return o, (x1, 96 + r + 5, -L - 36 - r - 5)
        guia((-NX, 0), (NX, 0)); cota((0, 0), (0, -m['cuello_caida_espalda']), lt['caida_espalda'],
             fuera=(75, -30) if any(r['vista'] == 'espalda' for r in self.rotulos) else (62, -78))   # sin cruzar el rótulo
        return o, (x1, 34, -L - 14)


def leer_rotulo(r, carpeta):
    """Lee el arte de un rótulo (SVG en mm que deja rotulo.py, con margen alrededor) y su medida real."""
    import re
    t = open(os.path.join(carpeta, r['arte']), encoding='utf-8').read()
    W, H = (float(x) for x in re.search(r'width="([\d.]+)mm" height="([\d.]+)mm"', t).groups())
    r = dict(r, d=re.search(r' d="([^"]+)"', t).group(1), margen=r.get('margen_arte_mm', 5.0))
    r['ancho'], r['alto'] = W - 2 * r['margen'], H - 2 * r['margen']
    return r


def rotulo_path(r, m, color):
    """El rótulo en el dibujo de la prenda: centrado y con su orilla de arriba a la distancia pedida de la costura del
    cuello (medida al centro)."""
    caida = m['cuello_caida_frente'] if r['vista'] == 'frente' else m['cuello_caida_espalda']
    return '<path d="%s" fill="%s" fill-rule="evenodd" transform="translate(%.2f %.2f)"/>' % (
        r['d'], color, -r['margen'] - r['ancho'] / 2, caida + r['bajo_cuello_mm'] - r['margen'])


def cotas_rotulo(r, m, esc):
    """Cotas de un rótulo en un dibujo de cerca (unidades: mm de prenda; esc = 5 para 1:5): ancho, alto, distancia a
    la costura del cuello y la línea de centro. Van con el valor escrito, no con letra."""
    gr = lambda mm_papel: mm_papel * esc
    caida = m['cuello_caida_frente'] if r['vista'] == 'frente' else m['cuello_caida_espalda']
    y0 = caida + r['bajo_cuello_mm']; y1 = y0 + r['alto']; x1 = r['ancho'] / 2        # en el SVG la y crece hacia abajo
    LC = 'stroke="%s" stroke-width="%.2f" fill="none" stroke-linecap="round"' % (COTA, gr(0.16))
    o = []
    def tx(x, y, s, ancla='middle'):
        o.append('<text x="%.1f" y="%.1f" font-size="%.1f" font-weight="700" text-anchor="%s" fill="%s" font-family="Inter, sans-serif" '
                 'paint-order="stroke" stroke="#fff" stroke-width="%.1f">%s</text>' % (x, y, gr(2.5), ancla, COTA, gr(0.9), s))
    def linea(a, b):
        o.append('<path d="M%.1f %.1f L%.1f %.1f" %s/>' % (a[0], a[1], b[0], b[1], LC))
        dx, dy = b[0] - a[0], b[1] - a[1]; n = math.hypot(dx, dy) or 1; ux, uy = dx / n, dy / n; g = gr(0.9)
        for q in (a, b): o.append('<path d="M%.1f %.1f L%.1f %.1f" %s/>' % (q[0] - uy * g, q[1] + ux * g, q[0] + uy * g, q[1] - ux * g, LC))
    def guia(a, b):
        o.append('<path d="M%.1f %.1f L%.1f %.1f" stroke="%s" stroke-width="%.2f" stroke-dasharray="%.1f %.1f" fill="none"/>' % (a[0], a[1], b[0], b[1], COTA, gr(0.1), gr(0.6), gr(0.5)))
    sep = gr(4.5)
    guia((-x1, y1), (-x1, y1 + sep + gr(1))); guia((x1, y1), (x1, y1 + sep + gr(1)))
    linea((-x1, y1 + sep), (x1, y1 + sep)); tx(0, y1 + sep + gr(3.4), cm(r['ancho']) + ' cm')
    guia((x1, y0), (x1 + sep + gr(1), y0)); guia((x1, y1), (x1 + sep + gr(1), y1))
    linea((x1 + sep, y0), (x1 + sep, y1)); tx(x1 + sep + gr(1.4), (y0 + y1) / 2 + gr(0.9), cm(r['alto']) + ' cm', 'start')
    guia((-x1 - gr(8), caida), (-gr(1.5), caida))                                       # nivel de la costura, al centro
    linea((-x1 - gr(6), caida), (-x1 - gr(6), y0)); tx(-x1 - gr(7.4), (caida + y0) / 2 + gr(0.9), cm(r['bajo_cuello_mm']) + ' cm', 'end')
    guia((0, caida - gr(3)), (0, y1 + sep - gr(1.5)))                                  # línea de centro
    return ''.join(o)


def cortes(col, m, vista, forro):
    """Cortes esquemáticos (sin escala) de cómo queda la prenda por dentro donde hay bordado y forro: el pecho, la
    costura por fuera del hombro, el bajo y la nuca. Cada uno con marcas numeradas y su lista."""
    hilo_b, tela, fo, tinta = col['bordado'], '#55525a', '#8e8a96', TINTA
    def ln(d, color, g=0.9, extra=''):
        return '<path d="%s" fill="none" stroke="%s" stroke-width="%.2f" stroke-linecap="round" stroke-linejoin="round"%s/>' % (d, color, g, extra)
    PUNT = ' stroke-dasharray="1.1 0.8"'
    def marca(x, y, n):
        return ('<circle cx="%.1f" cy="%.1f" r="1.9" fill="%s" stroke="#fff" stroke-width="0.35"/><text x="%.1f" y="%.2f" font-size="2.5" '
                'font-weight="700" text-anchor="middle" fill="#fff">%d</text>' % (x, y, COTA, x, y + 0.88, n))
    def rotulo(x, y, t, ancla='start'):
        return '<text x="%.1f" y="%.1f" font-size="2.1" fill="#8d8a85" text-anchor="%s" font-style="italic">%s</text>' % (x, y, ancla, E(t))
    def fig(cuerpo, titulo, lista):
        sv = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 56 42" width="52mm" height="39mm" font-family="Inter, sans-serif">%s</svg>' % cuerpo
        return '<figure>%s<figcaption><b>%s</b><ol class="marcas">%s</ol></figcaption></figure>' % (sv, E(titulo), ''.join('<li>%s</li>' % E(x) for x in lista))
    out = []
    # 1 · pecho: capas de afuera (arriba) hacia adentro
    c = [rotulo(2, 5, _('por fuera')), rotulo(2, 40.5, _('por dentro (piel)')),
         '<path d="M12 17 C14 9.5 34 9.5 36 17 Z" fill="#f0dde1"/>', ln('M11 17 C13.5 8.3 34.5 8.3 37 17', hilo_b, 1.5),
         '<rect x="3" y="17" width="50" height="4" fill="%s" stroke="%s" stroke-width="0.25"/>' % (aclarar(tela, 0.55), tinta),
         '<rect x="9" y="21.3" width="30" height="1.3" rx="0.65" fill="#e4e0d8" stroke="%s" stroke-width="0.2"/>' % tinta]
    if forro: c.append('<rect x="3" y="27" width="50" height="1.8" fill="%s" stroke="%s" stroke-width="0.25"/>' % (aclarar(fo, 0.35), tinta))
    c += [marca(24, 4.5, 1), ln('M24 6.4 L24 10.2', COTA, 0.3), marca(47, 13.5, 2), ln('M47 15.4 L47 17.5', COTA, 0.3),
          marca(44, 25, 3), ln('M42.2 24.6 L38.5 22.3', COTA, 0.3)]
    if forro: c += [marca(16, 33.5, 4), ln('M16 31.6 L16 28.9', COTA, 0.3)]
    out.append(fig(''.join(c), _('Pecho, en corte'), [_('Bordado: hilo sobre espuma, por fuera.'), _('Tela principal (waffle pesada).'),
               _('Entretela recortable, recortada a 6 mm del bordado y con las esquinas redondeadas.')]
               + ([_('Forro del frente: tapa todo el revés del bordado; es lo que toca la piel.')] if forro else [])))
    # 2 · hombro: costura por fuera cargada hacia la espalda, con el forro escondido entre los márgenes
    c = [rotulo(2, 5, _('por fuera')), rotulo(2, 40.5, _('por dentro')), rotulo(11, 35, _('frente'), 'middle'), rotulo(49, 35, _('espalda'), 'middle'),
         ln('M3 28 H23.5 Q26 28 26 25.5 V20.5 Q26 18.5 28.5 18.5 H41', tela, 1.3), ln('M53 28 H32.5 Q30 28 30 26.3 Q30 24.5 32 24.5 H41', tela, 1.3)]
    if forro: c.append(ln('M3 31 H25.5 Q28 31 28 28.5 V23.5 Q28 21.5 30.5 21.5 H34', fo, 1.0))
    c += [ln('M24.6 25 H31.6', tinta, 0.35, PUNT), ln('M37 16.2 V30', col['hilo'], 0.45, PUNT),
          marca(46, 13.5, 1), ln('M44.5 14.6 L41.5 17.6', COTA, 0.3), marca(37, 35.8, 3), ln('M37 33.9 L37 30.6', COTA, 0.3)]
    if forro: c += [marca(47, 21.5, 2), ln('M45.1 21.5 L34.8 21.5', COTA, 0.3)]
    out.append(fig(''.join(c), _('Hombro, en corte'), [_('Márgenes por fuera, cargados hacia la espalda; el de la tela principal, recortado a 6 mm.')]
               + ([_('Forro (y vista de cuello): recortado a 3 mm, queda escondido entre los márgenes.')] if forro else [])
               + [_('Pespunte lila a 3 mm, del lado de la espalda. La sisa es igual, cargada hacia el cuerpo.')]))
    # 3 · bajo: el forro termina dentro del dobladillo
    c = [rotulo(3, 4, _('fuera')), rotulo(53, 4, _('dentro'), 'end'),
         ln('M18 3 V35 Q18 38.5 21.5 38.5 Q25 38.5 25 35 V17', tela, 1.3)]
    if forro: c.append(ln('M21.5 3 V33.3', fo, 1.0))
    c += [ln('M15 22 H28', tinta, 0.4, PUNT), ln('M15 27.5 H28', tinta, 0.4, PUNT), ln('M25.6 22 L27 23.4 L25.6 24.8 L27 26.2 L25.6 27.5', tinta, 0.25),
          marca(11, 12, 1), ln('M12.9 12 L17.3 12', COTA, 0.3), marca(36, 31, 3), ln('M34.1 30.4 L27.2 26.4', COTA, 0.3)]
    if forro: c += [marca(36, 12, 2), ln('M34.1 12.4 L22.2 14', COTA, 0.3)]
    out.append(fig(''.join(c), _('Bajo, en corte'), [_('Tela principal: dobladillo de %s cm hacia adentro.') % cm(m['dobladillo'])]
               + ([_('Forro: termina %s cm antes del doblez y queda dentro del dobladillo.') % cm(m['forro_sobre_doblez'])] if forro else [])
               + [_('Recubridora de dos agujas al tono: atraviesa todas las capas.')]))
    if vista:                                                 # 4 · nuca: la vista tapa el revés del bordado chico
        c = [rotulo(3, 4, _('fuera')), rotulo(53, 4, _('dentro'), 'end'),
             '<path d="M16.5 2 Q16.5 0.6 18 0.6 H24 Q25.5 0.6 25.5 2 V5.5 H16.5 Z" fill="%s" stroke="%s" stroke-width="0.25"/>' % (aclarar(col['hilo'], 0.4), tinta),
             ln('M20 5.5 V40', tela, 1.3), ln('M18.2 10 V20', hilo_b, 1.4),
             '<rect x="21.2" y="9" width="1.2" height="12.5" rx="0.6" fill="#e4e0d8" stroke="%s" stroke-width="0.2"/>' % tinta,
             ln('M23.6 5.5 V33.5 Q23.6 35.6 24.9 35.6 Q26.2 35.6 26.2 33.5 V5.5', fo, 0.9),
             '<rect x="26.7" y="8" width="1.5" height="7" fill="#fff" stroke="%s" stroke-width="0.25"/>' % tinta,
             ln('M17 8.3 H27', col['hilo'], 0.4, PUNT),
             marca(10, 15, 1), ln('M11.9 15 L17.3 15', COTA, 0.3), marca(33, 24.5, 2), ln('M31.1 24.1 L22.6 19.5', COTA, 0.3),
             marca(37, 16.5, 3), ln('M35.1 17 L26.6 20.5', COTA, 0.3), marca(37, 9, 4), ln('M35.1 9.6 L28.6 11', COTA, 0.3),
             marca(35, 34, 5), ln('M33.1 34.3 L26.9 35', COTA, 0.3)]
        out.append(fig(''.join(c), _('Nuca, en corte'), [_('Bordado chico de la nuca, por fuera.'), _('Entretela recortable, por dentro.'),
                   _('Vista de cuello de jersey, doble: tapa el revés del bordado.'), _('Etiqueta de la nuca, cosida solo a la vista, por sus 4 lados.'),
                   _('Orilla de abajo suelta y limpia: ninguna puntada de la vista se ve por fuera.')]))
    return '<div class="cortes">%s</div>' % ''.join(out)


def foto_referencia(f, carpeta, ancho=88.0, alto_max=72.0):
    """Una foto de referencia con sus marcas numeradas. f: archivo (ya recortado), titulo, marcas [{x, y, texto, dx, dy}]
    con x, y en fracciones de la foto (0 a 1, desde arriba a la izquierda) y dx, dy hacia dónde se aparta el número del
    punto que señala; autor, licencia y fuente para el crédito, que la licencia exige. Opcionales: ancho (mm, para que
    una foto chica no se imprima borrosa) y recortada (false si se usa completa)."""
    from PIL import Image
    ruta = os.path.abspath(os.path.join(carpeta, f['archivo'])); W, H = Image.open(ruta).size
    w = min(f.get('ancho', ancho), ancho); h = w * H / W
    if h > alto_max: h = alto_max; w = h * W / H
    o = ['<image href="file://%s" x="0" y="0" width="%.2f" height="%.2f" preserveAspectRatio="none"/>' % (ruta, w, h)]
    r = 2.5
    for i, mk in enumerate(f['marcas'], 1):
        px, py = mk['x'] * w, mk['y'] * h
        cx = min(max(px + mk.get('dx', 0) * w, r + 0.4), w - r - 0.4); cy = min(max(py + mk.get('dy', 0) * h, r + 0.4), h - r - 0.4)
        if math.hypot(cx - px, cy - py) > r:                  # línea del número al punto, con un filo blanco para que se vea
            for col, g in (('#fff', 0.9), (COTA, 0.4)):
                o.append('<path d="M%.2f %.2f L%.2f %.2f" stroke="%s" stroke-width="%.2f" stroke-linecap="round"/>' % (cx, cy, px, py, col, g))
            o.append('<circle cx="%.2f" cy="%.2f" r="0.85" fill="%s" stroke="#fff" stroke-width="0.35"/>' % (px, py, COTA))
        o.append('<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" stroke="#fff" stroke-width="0.45"/>' % (cx, cy, r, COTA))
        o.append('<text x="%.2f" y="%.2f" font-size="3.3" font-weight="700" text-anchor="middle" fill="#fff" font-family="Inter, sans-serif">%d</text>' % (cx, cy + 1.17, i))
    sv = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %.2f %.2f" width="%.2fmm" height="%.2fmm">%s</svg>' % (w, h, w, h, ''.join(o))
    cred = '%s: %s · %s · %s · %s' % (_('Foto'), E(f['autor']), E(f['licencia']), E(f['fuente']),
                                   _('recortada y con marcas agregadas') if f.get('recortada', True) else _('con marcas agregadas'))
    return ('<figure>%s<figcaption><b>%s</b><ol class="marcas">%s</ol><span class="cred">%s</span></figcaption></figure>'
            % (sv, E(f['titulo']), ''.join('<li>%s</li>' % E(mk['texto']) for mk in f['marcas']), cred))


def acomodo_tela(piezas, ancho_tela, sep=10.0, bloque=0.0, prueba=0.0):
    """Tendido de las piezas grandes sobre la tela. Si caben dos a lo ancho, van centradas en los cuartos de la tela:
    así sirve igual para cortar con la tela abierta (piezas completas) que con sus dos orillas dobladas hacia el
    centro (medias piezas al doblez). Con bloque (mm por lado), frente y espalda se cortan primero como rectángulos
    más grandes que la pieza, para bordarlos (y estamparlos, si llevan estampado) antes de recortarlos; con prueba (mm), se suma un cuadro
    para la prueba de bordado. Devuelve los contornos colocados (a lo ancho, a lo largo, con su bloque o None), el
    largo de tela que ocupan y si el tendido de dos dobleces es posible."""
    pz = {p.nombre: p for p in piezas['completas']}; fr, es, ma = pz['FRENTE'], pz['ESPALDA'], pz['MANGA']
    an = lambda p: p.ancho + (2 * bloque if p in (fr, es) else 0)
    al = lambda p: p.alto + (2 * bloque if p in (fr, es) else 0)
    dos = max(an(fr), an(es), ma.ancho) <= ancho_tela / 2
    centros = (ancho_tela / 4, 3 * ancho_tela / 4) if dos else (ancho_tela / 2, ancho_tela / 2)
    lug = []; y = 0.0
    def pon(p, cx, y0):
        x0, _y, x1, y1 = p.caja; b = bloque if p in (fr, es) else 0
        lug.append((p, [(cx + px - (x0 + x1) / 2, y0 + b + (y1 - py)) for px, py in p.corte], (cx, y0 + b + p.alto / 2),
                    (cx - p.ancho / 2 - b, y0, cx + p.ancho / 2 + b, y0 + p.alto + 2 * b) if b else None))
    if dos:
        pon(fr, centros[0], 0); pon(es, centros[1], 0); y = max(al(fr), al(es)) + sep
        pon(ma, centros[0], y); pon(ma, centros[1], y); y += ma.alto
    else:
        for p in (fr, es, ma, ma):
            pon(p, centros[0], y); y += al(p) + sep
        y -= sep
    if prueba:                                                    # cuadro de prueba: entre las dos mangas, por la muñeca, si cabe
        def lado(pts, y0, y1, izq):                               # orilla de la manga más cercana al centro, entre y0 y y1
            xs = []
            for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
                for yy in [ay, by] + [y0 + (y1 - y0) * i / 8 for i in range(9)]:
                    if min(ay, by) <= yy <= max(ay, by) and y0 <= yy <= y1:
                        xs.append(ax if ay == by else ax + (bx - ax) * (yy - ay) / (by - ay))
            return (max(xs) if izq else min(xs)) if xs else None
        mangas = [pts for p, pts, _c, _b in lug if p is ma]; cx = ancho_tela / 2; x0, x1 = cx - prueba / 2, cx + prueba / 2
        y1 = y; y0 = y1 - prueba; dentro = False
        if dos and len(mangas) == 2:
            a, b = lado(mangas[0], y0, y1, True), lado(mangas[1], y0, y1, False)
            dentro = a is not None and b is not None and a + sep <= x0 and x1 + sep <= b
        if not dentro:
            cx, y0 = centros[0], y + 2 * sep; x0, x1 = cx - prueba / 2, cx + prueba / 2; y = y0 + prueba
        lug.append((None, [], (cx, y0 + prueba / 2), (x0, y0, x1, y0 + prueba)))
    return lug, y, dos, centros


def svg_tela(lug, ancho_tela, usado, dos, centros, ancho_mm):
    """La tela dibujada acostada: su largo va de izquierda a derecha."""
    k = (usado + 150) / ancho_mm                                  # mm de tela por mm de papel
    g = lambda mm_papel: mm_papel * k
    o = ['<rect x="0" y="0" width="%.0f" height="%.0f" fill="#f4f2ee" stroke="#8d8a85" stroke-width="%.1f"/>' % (usado, ancho_tela, g(0.2))]
    for p, pts, ctr, bl in lug:
        if bl:                                                    # bloque: rectángulo que se corta primero
            o.append('<rect x="%.0f" y="%.0f" width="%.0f" height="%.0f" fill="%s" stroke="%s" stroke-width="%.1f" stroke-dasharray="%.0f %.0f"/>' % (
                bl[1], bl[0], bl[3] - bl[1], bl[2] - bl[0], '#e9e5df' if p else '#fff', TINTA, g(0.2), g(1.2), g(0.7)))
        if p is None:                                             # cuadro para la prueba de bordado
            o.append('<text x="%.0f" y="%.0f" font-size="%.0f" font-weight="600" text-anchor="middle" fill="%s">%s</text>' % (ctr[1], ctr[0] - g(1.6), g(2.6), TINTA, _('prueba')))
            o.append('<text x="%.0f" y="%.0f" font-size="%.0f" text-anchor="middle" fill="#555">%s</text>' % (ctr[1], ctr[0] + g(3.4), g(2.2), '%g × %g' % ((bl[3] - bl[1]) / 10, (bl[2] - bl[0]) / 10)))
            continue
        o.append('<path d="M%s Z" fill="#fff" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>' % (' L'.join('%.0f %.0f' % (y, x) for x, y in pts), TINTA, g(0.25)))
        o.append('<text x="%.0f" y="%.0f" font-size="%.0f" font-weight="600" text-anchor="middle" fill="%s">%s</text>' % (ctr[1], ctr[0] - g(4.2), g(3.0), TINTA, _(NOMBRES[p.nombre])))
        o.append('<path d="M%.0f %.0f L%.0f %.0f M%.0f %.0f l%.0f %.0f M%.0f %.0f l%.0f %.0f" stroke="%s" stroke-width="%.1f" fill="none" stroke-linecap="round"/>' % (
            ctr[1] - g(9), ctr[0] + g(5.6), ctr[1] + g(9), ctr[0] + g(5.6), ctr[1] + g(9), ctr[0] + g(5.6), -g(1.6), -g(0.8), ctr[1] + g(9), ctr[0] + g(5.6), -g(1.6), g(0.8), TINTA, g(0.18)))
    if dos:                                                       # por aquí pasan los dos dobleces, si se corta al doblez
        for cx in centros:
            o.append('<path d="M0 %.0f L%.0f %.0f" stroke="#8d8a85" stroke-width="%.1f" stroke-dasharray="%.0f %.0f" fill="none"/>' % (cx, usado, cx, g(0.15), g(1.4), g(0.9)))
    o.append('<text x="%.0f" y="%.0f" font-size="%.0f" fill="#555" text-anchor="middle">%s</text>' % (usado / 2, -g(2.2), g(2.9), _('largo de la tela: %.2f m ocupados →') % (usado / 1000)))
    o.append('<text x="0" y="0" font-size="%.0f" fill="#555" text-anchor="middle" transform="translate(%.0f %.0f) rotate(-90)">%s</text>' % (g(2.9), -g(2.4), ancho_tela / 2, _('ancho de la tela: %.2f m') % (ancho_tela / 1000)))
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%.0f %.0f %.0f %.0f" width="%.1fmm" height="%.1fmm" font-family="Inter, sans-serif">%s</svg>' % (
        -g(7), -g(7), usado + g(9), ancho_tela + g(9), (usado + g(9)) / k, (ancho_tela + g(9)) / k, ''.join(o))


NOMBRES = {'FRENTE': 'Frente', 'ESPALDA': 'Espalda', 'MANGA': 'Manga', 'TIRA DE CUELLO': 'Tira de cuello', 'PUÑO': 'Puño',
           'FORRO DEL FRENTE': 'Forro del frente', 'VISTA DE CUELLO': 'Vista de cuello'}
TELAS = {'principal': 'Tela principal', 'canalé del cuello': 'Canalé del cuello', 'canalé de los puños': 'Canalé de los puños', 'de forro': 'Tela de forro'}


def pagina(cab, n, total, cuerpo):
    return ('<section class="pagina"><header><div><span class="marca">%(marca)s</span><span class="prenda">%(prenda)s</span></div>'
            '<dl><div><dt>%(t_talla)s</dt><dd>%(talla)s</dd></div><div><dt>%(t_version)s</dt><dd>%(version)s</dd></div><div><dt>%(t_fecha)s</dt><dd>%(fecha)s</dd></div>'
            '<div><dt>%(t_hoja)s</dt><dd>%(hoja)s</dd></div></dl></header><main>%(cuerpo)s</main>'
            '<footer><span>%(t_ficha)s · %(marca)s · %(prenda)s · %(talla)s</span><span>%(estado)s</span></footer></section>'
            % dict(cab, hoja=_('%d de %d') % (n, total), cuerpo=cuerpo, t_talla=_('Talla'), t_version=_('Versión'), t_fecha=_('Fecha'),
                   t_hoja=_('Hoja'), t_ficha=_('Ficha técnica')))


if __name__ == '__main__':
    args = sys.argv[1:]; IDI = args[args.index('--idioma') + 1] if '--idioma' in args else 'es'; idioma.usar(IDI); EN = IDI == 'en'
    cfg, m = patron.cargar(sys.argv[1]); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
    cfg, avisos = idioma.textos(cfg, sys.argv[1], IDI)
    for a in avisos: print('AVISO:', a)
    piezas, datos = patron.trazar(m); c = datos['costuras']; aqui = os.path.dirname(os.path.abspath(__file__))
    cc = cfg.get('colores', {}); negro, lila = cc.get('cuerpo', '#29282c'), cc.get('cuello', '#7c6f8a')
    col = dict(cuerpo=aclarar(negro, 0.90), puno=aclarar(negro, 0.80), interior=aclarar(negro, 0.74),
               cuello=aclarar(lila, 0.50), cuello_dentro=aclarar(lila, 0.30), hilo=cc.get('hilo', lila), bordado=cc.get('bordado', '#822e44'))
    pl = Plano(m, piezas, datos, col)
    carpeta = os.path.dirname(os.path.abspath(sys.argv[1])); bd = cfg.get('bordado')
    if bd: pl.rotulos = [leer_rotulo(r, carpeta) for r in bd['rotulos']]
    tol = cfg.get('tolerancias_mm', {}); tg, tc = tol.get('grandes', 10), tol.get('chicas', 5)
    lt = pl.letra; sin_puno = pl.sin_puno
    filas = [('pecho', 'Ancho de pecho', 'De costado a costado, 2.5 cm abajo de la axila', m['pecho'], tg),
             ('largo', 'Largo total', 'Del punto alto del hombro (junto al cuello) al bajo', m['largo'], tg),
             ('hombros', 'Ancho de hombros', 'De costura a costura, en línea recta', m['hombros'], tg),
             ('manga', 'Largo de manga', 'De la costura del hombro a la orilla de la manga' if sin_puno else 'De la costura del hombro al final del puño', m['manga'], tg),
             ('sisa', 'Sisa', 'En línea recta, de la punta del hombro a la axila', c['sisa_recta'], tc),
             ('boca', 'Boca de manga', 'En plano, en la orilla de la manga' if sin_puno else 'Manga en plano, antes de recogerla en el puño', m['boca_manga'] / 2, tc)]
    if not sin_puno:
        filas += [('puno', 'Ancho de puño', 'En plano y sin estirar', m['puno'] / 2, tc),
                  ('alto_puno', 'Alto de puño', 'Ya doblado y cosido', m['alto_puno'], 3)]
    filas += [('cuello', 'Ancho de cuello', 'De costura a costura, entre los puntos altos del hombro', m['cuello_ancho'], tc),
              ('caida_frente', 'Caída de cuello, frente', 'Del nivel del punto alto del hombro a la costura, al centro', m['cuello_caida_frente'], tc),
              ('caida_espalda', 'Caída de cuello, espalda', idioma.ya(_('Igual que %s, por la espalda (dibujada en la hoja 2)') % lt['caida_frente']), m['cuello_caida_espalda'], 3),
              ('canale', 'Alto del canalé de cuello', 'Ya doblado y cosido', m['canale_cuello'], 2),
              ('bajo', 'Ancho de bajo', 'De costado a costado, en la orilla', m['pecho'], tg),
              ('dobladillo', 'Dobladillo del bajo' if sin_puno else 'Dobladillo', 'De la orilla al pespunte de arriba', m['dobladillo'], 2)]
    if sin_puno: filas.append(('dobladillo_manga', 'Dobladillo de la manga', 'De la orilla de la manga al pespunte de arriba', m['dobladillo_manga'], 2))
    filas = [(lt[k], _(b), _(d), val, t) for k, b, d, val, t in filas]
    tabla = ''.join('<tr><td class="l"><i>%s</i></td><td class="b">%s</td><td class="g">%s</td><td class="n">%s</td>%s<td class="t">± %s</td><td class="v"></td></tr>'
                    % (a, E(b), E(d), cm(val), '<td class="n p">%s</td>' % pulg(val) if EN else '', cm(t) + (' · %s' % pulg(t) if EN else ''))
                    for a, b, d, val, t in filas)
    # --- tela: cuánto comprar
    ancho_tela = float(cfg.get('ancho_tela_mm', 1500)); bloque, prueba = (50.0, 300.0) if bd else (0.0, 0.0)
    lug, usado, dos, centros = acomodo_tela(piezas, ancho_tela, bloque=bloque, prueba=prueba)
    comprar = math.ceil(usado * 1.10 / 100) / 10                  # 10 % más: encogimiento y emparejar las orillas
    pz = {p.nombre: p for p in piezas['completas']}; ti, pu = pz['TIRA DE CUELLO'], pz.get('PUÑO')
    forros = [p for p in piezas['completas'] if p.tela == 'de forro']     # forro del frente y vista: van en otra tela
    ancho_forro = float(cfg.get('ancho_forro_mm', 1500))
    if forros:                                                    # lado a lado si caben a lo ancho; si no, una tras otra
        usado_f = max(p.alto for p in forros) if sum(p.ancho for p in forros) + 10 * (len(forros) - 1) <= ancho_forro else sum(p.alto + 10 for p in forros) - 10
        comprar_f = math.ceil(usado_f * 1.10 / 100) / 10
    rep = dict(tela=_('%.1f m de largo, en tela de %.2f m de ancho o más') % (comprar, ancho_tela / 1000),
               canale_cuello=_('Un tramo de %d × %d cm') % (math.ceil(ti.alto / 10) + 3, math.ceil(ti.ancho / 50) * 5 + 5),
               canale_punos=_('Un tramo de %d × %d cm') % (math.ceil(pu.alto / 10) + 3, math.ceil(2 * pu.ancho / 50) * 5 + 5) if pu else '',
               hombro='%d' % math.ceil(c['hombro'] / 10 + 2), dobladillo=cm(m['dobladillo']), margen=cm(m['margen'], 0),
               dobladillo_manga=cm(m['dobladillo_manga']), boca=cm(m['boca_manga']),
               forro=_('%.1f m de largo, en tela de %.2f m de ancho o más') % (comprar_f, ancho_forro / 1000) if forros else '',
               vista=cm(m['vista_cuello']), vista_hombro=cm(m['vista_hombro']), forro_doblez=cm(m['forro_sobre_doblez']), margen_forro=cm(m['margen_forro']))
    rep.update(hb='8', hb2='9')                                   # hojas del bordado: van después de las 7 de confección
    fmt = lambda s: E(s.format(**rep))
    lista = lambda clave, et='li': ''.join('<%s>%s</%s>' % (et, fmt(x), et) for x in cfg.get(clave, []))
    pares = lambda clave: ''.join('<tr><td class="b">%s</td><td>%s</td></tr>' % (E(a), fmt(b)) for a, b in cfg.get(clave, []))
    materiales = ''.join('<tr><td class="b">%s</td><td>%s</td><td>%s</td></tr>' % (E(a), fmt(b), fmt(q)) for a, b, q in cfg.get('materiales', []))
    hilo = {True: _('Los canales del canalé, a lo corto de la pieza'), False: _('La flecha de hilo, a lo largo de la tela')}
    corte = ''.join('<tr><td class="b">%s</td><td class="n">%d</td><td>%s</td><td class="n">%s × %s</td><td>%s</td></tr>' % (
        E(_(NOMBRES[p.nombre])), p.cortar, E(_(TELAS[p.tela])), cm(p.ancho), cm(p.alto), hilo[p.elastico]) for p in piezas['completas'])
    costuras = [('Costado (cada uno)', c['costado'], 'Frente con espalda'), ('Hombro (cada uno)', c['hombro'], 'Frente con espalda'),
                ('Sisa (cada una, en frente y en espalda)', c['sisa'], 'Las dos juntas reciben la copa de la manga'), ('Copa de la manga', c['copa_manga'], 'Igual a dos sisas'),
                ('Bajo del brazo', c['bajo_el_brazo'], 'La manga consigo misma'), ('Escote completo', c['escote'], idioma.ya(_('Frente %s + espalda %s') % (cm(c['escote_frente']), cm(c['escote_espalda'])))),
                ('Tira de cuello', c['tira_de_cuello'], idioma.ya(_('El %d %% del escote: se cose estirándola') % round(datos['cuello']['proporcion_tira'] * 100))),
                ('Boca de manga', c['boca_manga'], 'Contorno completo')]
    costuras += ([('Orilla del dobladillo de la manga', c['orilla_del_dobladillo_de_manga'], 'Más larga que la boca: al doblarla queda del ancho de la manga a esa altura')] if sin_puno
                 else [('Puño', c['puno'], 'Se estira al coser hasta igualar la boca de la manga')])
    largos = ''.join('<tr><td class="b">%s</td><td class="n">%s</td><td class="g">%s</td></tr>' % (E(_(a)), cm(val), E(_(d))) for a, val, d in costuras)
    pasos = ''.join('<li><b>%s.</b> %s</li>' % (E(a), fmt(b)) for a, b in cfg.get('pasos', []))
    chips = ''.join('<span class="chip"><i style="background:%s"></i>%s</span>' % (E(h), E(n)) for n, h in cfg.get('muestras_de_color', []))
    corte_nota = _('Las piezas grandes caben de dos en dos a lo ancho. Con el patrón de plotter se corta con la tela abierta. Con el de hojas carta '
                  '(medias piezas), se doblan las dos orillas de la tela hacia el centro para tener dos dobleces: sobre uno va el frente y sobre el otro la espalda, '
                  'y más abajo una manga en cada doblez (las líneas punteadas del dibujo).') if dos else _(
                  'Las piezas no caben de dos en dos a lo ancho de esta tela: van una tras otra, con la tela doblada por la mitad a lo largo.')
    cab = dict(marca=E(cfg.get('marca', '')), prenda=E(cfg.get('prenda', '')), talla=E(cfg.get('talla', '')), version=E(str(cfg.get('version', '1'))),
               fecha=E(cfg.get('fecha', '')), estado=E(cfg.get('estado', '')))
    PDF = 'tech-pack.pdf' if EN else 'ficha-tecnica.pdf'
    signo = lambda color, grueso: '<svg width="9mm" height="2mm" viewBox="0 0 90 20"><path d="M2 10H88" stroke="%s" stroke-width="%s" stroke-dasharray="8 5" fill="none"/></svg>' % (color, grueso)
    T_, k_ = pl.T, pl.k; pc_ = ((k_[0][0] + k_[2][0]) / 2, (k_[0][1] + k_[2][1]) / 2); an, al = 236.0, 148.0     # zona de cada detalle, mm
    cerca = [('frente', (-an / 2, -m['cuello_caida_frente'] - 36, an / 2, -m['cuello_caida_frente'] - 36 + al), _('Cuello'),
              _('canalé lila, pespunte a 4 mm; por dentro, la vista de la nuca con la etiqueta') if pl.vi else _('canalé lila, pespunte a 4 mm y etiqueta de la nuca por dentro')),
             ('espalda' if pl.fo else 'frente', (T_[0] - 150, T_[1] - al + 34, T_[0] - 150 + an, T_[1] + 34), _('Hombro y sisa') + (' ' + _('(espalda)') if pl.fo else ''),
              _('costura por fuera, cargada hacia la espalda en el hombro y hacia el cuerpo en la sisa: orilla cruda a 6 mm y pespunte lila a 3 mm') if pl.fo
              else _('costura por fuera: orilla cruda a 6 mm y pespunte lila a 3 mm')),
             ('frente', (pc_[0] - an + 62, pc_[1] - al / 2, pc_[0] + 62, pc_[1] + al / 2)) + (
                 (_('Orilla de la manga'), _('sin puño: dobladillo de %s cm con doble pespunte al tono, como el bajo') % cm(m['dobladillo_manga'])) if sin_puno
                 else (_('Puño'), _('canalé al tono; la manga llega recogida, con pespunte lila a 4 mm')))]
    h2 = lambda titulo, sub='': '<h2>%s%s</h2>' % (titulo, ' <span>%s</span>' % sub if sub else '')
    hojas = [
        # 1 · frente y tabla de medidas
        '<p class="aviso">%s</p>' % (_('<b>Propuesta.</b> %s. Va junto con el patrón a tamaño real.') % E(cfg.get('estado', '')))
        + h2(_('Vista de frente'), _('prenda tendida en plano · escala 1:10')) + '<div class="plano">%s</div>' % pl.svg('frente')
        + h2(_('Medidas de la prenda terminada'), _('en centímetros'))
        + '<table class="medidas"><thead><tr><th></th><th>%s</th><th>%s</th><th class="n">cm</th>%s<th class="t">%s</th><th class="v">%s</th></tr></thead><tbody>%s</tbody></table>' % (
            _('Medida'), _('Cómo se mide'), '<th class="n p">in</th>' if EN else '', _('Tolerancia'), _('Muestra'), tabla)
        + '<p class="nota">%s</p>' % (_('Se mide la prenda ya cosida, tendida sobre una mesa y sin estirar. La última columna se llena a mano con lo que mida la muestra. '
          'El hombro baja %d°: su punta queda %s cm más abajo que el punto alto del hombro. %s')
          % (m['inclinacion_hombro'], cm(datos['puntos']['caida_hombro']), E(cfg.get('nota_talla', '')))),
        # 2 · espalda y detalles
        h2(_('Vista de espalda'), _('escala 1:10')) + '<div class="plano">%s</div>' % pl.svg('espalda')
        + '<p class="signos"><span>%s%s</span><span>%s%s</span>' % (signo(col['hilo'], 2.2), _('pespunte con hilo lila'), signo(TINTA, 1.6), _('pespunte al tono'))
        + '<span><svg width="5mm" height="2.6mm" viewBox="0 0 50 26"><rect x="2" y="2" width="46" height="22" fill="#fff" stroke="%s" stroke-width="1.6"/></svg>%s</span>%s</p>' % (TINTA, _('etiqueta tejida'), chips)
        + h2(_('De cerca'), _('escala 1:4, con los pespuntes a su distancia real')) + '<div class="tres">%s</div>' % ''.join(
            '<figure>%s<figcaption><b>%s.</b> %s</figcaption></figure>' % (pl.svg(vista, 4.0, caja), E(t1), E(t2)) for vista, caja, t1, t2 in cerca),
        # 3 · detalles y materiales
        h2(_('Detalles de confección')) + '<table class="pares">%s</table>' % pares('detalles')
        + h2(_('Materiales'), _('para una pieza')) + '<table class="mat"><thead><tr><th>%s</th><th>%s</th><th>%s</th></tr></thead><tbody>%s</tbody></table>' % (
            _('Material'), _('Cuál'), _('Cuánto'), materiales),
        # 4 · corte, acomodo y largo de cada costura
        h2(_('Piezas a cortar'), _('medidas con márgenes incluidos, en centímetros'))
        + '<table class="corte"><thead><tr><th>%s</th><th class="n">%s</th><th>%s</th><th class="n">%s</th><th>%s</th></tr></thead><tbody>%s</tbody></table>' % (
            _('Pieza'), _('Cortar'), _('En'), _('Ancho × alto'), _('Se acomoda siguiendo'), corte)
        + '<p class="nota">%s</p>' % (_('El patrón ya trae los márgenes: %s cm en todas las costuras y %s cm de dobladillo%s. Los piquetes (rayitas en la orilla) marcan dónde casan las piezas: '
          'se cortan 3 mm hacia adentro, no más.') % (cm(m['margen'], 0), cm(m['dobladillo']), _(' en el bajo (%s cm en la boca de cada manga)') % cm(m['dobladillo_manga']) if sin_puno else '')
                                    + (' ' + _('El forro y la vista de cuello van en otra tela: ver la tabla de materiales.') if forros else ''))
        + h2(_('Acomodo sobre la tela'), _('tela principal de %.2f m de ancho') % (ancho_tela / 1000))
        + '<div class="dos"><div>%s</div><div><p>%s</p><p>%s</p><p>%s</p><p>%s</p></div></div>' % (
            svg_tela(lug, ancho_tela, usado, dos, centros, 86), corte_nota + (' ' + _('Frente y espalda se cortan primero como bloques, %s cm más grandes por cada lado (rectángulos punteados), '
            'para bordarlos en plano; se recortan con el patrón hasta después del bordado y del reposo. El cuadro de %d × %d cm es para la prueba de bordado.')
            % (cm(bloque, 0), prueba / 10, prueba / 10) if bloque else ''),
            _('Ocupan <b>%.2f m</b> de largo. Conviene comprar <b>%.1f m</b>: el resto cubre lo que encoge la tela al lavarla y el emparejado de las orillas.') % (usado / 1000, comprar),
            _('Todas las piezas van en el mismo sentido, con su flecha de hilo a lo largo de la tela.'),
            _('El canalé es otra tela: la tira del cuello se corta con sus canales a lo corto de la pieza, para que estire a lo largo.') if sin_puno else
            _('El canalé es otra tela: la tira del cuello y los puños se cortan con sus canales a lo corto de la pieza, para que estiren a lo largo.'))
        + h2(_('Largo de cada costura'), _('en centímetros, sobre la línea de costura')) + '<table class="largos">%s</table>' % largos
        + '<p class="nota">%s</p>' % _('Sirve para revisar el patrón antes de cortar: dos orillas que se cosen juntas deben medir lo mismo, salvo el canalé, que va más corto a propósito.'),
        # 5 · orden de costura
        h2(_('Orden de costura')) + '<ol class="pasos">%s</ol>' % pasos
        + ('<p class="nota">%s</p>' % fmt(cfg['nota_costura']) if cfg.get('nota_costura') else ''),
        # 6 · cómo queda por dentro, puntadas y acabados
        ((h2(_('Por dentro'), _('cortes sin escala')) + cortes(col, m, pl.vi is not None, pl.fo is not None)) if forros else '')
        + h2(_('Puntadas y agujas')) + '<ul>%s</ul>' % lista('puntadas')
        + h2(_('Acabados')) + '<ul>%s</ul>' % lista('acabados'),
        # 7 · estampado, cuidado y muestra
        h2(_('Estampado')) + lista('estampado', 'p')
        + h2(_('Cuidado de la prenda'), _('propuesta: se confirma con la tela definitiva y la muestra')) + '<ul>%s</ul>' % lista('cuidado')
        + h2(_('Plan de la muestra')) + '<ol class="pasos">%s</ol>' % lista('muestra'),
    ]
    if bd:                                                         # 8 · el rótulo bordado
        ESCALAS = (1.0, 2.0, 2.5, 5.0, 10.0, 20.0)
        orden = sorted(pl.rotulos, key=lambda r: r['vista'] != 'frente')    # primero los del frente

        def papel(r, e):                                           # ancho y alto de la figura en mm de papel
            caida = m['cuello_caida_frente'] if r['vista'] == 'frente' else m['cuello_caida_espalda']
            return r['ancho'] / e + 38, (caida + r['bajo_cuello_mm'] + r['alto']) / e + 14
        esc = [next((e for e in ESCALAS if papel(r, e)[0] <= 100 and papel(r, e)[1] <= 80), ESCALAS[-1]) for r in orden]
        while sum(papel(r, e)[0] for r, e in zip(orden, esc)) + 6 * (len(orden) - 1) > 175:   # que quepan en un renglón
            i = min((i for i in range(len(esc)) if esc[i] < ESCALAS[-1]), key=lambda i: esc[i], default=None)
            if i is None: break
            esc[i] = ESCALAS[ESCALAS.index(esc[i]) + 1]
        escala = {id(r): e for r, e in zip(orden, esc)}

        def figura(r):                                             # el rótulo sobre el plano, con aire para sus cotas
            e = escala[id(r)]; caida = m['cuello_caida_frente'] if r['vista'] == 'frente' else m['cuello_caida_espalda']
            y_fin = caida + r['bajo_cuello_mm'] + r['alto']; x = r['ancho'] / 2 + 19 * e
            sv = pl.svg(r['vista'], e, (-x, -(y_fin + 10 * e), x, 4 * e))
            sv = sv.replace('</svg>', cotas_rotulo(r, m, e) + '</svg>')
            pie = _('Centrado; la orilla de arriba se mide desde la costura del cuello, al centro del frente.') if r['vista'] == 'frente' else \
                _('Centrado; la orilla de arriba se mide desde la costura del cuello, al centro de la espalda.')
            return '<figure>%s<figcaption><b>%s.</b> %s</figcaption></figure>' % (sv, E(r['lugar']), E(pie))
        escalas = list(dict.fromkeys('1:%g' % e for e in esc))
        fotos = ''.join('<figure><img src="file://%s"><figcaption>%s</figcaption></figure>' % (os.path.abspath(os.path.join(carpeta, f)), E(t))
                        for f, t in bd.get('fotos', []) if os.path.exists(os.path.join(carpeta, f)))
        for f, _t in bd.get('fotos', []):
            if not os.path.exists(os.path.join(carpeta, f)): print('AVISO: no está la foto %s; la hoja %s sale sin ella' % (f, rep['hb']))
        filas_r = ''.join('<tr><td class="b">%s</td><td class="n">%s × %s cm</td><td>%s</td><td>%s</td><td class="g">%s</td></tr>' % (
            E(r['lugar']), cm(r['ancho']), cm(r['alto']), fmt(r['posicion']), fmt(r['tecnica']), E(r['arte'])) for r in pl.rotulos)
        hojas.append(
            '<p class="aviso">%s</p>' % fmt(bd['aspecto'])
            + h2(_('Dónde va'), _('medidas de la prenda terminada; escala %s') % _(' y ').join(escalas))
            + '<div class="rot">%s</div>' % ''.join('<div>%s</div>' % figura(r) for r in orden)
            + '<table class="rotulos"><thead><tr><th>%s</th><th class="n">%s</th><th>%s</th><th>%s</th><th>%s</th></tr></thead><tbody>%s</tbody></table>' % (
                _('Rótulo'), _('Medida'), _('Posición'), _('Técnica'), _('Arte para ponchar'), filas_r)
            + (('<div class="fotos">%s</div>' % fotos) if fotos else ''))
        hojas.append(                                              # 9 · cómo se hace
            h2(_('Indicaciones para el taller de bordado')) + '<ul>%s</ul>' % ''.join('<li>%s</li>' % fmt(x) for x in bd['taller'])
            + h2(_('Antes de pedir la cotización'), _('preguntar al taller')) + '<ul>%s</ul>' % ''.join('<li>%s</li>' % fmt(x) for x in bd.get('preguntas', []))
            + h2(_('Prueba antes de bordar la prenda')) + '<p>%s</p><ol class="pasos">%s</ol>' % (fmt(bd['prueba']), ''.join('<li>%s</li>' % fmt(x) for x in bd['variantes']))
            + '<p class="nota">%s</p>' % fmt(bd['nota']))
    fr_ = cfg.get('fotos_referencia')
    if fr_:                                                        # fotos reales de otras prendas, con marcas: de 4 en 4
        fotos_r = fr_['fotos']
        for i in range(0, len(fotos_r), 4):
            hojas.append(h2(_('Fotos de referencia'), _('otras prendas, solo para mostrar la técnica'))
                         + ('<p class="aviso">%s</p>' % fmt(fr_['nota']) if i == 0 and fr_.get('nota') else '')
                         + '<div class="fotosref">%s</div>' % ''.join(foto_referencia(f, carpeta) for f in fotos_r[i:i + 4]))
        if fr_.get('pendientes'):                                  # lo que ninguna foto libre muestra: se fotografía en la muestra
            hojas[-1] += (h2(_('Fotos que faltan'), _('tomarlas de la muestra y agregarlas aquí'))
                          + '<ol class="pasos">%s</ol>' % ''.join('<li>%s</li>' % fmt(x) for x in fr_['pendientes']))
    t = open(os.path.join(aqui, 'ficha.tpl.html'), encoding='utf-8').read()
    fuente = os.path.join(aqui, '..', 'prenda3d', 'fuentes', 'UnifrakturCook-Bold.ttf')
    t = t.replace('/*FUENTE*/', 'file://' + os.path.abspath(fuente)).replace('/*TITULO*/', '%s · %s · %s' % (_('Ficha técnica'), cab['marca'], cab['prenda']))
    t = t.replace('<html lang="es">', '<html lang="%s">' % IDI)
    t = t.replace('/*PAGINAS*/', ''.join(pagina(cab, i + 1, len(hojas), h) for i, h in enumerate(hojas)))
    ruta = os.path.join(out, '_ficha.html'); open(ruta, 'w', encoding='utf-8').write(t)
    r = subprocess.run(['node', os.path.join(aqui, 'pdf.js'), ruta, os.path.join(out, PDF)], capture_output=True, text=True)
    print((r.stdout + r.stderr).strip())
    if r.returncode: sys.exit(1)
    if '--html' not in sys.argv: os.remove(ruta)
    if idioma.FALTAN: print('AVISO: textos sin traducir en idioma.py:\n  ' + '\n  '.join(idioma.FALTAN))
    print(PDF + ' · %d hojas · tela a comprar %.1f m (las piezas ocupan %.2f m en tela de %.2f m de ancho)' % (len(hojas), comprar, usado / 1000, ancho_tela / 1000))
