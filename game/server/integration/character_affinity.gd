class_name CharacterAffinity
extends RefCounted
## Personagens de teste aprovados (03-Personagens): afinidade de cada um e as quatro técnicas de cada
## afinidade, nos espaços Q, R, F e C (mesma ordem de client/ui/hud/ui_skill_art.gd).
## O retrato da sessão diz quem é o jogador. Em solo, o primeiro retrato pode ser trocado por
## --personagem=aria|bram|iris (solo_character, definido pelo main antes de abrir o servidor).

const DEFAULT_CHARACTER := "aria"
const DEFAULT_AFFINITY := "mare"
const SLOTS: Array[String] = ["Q", "R", "F", "C"]
const CHARACTERS := {
	"aria": {"name": "Aria", "affinity": "vendaval"},
	"bram": {"name": "Bram", "affinity": "mare"},
	"iris": {"name": "Íris", "affinity": "brasa"},
}
const TECHNIQUES := {
	"mare": ["mare_arco", "mare_corrente", "mare_lago", "mare_cupula"],
	"brasa": ["brasa_faisca", "brasa_rastro", "brasa_fornalha", "brasa_estopim"],
	"vendaval": ["vendaval_lamina", "vendaval_salto", "vendaval_vortice", "vendaval_moncao"],
}
## Só o primeiro retrato aceita troca (modo solo).
static var solo_character := ""


## Personagem de um retrato. A troca de solo vale só para o primeiro retrato.
static func character_for_portrait(portrait: String) -> String:
	if portrait == DEFAULT_CHARACTER and solo_character != "" and CHARACTERS.has(solo_character):
		return solo_character
	return portrait if CHARACTERS.has(portrait) else DEFAULT_CHARACTER


static func affinity_of(character_id: String) -> String:
	var entry: Dictionary = CHARACTERS.get(character_id, {})
	return str(entry.get("affinity", DEFAULT_AFFINITY))


static func name_of(character_id: String) -> String:
	var entry: Dictionary = CHARACTERS.get(character_id, {})
	return str(entry.get("name", character_id))


## Quatro técnicas da afinidade, liberadas, para set_loadout.
static func unlocked_for(affinity: String) -> Array:
	return (TECHNIQUES.get(affinity, TECHNIQUES[DEFAULT_AFFINITY]) as Array).duplicate()


## Afinidade do jogador da sessão, pelo retrato que a sessão deu a ele.
static func for_player(session: NetSession, player_id: String) -> String:
	var portrait := str(session.ack_for(player_id).get("portrait", ""))
	return character_for_portrait(portrait)


## Espaço (Q, R, F, C) -> técnica da afinidade.
static func slots_for(affinity: String) -> Dictionary:
	var techniques: Array = TECHNIQUES.get(affinity, TECHNIQUES[DEFAULT_AFFINITY])
	var slots := {}
	for i in SLOTS.size():
		slots[SLOTS[i]] = str(techniques[i])
	return slots
