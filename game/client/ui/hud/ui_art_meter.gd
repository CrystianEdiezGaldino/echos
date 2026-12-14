class_name UiArtMeter
extends UiMeter
## Barra da arte nova: o trilho é desenhado inteiro e o preenchimento é cortado no canal
## do trilho. `fill` vira tom multiplicador (branco = cor original da peça).

const LABEL_FONT_PX := 15
## Canal do trilho barra-trilho (222 × 9 dentro de 240 × 18), em frações do trilho.
const TRACK_CHANNEL := Rect2(0.0375, 0.25, 0.925, 0.5)

var track_piece: String = ""
var fill_piece: String = ""
var channel: Rect2 = Rect2(0, 0, 1, 1)


func _init(p_fill_piece: String = "", p_track_piece: String = "", p_size: Vector2 = Vector2(240, 18),
		p_channel: Rect2 = TRACK_CHANNEL) -> void:
	super(Color.WHITE, p_size)
	fill_piece = p_fill_piece
	track_piece = p_track_piece
	channel = p_channel


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var track := UiHudArt.hud(track_piece)
	if track != null:
		draw_texture_rect(track, box, false)
	var fill_tex := UiHudArt.hud(fill_piece)
	var ch := Rect2(channel.position * size, channel.size * size)
	var f := fraction()
	if fill_tex != null and ch.size.x * f > 0.5:
		var src := Rect2(0, 0, fill_tex.get_width() * f, fill_tex.get_height())
		var dst := Rect2(ch.position, Vector2(ch.size.x * f, ch.size.y))
		draw_texture_rect_region(fill_tex, dst, src, fill)
	if text != "":
		UiSkillArt.draw_label(self, size * 0.5, text, LABEL_FONT_PX, size.x - 8.0)
