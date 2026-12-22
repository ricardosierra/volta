extends GutTest

## O que o sistema faz com o jogo aberto: botão Voltar e troca de aplicativo.

var _root: Control


func before_each() -> void:
	_root = load("res://src/root.gd").new() as Control
	add_child_autofree(_root)


func after_each() -> void:
	get_tree().paused = false


func test_the_scene_answers_the_back_button_so_the_app_does_not_quit() -> void:
	assert_true(_root.has_method("handle_back"), "SceneManager.go_back() procura este nome")
	assert_true(_root.call("handle_back"))


func test_coming_back_to_a_paused_match_keeps_it_paused() -> void:
	_root.call("_start_match")
	var session: PlaySession = _root.get("_session")
	session.director.game_state.request_transition(GameState.Id.PLAYING)
	(_root.get("_match_screen") as MatchScreen).open_pause()
	SceneManager.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	SceneManager.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_true(get_tree().paused, "o jogador tinha pausado")


func test_coming_back_to_a_running_match_resumes_it() -> void:
	_root.call("_start_match")
	(_root.get("_session") as PlaySession).director.game_state.request_transition(GameState.Id.PLAYING)
	SceneManager.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(get_tree().paused)
	SceneManager.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_false(get_tree().paused)
