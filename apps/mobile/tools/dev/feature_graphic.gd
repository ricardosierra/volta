extends Node

## Gera a arte de destaque da Google Play (1024 × 500) com o próprio jogo: a partida de fundo
## do menu e a marca. Sem ilustração, para a loja não mostrar o que o jogo não tem.
##
## Uso: launch.gd -- tools/dev/feature_graphic.gd <saida.png> [segundos] [seed]
## Rode com --fixed-fps 30 e um HOME descartável.

const KEEP_MAIN_SCENE: bool = true
const SIZE := Vector2i(1024, 500)
const DEFAULT_SEC: float = 6.0
## Tamanho da marca em relação à altura da imagem.
const MARK_HEIGHT: float = 0.25


func run(argv: PackedStringArray) -> void:
	var seconds := float(argv[1]) if argv.size() > 1 else DEFAULT_SEC
	seed(int(argv[2]) if argv.size() > 2 else 7)
	SceneManager.app_paused.connect(func() -> void: get_tree().paused = false)
	get_tree().paused = false
	AppSettings.set_value("quality_tier", "high")
	PlayerProgress.new(SaveManager).mark_tutorial_done()
	get_tree().root.borderless = true
	DisplayServer.window_set_size(SIZE)
	get_tree().root.size = SIZE
	while get_tree().current_scene == null:
		await get_tree().process_frame
	get_tree().reload_current_scene()
	await get_tree().process_frame
	while get_tree().root.find_child("PlayButton", true, false) == null:
		await get_tree().process_frame
	var root := get_tree().current_scene
	(root.get("screen_stack") as Control).hide()
	var session := root.get("_session") as PlaySession
	session.view.camera.set_hud_insets(0.0, 0.0, 0.0)
	_add_mark()
	for _frame in range(int(seconds * 30.0)):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_tree().root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(argv[0])
	print("FEATURE_GRAPHIC ", argv[0], " ", image.get_size())
	get_tree().quit(0)


func _add_mark() -> void:
	var fonts := ThemeService.new()
	fonts.load_theme()
	var layer := CanvasLayer.new()
	add_child(layer)
	var mark := BrandMark.new()
	layer.add_child(mark)
	var canvas := get_viewport().get_visible_rect().size
	var size_dp := canvas.y * MARK_HEIGHT / BrandMark.CAP / DesignUnits.to_units(1.0)
	mark.setup(fonts.palette(), fonts.display_font(), size_dp, "VOLTA")
	mark.size = Vector2(canvas.x, mark.custom_minimum_size.y)
	mark.position = Vector2(0.0, (canvas.y - mark.size.y) * 0.5)
