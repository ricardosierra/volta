---
phase: 02-core-movement
plan: 08
type: execute
wave: 5
depends_on: ["02-07"]
gap_closure: true
files_modified:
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
autonomous: true
requirements:
  - MOV-06
must_haves:
  truths:
    - "A GameCamera aplica zoom dinâmico: interpola entre CameraBalance.zoom_max (Claim 0%) e CameraBalance.zoom_min (Claim 100%) usando a % de Claim REAL do jogador (TerritoryGrid.claim_percent), suavizado frame a frame — nunca um salto"
    - "Sem fonte de Claim (menu, tela antes de setup_match(), testes que não chamam set_claim_source), o zoom permanece no multiplicador zoom_base — o comportamento de antes deste plano, sem regressão"
    - "A moldura de HUD que a MatchScreen desenha (state[\"field\"] em MatchFieldRenderer.draw) e a área que a GameCamera enquadra no mundo (root.gd::_frame_camera_to -> GameCamera.frame_to) são exatamente o mesmo Rect2, por construção — um único método (MatchScreen.play_area_rect()), não duas contas separadas que podem desalinhar"
    - "Essa área útil é medida em tempo de execução a partir da safe area real (_hud_header_top()/_safe_bottom_inset()), nunca de um número de pixel escrito à mão (regra de enquadramento de Jogos/CLAUDE.md)"
    - "REQUIREMENTS.md marca MOV-06 como [x]; STATE.md deixa de listar como blocker aberto o zoom estático e a moldura de campo desalinhada"
  artifacts:
    - path: "apps/mobile/src/presentation/camera/game_camera.gd"
      provides: "set_claim_source(grid, runner_id) + _target_zoom_factor() interpolando zoom_min/zoom_max por claim_percent(), suavizado com o mesmo idioma exponencial do follow"
      contains: "func set_claim_source(grid: TerritoryGrid"
    - path: "apps/mobile/src/ui/screens/match_screen.gd"
      provides: "play_area_rect() como ÚNICA fonte da área útil, usada tanto por _draw() (moldura) quanto por root.gd (GameCamera.frame_to)"
      contains: "func play_area_rect() -> Rect2"
    - path: "apps/mobile/tests/unit/test_game_camera.gd"
      provides: "prova automatizada de que o zoom converge para zoom_max em Claim 0%% e zoom_min em Claim 100%%, via TerritoryGrid real"
      contains: "test_zoom_interpolates"
  key_links:
    - from: "apps/mobile/src/presentation/camera/game_camera.gd::_target_zoom_factor"
      to: "apps/mobile/src/territory/territory_grid.gd::claim_percent"
      via: "_claim_grid.claim_percent(_claim_runner_id)"
      pattern: "claim_percent"
    - from: "apps/mobile/src/root.gd::_start_match"
      to: "apps/mobile/src/presentation/camera/game_camera.gd::set_claim_source"
      via: "_game_camera.set_claim_source(_match_director.grid, _match_director.player_runner.state.id)"
      pattern: "set_claim_source"
    - from: "apps/mobile/src/root.gd::_frame_camera_to"
      to: "apps/mobile/src/ui/screens/match_screen.gd::play_area_rect"
      via: "_game_camera.frame_to(match_screen.play_area_rect())"
      pattern: "play_area_rect"
    - from: "apps/mobile/src/ui/screens/match_screen.gd::_draw"
      to: "apps/mobile/src/ui/screens/match_screen.gd::play_area_rect"
      via: "MatchFieldRenderer.draw(self, {\"field\": play_area_rect()})"
      pattern: "play_area_rect"
---

<objective>
Fecha o único gap de código que `02-VERIFICATION.md` encontrou na Fase 2: MOV-06 (câmera com
zoom dinâmico) e o débito relacionado que `STATE.md` já registrava como bloqueio — a moldura de
campo da `MatchScreen` desenhada independentemente da área que a `GameCamera` de fato enquadra.

**MOV-06 (zoom dinâmico):** `CameraBalance.zoom_min`/`zoom_max` (0,75/1,35) existem desde o
Plano 02-04 mas nunca foram lidos — `GameCamera.frame_to()` sempre aplicou `zoom_base` fixo.
Isso era honesto: % de Claim é dado do Territory Engine, que só passou a existir na Fase 3
(`TerritoryGrid.claim_percent(runner_id)`, `MatchDirector.grid` populado em `setup_match()`).
Agora existe. Este plano liga os dois: mais Claim, câmera mais aberta (`zoom_min`); Claim 0,
mais fechada (`zoom_max`) — decisão travada pelo usuário, interpolação linear na fração de
Claim, suavizada com o mesmo idioma exponencial que o follow já usa (nunca salta).

**Moldura de campo vs. área da câmera:** `STATE.md` registra que a moldura desenhada por
`MatchFieldRenderer` e a área que `GameCamera.frame_to()` enquadra podiam desalinhar — a área
útil (`MatchScreen._field_rect()`, hoje `FIELD_TOP=260`/`FIELD_BOTTOM=1470`) é um número de
pixel escrito à mão, independente de `_hud_header_top()`/`_safe_bottom_inset()` (a safe area
REAL, já usada para posicionar o conteúdo do cabeçalho e das ações). Numa tela com notch/gesture
bar essas duas coisas podem divergir, e as faixas decorativas de header/footer de
`MatchFieldRenderer` são retângulos fixos próprios, nem sequer derivados do campo. Este plano
substitui tudo isso por uma única fonte: `MatchScreen.play_area_rect()`, medida em tempo de
execução, usada tanto pelo `_draw()` da moldura quanto pelo `root.gd` que chama
`GameCamera.frame_to()` — as duas coisas passam a ser o mesmo `Rect2` por construção, e as
faixas de header/footer passam a ser derivadas DESSE retângulo, não de números independentes.
Isso precisa estar correto antes que a Fase 3 comece a desenhar território sobre a `ArenaView`.

Purpose: fechar MOV-06 (o único requisito aberto da Fase 2) e a moldura/câmera desalinhada, sem
tocar em Território/Combate/Bots (fora de escopo — fases 3/4/5).
Output: `GameCamera` com zoom dinâmico real e testado; `MatchScreen`/`MatchFieldRenderer` com
uma única fonte de área útil; `REQUIREMENTS.md`/`ROADMAP.md`/`STATE.md` refletindo o fechamento.
</objective>

<execution_context>
@/Users/sierra/.claude/get-shit-done/workflows/execute-plan.md
@/Users/sierra/.claude/get-shit-done/templates/summary.md
</execution_context>

<context>
@CLAUDE.md
@/Users/sierra/Dev/Jogos/CLAUDE.md
@.planning/phases/02-core-movement/02-CONTEXT.md
@.planning/phases/02-core-movement/02-VERIFICATION.md
@.planning/ROADMAP.md
@.planning/REQUIREMENTS.md
@.planning/STATE.md
@docs/design/balance.md
</context>

<interfaces>
<!-- Contratos existentes que este plano usa diretamente — não precisa explorar o resto do
codebase para achar assinatura nenhuma. -->

De `apps/mobile/src/territory/territory_grid.gd` (Fase 3, já existe e está testado):
```gdscript
class_name TerritoryGrid
extends RefCounted
func setup(w: int, h: int, blocked: Array[Vector2i] = []) -> void
func set_owner(x: int, y: int, runner_id: int) -> void
func claim_percent(runner_id: int) -> float   # 0.0..1.0, sobre células jogáveis
```

De `apps/mobile/src/core/config/camera_balance.gd` (contrato, valores em
`packages/shared/config/balance/camera.tres`):
```gdscript
class_name CameraBalance
extends Resource
@export_range(0.5, 2.0) var zoom_base: float = 1.0
@export_range(0.3, 2.0) var zoom_min: float = 0.75
@export_range(0.3, 3.0) var zoom_max: float = 1.35
@export_range(1.0, 20.0) var follow_smoothing: float = 8.0
@export_range(0.0, 300.0) var lookahead: float = 90.0
```

De `apps/mobile/src/gameplay/match_director.gd` (após `setup_match()`):
```gdscript
var grid: TerritoryGrid              # populado em _setup_grid(), chamado por setup_match()
var player_runner: Runner            # player_runner.state.id: int
```

De `apps/mobile/src/presentation/camera/game_camera.gd` (ANTES deste plano — estado atual
completo, 77 linhas):
```gdscript
class_name GameCamera
extends Camera2D
var target_visual: InterpolatedVisual
var arena: Arena
var _follow_smoothing: float = 8.0
var _lookahead_distance: float = 90.0
var _balance: CameraBalance
func setup(balance: CameraBalance, game_arena: Arena) -> void
func frame_to(usable_rect: Rect2) -> void   # scale_factor = fit * _balance.zoom_base
func _process(delta: float) -> void
func _clamp_to_arena_axis(value, min_limit, max_limit, half_extent) -> float
```

De `apps/mobile/src/root.gd` (composition root — já chama `play_area_rect()`, não muda neste
plano):
```gdscript
func _frame_camera_to(match_screen: MatchScreen) -> void:
	if is_instance_valid(_game_camera) and is_instance_valid(match_screen):
		_game_camera.frame_to(match_screen.play_area_rect())
```
</interfaces>

<tasks>

<task type="auto" tdd="true">
  <name>Task 1: GameCamera aplica zoom dinâmico por % de Claim (MOV-06)</name>
  <files>apps/mobile/src/presentation/camera/game_camera.gd, apps/mobile/src/root.gd, apps/mobile/tests/unit/test_game_camera.gd</files>
  <read_first>
    - apps/mobile/src/presentation/camera/game_camera.gd (estado atual completo, ver bloco `<interfaces>` acima)
    - apps/mobile/src/territory/territory_grid.gd, linhas 143-169 (`claim_cells`, `claim_percent`, `set_owner`)
    - apps/mobile/src/root.gd, função `_start_match()` — onde `_territory_view.setup(_match_director.grid, ...)` já liga a grade real à apresentação; o wiring de `set_claim_source` segue o MESMO padrão, logo depois
    - apps/mobile/tests/unit/test_game_camera.gd (os 4 testes existentes — nenhum deles chama `set_claim_source`, então nenhum pode quebrar)
    - docs/design/balance.md §11 (`zoom_range` 0,75–1,35)
  </read_first>
  <behavior>
    - `GameCamera.set_claim_source(grid: TerritoryGrid, runner_id: int)` guarda a fonte; `grid` nulo ou `runner_id < 0` (nunca chamado) mantém o comportamento de sempre: multiplicador fixo `zoom_base`
    - Com fonte definida, `_target_zoom_factor()` interpola LINEARMENTE `lerpf(zoom_max, zoom_min, clampf(claim, 0.0, 1.0))` — Claim 0%% dá `zoom_max` (mais fechada), Claim 100%% dá `zoom_min` (mais aberta); nunca literal, sempre `_balance.zoom_min`/`_balance.zoom_max`
    - `_zoom_factor` (estado da câmera) converge para `_target_zoom_factor()` com o MESMO idioma exponencial que `_process()` já usa para posição (`1.0 - exp(-_follow_smoothing * delta)`) — nunca salta, nunca usa `Tween`
    - `zoom`/`offset` do `Camera2D` são recalculados a cada `_process()` (render), nunca em `_physics_process` (simulação) — `_apply_zoom()` reaplica os dois juntos porque `offset` depende do mesmo `scale_factor` que `zoom`
    - `setup()` continua funcionando sem `set_claim_source()` (telas sem partida, testes existentes) com `zoom == fit * zoom_base`, idêntico a antes deste plano — os 4 testes atuais de `test_game_camera.gd` passam sem alteração
  </behavior>
  <action>
    Reescreva `apps/mobile/src/presentation/camera/game_camera.gd` por inteiro:

    ```gdscript
    class_name GameCamera
    extends Camera2D

    ## Segue o Runner do jogador sobre a posição INTERPOLADA (nunca a de simulação — ADR-0014).
    ## Os números vêm de CameraBalance (docs/design/balance.md §11) via setup(), nunca de
    ## @export inventado.
    ##
    ## Zoom dinâmico (MOV-06, balance.md §11, fechado no Plano 02-08): zoom_range 0,75–1,35
    ## interpolado pelo %% de Claim do jogador. Mais Claim, câmera mais aberta (zoom_min); Claim
    ## 0, mais fechada (zoom_max). A fonte de %% de Claim é a TerritoryGrid real, que só existe
    ## depois de MatchDirector.setup_match() (Territory Engine, GSD 03) — sem fonte (menu, teste,
    ## tela antes da partida começar), o multiplicador cai para zoom_base, o comportamento de
    ## antes deste plano, preservado de propósito.

    var target_visual: InterpolatedVisual
    var arena: Arena

    var _follow_smoothing: float = 8.0
    var _lookahead_distance: float = 90.0
    var _balance: CameraBalance

    ## Fonte de %% de Claim para o zoom dinâmico. presentation/ pode ler territory/ (só a
    ## direção contrária é proibida pela Regra 5 do CLAUDE.md) — a grade nunca conhece a câmera
    ## de volta; quem liga os dois é o composition root (root.gd), nunca MatchDirector.
    var _claim_grid: TerritoryGrid
    var _claim_runner_id: int = -1

    ## Enquadramento cacheado por frame_to(): a área útil medida da HUD e o fit que ela produz
    ## para a Arena atual. _process() só reaplica o multiplicador de zoom sobre este fit —
    ## nunca remede a área útil a cada frame.
    var _usable_rect: Rect2
    var _fit: float = 1.0
    ## Fator de zoom atualmente aplicado, suavizado exponencialmente frame a frame.
    var _zoom_factor: float = 1.0


    func setup(balance: CameraBalance, game_arena: Arena) -> void:
    	_follow_smoothing = balance.follow_smoothing
    	_lookahead_distance = balance.lookahead
    	_balance = balance
    	_zoom_factor = balance.zoom_base
    	arena = game_arena
    	frame_to(get_viewport_rect())


    ## Define a grade e o Runner cuja %% de Claim dirige o zoom dinâmico. Chamado pelo
    ## composition root (root.gd) depois que MatchDirector.setup_match() cria a grade — nunca
    ## por MatchDirector/gameplay diretamente (Regra 5 do CLAUDE.md). grid nulo ou runner_id
    ## negativo volta ao multiplicador fixo de zoom_base.
    func set_claim_source(grid: TerritoryGrid, runner_id: int) -> void:
    	_claim_grid = grid
    	_claim_runner_id = runner_id


    ## Enquadra o jogo na área REALMENTE útil, medida em execução (regra de enquadramento do
    ## Jogos/CLAUDE.md). Cacheia a área e o "fit" que ela produz; quem decide o MULTIPLICADOR
    ## sobre esse fit é _target_zoom_factor(), reaplicado a cada frame por _apply_zoom().
    func frame_to(usable_rect: Rect2) -> void:
    	if not _balance or not arena or not arena.definition:
    		return
    	if usable_rect.size.x <= 0.0 or usable_rect.size.y <= 0.0:
    		return

    	var cell := arena.definition.cell_size
    	var wanted := Vector2(_balance.visible_cells_x * cell, _balance.visible_cells_y * cell)
    	if wanted.x <= 0.0 or wanted.y <= 0.0:
    		return

    	_usable_rect = usable_rect
    	_fit = minf(usable_rect.size.x / wanted.x, usable_rect.size.y / wanted.y)
    	_apply_zoom(_zoom_factor)


    func _process(delta: float) -> void:
    	if not target_visual or not arena:
    		return

    	var target_factor := _target_zoom_factor()
    	_zoom_factor = lerpf(_zoom_factor, target_factor, 1.0 - exp(-_follow_smoothing * delta))
    	_apply_zoom(_zoom_factor)

    	var offset_vec := Vector2.RIGHT.rotated(target_visual.global_rotation) * _lookahead_distance
    	var desired_pos := target_visual.global_position + offset_vec

    	var half_size := get_viewport_rect().size / 2.0 / zoom
    	desired_pos.x = _clamp_to_arena_axis(desired_pos.x, arena.limits.position.x, arena.limits.end.x, half_size.x)
    	desired_pos.y = _clamp_to_arena_axis(desired_pos.y, arena.limits.position.y, arena.limits.end.y, half_size.y)

    	global_position = global_position.lerp(desired_pos, 1.0 - exp(-_follow_smoothing * delta))


    ## Multiplicador desejado de zoom (balance.md §11, zoom_range 0,75–1,35): interpolação
    ## LINEAR pela %% de Claim do jogador, sempre lida da TerritoryGrid real via claim_percent()
    ## — nunca um literal. Claim 0%% -> zoom_max (mais fechada); Claim 100%% -> zoom_min (mais
    ## aberta). Sem fonte de Claim, mantém zoom_base — o multiplicador de antes deste plano.
    func _target_zoom_factor() -> float:
    	if not _balance:
    		return 1.0
    	if not _claim_grid or _claim_runner_id < 0:
    		return _balance.zoom_base
    	var claim := clampf(_claim_grid.claim_percent(_claim_runner_id), 0.0, 1.0)
    	return lerpf(_balance.zoom_max, _balance.zoom_min, claim)


    ## Aplica o fator de zoom sobre o "fit" cacheado por frame_to(), recalculando zoom E offset
    ## juntos — os dois dependem do mesmo scale_factor, então precisam ser reaplicados juntos
    ## sempre que o fator mudar (a cada frame, com o zoom dinâmico).
    func _apply_zoom(factor: float) -> void:
    	if _fit <= 0.0:
    		return
    	var scale_factor := _fit * factor
    	zoom = Vector2(scale_factor, scale_factor)
    	var viewport_center := get_viewport_rect().size / 2.0
    	offset = (viewport_center - _usable_rect.get_center()) / scale_factor


    ## Confina um eixo da câmera dentro de [min_limit, max_limit], compensando a metade da
    ## viewport (half_extent) para nunca revelar área fora da Arena. Quando a Arena é menor que
    ## a viewport, não há posição de câmera que evite mostrar além da borda — nesse caso
    ## centraliza no meio da Arena em vez de colar num canto arbitrário do clamp invertido.
    func _clamp_to_arena_axis(value: float, min_limit: float, max_limit: float, half_extent: float) -> float:
    	var low := min_limit + half_extent
    	var high := max_limit - half_extent
    	if low > high:
    		return (min_limit + max_limit) / 2.0
    	return clamp(value, low, high)
    ```

    Em `apps/mobile/src/root.gd`, dentro de `_start_match()`, logo depois do bloco que já liga
    `_territory_view` à grade real (a grade "só existe depois de setup_match()"), adicione:

    ```gdscript
    	_territory_view.setup(_match_director.grid, _match_director.arena.limits)
    	_match_director.territory_changed.connect(func(_id: int, _n: int) -> void:
    		_territory_view.refresh())
    	match_screen.set_bot_count(3)

    	# Zoom dinamico (MOV-06, balance.md §11): a GameCamera le a % de Claim do jogador na
    	# grade real, nunca um numero fixo. gameplay/ nao conhece a camera (Regra 5) -- e' o
    	# composition root que liga os dois, do mesmo jeito que a TerritoryView acima.
    	_game_camera.set_claim_source(_match_director.grid, _match_director.player_runner.state.id)
    ```

    Em `apps/mobile/tests/unit/test_game_camera.gd`, adicione (mantendo os 4 testes
    existentes intactos):

    ```gdscript
    func test_zoom_falls_back_to_zoom_base_without_a_claim_source() -> void:
    	# Comportamento de antes do Plano 02-08 (menu, teste, antes de setup_match())
    	# preservado: sem set_claim_source(), o multiplicador nunca sai de zoom_base.
    	var camera := GameCamera.new()
    	add_child_autofree(camera)
    	var balance := CameraBalance.new()
    	var arena := _small_arena()
    	camera.setup(balance, arena)

    	var target := InterpolatedVisual.new()
    	add_child_autofree(target)
    	camera.target_visual = target

    	for i in range(120):
    		camera._process(1.0 / 60.0)

    	assert_almost_eq(camera.zoom.x, camera._fit * balance.zoom_base, 0.01)


    func test_zoom_interpolates_from_zoom_max_at_zero_claim_to_zoom_min_at_full_claim() -> void:
    	# balance.md §11: Claim 0%% -> zoom_max (mais fechada); Claim 100%% -> zoom_min (mais
    	# aberta). Grade REAL (TerritoryGrid), nunca um double — claim_percent() é o contrato
    	# de produção (territory_grid.gd).
    	var camera := GameCamera.new()
    	add_child_autofree(camera)
    	var balance := CameraBalance.new()
    	var arena := _small_arena()
    	camera.setup(balance, arena)

    	var target := InterpolatedVisual.new()
    	add_child_autofree(target)
    	camera.target_visual = target

    	var grid := TerritoryGrid.new()
    	grid.setup(2, 2) # 4 células jogáveis, nenhuma bloqueada
    	camera.set_claim_source(grid, 0)

    	# Claim 0%%: nenhuma célula é do runner 0 — converge para zoom_max.
    	for i in range(240):
    		camera._process(1.0 / 60.0)
    	assert_almost_eq(camera.zoom.x, camera._fit * balance.zoom_max, 0.01,
    		"Claim 0%% deveria convergir para zoom_max (câmera mais fechada)")

    	# Claim 100%%: as 4 células passam a ser do runner 0 — converge para zoom_min.
    	for y in range(2):
    		for x in range(2):
    			grid.set_owner(x, y, 0)
    	for i in range(240):
    		camera._process(1.0 / 60.0)
    	assert_almost_eq(camera.zoom.x, camera._fit * balance.zoom_min, 0.01,
    		"Claim 100%% deveria convergir para zoom_min (câmera mais aberta)")
    ```
  </action>
  <acceptance_criteria>
    - `grep -q "func set_claim_source(grid: TerritoryGrid" apps/mobile/src/presentation/camera/game_camera.gd`
    - `grep -q "_balance.zoom_min" apps/mobile/src/presentation/camera/game_camera.gd`
    - `grep -q "_balance.zoom_max" apps/mobile/src/presentation/camera/game_camera.gd`
    - `! grep -q "await" apps/mobile/src/presentation/camera/game_camera.gd`
    - `grep -q "set_claim_source" apps/mobile/src/root.gd`
    - `grep -q "test_zoom_interpolates_from_zoom_max_at_zero_claim_to_zoom_min_at_full_claim" apps/mobile/tests/unit/test_game_camera.gd`
    - `./tools/ci/test-client.sh` sai com código 0
  </acceptance_criteria>
  <verify>
    <automated>grep -q "func set_claim_source(grid: TerritoryGrid" apps/mobile/src/presentation/camera/game_camera.gd && grep -q "set_claim_source" apps/mobile/src/root.gd && ./tools/ci/test-client.sh</automated>
  </verify>
  <done>GameCamera interpola zoom_min/zoom_max pela % de Claim real do jogador, suavizado, sem await, com zoom_base preservado como fallback; root.gd liga a grade real via set_claim_source() sem tocar em MatchDirector; os 4 testes antigos de test_game_camera.gd continuam verdes e os 2 novos provam o intervalo completo (0%% e 100%%) contra CameraBalance real.</done>
</task>

<task type="auto" tdd="true">
  <name>Task 2: Moldura de campo e enquadramento da câmera passam a ser o mesmo Rect2, por construção</name>
  <files>apps/mobile/src/ui/screens/match_screen.gd, apps/mobile/src/ui/screens/match_field_renderer.gd, apps/mobile/src/ui/screens/match_hud_builder.gd, apps/mobile/tests/integration/test_match_field_renderer.gd, apps/mobile/tests/integration/test_match_screen_wiring.gd</files>
  <read_first>
    - apps/mobile/src/ui/screens/match_screen.gd (estado atual completo — `_field_rect()`,
      `FIELD_TOP=260`/`FIELD_BOTTOM=1470` fixos, `_hud_header_top()`/`_safe_bottom_inset()` já
      medem a safe area real e já posicionam `_top_bar`/`_status_label`/`_actions`)
    - apps/mobile/src/ui/screens/match_field_renderer.gd (estado atual completo —
      `_draw_header_band` em y=28..218 fixo, `_draw_footer_band` em
      `MatchScreen.FIELD_BOTTOM+58`..+218, os dois INDEPENDENTES do campo desenhado por
      `_draw_play_area_frame`)
    - apps/mobile/src/ui/screens/match_hud_builder.gd, função `_build_hint_label` (usa
      `MatchScreen.FIELD_BOTTOM` como valor inicial, sobrescrito por `_layout_hud()` depois)
    - apps/mobile/src/root.gd, função `_frame_camera_to` (já chama
      `match_screen.play_area_rect()` — não muda; hoje `play_area_rect()` só delega para
      `_field_rect()`)
    - apps/mobile/tests/integration/test_match_field_renderer.gd e
      test_match_screen_wiring.gd (testes existentes — nenhum lê `FIELD_TOP`/`FIELD_BOTTOM`
      por nome, nenhum quebra)
  </read_first>
  <behavior>
    - `MatchScreen.play_area_rect()` é a ÚNICA função que calcula a área útil — nem `_draw()`
      nem `root.gd` fazem uma segunda conta; ambos chamam este mesmo método
    - A área útil é derivada de `_hud_header_top()` (topo) e `_safe_bottom_inset()` (rodapé),
      nunca de um pixel fixo tipo `260.0`/`1470.0` isolado — `FIELD_TOP`/`FIELD_BOTTOM` deixam
      de existir como constantes
    - Em ambiente headless/editor (safe area = 0, `size = Vector2(1080, 1920)`), o topo da área
      útil bate exatamente com o valor de hoje (260.0) — a mudança não é regressão visual no
      caso comum, só passa a acompanhar a safe area quando ela não é zero
    - `MatchFieldRenderer._draw_header_band`/`_draw_footer_band` deixam de ter retângulo próprio
      fixo: a faixa de cabeçalho vai de perto do topo até a borda superior de `state["field"]`,
      e a faixa de rodapé vai da borda inferior de `state["field"]` até perto do fim da tela —
      nunca podem sobrepor o campo, porque são derivadas dele
    - `MatchHudBuilder._build_hint_label` deixa de referenciar `MatchScreen.FIELD_BOTTOM`
  </behavior>
  <action>
    Em `apps/mobile/src/ui/screens/match_screen.gd`:

    1. Troque o bloco de constantes do topo do arquivo:

    ```gdscript
    const FIELD_MARGIN: float = 72.0
    const PANEL_MARGIN: float = 48.0
    const MIN_TOUCH_TARGET_HEIGHT: float = 136.0

    ## Altura do conteúdo do cabeçalho (top_bar + status_label) a partir do header_top
    ## dinâmico — mesmo número usado em match_hud_builder.gd::_build_status_row
    ## (header_top + 176). Uma constante só, para as duas partes nunca desalinharem quando a
    ## safe area do topo mudar.
    const HEADER_CONTENT_HEIGHT: float = 176.0
    const HEADER_FIELD_GAP: float = 84.0

    ## Altura da barra de ações, ver match_hud_builder.gd::_build_actions (offset_top=-236,
    ## offset_bottom=-92 => 144 de altura).
    const ACTIONS_HEIGHT: float = 144.0
    ## Faixa reservada abaixo do campo para o hint_label (ver _layout_hud: field.end.y+58 a +118).
    const HINT_BAND_HEIGHT: float = 118.0
    ```

    (Remove `FIELD_TOP`/`FIELD_BOTTOM`.)

    2. Substitua `_field_rect()` por `play_area_rect()` público (usado por `_draw()`,
       `_layout_hud()` e por `root.gd`) e adicione o helper compartilhado de offset do rodapé:

    ```gdscript
    ## Área útil de jogo em pixels de tela, medida da HUD REAL desta tela em tempo de execução
    ## — nunca de um número de pixels escrito à mão (regra de enquadramento de Jogos/CLAUDE.md).
    ## Fonte ÚNICA deste retângulo: GameCamera.frame_to() (root.gd::_frame_camera_to) e a
    ## moldura desenhada em _draw() abaixo chamam este mesmo método — nunca duas contas
    ## separadas que podem desalinhar (era exatamente esse o bug registrado em STATE.md).
    func play_area_rect() -> Rect2:
    	var header_bottom := _hud_header_top() + HEADER_CONTENT_HEIGHT + HEADER_FIELD_GAP
    	var footer_top := size.y - _actions_bottom_offset() - ACTIONS_HEIGHT
    	var top := clampf(header_bottom, 0.0, size.y * 0.35)
    	var bottom := clampf(footer_top - HINT_BAND_HEIGHT, top + 200.0, size.y)
    	return Rect2(
    		Vector2(FIELD_MARGIN, top),
    		Vector2(maxf(200.0, size.x - FIELD_MARGIN * 2.0), maxf(200.0, bottom - top))
    	)


    ## Offset do rodapé compartilhado entre play_area_rect() (topo da faixa de ações) e
    ## _layout_hud() (posição real do botão) — uma fórmula só, nunca duplicada. A duplicação
    ## era exatamente o que deixava a moldura fora de sincronia com a HUD real.
    func _actions_bottom_offset() -> float:
    	return maxf(92.0, _safe_bottom_inset() + 48.0)
    ```

    3. Atualize `_draw()` e `_layout_hud()` para usar `play_area_rect()`:

    ```gdscript
    func _draw() -> void:
    	MatchFieldRenderer.draw(self, {
    		"size": size,
    		"field": play_area_rect(),
    	})
    ```

    ```gdscript
    func _layout_hud() -> void:
    	if not is_instance_valid(_top_bar):
    		return

    	var header_top := _hud_header_top()
    	_top_bar.offset_top = header_top + 14.0
    	_top_bar.offset_bottom = header_top + 112.0
    	_status_label.offset_top = header_top + 130.0
    	_status_label.offset_bottom = header_top + 176.0

    	var field := play_area_rect()
    	_hint_label.offset_top = field.end.y + 58.0
    	_hint_label.offset_bottom = field.end.y + 118.0

    	var bottom_offset := _actions_bottom_offset()
    	_actions.offset_bottom = -bottom_offset
    	_actions.offset_top = -bottom_offset - ACTIONS_HEIGHT
    ```

    Remova a antiga `func _field_rect() -> Rect2:` inteira (substituída por `play_area_rect()`
    acima). O método público que `root.gd` já chama (`play_area_rect()`) continua com a mesma
    assinatura — só deixa de delegar para `_field_rect()` e passa a ser a implementação real.

    Em `apps/mobile/src/ui/screens/match_hud_builder.gd`, função `_build_hint_label`: troque as
    duas linhas que usam `MatchScreen.FIELD_BOTTOM` por um offset inicial neutro — a posição
    real vem de `MatchScreen._layout_hud()` logo em seguida (chamado por `call_deferred` a
    partir de `on_pushed()`, antes do primeiro `_draw()`):

    ```gdscript
    	hint_label.offset_top = 0.0
    	hint_label.offset_bottom = 60.0
    ```

    Em `apps/mobile/src/ui/screens/match_field_renderer.gd`, troque `_draw_header_band` e
    `_draw_footer_band` para derivar o retângulo do PRÓPRIO `state["field"]` (o mesmo Rect2 que
    a GameCamera recebe) em vez de números fixos independentes:

    ```gdscript
    ## Faixa de HUD acima do campo — do topo da tela até a borda superior do campo real
    ## (state["field"], o MESMO retângulo que a GameCamera usa para enquadrar o mundo em
    ## root.gd::_frame_camera_to). Antes, este retângulo era fixo (y=28..218) e independente do
    ## campo: numa tela com safe area no topo a faixa não acompanhava o cabeçalho real e podia
    ## sobrepor o campo — o bug "moldura não coincide" registrado em STATE.md.
    static func _draw_header_band(canvas: CanvasItem, state: Dictionary) -> void:
    	var size: Vector2 = state["size"]
    	var field: Rect2 = state["field"]
    	var header := Rect2(
    		MatchScreen.PANEL_MARGIN, 28.0,
    		size.x - MatchScreen.PANEL_MARGIN * 2.0,
    		maxf(0.0, field.position.y - 28.0 - 20.0)
    	)
    	canvas.draw_rect(header, Color("0a1726", BAND_ALPHA))
    	canvas.draw_rect(Rect2(header.position, Vector2(6.0, header.size.y)), Color("2dd4bf"))
    	canvas.draw_line(
    		Vector2(header.position.x + 28.0, header.end.y - 2.0),
    		Vector2(header.end.x - 28.0, header.end.y - 2.0),
    		Color("1d3d56"),
    		2.0
    	)


    ## Faixa de HUD abaixo do campo — da borda inferior de state["field"] até perto do fim da
    ## tela. Mesma razão do header acima: nunca um número independente do campo.
    static func _draw_footer_band(canvas: CanvasItem, state: Dictionary) -> void:
    	var size: Vector2 = state["size"]
    	var field: Rect2 = state["field"]
    	var footer_top := field.end.y + 20.0
    	var footer := Rect2(
    		MatchScreen.PANEL_MARGIN, footer_top,
    		size.x - MatchScreen.PANEL_MARGIN * 2.0,
    		maxf(0.0, size.y - footer_top - 28.0)
    	)
    	canvas.draw_rect(footer, Color("081521", BAND_ALPHA))
    	canvas.draw_line(
    		Vector2(footer.position.x + 24.0, footer.position.y),
    		Vector2(footer.end.x - 24.0, footer.position.y),
    		Color("1d3d56"),
    		2.0
    	)
    ```

    (`_draw_play_area_frame`/`_draw_field_brackets`/`static func draw()` continuam iguais — só
    `_draw_header_band`/`_draw_footer_band` mudam.)

    Em `apps/mobile/tests/integration/test_match_field_renderer.gd`, adicione (mantendo os 2
    testes existentes intactos) — prova que as faixas continuam desenhando sem erro (o caminho
    de código novo que lê `field.position.y`/`field.end.y`) com o campo em posições bem
    diferentes de tela, incluindo perto do topo (safe area grande) e perto do rodapé:

    ```gdscript
    func test_draw_with_field_near_top_of_screen_does_not_error() -> void:
    	var canvas := _FakeFieldCanvas.new()
    	canvas.size = Vector2(1080, 1920)
    	canvas.state = {
    		"size": canvas.size,
    		"field": Rect2(72.0, 40.0, 936.0, 1600.0),
    	}

    	add_child_autofree(canvas)
    	canvas.queue_redraw()
    	await get_tree().process_frame

    	assert_true(true, "campo colado no topo (safe area grande) não quebra o desenho das faixas")


    func test_draw_with_field_near_bottom_of_screen_does_not_error() -> void:
    	var canvas := _FakeFieldCanvas.new()
    	canvas.size = Vector2(1080, 1920)
    	canvas.state = {
    		"size": canvas.size,
    		"field": Rect2(72.0, 260.0, 936.0, 1600.0),
    	}

    	add_child_autofree(canvas)
    	canvas.queue_redraw()
    	await get_tree().process_frame

    	assert_true(true, "campo estendido até perto do rodapé não quebra o desenho das faixas")
    ```

    Em `apps/mobile/tests/integration/test_match_screen_wiring.gd`, adicione (mantendo os 3
    testes existentes intactos) — a prova central deste task, "o retângulo que a GameCamera
    recebe é o mesmo que a moldura desenha, por construção":

    ```gdscript
    func test_play_area_rect_is_the_single_source_used_by_draw_and_root() -> void:
    	# _draw() (a moldura) e root.gd (GameCamera.frame_to) precisam chamar o MESMO método,
    	# não duas contas que podem desalinhar (era o bug registrado em STATE.md). Prova por
    	# inspeção de código, no mesmo estilo já usado por
    	# test_match_screen_has_no_leftover_toy_simulation acima.
    	var match_screen_script: GDScript = load("res://src/ui/screens/match_screen.gd")
    	var match_screen_source: String = match_screen_script.source_code
    	assert_true(match_screen_source.contains('"field": play_area_rect()'),
    		"_draw() deveria passar play_area_rect() para MatchFieldRenderer, não um retângulo separado")
    	assert_false(match_screen_source.contains("FIELD_TOP"),
    		"FIELD_TOP era o número de pixel escrito à mão que este plano removeu")
    	assert_false(match_screen_source.contains("FIELD_BOTTOM"),
    		"FIELD_BOTTOM era o número de pixel escrito à mão que este plano removeu")

    	var root_script: GDScript = load("res://src/root.gd")
    	var root_source: String = root_script.source_code
    	assert_true(root_source.contains("match_screen.play_area_rect()"),
    		"root.gd deveria enquadrar a GameCamera com o mesmo play_area_rect() que a moldura desenha")


    func test_play_area_rect_matches_pre_existing_pixel_layout_with_zero_safe_area() -> void:
    	# Em headless/editor a safe area é sempre Rect2 vazio (_hud_header_top()==0), então o
    	# topo da área útil deve bater com o valor fixo de antes deste plano (260.0) — a
    	# migração para medição real não é regressão no caso comum, só passa a acompanhar a
    	# safe area quando ela não é zero.
    	var screen: MatchScreen = add_child_autofree(MatchScreen.new())
    	screen.size = Vector2(1080, 1920)

    	var rect := screen.play_area_rect()

    	assert_almost_eq(rect.position.y, 260.0, 0.5)
    	assert_almost_eq(rect.position.x, MatchScreen.FIELD_MARGIN, 0.01)
    	assert_gt(rect.size.y, 200.0)
    	assert_lt(rect.end.y, screen.size.y)
    ```
  </action>
  <acceptance_criteria>
    - `grep -q "func play_area_rect() -> Rect2" apps/mobile/src/ui/screens/match_screen.gd`
    - `! grep -q "FIELD_TOP" apps/mobile/src/ui/screens/match_screen.gd`
    - `! grep -rq "FIELD_BOTTOM" apps/mobile/src/ui/screens/`
    - `grep -q '"field": play_area_rect()' apps/mobile/src/ui/screens/match_screen.gd`
    - `grep -q 'field.position.y' apps/mobile/src/ui/screens/match_field_renderer.gd`
    - `grep -q 'field.end.y' apps/mobile/src/ui/screens/match_field_renderer.gd`
    - `grep -q "test_play_area_rect_is_the_single_source_used_by_draw_and_root" apps/mobile/tests/integration/test_match_screen_wiring.gd`
    - `./tools/ci/test-client.sh` sai com código 0
  </acceptance_criteria>
  <verify>
    <automated>grep -q "func play_area_rect() -> Rect2" apps/mobile/src/ui/screens/match_screen.gd && ! grep -q "FIELD_TOP" apps/mobile/src/ui/screens/match_screen.gd && ! grep -rq "FIELD_BOTTOM" apps/mobile/src/ui/screens/ && ./tools/ci/test-client.sh</automated>
  </verify>
  <done>MatchScreen.play_area_rect() é a única fonte da área útil (nenhum pixel escrito à mão), usada por _draw() e por root.gd; as faixas de header/footer de MatchFieldRenderer são derivadas do próprio retângulo do campo; o teste de inspeção de código prova que _draw() e root.gd chamam o mesmo método; test-client.sh continua verde.</done>
</task>

<task type="auto">
  <name>Task 3: Gates verdes de verdade e fechamento de MOV-06 em REQUIREMENTS/ROADMAP/STATE</name>
  <files>.planning/REQUIREMENTS.md, .planning/ROADMAP.md, .planning/STATE.md</files>
  <read_first>
    - .planning/REQUIREMENTS.md, seção "## Movimento e controle (MOV)", linha MOV-06 (hoje `[ ]`, com a nota explicando a dependência da Fase 3)
    - .planning/ROADMAP.md, linha da Fase 2 (`- [ ] **Phase 2: Core Movement** — ... MOV-06 com zoom ainda estático, FPS Mid/Low e teste de sensação pendentes`)
    - .planning/STATE.md, seção "Blockers/Concerns" — as duas linhas `[Phase 2] MOV-06 aguarda a Fase 3...` e `[Phase 2] A moldura de campo da MatchScreen não coincide...`
    - .planning/phases/02-core-movement/02-VERIFICATION.md (confirma que os 6 critérios de sucesso oficiais do ROADMAP já estavam CONFIRMADOS antes deste plano — só MOV-06 era o gap de código; FPS Mid/Low e teste de sensação são pendências de aparelho/gente, não deste plano)
  </read_first>
  <behavior>
    - Rodar as 3 checagens de CI de verdade e colar a saída real no SUMMARY.md — nunca resumir de memória
    - REQUIREMENTS.md marca `[x] MOV-06` só se as duas tasks anteriores estiverem verdes (não antes)
    - ROADMAP.md e STATE.md continuam SEM marcar a Fase 2 inteira como fechada — FPS Mid/Low e o teste de sensação de 3 pessoas continuam pendentes de aparelho/gente, e isso não é escopo deste plano; só a nota sobre MOV-06/moldura é removida
  </behavior>
  <action>
    1. Rode, nesta ordem, e cole a saída real de cada um no `SUMMARY.md` deste plano:

       ```bash
       ./tools/ci/validate-repo.sh
       ./tools/ci/lint.sh
       ./tools/ci/test-client.sh
       ```

       Se qualquer um falhar, conserte antes de continuar — não existe "gap fechado" com CI
       vermelho (CLAUDE.md §3).

    2. Em `.planning/REQUIREMENTS.md`, troque a linha MOV-06:

       ```
       - [x] MOV-06 — Câmera com follow, lookahead e zoom dinâmico — zoom interpola CameraBalance.zoom_min/zoom_max pela % de Claim real (TerritoryGrid.claim_percent), testado em test_game_camera.gd (Plano 02-08)
       ```

    3. Em `.planning/ROADMAP.md`, na linha da Fase 2 na lista de fases, remova a parte
       "MOV-06 com zoom ainda estático" da observação entre parênteses, mantendo o resto
       (FPS Mid/Low e teste de sensação continuam pendentes, então a fase continua `[ ]`):

       ```
       - [ ] **Phase 2: Core Movement** — tick fixo, Runner, três esquemas de input, câmera, FSM do jogo (re-executada 2026-09-05: 7/7 planos, composition root real, 127 testes verdes; MOV-05 atendido em aparelho, p95 17,3-17,9 ms; MOV-06 fechado no Plano 02-08 (zoom dinâmico por % de Claim); **não fecha** — FPS Mid/Low e teste de sensação de 3 pessoas pendentes de aparelho/gente)
       ```

    4. Em `.planning/STATE.md`, seção "Blockers/Concerns":
       - Remova a linha `[Phase 2] MOV-06 aguarda a Fase 3, não é lacuna de execução: ...` (o
         gap foi fechado — a Fase 3 já existe e o Plano 02-08 ligou os dois).
       - Remova a linha `[Phase 2] A moldura de campo da MatchScreen não coincide com onde os
         RunnerViews aparecem ... — precisa de dono antes de a Fase 3 desenhar território.`
       - Mantenha as linhas de FPS Mid/Low e teste de sensação — continuam pendentes.
       - Adicione uma entrada em "Decisions" (mesmo estilo `[Phase 02-08]: ...` das entradas
         existentes) registrando: a direção do zoom (mais Claim, câmera mais aberta), o padrão
         de wiring (root.gd liga GameCamera.set_claim_source à TerritoryGrid real, nunca
         MatchDirector conhecendo a câmera), e a consolidação de `play_area_rect()` como fonte
         única entre a moldura desenhada e o enquadramento da câmera.
  </action>
  <acceptance_criteria>
    - `grep -q "\[x\] MOV-06" .planning/REQUIREMENTS.md`
    - `! grep -q "zoom ainda estático" .planning/ROADMAP.md`
    - `! grep -q "MOV-06 aguarda a Fase 3" .planning/STATE.md`
    - `! grep -q "A moldura de campo da .MatchScreen. não coincide" .planning/STATE.md`
    - `./tools/ci/validate-repo.sh` sai com código 0
    - `./tools/ci/lint.sh` sai com código 0
    - `./tools/ci/test-client.sh` sai com código 0
  </acceptance_criteria>
  <verify>
    <automated>grep -q "\[x\] MOV-06" .planning/REQUIREMENTS.md && ./tools/ci/validate-repo.sh && ./tools/ci/lint.sh && ./tools/ci/test-client.sh</automated>
  </verify>
  <done>MOV-06 fechado em REQUIREMENTS.md com evidência real; STATE.md não lista mais o zoom estático nem a moldura desalinhada como blockers abertos (FPS Mid/Low e teste de sensação continuam pendentes, sem fabricação); as 3 checagens de CI passam com saída real colada no SUMMARY.md.</done>
</task>

</tasks>

<verification>
- `./tools/ci/validate-repo.sh`, `./tools/ci/lint.sh` e `./tools/ci/test-client.sh` saem com código 0, com a saída real colada no SUMMARY.md
- `apps/mobile/tests/unit/test_game_camera.gd` prova, contra `CameraBalance`/`TerritoryGrid` reais (nunca literais soltos), que o zoom converge para `zoom_max` em Claim 0% e `zoom_min` em Claim 100%, e que sem fonte de Claim o comportamento de antes (`zoom_base`) não regride
- `apps/mobile/tests/integration/test_match_screen_wiring.gd` prova, por inspeção de código, que `MatchScreen._draw()` e `root.gd::_frame_camera_to` chamam o MESMO `play_area_rect()` — nenhum retângulo duplicado
- `.planning/REQUIREMENTS.md` marca `[x] MOV-06`; `.planning/STATE.md` não lista mais o zoom estático nem a moldura desalinhada como blockers — sem fabricar o fechamento dos itens que continuam pendentes de aparelho/gente
</verification>

<success_criteria>
MOV-06 (o único requisito de código aberto da Fase 2 segundo `02-VERIFICATION.md`) está
implementado e testado: a câmera interpola `zoom_min`/`zoom_max` pela % de Claim real do
jogador, suavizado, sem regredir o comportamento das telas sem território. O débito relacionado
registrado em `STATE.md` — moldura de HUD desalinhada da área que a câmera enquadra — está
corrigido por construção, com uma única fonte medida em tempo de execução. A Fase 3 (Territory
Engine) herda uma base de câmera e HUD que já consome `TerritoryGrid` corretamente, sem
inventar uma segunda integração quando território começar a desenhar por cima da `ArenaView`.
</success_criteria>

<output>
Após completar, crie `.planning/phases/02-core-movement/02-08-camera-claim-zoom-SUMMARY.md`
seguindo o template de summary.md, colando a saída real das 3 checagens de CI da Task 3.
</output>
