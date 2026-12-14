extends CenaCenario
const D = preload("res://shared/enseada.gd")
func build(cena: CenaTeste) -> void:
	var piso := ObjectiveVisuals.mesh_node(ObjectiveVisuals.box(Vector3(48,.12,36)),Color("#adab93"),Vector3(80,-.06,0))
	cena.add_child(piso)
	for p in D.LOCAIS+[D.EMBARQUE,D.TORRE,D.VOLTA]:
		cena.add_child(ObjectiveVisuals.mesh_node(ObjectiveVisuals.cylinder(.42,.7),Color("#c68a43"),p+Vector3.UP*.35))
	for r in D.barreiras():
		var meio := r.get_center()
		cena.add_child(ObjectiveVisuals.mesh_node(ObjectiveVisuals.box(Vector3(r.size.x,.08,r.size.y)),Color("#567b94"),Vector3(meio.x,.02,meio.y)))
	EventBus.room_changed.connect(func(id: String): print("[farol] sala ",id))
	EventBus.farol_estado.connect(func(v: int): print("[farol] estado ",v))
	var roteiro: Array = []
	for p in [D.EMBARQUE,D.LOCAIS[0],D.LOCAIS[1],D.LOCAIS[2],D.TORRE,D.VOLTA]:
		if p == D.LOCAIS[0]:
			roteiro.append({"walk":Vector3(63,0,13)})
		if p == D.LOCAIS[2]:
			roteiro.append({"walk":Vector3(97,0,-12)})
		if p == D.TORRE:
			roteiro.append({"walk":Vector3(97,0,-12)})
		roteiro.append_array([{"walk":p},{"press":"interact"},{"wait":.6}])
	cena.run_script(roteiro)
