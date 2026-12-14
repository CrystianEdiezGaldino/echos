"""Sineiro Vazio (API do Tripo, P2): sino de bronze com pernas e braços; esqueleto feito aqui.

Uso: blender -b --python sineiro_animacoes.py -- <fbx> <glb_saida> <pasta_conferencia>
Frente em +X. Ossos: raiz, sino, perna_e/d (2), braco_e/d (3, os martelos vão nas mãos).
Clipes: parado, andar (gingado), ataque (martelada, golpe em 1,0 s),
cura (toca o próprio sino: usada na canalização "reforço", golpe em 1,0 s), dano, morte (tomba calado).
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402
from glb_comum import X, Y, Z, bump, smooth  # noqa: E402

GAME_HEIGHT = 1.6
ROOT = "raiz"
HIP_Z = 0.27                # topo das pernas (malha de 1 unidade de altura)
ARM_Y = 0.28                # |y| a partir do qual o vértice é braço


def arms(r: dict, raise_: float, forward: float) -> dict:
    """raise_>0 ergue os braços; forward>0 leva os martelos para a frente (+X)."""
    for prefix, side in (("braco_e", 1), ("braco_d", -1)):
        r.setdefault(f"{prefix}_0", []).extend([(X, side * raise_), (Z, -side * forward)])
        r.setdefault(f"{prefix}_1", []).append((X, side * raise_ * 0.5))
    return r


def legs(r: dict, step: float) -> dict:
    """step>0: perna esquerda à frente, direita atrás."""
    r.setdefault("perna_e_0", []).append((Y, -step))
    r.setdefault("perna_d_0", []).append((Y, step))
    r.setdefault("perna_e_1", []).append((Y, 0.5 * max(0.0, step)))
    r.setdefault("perna_d_1", []).append((Y, 0.5 * max(0.0, -step)))
    return r


def pose_parado(t: float):
    s = math.sin(2 * math.pi * t / 2.6)
    r = arms({}, 0.08 * s, 0.05 * s)
    r["sino"] = [(X, 0.04 * s)]
    return r, Vector((0, 0, 0.004 * s)), None


def pose_andar(t: float):
    s = math.sin(2 * math.pi * t / 0.9)
    r = legs({}, 0.45 * s)
    arms(r, 0.1, -0.25 * s)
    r["sino"] = [(X, 0.12 * s)]
    return r, Vector((0, 0, 0.015 * abs(s))), None


def pose_ataque(t: float):
    """Ergue os dois martelos e bate à frente em 1,0 s."""
    up = smooth(0.0, 0.8, t) * (1 - smooth(0.86, 1.0, t))
    hit = bump(0.86, 1.0, 1.6, t)
    r = arms({}, 1.1 * up - 0.3 * hit, -0.4 * up + 1.0 * hit)
    r["sino"] = [(Y, -0.15 * up + 0.2 * hit)]
    return r, Vector((0.03 * hit, 0, 0)), None


def pose_cura(t: float):
    """Bate os martelos no próprio sino e o sino vibra (canalização)."""
    up = smooth(0.0, 0.8, t) * (1 - smooth(0.9, 1.0, t))
    ring = bump(0.9, 1.0, 1.6, t)
    r = arms({}, 0.6 * up, -0.9 * up - 0.5 * ring)
    r["sino"] = [(X, 0.08 * ring * math.sin(2 * math.pi * t / 0.12))]
    return r, Vector(), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = arms({}, 0.5 * k, -0.3 * k)
    r["sino"] = [(Y, -0.2 * k)]
    return r, Vector((-0.03 * k, 0, 0)), None


def pose_morte(t: float):
    """Os martelos caem, o sino tomba para trás e fica deitado, calado."""
    fall = smooth(0.3, 1.3, t)
    r = arms({}, -0.6 * smooth(0.0, 0.4, t), 0.0)
    legs(r, 0.3 * fall)
    return r, Vector(), (Y, -1.45 * fall, Vector((-0.3, 0, 0)))


def build_bones(mesh) -> list:
    vs = [v.co for v in mesh.data.vertices]
    top = max(v.z for v in vs)
    bones = [(ROOT, (0, 0, HIP_Z), (0, 0, HIP_Z + 0.08), None),
             ("sino", (0, 0, HIP_Z + 0.08), (0, 0, top), ROOT)]
    for prefix, side in (("perna_e", 1), ("perna_d", -1)):
        pts = ra.centerline(mesh, 2, 2, HIP_Z, 0.02, keep=lambda v, s=side: v.y * s > 0.05 and v.z < HIP_Z + 0.02)
        bones += ra.chain(prefix, pts, ROOT)
    for prefix, side in (("braco_e", 1), ("braco_d", -1)):
        far = max(v.y * side for v in vs)
        pts = ra.centerline(mesh, 1, 3, ARM_Y * side, far * side,
                            keep=lambda v, s=side: v.y * s > ARM_Y - 0.03 and v.z > 0.45)
        bones += ra.chain(prefix, pts, "sino")
    return bones


def island_region(isl: dict):
    """O sino (maior peça) é rígido; pernas e braços seguem só os próprios ossos."""
    c = isl["centro"]
    if isl["ordem"] == 0:
        return {"sino"}
    side = "e" if c.y > 0 else "d"
    if isl["lo"].z < HIP_Z - 0.02 and c.z < 0.62:
        return {f"perna_{side}_0", f"perna_{side}_1"}
    if abs(c.y) > 0.15 and c.z > 0.45:
        return {f"braco_{side}_{i}" for i in range(3)}
    return {"sino"}


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    mesh, size = ra.load_mesh(src, "SineiroVazio_Corpo")
    arm = ra.make_armature("SineiroVazio", build_bones(mesh))
    ra.skin(mesh, arm, island_region=island_region)
    for name, dur, fn in (("parado", 2.6, pose_parado), ("andar", 0.9, pose_andar),
                          ("ataque", 1.6, pose_ataque), ("cura", 1.6, pose_cura),
                          ("dano", 0.5, pose_dano), ("morte", 1.6, pose_morte)):
        g.bake(arm, name, dur, fn, ROOT)
    g.export_glb(arm, out_glb, GAME_HEIGHT / size.z, -90, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "cura", "dano", "morte"], out_dir,
                   GAME_HEIGHT * 1.4, (1, -0.6, 0.2), (0, -1, 0.15))


main()
