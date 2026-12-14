"""Monta o GLB da Garça de Cinza para o Godot a partir do FBX do Tripo (rig de ave, sem clipes).

Uso: blender -b --python garca_animacoes.py -- <fbx_tripo> <glb_saida> <pasta_conferencia>

O modelo veio de asas abertas (vistas da usuária). O Tripo não tem clipes de ave, então tudo é
feito aqui. A pose de descanso abaixa e recolhe um pouco as asas (WING_REST) para não ocupar o
mapa; os golpes as abrem.
Clipes: parado, andar (passo saltado com batida de asa), ataque (leque: golpe em 1,0 s),
pouso (sobe e cai: golpe em 1,0 s), dano, morte.
O rig tem uma só corrente de perna (as duas pernas finas ficaram juntas).
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
from glb_comum import X, Y, Z, bump, smooth, wave  # noqa: E402

GAME_HEIGHT = 2.8           # m, dos pés ao penacho
ROOT = "tripo::Root"
BODY = "tripo::Spine_0"
NECK = ("tripo::Head_0", "tripo::Head_1")
CREST = ("tripo::Head_2", "bone_4", "bone_8", "bone_9")
BEAK = ("bone_6", "bone_7")
WING_L = ("tripo::Spine_1", "bone_11", "bone_12", "bone_13")    # asa em +Y
WING_R = ("bone_14", "bone_15", "bone_16", "bone_17")            # asa em -Y
LEG = ("tripo::0_Left_Limb_0", "tripo::0_Left_Limb_1", "tripo::0_Left_Limb_2", "tripo::0_Left_Limb_3")
# asas em descanso: caídas (rad em X), puxadas para trás (Z) e com as pontas curvadas para baixo
WING_REST = {"droop": 0.18, "sweep": 0.5, "curl": 0.08}


def wings(r: dict, droop: float = 0.0, sweep: float = 0.0, curl: float = 0.0) -> dict:
    """Asas a partir do descanso. droop>0 abaixa, sweep>0 leva as pontas para trás, curl dobra as pontas."""
    d = WING_REST["droop"] + droop
    s = WING_REST["sweep"] + sweep
    c = WING_REST["curl"] + curl
    for chain, side in ((WING_L, 1), (WING_R, -1)):
        r.setdefault(chain[0], []).extend([(X, -side * d), (Z, side * s)])
        for b in chain[1:]:
            r.setdefault(b, []).append((X, -side * c))
    return r


def head(r: dict, pitch: float = 0.0, turn: float = 0.0, crest: float = 0.0) -> dict:
    """pitch>0 baixa o pescoço para a frente; turn gira a cabeça; crest balança o penacho."""
    r.setdefault(NECK[0], []).append((Y, pitch * 0.6))
    r.setdefault(NECK[1], []).extend([(Y, pitch * 0.4), (Z, turn)])
    for i, b in enumerate(CREST):
        r.setdefault(b, []).append((X, crest * (1 if i % 2 else -1)))
    return r


def legs(r: dict, tuck: float) -> dict:
    """tuck>0 dobra a perna para trás (no ar ou ao cair)."""
    r.setdefault(LEG[1], []).append((Y, 0.6 * tuck))
    r.setdefault(LEG[2], []).append((Y, -1.0 * tuck))
    return r


def pose_parado(t: float):
    r = wings({}, 0.03 * wave(t, 3.0), 0.04 * wave(t, 3.0, 0.7))
    head(r, 0.06 * wave(t, 3.0, 1.2), 0.12 * wave(t, 6.0), 0.15 * wave(t, 1.5))
    r[BODY] = [(Y, 0.03 * wave(t, 3.0))]
    return r, Vector((0, 0, 0.002 * wave(t, 3.0))), None


def pose_andar(t: float):
    """Passo saltado: sobe e desce uma vez por ciclo com uma batida de asa."""
    p = t / 1.2
    hop = 0.5 - 0.5 * wave(p, 1.0, 1.5708)      # 0 no chão, 1 no alto
    r = wings({}, -0.45 * wave(p, 1.0), -0.15 * hop, 0.1 * wave(p, 1.0, 0.8))
    head(r, 0.15 - 0.08 * hop, 0.0, 0.25 * wave(p, 1.0, 2.0))
    r[BODY] = [(Y, 0.12)]
    legs(r, 0.5 * hop)
    return r, Vector((0, 0, 0.018 * hop)), None


def pose_ataque(t: float):
    """Leque: ergue as asas para trás e varre para a frente em 1,0 s."""
    up = smooth(0.0, 0.8, t) * (1 - smooth(0.85, 1.0, t))
    hit = bump(0.85, 1.0, 1.6, t)
    r = wings({}, -1.1 * up - 0.1 * hit, 0.5 * up - 1.1 * hit, -0.1 * up + 0.1 * hit)
    head(r, -0.35 * up + 0.4 * hit, 0.0, 0.3 * up)
    r[BEAK[1]] = [(Y, -0.25 * hit)]
    r[BODY] = [(Y, -0.12 * up + 0.18 * hit)]
    return r, Vector((-0.01 * up + 0.015 * hit, 0, 0)), None


def pose_pouso(t: float):
    """Agacha, sobe batendo as asas e cai de asas abertas no chão em 1,0 s."""
    crouch = bump(0.0, 0.15, 0.3, t) + bump(0.9, 1.0, 1.3, t)
    air = smooth(0.15, 0.6, t) * (1 - smooth(0.8, 1.0, t))
    flap = wave(t - 0.2, 0.33) * smooth(0.15, 0.3, t) * (1 - smooth(0.7, 0.85, t))
    slam = bump(0.8, 1.0, 1.5, t)
    r = wings({}, -0.7 * flap - 0.4 * air + 0.25 * slam, -0.45 * slam - 0.2 * air, 0.1 * slam)
    head(r, -0.2 * air + 0.3 * slam, 0.0, 0.3 * flap)
    r[BODY] = [(Y, 0.15 * crouch - 0.1 * air)]
    legs(r, 0.6 * air + 0.4 * crouch)
    return r, Vector((0, 0, 0.12 * air - 0.03 * crouch)), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = wings({}, -0.4 * k, -0.2 * k)
    head(r, -0.3 * k, 0.2 * k, 0.4 * k)
    r[BODY] = [(Y, -0.15 * k)]
    return r, Vector((-0.012 * k, 0, 0)), None


def pose_morte(t: float):
    """Os joelhos cedem, o corpo desce ao chão, as asas se abrem caídas e o pescoço deita à frente."""
    drop = smooth(0.2, 1.2, t)
    neck = smooth(0.6, 1.7, t)
    r = wings({}, -0.18 * drop, -0.35 * drop, 0.12 * drop)
    head(r, 1.3 * neck, 0.3 * neck, 0.0)
    r[BODY] = [(Y, 0.25 * drop)]
    legs(r, 1.1 * drop)
    return r, Vector((0, 0, -0.1 * drop)), (X, 0.12 * drop, Vector((0, 0, 0)))


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    arm, mesh = g.import_fbx(src)
    arm.name, mesh.name = "GarcaDeCinza", "GarcaDeCinza_Corpo"
    height = max((mesh.matrix_world @ v.co).z for v in mesh.data.vertices)
    for name, dur, fn in (("parado", 3.0, pose_parado), ("andar", 1.2, pose_andar),
                          ("ataque", 1.6, pose_ataque), ("pouso", 1.6, pose_pouso),
                          ("dano", 0.5, pose_dano), ("morte", 2.0, pose_morte)):
        g.bake(arm, name, dur, fn, ROOT)
    g.export_glb(arm, out_glb, GAME_HEIGHT / height, -90, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "pouso", "dano", "morte"], out_dir,
                   GAME_HEIGHT * 2.0, (1, -1, 0.35), (0, -1, 0.15))


main()
