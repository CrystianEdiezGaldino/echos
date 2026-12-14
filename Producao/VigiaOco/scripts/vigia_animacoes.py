"""Monta o GLB do Vigia Oco para o Godot a partir do FBX do Tripo (rig bípede).

Uso: blender -b --python vigia_animacoes.py -- <fbx_tripo> <glb_saida> <pasta_conferencia>

Clipes do Tripo (na ordem do export, por nome): fall, hit_to_body_01, idle, walk.
Ficam parado (idle) e andar (walk, no lugar). A queda e o golpe do Tripo saem: a queda desce
abaixo do chão e o golpe termina torcido. Feitos aqui: "ataque" (o giro: varre o cone da frente
com o braço; golpe em 1,0 s), "dano" e "morte".
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
from glb_comum import X, Y, Z, bump, smooth  # noqa: E402

GAME_HEIGHT = 2.4           # m
ROOT = "BoneRoot"
TRIPO_NAMES = ["_queda", "_golpe", "parado", "andar"]
BACK_PIVOT = Vector((-0.21, 0.0, 0.0))    # borda de trás (o vigia olha para +X no rig)


def pose_ataque(t: float):
    """Gira o tronco para a direita armando o braço e varre para a esquerda em 1,0 s."""
    wind = smooth(0.0, 0.8, t) * (1 - smooth(0.85, 1.0, t))
    hit = smooth(0.85, 1.0, t) * (1 - smooth(1.15, 1.6, t))
    arm_out = smooth(0.0, 0.5, t) * (1 - smooth(1.2, 1.6, t))
    r = {
        "Waist": [(Z, -0.35 * wind + 0.45 * hit)],
        "Spine01": [(Z, -0.25 * wind + 0.35 * hit)],
        "Spine02": [(Y, 0.08 * hit)],
        "R_Upperarm": [(X, -1.25 * arm_out), (Z, -0.5 * wind + 0.9 * hit)],
        "R_Forearm": [(Y, -0.3 * wind)],
        "L_Upperarm": [(X, 0.35 * arm_out), (Z, 0.3 * wind - 0.4 * hit)],
        "L_Thigh": [(Y, -0.15 * wind)],
        "R_Thigh": [(Y, 0.12 * wind)],
    }
    return r, Vector((0.02 * hit, 0, -0.015 * wind - 0.01 * hit)), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = {
        "Spine01": [(Y, -0.15 * k)],
        "Spine02": [(Y, -0.1 * k)],
        "R_Upperarm": [(X, -0.3 * k)],
        "L_Upperarm": [(X, 0.3 * k)],
    }
    return r, Vector((-0.02 * k, 0, 0)), None


def pose_morte(t: float):
    """Os joelhos cedem um pouco e ele tomba para trás, de costas no chão.

    O pivô fica na borda de trás do corpo: girando para trás nada passa abaixo do chão."""
    buckle = bump(0.0, 0.5, 1.4, t)
    topple = smooth(0.35, 1.5, t)
    r = {
        "L_Thigh": [(Y, -0.35 * buckle)],
        "R_Thigh": [(Y, -0.3 * buckle)],
        "L_Calf": [(Y, 0.55 * buckle)],
        "R_Calf": [(Y, 0.5 * buckle)],
        "Spine01": [(Y, 0.15 * buckle)],
        "R_Upperarm": [(X, -0.7 * topple)],
        "L_Upperarm": [(X, 0.7 * topple)],
    }
    return r, Vector((0, 0, -0.03 * buckle)), (Y, -1.5 * topple, BACK_PIVOT)


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    arm, mesh = g.import_fbx(src)
    arm.name, mesh.name = "VigiaOco", "VigiaOco_Corpo"
    g.adopt_tripo_actions(TRIPO_NAMES)
    g.remove_actions("_")
    g.make_in_place(bpy.data.actions["andar"], (ROOT, "Hip"))
    g.bake(arm, "ataque", 1.6, pose_ataque, ROOT)
    g.bake(arm, "dano", 0.5, pose_dano, ROOT)
    g.bake(arm, "morte", 1.8, pose_morte, ROOT)
    g.export_glb(arm, out_glb, GAME_HEIGHT, -90, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "dano", "morte"], out_dir,
                   GAME_HEIGHT, (1, 0, 0.15), (0, -1, 0.15))


main()
