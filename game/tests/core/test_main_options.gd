extends TestCase
## Argumentos de linha de comando dos modos servidor, cliente e solo.

const MainScript := preload("res://main.gd")


func test_default_mode_is_solo() -> void:
	var opts: Dictionary = MainScript.parse_options(PackedStringArray([]))
	check_eq(opts["mode"], "solo", "sem argumento, modo solo")
	check_eq(opts["port"], GameConst.DEFAULT_PORT, "porta padrão")


func test_client_options_with_impairment() -> void:
	var opts: Dictionary = MainScript.parse_options(PackedStringArray(["--client", "--host=10.0.0.2", "--lag=100", "--loss=0.02"]))
	check_eq(opts["mode"], "client", "modo cliente")
	check_eq(opts["host"], "10.0.0.2", "host")
	check_near(float(opts["lag"]), 100.0, 0.0001, "lag em ms")
	check_near(float(opts["loss"]), 0.02, 0.0001, "perda")


func test_server_mode_flag() -> void:
	var opts: Dictionary = MainScript.parse_options(PackedStringArray(["--server", "--port=24681"]))
	check_eq(opts["mode"], "server", "modo servidor")
	check_eq(opts["port"], 24681, "porta do servidor")
