"""Gera os modelos 3D do VOLTA no Blender (headless) e exporta GLB.

Uso:
    blender --background --python tools/art/build_models.py

Saida: assets/models/<grupo>/<nome>.glb + assets/models/<grupo>/<nome>.prompt.md
(proveniencia: gerador, versao do Blender, parametros). O script e deterministico:
rodar duas vezes produz a mesma geometria.

Direcao de arte (docs/art/art-direction.md): forma geometrica simples e solida com
nucleo brilhante e anel fino. Silhueta le a 64-128 px. Formas distintas por jogador,
porque cor sozinha nao basta (daltonismo). Poucos poligonos: alvo mobile.

Convencao de materiais (o Godot recolore por nome de superficie):
    body  - casco, recebe a cor do jogador
    core  - nucleo emissivo, quase branco
    ring  - anel fino, cor do jogador
    trim  - detalhe neutro escuro
Unidades: 1.0 = 1 unidade Godot; o Runner tem raio 1.0 e o codigo escala.
Eixo: Y para cima, Runner apontando para +X.
"""
import math
import os
import sys
from datetime import date

import bmesh
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")

MATERIALS = {
    "body": ((0.85, 0.85, 0.9, 1.0), 0.0, 0.35, 0.25),
    "core": ((1.0, 1.0, 1.0, 1.0), 1.0, 0.2, 0.0),
    "ring": ((0.85, 0.85, 0.9, 1.0), 0.6, 0.3, 0.2),
    "trim": ((0.06, 0.07, 0.10, 1.0), 0.0, 0.6, 0.4),
}


def reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name: str) -> bpy.types.Material:
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    color, emit, rough, metal = MATERIALS[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    bsdf.inputs["Emission Color"].default_value = color
    bsdf.inputs["Emission Strength"].default_value = emit
    return mat


def finish(obj: bpy.types.Object, mat: str, bevel: float = 0.0, smooth: bool = True) -> bpy.types.Object:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    if bevel > 0.0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if smooth:
        bpy.ops.object.shade_smooth()
        obj.data.polygons.foreach_set("use_smooth", [True] * len(obj.data.polygons))
    obj.data.materials.clear()
    obj.data.materials.append(material(mat))
    obj.select_set(False)
    return obj


def prism(name: str, sides: int, radius: float, height: float, mat: str, bevel: float = 0.06,
          z: float = 0.0, rot: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=height,
                                        location=(0, 0, z), rotation=(0, 0, rot))
    obj = bpy.context.active_object
    obj.name = name
    return finish(obj, mat, bevel)


def sphere(name: str, radius: float, mat: str, loc=(0, 0, 0), segs: int = 20) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=segs // 2, radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    return finish(obj, mat)


def torus(name: str, major: float, minor: float, mat: str, loc=(0, 0, 0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
                                     major_segments=40, minor_segments=8, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    return finish(obj, mat)


def box(name: str, size, mat: str, loc=(0, 0, 0), bevel: float = 0.05) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return finish(obj, mat, bevel)


def frame(prefix: str, width: float, depth: float, thick: float, z: float, mat: str = "ring") -> None:
    """Moldura retangular fina (4 barras): marca a borda sem cobrir a face."""
    h = 0.02
    for i, (sx, sy, lx, ly) in enumerate((
        (width, thick, 0, (depth - thick) / 2), (width, thick, 0, -(depth - thick) / 2),
        (thick, depth, (width - thick) / 2, 0), (thick, depth, -(width - thick) / 2, 0),
    )):
        box(f"{prefix}{i}", (sx, sy, h), mat, (lx, ly, z), 0.004)


def star_prism(name: str, points: int, outer: float, inner: float, height: float, mat: str) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    ring = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = math.pi * i / points
        ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, 0.0)))
    face = bm.faces.new(ring)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    verts = [v for v in ext["geom"] if isinstance(v, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=verts, vec=(0, 0, height))
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, -height / 2))
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish(obj, mat, 0.04)


def cone(name: str, sides: int, radius: float, height: float, mat: str, z: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=0.0, depth=height, location=(0, 0, z))
    obj = bpy.context.active_object
    obj.name = name
    return finish(obj, mat, 0.03)


def join_all(name: str) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    obj.data.name = name
    return obj


def orient_y_up() -> None:
    """Modelamos com Z para cima (Blender); o exportador converte para Y para cima."""


def export(group: str, name: str, params: str) -> None:
    obj = join_all(name)
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    folder = os.path.join(OUT, group)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, f"{name}.glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                              export_yup=True, use_selection=False)
    with open(os.path.join(folder, f"{name}.prompt.md"), "w", encoding="utf-8") as fh:
        fh.write(
            f"# {name}.glb\n\n- Gerador: `tools/art/build_models.py`\n"
            f"- Ferramenta: Blender {bpy.app.version_string}\n- Data: {date.today().isoformat()}\n"
            f"- Triangulos: {tris}\n- Parametros: {params}\n"
            "- Materiais: body / core / ring / trim (o Godot recolore por nome)\n"
        )
    print(f"OK {group}/{name}.glb tris={tris}")


# ---------------------------------------------------------------- Runners
# Uma silhueta por jogador: cor nunca e o unico diferencial.
def runner_orb() -> None:
    sphere("body", 0.78, "body")
    sphere("core", 0.42, "core", (0.38, 0, 0.08), 14)
    torus("ring", 1.0, 0.045, "ring")
    export("runners", "runner_orb", "esfera 0.78 + nucleo + anel")


def runner_diamond() -> None:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=4, ring_count=2, radius=1.0)
    o = bpy.context.active_object
    o.name = "body"
    o.scale = (1.0, 0.7, 0.7)
    bpy.ops.object.transform_apply(scale=True)
    finish(o, "body", 0.04)
    sphere("core", 0.3, "core", (0.3, 0, 0), 12)
    torus("ring", 1.05, 0.04, "ring")
    export("runners", "runner_diamond", "octaedro esticado em +X + nucleo + anel")


def runner_triangle() -> None:
    prism("body", 3, 0.95, 0.7, "body", 0.06, rot=math.pi)  # ponta para +X
    prism("core", 3, 0.45, 0.82, "core", 0.03, rot=math.pi)
    torus("ring", 1.08, 0.04, "ring")
    export("runners", "runner_triangle", "prisma triangular apontando +X + nucleo + anel")


def runner_square() -> None:
    prism("body", 4, 0.92, 0.7, "body", 0.1, rot=math.pi / 4)
    prism("core", 4, 0.42, 0.82, "core", 0.05, rot=math.pi / 4)
    torus("ring", 1.1, 0.04, "ring")
    export("runners", "runner_square", "prisma quadrado + nucleo + anel")


def runner_hexagon() -> None:
    prism("body", 6, 0.92, 0.7, "body", 0.07)
    prism("core", 6, 0.44, 0.82, "core", 0.03)
    torus("ring", 1.08, 0.04, "ring")
    export("runners", "runner_hexagon", "prisma hexagonal + nucleo + anel")


def runner_star() -> None:
    star_prism("body", 5, 1.0, 0.52, 0.66, "body")
    sphere("core", 0.28, "core", (0, 0, 0), 12)
    torus("ring", 1.12, 0.035, "ring")
    export("runners", "runner_star", "estrela de 5 pontas extrudada + nucleo + anel")


# ---------------------------------------------------------------- Itens
def item_bulwark() -> None:
    """Escudo: cristal hexagonal alto, le como 'defesa'."""
    prism("body", 6, 0.7, 1.5, "body", 0.08)
    cone("cap", 6, 0.7, 0.6, "body", 1.05)
    sphere("core", 0.32, "core", (0, 0, 0), 12)
    torus("ring", 1.0, 0.04, "ring")
    export("items", "item_bulwark", "cristal hexagonal + capa conica + nucleo + anel")


def item_overdrive() -> None:
    """Velocidade: seta dupla / raio, le como 'ir rapido'."""
    for name, x in (("arrow_a", 0.55), ("arrow_b", -0.2)):
        cone(name, 4, 0.55, 0.95, "body")
        o = bpy.context.scene.objects[-1]
        o.rotation_euler = (0, math.pi / 2, 0)  # ponta para +X
        o.location = (x, 0, 0)
    sphere("core", 0.2, "core", (-0.2, 0, 0.32), 12)
    torus("ring", 1.0, 0.04, "ring")
    export("items", "item_overdrive", "duas setas em +X + nucleo + anel")


def item_spark() -> None:
    """Moeda leve (Sparks)."""
    prism("body", 12, 0.6, 0.14, "body", 0.03, rot=0)
    prism("core", 12, 0.34, 0.2, "core", 0.02)
    export("items", "item_spark", "disco 12 lados + miolo emissivo")


def item_prism() -> None:
    """Moeda premium (Prisms)."""
    cone("top", 8, 0.55, 0.7, "body", 0.35)
    cone("bottom", 8, 0.55, 0.7, "body", -0.35)
    for o in bpy.context.scene.objects:
        if o.name == "bottom":
            o.rotation_euler = (math.pi, 0, 0)
    sphere("core", 0.2, "core", (0, 0, 0), 10)
    export("items", "item_prism", "bipiramide octogonal + nucleo")


def item_arc_guard() -> None:
    """Arc Guard: escudo em cunha (prisma triangular) com faixa branca, le como 'protege o rastro'."""
    prism("body", 3, 0.85, 1.3, "body", 0.07, rot=math.pi / 2)
    for i, x in enumerate((-0.3, 0.0, 0.3)):
        box(f"band{i}", (0.1, 0.9, 0.06), "core", (x, 0, 0.66), 0.01)
    torus("ring", 1.0, 0.04, "ring")
    export("items", "item_arc_guard", "cunha triangular + 3 faixas emissivas + anel")


def item_pulse() -> None:
    """Pulse: nucleo com dois aneis cruzados, le como 'radar'."""
    sphere("core", 0.32, "core", (0, 0, 0), 14)
    torus("ring", 0.62, 0.05, "ring")
    torus("ring2", 0.95, 0.04, "ring")
    bpy.context.scene.objects[-1].rotation_euler = (math.pi / 2, 0, 0)
    prism("body", 6, 0.22, 0.5, "body", 0.04)
    export("items", "item_pulse", "nucleo + 2 aneis (um vertical) + pino hexagonal")


def item_amplify() -> None:
    """Amplify: estrela de 4 pontas, le como 'mais pontos'."""
    star_prism("body", 4, 1.0, 0.42, 0.5, "body")
    sphere("core", 0.24, "core", (0, 0, 0), 12)
    export("items", "item_amplify", "estrela de 4 pontas extrudada + nucleo")


def item_drag_field() -> None:
    """Drag Field: ampulheta achatada sobre um disco, le como 'lentidao'."""
    prism("disc", 24, 0.95, 0.08, "trim", 0.02, z=-0.5)
    cone("upper", 8, 0.55, 0.8, "body", 0.4)
    cone("lower", 8, 0.55, 0.8, "body", -0.4)
    for o in bpy.context.scene.objects:
        if o.name.startswith("lower"):
            o.rotation_euler = (math.pi, 0, 0)
    sphere("core", 0.16, "core", (0, 0, 0), 10)
    export("items", "item_drag_field", "disco + ampulheta (dois cones) + nucleo")


# ---------------------------------------------------------------- Cenario
def arena_floor_tile() -> None:
    """Uma celula de piso: placa fina biselada com filete neutro."""
    box("body", (1.0, 1.0, 0.12), "trim", (0, 0, -0.06), 0.02)
    frame("edge", 0.94, 0.94, 0.03, 0.005)
    export("arena", "arena_floor_tile", "placa 1x1x0.12 + moldura emissiva fina")


def arena_rim_segment() -> None:
    """Muro de borda de 1 unidade de comprimento (ao longo de X)."""
    box("body", (1.0, 0.16, 0.5), "trim", (0, 0, 0.25), 0.03)
    box("edge", (1.0, 0.18, 0.04), "ring", (0, 0, 0.52), 0.01)
    export("arena", "arena_rim_segment", "muro 1x0.16x0.5 + trilho luminoso no topo")


def arena_pylon() -> None:
    """Poste de canto."""
    prism("body", 6, 0.16, 0.9, "trim", 0.03, z=0.45)
    sphere("core", 0.14, "core", (0, 0, 0.98), 12)
    torus("ring", 0.22, 0.02, "ring", (0, 0, 0.7))
    export("arena", "arena_pylon", "poste hexagonal + esfera luminosa + anel")


def arena_center_ring() -> None:
    torus("ring", 1.0, 0.03, "ring")
    prism("hub", 6, 0.08, 0.06, "core", 0.01)
    for i in range(6):
        a = math.tau * i / 6
        box(f"tick{i}", (0.16, 0.03, 0.03), "ring", (math.cos(a) * 0.86, math.sin(a) * 0.86, 0.0), 0.005)
        bpy.context.scene.objects[-1].rotation_euler = (0, 0, a)
    export("arena", "arena_center_ring", "anel + 6 marcas + cubo central")


def arena_block() -> None:
    """Obstaculo (blocked_rects): bloco solido com chanfro."""
    box("body", (1.0, 1.0, 0.6), "trim", (0, 0, 0.3), 0.06)
    frame("edge", 0.96, 0.96, 0.03, 0.61)
    export("arena", "arena_block", "bloco 1x1x0.6 + moldura luminosa no topo")


def arena_hazard() -> None:
    """Perigo (hazard_rects): campo de espinhos. Vermelho e reservado a perigo."""
    box("base", (1.0, 1.0, 0.06), "trim", (0, 0, 0.03), 0.01)
    for ix in range(3):
        for iy in range(3):
            cone(f"s{ix}{iy}", 4, 0.11, 0.34, "core", 0.2)
            o = bpy.context.scene.objects[-1]
            o.location = ((ix - 1) * 0.3, (iy - 1) * 0.3, 0.23)
    export("arena", "arena_hazard", "base + 9 espinhos piramidais")


def arena_spawn_pad() -> None:
    prism("body", 24, 0.5, 0.05, "trim", 0.01, z=0.025)
    torus("ring", 0.5, 0.025, "ring", (0, 0, 0.05))
    export("arena", "arena_spawn_pad", "disco + anel de largada")


BUILDERS = [
    runner_orb, runner_diamond, runner_triangle, runner_square, runner_hexagon, runner_star,
    item_bulwark, item_overdrive, item_arc_guard, item_pulse, item_amplify, item_drag_field,
    item_spark, item_prism,
    arena_floor_tile, arena_rim_segment, arena_pylon, arena_center_ring,
    arena_block, arena_hazard, arena_spawn_pad,
]


def main() -> None:
    for build in BUILDERS:
        reset()
        build()
    print(f"TOTAL {len(BUILDERS)} modelos em {OUT}")


if __name__ == "__main__" or True:
    try:
        main()
    except Exception as exc:  # noqa: BLE001 - sair com codigo != 0 para a CI perceber
        print(f"ERRO: {exc}", file=sys.stderr)
        import traceback
        traceback.print_exc()
        sys.exit(1)
