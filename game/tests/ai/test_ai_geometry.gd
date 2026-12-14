extends TestCase


func test_rect_limits_3x12() -> void:
	var area := AiGeometry.rect(Vector3.ZERO, Vector3.FORWARD, 12.0, 3.0)  # -Z
	check(AiGeometry.contains(area, Vector3(0, 0, -12.0)), "fim da faixa dentro")
	check(not AiGeometry.contains(area, Vector3(0, 0, -12.2)), "além do fim fora")
	check(not AiGeometry.contains(area, Vector3(0, 0, 0.3)), "atrás da origem fora")
	check(AiGeometry.contains(area, Vector3(1.5, 0, -6.0)), "borda lateral dentro")
	check(not AiGeometry.contains(area, Vector3(1.6, 0, -6.0)), "além da borda fora")
	check(AiGeometry.contains(area, Vector3(-1.4, 5.0, -3.0)), "Y é ignorado")


func test_rect_rotated() -> void:
	var area := AiGeometry.rect(Vector3(2, 0, 2), Vector3(1, 0, 1), 10.0, 2.0)
	check(AiGeometry.contains(area, Vector3(2, 0, 2) + Vector3(1, 0, 1).normalized() * 9.0), "eixo diagonal")
	check(not AiGeometry.contains(area, Vector3(2, 0, 2) + Vector3(1, 0, -1).normalized() * 2.0), "perpendicular fora")


func test_cone_90_degrees() -> void:
	var area := AiGeometry.cone(Vector3.ZERO, Vector3(1, 0, 0), 5.0, 90.0)
	check(AiGeometry.contains(area, Vector3(3, 0, 0)), "eixo")
	check(AiGeometry.contains(area, Vector3(3, 0, 2.9)), "dentro dos 45 graus")
	check(not AiGeometry.contains(area, Vector3(3, 0, 3.2)), "fora dos 45 graus")
	check(not AiGeometry.contains(area, Vector3(-1, 0, 0)), "atrás")
	check(not AiGeometry.contains(area, Vector3(5.2, 0, 0)), "além do raio")
	check(AiGeometry.contains(area, Vector3.ZERO), "ápice")


func test_ring_has_safe_center() -> void:
	var area := AiGeometry.ring(Vector3(5, 0, 5), 3.0, 10.0, true)
	check(not AiGeometry.contains(area, Vector3(5, 0, 5)), "centro seguro")
	check(not AiGeometry.contains(area, Vector3(6, 0, 6)), "dentro do raio interno")
	check(AiGeometry.contains(area, Vector3(5, 0, 5 + 6)), "na faixa do anel")
	check(not AiGeometry.contains(area, Vector3(5, 0, 5 + 10.5)), "fora do anel")
	check_eq(area["shape"], "ring", "forma")


func test_exit_distance() -> void:
	var strip := AiGeometry.rect(Vector3.ZERO, Vector3.FORWARD, 12.0, 3.0)
	var d := AiGeometry.exit_distance(Vector3(0, 0, -6), [strip], 10.0)
	check(d > 0.0 and d <= 1.76, "sai pelo lado em ~1,5 m (obtido %.2f)" % d)
	check_eq(AiGeometry.exit_distance(Vector3(9, 0, 9), [strip], 10.0), 0.0, "já fora")
	var huge := AiGeometry.ring(Vector3.ZERO, 0.0, 100.0)
	check_eq(AiGeometry.exit_distance(Vector3.ZERO, [huge], 5.0), INF, "sem saída")


func test_nearest_alive_ignores_dead() -> void:
	var ts := [
		AiTestUtil.target("a", Vector3(1, 0, 0), false),
		AiTestUtil.target("b", Vector3(5, 0, 0)),
	]
	check_eq(AiGeometry.nearest_alive(ts, Vector3.ZERO)["id"], "b", "vivo mais próximo")
	check(AiGeometry.nearest_alive([AiTestUtil.target("x", Vector3.ZERO, false)], Vector3.ZERO).is_empty(), "nenhum")
