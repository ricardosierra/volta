extends GutTest

const CELL: float = 16.0


func test_keyboard_input_steering() -> void:
	var router := InputRouter.new()
	add_child_autofree(router)

	var ev_up := InputEventKey.new()
	ev_up.keycode = KEY_UP
	ev_up.pressed = true
	router._unhandled_input(ev_up)
	assert_eq(router.poll_direction(0.01), Vector2.UP, "Arrow UP steers UP")

	var ev_right := InputEventKey.new()
	ev_right.keycode = KEY_RIGHT
	ev_right.pressed = true
	router._unhandled_input(ev_right)
	assert_eq(router.poll_direction(0.01), Vector2.RIGHT, "Arrow RIGHT steers RIGHT")

	var ev_down := InputEventKey.new()
	ev_down.keycode = KEY_DOWN
	ev_down.pressed = true
	router._unhandled_input(ev_down)
	assert_eq(router.poll_direction(0.01), Vector2.DOWN, "Arrow DOWN steers DOWN")

	var ev_left := InputEventKey.new()
	ev_left.keycode = KEY_LEFT
	ev_left.pressed = true
	router._unhandled_input(ev_left)
	assert_eq(router.poll_direction(0.01), Vector2.LEFT, "Arrow LEFT steers LEFT")

	var ev_w := InputEventKey.new()
	ev_w.keycode = KEY_W
	ev_w.pressed = true
	router._unhandled_input(ev_w)
	assert_eq(router.poll_direction(0.01), Vector2.UP, "W key steers UP")


func test_mouse_drag_input_steering() -> void:
	var router := InputRouter.new()
	add_child_autofree(router)

	var mb_down := InputEventMouseButton.new()
	mb_down.button_index = MOUSE_BUTTON_LEFT
	mb_down.pressed = true
	mb_down.position = Vector2(100.0, 100.0)
	router._unhandled_input(mb_down)

	var mm := InputEventMouseMotion.new()
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	mm.position = Vector2(100.0, 200.0)
	router._unhandled_input(mm)
	assert_eq(router.poll_direction(0.01), Vector2.DOWN, "Mouse drag DOWN steers DOWN")


func test_arc_renderer_has_texture_and_stretch_mode() -> void:
	var arc := ArcRenderer.new()
	add_child_autofree(arc)
	assert_eq(arc.texture_mode, Line2D.LINE_TEXTURE_STRETCH, "ArcRenderer must use LINE_TEXTURE_STRETCH")
	assert_not_null(arc.texture, "ArcRenderer must have a non-null texture for UV generation")
	assert_not_null(arc.material, "ArcRenderer must have a ShaderMaterial")


func test_closing_loop_captures_interior_and_steals_enemy_territory() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = CELL
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]

	var director := MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)

	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	director.setup_match(mode)

	var player := director.player_runner
	var enemy := director.runners[1]

	# Place enemy claim at (20, 14) and (21, 14)
	director.grid.set_owner(20, 14, enemy.state.id)
	director.grid.set_owner(21, 14, enemy.state.id)
	var enemy_initial_claims := director.grid.claim_cells(enemy.state.id)
	var player_initial_claims := director.grid.claim_cells(player.state.id)

	# Walk a loop surrounding (20, 14) and (21, 14) and returning to claim
	var path := [
		Vector2i(20, 20),
		Vector2i(19, 16), Vector2i(19, 13), Vector2i(22, 13),
		Vector2i(22, 16), Vector2i(20, 20)
	]
	for cell in path:
		player.state.position = Vector2(cell.x * CELL + CELL * 0.5, cell.y * CELL + CELL * 0.5)
		director._advance_territory()

	assert_gt(director.grid.claim_cells(player.state.id), player_initial_claims, "Player claim must increase")
	assert_lt(director.grid.claim_cells(enemy.state.id), enemy_initial_claims, "Enemy claim must decrease")
	assert_eq(director.grid.owner_of(20, 14), player.state.id, "Cell (20, 14) must be stolen by player")
	assert_eq(director.grid.owner_of(21, 14), player.state.id, "Cell (21, 14) must be stolen by player")


func test_cut_enemy_arc_inside_own_claim() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = CELL
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]

	var director := MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)

	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	director.setup_match(mode)

	var player := director.player_runner
	var enemy := director.runners[1]

	var enemy_tracker := director.arc_tracker_for(enemy.state.id)
	enemy_tracker.mark(Vector2i(20, 17), Vector2i(20, 19))
	enemy.state.position = Vector2(100.0, 100.0)
	enemy.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	director._last_cells[enemy.state.id] = Vector2i(6, 6)

	player.state.position = Vector2(20 * CELL + CELL * 0.5, 19 * CELL + CELL * 0.5)
	director._last_cells[player.state.id] = Vector2i(20, 20)

	director._advance_territory()
	director._resolve_combat()

	assert_eq(enemy.state.fsm_state, RunnerState.State.ELIMINATED, "Stepping on enemy arc inside own claim must eliminate enemy")


func test_cut_enemy_arc_while_stationary() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = CELL
	definition.spawn_points = [Vector2(320.0, 320.0), Vector2(160.0, 160.0)]

	var director := MatchDirector.new()
	add_child_autofree(director)
	director.arena = Arena.new(definition)

	var mode := Resource.new()
	mode.set_meta("bot_count", 1)
	director.setup_match(mode)

	var player := director.player_runner
	var enemy := director.runners[1]

	var enemy_tracker := director.arc_tracker_for(enemy.state.id)
	enemy_tracker.mark(Vector2i(10, 8), Vector2i(10, 12))
	enemy.state.position = Vector2(100.0, 100.0)
	enemy.state.fsm_state = RunnerState.State.DRAWING_TRAIL
	director._last_cells[enemy.state.id] = Vector2i(6, 6)

	player.state.position = Vector2(10 * CELL + CELL * 0.5, 10 * CELL + CELL * 0.5)
	director._last_cells[player.state.id] = Vector2i(10, 10)
	player.state.fsm_state = RunnerState.State.DRAWING_TRAIL

	director._advance_territory()
	director._resolve_combat()

	assert_eq(enemy.state.fsm_state, RunnerState.State.ELIMINATED, "Stationary runner on enemy arc must eliminate enemy")
