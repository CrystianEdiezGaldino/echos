class_name ObjectiveBell3D
extends Node3D
## Sino do farol (apresentação). O marcador dourado (#FFC85C) aparece quando o servidor
## habilita o sino (Cervo libertado) e some depois de tocado (EventBus.bell_state_changed).

const COLOR_BRONZE := Color("#9A7B4F")

@export var bell_id := "bell"

var enabled := false
var rung := false
var _marker: MeshInstance3D


func _ready() -> void:
	_build()
	EventBus.bell_state_changed.connect(_on_bell_state_changed)


func marker_visible() -> bool:
	return enabled and not rung


func marker_color() -> Color:
	return GameConst.COLOR_TIME


func _build() -> void:
	add_child(ObjectiveVisuals.mesh_node(ObjectiveVisuals.cylinder(0.08, 2.4), Color("#4A4540"), Vector3(0, 1.2, 0)))
	var body := SphereMesh.new()
	body.radius = 0.45
	body.height = 0.8
	add_child(ObjectiveVisuals.mesh_node(body, COLOR_BRONZE, Vector3(0, 2.3, 0)))
	var marker_mesh := SphereMesh.new()
	marker_mesh.radius = 0.18
	marker_mesh.height = 0.36
	_marker = ObjectiveVisuals.mesh_node(marker_mesh, marker_color(), Vector3(0, 3.3, 0), true)
	_marker.visible = false
	add_child(_marker)


func _on_bell_state_changed(id: String, is_enabled: bool, is_rung: bool) -> void:
	if id != bell_id:
		return
	enabled = is_enabled
	rung = is_rung
	if _marker != null:
		_marker.visible = marker_visible()
