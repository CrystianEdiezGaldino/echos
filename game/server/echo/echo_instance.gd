class_name EchoInstance
extends RefCounted
## Eco ativo: trajetória compactada (posição em cm inteiros, yaw em décimos de grau,
## bit 0 de flags = pisando em placa). A cópia só pode pressionar placas.

const QUANT := 100.0          # unidades por metro (1 cm)
const YAW_QUANT := 572.9578   # décimos de grau por radiano
const FLAG_ON_PLATE := 1

# Proibições da cópia (04-Combate, Eco pessoal).
const CAN_ATTACK := false
const CAN_COLLECT := false
const CAN_REVIVE := false
const CAN_RING_BELL := false
const CAN_SPAWN_ECHO := false
const CAN_PRESS_PLATE := true

var echo_id := ""
var owner_id := ""
var start_tick := 0
var pos_cm := PackedInt32Array()   # x,y,z por amostra
var yaw_dd := PackedInt32Array()
var flags := PackedByteArray()
var elapsed_steps := 0             # passos já reproduzidos
var _accum := 0.0


static func create(id: String, owner: String, tick: int, history: EchoHistory, from_index: int) -> EchoInstance:
	var e := EchoInstance.new()
	e.echo_id = id
	e.owner_id = owner
	e.start_tick = tick
	for i in range(from_index, history.sample_count()):
		var p := history.position_at(i)
		e.pos_cm.append(int(round(p.x * QUANT)))
		e.pos_cm.append(int(round(p.y * QUANT)))
		e.pos_cm.append(int(round(p.z * QUANT)))
		e.yaw_dd.append(int(round(history.yaw_at(i) * YAW_QUANT)))
		e.flags.append(FLAG_ON_PLATE if history.plate_at(i) != "" else 0)
	return e


func sample_count() -> int:
	return flags.size()


func duration() -> float:
	return float(sample_count()) * GameConst.SIM_DT


func is_finished() -> bool:
	return elapsed_steps >= sample_count()


func position_at_step(i: int) -> Vector3:
	var k := clampi(i, 0, sample_count() - 1) * 3
	return Vector3(pos_cm[k], pos_cm[k + 1], pos_cm[k + 2]) / QUANT


func yaw_at_step(i: int) -> float:
	return float(yaw_dd[clampi(i, 0, sample_count() - 1)]) / YAW_QUANT


func on_plate_at_step(i: int) -> bool:
	return (flags[clampi(i, 0, sample_count() - 1)] & FLAG_ON_PLATE) != 0


## Avança a reprodução. Retorna true se terminou.
func step(dt: float) -> bool:
	_accum += dt
	var whole := int(floor(_accum / GameConst.SIM_DT + 1e-6))
	if whole > 0:
		elapsed_steps += whole
		_accum -= float(whole) * GameConst.SIM_DT
		_accum = maxf(_accum, 0.0)
	return is_finished()


func current_step() -> int:
	return mini(elapsed_steps, sample_count() - 1)


func current_position() -> Vector3:
	return position_at_step(current_step())


func to_dict(from_step: int = 0) -> Dictionary:
	var start := clampi(from_step, 0, sample_count())
	return {
		"echo_id": echo_id,
		"owner_id": owner_id,
		"start_tick": start_tick,
		"step_offset": start,
		"pos_cm": pos_cm.slice(start * 3),
		"yaw_dd": yaw_dd.slice(start),
		"flags": flags.slice(start),
		"duration": float(sample_count() - start) * GameConst.SIM_DT,
	}


static func from_dict(d: Dictionary) -> EchoInstance:
	var e := EchoInstance.new()
	e.echo_id = str(d.get("echo_id", ""))
	e.owner_id = str(d.get("owner_id", ""))
	e.start_tick = int(d.get("start_tick", 0))
	e.pos_cm = d.get("pos_cm", PackedInt32Array())
	e.yaw_dd = d.get("yaw_dd", PackedInt32Array())
	e.flags = d.get("flags", PackedByteArray())
	return e


## Trajetória em metros, para EventBus.echo_spawned.
func path() -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in sample_count():
		out.append(position_at_step(i))
	return out
