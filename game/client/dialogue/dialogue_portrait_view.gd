class_name DialoguePortraitView
extends Control
## Retrato em busto do falante, à esquerda, cortado pela borda de baixo.
## Sem arquivo para o falante, mostra o provisório genérico com a inicial (sem erro).

const INITIAL_CENTER := Vector2(0.54, 0.33)   # fração do retrato onde fica a inicial do provisório

var current_key: String = ""
var placeholder_used: bool = false
var _tex: TextureRect
var _initial: Label
var _rest: Rect2 = Rect2()
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex = TextureRect.new()
	_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tex)
	_initial = Label.new()
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_initial.add_theme_font_override("font", UiTheme.serif_font())
	_initial.add_theme_font_size_override("font_size", DialogueSkin.FONT_INITIAL)
	_initial.add_theme_color_override("font_color", DialogueSkin.CREAM)
	_initial.add_theme_color_override("font_outline_color", DialogueSkin.SEPIA)
	_initial.add_theme_constant_override("outline_size", 6)
	_initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_initial)


func set_rest_rect(rect: Rect2) -> void:
	_rest = rect
	if _tween == null or not _tween.is_running():
		position = rect.position
	size = rect.size
	_initial.size = Vector2(rect.size.x * 0.5, rect.size.y * 0.2)
	_initial.position = rect.size * INITIAL_CENTER - _initial.size * 0.5


func rest_rect() -> Rect2:
	return _rest


func texture() -> Texture2D:
	return _tex.texture


## Escolhe a imagem do falante. Devolve true se trocou de imagem.
func present(meta: Dictionary, shown_name: String) -> bool:
	var kind := String(meta.get("speaker_kind", "npc"))
	var id := String(meta.get("speaker_id", ""))
	var path := DialoguePortraits.resolve(kind, id, String(meta.get("expression", "")), String(meta.get("portrait", "")))
	var key := path if path != "" else "provisorio:" + shown_name
	if key == current_key:
		return false
	current_key = key
	var tex := DialoguePortraits.load_texture(path)
	placeholder_used = tex == null
	if placeholder_used:
		tex = DialoguePortraits.placeholder()
	_tex.texture = tex
	_initial.visible = placeholder_used
	_initial.text = shown_name.substr(0, 1).to_upper()
	return true


## Entrada: desliza da esquerda com fusão.
func enter(seconds: float) -> void:
	_kill()
	visible = true
	modulate.a = 0.0
	var slide := 0.0 if DialogueSkin.reduced() else DialogueSkin.PORTRAIT_SLIDE_PX
	position = _rest.position - Vector2(slide, 0.0)
	_tween = _ease(create_tween()).set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, seconds)
	_tween.tween_property(self, "position", _rest.position, seconds)


## Troca de falante: some rápido para a esquerda e volta com a imagem nova (já aplicada).
func swap(seconds: float) -> void:
	_kill()
	var slide := 0.0 if DialogueSkin.reduced() else DialogueSkin.PORTRAIT_SLIDE_PX * 0.35
	modulate.a = 0.0
	position = _rest.position - Vector2(slide, 0.0)
	_tween = _ease(create_tween()).set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, seconds)
	_tween.tween_property(self, "position", _rest.position, seconds)


func leave(seconds: float) -> void:
	_kill()
	_tween = _ease(create_tween()).set_parallel(true)
	_tween.tween_property(self, "modulate:a", 0.0, seconds)
	if not DialogueSkin.reduced():
		_tween.tween_property(self, "position", _rest.position - Vector2(DialogueSkin.PORTRAIT_SLIDE_PX * 0.5, 0.0), seconds)


func reset() -> void:
	current_key = ""
	_kill()
	position = _rest.position
	modulate.a = 1.0


func settle() -> void:
	if _tween != null and _tween.is_valid():
		_tween.custom_step(100.0)


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


static func _ease(tw: Tween) -> Tween:
	tw.set_ease(Tween.EASE_OUT)
	tw.set_trans(Tween.TRANS_QUAD)
	return tw
