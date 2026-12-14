class_name MatchAssembler
extends RefCounted
## Monta a partida no servidor: registra na NetSession os sistemas de cada frente.
## Ponto único de ligação do Servidor. Cada frente acrescenta a sua instalação aqui
## (ex.: install_training, install_missions) sem mexer nas outras.
## Uso: var system := MatchAssembler.install_proof_room(net_server.session)

static func install_proof_room(session: NetSession) -> ProofRoomSystem:
	var system := ProofRoomSystem.new(session)
	session.register_system(system)
	session.player_joined.connect(system.on_player_joined)
	session.player_left.connect(system.on_player_left)
	return system
