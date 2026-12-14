extends TestCase
## Adversários comuns com modelo animado (apresentação): os dez do bestiário e o Siri de Sal.
## O clipe segue os eventos da IA e o corpo anda até a posição recebida. Usa os GLB de verdade.

const STEP := 0.1
const FAR := Vector3(0.0, 0.0, 4.0)
const SPEED := 1.0
const WARNING := 1.5

var _root: Node3D
var _view: MobModelView
var _player: AnimationPlayer


func before_each() -> void:
	_make("vigia_oco")


func after_each() -> void:
	_root.free()


func _make(mob_id: String) -> void:
	if _root != null and is_instance_valid(_root):
		_root.free()
	_root = Node3D.new()
	tree.root.add_child(_root)
	var model := MobModelView.instantiate_model(mob_id)
	_root.add_child(model)
	_view = MobModelView.new()
	_root.add_child(_view)
	_view.setup(_root, model, SPEED)
	_player = _view.anim


func _finish_current() -> void:
	_player.animation_finished.emit(_player.current_animation)


func test_every_model_has_the_common_clips() -> void:
	for mob_id in MobModelView.MODELS:
		_make(mob_id)
		for clip in [MobModelView.ANIM_IDLE, MobModelView.ANIM_WALK, MobModelView.ANIM_ATTACK,
				MobModelView.ANIM_HURT, MobModelView.ANIM_DEATH]:
			check(_player.has_animation(clip), "%s tem o clipe %s" % [mob_id, clip])
		check_eq(_view.current(), MobModelView.ANIM_IDLE, "%s começa parado" % mob_id)
	check(MobModelView.has_model("musgo_vivo") and not MobModelView.has_model("sem_modelo"),
		"só quem tem GLB troca a cápsula")


func test_walks_to_position_then_idles() -> void:
	_view.on_moved(FAR, Vector3(0, 0, 1))
	_view._process(STEP)
	check_eq(_view.current(), MobModelView.ANIM_WALK, "anda até a posição nova")
	check_near(_root.position.z, SPEED * STEP, 0.001, "anda na velocidade da ficha")
	for i in 50:
		_view._process(STEP)
	check_eq(_view.current(), MobModelView.ANIM_IDLE, "chegou e parou")
	check_near(_root.position.z, FAR.z, 0.001, "chegou ao ponto da IA")


func test_faces_the_ai_direction() -> void:
	_view.on_moved(Vector3.ZERO, Vector3(1, 0, 0))
	check_near(_view.model.rotation.y, PI / 2.0, 0.001, "frente do modelo (+Z) vira para a direção da IA")


func test_attack_lands_at_end_of_warning_and_returns() -> void:
	_view.on_warning(WARNING)
	check_eq(_view.current(), MobModelView.ANIM_ATTACK, "golpe no aviso")
	check_near(_player.get_playing_speed(), MobModelView.STRIKE_MARK / WARNING, 0.01,
		"o golpe do clipe cai no fim do aviso")
	_view.on_hit_taken()
	check_eq(_view.current(), MobModelView.ANIM_ATTACK, "tranco não corta o golpe")
	_finish_current()
	_view._process(STEP)
	check_eq(_view.current(), MobModelView.ANIM_IDLE, "volta a ficar parado")


func test_channel_uses_own_clip_or_attack() -> void:
	_make("musgo_vivo")
	_view.on_channel(2.0)
	check_eq(_view.current(), MobModelView.ANIM_CHANNEL, "o musgo tem clipe de cura")
	_make("sineiro_vazio")
	_view.on_channel(2.0)
	check_eq(_view.current(), MobModelView.ANIM_CHANNEL, "o sineiro toca o próprio sino (cura)")
	_make("agua_viva")
	_view.on_channel(2.0)
	check_eq(_view.current(), MobModelView.ANIM_ATTACK, "sem clipe próprio, usa o de golpe")


func test_hurt_then_death_is_final() -> void:
	_view.on_hit_taken()
	check_eq(_view.current(), MobModelView.ANIM_HURT, "tranco quando livre")
	_view.on_defeated()
	check_eq(_view.current(), MobModelView.ANIM_DEATH, "cai ao ser derrotado")
	_finish_current()
	_view.on_warning(WARNING)
	_view.on_moved(FAR, Vector3(0, 0, 1))
	_view._process(STEP)
	check_eq(_view.current(), MobModelView.ANIM_DEATH, "derrotado não volta a andar nem golpear")
	check_near(_root.position.z, 0.0, 0.001, "derrotado fica onde caiu")


func test_heron_landing_has_own_clip() -> void:
	_make("garca_de_cinza")
	_view.on_warning(2.0, "garca_de_cinza_pouso")
	check_eq(_view.current(), "pouso", "pouso da garça tem clipe próprio")
	check_near(_player.get_playing_speed(), MobModelView.STRIKE_MARK / 2.0, 0.01, "pouso cai no fim do aviso")
	_make("garca_de_cinza")
	_view.on_warning(1.4, "garca_de_cinza_leque")
	check_eq(_view.current(), MobModelView.ANIM_ATTACK, "leque usa o ataque")


func test_every_bestiary_enemy_has_a_model() -> void:
	for mob_id in AiEnemyRoster.IDS:
		check(MobModelView.has_model(mob_id), "%s tem modelo animado" % mob_id)
	check(MobModelView.has_model("siri_de_sal"), "o Siri de Sal tem modelo animado")
