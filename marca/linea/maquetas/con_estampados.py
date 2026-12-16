#!/usr/bin/env python3
"""Pone estampados de ../estampados-goticos/ sobre las maquetas (escala 1:5).

Escribe svg/con-estampados/<prenda>.svg (capa nueva "estampados" con los PNG
incrustados, sin las capas de guias) y vistas/con-estampados/<prenda>.png.
Uso:  python3 marca/linea/maquetas/con_estampados.py
"""
import base64, os, re, subprocess, sys
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
PNG = os.path.join(AQUI, '..', 'estampados-goticos', 'png')
ESCALA = 5.0  # 1 mm de dibujo = 5 mm de prenda

# prenda -> [(id de la zona, pieza, alineacion vertical)]
COMBOS = {
    'sudadera-gorro': [('frente-zona-pecho-izquierdo', '17-alas-chicas', 'centro'),
                       ('espalda-zona-espalda', '02-corazon-espadas', 'arriba'),
                       ('lateral-zona-manga', '12-tira-espinas', 'arriba')],
    'sudadera': [('frente-zona-pecho-centro', '08-cruz-cadenas', 'arriba'),
                 ('espalda-zona-espalda', '04-ventana-gotica', 'arriba'),
                 ('lateral-zona-manga', '15-rosario', 'arriba')],
    'playera': [('frente-zona-pecho-izquierdo', '18-sello', 'centro'),
                ('espalda-zona-espalda', '01-ojo-alado', 'arriba'),
                ('lateral-zona-manga', '10-cruz-botonada', 'centro')],
    'jeans': [('frente-zona-muslo-frontal', '07-corazon-daga', 'arriba'),
              ('espalda-zona-bolsa-trasera', '11-destello', 'centro'),
              ('lateral-zona-costado', '13-tira-cadena', 'arriba')],
}


def caja_zona(svg, zid):
    m = re.search(r'<g id="%s">\s*<path d="([^"]+)"' % re.escape(zid), svg)
    nums = [float(n) for n in re.findall(r'-?\d+(?:\.\d+)?', m.group(1))]
    xs, ys = nums[0::2], nums[1::2]
    return min(xs), min(ys), max(xs), max(ys)


def quitar_grupo(svg, gid):
    i = svg.find('<g id="%s">' % gid)
    if i < 0:
        return svg
    prof, k = 0, i
    for t in re.finditer(r'<g[\s>]|</g>', svg[i:]):
        prof += 1 if t.group().startswith('<g') else -1
        if prof == 0:
            k = i + t.end()
            break
    return svg[:i] + svg[k:]


def imagen(zid, pieza, alin, caja):
    ruta = os.path.join(PNG, pieza + '.png')
    im = Image.open(ruta)
    w = im.width / 300 * 25.4 / ESCALA   # mm de dibujo
    h = im.height / 300 * 25.4 / ESCALA
    x0, y0, x1, y1 = caja
    f = min(1.0, (x1 - x0) / w, (y1 - y0) / h)  # solo se reduce si no cabe
    w, h = w * f, h * f
    x = (x0 + x1 - w) / 2
    y = y0 + 1.0 if alin == 'arriba' else (y0 + y1 - h) / 2
    b64 = base64.b64encode(open(ruta, 'rb').read()).decode()
    nota = '' if f == 1 else ' (reducida al %d%%)' % round(f * 100)
    print('  %-28s %-20s %.1f x %.1f cm%s' % (zid, pieza, w * ESCALA / 10, h * ESCALA / 10, nota))
    return ('<image id="%s" x="%.2f" y="%.2f" width="%.2f" height="%.2f" '
            'preserveAspectRatio="none" xlink:href="data:image/png;base64,%s"/>\n'
            % (pieza, x, y, w, h, b64))


def main():
    os.makedirs(os.path.join(AQUI, 'svg', 'con-estampados'), exist_ok=True)
    os.makedirs(os.path.join(AQUI, 'vistas', 'con-estampados'), exist_ok=True)
    pares = []
    for prenda, lista in COMBOS.items():
        print(prenda)
        svg = open(os.path.join(AQUI, 'svg', prenda + '.svg'), encoding='utf-8').read()
        capa = '<g id="estampados">\n' + ''.join(
            imagen(z, p, a, caja_zona(svg, z)) for z, p, a in lista) + '</g>\n'
        for g in ('zona-estampado', 'forro-guia'):
            svg = quitar_grupo(svg, g)
        # sin la guia, sus rotulos sobran
        svg = re.sub(r'<text[^>]*>Forro interior[^<]*</text>\n?', '', svg)
        # encima del color y las sombras, debajo de costuras y contorno
        svg = svg.replace('<g id="costuras">', capa + '<g id="costuras">', 1)
        if 'xmlns:xlink' not in svg:
            svg = svg.replace('<svg xmlns="http://www.w3.org/2000/svg"',
                              '<svg xmlns="http://www.w3.org/2000/svg" '
                              'xmlns:xlink="http://www.w3.org/1999/xlink"', 1)
        sal = os.path.join(AQUI, 'svg', 'con-estampados', prenda + '.svg')
        open(sal, 'w', encoding='utf-8').write(svg)
        pares.append((sal, os.path.join(AQUI, 'vistas', 'con-estampados', prenda + '.png')))
    js = r'''
const {chromium}=require('playwright');const fs=require('fs');
(async()=>{const b=await chromium.launch();const p=await b.newPage({deviceScaleFactor:1});
for(const [s,o] of JSON.parse(process.argv[process.argv.length-1])){
 const t=fs.readFileSync(s,'utf8');const m=t.match(/viewBox="0 0 ([\d.]+) ([\d.]+)"/);
 const W=2400,H=Math.round(W*m[2]/m[1]);await p.setViewportSize({width:W,height:H});
 await p.setContent('<html><body style="margin:0;background:#d0d0d0">'+t.replace(/width="[^"]+mm" height="[^"]+mm"/,'width="'+W+'" height="'+H+'"')+'</body></html>');
 await p.screenshot({path:o,clip:{x:0,y:0,width:W,height:H}});}
await b.close();})();'''
    subprocess.run(['node', '-e', js, '--', __import__('json').dumps(pares)], check=True)
    print('listo')


if __name__ == '__main__':
    main()
