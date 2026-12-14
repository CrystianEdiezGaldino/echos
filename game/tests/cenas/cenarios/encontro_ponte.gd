extends EncontroCenario
## Cenário "encontro_ponte" (Ponte, encontros enguias_dos_vaos e gaivota_da_placa, ambos do início). Enguias
## nos vãos e a Gaivota sobre a placa. Acalmadas as enguias, a cena segue com a gaivota.

func island() -> String:
	return "ponte"


func stand() -> Vector3:
	return Vector3(0.0, 0.0, -4.0)


func run_seconds() -> float:
	return 30.0


func timeline() -> Dictionary:
	return {22.0: "acalmar:enguias_dos_vaos", 26.0: "acalmar:gaivota_da_placa"}
