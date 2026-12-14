extends Node3D
## Passeio de câmera pelo arquipélago, com a luz e o pós-processamento de aquarela do jogo (regra 10: só arte).
## Abertura: tomada alta que mostra o arquipélago inteiro. Depois, o passeio rente pela rota cais -> farol.
## Grava com: tools/gravar_cena.sh mundo res://world/ilhas/passeio_camera.tscn 30 "..."

const DURACAO := 30.0
const ABERTURA := 8.0                    # segundos da tomada alta
const ALTURA_ABERTURA := 350.0
const ALTURA_CAMERA := 22.0
const RECUO_CAMERA := 22.0               # 22 m de altura e 22 m de recuo: a câmera olha a uns 45 graus
const X_INICIO := -30.0
const X_FIM := 330.0
const AVANCO_OLHAR := 18.0
const ABERTURA_X_INICIO := 20.0
const ABERTURA_X_FIM := 268.0
const ABERTURA_Z := 150.0
const CENTRO_ARQUIPELAGO := Vector3(144.0, 0.0, 0.0)

var ambiente_alto: Environment
var _tempo := 0.0

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	add_child(RenderWatercolorPost.new())
	camera.current = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pranchas="):
			_pranchas(arg.trim_prefix("--pranchas="))
			return
	_posicionar()


func _process(delta: float) -> void:
	_tempo = minf(_tempo + delta, DURACAO)
	_posicionar()


func _posicionar() -> void:
	_vista_alta(_tempo < ABERTURA)
	if _tempo < ABERTURA:
		var t := _tempo / ABERTURA
		camera.position = Vector3(lerpf(ABERTURA_X_INICIO, ABERTURA_X_FIM, t), ALTURA_ABERTURA, ABERTURA_Z)
		camera.look_at(CENTRO_ARQUIPELAGO, Vector3.UP)
		return
	if _tempo < ABERTURA + 5.0:
		var fase := (_tempo - ABERTURA) / 5.0
		camera.position = Vector3(lerpf(-4,1,fase),3,-24)
		camera.look_at(Vector3(0,5,-53))
		return
	var t := (_tempo - ABERTURA - 5.0) / (DURACAO - ABERTURA - 5.0)
	var x := lerpf(X_INICIO, X_FIM, t)
	camera.position = Vector3(x, ALTURA_CAMERA, RECUO_CAMERA)
	camera.look_at(Vector3(x + AVANCO_OLHAR, 0.0, 0.0), Vector3.UP)


func _vista_alta(ativa: bool) -> void:
	if ativa and ambiente_alto == null and get_world_3d().environment != null:
		ambiente_alto = get_world_3d().environment.duplicate()
		ambiente_alto.fog_enabled = false
	camera.environment = ambiente_alto if ativa else null


func _pranchas(pasta: String) -> void:
	set_process(false)
	for ilha in $Arquipelago.get_children():
		if ilha is IlhaTerreno:
			var area := 0.0
			for h in ilha.alturas:
				if h > 0:
					area += IlhaTerreno.PASSO * IlhaTerreno.PASSO_Z
			print(ilha.name, " m2 ", roundi(area), " centro ", ilha.altura_em(0,0), " bordas ", ilha.altura_em(-24,0), " ", ilha.altura_em(24,0))
	await get_tree().process_frame
	for plano in [
		["Horizonte", Vector3(-1,3,-24),Vector3(0,5,-53)],
		["Mapa", Vector3(144,320,60),Vector3(144,0,0)],
		["Porto", Vector3(-32,36,42), Vector3(0,1,5)],
		["Trilha", Vector3(30,60,112),Vector3(0,0,56)],
		["Assobio", Vector3(49,12,-53),Vector3(60,2,-72)]
	]:
		_vista_alta(plano[0] == "Mapa")
		camera.position = plano[1]
		camera.look_at(plano[2])
		for frame in 4:
			await RenderingServer.frame_post_draw
		var erro := get_viewport().get_texture().get_image().save_png(pasta.path_join(plano[0]+".png"))
		if erro != OK:
			push_error(error_string(erro))
	get_tree().quit()
