extends MotionTestCase
## Modal de papel, painel, tela, pulso e tremor.


func test_modal_opens_with_slide_and_settles_exactly() -> void:
	var root := make_root()
	var modal := make_modal(root)
	var paper := UiMotion.paper_of(modal)
	var back := UiMotion.backdrop_of(modal)
	check(paper is PanelContainer and back is ColorRect, "papel e fundo identificados")
	modal.visible = true
	check_eq(paper.position, MotionTestCase.REST_POS + Vector2(0, UiMotion.MODAL_SLIDE_PX), "começa abaixo")
	check_eq(paper.modulate.a, 0.0, "papel invisível no começo")
	check_eq(back.modulate.a, 0.0, "fundo claro no começo")
	UiMotion.settle(modal)
	check_eq(paper.position, MotionTestCase.REST_POS, "papel assenta na posição exata")
	check_eq(paper.modulate, Color.WHITE, "papel opaco")
	check_eq(back.modulate, Color.WHITE, "fundo escurecido por completo")
	check(modal.visible, "continua visível")


func test_modal_close_reverses_and_leaves_clean_rest_state() -> void:
	var modal := make_modal(make_root())
	modal.visible = true
	UiMotion.settle(modal)
	UiMotion.modal_close(modal)
	var tw := modal.get_meta(UiMotion.META_TWEEN + UiMotion.CH_MODAL) as Tween
	tw.custom_step(UiMotion.MODAL_CLOSE_SECONDS * 0.5)
	var paper := UiMotion.paper_of(modal)
	check(paper.position.y > MotionTestCase.REST_POS.y, "desliza para baixo ao fechar")
	check(paper.modulate.a < 1.0 and paper.modulate.a > 0.0, "esmaece")
	UiMotion.settle(modal)
	check(not modal.visible, "escondido ao fim")
	check_eq(paper.position, MotionTestCase.REST_POS, "repouso restaurado")
	check_eq(paper.modulate, Color.WHITE, "modulate restaurado")
	check_eq(UiMotion.backdrop_of(modal).modulate, Color.WHITE, "fundo restaurado")


func test_modal_reopen_during_close_does_not_jump_or_stack() -> void:
	var modal := make_modal(make_root())
	modal.visible = true
	UiMotion.settle(modal)
	UiMotion.modal_close(modal)
	(modal.get_meta(UiMotion.META_TWEEN + UiMotion.CH_MODAL) as Tween).custom_step(0.08)
	UiMotion.modal_open(modal)
	check_eq(count_tweens(modal), 1, "um tween só")
	UiMotion.settle(modal)
	check(modal.visible, "reaberto")
	check_eq(UiMotion.paper_of(modal).position, MotionTestCase.REST_POS, "posição exata")
	check_eq(UiMotion.paper_of(modal).modulate, Color.WHITE, "opaco")


func test_modal_reduced_motion_is_pure_fade() -> void:
	set_setting("reduce_camera_motion", true)
	var modal := make_modal(make_root())
	var paper := UiMotion.paper_of(modal)
	modal.visible = true
	check_eq(paper.position, MotionTestCase.REST_POS, "sem deslocamento no começo")
	check_eq(paper.scale, Vector2.ONE, "sem escala no começo")
	var tw := modal.get_meta(UiMotion.META_TWEEN + UiMotion.CH_MODAL) as Tween
	tw.custom_step(0.05)
	check_eq(paper.position, MotionTestCase.REST_POS, "sem deslocamento no meio")
	check_eq(paper.scale, Vector2.ONE, "sem escala no meio")
	check(paper.modulate.a > 0.0 and paper.modulate.a < 1.0, "fade acontece")
	UiMotion.settle(modal)
	check_eq(paper.modulate, Color.WHITE, "opaco no fim")


func test_modal_hidden_from_outside_resets_without_ghost_by_default() -> void:
	var modal := make_modal(make_root())
	modal.visible = true
	(modal.get_meta(UiMotion.META_TWEEN + UiMotion.CH_MODAL) as Tween).custom_step(0.05)
	modal.visible = false
	await tree.process_frame
	check(not modal.visible, "ninguém reexibe o modal escondido")
	check_eq(UiMotion.paper_of(modal).position, MotionTestCase.REST_POS, "estado limpo para reabrir")
	check_eq(UiMotion.paper_of(modal).modulate, Color.WHITE, "opaco para reabrir")


func test_modal_ghost_close_is_opt_in() -> void:
	var modal := make_modal(make_root())
	modal.set_meta(UiMotionBinder.META_GHOST_CLOSE, true)
	modal.visible = true
	UiMotion.settle(modal)
	modal.visible = false
	await wait_until(func() -> bool: return modal.visible)
	check(modal.visible and UiMotion.is_animating(modal, UiMotion.CH_MODAL), "fecha animando")
	UiMotion.settle(modal)
	check(not modal.visible, "escondido no fim")
	check_eq(UiMotion.paper_of(modal).modulate, Color.WHITE, "repouso")


func test_panel_in_container_fades_and_pops_without_moving() -> void:
	var root := make_root()
	var box := VBoxContainer.new()
	root.add_child(box)
	var panel := PanelContainer.new()
	panel.add_to_group(UiMotionBinder.GROUP_PANEL)
	panel.custom_minimum_size = Vector2(100, 40)
	panel.visible = false
	box.add_child(panel)
	panel.visible = true
	check_eq(panel.modulate.a, 0.0, "começa transparente")
	check(panel.scale.x < 1.0, "assenta de uma escala menor (dentro de Container)")
	UiMotion.settle(panel)
	check_eq(panel.scale, Vector2.ONE, "escala final exata")
	check_eq(panel.modulate, Color.WHITE, "opacidade final exata")


func test_free_panel_slides_and_settles() -> void:
	var root := make_root()
	var panel := PanelContainer.new()
	panel.add_to_group(UiMotionBinder.GROUP_PANEL)
	panel.position = MotionTestCase.REST_POS
	panel.visible = false
	root.add_child(panel)
	panel.visible = true
	check_eq(panel.position, MotionTestCase.REST_POS + Vector2(0, UiMotion.PANEL_SLIDE_PX), "entra deslizando")
	UiMotion.settle(panel)
	check_eq(panel.position, MotionTestCase.REST_POS, "posição exata")
	UiMotion.panel_exit(panel)
	UiMotion.settle(panel)
	check(not panel.visible, "saiu")
	check(is_rest(panel, MotionTestCase.REST_POS), "repouso restaurado depois da saída")


func test_screen_added_later_fades_in() -> void:
	var root := make_root()
	var screen := UiScreen.new("Teste")
	root.add_child(screen)
	await wait_until(func() -> bool: return UiMotion.is_animating(screen))
	check(screen.modulate.a < 1.0 or UiMotion.is_animating(screen), "tela nova faz fusão")
	UiMotion.settle(screen)
	check_eq(screen.modulate, Color.WHITE, "opaca no fim")


func test_pulse_returns_to_exact_rest() -> void:
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2(80, 30)
	add(c)
	UiMotion.pulse(c)
	var tw := c.get_meta(UiMotion.META_TWEEN + UiMotion.CH_PULSE) as Tween
	tw.custom_step(UiMotion.PULSE_SECONDS * 0.4)
	check(c.scale.x > 1.0, "cresce no pico")
	check_eq(c.self_modulate, UiMotion.PULSE_TINT, "clareia no pico")
	UiMotion.settle(c)
	check_eq(c.scale, Vector2.ONE, "escala exata")
	check_eq(c.self_modulate, Color.WHITE, "cor exata")
	check_eq(c.modulate, Color.WHITE, "modulate exato")


func test_pulse_without_flashes_never_brightens() -> void:
	set_setting("reduce_flashes", true)
	var c := PanelContainer.new()
	add(c)
	UiMotion.pulse(c)
	var tw := c.get_meta(UiMotion.META_TWEEN + UiMotion.CH_PULSE) as Tween
	for i in 8:
		tw.custom_step(0.04)
		check_eq(c.self_modulate, Color.WHITE, "sem clarão no passo %d" % i)
	check(c.scale.x >= 1.0, "ainda pulsa em escala")
	UiMotion.settle(c)
	check_eq(c.scale, Vector2.ONE, "volta")


func test_pulse_reduced_motion_is_fade_only() -> void:
	set_setting("reduce_camera_motion", true)
	var c := PanelContainer.new()
	add(c)
	UiMotion.pulse(c)
	var tw := c.get_meta(UiMotion.META_TWEEN + UiMotion.CH_PULSE) as Tween
	var lowest := 1.0
	for i in 12:
		tw.custom_step(0.03)
		check_eq(c.scale, Vector2.ONE, "sem escala")
		check_eq(c.self_modulate, Color.WHITE, "sem brilho")
		lowest = minf(lowest, c.modulate.a)
	check(lowest < 1.0, "cue por fade")
	UiMotion.settle(c)
	check_eq(c.modulate, Color.WHITE, "opacidade exata")


func test_shake_moves_sideways_and_returns_exactly() -> void:
	var c := Control.new()
	c.position = MotionTestCase.REST_POS
	c.size = Vector2(50, 20)
	add(c)
	UiMotion.shake(c)
	var tw := c.get_meta(UiMotion.META_TWEEN + UiMotion.CH_SHAKE) as Tween
	tw.custom_step(UiMotion.SHAKE_SECONDS / 7.0)
	check(c.position.x > MotionTestCase.REST_POS.x, "vai para o lado")
	check_eq(c.position.y, MotionTestCase.REST_POS.y, "só na horizontal")
	UiMotion.settle(c)
	check_eq(c.position, MotionTestCase.REST_POS, "posição exata no fim")


func test_repeated_shake_keeps_original_rest() -> void:
	var c := Control.new()
	c.position = MotionTestCase.REST_POS
	add(c)
	for i in 10:
		UiMotion.shake(c)
		(c.get_meta(UiMotion.META_TWEEN + UiMotion.CH_SHAKE) as Tween).custom_step(0.03)
	check_eq(count_tweens(c), 1, "um tween só")
	UiMotion.settle(c)
	check_eq(c.position, MotionTestCase.REST_POS, "rajada não desloca o repouso")


func test_shake_reduced_motion_has_no_displacement() -> void:
	set_setting("reduce_camera_motion", true)
	var c := Control.new()
	c.position = MotionTestCase.REST_POS
	add(c)
	UiMotion.shake(c)
	var tw := c.get_meta(UiMotion.META_TWEEN + UiMotion.CH_SHAKE) as Tween
	for i in 8:
		tw.custom_step(0.03)
		check_eq(c.position, MotionTestCase.REST_POS, "posição intacta")
	UiMotion.settle(c)
	check_eq(c.modulate, Color.WHITE, "opacidade exata")
