class_name PortaoIlha
extends Node3D
## Portão na saída de uma ilha: fecha a ponte até a ilha ser concluída. Escuta EventBus.island_completed;
## quando o id da ilha chega, a folha afunda no mar com animação suave e a colisão some.
## Mecânica: a cena de produção recebe só a geometria (portao_ilha.tscn). Este script é ligado só na
## cena de teste (tests/cenas/cenarios/portao_ilha.gd) e nos testes de tests/world/.

const CURSO_FOLHA := 2.6              # m que a folha desce ao abrir (afunda no mar, abaixo do tabuleiro)
const DURACAO_ABERTURA := 1.8         # s de animação
const CAMINHO_FOLHA := NodePath("Folha")
const CAMINHO_FORMA := NodePath("Colisao/Forma")
const ESPESSURA_FOLHA := 0.4         # m, espessura da folha (x)
const METADE_LARGURA_FOLHA := 1.3    # m, meia largura da folha (z): cobre o tabuleiro da ponte

## Id da ilha que este portão guarda (ver GameConst.ISLAND_IDS).
@export var island_id := ""

var _aberto := false
var _folha: Node3D
var _forma: CollisionShape3D


func _ready() -> void:
	_folha = get_node(CAMINHO_FOLHA) as Node3D
	_forma = get_node(CAMINHO_FORMA) as CollisionShape3D
	if _folha == null or _forma == null:
		push_error("PortaoIlha: cena sem Folha ou Colisao/Forma (%s)" % island_id)
		return
	EventBus.island_completed.connect(_on_island_completed)


func _exit_tree() -> void:
	if EventBus.island_completed.is_connected(_on_island_completed):
		EventBus.island_completed.disconnect(_on_island_completed)


## Barreira xz da folha fechada, na posição do portão (mesma geometria da colisão). O servidor usa esse
## retângulo como obstáculo da sala enquanto o portão está fechado.
static func barreira_folha(posicao: Vector3) -> Rect2:
	return Rect2(posicao.x - ESPESSURA_FOLHA * 0.5, posicao.z - METADE_LARGURA_FOLHA,
		ESPESSURA_FOLHA, METADE_LARGURA_FOLHA * 2.0)


func esta_aberto() -> bool:
	return _aberto


## Abre o portão uma vez. Chamadas repetidas não fazem nada.
func abrir() -> void:
	if _aberto or _folha == null or _forma == null:
		return
	_aberto = true
	_forma.set_deferred("disabled", true)
	var destino := _folha.position + Vector3.DOWN * CURSO_FOLHA
	var animacao := create_tween()
	animacao.tween_property(_folha, "position", destino, DURACAO_ABERTURA) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_island_completed(id: String) -> void:
	if id == island_id:
		abrir()
