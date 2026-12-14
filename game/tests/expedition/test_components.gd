extends TestCase
## Componentes de apresentação: só reagem à confirmação do servidor via EventBus.

var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		n.queue_free()
	_nodes.clear()


func _add(n: Node) -> Node:
	tree.root.add_child(n)
	_nodes.append(n)
	return n


func test_espiral_da_placa_so_acende_na_confirmacao() -> void:
	var p := ObjectivePlate3D.new()
	p.plate_id = "pl1"
	_add(p)
	check(not p.spiral_lit, "apagada de início")
	check_eq(p.spiral_color(), GameConst.COLOR_ECHO, "cor do eco")
	EventBus.plate_contact_changed.emit("outra", true)
	check(not p.spiral_lit, "outro id não acende")
	EventBus.plate_contact_changed.emit("pl1", true)
	check(p.spiral_lit, "acende ao confirmar")
	EventBus.plate_contact_changed.emit("pl1", false)
	check(not p.spiral_lit, "apaga ao soltar")


func test_placa_mantem_espiral_com_trava_confirmada() -> void:
	var p := ObjectivePlate3D.new()
	p.plate_id = "pl1"
	p.linked_gate_id = "g1"
	_add(p)
	EventBus.plate_contact_changed.emit("pl1", true)
	EventBus.gate_state_changed.emit("g1", true, true)
	EventBus.plate_contact_changed.emit("pl1", false)
	check(p.spiral_lit, "trava confirmada mantém acesa")


func test_grade_segue_estado_do_servidor() -> void:
	var g := ObjectiveGate3D.new()
	g.gate_id = "g1"
	_add(g)
	check(not g.is_open and not g.is_locked, "fechada")
	EventBus.gate_state_changed.emit("g1", true, false)
	check(g.is_open and not g.is_locked, "aberta")
	check_eq(g.current_color(), GameConst.COLOR_GATE_OPEN, "cor aberta")
	EventBus.gate_state_changed.emit("g1", true, true)
	check_eq(g.current_color(), GameConst.COLOR_TIME, "travada = dourado")
	EventBus.gate_state_changed.emit("g2", false, false)
	check(g.is_open, "outro id ignorado")


func test_altar_acende_so_com_evento() -> void:
	var a := ObjectiveAltar3D.new()
	a.altar_id = "altar_1"
	_add(a)
	check(not a.lit, "apagado")
	EventBus.altar_state_changed.emit("altar_1", true)
	check(a.lit, "aceso")
	check_eq(a.spiral_color(), GameConst.COLOR_TIME, "altar aceso é dourado (por onde eu vou), não ciano")


func test_sino_marcador_dourado_so_quando_habilitado() -> void:
	var b := ObjectiveBell3D.new()
	b.bell_id = "bell"
	_add(b)
	check(not b.marker_visible(), "sem marcador")
	EventBus.bell_state_changed.emit("bell", true, false)
	check(b.marker_visible(), "marcador dourado")
	check_eq(b.marker_color(), GameConst.COLOR_TIME, "dourado #FFC85C")
	EventBus.bell_state_changed.emit("bell", true, true)
	check(b.rung, "tocado")
	check(not b.marker_visible(), "marcador some após tocar")
