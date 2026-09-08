class_name GameCamera
extends Camera2D

## Segue o Runner do jogador sobre a posição INTERPOLADA (nunca a de simulação — ADR-0014).
## Os números vêm de CameraBalance (docs/design/balance.md §11) via setup(), nunca de
## @export inventado.
##
## Zoom dinâmico (MOV-06, balance.md §11, fechado no Plano 02-08): zoom_range 0,75–1,35
## interpolado pelo % de Claim do jogador. Mais Claim, câmera mais aberta (zoom_min); Claim
## 0, mais fechada (zoom_max). A fonte de % de Claim é a TerritoryGrid real, que só existe
## depois de MatchDirector.setup_match() (Territory Engine, GSD 03) — sem fonte (menu, teste,
## tela antes da partida começar), o multiplicador cai para zoom_base, o comportamento de
## antes deste plano, preservado de propósito.

var target_visual: InterpolatedVisual
var arena: Arena

var _follow_smoothing: float = 8.0
var _lookahead_distance: float = 90.0
var _balance: CameraBalance

## Fonte de % de Claim para o zoom dinâmico. presentation/ pode ler territory/ (só a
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


## Define a grade e o Runner cuja % de Claim dirige o zoom dinâmico. Chamado pelo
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
## LINEAR pela % de Claim do jogador, sempre lida da TerritoryGrid real via claim_percent()
## — nunca um literal. Claim 0% -> zoom_max (mais fechada); Claim 100% -> zoom_min (mais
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
