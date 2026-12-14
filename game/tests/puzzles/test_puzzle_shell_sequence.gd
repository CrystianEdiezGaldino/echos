extends TestCase
## Concha que fala (uma vez por concha, grupo completo) e ordem das pedras (erro reinicia, sem punição).

const SHORE := Vector3(-8, 0, -5)


func _shells() -> PuzzleTalkingShell:
	var s := PuzzleTalkingShell.new()
	s.add_shell("sino_1", SHORE, "ouviu_a", "sino")
	s.add_shell("sino_2", Vector3(0, 0, -6), "ouviu_b", "sino")
	s.add_shell("sino_3", Vector3(8, 0, -5), "ouviu_c", "sino")
	s.add_shell("opc_1", Vector3(-4, 0, 5), "opcional", "")
	return s


func test_concha_fala_uma_vez_e_so_perto() -> void:
	var s := _shells()
	check(s.interact("jogador", Vector3(-20, 0, 0)).is_empty(), "longe não pega")
	var ev := s.interact("jogador", SHORE)
	check_eq(ev.size(), 1, "uma lembrança")
	check_eq(ev[0]["line_id"], "ouviu_a", "linha da concha")
	check(s.interact("jogador", SHORE).is_empty(), "a mesma concha não repete")


func test_grupo_completo_sai_uma_vez_so_com_as_tres() -> void:
	var s := _shells()
	s.interact("jogador", SHORE)
	s.interact("jogador", Vector3(0, 0, -6))
	var ev := s.interact("jogador", Vector3(8, 0, -5))
	var done := ev.filter(func(e: Dictionary) -> bool: return e["type"] == "shell_group_complete")
	check_eq(done.size(), 1, "grupo completo uma vez")
	check_eq(done[0]["group"], "sino", "grupo sino")
	check(s.interact("jogador", Vector3(8, 0, -5)).is_empty(), "nada depois")


func test_concha_opcional_nao_fecha_grupo() -> void:
	var s := _shells()
	var ev := s.interact("jogador", Vector3(-4, 0, 5))
	check_eq(ev.size(), 1, "só a lembrança")
	check_eq(s.heard_count("sino"), 0, "grupo sino intacto")


func test_concha_duplicada_e_recusada() -> void:
	var s := _shells()
	s.add_shell("sino_1", SHORE, "x", "sino")
	check_eq(s.shells.size(), 4, "o id repetido não entra")


func _sequence() -> PuzzleSequence:
	# pedras 0 (x -6), 1 (x 0), 2 (x 6); ordem 2, 0, 1
	var stones: Array[Vector3] = [Vector3(-6, 0, 4), Vector3(0, 0, 4), Vector3(6, 0, 4)]
	var order: Array[int] = [2, 0, 1]
	return PuzzleSequence.new("faces", stones, order)


func _touch(p: PuzzleSequence, pos: Vector3) -> Array[Dictionary]:
	var out := p.step({"jogador": pos}, [])
	p.step({"jogador": Vector3(0, 0, -20)}, [])
	return out


func test_ordem_certa_resolve() -> void:
	var p := _sequence()
	_touch(p, Vector3(6, 0, 4))
	_touch(p, Vector3(-6, 0, 4))
	var ev := _touch(p, Vector3(0, 0, 4))
	check(p.solved, "resolvido na ordem 2-0-1")
	check_eq(ev.back()["type"], "puzzle_solved", "último evento resolvido")


func test_pedra_errada_reinicia_sem_punicao() -> void:
	var p := _sequence()
	var ev := _touch(p, Vector3(-6, 0, 4))
	check_eq(ev[0]["type"], "sequence_reset", "pedra 0 antes da 2 reinicia")
	check_eq(p.progress, 0, "progresso zero")
	check(not p.solved, "não resolve")


func test_pedra_da_primeira_posicao_recomeca_contando() -> void:
	var p := _sequence()
	_touch(p, Vector3(6, 0, 4))
	_touch(p, Vector3(6, 0, 4))
	_touch(p, Vector3(-6, 0, 4))
	check_eq(p.progress, 2, "a pedra 2 pisada de novo não repete o passo")


func test_ficar_em_cima_da_pedra_nao_conta_varias_vezes() -> void:
	var p := _sequence()
	for i in 10:
		p.step({"jogador": Vector3(6, 0, 4)}, [])
	check_eq(p.progress, 1, "um passo só")
