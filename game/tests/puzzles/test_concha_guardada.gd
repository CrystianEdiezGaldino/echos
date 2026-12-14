extends TestCase
## Concha guardada (K2): a grade só fica de pé com o eco na placa; quem atravessa nesse tempo entra na piscina;
## a concha responde só lá dentro, uma vez.

const PLAYER := "jogador"
const ECHO := [{"id": "eco", "position": PuzzleConchaGuardada.PLATE_CENTER, "authorized": true}]
const ON_PLATE := {PLAYER: PuzzleConchaGuardada.PLATE_CENTER}
const ON_GRADE := {PLAYER: PuzzleConchaGuardada.GRADE_CENTER}
const IN_POOL := {PLAYER: PuzzleConchaGuardada.SHELL_POSITION}
const FAR := {PLAYER: Vector3(-20.0, 0.0, 0.0)}


func _has(events: Array[Dictionary], type: String) -> bool:
	for ev in events:
		if str(ev["type"]) == type:
			return true
	return false


func test_sem_eco_a_grade_nao_abre_e_ninguem_entra() -> void:
	var p := PuzzleConchaGuardada.new()
	var ev := p.step(ON_GRADE, [])
	check(not _has(ev, "passagem_aberta"), "sem eco não passa")
	check(not p.grade.solid, "grade fechada")
	check(p.interact(PLAYER, PuzzleConchaGuardada.SHELL_POSITION).is_empty(), "concha não responde antes de entrar")


func test_eco_na_placa_abre_a_grade_e_libera_a_passagem() -> void:
	var p := PuzzleConchaGuardada.new()
	var ev := p.step(ON_PLATE, ECHO)
	check(_has(ev, "platform_solid_changed"), "grade muda com o eco na placa")
	check(p.grade.solid, "grade de pé")
	ev = p.step(ON_GRADE, ECHO)
	check(_has(ev, "passagem_aberta"), "atravessou enquanto a grade estava de pé")
	check(p.inside, "dentro da piscina")


func test_passagem_fica_aberta_depois_que_o_eco_sai() -> void:
	var p := PuzzleConchaGuardada.new()
	p.step(ON_PLATE, ECHO)
	p.step(ON_GRADE, ECHO)
	p.step(FAR, [])
	check(p.inside, "passagem continua liberada")
	check(not p.grade.solid, "grade já fechou de novo")


func test_grade_ocupada_por_pessoa_nao_conta_para_a_regra_do_eco() -> void:
	var p := PuzzleConchaGuardada.new()
	p.step(ON_GRADE, [])
	check(not p.grade.solid, "pessoa na placa de eco não abre a grade")
	check(not p.inside, "e não passa")


func test_concha_ouvida_resolve_uma_vez() -> void:
	var p := PuzzleConchaGuardada.new()
	p.step(ON_PLATE, ECHO)
	p.step(ON_GRADE, ECHO)
	var ev := p.interact(PLAYER, PuzzleConchaGuardada.SHELL_POSITION)
	check(_has(ev, "shell_heard"), "concha ouvida")
	check(_has(ev, "puzzle_solved"), "resolve")
	check_eq(str(ev[0]["line_id"]), PuzzleConchaGuardada.SHELL_ID, "lembrança é o id da concha")
	check(p.interact(PLAYER, PuzzleConchaGuardada.SHELL_POSITION).is_empty(), "a mesma concha não repete")


func test_longe_da_concha_nao_ouve() -> void:
	var p := PuzzleConchaGuardada.new()
	p.step(ON_PLATE, ECHO)
	p.step(ON_GRADE, ECHO)
	check(p.interact(PLAYER, Vector3(-20.0, 0.0, 0.0)).is_empty(), "fora do alcance não pega")
	check(not p.solved, "não resolve de longe")
