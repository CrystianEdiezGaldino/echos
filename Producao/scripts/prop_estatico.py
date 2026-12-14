"""Converte um prop parado da API do Tripo (FBX) em GLB do jogo, na medida real.

Uso: blender -b --python prop_estatico.py -- <fbx> <glb_saida> <maior_medida_m> <render.png>
Apoia no chão (z mínimo = 0), centra em x/y e escala pela maior dimensão.
"""
import math
import os
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402


def render_check(size_m: float, png: str) -> None:
    """Foto de conferência em 3/4, câmera ortográfica."""
    g.setup_render(size_m * 1.6)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = size_m * 1.6
    cam.location = (size_m * 2, -size_m * 2, size_m * 1.9)
    cam.rotation_euler = (math.radians(58), 0, math.radians(45))
    bpy.context.scene.camera = cam
    bpy.context.scene.render.filepath = png
    bpy.ops.render.render(write_still=True)


def main() -> None:
    src, out_glb, size_arg, png = sys.argv[sys.argv.index("--") + 1:]
    size_m = float(size_arg)
    mesh, size = ra.load_mesh(src, os.path.splitext(os.path.basename(out_glb))[0])
    k = size_m / max(size)
    mesh.scale = (k, k, k)
    bpy.context.view_layer.objects.active = mesh
    mesh.select_set(True)
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", export_yup=True, use_selection=True)
    print("EXPORTED", out_glb, "tris", sum(len(p.vertices) - 2 for p in mesh.data.polygons))
    render_check(size_m, png)


main()
