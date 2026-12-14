extends TestCase
## WASD relativo à tela (base da câmera projetada no piso) e criação das views dos aliados.


func test_move_keys_follow_camera_base_on_the_floor() -> void:
	var camera := Camera3D.new()
	tree.root.add_child(camera)
	camera.global_position = Vector3(0.0, 16.0, 16.0)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	var local := LocalPlayer.new()
	tree.root.add_child(local)
	local.camera = camera
	Input.action_press("move_up")
	var forward := local.read_move_dir()
	Input.action_release("move_up")
	check_near(forward.x, 0.0, 0.01, "W sem deriva lateral")
	check_near(forward.y, -1.0, 0.01, "W vai para o fundo da tela (-Z do mundo)")
	Input.action_press("move_right")
	var right := local.read_move_dir()
	Input.action_release("move_right")
	check_near(right.x, 1.0, 0.01, "D vai para a direita da tela (+X)")
	local.free()
	camera.free()


func test_camera_rotation_rotates_the_move_direction() -> void:
	var camera := Camera3D.new()
	tree.root.add_child(camera)
	camera.global_position = Vector3(-16.0, 16.0, 0.0)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	var local := LocalPlayer.new()
	tree.root.add_child(local)
	local.camera = camera
	Input.action_press("move_up")
	var dir := local.read_move_dir()
	Input.action_release("move_up")
	check_near(dir.x, 1.0, 0.01, "câmera a oeste: W aponta para +X")
	local.free()
	camera.free()


func test_remote_players_create_views_for_others_only() -> void:
	var remote := RemotePlayers.new()
	tree.root.add_child(remote)
	remote.setup("p1")
	remote.on_state({"clock": 1.0, "others": [
		{"id": "p1", "pos": Vector3.ZERO, "yaw": 0.0},
		{"id": "p2", "pos": Vector3(2.0, 0.0, 0.0), "yaw": 0.0},
	]})
	remote.on_state({"clock": 1.1, "others": [{"id": "p2", "pos": Vector3(2.5, 0.0, 0.0), "yaw": 0.0}]})
	for i in 5:
		remote._process(1.0 / 15.0)
	check_eq(remote.view_of("p1"), null, "o próprio jogador não vira aliado")
	check_eq(remote.view_of("p2") != null, true, "aliado ganha uma view")
	remote.on_state({"clock": 1.2, "others": []})
	check_eq(remote.view_of("p2"), null, "aliado que sai da sala some")
	remote.free()
