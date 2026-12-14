class_name EcoContato
extends RefCounted
## Decide de onde veio o contato de uma placa de pressão. O servidor manda só "a placa acendeu"
## (plate_contact_changed, sem a origem), então a apresentação olha onde o jogador local está: se ele
## está em cima da placa (com uma folga), o contato é dele; se não está, o contato veio do eco.
## Sem jogador conhecido, o contato não é classificado como eco (evita tocar o som por engano).

const MARGEM_CONTATO := 0.6   # m de folga além da borda: a posição da apresentação chega um pouco atrasada


static func jogador_sobre_placa(jogador: Vector3, centro: Vector3, tamanho: float) -> bool:
	var meia := tamanho * 0.5 + MARGEM_CONTATO
	return absf(jogador.x - centro.x) <= meia and absf(jogador.z - centro.z) <= meia


static func veio_do_eco(jogador: Vector3, tem_jogador: bool, centro: Vector3, tamanho: float) -> bool:
	return tem_jogador and not jogador_sobre_placa(jogador, centro, tamanho)
