"""Monta o GLB do Musgo Vivo para o Godot a partir do FBX do Tripo (rig quadrúpede + andar).

Uso: blender -b --python musgo_animacoes.py -- <fbx_tripo> <glb_saida> <pasta_conferencia>

Animações (nomes comuns do bestiário): parado, andar, ataque, cura, dano, morte.
"ataque" e "cura" têm o instante do golpe em 1,0 s; o jogo ajusta a velocidade ao aviso do servidor.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
from glb_comum import X, Y, Z, bump, smooth, wave  # noqa: E402

GAME_HEIGHT = 0.95          # m, com a flor
ROOT = "tripo::Root"
BODY = ("tripo::Spine_0", "tripo::Spine_1")
TOP = ("tripo::Spine_2", "tripo::Spine_3")
FLOWER = ("tripo::Head_0", "bone_17", "bone_18")
LEAVES = ("bone_19", "bone_20")
REAR_PIVOT = Vector((-0.3, 0.0, 0.0))     # o musgo olha para +X no rig
FRONT_PIVOT = Vector((0.3, 0.0, 0.0))
PLATE_MAX_VERTS = 100       # a placa solta gerada atrás é uma ilha grande com poucos vértices
PLATE_MIN_SIZE = 0.4


def flower_sway(t: float, amp: float, period: float) -> dict:
    return {b: [(X, amp * (1 + i) * wave(t, period, 0.7 * i)), (Y, 0.5 * amp * wave(t, period * 1.3, i))]
            for i, b in enumerate(FLOWER)}


def pose_parado(t: float):
    r = flower_sway(t, 0.05, 3.0)
    r[TOP[0]] = [(Y, 0.03 * wave(t, 3.0))]
    for i, leaf in enumerate(LEAVES):
        r[leaf] = [(Z, 0.08 * wave(t, 2.4, i * 1.7))]
    return r, Vector((0, 0, 0.006 * wave(t, 3.0))), None


def pose_ataque(t: float):
    """Junta ar inclinado para trás e solta os esporos em 1,0 s, de cabeça baixa."""
    wind = smooth(0.0, 0.85, t) * (1 - smooth(0.9, 1.0, t))
    puff = bump(0.9, 1.0, 1.6, t)
    r = flower_sway(t, 0.12 * wind, 0.25)
    for b in FLOWER:
        r[b].append((Y, -0.35 * wind + 0.6 * puff))
    r[TOP[0]] = [(Y, -0.12 * wind + 0.2 * puff)]
    pitch = -0.14 * wind + 0.18 * puff
    return r, Vector((0, 0, 0.02 * puff)), (Y, pitch, REAR_PIVOT if pitch < 0 else FRONT_PIVOT)


def pose_cura(t: float):
    """Ergue a flor e balança devagar; a cura sai em 1,0 s."""
    lift = smooth(0.0, 0.5, t) * (1 - smooth(1.1, 1.6, t))
    glow = bump(0.85, 1.0, 1.4, t)
    r = flower_sway(t, 0.06, 0.8)
    for b in FLOWER:
        r[b].append((Y, -0.15 * lift))
    for i, leaf in enumerate(LEAVES):
        r[leaf] = [(Z, (0.3 * lift + 0.2 * glow) * (1 if i else -1))]
    return r, Vector((0, 0, 0.03 * lift + 0.03 * glow)), None


def cura_scale(t: float) -> dict:
    s = 1 + 0.25 * bump(0.85, 1.0, 1.4, t)
    return {FLOWER[0]: Vector((s, s, s))}


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = flower_sway(t, 0.25 * k, 0.2)
    return r, Vector((-0.03 * k, 0, 0)), (Y, -0.12 * k, REAR_PIVOT)


def pose_morte(t: float):
    fall = smooth(0.0, 1.2, t)
    r = {b: [(Y, 0.5 * fall * (i + 1))] for i, b in enumerate(FLOWER)}
    for i, leaf in enumerate(LEAVES):
        r[leaf] = [(Y, 0.6 * fall), (Z, 0.4 * fall * (1 if i else -1))]
    return r, Vector((0, 0, 0)), None


def morte_scale(t: float) -> dict:
    fall = smooth(0.0, 1.2, t)
    return {ROOT: Vector((1 + 0.12 * fall, 1 + 0.12 * fall, 1 - 0.4 * fall))}


ANIMS = {
    "parado": (3.0, pose_parado, None),
    "ataque": (1.6, pose_ataque, None),
    "cura": (1.6, pose_cura, cura_scale),
    "dano": (0.5, pose_dano, None),
    "morte": (1.5, pose_morte, morte_scale),
}


def remove_plate(mesh) -> int:
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    seen, doomed = set(), []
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
        size = max(max(p.co[i] for p in part) - min(p.co[i] for p in part) for i in range(3))
        if len(part) < PLATE_MAX_VERTS and size > PLATE_MIN_SIZE:
            doomed.extend(part)
    bmesh.ops.delete(bm, geom=doomed, context="VERTS")
    bm.to_mesh(mesh.data)
    bm.free()
    return len(doomed)


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    arm, mesh = g.import_fbx(src)
    arm.name, mesh.name = "MusgoVivo", "MusgoVivo_Corpo"
    print("PLACA removida, vértices:", remove_plate(mesh))
    g.adopt_tripo_actions(["andar"])
    for name, (dur, fn, scales) in ANIMS.items():
        g.bake(arm, name, dur, fn, ROOT, scales=scales)
    g.export_glb(arm, out_glb, GAME_HEIGHT, -90, "parado")
    g.render_sheet(arm, ["parado", "andar"] + [n for n in ANIMS if n != "parado"], out_dir,
                   GAME_HEIGHT, (1, 0, 0.15), (0, -1, 0.15))


main()
