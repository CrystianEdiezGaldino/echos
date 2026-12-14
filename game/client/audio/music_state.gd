class_name MusicState
extends RefCounted
## Decide qual ambiente e intensidade tocam. Troca de ambiente é imediata; troca de
## intensidade espera a virada de compasso (incluindo a volta do loop). Sem nós, testável.

const AREAS: Array[String] = ["port", "temple", "boss"]
const INTENSITIES: Array[String] = ["explore", "alert", "combat"]
const BELL_INTENSITY := "explore"  # camada sem percussão

var area := ""
var intensity := "explore"
var pending_intensity := ""
var bell := false
var _last_bar := -1


## Devolve "area_changed", "queued", "none" ou "invalid".
func request(new_area: String, new_intensity: String) -> String:
	if not AREAS.has(new_area) or not INTENSITIES.has(new_intensity):
		push_error("MusicState: pedido inválido %s/%s" % [new_area, new_intensity])
		return "invalid"
	if new_area != area:
		area = new_area
		intensity = new_intensity
		pending_intensity = ""
		_last_bar = -1
		return "area_changed"
	if new_intensity == intensity:
		pending_intensity = ""
		return "none"
	pending_intensity = new_intensity
	return "queued"


## Chamar todo quadro com a posição no loop. Verdadeiro quando a intensidade efetiva mudou agora.
func update(position: float, bpm: float) -> bool:
	var bar := AudioMath.bar_index(position, bpm)
	if _last_bar == -1:
		_last_bar = bar
		return false
	if bar == _last_bar:
		return false
	_last_bar = bar
	if pending_intensity == "":
		return false
	intensity = pending_intensity
	pending_intensity = ""
	return true


func set_bell(active: bool) -> void:
	bell = active


## Intensidade que realmente soa: no sino, só a camada sem percussão.
func effective_intensity() -> String:
	return BELL_INTENSITY if bell else intensity
