extends GutTest

## MatchScreen de-simulada (Plano 02-06): prova que a tela deixou de rodar sua própria
## simulação e que ela reflete o MatchDirector real sem crashar.

## Idioma que estava ativo antes de um teste fixar pt_BR; vazio quando nenhum fixou.
var _previous_locale: String = ""

func after_each() -> void:
	# Devolve o idioma mesmo se o teste parar no meio, para não vazar pt_BR aos próximos.
	if not _previous_locale.is_empty():
		TranslationServer.set_locale(_previous_locale)
		_previous_locale = ""

func test_match_screen_has_no_leftover_toy_simulation() -> void:
	var script: GDScript = load("res://src/ui/screens/match_screen.gd")
	var source: String = script.source_code
	assert_false(source.contains("PLAYER_SPEED"), "PLAYER_SPEED deveria ter saído junto com o loop de brinquedo")
	assert_false(source.contains("BOT_SPEED"), "BOT_SPEED deveria ter saído junto com o loop de brinquedo")
	assert_false(source.contains("_update_player"), "_update_player (simulação própria da tela) deveria ter sido removido")
	assert_false(source.contains("func _input(event: InputEvent)"), "MatchScreen não deveria mais ler InputEvent diretamente")

func test_on_pushed_builds_hud_without_crashing() -> void:
	var screen: MatchScreen = add_child_autofree(MatchScreen.new())
	screen.size = Vector2(1080, 1920)

	screen.on_pushed()

	assert_true(is_instance_valid(screen))

func test_opponents_label_reflects_real_match_director_runner_count() -> void:
	var screen: MatchScreen = add_child_autofree(MatchScreen.new())
	screen.size = Vector2(1080, 1920)
	screen.on_pushed()

	var director: MatchDirector = add_child_autofree(MatchDirector.new())
	var config := Resource.new()
	config.set_meta("bot_count", 3)
	director.setup_match(config)

	screen.set_match_director(director)
	screen._process(0.016)

	assert_eq(screen._opponents_label.text, TranslationServer.translate("match_rivais") % 3)


func test_play_area_rect_is_the_single_source_used_by_draw_and_root() -> void:
	# _draw() (a moldura) e root.gd (GameCamera.frame_to) precisam chamar o MESMO método,
	# não duas contas que podem desalinhar (era o bug registrado em STATE.md). Prova por
	# inspeção de código, no mesmo estilo já usado por
	# test_match_screen_has_no_leftover_toy_simulation acima.
	var match_screen_script: GDScript = load("res://src/ui/screens/match_screen.gd")
	var match_screen_source: String = match_screen_script.source_code
	assert_true(match_screen_source.contains('"field": play_area_rect()'),
		"_draw() deveria passar play_area_rect() para MatchFieldRenderer, não um retângulo separado")
	assert_false(match_screen_source.contains("FIELD_TOP"),
		"FIELD_TOP era o número de pixel escrito à mão que este plano removeu")
	assert_false(match_screen_source.contains("FIELD_BOTTOM"),
		"FIELD_BOTTOM era o número de pixel escrito à mão que este plano removeu")

	var root_script: GDScript = load("res://src/root.gd")
	var root_source: String = root_script.source_code
	assert_true(root_source.contains("match_screen.play_area_rect()"),
		"root.gd deveria enquadrar a GameCamera com o mesmo play_area_rect() que a moldura desenha")


func test_play_area_rect_matches_pre_existing_pixel_layout_with_zero_safe_area() -> void:
	# Em headless/editor a safe area é sempre Rect2 vazio (_hud_header_top()==0), então o
	# topo da área útil deve bater com o valor fixo de antes deste plano (260.0) — a
	# migração para medição real não é regressão no caso comum, só passa a acompanhar a
	# safe area quando ela não é zero.
	var screen: MatchScreen = add_child_autofree(MatchScreen.new())
	screen.size = Vector2(1080, 1920)

	var rect := screen.play_area_rect()

	assert_almost_eq(rect.position.y, 260.0, 0.5)
	assert_almost_eq(rect.position.x, MatchScreen.FIELD_MARGIN, 0.01)
	assert_gt(rect.size.y, 200.0)
	assert_lt(rect.end.y, screen.size.y)


func test_combat_feedback_updates_the_match_status() -> void:
	# O texto literal abaixo é pt_BR: fixa o idioma antes de montar a tela para o teste
	# não depender do locale da máquina (es_* cai no fallback en). after_each() restaura.
	_previous_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")

	var screen: MatchScreen = add_child_autofree(MatchScreen.new())
	screen.size = Vector2(1080, 1920)
	screen.on_pushed()

	screen.show_backwash(0)
	assert_eq(screen._status_label.text, "BACKWASH  •  RASTRO REINICIADO")

	screen.show_runner_died(0, 1, EliminationService.Cause.BREAK)
	assert_eq(screen._status_label.text, TranslationServer.translate("match_voce_cortado"))

	screen.show_runner_died(2, 0, EliminationService.Cause.BREAK)
	assert_eq(screen._status_label.text, TranslationServer.translate("match_rival_eliminado") % 2)

	screen.show_player_won()
	assert_eq(screen._status_label.text, TranslationServer.translate("match_venceu"))
