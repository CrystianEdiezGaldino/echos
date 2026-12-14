class_name PassMedal
extends Button
## Medalha de um patamar. Estados visuais distintos: bloqueada (arte com cadeado), alcançada,
## resgatada (selo verde) e premium sem passe (medalha escurecida com cadeado). O número do patamar
## e a palavra do estado ficam sempre visíveis abaixo da medalha; o alvo tem 120 x 140 px.

const CELL := Vector2(120, 130)
const MEDAL_SIZE := Vector2(80, 80)
const BADGE_SIZE := Vector2(34, 34)
const NUMBER_SIZE := 22
const WORD_SIZE := 20
const HOVER_FILL := Color(0.357, 0.278, 0.212, 0.10)
const VEIL_MODULATE := Color(0.45, 0.5, 0.6, 1.0)
const ART := "res://client/store/art/"
const MEDAL_FILES := {"locked": "medalha-bloqueada.png", "reached": "medalha-alcancada.png", "claimed": "medalha-resgatada.png"}
const STATE_NAMES := {"locked": "Bloqueada", "reached": "Alcançada", "claimed": "Resgatada"}
const TRACK_NAMES := {"free": "Gratuito", "premium": "Premium"}
const WORD_NO_PASS := "Sem passe"
const NO_PASS_SUFFIX := " · sem passe"
const BADGE_CLAIMED := "pronto.png"
const BADGE_LOCKED := "cadeado.png"

var _medal: TextureRect
var _badge: TextureRect
var _number: Label
var _word: Label


func _init() -> void:
	custom_minimum_size = CELL
	focus_mode = Control.FOCUS_ALL
	text = ""
	_build()
	_style()


func _build() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	add_child(col)
	var holder := Control.new()
	holder.custom_minimum_size = MEDAL_SIZE
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(holder)
	_medal = TextureRect.new()
	_medal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_medal)
	_badge = TextureRect.new()
	_badge.size = BADGE_SIZE
	_badge.position = MEDAL_SIZE - BADGE_SIZE
	_badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_badge)
	_number = StoreStyle.label("", NUMBER_SIZE, StoreStyle.INK, true)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_number)
	_word = StoreStyle.label("", WORD_SIZE, StoreStyle.INK)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_word)


func _style() -> void:
	var empty := StyleBoxEmpty.new()
	var hover := UiTheme.flat(HOVER_FILL, Color(0, 0, 0, 0), 0, 10, 0)
	add_theme_stylebox_override("normal", empty)
	add_theme_stylebox_override("disabled", empty)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", hover)
	add_theme_stylebox_override("focus", StoreStyle.focus_box(StoreStyle.FOCUS_ON_PAPER))


## Decide arte, véu, selo e palavra a partir do estado do patamar e do passe da conta.
static func look_of(cell: Dictionary, premium_track: bool, has_pass: bool) -> Dictionary:
	var state := String(cell["state"])
	var veil := premium_track and not has_pass
	var locked := state == "locked"
	var badge := ""
	var word: String = STATE_NAMES.get(state, state)
	if veil and not locked:
		badge = BADGE_LOCKED
		word = WORD_NO_PASS
	elif state == "claimed":
		badge = BADGE_CLAIMED
	return {"medal": state, "veil": veil, "badge": badge, "word": word}


func setup(tier: int, track: String, cell: Dictionary, has_pass: bool) -> void:
	var look := look_of(cell, track == "premium", has_pass)
	_medal.texture = _medal_texture(String(look["medal"]))
	_medal.modulate = VEIL_MODULATE if bool(look["veil"]) else Color.WHITE
	_badge.texture = _badge_texture(String(look["badge"]))
	_badge.visible = _badge.texture != null
	_number.text = str(tier)
	_word.text = String(look["word"])
	var state_name: String = STATE_NAMES.get(String(cell["state"]), String(cell["state"]))
	var suffix := NO_PASS_SUFFIX if bool(look["veil"]) and String(cell["state"]) != "locked" else ""
	tooltip_text = "Patamar %d · %s · %s · %s%s" % [tier, TRACK_NAMES.get(track, track), cell["name"], state_name, suffix]


static func _medal_texture(state: String) -> Texture2D:
	return load(ART + String(MEDAL_FILES.get(state, MEDAL_FILES["locked"]))) as Texture2D


static func _badge_texture(file: String) -> Texture2D:
	if file == "":
		return null
	return StoreStyle.symbol(file)
