class_name PowerUpVisuals
extends Node3D

## Tudo que os power-ups desenham na arena 3D: orbes (piscando no aviso de spawn), casca de
## Bulwark/Amplify, corpo alongado do Overdrive, discos do Drag Field e os marcadores do
## Pulse. Só lê o estado; a simulação não sabe que isto existe (CLAUDE.md regra 5).

## Medidas em células: no palco, 1 célula = 1 unidade (ArenaSpace).
const ORB_SCALE := 1.15
const ORB_Y := 1.7
const ORB_BOB := 0.22
const SHELL_RADIUS := 1.95
const MARKER_SCALE := 1.0
## Em unidades da simulação: recuo dos marcadores do Pulse em relação à borda.
const MARKER_INSET := 40.0
const FIELD_Y := 0.5
const WARNING_BLINK_HZ := 6.0

var _director: MatchDirector
var _colors: ThemePalette
var _space: ArenaSpace
var _runner_nodes: Dictionary
var _orb_nodes: Dictionary = {} # PowerUpOrb -> Node3D
var _shells: Dictionary = {} # runner id -> MeshInstance3D
var _field_nodes: Dictionary = {} # DragField -> Node3D
var _markers: Dictionary = {} # "r<id>" / "a<id>" -> Node3D


func setup(director: MatchDirector, palette: ThemePalette, space: ArenaSpace, runner_nodes: Dictionary) -> void:
	_director = director
	_colors = palette
	_space = space
	_runner_nodes = runner_nodes


func refresh(elapsed: float) -> void:
	if _director == null or _director.power_ups == null:
		return
	_sync_orbs(elapsed)
	_sync_fields()
	for runner in _director.runners:
		_update_runner(runner, _runner_nodes.get(runner.state.id))
	_sync_pulse()


func _sync_orbs(elapsed: float) -> void:
	var alive: Dictionary = {}
	for orb in _director.power_ups.orbs:
		alive[orb] = true
		var node: Node3D = _orb_nodes.get(orb)
		if node == null:
			node = ArtModels.instantiate("items", "item_%s" % orb.kind, _colors.success, 1.6)
			if node == null:
				continue
			add_child(node)
			_orb_nodes[orb] = node
		node.position = _space.to_world(orb.position, ORB_Y + sin(elapsed * 3.0) * ORB_BOB)
		node.rotation.y = elapsed * 1.5
		# Aviso de spawn: pisca menor enquanto ainda nao da para coletar.
		var blinking := not orb.is_armed()
		node.visible = not blinking or int(elapsed * WARNING_BLINK_HZ * 2.0) % 2 == 0
		node.scale = Vector3.ONE * ORB_SCALE * (0.6 if blinking else 1.0)
	_free_missing(_orb_nodes, alive)


func _sync_fields() -> void:
	var alive: Dictionary = {}
	for field in _director.power_up_fields():
		alive[field] = true
		if not _field_nodes.has(field):
			var node := ArtModels.instantiate("arena", "arena_spawn_pad", _colors.warning, 0.8)
			if node == null:
				continue
			# O modelo tem raio 0.5: escala 2x o raio do campo.
			node.scale = Vector3.ONE * _space.cells(field.radius) * 2.0
			node.position = _space.to_world(field.position, FIELD_Y)
			add_child(node)
			_field_nodes[field] = node
	_free_missing(_field_nodes, alive)


func _update_runner(runner: Runner, pod: Node3D) -> void:
	if pod == null:
		return
	var effect_id := _director.power_up_service.active_id(runner.state.id) if _director.power_up_service else ""
	var shell_color := Color.TRANSPARENT
	if effect_id == "bulwark":
		shell_color = _colors.player_color(runner.state.id)
	elif effect_id == "amplify":
		shell_color = _colors.warning # "o Runner brilha em dourado" (power-ups.md §5)
	var shell: MeshInstance3D = _shells.get(runner.state.id)
	if shell_color.a > 0.0 and runner.state.fsm_state != RunnerState.State.ELIMINATED:
		if shell == null:
			shell = _make_shell(shell_color)
			_shells[runner.state.id] = shell
		shell.position = pod.position + Vector3.UP * RunnerPod.HOVER
	elif shell != null:
		shell.queue_free()
		_shells.erase(runner.state.id)


func _make_shell(color: Color) -> MeshInstance3D:
	var shell := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = SHELL_RADIUS
	sphere.height = SHELL_RADIUS * 2.0
	shell.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 0.28)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.9
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell.material_override = material
	add_child(shell)
	return shell


## Pulse (power-ups.md §4): quem o tem ve, na borda do campo, a direcao de cada Runner e de
## cada Arc aberto. Quem esta sendo revelado nao ve nada diferente — a informacao e do dono.
func _sync_pulse() -> void:
	var player := _director.player_runner
	var active := player != null and _director.power_up_service != null \
			and _director.power_up_service.active_id(player.state.id) == "pulse"
	var alive: Dictionary = {}
	if active:
		for runner in _director.runners:
			if runner.state.id == player.state.id or runner.state.fsm_state == RunnerState.State.ELIMINATED:
				continue
			_place_marker("r%d" % runner.state.id, "item_prism", runner.state.position, player, runner.state.id, alive)
			var tracker := _director.arc_tracker_for(runner.state.id)
			if tracker and tracker.length() > 0:
				_place_marker("a%d" % runner.state.id, "item_spark", _arc_anchor(tracker), player, runner.state.id, alive)
	_free_missing(_markers, alive)


func _place_marker(key: String, model: String, target: Vector2, player: Runner, color_id: int, alive: Dictionary) -> void:
	alive[key] = true
	var node: Node3D = _markers.get(key)
	if node == null:
		node = ArtModels.instantiate("items", model, _colors.player_color(color_id), 1.6)
		if node == null:
			return
		node.scale = Vector3.ONE * MARKER_SCALE
		add_child(node)
		_markers[key] = node
	node.position = _space.to_world(_edge_point(player.state.position, target), ORB_Y)


func _arc_anchor(tracker: ArcTracker) -> Vector2:
	var index := tracker._cells[0]
	return _director.grid.grid_space().cell_to_world_center(Vector2i(index % tracker.grid.width, index / tracker.grid.width))


## Ponto onde o raio de `from` para `to` sai do campo (com folga), ou o proprio alvo se cabe.
func _edge_point(from: Vector2, to: Vector2) -> Vector2:
	var limits := _director.arena.limits.grow(-MARKER_INSET)
	if limits.has_point(to):
		return to
	var direction := to - from
	var t := 1.0
	if direction.x != 0.0:
		t = minf(t, ((limits.end.x if direction.x > 0.0 else limits.position.x) - from.x) / direction.x)
	if direction.y != 0.0:
		t = minf(t, ((limits.end.y if direction.y > 0.0 else limits.position.y) - from.y) / direction.y)
	return from + direction * maxf(t, 0.0)


func _free_missing(nodes: Dictionary, alive: Dictionary) -> void:
	for key in nodes.keys():
		if not alive.has(key):
			(nodes[key] as Node).queue_free()
			nodes.erase(key)
