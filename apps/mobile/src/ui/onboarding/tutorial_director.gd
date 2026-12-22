class_name TutorialDirector
extends Node

## Ensina jogando (docs/design/onboarding.md): uma dica por vez, na hora em que dá para
## fazer, e que some quando o jogador faz. Nenhuma pausa, nenhum "toque para continuar".

signal hint_changed(text_key: String)
signal completed

const ARC_CELLS: int = 8
const RIVAL_CELLS: float = 20.0
## Não se ensina no meio de um susto.
const SCARE_CELLS: float = 10.0
const MOVED_DOT: float = 0.9

var _director: MatchDirector
var _steps: Array[TutorialStep] = []
var _seen: Dictionary = {} # Event -> instante
var _current: TutorialStep
var _shown_at: float = 0.0
var _clock: float = 0.0
var _start_direction: Vector2 = Vector2.ZERO
var _last_key: String = ""


static func default_steps(control_scheme: String) -> Array[TutorialStep]:
	var E := TutorialStep.Event
	return [
		TutorialStep.make("move", "dica_mover_" + control_scheme, E.STARTED, E.MOVED),
		TutorialStep.make("leave", "dica_sair", E.MOVED, E.LEFT_CLAIM, 0.6),
		TutorialStep.make("return", "dica_voltar", E.ARC_GREW, E.SEALED),
		TutorialStep.make("cut", "dica_cortar", E.RIVAL_DRAWING, E.BROKE_RIVAL, 0.0, 25.0),
		TutorialStep.make("backwash", "dica_backwash", E.BACKWASHED, E.SEALED, 0.0, 6.0),
	]


func setup(director: MatchDirector, steps: Array[TutorialStep]) -> void:
	_director = director
	_steps = steps
	_start_direction = director.player_runner.state.direction
	director.territory_changed.connect(func(id: int, captured: int) -> void:
		if id == _player() and captured > 0:
			_note(TutorialStep.Event.SEALED))
	director.runner_died.connect(func(_victim: int, killer: int, _cause: int) -> void:
		if killer == _player():
			_note(TutorialStep.Event.BROKE_RIVAL))
	director.runner_backwashed.connect(func(id: int) -> void:
		if id == _player():
			_note(TutorialStep.Event.BACKWASHED))


func _process(delta: float) -> void:
	if _director == null or _director.game_state.current_state() != GameState.Id.PLAYING:
		return
	_clock += delta
	_watch()
	_advance()


func _watch() -> void:
	_note_once(TutorialStep.Event.STARTED)
	var player := _director.player_runner
	if player.state.direction.dot(_start_direction) < MOVED_DOT:
		_note_once(TutorialStep.Event.MOVED)
	var tracker := _director.arc_tracker_for(_player())
	var length := tracker.length() if tracker else 0
	if length > 0:
		_note_once(TutorialStep.Event.LEFT_CLAIM)
		_note_once(TutorialStep.Event.MOVED)
	if length >= ARC_CELLS:
		_note_once(TutorialStep.Event.ARC_GREW)
	if _seen.has(TutorialStep.Event.SEALED) and _rival_drawing_nearby():
		_note_once(TutorialStep.Event.RIVAL_DRAWING)


func _advance() -> void:
	if _current != null:
		var done := float(_seen.get(_current.leaves_on, -INF)) >= _shown_at
		var expired := _current.timeout_sec > 0.0 and _clock - _shown_at > _current.timeout_sec
		if done or expired:
			_steps.erase(_current)
			_current = null
			if _steps.all(func(step: TutorialStep) -> bool: return step.id == "backwash"):
				completed.emit()
	if _current == null:
		_current = _next_step()
		_shown_at = _clock
	var key := _current.text_key if _current and not _under_threat() else ""
	if key != _last_key:
		_last_key = key
		hint_changed.emit(key)


func _next_step() -> TutorialStep:
	for step in _steps:
		if _seen.has(step.appears_on) and _clock - float(_seen[step.appears_on]) >= step.delay_sec:
			# Já fez antes de ser ensinado: não precisa da dica.
			if step.leaves_on != TutorialStep.Event.SEALED and _seen.has(step.leaves_on):
				_steps.erase(step)
				return null
			return step
	return null


func _note(event: TutorialStep.Event) -> void:
	_seen[event] = _clock


func _note_once(event: TutorialStep.Event) -> void:
	if not _seen.has(event):
		_seen[event] = _clock


func _rival_drawing_nearby() -> bool:
	var here := _director.player_runner.state.position
	var reach := RIVAL_CELLS * _director.grid.grid_space().cell_size
	for runner in _director.runners:
		if runner.state.id != _player() and _director.grid.nearest_arc_point(runner.state.id, here, reach).x >= 0.0:
			return true
	return false


func _under_threat() -> bool:
	if _current == null or _current.id == "cut":
		return false
	var tracker := _director.arc_tracker_for(_player())
	if tracker == null or tracker.length() == 0:
		return false
	var reach := SCARE_CELLS * _director.grid.grid_space().cell_size
	for runner in _director.runners:
		if runner.state.id != _player() and runner.state.fsm_state != RunnerState.State.ELIMINATED \
				and runner.state.position.distance_to(_director.player_runner.state.position) < reach:
			return true
	return false


func _player() -> int:
	return _director.player_runner.state.id
