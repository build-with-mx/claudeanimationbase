#!/usr/bin/env bash
# Descarga (o actualiza) la documentación oficial de Roblox en .herramientas/creator-docs
# (ignorada por git). Fuente: github.com/Roblox/creator-docs (la misma de create.roblox.com/docs).
#
#   herramientas/docs.sh
#
# Dónde buscar:
#   content/en-us/reference/engine/classes/<Clase>.yaml   referencia de cada clase (propiedades, métodos, eventos)
#   content/en-us/reference/engine/enums/<Enum>.yaml      enums
#   content/en-us/reference/engine/libraries/             task, math, string, buffer…
#   content/en-us/<tema>/*.md                             guías (input, ui, cloud-services, physics…)
# Ejemplo: grep -rl "PreferredInput" .herramientas/creator-docs/content/en-us
set -euo pipefail

RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
DESTINO="$RAIZ/.herramientas/creator-docs"
mkdir -p "$RAIZ/.herramientas"

if [ -d "$DESTINO/.git" ]; then
	echo "Actualizando la documentación…"
	git -C "$DESTINO" fetch -q --depth 1 origin main
	git -C "$DESTINO" reset -q --hard FETCH_HEAD
else
	echo "Descargando la documentación (~100 MB, puede tardar unos minutos)…"
	GIT_LFS_SKIP_SMUDGE=1 git clone -q --depth 1 https://github.com/Roblox/creator-docs "$DESTINO"
fi
echo "Documentación del $(git -C "$DESTINO" log -1 --format=%cs) en .herramientas/creator-docs"
