class_name ArenaSet
extends Node3D

## Cenário fixo da arena: ambiente, luz, parede de energia da borda, marcos e obstáculos.
## Tudo sai da ArenaDefinition; nada aqui muda durante a partida além do brilho da parede.

const BARRIER_SHADER: String = "res://assets/shaders/barrier_3d.gdshader"
const BARRIER_HEIGHT: float = 3.0
const PYLON_SCALE: float = 5.0
const BLOCK_HEIGHT: float = 3.2
const HAZARD_HEIGHT: float = 1.6
const ABYSS_DEPTH: float = -9.0

var environment: Environment

var _space: ArenaSpace
var _palette: ThemePalette
var _barrier: ShaderMaterial
var _sun: DirectionalLight3D


func setup(definition: ArenaDefinition, space: ArenaSpace, palette: ThemePalette) -> void:
	_space = space
	_palette = palette
	_build_environment()
	_build_barrier()
	_build_abyss()
	_build_landmarks(definition)


func apply_quality(shadows: bool, glow: bool) -> void:
	_sun.shadow_enabled = shadows
	environment.glow_enabled = glow


func advance(time_sec: float, player_position: Vector3) -> void:
	_barrier.set_shader_parameter("time_sec", time_sec)
	_barrier.set_shader_parameter("player_position", player_position)


func _build_environment() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = _palette.background
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _palette.text_main
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_strength = 0.9
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 0.95
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var holder := WorldEnvironment.new()
	holder.environment = environment
	add_child(holder)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-58.0, -28.0, 0.0)
	_sun.light_color = _palette.text_main
	_sun.light_energy = 1.1
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 140.0
	add_child(_sun)


func _build_barrier() -> void:
	_barrier = ShaderMaterial.new()
	_barrier.shader = load(BARRIER_SHADER) as Shader
	_barrier.set_shader_parameter("barrier_color", _palette.primary)
	var half := _space.field_cells * 0.5
	var lift := BARRIER_HEIGHT * 0.5
	_wall(Vector3(0.0, lift, -half.y), 0.0, _space.field_cells.x)
	_wall(Vector3(0.0, lift, half.y), PI, _space.field_cells.x)
	_wall(Vector3(-half.x, lift, 0.0), PI * 0.5, _space.field_cells.y)
	_wall(Vector3(half.x, lift, 0.0), -PI * 0.5, _space.field_cells.y)


func _wall(at: Vector3, yaw: float, length: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(length, BARRIER_HEIGHT)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.rotation.y = yaw
	node.material_override = _barrier
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## O chão fora do campo: um plano escuro bem abaixo, para a borda ler como beirada.
func _build_abyss() -> void:
	var plane := PlaneMesh.new()
	plane.size = _space.field_cells * 3.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _palette.background
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = material
	node.position.y = ABYSS_DEPTH
	add_child(node)


func _build_landmarks(definition: ArenaDefinition) -> void:
	var half := _space.field_cells * 0.5
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := Vector3(corner.x * (half.x + 1.2), 0.0, corner.y * (half.y + 1.2))
		_prop("arena_pylon", _palette.primary, at, Vector3.ONE * PYLON_SCALE, 1.0)
	for rect in definition.blocked_rects:
		_rect_prop("arena_block", _palette.primary, rect, BLOCK_HEIGHT, 0.6)
	# Vermelho é reservado a perigo (art-direction §4).
	for rect in definition.hazard_rects:
		_rect_prop("arena_hazard", _palette.danger, rect, HAZARD_HEIGHT, 1.4)


func _prop(model: String, tint: Color, at: Vector3, size: Vector3, emission: float) -> void:
	var node := ArtModels.instantiate("arena", model, tint, emission)
	if node == null:
		return
	node.position = at
	node.scale = size
	add_child(node)


## Preenche um retângulo do mundo com um modelo de 1x1.
func _rect_prop(model: String, tint: Color, rect: Rect2, height: float, emission: float) -> void:
	var a := _space.to_world(rect.position)
	var b := _space.to_world(rect.end)
	_prop(model, tint, (a + b) * 0.5, Vector3(absf(b.x - a.x), height, absf(b.z - a.z)), emission)
