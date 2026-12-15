#!/bin/bash
# Uso: hacer.sh <carpeta_sim> <foto_frente> <foto_espalda> <fuente.ttf> <titulo> <subtitulo>
# De la simulación que deja prenda.py (prenda.obj, prenda.ffbrc, uv.json, pattern.json) a: textura por capas,
# mapa de material, malla con grosor, maniquí, sombras, visor HTML y modelo GLB.
# Después sigue entrega.sh, que saca las fotos de estudio (Blender), el giro y la hoja.
# Con LISO=1 delante (LISO=1 bash hacer.sh …) la prenda sale sin estampado: tela lisa con sus rótulos y costuras.
set -e
D=$(cd "$1" && pwd); H=$(cd "$(dirname "$0")" && pwd)
python3 "$H/estampado.py" "$D" "$2" "$3" "$D/textura.png" "$D/material.png" 4096 "$4" ${LISO:+--liso}
python3 -c "from PIL import Image; Image.open('$D/textura.png').convert('RGB').resize((2048,2048),Image.LANCZOS).save('$D/textura_2k.jpg',quality=88)"
python3 "$H/normales.py" "$D/material.png" "$D/uv.json" "$D/normales_2k.jpg" 2048
python3 "$H/malla.py" "$D/prenda.obj" "$D/malla.json" 1.8 "$D/textura_2k.jpg" "$D/prenda.glb" "$D/normales_2k.jpg"
[ -f "$D/maniqui.json" ] || python3 "$H/maniqui.py" "$D/prenda.ffbrc" "$D/maniqui.json"     # necesita el motor de formfabric
MM=$(python3 -c "import json;print(1/[i for i in json.load(open('$D/uv.json'))['islands'] if i['name']=='Frente'][0]['scale'])")
V=(--maniqui "$D/maniqui.json" --material "$D/material.png" --mmuv "$MM" --titulo "$5" --sub "$6")
python3 "$H/visor.py" "$D/malla.json" "$D/textura.png" "$D/_sin_ao.html" "${V[@]}"
node "$H/fotos.js" ao "$D/_sin_ao.html" "$D/ao.png" 1024 192          # sombras suaves, ya con el maniquí dentro
python3 "$H/visor.py" "$D/malla.json" "$D/textura.png" "$D/visor_4k.html" --ao "$D/ao.png" --lado 4096 "${V[@]}"
python3 "$H/visor.py" "$D/malla.json" "$D/textura.png" "$D/visor.html" --ao "$D/ao.png" --lado 2048 "${V[@]}"
rm -f "$D/_sin_ao.html"
