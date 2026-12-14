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


func _last_cue() -> String:
	return director.cue_log[director.cue_log.size() - 1]["cue"]


func test_eco_pronto_toca_so_quando_a_carga_sobe() -> void:
	bus.echo_state_changed.emit("p1", 0, 0.0, false)
	check_eq(_cues().size(), 0, "primeira leitura só memoriza")
	bus.echo_state_changed.emit("p1", 1, 2.0, false)
	check_eq(_cues(), ["eco-pronto"] as Array[String], "carga subiu")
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


func test_eco_ativo_toca_e_legenda() -> void:
	bus.echo_spawned.emit("eco:1", "p1", PackedVector3Array(), 0.0)
	check_eq(_cues(), ["eco-ativar"] as Array[String], "uso do eco")
	check_eq(subtitles.size(), 1, "uma legenda")
	check_eq(subtitles[0]["text"], "Eco ativo", "texto")


func test_eco_ativo_recebido_de_novo_nao_duplica() -> void:
	bus.echo_spawned.emit("eco:1", "p1", PackedVector3Array(), 0.0)
	bus.echo_spawned.emit("eco:1", "p1", PackedVector3Array(), 0.0)
	bus.echo_result.emit("p1", "confirmed")  # resultado do mesmo uso
	check_eq(_cues().size(), 1, "um som")
	check_eq(subtitles.size(), 1, "uma legenda")


func test_eco_ativo_pelo_resultado_sozinho_e_recusa_toca_negado() -> void:
	bus.echo_result.emit("p1", "confirmed")
	check_eq(_cues(), ["eco-ativar"] as Array[String], "toca")
	bus.echo_result.emit("p1", "no_history")
	check_eq(_last_cue(), "eco-negado", "recusa toca o som de negado")
	bus.echo_result.emit("p1", "no_charges")
	check_eq(_cues().size(), 2, "recusa seguida dentro da janela não repete")


func test_eco_de_aliado_sem_legenda() -> void:
	bus.local_player_ready.emit("p1", null)
	bus.echo_spawned.emit("eco:9", "p2", PackedVector3Array(), 0.0)
	check_eq(_cues().size(), 1, "som de aliado toca")
	check_eq(subtitles.size(), 0, "legenda só do jogador local")


func test_investida_do_cervo_toca_aviso_e_legenda_direcional() -> void:
	var area := {"shape": "rect", "origin": Vector3(0, 0, 0), "dir": Vector3(1, 0, 0), "length": 12.0}
	bus.danger_warning.emit("cervo:1:3", "cervo_investida", area, 1.2)
	check_eq(_cues(), ["cervo-aviso-corrida"] as Array[String], "aviso de investida")
	check_eq(subtitles[0]["text"], "Investida", "legenda")
	check_eq(subtitles[0]["dir"], Vector3(1, 0, 0), "direção do golpe")


func test_aviso_repetido_nao_duplica() -> void:
	bus.danger_warning.emit("cervo:1:3", "cervo_investida", {}, 1.2)
	bus.danger_warning.emit("cervo:1:3", "cervo_investida", {}, 1.2)
	check_eq(_cues().size(), 1, "mesmo id de aviso")
	bus.danger_warning.emit("cervo:1:4", "cervo_investida", {}, 1.2)
	check_eq(_cues().size(), 2, "outro aviso toca")


func test_aviso_generico_usa_ping_e_legenda() -> void:
	bus.danger_warning.emit("sal:1", "siri_pinca", {}, 0.9)
	check_eq(_cues(), ["ping-perigo"] as Array[String], "ping genérico")
	check_eq(subtitles[0]["text"], "Perigo", "legenda genérica")


func test_aviso_toca_imediatamente_com_duck_de_musica() -> void:
	bus.danger_warning.emit("cervo:2:1", "cervo_chifrada", {}, 0.9)
	check(director.cue_log.size() == 1, "tocou no mesmo quadro, sem esperar compasso")
	check(director.last_duck_seconds > 0.0, "música abaixa para o aviso ficar legível")


func test_altar_confirmado_toca_primeiro_segundo_terceiro() -> void:
	bus.altar_state_changed.emit("a1", true)
	bus.altar_state_changed.emit("a2", true)
	bus.altar_state_changed.emit("a3", true)
	check_eq(_cues(), ["altar-primeiro", "altar-segundo", "altar-terceiro"] as Array[String], "dó, mi, sol")


func test_altar_ja_aceso_nao_repete() -> void:
	bus.altar_state_changed.emit("a1", true)
	bus.altar_state_changed.emit("a1", true)
	check_eq(director.cue_log.size(), 1, "mesmo altar")
	bus.altar_state_changed.emit("a1", false)
	bus.altar_state_changed.emit("a1", true)
	check_eq(director.cue_log.size(), 2, "apagou e reacendeu")
	check_eq(_last_cue(), "altar-primeiro", "volta a ser o primeiro")


func test_assobio_da_memoria_com_legenda_direcional() -> void:
	bus.memory_whistle.emit("w1", Vector3(-1, 0, 0))
	check_eq(_cues(), ["memoria-assobio"] as Array[String], "assobio")
	check_eq(subtitles[0]["dir"], Vector3(-1, 0, 0), "direção")
	bus.memory_whistle.emit("w1", Vector3(-1, 0, 0))
	check_eq(_cues().size(), 1, "mesmo id não repete")
	bus.memory_whistle.emit("w2", Vector3(-1, 0, 0))
	check_eq(_cues().size(), 2, "repetição com outro id toca")


func test_sino_libera_motivo_uma_vez_e_toca_ao_soar() -> void:
	bus.bell_state_changed.emit("bell", true, false)
	check_eq(_cues(), ["sino-motivo"] as Array[String], "Cervo liberado soa o motivo")
	bus.bell_state_changed.emit("bell", true, false)
	check_eq(_cues().size(), 1, "motivo não repete")
	bus.bell_state_changed.emit("bell", true, true)
	check_eq(_last_cue(), "sino-toque", "toque do sino")
	check(director.bell_mode, "percussão silenciada")
	bus.bell_state_changed.emit("bell", true, true)
	check_eq(director.cue_log.size(), 2, "sino repetido não soa de novo")


func test_tempo_aviso_escolhe_variacao_pelos_segundos() -> void:
	bus.expedition_timer_warning.emit(299.0)
	check_eq(director.cue_log[0]["variant"], 0, "5 min")
	bus.expedition_timer_warning.emit(119.0)
	check_eq(director.cue_log[1]["variant"], 1, "2 min")
	bus.expedition_timer_warning.emit(29.0)
	check_eq(director.cue_log[2]["variant"], 2, "30 s")
	check_eq(_cues(), ["tempo-aviso", "tempo-aviso", "tempo-aviso"] as Array[String], "mesmo cue")


func test_tempo_pulsa_a_cada_segundo_nos_ultimos_30() -> void:
	bus.expedition_timer_changed.emit(45.0)
	check_eq(director.cue_log.size(), 0, "fora da janela não pulsa")
	bus.expedition_timer_changed.emit(29.6)
	bus.expedition_timer_changed.emit(29.2)
	check_eq(director.cue_log.size(), 1, "mesmo segundo não repete")
	bus.expedition_timer_changed.emit(28.9)
	check_eq(director.cue_log.size(), 2, "próximo segundo pulsa")
	bus.expedition_timer_changed.emit(0.0)
	check_eq(_last_cue(), "tempo-esgotado", "chegou a zero")


func test_pedido_de_musica_chega_ao_condutor() -> void:
	bus.music_state_requested.emit("boss", "combat")
	check_eq(director.last_music_request, {"area": "boss", "intensity": "combat"}, "pedido registrado")


func test_chefe_com_vida_pede_musica_da_fase() -> void:
	bus.boss_state_changed.emit("cervo_da_mare", "Cervo", 2400, 2400, 1)
	check_eq(director.last_music_request, {"area": "boss", "intensity": "explore"}, "fase 1 explora")
	bus.boss_state_changed.emit("cervo_da_mare", "Cervo", 900, 2400, 2)
	check_eq(director.last_music_request["intensity"], "alert", "fase 2 alerta")


func test_chefe_derrotado_nao_troca_musica() -> void:
	bus.boss_state_changed.emit("cervo_da_mare", "Cervo", 2400, 2400, 1)
	bus.boss_state_changed.emit("cervo_da_mare", "Cervo", 0, 2400, 3)
	check_eq(director.last_music_request["intensity"], "explore", "sem troca com vida zero")


func test_objetivo_recompensa_compra_e_missao_tocam_seus_sons() -> void:
	bus.objective_changed.emit("Acenda os altares")
	check_eq(_last_cue(), "objetivo", "objetivo")
	bus.reward_summary.emit({"grants": [{"kind": "item", "id": "bussola"}]})
	check_eq(_last_cue(), "item-comum", "item")
	bus.purchase_state_changed.emit("k1", "delivered")
	check_eq(_last_cue(), "compra-entregue", "compra entregue")
	bus.purchase_state_changed.emit("k1", "delivered")
	bus.mission_state_changed.emit("m1", "completed")
	check_eq(_last_cue(), "sino-vitoria", "missão concluída")
	bus.mission_state_changed.emit("m1", "completed")
	check_eq(director.cue_log.size(), 4, "repetições não tocam")


func test_sons_de_interface_pela_ponte_estatica() -> void:
	AudioDirector.ui_sound("clique")  # setup() deixa esta instância como a ativa
	check_eq(_cues(), ["clique"] as Array[String], "ui_sound chega à instância ligada")
	director.play_ui("cue_que_nao_existe")
	check_eq(_cues().size(), 1, "som de interface desconhecido não toca")
	director.shutdown()
	AudioDirector.ui_sound("clique")
	check_eq(_cues().size(), 1, "sem instância ativa, ui_sound não faz nada")


func test_tecnica_toca_lancar_e_impacto() -> void:
	director.play_ability("mare_arco", "lancar")
	check_eq(_last_cue(), "mare-arco-lancar", "lançamento")
	director.play_ability("mare_arco", "impacto")
	check_eq(_last_cue(), "mare-arco-impacto", "impacto")
	director.play_ability("mare_arco", "nada")
	check_eq(_cues().size(), 2, "fase inválida não toca")


func test_legendas_e_efeitos_silenciados_sao_independentes() -> void:
	settings.set_value("volume_sfx", 0.0)
	bus.danger_warning.emit("cervo:3:1", "cervo_investida", {}, 1.2)
	check_eq(subtitles.size(), 1, "legenda sai mesmo com efeitos em zero")


func test_volumes_de_settings_chegam_aos_barramentos() -> void:
	settings.set_value("volume_music", 0.25)
	check_near(AudioBuses.bus_volume_db(AudioBuses.MUSIC), AudioMath.volume_to_db(0.25), 0.01, "música")
	settings.set_value("volume_music", 0.8)
