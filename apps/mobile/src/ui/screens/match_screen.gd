class_name MatchScreen
extends Screen

signal restart_requested
signal match_finished(won: bool)

const FIELD_MARGIN: float = 72.0

## Margem lateral das faixas de HUD. O design system manda `lg` (24 dp) e proíbe menos que
## `md` (16 dp) em qualquer borda — os 48 unidades que estavam aqui davam 17,3 dp, no limite
## de baixo, e a captura mostrava o rótulo "RIVAIS" colado na lateral.
const PANEL_MARGIN_DP: float = 24.0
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

var _match_director: MatchDirector
var _input_router: InputRouter
var _bot_count: int = 0
var _countdown_display: float = 3.0

var _opponents_label: Label
var _time_label: Label
var _status_label: Label
var _countdown_label: Label
var _hint_label: Label
var _top_bar: HBoxContainer
var _actions: CenterContainer


func _init() -> void:
	# Nao consumir toque e propriedade da tela, nao do fato de ela ter sido empilhada:
	# a MatchScreen cobre a arena inteira e o InputRouter escuta _unhandled_input
	# (GSD 02, Plano 02-07).
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_hud()
	resized.connect(_layout_hud)
	call_deferred("_layout_hud")


func set_bot_count(count: int) -> void:
	_bot_count = clampi(count, 0, 4)
	_update_opponents_label()


func set_match_director(director: MatchDirector) -> void:
	_match_director = director


func set_input_router(router: InputRouter) -> void:
	_input_router = router


func show_backwash(runner_id: int) -> void:
	if runner_id == 0 and is_instance_valid(_status_label):
		_status_label.text = "BACKWASH  •  RASTRO REINICIADO"


func show_runner_died(victim: int, killer: int, cause: EliminationService.Cause) -> void:
	if not is_instance_valid(_status_label):
		return
	if victim == 0:
		_status_label.text = "VOCÊ FOI CORTADO" if cause == EliminationService.Cause.BREAK else "VOCÊ PERDEU TERRITÓRIO"
	else:
		_status_label.text = "RIVAL %d ELIMINADO" % victim


func show_player_won() -> void:
	if is_instance_valid(_status_label):
		_status_label.text = "VOCÊ VENCEU  •  TODOS OS RIVAIS CORTADOS"


func _process(delta: float) -> void:
	if not _match_director or not _match_director.game_state:
		return

	var current := _match_director.game_state.current_state()
	if current == GameState.Id.COUNTDOWN:
		_countdown_display = maxf(0.0, _countdown_display - delta)
		_countdown_label.visible = true
		_countdown_label.text = str(ceili(_countdown_display)) if _countdown_display > 0.0 else "VAI!"
	else:
		_countdown_display = 3.0
		_countdown_label.visible = false

	_update_all_labels()


func _draw() -> void:
	MatchFieldRenderer.draw(self, {
		"size": size,
		"field": play_area_rect(),
		"palette": palette(),
	})


func _build_hud() -> void:
	var header_top := _hud_header_top()
	var elements := MatchHudBuilder.build_hud(self, header_top, palette())
	_top_bar = elements["top_bar"]
	_opponents_label = elements["opponents_label"]
	_time_label = elements["time_label"]
	_status_label = elements["status_label"]
	_countdown_label = elements["countdown_label"]
	_hint_label = elements["hint_label"]
	_actions = elements["actions"]
	(elements["pause_button"] as Button).pressed.connect(_on_pause_pressed)
	(elements["settings_button"] as Button).pressed.connect(_on_settings_pressed)
	(elements["exit_button"] as Button).pressed.connect(_on_exit_pressed)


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


## Margem lateral das faixas de HUD em unidades da viewport. Função, e não `const`, porque
## a conversão de dp depende da viewport base do projeto, que só existe em tempo de execução.
static func panel_margin() -> float:
	return DesignUnits.to_units(PANEL_MARGIN_DP)


## Safe area do topo (notch/barra de status) em UNIDADES DA VIEWPORT — o espaço em que os
## offsets desta tela vivem. A conversão e a checagem de sanidade estão em `SafeArea`: o
## número cru do DisplayServer vem em pixels do sistema e, em desktop, descreve a área de
## trabalho, não a janela.
func _hud_header_top() -> float:
	return SafeArea.top(get_viewport())


## Safe area de baixo (barra de gestos/home indicator), em unidades da viewport.
func _safe_bottom_inset() -> float:
	return SafeArea.bottom(get_viewport())


func _on_pause_pressed() -> void:
	if not _match_director or not _match_director.game_state:
		return
	_match_director.game_state.request_transition(GameState.Id.PAUSED)

	var pause := PauseScreen.new()
	pause.resume_requested.connect(_on_pause_resume_requested)
	pause.quit_requested.connect(_on_pause_quit_requested)
	(get_parent() as ScreenStack).push(pause)


func _on_pause_resume_requested() -> void:
	_match_director.game_state.request_transition(GameState.Id.PLAYING)
	(get_parent() as ScreenStack).pop()


func _on_pause_quit_requested() -> void:
	(get_parent() as ScreenStack).pop()
	_match_director.game_state.request_transition(GameState.Id.RESULTS)

	var results := ResultsScreen.new()
	results.menu_requested.connect(_on_results_menu_requested)
	# Fase 2 não tem restart real (MTC-04 é Fase 6) — os dois botões voltam ao menu, ver BACKLOG BL-021.
	results.play_again_requested.connect(_on_results_menu_requested)
	(get_parent() as ScreenStack).push(results)


func _on_results_menu_requested() -> void:
	(get_parent() as ScreenStack).pop()
	exit_requested.emit()


func _on_settings_pressed() -> void:
	var settings := SettingsControls.new()
	if _input_router:
		settings.driver_changed.connect(_input_router.set_driver)
	settings.exit_requested.connect(func(): (get_parent() as ScreenStack).pop())
	(get_parent() as ScreenStack).push(settings)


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


func _update_all_labels() -> void:
	_update_opponents_label()
	if is_instance_valid(_time_label):
		_time_label.text = _format_time(_match_director.time_elapsed if _match_director else 0.0)
	if is_instance_valid(_hint_label):
		_hint_label.text = "DESLIZE OU USE AS SETAS PARA VIRAR"


func _update_opponents_label() -> void:
	if not is_instance_valid(_opponents_label):
		return
	var active := (_match_director.runners.size() - 1) if _match_director else _bot_count
	_opponents_label.text = "RIVAIS %d" % maxi(0, active)


func _format_time(seconds: float) -> String:
	var whole_seconds := int(seconds)
	return "%02d:%02d" % [whole_seconds / 60, whole_seconds % 60]


func _on_exit_pressed() -> void:
	exit_requested.emit()


func handle_back_button() -> bool:
	exit_requested.emit()
	return true
