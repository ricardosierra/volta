class_name PauseScreen
extends Screen

## Pausa da partida (docs/ui/screens.md): Retomar é a ação dominante; reiniciar, configurar e
## sair ficam abaixo. Congela via SceneTree.paused — o PausedState da FSM também congela; as
## duas camadas são redundantes de propósito (jogo real e testes sem SceneTree).

signal resume_requested
signal restart_requested
signal settings_requested
signal quit_requested

const VEIL_ALPHA: float = 0.80


func on_pushed(_args: Dictionary = {}) -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func on_popped() -> void:
	get_tree().paused = false


func handle_back_button() -> bool:
	resume_requested.emit()
	return true


func _build_ui() -> void:
	var colors := palette()
	var panel := MenuPanel.new(colors, VEIL_ALPHA, 8.0)
	add_child(panel)
	panel.label(tr("pause_titulo"), 32.0, colors.text_main, display_font())
	panel.gap(4.0)
	panel.button("ResumeButton", tr("pause_continuar"), VButton.Variant.PRIMARY, colors, 72.0, 22.0) \
			.pressed.connect(func() -> void: resume_requested.emit())
	panel.button("RestartButton", tr("pause_restart"), VButton.Variant.SECONDARY, colors) \
			.pressed.connect(func() -> void: restart_requested.emit())
	panel.button("SettingsButton", tr("menu_settings"), VButton.Variant.SECONDARY, colors) \
			.pressed.connect(func() -> void: settings_requested.emit())
	panel.button("QuitButton", tr("pause_desistir"), VButton.Variant.GHOST, colors) \
			.pressed.connect(func() -> void: quit_requested.emit())
