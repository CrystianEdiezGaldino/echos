extends "res://world/ilhas/moldura.gd"
const Dados = preload("res://shared/enseada.gd")
var aneis: Array[MeshInstance3D] = []
var luz: OmniLight3D
var feixes: Node3D
var legenda := Label.new()
var ativo := false
var lanterna: MeshInstance3D

func _ready() -> void:
	_terreno()
	for i in 3:
		var p: Vector3 = Dados.LOCAIS[i]
		_vestigio(i,p)
		var anel := ObjectiveVisuals.mesh_node(ObjectiveVisuals.ring(1.14,1.035),Color("#ffbb51"),p+Vector3.UP*.07,true)
		add_child(anel)
		aneis.append(anel)
		for k in 3:
			_cena("arbusto",p+Vector3(k-1,0,-1.28),.46+.16*k,k)
	_cena("barraca",Vector3(64,0,-17.9),1.12,0)
	_cena("barco",Vector3(80,-1.46,20),1.4,PI/2)
	for lado in [-1,1]:
		_bloco(Vector3(80+lado*1.2,.43,17.89),Vector3(.21,.95,.21),"#714533")
		_bloco(Vector3(80+lado*1.2,.98,17.89),Vector3(.27,.22,.27),"#ffcc84")
	_bloco(Vector3(80,.02,17.16),Vector3(2.14,.04,1.62),"#875744").material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_PIER)
	var torre := _cena("farol_costa",Vector3(80,-.1,-18.9),1.22,0)
	lanterna = torre.find_child("lantern",true,false) as MeshInstance3D
	for nivel in [1.0,4.4,7.4,9.87,11.63]:
		var raio: float = 2.86-.104*nivel if nivel<9 else 2.03
		var cinta := ObjectiveVisuals.mesh_node(ObjectiveVisuals.cylinder(raio,.56 if nivel<9 else .23),Color("#a54436" if nivel<9 else "#364457"),Vector3(80,nivel,-18.9))
		add_child(cinta)
	for i in 12:
		var dir := Vector3(sin(i*TAU/12),0,cos(i*TAU/12))
		_bloco(Vector3(80,10.74,-18.9)+dir*1.49,Vector3(.09,1.6,.09),"#3b4350")
	for y in [2.75,5.9,8.59]:
		_bloco(Vector3(80,y,-16.16-.10*y),Vector3(.57,.91,.22),"#3f4658")
		_bloco(Vector3(80,y,-16.03-.10*y),Vector3(.36,.71,.06),"#edb86a")
	_bloco(Vector3(80,1.16,-16.31),Vector3(1.42,2.34,.42),"#413a48")
	_bloco(Vector3(80,2.38,-16.14),Vector3(1.76,.24,.71),"#a34c3e")
	for lado in [-1,1]:
		for i in 13:
			var x := float(80+lado*25)
			var z := -18+i*3.0
			_cena("rocha_costa",Vector3(x,-1.36,z),1.65+.44*sin(i),i)
			if i%3!=1:
				_cena("pinheiro",Vector3(x,-.2,z),1.07+.25*cos(i),i)
		for j in 10:
			if j==5:
				continue
			_cena("rocha_costa",Vector3(60+j*4,-1.53,lado*19.8),1.12+.47*sin(j*3.83),j)
	# Flores agrupadas, com uma única chamada de desenho por cor.
	for grupo in 2:
		var manchas := MultiMesh.new()
		manchas.transform_format = MultiMesh.TRANSFORM_3D
		var flor := SphereMesh.new()
		flor.radius = .09
		flor.height = .13
		flor.radial_segments = 5
		flor.rings = 2
		flor.material = ObjectiveVisuals.material(Color("#e4a34f" if grupo==0 else "#f4e7bd"))
		manchas.mesh = flor
		manchas.instance_count = 380
		var rng := RandomNumberGenerator.new()
		rng.seed = 421+grupo
		for n in manchas.instance_count:
			var centro: Vector3 = [Vector3(64,0,2),Vector3(90,0,11),Vector3(74,0,-6),Vector3(99,0,8),Vector3(84,0,-11)][n%5]
			var ponto := centro+Vector3(rng.randfn(0,1.45),.086,rng.randfn(0,.89))
			manchas.set_instance_transform(n,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(.63,1.4)),ponto))
		var campo := MultiMeshInstance3D.new()
		campo.multimesh = manchas
		campo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(campo)
	for k in 12:
		var eixo := Basis(Vector3.UP,k*TAU/12)
		var pedra := _bloco(Dados.TORRE+eixo*Vector3(0,.04,1.56),Vector3(.45,.08,.36),"#cab78a")
		pedra.basis = eixo
	_bloco(Dados.TORRE+Vector3.UP*.46,Vector3(.65,.92,.65),"#465970")
	luz = OmniLight3D.new()
	luz.position = Dados.TORRE+Vector3.UP*2.4
	luz.light_color = Color("#ffdc8b")
	luz.omni_range = 9
	luz.light_energy = 4
	add_child(luz)
	feixes = Node3D.new()
	add_child(feixes)
	feixes.position = Vector3(80,10.78,-18.9)
	for lado in [-1,1]:
		var linha := MeshInstance3D.new()
		var segmento := CylinderMesh.new()
		segmento.top_radius = 2.65
		segmento.bottom_radius = .28
		segmento.height = 27
		linha.mesh = segmento
		linha.rotation.z = -float(lado)*PI/2
		linha.position.x = float(lado)*13.5
		var material := ShaderMaterial.new()
		material.shader = preload("res://art/shaders/feixe_farol.gdshader")
		linha.material_override = material
		linha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		feixes.add_child(linha)
	var preferencias := get_node_or_null("/root/Settings")
	if preferencias:
		_preferencia("reduce_camera_motion",preferencias.get_value("reduce_camera_motion"))
		preferencias.changed.connect(_preferencia)
	var camada := CanvasLayer.new()
	add_child(camada)
	camada.add_child(legenda)
	legenda.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	legenda.grow_horizontal = Control.GROW_DIRECTION_BOTH
	legenda.offset_top = 36
	legenda.add_theme_font_size_override("font_size",22)
	legenda.add_theme_color_override("font_color",Color("#ffeab9"))
	legenda.add_theme_color_override("font_outline_color",Color("#1c263e"))
	legenda.add_theme_constant_override("outline_size",7)
	legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_visibilidade)
	EventBus.farol_estado.connect(_estado)
	_estado(0)

func _preferencia(chave: String, valor: Variant) -> void:
	if chave == "reduce_camera_motion":
		set_process(not bool(valor))

func _process(dt: float) -> void:
	if ativo and is_visible_in_tree():
		feixes.rotate_y(dt*.38)

func _visibilidade() -> void:
	legenda.visible = is_visible_in_tree()

func _vestigio(i: int, p: Vector3) -> void:
	match i:
		0:
			_cena("caixa",p,1.04,0)
			for x in [-.28,.28]:
				_bloco(p+Vector3(x,.42,0),Vector3(.07,.87,.86),"#513e3a")
			for j in 3:
				var vidro := _bloco(p+Vector3((j-1)*.16,.94,.02),Vector3(.11,.23+.18*sin(j),.14),"#68caba")
				vidro.rotation.z = (j-1)*.36
		1:
			_cena("barril",p,.95,.35)
			_bloco(p+Vector3(0,.99,0),Vector3(.82,.09,.52),"#623e30")
			for lado in [-1,1]:
				var pagina := _bloco(p+Vector3(lado*.19,1.07,0),Vector3(.37,.07,.46),"#ffe2a5")
				pagina.rotation.z = lado*.13
				for j in 3:
					_bloco(p+Vector3(lado*.19,1.115,.105*j-.12),Vector3(.19,.012,.018),"#805333").rotation.z = lado*.13
		2:
			_bloco(p+Vector3.UP*.34,Vector3(.63,.68,.63),"#3b5061")
			for y in [.73,1.38]:
				_bloco(p+Vector3.UP*y,Vector3(.69,.13,.69),"#cb9845")
			for x in [-.25,.25]:
				_bloco(p+Vector3(x,1.03,-.21),Vector3(.06,.6,.06),"#604433")
			var gema := _bloco(p+Vector3.UP*1.02,Vector3(.25,.25,.25),"#fed473")
			gema.rotation.z = PI/4
			gema.material_override = ObjectiveVisuals.material(Color("#ffc476"),true)

func _resposta() -> void:
	for i in 3:
		if not is_visible_in_tree():
			return
		AudioDirector.play_sfx(AudioCues.BELL_TOLL_CUE)
		await get_tree().create_timer(1.35).timeout

func _estado(valor: int) -> void:
	var anterior := ativo
	ativo = bool(valor & Dados.ACESO)
	if ativo and not anterior and is_visible_in_tree():
		_resposta()
	var qtd := 0
	for i in 3:
		var achou := bool(valor & (1<<i))
		qtd += int(achou)
		ObjectiveVisuals.set_color(aneis[i],Color("#63b8b0" if achou else "#ffc65d"),not achou)
	if lanterna:
		lanterna.material_override = ObjectiveVisuals.material(Color("#ffe7a0" if ativo else "#3b5567"),ativo)
	luz.visible = ativo
	feixes.visible = ativo
	legenda.text = "Enseada · Farolete aceso" if ativo else ("Reacenda o farolete ao norte" if qtd == 3 else "Enseada · Vestígios %d/3"%qtd)

func _terreno() -> void:
	var area := Dados.AREA
	var lagos := Dados.barreiras()
	_margem(area,false)
	var trechos: Array[Rect2] = [area]
	for lago in lagos:
		_margem(lago,true)
		var partes: Array[Rect2] = []
		for r in trechos:
			if not r.intersects(lago):
				partes.append(r)
				continue
			partes.append(Rect2(r.position.x,r.position.y,lago.position.x-r.position.x,r.size.y))
			partes.append(Rect2(lago.end.x,r.position.y,r.end.x-lago.end.x,r.size.y))
			partes.append(Rect2(lago.position.x,r.position.y,lago.size.x,lago.position.y-r.position.y))
			partes.append(Rect2(lago.position.x,lago.end.y,lago.size.x,r.end.y-lago.end.y))
		trechos = partes
		for lado in [-1,1]:
			for i in 4:
				var p := lago.get_center()
				_cena("rocha_costa",Vector3(p.x+lado*2.32,-1.28,p.y-3+i*2),.89,i)
				_cena("arbusto",Vector3(p.x+lado*2.77,-.2,p.y-3+i*2),.65,i)
	var material := RenderMaterials.load_material(RenderMaterials.HARBOR_GRASS).duplicate() as ShaderMaterial
	material.set_shader_parameter("mix_amount",.42)
	material.set_shader_parameter("enseada",true)
	for r in trechos:
		var p := r.get_center()
		_bloco(Vector3(p.x,-.82,p.y),Vector3(r.size.x,1.64,r.size.y),"#817258").material_override = material

# Faixa inclinada do limite de caminhada até o fundo, recortada pela água.
func _margem(area: Rect2, interna: bool) -> void:
	var cantos := [area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(area.position.x*752)
	for lado in 4:
		var a: Vector2 = cantos[lado]
		var b: Vector2 = cantos[(lado+1)%4]
		var n := maxi(5,ceili(a.distance_to(b)/1.35))
		var anterior := Vector3.ZERO
		var fundo := Vector3.ZERO
		for j in n+1:
			var v := a.lerp(b,float(j)/n)
			var p := Vector3(v.x,0,v.y)
			var dir := area.get_center().direction_to(v)
			var largura := rng.randf_range(2.4,5.1)
			if interna:
				largura = -rng.randf_range(.9,2.05)
			if j == 0 or j == n:
				largura = -1.86 if interna else 3.2
			var q := p+Vector3(dir.x*largura,-1.64,dir.y*largura)
			if j>0:
				for vertice in [anterior,p,q,anterior,q,fundo]:
					st.set_color(Color("#ad9469") if vertice.y==0.0 else Color("#578a84"))
					st.add_vertex(vertice)
			anterior = p
			fundo = q
	st.generate_normals()
	var margem := MeshInstance3D.new()
	margem.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	margem.material_override = mat
	add_child(margem)
