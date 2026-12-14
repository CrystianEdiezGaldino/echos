extends Node
## Templo do Ato I na cena de teste (mecânica só aqui; regra 10). Liga três coisas da ilha do templo
## (14-Roteiro, 16-Ilhas-Puzzles-Encontros):
##   - encontros: EncounterDirector do templo.json. "inicio" monta a Água-viva; o altar 2 aceso (evento do
##     servidor, altar_state_changed) dispara "evento:altar_2" e o Musgo Vivo;
##   - ordem das faces (T2): PuzzleSequence com três pedras, pisadas na ordem do cenário;
##   - ilha concluída: IslandCompletion com os itens do doc 16 (três canais, faces, água e musgo). A ilha
##     fica "reclamada" aqui: a apresentação não emite island_completed pela missão (ver NetEventBridge).
## A demonstração acalma os inimigos depois de CALM_AFTER_SECONDS, como no cenário de encontro. Quem decide
## os canais e os altares é o servidor. Nada de regra de missão aqui.

const ORIGIN := Vector3(0.0, 0.0, -10.0)          # ponto de referência das posições do templo.json
const ALTAR_2_ID := "temple_altar_2"
const CALM_AFTER_SECONDS := 3.0
const STONE_POS: Array = [Vector3(4.0, 0.0, -13.0), Vector3(9.0, 0.0, -13.0), Vector3(6.5, 0.0, -16.0)]
const STONE_ORDER: Array = [2, 0, 1]              # as faces cantam: 3ª, 1ª e 2ª pedra (16-Ilhas, T2)
const STONE_SIZE := Vector2(2.0, 2.0)
const PUZZLE_ID := "faces"
const PLAYER_KEY := "jogador"
const ITEMS: Array[String] = ["tres_canais", "ordem_das_faces", "agua_do_canal", "musgo_do_altar"]
const ITEM_THREE_CHANNELS := "tres_canais"
const ITEM_FACES := "ordem_das_faces"

var _player_pos: Callable
var _director: EncounterDirector
var _view: EncounterView
var _stones: PuzzleView
var _puzzle: PuzzleSequence
var _completion: IslandCompletion
var _clock := 0.0
var _started: Dictionary = {}     # encontro -> segundos desde que começou (para acalmar)
var _calmed: Dictionary = {}
var _completed := false


## Posição do personagem local (Callable() -> Vector3). Sem ela, o templo fica parado à espera.
func set_player_position(player_pos: Callable) -> void:
	_player_pos = player_pos


func _ready() -> void:
	var required: Array[String] = []
	required.assign(ITEMS)
	_completion = IslandCompletion.new(GameConst.ISLAND_TEMPLO, required)
	IslandCompletion.claim(GameConst.ISLAND_TEMPLO)
	_director = EncounterDirector.new(EncounterData.load_island(GameConst.ISLAND_TEMPLO), ORIGIN)
	_view = EncounterView.new()
	_view.name = "EncontrosTemplo"
	add_child(_view)
	_view.bind(_director)
	_stones = PuzzleView.new()
	_stones.name = "FacesTemplo"
	add_child(_stones)
	var stones: Array[Vector3] = []
	stones.assign(STONE_POS)
	var order: Array[int] = []
	order.assign(STONE_ORDER)
	for i in stones.size():
		_stones.add_stone("%s/%d" % [PUZZLE_ID, i], stones[i], STONE_SIZE)
	_puzzle = PuzzleSequence.new(PUZZLE_ID, stones, order, STONE_SIZE)
	EventBus.altar_state_changed.connect(_on_altar_changed)
	EventBus.mission_state_changed.connect(_on_mission_changed)
	_handle(_director.start())


func _exit_tree() -> void:
	IslandCompletion.release(GameConst.ISLAND_TEMPLO)
	if EventBus.altar_state_changed.is_connected(_on_altar_changed):
		EventBus.altar_state_changed.disconnect(_on_altar_changed)
	if EventBus.mission_state_changed.is_connected(_on_mission_changed):
		EventBus.mission_state_changed.disconnect(_on_mission_changed)


## Itens que faltam para a ilha (para o relatório e os testes).
func missing_items() -> Array[String]:
	return _completion.missing()


func is_island_complete() -> bool:
	return _completed


func _process(delta: float) -> void:
	if _completed:
		return
	_clock += delta
	if not _player_pos.is_valid():
		return
	var pos: Vector3 = _player_pos.call()
	_handle(_director.step(delta, [{"id": PLAYER_KEY, "pos": pos, "alive": true}]))
	_handle_puzzle(_puzzle.step({PLAYER_KEY: pos}, []))
	_calm_due()


func _on_altar_changed(altar_id: String, lit: bool) -> void:
	if altar_id == ALTAR_2_ID and lit:
		_handle(_director.fire("altar_2"))


func _on_mission_changed(mission_id: String, state: String) -> void:
	if mission_id == MissionIds.M03 and state == MissionIds.STATE_COMPLETED:
		_mark(ITEM_THREE_CHANNELS)


func _handle(events: Array[Dictionary]) -> void:
	for ev in events:
		match str(ev.get("type", "")):
			"encounter_started":
				_started[str(ev["encounter_id"])] = _clock
				print("[templo] encontro começou: %s" % str(ev["encounter_id"]))
			"encounter_cleared":
				print("[templo] encontro acalmado: %s" % str(ev["encounter_id"]))
				_mark(str(ev["encounter_id"]))


func _handle_puzzle(events: Array[Dictionary]) -> void:
	for ev in events:
		_stones.apply_event(ev)
		match str(ev.get("type", "")):
			"sequence_step":
				print("[templo] pedra %s (%d/%d)" % [str(ev["stone"]), int(ev["progress"]), STONE_ORDER.size()])
			"sequence_reset":
				print("[templo] ordem errada; as faces recomeçam")
			"puzzle_solved":
				print("[templo] faces resolvidas")
				_mark(ITEM_FACES)


## Demonstração: acalma cada encontro depois de CALM_AFTER_SECONDS desde que começou (como no cenário de encontro).
func _calm_due() -> void:
	for encounter_id in _started.keys():
		if _calmed.has(encounter_id) or _clock - float(_started[encounter_id]) < CALM_AFTER_SECONDS:
			continue
		_calmed[encounter_id] = true
		for entry in _director.entries():
			if entry["encounter_id"] == encounter_id and not entry["dead"]:
				(entry["enemy"] as Variant).take_damage(100000)


func _mark(item_id: String) -> void:
	if _completed or not _completion.mark(item_id):
		return
	_completed = true
	print("[templo] ilha completa: o templo está concluído")
	EventBus.island_completed.emit(GameConst.ISLAND_TEMPLO)
