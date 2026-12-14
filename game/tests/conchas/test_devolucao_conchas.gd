extends TestCase
## Conchas devolvidas aos donos (epílogo, mudança 22): dados válidos, quem aparece depende do que foi achado.

const FIRST := "rede_do_pescador"
const SECOND := "nome_da_avo"


func _catalog() -> ConchaDevolucao:
	return ConchaDevolucao.load_default()


func test_dados_do_arquivo_tem_doze_conchas_com_donos_unicos() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ConchaDevolucao.DATA_PATH))
	check(typeof(data) == TYPE_DICTIONARY, "arquivo lê como dicionário")
	check(ConchaDevolucao.errors_in(data).is_empty(), "sem erros de validação")
	check_eq(_catalog().concha_ids().size(), ConchaDevolucao.EXPECTED_CONCHAS, "doze conchas")


func test_nenhuma_concha_achada_ninguem_aparece() -> void:
	check(_catalog().resolve([]).is_empty(), "sem conchas, porto vazio")


func test_so_aparece_quem_foi_achado_na_ordem_do_arquivo() -> void:
	var out := _catalog().resolve([SECOND, FIRST])
	check_eq(out.size(), 2, "dois donos")
	check_eq(out[0]["concha"], FIRST, "ordem do arquivo, não da lista")
	check_eq(out[1]["concha"], SECOND, "segunda concha")
	check_eq(out[0]["nome"], "Abílio", "nome do dono da primeira")
	check_eq(out[1]["dono"], "teodora", "dono da segunda")


func test_frase_de_volta_vem_do_dado_e_nao_e_vazia() -> void:
	var out := _catalog().resolve([FIRST])
	check(str(out[0]["frase"]).length() > 0, "frase não vazia")
	check_eq(out[0]["frase"], "Essa eu tinha dado por perdida. Obrigado por trazer de volta.", "frase do arquivo")


func test_id_desconhecido_e_repetido_sao_ignorados() -> void:
	var out := _catalog().resolve(["nao_existe", FIRST, FIRST])
	check_eq(out.size(), 1, "um dono só, sem repetir")


func test_resolve_e_deterministico() -> void:
	var a := _catalog().resolve([SECOND, FIRST, "marisqueira"])
	var b := _catalog().resolve(["marisqueira", FIRST, SECOND])
	check_eq(str(a), str(b), "mesma entrada, mesma saída")


func test_concha_da_piscina_faz_parte_das_doze() -> void:
	check(_catalog().concha_ids().has(PuzzleConchaGuardada.SHELL_ID), "a concha guardada é uma das doze")


func test_conchas_que_a_talking_shell_ouviu_viram_donos() -> void:
	var shells := PuzzleTalkingShell.new()
	shells.add_shell(FIRST, Vector3.ZERO, FIRST, "")
	shells.add_shell(SECOND, Vector3(5, 0, 0), SECOND, "")
	shells.interact("jogador", Vector3.ZERO)
	var out := _catalog().resolve(shells.heard.keys())
	check_eq(out.size(), 1, "só a concha ouvida devolve um dono")
	check_eq(out[0]["concha"], FIRST, "a ouvida")


func test_validacao_pega_dado_quebrado() -> void:
	var bad := {
		"conchas": [{"id": "a", "dono": "x"}, {"id": "a", "dono": "y"}],
		"donos": [{"id": "x", "nome": "X"}],
	}
	var problems := ConchaDevolucao.errors_in(bad)
	check(problems.size() >= 3, "quantidade, id repetido e dono inexistente")
	check(not ConchaDevolucao.from_dictionary(bad).concha_ids().size() > 0, "dado inválido não carrega")


func test_cenario_do_epilogo_carrega() -> void:
	check(CenaCenario.named("epilogo_conchas").get_script() != CenaCenario, "epilogo_conchas existe")
