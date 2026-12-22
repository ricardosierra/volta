class_name TerritorySurface
extends MeshInstance3D

## Piso e território da arena num só quad (assets/shaders/territory_3d.gdshader).
##
## A grade vira uma textura RGBA de 1 texel por célula: dono atual, dono anterior e o
## instante da troca. O shader anima a captura sozinho; aqui só se escreve o que mudou, e só
## quando muda. Substitui a versão que recriava um cubo por célula a cada Seal.

const SHADER_PATH: String = "res://assets/shaders/territory_3d.gdshader"
const SLAB_HEIGHT: float = 0.45
## Captura: do ponto de fechamento para fora (game-feel.md, "Preenchimento do Seal").
const REVEAL_SEC: float = 0.28
## Morte: o Claim se desfaz célula a célula (game-feel.md, "Dissolução na morte").
const DISSOLVE_SEC: float = 0.45
const CLOCK_HZ: float = 120.0
const CLOCK_WRAP: int = 65536
## O instante cabe em 16 bits (546 s). Antes de dar a volta, os antigos são renovados.
const REBASE_EVERY_SEC: float = 240.0

var _grid: TerritoryGrid
var _material: ShaderMaterial
var _texture: ImageTexture
var _shown: PackedByteArray
var _state: PackedByteArray
var _clock: float = 1.0
var _last_rebase: float = 1.0


func setup(grid: TerritoryGrid, palette: ThemePalette, detail: float = 1.0) -> void:
	_grid = grid
	var plane := PlaneMesh.new()
	plane.size = Vector2(grid.width, grid.height)
	mesh = plane
	position.y = SLAB_HEIGHT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER_PATH) as Shader
	_material.set_shader_parameter("grid_size", Vector2(grid.width, grid.height))
	_material.set_shader_parameter("slab_height", SLAB_HEIGHT)
	_material.set_shader_parameter("colors_tex", _palette_texture(palette))
	_material.set_shader_parameter("color_count", palette.player_colors.size())
	_material.set_shader_parameter("floor_color", palette.field_floor)
	_material.set_shader_parameter("grid_color", palette.primary)
	_material.set_shader_parameter("blocked_color", palette.field_block)
	_material.set_shader_parameter("heat_color", palette.danger)
	_material.set_shader_parameter("detail", detail)
	material_override = _material
	_reset_state()


## Escreve o estado inteiro sem animação (começo de partida).
func _reset_state() -> void:
	_shown = _grid.owner_snapshot()
	_state = PackedByteArray()
	_state.resize(_shown.size() * 4)
	for index in range(_shown.size()):
		_state[index * 4] = _shown[index]
		_state[index * 4 + 1] = _shown[index]
	_texture = ImageTexture.create_from_image(_image())
	_material.set_shader_parameter("state_tex", _texture)


func advance(delta: float) -> void:
	_clock += delta
	_material.set_shader_parameter("time_sec", _clock)
	_material.set_shader_parameter("clock_ticks", fmod(_clock * CLOCK_HZ, float(CLOCK_WRAP)))
	if _clock - _last_rebase > REBASE_EVERY_SEC:
		_rebase()


func set_detail(amount: float) -> void:
	_material.set_shader_parameter("detail", amount)


func set_beat(amount: float) -> void:
	_material.set_shader_parameter("beat", amount)


## `cell` é a posição do Runner do jogador, em células.
func set_lamp(cell: Vector2, color: Color) -> void:
	_material.set_shader_parameter("lamp_cell", cell)
	_material.set_shader_parameter("lamp_color", color)


func set_heat(amount: float) -> void:
	_material.set_shader_parameter("heat", amount)


## Copia para a textura o que mudou desde a última chamada. `origin` é o ponto de onde a
## onda parte, em células; fora do campo (x < 0) as células trocam em ordem aleatória, que é
## como o território de quem morreu se desfaz.
func sync(origin: Vector2) -> void:
	var current := _grid.owner_snapshot()
	var changed := _changed_cells(current)
	if changed.is_empty():
		return
	var delays := _delays(changed, origin)
	for i in range(changed.size()):
		var index := changed[i]
		var ticks := int((_clock + delays[i]) * CLOCK_HZ) % CLOCK_WRAP
		var at := index * 4
		_state[at + 1] = _state[at]
		_state[at] = current[index]
		_state[at + 2] = ticks >> 8
		_state[at + 3] = ticks & 0xFF
	_shown = current
	_texture.update(_image())


## Compara linha a linha (comparação nativa de bytes) e só percorre as que diferem.
func _changed_cells(current: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	var width := _grid.width
	for y in range(_grid.height):
		var start := y * width
		if current.slice(start, start + width) == _shown.slice(start, start + width):
			continue
		for index in range(start, start + width):
			if current[index] != _shown[index]:
				out.append(index)
	return out


func _delays(changed: PackedInt32Array, origin: Vector2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(changed.size())
	if origin.x < 0.0:
		for i in range(changed.size()):
			out[i] = randf() * DISSOLVE_SEC
		return out
	var width := _grid.width
	var farthest := 1.0
	for i in range(changed.size()):
		var cell := Vector2(changed[i] % width, changed[i] / width)
		out[i] = cell.distance_to(origin)
		farthest = maxf(farthest, out[i])
	for i in range(out.size()):
		# ease_out_cubic invertido: a frente sai rápida e freia na borda.
		out[i] = (1.0 - pow(1.0 - out[i] / farthest, 1.0 / 3.0)) * REVEAL_SEC
	return out


func _rebase() -> void:
	_last_rebase = _clock
	var ticks := int((_clock - 60.0) * CLOCK_HZ) % CLOCK_WRAP
	for index in range(_shown.size()):
		_state[index * 4 + 1] = _state[index * 4]
		_state[index * 4 + 2] = ticks >> 8
		_state[index * 4 + 3] = ticks & 0xFF
	_texture.update(_image())


func _image() -> Image:
	return Image.create_from_data(_grid.width, _grid.height, false, Image.FORMAT_RGBA8, _state)


func _palette_texture(palette: ThemePalette) -> ImageTexture:
	var count := maxi(1, palette.player_colors.size())
	var image := Image.create(count, 1, false, Image.FORMAT_RGBA8)
	for index in range(count):
		image.set_pixel(index, 0, palette.player_color(index).srgb_to_linear())
	return ImageTexture.create_from_image(image)
