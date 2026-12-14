class_name DialogueChoiceList
extends Control
## Coluna de escolhas à direita do retrato. Entra em cascata; a escolha em foco acende
## (faixa quente, borda de eco, espiral) e cresce um pouco (UiMotionBinder).
## O pai posiciona a coluna pela borda de baixo (bottom_left) e a largura.

signal picked(index: int)

var focused: int = -1
var items: Array[DialogueChoiceItem] = []
var _bottom_left: Vector2 = Vector2.ZERO
var _tweens: Array[Tween] = []
var _open: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Prepara as escolhas (escondidas até reveal()).
func set_choices(choices: Array) -> void:
	clear()
	var n := mini(choices.size(), DialogueSkin.MAX_CHOICES)
	if choices.size() > n:
		push_error("DialogueChoiceList: só %d escolhas cabem; %d ignoradas" % [n, choices.size() - n])
	for i in n:
		var item := DialogueChoiceItem.new()
		item.setup(i, choices[i] as Dictionary)
		item.chosen.connect(_on_chosen)
		item.hovered.connect(focus_index)
		item.visible = false
		add_child(item)
		items.append(item)
	_place()


func count() -> int:
	return items.size()


func is_open() -> bool:
	return _open


## Mostra as escolhas em cascata e põe o foco na primeira.
func reveal() -> void:
	if items.is_empty() or _open:
		return
	_open = true
	_kill_tweens()
	var reduced := DialogueSkin.reduced()
	for i in items.size():
		var item := items[i]
		var rest := item.position
		item.visible = true
		item.modulate.a = 0.0
		if not reduced:
			item.position = rest + Vector2(DialogueSkin.CHOICE_SLIDE_PX, 0.0)
		var tw := create_tween().set_parallel(true)
		tw.set_ease(Tween.EASE_OUT)
		tw.set_trans(Tween.TRANS_QUAD)
		var delay := DialogueSkin.CHOICE_STAGGER * i
		tw.tween_property(item, "modulate:a", 1.0, DialogueSkin.CHOICE_SECONDS).set_delay(delay)
		tw.tween_property(item, "position", rest, DialogueSkin.CHOICE_SECONDS).set_delay(delay)
		_tweens.append(tw)
	focus_index(0)


func clear() -> void:
	_kill_tweens()
	for item in items:
		if is_instance_valid(item):
			if item.button.has_focus():
				item.button.release_focus()
			remove_child(item)
			item.queue_free()
	items.clear()
	focused = -1
	_open = false


## Move o foco (com volta ao início/fim).
func move_focus(delta: int) -> void:
	if not _open or items.is_empty():
		return
	focus_index(posmod(focused + delta, items.size()))


func focus_index(index: int) -> void:
	if not _open or index < 0 or index >= items.size():
		return
	focused = index
	for i in items.size():
		items[i].set_focused(i == index)


## Confirma a escolha em foco (ou a de índice dado). Falso se não há escolhas abertas.
func pick(index: int = -2) -> bool:
	var i := focused if index == -2 else index
	if not _open or i < 0 or i >= items.size():
		return false
	picked.emit(i)
	return true


func settle() -> void:
	for tw in _tweens:
		if tw.is_valid():
			tw.custom_step(100.0)
	_tweens.clear()


## Coloca a coluna com a borda de baixo em `bottom_left` (coordenadas do pai).
func place_at(bottom_left: Vector2, width: float) -> void:
	_bottom_left = bottom_left
	size.x = width
	_place()


func _place() -> void:
	var y := 0.0
	for item in items:
		item.position = Vector2(0.0, y)
		y += item.item_size().y + DialogueSkin.CHOICE_GAP
	var h := maxf(y - DialogueSkin.CHOICE_GAP, 0.0)
	size.y = h
	position = _bottom_left - Vector2(0.0, h)


func _on_chosen(index: int) -> void:
	focus_index(index)
	pick(index)


func _kill_tweens() -> void:
	for tw in _tweens:
		if tw.is_valid():
			tw.kill()
	_tweens.clear()
