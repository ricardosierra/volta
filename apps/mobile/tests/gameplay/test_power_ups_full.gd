extends GutTest

## Os quatro power-ups restantes (power-ups.md §3-6), o aviso de spawn e o Surge (balance.md §5).

var _director: MatchDirector


func _start() -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 60
	definition.height_cells = 60
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(160.0, 160.0), Vector2(800.0, 800.0)]
	_director = MatchDirector.new()
	add_child_autofree(_director)
	_director.arena = Arena.new(definition)
	var config := Resource.new()
	config.set_meta("bot_count", 1)
	config.set_meta("powerups_enabled", true)
	_director.setup_match(config)


# ---------------------------------------------------------------- Arc Guard
func _grid() -> TerritoryGrid:
	var grid := TerritoryGrid.new()
	grid.setup(40, 40)
	grid.configure_grid_space(16.0)
	return grid


func test_arc_guard_makes_old_cells_uncuttable_but_not_the_tip() -> void:
	var grid := _grid()
	var victim := ArcTracker.new(1, grid)
	victim.mark(Vector2i(5, 5), Vector2i(5, 10)) # nasce em now = 0
	victim.now = 3.0
	victim.mark(Vector2i(5, 10), Vector2i(5, 11)) # ponta nova, idade 0
	var min_age := PowerUpBalance.new().arc_guard_min_age_sec
	var crosser := ArcTracker.new(0, grid)
	crosser.guard = func(_owner: int, idx: int) -> bool: return victim.cell_age(idx) > min_age

	crosser.mark(Vector2i(2, 7), Vector2i(8, 7))
	assert_eq(crosser.crossed_arc_owners(), [] as Array[int], "celula com 3 s de idade esta protegida")

	crosser.mark(Vector2i(2, 11), Vector2i(8, 11))
	assert_eq(crosser.crossed_arc_owners(), [1] as Array[int], "a ponta continua vulneravel")


func test_without_a_guard_crossing_an_arc_cuts_it() -> void:
	var grid := _grid()
	var victim := ArcTracker.new(1, grid)
	victim.mark(Vector2i(5, 5), Vector2i(5, 10))
	var crosser := ArcTracker.new(0, grid)
	crosser.mark(Vector2i(2, 7), Vector2i(8, 7))
	assert_eq(crosser.crossed_arc_owners(), [1] as Array[int])


func test_match_guard_only_protects_while_the_effect_is_active() -> void:
	_start()
	var victim := _director.runners[1]
	var tracker := _director.arc_tracker_for(victim.state.id)
	tracker.now = 0.0
	tracker.mark(Vector2i(20, 20), Vector2i(20, 25))
	tracker.now = 5.0
	var index := _director.grid.cell_index(20, 22)
	assert_false(_director._match_power_ups.arc_cell_guarded(victim.state.id, index), "sem efeito, sem protecao")
	_director.power_up_service.apply_effect(victim.state.id, ArcGuardEffect.new(victim.state.id), victim.stats)
	assert_true(_director._match_power_ups.arc_cell_guarded(victim.state.id, index))


# ---------------------------------------------------------------- Amplify
func test_amplify_pays_75_percent_more_once() -> void:
	var service := PowerUpService.new()
	add_child_autofree(service)
	var stats := StatBlock.new()
	service.apply_effect(0, AmplifyEffect.new(0), stats)
	assert_almost_eq(service.consume_amplify(0, stats), 1.75, 0.0001)
	assert_eq(service.consume_amplify(0, stats), 1.0, "so o proximo Seal")


func test_amplify_expires_after_its_cap() -> void:
	var stats := StatBlock.new()
	var effect := AmplifyEffect.new(0)
	effect.on_tick(11.9, stats)
	assert_false(effect.is_expired())
	effect.on_tick(0.2, stats)
	assert_true(effect.is_expired(), "teto de 12 s")


func test_seal_bonus_stacks_surge_and_amplify() -> void:
	_start()
	var runner := _director.player_runner
	assert_eq(_director._seal_bonus(runner), 1.0)
	_director.power_up_service.apply_effect(runner.state.id, AmplifyEffect.new(runner.state.id), runner.stats)
	assert_almost_eq(_director._seal_bonus(runner), 1.75, 0.0001)
	assert_eq(_director.power_up_service.active_id(runner.state.id), "", "gasto no Seal")


# ---------------------------------------------------------------- Drag Field
func test_drag_field_slows_everyone_inside_including_the_dropper() -> void:
	_start()
	var runner := _director.player_runner
	var speed := runner.stats.get_speed()
	var field := DragField.new(runner.state.position, 96.0, 6.0)
	_director._match_power_ups.fields.append(field)
	_director._match_power_ups._tick_fields(0.1)
	assert_almost_eq(runner.stats.get_speed(), speed * 0.65, 0.001, "-35 % dentro do campo")
	var bot := _director.runners[1]
	assert_eq(bot.stats.zone_multiplier, 1.0, "quem esta fora nao e afetado")


func test_drag_field_expires_and_speed_returns() -> void:
	_start()
	var runner := _director.player_runner
	var speed := runner.stats.get_speed()
	_director._match_power_ups.fields.append(DragField.new(runner.state.position, 96.0, 6.0))
	_director._match_power_ups._tick_fields(5.9)
	assert_lt(runner.stats.get_speed(), speed)
	_director._match_power_ups._tick_fields(0.2)
	assert_eq(_director._match_power_ups.fields.size(), 0)
	assert_eq(runner.stats.get_speed(), speed)


func test_collecting_a_drag_field_orb_drops_it_on_the_ground_not_on_the_runner() -> void:
	_start()
	var runner := _director.player_runner
	_director.power_ups.orbs.append(PowerUpOrb.new(runner.state.position, "drag_field"))
	_director.power_ups._check_collection(_director.runners)
	assert_eq(_director._match_power_ups.fields.size(), 1)
	assert_eq(_director.power_up_service.active_id(runner.state.id), "", "nao ocupa o slot de efeito")
	var field: DragField = _director._match_power_ups.fields[0]
	assert_almost_eq(field.radius, 6.0 * 16.0, 0.001, "raio de 6 celulas")


# ---------------------------------------------------------------- Pulse
func test_pulse_lasts_five_seconds_and_changes_nothing_in_the_simulation() -> void:
	var stats := StatBlock.new()
	var speed := stats.get_speed()
	var effect := PulseEffect.new(0)
	effect.on_apply(stats)
	assert_eq(stats.get_speed(), speed)
	effect.on_tick(4.9, stats)
	assert_false(effect.is_expired())
	effect.on_tick(0.2, stats)
	assert_true(effect.is_expired())


# ---------------------------------------------------------------- Aviso de spawn
func test_a_new_orb_blinks_before_it_can_be_collected() -> void:
	_start()
	var runner := _director.player_runner
	var orb := PowerUpOrb.new(runner.state.position, "pulse", 1.5)
	_director.power_ups.orbs.append(orb)
	_director.power_ups._check_collection(_director.runners)
	assert_eq(_director.power_ups.orbs.size(), 1, "em aviso, nao coleta")
	_director.power_ups.tick(1.6, _director.runners, _director.grid)
	assert_eq(_director.power_ups.orbs.size(), 0, "armado, coleta")
	assert_eq(_director.power_up_service.active_id(runner.state.id), "pulse")


func test_spawned_orbs_start_in_warning() -> void:
	_start()
	_director.power_ups.time_to_spawn = 0.0
	_director.power_ups.tick(0.01, _director.runners, _director.grid)
	assert_eq(_director.power_ups.orbs.size(), 1)
	assert_false(_director.power_ups.orbs[0].is_armed())


func test_all_six_power_up_kinds_can_spawn() -> void:
	assert_eq(PowerUpSpawner.KINDS.size(), 6)
	for kind in PowerUpSpawner.KINDS:
		assert_true(ArtModels.has_model("items", "item_%s" % kind), "sem modelo para %s" % kind)


# ---------------------------------------------------------------- Surge
func test_surge_starts_at_no_bonus() -> void:
	assert_eq(SurgeService.new().multiplier(0, 0.0), 1.0)


func test_surge_climbs_15_percent_per_chained_seal_up_to_1_90() -> void:
	var surge := SurgeService.new()
	for i in 3:
		surge.register(0, SurgeService.Kind.SEAL, float(i))
	assert_almost_eq(surge.multiplier(0, 2.0), 1.45, 0.0001)
	for i in range(3, 12):
		surge.register(0, SurgeService.Kind.SEAL, float(i))
	assert_almost_eq(surge.multiplier(0, 11.0), 1.90, 0.0001, "teto: nivel 6")


func test_surge_decays_one_level_per_8_seconds() -> void:
	var surge := SurgeService.new()
	for i in 3:
		surge.register(0, SurgeService.Kind.SEAL, float(i))
	assert_eq(surge.level_at(0, 2.0), 3)
	assert_eq(surge.level_at(0, 2.0 + 8.0), 2)
	assert_eq(surge.level_at(0, 2.0 + 24.0), 0)


func test_a_seal_outside_the_chain_window_does_not_climb() -> void:
	var surge := SurgeService.new()
	for i in 3:
		surge.register(0, SurgeService.Kind.SEAL, float(i))
	surge.register(0, SurgeService.Kind.SEAL, 11.0) # 9 s depois: fora da janela de 8 s
	assert_eq(surge.level_at(0, 11.0), 2, "decaiu um nivel e nao subiu")


func test_break_uses_its_own_10_second_window() -> void:
	var as_break := SurgeService.new()
	var as_seal := SurgeService.new()
	for i in 3:
		as_break.register(0, SurgeService.Kind.BREAK, float(i))
		as_seal.register(0, SurgeService.Kind.SEAL, float(i))
	# 9,5 s depois do ultimo evento: dentro da janela de 10 s do Break, fora da de 8 s do Seal.
	as_break.register(0, SurgeService.Kind.BREAK, 11.5)
	as_seal.register(0, SurgeService.Kind.SEAL, 11.5)
	assert_eq(as_break.level_at(0, 11.5), 3, "decaiu para 2 e subiu para 3")
	assert_eq(as_seal.level_at(0, 11.5), 2, "decaiu para 2 e nao subiu")


func test_a_break_feeds_the_killers_surge() -> void:
	_start()
	_director._apply_break(1, 0)
	assert_almost_eq(_director.surge_service.multiplier(0, 0.0), 1.15, 0.0001)
