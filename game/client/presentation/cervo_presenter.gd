class_name CervoPresenter
extends Node3D
## Ponte e arena do Cervo da Maré (apresentação): piso da arena, água dos dois lados da ponte,
## faixa da ponte, porta na sala de prova e o Cervo. Posição, fase e libertação vêm do servidor pelo
## EventBus; nada aqui decide travessia, dano ou libertação.

const FLOOR_COLOR := Color("#7C7A6C")
const BRIDGE_COLOR := Color("#8E6B47")
const WATER_COLOR := Color("#3F6F78")
const DOOR_COLOR := Color("#3E3A36")
const BODY_COLOR := Color("#8C5B3A")
const ANTLER_ORANGE := Color("#D9823B")
const ANTLER_BLUE := Color("#5B8FD9")
const FLOOR_THICKNESS := 0.2
const WATER_THICKNESS := 0.05
const BRIDGE_THICKNESS := 0.12
const BODY_RADIUS := 1.1
const BODY_LENGTH := 2.2
const BODY_HEIGHT := 1.5
const ANTLER_LENGTH := 1.2
const DOOR_WIDTH := 1.6
const DOOR_HEIGHT := 2.2
const DOOR_DEPTH := 0.08
const PROOF_SOUTH_FACE_Z := 7.99       # face da parede sul da sala de prova, do lado de dentro
const LOWERED_HEAD_RAD := -0.6         # cabeça baixa depois da libertação

var _body: Node3D
var _antler_left: MeshInstance3D
var _antler_right: MeshInstance3D
var _model_view: CervoModelView = null   # só quando use_model foi chamado (cena de teste)


func _ready() -> void:
	_build_arena()
	_build_bridge()
	_build_door()
	_build_boss()
	EventBus.boss_moved.connect(_on_boss_moved)
	EventBus.cervo_liberated.connect(_on_liberated)


func _build_arena() -> void:
	var bounds := GameConst.CERVO_BOUNDS
	var center := bounds.get_center()
	_add_box(Vector3(bounds.size.x, FLOOR_THICKNESS, bounds.size.y), FLOOR_COLOR,
		Vector3(center.x, -FLOOR_THICKNESS * 0.5, center.y))
	for box in CervoBridge.water_obstacles():
		var rect: Rect2 = box
		var water_center := rect.get_center()
		_add_box(Vector3(rect.size.x, WATER_THICKNESS, rect.size.y), WATER_COLOR,
			Vector3(water_center.x, -WATER_THICKNESS * 0.5, water_center.y))


func _build_bridge() -> void:
	var top := GameConst.CERVO_BOUNDS.position.y
	var length := GameConst.CERVO_BRIDGE_FAR_Z - top
	var width := GameConst.CERVO_BRIDGE_HALF_WIDTH * 2.0
	_add_box(Vector3(width, BRIDGE_THICKNESS, length), BRIDGE_COLOR,
		Vector3(0.0, -BRIDGE_THICKNESS * 0.5, top + length * 0.5))


func _build_door() -> void:
	_add_box(Vector3(DOOR_WIDTH, DOOR_HEIGHT, DOOR_DEPTH), DOOR_COLOR,
		Vector3(GameConst.CERVO_DOOR_IN.x, DOOR_HEIGHT * 0.5, PROOF_SOUTH_FACE_Z))


func _build_boss() -> void:
	_body = Node3D.new()
	_body.position = GameConst.CERVO_BOSS_START
	add_child(_body)
	var torso := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = BODY_RADIUS * 0.5
	capsule.height = BODY_LENGTH
	torso.mesh = capsule
	torso.material_override = _material(BODY_COLOR)
	torso.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	torso.position = Vector3(0.0, BODY_HEIGHT, 0.0)
	_body.add_child(torso)
	_antler_left = _antler(Vector3(-0.3, BODY_HEIGHT + 0.9, 0.2))
	_antler_right = _antler(Vector3(0.3, BODY_HEIGHT + 0.9, 0.2))
	_body.add_child(_antler_left)
	_body.add_child(_antler_right)
	_set_antlers(ANTLER_ORANGE)


func _antler(at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, ANTLER_LENGTH, 0.1)
	node.mesh = box
	node.position = at
	node.material_override = _material(ANTLER_ORANGE)
	return node


func _set_antlers(color: Color) -> void:
	for node in [_antler_left, _antler_right]:
		(node.material_override as StandardMaterial3D).albedo_color = color


## Troca o corpo provisório pelo modelo animado (MOB_CervoMare.glb). Por ora só a cena de teste chama;
## a cena de produção continua com o provisório.
func use_model(scene: PackedScene) -> void:
	if scene == null:
		push_error("CervoPresenter: modelo do Cervo ausente (%s)" % CervoModelView.MODEL_PATH)
		return
	var model := scene.instantiate() as Node3D
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		push_error("CervoPresenter: modelo do Cervo sem AnimationPlayer")
		model.free()
		return
	for child in _body.get_children():
		(child as Node3D).visible = false
	_body.add_child(model)
	_model_view = CervoModelView.new()
	_model_view.name = "CervoModelView"
	add_child(_model_view)
	_model_view.setup(_body, player)
	EventBus.danger_warning.connect(_on_danger_warning)
	EventBus.danger_cleared.connect(_on_danger_cleared)
	EventBus.combat_result.connect(_on_combat_result)


func corpo() -> Node3D:
	return _body

func montar_mare() -> void:
	if has_node("MareDaArena"):
		return
	var borda := GameConst.CERVO_BOUNDS
	var inicio := GameConst.CERVO_BRIDGE_FAR_Z
	var area := Rect2(borda.position.x,inicio,borda.size.x,borda.end.y-inicio)
	var linha := preload("res://world/arenas/linha_mare.gd").new()
	linha.name = "MareDaArena"
	add_child(linha)
	linha.configurar(area,GameConst.CERVO_BRIDGE_HALF_WIDTH)
	var agua := preload("res://client/presentation/cervo_agua_rasa.gd").new()
	agua.name = "AguaDaArena"
	add_child(agua)
	agua.configurar(area,GameConst.CERVO_PLATE_POS)
	var brilho := preload("res://client/presentation/chefe_brilho.gd").new()
	brilho.name = "LuzDoCervo"
	brilho.configurar(AiCervoDaMare.BOSS_ID,Color("#F6E7B8"),Vector3.ZERO,_ponto_da_luz)
	add_child(brilho)

func _ponto_da_luz() -> Vector3:
	return _body.position + _body.basis.orthonormalized()*Vector3(0,1.6,.9)

func model_view() -> CervoModelView:
	return _model_view


func _on_danger_warning(warning_id: String, kind: String, _area: Dictionary, duration: float) -> void:
	_model_view.on_warning(warning_id, kind, duration)


func _on_danger_cleared(warning_id: String) -> void:
	_model_view.on_warning_cleared(warning_id)


func _on_combat_result(result: String, target_id: String, _source_id: String) -> void:
	if result == "hit" and target_id == AiCervoDaMare.BOSS_ID:
		_model_view.on_hit_taken()


func _on_boss_moved(_boss_id: String, pos: Vector3, facing: Vector3, state: String) -> void:
	if _model_view != null:
		_model_view.on_moved(pos, facing, state)
		return
	_body.position = pos
	if facing.length_squared() > 0.0:
		_body.rotation.y = atan2(facing.x, facing.z)


func _on_liberated(_boss_id: String, antlers: String, head_lowered: bool) -> void:
	if _model_view != null:
		_model_view.on_liberated()
		return
	_set_antlers(ANTLER_BLUE if antlers == "blue" else ANTLER_ORANGE)
	if head_lowered:
		_body.rotation.x = LOWERED_HEAD_RAD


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
