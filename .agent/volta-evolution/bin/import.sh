#!/bin/zsh
mkdir -p "${VOLTA_TMP:-/tmp/volta-evolution}/profile"
G=/Users/sierra/Dev/Jogos/godot-4.7.2/Godot.app/Contents/MacOS/Godot
export HOME=${VOLTA_TMP:-/tmp/volta-evolution}/profile CFFIXED_USER_HOME=${VOLTA_TMP:-/tmp/volta-evolution}/profile
cd /Users/sierra/Dev/Jogos/volta/apps/mobile
$G --headless --path . --import --quit 2>&1 | grep -E "rror" | sort | uniq -c | head -20
