class_name MatchFx
extends Node3D

## Estilhaços e ondas de choque da partida: dois MultiMesh em anel, dois draw calls no total,
## nada instanciado durante o jogo (docs/art/vfx.md, regra "pool obrigatório").
##
## A quantidade de estilhaços escala com o preset de qualidade; as ondas são sempre as mesmas
## porque carregam informação (onde fechou, onde morreu).

const SHARD_SHADER: String = "res://assets/shaders/shards_3d.gdshader"
const RING_SHADER: String = "res://assets/shaders/rings_3d.gdshader"
const SHARD_CAPACITY: int = 320
const RING_CAPACITY: int = 16
const SHARD_LIFE: float = 0.75
const RING_THICKNESS: float = 0.075

var density: float = 1.0
## Settings > Reduzir flashes: ondas mais fracas, sem clarão.
var softness: float = 1.0

var _shards: MultiMesh
var _rings: MultiMesh
var _shard_material: ShaderMaterial
var _ring_material: ShaderMaterial
var _next_shard: int = 0
var _next_ring: int = 0
var _time: float = 0.0


func _init() -> void:
	var prism := PrismMesh.new()
	prism.size = Vector3(0.55, 0.55, 0.22)
	_shard_material = _material(SHARD_SHADER)
	_shard_material.set_shader_parameter("life_sec", SHARD_LIFE)
	_shards = _pool(prism, SHARD_CAPACITY, _shard_material)
	var quad := PlaneMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_ring_material = _material(RING_SHADER)
	_rings = _pool(quad, RING_CAPACITY, _ring_material)


func advance(delta: float) -> void:
	_time += delta
	_shard_material.set_shader_parameter("time_sec", _time)
	_ring_material.set_shader_parameter("time_sec", _time)


## Explosão geométrica. `spread` é a velocidade horizontal em células por segundo.
func burst(at: Vector3, color: Color, amount: int, spread: float = 13.0, lift: float = 13.0) -> void:
	for i in range(maxi(1, int(float(amount) * density))):
		var angle := randf() * TAU
		var speed := spread * randf_range(0.35, 1.0)
		var velocity := Vector3(cos(angle) * speed, lift * randf_range(0.45, 1.0), sin(angle) * speed)
		_shard(at, color, velocity, randf_range(0.6, 1.35))


## Faíscas baixas espalhadas por uma lista de pontos (o perímetro que acabou de fechar).
func sparks(points: PackedVector3Array, color: Color, amount: int) -> void:
	if points.is_empty():
		return
	for i in range(maxi(1, int(float(amount) * density))):
		var at := points[randi() % points.size()]
		var velocity := Vector3(randf_range(-3.0, 3.0), randf_range(6.0, 12.0), randf_range(-3.0, 3.0))
		_shard(at, color, velocity, randf_range(0.35, 0.7))


func ring(at: Vector3, color: Color, radius: float, duration: float = 0.45, strength: float = 1.0) -> void:
	var frame := Transform3D(Basis().scaled(Vector3(radius, 1.0, radius)), at)
	_rings.set_instance_transform(_next_ring, frame)
	_rings.set_instance_color(_next_ring, color)
	# color-data: nascimento, duração, espessura e intensidade; não é cor de tela.
	_rings.set_instance_custom_data(_next_ring, Color(_time, duration, RING_THICKNESS, strength * softness))
	_next_ring = (_next_ring + 1) % RING_CAPACITY


func _shard(at: Vector3, color: Color, velocity: Vector3, size: float) -> void:
	var frame := Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * size), at)
	_shards.set_instance_transform(_next_shard, frame)
	_shards.set_instance_color(_next_shard, color)
	# color-data: nascimento e velocidade; não é cor de tela.
	_shards.set_instance_custom_data(_next_shard, Color(_time, velocity.x, velocity.y, velocity.z))
	_next_shard = (_next_shard + 1) % SHARD_CAPACITY


func _pool(mesh: Mesh, capacity: int, material: ShaderMaterial) -> MultiMesh:
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_colors = true
	pool.use_custom_data = true
	pool.mesh = mesh
	pool.instance_count = capacity
	for index in range(capacity):
		pool.set_instance_transform(index, Transform3D(Basis(), Vector3(0.0, -50.0, 0.0)))
		# color-data: instante de nascimento no passado, para nada aparecer antes da hora.
		pool.set_instance_custom_data(index, Color(-100.0, 0.0, 0.0, 0.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = pool
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-256.0, -8.0, -256.0), Vector3(512.0, 64.0, 512.0))
	add_child(node)
	return pool


func _material(path: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(path) as Shader
	return material
