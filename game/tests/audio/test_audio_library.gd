extends TestCase
## Caminhos de assets, andamentos e placeholder gerado em código.


func test_andamentos_por_ambiente() -> void:
	check_eq(AudioLibrary.area_bpm("port"), 92.0, "porto")
	check_eq(AudioLibrary.area_bpm("temple"), 84.0, "templo")
	check_eq(AudioLibrary.area_bpm("boss"), 140.0, "chefe")


func test_caminhos() -> void:
	check_eq(AudioLibrary.music_path("port", "alert"), "res://art/audio/music/porto_alert.ogg", "música")
	check_eq(AudioLibrary.sfx_path("eco_pronto"), "res://art/audio/sfx/eco_pronto.wav", "sfx")


func test_assets_gerados_pela_forja_existem() -> void:
	for cue in AudioLibrary.ALL_CUES:
		check(FileAccess.file_exists(AudioLibrary.sfx_path(cue)), "falta sfx %s" % cue)
	for area in AudioLibrary.AREAS.keys():
		for layer in AudioLibrary.LAYERS:
			check(FileAccess.file_exists(AudioLibrary.music_path(area, layer)), "falta música %s/%s" % [area, layer])


func test_placeholder_tem_duracao_e_sinal() -> void:
	var wav := AudioLibrary.make_placeholder(440.0, 0.25)
	check_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS, "16 bits")
	check_eq(wav.data.size(), int(AudioLibrary.PLACEHOLDER_RATE * 0.25) * 2, "tamanho em bytes")
	var peak := 0
	for i in range(0, wav.data.size() - 1, 2):
		peak = maxi(peak, absi(wav.data.decode_s16(i)))
	check(peak > 1000, "tem sinal audível")


func test_cue_sem_arquivo_cai_no_placeholder() -> void:
	var stream := AudioLibrary.load_sfx("cue_que_nao_existe")
	check(stream != null, "devolve algum som")
	check(stream is AudioStreamWAV, "placeholder em código")
