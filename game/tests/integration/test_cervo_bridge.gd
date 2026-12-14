extends TestCase
## Regra da travessia da ponte (sem rede): eco do outro lado conta; personagem sozinho não conta;
## dois personagens do outro lado contam como parceiro. A ponte deixa só a faixa central livre.


func test_echo_beyond_the_line_crosses() -> void:
	var echo := Vector3(0.0, 0.0, GameConst.CERVO_BRIDGE_FAR_Z + 1.0)
	check_eq(CervoBridge.method([], [echo]), CervoBridge.METHOD_ECHO, "eco do outro lado atravessa sozinho")


func test_echo_short_of_the_line_does_not_cross() -> void:
	var echo := Vector3(0.0, 0.0, GameConst.CERVO_BRIDGE_FAR_Z - 1.0)
	check_eq(CervoBridge.method([], [echo]), "", "eco antes da linha não conta")


func test_one_person_alone_beyond_the_line_does_not_cross() -> void:
	var person := Vector3(0.0, 0.0, GameConst.CERVO_BRIDGE_FAR_Z + 2.0)
	check_eq(CervoBridge.method([person], []), "", "um personagem sozinho não cruza")


func test_two_people_beyond_the_line_cross_as_partners() -> void:
	var a := Vector3(-1.0, 0.0, GameConst.CERVO_BRIDGE_FAR_Z + 1.0)
	var b := Vector3(1.0, 0.0, GameConst.CERVO_BRIDGE_FAR_Z + 3.0)
	check_eq(CervoBridge.method([a, b], []), CervoBridge.METHOD_PARTNER, "dois do outro lado contam como parceiro")


func test_water_keeps_only_the_bridge_lane_open() -> void:
	var water := CervoBridge.water_obstacles()
	check_eq(water.size(), 2, "dois trechos de água")
	for box in water:
		check(not box.has_point(Vector2(0.0, 12.0)), "o centro da ponte fica livre")
		check(box.position.y <= GameConst.CERVO_BOUNDS.position.y + 0.001, "a água começa na entrada da ponte")
		check(box.end.y >= GameConst.CERVO_BRIDGE_FAR_Z - 0.001, "a água vai até a linha de chegada")
