class_name EchoGhostAnimator
extends Node
## Fantasma do eco com o clipe Run (apresentação). O RenderEchoFx cria o fantasma com Ari.glb e
## não toca animação; este nó toca Run nos AnimationPlayer que aparecem sob ele, para não ficar em T-pose.

const RUN_CLIP := "Run"

var _echo_fx: Node


## fx: o RenderEchoFx já na árvore (este nó escuta echo_spawned depois dele).
func setup(fx: Node) -> void:
	_echo_fx = fx
	EventBus.echo_spawned.connect(_on_echo_spawned)


func _on_echo_spawned(_echo_id: String, _owner_id: String, _path: PackedVector3Array, _start_time: float) -> void:
	call_deferred("_play_run")


func _play_run() -> void:
	if _echo_fx == null:
		return
	for node in _echo_fx.find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		if player.has_animation(RUN_CLIP) and not player.is_playing():
			player.get_animation(RUN_CLIP).loop_mode = Animation.LOOP_LINEAR
			player.play(RUN_CLIP)
