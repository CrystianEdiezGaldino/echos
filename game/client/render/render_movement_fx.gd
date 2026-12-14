class_name RenderMovementFx
extends Node3D
## Efeitos de aquarela do movimento de combate: manchas no piso (rastro do rolamento e do dash),
## poeira de papel no pulo e no pouso, arco do golpe e um anel de luz quando a esquiva protege.
## Tudo em cor de papel, água e ouro suave (07-Arte), bordas irregulares por ruído, sem flash forte.
## Cada peça é um plano no piso (ou na cintura, o arco) com o mesmo shader e some sozinha.

const TRAIL_ROLL := "rolamento"
const TRAIL_DASH := "dash"
const PUFF_TAKEOFF := "saida"
const PUFF_LAND := "pouso"
const SHAPE_BLOT := 0
const SHAPE_RING := 1
const SHAPE_ARC := 2
const TRAIL_STEP := 1.0 / 30.0        # s entre manchas do rastro
const ROLL_COLOR := Color("#8EC3CF")   # aguada azul-água (diferente do ciano do eco)
const DASH_COLOR := Color("#EBD3A0")   # traço creme quente
const DUST_COLOR := Color("#D9CBB0")   # poeira de papel
const ARC_COLOR := Color("#FFF4DA")
const ARC_FINISH_COLOR := Color("#FFD98A")
const SPARK_COLOR := Color("#DFF7FF")
const ROLL_BLOT := 0.9                 # m
const DASH_BLOT := Vector2(0.5, 1.3)   # m (largura, comprimento no sentido do dash)
const TRAIL_LIFE := 0.7                # s até a mancha sumir
const TRAIL_ALPHA := 0.5
const PUFF_SIZES := {"saida": 1.1, "pouso": 1.6}   # m de diâmetro final
const PUFF_LIFE := 0.35
const ARC_SIZE := 3.2                  # m de diâmetro (alcance do básico ~2,5 m)
const ARC_HEIGHT := 0.9
const ARC_LIFE := 0.24
const ARC_SPAN := 2.3                  # rad dos golpes 1 e 2 (o 3º é volta inteira)
const SPARK_SIZE := 2.4
const SPARK_LIFE := 0.3
const FX_LIFT := 0.03

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float alpha = 1.0;
uniform int shape = 0;
uniform float inner = 0.6;
uniform float span = 2.0;
uniform float sweep = 1.0;
uniform float reverse = 0.0;
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float wob = (noise(p * 3.0 + seed) - 0.5) * 0.22;
	float a = 0.0;
	if (shape == 0) {
		a = smoothstep(1.0, 0.45, r + wob) * (0.7 + 0.3 * noise(p * 7.0 + seed * 2.0));
	} else {
		float band = smoothstep(inner - 0.1, inner + 0.06, r + wob * 0.5) * smoothstep(1.0, 0.8, r + wob * 0.5);
		if (shape == 1) {
			a = band;
		} else {
			float t = (atan(p.y, p.x) + span * 0.5) / span;
			t = mix(t, 1.0 - t, reverse);
			float inside = step(0.0, t) * step(t, 1.0) * step(t, sweep);
			a = band * inside * smoothstep(sweep - 0.75, sweep, t);
		}
	}
	ALBEDO = tint.rgb;
	ALPHA = clamp(a * alpha * tint.a, 0.0, 1.0);
}
"""

static var _shader: Shader

var _pieces: Array[Dictionary] = []    # {node, mat, age, life, kind, ...}
var _trails: Array[Dictionary] = []    # {target, kind, left, next}
var _seed := 0.0


static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader


func _process(delta: float) -> void:
	_step_trails(delta)
	_step_pieces(delta)


func piece_count() -> int:
	return _pieces.size()


## Rastro que acompanha o personagem enquanto dura o rolamento ou o dash.
func start_trail(target: Node3D, kind: String, seconds: float) -> void:
	if target == null:
		return
	_trails.append({"target": target, "kind": kind, "left": seconds, "next": 0.0})


## Poeira de papel que abre em anel no piso (saída e pouso do pulo).
func puff(pos: Vector3, kind: String) -> void:
	var size := float(PUFF_SIZES.get(kind, 1.2))
	var node := _spawn(Vector3(pos.x, FX_LIFT, pos.z), Vector2(size, size), 0.0, DUST_COLOR, SHAPE_RING)
	node["life"] = PUFF_LIFE
	node["grow"] = true
	(node["mat"] as ShaderMaterial).set_shader_parameter("inner", 0.55)


## Arco do golpe na altura da cintura, de frente para onde o golpe vai. index 2 = volta inteira dourada.
func swing_arc(pos: Vector3, yaw: float, index: int) -> void:
	var finisher := index >= 2
	var color := ARC_FINISH_COLOR if finisher else ARC_COLOR
	var piece := _spawn(Vector3(pos.x, pos.y + ARC_HEIGHT, pos.z), Vector2(ARC_SIZE, ARC_SIZE), yaw - PI * 0.5,
		color, SHAPE_ARC)
	piece["life"] = ARC_LIFE
	piece["sweep"] = true
	var mat := piece["mat"] as ShaderMaterial
	mat.set_shader_parameter("span", TAU if finisher else ARC_SPAN)
	mat.set_shader_parameter("inner", 0.62)
	mat.set_shader_parameter("reverse", 1.0 if index == 1 else 0.0)
	mat.set_shader_parameter("sweep", 0.0)


## Anel de luz em volta do personagem: a esquiva confirmada pelo servidor protegeu.
func dodge_spark(pos: Vector3) -> void:
	var piece := _spawn(Vector3(pos.x, FX_LIFT + 0.5, pos.z), Vector2(SPARK_SIZE, SPARK_SIZE), 0.0, SPARK_COLOR, SHAPE_RING)
	piece["life"] = SPARK_LIFE
	piece["grow"] = true
	(piece["mat"] as ShaderMaterial).set_shader_parameter("inner", 0.75)


func _step_trails(delta: float) -> void:
	var still: Array[Dictionary] = []
	for tr in _trails:
		if not is_instance_valid(tr["target"]):
			continue
		tr["left"] = float(tr["left"]) - delta
		tr["next"] = float(tr["next"]) - delta
		if float(tr["next"]) <= 0.0:
			tr["next"] = TRAIL_STEP
			_trail_blot(tr["target"] as Node3D, str(tr["kind"]))
		if float(tr["left"]) > 0.0:
			still.append(tr)
	_trails = still


func _trail_blot(target: Node3D, kind: String) -> void:
	var pos := target.global_position
	var at := Vector3(pos.x, FX_LIFT, pos.z)
	if kind == TRAIL_DASH:
		_spawn(at, DASH_BLOT, target.rotation.y, DASH_COLOR, SHAPE_BLOT)
	else:
		_spawn(at, Vector2(ROLL_BLOT, ROLL_BLOT), 0.0, ROLL_COLOR, SHAPE_BLOT)


func _step_pieces(delta: float) -> void:
	var still: Array[Dictionary] = []
	for piece in _pieces:
		var node := piece["node"] as MeshInstance3D
		if not is_instance_valid(node):
			continue
		piece["age"] = float(piece["age"]) + delta
		var k := clampf(float(piece["age"]) / float(piece["life"]), 0.0, 1.0)
		var mat := piece["mat"] as ShaderMaterial
		if piece.get("sweep", false):
			mat.set_shader_parameter("sweep", ease(minf(1.0, k * 1.6), 0.5))
		if piece.get("grow", false):
			node.scale = Vector3.ONE * lerpf(0.4, 1.0, ease(k, 0.4))
		mat.set_shader_parameter("alpha", float(piece["alpha"]) * (1.0 - k * k))
		if k >= 1.0:
			node.queue_free()
			continue
		still.append(piece)
	_pieces = still


func _spawn(pos: Vector3, size: Vector2, yaw: float, color: Color, shape: int) -> Dictionary:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	node.mesh = plane
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = shader()
	_seed += 1.37
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("shape", shape)
	mat.set_shader_parameter("seed", _seed)
	mat.set_shader_parameter("alpha", TRAIL_ALPHA)
	node.material_override = mat
	add_child(node)
	node.global_position = pos
	node.rotation.y = yaw
	var piece := {"node": node, "mat": mat, "age": 0.0, "life": TRAIL_LIFE, "alpha": TRAIL_ALPHA}
	if shape != SHAPE_BLOT:
		piece["alpha"] = 0.85
	_pieces.append(piece)
	return piece
