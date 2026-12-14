extends PuzzleCenario
## Cenário "puzzle_concha_que_fala" (Costa das Conchas, puzzle K1): o jogador chega a cada concha e aperta E.
## Cada uma toca uma lembrança em legenda; as três do sino fecham o grupo (PuzzleTalkingShell). A quarta,
## opcional, não conta para o grupo.

const SHELLS := {
	"sino_1": Vector3(-3.0, 0.0, -4.0),
	"sino_2": Vector3(0.0, 0.0, -6.0),
	"sino_3": Vector3(3.0, 0.0, -4.0),
	"opcional_1": Vector3(-2.0, 0.0, 4.0),
}
const LINES := {
	"ouviu_a": "Uma voz de criança assobia duas notas e ri.",
	"ouviu_b": "Uma avó conta um nome que o mar levou.",
	"ouviu_c": "Alguém diz: quando o sino tocar, eu volto.",
	"opcional": "Um pescador canta baixinho, sem pressa.",
}
const GROUP_TEXT := "A areia vibra no rumo das Falésias."
const SINO := "sino"

var _shells: PuzzleTalkingShell


func _setup_view(view: PuzzleView) -> void:
	_shells = PuzzleTalkingShell.new()
	_shells.add_shell("sino_1", SHELLS["sino_1"], "ouviu_a", SINO)
	_shells.add_shell("sino_2", SHELLS["sino_2"], "ouviu_b", SINO)
	_shells.add_shell("sino_3", SHELLS["sino_3"], "ouviu_c", SINO)
	_shells.add_shell("opcional_1", SHELLS["opcional_1"], "opcional", "")
	for id in SHELLS:
		view.add_shell(id, SHELLS[id])


func _script() -> Array:
	return [
		{"log": "costa: chega a cada concha e aperta E"},
		{"walk": SHELLS["sino_1"]}, {"do": Callable(self, "_hear")}, {"wait": 1.5},
		{"walk": SHELLS["sino_2"]}, {"do": Callable(self, "_hear")}, {"wait": 1.5},
		{"walk": SHELLS["sino_3"]}, {"do": Callable(self, "_hear")}, {"wait": 1.5},
		{"walk": SHELLS["opcional_1"]}, {"do": Callable(self, "_hear")}, {"wait": 1.5},
	]


func _hear() -> void:
	var events := _shells.interact(PLAYER_ID, player_pos())
	emit_events(events)
	for ev in events:
		if ev["type"] == "shell_heard":
			subtitle(str(LINES[str(ev["line_id"])]))
		elif ev["type"] == "shell_group_complete":
			subtitle(GROUP_TEXT)
