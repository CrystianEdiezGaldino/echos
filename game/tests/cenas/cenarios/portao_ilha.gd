extends CenaCenario
## Cenário "portao_ilha": o portão da saída do porto fecha a passagem de um corredor de duas paredes. O servidor
## usa a sala própria "portao_ilha_room" (mesmos limites da sala de prova, para a previsão do cliente bater). A
## folha é uma barreira no servidor: o personagem anda até o alvo do outro lado e fica empurrando a folha fechada.
## Depois de TEMPO_ATE_SINAL, o sinal island_completed("porto") chega: a folha afunda (visual), a barreira sai
## do servidor e da previsão, e o personagem atravessa.
## Ponte cenário -> servidor: quem tira a barreira aqui é o próprio cenário (só na cena de teste). Em produção,
## a frente de missões fala com o servidor direto.
## Linhas [portao] no log mostram o estado (fechado, sinal, aberto) para a verificação headless e a gravação.

const PORTAO_CENA := "res://world/ilhas/blocagem/portao_ilha.tscn"
const MECANICA := "res://world/ilhas/blocagem/portao_ilha.gd"
const SALA := "portao_ilha_room"
const ILHA := GameConst.ISLAND_PORTO
const POSICAO_PORTAO := Vector3(-3.0, 0.0, 0.0)     # linha do portão, no corredor
const SPAWN := Vector3(0.0, 0.0, 0.0)               # início do personagem, do lado leste do portão
const ALVO_DEPOIS := Vector3(-7.0, 0.0, 0.0)        # do outro lado do portão
const TEMPO_ATE_SINAL := 3.0                        # s: o personagem já está empurrando a folha
const TEMPO_DE_ABERTURA := 2.0                      # s: a animação dura 1,8 s
const TEMPO_FINAL := 2.0                            # s de folga depois de atravessar
const ESPESSURA := 0.4                              # m, espessura das paredes (x)
const METADE_FOLHA := 1.3                           # m, meia largura da folha (z)
const METADE_CORREDOR := 8.0                        # m, meia profundidade da sala (z)
const ALTURA_PAREDE := 2.4
const LOG := "[portao]"


func server_ready(cena: CenaTeste) -> void:
	var session := cena._server.session as NetSession
	session.define_room(SALA, _limites_sala(), _barreiras(true))
	session.player_joined.connect(_on_solo_joined.bind(cena), CONNECT_ONE_SHOT)


func build(cena: CenaTeste) -> void:
	_montar_paredes(cena)
	var portao := (load(PORTAO_CENA) as PackedScene).instantiate() as Node3D
	portao.set_script(load(MECANICA))
	portao.set("island_id", ILHA)
	portao.position = POSICAO_PORTAO
	cena.add_child(portao)
	cena._local.prediction.sim.obstacles = _barreiras(true)
	print("%s fechado: aberto=%s colisao_ativa=%s" % [LOG, portao.call("esta_aberto"), _colisao_ativa(portao)])
	cena.run_script([
		{"log": "portão: a saída do porto está fechada"},
		{"walk": ALVO_DEPOIS},
		{"log": "portão: atravessou depois que a ilha foi concluída"},
		{"wait": TEMPO_FINAL},
	])
	cena.get_tree().create_timer(TEMPO_ATE_SINAL).timeout.connect(_concluir_ilha.bind(cena, portao))


func _on_solo_joined(pid: String, cena: CenaTeste) -> void:
	cena._server.session.move_player_to_room(pid, SALA, SPAWN)


func _concluir_ilha(cena: CenaTeste, portao: Node3D) -> void:
	print("%s sinal: island_completed(%s)" % [LOG, ILHA])
	EventBus.island_completed.emit(ILHA)
	_liberar_folha(cena)
	cena.get_tree().create_timer(TEMPO_DE_ABERTURA).timeout.connect(_registrar_aberto.bind(portao))


## Tira a folha da barreira do servidor (sala e personagens) e da previsão do cliente. As paredes ficam.
func _liberar_folha(cena: CenaTeste) -> void:
	var session := cena._server.session as NetSession
	var sem_folha := _barreiras(false)
	session.set_room_obstacles(SALA, sem_folha)
	for pid in session.players:
		(session.players[pid] as SessionPlayer).sim.obstacles = sem_folha
	cena._local.prediction.sim.obstacles = sem_folha


func _registrar_aberto(portao: Node3D) -> void:
	print("%s aberto: aberto=%s colisao_ativa=%s folha_y=%.2f" % [LOG, portao.call("esta_aberto"),
		_colisao_ativa(portao), (portao.get_node("Folha") as Node3D).position.y])


func _colisao_ativa(portao: Node3D) -> bool:
	return not (portao.get_node("Colisao/Forma") as CollisionShape3D).disabled


func _limites_sala() -> Rect2:
	return Rect2(-GameConst.PROOF_ROOM_SIZE * 0.5, GameConst.PROOF_ROOM_SIZE)


## Barreiras xz: as duas paredes do corredor (sempre) e, com a folha fechada, a própria folha.
func _barreiras(com_folha: bool) -> Array[Rect2]:
	var lista: Array[Rect2] = _paredes_xz()
	if com_folha:
		lista.append(PortaoIlha.barreira_folha(POSICAO_PORTAO))
	return lista


func _paredes_xz() -> Array[Rect2]:
	var x := POSICAO_PORTAO.x - ESPESSURA * 0.5
	var comprimento := METADE_CORREDOR - METADE_FOLHA
	return [
		Rect2(x, METADE_FOLHA, ESPESSURA, comprimento),
		Rect2(x, -METADE_CORREDOR, ESPESSURA, comprimento),
	]


## Paredes visuais do corredor (só na cena de teste): mesmos retângulos das barreiras fixas.
func _montar_paredes(cena: CenaTeste) -> void:
	for retangulo in _paredes_xz():
		var parede := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(retangulo.size.x, ALTURA_PAREDE, retangulo.size.y)
		parede.mesh = caixa
		parede.material_override = _pedra()
		parede.position = Vector3(retangulo.get_center().x, ALTURA_PAREDE * 0.5, retangulo.get_center().y)
		cena.add_child(parede)


static func _pedra() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#9E9AA6")
	m.roughness = 0.9
	return m
