extends TestCase
## A view toca o clipe real de cada estado (rolamento, dash, pulo, pouso, reação, conjurar, guarda) e
## o golpe de combo roda na velocidade que faz o clipe durar o `time` do golpe no JSON.

const ARI := "res://art/models/ari/Ari.glb"


func _view(aff: String) -> PlayerView:
	var view := PlayerView.new()
	view.affinity = aff
	tree.root.add_child(view)
	return view


func test_roll_plays_the_rolamento_clip() -> void:
	var view := _view("")
	view.roll_progress = 0.3
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "rolamento", "rolar toca rolamento")
	view.free()


func test_dash_plays_the_dash_clip() -> void:
	var view := _view("")
	view.dashing = true
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "dash", "dash toca dash")
	view.free()


func test_jump_starts_then_loops_in_the_air_and_lands() -> void:
	var view := _view("")
	view.height = 0.5
	view.play_takeoff()
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "pulo_inicio", "saída do pulo toca pulo_inicio")
	view._tick_clip_timers(GameConst.SIM_DT * 10.0)
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "pulo_ar", "no ar toca pulo_ar")
	view.height = 0.0
	view.play_land()
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "pulo_pouso", "pouso toca pulo_pouso")
	view.free()


func test_hit_plays_reacao_golpe() -> void:
	var view := _view("")
	view.reagir()
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "reacao_golpe", "golpe recebido toca reacao_golpe")
	view.free()


func test_guard_loops_the_guarda_clip() -> void:
	var view := _view("")
	view.guardando = true
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "guarda", "guardando toca guarda")
	view.free()


func test_cast_plays_the_affinity_conjurar() -> void:
	var view := _view("brasa")
	view.iniciar_conjurar()
	view.set_pose(Vector3.ZERO, 0.0, 0.0)
	check_eq(view.current_clip, "brasa_conjurar", "técnica toca <afinidade>_conjurar")
	view.free()


func test_every_chain_hit_plays_its_clip_at_the_json_duration() -> void:
	for aff in ["vendaval", "mare", "brasa"]:
		var view := _view(aff)
		var combo := ComboSet.load_affinity(aff)
		for i in combo.chain.size():
			var sim := CharacterSim.new()
			sim.combo = combo
			sim.attack_kind = "basic"
			sim.attack_move = combo.chain[i]
			sim.swing_index = i
			sim.started = "attack"
			view.show_attack(sim)
			var move: ComboMove = combo.chain[i]
			check_eq(view.current_clip, move.clip, "%s golpe %d toca %s" % [aff, i + 1, move.clip])
			var length := view._player.get_animation(move.clip).length
			check_near(view._player.speed_scale, length / move.time, 0.001, "%s golpe %d dura o time do JSON" % [aff, i + 1])
		view.free()


func test_attack_clip_is_not_restarted_while_it_plays() -> void:
	var view := _view("vendaval")
	var combo := ComboSet.load_affinity("vendaval")
	var sim := CharacterSim.new()
	sim.combo = combo
	sim.attack_kind = "basic"
	sim.attack_move = combo.chain[0]
	sim.started = "attack"
	view.show_attack(sim)
	view._player.seek(0.1, true)
	view.show_attack(sim)
	check(view._player.current_animation_position > 0.05, "chamar de novo no mesmo golpe não reinicia o clipe")
	view.free()
