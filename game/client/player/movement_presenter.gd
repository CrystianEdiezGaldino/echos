class_name MovementPresenter
extends Node3D
## Sensação do movimento de combate do jogador local. Só apresenta:
##  - LocalPlayer.motion_event (previsão): pulo, pouso, dash, rolamento, golpe e recusa viram pose,
##    rastro de aquarela, som macio e o anel de vigor piscando.
##  - EventBus.combat_result (servidor): golpe do jogador que acertou vira pausa no impacto (hit-stop),
##    recuo leve do alvo e tremor suave de câmera (CameraRig.add_shake, que já obedece Settings
##    camera_shake: 0 = sem tremor). Esquiva confirmada pelo servidor vira um brilho em volta.
## Nada aqui decide dano, custo ou acerto.

const SWING_MEMORY := 0.4             # s: acerto até aqui depois de um golpe conta como desse golpe
const RECOIL_ANGLE := 0.2             # rad de recuo do alvo (golpes 1 e 2)
const RECOIL_FINISH_ANGLE := 0.34     # rad no 3º golpe
const RECOIL_TIME := 0.28             # s de ida e volta do recuo
const SFX_ROLL := "esquiva"
const SFX_SWING := "basico-pulso"
const SFX_SWING_FINISH := "basico-final"
const SFX_HIT := "acerto"
const SFX_DENIED := "tecnica-negada"

var local: LocalPlayer
var view: PlayerView
var camera_rig: Object                # precisa de add_shake(amount); null = sem tremor
var audio: Object                     # precisa de play_sfx(nome, posicao); por padrão o AudioDirector
var resolver: Callable = Callable()   # id -> Node3D do alvo (boneco, inimigo) ou null
var fx: RenderMovementFx
var ring: RenderVigorRing
var sfx: MovementSfx
var last_hitstop := 0.0               # para testes e diagnóstico
var last_shake := 0.0
var _since_swing := 99.0
var _last_swing_index := -1
var _swing_move: ComboMove = null     # golpe de combo deste swing (pausa e tremor vêm do arquivo); null = básico
var _recoils: Dictionary = {}         # nó -> {basis, axis, angle, t}


func _ready() -> void:
	if fx == null:
		fx = RenderMovementFx.new()
		add_child(fx)
	if ring == null:
		ring = RenderVigorRing.new()
		add_child(ring)
	if sfx == null:
		sfx = MovementSfx.new()
		add_child(sfx)
	if audio == null:
		audio = get_node_or_null("/root/AudioDirector")
	if not EventBus.ability_used.is_connected(_tecnica):
		EventBus.ability_used.connect(_tecnica)
	if not EventBus.combat_result.is_connected(_on_combat_result):
		EventBus.combat_result.connect(_on_combat_result)


func _tecnica(caster: String, _id: String, _origem: Vector3, _direcao: Vector3) -> void:
	if local != null and caster == local.player_id and view != null:
		view.iniciar_conjurar()


func _exit_tree() -> void:
	if EventBus.ability_used.is_connected(_tecnica):
		EventBus.ability_used.disconnect(_tecnica)
	if EventBus.combat_result.is_connected(_on_combat_result):
		EventBus.combat_result.disconnect(_on_combat_result)


## Liga ao jogador local (chamado por LocalPlayer.setup). Também serve para testes com dublês.
func setup(player: LocalPlayer) -> void:
	local = player
	view = player.view
	if camera_rig == null:
		camera_rig = player.camera_rig
	if not player.motion_event.is_connected(on_motion):
		player.motion_event.connect(on_motion)


func _process(delta: float) -> void:
	_since_swing += delta
	_step_recoils(delta)
	if local == null or ring == null or view == null:
		return
	ring.follow(view.global_position)
	ring.show_state(local.prediction.sim)


func on_motion(kind: String, data: Dictionary) -> void:
	# A previsão já virou para a mira neste passo; a pose do view só muda depois (LocalPlayer._update_view).
	var pos := local.prediction.sim.position if local != null else Vector3.ZERO
	var yaw := local.prediction.sim.yaw if local != null else 0.0
	match kind:
		"dodge":
			fx.start_trail(view, RenderMovementFx.TRAIL_ROLL, GameConst.DODGE_TIME)
			_play(SFX_ROLL, pos)
		"dash":
			fx.start_trail(view, RenderMovementFx.TRAIL_DASH, GameConst.DASH_TIME)
			sfx.play(MovementSfx.DASH)
		"jump":
			if view != null:
				view.play_takeoff()
			fx.puff(pos, RenderMovementFx.PUFF_TAKEOFF)
			sfx.play(MovementSfx.JUMP)
		"land":
			if view != null:
				view.play_land()
			fx.puff(pos, RenderMovementFx.PUFF_LAND)
			sfx.play(MovementSfx.LAND)
		"attack":
			_on_swing(int(data.get("index", 0)), pos, yaw)
		"denied":
			_on_denied(str(data.get("what", "")))


func _on_swing(index: int, pos: Vector3, yaw: float) -> void:
	_since_swing = 0.0
	_last_swing_index = index
	_swing_move = _combo_move_of(index)
	fx.swing_arc(pos, yaw, index, local.prediction.sim.height if local != null else 0.0)
	_play(SFX_SWING_FINISH if index == GameConst.BASIC_CHAIN.size() - 1 else SFX_SWING, pos)


## Rolamento sem vigor e dash sem carga: o anel pisca em âmbar macio e um som curto avisa.
func _on_denied(what: String) -> void:
	if not (what.begins_with("dodge:vigor") or what.begins_with("dash:cargas")):
		return
	ring.flash_denied()
	_play(SFX_DENIED, view.global_position if view != null else Vector3.INF)


func _on_combat_result(result: String, target_id: String, source_id: String) -> void:
	if local == null or local.player_id == "":
		return
	if result == "guarded" and target_id == local.player_id and view != null:
		view.bloqueio = 0.18
	if result == "hit" and target_id == local.player_id and view != null:
		view.reagir()
	if result == "dodged" and target_id == local.player_id and view != null:
		fx.dodge_spark(view.global_position)
		return
	if source_id != local.player_id or not (result == "hit" or result == "guarded"):
		return
	on_local_hit(target_id)


## Golpe do jogador confirmado pelo servidor: pausa, tremor e recuo. Terceiro golpe pesa mais.
func on_local_hit(target_id: String) -> void:
	var from_swing := _since_swing <= SWING_MEMORY
	var finisher := from_swing and _last_swing_index == GameConst.BASIC_CHAIN.size() - 1
	last_hitstop = GameConst.HITSTOP_FINISH_TIME if finisher else GameConst.HITSTOP_TIME
	last_shake = GameConst.HIT_SHAKE_FINISH if finisher else GameConst.HIT_SHAKE
	if not from_swing:
		last_hitstop = 0.0
		last_shake = GameConst.HIT_SHAKE * 0.5
	elif _swing_move != null:
		last_hitstop = _swing_move.hitstop
		last_shake = _swing_move.trauma
	if view != null and last_hitstop > 0.0:
		view.hold(last_hitstop)
	if camera_rig != null and camera_rig.has_method("add_shake"):
		camera_rig.call("add_shake", last_shake)
	_play(SFX_HIT, view.global_position if view != null else Vector3.INF)
	var target := _node_of(target_id)
	if target != null:
		if view != null and fx != null and from_swing:
			var centro := target.global_position
			var direcao := (view.global_position-centro).slide(Vector3.UP).normalized()
			centro.y = view.global_position.y + view.height + 1.22
			fx.impacto(centro+direcao*0.5,finisher)
		recoil(target, RECOIL_FINISH_ANGLE if finisher else RECOIL_ANGLE)


## Recuo leve: o alvo inclina para longe do jogador e volta (mola), sem mudar de lugar.
func recoil(target: Node3D, angle: float) -> void:
	var away := target.global_position - (view.global_position if view != null else Vector3.ZERO)
	away.y = 0.0
	if away.length() < 0.01:
		away = Vector3.FORWARD
	var axis := Vector3.UP.cross(away.normalized()).normalized()
	var base: Basis = _recoils[target]["basis"] if _recoils.has(target) else target.basis
	_recoils[target] = {"basis": base, "axis": axis, "angle": angle, "t": 0.0}


func _step_recoils(delta: float) -> void:
	for target in _recoils.keys():
		var r: Dictionary = _recoils[target]
		if not is_instance_valid(target):
			_recoils.erase(target)
			continue
		r["t"] = float(r["t"]) + delta
		var k := clampf(float(r["t"]) / RECOIL_TIME, 0.0, 1.0)
		var bend := sin(PI * k) * (1.0 - k * 0.5)
		(target as Node3D).basis = Basis(r["axis"], float(r["angle"]) * bend) * (r["basis"] as Basis)
		if k >= 1.0:
			(target as Node3D).basis = r["basis"]
			_recoils.erase(target)


## Golpe do combo da afinidade para o índice que acabou de sair (null sem combo).
func _combo_move_of(index: int) -> ComboMove:
	if local == null or view == null:
		return null
	return ComboClips.move_for(view.affinity, local.prediction.sim.attack_kind, index)


func _node_of(id: String) -> Node3D:
	if not resolver.is_valid():
		var root := get_tree().current_scene if is_inside_tree() else null
		if root != null and root.has_method("_node_for_id"):
			resolver = Callable(root, "_node_for_id")
	if not resolver.is_valid():
		return null
	return resolver.call(id) as Node3D


func _play(cue: String, pos: Vector3) -> void:
	if audio != null and audio.has_method("play_sfx"):
		audio.call("play_sfx", cue, pos)
