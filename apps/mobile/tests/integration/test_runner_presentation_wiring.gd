extends GutTest

## Prova a ponta de apresentação da inversão de dependência: RunnerViewSpawner cria uma
## RunnerView por Runner emitido por MatchDirector, incluindo o jogador — desde o Plano
## 02-05, setup_match() sempre cria +1 Runner (o jogador) além dos bots.

func test_spawner_creates_a_runner_view_per_runner_including_the_player() -> void:
	var director := MatchDirector.new()
	var spawner := RunnerViewSpawner.new()
	add_child_autofree(spawner)
	spawner.watch(director)

	var config := Resource.new()
	config.set_meta("bot_count", 3)
	director.setup_match(config)

	assert_eq(spawner.get_child_count(), 8, "cada Runner precisa de uma RunnerView e um ArcRenderer")
	var view_count := 0
	var arc_count := 0
	for child in spawner.get_children():
		if child is RunnerView:
			view_count += 1
		elif child is ArcRenderer:
			arc_count += 1
	assert_eq(view_count, 4, "1 jogador + 3 bots precisam de RunnerView")
	assert_eq(arc_count, 4, "1 jogador + 3 bots precisam de ArcRenderer")

	director.queue_free()


func test_spawner_atualiza_o_arc_renderer_durante_drawing_trail() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 40
	definition.height_cells = 40
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(320.0, 320.0)]

	var director := MatchDirector.new()
	director.arena = Arena.new(definition)
	var spawner := RunnerViewSpawner.new()
	add_child_autofree(spawner)
	spawner.watch(director)

	var config := Resource.new()
	config.set_meta("bot_count", 0)
	director.setup_match(config)
	director.player_runner.state.position = Vector2(328.0, 232.0)
	director._advance_territory()
	spawner._process(0.016)

	var arc: ArcRenderer
	for child in spawner.get_children():
		if child is ArcRenderer:
			arc = child
			break
	assert_not_null(arc, "o spawner precisa criar um ArcRenderer")
	assert_true(arc.visible, "o ArcRenderer precisa aparecer durante DrawingTrail")
	assert_gt(arc.get_point_count(), 1, "o ArcRenderer precisa receber os pontos do rastro")

	director.queue_free()


func test_renderizadores_visuais_carregam_os_shaders_de_apresentacao() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 16
	definition.height_cells = 16
	definition.cell_size = 16.0
	var arena_view := ArenaView.new()
	add_child_autofree(arena_view)
	arena_view.setup(Arena.new(definition))

	var grid := TerritoryGrid.new()
	grid.setup(16, 16, [])
	grid.configure_grid_space(16.0)
	var territory_view := TerritoryView.new()
	add_child_autofree(territory_view)
	territory_view.setup(grid, Rect2(Vector2.ZERO, Vector2(256.0, 256.0)))

	assert_not_null(arena_view._background_material.shader, "o campo precisa carregar seu shader atmosferico")
	assert_not_null(territory_view._material.shader, "o Claim precisa carregar seu shader indexado")
	assert_eq(territory_view._index_for(TerritoryGrid.NEUTRAL_OWNER).r, 0.0)
	assert_gt(territory_view._index_for(0).r, 0.0)
