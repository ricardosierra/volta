#!/bin/zsh
mkdir -p "${VOLTA_TMP:-/tmp/volta-evolution}/profile"
# uso: gut.sh <rotulo> <arquivos ou pastas separados por virgula: -gtest/-gdir>
S=${VOLTA_TMP:-/tmp/volta-evolution}
export HOME=$S/profile CFFIXED_USER_HOME=$S/profile
cd /Users/sierra/Dev/Jogos/volta/apps/mobile
L=$1; shift
/Users/sierra/Dev/Jogos/godot-4.7.2/Godot.app/Contents/MacOS/Godot --headless --path . -s addons/gut/gut_cmdln.gd "$@" -gexit > $S/gut_$L.log 2>&1
echo "== $L"; grep -E "Failed\]|\[Failed|^Tests|^Passing|^Failing|^Asserts|^Scripts|SCRIPT ERROR|Unexpected Errors|    at:" $S/gut_$L.log | sed 's/\x1b\[[0-9;]*m//g' | head -${GUT_LINES:-40}
