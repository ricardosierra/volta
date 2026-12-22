extends GutTest

## Pausa e resultado: congelar de verdade, emitir os sinais que MatchScreen e root escutam e
## mostrar os números da partida que acabou.

func _find_button(node: Node, text: String) -> Button:
	for child in node.get_children():
		if child is Button and (child as Button).text == text:
			return child
		var found := _find_button(child, text)
		if found:
			return found
	return null

func test_pause_screen_pauses_tree_on_pushed_and_unpauses_on_popped() -> void:
	var pause: PauseScreen = add_child_autofree(PauseScreen.new())
	pause.on_pushed()
	assert_true(get_tree().paused)

	pause.on_popped()
	assert_false(get_tree().paused)

func test_pause_screen_resume_button_emits_resume_requested() -> void:
	var pause: PauseScreen = add_child_autofree(PauseScreen.new())
	pause.on_pushed()
	watch_signals(pause)

	_find_button(pause, TranslationServer.translate("pause_continuar")).pressed.emit()

	assert_signal_emitted(pause, "resume_requested")
	pause.on_popped()

func test_pause_screen_quit_button_emits_quit_requested() -> void:
	var pause: PauseScreen = add_child_autofree(PauseScreen.new())
	pause.on_pushed()
	watch_signals(pause)

	_find_button(pause, TranslationServer.translate("pause_desistir")).pressed.emit()

	assert_signal_emitted(pause, "quit_requested")
	pause.on_popped()

func test_pause_screen_handle_back_button_emits_resume_requested() -> void:
	var pause: PauseScreen = add_child_autofree(PauseScreen.new())
	pause.on_pushed()
	watch_signals(pause)

	assert_true(pause.handle_back_button())
	assert_signal_emitted(pause, "resume_requested")
	pause.on_popped()

func test_results_screen_is_a_screen_and_emits_both_signals() -> void:
	var results: ResultsScreen = add_child_autofree(ResultsScreen.new())
	assert_true(results is Screen, "ResultsScreen precisa estender Screen para ser empilhável")

	results.on_pushed()
	watch_signals(results)

	_find_button(results, TranslationServer.translate("results_play_again")).pressed.emit()
	assert_signal_emitted(results, "play_again_requested")

	_find_button(results, TranslationServer.translate("results_voltar_menu")).pressed.emit()
	assert_signal_emitted(results, "menu_requested")


func test_pause_screen_offers_restart_and_settings() -> void:
	var pause: PauseScreen = add_child_autofree(PauseScreen.new())
	pause.on_pushed()
	watch_signals(pause)
	_find_button(pause, TranslationServer.translate("pause_restart")).pressed.emit()
	_find_button(pause, TranslationServer.translate("menu_settings")).pressed.emit()
	assert_signal_emitted(pause, "restart_requested")
	assert_signal_emitted(pause, "settings_requested")
	pause.on_popped()


func test_results_list_every_runner_in_order_with_the_real_score() -> void:
	var results: ResultsScreen = add_child_autofree(ResultsScreen.new())
	results.on_pushed()
	var rows := [{"id": 2, "claim": 0.4, "score": 900}, {"id": 0, "claim": 0.2, "score": 700}, {"id": 1, "claim": 0.1, "score": 100}]
	var result := MatchResult.new(2, rows, 180.0, "TIME")
	result.player_score = ScoreState.new()
	result.player_score.total_score = 700
	assert_eq(result.player_rank(), 2)
	results.show_results(result)
	await wait_seconds(1.1)
	var lines := results.find_children("*", "StandingRow", true, false)
	assert_eq(lines.size(), 3)
	assert_eq((lines[0] as StandingRow)._runner_id, 2)
	assert_eq((results.find_child("ScoreValue", true, false) as Label).text, "700")
