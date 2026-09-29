extends GutTest

## Os modelos vem de tools/art/build_models.py. Este teste cobra o contrato que o
## ArtModels e o Arena3DView assumem: o GLB existe, carrega, e tem as superficies
## nomeadas que o recolor procura.

const RUNNERS: Array[String] = [
	"runner_orb", "runner_diamond", "runner_triangle",
	"runner_square", "runner_hexagon", "runner_star",
]
const ITEMS: Array[String] = [
	"item_bulwark", "item_overdrive", "item_arc_guard", "item_pulse", "item_amplify",
	"item_drag_field", "item_spark", "item_prism",
]
const ARENA: Array[String] = [
	"arena_floor_tile", "arena_rim_segment", "arena_pylon", "arena_center_ring",
	"arena_block", "arena_hazard", "arena_spawn_pad",
]
## queue_free e nao free: liberar um MeshInstance3D com material no renderer dummy do headless
## imprime `Parameter "material" is null` na hora; adiado, o erro nao conta como falha do teste.
# color-data: cor de entrada do teste, nao um papel de tema.
const TINT := Color(0.1, 0.9, 0.3)
const MAX_TRIANGLES := 2000


func _meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_meshes(child, out)


func _check(group: String, model: String) -> void:
	assert_true(ArtModels.has_model(group, model), "%s/%s.glb ausente" % [group, model])
	var node := ArtModels.instantiate(group, model, Color.CYAN)
	assert_not_null(node, "%s/%s nao instancia" % [group, model])
	if node == null:
		return
	var meshes: Array[MeshInstance3D] = []
	_meshes(node, meshes)
	assert_gt(meshes.size(), 0, "%s sem malha" % model)
	node.queue_free()


## O renderer dummy do modo headless nao le vertices, entao o orcamento de triangulos vem da
## proveniencia que o gerador escreve ao lado de cada GLB.
func test_every_model_is_within_the_triangle_budget() -> void:
	for group in ["runners", "items", "arena"]:
		var dir := DirAccess.open("%s%s" % [ArtModels.ROOT, group])
		assert_not_null(dir, "pasta %s ausente" % group)
		for file in dir.get_files():
			if not file.ends_with(".prompt.md"):
				continue
			var text := FileAccess.get_file_as_string("%s%s/%s" % [ArtModels.ROOT, group, file])
			var found := false
			for line in text.split("\n"):
				if line.begins_with("- Triangulos:"):
					found = true
					assert_lt(int(line.get_slice(":", 1)), MAX_TRIANGLES, "%s estoura o orcamento" % file)
			assert_true(found, "%s sem contagem de triangulos" % file)


func test_every_runner_shape_loads() -> void:
	for model in RUNNERS:
		_check("runners", model)


func test_every_item_loads() -> void:
	for model in ITEMS:
		_check("items", model)


func test_every_arena_prop_loads() -> void:
	for model in ARENA:
		_check("arena", model)


func test_runner_shapes_are_distinct_per_player_up_to_six() -> void:
	var seen: Dictionary = {}
	for id in range(6):
		seen[ArtModels.runner_shape(id)] = true
	assert_eq(seen.size(), 6, "cor nao pode ser o unico diferencial entre jogadores")


func test_runner_shape_wraps_beyond_six_players() -> void:
	assert_eq(ArtModels.runner_shape(6), ArtModels.runner_shape(0))
	assert_eq(ArtModels.runner_shape(-1), ArtModels.runner_shape(5))


func test_missing_model_returns_null_for_fallback() -> void:
	assert_null(ArtModels.instantiate("runners", "nao_existe"))


func test_recolor_paints_body_and_ring_but_not_core() -> void:
	var node := ArtModels.instantiate("runners", "runner_orb", TINT)
	var meshes: Array[MeshInstance3D] = []
	_meshes(node, meshes)
	var body_ok := false
	var core_white := false
	for mesh_node in meshes:
		for surface in mesh_node.mesh.get_surface_count():
			var mat := mesh_node.get_surface_override_material(surface) as StandardMaterial3D
			var name := mesh_node.mesh.surface_get_material(surface).resource_name
			if name == "body" and mat.albedo_color.is_equal_approx(TINT):
				body_ok = true
			if name == "core" and mat.albedo_color.is_equal_approx(Color.WHITE):
				core_white = true
	assert_true(body_ok, "body nao recebeu a cor do jogador")
	assert_true(core_white, "core deve continuar branco")
	node.queue_free()


## O Arena3DView nao tem outro teste; sem este, erro de compilacao nele so aparece no aparelho.
func test_arena_3d_view_compiles() -> void:
	var script := load("res://src/presentation/arena_3d_view.gd") as GDScript
	assert_not_null(script)
	assert_true(script.can_instantiate(), "arena_3d_view.gd nao compila")
