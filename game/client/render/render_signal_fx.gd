class_name RenderSignalFx
extends Node3D
## Apresenta os sinais de jogo em aquarela no chão: perigo (EventBus.danger_warning / danger_cleared),
## placas (plate_contact_changed), ponte do tempo e corrupção (chamadas diretas do Núcleo/Expedições).
## Nada aqui decide regra: só desenha o que o servidor já confirmou.
##
## Perigo: rect -> FX_Perigo_Faixa, cone -> FX_Perigo_Faixa (shape_mode 1), ring -> FX_Perigo_Anel.
## O uniform `progress` sobe de 0 a 1 em RENDER_DANGER_FILL_TIME (1,2 s) e fica cheio até danger_cleared.
## Um aviso sem danger_cleared some sozinho RENDER_DANGER_GRACE s depois da duração (sem rastro).

const FAIXA := preload("res://art/vfx/fx_perigo_faixa.tres")
const ANEL := preload("res://art/vfx/fx_perigo_anel.tres")
const PONTE := preload("res://art/vfx/fx_tempo_ponte.tres")
const PLACA := preload("res://art/vfx/fx_placa_ativa.tres")
const CORRUPCAO := preload("res://art/vfx/fx_corrupcao.tres")
const PLATE_LIGHT_TIME := 0.5     # s para a espiral acender/apagar
const BRIDGE_TIME := 2.0          # s para os anéis chegarem à posição final
const RELEASE_TIME := 1.6         # s da dissolução da corrupção

## Injetáveis em testes; por padrão /root/EventBus e /root/Settings.
var bus: Node
var settings_node: Node

var _plane := PlaneMesh.new()
var _warnings: Dictionary = {}   # warning_id -> {node, material, elapsed, duration, fill}
var _plates: Dictionary = {}     # plate_id -> {node, material, lit, target}
var _timed: Dictionary = {}      # id -> {node, material, kind, elapsed, duration, restore}
var _reduce_flashes := false


func _ready() -> void:
	_plane.size = Vector2.ONE
	if bus == null:
		bus = get_node_or_null("/root/EventBus")
	if bus != null:
		bus.connect("danger_warning", show_danger)
		bus.connect("danger_cleared", clear_danger)
		bus.connect("plate_contact_changed", set_plate_active)
	if settings_node == null:
		settings_node = get_node_or_null("/root/Settings")
	if settings_node != null:
		settings_node.connect("changed", _on_setting_changed)
		_reduce_flashes = bool(settings_node.call("get_value", "reduce_flashes"))


func _process(delta: float) -> void:
	_tick_warnings(delta)
	_tick_plates(delta)
	_tick_timed(delta)


# --- Perigo ---

func show_danger(warning_id: String, _kind: String, area: Dictionary, duration: float) -> void:
	clear_danger(warning_id)
	var map := RenderAreaMapper.build(area)
	if map.is_empty():
		return
	var shape: String = map["shape"]
	var material: ShaderMaterial = (ANEL if shape == RenderAreaMapper.SHAPE_RING else FAIXA).duplicate()
	if shape == RenderAreaMapper.SHAPE_CONE:
		material.set_shader_parameter("shape_mode", 1)
		material.set_shader_parameter("cone_half_angle", float(map["half_angle"]))
	elif shape == RenderAreaMapper.SHAPE_RING:
		material.set_shader_parameter("inner_radius", float(map["inner_radius"]))
		material.set_shader_parameter("outer_radius", float(map["outer_radius"]))
	_apply_flash_setting(material)
	material.set_shader_parameter("progress", 0.0)
	var node := _spawn("Perigo_%s" % warning_id, map["transform"], material)
	_warnings[warning_id] = {"node": node, "material": material, "elapsed": 0.0,
		"duration": maxf(duration, 0.0), "fill": minf(maxf(duration, 0.001), GameConst.RENDER_DANGER_FILL_TIME)}


func clear_danger(warning_id: String) -> void:
	if not _warnings.has(warning_id):
		return
	var node: Node = _warnings[warning_id]["node"]
	_warnings.erase(warning_id)
	if is_instance_valid(node):
		node.queue_free()


func active_warning_ids() -> Array:
	return _warnings.keys()


## Para o anel: o aviso foi interrompido (placa lateral) e se desfaz pelo uniform `dissolve`.
func interrupt_ring(warning_id: String) -> void:
	if _warnings.has(warning_id):
		var material: ShaderMaterial = _warnings[warning_id]["material"]
		var tween := create_tween()
		tween.tween_method(func(v: float) -> void: material.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.35)
		tween.tween_callback(clear_danger.bind(warning_id))


# --- Placas ---

func register_plate(plate_id: String, position: Vector3, size: float = GameConst.PLATE_SIZE) -> void:
	unregister_plate(plate_id)
	var material: ShaderMaterial = PLACA.duplicate()
	_apply_flash_setting(material)
	var xform := Transform3D(Basis.IDENTITY.scaled(Vector3(size, 1.0, size)),
			position + Vector3.UP * GameConst.RENDER_FX_LIFT)
	_plates[plate_id] = {"node": _spawn("Placa_%s" % plate_id, xform, material), "material": material,
		"lit": 0.0, "target": 0.0}


func unregister_plate(plate_id: String) -> void:
	if _plates.has(plate_id):
		var node: Node = _plates[plate_id]["node"]
		_plates.erase(plate_id)
		if is_instance_valid(node):
			node.queue_free()


## Acende só quando o servidor confirma o contato; placas não registradas são ignoradas.
func set_plate_active(plate_id: String, active: bool) -> void:
	if _plates.has(plate_id):
		_plates[plate_id]["target"] = 1.0 if active else 0.0


# --- Ponte do tempo e corrupção ---

## Anéis dourados sobre as tábuas (centro e tamanho em metros); param no fim (progress 1).
func show_time_bridge(effect_id: String, center: Vector3, size: Vector2, yaw: float = 0.0) -> void:
	remove_effect(effect_id)
	var material: ShaderMaterial = PONTE.duplicate()
	material.set_shader_parameter("max_radius", minf(size.x, size.y) * 0.5 + 0.5)
	_apply_flash_setting(material)
	var xform := Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(size.x, 1.0, size.y)),
			center + Vector3.UP * GameConst.RENDER_FX_LIFT)
	_timed[effect_id] = {"node": _spawn("Ponte_%s" % effect_id, xform, material), "material": material,
		"kind": "bridge", "elapsed": 0.0, "duration": BRIDGE_TIME, "restore": []}


## Corrupção sobre um nó 3D (material_overlay em cada malha) ou, sem alvo, num plano do chão (`area` rect/ring).
func show_corruption(effect_id: String, target: Node3D = null, area: Dictionary = {}) -> void:
	remove_effect(effect_id)
	var material: ShaderMaterial = CORRUPCAO.duplicate()
	_apply_flash_setting(material)
	var entry := {"material": material, "kind": "corruption", "elapsed": 0.0, "duration": 0.0,
		"node": null, "restore": [], "releasing": false}
	if target != null:
		for mi in target.find_children("*", "MeshInstance3D", true, false):
			entry["restore"].append([mi, (mi as MeshInstance3D).material_overlay])
			(mi as MeshInstance3D).material_overlay = material
	else:
		var map := RenderAreaMapper.build(area)
		if map.is_empty():
			return
		entry["node"] = _spawn("Corrupcao_%s" % effect_id, map["transform"], material)
	_timed[effect_id] = entry


## Libertação: o uniform `dissolve` vai de 0 a 1 e o efeito some, devolvendo o material anterior.
func release_corruption(effect_id: String, seconds: float = RELEASE_TIME) -> void:
	if _timed.has(effect_id) and _timed[effect_id]["kind"] == "corruption":
		_timed[effect_id]["releasing"] = true
		_timed[effect_id]["duration"] = maxf(seconds, 0.01)
		_timed[effect_id]["elapsed"] = 0.0


func remove_effect(effect_id: String) -> void:
	if not _timed.has(effect_id):
		return
	var entry: Dictionary = _timed[effect_id]
	_timed.erase(effect_id)
	for pair in entry["restore"]:
		if is_instance_valid(pair[0]):
			(pair[0] as MeshInstance3D).material_overlay = pair[1]
	if is_instance_valid(entry["node"]):
		(entry["node"] as Node).queue_free()


func effect_material(effect_id: String) -> ShaderMaterial:
	if _timed.has(effect_id):
		return _timed[effect_id]["material"]
	if _warnings.has(effect_id):
		return _warnings[effect_id]["material"]
	return null


# --- Internos ---

func _spawn(node_name: String, xform: Transform3D, material: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = _plane
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = xform
	add_child(mi)
	return mi


func _apply_flash_setting(material: ShaderMaterial) -> void:
	material.set_shader_parameter("reduce_flashes", 1.0 if _reduce_flashes else 0.0)


func _on_setting_changed(key: String, value: Variant) -> void:
	if key != "reduce_flashes":
		return
	_reduce_flashes = bool(value)
	for entry in _warnings.values():
		_apply_flash_setting(entry["material"])
	for entry in _plates.values():
		_apply_flash_setting(entry["material"])
	for entry in _timed.values():
		_apply_flash_setting(entry["material"])


func _tick_warnings(delta: float) -> void:
	for id in _warnings.keys():
		var e: Dictionary = _warnings[id]
		e["elapsed"] += delta
		(e["material"] as ShaderMaterial).set_shader_parameter("progress", clampf(e["elapsed"] / e["fill"], 0.0, 1.0))
		if e["elapsed"] > e["duration"] + GameConst.RENDER_DANGER_GRACE:
			clear_danger(id)


func _tick_plates(delta: float) -> void:
	for e in _plates.values():
		e["lit"] = move_toward(e["lit"], e["target"], delta / PLATE_LIGHT_TIME)
		(e["material"] as ShaderMaterial).set_shader_parameter("lit", e["lit"])


func _tick_timed(delta: float) -> void:
	for id in _timed.keys():
		var e: Dictionary = _timed[id]
		e["elapsed"] += delta
		var material: ShaderMaterial = e["material"]
		if e["kind"] == "bridge":
			material.set_shader_parameter("progress", clampf(e["elapsed"] / e["duration"], 0.0, 1.0))
		elif e["releasing"]:
			var t := clampf(e["elapsed"] / e["duration"], 0.0, 1.0)
			material.set_shader_parameter("dissolve", t)
			if t >= 1.0:
				remove_effect(id)
