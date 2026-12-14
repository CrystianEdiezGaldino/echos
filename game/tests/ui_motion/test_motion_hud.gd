extends MotionTestCase
## Barra fantasma e ligação com o HUD real via EventBus.


func _meter(fill: Color = Color.RED) -> UiMeter:
	var m := UiMeter.new(fill, Vector2(200, 20))
	add(m)
	m.set_values(300.0, 300.0, "PV 300/300")
	return m


func _ghost(m: UiMeter) -> UiMeterGhost:
	var g := UiMeterGhost.new()
	m.add_child(g)
	g.step(0.0)
	return g


func test_ghost_trails_damage_then_converges() -> void:
	var m := _meter()
	var g := _ghost(m)
	m.set_values(150.0, 300.0, "PV 150/300")
	g.step(0.05)
	check(g.ghost_fraction > 0.9, "mancha fica onde a barra estava")
	check(g.shown_value > 150.0 and g.shown_value < 300.0, "número conta (%f)" % g.shown_value)
	check(m.text.begins_with("PV ") and m.text.ends_with("/300"), "texto reescrito mantém o formato: %s" % m.text)
	for i in 120:
		g.step(0.016)
	check_near(g.ghost_fraction, 0.5, 0.0001, "mancha alcança a barra real")
	check_eq(g.shown_value, 150.0, "número chega ao valor")
	check_eq(m.text, "PV 150/300", "texto final é o da Interface")
	check(g.is_settled(), "assentou")


func test_ghost_waits_before_draining() -> void:
	var m := _meter()
	var g := _ghost(m)
	m.set_values(150.0, 300.0, "PV 150/300")
	g.step(0.0)
	g.step(UiMeterGhost.HOLD_SECONDS * 0.5)
	check_near(g.ghost_fraction, 1.0, 0.0001, "ainda esperando")
	g.step(UiMeterGhost.HOLD_SECONDS)
	g.step(0.1)
	check(g.ghost_fraction < 1.0, "começou a escorrer")


func test_heal_has_no_ghost_and_counts_up() -> void:
	var m := _meter()
	var g := _ghost(m)
	m.set_values(100.0, 300.0, "PV 100/300")
	for i in 120:
		g.step(0.016)
	m.set_values(250.0, 300.0, "PV 250/300")
	g.step(0.05)
	check_near(g.ghost_fraction, 250.0 / 300.0, 0.0001, "cura não deixa mancha")
	for i in 60:
		g.step(0.016)
	check_eq(g.shown_value, 250.0, "contagem sobe até o valor")
	check_eq(m.text, "PV 250/300", "texto final")


func test_ghost_new_damage_while_trailing_keeps_old_trail() -> void:
	var m := _meter()
	var g := _ghost(m)
	m.set_values(200.0, 300.0, "PV 200/300")
	g.step(0.0)
	for i in 30:
		g.step(0.016)
	var mid := g.ghost_fraction
	m.set_values(100.0, 300.0, "PV 100/300")
	g.step(0.0)
	check_near(g.ghost_fraction, mid, 0.0001, "a mancha não volta nem avança")
	for i in 200:
		g.step(0.016)
	check_near(g.ghost_fraction, 100.0 / 300.0, 0.0001, "converge ao novo valor")


func test_ghost_reduced_motion_snaps_instantly() -> void:
	set_setting("reduce_camera_motion", true)
	var m := _meter()
	var g := _ghost(m)
	m.set_values(100.0, 300.0, "PV 100/300")
	g.step(0.016)
	check_near(g.ghost_fraction, 100.0 / 300.0, 0.0001, "sem mancha")
	check_eq(g.shown_value, 100.0, "sem contagem")
	check_eq(m.text, "PV 100/300", "texto direto")


func test_ghost_leaves_foreign_text_alone() -> void:
	var m := _meter()
	var g := _ghost(m)
	m.set_values(100.0, 300.0, "Sem números")
	g.step(0.016)
	for i in 60:
		g.step(0.016)
	check_eq(m.text, "Sem números", "texto sem padrão não é reescrito")


func test_binder_attaches_ghost_to_status_panel_meters_only() -> void:
	var root := make_root()
	var status := UiStatusPanel.new()
	root.add_child(status)
	var echo := UiEchoWidget.new()
	root.add_child(echo)
	check(_has_ghost(status.hp_meter) and _has_ghost(status.mana_meter), "PV e mana ganham fantasma")
	check(not _ghost_below(echo), "histórico do eco (pontos da forja) não ganha")
	var opt_in := UiMeter.new()
	opt_in.set_meta(UiMotionBinder.META_GHOST_METER, true)
	root.add_child(opt_in)
	check(_has_ghost(opt_in), "meta força a barra fantasma")


func _ghost_below(n: Node) -> bool:
	if n is UiMeterGhost:
		return true
	for ch in n.get_children():
		if _ghost_below(ch):
			return true
	return false


func _has_ghost(m: Node) -> bool:
	for ch in m.get_children():
		if ch is UiMeterGhost:
			return true
	return false


func _hud() -> UiHud:
	var hud := UiHud.new(bus)
	add(hud)
	hud.add_child(UiMotionBinder.new(bus))
	return hud


func test_hud_refused_echo_shakes_the_echo_widget() -> void:
	var hud := _hud()
	bus.echo_result.emit("p1", "no_history")
	check(UiMotion.is_animating(hud.echo, UiMotion.CH_SHAKE), "V negado treme")
	UiMotion.settle(hud.echo)
	var rest_pos := hud.echo.position
	bus.echo_result.emit("p1", "blocked")
	UiMotion.settle(hud.echo)
	check_eq(hud.echo.position, rest_pos, "posição exata depois")
	bus.echo_result.emit("p1", "confirmed")
	check(not UiMotion.is_animating(hud.echo, UiMotion.CH_SHAKE), "confirmado não treme")


func test_hud_new_objective_and_echo_charge_pulse() -> void:
	var hud := _hud()
	bus.objective_changed.emit("Ative os altares")
	check(UiMotion.is_animating(hud.objective, UiMotion.CH_PULSE), "objetivo novo pulsa")
	UiMotion.settle(hud.objective)
	bus.objective_changed.emit("Ative os altares")
	check(not UiMotion.is_animating(hud.objective, UiMotion.CH_PULSE), "mesmo texto não repete")
	bus.echo_state_changed.emit("p1", 1, 2.0, false)
	check(not UiMotion.is_animating(hud.echo, UiMotion.CH_PULSE), "primeiro estado só registra")
	bus.echo_state_changed.emit("p1", 2, 2.0, false)
	check(UiMotion.is_animating(hud.echo, UiMotion.CH_PULSE), "carga recarregada pulsa")
	UiMotion.settle(hud.echo)
	check_eq(hud.echo.scale, Vector2.ONE, "escala exata")


func test_hud_t_ready_pulses_slot() -> void:
	var hud := _hud()
	bus.ability_cooldowns_changed.emit("p1", {"t": 5.0})
	bus.ability_cooldowns_changed.emit("p1", {"t": 0.0})
	var slot: Control = null
	for s in hud.abilities.find_children("*", "UiAbilitySlot", true, false):
		if str(s.get("slot")) == "t":
			slot = s
	check(slot != null, "slot T existe")
	if slot != null:
		check(UiMotion.is_animating(slot, UiMotion.CH_PULSE), "T pronto pulsa")


func test_hud_prompt_enters_and_leaves_with_animation() -> void:
	var hud := _hud()
	bus.interact_target_changed.emit("altar", "Ativar", "Altar")
	check(hud.prompt.visible, "prompt visível")
	check_eq(hud.prompt.modulate.a, 0.0, "entra do transparente")
	UiMotion.settle(hud.prompt)
	check_eq(hud.prompt.modulate, Color.WHITE, "opaco")
	check_eq(hud.prompt.scale, Vector2.ONE, "escala exata")
	bus.interact_target_changed.emit("", "", "")
	check(not hud.prompt.visible, "o widget esconde na hora")
	await wait_until(func() -> bool: return hud.prompt.visible)
	check(hud.prompt.visible and UiMotion.is_animating(hud.prompt), "saída animada")
	UiMotion.settle(hud.prompt)
	check(not hud.prompt.visible, "escondido no fim")
	check_eq(hud.prompt.modulate, Color.WHITE, "pronto para a próxima entrada")


func test_hud_prompt_new_target_cancels_exit() -> void:
	var hud := _hud()
	bus.interact_target_changed.emit("a", "Ativar", "Altar")
	UiMotion.settle(hud.prompt)
	bus.interact_target_changed.emit("", "", "")
	await wait_until(func() -> bool: return hud.prompt.visible)
	bus.interact_target_changed.emit("b", "Abrir", "Baú")
	check(hud.prompt.visible, "visível")
	check(not hud.prompt.has_meta(UiMotion.META_GHOST), "saída cancelada")
	UiMotion.settle(hud.prompt)
	check(hud.prompt.visible, "continua visível")
	check_eq(hud.prompt.modulate, Color.WHITE, "opaco")


func test_hud_subtitle_fades_in_and_out() -> void:
	var hud := _hud()
	bus.subtitle.emit("Sinos à direita.", Vector3.RIGHT, 0.5)
	check(hud.subtitles.visible, "legenda visível")
	check_eq(hud.subtitles.modulate.a, 0.0, "aparece de transparente")
	UiMotion.settle(hud.subtitles)
	check_eq(hud.subtitles.modulate, Color.WHITE, "opaca")
	hud.subtitles.tick(1.0)
	await wait_until(func() -> bool: return hud.subtitles.visible)
	check(hud.subtitles.visible and UiMotion.is_animating(hud.subtitles), "saída animada")
	UiMotion.settle(hud.subtitles)
	check(not hud.subtitles.visible, "escondida")
	check_eq(hud.subtitles.modulate, Color.WHITE, "repouso")
