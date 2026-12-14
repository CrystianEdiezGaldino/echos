extends TestCase


func test_xp_formula_and_total_to_30() -> void:
	check_eq(ProgressionCurve.xp_to_next(1), 100, "n1")
	check_eq(ProgressionCurve.xp_to_next(2), 140, "n2")
	check_eq(ProgressionCurve.xp_to_next(29), 1220, "n29")
	check_eq(ProgressionCurve.xp_to_next(30), 0, "n30")
	check_eq(ProgressionCurve.total_xp_to_reach(30), 19140, "total")


func test_apply_xp_levels_up_with_leftover() -> void:
	var r := ProgressionCurve.apply_xp(1, 0, 500)
	check_eq(r["level"], 4, "nivel")
	check_eq(r["xp"], 80, "sobra")
	check_eq(r["levels_gained"], 3, "subiu")


func test_cap_at_30_discards_xp() -> void:
	var r := ProgressionCurve.apply_xp(29, 0, 1220 + 500)
	check_eq(r["level"], 30, "nivel")
	check_eq(r["xp"], 0, "xp zerado")
	check_eq(r["discarded"], 500, "descartado")
	check(r["capped"], "capped")
	var again := ProgressionCurve.apply_xp(30, 0, 100)
	check_eq(again["gained"], 0, "sem ganho")
	check_eq(again["discarded"], 100, "descartou")


func test_stats_scale_per_level() -> void:
	check_near(ProgressionCurve.hp_max(5), 300.0 + 32.0, 0.001, "pv")
	check_near(ProgressionCurve.power(5), 50.0 + 8.0, 0.001, "poder")


func test_technique_unlocks_and_notices() -> void:
	check_eq(ProgressionRules.technique_count_unlocked(1), 2, "n1")
	check_eq(ProgressionRules.technique_count_unlocked(3), 3, "n3")
	check_eq(ProgressionRules.technique_count_unlocked(5), 4, "n5")
	var notices := ProgressionRules.unlock_notices(1, 5)
	check("bancada" in notices, "bancada no 5")
	check("tecnica_liberada:nivel_3" in notices, "tecnica 3")
	check("escolha:passiva_1" in ProgressionRules.unlock_notices(9, 10), "passiva no 10")
	check("escolha:escola_2" in ProgressionRules.unlock_notices(14, 15), "escola no 15")
	check("escolha:passiva_2" in ProgressionRules.unlock_notices(19, 20), "passiva 2 no 20")
