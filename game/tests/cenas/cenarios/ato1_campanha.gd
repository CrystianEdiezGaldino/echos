extends CenaCenario
## Cenário "ato1_campanha": o Ato I na cena de teste, do começo do templo ao retorno.
##   - M01 a M03 feitos pelo servidor; expedição iniciada; relógio encurtado para 60 s (só no teste).
##   - o personagem entra no templo, sai pela porta de volta: o relógio começa (aviso de 30 s).
##   - marca de história: Iara "Eu já vi este dia." (story_choice:contou_iara), gravada no servidor.
##   - relógio zera (~64 s): todos voltam ao começo da ponte. Ali o personagem anda para a frente.
##   - ~78 s: uma queda sem chance de volta: a sala recomeça (volta ao começo da ponte), sem tela de derrota.

## Tudo decidido pelo servidor. Os tempos são fixos para a gravação ficar repetível.

const SEED := 2026
const PROOF_STAND := Vector3(-9.0, 0.0, -5.0)    # perto da porta de entrada do templo (-9, 0, -6.5)
const TEMPLE_OUT_STAND := Vector3(-9.0, 0.0, -9.8)  # do lado de dentro, perto da porta de volta (-9, 0, -9)
const SETTLE := 0.6
const CAMPAIGN_CLOCK_TEST_SECONDS := 60.0        # relógio encurtado só para a gravação
const FALL_AT := 78.0                            # s depois do começo: já na ponte, depois do retorno do relógio
const EXPIRY_WAIT := 66.0                        # s parado na sala de prova: o relógio zera perto de 64 s
const BRIDGE_STEP := Vector3(0.0, 0.0, 18.0)     # na ponte, a 7 m da entrada, para a queda ser visível
const RUN_SECONDS := 95.0                        # tempo total da gravação
const MARK := "story_choice:contou_iara"

var _cena: CenaTeste


func server_ready(cena: CenaTeste) -> void:
	cena._server.session.player_joined.connect(_on_solo_joined.bind(cena), CONNECT_ONE_SHOT)


func _on_solo_joined(pid: String, cena: CenaTeste) -> void:
	CenaCenario.complete_m03(cena, pid)
	cena._server.session.interactions.complete("start_expedition", pid)
	var temple: TempleSystem = cena._chapter["temple"]
	temple.set_campaign_clock(CAMPAIGN_CLOCK_TEST_SECONDS)


func build(cena: CenaTeste) -> void:
	_cena = cena
	cena.get_tree().create_timer(FALL_AT).timeout.connect(_fall)
	cena.run_script(_steps())


func _steps() -> Array:
	return [
		{"log": "ato I: a expedição já começou; o personagem entra no templo"},
		{"walk": PROOF_STAND},
		{"press": "interact"},
		{"wait": SETTLE},
		{"log": "templo: a marca de história vai ao servidor (escolha da Iara)"},
		{"press": MARK},
		{"wait": SETTLE},
		{"log": "templo: sai pela porta de volta; o relógio do eclipse começa"},
		{"walk": TEMPLE_OUT_STAND},
		{"press": "interact"},
		{"log": "sala de prova: o relógio corre; ele zera perto de 64 s e leva ao começo da ponte"},
		{"wait": EXPIRY_WAIT},
		{"log": "ponte: depois do retorno, anda para a frente; a queda vem a seguir"},
		{"walk": BRIDGE_STEP},
		{"wait": RUN_SECONDS - FALL_AT},
	]


## Queda sem chance de volta: o CombatWorld emite a derrota, e a campanha recomeça a sala.
func _fall() -> void:
	if _cena == null or not _cena._chapter.has("cervo"):
		return
	var cervo: CervoSystem = _cena._chapter["cervo"]
	cervo.world.emit("defeat", {"reason": "queda", "retries_used": 0})
