extends TestCase
## Conversão das áreas da IA (rect, cone, ring) para a transformação do plano de efeito.

const EPS := 0.0005


func _near(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) < EPS


func _has_corner(corners: Array[Vector3], target: Vector3) -> bool:
	for c in corners:
		if _near(c, target):
			return true
	return false


func test_rect_3x12_covers_exact_corners() -> void:
	var origin := Vector3(-6.0, 0.0, -4.0)
	var map := RenderAreaMapper.build({"shape": "rect", "origin": origin, "dir": Vector3.RIGHT, "length": 12.0, "width": 3.0})
	check(not map.is_empty(), "rect válido devolve mapa")
	var corners := RenderAreaMapper.ground_corners(map["transform"])
	var lift := Vector3.UP * GameConst.RENDER_FX_LIFT
	# frente = +X, lado = Z: a faixa vai de x=-6 a x=6 e de z=-5,5 a z=-2,5
	for c in [Vector3(-6, 0, -5.5), Vector3(-6, 0, -2.5), Vector3(6, 0, -5.5), Vector3(6, 0, -2.5)]:
		check(_has_corner(corners, c + lift), "canto %s coberto" % str(c))


func test_rect_rotated_direction_keeps_extent() -> void:
	var dir := Vector3(1.0, 0.0, 1.0).normalized()
	var origin := Vector3(2.0, 0.0, 3.0)
	var map := RenderAreaMapper.build({"shape": "rect", "origin": origin, "dir": dir, "length": 12.0, "width": 3.0})
	var corners := RenderAreaMapper.ground_corners(map["transform"])
	var side := Vector3.UP.cross(dir)
	var lift := Vector3.UP * GameConst.RENDER_FX_LIFT
	check(_has_corner(corners, origin + side * 1.5 + lift), "canto traseiro (lado +)")
	check(_has_corner(corners, origin - side * 1.5 + lift), "canto traseiro (lado -)")
	check(_has_corner(corners, origin + dir * 12.0 + side * 1.5 + lift), "canto dianteiro (lado +)")
	check(_has_corner(corners, origin + dir * 12.0 - side * 1.5 + lift), "canto dianteiro (lado -)")
	check_near(map["size"].x, 3.0, EPS, "largura")
	check_near(map["size"].y, 12.0, EPS, "comprimento")


func test_rect_matches_ai_containment() -> void:
	var area := AiGeometry.rect(Vector3(1, 0, 1), Vector3(0, 0, 1), 12.0, 3.0)
	var map := RenderAreaMapper.build(area)
	for c in RenderAreaMapper.ground_corners(map["transform"]):
		var p := Vector3(c.x, 0.0, c.z)
		# os cantos do plano estão na fronteira da área de dano (dentro com a tolerância da IA)
		check(AiGeometry.contains(area, p), "canto %s na fronteira do rect da IA" % str(p))


func test_cone_plane_is_two_radii_wide_at_origin() -> void:
	var map := RenderAreaMapper.build({"shape": "cone", "origin": Vector3(4, 0, 4), "dir": Vector3(0, 0, -1),
			"radius": 5.0, "angle_deg": 70.0})
	check_eq(map["shape"], "cone", "forma")
	check_near(map["size"].x, 10.0, EPS, "diâmetro X")
	check_near(map["size"].y, 10.0, EPS, "diâmetro Z")
	check_near(map["half_angle"], deg_to_rad(35.0), EPS, "meio ângulo em rad")
	check(_near(map["transform"].origin, Vector3(4, GameConst.RENDER_FX_LIFT, 4)), "centrado na origem do golpe")
	# a frente (+Z local) aponta para -Z do mundo
	var forward: Vector3 = map["transform"].basis.z.normalized()
	check(_near(forward, Vector3(0, 0, -1)), "frente do cone segue dir")


func test_ring_plane_covers_outer_radius() -> void:
	var map := RenderAreaMapper.build({"shape": "ring", "center": Vector3(3, 0, 3), "inner_radius": 1.4, "outer_radius": 3.8})
	var corners := RenderAreaMapper.ground_corners(map["transform"])
	var lift := Vector3.UP * GameConst.RENDER_FX_LIFT
	check(_has_corner(corners, Vector3(3 - 3.8, 0, 3 - 3.8) + lift), "canto -,-")
	check(_has_corner(corners, Vector3(3 + 3.8, 0, 3 + 3.8) + lift), "canto +,+")
	check_near(map["inner_radius"], 1.4, EPS, "raio interno")
	check_near(map["outer_radius"], 3.8, EPS, "raio externo")


func test_invalid_areas_return_empty() -> void:
	check(RenderAreaMapper.build({"shape": "blob"}).is_empty(), "forma desconhecida")
	check(RenderAreaMapper.build({"shape": "rect", "origin": Vector3.ZERO, "dir": Vector3.RIGHT, "length": 0.0, "width": 3.0}).is_empty(), "rect sem comprimento")
	check(RenderAreaMapper.build({"shape": "ring", "center": Vector3.ZERO, "inner_radius": 5.0, "outer_radius": 2.0}).is_empty(), "ring invertido")
	check(RenderAreaMapper.build({"shape": "cone", "origin": Vector3.ZERO}).is_empty(), "cone incompleto")
