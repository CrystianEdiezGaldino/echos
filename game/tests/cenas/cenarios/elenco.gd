extends CenaCenario
## Mostruário do elenco sem alterar as missões ou os encontros da campanha.

func build(cena: CenaTeste) -> void:
	var sala := cena._presenter
	var origem := GameConst.IARA_POS
	sala.add_npc("Nilo", origem + Vector3.LEFT * 1.55, 1.82, 8.0)
	sala.add_npc("Tain", origem + Vector3.RIGHT * 1.55, 1.94, -5.0)
	sala.add_npc("Salvia", origem + Vector3.RIGHT * 3.1, 1.84, -8.0)
	var camera := Camera3D.new()
	cena.add_child(camera)
	var centro := origem + Vector3(0.775, 0.97, 0)
	camera.fov = 60.0
	camera.global_position = centro + Vector3(0, 0.32, 3.25)
	camera.look_at(centro)
	camera.make_current()
	cena._hud.hide()
	for id in ["Iara", "Nilo", "Tain", "Salvia"]:
		var actor := sala.get_node(id) as Node3D
		var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var skeleton := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		assert(player.current_animation == "Idle" and skeleton.get_bone_count() == 65)
		assert(absf(actor.position.y) < 0.01 and actor.scale.y < 2.2)
		var head := skeleton.find_bone("mixamorig_Head")
		var before := skeleton.get_bone_pose_rotation(head)
		player.advance(player.current_animation_length * 0.25)
		assert(not before.is_equal_approx(skeleton.get_bone_pose_rotation(head)))
		print("[elenco] ", id, " ", player.current_animation, " escala ", actor.scale.y)
