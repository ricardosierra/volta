# Phase 42: Primeira Partida e Motivo para Voltar - Context

**Gathered:** 2026-12-24
**Status:** Ready for planning
**Depends on:** Phase 39, Phase 41
**Requirements:** UX-03, UX-04
**Diagnóstico:** `docs/product/improvement-plan.md`

## Objetivo
A pessoa entende o jogo sem ler e tem um objetivo quando abre o aplicativo no dia seguinte.

## Problemas atacados
11 a 13 de `docs/product/improvement-plan.md`.

## Tarefas
1. **Primeira partida.** Começar com base maior e um rival visível, já desenhando um rastro. Mostrar a volta como um caminho tracejado no chão que o dedo segue, no lugar de só texto. Primeira vitória sem o jogador perceber ajuda (`onboarding.md`, princípio 5).
2. **Rever o tutorial** em Configurações: está no documento e não existe.
3. **Sparks.** Decidir: ou ganham uso (aparências), ou deixam de ser gravados. Moeda invisível é dívida.
4. **Aparências.** Ligar `skins_screen` e o catálogo com formas e padrões de rastro que já existem em `assets/models/runners/`. Só visual: nada muda a simulação. Trocar as texturas de `assets/raw/`, que não vão no pacote.
5. **Desafios locais.** Três por dia, gerados no aparelho, sem servidor.
6. **Arenas.** Ligar `archipelago`, `crossroads`, `halo` e `rift`, uma de cada vez, com 30 partidas simuladas por arena.
7. **Telas que sobrarem** (ranking, perfil): apagar até haver o que mostrar.

## Regras
Sem contagem regressiva falsa, sem punição por não voltar, sem notificação. A política de privacidade continua valendo: tudo no aparelho.

## Fora do escopo
Play Games, ranking online, compras e temporadas (fases 27 a 38).

## Critérios de sucesso
1. 80 % das pessoas fazem a primeira captura em menos de 25 s e 90 % terminam a primeira partida.
2. Todo valor que o jogo grava (nível, Sparks, recorde) aparece em alguma tela e serve para algo.
3. As cinco arenas são jogáveis, cada uma ligada a pelo menos um modo.
4. Nenhuma tela inalcançável em `apps/mobile/src/ui/screens/`: ou tem entrada, ou é apagada.
