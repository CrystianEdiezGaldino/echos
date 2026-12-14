extends TestCase
## Combos no combate (servidor): cada golpe acerta na forma do seu arquivo, o 4º golpe de Vendaval
## empurra, o 3º de Maré molha a área, a marca de Brasa estoura no próximo golpe, a técnica dentro da
## janela dá bônus, e o contra-golpe nasce de uma esquiva que de fato evitou dano.

const DT := GameConst.SIM_DT
const POWER := 50.0
const CASTER_FACING := Vector3(0.0, 0.0, -1.0)


func _world(aff: String) -> Dictionary:
	var w := CombatWorld.new()
	var caster := CombatantState.make_player("p1", Vector3.ZERO)
	caster.facing = CASTER_FACING
	w.add_combatant(caster)
	var sim := CharacterSim.new()
	sim.set_affinity(aff)
	w.bind_player_sim("p1", sim)
	return {"world": w, "sim": sim, "caster": caster}


func _dummy(w: CombatWorld, id: String, at: Vector3) -> CombatantState:
	return w.add_training_dummy(id, at, 600.0, 0.0)


## Um passo do jogador: comando + passo do combate (como a sessão faz).
func _tick(s: Dictionary, intent: String = "", aim: Vector3 = Vector3(0.0, 0.0, -5.0)) -> void:
	var sim: CharacterSim = s["sim"]
	sim.apply_command({"dir": Vector2.ZERO, "aim": aim, "intent": intent})
	(s["world"] as CombatWorld).step(DT)


## Espera a recuperação e golpeia; devolve o resultado do combate.
func _strike(s: Dictionary) -> Dictionary:
	var sim: CharacterSim = s["sim"]
	var guard := 0
	while sim.basic_lock > CombatantState.TIME_EPS and guard < 200:
		_tick(s)
		guard += 1
	_tick(s, "attack")
	return (s["world"] as CombatWorld).basic_attack("p1")


func _hp_lost(w: CombatWorld, id: String) -> float:
	return 600.0 - w.get_combatant(id).hp


func test_vendaval_fourth_hit_pushes_a_small_enemy_back() -> void:
	var s := _world("vendaval")
	var w: CombatWorld = s["world"]
	var small := CombatantState.make_enemy("e1", 600.0, 0.0, 0.0, CombatantState.SIZE_SMALL, Vector3(0.0, 0.0, -2.0))
	w.add_combatant(small)
	for i in 3:
		_strike(s)
	check_near(small.position.z, -2.0, 0.001, "golpes 1 a 3 não empurram")
	var res := _strike(s)
	check_eq(res["index"], 3, "quarto golpe")
	check(small.position.z < -3.0, "a lâmina empurra o alvo pequeno (z %.2f)" % small.position.z)
	check_near(small.position.z, -3.5, 0.05, "empurrão de 1,5 m")


func test_vendaval_hit_damage_follows_its_own_coefficient() -> void:
	var s := _world("vendaval")
	var w: CombatWorld = s["world"]
	var d := _dummy(w, "d1", Vector3(0.0, 0.0, -2.0))
	_strike(s)
	check_eq(_hp_lost(w, "d1"), float(GameConst.damage(POWER, 0.65, 0.0)), "golpe 1 usa o coeficiente do arquivo")
	check(d.hp < 600.0, "acertou")


func test_mare_third_hit_wets_and_reaches_past_the_cone() -> void:
	var s := _world("mare")
	var w: CombatWorld = s["world"]
	_dummy(w, "perto", Vector3(0.0, 0.0, -2.0))
	var longe := _dummy(w, "longe", Vector3(0.0, 0.0, -4.5))
	_strike(s)
	_strike(s)
	check_eq(longe.hp, 600.0, "fora do cone, o golpe de palma não alcança")
	var res := _strike(s)
	check_eq(res["index"], 2, "terceiro golpe")
	check_eq(longe.hp, 600.0 - float(GameConst.damage(POWER, 2.24, 0.0)), "onda alcança além do cone")
	check_near(longe.wet_left, 4.0, 0.001, "onda deixa molhado")


func test_brasa_mark_explodes_on_the_next_hit() -> void:
	var s := _world("brasa")
	var w: CombatWorld = s["world"]
	var d := _dummy(w, "d1", Vector3(0.0, 0.0, -1.0))
	for i in 4:
		_strike(s)
	check_eq(d.mark_by, "p1", "o estalo marca o alvo")
	var before := d.hp
	_strike(s)
	var expected := float(GameConst.damage(POWER, 0.8, 0.0)) + float(GameConst.damage(POWER, 0.8, 0.0))
	check_near(before - d.hp, expected, 1.0, "golpe e estouro da marca")
	check_eq(d.mark_by, "", "a marca some depois do estouro")


func test_brasa_mark_expires_without_a_second_hit() -> void:
	var s := _world("brasa")
	var w: CombatWorld = s["world"]
	var d := _dummy(w, "d1", Vector3(0.0, 0.0, -1.0))
	for i in 4:
		_strike(s)
	var guard := 0
	while d.mark_left > 0.0 and guard < 300:
		_tick(s)
		guard += 1
	var before := d.hp
	_strike(s)
	check_near(before - d.hp, float(GameConst.damage(POWER, 0.8, 0.0)), 1.0, "marca vencida não estoura")


func test_technique_in_the_window_gives_a_small_bonus_to_the_next_hit() -> void:
	var s := _world("vendaval")
	var w: CombatWorld = s["world"]
	var d := _dummy(w, "d1", Vector3(0.0, 0.0, -2.0))
	w.abilities.set_loadout("p1", ["vendaval_lamina"], {"Q": "vendaval_lamina"})
	_strike(s)
	var res := w.abilities.cast_slot("p1", "Q", {"dir": CASTER_FACING})
	check(bool(res["ok"]), "técnica liberada: %s" % str(res["reason"]))
	var before := d.hp
	var second := _strike(s)
	var coef := 0.7 * (1.0 + (s["sim"] as CharacterSim).combo.technique_bonus)
	check(bool(second.get("ok", false)), "golpe depois da técnica sai")
	check_near(before - d.hp, float(GameConst.damage(POWER, coef, 0.0)), 1.0, "golpe com bônus de técnica")


func test_dodged_hit_opens_counter_for_the_next_attack() -> void:
	var s := _world("brasa")
	var w: CombatWorld = s["world"]
	var sim: CharacterSim = s["sim"]
	var d := _dummy(w, "d1", Vector3(4.0, 0.0, -2.0))   # onde o jogador para depois de rolar para o lado
	sim.apply_command({"dir": Vector2(1.0, 0.0), "aim": Vector3(0.0, 0.0, -5.0), "intent": "dodge"})
	w.try_dodge("p1", Vector3(1.0, 0.0, 0.0))   # o combate também rola: a mesma intenção da sessão
	w.step(DT)
	w.apply_damage("p1", 80.0, 1.0, Vector3(0.0, 0.0, -3.0), "boss")
	check_eq(w.get_combatant("p1").hp, 300.0, "o golpe foi esquivado")
	var guard := 0
	while sim.dodge_time_left > 0.0 and guard < 60:
		_tick(s)
		guard += 1
	var before := d.hp
	_strike(s)
	check_eq(sim.attack_kind, "counter", "contra-golpe depois de esquivar de fato")
	check_near(before - d.hp, float(GameConst.damage(POWER, 1.3, 0.0)), 1.0, "contra-golpe tem o seu coeficiente")


func test_plain_hit_on_a_player_does_not_open_counter() -> void:
	var s := _world("brasa")
	var w: CombatWorld = s["world"]
	_dummy(w, "d1", Vector3(0.0, 0.0, -2.0))
	w.apply_damage("p1", 80.0, 1.0, Vector3(0.0, 0.0, -3.0), "boss")
	_strike(s)
	check_eq((s["sim"] as CharacterSim).attack_kind, "basic", "dano sem esquiva não dá contra-golpe")


func test_denied_swing_costs_no_damage_and_reports_the_reason() -> void:
	var s := _world("mare")
	var w: CombatWorld = s["world"]
	var d := _dummy(w, "d1", Vector3(0.0, 0.0, -2.0))
	_strike(s)
	var lost := _hp_lost(w, "d1")
	_tick(s, "attack")   # ainda em recuperação: a previsão recusa
	var res := w.basic_attack("p1")
	check(not bool(res["ok"]), "golpe recusado não sai no combate")
	check_eq(str(res["reason"]), "attack:recuperacao", "motivo da recusa vem da simulação")
	check_eq(_hp_lost(w, "d1"), lost, "golpe recusado não causa dano")
	check(d.hp <= 600.0, "alvo intacto além do primeiro golpe")
