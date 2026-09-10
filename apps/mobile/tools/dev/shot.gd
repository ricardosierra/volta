extends SceneTree

## Captura de tela do jogo rodando de verdade.
##
## Existe porque a regra de enquadramento da pasta Jogos cobra prova visual: "confira com
## captura de tela antes de dar por pronto — 'deve estar bom' não vale". Teste verde diz que
## o código roda; só a captura diz que a tela está certa.
##
## Uso:
##   godot --path apps/mobile --script tools/dev/shot.gd -- <saida.png> [quadros] [w] [h] [play]
##
## Passando `play` como quinto argumento a ferramenta aperta o botão JOGAR depois de metade
## dos quadros e captura a partida rodando, não o menu.
##
## Não usa --headless: sem rasterizador a textura da raiz volta vazia.

const DEFAULT_FRAMES: int = 90
const DEFAULT_WIDTH: int = 540
const DEFAULT_HEIGHT: int = 960


func _initialize() -> void:
	var argv := OS.get_cmdline_user_args()
	if argv.is_empty():
		push_error("uso: -- <saida.png> [quadros] [largura] [altura]")
		quit(1)
		return

	var out_path: String = argv[0]
	var frames: int = int(argv[1]) if argv.size() > 1 else DEFAULT_FRAMES
	var width: int = int(argv[2]) if argv.size() > 2 else DEFAULT_WIDTH
	var height: int = int(argv[3]) if argv.size() > 3 else DEFAULT_HEIGHT

	# Só a JANELA muda de tamanho. A resolução lógica continua sendo a do projeto
	# (1080×1920): trocá-la por 540×960 encolheria o espaço em que a UI foi desenhada pela
	# metade, e um VBox de 640 passaria a vazar pela lateral — um defeito da captura, não
	# do jogo.
	var base := Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 1080)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 1920))
	)
	DisplayServer.window_set_size(Vector2i(width, height))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = base
	root.size = Vector2i(width, height)

	var start_match: bool = argv.size() > 4 and argv[4] == "play"

	# O Bootstrap (autoload) troca para a cena principal sozinho: basta esperar os quadros.
	var press_at: int = frames / 2
	for index in range(frames):
		if start_match and index == press_at:
			_press_play()
		await process_frame
	await RenderingServer.frame_post_draw

	var image := root.get_texture().get_image()
	var dir := out_path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	image.save_png(out_path)
	print("SHOT_OK %s %dx%d" % [out_path, image.get_width(), image.get_height()])
	quit(0)


## Aperta o JOGAR do menu percorrendo a árvore: a ferramenta não conhece o grafo de telas,
## só o nome do nó que o MainMenuScreen dá ao botão.
func _press_play() -> void:
	var pending: Array[Node] = [root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node.name == "PlayButton" and node is BaseButton:
			(node as BaseButton).pressed.emit()
			return
		for child in node.get_children():
			pending.append(child)
	push_warning("shot: nenhum nó 'PlayButton' na árvore")
