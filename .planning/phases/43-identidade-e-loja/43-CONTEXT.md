# Phase 43: Identidade Visual e Loja - Context

**Gathered:** 2026-12-24
**Status:** Ready for planning
**Depends on:** Phase 41, Phase 42
**Requirements:** UX-05
**Diagnóstico:** `docs/product/improvement-plan.md`

## Objetivo
Ícone, abertura, jogo e ficha da loja mostram a mesma marca e o jogo como ele é.

## Problemas atacados
14 de `docs/product/improvement-plan.md`.

## Tarefas
1. **Ícone.** O O da marca, em ciano sobre o fundo do tema, com frente e fundo separados para o ícone adaptativo e versão monocromática. Desenhar com `BrandMark`, que já é vetorial, em vez de gerar outra ilustração.
2. **Abertura.** Refazer com `apps/mobile/tools/dev/make_splash.gd` depois do ícone.
3. **Capturas.** `playtest.gd` já fotografa em 1080 × 1920. Faltam as de tablet de 7 e 10 polegadas.
4. **Texto da ficha.** Rever com o que as pessoas disseram no teste da fase 39, com as palavras delas.
5. **Aviso no Android 13+** de ícone temático: conferir a versão monocromática num aparelho.

## Fora do escopo
Mudar o nome do jogo. A busca de marca de "VOLTA" (RISK-012) continua com o responsável humano e precisa vir antes da produção.

## Critérios de sucesso
1. O ícone usa a marca do menu e é reconhecível em 48 px nas máscaras circular, quadrada e squircle.
2. Capturas de telefone e tablet feitas do jogo da fase 42, nos dois idiomas.
3. Vídeo de 15 a 30 s com partida real, sem cena que o jogo não tem.
4. Teste A/B da ficha no Play Console com ícone antigo e novo, se houver visitas suficientes para o console dar resultado.
