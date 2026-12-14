"""Caranguejo Coral (API do Tripo, P2): esqueleto feito aqui a partir das peças soltas da malha.

Uso: blender -b --python caranguejo_animacoes.py -- <fbx> <glb_saida> <pasta_conferencia>
As garras ficaram em -X (frente do caranguejo), por isso o giro de +90 na exportação.
Cada perna é uma peça solta e ganha um osso; cada garra tem braço + pinça.
Clipes: parado, andar, ataque (pinçada, golpe em 1,0 s), dano, morte. O filhote é o mesmo GLB menor.
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
import rig_auto as ra  # noqa: E402
from glb_comum import X, Z, bump, smooth  # noqa: E402

GAME_WIDTH = 1.4
ROOT = "raiz"
LEG_MAX_VERTS = 160
LEGS: list[str] = []


def claws(r: dict, raise_: float, forward: float, snap: float) -> dict:
    for side, sign in (("e", 1), ("d", -1)):
        r.setdefault(f"braco_{side}", []).extend([(X, sign * raise_), (Z, sign * forward)])
        r.setdefault(f"pinca_{side}", []).append((X, sign * snap))
    return r


def legs(r: dict, step: float, curl: float = 0.0) -> dict:
    for i, b in enumerate(LEGS):
        sign = 1 if b.startswith("pata_e") else -1
        phase = 1 if i % 2 else -1
        r.setdefault(b, []).extend([(Z, phase * step), (X, sign * (curl + max(0.0, phase * step) * 0.6))])
    return r


def pose_parado(t: float):
    s = math.sin(2 * math.pi * t / 2.2)
    r = claws({}, 0.06 * s, 0.05 * s, 0.1 * max(0.0, math.sin(2 * math.pi * t / 1.1)))
    return legs(r, 0.03 * s), Vector((0, 0, 0.005 * s)), None


def pose_andar(t: float):
    s = math.sin(2 * math.pi * t / 0.8)
    r = claws({}, 0.1, 0.1 * s, 0.0)
    r["corpo"] = [(X, 0.06 * s)]
    return legs(r, 0.22 * s), Vector((0, 0, 0.01 * abs(s))), None


def pose_ataque(t: float):
    """Ergue as duas garras abertas e fecha à frente em 1,0 s."""
    up = smooth(0.0, 0.8, t) * (1 - smooth(0.86, 1.0, t))
    hit = bump(0.86, 1.0, 1.6, t)
    r = claws({}, 0.7 * up - 0.2 * hit, -0.2 * up + 0.6 * hit, -0.5 * up + 0.4 * hit)
    r["corpo"] = [(Z, 0.0)]
    return legs(r, 0.05 * up), Vector((-0.03 * hit, 0, 0.02 * up)), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    r = claws({}, 0.4 * k, -0.3 * k, 0.3 * k)
    return legs(r, 0.15 * k), Vector((0.03 * k, 0, 0)), None


def pose_morte(t: float):
    """As patas encolhem, o corpo desce ao chão e as garras caem fechadas."""
    fold = smooth(0.0, 1.2, t)
    r = claws({}, -0.5 * fold, 0.2 * fold, 0.3 * fold)
    return legs(r, 0.0, 0.3 * fold), Vector((0, 0, -0.1 * fold)), None


def build(mesh):
    parts = ra.islands(mesh)
    body = parts[0]
    big = sorted(parts[1:5], key=lambda d: -d["centro"].z)
    pincers, arms_ = big[:2], big[2:]
    c = body["centro"]
    bones = [(ROOT, tuple(c - Vector((0, 0, 0.08))), tuple(c), None),
             ("corpo", tuple(c), tuple(c + Vector((0, 0, 0.12))), ROOT)]
    owner = {body["ordem"]: {"corpo"}}
    for side, sign in (("e", 1), ("d", -1)):
        pin = next(p for p in pincers if p["centro"].y * sign > 0)
        arm = next(p for p in arms_ if p["centro"].y * sign > 0)
        shoulder = Vector((c.x - 0.05, 0.1 * sign, c.z))
        bones.append((f"braco_{side}", tuple(shoulder), tuple(arm["centro"]), "corpo"))
        bones.append((f"pinca_{side}", tuple(arm["centro"]), tuple(pin["centro"] + Vector((0, 0, 0.05))), f"braco_{side}"))
        owner[pin["ordem"]] = {f"pinca_{side}"}
        owner[arm["ordem"]] = {f"braco_{side}", f"pinca_{side}"}
    for p in parts[1:]:
        if p["ordem"] in owner or p["n"] > LEG_MAX_VERTS or p["lo"].z > 0.2:
            continue
        verts = [mesh.data.vertices[i].co for i in p["verts"]]
        top = min(verts, key=lambda v: (v - c).length)
        foot = min(verts, key=lambda v: v.z)
        name = f"pata_{'e' if p['centro'].y > 0 else 'd'}_{len(LEGS)}"
        LEGS.append(name)
        bones.append((name, tuple(top), tuple(foot), "corpo"))
        owner[p["ordem"]] = {name}
    return bones, owner


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    mesh, size = ra.load_mesh(src, "CaranguejoCoral_Corpo")
    bones, owner = build(mesh)
    print("PATAS", len(LEGS))
    arm = ra.make_armature("CaranguejoCoral", bones)
    ra.skin(mesh, arm, island_region=lambda isl: owner.get(isl["ordem"], {"corpo"}))
    for name, dur, fn in (("parado", 2.2, pose_parado), ("andar", 0.8, pose_andar),
                          ("ataque", 1.6, pose_ataque), ("dano", 0.5, pose_dano), ("morte", 1.4, pose_morte)):
        g.bake(arm, name, dur, fn, ROOT)
    g.export_glb(arm, out_glb, GAME_WIDTH / size.y, 90, "parado")
    g.render_sheet(arm, ["parado", "andar", "ataque", "dano", "morte"], out_dir,
                   GAME_WIDTH * 0.9, (1, -0.8, 0.4), (0, -1, 0.3))


main()
