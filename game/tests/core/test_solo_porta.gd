extends TestCase
## Solo: porta livre do sistema, salvo --port explícito (evita cair no servidor de outra janela).

const MainScript := preload("res://main.gd")


func test_solo_without_port_flag_asks_for_a_free_port() -> void:
	var opts: Dictionary = MainScript.parse_options(PackedStringArray([]))
	check_eq(MainScript._solo_port(opts), MainScript.SOLO_FREE_PORT, "sem --port: porta livre (0)")


func test_solo_with_explicit_port_keeps_it() -> void:
	var opts: Dictionary = MainScript.parse_options(PackedStringArray(["--port=24690"]))
	check_eq(MainScript._solo_port(opts), 24690, "com --port: a porta pedida")
