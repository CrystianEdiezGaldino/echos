class_name UiMinimap
extends Control
## Minimapa redondo: miolo de papel com aliados e a seta do jogador, sob a moldura da arte
## (minimapa-moldura). Orientado como a câmera. Os botões + e − mudam o alcance em metros e
## ficam numa coluna à esquerda do anel, fora da moldura, para não encostar no ornamento.

const ZOOM_SIDE_GAP := 12.0    # lógico: entre a moldura do anel e a coluna de botões
const ZOOM_STACK_GAP := 4.0    # lógico: entre o + e o −
const ALLY_HALF := 4.0
const EDGE_PADDING := 6.0

var right_xz: Vector2 = Vector2(1, 0)      # direita da câmera projetada no plano XZ
var forward_xz: Vector2 = Vector2(0, -1)   # frente da câmera projetada no plano XZ
var local_pos: Vector3 = Vector3.ZERO
var allies: Dictionary = {}                # id -> Vector3
var range_meters: float = UiHudArt.MINIMAP_RANGE_DEFAULT
var _zoom_box: VBoxContainer
var sala := GameConst.PROOF_ROOM_ID
const Guia = preload("res://client/player/guia_passagens.gd")

func _ready() -> void:
	EventBus.room_changed.connect(_sala_atual)

func _sala_atual(id: String) -> void:
	sala = id
	queue_redraw()

func _contorno(c: Vector2, area: Rect2) -> void:
	var linha := PackedVector2Array()
	var pos := Vector2(local_pos.x,local_pos.z)
	var r := _disk_radius()-EDGE_PADDING
	var escala := _disk_radius()/range_meters
	for canto in [area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y),area.position]:
		var d: Vector2 = canto-pos
		linha.append(Vector2(d.dot(right_xz),-d.dot(forward_xz))*escala)
	# Recorta cada segmento no círculo para evitar paredes falsas junto à borda.
	for i in 4:
		var a := linha[i]
		var v := linha[i+1]-a
		var len2 := v.length_squared()
		if len2 < .001:
			continue
		var t := -a.dot(v)/len2
		var h := r*r-(a+t*v).length_squared()
		if h <= 0:
			continue
		var dt := sqrt(h/len2)
		var lo := maxf(0,t-dt)
		var hi := minf(1,t+dt)
		if hi > lo:
			draw_line(c+a+v*lo,c+a+v*hi,Color("#886d54"),1.8,true)

func _cartografia(c: Vector2) -> void:
	match sala:
		Guia.Enseada.ID:
			_contorno(c,Guia.Enseada.AREA)
			for lago in Guia.Enseada.barreiras():
				_contorno(c,lago)
		GameConst.PROOF_ROOM_ID:
			_contorno(c,Rect2(-GameConst.PROOF_ROOM_SIZE*.5,GameConst.PROOF_ROOM_SIZE))
		GameConst.TRAINING_ROOM_ID:
			_contorno(c,GameConst.TRAINING_BOUNDS)
		GameConst.TEMPLE_ROOM_ID:
			_contorno(c,GameConst.TEMPLE_BOUNDS)
		GameConst.CERVO_ROOM_ID:
			var b := GameConst.CERVO_BOUNDS
			var z := GameConst.CERVO_BRIDGE_FAR_Z
			var x := GameConst.CERVO_BRIDGE_HALF_WIDTH
			_contorno(c,Rect2(-x,b.position.y,2*x,z-b.position.y))
			_contorno(c,Rect2(b.position.x,z,b.size.x,b.end.y-z))
	for destino in Guia.ROTAS.get(sala,[]):
		var d: Vector3 = destino[1]-local_pos
		var p := c+to_map(Vector2(d.x,d.z))
		draw_circle(p,4.8,Color("#523832"))
		draw_circle(p,3.1,Color("#eeb957"))
	if sala == GameConst.TEMPLE_ROOM_ID:
		for altar in GameConst.TEMPLE_ALTAR_POS:
			var d: Vector3 = altar-local_pos
			draw_circle(c+to_map(Vector2(d.x,d.z)),3.5,Color("#257476"))


func _init(p_size: Vector2 = UiHudArt.px(UiHudArt.MINIMAP_SIZE)) -> void:
	custom_minimum_size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_zoom()


func set_orientation(right: Vector2, forward: Vector2) -> void:
	right_xz = right.normalized() if right.length() > 0.001 else Vector2(1, 0)
	forward_xz = forward.normalized() if forward.length() > 0.001 else Vector2(0, -1)
	queue_redraw()


func set_world(p_local: Vector3, p_allies: Dictionary) -> void:
	local_pos = p_local
	allies = p_allies
	queue_redraw()


## Aumenta (`step` negativo) ou diminui o alcance, limitado a MIN e MAX.
func zoom(step: float) -> void:
	range_meters = clampf(range_meters + step, UiHudArt.MINIMAP_RANGE_MIN, UiHudArt.MINIMAP_RANGE_MAX)
	queue_redraw()


## Converte deslocamento no mundo (XZ) em posição relativa ao centro, em pixels.
func to_map(offset_xz: Vector2) -> Vector2:
	var radius := _disk_radius()
	var p := Vector2(offset_xz.dot(right_xz), -offset_xz.dot(forward_xz)) * (radius / range_meters)
	return p.limit_length(radius - EDGE_PADDING)


func _disk_radius() -> float:
	return minf(size.x, size.y) * 0.5 * UiHudArt.MINIMAP_RING


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, _disk_radius(), Color(UiTheme.PAPER, 0.92))
	var moldura := UiHudArt.hud("minimapa-moldura")
	if moldura != null:
		draw_texture_rect(moldura, Rect2(Vector2.ZERO, size), false)
	_cartografia(c)
	for id in allies.keys():
		var d: Vector3 = (allies[id] as Vector3) - local_pos
		draw_rect(Rect2(c + to_map(Vector2(d.x, d.z)) - Vector2.ONE * ALLY_HALF, Vector2.ONE * ALLY_HALF * 2.0), UiTheme.DENIM)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(-6, 6)]), UiTheme.INDIGO)


func _build_zoom() -> void:
	_zoom_box = VBoxContainer.new()
	_zoom_box.add_theme_constant_override("separation", UiHudArt.px(Vector2(0, ZOOM_STACK_GAP)).y)
	_zoom_box.position = _zoom_origin()
	add_child(_zoom_box)
	_zoom_box.add_child(_zoom_button("minimapa-zoom-mais", -UiHudArt.MINIMAP_ZOOM_STEP))
	_zoom_box.add_child(_zoom_button("minimapa-zoom-menos", UiHudArt.MINIMAP_ZOOM_STEP))


## Canto da coluna: à esquerda da moldura (x negativo) e centralizada na vertical do anel.
func _zoom_origin() -> Vector2:
	var box := UiHudArt.px(UiHudArt.MINIMAP_SIZE)
	var button := UiHudArt.px(UiHudArt.ZOOM_SIZE)
	var stack_h := button.y * 2.0 + UiHudArt.px(Vector2(0, ZOOM_STACK_GAP)).y
	var side := button.x + UiHudArt.px(Vector2(ZOOM_SIDE_GAP, 0)).x
	return Vector2(-side, (box.y - stack_h) * 0.5)


func _zoom_button(piece: String, step: float) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = UiHudArt.hud(piece)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.custom_minimum_size = UiHudArt.px(UiHudArt.ZOOM_SIZE)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(zoom.bind(step))
	return b
