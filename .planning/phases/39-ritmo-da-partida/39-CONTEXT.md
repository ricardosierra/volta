# Phase 39: Ritmo da Partida - Context

**Gathered:** 2026-12-24
**Status:** Ready for planning
**Depends on:** Phase 21 (teste interno da v0.5.0)
**Requirements:** PLAY-01, PLAY-02
**Diagnóstico:** `docs/product/improvement-plan.md`

## Objetivo
A partida enche o campo, capturar parece crescer e cair não encerra o jogo de ninguém.

## Problemas atacados
1 a 4 de `docs/product/improvement-plan.md`.

## Hipóteses, na ordem de teste
Uma mudança por vez, com 30 partidas simuladas antes e depois. Só números em `.tres`.

1. **Campo menor.** 96 × 96 já consta em `balance.md` §1 (`grid_small`) e tem 56 % das células do atual. É a mudança de maior efeito esperado; testar primeiro, sozinha.
2. **Base inicial maior.** Hoje 5 × 5, cerca de 0,15 %. Testar 9 × 9: a primeira saída passa a ter para onde voltar.
3. **Bots com voltas maiores.** `expansion_preference` e `risk_tolerance`: a captura média de 46 células vem de voltas curtas demais.
4. **Meta da Dominação.** Só depois das três acima, escolher a meta que o campo novo alcança, e ajustar o texto do modo se ela mudar.
5. **Queda menos definitiva.** Muda a regra R5.5, então exige decisão registrada em ADR antes do código. Opção preferida: o território fica neutro aos poucos, das bordas para o centro, em 4 s, e o jogador renasce num pedaço que ainda é dele. Alternativa: manter R5.5 e renascer com base 9 × 9.

## Roteiro do teste com pessoas
- Entregar o aparelho sem explicar nada. Anotar: segundos até a primeira captura, onde travou, quantas quedas a pessoa não soube explicar, e se pediu outra partida.
- No fim, três perguntas: o que fez você cair? O que era a barra de cima? Jogaria de novo?
- Uma queda que a pessoa não sabe explicar fere o Pilar 1 e vira item de correção.

## Fora do escopo
Modos novos, arenas novas, power-ups novos e qualquer mudança de interface (fase 41).

## Critérios de sucesso
1. Medição de base repetida com 30 partidas por modo, registrada em `docs/reports/balance.md` com comando e seeds.
2. No Clássico, o campo termina com 65 % ou mais de ocupação média e o vencedor com 20 % ou mais.
3. Na Dominação, pelo menos metade das partidas acaba pela meta, e não pelo tempo.
4. A captura média fica acima do piso que rende bônus.
5. Cinco pessoas de fora do projeto jogam três partidas cada; notas em `docs/reports/playtest-01.md`.
