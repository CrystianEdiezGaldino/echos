extends "res://world/ilhas/moldura.gd"
## Só elementos visuais. Cada moldura herda a visibilidade da sala.
var luzes: Dictionary = {}
var selos: Dictionary = {}

func _anel(pos: Vector3, raio: float, cor: String) -> MeshInstance3D:
	var anel := ObjectiveVisuals.mesh_node(ObjectiveVisuals.ring(raio,raio-.055),Color(cor),pos)
	anel.scale.y = .22
	add_child(anel)
	return anel

func porto() -> void:
	_cena("barco",Vector3(-5,-1.48,-10.2),1.1,PI/2)
	_anel(Vector3(-5,.038,-6.8),.81,"#e3b965")
	var placa := Label3D.new()
	placa.text = "Enseada do Farol"
	placa.font_size = 44
	placa.outline_size = 12
	placa.modulate = Color("#fff1c4")
	placa.outline_modulate = Color("#263649")
	placa.position = Vector3(-5,1.39,-7.96)
	placa.pixel_size = .006
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	placa.visibility_range_end = 15.0
	add_child(placa)
	_bloco(Vector3(-5,.04,-7.84),Vector3(1.74,.08,.45),"#a56a3b")
	for lado in [-1,1]:
		var x := float(lado)*30.0
		for i in 7:
			_cena("rocha_costa",Vector3(x+i*3-9,-1.55,-47+sin(i)*3),3.0+sin(i*2.3),i)
		var marco := _cena("farol_costa" if lado<0 else "torre_sino",Vector3(x,-0.1,-47),1.65,0.3)
		if lado < 0:
			var lente := marco.find_child("lantern",true,false) as MeshInstance3D
			if lente:
				lente.material_override = ObjectiveVisuals.material(Color("#465971"))
				EventBus.farol_estado.connect(func(valor: int):
					if valor & preload("res://shared/enseada.gd").ACESO:
						lente.material_override = ObjectiveVisuals.material(Color("#ffdb78"),true))
		for i in 4:
			_cena("pinheiro",Vector3(x+4+i*1.6,0,-48-i),1.15+i*0.16,i)
	for i in 3:
		_cena("rocha_costa",Vector3(-3+i*2,-1.65,-31-i),1.3+i*0.38,i)
	_cena("barco",Vector3(0,-1.46,-26),1.5,1.16)

func treino() -> void:
	for r in [1.9,2.06]:
		_anel(GameConst.TRAINING_DUMMY_POS+Vector3.UP*.025,r,"#f4d298")
	for i in 12:
		var eixo := Basis(Vector3.UP,TAU*i/12)
		var marca := _bloco(GameConst.TRAINING_DUMMY_POS+eixo*Vector3(0,.023,2.21),Vector3(.09,.02,.19),"#50403e")
		marca.basis = eixo
	_portico(GameConst.TRAINING_DOOR_OUT-Vector3.RIGHT,PI/2)
	for lado in [-1,1]:
		_bloco(Vector3(24,-0.6,lado*8.1),Vector3(16.4,1.2,.3),"#785647")
		_bloco(Vector3(24,.48,lado*8.1),Vector3(16,.12,.13),"#915f40")
		for x in range(16,33,2):
			_bloco(Vector3(x,.29,lado*8.1),Vector3(.19,.82,.19),"#704939")
		_cena("barraca",Vector3(34,0,lado*4),1.18,-PI/2)
		_cena("barril",Vector3(32.6,0,lado*1.5),1.05,0)
		_cena("caixa",Vector3(32.65,0,lado*2.4),1.15,.25)
	_bloco(Vector3(34,-.72,0),Vector3(4,1.42,16),"#997653")
	for x in [18,21,28,31]:
		_cena("barco",Vector3(x,-1.48,-11),1.1,.3*x)

func templo() -> void:
	_portico(GameConst.TEMPLE_DOOR_OUT+Vector3.BACK,PI)
	for x in range(-12,13,4):
		_bloco(Vector3(x,1.9,-24.19),Vector3(.95,3.8,.94),"#485267")
		_bloco(Vector3(x,3.72,-24.19),Vector3(1.27,.32,1.26),"#b89962")
		_cena("pinheiro",Vector3(x-1,-1,-26.3),1.8,x)
	_bloco(Vector3(0,3.18,-24.15),Vector3(25,.27,.84),"#354564")
	for lado in [-1,1]:
		for z in [-22,-18,-14,-10]:
			_bloco(Vector3(12.19*lado,1.68,z),Vector3(.91,3.36,.98),"#434869")
			_bloco(Vector3(12.19*lado,3.36,z),Vector3(1.02,.22,1.18),"#cba870")
	for i in GameConst.TEMPLE_ALTAR_IDS.size():
		var luz := OmniLight3D.new()
		luz.position = GameConst.TEMPLE_ALTAR_POS[i]+Vector3.UP*1.45
		luz.omni_range = 4.6
		add_child(luz)
		var id: String = GameConst.TEMPLE_ALTAR_IDS[i]
		luzes[id] = luz
		var base: Vector3 = GameConst.TEMPLE_ALTAR_POS[i]
		selos[id] = _anel(base+Vector3.UP*.033,1.38,"#457779")
		_anel(base+Vector3.UP*.04,1.51,"#cab17a")
		for y in [.13,.88]:
			_anel(base+Vector3.UP*y,.56,"#dcad60")
		for j in 8:
			var eixo := Basis(Vector3.UP,TAU*j/8)
			var pedra := _bloco(base+eixo*Vector3(0,.045,1.5),Vector3(.21,.055,.21),"#2f6068")
			pedra.rotation.y = TAU*j/8 + PI/4
		_acender(id,false)
	EventBus.altar_state_changed.connect(_acender)

func _acender(id: String, ativo: bool) -> void:
	if luzes.has(id):
		var luz: OmniLight3D = luzes[id]
		ObjectiveVisuals.set_color(selos[id],Color("#ffcc69" if ativo else "#457779"),ativo)
		luz.light_color = Color("#ffd680" if ativo else "#88b6e1")
		luz.light_energy = 1.65 if ativo else .58

func clareira(arena: Node3D) -> void:
	# Recorta a base sob a ponte para que a água real apareça nos dois lados.
	var piso := arena.get_child(0) as MeshInstance3D
	var fundo := GameConst.CERVO_BOUNDS.end.y
	var inicio := GameConst.CERVO_BRIDGE_FAR_Z
	piso.scale.z = (fundo-inicio)/GameConst.CERVO_BOUNDS.size.y
	piso.position.z = (fundo+inicio)*.5
	for objeto in arena.get_children():
		if objeto is MeshInstance3D and objeto.mesh is BoxMesh:
			if is_equal_approx(objeto.mesh.size.y,CervoPresenter.WATER_THICKNESS):
				objeto.hide()
			elif is_equal_approx(objeto.mesh.size.y,CervoPresenter.BRIDGE_THICKNESS):
				objeto.material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_PIER)
	_bloco(Vector3(0,-.79,28),Vector3(16,1.16,24),"#645953")
	for lado in [-1,1]:
		var x := float(lado)*GameConst.CERVO_BRIDGE_HALF_WIDTH
		for z in range(8,17,2):
			_bloco(Vector3(x,.13,z),Vector3(.23,1.45,.24),"#785135")
			_bloco(Vector3(x,.85,z),Vector3(.3,.13,.31),"#efcc83")
		_bloco(Vector3(x,.51,12),Vector3(.1,.1,8),"#936343")
		for i in 10:
			var z := 17+i*2.45
			_cena("rocha_costa",Vector3(lado*9.6,-1.5,z),1.6+sin(i)*.5,i)
			_cena("arbusto",Vector3(lado*8.28,-.25,z),1.2,i)
			if i%2==0:
				_cena("pinheiro",Vector3(lado*9.5,-.36,z),1.36+.3*sin(i),i)
	_portico(Vector3(0,0,8),0)
