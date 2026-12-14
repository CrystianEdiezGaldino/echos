extends TestCase
## Avisos da onda de treino (dados reais, com o centro e a direção que o TrainingSystem usa) chegam ao
## cliente na forma que RenderAreaMapper lê: anel com inner/outer, cone com radius/angle_deg, faixa com
## origin/dir/length/width. Sem isso, o aviso vira uma faixa cinza sem forma.

const WAVE_STEP := 0.05
const WAVE_SECONDS := 6.5   # a faixa entra em 5 s e o aviso dura 1,2 s


## Roda a primeira onda do treino e devolve os avisos danger_warning que o servidor emitiu.
func _wave_warnings() -> Array[Dictionary]:
	var world := CombatWorld.new()
	world.wave.load_default(GameConst.TRAINING_WAVE_CENTER, Vector3.RIGHT)
	world.wave.start()
	var warnings: Array[Dictionary] = []
	var steps := int(round(WAVE_SECONDS / WAVE_STEP))
	for i in steps:
		world.step(WAVE_STEP)
		for e in world.drain_events():
			if str(e["type"]) == "danger_warning":
				warnings.append(e)
	return warnings


func _area_by_shape(warnings: Array[Dictionary], shape: String) -> Dictionary:
	for w in warnings:
		var area: Dictionary = w["area"]
		if str(area.get("shape", "")) == shape:
			return area
	return {}


func test_wave_emits_one_warning_per_shape() -> void:
	var warnings := _wave_warnings()
	check_eq(warnings.size(), 3, "círculo, cone e linha da onda padrão")
	check(not _area_by_shape(warnings, "ring").is_empty(), "um aviso em anel")
	check(not _area_by_shape(warnings, "cone").is_empty(), "um aviso em cone")
	check(not _area_by_shape(warnings, "rect").is_empty(), "um aviso em faixa")


func test_every_wave_warning_is_accepted_by_the_area_mapper() -> void:
	for w in _wave_warnings():
		var area: Dictionary = w["area"]
		var map := RenderAreaMapper.build(area)
		check(not map.is_empty(), "o mapeador aceita a forma %s da onda" % str(area.get("shape", "")))


func test_wave_ring_maps_to_a_full_disc_of_the_wave_radius() -> void:
	var ring := _area_by_shape(_wave_warnings(), "ring")
	var map := RenderAreaMapper.build(ring)
	check(not map.is_empty(), "anel da onda mapeado")
	check_eq(str(map.get("shape", "")), RenderAreaMapper.SHAPE_RING, "forma anel")
	check_near(float(map.get("inner_radius", -1.0)), 0.0, 0.001, "anel cheio: raio interno zero")
	check_near(float(map.get("outer_radius", -1.0)), 3.0, 0.001, "raio externo é o da onda (3 m)")
	check(GameConst.TRAINING_WAVE_CENTER.is_equal_approx(ring["center"] as Vector3), "anel no centro da onda")


func test_wave_cone_maps_with_its_range_and_opening() -> void:
	var cone := _area_by_shape(_wave_warnings(), "cone")
	var map := RenderAreaMapper.build(cone)
	check(not map.is_empty(), "cone da onda mapeado")
	check_eq(str(map.get("shape", "")), RenderAreaMapper.SHAPE_CONE, "forma cone")
	check_near(float(map.get("radius", -1.0)), 6.0, 0.001, "alcance de 6 m")
	check_near(float(map.get("half_angle", -1.0)), deg_to_rad(45.0), 0.001, "abertura de 90 graus")
