extends Control

var screen_stack: ScreenStack
var _match_director: MatchDirector
var _runner_view_spawner: RunnerViewSpawner
var _input_router: InputRouter
var _game_camera: GameCamera
var _arena_view: ArenaView
var _territory_view: TerritoryView
var _config: ConfigService
var _theme: ThemeService
var _server_main: ServerMain
var _arena_3d_view: Arena3DView

func _ready() -> void:
	if "--server" in OS.get_cmdline_args():
		_server_main = ServerMain.new()
		add_child(_server_main)
		return
	# Mesma razao do ScreenStack: o composition root nao e um widget. Sem isso ele
	# consome o toque antes de virar unhandled_input (GSD 02, Plano 02-07).
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var ui_layer := CanvasLayer.new()
	add_child(ui_layer)

	_config = Bootstrap.registry.resolve("config") as ConfigService
	_theme = Bootstrap.registry.resolve("theme") as ThemeService

	screen_stack = ScreenStack.new()
	# Antes de qualquer push: a paleta precisa estar na pilha antes da primeira tela.
	screen_stack.theme_service = _theme
	ui_layer.add_child(screen_stack)
	screen_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var splash := SplashScreen.new()
	splash.finished.connect(_show_main_menu)
	screen_stack.push(splash)

func _show_main_menu() -> void:
	var menu := MainMenuScreen.new()
	menu.play_requested.connect(_start_match)
	screen_stack.replace_root(menu)

func _start_match() -> void:
	if is_instance_valid(_match_director):
		return

	var match_screen := MatchScreen.new()
	match_screen.exit_requested.connect(_return_to_menu)
	screen_stack.push(match_screen)

	var arena_definition := load("res://resources/arenas/open_field.tres") as ArenaDefinition

	_input_router = InputRouter.new()
	add_child(_input_router)

	_match_director = MatchDirector.new()
	add_child(_match_director)
	_match_director.configure(_config, arena_definition, _input_router)

	_build_presentation()

	var config := Resource.new()
	config.set_meta("bot_count", 3)
	var rules := load("res://resources/config/modes/classic.tres") as MatchRules
	if rules:
		config.set_meta("time_limit_sec", rules.time_limit_sec)
		config.set_meta("domination_target", rules.domination_target)
		config.set_meta("powerups_enabled", rules.powerups_enabled)
		config.set_meta("respawn_enabled", rules.player_respawn)
		config.set_meta("respawn_delay", rules.respawn_delay_sec)
	_match_director.setup_match(config)

	_wire_match_presentation(match_screen)


## Liga a apresentação (TerritoryView, GameCamera, MatchScreen) à partida real criada por
## setup_match() -- só pode rodar depois que a grade e os Runners existem. Extraído de
## _start_match() por tamanho de função (Regra 9 do CLAUDE.md, Plano 02-08); mesma ordem e
## mesmos valores, nenhum comportamento mudou.
func _wire_match_presentation(match_screen: MatchScreen) -> void:
	# A grade so existe depois de setup_match(); e' o composition root que liga os dois
	# lados, a simulacao nao conhece quem desenha.
	_territory_view.setup(_match_director.grid, _match_director.arena.limits, _palette())
	_arena_3d_view.setup(_match_director, _palette())
	_match_director.territory_changed.connect(func(_id: int, _n: int) -> void:
		_territory_view.refresh())
	_match_director.runner_backwashed.connect(match_screen.show_backwash)
	_match_director.runner_died.connect(match_screen.show_runner_died)
	_match_director.player_won.connect(match_screen.show_player_won)
	_match_director.match_ended.connect(_on_match_ended)
	match_screen.set_bot_count(3)

	# Zoom dinamico (MOV-06, balance.md §11): a GameCamera le a % de Claim do jogador na
	# grade real, nunca um numero fixo. gameplay/ nao conhece a camera (Regra 5) -- e' o
	# composition root que liga os dois, do mesmo jeito que a TerritoryView acima.
	_game_camera.set_claim_source(_match_director.grid, _match_director.player_runner.state.id)

	for view in _runner_view_spawner.get_children():
		if view.runner == _match_director.player_runner:
			_game_camera.target_visual = view
			break

	match_screen.set_match_director(_match_director)
	match_screen.set_input_router(_input_router)

	# A camera enquadra a faixa util medida da HUD real, nao a viewport inteira, e
	# reenquadra sozinha se a tela mudar de tamanho (rotacao, split screen).
	_frame_camera_to(match_screen)
	match_screen.resized.connect(func() -> void: _frame_camera_to(match_screen))


## Monta a camada de apresentacao da partida na ordem em que ela precisa existir: chao,
## depois os Runners (que o spawner cria por sinal), depois a camera que os segue.
func _build_presentation() -> void:
	# Antes do spawner: a ArenaView e o chao sob os Runners (z_index -100).
	_arena_view = ArenaView.new()
	add_child(_arena_view)
	_arena_view.setup(_match_director.arena, _palette())

	# Entre o chao e os Runners: o territorio capturado, em 1 draw call.
	_territory_view = TerritoryView.new()
	add_child(_territory_view)

	_arena_3d_view = Arena3DView.new()
	add_child(_arena_3d_view)
	# O modo 3D assume a apresentação da partida; os nós 2D continuam disponíveis para
	# comparação/debug, mas não cobrem o palco 3D.
	_arena_view.visible = false
	_territory_view.visible = false

	_runner_view_spawner = RunnerViewSpawner.new()
	# Os Runners 2D seguem existindo (a GameCamera segue o do jogador), mas escondidos:
	# no palco 3D eles apareciam duplicados por cima dos pods, em outra escala.
	var hidden_2d := Node2D.new()
	hidden_2d.visible = false
	add_child(hidden_2d)
	hidden_2d.add_child(_runner_view_spawner)
	# O Runner, o Arc que ele desenha, o territorio que ele fecha e a moldura da HUD sao a
	# MESMA cor -- a do papel player.N. Cada um tinha a sua antes, e o jogador aparecia em
	# quatro tons diferentes na mesma tela.
	_runner_view_spawner.set_palette(_palette())
	_runner_view_spawner.watch(_match_director)

	_game_camera = GameCamera.new()
	add_child(_game_camera)
	if _config:
		_game_camera.setup(_config.camera(), _match_director.arena)
	_game_camera.make_current()


## Os papeis de cor do tema ativo. Fora da arvore montada -- num teste que instancia o root
## sozinho -- cai no ThemePalette padrao, que tem os mesmos valores de neon.tres.
func _palette() -> ThemePalette:
	if _theme != null:
		return _theme.palette()
	return ThemePalette.new()


func _frame_camera_to(match_screen: MatchScreen) -> void:
	if is_instance_valid(_game_camera) and is_instance_valid(match_screen):
		_game_camera.frame_to(match_screen.play_area_rect())

func _return_to_menu() -> void:
	if is_instance_valid(_match_director):
		_match_director.queue_free()
		_match_director = null

	if is_instance_valid(_runner_view_spawner):
		_runner_view_spawner.get_parent().queue_free()
		_runner_view_spawner = null

	if is_instance_valid(_input_router):
		_input_router.queue_free()
		_input_router = null

	if is_instance_valid(_game_camera):
		_game_camera.queue_free()
		_game_camera = null

	if is_instance_valid(_arena_view):
		_arena_view.queue_free()
		_arena_view = null

	if is_instance_valid(_territory_view):
		_territory_view.queue_free()
		_territory_view = null

	if is_instance_valid(_arena_3d_view):
		_arena_3d_view.queue_free()
		_arena_3d_view = null

	if screen_stack and screen_stack.can_pop():
		screen_stack.pop()


func _on_match_ended(result: MatchResult) -> void:
	if not screen_stack or not is_instance_valid(_match_director):
		return

	var results := ResultsScreen.new()
	results.menu_requested.connect(_on_results_menu_requested)
	# O restart completo continua sendo tratado pelo fluxo de menu até a fase de Match Loop;
	# mesmo assim a partida encerrada precisa sempre entregar o jogador a uma tela de resultado.
	results.play_again_requested.connect(_on_results_menu_requested)
	screen_stack.push(results)
	results.show_results(result)


func _on_results_menu_requested() -> void:
	if screen_stack and screen_stack.can_pop():
		screen_stack.pop()
	_return_to_menu()
