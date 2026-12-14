extends EncontroCenario
## Cenário "encontro_forja" (Forja Baixa, três encontros): Águas-vivas nos tanques e Caramujos com um Vigia
## Oco nas rampas, do início; os Sineiros Vazios reforçam quando a escolta dos moldes começa.

func island() -> String:
	return "forja"


func stand() -> Vector3:
	return Vector3(0.0, 0.0, 0.0)


func run_seconds() -> float:
	return 30.0


func timeline() -> Dictionary:
	return {5.0: "acalmar:tanques_de_resfriamento", 12.0: "acalmar:rampas_da_forja", 18.0: "evento:escolta_moldes", 26.0: "acalmar:reforco_dos_moldes"}
