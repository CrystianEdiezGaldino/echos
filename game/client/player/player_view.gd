class_name PlayerView
extends Node3D
## Apresentação do personagem com o modelo Ari (Mixamo: Idle, Walk, Run).
## Só mostra: a colisão e a posição vêm de CharacterSim. O osso Hips é travado no plano
## (sem deslocamento horizontal do clipe), então o modelo nunca empurra a posição lógica.
## A velocidade real escolhe o clipe e ajusta a passada: anda mais rápido, passo mais rápido.
##
## As ações de combate do Blender complementam Idle, Walk e Run. O corpo gira em volta de um
## pivô na cintura. Rolamento = cambalhota para a frente encolhida; dash = inclinado e esticado;
## pulo = altura da simulação, compressão na saída e no pouso; golpes = torção do tronco (1 e 2) e
## giro inteiro com pulinho (3). Sombra redonda no piso (lê a altura do pulo de cima) e brilho
## curto enquanto a esquiva protege. hold(s) congela tudo por um instante (pausa no impacto).

const PoseCombate := preload("res://client/player/pose_combate.gd")
var pose: PoseCombate
var bloqueio := 0.0
var _frente: MeshInstance3D
var _tinta: ShaderMaterial
var _subframe := 0.0
const ARI_SCENE := "res://art/models/ari/Ari.glb"
const ROOT_BONE := "mixamorig_Hips"
const CLIP_IDLE := "Idle"
const CLIP_WALK := "Walk"
const CLIP_RUN := "Run"
const CLIP_BLEND := 0.08             # s de fusão entre clipes (0,05 a 0,1 s: troca curta, sem arrasto)
const CLIP_ROLL := "rolamento"
const CLIP_DASH := "dash"
const CLIP_JUMP_START := "pulo_inicio"
const CLIP_JUMP_AIR := "pulo_ar"
const CLIP_JUMP_LAND := "pulo_pouso"
const CLIP_HIT := "reacao_golpe"
const CLIP_GUARD := "guarda"
const LOOPING_CLIPS: Array[String] = [CLIP_IDLE, CLIP_WALK, CLIP_RUN, CLIP_JUMP_AIR, CLIP_GUARD]
const TAKEOFF_CLIP_TIME := 0.12      # s do início do pulo (pulo_inicio), antes de pulo_ar
const LAND_CLIP_TIME := 0.2          # s do pouso (pulo_pouso)
const HIT_CLIP_TIME := 0.24          # s da reação ao golpe (reacao_golpe)
const CAST_CLIP_TIME := 0.38         # s do conjurar (<afinidade>_conjurar)
const PIVOT_HEIGHT := 0.9            # m: cintura, centro da cambalhota e dos giros
const ROLL_TUCK := 0.3               # quanto o corpo encolhe no meio do rolamento
const DASH_LEAN := 0.45              # rad de inclinação para a frente no dash
const DASH_STRETCH := 0.12           # alongamento no sentido do dash
const SWING_TWIST := [[-0.9, 0.8], [0.8, -0.9]]   # rad de torção (de, para) nos golpes 1 e 2
const SWING_LEAN := 0.06             # rad de inclinação no golpe
const SQUASH_STIFFNESS := 320.0      # mola da compressão (saída e pouso)
const SQUASH_DAMPING := 16.0
const TAKEOFF_STRETCH := 0.16
const LAND_SQUASH := -0.24
const SHADOW_SIZE := 1.0             # m de diâmetro da sombra no piso
const SHADOW_ALPHA := 0.32
const SHADOW_LIFT := 0.015
const SHADOW_COLOR := Color("#3E3026")
const GLOW_SIZE := 2.2               # m do brilho da esquiva
const GLOW_COLOR := Color("#DFF7FF")
const GLOW_ALPHA := 0.55

var current_clip := ""
var height := 0.0                     # m acima do piso (da simulação)
var roll_progress := -1.0             # 0..1 durante o rolamento, -1 fora dele
var dashing := false
var swing_index := -1
var swing_progress := -1.0            # 0..1 durante o golpe
var invulnerable := false
var affinity := ""                    # afinidade do personagem (combos: clipes por golpe, ver ComboClips)
var _velocidade := 0.0                # m/s do último set_pose (escolhe o clipe de locomoção)
var guardando := false                # guarda do sim (clipe guarda em laço)
var _combo_clip := ""                 # clipe de golpe de combo que está tocando ("" = locomoção)
var _takeoff_left := 0.0              # s restantes de pulo_inicio
var _landing_left := 0.0              # s restantes de pulo_pouso
var _hit_left := 0.0                  # s restantes de reacao_golpe
var _cast_left := 0.0                 # s restantes de <afinidade>_conjurar
var _model: Node3D
var _body: Node3D                     # pivô na cintura: rola, inclina, torce, encolhe
var _shadow: MeshInstance3D
var _glow: MeshInstance3D
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _root_bone := -1
var _rest_xz := Vector2.ZERO
var _hold_left := 0.0
var _squash := 0.0
var _squash_vel := 0.0
var _rising := false


func _ready() -> void:
	_body = Node3D.new()
	_body.name = "Corpo"
	add_child(_body)
	_shadow = _make_disc(SHADOW_SIZE, SHADOW_COLOR, SHADOW_ALPHA, false)
	_shadow.name = "Sombra"
	add_child(_shadow)
	_glow = _make_disc(GLOW_SIZE, GLOW_COLOR, GLOW_ALPHA, true)
	_glow.name = "BrilhoEsquiva"
	_glow.visible = false
	_body.add_child(_glow)
	_build_model()
	_frente = MeshInstance3D.new()
	var faixa := PlaneMesh.new()
	faixa.size = Vector2(2.18,2.18)
	_frente.mesh = faixa
	_frente.position.y = 0.035
	_frente.rotation.y = -PI*0.5
	_frente.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tinta = ShaderMaterial.new()
	_tinta.shader = RenderMovementFx.shader()
	_tinta.set_shader_parameter("shape",3)
	_tinta.set_shader_parameter("span",deg_to_rad(GameConst.GUARD_ARC_DEG))
	_frente.material_override = _tinta
	_frente.visible = false
	add_child(_frente)
	_compose_body()


func _process(delta: float) -> void:
	if _hold_left > 0.0:
		_hold_left = maxf(0.0, _hold_left - delta)
		return
	_subframe = minf(_subframe + delta, GameConst.SIM_DT)
	_step_squash(minf(delta,0.05))
	_tick_clip_timers(delta)
	_compose_body()
	if _player == null:
		return
	_player.advance(delta)
	_lock_root_motion()
	bloqueio = maxf(0,bloqueio-delta)
	_frente.visible = pose.defesa_alvo and not dashing and roll_progress < 0
	if _frente.visible:
		_tinta.set_shader_parameter("alpha",0.90)
		_tinta.set_shader_parameter("tint", Color("#7fe7de").lerp(Color("#ffce73"),bloqueio/0.18))


func _tick_clip_timers(delta: float) -> void:
	_takeoff_left = maxf(0.0, _takeoff_left - delta)
	_landing_left = maxf(0.0, _landing_left - delta)
	_hit_left = maxf(0.0, _hit_left - delta)
	_cast_left = maxf(0.0, _cast_left - delta)


func _fase() -> float:
	if swing_progress < 0.0:
		return -1.0
	return minf(1.0,swing_progress + _subframe / GameConst.BASIC_SWING_TIME)


func reagir() -> void:
	_hit_left = HIT_CLIP_TIME


## Conjurar (técnica usada pelo jogador): toca <afinidade>_conjurar.
func iniciar_conjurar() -> void:
	_cast_left = CAST_CLIP_TIME


## Atualiza a pose visível. speed em m/s, yaw em rad (frente = +Z do modelo).
func set_pose(world_pos: Vector3, yaw: float, speed: float) -> void:
	global_position = world_pos
	rotation.y = yaw
	_velocidade = speed
	_select_clip(speed)


## Estado de movimento da simulação prevista (pulo, rolamento, dash, golpe, invulnerabilidade).
func apply_sim(sim: CharacterSim) -> void:
	_subframe = 0.0
	guardando = sim.guarding
	if pose != null:
		pose.defesa_alvo = sim.guarding
	height = sim.height
	_rising = sim.vertical_speed > 0.0
	roll_progress = 1.0 - sim.dodge_time_left / GameConst.DODGE_TIME if sim.dodge_time_left > 0.0 else -1.0
	dashing = sim.dash_time_left > 0.0
	swing_index = sim.swing_index
	swing_progress = 1.0 - sim.swing_left / GameConst.BASIC_SWING_TIME if sim.swing_left > 0.0 else -1.0
	invulnerable = sim.iframes_left > 0.0
	_select_clip(_velocidade)


## Pausa no impacto: congela clipe e pose por alguns centésimos.
func hold(seconds: float) -> void:
	_hold_left = maxf(_hold_left, seconds)


func is_held() -> bool:
	return _hold_left > 0.0


func play_takeoff() -> void:
	_squash = TAKEOFF_STRETCH
	_squash_vel = 0.0
	_takeoff_left = TAKEOFF_CLIP_TIME


func play_land() -> void:
	_squash = LAND_SQUASH
	_squash_vel = 0.0
	_landing_left = LAND_CLIP_TIME


## Transformação do corpo (pivô na cintura), para testes e diagnóstico.
func body_transform() -> Transform3D:
	return _body.transform if _body != null else Transform3D.IDENTITY


## Altura real do modelo medida no glb (metros). Para diagnóstico e testes.
func model_height() -> float:
	return _model.scale.y * _measure_height() if _model != null else 0.0


func _step_squash(delta: float) -> void:
	var accel := -SQUASH_STIFFNESS * _squash - SQUASH_DAMPING * _squash_vel
	_squash_vel += accel * delta
	_squash += _squash_vel * delta


## Junta pulo, rolamento, dash, golpe e compressão numa transformação do pivô.
func _compose_body() -> void:
	if _body == null:
		return
	var basis := Basis.IDENTITY
	var stretch := Vector3(1.0 - _squash * 0.5, 1.0 + _squash, 1.0 - _squash * 0.5)
	var lift := height
	if roll_progress >= 0.0 and not _tem_clipe(CLIP_ROLL):
		basis = Basis(Vector3.RIGHT, roll_progress * TAU)
		var tuck := 1.0 - ROLL_TUCK * sin(PI * roll_progress)
		stretch *= Vector3(1.0, tuck, tuck)
	elif dashing:
		basis = Basis(Vector3.RIGHT, DASH_LEAN)
		stretch *= Vector3(1.0 - DASH_STRETCH * 0.5, 1.0 - DASH_STRETCH * 0.5, 1.0 + DASH_STRETCH)
	elif swing_progress >= 0.0:
		basis = _swing_twist()
	elif height > 0.0 and _rising:
		stretch *= Vector3(0.96, 1.06, 0.96)
	_body.transform = Transform3D(basis.scaled(stretch), Vector3(0.0, PIVOT_HEIGHT + lift, 0.0))
	_shadow.position = Vector3(0.0, SHADOW_LIFT, 0.0)
	var k := clampf(height / GameConst.JUMP_HEIGHT, 0.0, 1.0)
	_shadow.scale = Vector3.ONE * lerpf(1.0, 0.6, k)
	_glow.visible = invulnerable


## Torção leve do tronco no golpe (soma ao clipe). Não gira o corpo: o clipe do golpe faz o resto.
func _swing_twist() -> Basis:
	var t := _fase()
	var twist: Array = SWING_TWIST[clampi(swing_index, 0, 1)]
	var angle := lerpf(float(twist[0]), float(twist[1]), smoothstep(0.14,0.44,t))
	angle *= 0.09 * smoothstep(0,0.16,t) * (1.0-smoothstep(0.52,1.0,t))
	return Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, SWING_LEAN * sin(PI * t))


func _build_model() -> void:
	var scene := load(ARI_SCENE) as PackedScene
	if scene == null:
		push_error("PlayerView: não carregou %s (rode --import)" % ARI_SCENE)
		return
	_model = scene.instantiate() as Node3D
	_body.add_child(_model)
	RenderMaterials.apply_to_character(_model)
	_player = _find_first(_model, "AnimationPlayer") as AnimationPlayer
	_skeleton = _find_first(_model, "Skeleton3D") as Skeleton3D
	if _player == null or _skeleton == null:
		push_error("PlayerView: modelo sem AnimationPlayer ou Skeleton3D")
		return
	pose = PoseCombate.new(_skeleton)
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in _player.get_animation_list():
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if clip in LOOPING_CLIPS else Animation.LOOP_NONE
	_fit_to_height(GameConst.PLAYER_HEIGHT)
	_root_bone = _skeleton.find_bone(ROOT_BONE)
	if _root_bone >= 0:
		_rest_xz = Vector2(_skeleton.get_bone_rest(_root_bone).origin.x, _skeleton.get_bone_rest(_root_bone).origin.z)
	_select_clip(0.0)


## Golpe de combo: toca o clipe da afinidade pelo nome, na velocidade que faz o clipe durar o `time` do
## golpe (a animação termina junto com a recuperação). Sem clipe no modelo, o corpo faz a torção leve.
func show_attack(sim: CharacterSim) -> void:
	if _player == null or sim.attack_move == null:
		return
	var clip := ComboClips.pick(_player, sim.attack_move.clip)
	if clip == "" or (clip == _combo_clip and _player.is_playing()):
		return
	_combo_clip = clip
	current_clip = clip
	_player.speed_scale = ComboClips.rate_for(_player, clip, sim.attack_move.time)
	_player.play(clip, CLIP_BLEND)


## Escolhe o clipe do estado (golpe de combo mantém até o fim do próprio clipe). Ordem: rolamento,
## dash, pulo, pouso, reação, conjurar, guarda e, por fim, locomoção pela velocidade.
func _select_clip(speed: float) -> void:
	if _player == null:
		return
	if _combo_clip != "" and _player.is_playing() and _player.current_animation == _combo_clip:
		return
	_combo_clip = ""
	var escolha := _escolher(speed)
	if not _player.has_animation(escolha["clip"]):
		escolha = _locomocao(speed)
	_tocar(escolha["clip"], escolha["rate"])


func _escolher(speed: float) -> Dictionary:
	if roll_progress >= 0.0:
		return _ajustado(CLIP_ROLL, GameConst.DODGE_TIME)
	if dashing:
		return _ajustado(CLIP_DASH, GameConst.DASH_TIME)
	if height > 0.0:
		if _takeoff_left > 0.0:
			return _ajustado(CLIP_JUMP_START, TAKEOFF_CLIP_TIME)
		return {"clip": CLIP_JUMP_AIR, "rate": 1.0}
	if _landing_left > 0.0:
		return _ajustado(CLIP_JUMP_LAND, LAND_CLIP_TIME)
	if _hit_left > 0.0:
		return _ajustado(CLIP_HIT, HIT_CLIP_TIME)
	if _cast_left > 0.0 and ComboClips.cast_clip(affinity) != "":
		return _ajustado(ComboClips.cast_clip(affinity), CAST_CLIP_TIME)
	if guardando:
		return {"clip": CLIP_GUARD, "rate": 1.0}
	return _locomocao(speed)


func _ajustado(clip: String, seconds: float) -> Dictionary:
	return {"clip": clip, "rate": ComboClips.rate_for(_player, clip, seconds)}


func _locomocao(speed: float) -> Dictionary:
	var clip := CLIP_IDLE
	var rate := 1.0
	if speed >= GameConst.ANIM_RUN_FROM_SPEED:
		clip = CLIP_RUN
		rate = speed / GameConst.ANIM_RUN_REF_SPEED
	elif speed >= GameConst.ANIM_IDLE_SPEED:
		clip = CLIP_WALK
		rate = speed / GameConst.ANIM_WALK_REF_SPEED
	return {"clip": clip, "rate": clampf(rate, 0.5, 2.0)}


func _tocar(clip: String, rate: float) -> void:
	_player.speed_scale = rate
	if clip != current_clip:
		current_clip = clip
		_player.play(clip, CLIP_BLEND)


func _tem_clipe(clip: String) -> bool:
	return _player != null and _player.has_animation(clip)


func _lock_root_motion() -> void:
	if _skeleton == null or _root_bone < 0:
		return
	var hips_position := _skeleton.get_bone_pose_position(_root_bone)
	_skeleton.set_bone_pose_position(_root_bone, Vector3(_rest_xz.x, hips_position.y, _rest_xz.y))


## Escala o modelo para a altura de referência e apoia os pés no piso (y = 0) sob o pivô.
func _fit_to_height(target_height: float) -> void:
	var measured := _measure_height()
	if measured <= 0.0:
		push_error("PlayerView: altura do modelo zerada")
		return
	var k := target_height / measured
	_model.scale = Vector3.ONE * k
	_model.position = Vector3(0.0, -PIVOT_HEIGHT, 0.0)


func _measure_height() -> float:
	var box := AABB()
	var first := true
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var local := mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box.size.y


## Disco macio (gradiente radial): sombra no piso ou brilho de frente para a câmera (aditivo).
static func _make_disc(size: float, color: Color, alpha: float, billboard: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	if not billboard:
		quad.orientation = PlaneMesh.FACE_Y
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, alpha)
	mat.albedo_texture = _soft_dot()
	mat.no_depth_test = false
	if billboard:
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	node.material_override = mat
	return node


static func _soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	gradient.add_point(0.55, Color(1.0, 1.0, 1.0, 0.6))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


static func _find_first(root: Node, type_name: String) -> Node:
	var found := root.find_children("*", type_name, true, false)
	return found[0] if not found.is_empty() else null
