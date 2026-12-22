class_name InputRouter
extends Node

## Única porta de saída de direção para a simulação (docs/gameplay/controls.md,
## ADR-0014). Nenhum InputEvent chega ao Runner: eventos são coletados por
## _unhandled_input() (para não competir com toque em UI), traduzidos pelo driver ativo em
## um Vector2, e enfileirados num InputBuffer — a simulação só lê poll_direction() uma vez
## por tick de 60 Hz.

const PAD_DEADZONE: float = 0.35

## Arraste acumulado, em unidades da tela, que já conta como "o jogador assumiu o controle".
const ENGAGE_TRAVEL: float = 40.0

## Verdadeiro depois do primeiro gesto de direção, para qualquer lado.
var engaged: bool = false

var _travel: float = 0.0
var driver: InputDriver
var buffer: InputBuffer

# Última direção efetivamente enfileirada (ou o valor inicial do driver). Evita empurrar
# no buffer eventos que não mudam a direção de fato (ex.: o toque inicial, antes de
# qualquer arraste, ou o toque solto) — sem isso, o primeiro poll_direction() consumiria
# um comando "fantasma" antes do comando real do arraste, atrasando a resposta em um tick.
var _last_pushed_direction: Vector2

func _init() -> void:
	driver = driver_for(PlayerPreferences.control_scheme())
	buffer = InputBuffer.new()
	_last_pushed_direction = driver.poll(0.0)

func _ready() -> void:
	set_process_unhandled_input(true)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key_dir := _direction_from_key(event.keycode)
		if key_dir != Vector2.ZERO:
			engaged = true
			buffer.push_command(key_dir)
			_last_pushed_direction = key_dir
			var vp := get_viewport()
			if vp:
				vp.set_input_as_handled()
			return

	_watch_gesture(event)
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if driver and driver.has_method("process_event"):
			driver.process_event(event)
			_last_pushed_direction = driver.poll(0.0)
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		return

	if driver and driver.has_method("process_event"):
		driver.process_event(event)
		var direction := driver.poll(0.0)
		if direction.dot(_last_pushed_direction) <= buffer.similarity_threshold:
			buffer.push_command(direction)
			_last_pushed_direction = direction

	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()


func _watch_gesture(event: InputEvent) -> void:
	if driver is SwipeDriver:
		(driver as SwipeDriver).unit_scale = _units_per_pixel()
	if engaged:
		return
	if event is InputEventScreenTouch and event.pressed:
		_travel = 0.0
	elif event is InputEventScreenDrag:
		_travel += (event as InputEventScreenDrag).relative.length()
		engaged = _travel >= ENGAGE_TRAVEL


## O toque chega em unidades da tela de referência; a zona morta é medida em pixels físicos.
func _units_per_pixel() -> float:
	var window := get_window()
	# Sem tela não existe pixel físico: a janela falsa tem 64 × 64.
	if window == null or window.size.x <= 0 or DisplayServer.get_name() == "headless":
		return 1.0
	return get_viewport().get_visible_rect().size.x / float(window.size.x)


func _direction_from_key(code: Key) -> Vector2:
	match code:
		KEY_UP, KEY_W:
			return Vector2.UP
		KEY_DOWN, KEY_S:
			return Vector2.DOWN
		KEY_LEFT, KEY_A:
			return Vector2.LEFT
		KEY_RIGHT, KEY_D:
			return Vector2.RIGHT
		_:
			return Vector2.ZERO

func poll_direction(delta: float) -> Vector2:
	buffer.tick(delta)
	var held := _held_direction()
	if held != Vector2.ZERO:
		engaged = true
		if driver:
			driver.align(held)
		_last_pushed_direction = held
		return held
	if buffer.has_commands():
		return buffer.pop_command()
	if driver:
		return driver.poll(delta)
	return Vector2.ZERO

## Direção mantida no teclado (com diagonais) ou no analógico de um controle. Existe para
## desenvolvimento e teste automatizado (controls.md, regra 6): não aparece em menu nenhum.
func _held_direction() -> Vector2:
	var keys := Vector2(
		float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))
				- float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))
				- float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)))
	if keys != Vector2.ZERO:
		return keys.normalized()
	for pad in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() > PAD_DEADZONE:
			return stick.normalized()
	return Vector2.ZERO


func set_driver(new_driver: InputDriver) -> void:
	driver = new_driver
	buffer = InputBuffer.new()
	_last_pushed_direction = driver.poll(0.0)


static func driver_for(scheme: String) -> InputDriver:
	match scheme:
		PlayerPreferences.SCHEME_JOYSTICK:
			return JoystickDriver.new()
		PlayerPreferences.SCHEME_RELATIVE:
			return RelativeDriver.new()
	return SwipeDriver.new()


## Troca de esquema no meio da partida sem mudar o rumo do Runner.
func apply_saved_scheme() -> void:
	var heading := _last_pushed_direction
	set_driver(driver_for(PlayerPreferences.control_scheme()))
	driver.align(heading)
	_last_pushed_direction = heading
