extends TestCase
## Testes gerais dos dez adversários do capítulo 05 (fichas, aviso, área, morte, semente).

const U = preload("res://tests/ai/ai_enemy_test_util.gd")
const GRID_STEP := 1.5
const GRID_HALF := 6.0


func _warned(id: String, player_pos: Vector3 = U.PLAYER_SPOT) -> Dictionary:
	var enemy := AiEnemyRoster.create(id, U.START, U.SEED)
	var run := U.run_to_warning(enemy, player_pos, U.MAX_WARN_SECONDS)
	return {"enemy": enemy, "events": run["events"], "warning": run["warning"]}


func test_every_enemy_has_valid_data() -> void:
	for def_id in AiEnemyRoster.IDS:
		var def := AiEnemyData.load_def(def_id)
		check(not def.is_empty(), "ficha %s carrega" % def_id)
		if def.is_empty():
			continue
		check(int(def["pv"]) > 0, "%s: PV positivo" % def_id)
		check(not (def["golpes"] as Dictionary).is_empty(), "%s: tem golpes" % def_id)
		for key in def["golpes"]:
			var g: Dictionary = def["golpes"][key]
			check(["circulo", "cone", "linha"].has(str(g.get("forma", ""))), "%s.%s: forma válida" % [def_id, key])
			check(float(g.get("aviso", 0.0)) > 0.0, "%s.%s: aviso > 0" % [def_id, key])
			check(float(g.get("dano", 0.0)) > 0.0, "%s.%s: dano > 0" % [def_id, key])
			check(float(g.get("recuperacao", -1.0)) >= 0.0, "%s.%s: recuperação >= 0" % [def_id, key])


func test_every_roster_id_builds_with_data_hp() -> void:
	for def_id in AiEnemyRoster.IDS:
		var enemy := AiEnemyRoster.create(def_id, U.START, U.SEED)
		check(enemy != null, "%s cria instância" % def_id)
		if enemy != null:
			check_eq(enemy.hp, int(AiEnemyData.load_def(def_id)["pv"]), "%s PV da ficha" % def_id)
			check(not enemy.is_dead(), "%s começa vivo" % def_id)


func test_garca_hp_and_group_scale_stored_not_applied() -> void:
	var garca := AiEnemyRoster.create("garca_de_cinza", U.START, U.SEED)
	check_eq(garca.hp_max, 4200, "PV solo")
	check_eq(float(AiEnemyData.load_def("garca_de_cinza")["escala_grupo"]["pv_por_participante_extra"]), 0.65, "escala guardada")


func test_warning_precedes_hit_by_exact_windup() -> void:
	for id in AiEnemyRoster.IDS:
		var w := _warned(id)
		var warning: Dictionary = w["warning"]
		check(not warning.is_empty(), "%s avisa um golpe" % id)
		if warning.is_empty():
			continue
		check(AiTestUtil.of_type(w["events"], "hit").is_empty(), "%s: nenhum acerto antes do aviso" % id)
		var windup := float(warning["duration"])
		var after := U.run_with(w["enemy"], U.point_inside(warning["area"]), windup + 0.5)
		var hits := AiTestUtil.of_type(after, "hit")
		var executes := AiTestUtil.of_type(after, "execute")
		check_eq(executes.size(), 1, "%s: executa uma vez" % id)
		check_eq(hits.size(), 1, "%s: acerta dentro da área" % id)
		if not hits.is_empty():
			check_near(float(hits[0]["time"]) - float(warning["start_time"]), windup, 0.001, "%s: acerto no fim do aviso" % id)
			check_near(float(warning["execute_time"]) - float(warning["start_time"]), windup, 0.001, "%s: execute_time" % id)
		check(AiTestUtil.of_type(after, "warning_cleared").size() >= 1, "%s: aviso desfeito ao executar" % id)


func test_hits_exactly_inside_the_warned_area() -> void:
	for id in AiEnemyRoster.IDS:
		var base := _warned(id)
		var warning: Dictionary = base["warning"]
		check(not warning.is_empty(), "%s avisa um golpe" % id)
		if warning.is_empty():
			continue
		var windup := float(warning["duration"])
		var mismatches: Array[String] = []
		var x := -GRID_HALF
		while x <= GRID_HALF + 0.001:
			var z := -GRID_HALF
			while z <= GRID_HALF + 0.001:
				var at := Vector3(x, 0.0, z)
				var fresh := _warned(id)
				var area: Dictionary = fresh["warning"]["area"]
				var hits := AiTestUtil.of_type(U.run_with(fresh["enemy"], at, windup + 0.5), "hit")
				if (hits.size() == 1) != AiGeometry.contains(area, at):
					mismatches.append(str(at))
				z += GRID_STEP
			x += GRID_STEP
		check(mismatches.is_empty(), "%s: acerto diferente da área avisada em %s" % [id, str(mismatches.slice(0, 5))])


func test_no_damage_after_death() -> void:
	for id in AiEnemyRoster.IDS:
		var w := _warned(id)
		var warning: Dictionary = w["warning"]
		check(not warning.is_empty(), "%s avisa um golpe" % id)
		if warning.is_empty():
			continue
		var enemy: AiEnemyBase = w["enemy"]
		var death := enemy.take_damage(enemy.hp)
		check_eq(AiTestUtil.of_type(death, "defeated").size(), 1, "%s: derrota" % id)
		var cleared := AiTestUtil.of_type(death, "warning_cleared")
		check(not cleared.is_empty() and cleared[0]["reason"] == "cancelled", "%s: aviso pendente cancelado" % id)
		var later := U.run_with(enemy, U.point_inside(warning["area"]), warning["duration"] + 3.0)
		check(later.is_empty(), "%s: nada depois da morte (%d eventos)" % [id, later.size()])
		check(enemy.is_dead(), "%s: continua morto" % id)


func test_same_seed_reproduces_same_sequence() -> void:
	for id in AiEnemyRoster.IDS:
		var first := _sequence(id)
		var second := _sequence(id)
		check(not first.is_empty(), "%s: gera eventos" % id)
		check_eq(var_to_str(first), var_to_str(second), "%s: mesma semente, mesma sequência" % id)


## Sequência com o jogador andando em círculo, para exercitar aproximação e golpes.
func _sequence(id: String) -> Array[Dictionary]:
	var enemy := AiEnemyRoster.create(id, U.START, U.SEED)
	var all: Array[Dictionary] = []
	var t := 0.0
	while t < 30.0:
		var p := Vector3(3.0 * cos(t * 0.7), 0.0, 3.0 * sin(t * 0.7))
		all.append_array(U.run_with(enemy, p, U.DT))
		t += U.DT
	return all
