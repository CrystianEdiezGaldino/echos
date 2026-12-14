"""Peças comuns dos scripts que montam GLB de criatura no Blender (FBX do Tripo -> Godot).

Cada script de criatura importa este módulo (sys.path recebe Producao/scripts), descreve as
poses por função de tempo e chama `bake`, `export_glb` e `render_sheet`.

Pose = função t -> (rotações, deslocamento_raiz, rotação_raiz)
  rotações: {osso: [(eixo_mundo, ângulo), ...]}
  deslocamento_raiz: Vector em unidades do modelo
  rotação_raiz: None ou (eixo_mundo, ângulo, pivô_mundo)
"""
import math

import bpy
from mathutils import Quaternion, Vector

FPS = 30
X = Vector((1, 0, 0))
Y = Vector((0, 1, 0))
Z = Vector((0, 0, 1))
OBJECT_PATHS = ("location", "rotation_euler", "rotation_quaternion", "scale")


# ---------------------------------------------------------------- curvas de tempo

def smooth(a: float, b: float, t: float) -> float:
    if t <= a:
        return 0.0
    if t >= b:
        return 1.0
    x = (t - a) / (b - a)
    return x * x * (3 - 2 * x)


def bump(a: float, peak: float, b: float, t: float) -> float:
    """Sobe de a até peak e volta a zero em b (suave)."""
    return smooth(a, peak, t) * (1.0 - smooth(peak, b, t))


def wave(t: float, period: float, phase: float = 0.0) -> float:
    return math.sin(2 * math.pi * t / period + phase)


# ---------------------------------------------------------------- cena e ações

def import_fbx(src: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=src)
    bpy.context.scene.render.fps = FPS
    arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    mesh = next(o for o in bpy.data.objects if o.type == "MESH")
    return arm, mesh


def channelbags(action) -> list:
    return [cb for layer in action.layers for strip in layer.strips for cb in strip.channelbags]


def strip_object_keys(action) -> None:
    """O Tripo grava posição/rotação/escala do objeto no clipe; isso zera a escala de jogo."""
    for cb in channelbags(action):
        for fc in list(cb.fcurves):
            if fc.data_path in OBJECT_PATHS:
                cb.fcurves.remove(fc)


def adopt_tripo_actions(names: list[str]) -> list:
    """Renomeia os clipes do Tripo na ordem do export e tira as chaves de objeto."""
    acts = sorted(bpy.data.actions, key=lambda a: a.name)
    if len(acts) != len(names):
        raise RuntimeError(f"esperava {len(names)} clipes do Tripo, achei {[a.name for a in acts]}")
    for act, name in zip(acts, names):
        print("TRIPO", act.name, "->", name, tuple(act.frame_range))
        act.name = name
        act.use_fake_user = True
        strip_object_keys(act)
    return acts


def make_in_place(action, bones: tuple[str, ...]) -> None:
    """Tira o deslocamento acumulado (andar no lugar): o jogo é quem move o corpo."""
    for cb in channelbags(action):
        for fc in cb.fcurves:
            if not fc.data_path.endswith(".location"):
                continue
            if fc.data_path.split('"')[1] not in bones or len(fc.keyframe_points) < 2:
                continue
            pts = fc.keyframe_points
            f0, f1 = pts[0].co.x, pts[-1].co.x
            drift = pts[-1].co.y - pts[0].co.y
            for p in pts:
                k = (p.co.x - f0) / (f1 - f0)
                p.co.y -= drift * k
                p.handle_left.y -= drift * k
                p.handle_right.y -= drift * k
            fc.update()


def remove_actions(prefix: str) -> None:
    for act in [a for a in bpy.data.actions if a.name.startswith(prefix)]:
        bpy.data.actions.remove(act)


def action_sampler(action):
    """Lê rotação/posição de cada osso de uma ação em qualquer quadro (para usar de base)."""
    curves = {}
    for cb in channelbags(action):
        for fc in cb.fcurves:
            if fc.data_path.startswith('pose.bones["'):
                bone = fc.data_path.split('"')[1]
                prop = fc.data_path.rsplit(".", 1)[1]
                curves[(bone, prop, fc.array_index)] = fc
    first, last = action.frame_range

    def sample(bone: str, prop: str, n: int, frame: float) -> list:
        vals = []
        for i in range(n):
            fc = curves.get((bone, prop, i))
            if fc is not None:
                vals.append(fc.evaluate(frame))
            elif (prop == "rotation_quaternion" and i == 0) or prop == "scale":
                vals.append(1.0)
            else:
                vals.append(0.0)
        return vals

    return sample, first, last


def local_axis(bone, axis_world: Vector) -> Vector:
    return (bone.matrix_local.to_3x3().inverted() @ axis_world).normalized()


def _base_pose(b, base, t: float, speed: float):
    if not base:
        return Quaternion(), Vector(), Vector((1, 1, 1))
    sample, first, last = base
    span = max(last - first, 1)
    frame = first + (t * FPS * speed) % span
    return (Quaternion(sample(b.name, "rotation_quaternion", 4, frame)),
            Vector(sample(b.name, "location", 3, frame)),
            Vector(sample(b.name, "scale", 3, frame)))


def _root_delta(b, root_off: Vector, root_rot):
    """Converte deslocamento/rotação em torno de um pivô (mundo) em pose local do osso raiz."""
    delta = root_off.copy()
    q = Quaternion()
    if root_rot:
        axis, ang, pivot = root_rot
        v = pivot - b.head_local
        delta += v - Quaternion(axis, ang).to_matrix() @ v
        q = Quaternion(local_axis(b, axis), ang)
    return b.matrix_local.to_3x3().inverted() @ delta, q


def bake(arm, name: str, dur: float, fn, root: str, base=None, speed: float = 1.0, scales=None,
         skip_base: tuple[str, ...] = ()):
    """Grava a ação `name` amostrando `fn(t)` a cada quadro. `scales(t)` -> {osso: Vector} opcional.

    `skip_base`: ossos que ignoram a ação de base (ficam só com a pose de `fn`)."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = act
    frames = int(round(dur * FPS))
    for f in range(frames + 1):
        t = f / FPS
        rots, root_off, root_rot = fn(t)
        extra_scale = scales(t) if scales else {}
        for pb in arm.pose.bones:
            b = pb.bone
            q, loc, scl = _base_pose(b, None if b.name in skip_base else base, t, speed)
            for axis, ang in rots.get(b.name, []):
                q = q @ Quaternion(local_axis(b, axis), ang)
            if b.name == root:
                d_loc, d_q = _root_delta(b, root_off, root_rot)
                loc, q = loc + d_loc, q @ d_q
            if b.name in extra_scale:
                scl = Vector(a * s for a, s in zip(scl, extra_scale[b.name]))
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = q
            pb.location = loc
            pb.scale = scl
            for prop in ("rotation_quaternion", "location", "scale"):
                pb.keyframe_insert(prop, frame=f + 1)
    act.frame_range = (1, frames + 1)
    print("ANIM", name, dur)
    return act


# ---------------------------------------------------------------- malha

def remove_small_islands(mesh, keep_ratio: float) -> int:
    """Apaga ilhas soltas com menos de keep_ratio dos vértices da maior (lixo da geração)."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    bm.verts.ensure_lookup_table()
    seen, islands = set(), []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack, part = [v], []
        while stack:
            x = stack.pop()
            if x.index in seen:
                continue
            seen.add(x.index)
            part.append(x)
            stack.extend(e.other_vert(x) for e in x.link_edges)
        islands.append(part)
    biggest = max(len(p) for p in islands)
    doomed = [v for p in islands if len(p) < biggest * keep_ratio for v in p]
    bmesh.ops.delete(bm, geom=doomed, context="VERTS")
    bm.to_mesh(mesh.data)
    bm.free()
    return len(doomed)


# ---------------------------------------------------------------- saída

def export_glb(arm, out_glb: str, scale: float, yaw_deg: float, idle: str) -> None:
    """Escala de jogo e giro para a frente do modelo ficar em +Z do glTF (Blender -Y)."""
    arm.rotation_mode = "XYZ"
    arm.rotation_euler = (0, 0, math.radians(yaw_deg))
    arm.scale = (scale,) * 3
    arm.animation_data.action = bpy.data.actions[idle]
    bpy.ops.export_scene.gltf(filepath=out_glb, export_format="GLB", export_animations=True,
                              export_animation_mode="ACTIONS", export_yup=True,
                              export_force_sampling=True, export_frame_step=1)
    print("EXPORTED", out_glb)


def setup_render(ortho: float):
    scn = bpy.context.scene
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE", "BLENDER_WORKBENCH"):
        try:
            scn.render.engine = eng
            break
        except TypeError:
            continue
    scn.render.resolution_x = scn.render.resolution_y = 320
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
    cam.data.ortho_scale = ortho
    return cam


def shot(cam, path: str, center: Vector, direction, frame: int) -> None:
    scn = bpy.context.scene
    scn.frame_set(frame)
    cam.location = center + Vector(direction).normalized() * 30
    cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True)


def render_sheet(arm, names: list[str], out_dir: str, height: float, side_dir, front_dir) -> None:
    """4 quadros por animação (de lado) e uma vista de frente, já com a escala de jogo."""
    cam = setup_render(height * 1.6)
    center = Vector((0, 0, height * 0.5))
    for name in names:
        act = bpy.data.actions[name]
        arm.animation_data.action = act
        a, b = (int(v) for v in act.frame_range)
        for i, f in enumerate(sorted({a, a + (b - a) // 3, a + 2 * (b - a) // 3, b})):
            shot(cam, f"{out_dir}/{name}_{i}.png", center, side_dir, f)
    arm.animation_data.action = bpy.data.actions[names[0]]
    shot(cam, f"{out_dir}/pose_frente.png", center, front_dir, 1)
