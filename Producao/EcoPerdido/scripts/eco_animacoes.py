"""Eco Perdido (API do Tripo, P2): figura bípede de eco; esqueleto de rig_biped.

Uso: blender -b --python eco_animacoes.py -- <fbx> <glb_saida> <pasta_conferencia>
Frente em +X. Não anda no combate (o clipe andar existe para a cena de teste e deslizes).
Clipes: parado (flutua), andar, ataque (golpe que repete a mira, em 1,0 s), dano,
morte (ajoelha e se desfaz em nada).
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402
import rig_biped as rb  # noqa: E402
from glb_comum import X, Y, bump, smooth  # noqa: E402

GAME_HEIGHT = 1.7
ROOT = "raiz"
ARM_DROP = 0.15
MEDIDAS = rb.Medidas(hip_z=0.32, shoulder_z=0.64, shoulder_y=0.15, neck_z=0.78, arm_y=0.13)


def pose_parado(t: float):
    s = math.sin(2 * math.pi * t / 3.0)
    r = rb.arms({}, ARM_DROP + 0.05 * s, 0.05 * s, -0.05 * s, 0.1)
    r["cabeca"] = [(X, 0.06 * s)]
    r["peito"] = [(Y, 0.04 * s)]
    return r, Vector((0, 0, 0.012 * (1 + s))), None


def pose_andar(t: float):
    s = math.sin(2 * math.pi * t / 1.2)
    r = rb.arms({}, ARM_DROP, -0.25 * s, 0.25 * s, 0.15)
    rb.legs(r, 0.35 * s)
    r["coluna"] = [(Y, 0.08)]
    return r, Vector((0, 0, 0.01 * abs(s))), None


def pose_ataque(t: float):
    """Ergue o braço direito e corta à frente em 1,0 s; o esquerdo acompanha."""
    up = smooth(0.0, 0.8, t) * (1 - smooth(0.86, 1.0, t))
    hit = bump(0.86, 1.0, 1.6, t)
    r = rb.arms({}, ARM_DROP, -0.2 * up, -1.6 * up + 1.2 * hit, 0.3 * up)
    r["peito"] = [(Y, -0.15 * up + 0.3 * hit)]
    rb.legs(r, -0.15 * hit, 0.05 * up)
    return r, Vector((0.03 * hit, 0, 0)), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = rb.arms({}, ARM_DROP - 0.3 * k, -0.2 * k, -0.2 * k)
    r["peito"] = [(Y, -0.25 * k)]
    r["cabeca"] = [(Y, -0.2 * k)]
    return r, Vector((-0.03 * k, 0, 0)), None


def pose_morte(t: float):
    kneel = smooth(0.0, 0.8, t)
    r = rb.arms({}, ARM_DROP + 0.2 * kneel, 0.1 * kneel, 0.1 * kneel)
    rb.legs(r, 0.0, 0.7 * kneel)
    r["coluna"] = [(Y, 0.4 * kneel)]
    r["cabeca"] = [(Y, 0.3 * kneel)]
    return r, Vector((0, 0, -0.12 * kneel)), None


def scales_morte(t: float) -> dict:
    k = max(0.02, 1 - smooth(0.9, 2.0, t))
    return {ROOT: Vector((k, k, k))}


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    mesh, size = ra.load_mesh(src, "EcoPerdido_Corpo")
    bones, region = rb.build(mesh, MEDIDAS)
    arm = ra.make_armature("EcoPerdido", bones)
    ra.skin(mesh, arm, region)
    for name, dur, fn, sc in (("parado", 3.0, pose_parado, None), ("andar", 1.2, pose_andar, None),
                              ("ataque", 1.6, pose_ataque, None), ("dano", 0.5, pose_dano, None),
                              ("morte", 2.2, pose_morte, scales_morte)):
        g.bake(arm, name, dur, fn, ROOT, scales=sc)
    g.export_glb(arm, out_glb, GAME_HEIGHT / size.z, -90, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "dano", "morte"], out_dir,
                   GAME_HEIGHT * 1.1, (1, -0.7, 0.2), (0, -1, 0.1))


main()
