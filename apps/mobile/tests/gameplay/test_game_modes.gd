extends GutTest

## Os cinco modos de docs/gameplay/game-modes.md. Antes só o Classic abria e as regras dos
## outros eram funções vazias.

const TICK: float = 1.0 / 60.0
const MODES: Array[String] = ["classic", "time_attack", "survival", "domination", "endless"]


func _start(mode_id: String) -> MatchDirector:
	var director: MatchDirector = add_child_autofree(MatchDirector.new())
	director.set_physics_process(false)
	director.configure(null, load("res://resources/arenas/open_field.tres") as ArenaDefinition, null)
	director.setup_match(PlaySession.load_rules(mode_id))
	director.game_state.request_transition(GameState.Id.PLAYING)
	return director


func test_every_mode_loads_and_runs() -> void:
	for mode_id in MODES:
		var rules := PlaySession.load_rules(mode_id)
		assert_eq(rules.id, mode_id, "%s.tres não carregou" % mode_id)
		var director := _start(mode_id)
		assert_eq(director.runners.size(), rules.bot_count + 1, "%s: elenco" % mode_id)
		for tick in range(30):
			director.step(TICK)


func test_time_attack_capture_gives_time_back() -> void:
	var director := _start("time_attack")
	var before := director.time_limit_sec
	var cells := PackedInt32Array(range(400))
	director.seal_applier.seal_completed.emit(0, cells, {}, Rect2i())
	assert_gt(director.time_limit_sec, before, "captura do jogador devolve tempo")
	var after := director.time_limit_sec
	director.seal_applier.seal_completed.emit(1, cells, {}, Rect2i())
	assert_eq(director.time_limit_sec, after, "captura de rival não mexe no relógio")


func test_time_bonus_has_a_floor_and_a_cap() -> void:
	var rule := TimeBonusRule.new()
	rule.balance = ModeBalance.new()
	assert_eq(rule.bonus_for(0.001), 0.0, "captura mínima não rende segundos infinitos")
	assert_almost_eq(rule.bonus_for(0.05), 4.0, 0.001, "2 s + 0,4 s por 1 %")
	assert_eq(rule.bonus_for(0.9), 8.0, "teto por captura")


func test_survival_waves_bring_more_rivals() -> void:
	var director := _start("survival")
	var rule := director.modes.rules[0] as WaveRule
	assert_eq(director.modes.alive_bots(), 2)
	for wave in range(6):
		rule._next_wave()
	assert_eq(rule.wave, 7)
	assert_eq(director.modes.alive_bots(), rule.bots_for(7))
	assert_true(rule.archetypes_for(7).has("warden"))
	assert_false(rule.archetypes_for(2).has("raider"), "as primeiras ondas são só de Grazer")


func test_survival_goes_on_when_every_rival_falls() -> void:
	var director := _start("survival")
	watch_signals(director)
	for runner in director.runners:
		if runner != director.player_runner:
			director._apply_break(runner.state.id, 0)
	director.check_end_conditions(director.grid, director.score_service)
	assert_signal_not_emitted(director, "match_ended")
	director.step(TICK)
	assert_gt(director.modes.alive_bots(), 0, "campo limpo chama a próxima onda")


func test_survival_ends_when_the_player_falls() -> void:
	var director := _start("survival")
	watch_signals(director)
	director._apply_break(0, 1)
	director.check_end_conditions(director.grid, director.score_service)
	assert_signal_emitted(director, "match_ended")


func test_endless_pulse_returns_the_oldest_cells() -> void:
	var director := _start("endless")
	var rule := director.modes.rules[0] as ResetPulseRule
	var grid := director.grid
	var half := int(grid.cell_count * 0.6)
	for index in range(half):
		grid.set_owner(index % grid.width, index / grid.width, 0)
	rule.on_seal(0, PackedInt32Array(range(half / 2, half)))
	rule._renew(0)
	assert_almost_eq(grid.claim_percent(0), 0.45, 0.01, "volta ao limite de 45 %")
	assert_eq(grid.owner_of(0, 0), TerritoryGrid.NEUTRAL_OWNER, "as mais antigas saem primeiro")
	assert_eq(grid.owner_of((half - 1) % grid.width, (half - 1) / grid.width), 0, "as recentes ficam")


func test_domination_has_no_power_ups_and_ends_at_half_the_field() -> void:
	var director := _start("domination")
	assert_null(director.power_ups)
	assert_almost_eq(director.domination_target, 0.5, 0.0001)
