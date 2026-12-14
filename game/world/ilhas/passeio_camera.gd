extends Node3D
## Passeio de câmera pelo arquipélago, com a luz e o pós-processamento de aquarela do jogo (regra 10: só arte).
## Abertura: tomada alta que mostra o arquipélago inteiro. Depois, o passeio rente pela rota cais -> farol.
## Grava com: tools/gravar_cena.sh mundo res://world/ilhas/passeio_camera.tscn 30 "..."

const DURACAO := 30.0
const ABERTURA := 8.0                    # segundos da tomada alta
const ALTURA_ABERTURA := 230.0
const ALTURA_CAMERA := 22.0
const RECUO_CAMERA := 22.0               # 22 m de altura e 22 m de recuo: a câmera olha a uns 45 graus
const X_INICIO := -30.0
const X_FIM := 330.0
const AVANCO_OLHAR := 18.0
const ABERTURA_X_INICIO := 20.0
const ABERTURA_X_FIM := 268.0
const ABERTURA_Z := 150.0
const CENTRO_ARQUIPELAGO := Vector3(144.0, 0.0, 0.0)

var _tempo := 0.0

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	add_child(RenderWatercolorPost.new())
	camera.current = true
	_posicionar()


func _process(delta: float) -> void:
	_tempo = minf(_tempo + delta, DURACAO)
	_posicionar()


func _posicionar() -> void:
	if _tempo < ABERTURA:
		var t := _tempo / ABERTURA
		camera.position = Vector3(lerpf(ABERTURA_X_INICIO, ABERTURA_X_FIM, t), ALTURA_ABERTURA, ABERTURA_Z)
		camera.look_at(CENTRO_ARQUIPELAGO, Vector3.UP)
		return
	var t := (_tempo - ABERTURA) / (DURACAO - ABERTURA)
	var x := lerpf(X_INICIO, X_FIM, t)
	camera.position = Vector3(x, ALTURA_CAMERA, RECUO_CAMERA)
	camera.look_at(Vector3(x + AVANCO_OLHAR, 0.0, 0.0), Vector3.UP)
