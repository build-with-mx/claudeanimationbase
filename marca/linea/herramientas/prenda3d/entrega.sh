#!/bin/bash
# Uso: entrega.sh <carpeta_sim> <carpeta_salida> [hoja.json] [fuente.ttf]
# Saca las fotos, el video de giro y la hoja de presentación de una prenda ya armada con hacer.sh.
#  · Con Blender instalado (ver LEEME, "Fotos de estudio"): fotos y giro con estudio.py, en <carpeta_sim>/estudio.
#    En 4 núcleos sin tarjeta gráfica son ~40 min de fotos y ~40 min de giro. Lo que ya está hecho no se repite:
#    si cambió la prenda o la textura, borra <carpeta_sim>/estudio antes de volver a correrlo.
#  · Sin Blender, o con SIN_BLENDER=1: capturas del visor web (visor_4k.html); tarda un par de minutos.
# Variables: BLENDER_PY (el Python que tiene bpy), GIRO (cuadros del video, 120; 0 = sin video), LADO_GIRO (pixeles, 800).
# hoja.json lleva los textos de la hoja (marca, prenda, nombre, estado, fecha, paleta, detalles, medidas, nota) y,
# si se quiere, qué fotos van: "fotos": {"grandes": [["frente", "Frente"], ...], "chicas": [["detalle-cuello", "Cuello"], ...]}.
# OJO: la carpeta <carpeta_salida>/fotos se vacía y se vuelve a llenar.
set -e -o pipefail
D=$(cd "$1" && pwd); mkdir -p "$2"; O=$(cd "$2" && pwd); H=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d)
BL="${BLENDER_PY:-$H/../../../../.herramientas/blender/venv/bin/python}"; N="${GIRO:-120}"
mkdir -p "$T/a"
if [ -x "$BL" ] && [ "${SIN_BLENDER:-0}" != 1 ]; then
  "$BL" "$H/estudio.py" "$D" "$D/estudio" --continuar --lado 1600 --muestras 96 \
        --giro "$N" --lado_giro "${LADO_GIRO:-800}" --muestras_giro 32 | grep -a "^foto\|^listo\|rror"
  cp "$D"/estudio/*.png "$T/a/"; G="$D/estudio/giro"
else
  node "$H/fotos.js" fotos "$D/visor_4k.html" "$T/a" 1600 1600 1 0,4,1,0,frente 180,4,1,0,espalda 35,6,1,0,tres-cuartos -145,6,1,0,tres-cuartos-espalda 90,4,1,0,lado
  node "$H/fotos.js" fotos "$D/visor_4k.html" "$T/a" 1280 1280 1 0,8,0.42,235,detalle-cuello 180,8,0.42,235,detalle-espalda 80,4,0.55,-20,detalle-manga 0,2,0.5,-60,detalle-frente 0,4,0.5,-300,detalle-bajo
  G="$T/giro"; [ "$N" = 0 ] || node "$H/fotos.js" giro "$D/visor_4k.html" "$G" 1080 1080 "$N"
fi
[ "$N" = 0 ] || ffmpeg -loglevel error -y -framerate 24 -i "$G/f%03d.png" -vf "scale=1080:1080:flags=lanczos" -c:v libx264 -pix_fmt yuv420p -crf 18 -preset slow -movflags +faststart "$O/giro.mp4"
python3 - "$T" "$O" "$H" "${3:-}" "${4:-$H/fuentes/UnifrakturCook-Bold.ttf}" <<'PY'
import sys, os, json, html, shutil, glob
from PIL import Image
T, O, H, HOJA, FUENTE = sys.argv[1:6]
os.makedirs(O + '/fotos', exist_ok=True); os.makedirs(T + '/hoja', exist_ok=True)
for viejo in glob.glob(O + '/fotos/*.jpg'): os.remove(viejo)
for f in sorted(os.listdir(T + '/a')):
    if not f.endswith('.png') or f.startswith(('_', 'prueba')): continue
    Image.open(f'{T}/a/{f}').convert('RGB').save(f'{O}/fotos/{f[:-4]}.jpg', quality=92)
    shutil.copy(f'{T}/a/{f}', f'{T}/hoja/{f}')
if HOJA:
    j = json.load(open(HOJA)); e = html.escape
    t = open(H + '/hoja.tpl.html').read()
    marca = e(j['marca']); marca = marca[:-1] + '<span>' + marca[-1] + '</span>'        # la última letra en color de acento
    paleta = ''.join(f'<p class="chip"><i style="background:{e(c)}"></i>{e(n)}<code>{e(c)}</code></p>' for n, c in j['paleta'])
    fotos = j.get('fotos', {})
    grandes = fotos.get('grandes', [['frente', 'Frente'], ['espalda', 'Espalda']])
    chicas = fotos.get('chicas', [['tres-cuartos', 'Tres cuartos'], ['detalle-cuello', 'Cuello'], ['detalle-manga', 'Manga'], ['detalle-bajo', 'Bajo y etiqueta']])
    falta = [a for a, _ in grandes + chicas if not os.path.exists(f'{T}/hoja/{a}.png')]
    if falta: sys.exit('La hoja pide fotos que no existen: ' + ', '.join(falta))
    fig = lambda k, a, pie: f'<figure><img src="{e(a)}.png" alt="{e(pie)}"><figcaption class="et"><b>{e(pie)}</b><span>{k:02d}</span></figcaption></figure>'
    rep = {'/*FUENTE*/': 'file://' + os.path.abspath(FUENTE), '/*MARCA*/': marca, '/*PRENDA*/': e(j['prenda']), '/*NOMBRE*/': e(j['nombre']),
           '/*ESTADO*/': e(j['estado']), '/*FECHA*/': e(j['fecha']), '/*PALETA*/': paleta,
           '/*GRANDES*/': ''.join(fig(k + 1, a, pie) for k, (a, pie) in enumerate(grandes)),
           '/*CHICAS*/': ''.join(fig(k + 1 + len(grandes), a, pie) for k, (a, pie) in enumerate(chicas)), '/*NCHICAS*/': str(len(chicas)),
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
