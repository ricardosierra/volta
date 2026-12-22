extends Node

## Compila todos os .gd de src/, tools/ e tests/ num processo só, com os autoloads vivos.
## Equivale a tools/ci/check_all_scripts.sh, que abre um Godot por arquivo.
##
## Uso:
##   godot --headless --path apps/mobile --script tools/dev/launch.gd -- tools/dev/check_scripts.gd [pasta]...
##
## Sai com 1 se algum não compilar. O motivo e a linha aparecem logo acima, no erro do motor.

const DEFAULT_DIRS: PackedStringArray = ["res://src", "res://tools", "res://tests"]


func run(argv: PackedStringArray) -> void:
	var dirs := argv if not argv.is_empty() else DEFAULT_DIRS
	var files: Array[String] = []
	for dir_path in dirs:
		_collect(dir_path if dir_path.begins_with("res://") else "res://" + dir_path, files)
	var broken: Array[String] = []
	for path in files:
		var script := ResourceLoader.load(path) as GDScript
		if script == null or not script.can_instantiate():
			broken.append(path)
	for path in broken:
		print("CHECK_BROKEN ", path)
	print("CHECK_DONE ", files.size(), " scripts, ", broken.size(), " com erro")
	get_tree().quit(1 if not broken.is_empty() else 0)


func _collect(dir_path: String, out: Array[String]) -> void:
	for sub in DirAccess.get_directories_at(dir_path):
		_collect(dir_path.path_join(sub), out)
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd"):
			out.append(dir_path.path_join(file))
