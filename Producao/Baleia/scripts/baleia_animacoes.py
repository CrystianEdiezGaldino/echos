"""Monta o GLB da baleia de fundo para o Godot a partir do FBX do Tripo.

Uso (Blender 5.1 em segundo plano):
  blender -b --python baleia_animacoes.py -- <fbx_tripo> <glb_saida> <pasta_conferencia>

- Remove as chaves de objeto que o Tripo grava no clipe de nado.
- Escala para o tamanho de jogo (a cabeça já aponta para -Y = +Z do glTF).
- Cria nadar, deslizar e mergulho por código; mantém o nado do Tripo como "nado_tripo".
"""
import math
import sys

import bpy
from mathutils import Quaternion, Vector

GAME_LENGTH = 14.0          # m, jubarte adulta
FPS = 30
X = Vector((1, 0, 0))       # arfagem (comprimento da baleia em Y): positivo = cauda sobe
Y = Vector((0, 1, 0))       # rolagem
Z = Vector((0, 0, 1))       # guinada

SPINE = "tripo::Spine_0"
TAIL = ("tripo::Tail_0", "tripo::Tail_1", "tripo::Tail_2")
HEAD = ("bone_5", "bone_6")
FLIP_L = ("bone_7", "bone_8", "bone_9")
FLIP_R = ("bone_10", "bone_11", "bone_12")


def wave(t: float, period: float, phase: float = 0.0) -> float:
    return math.sin(2 * math.pi * t / period - phase)


def smooth(a: float, b: float, t: float) -> float:
    if t <= a:
        return 0.0
    if t >= b:
        return 1.0
    x = (t - a) / (b - a)
    return x * x * (3 - 2 * x)


def undulation(t: float, period: float, amp: float) -> dict:
    """Batida vertical da cauda: cada osso atrasa a onda, a ponta bate mais forte."""
    rots = {SPINE: [(X, 0.25 * amp * wave(t, period))]}
    for i, bone in enumerate(TAIL):
        rots[bone] = [(X, amp * (0.6 + 0.35 * i) * wave(t, period, 0.9 * (i + 1)))]
    rots[HEAD[0]] = [(X, -0.15 * amp * wave(t, period))]
    return rots


def flippers(rots: dict, t: float, period: float, amp: float) -> dict:
    for side, sign in ((FLIP_L, 1.0), (FLIP_R, -1.0)):
        for i, bone in enumerate(side):
            rots.setdefault(bone, []).append((Y, sign * amp * (1 + 0.5 * i) * wave(t, period, 0.6 * i)))
    return rots


def pose_nadar(t: float):
    rots = flippers(undulation(t, 4.0, 0.22), t, 4.0, 0.06)
    return rots, Vector((0, 0, 0.004 * wave(t, 4.0, 1.5)))


def pose_deslizar(t: float):
    rots = flippers(undulation(t, 8.0, 0.08), t, 8.0, 0.1)
    rots.setdefault(SPINE, []).append((Y, 0.05 * wave(t, 8.0)))
    return rots, Vector((0, 0, 0.006 * wave(t, 8.0, 2.0)))


def pose_mergulho(t: float):
    """Arqueia, abaixa a cabeça e ergue a cauda; volta ao nado no fim (5 s)."""
    arch = smooth(0.0, 2.0, t) * (1 - smooth(3.6, 5.0, t))
    rots = undulation(t, 4.0, 0.12 * (1 - arch))
    rots.setdefault(SPINE, []).append((X, 0.25 * arch))
    rots.setdefault(HEAD[0], []).append((X, -0.2 * arch))
    for i, bone in enumerate(TAIL):
        rots.setdefault(bone, []).append((X, (0.35 + 0.2 * i) * arch))
    flippers(rots, t, 5.0, 0.05)
    for side, sign in ((FLIP_L, 1.0), (FLIP_R, -1.0)):
        rots[side[0]].append((Y, sign * 0.3 * arch))
    return rots, Vector((0, 0, -0.03 * arch))


ANIMS = {
    "nadar": (4.0, pose_nadar),
    "deslizar": (8.0, pose_deslizar),
    "mergulho": (5.0, pose_mergulho),
}


def channelbags(action):
    return [cb for layer in action.layers for strip in layer.strips for cb in strip.channelbags]


def strip_object_keys(action) -> None:
    for cb in channelbags(action):
        for fc in list(cb.fcurves):
            if fc.data_path in ("location", "rotation_euler", "rotation_quaternion", "scale"):
                cb.fcurves.remove(fc)


def local_axis(bone, axis_world: Vector) -> Vector:
    return (bone.matrix_local.to_3x3().inverted() @ axis_world).normalized()


def bake(arm, name: str, dur: float, fn) -> None:
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    frames = int(round(dur * FPS))
    root = arm.data.bones["tripo::Root"]
    root_inv = root.matrix_local.to_3x3().inverted()
    for f in range(frames + 1):
        rots, root_off = fn(f / FPS)
        for pb in arm.pose.bones:
            q = Quaternion()
            for axis, ang in rots.get(pb.name, []):
                q = q @ Quaternion(local_axis(pb.bone, axis), ang)
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = q
            pb.location = root_inv @ root_off if pb.name == "tripo::Root" else Vector()
            pb.keyframe_insert("rotation_quaternion", frame=f + 1)
            pb.keyframe_insert("location", frame=f + 1)
    act.frame_range = (1, frames + 1)


def setup_render():
    scn = bpy.context.scene
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "BLENDER_WORKBENCH"):
        try:
            scn.render.engine = eng
            break
        except TypeError:
            continue
    scn.render.resolution_x, scn.render.resolution_y = 480, 270
    w = bpy.data.worlds.new("w")
    scn.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.85, 0.9, 0.92, 1)
    sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    scn.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(40), 0, math.radians(30))
    sun.data.energy = 3.0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scn.collection.objects.link(cam)
    scn.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = GAME_LENGTH * 1.25
    return cam


def shot(cam, path: str, direction, frame: int) -> None:
    scn = bpy.context.scene
    scn.frame_set(frame)
    c = Vector((0, 0, 2.5))
    cam.location = c + Vector(direction).normalized() * 40
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=src)
    bpy.context.scene.render.fps = FPS
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    arm.name, mesh.name = "Baleia", "Baleia_Corpo"
    tripo = bpy.data.actions[0]
    tripo.name = "nado_tripo"
    tripo.use_fake_user = True
    strip_object_keys(tripo)
    for name, (dur, fn) in ANIMS.items():
        bake(arm, name, dur, fn)
        print("ANIM", name, dur)
    arm.scale = (GAME_LENGTH,) * 3
    arm.animation_data.action = bpy.data.actions["nadar"]
    bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", export_animations=True,
                              export_animation_mode="ACTIONS", export_yup=True,
                              export_force_sampling=True, export_frame_step=1)
    print("EXPORTED", out_glb)
    cam = setup_render()
    for name in ["nado_tripo"] + list(ANIMS):
        act = bpy.data.actions[name]
        arm.animation_data.action = act
        a, b = (int(v) for v in act.frame_range)
        for i, f in enumerate(sorted({a, a + (b - a) // 3, a + 2 * (b - a) // 3, b - 1})):
            shot(cam, f"{out_dir}/{name}_{i}.png", (1, 0, 0.05), f)
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    shot(cam, f"{out_dir}/pose_tres_quartos.png", (0.8, -0.6, 0.35), 1)
    shot(cam, f"{out_dir}/pose_cima.png", (0.05, 0, 1), 1)


main()
