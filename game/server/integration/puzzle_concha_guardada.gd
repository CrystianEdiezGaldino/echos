class_name PuzzleConchaGuardada
extends RefCounted
## Concha guardada (14-Roteiro, capítulo 6; puzzle K2 do doc 16): uma das doze conchas opcionais fica numa
## piscina de maré atrás de uma grade. A grade é uma plataforma de eco (regra "echo"): só fica de pé enquanto o
## eco segura a placa. Quem atravessa a grade nesse tempo fica dentro da piscina (passagem liberada, fica aberta)
## e aí pode ouvir a concha com E. Concha ouvida uma vez: resolvido, sem punição.
## Eventos: platform_solid_changed (grade), passagem_aberta {puzzle_id} uma vez, shell_heard {shell_id, line_id,
## person_id}, puzzle_solved {puzzle_id} uma vez. O line_id é o id da concha (ConchaDevolucao.lembranca).

const PUZZLE_ID := "concha_guardada"
const GRADE_ID := "concha_guardada/grade"
const SHELL_ID := "marisqueira"
const PLATE_CENTER := Vector3(-1.5, 0.0, -1.5)
const PLATE_SIZE := Vector2(2.0, 2.0)
const GRADE_CENTER := Vector3(0.0, 0.0, -3.0)
const GRADE_SIZE := Vector2(3.0, 1.5)
const SHELL_POSITION := Vector3(0.0, 0.0, -6.0)

var grade: PuzzleEchoPlatform
var shells: PuzzleTalkingShell
var inside := false   # alguém atravessou a grade enquanto ela estava de pé
var solved := false


func _init() -> void:
	grade = PuzzleEchoPlatform.new(GRADE_ID, PLATE_CENTER, GRADE_CENTER, GRADE_SIZE, PuzzleRules.SOURCE_ECHO, PLATE_SIZE)
	shells = PuzzleTalkingShell.new()
	shells.add_shell(SHELL_ID, SHELL_POSITION, SHELL_ID, "")


## people: {id: Vector3}. echoes: [{id, position, authorized}]. Devolve os eventos deste passo.
func step(people: Dictionary, echoes: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = grade.step(people, echoes)
	if inside:
		return events
	for pid in people:
		if grade.can_stand(people[pid]):
			inside = true
			events.append({"type": "passagem_aberta", "puzzle_id": PUZZLE_ID})
			break
	return events


## E de uma pessoa em `position`. Antes de atravessar a grade, a concha não responde.
func interact(person_id: String, position: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not inside or solved:
		return out
	for ev in shells.interact(person_id, position):
		out.append(ev)
		if str(ev["type"]) == "shell_heard":
			solved = true
			out.append({"type": "puzzle_solved", "puzzle_id": PUZZLE_ID})
	return out
