extends TestCase
## RenderBellWash (07-Arte, "O toque do sino lava a aquarela"): ordem chão → água → céu, só começa com o
## toque confirmado do sino certo, fica entre o passe da aquarela e os sinais de jogo, e some no fim.

const BELL := "temple_bell"
const OTHER_BELL := "outro_sino"

var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func _make(start_unrestored: bool = true) -> RenderBellWash:
	var wash := RenderBellWash.new()
	wash.bell_id = BELL
	wash.origin = Vector3(0.0, 0.0, -12.5)
	wash.start_unrestored = start_unrestored
	tree.root.add_child(wash)
	_nodes.append(wash)
	return wash


func _quad(wash: RenderBellWash) -> MeshInstance3D:
	return wash.find_child("VeuDaLavagem", true, false) as MeshInstance3D


func test_shader_loads_with_documented_uniforms() -> void:
	var shader := load(RenderBellWash.SHADER_PATH) as Shader
	check(shader != null, "shader da lavagem carrega")
	if shader == null:
		return
	check_eq(shader.get_mode(), Shader.MODE_SPATIAL, "spatial")
	var names: Array[String] = []
	for u in shader.get_shader_uniform_list():
		names.append(str(u["name"]))
	for expected in ["origin", "radius_ground", "radius_water", "sky_restored", "veil_strength", "edge_strength"]:
		check(names.has(expected), "uniform %s" % expected)
	check(not shader.code.contains("hint_screen_texture"), "não relê a cópia de tela: não desfaz a aquarela")


func test_quad_sits_between_watercolor_pass_and_game_signals() -> void:
	var wash := _make()
	check(RenderBellWash.QUAD_PRIORITY > RenderWatercolorPost.QUAD_PRIORITY, "depois do passe da aquarela")
	check(RenderBellWash.QUAD_PRIORITY > 0, "depois da água do mar (prioridade 0, sem profundidade)")
	check(RenderBellWash.QUAD_PRIORITY < 10, "antes dos sinais de jogo (prioridade 10)")
	check_eq(wash.material.render_priority, RenderBellWash.QUAD_PRIORITY, "prioridade aplicada no material")
	check(_quad(wash).extra_cull_margin >= 10000.0, "nunca cortado pelo frustum")


func test_order_is_ground_then_water_then_sky() -> void:
	var early := RenderBellWash.stage_values(0.5)
	check(float(early["ground"]) > 0.0, "chão começa logo")
	check_near(float(early["water"]), 0.0, 0.0001, "água ainda não")
	check_near(float(early["sky"]), 0.0, 0.0001, "céu ainda não")
	var mid := RenderBellWash.stage_values(RenderBellWash.WATER_DELAY + 0.5)
	check(float(mid["water"]) > 0.0, "água começa depois")
	check(float(mid["water"]) < float(mid["ground"]), "água atrás do chão")
	check_near(float(mid["sky"]), 0.0, 0.0001, "céu ainda não")
	var late := RenderBellWash.stage_values(RenderBellWash.SKY_DELAY + RenderBellWash.SKY_FADE * 0.5)
	check(float(late["sky"]) > 0.0 and float(late["sky"]) < 1.0, "céu voltando por último")


func test_finishes_fully_restored_and_edge_fades() -> void:
	var end := RenderBellWash.stage_values(60.0)
	check(bool(end["done"]), "termina")
	check_near(float(end["ground"]), RenderBellWash.DEFAULT_RADIUS, 0.0001, "chão inteiro")
	check_near(float(end["water"]), RenderBellWash.DEFAULT_RADIUS, 0.0001, "água inteira")
	check_near(float(end["sky"]), 1.0, 0.0001, "céu inteiro")
	check_near(float(end["edge"]), 0.0, 0.0001, "borda de pigmento some")
	check_near(float(end["veil"]), RenderBellWash.HORIZON_VEIL, 0.0001, "véu fraco fica no horizonte")
	check_near(float(RenderBellWash.stage_values(60.0, 60.0, false)["veil"]), 0.0, 0.0001, "sem horizonte, véu some")
	check(not bool(RenderBellWash.stage_values(5.0)["done"]), "não termina no meio")


func test_starts_veiled_and_waits_for_the_bell() -> void:
	var wash := _make()
	check(_quad(wash).visible == RenderBellWash._supported(), "véu visível antes do toque (fora da compatibilidade)")
	check_near(float(wash.parameter("radius_ground")), 0.0, 0.0001, "nada curado antes do toque")
	check(float(wash.parameter("veil_strength")) > 0.0, "véu com força")
	EventBus.bell_state_changed.emit(BELL, true, false)
	check(not wash.running, "habilitado sem toque não começa")
	EventBus.bell_state_changed.emit(OTHER_BELL, true, true)
	check(not wash.running, "outro sino não começa")
	EventBus.bell_state_changed.emit(BELL, true, true)
	check(wash.running, "toque confirmado começa a lavagem")


func test_process_advances_and_keeps_horizon_veil() -> void:
	var wash := _make()
	var done: Array[String] = []
	wash.wash_finished.connect(func(id: String) -> void: done.append(id))
	wash.begin()
	wash._process(1.0)
	check(float(wash.parameter("radius_ground")) > 0.0, "anel andou")
	for i in 30:
		wash._process(0.5)
	check(wash.finished, "terminou")
	check(_quad(wash).visible == RenderBellWash._supported(), "véu do horizonte fica no fim")
	check_near(float(wash.parameter("veil_strength")), RenderBellWash.VEIL_STRENGTH * RenderBellWash.HORIZON_VEIL,
		0.0001, "véu do horizonte mais fraco")
	check_eq(done, [BELL], "sinal de fim uma vez, com o sino")
	wash.begin()
	check(not wash.running, "não recomeça depois de terminar")


func test_without_horizon_veil_hides_at_the_end() -> void:
	var wash := _make()
	wash.keep_horizon_veil = false
	wash.begin()
	for i in 30:
		wash._process(0.5)
	check(wash.finished, "terminou")
	check(not _quad(wash).visible, "véu escondido no fim")
	check_near(float(wash.parameter("veil_strength")), 0.0, 0.0001, "véu sumiu devagar até zero")


func test_reconnects_after_reparent() -> void:
	var wash := _make()
	var other := Node.new()
	tree.root.add_child(other)
	_nodes.append(other)
	wash.reparent(other)
	EventBus.bell_state_changed.emit(BELL, true, true)
	check(wash.running, "ainda ouve o sino depois de trocar de pai")


func test_without_veil_only_the_ring_passes() -> void:
	var wash := _make(false)
	check(not _quad(wash).visible, "sem véu antes do toque")
	check_near(float(wash.parameter("veil_strength")), 0.0, 0.0001, "força do véu zero")
