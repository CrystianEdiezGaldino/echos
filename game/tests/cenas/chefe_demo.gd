class_name ChefeDemo
extends Node3D
## Demonstração de um chefe numa arena de blocagem, na cena de teste. Monta o corpo do chefe, desenha no chão
## a área de cada aviso de golpe, roda a IA da casa (AiDemoEncounter) e dispara marcos de tempo (fases, chamados).
## Não decide regra: a IA é a da casa, o jogador é o do servidor. Os golpes não ferem o jogador nesta cena:
## o que se mostra são avisos, áreas, fases e chamados. Logs com prefixo [chefe] para a verificação headless.

const LOG_PREFIX := "[chefe]"
const WARN_COLOR := Color(0.9, 0.3, 0.25, 0.42)
const AREA_LIFT := 0.04
const ARC_SEGMENTS := 48
const CONE_SEGMENTS := 16
const BODY_RADIUS := 0.6
const BODY_HEIGHT := 1.6
const SUMMON_RADIUS := 0.35
const SUMMON_HEIGHT := 1.0
const SUMMON_COLOR := Color("#7FB6E8")
const SUMMON_LIFE := 15.0
const LABEL_SIZE := 40
const LABEL_LIFT := 0.6
const CHEFE_BODY_COLOR := Color("#8C7FA8")

var driver: AiDemoEncounter
var boss: AiEnemyBase
var phase_hook := Callable()      # (fase: int) -> void, chamado em cada troca de fase
var events_hook := Callable()     # (eventos: Array) -> void, depois de cada lote de eventos
var tick_hook := Callable()       # (tempo: float) -> void, a cada passo da simulação
var _body: MeshInstance3D
var _base_y := 0.0
var _areas: Dictionary = {}
var _marks: Array = []
var _summons: Array = []
var _sim_time := 0.0


## Abre a arena: instancia a blocagem, esconde o chão neutro e os enfeites da sala de prova. Devolve a raiz.
static func abrir_arena(cena: CenaTeste, arena_path: String) -> Node3D:
	var scene := load(arena_path) as PackedScene
	if scene == null:
		push_error("ChefeDemo: arena ausente '%s'" % arena_path)
		return null
	var root := scene.instantiate() as Node3D
	cena.add_child(root)
	var neutral := cena.get_node_or_null("ChaoNeutro") as Node3D
	if neutral != null:
		neutral.visible = false
	cena._presenter.visible = false
	return root


## Posição de um marcador da arena (Marker3D), ou Vector3.ZERO se faltar (com erro).
static func marca(root: Node, nome: String) -> Vector3:
	var node := root.find_child(nome, true, false) as Node3D
	if node == null:
		push_error("ChefeDemo: marcador '%s' ausente na arena" % nome)
		return Vector3.ZERO
	return node.position


## Liga o chefe: corpo, ticker de IA e a leitura dos alvos (jogador e eco) de `targets`.
func comandar(enemy: AiEnemyBase, targets: Callable, base_y: float, nome: String) -> void:
	boss = enemy
	_base_y = base_y
	_body = _capsule(BODY_RADIUS, BODY_HEIGHT, CHEFE_BODY_COLOR, nome)
	driver = AiDemoEncounter.new()
	driver.enemies = [enemy]
	driver.targets_provider = targets
	driver.events_emitted.connect(_on_events)
	driver.ticked.connect(_on_ticked)
	add_child(driver)


## Marco no tempo da simulação: `acao` roda quando o ticker chega em `segundos`.
func agendar(segundos: float, acao: Callable) -> void:
	_marks.append([segundos, acao])
	_marks.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))


## Entrega ao palco os eventos gerados fora do ticker (um golpe direto, por exemplo).
func entregar(events: Array) -> void:
	_on_events(events)


func _on_ticked(sim_time: float) -> void:
	_sim_time = sim_time
	while not _marks.is_empty() and float(_marks[0][0]) <= sim_time:
		var mark: Array = _marks.pop_front()
		(mark[1] as Callable).call()
	_update_body()
	_expire_summons()
	if tick_hook.is_valid():
		tick_hook.call(sim_time)


func _update_body() -> void:
	if boss == null or _body == null:
		return
	_body.position = Vector3(boss.position.x, _base_y + BODY_HEIGHT * 0.5, boss.position.z)
	_body.rotation.y = atan2(boss.facing.x, boss.facing.z)


func _on_events(events: Array) -> void:
	for ev in events:
		_handle(ev)
	if events_hook.is_valid():
		events_hook.call(events)


func _handle(ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"warning":
			_show_warning(ev)
		"warning_cleared":
			_hide_warning(str(ev["id"]))
			print("%s golpe %s encerrado: %s" % [LOG_PREFIX, str(ev["id"]), str(ev["reason"])])
		"phase_changed":
			print("%s fase %d -> %d (vida %d/%d) t=%.2f" % [LOG_PREFIX, int(ev["from"]), int(ev["to"]),
				int(ev["hp"]), int(ev["hp_max"]), float(ev["time"])])
			if phase_hook.is_valid():
				phase_hook.call(int(ev["to"]))
		"summon":
			print("%s chamado de %d %s t=%.2f" % [LOG_PREFIX, int(ev["count"]), str(ev["kind"]), float(ev["time"])])
			for p in ev["positions"]:
				_summons.append([_capsule_at(p as Vector3, SUMMON_RADIUS, SUMMON_HEIGHT, SUMMON_COLOR), _sim_time + SUMMON_LIFE])
		"valve_opened":
			print("%s %s aberta t=%.2f" % [LOG_PREFIX, str(ev["id"]), float(ev["time"])])
		"smoke_started", "smoke_cleared", "smoke_blocked":
			print("%s %s t=%.2f" % [LOG_PREFIX, str(ev["type"]), float(ev.get("time", 0.0))])
		"defeated":
			print("%s derrotado t=%.2f" % [LOG_PREFIX, float(ev["time"])])
			if _body != null:
				_body.visible = false


func _show_warning(ev: Dictionary) -> void:
	var id := str(ev["id"])
	var mesh := area_mesh(ev["area"] as Dictionary)
	if mesh == null:
		return
	add_child(mesh)
	_areas[id] = mesh
	print("%s aviso %s t=%.2f execucao=%.2f" % [LOG_PREFIX, str(ev["kind"]), float(ev["start_time"]), float(ev["execute_time"])])
	EventBus.danger_warning.emit(id, str(ev["kind"]), ev["area"], float(ev["duration"]))


func _hide_warning(id: String) -> void:
	if _areas.has(id):
		(_areas[id] as Node).queue_free()
		_areas.erase(id)
	EventBus.danger_cleared.emit(id)


func _expire_summons() -> void:
	for i in range(_summons.size() - 1, -1, -1):
		if float(_summons[i][1]) <= _sim_time:
			(_summons[i][0] as Node).queue_free()
			_summons.remove_at(i)


## Malha do aviso no chão: anel, leque (cone) ou faixa (retângulo), na altura do chão.
static func area_mesh(area: Dictionary) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	match str(area.get("shape", "")):
		"ring":
			_ring(im, area)
		"cone":
			_cone(im, area)
		"rect":
			_rect(im, area)
		_:
			push_error("ChefeDemo: forma de aviso desconhecida '%s'" % str(area.get("shape", "")))
			return null
	var node := MeshInstance3D.new()
	node.mesh = im
	node.material_override = _warn_material()
	return node


static func _ring(im: ImmediateMesh, area: Dictionary) -> void:
	var c: Vector3 = area["center"]
	var r_in := float(area["inner_radius"])
	var r_out := float(area["outer_radius"])
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ARC_SEGMENTS:
		var a0 := TAU * float(i) / float(ARC_SEGMENTS)
		var a1 := TAU * float(i + 1) / float(ARC_SEGMENTS)
		var o0 := _lift(c + _dir_xz(a0) * r_out)
		var o1 := _lift(c + _dir_xz(a1) * r_out)
		var i0 := _lift(c + _dir_xz(a0) * r_in)
		var i1 := _lift(c + _dir_xz(a1) * r_in)
		_tri(im, o0, i0, o1)
		_tri(im, i0, i1, o1)
	im.surface_end()


static func _cone(im: ImmediateMesh, area: Dictionary) -> void:
	var o: Vector3 = area["origin"]
	var d: Vector3 = area["dir"]
	var radius := float(area["radius"])
	var half := deg_to_rad(float(area["angle_deg"])) * 0.5
	var base := atan2(d.x, d.z)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in CONE_SEGMENTS:
		var a0 := base - half + 2.0 * half * float(i) / float(CONE_SEGMENTS)
		var a1 := base - half + 2.0 * half * float(i + 1) / float(CONE_SEGMENTS)
		_tri(im, _lift(o), _lift(o + _dir_xz(a0) * radius), _lift(o + _dir_xz(a1) * radius))
	im.surface_end()


static func _rect(im: ImmediateMesh, area: Dictionary) -> void:
	var o: Vector3 = area["origin"]
	var d: Vector3 = area["dir"]
	var length := float(area["length"])
	var half_w := float(area["width"]) * 0.5
	var side := Vector3(-d.z, 0.0, d.x) * half_w
	var c0 := _lift(o - side)
	var c1 := _lift(o + side)
	var c2 := _lift(o + d * length + side)
	var c3 := _lift(o + d * length - side)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_tri(im, c0, c1, c2)
	_tri(im, c0, c2, c3)
	im.surface_end()


static func _tri(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3) -> void:
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_add_vertex(c)


static func _dir_xz(angle: float) -> Vector3:
	return Vector3(sin(angle), 0.0, cos(angle))


static func _lift(p: Vector3) -> Vector3:
	return Vector3(p.x, AREA_LIFT, p.z)


static func _warn_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = WARN_COLOR
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _capsule(radius: float, height: float, color: Color, nome: String) -> MeshInstance3D:
	var node := _capsule_at(Vector3.ZERO, radius, height, color)
	node.name = nome
	var label := Label3D.new()
	label.text = nome
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = LABEL_SIZE
	label.position = Vector3(0.0, height * 0.5 + LABEL_LIFT, 0.0)
	node.add_child(label)
	return node


func _capsule_at(p: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	node.material_override = m
	node.position = p + Vector3(0.0, height * 0.5, 0.0)
	add_child(node)
	return node


# --- Luta do servidor (ArenaFightSystem): a cena só mostra o que o servidor decide ---

var _servidor := Callable()     # () -> Vector3: posição atual do chefe no servidor
var _tempo := 0.0               # relógio de parede da cena (tick_hook e sineiros)


## O corpo segue `pos_chefe` a cada quadro; os avisos chegam pelo EventBus (os mesmos que o cliente recebe
## do servidor). Nenhuma IA roda aqui: o combate é do servidor.
func acompanhar(pos_chefe: Callable, base_y: float, nome: String) -> void:
	_servidor = pos_chefe
	_base_y = base_y
	_body = _capsule(BODY_RADIUS, BODY_HEIGHT, CHEFE_BODY_COLOR, nome)
	EventBus.danger_warning.connect(_on_aviso_servidor)
	EventBus.danger_cleared.connect(_on_fim_servidor)


func _process(delta: float) -> void:
	_tempo += delta
	_sim_time = _tempo
	if _servidor.is_valid() and _body != null:
		var p: Vector3 = _servidor.call()
		_body.position = Vector3(p.x, _base_y + BODY_HEIGHT * 0.5, p.z)
	_expire_summons()
	if tick_hook.is_valid():
		tick_hook.call(_tempo)


func _on_aviso_servidor(id: String, _kind: String, area: Dictionary, _duration: float) -> void:
	var mesh := area_mesh(area)
	if mesh == null or _areas.has(id):
		return
	add_child(mesh)
	_areas[id] = mesh


func _on_fim_servidor(id: String) -> void:
	if _areas.has(id):
		(_areas[id] as Node).queue_free()
		_areas.erase(id)
