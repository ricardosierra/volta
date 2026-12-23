#!/bin/zsh
mkdir -p "${VOLTA_TMP:-/tmp/volta-evolution}/profile"
# VOLTA_LIMIT: segundos até desistir (padrão 100). VOLTA_SLOT: vaga da janela, para execuções em
# paralelo não se encobrirem.
# VOLTA_RENDERER: mobile (padrão) ou gl_compatibility, o da web e de Android sem Vulkan.
# uso: play.sh <pasta> <w> <h> <modo> <momentos...>
G=/Users/sierra/Dev/Jogos/godot-4.7.2/Godot.app/Contents/MacOS/Godot
D=${VOLTA_TMP:-/tmp/volta-evolution}/$1; mkdir -p $D
cd /Users/sierra/Dev/Jogos/volta/apps/mobile
shift
HOME=${VOLTA_TMP:-/tmp/volta-evolution}/profile CFFIXED_USER_HOME=${VOLTA_TMP:-/tmp/volta-evolution}/profile perl -e 'alarm shift; exec @ARGV' ${VOLTA_LIMIT:-100} $G --path . --disable-vsync --rendering-method ${VOLTA_RENDERER:-mobile} --fixed-fps 30 --script tools/dev/launch.gd -- tools/dev/playtest.gd $D/${1}x${2} "$@" > $D/run_${1}x${2}.log 2>&1
grep -E "PLAYTEST|rror" $D/run_${1}x${2}.log | grep -v "^\[INFO\]" | sort | uniq -c | sort -rn | head -25

[ -n "$(ls $D/*.png 2>/dev/null)" ] || echo "SEM CAPTURA em $D"
