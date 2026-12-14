extends TestCase
## Feedback "Chefe acalmado" (apresentação): o ponto claro se apaga devagar, soa o motivo do sino (sino-motivo,
## pelo AudioDirector) e aparece a legenda "Acalmado", uma vez. A ponte de rede traduz boss_calmed e objective_changed.

class Coletor extends RefCounted:
	var sons: Array = []

	func play_sfx(nome: String, _posicao: Vector3 = Vector3.INF) -> void:
		sons.append(nome)


func _brilho(id: String) -> ChefeBrilho:
	var brilho := ChefeBrilho.new()
	brilho.configurar(id, Color.WHITE, Vector3.ZERO, Callable())
	return brilho


func test_calm_plays_the_bell_motif_and_says_acalmado_once() -> void:
	var brilho := _brilho(AiCervoDaMare.BOSS_ID)
	var coletor := Coletor.new()
	brilho.audio = coletor
	var legendas: Array = []
	var ouvinte := func(text: String, _direcao: Vector3, _segundos: float) -> void:
		legendas.append(text)
	EventBus.subtitle.connect(ouvinte)
	brilho.acalma(AiGarcaDeCinza.DEF_ID)
	check(coletor.sons.is_empty(), "outro chefe não acalma este ponto")
	brilho.acalma(AiCervoDaMare.BOSS_ID)
	brilho.acalma(AiCervoDaMare.BOSS_ID)
	EventBus.subtitle.disconnect(ouvinte)
	check(coletor.sons.size() == 1 and coletor.sons[0] == "sino-motivo", "soa o motivo do sino uma vez")
	check(legendas.size() == 1 and legendas[0] == "Acalmado", "legenda Acalmado uma vez")
	check(not brilho.apagado(), "o ponto se apaga devagar, não de uma vez")
	brilho.avancar(ChefeBrilho.FADE_SECONDS)
	check(brilho.apagado(), "apagado depois do tempo do apagar-se")
	brilho.free()


func test_bridge_turns_boss_calmed_and_objective_into_bus_signals() -> void:
	var bridge := NetEventBridge.new()
	var calmos: Array = []
	var objetivos: Array = []
	var ouvir_calmo := func(boss_id: String) -> void:
		calmos.append(boss_id)
	var ouvir_objetivo := func(text: String) -> void:
		objetivos.append(text)
	EventBus.boss_calmed.connect(ouvir_calmo)
	EventBus.objective_changed.connect(ouvir_objetivo)
	bridge.on_event("boss_calmed", {"boss_id": AiGarcaDeCinza.DEF_ID})
	bridge.on_event("objective_changed", {"text": GameConst.GARCA_RELEASE_TEXT})
	EventBus.boss_calmed.disconnect(ouvir_calmo)
	EventBus.objective_changed.disconnect(ouvir_objetivo)
	check(calmos == [AiGarcaDeCinza.DEF_ID], "boss_calmed chega ao barramento")
	check(objetivos == [GameConst.GARCA_RELEASE_TEXT], "objective_changed chega ao barramento")
	bridge.free()
