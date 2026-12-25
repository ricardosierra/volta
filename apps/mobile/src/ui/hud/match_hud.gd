class_name MatchHud
extends Control

## A HUD da partida (docs/ui/hud.md): lê o MatchDirector e distribui para a faixa do topo, os
## textos efêmeros e o desenho por cima do campo. Não decide regra nem escreve na simulação.
##
## `projector` é a função que leva um ponto da simulação à tela; quem a fornece é o palco 3D,
## pelo composition root, para a UI não conhecer a câmera.

signal pause_pressed
## A barra mudou de altura: tamanho da tela ou recorte da câmera frontal.
signal arranged

const SLOW_REFRESH_SEC: float = 0.12
const TREND_HOLD_SEC: float = 1.6
const THREAT_RANGE_CELLS: float = 13.0
## O risco fica acima do corpo: a folga acompanha o tamanho dele na tela, em qualquer proporção.
const RISK_LIFT_CELLS: float = 2.4
const RISK_LIFT_DP: float = 16.0
const PROJECTION_HEIGHT: float = 1.0
## Halo em volta do alvo da dica: cobre o Claim inicial com folga.
const GUIDE_CELLS: float = 6.0

var popups: HudPopups
var top_bar: HudTopBar
## Quem ensina na primeira partida; nulo nas demais.
var guide: TutorialDirector

var _palette: ThemePalette
var _overlay: HudOverlay
var _countdown: Label
var _hint: Label
var _director: MatchDirector
var _projector: Callable
var _input: InputRouter
var _elapsed: float = 0.0
var _slow: float = 0.0
var _rank: int = 0
var _trend: int = 0
var _trend_left: float = 0.0
var _threats: Array[Dictionary] = []
var _count_shown: String = ""


func setup(palette: ThemePalette, tabular: Font, display_font: Font) -> void:
	_palette = palette
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay = HudOverlay.new()
	_overlay.setup(palette, tabular)
	add_child(_overlay)
	top_bar = HudTopBar.new()
	add_child(top_bar)
	top_bar.setup(palette, tabular)
	top_bar.pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	popups = HudPopups.new()
	add_child(popups)
	popups.setup(palette, display_font)
	_build_countdown(display_font)
	_build_hint()
	resized.connect(_arrange)
	_arrange()


func bind(director: MatchDirector, projector: Callable, input: InputRouter = null) -> void:
	_director = director
	_projector = projector
	_input = input
	_rank = 0


func _arrange() -> void:
	var inset := SafeArea.top(get_viewport()) if is_inside_tree() else 0.0
	top_bar.arrange(size.x, inset)
	for layer in [_overlay, popups]:
		(layer as Control).size = size
	_countdown.position = Vector2(0.0, size.y * 0.24)
	_countdown.size = Vector2(size.x, DesignUnits.to_units(110.0))
	_countdown.pivot_offset = _countdown.size * 0.5
	var side := DesignUnits.to_units(28.0)
	# Deitado não há altura sobrando: a dica encosta na barra para não cair sobre o corpo.
	var wide := size.x > size.y
	_hint.position = Vector2(side, top_bar.extent() + DesignUnits.to_units(4.0) if wide else size.y * 0.30)
	_hint.size = Vector2(size.x - side * 2.0, DesignUnits.to_units(40.0 if wide else 64.0))
	arranged.emit()


func _process(delta: float) -> void:
	if _director == null or _director.player_runner == null or _director.grid == null:
		return
	_elapsed += delta
	_slow -= delta
	if _slow <= 0.0:
		_slow = SLOW_REFRESH_SEC
		_refresh_rank()
		top_bar.set_shares(_shares(), _director.domination_target)
		_threats = _find_threats()
	_trend_left = maxf(0.0, _trend_left - delta)
	_refresh_bar()
	_refresh_countdown()
	_overlay.refresh(_overlay_state())


func _refresh_bar() -> void:
	var player := _director.player_runner.state.id
	top_bar.set_claim(_director.grid.claim_percent(player))
	top_bar.set_rank(_rank, _director.runners.size(), _trend if _trend_left > 0.0 else 0)
	var limited := _director.time_limit_sec > 0.0
	var shown := _director.time_limit_sec - _director.time_elapsed if limited else _director.time_elapsed
	var pulse := 0.5 + 0.5 * sin(_elapsed * 8.0)
	top_bar.set_time(shown, _director.is_final_push, pulse)


func _refresh_rank() -> void:
	var player := _director.player_runner.state.id
	var mine := _director.grid.claim_cells(player)
	var rank := 1
	for runner in _director.runners:
		if runner.state.id != player and _director.grid.claim_cells(runner.state.id) > mine:
			rank += 1
	if _rank != 0 and rank != _rank:
		_trend = 1 if rank < _rank else -1
		_trend_left = TREND_HOLD_SEC
	_rank = rank


## O campo dividido entre todos, o jogador primeiro e os rivais em ordem fixa.
func _shares() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var player := _director.player_runner
	for runner in [player] + _director.runners.filter(func(r: Runner) -> bool: return r != player):
		var id: int = runner.state.id
		out.append({"color": _palette.player_color(id), "fraction": _director.grid.claim_percent(id)})
	return out


func _refresh_countdown() -> void:
	var left := _director.game_state.countdown_left()
	var text := str(ceili(left)) if left > 0.0 else ""
	if text == _count_shown:
		return
	if text.is_empty() and not _count_shown.is_empty():
		text = "" if is_instance_valid(guide) else tr("match_contagem_vai")
		_count_shown = ""
		_pop_countdown(text, true)
		return
	_count_shown = text
	_pop_countdown(text, false)


func _pop_countdown(text: String, last: bool) -> void:
	_countdown.text = text
	_countdown.visible = not text.is_empty()
	_countdown.modulate.a = 1.0
	_countdown.scale = Vector2.ONE * 1.5
	var tween := create_tween()
	tween.tween_property(_countdown, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if last:
		tween.tween_property(_countdown, "modulate:a", 0.0, 0.28).set_delay(0.25)


func _overlay_state() -> Dictionary:
	var runner := _director.player_runner
	var id := runner.state.id
	var dead := runner.state.fsm_state == RunnerState.State.ELIMINATED
	var state := {
		"dead": dead, "threats": _threats, "top_inset": top_bar.extent(),
		"bottom_inset": SafeArea.bottom(get_viewport()),
	}
	if not dead:
		_add_risk(state, runner)
		_add_power(state, id)
	if is_instance_valid(guide):
		_add_guide(state)
	var stick := _input.driver as JoystickDriver if is_instance_valid(_input) else null
	if stick and stick.is_touching:
		state["stick"] = {"center": stick.center_pos, "knob": stick.current_pos, "radius": stick.radius}
	return state


func _add_guide(state: Dictionary) -> void:
	state["clock"] = _elapsed
	state["gesture"] = guide.wants_gesture() and _countdown.text.is_empty()
	var target := guide.guide_target()
	if target == TutorialDirector.NOWHERE:
		return
	var at: Vector2 = _projector.call(target, 0.0)
	var free := Rect2(Vector2(0.0, top_bar.extent()), size - Vector2(0.0, top_bar.extent()))
	var edge: Vector2 = _projector.call(target + Vector2(GUIDE_CELLS * _director.grid.grid_space().cell_size, 0.0), 0.0)
	state["guide"] = {
		"at": at, "on_screen": at.x >= 0.0 and free.has_point(at), "radius": absf(edge.x - at.x),
		"dir": _director.player_runner.state.position.direction_to(target),
	}


func _add_risk(state: Dictionary, runner: Runner) -> void:
	var id := runner.state.id
	var surge := _director.surge_service.level_at(id, _director.time_elapsed)
	var tracker := _director.arc_tracker_for(id)
	var drawing := tracker != null and tracker.length() > 0
	if not drawing and surge <= 0:
		return
	var lift := Vector2(0.0, RISK_LIFT_CELLS * _director.grid.grid_space().cell_size)
	var at: Vector2 = _projector.call(runner.state.position - lift, PROJECTION_HEIGHT)
	if at.x < 0.0:
		return
	state["risk_at"] = at - Vector2(0.0, DesignUnits.to_units(RISK_LIFT_DP))
	state["surge"] = surge
	state["surge_max"] = _director.surge_service.balance.surge_max_level
	if drawing:
		var balance := _director.score_service.balance
		var risk := _director.score_service.risk_for(tracker.length())
		state["risk"] = "×%s" % LocaleFormat.decimal(risk, 1)
		state["risk_heat"] = clampf((risk - 1.0) / balance.risk_cap, 0.0, 1.0)


func _add_power(state: Dictionary, id: int) -> void:
	if _director.power_up_service == null:
		return
	var effect: PowerUpEffect = _director.power_up_service.active_effects.get(id)
	if effect == null:
		return
	state["power_glyph"] = VGlyph.for_power_up(effect.id)
	state["power_left"] = 1.0 - effect.elapsed / effect.duration if effect.duration > 0.0 else 1.0


## Rivais fora da tela que chegaram perto do Arc do jogador (docs/ui/hud.md, "Seta de ameaça").
func _find_threats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var player := _director.player_runner
	var tracker := _director.arc_tracker_for(player.state.id)
	if tracker == null or tracker.length() == 0:
		return out
	var cell := _director.grid.grid_space().cell_size
	var reach := THREAT_RANGE_CELLS * cell
	var visible_area := Rect2(Vector2(0.0, top_bar.extent()), size - Vector2(0.0, top_bar.extent()))
	for runner in _director.runners:
		if runner == player or runner.state.fsm_state == RunnerState.State.ELIMINATED:
			continue
		var point := _director.grid.nearest_arc_point(player.state.id, runner.state.position, reach)
		if point.x < 0.0:
			continue
		var on_screen: Vector2 = _projector.call(runner.state.position, PROJECTION_HEIGHT)
		if on_screen.x >= 0.0 and visible_area.has_point(on_screen):
			continue
		out.append({
			"dir": player.state.position.direction_to(runner.state.position),
			"color": _palette.player_color(runner.state.id),
			"near": 1.0 - clampf(point.distance_to(runner.state.position) / reach, 0.0, 1.0),
		})
	return out


## Dica do tutorial: metade de cima, longe do polegar. Texto vazio esconde.
func show_hint(text: String) -> void:
	var tween := create_tween()
	if text.is_empty():
		tween.tween_property(_hint, "modulate:a", 0.0, 0.2)
		return
	_countdown.visible = false
	_countdown.text = ""
	_hint.text = text
	tween.tween_property(_hint, "modulate:a", 1.0, 0.15)


func _build_hint() -> void:
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", DesignUnits.to_int_units(24.0))
	_hint.add_theme_color_override("font_color", _palette.text_main)
	_hint.add_theme_color_override("font_outline_color", _palette.background)
	_hint.add_theme_constant_override("outline_size", DesignUnits.to_int_units(5.0))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.modulate.a = 0.0
	add_child(_hint)


func _build_countdown(font: Font) -> void:
	_countdown = Label.new()
	_countdown.add_theme_font_override("font", font)
	_countdown.add_theme_font_size_override("font_size", DesignUnits.to_int_units(84.0))
	_countdown.add_theme_color_override("font_color", _palette.text_main)
	_countdown.add_theme_color_override("font_outline_color", _palette.background)
	_countdown.add_theme_constant_override("outline_size", DesignUnits.to_int_units(6.0))
	_countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown.visible = false
	add_child(_countdown)
