extends MotionTestCase
## Botões: hover/foco/pressionar/desabilitado, estados finais exatos e sem tweens acumulados.

const HOVER := Vector2(UiMotion.HOVER_SCALE, UiMotion.HOVER_SCALE)
const PRESS := Vector2(UiMotion.PRESS_SCALE, UiMotion.PRESS_SCALE)


func test_hover_scales_up_and_lightens_then_returns_exactly() -> void:
	var b := make_button(make_root())
	b.mouse_entered.emit()
	UiMotion.settle(b)
	check_eq(b.scale, HOVER, "escala no hover")
	check_eq(b.self_modulate, UiMotion.HOVER_TINT, "clareia no hover")
	b.mouse_exited.emit()
	UiMotion.settle(b)
	check_eq(b.scale, Vector2.ONE, "escala volta a 1")
	check_eq(b.self_modulate, Color.WHITE, "cor volta ao branco")


func test_keyboard_focus_behaves_like_hover() -> void:
	var b := make_button(make_root())
	b.focus_entered.emit()
	UiMotion.settle(b)
	check_eq(b.scale, HOVER, "foco amplia")
	b.mouse_entered.emit()
	b.focus_exited.emit()
	UiMotion.settle(b)
	check_eq(b.scale, HOVER, "mouse ainda em cima mantém")
	b.mouse_exited.emit()
	UiMotion.settle(b)
	check_eq(b.scale, Vector2.ONE, "sem foco nem mouse volta")


func test_press_sinks_then_returns_to_hover() -> void:
	var b := make_button(make_root())
	b.mouse_entered.emit()
	b.button_down.emit()
	UiMotion.settle(b)
	check_eq(b.scale, PRESS, "afunda ao pressionar")
	b.button_up.emit()
	UiMotion.settle(b)
	check_eq(b.scale, HOVER, "solta e volta ao hover")
	b.mouse_exited.emit()
	UiMotion.settle(b)
	check_eq(b.scale, Vector2.ONE, "repouso")


func test_disabled_button_does_not_react_and_is_dimmed() -> void:
	var b := make_button(make_root(), true)
	check_eq(b.self_modulate, UiMotion.DISABLED_TINT, "desabilitado escurece ao ligar")
	b.mouse_entered.emit()
	UiMotion.settle(b)
	check_eq(b.scale, Vector2.ONE, "desabilitado não amplia")
	check_eq(b.self_modulate, UiMotion.DISABLED_TINT, "continua apagado")


func test_disabling_after_bind_is_detected_on_redraw() -> void:
	var b := make_button(make_root())
	await tree.process_frame
	b.disabled = true
	await tree.process_frame
	await tree.process_frame
	UiMotion.settle(b)
	check_eq(b.self_modulate, UiMotion.DISABLED_TINT, "desabilitar depois também apaga")
	b.disabled = false
	await tree.process_frame
	await tree.process_frame
	UiMotion.settle(b)
	check_eq(b.self_modulate, Color.WHITE, "reabilitar restaura")


func test_rapid_repeats_never_stack_tweens() -> void:
	var b := make_button(make_root())
	for i in 30:
		b.mouse_entered.emit()
		b.button_down.emit()
		b.button_up.emit()
		b.mouse_exited.emit()
	check(count_tweens(b) <= 1, "no máximo um tween no botão (%d)" % count_tweens(b))
	await tree.process_frame
	var mine := 0
	for tw in tree.get_processed_tweens():
		if tw.is_valid():
			mine += 1
	check(mine <= 2, "poucos tweens vivos na árvore (%d)" % mine)
	UiMotion.settle(b)
	check_eq(b.scale, Vector2.ONE, "estado final exato após rajada")
	check_eq(b.self_modulate, Color.WHITE, "cor final exata após rajada")


func test_buttons_added_later_are_bound() -> void:
	var root := make_root()
	var holder := VBoxContainer.new()
	root.add_child(holder)
	var late := make_button(holder)
	late.mouse_entered.emit()
	UiMotion.settle(late)
	check_eq(late.scale, HOVER, "botão em container adicionado depois")
	var deep := Control.new()
	holder.add_child(deep)
	var inner := make_button(deep)
	inner.mouse_entered.emit()
	UiMotion.settle(inner)
	check_eq(inner.scale, HOVER, "botão aninhado adicionado depois")
	var nested := VBoxContainer.new()
	var sub := make_button(nested)
	root.add_child(nested)
	sub.mouse_entered.emit()
	UiMotion.settle(sub)
	check_eq(sub.scale, HOVER, "subárvore inteira adicionada de uma vez")


func test_reduced_motion_hover_is_color_only() -> void:
	set_setting("reduce_camera_motion", true)
	var b := make_button(make_root())
	b.button_down.emit()
	b.mouse_entered.emit()
	var tw := b.get_meta(UiMotion.META_TWEEN + UiMotion.CH_BUTTON) as Tween
	tw.custom_step(0.03)
	check_eq(b.scale, Vector2.ONE, "sem escala no meio da animação")
	UiMotion.settle(b)
	check_eq(b.scale, Vector2.ONE, "sem escala no fim")
	check_eq(b.self_modulate, UiMotion.HOVER_TINT, "clarear continua")


func test_reduced_flashes_removes_lighten_but_keeps_scale() -> void:
	set_setting("reduce_flashes", true)
	var b := make_button(make_root())
	b.mouse_entered.emit()
	UiMotion.settle(b)
	check_eq(b.scale, HOVER, "escala permanece")
	check_eq(b.self_modulate, Color.WHITE, "sem clarão")


func test_settings_change_applies_live() -> void:
	var b := make_button(make_root())
	b.mouse_entered.emit()
	UiMotion.settle(b)
	check_eq(b.scale, HOVER, "antes")
	set_setting("reduce_camera_motion", true)
	UiMotion.settle(b)
	check_eq(b.scale, Vector2.ONE, "movimento reduzido liga ao vivo")


func test_real_time_hover_finishes_by_itself() -> void:
	var b := make_button(make_root())
	b.mouse_entered.emit()
	await tree.create_timer(UiMotion.HOVER_SECONDS + 0.2).timeout
	check_eq(b.scale, HOVER, "sem ajuda do teste")
	check(not UiMotion.is_animating(b), "tween terminou")


func test_hiding_a_hovered_button_resets_it() -> void:
	var b := make_button(make_root())
	b.mouse_entered.emit()
	UiMotion.settle(b)
	b.visible = false
	check_eq(b.scale, Vector2.ONE, "escondido volta ao repouso")
	check_eq(b.self_modulate, Color.WHITE, "sem cor presa")
