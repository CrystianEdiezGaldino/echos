extends TestCase
const D = preload("res://shared/enseada.gd")
const Guia = preload("res://client/player/guia_passagens.gd")
const Sistema = preload("res://server/integration/enseada_system.gd")

func test_guia_evita_as_duas_lagoas() -> void:
	for origem in [Vector3(63,0,6),Vector3(99,0,-8),Vector3(59,0,2)]:
		for fim in [D.VOLTA,D.TORRE]:
			var rota := Guia.desvio(origem,fim)
			check(rota.size()>=2,"rota encontrada")
			for i in range(1,rota.size()):
				for lago in D.barreiras():
					var b := lago.grow(.35)
					var volume := AABB(Vector3(b.position.x,-1,b.position.y),Vector3(b.size.x,2,b.size.y))
					check(volume.intersects_segment(rota[i-1],rota[i])==null,"desvia da margem")

func test_enseada_bounds_e_retorno() -> void:
	var jogador := LocalPlayer.new()
	jogador._on_room_changed(D.ID)
	check_eq(jogador.prediction.sim.bounds,D.AREA)
	check_eq(jogador.prediction.sim.obstacles,D.barreiras())
	jogador._on_room_changed(GameConst.PROOF_ROOM_ID)
	check(jogador.prediction.sim.obstacles.is_empty(),"sem lagoas no porto")
	jogador.free()

func test_barco_e_vestigios_estao_no_alcance_do_e() -> void:
	var rede := NetSession.new()
	var sistema := Sistema.new(rede)
	check_eq(rede.interactions.best_for(GameConst.PROOF_ROOM_ID,D.EMBARQUE).get("id"),"barco_farol")
	for i in D.LOCAIS.size():
		check_eq(rede.interactions.best_for(D.ID,D.LOCAIS[i]).get("id"),"vestigio_%d"%i)
	check_eq(rede.interactions.best_for(D.ID,D.VOLTA).get("id"),"barco_porto")
	check_eq(sistema.estado,0)

func test_retorno_e_pistas_repetidas_na_mesma_sessao() -> void:
	var rede := NetSession.new()
	var sistema := Sistema.new(rede)
	var pid: String = rede.hello(GameConst.PROTOCOL_VERSION,"Ari")["player_id"]
	rede.interactions.complete("barco_farol",pid)
	check_eq(rede.players[pid].room_id,D.ID)
	rede.interactions.complete("vestigio_1",pid)
	rede.interactions.complete("vestigio_1",pid)
	rede.interactions.complete("lente_farol",pid)
	check_eq(sistema.estado,2,"duplicata não libera a torre")
	rede.interactions.complete("barco_porto",pid)
	check_eq(rede.players[pid].room_id,GameConst.PROOF_ROOM_ID)
	rede.interactions.complete("barco_farol",pid)
	check_eq(sistema.estado,2,"preserva a descoberta")
	rede.interactions.complete("vestigio_0",pid)
	rede.interactions.complete("vestigio_2",pid)
	check_eq(sistema.estado,D.COMPLETO)
	rede.interactions.complete("lente_farol",pid)
	check_eq(sistema.estado,D.COMPLETO|D.ACESO)

func test_retomada_sincroniza_a_enseada_e_o_farolete() -> void:
	var rede := NetSession.new()
	var sistema := Sistema.new(rede)
	var pid: String = rede.hello(GameConst.PROTOCOL_VERSION,"Ari")["player_id"]
	rede.interactions.complete("barco_farol",pid)
	rede.interactions.complete("vestigio_0",pid)
	var token := rede.resume_token_of(pid)
	rede.drain_outbox()
	var volta := rede.hello(GameConst.PROTOCOL_VERSION,"Ari",{"player_id":pid,"token":token})
	check_eq(volta["welcome"]["room_id"],D.ID)
	var valor := -1
	for evento in rede.drain_outbox():
		if evento["kind"]=="farol_estado" and evento["to"]==pid:
			valor = evento["data"]["valor"]
	check_eq(valor,sistema.estado)
	check_eq(valor,1)

func test_cervo_agua_e_luz_montam_uma_vez() -> void:
	var arena := CervoPresenter.new()
	tree.root.add_child(arena)
	arena.montar_mare()
	var quantidade := arena.get_child_count()
	arena.montar_mare()
	check_eq(arena.get_child_count(),quantidade)
	var agua := arena.get_node("AguaDaArena") as CervoAguaRasa
	EventBus.boss_state_changed.emit(AiCervoDaMare.BOSS_ID,"Cervo",30,50,2)
	agua.avancar(2)
	check_eq(agua.nivel(),1.0)
	EventBus.boss_state_changed.emit(AiCervoDaMare.BOSS_ID,"Cervo",10,50,3)
	agua.avancar(2)
	check_eq(agua.nivel(),0.0)
	arena.free()
