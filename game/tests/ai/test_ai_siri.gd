extends TestCase

const FAR := Vector3(0, 0, -6)


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	return r


func _run_until_type(s: AiSiriDeSal, type: String, targets: Array, max_s: float) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var t := 0.0
	while t < max_s:
		var ev := s.step(AiTestUtil.DT, targets)
		all.append_array(ev)
		t += AiTestUtil.DT
		if not AiTestUtil.of_type(ev, type).is_empty():
			break
	return all


func test_siri_raises_pincer_before_hitting() -> void:
	var s := AiSiriDeSal.new("siri_1", Vector3.ZERO, _rng())
	var ts := [AiTestUtil.target("p", FAR)]
	var ev := _run_until_type(s, "hit", ts, 15.0)
	var warnings := AiTestUtil.of_type(ev, "warning")
	var hits := AiTestUtil.of_type(ev, "hit")
	check_eq(warnings.size(), 1, "um aviso")
	check_eq(hits.size(), 1, "um acerto")
	if warnings.size() == 1 and hits.size() == 1:
		check_eq(warnings[0]["kind"], "siri_pinca", "tipo")
		check_near(hits[0]["time"] - warnings[0]["start_time"], AiSiriDeSal.PINCER_WINDUP, 0.001, "aviso antes do acerto")
		check_eq(hits[0]["base"], 30, "dano base")


func test_flanking_after_warning_avoids_hit() -> void:
	var s := AiSiriDeSal.new("siri_1", Vector3.ZERO, _rng())
	var ts := [AiTestUtil.target("p", FAR)]
	var ev := _run_until_type(s, "warning", ts, 15.0)
	check_eq(AiTestUtil.of_type(ev, "warning").size(), 1, "aviso surgiu")
	var flank := [AiTestUtil.target("p", s.position + Vector3(2.0, 0, 0))]  # lateral à direção travada (-Z)
	var after: Array[Dictionary] = []
	for i in 40:
		after.append_array(s.step(AiTestUtil.DT, flank))
	check_eq(AiTestUtil.of_type(after, "execute").size(), 1, "golpe executou")
	check_eq(AiTestUtil.of_type(after, "hit").size(), 0, "contornou")


func test_death_during_windup_cancels_strike() -> void:
	var s := AiSiriDeSal.new("siri_1", Vector3.ZERO, _rng())
	var ts := [AiTestUtil.target("p", FAR)]
	_run_until_type(s, "warning", ts, 15.0)
	var ev := s.take_damage(AiSiriDeSal.MAX_HP)
	check_eq(AiTestUtil.of_type(ev, "warning_cleared")[0]["reason"], "cancelled", "aviso desfeito")
	check_eq(AiTestUtil.of_type(ev, "defeated").size(), 1, "derrotado")
	var later: Array[Dictionary] = []
	for i in 60:
		later.append_array(s.step(AiTestUtil.DT, [AiTestUtil.target("p", s.position)]))
	check_eq(later.size(), 0, "morto não ataca")


func test_dock_pair_keeps_lane_to_walk_around() -> void:
	var d := AiDockEncounter.new(3, Vector3.ZERO)
	var a := d.siris[0]
	var b := d.siris[1]
	var lane := AiGeometry.flat(b.position - a.position).length() - 2.0 * AiSiriDeSal.BODY_RADIUS
	check(lane >= 2.0, "corredor entre os dois >= 2 m (obtido %.2f)" % lane)


func test_dock_pair_strikes_are_staggered_and_leave_exit() -> void:
	var d := AiDockEncounter.new(3, Vector3.ZERO)
	var player := AiTestUtil.target("p", Vector3(0, 0, -2.5))
	var warnings: Array[Dictionary] = []
	var t := 0.0
	while t < 20.0 and warnings.size() < 2:
		warnings.append_array(AiTestUtil.of_type(d.step(AiTestUtil.DT, [player]), "warning"))
		t += AiTestUtil.DT
	check_eq(warnings.size(), 2, "os dois erguem a pinça")
	if warnings.size() == 2:
		check(absf(warnings[1]["start_time"] - warnings[0]["start_time"]) >= 0.5, "avisos escalonados")
		var areas := [warnings[0]["area"], warnings[1]["area"]]
		var reach := AiSiriDeSal.PINCER_RADIUS + 1.0
		for pos in [Vector3(-2, 0, 0), Vector3(2, 0, 0), Vector3(0, 0, 1)]:
			check(AiGeometry.exit_distance(pos, areas, reach) < INF, "há saída a partir de %s" % str(pos))


func test_dock_separation_restores_min_spacing() -> void:
	var d := AiDockEncounter.new(3, Vector3.ZERO)
	d.siris[1].position = d.siris[0].position + Vector3(1.0, 0, 0)
	d.step(AiTestUtil.DT, [])
	var dist := AiGeometry.flat(d.siris[1].position - d.siris[0].position).length()
	check(dist >= AiDockEncounter.MIN_SPACING - 0.001, "afastados (%.2f)" % dist)


func test_dock_cleared_event_once() -> void:
	var d := AiDockEncounter.new(3, Vector3.ZERO)
	check(AiTestUtil.of_type(d.take_damage("siri_1", AiSiriDeSal.MAX_HP), "encounter_cleared").is_empty(), "ainda resta um")
	var ev := d.take_damage("siri_2", AiSiriDeSal.MAX_HP)
	check_eq(AiTestUtil.of_type(ev, "encounter_cleared").size(), 1, "cais limpo")
	check(d.is_cleared(), "limpo")
	check(AiTestUtil.of_type(d.take_damage("siri_2", 5), "encounter_cleared").is_empty(), "não repete")
