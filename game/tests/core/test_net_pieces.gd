extends TestCase
## Peças de rede sem sockets: atraso e perda artificiais, interpolação dos aliados.


func test_lag_delays_delivery_until_due() -> void:
	var impairment := NetImpairment.new(5)
	impairment.configure(100.0, 0.0)
	impairment.submit(PackedByteArray([1]), true, 0.0)
	check_eq(impairment.take_due(0.05).size(), 0, "ainda no atraso")
	check_eq(impairment.take_due(0.11).size(), 1, "entregue após 100 ms")


func test_loss_drops_only_unreliable_packets() -> void:
	var impairment := NetImpairment.new(5)
	impairment.configure(0.0, 1.0)
	impairment.submit(PackedByteArray([1]), false, 0.0)
	impairment.submit(PackedByteArray([2]), true, 0.0)
	check_eq(impairment.take_due(0.0).size(), 1, "só o confiável sobrevive à perda total")


func test_interpolation_blends_between_samples() -> void:
	var interp := RemoteInterpolator.new()
	interp.push("p2", 1.0, Vector3(0.0, 0.0, 0.0), 0.0)
	interp.push("p2", 2.0, Vector3(10.0, 0.0, 0.0), 0.0)
	var pose := interp.sample("p2", 1.5)
	check_near((pose["pos"] as Vector3).x, 5.0, 0.0001, "meio caminho")


func test_interpolation_holds_last_sample_without_extrapolating() -> void:
	var interp := RemoteInterpolator.new()
	interp.push("p2", 1.0, Vector3(0.0, 0.0, 0.0), 0.0)
	interp.push("p2", 2.0, Vector3(10.0, 0.0, 0.0), 0.0)
	var pose := interp.sample("p2", 3.0)
	check_near((pose["pos"] as Vector3).x, 10.0, 0.0001, "prende na última amostra")


func test_render_clock_trails_latest_by_interp_delay() -> void:
	var interp := RemoteInterpolator.new()
	check_near(interp.render_clock_for(5.0), 5.0 - GameConst.INTERP_DELAY, 0.0001, "atraso de interpolação")
