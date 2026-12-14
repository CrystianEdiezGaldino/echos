"""Esqueleto feito à mão para modelos sem rig (vindos da API do Tripo), sem gastar créditos.

load_mesh: importa o FBX, junta as malhas, põe os pés em z=0 e centra em x/y.
make_armature: cria os ossos a partir de (nome, cabeça, ponta, pai) em coordenadas da malha.
skin: pesa cada vértice pelos ossos mais próximos (distância ao segmento), com uma máscara
opcional por região, para um braço não puxar o tronco do outro lado.
"""
from __future__ import annotations

import bpy
from mathutils import Vector

EPS = 0.004          # evita divisão por zero perto do osso
POWER = 4            # quão rápido o peso cai com a distância
TOP = 3              # ossos por vértice


def load_mesh(src: str, name: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=src)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in bpy.data.objects:
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.view_layer.objects.active = meshes[0]
    for o in meshes:
        o.select_set(True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    mesh = bpy.context.view_layer.objects.active
    mesh.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    vs = [v.co for v in mesh.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    shift = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    for v in mesh.data.vertices:
        v.co -= shift
    mesh.name = name
    bpy.context.scene.render.fps = 30
    return mesh, hi - lo


def make_armature(name: str, bones: list[tuple[str, tuple, tuple, str | None]]):
    data = bpy.data.armatures.new(name)
    arm = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for bname, head, tail, _ in bones:
        eb = data.edit_bones.new(bname)
        eb.head, eb.tail = Vector(head), Vector(tail)
    for bname, _, _, parent in bones:
        if parent:
            data.edit_bones[bname].parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def _seg_dist(p: Vector, a: Vector, b: Vector) -> float:
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def islands(mesh) -> list[dict]:
    """Peças soltas da malha: {"verts": [...], "centro", "lo", "hi", "n"}, a maior primeiro."""
    links: dict[int, list[int]] = {v.index: [] for v in mesh.data.vertices}
    for e in mesh.data.edges:
        a, b = e.vertices
        links[a].append(b)
        links[b].append(a)
    seen: set[int] = set()
    out = []
    for start in links:
        if start in seen:
            continue
        stack, comp = [start], []
        seen.add(start)
        while stack:
            i = stack.pop()
            comp.append(i)
            for j in links[i]:
                if j not in seen:
                    seen.add(j)
                    stack.append(j)
        cos = [mesh.data.vertices[i].co for i in comp]
        lo = Vector((min(c.x for c in cos), min(c.y for c in cos), min(c.z for c in cos)))
        hi = Vector((max(c.x for c in cos), max(c.y for c in cos), max(c.z for c in cos)))
        out.append({"verts": comp, "centro": sum(cos, Vector()) / len(cos), "lo": lo, "hi": hi, "n": len(comp)})
    out.sort(key=lambda d: -d["n"])
    for i, d in enumerate(out):
        d["ordem"] = i
    return out


def skin(mesh, arm, region=None, island_region=None) -> None:
    """region(co) -> ossos permitidos para o vértice (None = todos).
    island_region(peça) -> ossos permitidos para a peça inteira (tem prioridade sobre region)."""
    segs = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}
    groups = {n: mesh.vertex_groups.new(name=n) for n in segs}
    per_vertex: dict[int, set | None] = {}
    if island_region:
        for isl in islands(mesh):
            allowed = island_region(isl)
            for i in isl["verts"]:
                per_vertex[i] = allowed
    for v in mesh.data.vertices:
        allowed = per_vertex.get(v.index)
        if allowed is None and region:
            allowed = region(v.co)
        names = [n for n in segs if allowed is None or n in allowed] or list(segs)
        scored = sorted(((_seg_dist(v.co, *segs[n]) + EPS) ** -POWER, n) for n in names)[-TOP:]
        total = sum(w for w, _ in scored)
        for w, n in scored:
            groups[n].add([v.index], w / total, "REPLACE")
    mod = mesh.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    mesh.parent = arm


def centerline(mesh, axis: int, n: int, lo: float, hi: float, keep=None) -> list[Vector]:
    """n+1 pontos médios dos vértices em fatias ao longo de `axis` (0=x, 1=y, 2=z), de lo a hi."""
    pts = []
    vs = [v.co for v in mesh.data.vertices if keep is None or keep(v.co)]
    for i in range(n + 1):
        c = lo + (hi - lo) * i / n
        half = abs(hi - lo) / n * 0.6
        s = [v for v in vs if abs(v[axis] - c) <= half] or vs
        mid = sum(s, Vector()) / len(s)
        mid[axis] = c
        pts.append(mid)
    return pts


def chain(prefix: str, pts: list[Vector], parent: str | None) -> list[tuple]:
    """Ossos prefix_0..prefix_{n-1} ligando os pontos, cada um filho do anterior."""
    out = []
    for i in range(len(pts) - 1):
        out.append((f"{prefix}_{i}", tuple(pts[i]), tuple(pts[i + 1]), parent if i == 0 else f"{prefix}_{i - 1}"))
    return out


def yaw_mesh(mesh, angle: float) -> None:
    """Gira a malha em Z (rad) e volta a centrar em x/y; corrige modelos gerados de lado."""
    import math
    c, s = math.cos(angle), math.sin(angle)
    for v in mesh.data.vertices:
        x, y = v.co.x, v.co.y
        v.co.x, v.co.y = x * c - y * s, x * s + y * c
    vs = [v.co for v in mesh.data.vertices]
    mid = Vector(((min(v.x for v in vs) + max(v.x for v in vs)) / 2, (min(v.y for v in vs) + max(v.y for v in vs)) / 2, 0))
    for v in mesh.data.vertices:
        v.co -= mid
