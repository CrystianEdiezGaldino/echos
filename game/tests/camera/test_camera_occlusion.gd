extends TestCase
## Dissolução de objetos do grupo camera_occluder.

var made: Array[Node] = []


func after_each() -> void:
	for n in made:
		if is_instance_valid(n):
			n.free()
	made.clear()


func _box(pos: Vector3, size: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.add_to_group(CameraOcclusion.GROUP)
	tree.root.add_child(m)
	m.global_position = pos
	made.append(m)
	return m


func test_segment_hits_aabb() -> void:
	var box := AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	check(CameraOcclusion.segment_hits_aabb(Vector3(0, 0, 10), Vector3(0, 0, -10), box), "atravessa")
	check(not CameraOcclusion.segment_hits_aabb(Vector3(5, 0, 10), Vector3(5, 0, -10), box), "ao lado")
	check(not CameraOcclusion.segment_hits_aabb(Vector3(0, 0, 10), Vector3(0, 0, 3), box), "termina antes")
	check(CameraOcclusion.segment_hits_aabb(Vector3(0, 0, 10), Vector3(0, 0, 0), box), "termina dentro")


func test_blocker_dissolves_and_restores() -> void:
	var roof := _box(Vector3(0, 6, 5), Vector3(4, 0.3, 4))  # entre câmera alta (0,12,10) e peito (0,1.2,0)
	var occ := CameraOcclusion.new()
	var pts: Array[Vector3] = [Vector3(0, 1.2, 0)]
	var cam := Vector3(0, 12, 10)
	for i in 30:
		occ.update([roof], cam, pts, 1.0 / 60.0)
	check(roof.transparency > 0.8, "dissolveu (%.2f)" % roof.transparency)
	var far_cam := Vector3(30, 12, 10)  # sem linha de visada bloqueada
	for i in 30:
		occ.update([roof], far_cam, pts, 1.0 / 60.0)
	check_near(roof.transparency, 0.0, 0.0001, "restaurou")


func test_non_blocking_stays_opaque() -> void:
	var wall := _box(Vector3(20, 2, 0), Vector3(1, 4, 1))
	var occ := CameraOcclusion.new()
	var pts: Array[Vector3] = [Vector3(0, 1.2, 0)]
	for i in 30:
		occ.update([wall], Vector3(0, 12, 10), pts, 1.0 / 60.0)
	check_near(wall.transparency, 0.0, 0.0001, "intocado")


func test_rig_dissolves_between_camera_and_player() -> void:
	var player := Node3D.new()
	tree.root.add_child(player)
	made.append(player)
	var rig := CameraRig.new()
	rig.auto_process = false
	tree.root.add_child(rig)
	made.append(rig)
	rig.set_target(player)
	rig.step(0.016)
	var cam_pos := rig.output_transform.origin
	var mid := (cam_pos + Vector3(0, 1.2, 0)) * 0.5
	var canopy := _box(mid, Vector3(3, 1, 3))
	for i in 40:
		rig.step(1.0 / 60.0)
	check(canopy.transparency > 0.8, "copa entre câmera e jogador dissolvida (%.2f)" % canopy.transparency)
