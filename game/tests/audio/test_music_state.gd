extends TestCase
## Troca de intensidade só na virada de compasso; troca de ambiente imediata.

const BPM := 92.0


func _bar() -> float:
	return AudioMath.bar_seconds(BPM)


func test_intensidade_pedida_no_meio_do_compasso_espera_a_virada() -> void:
	var s := MusicState.new()
	s.request("port", "explore")
	s.update(0.5, BPM)
	check_eq(s.request("port", "combat"), "queued", "pedido entra na fila")
	check(not s.update(1.5, BPM), "ainda no mesmo compasso")
	check_eq(s.intensity, "explore", "continua exploração")
	check(s.update(_bar() + 0.05, BPM), "virou o compasso")
	check_eq(s.intensity, "combat", "agora combate")
	check_eq(s.pending_intensity, "", "fila esvaziada")


func test_pedidos_seguidos_valem_o_ultimo() -> void:
	var s := MusicState.new()
	s.request("temple", "explore")
	s.update(0.2, 84.0)
	s.request("temple", "alert")
	s.request("temple", "combat")
	s.update(AudioMath.bar_seconds(84.0) + 0.01, 84.0)
	check_eq(s.intensity, "combat", "só o último pedido vale")


func test_voltar_ao_estado_atual_cancela_a_fila() -> void:
	var s := MusicState.new()
	s.request("port", "explore")
	s.update(0.2, BPM)
	s.request("port", "alert")
	check_eq(s.request("port", "explore"), "none", "pedir o atual cancela")
	check(not s.update(_bar() + 0.01, BPM), "nada a trocar")
	check_eq(s.intensity, "explore", "segue exploração")


func test_virada_do_loop_conta_como_compasso() -> void:
	var s := MusicState.new()
	s.request("boss", "explore")
	var bar := AudioMath.bar_seconds(140.0)
	s.update(bar * 15.5, 140.0)
	s.request("boss", "combat")
	check(s.update(0.05, 140.0), "15 -> 0 (volta do loop) é virada")
	check_eq(s.intensity, "combat", "trocou na volta do loop")


func test_troca_de_ambiente_e_imediata() -> void:
	var s := MusicState.new()
	s.request("port", "alert")
	check_eq(s.request("temple", "explore"), "area_changed", "ambiente novo")
	check_eq(s.area, "temple", "ambiente")
	check_eq(s.intensity, "explore", "intensidade vem junto")
	check_eq(s.pending_intensity, "", "sem fila")


func test_valores_invalidos_sao_ignorados() -> void:
	var s := MusicState.new()
	s.request("port", "explore")
	check_eq(s.request("deserto", "explore"), "invalid", "ambiente desconhecido")
	check_eq(s.request("port", "panico"), "invalid", "intensidade desconhecida")
	check_eq(s.area, "port", "estado preservado")


func test_sino_forca_exploracao_sem_percussao() -> void:
	var s := MusicState.new()
	s.request("boss", "combat")
	check_eq(s.effective_intensity(), "combat", "antes do sino")
	s.update(0.1, 140.0)
	s.set_bell(true)
	check_eq(s.effective_intensity(), "explore", "sino: só a camada sem percussão")
	s.request("boss", "alert")
	s.update(AudioMath.bar_seconds(140.0) + 0.01, 140.0)
	check_eq(s.effective_intensity(), "explore", "pedidos não tiram do sino")
	s.set_bell(false)
	check_eq(s.effective_intensity(), "alert", "ao fim do sino volta o estado pedido")
