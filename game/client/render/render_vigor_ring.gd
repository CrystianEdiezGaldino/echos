class_name RenderVigorRing
extends Node3D
## Vigor e cargas do dash junto do personagem, no piso (08-Interface: "abaixo do avatar, vigor só
## durante gasto"). Um anel de aquarela em volta dos pés: o arco cheio é o vigor; tracinhos marcam
## cada rolamento (DODGE_COST); abaixo de um rolamento o arco fica âmbar macio. Dois pontos na frente
## da câmera são as cargas do dash (o que recarrega enche aos poucos). Aparece ao gastar e some
## RING_HIDE_DELAY depois de tudo cheio. Lê a simulação prevista: resposta no mesmo quadro da tecla.
## flash_denied(): pisca quando o rolamento ou o dash é recusado.

const RING_SIZE := 1.9                 # m de diâmetro
const RING_LIFT := 0.025               # m acima do piso (abaixo das manchas de aquarela)
const RING_HIDE_DELAY := 0.7           # s cheio até sumir
const FADE_SPEED := 5.0                # alpha por segundo
const FLASH_TIME := 0.35
const FILL_COLOR := Color("#F1E6CC")
const LOW_COLOR := Color("#E9A86A")    # âmbar macio, nada de vermelho
const TRACK_COLOR := Color("#5B4636")  # sépia do traço (07-Arte)
const PIP_COLOR := Color("#BFE3E8")

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fill = 1.0;
uniform float notch = 0.3;
uniform float low = 0.0;
uniform float alpha = 1.0;
uniform float flash = 0.0;
uniform float charges = 2.0;
uniform float charges_max = 2.0;
uniform float charge_progress = 0.0;
uniform vec4 fill_color : source_color;
uniform vec4 low_color : source_color;
uniform vec4 track_color : source_color;
uniform vec4 pip_color : source_color;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float wob = (noise(p * 5.0) - 0.5) * 0.05;
	float band = smoothstep(0.76, 0.8, r + wob) * smoothstep(0.98, 0.93, r + wob);
	float t = fract((atan(p.x, -p.y)) / 6.2831853 + 1.0);
	float filled = step(t, fill);
	float tick = 1.0 - smoothstep(0.0, 0.006, abs(fract(t / notch + 0.5) - 0.5) * notch);
	vec3 col = mix(track_color.rgb, mix(fill_color.rgb, low_color.rgb, max(low, flash)), filled);
	col = mix(col, track_color.rgb, tick * filled * 0.8);
	float a = band * mix(0.35, 0.9, filled);
	float pips = 0.0;
	vec3 pip_col = pip_color.rgb;
	for (int i = 0; i < 4; i++) {
		if (float(i) >= charges_max) { break; }
		float off = (float(i) - (charges_max - 1.0) * 0.5) * 0.24;
		vec2 c = vec2(off, 0.62);
		float d = length(p - c);
		float dot_a = smoothstep(0.09, 0.07, d);
		float ring_a = smoothstep(0.1, 0.085, d) * (1.0 - smoothstep(0.06, 0.045, d));
		float have = step(float(i) + 0.5, charges);
		float partial = (float(i) < charges + 1.0 - 0.5 && have < 0.5) ? charge_progress : 0.0;
		pips = max(pips, max(dot_a * max(have, partial * 0.6), ring_a * 0.7));
	}
	col = mix(col, pip_col, step(a, pips));
	a = max(a, pips);
	ALBEDO = col;
	ALPHA = clamp(a * alpha, 0.0, 1.0);
}
"""

static var _shader: Shader

var target_alpha := 0.0
var alpha := 0.0
var fill := 1.0
var low := false
var charges := GameConst.DASH_CHARGES
var _full_for := 0.0
var _flash := 0.0
var _mesh: MeshInstance3D
var _mat: ShaderMaterial


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.name = "AnelVigor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(RING_SIZE, RING_SIZE)
	_mesh.mesh = plane
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = shader()
	_mat.set_shader_parameter("fill_color", FILL_COLOR)
	_mat.set_shader_parameter("low_color", LOW_COLOR)
	_mat.set_shader_parameter("track_color", TRACK_COLOR)
	_mat.set_shader_parameter("pip_color", PIP_COLOR)
	_mat.set_shader_parameter("notch", GameConst.DODGE_COST / GameConst.BASE_STAMINA)
	_mat.set_shader_parameter("charges_max", float(GameConst.DASH_CHARGES))
	_mesh.material_override = _mat
	add_child(_mesh)
	visible = false


func _process(delta: float) -> void:
	tick(delta)


func follow(world_pos: Vector3) -> void:
	global_position = Vector3(world_pos.x, RING_LIFT, world_pos.z)


## Lê vigor e cargas da simulação. Mostra enquanto algo não está cheio.
func show_state(sim: CharacterSim) -> void:
	set_values(sim.stamina, GameConst.BASE_STAMINA, sim.dash_charges, sim.dash_recharge)


func set_values(stamina: float, stamina_max: float, dash_charges: int, recharge_left: float) -> void:
	fill = clampf(stamina / maxf(stamina_max, 0.001), 0.0, 1.0)
	low = stamina < GameConst.DODGE_COST
	charges = dash_charges
	var full := stamina >= stamina_max - 0.001 and dash_charges >= GameConst.DASH_CHARGES
	if not full:
		_full_for = 0.0
		target_alpha = 1.0
		visible = true
	var progress := 0.0
	if dash_charges < GameConst.DASH_CHARGES:
		progress = 1.0 - clampf(recharge_left / GameConst.DASH_RECHARGE, 0.0, 1.0)
	if _mat != null:
		_mat.set_shader_parameter("fill", fill)
		_mat.set_shader_parameter("low", 1.0 if low else 0.0)
		_mat.set_shader_parameter("charges", float(dash_charges))
		_mat.set_shader_parameter("charge_progress", progress)


func flash_denied() -> void:
	_flash = FLASH_TIME
	target_alpha = 1.0
	_full_for = 0.0
	visible = true


func tick(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)
	var full := fill >= 0.999 and charges >= GameConst.DASH_CHARGES
	if full and _flash <= 0.0:
		_full_for += delta
		if _full_for >= RING_HIDE_DELAY:
			target_alpha = 0.0
	alpha = move_toward(alpha, target_alpha, FADE_SPEED * delta)
	if alpha <= 0.0 and target_alpha <= 0.0:
		visible = false
	if _mat != null:
		_mat.set_shader_parameter("alpha", alpha)
		_mat.set_shader_parameter("flash", _flash / FLASH_TIME)
