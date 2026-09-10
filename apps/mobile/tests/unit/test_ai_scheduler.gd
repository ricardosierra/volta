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

	assert_gt(runner.state.desired_direction.x, 0.5, "o bot precisa receber a direção da decisão")
	assert_eq(brain.current_action.action_name, "expand_frontier")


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
