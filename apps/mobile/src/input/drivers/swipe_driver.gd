class_name SwipeDriver
extends InputDriver

var is_touching: bool = false
var active_touch_index: int = -1
var start_pos: Vector2 = Vector2.ZERO
var current_pos: Vector2 = Vector2.ZERO
var current_dir: Vector2 = Vector2.UP

# Zona morta física, convertida pelo DPI real. A âncora segue o dedo a esta distância, então
# inverter o rumo custa o dobro dela: com 3 mm eram 6 mm de arraste até o Runner responder.
var deadzone_mm: float = 2.2
var deadzone_px: float = 20.0
## Unidades da tela por pixel físico (InputRouter). Sem isto a zona morta mudava de tamanho
## no dedo conforme a resolução do aparelho.
var unit_scale: float = 1.0

func _init() -> void:
	var dpi := DisplayServer.screen_get_dpi()
	if dpi > 0:
		deadzone_px = mm_to_px(deadzone_mm, dpi)

static func mm_to_px(mm: float, dpi: float) -> float:
	return (mm / 25.4) * dpi

func process_event(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if active_touch_index != -1:
				return
			active_touch_index = event.index
			is_touching = true
			start_pos = event.position
			current_pos = event.position
		elif event.index == active_touch_index:
			is_touching = false
			active_touch_index = -1

	elif event is InputEventScreenDrag and is_touching and event.index == active_touch_index:
		current_pos = event.position

	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if active_touch_index != -1:
				return
			active_touch_index = 99
			is_touching = true
			start_pos = event.position
			current_pos = event.position
		elif active_touch_index == 99:
			is_touching = false
			active_touch_index = -1

	elif event is InputEventMouseMotion and is_touching and active_touch_index == 99:
		current_pos = event.position

func poll(_delta: float) -> Vector2:
	if is_touching:
		var diff: Vector2 = current_pos - start_pos
		var reach := deadzone_px * unit_scale
		if diff.length() > reach:
			current_dir = diff.normalized()
			start_pos = current_pos - (current_dir * reach)

	return current_dir


func align(direction: Vector2) -> void:
	current_dir = direction.normalized()
