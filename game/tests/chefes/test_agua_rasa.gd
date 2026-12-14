extends TestCase
## Água rasa da fase do anel do Cervo (apresentação, sem servidor): sobe só na fase 2 e enquanto o Cervo não acalmou;
## desce quando a fase acaba. A placa lateral fica seca (recorte na malha) e a água não tem colisão.

const AREA := Rect2(-8.0, 16.0, 16.0, 24.0)       # a arena sem a ponte: x -8..8, z 16..40
const CELULAS := 16 * 24                           # quadrados de 1 m na arena
const CELULAS_SECAS := 4                           # a placa lateral (2 x 2 m) fica fora da água
const VERTICES_POR_CELULA := 6


func _agua() -> CervoAguaRasa:
	var agua := CervoAguaRasa.new()
	agua.configurar(AREA, GameConst.CERVO_PLATE_POS)
	return agua


func _fase(agua: CervoAguaRasa, fase: int, boss_id: String = AiCervoDaMare.BOSS_ID) -> void:
	agua._on_boss_state_changed(boss_id, "Cervo da Maré", 3000, 3600, fase)


func test_rule_is_high_only_in_the_ring_phase_and_not_after_calm() -> void:
	check_near(CervoAguaRasa.nivel_alvo(1, false), 0.0, 0.0001, "fase 1: seca")
	check_near(CervoAguaRasa.nivel_alvo(2, false), 1.0, 0.0001, "fase 2, o anel: alta")
	check_near(CervoAguaRasa.nivel_alvo(3, false), 0.0, 0.0001, "fase 3: desce")
	check_near(CervoAguaRasa.nivel_alvo(2, true), 0.0, 0.0001, "acalmado: desce")


func test_water_rises_only_in_the_ring_phase() -> void:
	var agua := _agua()
	_fase(agua, 1)
	agua.avancar(CervoAguaRasa.RISE_SECONDS)
	check_near(agua.nivel(), 0.0, 0.0001, "fase 1: a água fica escondida")
	_fase(agua, 2)
	agua.avancar(CervoAguaRasa.RISE_SECONDS * 0.5)
	check_near(agua.nivel(), 0.5, 0.0001, "sobe devagar, por inteiro em RISE_SECONDS")
	agua.avancar(CervoAguaRasa.RISE_SECONDS)
	check_near(agua.nivel(), 1.0, 0.0001, "fase 2: a água chega ao alto")
	_fase(agua, 3)
	agua.avancar(CervoAguaRasa.RISE_SECONDS)
	check_near(agua.nivel(), 0.0, 0.0001, "fase 3: a água desce quando a fase acaba")
	agua.free()


func test_water_goes_down_when_the_deer_calms() -> void:
	var agua := _agua()
	_fase(agua, 2)
	agua.avancar(CervoAguaRasa.RISE_SECONDS * 2.0)
	check_near(agua.nivel(), 1.0, 0.0001, "subiu na fase 2")
	agua._on_boss_calmed(AiCervoDaMare.BOSS_ID)
	agua.avancar(CervoAguaRasa.RISE_SECONDS * 2.0)
	check_near(agua.nivel(), 0.0, 0.0001, "acalmado: a água desce")
	agua.free()


func test_other_bosses_do_not_move_the_water() -> void:
	var agua := _agua()
	_fase(agua, 2, AiGarcaDeCinza.DEF_ID)
	agua.avancar(CervoAguaRasa.RISE_SECONDS * 2.0)
	check_near(agua.nivel(), 0.0, 0.0001, "a fase da Garça não sobe a água do Cervo")
	agua.free()


func test_plate_stays_dry_and_water_has_no_collision() -> void:
	var agua := _agua()
	var malha := agua.get_child(0) as MeshInstance3D
	var vertices := (malha.mesh as ArrayMesh).surface_get_array_len(0)
	check_eq(vertices, (CELULAS - CELULAS_SECAS) * VERTICES_POR_CELULA, "a placa é um recorte na malha da água")
	var colisao := false
	for filho in agua.get_children():
		if filho is CollisionObject3D:
			colisao = true
	check(not colisao, "água rasa sem colisão: não machuca nem prende")
	agua.free()
