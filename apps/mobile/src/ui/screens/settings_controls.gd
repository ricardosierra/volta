class_name SettingsControls
extends Screen

## Tela de test drive de controles (MOVE-007, docs/gameplay/controls.md — "o test drive é
## obrigatório"). Empilhada por MatchScreen sobre a partida em andamento: a simulação
## continua rodando por baixo, então trocar de esquema aqui já é o test drive ao vivo — não
## precisa de uma mini-arena separada nesta fase (isso é polimento de Fase 7).

signal driver_changed(new_driver: InputDriver)

## Opacidade do véu que separa o overlay do que está atrás.
const OVERLAY_ALPHA: float = 0.88

func on_pushed(_args: Dictionary = {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func handle_back_button() -> bool:
	exit_requested.emit()
	return true

func _build_ui() -> void:
	var colors := palette()

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Véu do overlay: o papel `overlay_dim` do tema sobre o fundo profundo
	# (design-system.md §1 "Elevação").
	dimmer.color = colors.tint(colors.background, OVERLAY_ALPHA)
	add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	center.add_child(vbox)

	var title := Label.new()
	title.text = tr("controles_titulo")
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", colors.text_main)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var btn_swipe := VButton.new()
	btn_swipe.text = tr("controles_swipe")
	btn_swipe.pressed.connect(func(): driver_changed.emit(SwipeDriver.new()))
	vbox.add_child(btn_swipe)

	var btn_joy := VButton.new()
	btn_joy.text = tr("controles_joystick")
	btn_joy.pressed.connect(func(): driver_changed.emit(JoystickDriver.new()))
	vbox.add_child(btn_joy)

	var btn_rel := VButton.new()
	btn_rel.text = tr("controles_relativo")
	btn_rel.pressed.connect(func(): driver_changed.emit(RelativeDriver.new()))
	vbox.add_child(btn_rel)

	var btn_close := VButton.new()
	btn_close.text = tr("controles_fechar")
	btn_close.pressed.connect(func(): exit_requested.emit())
	vbox.add_child(btn_close)
