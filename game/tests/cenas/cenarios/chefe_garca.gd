extends CenaCenario
## Cenário "chefe_garca": Garça de Cinza no ninho da arena (verticalidade: o chefe fica no alto, as válvulas no chão).
## Abaixo de metade da vida há fumaça: o dano é bloqueado até as duas válvulas (chaminés no chão, a 6 m do eco).
## Roteiro, no tempo da simulação:
##   0 s     eco segura a válvula 1 (x -7, z -4); o jogador espera na entrada
##   3 s     um golpe do jogador é bloqueado pela fumaça
##   4 s     o eco passa para a válvula 2 (x 7, z 4); a 1 já está aberta
##   ~6 s    as duas abertas: a fumaça se dissipa e o chefe ataca sem bloqueio
## Os golpes não ferem o jogador nesta cena (o chefe não tem combate no servidor da cena de teste).
## A IA é a de server/ai/ai_garca_de_cinza.gd, sem mudança.

const ARENA := "res://world/arenas/garca_de_cinza.tscn"
const SEED := 2026
const GARCA_HP := 2000           # abaixo de metade de 4200: fumaça ativa
const BLOCKED_AT := 3.0
const BLOCKED_DAMAGE := 60
const ECHO_SWITCH_AT := 4.0
const END_AT := 60.0
const ECHO_OFFSET := Vector3(2.0, 0.0, 0.0)   # 2 m da válvula, dentro dos 6 m
const PUFF_COUNT := 6
const PUFF_RING := 1.6
const PUFF_RADIUS := 1.1
const PUFF_SPIN := 0.6
const PUFF_PULSE := 0.15
const PUFF_COLOR := Color(0.75, 0.75, 0.78, 0.45)
const PUFF_HEIGHT := 1.0
const OPEN_COLOR := Color("#8FD6A0")
const CHAMINE_COR := Color("#7A6A5A")
const COR_CHEFE := Color("#8C7FA8")
const PLAYER_ID := "jogador"
const ECHO_ID := "eco"
const PLAYER_SPOT := Vector3(-3.0, 0.0, 6.0)

var _cena: CenaTeste
var _demo: ChefeDemo
var _boss: AiGarcaDeCinza
var _root: Node3D
var _echo_pos := Vector3.ZERO
var _base_y := 0.0
var _puffs: Array[MeshInstance3D] = []
var _blocked_done := false


func build(cena: CenaTeste) -> void:
	_cena = cena
	_root = ChefeDemo.abrir_arena(cena, ARENA)
	if _root == null:
		return
	var chefe := ChefeDemo.marca(_root, "Chefe")
	_base_y = chefe.y
	var v1 := ChefeDemo.marca(_root, "Valvula_1")
	var v2 := ChefeDemo.marca(_root, "Valvula_2")
	_echo_pos = v1 + ECHO_OFFSET
	_boss = AiGarcaDeCinza.new(chefe, SEED, [v1, v2])
	_boss.hp = GARCA_HP
	_demo = ChefeDemo.new()
	cena.add_child(_demo)
	_demo.comandar(_boss, Callable(self, "_alvos"), chefe.y, "Garça de Cinza")
	_demo.events_hook = Callable(self, "_ao_eventos")
	_demo.tick_hook = Callable(self, "_ao_tick")
	_puffs = _build_puffs(_demo)
	_demo.agendar(BLOCKED_AT, Callable(self, "_golpe_bloqueado"))
	_demo.agendar(ECHO_SWITCH_AT, Callable(self, "_eco_para_valvula_2"))
	cena.run_script([
		{"log": "garca: eco na válvula 1; jogador na entrada da arena"},
		{"walk": PLAYER_SPOT},
		{"wait": END_AT},
	])


## Alvos da IA: o jogador (do servidor, pela previsão local) e o eco sobre a válvula em uso.
func _alvos() -> Array:
	var player_pos := PLAYER_SPOT
	if _cena != null and _cena._local != null:
		player_pos = _cena._local.prediction.sim.position
	return [
		{"id": PLAYER_ID, "pos": player_pos, "alive": true},
		{"id": ECHO_ID, "pos": _echo_pos, "alive": true, "eco": true},
	]


func _golpe_bloqueado() -> void:
	if _blocked_done:
		return
	_blocked_done = true
	_demo.entregar(_boss.take_damage(BLOCKED_DAMAGE))


func _eco_para_valvula_2() -> void:
	_echo_pos = ChefeDemo.marca(_root, "Valvula_2") - ECHO_OFFSET


## Válvula aberta pinta a chaminé de verde; fumaça aparece e some com o estado da IA.
func _ao_eventos(events: Array) -> void:
	for ev in events:
		match str(ev.get("type", "")):
			"valve_opened":
				_pinta_chamine(str(ev["id"]))
			"smoke_started":
				_mostra_fumaca(true)
			"smoke_cleared":
				_mostra_fumaca(false)


func _pinta_chamine(valvula_id: String) -> void:
	var nome := "Chamine%s" % valvula_id.substr(valvula_id.length() - 1)
	var chamine := _root.find_child(nome, false, false) as Node3D
	if chamine == null:
		return
	var malha := chamine.find_child("Malha", false, false) as MeshInstance3D
	if malha != null:
		(malha.material_override as StandardMaterial3D).albedo_color = OPEN_COLOR


func _build_puffs(parent: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for i in PUFF_COUNT:
		var puff := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = PUFF_RADIUS
		sphere.height = PUFF_RADIUS * 2.0
		puff.mesh = sphere
		var m := StandardMaterial3D.new()
		m.albedo_color = PUFF_COLOR
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = m
		puff.visible = false
		parent.add_child(puff)
		out.append(puff)
	return out


func _mostra_fumaca(on: bool) -> void:
	for puff in _puffs:
		puff.visible = on


func _ao_tick(sim_time: float) -> void:
	var centro := Vector3(_boss.position.x, _base_y + PUFF_HEIGHT, _boss.position.z)
	for i in _puffs.size():
		var angle := PUFF_SPIN * sim_time + TAU * float(i) / float(PUFF_COUNT)
		var pulse := 1.0 + PUFF_PULSE * sin(sim_time * 2.0 + float(i))
		_puffs[i].position = centro + Vector3(cos(angle) * PUFF_RING, 0.0, sin(angle) * PUFF_RING)
		_puffs[i].scale = Vector3.ONE * pulse
