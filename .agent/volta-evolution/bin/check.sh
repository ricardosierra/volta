#!/bin/zsh
mkdir -p "${VOLTA_TMP:-/tmp/volta-evolution}/profile"
S=${VOLTA_TMP:-/tmp/volta-evolution}
export HOME=$S/profile CFFIXED_USER_HOME=$S/profile
cd /Users/sierra/Dev/Jogos/volta/apps/mobile
/Users/sierra/Dev/Jogos/godot-4.7.2/Godot.app/Contents/MacOS/Godot --headless --path . --script tools/dev/launch.gd -- tools/dev/check_scripts.gd "$@" > $S/check.log 2>&1
grep -E "CHECK_|Parse Error|Compile Error|at: GDScript" $S/check.log | grep -v "Failed to compile depended" | head -60
