extends GutTest

## Toda chave usada em `tr("...")` existe nos dois idiomas. Chave faltando aparece crua na
## tela do jogador.

const CSV: Dictionary = {"pt_BR": "res://resources/i18n/pt_BR.csv", "en": "res://resources/i18n/en.csv"}


func _keys(path: String) -> Dictionary:
	var out: Dictionary = {}
	var file := FileAccess.open(path, FileAccess.READ)
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() >= 2:
			out[line[0]] = line[1]
	return out


func _scripts(dir_path: String, out: Array[String]) -> void:
	for sub in DirAccess.get_directories_at(dir_path):
		_scripts(dir_path.path_join(sub), out)
	for file in DirAccess.get_files_at(dir_path):
		if file.ends_with(".gd"):
			out.append(dir_path.path_join(file))


func test_every_literal_key_is_translated() -> void:
	var files: Array[String] = []
	_scripts("res://src", files)
	var pattern := RegEx.create_from_string("\\btr\\(\"([a-z0-9_]+)\"\\)")
	for locale in CSV:
		var keys := _keys(CSV[locale])
		for path in files:
			for found in pattern.search_all(FileAccess.get_file_as_string(path)):
				assert_true(keys.has(found.get_string(1)), "%s: falta '%s' (%s)" % [locale, found.get_string(1), path])


func test_both_languages_have_the_same_keys() -> void:
	assert_eq(_keys(CSV["pt_BR"]).keys(), _keys(CSV["en"]).keys())


func test_composed_keys_exist() -> void:
	var keys := _keys(CSV["en"])
	for mode_id in ModeSelectScreen.MODES:
		assert_true(keys.has("modo_%s" % mode_id) and keys.has("modo_%s_regra" % mode_id))
	for bonus in ["double_seal", "triple_seal", "claim_streak", "break_streak", "risk", "close_call", "mega_seal", "cut", "squeeze"]:
		assert_true(keys.has("bonus_" + bonus))
	for cause in ["time", "domination", "last_man_standing", "player_eliminated", "abandon"]:
		assert_true(keys.has("results_causa_" + cause))
	for power in ["bulwark", "overdrive", "arc_guard", "pulse", "amplify"]:
		assert_true(keys.has("powerup_" + power))
