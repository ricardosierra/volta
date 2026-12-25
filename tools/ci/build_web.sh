#!/usr/bin/env bash
# Exporta a versão web em dist/web, já com as cópias .gz que o nginx serve (gzip_static).
# Sem threads: dispensa os cabeçalhos COOP/COEP no site.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

GODOT_BIN="${GODOT_BIN:-$HOME/.local/share/godot-bin/godot}"
[ -x "$GODOT_BIN" ] || GODOT_BIN=godot
OUT=dist/web

# O .cfg local tem os mesmos presets do modelo, noutra ordem: gera de novo a partir dele.
./tools/ci/make_export_presets.sh || exit 1
mkdir -p "$OUT"
rm -f "$OUT"/index.*
"$GODOT_BIN" --headless --path apps/mobile --export-release "Web" ../../$OUT/index.html || exit 1
[ -s "$OUT/index.wasm" ] && [ -s "$OUT/index.pck" ] || { echo "❌ export web incompleto" >&2; exit 1; }

# O ícone exportado é o de 1024 px (1 MB); para a aba do navegador bastam 192 px.
cp apps/mobile/android_splash/icon_192.png "$OUT/index.icon.png"
for file in wasm pck js html; do gzip -9 -k -f "$OUT/index.$file"; done

echo "✅ versão web em $OUT ($(sed -n 's/^config\/version="\(.*\)"/\1/p' apps/mobile/project.godot))"
echo "   download inicial: $(cat "$OUT"/index.{wasm,pck,js,html}.gz | wc -c | awk '{printf "%.1f MB", $1/1048576}')"
