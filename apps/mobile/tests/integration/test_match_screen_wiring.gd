extends GutTest

## A tela da partida e a HUD (docs/ui/hud.md): mostra território, posição e tempo da partida
## real, avisa o que aconteceu com o jogador e não simula nada por conta própria.

var _previous_locale: String = ""
var _session: PlaySession
var _screen: MatchScreen


func before_each() -> void:
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	_session = add_child_autofree(PlaySession.new())
	_session.setup(null, ThemePalette.new(), PlaySession.load_rules("classic"), 1)
	_session.director.set_physics_process(false)
	_screen = add_child_autofree(MatchScreen.new())
	_screen.size = Vector2(1080, 2340)
	_screen.on_pushed()
	_screen.bind(_session)


func after_each() -> void:
	TranslationServer.set_locale(_previous_locale)


func _shown_texts() -> Array[String]:
	var out: Array[String] = []
	for child in _screen.hud.popups.get_children():
		if child is Label and (child as Label).visible:
			out.append((child as Label).text)
	return out


func test_match_screen_has_no_simulation_of_its_own() -> void:
	var source: String = (load("res://src/ui/screens/match_screen.gd") as GDScript).source_code
	assert_false(source.contains("func _input(event: InputEvent)"), "MatchScreen não lê InputEvent")
	assert_false(source.contains("state.position ="), "a tela não move ninguém")


func test_hud_shows_claim_rank_and_remaining_time() -> void:
	var director := _session.director
	director.time_elapsed = 60.0
	_screen.hud._process(0.2)
	var bar := _screen.hud.top_bar
	assert_eq(bar._claim.text, LocaleFormat.percent(director.grid.claim_percent(0), 1))
	assert_eq(bar._rank.text, "1/%d" % director.runners.size(), "todos começam empatados em primeiro")
	assert_eq(bar._time.text, "2:00", "Classic conta para trás a partir de 3 minutos")


func test_losing_the_lead_changes_the_rank() -> void:
	_screen.hud._process(0.2)
	_session.director.grid.seed_claim(1, 20, 20, 15)
	_screen.hud._process(0.2)
	assert_eq(_screen.hud.top_bar._rank.text, "2/%d" % _session.director.runners.size())


func test_player_events_reach_the_popups() -> void:
	var director := _session.director
	director.runner_backwashed.emit(0)
	assert_true(_shown_texts().has("Rastro perdido"))
	director.runner_died.emit(2, 0, EliminationService.Cause.BREAK)
	assert_true(_shown_texts().has("Corte!"))
	director.runner_died.emit(0, 1, EliminationService.Cause.BREAK)
	assert_eq(_shown_texts(), ["Você foi cortado"] as Array[String], "a sua queda limpa os outros avisos")


func test_rival_events_stay_out_of_the_way() -> void:
	_session.director.runner_backwashed.emit(2)
	_session.director.runner_died.emit(2, 3, EliminationService.Cause.BREAK)
	assert_true(_shown_texts().is_empty(), "briga de rivais não vira texto na tela")


func test_pause_button_meets_the_minimum_touch_target() -> void:
	var side := _screen.hud.top_bar.pause_button.custom_minimum_size
	assert_gte(minf(side.x, side.y), DesignUnits.to_units(48.0) - 0.5)
