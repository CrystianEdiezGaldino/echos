class_name DialogueBox
extends Control
## Tela de diálogo: retrato grande do falante à esquerda (cortado pela borda de baixo),
## placa do nome inclinada sobre a base do retrato, faixa de papel rasgado embaixo com o
## texto letra por letra e escolhas à direita do retrato. O fundo escurece e desfoca.
## Só apresenta: escuta EventBus (dialogue_started/line_meta/line/ended) e devolve a escolha
## por EventBus.dialogue_choice_picked. Quem avança a conversa é o DialogueController.
##
## Teclas enquanto aberta: E/Espaço completa o texto que está sendo escrito (e não avança);
## com escolhas, W/S ou setas movem o foco, E/Espaço confirma, 1–4 escolhe direto; mouse
## também. Com o texto completo e sem escolhas, E segue para o controlador (avançar).
## Uso: `layer.add_child(DialogueBox.new())` numa CanvasLayer.

signal choice_picked(index: int)

const NUMBER_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4]
const NUMPAD_KEYS := [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4]
const PLATE_SLICE := Vector4i(40, 0, 40, 0)
const NARRATOR_KIND := "narrador"  # NPC de narração (anil.json): a fala vai para a legenda, não para esta caixa

var layout: DialogueLayout
var _backdrop: DialogueBackdrop
var _back: Control
var _band: NinePatchRect
var _portrait: DialoguePortraitView
var _front: Control
var _plate: NinePatchRect
var _name: Label
var _text: DialogueText
var _hint: Label
var _choices: DialogueChoiceList
var _open: bool = false
var _narrating: bool = false
var _narration: NarrationLayer
var _meta: Dictionary = {}
var _tweens: Array[Tween] = []


func _ready() -> void:
	_build()
	visible = false
	EventBus.dialogue_started.connect(_on_started)
	EventBus.dialogue_line_meta.connect(_on_meta)
	EventBus.dialogue_line.connect(_on_line)
	EventBus.dialogue_ended.connect(_on_ended)
	get_viewport().size_changed.connect(relayout)
	var settings := UiTheme.settings_node()
	if settings != null:
		settings.changed.connect(_on_setting_changed)
	relayout()


# --- Estado (para o controlador, a demo e os testes) ---

func is_open() -> bool:
	return _open


func is_typing() -> bool:
	return _text.is_typing()


func finish_typing() -> void:
	_text.complete()


## Termina na hora toda animação em andamento (estado final exato).
func finish_animations() -> void:
	for tw in _tweens.duplicate():
		if tw.is_valid():
			tw.custom_step(100.0)
	_tweens.clear()
	_portrait.settle()
	_choices.settle()
	for c in [_band, _text, _hint]:
		UiMotion.settle(c)


func choice_count() -> int:
	return _choices.count() if _choices.is_open() else 0


func focused_choice() -> int:
	return _choices.focused if _choices.is_open() else -1


func choice_item(index: int) -> DialogueChoiceItem:
	return _choices.items[index] if index >= 0 and index < _choices.items.size() else null


func portrait_is_placeholder() -> bool:
	return _portrait.placeholder_used


func portrait_texture() -> Texture2D:
	return _portrait.texture()


func speaker_name() -> String:
	return _name.text


## Retângulos na tela (pixels do viewport), para conferir que tudo cabe.
func screen_rects() -> Dictionary:
	return {
		"portrait": layout.portrait,
		"band": layout.to_screen(layout.band),
		"text": layout.to_screen(layout.text),
		"plate": layout.to_screen(Rect2(layout.plate_center - DialogueSkin.PLATE_SIZE * 0.5, DialogueSkin.PLATE_SIZE)),
		"choices": layout.to_screen(Rect2(_choices.position, _choices.size)),
	}


# --- Montagem e geometria ---

func _build() -> void:
	# Âncoras no canto e tamanho explícito: sob uma CanvasLayer, âncoras de tela cheia dão 0×0.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mount_narration()
	_backdrop = DialogueBackdrop.new()
	add_child(_backdrop)
	_back = _layer()
	_band = DialogueSkin.nine("faixa-texto.png", DialogueSkin.BAND_SLICE)
	_back.add_child(_band)
	_portrait = DialoguePortraitView.new()
	add_child(_portrait)
	_front = _layer()
	_build_plate()
	_text = DialogueText.new()
	_text.typing_finished.connect(_on_typing_finished)
	_front.add_child(_text)
	_hint = _label(DialogueSkin.FONT_HINT, DialogueSkin.HINT, DialogueSkin.text_font())
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_front.add_child(_hint)
	_choices = DialogueChoiceList.new()
	_choices.picked.connect(_on_picked)
	_front.add_child(_choices)
	_front.add_child(UiMotionBinder.new())


## A narração (legenda, cartão, prólogo) fica numa CanvasLayer própria, fora da visibilidade desta caixa.
func _mount_narration() -> void:
	var overlay := CanvasLayer.new()
	overlay.layer = NarrationLayer.LAYER
	add_child(overlay)
	_narration = NarrationLayer.new()
	overlay.add_child(_narration)


func narration() -> NarrationLayer:
	return _narration


func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _build_plate() -> void:
	_plate = DialogueSkin.nine("placa-nome.png", PLATE_SLICE)
	_plate.size = DialogueSkin.PLATE_SIZE
	_plate.pivot_offset = DialogueSkin.PLATE_SIZE * 0.5
	_plate.rotation_degrees = DialogueSkin.PLATE_TILT_DEG
	_front.add_child(_plate)
	_name = _label(DialogueSkin.FONT_NAME, DialogueSkin.CREAM, UiTheme.serif_font())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.set_anchors_preset(Control.PRESET_FULL_RECT)
	_plate.add_child(_name)


static func _label(font_size: int, color: Color, font: Font) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func relayout() -> void:
	if not is_inside_tree():
		return
	layout_for(get_viewport_rect().size, float(UiTheme.setting("ui_scale", 1.0)))


## Aplica a geometria para um viewport e uma escala (a escala segue Settings.ui_scale).
func layout_for(vp: Vector2, ui_scale: float) -> void:
	layout = DialogueLayout.compute(vp, ui_scale)
	position = Vector2.ZERO
	size = vp
	_backdrop.position = Vector2.ZERO
	_backdrop.size = vp
	for c in [_back, _front]:
		UiScale.apply(c, vp, layout.ui_scale)
	_band.position = layout.band.position
	_band.size = layout.band.size
	_portrait.set_rest_rect(layout.portrait)
	_plate.position = layout.plate_center - DialogueSkin.PLATE_SIZE * 0.5
	_text.position = layout.text.position
	_text.size = layout.text.size
	_hint.position = layout.hint.position
	_hint.size = layout.hint.size
	_choices.place_at(layout.choices_bottom_left, layout.choices_width)


func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "ui_scale":
		relayout()


# --- EventBus ---

func _on_started(npc_id: String) -> void:
	var data := DialogueLibrary.load_npc(npc_id)
	_narrating = String(data.get("speaker_kind", "npc")) == NARRATOR_KIND
	if _narrating:
		return
	var shown := String(data.get("display_name", npc_id))
	_name.text = shown
	_portrait.present({
		"speaker_id": String(data.get("npc_id", npc_id)),
		"speaker_kind": String(data.get("speaker_kind", "npc")),
		"portrait": String(data.get("portrait", "")),
	}, shown)
	_text.clear_line()
	_open_screen()


func _on_meta(meta: Dictionary) -> void:
	_meta = meta


func _on_line(speaker: String, text: String) -> void:
	var meta := _meta
	_meta = {}
	if _narrating:
		return
	if not _open:
		_open_screen()
	var opening := _portrait.modulate.a < 1.0
	if _portrait.present(meta, speaker) and not opening and not meta.is_empty():
		_portrait.swap(DialogueSkin.SWAP_SECONDS)
	if speaker != _name.text:
		_name.text = speaker
		_fade_in(_plate, DialogueSkin.SWAP_SECONDS, 0.0)
	_choices.clear()
	_choices.set_choices(meta.get("choices", []) as Array)
	_choices.place_at(layout.choices_bottom_left, layout.choices_width)
	_text.show_line(text)
	_update_hint()


func _on_ended(_npc_id: String) -> void:
	_narrating = false
	_close_screen()


func _on_typing_finished() -> void:
	if _choices.count() > 0:
		_choices.reveal()
	_update_hint()


func _on_picked(index: int) -> void:
	_choices.clear()
	_update_hint()
	choice_picked.emit(index)
	EventBus.dialogue_choice_picked.emit(index)


func _update_hint() -> void:
	var key := UiKeys.label("interact")
	if _text.is_typing():
		_hint.text = ""
	elif _choices.is_open():
		_hint.text = "W/S escolher  ·  %s confirmar  ·  1–%d" % [key, _choices.count()]
	else:
		_hint.text = "%s  continuar" % key


# --- Animação de abrir e fechar ---

func _open_screen() -> void:
	_kill_tweens()
	_open = true
	visible = true
	relayout()
	_back.modulate.a = 1.0
	_front.modulate.a = 1.0
	_track(_backdrop.fade_to(1.0, DialogueSkin.BACKDROP_SECONDS))
	_portrait.enter(DialogueSkin.OPEN_SECONDS)
	var rise := 0.0 if DialogueSkin.reduced() else DialogueSkin.BAND_RISE_PX
	UiMotion.appear(_band, DialogueSkin.OPEN_SECONDS, rise)
	UiMotion.appear(_text, DialogueSkin.OPEN_SECONDS, rise)
	UiMotion.appear(_hint, DialogueSkin.OPEN_SECONDS, rise)
	_fade_in(_plate, DialogueSkin.OPEN_SECONDS, DialogueSkin.PLATE_DELAY)


func _close_screen() -> void:
	if not _open:
		return
	_open = false
	_kill_tweens()
	_choices.clear()
	var seconds := DialogueSkin.CLOSE_SECONDS
	_track(_backdrop.fade_to(0.0, seconds))
	_portrait.leave(seconds)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_back, "modulate:a", 0.0, seconds)
	tw.tween_property(_front, "modulate:a", 0.0, seconds)
	tw.chain().tween_callback(_finish_close)
	_track(tw)


func _finish_close() -> void:
	if _open:
		return
	visible = false
	_text.clear_line()
	_back.modulate.a = 1.0
	_front.modulate.a = 1.0
	_portrait.reset()
	_backdrop.strength = 0.0


func _fade_in(c: CanvasItem, seconds: float, delay: float) -> void:
	c.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(c, "modulate:a", 1.0, seconds).set_delay(delay)
	_track(tw)


func _track(tw: Tween) -> void:
	_tweens.append(tw)


func _kill_tweens() -> void:
	for tw in _tweens:
		if tw.is_valid():
			tw.kill()
	_tweens.clear()
	_plate.modulate.a = 1.0


# --- Teclado ---

func _input(event: InputEvent) -> void:
	if not _open or not is_visible_in_tree() or event.is_echo():
		return
	if _text.is_typing():
		if _is_confirm(event):
			_text.complete()
			get_viewport().set_input_as_handled()
		return
	if not _choices.is_open():
		return
	var handled := true
	var number := _number_of(event)
	if number >= 0:
		handled = _choices.pick(number)
	elif _is_dir(event, ["ui_up", "move_up"], [KEY_W, KEY_UP]):
		_choices.move_focus(-1)
	elif _is_dir(event, ["ui_down", "move_down"], [KEY_S, KEY_DOWN]):
		_choices.move_focus(1)
	elif _is_confirm(event):
		_choices.pick()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


static func _is_confirm(event: InputEvent) -> bool:
	for action in ["interact", "ui_accept"]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			return true
	return false


static func _is_dir(event: InputEvent, actions: Array, keys: Array) -> bool:
	for action in actions:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			return true
	var key := event as InputEventKey
	return key != null and key.pressed and (keys.has(key.physical_keycode) or keys.has(key.keycode))


static func _number_of(event: InputEvent) -> int:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return -1
	for i in NUMBER_KEYS.size():
		if key.keycode == NUMBER_KEYS[i] or key.physical_keycode == NUMBER_KEYS[i] or key.keycode == NUMPAD_KEYS[i]:
			return i
	return -1
