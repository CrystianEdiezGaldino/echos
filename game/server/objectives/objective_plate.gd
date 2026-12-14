class_name ObjectivePlate
extends RefCounted
## Placa de pressão de 2 m. Pessoa sempre pode pressioná-la; eco só se a placa tiver
## a flag espiral (accepts_echo) E o eco vier marcado como autorizado pela simulação de Ecos.

var plate_id: String
var center: Vector3
var size: float
var accepts_echo: bool
var active := false
var sources: Array[String] = []


func _init(p_id: String, p_center: Vector3, p_accepts_echo: bool = true, p_size: float = GameConst.PLATE_SIZE) -> void:
	plate_id = p_id
	center = p_center
	accepts_echo = p_accepts_echo
	size = p_size


func contains(pos: Vector3) -> bool:
	var half := size * 0.5
	return absf(pos.x - center.x) <= half and absf(pos.z - center.z) <= half


## people: {person_id: Vector3}. echoes: [{id, position: Vector3, authorized: bool}].
## Devolve os ids (ordenados) que sustentam a placa neste passo.
func contacts(people: Dictionary, echoes: Array) -> Array[String]:
	var found: Array[String] = []
	for pid in people:
		if contains(people[pid]):
			found.append(str(pid))
	if accepts_echo:
		for e in echoes:
			if bool(e.get("authorized", false)) and contains(e.get("position", Vector3.INF)):
				found.append(str(e.get("id", "")))
	found.sort()
	return found


## Atualiza o estado e devolve [evento] só quando o contato muda.
func update(people: Dictionary, echoes: Array) -> Array[Dictionary]:
	sources = contacts(people, echoes)
	var now_active := not sources.is_empty()
	var events: Array[Dictionary] = []
	if now_active != active:
		active = now_active
		events.append({"type": "plate_contact_changed", "plate_id": plate_id, "active": active})
	return events
