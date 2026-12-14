extends CenaCenario
## Cenário "sino": o solo começa com M01 a M03 feitos, o Cervo libertado (M04) e a expedição em andamento,
## no templo. O personagem vai ao sino e segura E por 2 s dentro do limite: M05 completa.
## O estado inicial é montado pelo servidor quando o solo entra (mesma sequência de test_cervo_flow.gd).

const BELL_STAND := Vector3(0.0, 0.0, -10.5)     # ao sul do sino (0, 0, -12,5), dentro do alcance do E
const BELL_HOLD_SECONDS := 2.6                   # 2 s de interação com folga
const SUMMARY_SECONDS := 3.0


func server_ready(cena: CenaTeste) -> void:
	cena._server.session.player_joined.connect(_on_solo_joined.bind(cena), CONNECT_ONE_SHOT)


func build(cena: CenaTeste) -> void:
	cena.run_script([
		{"log": "sino: vai ao sino e segura E por 2 s"},
		{"walk": BELL_STAND},
		{"press": "interact"},
		{"wait": BELL_HOLD_SECONDS},
		{"wait": SUMMARY_SECONDS},
	])


func _on_solo_joined(pid: String, cena: CenaTeste) -> void:
	complete_m03(cena, pid)
	var session := cena._server.session
	cena._chapter["missions"].push_event({"type": MissionIds.EV_BRIDGE_CROSSED, "method": "echo"})
	cena._chapter["missions"].push_event({"type": MissionIds.EV_DEER_FREED})
	(cena._chapter["temple"] as TempleSystem).free_guardian()
	session.interactions.complete("start_expedition", pid)
	session.move_player_to_room(pid, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)
