"""Caramujo (API do Tripo, P2): pé em 3 ossos, concha rígida, cabeça e duas antenas; feito aqui.

Uso: blender -b --python caramujo_animacoes.py -- <fbx> <glb_saida> <pasta_conferencia>
A malha vem deitada ao longo de Y com a cabeça em +Y; o script gira 180° para a cabeça ficar em -Y (frente do glTF).
Clipes: parado, andar (onda no pé), ataque (mordida, golpe em 1,0 s), dano (recolhe as antenas),
morte (entra na concha e tomba).
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402
from glb_comum import X, Y, Z, bump, smooth  # noqa: E402

GAME_LENGTH = 1.2
ROOT = "raiz"
FOOT_Z = 0.16           # abaixo disso é pé
SHELL_Z = 0.2           # acima disso (e atrás do pescoço) é concha
NECK_Y = -0.28          # à frente disso (y menor) é cabeça
STALK_Z = 0.3           # acima disso, na cabeça, são antenas
STALKS = ("antena_e", "antena_d")
SHELL_BACK_Y = 0.12      # atrás disso a concha desce quase até o chão


def pose_parado(t: float):
    s = math.sin(2 * math.pi * t / 2.8)
    r = {"antena_e": [(X, 0.12 * s)], "antena_d": [(X, -0.12 * math.sin(2 * math.pi * t / 2.1))],
         "cabeca": [(Z, 0.08 * s)]}
    return r, Vector(), None


def pose_andar(t: float):
    r = {}
    for i in range(3):
        r[f"pe_{i}"] = [(X, 0.12 * math.sin(2 * math.pi * (t / 1.4 - i / 3)))]
    r["cabeca"] = [(X, 0.08 * math.sin(2 * math.pi * t / 1.4))]
    return r, Vector((0, 0, 0.004 * math.sin(4 * math.pi * t / 1.4))), None


def pose_ataque(t: float):
    """Puxa a cabeça para trás e morde à frente em 1,0 s."""
    back = smooth(0.0, 0.8, t) * (1 - smooth(0.88, 1.0, t))
    hit = bump(0.88, 1.0, 1.6, t)
    r = {"cabeca": [(X, -0.35 * back + 0.6 * hit)], "pe_2": [(X, -0.1 * back + 0.12 * hit)],
         "antena_e": [(X, -0.3 * back)], "antena_d": [(X, -0.3 * back)]}
    return r, Vector((0, 0.04 * back - 0.06 * hit, 0)), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    return {"cabeca": [(X, -0.3 * k)], "pe_2": [(X, -0.1 * k)]}, Vector((0, 0.03 * k, 0)), None


def pose_morte(t: float):
    k = smooth(0.0, 0.9, t)
    tip = smooth(0.6, 1.6, t)
    r = {"cabeca": [(X, -0.5 * k)], "pe_2": [(X, -0.2 * k)]}
    return r, Vector((0, 0, -0.03 * k)), (Y, 0.9 * tip, Vector((0.3, 0, 0)))


def scales_dano(t: float) -> dict:
    k = 1 - 0.6 * bump(0.0, 0.08, 0.5, t)
    return {s: Vector((k, k, k)) for s in STALKS}


def scales_morte(t: float) -> dict:
    k = 1 - 0.8 * smooth(0.0, 0.7, t)
    out = {s: Vector((k, k, k)) for s in STALKS}
    h = 1 - 0.5 * smooth(0.0, 0.9, t)
    out["cabeca"] = Vector((h, h, h))
    return out


def build_bones(mesh) -> list:
    vs = [v.co for v in mesh.data.vertices]
    tail_y = max(v.y for v in vs)
    head_y = min(v.y for v in vs)
    foot = ra.centerline(mesh, 1, 3, tail_y - 0.05, NECK_Y, keep=lambda v: v.z < FOOT_Z)
    shell = [v for v in vs if v.z > SHELL_Z and v.y > NECK_Y]
    shell_c = sum(shell, Vector()) / len(shell)
    head = [v for v in vs if v.y < NECK_Y and v.z < STALK_Z]
    head_c = sum(head, Vector()) / len(head)
    bones = [(ROOT, tuple(foot[1] - Vector((0, 0, 0.05))), tuple(foot[1]), None)]
    bones += ra.chain("pe", foot, ROOT)
    bones.append(("concha", tuple(Vector((shell_c.x, shell_c.y, SHELL_Z))), tuple(shell_c + Vector((0, 0, 0.2))), ROOT))
    bones.append(("cabeca", tuple(foot[-1]), tuple(Vector((head_c.x, head_y + 0.05, head_c.z))), "pe_2"))
    for name, sign in (("antena_e", 1), ("antena_d", -1)):
        st = [v for v in vs if v.y < NECK_Y and v.z > STALK_Z and v.x * sign > 0] or head
        top = max(st, key=lambda v: v.z)
        bones.append((name, (top.x * 0.6, head_c.y, STALK_Z), tuple(top), "cabeca"))
    return bones


def region(co):
    if co.y < NECK_Y:
        if co.z > STALK_Z:
            return {"antena_e"} if co.x > 0 else {"antena_d"}
        return {"cabeca", "pe_2"}
    if co.z > SHELL_Z or (co.y > SHELL_BACK_Y and co.z > 0.05):
        return {"concha"}
    return {"pe_0", "pe_1", "pe_2"}


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    mesh, size = ra.load_mesh(src, "Caramujo_Corpo")
    ra.yaw_mesh(mesh, math.pi)       # o Tripo pôs a cabeça em +Y; a frente do glTF é -Y
    arm = ra.make_armature("Caramujo", build_bones(mesh))
    ra.skin(mesh, arm, region)
    for name, dur, fn, sc in (("parado", 2.8, pose_parado, None), ("andar", 1.4, pose_andar, None),
                              ("ataque", 1.6, pose_ataque, None), ("dano", 0.5, pose_dano, scales_dano),
                              ("morte", 1.8, pose_morte, scales_morte)):
        g.bake(arm, name, dur, fn, ROOT, scales=sc)
    g.export_glb(arm, out_glb, GAME_LENGTH / size.y, 0, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "dano", "morte"], out_dir,
                   GAME_LENGTH * 0.9, (1, -0.3, 0.3), (0, -1, 0.3))


main()
