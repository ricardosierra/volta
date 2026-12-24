# v0.5.0: estado para publicação

Preparada em 2026-12-24. Primeira versão pensada para a Google Play. Só entra aqui o que foi
verificado; o resto está em "Falta".

## Falta

| # | Item | Quem |
|---|---|---|
| 1 | Publicar `master` no GitHub: o link da política ainda abre o texto antigo, que declara telemetria | dono do projeto |
| 2 | Jogar num aparelho de verdade. Quatro defeitos graves da fase 2 passaram nos testes e só apareceram no aparelho | dono do projeto |
| 3 | Dar acesso ao app para a conta de serviço no Play Console, se o envio for automático: a consulta de 2026-12-24 devolveu 403 | dono do projeto |
| 4 | Conferir se algum pacote já foi enviado com outra chave. A chave de envio foi criada em 2026-12-24 | dono do projeto |
| 5 | Preencher o console com [`google-play.md`](../store/google-play.md) e abrir o teste interno | dono do projeto |
| 6 | Busca de marca do nome "VOLTA" (RISK-012), antes da produção | dono do projeto |
| 7 | Guardar cópia da chave de envio e da senha fora desta máquina | dono do projeto |

## Limites conhecidos

A jogabilidade e a interface ainda estão abaixo do que o projeto quer. O diagnóstico medido e a
ordem de correção estão em [`improvement-plan.md`](../product/improvement-plan.md). O mais visível
para quem baixar: no modo Dominação, a meta de metade do campo não foi atingida em nenhuma das 4
partidas simuladas, e todas acabaram pelo tempo.

Por isso a recomendação é ficar no teste interno ou fechado até as fases 39 e 40, e só então ir para
produção.
