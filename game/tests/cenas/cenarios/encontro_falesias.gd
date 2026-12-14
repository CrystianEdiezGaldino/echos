extends EncontroCenario
## Cenário "encontro_falesias" (Falésias do Sal, três encontros): Vigias Ocos nas passarelas e Musgo Vivo nos
## arcos, ambos do início; a Gaivota e o primeiro Sineiro Vazio no topo, só quando as passarelas acabam.

func island() -> String:
	return "falesias"


func stand() -> Vector3:
	return Vector3(0.0, 0.0, 0.0)


func run_seconds() -> float:
	return 26.0


func timeline() -> Dictionary:
	return {6.0: "acalmar:vigias_das_passarelas", 12.0: "acalmar:musgo_dos_arcos", 20.0: "acalmar:topo_e_sineiro"}
