class_name ArcRibbon
extends MultiMeshInstance3D

## O rastro de um Runner: um fio luminoso feito de trechos curtos instanciados.
##
## Custo por quadro constante: acrescenta a instância nova quando o Runner anda um trecho e
## reposiciona só o trecho da ponta. A versão anterior refazia uma ImmediateMesh inteira de
## linhas de 1 px por Runner a cada quadro.
##
## Segue o caminho real do Runner, não o centro das células: a célula que mata está a menos
## de meia célula daqui e a curva sai lisa.

const SHADER_PATH: String = "res://assets/shaders/arc_3d.gdshader"
const SEGMENT_CELLS: float = 0.5
const WIDTH_CELLS: float = 0.46
const HEIGHT_CELLS: float = 0.62
## Cobre o maior Arc do jogo (arc_max_cells, 1.200 células) com folga. Reservado de uma vez:
## ampliar o buffer no meio da partida depende do renderizador e falha sem janela.
const CAPACITY: int = 2560
const FADE_SEC: float = 0.30
## Salto maior que isto não é movimento: renasceu ou a partida recomeçou.
const TELEPORT_CELLS: float = 6.0

var distance: float = 0.0

var _material: ShaderMaterial
var _last: Vector3
var _count: int = 0
var _active: bool = false
var _fade: float = -1.0


func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = BoxMesh.new()
	multimesh.instance_count = CAPACITY
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A caixa de visibilidade calculada só olha a 1ª instância; a nossa cobre o campo.
	custom_aabb = AABB(Vector3(-256.0, -4.0, -256.0), Vector3(512.0, 8.0, 512.0))
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH) as Shader
	material_override = _material


func setup(color: Color, warning: Color) -> void:
	_material.set_shader_parameter("arc_color", color)
	_material.set_shader_parameter("warning_color", warning)


func is_active() -> bool:
	return _active


func is_free() -> bool:
	return not _active and _fade < 0.0


func begin(point: Vector3) -> void:
	_active = true
	_fade = -1.0
	_count = 0
	distance = 0.0
	_last = point
	multimesh.visible_instance_count = 0
	_material.set_shader_parameter("dissolve", 0.0)
	_material.set_shader_parameter("sealed", 0.0)


## Leva a ponta até `point`. Trechos completos ficam; o último acompanha o Runner.
func extend_to(point: Vector3) -> void:
	if not _active:
		return
	var step := _last.distance_to(point)
	if step > TELEPORT_CELLS:
		begin(point)
		return
	while step >= SEGMENT_CELLS:
		var next := _last + (point - _last) * (SEGMENT_CELLS / step)
		distance += SEGMENT_CELLS
		_write(_count, _last, next, distance)
		_count += 1
		_last = next
		step = _last.distance_to(point)
	if step > 0.02:
		_write(_count, _last, point, distance + step)
		multimesh.visible_instance_count = mini(_count + 1, CAPACITY)
	else:
		multimesh.visible_instance_count = mini(_count, CAPACITY)
	_material.set_shader_parameter("head_distance", distance + step)


## Até `limit` pontos espalhados pelo Arc, para os efeitos seguirem o contorno.
func points(limit: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var stride := maxi(1, _count / maxi(1, limit))
	for index in range(0, mini(_count, CAPACITY), stride):
		out.append(multimesh.get_instance_transform(index).origin)
	return out


## Encerra o Arc: `sealed` quando virou Claim, falso quando foi cortado ou perdido.
func finish(sealed: bool) -> void:
	if not _active:
		return
	_active = false
	_fade = 0.0
	_material.set_shader_parameter("sealed", 1.0 if sealed else 0.0)


func set_state(danger: float, overload: float, guarded: bool) -> void:
	_material.set_shader_parameter("danger", danger)
	_material.set_shader_parameter("overload", overload)
	_material.set_shader_parameter("guarded", 1.0 if guarded else 0.0)


func advance(delta: float, time_sec: float) -> void:
	_material.set_shader_parameter("time_sec", time_sec)
	if _fade < 0.0:
		return
	_fade += delta / FADE_SEC
	_material.set_shader_parameter("dissolve", minf(_fade, 1.0))
	if _fade >= 1.0:
		_fade = -1.0
		multimesh.visible_instance_count = 0


func _write(index: int, from: Vector3, to: Vector3, at_distance: float) -> void:
	if index >= CAPACITY:
		return
	var along := to - from
	var length := along.length()
	if length < 0.001:
		return
	var direction := along / length
	var side := direction.cross(Vector3.UP).normalized()
	# Sobra meia largura em cada ponta para fechar a quina entre dois trechos.
	var frame := Basis(direction * (length + WIDTH_CELLS * 0.5), Vector3.UP * HEIGHT_CELLS, -side * WIDTH_CELLS)
	multimesh.set_instance_transform(index, Transform3D(frame, (from + to) * 0.5))
	# color-data: distância percorrida, lida pelo shader; não é cor de tela.
	multimesh.set_instance_custom_data(index, Color(at_distance, 0.0, 0.0, 0.0))

