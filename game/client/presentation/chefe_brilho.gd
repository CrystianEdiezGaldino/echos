class_name ChefeBrilho
extends Node3D
## Ponto claro do corpo de um chefe (apresentação). Brilha durante a luta e, quando o chefe acalma
## (boss_calmed do servidor), apaga-se devagar. Ao acalmar, soa o motivo do sino (sino-motivo, sem arquivo novo)
## e aparece a legenda "Acalmado". Não decide regra: só lê o evento.

const RADIUS := 0.22
const LIGHT_RANGE := 3.0
const LIGHT_ENERGY := 1.6
const EMISSION_ENERGY := 2.4
const FADE_SECONDS := 3.0          # s para o ponto se apagar, devagar
const SUBTITLE_SECONDS := 2.5      # s da legenda "Acalmado"
const CALM_TEXT := "Acalmado"
const CALM_CUE := "sino-motivo"    # motivo do sino em uma voz (08-Interface-Audio, feedback "Chefe acalmado")
const AUDIO_PATH := "/root/AudioDirector"

var boss_id := ""
var audio: Object = null           # por padrão o AudioDirector (autoload); os testes trocam por um coletor
var _mesh: MeshInstance3D
var _light: OmniLight3D
var _material: StandardMaterial3D
var _follow := Callable()
var _offset := Vector3.ZERO
var _fade_left := -1.0             # < 0: ainda brilha; de 0 a FADE_SECONDS: apagando
var _calmed := false


## Monta o ponto para `id` na cor `cor`. `seguir` devolve a posição do chefe (Vector3); `offset` é o
## deslocamento a partir dela, no corpo.
func configurar(id: String, cor: Color, offset: Vector3, seguir: Callable) -> void:
	boss_id = id
	_offset = offset
	_follow = seguir
	_mesh = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = RADIUS
	esfera.height = RADIUS * 2.0
	_mesh.mesh = esfera
	_material = StandardMaterial3D.new()
	_material.albedo_color = cor
	_material.emission_enabled = true
	_material.emission = cor
	_material.emission_energy_multiplier = EMISSION_ENERGY
	_mesh.material_override = _material
	add_child(_mesh)
	_light = OmniLight3D.new()
	_light.light_color = cor
	_light.light_energy = LIGHT_ENERGY
	_light.omni_range = LIGHT_RANGE
	add_child(_light)


func _ready() -> void:
	EventBus.boss_calmed.connect(_on_boss_calmed)
	if audio == null:
		audio = get_node_or_null(AUDIO_PATH)


func _exit_tree() -> void:
	if EventBus.boss_calmed.is_connected(_on_boss_calmed):
		EventBus.boss_calmed.disconnect(_on_boss_calmed)


func _process(delta: float) -> void:
	if _follow.is_valid():
		position = (_follow.call() as Vector3) + _offset
	avancar(delta)


## Avança o apagar-se. Com o ponto apagado, a luz e a emissão ficam em zero.
func avancar(delta: float) -> void:
	if _fade_left < 0.0:
		return
	_fade_left = maxf(_fade_left - delta, 0.0)
	var restante := _fade_left / FADE_SECONDS
	if _material != null:
		_material.emission_energy_multiplier = EMISSION_ENERGY * restante
	if _light != null:
		_light.light_energy = LIGHT_ENERGY * restante


func apagado() -> bool:
	return _calmed and _fade_left <= 0.0


func _on_boss_calmed(id: String) -> void:
	acalma(id)


## Chefe acalmado: começa o apagar-se, toca o motivo do sino e mostra "Acalmado" (uma vez).
func acalma(id: String) -> void:
	if id != boss_id or _calmed:
		return
	_calmed = true
	_fade_left = FADE_SECONDS
	if audio != null:
		audio.play_sfx(CALM_CUE)
	EventBus.subtitle.emit(CALM_TEXT, Vector3.ZERO, SUBTITLE_SECONDS)
