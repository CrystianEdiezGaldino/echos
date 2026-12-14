class_name CenaTeste
extends "res://main.gd"
## Cena de teste padrão (regra 10): mecânicas, combate, diálogo e missões são demonstrados, testados e
## gravados aqui, nunca na cena de produção. Herda main.gd: mesmo servidor, mesmo cliente, mesma
## apresentação. Diferenças: a arte da sala de prova é escondida e entra um chão neutro com grade leve;
## um cenário escolhido por argumento monta o estado inicial (servidor) e o roteiro (cliente).
##
## Uso:    godot --path game res://tests/cenas/cena_teste.tscn -- --cenario=<nome> [--personagem=aria|bram|iris]
## Gravar: game/tools/gravar_cena.sh <frente> res://tests/cenas/cena_teste.tscn <segundos> "<texto>" -- --cenario=<nome>
## Cenários: treino, templo, dialogo, ponte, sino (pasta tests/cenas/cenarios). Como acrescentar um: ver README.md.

const FLOOR_SIZE := 80.0
const FLOOR_COLOR := Color("#B9B4A8")
const GRID_COLOR := Color("#9C978B")
const GRID_STEP := 2.0
const GRID_HALF_COUNT := 20
const GRID_LIFT := 0.01
const SCENARIO_ARG := "--cenario="
const DEFAULT_SCENARIO := "treino"
const STATE_SECONDS := 1.0

var scenario: CenaCenario
var arena: ArenaFightSystem   # chefes de arena (Garça, Guardião): só aqui, na cena de teste
var _state_clock := 0.0


func _ready() -> void:
	scenario = CenaCenario.named(_scenario_name())
	print("[cena-teste] cenário %s" % _scenario_name())
	super._ready()


## Servidor solo: depois de subir, o cenário prepara o estado (missões, sala) para quem entrar.
func _start_server(port: int, bind_address: String) -> void:
	super._start_server(port, bind_address)
	if _server != null:
		arena = MatchAssembler.install_arena_fights(_server.session, _chapter["proof"])
		scenario.server_ready(self)


## Luta de arena (Garça, Guardião): vida do chefe e dos personagens no servidor, uma linha por segundo.
func _print_arena() -> void:
	if arena == null or not arena.is_active() or arena.boss() == null:
		return
	var boss := arena.boss()
	var line := "[arena] %s hp=%d/%d sineiros=%d" % [boss.id, int(boss.hp), int(boss.hp_max), arena.summon_count()]
	line += " chefe_pos=%s" % str(boss.position)
	for c in arena.world.players():
		line += " %s=%d%s pos=%s face=%s" % [c.id, int(c.hp), " caido" if c.downed else "", str(c.position), str(c.facing)]
	print(line)


## Mundo: a sala de prova (placa, portão e corpo do Cervo, criados pelo presenter) fica; a arte da sala
## some e entra um chão neutro com grade leve.
func _build_world() -> void:
	super._build_world()
	_hide_room_art(_presenter.get_parent())
	add_child(_neutral_floor())
	_use_cervo_model()
	scenario.build(self)


## Só na cena de teste: o Cervo provisório vira o modelo animado (MOB_CervoMare.glb).
func _use_cervo_model() -> void:
	for child in get_children():
		if child is CervoPresenter:
			(child as CervoPresenter).use_model(load(CervoModelView.MODEL_PATH) as PackedScene)
			return
	push_error("cena de teste: CervoPresenter não encontrado")


## Esconde a malha da sala (piso, paredes, enfeites). Não mexe em filhos do presenter: são o que o jogo usa.
func _hide_room_art(node: Node) -> void:
	for child in node.get_children():
		if child == _presenter:
			continue
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false
		_hide_room_art(child)


func _neutral_floor() -> Node3D:
	var root := Node3D.new()
	root.name = "ChaoNeutro"
	var floor_node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(FLOOR_SIZE, FLOOR_SIZE)
	floor_node.mesh = plane
	floor_node.material_override = _flat_material(FLOOR_COLOR, false)
	root.add_child(floor_node)
	var grid := MeshInstance3D.new()
	grid.mesh = _grid_mesh()
	grid.material_override = _flat_material(GRID_COLOR, true)
	root.add_child(grid)
	return root


func _grid_mesh() -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	var reach := GRID_STEP * GRID_HALF_COUNT
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(-GRID_HALF_COUNT, GRID_HALF_COUNT + 1):
		var v := GRID_STEP * float(i)
		mesh.surface_add_vertex(Vector3(v, GRID_LIFT, -reach))
		mesh.surface_add_vertex(Vector3(v, GRID_LIFT, reach))
		mesh.surface_add_vertex(Vector3(-reach, GRID_LIFT, v))
		mesh.surface_add_vertex(Vector3(reach, GRID_LIFT, v))
	mesh.surface_end()
	return mesh


static func _flat_material(color: Color, unshaded: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


static func _scenario_name() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SCENARIO_ARG):
			return arg.substr(SCENARIO_ARG.length())
	return DEFAULT_SCENARIO


## Liga um roteiro de demonstração ao jogador local (cenário chama em build).
func run_script(steps: Array) -> void:
	_local.demo = CenaRoteiro.new(steps, _dialogue)


## Estado do servidor a cada segundo (travessia da ponte, arena, M04 e M05 do jogador solo), para a
## verificação headless junto com a trilha de posição do roteiro. Só lê; não muda nada.
func _process(delta: float) -> void:
	super._process(delta)
	_state_clock += delta
	if _state_clock < STATE_SECONDS:
		return
	_state_clock = 0.0
	_print_state()


func _print_state() -> void:
	_print_arena()
	if _server == null or _chapter.is_empty():
		return
	var cervo: CervoSystem = _chapter["cervo"]
	var missions: MissionSystem = _chapter["missions"]
	var pids := _server.session.players.keys()
	var m04 := "-"
	var m05 := "-"
	if not pids.is_empty():
		m04 = str(missions.state_of(str(pids[0]), MissionIds.M04))
		m05 = str(missions.state_of(str(pids[0]), MissionIds.M05))
	var boss := cervo.boss()
	var boss_txt := "-" if boss == null else "%d/%d fase=%d" % [boss.hp, boss.hp_max, boss.phase]
	if not pids.is_empty() and boss != null:
		var pc = cervo.world.get_combatant(str(pids[0]))
		if pc != null:
			boss_txt += " boss=%s jog=%s face=%s" % [str(boss.position), str(pc.position), str(pc.facing)]
	print("[estado] ponte_atravessada=%s arena=%s M04=%s M05=%s chefe=%s" % [cervo.crossed(), cervo.engaged(), m04, m05, boss_txt])
