extends GutTest

## O corredor nunca fica atrás da barra da partida nem fora da tela, em canto nenhum do campo.
## Visto num Android em 2026-12-24: encostado na parede de cima ele sumia sob o HUD.

const HUD_TOP: float = 0.125
const EDGE_CELLS: float = 1.0
const PHONES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(1080, 2400), Vector2i(1600, 2560)]


## A janela headless não tem proporção de telefone; a partida abre num SubViewport que tem.
func _session_in(size: Vector2i) -> PlaySession:
	var viewport := SubViewport.new()
	viewport.size = size
	add_child_autofree(viewport)
	var session := PlaySession.new()
	viewport.add_child(session)
	var config := ConfigService.new()
	config.load_all()
	session.setup(config, ThemePalette.new(), PlaySession.load_rules("classic"), 1)
	session.director.set_physics_process(false)
	return session


## Posição do corredor na tela, de 0 a 1, com a câmera já parada sobre ele.
func _on_screen(session: PlaySession, cell: Vector2, top: float) -> Vector2:
	var camera := session.view.camera
	var space: ArenaSpace = camera._space
	camera.set_hud_insets(top, 0.0)
	camera._focus = camera.clamp_focus(cell, camera._aspect()) * space.cell_size
	camera._place()
	return camera.unproject_position(space.to_world(cell * space.cell_size)) / camera.get_viewport().get_visible_rect().size


func test_player_stays_in_the_free_area_at_every_wall() -> void:
	for size in PHONES:
		var session := _session_in(size)
		var last := session.view.camera._space.field_cells.x - EDGE_CELLS
		for x in [EDGE_CELLS, last * 0.5, last]:
			for y in [EDGE_CELLS, last * 0.5, last]:
				for top in [0.0, HUD_TOP]:
					var at := _on_screen(session, Vector2(x, y), top)
					var where := "%s, célula (%d, %d), HUD %.3f" % [size, x, y, top]
					assert_between(at.y, top + 0.015, 0.985, "vertical em " + where)
					assert_between(at.x, 0.015, 0.985, "horizontal em " + where)


func test_camera_follows_the_bar_height_when_the_hud_is_rearranged() -> void:
	var session := _session_in(PHONES[0])
	var screen := MatchScreen.new()
	add_child_autofree(screen)
	screen.on_pushed()
	screen.bind(session)
	screen.hud.top_bar.arrange(1080.0, 200.0)
	screen.hud.arranged.emit()
	assert_almost_eq(session.view.camera._covered_top, screen.hud.top_bar.extent() / screen.size.y, 0.001)
