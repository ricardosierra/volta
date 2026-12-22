extends GutTest

## A primeira partida espera o jogador e ensina na ordem (docs/design/onboarding.md).

var _director: MatchDirector
var _router: InputRouter
var _tutorial: TutorialDirector


func before_each() -> void:
	_router = add_child_autofree(InputRouter.new())
	_director = add_child_autofree(MatchDirector.new())
	_director.configure(ConfigService.new(), load(PlaySession.DEFAULT_ARENA) as ArenaDefinition, _router)
	_director.setup_match(PlaySession.load_rules("first_match"))
	_tutorial = add_child_autofree(TutorialDirector.new())
	_tutorial.setup(_director, TutorialDirector.default_steps(PlayerPreferences.SCHEME_SWIPE))
	_director.game_state.request_transition(GameState.Id.PLAYING)


func _drag(relative: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	_router._unhandled_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.position = relative
	drag.relative = relative
	_router._unhandled_input(drag)


func test_nothing_moves_until_the_first_gesture() -> void:
	var home := _director.player_runner.state.position
	await wait_physics_frames(30)
	assert_eq(_director.player_runner.state.position, home)
	assert_eq(_director.time_elapsed, 0.0, "o relógio também espera")
	assert_true(_tutorial.wants_gesture())


func test_a_swipe_up_starts_the_match_even_though_up_is_the_default_heading() -> void:
	_drag(Vector2(0.0, -200.0))
	await wait_physics_frames(10)
	assert_gt(_director.time_elapsed, 0.0)
	assert_false(_tutorial.wants_gesture())


func test_a_tap_is_not_a_gesture() -> void:
	_drag(Vector2(3.0, 0.0))
	await wait_physics_frames(5)
	assert_eq(_director.time_elapsed, 0.0)


func test_the_second_hint_points_home() -> void:
	var home := _director.player_runner.state.position
	_drag(Vector2(200.0, 0.0))
	await wait_seconds(1.4)
	assert_eq(_tutorial.guide_target(), home)
