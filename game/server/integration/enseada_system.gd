extends RefCounted
const Costa = preload("res://shared/enseada.gd")
var sessao: NetSession
var estado := 0

func _init(rede: NetSession) -> void:
	sessao = rede
	rede.define_room(Costa.ID,Costa.AREA,Costa.barreiras())
	_alvo("barco_farol",GameConst.PROOF_ROOM_ID,Costa.EMBARQUE,"Barco","Ir à Enseada do Farol",_viajar)
	_alvo("barco_porto",Costa.ID,Costa.VOLTA,"Barco","Retornar ao porto",_viajar)
	_alvo("lente_farol",Costa.ID,Costa.TORRE,"Farolete da enseada","Examinar os prismas",_lente)
	for i in Costa.LOCAIS.size():
		_alvo("vestigio_%d"%i,Costa.ID,Costa.LOCAIS[i],Costa.NOMES[i],"Investigar",_investigar.bind(i))
	rede.player_resumed.connect(_sincronizar)

func _alvo(id: String, sala: String, pos: Vector3, nome: String, texto: String, acao: Callable) -> void:
	sessao.register_interactable({"id":id,"room":sala,"type":"npc","position":pos,
		"radius":1.85,"name":nome,"label":texto,"on_complete":acao})

func _sincronizar(pid: String) -> void:
	sessao.send_event(pid,"farol_estado",{"valor":estado})

func _aviso(pid: String, texto: String) -> void:
	sessao.send_event(pid,"subtitle",{"text":texto,"direction":Vector3.ZERO,"duration":4.5})

func _viajar(pid: String, id: String) -> void:
	if id == "barco_porto":
		sessao.move_player_to_room(pid,GameConst.PROOF_ROOM_ID,Costa.EMBARQUE+Vector3.BACK*1.6)
	elif sessao.move_player_to_room(pid,Costa.ID,Costa.CHEGADA):
		_sincronizar(pid)
		_aviso(pid,"Enseada do Farol · "+instrucoes())

func instrucoes() -> String:
	if estado & Costa.ACESO:
		return "O farolete da enseada voltou a guiar os barcos."
	if estado == Costa.COMPLETO:
		return "Leve os três vestígios à torre ao norte."
	for i in 3:
		if not (estado & (1<<i)):
			return ["Procure uma caixa na costa oeste.","Siga até o acampamento a noroeste.","Procure a lanterna na costa leste."][i]
	return ""

func _investigar(pid: String, _id: String, i: int) -> void:
	var bit := 1<<i
	if not (estado & bit):
		estado |= bit
		sessao.broadcast_event("farol_estado",{"valor":estado})
	_aviso(pid,Costa.PISTAS[i]+" "+instrucoes())

func _lente(pid: String, _id: String) -> void:
	if estado == Costa.COMPLETO:
		estado |= Costa.ACESO
		sessao.broadcast_event("farol_estado",{"valor":estado})
		_aviso(pid,"Uma luz atravessa a névoa. Do porto, um barco responde com três toques de sino.")
	else:
		_aviso(pid,instrucoes())
