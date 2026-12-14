extends TestCase
## Estado do combatente: números base, dano, guarda, esquiva, básico, regeneração.

const DT := 1.0 / 30.0


func _p() -> CombatantState:
	return CombatantState.make_player("p1", Vector3.ZERO)


func _run(c: CombatantState, seconds: float) -> void:
	for i in int(round(seconds / DT)):
		c.step(DT)


func test_base_stats() -> void:
	var c := _p()
	check_eq(c.hp, 300.0, "PV")
	check_eq(c.power, 50.0, "poder")
	check_eq(c.mana, 100.0, "mana")
	check_eq(c.stamina, 100.0, "vigor")


func test_damage_formula_power50_coef2_def25_is_80() -> void:
	var c := _p()
	c.defense = 25.0
	var res := c.take_hit(50.0, 2.0, Vector3(0, 0, 5))
	check_eq(res["dealt"], 80, "dano")
	check_eq(c.hp, 220.0, "PV restantes")


func test_guard_front_vs_back_same_hit() -> void:
	var front := _p()
	front.defense = 25.0
	front.set_guard(true)
	var back := _p()
	back.defense = 25.0
	back.set_guard(true)
	# Jogador olha para -Z. Golpe vindo de -Z é pela frente, de +Z pelas costas.
	var rf := front.take_hit(50.0, 2.0, Vector3(0, 0, -3))
	var rb := back.take_hit(50.0, 2.0, Vector3(0, 0, 3))
	check_eq(rf["dealt"], 32, "pela frente com guarda (60% a menos)")
	check(rf["guarded"], "guarda marcada")
	check_eq(rb["dealt"], 80, "pelas costas ignora a guarda")
	check(not rb["guarded"], "sem guarda atrás")


func test_guard_sector_is_120_degrees() -> void:
	var c := _p()
	c.set_guard(true)
	# 55° do eixo frontal: dentro (meio-ângulo 60°). 65°: fora.
	var inside := Vector3(sin(deg_to_rad(55.0)), 0, -cos(deg_to_rad(55.0))) * 3.0
	var outside := Vector3(sin(deg_to_rad(65.0)), 0, -cos(deg_to_rad(65.0))) * 3.0
	check(c.take_hit(50.0, 1.0, inside)["guarded"], "55° guardado")
	check(not c.take_hit(50.0, 1.0, outside)["guarded"], "65° não guardado")


func test_guard_costs_20_stamina_per_second() -> void:
	var c := _p()
	c.set_guard(true)
	_run(c, 1.0)
	check_near(c.stamina, 80.0, 0.5, "vigor após 1 s de guarda")


func test_guard_breaks_when_stamina_runs_out() -> void:
	var c := _p()
	c.stamina = 5.0
	c.set_guard(true)
	_run(c, 1.0)
	check(not c.guarding, "guarda caiu")
	check_eq(c.stamina, 0.0, "vigor zerado")
	check(not c.set_guard(true), "sem vigor não guarda")


func test_mana_regen_6_per_second() -> void:
	var c := _p()
	c.spend_mana(50.0)
	_run(c, 1.0)
	check_near(c.mana, 56.0, 0.1, "mana após 1 s")


func test_stamina_regen_waits_one_second_then_18_per_second() -> void:
	var c := _p()
	c.spend_stamina(40.0)
	_run(c, 0.9)
	check_near(c.stamina, 60.0, 0.01, "sem regeneração antes de 1 s")
	_run(c, 1.1)  # total 2 s: 1 s de espera + 1 s regenerando
	check_near(c.stamina, 78.0, 0.8, "18/s após o repouso")


func test_dodge_moves_4m_in_03s_and_costs_30() -> void:
	var c := _p()
	var res := c.try_dodge(Vector3.RIGHT)
	check(res["ok"], "esquiva aceita")
	check_eq(c.stamina, 70.0, "custo 30")
	_run(c, GameConst.DODGE_TIME)
	check_near(c.position.x, 4.0, 0.01, "4 m")
	check(not c.is_dodging(), "terminou em 0,3 s")


func test_dodge_invulnerability_window_is_018s() -> void:
	var c := _p()
	c.try_dodge(Vector3.RIGHT)
	check_eq(c.take_hit(50.0, 1.0, Vector3(5, 0, 0))["result"], "dodged", "t=0 invulnerável")
	for i in 5:  # 0,1667 s
		c.step(DT)
	check_eq(c.take_hit(50.0, 1.0, Vector3(5, 0, 0))["result"], "dodged", "t=0,167 ainda invulnerável")
	c.step(DT)  # 0,2 s
	check_eq(c.take_hit(50.0, 1.0, Vector3(5, 0, 0))["result"], "hit", "t=0,2 vulnerável (ainda esquivando)")
	check(c.is_dodging(), "ainda em movimento")


func test_dodge_denied_without_stamina_and_keeps_stamina() -> void:
	var c := _p()
	c.stamina = 20.0
	var res := c.try_dodge(Vector3.RIGHT)
	check(not res["ok"], "negada")
	check_eq(c.stamina, 20.0, "vigor intacto")
	check(not c.is_dodging(), "não esquiva")


func test_basic_chain_and_interval() -> void:
	var c := _p()
	var r1 := c.try_basic()
	check_eq(r1["coefficient"], 0.8, "pulso 1")
	check(not c.try_basic()["ok"], "dentro dos 0,4 s trava")
	_run(c, 0.4)
	check_eq(c.try_basic()["coefficient"], 0.9, "pulso 2")
	_run(c, 0.4)
	check_eq(c.try_basic()["coefficient"], 1.3, "pulso 3")
	_run(c, 0.4)
	check_eq(c.try_basic()["coefficient"], 0.8, "volta ao 1")


func test_basic_chain_resets_after_idle() -> void:
	var c := _p()
	c.try_basic()
	_run(c, 2.0)
	check_eq(c.try_basic()["coefficient"], 0.8, "corrente reiniciada")


func test_dodge_cancels_basic_recovery() -> void:
	var c := _p()
	c.try_basic()
	check(c.basic_lock > 0.0, "em recuperação")
	c.try_dodge(Vector3.RIGHT)
	check_eq(c.basic_lock, 0.0, "recuperação cancelada")
	_run(c, GameConst.DODGE_TIME + DT)
	check(c.try_basic()["ok"], "básico logo após a esquiva")


func test_equal_shields_keep_the_larger() -> void:
	var c := _p()
	c.add_shield("cupula", 100.0, 5.0)
	c.add_shield("cupula", 60.0, 5.0)
	check_eq(c.shield_total(), 100.0, "mantém o maior")
	c.add_shield("cupula", 140.0, 5.0)
	check_eq(c.shield_total(), 140.0, "substitui pelo maior")
	c.add_shield("outro", 10.0, 5.0)
	check_eq(c.shield_total(), 140.0, "escudo menor de outra fonte não soma (vale o maior)")


func test_shield_absorbs_before_hp() -> void:
	var c := _p()
	c.add_shield("cupula", 30.0, 5.0)
	var res := c.take_hit(50.0, 2.0, Vector3(0, 0, -3))  # 100
	check_eq(res["absorbed"], 30, "absorvido")
	check_eq(res["dealt"], 70, "restante no PV")
	check_eq(c.hp, 230.0, "PV")
