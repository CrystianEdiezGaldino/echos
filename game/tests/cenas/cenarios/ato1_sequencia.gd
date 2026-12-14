extends CenaCenario
## Cenário "ato1_sequencia": o Ato I ligado, na ordem do roteiro, na cena de teste.
##   1. prólogo (M00): tela preta, som de mar, narração; o prólogo termina e o M00 se conclui (sino mudo);
##   2. capítulo 1: abertura "cap1_abertura" depois do prólogo; Iara: escolha "Eu já vi este dia." (marca contou_iara);
##   3. M02 concluída: cartão e abertura do capítulo 2;
##   4. expedição iniciada; entra no templo e sai: o céu vai ao estado 1 e o relógio do eclipse começa
##      (relógio encurtado para 40 s só nesta cena, com aviso de 30 s); zera e volta à ponte com aguada.
## Tudo ligado por eventos do servidor (StoryCues, TempleSystem, NetEventBridge). O diretor só aperta E
## nas falas de narração, escolhe a primeira opção da Iara e faz as ações de quem joga.

const CLOCK_TEST_SECONDS := 40.0        # só nesta cena: aviso de 30 s e volta à ponte perto do fim
const PRESS_GAP_SECONDS := 1.0          # entre E sintéticos nas falas de narração
const PICK_DELAY_SECONDS := 1.2         # tempo de leitura antes de escolher a primeira opção
const PHASE_TIMEOUT := 60.0             # s: passo que não termina é dado como feito (sem travar a gravação)
const SETTLE_SECONDS := 0.6
const ALTAR_SETTLE_SECONDS := 0.6       # s depois de cada altar aceso
const STONE_SETTLE_SECONDS := 0.8       # s em cada pedra da ordem das faces
const AFTER_RETURN_SECONDS := 4.0       # depois da volta à ponte, para o quadro ficar na cena
const PICK_FIRST := 0
const CHOICE_KEY := "choices"

const TALK_OFFSET := Vector3(0.0, 0.0, 1.5)
const TemploScript := preload("res://tests/cenas/cenarios/ato1_templo.gd")   # encontros, faces e ilha do templo
const MISSION_TEST_TARGET := "dummy_1"
const BELL_OFFSET := Vector3(0.0, 0.0, 1.5)   # o personagem fica na frente do sino, dentro do alcance do E


func server_ready(cena: CenaTeste) -> void:
	StoryCues.prologue_on_join = true
	StoryCues.linked = true


func build(cena: CenaTeste) -> void:
	cena.add_child(Ato1Director.new(cena))
	var temple: Node = TemploScript.new()
	temple.set_player_position(Callable(self, "_local_pos").bind(cena))
	cena.add_child(temple)


## Posição do personagem local (o templo usa para os encontros e para a ordem das faces).
func _local_pos(cena: CenaTeste) -> Vector3:
	return cena._local.prediction.sim.position


## Diretor em fases. Cada fase espera um sinal do jogo (narração, conversa, relógio) e tem prazo.
class Ato1Director extends Node:
	enum Phase { PROLOGUE, PROLOGUE_END, BELL, CHAPTER_ONE, TALK_IARA, CHAPTER_TWO, TEMPLE, RETURN, DONE }

	var _cena: CenaTeste
	var _layer: NarrationLayer
	var _phase: int = Phase.PROLOGUE
	var _clock := 0.0
	var _since_press := 0.0
	var _pick_in := -1.0
	var _narration_started := false
	var _talk_started := false
	var _expired := false
	var _pid := ""

	func _init(cena: CenaTeste) -> void:
		_cena = cena
		EventBus.dialogue_line_meta.connect(_on_meta)
		EventBus.expedition_expired.connect(_on_expired)
		EventBus.prologue_requested.connect(_log_prologue)
		EventBus.chapter_card_requested.connect(_log_card)
		EventBus.narration_requested.connect(_log_narration)
		EventBus.sky_state_requested.connect(_log_sky)

	func _exit_tree() -> void:
		if EventBus.dialogue_line_meta.is_connected(_on_meta):
			EventBus.dialogue_line_meta.disconnect(_on_meta)
		if EventBus.expedition_expired.is_connected(_on_expired):
			EventBus.expedition_expired.disconnect(_on_expired)
		if EventBus.prologue_requested.is_connected(_log_prologue):
			EventBus.prologue_requested.disconnect(_log_prologue)
		if EventBus.chapter_card_requested.is_connected(_log_card):
			EventBus.chapter_card_requested.disconnect(_log_card)
		if EventBus.narration_requested.is_connected(_log_narration):
			EventBus.narration_requested.disconnect(_log_narration)
		if EventBus.sky_state_requested.is_connected(_log_sky):
			EventBus.sky_state_requested.disconnect(_log_sky)

	## Pedidos de história que chegaram ao cliente (pelo EventBus): o que a tela deveria mostrar.
	func _log_prologue() -> void:
		print("[ato1] pedido: prólogo")

	func _log_card(number: int, title: String) -> void:
		print("[ato1] pedido: cartão do capítulo %d · %s" % [number, title])

	func _log_narration(topic_id: String) -> void:
		print("[ato1] pedido: narração %s" % topic_id)

	func _log_sky(state: int, seconds: float) -> void:
		print("[ato1] pedido: céu estado %d em %.1f s" % [state, seconds])

	func _log_mission(player_id: String, mission_id: String, state: String) -> void:
		print("[ato1] missão %s de %s: %s" % [mission_id, player_id, state])

	func _on_meta(meta: Dictionary) -> void:
		if not (meta.get(CHOICE_KEY, []) as Array).is_empty() and _pick_in < 0.0:
			_pick_in = PICK_DELAY_SECONDS

	func _on_expired() -> void:
		_expired = true

	func _process(delta: float) -> void:
		_clock += delta
		_since_press += delta
		if _layer == null:
			_layer = get_tree().get_first_node_in_group(NarrationLayer.GROUP) as NarrationLayer
			return
		if _pid == "" and not _cena._server.session.players.is_empty():
			_pid = str(_cena._server.session.players.keys()[0])
			(_cena._chapter["missions"] as MissionSystem).mission_moved.connect(_log_mission)
		_pick_choice(delta)
		if _layer.player.is_playing() and not _layer.legend.is_typing() and _since_press >= PRESS_GAP_SECONDS:
			_since_press = 0.0
			_press_interact()
		_step()

	func _pick_choice(delta: float) -> void:
		if _pick_in < 0.0:
			return
		_pick_in -= delta
		if _pick_in < 0.0:
			print("[ato1] escolhe a primeira opção da Iara")
			EventBus.dialogue_choice_picked.emit(PICK_FIRST)

	func _step() -> void:
		match _phase:
			Phase.PROLOGUE:
				if _layer.prologue_running():
					print("[ato1] prólogo (M00): tela preta, mar, narração")
					_go(Phase.PROLOGUE_END)
				elif _clock > PHASE_TIMEOUT:
					_go(Phase.PROLOGUE_END)
			Phase.PROLOGUE_END:
				if not _layer.prologue_running():
					print("[ato1] prólogo terminou; vai ao sino mudo (E conclui M00)")
					_cena.run_script([
						{"walk": GameConst.PROOF_MUTE_BELL_POS + BELL_OFFSET},
						{"press": "interact"},
						{"wait": SETTLE_SECONDS},
					])
					_go(Phase.BELL)
			Phase.BELL:
				if _m00_done() or _clock > PHASE_TIMEOUT:
					print("[ato1] sino mudo tocado; M00 %s" % _state_of(MissionIds.M00))
					_go(Phase.CHAPTER_ONE)
			Phase.CHAPTER_ONE:
				if _narration_cycle_done():
					print("[ato1] abertura do capítulo 1 lida; Iara")
					_cena.run_script([
						{"walk": GameConst.IARA_POS + TALK_OFFSET},
						{"talk": true},
						{"wait": 1.0},
					])
					_go(Phase.TALK_IARA)
			Phase.TALK_IARA:
				if _cena._dialogue.runner.active:
					_talk_started = true
				elif (_talk_started or _clock > PHASE_TIMEOUT) and (_m02_open() or _clock > PHASE_TIMEOUT):
					print("[ato1] conversa com a Iara acabou; M02 (esquiva, alvo, placa)")
					_push_m02()
					_go(Phase.CHAPTER_TWO)
			Phase.CHAPTER_TWO:
				if _narration_cycle_done():
					print("[ato1] cartão e abertura do capítulo 2 lidos; expedição e templo")
					_cena._server.session.interactions.complete("start_expedition", _pid)
					var temple: TempleSystem = _cena._chapter["temple"]
					temple.set_campaign_clock(CLOCK_TEST_SECONDS)
					_cena.run_script(_temple_script())
					_go(Phase.TEMPLE)
			Phase.TEMPLE:
				var temple_running: bool = (_cena._chapter["temple"] as TempleSystem).clock_running()
				if temple_running or _clock > PHASE_TIMEOUT:
					print("[ato1] relógio do eclipse correndo; céu no estado 1")
					_go(Phase.RETURN)
			Phase.RETURN:
				if _expired:
					print("[ato1] relógio zerou: aguada e volta ao começo da ponte")
					_go(Phase.DONE)
				elif _clock > PHASE_TIMEOUT + CLOCK_TEST_SECONDS:
					_go(Phase.DONE)
			Phase.DONE:
				if _clock >= AFTER_RETURN_SECONDS:
					print("[ato1] fim da sequência")
					set_process(false)

	## Narração que começou e acabou desde a última fase (cartão e abertura contam como uma só).
	func _narration_cycle_done() -> bool:
		if _layer.player.is_playing():
			_narration_started = true
			return false
		if _narration_started or _clock > PHASE_TIMEOUT:
			_narration_started = false
			return true
		return false

	## Templo: entra, acende os três altares (o segundo chama o Musgo), pisa as faces na ordem e sai.
	func _temple_script() -> Array:
		var steps: Array = [
			{"walk": GameConst.TEMPLE_DOOR_IN + Vector3(0.0, 0.0, 1.0)},
			{"press": "interact"},
			{"wait": SETTLE_SECONDS},
		]
		for altar_pos in GameConst.TEMPLE_ALTAR_POS:
			steps.append({"walk": (altar_pos as Vector3) + TALK_OFFSET})
			steps.append({"press": "interact"})
			steps.append({"wait": ALTAR_SETTLE_SECONDS})
		for stone in TemploScript.STONE_ORDER:
			steps.append({"walk": TemploScript.STONE_POS[stone] as Vector3})
			steps.append({"wait": STONE_SETTLE_SECONDS})
		steps.append({"walk": GameConst.TEMPLE_DOOR_OUT + Vector3(0.0, 0.0, -0.8)})
		steps.append({"press": "interact"})
		steps.append({"wait": SETTLE_SECONDS})
		return steps

	## Eventos de M02 só entram depois que a missão fica disponível (o servidor descarta o resto).
	func _m02_open() -> bool:
		var state := _state_of(MissionIds.M02)
		return state == MissionIds.STATE_AVAILABLE or state == MissionIds.STATE_ACTIVE

	func _m00_done() -> bool:
		return _state_of(MissionIds.M00) == MissionIds.STATE_COMPLETED

	func _state_of(mission_id: String) -> String:
		if _pid == "" or _cena._chapter.is_empty():
			return ""
		return (_cena._chapter["missions"] as MissionSystem).state_of(_pid, mission_id)

	func _push_m02() -> void:
		var missions: MissionSystem = _cena._chapter["missions"]
		missions.push_event({"type": MissionIds.EV_DODGE, "actor": _pid})
		missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": _pid, "target_id": MISSION_TEST_TARGET})
		missions.push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": _pid, "plate_id": GameConst.PROOF_PLATE_ID})

	func _go(next: int) -> void:
		_phase = next
		_clock = 0.0
		_narration_started = false
		_talk_started = false

	func _press_interact() -> void:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = true
		get_tree().root.push_input(ev)
