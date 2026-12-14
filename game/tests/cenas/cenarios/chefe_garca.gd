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
const VALVE_A_STAND := Vector3(-4.0, 0.0, -2.0)   # perto da válvula A (-7, 0, -4), dentro dos 6 m do alcance
const VALVE_B_STAND := Vector3(4.0, 0.0, 2.0)     # perto da válvula B (7, 0, 4)
const VALVE_HOLD_SECONDS := 2.6                   # 2 s de permanência, com folga
const CALM_HIT_PV := 1                            # demonstração: o próximo golpe leva a zero
const CALM_ROUNDS := 3
const CALM_HOLD_SECONDS := 3.2                    # 2,5 s de E segurado, com folga
const GLOW_COLOR := Color("#F6E7B8")              # ponto claro do peito
const GLOW_OFFSET := Vector3(0.0, 1.2, 0.5)

var _cena: CenaTeste
var _demo: ChefeDemo
var _root: Node3D
var _base_y := 0.0
var _puffs: Array[MeshInstance3D] = []
var _painted: Dictionary = {}
var _calm_logged := false
var _defeat_logged := false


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
	var brilho := ChefeBrilho.new()
	brilho.name = "PontoClaro"
	brilho.configurar(AiGarcaDeCinza.DEF_ID, GLOW_COLOR, GLOW_OFFSET, Callable(self, "_pos_chefe"))
	cena.add_child(brilho)
	cena.run_script(_steps())


## Luta com a fumaça (rodadas), as duas válvulas abertas pelo jogador, e o último golpe com o gesto final.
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
	steps.append_array(_valve_steps())
	steps.append_array(_calm_steps())
	return steps


## A fumaça só some com as duas válvulas abertas: o jogador segura cada uma por 2 s, de pé perto dela.
func _valve_steps() -> Array:
	return [
		{"log": "garca: a fumaça só se dissipa com as duas válvulas"},
		{"walk": VALVE_A_STAND},
		{"wait": VALVE_HOLD_SECONDS},
		{"walk": VALVE_B_STAND},
		{"wait": VALVE_HOLD_SECONDS},
		{"walk": FIGHT_STAND},
	]


## Último golpe de demonstração; a Garça para. O gesto final é segurar E perto dela.
func _calm_steps() -> Array:
	var steps: Array = [
		{"log": "garca: último golpe de demonstração"},
		{"do": Callable(self, "_fixa_pv").bind(CALM_HIT_PV)},
	]
	for i in CALM_ROUNDS:
		steps.append({"attack_at": Callable(self, "_pos_chefe")})
		steps.append({"wait": ROUND_SECONDS})
	steps.append({"until": Callable(self, "_acalmada")})
	steps.append({"log": "garca: acalmada; o objetivo é limpar a cinza do peito"})
	steps.append({"press": "interact"})
	steps.append({"wait": CALM_HOLD_SECONDS})
	steps.append({"log": "garca: gesto final feito"})
	return steps


func _acalmada() -> bool:
	return _cena.arena.is_calming()


## Fixa os PV da Garça na apresentação de demonstração: a diferença vira dano na IA, como em todo golpe.
func _fixa_pv(pv: float) -> void:
	var boss := _boss()
	if boss == null:
		return
	var combatant := _cena.arena.world.get_combatant(boss.id)
	if combatant != null:
		combatant.hp = pv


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
	_registra_marcos()
	var fumaca := boss.smoke_active()
	var centro := Vector3(boss.position.x, _base_y + PUFF_HEIGHT, boss.position.z)
	for i in _puffs.size():
		var angle := PUFF_SPIN * sim_time + TAU * float(i) / float(PUFF_COUNT)
		var pulse := 1.0 + PUFF_PULSE * sin(sim_time * 2.0 + float(i))
		_puffs[i].visible = fumaca
		_puffs[i].position = centro + Vector3(cos(angle) * PUFF_RING, 0.0, sin(angle) * PUFF_RING)
		_puffs[i].scale = Vector3.ONE * pulse


## Linhas de verificação headless: acalmada (a luta para, o E segurado solta) e derrotada (depois do gesto).
func _registra_marcos() -> void:
	if not _calm_logged and _cena.arena.is_calming():
		_calm_logged = true
		print("%s garca: acalmada, aguarda o E segurado" % ChefeDemo.LOG_PREFIX)
	if not _defeat_logged and _cena.arena.is_defeated():
		_defeat_logged = true
		print("%s garca: derrotada depois do gesto final" % ChefeDemo.LOG_PREFIX)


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
