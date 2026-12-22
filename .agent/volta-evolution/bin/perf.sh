#!/bin/zsh
# uso: perf.sh <largura> <altura> <low|medium|high> [segundos]   — uma de cada vez: a medida é do computador inteiro
P=${VOLTA_TMP:-/tmp/volta-evolution}/perf; mkdir -p $P
cd ${0:A:h}/../../../apps/mobile
HOME=$P CFFIXED_USER_HOME=$P perl -e 'alarm shift; exec @ARGV' 100 /Users/sierra/Dev/Jogos/godot-4.7.2/Godot.app/Contents/MacOS/Godot --path . --disable-vsync --script tools/dev/launch.gd -- tools/dev/perf_probe.gd "$@" 2>&1 | grep -E "^PERF|SCRIPT ERROR|Parse Error"
