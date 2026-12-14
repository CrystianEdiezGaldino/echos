class_name ObjectivePlate3D
extends Node3D
## Placa de pressão (apresentação). A espiral acende só quando o servidor confirma o contato
## (EventBus.plate_contact_changed) e apaga ao soltar, salvo trava confirmada na grade ligada.
## Apagada, a espiral é um aro ciano fraco e sem brilho (a placa do eco é o único ciano da sala).
## Contato do eco (o jogador não está na placa): pulso ciano curto e dois toques baixinhos de sino.

const COLOR_BASE := Color("#6E6A62")
const COLOR_OFF := Color("#3D6F74")        # aro ciano fraco, sem brilho quando apagado
const PULSE_SCALE := Vector3(1.25, 0.2, 1.25)
const REST_SCALE := Vector3(1.0, 0.2, 1.0)
const PULSE_UP_SECONDS := 0.12
const PULSE_DOWN_SECONDS := 0.3
const PULSE_EMISSION := 3.0                # brilho do pulso (o normal aceso é 1,6)
const LIT_EMISSION := 1.6
const BELL_CUE := "sino-toque"
const BELL_GAP_SECONDS := 0.45

@export var plate_id := ""
@export var linked_gate_id := ""
@export var size := GameConst.PLATE_SIZE
@export var has_spiral := true

var spiral_lit := false
var _contact := false
var _locked := false
var _spiral: MeshInstance3D
var _jogador: Node3D


func _ready() -> void:
	_build()
	UiEchoHint.anexar(self)
	EventBus.plate_contact_changed.connect(_on_contact_changed)
	EventBus.gate_state_changed.connect(_on_gate_state_changed)
	EventBus.local_player_ready.connect(_on_local_player_ready)


func spiral_color() -> Color:
	return GameConst.COLOR_ECHO


func _build() -> void:
	add_child(ObjectiveVisuals.mesh_node(ObjectiveVisuals.box(Vector3(size, 0.1, size)), COLOR_BASE, Vector3(0, 0.05, 0)))
	if not has_spiral:
		return
	_spiral = ObjectiveVisuals.mesh_node(ObjectiveVisuals.ring(size * 0.35, size * 0.3), COLOR_OFF, Vector3(0, 0.12, 0))
	_spiral.scale = REST_SCALE
	add_child(_spiral)


func _on_contact_changed(id: String, active: bool) -> void:
	if id != plate_id:
		return
	_contact = active
	_refresh()
	if active and _veio_do_eco():
		_eco_pisou()


func _on_gate_state_changed(id: String, _open: bool, locked: bool) -> void:
	if linked_gate_id == "" or id != linked_gate_id:
		return
	_locked = locked
	_refresh()


func _on_local_player_ready(_player_id: String, node: Node3D) -> void:
	_jogador = node


func _refresh() -> void:
	spiral_lit = has_spiral and (_contact or _locked)
	if _spiral != null:
		ObjectiveVisuals.set_color(_spiral, spiral_color() if spiral_lit else COLOR_OFF, spiral_lit)


func _veio_do_eco() -> bool:
	var tem := is_instance_valid(_jogador)
	var pos := _jogador.global_position if tem else Vector3.ZERO
	return EcoContato.veio_do_eco(pos, tem, global_position, size)


## Pulso ciano curto e dois toques baixinhos do sino, para o ouvido aprender a janela da placa.
func _eco_pisou() -> void:
	_pulsar()
	if not is_inside_tree():
		return
	AudioDirector.play_sfx(BELL_CUE)
	get_tree().create_timer(BELL_GAP_SECONDS).timeout.connect(_segundo_toque)


func _segundo_toque() -> void:
	AudioDirector.play_sfx(BELL_CUE)


func _pulsar() -> void:
	if _spiral == null or not is_inside_tree():
		return
	var escala := create_tween()
	escala.tween_property(_spiral, "scale", PULSE_SCALE, PULSE_UP_SECONDS)
	escala.tween_property(_spiral, "scale", REST_SCALE, PULSE_DOWN_SECONDS)
	var mat := _spiral.material_override as StandardMaterial3D
	if mat == null:
		return
	var brilho := create_tween()
	brilho.tween_property(mat, "emission_energy_multiplier", PULSE_EMISSION, PULSE_UP_SECONDS)
	brilho.tween_property(mat, "emission_energy_multiplier", LIT_EMISSION, PULSE_DOWN_SECONDS)
