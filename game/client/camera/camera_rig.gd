class_name CameraRig
extends Node3D
## Câmera local de um jogador. Segue `target` (origem nos pés, ver `feet_offset`) com suavização
## amortecida de 0,15 s; modos top / stroll / scene / fixed; direção fixa por sala (`room_yaw_deg`).
##
## Uso (Núcleo):
##   var rig := CameraRig.new(); add_child(rig)
##   rig.set_target(player_node); rig.local_player_id = "p1"; rig.set_room_yaw(35.0)
##   var dir := rig.screen_relative_direction(Input.get_vector("move_left","move_right","move_up","move_down"))
## Também escuta EventBus.local_player_ready (define alvo e id sozinho), combat_alert, player_damaged,
## danger_warning/danger_cleared e Settings (reduce_camera_motion, camera_shake).

signal mode_changed(mode: String)

const GROUP := "camera_rig"
const FOLLOW_TIME := 0.15
const ZONE_BLEND := 1.2
const COMBAT_BLEND := 0.4
const CUT_BLEND := 0.12        ## "corte com fusão curta" (Reduzir movimento de câmera)
const DAMAGE_HOLD := 4.0       ## s em vista de cima após dano (não há evento de fim)
const DAMAGE_SHAKE := 0.35
const SHAKE_DECAY := 1.6       ## trauma/s
const SHAKE_MAX_OFFSET := 0.35 ## m com trauma 1 e camera_shake 1
const SHAKE_MAX_ROLL := 0.02   ## rad
const CHEST_HEIGHT := 1.2      ## m, ponto usado pela oclusão

var target: Node3D
var extra_targets: Array[Node3D] = []   ## outros jogadores, para a dissolução de obstáculos
var local_player_id := ""               ## vazio = reage a dano de qualquer jogador
var room_yaw_deg := 0.0
var base_mode := "top"                  ## modo fora de zonas (ex.: "stroll" no porto)
var feet_offset := Vector3.ZERO         ## origem do alvo -> pés (zero se a origem já é o chão)
var reduce_motion := false
var shake_scale := 1.0
var aspect := 16.0 / 9.0
var auto_process := true

var current_mode := "top"               ## modo lógico atual (já emitido)
var output_transform := Transform3D.IDENTITY
var output_fov := 40.0
var camera: Camera3D

var _zones: Array = []
var _alert := false
var _dangers: Dictionary = {}           ## id -> segundos restantes (-1 = até limpar)
var _damage_hold := 0.0
var _focus := Vector3.ZERO
var _focus_vel := Vector3.ZERO
var _primed := false
var _target_mode := "top"
var _target_zone: CameraZone
var _from_xf := Transform3D.IDENTITY
var _from_fov := 40.0
var _trans_t := 1.0
var _trans_dur := 0.0
var _trauma := 0.0
var _rng := RandomNumberGenerator.new()
var _occlusion := CameraOcclusion.new()
var _shake_offset := Vector3.ZERO


func _init() -> void:
	_rng.seed = 7
	camera = Camera3D.new()
	camera.top_level = true
	camera.name = "Camera"
	add_child(camera)
	process_priority = 100  # depois do movimento do jogador


func _ready() -> void:
	add_to_group(GROUP)
	camera.make_current()
	current_mode = base_mode
	_target_mode = base_mode
	_connect_bus()
	_connect_settings()
	_emit_mode()


func _exit_tree() -> void:
	_occlusion.restore_all()


func _process(delta: float) -> void:
	if auto_process:
		step(delta)


# ---------- API pública ----------

func set_target(node: Node3D) -> void:
	target = node
	_primed = false
	_focus_vel = Vector3.ZERO


func set_room_yaw(deg: float) -> void:
	room_yaw_deg = deg


func set_base_mode(mode: String) -> void:
	base_mode = mode


## WASD relativo à tela. `input` no formato Input.get_vector(esq, dir, cima, baixo).
func screen_relative_direction(input: Vector2) -> Vector3:
	return CameraMath.screen_relative(input, effective_yaw())


## Yaw (rad) da direção de câmera vigente (zona/quadro fixo/sala), sem interpolar.
func effective_yaw() -> float:
	if _target_mode == CameraMath.FIXED and _target_zone != null:
		var ref := _target_zone.get_reference_camera()
		if ref != null:
			return CameraMath.yaw_of_transform(_node_xf(ref))
	if _target_zone != null and _target_zone.override_yaw and _target_mode != CameraMath.TOP:
		return deg_to_rad(_target_zone.yaw_deg)
	return deg_to_rad(room_yaw_deg)


func zone_entered(zone: CameraZone, body: Node3D) -> void:
	if body != target or _zones.has(zone):
		return
	_zones.append(zone)


func zone_exited(zone: CameraZone, body: Node3D) -> void:
	if body != target:
		return
	_zones.erase(zone)


func add_shake(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func is_combat_locked() -> bool:
	return _alert or _damage_hold > 0.0 or not _dangers.is_empty()


func transition_progress() -> float:
	return 1.0 if _trans_dur <= 0.0 else clampf(_trans_t / _trans_dur, 0.0, 1.0)


func transition_duration() -> float:
	return _trans_dur


func get_shake_offset() -> Vector3:
	return _shake_offset


func on_combat_alert(active: bool) -> void:
	_alert = active


func on_player_damaged(player_id: String, _amount: int, _source_id: String) -> void:
	if local_player_id != "" and player_id != local_player_id:
		return
	_damage_hold = DAMAGE_HOLD
	add_shake(DAMAGE_SHAKE)


func on_danger_warning(warning_id: String, _kind: String, _area: Dictionary, duration: float) -> void:
	_dangers[warning_id] = duration if duration > 0.0 else -1.0


func on_danger_cleared(warning_id: String) -> void:
	_dangers.erase(warning_id)


func on_local_player_ready(player_id: String, node: Node3D) -> void:
	local_player_id = player_id
	set_target(node)


# ---------- Passo ----------

func step(dt: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	_tick_timers(dt)
	_follow(dt)
	_select_mode()
	_advance_transition(dt)
	_apply_output(dt)


func _tick_timers(dt: float) -> void:
	_damage_hold = maxf(_damage_hold - dt, 0.0)
	for id in _dangers.keys():
		var left: float = _dangers[id]
		if left < 0.0:
			continue
		left -= dt
		if left <= 0.0:
			_dangers.erase(id)
		else:
			_dangers[id] = left


func _feet() -> Vector3:
	return _node_pos(target) + feet_offset


func _follow(dt: float) -> void:
	var feet := _feet()
	if not _primed:
		_focus = feet
		_focus_vel = Vector3.ZERO
		return
	var r := CameraMath.smooth_damp(_focus, feet, _focus_vel, FOLLOW_TIME, dt)
	_focus = r[0]
	_focus_vel = r[1]


func _pick_zone() -> CameraZone:
	var best: CameraZone = null
	for z in _zones:
		if not is_instance_valid(z):
			continue
		if best == null or (z as CameraZone).zone_priority >= best.zone_priority:
			best = z
	return best


func _select_mode() -> void:
	if not _primed:
		_target_zone = null if is_combat_locked() else _pick_zone()
		_target_mode = _mode_for(_target_zone)
		_set_logical_mode(_target_mode)
		_out_snap()
		_primed = true
		return
	var locked := is_combat_locked()
	var zone := null if locked else _pick_zone()
	var mode := CameraMath.TOP if locked else _mode_for(zone)
	if mode == _target_mode and zone == _target_zone:
		return
	var dur := COMBAT_BLEND if locked else ZONE_BLEND
	if reduce_motion:
		dur = CUT_BLEND
	_from_xf = output_transform
	_from_fov = output_fov
	_trans_t = 0.0
	_trans_dur = dur
	_target_mode = mode
	_target_zone = zone
	_set_logical_mode(mode)


func _mode_for(zone: CameraZone) -> String:
	if zone == null:
		return base_mode
	return zone.mode


func _set_logical_mode(mode: String) -> void:
	if mode == current_mode:
		return
	current_mode = mode
	_emit_mode()


func _out_snap() -> void:
	var pose := _target_pose()
	output_transform = pose["transform"]
	output_fov = pose["fov"]
	_trans_t = 1.0
	_trans_dur = 0.0


func _advance_transition(dt: float) -> void:
	_trans_t = minf(_trans_t + dt, maxf(_trans_dur, 0.0))


## Pose desejada do modo alvo com o foco suavizado atual.
func _target_pose() -> Dictionary:
	if _target_mode == CameraMath.FIXED:
		var fixed := _fixed_pose()
		if not fixed.is_empty():
			return fixed
		push_warning("CameraRig: zona 'fixed' sem Camera3D de referência; usando 'stroll'.")
		return CameraMath.param_pose(CameraMath.STROLL, _focus, effective_yaw())
	var mode := _target_mode if CameraMath.has_profile(_target_mode) else CameraMath.TOP
	var pitch := -1.0
	var dist := -1.0
	if _target_zone != null:
		pitch = _target_zone.pitch_override_deg
		dist = _target_zone.distance_override
	return CameraMath.param_pose(mode, _focus, effective_yaw(), pitch, dist)


func _fixed_pose() -> Dictionary:
	if _target_zone == null:
		return {}
	var ref := _target_zone.get_reference_camera()
	if ref == null:
		return {}
	var xf := _node_xf(ref)
	var chest := _focus + Vector3(0.0, CHEST_HEIGHT, 0.0)
	xf.origin += CameraMath.safe_margin_shift(xf, ref.fov, aspect, chest)
	return {"transform": xf, "fov": ref.fov}


func _apply_output(dt: float) -> void:
	var pose := _target_pose()
	var xf: Transform3D = pose["transform"]
	var fov: float = pose["fov"]
	if _trans_dur > 0.0 and _trans_t < _trans_dur:
		var w := CameraMath.ease_in_out(_trans_t / _trans_dur)
		var b := CameraMath.blend_pose(_from_xf, _from_fov, xf, fov, w)
		xf = b["transform"]
		fov = b["fov"]
	output_transform = xf
	output_fov = fov
	_update_shake(dt)
	var final_xf := xf
	final_xf.origin += _shake_offset
	if _shake_offset != Vector3.ZERO:
		final_xf.basis = final_xf.basis * Basis(Vector3.FORWARD, _shake_offset.length() * SHAKE_MAX_ROLL / SHAKE_MAX_OFFSET)
	camera.fov = fov
	if camera.is_inside_tree():
		camera.global_transform = final_xf
		_update_occlusion(final_xf.origin, dt)
	else:
		camera.transform = final_xf


func _update_shake(dt: float) -> void:
	_trauma = maxf(_trauma - SHAKE_DECAY * dt, 0.0)
	var power := _trauma * _trauma * clampf(shake_scale, 0.0, 1.0)
	if power <= 0.0:
		_shake_offset = Vector3.ZERO
		return
	_shake_offset = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * (SHAKE_MAX_OFFSET * power)


func _update_occlusion(cam_pos: Vector3, dt: float) -> void:
	var points: Array[Vector3] = [_node_pos(target) + feet_offset + Vector3(0.0, CHEST_HEIGHT, 0.0)]
	for t in extra_targets:
		if is_instance_valid(t):
			points.append(_node_pos(t) + feet_offset + Vector3(0.0, CHEST_HEIGHT, 0.0))
	_occlusion.update(get_tree().get_nodes_in_group(CameraOcclusion.GROUP), cam_pos, points, dt)


# ---------- Ligações ----------

func _emit_mode() -> void:
	mode_changed.emit(current_mode)
	var bus := _service("EventBus")
	if bus != null:
		bus.emit_signal("camera_mode_changed", current_mode)


func _service(node_name: String) -> Node:
	if not is_inside_tree():
		return null
	return get_tree().root.get_node_or_null(node_name)


func _connect_bus() -> void:
	var bus := _service("EventBus")
	if bus == null:
		return
	bus.connect("combat_alert", on_combat_alert)
	bus.connect("player_damaged", on_player_damaged)
	bus.connect("danger_warning", on_danger_warning)
	bus.connect("danger_cleared", on_danger_cleared)
	bus.connect("local_player_ready", on_local_player_ready)


func _connect_settings() -> void:
	var settings := _service("Settings")
	if settings == null:
		return
	reduce_motion = bool(settings.call("get_value", "reduce_camera_motion"))
	shake_scale = float(settings.call("get_value", "camera_shake"))
	settings.connect("changed", _on_setting_changed)


func _on_setting_changed(key: String, value: Variant) -> void:
	if key == "reduce_camera_motion":
		reduce_motion = bool(value)
	elif key == "camera_shake":
		shake_scale = float(value)


static func _node_pos(n: Node3D) -> Vector3:
	return n.global_position if n.is_inside_tree() else n.position


static func _node_xf(n: Node3D) -> Transform3D:
	return n.global_transform if n.is_inside_tree() else n.transform
