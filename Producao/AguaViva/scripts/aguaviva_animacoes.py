"""Monta o GLB da Água-viva para o Godot a partir do FBX do Tripo (malha sem rig).

Uso: blender -b --python aguaviva_animacoes.py -- <fbx_tripo> <glb_saida> <pasta_conferencia>

O Tripo não tem esqueleto para água-viva; aqui se cria um: raiz, sino (pulsa por escala) e quatro
correntes de tentáculos (uma por quadrante), com pesos calculados pela altura e pelo ângulo.
Animações: parado, andar, ataque (pulso, golpe em 1,0 s), dano, morte.
A malha vai de z=0 (ponta dos tentáculos) a z=1 (topo do sino).
"""
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts"))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import glb_comum as g  # noqa: E402
from glb_comum import X, Y, bump, smooth, wave  # noqa: E402

GAME_HEIGHT = 2.0           # m, do topo do sino à ponta dos tentáculos
FLOAT_HEIGHT = 0.35         # o corpo flutua (unidades do modelo, antes da escala)
BELL_BOTTOM = 0.62          # abaixo disso é tentáculo
TENT_SEGMENTS = 3
QUADRANTS = 4
ROOT = "raiz"
BELL = "sino"


def tent(q: int, s: int) -> str:
    return f"tentaculo_{q}_{s}"


def build_armature():
    data = bpy.data.armatures.new("AguaViva")
    arm = bpy.data.objects.new("AguaViva", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    root = data.edit_bones.new(ROOT)
    root.head, root.tail = (0, 0, 0), (0, 0, 0.1)
    bell = data.edit_bones.new(BELL)
    bell.head, bell.tail, bell.parent = (0, 0, BELL_BOTTOM), (0, 0, 1.0), root
    step = BELL_BOTTOM / TENT_SEGMENTS
    for q in range(QUADRANTS):
        ang = math.pi / 4 + q * math.pi / 2
        off = Vector((math.cos(ang), math.sin(ang), 0)) * 0.12
        parent = bell
        for s in range(TENT_SEGMENTS):
            b = data.edit_bones.new(tent(q, s))
            b.head = off + Vector((0, 0, BELL_BOTTOM - s * step))
            b.tail = off + Vector((0, 0, BELL_BOTTOM - (s + 1) * step))
            b.parent = parent
            parent = b
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def quadrant_weights(x: float, y: float) -> list[float]:
    ang = math.atan2(y, x)
    w = [max(0.0, math.cos(ang - (math.pi / 4 + q * math.pi / 2))) ** 2 for q in range(QUADRANTS)]
    total = sum(w) or 1.0
    return [v / total for v in w]


def segment_weights(z: float) -> list[tuple[int, float]]:
    """Mistura linear entre os dois segmentos mais próximos (pela altura)."""
    pos = (BELL_BOTTOM - z) / (BELL_BOTTOM / TENT_SEGMENTS) - 0.5
    pos = min(max(pos, 0.0), TENT_SEGMENTS - 1.0)
    lo = int(math.floor(pos))
    hi = min(lo + 1, TENT_SEGMENTS - 1)
    k = pos - lo
    return [(lo, 1 - k)] if hi == lo else [(lo, 1 - k), (hi, k)]


def skin(mesh, arm) -> None:
    groups = {BELL: mesh.vertex_groups.new(name=BELL)}
    for q in range(QUADRANTS):
        for s in range(TENT_SEGMENTS):
            groups[tent(q, s)] = mesh.vertex_groups.new(name=tent(q, s))
    blend = 0.06
    for v in mesh.data.vertices:
        x, y, z = v.co
        bell_w = smooth(BELL_BOTTOM - blend, BELL_BOTTOM + blend, z)
        if bell_w > 0:
            groups[BELL].add([v.index], bell_w, "REPLACE")
        if bell_w >= 1:
            continue
        for q, qw in enumerate(quadrant_weights(x, y)):
            for s, sw in segment_weights(z):
                if qw * sw > 0.001:
                    groups[tent(q, s)].add([v.index], (1 - bell_w) * qw * sw, "REPLACE")
    mod = mesh.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    mesh.parent = arm


def tentacle_rots(t: float, amp: float, period: float, flare: float = 0.0) -> dict:
    """Cada quadrante balança com atraso; `flare` abre os tentáculos para fora."""
    r = {}
    for q in range(QUADRANTS):
        ang = math.pi / 4 + q * math.pi / 2
        outward = Vector((-math.sin(ang), math.cos(ang), 0))     # eixo que abre o quadrante para fora
        for s in range(TENT_SEGMENTS):
            sway = amp * (0.6 + 0.4 * s) * wave(t, period, -0.9 * s - 1.4 * q)
            r[tent(q, s)] = [(X, sway * math.cos(q)), (Y, sway * math.sin(q + 1)), (outward, -flare * (1 + 0.3 * s))]
    return r


def pulse_scale(amount: float) -> dict:
    """amount > 0 contrai o sino (mais estreito e alto)."""
    return {BELL: Vector((1 - 0.18 * amount, 1 - 0.18 * amount, 1 + 0.12 * amount))}


def pulse_curve(t: float, period: float) -> float:
    return max(0.0, wave(t, period)) ** 1.5


def pose_parado(t: float):
    p = pulse_curve(t, 2.0)
    return tentacle_rots(t, 0.12, 2.0), Vector((0, 0, FLOAT_HEIGHT + 0.03 * p)), None


def pose_andar(t: float):
    p = pulse_curve(t, 1.2)
    return tentacle_rots(t, 0.2, 1.2), Vector((0, 0, FLOAT_HEIGHT + 0.05 * p)), (Y, -0.12, Vector((0, 0, 0.8)))


def pose_ataque(t: float):
    """Junta-se (contrai e sobe) e solta o pulso em 1,0 s: sino abre e tentáculos se espalham."""
    gather = smooth(0.0, 0.85, t) * (1 - smooth(0.92, 1.0, t))
    burst = bump(0.92, 1.0, 1.6, t)
    r = tentacle_rots(t, 0.08 + 0.1 * gather, 0.3, flare=-0.25 * gather + 0.7 * burst)
    return r, Vector((0, 0, FLOAT_HEIGHT + 0.08 * gather - 0.04 * burst)), None


def pose_dano(t: float):
    k = bump(0.0, 0.08, 0.5, t)
    return tentacle_rots(t, 0.3 * k, 0.25), Vector((-0.04 * k, 0, FLOAT_HEIGHT - 0.03 * k)), (Y, 0.2 * k, Vector((0, 0, 0.8)))


def pose_morte(t: float):
    """Perde o pulso e afunda devagar, tombando de lado."""
    sink = smooth(0.0, 2.0, t)
    r = tentacle_rots(t, 0.1 * (1 - sink), 1.5, flare=0.4 * sink)
    return r, Vector((0, 0, FLOAT_HEIGHT * (1 - sink))), (X, 1.1 * smooth(0.4, 2.0, t), Vector((0, 0, 0.8)))


ANIMS = {
    "parado": (2.0, pose_parado, lambda t: pulse_scale(pulse_curve(t, 2.0))),
    "andar": (1.2, pose_andar, lambda t: pulse_scale(pulse_curve(t, 1.2))),
    "ataque": (1.6, pose_ataque, lambda t: pulse_scale(0.9 * smooth(0.0, 0.85, t) * (1 - smooth(0.92, 1.0, t))
                                                        - 0.8 * bump(0.92, 1.0, 1.6, t))),
    "dano": (0.5, pose_dano, lambda t: pulse_scale(-0.6 * bump(0.0, 0.08, 0.5, t))),
    "morte": (2.0, pose_morte, lambda t: pulse_scale(-0.3 * smooth(0.0, 1.0, t))),
}


def main() -> None:
    src, out_glb, out_dir = sys.argv[sys.argv.index("--") + 1:]
    _, mesh = g.import_fbx(src)
    mesh.name = "AguaViva_Corpo"
    arm = build_armature()
    skin(mesh, arm)
    for name, (dur, fn, scales) in ANIMS.items():
        g.bake(arm, name, dur, fn, ROOT, scales=scales)
    g.export_glb(arm, out_glb, GAME_HEIGHT, 0, "parado")
    g.render_sheet(arm, list(ANIMS), out_dir, GAME_HEIGHT * 1.35, (1, 0, 0.15), (0, -1, 0.15))


main()
