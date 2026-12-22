class_name VGlyph
extends Control

## Ícones do jogo, desenhados em vetor (docs/art/art-direction.md §7: "tudo é vetorial ou
## procedural"). Um traço só para todos: mesma espessura relativa, mesma folga, uma cor.
##
## Também servem à HUD por função estática (`draw_glyph`), que desenha em qualquer CanvasItem.

enum Kind {
	NONE, PAUSE, PLAY, GEAR, BACK, SOUND, MUSIC, HOME, REPLAY, CHECK, LOCK, SWIPE, STICK, STEER,
	UP, DOWN, BULWARK, OVERDRIVE, ARC_GUARD, PULSE, AMPLIFY, DRAG_FIELD, CROWN, TROPHY, CLOCK, FLAG, SKULL, INFINITY,
}

const STROKE: float = 0.105

@export var kind: Kind = Kind.NONE:
	set(value):
		kind = value
		queue_redraw()

@export var tint: Color = Color.WHITE:
	set(value):
		tint = value
		queue_redraw()


func _init(glyph: Kind = Kind.NONE, side: float = 0.0) -> void:
	kind = glyph
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side > 0.0:
		custom_minimum_size = Vector2(side, side)


func _draw() -> void:
	var side := minf(size.x, size.y)
	draw_glyph(self, kind, size * 0.5, side * 0.5, tint)


static func for_power_up(id: String) -> Kind:
	match id:
		"bulwark": return Kind.BULWARK
		"overdrive": return Kind.OVERDRIVE
		"arc_guard": return Kind.ARC_GUARD
		"pulse": return Kind.PULSE
		"amplify": return Kind.AMPLIFY
		"drag_field": return Kind.DRAG_FIELD
	return Kind.NONE


## `center` e `radius` em unidades do CanvasItem de destino.
static func draw_glyph(on: CanvasItem, glyph: Kind, center: Vector2, radius: float, color: Color) -> void:
	var width := maxf(1.5, radius * 2.0 * STROKE)
	for shape in _shapes(glyph):
		var points := PackedVector2Array()
		for point in (shape["p"] as PackedVector2Array):
			points.append(center + point * radius)
		if bool(shape.get("fill", false)):
			on.draw_colored_polygon(points, color)
		else:
			on.draw_polyline(points, color, width, true)


static func _shapes(glyph: Kind) -> Array[Dictionary]:
	match glyph:
		Kind.PAUSE:
			return [_rect(-0.52, -0.62, 0.32, 1.24), _rect(0.20, -0.62, 0.32, 1.24)]
		Kind.PLAY:
			return [_fill([-0.45, -0.68, 0.72, 0.0, -0.45, 0.68])]
		Kind.GEAR:
			return _gear()
		Kind.BACK:
			return [_line([0.28, -0.62, -0.38, 0.0, 0.28, 0.62])]
		Kind.SOUND:
			return [_fill([-0.75, -0.25, -0.42, -0.25, -0.05, -0.6, -0.05, 0.6, -0.42, 0.25, -0.75, 0.25]),
				_arc(-0.05, 0.0, 0.42, -0.9, 0.9), _arc(-0.05, 0.0, 0.76, -0.9, 0.9)]
		Kind.MUSIC:
			return [_line([-0.28, 0.5, -0.28, -0.6, 0.55, -0.75, 0.55, 0.36]),
				_disc(-0.46, 0.52, 0.2), _disc(0.37, 0.38, 0.2)]
		Kind.HOME:
			return [_line([-0.72, 0.0, 0.0, -0.66, 0.72, 0.0]), _line([-0.5, 0.0, -0.5, 0.62, 0.5, 0.62, 0.5, 0.0])]
		Kind.REPLAY:
			return [_arc(0.0, 0.04, 0.62, -0.9, 4.1), _fill([0.12, -0.95, 0.12, -0.25, 0.62, -0.62])]
		Kind.CHECK:
			return [_line([-0.58, 0.05, -0.15, 0.48, 0.62, -0.45])]
		Kind.LOCK:
			return [_rect(-0.5, -0.08, 1.0, 0.72), _arc(0.0, -0.08, 0.34, PI, TAU)]
		Kind.CLOCK:
			return [_arc(0.0, 0.0, 0.7, 0.0, TAU), _line([0.0, -0.4, 0.0, 0.0, 0.3, 0.18])]
		Kind.FLAG:
			return [_line([-0.45, 0.75, -0.45, -0.72]), _fill([-0.45, -0.72, 0.62, -0.36, -0.45, 0.02])]
		Kind.SKULL:
			return [_line([-0.55, -0.55, 0.55, 0.55]), _line([0.55, -0.55, -0.55, 0.55])]
		Kind.INFINITY:
			return [_arc(-0.4, 0.0, 0.34, 0.6, TAU - 0.6), _arc(0.4, 0.0, 0.34, PI + 0.6, PI + TAU - 0.6),
				_line([-0.12, 0.19, 0.12, -0.19]), _line([-0.12, -0.19, 0.12, 0.19])]
		Kind.CROWN, Kind.TROPHY:
			return [_fill([-0.72, 0.5, -0.8, -0.42, -0.34, -0.02, 0.0, -0.62, 0.34, -0.02, 0.8, -0.42, 0.72, 0.5])]
		_:
			return _control_shapes(glyph)


static func _control_shapes(glyph: Kind) -> Array[Dictionary]:
	match glyph:
		Kind.UP:
			return [_fill([0.0, -0.5, 0.56, 0.42, -0.56, 0.42])]
		Kind.DOWN:
			return [_fill([0.0, 0.5, -0.56, -0.42, 0.56, -0.42])]
		Kind.SWIPE:
			return [_line([-0.75, 0.3, 0.35, 0.3]), _fill([0.25, -0.02, 0.8, 0.3, 0.25, 0.62]), _disc(-0.45, -0.38, 0.2)]
		Kind.STICK:
			return [_arc(0.0, 0.0, 0.75, 0.0, TAU), _disc(0.2, -0.2, 0.3)]
		Kind.STEER:
			return [_arc(0.0, 0.3, 0.72, PI + 0.25, TAU - 0.25), _fill([0.42, 0.0, 0.98, -0.08, 0.76, 0.46]),
				_fill([-0.42, 0.0, -0.98, -0.08, -0.76, 0.46])]
		_:
			return _power_shapes(glyph)


static func _power_shapes(glyph: Kind) -> Array[Dictionary]:
	match glyph:
		Kind.BULWARK:
			return [_line([0.0, -0.78, 0.62, -0.5, 0.56, 0.2, 0.0, 0.78, -0.56, 0.2, -0.62, -0.5, 0.0, -0.78])]
		Kind.OVERDRIVE:
			return [_line([-0.6, -0.55, -0.05, 0.0, -0.6, 0.55]), _line([0.05, -0.55, 0.6, 0.0, 0.05, 0.55])]
		Kind.ARC_GUARD:
			return [_arc(0.0, 0.35, 0.75, PI, TAU), _line([-0.75, 0.35, -0.75, 0.6]), _line([0.75, 0.35, 0.75, 0.6]),
				_disc(0.0, 0.35, 0.18)]
		Kind.PULSE:
			return [_disc(0.0, 0.0, 0.16), _arc(0.0, 0.0, 0.42, 0.0, TAU), _arc(0.0, 0.0, 0.75, 0.0, TAU)]
		Kind.AMPLIFY:
			return [_line([0.0, -0.7, 0.0, 0.7]), _line([-0.7, 0.0, 0.7, 0.0]), _line([-0.42, -0.42, 0.42, 0.42]),
				_line([0.42, -0.42, -0.42, 0.42])]
		Kind.DRAG_FIELD:
			return [_line([-0.7, -0.4, 0.7, -0.4]), _line([-0.45, 0.0, 0.45, 0.0]), _line([-0.2, 0.4, 0.2, 0.4])]
	return []


static func _gear() -> Array[Dictionary]:
	var points: Array[float] = []
	for tooth in range(8):
		for corner in [[-0.26, 0.58], [-0.17, 0.80], [0.17, 0.80], [0.26, 0.58]]:
			var angle := TAU * float(tooth) / 8.0 + float(corner[0])
			points.append(cos(angle) * float(corner[1]))
			points.append(sin(angle) * float(corner[1]))
	points.append(points[0])
	points.append(points[1])
	return [_line(points), _arc(0.0, 0.0, 0.26, 0.0, TAU)]


static func _points(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for index in range(0, flat.size(), 2):
		out.append(Vector2(float(flat[index]), float(flat[index + 1])))
	return out


static func _line(flat: Array) -> Dictionary:
	return {"p": _points(flat)}


static func _fill(flat: Array) -> Dictionary:
	return {"p": _points(flat), "fill": true}


static func _rect(x: float, y: float, w: float, h: float) -> Dictionary:
	return _fill([x, y, x + w, y, x + w, y + h, x, y + h])


static func _arc(x: float, y: float, radius: float, from: float, to: float) -> Dictionary:
	var out := PackedVector2Array()
	for step in range(25):
		var angle := lerpf(from, to, float(step) / 24.0)
		out.append(Vector2(x, y) + Vector2(cos(angle), sin(angle)) * radius)
	return {"p": out}


static func _disc(x: float, y: float, radius: float) -> Dictionary:
	var out := PackedVector2Array()
	for step in range(16):
		var angle := TAU * float(step) / 16.0
		out.append(Vector2(x, y) + Vector2(cos(angle), sin(angle)) * radius)
	return {"p": out, "fill": true}
