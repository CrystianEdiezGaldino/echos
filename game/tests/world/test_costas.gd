extends TestCase
const Guia = preload("res://client/player/guia_passagens.gd")

func test_guia_respeita_dialogos_e_mudanca_de_sala() -> void:
	var guia := Guia.new()
	tree.root.add_child(guia)
	var ev := InputEventKey.new()
	ev.keycode = KEY_G
	ev.pressed = true
	guia._unhandled_input(ev)
	check_eq(guia.indice,0)
	guia.conversa = true
	guia._unhandled_input(ev)
	check_eq(guia.indice,0)
	guia.conversa = false
	for i in Guia.ROTAS[GameConst.PROOF_ROOM_ID].size():
		guia._unhandled_input(ev)
	check_eq(guia.indice,-1)
	guia._unhandled_input(ev)
	guia._trocar(GameConst.CERVO_ROOM_ID)
	check_eq(guia.indice,-1)
	guia.free()

func test_guia_entra_pelo_centro_da_ponte() -> void:
	var fim := GameConst.CERVO_DOOR_OUT
	for x in [-7,7]:
		var via := Guia.trecho(GameConst.CERVO_ROOM_ID,Vector3(x,0,17),fim)
		check(via.z>=GameConst.CERVO_BRIDGE_FAR_Z and via.x==0,"passa pela cabeceira")
		check_eq(Guia.trecho(GameConst.CERVO_ROOM_ID,via,fim),fim)

func test_luz_do_templo_segue_estado_do_altar() -> void:
	var costa := preload("res://world/ilhas/costas.gd").new()
	tree.root.add_child(costa)
	costa.templo()
	var id: String = GameConst.TEMPLE_ALTAR_IDS[0]
	var inicial: float = costa.luzes[id].light_energy
	costa._acender(id,true)
	check(costa.luzes[id].light_energy>inicial,"luz de altar ativo")
	check_eq(costa.luzes[GameConst.TEMPLE_ALTAR_IDS[1]].light_energy,inicial)
	costa._acender(id,false)
	check_eq(costa.luzes[id].light_energy,inicial)
	costa.free()
