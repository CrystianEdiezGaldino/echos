extends CenaCenario
## Cenário "epilogo_conchas" (14-Roteiro, epílogo e mudança 22): no porto, cada dono de concha achada aparece
## como figura simples. Quando o jogador chega perto, a frase de volta sai como legenda. Quem aparece e o que
## diz vêm de ConchaDevolucao.resolve (servidor); aqui só fica a posição e a legenda. Demonstração: as doze.

const POSITIONS := [
	Vector3(-4.5, 0.0, -4.5), Vector3(-1.5, 0.0, -4.5), Vector3(1.5, 0.0, -4.5), Vector3(4.5, 0.0, -4.5),
	Vector3(-4.5, 0.0, -1.5), Vector3(-1.5, 0.0, -1.5), Vector3(1.5, 0.0, -1.5), Vector3(4.5, 0.0, -1.5),
	Vector3(-4.5, 0.0, 1.5), Vector3(-1.5, 0.0, 1.5), Vector3(1.5, 0.0, 1.5), Vector3(4.5, 0.0, 1.5),
]
const FIGURE_HEIGHT := 1.6
const FIGURE_RADIUS := 0.3
const FIGURE_COLOR := Color("#5B4636")
const PROXIMITY := 2.5
const SUBTITLE_SECONDS := 4.0
const WAIT_EACH := 1.5

var _cena: CenaTeste
var _figures: Array[Dictionary] = []  # {pos, frase, said}


func build(cena: CenaTeste) -> void:
	_cena = cena
	var found := ConchaDevolucao.load_default().concha_ids()
	var entries := ConchaDevolucao.load_default().resolve(found)
	var steps: Array = [{"log": "epilogo: %d donos aparecem no porto" % entries.size()}]
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var pos: Vector3 = POSITIONS[i]
		_add_figure(pos)
		_figures.append({"pos": pos, "frase": "%s: %s" % [entry["nome"], entry["frase"]], "said": false})
		steps.append({"walk": pos})
		steps.append({"wait": WAIT_EACH})
	var clock := SimTicker.new()
	clock.step_fn = Callable(self, "_on_tick")
	cena.add_child(clock)
	cena.run_script(steps)


func _add_figure(pos: Vector3) -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = FIGURE_RADIUS
	capsule.height = FIGURE_HEIGHT
	var node := ObjectiveVisuals.mesh_node(capsule, FIGURE_COLOR, pos + Vector3(0, FIGURE_HEIGHT * 0.5, 0))
	_cena.add_child(node)


func _on_tick(_dt: float) -> void:
	var here := _player_pos()
	for figure in _figures:
		if bool(figure["said"]):
			continue
		if Vector2(here.x - figure["pos"].x, here.z - figure["pos"].z).length() <= PROXIMITY:
			figure["said"] = true
			EventBus.subtitle.emit(str(figure["frase"]), Vector3.ZERO, SUBTITLE_SECONDS)
			print("[epilogo] legenda: %s" % str(figure["frase"]))


func _player_pos() -> Vector3:
	if _cena != null and _cena._local != null:
		return _cena._local.prediction.sim.position
	return Vector3.ZERO
