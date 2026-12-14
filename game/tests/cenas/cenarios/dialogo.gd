extends CenaCenario
## Cenário "dialogo": o personagem chega perto da Iara e conversa; a caixa de diálogo mostra as falas.


func build(cena: CenaTeste) -> void:
	cena.run_script([
		{"log": "dialogo: chega perto da Iara"},
		{"walk": GameConst.IARA_POS + Vector3(0.0, 0.0, 1.5)},
		{"talk": true},
		{"wait": 1.0},
	])
