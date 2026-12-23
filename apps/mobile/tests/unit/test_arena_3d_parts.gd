extends GutTest

## As partes do palco 3D que têm conta para errar: escala, enquadramento, textura do
## território e capacidade do rastro.

var _definition: ArenaDefinition
var _space: ArenaSpace


func before_each() -> void:
	_definition = ArenaDefinition.new()
	_definition.width_cells = 40
	_definition.height_cells = 60
	_definition.cell_size = 16.0
	_space = ArenaSpace.new(_definition)


func test_the_scale_is_the_same_on_both_axes() -> void:
	var right := _space.to_world(Vector2(16.0, 0.0)) - _space.to_world(Vector2.ZERO)
	var down := _space.to_world(Vector2(0.0, 16.0)) - _space.to_world(Vector2.ZERO)
	assert_almost_eq(right.x, 1.0, 0.0001)
	assert_almost_eq(down.z, 1.0, 0.0001, "andar de lado e de cima para baixo tem a mesma velocidade na tela")


func test_world_and_simulation_round_trip() -> void:
	var point := Vector2(123.0, 456.0)
	assert_almost_eq(_space.to_sim(_space.to_world(point)).distance_to(point), 0.0, 0.001)


func _camera() -> MatchCamera:
	var grid := TerritoryGrid.new()
	grid.setup(40, 60)
	var camera: MatchCamera = add_child_autofree(MatchCamera.new())
	camera.setup(CameraBalance.new(), _space, grid, 0)
	return camera


func test_the_same_field_width_fits_every_portrait_screen() -> void:
	var camera := _camera()
	var half := tan(deg_to_rad(MatchCamera.FOV_DEG) * 0.5)
	for aspect in [1080.0 / 1920.0, 1080.0 / 2340.0]:
		var width: float = 2.0 * camera.distance_for(1.0, aspect) * half * aspect
		assert_almost_eq(width, CameraBalance.new().visible_cells_x, 0.01, "proporção %s" % aspect)


func test_landscape_never_gets_closer_than_the_minimum_height() -> void:
	var camera := _camera()
	var half := tan(deg_to_rad(MatchCamera.FOV_DEG) * 0.5)
	var rows := 2.0 * camera.distance_for(1.0, 21.0 / 9.0) * half
	assert_gte(rows, MatchCamera.MIN_VISIBLE_ROWS - 0.01)


func test_camera_opens_as_the_claim_grows() -> void:
	var camera := _camera()
	var closed := camera.target_zoom()
	camera._grid.seed_claim(0, 20, 30, 21)
	assert_lt(camera.target_zoom(), closed, "balance.md §11: mais Claim, câmera mais aberta")


func test_camera_never_shows_a_wide_band_of_void() -> void:
	_definition.width_cells = 128
	_definition.height_cells = 128
	_space = ArenaSpace.new(_definition)
	var camera := _camera()
	var focus := camera.clamp_focus(Vector2(64.0, 128.0), 1080.0 / 2340.0)
	var pitch := deg_to_rad(MatchCamera.PITCH_DEG)
	var distance := camera.distance_for(camera._zoom, 1080.0 / 2340.0)
	var bottom := focus.y + distance * (cos(pitch) - sin(pitch) / tan(pitch + deg_to_rad(MatchCamera.FOV_DEG) * 0.5))
	assert_lte(bottom, 128.0 + MatchCamera.EDGE_SLACK_CELLS + 0.01)
	assert_gt(bottom, 128.0, "a parede continua visível")


func test_surface_writes_only_what_changed_and_keeps_the_previous_owner() -> void:
	var grid := TerritoryGrid.new()
	grid.setup(16, 16)
	var surface: TerritorySurface = add_child_autofree(TerritorySurface.new())
	surface.setup(grid, ThemePalette.new())
	grid.seed_claim(2, 8, 8, 3)
	var changed := surface._changed_cells(grid.owner_snapshot())
	assert_eq(changed.size(), 9)
	surface.sync(Vector2(8.0, 8.0))
	var at := grid.cell_index(8, 8) * 4
	assert_eq(surface._state[at], 2, "dono atual")
	assert_eq(surface._state[at + 1], TerritoryGrid.NEUTRAL_OWNER, "dono anterior, para a onda de captura")
	assert_true(surface._changed_cells(grid.owner_snapshot()).is_empty())


func test_ribbon_covers_the_longest_arc_and_never_overflows() -> void:
	assert_gt(ArcRibbon.CAPACITY * ArcRibbon.SEGMENT_CELLS, float(RunnerBalance.new().arc_max_cells))
	var ribbon: ArcRibbon = add_child_autofree(ArcRibbon.new())
	ribbon.setup(Color.CYAN, Color.ORANGE)
	ribbon.begin(Vector3.ZERO)
	for step in range(1, ArcRibbon.CAPACITY + 50):
		ribbon.extend_to(Vector3(float(step) * 0.5, 0.0, 0.0))
	assert_eq(ribbon.multimesh.visible_instance_count, ArcRibbon.CAPACITY)


func test_ribbon_pair_frees_itself_after_the_arc_ends() -> void:
	var ribbon: ArcRibbon = add_child_autofree(ArcRibbon.new())
	ribbon.begin(Vector3.ZERO)
	ribbon.extend_to(Vector3(3.0, 0.0, 0.0))
	ribbon.finish(true)
	assert_false(ribbon.is_free(), "ainda some")
	ribbon.advance(1.0, 0.0)
	assert_true(ribbon.is_free())


func test_pod_interpolates_between_ticks_and_snaps_on_teleport() -> void:
	var runner := Runner.new(0, Vector2(100.0, 100.0), Vector2.RIGHT)
	var pod: RunnerPod = add_child_autofree(RunnerPod.new())
	pod.setup(runner, _space, ThemePalette.new(), true)
	runner.state.position = Vector2(110.0, 100.0)
	pod.capture()
	assert_eq(pod._prev_position, Vector2(100.0, 100.0))
	assert_eq(pod._curr_position, Vector2(110.0, 100.0), "ADR-0014: desenha entre dois ticks")
	runner.state.position = Vector2(600.0, 600.0)
	pod.capture()
	assert_eq(pod._prev_position, pod._curr_position, "renascer não desliza pela tela")


func test_wake_follows_the_body_and_folds_on_reset() -> void:
	var wake: MotionWake = add_child_autofree(MotionWake.new())
	wake.reset(Vector3.ZERO)
	for step in range(1, 40):
		wake.advance(1.0 / 60.0, Vector3(float(step), 0.0, 0.0))
	assert_eq(wake.trail()[0], Vector2(39.0, 0.0), "a frente é o corpo")
	assert_lt(wake.trail()[MotionWake.POINTS - 1].x, 25.0, "a ponta guarda o caminho de um terço de segundo atrás")
	assert_gt(wake.trail()[MotionWake.POINTS - 1].x, 10.0)
	wake.reset(Vector3(5.0, 0.0, 5.0))
	assert_eq(wake.trail()[MotionWake.POINTS - 1], Vector2(5.0, 5.0), "renascer não risca a tela")


func test_wake_has_as_many_points_as_its_shader() -> void:
	var code := (load(MotionWake.SHADER_PATH) as Shader).code
	assert_string_contains(code, "const int POINTS = %d;" % MotionWake.POINTS)


func test_graphics_preset_reaches_the_viewport() -> void:
	var viewport: SubViewport = add_child_autofree(SubViewport.new())
	var director: MatchDirector = add_child_autofree(MatchDirector.new())
	director.configure(ConfigService.new(), load(PlaySession.DEFAULT_ARENA) as ArenaDefinition, null)
	director.setup_match(MatchRules.new())
	var view := Arena3DView.new()
	viewport.add_child(view)
	view.setup(director, ThemePalette.new())
	view.apply_quality("high")
	assert_eq(viewport.msaa_3d, Viewport.MSAA_2X)
	view.apply_quality("low")
	assert_eq(viewport.msaa_3d, Viewport.MSAA_DISABLED)
	assert_almost_eq(viewport.scaling_3d_scale, 0.75, 0.001)


## No Compatibility (web, Android sem Vulkan) o motor não codifica a saída: shader que faz
## conta em luz linear e escreve direto em ALBEDO deixa o território quase preto.
func test_every_match_shader_handles_both_color_spaces() -> void:
	var dir := "res://assets/shaders/"
	var checked := 0
	for file in DirAccess.get_files_at(dir):
		if not file.ends_with("_3d.gdshader"):
			continue
		checked += 1
		for line in (load(dir + file) as Shader).code.split("\n"):
			if line.strip_edges().begins_with("ALBEDO"):
				assert_string_contains(line, "to_output(", file)
	assert_gte(checked, 8)
