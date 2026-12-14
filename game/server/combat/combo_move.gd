class_name ComboMove
extends RefCounted
## Um golpe de combo (shared/data/combos/<afinidade>.json). Servidor e previsão leem o mesmo dado:
## `time` é o intervalo até o próximo golpe (recuperação), `coef` o multiplicador do poder, a forma diz
## onde acerta. Campos opcionais zeram quando ausentes: lunge (m), push (m), wet (s), mark (s), trauma.

const SHAPES: Array[String] = ["cone", "line", "circle"]

var clip := ""
var time := 0.0
var coef := 0.0
var shape := ""
var range_m := 0.0
var arc_deg := 0.0
var width_m := 0.0
var radius_m := 0.0
var offset_m := 0.0      # círculo: distância à frente do personagem onde o círculo fica
var lunge_m := 0.0       # passo à frente deste golpe
var hitstop := 0.0       # s de pausa no impacto (só apresentação)
var trauma := 0.0        # tremor de câmera por acerto (só apresentação)
var push_m := 0.0        # empurrão do alvo pequeno
var wet_s := 0.0         # s de molhado no alvo
var mark_s := 0.0        # s de marca no alvo (estoura se acertado de novo pelo mesmo jogador)


## Lê um golpe do dicionário do JSON. Devolve {move, error}; error vazio quer dizer válido.
static func parse(data: Dictionary) -> Dictionary:
	var error := _check(data)
	if error != "":
		return {"move": null, "error": error}
	var m := ComboMove.new()
	m.clip = str(data["clip"])
	m.time = float(data["time"])
	m.coef = float(data["coef"])
	m.shape = str(data["shape"])
	m.range_m = float(data.get("range", 0.0))
	m.arc_deg = float(data.get("arc", 0.0))
	m.width_m = float(data.get("width", 0.0))
	m.radius_m = float(data.get("radius", 0.0))
	m.offset_m = float(data.get("offset", 0.0))
	m.lunge_m = float(data.get("lunge", 0.0))
	m.hitstop = float(data["hitstop"])
	m.trauma = float(data.get("trauma", 0.0))
	m.push_m = float(data.get("push", 0.0))
	m.wet_s = float(data.get("wet", 0.0))
	m.mark_s = float(data.get("mark", 0.0))
	return {"move": m, "error": ""}


static func _check(data: Dictionary) -> String:
	for key in ["clip", "time", "coef", "shape", "hitstop"]:
		if not data.has(key):
			return "falta %s" % key
	if str(data["clip"]) == "":
		return "clipe vazio"
	if float(data["time"]) <= 0.0:
		return "tempo precisa ser positivo"
	if float(data["coef"]) <= 0.0:
		return "coeficiente precisa ser positivo"
	var shape := str(data["shape"])
	if not shape in SHAPES:
		return "forma desconhecida: %s" % shape
	if shape == "circle":
		if not data.has("radius"):
			return "círculo sem raio"
	elif not data.has("range"):
		return "%s sem alcance" % shape
	if shape == "cone" and not data.has("arc"):
		return "cone sem arco"
	if shape == "line" and not data.has("width"):
		return "linha sem largura"
	return ""
