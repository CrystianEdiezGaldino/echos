extends TestCase
## Caminhos de assets, andamentos, ajustes de volume e placeholder gerado em código.


func test_andamentos_por_ambiente() -> void:
	check_eq(AudioLibrary.area_bpm("port"), 92.0, "porto")
	check_eq(AudioLibrary.area_bpm("temple"), 84.0, "templo")
	check_eq(AudioLibrary.area_bpm("boss"), 112.0, "chefe (Cervo)")
	check_eq(AudioLibrary.area_bpm("chefe-garca"), 104.0, "chefe-garça")
	check_eq(AudioLibrary.area_bpm("vitoria"), 72.0, "vitória")


func test_areas_novas_tem_andamento_e_ajuste_do_manifesto() -> void:
	check_eq(AudioLibrary.area_bpm("mapa"), 80.0, "mapa")
	check_near(AudioLibrary.area_gain_db("mapa"), 1.7, 0.001, "mapa sobe 1,7 dB")
	check_near(AudioLibrary.area_gain_db("vitoria"), -0.7, 0.001, "vitória desce 0,7 dB")
	check_near(AudioLibrary.area_gain_db("costa"), 0.0, 0.001, "costa sem ajuste")
	check_eq(AudioLibrary.area_bpm("nao_existe"), 0.0, "área desconhecida")


func test_vitoria_nao_faz_loop_e_as_outras_fazem() -> void:
	check(not AudioLibrary.area_loops("vitoria"), "vitória tem final")
	check(AudioLibrary.area_loops("porto"), "porto repete")
	check(AudioLibrary.area_loops("derrota"), "derrota repete, como no manifesto")


func test_caminhos() -> void:
	check_eq(AudioLibrary.music_path("port", "alert"), "res://art/audio/music/porto_alert.ogg", "música")
	check_eq(AudioLibrary.music_path("chefe-garca", "combat"), "res://art/audio/music/chefe-garca_combat.ogg", "garça")
	check_eq(AudioLibrary.sfx_path("eco-pronto", 0), "res://art/audio/sfx/combate/eco-pronto_01.wav", "sfx 01")
	check_eq(AudioLibrary.sfx_path("eco-pronto", 2), "res://art/audio/sfx/combate/eco-pronto_03.wav", "sfx 03")
	check_eq(AudioLibrary.sfx_path("cue_que_nao_existe"), "", "fora do catálogo")


func test_catalogo_bate_com_os_arquivos_da_forja() -> void:
	var total := 0
	for cue in AudioSfxCatalog.VARIANTS.keys():
		var count := AudioLibrary.sfx_count(cue)
		total += count
		for variant in count:
			check(FileAccess.file_exists(AudioLibrary.sfx_path(cue, variant)), "falta sfx %s/%d" % [cue, variant])
	check_eq(AudioSfxCatalog.VARIANTS.size(), 114, "114 efeitos")
	check_eq(total, 393, "393 arquivos")


func test_todas_as_musicas_existem() -> void:
	for area in AudioLibrary.AREAS.keys():
		for layer in AudioLibrary.LAYERS:
			check(FileAccess.file_exists(AudioLibrary.music_path(area, layer)), "falta música %s/%s" % [area, layer])


func test_todo_cue_de_evento_existe_no_catalogo() -> void:
	for cue in AudioCues.ALTAR_CUES + AudioCues.UI_CUES:
		check(AudioLibrary.sfx_count(cue) > 0, "cue sem arquivo %s" % cue)
	for kind in AudioCues.WARNING_CUES.keys():
		check(AudioLibrary.sfx_count(AudioCues.warning_info(kind)["cue"]) > 0, "aviso %s" % kind)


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


func test_tecnica_tem_lancar_e_impacto_do_catalogo() -> void:
	check_eq(AudioLibrary.ability_cue("mare_arco", "lancar"), "mare-arco-lancar", "lançamento")
	check_eq(AudioLibrary.ability_cue("vendaval_salto", "impacto"), "vendaval-salto-pouso", "impacto")
	check_eq(AudioLibrary.ability_cue("mare_arco", "nada"), "", "fase inexistente")
	check_eq(AudioLibrary.ability_cue("golpe_inventado", "lancar"), "", "técnica sem som")
	for ability_id in AudioLibrary.ABILITY_CUES.keys():
		for phase in AudioLibrary.ABILITY_PHASES:
			var cue := AudioLibrary.ability_cue(ability_id, phase)
			check(AudioLibrary.sfx_count(cue) > 0, "técnica %s/%s sem arquivo" % [ability_id, phase])
