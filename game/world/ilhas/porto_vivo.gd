extends "res://world/ilhas/moldura.gd"
## Moldura da sala inicial, sempre fora dos limites da simulação.
const BRISA := preload("res://world/ilhas/brisa.gd")
var rig: CameraRig
var sul: Array[Node] = []
var modo := 1
var no_porto := true
var na_enseada := false
var modo_enseada := 0
var barcos: Array[Node3D] = []
var tempo := 0.0
var pausa := false

func montar(sala: Node3D, camera: CameraRig, sol: DirectionalLight3D) -> void:
	rig = camera
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 62
	sol.shadow_bias = 0.035
	for parede in sala.get_children():
		if parede is MeshInstance3D and str(parede.name).begins_with("Wall"):
			parede.hide()
	var agua := MeshInstance3D.new()
	var oceano := PlaneMesh.new()
	oceano.size = Vector2(1050,1050)
	var aquarela := ShaderMaterial.new()
	aquarela.shader = load("res://art/terrain/agua_aquarela.gdshader")
	agua.mesh = oceano
	agua.name = "Agua"
	agua.material_override = aquarela
	agua.position.y = -1.3
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sala.get_parent().add_child(agua)
	var base := _bloco(Vector3(0,-1.3,0),Vector3(24.6,2.45,16.6),"#71667a")
	base.name = "Fundacao"
	for lado in [-1,1]:
		for j in range(-12,13,3):
			_bloco(Vector3(j,0.29,lado*8.15),Vector3(0.32,0.82,0.32),"#855640")
			_bloco(Vector3(j,0.71,lado*8.15),Vector3(0.39,0.09,0.39),"#cb995c")
		_bloco(Vector3(0,0.4,lado*8.15),Vector3(24,0.11,0.13),"#936047")
		_bloco(Vector3(lado*12.11,0.19,0),Vector3(0.22,0.42,16.45),"#9a724f")
		_bloco(Vector3(lado*15.4,-0.78,0),Vector3(6.4,1.48,17),"#87736e")
		_bloco(Vector3(lado*15.4,-0.05,0),Vector3(6.45,0.08,17),"#7d925c")
		for z in [-6,-1,5]:
			_cena("pinheiro",Vector3(lado*16.8,-0.1,z),1.1,0)
			_cena("arbusto",Vector3(lado*13.0,-0.12,z+1),1.4,0)
		_cena("barraca",Vector3(lado*14.1,-0.05,2),0.95,-lado*PI/2)
		_cena("casa_porto",Vector3(lado*14.5,-0.12,-5),0.95,-lado*PI/2)
		for j in 4:
			_cena("rocha_costa",Vector3(lado*(14+j),-1.4,-9-j*0.4),1.6,j)
	# Jardineiras sobre o lado externo da amurada, longe dos pontos de interação.
	for x in [-6.5, 1.6, 6.0, 10.5]:
		_bloco(Vector3(x,0.10,-8.45),Vector3(2.2,0.66,0.84),"#7a5846")
		_bloco(Vector3(x,0.36,-8.45),Vector3(2.27,0.09,0.90),"#d6ac70")
		for j in 3:
			_cena("arbusto",Vector3(x-0.68+j*0.68,0.34,-8.48),0.78 if j!=1 else 1.1,j*0.7)
	for ponto in [Vector3(-9,-1.47,-16),Vector3(7,-1.47,-22),Vector3(18,-1.47,-34)]:
		barcos.append(_cena("barco",ponto,1.2,ponto.x*0.2))
	_cena("cais_pier",Vector3(9,-1.52,-14),1.0,PI/2)
	_portico(Vector3(GameConst.TEMPLE_DOOR_IN.x,0,-8.04),0)
	_portico(Vector3(12.1,0,0),PI/2)
	var primeiro := get_child_count()
	_portico(Vector3(0,0,8.04),PI)
	sul = get_children().slice(primeiro)
	for lado in [-1,1]:
		for z in [-5.8,5.8]:
			_cena("barril",Vector3(12.48*lado,0,z),1.1,0)
			_cena("caixa",Vector3(12.52*lado,0,z+1),1,0)
	sala.get_parent().add_child(BRISA.new())
	EventBus.room_changed.connect(_sala)
	var prefs := get_node_or_null("/root/Settings")
	if prefs:
		pausa = bool(prefs.get_value("reduce_camera_motion"))
		prefs.changed.connect(_ajuste)
	if "--vista-porto" in OS.get_cmdline_user_args():
		modo = 2
	_atualizar()

func _ajuste(chave: String, valor: Variant) -> void:
	if chave == "reduce_camera_motion":
		pausa = bool(valor)

func _sala(id: String) -> void:
	no_porto = id == GameConst.PROOF_ROOM_ID
	na_enseada = id == preload("res://shared/enseada.gd").ID
	visible = no_porto
	_atualizar()

func _atualizar() -> void:
	var indice := modo if no_porto else (modo_enseada if na_enseada else 0)
	rig.set_base_mode(["top","stroll","scene"][indice])

func _unhandled_input(event: InputEvent) -> void:
	if (no_porto or na_enseada) and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
		if na_enseada:
			modo_enseada = (modo_enseada+1)%3
		else:
			modo = (modo+1)%3
		_atualizar()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if no_porto and rig.camera != null:
		# Mantém livre o eixo da câmera baixa ao passar sob o arco.
		var livre := modo == 0 or rig.camera.global_position.z < 7.85
		for parte in sul:
			parte.visible = livre
	if not no_porto or pausa:
		return
	tempo += delta
	for barco in barcos:
		var fase := tempo*1.25 + barco.position.x
		barco.position.y = -1.47+0.08*sin(fase)
		barco.rotation.z = 0.035*sin(fase*0.8)
