class_name RelativeDriver
extends InputDriver

var is_touching: bool = false
var active_touch_index: int = -1
var last_pos: Vector2 = Vector2.ZERO
var current_angle: float = 0.0 # Base angle, typically -PI/2 (UP)
var sensitivity: float = 0.01

func _init() -> void:
	current_angle = -PI / 2.0

func process_event(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if active_touch_index != -1:
				return
			active_touch_index = event.index
			is_touching = true
			last_pos = event.position
		elif event.index == active_touch_index:
			is_touching = false
			active_touch_index = -1
			
	elif event is InputEventScreenDrag and is_touching and event.index == active_touch_index:
		var diff_x: float = event.position.x - last_pos.x
		current_angle += diff_x * sensitivity
		last_pos = event.position

func poll(_delta: float) -> Vector2:
	return Vector2.RIGHT.rotated(current_angle)


func align(direction: Vector2) -> void:
	current_angle = direction.angle()
