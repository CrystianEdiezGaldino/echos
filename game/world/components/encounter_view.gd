class_name EncounterView
extends Node3D
## Apresentação dos encontros (world/components): uma cápsula com nome por inimigo, na cor da ficha.
## Lê as posições do diretor a cada quadro; quem está acalmado some. Não decide nada.

const BODY_RADIUS := 0.35
const BODY_HEIGHT := 1.0
const LABEL_SIZE := 40
const LABEL_GAP := 0.35
const SIRI_ID := "siri_de_sal"
const SIRI_NAME := "Siri de Sal"
const DEFAULT_COLOR := Color.WHITE
const COLORS := {
	"siri_de_sal": Color("#3E7FB5"),
	"agua_viva": Color("#4FC3C7"),
	"enguia": Color("#2E6B57"),
	"vigia_oco": Color("#9A7B4F"),
	"eco_perdido": Color("#B9A6E0"),
	"musgo_vivo": Color("#6BAF4A"),
	"gaivota_de_vidro": Color("#DDEFF5"),
	"caramujo": Color("#D8B24A"),
	"caranguejo_coral": Color("#E8745A"),
	"sineiro_vazio": Color("#7F8FA6"),
	"garca_de_cinza": Color("#8C7FA8"),
}

var _director: EncounterDirector
var _bodies: Dictionary = {}  # key -> Node3D


func bind(director: EncounterDirector) -> void:
	_director = director


func _process(_delta: float) -> void:
	if _director == null:
		return
	for entry in _director.entries():
		var key := str(entry["key"])
		if not _bodies.has(key):
			_bodies[key] = _make_body(str(entry["ficha"]))
		var node := _bodies[key] as Node3D
		var enemy: Variant = entry["enemy"]
		node.visible = not bool(entry["dead"])
		node.position = enemy.position + Vector3(0.0, _lift(), 0.0)


func shown_count() -> int:
	var n := 0
	for key in _bodies:
		if (_bodies[key] as Node3D).visible:
			n += 1
	return n


static func display_name(ficha: String) -> String:
	if ficha == SIRI_ID:
		return SIRI_NAME
	var def := AiEnemyData.load_def(ficha)
	return str(def.get("nome", ficha))


static func _lift() -> float:
	return BODY_HEIGHT * 0.5 + BODY_RADIUS


func _make_body(ficha: String) -> Node3D:
	var capsule := CapsuleMesh.new()
	capsule.radius = BODY_RADIUS
	capsule.height = BODY_HEIGHT
	var root := Node3D.new()
	root.name = ficha
	var color: Color = COLORS.get(ficha, DEFAULT_COLOR)
	root.add_child(ObjectiveVisuals.mesh_node(capsule, color))
	var label := Label3D.new()
	label.text = display_name(ficha)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = LABEL_SIZE
	label.position = Vector3(0.0, _lift() + LABEL_GAP, 0.0)
	root.add_child(label)
	add_child(root)
	return root
