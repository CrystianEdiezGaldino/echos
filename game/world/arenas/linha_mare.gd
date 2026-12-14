class_name LinhaMare
extends Node3D
## Linha de maré: o limite da arena aparece como areia molhada no chão, e não como parede.
## Um anel escuro e úmido por dentro do retângulo da arena, com uma borda mais seca logo dentro dele.
## Só visual: não tem colisão (o limite físico continua nos muros da arena). Passagem da ponte: o lado
## norte fica aberto na largura `abertura`, para a ponte entrar na arena sem cortar a linha.

const WET_COLOR := Color("#5B4C3B")        # areia molhada
const DRY_EDGE_COLOR := Color("#8C7B62")   # borda mais seca, por dentro da faixa molhada
const WET_WIDTH := 0.9                     # m, largura da faixa molhada
const EDGE_WIDTH := 0.2                    # m, largura da borda seca
const HEIGHT := 0.03                       # m acima do chão, para não brigar com o chão


## Monta a linha sobre o retângulo `area` (x e z). `abertura` é a meia largura da passagem norte.
func configurar(area: Rect2, abertura: float) -> void:
	var x0 := area.position.x
	var z0 := area.position.y
	var x1 := area.end.x
	var z1 := area.end.y
	var centro_x := (x0 + x1) * 0.5
	_faixa(Rect2(x0, z1 - WET_WIDTH, x1 - x0, WET_WIDTH), WET_COLOR)                       # sul
	_faixa(Rect2(x0, z0, WET_WIDTH, z1 - z0), WET_COLOR)                                   # oeste
	_faixa(Rect2(x1 - WET_WIDTH, z0, WET_WIDTH, z1 - z0), WET_COLOR)                       # leste
	_faixa(Rect2(x0 + WET_WIDTH, z0, centro_x - abertura - x0 - WET_WIDTH, WET_WIDTH), WET_COLOR)  # norte, oeste
	_faixa(Rect2(centro_x + abertura, z0, x1 - WET_WIDTH - centro_x - abertura, WET_WIDTH), WET_COLOR)  # norte, leste
	_borda_seca(area)


## Uma faixa no chão, em coordenadas (x, z) do retângulo `r`.
func _faixa(r: Rect2, cor: Color) -> void:
	_caixa(r.get_center(), r.size, cor)


func _borda_seca(area: Rect2) -> void:
	var dentro := area.grow(-WET_WIDTH)
	_faixa(Rect2(dentro.position.x, dentro.end.y - EDGE_WIDTH, dentro.size.x, EDGE_WIDTH), DRY_EDGE_COLOR)
	_faixa(Rect2(dentro.position.x, dentro.position.y, EDGE_WIDTH, dentro.size.y), DRY_EDGE_COLOR)
	_faixa(Rect2(dentro.end.x - EDGE_WIDTH, dentro.position.y, EDGE_WIDTH, dentro.size.y), DRY_EDGE_COLOR)


func _caixa(centro: Vector2, tamanho: Vector2, cor: Color) -> void:
	var node := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(tamanho.x, HEIGHT, tamanho.y)
	node.mesh = caixa
	node.position = Vector3(centro.x, HEIGHT * 0.5, centro.y)
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.roughness = 0.6
	node.material_override = material
	add_child(node)
