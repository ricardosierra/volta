class_name Arena3DView
extends Node3D

## O palco 3D da partida. Lê o MatchDirector e o apresenta; nada aqui decide regra.
##
## Cada parte tem a sua classe em `arena3d/`: TerritorySurface (campo e Claims), ArcRibbon
## (rastros), RunnerPod (corpos), MatchCamera, MatchFx (estilhaços e ondas) e ArenaSet
## (cenário). Esta classe cria as partes, liga os sinais da partida a elas e as avança.

## A partida mudou de um jeito que a HUD ou o som querem acompanhar.
signal seal_shown(runner_id: int, captured: int, at: Vector3)

const RISK_FULL_CELLS: float = 150.0
const SEAL_RING_MIN: float = 3.0
const SEAL_RING_MAX: float = 26.0
const BREAK_RING: float = 12.0
const MEGA_SEAL_FRACTION: float = 0.08
const MEDIUM_SEAL_FRACTION: float = 0.02
const SPARK_POINTS: int = 48

var camera: MatchCamera
var fx: MatchFx

var _director: MatchDirector
var _palette: ThemePalette
var _space: ArenaSpace
var _surface: TerritorySurface
var _set: ArenaSet
var _pods: Dictionary = {} # runner id -> RunnerPod
var _ribbons: Dictionary = {} # runner id -> Array[ArcRibbon]
var _power_up_visuals: PowerUpVisuals
var _arc_max_cells: float = 1200.0
var _elapsed: float = 0.0
var _heat: float = 0.0


func setup(director: MatchDirector, palette: ThemePalette = null, balance: CameraBalance = null) -> void:
	_director = director
	_palette = palette
	_space = ArenaSpace.new(director.arena.definition)
	_set = ArenaSet.new()
	add_child(_set)
	_set.setup(director.arena.definition, _space, _colors())
	_surface = TerritorySurface.new()
	add_child(_surface)
	_surface.setup(director.grid, _colors())
	fx = MatchFx.new()
	add_child(fx)
	for runner in director.runners:
		_add_runner(runner)
	_power_up_visuals = PowerUpVisuals.new()
	add_child(_power_up_visuals)
	_power_up_visuals.setup(director, _colors(), _space, _pods)
	camera = MatchCamera.new()
	add_child(camera)
	var focus_id := director.player_runner.state.id if director.player_runner else 0
	camera.setup(balance, _space, director.grid, focus_id)
	camera.follow(_pods[focus_id])
	camera.current = true
	_connect_director()


func apply_quality(tier: String) -> void:
	var config := JogosQuality.config_for(tier)
	var low: bool = JogosQuality.resolve(tier) == "low"
	_set.apply_quality(bool(config["shadows_enabled"]), not low)
	_surface.set_detail(0.0 if low else 1.0)
	fx.density = float(config["particle_density"])
	var viewport := get_viewport()
	if viewport:
		viewport.msaa_3d = int(config["msaa_3d"]) as Viewport.MSAA
		viewport.scaling_3d_scale = float(config["scaling_3d"])


func apply_accessibility(reduced_motion: bool) -> void:
	camera.shake_scale = 0.0 if reduced_motion else 1.0
	fx.softness = 0.35 if reduced_motion else 1.0


func space() -> ArenaSpace:
	return _space


func pod_of(runner_id: int) -> RunnerPod:
	return _pods.get(runner_id)


## Posição na tela de um ponto da simulação; Vector2(-1, -1) quando está atrás da câmera.
func to_screen(point: Vector2, height: float = 0.0) -> Vector2:
	var world := _space.to_world(point, height)
	if camera == null or not camera.is_inside_tree() or camera.is_position_behind(world):
		return Vector2(-1.0, -1.0)
	return camera.unproject_position(world)


func set_beat(amount: float) -> void:
	_surface.set_beat(amount)


func _connect_director() -> void:
	_director.territory_changed.connect(_on_territory_changed)
	_director.runner_died.connect(_on_runner_died)
	_director.runner_backwashed.connect(_on_runner_backwashed)
	_director.runner_respawned.connect(_on_runner_respawned)
	_director.shield_absorbed.connect(_on_shield_absorbed)
	_director.runner_spawned.connect(_add_runner)


func _add_runner(runner: Runner) -> void:
	var id := runner.state.id
	if _pods.has(id):
		return
	var pod := RunnerPod.new()
	add_child(pod)
	pod.setup(runner, _space, _colors(), runner == _director.player_runner)
	_pods[id] = pod
	var pair: Array[ArcRibbon] = []
	for index in range(2):
		var ribbon := ArcRibbon.new()
		ribbon.setup(_colors().player_color(id), _colors().warning)
		add_child(ribbon)
		pair.append(ribbon)
	_ribbons[id] = pair


func _physics_process(_delta: float) -> void:
	for pod in _pods.values():
		(pod as RunnerPod).capture()


func _process(delta: float) -> void:
	if _director == null or _surface == null:
		return
	_elapsed += delta
	_surface.advance(delta)
	_heat = lerpf(_heat, 1.0 if _director.is_final_push else 0.0, 1.0 - exp(-2.0 * delta))
	_surface.set_heat(_heat)
	fx.advance(delta)
	for runner in _director.runners:
		var id := runner.state.id
		var pod: RunnerPod = _pods.get(id)
		if pod == null:
			continue
		var effect := _director.power_up_service.active_id(id) if _director.power_up_service else ""
		pod.advance(delta, _elapsed, effect == "overdrive")
		_update_ribbons(runner, pod, delta, effect == "arc_guard")
	_power_up_visuals.refresh(_elapsed)
	camera.advance(delta)
	if camera.target:
		_set.advance(_elapsed, camera.target.position)
		_surface.set_lamp(camera.target.visual_position() / _space.cell_size, camera.target.color)


func _update_ribbons(runner: Runner, pod: RunnerPod, delta: float, guarded: bool) -> void:
	var tracker := _director.arc_tracker_for(runner.state.id)
	var length := tracker.length() if tracker else 0
	var live := _live_ribbon(runner.state.id)
	var point := pod.position + Vector3.UP * TerritorySurface.SLAB_HEIGHT * 0.2
	if length > 0 and runner.state.fsm_state == RunnerState.State.DRAWING_TRAIL:
		if live == null:
			live = _free_ribbon(runner.state.id)
			live.begin(point)
		live.extend_to(point)
		live.set_state(minf(float(length) / RISK_FULL_CELLS, 1.0), _overload(length), guarded)
	elif live != null:
		live.finish(runner.state.fsm_state != RunnerState.State.ELIMINATED)
	for ribbon in _ribbons[runner.state.id]:
		(ribbon as ArcRibbon).advance(delta, _elapsed)


func _overload(length: int) -> float:
	return clampf((float(length) / _arc_max_cells - 0.8) / 0.2, 0.0, 1.0)


func _live_ribbon(runner_id: int) -> ArcRibbon:
	for ribbon in _ribbons.get(runner_id, []):
		if (ribbon as ArcRibbon).is_active():
			return ribbon
	return null


## O par alterna: enquanto um Arc some, o próximo já pode começar (Backwash reinicia na hora).
func _free_ribbon(runner_id: int) -> ArcRibbon:
	var pair: Array = _ribbons[runner_id]
	return pair[0] if (pair[0] as ArcRibbon).is_free() else pair[1]


func _on_territory_changed(runner_id: int, captured: int) -> void:
	if captured <= 0:
		_surface.sync(Vector2(-1.0, -1.0))
		return
	var pod: RunnerPod = _pods.get(runner_id)
	if pod == null:
		return
	var at := _space.to_world(pod.runner.state.position, TerritorySurface.SLAB_HEIGHT + 0.1)
	_surface.sync(pod.runner.state.position / _space.cell_size)
	var fraction := float(captured) / maxf(1.0, _space.field_cells.x * _space.field_cells.y)
	var size := clampf(sqrt(fraction / MEGA_SEAL_FRACTION), 0.0, 1.0)
	fx.ring(at, pod.color, lerpf(SEAL_RING_MIN, SEAL_RING_MAX, size), lerpf(0.32, 0.6, size), lerpf(0.5, 1.0, size))
	fx.sparks(_perimeter(runner_id, at), pod.color, int(lerpf(6.0, SPARK_POINTS, size)))
	pod.pop(lerpf(0.12, 0.45, size))
	var live := _live_ribbon(runner_id)
	if live:
		live.finish(true)
	if camera.target == pod:
		_punch_seal(fraction, size)
	seal_shown.emit(runner_id, captured, at)


func _punch_seal(fraction: float, size: float) -> void:
	camera.punch(lerpf(0.03, 0.07, size), lerpf(0.12, 0.20, size))
	if fraction >= MEGA_SEAL_FRACTION:
		camera.shake(0.45)


## Pontos por onde o Arc passou, para as faíscas seguirem o contorno novo.
func _perimeter(runner_id: int, fallback: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for ribbon in _ribbons.get(runner_id, []):
		if (ribbon as ArcRibbon).is_active():
			out = (ribbon as ArcRibbon).points(SPARK_POINTS)
	if out.is_empty():
		out.append(fallback)
	return out


func _on_runner_died(victim: int, killer: int, _cause: EliminationService.Cause) -> void:
	var pod: RunnerPod = _pods.get(victim)
	if pod == null:
		return
	var at := _space.to_world(pod.runner.state.position, RunnerPod.HOVER)
	var live := _live_ribbon(victim)
	if live:
		fx.sparks(live.points(SPARK_POINTS), pod.color, SPARK_POINTS)
		live.finish(false)
	fx.burst(at, pod.color, 42)
	fx.ring(at, pod.color, BREAK_RING, 0.5, 1.0)
	var player_id := camera.target.runner.state.id if camera.target else -1
	if victim == player_id:
		camera.shake(1.0)
	elif killer == player_id:
		camera.punch(0.06, 0.18)
		camera.shake(0.6)


func _on_runner_backwashed(runner_id: int) -> void:
	var pod: RunnerPod = _pods.get(runner_id)
	if pod == null:
		return
	var live := _live_ribbon(runner_id)
	if live:
		live.finish(false)
	pod.pop(-0.35)
	fx.burst(pod.position + Vector3.UP, _colors().warning, 12, 7.0, 8.0)
	if camera.target == pod:
		camera.shake(0.4)


func _on_runner_respawned(runner_id: int) -> void:
	var pod: RunnerPod = _pods.get(runner_id)
	if pod == null:
		return
	pod.snap()
	fx.ring(_space.to_world(pod.runner.state.position, 0.6), pod.color, 8.0, 0.5, 0.8)
	if camera.target == pod:
		camera.follow(pod)


func _on_shield_absorbed(runner_id: int, _killer: int) -> void:
	var pod: RunnerPod = _pods.get(runner_id)
	if pod:
		fx.burst(pod.position + Vector3.UP, _colors().text_main, 24, 10.0, 9.0)
		fx.ring(pod.position + Vector3.UP * 0.6, _colors().text_main, 7.0, 0.4, 0.8)


func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
