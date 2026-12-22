extends GutTest

## O design system só existe se chegar na tela. Este arquivo tranca as duas coisas que
## faltavam quando o canvas "VOLTA — Redesenho" foi escrito:
##
## 1. o `ThemeService` nunca era instanciado — `Bootstrap` não o registrava e a `ScreenStack`
##    não o injetava, então `StyleKit` e `ThemePalette` eram código morto;
## 2. cada camada trazia a **sua** lista de cor de Runner. O jogador aparecia em quatro tons
##    na mesma tela: `#00e5ff` no tema, `#2dd4bf` no território e na moldura da HUD,
##    `#65f4df` no corpo e no Arc.
##
## Regra 1 de docs/ui/design-system.md §5: nenhum valor de cor fora dos tokens.


func test_bootstrap_registra_o_tema() -> void:
	var source := FileAccess.get_file_as_string("res://src/core/bootstrap.gd")

	assert_true(source.contains('"theme"'),
		"Bootstrap precisa registrar o serviço 'theme': sem ele nenhuma tela recebe a paleta")


func test_screen_stack_injeta_a_paleta_antes_de_montar_a_tela() -> void:
	var service := ThemeService.new()
	service.load_theme()
	var stack := ScreenStack.new()
	stack.theme_service = service
	var screen := Screen.new()

	stack.push(screen)

	assert_eq(screen.palette(), service.palette(),
		"a tela empilhada tem de ver a MESMA paleta do serviço, não uma cópia própria")

	stack.queue_free()


func test_tela_sem_injecao_cai_no_padrao_em_vez_de_quebrar() -> void:
	var screen := Screen.new()

	var colors := screen.palette()

	assert_not_null(colors, "palette() nunca devolve null: um teste que instancia a tela sozinha continua rodando")
	assert_eq(colors.primary, ThemePalette.new().primary, "o fallback são os mesmos valores de neon.tres")

	screen.queue_free()


func test_runner_e_arc_usam_a_mesma_cor_do_tema() -> void:
	var colors := ThemePalette.new()
	var pod: RunnerPod = add_child_autofree(RunnerPod.new())
	pod.setup(Runner.new(0, Vector2.ZERO, Vector2.UP), ArenaSpace.new(ArenaDefinition.new()), colors, true)
	var arc: ArcRibbon = add_child_autofree(ArcRibbon.new())
	arc.setup(colors.player_color(0), colors.warning)
	assert_eq(pod.color, colors.player_color(0), "o corpo do Runner leva o papel player.1 do tema")
	assert_eq(arc._material.get_shader_parameter("arc_color"), pod.color, "o Arc leva a mesma cor")


func test_cada_runner_tem_uma_cor_distinta() -> void:
	var colors := ThemePalette.new()
	var seen: Array[Color] = []

	for runner_id in range(4):
		var color := colors.player_color(runner_id)
		assert_false(seen.has(color), "runner %d repetiu a cor de um adversário" % runner_id)
		seen.append(color)


func test_a_paleta_cicla_em_vez_de_estourar_o_indice() -> void:
	var colors := ThemePalette.new()
	var count := colors.player_colors.size()

	assert_eq(colors.player_color(count), colors.player_color(0),
		"dono além da paleta reusa a cor ciclicamente, nunca sai do array")
	assert_eq(colors.player_color(-1), colors.text_muted,
		"id negativo é 'sem dono' e sai apagado, não colorido")


func test_o_botao_da_hud_muda_de_caixa_e_nao_de_cor_de_texto() -> void:
	var colors := ThemePalette.new()

	var button := MatchHudBuilder.make_button(TranslationServer.translate("match_pausar"), Vector2(260.0, 40.0), 36, colors)

	var normal := button.get_theme_stylebox("normal") as StyleBoxFlat
	var pressed := button.get_theme_stylebox("pressed") as StyleBoxFlat
	assert_not_null(normal, "o botão precisa de um StyleBox em 'normal'")
	assert_not_null(pressed, "o botão precisa de um StyleBox em 'pressed'")
	assert_ne(normal.border_color, pressed.border_color,
		"o estado se lê na caixa: normal e pressed não podem ter a mesma borda")
	assert_eq(button.get_theme_color("font_color"), colors.text_main,
		"o rótulo não muda de cor entre estados — é assim que um estado escapa do contraste mínimo")

	button.queue_free()
