# 03 / 01-grid-arc — Summary

**Plano:** `01-grid-arc-PLAN.md`
**Executado:** 2026-09-07
**Tasks:** 4/4 (TERR-001..004) — todas commitadas
**Resultado:** grade e Arc prontos e testados; solver e render seguem nos planos 02 e 03

> Este SUMMARY foi escrito pelo orquestrador, não pelo executor: o agente terminou e commitou
> as 4 tasks, mas foi encerrado pela API antes de escrever o arquivo (limite mensal de gasto da
> conta atingido, HTTP 429). O conteúdo abaixo foi levantado dos commits e conferido com os
> cinco gates, não copiado de um relatório do agente.

## O que ficou pronto

| Task | Commit | Entrega |
|---|---|---|
| TERR-001 | `4111b72` | `TerritoryGrid` de verdade — `PackedByteArray` denso, consultas e invariante de contagem; 145 linhas de teste novo |
| TERR-002 | `51fa130` | `GridSpace` converte mundo↔célula nos dois sentidos, com arredondamento consistente na borda |
| TERR-003 | `0dd19f4` | `ArcRasterizer` provado **4-conectado** (traçado supercover) |
| TERR-004 | `9f3032e` | `ArcTracker` com ordem de traçado e detecção de auto-interseção |

A 4-conectividade do Arc (TERR-003) é a propriedade que sustenta a fase inteira: sem ela o
flood fill vaza pelo diagonal e a captura leva o mapa todo. Está coberta por teste, não
presumida.

## Estado dos gates

| Gate | Resultado |
|---|---|
| `test-client.sh` | **170/170** (eram 128 ao fim da Fase 2 — 42 testes novos) |
| `validate-repo.sh` | 10/10 regras |
| `lint.sh` | limpo |
| `check_all_scripts.sh` | 190/190 scripts compilam |

## O que ainda NÃO existe

`SealSolver` e `SealApplier` continuam **sem chamador**. A grade e o Arc estão prontos, mas
nada ainda fecha a volta e captura — é o Plano 02 (solver) que liga isso, e o Plano 03 que
desenha. A queixa do usuário ("não está criando os círculos") só é atendida no fim do Plano 03.

## Nota de execução

O splash da abertura (`9ce39e0`) entrou no meio desta sequência por outra sessão trabalhando no
mesmo repositório — não faz parte desta fase, e não conflitou com nada daqui.
