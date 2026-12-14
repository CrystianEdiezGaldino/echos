extends TestCase


func _strike(windup: float = 1.0, recovery: float = 0.5) -> AiStrike:
	var area := AiGeometry.rect(Vector3.ZERO, Vector3.FORWARD, 12.0, 3.0)
	return AiStrike.new("s:1", "teste", "dono", area, 65.0, windup, recovery, 10.0)


func test_warning_event_carries_area_and_times() -> void:
	var s := _strike()
	var w := s.warning_event()
	check_eq(w["type"], "warning", "tipo")
	check_eq(w["duration"], 1.0, "duração")
	check_eq(w["start_time"], 10.0, "início")
	check_eq(w["execute_time"], 11.0, "instante do golpe")
	check_eq(w["area"]["shape"], "rect", "área replicada")


func test_hits_only_inside_area_at_execution_instant() -> void:
	var s := _strike()
	var inside := AiTestUtil.target("dentro", Vector3(0, 0, -5))
	var outside := AiTestUtil.target("fora", Vector3(6, 0, -5))
	var dead := AiTestUtil.target("morto", Vector3(0, 0, -5), false)
	var early := s.step(0.9, [inside, outside, dead])
	check_eq(AiTestUtil.of_type(early, "hit").size(), 0, "nada antes da execução")
	var ev := s.step(0.1, [inside, outside, dead])
	var hits := AiTestUtil.of_type(ev, "hit")
	check_eq(hits.size(), 1, "um acerto")
	check_eq(hits[0]["alvo"], "dentro", "alvo")
	check_eq(hits[0]["dano"], GameConst.damage(65.0, 1.0, 0.0), "dano")
	check_eq(AiTestUtil.of_type(ev, "execute").size(), 1, "evento de execução")
	check_eq(AiTestUtil.of_type(ev, "warning_cleared")[0]["reason"], "executed", "aviso desfeito")


func test_target_leaving_before_execution_is_not_hit() -> void:
	var s := _strike()
	s.step(0.5, [AiTestUtil.target("a", Vector3(0, 0, -5))])
	var ev := s.step(0.6, [AiTestUtil.target("a", Vector3(5, 0, -5))])
	check_eq(AiTestUtil.of_type(ev, "hit").size(), 0, "saiu a tempo")


func test_defense_reduces_damage() -> void:
	var s := _strike()
	var t := AiTestUtil.target("a", Vector3(0, 0, -5))
	t["defense"] = 100.0
	var hits := AiTestUtil.of_type(s.step(1.0, [t]), "hit")
	check_eq(hits[0]["dano"], 33, "65 x 100/200")


func test_interrupt_in_windup_clears_and_never_hits() -> void:
	var s := _strike()
	s.step(0.4, [])
	var ev := s.interrupt()
	check_eq(ev.size(), 1, "um evento")
	check_eq(ev[0]["reason"], "interrupted", "motivo")
	var later := s.step(2.0, [AiTestUtil.target("a", Vector3(0, 0, -5))])
	check_eq(later.size(), 0, "sem golpe depois")
	check(s.is_done(), "terminado")
	check_eq(s.outcome, AiStrike.Outcome.INTERRUPTED, "resultado")


func test_cancel_in_recovery_has_no_warning_to_clear() -> void:
	var s := _strike()
	s.step(1.0, [])
	check(s.cancel().is_empty(), "nada a desfazer")
	check(s.is_done(), "terminado")


func test_recovery_then_done() -> void:
	var s := _strike(1.0, 2.0)
	s.step(1.0, [])
	check(not s.is_done(), "em recuperação")
	check(not s.has_pending_damage(), "sem dano pendente")
	s.step(2.0, [])
	check(s.is_done(), "fim da recuperação")


func test_large_step_still_executes_once() -> void:
	var s := _strike(1.0, 0.5)
	var ev := s.step(5.0, [AiTestUtil.target("a", Vector3(0, 0, -5))])
	check_eq(AiTestUtil.of_type(ev, "hit").size(), 1, "um acerto")
	check_eq(AiTestUtil.of_type(s.step(1.0, [AiTestUtil.target("a", Vector3(0, 0, -5))]), "hit").size(), 0, "sem repetir")
