extends Node

## Joga o jogo de verdade, com janela, e fotografa momentos escolhidos.
##
## Abre a cena principal, entra na partida pelo botão da tela (não por atalho interno) e
## entrega o Runner do jogador a um BotBrain. Cada item da lista é um tempo de partida em
## segundos ou um acontecimento.
##
## Uso:
##   godot --path apps/mobile --fixed-fps 30 --script tools/dev/launch.gd -- \
##       tools/dev/playtest.gd <prefixo> <largura> <altura> <modo> <momento>...
##
## Momentos: `splash`, `menu`, um número (segundos de partida), `seal` (0,10 s depois de o jogador
## fechar), `seal_big` (idem, só acima de 2 % do campo), `break` (jogador elimina), `death`
## (jogador morre), `push` (Final Push), `results`, `pause`, `modes`, `settings`.
##
## `VOLTA_LOCALE`, `VOLTA_THEME` e `VOLTA_QUALITY` no ambiente escolhem idioma, tema e gráficos.
##
## Entre um momento e outro o desenho fica desligado: a partida anda mais rápido que o
## relógio. Isto é playtest AUTOMATIZADO; não substitui gente segurando o aparelho.

const KEEP_MAIN_SCENE: bool = true
const WARMUP_FRAMES: int = 12
const GIVE_UP_SEC: float = 400.0
const BIG_SEAL_FRACTION: float = 0.02

var _prefix: String
var _moments: Array[String] = []
var _director: MatchDirector
var _events: Dictionary = {}
var _brain_profile: String = "raider"


func run(argv: PackedStringArray) -> void:
	_prefix = argv[0]
	var size := Vector2i(int(argv[1]), int(argv[2]))
	var mode := argv[3]
	for index in range(4, argv.size()):
		_moments.append(argv[index])
	_resize(size)
	seed(7)
	# O jogo pausa sem foco; em capturas paralelas só uma janela tem foco de cada vez.
	SceneManager.app_paused.connect(func() -> void: get_tree().paused = false)
	get_tree().paused = false
	var locale := OS.get_environment("VOLTA_LOCALE")
	if not locale.is_empty():
		LocaleManager.set_locale(locale)
	var tier := OS.get_environment("VOLTA_QUALITY")
	if not tier.is_empty():
		AppSettings.set_value("quality_tier", tier)
	var theme_id := OS.get_environment("VOLTA_THEME")
	if not theme_id.is_empty():
		PlayerPreferences.set_theme_id(theme_id)
	# Perfil novo abre direto na primeira partida, sem menu. Rode com HOME descartável.
	PlayerProgress.new(SaveManager).mark_tutorial_done()
	while get_tree().current_scene == null:
		await get_tree().process_frame
	get_tree().reload_current_scene()
	await _frames(2)
	if _moments.has("splash"):
		await _frames(20)
		await _shoot("splash")
		_moments.erase("splash")
	await _wait_for("PlayButton")
	if _moments.has("menu"):
		await _frames(45)
		await _shoot("menu")
		_moments.erase("menu")
	if _moments.has("settings"):
		await _visit_settings()
	if _moments.is_empty():
		get_tree().quit(0)
		return
	await _select_mode(mode)
	_press("PlayButton")
	await _find_director()
	_hand_over_to_bot()
	Engine.max_fps = 0
	await _collect()
	get_tree().quit(0)


func _resize(size: Vector2i) -> void:
	var window := get_tree().root
	# Com barra de título o macOS encolhe a janela até caber no monitor; a loja pede 1080 × 1920.
	window.borderless = true
	DisplayServer.window_set_size(size)
	window.size = size
	window.always_on_top = true
	window.position = Vector2i(60 + 170 * int(OS.get_environment("VOLTA_SLOT")), 40)


func _select_mode(mode: String) -> void:
	_press("ModeButton")
	await _frames(3)
	if _moments.has("modes"):
		await _frames(10)
		await _shoot("modes")
		_moments.erase("modes")
	_press("Mode_%s" % mode)
	await _frames(3)


## Fotografa a tela de configurações aberta pelo menu.
func _visit_settings() -> void:
	_press("SettingsButton")
	await _frames(12)
	await _shoot("settings")
	_moments.erase("settings")
	_press("CloseButton")
	await _frames(12)


func _collect() -> void:
	while not _moments.is_empty():
		RenderingServer.render_loop_enabled = false
		var hit := ""
		while hit.is_empty():
			await get_tree().process_frame
			if not is_instance_valid(_director) or _director.time_elapsed > GIVE_UP_SEC:
				break
			hit = _next_hit()
		RenderingServer.render_loop_enabled = true
		if hit.is_empty() or hit == "over":
			print("PLAYTEST_MISSED ", _moments)
			return
		_moments.erase(hit)
		if hit == "pause":
			_press("PauseButton")
			await _frames(20)
		if hit == "results":
			await _frames(75)
		await _shoot(hit)
		if hit == "pause":
			_press("ResumeButton")


## Os acontecimentos já vêm com o atraso que mostra o efeito no auge.
func _next_hit() -> String:
	var now := _director.time_elapsed
	if _events.has("results"):
		return "results" if _moments.has("results") else "over"
	for moment in _moments:
		if moment.is_valid_float():
			if now >= float(moment) - float(WARMUP_FRAMES) / 30.0:
				return moment
		elif moment == "pause":
			if now >= 6.0:
				return moment
		elif _events.has(moment) and now >= float(_events[moment]):
			return moment
	return ""


func _shoot(label: String) -> void:
	# Poucos quadros para as malhas e texturas chegarem à GPU depois de religar o desenho.
	await _frames(3)
	await RenderingServer.frame_post_draw
	var image := get_tree().root.get_texture().get_image()
	var path := "%s_%s.png" % [_prefix, label.replace(".", "_")]
	image.save_png(path)
	var clock := _director.time_elapsed if is_instance_valid(_director) else -1.0
	print("PLAYTEST_SHOT ", path, " t=", snappedf(clock, 0.01))


func _find_director() -> void:
	while _director == null:
		await get_tree().process_frame
		_director = _search(get_tree().root, func(node: Node) -> bool:
			return node is MatchDirector and (node as MatchDirector).input_router != null) as MatchDirector
	var player := _director.player_runner.state.id
	var field := float(_director.grid.cell_count)
	_director.territory_changed.connect(func(id: int, captured: int) -> void:
		if id != player or captured <= 0:
			return
		_note("seal", 0.0)
		if float(captured) / field >= BIG_SEAL_FRACTION:
			_note("seal_big", 0.0))
	_director.runner_died.connect(func(victim: int, killer: int, _cause: int) -> void:
		if victim == player:
			_note("death", 0.05)
		elif killer == player:
			_note("break", 0.05))
	_director.final_push_started.connect(func() -> void: _note("push", 0.5))
	_director.match_ended.connect(func(_result: MatchResult) -> void: _note("results", 0.0))


func _note(event: String, delay: float) -> void:
	if not _events.has(event):
		_events[event] = _director.time_elapsed + delay


func _hand_over_to_bot() -> void:
	var profile := load("res://resources/config/bots/archetypes/%s.tres" % _brain_profile) as BotProfile
	_director.input_router = null
	_director.ai_scheduler.register_bot(_director.player_runner, BotBrain.new(profile))


func _wait_for(node_name: String) -> void:
	while _find(node_name) == null:
		await get_tree().process_frame


func _press(node_name: String) -> void:
	var button := _find(node_name) as BaseButton
	if button == null:
		push_warning("playtest: botão '%s' não encontrado" % node_name)
		return
	button.pressed.emit()


func _find(node_name: String) -> Node:
	return _search(get_tree().root, func(node: Node) -> bool: return node.name == node_name and node is Control and (node as Control).is_visible_in_tree())


func _search(from: Node, matches: Callable) -> Node:
	var pending: Array[Node] = [from]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if matches.call(node):
			return node
		pending.append_array(node.get_children())
	return null


func _frames(count: int) -> void:
	for index in range(count):
		await get_tree().process_frame
