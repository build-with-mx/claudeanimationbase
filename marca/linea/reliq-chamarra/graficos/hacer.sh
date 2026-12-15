#!/usr/bin/env bash
# Genera todos los gráficos de la chamarra Reliq y las maquetas de la espalda.
# Uso: bash marca/linea/reliq-chamarra/graficos/hacer.sh
set -euo pipefail
cd "$(dirname "$0")"
for p in piezas/gorro_cruz.py piezas/espalda_corazon.py piezas/espalda_cruz.py piezas/manga_espada.py \
         piezas/clavos.py piezas/fondo_reliquias.py; do
  [ -f "$p" ] && python3 "$p"
done
python3 maqueta.py
# Cruces góticas sueltas (PNG transparentes, SVG y hoja de muestra)
python3 cruces/cruces_a.py
python3 cruces/cruces_b.py
python3 cruces/hoja.py
