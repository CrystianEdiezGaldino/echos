extends TestCase
## Cenários de chefe na cena de teste: carregam, herdam de CenaCenario, apontam para arenas que existem,
## e o helper ChefeDemo desenha a área de cada forma de aviso.

const CENARIOS := {
	"chefe_cervo": "res://tests/cenas/cenarios/chefe_cervo.gd",
	"chefe_garca": "res://tests/cenas/cenarios/chefe_garca.gd",
	"chefe_guardiao": "res://tests/cenas/cenarios/chefe_guardiao.gd",
}
const ARENAS := [
	"res://world/arenas/cervo_da_mare.tscn",
	"res://world/arenas/garca_de_cinza.tscn",
	"res://world/arenas/guardiao_eclipse.tscn",
]


func test_each_boss_scenario_loads_as_a_cena_cenario() -> void:
	for nome in CENARIOS:
		var script := load(CENARIOS[nome]) as GDScript
		check(script != null, "%s carrega" % nome)
		if script == null:
			continue
		var instance = script.new()
		check(instance is CenaCenario, "%s herda CenaCenario" % nome)


func test_each_boss_arena_exists() -> void:
	for path in ARENAS:
		check(ResourceLoader.exists(path), "arena existe: %s" % path)


func test_area_mesh_draws_ring_cone_and_rect() -> void:
	var ring := ChefeDemo.area_mesh({"shape": "ring", "center": Vector3.ZERO,
		"inner_radius": 2.5, "outer_radius": 9.0, "growing": true})
	var cone := ChefeDemo.area_mesh({"shape": "cone", "origin": Vector3.ZERO,
		"dir": Vector3(0, 0, 1), "radius": 5.0, "angle_deg": 90.0})
	var rect := ChefeDemo.area_mesh({"shape": "rect", "origin": Vector3.ZERO,
		"dir": Vector3(0, 0, 1), "length": 8.0, "width": 2.0})
	check(ring != null and ring.mesh.get_surface_count() == 1, "anel desenhado")
	check(cone != null and cone.mesh.get_surface_count() == 1, "leque desenhado")
	check(rect != null and rect.mesh.get_surface_count() == 1, "faixa desenhada")
	if rect != null:
		var aabb := rect.mesh.get_aabb()
		check_near(aabb.size.z, 8.0, 0.001, "faixa tem 8 m de comprimento no sentido do avanço")
		check_near(aabb.size.x, 2.0, 0.001, "faixa tem 2 m de largura")
	if cone != null:
		var aabb := cone.mesh.get_aabb()
		check_near(aabb.size.z, 5.0, 0.001, "leque alcança o raio")
	for node in [ring, cone, rect]:
		if node != null:
			node.free()


func test_unknown_area_shape_returns_null() -> void:
	check(ChefeDemo.area_mesh({"shape": "estrela"}) == null, "forma desconhecida não desenha")
