# Próxima sessão

1. Ler `EVOLUTION_STATE.md` e `TIME_TRACKER.md`; `git status --short`.
2. Importar, `check_scripts.gd`, GUT.
3. Aparelho Android conectado: instalar `dist/android/volta-debug.apk` e medir.
4. Engasgos de quadro, depois ícone com a marca nova, contagem para renascer, outras arenas.

Prioridade pedida: UX, UI e aparência, com antes e depois de cada mudança.

Atalhos em `bin/` (perfil descartável, saída em `$VOLTA_TMP`, padrão `/tmp/volta-evolution`):

```bash
.agent/volta-evolution/bin/import.sh
.agent/volta-evolution/bin/check.sh
.agent/volta-evolution/bin/gut.sh unit -gdir=res://tests/unit
.agent/volta-evolution/bin/shots.sh rotulo partida   # ou telas, tudo; 30 a 60 s, em paralelo
.agent/volta-evolution/bin/lado.py saida.png 900 antes.png depois.png
.agent/volta-evolution/bin/play.sh pasta 540 1170 classic menu modes settings 8 seal_big death pause results
```

Não editar código enquanto teste ou captura roda.
