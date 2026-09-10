class_name RunnerView
extends InterpolatedVisual

## Representação visual de um Runner. Estende InterpolatedVisual (o componente único de
## interpolação de ADR-0014) em vez de reimplementar prev/curr — amostra Runner.state a
## cada _physics_process (mesma cadência da simulação) e deixa a interpolação para o
## _process() herdado.

var runner: Runner
var loadout: Loadout
var sprite: Sprite2D
var body_color: Color = Color.WHITE
var _runner_id: int = 0
var _elapsed: float = 0.0
var _palette: ThemePalette

const DEFAULT_TEXTURE_PATH: String = "res://assets/sprites/runner_default.png"
const DEFAULT_SHADER_PATH: String = "res://assets/shaders/runner.gdshader"
const RUNNER_DIAMETER: float = 36.0
const MARK_RADIUS: float = 7.0

func _ready() -> void:
	super._ready()
	sprite = Sprite2D.new()
	sprite.texture = load(DEFAULT_TEXTURE_PATH) as Texture2D
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = -1
	sprite.scale = Vector2.ONE * RUNNER_DIAMETER / float(sprite.texture.get_width())
	add_child(sprite)
	_apply_sprite_material(DEFAULT_SHADER_PATH)
	queue_redraw()


## Injetado pelo RunnerViewSpawner antes de configure_for_runner().
func set_palette(palette: ThemePalette) -> void:
	_palette = palette


func configure_for_runner(runner_id: int) -> void:
	_runner_id = maxi(0, runner_id)
	# O papel player.N do tema — a mesma cor do Arc, do território e da moldura da HUD.
	body_color = _colors().player_color(_runner_id)
	if sprite:
		_apply_sprite_material(DEFAULT_SHADER_PATH)
	queue_redraw()


func _process(delta: float) -> void:
	super._process(delta)
	_elapsed += delta
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if runner:
		visible = runner.state.fsm_state != RunnerState.State.ELIMINATED
		update_simulation_state(runner.state.position, runner.state.direction.angle())

func apply_cosmetics(l: Loadout, catalog: Catalog) -> void:
	loadout = l
	var skin_id := loadout.get_equipped(CosmeticItem.Type.SKIN)
	var item := catalog.get_item(skin_id)

	if item and item.texture_path:
		var texture := load(item.texture_path) as Texture2D
		if texture:
			sprite.texture = texture
	if sprite.texture:
		sprite.scale = Vector2.ONE * RUNNER_DIAMETER / float(sprite.texture.get_width())
	_apply_sprite_material(item.shader_path if item and item.shader_path else DEFAULT_SHADER_PATH)
	queue_redraw()


func _apply_sprite_material(shader_path: String) -> void:
	if not sprite:
		return
	var mat := ShaderMaterial.new()
	mat.shader = load(shader_path) as Shader
	mat.set_shader_parameter("tint_color", body_color)
	sprite.material = mat

func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_elapsed * 5.0 + float(_runner_id))
	var halo_radius := 19.0 + pulse * 2.0
	draw_circle(Vector2.ZERO, halo_radius, Color(body_color, 0.06 + pulse * 0.04))
	draw_arc(Vector2.ZERO, 19.0, 0.0, TAU, 32, Color(body_color, 0.35), 1.5)

	var marker_shape := RunnerMark.for_runner(_runner_id)
	var points := RunnerMark.points(marker_shape)
	var marker := PackedVector2Array()
	for point in points:
		marker.append(point * MARK_RADIUS)
	draw_colored_polygon(marker, Color(body_color, 0.94))
	var outline := marker.duplicate()
	outline.append(marker[0])
	draw_polyline(outline, Color.WHITE, 1.25, true)


## Os papéis de cor do tema. Sem injeção — num teste que instancia a view sozinha — cai no
## ThemePalette padrão, cujos valores são os mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
