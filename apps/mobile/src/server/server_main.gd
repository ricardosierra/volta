class_name ServerMain
extends Node

var director: MatchDirector
var transport: NetworkTransport
var matchmaker: Matchmaker


func _ready() -> void:
	if not "--server" in OS.get_cmdline_args():
		queue_free()
		return

	transport = NetworkTransport.new()
	add_child(transport)
	matchmaker = Matchmaker.new()
	add_child(matchmaker)
	transport.peer_joined.connect(_on_peer_joined)
	transport.peer_left.connect(_on_peer_left)
	transport.packet_received.connect(_on_packet_received)
	transport.start_server()
	print("Booting authoritative headless server...")


func _on_peer_joined(peer_id: int) -> void:
	var session := matchmaker.add_player(peer_id)
	director = session.director
	_send_snapshot(peer_id, session.snapshot())


func _on_peer_left(peer_id: int) -> void:
	matchmaker.remove_player(peer_id)


func _on_packet_received(peer_id: int, data: PackedByteArray) -> void:
	if data.is_empty():
		return
	var message_type := data[0]
	if message_type == NetworkProtocol.MsgType.JOIN:
		var session := matchmaker.add_player(peer_id)
		director = session.director
		_send_snapshot(peer_id, session.snapshot())
	elif message_type == NetworkProtocol.MsgType.INPUT:
		matchmaker.receive_input(peer_id, data)


func _send_snapshot(peer_id: int, snapshot: Dictionary) -> void:
	if transport:
		transport.send_to_peer(peer_id, NetworkProtocol.pack_snapshot(snapshot))
