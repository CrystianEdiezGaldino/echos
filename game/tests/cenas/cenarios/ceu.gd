extends CenaCenario
## Cenário "ceu": percorre os cinco estados do relógio do eclipse (0 manhã, 1 eclipse, 2 um terço, 3 dois terços,
## 4 amanhecer) na cena de teste, para conferir céu, sol, luz, névoa e água. Sem roteiro: só troca de estado.
## Pedidos vão pelo EventBus (sky_state_requested), como a frente de missões fará depois.
## Gravar: game/tools/gravar_cena.sh céu res://tests/cenas/cena_teste.tscn 30 "..." -- --cenario=ceu

const PAUSA := 3.0       # s parado em cada estado
const TRANSICAO := 3.0   # s de transição entre dois estados
const ARG_VISTA := "--vista="
const VISTA_CEU := "ceu"             # câmera baixa olhando para o sol: mostra o disco e a lua
const ALTURA_OLHO := 1.2
const ALCANCE_OLHAR := 50.0
const ELEVACAO_OLHAR := 0.45         # inclinação do olhar para cima, enquadra sol e horizonte
const FOV_CEU := 70.0


func build(cena: CenaTeste) -> void:
	var ciclo := CeuCiclo.new()
	ciclo.name = "CeuCiclo"
	cena.add_child(ciclo)
	for estado in range(1, CeuEstados.TOTAL):
		var atraso := PAUSA + float(estado - 1) * (PAUSA + TRANSICAO)
		cena.get_tree().create_timer(atraso).timeout.connect(_pedir.bind(estado))
	if _vista() == VISTA_CEU:
		_camera_para_o_ceu(cena)


## Câmera de conferência do céu (só com --vista=ceu): olha para a direção do sol do estado 0.
func _camera_para_o_ceu(cena: CenaTeste) -> void:
	var rot: Vector3 = CeuEstados.estado(CeuEstados.ESTADO_MANHA)["sol_rot"]
	var base := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)))
	var para_o_sol := base.z.normalized()
	var olhar := Vector3(para_o_sol.x, ELEVACAO_OLHAR, para_o_sol.z).normalized() * ALCANCE_OLHAR
	var camera := Camera3D.new()
	camera.name = "CameraCeu"
	camera.fov = FOV_CEU
	camera.position = Vector3(0.0, ALTURA_OLHO, 0.0)
	cena.add_child(camera)
	camera.look_at(camera.position + olhar, Vector3.UP)
	camera.current = true


func _vista() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(ARG_VISTA):
			return arg.substr(ARG_VISTA.length())
	return ""


func _pedir(estado: int) -> void:
	EventBus.sky_state_requested.emit(estado, TRANSICAO)
