"""Monta o GLB do Siri de Sal para o Godot a partir do FBX do Tripo (rig octópode + andar).

Uso: blender -b --python siri_animacoes.py -- <fbx_tripo> <glb_saida> <pasta_conferencia>

O rig do Tripo deixa as pinças caídas abaixo do chão; toda animação leva um ajuste que as
ergue à frente do corpo (CLAW_REST). O andar do Tripo vira "andar" (no lugar, com as pinças
fora do clipe do Tripo, que as estica).
Feitos aqui: parado, ataque (pinça, golpe em 1,0 s), dano, morte.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
from glb_comum import X, Y, Z, bump, smooth, wave  # noqa: E402

GAME_WIDTH = 1.8            # m, de ponta a ponta das patas
ROOT = "tripo::Root"
CLAW_A = ("tripo::0_Right_Limb_0", "tripo::0_Right_Limb_1", "tripo::0_Right_Limb_2")
CLAW_B = ("tripo::2_Right_Limb_0", "tripo::2_Right_Limb_1", "tripo::2_Right_Limb_2")
PINCER_A = ("tripo::0_Right_Limb_3", "bone_7")
PINCER_B = ("tripo::2_Right_Limb_3",)
EYES = ("bone_1", "bone_2")
# corrente que o rig liga à carapaça e à pinça; o andar do Tripo a mexe como perna e estica a pinça
SHELL = ("tripo::1_Right_Limb_0", "tripo::1_Right_Limb_1", "bone_38", "bone_39",
         "tripo::Head_0", "tripo::Head_1", "bone_36", "bone_37")
LEGS_A = ("bone_23", "bone_25", "tripo::1_Left_Limb_0", "bone_29", "tripo::0_Left_Limb_0")
LEGS_B = ("bone_12", "tripo::2_Left_Limb_0", "bone_16", "tripo::3_Left_Limb_0", "tripo::3_Right_Limb_0")
CLAW_LIFT = -0.75           # rad em Y: ergue a pinça (o siri olha para +X no rig)


def claw_rest(r: dict, lift: float = 0.0, side_a: float = 0.0, side_b: float = 0.0) -> dict:
    """Pinças erguidas à frente; `lift` sobe mais, `side_*` abre/fecha em Z."""
    for chain, side, sign in ((CLAW_A, side_a, 1), (CLAW_B, side_b, -1)):
        r.setdefault(chain[0], []).extend([(Y, CLAW_LIFT + lift), (Z, sign * side)])
        r.setdefault(chain[1], []).append((Y, 0.35))
    return r


def legs(r: dict, amount: float, curl: float = 0.0) -> dict:
    """amount: abre/fecha as patas (pisar); curl: encolhe (morte)."""
    for i, b in enumerate(LEGS_A):
        r.setdefault(b, []).extend([(Z, amount * (1 if i % 2 else -1)), (X, -curl)])
    for i, b in enumerate(LEGS_B):
        r.setdefault(b, []).extend([(Z, amount * (1 if i % 2 else -1)), (X, curl)])
    return r


def pose_parado(t: float):
    r = claw_rest({}, 0.05 * wave(t, 2.5), 0.04 * wave(t, 2.5, 1.0), 0.04 * wave(t, 2.5, 2.0))
    for i, e in enumerate(EYES):
        r[e] = [(Z, 0.15 * wave(t, 1.7, i * 1.3))]
    for b in PINCER_A + PINCER_B:
        r[b] = [(Z, 0.12 * max(0.0, wave(t, 1.25)))]
    return r, Vector((0, 0, 0.004 * wave(t, 2.5))), None


def andar_offset(t: float):
    return claw_rest({}, 0.0, 0.05 * wave(t, 0.9), -0.05 * wave(t, 0.9)), Vector(), None


def pose_ataque(t: float):
    """Ergue a pinça direita alta e bate para baixo em 1,0 s."""
    up = smooth(0.0, 0.8, t) * (1 - smooth(0.88, 1.0, t))
    slam = bump(0.88, 1.0, 1.6, t)
    r = claw_rest({}, -0.9 * up + 0.5 * slam, 0.3 * up, 0.0)
    for b in PINCER_A:
        r[b] = [(Z, 0.5 * up - 0.2 * slam)]
    r[EYES[0]] = [(Y, -0.2 * up)]
    pitch = -0.08 * up + 0.06 * slam
    return legs(r, 0.05 * up), Vector((0.02 * slam, 0, 0.01 * up)), (Y, pitch, Vector((-0.2, 0, 0)))


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = claw_rest({}, -0.3 * k, 0.4 * k, 0.4 * k)
    for e in EYES:
        r[e] = [(Y, 0.5 * k)]
    return legs(r, 0.1 * k), Vector((-0.04 * k, 0, 0)), None


def pose_morte(t: float):
    """As patas encolhem e o corpo desce até o chão; as pinças fecham no peito."""
    fold = smooth(0.0, 1.2, t)
    r = claw_rest({}, 0.45 * fold, -0.3 * fold, -0.3 * fold)
    for e in EYES:
        r[e] = [(Y, 0.9 * fold)]
    return legs(r, 0.0, 0.6 * fold), Vector((0, 0, -0.12 * fold)), None


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    arm, mesh = g.import_fbx(src)
    arm.name, mesh.name = "SiriDeSal", "SiriDeSal_Corpo"
    g.adopt_tripo_actions(["_andar_tripo"])
    walk = bpy.data.actions["_andar_tripo"]
    g.make_in_place(walk, (ROOT,))
    base = g.action_sampler(walk)
    g.bake(arm, "andar", (walk.frame_range[1] - walk.frame_range[0]) / g.FPS, andar_offset, ROOT, base=base,
           skip_base=CLAW_A + CLAW_B + PINCER_A + PINCER_B + SHELL)
    g.remove_actions("_")
    for name, dur, fn in (("parado", 2.5, pose_parado), ("ataque", 1.6, pose_ataque),
                          ("dano", 0.5, pose_dano), ("morte", 1.6, pose_morte)):
        g.bake(arm, name, dur, fn, ROOT)
    g.export_glb(arm, out_glb, GAME_WIDTH, -90, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "dano", "morte"], out_dir,
                   GAME_WIDTH * 0.6, (1, 0, 0.15), (0, -1, 0.15))


main()
