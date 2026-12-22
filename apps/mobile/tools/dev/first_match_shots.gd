extends Node

## Abre o jogo como quem acabou de instalar e joga a primeira partida com o DEDO: toques e
## arrastes sintéticos entram pela janela e passam pelo InputRouter, como num aparelho.
## Fotografa cada dica 0,5 s depois de ela aparecer.
##
## Uso: launch.gd -- tools/dev/first_match_shots.gd <prefixo> <largura> <altura>
## Rode com um HOME vazio: com save, o jogo abre no menu.

const KEEP_MAIN_SCENE: bool = true
const LIMIT_SEC: float = 60.0
const SETTLE_FRAMES: int = 15

var _prefix: String
var _director: MatchDirector
var _tutorial: TutorialDirector
var _hint: String = ""
var _shots: int = 0
var _finger: Vector2


func run(argv: PackedStringArray) -> void:
	_prefix = argv[0]
	seed(7)
	# O jogo pausa sem foco; em capturas paralelas só uma janela tem foco de cada vez.
	SceneManager.app_paused.connect(func() -> void: get_tree().paused = false)
	get_tree().paused = false
	get_tree().root.size = Vector2i(int(argv[1]), int(argv[2]))
	var locale := OS.get_environment("VOLTA_LOCALE")
	if not locale.is_empty():
		LocaleManager.set_locale(locale)
	while _tutorial == null:
		await get_tree().process_frame
		_tutorial = _search(get_tree().root) as TutorialDirector
	_director = _tutorial._director
	_tutorial.hint_changed.connect(_on_hint)
	_on_hint(_tutorial._last_key)
	await _play()
	print("PLAYTEST_DONE dicas=", _shots, " capturas=", _director.score_service.state_of(0).seals)
	get_tree().quit(0)


## Demora a tocar, sai, anda, volta: o que uma pessoa faz lendo cada dica.
func _play() -> void:
	while _director.game_state.current_state() != GameState.Id.PLAYING:
		await get_tree().process_frame
	for frame in range(60):
		await get_tree().process_frame
	for turn in [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]:
		await _swipe(turn)
		await _seconds(0.3)
		print("PLAYTEST_TURN t=%.1f pediu %s foi %s" % [_director.time_elapsed, turn, _director.player_runner.state.direction.snappedf(0.1)])
		await _seconds(1.3 if turn != Vector2.UP else 0.8)
	_director.input_router = null
	_director.ai_scheduler.register_bot(_director.player_runner,
			BotBrain.new(load("res://resources/config/bots/archetypes/raider.tres") as BotProfile))
	while _director.time_elapsed < LIMIT_SEC and _shots < 4:
		await get_tree().process_frame


func _swipe(direction: Vector2) -> void:
	var size := Vector2(get_tree().root.size)
	_finger = size * Vector2(0.5, 0.75)
	var touch := InputEventScreenTouch.new()
	touch.position = _finger
	touch.pressed = true
	Input.parse_input_event(touch)
	for step in range(6):
		var drag := InputEventScreenDrag.new()
		drag.relative = direction * size.x * 0.04
		_finger += drag.relative
		drag.position = _finger
		Input.parse_input_event(drag)
		await get_tree().process_frame
	var release := InputEventScreenTouch.new()
	release.position = _finger
	Input.parse_input_event(release)


func _on_hint(key: String) -> void:
	_hint = key
	print("PLAYTEST_HINT t=%.1f %s" % [_director.time_elapsed, key if not key.is_empty() else "-"])
	if key.is_empty():
		return
	for frame in range(SETTLE_FRAMES):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_shots += 1
	get_tree().root.get_texture().get_image().save_png("%s_%d_%s.png" % [_prefix, _shots, key])


func _seconds(amount: float) -> void:
	var until := _director.time_elapsed + amount
	while _director.time_elapsed < until:
		await get_tree().process_frame


func _search(from: Node) -> Node:
	if from is TutorialDirector:
		return from
	for child in from.get_children():
		var found := _search(child)
		if found:
			return found
	return null
