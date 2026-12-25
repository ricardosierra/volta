extends GutTest

## Um toque em Voltar no Android chega por mais de um caminho. Visto em 2026-12-24 com o pacote
## de release: a partida entrava em PAUSED e voltava a PLAYING no mesmo instante.


class CountingScreen extends Screen:
	var backs: int = 0

	func handle_back_button() -> bool:
		backs += 1
		return true


func _escape() -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	return event


func _stack_with(screen: Screen) -> ScreenStack:
	var stack := ScreenStack.new()
	add_child_autofree(stack)
	stack.push(screen)
	return stack


func test_one_press_that_arrives_twice_counts_once() -> void:
	var screen := CountingScreen.new()
	var stack := _stack_with(screen)
	stack.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	stack.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	stack._input(_escape())
	assert_eq(screen.backs, 1)


func test_a_second_press_later_counts_again() -> void:
	var screen := CountingScreen.new()
	var stack := _stack_with(screen)
	stack.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait_seconds(ScreenStack.BACK_ECHO_MSEC / 1000.0 + 0.1)
	stack._input(_escape())
	assert_eq(screen.backs, 2)
