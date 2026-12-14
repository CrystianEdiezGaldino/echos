extends TestCase

const START := Vector3.ZERO
const PLATE := Vector3(10, 0, 10)
const PERSON := "p1"


func _boss(n: int = 1) -> AiCervoDaMare:
	return AiCervoDaMare.new(n, 42, START, PLATE)


func _person(pos: Vector3 = Vector3(0, 0, -6)) -> Dictionary:
	return AiTestUtil.target(PERSON, pos)


## Leva o Cervo à fase 2 (PV = 65%) ou 3 (PV = 29%) pelo dano mínimo.
func _to_phase(b: AiCervoDaMare, p: int) -> Array[Dictionary]:
	var goal := int(b.hp_max * 0.65) if p == 2 else int(b.hp_max * 0.29)
	return b.take_damage(b.hp - goal)


func test_hp_scales_by_initial_participants() -> void:
	check_eq(AiCervoDaMare.hp_for_participants(1), 3600, "1")
	check_eq(AiCervoDaMare.hp_for_participants(2), 5940, "2")
	check_eq(AiCervoDaMare.hp_for_participants(3), 8280, "3")
	check_eq(AiCervoDaMare.hp_for_participants(4), 10620, "4")
	check_eq(_boss(4).defense, 20.0, "defesa")


func test_hp_not_recalculated_after_participant_leaves() -> void:
	var b := _boss(4)
	AiTestUtil.run_for(b, 5.0, [_person(), AiTestUtil.target("p2", Vector3(3, 0, 0), false)])
	AiTestUtil.run_for(b, 5.0, [_person()])
	check_eq(b.hp_max, 10620, "PV máximo fixo")
	check_eq(b.hp, 10620, "PV intacto")


func test_phase_thresholds() -> void:
	var b := _boss(1)
	check_eq(b.take_damage(1259).size(), 0, "2341 PV (65,03%) segue na fase 1")
	check_eq(b.phase, 1, "fase 1")
	var ev := b.take_damage(1)
	check_eq(AiTestUtil.of_type(ev, "phase_changed")[0]["to"], 2, "2340 PV = 65% -> fase 2")
	check_eq(b.take_damage(1260).size(), 0, "1080 PV = 30% ainda fase 2")
	check_eq(b.phase, 2, "fase 2")
	var ev3 := b.take_damage(1)
	check_eq(AiTestUtil.of_type(ev3, "phase_changed")[0]["to"], 3, "1079 PV < 30% -> fase 3")
	check_eq(AiTestUtil.of_type(ev3, "phase_changed")[0]["from"], 2, "origem")


func test_phase1_alternates_charge_and_gore_with_spec_numbers() -> void:
	var b := _boss()
	var ts := [_person()]
	var first := AiTestUtil.run_until_warning(b, "cervo_investida", ts, [], 10.0)
	var w: Dictionary = first["warning"]
	check(not w.is_empty(), "investida anunciada")
	check_near(w["duration"], 1.2, 0.0001, "aviso 1,2 s")
	check_eq(w["area"]["shape"], "rect", "faixa")
	check_eq(w["area"]["length"], 12.0, "12 m")
	check_eq(w["area"]["width"], 3.0, "3 m")
	var hits := AiTestUtil.of_type(first["events"], "hit")
	var after := AiTestUtil.run_for(b, 1.25, ts)
	hits.append_array(AiTestUtil.of_type(after, "hit"))
	check_eq(hits.size(), 1, "investida acerta quem está na faixa")
	if hits.size() == 1:
		check_eq(hits[0]["base"], 65, "dano 65")
	var exec_time: float = AiTestUtil.of_type(after, "execute")[0]["time"]
	var next := AiTestUtil.run_until_warning(b, "cervo_chifrada", [_person(b.position + Vector3(0, 0, -4))], [], 10.0)
	var g: Dictionary = next["warning"]
	check(not g.is_empty(), "chifrada anunciada")
	check_near(g["duration"], 0.9, 0.0001, "aviso 0,9 s")
	check_eq(g["area"]["shape"], "cone", "cone")
	check_eq(g["area"]["angle_deg"], 90.0, "90 graus")
	check(g["start_time"] - exec_time >= 2.0 - 0.0001, "recupera 2 s após a corrida (obtido %.2f)" % (g["start_time"] - exec_time))


func test_charge_hits_only_inside_strip_at_execution() -> void:
	var b := _boss()
	var r := AiTestUtil.run_until_warning(b, "cervo_investida", [_person()], [], 10.0)
	var area: Dictionary = r["warning"]["area"]
	var outside: Vector3 = area["origin"] + area["dir"] * 5.0 + Vector3(area["dir"].z, 0, -area["dir"].x) * 2.0
	var ev := AiTestUtil.run_for(b, 1.3, [_person(outside)])
	check_eq(AiTestUtil.of_type(ev, "hit").size(), 0, "saiu da faixa antes do golpe")
	check_eq(AiTestUtil.of_type(ev, "execute").size(), 1, "golpe executou mesmo assim")


func test_ring_every_15s_with_safe_center_and_damage() -> void:
	var b := _boss()
	_to_phase(b, 2)
	var ts := [_person()]
	var r := AiTestUtil.run_until_warning(b, "cervo_anel", ts, [], 30.0)
	var w: Dictionary = r["warning"]
	check(not w.is_empty(), "anel anunciado")
	check(w["start_time"] >= 15.0 - 0.0001 and w["start_time"] < 22.0, "primeiro anel ~15 s (obtido %.2f)" % w.get("start_time", -1.0))
	check_near(w["duration"], 1.5, 0.0001, "aviso 1,5 s")
	check_eq(w["area"]["shape"], "ring", "anel")
	check(w["area"]["inner_radius"] > 0.0, "centro seguro")
	var c: Vector3 = w["area"]["center"]
	var near := AiTestUtil.target("perto", c + Vector3(1.0, 0, 0))
	var far := AiTestUtil.target("longe", c + Vector3(6.0, 0, 0))
	var ev := AiTestUtil.run_for(b, 1.6, [near, far])
	var hits := AiTestUtil.of_type(ev, "hit")
	check_eq(hits.size(), 1, "só quem está fora do centro")
	if hits.size() == 1:
		check_eq(hits[0]["alvo"], "longe", "alvo")
		check_eq(hits[0]["base"], 55, "dano 55")
	var second := AiTestUtil.run_until_warning(b, "cervo_anel", ts, [], 30.0)
	check(not second["warning"].is_empty(), "segundo anel")
	if not second["warning"].is_empty():
		check(second["warning"]["start_time"] - w["start_time"] >= 15.0 - 0.0001, "intervalo >= 15 s")


func _ring_then(b: AiCervoDaMare) -> Dictionary:
	_to_phase(b, 2)
	return AiTestUtil.run_until_warning(b, "cervo_anel", [_person()], [], 30.0)


func test_ring_interrupted_by_person_on_plate_stuns_3s() -> void:
	var b := _boss()
	check(not _ring_then(b)["warning"].is_empty(), "anel anunciado")
	var on_plate := [_person(PLATE)]
	var ev := AiTestUtil.run_for(b, 0.2, on_plate)
	check_eq(AiTestUtil.of_type(ev, "warning_cleared")[0]["reason"], "interrupted", "aviso desfeito")
	var stun := AiTestUtil.of_type(ev, "stunned")
	check_eq(stun.size(), 1, "atordoado")
	check_eq(stun[0]["duration"], 3.0, "3 s")
	var quiet := AiTestUtil.run_for(b, 2.8, on_plate)
	check(AiTestUtil.of_type(quiet, "warning").is_empty(), "sem golpes durante o atordoamento")
	var later := AiTestUtil.run_for(b, 6.0, on_plate)
	check(not AiTestUtil.of_type(later, "warning").is_empty(), "volta a agir depois do atordoamento")
	check_eq(AiTestUtil.of_type(ev, "hit").size(), 0, "anel não acertou")


func test_ring_interrupted_by_echo_on_plate() -> void:
	var b := _boss()
	check(not _ring_then(b)["warning"].is_empty(), "anel anunciado")
	var ev := AiTestUtil.run_for(b, 0.2, [_person()], [PLATE])
	check_eq(AiTestUtil.of_type(ev, "stunned").size(), 1, "eco atordoa")
	check_eq(AiTestUtil.of_type(ev, "warning_cleared")[0]["reason"], "interrupted", "aviso desfeito")
	check_eq(b.state, AiCervoDaMare.State.STUNNED, "estado")


func test_ring_not_interrupted_if_plate_was_already_held_at_start() -> void:
	var b := _boss()
	_to_phase(b, 2)
	var holder := [_person(PLATE)]
	var r := AiTestUtil.run_until_warning(b, "cervo_anel", holder, [], 30.0)
	check(not r["warning"].is_empty(), "anel anunciado")
	var ev := AiTestUtil.run_for(b, 1.6, holder)
	check_eq(AiTestUtil.of_type(ev, "stunned").size(), 0, "sem interrupção por borda")
	check_eq(AiTestUtil.of_type(ev, "execute").size(), 1, "anel executou")


func test_phase3_two_charges_with_own_warnings_and_an_exit() -> void:
	var b := _boss()
	_to_phase(b, 3)
	var ts := [_person()]
	var r := AiTestUtil.run_until_warning(b, "cervo_investida", ts, [], 10.0)
	var a: Dictionary = r["warning"]
	var seconds := AiTestUtil.run_until_warning(b, "cervo_investida", ts, [], 3.0)
	var s: Dictionary = seconds["warning"]
	check(not a.is_empty() and not s.is_empty(), "duas investidas anunciadas")
	if a.is_empty() or s.is_empty():
		return
	check(a["id"] != s["id"], "avisos distintos")
	check_near(s["duration"], 1.2, 0.0001, "segundo aviso próprio de 1,2 s")
	check(s["start_time"] >= a["execute_time"] - 0.0001, "anunciada depois da primeira executar")
	var reach: float = GameConst.MOVE_SPEED * 1.2
	for area in [a["area"], s["area"]]:
		for pos in [Vector3(0, 0, -6), Vector3(0, 0, -2), Vector3(0, 0, -11)]:
			check(AiGeometry.exit_distance(pos, [area], reach) <= 1.76, "saída lateral em alcance")
	for p in [a["area"]["origin"] + a["area"]["dir"] * 6.0, s["area"]["origin"] + s["area"]["dir"] * 6.0]:
		check(AiGeometry.exit_distance(p, [a["area"], s["area"]], reach) <= reach, "saída mesmo com as duas faixas")
	var third := AiTestUtil.run_until_warning(b, "cervo_investida", ts, [], 3.0)
	check(third["warning"].is_empty(), "só duas seguidas; depois recupera")


func test_defeat_during_charge_cancels_everything() -> void:
	var b := _boss()
	var r := AiTestUtil.run_until_warning(b, "cervo_investida", [_person()], [], 10.0)
	var w: Dictionary = r["warning"]
	AiTestUtil.run_for(b, 0.5, [_person()])
	var ev := b.take_damage(b.hp)
	var cleared := AiTestUtil.of_type(ev, "warning_cleared")
	check_eq(cleared.size(), 1, "aviso desfeito")
	check_eq(cleared[0]["id"], w["id"], "o aviso certo")
	check_eq(cleared[0]["reason"], "cancelled", "motivo")
	check_eq(AiTestUtil.of_type(ev, "calm_ready").size(),1,"aguarda o gesto final")
	check(not b.bell_enabled and b.is_calming(),"sino ainda bloqueado")
	var lib := AiTestUtil.of_type(b.release(), "liberation")
	check_eq(lib.size(), 1, "libertação")
	check_eq(lib[0]["antlers"], "blue", "galhadas azuis")
	check(b.bell_enabled, "sino habilitado")
	check(b.is_defeated(), "derrotado")
	var later := AiTestUtil.run_for(b, 10.0, [_person(w["area"]["origin"] + w["area"]["dir"] * 5.0)])
	check_eq(later.size(), 0, "nenhum evento (nem golpe, nem aviso) depois")


func test_defeat_in_phase3_between_charges_stops_second() -> void:
	var b := _boss()
	_to_phase(b, 3)
	var ts := [_person()]
	AiTestUtil.run_until_warning(b, "cervo_investida", ts, [], 10.0)
	var ev := b.take_damage(b.hp)
	check_eq(AiTestUtil.of_type(ev, "warning_cleared").size(), 1, "primeiro cancelado")
	check_eq(AiTestUtil.run_for(b, 10.0, ts).size(), 0, "segunda investida não existe")
	check(b.is_calming(),"parado até o gesto")
	b.release()
	check_eq(b.snapshot()["antlers"], "blue", "snapshot azul")


func test_defeat_in_recovery_and_dead_boss_ignores_damage() -> void:
	var b := _boss()
	AiTestUtil.run_until_warning(b, "cervo_investida", [_person()], [], 10.0)
	AiTestUtil.run_for(b, 1.3, [_person()])  # executou, em recuperação
	var ev := b.take_damage(b.hp)
	check(AiTestUtil.of_type(ev, "warning_cleared").is_empty(), "nada pendente a desfazer")
	check_eq(AiTestUtil.of_type(ev, "liberation").size(),0,"sem liberação automática")
	check(b.take_damage(10).is_empty(),"calmo ignora dano")
	check_eq(AiTestUtil.of_type(b.release(),"liberation").size(),1,"libertação única")
	check(b.release().is_empty(),"repetir não concede duas vezes")
	check(b.take_damage(10).is_empty(), "morto ignora dano")


func test_same_seed_same_events() -> void:
	var a := _boss(2)
	var c := _boss(2)
	var ea := AiTestUtil.run_for(a, 30.0, [_person()])
	var ec := AiTestUtil.run_for(c, 30.0, [_person()])
	check_eq(str(ea), str(ec), "determinístico")
	check(ea.size() > 0, "gerou eventos")
