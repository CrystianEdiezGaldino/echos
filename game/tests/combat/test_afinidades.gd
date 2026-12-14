extends TestCase
## Afinidades (P2): vapor de Brasa por alvo, Vendaval sem vapor, chefes sem deslocamento,
## escudos que não se somam.

const DT := CombatFixture.DT


func _p(w: CombatWorld) -> CombatantState:
	return w.get_combatant("p1")


func test_fornalha_on_wet_target_makes_vapor_at_impact() -> void:
	var w := CombatFixture.world_with_caster({"Q": "mare_arco", "F": "brasa_fornalha"})
	var a := CombatFixture.enemy(w, "a", Vector3(0, 0, -4), 1000.0, 0.0)
	w.abilities.cast("p1", "mare_arco")
	w.drain_events()
	check(w.abilities.cast("p1", "brasa_fornalha", {"point": Vector3(0, 0, -4)})["ok"], "lançou")
	CombatFixture.run(w, 0.7)
	check_eq(CombatFixture.count_events(w.drain_events(), "vapor"), 0, "sem vapor antes do impacto")
	CombatFixture.run(w, 0.2)
	check_eq(CombatFixture.count_events(w.drain_events(), "vapor"), 1, "vapor no impacto")
	check_eq(a.wet_left, 0.0, "molhado consumido")


func test_estopim_detonation_on_wet_target_makes_vapor() -> void:
	var w := CombatFixture.world_with_caster({"Q": "mare_arco", "F": "brasa_estopim"})
	var a := CombatFixture.enemy(w, "a", Vector3(0, 0, -4), 1000.0, 0.0)
	w.abilities.cast("p1", "mare_arco")
	w.abilities.cast("p1", "brasa_estopim", {"target_id": "a"})
	w.drain_events()
	CombatFixture.run(w, 3.1)
	check_eq(CombatFixture.count_events(w.drain_events(), "vapor"), 1, "explosão do Estopim gera vapor")
	check_eq(a.wet_left, 0.0, "molhado consumido pela explosão")


func test_vendaval_hit_on_wet_target_makes_no_vapor_and_keeps_wet() -> void:
	var w := CombatFixture.world_with_caster({"Q": "mare_arco", "R": "vendaval_lamina"})
	var a := CombatFixture.enemy(w, "a", Vector3(0, 0, -4), 1000.0, 0.0)
	w.abilities.cast("p1", "mare_arco")
	w.drain_events()
	check(w.abilities.cast("p1", "vendaval_lamina")["ok"], "lançou a Lâmina")
	var ev := w.drain_events()
	check_eq(CombatFixture.count_events(ev, "vapor"), 0, "Vendaval não gera vapor")
	check(a.wet_left > 3.9, "Vendaval não consome o molhado")


func test_vapor_is_per_target_so_a_second_target_still_vaporizes() -> void:
	var w := CombatFixture.world_with_caster({"Q": "mare_arco", "R": "brasa_faisca", "F": "brasa_fornalha"})
	CombatFixture.enemy(w, "a", Vector3(0, 0, -4), 1000.0, 0.0)
	var b := CombatFixture.enemy(w, "b", Vector3(0.5, 0, -4.5), 1000.0, 0.0)
	w.abilities.cast("p1", "mare_arco")
	w.abilities.cast("p1", "brasa_faisca", {"dir": Vector3(0, 0, -1)})
	check_eq(CombatFixture.count_events(w.drain_events(), "vapor"), 1, "vapor em a")
	check(b.wet_left > 0.0, "b continua molhado (o vapor de a não o consome)")
	w.abilities.cast("p1", "brasa_fornalha", {"point": Vector3(0.5, 0, -4.5)})
	CombatFixture.run(w, 0.9)
	check_eq(CombatFixture.count_events(w.drain_events(), "vapor"), 1, "vapor em b, uma vez")
	check_eq(b.wet_left, 0.0, "molhado de b consumido")


func test_vapor_event_carries_center_radius_and_ids() -> void:
	var w := CombatFixture.world_with_caster({"Q": "mare_arco", "R": "brasa_faisca"})
	var a := CombatFixture.enemy(w, "a", Vector3(0, 0, -4), 1000.0, 0.0)
	w.abilities.cast("p1", "mare_arco")
	w.abilities.cast("p1", "brasa_faisca", {"dir": Vector3(0, 0, -1)})
	var found: Dictionary = {}
	for e in w.drain_events():
		if e["type"] == "vapor":
			found = e
	check(not found.is_empty(), "evento de vapor emitido")
	check_eq(found.get("source", ""), "p1", "origem")
	check_eq(found.get("target", ""), "a", "alvo")
	check_eq(found.get("radius", 0.0), AbilitySystem.VAPOR_RADIUS, "raio do vapor")
	check_eq(found.get("center", Vector3.ZERO), a.position, "centro no alvo")


func test_push_moves_small_away_and_boss_resists() -> void:
	var w := CombatFixture.world_with_caster()
	var small := CombatFixture.enemy(w, "small", Vector3(0, 0, -3), 1000.0, 0.0, CombatantState.SIZE_SMALL)
	var boss := CombatFixture.enemy(w, "boss", Vector3(0.5, 0, -3), 1000.0, 0.0, CombatantState.SIZE_BOSS)
	check(w.push_away(small, Vector3.ZERO, 2.0, "p1"), "pequeno empurrado")
	check_near(small.position.z, -5.0, 0.01, "2 m para longe da origem")
	var boss_start := boss.position
	check(not w.push_away(boss, Vector3.ZERO, 2.0, "p1"), "chefe não é empurrado")
	check_eq(boss.position, boss_start, "posição do chefe intacta")
	check_eq(CombatFixture.count_events(w.drain_events(), "displace_resisted"), 1, "resistência registrada")


func test_vortice_groups_small_and_leaves_boss_in_place() -> void:
	var w := CombatFixture.world_with_caster({"Q": "vendaval_vortice"})
	var boss := CombatFixture.enemy(w, "boss", Vector3(2, 0, -6), 1000.0, 0.0, CombatantState.SIZE_BOSS)
	var start := boss.position
	w.abilities.cast("p1", "vendaval_vortice", {"point": Vector3(0, 0, -6)})
	check_eq(boss.position, start, "chefe não é agrupado")
	check_eq(boss.hp, 1000.0 - 90.0, "mas leva o dano 1,8 × 50")


func test_two_equal_shields_from_different_sources_do_not_sum() -> void:
	var c := CombatantState.make_player("p1")
	c.add_shield("mare_cupula", 100.0, 5.0)
	c.add_shield("outra_fonte", 100.0, 5.0)
	check_eq(c.shield_total(), 100.0, "dois escudos iguais não acumulam")
	var res := c.take_hit(50.0, 2.0, Vector3(0, 0, -3))  # 100 de dano bruto
	check_eq(res["absorbed"], 100, "absorve apenas um escudo")
	check_eq(res["dealt"], 0, "nada passa")
	check_eq(c.hp, 300.0, "PV intactos")


func test_smaller_shield_from_other_source_is_ignored() -> void:
	var c := CombatantState.make_player("p1")
	c.add_shield("mare_cupula", 140.0, 5.0)
	c.add_shield("outra_fonte", 60.0, 5.0)
	check_eq(c.shield_total(), 140.0, "vale o maior")
