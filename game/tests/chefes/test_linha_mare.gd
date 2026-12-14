extends TestCase
## Linha de maré (apresentação da arena do Cervo): o limite é areia molhada no chão, sem colisão, e a passagem
## da ponte fica aberta no lado norte (nenhuma faixa cobre o caminho da ponte).

const AREA := Rect2(-8.0, 16.0, 16.0, 24.0)
const PASSAGEM := 2.0          # meia largura da ponte
const FAIXAS := 8              # sul, oeste, leste, norte (duas partes) e as três bordas secas


func test_linha_is_visual_only_and_has_its_bands() -> void:
	var linha := LinhaMare.new()
	linha.configurar(AREA, PASSAGEM)
	check_eq(linha.get_child_count(), FAIXAS, "faixas molhadas e bordas secas")
	var colisao := false
	for filho in linha.get_children():
		if filho is CollisionObject3D:
			colisao = true
	check(not colisao, "sem colisão: o limite físico continua nos muros")
	linha.free()


func test_linha_leaves_the_bridge_passage_open() -> void:
	var linha := LinhaMare.new()
	linha.configurar(AREA, PASSAGEM)
	var cobre_passagem := false
	for filho in linha.get_children():
		var faixa := filho as MeshInstance3D
		if faixa.position.z < AREA.position.y + LinhaMare.WET_WIDTH and absf(faixa.position.x) < PASSAGEM:
			cobre_passagem = true
	check(not cobre_passagem, "a ponte entra na arena sem cortar a linha")
	linha.free()
