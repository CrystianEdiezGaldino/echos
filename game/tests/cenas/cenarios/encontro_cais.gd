extends EncontroCenario
## Cenário "encontro_cais" (Cais, encontro siris_da_grade): dois Siris de Sal saem da água quando a grade
## fecha (evento cais_grade, no segundo 6). Acalmados (zero PV), somem do jogo.

func island() -> String:
	return "cais"


func stand() -> Vector3:
	return Vector3(0.0, 0.0, -6.0)


func run_seconds() -> float:
	return 30.0


func timeline() -> Dictionary:
	return {6.0: "evento:cais_grade", 24.0: "acalmar:siris_da_grade"}
