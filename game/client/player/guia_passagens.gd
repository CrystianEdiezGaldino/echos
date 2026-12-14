extends Node3D
## G alterna destinos, sem atravessar salas nem liberar portões.
const Enseada = preload("res://shared/enseada.gd")
const ROTAS := {
	Enseada.ID: [["Farolete",Enseada.TORRE],["Barco para o porto",Enseada.VOLTA],
		["Costa oeste",Enseada.LOCAIS[0]],["Acampamento",Enseada.LOCAIS[1]],["Costa leste",Enseada.LOCAIS[2]]],
	GameConst.PROOF_ROOM_ID: [["Templo das Marés",GameConst.TEMPLE_DOOR_IN],["Cais de treino",GameConst.TRAINING_DOOR_IN],["Ponte do Cervo",GameConst.CERVO_DOOR_IN],["Enseada do Farol",Enseada.EMBARQUE]],
	GameConst.TRAINING_ROOM_ID: [["Alvo de treino",GameConst.TRAINING_DUMMY_POS],["Porto",GameConst.TRAINING_DOOR_OUT]],
	GameConst.TEMPLE_ROOM_ID: [["Sino",GameConst.TEMPLE_BELL_POS],["Porto",GameConst.TEMPLE_DOOR_OUT]],
	GameConst.CERVO_ROOM_ID: [["Porto",GameConst.CERVO_DOOR_OUT]]
}
var prova: ProofRoomPresenter
var jogador: LocalPlayer
var sala := GameConst.PROOF_ROOM_ID
var indice := -1
var percurso := PackedVector3Array()
var ultimo_alvo := Vector3.INF
var ultima_pos := Vector3.INF
var conversa := false
var faixa := Label.new()
var pontos: Array[MeshInstance3D] = []

func _ready() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	camada.add_child(faixa)
	faixa.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	faixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	faixa.offset_top = 86
	faixa.add_theme_font_size_override("font_size",22)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("#18283ce8")
	fundo.set_corner_radius_all(7)
	fundo.content_margin_left = 15
	fundo.content_margin_right = 15
	fundo.content_margin_top = 6
	fundo.content_margin_bottom = 6
	faixa.add_theme_stylebox_override("normal",fundo)
	faixa.add_theme_color_override("font_color",Color("#fff1bf"))
	faixa.add_theme_color_override("font_outline_color",Color("#16253b"))
	faixa.add_theme_constant_override("outline_size",6)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	faixa.hide()
	var pedra := BoxMesh.new()
	pedra.size = Vector3(.115,.035,.115)
	var tinta := StandardMaterial3D.new()
	tinta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tinta.albedo_color = Color("#ffdb77")
	pedra.material = tinta
	for i in 12:
		var no := MeshInstance3D.new()
		no.mesh = pedra
		no.rotation.y = PI/4
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
		pontos.append(no)
	EventBus.room_changed.connect(_trocar)
	EventBus.dialogue_started.connect(func(_id: String): conversa = true)
	EventBus.dialogue_ended.connect(func(_id: String): conversa = false)
	hide()

func _trocar(id: String) -> void:
	sala = id
	indice = -1
	hide()
	faixa.hide()

func _unhandled_input(event: InputEvent) -> void:
	if conversa or not ROTAS.has(sala) or not event is InputEventKey:
		return
	if event.pressed and not event.echo and event.keycode == KEY_G:
		indice += 1
		if indice >= ROTAS[sala].size():
			indice = -1
		get_viewport().set_input_as_handled()

static func trecho(id: String, pos: Vector3, alvo: Vector3) -> Vector3:
	if id == GameConst.CERVO_ROOM_ID and pos.z >= GameConst.CERVO_BRIDGE_FAR_Z and absf(pos.x) > 1.65:
		return Vector3(0,0,GameConst.CERVO_BRIDGE_FAR_Z+.35)
	return alvo

# Arestas visíveis entre as quinas das lagoas e as duas pontas da rota.
static func desvio(pos: Vector3, fim: Vector3) -> PackedVector3Array:
	var grafo := AStar3D.new()
	var lagos := Enseada.barreiras()
	var vertices := PackedVector3Array([pos,fim])
	for lago in lagos:
		var b := lago.grow(.88)
		for x in [b.position.x,b.end.x]:
			for z in [b.position.y,b.end.y]:
				vertices.append(Vector3(x,0,z))
	for i in vertices.size():
		grafo.add_point(i,vertices[i])
		for j in i:
			var livre := true
			for lago in lagos:
				var b := lago.grow(GameConst.CAPSULE_RADIUS-.01)
				var volume := AABB(Vector3(b.position.x,-1,b.position.y),Vector3(b.size.x,2,b.size.y))
				if volume.intersects_segment(vertices[i],vertices[j]) != null:
					livre = false
					break
			if livre:
				grafo.connect_points(i,j)
	return grafo.get_point_path(0,1)

func _process(_dt: float) -> void:
	visible = indice >= 0 and not conversa and jogador != null
	faixa.visible = visible
	if not visible:
		return
	var destino: Array = ROTAS[sala][indice]
	var pos := jogador.prediction.sim.position
	pos.y = 0
	var fim: Vector3 = destino[1]
	var nome: String = destino[0]
	if sala == GameConst.PROOF_ROOM_ID and prova != null and not prova.gate.is_open:
		var x := prova.gate_position().x
		if pos.x < x and fim.x > x:
			fim = prova.plate_position()
			nome = "Grade fechada · Placa do Eco"
		elif pos.x > x and fim.x < x:
			fim = prova.gate_position()
			nome = "Grade fechada"
	var via := trecho(sala,pos,fim)
	var rota := PackedVector3Array([pos,via,fim])
	if sala == Enseada.ID:
		if ultimo_alvo != fim or ultima_pos.distance_to(pos) > .18:
			ultimo_alvo = fim
			ultima_pos = pos
			percurso = desvio(pos,fim)
		if percurso.size() >= 2:
			rota = percurso.duplicate()
			rota[0] = pos
	var total := 0.0
	for i in range(1,rota.size()):
		total += rota[i-1].distance_to(rota[i])
	faixa.text = "%s   ·   %s   [G]" % [nome,"Aqui" if total < 1.1 else "%.1f m" % total]
	for i in pontos.size():
		var d := .84+i*.58
		pontos[i].visible = d < total
		for j in range(1,rota.size()):
			var a := rota[j-1]
			var b := rota[j]
			if d <= a.distance_to(b):
				pontos[i].position = a.move_toward(b,d)+Vector3.UP*.055
				break
			d -= a.distance_to(b)
