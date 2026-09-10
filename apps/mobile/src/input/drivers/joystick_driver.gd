class_name JoystickDriver
extends InputDriver

var is_touching: bool = false
var active_touch_index: int = -1
var center_pos: Vector2 = Vector2.ZERO
var current_pos: Vector2 = Vector2.ZERO

var radius: float = 100.0
var deadzone: float = 20.0
var current_dir: Vector2 = Vector2.UP

func process_event(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if active_touch_index != -1:
				return
			active_touch_index = event.index
			is_touching = true
			center_pos = event.position
			current_pos = event.position
		elif event.index == active_touch_index:
			is_touching = false
			active_touch_index = -1
			
	elif event is InputEventScreenDrag and is_touching and event.index == active_touch_index:
		current_pos = event.position
		
		# Clamp to radius visually if we were drawing it
		var diff := current_pos - center_pos
		if diff.length() > radius:
			current_pos = center_pos + diff.normalized() * radius

func poll(_delta: float) -> Vector2:
	if is_touching:
		var diff := current_pos - center_pos
		if diff.length() > deadzone:
			current_dir = diff.normalized()
			
	return current_dir
