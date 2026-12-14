extends TestCase
## Guardião do Eclipse: fases pela vida, espelho pelo avanço, anel com placa dupla, sineiros e avanço duplo.

const DT := 0.05
const SEED := 2026
const START := Vector3.ZERO
const PLATE_A := Vector3(-5.0, 0.0, 3.0)
const PLATE_B := Vector3(5.0, 0.0, 3.0)
const PLAYER_ID := "jogador"
const ECHO_ID := "eco"
const FAR_SPOT := Vector3(0.0, 0.0, -6.0)
const CLOSE_SPOT := Vector3(0.0, 0.0, 6.0)
const WALK_STEP := 0.275   # 5,5 m/s em passos de 0,05 s
const DASH_STEP := 0.7     # 14 m/s: o avanço de 4 m em 0,3 s, em passos de 0,05 s
const DASH_STEPS := 5      # 3,5 m dentro da janela de 0,3 s: já conta como avanço
const SNAP := 0.5          # ajuste de posição de uma vez (previsão corrigida pelo servidor)
const MIRROR_KIND := "guardiao_eclipse_espelho"
const RING_KIND := "guardiao_eclipse_anel"
const LUNGE_KIND := "guardiao_eclipse_avanco"
const DAMAGE_TO_PHASE_2 := 1920   # 40% de 4800: vida 2880, 60%
const DAMAGE_TO_PHASE_3 := 3600   # 75% de 4800: vida 1200, 25%
const RING_WAIT := 17.0           # o anel chega em 15 s; folga para o ataque em curso


func _boss() -> AiGuardiaoDoEclipse:
	return AiGuardiaoDoEclipse.new(START, SEED, [PLATE_A, PLATE_B])


func _player(pos: Vector3) -> Dictionary:
	return {"id": PLAYER_ID, "pos": pos, "alive": true}


func _echo(pos: Vector3) -> Dictionary:
	return {"id": ECHO_ID, "pos": pos, "alive": true, "eco": true}


func _run(boss: AiGuardiaoDoEclipse, seconds: float, targets: Array) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var t := 0.0
	while t < seconds:
		all.append_array(boss.step(DT, targets))
		t += DT
	return all


## Roda até surgir um aviso do tipo `kind` (ou estourar `max_s`). Devolve o aviso ou {}.
func _until_warning(boss: AiGuardiaoDoEclipse, kind: String, targets: Array, max_s: float) -> Dictionary:
	var t := 0.0
	while t < max_s:
		var found := AiTestUtil.of_kind(boss.step(DT, targets), "warning", kind)
		t += DT
		if not found.is_empty():
			return found[0]
	return {}


## Motivo do fim do aviso `warning_id` (executed, interrupted, cancelled), ou "" se não acabou nos eventos.
func _cleared_reason(events: Array, warning_id: String) -> String:
	for ev in events:
		if str(ev.get("type", "")) == "warning_cleared" and str(ev.get("id", "")) == warning_id:
			return str(ev.get("reason", ""))
	return ""


func _warning_kinds(events: Array) -> Array:
	var kinds: Array = []
	for ev in AiTestUtil.of_type(events, "warning"):
		kinds.append(str(ev["kind"]))
	return kinds


func _first_lunge(boss: AiGuardiaoDoEclipse) -> Dictionary:
	var t := 0.0
	while t < 40.0:
		var found := AiTestUtil.of_kind(boss.step(DT, [_player(CLOSE_SPOT)]), "warning", LUNGE_KIND)
		t += DT
		if not found.is_empty():
			return found[0]
	return {}


# --- ficha e fases ---

func test_ficha_declares_phases_ring_summons_and_strikes() -> void:
	var def := AiEnemyData.load_def("guardiao_eclipse")
	check(not def.is_empty(), "ficha carregada")
	for key in ["fases", "anel", "sineiros", "espelho"]:
		check(def.has(key), "ficha tem %s" % key)
	var golpes: Dictionary = def["golpes"]
	for key in ["chifre", "espelho", "avanco"]:
		check(golpes.has(key), "golpe %s na ficha" % key)


func test_hp_scales_with_participants() -> void:
	check_eq(AiGuardiaoDoEclipse.hp_for_participants(1), 4800, "solo")
	check_eq(AiGuardiaoDoEclipse.hp_for_participants(4), 14160, "quatro: 4800 x 2,95")
	var boss := AiGuardiaoDoEclipse.new(START, SEED, [PLATE_A, PLATE_B], 4)
	check_eq(boss.hp_max, 14160, "hp_max do grupo")
	check_eq(boss.hp, 14160, "começa cheio")


func test_phase_one_at_the_start() -> void:
	var boss := _boss()
	var events := _run(boss, 2.0, [_player(FAR_SPOT)])
	check(AiTestUtil.of_type(events, "phase_changed").is_empty(), "sem troca de fase no início")
	check_eq(boss.phase, 1, "fase 1")


func test_phase_two_at_sixty_percent() -> void:
	var boss := _boss()
	var changed := AiTestUtil.of_type(boss.take_damage(DAMAGE_TO_PHASE_2), "phase_changed")
	check_eq(changed.size(), 1, "uma troca de fase")
	check_eq(boss.phase, 2, "fase 2 com 60% da vida")
	if not changed.is_empty():
		check_eq(int(changed[0]["to"]), 2, "evento aponta fase 2")


func test_big_hit_goes_through_phases_in_order() -> void:
	var boss := _boss()
	var changed := AiTestUtil.of_type(boss.take_damage(DAMAGE_TO_PHASE_3), "phase_changed")
	check_eq(changed.size(), 2, "duas trocas numa só pancada")
	if changed.size() == 2:
		check_eq(int(changed[0]["to"]), 2, "primeiro para a fase 2")
		check_eq(int(changed[1]["to"]), 3, "depois para a fase 3")
	check_eq(boss.phase, 3, "fase 3 com 25% da vida")


# --- espelho ---

func _dash(boss: AiGuardiaoDoEclipse, from: Vector3, dir: Vector3, step: float, steps: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var pos := from
	for i in steps:
		pos += dir * step
		all.append_array(boss.step(DT, [_player(pos)]))
	return all


func test_dash_is_mirrored_from_where_it_began() -> void:
	var boss := _boss()
	var start_pos := Vector3(1.0, 0.0, -24.0)  # longe o bastante para o avanço não entrar no alcance do chifre
	_run(boss, 0.2, [_player(start_pos)])
	var events := _dash(boss, start_pos, Vector3(0.0, 0.0, 1.0), DASH_STEP, DASH_STEPS)
	var found := AiTestUtil.of_kind(events, "warning", MIRROR_KIND)
	check_eq(found.size(), 1, "um aviso de espelho")
	if found.is_empty():
		return
	var area: Dictionary = found[0]["area"]
	check_eq(str(area["shape"]), "rect", "faixa retangular")
	check((area["origin"] as Vector3).is_equal_approx(start_pos), "parte do ponto onde o avanço começou")
	check((area["dir"] as Vector3).is_equal_approx(Vector3(0.0, 0.0, 1.0)), "aponta no sentido do avanço")
	check_near(float(area["length"]), 8.0, 0.001, "8 m de comprimento")
	check_near(float(area["width"]), 2.0, 0.001, "2 m de largura")
	check_near(float(found[0]["duration"]), 1.5, 0.001, "aviso de 1,5 s")


func test_walking_does_not_trigger_mirror() -> void:
	var boss := _boss()
	var pos := Vector3(1.0, 0.0, -9.0)
	var events: Array[Dictionary] = []
	for i in 60:
		pos.z += WALK_STEP
		events.append_array(boss.step(DT, [_player(pos)]))
	check(AiTestUtil.of_kind(events, "warning", MIRROR_KIND).is_empty(), "andar não é avanço")


func test_one_snap_of_position_is_not_an_advance() -> void:
	var boss := _boss()
	var pos := Vector3(1.0, 0.0, -16.0)
	_run(boss, 0.5, [_player(pos)])
	var events := boss.step(DT, [_player(pos + Vector3(0.0, 0.0, SNAP))])
	events.append_array(_run(boss, 1.0, [_player(pos + Vector3(0.0, 0.0, SNAP))]))
	check(AiTestUtil.of_kind(events, "warning", MIRROR_KIND).is_empty(), "salto de posição não é avanço")


func test_echo_dash_does_not_trigger_mirror() -> void:
	var boss := _boss()
	var start_pos := Vector3(1.0, 0.0, -24.0)
	_run(boss, 0.2, [_echo(start_pos)])
	var events: Array[Dictionary] = []
	var pos := start_pos
	for i in DASH_STEPS:
		pos += Vector3(0.0, 0.0, DASH_STEP)
		events.append_array(boss.step(DT, [_echo(pos)]))
	check(AiTestUtil.of_kind(events, "warning", MIRROR_KIND).is_empty(), "eco não dispara o espelho")


func test_technique_is_mirrored_from_the_caster() -> void:
	var boss := _boss()
	var caster := Vector3(-1.0, 0.0, -3.0)
	var player := _player(caster)
	player["tecnica"] = Vector3(0.0, 0.0, 1.0)
	var found := AiTestUtil.of_kind(boss.step(DT, [player]), "warning", MIRROR_KIND)
	check_eq(found.size(), 1, "técnica gera espelho")
	if not found.is_empty():
		check((found[0]["area"] as Dictionary)["origin"].is_equal_approx(caster), "espelho sai de quem lançou")


# --- anel e placas ---

func test_ring_appears_in_phase_two_as_a_ring_with_one_and_a_half_seconds() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_2)
	var ring := _until_warning(boss, RING_KIND, [_player(FAR_SPOT)], RING_WAIT)
	check(not ring.is_empty(), "anel aparece em até 17 s")
	if not ring.is_empty():
		check_near(float(ring["duration"]), 1.5, 0.001, "anel com aviso de 1,5 s")
		check_eq(str((ring["area"] as Dictionary)["shape"]), "ring", "área em anel")


func test_no_ring_in_phase_one() -> void:
	var boss := _boss()
	var ring := _until_warning(boss, RING_KIND, [_player(FAR_SPOT)], RING_WAIT)
	check(ring.is_empty(), "sem anel na fase 1")


func test_ring_is_not_interrupted_by_one_plate() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_2)
	var on_one := [_player(PLATE_A)]
	var ring := _until_warning(boss, RING_KIND, on_one, RING_WAIT)
	check(not ring.is_empty(), "anel anunciado")
	if ring.is_empty():
		return
	var events := _run(boss, 2.0, on_one)
	check(_cleared_reason(events, str(ring["id"])) != "interrupted", "uma placa não interrompe")
	check(not AiTestUtil.of_type(events, "execute").is_empty(), "o anel executa")


func test_ring_is_interrupted_by_both_plates_pressed_together() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_2)
	var ring := _until_warning(boss, RING_KIND, [_player(FAR_SPOT)], RING_WAIT)
	check(not ring.is_empty(), "anel anunciado sem ninguém nas placas")
	if ring.is_empty():
		return
	var both := [_player(PLATE_A), _echo(PLATE_B)]
	var events := boss.step(DT, both)
	events.append_array(_run(boss, 1.0, both))
	check_eq(_cleared_reason(events, str(ring["id"])), "interrupted", "duas placas interrompem o anel")
	check(AiTestUtil.of_type(events, "execute").is_empty(), "o anel não executa")


func test_plates_already_pressed_when_ring_starts_need_leave_and_return() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_2)
	var both := [_player(PLATE_A), _echo(PLATE_B)]
	var ring := _until_warning(boss, RING_KIND, both, RING_WAIT)
	check(not ring.is_empty(), "anel anunciado com as duas placas já ocupadas")
	if ring.is_empty():
		return
	var still := _run(boss, 0.5, both)
	check(_cleared_reason(still, str(ring["id"])).is_empty(), "quem já estava em cima não interrompe")
	_run(boss, 0.3, [_player(FAR_SPOT), _echo(FAR_SPOT)])
	var back := _run(boss, 0.3, both)
	check_eq(_cleared_reason(back, str(ring["id"])), "interrupted", "sair e voltar às duas placas interrompe")


# --- sineiros e avanço duplo ---

func test_phase_three_summons_two_sineiros_every_twenty_seconds() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_3)
	var summons := AiTestUtil.of_type(_run(boss, 41.0, [_player(FAR_SPOT)]), "summon")
	check_eq(summons.size(), 2, "dois chamados em 41 s")
	if summons.is_empty():
		return
	check_eq(int(summons[0]["count"]), 2, "dois sineiros por chamado")
	check_eq(str(summons[0]["kind"]), "sineiro_vazio", "são sineiros vazios")
	var positions: Array = summons[0]["positions"]
	check_near((positions[0] as Vector3).distance_to(positions[1] as Vector3), 8.0, 0.01, "lados opostos a 4 m")


func test_no_summons_before_phase_three() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_2)
	check(AiTestUtil.of_type(_run(boss, 41.0, [_player(FAR_SPOT)]), "summon").is_empty(), "sem sineiros na fase 2")


func test_phase_three_lunges_twice_in_a_row() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_3)
	var kinds := _warning_kinds(_run(boss, 40.0, [_player(CLOSE_SPOT)]))
	var first := kinds.find(LUNGE_KIND)
	check(first != -1, "há avanço duplo")
	if first != -1 and first + 1 < kinds.size():
		check_eq(kinds[first + 1], LUNGE_KIND, "a segunda investida vem logo em seguida")


func test_lunge_leaves_a_free_lane_beside_it() -> void:
	var boss := _boss()
	boss.take_damage(DAMAGE_TO_PHASE_3)
	var lunge := _first_lunge(boss)
	check(not lunge.is_empty(), "avanço anunciado")
	if lunge.is_empty():
		return
	var area: Dictionary = lunge["area"]
	var dir: Vector3 = area["dir"]
	var side := Vector3(-dir.z, 0.0, dir.x)
	var mid := (area["origin"] as Vector3) + dir * 4.0
	check(AiGeometry.contains(area, mid), "o centro da faixa está na área")
	check(not AiGeometry.contains(area, mid + side * 2.0), "dois metros para o lado escapam")


# --- derrota ---

func test_defeat_stops_everything() -> void:
	var boss := _boss()
	var events := boss.take_damage(boss.hp)
	check(not AiTestUtil.of_type(events, "defeated").is_empty(), "derrota emitida")
	check(boss.is_dead(), "morto")
	check(boss.step(DT, [_player(CLOSE_SPOT)]).is_empty(), "sem eventos depois da derrota")
	check(boss.take_damage(100).is_empty(), "sem dano depois da derrota")
