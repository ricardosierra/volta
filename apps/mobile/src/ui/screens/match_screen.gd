class_name MatchScreen
extends Screen

## A tela da partida: monta a HUD, abre a pausa e devolve ao composition root os pedidos de
## reiniciar e sair. A partida em si é o palco 3D atrás dela, que ocupa a tela inteira.

signal restart_requested
signal tutorial_completed

var hud: MatchHud

var _session: PlaySession
var _announcer: MatchAnnouncer
var _tutorial: TutorialDirector


func _init() -> void:
	# Não consumir toque é propriedade da tela, não do fato de ela ter sido empilhada: ela
	# cobre a arena inteira e o InputRouter escuta _unhandled_input (GSD 02, Plano 02-07).
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = MatchHud.new()
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.setup(palette(), tabular_font(), display_font())
	hud.pause_pressed.connect(open_pause)
	hud.arranged.connect(_frame_camera)


## Liga a HUD a uma partida. Chamado de novo quando o jogador reinicia.
func bind(session: PlaySession) -> void:
	_session = session
	var projector := func(point: Vector2, height: float) -> Vector2: return session.view.to_screen(point, height)
	hud.bind(session.director, projector, session.input_router)
	if is_instance_valid(_announcer):
		_announcer.queue_free()
	if is_instance_valid(_tutorial):
		_tutorial.queue_free()
		hud.show_hint("")
	_announcer = MatchAnnouncer.new()
	add_child(_announcer)
	_announcer.setup(session.director, hud, palette(), projector)
	_frame_camera()


## A câmera enquadra o que a barra deixa livre. Refeito a cada arranjo da HUD: ao ligar a
## partida o Android ainda não informou o recorte da tela, e a altura saía menor que a real.
func _frame_camera() -> void:
	if is_instance_valid(_session) and size.y > 0.0:
		_session.view.camera.set_hud_insets(hud.top_bar.extent() / size.y, 0.0)


## Liga as dicas da primeira partida (docs/design/onboarding.md).
func teach() -> void:
	_tutorial = TutorialDirector.new()
	add_child(_tutorial)
	_tutorial.hint_changed.connect(func(key: String) -> void: hud.show_hint("" if key.is_empty() else tr(key)))
	hud.guide = _tutorial
	_tutorial.completed.connect(func() -> void: tutorial_completed.emit())
	_tutorial.setup(_session.director, TutorialDirector.default_steps(PlayerPreferences.control_scheme()))


func open_pause() -> void:
	if not is_instance_valid(_session) or not get_parent() is ScreenStack:
		return
	var state := _session.director.game_state
	if state.current_state() != GameState.Id.PLAYING:
		return
	state.request_transition(GameState.Id.PAUSED)
	var pause := PauseScreen.new()
	pause.resume_requested.connect(_on_resume)
	pause.restart_requested.connect(func() -> void:
		_close_top()
		restart_requested.emit())
	pause.settings_requested.connect(_open_settings)
	pause.quit_requested.connect(func() -> void:
		_close_top()
		exit_requested.emit())
	(get_parent() as ScreenStack).push(pause)


func _on_resume() -> void:
	_close_top()
	_session.director.game_state.request_transition(GameState.Id.PLAYING)


func _open_settings() -> void:
	var settings := SettingsScreen.new()
	settings.exit_requested.connect(func() -> void:
		_close_top()
		_session.apply_settings()
		_session.input_router.apply_saved_scheme())
	(get_parent() as ScreenStack).push(settings)


func _close_top() -> void:
	(get_parent() as ScreenStack).pop()


## Voltar durante a partida pausa; não joga fora o que o jogador fez.
func handle_back_button() -> bool:
	open_pause()
	return true


func _notification(what: int) -> void:
	# Ligação, troca de app: a partida espera (docs/mobile/android.md).
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if OS.has_feature("mobile"):
			open_pause()
