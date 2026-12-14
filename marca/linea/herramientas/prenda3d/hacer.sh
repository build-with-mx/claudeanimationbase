#!/bin/bash
# Uso: hacer.sh <carpeta_sim> <foto_frente> <foto_espalda> <fuente.ttf> <titulo> <subtitulo>
# De la malla simulada (prenda.obj) a: textura, malla con grosor, oclusión, visor HTML y modelo GLB.
set -e
D=$(cd "$1" && pwd); H=$(cd "$(dirname "$0")" && pwd)
python3 "$H/estampado.py" "$D" "$2" "$3" "$D/textura.png" 4096 "$4"
python3 -c "from PIL import Image; Image.open('$D/textura.png').convert('RGB').resize((2048,2048),Image.LANCZOS).save('$D/textura_2k.jpg',quality=88)"
python3 "$H/malla.py" "$D/prenda.obj" "$D/malla.json" 1.8 "$D/textura_2k.jpg" "$D/prenda.glb"
python3 "$H/visor.py" "$D/malla.json" "$D/textura.png" "$D/_sin_ao.html" - 2048 "$5" "$6"
node "$H/fotos.js" ao "$D/_sin_ao.html" "$D/ao.png" 1024 192
python3 "$H/visor.py" "$D/malla.json" "$D/textura.png" "$D/visor_4k.html" "$D/ao.png" 4096 "$5" "$6"
python3 "$H/visor.py" "$D/malla.json" "$D/textura.png" "$D/visor.html" "$D/ao.png" 2048 "$5" "$6"
rm -f "$D/_sin_ao.html"
