class_name DialogueBox
extends PanelContainer
## Caixa de diálogo simples: nome, retrato e texto. Só apresenta: escuta EventBus.

var _portrait: TextureRect
var _placeholder: Label
var _name: Label
var _text: RichTextLabel
var _hint: Label


func _ready() -> void:
	_build()
	visible = false
	EventBus.dialogue_started.connect(_on_started)
	EventBus.dialogue_line.connect(_on_line)
	EventBus.dialogue_ended.connect(_on_ended)


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	custom_minimum_size = Vector2(0, 180)
	var row := HBoxContainer.new()
	add_child(row)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(140, 140)
	row.add_child(frame)
	_portrait = TextureRect.new()
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(_portrait)
	_placeholder = Label.new()
	_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_placeholder.add_theme_font_size_override("font_size", 56)
	frame.add_child(_placeholder)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 24)
	col.add_child(_name)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_text)
	_hint = Label.new()
	_hint.text = "[E] continuar"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_hint)


func _on_started(npc_id: String) -> void:
	var data := DialogueLibrary.load_npc(npc_id)
	var shown := String(data.get("display_name", npc_id))
	var path := String(data.get("portrait", ""))
	var tex: Texture2D = load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null
	_portrait.texture = tex
	_placeholder.visible = tex == null
	_placeholder.text = shown.substr(0, 1)
	_name.text = shown
	_text.text = ""
	visible = true


func _on_line(speaker: String, text: String) -> void:
	_name.text = speaker
	_text.text = text
	visible = true


func _on_ended(_npc_id: String) -> void:
	visible = false
	_text.text = ""
