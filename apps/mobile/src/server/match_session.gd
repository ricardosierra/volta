class_name MatchSession
extends RefCounted

signal player_joined(peer_id: int, runner_id: int, snapshot: Dictionary)

var match_id: String
var director: MatchDirector
var max_players: int
var peers: Dictionary = {}


func _init(session_id: String, match_director: MatchDirector, capacity: int) -> void:
	match_id = session_id
	director = match_director
	max_players = capacity


func can_accept_player() -> bool:
	return peers.size() < max_players


func add_player(peer_id: int) -> int:
	if peers.has(peer_id):
		return int(peers[peer_id])
	if not can_accept_player() or not director:
		return -1
	var runner := director.add_remote_player(peer_id)
	peers[peer_id] = runner.state.id
	player_joined.emit(peer_id, runner.state.id, director.world_snapshot())
	return runner.state.id


func remove_player(peer_id: int) -> bool:
	if not peers.has(peer_id):
		return false
	peers.erase(peer_id)
	return director.remove_remote_player(peer_id) if director else true


func has_player(peer_id: int) -> bool:
	return peers.has(peer_id)


func snapshot() -> Dictionary:
	return director.world_snapshot() if director else {}
