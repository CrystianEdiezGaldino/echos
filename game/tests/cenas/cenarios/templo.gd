extends CenaCenario
## Cenário "templo": Iara, "Iniciar expedição", placa, três altares e o sino trancado (roteiro do templo).


func build(cena: CenaTeste) -> void:
	cena._local.demo = DemoTempleScript.new(cena._dialogue, cena._local,
		cena._presenter.plate_position(), cena._presenter.gate_position())
