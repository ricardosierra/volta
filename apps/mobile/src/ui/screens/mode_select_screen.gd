class_name ModeSelectScreen
extends Screen

## Escolha de modo (docs/gameplay/game-modes.md): um botão por modo com nome, o que muda e o
## recorde. Tocar escolhe e volta ao menu.

signal mode_selected(mode_id: String)

const MODES: Array[String] = ["classic", "time_attack", "survival", "domination", "endless"]
const GLYPHS: Dictionary = {
	"classic": VGlyph.Kind.FLAG, "time_attack": VGlyph.Kind.CLOCK, "survival": VGlyph.Kind.BULWARK,
	"domination": VGlyph.Kind.CROWN, "endless": VGlyph.Kind.INFINITY,
}
const VEIL_ALPHA: float = 0.90
const CARD_DP: float = 84.0


func on_pushed(args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var colors := palette()
	var panel := MenuPanel.new(colors, VEIL_ALPHA, 10.0)
	add_child(panel)
	panel.label(tr("modos_titulo"), 28.0, colors.text_main, display_font())
	panel.gap(6.0)
	for mode_id in MODES:
		panel.column.add_child(_card(mode_id, args.get("current", "") == mode_id, args.get("progress")))
	panel.gap(6.0)
	panel.button("CloseButton", tr("menu_voltar"), VButton.Variant.SECONDARY, colors) \
			.pressed.connect(func() -> void: exit_requested.emit())


func handle_back_button() -> bool:
	exit_requested.emit()
	return true


func _card(mode_id: String, selected: bool, progress: PlayerProgress) -> Button:
	var colors := palette()
	var card := Button.new()
	card.name = "Mode_%s" % mode_id
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size.y = DesignUnits.to_units(CARD_DP)
	var box := StyleKit.surface(colors, colors.radius_sm)
	if selected:
		box = StyleKit.outline(colors, colors.primary, colors.radius_sm)
		box.bg_color = colors.tint(colors.primary, 0.12)
	for state in ["normal", "hover"]:
		card.add_theme_stylebox_override(state, box)
	card.add_theme_stylebox_override("pressed", StyleKit.outline(colors, colors.primary, colors.radius_sm))
	card.pressed.connect(func() -> void:
		UiFeedback.tap()
		mode_selected.emit(mode_id))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, DesignUnits.to_int_units(12.0))
	row.add_theme_constant_override("separation", DesignUnits.to_int_units(14.0))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var glyph := VGlyph.new(GLYPHS[mode_id], DesignUnits.to_units(30.0))
	glyph.tint = colors.primary if selected else colors.text_main
	row.add_child(glyph)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_line(texts, tr("modo_%s" % mode_id), 18.0, colors.text_main)
	_line(texts, tr("modo_%s_regra" % mode_id), 13.0, colors.text_muted)
	var best := progress.best_score(mode_id) if progress else 0
	if best > 0:
		_line(texts, tr("menu_recorde") % LocaleFormat.integer(best), 13.0, colors.primary)
	return card


func _line(parent: Control, text: String, size_dp: float, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", DesignUnits.to_int_units(size_dp))
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
