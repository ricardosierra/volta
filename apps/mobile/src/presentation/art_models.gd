class_name ArtModels
extends RefCounted

## Biblioteca dos modelos 3D gerados no Blender (tools/art/build_models.py).
## Cada GLB tem superficies nomeadas body / core / ring / trim; aqui elas ganham a cor do
## jogador. Se um GLB nao existir, quem chama recebe null e cai na primitiva.

## Brilho próprio do corpo. Baixo de propósito: acima disto a cor satura, a luz não modela
## mais o volume e o corpo vira um disco chapado.
const BODY_GLOW: float = 0.10
const ROOT := "res://assets/models/"

## Uma silhueta por jogador: cor nunca e o unico diferencial (daltonismo).
const RUNNER_SHAPES: Array[String] = [
	"runner_orb", "runner_diamond", "runner_triangle",
	"runner_square", "runner_hexagon", "runner_star",
]

static var _scenes: Dictionary = {}


static func runner_shape(runner_id: int) -> String:
	return RUNNER_SHAPES[posmod(runner_id, RUNNER_SHAPES.size())]


static func has_model(group: String, model: String) -> bool:
	return ResourceLoader.exists("%s%s/%s.glb" % [ROOT, group, model])


## Instancia o modelo. `tint` recolore body e ring; `core_energy` regula o brilho do nucleo.
static func instantiate(group: String, model: String, tint: Color = Color.WHITE,
		emission: float = 1.2) -> Node3D:
	var path := "%s%s/%s.glb" % [ROOT, group, model]
	if not _scenes.has(path):
		_scenes[path] = load(path) as PackedScene if ResourceLoader.exists(path) else null
	var packed: PackedScene = _scenes[path]
	if packed == null:
		return null
	var node := packed.instantiate() as Node3D
	_recolor(node, tint, emission)
	return node


static func _recolor(node: Node, tint: Color, emission: float) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		for surface in mesh_node.mesh.get_surface_count():
			var source := mesh_node.mesh.surface_get_material(surface) as StandardMaterial3D
			if source == null:
				continue
			var mat := source.duplicate() as StandardMaterial3D
			match source.resource_name:
				"body":
					mat.albedo_color = tint
					mat.emission_enabled = true
					mat.emission = tint
					mat.emission_energy_multiplier = emission * BODY_GLOW
				"ring":
					mat.albedo_color = tint
					mat.emission_enabled = true
					mat.emission = tint
					mat.emission_energy_multiplier = emission
				"core":
					mat.emission_energy_multiplier = emission * 1.6
			mesh_node.set_surface_override_material(surface, mat)
	for child in node.get_children():
		_recolor(child, tint, emission)
