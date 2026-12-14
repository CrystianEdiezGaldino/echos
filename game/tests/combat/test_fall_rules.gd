extends TestCase
## Queda, reanimação e segunda chance compartilhada (T06).

const DT := CombatFixture.DT


func _duo() -> CombatWorld:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("p1", Vector3.ZERO))
	w.add_combatant(CombatantState.make_player("p2", Vector3(1, 0, 0)))
	return w


func _kill(w: CombatWorld, id: String) -> void:
	w.apply_damage(id, 1000.0, 5.0, Vector3(0, 0, -3), "boss")


func test_lethal_hit_downs_for_20_seconds() -> void:
	var w := _duo()
	_kill(w, "p2")
	var p2 := w.get_combatant("p2")
	check(p2.downed, "caído")
	check_eq(p2.hp, 0.0, "PV zerados")
	check_near(p2.downed_left, 20.0, 0.001, "20 s")
	var types: Array[String] = []
	for e in w.drain_events():
		types.append(e["type"])
	check("downed" in types, "evento de queda")
	CombatFixture.run(w, 20.1)
	check(p2.eliminated and not p2.downed, "passou prazo: observa até a próxima sala")


func test_revive_holds_3s_and_restores_40_percent() -> void:
	var w := _duo()
	_kill(w, "p2")
	check(w.set_reviving("p1", "p2")["ok"], "segurando E")
	CombatFixture.run(w, 2.9)
	check(w.get_combatant("p2").downed, "ainda caído")
	CombatFixture.run(w, 0.2)
	var p2 := w.get_combatant("p2")
	check(not p2.downed, "reanimado")
	check_eq(p2.hp, 120.0, "40% de 300")
	check_eq(w.state, CombatWorld.STATE_PLAYING, "partida segue")
	check_eq(w.retries_used, 0, "sem retomada")


func test_damage_to_reviver_interrupts_and_resets() -> void:
	var w := _duo()
	_kill(w, "p2")
	w.set_reviving("p1", "p2")
	CombatFixture.run(w, 2.0)
	w.apply_damage("p1", 50.0, 1.0, Vector3(0, 0, -3), "e")
	var p2 := w.get_combatant("p2")
	check_eq(w.get_combatant("p1").reviving_target, "", "ajuda interrompida")
	check_eq(p2.revive_progress, 0.0, "progresso zerado")
	CombatFixture.run(w, 3.5)
	check(p2.downed, "sem segurar E não reanima")
	check(w.set_reviving("p1", "p2")["ok"], "recomeça")
	CombatFixture.run(w, 3.1)
	check(not p2.downed, "reanimado após 3 s completos")


func test_revive_needs_range() -> void:
	var w := _duo()
	w.get_combatant("p1").position = Vector3(10, 0, 0)
	_kill(w, "p2")
	check_eq(w.set_reviving("p1", "p2")["reason"], "fora_de_alcance", "longe")


func test_one_downed_ally_does_not_trigger_retry() -> void:
	var w := _duo()
	_kill(w, "p2")
	check_eq(w.retries_used, 0, "outro ainda de pé")
	check_eq(w.state, CombatWorld.STATE_PLAYING, "jogando")


func test_t06_solo_one_retry_then_defeat_keeping_clock() -> void:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("p1"))
	var boss := CombatFixture.enemy(w, "boss", Vector3(0, 0, -8), 3600.0, 0.0, CombatantState.SIZE_BOSS)
	boss.hp = 1000.0
	CombatFixture.run(w, 30.0)
	var clock_before := w.time
	_kill(w, "p1")
	check_eq(w.retries_used, 1, "uma retomada")
	check_eq(w.state, CombatWorld.STATE_PLAYING, "ainda jogando")
	check_eq(boss.hp, 3600.0, "inimigos restaurados")
	check_eq(w.get_combatant("p1").hp, 300.0, "jogador restaurado")
	check(not w.get_combatant("p1").downed, "de pé")
	check_eq(w.time, clock_before, "relógio não reiniciou")
	CombatFixture.run(w, 5.0)
	check_near(w.time, clock_before + 5.0, 0.01, "relógio correndo")
	_kill(w, "p1")
	check_eq(w.state, CombatWorld.STATE_DEFEAT, "segunda queda: derrota")
	check_eq(w.retries_used, 1, "sem nova retomada")
	var types: Array[String] = []
	for e in w.drain_events():
		types.append(e["type"])
	check(types.count("room_retry") == 1, "um evento de retomada")
	check(types.count("defeat") == 1, "um evento de derrota")


func test_t06_all_players_down_triggers_retry_then_defeat() -> void:
	var w := _duo()
	_kill(w, "p1")
	_kill(w, "p2")
	check_eq(w.retries_used, 1, "todos caídos: retomada")
	check(w.get_combatant("p1").is_alive() and w.get_combatant("p2").is_alive(), "todos de pé")
	_kill(w, "p1")
	_kill(w, "p2")
	check_eq(w.state, CombatWorld.STATE_DEFEAT, "derrota")


func test_time_expired_is_defeat_without_retry() -> void:
	var w := _duo()
	w.notify_time_expired()
	check_eq(w.state, CombatWorld.STATE_DEFEAT, "derrota")
	check_eq(w.retries_used, 0, "sem retomada")


func test_disconnected_player_does_not_count_as_survivor() -> void:
	var w := _duo()
	w.set_connected("p2", false)
	_kill(w, "p1")
	check_eq(w.retries_used, 1, "só o conectado caiu: retomada")
