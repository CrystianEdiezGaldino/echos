class_name CharacterSim
extends RefCounted
## Simulação determinística de um personagem. Usada pelo servidor (autoridade) e pela
## previsão do cliente (mesmo código, mesmos comandos → mesma posição).
## Cada comando consome exatamente um passo de GameConst.SIM_DT. Não lê relógio nem rede.
## Colisão: cápsula de raio CAPSULE_RADIUS contra os limites da sala e contra caixas no piso (xz).
##
## Movimento de combate (04-Combate, "Movimento de combate"), um por comando (intenção):
##   "dodge"  rolamento: DODGE_DISTANCE em DODGE_TIME, invulnerável DODGE_IFRAMES, DODGE_COST de vigor
##   "dash"   arrancada: DASH_DISTANCE em DASH_TIME, sem invulnerabilidade, gasta uma de DASH_CHARGES
##   "jump"   pulo: altura em `height` (a posição continua no piso), JUMP_HEIGHT e JUMP_GRAVITY
##   "attack" golpe do básico: espelha a corrente do CombatantState (o servidor do combate decide o
##            dano); aqui só vira para a mira, dá o passo curto à frente e anda mais devagar no golpe.
## `started` e `denied` dizem o que este passo começou ou recusou (só para a apresentação; não vão no estado).

const EPS := 0.00001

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

# Pulo: altura acima do piso. position.y fica no piso para quem lê a posição (placas, eco, combate).
var height := 0.0
var vertical_speed := 0.0
# Dash
var dash_time_left := 0.0
var dash_dir := Vector2.ZERO
var dash_charges: int = GameConst.DASH_CHARGES
var dash_recharge := 0.0        # s até a próxima carga voltar (0 = cargas cheias)
# Básico (espelho do CombatantState: basic_lock, basic_index, basic_chain_left)
var basic_lock := 0.0
var basic_index := 0
var basic_chain_left := 0.0
var swing_left := 0.0           # s de golpe visível
var swing_index := -1           # golpe atual da corrente (0, 1, 2); -1 = nenhum ainda
var lunge_left := 0.0
var lunge_dir := Vector2.ZERO
var lunge_speed := 0.0

var started := ""               # ação que começou neste passo: dodge, dash, jump, attack
var denied := ""                # ação recusada neste passo: "dodge:vigor", "dash:cargas", "jump:ar"...
var landed := false             # tocou o piso neste passo

# --- Combos por afinidade (bloco próprio; ver combo_set.gd). Sem combo, vale o básico antigo. ---
var combo: ComboSet = null      # golpes da afinidade (set_affinity); null = corrente antiga
var counter_pending := false    # esquivou de fato: o contra-golpe abre quando o rolamento acabar
var counter_left := 0.0         # s em que o próximo golpe ainda é contra-golpe
var dash_follow_left := 0.0     # s em que o próximo golpe ainda é o de dash
var technique_bonus := false    # uma técnica saiu dentro da janela do combo: próximo golpe leva o bônus
var attack_kind := ""           # tipo do golpe que saiu neste passo: basic, air, dash, counter ("" = nenhum)
var attack_move: ComboMove = null   # golpe que saiu neste passo (válido quando started == "attack")
var attack_bonus := false       # o golpe deste passo leva o bônus de técnica


## Velocidade inicial do pulo para chegar a JUMP_HEIGHT com JUMP_GRAVITY.
static func jump_speed() -> float:
	return sqrt(2.0 * GameConst.JUMP_GRAVITY * GameConst.JUMP_HEIGHT)


## Tempo total no ar de um pulo no piso.
static func jump_airtime() -> float:
	return 2.0 * jump_speed() / GameConst.JUMP_GRAVITY


func is_airborne() -> bool:
	return height > 0.0 or vertical_speed > 0.0


## Reinício de sala (CombatantState.restore_full): corrente do básico, golpe, dash e pulo do começo.
## Quem reinicia o combate chama junto, senão a previsão do golpe diverge do servidor.
func reset_combat() -> void:
	basic_lock = 0.0
	basic_index = 0
	basic_chain_left = 0.0
	swing_left = 0.0
	swing_index = -1
	lunge_left = 0.0
	dash_time_left = 0.0
	dash_charges = GameConst.DASH_CHARGES
	dash_recharge = 0.0
	dodge_time_left = 0.0
	iframes_left = 0.0
	height = 0.0
	vertical_speed = 0.0
	_combo_reset()


## Aplica um comando (um passo de SIM_DT). Ordem fixa: regen e relógios, guarda, ação, movimento,
## altura e orientação.
func apply_command(cmd: Dictionary) -> void:
	var dt := GameConst.SIM_DT
	started = ""
	denied = ""
	landed = false
	_combo_begin_step()
	_regen(dt)
	_tick_timers(dt)
	var intent: String = cmd.get("intent", "")
	var dir: Vector2 = cmd.get("dir", Vector2.ZERO)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var aim: Vector3 = cmd.get("aim", Vector3.ZERO)
	_update_guard(intent, dt)
	_start_action(intent, dir, aim)
	var velocity := _current_velocity(dir, aim)
	var dash_before := dash_time_left
	var dodge_before := dodge_time_left
	_tick_dodge(dt)
	_tick_dash(dt)
	_tick_combo(dt, dash_before, dodge_before)
	_tick_lunge(dt)
	_move(velocity * dt)
	_step_vertical(dt)
	_face(dir, aim, velocity)


func _start_action(intent: String, dir: Vector2, aim: Vector3) -> void:
	match intent:
		"dodge":
			_try_start_dodge(dir)
		"dash":
			_try_dash(dir)
		"jump":
			_try_jump()
		"attack":
			if combo != null:
				_try_combo_attack(aim)
			else:
				_try_attack(aim)


## Velocidade do passo: rolamento, depois dash, depois andar (mais lento no golpe, com o passo à frente).
func _current_velocity(dir: Vector2, _aim: Vector3) -> Vector3:
	if dodge_time_left > 0.0:
		var speed := GameConst.DODGE_DISTANCE / GameConst.DODGE_TIME
		return Vector3(dodge_dir.x, 0.0, dodge_dir.y) * speed
	if dash_time_left > 0.0:
		var dash_speed := GameConst.DASH_DISTANCE / GameConst.DASH_TIME
		return Vector3(dash_dir.x, 0.0, dash_dir.y) * dash_speed
	var walk := Vector3(dir.x, 0.0, dir.y) * GameConst.MOVE_SPEED
	if swing_left > 0.0:
		walk *= GameConst.BASIC_SWING_MOVE_FACTOR
	if lunge_left > 0.0:
		walk += Vector3(lunge_dir.x, 0.0, lunge_dir.y) * lunge_speed
	return walk


func _face(dir: Vector2, aim: Vector3, velocity: Vector3) -> void:
	# A guarda e o golpe acompanham a mira ao recuar ou andar de lado.
	if (guarding or swing_left > 0.0) and dodge_time_left <= 0.0 and dash_time_left <= 0.0:
		_face_point(aim)
		return
	if dodge_time_left > 0.0 or dash_time_left > 0.0 or dir.length() > 0.01:
		var v := Vector2(velocity.x, velocity.z)
		if v.length() > 0.01:
			yaw = atan2(v.x, v.y)
		return
	var to_aim := Vector2(aim.x - position.x, aim.z - position.z)
	if to_aim.length() > 0.05:
		yaw = atan2(to_aim.x, to_aim.y)


func _face_point(aim: Vector3) -> void:
	var alvo := Vector2(aim.x - position.x, aim.z - position.z)
	if alvo.length_squared() > 0.01:
		yaw = atan2(alvo.x, alvo.y)


func _regen(dt: float) -> void:
	mana = minf(mana + GameConst.MANA_REGEN * dt, GameConst.BASE_MANA)
	stamina_rest += dt
	if stamina_rest >= GameConst.STAMINA_REGEN_DELAY and not guarding:
		stamina = minf(stamina + GameConst.STAMINA_REGEN * dt, GameConst.BASE_STAMINA)


## Relógios que o CombatantState avança no passo anterior (mesma conta, para a previsão não divergir).
func _tick_timers(dt: float) -> void:
	basic_lock = maxf(0.0, basic_lock - dt)
	if basic_chain_left > 0.0:
		basic_chain_left -= dt
		if basic_chain_left <= 0.0:
			basic_index = 0
	swing_left = maxf(0.0, swing_left - dt)
	if dash_charges < GameConst.DASH_CHARGES:
		dash_recharge -= dt
		if dash_recharge <= EPS:
			dash_charges += 1
			dash_recharge = GameConst.DASH_RECHARGE if dash_charges < GameConst.DASH_CHARGES else 0.0


func _update_guard(intent: String, dt: float) -> void:
	guarding = false
	if intent != "guard" or stamina <= 0.0 or dodge_time_left > 0.0 or dash_time_left > 0.0 or is_airborne():
		return
	guarding = true
	stamina = maxf(stamina - GameConst.GUARD_COST_PER_SEC * dt, 0.0)
	stamina_rest = 0.0


## Rolamento. Vale também no ar (o combate do servidor não sabe do pulo: recusar aqui faria divergir).
## Corta o dash e o golpe, como a esquiva corta a recuperação do básico no CombatantState.
func _try_start_dodge(dir: Vector2) -> void:
	if dodge_time_left > 0.0:
		denied = "dodge:ocupado"
		return
	if stamina < GameConst.DODGE_COST:
		denied = "dodge:vigor"
		return
	stamina -= GameConst.DODGE_COST
	stamina_rest = 0.0
	dodge_time_left = GameConst.DODGE_TIME
	iframes_left = GameConst.DODGE_IFRAMES
	dash_time_left = 0.0
	swing_left = 0.0
	lunge_left = 0.0
	basic_lock = 0.0
	if dir.length() > 0.01:
		dodge_dir = dir.normalized()
	else:
		dodge_dir = Vector2(sin(yaw), cos(yaw))
	started = "dodge"


func _try_dash(dir: Vector2) -> void:
	if dash_time_left > 0.0 or dodge_time_left > 0.0:
		denied = "dash:ocupado"
		return
	if dash_charges <= 0:
		denied = "dash:cargas"
		return
	dash_charges -= 1
	if dash_recharge <= 0.0:
		dash_recharge = GameConst.DASH_RECHARGE
	dash_time_left = GameConst.DASH_TIME
	dash_dir = dir.normalized() if dir.length() > 0.01 else Vector2(sin(yaw), cos(yaw))
	if is_airborne():
		vertical_speed = 0.0   # dash no ar segura a altura enquanto dura
	started = "dash"


func _try_jump() -> void:
	if is_airborne():
		denied = "jump:ar"
		return
	if dodge_time_left > 0.0 or dash_time_left > 0.0:
		denied = "jump:ocupado"
		return
	vertical_speed = jump_speed()
	started = "jump"


## Mesma regra do CombatantState.try_basic (esquiva e recuperação travam), mesmo índice da corrente.
func _try_attack(aim: Vector3) -> void:
	if dodge_time_left > 0.0:
		denied = "attack:esquivando"
		return
	if basic_lock > CombatantState.TIME_EPS:
		denied = "attack:recuperacao"
		return
	var chain: Array = GameConst.BASIC_CHAIN
	var idx := basic_index
	basic_index = (idx + 1) % chain.size()
	basic_lock = GameConst.BASIC_INTERVAL
	basic_chain_left = GameConst.BASIC_INTERVAL + CombatantState.BASIC_CHAIN_WINDOW
	swing_index = idx
	swing_left = GameConst.BASIC_SWING_TIME
	_face_point(aim)
	lunge_dir = Vector2(sin(yaw), cos(yaw))
	lunge_left = GameConst.BASIC_LUNGE_TIME
	lunge_speed = float(GameConst.BASIC_LUNGE[idx]) / GameConst.BASIC_LUNGE_TIME
	started = "attack"


func _tick_dodge(dt: float) -> void:
	if dodge_time_left > 0.0:
		dodge_time_left = 0.0 if dodge_time_left <= dt + EPS else dodge_time_left - dt
	if iframes_left > 0.0:
		iframes_left = maxf(iframes_left - dt, 0.0)


func _tick_dash(dt: float) -> void:
	if dash_time_left > 0.0:
		dash_time_left = 0.0 if dash_time_left <= dt + EPS else dash_time_left - dt


func _tick_lunge(dt: float) -> void:
	if lunge_left > 0.0:
		lunge_left = 0.0 if lunge_left <= dt + EPS else lunge_left - dt


## Altura do pulo por cinemática exata do passo. Durante o dash no ar a altura fica parada.
func _step_vertical(dt: float) -> void:
	if not is_airborne() or dash_time_left > 0.0:
		return
	height += vertical_speed * dt - 0.5 * GameConst.JUMP_GRAVITY * dt * dt
	vertical_speed -= GameConst.JUMP_GRAVITY * dt
	if height <= 0.0:
		height = 0.0
		vertical_speed = 0.0
		landed = true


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
		"height": height,
		"vspeed": vertical_speed,
		"dash_left": dash_time_left,
		"dash_dir": dash_dir,
		"dash_charges": dash_charges,
		"dash_recharge": dash_recharge,
		"basic_lock": basic_lock,
		"basic_index": basic_index,
		"basic_chain": basic_chain_left,
		"swing_left": swing_left,
		"swing_index": swing_index,
		"lunge_left": lunge_left,
		"lunge_dir": lunge_dir,
		"lunge_speed": lunge_speed,
		"counter_pending": counter_pending,
		"counter_left": counter_left,
		"dash_follow": dash_follow_left,
		"technique_bonus": technique_bonus,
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
	height = state.get("height", height)
	vertical_speed = state.get("vspeed", vertical_speed)
	dash_time_left = state.get("dash_left", dash_time_left)
	dash_dir = state.get("dash_dir", dash_dir)
	dash_charges = int(state.get("dash_charges", dash_charges))
	dash_recharge = state.get("dash_recharge", dash_recharge)
	basic_lock = state.get("basic_lock", basic_lock)
	basic_index = int(state.get("basic_index", basic_index))
	basic_chain_left = state.get("basic_chain", basic_chain_left)
	swing_left = state.get("swing_left", swing_left)
	swing_index = int(state.get("swing_index", swing_index))
	lunge_left = state.get("lunge_left", lunge_left)
	lunge_dir = state.get("lunge_dir", lunge_dir)
	lunge_speed = state.get("lunge_speed", lunge_speed)
	counter_pending = bool(state.get("counter_pending", counter_pending))
	counter_left = state.get("counter_left", counter_left)
	dash_follow_left = state.get("dash_follow", dash_follow_left)
	technique_bonus = bool(state.get("technique_bonus", technique_bonus))


# --- Combos por afinidade (bloco próprio; 04-Combate, "Combos por afinidade") ---

## Liga a afinidade: a corrente, as variações e as regras vêm de shared/data/combos/<afinidade>.json.
func set_affinity(affinity: String) -> void:
	combo = ComboSet.load_affinity(affinity)
	basic_index = 0
	basic_chain_left = 0.0


## Um golpe com combo. Escolhe o tipo: contra-golpe, no ar, dash ou a corrente. A recuperação é o
## `time` do golpe escolhido; as variações não mexem na corrente.
func _try_combo_attack(aim: Vector3) -> void:
	if dodge_time_left > 0.0:
		denied = "attack:esquivando"
		return
	if basic_lock > CombatantState.TIME_EPS:
		denied = "attack:recuperacao"
		return
	var kind := _combo_kind()
	var index := -1
	var move: ComboMove = null
	match kind:
		"counter":
			move = combo.counter
			counter_left = 0.0
		"air":
			move = combo.air
		"dash":
			move = combo.dash
			dash_follow_left = 0.0
		_:
			index = basic_index % combo.chain.size()
			move = combo.chain[index]
			basic_index = (index + 1) % combo.chain.size()
			basic_chain_left = move.time + CombatantState.BASIC_CHAIN_WINDOW
	attack_kind = kind
	attack_move = move
	attack_bonus = technique_bonus
	technique_bonus = false
	basic_lock = move.time
	swing_index = maxi(index, 0)
	swing_left = GameConst.BASIC_SWING_TIME
	_face_point(aim)
	lunge_dir = Vector2(sin(yaw), cos(yaw))
	lunge_left = GameConst.BASIC_LUNGE_TIME
	lunge_speed = move.lunge_m / GameConst.BASIC_LUNGE_TIME
	started = "attack"


## Prioridade: contra-golpe, depois no ar, depois dash, por fim a corrente.
func _combo_kind() -> String:
	if counter_left > 0.0:
		return "counter"
	if is_airborne():
		return "air"
	if dash_follow_left > 0.0:
		return "dash"
	return "basic"


## Esquiva que de fato evitou dano (chamado pelo combate). O contra-golpe abre quando o rolamento acabar.
func open_counter() -> void:
	if combo == null:
		return
	if dodge_time_left > 0.0:
		counter_pending = true
	else:
		counter_left = combo.counter_window


## Técnica que saiu do combate. Dentro da janela da corrente, encurta a recarga do básico e dá o bônus
## ao próximo golpe. Fora da janela não muda nada.
func note_technique() -> void:
	if combo == null or basic_chain_left <= CombatantState.TIME_EPS:
		return
	basic_lock = maxf(0.0, basic_lock - combo.technique_lock_cut)
	technique_bonus = true


func _combo_begin_step() -> void:
	attack_kind = ""
	attack_move = null
	attack_bonus = false


func _combo_reset() -> void:
	counter_pending = false
	counter_left = 0.0
	dash_follow_left = 0.0
	technique_bonus = false
	_combo_begin_step()


## Janelas do contra-golpe e do dash depois do rolamento e do dash que acabaram neste passo.
func _tick_combo(dt: float, dash_before: float, dodge_before: float) -> void:
	if combo == null:
		return
	dash_follow_left = maxf(0.0, dash_follow_left - dt)
	counter_left = maxf(0.0, counter_left - dt)
	if dash_before > 0.0 and dash_time_left <= 0.0:
		dash_follow_left = combo.dash_follow_window
	if dodge_before > 0.0 and dodge_time_left <= 0.0 and counter_pending:
		counter_pending = false
		counter_left = combo.counter_window
