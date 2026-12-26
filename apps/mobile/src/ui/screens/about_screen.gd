class_name AboutScreen
extends Screen

## Versão, política de privacidade e licenças. A loja exige o link da política dentro do app;
## a licença do Godot (MIT) e a da fonte (OFL) exigem que o texto acompanhe o jogo.

const VEIL_ALPHA: float = 0.94
const PRIVACY_URL: String = "https://github.com/ricagames-studio/volta/blob/master/docs/legal/privacy-policy.md"
## `.txt` não é recurso do Godot: só entra no pacote pelo `include_filter` do preset.
const FONT_LICENSE_PATH: String = "res://assets/fonts/saira_OFL.txt"

var _panel: MenuPanel


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Abre também por cima da pausa, com a árvore congelada.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	var colors := palette()
	_panel = MenuPanel.new(colors, VEIL_ALPHA, 12.0)
	add_child(_panel)
	_panel.label(tr("sobre_titulo"), 28.0, colors.text_main, display_font())
	_panel.label(tr("sobre_versao") % Build.version(), 16.0, colors.text_main)
	_panel.label(tr("sobre_dados"), 14.0, colors.text_muted)
	_panel.button("PrivacyButton", tr("sobre_privacidade"), VButton.Variant.SECONDARY, colors) \
			.pressed.connect(func() -> void: OS.shell_open(PRIVACY_URL))
	var licenses := _panel.button("LicensesButton", tr("sobre_licencas"), VButton.Variant.SECONDARY, colors)
	licenses.pressed.connect(func() -> void:
		licenses.hide()
		_show_licenses())
	_panel.button("CloseButton", tr("menu_voltar"), VButton.Variant.PRIMARY, colors, 60.0, 18.0, _panel.footer) \
			.pressed.connect(func() -> void: exit_requested.emit())


func handle_back_button() -> bool:
	exit_requested.emit()
	return true


func _show_licenses() -> void:
	for section in license_sections():
		_text(section[0], 16.0, palette().text_main)
		_text(section[1], 11.0, palette().text_muted)


## Pares [título, texto], na ordem em que aparecem. O texto das licenças não se traduz.
func license_sections() -> Array[Array]:
	var sections: Array[Array] = [
		["Saira", FileAccess.get_file_as_string(FONT_LICENSE_PATH)],
		["Godot Engine", Engine.get_license_text()],
		[tr("sobre_componentes"), _components()],
	]
	var texts: Dictionary = Engine.get_license_info()
	for license_name: String in texts:
		sections.append([license_name, str(texts[license_name])])
	return sections


func _components() -> String:
	var lines := PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		for part: Dictionary in component["parts"]:
			lines.append("%s: © %s (%s)" % [component["name"], ", ".join(part["copyright"]), part["license"]])
	return "\n".join(lines)


func _text(text: String, size_dp: float, color: Color) -> void:
	_panel.label(text, size_dp, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
