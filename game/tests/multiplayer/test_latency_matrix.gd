extends TestCase
## Matriz de atraso e perda (Rede): T02 com dois clientes reais e servidor local, sob 50/100/180 ms
## (por sentido do cliente: ida e volta ≈ 2×) e com 0% e 2% de perda nos pacotes não confiáveis.
## Duas variantes de envio de comandos:
##   "atual"        : RoomClient do jogo (PlayerPrediction.window(), até COMMAND_BATCH_MAX pendentes);
##   "janela_larga" : envia todos os pendentes até COMMAND_BATCH_MAX (a correção proposta).
## Instrumentação: envio do V (cliente) -> recebimento do V no servidor -> confirmação no cliente.
## Imprime linhas MATRIZ (o relatório em Producao/Qualidade/Rede sai delas).

const LAGS_MS := [50.0, 100.0, 180.0]
const LOSSES := [0.0, 0.02]
const PLATE := Vector3(-6.0, 0.0, 0.0)
const RUN_TO := Vector3(6.5, 0.0, 0.0)
const GATE_X := 6.0
const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 40.0
const SETTLE_SECONDS := 5.0
const DUPLICATE_KINDS := ["echo_spawned", "gate_state_changed", "plate_contact_changed"]
const STEP := GameConst.SIM_DT
const VARIANT_CURRENT := "atual"
const VARIANT_WIDE := "janela_larga"
## Desde que PlayerPrediction.window() passou a usar COMMAND_BATCH_MAX, as duas variantes
## devem convergir em todos os cenários (a "atual" é o cliente real do jogo).


## Cliente de teste com a correção proposta: envia todos os pendentes (oldest-first) até COMMAND_BATCH_MAX.
class WideWindowClient extends RoomClient:
	func step_once() -> void:
		var intent: String = _intents.pop_front() if not _intents.is_empty() else ""
		prediction.make_command(dir, Vector3.ZERO, intent)
		var pending: Array = prediction._pending.slice(0, GameConst.COMMAND_BATCH_MAX)
		net.send_commands(pending)


## Intervalo real entre passos da simulação e instante em que o V do dono chega ao servidor.
class ServerProbe extends RefCounted:
	var watch_id := ""
	var intervals_ms: Array[float] = []
	var intent_usec := -1
	var _last := -1

	func step(_dt: float, ctx: Dictionary) -> void:
		var now := Time.get_ticks_usec()
		if _last >= 0:
			intervals_ms.append(float(now - _last) / 1000.0)
		_last = now
		if intent_usec >= 0 or watch_id == "":
			return
		for item in ctx["intents"]:
			if str(item.get("intent", "")) == "echo" and str(item.get("player_id", "")) == watch_id:
				intent_usec = now


func test_t02_converges_across_latency_and_loss_matrix() -> void:
	var seed_value := 60
	for lag in LAGS_MS:
		for loss in LOSSES:
			seed_value += 1
			await _run_scenario(VARIANT_WIDE, float(lag), float(loss), seed_value)
	for loss in LOSSES:
		seed_value += 1
		await _run_scenario(VARIANT_CURRENT, 180.0, float(loss), seed_value)


func _run_scenario(variant: String, lag_ms: float, loss: float, seed_value: int) -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value), OK, "servidor de teste abre")
	var probe := ServerProbe.new()
	rig.server.session.register_system(probe)
	var ari := _add_client(rig, variant, "Ari")
	var bia := _add_client(rig, variant, "Bia")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada antes da impedância")
	probe.watch_id = ari.player_id()
	ari.net.configure_impairment(lag_ms, loss)
	bia.net.configure_impairment(lag_ms, loss)

	var s := {"phase": 0, "time": 0.0, "v_sent_usec": -1, "v_seen_usec": -1}
	var drive := func(_step: int) -> bool:
		match s["phase"]:
			0:
				if ari.steer_to(PLATE):
					s["phase"] = 1
			1:
				s["time"] += STEP
				if s["time"] >= GameConst.DEMO_HOLD_SECONDS:
					s["v_sent_usec"] = Time.get_ticks_usec()
					ari.queue_intent("echo")
					s["phase"] = 2
			2:
				if ari.count("echo_result", "confirmed") >= 1:
					s["v_seen_usec"] = Time.get_ticks_usec()
					s["phase"] = 3
			3:
				if ari.steer_to(RUN_TO):
					s["phase"] = 4
					s["time"] = 0.0
			4:
				s["time"] += STEP
				if s["time"] >= SETTLE_SECONDS:
					return true
		return false
	var elapsed := await rig.run(TIMEOUT_SECONDS, drive)

	var converged := _converged(rig, ari, bia)
	var duplicates := _duplicates(ari) + _duplicates(bia)
	var up_ms := _ms_between(int(s["v_sent_usec"]), probe.intent_usec)
	var total_ms := _ms_between(int(s["v_sent_usec"]), int(s["v_seen_usec"]))
	var down_ms := total_ms - up_ms if up_ms >= 0 and total_ms >= 0 else -1.0
	print("MATRIZ variante=%s lag=%d ms perda=%.0f%% convergiu=%s v_ida_ms=%.0f v_volta_ms=%.0f v_total_ms=%.0f passo_p95_ms=%.2f passos=%d duplicados=%d tempo_partida_s=%.1f" % [
		variant, int(lag_ms), loss * 100.0, str(converged), up_ms, down_ms, total_ms,
		_percentile(probe.intervals_ms, 0.95), probe.intervals_ms.size(), duplicates, elapsed])
	check(converged, "%s, lag %d ms, perda %.0f%%: ambos convergem" % [variant, int(lag_ms), loss * 100.0])
	check_eq(duplicates, 0, "%s, lag %d ms, perda %.0f%%: nenhum evento repetido" % [variant, int(lag_ms), loss * 100.0])
	rig.close()


func _add_client(rig: RoomRig, variant: String, display_name: String) -> RoomClient:
	var client: RoomClient = WideWindowClient.new() if variant == VARIANT_WIDE else RoomClient.new()
	client.net.connect_to("127.0.0.1", rig.server.bound_port, display_name)
	rig.clients.append(client)
	return client


func _ms_between(from_usec: int, to_usec: int) -> float:
	if from_usec < 0 or to_usec < 0:
		return -1.0
	return float(to_usec - from_usec) / 1000.0


func _converged(rig: RoomRig, ari: RoomClient, bia: RoomClient) -> bool:
	if not rig.system.gate_locked():
		return false
	if rig.server.session.players[ari.player_id()].sim.position.x < GATE_X:
		return false
	for client in [ari, bia]:
		var gate: Dictionary = client.last("gate_state_changed")
		if not bool(gate.get("open", false)) or not bool(gate.get("locked", false)):
			return false
		if client.count("echo_spawned") != 1:
			return false
	return ari.count("echo_result", "confirmed") == 1


## Repetição consecutiva: o mesmo evento com o mesmo dado logo após o anterior do mesmo tipo.
## Mudanças de estado legítimas (placa sai, volta, sai) não contam.
func _duplicates(client: RoomClient) -> int:
	return _duplicate_kinds(client).size()


func _duplicate_kinds(client: RoomClient) -> Array[String]:
	var last_by_kind := {}
	var repeats: Array[String] = []
	for e in client.events:
		var kind: String = e["kind"]
		if not DUPLICATE_KINDS.has(kind):
			continue
		var payload := var_to_str(e["data"])
		if last_by_kind.get(kind, "") == payload:
			repeats.append("%s:%s" % [kind, payload])
		last_by_kind[kind] = payload
	return repeats


func _percentile(values: Array[float], fraction: float) -> float:
	if values.is_empty():
		return -1.0
	var sorted := values.duplicate()
	sorted.sort()
	var index := clampi(int(ceil(fraction * sorted.size())) - 1, 0, sorted.size() - 1)
	return sorted[index]
