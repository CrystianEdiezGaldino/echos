extends TestCase
## Fala de Nilo na ponte quebrada (14-Roteiro, capítulo 3): legenda curta com o problema, nunca a solução, uma vez
## por jogador, só no fluxo do Ato I.

const CONNECT_SECONDS := 5.0
const SETTLE_SECONDS := 0.4
const BRIDGE_SPOT := Vector3(0.0, 0.0, 22.0)
const PALAVRAS_DE_SOLUCAO: Array[String] = ["eco", "grave", "gravar", " V "]


func after_each() -> void:
	StoryCues.linked = false


func test_fala_vem_do_dado_e_so_diz_o_problema() -> void:
	var line := PonteNilo.payload()
	check(not line.is_empty(), "tópico ponte_quebrada existe em nilo.json")
	var texto := String(line.get("text", "")).to_lower()
	check(texto.contains("ponte"), "fala da ponte")
	for palavra in PALAVRAS_DE_SOLUCAO:
		check(not texto.contains(palavra.to_lower()), "não entrega a solução (%s)" % palavra.strip_edges())
	check(float(line.get("duration", 0.0)) > 0.0, "legenda com duração")
	check(line.get("direction") is Vector3, "direção como Vector3 para a rede")


func test_uma_vez_por_jogador() -> void:
	var nilo := PonteNilo.new()
	check(not nilo.take_for("p1").is_empty(), "primeira vez fala")
	check(nilo.take_for("p1").is_empty(), "segunda vez não repete")
	check(not nilo.take_for("p2").is_empty(), "outro jogador ouve também")


func test_entrar_na_ponte_no_ato_i_manda_a_legenda_uma_vez() -> void:
	StoryCues.linked = true
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 311, null), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var pid := ari.player_id()
	var session := rig.server.session
	session.move_player_to_room(pid, GameConst.CERVO_ROOM_ID, BRIDGE_SPOT)
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count(PonteNilo.EVENT), 1, "legenda de Nilo ao entrar na ponte")
	session.move_player_to_room(pid, GameConst.PROOF_ROOM_ID, Vector3.ZERO)
	await rig.pump_for(SETTLE_SECONDS)
	session.move_player_to_room(pid, GameConst.CERVO_ROOM_ID, BRIDGE_SPOT)
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count(PonteNilo.EVENT), 1, "não repete ao voltar")
	rig.close()


func test_fora_do_ato_i_nao_fala() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 312, null), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	rig.server.session.move_player_to_room(ari.player_id(), GameConst.CERVO_ROOM_ID, BRIDGE_SPOT)
	await rig.pump_for(SETTLE_SECONDS)
	check_eq(ari.count(PonteNilo.EVENT), 0, "sem legenda em cenário de teste")
	rig.close()
