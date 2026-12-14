extends TestCase
## Barramentos Música, Voz e Efeitos criados em tempo de execução e ligados aos volumes de Settings.


func test_cria_os_tres_barramentos_uma_vez() -> void:
	AudioBuses.ensure_buses()
	AudioBuses.ensure_buses()
	for bus_name in AudioBuses.ALL:
		check(AudioServer.get_bus_index(bus_name) != -1, "existe %s" % bus_name)
	var count := 0
	for i in AudioServer.bus_count:
		if AudioServer.get_bus_name(i) == AudioBuses.MUSIC:
			count += 1
	check_eq(count, 1, "sem duplicar")


func test_volumes_de_settings_viram_db_nos_barramentos() -> void:
	AudioBuses.ensure_buses()
	AudioBuses.apply_volumes({"volume_music": 0.5, "volume_voice": 1.0, "volume_sfx": 0.0})
	check_near(AudioBuses.bus_volume_db(AudioBuses.MUSIC), -6.0206, 0.01, "música 50%")
	check_near(AudioBuses.bus_volume_db(AudioBuses.VOICE), 0.0, 0.01, "voz 100%")
	check_eq(AudioBuses.bus_volume_db(AudioBuses.SFX), AudioMath.SILENCE_DB, "efeitos 0%")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.SFX)), "efeitos mudo em 0%")


func test_sair_do_zero_desmuta() -> void:
	AudioBuses.ensure_buses()
	AudioBuses.apply_volumes({"volume_sfx": 0.0})
	AudioBuses.apply_volumes({"volume_sfx": 0.8})
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.SFX)), "desmutado")
	check_near(AudioBuses.bus_volume_db(AudioBuses.SFX), -1.9382, 0.01, "80%")
	AudioBuses.apply_volumes({"volume_music": 0.8, "volume_voice": 1.0, "volume_sfx": 1.0})


func test_chave_de_setting_de_cada_barramento() -> void:
	check_eq(AudioBuses.bus_for_key("volume_music"), AudioBuses.MUSIC, "música")
	check_eq(AudioBuses.bus_for_key("volume_voice"), AudioBuses.VOICE, "voz")
	check_eq(AudioBuses.bus_for_key("volume_sfx"), AudioBuses.SFX, "efeitos")
	check_eq(AudioBuses.bus_for_key("subtitles"), "", "outra chave não é volume")
