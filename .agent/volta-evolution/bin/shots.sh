#!/bin/zsh
# Conjunto padrão de capturas, em paralelo, cada processo com o seu perfil.
# uso: shots.sh <rotulo> [partida|telas|tudo]
B=${0:A:h}; R=${VOLTA_TMP:-/tmp/volta-evolution}; L=$1; W=${2:-tudo}
run() { local slot=$1; shift; (VOLTA_TMP=$R/s$slot $B/play.sh $L "$@" >/dev/null) & }
# Aquece o cache de shader um a um: três perfis novos abertos juntos já travaram.
for s in 1 2 3 4; do [ -d $R/s$s/profile/Library ] || VOLTA_TMP=$R/s$s $B/play.sh aquecer 540 1170 classic menu >/dev/null; done
if [ $W != telas ]; then
	run 1 540 1170 classic 8 25 seal_big 60
	run 2 1170 540 classic 8 seal_big 40
fi
if [ $W != partida ]; then
	run 3 540 1170 classic menu modes settings pause death results
	run 4 1170 540 classic menu modes settings pause results
fi
wait
mkdir -p $R/$L; cp $R/s?/$L/*.png $R/$L/
grep -hE "SCRIPT ERROR|PLAYTEST_MISSED|Parse Error" $R/s?/$L/*.log | sort | uniq -c
ls $R/$L
