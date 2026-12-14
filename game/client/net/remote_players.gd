class_name RemotePlayers
extends Node3D
## Aliados na tela: uma PlayerView por jogador remoto, posição interpolada com atraso
## (GameConst.INTERP_DELAY). O relógio de renderização anda com o tempo local e se
## realinha a cada confirmação do servidor, então não trava entre pacotes de 15 Hz.

var _interp := RemoteInterpolator.new()
var _views: Dictionary = {}        # id -> PlayerView
var _last_pos: Dictionary = {}     # id -> Vector3 (para estimar a velocidade)
var _base_clock := 0.0
var _base_elapsed := 0.0
var _elapsed := 0.0
var _local_id := ""


func setup(local_player_id: String) -> void:
	_local_id = local_player_id


## Chamado a cada estado do servidor: alimenta o buffer de cada aliado.
func on_state(state: Dictionary) -> void:
	_base_clock = float(state.get("clock", _base_clock))
	_base_elapsed = _elapsed
	for other in state.get("others", []):
		var id: String = other["id"]
		if id == _local_id:
			continue
		_interp.push(id, _base_clock, other["pos"], float(other["yaw"]))
	_drop_absent(state.get("others", []))


func _process(delta: float) -> void:
	_elapsed += delta
	var render_clock := _interp.render_clock_for(_estimated_clock())
	for id in _interp.player_ids():
		var pose := _interp.sample(id, render_clock)
		if pose.is_empty():
			continue
		var view := _view_for(id)
		var pos: Vector3 = pose["pos"]
		var previous: Vector3 = _last_pos.get(id, pos)
		var speed := previous.distance_to(pos) / maxf(delta, 0.0001)
		_last_pos[id] = pos
		view.set_pose(pos, float(pose["yaw"]), speed)


func view_of(player_id: String) -> PlayerView:
	return _views.get(player_id) as PlayerView


func _estimated_clock() -> float:
	return _base_clock + (_elapsed - _base_elapsed)


func _view_for(player_id: String) -> PlayerView:
	if _views.has(player_id):
		return _views[player_id]
	var view := PlayerView.new()
	view.name = "Remote_%s" % player_id
	add_child(view)
	_views[player_id] = view
	return view


func _drop_absent(others: Array) -> void:
	var present := {}
	for other in others:
		present[other["id"]] = true
	for id in _views.keys():
		if not present.has(id):
			(_views[id] as Node).queue_free()
			_views.erase(id)
			_last_pos.erase(id)
			_interp.forget(id)
