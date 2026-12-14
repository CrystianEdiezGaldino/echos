class_name CervoBridge
extends RefCounted
## Regra da travessia da ponte (pura, sem nós nem rede).
## Cruzar é chegar à linha de chegada (z >= CERVO_BRIDGE_FAR_Z). A ponte conta com o eco que chega
## do outro lado, ou com dois personagens do outro lado (um parceiro e quem vai junto).
## Um personagem sozinho, sem eco, não cruza: a ponte pede um parceiro ou o eco.

const METHOD_ECHO := "echo"
const METHOD_PARTNER := "partner"
const PARTNERS_NEEDED := 2


static func beyond(point: Vector3) -> bool:
	return point.z >= GameConst.CERVO_BRIDGE_FAR_Z


## Método da travessia que vale agora, ou "" se ninguém cruzou.
## people: posições dos personagens na ponte ou na arena. echoes: posições dos ecos ativos.
static func method(people: Array, echoes: Array) -> String:
	for point in echoes:
		if beyond(point):
			return METHOD_ECHO
	var across := 0
	for point in people:
		if beyond(point):
			across += 1
	return METHOD_PARTNER if across >= PARTNERS_NEEDED else ""


## Dois lados de água que deixam só a faixa da ponte livre (obstáculos da sala).
static func water_obstacles() -> Array[Rect2]:
	var bounds := GameConst.CERVO_BOUNDS
	var top := bounds.position.y
	var length := GameConst.CERVO_BRIDGE_FAR_Z - top
	var side := bounds.size.x * 0.5 - GameConst.CERVO_BRIDGE_HALF_WIDTH
	var out: Array[Rect2] = []
	out.append(Rect2(bounds.position.x, top, side, length))
	out.append(Rect2(GameConst.CERVO_BRIDGE_HALF_WIDTH, top, side, length))
	return out
