#!/usr/bin/env bash
# Exporta o APK de debug ou o AAB de release via CLI do Godot. Uso: build_android.sh [debug|release]
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1

MODE="${1:-debug}"
GODOT_BIN="${GODOT_BIN:-}"
if [ -z "$GODOT_BIN" ]; then
  # Local canonico da engine nesta maquina e na CI (o mesmo caminho que o
  # workflow monta). O fallback antigo apontava para /Applications/Godot_CLI.app,
  # que era um Godot 4.3: o projeto declara 4.7 e rodar na 4.3 nao e "quase
  # certo", e outra engine.
  if [ -x "$HOME/.local/share/godot-bin/godot" ]; then GODOT_BIN="$HOME/.local/share/godot-bin/godot"
  elif command -v godot >/dev/null 2>&1; then GODOT_BIN=godot
  else echo "ERRO: binário do Godot não encontrado. Defina GODOT_BIN." >&2; exit 1
  fi
fi

if ! grep -q 'name="Android AAB"' apps/mobile/export_presets.cfg 2>/dev/null; then
  ./tools/ci/make_export_presets.sh
fi
mkdir -p dist/android

case "$MODE" in
  debug)
    "$GODOT_BIN" --headless --path apps/mobile --export-debug "Android" ../../dist/android/volta-debug.apk
    code=$?
    ;;
  release)
    # AAB da Google Play. A chave de envio fica fora do repositório; as variáveis são as que o Godot lê.
    KEYS="${KEYS:-$HOME/Dev/keystores}"
    export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYS/volta-upload.jks"
    export GODOT_ANDROID_KEYSTORE_RELEASE_USER=volta
    GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$KEYS/volta-upload.password.txt")" || exit 1
    export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
    TEMPLATE=()
    [ -d apps/mobile/android/build ] || TEMPLATE=(--install-android-build-template)
    rm -f dist/android/volta.aab
    "$GODOT_BIN" --headless --path apps/mobile ${TEMPLATE[@]+"${TEMPLATE[@]}"} --export-release "Android AAB" ../../dist/android/volta.aab
    code=$?
    if [ $code -eq 0 ] && [ -f dist/android/volta.aab ]; then
      echo "✅ AAB assinado em dist/android/volta.aab"
      exit 0
    fi
    echo "❌ export do AAB falhou (exit $code)" >&2
    exit 1
    ;;
  *)
    echo "modo desconhecido: $MODE (use 'debug' ou 'release')" >&2
    exit 1
    ;;
esac

if [ $code -eq 0 ] && [ -f dist/android/volta-debug.apk ]; then
  echo "✅ APK gerado em dist/android/volta-debug.apk"
else
  echo "❌ export falhou (exit $code). Verifique os export templates da versao em .godot-version e o Android SDK/JDK (tools/dev/doctor.sh)." >&2
  exit 1
fi
