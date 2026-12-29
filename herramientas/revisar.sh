#!/usr/bin/env bash
# Revisa un juego de Roblox con los tipos reales del motor (luau-lsp + definiciones de Roblox).
#
#   herramientas/revisar.sh roblox/obby-escalada      # revisa un juego
#   herramientas/revisar.sh                           # revisa todos los juegos de roblox/
#
# La primera vez descarga a .herramientas/ (ignorada por git):
#   - luau-lsp (analizador con tipos)      github.com/JohnnyMorganz/luau-lsp
#   - globalTypes.d.luau (API de Roblox)   del mismo repositorio
#   - luau-compile (compilador oficial)    github.com/luau-lang/luau
# Para actualizarlas, borra .herramientas/bin y vuelve a ejecutar.
set -euo pipefail

RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
CACHE="$RAIZ/.herramientas"
BIN="$CACHE/bin"
mkdir -p "$BIN"

descargar_zip() { # url destino
	local tmp
	tmp="$(mktemp -d)"
	curl -fsSL -o "$tmp/a.zip" "$1"
	python3 -c "import zipfile,sys; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])" "$tmp/a.zip" "$2"
	rm -rf "$tmp"
}

if [ ! -x "$BIN/luau-lsp" ]; then
	echo "Descargando luau-lsp…"
	descargar_zip https://github.com/JohnnyMorganz/luau-lsp/releases/latest/download/luau-lsp-linux-x86_64.zip "$BIN"
	chmod +x "$BIN/luau-lsp"
fi
if [ ! -s "$BIN/globalTypes.d.luau" ]; then
	echo "Descargando los tipos de la API de Roblox…"
	curl -fsSL -o "$BIN/globalTypes.d.luau" \
		https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi
if [ ! -x "$BIN/luau-compile" ]; then
	echo "Descargando el compilador de Luau…"
	descargar_zip https://github.com/luau-lang/luau/releases/latest/download/luau-ubuntu.zip "$BIN"
	chmod +x "$BIN"/luau*
fi

if [ $# -gt 0 ]; then
	JUEGOS=("$@")
else
	mapfile -t JUEGOS < <(find "$RAIZ/roblox" -mindepth 2 -maxdepth 2 -name default.project.json -printf '%h\n' | sort)
fi

fallos=0
for juego in "${JUEGOS[@]}"; do
	juego="$(cd "$juego" && pwd)"
	echo "== $(basename "$juego")"

	# 1. Sintaxis con el compilador oficial.
	while IFS= read -r archivo; do
		"$BIN/luau-compile" --null "$archivo" >/dev/null || { echo "   error de sintaxis: $archivo"; fallos=$((fallos + 1)); }
	done < <(find "$juego/src" -name '*.luau')

	# 2. Una tabla débil pierde las Instances aunque sigan en el juego (Roblox sólo guarda una referencia prestada).
	if grep -rnE '__mode' "$juego/src" | sed "s|$juego/||"; then
		echo "   tabla débil: guarda el dato en un atributo o límpialo tú cuando el objeto desaparezca"
		fallos=$((fallos + 1))
	fi

	# 3. Con un salto de línea al final, Roblox rechaza el archivo al subirlo («Place Content Corrupted»).
	for lugar in "$juego"/*.rbxlx; do
		if [ -s "$lugar" ] && [ "$(tail -c 9 "$lugar" | tr '\n' '#')" != "</roblox>" ]; then
			echo "   $(basename "$lugar") no termina en </roblox>: vuelve a construirlo"
			fallos=$((fallos + 1))
		fi
	done

	# 4. Tipos contra la API real de Roblox.
	python3 "$RAIZ/herramientas/sourcemap.py" "$juego" >/dev/null
	salida="$(cd "$juego" && "$BIN/luau-lsp" analyze \
		--definitions=@roblox="$BIN/globalTypes.d.luau" \
		--sourcemap=sourcemap.json src/ 2>&1 | grep -vE '^\[(INFO|WARN)\]' || true)"
	if [ -n "$salida" ]; then
		echo "$salida" | sed "s|$juego/||"
		fallos=$((fallos + 1))
	else
		echo "   sin errores de sintaxis ni de tipos"
	fi

	# 5. Si el juego está en más idiomas, que no quede un texto sin su pareja en ninguno.
	if [ -f "$juego/src/client/Ingles.luau" ]; then
		python3 "$RAIZ/herramientas/textos.py" "$juego" || fallos=$((fallos + 1))
	fi
done

exit $((fallos > 0))
