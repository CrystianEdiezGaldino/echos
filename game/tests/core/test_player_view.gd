extends TestCase
## Ari no PlayerView: altura de 1,75 m, troca de clipe pela velocidade e Hips travado no plano.


func test_model_is_scaled_to_reference_height() -> void:
	var view := PlayerView.new()
	tree.root.add_child(view)
	check_near(view.model_height(), GameConst.PLAYER_HEIGHT, 0.01, "altura de referência")
	view.free()


func test_clip_follows_real_speed() -> void:
	var view := PlayerView.new()
	tree.root.add_child(view)
	view.set_pose(Vector3.ZERO, 0.0, GameConst.MOVE_SPEED)
	check_eq(view.current_clip, "Run", "5,5 m/s toca Run")
	view.set_pose(Vector3.ZERO, 0.0, 2.0)
	check_eq(view.current_clip, "Walk", "2 m/s toca Walk")
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "Idle", "parado toca Idle")
	view.free()


func test_root_bone_stays_in_place_while_clip_plays() -> void:
	var view := PlayerView.new()
	tree.root.add_child(view)
	var skeleton: Skeleton3D = view.find_children("*", "Skeleton3D", true, false)[0]
	var hips := skeleton.find_bone("mixamorig_Hips")
	var rest := skeleton.get_bone_rest(hips).origin
	view.set_pose(Vector3.ZERO, 0.0, GameConst.MOVE_SPEED)
	for i in 20:
		view._process(1.0 / 30.0)
	var pose := skeleton.get_bone_pose_position(hips)
	check_near(pose.x, rest.x, 0.0001, "Hips sem deslocamento em x")
	check_near(pose.z, rest.z, 0.0001, "Hips sem deslocamento em z")
	view.free()
