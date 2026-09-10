class_name Matchmaker
extends Node

signal match_started(match_id: String, session: MatchSession)
signal player_joined(match_id: String, peer_id: int, runner_id: int, snapshot: Dictionary)
signal player_left(match_id: String, peer_id: int)

@export var max_players: int = 4
@export var bots_per_match: int = 3

var queued_players: Array[int] = []
var active_matches: Dictionary = {}
var input_validators: Dictionary = {}
var _next_match_number: int = 1


## O primeiro jogador abre um mundo imediatamente, preenchido por bots. Os próximos entram
## nessa mesma sessão enquanto houver vaga; nunca recebem uma partida local separada.
func add_player(peer_id: int) -> MatchSession:
	var existing := _session_for_peer(peer_id)
	if existing:
		return existing
	var open_session := _open_session()
	if open_session:
		_join_session(open_session, peer_id)
		return open_session
	if not queued_players.has(peer_id):
		queued_players.append(peer_id)
	var session := _start_match(queued_players.duplicate())
	queued_players.clear()
	return session


func remove_player(peer_id: int) -> void:
	queued_players.erase(peer_id)
	for match_id in active_matches.keys():
		var session: MatchSession = active_matches[match_id]
		if session.remove_player(peer_id):
			input_validators.erase(peer_id)
			player_left.emit(match_id, peer_id)
			return


func start_match(players: Array[int]) -> MatchSession:
	return _start_match(players)


func session_for_player(peer_id: int) -> MatchSession:
	return _session_for_peer(peer_id)


func receive_input(peer_id: int, data: PackedByteArray) -> bool:
	var session := _session_for_peer(peer_id)
	if not session:
		return false
	var message := NetworkProtocol.unpack_input(data)
	if message.get("type", -1) != NetworkProtocol.MsgType.INPUT:
		return false
	var validator: InputValidator = input_validators.get(peer_id)
	if not validator:
		validator = InputValidator.new()
		input_validators[peer_id] = validator
	if not validator.is_valid(message):
		return false
	return session.director.set_remote_input(peer_id, message["dir"])


func snapshot_for_player(peer_id: int) -> Dictionary:
	var session := _session_for_peer(peer_id)
	return session.snapshot() if session else {}


func _start_match(players: Array[int]) -> MatchSession:
	var match_id := "match-%d" % _next_match_number
	_next_match_number += 1
	var director := MatchDirector.new()
	add_child(director)
	var arena_definition := load("res://resources/arenas/open_field.tres") as ArenaDefinition
	director.arena = Arena.new(arena_definition)
	var mode := Resource.new()
	mode.set_meta("bot_count", bots_per_match)
	director.setup_match(mode)
	var session := MatchSession.new(match_id, director, max_players)
	active_matches[match_id] = session
	session.player_joined.connect(func(peer_id: int, runner_id: int, snapshot: Dictionary) -> void:
		player_joined.emit(match_id, peer_id, runner_id, snapshot)
	)
	for peer_id in players:
		_join_session(session, peer_id)
	match_started.emit(match_id, session)
	return session


func _join_session(session: MatchSession, peer_id: int) -> int:
	var runner_id := session.add_player(peer_id)
	if runner_id >= 0:
		input_validators[peer_id] = InputValidator.new()
	return runner_id


func _open_session() -> MatchSession:
	for session_variant in active_matches.values():
		var session: MatchSession = session_variant
		if session.can_accept_player():
			return session
	return null


func _session_for_peer(peer_id: int) -> MatchSession:
	for session_variant in active_matches.values():
		var session: MatchSession = session_variant
		if session.has_player(peer_id):
			return session
	return null
