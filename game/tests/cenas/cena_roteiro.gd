class_name CenaRoteiro
extends RefCounted
## Roteiro de demonstração da cena de teste: uma lista de passos, cada um um Dictionary com UMA chave:
##   {"walk": Vector3}        anda até o ponto (no chão, xz)
##   {"follow": Callable, "reach": float}  anda até ficar a `reach` m do ponto que a função devolve neste quadro (alvo que se move)
##   {"press": "interact"}    uma intenção (interact, echo, dodge, attack, ability_q, ability_r, ability_f, ability_c)
##   {"dodge": Vector2}       esquiva (rolamento) na direção (xz)
##   {"dodge_from": Callable} esquiva para longe do ponto que a função devolve neste quadro (xz)
##   {"dash": Vector2}        dash na direção (xz); Vector2.ZERO = para a frente
##   {"jump": Vector2}        pulo, andando na direção (xz) no mesmo passo
##   {"until": Callable}      fica parado até a função devolver true (ex.: fim de um aviso de perigo)
##   {"attack": Vector3}      golpe básico com mira no ponto
##   {"wait": seconds}        fica parado
##   {"talk": true}           conversa com a Iara (o diálogo avança sozinho em LINE_SECONDS)
##   {"log": "texto"}         escreve no log da trilha (sem efeito no jogo)
##   {"do": Callable}         chama uma ação de demonstração (ex.: a concha ouvida) e segue, sem gastar tempo
## Só produz entradas: o servidor decide tudo. Cada passo é impresso ao começar, com a posição do
## personagem, para conferir a demonstração em headless (trilha por passo).

const ARRIVE_DISTANCE := 0.2     # m: menor que um passo de caminhada a 30 Hz, para não oscilar na chegada
const LINE_SECONDS := 1.1        # s entre falas da conversa
const LOG_PREFIX := "[roteiro]"
const TRAIL_TICKS := 30          # uma linha de trilha por segundo de simulação (30 Hz)

var _steps: Array = []
var _index := 0
var _timer := 0.0
var _talking := false
var _last_pos := Vector3.ZERO
var _ticks := 0
var _dialogue: DialogueController


func _init(steps: Array, dialogue: DialogueController = null) -> void:
	_steps = steps
	_dialogue = dialogue
	print("%s %d passos" % [LOG_PREFIX, _steps.size()])
	_announce()


func finished() -> bool:
	return _index >= _steps.size()


func step_index() -> int:
	return _index


## Entrada deste quadro: {dir: Vector2 (xz), intent: String, aim?: Vector3}. pos = posição prevista.
func next_input(pos: Vector3) -> Dictionary:
	_timer += GameConst.SIM_DT
	_last_pos = pos
	_ticks += 1
	if _ticks % TRAIL_TICKS == 0:
		print("%s t=%.1fs passo=%d pos=(%.1f, %.1f, %.1f)" % [LOG_PREFIX, float(_ticks) * GameConst.SIM_DT, _index + 1, pos.x, pos.y, pos.z])
	if finished():
		return _idle()
	var step: Dictionary = _steps[_index]
	if step.has("walk"):
		return _walk_step(pos, step["walk"])
	if step.has("follow"):
		return _follow_step(pos, step)
	if step.has("wait"):
		if _timer >= float(step["wait"]):
			_next()
		return _idle()
	if step.has("until"):
		if bool((step["until"] as Callable).call()):
			_next()
		return _idle()
	if step.has("talk"):
		return _talk_step()
	if step.has("log"):
		_next()
		return _idle()
	if step.has("do"):
		(step["do"] as Callable).call()
		_next()
		return _idle()
	return _once(_immediate_input(step, pos))


func _immediate_input(step: Dictionary, pos: Vector3) -> Dictionary:
	if step.has("press"):
		return {"dir": Vector2.ZERO, "intent": str(step["press"])}
	if step.has("dodge"):
		return {"dir": step["dodge"], "intent": "dodge"}
	if step.has("dodge_from"):
		var origin: Vector3 = (step["dodge_from"] as Callable).call()
		var away := Vector2(pos.x - origin.x, pos.z - origin.z)
		return {"dir": away.normalized() if away.length() > 0.001 else Vector2.RIGHT, "intent": "dodge"}
	if step.has("dash"):
		return {"dir": step["dash"], "intent": "dash"}
	if step.has("jump"):
		return {"dir": step["jump"], "intent": "jump"}
	if step.has("attack") or step.has("attack_at"):
		return _attack_input(step, pos)
	return _idle()


## Golpe básico. O servidor usa a orientação do personagem (vem do movimento), então o quadro do golpe
## também envia a direção até a mira: um passo de 1 quadro vira o personagem para o alvo.
## {"attack_at": Callable} lê a mira na hora (posição atual do chefe); {"attack": Vector3} usa um ponto fixo.
func _attack_input(step: Dictionary, pos: Vector3) -> Dictionary:
	var aim: Vector3 = step["attack"] if step.has("attack") else (step["attack_at"] as Callable).call()
	var flat := Vector2(aim.x - pos.x, aim.z - pos.z)
	var dir := flat.normalized() if flat.length() > 0.001 else Vector2.ZERO
	return {"dir": dir, "intent": "attack", "aim": aim}


## Anda na direção de um ponto que pode mudar a cada quadro, até ficar a `reach` metros dele.
func _follow_step(pos: Vector3, step: Dictionary) -> Dictionary:
	var target: Vector3 = (step["follow"] as Callable).call()
	var flat := Vector2(target.x - pos.x, target.z - pos.z)
	if flat.length() <= float(step["reach"]):
		_next()
		return _idle()
	return {"dir": flat.normalized(), "intent": ""}


func _walk_step(pos: Vector3, target: Vector3) -> Dictionary:
	if Vector2(target.x - pos.x, target.z - pos.z).length() <= ARRIVE_DISTANCE:
		_next()
		return _idle()
	var flat := Vector2(target.x - pos.x, target.z - pos.z)
	return {"dir": flat.normalized(), "intent": ""}


func _talk_step() -> Dictionary:
	if _dialogue == null:
		_next()
		return _idle()
	if not _talking:
		if _dialogue.target_id == DialogueController.NPC_TARGET and _dialogue.begin():
			_talking = true
			_timer = 0.0
		return _idle()
	if _timer >= LINE_SECONDS:
		_timer = 0.0
		_dialogue.advance()
		if not _dialogue.runner.active:
			_next()
	return _idle()


## Um passo que só emite uma entrada: avança já, para o próximo começar no quadro seguinte.
func _once(input: Dictionary) -> Dictionary:
	_next()
	return input


func _next() -> void:
	_index += 1
	_timer = 0.0
	_talking = false
	_announce()


func _announce() -> void:
	if finished():
		print("%s fim (posição %.1f, %.1f, %.1f)" % [LOG_PREFIX, _last_pos.x, _last_pos.y, _last_pos.z])
		return
	var step: Dictionary = _steps[_index]
	print("%s passo %d/%d %s pos=(%.1f, %.1f, %.1f)" % [LOG_PREFIX, _index + 1, _steps.size(),
		str(step.keys()[0]), _last_pos.x, _last_pos.y, _last_pos.z])


static func _idle() -> Dictionary:
	return {"dir": Vector2.ZERO, "intent": ""}
