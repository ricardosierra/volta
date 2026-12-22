class_name SettingRow
extends VBoxContainer

## Uma linha de configuração: rótulo e, abaixo, a escolha. Dois formatos — opções lado a lado
## (`choices`) e valor contínuo com número sempre visível (`slider`).

signal picked(value: Variant)

const LABEL_DP: float = 14.0
const OPTION_DP: float = 15.0
const OPTION_HEIGHT_DP: float = 48.0
const SLIDER_STEP: float = 0.05
const SLIDER_LABEL_DP: float = 72.0

var _palette: ThemePalette
var _label: Label


func _init(palette: ThemePalette, text: String) -> void:
	_palette = palette
	add_theme_constant_override("separation", DesignUnits.to_int_units(6.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.text = text
	_label.add_theme_font_size_override("font_size", DesignUnits.to_int_units(LABEL_DP))
	_label.add_theme_color_override("font_color", palette.text_muted)
	add_child(_label)


## `options` é uma lista de pares [valor, texto].
func choices(options: Array, current: Variant) -> SettingRow:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignUnits.to_int_units(6.0))
	add_child(row)
	var group := ButtonGroup.new()
	for option in options:
		var button := Button.new()
		button.text = str(option[1])
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = option[0] == current
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.focus_mode = Control.FOCUS_NONE
		_style_option(button)
		var value: Variant = option[0]
		button.pressed.connect(func() -> void:
			UiFeedback.tap()
			picked.emit(value))
		row.add_child(button)
	return self


## Rótulo, trilho e número na mesma linha.
func slider(current: float) -> SettingRow:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DesignUnits.to_int_units(12.0))
	add_child(row)
	_label.reparent(row, false)
	_label.custom_minimum_size.x = DesignUnits.to_units(SLIDER_LABEL_DP)
	var control := HSlider.new()
	control.max_value = 1.0
	control.step = SLIDER_STEP
	control.value = current
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.custom_minimum_size.y = DesignUnits.to_units(OPTION_HEIGHT_DP)
	control.focus_mode = Control.FOCUS_NONE
	_style_slider(control)
	row.add_child(control)
	var value := Label.new()
	value.custom_minimum_size.x = DesignUnits.to_units(48.0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", DesignUnits.to_int_units(OPTION_DP))
	value.add_theme_color_override("font_color", _palette.text_main)
	value.text = LocaleFormat.percent(current)
	row.add_child(value)
	control.value_changed.connect(func(next: float) -> void:
		value.text = LocaleFormat.percent(next)
		picked.emit(next))
	return self


func _style_option(button: Button) -> void:
	button.custom_minimum_size.y = DesignUnits.to_units(OPTION_HEIGHT_DP)
	button.add_theme_font_size_override("font_size", DesignUnits.to_int_units(OPTION_DP))
	var on := StyleKit.outline(_palette, _palette.primary, _palette.radius_sm)
	on.bg_color = _palette.tint(_palette.primary, 0.14)
	var off := StyleKit.surface(_palette, _palette.radius_sm)
	for state in ["normal", "hover", "disabled"]:
		button.add_theme_stylebox_override(state, off)
	for state in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, on)
	button.add_theme_stylebox_override("focus", StyleKit.empty())
	for role in ["font_color", "font_hover_color"]:
		button.add_theme_color_override(role, _palette.tint(_palette.text_main, 0.75))
	for role in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(role, _palette.text_main)


func _style_slider(control: HSlider) -> void:
	var track := StyleKit.flat(_palette, _palette.tint(_palette.text_main, 0.16), 0)
	track.content_margin_top = DesignUnits.to_units(3.0)
	track.content_margin_bottom = DesignUnits.to_units(3.0)
	control.add_theme_stylebox_override("slider", track)
	var fill := StyleKit.flat(_palette, _palette.primary, 0)
	control.add_theme_stylebox_override("grabber_area", fill)
	control.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := _knob()
	control.add_theme_icon_override("grabber", knob)
	control.add_theme_icon_override("grabber_highlight", knob)


func _knob() -> ImageTexture:
	var side := DesignUnits.to_int_units(20.0)
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var center := Vector2(side, side) * 0.5
	for y in range(side):
		for x in range(side):
			var inside := clampf(center.x - Vector2(x + 0.5, y + 0.5).distance_to(center), 0.0, 1.0)
			image.set_pixel(x, y, _palette.tint(_palette.text_main, inside))
	return ImageTexture.create_from_image(image)
