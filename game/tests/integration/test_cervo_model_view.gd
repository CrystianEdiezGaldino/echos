extends TestCase
## Cervo com o modelo animado (apresentação): o clipe segue os eventos do servidor e o corpo anda até
## a posição recebida. Usa o MOB_CervoMare.glb de verdade.

const STEP := 0.1
const FAR := Vector3(0.0, 0.0, 6.0)
const CHARGE_END := Vector3(0.0, 0.0, 12.0)

var _root: Node3D
var _view: CervoModelView
var _player: AnimationPlayer


func before_each() -> void:
	_root = Node3D.new()
	tree.root.add_child(_root)
	var model := (load(CervoModelView.MODEL_PATH) as PackedScene).instantiate() as Node3D
	_root.add_child(model)
	_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_view = CervoModelView.new()
	_root.add_child(_view)
	_view.setup(_root, _player)


func after_each() -> void:
	_root.free()


func _finish_current() -> void:
	_player.animation_finished.emit(_player.current_animation)


func test_model_has_every_clip() -> void:
	for clip in [CervoModelView.ANIM_IDLE, CervoModelView.ANIM_WALK, CervoModelView.ANIM_RUN,
			CervoModelView.ANIM_CHARGE_WARN, CervoModelView.ANIM_GORE, CervoModelView.ANIM_RING,
			CervoModelView.ANIM_HURT, CervoModelView.ANIM_STUN, CervoModelView.ANIM_FREE]:
		check(_player.has_animation(clip), "clipe %s no modelo" % clip)
	check_eq(_view.current(), CervoModelView.ANIM_IDLE, "começa parado")


func test_walks_to_server_position_then_idles() -> void:
	_view.on_moved(FAR, Vector3(0, 0, 1), "idle")
	_view._process(STEP)
	check_eq(_view.current(), CervoModelView.ANIM_WALK, "anda até a posição nova")
	check_near(_root.position.z, AiCervoDaMare.MOVE_SPEED * STEP, 0.001, "anda na velocidade do servidor")
	for i in 30:
		_view._process(STEP)
	check_eq(_view.current(), CervoModelView.ANIM_IDLE, "chegou e parou")
	check_near(_root.position.z, FAR.z, 0.001, "chegou ao ponto do servidor")


func test_gore_warning_plays_once_and_returns() -> void:
	_view.on_warning("w1", AiCervoDaMare.KIND_GORE, AiCervoDaMare.GORE_WINDUP)
	check_eq(_view.current(), CervoModelView.ANIM_GORE, "chifrada no aviso")
	check_near(_player.get_playing_speed(), 0.72 / AiCervoDaMare.GORE_WINDUP, 0.01,
		"golpe do clipe cai no fim do aviso")
	_view.on_hit_taken()
	check_eq(_view.current(), CervoModelView.ANIM_GORE, "tranco não corta a chifrada")
	_finish_current()
	_view._process(STEP)
	check_eq(_view.current(), CervoModelView.ANIM_IDLE, "volta a ficar parado")


func test_charge_warns_then_runs_across_lane() -> void:
	_view.on_warning("w2", AiCervoDaMare.KIND_CHARGE, AiCervoDaMare.CHARGE_WINDUP)
	check_eq(_view.current(), CervoModelView.ANIM_CHARGE_WARN, "curva o pescoço no aviso")
	_view.on_warning_cleared("w2")
	_view.on_moved(CHARGE_END, Vector3(0, 0, 1), "striking")
	_view._process(STEP)
	check_eq(_view.current(), CervoModelView.ANIM_RUN, "corre a faixa depois do aviso")
	check_near(_root.position.z, CervoModelView.CHARGE_SPEED * STEP, 0.001, "investida rápida")


func test_stun_and_liberation() -> void:
	_view.on_moved(Vector3.ZERO, Vector3.ZERO, CervoModelView.STATE_STUNNED)
	check_eq(_view.current(), CervoModelView.ANIM_STUN, "atordoado pela placa")
	_view.on_moved(Vector3.ZERO, Vector3.ZERO, "idle")
	_view._process(STEP)
	check_eq(_view.current(), CervoModelView.ANIM_IDLE, "sai do atordoamento")
	_view.on_hit_taken()
	check_eq(_view.current(), CervoModelView.ANIM_HURT, "tranco quando livre")
	_view.on_liberated()
	check_eq(_view.current(), CervoModelView.ANIM_FREE, "abaixa a cabeça e ajoelha")
	_view.on_warning("w3", AiCervoDaMare.KIND_RING, AiCervoDaMare.RING_WINDUP)
	_view.on_moved(FAR, Vector3(0, 0, 1), "defeated")
	_view._process(STEP)
	check_eq(_view.current(), CervoModelView.ANIM_FREE, "libertado não volta a lutar")
