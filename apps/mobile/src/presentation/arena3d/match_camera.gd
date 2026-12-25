class_name MatchCamera
extends Camera3D

## Câmera da partida: segue o Runner do jogador em perspectiva, com antecipação na direção
## do movimento, zoom pelo % de Claim e um tranco curto nos eventos fortes.
##
## Os números vêm de CameraBalance (docs/design/balance.md §11). `visible_cells_x` é a
## largura de campo que cabe na tela com zoom 1,0; a distância sai da proporção real da
## janela, então a mesma quantidade de campo aparece em 16:9, 20:9, tablet e paisagem.

const PITCH_DEG: float = 61.0
const FOV_DEG: float = 42.0
## Em paisagem quem limita é a altura: não deixa a câmera encostar no Runner.
const MIN_VISIBLE_ROWS: float = 38.0
const SHAKE_DECAY: float = 5.5
const EDGE_SLACK_CELLS: float = 5.0

## Câmera do menu: mais aberta, mais deitada, girando devagar em volta da ação.
const CINEMATIC_PITCH_DEG: float = 47.0
const CINEMATIC_ZOOM: float = 0.95
const CINEMATIC_YAW_SPEED: float = 0.045
const CINEMATIC_SMOOTHING: float = 0.9

var target: RunnerPod
var cinematic: bool = false
var shake_scale: float = 1.0

var _balance: CameraBalance
var _space: ArenaSpace
var _grid: TerritoryGrid
var _runner_id: int = -1
var _focus: Vector2 = Vector2.ZERO
var _zoom: float = 1.0
var _punch: float = 0.0
var _punch_left: float = 0.0
var _punch_total: float = 0.0
var _shake: float = 0.0
var _hud_shift: float = 0.0
var _side_shift: float = 0.0
var _covered_top: float = 0.0
var _covered_bottom: float = 0.0
var _yaw: float = 0.0


func setup(balance: CameraBalance, space: ArenaSpace, grid: TerritoryGrid, runner_id: int) -> void:
	_balance = balance if balance else CameraBalance.new()
	_space = space
	_grid = grid
	_runner_id = runner_id
	fov = FOV_DEG
	keep_aspect = Camera3D.KEEP_HEIGHT
	near = 1.0
	far = 400.0
	_zoom = target_zoom()


func follow(pod: RunnerPod) -> void:
	target = pod
	_focus = _desired_focus()
	_place()


## Fração da tela coberta pela interface em cima, embaixo e à direita; desloca o centro
## óptico para o meio da área livre.
func set_hud_insets(top: float, bottom: float, right: float = 0.0) -> void:
	_hud_shift = (top - bottom) * 0.5
	_side_shift = right * 0.5
	_covered_top = top
	_covered_bottom = bottom


## balance.md §11: Claim 0 % usa zoom_max (perto); 100 % usa zoom_min (aberto).
func target_zoom() -> float:
	if _balance == null:
		return 1.0
	if _grid == null or _runner_id < 0:
		return _balance.zoom_base
	var claim := clampf(_grid.claim_percent(_runner_id), 0.0, 1.0)
	return lerpf(_balance.zoom_max, _balance.zoom_min, claim)


func punch(amplitude: float, duration: float) -> void:
	_punch = amplitude * shake_scale
	_punch_total = maxf(duration, 0.01)
	_punch_left = _punch_total


## `strength` de 0 a 1; o deslocamento máximo é `shake_max` da config.
func shake(strength: float) -> void:
	_shake = maxf(_shake, clampf(strength, 0.0, 1.0) * shake_scale)


func advance(delta: float) -> void:
	if target == null or _balance == null:
		return
	if cinematic:
		_yaw += CINEMATIC_YAW_SPEED * delta
		_focus = _focus.lerp(target.visual_position(), 1.0 - exp(-CINEMATIC_SMOOTHING * delta))
		_zoom = CINEMATIC_ZOOM
		_place()
		return
	var ease_factor := 1.0 - exp(-_balance.follow_smoothing * delta)
	_zoom = lerpf(_zoom, target_zoom(), ease_factor * 0.35)
	_focus = _focus.lerp(_desired_focus(), ease_factor * 0.75)
	_punch_left = maxf(0.0, _punch_left - delta)
	_shake = maxf(0.0, _shake - SHAKE_DECAY * delta * maxf(_shake, 0.15))
	_place()


## Distância que faz caber a largura pedida, sem deixar a altura cair do mínimo.
func distance_for(zoom_factor: float, aspect: float) -> float:
	var half := tan(deg_to_rad(fov) * 0.5)
	var width := _balance.visible_cells_x / maxf(zoom_factor, 0.01)
	var by_width := width / (2.0 * half * maxf(aspect, 0.05))
	var by_height := MIN_VISIBLE_ROWS / maxf(zoom_factor, 0.01) / (2.0 * half)
	# Em tela larga, a largura pedida caberia com a câmera colada no chão; a altura manda.
	return maxf(by_width, by_height)


func _desired_focus() -> Vector2:
	var ahead := target.runner.state.direction * _balance.lookahead
	var point := target.visual_position() + ahead
	return clamp_focus(point / _space.cell_size, _aspect()) * _space.cell_size


## Prende o foco (em células) para a tela não mostrar mais que uma faixa de vazio além da
## parede. A conta usa o chão que a câmera enxerga na área LIVRE da interface: medindo até a
## borda da tela, quem encostava na parede de cima ficava atrás da barra da partida.
func clamp_focus(point: Vector2, aspect: float) -> Vector2:
	var half := tan(deg_to_rad(fov) * 0.5)
	var distance := distance_for(_zoom, aspect)
	var above := _ground_reach(distance, half * (1.0 - 2.0 * _covered_top))
	var below := -_ground_reach(distance, -half * (1.0 - 2.0 * _covered_bottom))
	var side := distance * half * aspect
	return Vector2(
		_clamp_axis(point.x, side, side, _space.field_cells.x),
		_clamp_axis(point.y, above, below, _space.field_cells.y))


## Distância no chão, do foco até onde cai o raio que sai da tela com inclinação `slope`
## (tangente a partir do centro óptico; positiva para cima). Inclui o deslocamento da câmera
## que centra o foco na área livre (`v_offset`).
func _ground_reach(distance: float, slope: float) -> float:
	var pitch := deg_to_rad(PITCH_DEG)
	var lift := _hud_shift * 2.0 * distance * tan(deg_to_rad(fov) * 0.5)
	var height := distance * sin(pitch) + lift * cos(pitch)
	var travel := height / maxf(sin(pitch) - slope * cos(pitch), 0.01)
	return lift * sin(pitch) - distance * cos(pitch) + travel * (cos(pitch) + slope * sin(pitch))


## Campo menor que a tela: centraliza.
func _clamp_axis(value: float, before: float, after: float, length: float) -> float:
	var low := before - EDGE_SLACK_CELLS
	var high := length - after + EDGE_SLACK_CELLS
	return clampf(value, low, high) if low <= high else (low + high) * 0.5


func _aspect() -> float:
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size if viewport else Vector2(1080.0, 1920.0)
	return size.x / maxf(size.y, 1.0)


func _place() -> void:
	var punch_now := 0.0
	if _punch_left > 0.0:
		punch_now = _punch * sin((1.0 - _punch_left / _punch_total) * PI)
	var distance := distance_for(_zoom * (1.0 + punch_now), _aspect())
	var pitch := deg_to_rad(CINEMATIC_PITCH_DEG if cinematic else PITCH_DEG)
	var center := _space.to_world(_focus)
	var offset := Vector3(0.0, sin(pitch), cos(pitch)).rotated(Vector3.UP, _yaw) * distance
	if _shake > 0.001:
		var reach := _balance.shake_max / _space.cell_size * _shake * _shake * 4.0
		center += Vector3(randf_range(-reach, reach), 0.0, randf_range(-reach, reach))
	position = center + offset
	rotation = Vector3(-pitch, _yaw, 0.0)
	var visible_height := 2.0 * distance * tan(deg_to_rad(fov) * 0.5)
	v_offset = _hud_shift * visible_height
	h_offset = _side_shift * visible_height * _aspect()
