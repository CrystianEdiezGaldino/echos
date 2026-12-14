extends Node3D
## Inspeção de arte offline, sem alterar progresso ou iniciar uma partida.
const Planos := [
	[4.5,Vector3(90,30,37),Vector3(76,16,27),Vector3(80,.4,0)],
	[2.0,Vector3(63,2.15,12),Vector3(60.7,1.7,11.3),Vector3(60,.77,8)],
	[2.0,Vector3(64,2.6,-9),Vector3(66.5,2.1,-9.5),Vector3(66,1,-12)],
	[2.0,Vector3(97,2.5,1),Vector3(99.6,1.6,.3),Vector3(99,.89,-3)],
	[4.5,Vector3(70,5,1),Vector3(89,8,-3),Vector3(80,5.7,-18)]
]
var camera := Camera3D.new()
var ilha := preload("res://world/ilhas/enseada_viva.gd").new()
var tempo := 0.0

func _ready() -> void:
	add_child(RenderWatercolorPost.new())
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55,30,0)
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 62
	add_child(sol)
	var agua := MeshInstance3D.new()
	agua.name = "Agua"
	var plano := PlaneMesh.new()
	plano.size = Vector2(1050,1050)
	agua.mesh = plano
	var material := ShaderMaterial.new()
	material.shader = preload("res://art/terrain/agua_aquarela.gdshader")
	agua.material_override = material
	agua.position.y = -1.3
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)
	add_child(ilha)
	ilha.legenda.hide()
	add_child(preload("res://world/ilhas/brisa.gd").new())
	add_child(CeuCiclo.new())
	add_child(camera)
	camera.fov = 50
	camera.make_current()
	_enquadrar()

func _process(dt: float) -> void:
	tempo += dt
	if tempo >= 11.1 and not ilha.ativo:
		ilha._estado(15)
	_enquadrar()
	if tempo >= 15:
		get_tree().quit()

func _enquadrar() -> void:
	var t := tempo
	for plano in Planos:
		if t <= plano[0]:
			var a: Vector3 = plano[1]
			camera.position = a.lerp(plano[2],t/plano[0])
			camera.look_at(plano[3])
			return
		t -= plano[0]
