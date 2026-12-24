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
  -not -path '*/addons/*' -not -path 'apps/mobile/android/*' \
  -not -path '*/tests/tools/fixtures/*' \
  -not -path '*/ui/design_system/tokens/*' 2>/dev/null)

# Uma passada de awk; guarda as 3 linhas anteriores para achar o marcador "color-data:".
violations=$(echo "$GD_FILES" | tr '\n' '\0' | xargs -0 awk '
  FNR == 1 { p1 = p2 = p3 = "" }
  /Color\(("|[0-9])/ {
    # Color(0, 0, 0, 0) é "sem preenchimento".
    blank = $0 ~ /Color\([[:space:]]*0[[:space:]]*,[[:space:]]*0[[:space:]]*,[[:space:]]*0[[:space:]]*,[[:space:]]*0[[:space:]]*\)/
    marked = index($0 p1 p2 p3, "color-data:") > 0
    if (!blank && !marked) {
      text = $0
      sub(/^[[:space:]]+/, "", text)
      printf "%s:%d: cor fora dos tokens: %s\n", FILENAME, FNR, text
    }
  }
  { p3 = p2; p2 = p1; p1 = $0 }' 2>/dev/null)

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
