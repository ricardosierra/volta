#!/bin/zsh
# uso: commit.sh "mensagem" <caminhos...>  — só os caminhos dados entram; novos são adicionados antes.
cd ${0:A:h}/../../..; M=$1; shift
git add -- "$@" && git diff --cached --name-status && git commit -q -m "$M" -- "$@" && git log --oneline -1 && git status --short
