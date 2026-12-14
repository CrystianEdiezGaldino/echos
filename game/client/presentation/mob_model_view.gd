class_name MobModelView
extends Node
## Adversário comum com modelo 3D (apresentação). Escolhe a animação pelos eventos da IA e leva o corpo
## até a última posição recebida. Não decide golpe, dano nem derrota.
##
## Todos os GLB de MODELS têm os mesmos clipes: parado e andar (repetem), ataque, dano e morte (uma vez).
## O Musgo Vivo e o Sineiro Vazio têm também "cura" (canalização) e a Garça de Cinza tem "pouso" (golpe próprio, ver KIND_CLIPS). Em
## "ataque", "cura" e "pouso" o golpe cai em STRIKE_MARK segundos do clipe, que estica para o golpe cair
## no fim do aviso do servidor.

const MODELS := {
	"agua_viva": "res://art/models/agua_viva/MOB_AguaViva.glb",
	"vigia_oco": "res://art/models/vigia_oco/MOB_VigiaOco.glb",
	"musgo_vivo": "res://art/models/musgo_vivo/MOB_MusgoVivo.glb",
	"siri_de_sal": "res://art/models/siri_de_sal/MOB_SiriDeSal.glb",
	"garca_de_cinza": "res://art/models/garca_de_cinza/MOB_GarcaDeCinza.glb",
	"enguia": "res://art/models/enguia/MOB_Enguia.glb",
	"eco_perdido": "res://art/models/eco_perdido/MOB_EcoPerdido.glb",
	"gaivota_de_vidro": "res://art/models/gaivota_de_vidro/MOB_GaivotaDeVidro.glb",
	"caramujo": "res://art/models/caramujo/MOB_Caramujo.glb",
	"caranguejo_coral": "res://art/models/caranguejo_coral/MOB_CaranguejoCoral.glb",
	"sineiro_vazio": "res://art/models/sineiro_vazio/MOB_SineiroVazio.glb",
}
## Golpes com clipe próprio (tipo do aviso -> clipe); os outros tocam "ataque".
const KIND_CLIPS := {
	"garca_de_cinza_pouso": "pouso",
}
## Altura de cada modelo em metros (para o nome flutuar logo acima).
const HEIGHTS := {
	"agua_viva": 2.7,
	"vigia_oco": 2.4,
	"musgo_vivo": 0.95,
	"siri_de_sal": 1.1,
	"garca_de_cinza": 3.4,
	"enguia": 0.8,
	"eco_perdido": 1.7,
	"gaivota_de_vidro": 2.3,            # paira acima do chão
	"caramujo": 0.85,
	"caranguejo_coral": 1.25,
	"sineiro_vazio": 1.6,
}
const ANIM_IDLE := "parado"
const ANIM_WALK := "andar"
const ANIM_ATTACK := "ataque"
const ANIM_CHANNEL := "cura"
const ANIM_HURT := "dano"
const ANIM_DEATH := "morte"
const STRIKE_MARK := 1.0            # s: instante do golpe nos clipes ataque e cura
const BLEND_SECONDS := 0.2
const ARRIVE_EPSILON := 0.05        # m: abaixo disso o corpo está parado

var body: Node3D
var model: Node3D
var anim: AnimationPlayer
var _speed := 1.0
var _target := Vector3.ZERO
var _action := ""                   # clipe de uma vez em andamento ("" = andar/parar livre)


static func has_model(mob_id: String) -> bool:
	return MODELS.has(mob_id)


static func instantiate_model(mob_id: String) -> Node3D:
	if not has_model(mob_id):
		push_error("MobModelView: sem modelo para '%s'" % mob_id)
		return null
	return (load(MODELS[mob_id]) as PackedScene).instantiate() as Node3D


## body: nó que anda (pai do modelo). model: a cena do GLB. speed: m/s da ficha do adversário.
func setup(body_node: Node3D, model_node: Node3D, speed: float) -> void:
	body = body_node
	model = model_node
	_speed = speed
	_target = body.position
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim == null:
		push_error("MobModelView: modelo sem AnimationPlayer")
		return
	anim.animation_finished.connect(_on_animation_finished)
	_play(ANIM_IDLE)


func current() -> String:
	return String(anim.current_animation) if anim != null else ""


func on_moved(pos: Vector3, facing: Vector3) -> void:
	if _action == ANIM_DEATH:
		return
	_target = pos
	if facing.length_squared() > 0.0:
		model.rotation.y = atan2(facing.x, facing.z)


## Aviso de golpe da IA (duration = segundos até o golpe; kind = tipo do aviso, ex. "garca_de_cinza_pouso").
func on_warning(duration: float, kind: String = "") -> void:
	if _action == ANIM_DEATH:
		return
	var clip: String = KIND_CLIPS.get(kind, ANIM_ATTACK)
	_play_once(clip if anim.has_animation(clip) else ANIM_ATTACK, duration)


## Canalização da IA (cura do Musgo); sem clipe próprio, usa o de golpe.
func on_channel(duration: float) -> void:
	if _action == ANIM_DEATH:
		return
	_play_once(ANIM_CHANNEL if anim.has_animation(ANIM_CHANNEL) else ANIM_ATTACK, duration)


## Golpe recebido: só mostra o tranco quando o adversário não está no meio de outra ação.
func on_hit_taken() -> void:
	if _action == "":
		_play_once(ANIM_HURT, 0.0)


func on_defeated() -> void:
	_action = ANIM_DEATH
	_target = body.position
	_play(ANIM_DEATH)


func _process(delta: float) -> void:
	if body == null or anim == null or _action == ANIM_DEATH:
		return
	var to_target := _target - body.position
	var dist := to_target.length()
	if dist > ARRIVE_EPSILON:
		body.position += to_target / dist * minf(_speed * delta, dist)
	if _action == "":
		_play(ANIM_WALK if dist > ARRIVE_EPSILON else ANIM_IDLE)


## Toca um clipe de uma vez; com duração de aviso, estica o clipe para o golpe cair no fim do aviso.
func _play_once(clip: String, warning_seconds: float) -> void:
	var speed := STRIKE_MARK / warning_seconds if warning_seconds > 0.0 else 1.0
	_action = clip
	_play(clip, speed)


func _play(clip: String, speed: float = 1.0) -> void:
	if not anim.has_animation(clip):
		push_error("MobModelView: clipe '%s' ausente" % clip)
		return
	if current() == clip and is_equal_approx(anim.get_playing_speed(), speed):
		return
	anim.play(clip, BLEND_SECONDS, speed)


func _on_animation_finished(clip: StringName) -> void:
	if String(clip) == _action and _action != ANIM_DEATH:
		_action = ""
