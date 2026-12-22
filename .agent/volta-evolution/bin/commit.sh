#!/bin/zsh
# uso: commit.sh "mensagem" <caminhos...>  — só os caminhos dados entram; novos são adicionados antes.
# Recusa se validate-repo ou lint falharem.
cd ${0:A:h}/../../..; M=$1; shift
for gate in validate-repo lint; do
	./tools/ci/$gate.sh > /dev/null 2>&1 || { echo "RECUSADO: tools/ci/$gate.sh falhou"; exit 1; }
done
git add -- "$@" && git diff --cached --name-status && git commit -q -m "$M" -- "$@" && git log --oneline -1 && git status --short
