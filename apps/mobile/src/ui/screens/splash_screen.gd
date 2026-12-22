class_name SplashScreen
extends Screen

signal finished


func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = palette().background
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(640.0, 0.0)
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)

	var title := Label.new()
	title.text = tr("splash_titulo")
	title.add_theme_font_size_override("font_size", DesignUnits.to_int_units(64.0))
	title.add_theme_font_override("font", display_font())
	title.add_theme_color_override("font_color", palette().text_main)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate.a = 0.0
	box.add_child(title)

	var tween := create_tween()
	tween.tween_property(title, "modulate:a", 1.0, 0.30)
	tween.tween_interval(0.70)
	tween.tween_callback(_on_splash_done)


func _on_splash_done() -> void:
	finished.emit()
