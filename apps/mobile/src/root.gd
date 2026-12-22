extends Control

## Composition root: cria serviços, telas e sessões de partida e liga uns aos outros. Nenhuma
## regra de jogo mora aqui.
##
## Fluxo: abertura → menu (com uma partida de bots ao fundo) → partida → resultado → outra
## partida, em um toque.

const FIRST_MATCH: String = "first_match"

var screen_stack: ScreenStack
var progress: PlayerProgress
var _config: ConfigService
var _theme: ThemeService
var _server_main: ServerMain
var _session: PlaySession
var _match_screen: MatchScreen
var _mode_id: String = "classic"
var _audio: MatchAudio
var _menu: MainMenuScreen


func _ready() -> void:
	if "--server" in OS.get_cmdline_args():
		_server_main = ServerMain.new()
		add_child(_server_main)
		return
	# Mesma razão do ScreenStack: o composition root não é um widget. Sem isso ele consome o
	# toque antes de virar unhandled_input (GSD 02, Plano 02-07).
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	CanvasFit.apply(get_window())
	get_window().size_changed.connect(func() -> void: CanvasFit.apply(get_window()))
	_config = Bootstrap.registry.resolve("config") as ConfigService
	_theme = Bootstrap.registry.resolve("theme") as ThemeService
	if _theme:
		_theme.load_theme(PlayerPreferences.theme_id())
	progress = PlayerProgress.new(SaveManager)
	_mode_id = progress.last_mode()
	_audio = MatchAudio.new()
	add_child(_audio)

	var ui_layer := CanvasLayer.new()
	add_child(ui_layer)
	screen_stack = ScreenStack.new()
	# Antes de qualquer push: a paleta precisa estar na pilha antes da primeira tela.
	screen_stack.theme_service = _theme
	ui_layer.add_child(screen_stack)
	screen_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	SceneManager.app_resumed.connect(_keep_paused)

	var splash := SplashScreen.new()
	# core-loop.md: na primeira vez o jogo abre direto numa partida fácil, sem menu.
	splash.finished.connect(_show_main_menu if progress.tutorial_done() else _start_first_match)
	screen_stack.push(splash)


## O SceneManager também recebe o Voltar do Android e fecha o app quando a cena não responde.
## Quem trata é a ScreenStack, pela mesma notificação; aqui só se diz que está tratado.
func handle_back() -> bool:
	return true


## Ao recuperar o foco o SceneManager despausa a árvore sem saber que o jogador tinha pausado.
func _keep_paused() -> void:
	if is_instance_valid(_session) and _session.director.game_state.current_state() == GameState.Id.PAUSED:
		get_tree().paused = true


func _show_main_menu() -> void:
	_replace_session(PlaySession.load_rules("classic"), true)
	var menu := MainMenuScreen.new()
	menu.play_requested.connect(_start_match)
	menu.modes_requested.connect(_open_modes)
	menu.settings_requested.connect(_open_settings)
	screen_stack.replace_root(menu)
	menu.show_progress(progress, _mode_id)
	_menu = menu
	menu.resized.connect(_frame_demo)
	_frame_demo()
	_audio.enter_menu()


## A partida de fundo ocupa o que o menu deixa livre, em qualquer proporção.
func _frame_demo() -> void:
	if is_instance_valid(_menu) and is_instance_valid(_session) and _session.demo:
		var covered := _menu.covered()
		_session.view.camera.set_hud_insets(covered.x, covered.y, covered.z)


func _process(_delta: float) -> void:
	if is_instance_valid(_session) and _audio:
		_session.view.set_beat(_audio.beat())


func _open_modes() -> void:
	var modes := ModeSelectScreen.new()
	modes.mode_selected.connect(func(mode_id: String) -> void:
		_mode_id = mode_id
		progress.set_last_mode(mode_id)
		screen_stack.pop()
		if is_instance_valid(_menu):
			_menu.show_progress(progress, _mode_id))
	modes.exit_requested.connect(func() -> void: screen_stack.pop())
	screen_stack.push(modes, {"current": _mode_id, "progress": progress})


func _open_settings() -> void:
	var settings := SettingsScreen.new()
	settings.exit_requested.connect(func() -> void:
		screen_stack.pop()
		# Tema e idioma mudam a tela inteira: o menu é remontado com os valores novos.
		_show_main_menu())
	screen_stack.push(settings)


## Começa uma partida no modo escolhido, reaproveitando a tela se já houver uma.
func _start_match() -> void:
	_replace_session(PlaySession.load_rules(_mode_id), false)
	if not is_instance_valid(_match_screen):
		_match_screen = MatchScreen.new()
		_match_screen.restart_requested.connect(_start_match)
		_match_screen.exit_requested.connect(_leave_match)
		screen_stack.replace_root(_match_screen)
	_match_screen.bind(_session)
	_session.finished.connect(_on_match_finished)
	_audio.enter_match(_session)


func _start_first_match() -> void:
	_mode_id = FIRST_MATCH
	_start_match()
	_match_screen.teach()


func _replace_session(rules: MatchRules, demo: bool) -> void:
	if is_instance_valid(_session):
		_session.queue_free()
		remove_child(_session)
	_session = PlaySession.new()
	add_child(_session)
	_session.setup(_config, _palette(), rules, randi(), demo)
	if demo:
		_frame_demo()
		_session.finished.connect(func(_result: MatchResult) -> void: _replace_session.call_deferred(rules, true))


func _on_match_finished(result: MatchResult) -> void:
	var summary := progress.apply(result, _mode_id)
	if _mode_id == FIRST_MATCH:
		progress.mark_tutorial_done()
		_mode_id = progress.last_mode()
	_audio.finish_match(result)
	var results := ResultsScreen.new()
	results.play_again_requested.connect(func() -> void:
		screen_stack.pop()
		_start_match())
	results.menu_requested.connect(_leave_match)
	screen_stack.push(results)
	results.show_results(result, summary, progress)


func _leave_match() -> void:
	_match_screen = null
	if _mode_id == FIRST_MATCH:
		_mode_id = progress.last_mode()
	_show_main_menu()


## Os papéis de cor do tema ativo. Num teste que instancia o root sozinho cai no ThemePalette
## padrão, que tem os mesmos valores de neon.tres.
func _palette() -> ThemePalette:
	return _theme.palette() if _theme else ThemePalette.new()
