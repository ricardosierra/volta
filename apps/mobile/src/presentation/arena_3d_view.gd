class_name Arena3DView
extends Node3D

## Protótipo 3D da arena. A simulação continua em Vector2; esta classe apenas lê o estado
## do MatchDirector e o apresenta num palco 3D comprimido para o formato portrait mobile.
## Isso permite testar a linguagem visual sem misturar nós visuais na camada gameplay.

const FIELD_SCALE := Vector3(0.42, 1.0, 0.72)
const FIELD_Y := 0.0
const RUNNER_Y := 18.0
const TRACK_Y := 8.0
const BORDER_HEIGHT := 22.0

var _director: MatchDirector
var _palette: ThemePalette
var _camera: Camera3D
var _runner_nodes: Dictionary = {}
var _trail_nodes: Dictionary = {}
var _orb_nodes: Dictionary = {} # PowerUpOrb -> Node3D
var _shield_nodes: Dictionary = {} # runner id -> MeshInstance3D
var _territory_nodes: Dictionary = {}
var _elapsed := 0.0
var _field_size := Vector2.ZERO


func setup(director: MatchDirector, palette: ThemePalette = null) -> void:
	_director = director
	_palette = palette
	_field_size = director.arena.limits.size
	_build_stage()
	director.territory_changed.connect(_refresh_territory)
	_refresh_territory(0, 0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _build_stage() -> void:
	var colors := _colors()
	var environment := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = colors.background
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = colors.tint(colors.primary, 0.55)
	world.ambient_light_energy = 0.7
	environment.environment = world
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, -24.0, 0.0)
	sun.light_color = colors.text_main
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

	var center := Vector2(_field_size.x * 0.5, _field_size.y * 0.5)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 1740.0
	add_child(_camera)
	# look_at só funciona com o nó na árvore; fora dela falha e a câmera fica olhando o vazio.
	_camera.look_at_from_position(_map_point(center) + Vector3(0.0, 1550.0, 880.0), _map_point(center), Vector3.UP)
	_camera.current = true

	var floor := MeshInstance3D.new()
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(_field_size.x, 10.0, _field_size.y) * FIELD_SCALE
	floor.mesh = floor_mesh
	floor.position = Vector3(0.0, FIELD_Y - 5.0, 0.0)
	floor.material_override = _material(colors.background, 0.05)
	add_child(floor)

	_build_grid()
	_build_rim()
	_build_landmarks()
	for runner in _director.runners:
		_add_runner(runner)


func _build_grid() -> void:
	var colors := _colors()
	var grid_mesh := ImmediateMesh.new()
	var grid_material := _material(colors.tint(colors.primary, 0.24), 0.0)
	grid_mesh.surface_begin(Mesh.PRIMITIVE_LINES, grid_material)
	var step := _director.arena.definition.cell_size * 8.0
	var x := 0.0
	while x <= _field_size.x:
		grid_mesh.surface_add_vertex(_map_point(Vector2(x, 0.0)) + Vector3.UP * 0.5)
		grid_mesh.surface_add_vertex(_map_point(Vector2(x, _field_size.y)) + Vector3.UP * 0.5)
		x += step
	var y := 0.0
	while y <= _field_size.y:
		grid_mesh.surface_add_vertex(_map_point(Vector2(0.0, y)) + Vector3.UP * 0.5)
		grid_mesh.surface_add_vertex(_map_point(Vector2(_field_size.x, y)) + Vector3.UP * 0.5)
		y += step
	grid_mesh.surface_end()
	var grid := MeshInstance3D.new()
	grid.mesh = grid_mesh
	add_child(grid)


func _build_rim() -> void:
	var colors := _colors()
	var rim_mesh := ImmediateMesh.new()
	var rim_material := _material(colors.primary, 1.2)
	rim_mesh.surface_begin(Mesh.PRIMITIVE_LINES, rim_material)
	var points := [Vector2.ZERO, Vector2(_field_size.x, 0.0), _field_size, Vector2(0.0, _field_size.y), Vector2.ZERO]
	for index in range(points.size() - 1):
		rim_mesh.surface_add_vertex(_map_point(points[index]) + Vector3.UP * BORDER_HEIGHT)
		rim_mesh.surface_add_vertex(_map_point(points[index + 1]) + Vector3.UP * BORDER_HEIGHT)
	rim_mesh.surface_end()
	var rim := MeshInstance3D.new()
	rim.mesh = rim_mesh
	add_child(rim)


func _build_landmarks() -> void:
	var colors := _colors()
	var accent := colors.tint(colors.primary, 0.32)
	var center := _map_point(Vector2(_field_size.x * 0.5, _field_size.y * 0.5))
	var ring_model := ArtModels.instantiate("arena", "arena_center_ring", accent, 1.0)
	if ring_model:
		ring_model.position = center + Vector3.UP * 3.0
		ring_model.scale = Vector3(76.0, 76.0, 76.0)
		add_child(ring_model)
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = 72.0
		ring.outer_radius = 76.0
		var fallback := MeshInstance3D.new()
		fallback.mesh = ring
		fallback.position = center + Vector3.UP * 3.0
		fallback.material_override = _material(accent, 1.0)
		add_child(fallback)
	_build_arena_props(accent)


## Pylons de canto, obstaculos, perigos e pontos de largada vindos da ArenaDefinition.
func _build_arena_props(accent: Color) -> void:
	var colors := _colors()
	var definition := _director.arena.definition
	for corner in [Vector2.ZERO, Vector2(_field_size.x, 0.0), _field_size, Vector2(0.0, _field_size.y)]:
		_place_prop("arena_pylon", accent, _map_point(corner), Vector3(30.0, 30.0, 30.0), 1.0)
	for spawn in definition.spawn_points:
		_place_prop("arena_spawn_pad", accent, _map_point(spawn) + Vector3.UP * 1.0, Vector3(46.0, 46.0, 46.0), 0.8)
	for rect in definition.blocked_rects:
		_place_rect_prop("arena_block", accent, rect, 44.0, 0.6)
	# Vermelho e reservado a perigo (art-direction §4).
	for rect in definition.hazard_rects:
		_place_rect_prop("arena_hazard", colors.danger, rect, 26.0, 1.4)


func _place_prop(model: String, tint: Color, position: Vector3, scale: Vector3, emission: float) -> void:
	var node := ArtModels.instantiate("arena", model, tint, emission)
	if node == null:
		return
	node.position = position
	node.scale = scale
	add_child(node)


## Preenche um retangulo do mundo (em unidades da simulacao) com um modelo de 1x1.
func _place_rect_prop(model: String, tint: Color, rect: Rect2, height: float, emission: float) -> void:
	var corner_a := _map_point(rect.position)
	var corner_b := _map_point(rect.end)
	var node := ArtModels.instantiate("arena", model, tint, emission)
	if node == null:
		return
	node.position = (corner_a + corner_b) * 0.5
	node.scale = Vector3(absf(corner_b.x - corner_a.x), height, absf(corner_b.z - corner_a.z))
	add_child(node)


func _add_runner(runner: Runner) -> void:
	var color := _colors().player_color(runner.state.id)
	var pod: Node3D = ArtModels.instantiate("runners", ArtModels.runner_shape(runner.state.id), color, 1.5)
	if pod:
		pod.scale = Vector3.ONE * 23.0
	else:
		var fallback := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 23.0
		mesh.height = 46.0
		mesh.radial_segments = 16
		mesh.rings = 8
		fallback.mesh = mesh
		fallback.material_override = _material(color, 1.5)
		pod = fallback
	pod.position = _map_point(runner.state.position) + Vector3.UP * RUNNER_Y
	add_child(pod)
	_runner_nodes[runner.state.id] = pod

	var trail := MeshInstance3D.new()
	trail.material_override = _material(_colors().player_color(runner.state.id), 2.0)
	add_child(trail)
	_trail_nodes[runner.state.id] = trail


func _process(delta: float) -> void:
	_elapsed += delta
	if not _director:
		return
	for runner in _director.runners:
		var pod: Node3D = _runner_nodes.get(runner.state.id)
		if pod:
			pod.visible = runner.state.fsm_state != RunnerState.State.ELIMINATED
			pod.position = _map_point(runner.state.position) + Vector3.UP * (RUNNER_Y + sin(_elapsed * 5.0 + runner.state.id) * 3.0)
			pod.rotation.y = -runner.state.direction.angle()
		_update_trail(runner)
		_update_effect_visual(runner, pod)
	_sync_orbs()


func _update_trail(runner: Runner) -> void:
	var trail: MeshInstance3D = _trail_nodes.get(runner.state.id)
	var tracker := _director.arc_tracker_for(runner.state.id)
	if not trail or not tracker:
		return
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, trail.material_override)
	var space := _director.grid.grid_space()
	for cell_index in tracker._cells:
		var cell := Vector2i(cell_index % tracker.grid.width, cell_index / tracker.grid.width)
		mesh.surface_add_vertex(_map_point(space.cell_to_world_center(cell)) + Vector3.UP * TRACK_Y)
	mesh.surface_add_vertex(_map_point(runner.state.position) + Vector3.UP * TRACK_Y)
	mesh.surface_end()
	trail.mesh = mesh
	trail.visible = runner.state.fsm_state == RunnerState.State.DRAWING_TRAIL and tracker.length() > 0


func _refresh_territory(_runner_id: int, _captured: int) -> void:
	if not _director or not _director.grid:
		return
	for node in _territory_nodes.values():
		(node as Node3D).queue_free()
	_territory_nodes.clear()
	var cell_size := _director.arena.definition.cell_size
	var counts: Dictionary = {}
	for y in range(_director.grid.height):
		for x in range(_director.grid.width):
			var owner := _director.grid.owner_of(x, y)
			if _is_player_owner(owner):
				counts[owner] = int(counts.get(owner, 0)) + 1
	for owner in counts:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.instance_count = counts[owner]
		var tile_mesh := BoxMesh.new()
		tile_mesh.size = Vector3(cell_size * FIELD_SCALE.x * 0.94, 4.0, cell_size * FIELD_SCALE.z * 0.94)
		multimesh.mesh = tile_mesh
		var tiles := MultiMeshInstance3D.new()
		tiles.multimesh = multimesh
		tiles.material_override = _material(_colors().player_color(owner), 0.35)
		add_child(tiles)
		_territory_nodes[owner] = tiles
	var offsets: Dictionary = {}
	for owner in counts:
		offsets[owner] = 0
	for y in range(_director.grid.height):
		for x in range(_director.grid.width):
			var owner := _director.grid.owner_of(x, y)
			if not _is_player_owner(owner):
				continue
			var tiles := _territory_nodes[owner] as MultiMeshInstance3D
			var instance := int(offsets[owner])
			var transform := Transform3D(Basis.IDENTITY, _map_point(Vector2((x + 0.5) * cell_size, (y + 0.5) * cell_size)) + Vector3.UP * 2.0)
			tiles.multimesh.set_instance_transform(instance, transform)
			offsets[owner] = instance + 1


func _is_player_owner(owner: int) -> bool:
	return owner >= 0 and owner != TerritoryGrid.NEUTRAL_OWNER and owner != TerritoryGrid.BLOCKED


func _map_point(point: Vector2) -> Vector3:
	return Vector3((point.x - _field_size.x * 0.5) * FIELD_SCALE.x, 0.0, (point.y - _field_size.y * 0.5) * FIELD_SCALE.z)


func _material(color: Color, emission_energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.32
	material.metallic = 0.2
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission_energy
	return material


func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette


const ORB_SCALE := 34.0
const ORB_Y := 22.0
const SHIELD_RADIUS := 34.0
const OVERDRIVE_STRETCH := 1.3


## Orbes coletaveis: um modelo por orbe vivo, criado e removido conforme a simulacao.
func _sync_orbs() -> void:
	if not _director or not _director.power_ups:
		return
	var alive: Dictionary = {}
	for orb in _director.power_ups.orbs:
		alive[orb] = true
		var node: Node3D = _orb_nodes.get(orb)
		if node == null:
			node = ArtModels.instantiate("items", "item_%s" % orb.kind, _colors().success, 1.6)
			if node == null:
				continue
			node.scale = Vector3.ONE * ORB_SCALE
			add_child(node)
			_orb_nodes[orb] = node
		node.position = _map_point(orb.position) + Vector3.UP * (ORB_Y + sin(_elapsed * 3.0) * 4.0)
		node.rotation.y = _elapsed * 1.5
	for orb in _orb_nodes.keys():
		if not alive.has(orb):
			(_orb_nodes[orb] as Node3D).queue_free()
			_orb_nodes.erase(orb)


## Quem esta com o efeito e identificavel de longe (power-ups.md, regra 2): Bulwark ganha uma
## casca translucida; Overdrive alonga o corpo na direcao do movimento.
func _update_effect_visual(runner: Runner, pod: Node3D) -> void:
	var effect_id := ""
	if _director.power_up_service:
		effect_id = _director.power_up_service.active_id(runner.state.id)
	var stretch := OVERDRIVE_STRETCH if effect_id == "overdrive" else 1.0
	pod.scale = Vector3(23.0 * stretch, 23.0, 23.0)

	var shield: MeshInstance3D = _shield_nodes.get(runner.state.id)
	if effect_id == "bulwark" and runner.state.fsm_state != RunnerState.State.ELIMINATED:
		if shield == null:
			shield = MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = SHIELD_RADIUS
			sphere.height = SHIELD_RADIUS * 2.0
			shield.mesh = sphere
			var color := _colors().player_color(runner.state.id)
			var material := _material(Color(color, 0.28), 0.9)
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			shield.material_override = material
			add_child(shield)
			_shield_nodes[runner.state.id] = shield
		shield.position = pod.position
	elif shield != null:
		shield.queue_free()
		_shield_nodes.erase(runner.state.id)
