class_name UiArtMeter
extends UiMeter
## Barra da arte nova: o trilho é desenhado inteiro e o preenchimento é cortado no canal
## do trilho. `fill` vira tom multiplicador (branco = cor original da peça).
## Com `text_band` > 0, o texto sai numa faixa acima do trilho, fora do preenchimento
## (PV e mana); com 0, o texto fica sobre o trilho (chefe).

const LABEL_FONT_PX := 17
## Canal do trilho barra-trilho (222 × 9 dentro de 240 × 18), em frações do trilho.
const TRACK_CHANNEL := Rect2(0.0375, 0.25, 0.925, 0.5)

var track_piece: String = ""
var fill_piece: String = ""
var channel: Rect2 = Rect2(0, 0, 1, 1)
var text_band: float = 0.0   # px reservados no alto para o texto (0 = sobre o trilho)


func _init(p_fill_piece: String = "", p_track_piece: String = "", p_size: Vector2 = Vector2(240, 18),
		p_channel: Rect2 = TRACK_CHANNEL) -> void:
	super(Color.WHITE, p_size)
	fill_piece = p_fill_piece
	track_piece = p_track_piece
	channel = p_channel


## Retângulo do trilho dentro do medidor (abaixo da faixa de texto).
func track_box() -> Rect2:
	return Rect2(0.0, text_band, size.x, maxf(size.y - text_band, 0.0))


func _draw() -> void:
	var box := track_box()
	var track := UiHudArt.hud(track_piece)
	if track != null:
		draw_texture_rect(track, box, false)
	var fill_tex := UiHudArt.hud(fill_piece)
	var ch := Rect2(box.position + channel.position * box.size, channel.size * box.size)
	var f := fraction()
	if fill_tex != null and ch.size.x * f > 0.5:
		var src := Rect2(0, 0, fill_tex.get_width() * f, fill_tex.get_height())
		var dst := Rect2(ch.position, Vector2(ch.size.x * f, ch.size.y))
		draw_texture_rect_region(fill_tex, dst, src, fill)
	_draw_value_text()


func _draw_value_text() -> void:
	if text == "":
		return
	if text_band > 0.0:
		UiSkillArt.draw_label(self, Vector2(size.x * 0.5, text_band * 0.5), text, LABEL_FONT_PX, size.x)
	else:
		UiSkillArt.draw_label(self, size * 0.5, text, LABEL_FONT_PX, size.x - 8.0)
