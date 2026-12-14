class_name RenderWatercolorPost
extends Node3D
## Pós-processamento em aquarela. Adicione UM destes à cena 3D do cliente:
##   add_child(RenderWatercolorPost.new())
## Monta o WorldEnvironment (tonemap Linear neutro; o shader faz o ombro do papel) e um quad de tela cheia
## que lê cor, profundidade e normal da cena 3D: sangramento, pigmento nas bordas, quantização, contorno sépia
## fino e interrompido, grão de papel, vinheta e teto de brilho. A interface (CanvasLayer) e os sinais de jogo
## (materiais transparentes de art/vfx, prioridade 10) são desenhados depois e nunca recebem grão: o papel não
## vai sobre indicadores (07-Arte). A cópia de tela do Godot não inclui transparentes, por isso a ordem importa. Escuta Settings.changed: paper_grain, sepia_outline, reduce_flashes, high_contrast.
## O servidor sem janela nunca instancia este nó.

const SHADER_PATH := "res://art/shaders/watercolor_post.gdshader"
const QUAD_PRIORITY := -128           # primeiro entre os transparentes: sinais de jogo (FX) e vidros desenham depois e ficam sem grão
const CULL_MARGIN := 16384.0          # o quad ignora a câmera: nunca deve ser cortado do quadro
const SKY_COLOR := Color("#DCD7E3")   # fundo de papel frio quando não há céu
const AMBIENT_COLOR := Color("#EDE3F0")
const AMBIENT_ENERGY := 0.45

## false se a cena já traz o próprio WorldEnvironment.
@export var manage_environment := true
@export var tonemap: Environment.ToneMapper = Environment.TONE_MAPPER_LINEAR

var material: ShaderMaterial
var environment: Environment
## Injetável em testes; por padrão é o autoload /root/Settings.
var settings_node: Node

var _quad: MeshInstance3D
var _world_env: WorldEnvironment


func _ready() -> void:
	_build_quad()
	if manage_environment:
		_build_environment()
	if settings_node == null:
		settings_node = get_node_or_null("/root/Settings")
	if settings_node != null:
		if not settings_node.is_connected("changed", _on_setting_changed):
			settings_node.connect("changed", _on_setting_changed)
		apply_all()


func _exit_tree() -> void:
	if settings_node != null and settings_node.is_connected("changed", _on_setting_changed):
		settings_node.disconnect("changed", _on_setting_changed)


## Lê todas as opções de Settings de uma vez.
func apply_all() -> void:
	if settings_node == null:
		return
	for key in ["paper_grain", "sepia_outline", "reduce_flashes", "high_contrast"]:
		apply_setting(key, settings_node.call("get_value", key))


## Aplica uma opção (chaves de Settings). Chaves desconhecidas são ignoradas.
func apply_setting(key: String, value: Variant) -> void:
	if material == null:
		return
	match key:
		"paper_grain":
			material.set_shader_parameter("paper_grain", 1.0 if bool(value) else 0.0)
		"sepia_outline":
			material.set_shader_parameter("sepia_outline", 1.0 if bool(value) else 0.0)
		"reduce_flashes":
			material.set_shader_parameter("flash_limit", GameConst.RENDER_FLASH_LIMIT if bool(value) else 1.0)
		"high_contrast":
			material.set_shader_parameter("contrast_boost", 1.0 if bool(value) else 0.0)


## Valor atual de um uniform do passe de tela (para testes e depuração).
func parameter(name: String) -> Variant:
	return material.get_shader_parameter(name) if material != null else null


func _on_setting_changed(key: String, value: Variant) -> void:
	apply_setting(key, value)


func _build_quad() -> void:
	material = ShaderMaterial.new()
	material.shader = load(SHADER_PATH)
	material.render_priority = QUAD_PRIORITY
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)  # o vertex shader escreve POSITION direto em tela cheia
	_quad = MeshInstance3D.new()
	_quad.name = "TelaCheia"
	_quad.mesh = mesh
	_quad.material_override = material
	_quad.extra_cull_margin = CULL_MARGIN
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.ignore_occlusion_culling = true
	# Em OpenGL, a copia de tela pode devolver uma textura do terreno.
	_quad.visible = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	add_child(_quad)


func _build_environment() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = SKY_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = AMBIENT_COLOR
	environment.ambient_light_energy = AMBIENT_ENERGY
	environment.tonemap_mode = tonemap
	environment.glow_enabled = false  # bloom só em símbolos ativos (07-Arte)
	_world_env = WorldEnvironment.new()
	_world_env.name = "AmbienteAquarela"
	_world_env.environment = environment
	add_child(_world_env)
