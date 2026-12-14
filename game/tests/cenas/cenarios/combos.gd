extends CenaCenario
## Cenário "combos": combos por afinidade no boneco da sala de treino. Com --personagem=aria|bram|iris,
## o personagem faz, na ordem:
##   1. a corrente completa do básico (4 golpes para Aria e Íris, 3 para Bram)
##   2. golpe no ar (pulo e ataque)
##   3. golpe de dash (dash para o boneco e ataque logo depois)
##   4. contra-golpe: uma onda de cone atinge o jogador, ele rola de dentro dela (esquiva de verdade)
##      e ataca o boneco logo depois do rolamento
## O roteiro só aperta as teclas e espera o combate liberar cada golpe. Cada golpe sai no log [combos]
## com o tipo, o índice e o clipe pedido. O servidor decide o acerto e o dano.
##
##   godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=combos --personagem=aria

const START := Vector3(20.0, 0.0, 0.0)            # perto da onda de contra-golpe e de frente para o boneco
const SPOT_CHAIN := Vector3(24.0, 0.0, 0.0)        # 2 m do boneco (26, 0, 0): no alcance de todas as corrente
const SPOT_DASH := Vector3(21.0, 0.0, 0.0)         # 5 m do boneco: o dash de 3,5 m leva até perto dele
const SPOT_COUNTER := Vector3(20.0, 0.0, 0.0)      # dentro do cone da onda (origem 18, 0, 0; eixo +x)
const DUMMY := GameConst.TRAINING_DUMMY_POS
const WAVE_ORIGIN := Vector3(18.0, 0.0, 0.0)
const ROLL_LEAD := 0.15                            # s antes do fim do aviso: cai dentro dos 0,18 s de proteção
const COUNTER_WAIT := 0.3                          # s de rolamento até o golpe: o contra-golpe ainda vale
const AFTER := 0.5                                 # s parado no fim, para o vídeo

var _training: TrainingSystem
var _cena: CenaTeste
var _affinity := ""


func server_ready(cena: CenaTeste) -> void:
	_training = cena._chapter["training"]
	# A onda de treino não começa sozinha: o cenário liga a onda de contra-golpe no momento certo.
	_training._wave_timer = 1.0e6
	cena._server.session.player_joined.connect(_on_joined.bind(cena), CONNECT_ONE_SHOT)


func _on_joined(pid: String, cena: CenaTeste) -> void:
	cena._server.session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, START)


func build(cena: CenaTeste) -> void:
	_cena = cena
	var character := CharacterAffinity.solo_character if CharacterAffinity.solo_character != "" else CharacterAffinity.DEFAULT_CHARACTER
	_affinity = CharacterAffinity.affinity_of(character)
	cena._local.camera = null     # a mira dos golpes vem do roteiro (o boneco), não do mouse
	cena._local.motion_event.connect(_on_motion)
	EventBus.combat_result.connect(_on_result)
	print("[combos] personagem %s, afinidade %s" % [character, _affinity])
	var steps: Array = [{"wait": 0.8}, {"do": _say.bind("corrente de golpes")}, {"walk": SPOT_CHAIN}]
	for i in _chain_size():
		steps.append({"until": _lock_free})
		steps.append({"attack": DUMMY})
	steps.append_array([{"until": _lock_free}, {"wait": 0.4},
		{"do": _say.bind("golpe no ar")}, {"jump": Vector2.ZERO}, {"attack": DUMMY}, {"wait": 0.9},
		{"do": _say.bind("golpe de dash")}, {"walk": SPOT_DASH}, {"until": _lock_free},
		{"dash": Vector2(1.0, 0.0)}, {"wait": 0.2}, {"attack": DUMMY}, {"wait": 0.5},
		{"walk": SPOT_COUNTER}, {"do": _load_counter_wave}, {"do": _say.bind("contra-golpe")},
		{"until": _counter_near}, {"do": _say.bind("rolamento de dentro da onda")},
		{"dodge": Vector2(1.0, 0.0)}, {"wait": COUNTER_WAIT}, {"until": _lock_free}, {"attack": DUMMY},
		{"wait": 0.6}, {"do": _end_wave}, {"wait": AFTER}, {"do": _say.bind("fim do combo")}])
	cena.run_script(steps)


func _chain_size() -> int:
	var combo := ComboSet.load_affinity(_affinity)
	return combo.chain.size() if combo != null else 0


## Libera o próximo golpe: a recuperação prevista do personagem já acabou.
func _lock_free() -> bool:
	return _cena._local.prediction.sim.basic_lock <= CombatantState.TIME_EPS


## Uma onda só, em cone, com o jogador dentro. Usa as entradas de cone do padrão de treino.
func _load_counter_wave() -> void:
	var entry := {"at": 0.0, "warn": 1.2, "shape": "cone", "origin": WAVE_ORIGIN, "dir": Vector3.RIGHT,
		"range": 6.0, "arc": 90.0, "power": 40.0, "coefficient": 1.0}
	var wave := _training.world.wave
	wave.load_entries([entry] as Array[Dictionary])
	wave.start()


func _end_wave() -> void:
	_training.world.wave.reset()
	_training._wave_timer = 1.0e6


## Quanto falta para a onda de cone resolver; quando chega perto do fim, o rolamento começa.
func _counter_near() -> bool:
	for p in _training.world.wave._pending:
		if str((p["entry"] as Dictionary)["shape"]) == "cone":
			var left := float(p["left"])
			return left > 0.0 and left <= ROLL_LEAD
	return false


func _say(text: String) -> void:
	print("[combos] %s (pos %s)" % [text, str(_cena._local.prediction.sim.position)])


func _on_motion(kind: String, data: Dictionary) -> void:
	var sim := _cena._local.prediction.sim
	if kind == "attack":
		print("[combos] golpe %s indice=%d clipe=%s" % [sim.attack_kind, sim.swing_index,
			ComboClips.attack_clip(_affinity, sim.attack_kind, sim.swing_index)])
	elif kind == "denied":
		print("[combos] recusado %s" % str(data.get("what", "")))
	else:
		print("[combos] %s altura=%.2f" % [kind, sim.height])


func _on_result(result: String, target_id: String, source_id: String) -> void:
	print("[combos] servidor: %s alvo=%s fonte=%s" % [result, target_id, source_id])
