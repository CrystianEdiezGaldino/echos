extends TestCase
## Templo do Ato I (cena de teste): a ilha só fica completa com os quatro itens do doc 16, anuncia uma vez,
## e enquanto a regra reclama a ilha a missão dela não emite island_completed pela apresentação.

const TemploScript := preload("res://tests/cenas/cenarios/ato1_templo.gd")
const FAR_AWAY := Vector3(0.0, 0.0, 20.0)


func test_claimed_island_is_not_opened_by_its_mission_alone() -> void:
	var bridge := NetEventBridge.new()
	var opened: Array = []
	var on_island := func(island_id: String) -> void: opened.append(island_id)
	EventBus.island_completed.connect(on_island)
	IslandCompletion.claim(GameConst.ISLAND_TEMPLO)
	bridge.on_event("mission_state_changed", {"mission_id": "M03", "state": "completed"})
	IslandCompletion.release(GameConst.ISLAND_TEMPLO)
	bridge.on_event("mission_state_changed", {"mission_id": "M03", "state": "completed"})
	EventBus.island_completed.disconnect(on_island)
	bridge.free()
	check_eq(opened, [GameConst.ISLAND_TEMPLO], "reclamada: a missão não abre; solta: abre como antes")


func test_temple_island_needs_all_four_items_and_announces_once() -> void:
	var announced: Array = []
	var on_island := func(island_id: String) -> void: announced.append(island_id)
	EventBus.island_completed.connect(on_island)
	var helper = TemploScript.new()
	helper.set_player_position(func() -> Vector3: return FAR_AWAY)
	tree.root.add_child(helper)
	EventBus.mission_state_changed.emit(MissionIds.M03, MissionIds.STATE_COMPLETED)
	check_eq(helper.missing_items().size(), 3, "três canais já valem: faltam faces, água e musgo")
	helper._mark("ordem_das_faces")
	helper._mark("agua_do_canal")
	check_eq(announced, [], "ainda falta o musgo")
	helper._mark("musgo_do_altar")
	helper._mark("musgo_do_altar")
	check_eq(announced, [GameConst.ISLAND_TEMPLO], "anuncia uma vez, quando o último item entra")
	check(helper.is_island_complete(), "ilha completa")
	EventBus.island_completed.disconnect(on_island)
	tree.root.remove_child(helper)
	helper.free()
