extends TestCase
## Regra de ritmo do 14-Roteiro ("Ritmo"): nenhuma cena sem controle passa de 60 s, exceto prólogo e epílogo.
## Mede o tempo de cada tópico de narração de anil.json (letra + leitura + fades de entrada e saída) e o cartão de
## capítulo, com os mesmos números que o cliente usa (NarrationTiming e NarrationPlayer).

const LIMITE_SEGUNDOS := 60.0
const EXCECOES: Array[String] = ["prologo", "epilogo"]   # prólogo e epílogo podem passar de 60 s


## Tempo de um tópico na tela: cada fala escreve, fica o tempo de leitura e some.
static func duracao_topico(topico: Dictionary) -> float:
	var total := 0.0
	for fala in topico.get("lines", []):
		var texto := String((fala as Dictionary).get("text", ""))
		total += NarrationTiming.LEGEND_FADE_SECONDS * 2.0
		total += texto.length() / NarrationTiming.LEGEND_CHARS_PER_SECOND
		total += NarrationPlayer.READ_BASE_SECONDS + NarrationPlayer.READ_SECONDS_PER_CHAR * texto.length()
	return total


func test_narracoes_cabem_em_60_segundos() -> void:
	var dados := DialogueLibrary.load_npc(NarrationPlayer.NPC_ID)
	var topicos: Array = dados.get("topics", [])
	check(not topicos.is_empty(), "anil.json tem tópicos")
	var medidos := 0
	for t in topicos:
		var topico := t as Dictionary
		var id := String(topico.get("id", ""))
		if EXCECOES.has(id) or id.begins_with("epilogo"):
			continue
		check(not (topico.get("lines", []) as Array).is_empty(), "%s tem falas" % id)
		var segundos := duracao_topico(topico)
		check(segundos <= LIMITE_SEGUNDOS, "%s dura %.1f s (limite %d s)" % [id, segundos, int(LIMITE_SEGUNDOS)])
		medidos += 1
	check(medidos > 0, "mediu ao menos um tópico")


func test_cartao_de_capitulo_cabe_em_60_segundos() -> void:
	var cartao := NarrationTiming.CARD_FADE_SECONDS * 2.0 + NarrationTiming.CARD_HOLD_SECONDS
	check(cartao <= LIMITE_SEGUNDOS, "cartão dura %.1f s" % cartao)


func test_conta_de_duracao() -> void:
	var topico := {"lines": [{"text": "abc"}]}
	var esperado := NarrationTiming.LEGEND_FADE_SECONDS * 2.0 + 3.0 / NarrationTiming.LEGEND_CHARS_PER_SECOND \
		+ NarrationPlayer.READ_BASE_SECONDS + NarrationPlayer.READ_SECONDS_PER_CHAR * 3.0
	check_near(duracao_topico(topico), esperado, 0.0001, "letra + leitura + fades")
