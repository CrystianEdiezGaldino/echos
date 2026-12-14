class_name AiEnemyRoster
extends RefCounted
## Adversários do capítulo 05 (dez fichas) por id. Cria a instância com semente fixa.
## Siri de Sal (cais) e o Cervo ficam nas próprias classes.

const IDS := ["agua_viva", "enguia", "vigia_oco", "eco_perdido", "musgo_vivo",
	"gaivota_de_vidro", "caramujo", "caranguejo_coral", "sineiro_vazio", "garca_de_cinza"]


static func create(def_id: String, start_position: Vector3, seed_value: int) -> AiEnemyBase:
	match def_id:
		"agua_viva":
			return AiAguaViva.new(start_position, seed_value)
		"enguia":
			return AiEnguia.new(start_position, seed_value)
		"vigia_oco":
			return AiVigiaOco.new(start_position, seed_value)
		"eco_perdido":
			return AiEcoPerdido.new(start_position, seed_value)
		"musgo_vivo":
			return AiMusgoVivo.new(start_position, seed_value)
		"gaivota_de_vidro":
			return AiGaivotaDeVidro.new(start_position, seed_value)
		"caramujo":
			return AiCaramujo.new(start_position, seed_value)
		"caranguejo_coral":
			return AiCaranguejoCoral.new(start_position, seed_value)
		"sineiro_vazio":
			return AiSineiroVazio.new(start_position, seed_value)
		"garca_de_cinza":
			return AiGarcaDeCinza.new(start_position, seed_value)
	push_error("AiEnemyRoster: ficha desconhecida '%s'" % def_id)
	return null
