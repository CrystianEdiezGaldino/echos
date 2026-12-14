"""Gaivota de Vidro (API do Tripo, P2): esqueleto de ave feito aqui (corpo, cabeça, cauda, 3 ossos por asa).

Uso: blender -b --python gaivota_animacoes.py -- <fbx> <glb_saida> <pasta_conferencia>
O modelo veio em pose de voo (corpo de pé, asas para cima) e girado ~30° em Z: o script alinha as
pontas das asas com Y para a frente ficar em +X. A gaivota paira (HOVER) acima do chão.
Clipes: parado, andar (voo), ataque (mergulho, golpe em 1,0 s), dano, morte (cai e fica no chão).
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402
from glb_comum import X, Y, Z, bump, smooth  # noqa: E402

GAME_HEIGHT = 1.4           # m, da cauda à ponta das asas erguidas
HOVER = 0.55                # unidades da malha acima do chão
ROOT = "raiz"
WING_L = [f"asa_e_{i}" for i in range(3)]
WING_R = [f"asa_d_{i}" for i in range(3)]


def wings(r: dict, flap: float, sweep: float = 0.0) -> dict:
    """flap>0 baixa as asas (batida); sweep>0 leva as pontas para trás."""
    for chain, side in ((WING_L, 1), (WING_R, -1)):
        r.setdefault(chain[0], []).extend([(X, -side * flap), (Z, side * sweep)])
        r.setdefault(chain[1], []).append((X, -side * flap * 0.4))
    return r


def flapping(t: float, period: float, amp: float) -> float:
    return amp * (0.5 - 0.5 * math.cos(2 * math.pi * t / period))


def pose_parado(t: float):
    f = flapping(t, 0.8, 0.9)
    r = wings({}, f)
    r["cabeca"] = [(Z, 0.15 * math.sin(2 * math.pi * t / 2.4))]
    return r, Vector((0, 0, HOVER + 0.04 * f)), None


def pose_andar(t: float):
    f = flapping(t, 0.5, 1.0)
    r = wings({}, f, 0.15)
    r["corpo"] = [(Y, 0.45)]
    return r, Vector((0, 0, HOVER + 0.05 * f)), None


def pose_ataque(t: float):
    """Sobe, recolhe as asas e mergulha à frente até o chão em 1,0 s."""
    rise = smooth(0.0, 0.7, t) * (1 - smooth(0.75, 1.0, t))
    dive = smooth(0.7, 1.0, t) * (1 - smooth(1.1, 1.6, t))
    r = wings({}, flapping(t, 0.35, 0.8) * (1 - smooth(0.6, 0.75, t)) - 0.3 * dive, 0.9 * dive)
    r["corpo"] = [(Y, 1.1 * dive - 0.2 * rise)]
    r["cabeca"] = [(Y, 0.3 * dive)]
    off = Vector((0.25 * dive, 0, HOVER + 0.25 * rise - 0.5 * dive))
    return r, off, None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = wings({}, -0.5 * k, 0.3 * k)
    r["corpo"] = [(Y, -0.3 * k)]
    return r, Vector((-0.05 * k, 0, HOVER + 0.05 * k)), None


def pose_morte(t: float):
    """Perde o voo, cai e tomba de lado no chão com as asas abertas."""
    fall = smooth(0.0, 0.9, t)
    tip = smooth(0.6, 1.4, t)
    r = wings({}, 0.6 * fall)
    r["cabeca"] = [(Y, 0.6 * tip)]
    off = Vector((0, 0, HOVER * (1 - fall) - 0.1 * tip))
    return r, off, (X, 1.35 * tip, Vector((0, 0.1, 0.0)))


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    mesh, _ = ra.load_mesh(src, "GaivotaDeVidro_Corpo")
    vs = [v.co for v in mesh.data.vertices]
    tip_l, tip_r = max(vs, key=lambda v: v.y), min(vs, key=lambda v: v.y)
    ra.yaw_mesh(mesh, -math.atan2(-(tip_l.x - tip_r.x), tip_l.y - tip_r.y))
    vs = [v.co for v in mesh.data.vertices]
    height = max(v.z for v in vs)
    core = [v for v in vs if abs(v.y) < 0.1]
    head = max(core, key=lambda v: v.z)
    tail = min(core, key=lambda v: v.z)
    chest = sum(core, Vector()) / len(core)
    shoulder_z = chest.z + 0.1
    bones = [
        (ROOT, tuple(chest - Vector((0, 0, 0.05))), tuple(chest), None),
        ("corpo", tuple(tail + Vector((0, 0, 0.1))), (chest.x, 0, shoulder_z), ROOT),
        ("cauda", tuple(tail + Vector((0, 0, 0.1))), tuple(tail), ROOT),
        ("cabeca", (chest.x, 0, shoulder_z), (head.x, 0, head.z), "corpo"),
    ]
    for prefix, side in (("asa_e", 1), ("asa_d", -1)):
        lo, hi = 0.08 * side, max(v.y * side for v in vs) * side
        pts = ra.centerline(mesh, 1, 3, lo, hi, keep=lambda v, s=side: v.y * s > 0.06)
        pts[0] = Vector((chest.x, lo, shoulder_z))
        bones += ra.chain(prefix, pts, "corpo")

    def region(co):
        if abs(co.y) > 0.1:
            return {b[0] for b in bones if b[0].startswith("asa_e" if co.y > 0 else "asa_d")} | {"corpo"}
        return None

    arm = ra.make_armature("GaivotaDeVidro", bones)
    ra.skin(mesh, arm, region)
    for name, dur, fn in (("parado", 1.6, pose_parado), ("andar", 1.0, pose_andar),
                          ("ataque", 1.6, pose_ataque), ("dano", 0.5, pose_dano), ("morte", 1.6, pose_morte)):
        g.bake(arm, name, dur, fn, ROOT)
    g.export_glb(arm, out_glb, GAME_HEIGHT / height, -90, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "dano", "morte"], out_dir,
                   GAME_HEIGHT * 1.4, (1, -0.4, 0.2), (0, -1, 0.15))


main()
