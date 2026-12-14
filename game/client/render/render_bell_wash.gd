class_name RenderBellWash
extends Node3D
## Lavagem do sino (07-Arte, "O toque do sino lava a aquarela"; 14-Roteiro, mudança 18).
## Enquanto o sino não toca, um véu de papel sem cor cobre o mundo. Quando o servidor confirma o toque
## (EventBus.bell_state_changed com rung), um anel sai do sino: a cor volta no chão, depois na água,
## por último no céu. Só apresentação: quem decide o toque é o servidor.
##   var lavagem := RenderBellWash.new()
##   lavagem.bell_id = GameConst.TEMPLE_BELL_ID
##   lavagem.origin = GameConst.TEMPLE_BELL_POS
##   add_child(lavagem)
## O véu é desenhado depois da água do mar e antes dos sinais de jogo: perigo, eco e tempo nunca ficam apagados.
## A cura é parcial (07-Arte, "O que falta fica no horizonte"): além de radius_max o véu fica, mais fraco.
## Com keep_horizon_veil = false ele some devagar no fim. No renderizador de compatibilidade não há véu.

signal wash_finished(bell_id: String)

const SHADER_PATH := "res://art/shaders/fx_lavagem_sino.gdshader"
const QUAD_PRIORITY := 5             # depois da água do mar (0), antes dos sinais de jogo (10)
const CULL_MARGIN := 16384.0
const SPEED := 9.0                   # m/s da frente do anel
const DEFAULT_RADIUS := 60.0         # m: onde o anel para (a ilha inteira)
const WATER_DELAY := 1.2             # s: a água começa depois do chão
const SKY_DELAY := 3.0               # s: o céu começa depois da água ter andado um pouco
const SKY_FADE := 2.5                # s para o céu voltar
const EDGE_FADE := 1.5               # s para a borda de pigmento sumir (e o véu do horizonte assentar)
const EDGE_STRENGTH := 0.6
const VEIL_STRENGTH := 0.55
const HORIZON_VEIL := 0.35           # fração do véu que fica no horizonte depois da lavagem
const COMPATIBILITY := "gl_compatibility"

## Sino que dispara a lavagem. Vazio = qualquer sino.
@export var bell_id := ""
## Centro do anel, em metros (a posição do sino).
@export var origin := Vector3.ZERO
## Começa com o véu (mundo sem cor). false = só o anel passa, sem véu antes.
@export var start_unrestored := true
## Raio curado pelo toque, em metros.
@export var radius_max := DEFAULT_RADIUS
## Deixa um véu fraco além do raio no fim (cura parcial). false = o véu some todo.
@export var keep_horizon_veil := true

var material: ShaderMaterial
var running := false
var finished := false
var elapsed := 0.0
var _quad: MeshInstance3D


func _enter_tree() -> void:
	if not EventBus.bell_state_changed.is_connected(_on_bell_state_changed):
		EventBus.bell_state_changed.connect(_on_bell_state_changed)


func _ready() -> void:
	_build_quad()
	_apply(stage_values(0.0, radius_max, keep_horizon_veil) if start_unrestored else _all_restored())


func _exit_tree() -> void:
	if EventBus.bell_state_changed.is_connected(_on_bell_state_changed):
		EventBus.bell_state_changed.disconnect(_on_bell_state_changed)


## Começa o anel. Chamar de novo durante a lavagem não reinicia.
func begin() -> void:
	if running or finished:
		return
	running = true
	elapsed = 0.0
	_quad.visible = _supported()


func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	var values := stage_values(elapsed, radius_max, keep_horizon_veil)
	_apply(values)
	if bool(values["done"]):
		running = false
		finished = true
		_quad.visible = _supported() and keep_horizon_veil and start_unrestored
		wash_finished.emit(bell_id)


## Estado da lavagem em t segundos depois do toque (puro, para testes): ground e water em metros, sky, edge e veil
## de 0 a 1 (veil multiplica a força do véu) e done quando tudo voltou e a borda assentou.
static func stage_values(t: float, radius: float = DEFAULT_RADIUS, keep_horizon: bool = true) -> Dictionary:
	var ground := minf(maxf(t, 0.0) * SPEED, radius)
	var water := minf(maxf(t - WATER_DELAY, 0.0) * SPEED, radius)
	var sky := clampf((t - SKY_DELAY) / SKY_FADE, 0.0, 1.0)
	var all_done_at := maxf(WATER_DELAY + radius / SPEED, SKY_DELAY + SKY_FADE)
	var settle := clampf((t - all_done_at) / EDGE_FADE, 0.0, 1.0)
	var edge := 0.0 if t <= 0.0 else 1.0 - settle
	var veil := lerpf(1.0, HORIZON_VEIL if keep_horizon else 0.0, settle)
	return {"ground": ground, "water": water, "sky": sky, "edge": edge, "veil": veil,
		"done": t >= all_done_at + EDGE_FADE}


func _all_restored() -> Dictionary:
	return {"ground": radius_max, "water": radius_max, "sky": 1.0, "edge": 0.0, "veil": 0.0, "done": true}


func _apply(values: Dictionary) -> void:
	if material == null:
		return
	material.set_shader_parameter("origin", origin)
	material.set_shader_parameter("radius_ground", float(values["ground"]))
	material.set_shader_parameter("radius_water", float(values["water"]))
	material.set_shader_parameter("sky_restored", float(values["sky"]))
	material.set_shader_parameter("edge_strength", EDGE_STRENGTH * float(values["edge"]))
	var veil := VEIL_STRENGTH * float(values["veil"]) if start_unrestored else 0.0
	material.set_shader_parameter("veil_strength", veil)


## Valor atual de um uniform (testes e depuração).
func parameter(name: String) -> Variant:
	return material.get_shader_parameter(name) if material != null else null


func _on_bell_state_changed(id: String, _enabled: bool, rung: bool) -> void:
	if not rung:
		return
	if bell_id != "" and id != bell_id:
		return
	begin()


static func _supported() -> bool:
	return RenderingServer.get_current_rendering_method() != COMPATIBILITY


func _build_quad() -> void:
	material = ShaderMaterial.new()
	material.shader = load(SHADER_PATH)
	if material.shader == null:
		push_error("RenderBellWash: shader ausente %s" % SHADER_PATH)
	material.render_priority = QUAD_PRIORITY
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)  # o vertex shader escreve POSITION direto em tela cheia
	_quad = MeshInstance3D.new()
	_quad.name = "VeuDaLavagem"
	_quad.mesh = mesh
	_quad.material_override = material
	_quad.extra_cull_margin = CULL_MARGIN
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.ignore_occlusion_culling = true
	_quad.visible = start_unrestored and _supported()
	add_child(_quad)
