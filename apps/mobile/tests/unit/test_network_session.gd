extends GutTest


func test_late_player_joins_the_existing_world() -> void:
	var matchmaker := Matchmaker.new()
	add_child_autofree(matchmaker)
	matchmaker.bots_per_match = 1
	var first_session := matchmaker.add_player(101)
	var director := first_session.director
	director.step(1.0 / 60.0)
	var tick_before_join := director.simulation_tick
	var player_claim_before_join := director.grid.claim_cells(director.player_runner.state.id)

	var second_session := matchmaker.add_player(202)
	var snapshot := matchmaker.snapshot_for_player(202)

	assert_eq(second_session, first_session, "um jogador tardio deve reutilizar a sessão ativa")
	assert_eq(second_session.director, director, "os dois jogadores precisam compartilhar o mesmo mundo")
	assert_eq(first_session.peers[101], director.player_runner.state.id, "o primeiro peer deve controlar o Runner principal")
	assert_eq(snapshot["tick"], tick_before_join, "o novo cliente precisa receber o tick atual")
	assert_gte(snapshot["owners"].size(), 1, "o snapshot precisa carregar a grade do mundo")
	assert_gte(director.grid.claim_cells(director.player_runner.state.id), player_claim_before_join, "o Claim existente não pode reiniciar no ingresso")
	assert_true(snapshot["runners"].size() > 2, "o snapshot deve conter os bots e os dois jogadores")


func test_remote_input_uses_the_same_runner_pipeline() -> void:
	var matchmaker := Matchmaker.new()
	add_child_autofree(matchmaker)
	matchmaker.bots_per_match = 0
	var session := matchmaker.add_player(7)
	var runner_id: int = session.peers[7]
	var runner := session.director._runner_by_id(runner_id)
	var before := runner.state.position

	assert_true(matchmaker.receive_input(7, NetworkProtocol.pack_input(1, Vector2.RIGHT)))
	session.director.step(1.0 / 60.0)

	assert_gt(runner.state.position.x, before.x, "a entrada remota deve mover o Runner compartilhado")


func test_snapshot_binary_round_trip_preserves_world_state() -> void:
	var snapshot := {
		"tick": 42,
		"time": 3.5,
		"width": 2,
		"height": 2,
		"owners": PackedByteArray([0, 1, 254, 255]),
		"arcs": PackedByteArray([255, 1, 255, 255]),
		"runners": [{
			"id": 1,
			"position": Vector2(10.0, 20.0),
			"direction": Vector2.RIGHT,
			"state": RunnerState.State.DRAWING_TRAIL
		}]
	}

	var decoded := NetworkProtocol.unpack_snapshot(NetworkProtocol.pack_snapshot(snapshot))

	assert_true(decoded["compatible"])
	assert_eq(decoded["tick"], snapshot["tick"])
	assert_eq(decoded["owners"], snapshot["owners"])
	assert_eq(decoded["runners"][0]["position"], snapshot["runners"][0]["position"])
