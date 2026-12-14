class_name CeuCiclo
extends Node
## Nó reutilizável do relógio do eclipse. Aplica um dos cinco estados de CeuEstados ao céu (shader de art/sky),
## ao sol, à luz ambiente, à névoa e ao tom da água, e troca de estado com transição suave.
##
## Como usar: add_child(CeuCiclo.new()) numa cena com WorldEnvironment (o RenderWatercolorPost já cria um) e um
## DirectionalLight3D. A água é o nó "Agua" da cena, se existir. Encontrados ao entrar na árvore.
## Pedido de troca: EventBus.sky_state_requested(estado, segundos). Estado 0 a 4, segundos de transição.
## Linha de comando (gravações): "-- --ceu=2" começa no estado 2 sem transição.
## Só apresentação: nada aqui decide regra de jogo (regra 2 dos contratos).

const SHADER_CEU := "res://art/sky/ceu_eclipse.gdshader"
const NOME_AGUA := "Agua"
const ARG_ESTADO := "--ceu="
const TRANSICAO_PADRAO := 0.0
const CHAVES_CEU := ["ceu_topo", "ceu_horizonte", "ceu_chao", "sol_cor", "lua_cor", "coroa_cor", "sol_raio", "lua_desloc"]
const CHAVES_AGUA := {"agua_funda": "cor_funda", "agua_rasa": "cor_rasa", "agua_pigmento": "cor_pigmento"}

## Estado atual (ou o alvo, durante uma transição).
var estado_atual := CeuEstados.ESTADO_MANHA
var ambiente: Environment
var sol: DirectionalLight3D
var agua_material: ShaderMaterial
var ceu_material: ShaderMaterial

var _mundo_env: WorldEnvironment
var _agua: MeshInstance3D
var _ligado := false
var _corrente: Dictionary = {}
var _tween: Tween


func _ready() -> void:
	var inicial := _estado_pela_linha_de_comando()
	if inicial >= 0:
		estado_atual = inicial
	EventBus.sky_state_requested.connect(_on_pedido)
	call_deferred("_ligar")


func _exit_tree() -> void:
	if EventBus.sky_state_requested.is_connected(_on_pedido):
		EventBus.sky_state_requested.disconnect(_on_pedido)
	if _tween != null and _tween.is_valid():
		_tween.kill()


## Liga o nó a outros nós que não são achados sozinhos (testes ou cenas com nomes próprios).
func configurar(mundo: WorldEnvironment, luz: DirectionalLight3D, agua: MeshInstance3D = null) -> void:
	_mundo_env = mundo
	sol = luz
	_agua = agua
	_ligar()


## Troca de estado. segundos <= 0 aplica na hora. Estado fora de 0..4: erro e nada muda.
func ir_para(estado: int, segundos: float = TRANSICAO_PADRAO) -> void:
	if estado < 0 or estado >= CeuEstados.TOTAL:
		push_error("CeuCiclo: estado %d inválido" % estado)
		return
	estado_atual = estado
	if not _ligado:
		return  # aplicado quando ligar
	var alvo := CeuEstados.estado(estado)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if segundos <= 0.0:
		_aplicar(alvo)
		return
	var origem := _corrente.duplicate()
	_tween = create_tween()
	_tween.tween_method(_passo.bind(origem, alvo), 0.0, 1.0, segundos)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func esta_ligado() -> bool:
	return _ligado


func _ligar() -> void:
	if _ligado:
		return
	var cena := _raiz_da_cena()
	if _mundo_env == null:
		_mundo_env = _primeiro(cena, "WorldEnvironment") as WorldEnvironment
	if _mundo_env == null:
		_mundo_env = _criar_ambiente()
	if sol == null:
		sol = _primeiro(cena, "DirectionalLight3D") as DirectionalLight3D
	if _agua == null:
		_agua = cena.find_child(NOME_AGUA, true, false) as MeshInstance3D
	if sol == null:
		push_error("CeuCiclo: sem DirectionalLight3D em %s" % cena.name)
		return
	_preparar_ambiente()
	_preparar_agua()
	_ligado = true
	_aplicar(CeuEstados.estado(estado_atual))


## Céu próprio: o fundo passa a ser o shader de art/sky. A névoa fica ligada para a cor do horizonte.
func _preparar_ambiente() -> void:
	ambiente = _mundo_env.environment
	if ambiente == null:
		ambiente = Environment.new()
		_mundo_env.environment = ambiente
	var sky := Sky.new()
	ceu_material = ShaderMaterial.new()
	ceu_material.shader = load(SHADER_CEU) as Shader
	ceu_material.set_shader_parameter("panorama", load("res://art/sky/amanhecer.png"))
	ceu_material.set_shader_parameter("arquipelago", load("res://art/sky/ilhas.png"))
	sky.sky_material = ceu_material
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = sky
	ambiente.fog_enabled = true
	ambiente.fog_sky_affect = 0.0  # a névoa fica nos objetos; sem isso ela apaga o céu (está no infinito) e o disco do sol


func _preparar_agua() -> void:
	if _agua == null:
		return
	agua_material = _agua.material_override as ShaderMaterial


## Sem WorldEnvironment na cena (arquipélago sozinho): cria um, filho deste nó.
func _criar_ambiente() -> WorldEnvironment:
	var mundo := WorldEnvironment.new()
	mundo.name = "CeuAmbiente"
	mundo.environment = Environment.new()
	add_child(mundo)
	return mundo


func _primeiro(cena: Node, tipo: String) -> Node:
	var achados := cena.find_children("*", tipo, true, false)
	return achados[0] if not achados.is_empty() else null


## Nó filho direto da raiz do jogo (ou da cena de teste): a cena onde este nó vive. Procurar só aqui evita pegar
## luz ou ambiente de outra cena quando o nó está sozinho na árvore (testes).
func _raiz_da_cena() -> Node:
	var atual: Node = self
	while atual.get_parent() != null and atual.get_parent() != get_tree().root:
		atual = atual.get_parent()
	return atual


func _on_pedido(estado: int, segundos: float) -> void:
	if not is_inside_tree():
		return
	ir_para(estado, segundos)


func _passo(t: float, origem: Dictionary, alvo: Dictionary) -> void:
	_aplicar(CeuEstados.mistura(origem, alvo, t))


## Aplica um estado (ou um ponto da mistura) a todas as partes.
func _aplicar(dados: Dictionary) -> void:
	_corrente = dados
	_aplicar_sol(dados)
	_aplicar_ceu(dados)
	_aplicar_ambiente(dados)
	_aplicar_agua(dados)


func _aplicar_sol(dados: Dictionary) -> void:
	sol.rotation_degrees = dados["sol_rot"]
	sol.light_color = dados["luz_cor"]
	sol.light_energy = dados["luz_energia"]


func _aplicar_ceu(dados: Dictionary) -> void:
	if ceu_material == null:
		return
	for chave in CHAVES_CEU:
		ceu_material.set_shader_parameter(chave, dados[chave])
	ceu_material.set_shader_parameter("sol_direcao", direcao_do_sol())


func _aplicar_ambiente(dados: Dictionary) -> void:
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = dados["ambiente_cor"]
	ambiente.ambient_light_energy = dados["ambiente_energia"]
	ambiente.fog_light_color = dados["nevoa_cor"]
	ambiente.fog_density = dados["nevoa_densidade"]


func _aplicar_agua(dados: Dictionary) -> void:
	if agua_material == null:
		return
	for chave in CHAVES_AGUA:
		agua_material.set_shader_parameter(CHAVES_AGUA[chave], dados[chave])


## Direção até o sol (eixo +Z da luz aponta para a fonte). Vale para o disco do céu.
func direcao_do_sol() -> Vector3:
	return sol.global_transform.basis.z.normalized()


func _estado_pela_linha_de_comando() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(ARG_ESTADO):
			var valor := arg.substr(ARG_ESTADO.length())
			if valor.is_valid_int():
				return clampi(valor.to_int(), 0, CeuEstados.TOTAL - 1)
	return -1
