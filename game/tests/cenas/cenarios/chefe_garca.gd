extends CenaCenario
## Cenário "chefe_garca": Garça de Cinza lutando de verdade na sala de prova. O combate é do servidor
## (ArenaFightSystem, com a IA de server/ai/ai_garca_de_cinza.gd): golpes, dano no jogador e no chefe,
## derrota e reinício. A cena só mostra o que o servidor decide, na arena blocada (world/arenas/garca_de_cinza.tscn).
## Fumaça abaixo de metade da vida: o dano é bloqueado até as duas válvulas (chaminés no chão) estarem abertas.
## Roteiro: o jogador entra, anda até perto da Garça e golpeia, esquivando de um lado para o outro.

const ARENA := "res://world/arenas/garca_de_cinza.tscn"
const SEED := 2026
const START_FRACTION := 0.55     # demonstração: começa abaixo de metade da vida, para a fumaça aparecer cedo
const ENTRY := Vector3(0.0, 0.0, 5.0)
const FIGHT_STAND := Vector3(0.0, 0.0, 1.2)   # a 2,2 m da Garça: dentro do golpe básico (2,5 m)
const ROUNDS := 14
const ROUND_SECONDS := 1.2
const PUFF_COUNT := 6
const PUFF_RING := 1.6
const PUFF_RADIUS := 1.1
const PUFF_SPIN := 0.6
const PUFF_PULSE := 0.15
const PUFF_COLOR := Color(0.75, 0.75, 0.78, 0.45)
const PUFF_HEIGHT := 1.0
const OPEN_COLOR := Color("#8FD6A0")

var _cena: CenaTeste
var _demo: ChefeDemo
var _root: Node3D
var _base_y := 0.0
var _puffs: Array[MeshInstance3D] = []
var _painted: Dictionary = {}


func server_ready(cena: CenaTeste) -> void:
	cena.arena.start(ArenaFightSystem.GARCA, SEED)
	var boss := cena.arena.boss()
	cena.arena.world.get_combatant(boss.id).hp = float(boss.hp_max) * START_FRACTION


func build(cena: CenaTeste) -> void:
	_cena = cena
	_root = ChefeDemo.abrir_arena(cena, ARENA)
	if _root == null:
		return
	var chefe := ChefeDemo.marca(_root, "Chefe")
	_base_y = chefe.y
	_demo = ChefeDemo.new()
	cena.add_child(_demo)
	_demo.acompanhar(Callable(self, "_pos_chefe"), chefe.y, "Garça de Cinza")
	_demo.tick_hook = Callable(self, "_ao_tick")
	_puffs = _build_puffs(_demo)
	cena.run_script(_steps())


func _steps() -> Array:
	var steps: Array = [
		{"log": "garca: o jogador entra na sala de prova"},
		{"walk": ENTRY},
		{"walk": FIGHT_STAND},
	]
	var side := 1.0
	for i in ROUNDS:
		steps.append({"attack_at": Callable(self, "_pos_chefe")})
		steps.append({"wait": ROUND_SECONDS})
		steps.append({"dodge": Vector2(side, 0.0)})
		steps.append({"wait": ROUND_SECONDS})
		side = -side
	return steps


func _boss() -> AiGarcaDeCinza:
	return _cena.arena.boss() as AiGarcaDeCinza


func _pos_chefe() -> Vector3:
	var boss := _boss()
	return ArenaFightSystem.GARCA_START if boss == null else boss.position


## Válvula aberta pinta a chaminé de verde; a fumaça segue o estado da IA no servidor.
func _ao_tick(sim_time: float) -> void:
	var boss := _boss()
	if boss == null:
		return
	_pinta_valvulas(boss)
	var fumaca := boss.smoke_active()
	var centro := Vector3(boss.position.x, _base_y + PUFF_HEIGHT, boss.position.z)
	for i in _puffs.size():
		var angle := PUFF_SPIN * sim_time + TAU * float(i) / float(PUFF_COUNT)
		var pulse := 1.0 + PUFF_PULSE * sin(sim_time * 2.0 + float(i))
		_puffs[i].visible = fumaca
		_puffs[i].position = centro + Vector3(cos(angle) * PUFF_RING, 0.0, sin(angle) * PUFF_RING)
		_puffs[i].scale = Vector3.ONE * pulse


func _pinta_valvulas(boss: AiGarcaDeCinza) -> void:
	for i in boss.valves.valves.size():
		var valve := boss.valves.valves[i]
		if not valve.open or _painted.has(i):
			continue
		_painted[i] = true
		var chamine := _root.find_child("Chamine%d" % (i + 1), false, false) as Node3D
		if chamine == null:
			continue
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
