---
phase: 02-core-movement
plan: 08
subsystem: presentation
tags: [godot, gdscript, camera, hud, territory, gap-closure]

# Dependency graph
requires:
  - phase: 03-territory-engine
    provides: "TerritoryGrid.claim_percent(runner_id) — Plano 03-01 (grid+arc), commitado antes deste plano"
  - phase: 02-core-movement
    provides: "GameCamera.frame_to()/follow (Plano 02-04), MatchScreen HUD real e play_area_rect() delegando a _field_rect() (Plano 02-06/02-07)"
provides:
  - "GameCamera.set_claim_source(grid, runner_id) — zoom dinâmico interpolando CameraBalance.zoom_min/zoom_max pela % de Claim real, suavizado exponencialmente"
  - "MatchScreen.play_area_rect() como única fonte da área útil — usada por _draw() (moldura) e por root.gd (GameCamera.frame_to), medida da safe area real"
  - "MOV-06 fechado em REQUIREMENTS.md — único requisito de código aberto da Fase 2"
affects: [03-territory-engine, presentation, camera, ui]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Zoom de câmera como estado suavizado (_zoom_factor) convergindo para um alvo (_target_zoom_factor()) com o mesmo idioma exponencial 1.0 - exp(-k*delta) já usado para posição — nunca Tween no caminho de render"
    - "Fonte única de retângulo (play_area_rect()) compartilhada entre desenho de HUD e enquadramento de câmera, para impedir duas contas divergentes do mesmo conceito"

key-files:
  created: []
  modified:
    - apps/mobile/src/presentation/camera/game_camera.gd
    - apps/mobile/src/root.gd
    - apps/mobile/tests/unit/test_game_camera.gd
    - apps/mobile/src/ui/screens/match_screen.gd
    - apps/mobile/src/ui/screens/match_field_renderer.gd
    - apps/mobile/src/ui/screens/match_hud_builder.gd
    - apps/mobile/tests/integration/test_match_field_renderer.gd
    - apps/mobile/tests/integration/test_match_screen_wiring.gd
    - .planning/REQUIREMENTS.md
    - .planning/ROADMAP.md
    - .planning/STATE.md

key-decisions:
  - "Zoom direction locked by user: mais Claim -> câmera mais aberta (zoom_min); Claim 0 -> mais fechada (zoom_max); interpolação linear na fração de Claim"
  - "root.gd (composition root) liga GameCamera.set_claim_source() a MatchDirector.grid — gameplay/ nunca conhece a câmera (Regra 5 do CLAUDE.md)"
  - "MatchScreen.play_area_rect() vira a única função que calcula a área útil; FIELD_TOP/FIELD_BOTTOM (pixels fixos) removidos em favor de _hud_header_top()/_safe_bottom_inset() medidos em execução"

patterns-established:
  - "Zoom dinâmico suavizado: _target_zoom_factor() calcula o alvo puro (sem estado), _process() suaviza com lerpf + 1-exp(-k*delta), _apply_zoom() reaplica zoom+offset juntos porque dependem do mesmo scale_factor"
  - "Fonte única de retângulo de UI/mundo: quando dois sistemas (desenho de moldura, enquadramento de câmera) precisam do mesmo Rect2, um método público único elimina a classe de bug 'duas contas que podem desalinhar'"

requirements-completed: [MOV-06]

# Metrics
duration: 20min
completed: 2026-09-08
---

# Phase 02 Plan 08: Camera Claim Zoom & Field Frame Alignment Summary

**GameCamera interpola zoom_min/zoom_max pela % de Claim real via TerritoryGrid, e MatchScreen.play_area_rect() vira a fonte única compartilhada entre a moldura de HUD e o enquadramento da GameCamera.**

## Performance

- **Duration:** ~20 min
- **Completed:** 2026-09-08
- **Tasks:** 3/3 completed
- **Files modified:** 11 (8 do plano + `apps/mobile/src/root.gd` recebeu um segundo commit de refactor por tamanho de função)

## Accomplishments

- MOV-06 fechado: `GameCamera.set_claim_source(grid, runner_id)` liga a câmera à `TerritoryGrid` real; `_target_zoom_factor()` interpola `lerpf(zoom_max, zoom_min, claim)` — Claim 0% dá a câmera mais fechada (`zoom_max`), Claim 100% a mais aberta (`zoom_min`), suavizado com o mesmo idioma exponencial do follow, nunca um salto. Sem fonte de Claim (menu, telas sem partida, os 4 testes antigos), o multiplicador permanece `zoom_base` — comportamento de antes deste plano, preservado.
- `MatchScreen.play_area_rect()` virou a única função que calcula a área útil de jogo: `_draw()` (moldura desenhada) e `root.gd::_frame_camera_to` (o que a `GameCamera` de fato enquadra) chamam o mesmo método — as duas coisas são o mesmo `Rect2` por construção, fechando o débito registrado em `STATE.md`. `FIELD_TOP`/`FIELD_BOTTOM` (pixels escritos à mão) saíram; a área vem de `_hud_header_top()`/`_safe_bottom_inset()`, medidos em tempo de execução da safe area real.
- `MatchFieldRenderer._draw_header_band`/`_draw_footer_band` deixaram de ter retângulo fixo próprio: as faixas de HUD agora são derivadas do próprio `state["field"]`, nunca podem sobrepor o campo.
- As 3 checagens de CI (`validate-repo.sh`, `lint.sh`, `test-client.sh`) rodaram limpas ao final, com 191/191 testes GUT verdes (185 baseline + 6 novos: 2 de zoom, 2 de faixas de HUD, 2 de `play_area_rect`).

## Task Commits

Each task was committed atomically:

1. **Task 1: GameCamera aplica zoom dinâmico por % de Claim (MOV-06)** - `eeb5417` (feat)
2. **Task 2: Moldura de campo e enquadramento da câmera passam a ser o mesmo Rect2, por construção** - `fdf3a8f` (feat)
3. **Task 3 (deviation, Rule 3): função `_start_match()` estourou 50 linhas com o wiring da Task 1** - `06fff2b` (refactor)
4. **Task 3: Gates verdes de verdade e fechamento de MOV-06 em REQUIREMENTS/ROADMAP/STATE** - `9674d4e` (docs)

**Note:** não há um commit de "metadata final" separado além de `9674d4e` — Task 3 já é o commit de documentação; este próprio SUMMARY.md será commitado junto na etapa de fechamento.

_Note: nenhuma task usou TDD formal (RED→GREEN→REFACTOR em commits separados); os testes novos entraram no mesmo commit `feat` da task correspondente, seguindo o padrão já usado pelos planos anteriores desta fase._

## Files Created/Modified

- `apps/mobile/src/presentation/camera/game_camera.gd` - `set_claim_source()`, `_target_zoom_factor()`, `_apply_zoom()`; `_zoom_factor` suavizado a cada `_process()`
- `apps/mobile/src/root.gd` - `_wire_match_presentation()` liga `GameCamera.set_claim_source()` a `MatchDirector.grid`/`player_runner.state.id`, junto do wiring de `TerritoryView` já presente na árvore (ver Deviations)
- `apps/mobile/tests/unit/test_game_camera.gd` - 2 testes novos: fallback para `zoom_base` sem fonte de Claim; convergência `zoom_max` (Claim 0%) → `zoom_min` (Claim 100%) contra `TerritoryGrid` real
- `apps/mobile/src/ui/screens/match_screen.gd` - `play_area_rect()` reescrito como implementação real (não mais delega para `_field_rect()`, que foi removida); `_actions_bottom_offset()` extraído; novas constantes `HEADER_CONTENT_HEIGHT`/`HEADER_FIELD_GAP`/`ACTIONS_HEIGHT`/`HINT_BAND_HEIGHT`
- `apps/mobile/src/ui/screens/match_field_renderer.gd` - `_draw_header_band`/`_draw_footer_band` derivam o retângulo de `state["field"]`
- `apps/mobile/src/ui/screens/match_hud_builder.gd` - `_build_hint_label` perde a referência a `MatchScreen.FIELD_BOTTOM`
- `apps/mobile/tests/integration/test_match_field_renderer.gd` - 2 testes novos (campo perto do topo / perto do rodapé, sem erro de desenho)
- `apps/mobile/tests/integration/test_match_screen_wiring.gd` - 2 testes novos (inspeção de código provando fonte única; valor esperado em safe area zero)
- `.planning/REQUIREMENTS.md` - MOV-06 marcado `[x]`
- `.planning/ROADMAP.md` - Fase 2 e linha do plano 02-08 atualizadas (fase continua aberta por FPS Mid/Low e teste de sensação)
- `.planning/STATE.md` - 2 blockers fechados removidos, 4 entradas novas em Decisions

## Decisions Made

- Direção do zoom travada pelo usuário: mais Claim → câmera mais aberta (`zoom_min`); Claim 0 → mais fechada (`zoom_max`); interpolação linear na fração de Claim (`clampf(claim_percent, 0, 1)`), não em raiz quadrada nem em curva.
- `root.gd` (composition root) é quem liga `GameCamera.set_claim_source()` a `MatchDirector.grid` — nunca `MatchDirector`/`gameplay/` conhecendo a câmera (Regra 5 do CLAUDE.md).
- `play_area_rect()` vira a única fonte de área útil da tela — decisão de design do próprio plano, não uma escolha minha: elimina a classe de bug "duas contas que podem desalinhar" descrita em `STATE.md`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] `_start_match()` estourou o limite de 50 linhas (Regra 9 do CLAUDE.md)**
- **Found during:** Task 3, ao rodar `./tools/ci/validate-repo.sh` pela primeira vez após as Tasks 1-2
- **Issue:** A linha nova de `_game_camera.set_claim_source(...)` (Task 1) empurrou `_start_match()` de 50 para 51 linhas; `validate-repo.sh` seção 8 reprovou com `apps/mobile/src/root.gd:35 (51 linhas)`
- **Fix:** Extraído `_wire_match_presentation(match_screen: MatchScreen)` com todo o bloco de wiring pós-`setup_match()` (TerritoryView + GameCamera + MatchScreen + framing) — mesma ordem, mesmos valores, nenhum comportamento mudou
- **Files modified:** `apps/mobile/src/root.gd`
- **Verification:** `./tools/ci/validate-repo.sh` voltou a passar (seção 8: "OK: nenhuma função acima de 50 linhas"); `./tools/ci/test-client.sh` continuou 191/191
- **Committed in:** `06fff2b`

**2. [Não é bug — coordenação de concorrência real, documentada por transparência] `root.gd` já tinha wiring não commitado de `TerritoryView` (Fase 3) quando este plano começou**
- **Found during:** Task 1, antes de editar `root.gd`
- **Issue:** `apps/mobile/src/root.gd` estava com `git status` "modified" e continha wiring de `TerritoryView` (var membro, `setup()`, `territory_changed.connect`, `queue_free`) sem nenhum commit — evidência de um plano da Fase 3 (Territory Engine, wiring do `TerritoryView` sobre `SealSolver`/`SealApplier`, mencionado em `STATE.md` como "e o plano 02 que liga") em execução concorrente na mesma árvore de trabalho (parallelization habilitada em `.planning/config.json`). O próprio texto de `<action>` deste plano já assumia essa wiring presente ("logo depois do bloco que já liga `_territory_view` à grade real").
- **Resolução:** Durante a Task 1, o executor concorrente commitou (`8f862af`) só o arquivo novo `apps/mobile/src/presentation/territory_view.gd`/`.uid` — a mensagem daquele commit explica que isso foi feito propositalmente "porque o plano de gap 02-08 mexe em `root.gd`: um commit daquele caminho levaria junto a linha `var _territory_view: TerritoryView` com a classe ainda fora do repositório". Isso deixou meu commit de Task 1 (`eeb5417`, `git commit -- apps/mobile/src/root.gd ...`) compilável em qualquer ponto do histórico, mas ele efetivamente inclui tanto o `set_claim_source()` deste plano quanto a wiring de `TerritoryView` (não escrita por mim). Nada foi perdido; conferido por leitura completa do diff antes de commitar (`git diff -- apps/mobile/src/root.gd`) e por `test-client.sh` 187/187 logo depois. Sem isso, meu commit sozinho não compilaria em `git log`/bisect (referenciaria uma classe inexistente naquele ponto).
- **Files modified:** nenhum além do já listado em `files_modified`
- **Committed in:** `eeb5417` (Task 1), com o pré-requisito `8f862af` feito por outro processo

---

**Total deviations:** 2 (1 auto-fixed por Rule 3; 1 registro de coordenação de concorrência sem ação de código adicional)
**Impact on plan:** Nenhum dos dois alterou escopo ou comportamento do que o plano pedia. O refactor de `_start_match()` é puramente estrutural (extração de método). A wiring concorrente de `TerritoryView` é trabalho de outro plano (Fase 3), fora do `files_modified` deste plano, e não foi escrita, revisada nem testada por mim — só coexiste no mesmo arquivo por necessidade mecânica do git.

## Issues Encountered

Nenhum além do já descrito em Deviations. As 3 checagens de CI passaram de primeira depois do fix de Rule 3.

## Gate Output (real, colado após as 3 checagens finais)

### `./tools/ci/validate-repo.sh`

```
== 1. Estrutura obrigatória ==
OK: estrutura completa
== 2. Fases GSD com os 7 documentos ==
OK: 26 fases com 7 documentos cada
== 3. Nomes de arquivo proibidos ==
OK: nenhum arquivo-depósito
== 4. TODO com referência de tarefa ==
OK: todo TODO tem referência de tarefa
== 5. Mocks com fase de substituição ==
OK: todo mock tem fase de substituição
== 6. Placeholders rastreados ==
OK: placeholders rastreados
== 7. Regra de camadas (simulação não conhece apresentação) ==
OK: camadas respeitadas
== 8. Tamanho de arquivo ==
OK: nenhum arquivo acima de 600 linhas
OK: nenhuma função acima de 50 linhas
== 9. Links de documentação ==
OK: links de documentação
== 10. Sincronia packages/shared/config <-> apps/mobile/resources/config ==
OK: config sincronizada

✅ validate-repo: tudo certo.
EXIT: 0
```

### `./tools/ci/lint.sh`

```
OK: tipagem estática — nenhuma violação encontrada
OK: todos os docs começam com título H1

✅ lint: tudo certo.
EXIT: 0
```

### `./tools/ci/test-client.sh`

```
==============================================
= Run Summary
==============================================

Totals
------
Warnings              1

Scripts              44
Tests               191
Passing Tests       191
Asserts           1747993
Orphans              32
Time              9.385s


---- All tests passed! ----

WARNING: 117 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2536)
ERROR: 30 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
✅ test-client: todos os testes GUT passaram.
EXIT: 0
```

(Os "ObjectDB leaked"/"resources still in use" são avisos pré-existentes do runner headless do Godot na saída do processo, não relacionados a este plano — mesmo padrão em todas as execuções anteriores registradas em `STATE.md`.)

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Fase 2 (Core Movement) continua **sem fechar**: MOV-06 (único requisito de código pendente) está fechado agora; restam FPS em tier Mid/Low e o teste de sensação com 3 pessoas, ambos pendentes de aparelho/gente (fora do escopo de execução automatizável).
- Fase 3 (Territory Engine) herda uma `GameCamera` e uma `MatchScreen` que já consomem `TerritoryGrid` corretamente (zoom por `claim_percent()`, área útil única) — não precisa inventar uma segunda integração quando território começar a desenhar por cima da `ArenaView`. `TerritoryView` (classe já commitada em `8f862af` por um plano concorrente da própria Fase 3) e a wiring em `root.gd` já estão de pé, prontos para o restante do TERR-009 (shader de borda, arc_renderer, seal_animation, mencionado como escopo do plano 03-03 no commit `8f862af`).

---
*Phase: 02-core-movement*
*Completed: 2026-09-08*

## Self-Check: PASSED

Todos os arquivos declarados em `files_modified`/`key-files` confirmados presentes no disco
(`game_camera.gd`, `root.gd`, `test_game_camera.gd`, `match_screen.gd`,
`match_field_renderer.gd`, `match_hud_builder.gd`, `test_match_field_renderer.gd`,
`test_match_screen_wiring.gd`, este `SUMMARY.md`). Todos os 4 commits de task
(`eeb5417`, `fdf3a8f`, `06fff2b`, `9674d4e`) confirmados em `git log --oneline --all`.
