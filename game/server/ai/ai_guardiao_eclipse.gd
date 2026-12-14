class_name AiGuardiaoDoEclipse
extends AiEnemyBase
## Guardião do Eclipse (capítulo 13): chefe da Torre do Horizonte. Lógica pura: step(dt, alvos) -> eventos.
## Ficha em shared/data/enemies/guardiao_eclipse.json. Proposta do roteiro (capítulo 14).
##
## FASES (pela vida, na ordem que o jogo mostra):
##   1 Espelho (100–60%): repete o último avanço do jogador 1,5 s depois, como linha de 8 × 2 m
##     no ponto onde o avanço começou; chifre de sombra (cone de 90°, aviso de 1 s).
##   2 Três placas (60–25%): mantém a fase 1 e acrescenta o anel a cada 15 s. Interromper o anel
##     exige as duas placas ocupadas ao mesmo tempo (uma por pessoa ou eco).
##   3 Sineiros (25–0%): chama dois Sineiros Vazios a cada 20 s (evento summon; quem cria é o cenário
##     ou o servidor) e alterna chifre com avanço duplo: duas investidas em sequência, faixa de 2,5 m.
##
## ENTRADAS
##   _init(posição, semente, [placa_a, placa_b], participantes)
##   step(dt, targets): targets como em AiEnemyBase. Campos opcionais por alvo:
##     "eco": true     (eco; não dispara espelho por avanço e conta para a placa)
##     "tecnica": Vector3 (direção de uma técnica lançada neste passo; o espelho repete a técnica)
## SAÍDAS: os de AiEnemyBase (warning, execute, hit, warning_cleared, defeated) mais
##   phase_changed {boss, from, to, hp, hp_max, time}
##   summon        {boss, kind, count, positions:[Vector3], time}

const DEF_ID := "guardiao_eclipse"
const BOSS_ID := DEF_ID
const DISPLAY_NAME := "Guardião do Eclipse"
const BASE_HP := 4800
const HP_SCALE_PER_EXTRA := 0.65
const MIRROR_KEY := "espelho"
const CHIFRE_KEY := "chifre"
const AVANCO_KEY := "avanco"
const RING_KEY := "anel"

var plates: Array[Vector3] = []
var phase := 1
var _ring_timer := 0.0
var _summon_timer := 0.0
var _ring_armed := false
var _mirror: Dictionary = {}
var _history: Dictionary = {}
var _track_clock := 0.0
var _aim := Vector3.ZERO
var _lunges_left := 0
var _pattern_index := 0
var _queued: Array[Dictionary] = []


func _init(start_position: Vector3, seed_value: int, plate_positions: Array = [], participants: int = 1) -> void:
	super._init(DEF_ID, start_position, seed_value)
	hp_max = hp_for_participants(participants)
	hp = hp_max
	_set_plates(plate_positions, start_position)


static func hp_for_participants(participants: int) -> int:
	var n := clampi(participants, 1, GameConst.MAX_PLAYERS)
	return int(round(BASE_HP * (1.0 + HP_SCALE_PER_EXTRA * float(n - 1))))


func step(dt: float, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state == State.DEAD:
		return events
	_track_targets(dt, targets)
	_check_ring_interrupt(targets, events)
	events.append_array(super.step(dt, targets))
	events.append_array(_queued)
	_queued.clear()
	_tick_phase_timers(dt, events)
	return events


## Dano já com defesa (Combate). Entra nas fases seguintes ao cruzar o limiar.
func take_damage(amount: int) -> Array[Dictionary]:
	var events := super.take_damage(amount)
	if state == State.DEAD:
		return events
	var target_phase := _phase_for_hp()
	while phase < target_phase:
		events.append(_enter_phase(phase + 1))
	return events


func _set_plates(plate_positions: Array, start_position: Vector3) -> void:
	if plate_positions.size() == 2:
		plates.assign(plate_positions)
		return
	plates.assign([start_position + Vector3(-5.0, 0.0, 3.0), start_position + Vector3(5.0, 0.0, 3.0)])


# --- fases ---

func _phase_for_hp() -> int:
	var fases: Dictionary = _def["fases"]
	if hp * 100 <= hp_max * int(fases["sineiros_abaixo_pct"]):
		return 3
	if hp * 100 <= hp_max * int(fases["placas_abaixo_pct"]):
		return 2
	return 1


func _enter_phase(new_phase: int) -> Dictionary:
	var event := {"type": "phase_changed", "boss": id, "from": phase, "to": new_phase,
		"hp": hp, "hp_max": hp_max, "time": _clock}
	phase = new_phase
	if new_phase == 2:
		_ring_timer = float(_def["anel"]["intervalo"])
	if new_phase == 3:
		_summon_timer = float(_def["sineiros"]["intervalo"])
	return event


func _tick_phase_timers(dt: float, events: Array[Dictionary]) -> void:
	if phase >= 2:
		_ring_timer -= dt
	if phase < 3:
		return
	_summon_timer -= dt
	if _summon_timer <= 0.0:
		_summon_timer = float(_def["sineiros"]["intervalo"])
		events.append(_summon_event())


func _summon_event() -> Dictionary:
	var sineiros: Dictionary = _def["sineiros"]
	var count := int(sineiros["quantidade"])
	var radius := float(sineiros["afastamento"])
	var positions: Array[Vector3] = []
	for i in count:
		var angle := TAU * float(i) / float(count)
		positions.append(position + Vector3(cos(angle), 0.0, sin(angle)) * radius)
	return {"type": "summon", "boss": id, "kind": str(sineiros["ficha"]), "count": count,
		"positions": positions, "time": _clock}


# --- espelho: avanços e técnicas do jogador ---

## Registra avanços e técnicas. Espelho pendente é o último. Eco não conta.
func _track_targets(dt: float, targets: Array) -> void:
	_track_clock += dt
	for t in _players(targets):
		if bool(t.get("eco", false)):
			continue
		var pid := str(t["id"])
		var pos: Vector3 = t["pos"]
		_track_technique(t, pos)
		_track_advance(pid, pos)


## Avanço = deslocamento de pelo menos `avanco_distancia` dentro de uma janela de `avanco_janela` s.
## Um passo isolado não conta: a previsão local pode dar um ajuste de posição de uma vez só.
## Origem do espelho = onde a janela começou (onde o avanço começou).
func _track_advance(pid: String, pos: Vector3) -> void:
	var window := float(_def["espelho"]["avanco_janela"])
	var distance := float(_def["espelho"]["avanco_distancia"])
	var samples: Array = _history.get(pid, [])
	samples.append([_track_clock, pos])
	while samples.size() > 1 and float(samples[0][0]) < _track_clock - window:
		samples.pop_front()
	var first: Vector3 = samples[0][1]
	var moved := AiGeometry.flat(pos - first)
	if samples.size() >= 2 and moved.length() >= distance:
		_mirror = {"origin": first, "dir": moved.normalized()}
		samples = [samples[samples.size() - 1]]
	_history[pid] = samples


func _track_technique(target: Dictionary, pos: Vector3) -> void:
	var tecnica: Vector3 = target.get("tecnica", Vector3.ZERO)
	var dir := AiGeometry.flat(tecnica)
	if dir.length() > 0.0:
		_mirror = {"origin": pos, "dir": dir.normalized()}


# --- decisão ---

func _decide(dt: float, player: Dictionary, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var player_pos: Vector3 = player["pos"]
	_aim = player_pos
	_face(player_pos)
	if not _mirror.is_empty():
		events.append(_start_mirror())
		return events
	if phase >= 2 and _ring_timer <= 0.0:
		events.append(_begin_ring(targets))
		return events
	var dist := _approach(dt, player_pos, float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist > float(_def["alcance_gatilho"]) or _cooldown > 0.0:
		return events
	events.append(_next_attack())
	return events


func _next_attack() -> Dictionary:
	var lunge := phase == 3 and _pattern_index % 2 == 1
	_pattern_index += 1
	if lunge:
		_lunges_left = int(_def["sineiros"]["avanco_duplo"]) - 1
		return _lunge_warning()
	return _start_strike(CHIFRE_KEY, position, facing)


func _start_mirror() -> Dictionary:
	var mirror := _mirror
	_mirror = {}
	return _start_strike(MIRROR_KEY, mirror["origin"], mirror["dir"])


func _lunge_warning() -> Dictionary:
	var dir := AiGeometry.direction_to(position, _aim, facing)
	return _start_strike(AVANCO_KEY, position, dir)


## Investidas do avanço duplo: a segunda começa logo depois da primeira (sem recuperação entre elas).
func _finish_strike() -> void:
	if _lunges_left > 0:
		_lunges_left -= 1
		_queued.append(_lunge_warning())
		return
	super._finish_strike()


# --- anel e placas ---

func _ring_kind() -> String:
	return "%s_%s" % [id, RING_KEY]


func _begin_ring(targets: Array) -> Dictionary:
	var anel: Dictionary = _def[RING_KEY]
	_strike_seq += 1
	var area := AiGeometry.ring(position, float(anel["raio_interno"]), float(anel["raio_externo"]), true)
	_strike = AiStrike.new("%s:%d" % [id, _strike_seq], _ring_kind(), id, area,
		float(anel["dano"]) * float(anel["coeficiente"]), float(anel["aviso"]),
		float(anel["recuperacao"]), _clock)
	_ring_armed = not _both_plates_occupied(targets)
	_ring_timer = float(anel["intervalo"])
	state = State.STRIKING
	return _strike.warning_event()


## Só interrompe anel que ainda não executou. Gatilho por borda: as duas placas precisam ser
## ocupadas depois do aviso (quem já estava em cima quando o anel começou sai e volta).
func _check_ring_interrupt(targets: Array, events: Array[Dictionary]) -> void:
	if state != State.STRIKING or _strike == null or _strike.kind != _ring_kind():
		return
	if not _strike.has_pending_damage():
		return
	if not _both_plates_occupied(targets):
		_ring_armed = true
		return
	if not _ring_armed:
		return
	events.append_array(_strike.interrupt())
	_strike = null
	state = State.APPROACH
	_cooldown = _next_wait()


func _both_plates_occupied(targets: Array) -> bool:
	if plates.size() < 2:
		return false
	return _plate_occupied(plates[0], targets) and _plate_occupied(plates[1], targets)


## Eco não é alvo de golpe, mas ocupa a placa (a placa dupla conta uma pessoa e o eco).
func _players(targets: Array) -> Array:
	return super._players(targets).filter(func(t: Dictionary) -> bool: return not bool(t.get("eco", false)))


func _plate_occupied(plate: Vector3, targets: Array) -> bool:
	var half := GameConst.PLATE_SIZE * 0.5
	for t in targets:
		if bool(t.get("ally", false)) or not bool(t.get("alive", true)):
			continue
		var p: Vector3 = t["pos"]
		if absf(p.x - plate.x) <= half and absf(p.z - plate.z) <= half:
			return true
	return false
