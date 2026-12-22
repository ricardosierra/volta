#!/bin/zsh
# As três suítes ao mesmo tempo, cada uma com o seu perfil. Sem argumento, roda todas.
B=${0:A:h}; R=${VOLTA_TMP:-/tmp/volta-evolution}
[ $# -gt 0 ] || set -- unit gameplay integration
for k in "$@"; do
	(VOLTA_TMP=$R/g_$k GUT_LINES=400 $B/gut.sh $k -gdir=res://tests/$k 2>&1 | grep -E "^==|\[Failed|^Tests|^Passing|^Failing|Parse Error") &
done
wait
