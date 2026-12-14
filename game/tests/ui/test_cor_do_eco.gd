extends TestCase
## Regra "a placa do eco é o único objeto ciano da sala" (07-Arte). Monta uma sala com placa de
## pressão, placa dupla, plataforma de eco e objetos que não são alvos, e confere que só o que está no
## grupo "eco_alvo" (ou dentro dele) usa cor ciana. Ciano aqui: matiz entre 162° e 202° com saturação
## e brilho altos o bastante para ser visto como ciano (a cor apagada da placa conta).

const GRUPO := &"eco_alvo"
const OURO := Color("#FFC85C")
const CINZA := Color("#6E6A62")
const HUE_MIN := 0.45
const HUE_MAX := 0.56
const SATURACAO_MIN := 0.3
const BRILHO_MIN := 0.3

var _sala: Node3D
var _grade: PuzzleView


func before_each() -> void:
	_sala = Node3D.new()
	tree.root.add_child(_sala)
	var placa := ObjectivePlate3D.new()
	placa.plate_id = "sala/placa"
	placa.position = Vector3(-6.0, 0.0, 0.0)
	_sala.add_child(placa)
	_grade = PuzzleView.new()
	_sala.add_child(_grade)
	_grade.add_plate("grade/a", Vector3(4.0, 0.0, 0.0), Vector2(2.0, 2.0))
	_grade.add_plate("grade/b", Vector3(8.0, 0.0, 0.0), Vector2(2.0, 2.0))
	_grade.add_platform("tabua/1", Vector3(0.0, 0.0, 4.0), Vector2(2.0, 2.0))
	_grade.add_stone("pedra/1", Vector3(0.0, 0.0, -4.0), Vector2(1.0, 1.0))
	_grade.add_shell("concha/1", Vector3(-4.0, 0.0, -4.0))
	var ouro := MeshInstance3D.new()
	ouro.mesh = BoxMesh.new()
	ouro.material_override = ObjectiveVisuals.material(OURO, true)
	ouro.position = Vector3(10.0, 0.0, 0.0)
	_sala.add_child(ouro)
	var pedra := MeshInstance3D.new()
	pedra.mesh = BoxMesh.new()
	pedra.material_override = ObjectiveVisuals.material(CINZA)
	pedra.position = Vector3(-10.0, 0.0, 0.0)
	_sala.add_child(pedra)


func after_each() -> void:
	_sala.queue_free()
	await tree.process_frame


static func e_ciano(c: Color) -> bool:
	return c.h >= HUE_MIN and c.h <= HUE_MAX and c.s >= SATURACAO_MIN and c.v >= BRILHO_MIN


static func _dentro_do_grupo(no: Node) -> bool:
	var atual := no
	while atual != null:
		if atual.is_in_group(GRUPO):
			return true
		atual = atual.get_parent()
	return false


## Cores usadas por um nó (material de malha, modulate de sprite e de rótulo).
static func _cores(no: Node) -> Array[Color]:
	var out: Array[Color] = []
	if no is MeshInstance3D:
		var mat := (no as MeshInstance3D).material_override as StandardMaterial3D
		if mat != null:
			out.append(mat.albedo_color)
			if mat.emission_enabled:
				out.append(mat.emission)
	elif no is Sprite3D:
		out.append((no as Sprite3D).modulate)
	elif no is Label3D:
		out.append((no as Label3D).modulate)
	return out


static func _varre(no: Node, achados: Array) -> void:
	for cor in _cores(no):
		if e_ciano(cor):
			achados.append(no)
			break
	for filho in no.get_children():
		_varre(filho, achados)


func _ciano_fora_dos_alvos() -> Array[String]:
	var achados: Array = []
	_varre(_sala, achados)
	var fora: Array[String] = []
	for no in achados:
		if not _dentro_do_grupo(no):
			fora.append(str(no.name))
	return fora


func test_sala_apagada_so_tem_ciano_nos_alvos() -> void:
	await tree.process_frame
	check(_ciano_fora_dos_alvos().is_empty(), "fora dos alvos: %s" % str(_ciano_fora_dos_alvos()))


func test_sala_acesa_so_tem_ciano_nos_alvos() -> void:
	EventBus.plate_contact_changed.emit("sala/placa", true)
	_grade.apply_event({"type": "double_plate_changed", "puzzle_id": "grade", "a": true, "b": true})
	_grade.apply_event({"type": "platform_solid_changed", "platform_id": "tabua/1", "solid": true})
	await tree.process_frame
	check(_ciano_fora_dos_alvos().is_empty(), "fora dos alvos: %s" % str(_ciano_fora_dos_alvos()))
	EventBus.plate_contact_changed.emit("sala/placa", false)


func test_as_placas_do_eco_tem_ciano_apagado() -> void:
	var achados: Array = []
	_varre(_sala, achados)
	check_eq(achados.size(), 3, "placa de pressão e as duas placas da grade aparecem como ciano apagado")


func test_placa_apagada_e_aro_fraco_sem_brilho() -> void:
	var placa := _sala.get_child(0) as ObjectivePlate3D
	check(not placa.spiral_lit, "começa apagada")
	var mat := placa._spiral.material_override as StandardMaterial3D
	check(not mat.emission_enabled, "apagada não tem brilho")
	check(e_ciano(mat.albedo_color), "apagada ainda é um aro ciano")
	check(mat.albedo_color.v < GameConst.COLOR_ECHO.v, "apagada é mais escura que o ciano cheio")
	EventBus.plate_contact_changed.emit("sala/placa", true)
	mat = placa._spiral.material_override as StandardMaterial3D
	check(mat.emission_enabled, "acesa tem brilho")
	check_eq(mat.albedo_color, GameConst.COLOR_ECHO, "acesa é o ciano cheio")
	EventBus.plate_contact_changed.emit("sala/placa", false)
