class_name TrainingWave
extends RefCounted
## Onda sinalizada simples do treino: cada ataque avisa (danger_warning), espera o aviso
## acabar e então fere quem estiver na área. Formas: "circle", "cone", "line".

const DEFAULT_WARN_TIME := 1.2
const DEFAULT_POWER := 40.0
const DEFAULT_COEFFICIENT := 1.0
const DEFAULT_GAP := 2.5

var running: bool = false
var finished: bool = false
var elapsed: float = 0.0

var _world_ref: WeakRef
var _entries: Array[Dictionary] = []   # {at, warn, shape, origin, dir, size..., power, coefficient}
var _next_id: int = 0
var _pending: Array[Dictionary] = []   # avisos ativos: {id, left, entry}
var _cursor: int = 0


func _init(world: CombatWorld) -> void:
	_world_ref = weakref(world)


## Padrão de treino: círculo no centro, cone frontal e linha, espaçados.
func load_default(center: Vector3, facing: Vector3 = Vector3(0.0, 0.0, -1.0)) -> void:
	var dir := HitShapes.flat_dir(facing)
	_entries = [
		{"at": 0.0, "warn": DEFAULT_WARN_TIME, "shape": "circle", "origin": center, "radius": 3.0},
		{"at": DEFAULT_GAP, "warn": DEFAULT_WARN_TIME, "shape": "cone", "origin": center, "dir": dir,
				"range": 6.0, "arc": 90.0},
		{"at": DEFAULT_GAP * 2.0, "warn": DEFAULT_WARN_TIME, "shape": "line", "origin": center, "dir": dir,
				"length": 8.0, "width": 2.0},
	]
	for e in _entries:
		e["power"] = DEFAULT_POWER
		e["coefficient"] = DEFAULT_COEFFICIENT


## Entradas personalizadas (mesmo formato do padrão).
func load_entries(entries: Array[Dictionary]) -> void:
	_entries = entries.duplicate(true)


func start() -> void:
	reset()
	running = not _entries.is_empty()


func reset() -> void:
	running = false
	finished = false
	elapsed = 0.0
	_cursor = 0
	var w := _world_ref.get_ref() as CombatWorld
	if w != null:
		for p in _pending:
			w.emit("danger_cleared", {"warning_id": p["id"]})
	_pending.clear()


func step(dt: float) -> void:
	if not running:
		return
	var w := _world_ref.get_ref() as CombatWorld
	if w == null:
		return
	elapsed += dt
	while _cursor < _entries.size() and float(_entries[_cursor]["at"]) <= elapsed + 0.000001:
		_open_warning(w, _entries[_cursor])
		_cursor += 1
	var still: Array[Dictionary] = []
	for p in _pending:
		p["left"] = float(p["left"]) - dt
		if float(p["left"]) <= 0.000001:
			_resolve(w, p)
		else:
			still.append(p)
	_pending = still
	if _cursor >= _entries.size() and _pending.is_empty():
		running = false
		finished = true
		w.emit("wave_finished", {})


func _open_warning(w: CombatWorld, entry: Dictionary) -> void:
	_next_id += 1
	var wid := "wave_%d" % _next_id
	_pending.append({"id": wid, "left": float(entry["warn"]), "entry": entry})
	w.emit("danger_warning", {"warning_id": wid, "kind": "wave", "area": _area_of(entry),
			"duration": float(entry["warn"])})


## Forma do aviso no formato que a ponte de render lê (RenderAreaMapper, ai_geometry.gd):
## anel com inner/outer (o círculo do treino é cheio: inner 0), cone com radius/angle_deg.
func _area_of(e: Dictionary) -> Dictionary:
	match str(e["shape"]):
		"circle":
			return {"shape": "ring", "center": e["origin"], "inner_radius": 0.0, "outer_radius": e["radius"]}
		"cone":
			return {"shape": "cone", "origin": e["origin"], "dir": e["dir"], "radius": e["range"],
				"angle_deg": e["arc"]}
	return {"shape": "rect", "origin": e["origin"], "dir": e["dir"], "length": e["length"], "width": e["width"]}


func _inside(e: Dictionary, p: Vector3) -> bool:
	match str(e["shape"]):
		"circle":
			return HitShapes.in_circle(e["origin"], float(e["radius"]), p)
		"cone":
			return HitShapes.in_cone(e["origin"], e["dir"], float(e["range"]), float(e["arc"]), p)
	return HitShapes.in_line(e["origin"], e["dir"], float(e["length"]), float(e["width"]), p)


func _resolve(w: CombatWorld, pending: Dictionary) -> void:
	var e: Dictionary = pending["entry"]
	w.emit("danger_cleared", {"warning_id": pending["id"]})
	for p in w.players():
		if not p.is_alive() or not _inside(e, p.position):
			continue
		# A onda corre rente ao chão (entrada "ground", padrão true): o pulo passa por cima.
		if bool(e.get("ground", true)) and p.clears_ground_hazard():
			w.emit("dodged", {"target": p.id, "source": "wave", "by": "jump"})
			continue
		w.apply_damage(p.id, float(e["power"]), float(e["coefficient"]), e["origin"], "wave",
				{"kind": "wave"})
