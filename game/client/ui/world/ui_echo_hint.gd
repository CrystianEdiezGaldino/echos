class_name UiEchoHint
extends Node3D
## Dica do V no mundo (apresentação). Um "V" pequeno, em ciano, aparece acima de cada alvo do eco
## (placa, plataforma de eco, válvula) quando o jogador local está perto. Some ao se afastar, com fade
## curto, e não aparece no modo de câmera "scene". Não decide nada: só lê a posição do jogador e do alvo.
## Uso: UiEchoHint.anexar(alvo) no _ready do componente. O alvo entra no grupo GRUPO_ALVO.

const GRUPO_ALVO := &"eco_alvo"
const NOME_DICA := "DicaEco"
const TECLA := "V"
const ALTURA := 1.4               # m acima da origem do alvo
const TAMANHO_LETRA := 0.006      # m por pixel da fonte (letra de uns 0,4 m)
const TAMANHO_FONTE := 64
const CONTORNO := 12              # px de contorno índigo, para ler sobre a aquarela
const COR_CONTORNO := Color("#182641")
const ALCANCE_CHEIO := 3.0        # m: a dica aparece inteira
const ALCANCE_SUMIDO := 5.0       # m: a partir daqui some
const FADE_SECONDS := 0.25        # s para ir de um estado ao outro
const MODO_CENA := "scene"

var _letra: Label3D
var _jogador: Node3D
var _alpha := 0.0
var _modo_cena := false


## Quanto da dica aparece a essa distância horizontal (1 perto, 0 longe, linear entre os dois alcances).
static func alpha_para_distancia(distancia: float) -> float:
	if distancia <= ALCANCE_CHEIO:
		return 1.0
	if distancia >= ALCANCE_SUMIDO:
		return 0.0
	return (ALCANCE_SUMIDO - distancia) / (ALCANCE_SUMIDO - ALCANCE_CHEIO)


## Põe a dica no alvo e marca o alvo no grupo. Devolve a dica criada.
static func anexar(alvo: Node3D) -> UiEchoHint:
	var dica := UiEchoHint.new()
	dica.name = NOME_DICA
	dica.position = Vector3(0.0, ALTURA, 0.0)
	alvo.add_child(dica)
	alvo.add_to_group(GRUPO_ALVO)
	return dica


## A dica de um alvo (ou null se o alvo não tem uma).
static func de(alvo: Node) -> UiEchoHint:
	if alvo == null:
		return null
	return alvo.get_node_or_null(NOME_DICA) as UiEchoHint


func alpha() -> float:
	return _alpha


func _ready() -> void:
	_letra = Label3D.new()
	_letra.text = TECLA
	_letra.font_size = TAMANHO_FONTE
	_letra.pixel_size = TAMANHO_LETRA
	_letra.outline_size = CONTORNO
	_letra.outline_modulate = COR_CONTORNO
	_letra.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_letra.shaded = false
	_letra.visible = false
	add_child(_letra)
	EventBus.local_player_ready.connect(_on_local_player_ready)
	EventBus.camera_mode_changed.connect(_on_camera_mode_changed)


func _process(delta: float) -> void:
	var alvo := get_parent() as Node3D
	var quer := 0.0
	if not _modo_cena and is_instance_valid(_jogador) and alvo != null and alvo.is_visible_in_tree():
		quer = alpha_para_distancia(_distancia_horizontal(alvo.global_position, _jogador.global_position))
	_alpha = move_toward(_alpha, quer, delta / FADE_SECONDS)
	_letra.visible = _alpha > 0.0
	_letra.modulate = Color(GameConst.COLOR_ECHO, _alpha)


static func _distancia_horizontal(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _on_local_player_ready(_player_id: String, node: Node3D) -> void:
	_jogador = node


func _on_camera_mode_changed(mode: String) -> void:
	_modo_cena = mode == MODO_CENA
