# Backlog

> Destino de tudo que foi adiado. Uma ideia boa fora do escopo da fase atual **vem para cá**,
> não para o código. Nada some, nada entra de contrabando.

## Como usar

| Campo | Significado |
|---|---|
| ID | `BL-NNN` |
| Tipo | `feature` · `debt` · `bug` · `placeholder` · `mock` · `research` |
| Origem | fase onde apareceu |
| Destino | fase onde deve ser resolvido (obrigatório para `placeholder` e `mock`) |

---

## Placeholders rastreados

| ID | Item | Origem | Destino | Tarefa |
|---|---|---|---|---|
| PLACEHOLDER-ART-001 | Runner: círculo branco | 02 | **08** | ART-002 |
| PLACEHOLDER-ART-002 | Claim: cor chapada | 03 | **08** | ART-003 |
| PLACEHOLDER-ART-003 | Arc: `Line2D` simples | 03 | **08** | ART-004 |
| PLACEHOLDER-ART-004 | Fonte padrão do Godot | 07 | **08** | ART-001 |
| PLACEHOLDER-ART-005 | Ícones de UI: formas básicas | 07 | **08** | ART-007 |
| PLACEHOLDER-ART-006 | Fundo: cor sólida | 02 | **08** | ART-005 |
| PLACEHOLDER-AUDIO-001 | Sem áudio | 06 | **09** | FEEL-006 |

## Mocks rastreados

| ID | Item | Origem | Destino | Tarefa |
|---|---|---|---|---|
| MOCK-001 | `LocalLeaderboardRepository` (só o próprio jogador) | 06 | **16** | ONLN-003 |
| MOCK-002 | `NoopAnalytics` | 06 | **18** | ANLT-002 |
| MOCK-003 | `BakedRemoteConfig` | 01 | **16** | ONLN-006 |
| MOCK-004 | `LocalChallengeRepository` (geração local) | 10 | **16** | ONLN-004 |
| MOCK-005 | Sem verificação de compra | 11 | **25** | POST-005 |

## Itens adiados

| ID | Tipo | Item | Origem | Destino |
|---|---|---|---|---|
| BL-001 | feature | Arenas com paredes móveis (Drift) | 00 | pós-launch |
| BL-002 | feature | Arena com portais (Gate) | 00 | pós-launch |
| BL-003 | feature | Arena labirinto (Lattice) | 00 | pós-launch |
| BL-004 | feature | Season pass cosmético | 00 | 25 |
| BL-005 | feature | Eventos de fim de semana e sazonais | 00 | 25 |
| BL-006 | feature | Clãs / times | 00 | não planejado |
| BL-007 | feature | Retomar partida em andamento | 00 | não planejado |
| BL-008 | feature | Replay de partida (a serialização já suporta) | 00 | pós-launch |
| BL-009 | feature | Leaderboard por país e por amigos | 00 | 16 |
| BL-010 | feature | Vincular conta a Google Play Games / Game Center | 00 | 16 |
| BL-011 | research | Avaliar upgrade da engine | 00 | 20 |
| BL-012 | research | `SealSolver` em GDExtension, se necessário | 00 | 19 |
| BL-013 | research | Chunks no grid para arenas > 512² | 00 | condicional |
| BL-014 | feature | Idiomas além de en e pt-BR | 00 | pós-launch |
| BL-015 | feature | Anúncios rewarded | 00 | 25 |
| BL-016 | feature | Modo espectador / compartilhar recorde em vídeo | 00 | pós-launch |
| BL-017 | debt | Decidir Final Push em Domination | 00 | Alpha |
| BL-018 | debt | Decidir se roubo dá Surge extra | 00 | Alpha |
| BL-019 | feature | Trilha e captura de território desenhadas em MatchScreen (MatchFieldRenderer perdeu _draw_claim_and_trail ao remover a simulação própria da tela) | 02 | 03 |
| BL-020 | feature | Feedback visual de eliminação/combate em MatchScreen (flash de bot eliminado, corte de rastro, hoje sem territ/combate para mostrar) | 02 | 04 |
| BL-021 | feature | ResultsScreen.show_results() com placar/colocação reais e PLAY AGAIN reiniciando sem passar pelo menu (hoje os dois botões só voltam ao menu) | 02 | 06 |
| BL-022 | feature | Campo ocupando 100% da tela, com a HUD flutuando por cima (artboard Campo do canvas). Hoje `play_area_rect()` reserva faixa de cabeçalho e de ações e o campo fica em ~74% da altura; mudar isso mexe no enquadramento de `GameCamera.frame_to()` | 02 | 03 |
| BL-023 | feature | Menu principal completo do canvas: pílulas de moeda, barra de rank/XP, cartões MODO e DESAFIOS, navegação inferior e o preview do Runner desenhando um Arc em loop. Depende de Wallet, progressão e modos — a marca e o botão JOGAR já estão aplicados | 02 | 06+ |
| BL-024 | feature | Eco de grade e brilho do campo no fundo do menu. A malha já existe em `field_background.gdshader` (ArenaView); falta reaproveitá-la fora da partida | 02 | 08 |
| BL-025 | debt | Espaçamento e tamanho de fonte da HUD da partida ainda em número solto (offsets de `match_hud_builder.gd`, `HEADER_CONTENT_HEIGHT`, `ACTIONS_HEIGHT`). Cor e raio já saem dos tokens; medida de espaço e tipografia ainda não | 02 | 08 |
| BL-026 | debt | A contagem regressiva nasce no centro exato e cai por cima do Runner do jogador, que também nasce centrado (visto na captura de `tools/dev/shot.gd`) | 02 | 06 |
| BL-027 | debt | `apps/mobile/src/` e `src/` na raiz são duas cópias da mesma árvore (113 e 194 arquivos), as duas versionadas. Só `apps/mobile/` tem `project.godot`; os gates (`lint_gdscript.sh`, `validate-repo.sh`) só olham `apps/`. Decidir e apagar a morta | 02 | sem fase |
| BL-028 | debt | `MatchScreen.show_backwash()` e `show_runner_died()` montam texto de UI em código (`"BACKWASH • RASTRO REINICIADO"`), contra a regra 2 do design system: tudo por chave de tradução | 02 | 07 |
| BL-029 | debt | Código sem uso vai no pacote: `src/server/`, `src/network/`, `src/platform/api/` e as telas sem entrada. Não abre rede (o app não tem a permissão), mas pesa e confunde quem lê | v0.5.0 | 42 |
| BL-030 | debt | `docs/legal/PrivacyInfo.xcprivacy` declara dados de falha que o jogo não coleta | v0.5.0 | 22 |
| BL-031 | debt | `apps/mobile/tools/ci/` é cópia antiga de `tools/ci/`; os workflows usam só a da raiz. Decidir e apagar | v0.5.0 | sem fase |
| BL-032 | debt | `Bootstrap._notification` imprime "Forcing Cloud Save sync" ao ir para segundo plano e não faz nada disso | v0.5.0 | 42 |
| BL-033 | feature | Aparelhos de 32 bits (`armeabi-v7a`) ficam de fora do AAB; `docs/mobile/android.md` previa incluir. Ver no Play Console quantos aparelhos isso exclui | v0.5.0 | 40 |
| BL-034 | bug | Trocar papel de parede ou tema do Android com o jogo aberto recria a atividade (`assetsPaths` fora do `configChanges` do modelo do Godot) e o motor encerra. Visto no primeiro boot do emulador. Ver se cabe acrescentar o valor no manifesto do build | v0.5.0 | 40 |
| BL-035 | bug | Firefox no Mac congela na abertura: cada programa gráfico do Godot leva de 3 a 10 s para montar (`getProgramParameter(LINK_STATUS)`, medido em 2026-12-25 com o Mac sobrecarregado). Chrome e Safari não têm isso. Há aviso na tela; falta medir no Windows e testar menos variantes (sem sombra, brilho e MSAA) na web | web | 44 |
| BL-036 | feature | Na web com teclado ou mouse, a primeira dica ainda diz "Deslize para mover" | web | 42 |

## Bugs conhecidos

| ID | Severidade | Descrição | Encontrado em | Status |
|---|---|---|---|---|
| — | — | *(nenhum: implementação não iniciada)* | — | — |

Severidade: `blocker` (impede release) · `critical` (quebra gameplay) · `major` · `minor` · `trivial`.

## Regras

1. Placeholder e mock **precisam** de fase de destino. Sem destino, não entra no código.
2. O CI reprova placeholder que sobreviveu à fase declarada.
3. Ideia nova durante uma fase → aqui, com uma linha. Nunca no meio do trabalho em curso.
4. Bug encontrado fora do escopo da fase → aqui, com severidade. `blocker` e `critical`
   interrompem a fase atual.
