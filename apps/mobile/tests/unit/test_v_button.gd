extends GutTest

func test_v_button_uses_design_system_minimum_height() -> void:
	var button := VButton.new()
	button.custom_minimum_size = Vector2(320.0, 0.0)
	add_child_autofree(button)

	assert_eq(button.custom_minimum_size.x, 320.0)
	assert_almost_eq(button.custom_minimum_size.y, DesignUnits.to_units(VButton.MIN_HEIGHT_DP), 0.01)


func test_v_button_preserves_larger_custom_height() -> void:
	var button := VButton.new()
	button.custom_minimum_size = Vector2(320.0, 200.0)
	add_child_autofree(button)

	assert_eq(button.custom_minimum_size, Vector2(320.0, 200.0))
