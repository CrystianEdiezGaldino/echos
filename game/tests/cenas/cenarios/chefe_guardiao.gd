extends CenaCenario
## Cenário "chefe_guardiao": Guardião do Eclipse lutando de verdade na sala de prova. O combate é do servidor
## (ArenaFightSystem, com a IA de server/ai/ai_guardiao_eclipse.gd): espelho, chifre, avanço, anel com placa
## dupla, sineiros na fase 3, dano no jogador e no chefe, derrota e reinício. A cena só mostra o que o servidor
## decide, na arena blocada (world/arenas/guardiao_eclipse.tscn).
## Roteiro: o jogador vai à placa B e segura; o eco copia essa espera e fica na placa B; o jogador vai à placa A.
## Com as duas placas ocupadas (pessoa e eco), o anel é interrompido. Depois o jogador segue o chefe ao vivo
## (passo "follow"), dá dois golpes com a mira no chefe (passo "attack_at") e recua para longe (passo "dodge_from").
## Demonstração: o chefe começa com 55% da vida, na fase 2, para o anel aparecer cedo. O jogador comum não aguenta
## a luta inteira: o vídeo termina antes da queda (ver Historico/README.md).

const ARENA := "res://world/arenas/guardiao_eclipse.tscn"
const SEED := 2026
const START_FRACTION := 0.55
const ENTRY := Vector3(0.0, 0.0, 5.0)
const PLATE_A := Vector3(-5.0, 0.0, 2.5)
const PLATE_B := Vector3(5.0, 0.0, 2.5)
const ECHO_WAIT := 4.5            # o eco copia os 4 s de espera do jogador na placa B
const PLATE_WAIT := 8.0           # tempo com as duas placas ocupadas (a interrupção do anel acontece aqui)
const FIGHT_REACH := 1.8           # m: a corrente do básico alcança 2,5 m; o jogador segue o chefe até ficar aqui
const SWING_SECONDS := 0.4        # um golpe da corrente a cada 0,4 s
const SWINGS_PER_ROUND := 2       # dois golpes, depois recua para fora do alcance dos golpes de perto
const ROUNDS := 3
const ROUND_SECONDS := 1.0
const TILE_PREFIX := "Azulejo_"
const TINT := {1: Color("#C9CBD6"), 2: Color("#E6D9A8"), 3: Color("#5C6EA8")}

var _cena: CenaTeste
var _demo: ChefeDemo
var _root: Node3D
var _tiles: Array[MeshInstance3D] = []
var _fase_pintada := 0


func server_ready(cena: CenaTeste) -> void:
	cena.arena.start(ArenaFightSystem.GUARDIAO, SEED)
	var boss := cena.arena.boss()
	cena.arena.world.get_combatant(boss.id).hp = float(boss.hp_max) * START_FRACTION


func build(cena: CenaTeste) -> void:
	_cena = cena
	_root = ChefeDemo.abrir_arena(cena, ARENA)
	if _root == null:
		return
	var chefe := ChefeDemo.marca(_root, "Chefe")
	_tiles = _azulejos(_root)
	_demo = ChefeDemo.new()
	cena.add_child(_demo)
	_demo.acompanhar(Callable(self, "_pos_chefe"), chefe.y, "Guardião do Eclipse")
	_demo.tick_hook = Callable(self, "_ao_tick")
	cena.run_script(_steps())


func _steps() -> Array:
	var steps: Array = [
		{"log": "guardiao: o jogador vai à placa B e segura"},
		{"walk": ENTRY},
		{"walk": PLATE_B},
		{"wait": ECHO_WAIT},
		{"log": "guardiao: aperta V; o eco copia a espera e fica na placa B"},
		{"press": "echo"},
		{"walk": PLATE_A},
		{"log": "guardiao: as duas placas ocupadas (pessoa e eco) interrompem o anel"},
		{"wait": PLATE_WAIT},
		{"log": "guardiao: demonstração, o chefe começa com 55% de PV (atalho do cenário; não é a regra)"},
	]
	for i in ROUNDS:
		steps.append({"follow": Callable(self, "_pos_chefe"), "reach": FIGHT_REACH})
		for swing in SWINGS_PER_ROUND:
			steps.append({"attack_at": Callable(self, "_pos_chefe")})
			steps.append({"wait": SWING_SECONDS})
		steps.append({"dodge_from": Callable(self, "_pos_chefe")})
		steps.append({"wait": ROUND_SECONDS})
	return steps


func _boss() -> AiGuardiaoDoEclipse:
	return _cena.arena.boss() as AiGuardiaoDoEclipse


func _pos_chefe() -> Vector3:
	var boss := _boss()
	return ArenaFightSystem.GUARDIAO_START if boss == null else boss.position


## Os azulejos mudam de cor com a fase do chefe no servidor.
func _ao_tick(_sim_time: float) -> void:
	var boss := _boss()
	if boss == null or boss.phase == _fase_pintada:
		return
	_fase_pintada = boss.phase
	var cor: Color = TINT.get(_fase_pintada, TINT[1])
	for tile in _tiles:
		(tile.material_override as StandardMaterial3D).albedo_color = cor


static func _azulejos(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in root.get_children():
		if str(child.name).begins_with(TILE_PREFIX) and child is MeshInstance3D:
			out.append(child as MeshInstance3D)
	return out
