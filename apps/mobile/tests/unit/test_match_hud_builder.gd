extends GutTest

## A fábrica de peças que as telas reaproveitam. A HUD da partida é testada em
## integration/test_match_screen_wiring.gd.

func test_make_button_enforces_minimum_touch_target_height() -> void:
	var button := MatchHudBuilder.make_button(TranslationServer.translate("results_voltar_menu"), Vector2(440.0, 40.0), 40)

	assert_eq(button.custom_minimum_size.y, MatchHudBuilder.MIN_TOUCH_TARGET_HEIGHT, "botão nunca pode ficar abaixo do alvo de toque mínimo")

	button.queue_free()
