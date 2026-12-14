class_name ObjectivePlate3D
extends Node3D
## Placa de pressão (apresentação). A espiral acende só quando o servidor confirma o contato
## (EventBus.plate_contact_changed) e apaga ao soltar, salvo trava confirmada na grade ligada.

const COLOR_BASE := Color("#6E6A62")
const COLOR_OFF := Color("#3E3C38")

@export var plate_id := ""
@export var linked_gate_id := ""
@export var size := GameConst.PLATE_SIZE
@export var has_spiral := true

var spiral_lit := false
var _contact := false
var _locked := false
var _spiral: MeshInstance3D


func _ready() -> void:
	_build()
	EventBus.plate_contact_changed.connect(_on_contact_changed)
	EventBus.gate_state_changed.connect(_on_gate_state_changed)


func spiral_color() -> Color:
	return GameConst.COLOR_ECHO


func _build() -> void:
	add_child(ObjectiveVisuals.mesh_node(ObjectiveVisuals.box(Vector3(size, 0.1, size)), COLOR_BASE, Vector3(0, 0.05, 0)))
	if not has_spiral:
		return
	_spiral = ObjectiveVisuals.mesh_node(ObjectiveVisuals.ring(size * 0.35, size * 0.3), COLOR_OFF, Vector3(0, 0.12, 0))
	_spiral.scale = Vector3(1, 0.2, 1)
	add_child(_spiral)


func _on_contact_changed(id: String, active: bool) -> void:
	if id != plate_id:
		return
	_contact = active
	_refresh()


func _on_gate_state_changed(id: String, _open: bool, locked: bool) -> void:
	if linked_gate_id == "" or id != linked_gate_id:
		return
	_locked = locked
	_refresh()


func _refresh() -> void:
	spiral_lit = has_spiral and (_contact or _locked)
	if _spiral != null:
		ObjectiveVisuals.set_color(_spiral, spiral_color() if spiral_lit else COLOR_OFF, spiral_lit)
