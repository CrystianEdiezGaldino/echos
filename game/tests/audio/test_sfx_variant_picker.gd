extends TestCase
## Variações sorteadas com semente: nunca a mesma duas vezes seguidas e sempre dentro do intervalo.


func test_nunca_repete_a_mesma_variacao_seguida() -> void:
	var picker := SfxVariantPicker.new(7)
	var previous := -1
	for i in 200:
		var choice := picker.pick("eco-pronto", 3)
		check(choice != previous, "repetiu a variação %d" % choice)
		previous = choice


func test_fica_dentro_do_intervalo_e_usa_todas() -> void:
	var picker := SfxVariantPicker.new(11)
	var seen := {}
	for i in 300:
		var choice := picker.pick("altar-primeiro", 3)
		check(choice >= 0 and choice < 3, "fora do intervalo %d" % choice)
		seen[choice] = true
	check_eq(seen.size(), 3, "as três variações aparecem")


func test_mesma_semente_mesma_sequencia() -> void:
	var a := SfxVariantPicker.new(5)
	var b := SfxVariantPicker.new(5)
	for i in 20:
		check_eq(a.pick("cervo-aviso-anel", 3), b.pick("cervo-aviso-anel", 3), "sequência %d" % i)


func test_uma_variacao_ou_nenhuma_devolve_zero() -> void:
	var picker := SfxVariantPicker.new()
	check_eq(picker.pick("memoria-assobio", 1), 0, "uma variação")
	check_eq(picker.pick("cue_inexistente", 0), 0, "sem variações")
	check_eq(picker.pick("memoria-assobio", 1), 0, "de novo")
