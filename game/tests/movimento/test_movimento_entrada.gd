extends TestCase
## Teclas do movimento de combate e o jogador local: Espaço pula, Shift rola, Ctrl ou dois toques na
## mesma direção dão o dash; o que foi apertado cedo espera alguns passos; a previsão avisa a apresentação.
## A guarda real (Input.is_action_pressed) é do dispositivo: cada teste começa e termina com ela solta,
## para o resultado não depender do que estava apertado antes ou de um teste vizinho.


func before_each() -> void:
	Input.action_release("guard")


func after_each() -> void:
	Input.action_release("guard")


func _press(local: LocalPlayer, action: String, pressed: bool = true) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	local._unhandled_input(ev)


func _events(local: LocalPlayer) -> Array:
	var got: Array = []
	local.motion_event.connect(func(kind: String, data: Dictionary) -> void: got.append([kind, data]))
	return got


func _kinds(got: Array) -> Array:
	return got.map(func(e: Array) -> String: return str(e[0]))


func test_default_keys_and_remappable_actions() -> void:
	check_eq(InputSetup.DEFAULTS["jump"], [KEY_SPACE], "Espaço pula")
	check_eq(InputSetup.DEFAULTS["dodge"], [KEY_SHIFT], "Shift rola")
	check_eq(InputSetup.DEFAULTS["dash"], [KEY_CTRL], "Ctrl dá o dash")
	InputSetup.ensure_actions()
	for action in ["jump", "dodge", "dash"]:
		check(InputMap.has_action(action), "ação %s no InputMap" % action)
	var rows: Array = UiOptions.REMAP.map(func(r: Array) -> String: return str(r[0]))
	check(rows.has("jump") and rows.has("dash") and rows.has("dodge"), "pulo, dash e rolamento na tela de teclas")


func test_jump_and_dash_keys_become_intents() -> void:
	var local := LocalPlayer.new()
	_press(local, "jump")
	check_eq(local._next_intent(), "jump", "Espaço vira pulo")
	_press(local, "dash")
	check_eq(local._next_intent(), "dash", "Ctrl vira dash")
	check_eq(local._next_intent(), "", "um disparo só")
	local.free()


func test_jump_pressed_in_the_air_waits_for_landing() -> void:
	var local := LocalPlayer.new()
	local.simulate(Vector2.ZERO, Vector3.ZERO, "jump")
	for i in 14:
		local.simulate(Vector2.ZERO, Vector3.ZERO, "")
	check(local.prediction.sim.height > 0.0, "ainda no ar")
	_press(local, "jump")
	var intents: Array[String] = []
	for i in GameConst.ACTION_BUFFER_TICKS + 2:
		var intent := local._next_intent()
		intents.append(intent)
		local.simulate(Vector2.ZERO, Vector3.ZERO, intent)
	check(intents.has("jump"), "o pulo apertado pouco antes de cair sai ao tocar o piso")
	check_eq(intents.count("jump"), 1, "um pulo só")
	local.free()


func test_double_tap_on_a_direction_dashes() -> void:
	var local := LocalPlayer.new()
	_press(local, "move_right")
	_press(local, "move_right", false)
	_press(local, "move_right")
	check_eq(local._next_intent(), "dash", "dois toques rápidos viram dash")
	_press(local, "move_right", false)
	local._input_clock += GameConst.DOUBLE_TAP_WINDOW + 0.1
	_press(local, "move_right")
	check_eq(local._next_intent(), "", "um toque depois da janela só anda")
	_press(local, "move_right", false)
	_press(local, "move_up")
	check_eq(local._next_intent(), "", "toques em direções diferentes não contam")
	local.free()


func test_movement_keys_win_over_held_guard() -> void:
	var local := LocalPlayer.new()
	Input.action_press("guard")
	_press(local, "jump")
	check_eq(local._next_intent(), "jump", "pulo sai mesmo segurando a guarda")
	_press(local, "dash")
	check_eq(local._next_intent(), "dash", "dash também")
	check_eq(local._next_intent(), "guard", "depois volta a guarda")
	Input.action_release("guard")
	local.free()


func test_simulate_announces_motion_to_the_presentation() -> void:
	var local := LocalPlayer.new()
	var got := _events(local)
	local.simulate(Vector2.ZERO, Vector3.ZERO, "jump")
	for i in 20:
		local.simulate(Vector2.ZERO, Vector3.ZERO, "")
	local.simulate(Vector2(1.0, 0.0), Vector3.ZERO, "dash")
	local.simulate(Vector2(1.0, 0.0), Vector3.ZERO, "dodge")
	check_eq(_kinds(got), ["jump", "land", "dash", "dodge"], "pulo, pouso, dash e rolamento avisados")
	for i in 12:
		local.simulate(Vector2.ZERO, Vector3(5.0, 0.0, 0.0), "")
	local.simulate(Vector2.ZERO, Vector3(5.0, 0.0, 0.0), "attack")
	check_eq(str(got[-1][0]), "attack", "golpe avisado")
	check_eq(int((got[-1][1] as Dictionary)["index"]), 0, "com o índice da corrente")
	local.free()


func test_simulate_announces_denied_roll() -> void:
	var local := LocalPlayer.new()
	var got := _events(local)
	local.prediction.sim.stamina = 5.0
	local.simulate(Vector2(1.0, 0.0), Vector3.ZERO, "dodge")
	check_eq(_kinds(got), ["denied"], "recusa avisada")
	check_eq(str((got[0][1] as Dictionary)["what"]), "dodge:vigor", "rolamento sem vigor")
	local.free()


func test_frozen_player_drops_buffered_movement() -> void:
	var local := LocalPlayer.new()
	_press(local, "jump")
	_press(local, "dash")
	local.frozen = true
	check_eq(local._next_intent(), "", "nada durante a fala")
	local.frozen = false
	check_eq(local._next_intent(), "", "nada represado depois")
	local.free()


func test_early_click_chains_the_next_hit_when_recovery_ends() -> void:
	var local := LocalPlayer.new()
	_press(local, "attack")
	local.simulate(Vector2.ZERO, Vector3(0.0, 0.0, -5.0), local._next_intent())
	check_eq(local.prediction.sim.swing_index, 0, "primeiro golpe")
	for i in 6:
		local.simulate(Vector2.ZERO, Vector3(0.0, 0.0, -5.0), local._next_intent())
	_press(local, "attack")   # cedo: faltam 6 passos de recuperação
	var fired_at := -1
	for i in GameConst.ATTACK_BUFFER_TICKS + 2:
		var intent := local._next_intent()
		if intent == "attack" and fired_at < 0:
			fired_at = i
		local.simulate(Vector2.ZERO, Vector3(0.0, 0.0, -5.0), intent)
	check_eq(fired_at, 5, "o clique cedo sai no mesmo passo em que o servidor aceita (13º comando)")
	check_eq(local.prediction.sim.swing_index, 1, "vira o segundo golpe da corrente")
	local.free()


func test_guard_drops_a_buffered_click() -> void:
	var local := LocalPlayer.new()
	_press(local, "attack")
	Input.action_press("guard")
	check_eq(local._next_intent(), "guard", "guarda segurada")
	Input.action_release("guard")
	check_eq(local._next_intent(), "", "o golpe não sai depois da guarda")
	local.free()
