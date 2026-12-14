extends EncontroCenario
## Cenário "encontro_costa" (Costa das Conchas, três encontros): os caranguejos corais da praia; depois as
## piscinas (caramujos e um Siri) só quando a praia termina; por último os Ecos Perdidos da última área.

func island() -> String:
	return "costa"


func stand() -> Vector3:
	return Vector3(0.0, 0.0, -2.0)


func run_seconds() -> float:
	return 40.0


func timeline() -> Dictionary:
	return {6.0: "acalmar:praia_dos_corais", 24.0: "acalmar:piscinas_de_mare", 28.0: "evento:ultima_area", 34.0: "acalmar:ecos_da_ultima_area"}
