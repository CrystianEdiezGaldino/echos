extends TestCase
## Ilha completa: só itens obrigatórios contam, e o sinal de "completa" sai uma única vez.


func _island() -> IslandCompletion:
	var req: Array[String] = ["grade_dupla", "siris"]
	return IslandCompletion.new("cais", req)


func test_faltam_os_obrigatorios() -> void:
	var c := _island()
	check(not c.is_complete(), "não completa no início")
	check_eq(c.missing().size(), 2, "dois itens faltando")


func test_marcar_o_ultimo_devolve_completa_uma_vez() -> void:
	var c := _island()
	check(not c.mark("grade_dupla"), "o primeiro não completa")
	check(c.mark("siris"), "o último completa")
	check(not c.mark("siris"), "repetir não completa de novo")
	check(c.is_complete(), "completa")


func test_item_opcional_ou_desconhecido_nao_conta() -> void:
	var c := _island()
	check(not c.mark("concha_opcional"), "fora da lista não conta")
	check_eq(c.missing().size(), 2, "nada mudou")
