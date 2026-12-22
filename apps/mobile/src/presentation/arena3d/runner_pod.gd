class_name RunnerPod
extends Node3D

## O corpo de um Runner no palco 3D: modelo, inclinação na curva, squash, anel no piso e as
## poses de nascer, bater e sumir. Só lê RunnerState; nunca altera hitbox nem posição.
##
## Posição interpolada entre dois ticks de simulação (ADR-0014): sem isso, numa tela de
## 120 Hz o Runner anda aos solavancos de 60.

const MODEL_SCALE: float = 1.18
const HOVER: float = 1.05
const BANK_MAX: float = 0.55
const BANK_GAIN: float = 0.085
const BANK_SPEED: float = 12.0
const POP_DECAY: float = 7.0
const OVERDRIVE_STRETCH: float = 1.35
const SPAWN_SEC: float = 0.35
const RING_INNER: float = 1.18
const RING_OUTER: float = 1.34
const NOSE_GAP: float = 1.30
const NOSE_SIZE := Vector3(1.35, 0.85, 0.12)

var runner: Runner
var color: Color

var _space: ArenaSpace
var _model: Node3D
var _tilt: Node3D
var _ring: MeshInstance3D
var _ring_material: StandardMaterial3D
var _prev_position: Vector2
var _curr_position: Vector2
var _prev_direction: Vector2
var _curr_direction: Vector2
var _bank: float = 0.0
var _pop: float = 0.0
var _spawn: float = 0.0
var _alive: bool = true
var _is_player: bool = false
var _wake: MotionWake


func setup(target: Runner, space: ArenaSpace, palette: ThemePalette, is_player: bool) -> void:
	runner = target
	_space = space
	_is_player = is_player
	color = palette.player_color(target.state.id)
	_tilt = Node3D.new()
	add_child(_tilt)
	_model = ArtModels.instantiate("runners", ArtModels.runner_shape(target.state.id), color, 1.5)
	if _model == null:
		_model = _fallback_model()
	_model.scale = Vector3.ONE * MODEL_SCALE
	_tilt.add_child(_model)
	_tilt.position.y = HOVER
	_build_ring(palette)
	if _is_player:
		_build_nose()
	_wake = MotionWake.new()
	add_child(_wake)
	_wake.setup(color, is_player)
	snap()


## Alinha a interpolação à posição atual, sem deslizar (nascer, renascer, trocar de partida).
func snap() -> void:
	_prev_position = runner.state.position
	_curr_position = runner.state.position
	_prev_direction = runner.state.direction
	_curr_direction = runner.state.direction
	_spawn = SPAWN_SEC
	_wake.reset(_space.to_world(runner.state.position))


## Uma vez por tick de simulação, depois do MatchDirector.
func capture() -> void:
	_prev_position = _curr_position
	_prev_direction = _curr_direction
	_curr_position = runner.state.position
	_curr_direction = runner.state.direction
	if _prev_position.distance_to(_curr_position) > _space.cell_size * 4.0:
		snap()


## Impulso de escala: positivo estica (captura), negativo achata (bater, sair do Claim).
func pop(amount: float) -> void:
	_pop = amount


func visual_position() -> Vector2:
	return _prev_position.lerp(_curr_position, Engine.get_physics_interpolation_fraction())


func advance(delta: float, time_sec: float, stretched: bool) -> void:
	var alive := runner.state.fsm_state != RunnerState.State.ELIMINATED
	if alive and not _alive:
		snap()
	_alive = alive
	visible = alive
	if not alive:
		return
	position = _space.to_world(visual_position())
	_wake.advance(delta, position)
	var fraction := Engine.get_physics_interpolation_fraction()
	var angle := lerp_angle(_prev_direction.angle(), _curr_direction.angle(), fraction)
	_tilt.rotation.y = -angle
	_ring.rotation.y = -angle
	_lean(delta)
	_tilt.position.y = HOVER + sin(time_sec * 4.0 + runner.state.id) * 0.07
	_apply_scale(delta, stretched)
	_pulse_ring(time_sec)


func _lean(delta: float) -> void:
	var turn := wrapf(_curr_direction.angle() - _prev_direction.angle(), -PI, PI)
	var turn_rate := turn * float(Engine.physics_ticks_per_second)
	var target := clampf(turn_rate * BANK_GAIN, -BANK_MAX, BANK_MAX)
	_bank = lerpf(_bank, target, 1.0 - exp(-BANK_SPEED * delta))
	_model.rotation.x = _bank


func _apply_scale(delta: float, stretched: bool) -> void:
	_pop = lerpf(_pop, 0.0, 1.0 - exp(-POP_DECAY * delta))
	_spawn = maxf(0.0, _spawn - delta)
	var grow := 1.0 - _spawn / SPAWN_SEC
	# ease_out_back: passa um pouco do tamanho e volta.
	grow = 1.0 + 2.7 * pow(grow - 1.0, 3.0) + 1.7 * pow(grow - 1.0, 2.0)
	var length := (OVERDRIVE_STRETCH if stretched else 1.0) + _pop
	_model.scale = Vector3(length, 1.0 - _pop * 0.5, 1.0 - _pop * 0.35) * (MODEL_SCALE * maxf(grow, 0.01))


## O anel diz "este é você". Nos rivais é discreto; durante a proteção de nascimento, pulsa.
func _pulse_ring(time_sec: float) -> void:
	var strength := 0.85 if _is_player else 0.28
	if runner.state.is_protected():
		strength = 0.55 + 0.45 * sin(time_sec * 14.0)
	_ring_material.albedo_color.a = strength


func _build_ring(palette: ThemePalette) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = RING_INNER
	torus.outer_radius = RING_OUTER
	torus.rings = 40
	torus.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.scale = Vector3(1.0, 0.35, 1.0)
	_ring.position.y = TerritorySurface.SLAB_HEIGHT + 0.05
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_material = StandardMaterial3D.new()
	_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.albedo_color = palette.text_main if _is_player else color
	_ring.material_override = _ring_material
	add_child(_ring)


## A ponta à frente do anel: para onde o jogador vai, mesmo quando o corpo é uma esfera.
func _build_nose() -> void:
	var prism := PrismMesh.new()
	prism.size = NOSE_SIZE
	var nose := MeshInstance3D.new()
	nose.mesh = prism
	nose.material_override = _ring_material
	nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O prisma aponta para +Y; deitado no piso, passa a apontar para a frente (+X).
	nose.rotation = Vector3(-PI * 0.5, 0.0, -PI * 0.5)
	nose.position = Vector3(NOSE_GAP + NOSE_SIZE.y * 0.5, 0.0, 0.0)
	_ring.add_child(nose)


func _fallback_model() -> Node3D:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	var node := MeshInstance3D.new()
	node.mesh = sphere
	node.material_override = material
	return node
