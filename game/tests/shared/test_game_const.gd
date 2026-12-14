extends TestCase


func test_damage_formula_matches_doc_example() -> void:
	check_eq(GameConst.damage(50.0, 2.0, 25.0), 80, "poder 50, coef 2, defesa 25")


func test_negative_defense_is_clamped_to_zero() -> void:
	check_eq(GameConst.damage(50.0, 1.0, -30.0), 50, "defesa negativa vira zero")


func test_echo_buffer_covers_four_seconds() -> void:
	check_near(GameConst.ECHO_BUFFER_STEPS * GameConst.SIM_DT, GameConst.ECHO_SECONDS, 0.001, "buffer de eco")
