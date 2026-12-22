extends GutTest


func _make_arena() -> ArenaDefinition:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(320.0, 320.0)]
	return definition


func _make_grid() -> TerritoryGrid:
	var grid := TerritoryGrid.new()
	grid.setup(40, 40)
	grid.configure_grid_space(16.0)
	return grid


func test_scheduler_applies_brain_direction_to_bot() -> void:
	var arena := _make_arena()
	var grid := _make_grid()
	var runner := Runner.new(1, Vector2(320.0, 320.0), Vector2.UP)
	grid.seed_claim(1, 20, 20, 5)
	var profile := BotProfile.new()
	profile.reaction_delay_ms = 0.0
	profile.error_rate = 0.0
	profile.weight_expand_frontier = 2.0
	var brain := BotBrain.new(profile)
	var scheduler := AIScheduler.new()
	add_child_autofree(scheduler)
	var runners: Array[Runner] = [runner]
	scheduler.configure(arena, runners)
	scheduler.register_bot(runner, brain)

	scheduler.tick(0.016, grid)

	assert_almost_eq(runner.state.desired_direction.dot(brain._last_direction), 1.0, 0.001,
		"o bot precisa receber a direção da decisão")
	assert_eq(brain.current_action.action_name, "expand_frontier")
	assert_false(brain._plan.is_empty(), "expandir sai com uma volta planejada")


func test_perception_finds_arc_enemy_nearby() -> void:
	var grid := _make_grid()
	var enemy_tracker := ArcTracker.new(1, grid)
	enemy_tracker.mark(Vector2i(20, 20), Vector2i(24, 20))
	var runner := Runner.new(0, Vector2(320.0, 320.0), Vector2.UP)
	var enemy := Runner.new(1, Vector2(336.0, 320.0), Vector2.UP)
	var runners: Array[Runner] = [runner, enemy]
	var perception := Perception.new()

	var context := perception.gather(runner, runners, grid, 160.0)

	assert_eq(context["visible_enemies"].size(), 1)
	assert_true(context["arc_targets"].has(1), "a percepção precisa devolver um alvo no Arc inimigo")


func test_every_bot_clock_advances_every_tick() -> void:
	# Antes o relógio só andava quando o bot era avaliado: com 5 bots e 2 avaliações por
	# tick, a reação ficava 2,5 vezes mais lenta do que o perfil dizia.
	var arena := _make_arena()
	var grid := _make_grid()
	var scheduler: AIScheduler = add_child_autofree(AIScheduler.new())
	var runners: Array[Runner] = []
	var brains: Array[BotBrain] = []
	for id in range(5):
		var runner := Runner.new(id, Vector2(100.0 + 90.0 * id, 320.0), Vector2.UP)
		grid.seed_claim(id, 6 + id * 6, 20, 3)
		runners.append(runner)
	scheduler.configure(arena, runners)
	for runner in runners:
		var profile := BotProfile.new()
		profile.reaction_delay_ms = 1000.0
		brains.append(BotBrain.new(profile))
		scheduler.register_bot(runner, brains[brains.size() - 1])
	for tick in range(3):
		scheduler.tick(0.1, grid)
	for tick in range(5):
		scheduler.tick(0.1, grid)
	for brain in brains:
		assert_between(brain._wait, 0.15, 0.55, "cada bot espera o próprio atraso, não a vez na fila")


func test_bot_goes_home_when_a_rival_is_closer_to_its_arc() -> void:
	var arena := _make_arena()
	var grid := _make_grid()
	grid.seed_claim(1, 20, 20, 5)
	var tracker := ArcTracker.new(1, grid)
	tracker.mark(Vector2i(23, 20), Vector2i(33, 20))
	var runner := Runner.new(1, Vector2(33.5, 20.5) * 16.0, Vector2.RIGHT)
	runner.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	var rival := Runner.new(0, Vector2(28.5, 23.5) * 16.0, Vector2.UP)
	var runners: Array[Runner] = [runner, rival]
	var profile := BotProfile.new()
	profile.error_rate = 0.0
	profile.enemy_awareness = 0.8
	profile.aggression = 0.0
	var brain := BotBrain.new(profile)
	brain.configure(1, Vector2(328.0, 328.0), arena)
	brain._plan = PackedVector2Array([Vector2(38.0, 20.0)])
	var context := Perception.new().gather(runner, runners, grid, brain.awareness_radius())
	brain.decide(context, 0.016)
	assert_eq(brain.current_action.action_name, "flee_home")
