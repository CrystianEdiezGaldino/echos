class_name ObjectiveGate3D
extends Node3D
## Grade (apresentação). Abre/fecha/trava só por EventBus.gate_state_changed, vindo do servidor.
## Travada fica dourada (#FFC85C, leitura de tempo/ponte restaurada).

const OPEN_LIFT := 2.6
const ANIM_TIME := 0.35

@export var gate_id := ""
@export var width := GameConst.GATE_HALF_WIDTH * 2.0
@export var height := 2.5

var is_open := false
var is_locked := false
var _bar: MeshInstance3D


func _ready() -> void:
	_build()
	EventBus.gate_state_changed.connect(_on_gate_state_changed)


func current_color() -> Color:
	if is_locked:
		return GameConst.COLOR_TIME
	return GameConst.COLOR_GATE_OPEN if is_open else GameConst.COLOR_GATE_CLOSED


func bar_target_y() -> float:
	return height * 0.5 + (OPEN_LIFT if is_open else 0.0)


func _build() -> void:
	for side in [-1.0, 1.0]:
		add_child(ObjectiveVisuals.mesh_node(ObjectiveVisuals.box(Vector3(0.4, height + 0.4, 0.4)),
			Color("#5A544C"), Vector3(0, (height + 0.4) * 0.5, side * width * 0.5)))
	_bar = ObjectiveVisuals.mesh_node(_grade(), current_color(),
		Vector3(0, bar_target_y(), 0))
	add_child(_bar)


# Uma única malha vazada acompanha o estado e a elevação originais da porta.
func _grade() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var largura := maxf(.1,width-.4)
	var travessa := ObjectiveVisuals.box(Vector3(.23,.14,largura))
	for y in [-height*.46,0.0,height*.46]:
		st.append_from(travessa,0,Transform3D(Basis.IDENTITY,Vector3(0,y,0)))
	var n := maxi(1,roundi(largura/.65))
	var haste := ObjectiveVisuals.box(Vector3(.14,height,.095))
	var selo := ObjectiveVisuals.box(Vector3(.27,.28,.28))
	for i in n:
		var z := ((i+.5)/n-.5)*largura
		st.append_from(haste,0,Transform3D(Basis.IDENTITY,Vector3(0,0,z)))
		if i%2 == 0:
			st.append_from(selo,0,Transform3D(Basis(Vector3.RIGHT,PI/4),Vector3(0,0,z)))
	return st.commit()

func _on_gate_state_changed(id: String, open: bool, locked: bool) -> void:
	if id != gate_id:
		return
	is_open = open or locked
	is_locked = locked
	_apply()


func _apply() -> void:
	if _bar == null:
		return
	ObjectiveVisuals.set_color(_bar, current_color(), is_locked)
	if is_inside_tree():
		create_tween().tween_property(_bar, "position:y", bar_target_y(), ANIM_TIME)
	else:
		_bar.position.y = bar_target_y()
