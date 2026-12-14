#!/bin/bash
# Uso: entrega.sh <carpeta_sim> <carpeta_salida> [hoja.json] [fuente.ttf]
# Saca las fotos, el video de giro y la hoja de presentación a partir del visor ya armado (visor_4k.html).
# hoja.json lleva los textos de la hoja: marca, prenda, nombre, estado, fecha, paleta, detalles, medidas y nota.
set -e
D=$(cd "$1" && pwd); mkdir -p "$2"; O=$(cd "$2" && pwd); H=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d)
node "$H/fotos.js" fotos "$D/visor_4k.html" "$T/a" 1600 1600 1 0,4,1,0,frente 180,4,1,0,espalda 35,6,1,0,tres-cuartos -145,6,1,0,tres-cuartos-espalda 90,4,1,0,lado
node "$H/fotos.js" fotos "$D/visor_4k.html" "$T/b" 1280 1280 1 0,8,0.42,235,detalle-cuello 180,8,0.42,235,detalle-espalda 80,4,0.55,-20,detalle-manga 0,2,0.5,-60,detalle-frente 0,4,0.5,-300,detalle-bajo
node "$H/fotos.js" giro "$D/visor_4k.html" "$T/giro" 1080 1080 144
ffmpeg -loglevel error -y -framerate 24 -i "$T/giro/f%03d.png" -c:v libx264 -pix_fmt yuv420p -crf 20 -preset slow -movflags +faststart "$O/giro.mp4"
python3 - "$T" "$O" "$H" "${3:-}" "${4:-$H/fuentes/UnifrakturCook-Bold.ttf}" <<'PY'
import sys, os, json, html, shutil
from PIL import Image
T, O, H, HOJA, FUENTE = sys.argv[1:6]
os.makedirs(O + '/fotos', exist_ok=True); os.makedirs(T + '/hoja', exist_ok=True)
for d in ('a', 'b'):
    for f in sorted(os.listdir(T + '/' + d)):
        Image.open(f'{T}/{d}/{f}').convert('RGB').save(f'{O}/fotos/{f[:-4]}.jpg', quality=90)
        shutil.copy(f'{T}/{d}/{f}', f'{T}/hoja/{f}')
if HOJA:
    j = json.load(open(HOJA)); e = html.escape
    t = open(H + '/hoja.tpl.html').read()
    marca = e(j['marca']); marca = marca[:-1] + '<span>' + marca[-1] + '</span>'        # la última letra en color de acento
    paleta = ''.join(f'<p class="chip"><i style="background:{e(c)}"></i>{e(n)}<code>{e(c)}</code></p>' for n, c in j['paleta'])
    rep = {'/*FUENTE*/': 'file://' + os.path.abspath(FUENTE), '/*MARCA*/': marca, '/*PRENDA*/': e(j['prenda']), '/*NOMBRE*/': e(j['nombre']),
           '/*ESTADO*/': e(j['estado']), '/*FECHA*/': e(j['fecha']), '/*PALETA*/': paleta,
           '/*DETALLES*/': ''.join(f'<li>{e(x)}</li>' for x in j['detalles']),
           '/*MEDIDAS*/': ''.join(f'<tr><td>{e(a)}</td><td>{e(b)}</td></tr>' for a, b in j['medidas']), '/*NOTA*/': e(j['nota'])}
    for k, v in rep.items(): t = t.replace(k, v)
    open(T + '/hoja/hoja.html', 'w').write(t)
PY
if [ -n "${3:-}" ]; then
  node "$H/fotos.js" pagina "$T/hoja/hoja.html" "$T/hoja.png" 1200 1400 2
  python3 -c "from PIL import Image; Image.open('$T/hoja.png').convert('RGB').save('$O/hoja-3d.jpg',quality=92)"
fi
rm -rf "$T"; ls -la "$O" "$O/fotos"
