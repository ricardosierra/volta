class_name StateMachine
extends JogosStateMachine

## Máquina de estados finitos do Volta.
## Estende JogosStateMachine de jogos-core.


func _complain(msg: String) -> void:
	var err_msg := "Invalid state transition requested: %s" % msg
	if OS.is_debug_build():
		assert(false, err_msg)
	else:
		push_error(err_msg)

