extends TestCase
## Alvo de treino, básico em combate e onda sinalizada.

const DT := CombatFixture.DT


func test_basic_attack_hits_dummy_in_front_only() -> void:
	var w := CombatFixture.world_with_caster()
	var front := w.add_training_dummy("dummy", Vector3(0, 0, -2), 600.0, 25.0)
	var back := w.add_training_dummy("back", Vector3(0, 0, 2), 600.0, 25.0)
	var res := w.basic_attack("p1")
	check(res["ok"], "golpe")
	check_eq(front.hp, 600.0 - 32.0, "0,8 × 50 com defesa 25 = 32")
	check_eq(back.hp, 600.0, "atrás não leva")


func test_dummy_never_dies_and_refills() -> void:
	var w := CombatFixture.world_with_caster()
	var d := w.add_training_dummy("dummy", Vector3(0, 0, -2), 10.0, 0.0)
	w.apply_damage("dummy", 500.0, 1.0, Vector3.ZERO, "p1")
	check_eq(d.hp, 10.0, "recarregado")
	check(d.is_alive(), "continua de pé")


func test_wave_warns_then_hits_players_inside_only() -> void:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("in", Vector3(1, 0, 0)))
	w.add_combatant(CombatantState.make_player("out", Vector3(20, 0, 0)))
	w.wave.load_default(Vector3.ZERO)
	w.wave.start()
	w.step(DT)
	var ev := w.drain_events()
	check_eq(CombatFixture.count_events(ev, "danger_warning"), 1, "aviso aberto")
	check_eq(w.get_combatant("in").hp, 300.0, "ainda sem dano")
	CombatFixture.run(w, 1.3)
	ev = w.drain_events()
	check_eq(CombatFixture.count_events(ev, "danger_cleared"), 1, "aviso encerrado")
	check_eq(w.get_combatant("in").hp, 300.0 - 40.0, "40 de poder × 1 em defesa 0")
	check_eq(w.get_combatant("out").hp, 300.0, "fora da área")


func test_wave_can_be_dodged_with_iframes() -> void:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("p1", Vector3(1, 0, 0)))
	w.wave.load_default(Vector3.ZERO)
	w.wave.start()
	CombatFixture.run(w, 1.2 - 0.1)
	w.try_dodge("p1", Vector3(0, 0, 1))  # ainda dentro do círculo de 3 m ao impactar
	CombatFixture.run(w, 0.15)
	check_eq(w.get_combatant("p1").hp, 300.0, "invulnerável no impacto")
	var starts := 0
	for e in w.drain_events():
		if e["type"] == "dodge_started":
			starts += 1
	check_eq(starts, 1, "início da esquiva marcado no relógio da simulação")


func test_wave_finishes_all_entries() -> void:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("p1", Vector3(50, 0, 0)))
	w.wave.load_default(Vector3.ZERO)
	w.wave.start()
	CombatFixture.run(w, 10.0)
	check(w.wave.finished, "onda terminou")
	check_eq(CombatFixture.count_events(w.drain_events(), "danger_warning"), 3, "três avisos")
