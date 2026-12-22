#!/bin/zsh
mkdir -p "${VOLTA_TMP:-/tmp/volta-evolution}/profile"
# uso: play.sh <pasta> <w> <h> <modo> <momentos...>
G=/Users/sierra/Dev/Jogos/godot-4.7.2/Godot.app/Contents/MacOS/Godot
D=${VOLTA_TMP:-/tmp/volta-evolution}/$1; mkdir -p $D
cd /Users/sierra/Dev/Jogos/volta/apps/mobile
shift
HOME=${VOLTA_TMP:-/tmp/volta-evolution}/profile CFFIXED_USER_HOME=${VOLTA_TMP:-/tmp/volta-evolution}/profile $G --path . --fixed-fps 30 --script tools/dev/launch.gd -- tools/dev/playtest.gd $D/${1}x${2} "$@" > $D/run_${1}x${2}.log 2>&1
grep -E "PLAYTEST|rror" $D/run_${1}x${2}.log | grep -v "^\[INFO\]" | sort | uniq -c | sort -rn | head -25
