extends CenaCenario
## Cenário "anil_objetos": mostruário dos modelos da API do Tripo que não são adversários. A Anil
## (narradora) troca de clipe sozinha (parado, falar, andar indo e voltando) e a Bússola da Iara e o
## Sino Mudo giram em pedestais. Só apresentação: não mexe em missão, diálogo nem encontro.

const ANIL_GLB := "res://art/models/anil/NPC_Anil.glb"
const PROPS := {
	"Bússola da Iara": "res://art/models/props_api/PROP_BussolaIara.glb",
	"Sino Mudo": "res://art/models/props_api/PROP_SinoMudo.glb",
}
const PEDESTAL_HEIGHT := 0.9
const PEDESTAL_SIZE := Vector3(0.45, PEDESTAL_HEIGHT, 0.45)
const PROP_SPIN := 0.6              # rad/s
const PROP_SPACING := 1.1           # m entre os pedestais
const ANIL_OFFSET := Vector3(-1.2, 0.0, 0.0)


func build(cena: CenaTeste) -> void:
	var origem := GameConst.IARA_POS + Vector3(0.0, 0.0, 3.0)
	var anil := (load(ANIL_GLB) as PackedScene).instantiate() as Node3D
	anil.name = "Anil"
	cena.add_child(anil)
	anil.global_position = origem + ANIL_OFFSET
	var director := AnilDirector.new()
	director.setup(anil)
	cena.add_child(director)
	var i := 0
	for label in PROPS:
		_add_prop(cena, label, PROPS[label], origem + Vector3(0.6 + i * PROP_SPACING, 0.0, 0.0))
		i += 1
	director.camera = _add_camera(cena, origem)
	cena._hud.hide()


func _add_prop(cena: CenaTeste, label: String, path: String, pos: Vector3) -> void:
	var pedestal := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = PEDESTAL_SIZE
	pedestal.mesh = box
	cena.add_child(pedestal)
	pedestal.global_position = pos + Vector3(0.0, PEDESTAL_HEIGHT * 0.5, 0.0)
	var prop := (load(path) as PackedScene).instantiate() as Node3D
	var spinner := Spinner.new()
	spinner.speed = PROP_SPIN
	cena.add_child(spinner)
	spinner.global_position = pos + Vector3(0.0, PEDESTAL_HEIGHT, 0.0)
	spinner.add_child(prop)
	var text := Label3D.new()
	text.text = label
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.pixel_size = 0.004
	spinner.get_parent().add_child(text)
	text.global_position = pos + Vector3(0.0, PEDESTAL_HEIGHT + 0.5, 0.0)
	print("[anil_objetos] ", label, " no pedestal")


func _add_camera(cena: CenaTeste, origem: Vector3) -> Camera3D:
	var camera := Camera3D.new()
	cena.add_child(camera)
	var centro := origem + Vector3(0.0, 0.9, 0.0)
	camera.fov = 55.0
	camera.global_position = centro + Vector3(0.0, 0.5, 4.2)
	camera.look_at(centro)
	camera.make_current()
	return camera


## Gira o filho em volta do eixo vertical.
class Spinner extends Node3D:
	var speed := 0.0

	func _process(delta: float) -> void:
		rotate_y(speed * delta)


## Troca os clipes da Anil em ciclo: parado, falar, andar até a ponta e de volta. Mantém a câmera do
## mostruário ligada (a do jogador liga sozinha quando o avatar entra).
class AnilDirector extends Node:
	const IDLE_SECONDS := 3.0
	const TALK_SECONDS := 5.0
	const WALK_DISTANCE := 1.2
	const WALK_SPEED := 0.9

	var camera: Camera3D              # a câmera do mostruário; a do jogador entra depois e é desligada
	var _anil: Node3D
	var _player: AnimationPlayer
	var _start := Vector3.ZERO
	var _phase := 0
	var _clock := 0.0

	func setup(anil: Node3D) -> void:
		_anil = anil
		_player = anil.find_child("AnimationPlayer", true, false) as AnimationPlayer

	func _ready() -> void:
		_start = _anil.global_position
		_play("parado")

	func _play(clip: String) -> void:
		_player.play(clip, 0.25)
		print("[anil_objetos] Anil: ", clip)

	func _process(delta: float) -> void:
		if camera != null and not camera.current:
			camera.make_current()
		_clock += delta
		match _phase:
			0:
				if _clock >= IDLE_SECONDS:
					_next("falar")
			1:
				if _clock >= TALK_SECONDS:
					_next("andar")
			2:
				if _walk_to(_start + Vector3.LEFT * WALK_DISTANCE, delta):
					_next("andar")
			3:
				if _walk_to(_start, delta):
					_phase = -1
					_next("parado")

	func _next(clip: String) -> void:
		_phase += 1
		_clock = 0.0
		_play(clip)

	## Anda e vira para onde vai; true quando chegou (e volta a olhar para a câmera).
	func _walk_to(target: Vector3, delta: float) -> bool:
		var to := target - _anil.global_position
		if to.length() <= WALK_SPEED * delta:
			_anil.global_position = target
			_anil.rotation.y = 0.0
			return true
		_anil.rotation.y = atan2(to.x, to.z)
		_anil.global_position += to.normalized() * WALK_SPEED * delta
		return false
