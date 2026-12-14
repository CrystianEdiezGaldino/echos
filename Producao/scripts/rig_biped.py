"""Esqueleto bípede simples feito à mão (sem créditos do Tripo) para modelos da API.

build(mesh, medidas) devolve os ossos e a função de região para rig_auto.skin.
Nomes: raiz (quadril), coluna, peito, cabeca, braco_{e,d}_{0,1}, perna_{e,d}_{0,1}.
"e" = lado +Y (esquerda do personagem que olha para +X). Frente em +X.
A pose do modelo (T ou A) fica como descanso; ARM_DROP de cada script abaixa os braços.
"""
from __future__ import annotations

from dataclasses import dataclass

from mathutils import Vector

from glb_comum import X, Y


@dataclass(frozen=True)
class Medidas:
    hip_z: float            # altura do quadril
    shoulder_z: float       # altura dos ombros
    shoulder_y: float       # |y| do ombro
    neck_z: float           # acima disso é só cabeça
    arm_y: float            # |y| a partir do qual o vértice é braço (acima do quadril)


def _side_pts(vs, sign: int, pred) -> list[Vector]:
    return [v for v in vs if v.y * sign > 0 and pred(v)]


def _mean(pts: list[Vector]) -> Vector:
    return sum(pts, Vector()) / len(pts)


def build(mesh, m: Medidas, ignore=None) -> tuple[list, callable]:
    """ignore(co) -> True tira o vértice das medidas (ex.: cauda que passaria por perna)."""
    vs = [v.co for v in mesh.data.vertices if not (ignore and ignore(v.co))]
    top = max(v.z for v in vs)
    core = [v for v in vs if abs(v.y) < m.shoulder_y * 0.6 and m.hip_z < v.z < m.neck_z]
    cx = _mean(core).x if core else 0.0
    head_x = _mean([v for v in vs if v.z > m.neck_z]).x
    bones = [("raiz", (cx, 0, m.hip_z), (cx, 0, m.hip_z + 0.05), None),
             ("coluna", (cx, 0, m.hip_z + 0.05), (cx, 0, m.shoulder_z - 0.08), "raiz"),
             ("peito", (cx, 0, m.shoulder_z - 0.08), (head_x, 0, m.neck_z), "coluna"),
             ("cabeca", (head_x, 0, m.neck_z), (head_x, 0, top), "peito")]
    for side, sign in (("e", 1), ("d", -1)):
        arm = _side_pts(vs, sign, lambda v: abs(v.y) > m.arm_y and v.z > m.hip_z - 0.1)
        hand = max(arm, key=lambda v: (Vector((v.x, v.y, v.z)) - Vector((cx, sign * m.shoulder_y, m.shoulder_z))).length)
        shoulder = Vector((cx, sign * m.shoulder_y, m.shoulder_z))
        elbow = (shoulder + hand) / 2
        bones.append((f"braco_{side}_0", tuple(shoulder), tuple(elbow), "peito"))
        bones.append((f"braco_{side}_1", tuple(elbow), tuple(hand), f"braco_{side}_0"))
        thigh = _side_pts(vs, sign, lambda v: m.hip_z * 0.55 < v.z < m.hip_z * 0.85 and abs(v.y) < m.arm_y)
        knee = _mean(thigh) if thigh else Vector((cx, sign * 0.05, m.hip_z * 0.5))
        hip = Vector((cx, knee.y, m.hip_z))
        feet = [v for v in vs if v.z < m.hip_z * 0.15]
        foot = min(feet, key=lambda v: (Vector((v.x, v.y)) - Vector((knee.x, knee.y))).length)
        foot = Vector((foot.x, foot.y, max(foot.z, 0.02)))
        bones.append((f"perna_{side}_0", tuple(hip), tuple(knee), "raiz"))
        bones.append((f"perna_{side}_1", tuple(knee), tuple(foot), f"perna_{side}_0"))

    def region(co):
        if co.z > m.neck_z:
            return {"cabeca"}
        if co.z > m.hip_z - 0.1 and abs(co.y) > m.arm_y:
            side = "e" if co.y > 0 else "d"
            return {f"braco_{side}_0", f"braco_{side}_1", "peito"}
        if co.z < m.hip_z:
            return {"perna_e_0", "perna_e_1", "perna_d_0", "perna_d_1", "raiz"}
        return {"raiz", "coluna", "peito", "cabeca"}

    return bones, region


def arms(r: dict, drop: float, swing_e: float = 0.0, swing_d: float = 0.0, bend: float = 0.0) -> dict:
    """drop>0 abaixa os braços (rotação em X); swing>0 leva a mão para a frente (+X)."""
    for side, sign, swing in (("e", 1, swing_e), ("d", -1, swing_d)):
        r.setdefault(f"braco_{side}_0", []).extend([(X, -sign * drop), (Y, -swing)])
        r.setdefault(f"braco_{side}_1", []).append((Y, -bend))
    return r


def legs(r: dict, step: float, knee: float = 0.0) -> dict:
    """step>0: perna esquerda à frente, direita atrás; knee dobra os dois joelhos."""
    r.setdefault("perna_e_0", []).append((Y, -step - knee))
    r.setdefault("perna_d_0", []).append((Y, step - knee))
    r.setdefault("perna_e_1", []).append((Y, 2 * knee + 0.6 * max(0.0, -step)))
    r.setdefault("perna_d_1", []).append((Y, 2 * knee + 0.6 * max(0.0, step)))
    return r
