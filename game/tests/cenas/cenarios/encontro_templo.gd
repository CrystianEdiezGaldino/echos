extends EncontroCenario
## Cenário "encontro_templo" (Templo, três encontros): a Água-viva no canal; o Musgo Vivo chega com o segundo
## altar aceso e cura a Água-viva ferida; o Vigia Oco do desvio do assobio. Três encontros, em ordem.

func island() -> String:
	return "templo"


func stand() -> Vector3:
	return Vector3(0.0, 0.0, 2.0)


func run_seconds() -> float:
	return 36.0


func timeline() -> Dictionary:
	return {4.0: "evento:altar_2", 8.0: "evento:assobio", 22.0: "acalmar:agua_do_canal", 27.0: "acalmar:musgo_do_altar", 31.0: "acalmar:desvio_do_assobio"}
