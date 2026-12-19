"""Blender 4.3. Run from the project root with Motion-Shop.blend open in background mode."""
import json
import re
from pathlib import Path

import bpy
from mathutils import Matrix

out = Path("build/skin-bake")
out.mkdir(exist_ok=True, parents=True)
script = Path("scripts/weapons/finishes.gd").read_text()
catalog = re.findall(r'"(\w+)": \{"title": "([^"]+)"', script)
scene = bpy.context.scene
scene.frame_set(1)
graph = bpy.context.evaluated_depsgraph_get()


def bake(weapon, title):
    root = bpy.data.objects[title]
    # Remove studio placement. The slingshot is shown front-on in the design.
    axes = Matrix(((0, 0, -1, 0), (0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 0, 1)))
    if weapon == "slingshot":
        axes = Matrix.Diagonal((-1, 1, -1, 1))
    inverse = axes @ root.matrix_world.inverted()
    groups = {}
    for obj in root.children_recursive:
        if obj.type not in ("MESH", "FONT") or obj.hide_render or obj.name.startswith("Original shell"):
            continue
        pivot = obj
        while pivot != root and not pivot.animation_data:
            pivot = pivot.parent
        key = pivot.name if pivot != root else "Fixed"
        if weapon == "plasti9" and obj.name.startswith("Grip"):
            key = "Grip"
        if weapon in ("atm", "foamFury", "brickbreaker") and obj.type == "FONT" and obj.location.y < 0:
            key = "Magazine"
        part = obj.evaluated_get(graph)
        mesh = part.to_mesh()
        mesh.calc_loop_triangles()
        transform = (inverse if pivot == root else pivot.matrix_world.inverted()) @ obj.matrix_world
        data = groups.setdefault(key, dict(v=[], f=[], colors=[], frames=[]))
        start = len(data["v"]) // 3
        for vertex in mesh.vertices:
            data["v"].extend(transform @ vertex.co * 0.001)
        for triangle in mesh.loop_triangles:
            data["f"].extend(start + i for i in reversed(triangle.vertices))
        data["colors"].append([len(mesh.vertices), list(obj.data.materials[0].diffuse_color[:3])])
        part.to_mesh_clear()

    # Each four-second loop has 48 intervals and both endpoint poses.
    for frame in range(1, 98, 2):
        scene.frame_set(frame)
        for key, data in groups.items():
            if key in ("Fixed", "Grip", "Magazine"):
                continue
            t = inverse @ bpy.data.objects[key].matrix_world
            data["frames"].append([*t.col[0][:3], *t.col[1][:3], *t.col[2][:3], *(t.translation * 0.001)])
    scene.frame_set(1)
    (out / (weapon + ".json")).write_text(json.dumps(groups))


assert len(catalog) == 23
for wid, name in catalog:
    bake(wid, name)
