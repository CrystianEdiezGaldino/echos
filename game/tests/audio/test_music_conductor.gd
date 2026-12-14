extends TestCase
## Condutor com players reais (driver de áudio mudo no headless): camadas alinhadas e troca quantizada.

var conductor: MusicConductor


func before_each() -> void:
	AudioBuses.ensure_buses()
	conductor = MusicConductor.new()
	tree.root.add_child(conductor)


func after_each() -> void:
	conductor.free()


func _layer_db(layer: String) -> float:
	return (conductor._players[layer] as AudioStreamPlayer).volume_db


func test_tres_camadas_comecam_juntas_e_so_a_pedida_soa() -> void:
	conductor.request("port", "explore")
	check_eq(conductor._players.size(), 3, "três camadas")
	conductor._process(0.016)
	check(_layer_db("explore") > -20.0, "exploração audível")
	check_eq(_layer_db("combat"), AudioMath.SILENCE_DB, "combate em silêncio")


func test_pedido_de_combate_nao_muda_a_camada_no_mesmo_compasso() -> void:
	conductor.request("port", "explore")
	conductor._process(0.016)
	conductor.request("port", "combat")
	for i in 5:
		conductor._process(0.016)
	check_eq(conductor.state.intensity, "explore", "aguarda a virada")
	check_eq(conductor.state.pending_intensity, "combat", "na fila")


func test_sino_apaga_camadas_com_percussao() -> void:
	conductor.request("boss", "combat")
	conductor._process(0.016)
	check(_layer_db("combat") > -20.0, "combate soa")
	conductor.set_bell(true)
	for i in 40:
		conductor._process(0.016)
	check_eq(_layer_db("combat"), AudioMath.SILENCE_DB, "sem percussão no sino")
	check(_layer_db("explore") > -20.0, "camada sem percussão sustenta")


func test_troca_de_ambiente_aposenta_as_camadas_antigas() -> void:
	conductor.request("port", "explore")
	conductor.request("temple", "explore")
	check_eq(conductor._fading.size(), 1, "ambiente antigo em fade")
	for i in 120:
		conductor._process(0.016)
	check_eq(conductor._fading.size(), 0, "fade terminou")
