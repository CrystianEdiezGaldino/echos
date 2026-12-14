class_name CombatantState
extends RefCounted
## Estado de combate de um combatente (jogador, inimigo ou alvo de treino).
## Lógica pura e determinística: o Núcleo informa `position`/`facing` a cada passo
## (exceto durante a esquiva, em que a posição é avançada aqui — ver is_dodging()).

const TEAM_PLAYER := "player"
const TEAM_ENEMY := "enemy"
const SIZE_SMALL := "small"
const SIZE_NORMAL := "normal"
const SIZE_BOSS := "boss"

const DODGE_SPEED := GameConst.DODGE_DISTANCE / GameConst.DODGE_TIME
const BASIC_CHAIN_WINDOW := 0.6   # após a recuperação, tempo extra para continuar a corrente
const TIME_EPS := 0.000001

var id: String = ""
var team: String = TEAM_PLAYER
var display_name: String = ""
var size_class: String = SIZE_NORMAL
var is_training_dummy: bool = false
var connected: bool = true

var hp_max: float = GameConst.BASE_HP
var hp: float = GameConst.BASE_HP
var power: float = GameConst.BASE_POWER
var defense: float = 0.0
var mana_max: float = GameConst.BASE_MANA
var mana: float = GameConst.BASE_MANA
var stamina_max: float = GameConst.BASE_STAMINA
var stamina: float = GameConst.BASE_STAMINA

var position: Vector3 = Vector3.ZERO
var facing: Vector3 = Vector3(0.0, 0.0, -1.0)
var air_height: float = 0.0    # m acima do piso (pulo do jogador): a sala copia da simulação a cada passo

# Queda
var downed: bool = false
var downed_left: float = 0.0
var eliminated: bool = false   # passou os 20 s caído: observa até a próxima sala
var dead: bool = false         # inimigos
var revive_progress: float = 0.0
var reviving_target: String = ""

# Vigor, guarda e esquiva
var rest_timer: float = 0.0
var guarding: bool = false
var dodge_left: float = 0.0
var dodge_elapsed: float = 0.0
var dodge_dir: Vector3 = Vector3.ZERO

# Básico
var basic_index: int = 0
var basic_lock: float = 0.0
var basic_chain_left: float = 0.0

# Status
var wet_left: float = 0.0
var vapor_lock: float = 0.0
var shields: Array[Dictionary] = []   # {key, amount, left}
var marks: Array[Dictionary] = []     # Estopim: {caster_id, power, coefficient, left}
var empower_bonus: float = 0.0
var empower_left: float = 0.0
var mark_left: float = 0.0            # Combo de Brasa: s de marca no alvo
var mark_by: String = ""              # quem marcou (o estouro só vale para essa pessoa)
var combo_sim: CharacterSim = null    # simulação do jogador: decide o golpe do combo (bind_player_sim)

# Técnicas
var cooldowns: Dictionary = {}        # ability_id -> segundos restantes
var unlocked: Array[String] = []
var slots: Dictionary = {}            # "Q"/"R"/"F"/"C" -> ability_id

## Transições de um passo, lidas pelo mundo: "dodge_ended", "guard_broken", "downed_expired".
var notices: Array[String] = []


static func make_player(new_id: String, pos: Vector3 = Vector3.ZERO) -> CombatantState:
	var c := CombatantState.new()
	c.id = new_id
	c.display_name = new_id
	c.team = TEAM_PLAYER
	c.position = pos
	return c


static func make_enemy(new_id: String, max_hp: float, enemy_power: float, enemy_defense: float,
		size: String = SIZE_NORMAL, pos: Vector3 = Vector3.ZERO) -> CombatantState:
	var c := CombatantState.new()
	c.id = new_id
	c.display_name = new_id
	c.team = TEAM_ENEMY
	c.hp_max = max_hp
	c.hp = max_hp
	c.power = enemy_power
	c.defense = enemy_defense
	c.size_class = size
	c.position = pos
	return c


func is_alive() -> bool:
	return not (downed or eliminated or dead)


func is_dodging() -> bool:
	return dodge_left > TIME_EPS


func is_invulnerable() -> bool:
	return is_dodging() and dodge_elapsed < GameConst.DODGE_IFRAMES - TIME_EPS


func is_boss() -> bool:
	return size_class == SIZE_BOSS


## Pulo alto o bastante para passar por cima de um perigo rasteiro (onda do treino, anel no chão).
## Quem resolve um golpe rasteiro pergunta aqui antes de aplicar o dano.
func clears_ground_hazard() -> bool:
	return air_height >= GameConst.GROUND_HAZARD_CLEARANCE - TIME_EPS


## Escudos não se somam: vale o maior.
func shield_total() -> float:
	var best := 0.0
	for s in shields:
		best = maxf(best, float(s["amount"]))
	return best


# --- Vigor e mana ---

func spend_stamina(amount: float) -> bool:
	if stamina + TIME_EPS < amount:
		return false
	stamina = maxf(0.0, stamina - amount)
	rest_timer = GameConst.STAMINA_REGEN_DELAY
	return true


func spend_mana(amount: float) -> bool:
	if mana + TIME_EPS < amount:
		return false
	mana = maxf(0.0, mana - amount)
	return true


# --- Ações ---

## Esquiva: 4 m em 0,3 s, 0,18 s invulnerável, 30 de vigor. Cancela a recuperação do básico.
func try_dodge(dir: Vector3) -> Dictionary:
	if not is_alive():
		return {"ok": false, "reason": "caido"}
	if is_dodging():
		return {"ok": false, "reason": "esquivando"}
	if not spend_stamina(GameConst.DODGE_COST):
		return {"ok": false, "reason": "vigor"}
	var d := HitShapes.flat_dir(dir)
	if d == Vector3.ZERO:
		d = HitShapes.flat_dir(facing)
	if d == Vector3.ZERO:
		d = Vector3(0.0, 0.0, -1.0)
	dodge_dir = d
	dodge_left = GameConst.DODGE_TIME
	dodge_elapsed = 0.0
	guarding = false
	basic_lock = 0.0
	return {"ok": true, "reason": "", "direction": d}


func set_guard(on: bool) -> bool:
	if not on:
		guarding = false
		return true
	if not is_alive() or is_dodging() or stamina <= 0.0:
		return false
	guarding = true
	return true


## Um pulso do básico. Retorna {ok, coefficient, index}.
func try_basic() -> Dictionary:
	if not is_alive():
		return {"ok": false, "reason": "caido"}
	if is_dodging():
		return {"ok": false, "reason": "esquivando"}
	if basic_lock > TIME_EPS:
		return {"ok": false, "reason": "recuperacao"}
	var idx := basic_index
	var chain: Array = GameConst.BASIC_CHAIN
	var coefficient: float = chain[idx]
	basic_index = (idx + 1) % chain.size()
	basic_lock = GameConst.BASIC_INTERVAL
	basic_chain_left = GameConst.BASIC_INTERVAL + BASIC_CHAIN_WINDOW
	return {"ok": true, "reason": "", "coefficient": coefficient, "index": idx}


# --- Dano e escudos ---

## Resolve um golpe contra este combatente. `from` é a origem do golpe (para a guarda).
## Retorna {result: "hit"/"dodged"/"ignored", dealt, guarded, absorbed, downed}.
func take_hit(attacker_power: float, coefficient: float, from: Vector3, ignore_guard: bool = false) -> Dictionary:
	if not is_alive():
		return {"result": "ignored", "dealt": 0, "guarded": false, "absorbed": 0, "downed": false}
	if is_invulnerable():
		return {"result": "dodged", "dealt": 0, "guarded": false, "absorbed": 0, "downed": false}
	var amount := GameConst.damage(attacker_power, coefficient, defense)
	var guarded := false
	if guarding and not ignore_guard and stamina > 0.0 \
			and HitShapes.in_front(position, facing, from, GameConst.GUARD_ARC_DEG):
		guarded = true
		amount = int(round(float(amount) * (1.0 - GameConst.GUARD_REDUCTION)))
	var absorbed := _absorb(amount)
	var dealt := amount - absorbed
	hp = maxf(0.0, hp - float(dealt))
	var fell := false
	if hp <= 0.0 and dealt > 0:
		fell = _on_zero_hp()
	return {"result": "hit", "dealt": dealt, "guarded": guarded, "absorbed": absorbed, "downed": fell}


func heal(amount: float) -> float:
	if not is_alive():
		return 0.0
	var before := hp
	hp = minf(hp_max, hp + amount)
	return hp - before


## Escudos não se somam: há no máximo um escudo ativo, o maior. Mesma chave mantém o maior valor
## e a maior duração restante; chave diferente só substitui se for maior, senão é ignorada.
func add_shield(key: String, amount: float, seconds: float) -> void:
	if shields.is_empty():
		shields.append({"key": key, "amount": amount, "left": seconds})
		return
	var current: Dictionary = shields[0]
	if current["key"] == key:
		current["amount"] = maxf(float(current["amount"]), amount)
		current["left"] = maxf(float(current["left"]), seconds)
		return
	if amount > float(current["amount"]):
		shields[0] = {"key": key, "amount": amount, "left": seconds}


func _absorb(amount: int) -> int:
	var remaining := float(amount)
	for s in shields:
		if remaining <= 0.0:
			break
		var take := minf(float(s["amount"]), remaining)
		s["amount"] = float(s["amount"]) - take
		remaining -= take
	shields.assign(shields.filter(func(s: Dictionary) -> bool: return float(s["amount"]) > 0.0))
	return amount - int(round(remaining))


func _on_zero_hp() -> bool:
	guarding = false
	if team == TEAM_PLAYER:
		downed = true
		downed_left = GameConst.DOWNED_TIME
		revive_progress = 0.0
		return true
	if not is_training_dummy:
		dead = true
	return false


# --- Queda e reanimação ---

func revive() -> void:
	downed = false
	downed_left = 0.0
	revive_progress = 0.0
	hp = maxf(1.0, hp_max * GameConst.REVIVE_HP_FRACTION)


## Reinício de sala: tudo de volta ao máximo, sem status.
func restore_full() -> void:
	downed = false
	eliminated = false
	dead = false
	downed_left = 0.0
	revive_progress = 0.0
	reviving_target = ""
	hp = hp_max
	mana = mana_max
	stamina = stamina_max
	guarding = false
	dodge_left = 0.0
	dodge_elapsed = 0.0
	basic_lock = 0.0
	basic_index = 0
	basic_chain_left = 0.0
	wet_left = 0.0
	vapor_lock = 0.0
	shields.clear()
	marks.clear()
	empower_bonus = 0.0
	empower_left = 0.0
	mark_left = 0.0
	mark_by = ""
	rest_timer = 0.0


# --- Passo ---

func step(dt: float) -> void:
	_step_dodge(dt)
	_step_resources(dt)
	_step_timers(dt)
	_step_marks(dt)
	if downed:
		downed_left -= dt
		if downed_left <= 0.0:
			downed = false
			eliminated = true
			revive_progress = 0.0
			notices.append("downed_expired")


func _step_dodge(dt: float) -> void:
	if dodge_left <= TIME_EPS:
		return
	var moved := minf(dt, dodge_left)
	position += dodge_dir * DODGE_SPEED * moved
	dodge_elapsed += dt
	dodge_left -= dt
	if dodge_left <= TIME_EPS:
		dodge_left = 0.0
		notices.append("dodge_ended")


func _step_resources(dt: float) -> void:
	if not is_alive():
		return
	mana = minf(mana_max, mana + GameConst.MANA_REGEN * dt)
	if guarding:
		stamina = maxf(0.0, stamina - GameConst.GUARD_COST_PER_SEC * dt)
		rest_timer = GameConst.STAMINA_REGEN_DELAY
		if stamina <= 0.0:
			guarding = false
			notices.append("guard_broken")
		return
	var regen_dt := dt
	if rest_timer > 0.0:
		regen_dt = maxf(0.0, dt - rest_timer)
		rest_timer = maxf(0.0, rest_timer - dt)
	stamina = minf(stamina_max, stamina + GameConst.STAMINA_REGEN * regen_dt)


func _step_timers(dt: float) -> void:
	basic_lock = maxf(0.0, basic_lock - dt)
	if basic_chain_left > 0.0:
		basic_chain_left -= dt
		if basic_chain_left <= 0.0:
			basic_index = 0
	wet_left = maxf(0.0, wet_left - dt)
	vapor_lock = maxf(0.0, vapor_lock - dt)
	if empower_left > 0.0:
		empower_left -= dt
		if empower_left <= 0.0:
			empower_bonus = 0.0
	for key in cooldowns.keys():
		cooldowns[key] = maxf(0.0, float(cooldowns[key]) - dt)
	for s in shields:
		s["left"] = float(s["left"]) - dt
	shields.assign(shields.filter(func(s: Dictionary) -> bool: return float(s["left"]) > 0.0))


## Esquiva que evitou dano: a simulação do jogador abre o contra-golpe.
func on_dodged_hit() -> void:
	if combo_sim != null:
		combo_sim.open_counter()


## Técnica que saiu: dentro da janela do combo, a simulação encurta a recarga do básico.
func on_technique_cast() -> void:
	if combo_sim != null:
		combo_sim.note_technique()


func _step_marks(dt: float) -> void:
	if mark_left <= 0.0:
		return
	mark_left = maxf(0.0, mark_left - dt)
	if mark_left <= 0.0:
		mark_by = ""
