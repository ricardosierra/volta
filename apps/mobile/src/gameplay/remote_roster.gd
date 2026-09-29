class_name RemoteRoster
extends RefCounted

## Quem, entre os pares de rede, controla qual Runner, e o ultimo input de cada um.
## So dados e validacao; quem cria e elimina Runners e o MatchDirector.

var _runner_ids: Dictionary = {} # peer id -> runner id
var _inputs: Dictionary = {} # peer id -> Vector2


func has_peer(peer_id: int) -> bool:
	return _runner_ids.has(peer_id)


func is_empty() -> bool:
	return _runner_ids.is_empty()


func runner_id_of(peer_id: int) -> int:
	return _runner_ids[peer_id]


func peers() -> Array:
	return _runner_ids.keys()


func bind(peer_id: int, runner_id: int) -> void:
	_runner_ids[peer_id] = runner_id
	_inputs[peer_id] = Vector2.UP


func unbind(peer_id: int) -> void:
	_runner_ids.erase(peer_id)
	_inputs.erase(peer_id)


func input_of(peer_id: int) -> Vector2:
	return _inputs.get(peer_id, Vector2.UP)


## Rejeita direcao fora do circulo unitario (cliente adulterado); normaliza o resto.
func set_input(peer_id: int, direction: Vector2) -> bool:
	if not _runner_ids.has(peer_id) or direction.length_squared() > 1.01:
		return false
	_inputs[peer_id] = direction.normalized() if direction.length_squared() > 0.01 else Vector2.ZERO
	return true
