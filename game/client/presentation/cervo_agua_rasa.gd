class_name CervoAguaRasa
extends Node3D
## Água rasa da fase do anel do Cervo da Maré (apresentação). Sobe pela arena na fase 2 (a do anel) e
## desce quando a fase acaba ou o Cervo acalma. Só visual: sem dano e sem colisão.
## A placa lateral fica seca: a água tem um recorte no lugar dela e a borda da placa fica clara.
## Fase e calma vêm do servidor pelo EventBus (boss_state_changed, boss_calmed); os avisos de anel
## (danger_warning, kind cervo_anel) só fazem a superfície ondular. Nada aqui decide regra.

const WATER_COLOR := Color("#5E9C8F")        # turquesa diluído: nunca saturado
const WATER_ALPHA := 0.55
const EDGE_COLOR := Color("#E8E0CC")         # borda clara da placa seca
const RING_PHASE := 2                        # a fase do anel: o anel só existe na fase 2 do Cervo
const RISE_SECONDS := 1.5                    # s para subir ou descer por inteiro
const WATER_TOP := 0.12                      # m, superfície com a água alta
const WATER_BOTTOM := -0.45                  # m, abaixo do chão: escondida
const CELL := 1.0                            # m, lado de cada quadrado da malha da água
const EDGE_WIDTH := 0.1                      # m, espessura da borda clara
const EDGE_HEIGHT := 0.12                    # m, altura da borda
const RIPPLE_AMPLITUDE := 0.025              # m, ondulação enquanto um anel está sendo anunciado
const RIPPLE_SPEED := 2.4                    # rad/s
const RIPPLE_MIN_SECONDS := 0.5              # s, ondulação mínima por aviso de anel

var _reduzido := false
var _agua: MeshInstance3D
var _borda: Node3D
var _fase := 0
var _calmo := false
var _alvo := 0.0                             # nível que a água deve alcançar: 0 desce, 1 sobe
var _nivel := 0.0                            # nível atual: 0 escondida, 1 alta
var _ondulacao_left := 0.0
var _tempo := 0.0


## Nível que a água deve ter: alta só na fase do anel e enquanto o Cervo não acalmou.
static func nivel_alvo(fase: int, calmo: bool) -> float:
	return 1.0 if fase == RING_PHASE and not calmo else 0.0


func _ready() -> void:
	EventBus.boss_state_changed.connect(_on_boss_state_changed)
	EventBus.boss_calmed.connect(_on_boss_calmed)
	EventBus.danger_warning.connect(_on_danger_warning)


func _exit_tree() -> void:
	if EventBus.boss_state_changed.is_connected(_on_boss_state_changed):
		EventBus.boss_state_changed.disconnect(_on_boss_state_changed)
	if EventBus.boss_calmed.is_connected(_on_boss_calmed):
		EventBus.boss_calmed.disconnect(_on_boss_calmed)
	if EventBus.danger_warning.is_connected(_on_danger_warning):
		EventBus.danger_warning.disconnect(_on_danger_warning)


func _process(delta: float) -> void:
	avancar(delta)


## Monta a água sobre `area` (chão da arena, x e z) com o recorte da placa lateral em `placa`.
func configurar(area: Rect2, placa: Vector3) -> void:
	_agua = MeshInstance3D.new()
	_agua.mesh = _malha_agua(area, placa)
	var tinta := ShaderMaterial.new()
	tinta.shader = preload("res://art/shaders/mare_arena.gdshader")
	tinta.set_shader_parameter("rasa",WATER_COLOR)
	tinta.set_shader_parameter("densidade",WATER_ALPHA)
	tinta.set_shader_parameter("placa",Vector2(placa.x,placa.z))
	tinta.set_shader_parameter("meia",GameConst.PLATE_SIZE*.5)
	tinta.render_priority = -8
	_agua.material_override = tinta
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_inside_tree():
		var prefs := get_node_or_null("/root/Settings")
		if prefs:
			_reduzido = bool(prefs.get_value("reduce_camera_motion"))
			prefs.changed.connect(func(chave: String, valor: Variant):
				if chave=="reduce_camera_motion":
					_reduzido = bool(valor))
	_agua.position.y = WATER_BOTTOM
	add_child(_agua)
	_borda = _borda_placa(placa)
	add_child(_borda)


## Avança o nível da água e a ondulação. Chamado a cada quadro (e pelos testes, sem árvore de cena).
func avancar(delta: float) -> void:
	_tempo += delta
	_nivel = move_toward(_nivel, _alvo, delta / RISE_SECONDS)
	_ondulacao_left = maxf(_ondulacao_left - delta, 0.0)
	if _agua == null:
		return
	_agua.visible = _nivel > 0
	var onda := 0.0
	if not _reduzido and _agua.visible:
		var tinta := _agua.material_override as ShaderMaterial
		tinta.set_shader_parameter("relogio",_tempo)
		tinta.set_shader_parameter("pulso",minf(1.0,_ondulacao_left*3))
		if _ondulacao_left > 0.0:
			onda = sin(_tempo * RIPPLE_SPEED) * RIPPLE_AMPLITUDE
	_agua.position.y = lerpf(WATER_BOTTOM, WATER_TOP, _nivel) + onda


func nivel() -> float:
	return _nivel


func _on_boss_state_changed(boss_id: String, _display_name: String, _hp: int, _hp_max: int, phase: int) -> void:
	if boss_id != AiCervoDaMare.BOSS_ID:
		return
	_fase = phase
	_alvo = nivel_alvo(_fase, _calmo)


func _on_boss_calmed(boss_id: String) -> void:
	if boss_id != AiCervoDaMare.BOSS_ID:
		return
	_calmo = true
	_alvo = nivel_alvo(_fase, _calmo)


func _on_danger_warning(_warning_id: String, kind: String, _area: Dictionary, duration: float) -> void:
	if kind == AiCervoDaMare.KIND_RING:
		_ondulacao_left = maxf(duration, RIPPLE_MIN_SECONDS)


static func _malha_agua(area: Rect2, placa: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var colunas := int(round(area.size.x / CELL))
	var linhas := int(round(area.size.y / CELL))
	for i in colunas:
		for j in linhas:
			var x0 := area.position.x + float(i) * CELL
			var z0 := area.position.y + float(j) * CELL
			if _seca(x0 + CELL * 0.5, z0 + CELL * 0.5, placa):
				continue
			_quadrado(st, x0, z0)
	return st.commit()


static func _seca(x: float, z: float, placa: Vector3) -> bool:
	var meia := GameConst.PLATE_SIZE * 0.5
	return absf(x - placa.x) <= meia and absf(z - placa.z) <= meia


static func _quadrado(st: SurfaceTool, x0: float, z0: float) -> void:
	var x1 := x0 + CELL
	var z1 := z0 + CELL
	for ponto in [Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1),
			Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1)]:
		st.add_vertex(ponto)


## Borda clara em volta da placa seca: quatro réguas finas, na altura da superfície.
static func _borda_placa(placa: Vector3) -> Node3D:
	var raiz := Node3D.new()
	var meia := GameConst.PLATE_SIZE * 0.5
	var lado := GameConst.PLATE_SIZE + EDGE_WIDTH * 2.0
	var reguas := [
		[Vector3(placa.x, EDGE_HEIGHT * 0.5, placa.z - meia - EDGE_WIDTH * 0.5), Vector3(lado, EDGE_HEIGHT, EDGE_WIDTH)],
		[Vector3(placa.x, EDGE_HEIGHT * 0.5, placa.z + meia + EDGE_WIDTH * 0.5), Vector3(lado, EDGE_HEIGHT, EDGE_WIDTH)],
		[Vector3(placa.x - meia - EDGE_WIDTH * 0.5, EDGE_HEIGHT * 0.5, placa.z), Vector3(EDGE_WIDTH, EDGE_HEIGHT, GameConst.PLATE_SIZE)],
		[Vector3(placa.x + meia + EDGE_WIDTH * 0.5, EDGE_HEIGHT * 0.5, placa.z), Vector3(EDGE_WIDTH, EDGE_HEIGHT, GameConst.PLATE_SIZE)],
	]
	for regua in reguas:
		var node := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = regua[1]
		node.mesh = caixa
		node.position = regua[0]
		var material := StandardMaterial3D.new()
		material.albedo_color = EDGE_COLOR
		node.material_override = material
		raiz.add_child(node)
	return raiz
