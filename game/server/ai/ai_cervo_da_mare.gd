class_name AiCervoDaMare
extends RefCounted
## Cervo da Maré, guardião do Farol. Lógica pura: step(dt, alvos, ecos) -> eventos.
##
## ENTRADAS
##   _init(participantes_iniciais, seed, posição, centro_da_placa_lateral)
##   step(dt, targets, echo_positions) -> Array[Dictionary]
##     targets: [{id:String, pos:Vector3, alive:bool, defense?:float}]
##     echo_positions: [Vector3] dos ecos ativos (placa lateral é acionada por pessoa OU eco)
##   take_damage(dano_final:int, source_id) -> Array[Dictionary]  (Combate calcula com `defense`)
## SAÍDAS (eventos; ver também AiStrike): warning, warning_cleared, execute, hit, e
##   phase_changed {boss, from, to, hp, hp_max, time}
##   stunned       {boss, duration, cause:"plate", time}
##   calm_ready    {boss, time}   zero PV: para de atacar, de cabeça baixa, e espera o gesto final
##   liberation    {boss, antlers:"blue", head_lowered:true, bell_enabled:true, time}  só em release()
## Zero PV não libera: a libertação só acontece quando o gesto final (segurar E) é concluído (release()).
## PV fixados na criação (3600 x (1 + 0,65 x (n-1))); nada recalcula após abandono.
## Fases: 1 (PV > 65%), 2 (<= 65%), 3 (< 30%). Fase 2 mantém o ciclo da fase 1 e
## acrescenta o anel a cada 15 s (o anel tem prioridade quando o Cervo fica livre).

## CALMING: zero PV, parado e de cabeça baixa, esperando o gesto final. DEFEATED: libertado.
enum State { IDLE, STRIKING, STUNNED, DEFEATED, CALMING }

const BOSS_ID := "cervo_da_mare"
const DISPLAY_NAME := "Cervo da Maré"
const BASE_HP := 3600
const HP_SCALE_PER_EXTRA := 0.65
const DEFENSE := 20.0
const PHASE2_PERCENT := 65       # fase 2 quando PV <= 65%
const PHASE3_PERCENT := 30       # fase 3 quando PV < 30%

const KIND_CHARGE := "cervo_investida"
const KIND_GORE := "cervo_chifrada"
const KIND_RING := "cervo_anel"

const CHARGE_LENGTH := 12.0
const CHARGE_WIDTH := 3.0
const CHARGE_WINDUP := 1.2
const CHARGE_DAMAGE := 65.0
const CHARGE_RECOVERY := 2.0
const CHARGES_IN_PHASE3 := 2

const GORE_RADIUS := 5.0
const GORE_ANGLE_DEG := 90.0
const GORE_WINDUP := 0.9
const GORE_DAMAGE := 45.0
const GORE_RECOVERY := 1.0

const RING_INTERVAL := 15.0
const RING_WINDUP := 1.5
const RING_DAMAGE := 55.0
const RING_INNER_RADIUS := 3.0   # centro seguro
const RING_OUTER_RADIUS := 10.0
const RING_RECOVERY := 1.0
const STUN_TIME := 3.0

const MOVE_SPEED := 4.0
const APPROACH_STOP_RANGE := 2.5
const IDLE_GAP := 1.0
const IDLE_GAP_JITTER := 0.4

var id: String = BOSS_ID
var hp_max: int
var hp: int
var defense: float = DEFENSE
var phase := 1
var state: State = State.IDLE
var position: Vector3
var facing := Vector3.FORWARD
var plate_center: Vector3
var bell_enabled := false
var antlers_color := "orange"

var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _strike: AiStrike = null
var _strike_seq := 0
var _execution_handled := false
var _pattern_index := 0
var _combo_left := 0
var _ring_timer := 0.0
var _gap_left := IDLE_GAP
var _stun_left := 0.0
var _plate_armed := false
var _plate_occupied := false


func _init(participants: int, seed_value: int, start_position: Vector3, p_plate_center: Vector3) -> void:
	hp_max = hp_for_participants(participants)
	hp = hp_max
	_rng.seed = seed_value
	position = start_position
	plate_center = p_plate_center


static func hp_for_participants(participants: int) -> int:
	var n := clampi(participants, 1, GameConst.MAX_PLAYERS)
	return int(round(BASE_HP * (1.0 + HP_SCALE_PER_EXTRA * float(n - 1))))


## Resumo para boss_state_changed / HUD.
func snapshot() -> Dictionary:
	return {"boss_id": id, "display_name": DISPLAY_NAME, "hp": hp, "hp_max": hp_max,
		"phase": phase, "state": State.keys()[state].to_lower(), "position": position,
		"facing": facing, "bell_enabled": bell_enabled, "antlers": antlers_color}


## Libertado: só depois do gesto final (release()).
func is_defeated() -> bool:
	return state == State.DEFEATED


## Zero PV, à espera do gesto final: parado, sem golpes e sem dano.
func is_calming() -> bool:
	return state == State.CALMING


func step(dt: float, targets: Array, echo_positions: Array = []) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _out_of_fight():
		return events
	_clock += dt
	_plate_occupied = _is_plate_occupied(targets, echo_positions)
	if phase == 2:
		_ring_timer -= dt
	match state:
		State.STUNNED:
			_step_stunned(dt)
		State.STRIKING:
			_step_striking(dt, targets, events)
		State.IDLE:
			_step_idle(dt, targets, events)
	return events


## Dano final já calculado pelo Combate (GameConst.damage com `defense`).
func take_damage(amount: int, _source_id: String = "") -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _out_of_fight() or amount <= 0:
		return events
	hp = maxi(hp - amount, 0)
	if hp == 0:
		events.append_array(_defeat())
		return events
	var new_phase := _phase_for_hp()
	if new_phase > phase:
		events.append(_enter_phase(new_phase))
	return events


# --- fases ---

func _phase_for_hp() -> int:
	if hp * 100 < hp_max * PHASE3_PERCENT:
		return 3
	if hp * 100 <= hp_max * PHASE2_PERCENT:
		return 2
	return 1


func _enter_phase(new_phase: int) -> Dictionary:
	var event := {"type": "phase_changed", "boss": id, "from": phase, "to": new_phase,
		"hp": hp, "hp_max": hp_max, "time": _clock}
	phase = new_phase
	if new_phase == 2:
		_ring_timer = RING_INTERVAL
	return event


## Zero PV: o golpe em curso é cancelado e a IA fica parada, à espera do gesto final.
func _defeat() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _strike != null:
		events.append_array(_strike.cancel())
		_strike = null
	_combo_left = 0
	state = State.CALMING
	events.append({"type": "calm_ready", "boss": id, "time": _clock})
	return events


## Gesto final concluído (E segurado): a máscara cai, as galhadas voltam ao azul e o sino responde.
func release() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state != State.CALMING:
		return events
	state = State.DEFEATED
	bell_enabled = true
	antlers_color = "blue"
	events.append({"type": "liberation", "boss": id, "antlers": "blue", "head_lowered": true,
		"bell_enabled": true, "time": _clock})
	return events


## Sem golpes, sem movimento e sem dano: libertado ou à espera do gesto final.
func _out_of_fight() -> bool:
	return state == State.DEFEATED or state == State.CALMING


# --- estados ---

func _step_stunned(dt: float) -> void:
	_stun_left -= dt
	if _stun_left <= 0.0:
		_go_idle()


func _step_idle(dt: float, targets: Array, events: Array[Dictionary]) -> void:
	var target := AiGeometry.nearest_alive(targets, position)
	if target.is_empty():
		return
	_approach(dt, target)
	_gap_left -= dt
	if _gap_left > 0.0:
		return
	events.append_array(_begin_next(target))


func _step_striking(dt: float, targets: Array, events: Array[Dictionary]) -> void:
	if _strike.kind == KIND_RING and _strike.phase == AiStrike.Phase.WINDUP and _check_plate_interrupt(events):
		return
	events.append_array(_strike.step(dt, targets))
	if _strike.outcome == AiStrike.Outcome.EXECUTED and not _execution_handled:
		_execution_handled = true
		_move_after_execution()
	if not _strike.is_done():
		return
	_strike = null
	_after_strike(targets, events)


func _after_strike(targets: Array, events: Array[Dictionary]) -> void:
	if _combo_left > 0:
		var target := AiGeometry.nearest_alive(targets, position)
		if not target.is_empty():
			_combo_left -= 1
			events.append_array(_begin_charge(target))
			return
		_combo_left = 0
	_go_idle()


func _go_idle() -> void:
	state = State.IDLE
	_gap_left = IDLE_GAP + _rng.randf() * IDLE_GAP_JITTER


func _approach(dt: float, target: Dictionary) -> void:
	var dist := AiGeometry.flat(target["pos"] - position).length()
	facing = AiGeometry.direction_to(position, target["pos"], facing)
	if dist > APPROACH_STOP_RANGE:
		position += facing * minf(MOVE_SPEED * dt, dist - APPROACH_STOP_RANGE)


# --- escolha e início de golpes ---

func _begin_next(target: Dictionary) -> Array[Dictionary]:
	if phase == 2 and _ring_timer <= 0.0:
		return _begin_ring()
	if phase == 3:
		_combo_left = CHARGES_IN_PHASE3 - 1
		return _begin_charge(target)
	_pattern_index += 1
	if _pattern_index % 2 == 1:
		return _begin_charge(target)
	return _begin_gore(target)


func _begin_charge(target: Dictionary) -> Array[Dictionary]:
	facing = AiGeometry.direction_to(position, target["pos"], facing)
	var area := AiGeometry.rect(position, facing, CHARGE_LENGTH, CHARGE_WIDTH)
	# Na fase 3 a primeira corrida não recupera: a segunda é anunciada em seguida.
	var recovery := CHARGE_RECOVERY if _combo_left == 0 else 0.0
	return _start(KIND_CHARGE, area, CHARGE_DAMAGE, CHARGE_WINDUP, recovery)


func _begin_gore(target: Dictionary) -> Array[Dictionary]:
	facing = AiGeometry.direction_to(position, target["pos"], facing)
	var area := AiGeometry.cone(position, facing, GORE_RADIUS, GORE_ANGLE_DEG)
	return _start(KIND_GORE, area, GORE_DAMAGE, GORE_WINDUP, GORE_RECOVERY)


func _begin_ring() -> Array[Dictionary]:
	_ring_timer = RING_INTERVAL
	_plate_armed = not _plate_occupied
	var area := AiGeometry.ring(position, RING_INNER_RADIUS, RING_OUTER_RADIUS, true)
	return _start(KIND_RING, area, RING_DAMAGE, RING_WINDUP, RING_RECOVERY)


func _start(kind: String, area: Dictionary, damage: float, windup: float, recovery: float) -> Array[Dictionary]:
	_strike_seq += 1
	_strike = AiStrike.new("%s:%d" % [id, _strike_seq], kind, id, area, damage, windup, recovery, _clock)
	_execution_handled = false
	state = State.STRIKING
	var events: Array[Dictionary] = [_strike.warning_event()]
	return events


## A investida termina no fim da faixa.
func _move_after_execution() -> void:
	if _strike.kind != KIND_CHARGE:
		return
	position = _strike.area["origin"] + _strike.area["dir"] * float(_strike.area["length"])


# --- placa lateral ---

func _is_plate_occupied(targets: Array, echo_positions: Array) -> bool:
	for t in targets:
		if bool(t.get("alive", true)) and _on_plate(t["pos"]):
			return true
	for p in echo_positions:
		if _on_plate(p):
			return true
	return false


func _on_plate(point: Vector3) -> bool:
	var half := GameConst.PLATE_SIZE * 0.5
	return absf(point.x - plate_center.x) <= half and absf(point.z - plate_center.z) <= half


## Gatilho por borda: quem já estava na placa ao anunciar o anel precisa sair e voltar.
## Devolve true se interrompeu.
func _check_plate_interrupt(events: Array[Dictionary]) -> bool:
	if not _plate_occupied:
		_plate_armed = true
		return false
	if not _plate_armed:
		return false
	events.append_array(_strike.interrupt())
	_strike = null
	state = State.STUNNED
	_stun_left = STUN_TIME
	events.append({"type": "stunned", "boss": id, "duration": STUN_TIME, "cause": "plate",
		"time": _clock})
	return true
