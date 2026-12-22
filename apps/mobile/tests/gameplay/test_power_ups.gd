extends GutTest

## Power-ups (docs/gameplay/power-ups.md, balance.md §9). Antes destes testes o sistema inteiro
## era codigo morto: nada instanciava spawner nem servico, e o Overdrive nem mudava a
## velocidade, porque StatBlock.get_speed() ignorava speed_multiplier.

var _director: MatchDirector


func _start(bots: int = 1, powerups: bool = true) -> void:
	var definition := ArenaDefinition.new()
	definition.width_cells = 60
	definition.height_cells = 60
	definition.cell_size = 16.0
	definition.spawn_points = [Vector2(160.0, 160.0), Vector2(800.0, 800.0)]
	_director = MatchDirector.new()
	add_child_autofree(_director)
	_director.arena = Arena.new(definition)
	var config := Resource.new()
	config.set_meta("bot_count", bots)
	config.set_meta("powerups_enabled", powerups)
	_director.setup_match(config)


func test_overdrive_speeds_up_but_never_turns_faster() -> void:
	var stats := StatBlock.new()
	var speed := stats.get_speed()
	var turn := stats.get_turn_rate()
	OverdriveEffect.new(0).on_apply(stats)
	assert_almost_eq(stats.get_speed(), speed * 1.45, 0.001, "balance.md §9: +45 %")
	assert_eq(stats.get_turn_rate(), turn, "a taxa de giro e o contra-jogo")


func test_overdrive_expiry_restores_speed() -> void:
	var stats := StatBlock.new()
	var speed := stats.get_speed()
	var effect := OverdriveEffect.new(0)
	effect.on_apply(stats)
	effect.on_expire(stats)
	assert_eq(stats.get_speed(), speed)


func test_overdrive_lasts_three_seconds() -> void:
	var stats := StatBlock.new()
	var effect := OverdriveEffect.new(0)
	effect.on_tick(2.9, stats)
	assert_false(effect.is_expired())
	effect.on_tick(0.2, stats)
	assert_true(effect.is_expired())


func test_a_new_power_up_replaces_the_active_one_without_stacking() -> void:
	var service := PowerUpService.new()
	add_child_autofree(service)
	var stats := StatBlock.new()
	var speed := stats.get_speed()
	service.apply_effect(0, OverdriveEffect.new(0), stats)
	service.apply_effect(0, OverdriveEffect.new(0), stats)
	assert_almost_eq(stats.get_speed(), speed * 1.45, 0.001, "dois Overdrives nao empilham")
	service.apply_effect(0, BulwarkEffect.new(0), stats)
	assert_eq(stats.get_speed(), speed, "trocar por Bulwark desfaz o Overdrive")
	assert_eq(service.active_id(0), "bulwark")


func test_bulwark_absorbs_exactly_one_break() -> void:
	_start()
	var victim := _director.runners[1]
	_director.power_up_service.apply_effect(victim.state.id, BulwarkEffect.new(victim.state.id), victim.stats)
	watch_signals(_director)

	_director._apply_break(victim.state.id, 0)
	assert_ne(victim.state.fsm_state, RunnerState.State.ELIMINATED, "o escudo absorve o primeiro Break")
	assert_signal_emitted(_director, "shield_absorbed")
	assert_eq(_director.power_up_service.active_id(victim.state.id), "", "o escudo e consumido")

	_director._apply_break(victim.state.id, 0)
	assert_eq(victim.state.fsm_state, RunnerState.State.ELIMINATED, "o segundo Break mata")


func test_bulwark_does_not_protect_from_squeeze() -> void:
	_start()
	var victim := _director.runners[1]
	_director.power_up_service.apply_effect(victim.state.id, BulwarkEffect.new(victim.state.id), victim.stats)
	victim.state.protection = 0.0 # a proteção de nascimento (R2.4) já passou
	_director._on_squeezed(victim.state.id, 0)
	assert_eq(victim.state.fsm_state, RunnerState.State.ELIMINATED, "R4.6: Squeeze ignora o escudo")


func test_elimination_clears_the_dead_runners_effect() -> void:
	_start()
	var victim := _director.runners[1]
	var speed := victim.stats.get_speed()
	_director.power_up_service.apply_effect(victim.state.id, OverdriveEffect.new(victim.state.id), victim.stats)
	_director._apply_break(victim.state.id, 0)
	assert_eq(victim.stats.get_speed(), speed)


func test_power_ups_are_off_when_the_mode_disables_them() -> void:
	_start(1, false)
	assert_null(_director.power_ups)
	assert_null(_director.power_up_service)


func test_domination_mode_has_no_power_ups_and_classic_has() -> void:
	assert_false((load("res://resources/config/modes/domination.tres") as MatchRules).powerups_enabled)
	assert_true((load("res://resources/config/modes/classic.tres") as MatchRules).powerups_enabled)


func test_spawner_respects_interval_max_and_min_distance() -> void:
	_start()
	var spawner := _director.power_ups
	var balance := PowerUpBalance.new()
	for _i in 4000:
		spawner.tick(0.05, _director.runners, _director.grid)
		if spawner.orbs.size() >= balance.max_orbs:
			break
	assert_gt(spawner.orbs.size(), 0, "orbes aparecem")
	assert_lte(spawner.orbs.size(), balance.max_orbs)
	var min_distance := float(balance.spawn_min_distance_cells) * 16.0
	for orb in spawner.orbs:
		for r in _director.runners:
			assert_gte(orb.position.distance_to(r.state.position), min_distance - 40.0, "nunca em cima de um Runner")


func test_spawner_is_deterministic_for_a_seed() -> void:
	var first := _orb_positions(7)
	var second := _orb_positions(7)
	assert_eq(first, second, "mesma semente, mesmos orbes (R8.5)")
	assert_ne(first, _orb_positions(8), "semente diferente, orbes diferentes")


func _orb_positions(seed_value: int) -> Array:
	_start()
	_director.power_ups.setup(PowerUpBalance.new(), seed_value)
	for _i in 2000:
		_director.power_ups.tick(0.05, _director.runners, _director.grid)
	var out: Array = []
	for orb in _director.power_ups.orbs:
		out.append([orb.position, orb.kind])
	return out


func test_collecting_an_orb_applies_its_effect() -> void:
	_start()
	var runner := _director.player_runner
	var orb := PowerUpOrb.new(runner.state.position, "overdrive")
	_director.power_ups.orbs.append(orb)
	_director.power_ups._check_collection(_director.runners)
	assert_eq(_director.power_up_service.active_id(runner.state.id), "overdrive")
	assert_eq(_director.power_ups.orbs.size(), 0, "o orbe some ao ser coletado")
