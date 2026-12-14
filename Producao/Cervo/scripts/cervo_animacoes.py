"""Monta o GLB do Cervo da Maré para o Godot a partir do FBX do Tripo.

Uso (Blender 5.1 em segundo plano):
  blender -b --python cervo_animacoes.py -- <fbx_tripo> <glb_saida> <pasta_conferencia>

- Remove as chaves de objeto (posição/rotação/escala) que o Tripo grava no clipe de andar.
- Vira o cervo para +Z do glTF (frente do modelo no Godot) e aplica a escala de jogo.
- Cria as animações de chefe por código, sobre o rig quadrúpede do Tripo.
- Renderiza uma folha de conferência por animação.
"""
import math
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

GAME_SCALE = 3.2            # altura total com galhada, em metros
FPS = 30
Y = Vector((0, 1, 0))      # arfagem (o cervo olha para +X no rig): positivo = abaixa a frente
Z = Vector((0, 0, 1))      # guinada
X = Vector((1, 0, 0))      # rolagem

NECK = ("bone_4", "bone_5")
HEAD = "bone_6"
TAIL = ("bone_23", "bone_24")
FRONT = {s: [f"tripo::0_{s}_Limb_{i}" for i in range(5)] for s in ("Right", "Left")}
HIND = {s: [f"tripo::1_{s}_Limb_{i}" for i in range(4)] for s in ("Right", "Left")}
HIP = {"Right": "bone_25", "Left": "bone_30"}
HIND_PIVOT = Vector((-0.31, 0.0, 0.0))
FRONT_PIVOT = Vector((0.18, 0.0, 0.0))


def smooth(a, b, t):
    if t <= a:
        return 0.0
    if t >= b:
        return 1.0
    x = (t - a) / (b - a)
    return x * x * (3 - 2 * x)


def bump(a, peak, b, t):
    """Sobe de a até peak e volta a zero em b (suave)."""
    return smooth(a, peak, t) * (1.0 - smooth(peak, b, t))


def wave(t, period, phase=0.0):
    return math.sin(2 * math.pi * t / period + phase)


# ---------------------------------------------------------------- poses por animação
# Cada função recebe o tempo em segundos e devolve (rotações, deslocamento_raiz, rotação_raiz)
# rotações: {osso: [(eixo_mundo, ângulo), ...]}; deslocamento em unidades do modelo (altura 1).

def pose_parado(t):
    b = wave(t, 3.0)
    r = {
        "tripo::Spine_0": [(Y, 0.012 * b)],
        NECK[0]: [(Y, 0.035 * wave(t, 3.0, 0.6))],
        HEAD: [(Z, 0.08 * wave(t, 3.0, 1.2)), (Y, 0.03 * wave(t, 1.5))],
        TAIL[0]: [(Z, 0.12 * wave(t, 1.5))],
        TAIL[1]: [(Z, 0.18 * wave(t, 1.5, -0.8))],
    }
    return r, Vector((0, 0, 0.003 * b)), None


def pose_corrida_offset(t):
    bob = abs(wave(t, 0.5))
    r = {
        "tripo::Spine_0": [(Y, 0.05)],
        NECK[0]: [(Y, 0.38)],
        NECK[1]: [(Y, 0.18)],
        HEAD: [(Y, 0.12 + 0.04 * wave(t, 0.5))],
        TAIL[0]: [(Y, -0.25)],
        TAIL[1]: [(Y, -0.2), (Z, 0.15 * wave(t, 0.5))],
    }
    return r, Vector((0, 0, 0.012 * bob - 0.01)), None


def pose_aviso_corrida(t):
    curl = smooth(0.0, 0.35, t)
    lift = sum(bump(a, a + 0.12, a + 0.3, t) for a in (0.3, 0.7))
    r = {
        "tripo::Spine_0": [(Y, 0.06 * curl)],
        NECK[0]: [(Y, 0.5 * curl)],
        NECK[1]: [(Y, 0.25 * curl)],
        HEAD: [(Y, 0.15 * curl), (Z, 0.05 * wave(t, 0.4) * curl)],
        FRONT["Right"][0]: [(Y, -0.45 * lift)],
        FRONT["Right"][1]: [(Y, 0.9 * lift)],
        FRONT["Right"][2]: [(Y, 0.4 * lift)],
        TAIL[0]: [(Y, -0.35 * curl)],
        TAIL[1]: [(Z, 0.2 * wave(t, 0.3) * curl)],
    }
    return r, Vector((-0.012 * curl, 0, -0.018 * curl)), None


def pose_chifrada(t):
    wind = smooth(0.0, 0.6, t) * (1 - smooth(0.6, 0.72, t))
    hit = smooth(0.6, 0.72, t) * (1 - smooth(0.85, 1.3, t))
    r = {
        "tripo::Spine_0": [(Y, -0.05 * wind + 0.1 * hit)],
        NECK[0]: [(Y, -0.3 * wind + 0.55 * hit)],
        NECK[1]: [(Y, -0.1 * wind + 0.25 * hit)],
        HEAD: [(Y, -0.15 * wind + 0.35 * hit)],
        FRONT["Right"][0]: [(Y, -0.2 * hit)],
        FRONT["Left"][0]: [(Y, -0.2 * hit)],
        TAIL[0]: [(Y, -0.3 * hit + 0.1 * wind)],
    }
    return r, Vector((-0.02 * wind + 0.05 * hit, 0, -0.008 * hit)), None


def pose_anel(t):
    up = smooth(0.0, 0.6, t) * (1 - smooth(0.75, 0.95, t))
    slam = bump(0.85, 0.97, 1.5, t)
    pitch = -0.35 * up + 0.06 * slam      # negativo = empina (frente sobe); cascos de trás fixos
    r = {
        FRONT["Right"][0]: [(Y, -0.6 * up)],
        FRONT["Left"][0]: [(Y, -0.5 * up)],
        FRONT["Right"][1]: [(Y, 1.0 * up)],
        FRONT["Left"][1]: [(Y, 0.9 * up)],
        NECK[0]: [(Y, -0.2 * up + 0.25 * slam)],
        HEAD: [(Y, -0.1 * up + 0.2 * slam)],
        TAIL[0]: [(Y, 0.3 * up)],
    }
    return r, Vector((0, 0, -0.015 * slam)), (Y, pitch, HIND_PIVOT)


def pose_dano(t):
    k = bump(0.0, 0.08, 0.5, t)
    r = {
        "tripo::Spine_0": [(Y, -0.06 * k)],
        NECK[0]: [(Y, -0.25 * k)],
        HEAD: [(Y, -0.15 * k), (Z, 0.12 * k)],
        TAIL[0]: [(Y, -0.3 * k)],
    }
    return r, Vector((-0.025 * k, 0, 0)), None


def pose_atordoado(t):
    s = wave(t, 1.5)
    r = {
        "tripo::Spine_0": [(Y, 0.04), (X, 0.03 * s)],
        NECK[0]: [(Y, 0.45), (Z, 0.08 * s)],
        NECK[1]: [(Y, 0.2)],
        HEAD: [(Y, 0.2), (X, 0.18 * wave(t, 1.5, 0.7))],
        TAIL[0]: [(Y, -0.4)],
        TAIL[1]: [(Y, -0.3)],
    }
    return r, Vector((0, 0.004 * s, -0.012)), None


def pose_libertacao(t):
    bow = smooth(0.0, 1.4, t)
    kneel = smooth(0.6, 2.0, t)
    r = {
        NECK[0]: [(Y, 0.6 * bow)],
        NECK[1]: [(Y, 0.3 * bow)],
        HEAD: [(Y, 0.35 * bow)],
        FRONT["Right"][0]: [(Y, -0.3 * kneel)],
        FRONT["Left"][0]: [(Y, -0.3 * kneel)],
        FRONT["Right"][1]: [(Y, 1.55 * kneel)],
        FRONT["Left"][1]: [(Y, 1.55 * kneel)],
        FRONT["Right"][2]: [(Y, 0.9 * kneel)],
        FRONT["Left"][2]: [(Y, 0.9 * kneel)],
        TAIL[0]: [(Y, -0.4 * bow)],
        TAIL[1]: [(Y, -0.3 * bow)],
    }
    # o peito desce até o joelho tocar o chão; os cascos de trás ficam fixos
    return r, Vector((0, 0, 0)), (Y, 0.36 * kneel, HIND_PIVOT)


# nome: (duração em s, função, usa andar como base?, fator de velocidade do andar)
ANIMS = {
    "parado": (3.0, pose_parado, False, 0),
    "corrida": (1.0, pose_corrida_offset, True, 2.6),
    "aviso_corrida": (1.2, pose_aviso_corrida, False, 0),
    "chifrada": (1.3, pose_chifrada, False, 0),
    "anel": (1.5, pose_anel, False, 0),
    "dano": (0.5, pose_dano, False, 0),
    "atordoado": (3.0, pose_atordoado, False, 0),
    "libertacao": (2.5, pose_libertacao, False, 0),
}


# ---------------------------------------------------------------- utilidades de rig

def fcurves_of(action):
    out = []
    for layer in action.layers:
        for strip in layer.strips:
            for cb in strip.channelbags:
                out.append(cb)
    return out


def strip_object_keys(action):
    for cb in fcurves_of(action):
        for fc in list(cb.fcurves):
            if fc.data_path in ("location", "rotation_euler", "rotation_quaternion", "scale"):
                cb.fcurves.remove(fc)


def walk_sampler(action):
    curves = {}
    for cb in fcurves_of(action):
        for fc in cb.fcurves:
            if fc.data_path.startswith('pose.bones["'):
                bone = fc.data_path.split('"')[1]
                prop = fc.data_path.rsplit(".", 1)[1]
                curves[(bone, prop, fc.array_index)] = fc
    first, last = action.frame_range

    def sample(bone, prop, n, frame):
        vals = []
        for i in range(n):
            fc = curves.get((bone, prop, i))
            if fc is None:
                vals.append(1.0 if (prop == "rotation_quaternion" and i == 0) or prop == "scale" else 0.0)
            else:
                vals.append(fc.evaluate(frame))
        return vals

    return sample, first, last


def local_axis(bone, axis_world):
    return (bone.matrix_local.to_3x3().inverted() @ axis_world).normalized()


def bake(arm, name, dur, fn, base=None, speed=0.0):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    frames = int(round(dur * FPS))
    root = arm.data.bones["tripo::Root"]
    root_rest = root.matrix_local.to_3x3()
    head = root.head_local
    for f in range(frames + 1):
        t = f / FPS
        rots, root_off, root_rot = fn(t)
        for pb in arm.pose.bones:
            b = pb.bone
            if base:
                sample, first, last = base
                span = last - first
                wf = first + (t * FPS * speed) % span
                q = Quaternion(sample(b.name, "rotation_quaternion", 4, wf))
                loc = Vector(sample(b.name, "location", 3, wf))
            else:
                q = Quaternion()
                loc = Vector()
            for axis, ang in rots.get(b.name, []):
                q = q @ Quaternion(local_axis(b, axis), ang)
            if b.name == "tripo::Root":
                world_delta = root_off.copy()
                if root_rot:
                    axis, ang, pivot = root_rot
                    rw = Quaternion(axis, ang).to_matrix()
                    v = pivot - head
                    world_delta += v - rw @ v
                    q = q @ Quaternion(local_axis(b, axis), ang)
                loc = loc + root_rest.inverted() @ world_delta
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = q
            pb.location = loc
            pb.scale = (1, 1, 1)
            pb.keyframe_insert("rotation_quaternion", frame=f + 1)
            pb.keyframe_insert("location", frame=f + 1)
    act.frame_range = (1, frames + 1)
    return act


# ---------------------------------------------------------------- conferência

def setup_render(out_dir):
    scn = bpy.context.scene
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "BLENDER_WORKBENCH"):
        try:
            scn.render.engine = eng
            break
        except TypeError:
            continue
    scn.render.resolution_x = scn.render.resolution_y = 360
    w = bpy.data.worlds.new("w")
    scn.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (0.92, 0.9, 0.86, 1)
    sun = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    scn.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    sun.data.energy = 3.0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scn.collection.objects.link(cam)
    scn.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 4.4
    return cam


def shot(cam, path, direction, frame):
    scn = bpy.context.scene
    scn.frame_set(frame)
    c = Vector((0, 0, 1.6))
    cam.location = c + Vector(direction).normalized() * 12
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=src)
    bpy.context.scene.render.fps = FPS
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    arm.name, mesh.name = "CervoMare", "CervoMare_Corpo"
    walk = bpy.data.actions[0]
    walk.name = "andar"
    walk.use_fake_user = True
    strip_object_keys(walk)

    base = walk_sampler(walk)
    for name, (dur, fn, use_walk, speed) in ANIMS.items():
        bake(arm, name, dur, fn, base if use_walk else None, speed)
        print("ANIM", name, dur)

    # frente do rig é +X; glTF/Godot usam +Z como frente do modelo (Blender -Y)
    arm.rotation_mode = "XYZ"
    arm.rotation_euler = (0, 0, math.radians(-90))
    arm.scale = (GAME_SCALE,) * 3
    arm.animation_data.action = bpy.data.actions["parado"]

    bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", export_animations=True,
                              export_animation_mode="ACTIONS", export_yup=True,
                              export_force_sampling=True, export_frame_step=1)
    print("EXPORTED", out_glb)

    cam = setup_render(out_dir)
    for name in ["andar"] + list(ANIMS):
        act = bpy.data.actions[name]
        arm.animation_data.action = act
        a, b = (int(v) for v in act.frame_range)
        for i, f in enumerate(sorted({a, a + (b - a) // 3, a + 2 * (b - a) // 3, b})):
            shot(cam, f"{out_dir}/{name}_{i}.png", (1, 0, 0.12), f)
    shot(cam, f"{out_dir}/pose_frente.png", (0, -1, 0.12), 1)


main()
