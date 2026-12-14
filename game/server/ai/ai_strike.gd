class_name AiStrike
extends RefCounted
## Um golpe: preparação (aviso) -> execução -> recuperação, com interrupção/cancelamento.
## Lógica pura. Os acertos são decididos UMA vez, no instante em que a preparação
## termina, usando as posições dos alvos recebidas nesse passo.
##
## EVENTOS (Dictionary, sempre com "type" e "time" = relógio do encontro em s):
##   warning         {id, kind, source, area, duration, start_time, execute_time}
##   warning_cleared {id, reason}  reason: "executed" | "interrupted" | "cancelled"
##   execute         {id, kind, source}            instante do golpe (marcador de animação/VFX)
##   hit             {golpe, alvo, dano, base, kind, source}
##                   dano = GameConst.damage(base, 1.0, defesa do alvo); o Combate aplica
##                   guarda/PV. `base` é o dano indicado nos docs (antes de defesa).

enum Phase { WINDUP, RECOVERY, DONE }
enum Outcome { PENDING, EXECUTED, INTERRUPTED, CANCELLED }

var id: String
var kind: String
var source: String
var area: Dictionary
var base_damage: float
var windup: float
var recovery: float
var start_time: float
var elapsed := 0.0
var phase: Phase = Phase.WINDUP
var outcome: Outcome = Outcome.PENDING


func _init(p_id: String, p_kind: String, p_source: String, p_area: Dictionary,
		p_base_damage: float, p_windup: float, p_recovery: float, p_start_time: float) -> void:
	id = p_id
	kind = p_kind
	source = p_source
	area = p_area
	base_damage = p_base_damage
	windup = p_windup
	recovery = p_recovery
	start_time = p_start_time


func warning_event() -> Dictionary:
	return {"type": "warning", "id": id, "kind": kind, "source": source, "area": area,
		"duration": windup, "start_time": start_time, "execute_time": start_time + windup,
		"time": start_time}


## Dano pendente = ainda não executou nem foi desfeito.
func has_pending_damage() -> bool:
	return phase == Phase.WINDUP


func is_done() -> bool:
	return phase == Phase.DONE


## Avança `dt`. `targets`: [{id, pos:Vector3, alive:bool, defense?:float}].
func step(dt: float, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if phase == Phase.DONE:
		return events
	elapsed += dt
	if phase == Phase.WINDUP and elapsed >= windup:
		events.append_array(_execute(targets))
	if phase == Phase.RECOVERY and elapsed >= windup + recovery:
		phase = Phase.DONE
	return events


## Interrompe durante a preparação (ex.: placa). Sem efeito depois da execução.
func interrupt() -> Array[Dictionary]:
	return _abort(Outcome.INTERRUPTED, "interrupted")


## Cancela (ex.: dono derrotado). Na recuperação não há aviso a desfazer.
func cancel() -> Array[Dictionary]:
	return _abort(Outcome.CANCELLED, "cancelled")


func _abort(new_outcome: Outcome, reason: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if phase == Phase.WINDUP:
		outcome = new_outcome
		events.append({"type": "warning_cleared", "id": id, "reason": reason,
			"time": start_time + elapsed})
	phase = Phase.DONE
	return events


func _execute(targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var when := start_time + windup
	events.append({"type": "execute", "id": id, "kind": kind, "source": source, "time": when})
	for t in targets:
		if not bool(t.get("alive", true)):
			continue
		if not AiGeometry.contains(area, t["pos"]):
			continue
		var final_damage := GameConst.damage(base_damage, 1.0, float(t.get("defense", 0.0)))
		events.append({"type": "hit", "golpe": id, "alvo": str(t["id"]), "dano": final_damage,
			"base": int(base_damage), "kind": kind, "source": source, "time": when})
	events.append({"type": "warning_cleared", "id": id, "reason": "executed", "time": when})
	outcome = Outcome.EXECUTED
	phase = Phase.RECOVERY
	if recovery <= 0.0:
		phase = Phase.DONE
	return events
