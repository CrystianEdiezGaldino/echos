"""Anil (NPC narradora, API do Tripo, P2): bípede de rig_biped + osso de cauda.

Uso: blender -b --python anil_animacoes.py -- <fbx> <glb_saida> <pasta_conferencia>
Veio em pose T, frente em +X; ARM_DROP baixa os braços em todos os clipes.
Clipes: parado, falar (gesto com a mão direita e aceno de cabeça), andar.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402
import rig_biped as rb  # noqa: E402
from glb_comum import X, Y, Z  # noqa: E402

GAME_HEIGHT = 1.5
ROOT = "raiz"
ARM_DROP = 1.2
MEDIDAS = rb.Medidas(hip_z=0.42, shoulder_z=0.64, shoulder_y=0.15, neck_z=0.74, arm_y=0.17)


def tail_x(co) -> bool:
    return co.x < -0.06 and co.z < MEDIDAS.hip_z


def tail(r: dict, t: float, period: float, amp: float) -> dict:
    r["cauda"] = [(Z, amp * math.sin(2 * math.pi * t / period))]
    return r


def pose_parado(t: float):
    s = math.sin(2 * math.pi * t / 3.2)
    r = rb.arms({}, ARM_DROP + 0.03 * s, 0.1, 0.1, 0.15)
    r["peito"] = [(Y, 0.02 * s)]
    r["cabeca"] = [(X, 0.05 * math.sin(2 * math.pi * t / 6.4))]
    return tail(r, t, 3.2, 0.25), Vector((0, 0, 0.003 * s)), None


def pose_falar(t: float):
    g1 = 0.5 + 0.5 * math.sin(2 * math.pi * t / 2.4 - math.pi / 2)
    r = rb.arms({}, ARM_DROP, 0.15, 0.2 + 0.7 * g1, 0.2 + 0.9 * g1)
    r["braco_d_0"].append((X, 0.25 * g1))
    r["cabeca"] = [(Y, 0.08 * math.sin(2 * math.pi * t / 1.2)), (Z, 0.08 * g1)]
    r["peito"] = [(Z, -0.05 * g1)]
    return tail(r, t, 2.4, 0.3), Vector(), None


def pose_andar(t: float):
    s = math.sin(2 * math.pi * t / 1.0)
    r = rb.arms({}, ARM_DROP, -0.3 * s, 0.3 * s, 0.2)
    rb.legs(r, 0.4 * s)
    return tail(r, t, 1.0, 0.35), Vector((0, 0, 0.012 * abs(s))), None


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    mesh, size = ra.load_mesh(src, "Anil_Corpo")
    bones, region = rb.build(mesh, MEDIDAS, ignore=tail_x)
    parts = ra.islands(mesh)
    tail_isl = next(p for p in parts if p["hi"].x < -0.03 and p["lo"].z < MEDIDAS.hip_z)
    tverts = [mesh.data.vertices[i].co for i in tail_isl["verts"]]
    base = max(tverts, key=lambda v: v.z)
    tip = max(tverts, key=lambda v: (v - base).length)
    bones.append(("cauda", tuple(base), tuple(tip), ROOT))
    arm = ra.make_armature("Anil", bones)
    ra.skin(mesh, arm, region, island_region=lambda isl: {"cauda"} if isl["ordem"] == tail_isl["ordem"] else None)
    for name, dur, fn in (("parado", 3.2, pose_parado), ("falar", 2.4, pose_falar), ("andar", 1.0, pose_andar)):
        g.bake(arm, name, dur, fn, ROOT)
    g.export_glb(arm, out_glb, GAME_HEIGHT / size.z, -90, "parado")
    g.render_sheet(arm, ["parado", "falar", "andar"], out_dir, GAME_HEIGHT * 1.1, (1, -0.7, 0.2), (0, -1, 0.1))


main()
