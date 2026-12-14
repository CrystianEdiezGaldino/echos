extends CenaCenario
## Cenário "treino": porta da sala de prova, esquiva, golpe no alvo e a placa com eco (roteiro do treino).


func build(cena: CenaTeste) -> void:
	cena._local.demo = DemoTrainingScript.new(cena._dialogue, cena._local,
		cena._presenter.plate_position(), cena._presenter.gate_position())
