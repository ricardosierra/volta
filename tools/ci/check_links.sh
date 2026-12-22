#!/usr/bin/env bash
# Verifica links relativos quebrados em arquivos Markdown de docs/ e .gsd/ e na raiz.
#
# Uma passada de awk extrai todos os alvos e o laço só testa existência: nenhum processo por
# arquivo nem por link. A versão anterior abria milhares e levava minutos.
#
# Blocos de código cercados (``` ou ~~~) e trechos entre crases são ignorados: um link dentro
# de código nunca é renderizado como link.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

targets() {
  find . -name '*.md' -not -path './.git/*' -not -path './services/api/vendor/*' -print0 \
    | xargs -0 awk '
      FNR == 1 { in_code = 0 }
      /^[[:space:]]*(```|~~~)/ { in_code = !in_code; next }
      in_code { next }
      {
        line = $0
        gsub(/`[^`]*`/, "", line)
        while (match(line, /\]\([^)]+\)/)) {
          print FILENAME "\t" substr(line, RSTART + 2, RLENGTH - 3)
          line = substr(line, RSTART + RLENGTH)
        }
      }'
}

count=0
while IFS=$'\t' read -r file target; do
  case "$target" in
    http://*|https://*|mailto:*|"#"*|"") continue ;;
  esac
  path="${target%%#*}"
  [ -z "$path" ] && continue
  if [ ! -e "${file%/*}/$path" ]; then
    echo "LINK QUEBRADO  $file  ->  $target"
    count=$((count + 1))
  fi
done < <(targets)

if [ "$count" -gt 0 ]; then
  echo ""
  echo "FALHA: $count link(s) quebrado(s)."
  exit 1
fi
echo "OK: nenhum link relativo quebrado."
