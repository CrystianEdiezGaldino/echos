extends TestCase
## Movimento do personagem: velocidade, diagonal, paredes, obstáculos, esquiva e estado.


func _run_steps(sim: CharacterSim, dir: Vector2, steps: int, intent: String = "") -> void:
	for i in steps:
		sim.apply_command({"seq": i + 1, "dir": dir, "aim": Vector3.ZERO, "intent": intent if i == 0 else ""})


func test_straight_line_covers_eleven_metres_in_two_seconds() -> void:
	var sim := CharacterSim.new()
	sim.position = Vector3(0.0, 0.0, -4.0)
	var start := sim.position
	_run_steps(sim, Vector2(0.0, 1.0), 60)
	check_near(sim.position.distance_to(start), 11.0, 0.05, "linha reta em 2 s")


func test_diagonal_covers_eleven_metres_in_two_seconds() -> void:
	var sim := CharacterSim.new()
	sim.position = Vector3(-4.0, 0.0, -4.0)
	var start := sim.position
	_run_steps(sim, Vector2(1.0, 1.0), 60)
	check_near(sim.position.distance_to(start), 11.0, 0.05, "diagonal em 2 s")


func test_diagonal_is_normalised_not_faster() -> void:
	var straight := CharacterSim.new()
	var diagonal := CharacterSim.new()
	_run_steps(straight, Vector2(0.0, 1.0), 30)
	_run_steps(diagonal, Vector2(1.0, 1.0), 30)
	check_near(diagonal.position.length(), straight.position.length(), 0.01, "diagonal não é mais rápida")


func test_wall_stops_capsule_at_its_radius() -> void:
	var sim := CharacterSim.new()
	_run_steps(sim, Vector2(1.0, 0.0), 90)
	check_near(sim.position.x, 12.0 - GameConst.CAPSULE_RADIUS, 0.001, "parede leste")


func test_obstacle_blocks_movement() -> void:
	var sim := CharacterSim.new()
	var block: Array[Rect2] = [Rect2(1.0, -1.0, 1.0, 2.0)]
	sim.obstacles = block
	_run_steps(sim, Vector2(1.0, 0.0), 60)
	check_near(sim.position.x, 1.0 - GameConst.CAPSULE_RADIUS, 0.001, "caixa no caminho")


func test_dodge_travels_four_metres_and_grants_iframes() -> void:
	var sim := CharacterSim.new()
	sim.position = Vector3(0.0, 0.0, -4.0)
	var start := sim.position
	sim.apply_command({"seq": 1, "dir": Vector2(0.0, 1.0), "aim": Vector3.ZERO, "intent": "dodge"})
	check_near(sim.iframes_left, GameConst.DODGE_IFRAMES - GameConst.SIM_DT, 0.001, "invulnerabilidade após o primeiro passo")
	for i in 8:
		sim.apply_command({"seq": i + 2, "dir": Vector2(0.0, 1.0), "aim": Vector3.ZERO, "intent": ""})
	check_near(sim.position.distance_to(start), GameConst.DODGE_DISTANCE, 0.05, "esquiva de 4 m")
	check_near(sim.stamina, GameConst.BASE_STAMINA - GameConst.DODGE_COST, 0.001, "custo de vigor")


func test_state_round_trip_restores_prediction_inputs() -> void:
	var sim := CharacterSim.new()
	_run_steps(sim, Vector2(0.5, 0.5), 12, "dodge")
	var state := sim.to_dict()
	var other := CharacterSim.new()
	other.load_dict(state)
	check_near(other.position.x, sim.position.x, 0.0001, "posição restaurada")
	check_near(other.dodge_time_left, sim.dodge_time_left, 0.0001, "esquiva restaurada")
	check_near(other.stamina, sim.stamina, 0.0001, "vigor restaurado")
