extends TestCase
## Matemática da câmera: fração de tela do avatar (1,75 m), direção relativa à tela, margem segura.

const SCREEN_H := 1080.0


func _fraction(mode: String) -> float:
	var pose := CameraMath.param_pose(mode, Vector3.ZERO, 0.0)
	return CameraMath.avatar_screen_fraction(pose["transform"], pose["fov"], Vector3.ZERO, GameConst.PLAYER_HEIGHT)


func test_top_fraction_in_range() -> void:
	var f := _fraction("top")
	var r: Vector2 = CameraMath.FRACTION_RANGES["top"]
	check(f >= r.x and f <= r.y, "top fração %.4f (%.0f px em 1080p) fora de %s" % [f, f * SCREEN_H, str(r)])
	print("  [medida] top    %.2f%% = %.0f px de 1080" % [f * 100.0, f * SCREEN_H])


func test_stroll_fraction_in_range() -> void:
	var f := _fraction("stroll")
	var r: Vector2 = CameraMath.FRACTION_RANGES["stroll"]
	check(f >= r.x and f <= r.y, "stroll fração %.4f fora de %s" % [f, str(r)])
	print("  [medida] stroll %.2f%% = %.0f px de 1080" % [f * 100.0, f * SCREEN_H])


func test_scene_fraction_in_range() -> void:
	var f := _fraction("scene")
	var r: Vector2 = CameraMath.FRACTION_RANGES["scene"]
	check(f >= r.x and f <= r.y, "scene fração %.4f fora de %s" % [f, str(r)])
	print("  [medida] scene  %.2f%% = %.0f px de 1080" % [f * 100.0, f * SCREEN_H])


func test_documented_distances_miss_ranges() -> void:
	# Registro: com 16 m o avatar fica abaixo de 9%; com 5-7 m passa de 25% — por isso o ajuste.
	var top16 := CameraMath.param_pose("top", Vector3.ZERO, 0.0, -1.0, 16.0)
	var f16 := CameraMath.avatar_screen_fraction(top16["transform"], top16["fov"], Vector3.ZERO, GameConst.PLAYER_HEIGHT)
	check(f16 < 0.09, "top a 16 m esperado < 9%%, obtido %.4f" % f16)
	var sc6 := CameraMath.param_pose("scene", Vector3.ZERO, 0.0, -1.0, 6.0)
	var f6 := CameraMath.avatar_screen_fraction(sc6["transform"], sc6["fov"], Vector3.ZERO, GameConst.PLAYER_HEIGHT)
	check(f6 > 0.25, "scene a 6 m esperado > 25%%, obtido %.4f" % f6)


func test_pose_pitch_and_distance() -> void:
	var pose := CameraMath.param_pose("top", Vector3.ZERO, 0.0)
	var xf: Transform3D = pose["transform"]
	var fwd := -xf.basis.z
	check_near(rad_to_deg(asin(-fwd.y)), 55.0, 0.01, "inclinação")
	var aim := Vector3(0, 0.9, 0)
	check_near(xf.origin.distance_to(aim), 14.5, 0.001, "distância")
	check(xf.origin.z > 0.0, "yaw 0: câmera no lado +Z")


func test_screen_relative_yaw_zero() -> void:
	var w := CameraMath.screen_relative(Vector2(0, -1), 0.0)  # W
	check_near(w.z, -1.0, 0.0001, "W -> -Z")
	var d := CameraMath.screen_relative(Vector2(1, 0), 0.0)   # D
	check_near(d.x, 1.0, 0.0001, "D -> +X")


func test_screen_relative_follows_yaw() -> void:
	var yaw := deg_to_rad(90.0)
	var w := CameraMath.screen_relative(Vector2(0, -1), yaw)
	check_near(w.x, -1.0, 0.0001, "W com yaw 90 -> -X")
	# A câmera de pose gerada com esse yaw olha na mesma direção que o W do helper.
	var pose := CameraMath.param_pose("top", Vector3.ZERO, yaw)
	var fwd: Vector3 = -(pose["transform"] as Transform3D).basis.z
	var flat := Vector3(fwd.x, 0, fwd.z).normalized()
	check(flat.distance_to(w) < 0.0001, "frente da câmera == W")
	check_near(CameraMath.yaw_of_transform(pose["transform"]), yaw, 0.0001, "yaw_of_transform")


func test_screen_relative_keeps_magnitude() -> void:
	var v := CameraMath.screen_relative(Vector2(0.3, 0.4), 0.7)
	check_near(v.length(), 0.5, 0.0001, "magnitude")
	check_near(v.y, 0.0, 0.0001, "horizontal")


func test_ease_endpoints() -> void:
	check_near(CameraMath.ease_in_out(0.0), 0.0, 0.0001, "e0")
	check_near(CameraMath.ease_in_out(1.0), 1.0, 0.0001, "e1")
	check_near(CameraMath.ease_in_out(0.5), 0.5, 0.0001, "e.5")
	check(CameraMath.ease_in_out(0.1) < 0.1, "começa suave")


func test_safe_margin_shift() -> void:
	var cam := Transform3D(Basis(), Vector3(0, 2, 10))  # olhando -Z
	var inside := Vector3(0, 2, 0)
	check_eq(CameraMath.safe_margin_shift(cam, 40.0, 1.7778, inside), Vector3.ZERO, "dentro não move")
	var outside := Vector3(12, 2, 0)
	var shift := CameraMath.safe_margin_shift(cam, 40.0, 1.7778, outside)
	check(shift.x > 0.0, "desloca para o lado do avatar")
	var moved := cam
	moved.origin += shift
	var n := CameraMath.project_ndc(moved, 40.0, 1.7778, outside)
	check_near(n.x, CameraMath.SAFE_LIMIT, 0.001, "avatar fica na margem")


func test_smooth_damp_no_overshoot_and_settles() -> void:
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var target := Vector3(10, 0, 0)
	var at_015 := 0.0
	var t := 0.0
	for i in 60:
		var r := CameraMath.smooth_damp(pos, target, vel, 0.15, 1.0 / 60.0)
		pos = r[0]
		vel = r[1]
		t += 1.0 / 60.0
		check(pos.x <= 10.0001, "sem ultrapassar")
		if i == 8:
			at_015 = pos.x
	check(at_015 > 5.0 and at_015 < 7.5, "em ~0,15 s percorreu %.2f de 10" % at_015)
	check(absf(pos.x - 10.0) < 0.05, "assenta em 1 s")
