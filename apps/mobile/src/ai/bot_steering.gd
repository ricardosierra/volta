class_name BotSteering
extends RefCounted

func get_desired_velocity(current_pos: Vector2, target_pos: Vector2, speed: float, arena: ArenaDefinition) -> Vector2:
	var desired := current_pos.direction_to(target_pos) * speed
	if desired.length_squared() <= 0.01:
		return Vector2.ZERO
	if not arena:
		return desired

	var test_pos := current_pos + desired.normalized() * arena.cell_size
	if arena.is_blocked(test_pos) or arena.is_hazard(test_pos):
		var avoid := test_pos.direction_to(current_pos)
		desired = (desired + avoid * speed).normalized() * speed

	var margin := maxf(arena.cell_size, 1.0)
	var limits := Rect2(Vector2.ZERO, arena.get_pixel_size())
	if current_pos.x <= limits.position.x + margin and desired.x < 0.0:
		desired.x = 0.0
	if current_pos.x >= limits.end.x - margin and desired.x > 0.0:
		desired.x = 0.0
	if current_pos.y <= limits.position.y + margin and desired.y < 0.0:
		desired.y = 0.0
	if current_pos.y >= limits.end.y - margin and desired.y > 0.0:
		desired.y = 0.0
	return desired.normalized() * speed if desired.length_squared() > 0.01 else Vector2.ZERO


func get_desired_direction(current_pos: Vector2, target_pos: Vector2, arena: ArenaDefinition) -> Vector2:
	var velocity := get_desired_velocity(current_pos, target_pos, 1.0, arena)
	return velocity.normalized() if velocity.length_squared() > 0.01 else Vector2.ZERO
