class_name UiAbilitySlot
extends Control
## ⚠ BARRA DE TÉCNICAS TRANCADA. O criador aprovou este visual e pediu, em 13/12/2026, que ele
## não seja mexido em hipótese nenhuma. Não altere este arquivo, as medidas, a ordem de desenho
## nem as peças de art/ui/hud e art/ui/icones que ele usa, sem pedido explícito do criador.
## O teste tests/ui/test_skillbar_lock.gd falha se algo mudar (regra 8 do CONTRATOS.md).
## Um espaço de técnica com a arte da forja: espaço, ícone, véu de recarga radial,
## moldura, placa da tecla e número da recarga, nessa ordem. O T troca entre
## despertar carregando e pronto.

var slot: String
var action: String
var cooldown: float = 0.0
var max_cooldown: float = 0.0
var expanded: bool = false
var center_text: String = ""
var key_text: String = ""
var icon: String = ""


func _init(p_slot: String = "q", p_action: String = "ability_q") -> void:
	slot = p_slot
	action = p_action
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var area := UiSkillArt.rect(UiSkillArt.slot_center(slot), UiSkillArt.slot_size(slot))
	position = area.position
	size = area.size
	custom_minimum_size = area.size
	pivot_offset = area.size * 0.5
	refresh_key()


func refresh_key() -> void:
	key_text = UiKeys.label(action)
	queue_redraw()


func set_icon(piece: String) -> void:
	icon = piece
	queue_redraw()


func set_cooldown(left: float, max_seen: float) -> void:
	cooldown = left
	max_cooldown = max_seen
	center_text = "" if left <= 0.0 else ("%.1f" % left if left < 10.0 else "%d" % int(ceil(left)))
	queue_redraw()


## Só o T usa: troca a arte de carregando para pronto (a arte pronta já é maior).
func set_expanded(value: bool) -> void:
	expanded = value
	queue_redraw()


func cooldown_fraction() -> float:
	if cooldown <= 0.0 or max_cooldown <= 0.0:
		return 0.0
	return clampf(cooldown / max_cooldown, 0.0, 1.0)


func _draw() -> void:
	var mid := size * 0.5
	if slot == "t":
		_draw_awaken()
	else:
		_draw_technique(mid)
	var key_center := Vector2(mid.x, (UiSkillArt.KEY_Y - UiSkillArt.slot_center(slot).y) * UiSkillArt.SCALE + mid.y)
	UiSkillArt.draw_key(self, key_center, key_text)
	UiSkillArt.draw_label(self, mid, center_text, UiSkillArt.COOLDOWN_FONT * UiSkillArt.SCALE)


func _draw_technique(mid: Vector2) -> void:
	var whole := Rect2(Vector2.ZERO, size)
	UiSkillArt.draw_piece(self, UiSkillArt.hud_texture("tecnica-espaco"), whole)
	var inner_size := UiSkillArt.ICON * UiSkillArt.SCALE
	var inner := Rect2(mid - inner_size * 0.5, inner_size)
	if icon != "":
		UiSkillArt.draw_piece(self, UiSkillArt.icon_texture(icon), inner)
	UiSkillArt.draw_veil(self, UiSkillArt.hud_texture("tecnica-recarga"), inner, cooldown_fraction())
	UiSkillArt.draw_piece(self, UiSkillArt.hud_texture("tecnica-moldura"), whole)


func _draw_awaken() -> void:
	var piece := "despertar-pronto" if expanded else "despertar-carregando"
	UiSkillArt.draw_piece(self, UiSkillArt.hud_texture(piece), Rect2(Vector2.ZERO, size))
