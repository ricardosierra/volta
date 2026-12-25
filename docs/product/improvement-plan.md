# Plano de melhoria: jogabilidade e interface

> Escrito em 2026-12-24, na preparação da v0.5.0, a partir de capturas do jogo rodando e de
> partidas simuladas. A execução está nas fases 39 a 43 do [roteiro](../../.planning/ROADMAP.md).
> Nada daqui entra na v0.5.0.

## O que foi medido

Quatro partidas por modo com `apps/mobile/tools/dev/match_sim.gd` (seeds 1 a 4, todos os
corredores conduzidos por bots). Amostra pequena: serve para apontar o problema, não para fixar
número. A tabela é
anterior às correções de rastro e morte mútua do mesmo dia. Depois delas, os rastros perdidos no
Clássico caíram de 69 para 7 por partida, e o resto não mudou de figura: em duas partidas por modo
(seeds 1 e 2), 32 % do campo ocupado no Clássico e 19 % na Dominação, nenhuma decidida pela meta. A
fase 39 começa por repetir com mais partidas e com pessoas.

| Medida (média) | Clássico, 180 s | Dominação, 300 s |
|---|---|---|
| Campo ocupado no fim | 32 % (13,8 a 55,3) | 29 % (12,9 a 49,8) |
| Território do vencedor | 4,3 a 18,9 % | 7,6 a 19,0 % |
| Tamanho médio da captura | 46 células, 0,28 % do campo | 56 células, 0,34 % |
| Capturas por partida, todos somados | 567 | 590 |
| Rastros perdidos por partida | 69 | 55 |
| Partidas decididas pela meta | 0 de 4 | 0 de 4 (meta: 50 %) |

## O que está ruim e por quê

| # | Problema | Evidência | Fase |
|---|---|---|---|
| 1 | O campo é grande demais para o tempo e o número de rivais. A partida acaba com a maior parte vazia | ocupação de 32 % | 39 |
| 2 | Capturar não parece crescer: o número sobe de décimo em décimo | captura média de 0,28 %, abaixo do piso de 0,4 % que rende bônus (`balance.md` §6) | 39 |
| 3 | Dominação promete "vence quem tomar metade do campo" e isso não acontece | melhor resultado: 19 % | 39 |
| 4 | Cair zera tudo. Quem cai no fim não tem como se recuperar | regra R5.5; o jogador simulado caiu de 1 a 7 vezes por partida no Clássico | 39 |
| 5 | A tela mostra muito chão vazio e poucos rivais. O perigo chega de fora do quadro | capturas aos 45 s e no tutorial | 40 |
| 6 | Falta saber se o controle é bom na mão de uma pessoa | só há teste com toque sintético num Galaxy S23 | 40 |
| 7 | Aviso, bônus e "+%" aparecem sobre território e bordas, e disputam leitura | capturas de "Captura dupla" e "Últimos 30 segundos" | 41 |
| 8 | A barra do topo não diz o que mede: porcentagem, posição e uma barra colorida sem rótulo | todas as capturas da partida | 41 |
| 9 | O resultado não explica a partida: "3º lugar" e 26 mil pontos, sem ligação entre os dois | captura do resultado | 41 |
| 10 | Rivais sem nome nem personalidade: "Rival 1" a "Rival 5" | captura do resultado; os arquétipos existem no código | 41 |
| 11 | A primeira partida começa com 0,2 % do campo, sem rival à vista, e o tutorial é só texto | capturas do tutorial | 42 |
| 12 | Não há motivo para voltar: Sparks são ganhos e nunca aparecem, e perfil, desafios, aparências e ranking são telas sem entrada | `src/ui/screens/`, sem quem as abra | 42 |
| 13 | Um só campo. Quatro arenas prontas não são usadas por nenhum modo | `resources/arenas/`; `PlaySession.DEFAULT_ARENA` | 42 |
| 14 | O ícone tem outra marca ("VO" em anel) e não a do jogo (o O que é um rastro) | `assets/store/volta_play_icon.png` e o menu | 43 |

## Ordem

39 e 40 vêm primeiro: se a partida não prende, interface melhor não resolve. 41 depende dos números
novos da 39. 42 depende das duas. 43 fecha com capturas do jogo já melhorado. As cinco vêm **antes**
das fases 27 a 38 (Play Games, conquistas, temporadas), que só rendem com o jogo bom.

| Fase | Versão sugerida |
|---|---|
| 39 Ritmo da partida | v0.6.0 |
| 40 Controle e câmera | v0.6.0 |
| 41 Interface da partida e do resultado | v0.7.0 |
| 42 Primeira partida e motivo para voltar | v0.8.0 |
| 43 Identidade e loja | v0.8.x |

## Como saber se melhorou

Os alvos de pessoa são os de [`onboarding.md`](../design/onboarding.md): primeira captura em menos de
25 s para 80 %, 90 % terminam a primeira partida e 70 % começam a segunda. Sem telemetria no app,
isso se mede com gente ao lado, anotando. Roteiro na fase 39.
