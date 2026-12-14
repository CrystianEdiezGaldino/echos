extends TestCase
## Mecânicas próprias de cada adversário do capítulo 05 (escudo, repetição, cura, reforço,
## trilha, casca, alternância e fumaça da Garça).

const U = preload("res://tests/ai/ai_enemy_test_util.gd")
const ALONE := Vector3(0.0, 0.0, 0.0)


func _ally(id: String, pos: Vector3, flags: Dictionary = {}) -> Dictionary:
	var t := AiTestUtil.target(id, pos)
	t["ally"] = true
	t.merge(flags)
	return t


func test_vigia_front_shield_passes_only_fraction() -> void:
	var vigia := AiEnemyRoster.create("vigia_oco", U.START, U.SEED)
	var hp_before := vigia.hp
	vigia.take_damage_from(100, Vector3(0, 0, -5))  # frente: facing inicial é -Z
	check_eq(hp_before - vigia.hp, 25, "dano de frente reduzido a 25%")


func test_vigia_back_attack_deals_full_damage() -> void:
	var vigia := AiEnemyRoster.create("vigia_oco", U.START, U.SEED)
	var hp_before := vigia.hp
	vigia.take_damage_from(100, Vector3(0, 0, 5))  # costas
	check_eq(hp_before - vigia.hp, 100, "dano de costas integral")


func test_vigia_turns_slowly_so_back_is_reachable() -> void:
	var vigia := AiEnemyRoster.create("vigia_oco", U.START, U.SEED)
	var behind := Vector3(0, 0, 8)
	U.run_with(vigia, behind, 1.0)
	check(vigia.facing.dot(Vector3(0, 0, 1)) < 0.0, "ainda não voltou às costas após 1 s")
	U.run_with(vigia, behind, 3.0)
	check(vigia.facing.dot(Vector3(0, 0, 1)) > 0.99, "volta às costas depois de girar")


func test_eco_repeats_previous_advance_direction() -> void:
	var eco := AiEnemyRoster.create("eco_perdido", U.START, U.SEED)
	var first := U.run_to_warning(eco, Vector3(2.5, 0, 0), U.MAX_WARN_SECONDS)
	check(not first["warning"].is_empty(), "primeiro aviso")
	U.run_with(eco, Vector3(0, 0, 2.5), 3.0)  # jogador muda de lugar durante a recuperação
	var second := U.run_to_warning(eco, Vector3(0, 0, 2.5), U.MAX_WARN_SECONDS)
	check(not second["warning"].is_empty(), "segundo aviso")
	if second["warning"].is_empty():
		return
	var dir: Vector3 = second["warning"]["area"]["dir"]
	check(dir.distance_to(Vector3(1, 0, 0)) < 0.001, "repete o avanço anterior (+X), não a posição atual")


func test_musgo_heals_wounded_ally_when_channel_completes() -> void:
	var musgo := AiEnemyRoster.create("musgo_vivo", U.START, U.SEED)
	var ally := _ally("aliado", Vector3(3, 0, 0), {"ferido": true})
	var ev := U.run_with(musgo, Vector3(0, 0, -10), 2.5, [ally])
	var starts := AiTestUtil.of_type(ev, "channel_warning")
	check_eq(starts.size(), 1, "canaliza a cura")
	if not starts.is_empty():
		check_eq(starts[0]["alvo"], "aliado", "alvo do vínculo visível")
	var heals := AiTestUtil.of_type(ev, "heal")
	check_eq(heals.size(), 1, "cura uma vez")
	if not heals.is_empty():
		check_eq(heals[0]["amount"], 40, "valor da cura")
		check_eq(heals[0]["alvo"], "aliado", "cura o aliado")


func test_musgo_damage_interrupts_heal() -> void:
	var musgo := AiEnemyRoster.create("musgo_vivo", U.START, U.SEED)
	var ally := _ally("aliado", Vector3(3, 0, 0), {"ferido": true})
	U.run_with(musgo, Vector3(0, 0, -10), 1.0, [ally])
	check(musgo.is_channeling(), "cura em andamento")
	var cut := musgo.take_damage(5)
	var cleared := AiTestUtil.of_type(cut, "channel_cleared")
	check(not cleared.is_empty() and cleared[0]["reason"] == "interrupted", "dano interrompe a cura")
	var after := U.run_with(musgo, Vector3(0, 0, -10), 3.0, [ally])
	check(AiTestUtil.of_type(after, "heal").is_empty(), "sem cura depois de interromper")


func test_sineiro_channels_reinforcements_then_summons() -> void:
	var sineiro := AiEnemyRoster.create("sineiro_vazio", U.START, U.SEED)
	var ev := U.run_with(sineiro, U.PLAYER_SPOT, 3.2)
	check_eq(AiTestUtil.of_type(ev, "channel_warning").size(), 1, "aviso de canalização")
	var summons := AiTestUtil.of_type(ev, "summon")
	check_eq(summons.size(), 1, "invoca uma vez")
	if not summons.is_empty():
		check_eq(summons[0]["count"], 2, "quantidade")
		check_eq(summons[0]["reforco"], "eco_perdido", "tipo de reforço")


func test_sineiro_damage_cancels_channel_and_summon_waits() -> void:
	var sineiro := AiEnemyRoster.create("sineiro_vazio", U.START, U.SEED)
	U.run_with(sineiro, U.PLAYER_SPOT, 1.0)
	var cut := AiTestUtil.of_type(sineiro.take_damage(1), "channel_cleared")
	check(not cut.is_empty() and cut[0]["reason"] == "interrupted", "cancelamento pelo dano")
	var after := U.run_with(sineiro, Vector3(0, 0, 0.0) + U.PLAYER_SPOT, 5.0)
	check(AiTestUtil.of_type(after, "channel_warning").is_empty(), "nova canalização só depois da espera")
	check(AiTestUtil.of_type(after, "summon").is_empty(), "sem reforço cancelado")


func test_caramujo_trail_has_visible_start_and_end() -> void:
	var caramujo := AiEnemyRoster.create("caramujo", U.START, U.SEED)
	var ev := U.run_with(caramujo, Vector3(10, 0, 0), 5.5)
	var started := AiTestUtil.of_type(ev, "trail_started")
	check_eq(started.size(), 1, "primeira trilha aos 5 s")
	if started.is_empty():
		return
	var center: Vector3 = started[0]["area"]["center"]
	check(caramujo.slowed_at(center), "quem está na trilha fica lento")
	var ended := U.run_with(caramujo, Vector3(10, 0, 0), 6.5)
	check_eq(AiTestUtil.of_type(ended, "trail_ended").size(), 1, "fim da trilha visível")
	check(not caramujo.slowed_at(center), "fora da trilha depois do fim")


func test_coral_shell_halves_damage_only_with_minor_alive() -> void:
	var coral := AiEnemyRoster.create("caranguejo_coral", U.START, U.SEED)
	var minor := _ally("caranguejo_menor", Vector3(1, 0, 0), {"menor": true})
	coral.step(U.DT, [U.player(Vector3(10, 0, 0)), minor])
	var hp_before := coral.hp
	coral.take_damage(100)
	check_eq(hp_before - coral.hp, 50, "casca com menor vivo")
	var alone := AiEnemyRoster.create("caranguejo_coral", U.START, U.SEED)
	alone.step(U.DT, [U.player(Vector3(10, 0, 0))])
	var hp_alone := alone.hp
	alone.take_damage(100)
	check_eq(hp_alone - alone.hp, 100, "sem menor, dano integral")


func test_garca_alternates_fan_and_landing() -> void:
	var garca := AiEnemyRoster.create("garca_de_cinza", U.START, U.SEED)
	var first := U.run_to_warning(garca, U.PLAYER_SPOT, U.MAX_WARN_SECONDS)
	check_eq(first["warning"].get("kind", ""), "garca_de_cinza_leque", "primeiro: leque")
	var second := U.run_to_warning(garca, U.PLAYER_SPOT, U.MAX_WARN_SECONDS)
	check_eq(second["warning"].get("kind", ""), "garca_de_cinza_pouso", "segundo: pouso")
	if not second["warning"].is_empty():
		var area: Dictionary = second["warning"]["area"]
		check_eq(area["shape"], "ring", "pouso é círculo")
		check_near(float(area["outer_radius"]), 3.0, 0.001, "raio do pouso")
		check(AiGeometry.flat(area["center"] - U.PLAYER_SPOT).length() < 0.001, "pouso no jogador")


func test_garca_smoke_blocks_damage_until_both_valves_open() -> void:
	var garca := AiEnemyRoster.create("garca_de_cinza", U.START, U.SEED) as AiGarcaDeCinza
	garca.hp = 2000  # abaixo de metade (2100)
	var far := AiTestUtil.target("jogador", Vector3(0, 0, 30))
	var smoke := garca.step(U.DT, [far])
	check(not AiTestUtil.of_type(smoke, "smoke_started").is_empty(), "fumaça começa")
	var blocked := garca.take_damage(100)
	check_eq(garca.hp, 2000, "dano bloqueado pela fumaça")
	check_eq(AiTestUtil.of_type(blocked, "smoke_blocked").size(), 1, "bloqueio avisado")
	# Eco a 6 m da válvula 1 por 2 s, depois a 6 m da válvula 2 por 2 s.
	var echo_a := AiTestUtil.target("eco", Vector3(-8.0, 0.0, -6.0))
	var echo_b := AiTestUtil.target("eco", Vector3(8.0, 0.0, -6.0))
	var opened: Array[Dictionary] = []
	for i in 42:
		opened.append_array(garca.step(U.DT, [AiTestUtil.target("jogador", Vector3(0, 0, 30)), echo_a]))
	check_eq(AiTestUtil.of_type(opened, "valve_opened").size(), 1, "válvula 1 abre")
	for i in 42:
		opened.append_array(garca.step(U.DT, [AiTestUtil.target("jogador", Vector3(0, 0, 30)), echo_b]))
	check_eq(AiTestUtil.of_type(opened, "valve_opened").size(), 2, "válvula 2 abre")
	check(not AiTestUtil.of_type(opened, "smoke_cleared").is_empty(), "fumaça dissipa")
	garca.take_damage(100)
	check_eq(garca.hp, 1900, "com as válvulas abertas, o dano volta")
