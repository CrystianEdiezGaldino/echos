extends CenaCenario
## Mostra a guarda, as três fases da corrente, o cancelamento e a volta com dash.
## Apenas os comandos entram no jogo. Acertos e custos continuam no servidor.
const ALVO := GameConst.TRAINING_DUMMY_POS
var passo := 0

func server_ready(cena: CenaTeste) -> void:
	cena._server.session.player_joined.connect(func(pid: String) -> void:
		cena._server.session.move_player_to_room(pid,GameConst.TRAINING_ROOM_ID,ALVO+Vector3.LEFT*2.2)
	,CONNECT_ONE_SHOT)

func build(cena: CenaTeste) -> void:
	cena._local.demo = self
	cena._hud.hide()
	var camera := Camera3D.new()
	cena.add_child(camera)
	camera.fov = 34
	var foco := ALVO+Vector3(-1.8,0.96,0)
	camera.position = foco+Vector3(1.6,1.4,6.9)
	camera.look_at(foco)
	camera.make_current()
	cena._local.motion_event.connect(func(tipo: String, dados: Dictionary) -> void:
		print("[ritmo] ",passo," ",tipo," ",dados))
	EventBus.combat_result.connect(func(tipo: String, alvo: String, origem: String) -> void:
		print("[ritmo] ",tipo," ",alvo," ",origem))

func next_input(_pos: Vector3) -> Dictionary:
	passo += 1
	var acao := ""
	var dir := Vector2.ZERO
	match passo % 240:
		30,44,58,123,137,151,201:
			acao = "attack"
		74,163:
			acao = "dodge"
			dir = Vector2.LEFT
		101,186:
			acao = "dash"
			dir = Vector2.RIGHT
		212:
			acao = "jump"
	if passo % 240 < 22 or (passo%240>84 and passo%240<100):
		acao = "guard"
	return {"intent":acao,"dir":dir,"aim":ALVO}
