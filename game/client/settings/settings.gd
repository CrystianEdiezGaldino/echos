extends Node
## Settings (autoload) — opções de acessibilidade, áudio e controles do cliente.
## Dono: Interface. Câmera, Áudio e HUD só leem e escutam `changed`.

signal changed(key: String, value: Variant)

const SAVE_PATH := "user://settings.cfg"
const SCALE_MIN := 0.8
const SCALE_MAX := 1.5

const DEFAULT_VALUES := {
	"ui_scale": 1.0,                # 0.8 a 1.5
	"high_contrast": false,
	"reduce_flashes": false,
	"reduce_camera_motion": false,  # troca viagem entre modos por corte com fusão curta
	"camera_shake": 1.0,            # 0 = tremor zero
	"hold_to_toggle": false,        # true = alternar em vez de segurar
	"paper_grain": true,
	"sepia_outline": true,
	"volume_music": 0.8,
	"volume_voice": 1.0,
	"volume_sfx": 1.0,
	"subtitles": true,
	# --- Integração do Ato I ---
	"relogio_calmo": false,         # Acessibilidade: true = sem relógio do eclipse e sem fim (GameConst.SETTING_CALM_CLOCK)
	"bindings": {},                 # ação -> Array de {"t": "key"|"mouse", "c": código}
}

var values: Dictionary = DEFAULT_VALUES.duplicate(true)
var save_path: String = SAVE_PATH  # testes apontam para outro arquivo


func _ready() -> void:
	InputSetup.ensure_actions()
	load_settings()


func get_value(key: String) -> Variant:
	return values.get(key)


func set_value(key: String, value: Variant) -> void:
	if not values.has(key):
		push_error("Settings: chave desconhecida %s" % key)
		return
	if key == "ui_scale":
		value = clampf(float(value), SCALE_MIN, SCALE_MAX)
	values[key] = value
	changed.emit(key, value)


## Volta tudo ao padrão (inclusive controles) e avisa cada chave.
func reset_defaults() -> void:
	reset_bindings()
	for key in DEFAULT_VALUES.keys():
		if key == "bindings":
			continue
		set_value(key, DEFAULT_VALUES[key])


# --- Remapeamento ---

## Associa `event` à `action`. Se outra ação já usa o botão, as duas trocam.
func rebind(action: String, event: InputEvent) -> bool:
	if not InputSetup.DEFAULTS.has(action):
		return false  # ação fora de InputSetup: recusa sem ruído
	InputSetup.ensure_actions()
	var entry := _event_to_entry(event)
	if entry.is_empty():
		return false
	var bindings: Dictionary = (values["bindings"] as Dictionary).duplicate(true)
	var previous := _entries_of(action)
	for other in InputSetup.DEFAULTS.keys():
		if other == action:
			continue
		var theirs := _entries_of(other)
		if theirs.has(entry):
			theirs.erase(entry)
			bindings[other] = theirs + previous
	bindings[action] = [entry]
	values["bindings"] = bindings
	apply_bindings()
	changed.emit("bindings", bindings)
	return true


func reset_bindings() -> void:
	InputSetup.ensure_actions()
	for action in InputSetup.DEFAULTS.keys():
		_replace_events(action, _default_entries(action))
	values["bindings"] = {}
	changed.emit("bindings", values["bindings"])


func apply_bindings() -> void:
	var bindings: Dictionary = values["bindings"]
	for action in bindings.keys():
		if InputMap.has_action(action):
			_replace_events(action, bindings[action])


func _default_entries(action: String) -> Array:
	var out: Array = []
	for code in InputSetup.DEFAULTS[action]:
		var entry := _event_to_entry(InputSetup._make_event(action, code))
		if not entry.is_empty():
			out.append(entry)
	return out


func _entries_of(action: String) -> Array:
	var out: Array = []
	if not InputMap.has_action(action):
		return out
	for ev in InputMap.action_get_events(action):
		var entry := _event_to_entry(ev)
		if not entry.is_empty():
			out.append(entry)
	return out


func _replace_events(action: String, entries: Array) -> void:
	InputMap.action_erase_events(action)
	for entry in entries:
		var ev := _entry_to_event(entry)
		if ev != null:
			InputMap.action_add_event(action, ev)


func _event_to_entry(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if code != 0:
			return {"t": "key", "c": int(code)}
	elif event is InputEventMouseButton:
		return {"t": "mouse", "c": int(event.button_index)}
	return {}


func _entry_to_event(entry: Variant) -> InputEvent:
	if not (entry is Dictionary) or not entry.has("t") or not entry.has("c"):
		return null
	if entry["t"] == "mouse":
		var mb := InputEventMouseButton.new()
		mb.button_index = int(entry["c"])
		return mb
	var key := InputEventKey.new()
	key.physical_keycode = int(entry["c"])
	return key


# --- Persistência ---

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return
	for key in values.keys():
		values[key] = cfg.get_value("settings", key, values[key])
	values["ui_scale"] = clampf(float(values["ui_scale"]), SCALE_MIN, SCALE_MAX)
	if not (values["bindings"] is Dictionary):
		values["bindings"] = {}
	apply_bindings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in values.keys():
		cfg.set_value("settings", key, values[key])
	var err := cfg.save(save_path)
	if err != OK:
		push_error("Settings: falha ao salvar (%d)" % err)
