extends GutTest

const CELL_SIZE: float = 16.0


func test_bots_leave_home_and_capture_territory() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 128
	definition.height_cells = 128
	definition.cell_size = CELL_SIZE
	definition.spawn_points = [Vector2(1024.0, 1024.0), Vector2(512.0, 512.0), Vector2(1536.0, 512.0), Vector2(1024.0, 1536.0)]

	var director := MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)
	var mode := Resource.new()
	mode.set_meta("bot_count", 3)
	director.setup_match(mode)

	var initial_claims: Array[int] = []
	for runner in director.runners:
		initial_claims.append(director.grid.claim_cells(runner.state.id))

	for _tick in range(1800):
		director.step(1.0 / 60.0)

	for index in range(1, director.runners.size()):
		assert_gt(
			director.grid.claim_cells(director.runners[index].state.id),
			initial_claims[index],
			"o bot %d deveria fechar pelo menos um Seal" % index
		)


func test_bot_can_cut_an_enemy_arc() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 64
	definition.height_cells = 64
	definition.cell_size = CELL_SIZE
	definition.spawn_points = [Vector2(512.0, 512.0), Vector2(320.0, 512.0)]

	var director := MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)
	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	director.setup_match(mode)

	var player := director.player_runner
	var bot := director.runners[1]
	var tracker := director.arc_tracker_for(bot.state.id)
	tracker.mark(Vector2i(20, 20), Vector2i(20, 24))
	bot.state.position = Vector2(320.0, 360.0)
	director._last_cells[bot.state.id] = Vector2i(20, 22)
	player.state.position = Vector2(328.0, 360.0)
	director._last_cells[player.state.id] = Vector2i(19, 22)

	director._advance_territory()
	director._resolve_combat()

	assert_eq(bot.state.fsm_state, RunnerState.State.ELIMINATED, "cortar o Arc precisa eliminar o bot")
