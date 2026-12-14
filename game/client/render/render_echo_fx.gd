class_name RenderEchoFx
extends Node3D
## FX_Eco_Trilha: silhueta ciano com contorno duplo + rastro de pontos descontínuos no chão.
## Escuta EventBus.echo_spawned (path amostrado a SIM_RATE) e echo_removed. Só a cópia do servidor age no jogo;
## aqui o eco é apenas desenhado, percorrendo o caminho confirmado.

const SILHOUETTE := preload("res://art/vfx/fx_eco_trilha.tres")
const TRAIL := preload("res://art/vfx/fx_eco_rastro.tres")
const TRAIL_WIDTH := 0.55         # m
const MIN_POINT_GAP := 0.08       # m entre pontos da fita (menos que isso é ruído de amostragem)
const GHOST_HEIGHT := 1.75
const GHOST_RADIUS := 0.3
const ALLY_ALPHA := 0.5           # aliados: metade da intensidade (Producao/Arte/VFX)

## Cena opcional do personagem (ex.: Ari.glb). Sem ela, o fantasma é uma cápsula.
@export var ghost_scene: PackedScene
## Injetável em testes; por padrão /root/EventBus.
var bus: Node
var local_player_id := ""

var _echoes: Dictionary = {}   # echo_id -> {root, path, elapsed, ghost, material}


func _ready() -> void:
	if bus == null:
		bus = get_node_or_null("/root/EventBus")
	if bus != null:
		bus.connect("echo_spawned", show_echo)
		bus.connect("echo_removed", remove_echo)
		bus.connect("room_changed", _on_room_changed)


func _process(delta: float) -> void:
	for e in _echoes.values():
		e["elapsed"] += delta
		var path: PackedVector3Array = e["path"]
		if path.size() > 0 and is_instance_valid(e["ghost"]):
			var i := clampi(int(e["elapsed"] * GameConst.SIM_RATE), 0, path.size() - 1)
			(e["ghost"] as Node3D).global_position = path[i]


func show_echo(echo_id: String, owner_id: String, path: PackedVector3Array, _start_time: float) -> void:
	remove_echo(echo_id)
	if path.size() < 2:
		return
	var root := Node3D.new()
	root.name = "Eco_%s" % echo_id
	add_child(root)
	var alpha := 1.0 if local_player_id == "" or owner_id == local_player_id else ALLY_ALPHA
	var trail_mat: ShaderMaterial = TRAIL.duplicate()
	trail_mat.set_shader_parameter("alpha_scale", alpha)
	trail_mat.set_shader_parameter("trail_width", TRAIL_WIDTH)
	var ribbon := MeshInstance3D.new()
	ribbon.name = "Rastro"
	ribbon.mesh = build_ribbon(path, TRAIL_WIDTH)
	ribbon.material_override = trail_mat
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ribbon)
	var ghost_mat: ShaderMaterial = SILHOUETTE.duplicate()
	ghost_mat.set_shader_parameter("alpha_scale", alpha)
	var ghost := _make_ghost(ghost_mat)
	root.add_child(ghost)
	ghost.global_position = path[0]
	_echoes[echo_id] = {"root": root, "path": path, "elapsed": 0.0, "ghost": ghost, "material": ghost_mat}


func remove_echo(echo_id: String) -> void:
	if not _echoes.has(echo_id):
		return
	var root: Node = _echoes[echo_id]["root"]
	_echoes.erase(echo_id)
	if is_instance_valid(root):
		root.queue_free()


func echo_ids() -> Array:
	return _echoes.keys()


## Fita no chão ao longo do caminho: UV.x 0..1 na largura, UV.y = metros percorridos (o shader faz os pontos).
static func build_ribbon(path: PackedVector3Array, width: float) -> ArrayMesh:
	var points: Array[Vector3] = []
	for p in path:
		var flat := Vector3(p.x, p.y + GameConst.RENDER_FX_LIFT, p.z)
		if points.is_empty() or flat.distance_to(points[points.size() - 1]) >= MIN_POINT_GAP:
			points.append(flat)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	var along := 0.0
	for i in points.size():
		if i > 0:
			along += points[i].distance_to(points[i - 1])
		var fwd := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)])
		fwd.y = 0.0
		fwd = fwd.normalized() if fwd.length_squared() > 0.000001 else Vector3.FORWARD
		var side := Vector3.UP.cross(fwd).normalized() * (width * 0.5)
		verts.append(points[i] - side)
		verts.append(points[i] + side)
		uvs.append(Vector2(0.0, along))
		uvs.append(Vector2(1.0, along))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
	var mesh := ArrayMesh.new()
	if verts.size() < 4:
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh


func _make_ghost(material: ShaderMaterial) -> Node3D:
	if ghost_scene != null:
		var inst := ghost_scene.instantiate() as Node3D
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = material
		return inst
	var mi := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = GHOST_RADIUS
	capsule.height = GHOST_HEIGHT
	mi.mesh = capsule
	mi.position.y = GHOST_HEIGHT * 0.5
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holder := Node3D.new()
	holder.add_child(mi)
	return holder


func _on_room_changed(_room_id: String) -> void:
	for id in _echoes.keys():  # rastros somem ao trocar de sala (Producao/Arte/VFX)
		remove_echo(id)
