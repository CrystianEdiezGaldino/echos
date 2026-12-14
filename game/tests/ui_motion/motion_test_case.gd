class_name MotionTestCase
extends UiTestCase
## Base dos testes de animação: raiz de UI com binder e utilitários de estado.

const REST_POS := Vector2(100, 50)


func make_root(with_binder: bool = true) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add(root)
	if with_binder:
		root.add_child(UiMotionBinder.new(bus))
	return root


func make_button(parent: Node, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = "Teste"
	b.custom_minimum_size = Vector2(200, 50)
	b.disabled = disabled
	parent.add_child(b)
	return b


## Modal de papel: Control em `ui_modal` com fundo (ColorRect) e papel (PanelContainer).
func make_modal(parent: Node) -> Control:
	var modal := Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_to_group(UiMotionBinder.GROUP_MODAL)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.5)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(back)
	var paper := PanelContainer.new()
	paper.position = REST_POS
	paper.custom_minimum_size = Vector2(300, 200)
	modal.add_child(paper)
	modal.visible = false
	parent.add_child(modal)
	return modal


func count_tweens(node: Node) -> int:
	var n := 0
	for key in node.get_meta_list():
		if str(key).begins_with(UiMotion.META_TWEEN):
			var tw: Variant = node.get_meta(key)
			if tw is Tween and (tw as Tween).is_valid():
				n += 1
	return n


func set_setting(key: String, value: Variant) -> void:
	settings.set_value(key, value)


func is_rest(c: Control, pos: Vector2) -> bool:
	return c.position == pos and c.scale == Vector2.ONE and c.modulate == Color.WHITE


## Espera até `cond` ficar verdadeiro (chamadas adiadas podem levar um ou dois quadros).
func wait_until(cond: Callable, frames: int = 6) -> void:
	for i in frames:
		if cond.call():
			return
		await tree.process_frame
