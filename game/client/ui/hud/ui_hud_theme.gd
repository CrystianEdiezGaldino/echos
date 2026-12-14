class_name UiHudTheme
extends RefCounted
## Molduras da arte nova do HUD como variações de tema (HudStatus, HudPrompt...). Texto creme
## com serifa sobre o azul-marinho. No alto contraste as molduras viram caixas lisas opacas.

const OUTLINE_SIZE := 4
const HC_BORDER := 2
const HC_RADIUS := 2
const HC_PAD := 8
## Variação -> [peça, margens (esq, topo, dir, base), respiro do conteúdo (esq, topo, dir, base)], em lógico.
const FRAMES := {
	"HudStatus": ["painel-status", Vector4(19, 19, 19, 19), Vector4(14, 12, 14, 12)],
	"HudObjective": ["etiqueta-objetivo", Vector4(22, 8, 22, 8), Vector4(30, 4, 22, 4)],
	"HudNamePlate": ["placa-nome", Vector4(24, 8, 16, 8), Vector4(12, 0, 12, 0)],
	"HudTime": ["relogio", Vector4(48, 18, 18, 18), Vector4(44, 0, 14, 0)],
	"HudPrompt": ["aviso-interacao", Vector4(58, 12, 22, 12), Vector4(12, 4, 12, 4)],
	"HudLegend": ["faixa-legenda", Vector4(26, 10, 26, 10), Vector4(24, 2, 24, 2)],
	"HudDanger": ["faixa-perigo", Vector4(20, 10, 20, 10), Vector4(20, 2, 20, 2)],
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


static func _box(spec: Array, high_contrast: bool) -> StyleBox:
	if high_contrast:
		return UiTheme.flat(UiTheme.HC_BG, UiTheme.HC_TEXT, HC_BORDER, HC_RADIUS, HC_PAD)
	return UiHudArt.frame(str(spec[0]), spec[1], spec[2])
