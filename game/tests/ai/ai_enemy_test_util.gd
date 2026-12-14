class_name AiEnemyTestUtil
extends RefCounted
## Utilidades dos testes do bestiário (não é teste: não começa com test_).

const DT := 0.05
const SEED := 2026
const START := Vector3.ZERO
const PLAYER_ID := "jogador"
## Dentro do alcance de disparo de todos os adversários do capítulo 05.
const PLAYER_SPOT := Vector3(2.5, 0.0, 0.0)
const MAX_WARN_SECONDS := 40.0


static func player(pos: Vector3) -> Dictionary:
	return AiTestUtil.target(PLAYER_ID, pos)


## Roda `seconds` com o jogador em `player_pos` (e `extra` na lista de alvos).
static func run_with(enemy: AiEnemyBase, player_pos: Vector3, seconds: float, extra: Array = []) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var t := 0.0
	while t < seconds:
		var targets: Array = [player(player_pos)]
		targets.append_array(extra)
		all.append_array(enemy.step(DT, targets))
		t += DT
	return all


## Roda até o primeiro aviso de golpe. Devolve {events, warning} (warning vazio se não surgiu).
static func run_to_warning(enemy: AiEnemyBase, player_pos: Vector3, max_s: float, extra: Array = []) -> Dictionary:
	var all: Array[Dictionary] = []
	var t := 0.0
	while t < max_s:
		var targets: Array = [player(player_pos)]
		targets.append_array(extra)
		var ev := enemy.step(DT, targets)
		t += DT
		all.append_array(ev)
		var found := AiTestUtil.of_type(ev, "warning")
		if not found.is_empty():
			return {"events": all, "warning": found[0]}
	return {"events": all, "warning": {}}


## Um ponto dentro da área avisada (centro, ou meio alcance na direção).
static func point_inside(area: Dictionary) -> Vector3:
	match str(area["shape"]):
		"ring":
			return area["center"]
		"cone":
			return area["origin"] + area["dir"] * float(area["radius"]) * 0.5
		"rect":
			return area["origin"] + area["dir"] * float(area["length"]) * 0.5
	return Vector3.ZERO
