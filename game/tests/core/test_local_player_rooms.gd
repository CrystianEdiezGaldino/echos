extends TestCase
## A previsão do cliente usa os mesmos limites de sala do servidor; sem isso o jogador
## fica preso na parede da sala anterior ao trocar de sala.


func test_room_bounds_match_server_for_every_room() -> void:
	check_eq(LocalPlayer.room_bounds(GameConst.TRAINING_ROOM_ID), GameConst.TRAINING_BOUNDS, "treino")
	check_eq(LocalPlayer.room_bounds(GameConst.TEMPLE_ROOM_ID), GameConst.TEMPLE_BOUNDS, "templo")
	check_eq(LocalPlayer.room_bounds(GameConst.PROOF_ROOM_ID),
		Rect2(-GameConst.PROOF_ROOM_SIZE * 0.5, GameConst.PROOF_ROOM_SIZE), "sala de prova")


func test_temple_bounds_contain_spawn_altars_and_bell() -> void:
	var bounds := LocalPlayer.room_bounds(GameConst.TEMPLE_ROOM_ID)
	var spawn: Vector3 = GameConst.TEMPLE_SPAWN
	check(bounds.has_point(Vector2(spawn.x, spawn.z)), "entrada dentro do templo")
	for pos: Vector3 in GameConst.TEMPLE_ALTAR_POS:
		check(bounds.has_point(Vector2(pos.x, pos.z)), "altar dentro do templo")
	check(bounds.has_point(Vector2(GameConst.TEMPLE_BELL_POS.x, GameConst.TEMPLE_BELL_POS.z)), "sino dentro do templo")
