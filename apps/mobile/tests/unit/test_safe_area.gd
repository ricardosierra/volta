extends GutTest

## Regressão do recorte seguro. `DisplayServer.get_display_safe_area()` engana de duas
## formas — unidade (pixels do sistema, não unidades da viewport) e origem (em desktop
## devolve a ÁREA DE TRABALHO em coordenadas de tela). Num Mac isso mediu
## `[P: (2940, 1292), S: (5120, 2100)]`, e os 1292 viraram "altura do notch": a faixa de HUD
## da partida nascia no meio da tela, por cima do campo, e o campo encolhia para 50 % da
## altura. A captura em tools/dev/shot.gd é o que mostrou.


func test_recorte_maior_que_a_janela_nao_e_notch() -> void:
	# É o caso do desktop: a área de trabalho é maior que a janela do jogo.
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1080, 1920)
	add_child_autofree(viewport)

	var insets := SafeArea.insets(viewport)

	assert_eq(insets, Vector4.ZERO,
		"recorte que não cabe na janela é área de trabalho, não notch — tem de dar zero")


func test_viewport_nulo_da_zero_em_vez_de_quebrar() -> void:
	assert_eq(SafeArea.insets(null), Vector4.ZERO,
		"sem viewport não há como converter unidade; zero é a resposta segura")


func test_topo_e_base_leem_o_mesmo_recorte() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1080, 1920)
	add_child_autofree(viewport)

	var insets := SafeArea.insets(viewport)

	assert_eq(SafeArea.top(viewport), insets.y, "top() é o componente y do recorte")
	assert_eq(SafeArea.bottom(viewport), insets.w, "bottom() é o componente w do recorte")


func test_a_margem_lateral_da_hud_respeita_o_minimo_do_design_system() -> void:
	# design-system.md §3: margem lateral padrão `lg` (24 dp), nunca menos que `md` (16 dp).
	var margin_dp := DesignUnits.to_units(MenuPanel.SIDE_DP) / DesignUnits.units_per_dp()

	assert_almost_eq(margin_dp, 24.0, 0.5,
		"a faixa de HUD usa a margem lateral padrão da tela, em dp — não um número solto")
