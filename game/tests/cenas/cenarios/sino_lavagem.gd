extends "res://tests/cenas/cenarios/sino.gd"
## Cenário "sino_lavagem": o mesmo começo do cenário "sino" (templo, Cervo libertado, expedição em andamento),
## mas o mundo começa sem cor, coberto pelo véu de papel do RenderBellWash. O personagem segura E no sino.
## Quando o servidor confirma o toque, o anel sai do sino: a cor volta no chão, depois na água e por último
## no céu (07-Arte, "O toque do sino lava a aquarela"; 14-Roteiro, mudança 18).
## O log mostra cada etapa: "[lavagem] chão", "água", "céu" e "fim".

const WASH_WATCH_SECONDS := 14.0   # tempo para o anel cruzar a ilha e o céu voltar

var _wash: RenderBellWash
var _logged: Dictionary = {}


func build(cena: CenaTeste) -> void:
	_wash = RenderBellWash.new()
	_wash.name = "LavagemDoSino"
	_wash.bell_id = GameConst.TEMPLE_BELL_ID
	_wash.origin = GameConst.TEMPLE_BELL_POS
	_wash.wash_finished.connect(func(id: String) -> void: print("[lavagem] fim (%s)" % id))
	cena.add_child(_wash)
	cena.run_script([
		{"log": "sino_lavagem: mundo sem cor; vai ao sino e segura E"},
		{"walk": BELL_STAND},
		{"press": "interact"},
		{"wait": BELL_HOLD_SECONDS},
		{"until": func() -> bool: return _wash.running or _wash.finished},
		{"do": func() -> void: _watch(cena)},
		{"wait": WASH_WATCH_SECONDS},
		{"log": "sino_lavagem: fim do roteiro"},
	])


func _watch(cena: CenaTeste) -> void:
	print("[lavagem] toque confirmado: o anel sai do sino")
	var timer := Timer.new()
	timer.wait_time = 0.25
	timer.timeout.connect(_report)
	cena.add_child(timer)
	timer.start()


func _report() -> void:
	if _wash == null:
		return
	var values := RenderBellWash.stage_values(_wash.elapsed)
	_log_once("chão", float(values["ground"]) > 0.0, "o chão volta a ter cor")
	_log_once("água", float(values["water"]) > 0.0, "a água volta a ter cor")
	_log_once("céu", float(values["sky"]) > 0.0, "o céu volta a ter cor")


func _log_once(key: String, reached: bool, text: String) -> void:
	if reached and not _logged.has(key):
		_logged[key] = true
		print("[lavagem] %s: %s (t=%.1f s)" % [key, text, _wash.elapsed])
