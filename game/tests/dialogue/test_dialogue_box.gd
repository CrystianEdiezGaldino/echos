extends TestCase
## Tela de diálogo: texto letra por letra, navegação das escolhas por teclado e mouse,
## retrato ausente cai no provisório e tudo cabe na tela (1920×1080, 1280×720, escala 0,8–1,5).

const Fx = preload("res://tests/dialogue/dialogue_fixture.gd")

var box: DialogueBox
var runner: DialogueRunner
var made: Array = []


func before_each() -> void:
	Fx.register()
	made.clear()
	box = DialogueBox.new()
	tree.root.add_child(box)
	runner = DialogueRunner.new()
	runner.choice_made.connect(func(_npc, index, _choice): made.append(index))


func after_each() -> void:
	runner.cancel()
	box.queue_free()
	Fx.unregister()


func _press_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	tree.root.push_input(ev)


func _press_key(key: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.pressed = true
	tree.root.push_input(ev)


func _to_question() -> void:
	check(runner.start(Fx.KEY, Fx.ctx()), "inicia")
	box.finish_typing()
	runner.advance()
	box.finish_typing()
	box.finish_animations()


func test_interact_completes_text_before_advancing() -> void:
	check(runner.start(Fx.KEY, Fx.ctx()), "inicia")
	check(box.visible and box.is_open(), "aberta")
	check(box.is_typing(), "escrevendo letra por letra")
	_press_action("interact")
	check(not box.is_typing(), "E completa o texto")
	check_eq(String(runner.current_line().get("text", "")), "Linha um.", "E não avançou a fala")


func test_keyboard_moves_focus_and_confirms_choice() -> void:
	_to_question()
	check_eq(box.choice_count(), 3, "três escolhas visíveis")
	check_eq(box.focused_choice(), 0, "foco na primeira")
	_press_action("ui_down")
	check_eq(box.focused_choice(), 1, "seta para baixo")
	_press_key(KEY_S)
	check_eq(box.focused_choice(), 2, "S para baixo")
	_press_key(KEY_S)
	check_eq(box.focused_choice(), 0, "volta ao início")
	_press_key(KEY_W)
	check_eq(box.focused_choice(), 2, "W para cima, com volta")
	_press_action("ui_up")
	check_eq(box.focused_choice(), 1, "seta para cima")
	check(box.choice_item(1).is_focused(), "faixa em foco acesa")
	_press_action("interact")
	check_eq(made, [1], "E confirma a escolha em foco")
	check_eq(box.choice_count(), 0, "escolhas somem após escolher")
	check_eq(box.speaker_name(), "Vigia", "fala do tópico escolhido")


func test_number_key_and_mouse_pick() -> void:
	_to_question()
	_press_key(KEY_1)
	check_eq(made, [0], "tecla 1 escolhe a primeira")
	runner.cancel()
	box.finish_animations()
	made.clear()
	_to_question()
	box.choice_item(2).button.pressed.emit()
	check_eq(made, [2], "clique escolhe")
	check(not runner.active, "'Agora não' encerra")


func test_chance_tag_text() -> void:
	_to_question()
	check_eq(box.choice_item(1).tag_text, "(Furtividade) 50%", "etiqueta de chance")
	check_eq(box.choice_item(0).tag_text, "", "sem teste, sem etiqueta")
	check_eq(DialogueChoiceItem.chance_text({"skill": "Força", "chance": 0.755}), "(Força) 76%", "arredonda")


func test_missing_portrait_falls_back_to_placeholder() -> void:
	_to_question()
	check(not box.portrait_is_placeholder(), "Iara tem rascunho no caminho do npc")
	box.choice_item(1).button.pressed.emit()
	check(box.portrait_is_placeholder(), "inimigo sem arquivo usa o provisório")
	check(box.portrait_texture() != null, "provisório tem imagem")


func test_box_fits_screen_at_both_resolutions_and_scales() -> void:
	for vp in [Vector2(1920, 1080), Vector2(1280, 720)]:
		for s in [0.8, 1.0, 1.5]:
			box.layout_for(vp, s)
			var screen := Rect2(Vector2.ZERO, vp)
			var r: Dictionary = box.screen_rects()
			var tag := "%dx%d @%.1f" % [vp.x, vp.y, s]
			for key in ["band", "text", "plate"]:
				check(screen.encloses(r[key] as Rect2), "%s dentro da tela em %s: %s" % [key, tag, str(r[key])])
			var p: Rect2 = r["portrait"]
			check(p.position.x >= 0.0 and p.position.y > 0.0, "retrato começa na tela em %s" % tag)
			check(p.end.y > vp.y, "retrato cortado pela borda de baixo em %s" % tag)
			check_near(p.size.y / vp.y, 0.6 * (1.0 + (s - 1.0) * 0.5), 0.001, "altura do retrato em %s" % tag)
			check((r["text"] as Rect2).position.x >= p.end.x, "texto à direita do retrato em %s" % tag)


func test_box_covers_viewport_under_canvas_layer() -> void:
	var layer := CanvasLayer.new()
	tree.root.add_child(layer)
	var b := DialogueBox.new()
	layer.add_child(b)
	var vp := b.get_viewport_rect().size
	check(vp.x > 0.0 and vp.y > 0.0, "viewport com tamanho")
	check_eq(b.get_global_rect(), Rect2(Vector2.ZERO, vp), "caixa cobre a tela inteira sob a CanvasLayer")
	var band: Rect2 = b.screen_rects()["band"]
	check(Rect2(Vector2.ZERO, vp).encloses(band), "faixa dentro do viewport real: %s" % str(band))
	check(band.end.y > vp.y * 0.75, "faixa na parte de baixo")
	layer.queue_free()


func test_choices_sit_right_of_portrait_above_band() -> void:
	_to_question()
	box.layout_for(Vector2(1920, 1080), 1.0)
	var r: Dictionary = box.screen_rects()
	var c: Rect2 = r["choices"]
	check(c.position.x > (r["portrait"] as Rect2).end.x, "escolhas à direita do retrato")
	check(c.end.y <= (r["band"] as Rect2).position.y, "escolhas acima da faixa")
	check(Rect2(0, 0, 1920, 1080).encloses(c), "escolhas na tela")


func test_closing_hides_after_animation() -> void:
	check(runner.start(Fx.KEY, Fx.ctx()), "inicia")
	runner.cancel()
	check(not box.is_open(), "fechada logo")
	box.finish_animations()
	check(not box.visible, "oculta ao fim da animação")
