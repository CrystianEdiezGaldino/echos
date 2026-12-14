class_name TestCase
extends RefCounted
## Base dos testes. Cada arquivo tests/<feature>/test_*.gd estende TestCase
## e define métodos test_*(). Rodar:
##   godot --headless --path game -s res://tests/run_tests.gd -- --filter=<feature>

var failures: Array[String] = []
var tree: SceneTree  # disponível para testes que precisam de nós


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		failures.append("%s esperado=%s obtido=%s" % [message, str(expected), str(actual)])


func check_near(actual: float, expected: float, tolerance: float, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s esperado=%.4f±%.4f obtido=%.4f" % [message, expected, tolerance, actual])
