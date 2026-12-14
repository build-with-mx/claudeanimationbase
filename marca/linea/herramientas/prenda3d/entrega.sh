#!/bin/bash
# Uso: entrega.sh <carpeta_sim> <carpeta_salida>
# Saca las fotos, la hoja resumen y el video de giro a partir del visor ya armado (visor_4k.html).
set -e
D=$(cd "$1" && pwd); mkdir -p "$2"; O=$(cd "$2" && pwd); H=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d)
node "$H/fotos.js" fotos "$D/visor_4k.html" "$T/a" 1600 1280 1 0,4,1,0,frente 180,4,1,0,espalda 35,6,1,0,tres-cuartos -145,6,1,0,tres-cuartos-espalda 90,4,1,0,lado
node "$H/fotos.js" fotos "$D/visor_4k.html" "$T/b" 1280 1280 1 0,8,0.42,235,detalle-cuello 180,8,0.42,235,detalle-espalda 80,4,0.55,-20,detalle-manga 0,2,0.5,-60,detalle-frente
node "$H/fotos.js" giro "$D/visor_4k.html" "$T/giro" 1080 1080 144
ffmpeg -loglevel error -y -framerate 24 -i "$T/giro/f%03d.png" -c:v libx264 -pix_fmt yuv420p -crf 21 -preset slow -movflags +faststart "$O/giro.mp4"
python3 - "$T" "$O" <<'PY'
import sys,os
from PIL import Image
T,O=sys.argv[1:3]
os.makedirs(O+'/fotos',exist_ok=True)
for d in ('a','b'):
    for f in sorted(os.listdir(T+'/'+d)):
        Image.open(f'{T}/{d}/{f}').convert('RGB').save(f'{O}/fotos/{f[:-4]}.jpg',quality=90)
A=[Image.open(f'{T}/a/{n}.png').convert('RGB') for n in ('frente','tres-cuartos','espalda')]
B=[Image.open(f'{T}/b/{n}.png').convert('RGB') for n in ('detalle-cuello','detalle-frente','detalle-manga','detalle-espalda')]
W=3*1600; hB=W//4
hoja=Image.new('RGB',(W,1280+hB),(190,186,178))
for i,im in enumerate(A): hoja.paste(im,(1600*i,0))
for i,im in enumerate(B): hoja.paste(im.resize((hB,hB),Image.LANCZOS),(hB*i,1280))
hoja=hoja.resize((2400,int(2400*hoja.size[1]/W)),Image.LANCZOS); hoja.save(O+'/hoja-3d.jpg',quality=90)
print('hoja',hoja.size)
PY
rm -rf "$T"; ls -la "$O" "$O/fotos"
