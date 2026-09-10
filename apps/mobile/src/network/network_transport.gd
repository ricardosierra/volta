class_name NetworkTransport
extends Node

signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal packet_received(peer_id: int, data: PackedByteArray)

var peer: ENetMultiplayerPeer


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func start_server(port: int = 7777) -> void:
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_server(port, 32)
	if error != OK:
		push_error("NetworkTransport: server could not start (%s)" % error)
		return
	multiplayer.multiplayer_peer = peer
	print("Server listening on port ", port)

func start_client(ip: String = "127.0.0.1", port: int = 7777) -> void:
	peer = ENetMultiplayerPeer.new()
	var error := peer.create_client(ip, port)
	if error != OK:
		push_error("NetworkTransport: client could not start (%s)" % error)
		return
	multiplayer.multiplayer_peer = peer


func send_to_peer(peer_id: int, data: PackedByteArray) -> void:
	receive_packet.rpc_id(peer_id, data)


@rpc("any_peer", "call_remote", "reliable")
func receive_packet(data: PackedByteArray) -> void:
	packet_received.emit(multiplayer.get_remote_sender_id(), data)


func _on_peer_connected(peer_id: int) -> void:
	peer_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	peer_left.emit(peer_id)
