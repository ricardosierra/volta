class_name ArenaDefinition
extends Resource

@export var id: String = "standard"
@export var name: String = "Standard Arena"
@export var width_cells: int = 128
@export var height_cells: int = 128
@export var cell_size: float = 16.0
@export var spawn_points: Array[Vector2] = []
@export var blocked_rects: Array[Rect2] = []
@export var hazard_rects: Array[Rect2] = []

func get_pixel_size() -> Vector2:
	return Vector2(float(width_cells) * cell_size, float(height_cells) * cell_size)

func is_blocked(pos: Vector2) -> bool:
	for r in blocked_rects:
		if r.has_point(pos):
			return true
	return false

func is_hazard(pos: Vector2) -> bool:
	for r in hazard_rects:
		if r.has_point(pos):
			return true
	return false

func is_valid() -> bool:
	# Mock validation: ensure at least some playable area and spawns
	if spawn_points.is_empty():
		return false
	return true


## Celulas da grade cobertas por `blocked_rects`.
func blocked_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if cell_size <= 0.0:
		return cells

	for blocked_rect in blocked_rects:
		if blocked_rect.size.x <= 0.0 or blocked_rect.size.y <= 0.0:
			continue
		var min_x := clampi(int(floor(blocked_rect.position.x / cell_size)), 0, width_cells - 1)
		var min_y := clampi(int(floor(blocked_rect.position.y / cell_size)), 0, height_cells - 1)
		var max_x := clampi(int(ceil(blocked_rect.end.x / cell_size)) - 1, 0, width_cells - 1)
		var max_y := clampi(int(ceil(blocked_rect.end.y / cell_size)) - 1, 0, height_cells - 1)
		for y in range(min_y, max_y + 1):
			for x in range(min_x, max_x + 1):
				var cell := Vector2i(x, y)
				if not cells.has(cell):
					cells.append(cell)
	return cells
