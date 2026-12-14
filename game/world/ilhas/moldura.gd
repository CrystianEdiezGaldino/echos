extends Node3D

func _cena(tipo: String, ponto: Vector3, escala: float, giro: float) -> Node3D:
	var pacote := load("res://art/world/blocagem/%s.glb" % tipo) as PackedScene
	var modelo := pacote.instantiate() as Node3D
	modelo.position = ponto
	modelo.scale = Vector3.ONE*escala
	modelo.rotation.y = giro
	add_child(modelo)
	return modelo

func _portico(ponto: Vector3, giro: float) -> void:
	var eixo := Basis(Vector3.UP,giro)
	for lado in [-1,1]:
		var pe := ponto+eixo*Vector3(lado*1.12,0,0)
		_bloco(pe+Vector3.UP*1.33,Vector3(0.22,2.66,0.22),"#6c4940")
		for y in [0.2,2.35]:
			_bloco(pe+Vector3.UP*y,Vector3(0.3,0.17,0.3),"#bc9151")
		var luz := _bloco(pe+Vector3.UP*2.83,Vector3(0.26,0.37,0.26),"#ffda82")
		var mat := luz.mesh.material as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission = Color("#ffc168")
		mat.emission_energy_multiplier = 0.65
	for y in [2.32,2.58]:
		var topo := _bloco(ponto+Vector3.UP*y,Vector3(3.03,0.16,0.35),"#354564")
		topo.rotation.y = giro
	var selo := _bloco(ponto+Vector3.UP*2.46,Vector3(0.42,0.42,0.43),"#d9ac59")
	selo.basis = eixo*Basis(Vector3.BACK,PI/4)


func _bloco(ponto: Vector3, medida: Vector3, cor: String) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = medida
	var tinta := StandardMaterial3D.new()
	tinta.albedo_color = Color(cor)
	tinta.roughness = 0.92
	caixa.material = tinta
	no.mesh = caixa
	no.position = ponto
	add_child(no)
	return no
