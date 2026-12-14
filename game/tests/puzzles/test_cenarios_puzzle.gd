extends TestCase
## Cenários de quebra-cabeça: cada um carrega como PuzzleCenario e o roteiro usa só passos conhecidos.

const SCENARIOS := ["puzzle_grade_dupla", "puzzle_corda_sino", "puzzle_tabuas_ponte", "puzzle_concha_que_fala",
	"puzzle_vento_arco", "puzzle_sequencia_faces", "puzzle_portoes_falesias", "puzzle_viga_forja", "puzzle_concha_guardada"]


func test_cada_cenario_de_puzzle_carrega() -> void:
	for name in SCENARIOS:
		var scenario := CenaCenario.named(name)
		check(scenario is PuzzleCenario, "%s estende PuzzleCenario" % name)


func test_cenario_de_puzzle_nao_e_a_base_vazia() -> void:
	for name in SCENARIOS:
		check(CenaCenario.named(name).get_script() != CenaCenario, "%s não cai na base vazia" % name)
