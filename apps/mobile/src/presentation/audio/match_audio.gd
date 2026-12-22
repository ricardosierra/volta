class_name MatchAudio
extends Node

## Liga os acontecimentos da partida ao som (docs/audio/audio-direction.md): efeitos pelo
## AudioManager compartilhado e a trilha em camadas pelo VoltaMusic.
##
## Vale a regra "áudio é informação": capturou, cortou, morreu e está em perigo se
## distinguem de olhos fechados. Só o jogador faz som de perto; rival só soa quando importa
## para ele.

const SFX_DIR: String = "res://assets/audio/sfx/"
const SOUNDS: Array[String] = [
	"click", "back", "count", "go", "leave", "seal_small", "seal_medium", "seal_large", "steal", "break",
	"death", "backwash", "overload", "surge", "shield", "bonus", "respawn", "final_push", "warning", "win", "lose",
	"power_bulwark", "power_overdrive", "power_arc_guard", "power_pulse", "power_amplify", "power_drag_field",
]
## Lá menor pentatônico: cada nível de Surge sobe uma nota.
const SURGE_STEPS: Array[int] = [0, 3, 5, 7, 10, 12, 15]
const MEDIUM_FRACTION: float = 0.02
const LARGE_FRACTION: float = 0.08
const CEILING_DB: float = -1.0
const MIN_SEAL_GAP_SEC: float = 0.08

var _music: VoltaMusic
var _director: MatchDirector
var _state_was_drawing: bool = false
var _last_count: int = 0
var _clock: float = 0.0
var _last_seal_at: float = -1.0
var _stole: Dictionary = {}


func _ready() -> void:
	# A música segue na pausa e os sons de botão também precisam tocar.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for sound in SOUNDS:
		var stream := load("%s%s.ogg" % [SFX_DIR, sound]) as AudioStream
		if stream:
			AudioManager.register_sfx(sound, stream)
	_limit_master()
	_music = VoltaMusic.new()
	add_child(_music)


## Limitador no master: captura grande sobre a trilha cheia não pode estourar o alto-falante.
func _limit_master() -> void:
	for index in range(AudioServer.get_bus_effect_count(0)):
		if AudioServer.get_bus_effect(0, index) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = CEILING_DB
	AudioServer.add_bus_effect(0, limiter)


func enter_menu() -> void:
	_director = null
	_music.play_menu()


func enter_match(session: PlaySession) -> void:
	_director = session.director
	_state_was_drawing = false
	_last_count = 0
	_music.play_match(_director)
	_director.territory_changed.connect(_on_territory_changed)
	_director.runner_died.connect(_on_runner_died)
	_director.runner_backwashed.connect(_on_backwashed)
	_director.runner_respawned.connect(_on_respawned)
	_director.shield_absorbed.connect(func(id: int, _killer: int) -> void: _if_player(id, "shield"))
	_director.final_push_started.connect(func() -> void: _play("final_push", -3.0, 1.0))
	_director.bonus_awarded.connect(func(id: int, _bonus: String, _points: int) -> void: _if_player(id, "bonus", -7.0))
	_director.surge_service.level_changed.connect(_on_surge)
	_director.seal_applier.seal_completed.connect(_on_seal_completed)
	if _director.power_ups:
		_director.power_ups.orb_collected.connect(_on_orb)


func finish_match(result: MatchResult) -> void:
	_music.stop_match()
	_play("win" if result.winner_id == result.player_id else "lose", -2.0, 1.0)
	_director = null


## Batida da trilha, para o campo pulsar junto.
func beat() -> float:
	return _music.beat()


func _process(delta: float) -> void:
	_clock += delta
	if not is_instance_valid(_director) or _director.player_runner == null:
		return
	_watch_countdown()
	var drawing := _director.player_runner.state.fsm_state == RunnerState.State.DRAWING_TRAIL
	if drawing and not _state_was_drawing:
		_play("leave", -12.0)
	_state_was_drawing = drawing


func _watch_countdown() -> void:
	var left := ceili(_director.game_state.countdown_left())
	if left == _last_count:
		return
	if left > 0:
		_play("count", -6.0, 1.0)
	elif _last_count > 0:
		_play("go", -4.0, 1.0)
	_last_count = left


func _on_seal_completed(runner_id: int, _cells: PackedInt32Array, stolen: Dictionary, _box: Rect2i) -> void:
	_stole[runner_id] = not stolen.is_empty()


func _on_territory_changed(runner_id: int, captured: int) -> void:
	if captured <= 0 or not _is_player(runner_id) or _clock - _last_seal_at < MIN_SEAL_GAP_SEC:
		return
	_last_seal_at = _clock
	var fraction := float(captured) / float(maxi(1, _director.grid.playable_cells()))
	if fraction >= LARGE_FRACTION:
		_play("seal_large", -1.0)
		_music.duck()
		JogosHaptics.vibrate("medium")
	elif fraction >= MEDIUM_FRACTION:
		_play("seal_medium", -3.0)
		JogosHaptics.vibrate("light")
	else:
		_play("seal_small", -7.0)
		JogosHaptics.vibrate("tap")
	if bool(_stole.get(runner_id, false)):
		_play("steal", -11.0)


func _on_runner_died(victim: int, killer: int, _cause: EliminationService.Cause) -> void:
	if _is_player(victim):
		_music.cut()
		_play("death", 0.0, 1.0)
		JogosHaptics.vibrate("heavy")
	elif _is_player(killer):
		_play("break", 0.0)
		_music.duck()
		JogosHaptics.vibrate("heavy")
	else:
		_play("break", -16.0, 0.8)


func _on_backwashed(runner_id: int) -> void:
	if _is_player(runner_id):
		_play("backwash", -4.0)
		JogosHaptics.vibrate("medium")


func _on_respawned(runner_id: int) -> void:
	if _is_player(runner_id):
		_music.restore()
		_play("respawn", -5.0, 1.0)


func _on_surge(runner_id: int, old_level: int, new_level: int) -> void:
	if _is_player(runner_id) and new_level > old_level:
		var step := SURGE_STEPS[mini(new_level - 1, SURGE_STEPS.size() - 1)]
		_play("surge", -9.0, pow(2.0, float(step) / 12.0))
		JogosHaptics.vibrate("tap")


func _on_orb(orb: PowerUpOrb, runner_id: int) -> void:
	if _is_player(runner_id):
		_play("power_" + orb.kind, -5.0, 1.0)
		JogosHaptics.vibrate("light")


func _is_player(runner_id: int) -> bool:
	return is_instance_valid(_director) and _director.player_runner != null \
			and _director.player_runner.state.id == runner_id


func _if_player(runner_id: int, sound: String, db: float = -4.0) -> void:
	if _is_player(runner_id):
		_play(sound, db)


## `pitch` fixo desliga a variação aleatória (±5 % do AudioManager).
func _play(sound: String, db: float = 0.0, pitch: float = 0.0) -> void:
	var opts := {"db": db}
	if pitch > 0.0:
		opts["pitch"] = pitch
	AudioManager.play_sfx(sound, opts)
