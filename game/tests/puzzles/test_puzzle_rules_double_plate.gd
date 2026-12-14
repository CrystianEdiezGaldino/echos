extends TestCase
## Regras comuns (PuzzleRules) e placa dupla (PuzzleDoublePlate): eco autorizado x pessoa, mesmo passo, trava.

const A := Vector3(-5, 0, 0)
const B := Vector3(5, 0, 0)


func _echo(pos: Vector3, authorized: bool = true) -> Array:
	return [{"id": "eco", "position": pos, "authorized": authorized}]


func test_area_retangular_no_plano_xz() -> void:
	check(PuzzleRules.inside(Vector3(0.9, 3.0, -0.9), Vector3.ZERO, Vector2(2, 2)), "dentro, altura ignorada")
	check(not PuzzleRules.inside(Vector3(1.1, 0, 0), Vector3.ZERO, Vector2(2, 2)), "fora pela borda")


func test_regra_echo_ignora_pessoa_e_eco_nao_autorizado() -> void:
	check(not PuzzleRules.occupied(PuzzleRules.SOURCE_ECHO, A, Vector2(2, 2), {"p": A}, []), "pessoa não conta")
	check(not PuzzleRules.occupied(PuzzleRules.SOURCE_ECHO, A, Vector2(2, 2), {}, _echo(A, false)), "eco sem autorização não conta")
	check(PuzzleRules.occupied(PuzzleRules.SOURCE_ECHO, A, Vector2(2, 2), {}, _echo(A)), "eco autorizado conta")


func test_regra_any_aceita_pessoa_ou_eco() -> void:
	check(PuzzleRules.occupied(PuzzleRules.SOURCE_ANY, A, Vector2(2, 2), {"p": A}, []), "pessoa conta")
	check(PuzzleRules.occupied(PuzzleRules.SOURCE_ANY, A, Vector2(2, 2), {}, _echo(A)), "eco conta")


func test_regra_invalida_e_reconhecida() -> void:
	check(PuzzleRules.is_rule("echo") and PuzzleRules.is_rule("person") and PuzzleRules.is_rule("any"), "três regras válidas")
	check(not PuzzleRules.is_rule("qualquer"), "regra desconhecida recusada")


func test_placa_dupla_abre_so_com_as_duas_ao_mesmo_tempo() -> void:
	var p := PuzzleDoublePlate.new("grade", A, B)
	var ev := p.step({"jogador": B}, _echo(A))
	check(p.holds_a and p.holds_b, "as duas ocupadas")
	check(p.solved, "ocupadas no mesmo passo: resolve")
	check_eq(ev.size(), 2, "mudança das duas placas + resolvido") 
	check_eq(ev.back()["type"], "puzzle_solved", "último evento é resolvido")


func test_placa_dupla_so_a_pessoa_em_a_nao_resolve() -> void:
	var p := PuzzleDoublePlate.new("grade", A, B)
	p.step({"jogador": A, "outro": B}, [])
	check(not p.holds_a, "A exige eco: pessoa em A não serve")
	check(not p.solved, "não resolve")


func test_placa_dupla_eco_em_a_e_jogador_em_b_com_eventos_so_na_mudanca() -> void:
	var p := PuzzleDoublePlate.new("grade", A, B)
	var first := p.step({}, _echo(A))
	check_eq(first.size(), 1, "só a mudança da placa A")
	check_eq(first[0]["a"], true, "A ocupada")
	check(p.step({}, _echo(A)).is_empty(), "sem mudança, sem evento")
	var solved := p.step({"jogador": B}, _echo(A))
	check(p.solved, "resolvida")
	check_eq(solved.back()["type"], "puzzle_solved", "resolvido")


func test_placa_dupla_nao_fecha_depois_de_resolvida() -> void:
	var p := PuzzleDoublePlate.new("grade", A, B)
	p.step({"jogador": B}, _echo(A))
	var later := p.step({}, [])
	check(later.is_empty(), "depois de resolvida, nada mais")
	check(p.solved, "continua resolvida")


func test_placa_dupla_eco_de_duas_placas_com_regra_person_em_ambas() -> void:
	var p := PuzzleDoublePlate.new("dupla", A, B, PuzzleRules.SOURCE_PERSON, PuzzleRules.SOURCE_PERSON)
	p.step({"um": A, "dois": B}, [])
	check(p.solved, "duas pessoas nas duas placas resolvem")
