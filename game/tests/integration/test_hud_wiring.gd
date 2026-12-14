extends TestCase
## Ligação do HUD da partida: o binder de animação de interface precisa estar no HUD.

const MAIN := preload("res://main.gd")


func test_hud_has_motion_binder() -> void:
	var parent := Node.new()
	var hud := MAIN.attach_hud(parent, null)
	check(hud != null, "HUD é criado pela partida")
	var found := false
	for child in hud.get_children():
		if child is UiMotionBinder:
			found = true
	check(found, "UiMotionBinder ligado à raiz do HUD")
	parent.free()
