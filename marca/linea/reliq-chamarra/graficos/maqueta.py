"""Plano de la chamarra Reliq por la espalda (talla M, propuesta) con los gráficos colocados.

Dibujo propio en milímetros: cuerpo de 62 cm de ancho y 70 cm de largo, hombro caído, mangas
colgando, puños y pretina de canalé, gorro. Los gráficos se insertan como vectores a su tamaño
real, así la vista muestra la proporción verdadera.

Uso: python3 maqueta.py   → vistas/maqueta-espalda-A.png, -B.png y -fondo.png (las que se puedan)
"""
import json
import os
import re
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
ARCH = os.path.join(AQUI, 'archivos')
VISTAS = os.path.join(AQUI, 'vistas')

TELA = '#9d9d9d'
TELA_SOMBRA = '#8f8f8f'
LINEA = '#2a2a2a'


def contenido(nombre):
    """(ancho_mm, alto_mm, viewBox, interior) de archivos/<nombre>.svg, o None si no existe."""
    ruta = os.path.join(ARCH, nombre + '.svg')
    if not os.path.exists(ruta):
        return None
    s = open(ruta).read()
    w, h = (float(v) for v in re.search(r'width="([\d.]+)mm" height="([\d.]+)mm"', s).groups())
    vb = re.search(r'viewBox="([^"]+)"', s).group(1)
    ini = s.index('>', s.index('<svg')) + 1
    interior = s[ini:s.rindex('</svg>')]
    interior = re.sub(r'<title>.*?</title>', '', interior, flags=re.S)
    # ids únicos por inserción (el SVG final puede llevar la misma pieza dos veces)
    return w, h, vb, interior


def pieza(nombre, cx, cy, ancho=None, giro=0.0, n=[0]):
    """Inserta la pieza centrada en (cx, cy) mm, a su tamaño real (o al `ancho` dado)."""
    c = contenido(nombre)
    if c is None:
        return ''
    w, h, vb, interior = c
    if ancho:
        h, w = h * ancho / w, ancho
    n[0] += 1
    interior = interior.replace('id="recorte"', 'id="r%d"' % n[0]).replace('url(#recorte)', 'url(#r%d)' % n[0])
    interior = interior.replace('id="contorno"', 'class="contorno"').replace('id="vino"', 'class="vino"')
    return ('<g transform="translate(%.2f %.2f) rotate(%.2f)"><svg x="%.2f" y="%.2f" width="%.2f" height="%.2f" '
            'viewBox="%s" overflow="hidden">%s</svg></g>' % (cx, cy, giro, -w / 2, -h / 2, w, h, vb, interior))


# ---------------------------------------------------------------- silueta (espalda)
# origen: centro del escote de la espalda; y hacia abajo; mm

CUERPO = ('M-128 2 C-60 12 60 12 128 2 L300 42 C304 120 306 200 308 290 L306 630 L300 700 '
          'L-300 700 L-306 630 L-308 290 C-306 200 -304 120 -300 42 Z')
PRETINA = 'M-306 630 L306 630 L300 700 L-300 700 Z'


def manga(lado):
    """Manga colgando, vista por la espalda; lado = -1 izquierda del dibujo, 1 derecha.
    Hombro caído: la manga empieza en el borde del cuerpo, baja casi recta y se angosta al puño."""
    s = lado
    d = ('M{a} 42 C{b} 52 {c} 78 {d} 112 C{e} 260 {f} 450 {g} 604 L{h} 610 '
         'C{i} 470 {j} 360 {k} 262 L{l} 250 C{m} 160 {n} 90 {a} 42 Z').format(
        a=300 * s, b=360 * s, c=420 * s, d=462 * s, e=478 * s, f=490 * s, g=500 * s, h=368 * s,
        i=352 * s, j=330 * s, k=316 * s, l=306 * s, m=305 * s, n=303 * s)
    puno = 'M{0} 604 L{1} 610 L{2} 692 L{3} 688 Z'.format(500 * s, 368 * s, 372 * s, 497 * s)
    return d, puno


GORRO = ('M-128 2 C-165 -40 -172 -130 -150 -200 C-125 -275 -60 -315 0 -318 C60 -315 125 -275 150 -200 '
         'C172 -130 165 -40 128 2 C60 12 -60 12 -128 2 Z')


def plano(piezas, fondo_hoja=None):
    capas = []
    defs = []
    # gorro detrás del cuerpo
    capas.append('<path d="%s" fill="%s" stroke="%s" stroke-width="2.2"/>' % (GORRO, TELA_SOMBRA, LINEA))
    capas.append('<path d="M0 -318 C2 -220 2 -110 0 9" fill="none" stroke="%s" stroke-width="1.4"/>' % LINEA)
    for s in (-1, 1):
        m, p = manga(s)
        capas.append('<path d="%s" fill="%s" stroke="%s" stroke-width="2.2"/>' % (m, TELA, LINEA))
        capas.append('<path d="%s" fill="%s" stroke="%s" stroke-width="2.2"/>' % (p, TELA_SOMBRA, LINEA))
    capas.append('<path d="%s" fill="%s" stroke="%s" stroke-width="2.2"/>' % (CUERPO, TELA, LINEA))
    capas.append('<path d="%s" fill="%s" stroke="%s" stroke-width="2.2"/>' % (PRETINA, TELA_SOMBRA, LINEA))
    if fondo_hoja:
        # estampado completo: la hoja repetida recortada con el cuerpo y las mangas
        defs.append('<clipPath id="tela"><path d="%s"/><path d="%s"/><path d="%s"/></clipPath>'
                    % (CUERPO, manga(-1)[0], manga(1)[0]))
        c = contenido(fondo_hoja)
        if c:
            w, h, vb, interior = c
            capas.append('<g clip-path="url(#tela)"><svg x="%.1f" y="%.1f" width="%.1f" height="%.1f" viewBox="%s">%s</svg></g>'
                         % (-w / 2, -40, w, h, vb, interior.replace('id="m"', 'id="mh"').replace('url(#m)', 'url(#mh)')))
            capas.append('<path d="%s" fill="none" stroke="%s" stroke-width="2.2"/>' % (CUERPO, LINEA))
            for s in (-1, 1):
                capas.append('<path d="%s" fill="none" stroke="%s" stroke-width="2.2"/>' % (manga(s)[0], LINEA))
            capas.append('<path d="%s" fill="%s" stroke="%s" stroke-width="2.2"/>' % (PRETINA, TELA_SOMBRA, LINEA))
    # costuras de hombro caído
    capas.append('<path d="M-300 42 C-305 120 -306 200 -308 290 M300 42 C305 120 306 200 308 290" '
                 'fill="none" stroke="%s" stroke-width="1.4" stroke-dasharray="5 4"/>' % LINEA)
    capas += piezas
    vb = (-565, -355, 1130, 1080)
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%d %d %d %d" width="%d" height="%d">'
            '<defs>%s</defs><rect x="%d" y="%d" width="%d" height="%d" fill="#ece9e4"/>%s</svg>'
            % (vb + (vb[2], vb[3]) + (''.join(defs),) + vb + (''.join(capas),)))


def colocacion(espalda):
    """Gráficos de una variante: pieza de espalda a 8 cm bajo el escote, espadas en las mangas y
    la cruz al centro del gorro."""
    out = []
    if espalda:
        c = contenido(espalda)
        if c:
            out.append(pieza(espalda, 0, 80 + c[1] / 2))
    # manga: eje del hombro al puño (vista por la espalda: la izquierda del dibujo es la manga derecha)
    for s, nom in ((-1, 'manga-espada-der'), (1, 'manga-espada-izq')):
        x0, y0, x1, y1 = 392 * s, 96, 432 * s, 600
        import math
        ang = math.degrees(math.atan2(x1 - x0, y1 - y0))
        out.append(pieza(nom, (x0 + x1) / 2, (y0 + y1) / 2 + 8, giro=-ang))
    out.append(pieza('gorro-cruz', 0, -175, ancho=80))
    return [o for o in out if o]


def main():
    os.makedirs(VISTAS, exist_ok=True)
    variantes = [('A', colocacion('espalda-corazon'), None), ('B', colocacion('espalda-cruz'), None),
                 ('fondo', colocacion(None), 'fondo-reliquias-hoja')]
    trabajos = []
    for clave, piezas, hoja in variantes:
        ruta = os.path.join(VISTAS, 'maqueta-espalda-%s.svg' % clave)
        with open(ruta, 'w') as fh:
            fh.write(plano(piezas, hoja))
        trabajos.append(ruta)
    raiz = subprocess.run(['npm', 'root', '-g'], capture_output=True, text=True).stdout.strip()
    js = r'''
const fs=require('fs');const {chromium}=require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1130,height:1080},deviceScaleFactor:1.5});
for(const r of JSON.parse(process.argv[1])){await p.setContent('<html><body style="margin:0">'+fs.readFileSync(r,'utf8')+'</body></html>');
await p.screenshot({path:r.replace(/\.svg$/,'.png')});fs.unlinkSync(r);}
await b.close();})();'''
    subprocess.run(['node', '-e', js, json.dumps(trabajos)], env=dict(os.environ, NODE_PATH=raiz), check=True)
    print('\n'.join(t.replace('.svg', '.png') for t in trabajos))


if __name__ == '__main__':
    main()
