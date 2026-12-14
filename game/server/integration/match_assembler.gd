class_name MatchAssembler
extends RefCounted
## Monta a partida no servidor: registra na NetSession os sistemas de cada frente.
## Ponto único de ligação do Servidor. Cada frente acrescenta a sua instalação aqui
## (ex.: install_training, install_missions) sem mexer nas outras.
## Uso: var system := MatchAssembler.install_proof_room(net_server.session)

const ENGRAVE_SECONDS := 1.5
const START_POS := Vector3(-1.2, 0.0, 3.0)   # perto da Iara, dentro da sala de prova

static func install_proof_room(session: NetSession) -> ProofRoomSystem:
	var system := ProofRoomSystem.new(session)
	session.register_system(system)
	session.player_joined.connect(system.on_player_joined)
	session.player_left.connect(system.on_player_left)
	session.player_resumed.connect(system.on_player_resumed)
	return system


## Capítulo 1 jogável: treino (porta na sala de prova), missões (Iara), a gravação da placa (M02),
## o templo, a ponte e a arena do Cervo. `proof` é a sala de prova já instalada (o eco vem dela).
## Devolve {training, missions, temple, cervo} para quem precisa consultar o estado (testes e relatórios).
static func install_chapter(session: NetSession, progression: ProgressionService = null,
		proof: ProofRoomSystem = null) -> Dictionary:
	if proof == null:
		push_error("MatchAssembler.install_chapter: falta a sala de prova (install_proof_room antes)")
		return {}
	var missions := MissionSystem.new(session, progression)
	var training := TrainingSystem.new(session, missions)
	session.register_system(training)
	session.register_system(missions)
	session.player_joined.connect(missions.on_player_joined)
	session.player_left.connect(training.on_player_left)
	var plate: Vector3 = ProofRoomSystem.load_layout()["plate"]
	session.register_interactable({"id": "engrave_plate", "type": "objective", "room": GameConst.PROOF_ROOM_ID,
		"position": plate, "name": "Placa", "label": "Gravar a placa", "duration": ENGRAVE_SECONDS,
		"on_complete": Callable(missions, "_on_plate_engraved")})
	missions.register_start(GameConst.PROOF_ROOM_ID, START_POS)
	var temple := TempleSystem.new(session, missions)
	session.register_system(temple)
	session.player_joined.connect(temple.on_player_joined)
	session.player_resumed.connect(temple.on_player_resumed)
	var cervo := CervoSystem.new(session, missions, temple, proof)
	session.register_system(cervo)
	session.player_left.connect(cervo.on_player_left)
	var story := StoryCues.new(session, missions)
	var farol := preload("res://server/integration/enseada_system.gd").new(session)
	return {"farol":farol,"training": training, "missions": missions, "temple": temple, "cervo": cervo, "story": story,
		"proof": proof}


## Cena de teste: chefes de arena (Garça de Cinza e Guardião do Eclipse) lutam na sala de prova.
## Só a cena de teste chama esta instalação; o capítulo de produção não tem estes chefes.
static func install_arena_fights(session: NetSession, proof: ProofRoomSystem) -> ArenaFightSystem:
	var system := ArenaFightSystem.new(session, proof)
	session.register_system(system)
	session.player_left.connect(system.on_player_left)
	return system
