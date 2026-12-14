class_name CharacterSim
extends RefCounted
## Simulação determinística de um personagem. Usada pelo servidor (autoridade) e pela
## previsão do cliente (mesmo código, mesmos comandos → mesma posição).
## Cada comando consome exatamente um passo de GameConst.SIM_DT. Não lê relógio nem rede.
## Colisão: cápsula de raio CAPSULE_RADIUS contra os limites da sala e contra caixas no piso (xz).

var position := Vector3.ZERO
var yaw := 0.0                  # rad; direção de frente = (sin yaw, 0, cos yaw)
var hp := GameConst.BASE_HP
var mana := GameConst.BASE_MANA
var stamina := GameConst.BASE_STAMINA
var guarding := false
var dodge_time_left := 0.0
var dodge_dir := Vector2.ZERO   # xz
var iframes_left := 0.0
var stamina_rest := 0.0         # s desde o último gasto de vigor
var bounds := Rect2(
	-GameConst.PROOF_ROOM_SIZE * 0.5,
	GameConst.PROOF_ROOM_SIZE
)                               # xz, limites da sala
var obstacles: Array[Rect2] = []  # xz, caixas do cenário que a cápsula não atravessa


## Aplica um comando (um passo de SIM_DT). Ordem fixa: regen, guarda, esquiva, movimento.
func apply_command(cmd: Dictionary) -> void:
	var dt := GameConst.SIM_DT
	_regen(dt)
	var intent: String = cmd.get("intent", "")
	var dir: Vector2 = cmd.get("dir", Vector2.ZERO)
	if dir.length() > 1.0:
		dir = dir.normalized()
	_update_guard(intent, dt)
	if intent == "dodge":
		_try_start_dodge(dir)
	var velocity := _current_velocity(dir, cmd.get("aim", Vector3.ZERO))
	_tick_dodge(dt)
	_move(velocity * dt)
	_face(dir, cmd.get("aim", Vector3.ZERO), velocity)


## Velocidade do passo: esquiva tem prioridade sobre o andar normal.
func _current_velocity(dir: Vector2, _aim: Vector3) -> Vector3:
	if dodge_time_left > 0.0:
		var speed := GameConst.DODGE_DISTANCE / GameConst.DODGE_TIME
		return Vector3(dodge_dir.x, 0.0, dodge_dir.y) * speed
	return Vector3(dir.x, 0.0, dir.y) * GameConst.MOVE_SPEED


func _face(dir: Vector2, aim: Vector3, velocity: Vector3) -> void:
	# A guarda acompanha a mira ao recuar ou andar de lado.
	if guarding and dodge_time_left <= 0.0:
		var alvo := Vector2(aim.x - position.x, aim.z - position.z)
		if alvo.length_squared() > 0.01:
			yaw = atan2(alvo.x, alvo.y)
		return
	if dodge_time_left > 0.0 or dir.length() > 0.01:
		var v := Vector2(velocity.x, velocity.z)
		if v.length() > 0.01:
			yaw = atan2(v.x, v.y)
		return
	var to_aim := Vector2(aim.x - position.x, aim.z - position.z)
	if to_aim.length() > 0.05:
		yaw = atan2(to_aim.x, to_aim.y)


func _regen(dt: float) -> void:
	mana = minf(mana + GameConst.MANA_REGEN * dt, GameConst.BASE_MANA)
	stamina_rest += dt
	if stamina_rest >= GameConst.STAMINA_REGEN_DELAY and not guarding:
		stamina = minf(stamina + GameConst.STAMINA_REGEN * dt, GameConst.BASE_STAMINA)


func _update_guard(intent: String, dt: float) -> void:
	guarding = false
	if intent != "guard" or stamina <= 0.0 or dodge_time_left > 0.0:
		return
	guarding = true
	stamina = maxf(stamina - GameConst.GUARD_COST_PER_SEC * dt, 0.0)
	stamina_rest = 0.0


func _try_start_dodge(dir: Vector2) -> void:
	if dodge_time_left > 0.0 or stamina < GameConst.DODGE_COST:
		return
	stamina -= GameConst.DODGE_COST
	stamina_rest = 0.0
	dodge_time_left = GameConst.DODGE_TIME
	iframes_left = GameConst.DODGE_IFRAMES
	if dir.length() > 0.01:
		dodge_dir = dir.normalized()
	else:
		dodge_dir = Vector2(sin(yaw), cos(yaw))


func _tick_dodge(dt: float) -> void:
	if dodge_time_left > 0.0:
		dodge_time_left = 0.0 if dodge_time_left <= dt + 0.00001 else dodge_time_left - dt
	if iframes_left > 0.0:
		iframes_left = maxf(iframes_left - dt, 0.0)


## Move em dois eixos separados para deslizar pelas paredes.
func _move(delta: Vector3) -> void:
	position.x += delta.x
	_resolve_planar()
	position.z += delta.z
	_resolve_planar()


func _resolve_planar() -> void:
	var r := GameConst.CAPSULE_RADIUS
	var inner := bounds.grow(-r)
	position.x = clampf(position.x, inner.position.x, inner.end.x)
	position.z = clampf(position.z, inner.position.y, inner.end.y)
	for box in obstacles:
		_push_out_of(box.grow(r))


func _push_out_of(box: Rect2) -> void:
	if not box.has_point(Vector2(position.x, position.z)):
		return
	var left := position.x - box.position.x
	var right := box.end.x - position.x
	var up := position.z - box.position.y
	var down := box.end.y - position.z
	var least := minf(minf(left, right), minf(up, down))
	if least == left:
		position.x = box.position.x
	elif least == right:
		position.x = box.end.x
	elif least == up:
		position.z = box.position.y
	else:
		position.z = box.end.y


## Estado que vai no pacote de confirmação. Tudo que afeta a próxima previsão precisa estar aqui.
func to_dict() -> Dictionary:
	return {
		"pos": position,
		"yaw": yaw,
		"hp": hp,
		"mana": mana,
		"stamina": stamina,
		"stamina_rest": stamina_rest,
		"guarding": guarding,
		"dodge_time_left": dodge_time_left,
		"dodge_dir": dodge_dir,
		"iframes_left": iframes_left,
	}


func load_dict(state: Dictionary) -> void:
	position = state.get("pos", position)
	yaw = state.get("yaw", yaw)
	hp = state.get("hp", hp)
	mana = state.get("mana", mana)
	stamina = state.get("stamina", stamina)
	stamina_rest = state.get("stamina_rest", stamina_rest)
	guarding = state.get("guarding", guarding)
	dodge_time_left = state.get("dodge_time_left", dodge_time_left)
	dodge_dir = state.get("dodge_dir", dodge_dir)
	iframes_left = state.get("iframes_left", iframes_left)
