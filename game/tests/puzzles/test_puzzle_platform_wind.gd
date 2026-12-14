extends TestCase
## Plataforma de eco (corpo sólido só com gatilho ocupado) e corrente de vento (relógio e empurrão).

const TRIGGER := Vector3(-4, 0, 0)
const BODY := Vector3(0, 0, 0)


func _echo(pos: Vector3) -> Array:
	return [{"id": "eco", "position": pos, "authorized": true}]


func test_tabua_so_existe_enquanto_o_gatilho_esta_ocupado() -> void:
	var p := PuzzleEchoPlatform.new("ponte/tabuas", TRIGGER, BODY, Vector2(10, 2))
	check(not p.can_stand(Vector3(0, 0, 0)), "sem ninguém no gatilho, sem tábua")
	var ev := p.step({}, _echo(TRIGGER))
	check(p.solid, "eco no gatilho: sólida")
	check_eq(ev.size(), 1, "um evento de mudança")
	check(p.can_stand(Vector3(3, 0, 0.5)), "pessoa pode pisar na tábua")
	p.step({}, [])
	check(not p.solid, "eco saiu: a tábua some")
	check(not p.can_stand(Vector3(3, 0, 0.5)), "não dá mais para pisar")


func test_regra_echo_nao_aceita_pessoa_no_gatilho() -> void:
	var p := PuzzleEchoPlatform.new("viga", TRIGGER, BODY, Vector2(6, 2), PuzzleRules.SOURCE_ECHO)
	p.step({"jogador": TRIGGER}, [])
	check(not p.solid, "a viga precisa do eco, não da pessoa")
	p.step({}, _echo(TRIGGER))
	check(p.solid, "com o eco, a viga fica de pé")


func test_plataforma_sem_mudanca_nao_emite() -> void:
	var p := PuzzleEchoPlatform.new("ponte/tabuas", TRIGGER, BODY, Vector2(10, 2))
	p.step({"jogador": TRIGGER}, [])
	check(p.step({"jogador": TRIGGER}, []).is_empty(), "sem mudança, sem eventos")


func test_vento_sopra_e_pausa_em_ciclo_fixo() -> void:
	var w := PuzzleWindCurrent.new("arco/vento", Vector3.ZERO, Vector2(6, 6), Vector3.RIGHT, 3.0, 2.0, 2.0)
	var first := w.step(0.1)
	check(w.blowing, "começa soprando")
	check_eq(first.size(), 1, "evento inicial de vento")
	var changes := 0
	for i in int(round(2.0 / 0.1)) + 2:
		changes += w.step(0.1).size()
	check(not w.blowing, "depois de 2 s, pausa")
	check_eq(changes, 1, "uma mudança para a pausa")
	check_near(w.cycle_seconds(), 4.0, 0.0001, "ciclo de 4 s")


func test_vento_empurra_so_dentro_da_faixa_e_so_quando_sopra() -> void:
	var w := PuzzleWindCurrent.new("arco/vento", Vector3.ZERO, Vector2(6, 6), Vector3.RIGHT, 3.0, 2.0, 2.0)
	w.step(0.0)
	var moved := w.carry({"dentro": Vector3(0, 0, 0), "fora": Vector3(9, 0, 0)}, 0.5)
	check(moved.has("dentro") and not moved.has("fora"), "só quem está na faixa")
	check_near(moved["dentro"].x, 1.5, 0.0001, "3 m/s durante 0,5 s")
	w.step(2.0)
	check(w.carry({"dentro": Vector3(0, 0, 0)}, 0.5).is_empty(), "na pausa não empurra")


func test_vento_nao_depende_de_aleatoriedade() -> void:
	var a := PuzzleWindCurrent.new("v", Vector3.ZERO, Vector2(6, 6), Vector3.RIGHT)
	var b := PuzzleWindCurrent.new("v", Vector3.ZERO, Vector2(6, 6), Vector3.RIGHT)
	for i in 300:
		a.step(GameConst.SIM_DT)
		b.step(GameConst.SIM_DT)
	check_eq(a.blowing, b.blowing, "mesma linha do tempo")
