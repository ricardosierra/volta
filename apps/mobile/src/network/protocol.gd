class_name NetworkProtocol
extends RefCounted

const VERSION: int = 1

enum MsgType {
	JOIN,
	LEAVE,
	INPUT,
	SNAPSHOT,
	PING
}

static func pack_input(tick: int, direction: Vector2) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.put_u8(MsgType.INPUT)
	buf.put_u32(tick)
	buf.put_float(direction.x)
	buf.put_float(direction.y)
	return buf.data_array
	
static func unpack_input(data: PackedByteArray) -> Dictionary:
	if data.size() < 13:
		return {"type": -1}
	var buf := StreamPeerBuffer.new()
	buf.data_array = data
	var type := buf.get_u8()
	var tick := buf.get_u32()
	var x := buf.get_float()
	var y := buf.get_float()
	return {"type": type, "tick": tick, "dir": Vector2(x, y)}


static func pack_join() -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.put_u8(MsgType.JOIN)
	buf.put_u8(VERSION)
	return buf.data_array


static func unpack_join(data: PackedByteArray) -> Dictionary:
	var buf := StreamPeerBuffer.new()
	buf.data_array = data
	if data.size() < 2:
		return {"type": -1, "version": -1}
	return {"type": buf.get_u8(), "version": buf.get_u8()}


static func pack_snapshot(snapshot: Dictionary) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.put_u8(MsgType.SNAPSHOT)
	buf.put_u8(VERSION)
	buf.put_u32(snapshot.get("tick", 0))
	buf.put_float(snapshot.get("time", 0.0))
	buf.put_u16(snapshot.get("width", 0))
	buf.put_u16(snapshot.get("height", 0))
	_put_bytes(buf, snapshot.get("owners", PackedByteArray()))
	_put_bytes(buf, snapshot.get("arcs", PackedByteArray()))

	var runner_states: Array = snapshot.get("runners", [])
	buf.put_u16(runner_states.size())
	for state in runner_states:
		buf.put_u16(state.get("id", 0))
		var position: Vector2 = state.get("position", Vector2.ZERO)
		var direction: Vector2 = state.get("direction", Vector2.UP)
		buf.put_float(position.x)
		buf.put_float(position.y)
		buf.put_float(direction.x)
		buf.put_float(direction.y)
		buf.put_u8(state.get("state", 0))
	return buf.data_array


static func unpack_snapshot(data: PackedByteArray) -> Dictionary:
	var buf := StreamPeerBuffer.new()
	buf.data_array = data
	if data.size() < 16 or buf.get_u8() != MsgType.SNAPSHOT:
		return {}
	var version := buf.get_u8()
	if version != VERSION:
		return {"version": version, "compatible": false}
	var snapshot := {
		"version": version,
		"compatible": true,
		"tick": buf.get_u32(),
		"time": buf.get_float(),
		"width": buf.get_u16(),
		"height": buf.get_u16(),
		"owners": _get_bytes(buf),
		"arcs": _get_bytes(buf),
		"runners": []
	}
	var runners: Array[Dictionary] = []
	for _index in range(buf.get_u16()):
		runners.append({
			"id": buf.get_u16(),
			"position": Vector2(buf.get_float(), buf.get_float()),
			"direction": Vector2(buf.get_float(), buf.get_float()),
			"state": buf.get_u8()
		})
	snapshot["runners"] = runners
	return snapshot


static func _put_bytes(buf: StreamPeerBuffer, bytes: PackedByteArray) -> void:
	buf.put_u32(bytes.size())
	if not bytes.is_empty():
		buf.put_data(bytes)


static func _get_bytes(buf: StreamPeerBuffer) -> PackedByteArray:
	var size := buf.get_u32()
	if size == 0:
		return PackedByteArray()
	var result: Array = buf.get_data(size)
	return result[1] as PackedByteArray
