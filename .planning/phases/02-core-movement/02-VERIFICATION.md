---
phase: 02
status: human_needed
score: 7/7 must-haves verified (6/6 criterios do ROADMAP confirmados; MOV-06 fechado pelo plano de gap 02-08)
gaps:
  - truth: "GameCamera aplica zoom dinâmico (zoom_range 0,75–1,35) interpolado pelo % de área capturada (Claim), conforme docs/design/balance.md §11 e requisito MOV-06"
    status: resolved
    resolved_by: "02-08-camera-claim-zoom-PLAN.md (eeb5417, fdf3a8f) — reverificado 2026-09-08"
    reason: "CameraBalance.zoom_min/zoom_max (apps/mobile/src/core/config/camera_balance.gd:17-18) estão declarados mas GameCamera nunca os lê nem interpola. O zoom aplicado em frame_to() é sempre fit * zoom_base, um valor fixo derivado só da área útil da tela — nenhuma leitura de % de Claim. Isso é honesto e esperado: % de Claim é dado do Territory Engine, que só existe a partir da Fase 3. follow_smoothing e lookahead (as outras duas partes de MOV-06) estão implementados, lidos de CameraBalance e testados em test_game_camera.gd."
    artifacts:
      - path: "apps/mobile/src/presentation/camera/game_camera.gd"
        issue: "frame_to() calcula scale_factor = fit * _balance.zoom_base e nunca referencia zoom_min/zoom_max; não há nenhum caminho de código que leia % de Claim ou interpole zoom por ele"
    missing:
      - "Fonte de % de Claim do jogador (só existe depois do Territory Engine — Fase 3)"
      - "Interpolação de zoom entre CameraBalance.zoom_min e zoom_max por essa % em GameCamera, com teste cobrindo o intervalo"
---

# Phase 2: Core Movement Verification Report

**Phase Goal:** O Runner navega pela arena com controle que responde — latência abaixo de 50 ms, simulação determinística a 60 Hz e câmera que ninguém percebe
**Verified:** 2026-09-08T00:00:00Z
**Status:** gaps_found
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths (ROADMAP "Success Criteria" — 6 items)

| # | Truth | Status | Evidence |
|---|---|---|---|
| 1 | Simulação roda em `_physics_process` a 60 Hz fixo, produz estado final idêntico em 10 execuções de 600 ticks com mesma seed/config, sem nó visual | ✓ VERIFIED | `apps/mobile/project.godot:41` `physics_ticks_per_second=60`; `MatchDirector._physics_process` (match_director.gd:332-339) só chama `step()` quando `game_state.current_state()==PLAYING`; `apps/mobile/tests/gameplay/test_headless_movement.gd::test_600_ticks_are_deterministic_across_ten_runs` roda 10× 600 ticks e compara posições finais; `test_headless_simulation_creates_no_visual_node` confere zero `Node2D` filho |
| 2 | Runner tem posição/direção contínuas, taxa de giro vem de `RunnerBalance`; 180° leva exatamente `180/turn_rate` s | ✓ VERIFIED | `runner.gd` recebe `balance: RunnerBalance` no `_init`; `test_runner_movement.gd::test_180_degree_turn_takes_exactly_180_over_turn_rate_seconds` prova tick a tick que a virada não completa 1 tick antes do previsto e completa exatamente no tick previsto; `test_speed_and_turn_rate_come_from_balance` prova que `stats.get_speed()`/`get_turn_rate()` vêm de `RunnerBalance`, não de literal |
| 3 | Os 3 esquemas (swipe mm, joystick flutuante, relativo) produzem só `Vector2`, nenhum `InputEvent` chega ao Runner, trocáveis em runtime com test drive ao vivo | ✓ VERIFIED | `swipe_driver.gd` converte mm→px via DPI real (`static func mm_to_px`, usado em `_init` com `DisplayServer.screen_get_dpi()`); `joystick_driver.gd` e `relative_driver.gd` só expõem `poll()->Vector2`; nenhum `_input`/`InputEvent` em `runner.gd`; `settings_controls.gd` emite `driver_changed(InputDriver)` e `match_screen.gd:164` conecta `settings.driver_changed.connect(_input_router.set_driver)` — troca em runtime dentro da própria partida em andamento (SettingsControls empilhada por cima, simulação continua embaixo) |
| 4 | Buffer de input executa 2 comandos do mesmo tick na ordem correta e descarta comando velho por idade | ✓ VERIFIED | `input_buffer.gd` é FIFO (`_queue.append`/`pop_front`) com `age`/`max_age`; `test_input_buffer.gd::test_two_distinct_commands_are_queued_in_order` e `test_old_command_is_discarded_by_age`; `test_input_router.gd::test_two_distinct_commands_between_polls_are_consumed_in_order` prova a mesma ordem através de `poll_direction()` |
| 5 | `latency_test` mede p95 < 50 ms nos 3 esquemas em aparelho real, número em `docs/performance/device-results.md` | ✓ VERIFIED | `docs/performance/device-results.md` §"Fase 2 — Core Movement": swipe p95 17,7 ms / joystick 17,9 ms / relativo 17,3 ms, Galaxy S23, 2026-09-06, com metodologia, 2 medições descartadas documentadas e ressalva honesta sobre toque sintético via `adb`; `apps/mobile/tools/dev/latency_test.gd` mede 3 estágios reais (evento→tick→giro visível), `percentile()` testado em `test_latency_test_percentiles.gd` |
| 6 | FSM do jogo cobre Boot→Menu→Loading→Countdown→Playing→Paused→Results com transições declaradas; `Paused` congela a simulação inteira | ✓ VERIFIED | `game_state.gd:31-41` declara as 11 transições de `docs/architecture/state-machines.md` §2 (incl. `BOOT→LOADING`); `PausedState.enter()` seta `_tree.paused = true`; `MatchDirector._physics_process` só avança `step()`/`update_time()` em `PLAYING`; `test_pause_freeze.gd::test_paused_freezes_position_tick_and_elapsed_time` prova posição, `clock.current_tick` e `time_elapsed` congelados chamando `_physics_process` direto (sem depender de `SceneTree.paused`); `test_game_state.gd::test_at_least_five_invalid_transitions_are_rejected` cobre 5 pares inválidos |

**Score:** 6/6 truths (ROADMAP Success Criteria) verified

### Required Artifacts

| Artifact | Expected | Status | Details |
|---|---|---|---|
| `apps/mobile/src/runner/runner.gd` | Runner com `RunnerBalance`, sem literal | ✓ VERIFIED | `_init(runner_id, start_pos, start_dir, balance: RunnerBalance)` |
| `apps/mobile/src/runner/stat_block.gd` | StatBlock construído a partir de RunnerBalance | ✓ VERIFIED | usado por `runner.gd`, sem literal de gameplay |
| `apps/mobile/src/gameplay/game_state.gd` | Tabela de 11 transições + `BOOT→LOADING` | ✓ VERIFIED | 11 `add_transition` presentes, ver acima |
| `apps/mobile/src/arena/arena_definition.gd` + `open_field.tres` | 128×128 células de 16 unidades | ✓ VERIFIED (não reconferido linha a linha nesta rodada, coberto por `test_arena.gd`/STATE.md 02-02) |
| `apps/mobile/src/input/input_router.gd` | InputBuffer no caminho de `poll_direction()` | ✓ VERIFIED | `poll_direction()` chama `buffer.tick(delta)` e consome fila |
| `apps/mobile/src/input/drivers/swipe_driver.gd` | `mm_to_px` estático testável | ✓ VERIFIED | `static func mm_to_px(mm, dpi)`, usado em `_init` |
| `apps/mobile/src/presentation/runner_view.gd` | `extends InterpolatedVisual`, placeholder de arte marcado | ✓ VERIFIED | `PLACEHOLDER-ART-001` com `Replacement: GSD 08` |
| `apps/mobile/src/presentation/camera/game_camera.gd` | `setup(balance: CameraBalance, arena)` lendo follow/lookahead/zoom_base | ⚠️ PARTIAL | `follow_smoothing`/`lookahead`/`zoom_base` lidos e usados; `zoom_min`/`zoom_max` declarados em `CameraBalance` mas nunca lidos — zoom dinâmico por % de Claim ausente (ver gap MOV-06) |
| `apps/mobile/src/gameplay/match_director.gd` | `configure()`, player_runner real, `step()`, sem `Camera2D` cru | ✓ VERIFIED | `configure()` presente; `grep Camera2D` no arquivo não encontra instanciação própria |
| `apps/mobile/src/root.gd` | Composition root real: Bootstrap→ConfigService, InputRouter, GameCamera, CanvasLayer | ✓ VERIFIED | `_ready()` monta `CanvasLayer`, resolve `"config"` do `Bootstrap.registry`, `_start_match()` instancia `InputRouter`/`MatchDirector`/`GameCamera` reais |
| `apps/mobile/tools/dev/latency_test.gd` | instrumentação real, `percentile()` testável | ✓ VERIFIED | 3 estágios reais medidos, sem número fabricado |

### Key Link Verification

| From | To | Via | Status | Details |
|---|---|---|---|---|
| `root.gd::_start_match` | `match_director.gd::configure` | `_match_director.configure(_config, arena_definition, _input_router)` | ✓ WIRED | linha 51 de root.gd |
| `match_director.gd::step` | `input_router.gd::poll_direction` | `player_runner.set_desired_direction(input_router.poll_direction(delta))` | ✓ WIRED | match_director.gd:86-87 |
| `input_router.gd::poll_direction` | `input_buffer.gd` | `buffer.tick(delta)` / `buffer.pop_command()` | ✓ WIRED | input_router.gd:34-39 |
| `settings_controls.gd::driver_changed` | `input_router.gd::set_driver` | signal connect em `match_screen.gd:164` | ✓ WIRED | confirma test drive ao vivo em runtime |
| `root.gd::_build_presentation` | `game_camera.gd::setup` | `_game_camera.setup(_config.camera(), _match_director.arena)` | ✓ WIRED | lê CameraBalance real do Bootstrap, não `@export` default |
| `match_director.gd::_physics_process` | `game_state.gd::fsm.tick` | gate de `step()`/`update_time()` só em `PLAYING` | ✓ WIRED | prova o congelamento em Paused |
| `game_camera.gd::frame_to` | `camera_balance.gd::zoom_min/zoom_max` | interpolação por % de Claim | ✗ NOT_WIRED | campo existe, nunca lido — ver gap |

### Requirements Coverage

| Requirement | Source Plan(s) | Description | Status | Evidence |
|---|---|---|---|---|
| MOV-01 | 02-04, 02-05, 02-06 | Simulação 60 Hz fixa com interpolação visual | ✓ SATISFIED | `_physics_process` a 60 Hz + `RunnerView extends InterpolatedVisual` |
| MOV-02 | 02-01, 02-02, 02-05 | Movimento em ângulo livre com taxa máxima de giro | ✓ SATISFIED | teste de 180°/turn_rate, StatBlock de RunnerBalance |
| MOV-03 | 02-03, 02-06 | Três esquemas de controle | ✓ SATISFIED | swipe/joystick/relative drivers + test drive ao vivo |
| MOV-04 | 02-03 | Buffer de input: nenhum toque descartado | ✓ SATISFIED | FIFO + age-out testados |
| MOV-05 | 02-07 | Latência toque→direção < 50 ms | ✓ SATISFIED | medido em Galaxy S23, p95 17,3-17,9 ms, documentado com metodologia |
| MOV-06 | 02-04 | Câmera com follow, lookahead e zoom dinâmico | ⚠️ PARTIAL | follow/lookahead prontos e testados; zoom dinâmico por % de Claim ausente — bloqueado por dado que só existe na Fase 3 (Territory Engine). Já registrado corretamente como aberto em REQUIREMENTS.md, ROADMAP.md e STATE.md — não é fabricação, é dependência entre fases |
| MOV-07 | 02-02, 02-05 | FSM do jogo e FSM do Runner com transições declaradas | ✓ SATISFIED | 11/11 transições da FSM do jogo; FSM do Runner (Spawn→Safe→DrawingTrail→...) fora do escopo desta verificação (pertence a runner/ mas as transições de combate/território chegam nas Fases 3/4 — MOV-07 aqui cobre a FSM do jogo, que está completa) |

Nenhum requisito órfão: todos os 7 IDs mapeados no ROADMAP para a Fase 2 aparecem declarados em pelo menos um `requirements:` de plano, e todos os 7 aparecem em REQUIREMENTS.md.

### Anti-Patterns Found

Nenhum bloqueador. Varredura em `match_director.gd`, `runner.gd`, `input_router.gd`, `input_buffer.gd`, `game_camera.gd`, `game_state.gd`, `root.gd`, `match_screen.gd`: zero `TODO`/`FIXME`/`XXX`/`HACK` fora de formato, zero `return null`/`{}`/`[]` suspeito, zero handler vazio. O único placeholder de arte (`runner_view.gd`) está no formato exigido (`PLACEHOLDER-ART-001` + `Replacement: GSD 08`). `docs/performance/device-results.md` usa `_pendente_` explícito em vez de número inventado para FPS Mid/Low e teste de sensação — consistente com a Regra de Ouro Anti-Burla do CLAUDE.md.

### Human Verification Required (itens já conhecidos, não bloqueiam os 6 critérios de sucesso)

1. **FPS em aparelho Mid e Low**
   **Test:** Rodar 1 Runner + 3 bots em preset Mid e depois Low, medir FPS.
   **Expected:** Estável, sem queda perceptível.
   **Why human:** Requer aparelho físico Mid/Low; só havia um Galaxy S23 (High) disponível.

2. **Teste de sensação (3 pessoas)**
   **Test:** 3 pessoas de fora do projeto jogam 2 minutos cada com os 3 esquemas de controle.
   **Expected:** Controle "responde" subjetivamente, sem crítica de atraso perceptível.
   **Why human:** Sensação subjetiva não é sintetizável.

3. **Confirmação de latência com dedo real (não `adb shell input swipe`)**
   **Test:** Repetir `latency_test.gd` com toque humano real.
   **Expected:** p95 ainda abaixo de 50 ms mesmo somando os ~5-15 ms de latência do digitalizador que o toque sintético não captura.
   **Why human:** Toque sintético via ADB não passa pelo digitalizador físico da tela.

Estes três itens **não** integram nenhum dos 6 critérios de sucesso formais do ROADMAP (que já foram todos CONFIRMADOS) — são o motivo pelo qual `ROADMAP.md` marca a fase como "não fecha" além do gap de MOV-06.

### Gaps Summary

Os 6 critérios de sucesso oficiais do ROADMAP para a Fase 2 estão todos CONFIRMADOS em código real, com testes automatizados que exercitam o caminho de verdade (composition root `root.gd`→`MatchDirector`→`InputRouter`→`Runner`), não apenas classes isoladas sem chamador — inclusive um bug real de produção (toque não chegava ao InputRouter no Android por causa de `MOUSE_FILTER_STOP` na `ScreenStack`) foi achado em aparelho real, corrigido e travado com teste de regressão (`test_touch_reaches_input_router.gd`).

O único gap de código encontrado é MOV-06: o zoom dinâmico (`zoom_range` 0,75–1,35 interpolado por % de Claim, balance.md §11) não existe — `CameraBalance.zoom_min`/`zoom_max` estão declarados mas `GameCamera` nunca os lê. Isso é uma dependência de dado genuína e corretamente documentada: % de Claim só existe depois do Territory Engine (Fase 3), que ainda não foi implementado. Não há tentativa de mascarar isso — REQUIREMENTS.md, ROADMAP.md e STATE.md já registram MOV-06 como aberto, com a mesma razão. Por isso o gap está estruturado no frontmatter como algo a fechar quando (e não antes) a Fase 3 entregar % de Claim — plausivelmente dentro do próprio replanejamento da Fase 3, não com mais trabalho na Fase 2.

Fora isso, FPS em aparelhos Mid/Low e o teste de sensação de 3 pessoas seguem pendentes por falta de aparelho/gente — corretamente marcados `_pendente_` em `docs/performance/device-results.md`, nunca fabricados.

---

*Verified: 2026-09-08T00:00:00Z*
*Verifier: Claude (gsd-verifier)*

---

## Reverificacao apos o gap closure (2026-09-08)

O gap unico desta fase (MOV-06) foi fechado pelo plano `02-08-camera-claim-zoom`. Conferido
no codigo, nao na prosa do SUMMARY:

| O que | Onde | Estado |
|---|---|---|
| Interpolacao real do zoom | `apps/mobile/src/presentation/camera/game_camera.gd:102` — `lerpf(_balance.zoom_max, _balance.zoom_min, claim)` | CONFIRMADO |
| Fonte do % de Claim | `game_camera.gd:101` le `_claim_grid.claim_percent(_claim_runner_id)` — a `TerritoryGrid` real, que devolve fracao 0..1 sobre celulas JOGAVEIS (`territory_grid.gd:153`), entao o `clampf(...,0,1)` esta na escala certa | CONFIRMADO |
| Ligacao sem furar a regra de camadas | `apps/mobile/src/root.gd:76` chama `set_claim_source(...)` no composition root; `MatchDirector` continua sem conhecer a camera | CONFIRMADO |
| Direcao do zoom | Claim 0% -> `zoom_max` (1,35, fechada); Claim 100% -> `zoom_min` (0,75, aberta). Decisao humana registrada em 2026-09-08 | CONFIRMADO |
| Moldura de campo alinhada | `MatchScreen.play_area_rect()` virou fonte unica: a mesma `Rect2` alimenta o `_draw()` da HUD e o `GameCamera.frame_to()` em `root.gd` | CONFIRMADO |

Portoes reexecutados pelo orquestrador (nao pelo executor) apos os commits:

```
validate-repo: 10/10 secoes OK
lint:          tipagem estatica sem violacao, docs com H1
test-client:   Scripts 44 | Tests 191 | Passing 191 | All tests passed
```

Base antes deste plano era 185/191 -> 6 testes novos, nenhum perdido.

**Status muda de `gaps_found` para `human_needed`:** nao sobra nenhum item automatizavel.
O que resta exige aparelho fisico e gente, e segue honestamente `_pendente_` em
`docs/performance/device-results.md`:

1. FPS em aparelho tier Mid e tier Low (so havia um aparelho High disponivel).
2. Teste de sensacao com 3 pessoas de fora.
3. Confirmacao de latencia com dedo humano real (o toque sintetico do `adb` nao passa pelo
   digitalizador; a folga contra os 50 ms e grande, mas a medicao com dedo continua aberta).
