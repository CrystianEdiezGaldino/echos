extends "res://tests/cenas/cenarios/ponte.gd"
## Cenário "chefe_cervo": a travessia e a luta do Cervo da Maré na arena de blocagem (world/arenas/cervo_da_mare.tscn).
## É o roteiro da ponte (M01 a M03 feitos pelo servidor, eco cruza a ponte, luta com golpe e esquiva), com a arena
## carregada no lugar da apresentação provisória da ilha. A geometria da arena bate com o servidor
## (GameConst.CERVO_*). A IA e a ligação com o capítulo (CervoSystem) não mudam.

const ARENA := "res://world/arenas/cervo_da_mare.tscn"
const FLAT_MAX_HEIGHT := 0.5   # peças baixas do CervoPresenter (chão, ponte, água); a porta é alta e fica
## A parada da luta fica a 2,2 m do Cervo (alcance do golpe básico é 2,5 m). O roteiro da ponte para a 3,5 m,
## fora do alcance: os golpes erravam e o chefe ficava em 3600/3600.
const FIGHT_STAND := Vector3(0.0, 0.0, 27.8)
const EXTRA_ROUNDS := 8        # rodadas além das quatro do roteiro da ponte (cerca de 20 s a mais de luta)


func build(cena: CenaTeste) -> void:
	_abrir_arena(cena)
	cena.run_script(_fight_steps(cena))


## Roteiro da ponte com a parada da luta trocada e os golpes mirando o Cervo na hora (ele se move).
func _fight_steps(cena: CenaTeste) -> Array:
	var steps := _steps()
	var side := 1.0
	for i in steps.size():
		if steps[i].has("walk") and steps[i]["walk"] == ARENA_STAND:
			steps[i] = {"walk": FIGHT_STAND}
		elif steps[i].has("attack"):
			steps[i] = {"attack_at": func() -> Vector3: return _boss_position(cena)}
		elif steps[i].has("dodge"):
			steps[i] = {"dodge": Vector2(side, 0.0)}
			side = -side
	for round_index in EXTRA_ROUNDS:
		steps.append({"attack_at": func() -> Vector3: return _boss_position(cena)})
		steps.append({"wait": ROUND_SECONDS})
		steps.append({"dodge": Vector2(side, 0.0)})
		steps.append({"wait": ROUND_SECONDS})
		side = -side
	return steps


func _boss_position(cena: CenaTeste) -> Vector3:
	var boss = cena._chapter["cervo"].boss()
	return GameConst.CERVO_BOSS_START if boss == null else boss.position


func _abrir_arena(cena: CenaTeste) -> void:
	var scene := load(ARENA) as PackedScene
	if scene == null:
		push_error("chefe_cervo: arena ausente '%s'" % ARENA)
		return
	cena.add_child(scene.instantiate())
	for child in cena.get_children():
		if child is CervoPresenter:
			_esconder_chao_provisorio(child as CervoPresenter)


func _esconder_chao_provisorio(presenter: CervoPresenter) -> void:
	for piece in presenter.get_children():
		if piece is MeshInstance3D and _is_flat(piece as MeshInstance3D):
			(piece as MeshInstance3D).visible = false


static func _is_flat(mesh_node: MeshInstance3D) -> bool:
	var box := mesh_node.mesh as BoxMesh
	return box != null and box.size.y < FLAT_MAX_HEIGHT
