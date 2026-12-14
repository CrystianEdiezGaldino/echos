extends Node3D
## Sinais do mesmo vento em metros de mundo. Nenhum efeito altera a colisão.
const VENTO := preload("res://art/terrain/brisa.gdshader")
const CORES := {"crown_low":"#467465","crown_top":"#71934d","bush":"#819848"}
var materiais := {}
var folhas: CPUParticles3D
var polen: CPUParticles3D
var reduzido := false

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	folhas = _particulas(46, true)
	polen = _particulas(56, false)
	var preferencias := get_node_or_null("/root/Settings")
	if preferencias != null:
		preferencias.changed.connect(_preferencia)
		_preferencia("reduce_camera_motion", preferencias.get_value("reduce_camera_motion"))
	call_deferred("_vestir")

func _vestir() -> void:
	for malha in get_parent().find_children("*", "MeshInstance3D", true, false):
		var tipo := str(malha.name)
		if not CORES.has(tipo) or malha.mesh == null:
			continue
		if not materiais.has(tipo):
			var caixa: AABB = malha.mesh.get_aabb()
			var mat := ShaderMaterial.new()
			mat.shader = VENTO
			mat.set_shader_parameter("altura", Vector2(caixa.position.y, caixa.end.y))
			mat.set_shader_parameter("pigmento", Color(CORES[tipo]))
			mat.set_shader_parameter("amplitude", 0.065 if tipo == "bush" else (0.22 if tipo == "crown_top" else 0.14))
			mat.set_shader_parameter("intensidade", 0.1 if reduzido else 1.0)
			materiais[tipo] = mat
		malha.material_override = materiais[tipo]
		malha.extra_cull_margin = 0.4

func _preferencia(chave: String, valor: Variant) -> void:
	if chave != "reduce_camera_motion":
		return
	reduzido = bool(valor)
	for mat in materiais.values():
		mat.set_shader_parameter("intensidade", 0.1 if reduzido else 1.0)
	folhas.visible = not reduzido
	polen.visible = not reduzido
	folhas.emitting = not reduzido
	polen.emitting = not reduzido

func _particulas(total: int, folha: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Folhas" if folha else "Polen"
	p.amount = total
	p.lifetime = 7.0
	p.preprocess = 6.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(13,1.4,11)
	p.direction = Vector3(1,-0.34,0.36) if folha else Vector3(1,0.36,0.36)
	p.spread = 17
	p.initial_velocity_min = 0.85 if folha else 0.28
	p.initial_velocity_max = 1.8 if folha else 0.58
	p.gravity = Vector3(0,-0.12,0) if folha else Vector3.ZERO
	p.angular_velocity_min = -135
	p.angular_velocity_max = 135
	p.scale_amount_min = 0.52
	p.scale_amount_max = 1.25
	var malha := SphereMesh.new()
	malha.radius = 0.033 if folha else 0.017
	malha.height = 0.15 if folha else 0.034
	malha.radial_segments = 6
	malha.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("#d7ab51") if folha else Color("#fff2b0")
	malha.material = mat
	p.mesh = malha
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0,0.18,0.68,1])
	rampa.colors = PackedColorArray([Color(1,1,1,0),Color(1,1,1,0.82),Color(1,1,1,0.7),Color(1,1,1,0)])
	p.color_ramp = rampa
	add_child(p)
	return p

func _process(_delta: float) -> void:
	if folhas == null or reduzido:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var olho := cam.global_position
	var frente := -cam.global_basis.z
	var foco := olho + frente * clampf(olho.y / maxf(0.15,-frente.y),5.0,35.0)
	var visivel := olho.y < 45
	folhas.visible = visivel
	polen.visible = visivel
	folhas.global_position = Vector3(foco.x-4,5.3,foco.z-1)
	polen.global_position = Vector3(foco.x-1.5,1.7,foco.z)
