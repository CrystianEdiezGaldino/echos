extends TestCase
## Os clipes do modelo Ari.glb: cada nome que o código pede (combos, rolamento, dash, pulo, reação,
## guarda, conjurar) existe no AnimationPlayer. Sem o clipe, a apresentação cai na pose por código.

const ARI_SCENE := "res://art/models/ari/Ari.glb"


func _player() -> AnimationPlayer:
	var scene := load(ARI_SCENE) as PackedScene
	if scene == null:
		return null
	var root := scene.instantiate()
	var player := _find(root)
	return player


func _find(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find(child)
		if found != null:
			return found
	return null


func test_model_has_every_clip_the_combos_request() -> void:
	var player := _player()
	check(player != null, "Ari.glb tem AnimationPlayer")
	if player == null:
		return
	for aff in ["vendaval", "mare", "brasa"]:
		for name in ComboClips.contract(aff):
			check(player.has_animation(name), "%s: clipe %s existe no modelo" % [aff, name])
	player.get_parent().free()


func test_dump_clip_list_for_review() -> void:
	var player := _player()
	if player == null:
		return
	var out := []
	for name in player.get_animation_list():
		out.append("%s=%.3f" % [name, player.get_animation(name).length])
	print("[clipes] " + ", ".join(out))
	player.get_parent().free()


func test_rate_fits_a_clip_into_the_given_seconds() -> void:
	var player := _player()
	if player == null:
		return
	var length := player.get_animation("rolamento").length
	check_near(ComboClips.rate_for(player, "rolamento", 0.3), length / 0.3, 0.001, "rolamento cabe em 0,3 s")
	check_eq(ComboClips.rate_for(player, "nao_existe", 0.3), 1.0, "clipe ausente roda a 1x")
	player.get_parent().free()
