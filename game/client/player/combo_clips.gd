class_name ComboClips
extends RefCounted
## Ponto único de escolha dos clipes de combate. Os nomes seguem o contrato com o Tripo: a corrente,
## as variações (aéreo, dash, contra-golpe) e o conjurar vêm de shared/data/combos/; os comuns
## (rolamento, dash, pulo, reação, guarda) ficam aqui. Quem toca o clipe pede pelo nome: se o modelo não
## tem o clipe, pick() devolve "" e a apresentação cai na pose por código (pose_combate.gd, ari_acoes.gd).

const MIN_RATE := 0.25
const MAX_RATE := 4.0
const COMMON: Array[String] = ["rolamento", "dash", "pulo_inicio", "pulo_ar", "pulo_pouso", "reacao_golpe", "guarda"]


## Golpe de combo para o tipo ("basic", "air", "dash", "counter") e o índice da corrente. null sem combo.
static func move_for(affinity: String, kind: String, index: int) -> ComboMove:
	var combo := ComboSet.load_affinity(affinity)
	if combo == null:
		return null
	match kind:
		"basic":
			return combo.chain[index] if index >= 0 and index < combo.chain.size() else null
		"air":
			return combo.air
		"dash":
			return combo.dash
		"counter":
			return combo.counter
	return null


## Nome do clipe do golpe ("" quando não há golpe).
static func attack_clip(affinity: String, kind: String, index: int) -> String:
	var move := move_for(affinity, kind, index)
	return move.clip if move != null else ""


## Clipe de conjurar (pose de técnica). Sem combo, "".
static func cast_clip(affinity: String) -> String:
	return affinity + "_conjurar" if ComboSet.load_affinity(affinity) != null else ""


## Todos os nomes que o Tripo precisa entregar para a afinidade (corrente, variações, conjurar e comuns).
static func contract(affinity: String) -> Array[String]:
	var out: Array[String] = []
	var combo := ComboSet.load_affinity(affinity)
	if combo == null:
		return out
	for move in combo.chain:
		out.append(move.clip)
	out.append_array([combo.air.clip, combo.dash.clip, combo.counter.clip, cast_clip(affinity)])
	out.append_array(COMMON)
	return out


## Velocidade que faz o clipe durar `seconds` (clipe mais longo roda mais rápido). 1.0 sem clipe ou sem tempo.
static func rate_for(player: AnimationPlayer, clip: String, seconds: float) -> float:
	if clip == "" or player == null or not player.has_animation(clip) or seconds <= 0.0:
		return 1.0
	return clampf(player.get_animation(clip).length / seconds, MIN_RATE, MAX_RATE)


## O clipe, se o modelo tiver; "" caso contrário.
static func pick(player: AnimationPlayer, clip: String) -> String:
	if clip != "" and player != null and player.has_animation(clip):
		return clip
	return ""
