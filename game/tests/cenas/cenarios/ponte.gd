extends CenaCenario
## Cenário "ponte": M01 a M03 feitos pelo servidor (a porta da ponte só abre depois disso).
## O personagem entra pela porta, anda até além da linha de chegada (z 16), volta pela porta de saída e,
## já na sala de prova, aperta V. O eco repete o trecho gravado, que inclui a travessia: é a travessia
## "echo". Depois o personagem entra de novo e luta com o Cervo (golpe e esquiva). O servidor decide tudo.

const DOOR_STAND := Vector3(1.2, 0.0, 5.2)       # perto da porta de entrada (0, 0, 6,5); longe de "Iniciar"
const BRIDGE_FAR := Vector3(0.0, 0.0, 18.0)      # além da linha de chegada (z 16)
const BRIDGE_DOOR_OUT := Vector3(0.0, 0.0, 10.5) # 1,5 m da porta de saída (0, 0, 9)
const ARENA_STAND := Vector3(0.0, 0.0, 26.5)     # perto do Cervo (0, 0, 30)
const BOSS_AIM := Vector3(0.0, 0.0, 30.0)
const ECHO_WAIT := 4.5                           # o eco dura 4 s
const SETTLE := 0.3
const FIGHT_ROUNDS := 4
const ROUND_SECONDS := 1.2


func server_ready(cena: CenaTeste) -> void:
	cena._server.session.player_joined.connect(_on_solo_joined.bind(cena), CONNECT_ONE_SHOT)


func _on_solo_joined(pid: String, cena: CenaTeste) -> void:
	complete_m03(cena, pid)


func build(cena: CenaTeste) -> void:
	cena.run_script(_steps())


func _steps() -> Array:
	var steps: Array = [
		{"log": "ponte: entra pela porta da ponte"},
		{"walk": DOOR_STAND},
		{"press": "interact"},
		{"wait": SETTLE},
		{"log": "ponte: anda além da chegada e volta à porta de saída"},
		{"walk": BRIDGE_FAR},
		{"walk": BRIDGE_DOOR_OUT},
		{"press": "interact"},
		{"wait": SETTLE},
		{"log": "sala de prova: aperta V; o eco repete a travessia"},
		{"press": "echo"},
		{"wait": ECHO_WAIT},
		{"log": "ponte: entra de novo e segue para a arena"},
		{"walk": DOOR_STAND},
		{"press": "interact"},
		{"wait": SETTLE},
		{"walk": ARENA_STAND},
	]
	for i in FIGHT_ROUNDS:
		steps.append({"attack": BOSS_AIM})
		steps.append({"wait": ROUND_SECONDS})
		steps.append({"dodge": Vector2(0.0, -1.0)})
		steps.append({"wait": ROUND_SECONDS})
	return steps
