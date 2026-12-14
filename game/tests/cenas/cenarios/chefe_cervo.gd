extends "res://tests/cenas/cenarios/ponte.gd"
## Cenário "chefe_cervo": a travessia e a luta do Cervo da Maré na arena de blocagem (world/arenas/cervo_da_mare.tscn).
## É o roteiro da ponte (M01 a M03 feitos pelo servidor, eco cruza a ponte, luta com golpe e esquiva), com a arena
## carregada no lugar da apresentação provisória da ilha. A geometria da arena bate com o servidor
## (GameConst.CERVO_*). A IA e a ligação com o capítulo (CervoSystem) não mudam.
## Efeitos desta arena (só apresentação): a linha de maré no lugar dos muros (LinhaMare), a água rasa
## na fase do anel (CervoAguaRasa) e o ponto claro que se apaga quando o Cervo acalma (ChefeBrilho).
## Gesto final: zero PV acalma o Cervo sem dano; o objetivo vira "Soltar a máscara" e o E segurado perto dele libera.
## Demonstração: a luta começa com 60% de vida (fase 2, o anel e a água) e o último golpe é fixado em 1 PV.

const ARENA := "res://world/arenas/cervo_da_mare.tscn"
const FLAT_MAX_HEIGHT := 0.5   # peças baixas do CervoPresenter (chão, ponte, água); a porta é alta e fica
## A parada da luta fica a 2,2 m do Cervo (alcance do golpe básico é 2,5 m). O roteiro da ponte para a 3,5 m,
## fora do alcance: os golpes erravam e o chefe ficava em 3600/3600.
const FIGHT_STAND := Vector3(0.0, 0.0, 27.8)
const EXTRA_ROUNDS := 8        # rodadas além das quatro do roteiro da ponte (cerca de 20 s a mais de luta)
const AREA := Rect2(-8.0, 16.0, 16.0, 24.0)   # arena sem a ponte: x -8..8, z 16..40
const BRIDGE_PASSAGE := 2.0                   # meia largura da passagem da ponte no lado norte
const WALLS := ["MuroOeste", "MuroLeste", "MuroSul"]   # viram linha de maré: só a malha some, a colisão fica
const FIGHT_START_FRACTION := 0.6   # demonstração: começa na fase 2 (o anel e a água rasa)
const CALM_HIT_PV := 1              # demonstração: o último golpe deixa 1 PV
const CALM_ROUNDS := 3              # golpes até o Cervo cair (o último leva a zero)
const CALM_HOLD_SECONDS := 3.2      # 2,5 s de E segurado, com folga
const GLOW_COLOR := Color("#F6E7B8")
const GLOW_OFFSET := Vector3(0.0, 1.6, 0.9)

var _anunciado := false


func build(cena: CenaTeste) -> void:
	_abrir_arena(cena)
	cena.run_script(_fight_steps(cena))


## Roteiro da ponte com a parada da luta trocada e os golpes mirando o Cervo na hora (ele se move).
func _fight_steps(cena: CenaTeste) -> Array:
	var out: Array = []
	var side := 1.0
	for step in _steps():
		if step.has("walk") and step["walk"] == ARENA_STAND:
			out.append({"walk": FIGHT_STAND})
			out.append({"do": func() -> void: _fixa_pv(cena, _pv_max(cena) * FIGHT_START_FRACTION)})
		elif step.has("attack"):
			out.append({"attack_at": func() -> Vector3: return _boss_position(cena)})
		elif step.has("dodge"):
			out.append({"dodge": Vector2(side, 0.0)})
			side = -side
		else:
			out.append(step)
	for round_index in EXTRA_ROUNDS:
		out.append({"attack_at": func() -> Vector3: return _boss_position(cena)})
		out.append({"wait": ROUND_SECONDS})
		out.append({"dodge": Vector2(side, 0.0)})
		out.append({"wait": ROUND_SECONDS})
		side = -side
	out.append_array(_calm_steps(cena))
	return out


## Último golpe de demonstração, o Cervo para e o gesto final: E segurado perto dele.
func _calm_steps(cena: CenaTeste) -> Array:
	var out: Array = [{"log": "chefe_cervo: último golpe de demonstração"}]
	# Golpe final determinístico: zerar os PV pelo caminho de dano do servidor (o Cervo acalma, não libera).
	out.append({"do": func() -> void: _fixa_pv(cena, 0.0)})
	out.append({"wait": ROUND_SECONDS})
	out.append({"until": func() -> bool: return _acalmado(cena)})
	out.append({"log": "chefe_cervo: acalmado; o objetivo é soltar a máscara"})
	# Anda até perto do Cervo calmo (dentro do alcance do gesto) e segura E.
	out.append({"follow": func() -> Vector3: return _boss_position(cena), "reach": 2.0})
	out.append({"press": "interact"})
	out.append({"wait": CALM_HOLD_SECONDS})
	out.append({"log": "chefe_cervo: gesto final feito"})
	return out


func _acalmado(cena: CenaTeste) -> bool:
	var boss = cena._chapter["cervo"].boss()
	var calmo: bool = boss != null and boss.is_calming()
	if calmo and not _anunciado:
		_anunciado = true
		print("%s cervo: acalmado, aguarda o E segurado (gesto final)" % ChefeDemo.LOG_PREFIX)
	return calmo


func _boss_position(cena: CenaTeste) -> Vector3:
	var boss = cena._chapter["cervo"].boss()
	return GameConst.CERVO_BOSS_START if boss == null else boss.position


func _pv_max(cena: CenaTeste) -> float:
	var boss = cena._chapter["cervo"].boss()
	return float(AiCervoDaMare.hp_for_participants(1)) if boss == null else float(boss.hp_max)


## Fixa os PV do Cervo na apresentação de demonstração: a queda vira dano pela diferença, como em todo golpe.
func _fixa_pv(cena: CenaTeste, pv: float) -> void:
	var combatant = cena._chapter["cervo"].world.get_combatant(CervoSystem.BOSS_ID)
	if combatant != null:
		combatant.hp = pv


func _abrir_arena(cena: CenaTeste) -> void:
	var scene := load(ARENA) as PackedScene
	if scene == null:
		push_error("chefe_cervo: arena ausente '%s'" % ARENA)
		return
	var root := scene.instantiate() as Node3D
	cena.add_child(root)
	_esconder_muros(root)
	for child in cena.get_children():
		if child is CervoPresenter:
			_esconder_chao_provisorio(child as CervoPresenter)
	_ligar_efeitos(cena)


## Os muros da arena viram linha de maré: a malha some, a colisão continua valendo.
func _esconder_muros(root: Node3D) -> void:
	for nome in WALLS:
		var muro := root.find_child(nome, false, false) as Node3D
		if muro == null:
			continue
		var malha := muro.find_child("Malha", false, false) as MeshInstance3D
		if malha != null:
			malha.visible = false


func _ligar_efeitos(cena: CenaTeste) -> void:
	var linha := LinhaMare.new()
	linha.name = "LinhaMare"
	cena.add_child(linha)
	linha.configurar(AREA, BRIDGE_PASSAGE)
	var agua := CervoAguaRasa.new()
	agua.name = "CervoAguaRasa"
	cena.add_child(agua)
	agua.configurar(AREA, GameConst.CERVO_PLATE_POS)
	var brilho := ChefeBrilho.new()
	brilho.name = "PontoClaro"
	brilho.configurar(AiCervoDaMare.BOSS_ID, GLOW_COLOR, GLOW_OFFSET, Callable(self, "_boss_position").bind(cena))
	cena.add_child(brilho)


func _esconder_chao_provisorio(presenter: CervoPresenter) -> void:
	for piece in presenter.get_children():
		if piece is MeshInstance3D and _is_flat(piece as MeshInstance3D):
			(piece as MeshInstance3D).visible = false


static func _is_flat(mesh_node: MeshInstance3D) -> bool:
	var box := mesh_node.mesh as BoxMesh
	return box != null and box.size.y < FLAT_MAX_HEIGHT
