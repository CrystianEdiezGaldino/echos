class_name CameraOcclusion
extends RefCounted
## Dissolve objetos do grupo `camera_occluder` que ficam entre a câmera e os jogadores.
## Usa `transparency` de GeometryInstance3D; se a malha tiver o meta `occluder_shader_param`
## (nome do parâmetro de instância), escreve nele a quantidade de dissolução (0..1).

const GROUP := "camera_occluder"
const FADED_TRANSPARENCY := 0.85
const FADE_TIME := 0.2           ## s para dissolver por completo
const BOX_PADDING := 0.1         ## m
const STOP_SHORT := 0.2          ## m antes do alvo, para não dissolver o que o jogador toca

var _amount: Dictionary = {}     ## instance_id -> 0..1


## Segmento a→b cruza a caixa (método das lajes).
static func segment_hits_aabb(a: Vector3, b: Vector3, box: AABB) -> bool:
	var dir := b - a
	var t_min := 0.0
	var t_max := 1.0
	for axis in 3:
		var lo: float = box.position[axis]
		var hi: float = box.position[axis] + box.size[axis]
		if absf(dir[axis]) < 0.000001:
			if a[axis] < lo or a[axis] > hi:
				return false
			continue
		var t1: float = (lo - a[axis]) / dir[axis]
		var t2: float = (hi - a[axis]) / dir[axis]
		t_min = maxf(t_min, minf(t1, t2))
		t_max = minf(t_max, maxf(t1, t2))
		if t_min > t_max:
			return false
	return true


## Atualiza a dissolução. `nodes` = membros do grupo; `points` = pontos de mira dos jogadores (peito).
func update(nodes: Array, cam_pos: Vector3, points: Array[Vector3], dt: float) -> void:
	var seen: Dictionary = {}
	for node in nodes:
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		for gi in _geometries(node as Node3D):
			var id := gi.get_instance_id()
			seen[id] = true
			var hit := _blocks(gi, cam_pos, points)
			var cur: float = _amount.get(id, 0.0)
			var step := dt / FADE_TIME
			cur = clampf(cur + (step if hit else -step), 0.0, 1.0)
			_amount[id] = cur
			_apply(gi, cur)
	for id in _amount.keys():
		if not seen.has(id):
			_amount.erase(id)


func amount_of(gi: GeometryInstance3D) -> float:
	return float(_amount.get(gi.get_instance_id(), 0.0))


func restore_all() -> void:
	for id in _amount.keys():
		var obj := instance_from_id(id)
		if obj is GeometryInstance3D:
			_apply(obj as GeometryInstance3D, 0.0)
	_amount.clear()


func _blocks(gi: GeometryInstance3D, cam_pos: Vector3, points: Array[Vector3]) -> bool:
	var box := (gi.global_transform * gi.get_aabb()).grow(BOX_PADDING)
	for p in points:
		var to_cam := cam_pos - p
		var end := p + to_cam.normalized() * minf(STOP_SHORT, to_cam.length())
		if segment_hits_aabb(cam_pos, end, box):
			return true
	return false


func _geometries(root: Node3D) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	if root is GeometryInstance3D:
		out.append(root as GeometryInstance3D)
	for child in root.find_children("*", "GeometryInstance3D", true, false):
		out.append(child as GeometryInstance3D)
	return out


func _apply(gi: GeometryInstance3D, amount: float) -> void:
	gi.transparency = amount * FADED_TRANSPARENCY
	if gi.has_meta("occluder_shader_param"):
		gi.set_instance_shader_parameter(String(gi.get_meta("occluder_shader_param")), amount)
