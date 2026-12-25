class_name ScreenStack
extends Control

## Entrada e saída de tela. Nunca bloqueiam o toque: a que sai para de responder na hora.
const ENTER_SEC: float = 0.20
const LEAVE_SEC: float = 0.12
## Um só toque em Voltar no Android pode chegar como tecla e como notificação. O segundo aviso
## dentro deste prazo é o mesmo toque: sem isso a partida pausava e voltava na hora.
const BACK_ECHO_MSEC: int = 300

var _stack: Array[Screen] = []
var _last_back_msec: int = -BACK_ECHO_MSEC

## Injetado pelo composition root. Toda tela empilhada recebe o mesmo serviço, para que
## trocar de tema troque o app inteiro de uma vez.
##
## O nome não é `theme`: Control já tem essa propriedade, e redefinir dá erro de parse.
var theme_service: ThemeService


func _init() -> void:
	# O stack e um conteiner de navegacao, nunca uma superficie de toque. Com o
	# MOUSE_FILTER_STOP padrao de Control ele engolia todo toque em full rect, e o
	# InputRouter — que escuta _unhandled_input — nunca era chamado: o jogo ficava sem
	# controle no aparelho com os testes headless verdes (GSD 02, Plano 02-07). Os filhos
	# (telas e botoes) continuam recebendo normalmente, porque sao testados antes do pai.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A pilha responde ao botão de voltar também com a partida pausada; cada tela decide se
	# ela própria congela (Screen.process_mode).
	process_mode = Node.PROCESS_MODE_ALWAYS


func top() -> Screen:
	return _stack.back() if not _stack.is_empty() else null


func push(screen: Screen, args: Dictionary = {}) -> void:
	if _stack.size() > 0:
		_stack.back().on_focus_lost()
		_stack.back().hide()
		
	_stack.append(screen)
	# Antes do add_child e do on_pushed: e' on_pushed que monta a UI, e ela ja pergunta a
	# paleta na primeira linha.
	if theme_service != null:
		screen.set_theme_service(theme_service)
	if screen.process_mode == Node.PROCESS_MODE_INHERIT:
		screen.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.on_pushed(args)
	screen.show()
	_fade_in(screen)
	screen.on_focus_gained()


func replace_root(screen: Screen, args: Dictionary = {}) -> void:
	while not _stack.is_empty():
		var current: Screen = _stack.pop_back()
		current.on_focus_lost()
		current.on_popped()
		_dismiss(current)
	push(screen, args)


func pop() -> void:
	if _stack.size() > 1:
		var current: Screen = _stack.pop_back()
		current.on_focus_lost()
		current.on_popped()
		_dismiss(current)
		_stack.back().show()
		_fade_in(_stack.back())
		_stack.back().on_focus_gained()


func _fade_in(screen: Screen) -> void:
	screen.modulate.a = 0.0
	create_tween().tween_property(screen, "modulate:a", 1.0, ENTER_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Tira a tela da navegação já e a apaga em seguida. Escondida, sai direto.
func _dismiss(screen: Screen) -> void:
	if not screen.visible or not is_inside_tree():
		screen.queue_free()
		return
	screen.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var tween := create_tween()
	tween.tween_property(screen, "modulate:a", 0.0, LEAVE_SEC)
	tween.tween_callback(screen.queue_free)


func can_pop() -> bool:
	return _stack.size() > 1

func _input(event: InputEvent) -> void:
	var is_escape: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if is_escape or event.is_action_pressed("ui_cancel"):
		_back_from_system()
		get_viewport().set_input_as_handled()


## Botão físico e gesto de voltar do Android chegam por notificação, não como tecla.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back_from_system()


func _back_from_system() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_back_msec < BACK_ECHO_MSEC:
		return
	_last_back_msec = now
	go_back()


## Oferece o "voltar" à tela do topo. Na raiz, sem ninguém para tratar, sai do app.
func go_back() -> void:
	var current := top()
	if current == null or current.handle_back_button():
		return
	if can_pop():
		pop()
	elif OS.has_feature("mobile"):
		get_tree().quit()
