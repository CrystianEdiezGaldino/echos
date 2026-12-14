extends TestCase
## Contato do eco na placa (apresentação): quando a placa acende e o jogador local NÃO está em cima dela,
## o contato veio do eco. Então a placa pulsa e o AudioDirector toca dois toques de sino (o segundo
## depois de BELL_GAP_SECONDS). Contato do jogador, ou sem jogador conhecido, não toca os dois sinos.

const PLACA := "teste/placa_eco"
const PLACA_SEM_JOGADOR := "teste/placa_sem_jogador"
const BELL := "sino-toque"
const WAIT_SECONDS := 0.7

var _placa: ObjectivePlate3D
var _outra: ObjectivePlate3D
var _jogador: Node3D


func before_each() -> void:
	AudioDirector.cue_log.clear()
	_jogador = Node3D.new()
	_jogador.position = Vector3(12.0, 0.0, 12.0)
	tree.root.add_child(_jogador)
	_placa = _colocar(PLACA, Vector3.ZERO)
	EventBus.local_player_ready.emit("p1", _jogador)


func after_each() -> void:
	EventBus.local_player_ready.emit("p1", null)
	for no in [_placa, _outra, _jogador]:
		if is_instance_valid(no):
			no.queue_free()
	await tree.process_frame


func _colocar(id: String, at: Vector3) -> ObjectivePlate3D:
	var placa := ObjectivePlate3D.new()
	placa.plate_id = id
	placa.position = at
	tree.root.add_child(placa)
	return placa


func _sinos() -> int:
	var total := 0
	for entry in AudioDirector.cue_log:
		if str(entry.get("cue", "")) == BELL:
			total += 1
	return total


func test_eco_na_placa_toca_dois_sinos() -> void:
	EventBus.plate_contact_changed.emit(PLACA, true)
	check_eq(_sinos(), 1, "o primeiro toque sai na hora")
	await tree.create_timer(WAIT_SECONDS).timeout
	check_eq(_sinos(), 2, "o segundo toque vem logo depois")


func test_eco_na_placa_pulsa_o_aro() -> void:
	EventBus.plate_contact_changed.emit(PLACA, true)
	await tree.process_frame
	check(_placa._spiral.scale.x > ObjectivePlate3D.REST_SCALE.x, "o aro cresce no pulso")


func test_jogador_na_placa_nao_toca_sino() -> void:
	_jogador.position = Vector3(0.3, 0.0, -0.2)
	EventBus.plate_contact_changed.emit(PLACA, true)
	await tree.create_timer(WAIT_SECONDS).timeout
	check_eq(_sinos(), 0, "contato do próprio jogador não tem sino de eco")


func test_contato_que_some_nao_toca() -> void:
	EventBus.plate_contact_changed.emit(PLACA, false)
	await tree.create_timer(WAIT_SECONDS).timeout
	check_eq(_sinos(), 0, "soltar a placa não toca")


func test_sem_jogador_conhecido_nao_classifica_como_eco() -> void:
	EventBus.local_player_ready.emit("p1", null)
	_outra = _colocar(PLACA_SEM_JOGADOR, Vector3(3.0, 0.0, 3.0))
	EventBus.plate_contact_changed.emit(PLACA_SEM_JOGADOR, true)
	await tree.create_timer(WAIT_SECONDS).timeout
	check_eq(_sinos(), 0, "sem jogador conhecido não há como saber que foi o eco")
