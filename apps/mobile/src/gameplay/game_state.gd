class_name GameState
extends Node

enum Id {
	BOOT,
	MENU,
	LOADING,
	COUNTDOWN,
	PLAYING,
	PAUSED,
	RESULTS
}

var fsm: StateMachine
var director: MatchDirector
var _countdown: CountdownState

func _init(dir: MatchDirector) -> void:
	director = dir

func _ready() -> void:
	fsm = StateMachine.new()
	
	fsm.add_state(Id.BOOT, BootState.new())
	fsm.add_state(Id.MENU, MenuState.new())
	fsm.add_state(Id.LOADING, LoadingState.new())
	_countdown = CountdownState.new(director)
	fsm.add_state(Id.COUNTDOWN, _countdown)
	fsm.add_state(Id.PLAYING, PlayingState.new())
	fsm.add_state(Id.PAUSED, PausedState.new(get_tree()))
	fsm.add_state(Id.RESULTS, ResultsState.new())
	
	fsm.add_transition(Id.BOOT, Id.MENU)
	fsm.add_transition(Id.BOOT, Id.LOADING)
	fsm.add_transition(Id.MENU, Id.LOADING)
	fsm.add_transition(Id.LOADING, Id.COUNTDOWN)
	fsm.add_transition(Id.COUNTDOWN, Id.PLAYING)
	fsm.add_transition(Id.PLAYING, Id.PAUSED)
	fsm.add_transition(Id.PAUSED, Id.PLAYING)
	fsm.add_transition(Id.PLAYING, Id.RESULTS)
	fsm.add_transition(Id.RESULTS, Id.MENU)
	fsm.add_transition(Id.RESULTS, Id.LOADING)
	fsm.add_transition(Id.PAUSED, Id.RESULTS)
	
	fsm.request(Id.BOOT)

func request_transition(to_state: Id) -> void:
	fsm.request(to_state)

func current_state() -> Id:
	return fsm.get_current_state() as Id


## Segundos que faltam para a largada; 0 fora da contagem.
func countdown_left() -> float:
	if fsm == null or current_state() != Id.COUNTDOWN:
		return 0.0
	return maxf(0.0, _countdown.timer)


## Leva a partida recém-montada até a contagem, passando pelos estados intermediários.
func advance_to_countdown() -> void:
	if fsm == null:
		return
	if current_state() == Id.BOOT:
		request_transition(Id.MENU)
	if current_state() == Id.MENU:
		request_transition(Id.LOADING)
	if current_state() == Id.LOADING:
		request_transition(Id.COUNTDOWN)
