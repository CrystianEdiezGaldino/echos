extends TestCase
## Arenas dos chefes (world/arenas/*.tscn): marcadores, geometria, consistência com o servidor
## e área de jogo. A Garça e o Guardião cabem nos 24 x 16 m da sala de prova (é lá que o servidor
## deixa o jogador andar na cena de teste). O Cervo segue CERVO_BOUNDS do servidor.

const ARENA_DIR := "res://world/arenas/"
const CERVO_PATH := ARENA_DIR + "cervo_da_mare.tscn"
const GARCA_PATH := ARENA_DIR + "garca_de_cinza.tscn"
const GUARDIAO_PATH := ARENA_DIR + "guardiao_eclipse.tscn"
const ROOM_HALF_X := 11.0   # chão jogável da sala de prova (12 m de parede, com margem)
const ROOM_HALF_Z := 7.5
const EPS := 0.05


func _instance(path: String) -> Node3D:
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	return scene.instantiate() as Node3D


func _marker(root: Node, name: String) -> Node3D:
	return root.find_child(name, true, false) as Node3D


func _box_size(root: Node, body: String) -> Vector3:
	var mesh := (root.find_child(body, true, false) as Node).find_child("Malha", false, false) as MeshInstance3D
	if mesh == null or not (mesh.mesh is BoxMesh):
		return Vector3.ZERO
	return (mesh.mesh as BoxMesh).size


func _free(root: Node) -> void:
	root.free()


func _inside_room(p: Vector3) -> bool:
	return absf(p.x) <= ROOM_HALF_X and absf(p.z) <= ROOM_HALF_Z


# --- carregamento e marcadores ---

func test_every_arena_loads_with_its_reading() -> void:
	var expected := {CERVO_PATH: "eco_e_agua", GARCA_PATH: "verticalidade", GUARDIAO_PATH: "terreno_que_muda"}
	for path in expected:
		var root := _instance(path)
		check(root != null, "carrega %s" % path)
		if root == null:
			continue
		check_eq(str(root.get_meta("leitura", "")), expected[path], "leitura de %s" % path)
		_free(root)


func test_every_arena_has_entry_boss_and_camera_markers() -> void:
	for path in [CERVO_PATH, GARCA_PATH, GUARDIAO_PATH]:
		var root := _instance(path)
		if root == null:
			check(false, "carrega %s" % path)
			continue
		for name in ["Entrada", "Chefe"]:
			check(_marker(root, name) != null, "%s tem %s" % [path.get_file(), name])
		var camera := _marker(root, "CameraCena") if path != GARCA_PATH else _marker(root, "CameraQuadro")
		check(camera != null and camera.has_meta("mira"), "%s tem câmera com mira" % path.get_file())
		_free(root)


# --- Cervo: o que o servidor já define ---

func test_cervo_arena_matches_server_bounds() -> void:
	var root := _instance(CERVO_PATH)
	if root == null:
		check(false, "carrega cervo")
		return
	var boss := _marker(root, "Chefe")
	check(boss.position.is_equal_approx(GameConst.CERVO_BOSS_START), "Cervo começa onde o servidor manda")
	check(_marker(root, "Placa").position.is_equal_approx(GameConst.CERVO_PLATE_POS), "placa lateral no ponto do servidor")
	check(_marker(root, "Entrada").position.is_equal_approx(GameConst.CERVO_SPAWN), "entrada na ponte = CERVO_SPAWN")
	check(_marker(root, "Chegada").position.z >= GameConst.CERVO_BRIDGE_FAR_Z, "chegada além da linha do servidor")
	var bounds := GameConst.CERVO_BOUNDS
	check(boss.position.x >= bounds.position.x and boss.position.x <= bounds.end.x, "Cervo dentro de x")
	check(boss.position.z >= bounds.position.y and boss.position.z <= bounds.end.y, "Cervo dentro de z")
	check_near(_box_size(root, "Ponte").x, GameConst.CERVO_BRIDGE_HALF_WIDTH * 2.0, EPS, "largura da ponte")
	_free(root)


# --- Garça: o ninho alto, a rampa e as válvulas ---

func test_garca_ramp_reaches_the_nest_top() -> void:
	var root := _instance(GARCA_PATH)
	if root == null:
		check(false, "carrega garça")
		return
	var ramp := root.find_child("Rampa", false, false) as Node3D
	var nest := root.find_child("Ninho", false, false) as Node3D
	var length := Vector2(3.0, 2.5).length()
	# Ponta norte da rampa, na face de cima: deve encostar no topo do ninho (y 2,5; z 4).
	var top_end := ramp.transform * Vector3(0.0, 0.15, -length * 0.5)
	check_near(top_end.y, 2.5, 0.05, "rampa encosta no topo do ninho (altura)")
	check_near(top_end.z, 4.0, 0.05, "rampa encosta no topo do ninho (recuo)")
	check_near(nest.position.y + 1.25, 2.5, EPS, "ninho tem topo em 2,5")
	# Ponta sul da rampa: sai do chão.
	var bottom_end := ramp.transform * Vector3(0.0, 0.15, length * 0.5)
	check(absf(bottom_end.y) <= 0.2, "pé da rampa no chão")
	_free(root)


func test_garca_valves_are_on_the_ground_apart_from_the_nest() -> void:
	var root := _instance(GARCA_PATH)
	if root == null:
		check(false, "carrega garça")
		return
	var v1 := _marker(root, "Valvula_1").position
	var v2 := _marker(root, "Valvula_2").position
	check_near(v1.y, 0.0, EPS, "válvula 1 no chão")
	check_near(v2.y, 0.0, EPS, "válvula 2 no chão")
	check(Vector2(v1.x, v1.z).length() > 6.0, "válvula 1 fora do ninho")
	check(Vector2(v2.x, v2.z).length() > 6.0, "válvula 2 fora do ninho")
	check(v1.distance_to(v2) > 12.0, "válvulas longe uma da outra")
	_free(root)


# --- Guardião: placas, azulejos, parapeito com saída ---

func test_guardiao_plates_match_the_ai_plate_positions() -> void:
	var root := _instance(GUARDIAO_PATH)
	if root == null:
		check(false, "carrega guardião")
		return
	check(_marker(root, "Placa_A").position.is_equal_approx(Vector3(-5.0, 0.0, 2.5)), "placa A")
	check(_marker(root, "Placa_B").position.is_equal_approx(Vector3(5.0, 0.0, 2.5)), "placa B")
	_free(root)


func test_guardiao_has_twelve_tiles_for_the_phase_colors() -> void:
	var root := _instance(GUARDIAO_PATH)
	if root == null:
		check(false, "carrega guardião")
		return
	var tiles := 0
	for child in root.get_children():
		if str(child.name).begins_with("Azulejo_"):
			tiles += 1
	check_eq(tiles, 12, "12 azulejos")
	_free(root)


func test_guardiao_parapet_leaves_the_south_gap_open() -> void:
	var root := _instance(GUARDIAO_PATH)
	if root == null:
		check(false, "carrega guardião")
		return
	var west := root.find_child("ParapeitoSulOeste", false, false) as Node3D
	var east := root.find_child("ParapeitoSulLeste", false, false) as Node3D
	var west_edge := west.position.x + _box_size(root, "ParapeitoSulOeste").x * 0.5
	var east_edge := east.position.x - _box_size(root, "ParapeitoSulLeste").x * 0.5
	check_near(west_edge, -1.5, EPS, "borda oeste da saída")
	check_near(east_edge, 1.5, EPS, "borda leste da saída")
	_free(root)


# --- área de jogo ---

func test_garca_and_guardiao_stay_inside_the_test_room() -> void:
	for path in [GARCA_PATH, GUARDIAO_PATH]:
		var root := _instance(path)
		if root == null:
			check(false, "carrega %s" % path)
			continue
		for name in ["Entrada", "Chefe"]:
			check(_inside_room(_marker(root, name).position), "%s: %s dentro da sala" % [path.get_file(), name])
		_free(root)
