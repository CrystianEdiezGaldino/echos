class_name TrainingPresenter
extends Node3D
## Sala de treino (apresentação): piso e alvo de treino. A posição e a vida do alvo vêm do
## servidor por EventBus.training_dummy_changed; nada aqui concede dano.

const FLOOR_COLOR := Color("#8A8478")
const DUMMY_FULL := Color("#A0764E")
const DUMMY_HURT := Color("#C2432E")
const DUMMY_RADIUS := 0.5
const DUMMY_HEIGHT := 1.8
const FLOOR_THICKNESS := 0.2
const TRAINING_DUMMY_ID := "dummy_1"   # mesmo id do TrainingSystem (DUMMY_ID)

var _dummy: MeshInstance3D
var vfx: RenderVfx                # recebe a âncora do boneco de treino (set_anchor), se houver


func _ready() -> void:
	var floor_size := GameConst.TRAINING_BOUNDS.size
	var center := GameConst.TRAINING_BOUNDS.get_center()
	_add_box(Vector3(floor_size.x, FLOOR_THICKNESS, floor_size.y), FLOOR_COLOR,
		Vector3(center.x, -FLOOR_THICKNESS * 0.5, center.y))
	_dummy = MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = DUMMY_RADIUS
	cylinder.bottom_radius = DUMMY_RADIUS
	cylinder.height = DUMMY_HEIGHT
	_dummy.mesh = cylinder
	_dummy.material_override = _material(DUMMY_FULL)
	_dummy.position = GameConst.TRAINING_DUMMY_POS + Vector3(0.0, DUMMY_HEIGHT * 0.5, 0.0)
	add_child(_dummy)
	EventBus.training_dummy_changed.connect(_on_dummy_changed)
	if vfx != null:
		vfx.set_anchor(TRAINING_DUMMY_ID, GameConst.TRAINING_DUMMY_POS)


func _on_dummy_changed(_dummy_id: String, pos: Vector3, hp: int, hp_max: int) -> void:
	_dummy.position = pos + Vector3(0.0, DUMMY_HEIGHT * 0.5, 0.0)
	var ratio := clampf(float(hp) / float(maxi(hp_max, 1)), 0.0, 1.0)
	(_dummy.material_override as StandardMaterial3D).albedo_color = DUMMY_HURT.lerp(DUMMY_FULL, ratio)


func _add_box(size: Vector3, color: Color, pos: Vector3) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = _material(color)
	node.position = pos
	add_child(node)


static func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	return m


## Nó do boneco de treino, para os efeitos que o seguem (estados). Não é dono do nó.
func dummy_node() -> Node3D:
	return _dummy
