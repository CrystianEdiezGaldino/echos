class_name TemplePresenter
extends Node3D
## Templo das Marés (apresentação): piso, paredes, porta, três altares e o sino. Posições vêm de
## GameConst (as mesmas do servidor). Altares e sino reagem só a EventBus (confirmação do servidor).

const FLOOR_COLOR := Color("#8A8478")
const WALL_COLOR := Color("#6E6A62")
const DOOR_COLOR := Color("#3E3A36")
const FLOOR_THICKNESS := 0.2
const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 0.4
const DOOR_WIDTH := 1.6
const DOOR_HEIGHT := 2.2
const DOOR_DEPTH := 0.08
const PROOF_WALL_FACE_Z := -7.99        # face da parede norte da sala de prova, do lado de dentro

var vfx: RenderVfx                      # recebe as âncoras de altares e sino (set_anchor), se houver
var altars: Array[ObjectiveAltar3D] = []
var bell: ObjectiveBell3D


func _ready() -> void:
	_build_floor()
	_build_walls()
	_build_door()
	_build_altars()
	_build_bell()


func _build_floor() -> void:
	var bounds := GameConst.TEMPLE_BOUNDS
	var center := bounds.get_center()
	_add_box(Vector3(bounds.size.x, FLOOR_THICKNESS, bounds.size.y), FLOOR_COLOR,
		Vector3(center.x, -FLOOR_THICKNESS * 0.5, center.y))


## Paredes norte, leste e oeste. O lado sul é a parede da sala de prova.
func _build_walls() -> void:
	var bounds := GameConst.TEMPLE_BOUNDS
	var north_z := bounds.position.y
	var south_z := bounds.end.y
	var mid_z := (north_z + south_z) * 0.5
	var y := WALL_HEIGHT * 0.5
	_add_box(Vector3(bounds.size.x + WALL_THICKNESS, WALL_HEIGHT, WALL_THICKNESS), WALL_COLOR,
		Vector3(bounds.get_center().x, y, north_z))
	_add_box(Vector3(WALL_THICKNESS, WALL_HEIGHT, bounds.size.y), WALL_COLOR,
		Vector3(bounds.end.x, y, mid_z))
	_add_box(Vector3(WALL_THICKNESS, WALL_HEIGHT, bounds.size.y), WALL_COLOR,
		Vector3(bounds.position.x, y, mid_z))


## Painel escuro da porta, encostado na parede da sala de prova, sob a porta de entrada.
func _build_door() -> void:
	_add_box(Vector3(DOOR_WIDTH, DOOR_HEIGHT, DOOR_DEPTH), DOOR_COLOR,
		Vector3(GameConst.TEMPLE_DOOR_IN.x, DOOR_HEIGHT * 0.5, PROOF_WALL_FACE_Z))


func _build_altars() -> void:
	var ids: Array = GameConst.TEMPLE_ALTAR_IDS
	var spots: Array = GameConst.TEMPLE_ALTAR_POS
	for i in ids.size():
		var altar := ObjectiveAltar3D.new()
		altar.altar_id = str(ids[i])
		altar.position = spots[i]
		add_child(altar)
		altars.append(altar)
		if vfx != null:
			vfx.set_anchor(altar.altar_id, spots[i])


func _build_bell() -> void:
	bell = ObjectiveBell3D.new()
	bell.bell_id = GameConst.TEMPLE_BELL_ID
	bell.position = GameConst.TEMPLE_BELL_POS
	add_child(bell)
	if vfx != null:
		vfx.set_anchor(GameConst.TEMPLE_BELL_ID, GameConst.TEMPLE_BELL_POS)


func _add_box(size: Vector3, color: Color, pos: Vector3) -> void:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	node.mesh = box
	node.material_override = TrainingPresenter._material(color)
	node.position = pos
	add_child(node)
