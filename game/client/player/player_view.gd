class_name PlayerView
extends Node3D
## Apresentação do personagem com o modelo Ari (Mixamo: Idle, Walk, Run).
## Só mostra: a colisão e a posição vêm de CharacterSim. O osso Hips é travado no plano
## (sem deslocamento horizontal do clipe), então o modelo nunca empurra a posição lógica.
## A velocidade real escolhe o clipe e ajusta a passada: anda mais rápido, passo mais rápido.

const ARI_SCENE := "res://art/models/ari/Ari.glb"
const ROOT_BONE := "mixamorig_Hips"
const CLIP_IDLE := "Idle"
const CLIP_WALK := "Walk"
const CLIP_RUN := "Run"

var current_clip := ""
var _model: Node3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _root_bone := -1
var _rest_xz := Vector2.ZERO


func _ready() -> void:
	_build_model()


func _process(delta: float) -> void:
	if _player == null:
		return
	_player.advance(delta)
	_lock_root_motion()


## Atualiza a pose visível. speed em m/s, yaw em rad (frente = +Z do modelo).
func set_pose(world_pos: Vector3, yaw: float, speed: float) -> void:
	global_position = world_pos
	rotation.y = yaw
	_select_clip(speed)


## Altura real do modelo medida no glb (metros). Para diagnóstico e testes.
func model_height() -> float:
	return _model.scale.y * _measure_height() if _model != null else 0.0


func _build_model() -> void:
	var scene := load(ARI_SCENE) as PackedScene
	if scene == null:
		push_error("PlayerView: não carregou %s (rode --import)" % ARI_SCENE)
		return
	_model = scene.instantiate() as Node3D
	add_child(_model)
	RenderMaterials.apply_to_character(_model)
	_player = _find_first(_model, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_first(_model, "Skeleton3D") as Skeleton3D
	if _player == null or _skeleton == null:
		push_error("PlayerView: modelo sem AnimationPlayer ou Skeleton3D")
		return
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in [CLIP_IDLE, CLIP_WALK, CLIP_RUN]:
		if _player.has_animation(clip):
			_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_fit_to_height(GameConst.PLAYER_HEIGHT)
	_root_bone = _skeleton.find_bone(ROOT_BONE)
	if _root_bone >= 0:
		_rest_xz = Vector2(_skeleton.get_bone_rest(_root_bone).origin.x, _skeleton.get_bone_rest(_root_bone).origin.z)
	_select_clip(0.0)


## Escolhe o clipe pela velocidade e acerta a passada. Troca só quando muda de clipe.
func _select_clip(speed: float) -> void:
	if _player == null:
		return
	var clip := CLIP_IDLE
	var rate := 1.0
	if speed >= GameConst.ANIM_RUN_FROM_SPEED:
		clip = CLIP_RUN
		rate = speed / GameConst.ANIM_RUN_REF_SPEED
	elif speed >= GameConst.ANIM_IDLE_SPEED:
		clip = CLIP_WALK
		rate = speed / GameConst.ANIM_WALK_REF_SPEED
	if not _player.has_animation(clip):
		return
	_player.speed_scale = clampf(rate, 0.5, 2.0)
	if clip != current_clip:
		current_clip = clip
		_player.play(clip, GameConst.ANIM_BLEND)


func _lock_root_motion() -> void:
	if _skeleton == null or _root_bone < 0:
		return
	var pose := _skeleton.get_bone_pose_position(_root_bone)
	_skeleton.set_bone_pose_position(_root_bone, Vector3(_rest_xz.x, pose.y, _rest_xz.y))


## Escala o modelo para a altura de referência e apoia os pés no piso (y = 0).
func _fit_to_height(target_height: float) -> void:
	var measured := _measure_height()
	if measured <= 0.0:
		push_error("PlayerView: altura do modelo zerada")
		return
	var k := target_height / measured
	_model.scale = Vector3.ONE * k
	_model.position = Vector3.ZERO


func _measure_height() -> float:
	var box := AABB()
	var first := true
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var local := mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box.size.y


static func _find_first(root: Node, type_name: String) -> Node:
	var found := root.find_children("*", type_name, true, false)
	return found[0] if not found.is_empty() else null
