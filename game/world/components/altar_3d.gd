class_name ObjectiveAltar3D
extends Node3D
## Altar da cisterna (apresentação). A espiral acende e permanece após a confirmação do servidor
## (EventBus.altar_state_changed). O altar aceso é "por onde eu vou": dourado do Tempo, nunca o ciano do Eco
## (07-Arte, "Uma cor para cada pergunta").

const COLOR_STONE := Color("#6B6F78")
const COLOR_OFF := Color("#3E4048")

@export var altar_id := ""

var lit := false
var _spiral: MeshInstance3D


func _ready() -> void:
	_build()
	EventBus.altar_state_changed.connect(_on_altar_state_changed)


func spiral_color() -> Color:
	return GameConst.COLOR_TIME


func _build() -> void:
	add_child(ObjectiveVisuals.mesh_node(ObjectiveVisuals.cylinder(0.5, 1.0), COLOR_STONE, Vector3(0, 0.5, 0)))
	_spiral = ObjectiveVisuals.mesh_node(ObjectiveVisuals.ring(0.45, 0.38), COLOR_OFF, Vector3(0, 1.05, 0))
	_spiral.scale = Vector3(1, 0.3, 1)
	add_child(_spiral)


func _on_altar_state_changed(id: String, is_lit: bool) -> void:
	if id != altar_id:
		return
	lit = is_lit
	if _spiral != null:
		ObjectiveVisuals.set_color(_spiral, spiral_color() if lit else COLOR_OFF, lit)
