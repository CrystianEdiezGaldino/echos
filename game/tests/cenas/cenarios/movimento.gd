extends CenaCenario
## Cenário "movimento": circuito curto do movimento de combate na sala de treino (onda sinalizada e
## boneco). O roteiro só aperta as teclas; o servidor decide se o pulo passou por cima e se o
## rolamento protegeu. Ordem:
##   1. pulo sobre o anel da onda (perigo rasteiro: passa por cima)
##   2. rolamento através do cone, nos quadros de invulnerabilidade
##   3. pulo sobre a faixa da onda
##   4. dois dash seguidos (as duas cargas do anel somem e voltam)
##   5. corrente de três golpes no boneco, duas vezes (pausa no impacto, recuo, tremor suave)
##   6. rolamento e pulo para fechar
## Cada aviso e resultado sai no log ([movimento] ...) para conferir em headless.
##
##   godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=movimento

const START := Vector3(19.0, 0.0, 0.0)            # entrada da sala de treino
const IN_RING := Vector3(22.5, 0.0, 1.2)          # dentro do anel (centro 22,0,0, raio 3)
const IN_CONE := Vector3(24.0, 0.0, 0.3)          # dentro do cone (de 22,0,0 para +x, 90°)
const IN_STRIP := Vector3(25.0, 0.0, 0.0)         # dentro da faixa (de 22,0,0 para +x, 2 m de largura)
const DASH_START := Vector3(19.0, 0.0, -3.0)
const COMBO_SPOT := Vector3(26.0, 0.0, -2.4)      # 2,4 m do boneco: no alcance do básico (2,5 m)
const DUMMY := GameConst.TRAINING_DUMMY_POS
const JUMP_LEAD := 0.3                            # s antes do fim do aviso: o pulo está no alto na hora
const ROLL_LEAD := 0.15                           # s antes do fim do aviso: cai dentro dos 0,18 s de proteção
const SWING_GAP := 0.43                           # s entre golpes (recuperação de 0,4 s)

var _training: TrainingSystem
var _cena: CenaTeste


func server_ready(cena: CenaTeste) -> void:
	_training = cena._chapter["training"]
	cena._server.session.player_joined.connect(_on_joined.bind(cena), CONNECT_ONE_SHOT)


func _on_joined(pid: String, cena: CenaTeste) -> void:
	cena._server.session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, START)


func build(cena: CenaTeste) -> void:
	_cena = cena
	cena._local.camera = null   # parado, não vira para o mouse: o roteiro manda a mira dos golpes
	cena._local.motion_event.connect(_on_motion)
	EventBus.combat_result.connect(_on_result)
	var steps: Array = [{"wait": 0.8}, {"walk": IN_RING}, {"until": _near_end.bind("circle", JUMP_LEAD)},
		{"do": _say.bind("pulo sobre o anel")}, {"jump": Vector2.ZERO}, {"wait": 0.8},
		{"walk": IN_CONE}, {"until": _near_end.bind("cone", ROLL_LEAD)},
		{"do": _say.bind("rolamento através do cone")}, {"dodge": Vector2(0.0, 1.0)}, {"wait": 0.6},
		{"walk": IN_STRIP}, {"until": _near_end.bind("line", JUMP_LEAD)},
		{"do": _say.bind("pulo sobre a faixa")}, {"jump": Vector2.ZERO}, {"wait": 0.8},
		{"walk": DASH_START}, {"do": _say.bind("dois dash")}, {"dash": Vector2(1.0, 0.0)}, {"wait": 0.3},
		{"dash": Vector2(1.0, 0.0)}, {"wait": 0.4}]
	steps.append_array(_combo("primeira corrente"))
	steps.append_array(_combo("segunda corrente"))
	steps.append_array([{"do": _say.bind("rolamento e pulo")}, {"dodge": Vector2(-1.0, 0.0)}, {"wait": 0.5},
		{"jump": Vector2(-1.0, 0.0)}, {"wait": 1.5}, {"do": _say.bind("fim do circuito")}])
	cena.run_script(steps)


func _combo(text: String) -> Array:
	var out: Array = [{"walk": COMBO_SPOT}, {"do": _say.bind(text)}]
	for i in GameConst.BASIC_CHAIN.size():
		out.append({"attack": DUMMY})
		out.append({"wait": SWING_GAP})
	out.append({"wait": 0.4})
	return out


## Quanto falta para o aviso da forma (circle, cone, line) acabar no servidor; -1 sem aviso.
func _left(shape: String) -> float:
	for p in _training.world.wave._pending:
		if str((p["entry"] as Dictionary)["shape"]) == shape:
			return float(p["left"])
	return -1.0


func _near_end(shape: String, lead: float) -> bool:
	var left := _left(shape)
	return left > 0.0 and left <= lead


func _say(text: String) -> void:
	print("[movimento] %s (pos %s)" % [text, str(_cena._local.prediction.sim.position)])


func _on_motion(kind: String, data: Dictionary) -> void:
	var sim := _cena._local.prediction.sim
	print("[movimento] %s %s altura=%.2f vigor=%.0f cargas=%d" % [kind, str(data), sim.height, sim.stamina,
		sim.dash_charges])


func _on_result(result: String, target_id: String, source_id: String) -> void:
	print("[movimento] servidor: %s alvo=%s fonte=%s" % [result, target_id, source_id])
