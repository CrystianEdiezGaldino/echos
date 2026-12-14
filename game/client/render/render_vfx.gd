class_name RenderVfx
extends Node3D
## Fachada dos efeitos em flipbook. Escuta o EventBus e oferece a API para o que ainda não tem sinal
## (técnicas, despertar, estados, inimigos, coleta). Quem monta a cena do jogo instancia UM nó:
##   add_child(RenderVfx.new())
## Não decide regra: só apresenta o que o servidor confirmou. Sinais sem posição (altar, sino, dummy)
## usam a âncora registrada com set_anchor(id, posicao), que a apresentação chama com a posição do objeto.

const EFFECT_HIT := "golpe-acerto"
const EFFECT_HIT_STRONG := "golpe-acerto-forte"
const EFFECT_TIMER := "tempo-aviso"
const EFFECT_ECHO_ON := "eco-ativar"
const EFFECT_ECHO_TRAIL := "eco-rastro"
const EFFECT_ALTAR_ON := "altar-ativar"
const EFFECT_ALTAR_LIT := "altar-aceso"
const EFFECT_BELL := "sino-toque"
const EFFECT_LEVEL := "nivel-subir"
const WARNING_FAULT := "perigo-faixa"
const WARNING_CIRCLE := "perigo-circulo"
const WARNING_RING := "perigo-anel"
const TRAIL_MARK_STEP := 6            # uma marca do rastro a cada 6 passos do eco (0,2 s a 30 Hz)
const LEVEL_KEY := "level"            # chave do resumo de recompensa que indica subida de nível
const WARNING_MIN_TIME := 0.01

var bus: Node                         # injetável em testes; por padrão /root/EventBus
var flipbook: RenderFlipbook

var _local_id := ""
var _local_player: Node3D
var _anchors: Dictionary = {}         # id -> Vector3
var _warnings: Dictionary = {}        # warning_id -> handle
var _echo_trails: Dictionary = {}     # echo_id -> {path, index, elapsed}
var _chained: Dictionary = {}         # handle do clipe de entrada -> {nome, posicao, dono}
var _loops: Dictionary = {}           # dono (altar) -> handle do laço
var _follows: Dictionary = {}         # handle -> {alvo: nó que o efeito acompanha, altura: m acima dele}
var _dummy_hp: Dictionary = {}        # dummy_id -> último hp visto


func _ready() -> void:
	flipbook = RenderFlipbook.new()
	add_child(flipbook)
	flipbook.playback_finished.connect(_on_playback_finished)
	if bus == null:
		bus = get_node_or_null("/root/EventBus")
	if bus != null:
		_connect_bus()


func _process(delta: float) -> void:
	_tick_trails(delta)
	_tick_follows()


# --- API para quem não tem sinal ---

## Toca um efeito do catálogo na posição (mundo). Devolve o handle; 0 se o nome não existe.
func play(nome: String, posicao: Vector3, direcao: Vector3 = Vector3.RIGHT, opcoes: Dictionary = {}) -> int:
	return flipbook.play(nome, posicao, direcao, opcoes)


## Efeito preso a um nó (estados: queimando, molhado, lento, atordoado, corrupção, fortalecido, marcado).
## Laço até stop(). A altura do efeito no catálogo (altura_m) soma-se à posição do alvo: a marca fica sobre a cabeça.
func attach(nome: String, alvo: Node3D, opcoes: Dictionary = {}) -> int:
	var laco_opcoes := opcoes.duplicate()
	if not laco_opcoes.has("laco"):
		laco_opcoes["laco"] = true
	var altura := _height_of(nome)
	var handle := flipbook.play(nome, alvo.global_position + Vector3.UP * altura, Vector3.RIGHT, laco_opcoes)
	if handle != RenderFlipbook.NO_HANDLE:
		_follows[handle] = {"alvo": alvo, "altura": altura}
	return handle


func stop(handle: int) -> void:
	_follows.erase(handle)
	flipbook.stop(handle)


## Técnica pela fase: play_ability("mare_arco", "lancar", origem, direcao). Fases: lancar, impacto,
## despertar, explosao, vapor. Devolve o handle; 0 se a fase não tiver efeito.
func play_ability(ability_id: String, fase: String, origem: Vector3, direcao: Vector3) -> int:
	var nome := RenderVfxCatalog.effect_for_ability(ability_id, fase)
	if nome.is_empty():
		return RenderFlipbook.NO_HANDLE
	return play(nome, origem, direcao)


## Registra onde fica um objeto que os sinais citam só pelo id (altar, sino, dummy).
func set_anchor(anchor_id: String, posicao: Vector3) -> void:
	_anchors[anchor_id] = posicao


# --- Ligação com o EventBus ---

func _connect_bus() -> void:
	bus.connect("local_player_ready", _on_local_player_ready)
	bus.connect("danger_warning", _on_danger_warning)
	bus.connect("danger_cleared", _on_danger_cleared)
	bus.connect("expedition_timer_warning", _on_timer_warning)
	bus.connect("echo_spawned", _on_echo_spawned)
	bus.connect("echo_removed", _on_echo_removed)
	bus.connect("altar_state_changed", _on_altar_state_changed)
	bus.connect("bell_state_changed", _on_bell_state_changed)
	bus.connect("player_damaged", _on_player_damaged)
	bus.connect("training_dummy_changed", _on_training_dummy_changed)
	bus.connect("reward_summary", _on_reward_summary)


func _on_local_player_ready(player_id: String, node: Node3D) -> void:
	_local_id = player_id
	_local_player = node


## Perigo: faixa e círculo/anel acompanham a forma e duram `duration`. Cone fica só com o shader de RenderSignalFx.
func _on_danger_warning(warning_id: String, _kind: String, area: Dictionary, duration: float) -> void:
	_stop_warning(warning_id)
	var spec := warning_spec(area)
	if spec.is_empty():
		return
	var opcoes: Dictionary = spec["opcoes"]
	opcoes["laco"] = true
	opcoes["vida"] = maxf(duration, WARNING_MIN_TIME)
	_warnings[warning_id] = play(spec["nome"], spec["posicao"], spec["direcao"], opcoes)


func _on_danger_cleared(warning_id: String) -> void:
	_stop_warning(warning_id)


func _on_timer_warning(_seconds_left: float) -> void:
	_play_at_local(EFFECT_TIMER)


## Eco confirmado: a silhueta sai do ponto de partida (eco-ativar) e deixa marcas ao longo do caminho.
func _on_echo_spawned(echo_id: String, _owner_id: String, path: PackedVector3Array, _start_time: float) -> void:
	_echo_trails.erase(echo_id)
	if path.is_empty():
		return
	play(EFFECT_ECHO_ON, path[0])
	_echo_trails[echo_id] = {"path": path, "index": 0, "elapsed": 0.0}


func _on_echo_removed(echo_id: String) -> void:
	_echo_trails.erase(echo_id)


## Altar aceso: primeiro acende (altar-ativar), depois fica em laço (altar-aceso). Apagar encerra tudo.
func _on_altar_state_changed(altar_id: String, lit: bool) -> void:
	_stop_altar(altar_id)
	if not lit:
		return
	var posicao = _anchor_or_warn(altar_id)
	if posicao == null:
		return
	var handle := play(EFFECT_ALTAR_ON, posicao)
	if handle != RenderFlipbook.NO_HANDLE:
		_chained[handle] = {"nome": EFFECT_ALTAR_LIT, "posicao": posicao, "dono": altar_id}


func _on_bell_state_changed(bell_id: String, _enabled: bool, rung: bool) -> void:
	if not rung:
		return
	var posicao = _anchor_or_warn(bell_id)
	if posicao != null:
		play(EFFECT_BELL, posicao)


func _on_player_damaged(player_id: String, _amount: int, _source_id: String) -> void:
	if player_id == _local_id:
		_play_at_local(EFFECT_HIT)


func _on_training_dummy_changed(dummy_id: String, pos: Vector3, hp: int, hp_max: int) -> void:
	var antes := int(_dummy_hp.get(dummy_id, hp_max))
	_dummy_hp[dummy_id] = hp
	if hp < antes:
		play(EFFECT_HIT, pos)


## Subida de nível: o resumo de recompensa ainda não traz nível (ver relatório). Quando trouxer a chave LEVEL_KEY, toca.
func _on_reward_summary(summary: Dictionary) -> void:
	if summary.has(LEVEL_KEY):
		_play_at_local(EFFECT_LEVEL)


func _on_playback_finished(handle: int) -> void:
	if not _chained.has(handle):
		return
	var proximo: Dictionary = _chained[handle]
	_chained.erase(handle)
	var dono := str(proximo["dono"])
	_stop_loop(dono)
	_loops[dono] = flipbook.play(str(proximo["nome"]), proximo["posicao"], Vector3.RIGHT, {"laco": true})


# --- Internos ---

## Especificação do efeito de perigo para cada forma. Vazio para cone (fica com o shader) ou área inválida.
static func warning_spec(area: Dictionary) -> Dictionary:
	var forma := String(area.get("shape", ""))
	if forma == RenderAreaMapper.SHAPE_RECT:
		var comprimento := float(area.get("length", 0.0))
		var largura := float(area.get("width", 0.0))
		if comprimento <= 0.0 or largura <= 0.0:
			return {}
		return {"nome": WARNING_FAULT, "posicao": area.get("origin", Vector3.ZERO), "direcao": area.get("dir", Vector3.RIGHT),
			"opcoes": {"tamanho": Vector2(comprimento, largura)}}
	if forma == RenderAreaMapper.SHAPE_RING:
		var externo := float(area.get("outer_radius", 0.0))
		var interno := float(area.get("inner_radius", 0.0))
		if externo <= 0.0:
			return {}
		var nome := WARNING_CIRCLE if interno <= 0.0 else WARNING_RING
		return {"nome": nome, "posicao": area.get("center", Vector3.ZERO), "direcao": Vector3.RIGHT,
			"opcoes": {"tamanho": Vector2.ONE * externo * 2.0}}
	return {}


func _tick_trails(delta: float) -> void:
	for echo_id in _echo_trails.keys():
		var trail: Dictionary = _echo_trails[echo_id]
		trail["elapsed"] = float(trail["elapsed"]) + delta
		var path: PackedVector3Array = trail["path"]
		var alcancado := mini(int(float(trail["elapsed"]) * GameConst.SIM_RATE), path.size() - 1)
		while int(trail["index"]) <= alcancado:
			var i := int(trail["index"])
			if i % TRAIL_MARK_STEP == 0:
				play(EFFECT_ECHO_TRAIL, path[i], Vector3.RIGHT, {"laco": false})
			trail["index"] = i + 1
		if int(trail["index"]) >= path.size():
			_echo_trails.erase(echo_id)


func _tick_follows() -> void:
	for handle in _follows.keys():
		var seguido: Dictionary = _follows[handle]
		var alvo = seguido["alvo"]
		if not is_instance_valid(alvo) or not flipbook.is_active(handle):
			_follows.erase(handle)
			continue
		flipbook.move(handle, (alvo as Node3D).global_position + Vector3.UP * float(seguido["altura"]))


func _height_of(nome: String) -> float:
	if not flipbook.catalog.has(nome):
		return 0.0
	return float(flipbook.catalog[nome].get("altura", 0.0))


func _play_at_local(nome: String) -> void:
	if not is_instance_valid(_local_player):
		return  # o jogador local ainda não entrou na cena: nada a mostrar
	play(nome, _local_player.global_position)


func _anchor_or_warn(anchor_id: String) -> Variant:
	if _anchors.has(anchor_id):
		return _anchors[anchor_id]
	push_warning("RenderVfx: sem âncora para '%s'; a apresentação deve chamar set_anchor" % anchor_id)
	return null


func _stop_warning(warning_id: String) -> void:
	if _warnings.has(warning_id):
		flipbook.stop(int(_warnings[warning_id]))
		_warnings.erase(warning_id)


func _stop_loop(dono: String) -> void:
	if _loops.has(dono):
		flipbook.stop(int(_loops[dono]))
		_loops.erase(dono)


func _stop_altar(altar_id: String) -> void:
	_stop_loop(altar_id)
	for handle in _chained.keys():
		if _chained[handle]["dono"] == altar_id:
			flipbook.stop(handle)
			_chained.erase(handle)
