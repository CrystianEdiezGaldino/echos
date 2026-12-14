extends TestCase
## Mistura das três camadas: só a ativa fica audível, com fade curto.


func test_camada_ativa_sobe_e_as_outras_descem() -> void:
	var m := LayerMixer.new()
	m.snap_to("explore")
	check_near(m.gain("explore"), 1.0, 0.0001, "explore cheia")
	check_near(m.gain("combat"), 0.0, 0.0001, "combat muda")
	m.set_active("combat")
	m.step(LayerMixer.FADE_SECONDS * 0.5)
	check_near(m.gain("combat"), 0.5, 0.01, "metade do fade")
	check_near(m.gain("explore"), 0.5, 0.01, "metade do fade")
	m.step(LayerMixer.FADE_SECONDS)
	check_near(m.gain("combat"), 1.0, 0.0001, "fade completo")
	check_near(m.gain("explore"), 0.0, 0.0001, "explore apagada")


func test_gain_db_silencia_camada_apagada() -> void:
	var m := LayerMixer.new()
	m.snap_to("alert")
	check_near(m.gain_db("alert"), 0.0, 0.001, "alert a 0 dB")
	check_eq(m.gain_db("explore"), AudioMath.SILENCE_DB, "explore em silêncio")


func test_camada_desconhecida_e_ignorada() -> void:
	var m := LayerMixer.new()
	m.snap_to("explore")
	m.set_active("xyz")
	m.step(1.0)
	check_near(m.gain("explore"), 1.0, 0.0001, "não muda")
