extends TestCase
## Tabelas de evento -> som: avisos, tempo, chefe, recompensas.


func test_aviso_conhecido_e_generico() -> void:
	check_eq(AudioCues.warning_info("cervo_chifrada")["cue"], "cervo-aviso-chifrada", "chifrada")
	check_eq(AudioCues.warning_info("siri_pinca")["cue"], AudioCues.GENERIC_WARNING["cue"], "kind genérico")
	check_eq(AudioCues.warning_info("siri_pinca")["text"], "Perigo", "legenda genérica")


func test_variacao_do_aviso_de_tempo_pelos_segundos() -> void:
	check_eq(AudioCues.timer_warning_variant(300.0), 0, "5 min -> 01")
	check_eq(AudioCues.timer_warning_variant(118.0), 1, "2 min -> 02")
	check_eq(AudioCues.timer_warning_variant(31.0), 2, "30 s -> 03")
	check_eq(AudioCues.timer_warning_variant(12.0), 2, "perto do fim -> 03")


func test_fase_do_chefe_vira_intensidade() -> void:
	check_eq(AudioCues.boss_intensity(1), "explore", "fase 1")
	check_eq(AudioCues.boss_intensity(2), "alert", "fase 2")
	check_eq(AudioCues.boss_intensity(3), "combat", "fase 3")
	check_eq(AudioCues.boss_area("cervo_da_mare"), "boss", "Cervo")
	check_eq(AudioCues.boss_area("outro"), AudioCues.DEFAULT_BOSS_AREA, "chefe sem entrada")


func test_recompensa_escolhe_reliquia_item_ou_nada() -> void:
	check_eq(AudioCues.reward_cue({"grants": [{"kind": "stamp", "id": "estampa_nilo"}]}), "item-reliquia", "estampa")
	check_eq(AudioCues.reward_cue({"grants": [{"kind": "item", "id": "bussola"}]}), "item-comum", "item")
	check_eq(AudioCues.reward_cue({"grants": []}), "", "sem recompensa")
	check_eq(AudioCues.reward_cue({"level": 4}), "nivel", "nível")
