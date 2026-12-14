class_name DemoTrainingScript
extends RefCounted
## Roteiro da gravação --demo-training (só apresentação): conversa com a Iara, porta, esquiva da
## onda e golpes no alvo. Só produz entradas e pede conversa/interação; o servidor decide tudo.

const TALK_SPOT := Vector3(-3.0, 0.0, -3.0)     # 1,5 m da Iara
const DOOR_SPOT := Vector3(9.5, 0.0, 0.0)       # 1,5 m da porta
const DUMMY_SPOT := Vector3(24.4, 0.0, 0.0)     # encostado no alvo
const LINE_SECONDS := 1.1
const TRAINING_X := GameConst.TRAINING_BOUNDS.position.x
const DODGE_WAIT := 0.3
const ATTACK_EVERY := 0.7
const ATTACK_COUNT := 6              # três técnicas (Q, R, F) e três golpes básicos
const END_WAIT := 1.0
const GUARD_SECONDS := 1.5
const DUMMY_AIM := Vector3(26.0, 0.0, 0.0)       # centro do alvo: mira de todo o combate

enum Phase { TO_IARA, WAIT_IARA, TALK, PROOF, TO_DOOR, WAIT_DOOR, IN_TRAINING, DODGE, FIGHT, GUARD, END }

var _dialogue: DialogueController
var _local: LocalPlayer
var _phase := Phase.TO_IARA
var _timer := 0.0
var _warnings := 0
var _attacks := 0
var _dodged := false
var _proof: DemoEchoScript
var _casts: Array[String] = ["ability_q", "ability_r", "ability_f"]


func _init(dialogue: DialogueController, local: LocalPlayer, plate_center: Vector3, gate_center: Vector3) -> void:
	_proof = DemoEchoScript.new(plate_center, gate_center)
	_dialogue = dialogue
	_local = local
	EventBus.danger_warning.connect(_on_warning)


func phase_name() -> String:
	return Phase.keys()[_phase]


## Entrada deste passo: {dir, intent}. pos = posição prevista do personagem.
func next_input(pos: Vector3) -> Dictionary:
	_timer += GameConst.SIM_DT
	match _phase:
		Phase.TO_IARA:
			if _walk_to(pos, TALK_SPOT):
				_go(Phase.WAIT_IARA)
			return _walk(pos, TALK_SPOT)
		Phase.WAIT_IARA:
			if _dialogue.target_id == DialogueController.NPC_TARGET and _dialogue.begin():
				_go(Phase.TALK)
			return _idle()
		Phase.TALK:
			if _timer >= LINE_SECONDS:
				_timer = 0.0
				_dialogue.advance()
				if not _dialogue.runner.active:
					_go(Phase.PROOF)
			return _idle()
		Phase.PROOF:
			var step := _proof.next_input(pos)
			if _proof.phase_name() == "DONE":
				_go(Phase.TO_DOOR)
			return step
		Phase.TO_DOOR:
			if _walk_to(pos, DOOR_SPOT):
				_go(Phase.WAIT_DOOR)
			return _walk(pos, DOOR_SPOT)
		Phase.WAIT_DOOR:
			if _dialogue.target_id == "door_training":
				_go(Phase.IN_TRAINING)
				return {"dir": Vector2.ZERO, "intent": "interact"}
			return _idle()
		Phase.IN_TRAINING:
			if pos.x > TRAINING_X:
				_go(Phase.DODGE)
			return _idle()
		Phase.DODGE:
			if not _dodged:
				if _warnings > 0:
					_dodged = true
					_timer = 0.0
					return {"dir": Vector2(-1.0, 0.0), "intent": "dodge"}
				return _idle()
			if _timer >= DODGE_WAIT:
				_go(Phase.FIGHT)
			return _idle()
		Phase.GUARD:
			return _guard()
		Phase.FIGHT:
			return _fight(pos)
		_:
			return _idle()


## Mira no alvo em toda a luta e na guarda: o golpe sai na direção do alvo, não da mira padrão.
func _fight(pos: Vector3) -> Dictionary:
	var at_dummy := _walk_to(pos, DUMMY_SPOT)
	if at_dummy and _timer >= ATTACK_EVERY and _attacks < ATTACK_COUNT:
		_timer = 0.0
		_attacks += 1
		return _aimed({"dir": Vector2.ZERO, "intent": _next_strike()})
	if _attacks >= ATTACK_COUNT and _timer >= END_WAIT:
		_go(Phase.GUARD)
	return _aimed(_walk(pos, DUMMY_SPOT) if not at_dummy else _idle())


func _guard() -> Dictionary:
	if _timer < GUARD_SECONDS:
		return _aimed({"dir": Vector2.ZERO, "intent": "guard"})
	_go(Phase.END)
	return _aimed(_idle())


static func _aimed(step: Dictionary) -> Dictionary:
	step["aim"] = DUMMY_AIM
	return step


func _go(next: Phase) -> void:
	_phase = next
	_timer = 0.0


func _on_warning(_id: String, _kind: String, _area: Dictionary, _duration: float) -> void:
	_warnings += 1


static func _walk(pos: Vector3, target: Vector3) -> Dictionary:
	var flat := Vector2(target.x - pos.x, target.z - pos.z)
	return {"dir": flat.normalized() if flat.length() > 0.2 else Vector2.ZERO, "intent": ""}


static func _walk_to(pos: Vector3, target: Vector3) -> bool:
	return Vector2(target.x - pos.x, target.z - pos.z).length() <= 0.2


static func _idle() -> Dictionary:
	return {"dir": Vector2.ZERO, "intent": ""}


## Próximo golpe da luta: as técnicas primeiro, depois golpes básicos.
func _next_strike() -> String:
	if _casts.is_empty():
		return "attack"
	return _casts.pop_front()
