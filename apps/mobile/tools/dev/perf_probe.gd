extends Node

## Mede a partida real desenhando na tela: tempo de quadro, CPU e GPU do desenho, tick da
## simulação, draw calls e memória (docs/performance/performance-budget.md).
##
## Uso, sem --fixed-fps e com --disable-vsync:
##   launch.gd -- tools/dev/perf_probe.gd <largura> <altura> <low|medium|high> [segundos]
##
## O número vale para a máquina em que rodou. Num computador serve para comparar antes e
## depois e para contar draw calls e memória; FPS de telefone só se mede no telefone.

const KEEP_MAIN_SCENE: bool = true
const DEFAULT_SEC: float = 30.0
const SKIP_SEC: float = 4.0
## Quadro que o jogador percebe como engasgo; sai no registro com o que aconteceu nele.
const SLOW_MS: float = 25.0

var _events: Array[String] = []
## A simulação é chamada daqui, cronometrada; o resto do quadro é desenho, HUD e som.
var _director: MatchDirector
var _sim_ms: float = 0.0
var _ticks: int = 0
var _sim: PackedFloat32Array = PackedFloat32Array()
var _frames: PackedFloat32Array = PackedFloat32Array()
var _gpu: PackedFloat32Array = PackedFloat32Array()
var _cpu: PackedFloat32Array = PackedFloat32Array()
var _draws: PackedFloat32Array = PackedFloat32Array()


func run(argv: PackedStringArray) -> void:
	var window := get_tree().root
	window.size = Vector2i(int(argv[0]), int(argv[1]))
	window.always_on_top = true
	seed(7)
	SceneManager.app_paused.connect(func() -> void: get_tree().paused = false)
	get_tree().paused = false
	AppSettings.set_value("quality_tier", argv[2])
	PlayerProgress.new(SaveManager).mark_tutorial_done()
	var main := get_tree().current_scene
	while main == null or main.get("progress") == null:
		await get_tree().process_frame
		main = get_tree().current_scene
	main.call("_start_match")
	var session := main.get("_session") as PlaySession
	session.director.input_router = null
	session.director.ai_scheduler.register_bot(session.director.player_runner,
			BotBrain.new(load("res://resources/config/bots/archetypes/raider.tres") as BotProfile))
	var viewport := window.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	Engine.max_fps = 0
	while session.director.time_elapsed < SKIP_SEC:
		await get_tree().process_frame
	var memory_before := Performance.get_monitor(Performance.MEMORY_STATIC)
	var until := session.director.time_elapsed + (float(argv[3]) if argv.size() > 3 else DEFAULT_SEC)
	_turn_off(OS.get_environment("PERF_OFF"), main, session)
	_watch_events(session.director)
	_director = session.director
	_director.set_physics_process(false)
	var last := Time.get_ticks_usec()
	while session.director.time_elapsed < until:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var took := float(now - last) / 1000.0
		_frames.append(took)
		if took > SLOW_MS:
			print("PERF_LENTO %.0f ms sim=%.1f ticks=%d t=%.2f mem=%.1f %s" % [took, _sim_ms, _ticks, session.director.time_elapsed,
					Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, _events])
		_events.clear()
		_sim_ms = 0.0
		_ticks = 0
		last = now
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		_draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_report(argv[2], memory_before)
	get_tree().quit(0)


func _report(preset: String, memory_before: float) -> void:
	print("PERF ", JSON.stringify({
		"preset": preset, "janela": str(get_tree().root.size), "quadros": _frames.size(),
		"quadro_ms": _spread(_frames), "gpu_ms": _spread(_gpu), "desenho_cpu_ms": _spread(_cpu),
		"tick_ms": _spread(_sim), "nos_e_objetos": [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)], "draw_calls": _spread(_draws),
		"memoria_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"memoria_cresceu_mb": snappedf((Performance.get_monitor(Performance.MEMORY_STATIC) - memory_before) / 1048576.0, 0.01),
		"video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
	}))


func _physics_process(delta: float) -> void:
	if _director == null:
		return
	var started := Time.get_ticks_usec()
	_director._physics_process(delta)
	var spent := float(Time.get_ticks_usec() - started) / 1000.0
	_sim.append(spent)
	_sim_ms += spent
	_ticks += 1


## `PERF_OFF=hud`, `palco` ou `avisos` desliga uma parte, para achar de quem é o engasgo.
func _turn_off(part: String, main: Node, session: PlaySession) -> void:
	var screen := main.get("_match_screen") as MatchScreen
	match part:
		"hud":
			screen.visible = false
			screen.process_mode = Node.PROCESS_MODE_DISABLED
		"palco":
			session.view.visible = false
			session.view.process_mode = Node.PROCESS_MODE_DISABLED
		"avisos":
			screen.hud.popups.visible = false


func _watch_events(director: MatchDirector) -> void:
	director.territory_changed.connect(func(id: int, cells: int) -> void: _events.append("captura %d:%d" % [id, cells]))
	director.runner_died.connect(func(id: int, _killer: int, _cause: int) -> void: _events.append("queda %d" % id))
	director.runner_respawned.connect(func(id: int) -> void: _events.append("volta %d" % id))
	director.runner_backwashed.connect(func(id: int) -> void: _events.append("backwash %d" % id))


func _spread(values: PackedFloat32Array) -> Dictionary:
	values.sort()
	var count := values.size()
	if count == 0:
		return {}
	return {"p50": snappedf(values[count / 2], 0.01), "p99": snappedf(values[int(count * 0.99)], 0.01), "max": snappedf(values[count - 1], 0.01)}
