class_name AiDockEncounter
extends RefCounted
## Cais: dois Siris de Sal lado a lado ao longo de `axis`, com espaço para contornar.
## O segundo começa com atraso para os avisos não coincidirem (aprender o sinal).
## Eventos: os de AiSiriDeSal/AiStrike mais {type:"encounter_cleared", time} uma vez.

const SIRI_SPACING := 7.0        # m entre os dois ao nascer
const MIN_SPACING := 4.0         # m mínimos entre centros (corredor livre = MIN - 2 x corpo = 2,2 m)
const SECOND_SIRI_DELAY := 2.0   # s (atraso inicial do golpe do segundo)
const FIRST_SIRI_DELAY := 0.0

var siris: Array[AiSiriDeSal] = []
var axis: Vector3

var _clock := 0.0
var _cleared_sent := false


func _init(seed_value: int, center: Vector3, p_axis: Vector3 = Vector3.RIGHT) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	axis = AiGeometry.flat(p_axis).normalized()
	var half := axis * (SIRI_SPACING * 0.5)
	siris.append(AiSiriDeSal.new("siri_1", center - half, rng, FIRST_SIRI_DELAY))
	siris.append(AiSiriDeSal.new("siri_2", center + half, rng, SECOND_SIRI_DELAY))


func is_cleared() -> bool:
	for s in siris:
		if not s.is_dead():
			return false
	return true


func get_siri(siri_id: String) -> AiSiriDeSal:
	for s in siris:
		if s.id == siri_id:
			return s
	return null


func take_damage(siri_id: String, amount: int) -> Array[Dictionary]:
	var siri := get_siri(siri_id)
	if siri == null:
		push_error("AiDockEncounter: siri desconhecido '%s'" % siri_id)
		return []
	var events := siri.take_damage(amount)
	_append_cleared(events)
	return events


func step(dt: float, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_clock += dt
	for s in siris:
		events.append_array(s.step(dt, targets))
	_separate()
	return events


func _append_cleared(events: Array[Dictionary]) -> void:
	if _cleared_sent or not is_cleared():
		return
	_cleared_sent = true
	events.append({"type": "encounter_cleared", "time": _clock})


## Mantém um corredor entre os dois (quem está golpeando não se move).
func _separate() -> void:
	var a := siris[0]
	var b := siris[1]
	if a.is_dead() or b.is_dead():
		return
	var delta := AiGeometry.flat(b.position - a.position)
	var dist := delta.length()
	if dist >= MIN_SPACING:
		return
	var push := (delta.normalized() if dist > AiGeometry.EPSILON else axis) * (MIN_SPACING - dist)
	var a_free := not a.is_striking()
	var b_free := not b.is_striking()
	if a_free and b_free:
		a.position -= push * 0.5
		b.position += push * 0.5
	elif a_free:
		a.position -= push
	elif b_free:
		b.position += push
