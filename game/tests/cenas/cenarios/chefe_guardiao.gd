extends CenaCenario
## Cenário "chefe_guardiao": Guardião do Eclipse na arena da Torre (terreno que muda).
## Roteiro de demonstração, no tempo da simulação:
##   0 s     o jogador vai à placa A (x -5, z 2,5)
##   3 s     avanço para a direita: o espelho repete o trecho 1,5 s depois, na faixa de 8 x 2 m
##   12 s    a vida cai para 60%: fase 2 (Três placas). Os azulejos mudam de cor
##   27 s    o anel chega: o eco sobe na placa B; com o jogador na A, as duas placas interrompem o anel
##   40 s    a vida cai para 25%: fase 3 (Sineiros). Chamados a cada 20 s e avanço duplo
## Os golpes não ferem o jogador nesta cena (o chefe não tem combate no servidor da cena de teste):
## o que se mostra são avisos, áreas, fases e chamados. A IA é a de server/ai/ai_guardiao_eclipse.gd.

const ARENA := "res://world/arenas/guardiao_eclipse.tscn"
const SEED := 2026
const COR_CHEFE := Color("#8C7FA8")
const PHASE_2_AT := 12.0
const PHASE_3_AT := 40.0
const PHASE_2_DAMAGE := 1920     # 40% de 4800: vida 2880 (60%)
const PHASE_3_DAMAGE := 1680     # vida 1200 (25%)
const PLAYER_START := Vector3(-5.0, 0.0, 2.5)
const DASH_INPUT := Vector2(1.0, 0.0)
const DASH_AT := 3.0
const BACK_TO_PLATE_AT := 11.0
const END_AT := 95.0
const ECHO_AWAY := Vector3(0.0, 0.0, 6.0)
const PLAYER_ID := "jogador"
const ECHO_ID := "eco"
const RING_PREFIX := "guardiao_eclipse_anel"
const TILE_PREFIX := "Azulejo_"
const TINT := {1: Color("#C9CBD6"), 2: Color("#E6D9A8"), 3: Color("#5C6EA8")}

var _cena: CenaTeste
var _demo: ChefeDemo
var _boss: AiGuardiaoDoEclipse
var _placa_b := Vector3.ZERO
var _echo_pos := ECHO_AWAY
var _tiles: Array[MeshInstance3D] = []


func build(cena: CenaTeste) -> void:
	_cena = cena
	var root := ChefeDemo.abrir_arena(cena, ARENA)
	if root == null:
		return
	var chefe := ChefeDemo.marca(root, "Chefe")
	var placa_a := ChefeDemo.marca(root, "Placa_A")
	_placa_b = ChefeDemo.marca(root, "Placa_B")
	_tiles = _azulejos(root)
	_boss = AiGuardiaoDoEclipse.new(chefe, SEED, [placa_a, _placa_b])
	_demo = ChefeDemo.new()
	cena.add_child(_demo)
	_demo.comandar(_boss, Callable(self, "_alvos"), chefe.y, "Guardião do Eclipse")
	_demo.phase_hook = Callable(self, "_ao_trocar_fase")
	_demo.events_hook = Callable(self, "_ao_eventos")
	_demo.agendar(PHASE_2_AT, Callable(self, "_para_fase_2"))
	_demo.agendar(PHASE_3_AT, Callable(self, "_para_fase_3"))
	cena.run_script(_steps())


func _steps() -> Array:
	return [
		{"log": "guardiao: jogador na placa A"},
		{"walk": PLAYER_START},
		{"wait": DASH_AT},
		{"log": "guardiao: avanço para a direita; o espelho repete o trecho"},
		{"dodge": DASH_INPUT},
		{"wait": BACK_TO_PLATE_AT - DASH_AT},
		{"log": "guardiao: volta à placa A para o anel"},
		{"walk": PLAYER_START},
		{"wait": END_AT - BACK_TO_PLATE_AT},
	]


## Alvos da IA: o jogador (do servidor, pela previsão local) e o eco, que sobe na placa B quando o anel é anunciado.
func _alvos() -> Array:
	var player_pos := PLAYER_START
	if _cena != null and _cena._local != null:
		player_pos = _cena._local.prediction.sim.position
	return [
		{"id": PLAYER_ID, "pos": player_pos, "alive": true},
		{"id": ECHO_ID, "pos": _echo_pos, "alive": true, "eco": true},
	]


func _para_fase_2() -> void:
	_demo.entregar(_boss.take_damage(PHASE_2_DAMAGE))


func _para_fase_3() -> void:
	_demo.entregar(_boss.take_damage(PHASE_3_DAMAGE))


## Anel anunciado: o eco sobe na placa B. Anel encerrado: o eco volta para longe.
func _ao_eventos(events: Array) -> void:
	for ev in events:
		var tipo := str(ev.get("type", ""))
		if tipo == "warning" and str(ev.get("kind", "")) == RING_PREFIX:
			_echo_pos = _placa_b
		elif tipo == "warning_cleared" and _echo_pos == _placa_b:
			_echo_pos = ECHO_AWAY


func _ao_trocar_fase(fase: int) -> void:
	var cor: Color = TINT.get(fase, TINT[1])
	for tile in _tiles:
		(tile.material_override as StandardMaterial3D).albedo_color = cor


static func _azulejos(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in root.get_children():
		if str(child.name).begins_with(TILE_PREFIX) and child is MeshInstance3D:
			out.append(child as MeshInstance3D)
	return out
