extends GutTest

## O que a loja e as licenças exigem dentro do app.


func _open() -> AboutScreen:
	var screen := AboutScreen.new()
	add_child_autofree(screen)
	screen.on_pushed()
	return screen


func test_shows_the_version_and_the_privacy_link() -> void:
	var screen := _open()
	assert_not_null(screen.find_child("PrivacyButton", true, false))
	assert_true(AboutScreen.PRIVACY_URL.begins_with("https://"))
	var texts := screen.find_children("*", "Label", true, false).map(func(node: Node) -> String: return (node as Label).text)
	assert_true(texts.any(func(text: String) -> bool: return text.contains(Build.version())))


func test_licenses_have_the_full_text() -> void:
	var sections := _open().license_sections()
	assert_string_contains(sections[0][1], "SIL OPEN FONT LICENSE")
	assert_string_contains(sections[1][1], "Permission is hereby granted")
	for section in sections:
		assert_false(str(section[1]).is_empty(), "licença sem texto: %s" % section[0])


func test_licenses_button_expands_the_list() -> void:
	var screen := _open()
	var before := screen.find_children("*", "Label", true, false).size()
	(screen.find_child("LicensesButton", true, false) as Button).pressed.emit()
	assert_gt(screen.find_children("*", "Label", true, false).size(), before + 4)


func test_back_button_closes() -> void:
	var screen := _open()
	watch_signals(screen)
	assert_true(screen.handle_back_button())
	assert_signal_emitted(screen, "exit_requested")


func test_settings_opens_about_and_returns() -> void:
	var stack := ScreenStack.new()
	add_child_autofree(stack)
	var settings := SettingsScreen.new()
	stack.push(settings)
	(settings.find_child("AboutButton", true, false) as Button).pressed.emit()
	var about := stack.get_child(stack.get_child_count() - 1) as AboutScreen
	assert_not_null(about)
