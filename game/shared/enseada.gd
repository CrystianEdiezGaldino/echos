extends RefCounted
## Coordenadas partilhadas pela simulação e pela apresentação.
const ID := "enseada_farol"
const AREA := Rect2(56,-18,48,36)
const EMBARQUE := Vector3(-5,0,-6.8)
const VOLTA := Vector3(80,0,16)
const CHEGADA := Vector3(80,0,13.5)
const TORRE := Vector3(80,0,-14)
const LOCAIS := [Vector3(60,0,8),Vector3(66,0,-12),Vector3(99,0,-3)]
const NOMES := ["Caixa de sal","Caderno do vigia","Lanterna partida"]
const PISTAS := ["Entre os cristais de sal, um prisma azul ainda guarda o som das ondas.",
	"Na última página, três feixes convergem para a torre ao norte.",
	"A chama se apagou. O vidro ainda reflete uma estrela dourada."]
const COMPLETO := 7
const ACESO := 8
# Duas pequenas lagoas obrigam a escolher por onde seguir.
static func barreiras() -> Array[Rect2]:
	return [Rect2(69,1,6,7),Rect2(86,-8,6,9)]
