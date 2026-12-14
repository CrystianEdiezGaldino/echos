extends TestCase
## Os stats do jogador chegam ao cliente pela confirmação do servidor: nome (display_name da conexão)
## e retrato (ordem de entrada no grupo, ids de art/ui/retratos). Rede real, dois clientes.

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 10.0


func test_clients_receive_name_and_portrait_by_join_order() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 95, ProgTestUtil.make_service(ProgTestUtil.new_dir())), OK, "servidor de teste abre")
	var ari := rig.add_client("Ari")
	var bia := rig.add_client("Bia")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "duas pessoas entram na partida")
	var ready := func(_step: int) -> bool:
		return str(ari.last_ack.get("name", "")) != "" and str(bia.last_ack.get("name", "")) != ""
	await rig.run(TIMEOUT_SECONDS, ready)
	check_eq(str(ari.last_ack.get("name", "")), "Ari", "cliente da primeira entrada recebe o nome")
	check_eq(str(ari.last_ack.get("portrait", "")), "aria", "primeira entrada recebe o retrato aria")
	check_eq(str(bia.last_ack.get("name", "")), "Bia", "cliente da segunda entrada recebe o nome")
	check_eq(str(bia.last_ack.get("portrait", "")), "bram", "segunda entrada recebe o retrato bram")
	rig.close()
