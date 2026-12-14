extends TestCase
## Técnicas: validação sem gasto, Maré, vapor, Brasa e Vendaval.

const DT := CombatFixture.DT


func _w() -> CombatWorld:
	return CombatFixture.world_with_caster()


func _p(w: CombatWorld) -> CombatantState:
	return w.get_combatant("p1")


func test_all_twelve_defs_load() -> void:
	var w := _w()
	check_eq(w.abilities.defs.size(), 12, "12 técnicas")
	var arco := w.abilities.get_def("mare_arco")
	check_eq(arco.mana_cost, 12.0, "custo do Arco")
	check_eq(arco.cooldown, 4.0, "recarga do Arco")
	check_eq(w.abilities.get_def("vendaval_moncao").waves, 3, "ondas da Monção")


func test_arco_hits_cone_and_applies_wet() -> void:
	var w := _w()
	var e := CombatFixture.enemy(w, "e1", Vector3(0, 0, -4), 1000.0, 0.0)
	var res := w.abilities.cast("p1", "mare_arco")
	check(res["ok"], "lançou")
	check_eq(e.hp, 1000.0 - 80.0, "1,6 × 50 = 80")
	check(e.wet_left > 3.9, "molhado por 4 s")
	check_eq(_p(w).mana, 88.0, "gastou 12 de mana")
	check_near(float(_p(w).cooldowns["mare_arco"]), 4.0, 0.001, "recarga 4 s")


func test_cast_without_target_spends_nothing() -> void:
	var w := _w()
	var c := _p(w)
	var res := w.abilities.cast("p1", "mare_arco")
	check(not res["ok"], "negado")
	check_eq(res["reason"], "sem_alvo", "motivo")
	check_eq(c.mana, 100.0, "mana intacta")
	check(not c.cooldowns.has("mare_arco"), "sem recarga")


func test_target_behind_is_outside_cone() -> void:
	var w := _w()
	CombatFixture.enemy(w, "e1", Vector3(0, 0, 4))
	var res := w.abilities.cast("p1", "mare_arco")
	check_eq(res["reason"], "sem_alvo", "inimigo atrás")
	check_eq(_p(w).mana, 100.0, "mana intacta")


func test_not_unlocked_is_denied_without_cost() -> void:
	var w := _w()
	_p(w).unlocked.erase("mare_arco")
	CombatFixture.enemy(w, "e1", Vector3(0, 0, -4))
	var res := w.abilities.cast("p1", "mare_arco")
	check_eq(res["reason"], "bloqueada", "não liberada")
	check_eq(_p(w).mana, 100.0, "mana intacta")


func test_slot_only_with_unlocked_ability() -> void:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("p1"))
	var rejected := w.abilities.set_loadout("p1", ["mare_arco"], {"Q": "mare_arco", "R": "mare_lago"})
	check_eq(rejected, ["R"], "R recusado")
	check(not w.abilities.cast_slot("p1", "R")["ok"], "slot vazio")
	CombatFixture.enemy(w, "e1", Vector3(0, 0, -3))
	check(w.abilities.cast_slot("p1", "Q")["ok"], "Q liberado funciona")


func test_cooldown_and_mana_denials() -> void:
	var w := _w()
	var c := _p(w)
	CombatFixture.enemy(w, "e1", Vector3(0, 0, -4))
	w.abilities.cast("p1", "mare_arco")
	var mana_after := c.mana
	check_eq(w.abilities.cast("p1", "mare_arco")["reason"], "recarga", "em recarga")
	check_eq(c.mana, mana_after, "recarga negada não gasta")
	c.cooldowns.clear()
	c.mana = 5.0
	check_eq(w.abilities.cast("p1", "mare_arco")["reason"], "mana", "sem mana")
	check_eq(c.mana, 5.0, "mana intacta")


func test_blocker_denies_without_cost() -> void:
	var w := _w()
	CombatFixture.enemy(w, "e1", Vector3(0, 0, -4))
	w.blockers.append(AABB(Vector3(-2, 0, -3), Vector3(4, 3, 0.5)))
	var res := w.abilities.cast("p1", "mare_arco")
	check(not res["ok"], "parede entre os dois")
	check_eq(_p(w).mana, 100.0, "mana intacta")


func test_dash_blocked_by_wall_denied() -> void:
	var w := CombatFixture.world_with_caster({"Q": "brasa_rastro"})
	w.blockers.append(AABB(Vector3(-2, 0, -3), Vector3(4, 3, 0.5)))
	var res := w.abilities.cast("p1", "brasa_rastro")
	check_eq(res["reason"], "bloqueado_por_colisao", "colisão")
	check_eq(_p(w).mana, 100.0, "mana intacta")
	check_eq(_p(w).position, Vector3.ZERO, "não saiu do lugar")


func test_corrente_pulls_small_but_boss_resists() -> void:
	var w := _w()
	var small := CombatFixture.enemy(w, "small", Vector3(0, 0, -8), 1000.0, 0.0, CombatantState.SIZE_SMALL)
	var boss := CombatFixture.enemy(w, "boss", Vector3(0.5, 0, -8), 1000.0, 0.0, CombatantState.SIZE_BOSS)
	var res := w.abilities.cast("p1", "mare_corrente")
	check(res["ok"], "lançou")
	check_near(small.position.z, -6.0, 0.01, "pequeno puxado 2 m")
	check_eq(boss.position, Vector3(0.5, 0, -8), "chefe resiste")
	check_eq(small.hp, 1000.0 - 60.0, "1,2 × 50")
	check_eq(boss.hp, 1000.0 - 60.0, "chefe também leva dano")


func test_lago_heals_allies_over_four_seconds() -> void:
	var w := _w()
	var ally := CombatantState.make_player("p2", Vector3(1, 0, -4))
	ally.hp = 100.0
	w.add_combatant(ally)
	var res := w.abilities.cast("p1", "mare_lago", {"point": Vector3(0, 0, -4)})
	check(res["ok"], "lançou")
	CombatFixture.run(w, 4.1)
	check_eq(ally.hp, 180.0, "4 × (0,4 × 50)")


func test_lago_out_of_range_denied() -> void:
	var w := _w()
	var res := w.abilities.cast("p1", "mare_lago", {"point": Vector3(0, 0, -20)})
	check_eq(res["reason"], "fora_de_alcance", "longe demais")
	check_eq(_p(w).mana, 100.0, "mana intacta")


func test_cupula_shields_allies_and_equal_keeps_larger() -> void:
	var w := _w()
	var ally := CombatantState.make_player("p2", Vector3(2, 0, 0))
	var far := CombatantState.make_player("p3", Vector3(9, 0, 0))
	w.add_combatant(ally)
	w.add_combatant(far)
	w.abilities.set_loadout("p2", [], {})
	check(w.abilities.cast("p1", "mare_cupula")["ok"], "lançou")
	check_eq(_p(w).shield_total(), 100.0, "2 × 50")
	check_eq(ally.shield_total(), 100.0, "aliado a 2 m")
	check_eq(far.shield_total(), 0.0, "fora dos 4 m")
	_p(w).cooldowns.clear()
	w.abilities.cast("p1", "mare_cupula")
	check_eq(_p(w).shield_total(), 100.0, "escudo igual não soma")


func test_brasa_on_wet_target_makes_vapor_once_per_four_seconds() -> void:
	var w := CombatFixture.world_with_caster({"Q": "mare_arco", "R": "brasa_faisca"})
	var a := CombatFixture.enemy(w, "a", Vector3(0, 0, -4), 1000.0, 0.0)
	var b := CombatFixture.enemy(w, "b", Vector3(1, 0, -4.5), 1000.0, 0.0)
	var c := _p(w)
	w.abilities.cast("p1", "mare_arco")
	w.drain_events()
	check(a.wet_left > 0.0, "alvo molhado")
	w.abilities.cast("p1", "brasa_faisca", {"dir": Vector3(0, 0, -1)})
	var ev := w.drain_events()
	check_eq(CombatFixture.count_events(ev, "vapor"), 1, "um vapor")
	check_eq(a.wet_left, 0.0, "molhado consumido")
	# a: arco 80 + faísca 75 + vapor 0,6×50=30 ; b: arco 80 + vapor 30
	check_eq(a.hp, 1000.0 - 80.0 - 75.0 - 30.0, "PV do alvo")
	check_eq(b.hp, 1000.0 - 80.0 - 30.0, "PV do vizinho (vapor em 2 m)")
	# De novo dentro dos 4 s: molha e acerta, mas sem vapor.
	c.cooldowns.clear()
	c.mana = 100.0
	w.abilities.cast("p1", "mare_arco")
	w.abilities.cast("p1", "brasa_faisca", {"dir": Vector3(0, 0, -1)})
	check_eq(CombatFixture.count_events(w.drain_events(), "vapor"), 0, "sem 2º vapor em 4 s")
	check(a.wet_left > 0.0, "molhado preservado sem vapor")
	# Depois do bloqueio, volta a ocorrer.
	CombatFixture.run(w, 4.1)
	c.cooldowns.clear()
	c.mana = 100.0
	w.abilities.cast("p1", "mare_arco")
	w.abilities.cast("p1", "brasa_faisca", {"dir": Vector3(0, 0, -1)})
	check_eq(CombatFixture.count_events(w.drain_events(), "vapor"), 1, "vapor de novo após 4 s")


func test_fornalha_detonates_after_08s() -> void:
	var w := CombatFixture.world_with_caster({"Q": "brasa_fornalha"})
	var e := CombatFixture.enemy(w, "e1", Vector3(0, 0, -5), 1000.0, 0.0)
	var res := w.abilities.cast("p1", "brasa_fornalha", {"point": Vector3(0, 0, -5)})
	check(res["ok"], "lançou")
	CombatFixture.run(w, 0.7)
	check_eq(e.hp, 1000.0, "ainda não explodiu")
	CombatFixture.run(w, 0.2)
	check_eq(e.hp, 1000.0 - 130.0, "2,6 × 50")


func test_estopim_marks_and_explodes_in_3s() -> void:
	var w := CombatFixture.world_with_caster({"Q": "brasa_estopim"})
	var e := CombatFixture.enemy(w, "e1", Vector3(0, 0, -6), 1000.0, 0.0)
	var res := w.abilities.cast("p1", "brasa_estopim", {"target_id": "e1"})
	check(res["ok"], "lançou")
	check_eq(e.marks.size(), 1, "marcado")
	CombatFixture.run(w, 2.9)
	check_eq(e.hp, 1000.0, "ainda não")
	CombatFixture.run(w, 0.2)
	check_eq(e.hp, 1000.0 - 150.0, "3 × 50")
	check(e.marks.is_empty(), "marca consumida")


func test_estopim_out_of_range_denied() -> void:
	var w := CombatFixture.world_with_caster({"Q": "brasa_estopim"})
	CombatFixture.enemy(w, "e1", Vector3(0, 0, -12))
	var res := w.abilities.cast("p1", "brasa_estopim", {"target_id": "e1"})
	check_eq(res["reason"], "fora_de_alcance", "além de 8 m")
	check_eq(_p(w).mana, 100.0, "mana intacta")


func test_rastro_dashes_and_burns() -> void:
	var w := CombatFixture.world_with_caster({"Q": "brasa_rastro"})
	var e := CombatFixture.enemy(w, "e1", Vector3(0, 0, -2.5), 1000.0, 0.0)
	var res := w.abilities.cast("p1", "brasa_rastro")
	check(res["ok"], "lançou")
	check_near(_p(w).position.z, -5.0, 0.001, "avançou 5 m")
	CombatFixture.run(w, 3.1)
	check_eq(e.hp, 1000.0 - 3.0 * 25.0, "0,5 × 50 por s durante 3 s")


func test_lamina_pierces_all_in_line() -> void:
	var w := CombatFixture.world_with_caster({"Q": "vendaval_lamina"})
	var a := CombatFixture.enemy(w, "a", Vector3(0, 0, -3))
	var b := CombatFixture.enemy(w, "b", Vector3(0, 0, -8))
	var out := CombatFixture.enemy(w, "out", Vector3(5, 0, -3))
	w.abilities.cast("p1", "vendaval_lamina")
	check_eq(a.hp, 1000.0 - 70.0, "1,4 × 50")
	check_eq(b.hp, 1000.0 - 70.0, "perfura")
	check_eq(out.hp, 1000.0, "fora da linha")


func test_salto_empowers_next_ability_by_20_percent() -> void:
	var w := CombatFixture.world_with_caster({"Q": "vendaval_salto", "R": "mare_arco"})
	var e := CombatFixture.enemy(w, "e1", Vector3(0, 0, -9), 1000.0, 0.0)
	check(w.abilities.cast("p1", "vendaval_salto")["ok"], "salto")
	check_near(_p(w).position.z, -6.0, 0.001, "avançou 6 m")
	check(w.abilities.cast("p1", "mare_arco")["ok"], "arco")
	check_eq(e.hp, 1000.0 - 96.0, "1,6 × 50 × 1,2")
	_p(w).cooldowns.clear()
	w.abilities.cast("p1", "mare_arco")
	check_eq(e.hp, 1000.0 - 96.0 - 80.0, "bônus consumido")


func test_vortice_groups_small_enemies() -> void:
	var w := CombatFixture.world_with_caster({"Q": "vendaval_vortice"})
	var s := CombatFixture.enemy(w, "s", Vector3(2, 0, -6), 1000.0, 0.0, CombatantState.SIZE_SMALL)
	w.abilities.cast("p1", "vendaval_vortice", {"point": Vector3(0, 0, -6)})
	check(HitShapes.distance(s.position, Vector3(0, 0, -6)) <= 1.01, "agrupado no centro")
	check_eq(s.hp, 1000.0 - 90.0, "1,8 × 50")


func test_moncao_three_waves() -> void:
	var w := CombatFixture.world_with_caster({"Q": "vendaval_moncao"})
	var e := CombatFixture.enemy(w, "e1", Vector3(0, 0, -5), 1000.0, 0.0)
	w.abilities.cast("p1", "vendaval_moncao")
	check_eq(e.hp, 950.0, "onda 1")
	CombatFixture.run(w, 1.1)
	check_eq(e.hp, 850.0, "três ondas de 1×")


func test_cooldown_event_by_slot() -> void:
	var w := _w()
	CombatFixture.enemy(w, "e1", Vector3(0, 0, -4))
	w.abilities.cast_slot("p1", "Q")
	var found := false
	for ev in w.drain_events():
		if ev["type"] == "cooldowns":
			found = true
			check_near(float(ev["cooldowns"]["Q"]), 4.0, 0.001, "Q em recarga")
	check(found, "evento de recargas")
