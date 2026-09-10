class_name SafeAreaContainer
extends MarginContainer

## Wrapper obrigatório de toda tela (docs/ui/design-system.md §2). As margens saem de
## `SafeArea`, que converte o recorte do sistema para unidades da viewport e ignora o que
## em desktop é área de trabalho, não notch — usar o número cru punha 1292 unidades de
## margem no topo num Mac.

func _ready() -> void:
	get_tree().get_root().size_changed.connect(_on_size_changed)
	_apply_safe_area()

func _on_size_changed() -> void:
	_apply_safe_area()

func _apply_safe_area() -> void:
	var insets := SafeArea.insets(get_viewport())
	add_theme_constant_override("margin_left", int(insets.x))
	add_theme_constant_override("margin_top", int(insets.y))
	add_theme_constant_override("margin_right", int(insets.z))
	add_theme_constant_override("margin_bottom", int(insets.w))
