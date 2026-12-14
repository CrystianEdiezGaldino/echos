extends CenaCenario
## Cenário "eco_dica": a dica do V no mundo e o pulso da placa. O jogador chega perto da placa (a dica
## aparece), se afasta (some), volta (volta), pisa a placa (contato dele: sem sino), recua e grava o eco.
## O eco repete o caminho e pisa a placa: pulso ciano e dois toques de sino (AudioDirector).

const NEAR_OFFSET := Vector3(0.0, 0.0, -1.5)   # 1,5 m da placa: a dica aparece inteira
const FAR_OFFSET := Vector3(0.0, 0.0, -6.0)    # 6 m: a dica some
const WAIT_SECONDS := 1.0
const ECHO_SETTLE_SECONDS := 3.5               # o eco leva os 4 s gravados para repetir o caminho
const BELL_CUE := "sino-toque"

var _placa: ObjectivePlate3D


func build(cena: CenaTeste) -> void:
	_placa = cena._presenter.plate
	if _placa == null:
		push_error("eco_dica: placa da sala de prova ausente")
		return
	var centro := cena._presenter.plate_position()
	EventBus.plate_contact_changed.connect(_on_contact)
	cena.run_script(_roteiro(centro))


func _roteiro(centro: Vector3) -> Array:
	return [
		{"log": "dica do V: a placa é o alvo do eco"},
		{"walk": centro + FAR_OFFSET},
		{"wait": WAIT_SECONDS},
		{"do": Callable(self, "_relata").bind("longe")},
		{"walk": centro + NEAR_OFFSET},
		{"wait": WAIT_SECONDS},
		{"do": Callable(self, "_relata").bind("perto: aparece")},
		{"walk": centro + FAR_OFFSET},
		{"wait": WAIT_SECONDS},
		{"do": Callable(self, "_relata").bind("afastou: some")},
		{"walk": centro + NEAR_OFFSET},
		{"wait": WAIT_SECONDS},
		{"do": Callable(self, "_relata").bind("voltou: volta")},
		{"walk": centro},
		{"wait": WAIT_SECONDS},
		{"do": Callable(self, "_relata_sinos").bind("jogador na placa (sem sino)")},
		{"walk": centro + NEAR_OFFSET},
		{"press": "echo"},
		{"log": "eco gravado: os últimos 4 s passam pela placa"},
		{"wait": ECHO_SETTLE_SECONDS},
		{"do": Callable(self, "_relata_sinos").bind("depois do eco (dois sinos)")},
	]


func _relata(rotulo: String) -> void:
	var dica := UiEchoHint.de(_placa)
	var alpha := dica.alpha() if dica != null else -1.0
	print("[eco_dica] %s alpha=%.2f" % [rotulo, alpha])


func _relata_sinos(rotulo: String) -> void:
	print("[eco_dica] %s sinos=%d" % [rotulo, _sinos()])


func _on_contact(plate_id: String, active: bool) -> void:
	if plate_id == GameConst.PROOF_PLATE_ID:
		print("[eco_dica] contato da placa ativo=%s sinos=%d" % [str(active), _sinos()])


func _sinos() -> int:
	var total := 0
	for entry in AudioDirector.cue_log:
		if str(entry.get("cue", "")) == BELL_CUE:
			total += 1
	return total
