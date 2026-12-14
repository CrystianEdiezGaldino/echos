class_name EncontroCenario
extends CenaCenario
## Base dos cenários de encontro (tests/cenas/cenarios/encontro_*.gd): monta o EncounterDirector da ilha
## (shared/data/encounters/<ilha>.json), a EncounterView e um SimTicker. O jogador é o alvo.
## Subclasses sobrescrevem island(), stand(), run_seconds() e timeline(): timeline é
## {tempo_s: "evento:<nome>" | "acalmar:<encontro>"}. "acalmar" leva ao zero PV os inimigos do encontro
## (faz o papel do Combate na demonstração; o jogo real decide pelo servidor).

var _cena: CenaTeste
var _director: EncounterDirector
var _view: EncounterView
var _ticker: SimTicker
var _done: Dictionary = {}


func island() -> String:
	return ""


func stand() -> Vector3:
	return Vector3(0.0, 0.0, -6.0)


func run_seconds() -> float:
	return 30.0


func timeline() -> Dictionary:
	return {}


func build(cena: CenaTeste) -> void:
	_cena = cena
	_director = EncounterDirector.new(EncounterData.load_island(island()), Vector3.ZERO)
	_view = EncounterView.new()
	_view.name = "Encontros"
	cena.add_child(_view)
	_view.bind(_director)
	_ticker = SimTicker.new()
	_ticker.step_fn = Callable(self, "_on_tick")
	cena.add_child(_ticker)
	_log(_director.start())
	cena.run_script([
		{"log": "encontro %s: inimigos da ilha, montados pelo diretor" % island()},
		{"walk": stand()},
		{"wait": run_seconds()},
	])


func _on_tick(dt: float) -> void:
	var now := _ticker.sim_time
	var events := timeline()
	for at in events:
		if now >= float(at) and not _done.has(at):
			_done[at] = true
			_run_action(str(events[at]))
	_log(_director.step(dt, [{"id": "jogador", "pos": _player_pos(), "alive": true}]))


func _player_pos() -> Vector3:
	if _cena != null and _cena._local != null:
		return _cena._local.prediction.sim.position
	return stand()


func _run_action(action: String) -> void:
	if action.begins_with("evento:"):
		_log(_director.fire(action.substr(7)))
	elif action.begins_with("acalmar:"):
		_calm(action.substr(8))


func _calm(encounter_id: String) -> void:
	for entry in _director.entries():
		if entry["encounter_id"] == encounter_id and not entry["dead"]:
			(entry["enemy"] as Variant).take_damage(100000)
	print("[encontro] acalmado: %s" % encounter_id)


## Avisos de golpe vão ao barramento (a HUD desenha, como no jogo). Entrada e saída de encontro vão à trilha.
func _log(events: Array) -> void:
	for ev in events:
		var type := str(ev.get("type", ""))
		if type == "warning":
			EventBus.danger_warning.emit(str(ev["id"]), str(ev["kind"]), ev["area"], float(ev["duration"]))
		elif type == "warning_cleared":
			EventBus.danger_cleared.emit(str(ev["id"]))
		elif type == "encounter_started" or type == "encounter_cleared":
			print("[encontro] %s %s t=%.1f" % [type, str(ev["encounter_id"]), _ticker.sim_time])
