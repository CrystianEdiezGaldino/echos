class_name DemoTempleScript
extends RefCounted
## Roteiro da gravação --demo-templo (só apresentação): conversa com a Iara, "Iniciar expedição",
## placa e esquiva/golpe do M02, entrada no templo, três altares e o sino trancado.
## Só produz entradas e pede conversa/interação; o servidor decide tudo. Cada passo é impresso
## ao começar (passo, tipo, posição), para conferir a demonstração em headless.

const TALK_SPOT := Vector3(-3.0, 0.0, -3.0)          # 1,5 m da Iara
const START_SPOT := Vector3(-1.2, 0.0, 3.0)          # perto de "Iniciar expedição" (MatchAssembler.START_POS)
const TRAINING_DOOR_SPOT := Vector3(9.5, 0.0, 0.0)   # 1,5 m da porta do treino
const DUMMY_SPOT := Vector3(24.4, 0.0, 0.0)          # encostado no alvo de treino
const DUMMY_AIM := Vector3(26.0, 0.0, 0.0)
const TRAINING_EXIT_SPOT := Vector3(18.0, 0.0, 0.0)  # 1 m da porta de volta do treino (17, 0); o piso começa em x = 16
const TEMPLE_DOOR_SPOT := Vector3(-9.0, 0.0, -5.0)   # 1,5 m da porta do templo (-9, -6,5)
const TEMPLE_EXIT_SPOT := Vector3(-9.0, 0.0, -10.5)  # porta de volta, no templo (-9, -9)
const ALTAR_OFFSET := Vector3(0.0, 0.0, 1.5)         # de pé ao sul de cada altar
const BELL_OFFSET := Vector3(0.0, 0.0, 1.5)          # de pé ao sul do sino
const LINE_SECONDS := 1.1
const ARRIVE_DISTANCE := 0.2
const DODGE_DIR := Vector2(0.0, 1.0)
const DODGE_WAIT := 0.3
const ATTACK_WAIT := 0.8
const PLATE_WAIT := 1.8                              # placa: E segurado 1,5 s
const DOOR_WAIT := 0.6
const ALTAR_WAIT := 0.5
const REWARD_WAIT := 2.5                             # ver o resumo de recompensa
const BELL_WAIT := 2.0                               # ver o aviso de trancado
const ALTAR_COUNT := 3

var _dialogue: DialogueController
var _local: LocalPlayer
var _proof: DemoEchoScript          # passo "proof": a grade só abre com a placa ocupada (eco), como no treino
var _steps: Array[Dictionary] = []
var _index := 0
var _timer := 0.0
var _talking := false
var _last_pos := Vector3.ZERO


func _init(dialogue: DialogueController, local: LocalPlayer, plate_center: Vector3, gate_center: Vector3) -> void:
	_dialogue = dialogue
	_local = local
	_proof = DemoEchoScript.new(plate_center, gate_center)
	_steps = _build_steps(plate_center)
	print("[demo-templo] %d passos" % _steps.size())


static func _build_steps(plate_center: Vector3) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [
		{"kind": "walk", "to": TALK_SPOT},
		{"kind": "talk"},
		{"kind": "walk", "to": START_SPOT},
		{"kind": "press", "intent": "interact"},
		{"kind": "wait", "seconds": DOOR_WAIT},
		{"kind": "walk", "to": plate_center},
		{"kind": "press", "intent": "interact"},
		{"kind": "wait", "seconds": PLATE_WAIT},
		{"kind": "proof"},
		{"kind": "walk", "to": TRAINING_DOOR_SPOT},
		{"kind": "press", "intent": "interact"},
		{"kind": "wait", "seconds": DOOR_WAIT},
		{"kind": "dodge"},
		{"kind": "wait", "seconds": DODGE_WAIT},
		{"kind": "walk", "to": DUMMY_SPOT},
		{"kind": "attack"},
		{"kind": "wait", "seconds": ATTACK_WAIT},
		{"kind": "walk", "to": TRAINING_EXIT_SPOT},
		{"kind": "press", "intent": "interact"},
		{"kind": "wait", "seconds": DOOR_WAIT},
		{"kind": "walk", "to": TEMPLE_DOOR_SPOT},
		{"kind": "press", "intent": "interact"},
		{"kind": "wait", "seconds": DOOR_WAIT},
	]
	for i in ALTAR_COUNT:
		steps.append({"kind": "walk", "to": (GameConst.TEMPLE_ALTAR_POS[i] as Vector3) + ALTAR_OFFSET})
		steps.append({"kind": "press", "intent": "interact"})
		steps.append({"kind": "wait", "seconds": ALTAR_WAIT})
	steps.append({"kind": "wait", "seconds": REWARD_WAIT})
	steps.append({"kind": "walk", "to": GameConst.TEMPLE_BELL_POS + BELL_OFFSET})
	steps.append({"kind": "press", "intent": "interact"})
	steps.append({"kind": "wait", "seconds": BELL_WAIT})
	return steps


func finished() -> bool:
	return _index >= _steps.size()


func step_name() -> String:
	return str(_steps[_index]["kind"]) if not finished() else "fim"


## Entrada deste passo: {dir, intent} (e aim, no ataque). pos = posição prevista do personagem.
func next_input(pos: Vector3) -> Dictionary:
	_timer += GameConst.SIM_DT
	_last_pos = pos
	if finished():
		return _idle()
	var step: Dictionary = _steps[_index]
	match str(step["kind"]):
		"walk":
			return _walk_step(pos, step["to"])
		"talk":
			return _talk_step()
		"proof":
			return _proof_step(pos)
		"press":
			return _once({"dir": Vector2.ZERO, "intent": step["intent"]})
		"dodge":
			return _once({"dir": DODGE_DIR, "intent": "dodge"})
		"attack":
			return _once({"dir": Vector2.ZERO, "intent": "attack", "aim": DUMMY_AIM})
		"wait":
			if _timer >= float(step["seconds"]):
				_next()
			return _idle()
	return _idle()


func _walk_step(pos: Vector3, target: Vector3) -> Dictionary:
	if _arrived(pos, target):
		_next()
		return _idle()
	return _walk(pos, target)


## Placa com eco: a demonstração do eco segura a grade aberta e a cruza. Termina quando o eco chega à grade.
func _proof_step(pos: Vector3) -> Dictionary:
	var out := _proof.next_input(pos)
	if _proof.phase_name() == "DONE":
		_next()
	return out


func _talk_step() -> Dictionary:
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


## Um passo que só emite uma entrada: avança já, para o próximo passo começar no quadro seguinte.
func _once(input: Dictionary) -> Dictionary:
	_next()
	return input


func _next() -> void:
	_index += 1
	_timer = 0.0
	_talking = false
	var kind := step_name()
	print("[demo-templo] passo %d/%d %s pos=(%.1f, %.1f, %.1f)" % [_index, _steps.size(), kind,
		_last_pos.x, _last_pos.y, _last_pos.z])


static func _arrived(pos: Vector3, target: Vector3) -> bool:
	return Vector2(target.x - pos.x, target.z - pos.z).length() <= ARRIVE_DISTANCE


static func _walk(pos: Vector3, target: Vector3) -> Dictionary:
	var flat := Vector2(target.x - pos.x, target.z - pos.z)
	return {"dir": flat.normalized() if flat.length() > ARRIVE_DISTANCE else Vector2.ZERO, "intent": ""}


static func _idle() -> Dictionary:
	return {"dir": Vector2.ZERO, "intent": ""}
