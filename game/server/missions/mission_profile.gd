class_name MissionProfile
extends RefCounted
## Estado persistente de missões de uma conta/personagem. Progressão grava
## to_dict() e restaura com from_dict(). Nunca é alterado pelo cliente.

var completed: Dictionary = {}       # mission_id -> int (quantas conclusões)
var once_granted: Dictionary = {}    # "kind:id" -> true (recompensas únicas já entregues)
var access: Dictionary = {}          # acessos permanentes (ex.: ponte_acesso) -> true
var diary: Dictionary = _new_diary()
var story_flags: Dictionary = {}     # marcas de escolha (MissionIds.STORY_FLAGS) -> true; só cresce


static func _new_diary() -> Dictionary:
	return {"first_final": "", "finals": {}, "stamps": [], "nilo_rescued": false}


func is_completed(mission_id: String) -> bool:
	return int(completed.get(mission_id, 0)) > 0


func completions(mission_id: String) -> int:
	return int(completed.get(mission_id, 0))


func record_completion(mission_id: String) -> bool:
	## Devolve true se for a primeira conclusão.
	var first := not is_completed(mission_id)
	completed[mission_id] = completions(mission_id) + 1
	return first


func try_grant_once(kind: String, id: String) -> bool:
	var key := "%s:%s" % [kind, id]
	if once_granted.has(key):
		return false
	once_granted[key] = true
	return true


func add_stamp(stamp_id: String) -> void:
	var stamps: Array = diary["stamps"]
	if not stamps.has(stamp_id):
		stamps.append(stamp_id)


func record_final(final_id: String) -> void:
	## O primeiro final nunca é sobrescrito; o histórico apenas acumula.
	if String(diary["first_final"]) == "":
		diary["first_final"] = final_id
	var finals: Dictionary = diary["finals"]
	finals[final_id] = int(finals.get(final_id, 0)) + 1


## Grava a marca de uma escolha. Devolve true se ela é nova na conta.
func add_story_flag(flag: String) -> bool:
	if story_flags.has(flag):
		return false
	story_flags[flag] = true
	return true


func has_flag(flag: String) -> bool:
	match flag:
		"nilo_rescued":
			return bool(diary["nilo_rescued"])
		"bridge_access":
			return bool(access.get(MissionIds.UNLOCK_BRIDGE, false))
		"compass_given":
			return once_granted.has("%s:%s" % [MissionIds.KIND_ITEM, MissionIds.ITEM_BUSSOLA])
		_:
			return story_flags.has(flag)


func to_dict() -> Dictionary:
	return {"completed": completed.duplicate(), "once_granted": once_granted.duplicate(),
		"access": access.duplicate(), "diary": diary.duplicate(true),
		"story_flags": story_flags.duplicate()}


static func from_dict(data: Dictionary) -> MissionProfile:
	var p := MissionProfile.new()
	p.completed = (data.get("completed", {}) as Dictionary).duplicate()
	p.once_granted = (data.get("once_granted", {}) as Dictionary).duplicate()
	p.access = (data.get("access", {}) as Dictionary).duplicate()
	p.story_flags = (data.get("story_flags", {}) as Dictionary).duplicate()
	var d := _new_diary()
	d.merge((data.get("diary", {}) as Dictionary).duplicate(true), true)
	p.diary = d
	return p
