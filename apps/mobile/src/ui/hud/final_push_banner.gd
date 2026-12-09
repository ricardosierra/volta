class_name FinalPushBanner
extends Control

var label: Label
var _palette: ThemePalette


## Injetado pela tela que monta a HUD.
func set_palette(palette: ThemePalette) -> void:
	_palette = palette
	if is_instance_valid(label):
		label.add_theme_color_override("font_color", _colors().danger)


func _ready() -> void:
	label = Label.new()
	label.text = tr("hud_final_push")
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 48)
	label.add_theme_color_override("font_color", _colors().danger)
	label.hide()
	add_child(label)

func show_banner() -> void:
	label.show()
	var tween := create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 2.0).set_delay(1.0)
	tween.tween_callback(label.hide)
	tween.tween_property(label, "modulate:a", 1.0, 0.0) # Reset


## Os papéis de cor do tema. Sem injeção cai no ThemePalette padrão, cujos valores são os
## mesmos de neon.tres.
func _colors() -> ThemePalette:
	if _palette == null:
		_palette = ThemePalette.new()
	return _palette
