extends Node3D
## Demonstração da câmera: cápsula de 1,75 m andando com WASD (relativo à tela) e quatro zonas.
## Argumentos (depois de --): --mode=top|stroll|scene|fixed --capture=<arquivo.png>
## Sem argumentos: andar livre. Zonas: stroll (-14,0), scene (+14,0), fixed (0,-14). R = alerta de combate.

const WALK_SPEED := 5.5
const ROOM_YAW_DEG := 35.0
const ZONE_SPOTS := {"stroll": Vector3(-14, 0, 0), "scene": Vector3(14, 0, 0), "fixed": Vector3(0, 0, -14)}

var rig: CameraRig
var avatar: CharacterBody3D
var label: Label
var capture_path := ""
var capture_mode := ""
var elapsed := 0.0
var combat := false


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="):
			capture_mode = arg.substr(7)
		elif arg.begins_with("--capture="):
			capture_path = arg.substr(10)
	_build_world()
	_build_avatar()
	_build_zones()
	_build_rig()
	_build_hud()
	if capture_mode != "" and capture_mode != "top":
		avatar.position = ZONE_SPOTS[capture_mode] + Vector3(0, 0.05, 0)
	elif capture_mode == "top":
		avatar.position = Vector3(0, 0.05, 6)


func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#b9c7c9")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#d9d3c0")
	e.ambient_light_energy = 0.6
	env.environment = e
	add_child(env)
	var floor_body := StaticBody3D.new()
	add_child(floor_body)
	_box(floor_body, Vector3(0, -0.25, 0), Vector3(60, 0.5, 60), Color("#7d8a66"), true)
	for i in 8:  # pilares e muros para dar escala
		var p := Vector3(-20 + i * 5.5, 1.5, 10 if i % 2 == 0 else -9)
		_box(self, p, Vector3(1.4, 3.0, 1.4), Color("#b8a58a"), false)
	_box(self, Vector3(0, 1.0, -20), Vector3(40, 2.0, 1.0), Color("#a89a82"), false)
	_build_canopy()


func _build_canopy() -> void:
	# Telhado sobre o caminho do centro: grupo camera_occluder, dissolve entre câmera e avatar.
	var roof := _box(self, Vector3(0, 3.6, 3), Vector3(6, 0.3, 5), Color("#8c4f3a"), false)
	roof.add_to_group(CameraOcclusion.GROUP)
	for sx in [-2.7, 2.7]:
		_box(self, Vector3(sx, 1.7, 3), Vector3(0.3, 3.4, 0.3), Color("#6e5b44"), false)


func _box(parent: Node, pos: Vector3, size: Vector3, color: Color, collide: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = pos
		parent.add_child(cs)
	return m


func _build_avatar() -> void:
	avatar = CharacterBody3D.new()
	avatar.position = Vector3(0, 0.05, 6)
	add_child(avatar)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.height = GameConst.PLAYER_HEIGHT
	cap.radius = 0.35
	cs.shape = cap
	cs.position = Vector3(0, GameConst.PLAYER_HEIGHT * 0.5, 0)
	avatar.add_child(cs)
	var mesh := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.height = GameConst.PLAYER_HEIGHT
	cm.radius = 0.35
	mesh.mesh = cm
	mesh.position = cs.position
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#e8943a")
	mesh.material_override = mat
	avatar.add_child(mesh)


func _build_zones() -> void:
	_zone("stroll", ZONE_SPOTS["stroll"], Color("#5aa0c8"))
	var scene_zone := _zone("scene", ZONE_SPOTS["scene"], Color("#c85a8a"))
	scene_zone.override_yaw = true
	scene_zone.yaw_deg = 60.0
	var fixed_zone := _zone("fixed", ZONE_SPOTS["fixed"], Color("#c8b45a"))
	var ref := Camera3D.new()
	ref.fov = 40.0
	ref.position = Vector3(0, 12.0, 14.0)
	ref.rotation_degrees = Vector3(-23, 0, 0)
	ref.name = "QuadroFixo"
	add_child(ref)
	fixed_zone.reference_camera = fixed_zone.get_path_to(ref)


func _zone(mode: String, pos: Vector3, color: Color) -> CameraZone:
	var z := CameraZone.new()
	z.mode = mode
	z.position = pos + Vector3(0, 1.5, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(7, 3, 7)
	cs.shape = bs
	z.add_child(cs)
	add_child(z)
	var marker := _box(self, pos + Vector3(0, 0.02, 0), Vector3(7, 0.04, 7), color, false)
	marker.name = "Marca_" + mode
	return z


func _build_rig() -> void:
	rig = CameraRig.new()
	add_child(rig)
	rig.set_room_yaw(ROOM_YAW_DEG)
	rig.set_target(avatar)
	rig.aspect = float(get_viewport().get_visible_rect().size.x) / maxf(1.0, float(get_viewport().get_visible_rect().size.y))


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(16, 12)
	label.add_theme_font_size_override("font_size", 22)
	layer.add_child(label)


func _physics_process(_delta: float) -> void:
	var raw := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var dir := rig.screen_relative_direction(raw.limit_length(1.0))
	avatar.velocity = Vector3(dir.x * WALK_SPEED, -2.0, dir.z * WALK_SPEED)
	avatar.move_and_slide()


func _process(delta: float) -> void:
	elapsed += delta
	if Input.is_physical_key_pressed(KEY_R) != combat:
		combat = Input.is_physical_key_pressed(KEY_R)
		var bus := get_node_or_null("/root/EventBus")
		if bus != null:
			bus.emit_signal("combat_alert", combat)
	label.text = "modo: %s   combate: %s   (WASD anda, segure R = alerta)" % [rig.current_mode, str(rig.is_combat_locked())]
	if capture_path != "" and elapsed > 4.0:
		_capture()


func _capture() -> void:
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(capture_path)
	print("captura %s %dx%d err=%d modo=%s" % [capture_path, img.get_width(), img.get_height(), err, rig.current_mode])
	get_tree().quit()
