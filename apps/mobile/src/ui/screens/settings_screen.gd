class_name SettingsScreen
extends Screen

## Configurações: controle, som, vibração, movimento, cores, gráficos e idioma. Cada escolha
## vale na hora e fica gravada (AppSettings e PlayerPreferences); não existe botão "salvar".

const VEIL_ALPHA: float = 0.94


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Abre por cima da pausa, com a árvore congelada.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func handle_back_button() -> bool:
	exit_requested.emit()
	return true


func _build_ui() -> void:
	for child in get_children():
		child.queue_free()
	var colors := palette()
	var panel := MenuPanel.new(colors, VEIL_ALPHA, 11.0)
	add_child(panel)
	panel.label(tr("menu_settings"), 28.0, colors.text_main, display_font())
	_controls(panel, colors)
	_sound(panel, colors)
	_comfort(panel, colors)
	_look(panel, colors)
	panel.button("AboutButton", tr("sobre_titulo"), VButton.Variant.SECONDARY, colors, 52.0, 16.0) \
			.pressed.connect(_open_about)
	panel.button("CloseButton", tr("controles_fechar"), VButton.Variant.PRIMARY, colors, 60.0, 18.0, panel.footer) \
			.pressed.connect(func() -> void: exit_requested.emit())


## As Configurações abrem do menu e da pausa; a tela Sobre sobe na mesma pilha.
func _open_about() -> void:
	var stack := get_parent() as ScreenStack
	if stack == null:
		return
	var about := AboutScreen.new()
	about.exit_requested.connect(func() -> void: stack.pop())
	stack.push(about)


func _controls(panel: MenuPanel, colors: ThemePalette) -> void:
	var hint := Label.new()
	var schemes := [
		[PlayerPreferences.SCHEME_SWIPE, tr("controles_swipe")],
		[PlayerPreferences.SCHEME_JOYSTICK, tr("controles_joystick")],
		[PlayerPreferences.SCHEME_RELATIVE, tr("controles_relativo")],
	]
	var row := SettingRow.new(colors, tr("controles_titulo")).choices(schemes, PlayerPreferences.control_scheme())
	row.picked.connect(func(value: Variant) -> void:
		PlayerPreferences.set_control_scheme(str(value))
		hint.text = tr("controles_dica_" + str(value)))
	panel.column.add_child(row)
	hint.text = tr("controles_dica_" + PlayerPreferences.control_scheme())
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", DesignUnits.to_int_units(13.0))
	hint.add_theme_color_override("font_color", colors.text_muted)
	row.add_child(hint)


func _sound(panel: MenuPanel, colors: ThemePalette) -> void:
	for entry in [["music", "ajustes_musica"], ["sfx", "ajustes_efeitos"]]:
		var bus: String = entry[0]
		var row := SettingRow.new(colors, tr(entry[1])).slider(AppSettings.volume(bus))
		row.picked.connect(func(value: Variant) -> void: AppSettings.set_volume(bus, float(value)))
		panel.column.add_child(row)


func _comfort(panel: MenuPanel, colors: ThemePalette) -> void:
	var haptics := [["off", tr("ajustes_desligado")], ["light", tr("ajustes_leve")], ["full", tr("ajustes_total")]]
	var row := SettingRow.new(colors, tr("ajustes_vibracao")).choices(haptics, AppSettings.haptics())
	row.picked.connect(func(value: Variant) -> void:
		AppSettings.set_value("haptics", value)
		JogosHaptics.vibrate("light"))
	panel.column.add_child(row)
	var motion := [[false, tr("ajustes_normal")], [true, tr("ajustes_reduzido")]]
	var motion_row := SettingRow.new(colors, tr("ajustes_movimento")).choices(motion, AppSettings.reduced_motion())
	motion_row.picked.connect(func(value: Variant) -> void: AppSettings.set_value("reduced_motion", value))
	panel.column.add_child(motion_row)


func _look(panel: MenuPanel, colors: ThemePalette) -> void:
	var themes := [["neon", tr("cores_neon")], ["colorblind", tr("cores_daltonismo")], ["monochrome", tr("cores_mono")]]
	var row := SettingRow.new(colors, tr("ajustes_cores")).choices(themes, PlayerPreferences.theme_id())
	row.picked.connect(func(value: Variant) -> void:
		PlayerPreferences.set_theme_id(str(value))
		if _theme:
			_theme.load_theme(str(value))
		_build_ui())
	panel.column.add_child(row)
	var tiers := [["auto", tr("graficos_auto")], ["low", tr("graficos_baixo")], ["medium", tr("graficos_medio")], ["high", tr("graficos_alto")]]
	var tier_row := SettingRow.new(colors, tr("ajustes_graficos")).choices(tiers, AppSettings.quality_tier())
	tier_row.picked.connect(func(value: Variant) -> void: AppSettings.set_value("quality_tier", value))
	panel.column.add_child(tier_row)
	var languages: Array = []
	for code in LocaleManager.supported_locales():
		languages.append([code, _language_name(code)])
	var language_row := SettingRow.new(colors, tr("ajustes_idioma")).choices(languages, LocaleManager.get_current_locale())
	language_row.picked.connect(func(value: Variant) -> void:
		LocaleManager.set_locale(str(value))
		_build_ui())
	panel.column.add_child(language_row)


## O nome do idioma escrito nele mesmo.
func _language_name(code: String) -> String:
	var names: Dictionary = ProjectSettings.get_setting("jogos/i18n/locale_names", {})
	return str(names.get(code, code))
