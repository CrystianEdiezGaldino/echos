extends CenaCenario
## Cenário "combate_afinidades": um jogador (Íris, Brasa, com --personagem=iris), um boneco pequeno, um
## chefe e o boneco normal do treino, todos na sala de treino. Mostra: molhado + Brasa = vapor (Faísca
## no boneco normal), o empurrão que afasta o pequeno e não move o chefe, e o escudo que vale o maior.
## Íris não tem Maré, então o molhado e o escudo são postos pelo cenário no combate do servidor (o
## Arco e a Cúpula são do Bram). O servidor decide o resto; o roteiro só anda e lança Faísca.

const SOLO_STAND := Vector3(20.0, 0.0, 0.0)      # anda para +X: fica de frente para o boneco normal (26, 0, 0)
const SMALL_POS := Vector3(22.0, 0.0, 3.0)       # fora da linha da Faísca
const BOSS_POS := Vector3(22.0, 0.0, -3.0)       # fora da linha da Faísca
const SMALL_ID := "afin_pequeno"
const BOSS_ID := "afin_chefe"
const SMALL_HP := 300.0
const BOSS_HP := 1000.0
const WET_SECONDS := 30.0                         # molhado posto no boneco normal (dura longo o bastante para a Faísca)
const PUSH_AT := 6.0                              # s desde a montagem da cena
const PUSH_DISTANCE := 2.0
const SHIELD_AT := 8.0
const SHIELD_SMALL := 60.0
const SHIELD_BIG := 100.0
const SHIELD_SECONDS := 20.0
const SHIELD_SOURCE_SMALL := "mare_cupula"
const SHIELD_SOURCE_BIG := "outra_fonte"
const TICK_SECONDS := 0.05
const LOG_TICKS := 20                              # uma linha [combate] por segundo
const MARK_LIFT := 0.9
const MARK_RADIUS := 0.35
const MARK_HEIGHT := 1.8
const COLOR_SMALL := Color("#E7D7A8")
const COLOR_BOSS := Color("#5B4636")

var _elapsed := 0.0
var _ticks := 0
var _pushed := false
var _shielded := false
var _small_mark: MeshInstance3D
var _boss_mark: MeshInstance3D


func server_ready(cena: CenaTeste) -> void:
	var training: TrainingSystem = cena._chapter["training"]
	var world := training.world
	world.add_combatant(CombatantState.make_enemy(SMALL_ID, SMALL_HP, 0.0, 0.0, CombatantState.SIZE_SMALL, SMALL_POS))
	world.add_combatant(CombatantState.make_enemy(BOSS_ID, BOSS_HP, 0.0, 0.0, CombatantState.SIZE_BOSS, BOSS_POS))
	world.get_combatant(TrainingSystem.DUMMY_ID).wet_left = WET_SECONDS
	cena._server.session.player_joined.connect(_on_solo_joined.bind(cena), CONNECT_ONE_SHOT)


func _on_solo_joined(pid: String, cena: CenaTeste) -> void:
	cena._server.session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)


func build(cena: CenaTeste) -> void:
	_small_mark = _mark(cena, COLOR_SMALL, MARK_RADIUS)
	_boss_mark = _mark(cena, COLOR_BOSS, MARK_RADIUS * 2.0)
	var clock := Timer.new()
	clock.wait_time = TICK_SECONDS
	clock.timeout.connect(_tick.bind(cena))
	cena.add_child(clock)
	clock.start()
	cena._local.demo = RoteiroComMira.new([
		{"log": "combate: anda até a linha da Faísca"},
		{"walk": SOLO_STAND},
		{"wait": 0.5},
		{"log": "combate: Faísca (Brasa) no boneco normal molhado: vapor"},
		{"press": "ability_q"},
		{"wait": 3.0},
		{"log": "combate: empurrão no pequeno e no chefe"},
		{"wait": 2.0},
		{"log": "combate: escudo de 60, depois de 100: vale 100"},
		{"wait": 6.0},
	], cena._dialogue)


func _mark(cena: CenaTeste, color: Color, radius: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = MARK_HEIGHT
	node.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	node.material_override = material
	cena.add_child(node)
	return node


func _tick(cena: CenaTeste) -> void:
	var training: TrainingSystem = cena._chapter.get("training")
	if training == null:
		return
	var world := training.world
	_elapsed += TICK_SECONDS
	_ticks += 1
	_follow(world, SMALL_ID, _small_mark)
	_follow(world, BOSS_ID, _boss_mark)
	var solo := _solo(world)
	if solo == null:
		return
	if not _pushed and _elapsed >= PUSH_AT:
		_pushed = true
		var small := world.get_combatant(SMALL_ID)
		var boss := world.get_combatant(BOSS_ID)
		var ok_small := world.push_away(small, solo.position, PUSH_DISTANCE, solo.id)
		var ok_boss := world.push_away(boss, solo.position, PUSH_DISTANCE, solo.id)
		print("[combate] empurrão pequeno=%s chefe=%s" % [ok_small, ok_boss])
	if not _shielded and _elapsed >= SHIELD_AT:
		_shielded = true
		solo.add_shield(SHIELD_SOURCE_SMALL, SHIELD_SMALL, SHIELD_SECONDS)
		solo.add_shield(SHIELD_SOURCE_BIG, SHIELD_BIG, SHIELD_SECONDS)
		print("[combate] escudo 60 + 100 de outra fonte -> total %.0f" % solo.shield_total())
	if _ticks % LOG_TICKS == 0:
		_print_state(world, solo)


func _follow(world: CombatWorld, id: String, mark: MeshInstance3D) -> void:
	var c := world.get_combatant(id)
	if c == null or mark == null:
		return
	mark.position = c.position + Vector3(0.0, MARK_LIFT, 0.0)


func _solo(world: CombatWorld) -> CombatantState:
	var players := world.players()
	return players[0] if not players.is_empty() else null


func _print_state(world: CombatWorld, solo: CombatantState) -> void:
	var dummy := world.get_combatant(TrainingSystem.DUMMY_ID)
	var small := world.get_combatant(SMALL_ID)
	var boss := world.get_combatant(BOSS_ID)
	print("[combate] t=%.0fs dummy_pv=%.0f molhado=%.1f | pequeno=(%.1f, %.1f) pv=%.0f | chefe=(%.1f, %.1f) pv=%.0f | escudo=%.0f" % [
		_elapsed, dummy.hp, dummy.wet_left, small.position.x, small.position.z, small.hp,
		boss.position.x, boss.position.z, boss.hp, solo.shield_total()])
	print("[combate] solo pos=(%.1f, %.1f) mana=%.0f slots=%s recargas=%s" % [
		solo.position.x, solo.position.z, solo.mana, str(solo.slots), str(solo.cooldowns)])


## Roteiro deste cenário: igual ao de CenaRoteiro, mas as técnicas levam mira no boneco normal. Sem
## mira, o servidor lança para a frente do personagem e a Faísca erra (passo "press" não traz aim).
class RoteiroComMira extends CenaRoteiro:
	const MIRA_TECNICA := Vector3(26.0, 0.0, 0.0)   # centro do boneco normal

	func next_input(pos: Vector3) -> Dictionary:
		var entrada := super.next_input(pos)
		if str(entrada.get("intent", "")).begins_with("ability_"):
			entrada["aim"] = MIRA_TECNICA
		return entrada
