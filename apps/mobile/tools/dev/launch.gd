extends SceneTree

## Lançador das ferramentas de desenvolvimento que usam classes do jogo.
##
## Um script passado em `--script` é compilado ANTES de os autoloads existirem, e qualquer
## classe que cite `Log` ou `Bootstrap` falha com "Identifier not found". Este lançador não
## cita classe nenhuma do jogo: espera um quadro e só então carrega a ferramenta como nó.
##
## Uso:
##   godot [--headless] --path apps/mobile --script tools/dev/launch.gd -- <ferramenta.gd> [args]
##
## A ferramenta é um Node; se tiver `run(args: PackedStringArray)`, é chamada com o resto da
## linha. `keep_main_scene` na ferramenta (const) decide se a cena principal abre junto.


func _initialize() -> void:
	var argv := OS.get_cmdline_user_args()
	if argv.is_empty():
		push_error("uso: -- <ferramenta.gd> [args]")
		quit(1)
		return
	_launch(argv)


func _launch(argv: PackedStringArray) -> void:
	await process_frame
	var script := load("res://%s" % argv[0].trim_prefix("res://")) as GDScript
	if script == null or not script.can_instantiate():
		push_error("ferramenta não carregou: %s" % argv[0])
		quit(1)
		return
	var wants_main: bool = bool(script.get_script_constant_map().get("KEEP_MAIN_SCENE", false))
	if not wants_main and current_scene != null:
		current_scene.queue_free()
		await process_frame
	var tool_node := script.new() as Node
	root.add_child(tool_node)
	tool_node.call("run", argv.slice(1))
