class_name VoltaMusic
extends Node

## Trilha adaptativa em camadas (docs/audio/audio-direction.md). As seis camadas têm o mesmo
## comprimento, tocam juntas o tempo todo e entram e saem por volume, então nunca perdem o
## compasso.

const DIR: String = "res://assets/audio/music/"
const LAYERS: Array[String] = ["base", "rhythm", "tension", "melody", "surge", "push"]
const BPM: float = 116.0
const SILENT_DB: float = -60.0
const MIN_FADE_DB_PER_SEC: float = 54.0
const FADE_RATE: float = 6.3
const TENSION_RISK: float = 1.35
const MELODY_CLAIM: float = 0.12
const SURGE_LEVEL: int = 3
const DUCK_DB: float = -5.0
const DUCK_SEC: float = 0.30
const MENU_DB: float = -8.0

var _players: Dictionary = {} # camada -> AudioStreamPlayer
var _targets: Dictionary = {} # camada -> dB desejado
var _director: MatchDirector
var _left_home: bool = false
var _duck: float = 0.0
var _cut: bool = false


func _ready() -> void:
	for layer in LAYERS:
		var stream := load("%s%s.ogg" % [DIR, layer]) as AudioStreamOggVorbis
		if stream == null:
			continue
		stream.loop = true
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = "Music"
		player.volume_db = SILENT_DB
		add_child(player)
		_players[layer] = player
		_targets[layer] = SILENT_DB


func play_menu() -> void:
	_director = null
	_cut = false
	_start()
	_aim({"base": MENU_DB, "melody": MENU_DB - 4.0})


func play_match(director: MatchDirector) -> void:
	_director = director
	_left_home = false
	_cut = false
	_start()


func stop_match() -> void:
	_director = null
	_aim({})


## Sua morte: tudo some de uma vez. O silêncio é o efeito.
func cut() -> void:
	_cut = true
	for player in _players.values():
		(player as AudioStreamPlayer).volume_db = SILENT_DB


func restore() -> void:
	_cut = false


func duck() -> void:
	_duck = DUCK_SEC


## Batida atual, de 1 (no tempo) a 0.
func beat() -> float:
	var player: AudioStreamPlayer = _players.get("base")
	if player == null or not player.playing:
		return 0.0
	var phase := fmod(player.get_playback_position() * BPM / 60.0, 1.0)
	return pow(1.0 - phase, 2.0)


func _process(delta: float) -> void:
	if is_instance_valid(_director) and _director.player_runner:
		_follow_match()
	_duck = maxf(0.0, _duck - delta)
	for layer in _players:
		var player: AudioStreamPlayer = _players[layer]
		var target := _target_db(layer)
		var rate := maxf(MIN_FADE_DB_PER_SEC, absf(target - player.volume_db) * FADE_RATE)
		player.volume_db = move_toward(player.volume_db, target, rate * delta)


func _target_db(layer: String) -> float:
	var wanted: float = _targets[layer]
	if _cut or wanted <= SILENT_DB:
		return SILENT_DB
	return wanted + (DUCK_DB if _duck > 0.0 else 0.0)


## A tabela do documento: qual camada entra quando.
func _follow_match() -> void:
	var player := _director.player_runner
	var id := player.state.id
	var tracker := _director.arc_tracker_for(id)
	var length := tracker.length() if tracker else 0
	_left_home = _left_home or length > 0
	var mix := {"base": -2.0}
	if _left_home:
		mix["rhythm"] = -3.0
	if length > 0 and _director.score_service.risk_for(length) >= TENSION_RISK:
		mix["tension"] = -3.0
	if _director.grid.claim_percent(id) >= MELODY_CLAIM:
		mix["melody"] = -5.0
	if _director.surge_service.level_at(id, _director.time_elapsed) >= SURGE_LEVEL:
		mix["surge"] = -4.0
	if _director.is_final_push:
		mix["push"] = -2.0
		mix.erase("melody")
	_aim(mix)


func _aim(mix: Dictionary) -> void:
	for layer in _targets:
		_targets[layer] = float(mix.get(layer, SILENT_DB))


func _start() -> void:
	for player in _players.values():
		if not (player as AudioStreamPlayer).playing:
			(player as AudioStreamPlayer).play()
