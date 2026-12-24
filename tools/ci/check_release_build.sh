#!/usr/bin/env bash
# Inspeciona o AAB pronto, não o código-fonte: o que importa é o que chega ao aparelho.
# Uso: check_release_build.sh [caminho.aab]
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

AAB="${1:-dist/android/volta.aab}"
MAX_MB=60
fail=0
ok() { echo "OK: $1"; }
bad() { echo "FALHA: $1" >&2; fail=1; }

[ -f "$AAB" ] || { echo "FALHA: não existe $AAB (rode build_android.sh release)" >&2; exit 1; }
LIST="$(unzip -Z1 "$AAB")" || exit 1

for wanted in project.binary assets/fonts/saira_OFL.txt; do
  if grep -q "/assets/$wanted\$" <<<"$LIST"; then ok "contém $wanted"; else bad "falta $wanted"; fi
done

leaked="$(grep -E '/assets/(addons/gut|tests|tools|docs|graphify-out|assets/store|assets/raw)/' <<<"$LIST")"
if [ -z "$leaked" ]; then ok "sem testes, ferramentas nem arte de trabalho"
else bad "arquivos de desenvolvimento no pacote:"; head -10 <<<"$leaked" >&2; fi

secrets="$(grep -iE '\.(jks|keystore|p12|env)$|password' <<<"$LIST")"
if [ -z "$secrets" ]; then ok "sem arquivo de chave ou senha"; else bad "possível segredo no pacote: $secrets"; fi

manifest="$(unzip -p "$AAB" base/manifest/AndroidManifest.xml | strings)"
extra="$(grep -oE 'android\.permission\.[A-Z_]+' <<<"$manifest" | sort -u | grep -vE '\.(VIBRATE|DUMP)$')"
# DUMP não é pedida pelo app: protege um receptor da androidx (ProfileInstaller).
if [ -z "$extra" ]; then ok "permissões: só VIBRATE"; else bad "permissão não declarada na ficha: $extra"; fi

version="$(sed -n 's/^config\/version="\(.*\)"/\1/p' apps/mobile/project.godot)"
if grep -qF "$version" <<<"$manifest"; then ok "versão $version"; else bad "o pacote não é da versão $version do projeto"; fi

if jarsigner -verify "$AAB" 2>/dev/null | grep -q "jar verified"; then ok "assinado"; else bad "assinatura inválida ou ausente"; fi

mb=$(( $(wc -c < "$AAB") / 1048576 ))
if [ "$mb" -le "$MAX_MB" ]; then ok "$mb MB (teto $MAX_MB)"; else bad "$mb MB passa do teto de $MAX_MB"; fi

if [ $fail -eq 0 ]; then echo "✅ check-release-build: tudo certo."; else echo "❌ check-release-build: corrija antes de enviar." >&2; fi
exit $fail
