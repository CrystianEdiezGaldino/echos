extends TestCase
## AudioDirector.play_sfx: efeito do catálogo tocado pelo nome, sem passar pelo EventBus.

var bus: Node
var settings: Node
var director: Node


func before_each() -> void:
	bus = load("res://shared/event_bus.gd").new()
	settings = load("res://client/settings/settings.gd").new()
	director = load("res://client/audio/audio_director.gd").new()
	director.audio_enabled = false
	director.clock_override = 100.0
	director.setup(bus, settings)


func after_each() -> void:
	director.shutdown()
	director.free()
	bus.free()
	settings.free()


func _last_entry() -> Dictionary:
	return director.cue_log[director.cue_log.size() - 1]


func test_play_sfx_toca_efeito_do_catalogo_pelo_nome() -> void:
	director.play_sfx("eco-ativar")
	check_eq(director.cue_log.size(), 1, "um efeito registrado")
	check_eq(_last_entry()["cue"], "eco-ativar", "nome do efeito")


func test_play_sfx_sorteia_variacao_valida_do_catalogo() -> void:
	var count := AudioLibrary.sfx_count("dano-recebido")
	for i in 12:
		director.play_sfx("dano-recebido")
	for entry in director.cue_log:
		var variant: int = entry["variant"]
		check(variant >= 0 and variant < count, "variação %d dentro das %d do catálogo" % [variant, count])


func test_play_sfx_nao_repete_a_variacao_anterior() -> void:
	director.play_sfx("clique")
	director.play_sfx("clique")
	check(_last_entry()["variant"] != director.cue_log[0]["variant"], "variação seguida não repete")


func test_play_sfx_com_nome_desconhecido_nao_toca_nem_quebra() -> void:
	director.play_sfx("efeito-que-nao-existe")
	check_eq(director.cue_log.size(), 0, "nada registrado para nome desconhecido")


func test_play_sfx_aceita_posicao_e_guarda_no_registro() -> void:
	var onde := Vector3(3.0, 0.0, -2.0)
	director.play_sfx("tempo-pulso", onde)
	check_eq(_last_entry()["posicao"], onde, "posição guardada para a espacialização")


func test_play_sfx_sem_posicao_registra_infinito() -> void:
	director.play_sfx("tempo-pulso")
	check_eq(_last_entry()["posicao"], Vector3.INF, "sem posição usa Vector3.INF")
