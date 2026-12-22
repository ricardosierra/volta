class_name MotionWake
extends MeshInstance3D

## Esteira de movimento de um Runner: um terço de segundo de caminho, sempre visível, dentro ou fora do
## Claim. É ela que mostra velocidade e para onde o corpo vinha. Não é o Arc: não mata.

const SHADER_PATH: String = "res://assets/shaders/wake_3d.gdshader"
## Tem de ser igual a POINTS no shader.
const POINTS: int = 12
const WAKE_SEC: float = 0.34
const HEIGHT: float = 0.52
const PLAYER_STRENGTH: float = 0.60
const RIVAL_STRENGTH: float = 0.34

var _material: ShaderMaterial
var _trail: PackedVector2Array = PackedVector2Array()
var _since_step: float = 0.0


func _init() -> void:
	# A malha fica na origem e o shader põe os vértices no mundo.
	top_level = true
	var strip := PlaneMesh.new()
	strip.size = Vector2.ONE
	strip.subdivide_depth = POINTS * 2
	strip.subdivide_width = 1
	mesh = strip
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-256.0, -4.0, -256.0), Vector3(512.0, 8.0, 512.0))
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH) as Shader
	_material.set_shader_parameter("floor_height", HEIGHT)
	material_override = _material
	_trail.resize(POINTS)


func setup(color: Color, is_player: bool) -> void:
	_material.set_shader_parameter("wake_color", color)
	_material.set_shader_parameter("strength", PLAYER_STRENGTH if is_player else RIVAL_STRENGTH)


## Recolhe a esteira num ponto: nascer e renascer não riscam a tela.
func reset(at: Vector3) -> void:
	_trail.fill(Vector2(at.x, at.z))
	_since_step = 0.0
	_material.set_shader_parameter("trail", _trail)


func advance(delta: float, at: Vector3) -> void:
	var step := WAKE_SEC / float(POINTS - 1)
	_since_step += delta
	while _since_step >= step:
		_since_step -= step
		for index in range(POINTS - 1, 0, -1):
			_trail[index] = _trail[index - 1]
	_trail[0] = Vector2(at.x, at.z)
	_material.set_shader_parameter("trail", _trail)


func trail() -> PackedVector2Array:
	return _trail
