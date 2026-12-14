extends TestCase
## Eventos do EventBus viram sons e legendas; repetições não disparam de novo.

var bus: Node
var settings: Node
var director: Node
var subtitles: Array[Dictionary] = []
var clock := 100.0


func before_each() -> void:
	bus = load("res://shared/event_bus.gd").new()
	settings = load("res://client/settings/settings.gd").new()
	director = load("res://client/audio/audio_director.gd").new()
	director.audio_enabled = false
	director.clock_override = clock
	director.setup(bus, settings)
	subtitles.clear()
	bus.subtitle.connect(func(text: String, dir: Vector3, dur: float) -> void:
		subtitles.append({"text": text, "dir": dir, "dur": dur}))


func after_each() -> void:
	director.shutdown()
	director.free()
	bus.free()
	settings.free()


func _cues() -> Array[String]:
	var out: Array[String] = []
	for entry in director.cue_log:
		out.append(entry["cue"])
	return out


func test_eco_pronto_toca_so_quando_a_carga_sobe() -> void:
	bus.echo_state_changed.emit("p1", 0, 0.0, false)
	check_eq(_cues().size(), 0, "primeira leitura só memoriza")
	bus.echo_state_changed.emit("p1", 1, 2.0, false)
	check_eq(_cues(), ["eco_pronto"] as Array[String], "carga subiu")
	bus.echo_state_changed.emit("p1", 1, 3.0, false)
	check_eq(_cues().size(), 1, "mesmo estado de novo não repete")
	bus.echo_state_changed.emit("p1", 0, 0.0, false)
	check_eq(_cues().size(), 1, "gastar carga não toca")


func test_eco_pronto_nao_repete_evento_identico_na_janela() -> void:
	bus.echo_state_changed.emit("p1", 0, 0.0, false)
	bus.echo_state_changed.emit("p1", 1, 0.0, false)
	bus.echo_state_changed.emit("p1", 0, 0.0, false)
	bus.echo_state_changed.emit("p1", 1, 0.0, false)  # mesmo (jogador, carga) na janela
	check_eq(_cues().size(), 1, "janela de dedupe")


func test_eco_usado_toca_arpejo_e_legenda() -> void:
	bus.echo_spawned.emit("eco:1", "p1", PackedVector3Array(), 0.0)
	check_eq(_cues(), ["eco_usado"] as Array[String], "arpejo invertido")
	check_eq(subtitles.size(), 1, "uma legenda")
	check_eq(subtitles[0]["text"], "Eco ativo", "texto")


func test_eco_usado_recebido_de_novo_nao_duplica() -> void:
	bus.echo_spawned.emit("eco:1", "p1", PackedVector3Array(), 0.0)
	bus.echo_spawned.emit("eco:1", "p1", PackedVector3Array(), 0.0)
	bus.echo_result.emit("p1", "confirmed")  # resultado do mesmo uso
	check_eq(_cues().size(), 1, "um som")
	check_eq(subtitles.size(), 1, "uma legenda")


func test_eco_usado_pelo_resultado_sozinho() -> void:
	bus.echo_result.emit("p1", "confirmed")
	check_eq(_cues(), ["eco_usado"] as Array[String], "toca")
	bus.echo_result.emit("p1", "no_history")
	check_eq(_cues().size(), 1, "falhas não tocam o arpejo")


func test_eco_de_aliado_sem_legenda() -> void:
	bus.local_player_ready.emit("p1", null)
	bus.echo_spawned.emit("eco:9", "p2", PackedVector3Array(), 0.0)
	check_eq(_cues().size(), 1, "som de aliado toca")
	check_eq(subtitles.size(), 0, "legenda só do jogador local")


func test_investida_do_cervo_toca_casco_e_legenda_direcional() -> void:
	var area := {"shape": "rect", "origin": Vector3(0, 0, 0), "dir": Vector3(1, 0, 0), "length": 12.0}
	bus.danger_warning.emit("cervo:1:3", "cervo_investida", area, 1.2)
	check_eq(_cues().size(), 1, "um som")
	check(String(_cues()[0]).begins_with("cervo_casco"), "casco")
	check_eq(subtitles[0]["text"], "Investida", "legenda")
	check_eq(subtitles[0]["dir"], Vector3(1, 0, 0), "direção do golpe")


func test_aviso_repetido_nao_duplica() -> void:
	bus.danger_warning.emit("cervo:1:3", "cervo_investida", {}, 1.2)
	bus.danger_warning.emit("cervo:1:3", "cervo_investida", {}, 1.2)
	check_eq(_cues().size(), 1, "mesmo id de aviso")
	bus.danger_warning.emit("cervo:1:4", "cervo_investida", {}, 1.2)
	check_eq(_cues().size(), 2, "outro aviso toca")


func test_aviso_generico_usa_alerta_e_legenda() -> void:
	bus.danger_warning.emit("sal:1", "siri_pinca", {}, 0.9)
	check_eq(_cues(), ["perigo_aviso"] as Array[String], "alerta genérico")
	check_eq(subtitles[0]["text"], "Perigo", "legenda genérica")


func test_aviso_toca_imediatamente_com_duck_de_musica() -> void:
	bus.danger_warning.emit("cervo:2:1", "cervo_chifrada", {}, 0.9)
	check(director.cue_log.size() == 1, "tocou no mesmo quadro, sem esperar compasso")
	check(director.last_duck_seconds > 0.0, "música abaixa para o aviso ficar legível")


func test_altar_confirmado_sobe_a_nota_a_cada_altar() -> void:
	bus.altar_state_changed.emit("a1", true)
	bus.altar_state_changed.emit("a2", true)
	bus.altar_state_changed.emit("a3", true)
	check_eq(director.cue_log.size(), 3, "três notas")
	check_near(director.cue_log[0]["pitch"], 1.0, 0.001, "1º altar")
	check_near(director.cue_log[1]["pitch"], 1.25, 0.001, "2º altar")
	check_near(director.cue_log[2]["pitch"], 1.5, 0.001, "3º altar")


func test_altar_ja_aceso_nao_repete() -> void:
	bus.altar_state_changed.emit("a1", true)
	bus.altar_state_changed.emit("a1", true)
	check_eq(director.cue_log.size(), 1, "mesmo altar")
	bus.altar_state_changed.emit("a1", false)
	bus.altar_state_changed.emit("a1", true)
	check_eq(director.cue_log.size(), 2, "apagou e reacendeu")
	check_near(director.cue_log[1]["pitch"], 1.0, 0.001, "volta a ser o 1º")


func test_assobio_da_memoria_com_legenda_direcional() -> void:
	bus.memory_whistle.emit("w1", Vector3(-1, 0, 0))
	check_eq(_cues(), ["memoria_assobio"] as Array[String], "assobio")
	check_eq(subtitles[0]["dir"], Vector3(-1, 0, 0), "direção")
	bus.memory_whistle.emit("w1", Vector3(-1, 0, 0))
	check_eq(_cues().size(), 1, "mesmo id não repete")
	bus.memory_whistle.emit("w2", Vector3(-1, 0, 0))
	check_eq(_cues().size(), 2, "repetição com outro id toca")


func test_sino_sustenta_nota_e_silencia_percussao() -> void:
	bus.bell_state_changed.emit("bell", true, false)
	check_eq(director.cue_log.size(), 0, "só habilitado não soa")
	bus.bell_state_changed.emit("bell", true, true)
	check_eq(_cues(), ["sino_sustentada"] as Array[String], "nota sustentada")
	check(director.bell_mode, "percussão silenciada")
	bus.bell_state_changed.emit("bell", true, true)
	check_eq(director.cue_log.size(), 1, "sino repetido não soa de novo")


func test_pedido_de_musica_chega_ao_condutor() -> void:
	bus.music_state_requested.emit("boss", "combat")
	check_eq(director.last_music_request, {"area": "boss", "intensity": "combat"}, "pedido registrado")


func test_legendas_e_efeitos_silenciados_sao_independentes() -> void:
	settings.set_value("volume_sfx", 0.0)
	bus.danger_warning.emit("cervo:3:1", "cervo_investida", {}, 1.2)
	check_eq(subtitles.size(), 1, "legenda sai mesmo com efeitos em zero")


func test_volumes_de_settings_chegam_aos_barramentos() -> void:
	settings.set_value("volume_music", 0.25)
	check_near(AudioBuses.bus_volume_db(AudioBuses.MUSIC), AudioMath.volume_to_db(0.25), 0.01, "música")
	settings.set_value("volume_music", 0.8)
