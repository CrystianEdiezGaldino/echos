"""Enguia (API do Tripo, P2): esqueleto de 7 ossos ao longo do corpo, feito aqui.

Uso: blender -b --python enguia_animacoes.py -- <fbx> <glb_saida> <pasta_conferencia>
A malha vem deitada ao longo de Y com a cabeça em +Y; o script gira 180° para a cabeça ficar em -Y (frente do glTF).
Clipes: parado, andar (nado ondulado), ataque (investida, golpe em 1,0 s), dano, morte.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402
from glb_comum import X, Z, bump, smooth  # noqa: E402

GAME_LENGTH = 2.6           # m, da boca à cauda
SEGMENTS = 7
ROOT = "raiz"


def spine_names() -> list[str]:
    return [f"corpo_{i}" for i in range(SEGMENTS)]


def undulate(t: float, amp: float, period: float, wavelength: float = 1.2) -> dict:
    """Onda lateral (em Z) que corre da cabeça para a cauda; a amplitude cresce para a cauda."""
    r = {}
    for i, b in enumerate(spine_names()):
        k = 0.35 + 0.65 * i / (SEGMENTS - 1)
        r[b] = [(Z, amp * k * math.sin(2 * math.pi * (t / period - i / (SEGMENTS * wavelength / 2))))]
    return r


def pose_parado(t: float):
    return undulate(t, 0.18, 2.4), Vector((0, 0, 0.01 * math.sin(2 * math.pi * t / 2.4))), None


def pose_andar(t: float):
    return undulate(t, 0.45, 1.0), Vector(), None


def pose_ataque(t: float):
    """Recolhe o corpo em S e dispara a cabeça para a frente em 1,0 s."""
    coil = smooth(0.0, 0.8, t) * (1 - smooth(0.88, 1.0, t))
    hit = bump(0.88, 1.0, 1.6, t)
    r = undulate(t, 0.1 * (1 - coil), 1.0)
    for i, b in enumerate(spine_names()):
        side = 1 if i % 2 else -1
        r[b].append((Z, side * 0.55 * coil))
        r[b].append((X, -0.12 * coil if i < 2 else 0.0))
    return r, Vector((0, 0.06 * coil - 0.12 * hit, 0.02 * coil)), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = {b: [(Z, (0.4 if i % 2 else -0.4) * k)] for i, b in enumerate(spine_names())}
    return r, Vector((0, 0.03 * k, 0)), None


def pose_morte(t: float):
    """Perde a força, vira de barriga para cima e fica quieta."""
    slack = smooth(0.0, 1.4, t)
    r = undulate(t, 0.25 * (1 - slack), 0.6)
    for i, b in enumerate(spine_names()):
        r[b].append((Z, 0.08 * slack * (1 if i % 2 else -1)))
    return r, Vector((0, 0, -0.02 * slack)), (Vector((0, 1, 0)), math.pi * 0.85 * smooth(0.3, 1.6, t),
                                              Vector((0, 0, 0.1)))


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    mesh, size = ra.load_mesh(src, "Enguia_Corpo")
    ra.yaw_mesh(mesh, math.pi)       # o Tripo pôs a cabeça em +Y; a frente do glTF é -Y
    half = size.y / 2
    pts = ra.centerline(mesh, 1, SEGMENTS, -half, half)
    bones = [(ROOT, tuple(pts[3] - Vector((0, 0, 0.05))), tuple(pts[3]), None)] + ra.chain("corpo", pts, ROOT)
    arm = ra.make_armature("Enguia", bones)
    ra.skin(mesh, arm)
    for name, dur, fn in (("parado", 2.4, pose_parado), ("andar", 1.0, pose_andar),
                          ("ataque", 1.6, pose_ataque), ("dano", 0.5, pose_dano), ("morte", 1.8, pose_morte)):
        g.bake(arm, name, dur, fn, ROOT)
    g.export_glb(arm, out_glb, GAME_LENGTH / size.y, 0, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "dano", "morte"], out_dir,
                   GAME_LENGTH * 0.8, (0.05, 0.0, 1.0), (0.8, -1, 0.5))


main()
