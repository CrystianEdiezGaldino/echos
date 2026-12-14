extends UiTestCase
## TRAVA DA BARRA DE TÉCNICAS. O criador aprovou a barra (Q, R, F, C, despertar T e eco V) e os
## 12 ícones e pediu, em 13/12/2026, que não sejam mexidos em hipótese nenhuma. Este teste
## guarda a impressão digital (SHA-256) do código e das peças da barra: se algo mudar, ele
## falha. Só atualize os valores abaixo quando o próprio criador pedir uma mudança na barra.
## Regra 8 do CONTRATOS.md e capítulo 08 da documentação.

const LOCKED := {
	"res://client/ui/hud/ui_skill_art.gd": "6be295f3214104816885fab58be552a02a0048ac1eed6c63f950e11af88c9a7d",
	"res://client/ui/hud/ui_ability_bar.gd": "7c5659136e6ff1551267a18f81b5cea5532325d886944bda97b4c8c22439b464",
	"res://client/ui/hud/ui_ability_slot.gd": "c822db5de7467b2c56d80f855aeb9abc05d2e1d3881d3e9be359bc7c6221e963",
	"res://client/ui/hud/ui_echo_widget.gd": "6f4ec9770882ed1b88eb92dbae273399132558284c9a5a32f4057bd95f5167ab",
	"res://art/ui/hud/tecnicas-painel.png": "d7337fbcdfff930dc25dffea00e74b98df504d6efb8bd4393cdf403c76562879",
	"res://art/ui/hud/tecnica-espaco.png": "34477831308b5c6fa1d22310de7ecae55f0ed276cde69868cfb3d06e424dc327",
	"res://art/ui/hud/tecnica-moldura.png": "73362f995fa12911109dcef0a9a7945bae0dc07e04157d99d63280b8e429a6b2",
	"res://art/ui/hud/tecnica-recarga.png": "1bcb3d51568f218ca7486f4576a2e0b84ad0c069b3bd42ffea0ff32c8c58a249",
	"res://art/ui/hud/tecla-placa.png": "b1bad5f7a4d0a712c4f59ede72cb3cae306e29385729151cbe965dfc502fe00d",
	"res://art/ui/hud/despertar-carregando.png": "299797b9ce7229d97702d1571ba95846b08c7007b4f5e1f74e73db4089b331ef",
	"res://art/ui/hud/despertar-pronto.png": "d864ae39a91b16f4cc1fbb4d07c10258ae10c7233f61beaa083f0af99a04f84a",
	"res://art/ui/hud/eco-icone.png": "e44d399e9f6690b32895f563ace3f7e0099726516a0f4fa589e3331e7432c244",
	"res://art/ui/hud/eco-carga-cheia.png": "ea65aeb526272935f9967fb6b14b8cc31b70152388a6465a9149a6345eebeaec",
	"res://art/ui/hud/eco-carga-vazia.png": "322694085b5e47e1381a83ac73956edc2a2d03502ba6995e47f8448938578f62",
	"res://art/ui/hud/eco-ponto-aceso.png": "a2f09a8e584c1da5cebbff3f21b67bb696a58249fd94eb3e6ed8295f581fad4d",
	"res://art/ui/hud/eco-ponto-apagado.png": "9dd113edce2f0f937040f52cf184a1da87da359b292e288721baa962fd25c917",
	"res://art/ui/icones/brasa-estopim.png": "f2a97ea60224766e54152df139b182ca9e85b78fc8ac6d02310499e552498e70",
	"res://art/ui/icones/brasa-faisca.png": "5c60ff41348f01cc576529cd044d507acfdf5dcbcf9eef2d6b255339c3aace94",
	"res://art/ui/icones/brasa-fornalha.png": "32155c6eb92cadc425eef3dbdf209d8dc99b9eda47fb1865ab78d8ecca6d487b",
	"res://art/ui/icones/brasa-rastro.png": "82cdce14c6c5279adb85820a8e95b6efb6325a8fb3bbeadef855e5b47d1db929",
	"res://art/ui/icones/mare-arco.png": "71fe91a16521936e80e490c71d3aa5b9533e07fc441249481c2bbe41b4b6d930",
	"res://art/ui/icones/mare-corrente.png": "e3fa0fadb2c4598b11fc0707dad568514d0c66c5c243aef307b7ec571ff7c02f",
	"res://art/ui/icones/mare-cupula.png": "bfa4829fa2f0d31c681a993b0bcd4d3fbff680bf2dd495dc722000a8def6d979",
	"res://art/ui/icones/mare-lago.png": "6c15a2b6ab2d96d85982e0ce2b5ce99c5ead8c6de4d3fd39432e9aeb74d09f39",
	"res://art/ui/icones/vendaval-lamina.png": "5cc47191a2b67ba2dbbf50ba8c30cf8ea8e8af772983fa064c61acdbfefec42b",
	"res://art/ui/icones/vendaval-moncao.png": "b56782010f78c5edbcde96a2d3e8aabc7a86d088aebca8abedc3e2cbf2e21591",
	"res://art/ui/icones/vendaval-salto.png": "26b8c6fec454480d6640b3defb1aa1cdd26f6826cd0c77c553cbe1a0543f72d1",
	"res://art/ui/icones/vendaval-vortice.png": "c04ef154a84679d8045617f7bfcb016a618fd0d8c5f5826362b3061d25c4e097",
}


## Texto sem \r, para a trava não quebrar se o git trocar o fim de linha.
static func _digest(path: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	if path.ends_with(".gd"):
		ctx.update(FileAccess.get_file_as_string(path).replace("\r", "").to_utf8_buffer())
	else:
		ctx.update(FileAccess.get_file_as_bytes(path))
	return ctx.finish().hex_encode()


func test_skillbar_code_and_art_are_untouched() -> void:
	for path in LOCKED.keys():
		check(FileAccess.file_exists(path), "peça trancada da barra existe: %s" % path)
		check_eq(_digest(path), str(LOCKED[path]),
				"barra de técnicas trancada pelo criador, não altere: %s" % path)
