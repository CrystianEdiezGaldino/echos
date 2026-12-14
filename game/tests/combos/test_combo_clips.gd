extends TestCase
## Ponto único de escolha de clipe (ComboClips): o nome do clipe por afinidade, tipo e golpe segue o
## contrato com o Tripo, e nada cai no clipe errado quando o modelo ainda não tem o clipe.

const CONTRACT_COMMON: Array[String] = ["rolamento", "dash", "pulo_inicio", "pulo_ar", "pulo_pouso", "reacao_golpe", "guarda"]


func test_attack_clip_by_kind_and_index() -> void:
	check_eq(ComboClips.attack_clip("vendaval", "basic", 0), "vendaval_golpe_1", "golpe 1")
	check_eq(ComboClips.attack_clip("vendaval", "basic", 3), "vendaval_golpe_4", "golpe 4")
	check_eq(ComboClips.attack_clip("mare", "basic", 2), "mare_golpe_3", "maré golpe 3")
	check_eq(ComboClips.attack_clip("brasa", "air", 0), "brasa_aereo", "aéreo")
	check_eq(ComboClips.attack_clip("brasa", "dash", 0), "brasa_dash_golpe", "dash")
	check_eq(ComboClips.attack_clip("mare", "counter", 0), "mare_contra", "contra")


func test_unknown_kind_or_affinity_gives_no_clip() -> void:
	check_eq(ComboClips.attack_clip("vendaval", "nada", 0), "", "tipo desconhecido")
	check_eq(ComboClips.attack_clip("", "basic", 0), "", "afinidade vazia")


func test_contract_lists_every_name_the_tripo_must_deliver() -> void:
	for aff in ["vendaval", "mare", "brasa"]:
		var names := ComboClips.contract(aff)
		for common in CONTRACT_COMMON:
			check(names.has(common), "%s: contrato tem %s" % [aff, common])
		check(names.has(aff + "_conjurar"), "%s: contrato tem conjurar" % aff)
		check(names.has(aff + "_aereo") and names.has(aff + "_dash_golpe") and names.has(aff + "_contra"), "%s: variações no contrato" % aff)
	check(ComboClips.contract("mare").has("mare_golpe_3"), "maré tem golpe 3")
	check(not ComboClips.contract("mare").has("mare_golpe_4"), "maré não tem golpe 4")


func test_pick_returns_empty_when_the_model_lacks_the_clip() -> void:
	var player := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	lib.add_animation("Idle", Animation.new())
	player.add_animation_library("", lib)
	check_eq(ComboClips.pick(player, "vendaval_golpe_1"), "", "sem clipe: cai na pose por código")
	check_eq(ComboClips.pick(player, "Idle"), "Idle", "clipe existente é devolvido")
	player.free()
