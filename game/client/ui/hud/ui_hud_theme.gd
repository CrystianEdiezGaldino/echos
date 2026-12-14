class_name UiHudTheme
extends RefCounted
## Molduras da arte nova do HUD como variações de tema (HudStatus, HudPrompt...). Texto creme
## com serifa sobre o azul-marinho. No alto contraste as molduras viram caixas lisas opacas.
## Também traz as variações de tinta escura para o papel dentro do HUD (inventário): sem contorno,
## e em branco quando o alto contraste deixa o painel escuro.

const OUTLINE_SIZE := 4
const HC_BORDER := 2
const HC_RADIUS := 2
const HC_PAD := 8
const SEAL_VARIATION := "HudSeal"
const SEAL_BORDER := 2
const SEAL_RADIUS := 10
const SEAL_PAD := 4
## Placa chapada para o nome do chefe: a arte da placa é translúcida e some sobre o mundo claro.
const TITLE_VARIATION := "HudTitle"
const TITLE_BG_ALPHA := 0.94
const TITLE_PAD_H := 16
const TITLE_PAD_V := 3
## Variação de texto sobre papel -> tamanho da fonte em pixels.
const PAPER_SIZES := {"PaperInk": 20, "PaperTitle": 30, "PaperHint": 18, "PaperCoin": 24}
## Variação -> [peça, margens (esq, topo, dir, base), respiro do conteúdo (esq, topo, dir, base)], em lógico.
const FRAMES := {
	"HudStatus": ["painel-status", Vector4(19, 19, 19, 19), Vector4(14, 12, 14, 12)],
	"HudObjective": ["etiqueta-objetivo", Vector4(22, 8, 22, 8), Vector4(30, 4, 22, 4)],
	"HudNamePlate": ["placa-nome", Vector4(24, 8, 16, 8), Vector4(22, 0, 22, 0)],
	"HudTime": ["relogio", Vector4(48, 18, 18, 18), Vector4(44, 0, 14, 0)],
	"HudPrompt": ["aviso-interacao", Vector4(58, 12, 22, 12), Vector4(14, 10, 14, 12)],
	"HudLegend": ["faixa-legenda", Vector4(26, 10, 26, 10), Vector4(24, 2, 24, 2)],
	"HudDanger": ["faixa-perigo", Vector4(20, 10, 20, 10), Vector4(16, 2, 16, 2)],
	"HudSignals": ["painel-legenda-sinais", Vector4(14, 14, 14, 14), Vector4(20, 20, 14, 12)],
}


## Registra as variações e o texto do HUD no tema `t`.
static func apply(t: Theme, high_contrast: bool) -> void:
	t.default_font = UiTheme.serif_font()
	t.set_color("font_color", "Label", UiTheme.HC_TEXT if high_contrast else UiTheme.CREAM)
	t.set_color("font_outline_color", "Label", UiTheme.INDIGO)
	t.set_constant("outline_size", "Label", 0 if high_contrast else OUTLINE_SIZE)
	for hint in ["HintLabel", "TitleLabel"]:
		t.set_color("font_color", hint, UiTheme.HC_TEXT if high_contrast else UiTheme.CREAM)
	for variation in FRAMES.keys():
		var spec: Array = FRAMES[variation]
		t.set_type_variation(variation, "PanelContainer")
		t.set_stylebox("panel", variation, _box(spec, high_contrast))
	_apply_paper_text(t, high_contrast)
	_apply_seal(t, high_contrast)
	_apply_title(t, high_contrast)


## Tinta escura sobre papel: sem contorno. No alto contraste o painel vira escuro, então o texto fica branco.
static func _apply_paper_text(t: Theme, high_contrast: bool) -> void:
	var ink := UiTheme.HC_TEXT if high_contrast else UiTheme.INK
	for variation in PAPER_SIZES.keys():
		t.set_type_variation(variation, "Label")
		t.set_color("font_color", variation, ink)
		t.set_constant("outline_size", variation, 0)
		t.set_font_size("font_size", variation, int(PAPER_SIZES[variation]))


## Selo pequeno, de canto chapado, para dados curtos como a fase do chefe.
static func _apply_seal(t: Theme, high_contrast: bool) -> void:
	var bg := UiTheme.HC_BG if high_contrast else UiTheme.INDIGO
	var border := UiTheme.HC_TEXT if high_contrast else UiTheme.BRASS
	t.set_type_variation(SEAL_VARIATION, "PanelContainer")
	t.set_stylebox("panel", SEAL_VARIATION, UiTheme.flat(bg, border, SEAL_BORDER, SEAL_RADIUS, SEAL_PAD))


static func _apply_title(t: Theme, high_contrast: bool) -> void:
	var bg := UiTheme.HC_BG if high_contrast else Color(UiTheme.INDIGO, TITLE_BG_ALPHA)
	var border := UiTheme.HC_TEXT if high_contrast else UiTheme.BRASS
	var box := UiTheme.flat(bg, border, SEAL_BORDER, SEAL_RADIUS, 0)
	box.content_margin_left = TITLE_PAD_H
	box.content_margin_right = TITLE_PAD_H
	box.content_margin_top = TITLE_PAD_V
	box.content_margin_bottom = TITLE_PAD_V
	t.set_type_variation(TITLE_VARIATION, "PanelContainer")
	t.set_stylebox("panel", TITLE_VARIATION, box)


static func _box(spec: Array, high_contrast: bool) -> StyleBox:
	if high_contrast:
		return UiTheme.flat(UiTheme.HC_BG, UiTheme.HC_TEXT, HC_BORDER, HC_RADIUS, HC_PAD)
	return UiHudArt.frame(str(spec[0]), spec[1], spec[2])
