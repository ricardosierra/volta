#!/usr/bin/env bash
# Regra 1 do design system (docs/ui/design-system.md §5): nenhum valor de cor fora dos
# tokens. "Nenhum componente conhece hex: componentes pedem papéis."
#
# Sem esta verificação a regra existia só no texto: o ThemeService nunca era instanciado,
# o StyleKit nunca era chamado, e cada tela pintava o seu próprio hex — o mesmo Runner
# aparecia em quatro cores diferentes na mesma tela.
#
# O que passa:
#   - ui/design_system/tokens/  — a casa dos papéis, é lá que o hex mora
#   - Color(0, 0, 0, 0)         — ausência de preenchimento, não é escolha de cor
#   - Color.WHITE / Color.BLACK / Color.TRANSPARENT — constantes da engine
#   - linha (ou até 3 linhas acima) com o marcador "color-data:" — o Color carrega dado
#     codificado, não cor de tela (ex.: índice de dono numa textura de paleta)
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

FAIL=0
GD_FILES=$(find apps packages services -name '*.gd' \
  -not -path '*/addons/*' \
  -not -path '*/tests/tools/fixtures/*' \
  -not -path '*/ui/design_system/tokens/*' 2>/dev/null)

violations=$(echo "$GD_FILES" | while read -r f; do
  [ -z "$f" ] && continue
  grep -nE 'Color\(("|[0-9])' "$f" 2>/dev/null | while IFS=: read -r lineno rest; do
    # Color(0, 0, 0, 0) é "sem preenchimento".
    if echo "$rest" | grep -qE 'Color\(\s*0\s*,\s*0\s*,\s*0\s*,\s*0\s*\)'; then
      continue
    fi
    # Marcador de dado codificado, na própria linha ou nas 3 acima.
    start=$(( lineno > 3 ? lineno - 3 : 1 ))
    if sed -n "${start},${lineno}p" "$f" | grep -q 'color-data:'; then
      continue
    fi
    echo "$f:$lineno: cor fora dos tokens: $(echo "$rest" | sed -E 's/^[[:space:]]+//')"
  done
done)

if [ -n "$violations" ]; then
  echo "FALHA: cor escrita direto, fora de ThemePalette:"
  echo "$violations" | sed 's/^/    /'
  echo ""
  echo "  Peça um papel: palette().primary, .danger, .player_color(id), .tint(cor, alfa)."
  echo "  Se o Color carrega dado e não cor, marque a linha com 'color-data:' e explique."
  FAIL=1
fi

# A paleta precisa chegar nas telas: sem isto o design system volta a ser código morto.
if ! grep -q '"theme"' apps/mobile/src/core/bootstrap.gd 2>/dev/null; then
  echo "FALHA: Bootstrap não registra o serviço 'theme' — nenhuma tela recebe a paleta."
  FAIL=1
fi
if ! grep -q 'set_theme_service' apps/mobile/src/ui/navigation/screen_stack.gd 2>/dev/null; then
  echo "FALHA: ScreenStack não injeta o tema nas telas empilhadas."
  FAIL=1
fi

[ $FAIL -eq 0 ] && echo "OK: cores — toda cor de UI vem de ThemePalette"
exit $FAIL
