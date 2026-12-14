class_name AiEnemyBase
extends RefCounted
## Base dos adversários do capítulo 05. Lógica pura: step(dt, alvos) -> eventos.
## A ficha vem de shared/data/enemies/<id>.json (AiEnemyData). Cada subclasse define
## _decide(): movimento, quando golpear e quando canalizar. Os golpes passam por AiStrike
## (aviso -> execução -> recuperação); a área do aviso é a área do acerto.
##
## ENTRADAS
##   step(dt, targets) -> Array[Dictionary]
##     targets: [{id, pos:Vector3, alive:bool, defense?:float, ally?:bool, ferido?:bool, menor?:bool}]
##     Jogadores e ecos são as entradas sem "ally". Aliados (outros adversários) têm "ally": true.
##   take_damage(dano_final:int) -> Array[Dictionary]   (o Combate calcula defesa e guarda)
##   heal(valor:int)                                     (aplicado pelo dono do aliado)
## EVENTOS: warning, warning_cleared, execute, hit (AiStrike), defeated {id, time},
##   channel_warning {id, kind, source, duration, start_time, ...extra}
##   channel_cleared {id, kind, reason: "interrupted"|"cancelled"|"invalid", time}
##   channel_done {id, kind, source, time}

enum State { APPROACH, STRIKING, CHANNELING, DEAD }

var id: String
var hp_max: int
var hp: int
var defense: float
var position: Vector3
var facing := Vector3.FORWARD
var state: State = State.APPROACH

var _def: Dictionary
var _rng := RandomNumberGenerator.new()
var _clock := 0.0
var _cooldown := 0.0
var _strike: AiStrike = null
var _strike_seq := 0
var _channel: Dictionary = {}


func _init(def_id: String, start_position: Vector3, seed_value: int) -> void:
	id = def_id
	_def = AiEnemyData.load_def(def_id)
	hp_max = int(_def.get("pv", 1))
	hp = hp_max
	defense = float(_def.get("defesa", 0.0))
	position = start_position
	_rng.seed = seed_value
	_cooldown = float(_def.get("espera_inicial", 0.0))


func is_dead() -> bool:
	return state == State.DEAD


func is_striking() -> bool:
	return state == State.STRIKING


func is_channeling() -> bool:
	return state == State.CHANNELING


func step(dt: float, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state == State.DEAD:
		return events
	_clock += dt
	if state == State.STRIKING:
		events.append_array(_strike.step(dt, _players(targets)))
		if _strike.is_done():
			_finish_strike()
		return events
	if state == State.CHANNELING:
		events.append_array(_tick_channel(dt, targets))
		return events
	_cooldown -= dt
	var player := AiGeometry.nearest_alive(_players(targets), position)
	if player.is_empty():
		return events
	events.append_array(_decide(dt, player, targets))
	return events


## Dano já com defesa e guarda (Combate). Interrompe canalização; morte cancela o que estiver pendente.
func take_damage(amount: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state == State.DEAD or amount <= 0:
		return events
	hp = maxi(hp - amount, 0)
	if hp > 0:
		events.append_array(_cancel_channel("interrupted"))
		return events
	events.append_array(_die())
	return events


func heal(amount: int) -> void:
	if state == State.DEAD or amount <= 0:
		return
	hp = mini(hp + amount, hp_max)


## Subclasses sobrescrevem. Decide movimento e golpes com o jogador mais próximo.
func _decide(_dt: float, _player: Dictionary, _targets: Array) -> Array[Dictionary]:
	push_error("AiEnemyBase: _decide não implementado em '%s'" % id)
	return []


## Canalização concluída (ex.: cura, reforço). Subclasses sobrescrevem.
func _channel_completed(_kind: String, _data: Dictionary, _targets: Array) -> Array[Dictionary]:
	return []


## Canalização ainda válida (ex.: o aliado segue vivo). Subclasses sobrescrevem.
func _channel_still_valid(_targets: Array) -> bool:
	return true


func _finish_strike() -> void:
	_strike = null
	state = State.APPROACH
	_cooldown = _next_wait()


## Anda pela frente atual até `stop_range`, sem girar (quem gira decide antes).
func _approach(dt: float, player_pos: Vector3, speed: float, stop_range: float) -> float:
	var to_player := AiGeometry.flat(player_pos - position)
	var dist := to_player.length()
	if dist > stop_range and to_player.dot(facing) > 0.0:
		position += facing * minf(speed * dt, dist - stop_range)
	return AiGeometry.flat(player_pos - position).length()


func _face(target_pos: Vector3) -> void:
	facing = AiGeometry.direction_to(position, target_pos, facing)


## Gira no máximo `rate` rad/s em direção ao alvo (plano XZ).
func _turn_toward(dt: float, target_pos: Vector3, rate: float) -> void:
	var want := AiGeometry.direction_to(position, target_pos, facing)
	var angle_now := atan2(facing.z, facing.x)
	var angle_want := atan2(want.z, want.x)
	var delta := wrapf(angle_want - angle_now, -PI, PI)
	var angle := angle_now + clampf(delta, -rate * dt, rate * dt)
	facing = Vector3(cos(angle), 0.0, sin(angle))


func _golpe(key: String) -> Dictionary:
	var golpes: Dictionary = _def.get("golpes", {})
	if not golpes.has(key):
		push_error("AiEnemyBase: golpe '%s' ausente na ficha de '%s'" % [key, id])
		return {}
	return golpes[key]


## Área do golpe `key` a partir de `origin` e `dir`. Formas: circulo, cone, linha.
func area_of(key: String, origin: Vector3, dir: Vector3) -> Dictionary:
	var g := _golpe(key)
	match str(g.get("forma", "")):
		"circulo":
			return AiGeometry.ring(origin, 0.0, float(g["raio"]))
		"cone":
			return AiGeometry.cone(origin, dir, float(g["raio"]), float(g["abertura_graus"]))
		"linha":
			return AiGeometry.rect(origin, dir, float(g["comprimento"]), float(g["largura"]))
	push_error("AiEnemyBase: forma inválida no golpe '%s' de '%s'" % [key, id])
	return {}


## Começa o golpe `key` (aviso já emitido). Devolve o evento de aviso.
func _start_strike(key: String, origin: Vector3, dir: Vector3 = Vector3.FORWARD) -> Dictionary:
	var g := _golpe(key)
	_strike_seq += 1
	var base_damage := float(g.get("dano", 0.0)) * float(g.get("coeficiente", 1.0))
	_strike = AiStrike.new("%s:%d" % [id, _strike_seq], "%s_%s" % [id, key], id,
		area_of(key, origin, dir), base_damage, float(g["aviso"]), float(g["recuperacao"]), _clock)
	state = State.STRIKING
	return _strike.warning_event()


## Começa uma canalização (aviso sem área de dano). `extra` entra no evento.
func _start_channel(kind: String, duration: float, extra: Dictionary = {}) -> Dictionary:
	_channel = {"kind": kind, "left": duration}
	_channel.merge(extra)
	state = State.CHANNELING
	var ev := {"type": "channel_warning", "id": id, "kind": kind, "source": id,
		"duration": duration, "start_time": _clock, "time": _clock}
	ev.merge(extra)
	return ev


func _next_wait() -> float:
	return float(_def.get("espera", 2.0)) + _rng.randf() * float(_def.get("espera_variacao", 0.0))


func _players(targets: Array) -> Array:
	return targets.filter(func(t: Dictionary) -> bool: return not bool(t.get("ally", false)))


## Aliados vivos (outros adversários) de `targets`.
func _allies(targets: Array) -> Array:
	return targets.filter(func(t: Dictionary) -> bool:
		return bool(t.get("ally", false)) and bool(t.get("alive", true)))


func _tick_channel(dt: float, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not _channel_still_valid(targets):
		return _cancel_channel("invalid")
	_channel["left"] = float(_channel["left"]) - dt
	if float(_channel["left"]) > 0.0:
		return events
	var kind := str(_channel["kind"])
	var data := _channel.duplicate()
	_clear_channel()
	events.append({"type": "channel_done", "id": id, "kind": kind, "source": id, "time": _clock})
	events.append_array(_channel_completed(kind, data, targets))
	return events


func _cancel_channel(reason: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state != State.CHANNELING:
		return events
	events.append({"type": "channel_cleared", "id": id, "kind": str(_channel["kind"]),
		"reason": reason, "time": _clock})
	_clear_channel()
	return events


func _clear_channel() -> void:
	_channel = {}
	state = State.APPROACH
	_cooldown = _next_wait()


func _die() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _strike != null:
		events.append_array(_strike.cancel())
		_strike = null
	events.append_array(_cancel_channel("cancelled"))
	state = State.DEAD
	events.append({"type": "defeated", "id": id, "time": _clock})
	return events
