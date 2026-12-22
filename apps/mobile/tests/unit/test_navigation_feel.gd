extends GutTest

## Referência de tela por orientação, transição de telas e marca.


func test_the_short_side_is_worth_the_same_in_both_orientations() -> void:
	assert_eq(CanvasFit.base_size(Vector2i(1080, 2340)), Vector2i(1080, 1920))
	assert_eq(CanvasFit.base_size(Vector2i(2340, 1080)), Vector2i(1920, 1080))


func test_a_screen_that_leaves_stops_answering_at_once() -> void:
	var stack: ScreenStack = add_child_autofree(ScreenStack.new())
	stack.push(Screen.new())
	var leaving := Screen.new()
	stack.push(leaving)
	stack.pop()
	assert_ne(stack.top(), leaving)
	assert_eq(leaving.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_DISABLED, "o toque já é da tela de baixo")
	await wait_seconds(ScreenStack.LEAVE_SEC + 0.1)
	assert_false(is_instance_valid(leaving), "e ela some da árvore")


func test_menu_reports_what_it_covers() -> void:
	var menu: MainMenuScreen = add_child_autofree(MainMenuScreen.new())
	menu.on_pushed()
	menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	menu.size = Vector2(1080.0, 2340.0)
	assert_gt(menu.covered().y, 0.1, "em pé, as ações ficam embaixo")
	assert_eq(menu.covered().z, 0.0)
	menu.size = Vector2(2340.0, 1080.0)
	assert_gt(menu.covered().z, 0.2, "deitado, vão para a direita")
	assert_eq(menu.covered().y, 0.0)


func test_splash_finishes_once_even_if_skipped() -> void:
	var splash: SplashScreen = add_child_autofree(SplashScreen.new())
	watch_signals(splash)
	splash.on_pushed()
	splash._finish()
	await wait_seconds(1.4)
	assert_signal_emit_count(splash, "finished", 1)


func test_panel_actions_stay_on_screen_in_both_orientations() -> void:
	var panel: MenuPanel = add_child_autofree(MenuPanel.new(ThemePalette.new(), 0.9))
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var action := panel.button("Close", "x", VButton.Variant.PRIMARY, ThemePalette.new(), 60.0, 18.0, panel.footer)
	panel.gap(4000.0)
	for screen in [Vector2(1080.0, 1920.0), Vector2(1920.0, 1080.0)]:
		panel.size = screen
		await wait_process_frames(2)
		var box := action.get_global_rect()
		assert_true(Rect2(panel.global_position, screen).encloses(box), "%s fora de %s" % [box, screen])
	assert_true(panel.is_wide())
