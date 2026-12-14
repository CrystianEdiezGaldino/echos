extends TestCase
## Cálculo de compasso por BPM e mapeamento de volume (0..1) para dB.


func test_bar_seconds_por_bpm() -> void:
	check_near(AudioMath.bar_seconds(92.0), 240.0 / 92.0, 0.0001, "porto 92 BPM")
	check_near(AudioMath.bar_seconds(84.0), 240.0 / 84.0, 0.0001, "templo 84 BPM")
	check_near(AudioMath.bar_seconds(140.0), 240.0 / 140.0, 0.0001, "chefe 140 BPM")


func test_loop_de_16_compassos_bate_com_o_arquivo_exportado() -> void:
	check_near(16.0 * AudioMath.bar_seconds(92.0), 41.7391, 0.001, "porto")
	check_near(16.0 * AudioMath.bar_seconds(140.0), 27.4286, 0.001, "chefe")


func test_proximo_limite_no_meio_do_compasso() -> void:
	var bar := AudioMath.bar_seconds(92.0)
	check_near(AudioMath.seconds_to_next_bar(1.0, 92.0), bar - 1.0, 0.0001, "meio do 1º compasso")
	check_near(AudioMath.next_bar_time(1.0, 92.0), bar, 0.0001, "instante do limite")


func test_proximo_limite_em_compasso_posterior() -> void:
	var bar := AudioMath.bar_seconds(140.0)
	var pos := bar * 5.0 + 0.3
	check_near(AudioMath.next_bar_time(pos, 140.0), bar * 6.0, 0.0001, "limite do 6º")


func test_exatamente_no_limite_retorna_zero() -> void:
	var bar := AudioMath.bar_seconds(84.0)
	check_near(AudioMath.seconds_to_next_bar(bar * 3.0, 84.0), 0.0, 0.0001, "em cima do limite")
	check_near(AudioMath.seconds_to_next_bar(0.0, 84.0), 0.0, 0.0001, "início do loop")


func test_indice_do_compasso() -> void:
	var bar := AudioMath.bar_seconds(92.0)
	check_eq(AudioMath.bar_index(0.1, 92.0), 0, "compasso 0")
	check_eq(AudioMath.bar_index(bar * 2.5, 92.0), 2, "compasso 2")
	check_eq(AudioMath.bar_index(bar * 15.99, 92.0), 15, "compasso 15")


func test_bpm_invalido_nao_trava() -> void:
	check_eq(AudioMath.bar_seconds(0.0), 0.0, "bpm 0")
	check_eq(AudioMath.seconds_to_next_bar(3.0, 0.0), 0.0, "bpm 0 sem limite")


func test_volume_para_db() -> void:
	check_near(AudioMath.volume_to_db(1.0), 0.0, 0.001, "100%")
	check_near(AudioMath.volume_to_db(0.5), -6.0206, 0.001, "50%")
	check_near(AudioMath.volume_to_db(0.8), -1.9382, 0.001, "80%")
	check_eq(AudioMath.volume_to_db(0.0), AudioMath.SILENCE_DB, "0% silencia")
	check_eq(AudioMath.volume_to_db(-1.0), AudioMath.SILENCE_DB, "negativo silencia")
	check_near(AudioMath.volume_to_db(3.0), 0.0, 0.001, "acima de 100% é limitado")
