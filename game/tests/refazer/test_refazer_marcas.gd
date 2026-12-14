extends TestCase
## Melhor marca do refazer: user:// com chave única por sala; só melhora, nunca piora.

var _path := ""


func before_each() -> void:
	var base := OS.get_environment("ECHO_TEST_DIR")
	if not base.is_absolute_path():
		base = "user://"
	else:
		DirAccess.make_dir_recursive_absolute(base)
	_path = base.path_join("test_refazer_marcas_%d.cfg" % Time.get_ticks_usec())


func after_each() -> void:
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)


func test_sem_marca_devolve_nenhuma() -> void:
	check_eq(RefazerMarcas.new(_path).best("treino"), RefazerMarcas.NONE, "começa sem marca")


func test_primeira_marca_grava_e_piora_nao_grava() -> void:
	var m := RefazerMarcas.new(_path)
	check(m.record("treino", 3), "primeira marca grava")
	check(not m.record("treino", 4), "pior não grava")
	check_eq(m.best("treino"), 3, "continua a melhor")


func test_marca_melhor_substitui() -> void:
	var m := RefazerMarcas.new(_path)
	m.record("treino", 3)
	check(m.record("treino", 2), "menos passos grava")
	check_eq(m.best("treino"), 2, "nova melhor")


func test_chave_por_sala_nao_mistura() -> void:
	var m := RefazerMarcas.new(_path)
	m.record("treino", 2)
	m.record("outra", 5)
	check_eq(m.best("treino"), 2, "treino intacto")
	check_eq(m.best("outra"), 5, "outra sala separada")


func test_marca_persiste_entre_instancias() -> void:
	RefazerMarcas.new(_path).record("treino", 2)
	check_eq(RefazerMarcas.new(_path).best("treino"), 2, "outra instância lê a mesma marca")
