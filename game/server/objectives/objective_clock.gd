class_name ObjectiveClock
extends RefCounted
## Relógio da expedição, no servidor. Avisos (300, 120, 30 s) saem uma única vez.

var duration: float
var elapsed := 0.0
var running := false
var expired := false
var warnings_sent: Array[float] = []
var _last_whole := -1


func _init(p_duration: float = GameConst.EXPEDITION_TIME) -> void:
	duration = p_duration


func time_left() -> float:
	return maxf(duration - elapsed, 0.0)


func start() -> Array[Dictionary]:
	if running or expired:
		return []
	running = true
	_last_whole = ceili(time_left())
	return [{"type": "expedition_timer_changed", "seconds_left": time_left()}]


func stop() -> void:
	running = false


func step(dt: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if not running:
		return events
	elapsed += dt
	var left := duration - elapsed
	for threshold in GameConst.TIMER_WARNINGS:
		var th: float = threshold
		if th < duration and left <= th and not warnings_sent.has(th):
			warnings_sent.append(th)
			events.append({"type": "expedition_timer_warning", "seconds_left": th})
	if left <= GameConst.OBJECTIVE_EPSILON:
		running = false
		expired = true
		events.append({"type": "expedition_timer_changed", "seconds_left": 0.0})
		events.append({"type": "expedition_expired"})
		return events
	var whole := ceili(left)
	if whole != _last_whole:
		_last_whole = whole
		events.append({"type": "expedition_timer_changed", "seconds_left": left})
	return events


func to_dict() -> Dictionary:
	return {"duration": duration, "elapsed": elapsed, "running": running, "expired": expired, "warnings_sent": warnings_sent.duplicate()}


func from_dict(d: Dictionary) -> void:
	duration = float(d.get("duration", duration))
	elapsed = float(d.get("elapsed", 0.0))
	running = bool(d.get("running", false))
	expired = bool(d.get("expired", false))
	warnings_sent.clear()
	for w in d.get("warnings_sent", []):
		warnings_sent.append(float(w))
	_last_whole = ceili(time_left())
