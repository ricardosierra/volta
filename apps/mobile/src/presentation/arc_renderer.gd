class_name ArcRenderer
extends Line2D

## O Arc é o rastro do Runner: leva a MESMA cor que o corpo dele, o território que ele fecha
## e a moldura da HUD — o papel `player.N` do tema, nunca uma lista local.

const ARC_SHADER_PATH: String = "res://assets/shaders/arc.gdshader"
const MAX_ARC_CELLS: float = 1200.0

var _palette: ThemePalette
var _material: ShaderMaterial
var _elapsed: float = 0.0
var _length_ratio: float = 0.0


func _init() -> void:
	z_index = 2
	width = 8.0
	antialiased = true
	begin_cap_mode = Line2D.LINE_CAP_ROUND
	end_cap_mode = Line2D.LINE_CAP_ROUND
	joint_mode = Line2D.LINE_JOINT_ROUND
	texture_mode = Line2D.LINE_TEXTURE_STRETCH
	default_color = _colors().player_color(0)
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	texture = ImageTexture.create_from_image(img)
	_material = ShaderMaterial.new()
	_material.shader = load(ARC_SHADER_PATH) as Shader
	material = _material


func _process(delta: float) -> void:
	_elapsed += delta
	if _material:
		_material.set_shader_parameter("time", _elapsed)
		_material.set_shader_parameter("length_ratio", _length_ratio)


## Injetado pelo RunnerViewSpawner antes de configure_for_runner().
func set_palette(palette: ThemePalette) -> void:
	_palette = palette


func configure_for_runner(runner_id: int) -> void:
	default_color = _colors().player_color(maxi(0, runner_id))
	if _material:
		_material.set_shader_parameter("arc_color", default_color)


func update_from_tracker(tracker: ArcTracker, space: GridSpace, tip_position: Vector2) -> void:
	clear_points()
	_length_ratio = 0.0
	if not tracker or not space or tracker.length() == 0:
		return
	_length_ratio = clampf(float(tracker.length()) / MAX_ARC_CELLS, 0.0, 1.0)

	for idx in tracker._cells:
		var x := idx % tracker.grid.width
		var y := idx / tracker.grid.width
		add_point(space.cell_to_world_center(Vector2i(x, y)))

	if get_point_count() == 0 or get_point_position(get_point_count() - 1).distance_to(tip_position) > 0.1:
		add_point(tip_position)


## Os papéis de cor do tema. Sem injeção — num teste que instancia o renderer sozinho — cai
## no ThemePalette padrão, cujos valores são os mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
